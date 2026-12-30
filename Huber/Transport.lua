-- Huber, 2026-12-30. Adapted from Wuber 3.0.1 by Anita Lift, GPL-3.0-only.
-- Net/Base, Channels, Transport and Inbox reduced to one temporary discovery
-- channel and point-to-point addon messages. No public chat or contact lists.
local _, H = ...
local PREFIX, LIMIT, MAX_FIELDS = "HUBER1", 255, 32
local active, registered, channel, joinedByUs, leftPending
local nextJoin, readyAt, hold, channelHold = 0, 0, 0, 0
local outbox, broadcasts, tokens, lastRefill = {}, {}, 4, 0
local issue, issueUntil, lastWithdraw = nil, 0, -60
local unpack = unpack or table.unpack

local plain = H.Plain

local function address(name)
    -- Keep the exact address from the game, including surname and server node.
    if type(plain(name)) ~= "string" or #name > 96 or not name:find("%S")
        or name:find("[%c|~]") then return false end
    local key = H.Key(name)
    return key and key ~= H.Key(H.Me())
end

local function allowed(kind, direct)
    if type(kind) ~= "string" or #kind > 16 or not kind:match("^[A-Z][A-Z0-9_]*$") then return false end
    if direct then return kind ~= "Q" and kind ~= "X" end
    return kind == "Q" or kind == "A" or kind == "X"
end

local escapes = { ["%"] = "%25", ["~"] = "%7E" }
local unescapes = { ["%25"] = "%", ["%7E"] = "~" }
local function encode(kind, ...)
    if select("#", ...) > MAX_FIELDS then return nil end
    local parts = {kind}
    for i = 1, select("#", ...) do
        local v = select(i, ...)
        if v == nil then v = "" elseif type(v) == "number" then v = tostring(v) end
        if type(v) ~= "string" or #v > LIMIT or v:find("[%c|]") then return nil end
        parts[i + 1] = v:gsub("[%%~]", escapes)
    end
    local wire = table.concat(parts, "~")
    if #wire <= LIMIT then return wire end
end

local function decode(text, direct)
    if type(plain(text)) ~= "string" or #text > LIMIT or text:find("[%c|]") then return end
    local fields = {}
    for part in (text .. "~"):gmatch("([^~]*)~") do
        if #fields > MAX_FIELDS then return end
        if part:find("%%") then
            -- Accept only the two canonical escapes. Never decode a control or markup byte.
            local raw = part:gsub("%%..", unescapes)
            if raw:gsub("[%%~]", escapes) ~= part then return end
            part = raw
        end
        fields[#fields + 1] = part
    end
    if allowed(fields[1], direct) then return fields end
end

local function channelID()
    if not channel or not GetChannelName then return end
    local ok, id = pcall(GetChannelName, channel)
    if ok and type(plain(id)) == "number" and id > 0 then return id end
end

local function ownChannel(name)
    return channel and type(plain(name)) == "string" and
        name:gsub("^%d+%.%s*", ""):lower() == channel:lower()
end

local function connect(now)
    if channelID() or now < nextJoin or (InCombatLockdown and InCombatLockdown()) then return end
    -- Wait for the server to acknowledge a new join. Clients without notices
    -- can use the game-provided channel index after this short grace period.
    nextJoin, readyAt = now + 15, now + 2
    local join = JoinTemporaryChannel or JoinChannelByName
    if join and pcall(join, channel) then joinedByUs = true end
end

local function leave()
    if joinedByUs and channel and LeaveChannelByName then
        if not channelID() then leftPending = GetTime() + 6 end
        pcall(LeaveChannelByName, channel)
    end
    joinedByUs = false
end

local function fail(item, message, now)
    item.error, issue, issueUntil = message, message, now + 5
    return true
end

-- Like Wuber, read the last return value. Forever builds can return a status
-- code on its own or after another value. Zero is success.
local function result(ok, ...)
    if not ok then return false end
    if select("#", ...) > 0 then return plain(select(-1, ...)) end
end

local function transmit(item, target, now)
    local route = item.peer and "WHISPER" or "CHANNEL"
    local code = result(pcall(C_ChatInfo.SendAddonMessage, PREFIX, item.wire, route, target))
    if code == 11 or code == 3 then
        hold = now + 2
        return false
    elseif not item.peer and (code == 8 or code == 7) then
        channelHold = now + (code == 8 and 15 or 2)
        return false
    elseif code == 12 then
        return fail(item, "Player offline", now)
    elseif code == false or (type(code) == "number" and code ~= 0) then
        return fail(item, "Message refused", now)
    end
    return true
end

-- Burst of four, then one per second. Limit discovery to six broadcasts a
-- minute, with one extra slot for a withdrawal. Never block a trip behind a join.
local function flush(now)
    tokens, lastRefill = math.min(4, tokens + math.max(0, now - lastRefill)), now
    while broadcasts[1] and now - broadcasts[1] >= 60 do table.remove(broadcasts, 1) end
    local i = 1
    while i <= #outbox do
        local item = outbox[i]
        local target = item.peer or channelID()
        local withdraw = item.kind == "X" and now - lastWithdraw >= 10
        local room = item.peer or (now >= readyAt and now >= channelHold and
            (withdraw or #broadcasts < 6))
        if now >= item.expires then
            fail(item, "Message expired", now)
            table.remove(outbox, i)
        elseif now >= hold and target and room and (tokens >= 1 or withdraw) then
            if withdraw then lastWithdraw = now else tokens = tokens - 1 end
            if not item.peer and not withdraw then broadcasts[#broadcasts + 1] = now end
            if transmit(item, target, now) then table.remove(outbox, i) else i = i + 1 end
        else
            i = i + 1
        end
    end
    if not active and joinedByUs then
        -- Keep the channel only as long as a final withdrawal still needs it.
        for _, item in ipairs(outbox) do if item.kind == "X" then return end end
        leave()
    end
end

function H.TransportStart()
    if active then return true end
    if not registered then
        if not C_ChatInfo or not C_ChatInfo.SendAddonMessage or
            not C_ChatInfo.RegisterAddonMessagePrefix or
            result(pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX)) == false then
            issue, issueUntil = "Addon messages unavailable", GetTime() + 10
            return false, issue
        end
        registered = true
    end
    channel = UnitFactionGroup("player") == "Horde" and "HuberPackH" or "HuberPackA"
    active, issue, leftPending, readyAt, nextJoin = true, nil, nil, 0, 0
    connect(GetTime())
    return true
end

function H.TransportStop()
    if not active then return end
    active, issue = false, nil
    -- Stop receiving and searching immediately. Already committed trip messages
    -- (a group of four can exceed the burst) still drain on the one-second tick.
    for i = #outbox, 1, -1 do
        local item = outbox[i]
        if item.kind == "A" or item.kind == "Q" then table.remove(outbox, i) end
    end
    flush(GetTime())
end

function H.TransportTick()
    if not active and #outbox == 0 then return end
    local now = GetTime()
    if active then connect(now) end
    flush(now)
end

function H.TransportStatus()
    local now = GetTime()
    if issue and active ~= false and now < issueUntil then return issue end
    if not active then return "Offline" end
    if now < readyAt then return "Connecting" end
    if not channelID() then return "No channel" end
    if now < hold or now < channelHold then return "Message delayed" end
    return "Connected"
end

function H.Send(peer, kind, ...)
    if not active then return false, "Offline" end
    if not allowed(kind, peer ~= nil) or (peer ~= nil and not address(peer)) then
        return false, "Invalid destination"
    end
    local wire = encode(kind, ...)
    if not wire then return false, "Invalid or oversized message" end
    local now = GetTime()
    if not peer or kind == "A" then
        -- Only the newest listing matters, including any replies awaiting a whisper.
        for i = #outbox, 1, -1 do
            local old = outbox[i]
            if (kind == "X" and old.kind == "A") or (old.peer == peer and
                (old.kind == kind or (kind == "A" and old.kind == "X"))) then
                table.remove(outbox, i)
            end
        end
    end
    local item = { peer = peer, kind = kind, wire = wire, expires = now + 30 }
    -- Busy searches must not fill all slots or delay a passenger's next step.
    local discovery = kind == "A" or kind == "Q"
    if #outbox >= (discovery and 8 or 24) and kind ~= "X" then return false, "Outbox full" end
    local index = #outbox + 1
    if not discovery then
        while index > 1 and (outbox[index - 1].kind == "A" or outbox[index - 1].kind == "Q") do
            index = index - 1
        end
    end
    table.insert(outbox, index, item)
    flush(now)
    if item.error then return false, item.error end
    return true
end

local function receive(prefix, text, route, sender, _, _, id, name)
    if not active or plain(prefix) ~= PREFIX or not address(sender) then return end
    if plain(route) == "CHANNEL" then
        local actual = channelID()
        id, name = plain(id), plain(name)
        if not actual then return end
        if name and name ~= "" and not ownChannel(name) then return end
        if type(id) == "number" and id > 0 then
            if id ~= actual then return end
        elseif not ownChannel(name) then return end
    elseif plain(route) ~= "WHISPER" then return end
    local fields = decode(text, route == "WHISPER")
    if fields and H.Receive then H.Receive(sender, unpack(fields)) end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("CHAT_MSG_ADDON")
frame:RegisterEvent("CHAT_MSG_CHANNEL_NOTICE")
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "CHAT_MSG_ADDON" then return receive(...) end
    local kind, _, _, label, _, _, _, _, base = ...
    if not ownChannel(label) and not ownChannel(base) then return end
    kind = plain(kind)
    if kind == "YOU_JOINED" or kind == "YOU_CHANGED" then
        readyAt = 0
        if not active and leftPending and GetTime() <= leftPending then
            leftPending = nil
            pcall(LeaveChannelByName, channel)
        elseif active or joinedByUs then flush(GetTime()) end
    elseif kind == "WRONG_PASSWORD" or kind == "BANNED" or kind == "NOT_ALLOWED_IN_CHANNEL" then
        issue, issueUntil = "Channel unavailable", GetTime() + 60
        nextJoin, channelHold = issueUntil, issueUntil
    end
end)
