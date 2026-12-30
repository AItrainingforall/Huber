-- Lua 5.1, run from the project root.
local H = {}
local now, callback, events = 10, nil, {}
function GetTime() return now end
function CreateFrame(kind)
    assert(kind == "Frame")
    return {
        RegisterEvent = function(_, name) events[name] = true end,
        SetScript = function(_, name, fn) assert(name == "OnEvent") callback = fn end
    }
end
local function fire(event, ...)
    assert(events[event], event)
    callback(nil, event, ...)
end
local units = {player = "Scout Green", party1 = "Jess River"}
function UnitName(unit)
    if unit == "player" then return units.player end
    if units[unit] then return units[unit]:match("^(%S+)%s*(.*)$") end
end
assert(loadfile("Huber/Names.lua"))("Huber", H)
local calls = {}
function H.Traded(name, received, paid) calls[#calls + 1] = {name, received, paid} end

local known, class, raid, leader, size = true, "HUNTER", false, true, 1
function UnitClass(unit) assert(unit == "player") return "Hunter", class end
Enum = {SpellBookSpellBank = { Player = 0 }}
C_SpellBook = {IsSpellKnown = function(id, bank) assert(id == 13159 and bank == 0) return known end}
function IsInRaid() return raid end
function UnitIsGroupLeader() return leader end
function GetNumSubgroupMembers() return size end
function UnitExists(unit) return units[unit] ~= nil end
local online, dead, visible, fighting, close = true, false, true, nil, true
function UnitIsConnected() return online end
function UnitIsDeadOrGhost() return dead end
function UnitIsVisible() return visible end
function UnitAffectingCombat(unit) return unit == fighting end
function CheckInteractDistance(unit, which) assert(which == 2 and unit == "party1") return close end
local auras = {player = {13159}, party1 = {1010, 13159}}
C_UnitAuras = {GetAuraDataByIndex = function(unit, i, filter)
    assert(filter == "HELPFUL")
    local list = assert(auras[unit])
    if list[i] then return {spellId = list[i]} end
end}
local invited, traded
C_PartyInfo = {InviteUnit = function(name) invited = name end}
function InitiateTrade(unit) traded = unit end
local got, paid, item = 0, 0, nil
function GetTargetTradeMoney() return got end
function GetPlayerTradeMoney() return paid end
function GetTradePlayerItemInfo() end
function GetTradeTargetItemInfo(i) if i == 5 then return item end end
ERR_TRADE_COMPLETE, ERR_TRADE_CANCELLED = "Complete", "Cancelled"
assert(loadfile("Huber/Party.lua"))("Huber", H)
assert(H.HunterReady())
class = "MAGE"
assert(not H.HunterReady())
class, known = "HUNTER", false
assert(not H.HunterReady())
C_SpellBook, known = nil, true
assert(not H.HunterReady())
function IsSpellKnown(id) return id == 13159 end
assert(H.HunterReady())
assert(H.FindUnit("Jess River-CAMWOW42") == "party1")
assert(not H.FindUnit("Jess") and not H.FindUnit("Scout Green"))
assert(H.GroupRoom() == 3 and H.CanLead())
leader = false
assert(not H.CanLead() and not H.Invite("Leaf"))
size = 0
assert(H.CanLead() and H.GroupRoom() == 4)
raid = true
assert(H.GroupRoom() == 0 and not H.CanLead() and not H.FindUnit("Jess River"))
raid, leader, size = false, true, 4
assert(not H.Invite("Leaf"))
size = 1
assert(not H.Invite("Jess River") and not H.Invite(H.Me()))
assert(H.Invite("Leaf Moss-CAMWOW42") and invited == "Leaf Moss")
assert(not H.OpenTrade("Unknown"))
close = false
assert(not H.OpenTrade("Jess River") and not traded)
close = true
assert(H.OpenTrade("Jess River") and traded == "party1")
assert(H.PackStatus("party1") == "Active" and H.PackStatus(nil) == "Away")
assert(H.PackStatus("party3") == "Away")
online = false
assert(H.PackStatus("party1") == "Offline")
online, dead = true, true
assert(H.PackStatus("party1") == "Dead")
dead, visible = false, false
assert(H.PackStatus("party1") == "Unknown")
visible, auras.party1 = true, {}
assert(H.PackStatus("party1") == "Missing")
auras.party1 = nil
assert(H.PackStatus("party1") == "Unknown")
assert(not H.Warning())
fighting = "party1"
assert(H.Warning() and H.InCombat("party1"))
fighting = "player"
assert(H.Warning() and not H.Invite("Leaf") and not H.OpenTrade("Jess River"))
auras.player, fighting = {}, "party1"
assert(not H.Warning())
auras.party1 = {13159}
assert(H.Warning())
fighting = nil

local function accepted(name, received, given)
    now = now + 5
    units.NPC, got, paid = name, received, given
    fire("TRADE_SHOW")
    fire("TRADE_MONEY_CHANGED")
    fire("TRADE_ACCEPT_UPDATE", 1, 1)
end
local function done()
    fire("UI_INFO_MESSAGE", 5, ERR_TRADE_COMPLETE)
end
accepted("Jess River", 10000, 0)
fire("TRADE_CLOSED")
fire("TRADE_CLOSED")
assert(#calls == 0)
done()
done()
assert(#calls == 1 and calls[1][1] == "Jess River" and calls[1][2] == 10000 and calls[1][3] == 0)
accepted("Scout Green", 0, 1234)
fire("UI_ERROR_MESSAGE", ERR_TRADE_COMPLETE)
fire("TRADE_CLOSED")
done()
assert(#calls == 2 and calls[2][2] == 0 and calls[2][3] == 1234)
accepted("Cancelled", 2222, 0)
fire("TRADE_REQUEST_CANCEL")
done()
accepted("Cancelled", 2222, 0)
fire("UI_ERROR_MESSAGE", ERR_TRADE_CANCELLED)
done()
accepted("Mixed", 222, 11)
done()
accepted("Late", 222, 0)
fire("TRADE_CLOSED")
now = now + 10
done()
item = "Food"
accepted("Unrelated", 7777, 0)
done()
item = nil
accepted(nil, 2222, 0)
done()
accepted("First", 200, 0)
units.NPC = "Second"
fire("TRADE_UPDATE")
done()
accepted("First", 100, 0)
fire("TRADE_ACCEPT_UPDATE", 1, 0)
done()
accepted("Changed", 100, 0)
got = 200
fire("TRADE_MONEY_CHANGED")
done()
assert(#calls == 2)
print("Party tests passed: spellbook, roster, Pack, combat, invitations, trades and cancellation.")
