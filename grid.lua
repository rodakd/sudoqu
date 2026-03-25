local Theme = require("theme")
local Anim = require("anim")

local Grid = {}
Grid.__index = Grid

function Grid.new()
    local self = setmetatable({}, Grid)
    self.board = nil
    self.solution = nil
    self.given = nil
    self.selectedRow = nil
    self.selectedCol = nil
    self.x = 0
    self.y = 0
    self.size = 0
    self.cellSize = 0

    self.cellScales = {}
    for r = 1, 9 do
        self.cellScales[r] = {}
        for c = 1, 9 do
            self.cellScales[r][c] = 1
        end
    end

    return self
end

function Grid:setBoard(board, solution, given)
    self.board = board
    self.solution = solution
    self.given = given
    self.selectedRow = nil
    self.selectedCol = nil
end

function Grid:layout(screenW, screenH)
    local padding = screenW * 0.04
    self.size = screenW - padding * 2
    self.cellSize = self.size / 9
    self.x = padding
    self.y = screenH * 0.08
end

function Grid:getCellAt(px, py)
    local lx = px - self.x
    local ly = py - self.y
    if lx < 0 or ly < 0 or lx > self.size or ly > self.size then
        return nil, nil
    end
    local col = math.floor(lx / self.cellSize) + 1
    local row = math.floor(ly / self.cellSize) + 1
    if row >= 1 and row <= 9 and col >= 1 and col <= 9 then
        return row, col
    end
    return nil, nil
end

function Grid:select(row, col)
    if row and col and row >= 1 and row <= 9 and col >= 1 and col <= 9 then
        self.selectedRow = row
        self.selectedCol = col
    end
end

function Grid:placeNumber(num)
    local r, c = self.selectedRow, self.selectedCol
    if not r or not c then return false end
    if self.given[r][c] then return false end

    self.board[r][c] = num

    if num ~= 0 then
        local cx = self.x + (c - 0.5) * self.cellSize
        local cy = self.y + (r - 0.5) * self.cellSize
        Anim.pop(cx, cy, self.cellSize, {Theme.playerNumberColor()})

        self.cellScales[r][c] = 1.3
        Anim.tween(0.3, 1.3, 1.0, Anim.easeOutElastic, function()
            self.cellScales[r][c] = 1.0
        end)
    end

    return true
end

function Grid:erase()
    return self:placeNumber(0)
end

function Grid:isComplete()
    if not self.board then return false end
    for r = 1, 9 do
        for c = 1, 9 do
            if self.board[r][c] ~= self.solution[r][c] then
                return false
            end
        end
    end
    return true
end

function Grid:update(dt)
    for r = 1, 9 do
        for c = 1, 9 do
            local scale = self.cellScales[r][c]
            if scale > 1.0 then
                self.cellScales[r][c] = scale - dt * 2
                if self.cellScales[r][c] < 1.0 then
                    self.cellScales[r][c] = 1.0
                end
            end
        end
    end
end

function Grid:draw()
    if not self.board then return end

    local font = love.graphics.getFont()

    for r = 1, 9 do
        for c = 1, 9 do
            local cx = self.x + (c - 1) * self.cellSize
            local cy = self.y + (r - 1) * self.cellSize

            if r == self.selectedRow and c == self.selectedCol then
                love.graphics.setColor(Theme.selectedCellColor())
            else
                love.graphics.setColor(Theme.cellColor(r, c))
            end

            love.graphics.rectangle("fill", cx + 1, cy + 1, self.cellSize - 2, self.cellSize - 2, 3)

            local num = self.board[r][c]
            if num ~= 0 then
                local scale = self.cellScales[r][c]

                if self.given[r][c] then
                    love.graphics.setColor(Theme.givenNumberColor())
                else
                    love.graphics.setColor(Theme.playerNumberColor())
                end

                local text = tostring(num)
                local tw = font:getWidth(text)
                local th = font:getHeight()
                local tx = cx + self.cellSize / 2
                local ty = cy + self.cellSize / 2

                love.graphics.push()
                love.graphics.translate(tx, ty)
                love.graphics.scale(scale, scale)
                love.graphics.print(text, -tw / 2, -th / 2)
                love.graphics.pop()
            end
        end
    end

    love.graphics.setLineWidth(1)
    love.graphics.setColor(Theme.gridLineColor())
    for i = 0, 9 do
        local pos = self.x + i * self.cellSize
        love.graphics.line(pos, self.y, pos, self.y + self.size)
        local posY = self.y + i * self.cellSize
        love.graphics.line(self.x, posY, self.x + self.size, posY)
    end

    love.graphics.setLineWidth(2.5)
    love.graphics.setColor(Theme.thickLineColor())
    for i = 0, 3 do
        local pos = self.x + i * self.cellSize * 3
        love.graphics.line(pos, self.y, pos, self.y + self.size)
        local posY = self.y + i * self.cellSize * 3
        love.graphics.line(self.x, posY, self.x + self.size, posY)
    end

    love.graphics.setColor(1, 1, 1, 1)
end

return Grid
