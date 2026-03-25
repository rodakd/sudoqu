local Stats = {}

local SAVE_FILE = "stats.dat"

local STAR_REWARD = {
    easy = 1,
    medium = 2,
    hard = 3,
}

local data = {
    sp = {totalStars = 0, gamesWon = 0},
    mp = {totalStars = 0, gamesWon = 0},
}

function Stats.load()
    if not love.filesystem.getInfo(SAVE_FILE) then return end

    local contents = love.filesystem.read(SAVE_FILE)
    if not contents then return end

    local fn = loadstring("return " .. contents)
    if not fn then return end

    local loaded = fn()
    if type(loaded) ~= "table" then return end

    if loaded.sp and type(loaded.sp) == "table" then
        data.sp.totalStars = loaded.sp.totalStars or 0
        data.sp.gamesWon = loaded.sp.gamesWon or 0
        data.mp.totalStars = loaded.mp and loaded.mp.totalStars or 0
        data.mp.gamesWon = loaded.mp and loaded.mp.gamesWon or 0
    else
        data.sp.totalStars = loaded.totalStars or 0
        data.sp.gamesWon = loaded.gamesWon or 0
    end
end

function Stats.save()
    local contents = string.format(
        "{sp={totalStars=%d,gamesWon=%d},mp={totalStars=%d,gamesWon=%d}}",
        data.sp.totalStars, data.sp.gamesWon,
        data.mp.totalStars, data.mp.gamesWon
    )
    love.filesystem.write(SAVE_FILE, contents)
end

function Stats.awardStars(difficulty, mode)
    mode = mode or "sp"
    local reward = STAR_REWARD[difficulty] or 1
    data[mode].totalStars = data[mode].totalStars + reward
    data[mode].gamesWon = data[mode].gamesWon + 1
    Stats.save()
    return reward
end

function Stats.starsForDifficulty(difficulty)
    return STAR_REWARD[difficulty] or 1
end

function Stats.totalStars(mode)
    mode = mode or "sp"
    return data[mode].totalStars
end

function Stats.gamesWon(mode)
    mode = mode or "sp"
    return data[mode].gamesWon
end

return Stats
