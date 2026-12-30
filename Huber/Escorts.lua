-- SPDX-License-Identifier: GPL-3.0-only
-- Huber escort lifecycle. All changes to party membership, movement, spells
-- and trades require player input. One immutable quote per departure.
local _, H = ...
local max, min, floor = math.max, math.min, math.floor
local services = { Travel=true, Protection=true, ["Flight tour"]=true }
local modes = { Flat=true, Route=true, Hourly=true }
local phases = { Request=1, Pickup=2, Running=3, Arrived=4 }
local TTL, TIMEOUT, LIMIT = 75, 90, 86400
local offers, lastReply = {}, {}
local nextAd, nextPoll, nextLook = 0, 0, 0
H.offers = offers

function H.Now() return GetServerTime and GetServerTime() or time() end
local function signal(message)
    if H.Changed then H.Changed(message) end
end
local function whole(value, low, high)
    local n = tonumber(value)
    if n and n >= low and n <= high and floor(n)==n then return n end
end
local function validID(id)
    return type(id)=="string" and #id <= 30 and id:match("^%d+%-%d+$")
end
local function fresh()
    H.db.serial = ((H.db.serial or 0) + 1) % 10000000
    return H.Now() .. "-" .. H.db.serial
end
function H.Clean(s)
    if type(s)~="string" or s:find("[%c|~%%]") then return "" end
    return (s:gsub("^%s+",""):gsub("%s+$",""):gsub("%s+"," "))
end
function H.StopName(s)
    s=H.Clean(s)
    local p=H.Place(s)
    return p and p.name or s
end
-- A flight tour carries its ordered stops inside the original quote. The
-- hunter advances the whole party after everyone has visited the NPC.
function H.TourExample()
    if UnitFactionGroup("player")=="Horde" then
        return "Orgrimmar","Ratchet > Crossroads > Camp Taurajo"
    end
    return "Stormwind","Sentinel Hill > Darkshire > Lakeshire"
end
local function stopsFor(service,dest)
    if service~="Flight tour" then return {dest} end
    local stops={}
    for part in (dest..">"):gmatch("([^>]*)>") do
        local value=H.StopName(part)
        if value=="" or #stops>=5 then return end
        stops[#stops+1]=value
    end
    return stops
end
function H.NextStop(t)
    local n=t.leg or 1
    return t.stops and t.stops[n] or t.dest,n,t.stops and #t.stops or 1
end
function H.RouteKey(t)
    return table.concat({t.service,H.StopName(t.pickup):lower(),H.StopName(t.dest):lower()}, "\n")
end
function H.RateText(t)
    return H.Gold(t.rate)..(t.mode=="Hourly" and "/hr" or "")
end
function H.Elapsed(t)
    if t.duration then return t.duration end
    local stop=H.Now()
    if t==H.db.booking and t.seen then stop=min(stop,t.seen+50) end
    return t.started and min(LIMIT, max(1,stop-t.started)) or 0
end
function H.Due(t) return H.Fare(t.mode,t.rate,H.Elapsed(t)) end
function H.Duration(s)
    s=floor(max(0,s or 0))
    return ("%d:%02d:%02d"):format(floor(s/3600),floor(s/60)%60,s%60)
end

local function spec(id,service,pickup,dest,mode,rate,cap)
    rate,cap = whole(rate,0,999999999),whole(cap,1,4)
    if not (validID(id) and services[service] and modes[mode] and rate and (cap==1 or cap==4)) then return end
    if H.Clean(pickup)=="" or H.Clean(dest)=="" or pickup~=H.Clean(pickup) or dest~=H.Clean(dest)
        or #pickup>56 or #dest>56 then return end
    local stops=stopsFor(service,dest)
    if not stops or #stops==0 then return end
    return {id=id, service=service, pickup=pickup, dest=dest, mode=mode, rate=rate, cap=cap,stops=stops,leg=1}
end
function H.Init(db)
    H.db = db
    db.history,db.rates,db.routes,db.favorites = db.history or {},db.rates or {},db.routes or {},db.favorites or {}
    db.draft = db.draft or {service="Travel",mode="Route",cap=1,pickup="",dest=""}
    if not db.seen or math.abs(H.Now()-db.seen)>600 then
        db.offer,db.booking=nil,nil
    end
    if db.offer or db.booking then H.TransportStart() end
end
function H.Busy() return H.db.offer or H.db.booking end
function H.Search()
    local ok,why=H.TransportStart()
    if not ok then return false,why end
    if H.Now() < nextLook then return false,"Checking for hunters. Try again shortly." end
    nextLook=H.Now()+12
    return H.Send(nil,"Q")
end
local function seats(o,who)
    if o.stage~="Pickup" or not H.CanLead() then return 0,0 end
    local count,reserved=0,0
    for _,r in ipairs(o.roster) do
        if r.accepted then
            count=count+1
            if not H.FindUnit(r.name) then reserved=reserved+1 end
        end
    end
    local public=max(0,min(o.cap-count,H.GroupRoom()-reserved))
    -- Riders already in this party can book without using another invite.
    local party=max(0,min(o.cap-count,4-H.GroupRoom()-(count-reserved)))
    if who and H.FindUnit(who) then return party,party end
    return public,party
end
H.Seats = seats
local function list(o,peer)
    local free,party=seats(o)
    if not peer then nextAd=H.Now()+28 end
    if (free>0 or party>0) and #o.roster<8 then
        return H.Send(peer,"A",o.id,o.service,o.pickup,o.dest,o.mode,o.rate,o.cap,free,party)
    end
    if not peer then return H.Send(nil,"X",o.id) end
end
function H.OpenOffer(d,rate)
    if H.Busy() then return false,"Finish the current trip first." end
    local ok,why=H.HunterReady()
    if not ok then return false,why end
    ok,why=H.CanLead()
    if not ok then return false,why end
    local o=spec(fresh(),d.service,H.StopName(d.pickup),H.StopName(d.dest),d.mode,rate,d.cap)
    if not o then return false,"Check both stops and your fare." end
    ok,why=H.TransportStart()
    if not ok then return false,why end
    o.roster,o.stage={}, "Pickup"
    ok,why=list(o)
    if not ok then return false,why end
    H.db.offer=o
    H.db.seen=H.Now()
    local key=H.RouteKey(o)
    if o.mode=="Route" then H.db.routes[key]=o.rate else H.db.rates[o.service..o.mode]=o.rate end
    signal()
    return true
end
function H.Book(d)
    if H.Busy() then return false,"Finish the current trip first." end
    if not d or offers[H.Key(d.name)]~=d or H.Now()-d.seen>TTL then return false,"Refresh to check this listing." end
    if IsInGroup and IsInGroup() and not H.FindUnit(d.name) then return false,"Leave your other group first." end
    local b=spec(d.id,d.service,d.pickup,d.dest,d.mode,d.rate,d.cap)
    if not b then return false,"Listing expired." end
    b.name,b.req,b.stage,b.seen,b.paid=d.name,fresh(),"Request",H.Now(),0
    H.db.booking,H.db.seen=b,H.Now()
    local ok,why=H.Send(b.name,"R",b.id,b.req,b.service,b.pickup,b.dest,b.mode,b.rate,b.cap)
    if not ok then H.db.booking=nil return false,why end
    nextPoll=H.Now()+18
    signal()
    return true
end
local function find(o,key,req)
    for i,r in ipairs(o.roster) do
        if H.Key(r.name)==key and (not req or req==r.req) then return r,i end
    end
end
local function status(o,r)
    return H.Send(r.name,"S",o.id,r.req,r.accepted and o.stage or "Request",H.Elapsed(o),r.paid,o.leg)
end
local function remove(o,r,reason)
    local target,i=find(o,H.Key(r.name),r.req)
    if not target then return end
    table.remove(o.roster,i)
    if reason then H.Send(r.name,"D",o.id,r.req,reason) end
end
local function declineWaiting(o,all)
    for i=#o.roster,1,-1 do
        local r=o.roster[i]
        if not r.accepted and (all or seats(o,r.name)==0) then remove(o,r,"Full") end
    end
end
function H.Accept(r)
    local o=H.db.offer
    if not o or o.stage~="Pickup" or r.accepted or find(o,H.Key(r.name),r.req)~=r then return false,"Request ended." end
    if seats(o,r.name)<1 then return false,"No free seats. Check your party." end
    r.accepted=true
    local ok,why=status(o,r)
    if not ok then r.accepted=nil return false,why end
    declineWaiting(o)
    list(o)
    signal()
    return true
end
function H.Decline(r)
    local o=H.db.offer
    if not o or o.stage~="Pickup" then return false,"Trip already started." end
    remove(o,r,"Declined")
    list(o)
    signal()
    return true
end
function H.Ready()
    local b=H.db.booking
    if not b or b.stage~="Pickup" or not H.FindUnit(b.name) then return false,"Join the hunter's party first." end
    local ready=not b.ready
    local ok,why=H.Send(b.name,"Y",b.id,b.req,ready and 1 or 0)
    if ok then
        b.ready=ready
        b.readyAt=ready and H.Now() or nil
        signal()
    end
    return ok,why
end
function H.Depart()
    local o=H.db.offer
    if not o or o.stage~="Pickup" then return false,"Open your route first." end
    local ok,why=H.HunterReady()
    if not ok then return false,why end
    if H.InCombat("player") then return false,"Wait until combat ends." end
    if H.PackStatus("player")=="Missing" then return false,"Activate Aspect of the Pack first." end
    local joined=0
    for _,r in ipairs(o.roster) do
        if r.accepted then
            local unit=H.FindUnit(r.name)
            if not unit then return false,"Invite all accepted riders first." end
            if H.InCombat(unit) then return false,"Wait until riders leave combat." end
            local state=H.PackStatus(unit)
            if state=="Offline" or state=="Dead" then return false,"Wait for your riders to return." end
            if state=="Missing" then return false,"Regroup until each rider has Pack." end
            if not r.ready then return false,"Wait for each rider to tap Ready." end
            joined=joined+1
        end
    end
    if joined==0 then return false,"Accept a rider first." end
    if H.Warning() then return false,"Wait until combat ends." end
    declineWaiting(o,true)
    o.stage,o.started="Running",H.Now()
    H.Send(nil,"X",o.id)
    for _,r in ipairs(o.roster) do status(o,r) end
    signal()
    return true
end
local function record(t,r)
    local rider=not r
    r=r or t
    local runID=(rider and H.Key(t.name) or H.Key(H.Me()))..":"..t.id
    local row=H.Record({id=runID..":"..H.Key(rider and H.Me() or r.name)..":"..r.req,
        runID=runID, role=rider and "Rider" or "Hunter",name=r.name,service=t.service,
        pickup=t.pickup,dest=t.dest,mode=t.mode,rate=t.rate,duration=t.duration,
        due=H.Due(t),paid=r.paid,at=t.arrived,stars=r.stars})
    row.offerID,row.req=t.id,r.req
    return row
end
function H.Advance()
    local o=H.db.offer
    if not o or o.stage~="Running" or o.leg>=#o.stops then return false,"No more stops." end
    o.leg=o.leg+1
    for _,r in ipairs(o.roster) do status(o,r) end
    signal()
    return true
end
function H.Arrive()
    local o=H.db.offer
    if not o or o.stage~="Running" then return false,"Start the escort first." end
    if o.leg<#o.stops then return false,"Finish the flight tour first." end
    o.duration,o.arrived,o.stage=H.Elapsed(o),H.Now(),"Arrived"
    for _,r in ipairs(o.roster) do record(o,r) status(o,r) end
    signal()
    return true
end
function H.MarkPaid(r,amount)
    local o=H.db.offer
    if not o or o.stage~="Arrived" or find(o,H.Key(r.name),r.req)~=r then return false,"No matching fare." end
    if r.paid>=H.Due(o) then return false,"Already settled." end
    r.paid=amount and (r.paid+amount) or H.Due(o)
    record(o,r)
    status(o,r)
    signal("Payment recorded for "..H.SplitName(r.name))
    return true
end
function H.Traded(name,received,given)
    if not H.db then return end
    local o,b=H.db.offer,H.db.booking
    if o and o.stage=="Arrived" and received>0 and given==0 then
        local r=find(o,H.Key(name))
        if r then H.MarkPaid(r,received) end
    elseif b and b.stage=="Arrived" and given>0 and received==0 and H.Key(name)==H.Key(b.name) then
        b.given=(b.given or 0)+given
        b.paid=max(b.given,b.paid)
        record(b)
        signal("Trade recorded.")
    end
end
function H.Rate(stars)
    local b=H.db.booking
    if not b or b.stage~="Arrived" or not whole(stars,1,5) then return false,"Finish a ride first." end
    local ok,why=H.Send(b.name,"T",b.id,b.req,stars)
    if ok then b.stars=stars record(b) signal() end
    return ok,why
end
function H.CloseTrip()
    local o,b=H.db.offer,H.db.booking
    if o then
        H.Send(nil,"X",o.id)
        for _,r in ipairs(o.roster) do
            if o.stage=="Arrived" then status(o,r) else H.Send(r.name,"D",o.id,r.req,"Closed") end
        end
        H.db.offer=nil
    elseif b then
        if b.stage~="Arrived" then H.Send(b.name,"C",b.id,b.req) end
        H.db.booking=nil
    end
    signal()
    return true
end

local reasons={Full="No seats left.", Declined="Request declined.", Closed="Escort closed.", Changed="Route changed. Refresh.", Timeout="Request expired."}
local function receiveRequest(sender,key,id,req,service,pickup,dest,mode,rate,cap)
    local o=H.db.offer
    if not validID(id) or not validID(req) or not o then return end
    local r=find(o,key)
    if r and r.req==req and o.id==id then return status(o,r) end
    if r or id~=o.id or service~=o.service or pickup~=o.pickup or dest~=o.dest or mode~=o.mode
        or tonumber(rate)~=o.rate or tonumber(cap)~=o.cap then
        H.Send(sender,"D",id,req,"Changed")
    elseif seats(o,sender)<1 or #o.roster>=8 then
        H.Send(sender,"D",id,req,"Full")
    else
        r={name=sender,req=req,paid=0,at=H.Now()}
        o.roster[#o.roster+1]=r
        status(o,r)
        signal("Escort request from "..H.SplitName(sender))
    end
end
local function receiveStatus(b,stage,sec,paid,leg)
    sec,paid=whole(sec,0,LIMIT),whole(paid,0,99999999999)
    leg=whole(leg or 1,b.leg,#b.stops)
    if not leg or (stage=="Arrived" and leg<#b.stops) then return end
    if not sec or not paid or not phases[stage] or phases[stage]<phases[b.stage] then return end
    if stage=="Running" or stage=="Arrived" then
        if not b.readyAt or not b.ready or sec==0 or sec>H.Now()-b.readyAt+5 then return end
    end
    if b.duration and sec~=b.duration then return end
    local changed=b.stage~=stage
    b.stage,b.seen,b.leg=stage,H.Now(),leg
    if stage=="Running" then b.started=H.Now()-sec end
    if stage=="Arrived" then
        b.duration,b.arrived,b.paid=sec,b.arrived or H.Now(),max(b.paid,paid)
        record(b)
    end
    signal(changed and ("Escort  /  "..stage) or nil)
end
local function receiveRating(key,id,req,value)
    local stars=whole(value,1,5)
    if not stars then return end
    for _,row in ipairs(H.db.history) do
        if row.role=="Hunter" and row.offerID==id and row.req==req and H.Key(row.name)==key then
            row.stars=stars
            local o=H.db.offer
            local r=o and o.id==id and find(o,key,req)
            if r then r.stars=stars end
            signal()
            return
        end
    end
end
function H.Receive(sender,kind,id,req,a,b,c,d,e,f,g)
    if not H.db then return end
    local key=H.Key(sender)
    if not key or key==H.Key(H.Me()) then return end
    local o,booking,now=H.db.offer,H.db.booking,H.Now()
    if kind=="A" then
        local t=spec(id,req,a,b,c,d,e)
        if not t or not whole(f,0,t.cap) or (g and not whole(g,0,t.cap)) then return end
        local free=tonumber(f)
        if g and H.FindUnit(sender) then free=math.max(free,tonumber(g)) end
        if free==0 then offers[key]=nil signal() return end
        t.name,t.free,t.seen=sender,free,now
        offers[key]=t
        signal()
    elseif kind=="X" then
        if offers[key] and offers[key].id==id then offers[key]=nil signal() end
    elseif kind=="Q" then
        if o and o.stage=="Pickup" and (lastReply[key] or 0)<=now then
            lastReply[key]=now+15
            list(o,sender)
        end
    elseif kind=="R" then
        receiveRequest(sender,key,id,req,a,b,c,d,e,f)
    elseif kind=="T" then
        receiveRating(key,id,req,a)
    elseif booking and H.Key(booking.name)==key and booking.id==id and booking.req==req then
        if kind=="D" and reasons[a] and booking.stage~="Arrived" then
            H.db.booking=nil
            offers[key]=nil
            signal(reasons[a])
        elseif kind=="S" then receiveStatus(booking,a,b,c,d) end
    elseif o and o.id==id and validID(req) then
        local r=find(o,key,req)
        if not r then return end
        if kind=="C" and o.stage~="Arrived" then
            remove(o,r)
            if o.stage=="Pickup" then list(o) elseif #o.roster==0 then H.db.offer=nil end
            signal("Passenger cancelled.")
        elseif kind=="Y" and r.accepted and o.stage=="Pickup" and (a=="0" or a=="1") then
            r.ready=(a=="1")
            signal()
        elseif kind=="U" then
            if r.accepted and o.stage=="Pickup" and (a=="0" or a=="1") then r.ready=a=="1" end
            status(o,r)
        end
    end
end
function H.Tick()
    local now,o,b=H.Now(),H.db.offer,H.db.booking
    H.TransportTick()
    if o or b then H.db.seen=now end
    for k,t in pairs(offers) do if t.seen+TTL<now then offers[k]=nil signal() end end
    for k,t in pairs(lastReply) do if t<now then lastReply[k]=nil end end
    if o and o.stage=="Pickup" then
        for i=#o.roster,1,-1 do
            local r=o.roster[i]
            if not r.accepted and now-r.at>TIMEOUT then remove(o,r,"Timeout") signal() end
        end
        if now>=nextAd then list(o) end
    elseif b and (b.stage~="Arrived" or (b.paid<H.Due(b) and now-b.arrived<180)) then
        if b.stage=="Request" and now-b.seen>TIMEOUT then
            H.CloseTrip()
            signal("No reply. Try another hunter.")
        elseif now>=nextPoll then
            H.Send(b.name,"U",b.id,b.req,b.ready and 1 or 0)
            nextPoll=now+18
        end
    end
end
