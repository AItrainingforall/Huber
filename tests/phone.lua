-- Simulate a WoW login, then use the same button scripts as the player.
local ui=dofile("tests/widgets.lua")
local now,units,pack,combat,class=1800000000,{player="Cedar Vale"},{},{},"HUNTER"
local invite,trade,channel,ticker
GetServerTime=function() return now end
GetTime=GetServerTime
GetGameTime=function() return 16,27 end
UnitClass=function() return "Hunter", class end
UnitName=function(unit) return units[unit] end
UnitFactionGroup=function() return "Alliance" end
UnitAffectingCombat=function(u) return combat[u] end
IsPlayerSpell=function(id) return id==13159 end
UnitIsGroupLeader=function() return true end
GetNumSubgroupMembers=function() return (units.party1 and 1 or 0)+(units.party2 and 1 or 0) end
IsInGroup=function() return units.party1~=nil end
C_UnitAuras={GetAuraDataByIndex=function(u,i) if pack[u] and i==1 then return {spellId=13159} end end}
GetChannelName=function(n) return channel==n and 7 or 0 end
JoinTemporaryChannel=function(n) channel=n end
LeaveChannelByName=function(n) assert(channel==n) channel=nil end
C_ChatInfo={RegisterAddonMessagePrefix=function() return true end,SendAddonMessage=function(p,m) assert(p=="HUBER1" and #m<=255) return 0 end}
C_Timer={NewTicker=function(_,fn) ticker=fn end}
C_PartyInfo={InviteUnit=function(n) invite=n end}
InitiateTrade=function(u) trade=u end
local H={}
for line in io.lines("Huber/Huber.toc") do
    local path=line:match("^([^#]+%.lua)")
    if path then assert(loadfile("Huber/"..path))("Huber",H) end
end
for _,f in ipairs(ui.nodes) do if f.events.PLAYER_LOGIN then f:RunScript("OnEvent","PLAYER_LOGIN") end end
local U=H.UI
local function step(t) now=now+(t or 1) ticker() end
local function click(s) assert(ui.click(s),s.." missing\n"..ui.texts()) end
local function has(s) assert(ui.texts():find(s,1,true),"Missing "..s.."\n"..ui.texts()) end
local function input(key,value)
    local box=assert(U.pool["edit"..key][1])
    assert(box:IsVisible())
    box:SetFocus()
    box:SetText(value)
    box:RunScript("OnTextChanged",true)
    box:RunScript("OnEnterPressed")
end
local function save(name) if snapshot then snapshot(name,ui.nodes,U.win) end end
assert(not U.win:IsShown() and U.map:IsShown() and not channel and #H.PLACES>120)
U.map:Click("LeftButton")
step(3)
has("Where to?")
assert(channel=="HuberPackA")
save("Empty")
click("Escort")
click("Protection")
click("Hourly")
click("Use 2g")
assert(H.db.draft.fare=="2g")
click("Flight tour")
click("Example tour")
assert(H.db.draft.dest=="Sentinel Hill > Darkshire > Lakeshire")
input("dest","Lakeshire")
click("Travel")
click("Route")
click("Group (up to 4)")
click("Use my zone")
assert(H.db.draft.pickup=="Goldshire")
input("pickup","Stormwind")
click("Places")
input("places","bb")
click("Booty Bay")
click("Use 75s")
assert(H.db.draft.dest=="Booty Bay" and H.db.draft.fare=="75s")
save("Offer")
click("Open for riders")
local o=assert(H.db.offer)
assert(o.cap==4 and o.rate==7500)
U.win:Hide()
assert(U.mini:IsShown() and channel)
local function request(who,id)
    H.Receive(who,"R",o.id,id,o.service,o.pickup,o.dest,o.mode,tostring(o.rate),"4")
end
request("Pine Hollow","120-1")
step(5)
U.mini:Click()
has("Pine Hollow")
click("Accept")
click("Invite")
assert(invite=="Pine Hollow")
units.party1=invite
H.Receive(invite,"Y",o.id,"120-1","1")
request("Ash Birch","120-2")
step(4)
click("Accept")
units.party2="Ash Birch"
H.Receive("Ash Birch","Y",o.id,"120-2","1")
click("Start escort")
assert(o.stage=="Pickup")
pack.player,pack.party1,pack.party2=true,true,true
step(5)
save("Boarding")
click("Start escort")
assert(o.stage=="Running")
step(328)
save("Escort")
combat.party1=true
step()
has("Combat! Drop Pack")
save("Warning")
combat.party1=nil
pack.party2=nil
U.win:Hide()
step()
has("Check Ash Birch")
pack.party2=true
step()
U.mini:Click()
click("Mark arrival")
click("Confirm")
assert(o.stage=="Arrived")
step(4)
save("Fare")
click("Trade")
assert(trade=="party2")
H.Traded("Ash Birch",7500,0)
step(4)
click("Paid?")
click("Confirm")
assert(H.Totals()==15000)
click("Finish escort")
assert(not H.Busy())
click("Gold")
has("1g 50s")
save("Gold")
click("Trips")
has("Repeat")
click("Repeat")
assert(H.db.draft.fare=="75s")
units.party1,units.party2=nil,nil
class="MAGE"
step()
has("Only hunters")
click("Find a hunter")
local function ad(who,id,service,from,to,mode,rate,seats,free)
    H.Receive(who,"A",id,service,from,to,mode,rate,seats,free)
end
ad("Juniper Green","999-1","Travel","Stormwind","Booty Bay","Route","7500","4","2")
ad("Pine Trail","999-2","Flight tour","Ironforge","Lakeshire","Flat","30000","1","1")
ad("Oak Walker","999-3","Protection","Goldshire","Sentinel Hill","Hourly","20000","4","4")
step(6)
save("Book")
input("query","bb")
click("View")
click("Save")
save("Review")
click("Request escort")
local b=assert(H.db.booking)
assert(b.name=="Juniper Green")
H.Receive(b.name,"S",b.id,b.req,"Pickup","0","0")
units.party1=b.name
step(5)
click("Ready")
assert(b.ready)
H.Receive(b.name,"S",b.id,b.req,"Running","1","0")
step(120)
has("Estimate paused")
assert(H.Elapsed(b)==51)
H.Receive(b.name,"S",b.id,b.req,"Running","120","0")
step()
save("Ride")
H.Receive(b.name,"S",b.id,b.req,"Arrived","120","0")
step(6)
click("Open trade")
assert(trade=="party1")
H.Traded(b.name,0,7500)
step(6)
click("5")
assert(b.stars==5)
click("Done")
assert(not H.Busy() and #HuberDB.history==3)
SlashCmdList.HUBER("map")
assert(not U.map:IsShown())
SlashCmdList.HUBER("")
assert(not U.win:IsShown())
SlashCmdList.HUBER("reset")
assert(U.win:IsShown())
local count=#ui.nodes
for i=1,60 do step() end
assert(#ui.nodes==count,"UI objects kept growing")
print("Phone OK (login, map, both roles, offers, readiness, Pack warnings, settlement, rating, tabs)")
