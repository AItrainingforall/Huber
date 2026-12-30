-- Lua 5.1 test double for the frames used by Huber. Records anchor constraints
-- for offline inspection. It does not run addon code or simulate a game loop.
local ui = {nodes = {}}
local Widget = {}
Widget.__index = Widget

local function make(kind, name, parent, layer, sub)
    local w = setmetatable({
        kind=kind, name=name, parent=parent, layer=layer, sub=sub or 0,
        shown=true, enabled=true, alpha=1, scale=1, width=0, height=0,
        points={}, scripts={}, events={}, attributes={}, color={1,1,1,1}, coords={0,1,0,1},
        level=parent and parent.level + 1 or 0, template=nil,
        fontSize=12, justifyH="CENTER", justifyV="MIDDLE",
    }, Widget)
    ui.nodes[#ui.nodes+1] = w
    if name then _G[name] = w end
    return w
end

function Widget:GetName() return self.name end
function Widget:GetObjectType() return self.kind end
function Widget:GetParent() return self.parent end
function Widget:SetParent(w) self.parent=w end
function Widget:CreateTexture(name, layer, _, sub) return make("Texture",name,self,layer or "ARTWORK",sub) end
function Widget:CreateFontString(name, layer, font)
    local fs = make("FontString",name,self,layer or "OVERLAY")
    fs.font = font
    return fs
end

function Widget:SetScript(name, fn) self.scripts[name]=fn end
function Widget:GetScript(name) return self.scripts[name] end
function Widget:HookScript(name, fn)
    local first=self.scripts[name]
    self.scripts[name]=function(...)
        if first then first(...) end
        return fn(...)
    end
end
function Widget:RunScript(name, ...)
    if self.scripts[name] then return self.scripts[name](self, ...) end
end
function Widget:RegisterEvent(name) self.events[name]=true end
function Widget:UnregisterEvent(name) self.events[name]=nil end
function Widget:SetAttribute(k,v) self.attributes[k]=v end
function Widget:GetAttribute(k) return self.attributes[k] end
function Widget:SetShown(on)
    if self.shown == not not on then return end
    self.shown = not not on
    self:RunScript(on and "OnShow" or "OnHide")
end
function Widget:Show() self:SetShown(true) end
function Widget:Hide() self:SetShown(false) end
function Widget:IsShown() return self.shown end
function Widget:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function Widget:Enable() self.enabled=true end
function Widget:Disable() self.enabled=false end
function Widget:SetEnabled(on) self.enabled=not not on end
function Widget:IsEnabled() return self.enabled end
function Widget:Click(button)
    if not self.enabled or not self:IsVisible() then return false end
    button=button or "LeftButton"
    self:RunScript("PreClick",button)
    self:RunScript("OnClick",button)
    self:RunScript("PostClick",button)
    return true
end

function Widget:SetSize(w,h)
    if self.width == w and self.height == h then return end
    self.width,self.height=w,h
    self:RunScript("OnSizeChanged",w,h)
end
function Widget:SetWidth(w) self:SetSize(w,self.height) end
function Widget:SetHeight(h) self:SetSize(self.width,h) end
function Widget:GetWidth() return self.width end
function Widget:GetHeight() return self.height end
function Widget:GetSize() return self.width,self.height end
function Widget:ClearAllPoints() self.points={} end
function Widget:GetNumPoints() return #self.points end
function Widget:GetPoint(i)
    if self.points[i or 1] then return unpack(self.points[i or 1]) end
end
function Widget:SetPoint(point, relative, other, x, y)
    if type(relative)=="number" then x,y,relative,other=relative,other,nil,nil
    elseif type(other)=="number" then x,y,other=other,x,nil end
    if type(relative)=="string" then relative=_G[relative] end
    local p={point, relative or self.parent or UIParent, other or point, x or 0, y or 0}
    for i,v in ipairs(self.points) do if v[1]==point then self.points[i]=p; return end end
    self.points[#self.points+1]=p
end
function Widget:SetAllPoints(relative)
    self:ClearAllPoints()
    self:SetPoint("TOPLEFT",relative)
    self:SetPoint("BOTTOMRIGHT",relative)
end
function Widget:GetEffectiveScale() return self.scale * (self.parent and self.parent:GetEffectiveScale() or 1) end
function Widget:GetEffectiveAlpha() return self.alpha * (self.parent and self.parent:GetEffectiveAlpha() or 1) end
function Widget:GetCenter() return self.width/2,self.height/2 end
function Widget:SetDrawLayer(layer,sub) self.layer,self.sub=layer,sub or 0 end
function Widget:GetDrawLayer() return self.layer,self.sub end
function Widget:SetTexCoord(...) self.coords={...} end
function Widget:SetTexture(t) self.texture=t; return true end
function Widget:GetTexture() return self.texture end
function Widget:SetVertexColor(r,g,b,a) self.color={r,g,b,a or 1} end
function Widget:GetVertexColor() return unpack(self.color) end
function Widget:SetColorTexture(...) self.texture=nil; self:SetVertexColor(...) end
Widget.SetTextColor, Widget.GetTextColor = Widget.SetVertexColor, Widget.GetVertexColor

function Widget:SetFont(path,size,flags) self.font,self.fontSize,self.flags=path,size,flags; return true end
function Widget:GetFont() return self.font,self.fontSize,self.flags end
function Widget:SetText(text)
    local value = tostring(text or "")
    if self.text == value then return end
    self.text=value
    if self.kind=="EditBox" then self:RunScript("OnTextChanged",false) end
end
function Widget:GetText() return self.text or "" end
function Widget:SetFormattedText(fmt,...) self:SetText(string.format(fmt,...)) end
local function plain(text)
    return (text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|T.-|t",""))
end
function Widget:GetStringWidth()
    local longest=0
    for line in plain(self:GetText()):gmatch("[^\n]+") do
        longest=math.max(longest,#(line:gsub("[\128-\191]","")))
    end
    return longest*self.fontSize*0.53
end
function Widget:GetNumLines()
    local _,breaks=self:GetText():gsub("\n","")
    return breaks+1
end
function Widget:GetStringHeight() return self:GetNumLines()*self.fontSize end
function Widget:SetFocus() self.focus=true; self:RunScript("OnEditFocusGained") end
function Widget:ClearFocus() if self.focus then self.focus=false; self:RunScript("OnEditFocusLost") end end
function Widget:HasFocus() return self.focus or false end
function Widget:IsMouseOver() return false end

local function accessor(name,key)
    Widget["Set"..name]=function(self,value) self[key]=value end
    Widget["Get"..name]=function(self) return self[key] end
end
for name,key in pairs({Scale="scale", Alpha="alpha", FrameLevel="level", FrameStrata="strata",
    BlendMode="blend", Rotation="rotation", JustifyH="justifyH", JustifyV="justifyV",
    Value="value", MaxLines="maxLines", WordWrap="wrap", ScrollChild="scrollChild",
    VerticalScroll="scroll", MaxLetters="maxLetters", Owner="owner"}) do accessor(name,key) end
local function noop() end
for name in ([[
    SetResizable SetClampRectInsets EnableMouseWheel
    SetMouseClickEnabled RegisterForClicks Raise
    SetSnapToPixelGrid SetTexelSnappingBias SetShadowColor SetShadowOffset
    SetAutoFocus SetMultiLine SetCursorPosition SetTextInsets HighlightText SetFontObject
    SetNumeric SetMinMaxValues SetClipsChildren SetSpacing SetNonSpaceWrap SetIndentedWordWrap
    SetBackdrop SetBackdropColor SetBackdropBorderColor SetNormalTexture SetHighlightTexture
    SetPushedTexture SetDisabledTexture SetNormalFontObject SetHighlightFontObject SetDisabledFontObject
    AddLine ClearLines SetOwnerAnchor
]]):gmatch("%S+") do Widget[name]=noop end
function Widget:EnableMouse(enable) self.mouseEnabled=enable end
function Widget:RegisterForDrag(button) self.dragButton=button end
function Widget:SetMovable(enable) self.movable=enable end
function Widget:SetUserPlaced(enable) self.userPlaced=enable end
function Widget:SetClampedToScreen(enable) self.clamped=enable end
function Widget:SetHitRectInsets(...) self.hitInsets={...} end
function Widget:StartMoving() assert(self.movable and not self.moving) self.moving=true end
function Widget:StopMovingOrSizing() assert(self.moving) self.moving=false self.userPlaced=true end
function Widget:GetLeft() return self.left end
function Widget:GetTop() return self.top end

CreateFrame=CreateFrame or function(kind,name,parent,template)
    local frame=make(kind,name,parent)
    frame.template=template
    return frame
end
if not UIParent then UIParent=CreateFrame("Frame","UIParent"); UIParent:SetSize(1920,1080) end
if not Minimap then Minimap=CreateFrame("Frame","Minimap",UIParent); Minimap:SetSize(140,140) end
if not GameTooltip then GameTooltip=CreateFrame("GameTooltip","GameTooltip",UIParent); GameTooltip:Hide() end
UISpecialFrames, SlashCmdList, SOUNDKIT = UISpecialFrames or {}, SlashCmdList or {}, SOUNDKIT or {}
time,date,GetTime = time or os.time, date or os.date, GetTime or os.clock
GetGameTime=GetGameTime or function() return 12,0 end
GetZoneText=GetZoneText or function() return "Elwynn Forest" end
GetRealZoneText=GetRealZoneText or GetZoneText
GetSubZoneText=GetSubZoneText or function() return "Goldshire" end

function ui.texts()
    local visible={}
    for _,node in ipairs(ui.nodes) do
        if type(node.text)=="string" and node.text~="" and node:IsVisible() and node:GetEffectiveAlpha()>0 then
            visible[#visible+1]=node.text
        end
    end
    return table.concat(visible,"\n")
end
function ui.click(label,button)
    for i=#ui.nodes,1,-1 do
        local node=ui.nodes[i]
        if type(node.text)=="string" and (node.text==label or plain(node.text)==label)
            and node:IsVisible() and node:GetEffectiveAlpha()>0 then
            while node and node.kind~="Button" and not node.scripts.OnClick do node=node.parent end
            if node then return node:Click(button) end
        end
    end
    return false
end
return ui
