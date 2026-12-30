-- SPDX-License-Identifier: GPL-3.0-only
-- Huber phone screens. The controls for invites and trades run only on click.
local _,H=...
local U=H.UI
local label,button,card,img=U.Label,U.Button,U.Card,U.Image
local function title(s) label(s,18,69,324,30,20,"white",true) end
local function small(s,y,c) label(s,19,y,322,20,12,c or "muted") end
local function center(s,y,c,size) label(s,18,y,324,24,size or 13,c or "muted",true,"CENTER") end
local function action(s,fn) button(s,18,489,324,43,fn,"gold",15) end
local function short(name) return H.SplitName(name) or name end
local function money(t) return t.rate==0 and "Free" or H.RateText(t) end
local function kind(t) return t.cap==1 and "Private" or "Group" end
local function group(keys,selected,y,fn,x,w)
    x,w=x or 18,w or 324
    local width=(w-5*(#keys-1))/#keys
    for i,k in ipairs(keys) do
        local choice=k
        button(k,x+(i-1)*(width+5),y,width,33,function() U.Blur() fn(choice) end,
            k==selected and "accent" or "card",12)
    end
end
local function matches(text,q)
    return (text or ""):lower():find(q,1,true)~=nil
end
local function lookup(s)
    local p=H.Place(s)
    return (p and p.name or s):lower()
end

-- The same route ticket is used for reviewing a quote and riding.
local function ticket(t,y)
    card(16,y,328,144,"panel",19)
    img("ms_pin",27,y+13,22,22,"accent")
    label("PICKUP",57,y+9,122,18,11,"muted",true)
    label(t.pickup,57,y+26,259,23,16,"white",true)
    local stop,n,total=H.NextStop(t)
    label(total>1 and ("STOP "..n.." OF "..total) or "DESTINATION",57,y+54,190,17,11,"muted",true)
    img("ms_pin",27,y+64,22,22,"gold")
    label(stop,57,y+71,259,23,16,"white",true)
    card(25,y+101,310,34,"card",11)
    label(t.mode.."  /  Per rider",36,y+102,146,32,12,"muted")
    label(money(t),180,y+102,142,32,15,"gold",true,"RIGHT")
end
local function cancel(t)
    U.Confirm(t.stage=="Arrived" and "Close this trip?" or "Cancel this trip?",
        t.stage=="Arrived" and "Unpaid fares stay in your history." or "Your party stays together. Billing stops.",
        function() U.detail=nil return H.CloseTrip() end)
end
local function rating(key)
    local total,n=0,0
    for _,r in ipairs(H.db.history) do
        if r.role=="Rider" and r.stars and H.Key(r.name)==key then
            total,n=total+r.stars,n+1
        end
    end
    if n>0 then return ("Your rating  %.1f / 5"):format(total/n) end
    return "No trips rated yet"
end
local function review(t)
    local key=H.Key(t.name)
    title("Review your ride")
    button("Back",272,69,70,29,function() U.detail=nil end)
    ticket(t,112)
    label(short(t.name),19,269,238,25,17,"white",true)
    label(rating(key),19,293,240,20,12,"muted")
    button(H.db.favorites[key] and "Saved" or "Save",264,271,78,33,function()
        H.db.favorites[key]=not H.db.favorites[key] or nil
    end,H.db.favorites[key] and "accent" or "card")
    small(t.service.."  /  "..kind(t).."  /  "..t.free.." open",325,"accent")
    small("Meet at "..H.Location(t.pickup),348)
    if #t.stops>1 then
        for i=2,#t.stops do small("Stop "..i.."    "..t.stops[i],350+i*19) end
    else
        small("Travel together on foot. Stay within 30 yards.",384)
        small("Pay the hunter by trade at the destination.",405)
    end
    if t.mode=="Hourly" then small("Timed from departure. One minute minimum.",452,"gold") end
    action("Request escort",function()
        local current=H.offers[key]
        if not current or current.id~=t.id or current.rate~=t.rate or current.service~=t.service
           or current.pickup~=t.pickup or current.dest~=t.dest or current.mode~=t.mode or current.cap~=t.cap then
            U.detail=nil return false,"Listing changed. Review the new route."
        end
        local ok,why=H.Book(current)
        if ok then U.detail=nil end
        return ok,why
    end)
end
local function riding(b)
    local status=({Request="Request sent",Pickup="Meet your hunter",Running="On the trail",Arrived="You've arrived"})[b.stage]
    title(status)
    ticket(b,107)
    label(short(b.name),18,259,322,27,17,"white",true)
    if b.stage=="Request" then
        small("Waiting for the hunter to accept.",299)
        small("You'll receive a party invite after acceptance.",323)
    elseif b.stage=="Pickup" then
        local inParty=H.FindUnit(b.name)
        small("Meet at "..H.Location(b.pickup),293)
        if inParty then
            small("Tap Ready once you're with the hunter.",323)
            button(b.ready and "Ready! Tap to undo" or "Ready",18,367,324,43,H.Ready,b.ready and "accent" or "gold",15)
        else
            small("Accept the hunter's party invite in WoW.",324,"accent")
        end
    elseif b.stage=="Running" then
        small(b.service=="Flight tour" and "Talk to the flight master at each stop." or "Stay close. Damage can daze you for 4 sec.",291)
        local state=H.PackStatus("player")
        card(18,326,324,99,"panel")
        label("Pack  /  "..state,32,334,292,24,15,state=="Active" and "accent" or "gold",true)
        label(H.Duration(H.Elapsed(b)),32,369,144,37,20,"white",true)
        label(H.Gold(H.Due(b)),176,369,150,37,17,"gold",true,"RIGHT")
    else
        local due=math.max(0,H.Due(b)-b.paid)
        small(due>0 and ("Still due   "..H.Gold(due)) or "Fare settled",288,due>0 and "gold" or "accent")
        if due>0 then
            button("Open trade",18,317,324,37,function() return H.OpenTrade(b.name) end,"gold",14)
            small("Enter gold yourself and check the recipient.",359)
        else
            small("Thanks for running with the Pack.",321)
        end
        small(b.stars and ("Your rating   "..b.stars.." / 5") or "Rate your hunter",393)
        for i=1,5 do
            local score=i
            button(tostring(i),18+(i-1)*66,418,60,36,function() return H.Rate(score) end,
                b.stars and b.stars>=i and "accent" or "card")
        end
    end
    if b.stage~="Arrived" and H.Now()-b.seen>50 then
        center(b.stage=="Running" and "No update. Estimate paused." or "No recent update. Check your group.",447,"red")
    end
    button(b.stage=="Arrived" and "Done" or (b.stage=="Running" and "Cancel ride" or "Cancel request"),18,490,324,42,function()
        if b.stage=="Arrived" then return H.CloseTrip() end
        cancel(b)
    end)
end
local function book()
    if H.db.booking then return riding(H.db.booking) end
    if H.db.offer then
        title("You're on duty")
        small("Close your listing before booking a hunter.",117)
        return action("Return to escort",function() U.Tab("Escort") end)
    end
    if U.detail then return review(U.detail) end
    title("Where to?")
    button("Refresh",256,69,86,30,H.Search)
    U.Edit("query",U.query,"Search a place or hunter",18,111,324,36,function(s) U.query=s U.page=1 end)
    group({"All","Travel","Protection","Flight tour"},U.filter,155,function(s) U.filter=s U.page=1 end)
    local q=lookup(H.Clean(U.query))
    local found={}
    for _,t in pairs(H.offers) do
        if (U.filter=="All" or t.service==U.filter) and
            (matches(t.pickup,q) or matches(t.dest,q) or matches(short(t.name),q)) then found[#found+1]=t end
    end
    local fav=H.db.favorites
    table.sort(found,function(a,b)
        local fa,fb=fav[H.Key(a.name)],fav[H.Key(b.name)]
        if fa~=fb then return fa==true end
        if a.dest~=b.dest then return a.dest<b.dest end
        return a.name<b.name
    end)
    if #found==0 then
        card(18,207,324,218,"panel",18)
        img("search",161,237,38,38,"accent")
        center(next(H.offers) and "No matching escorts" or "Looking for hunters",292,"white",17)
        center("Hunters who open a route in Huber",331)
        center("will appear here automatically.",352)
        action("Offer an escort",function() U.Tab("Escort") end)
        return
    end
    local first=U.Pages(#found,3,501)
    for i=1,3 do
        local t=found[first+i]
        if t then
            local y=199+(i-1)*99
            card(17,y,326,92,"panel")
            local destination=t.stops[#t.stops]
            label(destination,29,y+6,202,25,16,"white",true)
            label(money(t),230,y+6,101,25,13,"gold",true,"RIGHT")
            label("From "..t.pickup,29,y+32,207,20,12,"muted")
            label(t.service.."  /  "..kind(t).."  /  "..t.free.." open",29,y+54,220,18,11,"accent",true)
            label(short(t.name),29,y+71,213,16,11,"muted")
            button(fav[H.Key(t.name)] and "Saved" or "View",253,y+40,78,37,function() U.detail=t end,"raised",13)
        end
    end
end

local function suggestion(d) return H.Suggest(d.service,d.pickup,d.dest,d.mode) end
local function loadRate(d)
    local value
    if d.mode=="Route" then value=H.db.routes[H.RouteKey(d)] else value=H.db.rates[d.service..d.mode] end
    d.fare=value and H.Gold(value) or ""
end
local function chooseStop(d,key,v)
    d[key]=v
    if d.mode=="Route" then loadRate(d) end
end
local function picker(d)
    local key=U.picker
    title(key=="pickup" and "Pick a meeting point" or "Pick a destination")
    button("Back",274,69,68,29,function() U.picker=nil U.page=1 end)
    U.Edit("places",U.placeText,"Search places",18,110,324,36,function(s) U.placeText=s U.page=1 end)
    local found,q={},H.Clean(U.placeText):lower()
    for _,p in ipairs(H.PLACES) do
        if matches(p.name,q) or matches(p.zone,q) or H.Place(q)==p then found[#found+1]=p end
    end
    table.sort(found,function(a,b) return a.name<b.name end)
    local start=U.Pages(#found,7,501)
    if #found==0 then small("Go back to type a custom stop.",177) end
    for i=1,7 do
        local p=found[start+i]
        if p then
            button(p.name,18,157+48*(i-1),324,40,function()
                chooseStop(d,key,p.name) U.picker=nil U.page=1
            end,"card",14)
        end
    end
end
local function stopField(d,key,y,s)
    U.Edit(key,d[key],s,18,y,243,35,function(v) chooseStop(d,key,v) end)
    button("Places",267,y,75,35,function() U.Blur() U.picker=key U.placeText="" U.page=1 end)
end
local function setup()
    local d=H.db.draft
    local ok,why=H.HunterReady()
    if not ok then
        title("Lead an escort")
        card(17,120,326,245,"panel",20)
        img("Hunter",138,150,84,84)
        center("Aspect of the Pack",251,"white",17)
        center(why,289,"gold")
        center("Any class can book a ride.",324)
        return action("Find a hunter",function() U.Tab("Book") end)
    end
    if U.picker then return picker(d) end
    title("Offer an escort")
    button("Use my zone",223,69,119,29,function()
        U.Blur()
        local name=H.Str(GetSubZoneText()) or H.Str(GetZoneText())
        if name then chooseStop(d,"pickup",name) end
    end)
    group({"Travel","Protection","Flight tour"},d.service,107,function(s) d.service=s loadRate(d) end)
    group({"Private","Group (up to 4)"},d.cap==1 and "Private" or "Group (up to 4)",148,function(s) d.cap=s=="Private" and 1 or 4 end)
    small("PICKUP",191)
    stopField(d,"pickup",213,"Meeting point")
    if d.service=="Flight tour" then
        small("STOPS   /   Separate with >",252)
        button("Example tour",229,248,113,26,function()
            U.Blur()
            d.pickup,d.dest=H.TourExample()
            loadRate(d)
        end,"raised",12)
    else small("DESTINATION",253) end
    stopField(d,"dest",275,d.service=="Flight tour" and "First stop > Second stop" or "Where are you going?")
    group({"Flat","Route","Hourly"},d.mode,323,function(s) d.mode=s loadRate(d) end)
    local price,reason=suggestion(d)
    small(d.mode=="Hourly" and "PER RIDER / HOUR     1 minute minimum" or "FARE PER RIDER",365)
    U.Edit("fare",d.fare,"Enter gold or use suggestion",18,388,207,36,function(s) d.fare=s end,22)
    button("Use "..H.Gold(price),231,388,111,36,function() U.Blur() d.fare=H.Gold(price) end,"raised",12)
    small(reason.."   "..H.Gold(price),431,"accent")
    small(d.mode=="Route" and "This fare is saved for this route." or "This rate is saved for this service.",451)
    action("Open for riders",function()
        U.Blur()
        local rate=H.ParseMoney(d.fare)
        if not rate then return false,"Enter a fare, e.g. 25s or 1g 50s." end
        return H.OpenOffer(d,rate)
    end)
end
local function row(o,r,y)
    local unit=H.FindUnit(r.name)
    local paid=o.stage=="Arrived" and r.paid>=H.Due(o)
    card(17,y,326,62,"card")
    label(short(r.name),27,y+7,164,22,14,"white",true)
    local info,color="Request","gold"
    if not r.accepted then
        button("Accept",191,y+14,75,34,function() return H.Accept(r) end,"accent",12)
        button("Pass",271,y+14,62,34,function() return H.Decline(r) end,"raised",12)
    elseif o.stage=="Pickup" then
        info,color=unit and (r.ready and "Ready" or "Joined") or "Awaiting invite",r.ready and "accent" or "muted"
        if not unit then button("Invite",191,y+14,75,34,function() return H.Invite(r.name) end,"gold",12)
        else label("Pack "..H.PackStatus(unit),175,y+10,90,40,11,"muted",true,"RIGHT") end
        button("Drop",271,y+14,62,34,function()
            U.Confirm("Remove reservation?","This leaves the party unchanged.",function() return H.Decline(r) end)
        end,"raised",12)
    elseif o.stage=="Running" then
        local state=H.PackStatus(unit)
        info,color="Pack "..state,state=="Active" and "accent" or "gold"
        label(H.InCombat(unit) and "Combat" or H.Gold(H.Due(o)),196,y+13,131,34,15,"gold",true,"RIGHT")
    else
        info,color=paid and ("Paid  "..H.Gold(r.paid)) or ("Due  "..H.Gold(H.Due(o)-r.paid)),paid and "accent" or "gold"
        if not paid then
            button("Trade",191,y+14,68,34,function() return H.OpenTrade(r.name) end,"gold",12)
            button("Paid?",264,y+14,69,34,function()
                U.Confirm("Mark fare paid?",short(r.name).."   "..H.Gold(H.Due(o)-r.paid),function() return H.MarkPaid(r) end)
            end,"raised",12)
        else img("check",300,y+19,23,23,"accent") end
    end
    label(info,27,y+30,164,22,12,color,true)
end
local function escort()
    if H.db.booking then
        title("You're a passenger")
        return action("Return to ride",function() U.Tab("Book") end)
    end
    local o=H.db.offer
    if not o then return setup() end
    title(({Pickup="Boarding",Running="On the trail",Arrived="Settle fares"})[o.stage])
    button(o.stage=="Pickup" and "Close" or "End",270,69,72,30,function() cancel(o) end)
    local stop,n,total=H.NextStop(o)
    local route=total>1 and ("Stop "..n.." of "..total.."   /   "..stop) or (o.pickup.."  >  "..o.dest)
    label(route,18,105,324,24,15,"white",true)
    local left,party=H.Seats(o)
    local seats=left==0 and party>0 and "Party only" or (left.." open")
    small(o.stage=="Pickup" and (seats.."  /  "..money(o).." per rider") or
        (H.Duration(H.Elapsed(o)).."   /   "..H.Gold(H.Due(o)).." per rider"),130,"accent")
    local first=U.Pages(#o.roster,4,430)
    for i=1,4 do local r=o.roster[first+i] if r then row(o,r,156+(i-1)*68) end end
    if #o.roster==0 then
        card(18,174,324,219,"panel",20)
        img("shield",157,205,46,46,"accent")
        center("Waiting for riders",266,"white",18)
        center("You can close this phone and keep",309)
        center("taking requests in the mini view.",331)
    end
    if o.stage=="Pickup" then
        if #o.roster<=4 then
            center("Accept, invite, then wait for Ready.",431)
        end
        center("Your Pack  /  "..H.PackStatus("player"),456,"accent")
        action("Start escort",H.Depart)
    elseif o.stage=="Running" then
        center("Your Pack  /  "..H.PackStatus("player"),432,"accent")
        center(o.service=="Flight tour" and H.Location(stop) or "Regroup if a rider loses the buff.",457)
        if n<total then
            return action("Complete stop "..n,function()
                U.Confirm("Everyone visited the master?","Next stop   "..o.stops[n+1],H.Advance)
            end)
        end
        action("Mark arrival",function()
            U.Confirm("Arrived at the destination?","Stop billing and show each rider their fare.",H.Arrive)
        end)
    else
        local due=0
        for _,r in ipairs(o.roster) do due=due+math.max(0,H.Due(o)-r.paid) end
        center(due>0 and ("Outstanding   "..H.Gold(due)) or "All fares settled",451,due>0 and "gold" or "accent")
        action("Finish escort",function() if due>0 then cancel(o) else return H.CloseTrip() end end)
    end
end

local function trips()
    title("Trip history")
    local rows=H.db.history
    local start=U.Pages(#rows,4,496)
    if #rows==0 then
        center("Your first trip starts here.",240,"white",17)
        center("Completed trips and payments appear here.",274)
        action("Find an escort",function() U.Tab("Book") end)
    end
    for i=1,4 do
        local r=rows[start+i]
        if r then
            local y=109+(i-1)*95
            card(18,y,324,88,"panel")
            label(r.pickup.."  >  "..r.dest,30,y+6,300,24,14,"white",true)
            label(r.role.."  /  "..short(r.name),30,y+32,210,20,12,"muted")
            label(r.paid>=r.due and H.Gold(r.paid) or "Unpaid",239,y+32,89,20,12,"gold",true,"RIGHT")
            label(date("%b %d",r.at).."   "..H.Duration(r.duration)..(r.stars and "   "..r.stars.."/5" or ""),30,y+54,187,23,12,"muted")
            if r.role=="Hunter" and r.paid<r.due and not H.Busy() then
                button("Mark paid",232,y+54,96,26,function()
                    U.Confirm("Record payment?",short(r.name).."   "..H.Gold(r.due-r.paid),function() H.Record({id=r.id,paid=r.due}) end)
                end,"raised",11)
            elseif r.role=="Hunter" and not H.Busy() then
                button("Repeat",232,y+54,96,26,function()
                    local d=H.db.draft
                    d.pickup,d.dest,d.mode,d.service,d.fare=r.pickup,r.dest,r.mode,r.service,H.Gold(r.rate)
                    U.Tab("Escort")
                end,"raised",11)
            end
        end
    end
end
local function gold()
    title("Earnings")
    local total,runs,sec,owed=H.Totals()
    card(17,116,326,148,"panel",20)
    img("coin",284,135,37,37,"gold")
    label("GOLD RECEIVED",34,135,226,20,11,"muted",true)
    label(H.Gold(total),33,161,294,42,27,"gold",true)
    label((sec>0 and H.Gold(math.floor(total*3600/sec)) or "0g").." / active hour",34,218,288,26,14,"accent",true)
    local n,stars,count=0,0,0
    for _,r in ipairs(H.db.history) do
        if r.role=="Hunter" then
            count=count+1
            if r.stars then n=n+1 stars=stars+r.stars end
        end
    end
    for i,pair in ipairs({{"Completed escorts",runs},{"Passengers",count},{"Time on the trail",H.Duration(sec)},
        {"Outstanding",H.Gold(owed)},{"Rider reviews",n>0 and ("%.1f / 5  (%d)"):format(stars/n,n) or "No ratings yet"}}) do
        local y=279+(i-1)*41
        label(pair[1],23,y,166,31,14,"muted")
        label(tostring(pair[2]),185,y,152,31,14,"white",true,"RIGHT")
    end
    small("Based on the last 500 passenger records.",507)
end
U.Screens={Book=book,Escort=escort,Trips=trips,Gold=gold}
