-- SPDX-License-Identifier: GPL-3.0-only
-- Huber, modified 2026-12-30 from Wuber 3.0.1 by Anita Lift.
-- Core/Base and Core/Runtime, Forever names and protected values without the frame cache.
local _, W = ...
local function secret(v)
	-- (memory and speed pass) nil holds nothing: never secret, and it is what most of the questions are about (the
	-- second answer of a call that gave one, a field that is not there), so the client is not asked
	if type(v) == "nil" or not issecretvalue then return false end -- (type() is allowed on a secret; == is not)
	local ok, is = pcall(issecretvalue, v)
	return not ok or is == true
end

function W.Plain(v)
	if secret(v) then return nil end
	return v
end

-- W.Str / W.Num answer the same as "W.Plain first, then the type": a value of the wrong type is nil whether it is secret or
-- not, so it is turned away at once (type() is allowed on a secret); only a string or a number is asked about secrecy,
-- and only a plain one is compared. They are called thousands of times in one redraw, hence no call through W.Plain.
function W.Str(v)
	if type(v) ~= "string" then return nil end
	if secret(v) then return nil end
	if v ~= "" then return v end
	return nil
end

function W.Num(v)
	if type(v) ~= "number" then return nil end
	if secret(v) then return nil end
	if v == v then return v end
	return nil
end
function W.Sep()
	local c = Constants and Constants.CharacterNameSeparatorConsts
	local sep = c and c.CHARACTERNAME_SURNAME_SEPARATOR
	if type(sep) == "string" and sep ~= "" then return sep end
	return " "
end

-- Our own realm, lower case without spaces ("" when unknown).
local function ownRealm()
	local r
	if type(GetNormalizedRealmName) == "function" then r = W.Str(GetNormalizedRealmName()) end
	if not r and type(GetRealmName) == "function" then r = W.Str(GetRealmName()) end
	return r and r:lower():gsub("[%s%-']", "") or ""
end

-- Whether the text after a name's last "-" is a realm: our own
-- realm; or a Forever server node, which always carries digits or starts "CAMWOW", with or
-- without spaces ("CAMWOW EU4 Realm 7", "CAMWOWEU4Realm7PvE"). Name parts never hold digits.
function W.IsRealmTail(tail)
	tail = W.Str(tail)
	if not tail or tail == "" then return false end
	local low = tail:lower()
	local realm = ownRealm()
	if realm ~= "" and low:gsub("[%s%-']", "") == realm then return true end
	return low:find("%d") ~= nil or low:find("^camwow") ~= nil
end

-- A name without its realm and in "First Surname" form, as typed: "Dan-CAMWOWEU4Realm7PvE"
-- -> "Dan"; "Ana-Smith" -> "Ana Smith"; "Jean-Luc Picard" stays; "Jean-Luc-Picard" (the
-- macro spelling) -> "Jean-Luc Picard" (the last "-" of a name without spaces parts it).
function W.SplitName(name)
	name = W.Str(name)
	if not name then return nil end
	-- no "-" in it: none of the three rules below can apply, the name stays as it is
	if not name:find("-", 1, true) then return name end
	local person = name:match("^(%S+ %S+)%-.+$")
	if person then return person end
	local base, tail = name:match("^(.-)%-([^%-]+)$")
	if base and base ~= "" and W.IsRealmTail(tail) then name = base end
	if not name:find(" ", 1, true) then
		local first, last = name:match("^(.+)%-([^%-]+)$")
		if first and first ~= "" then name = first .. " " .. last end
	end
	return name
end

-- One spelling per player, whatever the game hands over: "Ana Smith", "Ana-Smith" and
-- "Ana Smith-OurRealm" are all "ana smith". On WoW Forever the realm is the server node
-- ("CAMWOW EU4 Realm 5"), which differs between characters who can still whisper each other
-- by name, so any realm is dropped. A hyphen inside a name part stays ("jean-luc picard").
-- (A name without a "-" has one key for good: nothing in it depends on the realm, so the answer is kept per spelling. A name
-- with a "-" may end in our own realm, which the game can still be telling us late, so it is worked out every time.)
local keyOf, keyCount = {}, 0
local keyHyphen, keyHyphenCount, keyHyphenRealm = {}, 0, nil
function W.Key(name)
	local plain = W.Str(name)
	if not plain then return nil end
	local cacheable = not plain:find("-", 1, true)
	if cacheable then
		local hit = keyOf[plain]
		if hit ~= nil then return hit or nil end
	else
		local r = type(GetNormalizedRealmName) == "function" and W.Str(GetNormalizedRealmName())
			or (type(GetRealmName) == "function" and W.Str(GetRealmName())) or ""
		if r ~= keyHyphenRealm then keyHyphen, keyHyphenCount, keyHyphenRealm = {}, 0, r end
		local hit = keyHyphen[plain]
		if hit ~= nil then return hit or nil end
	end
	name = W.SplitName(plain)
	if not name then return nil end
	local k = name:lower():gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
	k = k:gsub("%-+", "-"):gsub(" %-", " "):gsub("%- ", " "):gsub("^%-", ""):gsub("%-$", "")
	if k == "" then k = nil end
	if cacheable then
		if keyCount >= 4000 then keyOf, keyCount = {}, 0 end
		keyOf[plain] = k or false
		keyCount = keyCount + 1
	else
		if keyHyphenCount >= 2000 then keyHyphen, keyHyphenCount = {}, 0 end
		keyHyphen[plain] = k or false
		keyHyphenCount = keyHyphenCount + 1
	end
	return k
end

-- The name as a whisper macro line takes it: no spaces ("Anita-Lift"). Blizzard's chat
-- box reads both "First-Surname" and "First Surname"; only the first survives text after it.
function W.Tell(name)
	return (tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", "-"))
end
-- A unit's full name. Forever: the player's own UnitName carries both parts in its first
-- return; every other unit returns first name and surname separately.
function W.UnitName(unit)
	if type(UnitName) ~= "function" or not unit then return nil end
	local ok, first, surname = pcall(UnitName, unit)
	local res
	if ok then
		first, surname = W.Str(first), W.Str(surname)
		if first and first ~= UNKNOWNOBJECT and first ~= UNKNOWN and first ~= "Unknown" then
			res = surname and (first .. W.Sep() .. surname) or first
		end
	end
	return res
end

function W.Me() return W.myName or W.UnitName("player") or "?" end
