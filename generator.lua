local Generator = {}

local function shuffle(t)
    for i = #t, 2, -1 do
        local j = love.math.random(1, i)
        t[i], t[j] = t[j], t[i]
    end
    return t
end

local function createEmptyBoard()
    local board = {}
    for r = 1, 9 do
        board[r] = {}
        for c = 1, 9 do
            board[r][c] = 0
        end
    end
    return board
end

local function isValid(board, row, col, num)
    for i = 1, 9 do
        if board[row][i] == num then return false end
        if board[i][col] == num then return false end
    end

    local br = math.floor((row - 1) / 3) * 3 + 1
    local bc = math.floor((col - 1) / 3) * 3 + 1
    for r = br, br + 2 do
        for c = bc, bc + 2 do
            if board[r][c] == num then return false end
        end
    end

    return true
end

local function solve(board)
    for r = 1, 9 do
        for c = 1, 9 do
            if board[r][c] == 0 then
                local nums = shuffle({1, 2, 3, 4, 5, 6, 7, 8, 9})
                for _, n in ipairs(nums) do
                    if isValid(board, r, c, n) then
                        board[r][c] = n
                        if solve(board) then return true end
                        board[r][c] = 0
                    end
                end
                return false
            end
        end
    end
    return true
end

local function countSolutions(board, limit)
    limit = limit or 2
    local count = 0

    local function inner()
        if count >= limit then return end
        for r = 1, 9 do
            for c = 1, 9 do
                if board[r][c] == 0 then
                    for n = 1, 9 do
                        if isValid(board, r, c, n) then
                            board[r][c] = n
                            inner()
                            board[r][c] = 0
                            if count >= limit then return end
                        end
                    end
                    return
                end
            end
        end
        count = count + 1
    end

    inner()
    return count
end

local function copyBoard(board)
    local copy = {}
    for r = 1, 9 do
        copy[r] = {}
        for c = 1, 9 do
            copy[r][c] = board[r][c]
        end
    end
    return copy
end

local CLUES = {
    easy = 38,
    medium = 30,
    hard = 24,
    dev = 80,
}

function Generator.generate(difficulty)
    difficulty = difficulty or "medium"
    local targetClues = CLUES[difficulty] or CLUES.medium

    local solution = createEmptyBoard()
    solve(solution)

    local puzzle = copyBoard(solution)

    local cells = {}
    for r = 1, 9 do
        for c = 1, 9 do
            cells[#cells + 1] = {r, c}
        end
    end
    shuffle(cells)

    local removed = 0
    local target = 81 - targetClues

    for _, cell in ipairs(cells) do
        if removed >= target then break end
        local r, c = cell[1], cell[2]
        local val = puzzle[r][c]
        puzzle[r][c] = 0

        if countSolutions(puzzle) ~= 1 then
            puzzle[r][c] = val
        else
            removed = removed + 1
        end
    end

    local given = {}
    for r = 1, 9 do
        given[r] = {}
        for c = 1, 9 do
            given[r][c] = puzzle[r][c] ~= 0
        end
    end

    return puzzle, solution, given
end

return Generator
