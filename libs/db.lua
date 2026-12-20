local AddonName, MoveAny = ...
local MADEBUG = false
local CACHE_EMPTY = {}
local framePointCache = {}
local frameScaleCache = {}
local sharedFrameKeys = {
	["QuestFrame"] = "GossipFrame",
}

local elePointCache = {}
local eleScaleCache = {}
local eleLayerCache = {}
function MoveAny:DEBUG()
	return MADEBUG
end

local dbChecked = false
function MoveAny:CheckDB(from)
	if dbChecked then return end
	if MoveAny:Loaded(from) == false then MoveAny:INFO("CheckDB", from) end
	--[[GLOBAL]]
	MATAB = MATAB or {}
	MATAB["PROFILES"] = MATAB["PROFILES"] or {}
	MATAB["PROFILER"] = nil
	--[[PER CHARACTER]]
	MATABPC = MATABPC or {}
	MATABPC["CURRENTPROFILE"] = MATABPC["CURRENTPROFILE"] or "DEFAULT"
	--[[VERSION OF DB]]
	MATAB["VERSION"] = MATAB["VERSION"] or 1
	if MATAB["VERSION"] < 2 then
		MATAB["VERSION"] = 2
		MATAB["PROFILES"] = MATAB["PROFILES"] or {}
		for pn, pt in pairs(MATAB["PROFILES"]) do
			pt["ELES"] = pt["ELES"] or {}
			pt["ELES"]["SIZES"] = pt["ELES"]["SIZES"] or {}
			pt["ELES"]["OPTIONS"] = pt["ELES"]["OPTIONS"] or {}
			for i, ft in pairs(pt["ELES"]["SIZES"]) do
				if ft.SCALE ~= nil then
					local val = tonumber(string.format("%.1f", ft.SCALE))
					ft.SCALE = val
				end
			end
		end
	end
end

function MoveAny:GetCP()
	MoveAny:CheckDB("GetCP")
	return MATABPC["CURRENTPROFILE"]
end

function MoveAny:SetCP(name)
	MoveAny:CheckDB("SetCP")
	MATABPC["CURRENTPROFILE"] = name
	MoveAny.eleOptionGen = (MoveAny.eleOptionGen or 0) + 1
	framePointCache = {}
	frameScaleCache = {}
	elePointCache = {}
	eleScaleCache = {}
	eleLayerCache = {}
end

function MoveAny:GetValidProfileName(name)
	MoveAny:CheckDB("GetValidProfileName")
	if MATAB["PROFILES"][name] == nil then return name end
	return MoveAny:GetValidProfileName(name .. " NEW")
end

function MoveAny:AddProfile(newname, other, noChange)
	MoveAny:CheckDB("AddProfile")
	local name = MoveAny:GetValidProfileName(newname)
	MATAB["PROFILES"][name] = MATAB["PROFILES"][name] or {}
	if other and MATAB["PROFILES"][other] then
		MATAB["PROFILES"][name] = MATAB["PROFILES"][other]
	else
		MATAB["PROFILES"][name]["FRAMES"] = MATAB["PROFILES"][name]["FRAMES"] or {}
		MATAB["PROFILES"][name]["FRAMES"]["POINTS"] = MATAB["PROFILES"][name]["FRAMES"]["POINTS"] or {}
		MATAB["PROFILES"][name]["FRAMES"]["SIZES"] = MATAB["PROFILES"][name]["FRAMES"]["SIZES"] or {}
		MATAB["PROFILES"][name]["ELES"] = MATAB["PROFILES"][name]["ELES"] or {}
		MATAB["PROFILES"][name]["ELES"]["POINTS"] = MATAB["PROFILES"][name]["ELES"]["POINTS"] or {}
		MATAB["PROFILES"][name]["ELES"]["SIZES"] = MATAB["PROFILES"][name]["ELES"]["SIZES"] or {}
		MATAB["PROFILES"][name]["ELES"]["OPTIONS"] = MATAB["PROFILES"][name]["ELES"]["OPTIONS"] or {}
		MATAB["PROFILES"][name]["ELES"]["OPTIONS"]["ACTIONBARS"] = MATAB["PROFILES"][name]["ELES"]["OPTIONS"]["ACTIONBARS"] or {}
	end

	if noChange then return end
	MoveAny:SetCP(name)
end

function MoveAny:RemoveProfile(name)
	if name == "DEFAULT" then return false end
	MoveAny:CheckDB("RemoveProfile")
	MATAB["PROFILES"][name] = nil
	MoveAny:SetCP("DEFAULT")
end

function MoveAny:ImportProfile(name, eleTab)
	MoveAny:CheckDB("ImportProfile")
	MoveAny:AddProfile(name)
	for i, v in pairs(eleTab) do
		MATAB["PROFILES"][name]["ELES"][i] = v
	end
end

local PROFILE_STRING_PREFIX = "!MA3!"
local PROFILE_STRING_PREFIX_V2 = "!MA2!"
local PROFILE_STRING_PREFIX_V1 = "!MA1!"
function MoveAny:CanEncodeProfiles()
	return C_EncodingUtil ~= nil and C_EncodingUtil.SerializeCBOR ~= nil and C_EncodingUtil.DeserializeCBOR ~= nil and C_EncodingUtil.CompressString ~= nil and C_EncodingUtil.DecompressString ~= nil and C_EncodingUtil.EncodeBase64 ~= nil and C_EncodingUtil.DecodeBase64 ~= nil
end

function MoveAny:GetProfileVersionError(reason, version)
	if reason ~= "VERSION" then return nil end
	if version then return string.format(MoveAny:Trans("LID_PROFILEVERSIONMISMATCH"), version, tostring(MoveAny:GetVersion())) end
	return string.format(MoveAny:Trans("LID_PROFILEVERSIONOLD"), tostring(MoveAny:GetVersion()))
end

function MoveAny:EncodeProfileString(name)
	MoveAny:CheckDB("EncodeProfileString")
	local profile = MATAB["PROFILES"][name]
	local version = MoveAny:GetVersion()
	if profile == nil or type(version) ~= "string" or not MoveAny:CanEncodeProfiles() then return nil end
	local ok, result = pcall(function()
		local data = C_EncodingUtil.SerializeCBOR({
			["VERSION"] = version,
			["ELES"] = profile["ELES"] or {}
		})

		return PROFILE_STRING_PREFIX .. C_EncodingUtil.EncodeBase64(C_EncodingUtil.CompressString(data))
	end)

	if ok and type(result) == "string" then return result end
	MoveAny:ERR("[EncodeProfileString] " .. tostring(result))
	return nil
end

function MoveAny:DecodeProfileString(text)
	if type(text) ~= "string" or not MoveAny:CanEncodeProfiles() then return nil end
	text = string.gsub(text, "%s", "")
	if string.sub(text, 1, #PROFILE_STRING_PREFIX_V1) == PROFILE_STRING_PREFIX_V1 then return nil, "VERSION" end
	if string.sub(text, 1, #PROFILE_STRING_PREFIX_V2) == PROFILE_STRING_PREFIX_V2 then return nil, "VERSION", string.match(string.sub(text, #PROFILE_STRING_PREFIX_V2 + 1), "^([%d%.]+)!") end
	if string.sub(text, 1, #PROFILE_STRING_PREFIX) ~= PROFILE_STRING_PREFIX then return nil end
	local ok, result = pcall(function()
		local data = C_EncodingUtil.DecompressString(C_EncodingUtil.DecodeBase64(string.sub(text, #PROFILE_STRING_PREFIX + 1)))
		return C_EncodingUtil.DeserializeCBOR(data)
	end)

	if not ok or type(result) ~= "table" then return nil end
	local version = result["VERSION"]
	local eles = result["ELES"]
	if type(version) ~= "string" or not string.match(version, "^[%d%.]+$") or type(eles) ~= "table" then return nil end
	if version ~= MoveAny:GetVersion() then return nil, "VERSION", version end
	local found = false
	for i, v in pairs(eles) do
		if type(i) ~= "string" or type(v) ~= "table" then return nil end
		if i == "POINTS" or i == "SIZES" or i == "OPTIONS" then found = true end
	end

	if not found then return nil end
	return eles
end

function MoveAny:RenameProfile(oldname, newname)
	MoveAny:CheckDB("RenameProfile")
	if MATAB["PROFILES"][newname] ~= nil then
		MoveAny:MSG("[RenameProfile] can't rename, new Name already exists.")
		return false
	end

	if MATAB["PROFILES"][oldname] == nil then
		MoveAny:MSG("[RenameProfile] can't rename, old Profile don't exists.")
		return false
	end

	local isCurrent = MoveAny:GetCP() == oldname
	MoveAny:AddProfile(newname, oldname)
	MoveAny:RemoveProfile(oldname)
	if isCurrent then MoveAny:SetCP(newname) end
	return true
end

function MoveAny:GetProfiles()
	MoveAny:CheckDB("GetProfiles")
	return MATAB["PROFILES"]
end

function MoveAny:IImportPointValue(profileName, n, t, key, dbKey)
	MoveAny:CheckDB("IImportPointValue")
	if MATAB["PROFILES"]["DEFAULT"] == nil then
		MoveAny:MSG("[MAIImportValue] Missing Default Profile")
		return
	end

	local eleName = nil
	local value = nil
	local s1, _ = strfind(n, key, 1, true)
	if s1 then
		eleName = strsub(n, 1, s1 - 1)
		if MATAB["PROFILES"]["DEFAULT"]["ELES"]["POINTS"][eleName] ~= nil then value = t end
	end

	if eleName and value then
		if MATAB["PROFILES"][profileName] == nil then
			MoveAny:MSG("[MAIImportValue] Missing Default Profile")
			return
		end

		MATAB["PROFILES"][profileName]["ELES"] = MATAB["PROFILES"][profileName]["ELES"] or {}
		MATAB["PROFILES"][profileName]["ELES"]["POINTS"] = MATAB["PROFILES"][profileName]["ELES"]["POINTS"] or {}
		MATAB["PROFILES"][profileName]["ELES"]["POINTS"][eleName] = MATAB["PROFILES"][profileName]["ELES"]["POINTS"][eleName] or {}
		MATAB["PROFILES"][profileName]["ELES"]["POINTS"][eleName][dbKey] = value
	end
end

function MoveAny:IImportSizesValue(profileName, n, t, key, dbKey)
	MoveAny:CheckDB("IImportSizesValue")
	if MATAB["PROFILES"]["DEFAULT"] == nil then
		MoveAny:MSG("[MAIImportValue] Missing Default Profile")
		return
	end

	local eleName = nil
	local value = nil
	local s1, _ = strfind(n, key, 1, true)
	if s1 then
		eleName = strsub(n, 1, s1 - 1)
		if MATAB["PROFILES"]["DEFAULT"]["ELES"]["POINTS"][eleName] ~= nil then value = t end
	end

	if eleName and value then
		if MATAB["PROFILES"][profileName] == nil then
			MoveAny:MSG("[MAIImportValue] Missing Default Profile")
			return
		end

		MATAB["PROFILES"][profileName]["ELES"] = MATAB["PROFILES"][profileName]["ELES"] or {}
		MATAB["PROFILES"][profileName]["ELES"]["SIZES"] = MATAB["PROFILES"][profileName]["ELES"]["SIZES"] or {}
		MATAB["PROFILES"][profileName]["ELES"]["SIZES"][eleName] = MATAB["PROFILES"][profileName]["ELES"]["SIZES"][eleName] or {}
		MATAB["PROFILES"][profileName]["ELES"]["SIZES"][eleName][dbKey] = value
	end
end

function MoveAny:IImportOptionValue(profileName, n, t, key, dbKey)
	MoveAny:CheckDB("IImportOptionValue")
	if MATAB["PROFILES"]["DEFAULT"] == nil then
		MoveAny:MSG("[MAIImportValue] Missing Default Profile")
		return
	end

	local eleName = nil
	local value = nil
	local s1, _ = strfind(n, key, 1, true)
	if s1 then
		eleName = strsub(n, 1, s1 - 1)
		if MATAB["PROFILES"]["DEFAULT"]["ELES"]["POINTS"][eleName] ~= nil then
			value = t
		elseif MATAB["PROFILES"]["DEFAULT"]["ELES"]["POINTS"]["MA" .. eleName] ~= nil then
			eleName = "MA" .. eleName
			value = t
		end
	end

	if eleName and value then
		if MATAB["PROFILES"][profileName] == nil then
			MoveAny:MSG("[MAIImportValue] Missing Default Profile")
			return
		end

		MATAB["PROFILES"][profileName]["ELES"] = MATAB["PROFILES"][profileName]["ELES"] or {}
		MATAB["PROFILES"][profileName]["ELES"]["OPTIONS"] = MATAB["PROFILES"][profileName]["ELES"]["OPTIONS"] or {}
		MATAB["PROFILES"][profileName]["ELES"]["OPTIONS"][eleName] = MATAB["PROFILES"][profileName]["ELES"]["OPTIONS"][eleName] or {}
		MATAB["PROFILES"][profileName]["ELES"]["OPTIONS"][eleName][dbKey] = value
		MoveAny.eleOptionGen = (MoveAny.eleOptionGen or 0) + 1
	end
end

function MoveAny:GetTab()
	MoveAny:CheckDB("GetTab")
	return MATAB["PROFILES"][MoveAny:GetCP()]
end

function MoveAny:GetCollapsed(key)
	if key == nil then return nil end
	MoveAny:CheckDB("GetCollapsed")
	local tab = MoveAny:GetTab()
	if tab == nil then return nil end
	if tab["COLLAPSED"] == nil then return nil end
	return tab["COLLAPSED"][key]
end

function MoveAny:SetCollapsed(key, val)
	if key == nil then return end
	MoveAny:CheckDB("SetCollapsed")
	local tab = MoveAny:GetTab()
	if tab == nil then return end
	tab["COLLAPSED"] = tab["COLLAPSED"] or {}
	if val then
		tab["COLLAPSED"][key] = true
	else
		tab["COLLAPSED"][key] = nil
	end
end

function MoveAny:MAGV(key, val)
	MoveAny:CheckDB("MAGV")
	if MATAB[key] ~= nil then return MATAB[key] end
	return val
end

function MoveAny:MASV(key, val)
	local oldVal = MATAB[key]
	MoveAny:CheckDB("MASV")
	MATAB[key] = val
	MoveAny:EnableSave("MASV", key, val, oldVal, true)
end

function MoveAny:FixTable(tab)
	for i, v in pairs(tab) do
		local typ = type(v)
		if typ == "string" then
			if type(tonumber(v)) == "number" then tab[i] = tonumber(v) end
		elseif typ == "table" then
			MoveAny:FixTable(v)
		elseif typ ~= "number" and typ ~= "boolean" then
			MoveAny:MSG("Missing typ", typ)
		end
	end
end

function MoveAny:SetEnabled(element, value)
	MoveAny:CheckDB("SetEnabled")
	if element == nil then
		MoveAny:MSG_Error("[SetEnabled] Missing Name")
		return false
	end

	if value == nil then
		MoveAny:MSG_Error("[SetEnabled] Missing Value")
		return false
	end

	MoveAny:GetTab()["ELES"]["OPTIONS"][element] = MoveAny:GetTab()["ELES"]["OPTIONS"][element] or {}
	local oldVal = MoveAny:GetTab()["ELES"]["OPTIONS"][element]["ENABLED"]
	MoveAny:GetTab()["ELES"]["OPTIONS"][element]["ENABLED"] = value
	MoveAny.eleOptionGen = (MoveAny.eleOptionGen or 0) + 1
	if element ~= "MALOCK" and element ~= "HIDEHIDDENFRAMES" and element ~= "SNAPTOELEMENTS" then MoveAny:EnableSave("SetEnabled", element, value, oldVal, false) end
	if element == "SAVEFRAMEPOSITION" then framePointCache = {} end
	if element == "SAVEFRAMESCALE" then frameScaleCache = {} end
end

function MoveAny:IsEnabled(element, value, settings)
	if element == nil then
		MoveAny:MSG_Error("[IsEnabled] Missing Name")
		return false
	end

	if not dbChecked then MoveAny:CheckDB("IsEnabled: " .. element) end
	local enabled, forced = MoveAny:IsInEditModeEnabled(element)
	if value and enabled and not forced and not settings then
		if MoveAny.AddEditModeConflict then
			MoveAny:AddEditModeConflict(element, MoveAny:Trans("LID_" .. element))
		else
			MoveAny:MSG(format(MoveAny:Trans("LID_HELPTEXT"), MoveAny:Trans(element)))
		end

		if MoveAny.RecordElementKey then MoveAny:RecordElementKey(element, false) end
		return false
	end

	local result = false
	if MoveAny:GetTab() then
		MoveAny:GetTab()["ELES"] = MoveAny:GetTab()["ELES"] or {}
		MoveAny:GetTab()["ELES"]["OPTIONS"] = MoveAny:GetTab()["ELES"]["OPTIONS"] or {}
		MoveAny:GetTab()["ELES"]["OPTIONS"][element] = MoveAny:GetTab()["ELES"]["OPTIONS"][element] or {}
		if MoveAny:GetTab()["ELES"]["OPTIONS"][element]["ENABLED"] == nil and value ~= nil then MoveAny:GetTab()["ELES"]["OPTIONS"][element]["ENABLED"] = value end
		result = MoveAny:GetTab()["ELES"]["OPTIONS"][element]["ENABLED"] or false
	end

	if MoveAny.RecordElementKey then MoveAny:RecordElementKey(element, result) end
	return result
end

function MoveAny:GetEleOptions(key, from)
	if key == nil then
		MoveAny:MSG("GetEleOptions(): key is nil: " .. tostring(from))
		return {}
	end

	MoveAny:CheckDB("GetEleOptions")
	MoveAny:GetTab()["ELES"]["OPTIONS"] = MoveAny:GetTab()["ELES"]["OPTIONS"] or {}
	MoveAny:GetTab()["ELES"]["OPTIONS"][key] = MoveAny:GetTab()["ELES"]["OPTIONS"][key] or {}
	return MoveAny:GetTab()["ELES"]["OPTIONS"][key]
end

function MoveAny:GetEleOption(element, key, value, from)
	if element == nil then
		MoveAny:MSG("GetEleOption(): element is nil: " .. tostring(from))
		return value
	end

	MoveAny:CheckDB("GetEleOption")
	MoveAny:GetTab()["ELES"]["OPTIONS"] = MoveAny:GetTab()["ELES"]["OPTIONS"] or {}
	MoveAny:GetTab()["ELES"]["OPTIONS"][element] = MoveAny:GetTab()["ELES"]["OPTIONS"][element] or {}
	if MoveAny:GetTab()["ELES"]["OPTIONS"][element][key] ~= nil then return MoveAny:GetTab()["ELES"]["OPTIONS"][element][key] end
	return value
end

local fastOptCache = {}
local fastOptGen = -1
local fastOptNil = {}
function MoveAny:GetEleOptionFast(element, key, value)
	if element == nil then return value end
	local gen = MoveAny.eleOptionGen or 0
	if gen ~= fastOptGen then
		fastOptGen = gen
		for _, sub in pairs(fastOptCache) do
			wipe(sub)
		end
	end

	local eleCache = fastOptCache[element]
	if eleCache == nil then
		eleCache = {}
		fastOptCache[element] = eleCache
	end

	local cached = eleCache[key]
	if cached == nil then
		cached = MoveAny:GetEleOption(element, key, nil, "GetEleOptionFast")
		if cached == nil then cached = fastOptNil end
		eleCache[key] = cached
	end

	if cached == fastOptNil then return value end

	return cached
end

function MoveAny:SetEleOption(element, key, value)
	fastOptGen = -1
	MoveAny.eleOptionGen = (MoveAny.eleOptionGen or 0) + 1
	if element == nil then
		MoveAny:MSG("SetEleOption(): element is nil")
		return value
	end

	MoveAny:CheckDB("SetEleOption")
	MoveAny:GetTab()["ELES"]["OPTIONS"] = MoveAny:GetTab()["ELES"]["OPTIONS"] or {}
	MoveAny:GetTab()["ELES"]["OPTIONS"][element] = MoveAny:GetTab()["ELES"]["OPTIONS"][element] or {}
	MoveAny:GetTab()["ELES"]["OPTIONS"][element][key] = value
	MoveAny:EnableSave("SetEleOption", key, true, false, true)
	if MoveAny.InvalidateAlphaOptionsCache then MoveAny:InvalidateAlphaOptionsCache(element) end
end

function MoveAny:GetElePoint(key)
	if key then
		local c = elePointCache[key]
		if c ~= nil then
			if c == CACHE_EMPTY then return nil, MoveAny:GetMainPanel(), nil, nil, nil end
			return c[1], MoveAny:GetMainPanel(), c[2], c[3], c[4]
		end

		MoveAny:CheckDB("GetElePoint")
		MoveAny:GetTab()["ELES"]["POINTS"][key] = MoveAny:GetTab()["ELES"]["POINTS"][key] or {}
		local an = MoveAny:GetTab()["ELES"]["POINTS"][key]["AN"]
		local re = MoveAny:GetTab()["ELES"]["POINTS"][key]["RE"]
		local px = MoveAny:GetTab()["ELES"]["POINTS"][key]["PX"]
		local py = MoveAny:GetTab()["ELES"]["POINTS"][key]["PY"]
		if an then
			elePointCache[key] = {an, re, px, py}
		else
			elePointCache[key] = CACHE_EMPTY
		end
		return an, MoveAny:GetMainPanel(), re, px, py
	else
		MoveAny:MSG_Error("[GetElePoint] KEY not found")
		return "CENTER", MoveAny:GetMainPanel(), "CENTER"
	end
end

function MoveAny:SetElePoint(key, p1, p2, p3, p4, p5)
	if key == "StaticPopup1" and p1 and p3 and p4 and p5 and StaticPopup1 then
		local offsets = {
			CENTER = {0, 0}, TOP = {0, 0.5}, BOTTOM = {0, -0.5},
			LEFT = {-0.5, 0}, RIGHT = {0.5, 0},
			TOPLEFT = {-0.5, 0.5}, TOPRIGHT = {0.5, 0.5},
			BOTTOMLEFT = {-0.5, -0.5}, BOTTOMRIGHT = {0.5, -0.5},
		}
		local old, relative = offsets[p1], offsets[p3]
		if old and relative then
			local root = MoveAny:GetMainPanel()
			local scale = StaticPopup1:GetEffectiveScale() / root:GetEffectiveScale()
			local y = relative[2] * root:GetHeight() + p5 * scale
			p1 = math.abs(y) < 0.001 and "CENTER" or y > 0 and "TOP" or "BOTTOM"
		end
	end
	elePointCache[key] = nil
	MoveAny:CheckDB("SetElePoint")
	MoveAny:GetTab()["ELES"]["POINTS"][key] = MoveAny:GetTab()["ELES"]["POINTS"][key] or {}
	MoveAny:GetTab()["ELES"]["POINTS"][key]["AN"] = p1
	MoveAny:GetTab()["ELES"]["POINTS"][key]["PA"] = nil
	MoveAny:GetTab()["ELES"]["POINTS"][key]["RE"] = p3
	MoveAny:GetTab()["ELES"]["POINTS"][key]["PX"] = p4
	MoveAny:GetTab()["ELES"]["POINTS"][key]["PY"] = p5
	local frame = _G[key]
	if frame and p1 and p3 then
		local cap = frame.FClearAllPoints or frame.ClearAllPointsBase or frame.ClearAllPoints
		cap(frame)
		local point = frame.FSetPointBase or frame.FSetPoint or frame.SetPointBase or frame.SetPoint
		point(frame, p1, MoveAny:GetMainPanel(), p3, p4, p5)
		local systemFrame = frame
		local systemInfo = frame.systemInfo
		if frame.GetRealEle then
			if MABuffBar then
				systemFrame = MABuffBar:GetRealEle()
			elseif BuffFrame then
				systemFrame = BuffFrame
			end

			systemInfo = systemFrame.systemInfo
		end

		if systemInfo and Enum and Enum.EditModeSystem and systemFrame.system == Enum.EditModeSystem.UnitFrame then systemInfo = nil end
		if systemInfo then
			if systemInfo.anchorInfo then
				systemInfo.anchorInfo.point = p1
				systemInfo.anchorInfo.relativeTo = "UIParent"
				systemInfo.anchorInfo.relativePoint = p3
				systemInfo.anchorInfo.offsetX = p4
				systemInfo.anchorInfo.offsetY = p5
				systemInfo.isInDefaultPosition = false
			end

			EditModeSystemMixin.UpdateSystem(systemFrame, systemInfo)
		end

		if frame then
			local dbp1, _, dbp3, dbp4, dbp5 = MoveAny:GetElePoint(key)
			if dbp1 and dbp3 and key == "StaticPopup1" then
				MoveAny:SetPoint(frame, dbp1, MoveAny:GetMainPanel(), dbp3, dbp4, dbp5)
			elseif dbp1 and dbp3 then
				cap(frame)
				point(frame, dbp1, MoveAny:GetMainPanel(), dbp3, dbp4, dbp5)
			end
		end

		if MoveAny.RefreshAuraGrid then MoveAny:RefreshAuraGrid(key, true) end
	end

	if key ~= "MALock" then MoveAny:EnableSave("SetElePoint", key, true, false, true) end
end

function MoveAny:ResetElement(name)
	elePointCache[name] = nil
	eleScaleCache[name] = nil
	eleLayerCache[name] = nil
	MoveAny.eleOptionGen = (MoveAny.eleOptionGen or 0) + 1
	MoveAny:CheckDB("ResetElement")
	if MoveAny:GetTab() and MoveAny:GetTab()["ELES"] then
		MoveAny:GetTab()["ELES"]["OPTIONS"] = MoveAny:GetTab()["ELES"]["OPTIONS"] or {}
		MoveAny:GetTab()["ELES"]["SIZES"] = MoveAny:GetTab()["ELES"]["SIZES"] or {}
		MoveAny:GetTab()["ELES"]["POINTS"] = MoveAny:GetTab()["ELES"]["POINTS"] or {}
		MoveAny:GetTab()["ELES"]["OPTIONS"][name] = {}
		MoveAny:GetTab()["ELES"]["SIZES"][name] = {}
		MoveAny:GetTab()["ELES"]["POINTS"][name] = {}
	end
end

function MoveAny:GetEleSize(key)
	MoveAny:CheckDB("GetEleSize")
	MoveAny:GetTab()["ELES"]["SIZES"][key] = MoveAny:GetTab()["ELES"]["SIZES"][key] or {}
	local sw = MoveAny:GetTab()["ELES"]["SIZES"][key]["SW"]
	local sh = MoveAny:GetTab()["ELES"]["SIZES"][key]["SH"]
	sw = MoveAny:MathR(sw)
	sh = MoveAny:MathR(sh)
	return sw, sh
end

function MoveAny:SetEleSize(key, sw, sh)
	MoveAny:CheckDB("SetEleSize")
	MoveAny:GetTab()["ELES"]["SIZES"][key] = MoveAny:GetTab()["ELES"]["SIZES"][key] or {}
	MoveAny:GetTab()["ELES"]["SIZES"][key]["SW"] = MoveAny:MathR(sw)
	MoveAny:GetTab()["ELES"]["SIZES"][key]["SH"] = MoveAny:MathR(sh)
end

function MoveAny:GetEleScale(key)
	local c = eleScaleCache[key]
	if c ~= nil then return c end
	MoveAny:CheckDB("GetEleScale")
	MoveAny:GetTab()["ELES"]["SIZES"][key] = MoveAny:GetTab()["ELES"]["SIZES"][key] or {}
	local scale = MoveAny:GetTab()["ELES"]["SIZES"][key]["SCALE"]
	if scale and type(scale) ~= "number" then
		scale = tonumber(scale)
		MoveAny:GetTab()["ELES"]["SIZES"][key]["SCALE"] = scale
	end

	local result
	if scale and tonumber(scale) > 0 then
		result = tonumber(scale)
	elseif scale then
		MoveAny:MSG("[GetEleScale] SCALE <= 0, key: " .. tostring(key))
		result = 1
	else
		result = 1
	end

	eleScaleCache[key] = result
	return result
end

function MoveAny:SetEleScale(key, scale)
	eleScaleCache[key] = nil
	MoveAny:CheckDB("SetEleScale")
	if scale == nil then
		MoveAny:MSG("[SetEleScale] NO SCALE, key: " .. tostring(key))
		return
	end

	if scale > 0 then
		MoveAny:GetTab()["ELES"]["SIZES"][key] = MoveAny:GetTab()["ELES"]["SIZES"][key] or {}
		MoveAny:GetTab()["ELES"]["SIZES"][key]["SCALE"] = scale
		local frame = _G[key]
		if frame then frame:SetScale(scale) end
	else
		MoveAny:MSG("[SetEleScale] SCALE <= 0, key: " .. tostring(key))
	end

	if key ~= "MALock" then MoveAny:EnableSave("SetEleScale", key, true, false, true) end
end

MoveAny.EleStratas = {"BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG"}
MoveAny.EleFrameLevelMax = 100
local validStrata = {}
for _, v in ipairs(MoveAny.EleStratas) do
	validStrata[v] = true
end

function MoveAny:GetEleLayer(key)
	local c = eleLayerCache[key]
	if c ~= nil then return c[1], c[2] end
	local strata = MoveAny:GetEleOption(key, "STRATA", "", "GetEleLayer")
	if type(strata) ~= "string" or not validStrata[strata] then strata = "" end
	local level = tonumber(MoveAny:GetEleOption(key, "FRAMELEVEL", 0, "GetEleLayer")) or 0
	level = math.floor(level)
	if level < 0 then level = 0 end
	if level > MoveAny.EleFrameLevelMax then level = MoveAny.EleFrameLevelMax end
	eleLayerCache[key] = {strata, level}
	return strata, level
end

function MoveAny:SetEleLayer(key, strata, level)
	eleLayerCache[key] = nil
	if strata ~= nil then MoveAny:SetEleOption(key, "STRATA", strata) end
	if level ~= nil then MoveAny:SetEleOption(key, "FRAMELEVEL", level) end
end

function MoveAny:GetFramePointKey(key)
	key = sharedFrameKeys[key] or key
	if key == "WorldMapFrame" and WorldMapFrame ~= nil and (WorldMapFrame.isMaximized or (WorldMapFrame.IsMaximized ~= nil and WorldMapFrame:IsMaximized())) then return "WorldMapFrameMaximized" end

	return key
end

function MoveAny:ApplyWorldMapPoint()
	if WorldMapFrame == nil or (InCombatLockdown() and WorldMapFrame:IsProtected()) then return end
	local p1, _, p3, p4, p5 = MoveAny:GetFramePoint("WorldMapFrame")
	if p1 and p3 then MoveAny:SetPoint(WorldMapFrame, p1, nil, p3, p4, p5) end
end

function MoveAny:GetFramePoint(key)
	key = MoveAny:GetFramePointKey(key)
	local c = framePointCache[key]
	if c ~= nil then
		if c == CACHE_EMPTY then return nil, nil, nil, nil, nil end
		return c[1], nil, c[2], c[3], c[4]
	end

	MoveAny:CheckDB("GetFramePoint")
	MoveAny:GetTab()["FRAMES"]["POINTS"][key] = MoveAny:GetTab()["FRAMES"]["POINTS"][key] or {}
	if MoveAny:IsEnabled("SAVEFRAMEPOSITION", true) then
		local pt = MoveAny:GetTab()["FRAMES"]["POINTS"][key]
		local an, re, px, py = pt["AN"], pt["RE"], pt["PX"], pt["PY"]
		framePointCache[key] = {an, re, px, py}
		return an, nil, re, px, py
	end

	framePointCache[key] = CACHE_EMPTY
	return nil, nil, nil, nil, nil
end

function MoveAny:SaveFramePointToDB(key, p1, p2, p3, p4, p5)
	key = MoveAny:GetFramePointKey(key)
	MoveAny:CheckDB("SaveFramePointToDB")
	MoveAny:GetTab()["FRAMES"]["POINTS"][key] = MoveAny:GetTab()["FRAMES"]["POINTS"][key] or {}
	if MoveAny:IsEnabled("SAVEFRAMEPOSITION", true) then
		MoveAny:GetTab()["FRAMES"]["POINTS"][key]["AN"] = p1
		MoveAny:GetTab()["FRAMES"]["POINTS"][key]["PA"] = nil
		MoveAny:GetTab()["FRAMES"]["POINTS"][key]["RE"] = p3
		MoveAny:GetTab()["FRAMES"]["POINTS"][key]["PX"] = p4
		MoveAny:GetTab()["FRAMES"]["POINTS"][key]["PY"] = p5
	end

	framePointCache[key] = nil
end

function MoveAny:GetFrameScale(key)
	key = sharedFrameKeys[key] or key
	local c = frameScaleCache[key]
	if c ~= nil then
		if c == CACHE_EMPTY then return nil end
		return c
	end

	MoveAny:CheckDB("GetFrameScale")
	MoveAny:GetTab()["FRAMES"]["SIZES"][key] = MoveAny:GetTab()["FRAMES"]["SIZES"][key] or {}
	if MoveAny:IsEnabled("SAVEFRAMESCALE", true) then
		local scale = MoveAny:GetTab()["FRAMES"]["SIZES"][key]["SCALE"]
		frameScaleCache[key] = scale ~= nil and scale or CACHE_EMPTY
		return scale
	end

	frameScaleCache[key] = CACHE_EMPTY
	return nil
end

function MoveAny:SetFrameScale(key, scale)
	key = sharedFrameKeys[key] or key
	MoveAny:CheckDB("SetFrameScale")
	MoveAny:GetTab()["FRAMES"]["SIZES"][key] = MoveAny:GetTab()["FRAMES"]["SIZES"][key] or {}
	if MoveAny:IsEnabled("SAVEFRAMESCALE", true) then MoveAny:GetTab()["FRAMES"]["SIZES"][key]["SCALE"] = scale end
	frameScaleCache[key] = nil
end

function MoveAny:GetMinimapTable()
	MoveAny:CheckDB("GetMinimapTable")
	MoveAny:GetTab()["MMICON"] = MoveAny:GetTab()["MMICON"] or {}
	return MoveAny:GetTab()["MMICON"]
end

function MoveAny:GetGridSize()
	return MoveAny:MAGV("GRIDSIZE", 10)
end

function MoveAny:GetSnapSize()
	return MoveAny:MAGV("SNAPSIZE", 10)
end

function MoveAny:GetSnapWindowSize()
	return MoveAny:MAGV("SNAPWINDOWSIZE", 1)
end

function MoveAny:InitDB()
	MoveAny:CheckDB("InitDB")
	if MATAB["PROFILES"]["DEFAULT"] == nil then MoveAny:AddProfile("DEFAULT") end
	if MATAB["PROFILES"][MoveAny:GetCP()] == nil then MoveAny:SetCP("DEFAULT") end
	MoveAny:FixTable(MATAB["PROFILES"])
	-- FIX, parent had big junk behind
	for x, profil in pairs(MATAB["PROFILES"]) do
		if profil then
			if profil["ELES"] and profil["ELES"]["POINTS"] then
				for i, v in pairs(profil["ELES"]["POINTS"]) do
					if v.PA then v.PA = nil end
				end
			end

			if profil["FRAMES"] and profil["FRAMES"]["POINTS"] then
				for i, v in pairs(profil["FRAMES"]["POINTS"]) do
					if v.PA then v.PA = nil end
				end
			end
		end
	end

	if MAITAB then
		MoveAny:HR()
		MoveAny:MSG("...MoveAndImprove detected, importing Profiles...")
		for name, tab in pairs(MAITAB["PROFILES"]) do
			local newName = name .. " by MAI"
			if MATAB["PROFILES"][newName] == nil then
				MoveAny:MSG("Importing Profile: " .. name)
				MoveAny:AddProfile(newName, nil, true)
				for n, t in pairs(tab) do
					MoveAny:IImportPointValue(newName, n, t, "point", "AN")
					MoveAny:IImportPointValue(newName, n, t, "relativePoint", "RE")
					MoveAny:IImportPointValue(newName, n, t, "ofsx", "PX")
					MoveAny:IImportPointValue(newName, n, t, "ofsy", "PY")
					MoveAny:IImportSizesValue(newName, n, t, "scale", "SCALE")
					MoveAny:IImportOptionValue(newName, n, t, "rows", "ROWS")
					MoveAny:IImportOptionValue(newName, n, t, "spacing", "SPACING")
				end
			else
				MoveAny:MSG("Already Imported Profile: " .. name)
			end
		end

		MoveAny:MSG("Done Importing Profiles.")
		MoveAny:HR()
	end

	dbChecked = true
end

local mf = CreateFrame("FRAME")
MoveAny:RegisterEvent(mf, "PLAYER_LOGIN")
MoveAny:RegisterEvent(mf, "ADDON_LOADED")
local loaded = false
local once = true
function MoveAny:Loaded(from)
	if once then once = false end
	return loaded
end

function MoveAny:AddonLoaded(event, ...)
	if event == "ADDON_LOADED" then
		if select(1, ...) == AddonName then
			loaded = true
			MoveAny:UnregisterEvent(mf, event)
		end
	elseif event == "PLAYER_LOGIN" then
		if MoveAny.PlayerLogin then MoveAny:PlayerLogin() end
		MoveAny.LoadMark("PlayerLogin")
		if MoveAny.LoadAddon then MoveAny:LoadAddon() end
		MoveAny.LoadMark("LoadAddon rest")
		MoveAny:UnregisterEvent(mf, event)
	end
end

MoveAny:OnEvent(mf, MoveAny.AddonLoaded, "AddonLoaded")
--[[ FIX ]]
function MoveAny:TrySaveEditMode()
	local layoutCount = 0
	if C_Widget.IsWidget(EditModeManagerFrame) and EditModeManagerFrame.numLayouts and EditModeManagerFrame.numLayouts[Enum.EditModeLayoutType.Account] and EditModeManagerFrame.numLayouts[Enum.EditModeLayoutType.Character] then
		layoutCount = layoutCount + EditModeManagerFrame.numLayouts[Enum.EditModeLayoutType.Account]
		layoutCount = layoutCount + EditModeManagerFrame.numLayouts[Enum.EditModeLayoutType.Character]
	end

	if layoutCount > 0 and C_Widget.IsWidget(EditModeManagerFrame) and EditModeManagerFrame.SaveChangesButton and EditModeManagerFrame.CloseButton then
		EditModeManagerFrame.SaveChangesButton:SetEnabled(true)
		EditModeManagerFrame.SaveChangesButton:Click()
		EditModeManagerFrame.CloseButton:Click()
	end
end
--MoveAny:TrySaveEditMode()
