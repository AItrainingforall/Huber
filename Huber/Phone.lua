-- SPDX-License-Identifier: GPL-3.0-only
-- Huber, modified 2026-12-30. Wuber 3.0.1 UI/Kit and UI/Phone by Anita Lift.
-- Movable handset, live status island, bottom tab bar and compact travel view.
local _, H=...
local T=H.Theme
local U={tab="Book",page=1,filter="All",query="",pool={},used={}}
H.UI=U
local W,HGT=360,600
local function at(obj,parent,x,y,w,h)
    obj:ClearAllPoints()
    obj:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    obj:SetSize(w,h)
end
local function text(parent,x,y,w,h,size,color,align,bold)
    local f=parent:CreateFontString(nil,"OVERLAY")
    at(f,parent,x,y,w,h)
    f:SetWordWrap(false)
    f:SetJustifyH(align or "LEFT")
    f:SetJustifyV("MIDDLE")
    local face=bold and T.FONTS.bold or T.FONTS.medium
    if not f:SetFont(face,size,"") then f:SetFont(STANDARD_TEXT_FONT or T.FONT,size,"") end
    f:SetTextColor(T.RGB(color))
    return f
end
local function fill(obj,color,r)
    local part=T.NineSlice(obj,"rounded",r or 12,0.25,"BACKGROUND",0)
    part:SetColor(color)
    return part
end
local function icon(parent,key,x,y,w,h,color)
    local t=T.Tex(parent,key,"ARTWORK")
    at(t,parent,x,y,w,h)
    if color then t:SetVertexColor(T.RGB(color)) end
    return t
end
-- Store the top left in UIParent units. StopMovingOrSizing can switch
-- anchors, and the handset scales down on short screens.
local moving
local function place(f)
    local pos=H.db[f.positionKey]
    f:ClearAllPoints()
    if type(pos)=="table" and H.Num(pos.x) and H.Num(pos.y) then
        local k=UIParent:GetEffectiveScale()/f:GetEffectiveScale()
        local phone=f==U.win
        local edge=phone and 8 or 0
        local x=math.max(edge,math.min(pos.x*k,UIParent:GetWidth()*k-f:GetWidth()-edge))
        local y=math.min(phone and -34 or 0,math.max(pos.y*k,f:GetHeight()+(phone and 23 or 0)-UIParent:GetHeight()*k))
        f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x,y)
    elseif f==U.win then
        f:SetPoint("CENTER",UIParent,"CENTER",0,-6)
    else
        f:SetPoint("TOP",UIParent,"TOP",0,-100)
    end
end
local function stopDrag(f)
    if moving~=f then return end
    moving=nil
    f:StopMovingOrSizing()
    local x,y=H.Num(f:GetLeft()),H.Num(f:GetTop())
    if x and y then
        local k=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
        H.db[f.positionKey]={x=x*k,y=y*k-UIParent:GetHeight()}
    end
    if f.SetUserPlaced then f:SetUserPlaced(false) end
    place(f)
end
local function dragFrom(handle,target)
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnMouseDown",function(self) self.wasDragged=nil end)
    handle:SetScript("OnDragStart",function(self)
        if moving then return end
        self.wasDragged=true
        target:StartMoving()
        moving=target
    end)
    handle:SetScript("OnDragStop",function() stopDrag(target) end)
    handle:SetScript("OnMouseUp",function(_,key) if key=="LeftButton" then stopDrag(target) end end)
end
local function movable(f,key)
    f.positionKey=key
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    if f.SetUserPlaced then f:SetUserPlaced(false) end
    dragFrom(f,f)
    f:HookScript("OnHide",stopDrag)
end
function U.PlaceWindows(reset)
    if moving then stopDrag(moving) end
    if reset then H.db.phonePosition,H.db.miniPosition=nil,nil end
    U.win:SetScale(math.min(1,(UIParent:GetHeight()-24)/670,(UIParent:GetWidth()-16)/400))
    place(U.win)
    place(U.mini)
end
local function pooled(key,builder)
    local i=(U.used[key] or 0)+1
    U.used[key]=i
    local group=U.pool[key]
    if not group then group={} U.pool[key]=group end
    if not group[i] then group[i]=builder() end
    return group[i]
end

function U.Label(s,x,y,w,h,size,c,bold,align)
    local f=pooled("label"..size..tostring(bold),function()
        return text(U.body,0,0,1,1,size,"white",nil,bold)
    end)
    at(f,U.body,x,y,w,h)
    f:SetJustifyH(align or "LEFT")
    f:SetTextColor(T.RGB(c or "white"))
    f:SetText(s or "")
    f:Show()
    return f
end
function U.Image(key,x,y,w,h,color)
    local f=pooled("image",function() return U.body:CreateTexture(nil,"ARTWORK") end)
    at(f,U.body,x,y,w,h)
    T.SetIcon(f,key)
    f:SetVertexColor(T.RGB(color or "white"))
    f:Show()
    return f
end
function U.Card(x,y,w,h,color,radius)
    local f=pooled("card"..(radius or 14),function()
        local p=CreateFrame("Frame",nil,U.paper)
        p.fill=fill(p,"card",radius or 14)
        return p
    end)
    at(f,U.paper,x,y,w,h)
    f.fill:SetColor(color or "card")
    f:Show()
end

function U.Toast(msg)
    U.message=msg
    U.untilTime=GetTime()+4
    U.dirty=true
end
function U.Act(fn)
    U.confirm=nil
    local ok,why=fn()
    if ok==false then U.Toast(why or "That action is unavailable.") end
    U.Draw()
end
function U.Button(s,x,y,w,h,fn,color,size)
    local radius=math.min(14,math.floor(h/2))
    local font=size or 13
    local f=pooled("button"..font.."_"..radius,function()
        local b=CreateFrame("Button",nil,U.body)
        b.fill=fill(b,"raised",radius)
        b.label=text(b,0,0,1,1,font,"white","CENTER",true)
        b:SetScript("OnClick",function(self) if self.action then U.Act(self.action) end end)
        b:SetScript("OnEnter",function(self)
            self.fill:SetColor(self.tint=="gold" and "goldLight" or "hover")
            self.label:SetTextColor(T.RGB(self.tint=="gold" and "ink" or "white"))
        end)
        b:SetScript("OnLeave",function(self)
            self.fill:SetColor(self.tint)
            self.label:SetTextColor(T.RGB(self.fg))
        end)
        return b
    end)
    at(f,U.body,x,y,w,h)
    f.tint=color or "raised"
    f.fg=(f.tint=="gold" or f.tint=="accent" or f.tint=="red") and "ink" or "white"
    f.action=fn
    f.fill:SetColor(f.tint)
    at(f.label,f,3,0,w-6,h)
    f.label:SetTextColor(T.RGB(f.fg))
    f.label:SetText(s)
    f:Show()
    return f
end

function U.Edit(key,value,hint,x,y,w,h,update,limit)
    local f=pooled("edit"..key,function()
        local e=CreateFrame("EditBox",nil,U.body)
        e:SetAutoFocus(false)
        e:SetFont(T.FONTS.medium,14,"")
        e:SetTextInsets(10,10,0,0)
        e:SetTextColor(T.RGB("white"))
        e:SetMaxLetters(limit or 56)
        e.fill=fill(e,"raised",10)
        e.placeholder=text(e,10,0,w-20,h,13,"muted")
        e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
        e:SetScript("OnEnterPressed",function(self) self:ClearFocus() U.Draw() end)
        e:SetScript("OnEditFocusGained",function(self) self.fill:SetColor("hover") end)
        e:SetScript("OnEditFocusLost",function(self) self.fill:SetColor("raised") U.dirty=true end)
        e:SetScript("OnTextChanged",function(self,user)
            self.placeholder:SetShown(self:GetText()=="")
            if user and self.update then self.update(self:GetText()) U.dirty=true end
        end)
        return e
    end)
    at(f,U.body,x,y,w,h)
    f.update=update
    f.placeholder:SetText(hint)
    if f:GetText()~=(value or "") and not f:HasFocus() then
        f:SetText(value or "")
        f:SetCursorPosition(0)
    end
    f.placeholder:SetShown(f:GetText()=="")
    f:Show()
    return f
end
function U.Blur()
    for key,group in pairs(U.pool) do
        if key:sub(1,4)=="edit" then
            for _,e in ipairs(group) do if e:HasFocus() then e:ClearFocus() end end
        end
    end
end
function U.Tab(tab)
    U.Blur()
    U.tab,U.page,U.confirm,U.detail,U.picker,U.message=tab,1,nil,nil,nil,nil
    if tab=="Book" and not H.Busy() then H.Search() end
    U.Draw()
end
function U.Confirm(title,note,action)
    U.confirm={title=title,note=note,action=action}
end
function U.Pages(total,per,y)
    local pages=math.max(1,math.ceil(total/per))
    U.page=math.max(1,math.min(pages,U.page))
    if pages>1 then
        U.Button("Prev",18,y,68,28,function() U.page=math.max(1,U.page-1) end)
        U.Label(U.page.." / "..pages,92,y,176,28,12,"muted",true,"CENTER")
        U.Button("Next",274,y,68,28,function() U.page=math.min(pages,U.page+1) end)
    end
    return (U.page-1)*per
end
function U.Draw()
    if not U.win or not U.win:IsShown() then return end
    U.dirty=false
    U.used={}
    local o,b=H.db.offer,H.db.booking
    local t=o or b
    local h,m=GetGameTime()
    U.clock:SetText(("%02d:%02d"):format(h,m))
    U.island:SetText(t and t.stage or "HUBER")
    local link=H.TransportStatus()
    if #link>12 then link="Check link" end
    U.status:SetText(link)
    U.signal:SetVertexColor(T.RGB(link=="Connected" and "accent" or "muted"))
    for name,tab in pairs(U.tabs) do
        local color=name==U.tab and "accent" or "muted"
        tab.label:SetTextColor(T.RGB(color))
        tab.icon:SetVertexColor(T.RGB(color))
        tab.mark:SetShown(name==U.tab)
    end
    U.brand:SetText(o and "Hunter console" or b and "My escort" or "Huber")
    U.subtitle=t and (t.service.."  /  "..(t.cap==1 and "Private" or "Group")) or "Run with the Pack"
    U.tag:SetText(U.grip.hovered and "Drag here to move the phone" or U.subtitle)
    if U.confirm then
        local c=U.confirm
        U.Card(16,140,328,225,"panel",18)
        U.Label(c.title,28,161,304,40,19,"white",true,"CENTER")
        U.Label(c.note,28,202,304,36,13,"muted",false,"CENTER")
        U.Button("Confirm",36,252,288,43,c.action,"gold",15)
        U.Button("Go back",36,303,288,38,function() end)
    else
        U.Screens[U.tab]()
    end
    for k,group in pairs(U.pool) do
        for i=(U.used[k] or 0)+1,#group do
            if group[i]:IsShown() then
                if k:sub(1,4)=="edit" then group[i]:ClearFocus() end
                group[i]:Hide()
            end
        end
    end
    local warning=t and (U.warning or H.Warning())
    local note=warning or (U.message and GetTime()<U.untilTime and U.message)
    if not note and (link=="Check link" or link=="No channel") then
        note=H.TransportStatus().."  /  Check your chat channels."
    end
    U.note:SetShown(not not note)
    if note then
        U.note.label:SetText(note)
        U.note.label:SetTextColor(T.RGB(warning and "red" or "gold"))
    end
end
local function showMini()
    U.mini:SetShown(not U.win:IsShown() and not not H.Busy())
    if not U.win:IsShown() and not H.Busy() then H.TransportStop() end
end
function U.Pulse()
    if moving and IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then stopDrag(moving) end
    showMini()
    local t=H.Busy()
    if U.mini:IsShown() and t then
        local warning=U.warning or H.Warning()
        local s=warning or (t.stage=="Running" and H.Duration(H.Elapsed(t)).."   Pack "..H.PackStatus("player")
            or (t.roster and #t.roster.." riders  /  " or "")..t.stage)
        U.mini.label:SetText(s)
        U.mini.label:SetTextColor(T.RGB(warning and "red" or "accent"))
    end
    if U.win:IsShown() then U.Draw() end
end
function U.Open(tab)
    H.TransportStart()
    U.win:Show()
    U.mini:Hide()
    U.Tab(tab or (H.db.offer and "Escort" or "Book"))
end
function U.Build()
    local win=CreateFrame("Frame","HuberPhone",UIParent)
    U.win=win
    win:SetSize(W,HGT)
    win:SetFrameStrata("DIALOG")
    movable(win,"phonePosition")
    -- The bezel extends outside the content rectangle on every edge.
    win:SetHitRectInsets(-8,-8,-34,-23)
    T.Handset(win)
    win:Hide()
    table.insert(UISpecialFrames,"HuberPhone")
    local function layer(level)
        local f=CreateFrame("Frame",nil,win)
        f:SetAllPoints(win)
        f:SetFrameLevel(win:GetFrameLevel()+level)
        return f
    end
    U.paper,U.body=layer(3),layer(8)
    local header=layer(15)
    -- A real mouse target across the clock, cheetah and title. Keep the
    -- close button and clickable status pill above this drag surface.
    local grip=CreateFrame("Frame",nil,header)
    at(grip,header,-8,-34,W+16,96)
    dragFrom(grip,win)
    U.grip=grip
    for col=0,1 do
        for row=0,2 do
            icon(grip,"circle",286+col*6,59+row*6,3,3,"muted")
        end
    end
    grip:SetScript("OnEnter",function(self)
        self.hovered=true
        U.tag:SetText("Drag here to move the phone")
    end)
    grip:SetScript("OnLeave",function(self)
        self.hovered=nil
        U.tag:SetText(U.subtitle or "")
    end)
    U.clock=text(header,27,-25,62,24,12,"white","LEFT",true)
    local pill=CreateFrame("Button",nil,header)
    at(pill,header,127,-23,106,21)
    fill(pill,"dark",10)
    U.island=text(pill,0,0,106,21,11,"accent","CENTER",true)
    pill:SetFrameLevel(grip:GetFrameLevel()+1)
    dragFrom(pill,win)
    pill:SetScript("OnClick",function(self)
        if not self.wasDragged then U.Tab(H.db.offer and "Escort" or "Book") end
    end)
    U.status=text(header,235,-25,78,24,11,"muted","RIGHT")
    U.signal=icon(header,"signal",318,-19,17,11,"accent")
    icon(header,"Hunter",18,11,46,46)
    U.brand=text(header,76,9,245,29,23,"white",nil,true)
    U.tag=text(header,77,38,225,18,12,"accent")
    local close=CreateFrame("Button",nil,header)
    close:SetFrameLevel(grip:GetFrameLevel()+1)
    at(close,header,300,10,43,42)
    icon(close,"close",14,13,16,16,"muted")
    close:SetScript("OnClick",function() win:Hide() end)
    local bar=layer(18)
    local line=bar:CreateTexture(nil,"BACKGROUND")
    at(line,bar,16,543,328,1)
    line:SetColorTexture(T.RGB("line"))
    U.tabs={}
    for i,item in ipairs({{"Book","search"},{"Escort","shield"},{"Trips","clock"},{"Gold","coin"}}) do
        local name=item[1]
        local b=CreateFrame("Button",nil,bar)
        at(b,bar,12+(i-1)*84,544,84,54)
        b.label=text(b,0,30,84,19,12,"muted","CENTER",true)
        b.label:SetText(name)
        b.icon=icon(b,item[2],32,7,20,20,"muted")
        b.mark=b:CreateTexture(nil,"OVERLAY")
        at(b.mark,b,20,-1,44,2)
        b.mark:SetColorTexture(T.RGB("accent"))
        b:SetScript("OnClick",function() U.Tab(name) end)
        U.tabs[name]=b
    end
    local home=CreateFrame("Button",nil,bar)
    at(home,bar,116,598,128,14)
    local stripe=home:CreateTexture(nil,"ARTWORK")
    at(stripe,home,12,5,104,3)
    stripe:SetColorTexture(T.RGB("muted"))
    home:SetScript("OnClick",function() win:Hide() end)
    U.note=CreateFrame("Frame",nil,win)
    U.note:SetFrameLevel(win:GetFrameLevel()+45)
    at(U.note,win,14,7,287,54)
    fill(U.note,"dark",12)
    U.note.label=text(U.note,7,1,273,52,13,"gold","CENTER",true)
    U.note.label:SetWordWrap(true)
    U.note:Hide()
    local mini=CreateFrame("Button","HuberMini",UIParent)
    U.mini=mini
    mini:SetFrameStrata("HIGH")
    mini:SetSize(248,55)
    movable(mini,"miniPosition")
    fill(mini,"black",16)
    icon(mini,"Hunter",9,8,39,39)
    text(mini,58,6,179,19,13,"white",nil,true):SetText("Huber")
    mini.label=text(mini,58,25,182,22,12,"accent",nil,true)
    mini:SetScript("OnClick",function(self) if not self.wasDragged then U.Open() end end)
    mini:Hide()
    win:HookScript("OnHide",function() U.Blur() showMini() end)
    U.PlaceWindows()
end
