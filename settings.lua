local _, MoveAny = ...
local hooksecurefunc = MoveAny.hooksecurefunc
local ma_set_parent = {}
local ma_set_parent_elpmb = {}
local ma_setalpha = {}
local ma_uab_setsize = {}
local ma_uab_setpoint = {}
local ma_helper_setpoint = {}
local ma_ktb_setpoint = {}
local ma_set_alpha = {}
local ma_setheight = {}
local ma_setup = setmetatable({}, {__mode = "k"})
local ma_setclamprectinsets = {}
local ma_link = {}
local ma_crfmsetpoint = {}
local ma_gtsetscale = {}
local ma_gtsetscale2 = {}
local ma_gtsetalpha = {}
local ma_glfsetpoint = {}
local ma_cbfsetpoint = {}
local ma_cebsetpoint = {}
local br = 8
local sw = 550
local psw = sw + 90
local sh = MoveAny:MClamp(640, 200, GetScreenHeight())
local cas = {}
local cbs = {}
local dds = {}
local gridChoices = {}
local scaleChoices = {}
local MAProfiles, MAAddProfile, MARenameProfile, MAImportProfile, MAExportProfile
local maHooked = {}
local function SafeKeepParent(sel, targetParent, guardTab, deferKey)
	if guardTab[sel] then return end
	if MoveAny:GetParent(sel) == MoveAny:GetHidden() then return end
	if MoveAny:GetParent(sel) == targetParent then return end
	if not MoveAny:CanModify(sel) then
		MoveAny:SafeExec(sel, function() SafeKeepParent(sel, targetParent, guardTab, deferKey) end, deferKey)
		return
	end

	guardTab[sel] = true
	pcall(sel.SetParent, sel, targetParent)
	guardTab[sel] = false
end
local EMMapForced = {}
local keybinds = {}
local keybindChoices = {}
local sptab = {}
local function ApplySetPointNow(window, p1, p2, p3, p4, p5)
	if p1 then
		local ClearAllPoints = window.FClearAllPoints or window.ClearAllPointsBase or window.ClearAllPoints
		local SetPoint = window.FSetPointBase or window.FSetPoint or window.SetPointBase or window.SetPoint
		sptab[window] = true
		ClearAllPoints(window)
		SetPoint(window, p1, p2 or "UIParent", p3, p4, p5)
		sptab[window] = false
	end
end

function MoveAny:SetPoint(window, p1, p2, p3, p4, p5)
	if window == nil then
		MoveAny:INFO("[SetPoint] WINDOW IS NIL")
		return
	end

	if window == StaticPopup1 and MoveAny:GetDragFromName("StaticPopup1") and MoveAny:IsEnabled("STATICPOPUP", false) then
		p2 = MoveAny:GetDragFromName("StaticPopup1")
		p3, p4, p5 = p1, 0, 0
	end

	sptab[window] = sptab[window] or false
	local canModify
	if MoveAny.CanModify then
		canModify = MoveAny:CanModify(window)
	else
		canModify = not (InCombatLockdown() and window.IsProtected and window:IsProtected())
	end

	if canModify then
		local ok = pcall(ApplySetPointNow, window, p1, p2, p3, p4, p5)
		if ok then return true end
		sptab[window] = false
	end

	MoveAny:SafeExec(window, function()
		ApplySetPointNow(window, p1, p2, p3, p4, p5)
	end, "MoveAny:SetPoint " .. (MoveAny:GetName(window) or tostring(window)))
	return true
end

local auraPoolState = {
	found = {},
	seen = {},
	pool = {},
	order = 0,
	setalpha = setmetatable({}, {__mode = "k"}),
}

local function AddAuraPoolButtons(pool)
	if pool == nil or pool.EnumerateActive == nil then return end
	local found = auraPoolState.found
	local seen = auraPoolState.seen
	local entryPool = auraPoolState.pool
	for btn in pool:EnumerateActive() do
		if btn and not seen[btn] and btn.IsShown and btn:IsShown() then
			seen[btn] = true
			auraPoolState.order = auraPoolState.order + 1
			local idx = auraPoolState.order
			local entry = entryPool[idx]
			if entry == nil then
				entry = {}
				entryPool[idx] = entry
			end

			entry.btn = btn
			entry.order = idx
			found[idx] = entry
		end
	end
end

local function SortAuraPoolButtons(a, b)
	local la, lb = a.btn.layoutIndex, b.btn.layoutIndex
	if type(la) == "number" and type(lb) == "number" and (not MoveAny.CanAccessValues or MoveAny:CanAccessValues(la, lb)) and la ~= lb then return la < lb end
	local ia, ib = a.btn.auraInstanceID, b.btn.auraInstanceID
	if type(ia) == "number" and type(ib) == "number" and (not MoveAny.CanAccessValues or MoveAny:CanAccessValues(ia, ib)) and ia ~= ib then return ia < ib end
	return a.order < b.order
end

local function CollectAuraPoolButtons(frame, isDebuff, outTab)
	if frame == nil or frame.auraPools == nil then return false end
	local found = auraPoolState.found
	wipe(found)
	wipe(auraPoolState.seen)
	auraPoolState.order = 0
	if frame.auraPools.GetPool then
		if isDebuff then
			AddAuraPoolButtons(frame.auraPools:GetPool("TargetDebuffFrameTemplate"))
		else
			AddAuraPoolButtons(frame.auraPools:GetPool("TargetBuffFrameTemplate"))
		end
	end

	if #found == 0 and type(frame.auraPools.pools) == "table" then
		for tpl, pool in pairs(frame.auraPools.pools) do
			if type(tpl) == "string" then
				local isDebuffPool = strfind(tpl, "Debuff", 1, true) ~= nil
				local isBuffPool = not isDebuffPool and strfind(tpl, "Buff", 1, true) ~= nil
				if (isDebuff and isDebuffPool) or (not isDebuff and isBuffPool) then AddAuraPoolButtons(pool) end
			end
		end
	end

	if #found == 0 then return false end
	table.sort(found, SortAuraPoolButtons)
	for i = 1, #found do
		outTab[i] = found[i].btn
	end

	return true
end

function MoveAny:CheckBuffType(id, child, tab, isDebuff)
	if child == nil then return 0 end
	if child.IsShown == nil or child:IsShown() == false then return 0 end
	local childName = MoveAny:GetName(child)
	local hasAuraIdentity = child.auraInstanceID ~= nil or child.Icon ~= nil or child.icon ~= nil or child.Stealable ~= nil or child.Border ~= nil
	if childName and (strfind(childName, "Buff", 1, true) ~= nil or strfind(childName, "Debuff", 1, true) ~= nil) then hasAuraIdentity = true end
	if not hasAuraIdentity then return 0 end
	local csw, csh = child:GetSize()
	if issecretvalue and (issecretvalue(csw) or issecretvalue(csh)) then
		if child.auraInstanceID == nil then return 0 end
	elseif type(csw) ~= "number" or type(csh) ~= "number" or csw < 12 or csw > 32 or csh < 12 or csh > 32 then
		return 0
	end

	local debuff = false
	if childName then
		if strfind(childName, "Debuff", 1, true) ~= nil then debuff = true end
	elseif child.Border ~= nil and child.Stealable == nil then
		debuff = true
	else
		MoveAny:ForeachRegions(child, function(region, x) if region and MoveAny:GetName(region) and (MoveAny:GetName(region) == "TargetFrameBorder" or MoveAny:GetName(region) == "FocusFrameBorder") then debuff = true end end)
	end

	if not isDebuff and not debuff or isDebuff and debuff then
		if tab[id] == nil then tab[id] = child end
		return 1
	end
	return 0
end

function MoveAny:CheckBuffs(frame, tab, isDebuff)
	if frame == nil then return tab end
	if CollectAuraPoolButtons(frame, isDebuff, tab) then return tab end

	local id = 1
	local container = frame.AuraContainer or frame
	MoveAny:ForeachChildren(container, function(child, i) id = id + MoveAny:CheckBuffType(id, child, tab, isDebuff) end)
	if id == 1 then
		local frameName = MoveAny:GetName(frame)
		if frameName then
			local suffix = isDebuff and "Debuff" or "Buff"
			for i = 1, 32 do
				local btn = _G[frameName .. suffix .. i]
				if btn and btn.IsShown and btn:IsShown() then
					tab[id] = btn
					id = id + 1
				end
			end
		end
	end

	return tab
end

function MoveAny:UpdateChildBuffs(bb, name)
	if bb ~= nil then
		if ma_setup[bb] == nil then
			ma_setup[bb] = true
			hooksecurefunc(bb, "SetAlpha", function()
				if auraPoolState.setalpha[bb] then return end
				auraPoolState.setalpha[bb] = true
				if MoveAny:GetEleOption(name, "Hide", false, "Hide4") then
					bb:SetAlpha(0)
					if not InCombatLockdown() then bb:EnableMouse(false) end
				end

				auraPoolState.setalpha[bb] = false
			end)
		end

		local prefix = "MABUFFDURATION"
		if string.find(name, "Debuff", 1, true) then prefix = "MADEBUFFDURATION" end
		MoveAny:StyleAuraDuration(bb, name, prefix)
		if MoveAny:GetEleOption(name, "Hide", false, "Hide5") then
			bb:SetAlpha(0)
			if MoveAny:CanModify(bb) then bb:EnableMouse(false) end
		elseif MoveAny:CanModify(bb) then
			local p1, p2, p3, p4, p5 = bb:GetPoint()
			if MoveAny:CanAccessValues(p1, p2, p3, p4, p5) and p1 and p3 then bb:SetPoint(p1, p2, p3, p4, p5) end
		end
	end
end

local targetBuffs = {}
function MoveAny:UpdateTargetFrameBuffs()
	wipe(targetBuffs)
	MoveAny:CheckBuffs(TargetFrame, targetBuffs, false)
	return targetBuffs
end

local targetDebuffs = {}
function MoveAny:UpdateTargetFrameDebuffs()
	wipe(targetDebuffs)
	MoveAny:CheckBuffs(TargetFrame, targetDebuffs, true)
	return targetDebuffs
end

local targetBuffsTOT = {}
function MoveAny:UpdateTargetFrameToTBuffs()
	wipe(targetBuffsTOT)
	MoveAny:CheckBuffs(TargetFrameToT, targetBuffsTOT, false)
	return targetBuffsTOT
end

local targetDebuffsTOT = {}
function MoveAny:UpdateTargetFrameToTDebuffs()
	wipe(targetDebuffsTOT)
	MoveAny:CheckBuffs(TargetFrameToT, targetDebuffsTOT, true)
	return targetDebuffsTOT
end

local focusBuffs = {}
function MoveAny:UpdateFocusFrameBuffs()
	wipe(focusBuffs)
	MoveAny:CheckBuffs(FocusFrame, focusBuffs, false)
	return focusBuffs
end

local focusDebuffs = {}
function MoveAny:UpdateFocusFrameDebuffs()
	wipe(focusDebuffs)
	MoveAny:CheckBuffs(FocusFrame, focusDebuffs, true)
	return focusDebuffs
end

local focusBuffsTOT = {}
function MoveAny:UpdateFocusFrameToTBuffs()
	wipe(focusBuffsTOT)
	MoveAny:CheckBuffs(FocusFrameToT, focusBuffsTOT, false)
	return focusBuffsTOT
end

local focusDebuffsTOT = {}
function MoveAny:UpdateFocusFrameToTDebuffs()
	wipe(focusDebuffsTOT)
	MoveAny:CheckBuffs(FocusFrameToT, focusDebuffsTOT, true)
	return focusDebuffsTOT
end

keybinds[1] = "SHIFT"
keybinds[2] = "CTRL"
keybinds[3] = "ALT"
for i, v in ipairs(keybinds) do
	keybindChoices[i] = "LID_" .. v
end

for _, v in ipairs({1, 2, 3, 4, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 75, 100}) do
	gridChoices[v] = tostring(v)
end

for _, v in ipairs({0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0, 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.7, 1.8, 1.9, 2.0, 2.5, 3.0, 3.5, 4.0}) do
	scaleChoices[v] = format("%.1f", v)
end

function MoveAny:AddToEMMapForced(key)
	EMMapForced[key] = true
	EMMapForced[strupper(key)] = true
end

MoveAny:AddToEMMapForced("Minimap")
MoveAny:AddToEMMapForced("MinimapCluster")
MoveAny:AddToEMMapForced("PlayerFrame")
MoveAny:AddToEMMapForced("ObjectiveTrackerFrame")
MoveAny:AddToEMMapForced("QuestTracker")
MoveAny:AddToEMMapForced("ChatFrame1")
MoveAny:AddToEMMapForced("Chat")
MoveAny:AddToEMMapForced("GameTooltip")
MoveAny:AddToEMMapForced("Castingbar")
MoveAny:AddToEMMapForced("MainMenuBar")
MoveAny:AddToEMMapForced("MultiBarBottomLeft")
MoveAny:AddToEMMapForced("MultiBarBottomRight")
MoveAny:AddToEMMapForced("MultiBarRight")
MoveAny:AddToEMMapForced("MultiBarLeft")
MoveAny:AddToEMMapForced("MultiBar5")
MoveAny:AddToEMMapForced("MultiBar6")
MoveAny:AddToEMMapForced("MultiBar7")
MoveAny:AddToEMMapForced("MainStatusTrackingBarContainer")
for i = 1, 8 do
	MoveAny:AddToEMMapForced("ACTIONBAR" .. i)
end

local EMMap = {}
function MoveAny:AddToEMMap(key, value)
	EMMap[key] = value
	EMMap[strupper(key)] = value
end

MoveAny:AddToEMMap("MAPetBar", "ShowPetActionBar")
MoveAny:AddToEMMap("PetBar", "ShowPetActionBar")
MoveAny:AddToEMMap("PetActionBar", "ShowPetActionBar")
MoveAny:AddToEMMap("EncounterBar", "ShowEncounterBar")
MoveAny:AddToEMMap("StanceBar", "ShowStanceBar")
MoveAny:AddToEMMap("MAStanceBar", "ShowStanceBar")
MoveAny:AddToEMMap("StanceBarAnchor", "ShowStanceBar")
MoveAny:AddToEMMap("MAGameTooltip", "ShowHudTooltip")
MoveAny:AddToEMMap("TalkingHeadFrame", "ShowTalkingHeadFrame")
MoveAny:AddToEMMap("TalkingHead", "ShowTalkingHeadFrame")
MoveAny:AddToEMMap("Buffs", "ShowBuffsAndDebuffs")
MoveAny:AddToEMMap("BuffFrame", "ShowBuffsAndDebuffs")
MoveAny:AddToEMMap("MABuffBar", "ShowBuffsAndDebuffs")
MoveAny:AddToEMMap("Debuffs", "ShowBuffsAndDebuffs")
MoveAny:AddToEMMap("DebuffFrame", "ShowBuffsAndDebuffs")
MoveAny:AddToEMMap("MADebuffBar", "ShowBuffsAndDebuffs")
MoveAny:AddToEMMap("TargetFrame", "ShowTargetAndFocus")
MoveAny:AddToEMMap("FocusFrame", "ShowTargetAndFocus")
MoveAny:AddToEMMap("ExtraAbilityFrame", "ShowExtraAbilities")
MoveAny:AddToEMMap("ExtraAbilityContainer", "ShowExtraAbilities")
MoveAny:AddToEMMap("PossessActionBar", "ShowPossessActionBar")
MoveAny:AddToEMMap("PossessBarFrame", "ShowPossessActionBar")
MoveAny:AddToEMMap("PossessBar", "ShowPossessActionBar")
MoveAny:AddToEMMap("MainMenuBarVehicleLeaveButton", "ShowVehicleLeaveButton")
MoveAny:AddToEMMap("LeaveVehicle", "ShowVehicleLeaveButton")
MoveAny:AddToEMMap("PlayerCastingBarFrame", "ShowCastBar")
MoveAny:AddToEMMap("PetFrame", "ShowPetFrame")
MoveAny:AddToEMMap("MAPetFrame", "ShowPetFrame")
MoveAny:AddToEMMap("BossTargetFrameContainer", "ShowBossFrames")
MoveAny:AddToEMMap("SecondaryStatusTrackingBarContainer", "ShowStatusTrackingBar2")
MoveAny:AddToEMMap("VehicleSeatIndicator", "ShowVehicleSeatIndicator")
MoveAny:AddToEMMap("MAVehicleSeatIndicator", "ShowVehicleSeatIndicator")
MoveAny:AddToEMMap("PartyFrame", "ShowPartyFrames")
MoveAny:AddToEMMap("CompactRaidFrameContainer", "ShowRaidFrames")
MoveAny:AddToEMMap("CompactArenaFrame", "ShowArenaFrames")
local emCache = {
	values = {},
	dirty = true,
	hooked = false,
	blizEnabled = nil,
}

function MoveAny:InvalidateEditModeCache()
	emCache.dirty = true
end

local function EnsureEditModeCacheHooks()
	if emCache.hooked then return end
	emCache.hooked = true
	local f = CreateFrame("Frame")
	MoveAny:RegisterEvent(f, "EDIT_MODE_LAYOUTS_UPDATED")
	MoveAny:RegisterEvent(f, "PLAYER_LOGIN")
	f:SetScript("OnEvent", function(sel, event)
		emCache.dirty = true
		if event == "PLAYER_LOGIN" then
			MoveAny:UnregisterEvent(sel, "PLAYER_LOGIN")
			if EditModeManagerFrame then
				if EditModeManagerFrame.ExitEditMode then hooksecurefunc(EditModeManagerFrame, "ExitEditMode", MoveAny.InvalidateEditModeCache) end
				if EditModeManagerFrame.OnAccountSettingChanged then hooksecurefunc(EditModeManagerFrame, "OnAccountSettingChanged", MoveAny.InvalidateEditModeCache) end
				if EditModeManagerFrame.AccountSettings and EditModeManagerFrame.AccountSettings.SetAccountSetting then
					hooksecurefunc(EditModeManagerFrame.AccountSettings, "SetAccountSetting", MoveAny.InvalidateEditModeCache)
				end
			end
		end
	end)
end

function MoveAny:IsBlizEditModeEnabled()
	if emCache.blizEnabled ~= nil then return emCache.blizEnabled end
	local build = MoveAny:GetWoWBuild()
	if build == "RETAIL" or build == "CLASSIC" or build == "TBC" or build == "MISTS" then
		emCache.blizEnabled = true
		return true
	end

	if C_Widget.IsWidget(EditModeManagerFrame) and EditModeManagerFrame.numLayouts then
		emCache.blizEnabled = true
		return true
	end

	return false
end

function MoveAny:IsValidFrame(frame)
	if frame and C_Widget.IsWidget(frame) then return true end
	return false
end

local onceDebug = false
function MoveAny:IsInEditModeEnabled(val)
	local editModeEnum = nil
	if not MoveAny:IsBlizEditModeEnabled() then return false, false end
	if EMMapForced[val] then return true, true end
	if Enum and Enum.EditModeAccountSetting then
		if EMMap[val] then
			editModeEnum = Enum.EditModeAccountSetting[EMMap[val]]
		else
			editModeEnum = Enum.EditModeAccountSetting[val]
		end

		if EMMap[val] and editModeEnum == nil then MoveAny:ERR("MISSING ENUM FOR val: " .. tostring(val)) end
	end

	if editModeEnum and C_EditMode and C_EditMode.GetAccountSettings then
		EnsureEditModeCacheHooks()
		if emCache.dirty then
			emCache.dirty = false
			wipe(emCache.values)
			local list = C_EditMode.GetAccountSettings()
			if type(list) == "table" then
				for i = 1, #list do
					local setting = list[i]
					if setting and setting.setting ~= nil then emCache.values[setting.setting] = setting.value == 1 end
				end
			end
		end

		return emCache.values[editModeEnum] == true, false
	end

	if false and onceDebug then
		onceDebug = false
		for i, v in pairs(Enum.EditModeAccountSetting) do
			if string.find(strlower(i), "arena") then MoveAny:ERR("ENUM i: " .. tostring(i) .. " v: " .. tostring(v)) end
		end
	end
	return false, false
end

function MoveAny:GetEditModeSettingLabel(val)
	local key = EMMap[val] or val
	if type(key) ~= "string" or string.sub(key, 1, 4) ~= "Show" then return nil end
	local accountSettings = EditModeManagerFrame and EditModeManagerFrame.AccountSettings
	local cb = accountSettings and accountSettings.settingsCheckButtons and accountSettings.settingsCheckButtons[string.sub(key, 5)]
	if cb and cb.Label and cb.Label.GetText then return cb.Label:GetText() end
	return nil
end

local lastSelected = nil
function MoveAny:GetLastSelected()
	return lastSelected
end

local function AddCategory(key, layer, hud, navIcon, navSection)
	if layer == nil then layer = 1 end
	cas[key] = MALock:AddCategory({
		["label"] = "LID_" .. key,
		["desc"] = hud and "LID_MOVEANYINFO" or nil,
		["level"] = layer,
		["key"] = key,
		["search"] = key,
		["navIcon"] = navIcon,
		["navSection"] = navSection,
	})

	cas[key].maHud = hud
	return cas[key]
end

local function GetRaidFramesHint(key)
	if key ~= "COMPACTRAIDFRAMECONTAINER" and key ~= "COMPACTRAIDFRAMEMANAGER" then return nil end
	if CompactRaidFrameContainer == nil or CompactRaidFrameContainer.system == nil then return nil end
	return format(MoveAny:Trans("LID_RAIDFRAMESEDITMODEHINT"), HUD_EDIT_MODE_RAID_FRAMES_LABEL or MoveAny:Trans("LID_COMPACTRAIDFRAMECONTAINER"), HUD_EDIT_MODE_RESET_POSITION or "Reset To Default Position")
end

local function AddCheckBox(key, val, func, id, editModeEnum, showReload, requiresFor, requiredFor, added)
	local lkey = key
	if id then key = key .. id end
	local oldVal = MoveAny:IsEnabled(key, val, true) or false
	local bRequiresFor = nil
	if requiresFor ~= nil then bRequiresFor = MoveAny:IsEnabled(requiresFor) end
	local bRequiredFor = nil
	if requiredFor ~= nil then bRequiredFor = MoveAny:IsEnabled(requiredFor) end
	local bShowReload = showReload
	if bShowReload == nil then bShowReload = true end
	if oldVal == nil then
		MoveAny:ERR("Missing Value For: " .. tostring(key))
		oldVal = true
	end

	local cb = MALock:AddCheckbox({
		["value"] = oldVal,
		["search"] = key,
		["added"] = added,
		["textFunc"] = function(sel)
			local checked = false
			if sel then checked = sel:GetChecked() or false end
			local lstr = MoveAny:Trans("LID_" .. lkey)
			if id then lstr = format(lstr, id) end
			if string.find(lkey, "FRAMESKEY", 1, true) then
				local keybind = keybinds[MoveAny:MAGV("KEYBINDWINDOW", 1)]
				lstr = format(MoveAny:Trans("LID_" .. lkey), MoveAny:Trans("LID_" .. keybind))
			end

			local isSelected = false
			local ele = MoveAny:GetSelectEleName("LID_" .. key)
			if ele then
				local df = MoveAny:GetDragFromName(ele)
				if df and MoveAny:GetCurrentEle() == df then
					isSelected = true
					MoveAny:ResetSelectedText()
					lastSelected = sel
				end
			end

			local enabled1, forced1 = MoveAny:IsInEditModeEnabled(key)
			local enabled2, forced2 = MoveAny:IsInEditModeEnabled(editModeEnum)
			if enabled1 or enabled2 then
				if forced1 or forced2 then
					lstr = lstr .. " |cFFFF0000" .. MoveAny:Trans("LID_CANBREAKBECAUSEOFEDITMODE")
				else
					lstr = lstr .. " |cFFFFFF00" .. MoveAny:Trans("LID_ISENABLEDINEDITMODE")
				end
			end

			if isSelected then
				lstr = "|cFFFFFF00" .. lstr
			else
				lstr = "|cFFFFFFFF" .. lstr
			end

			if bRequiresFor == false then lstr = lstr .. " (" .. format(MoveAny:Trans("LID_REQUIRESFOR"), MoveAny:Trans("LID_" .. requiresFor)) .. ")" end
			if bRequiredFor == true then lstr = lstr .. " (" .. format(MoveAny:Trans("LID_REQUIREDFOR"), MoveAny:Trans("LID_" .. requiredFor)) .. ")" end
			if bShowReload and checked ~= oldVal then return format("[%s] %s", MoveAny:Trans("LID_NEEDSARELOAD"), lstr) end
			return lstr
		end,
		["func"] = function(value, sel)
			MoveAny:SetEnabled(key, value)
			if value and not oldVal and MoveAny.LoadElementLive and MoveAny:LoadElementLive(key) then
				oldVal = true
				MoveAny:ClearReloadFor(key)
			elseif not value and oldVal and MoveAny.UnloadElementLive and MoveAny:UnloadElementLive(key) then
				oldVal = false
				MoveAny:ClearReloadFor(key)
			end
			if func then func(sel, value) end
			if MoveAny.RefreshDependentCheckboxes then MoveAny:RefreshDependentCheckboxes() end
		end,
		["onClick"] = function(btn, sel)
			local ele = MoveAny:GetSelectEleName("LID_" .. key)
			if ele == nil then return end
			local f = _G[ele]
			local df = MoveAny:GetDragFromName(ele)
			if df == nil then return end
			if btn == "LeftButton" then
				MoveAny:SelectEle(df)
				sel:UpdateLabel()
			elseif btn == "RightButton" then
				if f then MoveAny:ToggleElementOptions(ele, f, df) end
			end
		end,
	})

	if cb.row then
		cb.row:SetScript("OnEnter", function(sel)
			local hasEle = MoveAny:GetSelectEleName("LID_" .. key) ~= nil
			local hint = GetRaidFramesHint(lkey)
			if not hasEle and hint == nil then return end
			GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
			if cb.Label then GameTooltip:AddLine(cb.Label:GetText() or "") end
			if hint then GameTooltip:AddLine(hint, 1, 1, 1, true) end
			if hasEle then
				GameTooltip:AddLine(MoveAny:Trans("LID_LEFTCLICKTOSELECT"), 1, 0.82, 0)
				GameTooltip:AddLine(MoveAny:Trans("LID_RIGHTCLICKFOROPTIONS"), 1, 0.82, 0)
			end

			GameTooltip:Show()
		end)

		cb.row:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end

	cbs[key] = cb
	if requiresFor ~= nil or requiredFor ~= nil then
		function cb:Think()
			local changed = false
			if requiresFor ~= nil then
				local nextReq = MoveAny:IsEnabled(requiresFor)
				if nextReq ~= bRequiresFor or cb.rf1 ~= nextReq then
					bRequiresFor = nextReq
					cb.rf1 = nextReq
					changed = true
				end
			end

			if requiredFor ~= nil then
				local nextReq = MoveAny:IsEnabled(requiredFor)
				if nextReq ~= bRequiredFor or cb.rf2 ~= nextReq then
					bRequiredFor = nextReq
					cb.rf2 = nextReq
					changed = true
				end
			end

			if changed then cb:UpdateLabel() end
		end

		MoveAny.dependentCbs = MoveAny.dependentCbs or {}
		tinsert(MoveAny.dependentCbs, cb)
		if MoveAny.RefreshDependentCheckboxes == nil then
			function MoveAny:RefreshDependentCheckboxes()
				local list = MoveAny.dependentCbs
				if list == nil then return end
				for idx = 1, #list do
					if list[idx].Think then list[idx]:Think() end
				end
			end
		end

		if MALock and not MALock.maDependentHooked then
			MALock.maDependentHooked = true
			MALock:HookScript("OnShow", function() MoveAny:RefreshDependentCheckboxes() end)
		end

		cb:Think()
	end
	return cb
end

local function AddDropdown(key, val, func, tab)
	local cur = MoveAny:MAGV(key, val)
	dds[key] = MALock:AddDropdown({
		["label"] = "LID_" .. key,
		["search"] = key,
		["value"] = cur,
		["choices"] = MoveAny.UI:ChoicesFromMap(tab, cur),
		["func"] = function(value)
			MoveAny:SV(MATAB, key, value)
			if func then func(value) end
		end,
	})
	return dds[key]
end

local needReload = false
local est = {}
function MoveAny:ClearReloadFor(key)
	if est[key] == nil then return end
	est[key] = nil
	MoveAny:EnableSave("ClearReloadFor", key, nil, nil, false)
end

function MoveAny:EnableSave(from, key, val, oldVal, ignoreReload)
	ignoreReload = ignoreReload or false
	if MALock == nil then return end
	if not MALock:IsVisible() then return end
	if not ignoreReload then
		if est[key] == nil then
			est[key] = oldVal
		elseif est[key] == val then
			est[key] = nil
		end

		local c = 0
		for i, v in pairs(est) do
			if v ~= nil then c = c + 1 end
		end

		if c ~= 0 then
			needReload = true
			if MALock.CloseButton then MALock.CloseButton:Disable() end
		else
			needReload = false
			if MALock.CloseButton then MALock.CloseButton:Enable() end
		end
	end

	MoveAny:UpdateSaveButton()
end

function MoveAny:IsReloadNeeded()
	return needReload
end

function MoveAny:UpdateSaveButton()
	if MALock == nil or MALock.save == nil then return end
	local text = MoveAny:Trans("LID_SAVEANDCLOSE")
	if needReload then text = "|TInterface\\Buttons\\UI-RefreshButton:14:14:0:0|t " .. text end
	MALock.save:Enable()
	MALock.save:SetText(text)
	MALock.save:SetWidth(math.max(120, MALock.save:GetTextWidth() + 24))
	MoveAny:SetReloadAction(MALock.save, needReload)
end

function MoveAny:IsFrameKeyDown()
	local keybind = MoveAny:MAGV("KEYBINDWINDOWKEY", "SHIFT")
	if keybind == "SHIFT" then
		return IsShiftKeyDown()
	elseif keybind == "CTRL" then
		return IsControlKeyDown()
	elseif keybind == "ALT" then
		return IsAltKeyDown()
	end
	return false
end

local find = false
function MoveAny:SetFinder(val)
	find = val
end

function MoveAny:GetFinder()
	return find
end

local function IsForbiddenFinderFrame(frame)
	if type(frame) ~= "table" then return true end
	if type(frame.IsForbidden) == "function" then
		local ok, forbidden = pcall(frame.IsForbidden, frame)
		if not ok or forbidden then return true end
	end
	return false
end

local function GetSafeFinderName(frame)
	local name = MoveAny:GetName(frame)
	if name == nil or not MoveAny:CanAccessValues(name) or type(name) ~= "string" then return nil end
	return name
end

local function IsFinderHoverFrame(frame)
	local name = GetSafeFinderName(frame)
	return name ~= nil and string.sub(name, 1, 13) == "Moveany_hover"
end

local function IsFiniteFinderNumber(val)
	if val == nil or not MoveAny:CanAccessValues(val) or type(val) ~= "number" then return false end
	return val == val and val ~= math.huge and val ~= -math.huge
end

local function GetSafeFinderSize(frame)
	if type(frame.GetWidth) == "function" and type(frame.GetHeight) == "function" then
		local okW, w = pcall(frame.GetWidth, frame)
		local okH, h = pcall(frame.GetHeight, frame)
		if okW and okH and IsFiniteFinderNumber(w) and IsFiniteFinderNumber(h) and w >= 0 and h >= 0 then return w, h end
	end
	if type(frame.GetSize) == "function" then
		local ok, w, h = pcall(frame.GetSize, frame)
		if ok and IsFiniteFinderNumber(w) and IsFiniteFinderNumber(h) and w >= 0 and h >= 0 then return w, h end
	end
	return nil, nil
end

local function ApplyFinderHover(hover, hoverFrame)
	if not hover or IsForbiddenFinderFrame(hoverFrame) then return false end
	local w, h = GetSafeFinderSize(hoverFrame)
	if not w or not h then return false end
	if type(hoverFrame.GetPoint) ~= "function" then return false end
	local okPoint, p1, p2, p3, p4, p5 = pcall(hoverFrame.GetPoint, hoverFrame)
	if not okPoint or p1 == nil or not MoveAny:CanAccessValues(p1, p2, p3, p4, p5) or type(p1) ~= "string" then return false end
	if p2 ~= nil then
		if type(p2) == "table" then
			if IsForbiddenFinderFrame(p2) then return false end
		elseif type(p2) ~= "string" then
			return false
		end
	end
	if p3 ~= nil and type(p3) ~= "string" then return false end
	if p4 ~= nil and not IsFiniteFinderNumber(p4) then return false end
	if p5 ~= nil and not IsFiniteFinderNumber(p5) then return false end
	local scale = 1
	if type(hoverFrame.GetScale) == "function" then
		local okScale, s = pcall(hoverFrame.GetScale, hoverFrame)
		if okScale and IsFiniteFinderNumber(s) and s > 0 then scale = s end
	end
	hover:SetSize(w, h)
	hover:ClearAllPoints()
	local okSetPoint = pcall(hover.SetPoint, hover, p1, p2, p3, p4, p5)
	if not okSetPoint then return false end
	hover:SetScale(scale)
	hover.t:SetText(GetSafeFinderName(hoverFrame))
	hover:Show()
	return true
end

function MoveAny:GetAllParents(hoverFrame)
	local parents = {}
	local currentFrame = hoverFrame
	if currentFrame and not IsForbiddenFinderFrame(currentFrame) and not IsFinderHoverFrame(currentFrame) then
		table.insert(parents, currentFrame)
		local mainPanel = MoveAny:GetMainPanel()
		local depth = 0
		while currentFrame and depth < 50 do
			local parent = MoveAny:GetParent(currentFrame)
			if not parent or parent == currentFrame or IsForbiddenFinderFrame(parent) or parent == UIParent or parent == mainPanel or IsFinderHoverFrame(parent) then break end
			depth = depth + 1
			currentFrame = parent
			table.insert(parents, currentFrame)
		end
	end
	return parents
end

local minimapTooltip = {}
local function UpdateMinimapTooltip()
	minimapTooltip[1] = {format("|T%s:16:16:0:0|t Move|rAny|r", MoveAny:GetAddonIcon()),"v" .. tostring(MoveAny:GetVersion())}
	minimapTooltip[2] = {MoveAny:Trans("LID_LEFTCLICK"), MoveAny:Trans("LID_OPENSETTINGS")}
	minimapTooltip[3] = {MoveAny:Trans("LID_RIGHTCLICK"), MoveAny:Trans("LID_OPENSETTINGS")}
	minimapTooltip[4] = {MoveAny:Trans("LID_SHIFTRIGHTCLICK"), MoveAny:Trans("LID_HIDEMINIMAPBUTTON")}
	return minimapTooltip
end

local function SetButtonText(btn, key, minWidth)
	if btn == nil then return end
	btn:SetText(MoveAny:Trans(key))
	if minWidth then btn:SetWidth(math.max(minWidth, btn:GetTextWidth() + 24)) end
end

function MoveAny:RefreshLanguage()
	if MALock then
		if MALock.RefreshLanguage then
			MALock:RefreshLanguage()
		else
			for key, header in pairs(cas) do
				local label = MoveAny:Trans("LID_" .. key)
				header.Label:SetText(label)
				if header.Desc and header.maHud then header.Desc:SetText(MoveAny:Trans("LID_MOVEANYINFO")) end
				MoveAny.UI:SetLabel(header.element, label)
			end

			for _, cb in pairs(cbs) do
				cb:UpdateLabel()
			end

			for key, dd in pairs(dds) do
				local label = MoveAny:Trans("LID_" .. key)
				dd.Label:SetText(label)
				MoveAny.UI:SetLabel(dd.uiElement, label)
				if dd.value ~= nil then dd:SetValue(dd.value) end
			end

			if MALock.Search and MALock.Search.Hint then MALock.Search.Hint:SetText(MoveAny:Trans("LID_SEARCH")) end
			if MALock.Language then MALock.Language:UpdateLanguage() end
		end

		SetButtonText(MALock.Profiles, "LID_PROFILES")
		MoveAny:UpdateSaveButton()
		SetButtonText(MALock.reload, "LID_RELOADANDREOPEN", 120)
		if MALock.FinderHint then MALock.FinderHint:SetText(MoveAny:Trans("LID_PRESSESCTOLEAVE")) end
		if MALock.Search then
			MALock:Filter(MALock.Search:GetText())
		elseif MALock.RefreshNav then
			MALock:RefreshNav()
		end
	end

	if MoveAny.WhatsNew then MoveAny.WhatsNew:RefreshLanguage() end
	for _, win in pairs({MAProfiles, MAAddProfile, MARenameProfile, MAImportProfile, MAExportProfile}) do
		win:Hide()
	end

	MAProfiles = nil
	MAAddProfile = nil
	MARenameProfile = nil
	MAImportProfile = nil
	MAExportProfile = nil
	UpdateMinimapTooltip()
	if MoveAny.RefreshEleOptionsLanguage then MoveAny:RefreshEleOptionsLanguage() end
end

local function ShowWhatsNewSafe()
	if InCombatLockdown() then
		MoveAny:After(3, ShowWhatsNewSafe, "WhatsNewCombat")
		return
	end

	if MoveAny.WhatsNew then MoveAny.WhatsNew:ShowIfNew() end
end

function MoveAny:InitMALock()
	sh = MoveAny:MClamp(656, 200, GetScreenHeight())
	local function CloseMALock()
		MoveAny:ToggleMALock()
	end

	MoveAny:InitAddonDesign({
		["getDB"] = function() return MATAB end,
		["key"] = "DESIGN",
		["default"] = "modern",
	})

	MoveAny:CreateUIWindow({
		["name"] = "MALock",
		["parent"] = MoveAny:GetMainPanel(),
		["pTab"] = {"CENTER", MoveAny:GetMainPanel(), "CENTER", 0, 0},
		["width"] = 740,
		["height"] = sh,
		["minWidth"] = 600,
		["minHeight"] = 300,
		["maxWidth"] = 950,
		["maxHeight"] = GetScreenHeight(),
		["title"] = format("|T%s:16:16:0:0|t Move|rAny|r v%s", MoveAny:GetAddonIcon(), MoveAny:GetVersion()),
		["navigation"] = "pages",
		["navWidth"] = 192,
		["design"] = MoveAny:GetDesign(),
		["footerVersion"] = true,
		["languageButton"] = true,
		["onMove"] = function(p1, p3, p4, p5) MoveAny:SetElePoint("MALock", p1, nil, p3, MoveAny:Snap(p4), MoveAny:Snap(p5)) end,
		["getCollapsed"] = function(key) return MoveAny:GetCollapsed(key) end,
		["setCollapsed"] = function(key, collapsed) MoveAny:SetCollapsed(key, collapsed) end,
		["onClose"] = CloseMALock,
		["sideTabs"] = true,
	})

	MATAB["WHATSNEW"] = MATAB["WHATSNEW"] or {}
	MoveAny.WhatsNew = MoveAny:CreateUIWhatsNew({
		["name"] = "MoveAnyWhatsNew",
		["title"] = format("|T%s:16:16:0:0|t Move|rAny|r v%s", MoveAny:GetAddonIcon(), MoveAny:GetVersion()),
		["db"] = MATAB["WHATSNEW"],
		["since"] = "2026-12-28",
		["getSettings"] = function() return MALock end,
	})

	if MoveAny.RegisterBlizzOptions then
		MoveAny:RegisterBlizzOptions(
			function()
				if not MoveAny:IsEnabled("MALOCK", false) then
					MoveAny:ToggleMALock()
				elseif MALock then
					MALock:Raise()
				end
			end
		)
	end

	MoveAny.LoadMark("MALock 1 window")
	MALock:SetFrameStrata("FULLSCREEN")
	MALock:SetFrameLevel(999)
	if MALock.CloseButton then MALock.CloseButton:SetFrameLevel(MALock:GetFrameLevel() + 510) end
	MoveAny:After(0, function() if MALock:GetHeight() > GetScreenHeight() then MALock:SetHeight(GetScreenHeight()) end end, "InitMALock")
	MALock:AddHeader({
		["height"] = 32
	})

	function MoveAny:UpdateFrameKeybindText()
		cbs["FRAMESKEYDRAG"]:UpdateLabel()
		cbs["FRAMESKEYSCALE"]:UpdateLabel()
		cbs["FRAMESKEYRESET"]:UpdateLabel()
	end

	function MoveAny:UpdateFrameKeybind()
		local keybind = keybinds[MoveAny:MAGV("KEYBINDWINDOW", 1)]
		MoveAny:MASV("KEYBINDWINDOWKEY", keybind)
		MoveAny:UpdateFrameKeybindText()
	end

	local function BuildElementList()
		local _, class = UnitClass("player")
		MALock:SuspendLayout()
		AddCategory("FRAMES", 1, nil, "Interface\\Icons\\INV_Misc_Map_01", "LID_NAV_FRAMES")
		AddCheckBox("MOVEFRAMES", true)
		AddCheckBox("CLAMPWINDOWTOSCREEN", true)
		AddCheckBox("MOVESMALLBAGS", false)
		AddCheckBox("MOVELOOTFRAME", false)
		AddCheckBox("SCALELOOTFRAME", false)
		AddDropdown("KEYBINDWINDOW", 1, MoveAny.UpdateFrameKeybind, keybindChoices)
		AddCategory("MOVEFRAMES", 2)
		AddCheckBox("SAVEFRAMEPOSITION", true)
		AddCheckBox("FRAMESKEYDRAG", false)
		AddDropdown("SNAPWINDOWSIZE", 1, nil, gridChoices)
		AddCategory("SCALEFRAMES", 2)
		AddCheckBox("SCALEFRAMES", true)
		AddCheckBox("SAVEFRAMESCALE", true)
		AddCheckBox("FRAMESKEYSCALE", false)
		AddCategory("RESETFRAMES", 2)
		AddCheckBox("FRAMESKEYRESET", false)
		MoveAny:UpdateFrameKeybindText()
		AddCategory("BUILTIN", 1, true, "Interface\\Icons\\INV_Misc_Gear_01", "LID_NAV_FRAMES")
		AddCheckBox("BUFFS", false, nil, nil, "ShowBuffFrame")
		AddCheckBox("DEBUFFS", false, nil, nil, "ShowDebuffFrame")
		AddCheckBox("GAMETOOLTIP", false, nil, nil, "ShowHudTooltip")
		AddCheckBox("CASTINGBAR", false, nil, nil, "ShowCastBar")
		if PlayerCastingBarFrame then AddCheckBox("CASTINGBARTIMER", false, nil, nil, "ShowCastBar") end
		if TalkingHeadFrame then AddCheckBox("TALKINGHEAD", false, nil, nil, "ShowTalkingHeadFrame") end
		if ActionBarUpButton and ActionBarDownButton then AddCheckBox("MAPAGES", false) end
		AddCheckBox("MINIMAP", false)
		if MainStatusTrackingBarContainer then AddCheckBox("MainStatusTrackingBarContainer", false) end
		if SecondaryStatusTrackingBarContainer then AddCheckBox("SecondaryStatusTrackingBarContainer", false) end
		if MainStatusTrackingBarContainer == nil and SecondaryStatusTrackingBarContainer == nil and StatusTrackingBarManager then AddCheckBox("STATUSTRACKINGBARMANAGER", false) end
		if VehicleSeatIndicator then AddCheckBox("VEHICLESEATINDICATOR", false) end
		if ObjectiveTrackerBonusBannerFrame then AddCheckBox("OBJECTIVETRACKERBONUSBANNERFRAME", false) end
		if MoveAny:IsValidFrame(QueueStatusFrame) then AddCheckBox("QUEUESTATUSFRAME", false) end
		if MoveAny:IsValidFrame(MainMenuExpBar) then
			AddCheckBox("MAINMENUEXPBAR", false)
			AddCheckBox("REPUTATIONWATCHBAR", false)
		end

		if MoveAny:IsValidFrame(ZoneAbilityFrame) then AddCheckBox("ZONEABILITYFRAME", false) end
		if MoveAny:IsValidFrame(EncounterBar) then
			AddCheckBox("ENCOUNTERBAR", false, nil, nil, "ShowEncounterBar")
		elseif MoveAny:IsValidFrame(UIWidgetPowerBarContainerFrame) then
			AddCheckBox("UIWIDGETPOWERBAR", false)
		end

		if MoveAny:IsValidFrame(SwingTimerMainHandFrame) then AddCheckBox("SWINGTIMERMAINHAND", false) end
		if MoveAny:IsValidFrame(SwingTimerOffHandFrame) then AddCheckBox("SWINGTIMEROFFHAND", false) end
		if MoveAny:IsValidFrame(SwingTimerRangedFrame) then AddCheckBox("SWINGTIMERRANGED", false) end
		if MoveAny:IsValidFrame(ArcheologyDigsiteProgressBar) then AddCheckBox("ARCHEOLOGYDIGSITEPROGRESSBAR", false) end
		if MoveAny:IsValidFrame(QuickJoinToastButton) then AddCheckBox("CHATQUICKJOIN", false) end
		if MoveAny:IsValidFrame(SpellActivationOverlayFrame) then AddCheckBox("SPELLACTIVATIONOVERLAYFRAME", false) end
		if MoveAny:IsValidFrame(LossOfControlFrame) then AddCheckBox("LOSSOFCONTROLFRAME", false) end
		if MoveAny:IsValidFrame(GhostFrame) then AddCheckBox("GHOSTFRAME", false) end
		AddCategory("CATACTIONBARS", 2)
		if MoveAny:GetWoWBuild() ~= "RETAIL" and MoveAny:GetWoWBuild() ~= "CLASSIC" and MoveAny:GetWoWBuild() ~= "TBC" and MoveAny:GetWoWBuild() ~= "MISTS" then
			AddCheckBox("ACTIONBARS", false)
			AddCheckBox("ACTIONBAR3", false)
			AddCheckBox("ACTIONBAR4", false)
			AddCheckBox("ACTIONBAR7", false)
			AddCheckBox("ACTIONBAR8", false)
			AddCheckBox("ACTIONBAR9", false)
			AddCheckBox("ACTIONBAR10", false)
		else
			for i = 1, 8 do
				AddCheckBox("ACTIONBAR" .. i, false)
			end
		end

		AddCheckBox("PETBAR", false, nil, nil, "ShowPetActionBar")
		AddCheckBox("STANCEBARANCHOR", false, nil, nil, "ShowStanceBar")
		if PossessActionBar or PossessBarFrame then AddCheckBox("POSSESSBAR", false, nil, nil, "ShowPossessActionBar") end
		if OverrideActionBar then AddCheckBox("OVERRIDEACTIONBAR", false) end
		if MoveAny:IsForever() or GamepadMainActionBarFrame then AddCheckBox("GAMEPADACTIONBAR", false) end
		AddCheckBox("LEAVEVEHICLE", false, nil, nil, "ShowVehicleLeaveButton")
		if ExtraAbilityContainer then
			AddCheckBox("EXTRAABILITYCONTAINER", false, nil, nil, "ShowExtraAbilities")
		elseif ExtraActionBarFrame then
			AddCheckBox("ExtraActionBarFrame", true, nil, nil, "ShowExtraAbilities")
		elseif ExtraActionButton1 then
			AddCheckBox("ExtraActionButton1", true, nil, nil, "ShowExtraAbilities")
		end

		AddCheckBox("MICROMENU", false)
		AddCheckBox("BAGS", false)
		AddCategory("UNITFRAMES", 2)
		if BossTargetFrameContainer or Boss1TargetFrame then AddCheckBox("BOSSTARGETFRAMECONTAINER", false, nil, nil, "ShowBossFrames") end
		AddCategory("PLAYERFRAME", 3)
		AddCheckBox("PLAYERFRAME", false)
		if PlayerFrameGroupIndicator then AddCheckBox("PLAYERFRAMEGROUPINDICATOR", false) end
		if PlayerFrameBackground then AddCheckBox("PLAYERFRAMEBACKGROUND", false) end
		if PlayerLevelText then AddCheckBox("PLAYERLEVELTEXT", false) end
		AddCategory("MAPETFRAME", 3)
		AddCheckBox("MAPETFRAME", false)
		if PetFrameHappiness then AddCheckBox("PETFRAMEHAPPINESS", false) end
		AddCategory("TARGETFRAME", 3)
		AddCheckBox("TARGETFRAME", false, nil, nil, "ShowTargetAndFocus", nil, nil, "TARGETFRAMESPELLBAR")
		AddCheckBox("TARGETFRAMEBUFFMOVER", false, nil, nil, "ShowTargetAndFocus")
		AddCheckBox("TARGETFRAMEDEBUFFMOVER", false, nil, nil, "ShowTargetAndFocus")
		AddCheckBox("TARGETFRAMESPELLBAR", false, nil, nil, nil, nil, "TARGETFRAME")
		if TargetFrame and TargetFrameNumericalThreat then AddCheckBox("TargetFrameNumericalThreat", false) end
		if TargetFrameNameBackground then AddCheckBox("TARGETFRAMENAMEBACKGROUND", false) end
		if TargetFrameToT then
			AddCheckBox("TARGETOFTARGETFRAME", false)
			AddCheckBox("TARGETFRAMETOTBUFFMOVER", false, nil, nil, "ShowTargetAndFocus")
			AddCheckBox("TARGETFRAMETOTDEBUFFMOVER", false, nil, nil, "ShowTargetAndFocus")
		end

		if FocusFrame then
			AddCategory("FOCUSFRAME", 3)
			AddCheckBox("FOCUSFRAME", false, nil, nil, "ShowTargetAndFocus")
			AddCheckBox("FOCUSFRAMEBUFFMOVER", false, nil, nil, "ShowTargetAndFocus")
			AddCheckBox("FOCUSFRAMEDEBUFFMOVER", false, nil, nil, "ShowTargetAndFocus")
			if MoveAny:IsValidFrame(FocusFrame) then AddCheckBox("FOCUSFRAMESPELLBAR", false, nil, nil, nil, nil, "FOCUSFRAME") end
			if FocusFrameToT then
				AddCheckBox("TARGETOFFOCUSFRAME", false)
				AddCheckBox("FOCUSFRAMETOTBUFFMOVER", false, nil, nil, "ShowTargetAndFocus")
				AddCheckBox("FOCUSFRAMETOTDEBUFFMOVER", false, nil, nil, "ShowTargetAndFocus")
			end
		end

		AddCategory("CATPARTYRAID", 3)
		if PartyFrame or PartyMemberFrame1 then AddCheckBox("PARTYFRAME", false, nil, nil, "ShowPartyFrames") end
		if MoveAny:CanMovePartyMembers() then MoveAny:SetupPartyMembersCheckBox(AddCheckBox("PARTYMEMBERFRAMES", false, nil, nil, nil, nil, "PARTYFRAME")) end
		if PartyMemberBuffTooltip then AddCheckBox("PARTYMEMBERBUFFTOOLTIP", false, nil, nil, nil, nil, nil, nil, "2026-12-30") end
		if CompactRaidFrameContainer then AddCheckBox("COMPACTRAIDFRAMECONTAINER", false, nil, nil, "ShowRaidFrames") end
		AddCategory("CATCHAT", 2)
		for i = 1, 10 do
			if _G["ChatFrame" .. i] and _G["ChatFrame" .. i .. "Tab"] and MoveAny:GetParent(_G["ChatFrame" .. i .. "Tab"]) ~= GeneralDockManager or i == 1 then AddCheckBox("CHAT", false, nil, i) end
		end

		for i = 1, 10 do
			if _G["ChatFrame" .. i] and _G["ChatFrame" .. i .. "Tab"] and _G["ChatFrame" .. i .. "ButtonFrame"] ~= nil then AddCheckBox("CHATBUTTONFRAME" .. i, false) end
		end

		AddCheckBox("CHATEDITBOX", false, nil, "")
		AddCategory("CATQUEST", 2)
		AddCheckBox("QUESTTRACKER", false)
		AddCheckBox("QUESTITEMSANCHOR", false)
		if QuestTimerFrame then AddCheckBox("QUESTTIMERFRAME", false) end
		AddCategory("CATWIDGETS", 2)
		AddCheckBox("UIWIDGETTOPCENTER", false)
		AddCheckBox("UIWIDGETBELOWMINIMAP", false)
		if MoveAny:IsValidFrame(PlayerPowerBarAlt) or MoveAny:IsValidFrame(PlayerPowerBarAltCounterBar) or MoveAny:IsValidFrame(BuffTimer1) then AddCheckBox("POWERBAR", false) end
		AddCheckBox("UIERRORSFRAME", false)
		AddCheckBox("DURABILITY", false)
		AddCheckBox("ZONETEXTFRAME", false)
		if RaidBossEmoteFrame then AddCheckBox("RAIDBOSSEMOTEFRAME", false) end
		if MoveAny:IsValidFrame(QueueStatusButton) then AddCheckBox("QUEUESTATUSBUTTON", false) end
		if MoveAny:IsForever() or PromptedBindingFooter then AddCheckBox("PROMPTEDBINDINGFOOTER", false) end
		AddCheckBox("MAFPSFrame", false)
		AddCheckBox("MACombatText", false)
		AddCheckBox("COMPACTRAIDFRAMEMANAGER", false)
		AddCategory("CLASSSPECIFIC", 1, true, "Interface\\Icons\\Ability_Warrior_Bladestorm", "LID_NAV_FEATURES")
		if MoveAny:IsValidFrame(RuneFrame) and class == "DEATHKNIGHT" then AddCheckBox("RUNEFRAME", false) end
		if (MoveAny:GetWoWBuild() == "WRATH" or MoveAny:GetWoWBuild() == "CATA" or MoveAny:IsForever()) and class == "SHAMAN" then AddCheckBox("TOTEMBAR", false) end
		if MoveAny:IsValidFrame(WarlockPowerFrame) and class == "WARLOCK" then AddCheckBox("WARLOCKPOWERFRAME", false) end
		if MoveAny:IsValidFrame(ShardBarFrame) and class == "WARLOCK" then AddCheckBox("SHARDBARFRAME", false) end
		if (MoveAny:IsValidFrame(MonkHarmonyBar) or MoveAny:IsValidFrame(MonkHarmonyBarFrame)) and class == "MONK" then AddCheckBox("MONKHARMONYBARFRAME", false) end
		if MoveAny:IsValidFrame(MonkStaggerBar) and class == "MONK" then AddCheckBox("MONKSTAGGERBAR", false) end
		if MoveAny:IsValidFrame(MageArcaneChargesFrame) and class == "MAGE" then AddCheckBox("MAGEARCANECHARGESFRAME", false) end
		if MoveAny:IsValidFrame(PriestBarFrame) and class == "PRIEST" then AddCheckBox("PRIESTBARFRAME", false) end
		if (MoveAny:IsValidFrame(RogueComboPointBarFrame) or MoveAny:IsValidFrame(DruidComboPointBarFrame)) and (class == "ROGUE" or class == "DRUID") then
			AddCheckBox("COMBOPOINTPLAYERFRAME", false)
		elseif ComboFrame then
			AddCheckBox("COMBOFRAME", false)
		end

		if class == "DRUID" and MoveAny:IsValidFrame(EclipseBarFrame) then AddCheckBox("EclipseBarFrame", false) end
		if MoveAny:IsValidFrame(EssencePlayerFrame) and class == "EVOKER" then AddCheckBox("ESSENCEPLAYERFRAME", false) end
		if MoveAny:IsValidFrame(PaladinPowerBarFrame) and class == "PALADIN" then AddCheckBox("PALADINPOWERBARFRAME", false) end
		if MoveAny:IsValidFrame(PaladinPowerBar) and class == "PALADIN" then AddCheckBox("PALADINPOWERBAR", false) end
		AddCategory("ADVANCED", 1, true, "Interface\\Icons\\INV_Gizmo_02", "LID_NAV_SYSTEM")
		if SuperTrackedFrame then
			AddDropdown("SUPERTRACKEDFRAME", 1, function(val) SuperTrackedFrame:SetScale(val) end, scaleChoices)
			if MoveAny:GV(MATAB, "SUPERTRACKEDFRAME", 1.0) > 0 and MoveAny:GV(MATAB, "SUPERTRACKEDFRAME", 1.0) ~= 1 then SuperTrackedFrame:SetScale(MoveAny:GV(MATAB, "SUPERTRACKEDFRAME", 1.0)) end
		end

		if MoveAny:IsValidFrame(EssentialCooldownViewer) then AddCheckBox("EssentialCooldownViewer", false) end
		if MoveAny:IsValidFrame(BuffIconCooldownViewer) then AddCheckBox("BuffIconCooldownViewer", false) end
		if MoveAny:IsValidFrame(BuffBarCooldownViewer) then AddCheckBox("BuffBarCooldownViewer", false) end
		if MoveAny:IsValidFrame(UtilityCooldownViewer) then AddCheckBox("UtilityCooldownViewer", false) end
		AddCheckBox("MINIMAPFLAG", false)
		if MiniMapLFGFrame then AddCheckBox("MINIMAPLFGFRAME", false) end
		if LFGMinimapFrame then AddCheckBox("LFGMINIMAPFRAME", false) end
		if MiniMapTrackingButton then
			AddCheckBox("MINIMAPTRACKINGBUTTON", false)
		elseif MiniMapTracking then
			AddCheckBox("MINIMAPTRACKING", false)
		end

		AddCheckBox("ExpansionLandingPageMinimapButton", false)
		if MoveAny:IsValidFrame(TotemFrame) then AddCheckBox("TOTEMFRAME", false) end
		if MoveAny:IsValidFrame(MinimapZoneTextButton) then AddCheckBox("MINIMAPZONETEXT", false) end
		AddCheckBox("ENDCAPS", false)
		if MainMenuBarTexture0 then AddCheckBox("BLIZZARDACTIONBUTTONSART", false) end
		AddCheckBox("MIRRORTIMER1", false)
		if TimerTracker then AddCheckBox("TIMERTRACKER1", false) end
		if ArenaEnemyFramesContainer then
			AddCheckBox("ARENAENEMYFRAMESCONTAINER", false)
		else
			if Arena_LoadUI then
				AddCheckBox("ARENAENEMYFRAMES", false)
				AddCheckBox("ARENAPREPFRAMES", false)
			end
		end

		if MoveAny:IsValidFrame(CompactArenaFrame) then AddCheckBox("COMPACTARENAFRAME", false) end
		AddCheckBox("BATTLEFIELDMAPFRAME", false)
		if StaticPopup1 then AddCheckBox("STATICPOPUP", false) end
		if RolePollPopup then AddCheckBox("ROLEPOLLPOPUP", false) end
		if ReadyCheckListenerFrame then AddCheckBox("READYCHECKLISTENERFRAME", false) end
		local ttOnCursor = AddCheckBox("GAMETOOLTIP_ONCURSOR", false, function() MALock:UpdateDependencies() end)
		local ttNotInCombat = AddCheckBox("GAMETOOLTIP_ONCURSOR_NOTINCOMBAT", false)
		MALock:AddDependency(ttNotInCombat, function() return MoveAny:IsEnabled("GAMETOOLTIP_ONCURSOR", false) end)
		local ttGroup = {cbs["GAMETOOLTIP"], ttOnCursor, ttNotInCombat}
		for _, ttA in ipairs(ttGroup) do
			for _, ttB in ipairs(ttGroup) do
				MALock:AddRequirement(ttA, ttB)
			end
		end

		MALock:UpdateDependencies()
		if BossBanner then AddCheckBox("BOSSBANNER", false) end
		if GroupLootContainer then
			AddCheckBox("GROUPLOOTCONTAINER", false)
		else
			AddCheckBox("GROUPLOOTFRAME1", false)
		end

		if BonusRollFrame then AddCheckBox("BONUSROLLFRAME", false) end
		AddCheckBox("ALERTFRAME", false)
		AddCheckBox("CHATTAB", false, nil, "")
		if BNToastFrame then AddCheckBox("BNToastFrame", false) end
		AddCheckBox("EventToastManagerFrame", false)
		if TicketStatusFrame then AddCheckBox("TICKETSTATUSFRAME", false) end
		AddCheckBox("DISABLEMOVEMENT", false)
		if MoveAny:IsAddOnLoaded("!KalielsTracker") then
			AddCategory("!KalielsTracker", 1, true, "Interface\\Icons\\INV_Misc_Book_11", "LID_NAV_FEATURES")
			AddCheckBox("!KalielsTrackerButtons", false)
		end

		AddCategory("GENERAL", 1, nil, "Interface\\Icons\\Trade_Engineering", "LID_NAV_ADDON")
		MALock:AddAddonGeneralSettings({
			["getDB"] = function() return MATAB end,
			["designAdded"] = "2026-12-28",
			["mmBtnName"] = "MoveAny",
			["getMMBtn"] = function() return MoveAny:IsEnabled("SHOWMINIMAPBUTTON", MoveAny:GetWoWBuild() ~= "RETAIL", true) end,
			["setMMBtn"] = function(value)
				MoveAny:SetEnabled("SHOWMINIMAPBUTTON", value)
				MoveAny:ClearReloadFor("SHOWMINIMAPBUTTON")
				if value then
					MoveAny:ShowMMBtn("MoveAny")
				else
					MoveAny:HideMMBtn("MoveAny")
				end
			end,
			["compKey"] = "ADDONCOMPARTMENT",
			["compAdded"] = "2026-12-28",
			["whatsNew"] = MoveAny.WhatsNew,
			["whatsNewAdded"] = "2026-12-28",
		})

		MoveAny:SetupMinimapButtonBagCheckBox(AddCheckBox("MINIMAPBUTTONBAG", false, function()
			MoveAny:UpdateMinimapButtonBag()
			MoveAny:ClearReloadFor("MINIMAPBUTTONBAG")
		end, nil, nil, false))
		AddDropdown("SNAPSIZE", 5, nil, gridChoices)
		AddDropdown("GRIDSIZE", 10, MoveAny.UpdateGrid, gridChoices)
		MALock:ResumeLayout()
	end

	MoveAny.LoadMark("MALock 2 header/language")
	MALock.Pipette = MoveAny:CreateButton("MALock_Pipette", MALock.header)
	MALock.Pipette:SetSize(32, 32)
	MALock.Pipette:SetText("")
	if MALock.SkinButton then MALock:SkinButton(MALock.Pipette) end
	MALock.Pipette.texture = MALock.Pipette:CreateTexture(nil, "OVERLAY")
	MALock.Pipette.texture:SetTexture("Interface\\Addons\\MoveAny\\media\\toolbar_pipette")
	MALock.Pipette.texture:SetVertexColor(1, 0.82, 0)
	MALock.Pipette.texture:SetSize(22, 22)
	MALock.Pipette.texture:SetPoint("CENTER", MALock.Pipette, "CENTER", 0, 0)
	MALock.Pipette:SetScript("OnEnter", function(sel)
		GameTooltip:SetOwner(sel, "ANCHOR_NONE")
		GameTooltip:ClearAllPoints()
		GameTooltip:SetPoint("BOTTOMLEFT", sel, "TOPRIGHT", 4, 4)
		GameTooltip:SetText(MoveAny:Trans("LID_PICKER"))
		GameTooltip:AddLine(MoveAny:Trans("LID_PICKERHELP"), 1, 1, 1, true)
		GameTooltip:Show()
	end)

	MALock.Pipette:SetScript("OnLeave", function() GameTooltip:Hide() end)
	MALock.Pipette:SetScript("OnClick", function()
		GameTooltip:Hide()
		if MoveAny.Lock then MoveAny:Lock() end
		if MoveAny.HideMALock then MoveAny:HideMALock() end
		MoveAny:SetFinder(true)
		MoveAny:HoverLogic()
		MoveAny:FinderThink()
	end)

	if MALock.navToggle then
		MALock.Pipette:SetPoint("LEFT", MALock.navToggle, "RIGHT", 4, 0)
	else
		MALock.Pipette:SetPoint("LEFT", MALock.header, "LEFT", 2, 1)
	end
	MALock.ToolbarSeparator = MALock.header:CreateTexture(nil, "ARTWORK")
	MALock.ToolbarSeparator:SetColorTexture(1, 0.82, 0, 0.35)
	MALock.ToolbarSeparator:SetSize(1, 20)
	MALock.ToolbarSeparator:SetPoint("LEFT", MALock.Pipette, "RIGHT", 4, 0)
	MALock.VisibilityButtons = {}
	local visibilityLabels = {"LID_EDITORVISIBILITYALL", "LID_EDITORVISIBILITYGRID", "LID_EDITORVISIBILITYMOVERS", "LID_EDITORVISIBILITYHIDDEN", "LID_SNAPTOELEMENTS"}
	local visibilityIcons = {"toolbar_all", "toolbar_grid", "toolbar_movers", "toolbar_hidden", "toolbar_snap"}
	local previousButton = MALock.Pipette
	for i, label in ipairs(visibilityLabels) do
		local kind = i
		local button = MoveAny:CreateButton("MALock_Visibility" .. i, MALock.header)
		button:SetSize(32, 32)
		button:SetText("")
		button:SetPoint("LEFT", previousButton, "RIGHT", i == 1 and 9 or 2, 0)
		if MALock.SkinButton then MALock:SkinButton(button) end
		local icon = button:CreateTexture(nil, "OVERLAY")
		icon:SetTexture("Interface\\Addons\\MoveAny\\media\\" .. visibilityIcons[i])
		icon:SetSize(22, 22)
		icon:SetPoint("CENTER", button, "CENTER", 0, 0)
		icon.maTinted = true
		button.icons = {icon}

		button:SetScript("OnClick", function() MoveAny:ToggleEditorVisibility(kind) end)
		button:SetScript("OnEnter", function(sel)
			GameTooltip:SetOwner(sel, "ANCHOR_NONE")
			GameTooltip:ClearAllPoints()
			GameTooltip:SetPoint("BOTTOMLEFT", sel, "TOPRIGHT", 4, 4)
			GameTooltip:SetText(MoveAny:Trans(label))
			GameTooltip:Show()
		end)

		button:SetScript("OnLeave", function() GameTooltip:Hide() end)
		MALock.VisibilityButtons[i] = button
		previousButton = button
	end

	MoveAny:UpdateEditorVisibility()
	MALock.Profiles = MoveAny:CreateButton("MALock_Profiles", MALock.header)
	MALock.Profiles:SetPoint("RIGHT", MALock.header, "RIGHT", 12, 1)
	MALock.Profiles:SetSize(100, 32)
	MALock.Profiles:SetText(MoveAny:Trans("LID_PROFILES"))
	if MALock.SkinButton then MALock:SkinButton(MALock.Profiles) end
	MALock.Profiles:SetScript("OnClick", function()
		if MoveAny.Lock then MoveAny:Lock() end
		if MoveAny.HideMALock then MoveAny:HideMALock() end
		MoveAny:SetEnabled("MAPROFILES", true)
		MoveAny:ShowProfiles()
	end)

	MALock.Search = MALock:AddSearch()
	MALock.Search:SetHeight(28)
	for _, region in pairs({MALock.Search:GetRegions()}) do
		if region:IsObjectType("Texture") then region:SetHeight(28) end
	end

	MALock.Search:ClearAllPoints()
	MALock.Search:SetPoint("LEFT", previousButton, "RIGHT", 10, 0)
	MALock.Search:SetPoint("RIGHT", MALock.Profiles, "LEFT", -6, 0)
	MALock.save = MoveAny:CreateReloadButton("MALock" .. ".save", MALock.footer, false)
	MALock.save:SetSize(120, 24)
	MALock.save:SetPoint("LEFT", MALock.footer, "LEFT", 4, 0)
	MALock.save:SetText(MoveAny:Trans("LID_SAVEANDCLOSE"))
	MALock.save:SetWidth(math.max(120, MALock.save:GetTextWidth() + 24))
	if MALock.SkinButton then MALock:SkinButton(MALock.save) end
	MALock.save:SetScript("PreClick", function() if needReload and not InCombatLockdown() then MoveAny:Lock() end end)
	MALock.save:SetScript("PostClick", function()
		if not needReload then
			if MALock.CloseButton then MALock.CloseButton:Enable() end
			CloseMALock()
		end
	end)

	MoveAny:UpdateSaveButton()
	MALock.reload = MoveAny:CreateReloadButton("MALock" .. ".reload", MALock.footer)
	MALock.reload:SetSize(120, 24)
	MALock.reload:SetPoint("LEFT", MALock.save, "RIGHT", 4, 0)
	MALock.reload:SetText(MoveAny:Trans("LID_RELOADANDREOPEN"))
	MALock.reload:SetWidth(math.max(120, MALock.reload:GetTextWidth() + 24))
	if MALock.SkinButton then MALock:SkinButton(MALock.reload) end
	MoveAny.LoadMark("MALock 3 toolbar/footer")
	BuildElementList()
	MoveAny:After(3, ShowWhatsNewSafe, "WhatsNew")
	MoveAny.LoadMark("MALock 4 element list")
	local finder = CreateFrame("Frame", "MoveAny_finder", UIParent)
	local hovers = {}
	for i = 1, 6 do
		local hover = CreateFrame("Frame", "Moveany_hover" .. i, UIParent)
		hover:EnableMouse(false)
		hover:SetFrameStrata("FULLSCREEN")
		hover:SetFrameLevel(2000)
		hover.f = hover:CreateTexture("Moveany_hover" .. i .. "_f", "OVERLAY")
		hover.f:SetAllPoints(hover)
		hover.f:SetColorTexture(1, 1, 1, 0.3)
		hover.t = hover:CreateFontString("Moveany_hover" .. i .. "_t", nil, "GameFontNormal")
		hover.t:SetPoint("CENTER", hover, "CENTER", 0, 0)
		MoveAny:SetFontSize(hover.t, 16, "THINOUTLINE")
		if i == 1 then
			hover.t2 = hover:CreateFontString("Moveany_hover" .. i .. "_t2", nil, "GameFontNormal")
			hover.t2:SetPoint("CENTER", hover, "CENTER", 0, -20)
			MoveAny:SetFontSize(hover.t2, 14, "THINOUTLINE")
			hover.t2:SetText(MoveAny:Trans("LID_PRESSESCTOLEAVE"))
			MALock.FinderHint = hover.t2
		end

		hovers[i] = hover
	end

	local hoverFrames = nil
	local finding = false
	local hoverGen = 0
	local finderThinkGen = 0
	local function OnFinderKeyDown(sel, key)
		if key ~= "ESCAPE" then return end
		MoveAny:SetFinder(false)
		if not InCombatLockdown() then
			MoveAny:Unlock()
			MoveAny:ShowMALock()
		end

		local foundName = hovers[1] and hovers[1].t and hovers[1].t:GetText()
		if foundName and MoveAny:CanAccessValues(foundName) and foundName ~= "" then MALock.Search:SetText(foundName) end
		finder:SetScript("OnKeyDown", nil)
	end

	local function RunHoverLogic(gen)
		if gen ~= hoverGen then return end
		if MoveAny:GetFinder() then
			hoverFrames = MoveAny:GetAllParents(MoveAny:GetMouseFocus())
			if finder:GetScript("OnKeyDown") == nil and not InCombatLockdown() then
				finder:SetPropagateKeyboardInput(true)
				finder:SetScript("OnKeyDown", OnFinderKeyDown)
			end

			MoveAny:After(0.3, function() RunHoverLogic(gen) end, "HoverLogic FINDER FOUND")
		end
	end

	function MoveAny:HoverLogic()
		hoverGen = hoverGen + 1
		RunHoverLogic(hoverGen)
	end

	local function RunFinderThink(gen)
		if gen ~= finderThinkGen then return end
		if MoveAny:GetFinder() then
			finding = true
			for i = 1, 10 do
				if hovers[i] then hovers[i]:Hide() end
			end

			if hoverFrames then
				for i, hoverFrame in pairs(hoverFrames) do
					if hovers[i] and hoverFrame then ApplyFinderHover(hovers[i], hoverFrame) end
				end
			end

			if InCombatLockdown() then
				MoveAny:After(0.4, function() RunFinderThink(gen) end, "FinderThink Visible Combat")
			else
				MoveAny:After(0.3, function() RunFinderThink(gen) end, "FinderThink Visible")
			end
		elseif finding then
			finding = false
			for i = 1, 10 do
				if hovers[i] then hovers[i]:Hide() end
			end

			if InCombatLockdown() then
				MoveAny:After(0.6, function() RunFinderThink(gen) end, "FinderThink Hidden Combat")
			else
				MoveAny:After(0.4, function() RunFinderThink(gen) end, "FinderThink Hidden")
			end
		end
	end

	function MoveAny:FinderThink()
		finderThinkGen = finderThinkGen + 1
		RunFinderThink(finderThinkGen)
	end

	MoveAny:After(0.1, function()
		CreateFrame("Frame", "MAGridFrame", MoveAny:GetMainPanel())
		MAGridFrame:Hide()
		function MoveAny:GridFrameThink()
			if MACurrentEle then
				MAGridFrame:EnableMouse(true)
			else
				MAGridFrame:EnableMouse(false)
			end
		end

		MAGridFrame:HookScript("OnMouseDown", function(sel, btn) if MoveAny:IsEnabled("MOVEFRAMES", true) and btn == "LeftButton" then MoveAny:ClearSelectEle() end end)
		MAGridFrame:SetSize(GetScreenWidth(), GetScreenHeight())
		MAGridFrame:ClearAllPoints()
		MAGridFrame:SetPoint("CENTER", MoveAny:GetMainPanel(), "CENTER", 0, 0)
		MAGridFrame:SetFrameStrata("LOW")
		MAGridFrame:SetFrameLevel(1)
		MAGridFrame.hor = MAGridFrame:CreateTexture()
		MAGridFrame.hor:SetPoint("CENTER", 0, -0.5)
		MAGridFrame.hor:SetSize(MoveAny:GetMainPanel():GetWidth(), 1)
		MAGridFrame.hor:SetColorTexture(1, 1, 1, 1)
		MAGridFrame.ver = MAGridFrame:CreateTexture()
		MAGridFrame.ver:SetPoint("CENTER", 0.5, 0)
		MAGridFrame.ver:SetSize(1, MoveAny:GetMainPanel():GetHeight())
		MAGridFrame.ver:SetColorTexture(1, 1, 1, 1)
		MoveAny:UpdateGrid()
		local function RestoreMALock()
			if InCombatLockdown() then
				MoveAny:After(0.5, RestoreMALock, "InitMALock 3 Combat")
				return
			end

			local dbp1, _, dbp3, dbp4, dbp5 = MoveAny:GetElePoint("MALock")
			if dbp1 and dbp3 then
				MALock:ClearAllPoints()
				MALock:SetPoint(dbp1, MoveAny:GetMainPanel(), dbp3, dbp4, dbp5)
			end

			if MoveAny:IsEnabled("MALOCK", false) then
				MoveAny:ShowMALock()
			elseif MoveAny.HideMALock then
				MoveAny:HideMALock(true)
			end
		end

		RestoreMALock()
	end, "InitMALock 3")
end

function MoveAny:UpdateGrid()
	local id = 0
	if not MAGridFrame then return end
	MAGridFrame.lines = MAGridFrame.lines or {}
	for i, v in pairs(MAGridFrame.lines) do
		v:Hide()
	end

	for x = 0, MoveAny:GetMainPanel():GetWidth() / 2, MoveAny:GetGridSize() do
		MAGridFrame.lines[id] = MAGridFrame.lines[id] or MAGridFrame:CreateTexture()
		MAGridFrame.lines[id]:SetPoint("CENTER", 0.5 + x, 0)
		MAGridFrame.lines[id]:SetSize(1.09, MoveAny:GetMainPanel():GetHeight())
		if x % 50 == 0 then
			MAGridFrame.lines[id]:SetColorTexture(1, 1, 0.5, 0.25)
		else
			MAGridFrame.lines[id]:SetColorTexture(0.5, 0.5, 0.5, 0.25)
		end

		MAGridFrame.lines[id]:Show()
		id = id + 1
	end

	for x = 0, -MoveAny:GetMainPanel():GetWidth() / 2, -MoveAny:GetGridSize() do
		MAGridFrame.lines[id] = MAGridFrame.lines[id] or MAGridFrame:CreateTexture()
		MAGridFrame.lines[id]:SetPoint("CENTER", 0.5 + x, 0)
		MAGridFrame.lines[id]:SetSize(1.09, MoveAny:GetMainPanel():GetHeight())
		if x % 50 == 0 then
			MAGridFrame.lines[id]:SetColorTexture(1, 1, 0.5, 0.25)
		else
			MAGridFrame.lines[id]:SetColorTexture(0.5, 0.5, 0.5, 0.25)
		end

		MAGridFrame.lines[id]:Show()
		id = id + 1
	end

	for y = 0, MoveAny:GetMainPanel():GetHeight() / 2, MoveAny:GetGridSize() do
		MAGridFrame.lines[id] = MAGridFrame.lines[id] or MAGridFrame:CreateTexture()
		MAGridFrame.lines[id]:SetPoint("CENTER", 0, 0.5 + y)
		MAGridFrame.lines[id]:SetSize(MoveAny:GetMainPanel():GetWidth(), 1.09, MoveAny:GetMainPanel():GetHeight())
		if y % 50 == 0 then
			MAGridFrame.lines[id]:SetColorTexture(1, 1, 0.5, 0.25)
		else
			MAGridFrame.lines[id]:SetColorTexture(0.5, 0.5, 0.5, 0.25)
		end

		MAGridFrame.lines[id]:Show()
		id = id + 1
	end

	for y = 0, -MoveAny:GetMainPanel():GetHeight() / 2, -MoveAny:GetGridSize() do
		MAGridFrame.lines[id] = MAGridFrame.lines[id] or MAGridFrame:CreateTexture()
		MAGridFrame.lines[id]:SetPoint("CENTER", 0, 0.5 + y)
		MAGridFrame.lines[id]:SetSize(MoveAny:GetMainPanel():GetWidth(), 1.09)
		if y % 50 == 0 then
			MAGridFrame.lines[id]:SetColorTexture(1, 1, 0.5, 0.25)
		else
			MAGridFrame.lines[id]:SetColorTexture(0.5, 0.5, 0.5, 0.25)
		end

		MAGridFrame.lines[id]:Show()
		id = id + 1
	end
end

local function HideWindowScroll(win, frameName)
	if win.content then win.content:Hide() end
	if win.scrollFrame then win.scrollFrame:Hide() end
	if win.scrollBar then win.scrollBar:Hide() end
	for _, suffix in ipairs({"ScrollBox", "ScrollBar", "Scroll"}) do
		local part = _G[frameName .. suffix]
		if part then part:Hide() end
	end
end

local function SetWindowTitle(win, text)
	if win.titleBar and win.titleBar.Title then
		win.titleBar.Title:SetText(text)
	elseif win.TitleText then
		win.TitleText:SetText(text)
	end
end

local function CreateProfileTextWindow(frameName, height, title)
	local frame = MoveAny:CreateUIWindow({
		["name"] = frameName,
		["parent"] = MoveAny:GetMainPanel(),
		["pTab"] = {"CENTER", MoveAny:GetMainPanel(), "CENTER", 0, 0},
		["width"] = sw - 30,
		["height"] = height,
		["resizable"] = false,
		["title"] = title or "",
		["design"] = MoveAny.GetDesign and MoveAny:GetDesign() or nil,
		["sideTabs"] = false,
		["blizzOptions"] = false,
		["footerVersion"] = false,
		["languageButton"] = false,
		["showVersion"] = false,
		["onClose"] = function(sel) sel:Hide() end,
	})

	frame:SetFrameStrata("FULLSCREEN")
	frame:SetFrameLevel(1010)
	if frame.CloseButton then frame.CloseButton:SetFrameLevel(frame:GetFrameLevel() + 510) end
	HideWindowScroll(frame, frameName)
	frame.SF = CreateFrame("ScrollFrame", frameName .. "_SF", frame, "UIPanelScrollFrameTemplate")
	frame.SF.bg = frame.SF:CreateTexture(nil, "BACKGROUND")
	frame.SF.bg:SetAllPoints(frame.SF)
	frame.SF.bg:SetColorTexture(0.03, 0.03, 0.03, 0.5)
	local sfBar = frame.SF.ScrollBar or _G[frameName .. "_SFScrollBar"]
	if sfBar and frame.SkinScrollBar then frame:SkinScrollBar(sfBar) end
	frame.EditBox = CreateFrame("EditBox", frameName .. "_EditBox", frame.SF)
	frame.EditBox:SetMultiLine(true)
	frame.EditBox:SetAutoFocus(false)
	frame.EditBox:SetMaxLetters(0)
	frame.EditBox:SetFontObject(ChatFontNormal)
	frame.EditBox:SetSize(sw - 30 - br - 32, height)
	frame.EditBox:SetScript("OnEscapePressed", function(sel) sel:ClearFocus() end)
	frame.SF:SetScrollChild(frame.EditBox)
	frame.SF:SetScript("OnMouseDown", function() frame.EditBox:SetFocus() end)
	local origApplyDesign = frame.ApplyDesign
	function frame:ApplyDesign()
		origApplyDesign(self)
		local p = MoveAny.UI and MoveAny.UI:GetPalette(self) or nil
		if p then
			if self.SF and self.SF.bg then
				local bg = p.native and {0.03, 0.03, 0.03, 0.5} or (p.control or p.cardBg)
				if bg then self.SF.bg:SetColorTexture(unpack(bg)) end
			end

			if self.EditBox and p.text then self.EditBox:SetTextColor(unpack(p.text)) end
		end
	end

	frame:ApplyDesign()
	return frame
end

local function ShowExportProfile(name)
	local text = MoveAny:EncodeProfileString(name)
	if text == nil then return end
	if MAExportProfile == nil then
		MAExportProfile = CreateProfileTextWindow("MAExportProfile", 300, MoveAny:Trans("LID_EXPORT"))
		MAExportProfile.SF:SetPoint("TOPLEFT", MAExportProfile, "TOPLEFT", 12, -36)
		MAExportProfile.SF:SetPoint("BOTTOMRIGHT", MAExportProfile, "BOTTOMRIGHT", -32, 12)
		MAExportProfile.EditBox:SetScript("OnTextChanged", function(sel, userInput)
			if userInput then
				sel:SetText(MAExportProfile.exportText)
				sel:HighlightText()
			end
		end)
	end

	MAExportProfile.exportText = text
	SetWindowTitle(MAExportProfile, MoveAny:Trans("LID_EXPORT") .. ": " .. name .. " (v" .. tostring(MoveAny:GetVersion()) .. ")")
	MAExportProfile.EditBox:SetText(text)
	MAExportProfile:Show()
	MAExportProfile.EditBox:SetFocus()
	MAExportProfile.EditBox:HighlightText()
end

local function ShowImportProfile(name, text)
	if MAImportProfile == nil then
		MAImportProfile = CreateProfileTextWindow("MAImportProfile", 336, MoveAny:Trans("LID_IMPORT"))
		MAImportProfile.Name = CreateFrame("EditBox", "MAImportProfile_Name", MAImportProfile, "InputBoxTemplate")
		MAImportProfile.Name:SetPoint("TOPLEFT", MAImportProfile, "TOPLEFT", 14, -36)
		MAImportProfile.Name:SetSize(sw - 30 - 28, 24)
		MAImportProfile.Name:SetAutoFocus(false)
		if MAImportProfile.SkinEditBox then MAImportProfile:SkinEditBox(MAImportProfile.Name, false) end
		MAImportProfile.SF:SetPoint("TOPLEFT", MAImportProfile, "TOPLEFT", 12, -36 - 24 - 8)
		MAImportProfile.SF:SetPoint("BOTTOMRIGHT", MAImportProfile, "BOTTOMRIGHT", -32, 24 + 16)
		MAImportProfile.btn = MoveAny:CreateReloadButton("MAImportProfile_Import", MAImportProfile)
		MAImportProfile.btn:SetPoint("BOTTOMLEFT", MAImportProfile, "BOTTOMLEFT", 12, 8)
		MAImportProfile.btn:SetSize(160, 24)
		MAImportProfile.btn:SetText(MoveAny:Trans("LID_IMPORT"))
		if MAImportProfile.SkinButton then MAImportProfile:SkinButton(MAImportProfile.btn) end
		MAImportProfile.btn:SetScript("PreClick", function(sel)
			MoveAny:SetReloadAction(sel, false)
			local profileName = strtrim(MAImportProfile.Name:GetText() or "")
			if profileName == "" then
				MoveAny:ERR("[ImportProfile] can't add, Name is empty.")
				return
			end

			MoveAny:CheckDB("PROFILES")
			if MATAB["PROFILES"][profileName] ~= nil then
				MoveAny:ERR("[ImportProfile] can't add, Name already exists.")
				return
			end

			local eleTab, reason, version = MoveAny:DecodeProfileString(MAImportProfile.EditBox:GetText())
			if eleTab == nil then
				MoveAny:ERR(MoveAny:GetProfileVersionError(reason, version) or "[ImportProfile] can't add, invalid import string.")
				return
			end

			MoveAny:ImportProfile(profileName, eleTab)
			MoveAny:SetReloadAction(sel, true)
		end)
	end

	MAImportProfile.Name:SetText(MoveAny:GetValidProfileName(name or "IMPORT"))
	MAImportProfile.EditBox:SetText(text or "")
	MAImportProfile:Show()
	MAImportProfile.EditBox:SetFocus()
end

local SHARE_PREFIX = "MoveAnyShare"
local SHARE_CHUNK = 240
local SHARE_OFFER_TIME = 300
local SHARE_TIMEOUT = 60
local SHARE_LINK = "garrmission:moveany"
local SHARE_PATTERN = "%[MoveAny: ([^%s%]|]+) %- ([^%]|]+)%]"
local shareOffers = {}
local shareRequests = {}
local shareSending = {}
local shareInit = false
local shareChatEvents = {"CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_CHANNEL"}
local function NormalizeShareName(name)
	if type(name) ~= "string" or name == "" then return nil end
	if string.find(name, "-", 1, true) then return name end
	local realm = GetNormalizedRealmName()
	if realm == nil or realm == "" then return name end
	return name .. "-" .. realm
end

local function GetSharePlayerName()
	local key = MoveAny:GetPlayerCharacterKey()
	if key and not key:find("%s") then return key end

	local name, realm = UnitFullName("player")
	if not MoveAny:CanAccessValues(name, realm) then return end
	if name ~= nil and realm ~= nil and realm ~= "" then return name .. "-" .. realm end
	return NormalizeShareName(name)
end

local function SendShareMessage(message, target)
	local result = C_ChatInfo.SendAddonMessage(SHARE_PREFIX, message, "WHISPER", target)
	return result == nil or result == true or result == 0
end

local function ShareProfile(name)
	if string.find(name, "[%[%]|]") then
		MoveAny:ERR("[ShareProfile] can't share, the name must not contain [ ] or |.")
		return
	end

	local player = GetSharePlayerName()
	if player == nil then return end
	local text = "[MoveAny: " .. player .. " - " .. name .. "]"
	if #text > 255 then
		MoveAny:ERR("[ShareProfile] can't share, the name is too long.")
		return
	end

	shareOffers[name] = GetTime()
	local insertLink = (ChatFrameUtil and ChatFrameUtil.InsertLink) or ChatEdit_InsertLink
	if type(insertLink) == "function" and insertLink(text) then return end
	local openChat = (ChatFrameUtil and ChatFrameUtil.OpenChat) or ChatFrame_OpenChat
	if type(openChat) == "function" then openChat(text) end
end

local function SendShareProfile(target, name)
	if shareSending[target] then return end
	local offer = shareOffers[name]
	local text = nil
	if offer ~= nil and GetTime() - offer <= SHARE_OFFER_TIME then text = MoveAny:EncodeProfileString(name) end
	if text == nil then
		SendShareMessage("N\t", target)
		return
	end

	local total = math.ceil(#text / SHARE_CHUNK)
	local queue = {"H\t" .. total}
	for i = 1, total do
		tinsert(queue, "D\t" .. i .. "\t" .. string.sub(text, (i - 1) * SHARE_CHUNK + 1, i * SHARE_CHUNK))
	end

	shareSending[target] = true
	local index = 1
	local fails = 0
	local function SendNext()
		if index > #queue then
			shareSending[target] = nil
			return
		end

		local delay = 0.2
		if IsInInstance() then delay = 1.1 end
		if SendShareMessage(queue[index], target) then
			index = index + 1
			fails = 0
		else
			fails = fails + 1
			delay = 1.1
			if fails > 10 then
				shareSending[target] = nil
				MoveAny:ERR("[ShareProfile] sending to " .. target .. " failed.")
				return
			end
		end

		MoveAny:After(delay, SendNext, "SendShareProfile")
	end

	SendNext()
end

local function WatchShareRequest(sender, request)
	MoveAny:After(SHARE_TIMEOUT, function()
		if shareRequests[sender] ~= request then return end
		if GetTime() - request.time < SHARE_TIMEOUT then
			WatchShareRequest(sender, request)
			return
		end

		shareRequests[sender] = nil
		MoveAny:ERR("[ShareProfile] no answer from " .. sender .. ".")
	end, "WatchShareRequest")
end

local function RequestSharedProfile(player, name)
	if player == GetSharePlayerName() then
		local text = MoveAny:EncodeProfileString(name)
		if text then ShowImportProfile(name, text) end
		return
	end

	if shareRequests[player] then
		MoveAny:MSG("[ShareProfile] already waiting for " .. player .. ".")
		return
	end

	local request = {
		name = name,
		time = GetTime()
	}

	shareRequests[player] = request
	if not SendShareMessage("R\t" .. name .. "\t" .. tostring(MoveAny:GetVersion()), player) then
		shareRequests[player] = nil
		MoveAny:ERR("[ShareProfile] can't reach " .. player .. ".")
		return
	end

	MoveAny:MSG("[ShareProfile] requesting \"" .. name .. "\" from " .. player .. " ...")
	WatchShareRequest(player, request)
end

local function OnShareMessage(prefix, message, channel, sender)
	if MoveAny:IsSecret(prefix) or MoveAny:IsSecret(message) or MoveAny:IsSecret(channel) or MoveAny:IsSecret(sender) then return end
	if prefix ~= SHARE_PREFIX or channel ~= "WHISPER" or type(message) ~= "string" then return end
	sender = NormalizeShareName(sender)
	if sender == nil then return end
	local cmd, rest = string.match(message, "^(%a)\t(.*)$")
	if cmd == "R" then
		local name, version = string.match(rest, "^(.*)\t([^\t]*)$")
		if name == nil then name = rest end
		if version ~= MoveAny:GetVersion() then
			SendShareMessage("V\t" .. tostring(MoveAny:GetVersion()), sender)
			return
		end

		SendShareProfile(sender, name)
		return
	end

	local request = shareRequests[sender]
	if request == nil then return end
	if cmd == "N" then
		shareRequests[sender] = nil
		MoveAny:ERR("[ShareProfile] \"" .. request.name .. "\" is not shared by " .. sender .. " anymore.")
	elseif cmd == "V" then
		shareRequests[sender] = nil
		MoveAny:ERR(MoveAny:GetProfileVersionError("VERSION", string.match(rest, "^[%d%.]+$")))
	elseif cmd == "H" then
		local total = tonumber(rest)
		if total == nil or total < 1 or total > 1000 then
			shareRequests[sender] = nil
			return
		end

		request.total = total
		request.parts = {}
		request.count = 0
		request.time = GetTime()
	elseif cmd == "D" and request.total then
		local index, data = string.match(rest, "^(%d+)\t(.+)$")
		index = tonumber(index)
		if index == nil or index < 1 or index > request.total then return end
		if request.parts[index] == nil then request.count = request.count + 1 end
		request.parts[index] = data
		request.time = GetTime()
		if request.count < request.total then return end
		shareRequests[sender] = nil
		local text = table.concat(request.parts)
		local eleTab, reason, version = MoveAny:DecodeProfileString(text)
		if eleTab == nil then
			MoveAny:ERR(MoveAny:GetProfileVersionError(reason, version) or ("[ShareProfile] received an invalid profile from " .. sender .. "."))
			return
		end

		ShowImportProfile(request.name, text)
	end
end

local function ShareChatFilter(chatFrame, event, msg, ...)
	if MoveAny:IsSecret(msg) or type(msg) ~= "string" then return false end
	if not string.find(msg, "[MoveAny: ", 1, true) then return false end
	local newMsg = string.gsub(msg, SHARE_PATTERN, function(player, name) return "|H" .. SHARE_LINK .. "|h|cFF3FC7EB[MoveAny: " .. player .. " - " .. name .. "]|r|h" end)
	if newMsg == msg then return false end
	return false, newMsg, ...
end

local function OnShareLink(link, text)
	if MoveAny:IsSecret(link) or MoveAny:IsSecret(text) then return end
	if link ~= SHARE_LINK or type(text) ~= "string" then return end
	local player, name = string.match(text, SHARE_PATTERN)
	if player == nil then return end
	if IsShiftKeyDown() then
		local editBox = GetCurrentKeyBoardFocus()
		if editBox then editBox:Insert("[MoveAny: " .. player .. " - " .. name .. "]") end
		return
	end

	RequestSharedProfile(player, name)
end

function MoveAny:InitProfileShare()
	if shareInit or not MoveAny:CanEncodeProfiles() or C_ChatInfo == nil or C_ChatInfo.SendAddonMessage == nil or C_ChatInfo.RegisterAddonMessagePrefix == nil then return end
	shareInit = true
	C_ChatInfo.RegisterAddonMessagePrefix(SHARE_PREFIX)
	local addFilter = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
	if type(addFilter) == "function" then
		for _, event in ipairs(shareChatEvents) do
			addFilter(event, ShareChatFilter)
		end
	end

	hooksecurefunc("SetItemRef", OnShareLink)
	local frame = CreateFrame("Frame")
	MoveAny:RegisterEvent(frame, "CHAT_MSG_ADDON")
	MoveAny:OnEvent(frame, function(sel, event, ...) OnShareMessage(...) end, "InitProfileShare")
end

function MoveAny:ShowProfiles()
	if MAProfiles == nil then
		MAProfiles = MoveAny:CreateUIWindow({
			["name"] = "MAProfiles",
			["parent"] = MoveAny:GetMainPanel(),
			["pTab"] = {"CENTER", MoveAny:GetMainPanel(), "CENTER", 0, 0},
			["width"] = psw,
			["height"] = sh,
			["minWidth"] = psw,
			["minHeight"] = 200,
			["maxWidth"] = psw + 200,
			["maxHeight"] = GetScreenHeight(),
			["title"] = format("|T%s:16:16:0:0|t Move|rAny|r - %s", MoveAny:GetAddonIcon(), MoveAny:Trans("LID_PROFILES")),
			["design"] = MoveAny.GetDesign and MoveAny:GetDesign() or nil,
			["sideTabs"] = false,
			["blizzOptions"] = false,
			["footerVersion"] = false,
			["languageButton"] = false,
			["showVersion"] = false,
			["onMove"] = function(p1, p3, p4, p5) MoveAny:SetElePoint("MALock", p1, nil, p3, MoveAny:Snap(p4), MoveAny:Snap(p5)) end,
			["onClose"] = function()
				MoveAny:SetEnabled("MAPROFILES", false)
				MAProfiles:Hide()
				MoveAny:Unlock()
				MoveAny:ShowMALock()
			end,
		})

		MAProfiles:SetFrameStrata("FULLSCREEN")
		MAProfiles:SetFrameLevel(999)
		if MAProfiles.CloseButton then MAProfiles.CloseButton:SetFrameLevel(MAProfiles:GetFrameLevel() + 510) end
		MAProfiles:AddHeader({
			["height"] = 24
		})

		MAProfiles:AddFooter({
			["height"] = 24
		})

		MoveAny:After(0, function()
			if MAProfiles and MAProfiles:GetHeight() > GetScreenHeight() then MAProfiles:SetHeight(GetScreenHeight()) end
		end, "ShowProfiles")

		MAProfiles.DISCORD = CreateFrame("EditBox", "MAProfiles" .. ".DISCORD", MAProfiles.footer, "InputBoxTemplate")
		MAProfiles.DISCORD:SetText("discord.gg/qxpK6PKYAD")
		MAProfiles.DISCORD:SetSize(160, 24)
		MAProfiles.DISCORD:SetPoint("RIGHT", MAProfiles.footer, "RIGHT", -8, 0)
		MAProfiles.DISCORD:SetAutoFocus(false)
		if MAProfiles.SkinEditBox then MAProfiles:SkinEditBox(MAProfiles.DISCORD, false) end
		MAProfiles.SC = MAProfiles.content
		MAProfiles.SF = MAProfiles.scrollFrame
		MAProfiles.rowCount = 0
		MAProfiles.profileRows = {}
		function MAProfiles:Layout()
			if self.SC and self.SF then
				self.SC:SetWidth(math.max(1, self.SF:GetWidth()))
				self.SC:SetHeight(math.max(1, (self.rowCount or 0) * 40))
			end

			self:UpdateScroll()
		end

		MAProfiles.SC:SetWidth(math.max(1, MAProfiles.SF:GetWidth()))
		MAProfiles.SF:HookScript("OnSizeChanged", function(sel) MAProfiles.SC:SetWidth(math.max(1, sel:GetWidth())) end)
		MAProfiles.AddProfile = MoveAny:CreateButton("MAProfiles_AddProfile", MAProfiles.header)
		MAProfiles.AddProfile:SetPoint("LEFT", MAProfiles.header, "LEFT", 0, 0)
		MAProfiles.AddProfile:SetSize(160, 24)
		MAProfiles.AddProfile:SetText(MoveAny:Trans("LID_ADDPROFILE"))
		if MAProfiles.SkinButton then MAProfiles:SkinButton(MAProfiles.AddProfile) end
		MAProfiles.AddProfile:SetScript("OnClick", function()
			if MAAddProfile == nil then
				MAAddProfile = MoveAny:CreateUIWindow({
					["name"] = "MAAddProfile",
					["parent"] = MoveAny:GetMainPanel(),
					["pTab"] = {"CENTER", MoveAny:GetMainPanel(), "CENTER", 0, 0},
					["width"] = 300,
					["height"] = 148,
					["resizable"] = false,
					["title"] = MoveAny:Trans("LID_ADDPROFILE"),
					["design"] = MoveAny.GetDesign and MoveAny:GetDesign() or nil,
					["sideTabs"] = false,
					["blizzOptions"] = false,
					["footerVersion"] = false,
					["languageButton"] = false,
					["showVersion"] = false,
					["onClose"] = function(sel) sel:Hide() end,
				})

				MAAddProfile:SetFrameStrata("FULLSCREEN")
				MAAddProfile:SetFrameLevel(1010)
				if MAAddProfile.CloseButton then MAAddProfile.CloseButton:SetFrameLevel(MAAddProfile:GetFrameLevel() + 510) end
				HideWindowScroll(MAAddProfile, "MAAddProfile")
				MAAddProfile.name = "NEW"
				MAAddProfile.inheritFrom = ""
				MAAddProfile.Name = CreateFrame("EditBox", "MAAddProfile_Search", MAAddProfile, "InputBoxTemplate")
				MAAddProfile.Name:SetPoint("TOPLEFT", MAAddProfile, "TOPLEFT", 14, -38)
				MAAddProfile.Name:SetSize(300 - 28, 24)
				MAAddProfile.Name:SetAutoFocus(false)
				MAAddProfile.Name:SetText(MAAddProfile.name)
				MAAddProfile.Name:SetScript("OnTextChanged", function(sel, text) MAAddProfile.name = MAAddProfile.Name:GetText() end)
				if MAAddProfile.SkinEditBox then MAAddProfile:SkinEditBox(MAAddProfile.Name, false) end
				local profileNames = {}
				tinsert(profileNames, "")
				for name, tab in pairs(MoveAny:GetProfiles()) do
					tinsert(profileNames, name)
				end

				local sliderProfiles = nil
				if true then
					if DoesTemplateExist and DoesTemplateExist("MinimalSliderTemplate") then
						sliderProfiles = CreateFrame("Slider", nil, MAAddProfile, "MinimalSliderTemplate")
					elseif DoesTemplateExist and DoesTemplateExist("UISliderTemplate") then
						sliderProfiles = CreateFrame("Slider", nil, MAAddProfile, "UISliderTemplate")
					else
						sliderProfiles = CreateFrame("Slider", nil, MAAddProfile, "OptionsSliderTemplate")
					end

					sliderProfiles:SetSize(MAAddProfile:GetWidth() - 24, 16)
					sliderProfiles:SetPoint("TOPLEFT", MAAddProfile, "TOPLEFT", 12, -88)
					if sliderProfiles.Low == nil then
						sliderProfiles.Low = sliderProfiles:CreateFontString(nil, nil, "GameFontNormal")
						sliderProfiles.Low:SetPoint("BOTTOMLEFT", sliderProfiles, "BOTTOMLEFT", 0, -12)
						MoveAny:SetFontSize(sliderProfiles.Low, 10, "THINOUTLINE")
						sliderProfiles.Low:SetTextColor(1, 1, 1)
					end

					if sliderProfiles.High == nil then
						sliderProfiles.High = sliderProfiles:CreateFontString(nil, nil, "GameFontNormal")
						sliderProfiles.High:SetPoint("BOTTOMRIGHT", sliderProfiles, "BOTTOMRIGHT", 0, -12)
						MoveAny:SetFontSize(sliderProfiles.High, 10, "THINOUTLINE")
						sliderProfiles.High:SetTextColor(1, 1, 1)
					end

					if sliderProfiles.Text == nil then
						sliderProfiles.Text = sliderProfiles:CreateFontString(nil, nil, "GameFontNormal")
						sliderProfiles.Text:SetPoint("TOP", sliderProfiles, "TOP", 0, 16)
						MoveAny:SetFontSize(sliderProfiles.Text, 12, "THINOUTLINE")
						sliderProfiles.Text:SetTextColor(1, 1, 1)
					end

					sliderProfiles.Low:SetText("")
					sliderProfiles.High:SetText("")
					sliderProfiles.Text:SetText(MoveAny:Trans("LID_INHERITFROM") .. ": " .. MAAddProfile.inheritFrom)
					sliderProfiles:SetMinMaxValues(1, #profileNames)
					sliderProfiles:SetObeyStepOnDrag(true)
					sliderProfiles:SetValueStep(1)
					sliderProfiles:SetValue(1)
					sliderProfiles:SetScript("OnValueChanged", function(sel, val)
						val = tonumber(string.format("%" .. 0 .. "f", val))
						local value = profileNames[val]
						if value and value ~= MAAddProfile.inheritFrom then
							MAAddProfile.inheritFrom = value
							sel.Text:SetText(MoveAny:Trans("LID_INHERITFROM") .. ": " .. value)
						end
					end)
					if MAAddProfile.SkinSlider then MAAddProfile:SkinSlider(sliderProfiles) end
				end

				MAAddProfile.AddProfile = MoveAny:CreateReloadButton("MAAddProfile_Profiles", MAAddProfile)
				MAAddProfile.AddProfile:SetPoint("BOTTOMLEFT", MAAddProfile, "BOTTOMLEFT", 12, 10)
				MAAddProfile.AddProfile:SetSize(160, 24)
				MAAddProfile.AddProfile:SetText(MoveAny:Trans("LID_ADD"))
				if MAAddProfile.SkinButton then MAAddProfile:SkinButton(MAAddProfile.AddProfile) end
				MAAddProfile.AddProfile:SetScript("PreClick", function() MoveAny:AddProfile(MAAddProfile.name, MAAddProfile.inheritFrom) end)
				local origAddApply = MAAddProfile.ApplyDesign
				function MAAddProfile:ApplyDesign()
					origAddApply(self)
					local p = MoveAny.UI and MoveAny.UI:GetPalette(self) or nil
					if p and sliderProfiles then
						if sliderProfiles.Text and (p.labelText or p.text) then sliderProfiles.Text:SetTextColor(unpack(p.labelText or p.text)) end
						if sliderProfiles.Low and p.muted then sliderProfiles.Low:SetTextColor(unpack(p.muted)) end
						if sliderProfiles.High and p.muted then sliderProfiles.High:SetTextColor(unpack(p.muted)) end
					end
				end

				MAAddProfile:ApplyDesign()
			end

			MAAddProfile:Show()
		end)

		if MoveAny:CanEncodeProfiles() then
			MAProfiles.ImportProfile = MoveAny:CreateButton("MAProfiles_ImportProfile", MAProfiles.header)
			MAProfiles.ImportProfile:SetPoint("LEFT", MAProfiles.AddProfile, "RIGHT", br, 0)
			MAProfiles.ImportProfile:SetSize(160, 24)
			MAProfiles.ImportProfile:SetText(MoveAny:Trans("LID_IMPORT"))
			if MAProfiles.SkinButton then MAProfiles:SkinButton(MAProfiles.ImportProfile) end
			MAProfiles.ImportProfile:SetScript("OnClick", function() ShowImportProfile() end)
		end

		MAProfiles.back = MoveAny:CreateButton("MAProfiles_Back", MAProfiles.footer)
		MAProfiles.back:SetSize(120, 24)
		MAProfiles.back:SetPoint("LEFT", MAProfiles.footer, "LEFT", 0, 0)
		MAProfiles.back:SetText(BACK)
		if MAProfiles.SkinButton then MAProfiles:SkinButton(MAProfiles.back) end
		MAProfiles.back:SetScript("OnClick", function()
			MoveAny:SetEnabled("MAPROFILES", false)
			MAProfiles:Hide()
			MoveAny:Unlock()
			MoveAny:ShowMALock()
		end)

		local index = 0
		for name, tab in pairs(MoveAny:GetProfiles()) do
			local row = CreateFrame("Frame", nil, MAProfiles.SC)
			row:SetPoint("TOPLEFT", MAProfiles.SC, "TOPLEFT", 0, -index * 40)
			row:SetPoint("TOPRIGHT", MAProfiles.SC, "TOPRIGHT", -4, -index * 40)
			row:SetHeight(40)
			row.buttons = {}
			row.columnCount = MoveAny:CanEncodeProfiles() and 5 or 3
			local background = row:CreateTexture(nil, "BACKGROUND")
			background:SetAllPoints(row)
			row.bg = background
			row.isCurrent = name == MoveAny:GetCP()
			row.rowIndex = index
			tinsert(MAProfiles.profileRows, row)
			local btn = MoveAny:CreateReloadButton(nil, row)
			row.buttons[1] = btn
			btn:SetSize(160, 24)
			btn:SetText(name)
			if MAProfiles.SkinButton then MAProfiles:SkinButton(btn) end
			btn:SetScript("PreClick", function() MoveAny:SetCP(name) end)
			if MoveAny:CanEncodeProfiles() then
				local btnExport = MoveAny:CreateButton(nil, row)
				row.buttons[2] = btnExport
				btnExport:SetSize(100, 24)
				btnExport:SetText(MoveAny:Trans("LID_EXPORT"))
				if MAProfiles.SkinButton then MAProfiles:SkinButton(btnExport) end
				btnExport:SetScript("OnClick", function() ShowExportProfile(name) end)
				local btnShare = MoveAny:CreateButton(nil, row)
				row.buttons[3] = btnShare
				btnShare:SetSize(100, 24)
				btnShare:SetText(MoveAny:Trans("LID_SHARE"))
				if MAProfiles.SkinButton then MAProfiles:SkinButton(btnShare) end
				btnShare:SetScript("OnClick", function() ShareProfile(name) end)
			end

			if name ~= "DEFAULT" then
				local btnRen = MoveAny:CreateButton(nil, row)
				row.buttons[row.columnCount - 1] = btnRen
				btnRen:SetSize(100, 24)
				btnRen:SetText(MoveAny:Trans("LID_RENAME"))
				if MAProfiles.SkinButton then MAProfiles:SkinButton(btnRen) end
				btnRen:SetScript("OnClick", function()
					if MARenameProfile == nil then
						MARenameProfile = MoveAny:CreateUIWindow({
							["name"] = "MARenameProfile",
							["parent"] = MoveAny:GetMainPanel(),
							["pTab"] = {"CENTER", MoveAny:GetMainPanel(), "CENTER", 0, 0},
							["width"] = 300,
							["height"] = 116,
							["resizable"] = false,
							["title"] = MoveAny:Trans("LID_RENAME"),
							["design"] = MoveAny.GetDesign and MoveAny:GetDesign() or nil,
							["sideTabs"] = false,
							["blizzOptions"] = false,
							["footerVersion"] = false,
							["languageButton"] = false,
							["showVersion"] = false,
							["onClose"] = function(sel) sel:Hide() end,
						})

						MARenameProfile:SetFrameStrata("FULLSCREEN")
						MARenameProfile:SetFrameLevel(1010)
						if MARenameProfile.CloseButton then MARenameProfile.CloseButton:SetFrameLevel(MARenameProfile:GetFrameLevel() + 510) end
						HideWindowScroll(MARenameProfile, "MARenameProfile")
						MARenameProfile.Name = CreateFrame("EditBox", "MARenameProfile_Search", MARenameProfile, "InputBoxTemplate")
						MARenameProfile.Name:SetPoint("TOPLEFT", MARenameProfile, "TOPLEFT", 14, -38)
						MARenameProfile.Name:SetSize(300 - 28, 24)
						MARenameProfile.Name:SetAutoFocus(false)
						if MARenameProfile.SkinEditBox then MARenameProfile:SkinEditBox(MARenameProfile.Name, false) end
						MARenameProfile.Name:SetScript("OnTextChanged", function()
							MARenameProfile.name = MARenameProfile.Name:GetText()
							local profiles = MoveAny:GetProfiles()
							local valid = MARenameProfile.oldname ~= MARenameProfile.name and profiles[MARenameProfile.name] == nil and profiles[MARenameProfile.oldname] ~= nil
							MoveAny:SetReloadAction(MARenameProfile.RenameProfile, valid)
						end)

						MARenameProfile.RenameProfile = MoveAny:CreateReloadButton("MARenameProfile_Profiles", MARenameProfile, false)
						MARenameProfile.RenameProfile:SetPoint("BOTTOMLEFT", MARenameProfile, "BOTTOMLEFT", 12, 10)
						MARenameProfile.RenameProfile:SetSize(160, 24)
						MARenameProfile.RenameProfile:SetText(MoveAny:Trans("LID_RENAME"))
						if MARenameProfile.SkinButton then MARenameProfile:SkinButton(MARenameProfile.RenameProfile) end
						MARenameProfile.RenameProfile:SetScript("PreClick", function()
							if MARenameProfile.oldname ~= MARenameProfile.name then
								MoveAny:RenameProfile(MARenameProfile.oldname, MARenameProfile.name)
							else
								MoveAny:ERR("[RENAME PROFILE] New name is same as old name.")
							end
						end)

						MARenameProfile:ApplyDesign()
					end

					MARenameProfile.oldname = name
					MARenameProfile.name = name
					MARenameProfile.Name:SetText(name)
					MARenameProfile:Show()
				end)
			end

			if name ~= "DEFAULT" then
				local btnRem = MoveAny:CreateReloadButton(nil, row)
				row.buttons[row.columnCount] = btnRem
				btnRem:SetSize(100, 24)
				btnRem:SetText(MoveAny:Trans("LID_REMOVE"))
				if MAProfiles.SkinButton then MAProfiles:SkinButton(btnRem) end
				btnRem:SetScript("PreClick", function() MoveAny:RemoveProfile(name) end)
			end

			local function LayoutProfileRow()
				local count = row.columnCount
				local width = math.max(1, (row:GetWidth() - 160 - (count + 1) * 6) / math.max(1, count - 1))
				for i, button in pairs(row.buttons) do
					local buttonWidth = i == 1 and 160 or width
					button:ClearAllPoints()
					local x = i == 1 and 6 or 172 + (i - 2) * (width + 6)
					button:SetPoint("LEFT", row, "LEFT", x, 0)
					button:SetSize(buttonWidth, 24)
				end
			end

			row:HookScript("OnSizeChanged", LayoutProfileRow)
			LayoutProfileRow()
			index = index + 1
		end

		MAProfiles.rowCount = index
		local origProfilesApply = MAProfiles.ApplyDesign
		function MAProfiles:ApplyDesign()
			origProfilesApply(self)
			local p = MoveAny.UI and MoveAny.UI:GetPalette(self) or nil
			for _, row in ipairs(self.profileRows or {}) do
				if row.bg then
					if row.isCurrent then
						local col = p and p.cardSelected or {0.08, 0.3, 0.12, 0.85}
						row.bg:SetColorTexture(unpack(col))
					elseif row.rowIndex % 2 == 0 then
						local col = p and p.rowEven or {0.12, 0.12, 0.12, 0.85}
						row.bg:SetColorTexture(unpack(col))
					else
						local col = p and p.rowOdd or {0.19, 0.19, 0.19, 0.85}
						row.bg:SetColorTexture(unpack(col))
					end
				end
			end
		end

		MAProfiles:ApplyDesign()
		MAProfiles:Layout()
		MAProfiles:HookScript("OnSizeChanged", function(sel) sel:UpdateBodyLayout() end)
		local dbp1, _, dbp3, dbp4, dbp5 = MoveAny:GetElePoint("MALock")
		if dbp1 and dbp3 then
			MAProfiles:ClearAllPoints()
			MAProfiles:SetPoint(dbp1, MoveAny:GetMainPanel(), dbp3, dbp4, dbp5)
		end
	end

	MAProfiles:Show()
end

local hookedRep = false
local hookedRepStatus = false
function MoveAny:PlayerLogin()
	local function MAGetLockText()
		if MoveAny:IsEnabled("LOCKWINDOWS", false) then return MoveAny:Trans("LID_UNLOCKWINDOWS") end
		return MoveAny:Trans("LID_LOCKWINDOWS")
	end

	MoveAny:SetVersion()
	if MoveAny.GetVersion ~= nil and MoveAny:GetVersion() ~= nil and MoveAny.Trans ~= nil then
		MoveAny:CreateMinimapButton({
			["name"] = "MoveAny",
			["icon"] = MoveAny:GetAddonIcon(),
			["dbtab"] = MATAB,
			["vTT"] = UpdateMinimapTooltip(),
			["vTTUpdate"] = function(sel, tt)
				tt:AddDoubleLine(MoveAny:Trans("LID_MIDDLECLICK"), MAGetLockText())
				return false
			end,
			["funcL"] = function() MoveAny:ToggleMALock() end,
			["funcR"] = function() MoveAny:ToggleMALock() end,
			["funcSR"] = function()
				MoveAny:SetEnabled("SHOWMINIMAPBUTTON", false)
				MoveAny:HideMMBtn("MoveAny")
			end,
			["funcM"] = function()
				MoveAny:SetEnabled("LOCKWINDOWS", not MoveAny:IsEnabled("LOCKWINDOWS", false))
				if MoveAny:IsEnabled("LOCKWINDOWS", false) then
					MoveAny:MSG(MoveAny:Trans("LID_WINDOWSARENOWLOCKED"))
				else
					MoveAny:MSG(MoveAny:Trans("LID_WINDOWSARENOWUNLOCKED"))
				end
			end,
			["dbkey"] = "SHOWMINIMAPBUTTON",
			["addoncompEnabled"] = MoveAny:GV(MATAB, "ADDONCOMPARTMENT", true)
		})
	end

	MoveAny:InitActionBarLayouts()
	MoveAny:InitMinimapButtonBag()
	if MoveAny.AnyActionbarEnabled and MoveAny:AnyActionbarEnabled() then
		MoveAny:CustomBars()
		for i, bar in pairs(MoveAny:GetAllActionBars()) do
			MoveAny:UpdateActionBar(bar, "PlayerLogin")
		end
	end
end

function MoveAny:IsEnabledBartender4(element)
	if not MoveAny:IsAddOnLoaded("Bartender4") then return false end
	local name, realm = UnitName("player")
	if realm == nil then realm = GetRealmName() end
	if Bartender4DB == nil then return false end
	if Bartender4DB["namespaces"] == nil then return false end
	if Bartender4DB["namespaces"][element] == nil then return false end
	if Bartender4DB["namespaces"][element]["profiles"] == nil then return false end
	if Bartender4DB["namespaces"][element]["profiles"][name .. " - " .. realm] == nil then return false end
	if Bartender4DB["namespaces"][element]["profiles"][name .. " - " .. realm].enabled ~= nil then
		return Bartender4DB["namespaces"][element]["profiles"][name .. " - " .. realm].enabled
	else
		return false
	end
end

function MoveAny:UpdateCompactRaidFrameManagerPoint(sel)
	local holder = _G["MACompactRaidFrameManager"]
	if not sel or not holder or ma_crfmsetpoint[sel] then return end
	ma_crfmsetpoint[sel] = true
	if not (InCombatLockdown() and sel.IsProtected and sel:IsProtected()) then
		sel:SetMovable(true)
		if sel.SetUserPlaced and sel:IsMovable() then sel:SetUserPlaced(false) end
	end

	if sel.collapsed == false then
		MoveAny:SetPoint(sel, "LEFT", holder, "LEFT", 0, 0)
	else
		MoveAny:SetPoint(sel, "RIGHT", holder, "RIGHT", 0, 0)
	end

	ma_crfmsetpoint[sel] = false
end

function MoveAny:InitCompactRaidFrameManager()
	if not CompactRaidFrameManager or not MoveAny:IsEnabled("COMPACTRAIDFRAMEMANAGER", false) then return end
	local MACompactRaidFrameManager = _G["MACompactRaidFrameManager"] or CreateFrame("Frame", "MACompactRaidFrameManager", MoveAny:GetMainPanel())
	MACompactRaidFrameManager:Show()
	local tabWidth = CompactRaidFrameManager.toggleButtonForward and 22 or 20
	local _, rsh = CompactRaidFrameManager:GetSize()
	if not MoveAny:CanAccessValues(rsh) or type(rsh) ~= "number" or rsh < 10 then rsh = 135 end
	MACompactRaidFrameManager:SetSize(tabWidth, rsh)
	MACompactRaidFrameManager:SetPoint("TOPLEFT", MoveAny:GetMainPanel(), "TOPLEFT", 0, -250)
	hooksecurefunc(CompactRaidFrameManager, "SetPoint", function(sel)
		MoveAny:UpdateCompactRaidFrameManagerPoint(sel)
	end)

	if CompactRaidFrameManager_Expand then
		hooksecurefunc("CompactRaidFrameManager_Expand", function()
			MoveAny:UpdateCompactRaidFrameManagerPoint(CompactRaidFrameManager)
		end)
	end

	if CompactRaidFrameManager_Collapse then
		hooksecurefunc("CompactRaidFrameManager_Collapse", function()
			MoveAny:UpdateCompactRaidFrameManagerPoint(CompactRaidFrameManager)
		end)
	end

	MoveAny:UpdateCompactRaidFrameManagerPoint(CompactRaidFrameManager)
	hooksecurefunc(MACompactRaidFrameManager, "SetParent", function(sel, parent)
		if parent ~= MoveAny:GetHidden() then return end
		CompactRaidFrameManager:SetAlpha(0)
		MoveAny:ForeachChildren(CompactRaidFrameManager, function(child)
			if MoveAny:GetWoWBuild() ~= "RETAIL" and MoveAny:CanModify(child) then child:SetParent(MoveAny:GetHidden()) end
			if child ~= CompactRaidFrameManagerBg and child ~= CompactRaidFrameManagerBorderRight and child ~= CompactRaidFrameManagerToggleButton and child ~= CompactRaidFrameManagerToggleButtonForward and child ~= CompactRaidFrameManagerToggleButtonBack then child:SetIgnoreParentAlpha(true) end
		end, "MACompactRaidFrameManager")
	end)

	hooksecurefunc(CompactRaidFrameManager, "SetParent", function(sel) if MoveAny:CanModify(sel) then sel:SetFrameStrata("LOW") end end)
	MoveAny:RegisterWidget({
		["name"] = "MACompactRaidFrameManager",
		["lstr"] = "LID_COMPACTRAIDFRAMEMANAGER",
		["onRelease"] = function()
			if InCombatLockdown() and CompactRaidFrameManager.IsProtected and CompactRaidFrameManager:IsProtected() then return end
			if CompactRaidFrameManager.collapsed == false and CompactRaidFrameManager_Expand then
				CompactRaidFrameManager_Expand(CompactRaidFrameManager)
			elseif CompactRaidFrameManager_Collapse then
				CompactRaidFrameManager_Collapse(CompactRaidFrameManager)
			end
		end
	})
end

local GLFs = {
	frames = setmetatable({}, {__mode = "k"}),
}

function MoveAny:InitGLF(glf, x)
	if not glf then return end
	if glf == GroupLootContainer then return end
	if glf == BonusRollFrame then return end
	if glf.CurrentCountFrame ~= nil then return end
	local loader = MoveAny.currentElementLoader
	local gen = loader and loader.gen or 0
	if GLFs.hookGen ~= gen then
		GLFs.hookGen = gen
		wipe(GLFs.frames)
		hooksecurefunc(GroupLootContainer, "SetScale", function(sel, scale)
			if InCombatLockdown() and sel:IsProtected() then return end
			if type(scale) ~= "number" then return end
			for frame in pairs(GLFs.frames) do
				if not (InCombatLockdown() and frame.IsProtected and frame:IsProtected()) then frame:SetScale(scale) end
			end
		end)

		hooksecurefunc(GroupLootContainer, "SetAlpha", function(sel, alpha)
			for frame in pairs(GLFs.frames) do
				frame:SetAlpha(alpha)
			end
		end)
	end

	if GLFs.frames[glf] then return end
	GLFs.frames[glf] = true
	if not (InCombatLockdown() and glf.IsProtected and glf:IsProtected()) then glf:SetScale(GroupLootContainer:GetScale()) end
	glf:SetAlpha(GroupLootContainer:GetAlpha())
end

local minimapDragOffset = 10
local minimapDragRotationBase = math.rad(225)
local minimapDragFrames = {}
local minimapDragOffsets = {}
local minimapDragRotations = {}
local minimapDragAngles = {}
local minimapDragTextureHooks = {}
local minimapDragRotationPointX = 0.48
local minimapDragRotationPointY = 0.5
local minimapDragRotationPoint = nil
local minimapDragRotating = false
local minimapDragHooked = false
local function GetMinimapDragCenter()
	if not Minimap then return end
	local mx, my = Minimap:GetCenter()
	local ms = Minimap:GetEffectiveScale()
	if not MoveAny:CanAccessValues(mx, my, ms) or not mx or not my or not ms or ms <= 0 then return end
	return mx * ms, my * ms, ms
end

local minimapDragShapes = {
	["ROUND"] = {true, true, true, true},
	["SQUARE"] = {false, false, false, false},
	["CORNER-TOPLEFT"] = {false, false, false, true},
	["CORNER-TOPRIGHT"] = {false, false, true, false},
	["CORNER-BOTTOMLEFT"] = {false, true, false, false},
	["CORNER-BOTTOMRIGHT"] = {true, false, false, false},
	["SIDE-LEFT"] = {false, true, false, true},
	["SIDE-RIGHT"] = {true, false, true, false},
	["SIDE-TOP"] = {false, false, true, true},
	["SIDE-BOTTOM"] = {true, true, false, false},
	["TRICORNER-TOPLEFT"] = {false, true, true, true},
	["TRICORNER-TOPRIGHT"] = {true, false, true, true},
	["TRICORNER-BOTTOMLEFT"] = {true, true, false, true},
	["TRICORNER-BOTTOMRIGHT"] = {true, true, true, false},
}

local function GetMinimapDragShape()
	if type(GetMinimapShape) ~= "function" then return minimapDragShapes["ROUND"] end
	local ok, shape = pcall(GetMinimapShape)
	if not ok then return minimapDragShapes["ROUND"] end
	return minimapDragShapes[shape] or minimapDragShapes["ROUND"]
end

local function GetMinimapDragPos(angle, w, h)
	local cx, cy = math.cos(angle), math.sin(angle)
	local q = 1
	if cx < 0 then q = q + 1 end
	if cy > 0 then q = q + 2 end
	if GetMinimapDragShape()[q] then return cx * w, cy * h end
	local ax, ay = math.abs(cx), math.abs(cy)
	local s = nil
	if ax > 0.0001 then s = w / ax end
	if ay > 0.0001 then
		local sy = h / ay
		if not s or sy < s then s = sy end
	end

	if not s then return cx * w, cy * h end
	return cx * s, cy * s
end

local function GetMinimapDragBlock(frame, radius)
	if MoveAny:GetWoWBuild() == "RETAIL" then return end
	if not GameTimeFrame or not GameTimeFrame:IsShown() or frame == GameTimeFrame then return end
	if not radius or radius <= 0 then return end
	local mx, my = GetMinimapDragCenter()
	if not mx then return end
	local gx, gy = GameTimeFrame:GetCenter()
	local gs = GameTimeFrame:GetEffectiveScale()
	local gw, fw, fs = GameTimeFrame:GetWidth(), frame:GetWidth(), frame:GetEffectiveScale()
	if not MoveAny:CanAccessValues(gx, gy, gs, gw, fw, fs) or not gx or not gy or not gs or gs <= 0 or not gw or not fw or not fs then return end
	local arc = (gw * gs + fw * fs) / 2 / radius
	return math.atan2(gy * gs - my, gx * gs - mx), arc
end

local UpdateMinimapDragRotation
local function RotateMinimapDragRegions(frame, rot, ...)
	for i = 1, select("#", ...) do
		local reg = select(i, ...)
		local rw, rh = reg:GetWidth(), reg:GetHeight()
		if reg.GetObjectType and reg:GetObjectType() == "Texture" and reg.SetRotation and MoveAny:CanAccessValues(rw, rh) and rw and rh and math.abs(rw - rh) < 1 then
			if not minimapDragTextureHooks[reg] then
				minimapDragTextureHooks[reg] = true
				if reg.SetAtlas then hooksecurefunc(reg, "SetAtlas", function() UpdateMinimapDragRotation(frame) end) end
				if reg.SetTexture then hooksecurefunc(reg, "SetTexture", function() UpdateMinimapDragRotation(frame) end) end
			end

			if minimapDragRotationPoint then
				reg:SetRotation(rot, minimapDragRotationPoint)
			else
				reg:SetRotation(rot)
			end
		end
	end
end

UpdateMinimapDragRotation = function(frame)
	if not minimapDragRotations[frame] or minimapDragRotating then return end
	minimapDragRotating = true
	if not minimapDragRotationPoint and CreateVector2D then minimapDragRotationPoint = CreateVector2D(minimapDragRotationPointX, minimapDragRotationPointY) end
	local rot = (minimapDragAngles[frame] or minimapDragRotationBase) - minimapDragRotationBase
	RotateMinimapDragRegions(frame, rot, frame:GetRegions())
	minimapDragRotating = false
end

function MoveAny:SetMinimapDragAngle(frame, angle)
	if not frame or not MoveAny:CanModify(frame) then return end
	local _, _, ms = GetMinimapDragCenter()
	if not ms then return end
	local fs = frame:GetEffectiveScale()
	local mw, mh = Minimap:GetWidth(), Minimap:GetHeight()
	if not MoveAny:CanAccessValues(fs, mw, mh, angle) or not fs or fs <= 0 or not mw or not mh then return end
	local off = minimapDragOffsets[frame] or minimapDragOffset
	local w = (mw / 2 + off) * ms
	local h = (mh / 2 + off) * ms
	local ba, arc = GetMinimapDragBlock(frame, w)
	if ba then
		local diff = math.atan2(math.sin(angle - ba), math.cos(angle - ba))
		if math.abs(diff) < arc then
			if diff < 0 then
				angle = ba - arc
			else
				angle = ba + arc
			end
		end
	end

	local px, py = GetMinimapDragPos(angle, w, h)
	px = px / fs
	py = py / fs
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", Minimap, "CENTER", px, py)
	minimapDragAngles[frame] = angle
	UpdateMinimapDragRotation(frame)
end

function MoveAny:UpdateMinimapDrag(frame)
	if not frame then return end
	local mx, my = GetMinimapDragCenter()
	if not mx then return end
	local cx, cy = GetCursorPosition()
	MoveAny:SetMinimapDragAngle(frame, math.atan2(cy - my, cx - mx))
end

function MoveAny:ClampMinimapDrag(frame)
	if not frame then return end
	local mx, my = GetMinimapDragCenter()
	if not mx then return end
	local fx, fy = frame:GetCenter()
	local fs = frame:GetEffectiveScale()
	if not MoveAny:CanAccessValues(fx, fy, fs) or not fx or not fy or not fs or fs <= 0 then return end
	MoveAny:SetMinimapDragAngle(frame, minimapDragAngles[frame] or math.atan2(fy * fs - my, fx * fs - mx))
end

function MoveAny:SaveMinimapDrag(frame, key)
	if not frame or not key then return end
	local fx, fy = frame:GetCenter()
	local fs = frame:GetEffectiveScale()
	local us = MoveAny:GetMainPanel():GetEffectiveScale()
	if not MoveAny:CanAccessValues(fx, fy, fs, us) or not fx or not fy or not fs or not us or us <= 0 then return end
	local mx, my = GetMinimapDragCenter()
	if not mx then return end
	local angle = minimapDragAngles[frame] or math.atan2(fy * fs - my, fx * fs - mx)
	MoveAny:SetElePoint(key, "CENTER", MoveAny:GetMainPanel(), "BOTTOMLEFT", fx * fs / us, fy * fs / us)
	MoveAny:SetMinimapDragAngle(frame, angle)
end

local function UpdateMinimapDragFrames()
	for frame, key in pairs(minimapDragFrames) do
		if MoveAny:GetElePoint(key) then
			MoveAny:ClampMinimapDrag(frame)
			MoveAny:SaveMinimapDrag(frame, key)
		end
	end
end

local function HasMinimapDragScripts(frame)
	if not frame or not frame.GetScript then return false end
	if frame:GetScript("OnDragStart") or frame:GetScript("OnDragStop") then return true end
	return false
end

local minimapDragDriver = nil
local minimapDraggingFrame = nil
local function StopMinimapDragDriver()
	minimapDraggingFrame = nil
	if minimapDragDriver then minimapDragDriver:Hide() end
end

local function StartMinimapDragDriver(frame)
	minimapDraggingFrame = frame
	if minimapDragDriver == nil then
		minimapDragDriver = CreateFrame("Frame")
		minimapDragDriver:SetScript("OnUpdate", function()
			if minimapDraggingFrame then
				MoveAny:UpdateMinimapDrag(minimapDraggingFrame)
			else
				minimapDragDriver:Hide()
			end
		end)
	end

	minimapDragDriver:Show()
end

function MoveAny:InitMinimapDrag(frame, key, offset, rotate, func)
	if not frame or not key or not Minimap then return end
	if not MoveAny:CanModify(frame) then
		MoveAny:SafeExec(frame, function() MoveAny:InitMinimapDrag(frame, key, offset, rotate, func) end, "InitMinimapDrag " .. tostring(key))
		return
	end

	if frame:IsMovable() or HasMinimapDragScripts(frame) then return end
	local parent = frame:GetParent()
	if parent and parent ~= Minimap and parent ~= MinimapCluster and parent ~= UIParent and HasMinimapDragScripts(parent) then return end
	minimapDragOffsets[frame] = offset
	minimapDragRotations[frame] = rotate
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:HookScript("OnDragStart", function(sel) StartMinimapDragDriver(sel) end)
	frame:HookScript("OnDragStop", function(sel)
		StopMinimapDragDriver()
		MoveAny:UpdateMinimapDrag(sel)
		MoveAny:SaveMinimapDrag(sel, key)
	end)

	minimapDragFrames[frame] = key
	if not minimapDragHooked then
		minimapDragHooked = true
		hooksecurefunc(Minimap, "SetPoint", UpdateMinimapDragFrames)
		hooksecurefunc(Minimap, "SetScale", UpdateMinimapDragFrames)
		if Minimap.SetMaskTexture then hooksecurefunc(Minimap, "SetMaskTexture", UpdateMinimapDragFrames) end
		Minimap:HookScript("OnSizeChanged", MoveAny.Profile("script Minimap OnSizeChanged", UpdateMinimapDragFrames))
		if MinimapCluster then
			hooksecurefunc(MinimapCluster, "SetScale", UpdateMinimapDragFrames)
			MinimapCluster:HookScript("OnSizeChanged", UpdateMinimapDragFrames)
		end
	end

	local dbp1, _, dbp3, dbp4, dbp5 = MoveAny:GetElePoint(key)
	if dbp1 and dbp3 and dbp4 and dbp5 then
		local mx, my = GetMinimapDragCenter()
		local us = MoveAny:GetMainPanel():GetEffectiveScale()
		if mx and us and us > 0 then MoveAny:SetMinimapDragAngle(frame, math.atan2(dbp5 * us - my, dbp4 * us - mx)) end
	end

	if func then func() end
end

local STATUSBAR_FRAME_CAP = 16
local statusBarTextureSlices = {}
local function SyncStatusBarTextureSlices(tex)
	local slices = statusBarTextureSlices[tex]
	if slices == nil then return end
	local r, g, b, a = tex:GetVertexColor()
	local alpha = tex:GetAlpha()
	local desaturated = tex.IsDesaturated and tex:IsDesaturated() or false
	for _, slice in ipairs(slices) do
		slice:SetVertexColor(r, g, b, a)
		slice:SetAlpha(alpha)
		if slice.SetDesaturated then slice:SetDesaturated(desaturated) end
	end
end

local function SliceStatusBarTexture(tex, fallbackAtlas)
	if C_Texture == nil or C_Texture.GetAtlasInfo == nil then return end
	local info = C_Texture.GetAtlasInfo(tex:GetAtlas() or fallbackAtlas)
	if info == nil or info.width == nil or info.width <= STATUSBAR_FRAME_CAP * 2 then return end
	local file = info.file or info.filename
	if file == nil then return end
	local slices = statusBarTextureSlices[tex]
	if slices == nil then
		local parent = tex:GetParent()
		local layer, subLevel = tex:GetDrawLayer()
		slices = {}
		for i = 1, 3 do
			local t = parent:CreateTexture(nil, layer, nil, subLevel)
			t:SetTexture(file)
			slices[i] = t
		end

		statusBarTextureSlices[tex] = slices
		hooksecurefunc(tex, "SetAlpha", SyncStatusBarTextureSlices)
		hooksecurefunc(tex, "SetVertexColor", SyncStatusBarTextureSlices)
		if tex.SetDesaturated then hooksecurefunc(tex, "SetDesaturated", SyncStatusBarTextureSlices) end
	end

	local capCoord = (info.rightTexCoord - info.leftTexCoord) * STATUSBAR_FRAME_CAP / info.width
	local left, mid, right = slices[1], slices[2], slices[3]
	left:ClearAllPoints()
	left:SetPoint("TOPLEFT", tex, "TOPLEFT", 0, 0)
	left:SetPoint("BOTTOMLEFT", tex, "BOTTOMLEFT", 0, 0)
	left:SetWidth(STATUSBAR_FRAME_CAP)
	left:SetTexCoord(info.leftTexCoord, info.leftTexCoord + capCoord, info.topTexCoord, info.bottomTexCoord)
	right:ClearAllPoints()
	right:SetPoint("TOPRIGHT", tex, "TOPRIGHT", 0, 0)
	right:SetPoint("BOTTOMRIGHT", tex, "BOTTOMRIGHT", 0, 0)
	right:SetWidth(STATUSBAR_FRAME_CAP)
	right:SetTexCoord(info.rightTexCoord - capCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord)
	mid:ClearAllPoints()
	mid:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0)
	mid:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", 0, 0)
	mid:SetTexCoord(info.leftTexCoord + capCoord, info.rightTexCoord - capCoord, info.topTexCoord, info.bottomTexCoord)
	SyncStatusBarTextureSlices(tex)
	tex:Hide()
end

local statusBarFills = {}
local function SetStatusBarFillSlice(slice, anchor, x, width, left, right, top, bottom)
	if width <= 0 then
		slice:Hide()
		return
	end

	slice:ClearAllPoints()
	slice:SetPoint("TOPLEFT", anchor, "TOPLEFT", x, 0)
	slice:SetPoint("BOTTOMLEFT", anchor, "BOTTOMLEFT", x, 0)
	slice:SetWidth(width)
	slice:SetTexCoord(left, right, top, bottom)
	slice:Show()
end

local function UpdateStatusBarFill(tex)
	local data = statusBarFills[tex]
	if data == nil then return end
	local atlas = tex:GetAtlas()
	local info = atlas and C_Texture.GetAtlasInfo(atlas)
	local file = info and (info.file or info.filename)
	local fillWidth, barWidth = data.getWidths(tex)
	local active = file ~= nil and info.width ~= nil and info.width > STATUSBAR_FRAME_CAP * 2 and barWidth > STATUSBAR_FRAME_CAP * 2
	if active ~= data.masked then
		if active then
			tex:AddMaskTexture(data.mask)
		else
			tex:RemoveMaskTexture(data.mask)
		end

		data.masked = active
	end

	if not active then
		for _, slice in ipairs(data.slices) do
			slice:Hide()
		end
		return
	end

	local r, g, b, a = tex:GetVertexColor()
	local alpha = tex:GetAlpha()
	for _, slice in ipairs(data.slices) do
		if data.file ~= file then slice:SetTexture(file) end
		slice:SetVertexColor(r, g, b, a)
		slice:SetAlpha(alpha)
	end

	data.file = file
	local left, right, top, bottom = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
	local capCoord = (right - left) * STATUSBAR_FRAME_CAP / info.width
	local midEnd = barWidth - STATUSBAR_FRAME_CAP
	local leftWidth = math.min(fillWidth, STATUSBAR_FRAME_CAP)
	local midWidth = math.min(fillWidth, midEnd) - STATUSBAR_FRAME_CAP
	local rightWidth = fillWidth - midEnd
	SetStatusBarFillSlice(data.slices[1], data.anchor, 0, leftWidth, left, left + capCoord * leftWidth / STATUSBAR_FRAME_CAP, top, bottom)
	SetStatusBarFillSlice(data.slices[2], data.anchor, STATUSBAR_FRAME_CAP, midWidth, left + capCoord, left + capCoord + (right - left - capCoord * 2) * midWidth / (midEnd - STATUSBAR_FRAME_CAP), top, bottom)
	SetStatusBarFillSlice(data.slices[3], data.anchor, midEnd, rightWidth, right - capCoord, right - capCoord + capCoord * rightWidth / STATUSBAR_FRAME_CAP, top, bottom)
end

local function SliceStatusBarFill(tex, anchor, getWidths, installHooks)
	if tex == nil or tex.AddMaskTexture == nil or C_Texture == nil or C_Texture.GetAtlasInfo == nil then return end
	if statusBarFills[tex] == nil then
		local parent = tex:GetParent()
		local layer, subLevel = tex:GetDrawLayer()
		local slices = {}
		for i = 1, 3 do
			slices[i] = parent:CreateTexture(nil, layer, nil, subLevel)
		end

		local mask = parent:CreateMaskTexture()
		mask:SetTexture("Interface\\Buttons\\WHITE8X8", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mask:SetSize(1, 1)
		mask:SetPoint("BOTTOMRIGHT", parent, "TOPLEFT", -8, 8)
		statusBarFills[tex] = {
			slices = slices,
			mask = mask,
			masked = false,
			anchor = anchor,
			getWidths = getWidths,
		}

		hooksecurefunc(tex, "SetAlpha", UpdateStatusBarFill)
		hooksecurefunc(tex, "SetVertexColor", UpdateStatusBarFill)
		installHooks(function() UpdateStatusBarFill(tex) end)
	end

	UpdateStatusBarFill(tex)
end

local function GetStatusBarFillWidths(tex)
	local statusBar = tex:GetParent()
	local barWidth = statusBar:GetWidth()
	local minValue, maxValue = statusBar:GetMinMaxValues()
	if maxValue <= minValue then return 0, barWidth end
	return barWidth * math.min(math.max((statusBar:GetValue() - minValue) / (maxValue - minValue), 0), 1), barWidth
end

local function GetExhaustionFillWidths(tex)
	return tex:IsShown() and tex:GetWidth() or 0, tex:GetParent():GetWidth()
end

function MoveAny:UpdateStatusTrackingBarWidth(name)
	local frame = _G[name]
	if frame == nil then return end
	local width = MoveAny:GetEleOptions(name, "UpdateStatusTrackingBarWidth")["WIDTH"]
	if width == nil then return end
	frame:SetSize(width, frame:GetHeight())
	if frame.BarFrameTexture then
		frame.BarFrameTexture:SetWidth(width)
		SliceStatusBarTexture(frame.BarFrameTexture, "UI-HUD-ExperienceBar-Frame")
	end

	if frame.ResizeContainerBars then
		frame:ResizeContainerBars()
		if frame.UpdateDividers and frame.GetExpectedSegments then frame:UpdateDividers(frame:GetExpectedSegments()) end
	elseif frame.bars then
		for _, bar in pairs(frame.bars) do
			bar:SetWidth(width - 6)
			if bar.StatusBar then bar.StatusBar:SetWidth(width - 6) end
		end
	end

	if frame.bars then
		for _, bar in pairs(frame.bars) do
			local statusBar = bar.StatusBar
			if statusBar then
				if statusBar.Background then SliceStatusBarTexture(statusBar.Background, "UI-HUD-ExperienceBar-Background") end
				SliceStatusBarFill(statusBar:GetStatusBarTexture(), statusBar, GetStatusBarFillWidths, function(update)
					hooksecurefunc(statusBar, "SetValue", update)
					hooksecurefunc(statusBar, "SetMinMaxValues", update)
					hooksecurefunc(statusBar, "SetStatusBarTexture", update)
					hooksecurefunc(statusBar, "SetStatusBarColor", update)
					statusBar:HookScript("OnSizeChanged", MoveAny.Profile("script StatusBar OnSizeChanged", update))
				end)
			end

			local exhaustion = bar.ExhaustionLevelFillBar
			if exhaustion then
				SliceStatusBarFill(exhaustion, exhaustion, GetExhaustionFillWidths, function(update)
					hooksecurefunc(exhaustion, "SetWidth", update)
					hooksecurefunc(exhaustion, "Show", update)
					hooksecurefunc(exhaustion, "Hide", update)
				end)
			end

			if bar.ExhaustionTick and bar.ExhaustionTick.UpdateTickPosition then bar.ExhaustionTick:UpdateTickPosition() end
		end
	end
end

local comboFrameOrig = nil
local comboAnchorFrac = {
	["TOPLEFT"] = {0, 0},
	["TOP"] = {0.5, 0},
	["TOPRIGHT"] = {1, 0},
	["LEFT"] = {0, 0.5},
	["CENTER"] = {0.5, 0.5},
	["RIGHT"] = {1, 0.5},
	["BOTTOMLEFT"] = {0, 1},
	["BOTTOM"] = {0.5, 1},
	["BOTTOMRIGHT"] = {1, 1},
}

local comboStyleAtlases = {
	["ROGUE"] = {
		["shadow"] = "uf-roguecp-bg-shadow",
		["shadowY"] = -4,
		["inactive"] = "uf-roguecp-bg-dis",
		["active"] = "uf-roguecp-bg",
		["icon"] = "uf-roguecp-icon-red",
		["fx"] = {
			["textures"] = {{"glow", "uf-roguecp-bg", "BACKGROUND", 3}, {"spark", "uf-roguecp-fx-red", "ARTWORK", 2}, {"frameGlow", "uf-roguecp-frame-glow", "OVERLAY", 0}, {"slash", "uf-roguecp-slash-red", "OVERLAY", 1, 0, 0, 43, 43},},
			["flip"] = {0.57, 3, 6, 17},
			["activate"] = {{"icon", 0, 0.5, 0.1}, {"icon", 0.5, 1, 0.27, 0.27}, {"active", 0, 0, 0.2}, {"active", 0, 1, 0.17, 0.2}, {"inactive", 1, 1, 0.37}, {"inactive", 1, 0, 0.1, 0.37}, {"glow", 0, 1, 0.17}, {"glow", 1, 0, 0.4, 0.17},},
			["deactivate"] = {{"frameGlow", 1, 0, 0.5}, {"icon", 1, 0, 0.17}, {"spark", 1, 0, 0.4}, {"active", 1, 1, 0.2}, {"active", 1, 0, 0.17, 0.2}, {"inactive", 0, 0, 0.37}, {"inactive", 0, 1, 0.1, 0.37},},
		},
	},
	["DRUID"] = {
		["shadow"] = "uf-druidcp-bg-shadow",
		["shadowY"] = -2,
		["inactive"] = "uf-druidcp-bg-dis",
		["active"] = "uf-druidcp-bg-active",
		["icon"] = "uf-druidcp-icon",
		["fx"] = {
			["textures"] = {{"glow", "uf-druidcp-bg-glow", "BACKGROUND", 3}, {"deplete", "uf-druidcp-deplete", "ARTWORK", 0}, {"ring", "uf-druidcp-ring-glow", "OVERLAY", 0}, {"slash", "uf-druidcp-slash", "OVERLAY", 1, 1, 3, 26, 41}, {"smoke", "uf-druidcp-smoke", "OVERLAY", 2, 0, 15},},
			["flip"] = {1, 3, 8, 20},
			["move"] = {"smoke", 0, 7, 0.56},
			["activate"] = {{"icon", 0, 0.5, 0.1}, {"icon", 0.5, 1, 0.2, 0.47}, {"ring", 0, 1, 0.27}, {"ring", 1, 0, 0.47, 0.27}, {"active", 0, 0, 0.27}, {"active", 0, 1, 0.01, 0.27}, {"inactive", 1, 1, 0.27}, {"inactive", 1, 0, 0.01, 0.27}, {"glow", 0, 0, 0.17}, {"glow", 0, 1, 0.13, 0.17}, {"glow", 1, 0, 0.4, 0.3},},
			["deactivate"] = {{"smoke", 1, 1, 0.33}, {"smoke", 1, 0, 0.23, 0.33}, {"ring", 1, 1, 0.43}, {"ring", 1, 0, 0.23, 0.43}, {"icon", 1, 0, 0.2}, {"active", 1, 0, 0.2}, {"inactive", 0, 1, 0.2}, {"deplete", 1, 1, 0.23}, {"deplete", 1, 0, 0.2, 0.23},},
		},
	},
}

function MoveAny:GetComboStyleAtlases(style)
	if C_Texture == nil or C_Texture.GetAtlasInfo == nil then return nil end
	local class = "ROGUE"
	if style == 3 then
		class = "DRUID"
	elseif style == nil or style == 1 then
		local _, playerClass = UnitClass("player")
		if comboStyleAtlases[playerClass] then class = playerClass end
	end

	local atlases = comboStyleAtlases[class]
	for _, atlas in pairs(atlases) do
		if type(atlas) == "string" and C_Texture.GetAtlasInfo(atlas) == nil then return nil end
	end
	return atlases
end

local comboState = {
	style = setmetatable({}, {__mode = "k"}),
	retail = setmetatable({}, {__mode = "k"}),
	texKeys = {"shadow", "inactive", "active", "icon"},
	activeKeys = {"inactive", "active", "icon"},
	points = {},
	ordered = {},
	boxes = {},
	offsets = {},
}

local function CreateComboStyle(cp)
	local style = {
		["w"] = cp:GetWidth(),
		["h"] = cp:GetHeight(),
		["colors"] = {},
	}

	for _, region in ipairs({cp:GetRegions()}) do
		if region ~= cp.Highlight and region ~= cp.Shine then style.base = region end
	end

	if style.base then style.baseAlpha = style.base:GetAlpha() end
	for _, tex in ipairs({cp.Highlight, cp.Shine}) do
		style.colors[tex] = {tex:GetVertexColor()}
	end

	style.shadow = cp:CreateTexture(nil, "BACKGROUND", nil, -1)
	style.inactive = cp:CreateTexture(nil, "BACKGROUND", nil, 1)
	style.active = cp:CreateTexture(nil, "BACKGROUND", nil, 2)
	style.icon = cp:CreateTexture(nil, "ARTWORK", nil, 1)
	for _, key in ipairs(comboState.texKeys) do
		style[key]:Hide()
	end

	hooksecurefunc(cp.Highlight, "SetAlpha", function(_, alpha)
		if not comboState.retail[cp] then return end
		if style.fxOn then
			MoveAny:SetComboPointFull(style, alpha > 0)
		else
			style.active:SetAlpha(alpha)
			style.icon:SetAlpha(alpha)
		end
	end)
	return style
end

local function AddComboAlpha(group, target, from, to, duration, delay)
	local anim = group:CreateAnimation("Alpha")
	anim:SetTarget(target)
	anim:SetFromAlpha(from)
	anim:SetToAlpha(to)
	anim:SetDuration(duration)
	anim:SetStartDelay(delay or 0)
	anim:SetOrder(1)
end

local function CreateComboFx(cp, style, data)
	for _, info in ipairs(data.textures) do
		if C_Texture.GetAtlasInfo(info[2]) == nil then return nil end
	end

	local fx = {
		["textures"] = {},
	}

	for _, info in ipairs(data.textures) do
		local tex = cp:CreateTexture(nil, info[3], nil, info[4])
		tex:SetAtlas(info[2], true)
		if info[7] then tex:SetSize(info[7], info[8]) end
		tex:SetPoint("CENTER", cp, "CENTER", info[5] or 0, info[6] or 0)
		tex:SetAlpha(0)
		fx[info[1]] = tex
		tinsert(fx.textures, tex)
	end

	for _, key in ipairs({"activate", "deactivate"}) do
		local group = cp:CreateAnimationGroup()
		group:SetToFinalAlpha(true)
		for _, info in ipairs(data[key]) do
			AddComboAlpha(group, fx[info[1]] or style[info[1]], info[2], info[3], info[4], info[5])
		end

		fx[key] = group
	end

	local ok, flip = pcall(fx.activate.CreateAnimation, fx.activate, "FlipBook")
	if ok and flip and flip.SetFlipBookRows then
		flip:SetTarget(fx.slash)
		flip:SetDuration(data.flip[1])
		flip:SetOrder(1)
		flip:SetFlipBookRows(data.flip[2])
		flip:SetFlipBookColumns(data.flip[3])
		flip:SetFlipBookFrames(data.flip[4])
		flip:SetFlipBookFrameWidth(0)
		flip:SetFlipBookFrameHeight(0)
		AddComboAlpha(fx.activate, fx.slash, 0, 1, 0)
	end

	fx.activate:SetScript("OnFinished", function() fx.slash:SetAlpha(0) end)
	if data.move then
		local move = fx.deactivate:CreateAnimation("Translation")
		move:SetTarget(fx[data.move[1]])
		move:SetOffset(data.move[2], data.move[3])
		move:SetDuration(data.move[4])
		move:SetOrder(1)
	end
	return fx
end

local function ResetComboFx(style)
	local fx = style.fx
	if not fx then return end
	fx.activate:Stop()
	fx.deactivate:Stop()
	for _, tex in ipairs(fx.textures) do
		tex:SetAlpha(0)
	end
end

function MoveAny:SetComboPointFull(style, full)
	if style.full == full then return end
	style.full = full
	ResetComboFx(style)
	if full then
		style.fx.activate:Play()
	else
		style.fx.deactivate:Play()
	end
end

local function SyncComboStyle(cp, style)
	local alpha = cp.Highlight:GetAlpha()
	ResetComboFx(style)
	style.full = alpha > 0
	if style.fxOn then
		style.active:SetAlpha(style.full and 1 or 0)
		style.icon:SetAlpha(style.full and 1 or 0)
		style.inactive:SetAlpha(style.full and 0 or 1)
	else
		style.active:SetAlpha(alpha)
		style.icon:SetAlpha(alpha)
		style.inactive:SetAlpha(1)
	end
end

local function ApplyComboStyle(points)
	local atlases = nil
	local mode = MoveAny:GetEleOption("ComboFrame", "COMBOSTYLE", 0, "UpdateComboFrameLayout")
	if mode ~= 0 then atlases = MoveAny:GetComboStyleAtlases(mode) end
	for _, cp in ipairs(points) do
		local retail = atlases ~= nil and cp.Highlight ~= nil and cp.Shine ~= nil
		if retail and comboState.style[cp] == nil then comboState.style[cp] = CreateComboStyle(cp) end
		local style = comboState.style[cp]
		local sync = false
		if retail and style.atlases ~= atlases then
			sync = true
			style.atlases = atlases
			ResetComboFx(style)
			style.fxSets = style.fxSets or {}
			if atlases.fx and style.fxSets[atlases] == nil then style.fxSets[atlases] = CreateComboFx(cp, style, atlases.fx) or false end
			style.fx = style.fxSets[atlases] or nil
			style.fxOn = style.fx ~= nil
			style.shadow:SetAtlas(atlases.shadow, true)
			style.shadow:ClearAllPoints()
			style.shadow:SetPoint("CENTER", cp, "CENTER", 0, atlases.shadowY)
			for _, key in ipairs(comboState.activeKeys) do
				style[key]:SetAtlas(atlases[key], true)
				style[key]:ClearAllPoints()
				style[key]:SetPoint("CENTER", cp, "CENTER", 0, 0)
			end
		end

		if style and (comboState.retail[cp] or false) ~= retail then
			comboState.retail[cp] = retail
			for _, key in ipairs(comboState.texKeys) do
				style[key]:SetShown(retail)
			end

			if style.base then style.base:SetAlpha(retail and 0 or style.baseAlpha) end
			for tex, color in pairs(style.colors) do
				tex:SetVertexColor(color[1], color[2], color[3], retail and 0 or color[4])
			end

			if retail then
				sync = true
				cp:SetSize(20, 20)
			else
				ResetComboFx(style)
				cp:SetSize(style.w, style.h)
			end
		end

		if sync then SyncComboStyle(cp, style) end
	end
end

local function LayoutComboFrameOriginal(points, start, count)
	local boxes = comboState.boxes
	for i, cp in ipairs(points) do
		local p = comboFrameOrig.points[i]
		local frac = p and comboAnchorFrac[p[1]]
		if frac == nil or p[2] ~= ComboFrame or p[1] ~= p[3] then
			for j, cpr in ipairs(points) do
				local pr = comboFrameOrig.points[j]
				if pr and pr[1] then
					cpr:ClearAllPoints()
					cpr:SetPoint(pr[1], pr[2], pr[3], pr[4], pr[5])
				end
			end

			ComboFrame:SetSize(comboFrameOrig.w, comboFrameOrig.h)
			return
		end

		local w, h = cp:GetSize()
		local ow, oh = comboFrameOrig.sizes[i][1], comboFrameOrig.sizes[i][2]
		local f = ow > 0 and w / ow or 1
		local left = (frac[1] * comboFrameOrig.w + (p[4] or 0) - frac[1] * ow) * f
		local top = (-frac[2] * comboFrameOrig.h + (p[5] or 0) + frac[2] * oh) * f
		local b = boxes[i]
		if b == nil then
			b = {}
			boxes[i] = b
		end

		b[1], b[2], b[3], b[4] = left, top, w, h
	end

	local last = math.min(#points, start + count - 1)
	local minX, maxX, minY, maxY
	for i = math.min(start, last), last do
		local b = boxes[i]
		minX = math.min(minX or b[1], b[1])
		maxX = math.max(maxX or (b[1] + b[3]), b[1] + b[3])
		minY = math.min(minY or (b[2] - b[4]), b[2] - b[4])
		maxY = math.max(maxY or b[2], b[2])
	end

	for i, cp in ipairs(points) do
		cp:ClearAllPoints()
		cp:SetPoint("TOPLEFT", ComboFrame, "TOPLEFT", boxes[i][1] - minX, boxes[i][2] - maxY)
	end

	ComboFrame:SetSize(maxX - minX, maxY - minY)
end

local function LayoutComboFramePool(points, count)
	local layout = ComboFrame.layout
	local startAngle = ComboFrame:GetEffectiveStartAngleDegrees()
	local w, h = points[1]:GetSize()
	local s = points[1]:GetScale()
	local offsets = comboState.offsets
	local minX, maxX, minY, maxY
	for i = 1, count do
		local angle = math.rad(startAngle + (i - 1) * layout.angleStepDegrees)
		local x, y = math.cos(angle) * layout.radius, math.sin(angle) * layout.radius
		local o = offsets[i]
		if o == nil then
			o = {}
			offsets[i] = o
		end

		o[1], o[2] = x, y
		minX = math.min(minX or x, x)
		maxX = math.max(maxX or x, x)
		minY = math.min(minY or y, y)
		maxY = math.max(maxY or y, y)
	end

	for i, cp in ipairs(points) do
		local o = offsets[math.min(i, count)]
		cp:ClearAllPoints()
		cp:SetPoint("CENTER", ComboFrame, "TOPLEFT", o[1] - minX + w / 2, o[2] - maxY - h / 2)
	end

	ComboFrame:SetSize((maxX - minX + w) * s, (maxY - minY + h) * s)
end

function MoveAny:UpdateComboFrameLayout()
	if ComboFrame == nil then return end
	MoveAny:SafeExec(ComboFrame, function()
		local points = comboState.points
		wipe(points)
		while _G["ComboPoint" .. (#points + 1)] do
			points[#points + 1] = _G["ComboPoint" .. (#points + 1)]
		end

		local pool = false
		if #points == 0 and type(ComboFrame.ComboPoints) == "table" then
			pool = true
			for i, cp in ipairs(ComboFrame.ComboPoints) do
				points[i] = cp
			end
		end

		if #points == 0 then return end
		if comboFrameOrig == nil then
			comboFrameOrig = {
				["w"] = ComboFrame:GetWidth(),
				["h"] = ComboFrame:GetHeight(),
				["points"] = {},
				["sizes"] = {},
			}

			for i, cp in ipairs(points) do
				comboFrameOrig.points[i] = {cp:GetPoint(1)}
				comboFrameOrig.sizes[i] = {cp:GetSize()}
			end
		end

		if not pool then ApplyComboStyle(points) end
		local start = ComboFrame.startComboPointIndex or 1
		local count = ComboFrame.maxComboPoints
		if type(count) ~= "number" or count < 1 then count = 5 end
		if pool then count = math.min(count, #points) end
		local layout = MoveAny:GetEleOption("ComboFrame", "COMBOLAYOUT", 0, "UpdateComboFrameLayout")
		if layout == 2 then
			if pool then
				if ComboFrame.layout and ComboFrame.GetEffectiveStartAngleDegrees then LayoutComboFramePool(points, count) end
			else
				LayoutComboFrameOriginal(points, start, count)
			end
			return
		end

		if pool then
			local ordered = comboState.ordered
			wipe(ordered)
			for i, cp in ipairs(points) do
				ordered[i <= count and (count - i + 1) or i] = cp
			end

			points = ordered
		end

		local cpsw, cpsh = points[1]:GetSize()
		local s = points[1]:GetScale()
		local gap = (comboState.retail[points[1]] or pool) and 4 or 0
		local radius = 0
		if count > 1 then radius = (cpsw + 2 + gap) / (2 * math.sin(math.pi / count)) end
		for i, cp in ipairs(points) do
			cp:ClearAllPoints()
			if layout == 3 then
				local angle = 2 * math.pi * math.max(i - start, 0) / count
				cp:SetPoint("CENTER", ComboFrame, "CENTER", radius * math.sin(angle), radius * math.cos(angle))
			elseif layout == 1 then
				if i <= start then
					cp:SetPoint("BOTTOM", ComboFrame, "BOTTOM", 0, 0)
				else
					cp:SetPoint("BOTTOM", points[i - 1], "TOP", 0, gap)
				end
			elseif i <= start then
				cp:SetPoint("LEFT", ComboFrame, "LEFT", 0, 0)
			else
				cp:SetPoint("LEFT", points[i - 1], "RIGHT", gap, 0)
			end
		end

		if layout == 3 then
			ComboFrame:SetSize((radius * 2 + cpsw) * s, (radius * 2 + cpsh) * s)
		elseif layout == 1 then
			ComboFrame:SetSize(cpsw * s, (cpsh * count + gap * (count - 1)) * s)
		else
			ComboFrame:SetSize((cpsw * count + gap * (count - 1)) * s, cpsh * s)
		end
	end, "UpdateComboFrameLayout")
end

local msgOnce = {}
function MoveAny:LoadAddon()
	MoveAny.init = MoveAny.init or false
	if MoveAny.init then return end
	MoveAny.init = true
	local _, class = UnitClass("player")
	local showTips = not MoveAny:MAGV("TIPSSEEN", false)
	if showTips then
		if MoveAny:IsAddOnLoaded("Dominos") then MoveAny:INFO("Dominos Detected, please make sure that an element is only controlled by one addon at a time!") end
		if MoveAny:IsAddOnLoaded("Bartender4") then MoveAny:INFO("Bartender4 Detected, please make sure that an element is only controlled by one addon at a time!") end
	end

	if MoveAny:IsAddOnLoaded("D4KiR MoveAndImprove") then MoveAny:INFO("DON'T use MoveAndImprove, when you use MoveAny") end
	if MoveAny.InitSlash then MoveAny:InitSlash() end
	if MoveAny.InitDB then MoveAny:InitDB() end
	MoveAny:InitProfileShare()
	if showTips then
		MoveAny:MSG(MoveAny:Trans("LID_STARTHELP"))
		MoveAny:MSG(MoveAny:Trans("LID_STARTHELP2"))
	end

	if PetBattleFrame and not MoveAny:IsAddOnLoaded("ElvUI") then
		PetBattleFrame:SetFrameStrata("DIALOG")
		PetBattleFrame.BottomFrame:SetFrameStrata("DIALOG")
	end

	MoveAny:AddElementLoader(function()
		if (MoveAny:GetWoWBuild() ~= "RETAIL" and MoveAny:GetWoWBuild() ~= "CLASSIC" and MoveAny:GetWoWBuild() ~= "TBC" and MoveAny:GetWoWBuild() ~= "MISTS") and MoveAny:IsEnabled("ACTIONBARS", false) then
			if MainMenuBarPerformanceBarFrame then MainMenuBarPerformanceBarFrame:SetParent(MoveAny:GetHidden()) end
			if UIPARENT_MANAGED_FRAME_POSITIONS then UIPARENT_MANAGED_FRAME_POSITIONS["MainMenuBar"] = nil end
			if MainMenuBarArtFrame then
				if UIPARENT_MANAGED_FRAME_POSITIONS then UIPARENT_MANAGED_FRAME_POSITIONS["MainMenuBarArtFrame"] = nil end
				MainMenuBarArtFrame:SetParent(MoveAny:GetHidden())
			end

			if MainMenuBar then MainMenuBar:SetParent(MoveAny:GetHidden()) end
			if MainMenuBarOverlayFrame then MainMenuBarOverlayFrame:SetParent(MoveAny:GetHidden()) end
			if MainMenuBarExpText then
				MainMenuBarExpText:SetParent(MainMenuExpBar)
				MainMenuBarExpText:SetDrawLayer("OVERLAY")
			end
		end
	end, true)

	MoveAny.LoadMark("Slash/DB/Profiles/PetBattle")
	MoveAny:AddElementLoader(function()
		if MoveAny.InitStanceBar then MoveAny:InitStanceBar() end
	end)
	MoveAny:AddElementLoader(function()
		if MoveAny.InitPetBar then MoveAny:InitPetBar() end
	end)
	MoveAny:AddElementLoader(function()
		if Arena_LoadUI then
			if MoveAny.InitArenaEnemyFrames then MoveAny:InitArenaEnemyFrames() end
			if MoveAny.InitArenaPrepFrames then MoveAny:InitArenaPrepFrames() end
		end
	end)

	if ContainerFrameContainer then
		ContainerFrameContainer:EnableMouse(false) -- Contains all bags
	end

	MoveAny.LoadMark("Stance/Pet/Arena/Bags")
	if MoveAny.RegisterWidget then
		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("EssentialCooldownViewer", false) then
				MoveAny:RegisterWidget({
					["name"] = "EssentialCooldownViewer",
					["lstr"] = "LID_EssentialCooldownViewer"
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("UtilityCooldownViewer", false) then
				MoveAny:RegisterWidget({
					["name"] = "UtilityCooldownViewer",
					["lstr"] = "LID_UtilityCooldownViewer"
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("BuffIconCooldownViewer", false) then
				MoveAny:RegisterWidget({
					["name"] = "BuffIconCooldownViewer",
					["lstr"] = "LID_BuffIconCooldownViewer"
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("BuffBarCooldownViewer", false) then
				MoveAny:RegisterWidget({
					["name"] = "BuffBarCooldownViewer",
					["lstr"] = "LID_BuffBarCooldownViewer"
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("BATTLEFIELDMAPFRAME", false) then
				if BattlefieldMapFrame == nil then MoveAny:LoadAddOn("Blizzard_BattlefieldMap") end
				MoveAny:RegisterWidget({
					["name"] = "BattlefieldMapFrame",
					["lstr"] = "LID_BATTLEFIELDMAPFRAME",
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("COMPACTARENAFRAME", false) then
				MoveAny:RegisterWidget({
					["name"] = "CompactArenaFrame",
					["lstr"] = "LID_COMPACTARENAFRAME"
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("STATICPOPUP", false) then
				MoveAny:RegisterWidget({
					["name"] = "StaticPopup1",
					["fixedMoverSize"] = true,
					["cleft"] = 0,
					["cright"] = 0,
					["ctop"] = 0,
					["cbottom"] = 0,
					["lstr"] = "LID_STATICPOPUP",
					["sw"] = 320,
					["sh"] = 32,
					["noreparent"] = true,
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("ROLEPOLLPOPUP", false) then
				RolePollPopup:SetPoint("CENTER", MoveAny:GetMainPanel(), "CENTER", 0, 0)
				MoveAny:RegisterWidget({
					["name"] = "RolePollPopup",
					["lstr"] = "LID_ROLEPOLLPOPUP"
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("READYCHECKLISTENERFRAME", false) then
				MoveAny:RegisterWidget({
					["name"] = "ReadyCheckListenerFrame",
					["lstr"] = "LID_READYCHECKLISTENERFRAME"
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MiniMapLFGFrame and MoveAny:IsEnabled("MINIMAPLFGFRAME", false) then
				MiniMapLFGFrame:ClearAllPoints()
				MiniMapLFGFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
				if not maHooked.MiniMapLFGFrameParent then
					maHooked.MiniMapLFGFrameParent = true
					hooksecurefunc(MiniMapLFGFrame, "SetParent", function(sel)
						if not MoveAny:IsEnabled("MINIMAPLFGFRAME", false) then return end
						SafeKeepParent(sel, UIParent, ma_set_parent, "SetParent MiniMapLFGFrame")
					end)
				end

				SafeKeepParent(MiniMapLFGFrame, UIParent, ma_set_parent, "SetParent MiniMapLFGFrame")
				MoveAny:RegisterWidget({
					["name"] = "MiniMapLFGFrame",
					["lstr"] = "LID_MINIMAPLFGFRAME",
				})
			else
				C_Timer.After(2, function() MoveAny:InitMinimapDrag(MiniMapLFGFrame, "MiniMapLFGFrame") end)
			end
		end, true)

		MoveAny:AddElementLoader(function()
			if LFGMinimapFrame and MoveAny:IsEnabled("LFGMINIMAPFRAME", false) then
				LFGMinimapFrame:ClearAllPoints()
				LFGMinimapFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
				if not maHooked.LFGMinimapFrameParent then
					maHooked.LFGMinimapFrameParent = true
					hooksecurefunc(LFGMinimapFrame, "SetParent", function(sel)
						if not MoveAny:IsEnabled("LFGMINIMAPFRAME", false) then return end
						SafeKeepParent(sel, UIParent, ma_set_parent, "SetParent LFGMinimapFrame")
					end)
				end

				SafeKeepParent(LFGMinimapFrame, UIParent, ma_set_parent, "SetParent LFGMinimapFrame")
				MoveAny:RegisterWidget({
					["name"] = "LFGMinimapFrame",
					["lstr"] = "LID_LFGMINIMAPFRAME",
				})
			else
				C_Timer.After(2, function() MoveAny:InitMinimapDrag(LFGMinimapFrame, "LFGMinimapFrame") end)
			end
		end, true)

		MoveAny:AddElementLoader(function()
			if MiniMapTracking then
				local function AttachTrackingArtwork()
					if not MiniMapTrackingButton then return end
					for index, region in ipairs({MiniMapTrackingBackground, MiniMapTrackingIcon, MiniMapTrackingIconOverlay}) do
						if region and region:GetParent() == MiniMapTracking then
							local points = {}
							for i = 1, region:GetNumPoints() do
								local p1, p2, p3, p4, p5 = region:GetPoint(i)
								if p2 == MiniMapTracking then p2 = MiniMapTrackingButton end
								points[i] = {p1, p2, p3, p4, p5}
							end

							region:SetParent(MiniMapTrackingButton)
							region:SetDrawLayer("BACKGROUND", index)
							region:ClearAllPoints()
							for _, p in ipairs(points) do
								region:SetPoint(p[1], p[2], p[3], p[4], p[5])
							end
						end
					end
				end

				local trackingKey = MiniMapTrackingButton and "MINIMAPTRACKINGBUTTON" or "MINIMAPTRACKING"
				if MoveAny:IsEnabled(trackingKey, false) then
					AttachTrackingArtwork()
					local trackingFrame = MiniMapTrackingButton or MiniMapTracking
					trackingFrame:ClearAllPoints()
					trackingFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
					if not maHooked[trackingFrame] then
						maHooked[trackingFrame] = true
						hooksecurefunc(trackingFrame, "SetParent", function(sel)
							if not MoveAny:IsEnabled(trackingKey, false) then return end
							SafeKeepParent(sel, UIParent, ma_set_parent, "SetParent " .. trackingKey)
						end)
					end

					SafeKeepParent(trackingFrame, UIParent, ma_set_parent, "SetParent " .. trackingKey)
					MoveAny:RegisterWidget({
						["name"] = trackingFrame:GetName(),
						["lstr"] = "LID_" .. trackingKey,
					})
				else
					C_Timer.After(2, function()
						if MiniMapTrackingButton then
							AttachTrackingArtwork()

							MoveAny:InitMinimapDrag(MiniMapTrackingButton, "MiniMapTrackingButton", nil, nil, function()
								local function SyncMiniMapTrackingButton(p1, p2, p3, p4, p5)
									if not p1 or not p2 or p2 == MiniMapTracking then return end
									if ma_set_parent[MiniMapTrackingButton] then return end
									ma_set_parent[MiniMapTrackingButton] = true
									MiniMapTracking:ClearAllPoints()
									MiniMapTracking:SetPoint(p1, p2, p3, p4, p5)
									ma_set_parent[MiniMapTrackingButton] = false
								end

								hooksecurefunc(MiniMapTrackingButton, "SetPoint", function(sel, p1, p2, p3, p4, p5) SyncMiniMapTrackingButton(p1, p2, p3, p4, p5) end)
								SyncMiniMapTrackingButton(MiniMapTrackingButton:GetPoint())
							end)
						else
							MoveAny:InitMinimapDrag(MiniMapTracking, "MiniMapTracking")
						end
					end)
				end
			end
		end, true)

		MoveAny:AddElementLoader(function()
			if PlayerCastingBarFrame then
				if MoveAny:IsEnabled("CASTINGBAR", false) then
					MoveAny:RegisterWidget({
						["name"] = "PlayerCastingBarFrame",
						["lstr"] = "LID_CASTINGBAR",
					})

					MoveAny:UpdateCastBarWidth("PlayerCastingBarFrame")
				end

				if MoveAny:IsEnabled("CASTINGBARTIMER", false) then
					local castingBarTimer = CreateFrame("FRAME", "PlayerCastingBarFrameT", MoveAny:GetMainPanel())
					castingBarTimer:SetSize(20, 20)
					castingBarTimer:SetPoint("CENTER", MoveAny:GetMainPanel(), "CENTER", 0, 0)
					if PlayerCastingBarFrame.timer ~= nil then
						PlayerCastingBarFrame.timer:SetParent(castingBarTimer)
						PlayerCastingBarFrame.timer:ClearAllPoints()
						PlayerCastingBarFrame.timer:SetPoint("CENTER", castingBarTimer, "CENTER", 0, 0)
					end

					MoveAny:RegisterWidget({
						["name"] = "PlayerCastingBarFrameT",
						["lstr"] = "LID_CASTINGBARTIMER",
					})
				end
			else
				if MoveAny:IsEnabled("CASTINGBAR", false) then
					if CastingBarFrame_ApplyAlpha then
						hooksecurefunc("CastingBarFrame_ApplyAlpha", function(sel, alpha)
							if ma_setalpha[sel] then return end
							ma_setalpha[sel] = true
							if alpha == 1 then MoveAny:UpdateAlpha(CastingBarFrame, nil) end
							ma_setalpha[sel] = false
						end)
					end

					MoveAny:RegisterWidget({
						["name"] = "CastingBarFrame",
						["lstr"] = "LID_CASTINGBAR"
					})

					MoveAny:UpdateCastBarWidth("CastingBarFrame")
				end
			end
		end)

		MoveAny:AddElementLoader(function()
			if TotemFrame and MoveAny:IsEnabled("TOTEMFRAME", false) then
				TotemFrame:SetParent(MoveAny:GetMainPanel())
				MoveAny:RegisterWidget({
					["name"] = "TotemFrame",
					["lstr"] = "LID_TOTEMFRAME",
					["sw"] = 32 * 4,
					["sh"] = 32,
					["userplaced"] = true,
					["secure"] = true,
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if RuneFrame and MoveAny:IsEnabled("RUNEFRAME", false) and class == "DEATHKNIGHT" then
				RuneFrame:SetParent(MoveAny:GetMainPanel())
				MoveAny:RegisterWidget({
					["name"] = "RuneFrame",
					["lstr"] = "LID_RUNEFRAME",
					["userplaced"] = true,
					["secure"] = true,
					["soft"] = true,
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if WarlockPowerFrame and MoveAny:IsEnabled("WARLOCKPOWERFRAME", false) and class == "WARLOCK" then
				MoveAny:RegisterWidget({
					["name"] = "WarlockPowerFrame",
					["lstr"] = "LID_WARLOCKPOWERFRAME",
					["userplaced"] = true,
					["secure"] = true,
					["soft"] = true,
				})
			end
		end)

		MoveAny.LoadMark("widgets 1 Cooldowns-CastBar")
		MoveAny:AddElementLoader(function()
			if ShardBarFrame and MoveAny:IsEnabled("SHARDBARFRAME", false) and class == "WARLOCK" then
				MoveAny:RegisterWidget({
					["name"] = "ShardBarFrame",
					["lstr"] = "LID_SHARDBARFRAME",
					["userplaced"] = true,
					["secure"] = true,
					["soft"] = true,
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if (MonkHarmonyBar or MonkHarmonyBarFrame) and MoveAny:IsEnabled("MONKHARMONYBARFRAME", false) and class == "MONK" then
				local mhb = _G["MonkHarmonyBarFrame"]
				if mhb == nil and MonkHarmonyBar then
					mhb = CreateFrame("Frame", "MonkHarmonyBarFrame", UIParent)
					mhb:SetSize(118, 28)
					mhb:SetPoint(MonkHarmonyBar:GetPoint())
				end

				if mhb and MonkHarmonyBar then
					MoveAny:SetPoint(MonkHarmonyBar, "CENTER", mhb, "CENTER", 0, 0)
					SafeKeepParent(MonkHarmonyBar, mhb, ma_set_parent, "SetParent MonkHarmonyBar")
					if not maHooked.MonkHarmonyBarPoint then
						maHooked.MonkHarmonyBarPoint = true
						local mhb_setpoint = false
						_G.hooksecurefunc(MonkHarmonyBar, "SetPoint", function()
							if mhb_setpoint or not MoveAny:IsEnabled("MONKHARMONYBARFRAME", false) then return end
							mhb_setpoint = true
							MoveAny:SetPoint(MonkHarmonyBar, "CENTER", mhb, "CENTER", 0, 0)
							SafeKeepParent(MonkHarmonyBar, mhb, ma_set_parent, "SetParent MonkHarmonyBar")
							mhb_setpoint = false
						end)
					end
				end

				MoveAny:RegisterWidget({
					["name"] = "MonkHarmonyBarFrame",
					["lstr"] = "LID_MONKHARMONYBARFRAME",
					["userplaced"] = true,
					["secure"] = true,
					["sw"] = 118,
					["sh"] = 28,
					["soft"] = true,
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MonkStaggerBar and MoveAny:IsEnabled("MONKSTAGGERBAR", false) and class == "MONK" then
				MoveAny:RegisterWidget({
					["name"] = "MonkStaggerBar",
					["lstr"] = "LID_MONKSTAGGERBAR",
					["userplaced"] = true,
					["secure"] = true,
					["soft"] = true,
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MageArcaneChargesFrame and MoveAny:IsEnabled("MAGEARCANECHARGESFRAME", false) and class == "MAGE" then
				MoveAny:RegisterWidget({
					["name"] = "MageArcaneChargesFrame",
					["lstr"] = "LID_MAGEARCANECHARGESFRAME",
					["userplaced"] = true,
					["secure"] = true,
					["soft"] = true,
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if PriestBarFrame and MoveAny:IsEnabled("PRIESTBARFRAME", false) and class == "PRIEST" then
				MoveAny:RegisterWidget({
					["name"] = "PriestBarFrame",
					["lstr"] = "LID_PRIESTBARFRAME",
					["userplaced"] = true,
					["secure"] = true,
					["soft"] = true,
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if (RogueComboPointBarFrame or DruidComboPointBarFrame) and MoveAny:IsEnabled("COMBOPOINTPLAYERFRAME", false) then
				if class == "ROGUE" then
					MoveAny:RegisterWidget({
						["name"] = "RogueComboPointBarFrame",
						["lstr"] = "LID_COMBOPOINTPLAYERFRAME",
						["userplaced"] = true,
						["secure"] = true,
						["sw"] = 120,
						["sh"] = 30,
						["soft"] = true,
					})
				elseif class == "DRUID" then
					MoveAny:RegisterWidget({
						["name"] = "DruidComboPointBarFrame",
						["lstr"] = "LID_COMBOPOINTPLAYERFRAME",
						["userplaced"] = true,
						["secure"] = true,
						["sw"] = 116,
						["sh"] = 28,
						["soft"] = true,
					})
				end
			elseif ComboFrame and MoveAny:IsEnabled("COMBOFRAME", false) then
				MoveAny:UpdateComboFrameLayout()
				if not maHooked.ComboFrameLayout then
					maHooked.ComboFrameLayout = true
					if ComboFrame_UpdateMax then _G.hooksecurefunc("ComboFrame_UpdateMax", function() if MoveAny:IsEnabled("COMBOFRAME", false) then MoveAny:UpdateComboFrameLayout() end end) end
					if ComboFrame.LayoutPointsCircle then _G.hooksecurefunc(ComboFrame, "LayoutPointsCircle", function() if MoveAny:IsEnabled("COMBOFRAME", false) then MoveAny:UpdateComboFrameLayout() end end) end
				end

				MoveAny:RegisterWidget({
					["name"] = "ComboFrame",
					["lstr"] = "LID_COMBOFRAME",
					["userplaced"] = true,
					["soft"] = true,
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if EclipseBarFrame and MoveAny:IsEnabled("EclipseBarFrame", false) then
				MoveAny:RegisterWidget({
					["name"] = "EclipseBarFrame",
					["lstr"] = "LID_EclipseBarFrame",
					["userplaced"] = true,
					["secure"] = true,
					["soft"] = true,
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if EssencePlayerFrame and MoveAny:IsEnabled("ESSENCEPLAYERFRAME", false) and class == "EVOKER" then
				local wasrun = false
				hooksecurefunc(EssencePlayerFrame, "Setup", function()
					if wasrun then return end
					wasrun = true
					MoveAny:RegisterWidget({
						["name"] = "EssencePlayerFrame",
						["lstr"] = "LID_ESSENCEPLAYERFRAME",
						["userplaced"] = true,
						["secure"] = true,
						["soft"] = true,
					})
				end)

				MoveAny:After(4, function()
					if not wasrun then
						MoveAny:RegisterWidget({
							["name"] = "EssencePlayerFrame",
							["lstr"] = "LID_ESSENCEPLAYERFRAME",
							["userplaced"] = true,
							["secure"] = true,
							["soft"] = true,
						})
					end
				end, "LoadAddon1")
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsValidFrame(PaladinPowerBarFrame) and MoveAny:IsEnabled("PALADINPOWERBARFRAME", false) and class == "PALADIN" then
				MoveAny:RegisterWidget({
					["name"] = "PaladinPowerBarFrame",
					["lstr"] = "LID_PALADINPOWERBARFRAME",
					["userplaced"] = true,
					["secure"] = true,
					["soft"] = true,
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsValidFrame(PaladinPowerBar) and MoveAny:IsEnabled("PALADINPOWERBAR", false) and class == "PALADIN" then
				MoveAny:RegisterWidget({
					["name"] = "PaladinPowerBar",
					["lstr"] = "LID_PALADINPOWERBAR",
					["userplaced"] = true,
					["secure"] = true,
					["soft"] = true,
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if PlayerFrameBackground and MoveAny:IsEnabled("PLAYERFRAMEBACKGROUND", false) then
				MoveAny:RegisterWidget({
					["name"] = "PlayerFrameBackground",
					["lstr"] = "LID_PLAYERFRAMEBACKGROUND",
					["userplaced"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if PlayerLevelText and MoveAny:IsEnabled("PLAYERLEVELTEXT", false) then
				MoveAny:RegisterWidget({
					["name"] = "PlayerLevelText",
					["lstr"] = "LID_PLAYERLEVELTEXT",
					["userplaced"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("PLAYERFRAME", false) then
				MoveAny:RegisterWidget({
					["name"] = "PlayerFrame",
					["lstr"] = "LID_PLAYERFRAME",
					["userplaced"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("PLAYERFRAMEGROUPINDICATOR", false) then
				MoveAny:RegisterWidget({
					["name"] = "PlayerFrameGroupIndicator",
					["lstr"] = "LID_PLAYERFRAMEGROUPINDICATOR",
					["userplaced"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("TARGETFRAMENAMEBACKGROUND", false) then
				MoveAny:RegisterWidget({
					["name"] = "TargetFrameNameBackground",
					["lstr"] = "LID_TARGETFRAMENAMEBACKGROUND",
					["userplaced"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("TargetFrameNumericalThreat", false) then
				MoveAny:RegisterWidget({
					["name"] = "TargetFrameNumericalThreat",
					["lstr"] = "LID_TargetFrameNumericalThreat",
					["userplaced"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("TARGETFRAMEBUFFMOVER", false) then
				if MoveAny:IsEnabled("TARGETFRAME", false) then
					function MoveAny:UpdateTargetBuffs()
						for i, bb in pairs(MoveAny:UpdateTargetFrameBuffs()) do
							MoveAny:UpdateChildBuffs(bb, "TargetFrameBuffMover")
						end

						if TargetFrameBuffMover and TargetFrameBuffMover.Update then TargetFrameBuffMover:Update("MenuOptions") end
					end

					MoveAny:RegisterTargetFrameMover("target", "TargetFrameBuffMover", "LID_TARGETFRAMEBUFFMOVER", "UpdateTargetFrameBuffs", "TargetFrame", "MABUFF")
				else
					if msgOnce["TargetFrameBuffMover"] == nil then
						msgOnce["TargetFrameBuffMover"] = true
						MoveAny:INFO("TARGETFRAME must be enabled in MoveAny, when you have TargetFrame Buff enabled in MoveAny.")
						if MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS" then MoveAny:MSG("If TARGETFRAME is enabled in Blizzard-Editmode, you need to disable it there in the Blizzard-Editmode") end
					end
				end
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("TARGETFRAMEDEBUFFMOVER", false) then
				if MoveAny:IsEnabled("TARGETFRAME", false) then
					function MoveAny:UpdateTargetDebuffs()
						for i, bb in pairs(MoveAny:UpdateTargetFrameDebuffs()) do
							MoveAny:UpdateChildBuffs(bb, "TargetFrameDebuffMover")
						end

						if TargetFrameDebuffMover and TargetFrameDebuffMover.Update then TargetFrameDebuffMover:Update("MenuOptions") end
					end

					MoveAny:RegisterTargetFrameMover("target", "TargetFrameDebuffMover", "LID_TARGETFRAMEDEBUFFMOVER", "UpdateTargetFrameDebuffs", "TargetFrame", "MADEBUFF")
				else
					if msgOnce["TARGETFRAMEDEBUFFMOVER"] == nil then
						msgOnce["TARGETFRAMEDEBUFFMOVER"] = true
						MoveAny:INFO("TARGETFRAME must be enabled in MoveAny, when you have TARGETFRAME DEBUFF enabled in MoveAny.")
						if MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS" then MoveAny:INFO("If TARGETFRAME is enabled in Blizzard-Editmode, you need to disable it there in the Blizzard-Editmode") end
					end
				end
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("TARGETFRAMETOTBUFFMOVER", false) then
				if MoveAny:IsEnabled("TARGETFRAME", false) then
					function MoveAny:UpdateTargetToTBuffs()
						for i, bb in pairs(MoveAny:UpdateTargetFrameToTBuffs()) do
							MoveAny:UpdateChildBuffs(bb, "TargetFrameToTBuffMover")
						end

						if TargetFrameToTBuffMover and TargetFrameToTBuffMover.Update then TargetFrameToTBuffMover:Update("MenuOptions") end
					end

					MoveAny:RegisterTargetFrameMover("target", "TargetFrameToTBuffMover", "LID_TARGETFRAMETOTBUFFMOVER", "UpdateTargetFrameToTBuffs", "TargetFrameToT", "MABUFF")
				else
					if msgOnce["TARGETFRAMEBUFFMOVER"] == nil then
						msgOnce["TARGETFRAMEBUFFMOVER"] = true
						MoveAny:INFO("TARGETFRAME must be enabled in MoveAny, when you have TARGETFRAME BUFF enabled in MoveAny.")
						if MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS" then MoveAny:INFO("If TARGETFRAME is enabled in Blizzard-Editmode, you need to disable it there in the Blizzard-Editmode") end
					end
				end
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("TARGETFRAMETOTDEBUFFMOVER", false) then
				if MoveAny:IsEnabled("TARGETFRAME", false) then
					function MoveAny:UpdateTargetToTDebuffs()
						for i, bb in pairs(MoveAny:UpdateTargetFrameToTDebuffs()) do
							MoveAny:UpdateChildBuffs(bb, "TargetFrameToTDebuffMover")
						end

						if TargetFrameToTDebuffMover and TargetFrameToTDebuffMover.Update then TargetFrameToTDebuffMover:Update("MenuOptions") end
					end

					MoveAny:RegisterTargetFrameMover("target", "TargetFrameToTDebuffMover", "LID_TARGETFRAMETOTDEBUFFMOVER", "UpdateTargetFrameToTDebuffs", "TargetFrameToT", "MADEBUFF")
				else
					if msgOnce["TARGETFRAMETOTDEBUFFMOVER"] == nil then
						msgOnce["TARGETFRAMETOTDEBUFFMOVER"] = true
						MoveAny:INFO("TARGETFRAME must be enabled in MoveAny, when you have TARGETFRAME TOT DEBUFF enabled in MoveAny.")
						if MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS" then MoveAny:INFO("If TARGETFRAME is enabled in Blizzard-Editmode, you need to disable it there in the Blizzard-Editmode") end
					end
				end
			end
		end)

		MoveAny.LoadMark("widgets 2 ClassBars-PlayerFrame")
		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("TARGETFRAME", false) then
				if ComboFrame then
					local function SyncComboScale(scale)
						if scale and type(scale) == "number" and scale > 0 and MoveAny:CanModify(ComboFrame) then
							(ComboFrame.SetScaleBase or ComboFrame.SetScale)(ComboFrame, scale)
						end
					end

					if not maHooked.TargetComboSync then
						maHooked.TargetComboSync = true
						_G.hooksecurefunc(TargetFrame, TargetFrame.SetScaleBase and "SetScaleBase" or "SetScale", function(sel, scale)
							if not MoveAny:IsEnabled("TARGETFRAME", false) then return end
							if not MoveAny:CanModify(sel) then return end
							SyncComboScale(scale)
						end)

						_G.hooksecurefunc(TargetFrame, "SetAlpha", function(sel, alpha)
							if not MoveAny:IsEnabled("TARGETFRAME", false) then return end
							ComboFrame:SetAlpha(alpha)
						end)
					end

					SyncComboScale(TargetFrame:GetScale())
					ComboFrame:SetAlpha(TargetFrame:GetAlpha())
				end

				MoveAny:RegisterWidget({
					["name"] = "TargetFrame",
					["lstr"] = "LID_TARGETFRAME",
					["userplaced"] = true,
					["editModeKeys"] = {"TARGETFRAME", "TARGETFRAMESPELLBAR", "TARGETFRAMEBUFFMOVER", "TARGETFRAMEDEBUFFMOVER", "TARGETFRAMETOTBUFFMOVER", "TARGETFRAMETOTDEBUFFMOVER"}
				})
			end
		end)

		if FocusFrame then
			MoveAny:AddElementLoader(function()
				if MoveAny:IsEnabled("FOCUSFRAMEBUFFMOVER", false) then
					if MoveAny:IsEnabled("FOCUSFRAME", false) then
						function MoveAny:UpdateFocusBuffs()
							for i, bb in pairs(MoveAny:UpdateFocusFrameBuffs()) do
								MoveAny:UpdateChildBuffs(bb, "FocusFrameBuffMover")
							end

							if FocusFrameBuffMover and FocusFrameBuffMover.Update then FocusFrameBuffMover:Update("MenuOptions") end
						end

						MoveAny:RegisterTargetFrameMover("focus", "FocusFrameBuffMover", "LID_FOCUSFRAMEBUFFMOVER", "UpdateFocusFrameBuffs", "FocusFrame", "MABUFF")
					else
						if msgOnce["FocusFrameBuffMover"] == nil then
							msgOnce["FocusFrameBuffMover"] = true
							MoveAny:INFO("FOCUSFRAME must be enabled in MoveAny, when you have FocusFrame Buff enabled in MoveAny.")
							if MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS" then MoveAny:MSG("If FOCUSFRAME is enabled in Blizzard-Editmode, you need to disable it there in the Blizzard-Editmode") end
						end
					end
				end
			end)

			MoveAny:AddElementLoader(function()
				if MoveAny:IsEnabled("FOCUSFRAMEDEBUFFMOVER", false) then
					if MoveAny:IsEnabled("FOCUSFRAME", false) then
						function MoveAny:UpdateFocusDebuffs()
							for i, bb in pairs(MoveAny:UpdateFocusFrameDebuffs()) do
								MoveAny:UpdateChildBuffs(bb, "FocusFrameDebuffMover")
							end

							if FocusFrameDebuffMover and FocusFrameDebuffMover.Update then FocusFrameDebuffMover:Update("MenuOptions") end
						end

						MoveAny:RegisterTargetFrameMover("focus", "FocusFrameDebuffMover", "LID_FOCUSFRAMEDEBUFFMOVER", "UpdateFocusFrameDebuffs", "FocusFrame", "MADEBUFF")
					else
						if msgOnce["FOCUSFRAMEDEBUFFMOVER"] == nil then
							msgOnce["FOCUSFRAMEDEBUFFMOVER"] = true
							MoveAny:INFO("FOCUSFRAME must be enabled in MoveAny, when you have FOCUSFRAME DEBUFF enabled in MoveAny.")
							if MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS" then MoveAny:INFO("If FOCUSFRAME is enabled in Blizzard-Editmode, you need to disable it there in the Blizzard-Editmode") end
						end
					end
				end
			end)

			MoveAny:AddElementLoader(function()
				if MoveAny:IsEnabled("FOCUSFRAMETOTBUFFMOVER", false) then
					if MoveAny:IsEnabled("FOCUSFRAME", false) then
						function MoveAny:UpdateFocusToTBuffs()
							for i, bb in pairs(MoveAny:UpdateFocusFrameToTBuffs()) do
								MoveAny:UpdateChildBuffs(bb, "FocusFrameToTBuffMover")
							end

							if FocusFrameToTBuffMover and FocusFrameToTBuffMover.Update then FocusFrameToTBuffMover:Update("MenuOptions") end
						end

						MoveAny:RegisterTargetFrameMover("focus", "FocusFrameToTBuffMover", "LID_FOCUSFRAMETOTBUFFMOVER", "UpdateFocusFrameToTBuffs", "FocusFrameToT", "MABUFF")
					else
						if msgOnce["FOCUSFRAMEBUFFMOVER"] == nil then
							msgOnce["FOCUSFRAMEBUFFMOVER"] = true
							MoveAny:INFO("FOCUSFRAME must be enabled in MoveAny, when you have FOCUSFRAME BUFF enabled in MoveAny.")
							if MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS" then MoveAny:INFO("If FOCUSFRAME is enabled in Blizzard-Editmode, you need to disable it there in the Blizzard-Editmode") end
						end
					end
				end
			end)

			MoveAny:AddElementLoader(function()
				if MoveAny:IsEnabled("FOCUSFRAMETOTDEBUFFMOVER", false) then
					if MoveAny:IsEnabled("FOCUSFRAME", false) then
						function MoveAny:UpdateFocusToTDebuffs()
							for i, bb in pairs(MoveAny:UpdateFocusFrameToTDebuffs()) do
								MoveAny:UpdateChildBuffs(bb, "FocusFrameToTDebuffMover")
							end

							if FocusFrameToTDebuffMover and FocusFrameToTDebuffMover.Update then FocusFrameToTDebuffMover:Update("MenuOptions") end
						end

						MoveAny:RegisterTargetFrameMover("focus", "FocusFrameToTDebuffMover", "LID_FOCUSFRAMETOTDEBUFFMOVER", "UpdateFocusFrameToTDebuffs", "FocusFrameToT", "MADEBUFF")
					else
						if msgOnce["FOCUSFRAMETOTDEBUFFMOVER"] == nil then
							msgOnce["FOCUSFRAMETOTDEBUFFMOVER"] = true
							MoveAny:INFO("FOCUSFRAME must be enabled in MoveAny, when you have FOCUSFRAME TOT DEBUFF enabled in MoveAny.")
							if MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS" then MoveAny:INFO("If FOCUSFRAME is enabled in Blizzard-Editmode, you need to disable it there in the Blizzard-Editmode") end
						end
					end
				end
			end)
		end

		MoveAny:AddElementLoader(function()
			if (FocusFrame and MoveAny:IsEnabled("FOCUSFRAME", false)) or (FocusFrame and FocusFrameSpellBar and MoveAny:IsEnabled("FOCUSFRAMESPELLBAR", false)) then
				MoveAny:RegisterWidget({
					["name"] = "FocusFrame",
					["lstr"] = "LID_FOCUSFRAME",
					["userplaced"] = true,
					["editModeKeys"] = {"FOCUSFRAME", "FOCUSFRAMESPELLBAR", "FOCUSFRAMEBUFFMOVER", "FOCUSFRAMEDEBUFFMOVER", "FOCUSFRAMETOTBUFFMOVER", "FOCUSFRAMETOTDEBUFFMOVER"}
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("PETBAR", false) then
				if PetActionBar then
					MoveAny:RegisterWidget({
						["name"] = "PetActionBar",
						["lstr"] = "LID_PETBAR",
						["editModeReload"] = function()
							if MoveAny.InitPetBar then MoveAny:InitPetBar() end
						end,
					})
				else
					MoveAny:RegisterWidget({
						["name"] = "MAPetBar",
						["lstr"] = "LID_PETBAR"
					})
				end
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("STANCEBARANCHOR", false) and not StanceBarAnchor and MoveAny.InitStanceBar then MoveAny:InitStanceBar() end
			if MoveAny:IsEnabled("STANCEBARANCHOR", false) and StanceBar then
				MoveAny:SetupStanceBarAnchorButtons()
				MoveAny:RegisterWidget({
					["name"] = "StanceBarAnchor",
					["lstr"] = "LID_STANCEBARANCHOR",
					["secure"] = true,
					["userplaced"] = true,
					["editModeReload"] = function()
						if not StanceBarAnchor then
							MoveAny:InitStanceBar()
							MoveAny:SetupStanceBarAnchorButtons()
						end
					end,
					["onRelease"] = function() MoveAny:RestoreWidgetState("StanceBar", StanceBar) end,
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if PossessActionBar then
				if MoveAny:IsEnabled("POSSESSBAR", false) then
					MoveAny:RegisterWidget({
						["name"] = "PossessActionBar",
						["lstr"] = "LID_POSSESSBAR"
					})
				end
			elseif PossessBarFrame then
				if MoveAny:IsEnabled("POSSESSBAR", false) then
					if PossessBarFrame then PossessBarFrame:SetParent(MoveAny:GetMainPanel()) end
					MoveAny:RegisterWidget({
						["name"] = "PossessBarFrame",
						["lstr"] = "LID_POSSESSBAR"
					})
				end
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("LEAVEVEHICLE", false) then
				if MainMenuBar then
					if MainMenuBarVehicleLeaveButton then SafeKeepParent(MainMenuBarVehicleLeaveButton, MoveAny:GetMainPanel(), ma_set_parent, "SetParent LeaveVehicle") end
					if UnitInVehicle and UnitOnTaxi then
						function MoveAny:UpdateVehicleLeaveButton()
							if not MainMenuBarVehicleLeaveButton or not MoveAny:IsEnabled("LEAVEVEHICLE", false) then return end
							if UnitInVehicle("player") or UnitOnTaxi("player") then
								MainMenuBarVehicleLeaveButton:SetAlpha(1)
							else
								MainMenuBarVehicleLeaveButton:SetAlpha(0)
							end
						end

						if not maHooked.vehicleLeaveEvent then
							maHooked.vehicleLeaveEvent = true
							local vlbFrame = CreateFrame("Frame")
							MoveAny:RegisterEvent(vlbFrame, "UNIT_ENTERED_VEHICLE", "player")
							MoveAny:RegisterEvent(vlbFrame, "UNIT_EXITED_VEHICLE", "player")
							MoveAny:RegisterEvent(vlbFrame, "VEHICLE_UPDATE")
							MoveAny:RegisterEvent(vlbFrame, "PLAYER_CONTROL_LOST")
							MoveAny:RegisterEvent(vlbFrame, "PLAYER_CONTROL_GAINED")
							MoveAny:RegisterEvent(vlbFrame, "PLAYER_ENTERING_WORLD")
							vlbFrame:SetScript("OnEvent", function() MoveAny:UpdateVehicleLeaveButton() end)
						end

						MoveAny:UpdateVehicleLeaveButton()
					end
				end

				MoveAny:RegisterWidget({
					["name"] = "MainMenuBarVehicleLeaveButton",
					["lstr"] = "LID_LEAVEVEHICLE"
				})
			end
		end)

		C_Timer.After(0, function()
			if ExtraAbilityContainer then
				if MoveAny:IsEnabled("EXTRAABILITYCONTAINER", false) then
					if MoveAny:IsEnabledBartender4("ExtraActionBar") then
						MoveAny:WARN("Bartender4 is enabled and you enabled ExtraAbilityContainer, only 1 addon should move the ExtraAbilityContainer!")
					else
						if not maHooked.ExtraAbilityContainerParent then
							maHooked.ExtraAbilityContainerParent = true
							_G.hooksecurefunc(ExtraAbilityContainer, "SetParent", function(sel)
								if not MoveAny:IsEnabled("EXTRAABILITYCONTAINER", false) then return end
								SafeKeepParent(sel, MoveAny:GetMainPanel(), ma_set_parent, "ExtraAbilityContainer SetParent")
							end)
						end

						SafeKeepParent(ExtraAbilityContainer, MoveAny:GetMainPanel(), ma_set_parent, "ExtraAbilityContainer SetParent")
						MoveAny:RegisterWidget({
							["name"] = "ExtraAbilityContainer",
							["lstr"] = "LID_EXTRAABILITYCONTAINER",
							["userplaced"] = true
						})
					end
				end
			elseif ExtraActionBarFrame then
				if MoveAny:IsEnabled("ExtraActionBarFrame", true) then
					if MoveAny:IsEnabledBartender4("ExtraActionBar") then
						MoveAny:WARN("Bartender4 is enabled and you enabled ExtraAbilityContainer, only 1 addon should move the ExtraAbilityContainer!")
					else
						SafeKeepParent(ExtraActionBarFrame, UIParent, ma_set_parent, "ExtraActionBarFrame SetParent")
						MoveAny:RegisterWidget({
							["name"] = "ExtraActionBarFrame",
							["lstr"] = "LID_ExtraActionBarFrame",
							["userplaced"] = true
						})

						MoveAny:SetPoint(ExtraActionBarFrame, "CENTER", MainMenuBar, "CENTER", 0, 0)
					end
				end
			elseif ExtraActionButton1 then
				if MoveAny:IsEnabled("ExtraActionButton1", true) then
					if MoveAny:IsEnabledBartender4("ExtraActionBar") then
						MoveAny:WARN("Bartender4 is enabled and you enabled ExtraAbilityContainer, only 1 addon should move the ExtraAbilityContainer!")
					else
						if not maHooked.ExtraActionButton1Parent then
							maHooked.ExtraActionButton1Parent = true
							_G.hooksecurefunc(ExtraActionButton1, "SetParent", function(sel)
								if not MoveAny:IsEnabled("ExtraActionButton1", true) then return end
								SafeKeepParent(sel, UIParent, ma_set_parent, "ExtraActionButton1 SetParent")
							end)
						end

						SafeKeepParent(ExtraActionButton1, UIParent, ma_set_parent, "ExtraActionButton1 SetParent")
						MoveAny:RegisterWidget({
							["name"] = "ExtraActionButton1",
							["lstr"] = "LID_ExtraActionButton1",
							["userplaced"] = true
						})
					end
				end
			end
		end)

		MoveAny.LoadMark("widgets 3 TargetFrame-StanceBar")
		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("TALKINGHEAD", false) and TalkingHeadFrame then
				MoveAny:RegisterWidget({
					["name"] = "TalkingHeadFrame",
					["lstr"] = "LID_TALKINGHEAD",
					["secure"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if OverrideActionBar and MoveAny:IsEnabled("OVERRIDEACTIONBAR", false) then
				MoveAny:RegisterWidget({
					["name"] = "OverrideActionBar",
					["lstr"] = "LID_OVERRIDEACTIONBAR"
				})
			end
		end)

		if MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS" then
			local ABNames = {}
			if MainActionBar then
				ABNames[1] = "MainActionBar"
			else
				ABNames[1] = "MainMenuBar"
			end

			if MoveAny:GetWoWBuild() == "MISTS" then
				ABNames[2] = "MultiBarBottomLeft"
				ABNames[3] = "MultiBarRight"
				ABNames[4] = "MultiBarLeft"
				ABNames[5] = "MultiBarBottomRight"
				ABNames[6] = "MultiBar" .. 5
				ABNames[7] = "MultiBar" .. 6
				ABNames[8] = "MultiBar" .. 7
			else
				ABNames[2] = "MultiBarBottomLeft"
				ABNames[3] = "MultiBarBottomRight"
				ABNames[4] = "MultiBarRight"
				ABNames[5] = "MultiBarLeft"
				ABNames[6] = "MultiBar" .. 5
				ABNames[7] = "MultiBar" .. 6
				ABNames[8] = "MultiBar" .. 7
			end

			for i = 1, 8 do
				MoveAny:AddElementLoader(function()
					if ABNames[i] and MoveAny:IsEnabled("ACTIONBAR" .. i, false) then
						local name = ABNames[i]
						local lstr = "LID_ACTIONBAR" .. i
						MoveAny:RegisterWidget({
							["name"] = name,
							["lstr"] = lstr,
							["secure"] = true,
							["userplaced"] = true,
						})

						local ab = _G[name]
						if ab then
							for x = 1, 12 do
								local abtn = _G[name .. "Button" .. x]
								if i == 1 then abtn = _G["ActionButton" .. x] end
								if abtn then
									MoveAny:RegisterChildAlphaFrame(abtn, ab)
									MoveAny:AddAbBtns(ab, abtn)
								else
									MoveAny:ERR("ACTION BUTTON NOT FOUND " .. name)
								end
							end
						end

						local bar = _G[name]
						if bar then
							hooksecurefunc(bar, bar.SetPointBase and "SetPointBase" or "SetPoint", function(sel, ...)
								if ma_uab_setpoint[sel] then return end
								ma_uab_setpoint[sel] = true
								MoveAny:UpdateActionBar(bar, "LoadAddon")
								ma_uab_setpoint[sel] = false
							end)

							hooksecurefunc(bar, "SetSize", function(sel, ...)
								if InCombatLockdown() and sel:IsProtected() then return false end
								if ma_uab_setsize[sel] then return end
								ma_uab_setsize[sel] = true
								MoveAny:UpdateActionBar(bar, "LoadAddon2")
								ma_uab_setsize[sel] = false
							end)

							MoveAny:UpdateActionBar(bar, "LoadAddon3")
						end
					end
				end)
			end
		end

		MoveAny:AddElementLoader(function()
			if (MoveAny:GetWoWBuild() ~= "RETAIL" and MoveAny:GetWoWBuild() ~= "CLASSIC" and MoveAny:GetWoWBuild() ~= "TBC" and MoveAny:GetWoWBuild() ~= "MISTS") and MoveAny:AnyActionbarEnabled() then
				for i = 1, 10 do
					if i ~= 2 and (((i == 1 or i == 5 or i == 6) and MoveAny:IsEnabled("ACTIONBARS", false)) or MoveAny:IsEnabled("ACTIONBAR" .. i, false)) then
						MoveAny:RegisterWidget({
							["name"] = "MAActionBar" .. i,
							["lstr"] = "LID_ACTIONBAR" .. i
						})
					end
				end

				MoveAny:After(1, function()
					local maxWidth = VERTICAL_MULTI_BAR_WIDTH * 2 + VERTICAL_MULTI_BAR_HORIZONTAL_SPACING
					local topLimit = MinimapCluster:GetBottom() + 20
					local bottomLimit = UIParent:GetBottom() + 8
					if MultiBarBottomRight and maxWidth and MultiBarBottomRight:IsShown() and MultiBarBottomRight:GetRight() and UIParent:GetRight() and MultiBarBottomRight:GetRight() >= UIParent:GetRight() - maxWidth - 16 then
						bottomLimit = MultiBarBottomRight:GetTop() + 8
					else
						bottomLimit = MainMenuBarArtFrame:GetTop() + 24
					end

					local availableSpace = topLimit - bottomLimit
					local contentHeight = VERTICAL_MULTI_BAR_HEIGHT
					local scale = 1
					if contentHeight > availableSpace then scale = availableSpace / contentHeight end
					if scale < 0 and SHOW_MULTI_ACTIONBAR_3 == "1" and MoveAny:IsEnabled("ACTIONBAR" .. 4, false) then
						MoveAny:INFO("Please disable Actionbar4 in ESC -> Options -> Actionbar4, to get rid of the error.")
						MoveAny:INFO("Actionbar4 will still be shown.")
					end
				end, "Loadaddon 123")
			end
		end, true)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("ENDCAPS", false) then
				local MA_LeftEndCap = CreateFrame("FRAME", "MA_LeftEndCap", MoveAny:GetMainPanel())
				MA_LeftEndCap.tex = MA_LeftEndCap:CreateTexture("MA_LeftEndCap.tex", "OVERLAY")
				MA_LeftEndCap.tex:SetAllPoints(MA_LeftEndCap)
				local MA_RightEndCap = CreateFrame("FRAME", "MA_RightEndCap", MoveAny:GetMainPanel())
				MA_RightEndCap.tex = MA_RightEndCap:CreateTexture("MA_RightEndCap.tex", "OVERLAY")
				MA_RightEndCap.tex:SetAllPoints(MA_RightEndCap)
				local factionGroup = UnitFactionGroup("player")
				if MainActionBar and MainActionBar.EndCaps then
					local leftCap = MainActionBar.EndCaps.LeftEndCap
					local rightCap = MainActionBar.EndCaps.RightEndCap
					MA_LeftEndCap:SetSize(leftCap:GetSize())
					MA_LeftEndCap.tex:SetTexCoord((leftCap.Texture or leftCap):GetTexCoord())
					MA_RightEndCap:SetSize(rightCap:GetSize())
					MA_RightEndCap.tex:SetTexCoord((rightCap.Texture or rightCap):GetTexCoord())
					if factionGroup and factionGroup ~= "Neutral" then
						if factionGroup == "Alliance" then
							MA_LeftEndCap.tex:SetAtlas("ui-hud-actionbar-gryphon-left")
							MA_RightEndCap.tex:SetAtlas("ui-hud-actionbar-gryphon-right")
						elseif factionGroup == "Horde" then
							MA_LeftEndCap.tex:SetAtlas("ui-hud-actionbar-wyvern-left")
							MA_RightEndCap.tex:SetAtlas("ui-hud-actionbar-wyvern-right")
						end
					end

					if MainActionBar.EndCaps then MainActionBar.EndCaps:SetParent(MoveAny:GetHidden()) end
					if MainActionBar.BorderArt then MainActionBar.BorderArt:SetParent(MoveAny:GetHidden()) end
				elseif MainMenuBar and MainMenuBar.EndCaps then
					MA_LeftEndCap:SetSize(MainMenuBar.EndCaps.LeftEndCap:GetSize())
					MA_LeftEndCap.tex:SetTexCoord(MainMenuBar.EndCaps.LeftEndCap:GetTexCoord())
					MA_RightEndCap:SetSize(MainMenuBar.EndCaps.RightEndCap:GetSize())
					MA_RightEndCap.tex:SetTexCoord(MainMenuBar.EndCaps.RightEndCap:GetTexCoord())
					if factionGroup and factionGroup ~= "Neutral" then
						if factionGroup == "Alliance" then
							MA_LeftEndCap.tex:SetAtlas("ui-hud-actionbar-gryphon-left")
							MA_RightEndCap.tex:SetAtlas("ui-hud-actionbar-gryphon-right")
						elseif factionGroup == "Horde" then
							MA_LeftEndCap.tex:SetAtlas("ui-hud-actionbar-wyvern-left")
							MA_RightEndCap.tex:SetAtlas("ui-hud-actionbar-wyvern-right")
						end
					end

					if MainMenuBar.EndCaps then MainMenuBar.EndCaps:SetParent(MoveAny:GetHidden()) end
					if MainMenuBar.BorderArt then MainMenuBar.BorderArt:SetParent(MoveAny:GetHidden()) end
				end

				if MainMenuBar and MainMenuBarLeftEndCap then
					MA_LeftEndCap:SetSize(MainMenuBarLeftEndCap:GetSize())
					MA_LeftEndCap.tex:SetTexture(MainMenuBarLeftEndCap:GetTexture())
					MA_LeftEndCap.tex:SetTexCoord(MainMenuBarLeftEndCap:GetTexCoord())
					MA_RightEndCap:SetSize(MainMenuBarRightEndCap:GetSize())
					MA_RightEndCap.tex:SetTexture(MainMenuBarRightEndCap:GetTexture())
					MA_RightEndCap.tex:SetTexCoord(MainMenuBarRightEndCap:GetTexCoord())
					MainMenuBarLeftEndCap:SetParent(MoveAny:GetHidden())
					MainMenuBarRightEndCap:SetParent(MoveAny:GetHidden())
				end

				MA_LeftEndCap:SetFrameLevel(10)
				MA_RightEndCap:SetFrameLevel(10)
				MA_LeftEndCap.tex:SetDrawLayer("OVERLAY", 2)
				MA_RightEndCap.tex:SetDrawLayer("OVERLAY", 2)
				MA_LeftEndCap:SetPoint("CENTER", MoveAny:GetMainPanel(), "CENTER", 0, 0)
				MA_RightEndCap:SetPoint("CENTER", MoveAny:GetMainPanel(), "CENTER", 0, 0)
				MoveAny:RegisterWidget({
					["name"] = "MA_LeftEndCap",
					["lstr"] = "LID_ENDCAPLEFT",
				})

				MoveAny:RegisterWidget({
					["name"] = "MA_RightEndCap",
					["lstr"] = "LID_ENDCAPRIGHT",
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("BLIZZARDACTIONBUTTONSART", false) and MainMenuBarTexture0 then
				local MA_BlizzArt = CreateFrame("FRAME", "MA_BlizzArt", MoveAny:GetMainPanel())
				for i = 0, 1 do
					local blizzpart = MA_BlizzArt:CreateTexture("MA_BlizzArt.part" .. i, "OVERLAY")
					local art = _G["MainMenuBarTexture" .. i]
					local ssw, ssh = 256, 43
					blizzpart:SetPoint("LEFT", MA_BlizzArt, "LEFT", i * ssw, 0)
					blizzpart:SetSize(ssw, ssh)
					blizzpart:SetTexture(art:GetTexture())
					blizzpart:SetTexCoord(art:GetTexCoord())
					blizzpart:SetDrawLayer("ARTWORK", 0)
					MA_BlizzArt:SetSize(ssw * 2, ssh)
					MA_BlizzArt["part" .. i] = blizzpart
				end

				MA_BlizzArt:SetFrameLevel(0)
				MA_BlizzArt:SetPoint("CENTER", MoveAny:GetMainPanel(), "CENTER", 0, 0)
				MoveAny:RegisterWidget({
					["name"] = "MA_BlizzArt",
					["lstr"] = "LID_BLIZZARDACTIONBUTTONSART",
				})
			end
		end)

		for i = 1, 10 do
			MoveAny:AddElementLoader(function()
				if MoveAny:IsEnabled("CHATBUTTONFRAME" .. i, false) then
					local cbf = _G["ChatFrame" .. i .. "ButtonFrame"]
					cbf:EnableMouse(true)
					MoveAny:RegisterWidget({
						["name"] = "ChatFrame" .. i .. "ButtonFrame",
						["lstr"] = "LID_CHATBUTTONFRAME" .. i,
					})

					if i == 1 then
						if ChatFrameMenuButton then
							ChatFrameMenuButton:SetFrameLevel(10)
							ChatFrameMenuButton:SetParent(cbf)
							MoveAny:RegisterChildAlphaFrame(ChatFrameMenuButton, cbf)
						end

						if ChatFrameChannelButton then
							ChatFrameChannelButton:SetFrameLevel(10)
							ChatFrameChannelButton:SetParent(cbf)
							MoveAny:RegisterChildAlphaFrame(ChatFrameChannelButton, cbf)
						end
					end
				end
			end)
		end

		for i = 1, 12 do
			MoveAny:AddElementLoader(function()
				if MoveAny:IsEnabled("CHATEDITBOX", false) then
					local ceb = _G["ChatFrame" .. i .. "EditBox"]
					if ceb then
						local cebClampKey = "ChatEditBox SetClampRectInsets " .. i
						hooksecurefunc(ceb, "SetClampRectInsets", function(sel, al, ar, at, ab)
							if ma_setclamprectinsets[sel] then return end
							if MoveAny:CanAccessValues(al, ar, at, ab) and al == 2 and ar == 2 and at == 2 and ab == 2 then return end
							MoveAny:SafeSetClampRectInsets(sel, 2, 2, 2, 2, ma_setclamprectinsets, cebClampKey)
						end)

						MoveAny:SafeSetClampRectInsets(ceb, 2, 2, 2, 2, ma_setclamprectinsets, cebClampKey)
					end
				end
			end)
		end

		MoveAny.LoadMark("widgets 4 TalkingHead-EndCaps")
		for i = 1, 12 do
			MoveAny:AddElementLoader(function()
				if MoveAny:IsEnabled("CHATEDITBOX", false) and _G["ChatFrame" .. i .. "Tab"] and _G["ChatFrame" .. i .. "Tab"]:IsShown() then
					MoveAny:RegisterWidget({
						["name"] = "ChatFrame" .. i .. "EditBox",
						["lstr"] = "LID_CHATEDITBOX",
						["lstri"] = i,
					})
				end
			end)

			MoveAny:AddElementLoader(function()
				if MoveAny:IsEnabled("CHATTAB", false) and _G["ChatFrame" .. i .. "Tab"] and _G["ChatFrame" .. i .. "Tab"]:IsShown() then
					MoveAny:RegisterWidget({
						["name"] = "ChatFrame" .. i .. "Tab",
						["lstr"] = "LID_CHATTAB",
						["lstri"] = i,
					})
				end
			end)
		end

		MoveAny:AddElementLoader(function()
			if QuickJoinToastButton and MoveAny:IsEnabled("CHATQUICKJOIN", false) then
				QuickJoinToastButton:SetFrameLevel(10)
				MoveAny:RegisterWidget({
					["name"] = "QuickJoinToastButton",
					["lstr"] = "LID_CHATQUICKJOIN"
				})
			end
		end)

		for x = 1, 10 do
			local cf = _G["ChatFrame" .. x]
			MoveAny:AddElementLoader(function()
				if cf then
					local cleft = -34
					local cright = 2
					local ctop = 22
					local cbottom = -34
					if MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS" then cright = 16 end
					if MoveAny:IsEnabled("CHATBUTTONFRAME" .. x, false) then cleft = -2 end
					if MoveAny:IsEnabled("CHATEDITBOX", false) then cbottom = -4 end
					if x == 1 and QuickJoinToastButton and not MoveAny:IsEnabled("CHATQUICKJOIN", false) and not MoveAny:IsEnabled("CHATBUTTONFRAME1", false) then
						local buttonLeft, buttonRight = QuickJoinToastButton:GetLeft(), QuickJoinToastButton:GetRight()
						local buttonTop, buttonBottom = QuickJoinToastButton:GetTop(), QuickJoinToastButton:GetBottom()
						local chatLeft, chatRight = cf:GetLeft(), cf:GetRight()
						local chatTop, chatBottom = cf:GetTop(), cf:GetBottom()
						local buttonScale, chatScale = QuickJoinToastButton:GetEffectiveScale(), cf:GetEffectiveScale()
						if buttonLeft and buttonRight and buttonTop and buttonBottom and chatLeft and chatRight and chatTop and chatBottom and MoveAny:CanAccessValues(buttonLeft, buttonRight, buttonTop, buttonBottom, chatLeft, chatRight, chatTop, chatBottom, buttonScale, chatScale) then
							local ratio = buttonScale / chatScale
							cleft = math.min(cleft, buttonLeft * ratio - chatLeft)
							cright = math.max(cright, buttonRight * ratio - chatRight)
							ctop = math.max(ctop, buttonTop * ratio - chatTop)
							cbottom = math.min(cbottom, buttonBottom * ratio - chatBottom)
						end
					end

					local cfTab = {}
					if MoveAny:IsEnabled("CHAT" .. x, false) then
						MoveAny:RegisterWidget({
							["name"] = "ChatFrame" .. x,
							["resizable"] = true,
							["lstr"] = "LID_CHAT",
							["lstri"] = x,
							["cleft"] = cleft,
							["cright"] = cright,
							["ctop"] = ctop,
							["cbottom"] = cbottom,
						})
					elseif cf.SetClampRectInsets and MoveAny:IsEnabled("CHAT" .. 1, false) then
						local cfClampKey = "ChatFrame SetClampRectInsets " .. x
						hooksecurefunc(cf, "SetClampRectInsets", function(sel, al, ar, at, ab)
							if cfTab[sel] then return end
							if MoveAny:CanAccessValues(al, ar, at, ab) and al == cleft and ar == cright and at == ctop and ab == cbottom then return end
							MoveAny:SafeSetClampRectInsets(sel, cleft, cright, ctop, cbottom, cfTab, cfClampKey)
						end)

						MoveAny:SafeSetClampRectInsets(cf, cleft, cright, ctop, cbottom, cfTab, cfClampKey)
					end
				end
			end)
		end

		MoveAny:AddElementLoader(function()
			if ActionBarUpButton and ActionBarDownButton and MoveAny:IsEnabled("MAPAGES", false) then
				local MAPages = CreateFrame("FRAME", "MAPages", MoveAny:GetMainPanel())
				local asw, ash = 18, 18
				MAPages:SetSize(asw, 2 * ash)
				MAPages:SetPoint("CENTER", 0, 0)
				ActionBarUpButton:SetParent(MAPages)
				ActionBarUpButton:ClearAllPoints()
				ActionBarUpButton:SetPoint("TOP", MAPages, "TOP", 0, 7)
				ActionBarDownButton:SetParent(MAPages)
				ActionBarDownButton:ClearAllPoints()
				ActionBarDownButton:SetPoint("BOTTOM", MAPages, "BOTTOM", 0, -8)
				MainMenuBarPageNumber:SetParent(MAPages)
				MainMenuBarPageNumber:ClearAllPoints()
				MainMenuBarPageNumber:SetPoint("LEFT", MAPages, "RIGHT", 4, 0)
				MoveAny:RegisterWidget({
					["name"] = "MAPages",
					["lstr"] = "LID_MAPAGES",
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("QUESTTIMERFRAME", false) then
				MoveAny:RegisterWidget({
					["name"] = "QuestTimerFrame",
					["lstr"] = "LID_QUESTTIMERFRAME",
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("QUESTTRACKER", false) then
				MoveAny:After(1, function()
					local name = GetUnitName("player") .. " - " .. GetRealmName()
					if MoveAny:IsAddOnLoaded("Questie") and QuestieConfig and QuestieConfig.profileKeys and QuestieConfig.profiles and QuestieConfig.profiles[QuestieConfig.profileKeys[name]] and QuestieConfig.profiles[QuestieConfig.profileKeys[name]].trackerEnabled then
						local questieHelper = _G["questieHelper"] or CreateFrame("Frame", "questieHelper", UIParent)
						questieHelper:SetSize(300, 300)
						questieHelper:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
						local function appendQuestie()
							if Questie_BaseFrame then
								if not maHooked.QuestieBasePoint then
									maHooked.QuestieBasePoint = true
									_G.hooksecurefunc(Questie_BaseFrame, "SetPoint", function(sel, ...)
										if ma_helper_setpoint[sel] or not MoveAny:IsEnabled("QUESTTRACKER", false) then return end
										ma_helper_setpoint[sel] = true
										MoveAny:SetPoint(Questie_BaseFrame, "TOPLEFT", questieHelper, "TOPLEFT", 0, 0)
										ma_helper_setpoint[sel] = false
									end)
								end

								MoveAny:SetPoint(Questie_BaseFrame, "TOPLEFT", questieHelper, "TOPLEFT", 0, 0)
							else
								MoveAny:After(0.1, function() appendQuestie() end, "appendQuestie")
							end
						end

						MoveAny:RegisterWidget({
							["name"] = "questieHelper",
							["lstr"] = "LID_QUESTTRACKER",
							["userplaced"] = true,
							["secure"] = true,
							["sh"] = 300,
							["sw"] = 300,
							["setup"] = function() appendQuestie() end
						})
					else
						if ObjectiveTrackerFrame ~= nil then
							MoveAny:RegisterWidget({
								["name"] = "ObjectiveTrackerFrame",
								["lstr"] = "LID_QUESTTRACKER",
								["userplaced"] = true,
								["secure"] = true,
							})
						else
							local otf2 = _G["ObjectiveTrackerFrame2"]
							if otf2 == nil then
								otf2 = CreateFrame("Frame", "ObjectiveTrackerFrame2", MoveAny:GetMainPanel())
								otf2:SetSize(240, 600)
								otf2:SetPoint("TOPRIGHT", MoveAny:GetMainPanel(), "TOPRIGHT", -85, -180)
							end

							local function AttachLegacyQuestTracker(tracker, hookKey)
								if not tracker then return end
								local function applyTracker(sel)
									if MoveAny:CanModify(sel) then
										if sel.SetMovable then sel:SetMovable(true) end
										if sel.SetUserPlaced and sel.IsMovable and sel:IsMovable() then sel:SetUserPlaced(false) end
										if MoveAny:GetParent(sel) ~= otf2 then sel:SetParent(otf2) end
									end

									MoveAny:SetPoint(sel, "TOPLEFT", otf2, "TOPLEFT", 0, 0)
								end

								if not maHooked[hookKey] then
									maHooked[hookKey] = true
									local busy = false
									_G.hooksecurefunc(tracker, "SetPoint", function(sel)
										if busy or not MoveAny:IsEnabled("QUESTTRACKER", false) then return end
										busy = true
										applyTracker(sel)
										busy = false
									end)
								end

								applyTracker(tracker)
								if MoveAny:CanModify(tracker) then tracker:SetSize(otf2:GetSize()) end
							end

							AttachLegacyQuestTracker(QuestWatchFrame, "QuestWatchFramePoint")
							AttachLegacyQuestTracker(WatchFrame, "WatchFramePoint")
							MoveAny:RegisterWidget({
								["name"] = "ObjectiveTrackerFrame2",
								["lstr"] = "LID_QUESTTRACKER",
								["userplaced"] = true,
								["secure"] = true,
							})
						end
					end
				end, "QUESTTRACKER")
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("QUESTITEMSANCHOR", false) then
				local use = USE_COLON or ITEM_SPELL_TRIGGER_ONUSE
				local spacing = 6
				local btnSize = 45
				local maxButtons = 10
				local found = {}
				local QuestItemsAnchor = CreateFrame("Frame", "QuestItemsAnchor", UIParent)
				QuestItemsAnchor:SetSize(btnSize, btnSize)
				QuestItemsAnchor:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
				QuestItemsAnchor:EnableMouse(false)
				MoveAny:RegisterWidget({
					["name"] = "QuestItemsAnchor",
					["lstr"] = "LID_QUESTITEMSANCHOR",
					["userplaced"] = true,
					["secure"] = true,
				})

				local scanTT = CreateFrame("GameTooltip", "QIB_ScanTooltip", nil, "GameTooltipTemplate")
				local function ItemHasUseEffect(link)
					if not link then return false end
					scanTT:ClearLines()
					scanTT:SetHyperlink(link)
					for i = 2, scanTT:NumLines() do
						local leftLine = _G["QIB_ScanTooltipTextLeft" .. i]
						if leftLine then
							local text = leftLine:GetText()
							if text and text:find(use) then return true end
						end
					end
					return false
				end

				local bar = CreateFrame("Frame", "QIBarFrame", QuestItemsAnchor)
				bar:SetSize(btnSize, btnSize)
				bar:SetPoint("LEFT", QuestItemsAnchor, "LEFT", 0, 0)
				bar:Show()
				bar:EnableMouse(false)
				scanTT:SetOwner(UIParent, "ANCHOR_NONE")
				local QUEST_ITEM_TOKEN = ITEM_BIND_QUEST or ITEM_BIND_QUESTABLE or "Quest Item"
				local function GetItemIDFromLink(link)
					if not link then return nil end
					local id = link:match("item:(%d+):")
					if not id then id = link:match("item:(%d+)") end
					return tonumber(id)
				end

				local function CreateQuestButton(i)
					local b = CreateFrame("Button", "QIB_QuestButton" .. i, bar, "SecureActionButtonTemplate")
					b:SetSize(btnSize, btnSize)
					b.cooldown = CreateFrame("Cooldown", "$parentCooldown", b, "CooldownFrameTemplate")
					b.cooldown:SetAllPoints(b)
					b:RegisterEvent("BAG_UPDATE_COOLDOWN")
					b:RegisterEvent("PLAYER_ENTERING_WORLD")
					b:SetScript("OnEvent", MoveAny.ProfileEvent("event QuestButton", function(sel, event)
						local itemName = sel:GetAttribute("item")
						if itemName == nil then return end
						local itemID = MoveAny:GetItemInfoInstant(itemName)
						if itemID then
							local start, duration, enable = C_Container.GetItemCooldown(itemID)
							if MoveAny:CanAccessValues(start, duration, enable) and enable == 1 and type(duration) == "number" and duration > 0 then
								sel.cooldown:SetCooldown(start, duration)
							else
								sel.cooldown:Clear()
							end
						else
							sel.cooldown:Clear()
						end
					end))

					if true then
						b.icon = _G[b:GetName() .. "Icon"] or b:CreateTexture(nil, "ARTWORK")
						b.icon:SetAllPoints(b)
						b.count = _G[b:GetName() .. "Count"] or b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
						b.count:SetPoint("BOTTOMRIGHT", -2, 2)
						b:SetNormalTexture("UI-HUD-ActionBar-IconFrame-AddRow")
						b:GetNormalTexture():SetSize(54, 53)
						b:GetNormalTexture():ClearAllPoints()
						b:GetNormalTexture():SetPoint("TOPLEFT")
						b:SetHighlightTexture("UI-HUD-ActionBar-IconFrame-Mouseover", "ADD")
						b:GetHighlightTexture():SetSize(49, 48)
						b:GetHighlightTexture():ClearAllPoints()
						b:GetHighlightTexture():SetPoint("TOPLEFT")
						b:SetPushedTexture("UI-HUD-ActionBar-IconFrame-Down")
						b:GetPushedTexture():SetSize(49, 48)
						b:GetPushedTexture():ClearAllPoints()
						b:GetPushedTexture():SetPoint("TOPLEFT")
					end

					b:RegisterForClicks("AnyUp", "AnyDown")
					b:SetAttribute("type", "item")
					b:HookScript("OnEnter", function(sel)
						if ma_link[sel] then
							GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
							GameTooltip:SetHyperlink(ma_link[sel])
							GameTooltip:Show()
						end
					end)

					b:HookScript("OnLeave", function() GameTooltip:Hide() end)
					return b
				end

				local buttons = {}
				for i = 1, maxButtons do
					buttons[i] = CreateQuestButton(i)
					buttons[i]:SetPoint("LEFT", bar, "LEFT", (i - 1) * (btnSize + spacing), 0)
					buttons[i]:SetAlpha(0)
					buttons[i]:EnableMouse(false)
				end

				local function ClearFound()
					for k in pairs(found) do
						found[k] = nil
					end
				end

				local function TooltipHasQuestToken()
					for i = 1, scanTT:NumLines() do
						local line = _G["QIB_ScanTooltipTextLeft" .. i]
						if not line then break end
						local text = line:GetText()
						if text and text:find(QUEST_ITEM_TOKEN) then return true end
					end
					return false
				end

				local questClassID = (Enum and Enum.ItemClass and Enum.ItemClass.Questitem) or LE_ITEM_CLASS_QUESTITEM or 12
				local function IsQuestItem(itemInfo)
					local _, _, _, _, _, itemType, _, _, _, _, _, classID = MoveAny:GetItemInfo(itemInfo)
					if classID ~= nil then return classID == questClassID end
					local _, _, _, _, _, instantClassID = MoveAny:GetItemInfoInstant(itemInfo)
					if instantClassID ~= nil then return instantClassID == questClassID end
					if itemType == "Quest" then return true end
					return false
				end

				local function ScanBags()
					ClearFound()
					for bag = 0, NUM_BAG_SLOTS do
						local slots = MoveAny:GetContainerNumSlots(bag)
						if slots and slots > 0 then
							for slot = 1, slots do
								local link = MoveAny:GetContainerItemLink(bag, slot)
								if link and ItemHasUseEffect(link) then
									scanTT:ClearLines()
									scanTT:SetBagItem(bag, slot)
									if TooltipHasQuestToken() or IsQuestItem(link) then
										local key = string.format("%d:%d", bag, slot)
										local containerInfo, count = MoveAny:GetContainerItemInfo(bag, slot)
										local icon = containerInfo
										if type(containerInfo) == "table" then
											count = containerInfo.stackCount
											icon = containerInfo.iconFileID
										end

										local itemID = GetItemIDFromLink(link)
										found[key] = {
											link = link,
											bag = bag,
											slot = slot,
											count = count or 1,
											icon = icon,
											itemID = itemID,
										}
									end
								end
							end
						end
					end
				end

				local function RefreshBar()
					for i = 1, #buttons do
						buttons[i]:SetAlpha(0)
						buttons[i]:SetAttribute("item", nil)
						ma_link[buttons[i]] = nil
						buttons[i]:EnableMouse(false)
					end

					local i = 1
					for key, info in pairs(found) do
						if i > #buttons then break end
						local b = buttons[i]
						if b.icon then b.icon:SetTexture(info.icon or select(10, MoveAny:GetItemInfo(info.link)) or select(5, MoveAny:GetItemInfoInstant(info.link))) end
						if b.count then b.count:SetText(info.count > 1 and tostring(info.count) or "") end
						ma_link[b] = info.link
						b:SetAttribute("item", info.link)
						b:SetAlpha(1)
						b:EnableMouse(true)
						i = i + 1
					end

					local visible = i - 1
					if visible == 0 then
						bar:SetWidth(0)
						bar:SetHeight(0)
					else
						bar:SetWidth(visible * (btnSize + spacing) - spacing)
						bar:SetHeight(btnSize)
					end
				end

				local pendingQuestCombat = false
				local function Update()
					if InCombatLockdown() then
						pendingQuestCombat = true
						return
					end

					pendingQuestCombat = false
					ScanBags()
					RefreshBar()
				end

				local updateItems = false
				local evt = CreateFrame("Frame")
				evt:RegisterEvent("BAG_UPDATE_DELAYED")
				evt:RegisterEvent("PLAYER_ENTERING_WORLD")
				evt:RegisterEvent("BAG_UPDATE")
				evt:RegisterEvent("QUEST_ACCEPTED")
				evt:RegisterEvent("QUEST_COMPLETE")
				evt:RegisterEvent("QUEST_LOG_UPDATE")
				evt:RegisterEvent("PLAYER_REGEN_ENABLED")
				evt:SetScript("OnEvent", MoveAny.ProfileEvent("event QuestBar", function(sel, event, ...)
					if event == "PLAYER_REGEN_ENABLED" then
						if pendingQuestCombat then pcall(Update) end
						return
					end

					if updateItems then return end
					updateItems = true
					C_Timer.After(0.3, MoveAny.Profile("timer QuestBar Update", function()
						pcall(Update)
						updateItems = false
					end))
				end))

				C_Timer.After(1, Update)
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("PARTYFRAME", false) then
				if PartyFrame then
					if not MoveAny:InitPartyMemberMovers() then
						MoveAny:RegisterWidget({
							["name"] = "PartyFrame",
							["lstr"] = "LID_PARTYFRAME",
							["sw"] = 120,
							["sh"] = 244
						})
					end
				else
					for x = 1, 4 do
						MoveAny:RegisterWidget({
							["name"] = "PartyMemberFrame" .. x,
							["lstr"] = "LID_PARTYMEMBERFRAME",
							["lstri"] = x
						})
					end
				end
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("PARTYMEMBERBUFFTOOLTIP", false) then MoveAny:InitPartyMemberBuffTooltipMover() end
		end)

		MoveAny.LoadMark("widgets 5 ActionBars-QuestTimer")
		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("COMPACTRAIDFRAMECONTAINER", false) then
				MoveAny:RegisterWidget({
					["name"] = "CompactRaidFrameContainer",
					["lstr"] = "LID_COMPACTRAIDFRAMECONTAINER",
					["sw"] = 360,
					["sh"] = 288
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("MAPETFRAME", false) then
				local petFrameHooked = false
				local SetupPetFrame
				SetupPetFrame = function(fromReload)
					local emEnabled, emForced = MoveAny:IsInEditModeEnabled("MAPetFrame")
					if emEnabled and not emForced then
						if not fromReload then
							MoveAny:RegisterWidget({
								["name"] = "MAPetFrame",
								["lstr"] = "LID_PETFRAME",
								["userplaced"] = true,
								["editModeReload"] = function() SetupPetFrame(true) end,
								["onRelease"] = function() MoveAny:RestoreWidgetState("PetFrame", PetFrame) end
							})
						end

						return
					end

					MoveAny:CaptureWidgetState("PetFrame", PetFrame)
					local maPetFrame = _G["MAPetFrame"]
					if maPetFrame == nil then
						maPetFrame = CreateFrame("FRAME", "MAPetFrame", MoveAny:GetMainPanel())
						if PetFrame:GetSize() then maPetFrame:SetSize(PetFrame:GetSize()) end
						local p1, p2, p3, p4, p5 = PetFrame:GetPoint()
						if p1 and p3 then
							maPetFrame:SetPoint(p1, p2, p3, p4, p5)
						else
							maPetFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
						end

						_G.hooksecurefunc(maPetFrame, "SetAlpha", function(sel, alpha)
							if not MoveAny:IsEnabled("MAPETFRAME", false) then return end
							if MoveAny:IsEditModeConflict("MAPetFrame") then return end
							PetFrame:SetAlpha(alpha)
						end)
					end

					if not petFrameHooked then
						petFrameHooked = true
						local secureFlagPetFrame = false
						local pendingPetPoint = false
						local function ApplyPetFramePoint()
							pendingPetPoint = false
							if secureFlagPetFrame then return end
							if MoveAny:IsEditModeConflict("MAPetFrame") then return end
							secureFlagPetFrame = true
							MoveAny:SetPoint(PetFrame, "CENTER", maPetFrame, "CENTER", 0, 0)
							secureFlagPetFrame = false
						end

						local petPointFunc = PetFrame.SetPointBase and "SetPointBase" or "SetPoint"
						hooksecurefunc(PetFrame, petPointFunc, function(sel, ...)
							if secureFlagPetFrame then return end
							if MoveAny:IsEditModeConflict("MAPetFrame") then return end
							if EditModeManagerFrame and EditModeManagerFrame.layoutApplyInProgress then
								if not pendingPetPoint then
									pendingPetPoint = true
									MoveAny:After(0, ApplyPetFramePoint, "PetFrame LayoutPoint")
								end

								return
							end

							ApplyPetFramePoint()
						end)
					end

					MoveAny:SetPoint(PetFrame, "CENTER", maPetFrame, "CENTER", 0, 0)
					if not fromReload then
						MoveAny:RegisterWidget({
							["name"] = "MAPetFrame",
							["lstr"] = "LID_PETFRAME",
							["userplaced"] = true,
							["editModeReload"] = function() SetupPetFrame(true) end,
							["onRelease"] = function() MoveAny:RestoreWidgetState("PetFrame", PetFrame) end
						})
					end
				end

				SetupPetFrame(false)
			end
		end)

		MoveAny:AddElementLoader(function()
			if PetFrameHappiness and MoveAny:IsEnabled("PETFRAMEHAPPINESS", false) then
				MoveAny:RegisterWidget({
					["name"] = "PetFrameHappiness",
					["lstr"] = "LID_PETFRAMEHAPPINESS"
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("TARGETFRAMESPELLBAR", false) then
				if MoveAny:IsEnabled("TARGETFRAME", false) then
					MoveAny:OnEvent(TargetFrameSpellBar, function(sel, event) if event ~= "UNIT_SPELLCAST_INTERRUPTED" and event ~= "UNIT_SPELLCAST_STOP" then MoveAny:UpdateAlpha(sel) end end, "TargetFrameSpellBar")
					MoveAny:RegisterWidget({
						["name"] = "TargetFrameSpellBar",
						["lstr"] = "LID_TARGETFRAMESPELLBAR",
						["userplaced"] = true
					})

					MoveAny:UpdateCastBarWidth("TargetFrameSpellBar")
				else
					if msgOnce["TARGETFRAMESPELLBAR"] == nil then
						msgOnce["TARGETFRAMESPELLBAR"] = true
						MoveAny:INFO("TARGETFRAME must be enabled in MoveAny, when you have TARGETFRAME SPELLBAR enabled in MoveAny.")
						if MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS" then MoveAny:INFO("If TARGETFRAME is enabled in Blizzard-Editmode, you need to disable it there in the Blizzard-Editmode") end
					end
				end
			end
		end)

		MoveAny:AddElementLoader(function()
			if FocusFrame and FocusFrameSpellBar and MoveAny:IsEnabled("FOCUSFRAMESPELLBAR", false) then
				if MoveAny:IsEnabled("FOCUSFRAME", false) then
					MoveAny:OnEvent(FocusFrameSpellBar, function(sel, event) if event ~= "UNIT_SPELLCAST_INTERRUPTED" and event ~= "UNIT_SPELLCAST_STOP" then MoveAny:UpdateAlpha(sel) end end, "FocusFrameSpellBar")
					MoveAny:RegisterWidget({
						["name"] = "FocusFrameSpellBar",
						["lstr"] = "LID_FOCUSFRAMESPELLBAR",
						["userplaced"] = true
					})

					MoveAny:UpdateCastBarWidth("FocusFrameSpellBar")
				else
					if msgOnce["FOCUSFRAMESPELLBAR"] == nil then
						msgOnce["FOCUSFRAMESPELLBAR"] = true
						MoveAny:INFO("FOCUSFRAME must be enabled in MoveAny, when you have FOCUSFRAME SPELLBAR enabled in MoveAny.")
						if MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS" then MoveAny:INFO("If FOCUSFRAME is enabled in Blizzard-Editmode, you need to disable it there in the Blizzard-Editmode") end
					end
				end
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("TARGETOFTARGETFRAME", false) then
				MoveAny:RegisterWidget({
					["name"] = "TargetFrameToT",
					["lstr"] = "LID_TARGETOFTARGETFRAME",
					["userplaced"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if FocusFrame and MoveAny:IsEnabled("TARGETOFFOCUSFRAME", false) then
				MoveAny:RegisterWidget({
					["name"] = "FocusFrameToT",
					["lstr"] = "LID_TARGETOFFOCUSFRAME",
					["userplaced"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			MoveAny:InitCompactRaidFrameManager()
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsAddOnLoaded("!KalielsTracker") and MoveAny:IsEnabled("!KalielsTrackerButtons", false) then
				MoveAny:After(2, function()
					local ktb = _G["!KalielsTrackerButtons"]
					if ktb then
						local MAKTB = CreateFrame("FRAME", "MAKTB", MoveAny:GetMainPanel())
						local size = 28
						local kbr = 6
						MAKTB:SetSize(size, size * 3 + kbr * 2)
						hooksecurefunc(ktb, "SetPoint", function(sel, ...)
							if ma_ktb_setpoint[sel] then return end
							ma_ktb_setpoint[sel] = true
							MoveAny:SetPoint(sel, "TOP", MAKTB, "TOP", 0, kbr)
							ma_ktb_setpoint[sel] = false
						end)

						ktb:SetPoint("TOP", MAKTB, "TOP", 0, kbr)
						MoveAny:RegisterWidget({
							["name"] = "MAKTB",
							["lstr"] = "LID_!KalielsTrackerButtons",
						})
					else
						MoveAny:ERR("FAILED TO ADD !KalielsTrackerButtons, button ís not created")
					end
				end, "KalielsTracker")
			end
		end)

		-- TOP
		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("ZONETEXTFRAME", false) then
				MoveAny:RegisterWidget({
					["name"] = "ZoneTextFrame",
					["lstr"] = "LID_ZONETEXTFRAME",
					["userplaced"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("OBJECTIVETRACKERBONUSBANNERFRAME", false) then
				MoveAny:RegisterWidget({
					["name"] = "ObjectiveTrackerBonusBannerFrame",
					["lstr"] = "LID_OBJECTIVETRACKERBONUSBANNERFRAME",
					["userplaced"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("RAIDBOSSEMOTEFRAME", false) then
				MoveAny:RegisterWidget({
					["name"] = "RaidBossEmoteFrame",
					["lstr"] = "LID_RAIDBOSSEMOTEFRAME",
					["userplaced"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("TIMERTRACKER1", false) then
				if TimerTrackerTimer1 == nil and TimerTracker and TimerTracker_StartTimerOfType then TimerTracker_StartTimerOfType(TimerTracker, 2, 0, 0) end
				MoveAny:RegisterWidget({
					["name"] = "TimerTrackerTimer1",
					["lstr"] = "LID_TIMERTRACKER1",
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("MIRRORTIMER1", false) then
				if MirrorTimerContainer then
					MirrorTimerContainer:SetSize(206, 32)
					MoveAny:RegisterWidget({
						["name"] = "MirrorTimerContainer",
						["lstr"] = "LID_MIRRORTIMER1",
					})
				else
					MoveAny:RegisterWidget({
						["name"] = "MirrorTimer1",
						["lstr"] = "LID_MIRRORTIMER1",
					})
				end
			end
		end)

		MoveAny:AddElementLoader(function()
			if EncounterBar and MoveAny:IsEnabled("ENCOUNTERBAR", false) then
				MoveAny:RegisterWidget({
					["name"] = "EncounterBar",
					["lstr"] = "LID_ENCOUNTERBAR",
					["sw"] = 36,
					["sh"] = 36
				})
			elseif UIWidgetPowerBarContainerFrame and MoveAny:IsEnabled("UIWIDGETPOWERBAR", false) then
				MoveAny:RegisterWidget({
					["name"] = "UIWidgetPowerBarContainerFrame",
					["lstr"] = "LID_UIWIDGETPOWERBAR",
					["sw"] = 36,
					["sh"] = 36
				})
			end
		end)

		for _, swingTimer in ipairs({{"SwingTimerMainHandFrame", "SWINGTIMERMAINHAND"}, {"SwingTimerOffHandFrame", "SWINGTIMEROFFHAND"}, {"SwingTimerRangedFrame", "SWINGTIMERRANGED"}}) do
			MoveAny:AddElementLoader(function()
				if _G[swingTimer[1]] and MoveAny:IsEnabled(swingTimer[2], false) then
					MoveAny:RegisterWidget({
						["name"] = swingTimer[1],
						["lstr"] = "LID_" .. swingTimer[2],
					})
				end
			end)
		end

		MoveAny:AddElementLoader(function()
			if PlayerPowerBarAlt and MoveAny:IsEnabled("POWERBAR", false) then
				MoveAny:RegisterWidget({
					["name"] = "PlayerPowerBarAlt",
					["lstr"] = "LID_POWERBAR",
					["userplaced"] = true,
					["sw"] = 36,
					["sh"] = 36,
					["setup"] = function()
						if UIPARENT_MANAGED_FRAME_POSITIONS then
							UIPARENT_MANAGED_FRAME_POSITIONS["PlayerPowerBarAlt"] = nil
							for k, v in next, UIPARENT_MANAGED_FRAME_POSITIONS do
								v.playerPowerBarAlt = nil
							end
						end

						PlayerPowerBarAlt.ignoreFramePositionManager = true
					end
				})

				if BuffTimer1 == nil then
					local bt1 = CreateFrame("Frame", "BuffTimer" .. 1, UIParent, "UnitPowerBarAltTemplate")
					bt1.unit = "player"
					bt1:SetScript("OnEvent", nil)
					bt1:SetScript("OnUpdate", PlayerBuffTimer_OnUpdate)
					bt1:SetSize(256, 64)
				end

				MoveAny:RegisterWidget({
					["name"] = "BuffTimer1",
					["lstr"] = "LID_BUFFTIMER1",
					["userplaced"] = true,
					["setup"] = function()
						if UIPARENT_MANAGED_FRAME_POSITIONS then UIPARENT_MANAGED_FRAME_POSITIONS["BuffTimer1"] = nil end
						BuffTimer1.ignoreFramePositionManager = true
					end
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("MICROMENU", false) then
				if MoveAny:IsEnabled("MICROMENU", false) and MoveAny:IsEnabledBartender4("MicroMenu") then MoveAny:WARN("Bartender4 is enabled and you enabled MICROMENU, only 1 addon should move the MICROMENU!") end
				if MoveAny:IsEnabled("MICROMENU", false) and MoveAny:IsAddOnLoaded("Dominos") then MoveAny:WARN("Dominos is enabled and you enabled MICROMENU, only 1 addon should move the MICROMENU!") end
				MoveAny:RegisterWidget({
					["name"] = "MAMenuBar",
					["lstr"] = "LID_MICROMENU",
					["soft"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("BAGS", false) then
				if MoveAny:IsEnabled("BAGS", false) and MoveAny:IsEnabledBartender4("BagBar") then MoveAny:WARN("Bartender4 is enabled and you enabled BAGS, only 1 addon should move the BAGS!") end
				if MoveAny:IsEnabled("BAGS", false) and MoveAny:IsAddOnLoaded("Dominos") then MoveAny:WARN("Dominos is enabled and you enabled BAGS, only 1 addon should move the BAGS!") end
				MoveAny:After(0, function()
					MoveAny:RegisterWidget({
						["name"] = "BagsBar",
						["lstr"] = "LID_BAGS"
					})
				end, "BAGS")
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("BUFFS", false) then
				if (MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS") and BuffFrame then
					MoveAny:RegisterWidget({
						["name"] = "BuffFrame",
						["lstr"] = "LID_BUFFS",
						["setup"] = function()
							if MoveAny.HookAuraFrames then MoveAny:HookAuraFrames() end
							if MoveAny.RefreshAuraGrid then MoveAny:RefreshAuraGrid("BuffFrame", true) end
							if MoveAny.UpdateAuraDurations then MoveAny:UpdateAuraDurations("RegisterBuffFrame") end
						end,
						["onPositionChanged"] = function()
							if MoveAny.RefreshAuraGrid then MoveAny:RefreshAuraGrid("BuffFrame") end
						end
					})
				else
					MoveAny:RegisterWidget({
						["name"] = "MABuffBar",
						["lstr"] = "LID_BUFFS"
					})
				end
			end
		end)

		MoveAny.LoadMark("widgets 6 Raid-PowerBarAlt")
		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("DEBUFFS", false) then
				if (MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS") and DebuffFrame then
					MoveAny:RegisterWidget({
						["name"] = "DebuffFrame",
						["lstr"] = "LID_DEBUFFS",
						["setup"] = function()
							if MoveAny.HookAuraFrames then MoveAny:HookAuraFrames() end
							if MoveAny.RefreshAuraGrid then MoveAny:RefreshAuraGrid("DebuffFrame", true) end
							if MoveAny.UpdateAuraDurations then MoveAny:UpdateAuraDurations("RegisterDebuffFrame") end
						end,
						["onPositionChanged"] = function()
							if MoveAny.RefreshAuraGrid then MoveAny:RefreshAuraGrid("DebuffFrame") end
						end
					})
				else
					MoveAny:RegisterWidget({
						["name"] = "MADebuffBar",
						["lstr"] = "LID_DEBUFFS"
					})
				end
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("GAMETOOLTIP", false) then
				MoveAny:RegisterWidget({
					["name"] = "MAGameTooltip",
					["lstr"] = "LID_GAMETOOLTIP"
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("MAFPSFrame", false) then
				MoveAny:RegisterWidget({
					["name"] = "MAFPSFrame",
					["lstr"] = "LID_MAFPSFrame"
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("MACombatText", false) then
				MoveAny:RegisterWidget({
					["name"] = "MACombatText",
					["lstr"] = "LID_MACombatText",
					["onRelease"] = function()
						if MoveAny.ResetMACombatText then MoveAny:ResetMACombatText() end
					end
				})
			end
		end)

		if MoveAny:IsAddOnLoaded("ImproveAny") then
			for name, label in pairs({
				IAMoneyBar = "LID_MONEYBAR",
				IATokenBar = "LID_TOKENBAR",
				IAILVLBar = "LID_IAILVLBAR",
				IAPingFrame = "LID_IAPingFrame",
				IACoordsFrame = "LID_IACoordsFrame",
				IASkills = "LID_IASKILLS"
			}) do
				MoveAny:RegisterWidget({
					name = name,
					lstr = label
				})
			end
		end

		if MoveAny:IsAddOnLoaded("TankHelper") then
			for _, name in ipairs({"THCockpit", "THWorldMarkers", "THTargetMarkers", "THExtras"}) do
				local frameName = name
				MoveAny:RegisterWidget({
					name = frameName,
					lstr = "LID_" .. frameName,
					active = function() return (THTAB and THTAB.combineall == true) == (frameName == "THCockpit") end,
					onPositionChanged = function(frame)
						if not THTAB then return end
						local x, y = frame:GetCenter()
						if not x or not y then return end
						local ratio = UIParent:GetEffectiveScale() / frame:GetEffectiveScale()
						THTAB[frameName .. "point"] = "CENTER"
						THTAB[frameName .. "parent"] = nil
						THTAB[frameName .. "relativePoint"] = "BOTTOMLEFT"
						THTAB[frameName .. "ofsx"] = x - UIParent:GetLeft() * ratio
						THTAB[frameName .. "ofsy"] = y - UIParent:GetBottom() * ratio
					end,
				})
			end
		end

		MoveAny:EnableDamageMeterWindowMovers("MoveAny", 100)
		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("UIWIDGETTOPCENTER", false) and UIWidgetTopCenterContainerFrame then
				MoveAny:RegisterWidget({
					["name"] = "UIWidgetTopCenterContainerFrame",
					["lstr"] = "LID_UIWIDGETTOPCENTER",
					["sw"] = 36 * 5,
					["sh"] = 36 * 2,
					["userplaced"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("UIWIDGETBELOWMINIMAP", false) and UIWidgetBelowMinimapContainerFrame then
				MoveAny:RegisterWidget({
					["name"] = "UIWidgetBelowMinimapContainerFrame",
					["lstr"] = "LID_UIWIDGETBELOWMINIMAP",
					["sw"] = 36 * 5,
					["sh"] = 36 * 2,
					["userplaced"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsValidFrame(QueueStatusButton) and MoveAny:IsEnabled("QUEUESTATUSBUTTON", false) then
				if not maHooked.QueueStatusButtonParent then
					maHooked.QueueStatusButtonParent = true
					_G.hooksecurefunc(QueueStatusButton, "SetParent", function(sel)
						if not MoveAny:IsEnabled("QUEUESTATUSBUTTON", false) then return end
						SafeKeepParent(sel, UIParent, ma_set_parent, "SetParent QueueStatusButton")
					end)
				end

				SafeKeepParent(QueueStatusButton, UIParent, ma_set_parent, "SetParent QueueStatusButton")
				MoveAny:RegisterWidget({
					["name"] = "QueueStatusButton",
					["lstr"] = "LID_QUEUESTATUSBUTTON",
					["userplaced"] = true,
					["secure"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("QUEUESTATUSFRAME", false) then
				MoveAny:RegisterWidget({
					["name"] = "QueueStatusFrame",
					["lstr"] = "LID_QUEUESTATUSFRAME"
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("BNToastFrame", false) then
				MoveAny:RegisterWidget({
					["name"] = "BNToastFrame",
					["lstr"] = "LID_BNToastFrame"
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("VEHICLESEATINDICATOR", false) then
				MoveAny:RegisterWidget({
					["name"] = "MAVehicleSeatIndicator",
					["lstr"] = "LID_VEHICLESEATINDICATOR"
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("DURABILITY", false) then
				if DurabilityFrame:GetPoint() == nil then MoveAny:SetPoint(DurabilityFrame, "TOPRIGHT", MinimapCluster, "BOTTOMRIGHT", 0, 0) end
				if DurabilityFrame.SetAlerts ~= nil then
					DurabilityFrame:SetAlerts()
				elseif DurabilityFrame_SetAlerts ~= nil then
					DurabilityFrame_SetAlerts()
				end

				MoveAny:RegisterWidget({
					["name"] = "DurabilityFrame",
					["lstr"] = "LID_DURABILITY",
					["userplaced"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if ArenaEnemyFramesContainer then
				if MoveAny:IsEnabled("ARENAENEMYFRAMESCONTAINER", false) then
					if ArenaEnemyFramesContainer:GetPoint() == nil then
						MoveAny:TrySetParent(ArenaEnemyFramesContainer, UIParent)
						MoveAny:SetPoint(ArenaEnemyFramesContainer, "CENTER", UIParent, "CENTER", 0, 0)
					end

					MoveAny:RegisterWidget({
						["name"] = "ArenaEnemyFramesContainer",
						["lstr"] = "LID_ARENAENEMYFRAMESCONTAINER",
						["userplaced"] = true,
						["secure"] = true,
						["sw"] = 245,
						["sh"] = 305,
					})
				end
			else
				if Arena_LoadUI then
					if MoveAny:IsEnabled("ARENAENEMYFRAMES", false) then
						MoveAny:RegisterWidget({
							["name"] = "MAArenaEnemyFrames",
							["lstr"] = "LID_ARENAENEMYFRAMES",
							["userplaced"] = true,
							["secure"] = true
						})
					end

					if MoveAny:IsEnabled("ARENAPREPFRAMES", false) then
						MoveAny:RegisterWidget({
							["name"] = "MAArenaPrepFrames",
							["lstr"] = "LID_ARENAPREPFRAMES",
							["userplaced"] = true,
							["secure"] = true
						})
					end
				end
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("BOSSTARGETFRAMECONTAINER", false) then
				if BossTargetFrameContainer then
					MoveAny:RegisterWidget({
						["name"] = "BossTargetFrameContainer",
						["lstr"] = "LID_BOSSTARGETFRAMECONTAINER",
						["userplaced"] = true,
						["secure"] = true,
						["sw"] = 282,
						["sh"] = 305,
					})
				else
					for i = 1, 6 do
						local frame = _G["Boss" .. i .. "TargetFrame"]
						if frame then
							frame:SetScale(1)
							if MoveAny:GetWoWBuild() ~= "RETAIL" and MoveAny:GetWoWBuild() ~= "CLASSIC" and MoveAny:GetWoWBuild() ~= "TBC" and MoveAny:GetWoWBuild() ~= "MISTS" then
								hooksecurefunc(frame, "Show", function(sel)
									MoveAny:SetMAShow(sel, true)
									sel:SetAlpha(1)
								end)

								hooksecurefunc(frame, "Hide", function(sel)
									MoveAny:SetMAShow(sel, false)
									sel:SetAlpha(0)
								end)

								hooksecurefunc(frame, "SetAlpha", function(sel, alpha)
									if ma_set_alpha[sel] then return end
									ma_set_alpha[sel] = true
									if UnitExists(frame.unit) or MoveAny:GetMAShow(sel) or alpha > 0 then
										local a = alpha or 1
										sel:SetAlpha(a)
									else
										sel:SetAlpha(1)
									end

									ma_set_alpha[sel] = false
								end)

								-- So Blizzard dont do shit with them
								function frame:IsShown()
									return false
								end
							end

							MoveAny:RegisterWidget({
								["name"] = "Boss" .. i .. "TargetFrame",
								["lstr"] = "LID_BOSS" .. i,
								["userplaced"] = true,
								["secure"] = true
							})
						end
					end

					function MoveAny:BossCount()
						local count = 0
						for i = 1, 5 do
							local frame = _G["Boss" .. i .. "TargetFrame"]
							if frame and UnitExists("boss" .. i) then count = count + 1 end
						end
						return count
					end

					function MoveAny:HandleBossFrames()
						for i = 1, 6 do
							local frame = _G["Boss" .. i .. "TargetFrame"]
							local unit = "boss" .. i
							if frame then
								if UnitExists(unit) then
									MoveAny:SetMAShow(frame, true)
									frame:SetAlpha(1)
								else
									MoveAny:SetMAShow(frame, false)
									frame:SetAlpha(0)
								end
							end
						end
					end

					if not maHooked.bossEventFrame then
						maHooked.bossEventFrame = true
						local bossEventFrame = CreateFrame("Frame")
						MoveAny:RegisterEvent(bossEventFrame, "INSTANCE_ENCOUNTER_ENGAGE_UNIT")
						MoveAny:RegisterEvent(bossEventFrame, "BOSS_KILL")
						MoveAny:RegisterEvent(bossEventFrame, "ENCOUNTER_END")
						MoveAny:RegisterEvent(bossEventFrame, "PLAYER_ENTERING_WORLD")
						bossEventFrame:SetScript("OnEvent", function() if MoveAny:IsEnabled("BOSSTARGETFRAMECONTAINER", false) then MoveAny:HandleBossFrames() end end)
					end

					MoveAny:HandleBossFrames()
				end
			end
		end)

		MoveAny:AddElementLoader(function()
			if TicketStatusFrame and MoveAny:IsEnabled("TICKETSTATUSFRAME", false) then
				MoveAny:RegisterWidget({
					["name"] = "TicketStatusFrame",
					["lstr"] = "LID_TICKETSTATUSFRAME",
					["userplaced"] = true,
					["secure"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MinimapZoneTextButton and MoveAny:IsEnabled("MINIMAPZONETEXT", false) then
				MinimapZoneTextButton:SetParent(MoveAny:GetMainPanel())
				MoveAny:RegisterWidget({
					["name"] = "MinimapZoneTextButton",
					["lstr"] = "LID_MINIMAPZONETEXT"
				})
			end
		end)

		MoveAny.LoadMark("widgets 7 Debuffs-ArenaEnemy")
		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("MINIMAPFLAG", false) then
				local flags = {"MiniMapInstanceDifficulty", "MiniMapChallengeMode", "GuildInstanceDifficulty"}
				for i, name in pairs(flags) do
					local flag = _G[name]
					if flag then
						flag:SetParent(MoveAny:GetMainPanel())
						MoveAny:RegisterWidget({
							["name"] = name,
							["lstr"] = "LID_" .. name,
						})
					end
				end
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("MINIMAP", false) then
				MoveAny:After(3, function()
					local ltpEnhancedMinimap = LeaPlusDB and LeaPlusDB["MinimapModder"] and LeaPlusDB["MinimapModder"] == "On"
					if ltpEnhancedMinimap then MoveAny:INFO("LeatrixPlus \"EnhancedMinimap\" is enabled, which will block moving the minimap.") end
				end, "MINIMAP 123")

				if MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS" then
					MoveAny:RegisterWidget({
						["name"] = "MinimapCluster",
						["lstr"] = "LID_MINIMAP",
						["ctop"] = -44,
						["cright"] = -10,
						["cbottom"] = 10,
						["cleft"] = 31
					})
				else
					MoveAny:RegisterWidget({
						["name"] = "MinimapCluster",
						["lstr"] = "LID_MINIMAP",
						["ctop"] = -25,
						["cright"] = -20,
						["cbottom"] = 30,
						["cleft"] = 35
					})
				end
			end
		end)

		MoveAny:AddElementLoader(function()
			if ExpansionLandingPageMinimapButton and MoveAny:IsEnabled("ExpansionLandingPageMinimapButton", false) then
				SafeKeepParent(ExpansionLandingPageMinimapButton, UIParent, ma_set_parent_elpmb, "SetParent ExpansionLandingPageMinimapButton")
				if not maHooked.ExpansionLandingPageParent then
					maHooked.ExpansionLandingPageParent = true
					hooksecurefunc(ExpansionLandingPageMinimapButton, "SetParent", function(sel)
						if not MoveAny:IsEnabled("ExpansionLandingPageMinimapButton", false) then return end
						SafeKeepParent(sel, UIParent, ma_set_parent_elpmb, "SetParent ExpansionLandingPageMinimapButton")
					end)
				end

				MoveAny:RegisterWidget({
					["name"] = "ExpansionLandingPageMinimapButton",
					["lstr"] = "LID_ExpansionLandingPageMinimapButton",
				})
			else
				C_Timer.After(2, function() if ExpansionLandingPageMinimapButton then MoveAny:InitMinimapDrag(ExpansionLandingPageMinimapButton, "ExpansionLandingPageMinimapButton", -4, true) end end)
			end
		end, true)

		local gtp4 = nil
		local gtp5 = nil
		function MoveAny:NearNumber(num1, num2, near)
			if num1 + near >= num2 and num1 - near <= num2 then return true end
			return false
		end

		local function CheckGameTooltipOnDefaultPosition()
			local p1, p2, p3, p4, p5 = GameTooltip:GetPoint()
			if p1 and p2 and p3 and p4 and p5 then
				if p2 == _G["MAGameTooltip"] then
					return true
				elseif p2 == UIParent then
					if gtp4 == nil and gtp5 == nil then
						_, _, _, gtp4, gtp5 = GameTooltip:GetPoint()
						gtp4 = floor(gtp4)
						gtp5 = floor(gtp5)
					end

					if p1 == "BOTTOMRIGHT" and p3 == "BOTTOMRIGHT" then
						p4 = floor(p4)
						p5 = floor(p5)
						if MoveAny:NearNumber(p4, gtp4, 5) and MoveAny:NearNumber(p5, gtp5, 5) then return true end
					end
				elseif p2 == GameTooltipDefaultContainer then
					if p1 == "BOTTOMRIGHT" and p3 == "BOTTOMRIGHT" then
						p4 = floor(p4)
						p5 = floor(p5)
						if MoveAny:NearNumber(p4, 0, 5) and MoveAny:NearNumber(p5, 0, 5) then return true end
					end
				end
			end

			return false
		end

		function MoveAny:GameTooltipOnDefaultPosition()
			local ok, result = pcall(CheckGameTooltipOnDefaultPosition)
			if ok then return result end
			return true
		end

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("GAMETOOLTIP", false) or MoveAny:IsEnabled("GAMETOOLTIP_ONCURSOR", false) then
				if MoveAny:CanModify(GameTooltip) then
					GameTooltip:SetMovable(true)
					GameTooltip:SetUserPlaced(false)
				end

				local MAGameTooltip = _G["MAGameTooltip"]
				if MAGameTooltip == nil then
					MAGameTooltip = CreateFrame("Frame", "MAGameTooltip", MoveAny:GetMainPanel())
					MAGameTooltip:SetSize(100, 100)
					MAGameTooltip:SetPoint("BOTTOMRIGHT", MoveAny:GetMainPanel(), "BOTTOMRIGHT", -100, 100)
				end

				local texts = {"GameTooltipStatusBar"}
				for i = 1, 12 do
					tinsert(texts, "GameTooltipTextLeft" .. i)
					tinsert(texts, "GameTooltipTextRight" .. i)
				end

				if not maHooked.GameTooltipCore then
					maHooked.GameTooltipCore = true
					_G.hooksecurefunc(GameTooltip, "FadeOut", function(sel)
						if not (MoveAny:IsEnabled("GAMETOOLTIP", false) or MoveAny:IsEnabled("GAMETOOLTIP_ONCURSOR", false)) then return end
						ma_gtsetalpha[sel] = true
						sel:SetAlpha(0)
						ma_gtsetalpha[sel] = false
						if MoveAny:CanModify(sel) then sel:Hide() end
					end)

					_G.hooksecurefunc(GameTooltip, "SetScale", function(sel, ...)
						if not (MoveAny:IsEnabled("GAMETOOLTIP", false) or MoveAny:IsEnabled("GAMETOOLTIP_ONCURSOR", false)) then return end
						if not MoveAny:CanModify(sel) then return false end
						if ma_gtsetscale[sel] then return end
						ma_gtsetscale[sel] = true
						local targetScale = MAGameTooltip:GetScale()
						if MoveAny:CanAccessValues(targetScale) and type(targetScale) == "number" and targetScale > 0 then sel:SetScale(targetScale) end
						ma_gtsetscale[sel] = false
					end)

					_G.hooksecurefunc(MAGameTooltip, "SetScale", function(sel, ...)
						if not (MoveAny:IsEnabled("GAMETOOLTIP", false) or MoveAny:IsEnabled("GAMETOOLTIP_ONCURSOR", false)) then return end
						if not MoveAny:CanModify(GameTooltip) then return false end
						if ma_gtsetscale2[sel] then return end
						ma_gtsetscale2[sel] = true
						local targetScale = sel:GetScale()
						if MoveAny:CanAccessValues(targetScale) and type(targetScale) == "number" and targetScale > 0 then GameTooltip:SetScale(targetScale) end
						ma_gtsetscale2[sel] = false
					end)

					_G.hooksecurefunc(GameTooltip, "SetAlpha", function(sel, alpha)
						if not (MoveAny:IsEnabled("GAMETOOLTIP", false) or MoveAny:IsEnabled("GAMETOOLTIP_ONCURSOR", false)) then return end
						if ma_gtsetalpha[sel] then return end
						ma_gtsetalpha[sel] = true
						local targetAlpha = MAGameTooltip:GetAlpha()
						sel:SetAlpha(targetAlpha)
						if sel.NineSlice then sel.NineSlice:SetAlpha(targetAlpha) end
						ma_gtsetalpha[sel] = false
					end)

					_G.hooksecurefunc(MAGameTooltip, "SetAlpha", function(sel, alpha)
						if not (MoveAny:IsEnabled("GAMETOOLTIP", false) or MoveAny:IsEnabled("GAMETOOLTIP_ONCURSOR", false)) then return end
						if ma_gtsetalpha[sel] then return end
						ma_gtsetalpha[sel] = true
						local targetAlpha = MAGameTooltip:GetAlpha()
						GameTooltip:SetAlpha(targetAlpha)
						for i, textName in pairs(texts) do
							local text = _G[textName]
							if text then text:SetAlpha(targetAlpha) end
						end

						ma_gtsetalpha[sel] = false
					end)
				end

				if MoveAny:CanModify(GameTooltip) then GameTooltip:SetScale(MAGameTooltip:GetScale()) end
				GameTooltip:SetAlpha(1)
				local gtsetpoint = false
				if not MoveAny:IsEnabled("GAMETOOLTIP_ONCURSOR", false) then
					hooksecurefunc(GameTooltip, "SetPoint", function(sel, ...)
						if gtsetpoint then return end
						gtsetpoint = true
						if MoveAny:CanModify(sel) then
							sel:SetMovable(true)
							sel:SetUserPlaced(false)
						end

						if MoveAny:GameTooltipOnDefaultPosition() then
							local p1, _, p3, _, _ = MAGameTooltip:GetPoint()
							MoveAny:SetPoint(sel, p1, MAGameTooltip, p3, 0, 0)
						end

						gtsetpoint = false
					end)
				else
					local CURSOR_OFFSET = 22
					local defaultPosi = setmetatable({}, {__mode = "k"})
					local function ApplyCursorTooltip(sel)
						if MoveAny:CanModify(sel) then
							sel:SetMovable(true)
							sel:SetUserPlaced(false)
						end

						if C_Widget.IsWidget(EditModeManagerFrame) and EditModeManagerFrame:IsShown() then return end
						if MoveAny:IsEnabled("GAMETOOLTIP_ONCURSOR", false) and GameTooltip:IsShown() then
							local owner = GameTooltip:GetOwner()
							if owner ~= nil then
								defaultPosi[owner] = defaultPosi[owner] or MoveAny:GameTooltipOnDefaultPosition()
							end

							if owner == UIParent or owner == MoveAny:GetMainPanel() or (owner ~= nil and defaultPosi[owner]) then
								if InCombatLockdown() and MoveAny:IsEnabled("GAMETOOLTIP_ONCURSOR_NOTINCOMBAT", false) then
									local point1, _, point3 = MAGameTooltip:GetPoint()
									MoveAny:SetPoint(GameTooltip, point1, MAGameTooltip, point3, 0, 0)
									return
								end

								local uiScale = GameTooltip:GetEffectiveScale()
								if not MoveAny:CanAccessValues(uiScale) or type(uiScale) ~= "number" or uiScale <= 0 then return end
								local cursorX, cursorY = GetCursorPosition()
								cursorX = cursorX / uiScale
								cursorY = cursorY / uiScale
								MoveAny:SetPoint(GameTooltip, "BOTTOMLEFT", MoveAny:GetMainPanel(), "BOTTOMLEFT", cursorX + CURSOR_OFFSET, cursorY + CURSOR_OFFSET)
								return
							end
						end
					end

					hooksecurefunc(GameTooltip, "SetPoint", function(sel)
						if gtsetpoint then return end
						gtsetpoint = true
						pcall(ApplyCursorTooltip, sel)
						gtsetpoint = false
					end)

					local function RepositionCursorTooltip()
						local p1, p2, p3, p4, p5 = GameTooltip:GetPoint()
						if MoveAny:CanAccessValues(p1, p2, p3, p4, p5) and p1 and p3 then GameTooltip:SetPoint(p1, p2, p3, p4, p5) end
					end

					local lastCursorX, lastCursorY, lastTooltipOwner
					function MoveAny:ThinkTooltip()
						if GameTooltip:IsShown() then
							pcall(RepositionCursorTooltip)
						end
					end

					if not maHooked.GameTooltipCursorDriver then
						maHooked.GameTooltipCursorDriver = true
						local tooltipDriver = CreateFrame("Frame", nil, GameTooltip)
						tooltipDriver:SetScript("OnUpdate", function()
							if not MoveAny:GetEleOptionFast("GAMETOOLTIP_ONCURSOR", "ENABLED", false) then return end
							local cx, cy = GetCursorPosition()
							local owner = GameTooltip:GetOwner()
							if cx == lastCursorX and cy == lastCursorY and owner == lastTooltipOwner then return end
							lastCursorX, lastCursorY, lastTooltipOwner = cx, cy, owner
							pcall(RepositionCursorTooltip)
						end)

						GameTooltip:HookScript("OnShow", MoveAny.Profile("script GameTooltip OnShow", function()
							if not MoveAny:GetEleOptionFast("GAMETOOLTIP_ONCURSOR", "ENABLED", false) then return end
							lastCursorX, lastCursorY, lastTooltipOwner = nil, nil, nil
							MoveAny:ThinkTooltip()
						end))
					end

					MoveAny:ThinkTooltip()
				end
			end
		end)

		MoveAny.LoadMark("widgets 8 MinimapFlag-Tooltip")
		-- BOTTOM
		C_Timer.After(0, function()
			if ZoneAbilityFrame and MoveAny:IsEnabled("ZONEABILITYFRAME", false) then
				if not maHooked.ZoneAbilityFrameParent then
					maHooked.ZoneAbilityFrameParent = true
					hooksecurefunc(ZoneAbilityFrame, "SetParent", function(sel)
						if not MoveAny:IsEnabled("ZONEABILITYFRAME", false) then return end
						SafeKeepParent(sel, MoveAny:GetMainPanel(), ma_set_parent, "SetParent ZoneAbilityFrame")
					end)
				end

				SafeKeepParent(ZoneAbilityFrame, MoveAny:GetMainPanel(), ma_set_parent, "SetParent ZoneAbilityFrame")
				MoveAny:SetPoint(ZoneAbilityFrame, "BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 0, 200)
				MoveAny:RegisterWidget({
					["name"] = "ZoneAbilityFrame",
					["lstr"] = "LID_ZONEABILITYFRAME",
					["userplaced"] = true
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("EventToastManagerFrame", false) then
				MoveAny:RegisterWidget({
					["name"] = "EventToastManagerFrame",
					["lstr"] = "LID_EventToastManagerFrame",
					["sw"] = 36 * 2,
					["sh"] = 36 * 2
				})

				if EventToastManagerFrame and EventToastManagerFrame.HideButton then
					EventToastManagerFrame.HideButton:EnableMouse(true)
					local enableMouse = false
					hooksecurefunc(EventToastManagerFrame.HideButton, "EnableMouse", function(s, bo)
						if enableMouse then return end
						enableMouse = true
						s:EnableMouse(true)
						enableMouse = false
					end)
				end
			end
		end)

		if MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS" then MoveAny:LoadAddOn("Blizzard_ArchaeologyUI") end
		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("ARCHEOLOGYDIGSITEPROGRESSBAR", false) and ArcheologyDigsiteProgressBar then
				MoveAny:RegisterWidget({
					["name"] = "ArcheologyDigsiteProgressBar",
					["lstr"] = "LID_ARCHEOLOGYDIGSITEPROGRESSBAR",
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("UIERRORSFRAME", false) then
				MoveAny:RegisterWidget({
					["name"] = "UIErrorsFrame",
					["lstr"] = "LID_UIERRORSFRAME",
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("BOSSBANNER", false) then
				MoveAny:RegisterWidget({
					["name"] = "BossBanner",
					["lstr"] = "LID_BOSSBANNER",
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("GROUPLOOTCONTAINER", false) and GroupLootContainer then
				local glfsw, glfsh = 256, 67
				if GroupLootFrame1 then
					local gw, gh = GroupLootFrame1:GetSize()
					if MoveAny:CanAccessValues(gw, gh) and type(gw) == "number" and type(gh) == "number" and gw > 0 and gh > 0 then glfsw, glfsh = gw, gh end
				end

				if MoveAny:CanModify(GroupLootContainer) then GroupLootContainer:SetSize(glfsw, glfsh) end
				if GroupLootContainer:GetPoint() == nil then MoveAny:SetPoint(GroupLootContainer, "CENTER", UIParent, "CENTER", 0, 0) end
				MoveAny:RegisterWidget({
					["name"] = "GroupLootContainer",
					["lstr"] = "LID_GROUPLOOTCONTAINER",
					["sw"] = glfsw,
					["sh"] = glfsh,
				})

				if GroupLootContainer_Update then
					hooksecurefunc("GroupLootContainer_Update", function(container)
						if not container or not container.maxIndex or not container.rollFrames then return end
						if MoveAny:CanModify(container) then container:SetHeight(glfsh) end
						local anchor = GroupLootContainer_MA_DRAG or container
						local reservedSize = 78
						local shown = 0
						local ownBonusRoll = BonusRollFrame and MoveAny:IsEnabled("BONUSROLLFRAME", false)
						for i = 1, container.maxIndex do
							local frame = container.rollFrames[i]
							if frame and not (ownBonusRoll and frame == BonusRollFrame) then
								MoveAny:InitGLF(frame, i)
								MoveAny:SetPoint(frame, "BOTTOM", anchor, "BOTTOM", 0, reservedSize * shown)
								shown = shown + 1
							end
						end
					end)
				end
			end
		end)

		MoveAny:AddElementLoader(function()
			if not MoveAny:IsEnabled("GROUPLOOTCONTAINER", false) and MoveAny:IsEnabled("GROUPLOOTFRAME1", false) then
				local glfsw, glfsh = 244, 84
				MoveAny:RegisterWidget({
					["name"] = "GroupLootFrame1",
					["lstr"] = "LID_GROUPLOOTFRAME1",
					["sw"] = glfsw,
					["sh"] = glfsh,
					["px"] = 0,
					["py"] = 200,
					["an"] = "BOTTOM",
					["re"] = "BOTTOM"
				})

				if GroupLootFrame1 then
					glfsw, glfsh = GroupLootFrame1:GetSize()
					for x = 2, 10 do
						local glf = _G["GroupLootFrame" .. x]
						if glf then
							hooksecurefunc(glf, "SetPoint", function(sel, ...)
								if ma_glfsetpoint[sel] then return end
								ma_glfsetpoint[sel] = true
								if MoveAny:CanModify(sel) then
									sel:SetMovable(true)
									if sel.SetUserPlaced and sel:IsMovable() then sel:SetUserPlaced(false) end
								end

								MoveAny:SetPoint(sel, "BOTTOM", _G["GroupLootFrame" .. (x - 1)], "TOP", 0, 4)
								ma_glfsetpoint[sel] = false
							end)

							hooksecurefunc(GroupLootFrame1, "SetScale", function(sel, scale)
								if not MoveAny:CanModify(glf) then return false end
								if MoveAny:CanAccessValues(scale) and type(scale) == "number" and scale > 0 then glf:SetScale(scale) end
							end)

							hooksecurefunc(GroupLootFrame1, "SetAlpha", function(sel, alpha) glf:SetAlpha(alpha) end)
						end
					end
				end
			end
		end)

		MoveAny.LoadMark("widgets 9 Bottom-LFG")
	end

	MoveAny:AddElementLoader(function()
		if MoveAny:IsEnabled("BONUSROLLFRAME", false) and BonusRollFrame then
			if rawget(BonusRollFrame, "SetPoint") then BonusRollFrame.SetPoint = nil end
			if rawget(BonusRollFrame, "ClearAllPoints") then BonusRollFrame.ClearAllPoints = nil end
			if BonusRollFrame:GetPoint() == nil then BonusRollFrame:SetPoint("CENTER", 0, 0) end
			MoveAny:RegisterWidget({
				["name"] = "BonusRollFrame",
				["lstr"] = "LID_BONUSROLLFRAME",
			})
		end
	end)

	MoveAny:AddElementLoader(function()
		if SpellActivationOverlayFrame and MoveAny:IsEnabled("SPELLACTIVATIONOVERLAYFRAME", false) then
			MoveAny:RegisterWidget({
				["name"] = "SpellActivationOverlayFrame",
				["lstr"] = "LID_SPELLACTIVATIONOVERLAYFRAME"
			})
		end
	end)

	MoveAny:AddElementLoader(function()
		if MainStatusTrackingBarContainer and MoveAny:IsEnabled("MainStatusTrackingBarContainer", false) then
			MoveAny:After(1, function()
				MoveAny:UpdateStatusTrackingBarWidth("MainStatusTrackingBarContainer")
				MoveAny:RegisterWidget({
					["name"] = "MainStatusTrackingBarContainer",
					["lstr"] = "LID_MainStatusTrackingBarContainer",
				})
			end, "MainStatusTrackingBarContainer")
		end
	end)

	MoveAny:AddElementLoader(function()
		if SecondaryStatusTrackingBarContainer and MoveAny:IsEnabled("SecondaryStatusTrackingBarContainer", false) then
			MoveAny:After(1, function()
				MoveAny:UpdateStatusTrackingBarWidth("SecondaryStatusTrackingBarContainer")
				MoveAny:RegisterWidget({
					["name"] = "SecondaryStatusTrackingBarContainer",
					["lstr"] = "LID_SecondaryStatusTrackingBarContainer",
				})
			end, "SecondaryStatusTrackingBarContainer")
		end
	end)

	MoveAny:AddElementLoader(function()
		if MainStatusTrackingBarContainer == nil and SecondaryStatusTrackingBarContainer == nil and StatusTrackingBarManager and MoveAny:IsEnabled("STATUSTRACKINGBARMANAGER", false) then
			-- StatusTrackingBarManager:EnableMouse( true ) -- destroys tooltip
			MoveAny:After(1, function()
				local ssw, ssh = StatusTrackingBarManager:GetSize()
				MoveAny:RegisterWidget({
					["name"] = "StatusTrackingBarManager",
					["lstr"] = "LID_STATUSTRACKINGBARMANAGER",
					["sw"] = ssw - 6,
					["sh"] = ssh - 8,
					["cleft"] = 0,
					["cright"] = 2,
					["ctop"] = 4,
					["cbottom"] = 4,
					["posx"] = 1,
					["posy"] = 4,
				})
			end, "MainStatusTrackingBarContainer")
		end
	end)

	MoveAny.LoadMark("BonusRoll/StatusTrackingBars")
	if MainMenuExpBar and ReputationWatchBar then
		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("REPUTATIONWATCHBAR", false) then
				local opts = nil
				ReputationWatchBar:SetParent(MoveAny:GetMainPanel())
				local function UpdateRepWatchBarSize()
					opts = MoveAny:GetEleOptions("ReputationWatchBar", "RegisterWidget: ReputationWatchBar")
					opts = opts or {}
					opts["WIDTH"] = opts["WIDTH"] or 1024
					opts["HEIGHT"] = opts["HEIGHT"] or 15
					if opts["WIDTH"] and opts["HEIGHT"] then
						if hookedRep == false then
							hookedRep = true
							_G.hooksecurefunc(ReputationWatchBar, "SetHeight", function(sel, nh)
								if ma_setheight[sel] or not MoveAny:IsEnabled("REPUTATIONWATCHBAR", false) then return end
								local curOpts = MoveAny:GetEleOptions("ReputationWatchBar", "RegisterWidget: ReputationWatchBar")
								if curOpts and curOpts["WIDTH"] and curOpts["HEIGHT"] and MoveAny:CanModify(sel) then
									ma_setheight[sel] = true
									sel:SetSize(curOpts["WIDTH"], curOpts["HEIGHT"])
									ma_setheight[sel] = false
								end
							end)
						end

						ReputationWatchBar:SetSize(opts["WIDTH"], opts["HEIGHT"])
						if MoveAny:GetDragFromName("ReputationWatchBar") then MoveAny:GetDragFromName("ReputationWatchBar"):SetSize(opts["WIDTH"], opts["HEIGHT"]) end
						if ReputationWatchBar.StatusBar then
							if hookedRepStatus == false then
								hookedRepStatus = true
								_G.hooksecurefunc(ReputationWatchBar.StatusBar, "SetHeight", function(sel, nh)
									if ma_setheight[sel] or not MoveAny:IsEnabled("REPUTATIONWATCHBAR", false) then return end
									local curOpts = MoveAny:GetEleOptions("ReputationWatchBar", "RegisterWidget: ReputationWatchBar")
									if curOpts and curOpts["WIDTH"] and curOpts["HEIGHT"] and MoveAny:CanModify(sel) then
										ma_setheight[sel] = true
										sel:SetSize(curOpts["WIDTH"], curOpts["HEIGHT"])
										ma_setheight[sel] = false
									end
								end)
							end

							ReputationWatchBar.StatusBar:SetSize(opts["WIDTH"], opts["HEIGHT"])
							local last = nil
							local id = 0
							MoveAny:ForeachRegions(ReputationWatchBar.StatusBar, function(region, x)
								if x == 5 or x == 6 or x == 7 or x == 8 or x == 9 or x == 10 or x == 11 or x == 12 then
									if x < 9 then region:SetTexCoord(0.01, 1.01, 0.03, 0.17) end
									region:ClearAllPoints()
									if x == 5 or x == 9 then
										region:SetPoint("LEFT", ReputationWatchBar.StatusBar, "LEFT", 0, 0)
									else
										region:SetPoint("LEFT", last, "RIGHT", 0, 0)
									end

									region:SetSize(opts["WIDTH"] / 4, opts["HEIGHT"])
									last = region
									id = id + 1
								end
							end, "REPBAR")
						end

						if ReputationWatchBar.OverlayFrame and ReputationWatchBar.OverlayFrame.Text then ReputationWatchBar.OverlayFrame.Text:SetText(ReputationWatchBar.OverlayFrame.Text:GetText()) end
					end
				end

				MoveAny:SetFrameUpdateSize(ReputationWatchBar, UpdateRepWatchBarSize)
				UpdateRepWatchBarSize()
				ReputationWatchBar:ClearAllPoints()
				ReputationWatchBar:SetPoint("BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 0, 130)
				MoveAny:RegisterWidget({
					["name"] = "ReputationWatchBar",
					["lstr"] = "LID_REPUTATIONWATCHBAR",
					["sw"] = opts and opts["WIDTH"] or nil,
					["sh"] = opts and opts["HEIGHT"] or nil
				})
			end
		end)

		MoveAny:AddElementLoader(function()
			if MoveAny:IsEnabled("MAINMENUEXPBAR", false) then
				local opts = nil
				MainMenuExpBar:SetParent(MoveAny:GetMainPanel())
				local function UpdateMainMenuExpBarSize()
					opts = MoveAny:GetEleOptions("MainMenuExpBar", "RegisterWidget: MainMenuExpBar")
					opts = opts or {}
					opts["WIDTH"] = opts["WIDTH"] or 1024
					opts["HEIGHT"] = opts["HEIGHT"] or 15
					if opts["WIDTH"] and opts["HEIGHT"] then
						MainMenuExpBar:SetSize(opts["WIDTH"], opts["HEIGHT"])
						if MoveAny:GetDragFromName("MainMenuExpBar") then MoveAny:GetDragFromName("MainMenuExpBar"):SetSize(opts["WIDTH"], opts["HEIGHT"]) end
						local last = nil
						MoveAny:ForeachRegions(MainMenuExpBar, function(region, x)
							if x == 1 then region:SetSize(opts["WIDTH"], opts["HEIGHT"]) end
							if x == 2 or x == 3 or x == 4 or x == 5 then
								region:ClearAllPoints()
								if x == 2 then
									region:SetPoint("LEFT", MainMenuExpBar, "LEFT", 0, 0)
								else
									region:SetPoint("LEFT", last, "RIGHT", 0, 0)
								end

								region:SetSize(opts["WIDTH"] / 4, opts["HEIGHT"])
								last = region
							end
						end, "XPBar")

						if MainMenuBarExpText then MainMenuBarExpText:SetText(MainMenuBarExpText:GetText()) end
					end
				end

				MoveAny:SetFrameUpdateSize(MainMenuExpBar, UpdateMainMenuExpBarSize)
				UpdateMainMenuExpBarSize()
				MainMenuExpBar:ClearAllPoints()
				MainMenuExpBar:SetPoint("BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 0, 140)
				MoveAny:RegisterWidget({
					["name"] = "MainMenuExpBar",
					["lstr"] = "LID_MAINMENUEXPBAR",
					["sw"] = opts and opts["WIDTH"] or nil,
					["sh"] = opts and opts["HEIGHT"] or nil
				})
			end
		end)
	end

	MoveAny:AddElementLoader(function()
		if (MoveAny:GetWoWBuild() == "WRATH" or MoveAny:GetWoWBuild() == "CATA" or MoveAny:IsForever()) and class == "SHAMAN" then
			if MultiCastActionBarFrame then MultiCastActionBarFrame:SetParent(MoveAny:GetMainPanel()) end
			if MoveAny:IsEnabled("TOTEMBAR", false) then
				MoveAny:RegisterWidget({
					["name"] = "MultiCastActionBarFrame",
					["lstr"] = "LID_TOTEMBAR",
					["userplaced"] = true,
					["secure"] = true,
					["soft"] = true,
				})
			end
		end
	end)

	MoveAny:AddElementLoader(function()
		if not MoveAny:IsForever() and not GamepadMainActionBarFrame and not PromptedBindingFooter then return end
		if MoveAny:IsEnabled("GAMEPADACTIONBAR", false) then
			MoveAny:RegisterWidget({
				["name"] = "GamepadMainActionBarFrame",
				["lstr"] = "LID_GAMEPADACTIONBAR",
				["userplaced"] = true,
				["secure"] = true,
			})
		end

		if MoveAny:IsEnabled("PROMPTEDBINDINGFOOTER", false) then
			MoveAny:RegisterWidget({
				["name"] = "PromptedBindingFooter",
				["lstr"] = "LID_PROMPTEDBINDINGFOOTER",
				["userplaced"] = true,
			})
		end
	end)

	MoveAny.LoadMark("ExpRep/Totem")
	MoveAny:AddElementLoader(function()
		if MoveAny:IsEnabled("ALERTFRAME", false) then
			local afsw, afsh = 276, 68
			MoveAny:RegisterWidget({
				["name"] = "AlertFrame",
				["lstr"] = "LID_ALERTFRAME",
				["sw"] = afsw,
				["sh"] = afsh
			})

			if AlertFrame and AlertFrame.AddAlertFrame then
				local alertFrames = setmetatable({}, {__mode = "k"})
				local function SetAlertScale(frame, scale)
					if InCombatLockdown() and frame.IsProtected and frame:IsProtected() then return end
					frame:SetScale(scale)
				end

				hooksecurefunc(AlertFrame, "SetScale", function(sel, scale)
					if InCombatLockdown() and sel:IsProtected() then return end
					if type(scale) ~= "number" then return end
					for frame in pairs(alertFrames) do
						SetAlertScale(frame, scale)
					end
				end)

				hooksecurefunc(AlertFrame, "SetAlpha", function(sel, alpha)
					for frame in pairs(alertFrames) do
						frame:SetAlpha(alpha)
					end
				end)

				hooksecurefunc(AlertFrame, "AddAlertFrame", function(se, frame)
					if not frame or frame == AlertFrame or alertFrames[frame] then return end
					alertFrames[frame] = true
					SetAlertScale(frame, AlertFrame:GetScale())
					frame:SetAlpha(AlertFrame:GetAlpha())
				end)
			end

			if AlertFrame and AlertFrame.UpdateAnchors and AlertFrame.alertFrameSubSystems and GroupLootContainer then
				local function SkipGroupLootContainer()
					if not GroupLootContainer:IsShown() then return false end
					if not MoveAny:IsEnabled("GROUPLOOTCONTAINER", false) then return true end
					local ownBonusRoll = BonusRollFrame and MoveAny:IsEnabled("BONUSROLLFRAME", false)
					for _, frame in pairs(GroupLootContainer.rollFrames or {}) do
						if not (ownBonusRoll and frame == BonusRollFrame) then return false end
					end
					return true
				end

				hooksecurefunc(AlertFrame, "UpdateAnchors", function(sel)
					if not SkipGroupLootContainer() then return end
					local relativeFrame = sel.baseAnchorFrame or sel
					for _, subSystem in ipairs(sel.alertFrameSubSystems) do
						if subSystem.anchorFrame ~= GroupLootContainer then
							local resultFrame = subSystem:AdjustAnchors(relativeFrame)
							if resultFrame and (not resultFrame.IsInDefaultPosition or resultFrame:IsInDefaultPosition()) then relativeFrame = resultFrame end
						end
					end
				end)
			end
		end
	end)

	for i = 1, 10 do
		local cf = _G["ChatFrame" .. i]
		if cf and i > 1 then
			MoveAny:AddElementLoader(function()
				if MoveAny:IsEnabled("CHATBUTTONFRAME" .. i, false) then
					local cbf = _G["ChatFrame" .. i .. "ButtonFrame"]
					if cbf then
						hooksecurefunc(cbf, "SetPoint", function(sel, ...)
							if ma_cbfsetpoint[sel] then return end
							if MoveAny:CanModify(sel) then
								sel:SetMovable(true)
								if sel.SetUserPlaced and sel:IsMovable() then sel:SetUserPlaced(true) end
							end

							ma_cbfsetpoint[sel] = true
							MoveAny:After(0.0, function()
								local btnF = _G["ChatFrame" .. i .. "ButtonFrame"]
								local ssw = btnF and btnF:GetSize()
								if MoveAny:CanModify(sel) and MoveAny:CanAccessValues(ssw) and type(ssw) == "number" and ssw > 0 then sel:SetSize(ssw, ssw * 6) end
								MoveAny:SetPoint(sel, "BOTTOM", _G["ChatFrame" .. 1 .. "ButtonFrame"], "BOTTOM", 0, 0)
								ma_cbfsetpoint[sel] = false
							end, "cbfsetpoint")
						end)

						if MoveAny:CanModify(cbf) then
							cbf:SetMovable(true)
							if cbf.SetUserPlaced and cbf:IsMovable() then cbf:SetUserPlaced(true) end
						end

						MoveAny:SetPoint(cbf, "BOTTOM", _G["ChatFrame" .. 1 .. "ButtonFrame"], "BOTTOM", 0, 0)
					end

					if not MoveAny.activeTabInitialized then
						MoveAny.activeTabInitialized = true
						local chatButtonFrames = {}
						for x = 1, 10 do
							chatButtonFrames[x] = _G["ChatFrame" .. x .. "ButtonFrame"]
						end

						function MoveAny:UpdateActiveTab()
							local selectedId = 1
							if SELECTED_CHAT_FRAME then selectedId = SELECTED_CHAT_FRAME:GetID() end
							for x = 1, 10 do
								local cbff = chatButtonFrames[x] or _G["ChatFrame" .. x .. "ButtonFrame"]
								if cbff then
									chatButtonFrames[x] = cbff
									if MoveAny:CanModify(cbff) then
										if x == selectedId then
											cbff:Show()
										else
											cbff:Hide()
										end
									end
								end
							end
						end

						local hookedTab = false
						if type(FCF_SelectDockFrame) == "function" then
							_G.hooksecurefunc("FCF_SelectDockFrame", MoveAny.UpdateActiveTab)
							hookedTab = true
						end

						if type(FCF_Tab_OnClick) == "function" then
							_G.hooksecurefunc("FCF_Tab_OnClick", MoveAny.UpdateActiveTab)
							hookedTab = true
						end

						if not hookedTab then
							local function PollActiveTab()
								MoveAny:UpdateActiveTab()
								MoveAny:After(0.25, PollActiveTab, "UpdateActiveTab")
							end

							PollActiveTab()
						else
							MoveAny:UpdateActiveTab()
						end
					else
						MoveAny:UpdateActiveTab()
					end
				end
			end)

			MoveAny:AddElementLoader(function()
				if MoveAny:IsEnabled("CHATEDITBOX", false) then
					local ceb = _G["ChatFrame" .. i .. "EditBox"]
					if ceb then
						hooksecurefunc(ceb, "SetPoint", function(sel, ...)
							if ma_cebsetpoint[sel] then return end
							if MoveAny:CanModify(sel) then
								sel:SetMovable(true)
								if sel.SetUserPlaced and sel:IsMovable() then sel:SetUserPlaced(true) end
							end

							ma_cebsetpoint[sel] = true
							if _G["ChatFrame" .. 1 .. "EditBox"] then
								local ew, eh = _G["ChatFrame" .. 1 .. "EditBox"]:GetSize()
								if MoveAny:CanModify(sel) and MoveAny:CanAccessValues(ew, eh) and type(ew) == "number" and type(eh) == "number" then sel:SetSize(ew, eh) end
								MoveAny:SetPoint(sel, "CENTER", _G["ChatFrame" .. 1 .. "EditBox"], "CENTER", 0, 0)
							end

							ma_cebsetpoint[sel] = false
						end)

						if MoveAny:CanModify(ceb) then
							ceb:SetMovable(true)
							if ceb.SetUserPlaced and ceb:IsMovable() then ceb:SetUserPlaced(true) end
						end

						MoveAny:SetPoint(ceb, "CENTER", _G["ChatFrame" .. 1 .. "EditBox"], "CENTER", 0, 0)
					end
				end
			end)
		end
	end

	MoveAny:AddElementLoader(function()
		if MoveAny:IsEnabled("LOSSOFCONTROLFRAME", false) then
			MoveAny:RegisterWidget({
				["name"] = "LossOfControlFrame",
				["lstr"] = "LID_LOSSOFCONTROLFRAME"
			})
		end
	end)

	MoveAny:AddElementLoader(function()
		if MoveAny:IsEnabled("GHOSTFRAME", false) then
			MoveAny:RegisterWidget({
				["name"] = "GhostFrame",
				["lstr"] = "LID_GHOSTFRAME",
				["sw"] = 130,
				["sh"] = 45,
			})
		end
	end)

	if UIPARENT_MANAGED_FRAME_POSITIONS and UIPARENT_MANAGED_FRAME_POSITIONS["ArenaEnemyFrames"] and ArenaEnemyFrames then
		ArenaEnemyFrames:SetMovable(true)
		ArenaEnemyFrames:SetUserPlaced(true)
		UIPARENT_MANAGED_FRAME_POSITIONS["ArenaEnemyFrames"] = nil
	end

	MoveAny.LoadMark("AlertFrames-ArenaEnemy")
	MoveAny:InitMALock()
	MoveAny.LoadMark("MALock 5 finder/rest")
	MoveAny:AddElementLoader(function()
		if MoveAny.InitMinimap then MoveAny:InitMinimap() end
	end)
	MoveAny:AddElementLoader(function()
		if MoveAny.InitBuffBar then MoveAny:InitBuffBar() end
	end)
	MoveAny:AddElementLoader(function()
		if MoveAny.InitDebuffBar then MoveAny:InitDebuffBar() end
	end)
	if MoveAny.InitAuraDurations then MoveAny:InitAuraDurations() end
	if not MoveAny:IsAddOnLoaded("Dominos") then
		MoveAny:AddElementLoader(function()
			if MoveAny.InitMicroMenu then MoveAny:InitMicroMenu() end
		end)
		if MoveAny.InitBags then MoveAny:InitBags() end
	end

	MoveAny:AddElementLoader(function()
		if MoveAny.InitMAFPSFrame then MoveAny:InitMAFPSFrame() end
	end)
	MoveAny:AddElementLoader(function()
		if MoveAny.InitMACombatText then MoveAny:InitMACombatText() end
	end)
	if MoveAny.InitMultiCastActionBar then MoveAny:InitMultiCastActionBar() end
	if MoveAny.InitPartyFrame then MoveAny:InitPartyFrame() end
	MoveAny.LoadMark("Minimap/Buffs/Micro/Bags/Party")
	if MoveAny.MoveFrames then MoveAny:MoveFrames() end
	MoveAny.LoadMark("MoveFrames")
	if MoveAny.InitMAVehicleSeatIndicator then MoveAny:InitMAVehicleSeatIndicator() end
	if WorldMapFrame then
		if WorldMapFrame.Minimize then
			hooksecurefunc(WorldMapFrame, "Minimize", function(sel)
				if MoveAny:HasExternalWorldMapDrag() then return end
				if MoveAny:CanModify(sel) then (sel.SetScaleBase or sel.SetScale)(sel, 1) end
				MoveAny:ApplyWorldMapPoint()
			end)

			hooksecurefunc(WorldMapFrame, "Maximize", function(sel)
				if MoveAny:HasExternalWorldMapDrag() then return end
				if MoveAny:CanModify(sel) then (sel.SetScaleBase or sel.SetScale)(sel, 1) end
				MoveAny:ApplyWorldMapPoint()
			end)
		end

		if WorldMapFrame and (MoveAny:GetWoWBuild() ~= "RETAIL" and MoveAny:GetWoWBuild() ~= "CLASSIC" and MoveAny:GetWoWBuild() ~= "TBC") and WorldMapFrame.ScrollContainer then
			WorldMapFrame.ScrollContainer.GetCursorPosition = function(fr)
				local x, y = MapCanvasScrollControllerMixin.GetCursorPosition(fr)
				if MoveAny:HasExternalWorldMapDrag() then return x, y end
				local scale = WorldMapFrame:GetScale()
				if not MoveAny:IsAddOnLoaded("Mapster") and not MoveAny:IsAddOnLoaded("GW2_UI") then
					return x / scale, y / scale
				else
					local reverseEffectiveScale = 1 / UIParent:GetEffectiveScale()
					return x / scale * reverseEffectiveScale, y / scale * reverseEffectiveScale
				end
			end
		end
	end

	MoveAny.LoadMark("VehicleSeat/WorldMap")
	if MoveAny:IsEnabled("MALOCK", false) and not InCombatLockdown() then MoveAny:ShowMALock() end
	if MoveAny:IsEnabled("MAPROFILES", false) then MoveAny:ShowProfiles() end
	MoveAny:After(1, function() if MoveAny.InitAlphas then MoveAny:InitAlphas() end end, "Init CheckAlphas")
	if MoveAny.UpdateMALock then MoveAny:UpdateMALock() end
	MoveAny.LoadMark("Lock/Profiles/UpdateMALock")
end
