local _, MoveAny = ...
local hooksecurefunc = MoveAny.hooksecurefunc
local function Opt(ele, key, default)
	return MoveAny:GetEleOptionFast(ele, key, default)
end
local PROTOTYPEFONT = "Interface\\AddOns\\MoveAny\\media\\Prototype.ttf"
local weakMeta = {__mode = "k"}
local btnState = setmetatable({}, weakMeta)
local fsState = setmetatable({}, weakMeta)
local function GetBtnState(btn)
	local s = btnState[btn]
	if s == nil then
		s = {}
		btnState[btn] = s
	end

	return s
end

local function GetFSState(fs)
	local s = fsState[fs]
	if s == nil then
		s = {}
		fsState[fs] = s
	end

	return s
end

local origSize = {}
local origSizeSet = {}
local applying = setmetatable({}, weakMeta)
local coloring = setmetatable({}, weakMeta)
local styling = setmetatable({}, weakMeta)
local pending = false
local hookedAuraFrames = setmetatable({}, weakMeta)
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

local scanCount, scanFirst, scanNamed, scanSkip
local function ScanDurationRegion(region)
	if region ~= scanSkip and IsFontString(region) then
		scanCount = scanCount + 1
		if scanFirst == nil then scanFirst = region end
		if scanNamed == nil then
			local regionName = MoveAny:GetName(region)
			if regionName and strfind(regionName, "Duration", 1, true) then scanNamed = region end
		end
	end
end

local function ScanForDuration(btn)
	if btn.GetRegions == nil or btn.GetNumRegions == nil then return nil end
	scanSkip = FindCountFontString(btn)
	scanCount = 0
	scanFirst = nil
	scanNamed = nil
	MoveAny:ForeachRegions(btn, ScanDurationRegion, "MoveAny ScanForDuration")
	local res = scanNamed or (scanCount == 1 and scanFirst or nil)
	scanSkip, scanFirst, scanNamed = nil, nil, nil
	return res
end

local function GetDurationFontString(btn)
	local bs = GetBtnState(btn)
	if IsFontString(bs.fs) then return bs.fs end
	if bs.miss and bs.miss > 3 then return nil end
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
		bs.miss = (bs.miss or 0) + 1
		return nil
	end

	bs.fs = fs
	return fs
end

local function GetIconRegion(btn)
	local bs = GetBtnState(btn)
	if IsTexture(bs.icon) then return bs.icon end
	if bs.iconChecked then return nil end
	bs.iconChecked = true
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

	bs.icon = icon
	return icon
end

local function IsSafeNumber(val)
	if type(val) ~= "number" then return false end
	if MoveAny.CanAccessValue and not MoveAny:CanAccessValue(val) then return false end

	return true
end

local function CalcDurationLeft(leftVal, stampVal)
	return leftVal - (GetTime() - stampVal)
end

local function GetTimeLeft(btn)
	local bs = btnState[btn]
	if bs and bs.left ~= nil then
		if IsSafeNumber(bs.left) and IsSafeNumber(bs.stamp) then
			local ok, left = pcall(CalcDurationLeft, bs.left, bs.stamp)
			if ok and IsSafeNumber(left) then return left end
		end

		bs.left = nil
		bs.stamp = nil
	end

	local exp = btn.expirationTime
	if IsSafeNumber(exp) and exp > 0 then return exp - GetTime() end
	local tl = btn.timeLeft
	if IsSafeNumber(tl) then return tl end
	local cd = btn.Cooldown or btn.cooldown
	if cd == nil then
		local btnName = btn.GetName and btn:GetName()
		if btnName then cd = _G[btnName .. "Cooldown"] end
	end

	if type(cd) == "table" and cd.GetCooldownTimes then
		local ok, start, dur = pcall(cd.GetCooldownTimes, cd)
		if ok and IsSafeNumber(start) and IsSafeNumber(dur) and dur > 0 then return (start + dur) / 1000 - GetTime() end
	end
	return nil
end

function MoveAny:GetDigitalDuration(seconds)
	if not IsSafeNumber(seconds) then return nil end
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
			FONT = prefix .. "FONT",
			SIZE = prefix .. "SIZE",
			OUTLINE = prefix .. "OUTLINE",
			ANCHOR = prefix .. "ANCHOR",
			SPACING = prefix .. "SPACING",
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
	local fstate = fsState[fs]
	if fstate == nil or fstate.ele == nil or fstate.key == nil then return 0 end
	return Opt(fstate.ele, GetPrefixKeys(fstate.key).FORMAT, 0)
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
	if MoveAny.CanAccessValue and not MoveAny:CanAccessValue(fmt) then return nil end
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
	if not IsSafeNumber(seconds) then return nil end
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

local function FormatDurationExample(mode)
	if IsTimeMode(mode) then return RenderTime(mode, EXAMPLESECONDS) end
	local fmt, value = GetExampleFormat()
	if mode == 0 then return format(fmt, value) end
	local new = nil
	if mode == 3 then new = ShortenSpaced(fmt) end
	if new == nil then new = (string.gsub(fmt, "%s+", "")) end
	return format(new, value)
end

function MoveAny:GetDurationFormatExample(mode)
	local ok, res = pcall(FormatDurationExample, mode)
	if ok and type(res) == "string" then return res end
	return nil
end

local refreshTex = {}
local refreshStamp = 0
local function ReadAuraIconId(aura)
	local id = aura.icon
	if type(id) ~= "number" then return nil end

	return id
end

local function NoteRefreshTex(aura)
	if type(aura) ~= "table" then return end
	local ok, tex = pcall(ReadAuraIconId, aura)
	if not ok or not IsSafeNumber(tex) then return end

	refreshStamp = GetTime()
	refreshTex[tex] = refreshStamp
end

local function TakeRefresh(btn, now)
	if now - refreshStamp > 2 then return false end
	local bs = GetBtnState(btn)
	if type(bs.refresh) == "number" and bs.refresh >= refreshStamp then return false end
	if MoveAny.GetAuraIconTexture == nil then return false end
	local tex = MoveAny:GetAuraIconTexture(btn)
	if MoveAny.CanAccessValue and not MoveAny:CanAccessValue(tex) then return false end
	if tex == nil or tex == false then return false end

	local stamp = refreshTex[tex]
	if type(stamp) ~= "number" then return false end
	if now - stamp > 2 then return false end
	if type(bs.refresh) == "number" and bs.refresh >= stamp then return false end
	bs.refresh = stamp

	return true
end

local function MultiplyNumbers(a, b)
	return a * b
end

local function ComputeRefreshBump(bs, value, factor, now, fresh)
	if fresh then return value * factor end
	local lower = (value - 1) * factor
	if bs.left - (now - bs.stamp) < lower - 1 then return value * factor end

	return nil
end

local function TrackDigital(btn, fmt, value)
	local factor = GetUnitFactor(fmt)
	if factor == nil then return end

	if type(value) ~= "number" then return end
	local bs = GetBtnState(btn)
	local now = GetTime()
	local gap = type(bs.tick) ~= "number" or now - bs.tick > 2
	bs.tick = now
	if gap then bs.noMath = nil end
	if not IsSafeNumber(value) then
		bs.left = nil
		bs.stamp = nil
		bs.raw = nil
		bs.noMath = true
		bs.unit = factor
		return
	end

	if factor == 1 then
		bs.left = value
		bs.stamp = now
	elseif gap or bs.unit ~= factor or not IsSafeNumber(bs.raw) or value ~= bs.raw then
		local okMath, left = pcall(MultiplyNumbers, value, factor)
		if okMath and IsSafeNumber(left) then
			bs.left = left
			bs.stamp = now
		else
			bs.left = nil
			bs.stamp = nil
			bs.noMath = true
		end
	elseif IsSafeNumber(bs.left) and IsSafeNumber(bs.stamp) then
		local fresh = TakeRefresh(btn, now)
		local okBump, higher = pcall(ComputeRefreshBump, bs, value, factor, now, fresh)

		if okBump and IsSafeNumber(higher) then
			bs.left = higher
			bs.stamp = now
		end
	end

	bs.unit = factor
	bs.raw = value
end

local function GetColor(fs)
	local fstate = fsState[fs]
	if fstate == nil or fstate.ele == nil or fstate.key == nil then return nil end
	local keys = GetPrefixKeys(fstate.key)
	local r = Opt(fstate.ele, keys.COLOR_R, nil, "GetColor")
	if r == nil then return nil end
	return r, Opt(fstate.ele, keys.COLOR_G, 1), Opt(fstate.ele, keys.COLOR_B, 1), Opt(fstate.ele, keys.COLOR_A, 1)
end

local function ApplyColor(fs)
	if coloring[fs] then return end
	local fstate = fsState[fs]
	local r, g, b, a = GetColor(fs)
	if r == nil then
		if fstate and fstate.colored then
			fstate.colored = false
			coloring[fs] = true
			fs:SetTextColor(fstate.origColorR or 1, fstate.origColorG or 0.82, fstate.origColorB or 0, fstate.origColorA or 1)
			coloring[fs] = false
		end

		return
	end

	if fstate then fstate.colored = true end
	coloring[fs] = true
	fs:SetTextColor(r, g, b, a)
	coloring[fs] = false
end

local origOutline = {}
local function HasOutline(flags)
	local ok, res = pcall(strfind, flags, "OUTLINE", 1, true)
	return ok and res ~= nil
end

local function BuildOutlineFlags(origFlags, outline)
	local res = ""
	if strfind(origFlags, "MONOCHROME", 1, true) then res = "MONOCHROME" end
	if strfind(origFlags, "SLUG", 1, true) then res = res == "" and "SLUG" or (res .. ",SLUG") end
	if outline then
		local out = strfind(origFlags, "THICKOUTLINE", 1, true) and "THICKOUTLINE" or "OUTLINE"
		res = res == "" and out or (res .. "," .. out)
	end

	return res
end

local function GetOutlineFlags(origFlags, outline)
	if outline == nil then return origFlags end
	local ok, res = pcall(BuildOutlineFlags, origFlags, outline)
	if not ok then
		if outline then return "OUTLINE" end
		return ""
	end

	return res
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
	local fstate = fsState[fs]
	if fstate == nil or not fstate.captured then return end
	if styling[fs] then return end
	local keys = GetPrefixKeys(fstate.key)
	local fontOpt = Opt(fstate.ele, keys.FONT, 0)
	local sizeOpt = Opt(fstate.ele, keys.SIZE, nil)
	local outlineOpt = Opt(fstate.ele, keys.OUTLINE, nil)
	local isDefault = (fontOpt == nil or fontOpt == 0) and sizeOpt == nil and outlineOpt == nil
	if isDefault and not fstate.resized then
		ApplyColor(fs)

		return
	end

	styling[fs] = true
	local path = fstate.origFont
	if MoveAny.DurationFonts[fontOpt] == "PROTOTYPE" then path = PROTOTYPEFONT end
	local size = sizeOpt or fstate.origSize
	local flags = GetOutlineFlags(fstate.origFlags, outlineOpt)
	if type(path) == "string" and path ~= "" and type(size) == "number" and size > 0 then
		fstate.resized = not isDefault
		if fs:SetFont(path, size, flags) == false and type(fstate.origFont) == "string" and fstate.origFont ~= "" then fs:SetFont(fstate.origFont, size, flags) end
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
	local fstate = fsState[fs]
	local btn = fstate and fstate.btn
	if btn == nil then return false end
	local ok, text = pcall(RenderBtnTime, btn, mode)

	if not ok or type(text) ~= "string" then return false end
	if fstate.lastText == text then return true end
	fstate.lastText = text
	applying[fs] = true
	fs:SetText(text)
	applying[fs] = false
	return true
end

local function WriteTimeFromFormat(fs, fmt, value, mode)
	local factor = GetUnitFactor(fmt)
	if factor == nil then return false end
	if mode ~= 2 then
		if not IsSafeNumber(value) then return false end
		local fstate = fsState[fs]
		local btn = fstate and fstate.btn
		local bs = btn and GetBtnState(btn)
		if bs and bs.noMath then return false end
		local okMath, seconds = pcall(MultiplyNumbers, value, factor)
		if not okMath then
			if bs then bs.noMath = true end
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
	if txt == nil or (MoveAny.CanAccessValue and not MoveAny:CanAccessValue(txt)) or txt == "" then return end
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
	if type(fmt) ~= "string" or (MoveAny.CanAccessValue and not MoveAny:CanAccessValue(fmt)) then return end

	local new = GetCompactFmt(fmt)
	if new == fmt then return end

	applying[fs] = true
	fs:SetFormattedText(new, value)
	applying[fs] = false
end

local function WriteShortFormat(fs, fmt, value)
	if type(fmt) ~= "string" or (MoveAny.CanAccessValue and not MoveAny:CanAccessValue(fmt)) then return end

	local new = GetShortFmt(fmt)
	if new == fmt then return end

	applying[fs] = true
	fs:SetFormattedText(new, value)
	applying[fs] = false
end

local function OnDurationText(fs)
	if applying[fs] then return end
	local fstate = fsState[fs]
	if fstate == nil or fstate.btn == nil then return end
	fstate.lastText = nil
	if not pcall(ApplyColor, fs) then coloring[fs] = false end
	SafeApplyFormat(fs)
end

local function OnDurationFormatted(fs, fmt, value)
	if applying[fs] then return end
	local fstate = fsState[fs]
	if fstate == nil or fstate.btn == nil then return end
	fstate.lastText = nil
	GetBtnState(fstate.btn).seen = GetTime()
	if not pcall(ApplyColor, fs) then coloring[fs] = false end
	local mode = GetFormat(fs)
	if mode == 0 then return end
	if mode == 1 then
		if not pcall(WriteCompactFormat, fs, fmt, value) then applying[fs] = false end
	elseif mode == 3 then
		if not pcall(WriteShortFormat, fs, fmt, value) then applying[fs] = false end
	elseif IsTimeMode(mode) then
		pcall(TrackDigital, fstate.btn, fmt, value)
		if not TryTimeFromBase(fs, mode) then
			applying[fs] = false
			if not pcall(WriteTimeFromFormat, fs, fmt, value, mode) then applying[fs] = false end
		end
	end
end

local function OnDurationColor(fs)
	local fstate = fsState[fs]
	if fstate == nil or fstate.btn == nil then return end
	if not pcall(ApplyColor, fs) then coloring[fs] = false end
end

local function OnDurationFontObject(fs)
	local fstate = fsState[fs]
	if fstate == nil or fstate.btn == nil then return end
	if not pcall(ApplyLook, fs) then
		styling[fs] = false
		coloring[fs] = false
	end
end

local function OnUpdateDuration(btn, elapsed)
	local bs = btnState[btn]
	local fs = bs and bs.fs
	if fs == nil then return end
	bs.elapsed = (bs.elapsed or 0) + elapsed
	if bs.elapsed < 0.2 then return end
	bs.elapsed = 0
	if type(bs.seen) ~= "number" or GetTime() - bs.seen > 3 then return end
	local mode = GetFormat(fs)
	if not IsTimeMode(mode) then return end
	local left = GetTimeLeft(btn)
	if not IsSafeNumber(left) then return end
	local sec = math.floor(left + 0.5)
	if bs.lastShownSec == sec and bs.lastShownMode == mode then return end
	bs.lastShownSec = sec
	bs.lastShownMode = mode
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

local function ReadSafeColor(fs, fr, fg, fb, fa)
	if fs.GetTextColor == nil then return fr, fg, fb, fa end
	local r, g, b, a = fs:GetTextColor()
	if MoveAny.CanAccessValues and not MoveAny:CanAccessValues(r, g, b, a) then return fr, fg, fb, fa end
	if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return fr, fg, fb, fa end
	return r, g, b, type(a) == "number" and a or fa
end

local function CaptureOriginals(fs, btn)
	local fstate = GetFSState(fs)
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

	fstate.origFont = (type(font) == "string" and font ~= "") and font or (STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF")
	fstate.origSize = (type(size) == "number" and size > 0) and size or 10
	fstate.origFlags = type(flags) == "string" and flags or ""
	fstate.origJH = (type(jh) == "string" and jh ~= "") and jh or "CENTER"
	fstate.origJV = (type(jv) == "string" and jv ~= "") and jv or "MIDDLE"
	fstate.origColorR, fstate.origColorG, fstate.origColorB, fstate.origColorA = ReadSafeColor(fs, 1, 0.82, 0, 1)
	local rel = GetIconRegion(btn) or btn
	fstate.origP1, fstate.origP2, fstate.origP3, fstate.origP4, fstate.origP5 = SafePoint(p1, p2, p3, p4, p5, "TOP", rel, "BOTTOM", 0, 0)
end

local function FallbackOriginals(fs, btn)
	local fstate = GetFSState(fs)
	local rel = GetIconRegion(btn) or btn
	fstate.origFont = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
	fstate.origSize = 10
	fstate.origFlags = ""
	fstate.origJH = "CENTER"
	fstate.origJV = "MIDDLE"
	fstate.origColorR, fstate.origColorG, fstate.origColorB, fstate.origColorA = 1, 0.82, 0, 1
	fstate.origP1 = "TOP"
	fstate.origP2 = rel
	fstate.origP3 = "BOTTOM"
	fstate.origP4 = 0
	fstate.origP5 = 0
end

local function RestoreOriginals(fs, btn)
	local fstate = fsState[fs]
	if fstate == nil then return end
	if type(fstate.origJH) == "string" and fstate.origJH ~= "" then fs:SetJustifyH(fstate.origJH) end
	if type(fstate.origJV) == "string" and fstate.origJV ~= "" then fs:SetJustifyV(fstate.origJV) end
	local rel = GetIconRegion(btn) or btn
	local p1, p2, p3, p4, p5 = SafePoint(fstate.origP1, fstate.origP2, fstate.origP3, fstate.origP4, fstate.origP5, "TOP", rel, "BOTTOM", 0, 0)
	if type(p1) ~= "string" or p1 == "" or p2 == nil then return end
	fs:ClearAllPoints()
	fs:SetPoint(p1, p2, p3, p4, p5)
end

local countOrigSize = {}
local countOrigSizeSet = {}
local function ComputeClampedSize(size, fallback)
	local val = size or fallback
	if val < 4 then val = 4 end
	if val > 16 then val = 16 end
	return math.floor(val + 0.5)
end

local function ClampDefaultSize(size, fallback)
	local ok, res = pcall(ComputeClampedSize, size, fallback)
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
	local fstate = GetFSState(fs)
	local font, size, flags = fs:GetFont()
	local p1, p2, p3, p4, p5 = fs:GetPoint()
	if MoveAny.CanAccessValues and not MoveAny:CanAccessValues(font, size, flags) then
		font, size, flags = nil, nil, nil
	end

	fstate.countOrigFont = (type(font) == "string" and font ~= "") and font or (STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF")
	fstate.countOrigSize = (type(size) == "number" and size > 0) and size or 12
	fstate.countOrigFlags = type(flags) == "string" and flags or "OUTLINE"
	fstate.countOrigColorR, fstate.countOrigColorG, fstate.countOrigColorB, fstate.countOrigColorA = ReadSafeColor(fs, 1, 1, 1, 1)
	local rel = GetIconRegion(btn) or btn
	fstate.countOrigP1, fstate.countOrigP2, fstate.countOrigP3, fstate.countOrigP4, fstate.countOrigP5 = SafePoint(p1, p2, p3, p4, p5, "BOTTOMRIGHT", rel, "BOTTOMRIGHT", -2, 2)
end

local function FallbackCountOriginals(fs, btn)
	local fstate = GetFSState(fs)
	local rel = GetIconRegion(btn) or btn
	fstate.countOrigFont = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
	fstate.countOrigSize = 12
	fstate.countOrigFlags = "OUTLINE"
	fstate.countOrigColorR, fstate.countOrigColorG, fstate.countOrigColorB, fstate.countOrigColorA = 1, 1, 1, 1
	fstate.countOrigP1 = "BOTTOMRIGHT"
	fstate.countOrigP2 = rel
	fstate.countOrigP3 = "BOTTOMRIGHT"
	fstate.countOrigP4 = -2
	fstate.countOrigP5 = 2
end

local function ApplyCountLook(fs, ele, prefix)
	local fstate = GetFSState(fs)
	local keys = GetPrefixKeys(prefix)
	local size = Opt(ele, keys.SIZE, nil, "ApplyCountLook")
	local outline = Opt(ele, keys.OUTLINE, nil, "ApplyCountLook")
	local font = Opt(ele, keys.FONT, nil, "ApplyCountLook")
	local isDefault = size == nil and outline == nil and (font == nil or font == 0)
	if isDefault and not fstate.countResized then return end
	if size == nil then size = fstate.countOrigSize end
	local path = fstate.countOrigFont
	if MoveAny.DurationFonts[font] == "PROTOTYPE" then path = PROTOTYPEFONT end
	local flags = GetOutlineFlags(fstate.countOrigFlags, outline)
	fstate.countResized = not isDefault
	if fs:SetFont(path, size, flags) == false then fs:SetFont(fstate.countOrigFont, size, flags) end
	ApplyShadow(fs, flags)
end

local function ApplyCountAnchor(fs, btn, ele, prefix)
	local fstate = GetFSState(fs)
	local keys = GetPrefixKeys(prefix)
	local point = MoveAny.DurationAnchors[Opt(ele, keys.ANCHOR, 0)]
	if anchors[point] == nil then
		if not fstate.countMoved then return end
		fstate.countMoved = false
		local rel = GetIconRegion(btn) or btn
		local p1, p2, p3, p4, p5 = SafePoint(fstate.countOrigP1, fstate.countOrigP2, fstate.countOrigP3, fstate.countOrigP4, fstate.countOrigP5, "BOTTOMRIGHT", rel, "BOTTOMRIGHT", -2, 2)
		if type(p1) ~= "string" or p1 == "" or p2 == nil then return end
		fs:ClearAllPoints()
		fs:SetPoint(p1, p2, p3, p4, p5)

		return
	end

	local spacing = Opt(ele, keys.SPACING, 0)
	fstate.countMoved = true
	fs:ClearAllPoints()
	fs:SetPoint(point, GetIconRegion(btn) or btn, point, -anchors[point][2] * spacing, -anchors[point][3] * spacing)
end

local countColoring = setmetatable({}, weakMeta)
local function ApplyCountColor(fs)
	if countColoring[fs] then return end
	local fstate = fsState[fs]
	if fstate == nil or fstate.countEle == nil or fstate.countKey == nil then return end
	local keys = GetPrefixKeys(fstate.countKey)
	local r = Opt(fstate.countEle, keys.COLOR_R, nil, "ApplyCountColor")
	if r == nil then
		if fstate.countColored then
			fstate.countColored = false
			countColoring[fs] = true
			fs:SetTextColor(fstate.countOrigColorR or 1, fstate.countOrigColorG or 1, fstate.countOrigColorB or 1, fstate.countOrigColorA or 1)
			countColoring[fs] = false
		end

		return
	end

	fstate.countColored = true
	countColoring[fs] = true
	fs:SetTextColor(r, Opt(fstate.countEle, keys.COLOR_G, 1), Opt(fstate.countEle, keys.COLOR_B, 1), Opt(fstate.countEle, keys.COLOR_A, 1))
	countColoring[fs] = false
end

local function OnCountColor(fs)
	if not pcall(ApplyCountColor, fs) then countColoring[fs] = false end
end

local countPrefixCache = {}
local function GetCountPrefix(prefix)
	local cp = countPrefixCache[prefix]
	if cp == nil then
		cp = string.gsub(prefix, "DURATION$", "COUNT")
		countPrefixCache[prefix] = cp
	end

	return cp
end

local function StyleAuraCount(btn, ele, prefix)
	local fs = FindCountFontString(btn)
	if fs == nil then return end
	local fstate = GetFSState(fs)
	local countPrefix = GetCountPrefix(prefix)
	local gen = MoveAny.eleOptionGen or 0
	if fstate.countHooked and fstate.countGen == gen and fstate.countEle == ele and fstate.countKey == countPrefix then return end
	fstate.countEle = ele
	fstate.countKey = countPrefix
	fstate.countGen = gen
	if not fstate.countHooked then
		fstate.countHooked = true
		pcall(_G.hooksecurefunc, fs, "SetTextColor", OnCountColor)
	end

	if not fstate.countCaptured then
		fstate.countCaptured = true
		if not pcall(CaptureCountOriginals, fs, btn) then FallbackCountOriginals(fs, btn) end
	end

	if countOrigSizeSet[ele] == nil then
		countOrigSizeSet[ele] = true
		countOrigSize[ele] = fstate.countOrigSize
		countOrigOutline[ele] = HasOutline(fstate.countOrigFlags)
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

local function ReadTableLen(tab)
	return #tab
end

local function SafeLen(tab)
	if type(tab) ~= "table" or IsSecretTable(tab) then return 0 end
	local ok, n = pcall(ReadTableLen, tab)
	if ok and type(n) == "number" then return n end

	return 0
end

local function ReadUpdateInfoFields(updateInfo)
	return updateInfo.addedAuras, updateInfo.updatedAuraInstanceIDs
end

local function NoteAuraUpdate(unit, updateInfo)
	if unit ~= "player" then return end
	if type(updateInfo) ~= "table" or IsSecretTable(updateInfo) then return end
	local okFields, added, updated = pcall(ReadUpdateInfoFields, updateInfo)
	if not okFields then return end
	for i = 1, SafeLen(added) do
		NoteRefreshTex(added[i])
	end

	if C_UnitAuras == nil or C_UnitAuras.GetAuraDataByAuraInstanceID == nil then return end
	for i = 1, SafeLen(updated) do
		local id = updated[i]
		if IsSafeNumber(id) then
			local okData, data = pcall(C_UnitAuras.GetAuraDataByAuraInstanceID, "player", id)
			if okData then NoteRefreshTex(data) end
		end
	end
end

local function OnDurationMoved(fs)
	local fstate = fsState[fs]
	if fstate and not fstate.anchoring then fstate.anchorPoint = nil end
end

local function ApplyAnchorPosition(fs, p1, rel, point, x, y)
	fs:SetJustifyH("CENTER")
	fs:SetJustifyV("MIDDLE")
	fs:ClearAllPoints()
	fs:SetPoint(p1, rel, point, x, y)
end

local function ApplyAnchor(fs, btn, ele, prefix, onlyChanged)
	local fstate = GetFSState(fs)
	local keys = GetPrefixKeys(prefix)
	local point = MoveAny.DurationAnchors[Opt(ele, keys.ANCHOR, 0)]
	local anchor = anchors[point]
	if anchor == nil then
		fstate.anchorPoint = nil
		if not fstate.moved then return false end
		fstate.moved = false
		pcall(RestoreOriginals, fs, btn)

		return false
	end

	local spacing = Opt(ele, keys.SPACING, 0)
	local rel = GetIconRegion(btn) or btn
	if onlyChanged and fstate.anchorPoint == point and fstate.anchorSpacing == spacing and fstate.anchorRel == rel then return true end
	if not fstate.anchorHooked then
		fstate.anchorHooked = true
		pcall(_G.hooksecurefunc, fs, "SetPoint", OnDurationMoved)
		pcall(_G.hooksecurefunc, fs, "ClearAllPoints", OnDurationMoved)
	end

	local x = anchor[2] * spacing
	local y = anchor[3] * spacing
	fstate.anchoring = true
	fstate.moved = true
	pcall(ApplyAnchorPosition, fs, anchor[1], rel, point, x, y)
	fstate.anchoring = false
	fstate.anchorPoint = point
	fstate.anchorSpacing = spacing
	fstate.anchorRel = rel
	reanchored = reanchored + 1

	return true
end

function MoveAny:StyleAuraDuration(btn, ele, prefix, onlyNew)
	if btn == nil or ele == nil or type(btn) ~= "table" then return false end
	local shown = type(btn.IsShown) ~= "function" or btn:IsShown()
	if not shown then return false end
	local now = GetTime()
	local bs = GetBtnState(btn)
	local gen = MoveAny.eleOptionGen or 0
	if onlyNew and bs.styleStamp == now and bs.fs then
		local existingFS = fsState[bs.fs]
		if existingFS and existingFS.styleGen == gen and existingFS.anchorPoint ~= nil then return true end
	end

	prefix = prefix or "MABUFFDURATION"
	local fs = GetDurationFontString(btn)
	pcall(StyleAuraCount, btn, ele, prefix)
	if fs == nil then return false end
	local fstate = GetFSState(fs)
	if fstate.hooked and fstate.styleGen == gen and fstate.ele == ele and fstate.key == prefix then
		ApplyAnchor(fs, btn, ele, prefix, true)
		bs.styleStamp = now

		return true
	end

	fstate.styleGen = gen

	if not fstate.captured then
		fstate.captured = true
		if not pcall(CaptureOriginals, fs, btn) then FallbackOriginals(fs, btn) end
	end

	if origSizeSet[ele] == nil then
		origSizeSet[ele] = true
		origSize[ele] = fstate.origSize
		origOutline[ele] = HasOutline(fstate.origFlags)
	end

	fstate.btn = btn
	fstate.ele = ele
	fstate.key = prefix
	if not fstate.hooked then
		fstate.hooked = true
		pcall(_G.hooksecurefunc, fs, "SetText", OnDurationText)
		pcall(_G.hooksecurefunc, fs, "SetFormattedText", OnDurationFormatted)
		pcall(_G.hooksecurefunc, fs, "SetTextColor", OnDurationColor)
		pcall(_G.hooksecurefunc, fs, "SetVertexColor", OnDurationColor)
		pcall(_G.hooksecurefunc, fs, "SetFontObject", OnDurationFontObject)
	end

	if not pcall(ApplyLook, fs) then
		styling[fs] = false
		coloring[fs] = false
	end

	ApplyAnchor(fs, btn, ele, prefix)
	if IsTimeMode(GetFormat(fs)) and not bs.onUpdate and btn.HookScript then
		bs.onUpdate = true
		pcall(btn.HookScript, btn, "OnUpdate", MoveAny.Profile("script durationtext OnUpdate", OnUpdateDuration))
	end

	SafeApplyFormat(fs)
	bs.styleStamp = now
	return true
end

local buttonLists = {}
local buttonListStamps = {}
local collectList, collectSeen = nil, {}
local function AddAuraButton(btn)
	if btn == nil or type(btn) ~= "table" or collectSeen[btn] then return end
	collectSeen[btn] = true
	table.insert(collectList, btn)
end

local function AddAuraRootChild(child)
	local childName = MoveAny:GetName(child)
	if childName and (strfind(childName, "Buff", 1, true) or strfind(childName, "Aura", 1, true)) then AddAuraButton(child) end
end

local function CollectAuraButtonsInto(list, root, globalPrefix)
	wipe(list)
	wipe(collectSeen)
	collectList = list
	if root then
		if root.AuraContainer then
			MoveAny:ForeachChildren(root.AuraContainer, AddAuraButton, "MoveAny AuraDurations container")
		elseif root.GetChildren then
			MoveAny:ForeachChildren(root, AddAuraRootChild, "MoveAny AuraDurations root")
		end
	end

	if globalPrefix then
		for i = 1, 40 do
			AddAuraButton(_G[globalPrefix .. i])
		end
	end

	collectList = nil
	return list
end

local function ForeachAuraButton(root, globalPrefix, callback)
	local key = globalPrefix or root
	if key == nil then return end
	local now = GetTime()
	local list = buttonLists[key]
	if list == nil then
		list = {}
		buttonLists[key] = list
	end

	if buttonListStamps[key] ~= now then
		buttonListStamps[key] = now
		CollectAuraButtonsInto(list, root, globalPrefix)
	end

	for i = 1, #list do
		callback(list[i])
	end
end

local function GetBuffEle()
	if not MoveAny:IsEnabled("BUFFS", false) then return nil end
	local build = MoveAny:GetWoWBuild()
	if (build == "RETAIL" or build == "CLASSIC" or build == "TBC" or build == "MISTS") and BuffFrame then return "BuffFrame" end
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
	local bs = btnState[btn]
	local fs = bs and bs.fs
	local fstate = fs and fsState[fs]
	if fstate and fstate.ele then return fstate.ele, fstate.key end
	local btnName = MoveAny:GetName(btn)
	if btnName and strfind(btnName, "Debuff", 1, true) then return GetDebuffEle() end
	local buffEle = GetBuffEle()
	if buffEle then return buffEle, "MABUFFDURATION" end
	return nil
end

local function OnAuraButtonUpdateDuration(btn, timeLeft)
	if type(timeLeft) ~= "number" then return end
	if type(btn) ~= "table" then return end
	local fs = GetDurationFontString(btn)
	if fs == nil then return end
	local bs = GetBtnState(btn)
	if IsSafeNumber(timeLeft) then
		bs.left = timeLeft
		bs.stamp = GetTime()
	else
		bs.left = nil
		bs.stamp = nil
		return
	end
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
		local fstate = GetFSState(fs)
		if new and fstate.lastText ~= new then
			fstate.lastText = new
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
		if type(frame[method]) == "function" and pcall(_G.hooksecurefunc, frame, method, function() RunAuraFrameHook(from .. ":" .. method) end) then hooked = true end
	end

	if hooked then hookedAuraFrames[frame] = true end
	return hooked
end

local function HookAuraGlobals()
	if auraGlobalsHooked then return false end
	if type(_G["AuraButton_Update"]) ~= "function" then return false end
	auraGlobalsHooked = true
	pcall(_G.hooksecurefunc, "AuraButton_Update", function(buttonName, index)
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
		local arg1 = ...
		if (event == "UNIT_AURA" or event == "UNIT_INVENTORY_CHANGED") and arg1 ~= nil and arg1 ~= "player" then return end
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
