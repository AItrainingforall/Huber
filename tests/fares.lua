-- Run from the project root with Lua 5.1.
local H = { db = {} }
assert(loadfile("Huber/Fares.lua"))("Huber", H)

assert(H.Gold(0) == "0g")
assert(H.Gold(10500) == "1g 5s")
assert(H.Gold(12) == "12c")
assert(H.ParseMoney("0") == 0)
assert(H.ParseMoney("1g 5s") == 10500)
assert(H.ParseMoney("50s") == 5000)
assert(H.ParseMoney("1.25") == 12500)
assert(H.ParseMoney(" .0025G ") == 25)
assert(H.ParseMoney("3 G 2 S 1 C") == 30201)
assert(H.ParseMoney("2g0.5s") == 20050)
assert(H.ParseMoney("99999.9999") == 999999999)
for _, bad in ipairs({ "", " ", "1 2", "-1g", "1g1g", "2s5g", "1g e", "1,25", "1e6", "1.2.5",
    "3g 1", "0.1c", "1.00001", "1.000s", "1.1g2s", "100000", "1g|r" }) do
    assert(H.ParseMoney(bad) == nil, bad)
end
for i = 0, 1000000, 73 do
    assert(H.ParseMoney(H.Gold(i)) == i)
end

assert(H.Fare("Flat", 4000, 120) == 4000)
assert(H.Fare("Route", 4000, 120) == 4000)
assert(H.Fare("Hourly", 20000, 0) == 0)
assert(H.Fare("Hourly", 20000, 1) == 333)
assert(H.Fare("Hourly", 20000, 60) == 333)
assert(H.Fare("Hourly", 20000, 61) == 339)
assert(H.Fare("Hourly", 20000, 1800) == 10000)
assert(H.Fare("Hourly", 20000, 3690) == 20500)
assert(H.Fare("Hourly", 30, 60) == 1)

local function suggest()
    return H.Suggest("Travel", "Goldshire", "Westfall", "Route")
end
assert(suggest() == 7500)
assert(H.Suggest("Protection", "", "", "Hourly") == 20000)
assert(H.Suggest("Flight tour", "", "", "Flat") == 30000)
H.db.baselines = { Travel = { Flat = 0, Route = 12000 } }
assert(H.Suggest("Travel", "", "", "Flat") == 0)
assert(suggest() == 12000)

local function ride(id, runID, amount, paid, role, duration)
    return { id = id, runID = runID, role = role or "Hunter", pickup = " GOLDSHIRE ",
        dest = "Westfall", at = 200 + id, service = "Travel", mode = "Route", rate = amount,
        paid = paid, duration = duration or 120, name = "Traveler" .. id }
end

local first = ride(1, "group", 5000, 12000)
H.Record(first)
first.name = "Changed"
assert(H.db.history[1].name == "Traveler1")
assert(suggest() == 5000) -- tip excluded
H.Record(ride(2, "group", 5000, 1000, "Hunter", 140))
H.Record(ride(3, "solo", 10000, 10000, "Rider"))
local earned, runs, seconds, outstanding = H.Totals()
assert(earned == 13000 and runs == 1 and seconds == 140 and outstanding == 4000)
assert(suggest() == 5000)
H.Record({ id = 2, paid = 5000 })
H.Record({ id = 2, paid = 5000, stars = 5 })
assert(#H.db.history == 3 and H.db.history[1].id == 3)
assert(H.db.history[2].paid == 5000 and H.db.history[2].stars == 5)
assert(H.db.history[2].role == "Hunter")
H.Record(ride(4, nil, 9000, 9000))
H.Record(ride(5, nil, 30000, 100))
H.Record(ride(6, nil, 0, 1000))
assert(suggest() == 7000) -- average of 5000 and 9000, group only once
assert(H.Suggest("Travel", "Westfall", "Goldshire", "Route") == 12000)
assert(H.Suggest("Travel", "Goldshire", "Westfall", "Flat") == 0)
earned, runs, seconds, outstanding = H.Totals()
assert(earned == 27100 and runs == 4 and seconds == 500 and outstanding == 29900)
for i = 7, 610 do H.Record(ride(i, nil, i, i)) end
assert(suggest() == 606)
assert(#H.db.history == 500 and H.db.history[500].id == 111)
assert(H.Totals() == (610 + 111) * 250)
print("Fares tests passed")
