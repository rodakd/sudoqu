local Theme = {}

Theme.time = 0

local function hsvToRgb(h, s, v)
    h = h % 360
    local c = v * s
    local x = c * (1 - math.abs((h / 60) % 2 - 1))
    local m = v - c
    local r, g, b

    if h < 60 then      r, g, b = c, x, 0
    elseif h < 120 then  r, g, b = x, c, 0
    elseif h < 180 then  r, g, b = 0, c, x
    elseif h < 240 then  r, g, b = 0, x, c
    elseif h < 300 then  r, g, b = x, 0, c
    else                  r, g, b = c, 0, x
    end

    return r + m, g + m, b + m
end

Theme.hsvToRgb = hsvToRgb

function Theme.update(dt)
    Theme.time = Theme.time + dt
end

function Theme.bgColor()
    return hsvToRgb(265, 0.55, 0.11)
end

function Theme.gridBgColor()
    return hsvToRgb(250, 0.4, 0.16)
end

local BOX_HUES = {285, 325, 210, 195, 260, 340, 230, 300, 170}

function Theme.cellColor(row, col)
    local boxIdx = math.floor((row - 1) / 3) * 3 + math.floor((col - 1) / 3) + 1
    local h = BOX_HUES[boxIdx]
    return hsvToRgb(h, 0.30, 0.20)
end

function Theme.selectedCellColor()
    local pulse = math.sin(Theme.time * 2.5) * 0.04
    return hsvToRgb(55, 0.50 + pulse, 0.38 + pulse)
end

function Theme.highlightedCellColor()
    return hsvToRgb(240, 0.25, 0.26)
end

function Theme.givenNumberColor()
    return hsvToRgb(45, 0.15, 0.93)
end

function Theme.playerNumberColor()
    return hsvToRgb(170, 0.50, 0.88)
end

function Theme.errorNumberColor()
    return hsvToRgb(0, 0.70, 0.90)
end

function Theme.gridLineColor()
    return hsvToRgb(270, 0.30, 0.40)
end

function Theme.thickLineColor()
    return hsvToRgb(270, 0.40, 0.60)
end

function Theme.buttonColor()
    return hsvToRgb(280, 0.40, 0.32)
end

function Theme.buttonHoverColor()
    return hsvToRgb(280, 0.45, 0.42)
end

function Theme.textColor()
    return 0.90, 0.88, 0.92
end

function Theme.titleColor()
    return hsvToRgb(300, 0.55, 0.92)
end

function Theme.starColor()
    return hsvToRgb(45, 0.65, 0.95)
end

function Theme.drawStar(cx, cy, size)
    local outer = size * 0.5
    local inner = outer * 0.38
    local pts = {}
    for i = 0, 9 do
        local r = (i % 2 == 0) and outer or inner
        local angle = math.rad(-90 + i * 36)
        pts[i + 1] = {cx + math.cos(angle) * r, cy + math.sin(angle) * r}
    end
    for i = 1, 10 do
        local j = (i % 10) + 1
        love.graphics.polygon("fill", cx, cy, pts[i][1], pts[i][2], pts[j][1], pts[j][2])
    end
end

local PAD_HUES = {0, 30, 55, 130, 175, 210, 260, 300, 335}

function Theme.numPadColor(num)
    return hsvToRgb(PAD_HUES[num], 0.35, 0.28)
end

function Theme.numPadTextColor(num)
    return hsvToRgb(PAD_HUES[num], 0.35, 0.88)
end

function Theme.drawBackground(w, h)
    local r1, g1, b1 = hsvToRgb(265, 0.55, 0.11)
    local r2, g2, b2 = hsvToRgb(300, 0.45, 0.08)

    local mesh = love.graphics.newMesh({
        {0, 0, 0, 0, r1, g1, b1, 1},
        {w, 0, 1, 0, r1, g1, b1, 1},
        {w, h, 1, 1, r2, g2, b2, 1},
        {0, h, 0, 1, r2, g2, b2, 1},
    }, "fan")
    love.graphics.draw(mesh)
end

return Theme
