local Stats = {}

local SAVE_FILE = "stats.dat"

local STAR_REWARD = {
    easy = 1,
    medium = 2,
    hard = 3,
}

local data = {
    totalStars = 0,
    gamesWon = 0,
}

function Stats.load()
    if love.filesystem.getInfo(SAVE_FILE) then
        local contents = love.filesystem.read(SAVE_FILE)
        if contents then
            local fn = loadstring("return " .. contents)
            if fn then
                local loaded = fn()
                if type(loaded) == "table" then
                    data.totalStars = loaded.totalStars or 0
                    data.gamesWon = loaded.gamesWon or 0
                end
            end
        end
    end
end

function Stats.save()
    local contents = string.format(
        "{totalStars=%d,gamesWon=%d}",
        data.totalStars, data.gamesWon
    )
    love.filesystem.write(SAVE_FILE, contents)
end

function Stats.awardStars(difficulty)
    local reward = STAR_REWARD[difficulty] or 1
    data.totalStars = data.totalStars + reward
    data.gamesWon = data.gamesWon + 1
    Stats.save()
    return reward
end

function Stats.starsForDifficulty(difficulty)
    return STAR_REWARD[difficulty] or 1
end

function Stats.totalStars()
    return data.totalStars
end

function Stats.gamesWon()
    return data.gamesWon
end

return Stats
