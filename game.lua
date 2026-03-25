local Generator = require("generator")
local Theme = require("theme")
local Anim = require("anim")
local Grid = require("grid")
local Stats = require("stats")
local Net = require("net")

local DEV_MODE = os.getenv("SUDOQU_DEV") == "1"

local Game = {}
Game.__index = Game

-- Puzzle serialization for multiplayer exchange

local function serializeBoard(board)
    local nums = {}
    for r = 1, 9 do
        for c = 1, 9 do
            nums[#nums + 1] = tostring(board[r][c])
        end
    end
    return table.concat(nums, ",")
end

local function serializeGiven(given)
    local bits = {}
    for r = 1, 9 do
        for c = 1, 9 do
            bits[#bits + 1] = given[r][c] and "1" or "0"
        end
    end
    return table.concat(bits, ",")
end

local function serializePuzzle(puzzle, solution, given)
    return serializeBoard(puzzle) .. "|" .. serializeBoard(solution) .. "|" .. serializeGiven(given)
end

local function deserializeBoard(s)
    local board = {}
    local nums = {}
    for n in s:gmatch("(%d+)") do
        nums[#nums + 1] = tonumber(n)
    end
    local idx = 1
    for r = 1, 9 do
        board[r] = {}
        for c = 1, 9 do
            board[r][c] = nums[idx]
            idx = idx + 1
        end
    end
    return board
end

local function deserializeGiven(s)
    local given = {}
    local bits = {}
    for b in s:gmatch("(%d)") do
        bits[#bits + 1] = b == "1"
    end
    local idx = 1
    for r = 1, 9 do
        given[r] = {}
        for c = 1, 9 do
            given[r][c] = bits[idx]
            idx = idx + 1
        end
    end
    return given
end

local function deserializePuzzle(data)
    local parts = {}
    for part in data:gmatch("[^|]+") do
        parts[#parts + 1] = part
    end
    return deserializeBoard(parts[1]), deserializeBoard(parts[2]), deserializeGiven(parts[3])
end

-- UI helpers

local function hitTest(btn, px, py)
    return px >= btn.x and px <= btn.x + btn.w and py >= btn.y and py <= btn.y + btn.h
end

local function drawBtn(btn)
    local font = love.graphics.getFont()
    love.graphics.setColor(Theme.buttonColor())
    love.graphics.rectangle("fill", btn.x, btn.y, btn.w, btn.h, 8)
    love.graphics.setColor(Theme.textColor())
    local lw = font:getWidth(btn.label)
    local lh = font:getHeight()
    love.graphics.print(btn.label, btn.x + (btn.w - lw) / 2, btn.y + (btn.h - lh) / 2)
end

-- Game object

function Game.new()
    local self = setmetatable({}, Game)
    self.state = "menu"
    self.difficulty = "medium"
    self.grid = Grid.new()
    self.timer = 0
    self.winTime = 0
    self.winAlpha = 0
    self.winStars = 0
    self.numPadButtons = {}
    self.titleFont = nil

    self.mpCode = ""
    self.mpInput = ""
    self.mpError = nil
    self.mpErrorTimer = 0
    self.mpPuzzleData = nil

    Stats.load()
    return self
end

function Game:layout(w, h)
    self.screenW = w
    self.screenH = h
    self.titleFont = love.graphics.newFont(math.floor(w * 0.14))
    self.grid:layout(w, h)
    self:buildNumPad()

    local margin = w * 0.04
    local btnSize = h * 0.045
    self.backButton = {
        x = margin,
        y = margin,
        w = btnSize * 2,
        h = btnSize,
    }
end

function Game:buildNumPad()
    local w = self.screenW
    local h = self.screenH
    local gridBottom = self.grid.y + self.grid.size
    local availH = h - gridBottom
    local padH = availH * 0.7
    local padY = gridBottom + (availH - padH) * 0.4

    local cols = 5
    local rows = 2
    local gap = w * 0.02
    local totalGapX = gap * (cols + 1)
    local btnW = (w - totalGapX) / cols
    local btnH = (padH - gap * (rows + 1)) / rows

    self.numPadButtons = {}
    for n = 1, 9 do
        local r = math.ceil(n / 5)
        local c = ((n - 1) % 5) + 1
        self.numPadButtons[n] = {
            x = gap + (c - 1) * (btnW + gap),
            y = padY + (r - 1) * (btnH + gap),
            w = btnW,
            h = btnH,
            num = n,
        }
    end

    local eraseR = 2
    local eraseC = 5
    self.eraseButton = {
        x = gap + (eraseC - 1) * (btnW + gap),
        y = padY + (eraseR - 1) * (btnH + gap),
        w = btnW,
        h = btnH,
    }
end

function Game:makeButtons(labels, startY)
    local w = self.screenW
    local h = self.screenH
    local bw = w * 0.6
    local bh = h * 0.07
    local gap = h * 0.025
    startY = startY or h * 0.47

    local buttons = {}
    for i, label in ipairs(labels) do
        buttons[i] = {
            x = (w - bw) / 2,
            y = startY + (i - 1) * (bh + gap),
            w = bw,
            h = bh,
            label = label,
        }
    end
    return buttons
end

-- State transitions

function Game:goMenu()
    self.state = "menu"
    Anim.clear()
    Net.disconnect()
end

function Game:startSP(difficulty)
    self.difficulty = DEV_MODE and "dev" or difficulty
    self.state = "generating"
    self.timer = 0
    Anim.clear()
end

function Game:startMPCreate(difficulty)
    self.difficulty = DEV_MODE and "dev" or difficulty
    self.timer = 0
    Anim.clear()

    local puzzle, solution, given = Generator.generate(self.difficulty)
    self.grid:setBoard(puzzle, solution, given)
    self.mpPuzzleData = serializePuzzle(puzzle, solution, given)

    local ok, err = Net.connect()
    if not ok then
        self.mpError = "Cannot connect: " .. (err or "unknown")
        self.mpErrorTimer = 3
        self.state = "mp_menu"
        return
    end

    Net.send("CREATE " .. difficulty)
    self.mpCode = ""
    self.state = "mp_lobby"
end

function Game:startMPJoin()
    local code = self.mpInput:upper()
    if #code ~= 5 then
        self.mpError = "Code must be 5 characters"
        self.mpErrorTimer = 3
        return
    end

    local ok, err = Net.connect()
    if not ok then
        self.mpError = "Cannot connect: " .. (err or "unknown")
        self.mpErrorTimer = 3
        return
    end

    Net.send("JOIN " .. code)
    self.state = "mp_waiting"
    self.timer = 0
    Anim.clear()
end

function Game:mpDisconnect(errMsg, targetState)
    Net.disconnect()
    if errMsg then
        self.mpError = errMsg
        self.mpErrorTimer = 3
    end
    self.state = targetState or "menu"
    Anim.clear()
end

-- Network message handler for a state; returns true if a message caused a state change
function Game:handleNetMessages()
    local msgs = Net.poll()
    if not msgs then return false end

    for _, msg in ipairs(msgs) do
        if self.state == "mp_lobby" then
            if msg:match("^CREATED ") then
                self.mpCode = msg:match("^CREATED (%S+)")
            elseif msg == "OPPONENT_JOINED" then
                Net.send("PUZZLE " .. self.mpPuzzleData)
                self.mpPuzzleData = nil
                self.state = "mp_playing"
                return true
            elseif msg == "DISCONNECTED" then
                self:mpDisconnect("Disconnected from server", "mp_menu")
                return true
            elseif msg:match("^ERROR") then
                self:mpDisconnect(msg:match("^ERROR (.+)"), "mp_menu")
                return true
            end

        elseif self.state == "mp_waiting" then
            if msg == "JOINED" then
                -- ok, waiting for puzzle
            elseif msg:match("^PUZZLE ") then
                local pdata = msg:match("^PUZZLE (.+)")
                local puzzle, solution, given = deserializePuzzle(pdata)
                self.grid:setBoard(puzzle, solution, given)
                self.state = "mp_playing"
                return true
            elseif msg == "DISCONNECTED" then
                self:mpDisconnect("Disconnected from server", "mp_menu")
                return true
            elseif msg:match("^ERROR") then
                self:mpDisconnect(msg:match("^ERROR (.+)"), "mp_join")
                return true
            end

        elseif self.state == "mp_playing" then
            if msg == "LOSE" then
                self.state = "mp_lose"
                self.winAlpha = 0
                self.winTime = self.timer
                Net.disconnect()
                return true
            elseif msg == "OPPONENT_LEFT" then
                self:mpDisconnect("Opponent left", "menu")
                return true
            elseif msg == "DISCONNECTED" then
                self:mpDisconnect("Disconnected", "menu")
                return true
            end

        elseif self.state == "mp_finishing" then
            if msg == "WIN" then
                self.state = "mp_win"
                self.winAlpha = 0
                self.winStars = Stats.awardStars(self.difficulty, "mp")
                Anim.tween(1.0, 0, 1, Anim.easeOutCubic)
                Net.disconnect()
                return true
            elseif msg == "LOSE" then
                self.state = "mp_lose"
                self.winAlpha = 0
                Net.disconnect()
                return true
            elseif msg == "DISCONNECTED" then
                self.state = "mp_win"
                self.winAlpha = 0
                self.winStars = Stats.awardStars(self.difficulty, "mp")
                Anim.tween(1.0, 0, 1, Anim.easeOutCubic)
                return true
            end
        end
    end

    return false
end

-- Update

function Game:update(dt)
    Theme.update(dt)
    Anim.update(dt)

    if self.mpErrorTimer > 0 then
        self.mpErrorTimer = self.mpErrorTimer - dt
        if self.mpErrorTimer <= 0 then
            self.mpError = nil
        end
    end

    if self.state == "generating" then
        local puzzle, solution, given = Generator.generate(self.difficulty)
        self.grid:setBoard(puzzle, solution, given)
        self.state = "playing"
        return
    end

    if self.state == "playing" then
        self.timer = self.timer + dt
        self.grid:update(dt)
        if self.grid:isComplete() then
            self.state = "win"
            self.winTime = self.timer
            self.winAlpha = 0
            self.winStars = Stats.awardStars(self.difficulty, "sp")
            Anim.tween(1.0, 0, 1, Anim.easeOutCubic)
        end
    end

    if self.state == "win" or self.state == "mp_win" or self.state == "mp_lose" then
        self.winAlpha = math.min(self.winAlpha + dt * 1.5, 1)
    end

    if self.state == "mp_lobby" or self.state == "mp_waiting"
       or self.state == "mp_playing" or self.state == "mp_finishing" then
        if self:handleNetMessages() then return end
    end

    if self.state == "mp_playing" then
        self.timer = self.timer + dt
        self.grid:update(dt)
        if self.grid:isComplete() then
            Net.send("COMPLETE")
            self.state = "mp_finishing"
            self.winTime = self.timer
        end
    end
end

-- Input: press

function Game:handlePress(px, py)
    if self.state == "menu" then
        local btns = self:makeButtons({"Single Player", "Multiplayer"})
        if hitTest(btns[1], px, py) then self.state = "sp_select"; return end
        if hitTest(btns[2], px, py) then self.state = "mp_menu"; return end
        return
    end

    if self.state == "sp_select" then
        if hitTest(self.backButton, px, py) then self.state = "menu"; return end
        local btns = self:makeButtons({"Easy", "Medium", "Hard"})
        local diffs = {"easy", "medium", "hard"}
        for i, btn in ipairs(btns) do
            if hitTest(btn, px, py) then self:startSP(diffs[i]); return end
        end
        return
    end

    if self.state == "playing" or self.state == "mp_playing" then
        if hitTest(self.backButton, px, py) then
            if self.state == "mp_playing" then
                Net.send("LEAVE")
                Net.disconnect()
            end
            self:goMenu()
            return
        end
        local row, col = self.grid:getCellAt(px, py)
        if row then
            self.grid:select(row, col)
            local cx = self.grid.x + (col - 0.5) * self.grid.cellSize
            local cy = self.grid.y + (row - 0.5) * self.grid.cellSize
            Anim.ripple(cx, cy, {Theme.selectedCellColor()})
            return
        end
        for _, btn in ipairs(self.numPadButtons) do
            if hitTest(btn, px, py) then self.grid:placeNumber(btn.num); return end
        end
        if self.eraseButton and hitTest(self.eraseButton, px, py) then
            self.grid:erase()
            return
        end
        return
    end

    if self.state == "win" then self:goMenu(); return end

    if self.state == "mp_menu" then
        if hitTest(self.backButton, px, py) then self.state = "menu"; return end
        local btns = self:makeButtons({"Create Game", "Join Game"})
        if hitTest(btns[1], px, py) then self.state = "mp_create"; return end
        if hitTest(btns[2], px, py) then self.mpInput = ""; self.state = "mp_join"; love.keyboard.setTextInput(true); return end
        return
    end

    if self.state == "mp_create" then
        if hitTest(self.backButton, px, py) then self.state = "mp_menu"; return end
        local btns = self:makeButtons({"Easy", "Medium", "Hard"})
        local diffs = {"easy", "medium", "hard"}
        for i, btn in ipairs(btns) do
            if hitTest(btn, px, py) then self:startMPCreate(diffs[i]); return end
        end
        return
    end

    if self.state == "mp_lobby" then
        if hitTest(self.backButton, px, py) then
            self:mpDisconnect(nil, "mp_menu")
            return
        end
        return
    end

    if self.state == "mp_join" then
        if hitTest(self.backButton, px, py) then love.keyboard.setTextInput(false); self.state = "mp_menu"; return end
        local joinBtn = self:makeButtons({"Join"})[1]
        joinBtn.y = self.screenH * 0.58
        if hitTest(joinBtn, px, py) then love.keyboard.setTextInput(false); self:startMPJoin(); return end
        return
    end

    if self.state == "mp_waiting" then
        if hitTest(self.backButton, px, py) then
            self:mpDisconnect(nil, "mp_menu")
            return
        end
        return
    end

    if self.state == "mp_win" or self.state == "mp_lose" then
        self:goMenu()
        return
    end
end

-- Input: keyboard

function Game:handleKey(key)
    if self.state == "playing" or self.state == "mp_playing" then
        local num = tonumber(key)
        if num and num >= 1 and num <= 9 then
            self.grid:placeNumber(num)
            return
        end
        if key == "backspace" or key == "delete" or key == "0" then
            self.grid:erase()
            return
        end
        if key == "escape" then
            if self.state == "mp_playing" then
                Net.send("LEAVE")
                Net.disconnect()
            end
            self:goMenu()
            return
        end
        local dr, dc = 0, 0
        if key == "up" then dr = -1
        elseif key == "down" then dr = 1
        elseif key == "left" then dc = -1
        elseif key == "right" then dc = 1 end
        if dr ~= 0 or dc ~= 0 then
            local r = (self.grid.selectedRow or 1) + dr
            local c = (self.grid.selectedCol or 1) + dc
            self.grid:select(math.max(1, math.min(9, r)), math.max(1, math.min(9, c)))
        end
        return
    end

    if self.state == "mp_join" then
        if key == "backspace" then
            self.mpInput = self.mpInput:sub(1, -2)
        elseif key == "return" or key == "kpenter" then
            love.keyboard.setTextInput(false)
            self:startMPJoin()
        elseif key == "escape" then
            love.keyboard.setTextInput(false)
            self.state = "mp_menu"
        end
        return
    end

    if key == "escape" then
        if self.state == "sp_select" or self.state == "mp_menu" then
            self.state = "menu"
        elseif self.state == "mp_create" then
            self.state = "mp_menu"
        elseif self.state == "mp_lobby" or self.state == "mp_waiting" then
            self:mpDisconnect(nil, "mp_menu")
        end
    end
end

-- Input: text (for code entry)

function Game:handleTextInput(text)
    if self.state ~= "mp_join" then return end
    local ch = text:upper():match("[%w]")
    if ch and #self.mpInput < 5 then
        self.mpInput = self.mpInput .. ch
    end
end

-- Drawing

function Game:formatTime(t)
    local m = math.floor(t / 60)
    local s = math.floor(t % 60)
    return string.format("%d:%02d", m, s)
end

function Game:drawTitle()
    local w = self.screenW
    local title = "SudoQu"
    local tf = self.titleFont
    local tw = tf:getWidth(title)
    local baseX = (w - tw) / 2
    local baseY = self.screenH * 0.15
    local t = Theme.time

    local charX = baseX
    for i = 1, #title do
        local ch = title:sub(i, i)
        local hue = (t * 40 + (i - 1) * 50) % 360
        local wave = math.sin(t * 2.5 + (i - 1) * 0.7) * tf:getHeight() * 0.06
        love.graphics.setColor(Theme.hsvToRgb(hue, 0.55, 0.95))
        love.graphics.print(ch, tf, charX, baseY + wave)
        charX = charX + tf:getWidth(ch)
    end
end

function Game:drawBackButton()
    local font = love.graphics.getFont()
    local bb = self.backButton
    love.graphics.setColor(Theme.buttonColor())
    love.graphics.rectangle("fill", bb.x, bb.y, bb.w, bb.h, 6)
    love.graphics.setColor(Theme.textColor())
    local bt = "<"
    love.graphics.print(bt, bb.x + (bb.w - font:getWidth(bt)) / 2, bb.y + (bb.h - font:getHeight()) / 2)
end

function Game:drawStars()
    local w = self.screenW
    local font = love.graphics.getFont()
    local starSize = font:getHeight() * 0.7
    local margin = w * 0.04
    local textY = margin

    local spStars = tostring(Stats.totalStars("sp"))
    local mpStars = tostring(Stats.totalStars("mp"))

    love.graphics.setColor(Theme.textColor())
    love.graphics.print("SP ", margin, textY)
    local spLabelW = font:getWidth("SP ")
    love.graphics.setColor(Theme.starColor())
    love.graphics.print(spStars, margin + spLabelW, textY)
    Theme.drawStar(margin + spLabelW + font:getWidth(spStars) + starSize * 0.55, textY + font:getHeight() * 0.5, starSize)

    local mpLabel = "MP "
    local mpLabelW = font:getWidth(mpLabel)
    local mpStarsW = font:getWidth(mpStars)
    local rightX = w - margin - mpLabelW - mpStarsW - starSize * 0.9
    love.graphics.setColor(Theme.textColor())
    love.graphics.print(mpLabel, rightX, textY)
    love.graphics.setColor(Theme.starColor())
    love.graphics.print(mpStars, rightX + mpLabelW, textY)
    Theme.drawStar(rightX + mpLabelW + mpStarsW + starSize * 0.55, textY + font:getHeight() * 0.5, starSize)
end

function Game:drawCentered(text, y)
    local margin = self.screenW * 0.04
    love.graphics.printf(text, margin, y, self.screenW - margin * 2, "center")
end

function Game:draw()
    local w, h = self.screenW, self.screenH
    Theme.drawBackground(w, h)

    local st = self.state

    if st == "menu" then
        self:drawTitle()
        self:drawStars()
        love.graphics.setColor(Theme.textColor())
        self:drawCentered("Select Mode", h * 0.37)
        for _, btn in ipairs(self:makeButtons({"Single Player", "Multiplayer"})) do drawBtn(btn) end

    elseif st == "sp_select" then
        self:drawTitle()
        self:drawBackButton()
        love.graphics.setColor(Theme.textColor())
        self:drawCentered("Select Difficulty", h * 0.37)
        for _, btn in ipairs(self:makeButtons({"Easy", "Medium", "Hard"})) do drawBtn(btn) end

    elseif st == "generating" then
        love.graphics.setColor(Theme.textColor())
        self:drawCentered("Generating puzzle...", h / 2)

    elseif st == "playing" or st == "mp_playing" or st == "mp_finishing" then
        self:drawBackButton()
        self.grid:draw()
        local font = love.graphics.getFont()
        for _, btn in ipairs(self.numPadButtons) do
            love.graphics.setColor(Theme.numPadColor(btn.num))
            love.graphics.rectangle("fill", btn.x, btn.y, btn.w, btn.h, 6)
            love.graphics.setColor(Theme.numPadTextColor(btn.num))
            local text = tostring(btn.num)
            love.graphics.print(text, btn.x + (btn.w - font:getWidth(text)) / 2, btn.y + (btn.h - font:getHeight()) / 2)
        end
        if self.eraseButton then
            local eb = self.eraseButton
            love.graphics.setColor(Theme.buttonColor())
            love.graphics.rectangle("fill", eb.x, eb.y, eb.w, eb.h, 6)
            love.graphics.setColor(Theme.textColor())
            local etext = "X"
            love.graphics.print(etext, eb.x + (eb.w - font:getWidth(etext)) / 2, eb.y + (eb.h - font:getHeight()) / 2)
        end

    elseif st == "win" then
        self:drawWinOverlay("Puzzle Complete!", true, false)

    elseif st == "mp_menu" then
        self:drawTitle()
        self:drawBackButton()
        love.graphics.setColor(Theme.textColor())
        self:drawCentered("Multiplayer", h * 0.37)
        for _, btn in ipairs(self:makeButtons({"Create Game", "Join Game"})) do drawBtn(btn) end

    elseif st == "mp_create" then
        self:drawTitle()
        self:drawBackButton()
        love.graphics.setColor(Theme.textColor())
        self:drawCentered("Select Difficulty", h * 0.37)
        for _, btn in ipairs(self:makeButtons({"Easy", "Medium", "Hard"})) do drawBtn(btn) end

    elseif st == "mp_lobby" then
        self:drawBackButton()
        love.graphics.setColor(Theme.textColor())
        self:drawCentered("Waiting for opponent...", h * 0.35)

        if self.mpCode ~= "" then
            local tf = self.titleFont
            love.graphics.setColor(Theme.titleColor())
            local cw = tf:getWidth(self.mpCode)
            love.graphics.print(self.mpCode, tf, (w - cw) / 2, h * 0.45)
        end

        love.graphics.setColor(Theme.textColor())
        self:drawCentered("Share this code with a friend", h * 0.62)

    elseif st == "mp_join" then
        self:drawBackButton()
        love.graphics.setColor(Theme.textColor())
        self:drawCentered("Enter Room Code", h * 0.35)

        local font = love.graphics.getFont()
        local tf = self.titleFont
        local display = self.mpInput
        while #display < 5 do display = display .. "_" end
        local spaced = ""
        for i = 1, #display do
            if i > 1 then spaced = spaced .. " " end
            spaced = spaced .. display:sub(i, i)
        end
        love.graphics.setColor(Theme.titleColor())
        local dw = tf:getWidth(spaced)
        love.graphics.print(spaced, tf, (w - dw) / 2, h * 0.44)

        local joinBtn = self:makeButtons({"Join"})[1]
        joinBtn.y = h * 0.58
        drawBtn(joinBtn)

    elseif st == "mp_waiting" then
        self:drawBackButton()
        love.graphics.setColor(Theme.textColor())
        self:drawCentered("Waiting for puzzle...", h / 2)

    elseif st == "mp_win" then
        self:drawWinOverlay("You Win!", true, true)

    elseif st == "mp_lose" then
        self:drawWinOverlay("You Lose", false, true)
    end

    Anim.draw()

    if self.mpError then
        local font = love.graphics.getFont()
        love.graphics.setColor(0.9, 0.2, 0.2, math.min(self.mpErrorTimer, 1))
        self:drawCentered(self.mpError, h * 0.92)
    end
end

function Game:drawWinOverlay(title, showStars, isMP)
    self.grid:draw()
    local w, h = self.screenW, self.screenH
    local font = love.graphics.getFont()

    love.graphics.setColor(0, 0, 0, self.winAlpha * 0.6)
    love.graphics.rectangle("fill", 0, 0, w, h)

    love.graphics.setColor(Theme.titleColor())
    self:drawCentered(title, h * 0.35)

    love.graphics.setColor(Theme.textColor())
    self:drawCentered("Time: " .. self:formatTime(self.winTime), h * 0.45)

    if showStars then
        love.graphics.setColor(Theme.starColor())
        local starNum = "+" .. self.winStars
        local snw = font:getWidth(starNum)
        local starSize = font:getHeight() * 0.7
        local totalW = snw + starSize * 0.55 + starSize
        local sx = (w - totalW) / 2
        love.graphics.print(starNum, sx, h * 0.52)
        Theme.drawStar(sx + snw + starSize * 0.55, h * 0.52 + font:getHeight() * 0.5, starSize)
    end

    local tap = "Tap to continue"
    local tapAlpha = (math.sin(Theme.time * 3) + 1) / 2
    love.graphics.setColor(0.9, 0.9, 0.9, tapAlpha * self.winAlpha)
    self:drawCentered(tap, h * 0.60)
end

return Game
