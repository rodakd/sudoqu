#!/usr/bin/env lua
--
-- SudoQu multiplayer relay server
-- Run: lua server.lua [port]
-- Requires: luasocket (comes with Love2D, or `luarocks install luasocket`)
--

local socket = require("socket")

local PORT = tonumber(arg and arg[1]) or 12345
local HOST = "0.0.0.0"

local server = assert(socket.bind(HOST, PORT))
server:settimeout(0)

print("SudoQu server listening on " .. HOST .. ":" .. PORT)

local rooms = {}
local clients = {}
local sockets = {server}

local CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
local ROOM_TIMEOUT = 600

math.randomseed(os.time())

local function generateCode()
    local code
    repeat
        code = ""
        for _ = 1, 5 do
            local idx = math.random(1, #CHARS)
            code = code .. CHARS:sub(idx, idx)
        end
    until not rooms[code]
    return code
end

local function sendTo(sock, msg)
    local _, err = sock:send(msg .. "\n")
    return not err
end

local function removeSocket(sock)
    for i, s in ipairs(sockets) do
        if s == sock then
            table.remove(sockets, i)
            return
        end
    end
end

local function cleanupClient(sock)
    local client = clients[sock]
    if not client then return end

    local room = client.room
    if room then
        local opponent = (room.player1 == sock) and room.player2 or room.player1
        if opponent and clients[opponent] then
            sendTo(opponent, "OPPONENT_LEFT")
            clients[opponent].room = nil
        end
        rooms[room.code] = nil
    end

    clients[sock] = nil
    removeSocket(sock)
    pcall(function() sock:close() end)
end

local function handleMessage(sock, msg)
    local client = clients[sock]
    if not client then return end

    local cmd, arg = msg:match("^(%S+)%s*(.*)")
    if not cmd then return end
    cmd = cmd:upper()

    if cmd == "CREATE" then
        if client.room then return end
        local difficulty = arg ~= "" and arg or "medium"
        local code = generateCode()
        local room = {
            code = code,
            difficulty = difficulty,
            player1 = sock,
            player2 = nil,
            state = "waiting",
            lastActivity = socket.gettime(),
        }
        rooms[code] = room
        client.room = room
        sendTo(sock, "CREATED " .. code)
        print("[" .. code .. "] created (" .. difficulty .. ")")

    elseif cmd == "JOIN" then
        if client.room then return end
        local code = (arg or ""):upper():match("^(%w+)")
        if not code then
            sendTo(sock, "ERROR Invalid code")
            return
        end
        local room = rooms[code]
        if not room then
            sendTo(sock, "ERROR Room not found")
            return
        end
        if room.player2 then
            sendTo(sock, "ERROR Room is full")
            return
        end
        room.player2 = sock
        room.lastActivity = socket.gettime()
        client.room = room
        sendTo(sock, "JOINED")
        sendTo(room.player1, "OPPONENT_JOINED")
        print("[" .. code .. "] opponent joined")

    elseif cmd == "PUZZLE" then
        local room = client.room
        if not room then return end
        room.state = "playing"
        room.lastActivity = socket.gettime()
        local opponent = (room.player1 == sock) and room.player2 or room.player1
        if opponent then
            sendTo(opponent, "PUZZLE " .. arg)
        end

    elseif cmd == "COMPLETE" then
        local room = client.room
        if not room or room.state ~= "playing" then return end
        room.state = "done"
        room.lastActivity = socket.gettime()
        sendTo(sock, "WIN")
        local opponent = (room.player1 == sock) and room.player2 or room.player1
        if opponent then
            sendTo(opponent, "LOSE")
        end
        print("[" .. room.code .. "] finished")

    elseif cmd == "LEAVE" then
        local room = client.room
        if room then
            local opponent = (room.player1 == sock) and room.player2 or room.player1
            if opponent and clients[opponent] then
                sendTo(opponent, "OPPONENT_LEFT")
                clients[opponent].room = nil
            end
            rooms[room.code] = nil
            client.room = nil
        end
    end
end

local function handleReadable(sock)
    local client = clients[sock]
    if not client then return false end

    while true do
        local data, err, partial = sock:receive(4096)
        if data then
            client.buffer = client.buffer .. data
        elseif err == "timeout" then
            if partial and #partial > 0 then
                client.buffer = client.buffer .. partial
            end
            break
        else
            return false
        end
    end

    while true do
        local pos = client.buffer:find("\n")
        if not pos then break end
        local line = client.buffer:sub(1, pos - 1)
        client.buffer = client.buffer:sub(pos + 1)
        if #line > 0 then
            handleMessage(sock, line)
        end
    end

    return true
end

while true do
    local readable = socket.select(sockets, nil, 0.1)

    if readable then
        for _, sock in ipairs(readable) do
            if sock == server then
                local client_sock = server:accept()
                if client_sock then
                    client_sock:settimeout(0)
                    clients[client_sock] = {room = nil, buffer = ""}
                    sockets[#sockets + 1] = client_sock
                    print("Client connected (" .. #sockets - 1 .. " total)")
                end
            else
                if not handleReadable(sock) then
                    print("Client disconnected")
                    cleanupClient(sock)
                end
            end
        end
    end

    local now = socket.gettime()
    for code, room in pairs(rooms) do
        if now - room.lastActivity > ROOM_TIMEOUT then
            if room.player1 and clients[room.player1] then
                sendTo(room.player1, "ERROR Room expired")
                clients[room.player1].room = nil
            end
            if room.player2 and clients[room.player2] then
                sendTo(room.player2, "ERROR Room expired")
                clients[room.player2].room = nil
            end
            rooms[code] = nil
            print("[" .. code .. "] expired")
        end
    end
end
