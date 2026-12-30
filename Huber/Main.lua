-- SPDX-License-Identifier: GPL-3.0-only
-- Huber, 2026-12-30. Minimap controls adapted from Wuber 3.0.1
-- UI/Minimap by Anita Lift. No channel joins until use or a live trip resume.
local _,H=...
local U,T=H.UI,H.Theme
BINDING_HEADER_HUBER="Huber"
BINDING_NAME_HUBER_TOGGLE="Open Huber"
local lastHint,prevWarning
local function hint(message)
    if message then print("|cff82eab2Huber|r  "..message) end
end
function H.Changed(msg)
    U.dirty=true
    if msg then
        if U.win and U.win:IsShown() then U.Toast(msg)
        elseif not lastHint or GetTime()-lastHint>=2 then
            hint(msg)
            lastHint=GetTime()
        end
    end
end

local tabs={book="Book",escort="Escort",gold="Gold",trips="Trips"}
local function command(msg)
    if not H.db then return end
    local cmd=H.Clean(msg):lower()
    if tabs[cmd] then U.Open(tabs[cmd])
    elseif cmd=="map" and U.map then
        H.db.hideMap=not H.db.hideMap
        U.map:SetShown(not H.db.hideMap)
    elseif cmd=="reset" then
        U.PlaceWindows(true)
        U.Open()
    elseif cmd=="" then
        if U.win:IsShown() then U.win:Hide() else U.Open() end
    else
        hint("/huber   book, escort, trips, gold, map, reset")
    end
end
SLASH_HUBER1="/huber"
SlashCmdList.HUBER=command

local function minimap()
    if not Minimap then return end
    local b=CreateFrame("Button","HuberMinimapButton",Minimap)
    U.map=b
    b:SetSize(32,32)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:RegisterForDrag("LeftButton")
    local bg=T.NineSlice(b,"rounded",8,0.25)
    bg:SetColor("gold")
    local face=T.Tex(b,"Hunter")
    face:SetSize(28,28)
    face:SetPoint("CENTER",b,"CENTER",0,0)
    local function place()
        local a=H.db.angle or -2.1
        local radius=Minimap:GetWidth()/2+9
        b:ClearAllPoints()
        b:SetPoint("CENTER",Minimap,"CENTER",math.cos(a)*radius,math.sin(a)*radius)
    end
    local function drag()
        local x,y=GetCursorPosition()
        local mx,my=Minimap:GetCenter()
        local scale=Minimap:GetEffectiveScale()
        if mx and my and scale>0 then
            H.db.angle=math.atan2(y/scale-my,x/scale-mx)
            place()
        end
    end
    b:SetScript("OnDragStart",function(self) self:SetScript("OnUpdate",drag) end)
    b:SetScript("OnDragStop",function(self) self:SetScript("OnUpdate",nil) end)
    b:SetScript("OnClick",function(_,key) command(key=="RightButton" and "escort" or "") end)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_LEFT")
        GameTooltip:AddLine("Huber")
        GameTooltip:AddLine("Left click to open. Right click to offer an escort.",1,1,1)
        GameTooltip:AddLine("Drag to move. Type /huber map to hide.",1,1,1)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    place()
    b:SetShown(not H.db.hideMap)
end

local function pulse()
    H.Tick()
    local t=H.Busy()
    local warning
    if t and t.stage=="Running" then
        warning=H.Warning()
        if warning and not t.roster then warning="Combat! Watch for daze" end
        if not warning and t.roster and H.PackStatus("player")=="Active" then
            for _,r in ipairs(t.roster) do
                if H.PackStatus(H.FindUnit(r.name))~="Active" then
                    warning="Check "..H.SplitName(r.name)
                    break
                end
            end
        end
    end
    U.warning=warning
    if warning and warning~=prevWarning and (not U.win:IsShown() or U.tab~="Escort") then hint(warning) end
    prevWarning=warning
    U.Pulse()
end
local events=CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent",function(self,event)
    if event=="PLAYER_LOGIN" then
        self:UnregisterEvent(event)
        HuberDB=type(HuberDB)=="table" and HuberDB or {}
        H.Init(HuberDB)
        U.Build()
        self:RegisterEvent("UI_SCALE_CHANGED")
        self:RegisterEvent("DISPLAY_SIZE_CHANGED")
        minimap()
        if H.Busy() then U.Open() end
        if not HuberDB.welcomed then
            hint("Run with the Pack. Click the cheetah or type /huber.")
            HuberDB.welcomed=true
        end
        if C_Timer and C_Timer.NewTicker then
            H.ticker=C_Timer.NewTicker(1,pulse)
        else
            local elapsed=0
            self:SetScript("OnUpdate",function(_,dt)
                elapsed=elapsed+dt
                if elapsed>=1 then elapsed=0 pulse() end
            end)
        end
    elseif U.win then
        U.PlaceWindows()
    end
end)
