local socket = require("socket")

local Net = {}

local SERVER_HOST = os.getenv("SUDOQU_HOST") or "localhost"
local SERVER_PORT = tonumber(os.getenv("SUDOQU_PORT")) or 12345

local conn = nil
local buffer = ""
local connected = false

function Net.connect(host, port)
    host = host or SERVER_HOST
    port = port or SERVER_PORT

    local tcp, err = socket.connect(host, port)
    if not tcp then
        return false, err
    end

    tcp:settimeout(0)
    conn = tcp
    connected = true
    buffer = ""
    return true
end

function Net.send(msg)
    if not connected or not conn then return false end
    local _, err = conn:send(msg .. "\n")
    if err then
        Net.disconnect()
        return false
    end
    return true
end

function Net.poll()
    if not connected or not conn then return nil end

    local messages = {}

    while true do
        local data, err, partial = conn:receive(4096)
        if data then
            buffer = buffer .. data
        elseif err == "timeout" then
            if partial and #partial > 0 then
                buffer = buffer .. partial
            end
            break
        else
            pcall(function() conn:close() end)
            connected = false
            conn = nil
            messages[#messages + 1] = "DISCONNECTED"
            break
        end
    end

    while true do
        local pos = buffer:find("\n")
        if not pos then break end
        local line = buffer:sub(1, pos - 1)
        buffer = buffer:sub(pos + 1)
        if #line > 0 then
            messages[#messages + 1] = line
        end
    end

    if #messages == 0 then return nil end
    return messages
end

function Net.disconnect()
    if conn then
        pcall(function() conn:close() end)
        conn = nil
    end
    connected = false
    buffer = ""
end

function Net.isConnected()
    return connected
end

return Net
