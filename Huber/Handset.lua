-- SPDX-License-Identifier: GPL-3.0-only
-- Huber, modified 2026-12-30 from Wuber 3.0.1 by Anita Lift.
-- Theme/Tokens and UI/Phone, trimmed for fixed-width Huber screens and recolored.
local _, W = ...
local T = {}
W.Theme = T

T.MEDIA = "Interface\\AddOns\\Huber\\Media\\"
-- Inter (SIL Open Font License, Media/fonts/OFL.txt): three Latin-only files with equal-width digits, made by
-- tools/fonts/make_inter.py from Inter's release. Arial Narrow if it can't be loaded.
T.FONTS = {
	regular = T.MEDIA .. "fonts\\Inter-Regular.ttf",
	medium = T.MEDIA .. "fonts\\Inter-Medium.ttf",
	bold = T.MEDIA .. "fonts\\Inter-Bold.ttf",
}
T.FONT = "Fonts\\ARIALN.TTF"
local function hex(h, a)
	return {
		tonumber(h:sub(1, 2), 16) / 255,
		tonumber(h:sub(3, 4), 16) / 255,
		tonumber(h:sub(5, 6), 16) / 255,
		a or 1,
	}
end
T.Hex = hex

T.C = {
    black=hex("081814"), panel=hex("102621"), card=hex("17372E"),
    hover=hex("254E3F"), line=hex("34584B"), raised=hex("214438"),
    white=hex("F4F9ED"), ink=hex("102319"), muted=hex("B2CBBE"),
    accent=hex("82EAB2"), gold=hex("F9C560"), goldLight=hex("FFDD89"),
    red=hex("FF8B7A"), dark=hex("050E0B"), shadow=hex("000000",0.6),
}
-- A colour by name or table -> r, g, b, a. Unknown: white.
function T.RGB(c, alpha)
	if c == false then return 1, 1, 1, 0 end -- (a look's "no line": nothing to see, at whatever strength)
	if type(c) == "string" then c = T.C[c] end
	if type(c) ~= "table" then c = T.C.white end
	return c[1] or 1, c[2] or 1, c[3] or 1, alpha or c[4] or 1
end
local function invoke(obj, method, ...)
	local f = obj[method]
	if type(f) ~= "function" then return nil end
	return f(obj, ...)
end

function T.Try(obj, method, ...)
	if obj == nil then return nil end
	local ok, a, b, c, d = pcall(invoke, obj, method, ...)
	if ok then return a, b, c, d end
	return nil
end
local Try = T.Try
T.ATLAS = {
	battery = { 274 / 512, 338 / 512, 446 / 512, 478 / 512 },
	bell = { 2 / 512, 66 / 512, 2 / 512, 66 / 512 },
	bug = { 70 / 512, 134 / 512, 2 / 512, 66 / 512 },
	chat = { 138 / 512, 202 / 512, 2 / 512, 66 / 512 },
	check = { 206 / 512, 270 / 512, 2 / 512, 66 / 512 },
	click = { 274 / 512, 338 / 512, 2 / 512, 66 / 512 },
	clock = { 342 / 512, 406 / 512, 2 / 512, 66 / 512 },
	close = { 274 / 512, 306 / 512, 410 / 512, 442 / 512 },
	coin = { 410 / 512, 474 / 512, 2 / 512, 66 / 512 },
	crown = { 2 / 512, 66 / 512, 70 / 512, 134 / 512 },
	gear = { 70 / 512, 134 / 512, 70 / 512, 134 / 512 },
	gift = { 138 / 512, 202 / 512, 70 / 512, 134 / 512 },
	heart = { 206 / 512, 270 / 512, 70 / 512, 134 / 512 },
	heart_outline = { 274 / 512, 338 / 512, 70 / 512, 134 / 512 },
	lock = { 342 / 512, 406 / 512, 70 / 512, 134 / 512 },
	minimap = { 410 / 512, 474 / 512, 70 / 512, 134 / 512 },
	ms_10 = { 70 / 512, 134 / 512, 138 / 512, 202 / 512 },
	ms_100 = { 274 / 512, 338 / 512, 138 / 512, 202 / 512 },
	ms_25 = { 138 / 512, 202 / 512, 138 / 512, 202 / 512 },
	ms_5 = { 2 / 512, 66 / 512, 138 / 512, 202 / 512 },
	ms_50 = { 206 / 512, 270 / 512, 138 / 512, 202 / 512 },
	ms_calendar = { 342 / 512, 406 / 512, 138 / 512, 202 / 512 },
	ms_car = { 410 / 512, 474 / 512, 138 / 512, 202 / 512 },
	ms_clock = { 2 / 512, 66 / 512, 206 / 512, 270 / 512 },
	ms_flame = { 70 / 512, 134 / 512, 206 / 512, 270 / 512 },
	ms_heart = { 138 / 512, 202 / 512, 206 / 512, 270 / 512 },
	ms_hourglass = { 206 / 512, 270 / 512, 206 / 512, 270 / 512 },
	ms_moon = { 274 / 512, 338 / 512, 206 / 512, 270 / 512 },
	ms_pin = { 342 / 512, 406 / 512, 206 / 512, 270 / 512 },
	ms_portal = { 410 / 512, 474 / 512, 206 / 512, 270 / 512 },
	ms_tile_extra = { 2 / 512, 66 / 512, 274 / 512, 338 / 512 },
	ms_tile_lock = { 70 / 512, 134 / 512, 274 / 512, 338 / 512 },
	ms_tile_night = { 138 / 512, 202 / 512, 274 / 512, 338 / 512 },
	ms_tile_place = { 206 / 512, 270 / 512, 274 / 512, 338 / 512 },
	ms_tile_ride = { 274 / 512, 338 / 512, 274 / 512, 338 / 512 },
	ms_tile_time = { 342 / 512, 406 / 512, 274 / 512, 338 / 512 },
	note = { 410 / 512, 474 / 512, 274 / 512, 338 / 512 },
	phone_glyph = { 2 / 512, 66 / 512, 342 / 512, 406 / 512 },
	question = { 70 / 512, 134 / 512, 342 / 512, 406 / 512 },
	ride = { 138 / 512, 202 / 512, 342 / 512, 406 / 512 },
	search = { 310 / 512, 342 / 512, 410 / 512, 442 / 512 },
	shield = { 206 / 512, 270 / 512, 342 / 512, 406 / 512 },
	soulshard = { 274 / 512, 338 / 512, 342 / 512, 406 / 512 },
	speaker = { 342 / 512, 406 / 512, 342 / 512, 406 / 512 },
	star = { 346 / 512, 378 / 512, 410 / 512, 442 / 512 },
	star_outline = { 382 / 512, 414 / 512, 410 / 512, 442 / 512 },
	summon = { 410 / 512, 474 / 512, 342 / 512, 406 / 512 },
	trophy = { 2 / 512, 66 / 512, 410 / 512, 474 / 512 },
	wheel = { 70 / 512, 134 / 512, 410 / 512, 474 / 512 },
}

function T.SetIcon(tex, name, flipX)
	local c = T.ATLAS[name]
	local ok
	if c then
		ok = tex:SetTexture(T.MEDIA .. "icons")
		if flipX then
			tex:SetTexCoord(c[2], c[1], c[3], c[4])
		else
			tex:SetTexCoord(c[1], c[2], c[3], c[4])
		end
	else
		ok = tex:SetTexture(T.MEDIA .. name)
		if flipX then
			tex:SetTexCoord(1, 0, 0, 1)
		else
			tex:SetTexCoord(0, 1, 0, 1)
		end
	end
	return ok
end

function T.Tex(parent, name, layer, sub)
	local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0)
	T.SetIcon(t, name)
	return t
end

-- A white glyph from Media (summon, ride, check, star, close, back, search, ...), tinted.
function T.Icon(parent, name, size, colour, layer)
	local t = T.Tex(parent, name, layer or "OVERLAY")
	t:SetSize(size or 16, size or 16)
	t:SetVertexColor(T.RGB(colour or "white"))
	return t
end

function T.Circle(parent, size, colour, layer, sub)
	local t = T.Tex(parent, "circle", layer or "ARTWORK", sub)
	Try(t, "SetSnapToPixelGrid", false) -- (each edge put on a pixel by itself, a small one comes out as an egg)
	Try(t, "SetTexelSnappingBias", 0)
	t:SetSize(size or 16, size or 16)
	t:SetVertexColor(T.RGB(colour or "white"))
	return t
end

-- Nine textures from one square source, so a rounded shape stretches to any size.
-- c: the corner part of the texture (0..0.5); px: the corner's size on screen;
-- out: how far the shape reaches outside the frame (shadows).
local NINE = {
	TL = { 0, "c", 0, "c" }, T = { "c", "1-c", 0, "c" }, TR = { "1-c", 1, 0, "c" },
	L = { 0, "c", "c", "1-c" }, M = { "c", "1-c", "c", "1-c" }, R = { "1-c", 1, "c", "1-c" },
	BL = { 0, "c", "1-c", 1 }, B = { "c", "1-c", "1-c", 1 }, BR = { "1-c", 1, "1-c", 1 },
}

local function nineAt(c) -- (worked out once for each c)
	local all = NINE[c]
	if not all then
		all = {}
		for k, tc in pairs(NINE) do
			if type(k) == "string" then
				all[k] = {}
				for i, x in ipairs(tc) do all[k][i] = x == "c" and c or x == "1-c" and 1 - c or x end
			end
		end
		NINE[c] = all
	end
	return all
end

local Slice = {}
Slice.__index = Slice
function Slice:SetColor(c, alpha)
	local r, g, b, a = T.RGB(c, alpha)
	-- (2.9.1) a card's fill marked glass (T.Glass) lets this much of a living skin's backdrop through; its words never fade
	if self.glass then a = (tonumber(a) or 1) * (T.glassK or 1) end
	for _, t in pairs(self.parts) do t:SetVertexColor(r, g, b, a) end
	self.colour, self.alpha = c, alpha
end
function Slice:SetShown(shown)
	for _, t in pairs(self.parts) do
		if shown then t:Show() else t:Hide() end
	end
end
function Slice:SetAlpha(a)
	for _, t in pairs(self.parts) do t:SetAlpha(a) end
end

-- anchor: lay the slices round another region (they still belong to frame, so they draw at
-- frame's level: the phone's shadow sits under the window and round the whole handset).
-- whole: a plain fill whose middle reaches from side to side, so it needs no strip at the left and the right (seven textures).
function T.NineSlice(frame, name, px, c, layer, sub, out, anchor, whole)
	out = out or 0
	layer, sub, name = layer or "BACKGROUND", sub or 0, T.MEDIA .. name
	local p = {}
	local s = setmetatable({ parts = p }, Slice)
	for k, tc in pairs(nineAt(c)) do
		if not (whole and (k == "L" or k == "R")) then
			local t = frame:CreateTexture(nil, layer, nil, sub)
			t:SetTexture(name)
			t:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
			p[k] = t
		end
	end
	local to = anchor or frame
	p.TL:SetSize(px, px)
	p.TL:SetPoint("TOPLEFT", to, "TOPLEFT", -out, out)
	p.TR:SetSize(px, px)
	p.TR:SetPoint("TOPRIGHT", to, "TOPRIGHT", out, out)
	p.BL:SetSize(px, px)
	p.BL:SetPoint("BOTTOMLEFT", to, "BOTTOMLEFT", -out, -out)
	p.BR:SetSize(px, px)
	p.BR:SetPoint("BOTTOMRIGHT", to, "BOTTOMRIGHT", out, -out)
	p.T:SetPoint("TOPLEFT", p.TL, "TOPRIGHT")
	p.T:SetPoint("BOTTOMRIGHT", p.TR, "BOTTOMLEFT")
	p.B:SetPoint("TOPLEFT", p.BL, "TOPRIGHT")
	p.B:SetPoint("BOTTOMRIGHT", p.BR, "BOTTOMLEFT")
	if whole then
		p.M:SetPoint("TOPLEFT", p.TL, "BOTTOMLEFT")
		p.M:SetPoint("BOTTOMRIGHT", p.BR, "TOPRIGHT")
		return s
	end
	p.L:SetPoint("TOPLEFT", p.TL, "BOTTOMLEFT")
	p.L:SetPoint("BOTTOMRIGHT", p.BL, "TOPRIGHT")
	p.R:SetPoint("TOPLEFT", p.TR, "BOTTOMLEFT")
	p.R:SetPoint("BOTTOMRIGHT", p.BR, "TOPRIGHT")
	p.M:SetPoint("TOPLEFT", p.TL, "BOTTOMRIGHT")
	p.M:SetPoint("BOTTOMRIGHT", p.BR, "TOPLEFT")
	return s
end

function T.Handset(win)
    local base = win:GetFrameLevel()
    local BEZEL, STATUS_H, HOME_H = 8,26,15
    local ph = CreateFrame("Frame", nil, win)
    ph:SetPoint("TOPLEFT", win, "TOPLEFT", -BEZEL, STATUS_H + BEZEL)
    ph:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", BEZEL, -(HOME_H + BEZEL))
    ph:SetFrameLevel(base+1)
    ph:EnableMouse(false)
    win:SetClampRectInsets(-BEZEL, BEZEL, STATUS_H+BEZEL, -(HOME_H+BEZEL))
	win.shadow = T.NineSlice(win, "shadow", 40, 31 / 64, "BACKGROUND", -8, 22, ph)
	win.shadow:SetColor({ 0, 0, 0, 0.75 })
	for _, t in pairs(win.shadow.parts) do
		local p, rel, rp, x, y = t:GetPoint(1)
		if p and rel == ph then
			local dy = (p:sub(1, 3) == "TOP") and -6 or 6
			t:SetPoint(p, rel, rp, x, (y or 0) + dy)
		end
	end
	win.aura = T.NineSlice(win, "edge", 44, 0.4, "BACKGROUND", -7, 14, ph)
	win.aura:SetColor("accent", 0.22)

    local surface = T.NineSlice(win, "rounded", 42, 0.25, "BACKGROUND", -4, -4, ph)
    surface:SetColor("black")
	-- the bezel: over the screen's corners (it rounds whatever is drawn under them)
	local bezel = CreateFrame("Frame", nil, win)
	bezel:SetAllPoints(ph)
	bezel:SetFrameLevel(base + 85)
	bezel:EnableMouse(false)
	ph.bezel = bezel
	ph.ring = T.NineSlice(bezel, "phone", 56, 112 / 256, "ARTWORK", 0)
	ph.ring.parts.M:Hide()
	ph.ring:SetColor({ 0.94, 1, 0.68, 1 })

    return ph
end
