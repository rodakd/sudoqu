local Game = require("game")
local Music = require("music")

local game
local font

function love.load()
    love.math.setRandomSeed(os.time())
    love.graphics.setBackgroundColor(0.05, 0.05, 0.08)

    local w, h = love.graphics.getDimensions()
    local fontSize = math.floor(w * 0.065)
    font = love.graphics.newFont(fontSize)
    love.graphics.setFont(font)

    game = Game.new()
    game:layout(w, h)

    Music.start()
end

function love.resize(w, h)
    local fontSize = math.floor(w * 0.065)
    font = love.graphics.newFont(fontSize)
    love.graphics.setFont(font)
    game:layout(w, h)
end

function love.update(dt)
    game:update(dt)
end

function love.draw()
    game:draw()
end

function love.mousepressed(x, y, button)
    if button == 1 then
        game:handlePress(x, y)
    end
end

function love.touchpressed(id, x, y)
    game:handlePress(x, y)
end

function love.keypressed(key)
    game:handleKey(key)
end

function love.textinput(text)
    game:handleTextInput(text)
end
