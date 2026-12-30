-- Mouse scripts on the actual Huber frames. The mock supplies only the
-- simulated drop coordinates and window geometry, never the saved result.
local ui=dofile("tests/widgets.lua")
local mouse=true
IsMouseButtonDown=function(b) assert(b=="LeftButton") return mouse end
UIParent:SetScale(0.8)
UIParent:SetSize(1200,560)
HuberDB={welcomed=true,history={},angle=1.2}
local function login()
    local H={}
    local events
    for line in io.lines("Huber/Huber.toc") do
        local path=line:match("^([^#]+%.lua)")
        if path then assert(loadfile("Huber/"..path))("Huber",H) end
    end
    for _,f in ipairs(ui.nodes) do
        if f.events.PLAYER_LOGIN then events=f f:RunScript("OnEvent","PLAYER_LOGIN") end
    end
    assert(events)
    return H,H.UI,events
end
local function start(handle,target,left,top)
    assert(handle.mouseEnabled and handle.dragButton=="LeftButton")
    assert(target.movable and target.clamped)
    handle:RunScript("OnMouseDown","LeftButton")
    handle:RunScript("OnDragStart","LeftButton")
    assert(target.moving)
    target.left,target.top=left,top
end
local function drop(handle,target,left,top)
    start(handle,target,left,top)
    handle:RunScript("OnMouseUp","LeftButton")
    handle:RunScript("OnDragStop","LeftButton")
    assert(not target.moving and not target.userPlaced)
end
local function checkPos(f,x,y)
    local a,root,b,dx,dy=f:GetPoint(1)
    assert(a=="TOPLEFT" and root==UIParent and b==a)
    assert(math.abs(dx-x)<0.001 and math.abs(dy-y)<0.001)
end
local H,U=login()
local w=U.win
U.Open("Trips")
assert(w:GetPoint(1)=="CENTER" and w.hitInsets[3]==-34)
assert(U.grip:GetHeight()==96 and U.grip:GetWidth()==376)
U.grip:RunScript("OnEnter")
U.Pulse()
assert(U.tag:GetText():find("Drag here"))
U.grip:RunScript("OnLeave")
assert(U.tag:GetText()=="Run with the Pack")
-- At scale 0.8 the chosen point is 100 UI units from the left and 60 down.
drop(U.grip,w,125,625)
checkPos(w,125,-75)
assert(math.abs(HuberDB.phonePosition.x-100)<0.001)
local pill=U.island:GetParent()
assert(pill:GetFrameLevel()>U.grip:GetFrameLevel())
drop(pill,w,225,625)
pill:Click()
assert(U.tab=="Trips","drag was handled as a click")
pill:RunScript("OnMouseDown","LeftButton")
pill:Click()
assert(U.tab=="Book")
-- The expanded frame edge is another handle. Hiding or losing a mouse-up
-- shouldn't leave a moving frame attached to the mouse.
start(w,w,320,641)
w:Hide()
assert(not w.moving)
U.Open("Trips")
start(U.grip,w,125,625)
mouse=false
U.Pulse()
assert(not w.moving)
mouse=true
w:Hide()
U.mini:Show()
drop(U.mini,U.mini,780,390)
U.mini:Click()
assert(not w:IsShown())
U.mini:RunScript("OnMouseDown","LeftButton")
U.mini:Click()
assert(w:IsShown())
-- Fresh UI, same character, larger play area. Neither grip stores frame refs.
UIParent:SetSize(1700,960)
local _,R,events=login()
checkPos(R.win,100,-60)
checkPos(R.mini,780,-170)
UIParent:SetSize(800,720)
events:RunScript("OnEvent","DISPLAY_SIZE_CHANGED")
checkPos(R.win,100,-60)
checkPos(R.mini,552,-170)
HuberDB.phonePosition={x=-80,y=90}
events:RunScript("OnEvent","UI_SCALE_CHANGED")
checkPos(R.win,8,-34)
SlashCmdList.HUBER("reset")
assert(not HuberDB.phonePosition and not HuberDB.miniPosition and HuberDB.angle==1.2)
assert(R.win:GetPoint(1)=="CENTER" and R.mini:GetPoint(1)=="TOP")
print("Movement OK (header, edges, pill click, mini, lost mouse release, reload, scaling, clamping, reset)")
