local _, MoveAny = ...
local hooksecurefunc = MoveAny.hooksecurefunc
local function Opt(ele, key, default)
	return MoveAny:GetEleOptionFast(ele, key, default)
end
local PROTOTYPEFONT = "Interface\\AddOns\\MoveAny\\media\\Prototype.ttf"
local origSize = {}
local origSizeSet = {}
local applying = {}
local coloring = {}
local styling = {}
local pending = false
local hookedAuraFrames = {}
local auraGlobalsHooked = false
local inAuraFrameHook = false
local auraHookFires = 0
local reanchored = 0
local AURA_FRAME_METHODS = {"UpdateAuras", "UpdateAuraButtons", "UpdateGridLayout"}
local anchors = {
	["CENTER"] = {"CENTER", 0, 0},
	["TOP"] = {"BOTTOM", 0, 1},
	["BOTTOM"] = {"TOP", 0, -1},
	["LEFT"] = {"RIGHT", -1, 0},
	["RIGHT"] = {"LEFT", 1, 0},
	["TOPLEFT"] = {"BOTTOMRIGHT", -1, 1},
	["TOPRIGHT"] = {"BOTTOMLEFT", 1, 1},
	["BOTTOMLEFT"] = {"TOPRIGHT", -1, -1},
	["BOTTOMRIGHT"] = {"TOPLEFT", 1, -1},
}

MoveAny.DurationAnchors = {
	[0] = "DEFAULT",
	[1] = "CENTER",
	[2] = "TOP",
	[3] = "TOPLEFT",
	[4] = "TOPRIGHT",
	[5] = "LEFT",
	[6] = "RIGHT",
	[7] = "BOTTOM",
	[8] = "BOTTOMLEFT",
	[9] = "BOTTOMRIGHT",
}

MoveAny.DurationFonts = {
	[0] = "DEFAULT",
	[1] = "PROTOTYPE",
}

MoveAny.DurationFormats = {
	[0] = "DEFAULT",
	[1] = "COMPACT",
	[2] = "DIGITAL",
	[3] = "SHORT",
	[4] = "SECONDS",
	[5] = "SECONDSPLAIN",
}

local durationHooked = false
function MoveAny:CanReadAuraDuration()
	return MoveAny:GetWoWBuild() ~= "RETAIL"
end

local function IsFontString(obj)
	if type(obj) ~= "table" then return false end
	if obj.GetObjectType == nil or obj.SetText == nil then return false end
	local ok, objType = pcall(obj.GetObjectType, obj)
	return ok and objType == "FontString"
end

local function IsTexture(obj)
	if type(obj) ~= "table" then return false end
	if obj.GetObjectType == nil or obj.SetTexture == nil then return false end
	local ok, objType = pcall(obj.GetObjectType, obj)
	return ok and objType == "Texture"
end

local function FindCountFontString(btn)
	if IsFontString(btn.Count) then return btn.Count end
	if IsFontString(btn.count) then return btn.count end
	local btnName = btn.GetName and btn:GetName()
	if btnName then
		local global = _G[btnName .. "Count"]
		if IsFontString(global) then return global end
	end
	return nil
end

local function ScanForDuration(btn)
	if btn.GetRegions == nil or btn.GetNumRegions == nil then return nil end
	local count = FindCountFontString(btn)
	local list = {}
	MoveAny:ForeachRegions(btn, function(region) if region ~= count and IsFontString(region) then table.insert(list, region) end end, "MoveAny ScanForDuration")
	for i, region in ipairs(list) do
		local regionName = MoveAny:GetName(region)
		if regionName and strfind(regionName, "Duration", 1, true) then return region end
	end

	if #list == 1 then return list[1] end
	return nil
end

local function GetDurationFontString(btn)
	if IsFontString(btn.maDurationFS) then return btn.maDurationFS end
	if btn.maDurationMiss and btn.maDurationMiss > 3 then return nil end
	local fs = nil
	if IsFontString(btn.Duration) then
		fs = btn.Duration
	elseif IsFontString(btn.duration) then
		fs = btn.duration
	else
		local btnName = btn.GetName and btn:GetName()
		if btnName then
			local global = _G[btnName .. "Duration"]
			if IsFontString(global) then fs = global end
		end
	end

	if fs == nil then fs = ScanForDuration(btn) end
	if fs == nil then
		btn.maDurationMiss = (btn.maDurationMiss or 0) + 1
		return nil
	end

	btn.maDurationFS = fs
	return fs
end

local function GetIconRegion(btn)
	if IsTexture(btn.maDurationIcon) then return btn.maDurationIcon end
	if btn.maDurationIconChecked then return nil end
	btn.maDurationIconChecked = true
	local icon = nil
	if IsTexture(btn.Icon) then
		icon = btn.Icon
	elseif IsTexture(btn.icon) then
		icon = btn.icon
	else
		local btnName = btn.GetName and btn:GetName()
		if btnName then
			if IsTexture(_G[btnName .. "Icon"]) then
				icon = _G[btnName .. "Icon"]
			elseif IsTexture(_G[btnName .. "IconTexture"]) then
				icon = _G[btnName .. "IconTexture"]
			end
		end
	end

	btn.maDurationIcon = icon
	return icon
end

local function CalcDurationLeft(leftVal, stampVal)
	return leftVal - (GetTime() - stampVal)
end

local function GetTimeLeft(btn)
	if type(btn.maDurationLeft) == "number" and type(btn.maDurationStamp) == "number" then
		local ok, left = pcall(CalcDurationLeft, btn.maDurationLeft, btn.maDurationStamp)
		if ok and type(left) == "number" then return left end
		btn.maDurationLeft = nil
		btn.maDurationStamp = nil
	end

	if type(btn.expirationTime) == "number" and btn.expirationTime > 0 then return btn.expirationTime - GetTime() end
	if type(btn.timeLeft) == "number" then return btn.timeLeft end
	local cd = btn.Cooldown or btn.cooldown
	if cd == nil then
		local btnName = btn.GetName and btn:GetName()
		if btnName then cd = _G[btnName .. "Cooldown"] end
	end

	if type(cd) == "table" and cd.GetCooldownTimes then
		local ok, start, dur = pcall(cd.GetCooldownTimes, cd)
		if ok and type(start) == "number" and type(dur) == "number" and dur > 0 then return (start + dur) / 1000 - GetTime() end
	end
	return nil
end

function MoveAny:GetDigitalDuration(seconds)
	if seconds == nil then return nil end
	if seconds < 0 then seconds = 0 end
	seconds = math.floor(seconds + 0.5)
	local h = math.floor(seconds / 3600)
	local m = math.floor((seconds % 3600) / 60)
	local s = seconds % 60
	if h > 0 then return format("%d:%02d:%02d", h, m, s) end
	return format("%d:%02d", m, s)
end

local prefixKeys = {}
local function GetPrefixKeys(prefix)
	local keys = prefixKeys[prefix]
	if keys == nil then
		keys = {
			FORMAT = prefix .. "FORMAT",
			COLOR_R = prefix .. "COLOR_R",
			COLOR_G = prefix .. "COLOR_G",
			COLOR_B = prefix .. "COLOR_B",
			COLOR_A = prefix .. "COLOR_A",
		}

		prefixKeys[prefix] = keys
	end

	return keys
end

local compactFmtCache = {}
local shortFmtCache = {}
local function GetCompactFmt(fmt)
	local cached = compactFmtCache[fmt]
	if cached == nil then
		cached = string.gsub(fmt, "%s+", "")
		compactFmtCache[fmt] = cached
	end

	return cached
end

local function GetFormat(fs)
	if fs.maDurationEle == nil or fs.maDurationKey == nil then return 0 end
	return Opt(fs.maDurationEle, GetPrefixKeys(fs.maDurationKey).FORMAT, 0)
end

local unitFactors = nil
local function GetUnitFactor(fmt)
	if unitFactors == nil then
		unitFactors = {}
		if type(SECOND_ONELETTER_ABBR) == "string" then unitFactors[SECOND_ONELETTER_ABBR] = 1 end
		if type(MINUTE_ONELETTER_ABBR) == "string" then unitFactors[MINUTE_ONELETTER_ABBR] = 60 end
		if type(HOUR_ONELETTER_ABBR) == "string" then unitFactors[HOUR_ONELETTER_ABBR] = 3600 end
		if type(DAY_ONELETTER_ABBR) == "string" then unitFactors[DAY_ONELETTER_ABBR] = 86400 end
	end

	if type(fmt) ~= "string" then return nil end
	return unitFactors[fmt]
end

local function FirstChar(str)
	local b = string.byte(str, 1)
	if b == nil then return str end
	local len = 1
	if b >= 240 then
		len = 4
	elseif b >= 224 then
		len = 3
	elseif b >= 192 then
		len = 2
	end

	return string.sub(str, 1, len)
end

local function ShortenSpaced(str)
	if type(str) ~= "string" then return nil end
	local head, tail = string.match(str, "^(.-)%s+(.+)$")
	if head == nil or tail == nil then return nil end
	if string.find(tail, "|", 1, true) then return nil end
	return head .. FirstChar(tail)
end

local function GetShortFmt(fmt)
	local cached = shortFmtCache[fmt]
	if cached == nil then
		cached = ShortenSpaced(fmt)
		if cached == nil then cached = GetCompactFmt(fmt) end
		shortFmtCache[fmt] = cached
	end

	return cached
end

local secondSuffix = nil
local function GetSecondSuffix()
	if secondSuffix ~= nil then return secondSuffix end
	secondSuffix = ""
	if type(SECOND_ONELETTER_ABBR) == "string" then
		local tail = string.match(SECOND_ONELETTER_ABBR, "%%[%-%+ #0-9%.]*[a-zA-Z](.*)$")
		if type(tail) == "string" and not string.find(tail, "|", 1, true) then secondSuffix = (string.gsub(tail, "%s+", "")) end
	end

	return secondSuffix
end

local function IsTimeMode(mode)
	return mode == 2 or mode == 4 or mode == 5
end

local function RenderTime(mode, seconds)
	if type(seconds) ~= "number" then return nil end
	if mode == 2 then return MoveAny:GetDigitalDuration(seconds) end
	if not IsTimeMode(mode) then return nil end
	if seconds < 0 then seconds = 0 end
	if mode == 4 then return format("%d%s", math.floor(seconds + 0.5), GetSecondSuffix()) end
	return format("%d", math.floor(seconds + 0.5))
end

local EXAMPLESECONDS = 53 * 60
local function GetExampleFormat()
	if type(SecondsToTimeAbbrev) == "function" then
		local ok, fmt, value = pcall(SecondsToTimeAbbrev, EXAMPLESECONDS)
		if ok and type(fmt) == "string" and type(value) == "number" then return fmt, value end
	end

	if type(MINUTE_ONELETTER_ABBR) == "string" then return MINUTE_ONELETTER_ABBR, 53 end
	return "%d m", 53
end

function MoveAny:GetDurationFormatExample(mode)
	local ok, res = pcall(function()
		if IsTimeMode(mode) then return RenderTime(mode, EXAMPLESECONDS) end
		local fmt, value = GetExampleFormat()
		if mode == 0 then return format(fmt, value) end
		local new = nil
		if mode == 3 then new = ShortenSpaced(fmt) end
		if new == nil then new = (string.gsub(fmt, "%s+", "")) end
		return format(new, value)
	end)

	if ok and type(res) == "string" then return res end
	return nil
end

local refreshTex = {}
local refreshStamp = 0
local function NoteRefreshTex(aura)
	if type(aura) ~= "table" then return end
	local ok, tex = pcall(function()
		local id = aura.icon
		if type(id) ~= "number" then return nil end

		return id
	end)

	if not ok or type(tex) ~= "number" then return end

	refreshStamp = GetTime()
	refreshTex[tex] = refreshStamp
end

local function TakeRefresh(btn, now)
	if now - refreshStamp > 2 then return false end
	if type(btn.maDurationRefresh) == "number" and btn.maDurationRefresh >= refreshStamp then return false end
	if MoveAny.GetAuraIconTexture == nil then return false end
	local tex = MoveAny:GetAuraIconTexture(btn)
	if tex == nil or tex == false then return false end

	local stamp = refreshTex[tex]
	if type(stamp) ~= "number" then return false end
	if now - stamp > 2 then return false end
	if type(btn.maDurationRefresh) == "number" and btn.maDurationRefresh >= stamp then return false end
	btn.maDurationRefresh = stamp

	return true
end

local function MultiplyNumbers(a, b)
	return a * b
end

local function ComputeRefreshBump(btn, value, factor, now, fresh)
	if fresh then return value * factor end
	local lower = (value - 1) * factor
	if btn.maDurationLeft - (now - btn.maDurationStamp) < lower - 1 then return value * factor end

	return nil
end

local function TrackDigital(btn, fmt, value)
	local factor = GetUnitFactor(fmt)
	if factor == nil then return end

	if type(value) ~= "number" then return end
	local now = GetTime()
	local gap = type(btn.maDurationTick) ~= "number" or now - btn.maDurationTick > 2
	btn.maDurationTick = now
	if gap then btn.maDurationNoMath = nil end
	if factor == 1 then
		btn.maDurationLeft = value
		btn.maDurationStamp = now
	elseif gap or btn.maDurationUnit ~= factor or type(btn.maDurationRaw) ~= "number" or value ~= btn.maDurationRaw then
		local okMath, left = pcall(MultiplyNumbers, value, factor)
		if okMath and type(left) == "number" then
			btn.maDurationLeft = left
			btn.maDurationStamp = now
		else
			btn.maDurationLeft = nil
			btn.maDurationStamp = nil
			btn.maDurationNoMath = true
		end
	elseif type(btn.maDurationLeft) == "number" and type(btn.maDurationStamp) == "number" then
		local fresh = TakeRefresh(btn, now)
		local okBump, higher = pcall(ComputeRefreshBump, btn, value, factor, now, fresh)

		if okBump and type(higher) == "number" then
			btn.maDurationLeft = higher
			btn.maDurationStamp = now
		end
	end

	btn.maDurationUnit = factor
	btn.maDurationRaw = value
end

local function GetColor(fs)
	if fs.maDurationEle == nil or fs.maDurationKey == nil then return nil end
	local keys = GetPrefixKeys(fs.maDurationKey)
	local r = Opt(fs.maDurationEle, keys.COLOR_R, nil, "GetColor")
	if r == nil then return nil end
	return r, Opt(fs.maDurationEle, keys.COLOR_G, 1), Opt(fs.maDurationEle, keys.COLOR_B, 1), Opt(fs.maDurationEle, keys.COLOR_A, 1)
end

local function ApplyColor(fs)
	if coloring[fs] then return end
	local r, g, b, a = GetColor(fs)
	if r == nil then return end
	coloring[fs] = true
	fs:SetTextColor(r, g, b, a)
	coloring[fs] = false
end

local origOutline = {}
local function HasOutline(flags)
	local ok, res = pcall(strfind, flags, "OUTLINE", 1, true)
	return ok and res ~= nil
end

local function GetOutlineFlags(origFlags, outline)
	if outline == nil then return origFlags end
	local parts = {}
	local ok = pcall(function()
		if strfind(origFlags, "MONOCHROME", 1, true) then tinsert(parts, "MONOCHROME") end
		if strfind(origFlags, "SLUG", 1, true) then tinsert(parts, "SLUG") end
		if outline then
			if strfind(origFlags, "THICKOUTLINE", 1, true) then
				tinsert(parts, "THICKOUTLINE")
			else
				tinsert(parts, "OUTLINE")
			end
		end
	end)

	if not ok then
		if outline then return "OUTLINE" end
		return ""
	end
	return table.concat(parts, ",")
end

local function ApplyShadow(fs, flags)
	if HasOutline(flags) then
		fs:SetShadowColor(0, 0, 0, 0)
		fs:SetShadowOffset(0, 0)
	else
		fs:SetShadowColor(0, 0, 0, 1)
		fs:SetShadowOffset(1, -1)
	end
end

local function ApplyLook(fs)
	if not fs.maDurationCaptured then return end
	if styling[fs] then return end
	local fontOpt = Opt(fs.maDurationEle, fs.maDurationKey .. "FONT", 0)
	local sizeOpt = Opt(fs.maDurationEle, fs.maDurationKey .. "SIZE", nil)
	local outlineOpt = Opt(fs.maDurationEle, fs.maDurationKey .. "OUTLINE", nil)
	if (fontOpt == nil or fontOpt == 0) and sizeOpt == nil and outlineOpt == nil and not fs.maDurationResized then
		ApplyColor(fs)

		return
	end

	styling[fs] = true
	local path = fs.maDurationOrigFont
	if MoveAny.DurationFonts[fontOpt] == "PROTOTYPE" then path = PROTOTYPEFONT end
	local size = sizeOpt or fs.maDurationOrigSize
	local flags = GetOutlineFlags(fs.maDurationOrigFlags, outlineOpt)
	if type(path) == "string" and path ~= "" and type(size) == "number" and size > 0 then
		fs.maDurationResized = true
		if fs:SetFont(path, size, flags) == false and type(fs.maDurationOrigFont) == "string" and fs.maDurationOrigFont ~= "" then fs:SetFont(fs.maDurationOrigFont, size, flags) end
		ApplyShadow(fs, flags)
	end

	styling[fs] = false
	ApplyColor(fs)
end

local function RenderBtnTime(btn, mode)
	local left = GetTimeLeft(btn)
	if left == nil then return nil end
	return RenderTime(mode, left)
end

local function TryTimeFromBase(fs, mode)
	local btn = fs.maDurationBtn
	if btn == nil then return false end
	local ok, text = pcall(RenderBtnTime, btn, mode)

	if not ok or type(text) ~= "string" then return false end
	if fs.maDurationLastText == text then return true end
	fs.maDurationLastText = text
	applying[fs] = true
	fs:SetText(text)
	applying[fs] = false
	return true
end

local function WriteTimeFromFormat(fs, fmt, value, mode)
	local factor = GetUnitFactor(fmt)
	if factor == nil then return false end
	if mode ~= 2 then
		if type(value) ~= "number" then return false end
		local btn = fs.maDurationBtn
		if btn and btn.maDurationNoMath then return false end
		local okMath, seconds = pcall(MultiplyNumbers, value, factor)
		if not okMath then
			if btn then btn.maDurationNoMath = true end
			return false
		end

		local text = RenderTime(mode, seconds)
		if text == nil then return false end
		applying[fs] = true
		fs:SetText(text)
		applying[fs] = false
		return true
	end

	local pattern = nil
	if factor == 1 then
		pattern = "0:%02d"
	elseif factor == 60 then
		pattern = "%d:00"
	elseif factor == 3600 then
		pattern = "%d:00:00"
	else
		return false
	end

	applying[fs] = true
	fs:SetFormattedText(pattern, value)
	applying[fs] = false
	return true
end

local function ApplyFormat(fs)
	local mode = GetFormat(fs)
	if mode == 0 then return end
	if IsTimeMode(mode) then
		TryTimeFromBase(fs, mode)

		return
	end

	if not MoveAny:CanReadAuraDuration() then return end
	local txt = fs:GetText()
	if txt == nil or txt == "" then return end
	local new = nil
	if mode == 3 then new = ShortenSpaced(txt) end
	if new == nil then new = (string.gsub(txt, "%s+", "")) end
	if new == "" or new == txt then return end
	applying[fs] = true
	fs:SetText(new)
	applying[fs] = false
end

local function SafeApplyFormat(fs)
	if pcall(ApplyFormat, fs) then return end
	applying[fs] = false
end

local function WriteCompactFormat(fs, fmt, value)
	if type(fmt) ~= "string" then return end

	local new = GetCompactFmt(fmt)
	if new == fmt then return end

	applying[fs] = true
	fs:SetFormattedText(new, value)
	applying[fs] = false
end

local function WriteShortFormat(fs, fmt, value)
	if type(fmt) ~= "string" then return end

	local new = GetShortFmt(fmt)
	if new == fmt then return end

	applying[fs] = true
	fs:SetFormattedText(new, value)
	applying[fs] = false
end

local function OnDurationText(fs)
	if applying[fs] then return end
	if fs.maDurationBtn == nil then return end
	fs.maDurationLastText = nil
	if not pcall(ApplyColor, fs) then coloring[fs] = false end
	SafeApplyFormat(fs)
end

local function OnDurationFormatted(fs, fmt, value)
	if applying[fs] then return end
	if fs.maDurationBtn == nil then return end
	fs.maDurationLastText = nil
	fs.maDurationBtn.maDurationSeen = GetTime()
	if not pcall(ApplyColor, fs) then coloring[fs] = false end
	local mode = GetFormat(fs)
	if mode == 0 then return end
	if mode == 1 then
		if not pcall(WriteCompactFormat, fs, fmt, value) then applying[fs] = false end
	elseif mode == 3 then
		if not pcall(WriteShortFormat, fs, fmt, value) then applying[fs] = false end
	elseif IsTimeMode(mode) then
		pcall(TrackDigital, fs.maDurationBtn, fmt, value)
		if not TryTimeFromBase(fs, mode) then
			applying[fs] = false
			if not pcall(WriteTimeFromFormat, fs, fmt, value, mode) then applying[fs] = false end
		end
	end
end

local function OnDurationColor(fs)
	if fs.maDurationBtn == nil then return end
	if not pcall(ApplyColor, fs) then coloring[fs] = false end
end

local function OnDurationFontObject(fs)
	if fs.maDurationBtn == nil then return end
	if not pcall(ApplyLook, fs) then
		styling[fs] = false
		coloring[fs] = false
	end
end

local function OnUpdateDuration(btn, elapsed)
	local fs = btn.maDurationFS
	if fs == nil then return end
	btn.maDurationElapsed = (btn.maDurationElapsed or 0) + elapsed
	if btn.maDurationElapsed < 0.2 then return end
	btn.maDurationElapsed = 0
	if type(btn.maDurationSeen) ~= "number" or GetTime() - btn.maDurationSeen > 3 then return end
	local mode = GetFormat(fs)
	if not IsTimeMode(mode) then return end
	local left = GetTimeLeft(btn)
	if type(left) == "number" then
		local sec = math.floor(left + 0.5)
		if btn.maLastShownSec == sec and btn.maLastShownMode == mode then return end
		btn.maLastShownSec = sec
		btn.maLastShownMode = mode
	end

	SafeApplyFormat(fs)
end

local function SafePoint(p1, p2, p3, p4, p5, fp1, fp2, fp3, fp4, fp5)
	if MoveAny.CanAccessValues and not MoveAny:CanAccessValues(p1, p2, p3, p4, p5) then return fp1, fp2, fp3, fp4, fp5 end
	if type(p1) ~= "string" or p1 == "" or p2 == nil then return fp1, fp2, fp3, fp4, fp5 end
	if type(p3) ~= "string" or p3 == "" then p3 = p1 end
	if type(p4) ~= "number" then p4 = 0 end
	if type(p5) ~= "number" then p5 = 0 end

	return p1, p2, p3, p4, p5
end

local function CaptureOriginals(fs, btn)
	local font, size, flags = fs:GetFont()
	local jh = fs:GetJustifyH()
	local jv = fs:GetJustifyV()
	local p1, p2, p3, p4, p5 = fs:GetPoint()
	if MoveAny.CanAccessValues and not MoveAny:CanAccessValues(font, size, flags) then
		font, size, flags = nil, nil, nil
	end

	if MoveAny.CanAccessValues and not MoveAny:CanAccessValues(jh, jv) then
		jh, jv = nil, nil
	end

	fs.maDurationOrigFont = (type(font) == "string" and font ~= "") and font or (STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF")
	fs.maDurationOrigSize = (type(size) == "number" and size > 0) and size or 10
	fs.maDurationOrigFlags = type(flags) == "string" and flags or ""
	fs.maDurationOrigJH = (type(jh) == "string" and jh ~= "") and jh or "CENTER"
	fs.maDurationOrigJV = (type(jv) == "string" and jv ~= "") and jv or "MIDDLE"
	local rel = GetIconRegion(btn) or btn
	fs.maDurationOrigP1, fs.maDurationOrigP2, fs.maDurationOrigP3, fs.maDurationOrigP4, fs.maDurationOrigP5 = SafePoint(p1, p2, p3, p4, p5, "TOP", rel, "BOTTOM", 0, 0)
end

local function FallbackOriginals(fs, btn)
	local rel = GetIconRegion(btn) or btn
	fs.maDurationOrigFont = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
	fs.maDurationOrigSize = 10
	fs.maDurationOrigFlags = ""
	fs.maDurationOrigJH = "CENTER"
	fs.maDurationOrigJV = "MIDDLE"
	fs.maDurationOrigP1 = "TOP"
	fs.maDurationOrigP2 = rel
	fs.maDurationOrigP3 = "BOTTOM"
	fs.maDurationOrigP4 = 0
	fs.maDurationOrigP5 = 0
end

local function RestoreOriginals(fs, btn)
	if type(fs.maDurationOrigJH) == "string" and fs.maDurationOrigJH ~= "" then fs:SetJustifyH(fs.maDurationOrigJH) end
	if type(fs.maDurationOrigJV) == "string" and fs.maDurationOrigJV ~= "" then fs:SetJustifyV(fs.maDurationOrigJV) end
	local rel = GetIconRegion(btn) or btn
	local p1, p2, p3, p4, p5 = SafePoint(fs.maDurationOrigP1, fs.maDurationOrigP2, fs.maDurationOrigP3, fs.maDurationOrigP4, fs.maDurationOrigP5, "TOP", rel, "BOTTOM", 0, 0)
	if type(p1) ~= "string" or p1 == "" or p2 == nil then return end
	fs:ClearAllPoints()
	fs:SetPoint(p1, p2, p3, p4, p5)
end

local countOrigSize = {}
local countOrigSizeSet = {}
local function ClampDefaultSize(size, fallback)
	local ok, res = pcall(function()
		local val = size or fallback
		if val < 4 then val = 4 end
		if val > 16 then val = 16 end
		return math.floor(val + 0.5)
	end)

	if ok and type(res) == "number" then return res end
	return fallback
end

function MoveAny:GetDurationDefaultSize(ele)
	return ClampDefaultSize(origSize[ele], 10)
end

function MoveAny:GetCountDefaultSize(ele)
	return ClampDefaultSize(countOrigSize[ele], 12)
end

local countOrigOutline = {}
function MoveAny:GetDurationDefaultOutline(ele)
	return origOutline[ele] == true
end

function MoveAny:GetCountDefaultOutline(ele)
	return countOrigOutline[ele] == true
end

local function CaptureCountOriginals(fs, btn)
	local font, size, flags = fs:GetFont()
	local p1, p2, p3, p4, p5 = fs:GetPoint()
	if MoveAny.CanAccessValues and not MoveAny:CanAccessValues(font, size, flags) then
		font, size, flags = nil, nil, nil
	end

	fs.maCountOrigFont = (type(font) == "string" and font ~= "") and font or (STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF")
	fs.maCountOrigSize = (type(size) == "number" and size > 0) and size or 12
	fs.maCountOrigFlags = type(flags) == "string" and flags or "OUTLINE"
	local rel = GetIconRegion(btn) or btn
	fs.maCountOrigP1, fs.maCountOrigP2, fs.maCountOrigP3, fs.maCountOrigP4, fs.maCountOrigP5 = SafePoint(p1, p2, p3, p4, p5, "BOTTOMRIGHT", rel, "BOTTOMRIGHT", -2, 2)
end

local function FallbackCountOriginals(fs, btn)
	local rel = GetIconRegion(btn) or btn
	fs.maCountOrigFont = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
	fs.maCountOrigSize = 12
	fs.maCountOrigFlags = "OUTLINE"
	fs.maCountOrigP1 = "BOTTOMRIGHT"
	fs.maCountOrigP2 = rel
	fs.maCountOrigP3 = "BOTTOMRIGHT"
	fs.maCountOrigP4 = -2
	fs.maCountOrigP5 = 2
end

local function ApplyCountLook(fs, ele, prefix)
	local size = Opt(ele, prefix .. "SIZE", nil, "ApplyCountLook")
	local outline = Opt(ele, prefix .. "OUTLINE", nil, "ApplyCountLook")
	local font = Opt(ele, prefix .. "FONT", nil, "ApplyCountLook")
	if size == nil and outline == nil and font == nil and not fs.maCountResized then return end
	if size == nil then size = fs.maCountOrigSize end
	local path = fs.maCountOrigFont
	if MoveAny.DurationFonts[font] == "PROTOTYPE" then path = PROTOTYPEFONT end
	local flags = GetOutlineFlags(fs.maCountOrigFlags, outline)
	fs.maCountResized = true
	if fs:SetFont(path, size, flags) == false then fs:SetFont(fs.maCountOrigFont, size, flags) end
	ApplyShadow(fs, flags)
end

local function ApplyCountAnchor(fs, btn, ele, prefix)
	local point = MoveAny.DurationAnchors[Opt(ele, prefix .. "ANCHOR", 0)]
	if anchors[point] == nil then
		if not fs.maCountMoved then return end
		fs.maCountMoved = false
		local rel = GetIconRegion(btn) or btn
		local p1, p2, p3, p4, p5 = SafePoint(fs.maCountOrigP1, fs.maCountOrigP2, fs.maCountOrigP3, fs.maCountOrigP4, fs.maCountOrigP5, "BOTTOMRIGHT", rel, "BOTTOMRIGHT", -2, 2)
		if type(p1) ~= "string" or p1 == "" or p2 == nil then return end
		fs:ClearAllPoints()
		fs:SetPoint(p1, p2, p3, p4, p5)

		return
	end

	local spacing = Opt(ele, prefix .. "SPACING", 0)
	fs.maCountMoved = true
	fs:ClearAllPoints()
	fs:SetPoint(point, GetIconRegion(btn) or btn, point, -anchors[point][2] * spacing, -anchors[point][3] * spacing)
end

local countColoring = {}
local function ApplyCountColor(fs)
	if countColoring[fs] then return end
	if fs.maCountEle == nil or fs.maCountKey == nil then return end
	local r = Opt(fs.maCountEle, fs.maCountKey .. "COLOR_R", nil, "ApplyCountColor")
	if r == nil then return end
	countColoring[fs] = true
	fs:SetTextColor(r, Opt(fs.maCountEle, fs.maCountKey .. "COLOR_G", 1), Opt(fs.maCountEle, fs.maCountKey .. "COLOR_B", 1), Opt(fs.maCountEle, fs.maCountKey .. "COLOR_A", 1))
	countColoring[fs] = false
end

local function OnCountColor(fs)
	if not pcall(ApplyCountColor, fs) then countColoring[fs] = false end
end

local COUNT_SIG_KEYS = {"ANCHOR", "SPACING", "SIZE", "OUTLINE", "FONT", "COLOR_R", "COLOR_G", "COLOR_B", "COLOR_A"}
local function GetCountSignature(ele, prefix)
	local sig = ele
	for _, key in ipairs(COUNT_SIG_KEYS) do
		sig = sig .. ":" .. tostring(Opt(ele, prefix .. key, nil, "GetCountSignature"))
	end
	return sig
end

local function StyleAuraCount(btn, ele, prefix)
	local fs = FindCountFontString(btn)
	if fs == nil then return end
	local countPrefix = string.gsub(prefix, "DURATION$", "COUNT")
	fs.maCountEle = ele
	fs.maCountKey = countPrefix
	if not fs.maCountHooked then
		fs.maCountHooked = true
		pcall(hooksecurefunc, fs, "SetTextColor", OnCountColor)
	end

	local sig = GetCountSignature(ele, countPrefix)
	if fs.maCountSig == sig then return end
	fs.maCountSig = sig
	if not fs.maCountCaptured then
		fs.maCountCaptured = true
		if not pcall(CaptureCountOriginals, fs, btn) then FallbackCountOriginals(fs, btn) end
	end

	if countOrigSizeSet[ele] == nil then
		countOrigSizeSet[ele] = true
		countOrigSize[ele] = fs.maCountOrigSize
		countOrigOutline[ele] = HasOutline(fs.maCountOrigFlags)
	end

	pcall(ApplyCountLook, fs, ele, countPrefix)
	pcall(ApplyCountAnchor, fs, btn, ele, countPrefix)
	OnCountColor(fs)
end

local function IsSecretTable(tab)
	if issecretvalue and issecretvalue(tab) then return true end
	if issecrettable and issecrettable(tab) then return true end
	if canaccesstable and not canaccesstable(tab) then return true end

	return false
end

local function SafeLen(tab)
	if type(tab) ~= "table" or IsSecretTable(tab) then return 0 end
	local n = 0
	if pcall(function() n = #tab end) and type(n) == "number" then return n end

	return 0
end

local function NoteAuraUpdate(unit, updateInfo)
	if unit ~= "player" then return end
	if type(updateInfo) ~= "table" or IsSecretTable(updateInfo) then return end
	local added = nil
	local updated = nil
	pcall(function() added = updateInfo.addedAuras end)
	pcall(function() updated = updateInfo.updatedAuraInstanceIDs end)
	for i = 1, SafeLen(added) do
		NoteRefreshTex(added[i])
	end

	if C_UnitAuras == nil or C_UnitAuras.GetAuraDataByAuraInstanceID == nil then return end
	for i = 1, SafeLen(updated) do
		local id = updated[i]
		if type(id) == "number" then
			local data = nil
			pcall(function() data = C_UnitAuras.GetAuraDataByAuraInstanceID("player", id) end)
			NoteRefreshTex(data)
		end
	end
end

local function OnDurationMoved(fs)
	if not fs.maAnchoring then fs.maAnchorSig = nil end
end

local function ApplyAnchor(fs, btn, ele, prefix, onlyChanged)
	local point = MoveAny.DurationAnchors[Opt(ele, prefix .. "ANCHOR", 0)]
	local anchor = anchors[point]
	if anchor == nil then
		fs.maAnchorSig = nil
		if not fs.maDurationMoved then return false end
		fs.maDurationMoved = false
		pcall(RestoreOriginals, fs, btn)

		return false
	end

	local spacing = Opt(ele, prefix .. "SPACING", 0)
	local rel = GetIconRegion(btn) or btn
	local sig = tostring(point) .. ":" .. tostring(spacing) .. ":" .. tostring(rel)
	if onlyChanged and fs.maAnchorSig == sig then return true end
	if not fs.maAnchorHooked then
		fs.maAnchorHooked = true
		pcall(hooksecurefunc, fs, "SetPoint", OnDurationMoved)
		pcall(hooksecurefunc, fs, "ClearAllPoints", OnDurationMoved)
	end

	local x = anchor[2] * spacing
	local y = anchor[3] * spacing
	fs.maAnchoring = true
	fs.maDurationMoved = true
	pcall(function()
		fs:SetJustifyH("CENTER")
		fs:SetJustifyV("MIDDLE")
		fs:ClearAllPoints()
		fs:SetPoint(anchor[1], rel, point, x, y)
	end)

	fs.maAnchoring = false
	fs.maAnchorSig = sig
	reanchored = reanchored + 1

	return true
end

function MoveAny:StyleAuraDuration(btn, ele, prefix, onlyNew)
	if btn == nil or ele == nil or type(btn) ~= "table" then return false end
	local shown = type(btn.IsShown) ~= "function" or btn:IsShown()
	if not shown then return false end
	local now = GetTime()
	if onlyNew and btn.maStyleStamp == now and btn.maDurationFS and btn.maDurationFS.maAnchorSig then return true end
	prefix = prefix or "MABUFFDURATION"
	local fs = GetDurationFontString(btn)
	pcall(StyleAuraCount, btn, ele, prefix)
	if fs == nil then return false end
	local gen = MoveAny.eleOptionGen or 0
	if fs.maDurationHooked and fs.maStyleGen == gen and fs.maDurationEle == ele and fs.maDurationKey == prefix then
		ApplyAnchor(fs, btn, ele, prefix, true)
		btn.maStyleStamp = now

		return true
	end

	fs.maStyleGen = gen

	if not fs.maDurationCaptured then
		fs.maDurationCaptured = true
		if not pcall(CaptureOriginals, fs, btn) then FallbackOriginals(fs, btn) end
	end

	if origSizeSet[ele] == nil then
		origSizeSet[ele] = true
		origSize[ele] = fs.maDurationOrigSize
		origOutline[ele] = HasOutline(fs.maDurationOrigFlags)
	end

	fs.maDurationBtn = btn
	fs.maDurationEle = ele
	fs.maDurationKey = prefix
	if not fs.maDurationHooked then
		fs.maDurationHooked = true
		pcall(hooksecurefunc, fs, "SetText", OnDurationText)
		pcall(hooksecurefunc, fs, "SetFormattedText", OnDurationFormatted)
		pcall(hooksecurefunc, fs, "SetTextColor", OnDurationColor)
		pcall(hooksecurefunc, fs, "SetVertexColor", OnDurationColor)
		pcall(hooksecurefunc, fs, "SetFontObject", OnDurationFontObject)
	end

	if not pcall(ApplyLook, fs) then
		styling[fs] = false
		coloring[fs] = false
	end

	ApplyAnchor(fs, btn, ele, prefix)
	if IsTimeMode(GetFormat(fs)) and not btn.maDurationOnUpdate and btn.HookScript then
		btn.maDurationOnUpdate = true
		pcall(btn.HookScript, btn, "OnUpdate", MoveAny.Profile("script durationtext OnUpdate", OnUpdateDuration))
	end

	SafeApplyFormat(fs)
	return true
end

local buttonLists = {}
local buttonListStamp = nil
local function CollectAuraButtons(root, globalPrefix)
	local list = {}
	local seen = {}
	local function add(btn)
		if btn == nil or type(btn) ~= "table" or seen[btn] then return end
		seen[btn] = true
		table.insert(list, btn)
	end

	if root then
		if root.AuraContainer then
			MoveAny:ForeachChildren(root.AuraContainer, function(child) add(child) end, "MoveAny AuraDurations container")
		elseif root.GetChildren then
			MoveAny:ForeachChildren(root, function(child)
				local childName = MoveAny:GetName(child)
				if childName and (strfind(childName, "Buff", 1, true) or strfind(childName, "Aura", 1, true)) then add(child) end
			end, "MoveAny AuraDurations root")
		end
	end

	if globalPrefix then
		for i = 1, 40 do
			add(_G[globalPrefix .. i])
		end
	end

	return list
end

local function ForeachAuraButton(root, globalPrefix, callback)
	local now = GetTime()
	if buttonListStamp ~= now then
		buttonListStamp = now
		wipe(buttonLists)
	end

	local key = globalPrefix or root
	if key == nil then return end
	local list = buttonLists[key]
	if list == nil then
		list = CollectAuraButtons(root, globalPrefix)
		buttonLists[key] = list
	end

	for i = 1, #list do
		callback(list[i])
	end
end

local function GetBuffEle()
	if not MoveAny:IsEnabled("BUFFS", false) then return nil end
	local build = MoveAny:GetWoWBuild()
	if (build == "RETAIL" or build == "CLASSIC" or build == "TBC") and BuffFrame then return "BuffFrame" end
	return "MABuffBar"
end

local function GetDebuffEle()
	if MoveAny:IsEnabled("DEBUFFS", false) then
		local build = MoveAny:GetWoWBuild()
		if (build == "RETAIL" or build == "CLASSIC" or build == "TBC" or build == "MISTS") and DebuffFrame then return "DebuffFrame", "MADEBUFFDURATION" end
		return "MADebuffBar", "MADEBUFFDURATION"
	end

	local buffEle = GetBuffEle()
	if buffEle then return buffEle, "MABUFFDURATION" end
	return nil
end

local function GetFormatTarget(btn)
	if btn.maDurationEle then return btn.maDurationEle, btn.maDurationKey end
	local btnName = MoveAny:GetName(btn)
	if btnName and strfind(btnName, "Debuff", 1, true) then return GetDebuffEle() end
	local buffEle = GetBuffEle()
	if buffEle then return buffEle, "MABUFFDURATION" end
	return nil
end

local function OnAuraButtonUpdateDuration(btn, timeLeft)
	if not timeLeft then return end
	if type(btn) ~= "table" then return end
	local fs = GetDurationFontString(btn)
	if fs == nil then return end
	btn.maDurationLeft = timeLeft
	btn.maDurationStamp = GetTime()
	local ele, prefix = GetFormatTarget(btn)
	if ele == nil then return end
	local mode = Opt(ele, GetPrefixKeys(prefix).FORMAT, 0)
	if mode == 0 then return end
	if mode == 1 or mode == 3 then
		local formatString, value = SecondsToTimeAbbrev(timeLeft)
		if type(formatString) == "string" then
			local new = mode == 3 and GetShortFmt(formatString) or GetCompactFmt(formatString)
			applying[fs] = true
			local ok = pcall(fs.SetFormattedText, fs, new, value)
			applying[fs] = false
			if not ok then return end
		end
	else
		local new = RenderTime(mode, timeLeft)
		if new and fs.maDurationLastText ~= new then
			fs.maDurationLastText = new
			applying[fs] = true
			pcall(fs.SetText, fs, new)
			applying[fs] = false
		end
	end
end

function MoveAny:TryHookAuraDuration()
	if durationHooked then return true end
	if type(AuraButton_UpdateDuration) ~= "function" then return false end
	durationHooked = true
	pcall(hooksecurefunc, "AuraButton_UpdateDuration", function(btn, timeLeft) pcall(OnAuraButtonUpdateDuration, btn, timeLeft) end)
	return true
end

function MoveAny:UpdateAuraDurations(from, onlyNew)
	MoveAny:TryHookAuraDuration()
	local styled, total = 0, 0
	local buffEle = GetBuffEle()
	if buffEle then
		ForeachAuraButton(BuffFrame, "BuffButton", function(btn)
			total = total + 1
			if MoveAny:StyleAuraDuration(btn, buffEle, "MABUFFDURATION", onlyNew) then styled = styled + 1 end
		end)

		for i = 1, 3 do
			local te = _G["TempEnchant" .. i]
			if te then
				total = total + 1
				if MoveAny:StyleAuraDuration(te, buffEle, "MABUFFDURATION", onlyNew) then styled = styled + 1 end
			end
		end
	end

	local debuffEle, debuffPrefix = GetDebuffEle()
	if debuffEle then
		ForeachAuraButton(DebuffFrame, "DebuffButton", function(btn)
			total = total + 1
			if MoveAny:StyleAuraDuration(btn, debuffEle, debuffPrefix, onlyNew) then styled = styled + 1 end
		end)
	end

	if MoveAny.LayoutAuraGrid then
		if buffEle == "BuffFrame" and BuffFrame then MoveAny:LayoutAuraGrid(BuffFrame, buffEle, "MABUFF", "BuffButton") end
		if debuffEle == "DebuffFrame" and DebuffFrame then MoveAny:LayoutAuraGrid(DebuffFrame, debuffEle, "MADEBUFF", "DebuffButton") end
	end

	if MoveAny:DEBUG() and from ~= "late" then MoveAny:MSG("[UpdateAuraDurations]", tostring(from), "styled", styled, "of", total, "hookfires", auraHookFires, "reanchored", reanchored) end
	return styled, total
end

local function StyleAuraButtonNow(btn)
	if type(btn) ~= "table" then return end
	local ele, prefix = GetFormatTarget(btn)
	if ele == nil then return end
	MoveAny:StyleAuraDuration(btn, ele, prefix, true)
end

local function RunAuraFrameHook(from)
	if inAuraFrameHook then return end
	inAuraFrameHook = true
	auraHookFires = auraHookFires + 1
	if auraHookFires == 1 and MoveAny:DEBUG() then MoveAny:MSG("[HookAuraFrames] first fire", tostring(from)) end
	pcall(MoveAny.UpdateAuraDurations, MoveAny, from, true)
	inAuraFrameHook = false
end

local function HookAuraFrame(frame, from)
	if type(frame) ~= "table" or hookedAuraFrames[frame] then return false end
	local hooked = false
	for i = 1, #AURA_FRAME_METHODS do
		local method = AURA_FRAME_METHODS[i]
		if type(frame[method]) == "function" and pcall(hooksecurefunc, frame, method, function() RunAuraFrameHook(from .. ":" .. method) end) then hooked = true end
	end

	if hooked then hookedAuraFrames[frame] = true end
	return hooked
end

local function HookAuraGlobals()
	if auraGlobalsHooked then return false end
	if type(_G["AuraButton_Update"]) ~= "function" then return false end
	auraGlobalsHooked = true
	pcall(hooksecurefunc, "AuraButton_Update", function(buttonName, index)
		if type(buttonName) ~= "string" then return end
		pcall(StyleAuraButtonNow, _G[buttonName .. tostring(index or "")])
	end)

	return true
end

function MoveAny:HookAuraFrames()
	local hooked = false
	if HookAuraFrame(BuffFrame, "BuffFrame") then hooked = true end
	if HookAuraFrame(DebuffFrame, "DebuffFrame") then hooked = true end
	if HookAuraGlobals() then hooked = true end
	if hooked and MoveAny:DEBUG() then MoveAny:MSG("[HookAuraFrames] installed") end
	return hooked
end

local pendingFull = false
local function ScheduleAuraDurations(from)
	if from == "PLAYER_ENTERING_WORLD" then pendingFull = true end
	if pending then return end
	pending = true
	MoveAny:After(0, function()
		local full = pendingFull
		pending = false
		pendingFull = false
		MoveAny:UpdateAuraDurations(from, not full)
	end, "UpdateAuraDurations")
end

local latePending = false
local function ScheduleLateAuraPass()
	if latePending then return end
	latePending = true
	MoveAny:After(0.25, function()
		latePending = false
		MoveAny:UpdateAuraDurations("late", true)
	end, "LateAuraDurations")
end

function MoveAny:InitAuraDurations()
	MoveAny:TryHookAuraDuration()
	MoveAny:HookAuraFrames()
	local f = CreateFrame("FRAME")
	MoveAny:RegisterEvent(f, "UNIT_AURA", "player")
	MoveAny:RegisterEvent(f, "PLAYER_ENTERING_WORLD")
	MoveAny:RegisterEvent(f, "WEAPON_ENCHANT_CHANGED")
	MoveAny:RegisterEvent(f, "UNIT_INVENTORY_CHANGED", "player")
	MoveAny:OnEvent(f, function(sel, event, ...)
		if event == "UNIT_AURA" then pcall(NoteAuraUpdate, ...) end
		if event == "PLAYER_ENTERING_WORLD" then
			MoveAny.eleOptionGen = (MoveAny.eleOptionGen or 0) + 1
			MoveAny:HookAuraFrames()
		end
		ScheduleAuraDurations(event)
		ScheduleLateAuraPass()
	end, "InitAuraDurations")
	for i, delay in ipairs({0.5, 1, 2, 4, 8}) do
		MoveAny:After(delay, function() MoveAny:UpdateAuraDurations("init " .. delay) end, "InitAuraDurations")
	end

end
