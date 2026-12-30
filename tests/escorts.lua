-- Run with Lua 5.1 from the project root. Independent addon namespaces, a
-- simulated WoW chat server, and manual party joins. No network or game I/O.
local function world()
    local clock, clients, messages = 1800000000, {}, {}
    local w = { party = {}, state = {} }
    function w.client(name, hunter)
        local H = { myName = name }
        local channel, event
        local env = setmetatable({}, { __index = _G })
        env.GetServerTime = function() return clock end
        env.GetTime = env.GetServerTime
        env.UnitFactionGroup = function() return "Alliance" end
        env.GetChannelName = function(n) return channel == n and 3 or 0 end
        env.JoinTemporaryChannel = function(n) channel = n end
        env.LeaveChannelByName = function() channel = nil end
        env.IsInGroup = function() return w.party[H.Key(name)] == true end
        env.CreateFrame = function()
            return { RegisterEvent = function() end, SetScript = function(_, _, callback) event = callback end }
        end
        env.C_ChatInfo = {
            RegisterAddonMessagePrefix = function() return true end,
            SendAddonMessage = function(prefix, wire, route, peer)
                if w.silent == name then return 0 end
                assert(#wire <= 255)
                for _, other in ipairs(clients) do
                    if (route == "CHANNEL" and channel and other.channel() == channel and peer == 3)
                        or (route == "WHISPER" and H.Key(peer) == H.Key(other.Me())) then
                        messages[#messages + 1] = { other, prefix, wire, route, name .. "-CAMWOW7", channel }
                    end
                end
                return 0
            end,
        }
        for _, source in ipairs({"Names", "Places", "Fares", "Transport", "Escorts"}) do
            local file = "Huber/" .. source .. ".lua"
            local chunk = assert(loadfile(file, "t", env))
            if setfenv then setfenv(chunk, env) end
            chunk("Huber", H)
        end
        H.channel = function() return channel end
        H.delivery = function(m)
            local broadcast = m[4] == "CHANNEL"
            event(nil, "CHAT_MSG_ADDON", m[2], m[3], m[4], m[5], nil, nil,
                broadcast and 3 or nil, broadcast and m[6] or nil)
        end
        H.HunterReady = function() return hunter, "Hunter required" end
        H.CanLead = function() return not w.blocked end
        H.FindUnit = function(player)
            local key = H.Key(player)
            if env.IsInGroup() and w.party[key] then return key end
        end
        H.GroupRoom = function()
            local slots = 4
            for key in pairs(w.party) do if key ~= H.Key(name) then slots = slots - 1 end end
            return slots
        end
        H.PackStatus = function(unit) return w.state[unit] or "Active" end
        H.InCombat = function(unit) return w.fighting==unit end
        H.Warning = function() return w.combat end
        H.Changed = function(text) if text then H.notice = text end end
        H.Init({})
        clients[#clients + 1] = H
        return H
    end
    function w.join(hunter, rider)
        w.party[hunter.Key(hunter.Me())] = true
        w.party[rider.Key(rider.Me())] = true
    end
    function w.flush()
        local n = 0
        while #messages > 0 do
            local m = table.remove(messages, 1)
            m[1].delivery(m)
            n = n + 1
            assert(n < 200, "Message loop")
        end
    end
    function w.wait(seconds)
        w.flush()
        for _ = 1, seconds do
            clock = clock + 1
            for _, client in ipairs(clients) do client.Tick() end
            w.flush()
        end
    end
    return w
end

local function draft(service, mode, cap)
    return { service = service, mode = mode, cap = cap, pickup = " sw ", dest = "bb" }
end
local function listing(rider) return rider.offers["trail guide"] end

-- Private route, search after opening, quote lock, party and combat gates,
-- confirmed trades (partial plus tip), rating and idempotent trip history.
do
    local w = world()
    local h = w.client("Trail Guide", true)
    local d = draft("Travel", "Route", 1)
    w.blocked = true
    assert(not h.OpenOffer(d, 7500))
    w.blocked = false
    assert(h.OpenOffer(d, 7500))
    w.wait(3)
    local p = w.client("Snow Fox")
    assert(not p.OpenOffer(d, 7500))
    assert(p.Search() and not p.Search())
    w.wait(3)
    local offer, o = listing(p), h.db.offer
    assert(offer.free == 1 and offer.rate == 7500 and offer.cap == 1)
    assert(offer.pickup == "Stormwind" and offer.dest == "Booty Bay")
    assert(h.db.routes[h.RouteKey(o)] == 7500)
    assert(p.Book(offer) and not p.Book(offer))
    p.Init(p.db) -- Saved state must survive a reload before the first tick.
    assert(p.db.booking and p.db.booking.stage == "Request")
    w.flush()
    local b, r = p.db.booking, o.roster[1]
    assert(b.stage == "Request" and r and not r.accepted and not h.Depart())
    assert(not p.Rate(5) and not h.MarkPaid(r))
    p.Receive("Someone Else", "S", b.id, b.req, "Arrived", "800", "50000")
    p.Receive(b.name, "S", b.id, b.req, "Arrived", "0", "50000")
    p.Receive(b.name, "S", b.id, b.req, "Running", "no", "0")
    p.Receive(b.name, "D", b.id, "1-1", "Closed")
    h.Receive("Someone Else", "C", b.id, b.req)
    assert(b.stage == "Request" and p.db.booking == b and #o.roster == 1)
    p.Receive(b.name,"S",b.id,b.req,"Arrived","86400","0")
    assert(b.stage=="Request")
    assert(h.Accept(r) and not h.Accept(r))
    w.flush()
    assert(not listing(p) and h.Seats(o) == 0)
    assert(not p.Ready() and not h.Depart())
    w.join(h, p)
    assert(not h.Depart() and p.Ready())
    w.flush()
    h.Receive(p.Me(), "Y", b.id, b.req, "garbage")
    h.Receive(p.Me(), "U", b.id, b.req)
    assert(r.ready and b.ready)
    w.combat = true
    assert(not h.Depart())
    w.combat = false
    w.fighting = "snow fox"
    assert(not h.Depart())
    w.fighting = nil
    w.state["snow fox"]="Missing"
    assert(not h.Depart())
    p.Receive(b.name,"S",b.id,b.req,"Running","500","0")
    assert(b.stage=="Pickup")
    w.state["snow fox"] = "Offline"
    assert(not h.Depart())
    w.state["snow fox"] = nil
    assert(h.Depart() and not h.Depart())
    w.wait(5)
    assert(b.stage == "Running" and b.rate == 7500)
    p.Receive(b.name, "S", b.id, b.req, "Pickup", "0", "0")
    assert(b.stage == "Running")
    h.Traded(p.Me(), 9000, 0)
    assert(r.paid == 0)
    w.wait(115)
    assert(h.Arrive() and not h.Arrive())
    w.wait(2)
    assert(b.stage == "Arrived" and b.duration == 120 and h.Due(o) == 7500)
    p.Receive(b.name, "S", b.id, b.req, "Arrived", "500", "9000")
    assert(b.duration == 120 and b.paid == 0)
    h.Traded("Wrong Person", 10000, 0)
    h.Traded(p.Me(), 10000, 10)
    assert(r.paid == 0)
    for _, amount in ipairs({2000, 6000}) do
        h.Traded(p.Me(), amount, 0)
        w.flush()
        p.Traded(h.Me(), 0, amount)
        assert(r.paid == b.paid)
    end
    assert(b.paid == 8000 and not h.MarkPaid(r))
    assert(not p.Rate(6) and p.Rate(4))
    w.wait(3)
    assert(#p.db.history == 1 and #h.db.history == 1)
    assert(h.db.history[1].stars == 4 and h.db.history[1].paid == 8000)
    assert(p.db.history[1].role == "Rider" and p.Totals() == 0)
    assert(h.Suggest("Travel", o.pickup, o.dest, "Route") == 7500)
    assert(h.CloseTrip())
    w.wait(2)
    assert(p.Rate(5)) -- A late rating still updates the original trip.
    w.flush()
    assert(h.db.history[1].stars == 5 and p.CloseTrip())
    assert(not h.Busy() and not p.Busy())
end

-- Five simultaneous requests, four places. Distinct surnames must keep the
-- passengers' fares separate, even with identical timestamps and request IDs.
do
    local w = world()
    local h = w.client("Trail Guide", true)
    local p = {}
    for i, surname in ipairs({"Ash", "Birch", "Cedar", "Elm", "Oak"}) do
        p[i] = w.client("Kit " .. surname)
        assert(p[i].TransportStart())
    end
    w.wait(2)
    assert(h.OpenOffer(draft("Protection", "Hourly", 4), 20000))
    w.wait(3)
    for _, passenger in ipairs(p) do assert(passenger.Book(listing(passenger))) end
    w.wait(5)
    local o = h.db.offer
    assert(#o.roster == 5 and h.Seats(o) == 4)
    for i = 1, 4 do
        assert(h.Accept(o.roster[i]))
        assert(h.Seats(o) == 4 - i)
    end
    w.wait(8)
    assert(#o.roster == 4 and not p[5].Busy() and not listing(p[5]))
    for i = 1, 4 do
        assert(p[i].db.booking.stage == "Pickup")
        w.join(h, p[i])
        assert(p[i].Ready())
    end
    w.flush()
    assert(h.Depart())
    w.wait(900)
    for i = 1, 4 do assert(p[i].db.booking.stage == "Running") end
    assert(h.Arrive() and h.Due(o) == 5000)
    w.wait(6)
    for i = 1, 4 do
        assert(p[i].db.booking.stage == "Arrived" and p[i].Due(p[i].db.booking) == 5000)
        if i == 1 then assert(h.MarkPaid(o.roster[i]))
        else h.Traded(p[i].Me(), 5000, 0) end
        assert(p[i].Rate(i + 1))
    end
    w.wait(6)
    local earned, runs, seconds, outstanding = h.Totals()
    assert(earned == 20000 and runs == 1 and seconds == 900 and outstanding == 0)
    assert(#h.db.history == 4)
    for i = 1, 4 do
        assert(o.roster[i].stars == i + 1 and p[i].db.booking.paid == 5000)
        assert(#p[i].db.history == 1 and p[i].db.history[1].stars == i + 1)
    end
end

-- An already full five-player party needs no new invites. Only those
-- actually in the group may book when there is no public seat left.
do
    local w = world()
    local h, other = w.client("Full Party",true), w.client("Outside Group")
    assert(other.TransportStart())
    local guests={}
    for i, suffix in ipairs({"Apple","Pear","Fig","Berry"}) do
        guests[i]=w.client("Blue "..suffix)
        w.join(h,guests[i])
        assert(guests[i].TransportStart())
    end
    assert(h.GroupRoom()==0)
    assert(h.OpenOffer(draft("Travel","Flat",4),2500))
    w.wait(4)
    assert(not other.offers["full party"])
    for _,p in ipairs(guests) do assert(p.Book(p.offers["full party"])) end
    w.wait(4)
    for _,r in ipairs(h.db.offer.roster) do assert(h.Accept(r)) end
    w.wait(7)
    for _,p in ipairs(guests) do assert(p.Ready()) end
    w.flush()
    assert(#h.db.offer.roster==4 and h.Depart())
end

-- Flight tour uses one agreed fare. Delayed statuses cannot reverse a stop.
do
    local w=world()
    local h,p=w.client("Trail Guide",true),w.client("Tower Climber")
    local d=draft("Flight tour","Flat",1)
    d.pickup,d.dest=h.TourExample()
    assert(p.TransportStart() and h.OpenOffer(d,30000))
    w.wait(4)
    assert(p.Book(listing(p)))
    w.wait(2)
    assert(h.Accept(h.db.offer.roster[1]))
    w.wait(2)
    w.join(h,p)
    assert(p.Ready())
    w.wait(2)
    assert(h.Depart())
    w.wait(30)
    local b=p.db.booking
    assert(p.NextStop(b)=="Sentinel Hill" and not h.Arrive())
    assert(h.Advance())
    w.wait(30)
    assert(p.NextStop(b)=="Darkshire")
    p.Receive(b.name,"S",b.id,b.req,"Running","20","0","1")
    assert(b.leg==2 and h.Advance())
    w.wait(20)
    assert(p.NextStop(b)=="Lakeshire" and h.Arrive())
    w.wait(2)
    assert(p.Due(b)==30000 and b.stage=="Arrived")
end

-- Changed quotes, rider and hunter cancellations, malformed listings, no
-- reply, unanswered requests, stale advertisements and reload expiry.
for _, action in ipairs({"changed", "cancel", "decline", "close", "timeout", "silent", "stale"}) do
    local w = world()
    local h, p = w.client("Trail Guide", true), w.client("Pine Cone")
    assert(p.TransportStart())
    w.wait(2)
    assert(h.OpenOffer(draft("Flight tour", "Flat", 1), 30000))
    w.wait(3)
    local o, ad = h.db.offer, listing(p)
    assert(ad and ad.service == "Flight tour" and ad.mode == "Flat")
    for _, bad in ipairs({"-1", "nan", "1.1", "1000000000"}) do
        p.Receive(h.Me(), "A", ad.id, ad.service, ad.pickup, ad.dest, ad.mode, bad, "1", "1")
    end
    p.Receive(h.Me(), "A", ad.id, ad.service, "|Tbad", ad.dest, ad.mode, "4", "1", "1")
    p.Receive(h.Me(), "A", ad.id, ad.service, ad.pickup, ad.dest, ad.mode, "4", "1", "2")
    assert(listing(p) == ad)
    if action == "stale" then
        w.silent = h.Me()
        w.wait(76)
        assert(not listing(p) and not p.Book(ad))
        h.db.seen = h.Now() - 601
        h.Init(h.db)
        assert(not h.Busy())
    else
        if action == "changed" then ad.rate = 1 end
        if action == "silent" then w.silent = h.Me() end
        assert(p.Book(ad))
        w.flush()
        if action == "cancel" then assert(p.CloseTrip())
        elseif action == "decline" then assert(h.Decline(o.roster[1]))
        elseif action == "close" then assert(h.CloseTrip())
        elseif action == "timeout" or action == "silent" then w.wait(94) end
        w.wait(3)
        assert(not p.Busy() and (not h.Busy() or #o.roster == 0), action)
        assert(#p.db.history == 0 and #h.db.history == 0)
    end
end
print("Escorts OK (private, four passengers, payments, ratings, cancellation, expiry)")
