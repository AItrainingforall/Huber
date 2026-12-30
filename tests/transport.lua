-- Run from the project root with Lua 5.1. No game client or chat connection.
local now, channel, id, nextResult = 0, nil, 0, 0
local joined, left, sent, heard, events = {}, {}, {}, {}, {}
local onEvent
function GetTime() return now end
function UnitFactionGroup() return "Alliance" end
function GetChannelName(name) return name == channel and id or 0 end
function JoinTemporaryChannel(name)
    channel = name
    joined[#joined + 1] = name
end
function LeaveChannelByName(name)
    left[#left + 1] = name
    id = 0
end
function CreateFrame()
    return {
        RegisterEvent = function(_, event) events[event] = true end,
        SetScript = function(_, script, fn) assert(script == "OnEvent") onEvent = fn end
    }
end
function issecretvalue(v) return v == "<hidden>" end
local H = { myName = "Trail Guide", Receive = function(...) heard[#heard + 1] = { ... } end }
assert(loadfile("Huber/Names.lua"))("Huber", H)
local function step(seconds)
    now = now + seconds
    H.TransportTick()
end
local function hear(wire, source, route, number, name)
    onEvent(nil, "CHAT_MSG_ADDON", "HUBER1", wire, route or "CHANNEL",
        source or "Rider One", nil, nil, number, name)
end
local function welcome()
    onEvent(nil, "CHAT_MSG_CHANNEL_NOTICE", "YOU_JOINED", nil, nil,
        "5. " .. channel, nil, nil, nil, id, channel)
end
assert(loadfile("Huber/Transport.lua"))("Huber", H)
assert(events.CHAT_MSG_ADDON and events.CHAT_MSG_CHANNEL_NOTICE)
assert(H.TransportStatus() == "Offline" and not H.Send(nil, "Q"))
assert(not H.TransportStart() and #joined == 0)
C_ChatInfo = {
    RegisterAddonMessagePrefix = function(prefix) assert(prefix == "HUBER1") return true end,
    SendAddonMessage = function(prefix, text, route, target)
        assert(prefix == "HUBER1" and #text <= 255)
        sent[#sent + 1] = {text, route, target}
        local code = nextResult
        nextResult = 0
        return true, code
    end
}
step(5)
assert(#joined == 0)
assert(H.TransportStart() and H.TransportStart() and #joined == 1)
assert(channel == "HuberPackA" and H.TransportStatus() == "Connecting")
assert(H.Send(nil, "Q") and H.Send(nil, "Q") and #sent == 0)
id = 5
welcome()
assert(#sent == 1 and sent[1][1] == "Q" and sent[1][2] == "CHANNEL" and sent[1][3] == 5)
assert(H.TransportStatus() == "Connected")

-- Address/channel validation and malformed payloads, including a secret field.
onEvent(nil, "CHAT_MSG_ADDON", "OTHER", "A", "CHANNEL", "Rider One", nil, nil, 5, channel)
hear("A", "Trail Guide-CAMWOW7", nil, id, channel)
hear("A", "Trail Guide", "WHISPER")
hear("A", nil, "GUILD", id, channel)
hear("A", nil, nil, 4, channel)
hear("A", nil, nil, id, "Unrelated")
hear("A", nil, nil)
hear("R", nil, nil, id, channel)
hear("Q", nil, "WHISPER")
hear("X", nil, "WHISPER")
hear("A", "<hidden>", nil, id, channel)
hear("<hidden>", "Rider One", nil, id, channel)
for _, wire in ipairs({"", "A~%7%25E", "A~%00", "A~bad%", "A~|T", "A~\000", "A~\n", "A"..("~"):rep(33), "A~"..("x"):rep(254)}) do
    hear(wire, nil, nil, id, channel)
end
assert(#heard == 0)
hear("Q", nil, nil, id, "<hidden>")
hear("X", nil, nil, nil, channel:lower())
assert(#heard == 2 and heard[1][2] == "Q" and heard[2][2] == "X")

-- Encode/decode round trip. Preserve zero, trailing empty fields and surnames.
assert(H.Send("Rider One", "A", "Old~Town", "100%", nil, 0, ""))
assert(sent[2][2] == "WHISPER" and sent[2][3] == "Rider One")
hear(sent[2][1], "Rider One-CAMWOW9", "WHISPER")
assert(#heard == 3 and #heard[3] == 7)
assert(table.concat(heard[3], "/") == "Rider One-CAMWOW9/A/Old~Town/100%//0/")
assert(not H.Send(nil, "R") and not H.Send("Rider", "Q") and not H.Send("Trail Guide", "A"))
assert(not H.Send("Rider", "R", ("z"):rep(254)))
assert(not H.Send("Rider", "R", ("%"):rep(85)))
assert(not H.Send("Rider", "R", "unsafe|t") and not H.Send("Rider", "R", "a\tb"))
assert(H.Send("Rider", "R", ("z"):rep(253)) and #sent[3][1] == 255)

-- Transient failures keep order and re-read the channel number. A missing
-- channel does not block a direct request. Terminal failures are surfaced.
step(5)
nextResult = 11
assert(H.Send("Rider", "R", "abc"))
assert(H.Send("Rider", "C", "abc") and #sent == 4)
step(1)
assert(#sent == 4)
step(1)
assert(#sent == 6 and sent[5][1] == "R~abc" and sent[6][1] == "C~abc")
step(5)
nextResult = 12
local ok, why = H.Send("Gone", "R")
assert(not ok and why == "Player offline")
step(5)
nextResult = 7
assert(H.Send(nil, "A", "old"))
assert(H.Send(nil, "A", "new"))
assert(H.Send("Rider", "R", "id"))
assert(#sent == 9 and sent[9][1] == "R~id")
id = 8
step(2)
assert(#sent == 10 and sent[10][1] == "A~new" and sent[10][3] == 8)

-- Bound bursts and queues. A withdrawal has a separate slot.
step(61)
local before = #sent
for i = 1, 28 do assert(H.Send("Rider", "R", i)) end
assert(#sent == before + 4 and not H.Send("Rider", "R", 29))
step(1)
assert(#sent == before + 5)
assert(H.Send(nil, "X") and sent[#sent][1] == "X")
H.TransportStop()
step(1)
assert(#sent == before + 7 and sent[#sent][1] == "R~6" and #left == 1)
step(61)
assert(#sent == before + 7 and #left == 1 and #joined == 1)
assert(H.TransportStatus() == "Offline")
hear("A", nil, "WHISPER")
assert(#heard == 3)
assert(H.TransportStart())
id = 5
welcome()
before = #sent
for i = 1, 9 do assert(H.Send(nil, "A", i)) step(1) end
assert(#sent == before + 6)
assert(H.Send(nil, "X") and sent[#sent][1] == "X")
step(61)
assert(#sent == before + 7)
H.TransportStop()

-- A transient game chat lock at shutdown delays the withdrawal, but drops
-- searches and listings and admits no new work.
assert(H.TransportStart())
id = 5
welcome()
nextResult = 11
assert(H.Send(nil, "X"))
assert(H.Send(nil, "Q"))
before = #sent
H.TransportStop()
assert(#left == 2 and not H.Send("Rider", "R"))
step(2)
assert(#left == 3 and #sent == before + 1 and sent[#sent][1] == "X")
step(60)
assert(#joined == 3)

-- Discovery bursts have a small backlog and never starve a booking.
assert(H.TransportStart())
id = 5
welcome()
before = #sent
for i = 1, 12 do assert(H.Send("Watcher " .. i, "A", "route")) end
assert(not H.Send("Watcher 13", "A", "route"))
assert(H.Send("Rider", "R", "id"))
step(1)
assert(#sent == before + 5 and sent[#sent][1] == "R~id")
H.TransportStop()
step(60)
assert(#sent == before + 5)
print("transport OK")
