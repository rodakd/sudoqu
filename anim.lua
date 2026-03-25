local Anim = {}

local tweens = {}
local particles = {}

function Anim.tween(duration, from, to, easingFn, callback)
    local t = {
        elapsed = 0,
        duration = duration,
        from = from,
        to = to,
        easing = easingFn or Anim.easeOutCubic,
        callback = callback,
        value = from,
        done = false,
    }
    tweens[#tweens + 1] = t
    return t
end

function Anim.easeOutCubic(t)
    t = t - 1
    return t * t * t + 1
end

function Anim.easeOutElastic(t)
    if t == 0 or t == 1 then return t end
    return math.pow(2, -10 * t) * math.sin((t - 0.075) * (2 * math.pi) / 0.3) + 1
end

function Anim.easeInOutQuad(t)
    if t < 0.5 then return 2 * t * t end
    return -1 + (4 - 2 * t) * t
end

function Anim.ripple(x, y, color)
    particles[#particles + 1] = {
        x = x,
        y = y,
        radius = 5,
        maxRadius = 60,
        alpha = 0.7,
        r = color[1] or 0.8,
        g = color[2] or 0.4,
        b = color[3] or 0.9,
        speed = 120,
    }
end

function Anim.pop(x, y, size, color)
    particles[#particles + 1] = {
        x = x,
        y = y,
        radius = 0,
        maxRadius = size * 0.6,
        alpha = 0.5,
        r = color[1] or 0.9,
        g = color[2] or 0.9,
        b = color[3] or 0.3,
        speed = 200,
        type = "pop",
    }
end

function Anim.update(dt)
    local i = 1
    while i <= #tweens do
        local t = tweens[i]
        t.elapsed = t.elapsed + dt
        local progress = math.min(t.elapsed / t.duration, 1)
        t.value = t.from + (t.to - t.from) * t.easing(progress)
        if progress >= 1 then
            t.done = true
            if t.callback then t.callback() end
            table.remove(tweens, i)
        else
            i = i + 1
        end
    end

    local j = 1
    while j <= #particles do
        local p = particles[j]
        p.radius = p.radius + p.speed * dt
        p.alpha = p.alpha * (1 - dt * 2.5)
        if p.radius >= p.maxRadius or p.alpha < 0.01 then
            table.remove(particles, j)
        else
            j = j + 1
        end
    end
end

function Anim.draw()
    for _, p in ipairs(particles) do
        love.graphics.setColor(p.r, p.g, p.b, p.alpha)
        if p.type == "pop" then
            love.graphics.circle("fill", p.x, p.y, p.radius)
        else
            love.graphics.setLineWidth(2)
            love.graphics.circle("line", p.x, p.y, p.radius)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

function Anim.clear()
    tweens = {}
    particles = {}
end

return Anim
