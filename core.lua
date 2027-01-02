local _, MoveAny = ...
local hooksecurefunc = MoveAny.hooksecurefunc
local CreateFrame = _G["CreateFrame"]
local InCombatLockdown = _G["InCombatLockdown"]
local colors = {}
colors["bg"] = {0.03, 0.03, 0.03}
colors["se"] = {1.0, 1.0, 0.0}
colors["el"] = {0.6, 0.84, 1.0}
colors["hidden"] = {1.0, 0.0, 0.0}
colors["clickthrough"] = {0.2, 0.2, 1.0}
function MoveAny:GetColor(key)
	local c = colors[key] or colors["el"]
	return c[1], c[2], c[3]
end

local MADF = {}
function MoveAny:GetDragFrames()
	return MADF
end

local maWeakMeta = {__mode = "k"}
local maMasqueButtonData = setmetatable({}, maWeakMeta)
function MoveAny:GetMasqueButtonData(btn)
	if btn == nil then return nil end
	return maMasqueButtonData[btn]
end

function MoveAny:SetMasqueButtonData(btn, data)
	if btn == nil then return end
	maMasqueButtonData[btn] = data
end

local maFrameUpdateSize = setmetatable({}, maWeakMeta)
function MoveAny:SetFrameUpdateSize(frame, fn)
	if frame == nil then return end
	maFrameUpdateSize[frame] = fn
end

function MoveAny:RunFrameUpdateSize(frame)
	if frame == nil then return end
	local fn = maFrameUpdateSize[frame]
	if fn then
		fn()
	elseif frame.UpdateSize then
		frame:UpdateSize()
	end
end

local maFrameMouseDown = setmetatable({}, maWeakMeta)
local maFrameMouseUp = setmetatable({}, maWeakMeta)
function MoveAny:SetFrameMouseHandlers(frame, onDown, onUp)
	if frame == nil then return end
	maFrameMouseDown[frame] = onDown
	maFrameMouseUp[frame] = onUp
end

function MoveAny:GetFrameMouseHandlers(frame)
	if frame == nil then return nil, nil end
	return maFrameMouseDown[frame], maFrameMouseUp[frame]
end

local maAbBtnLayout = setmetatable({}, maWeakMeta)
function MoveAny:SetAbBtnLayout(btn, ofx, ofy, rsw, rsh)
	if btn == nil then return end
	local layout = maAbBtnLayout[btn]
	if layout == nil then
		layout = {}
		maAbBtnLayout[btn] = layout
	end

	layout.ofx = ofx
	layout.ofy = ofy
	layout.rsw = rsw
	layout.rsh = rsh
end

function MoveAny:GetAbBtnLayout(btn)
	if btn == nil then return nil end
	return maAbBtnLayout[btn]
end

function MoveAny:SafeSetClampRectInsets(frame, l, r, t, b, guardTab, deferKey)
	if not C_Widget.IsWidget(frame) or frame.SetClampRectInsets == nil then return end
	local function apply()
		if not MoveAny:CanModify(frame) then return end
		if guardTab then guardTab[frame] = true end
		pcall(frame.SetClampRectInsets, frame, l, r, t, b)
		if guardTab then guardTab[frame] = false end
	end

	if MoveAny:CanModify(frame) then
		apply()
	elseif deferKey then
		MoveAny:SafeExec(frame, apply, deferKey)
	end
end

MoveAny.LANGUAGES = {{"English", "enUS"}, {"Deutsch", "deDE"}, {"Español (España)", "esES"}, {"Español (México)", "esMX"}, {"Français", "frFR"}, {"Italiano", "itIT"}, {"한국어", "koKR"}, {"Polski", "plPL"}, {"Português (Brasil)", "ptBR"}, {"Русский", "ruRU"}, {"Türkçe", "trTR"}, {"Українська", "ukUA"}, {"简体中文", "zhCN"}, {"繁體中文", "zhTW"}}
local languageNames = {}
for _, info in ipairs(MoveAny.LANGUAGES) do
	languageNames[info[2]] = info[1]
end

function MoveAny:GetLanguage()
	local lang = type(MATAB) == "table" and MATAB["LANGUAGE"] or nil
	if lang ~= nil and languageNames[lang] ~= nil then return lang end
	if languageNames[GetLocale()] ~= nil then return GetLocale() end
	return "enUS"
end

function MoveAny:GetLanguageName(lang)
	lang = lang or MoveAny:GetLanguage()
	return languageNames[lang] or lang
end

function MoveAny:SetLanguage(lang)
	if languageNames[lang] == nil or lang == MoveAny:GetLanguage() or type(MATAB) ~= "table" then return end
	if lang == GetLocale() then
		MATAB["LANGUAGE"] = nil
	else
		MATAB["LANGUAGE"] = lang
	end

	if MoveAny.RefreshLanguage then MoveAny:RefreshLanguage() end
end

local LibTrans = MoveAny.Trans
function MoveAny:Trans(key, lang, ...)
	return LibTrans(self, key, lang or MoveAny:GetLanguage(), ...)
end

--[[ HIDEPANEL ]]
local MAHIDDEN = CreateFrame("Frame", "MAHIDDEN", UIParent)
function MoveAny:GetHidden()
	return MAHIDDEN
end

MoveAny:GetHidden():SetAllPoints(UIParent)
MoveAny:GetHidden():Hide()
MoveAny:GetHidden().unit = "player"
MoveAny:GetHidden().auraRows = 0
local sethidden = {}
local sethiddenSetup = {}
local sethiddenParent = {}
local sethiddenCanParent = {}
local sethiddenCanHide = {}
local oldsethiddenparent = {}
local oldsethiddenshown = {}
local createFrameHookRegistered = false
local noHiddenParent = {
	["TargetFrameToT"] = true,
	["FocusFrameToT"] = true,
}

local function ApplyHiddenParent(frame)
	local parent = frame:GetParent()
	if parent ~= MoveAny:GetHidden() and oldsethiddenparent[frame] == nil then oldsethiddenparent[frame] = parent end
	frame:SetParent(MoveAny:GetHidden())
end

local function TrySetHiddenParent(frame)
	if not MoveAny:CanModify(frame) then return false end
	return pcall(ApplyHiddenParent, frame)
end

local function onCreateFrameHideCheck(_, _, parent)
	if parent == nil then return end
	if sethidden[parent] then MoveAny:HideFrame(parent) end
end

local function SetupHiddenParentHooks(frame)
	sethiddenCanParent[frame] = true
	sethiddenParent[frame] = true
	local setparent = false
	local function ReparentToHidden(sel)
		if sethidden[sel] == nil or setparent then return end
		if not MoveAny:CanModify(sel) then return end
		if sel:GetParent() == MoveAny:GetHidden() then return end
		setparent = true
		pcall(sel.SetParent, sel, MoveAny:GetHidden())
		setparent = false
	end

	hooksecurefunc(frame, "SetParent", function(sel)
		if sethidden[sel] == nil or setparent then return end
		if sel:GetParent() == MoveAny:GetHidden() then return end
		if MoveAny:CanModify(sel) then
			ReparentToHidden(sel)
		else
			if sel.SetAlpha then sel:SetAlpha(0) end
			if sel.IsProtected then MoveAny:SafeExec(sel, function() ReparentToHidden(sel) end, "HideFrame SetParent " .. tostring(sel)) end
		end
	end)

	if not sethiddenCanHide[frame] then return end
	local hideAgainPending = false
	local function HideAgainNow(sel)
		if sethidden[sel] == nil then return end
		if not MoveAny:CanModify(sel) then
			if hideAgainPending then return end
			hideAgainPending = true
			MoveAny:After(0.1, function()
				hideAgainPending = false
				HideAgainNow(sel)
			end, "HideFrame HideAgain")
			return
		end

		(sel.HideBase or sel.Hide)(sel)
	end

	local function HideAgain(sel, shown)
		if sethidden[sel] == nil then return end
		if shown ~= nil and not MoveAny:CanAccessValues(shown) then
			oldsethiddenshown[sel] = true
		else
			oldsethiddenshown[sel] = shown ~= false
		end

		HideAgainNow(sel)
	end

	hooksecurefunc(frame, "Show", HideAgain)
	if frame.SetShown then hooksecurefunc(frame, "SetShown", HideAgain) end
end

local hiddenChildOrig = setmetatable({}, maWeakMeta)
local function CaptureHiddenChildOrig(child)
	if hiddenChildOrig[child] ~= nil then return end
	local origAlpha = child.GetAlpha and child:GetAlpha()
	if not MoveAny:CanAccessValues(origAlpha) then origAlpha = 1 end
	local origMouse = child.IsMouseEnabled and child:IsMouseEnabled()
	if not MoveAny:CanAccessValues(origMouse) then origMouse = nil end
	local origIgnore = child.IsIgnoringParentAlpha and child:IsIgnoringParentAlpha()
	if not MoveAny:CanAccessValues(origIgnore) then origIgnore = nil end
	hiddenChildOrig[child] = {
		alpha = origAlpha,
		mouse = origMouse,
		ignore = origIgnore,
	}
end

local function HideAlphaChild(child)
	CaptureHiddenChildOrig(child)
	if child.SetIgnoreParentAlpha then child:SetIgnoreParentAlpha(false) end
	if child.SetAlpha then child:SetAlpha(0) end
	if MoveAny:CanModify(child) and child.EnableMouse then child:EnableMouse(false) end
end

local function RestoreAlphaChild(child)
	local orig = hiddenChildOrig[child]
	if orig == nil then return end
	hiddenChildOrig[child] = nil
	if orig.ignore ~= nil and child.SetIgnoreParentAlpha then child:SetIgnoreParentAlpha(orig.ignore) end
	if child.SetAlpha then child:SetAlpha(orig.alpha or 1) end
	if orig.mouse ~= nil and MoveAny:CanModify(child) and child.EnableMouse then child:EnableMouse(orig.mouse) end
end

local function DisableMouseChild(child)
	if MoveAny:CanModify(child) and child.EnableMouse then child:EnableMouse(false) end
end

local function SetupHiddenAlphaHooks(frame)
	local setalpha = false
	hooksecurefunc(frame, "SetAlpha", function(sel)
		if sethidden[sel] == nil or setalpha then return end
		setalpha = true
		sel:SetAlpha(0)
		if MoveAny:CanModify(sel) and sel.EnableMouse then sel:EnableMouse(false) end
		if sel.GetChildren then MoveAny:ForeachChildren(sel, HideAlphaChild, "HideFrame ForeachChildren 1") end
		setalpha = false
	end)

	hooksecurefunc(frame, "Show", function(sel)
		if sethidden[sel] == nil then return end
		MoveAny:HideFrame(sel)
	end)

	local enableMouse = false
	local function DisableMouseHidden(sel)
		if sethidden[sel] == nil or enableMouse then return end
		if not MoveAny:CanModify(sel) then return end
		enableMouse = true
		if sel.EnableMouse then sel:EnableMouse(false) end
		if sel.GetChildren then MoveAny:ForeachChildren(sel, DisableMouseChild, "HideFrame ForeachChildren 3") end
		enableMouse = false
	end

	hooksecurefunc(frame, "EnableMouse", function(sel, enabled)
		if sethidden[sel] == nil or enableMouse or enabled == false then return end
		if MoveAny:CanModify(sel) then
			DisableMouseHidden(sel)
		elseif sel.IsProtected then
			MoveAny:SafeExec(sel, function() DisableMouseHidden(sel) end, "HideFrame EnableMouse " .. tostring(sel))
		end
	end)

	if not createFrameHookRegistered then
		createFrameHookRegistered = true
		hooksecurefunc("CreateFrame", onCreateFrameHideCheck)
	end
end

function MoveAny:HideFrame(frame)
	if frame == nil or (frame.IsForbidden and frame:IsForbidden()) then return end
	sethidden[frame] = true
	if sethiddenCanHide[frame] == nil then sethiddenCanHide[frame] = not (frame.IsProtected and frame:IsProtected()) end
	if frame.SetAlpha then frame:SetAlpha(0) end
	if not MoveAny:CanModify(frame) then
		if frame.IsProtected then
			MoveAny:SafeExec(frame, function()
				if sethidden[frame] and MoveAny:CanModify(frame) then MoveAny:HideFrame(frame) end
			end, "HideFrame " .. tostring(frame))
		end

		return
	end

	if frame.EnableMouse then frame:EnableMouse(false) end
	if sethiddenSetup[frame] == nil then
		sethiddenSetup[frame] = true
		local ok = not noHiddenParent[frame:GetName() or ""] and TrySetHiddenParent(frame)
		if ok then
			SetupHiddenParentHooks(frame)
		else
			SetupHiddenAlphaHooks(frame)
		end
	end

	if sethiddenCanParent[frame] then
		if (sethiddenParent[frame] == nil or frame:GetParent() ~= MoveAny:GetHidden()) and TrySetHiddenParent(frame) then sethiddenParent[frame] = true end
		if sethiddenCanHide[frame] and MoveAny:CanModify(frame) then
			if oldsethiddenshown[frame] == nil then oldsethiddenshown[frame] = frame:IsShown() end
			(frame.HideBase or frame.Hide)(frame)
		end
	elseif frame.GetChildren then
		MoveAny:ForeachChildren(frame, HideAlphaChild, "HideFrame ForeachChildren")
	end
end

function MoveAny:ShowFrame(frame)
	if frame == nil or (frame.IsForbidden and frame:IsForbidden()) then return end
	sethidden[frame] = nil
	if frame.SetAlpha then frame:SetAlpha(1) end
	if not MoveAny:CanModify(frame) then
		if frame.IsProtected then
			MoveAny:SafeExec(frame, function()
				if sethidden[frame] == nil and MoveAny:CanModify(frame) then MoveAny:ShowFrame(frame) end
			end, "ShowFrame " .. tostring(frame))
		end

		return
	end

	if sethiddenParent[frame] then
		sethiddenParent[frame] = nil
		pcall(function()
			local target = oldsethiddenparent[frame] or MoveAny:GetMainPanel()
			if frame:GetParent() ~= target then frame:SetParent(target) end
			oldsethiddenparent[frame] = nil
		end)
	end

	if not sethiddenCanParent[frame] and frame.GetChildren then MoveAny:ForeachChildren(frame, RestoreAlphaChild, "ShowFrame ForeachChildren") end
	if oldsethiddenshown[frame] ~= nil then
		if oldsethiddenshown[frame] then (frame.ShowBase or frame.Show)(frame) end
		oldsethiddenshown[frame] = nil
	end

	if frame.EnableMouse then frame:EnableMouse(true) end
end

--[[ HIDEPANEL ]]
function MoveAny:GetMainPanel()
	return UIParent
end

local isToggling = false
function MoveAny:Unlock()
	if not isToggling then
		isToggling = true
		MoveAny:SetEnabled("MALOCK", true)
		isToggling = false
	else
		MoveAny:MSG("[Unlock] Settings Frame is toggling. ShowMenu: " .. tostring(MoveAny:IsEnabled("MALOCK", false)))
	end
end

function MoveAny:Lock()
	if not isToggling then
		isToggling = true
		MoveAny:SetEnabled("MALOCK", false)
		isToggling = false
	else
		MoveAny:MSG("[Lock] Settings Frame is toggling. ShowMenu: " .. tostring(MoveAny:IsEnabled("MALOCK", false)))
	end
end

function MoveAny:IsMALockNotReady()
	if MALock == nil then
		MoveAny:MSG("Settings Frame is not created yet, maybe you got an error? If not error, please install BugSack, Buggrabber to see the error.")
		return true
	end
	return false
end

MoveAny.editorVisibility = {grid = true, movers = true}
function MoveAny:IsEditorMoverVisible(name)
	local dragframe = MoveAny:GetDragFromName(name)
	if dragframe and dragframe.maActive and not dragframe.maActive() then return false end
	if not MoveAny:IsEnabled("MALOCK", false) or MoveAny:IsInCombat() then return false end
	if MoveAny:GetEleOption(name, "Hide", false, "EditorVisibility") then return not MoveAny:IsEnabled("HIDEHIDDENFRAMES", false) end
	return MoveAny.editorVisibility.movers
end

function MoveAny:UpdateEditorVisibility()
	local open = MoveAny:IsEnabled("MALOCK", false) and not MoveAny:IsInCombat()
	if MAGridFrame then
		if open and MoveAny.editorVisibility.grid then MAGridFrame:Show() else MAGridFrame:Hide() end
	end

	for _, df in pairs(MoveAny:GetDragFrames()) do
		if MoveAny:IsEditorMoverVisible(df.maName) then df:Show() else df:Hide() end
	end

	if MALock and MALock.VisibilityButtons then
		local hidden = not MoveAny:IsEnabled("HIDEHIDDENFRAMES", false)
		local states = {MoveAny.editorVisibility.grid and MoveAny.editorVisibility.movers and hidden, MoveAny.editorVisibility.grid, MoveAny.editorVisibility.movers and hidden, hidden, MoveAny:IsEnabled("SNAPTOELEMENTS", true)}
		for i, button in ipairs(MALock.VisibilityButtons) do
			for _, texture in ipairs(button.icons) do
				texture:SetDesaturated(not states[i])
				if states[i] then
					if texture.maTinted then texture:SetVertexColor(1, 0.82, 0) else texture:SetVertexColor(1, 1, 1) end
				else
					texture:SetVertexColor(0.4, 0.4, 0.4)
				end
			end
		end
	end
end

function MoveAny:ToggleEditorVisibility(kind)
	if InCombatLockdown() then return end
	local state = MoveAny.editorVisibility
	local hidden = not MoveAny:IsEnabled("HIDEHIDDENFRAMES", false)
	if kind == 1 then
		local show = not (state.grid or state.movers or hidden)
		state.grid, state.movers = show, show
		MoveAny:SetEnabled("HIDEHIDDENFRAMES", not show)
	elseif kind == 2 then
		state.grid = not state.grid
	elseif kind == 3 then
		local show = not (state.movers or hidden)
		state.movers = show
		MoveAny:SetEnabled("HIDEHIDDENFRAMES", not show)
	elseif kind == 4 then
		MoveAny:SetEnabled("HIDEHIDDENFRAMES", hidden)
	elseif kind == 5 then
		MoveAny:SetEnabled("SNAPTOELEMENTS", not MoveAny:IsEnabled("SNAPTOELEMENTS", true))
		MoveAny:UpdateSnapVisibility()
	end

	MoveAny:ClearSelectEle()
	MoveAny:UpdateEditorVisibility()
end

local inCombat = false
function MoveAny:IsInCombat()
	return InCombatLockdown() or UnitAffectingCombat("player")
end

function MoveAny:SafeHideEditorFrame(frame)
	if frame == nil then return end
	if InCombatLockdown() and frame:IsProtected() then
		frame.maCombatHidden = true
		frame:SetAlpha(0)
	else
		frame:Hide()
	end
end

function MoveAny:RestoreEditorFrameAlpha(frame)
	if frame and frame.maCombatHidden then
		frame.maCombatHidden = nil
		frame:SetAlpha(1)
	end
end

function MoveAny:ShowMALock()
	if MoveAny:IsMALockNotReady() then return end
	MoveAny:Unlock()
	if MoveAny:IsInCombat() then
		inCombat = true
		MoveAny:HideMALock(true)
		return
	end

	if MoveAny:IsEnabled("MALOCK", false) then
		MoveAny:RestoreEleOptions()
		if MALock then
			MoveAny:RestoreEditorFrameAlpha(MALock)
			MoveAny:RestoreEditorFrameAlpha(MAGridFrame)
			for _, df in pairs(MoveAny:GetDragFrames()) do
				MoveAny:RestoreEditorFrameAlpha(df)
			end

			if not MoveAny:MAGV("TIPSSEEN", false) then MoveAny:MASV("TIPSSEEN", true) end
			MALock:Show()
			MoveAny:UpdateEditorVisibility()
		else
			MoveAny:MSG("[ShowMALock] Settings Frame couldn't be created, please tell dev.")
		end
	end
end

function MoveAny:HideMALock(onlyHide)
	if MoveAny:IsMALockNotReady() then return end
	if not onlyHide then MoveAny:Lock() end
	if onlyHide or not MoveAny:IsEnabled("MALOCK", false) then
		MoveAny:HideEleOptions()
		for i, df in pairs(MoveAny:GetDragFrames()) do
			MoveAny:SafeHideEditorFrame(df)
		end

		if MALock then
			MoveAny:SafeHideEditorFrame(MALock)
			MoveAny:SafeHideEditorFrame(MAGridFrame)
		else
			MoveAny:MSG("[HideMALock] Settings Frame couldn't be created, please tell dev.")
		end
	end
end

function MoveAny:ToggleMALock()
	if MoveAny:IsMALockNotReady() then return end
	if InCombatLockdown() then
		MoveAny:INFO("Can't Toggle Settings Frame in combat.")
		return
	end

	if MoveAny:IsEnabled("MALOCK", false) and MoveAny.IsReloadNeeded and MoveAny:IsReloadNeeded() then
		MoveAny:INFO("Can't Toggle Settings Frame when it is not saved.")
		return
	end

	if not MoveAny:IsEnabled("MALOCK", false) then
		MoveAny:ShowMALock()
	else
		MoveAny:HideMALock()
	end
end

function MoveAny:UpdateMALock(event)
	if MALock == nil then return end
	if MoveAny:IsEnabled("MALOCK", false) and MoveAny:IsInCombat() then
		inCombat = true
		MoveAny:HideMALock(true)
	elseif inCombat and not MoveAny:IsInCombat() then
		inCombat = false
		MoveAny:ShowMALock()
	end
end

local maLockCheck = CreateFrame("Frame")
MoveAny:RegisterEvent(maLockCheck, "PLAYER_REGEN_ENABLED")
MoveAny:RegisterEvent(maLockCheck, "PLAYER_REGEN_DISABLED")
MoveAny:RegisterEvent(maLockCheck, "PLAYER_ENTERING_WORLD")
MoveAny:OnEvent(
	maLockCheck,
	function(sel, event)
		MoveAny:UpdateMALock(event)
		if event == "PLAYER_ENTERING_WORLD" then
			MoveAny:After(1, function() MoveAny:UpdateMALock(event) end, "maLockCheck PEW 1")
			MoveAny:After(3, function() MoveAny:UpdateMALock(event) end, "maLockCheck PEW 3")
		end
	end, "maLockCheck"
)
function MoveAny:InitSlash()
	MoveAny:AddSlash("move", MoveAny.ToggleMALock)
	MoveAny:AddSlash("moveany", MoveAny.ToggleMALock)
	if string.lower(MoveAny:Trans("LID_SLASHMOVE")) ~= "move" then MoveAny:AddSlash(MoveAny:Trans("LID_SLASHMOVE"), MoveAny.ToggleMALock) end
	if string.lower(MoveAny:Trans("LID_SLASHMOVEANY")) ~= "moveany" then MoveAny:AddSlash(MoveAny:Trans("LID_SLASHMOVEANY"), MoveAny.ToggleMALock) end
	MoveAny:AddSlashAlias("rl", "reload")
	MoveAny:AddSlashAlias("rel", "reload")
	MoveAny:AddSlashAlias(MoveAny:Trans("LID_SLASHRELOAD"), "reload")
end

if false then
	C_Timer.After(1, function()
		MoveAny:SetDebug(true)
		if false then
			MoveAny:DrawDebug("MoveAny Test DrawDebug 1", function()
				local text = ""
				for i, v in pairs(MoveAny:GetCountAfter()) do
					if v > 200 then text = text .. v .. "x: " .. i .. "\n" end
				end
				return text
			end, 14, 1440, 1440, "CENTER", UIParent, "CENTER", 400, 0)
		end

		if false then
			MoveAny:DrawDebug("MoveAny Test DrawDebug 2", function()
				local text = ""
				for i, v in pairs(MoveAny:GetCountAfterEvents()) do
					if v > 1 then text = text .. v .. "x: " .. i .. "\n" end
				end
				return text
			end, 14, 1440, 1440, "CENTER", UIParent, "CENTER", 900, 0)
		end
	end)
end
