-- SPDX-License-Identifier: GPL-3.0-only
-- Huber, modified 2026-12-30. Money formatting and parsing adapted from
-- Wuber 3.0.1 by Anita Lift (Core/Runtime.lua). Escort fares and ledger added.
local _, H = ...
local floor, max = math.floor, math.max
local MAX_RATE, MAX_ROWS = 999999999, 500

local function whole(n)
    n = tonumber(n)
    return n and n >= 0 and n < math.huge and floor(n + 0.5) or 0
end

function H.Gold(copper)
    copper = whole(copper)
    if copper == 0 then return "0g" end
    local g, s, c = floor(copper / 10000), floor(copper % 10000 / 100), copper % 100
    local out = {}
    if g > 0 then out[#out + 1] = g .. "g" end
    if s > 0 then out[#out + 1] = s .. "s" end
    if c > 0 then out[#out + 1] = c .. "c" end
    return table.concat(out, " ")
end

-- Bare numbers mean gold. Never silently discard fractional copper, a typo
-- midway through a price or repeated denominations in the hunter's input.
local scales = { g = 10000, s = 100, c = 1 }
function H.ParseMoney(text)
    if type(text) ~= "string" or #text > 64 then return nil end
    local t = text:lower():match("^%s*(.-)%s*$")
    if t:match("^%d*%.?%d+$") then t = t .. "g" end
    local total, previous = 0, math.huge
    while t ~= "" do
        local amount, unit, rest = t:match("^(%d*%.?%d+)%s*([gsc])%s*(.*)$")
        if not unit or scales[unit] >= previous then return nil end
        local fraction = amount:match("%.(%d+)$")
        if fraction and (#fraction > (unit == "g" and 4 or 2) or unit == "c" or rest ~= "") then return nil end
        total = total + floor(tonumber(amount) * scales[unit] + 0.5)
        if total > MAX_RATE then return nil end
        previous, t = scales[unit], rest
    end
    if previous < math.huge then return total end
end

function H.Fare(mode, rate, elapsedSeconds)
    rate = whole(rate)
    if mode ~= "Hourly" then return rate end
    local elapsed = tonumber(elapsedSeconds) or 0
    if elapsed <= 0 or elapsed >= math.huge or elapsed ~= elapsed then return 0 end
    return floor(rate * max(elapsed, 60) / 3600 + 0.5)
end

-- Starter prices in copper per passenger. A character may override individual
-- entries via H.db.baselines[service][mode], including with a zero fare.
local defaults = {
    Travel          = { Flat = 2500,  Route = 7500,  Hourly = 20000 },
    Protection      = { Flat = 15000, Route = 15000, Hourly = 20000 },
    ["Flight tour"] = { Flat = 30000, Route = 30000, Hourly = 30000 },
}

local function history()
    if type(H.db.history) ~= "table" then H.db.history = {} end
    return H.db.history
end

local function place(name)
    return (tostring(name or ""):lower():match("^%s*(.-)%s*$"):gsub("%s+", " "))
end

function H.Suggest(service, pickup, dest, mode)
    if mode == "Route" and place(pickup) ~= "" and place(dest) ~= "" then
        local from, to = place(pickup), place(dest)
        local prices, seen = {}, {}
        for _, row in ipairs(history()) do
            local id = row.runID or row.id
            if row.role == "Hunter" and row.service == service and id and not seen[id]
                and row.due > 0 and row.due <= MAX_RATE and row.paid >= row.due
                and place(row.pickup) == from and place(row.dest) == to then
                -- Count a full party once. Extra gold in a trade is a tip.
                seen[id] = true
                prices[#prices + 1] = row.due
                if #prices == 9 then break end
            end
        end
        local n = #prices
        if n > 0 then
            table.sort(prices)
            local median = (prices[floor((n+1)/2)] + prices[floor((n+2)/2)]) / 2
            return whole(median), n == 1 and "Last paid run" or "Median of " .. n .. " paid runs"
        end
    end
    local custom = H.db.baselines and H.db.baselines[service]
    local rate = custom and tonumber(custom[mode])
    if rate and rate >= 0 and rate <= MAX_RATE then return whole(rate), "Your starting rate" end
    local rates = defaults[service] or defaults.Travel
    return rates[mode] or rates.Flat, "Suggested starting rate"
end

-- Store a snapshot without retaining runtime tables or frame references.
-- A payment or rating updates the original trip, even if other trips finished
-- since. paid is the cumulative amount received, including any tip.
local fields = { "name", "service", "pickup", "dest", "mode", "runID" }
function H.Record(trip)
    if type(trip) ~= "table" or not trip.id or trip.id == "" then return nil end
    local rows, row = history()
    for i, old in ipairs(rows) do
        if old.id == trip.id then
            row = table.remove(rows, i)
            break
        end
    end
    if not row then
        if trip.role ~= "Hunter" and trip.role ~= "Rider" then return nil end
        row = { id = trip.id, role = trip.role }
    end
    for _, key in ipairs(fields) do
        local value = trip[key]
        if type(value) == "string" or type(value) == "number" then row[key] = value end
    end
    row.at = whole(trip.at or row.at or (time and time()))
    row.rate = whole(trip.rate or row.rate)
    row.duration = whole(trip.duration or row.duration)
    row.due = whole(trip.due or row.due or H.Fare(row.mode, row.rate, row.duration))
    row.paid = whole(trip.paid or row.paid)
    local stars = whole(trip.stars)
    if stars >= 1 and stars <= 5 then row.stars = stars end
    local index = 1
    while rows[index] and rows[index].at > row.at do index = index + 1 end
    table.insert(rows, index, row)
    while #rows > MAX_ROWS do table.remove(rows) end
    return row
end

function H.Totals()
    local earned, runs, seconds, outstanding = 0, 0, 0, 0
    local durations = {}
    for _, row in ipairs(history()) do
        if row.role == "Hunter" then
            earned = earned + row.paid
            outstanding = outstanding + max(0, row.due - row.paid)
            local id = row.runID or row.id
            if not durations[id] then runs = runs + 1 end
            durations[id] = max(durations[id] or 0, row.duration)
        end
    end
    for _, duration in pairs(durations) do seconds = seconds + duration end
    return earned, runs, seconds, outstanding
end
