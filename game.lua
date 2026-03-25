local Generator = require("generator")
local Theme = require("theme")
local Anim = require("anim")
local Grid = require("grid")
local Stats = require("stats")

local Game = {}
Game.__index = Game

function Game.new()
    local self = setmetatable({}, Game)
    self.state = "menu"
    self.difficulty = "medium"
    self.grid = Grid.new()
    self.timer = 0
    self.winTime = 0
    self.winAlpha = 0
    self.winStars = 0
    self.buttons = {}
    self.numPadButtons = {}
    self.titleFont = nil
    Stats.load()
    return self
end

function Game:layout(w, h)
    self.screenW = w
    self.screenH = h
    self.titleFont = love.graphics.newFont(math.floor(w * 0.14))
    self.grid:layout(w, h)
    self:buildMenuButtons()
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

function Game:buildMenuButtons()
    local w = self.screenW
    local h = self.screenH
    local bw = w * 0.6
    local bh = h * 0.07
    local gap = h * 0.025
    local startY = h * 0.47

    self.menuButtons = {}
    local difficulties = {"easy", "medium", "hard"}
    local labels = {"Easy", "Medium", "Hard"}

    for i, diff in ipairs(difficulties) do
        self.menuButtons[i] = {
            x = (w - bw) / 2,
            y = startY + (i - 1) * (bh + gap),
            w = bw,
            h = bh,
            label = labels[i],
            difficulty = diff,
        }
    end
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

function Game:startGame(difficulty)
    self.difficulty = difficulty
    self.state = "generating"
    self.timer = 0
    Anim.clear()
end

function Game:update(dt)
    Theme.update(dt)
    Anim.update(dt)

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
            self.winStars = Stats.awardStars(self.difficulty)
            Anim.tween(1.0, 0, 1, Anim.easeOutCubic)
        end
    end

    if self.state == "win" then
        self.winAlpha = math.min(self.winAlpha + dt * 1.5, 1)
    end
end

function Game:handlePress(px, py)
    if self.state == "menu" then
        for _, btn in ipairs(self.menuButtons) do
            if px >= btn.x and px <= btn.x + btn.w and py >= btn.y and py <= btn.y + btn.h then
                self:startGame(btn.difficulty)
                return
            end
        end
    end

    if self.state == "playing" then
        local bb = self.backButton
        if px >= bb.x and px <= bb.x + bb.w and py >= bb.y and py <= bb.y + bb.h then
            self.state = "menu"
            Anim.clear()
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
            if px >= btn.x and px <= btn.x + btn.w and py >= btn.y and py <= btn.y + btn.h then
                self.grid:placeNumber(btn.num)
                return
            end
        end

        if self.eraseButton then
            local eb = self.eraseButton
            if px >= eb.x and px <= eb.x + eb.w and py >= eb.y and py <= eb.y + eb.h then
                self.grid:erase()
                return
            end
        end
    end

    if self.state == "win" then
        self.state = "menu"
        Anim.clear()
    end
end

function Game:handleKey(key)
    if self.state ~= "playing" then return end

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
        self.state = "menu"
        Anim.clear()
    end

    local dr, dc = 0, 0
    if key == "up" then dr = -1
    elseif key == "down" then dr = 1
    elseif key == "left" then dc = -1
    elseif key == "right" then dc = 1 end

    if dr ~= 0 or dc ~= 0 then
        local r = (self.grid.selectedRow or 1) + dr
        local c = (self.grid.selectedCol or 1) + dc
        r = math.max(1, math.min(9, r))
        c = math.max(1, math.min(9, c))
        self.grid:select(r, c)
    end
end

function Game:formatTime(t)
    local m = math.floor(t / 60)
    local s = math.floor(t % 60)
    return string.format("%d:%02d", m, s)
end

function Game:draw()
    local w, h = self.screenW, self.screenH
    Theme.drawBackground(w, h)

    if self.state == "menu" then
        self:drawMenu()
    elseif self.state == "generating" then
        self:drawGenerating()
    elseif self.state == "playing" then
        self:drawPlaying()
    elseif self.state == "win" then
        self:drawWin()
    end

    Anim.draw()
end

function Game:drawMenu()
    local w = self.screenW
    local h = self.screenH
    local font = love.graphics.getFont()

    local title = "SudoQu"
    local tf = self.titleFont
    local tw = tf:getWidth(title)
    local baseX = (w - tw) / 2
    local baseY = h * 0.15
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

    love.graphics.setColor(Theme.starColor())
    local starNum = tostring(Stats.totalStars())
    local starSize = font:getHeight() * 0.7
    local margin = w * 0.04
    local textY = margin
    local textH = font:getHeight()
    local snw = font:getWidth(starNum)
    local starX = w - margin - starSize * 0.35
    local starY = textY + textH * 0.5
    Theme.drawStar(starX, starY, starSize)
    love.graphics.print(starNum, starX - snw - starSize * 0.55, textY)

    love.graphics.setColor(Theme.textColor())
    local sub = "Select Difficulty"
    local sw = font:getWidth(sub)
    love.graphics.print(sub, (w - sw) / 2, h * 0.37)

    for _, btn in ipairs(self.menuButtons) do
        love.graphics.setColor(Theme.buttonColor())
        love.graphics.rectangle("fill", btn.x, btn.y, btn.w, btn.h, 8)
        love.graphics.setColor(Theme.textColor())
        local lw = font:getWidth(btn.label)
        local lh = font:getHeight()
        love.graphics.print(btn.label, btn.x + (btn.w - lw) / 2, btn.y + (btn.h - lh) / 2)
    end
end

function Game:drawGenerating()
    local w = self.screenW
    local h = self.screenH
    love.graphics.setColor(Theme.textColor())
    local font = love.graphics.getFont()
    local text = "Generating puzzle..."
    local tw = font:getWidth(text)
    love.graphics.print(text, (w - tw) / 2, h / 2)
end

function Game:drawPlaying()
    local font = love.graphics.getFont()

    local bb = self.backButton
    love.graphics.setColor(Theme.buttonColor())
    love.graphics.rectangle("fill", bb.x, bb.y, bb.w, bb.h, 6)
    love.graphics.setColor(Theme.textColor())
    local bt = "<"
    local btw = font:getWidth(bt)
    local bth = font:getHeight()
    love.graphics.print(bt, bb.x + (bb.w - btw) / 2, bb.y + (bb.h - bth) / 2)

    self.grid:draw()

    for _, btn in ipairs(self.numPadButtons) do
        love.graphics.setColor(Theme.numPadColor(btn.num))
        love.graphics.rectangle("fill", btn.x, btn.y, btn.w, btn.h, 6)
        love.graphics.setColor(Theme.numPadTextColor(btn.num))
        local text = tostring(btn.num)
        local ntw = font:getWidth(text)
        local nth = font:getHeight()
        love.graphics.print(text, btn.x + (btn.w - ntw) / 2, btn.y + (btn.h - nth) / 2)
    end

    if self.eraseButton then
        local eb = self.eraseButton
        love.graphics.setColor(Theme.buttonColor())
        love.graphics.rectangle("fill", eb.x, eb.y, eb.w, eb.h, 6)
        love.graphics.setColor(Theme.textColor())
        local etext = "X"
        local etw = font:getWidth(etext)
        local eth = font:getHeight()
        love.graphics.print(etext, eb.x + (eb.w - etw) / 2, eb.y + (eb.h - eth) / 2)
    end
end

function Game:drawWin()
    self.grid:draw()

    local w = self.screenW
    local h = self.screenH

    love.graphics.setColor(0, 0, 0, self.winAlpha * 0.6)
    love.graphics.rectangle("fill", 0, 0, w, h)

    local font = love.graphics.getFont()

    love.graphics.setColor(Theme.titleColor())
    local msg = "Puzzle Complete!"
    local mw = font:getWidth(msg)
    love.graphics.print(msg, (w - mw) / 2, h * 0.35)

    love.graphics.setColor(Theme.textColor())
    local timeMsg = "Time: " .. self:formatTime(self.winTime)
    local tmw = font:getWidth(timeMsg)
    love.graphics.print(timeMsg, (w - tmw) / 2, h * 0.45)

    love.graphics.setColor(Theme.starColor())
    local starNum = "+" .. self.winStars
    local snw = font:getWidth(starNum)
    local starSize = font:getHeight()
    local totalW = snw + starSize * 0.7
    local sx = (w - totalW) / 2
    love.graphics.print(starNum, sx, h * 0.52)
    Theme.drawStar(sx + snw + starSize * 0.35, h * 0.52 + font:getHeight() * 0.5, starSize)

    local tap = "Tap to continue"
    local tapw = font:getWidth(tap)
    local tapAlpha = (math.sin(Theme.time * 3) + 1) / 2
    love.graphics.setColor(0.9, 0.9, 0.9, tapAlpha * self.winAlpha)
    love.graphics.print(tap, (w - tapw) / 2, h * 0.60)
end

return Game
