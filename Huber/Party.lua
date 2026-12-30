-- SPDX-License-Identifier: GPL-3.0-only
-- Huber, modified 2026-12-30. Roster, invite and trade handling adapted
-- from Wuber 3.0.1 by Anita Lift (Drive/Core.lua, Queue.lua, Trade.lua).
-- Parties only. Spells, item placement and trade acceptance belong to players.
local _, H = ...
local PACK = 13159
local party = { "party1", "party2", "party3", "party4" }

local function read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, ...)
    if ok then return H.Plain(value) end
end

function H.HunterReady()
    local ok, _, class = pcall(UnitClass, "player")
    if not ok or H.Str(class) ~= "HUNTER" then return false, "Only hunters can offer escorts." end
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    local known = read(C_SpellBook and C_SpellBook.IsSpellKnown, PACK, bank)
    if known == nil then known = read(IsPlayerSpell, PACK) end
    if known == nil then known = read(IsSpellKnown, PACK) end
    if known == true then return true end
    if known == false then return false, "Learn Aspect of the Pack at level 40." end
    return false, "Cannot read your spellbook yet."
end

function H.FindUnit(name)
    local key = H.Key(name)
    if not key or read(IsInRaid) then return nil end
    for _, unit in ipairs(party) do
        if H.Key(H.UnitName(unit)) == key then return unit end
    end
    return nil
end

function H.GroupRoom()
    if read(IsInRaid) then return 0 end
    local n = H.Num(read(GetNumSubgroupMembers))
    if not n then n = math.max(0, (H.Num(read(GetNumGroupMembers)) or 1) - 1) end
    return math.max(0, 4 - n)
end

function H.CanLead()
    if read(IsInRaid) then return false, "Leave the raid to offer escorts." end
    if (read(IsInGroup) or H.GroupRoom() < 4) and not read(UnitIsGroupLeader, "player") then
        return false, "You need party lead to offer escorts."
    end
    return true
end

function H.InCombat(unit)
    return unit ~= nil and read(UnitAffectingCombat, unit) == true
end

-- Called only by an explicit click. A successful API call is a request,
-- not evidence of a joined rider or of a completed trade.
local function request(fn, target, failure)
    if read(InCombatLockdown) or H.InCombat("player") then return false, "Wait until combat ends." end
    local ok, result = pcall(fn, target)
    if not ok or H.Plain(result) == false then return false, failure end
    return true
end

function H.Invite(name)
    local allowed, why = H.CanLead()
    if not allowed then return false, why end
    name = H.SplitName(name)
    local key = H.Key(name)
    if not key or key == H.Key(H.Me()) or name:find("[%c|]") then return false, "Invalid rider." end
    if H.FindUnit(name) then return false, "Already in your party." end
    if H.GroupRoom() == 0 then return false, "Your party is full." end
    return request((C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit, name, "Invite this rider manually.")
end

function H.OpenTrade(name)
    local unit = H.FindUnit(name)
    if not unit then return false, "Trade with this player manually." end
    if TradeFrame and read(TradeFrame.IsShown, TradeFrame) then return false, "A trade is already open." end
    if read(CheckInteractDistance, unit, 2) == false then return false, "Move closer to trade." end
    return request(InitiateTrade, unit, "Open the trade manually.")
end

-- The absence of a readable aura is different from a reliable distance.
-- Never tell riders exactly how far away they are based on this check.
local function scan(unit)
    local modern = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    local legacy = UnitBuff or UnitAura
    if not modern and not legacy then return "Unknown" end
    local unknown = false
    for i = 1, 80 do
        local id
        if modern then
            local aura = modern(unit, i, "HELPFUL")
            if not aura then return unknown and "Unknown" or "Missing" end
            id = H.Num(aura.spellId)
        else
            local name, _, _, _, _, _, _, _, _, spellID = legacy(unit, i, "HELPFUL")
            if not name then return unknown and "Unknown" or "Missing" end
            id = H.Num(spellID)
        end
        if id == PACK then return "Active" end
        if not id then unknown = true end
    end
    return "Unknown"
end

function H.PackStatus(unit)
    if unit ~= "player" then
        if type(unit) ~= "string" or not unit:match("^party[1-4]$") or read(IsInRaid) then return "Away" end
        if read(UnitExists, unit) == false then return "Away" end
    end
    if read(UnitIsConnected, unit) == false then return "Offline" end
    if read(UnitIsDeadOrGhost, unit) then return "Dead" end
    if unit ~= "player" and read(UnitIsVisible, unit) == false then return "Unknown" end
    local ok, status = pcall(scan, unit)
    return ok and status or "Unknown"
end

function H.Warning()
    local combat = H.InCombat("player")
    if not combat then
        for _, unit in ipairs(party) do
            if H.InCombat(unit) then combat = true break end
        end
    end
    if not combat then return nil end
    if H.PackStatus("player") == "Active" then return "Combat! Drop Pack" end
    for _, unit in ipairs(party) do
        if H.PackStatus(unit) == "Active" then return "Combat! Check Pack" end
    end
    return nil
end

-- Only count a named, one-way gold trade confirmed by the client. Any
-- uncertainty (items, no amount, hidden partner, missing completion
-- message) leaves settlement to the user's manual control.
local current, recent
local function cashOnly()
    if not GetTradePlayerItemInfo or not GetTradeTargetItemInfo then return false end
    for i = 1, (MAX_TRADABLE_ITEMS or 6) do
        if GetTradePlayerItemInfo(i) ~= nil or GetTradeTargetItemInfo(i) ~= nil then return false end
    end
    return true
end

local function snapshot(t)
    if not t then return end
    local name = H.UnitName("NPC")
    local key = H.Key(name)
    if not key or read(UnitIsPlayer, "NPC") == false then t.valid = false return end
    if t.key and t.key ~= key then t.conflict = true end
    t.name, t.key = name, key
    local got = H.Num(read(GetTargetTradeMoney))
    local gave = H.Num(read(GetPlayerTradeMoney))
    local ok, clear = pcall(cashOnly)
    if got ~= t.got or gave ~= t.gave or not ok or not clear then t.accepted = false end
    t.got, t.gave = got, gave
    t.valid = not t.conflict and ok and clear and got and gave
        and ((got > 0 and gave == 0) or (gave > 0 and got == 0))
end

local function trade(_, event, a, b)
    if event == "TRADE_SHOW" then
        current = {}
        snapshot(current)
    elseif event == "TRADE_REQUEST_CANCEL" then
        current, recent = nil, nil
    elseif event == "TRADE_CLOSED" then
        -- The same close can fire twice. Success can precede or follow it.
        if current then
            current.closed = GetTime()
            recent, current = current, nil
        end
    elseif event == "UI_INFO_MESSAGE" or event == "UI_ERROR_MESSAGE" then
        local msg = H.Str(b) or H.Str(a)
        if not msg then return end
        if msg == ERR_TRADE_CANCELLED then current, recent = nil, nil return end
        if msg ~= ERR_TRADE_COMPLETE then return end
        if recent and GetTime() - recent.closed > 3 then recent = nil end
        local t = current or recent
        if recent and recent.accepted and not recent.counted and current then
            -- A second window opened before confirmation. Don't guess
            -- between two accepted trades.
            if current.accepted then current, recent = nil, nil return end
            t = recent
        end
        if not t or t.counted then return end
        t.counted = true
        if t.valid and t.accepted and H.Traded then H.Traded(t.name, t.got, t.gave) end
    elseif current then
        snapshot(current)
        if event == "TRADE_ACCEPT_UPDATE" then
            a, b = H.Plain(a), H.Plain(b)
            current.accepted = current.valid and (a == 1 or a == true) and (b == 1 or b == true)
        end
    end
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", trade)
for _, event in ipairs({
    "TRADE_SHOW", "TRADE_MONEY_CHANGED", "PLAYER_TRADE_MONEY", "TRADE_TARGET_ITEM_CHANGED",
    "TRADE_PLAYER_ITEM_CHANGED", "TRADE_UPDATE", "TRADE_ACCEPT_UPDATE", "TRADE_CLOSED",
    "TRADE_REQUEST_CANCEL", "UI_INFO_MESSAGE", "UI_ERROR_MESSAGE",
}) do
    pcall(events.RegisterEvent, events, event)
end
