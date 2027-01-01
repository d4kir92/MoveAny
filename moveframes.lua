local _, MoveAny = ...
local hooksecurefunc = MoveAny.hooksecurefunc
local MAFRAMES = {"SocialUIFrame", "LFGParentFrame", "HouseEditorFrame.StoragePanel", "TutorialDoubleKey_Frame", "HousingInviteResidentFrame", "ClickBindingFrame", "TransmogFrame", "PVPParentFrame", "HouseListFrame", "WatchFrameAutoQuestPopUp1", "GuildControlUI", "HousingModelPreviewFrame", "HousingHouseSettingsFrame", "HousingCornerstoneHouseInfoFrame", "HousingDashboardFrame", "HousingCornerstonePurchaseFrame", "HousingCornerstoneVisitorFrame", "HouseFinderFrame", "HousingBulletinBoardFrame", "CooldownViewerSettings", "RemixArtifactFrame", "StableFrame", "DragonflightUIProfessionFrame", "LFGListInviteDialog", "LFDRoleCheckPopup", "TaxiFrame", "BattlefieldFrame", "ChatConfigFrame", "CurrencyTransferMenu", "HeroTalentsSelectionDialog", "CurrencyTransferLog", "DelvesCompanionConfigurationFrame", "DelvesDifficultyPickerFrame", "ItemRefTooltip", "ReforgingFrameInvisibleButton", "ReforgingFrame", "WeakAurasOptions", "ProfessionsBookFrame", "PlayerSpellsFrame", "GroupLootHistoryFrame", "ModelPreviewFrame", "ScrappingMachineFrame", "TabardFrame", "ArchaeologyFrame", "QuestLogDetailFrame", "InspectRecipeFrame", "SettingsPanel", "SplashFrame", "InterfaceOptionsFrame", "QuickKeybindFrame", "VideoOptionsFrame", "KeyBindingFrame", "MacroFrame", "AddonList", "ContainerFrameCombinedBags", "LFGParentFrame", "CharacterFrame", "InspectFrame", "SpellBookFrame", "PlayerTalentFrame", "ClassTalentFrame", "FriendsFrame", "HelpFrame", "TradeFrame", "TradeSkillFrame", "CraftFrame", "QuestLogFrame", "ChallengesKeystoneFrame", "CovenantMissionFrame", "OrderHallMissionFrame", "PVPMatchScoreboard", "GossipFrame", "MerchantFrame", "PetStableFrame", "QuestFrame", "ClassTrainerFrame", "AchievementFrame", "PVEFrame", "EncounterJournal", "WeeklyRewardsFrame", "BankFrame", "WardrobeFrame", "DressUpFrame", "OpenMailFrame", "AuctionHouseFrame", "AuctionFrame", "ProfessionsCustomerOrdersFrame", "AnimaDiversionFrame", "CovenantSanctumFrame", "SoulbindViewer", "GarrisonLandingPage", "PlayerChoiceFrame", "GenericPlayerChoiseTobbleButton", "WorldStateScoreFrame", "ItemTextFrame", "ExpansionLandingPage", "MajorFactionRenownFrame", "GenericTraitFrame", "FlightMapFrame", "ItemUpgradeFrame", "ProfessionsFrame", "CommunitiesFrame", "CollectionsJournal", "CovenantRenownFrame", "ChallengesKeystoneFrame", "ScriptErrorsFrame", "CalendarFrame", "TimeManagerFrame", "GuildBankFrame", "ItemSocketingFrame", "BlackMarketFrame", "QuestLogPopupDetailFrame", "ItemInteractionFrame", "GarrisonCapacitiveDisplayFrame", "ChannelFrame", "LegacySystemFrame",}
local MAFRAMESIGNORECLAMP = {}
MAFRAMESIGNORECLAMP["TEST"] = true
tinsert(MAFRAMES, "WorldMapFrame")
if MoveAny:GetWoWBuild() ~= "TBC" and MoveAny:GetWoWBuild() ~= "MISTS" then tinsert(MAFRAMES, "PVPFrame") end
tinsert(MAFRAMES, "GameMenuFrame")
tinsert(MAFRAMES, "PVPReadyDialog")
tinsert(MAFRAMES, "ReadyCheckFrame")
tinsert(MAFRAMES, "RolePollPopup")
tinsert(MAFRAMES, "StaticPopup1")
tinsert(MAFRAMES, "StaticPopup2")
tinsert(MAFRAMES, "InstanceAbandonPopup")
tinsert(MAFRAMES, "ShardTransferImminentFrame")
tinsert(MAFRAMES, "PetitionFrame")
tinsert(MAFRAMES, "GuildRegistrarFrame")
tinsert(MAFRAMES, "StopwatchFrame")
local MAFRAMESONLYRETAIL = {}
for i, v in pairs({"SocialUIFrame", "HouseEditorFrame.StoragePanel", "TutorialDoubleKey_Frame", "HousingInviteResidentFrame", "ClickBindingFrame", "TransmogFrame", "HouseListFrame", "HousingModelPreviewFrame", "HousingHouseSettingsFrame", "HousingCornerstoneHouseInfoFrame", "HousingDashboardFrame", "HousingCornerstonePurchaseFrame", "HousingCornerstoneVisitorFrame", "HouseFinderFrame", "HousingBulletinBoardFrame", "CooldownViewerSettings", "RemixArtifactFrame", "StableFrame", "LFGListInviteDialog", "CurrencyTransferMenu", "HeroTalentsSelectionDialog", "CurrencyTransferLog", "DelvesCompanionConfigurationFrame", "DelvesDifficultyPickerFrame", "ProfessionsBookFrame", "PlayerSpellsFrame", "GroupLootHistoryFrame", "ScrappingMachineFrame", "InspectRecipeFrame", "SettingsPanel", "QuickKeybindFrame", "ContainerFrameCombinedBags", "ClassTalentFrame", "ChallengesKeystoneFrame", "CovenantMissionFrame", "OrderHallMissionFrame", "PVPMatchScoreboard", "WeeklyRewardsFrame", "WardrobeFrame", "AuctionHouseFrame", "ProfessionsCustomerOrdersFrame", "AnimaDiversionFrame", "CovenantSanctumFrame", "SoulbindViewer", "GarrisonLandingPage", "PlayerChoiceFrame", "GenericPlayerChoiseTobbleButton", "ExpansionLandingPage", "MajorFactionRenownFrame", "GenericTraitFrame", "FlightMapFrame", "ItemUpgradeFrame", "ProfessionsFrame", "CommunitiesFrame", "CovenantRenownFrame", "ItemInteractionFrame", "GarrisonCapacitiveDisplayFrame",}) do
	MAFRAMESONLYRETAIL[v] = true
end

local MAFRAMESNOTRETAIL = {}
for i, v in pairs({"LFGParentFrame", "WatchFrameAutoQuestPopUp1", "GuildControlUI", "TaxiFrame", "BattlefieldFrame", "ReforgingFrameInvisibleButton", "ReforgingFrame", "ArchaeologyFrame", "InterfaceOptionsFrame", "VideoOptionsFrame", "KeyBindingFrame", "LFGParentFrame", "SpellBookFrame", "PlayerTalentFrame", "CraftFrame", "QuestLogFrame", "ClassTrainerFrame", "AuctionFrame", "WorldStateScoreFrame", "TimeManagerFrame",}) do
	MAFRAMESNOTRETAIL[v] = true
end

local function MAIsFrameForBuild(name)
	local build = MoveAny:GetWoWBuild()
	if MAFRAMESONLYRETAIL[name] and build ~= "RETAIL" then return false end
	if MAFRAMESNOTRETAIL[name] and build == "RETAIL" then return false end
	return true
end

local MAFS = {}
local MAFSWrongBuild = {}
for i, v in pairs(MAFRAMES) do
	if MAIsFrameForBuild(v) then
		MAFS[v] = v
	else
		MAFSWrongBuild[v] = v
	end
end

if MoveAny.IsWotLK335 then
	for _, v in ipairs({"PVPFrame", "BattlefieldFrame"}) do
		MAFS[v] = nil
		MAFSWrongBuild[v] = nil
	end
end

local function MAFSCheckWrongBuild()
	local added = false
	for name in pairs(MAFSWrongBuild) do
		if MoveAny:GetFrameByName(name) ~= nil then
			MAFSWrongBuild[name] = nil
			MAFS[name] = name
			added = true
		end
	end
	return added
end

local function MACanChangeProtectedState(frame)
	if not C_Widget.IsWidget(frame) then return false end
	if frame.IsForbidden and frame:IsForbidden() then return false end
	if frame.CanChangeProtectedState and not frame:CanChangeProtectedState() then return false end
	if InCombatLockdown() and frame.IsProtected and frame:IsProtected() then return false end
	return true
end

local function MASetEnableMouse(frame, enable, deferKey, syncShownAfterCombat)
	if not C_Widget.IsWidget(frame) or not frame.EnableMouse then return end
	local want = enable == true
	if frame.IsMouseEnabled and frame:IsMouseEnabled() == want then return end
	if MACanChangeProtectedState(frame) then
		frame:EnableMouse(want)
	elseif deferKey then
		MoveAny:SafeExec(frame, function()
			if not MACanChangeProtectedState(frame) then return end
			local desired = want
			if syncShownAfterCombat and frame.IsShown then desired = frame:IsShown() == true end
			if frame.IsMouseEnabled and frame:IsMouseEnabled() == desired then return end
			frame:EnableMouse(desired)
		end, deferKey)
	end
end

local function MASetScale(frame, scale, deferKey)
	if not C_Widget.IsWidget(frame) or not frame.SetScale or type(scale) ~= "number" or scale <= 0 then return false end
	if MACanChangeProtectedState(frame) then
		(frame.SetScaleBase or frame.SetScale)(frame, scale)
		return true
	elseif deferKey then
		MoveAny:SafeExec(frame, function()
			if MACanChangeProtectedState(frame) then (frame.SetScaleBase or frame.SetScale)(frame, scale) end
		end, deferKey)
	end

	return false
end

local function MAIsGamepadUI()
	return InputUtil ~= nil and InputUtil.IsGamepadUIEnabled ~= nil and InputUtil.IsGamepadUIEnabled() == true
end

local function MAHookScript(frame, script, func)
	if frame.GetScript and frame:GetScript(script) == nil and MAIsGamepadUI() then return false end
	frame:HookScript(script, func)
	return true
end

if C_Widget.IsWidget(ScriptErrorsFrame) and ScriptErrorsFrame.DragArea then
	local setParent = false
	hooksecurefunc(ScriptErrorsFrame.DragArea, "SetParent", function(sel)
		if setParent then return end
		setParent = true
		MoveAny:TrySetParent(sel, MoveAny:GetHidden())
		setParent = false
	end)

	MoveAny:TrySetParent(ScriptErrorsFrame.DragArea, MoveAny:GetHidden())
end

local maWorldMapOwned = false
local maWorldMapExternalDrag = false
local function MAHasDragScript(frame, blizzStart, blizzStop)
	if not C_Widget.IsWidget(frame) or not frame.GetScript then return false end
	local onDragStart = frame:GetScript("OnDragStart")
	if onDragStart ~= nil and onDragStart ~= blizzStart then return true end
	local onDragStop = frame:GetScript("OnDragStop")
	if onDragStop ~= nil and onDragStop ~= blizzStop then return true end
	return false
end

function MoveAny:HasExternalWorldMapDrag()
	if maWorldMapExternalDrag then return true end
	if MoveAny:IsAddOnLoaded("MapUtils") then
		maWorldMapExternalDrag = true
		return true
	end

	if maWorldMapOwned then return false end
	if not C_Widget.IsWidget(WorldMapFrame) then return false end
	local external = false
	if MoveAny:GetWoWBuild() == "RETAIL" and WorldMapFrame:IsMovable() then external = true end
	if not external and MAHasDragScript(WorldMapFrame, nil, nil) then external = true end
	if not external and MAHasDragScript(WorldMapTitleButton, WorldMapTitleButton_OnDragStart, WorldMapTitleButton_OnDragStop) then external = true end
	if external then maWorldMapExternalDrag = true end
	return maWorldMapExternalDrag
end

local currentWindowName = nil
local prevMouseX = nil
local prevMouseY = nil
local updatingFrame = false
local scaleWindowDriver = nil
local function StopScaleWindowDriver()
	if scaleWindowDriver then scaleWindowDriver:Hide() end
end

local function StepCurrentWindowScale()
	if currentWindowName == nil then
		StopScaleWindowDriver()
		return
	end

	local currentWindow = MoveAny:GetFrameByName(currentWindowName)
	if currentWindow == nil then
		currentWindowName = nil
		prevMouseX = nil
		prevMouseY = nil
		StopScaleWindowDriver()
		return
	end

	if updatingFrame then return end
	updatingFrame = true
	if not currentWindow:IsShown() or not MACanChangeProtectedState(currentWindow) then
		if not currentWindow:IsShown() then currentWindow:SetAlpha(1) end
		currentWindowName = nil
		prevMouseX = nil
		prevMouseY = nil
		GameTooltip:Hide()
		StopScaleWindowDriver()
		updatingFrame = false
		return
	end

	if currentWindowName ~= nil and MoveAny:IsEnabled("SCALEFRAMES", true) then
		local curMouseX, curMouseY = GetCursorPosition()
		if curMouseX and curMouseY and prevMouseX and prevMouseY then
			local deltaX = curMouseX - prevMouseX
			local deltaY = curMouseY - prevMouseY
			local delta
			if math.abs(deltaX) > math.abs(deltaY) then
				delta = deltaX
			else
				delta = deltaY
			end

			local sensitivity = 0.0024
			local scaleChange = delta * sensitivity
			local newScale = currentWindow:GetScale() + scaleChange
			newScale = MoveAny:MClamp(newScale, 0.5, 2.5)
			newScale = tonumber(string.format("%.3f", newScale)) or 1
			if currentWindow.isMaximized and newScale > 1 then newScale = 1 end
			if MASetScale(currentWindow, newScale) then MoveAny:SetFrameScale(currentWindowName, newScale) end
		end

		prevMouseX, prevMouseY = curMouseX, curMouseY
		GameTooltip:SetOwner(currentWindow, "ANCHOR_CURSOR")
		GameTooltip:SetText(MoveAny:MathR(currentWindow:GetScale() * 100) .. "%")
	end

	updatingFrame = false
end

function MoveAny:UpdateCurrentWindow()
	StepCurrentWindowScale()
	if currentWindowName ~= nil then
		if scaleWindowDriver == nil then
			scaleWindowDriver = CreateFrame("Frame")
			scaleWindowDriver:SetScript("OnUpdate", StepCurrentWindowScale)
		end

		scaleWindowDriver:Show()
	end
end

function MoveAny:FrameDragInfo(frame, c)
	if c > 0 then
		if IsMouseButtonDown("RightButton") or IsMouseButtonDown("LeftButton") or IsMouseButtonDown("MiddleButton") then MoveAny:After(0.01, function() MoveAny:FrameDragInfo(frame, c - 1) end, "FrameDragInfo") end
	else
		local text = nil
		if IsMouseButtonDown("RightButton") then
			if MoveAny:IsEnabled("LOCKWINDOWS", false) then
				text = MoveAny:Trans("LID_LOCKEDWINDOWS") .. "."
			else
				if MoveAny:IsEnabled("SCALEFRAMES", true) then
					if MoveAny:IsEnabled("FRAMESKEYSCALE", false) then text = format(MoveAny:Trans("LID_FRAMESKEYSCALE"), MoveAny:Trans("LID_" .. MoveAny:MAGV("KEYBINDWINDOWKEY", "SHIFT"))) .. "." end
				else
					text = MoveAny:Trans("LID_FRAMESCALEDISABLED")
				end
			end
		elseif IsMouseButtonDown("LeftButton") then
			if MoveAny:IsEnabled("LOCKWINDOWS", false) then
				text = MoveAny:Trans("LID_LOCKEDWINDOWS") .. "."
			else
				if MoveAny:IsEnabled("FRAMESKEYDRAG", false) then text = format(MoveAny:Trans("LID_FRAMESKEYDRAG"), MoveAny:Trans("LID_" .. MoveAny:MAGV("KEYBINDWINDOWKEY", "SHIFT"))) .. "." end
			end
		elseif IsMouseButtonDown("MiddleButton") then
			if MoveAny:IsEnabled("LOCKWINDOWS", false) then
				text = MoveAny:Trans("LID_LOCKEDWINDOWS") .. "."
			else
				if MoveAny:IsEnabled("FRAMESKEYRESET", false) then text = format(MoveAny:Trans("LID_FRAMESKEYRESET"), MoveAny:Trans("LID_" .. MoveAny:MAGV("KEYBINDWINDOWKEY", "SHIFT"))) .. "." end
			end
		end

		if text then
			GameTooltip:SetOwner(frame, "ANCHOR_TOPRIGHT")
			GameTooltip:SetText(text)
		end
	end
end

local EnableMouseFrames = {"SocialUIFrame", "RemixArtifactFrame", "RemixArtifactFrame.BorderContainer", "PlayerChoiceFrame", "GenericPlayerChoiseTobbleButton", "ReadyCheckFrame", "RolePollPopup"}
local HookedEnableMouseFrames = {}
local run = false
local id = 0
local waitingFrames = {}
local waitingFramesDone = {}
local MAFSGiveUp = {}
local mafsPending = 1
local giveUpScheduled = false
local function MAFSRecountPending()
	local count = 0
	for name in pairs(MAFS) do
		if not MAFSGiveUp[name] and not waitingFrames[name] then count = count + 1 end
	end

	mafsPending = count
end

local function MAFSGiveUpUnresolved()
	MAFSCheckWrongBuild()
	for name in pairs(MAFS) do
		if MoveAny:GetFrameByName(name) == nil then MAFSGiveUp[name] = true end
	end

	MAFSRecountPending()
end

local function MAFSRestoreGiveUp()
	if next(MAFSGiveUp) == nil then return end
	for name in pairs(MAFSGiveUp) do
		MAFSGiveUp[name] = nil
	end

	MAFSRecountPending()
end

local maframesetpoint = {}
local masetscale_frame = {}
local ma_ismoving = {}
local ma_externalmove = {}
local once = true
function MoveAny:MAFrameStopMoving(frameObj, name)
	local name2 = MoveAny:GetName(frameObj)
	if name2 then
		local fM = _G[name2 .. "Move"]
		if fM == nil then return end
		if fM and ma_ismoving[fM] then
			ma_ismoving[fM] = false
			fM:SetScript("OnUpdate", nil)
			fM:StopMovingOrSizing()
			fM:SetUserPlaced(false)
		end

		local scale = frameObj:GetScale()
		if MoveAny:CanAccessValues(scale) and type(scale) == "number" and scale > 0 then fM:SetScale(scale) end
	elseif name then
		local fM = _G[name .. "Move"]
		if fM == nil then
			MoveAny:INFO("#2 FAILED TO STOP MOVING", name)
			return
		end

		if fM and ma_ismoving[fM] then
			ma_ismoving[fM] = false
			fM:SetScript("OnUpdate", nil)
			fM:StopMovingOrSizing()
			fM:SetUserPlaced(false)
		end

		local scale = frameObj:GetScale()
		if MoveAny:CanAccessValues(scale) and type(scale) == "number" and scale > 0 then fM:SetScale(scale) end
	end

	currentWindowName = nil
	prevMouseX = nil
	prevMouseY = nil
	StopScaleWindowDriver()
end

function MoveAny:IsResetButtonDown(btn)
	return btn == "MiddleButton"
end

function MoveAny:IsOffScreenPoint(...)
	local limit = 10000
	if UIParent and UIParent.GetWidth then
		local w, h = UIParent:GetWidth() or 0, UIParent:GetHeight() or 0
		if MoveAny:CanAccessValues(w, h) then
			local screen = math.max(w, h) * 1.25
			if screen > 0 and screen < limit then limit = screen end
		end
	end

	for i = 1, select("#", ...) do
		local v = select(i, ...)
		if MoveAny:CanAccessValues(v) and type(v) == "number" and (v >= limit or v <= -limit) then return true end
	end

	return false
end

local function CheckOffScreenPoint(frameObj)
	return MoveAny:IsOffScreenPoint(select(2, frameObj:GetPoint(1)))
end

function MoveAny:IsFrameParkedOffScreen(frameObj)
	local ok, res = pcall(CheckOffScreenPoint, frameObj)

	return ok and res == true
end

function MoveAny:CheckSave(frameObj, name)
	if not MoveAny:IsEnabled("SAVEFRAMEPOSITION", true) then
		MoveAny:SaveFramePointToDB(name, nil, nil, nil, nil, nil)
		if MACanChangeProtectedState(frameObj) then
			frameObj:SetMovable(true)
			if frameObj.SetUserPlaced then frameObj:SetUserPlaced(false) end
		end
	end

	if not InCombatLockdown() and not MoveAny:IsEnabled("SAVEFRAMESCALE", true) then
		MoveAny:SetFrameScale(name, nil)
		local scale = frameObj:GetScale()
		if scale and scale > 0 then frameObj:SetScale(scale) end
	end
end

function MoveAny:UpdateMoveFrames(from, force, ts)
	if run then
		id = id + 1
		return
	end

	run = true
	local runId = id
	if MoveAny:Loaded("UpdateMoveFrames") and MoveAny:IsEnabled("MOVEFRAMES", true) then
		local staticPopupAnchor = MoveAny:IsEnabled("STATICPOPUP", false)
		if staticPopupAnchor and (MAFS["StaticPopup1"] or MAFS["StaticPopup2"]) then
			MAFS["StaticPopup1"] = nil
			MAFS["StaticPopup2"] = nil
			MAFSRecountPending()
		end

		if once then
			once = false
			if WorldMapFrame then
				if not MoveAny:HasExternalWorldMapDrag() then MoveAny:SetClampedToScreen(WorldMapFrame, true, "UpdateMoveFrames 3") end
				local hookedWorldMap = false
				local hookedWorldMapTitle = false
				local hookedWorldMapMiniBorder = false
				local enableMouseWorldMap = false
				local enableMouseWorldMapTitle = false
				local enableMouseWorldMapMiniBorder = false
				WorldMapFrame:HookScript("OnShow", function()
					if MoveAny:HasExternalWorldMapDrag() then return end
					if not hookedWorldMap then
						hookedWorldMap = true
						hooksecurefunc(WorldMapFrame, "EnableMouse", function(sel)
							if enableMouseWorldMap then return end
							if not MACanChangeProtectedState(sel) then return end
							if sel.IsMouseEnabled and sel:IsMouseEnabled() then return end
							enableMouseWorldMap = true
							sel:EnableMouse(true)
							enableMouseWorldMap = false
						end)

						MASetEnableMouse(WorldMapFrame, true, "MoveFrames EnableMouse WorldMapFrame")
					end

					if WorldMapTitleButton and not hookedWorldMapTitle then
						hookedWorldMapTitle = true
						hooksecurefunc(WorldMapTitleButton, "EnableMouse", function(sel)
							if enableMouseWorldMapTitle then return end
							if not MACanChangeProtectedState(sel) then return end
							if sel.IsMouseEnabled and not sel:IsMouseEnabled() then return end
							enableMouseWorldMapTitle = true
							sel:EnableMouse(false)
							enableMouseWorldMapTitle = false
						end)

						MASetEnableMouse(WorldMapTitleButton, false, "MoveFrames EnableMouse WorldMapTitleButton")
					end

					if WorldMapFrame.MiniBorderFrame and not hookedWorldMapMiniBorder then
						hookedWorldMapMiniBorder = true
						hooksecurefunc(WorldMapFrame.MiniBorderFrame, "EnableMouse", function(sel)
							if enableMouseWorldMapMiniBorder then return end
							if not MACanChangeProtectedState(sel) then return end
							if sel.IsMouseEnabled and not sel:IsMouseEnabled() then return end
							enableMouseWorldMapMiniBorder = true
							sel:EnableMouse(false)
							enableMouseWorldMapMiniBorder = false
						end)

						MASetEnableMouse(WorldMapFrame.MiniBorderFrame, false, "MoveFrames EnableMouse WorldMapFrame.MiniBorderFrame")
					end
				end)
			end

			if GameMenuFrame then MoveAny:SetClampedToScreen(GameMenuFrame, true, "UpdateMoveFrames 4") end
			if PVPReadyDialog then MoveAny:SetClampedToScreen(PVPReadyDialog, true, "UpdateMoveFrames 5") end
			if ReadyCheckFrame then MoveAny:SetClampedToScreen(ReadyCheckFrame, true, "UpdateMoveFrames 6") end
			if RolePollPopup then MoveAny:SetClampedToScreen(RolePollPopup, true, "UpdateMoveFrames 7") end
			if StaticPopup1 and not staticPopupAnchor then MoveAny:SetClampedToScreen(StaticPopup1, true, "UpdateMoveFrames 8") end
			if StaticPopup2 and not staticPopupAnchor then MoveAny:SetClampedToScreen(StaticPopup2, true, "UpdateMoveFrames 9") end
		end

		for i, name in pairs(EnableMouseFrames) do
			local frame = MoveAny:GetFrameByName(name)
			if C_Widget.IsWidget(frame) and HookedEnableMouseFrames[name] == nil then
				EnableMouseFrames[i] = nil
				HookedEnableMouseFrames[name] = true
				if name == "RemixArtifactFrame" then
					for x, raf in pairs({"RemixArtifactFrame.BorderContainer", "RemixArtifactFrame.FxModelScene", "RemixArtifactFrame.ButtonsParent"}) do
						local borderFrame = MoveAny:GetFrameByName(raf)
						if C_Widget.IsWidget(borderFrame) then
							local enableMouse = false
							hooksecurefunc(borderFrame, "EnableMouse", function(sel)
								if enableMouse then return end
								if not MACanChangeProtectedState(sel) then return end
								if sel.IsMouseEnabled and not sel:IsMouseEnabled() then return end
								enableMouse = true
								sel:EnableMouse(false)
								enableMouse = false
							end)

							MASetEnableMouse(borderFrame, false, "MoveFrames EnableMouse " .. raf)
						end
					end

					if MACanChangeProtectedState(frame) then
						frame:SetClampRectInsets(0, 0, 0, 0)
					else
						MoveAny:SafeExec(frame, function()
							if MACanChangeProtectedState(frame) then frame:SetClampRectInsets(0, 0, 0, 0) end
						end, "MoveFrames ClampRect " .. name)
					end
				end

				hooksecurefunc(frame, "Show", function(sel) MASetEnableMouse(sel, true, "MoveFrames EnableMouse " .. name, true) end)
				hooksecurefunc(frame, "Hide", function(sel) MASetEnableMouse(sel, false, "MoveFrames EnableMouse " .. name, true) end)
				MASetEnableMouse(frame, true, "MoveFrames EnableMouse " .. name, false)
			end
		end

		local count = 0
		for i, nam in pairs(MAFS) do
			local ret = MoveAny:TryRun(function(name)
				if MAFSGiveUp[name] then return end
				local frame = MoveAny:GetFrameByName(name)
				if frame ~= nil and frame:IsVisible() and (not InCombatLockdown() or not frame:IsProtected()) then
					MAFS[name] = nil
					MAFSGiveUp[name] = nil
					if name == "WorldMapFrame" then
						if MoveAny:HasExternalWorldMapDrag() then return 1 end
						maWorldMapOwned = true
					end

					if name == "LFGParentFrame" then
						if LFGListingFrame then MASetEnableMouse(LFGListingFrame, false, "MoveFrames LFGListingFrame") end
						if LFGBrowseFrame then MASetEnableMouse(LFGBrowseFrame, false, "MoveFrames LFGBrowseFrame") end
						if LFGWhoListFrame then MASetEnableMouse(LFGWhoListFrame, false, "MoveFrames LFGWhoListFrame") end
					end

					if name == "HouseEditorFrame.StoragePanel" and HouseEditorFrame and HouseEditorFrame.StoragePanel and HouseEditorFrame.StoragePanel.InputBlocker and MACanChangeProtectedState(HouseEditorFrame.StoragePanel.InputBlocker) then HouseEditorFrame.StoragePanel.InputBlocker:Hide() end
					if (name == "TradeSkillFrame" and MoveAny:IsAddOnLoaded("DragonflightUI", "TradeSkillFrame") and DragonflightUIProfessionFrame) or (name == "BankFrame" and MoveAny:IsAddOnLoaded("Sorted", "BankFrame")) then
						frame:SetAlpha(0)
						local enableMouse = false
						hooksecurefunc(frame, "EnableMouse", function(sel, enable)
							if enableMouse then return end
							if not MACanChangeProtectedState(sel) then return end
							if sel.IsMouseEnabled and not sel:IsMouseEnabled() then return end
							enableMouse = true
							sel:EnableMouse(false)
							enableMouse = false
						end)

						MASetEnableMouse(frame, false, "MoveFrames EnableMouse " .. name)
						return
					end

					local fm = _G[name .. "Move"]
					if fm == nil then
						fm = CreateFrame("FRAME", name .. "Move", MoveAny:GetMainPanel())
						fm:SetMovable(true)
						fm:SetUserPlaced(false)
						if MAFRAMESIGNORECLAMP[name] == nil and MoveAny:IsEnabled("CLAMPWINDOWTOSCREEN", true) then MoveAny:SetClampedToScreen(fm, true, "UpdateMoveFrames 1") end
						if (MoveAny:GetWoWBuild() ~= "RETAIL" and MoveAny:GetWoWBuild() ~= "CLASSIC" and MoveAny:GetWoWBuild() ~= "TBC" and MoveAny:GetWoWBuild() ~= "MISTS") and WorldMapFrame and WorldMapFrameMove and not MoveAny:HasExternalWorldMapDrag() then
							local offsetl = 15
							local offsetr = 7
							local offsett = 18
							local offsetb = 23
							if MoveAny:IsAddOnLoaded("ElvUI") then
								offsetl = 8
								offsetr = 66
								offsett = 20
								offsetb = 23
							end

							MoveAny:SafeSetClampRectInsets(WorldMapFrame, offsetl, -offsetr, -offsett, offsetb, nil, "MoveFrames WorldMap ClampRect")
							WorldMapFrameMove:SetClampRectInsets(offsetl, -offsetr, -offsett, offsetb)
						end

						fm:RegisterForDrag("LeftButton")
						if HookedEnableMouseFrames[name] == nil then fm:EnableMouse(false) end
						MAHookScript(frame, "OnShow", function(sel)
							if maframesetpoint[sel] or ma_externalmove[sel] then return end
							if name == "LootFrame" and MoveAny:IsEnabled("MOVELOOTFRAME", false) == false then return end
							if sel:GetNumPoints() == 0 then return end
							if MoveAny:IsFrameParkedOffScreen(sel) then return end
							local dbp1, _, dbp3, dbp4, dbp5 = MoveAny:GetFramePoint(name)
							if dbp1 and dbp3 then
								local w, h = sel:GetSize()
								local multiPoint = sel:GetNumPoints() > 1
								maframesetpoint[sel] = true
								pcall(MoveAny.SetPoint, MoveAny, sel, dbp1, nil, dbp3, dbp4, dbp5)
								if multiPoint and MoveAny:CanAccessValues(w, h) and MACanChangeProtectedState(sel) then pcall(sel.SetSize, sel, w, h) end
								maframesetpoint[sel] = false
							end
						end)

						hooksecurefunc(frame, "SetScale", function(sel, scale)
							if MoveAny:IsEnabled("SCALEFRAMES", true) == false then return false end
							if not MoveAny:CanAccessValues(scale) or type(scale) ~= "number" or scale <= 0 then return end
							MoveAny:SafeExec(fm, function() if currentWindowName == nil then fm:SetScale(scale) end end, "frame SetScale MoveFrames " .. tostring(name))
						end)

						local function StepPreview()
							local fM = _G[name .. "Move"]
							if fM and ma_ismoving[fM] then
								if fM:GetLeft() then
									local mx = MoveAny:Snap(fM:GetLeft(), MoveAny:GetSnapWindowSize())
									local my = MoveAny:Snap(fM:GetTop() - fM:GetHeight(), MoveAny:GetSnapWindowSize())
									MoveAny:SaveFramePointToDB(name, "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", mx, my)
									local dbp1, _, dbp3, dbp4, dbp5 = MoveAny:GetFramePoint(name)
									if name == "LootFrame" and MoveAny:IsEnabled("MOVELOOTFRAME", false) == false then return end
									if dbp1 and dbp3 then
										MoveAny:SetPoint(frame, dbp1, nil, dbp3, dbp4, dbp5)
									else
										MoveAny:SetPoint(frame, "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", mx, my)
									end
								end
							else
								fm:SetScript("OnUpdate", nil)
							end
						end

						function fm:UpdatePreview()
							StepPreview()
							if ma_ismoving[fm] then fm:SetScript("OnUpdate", StepPreview) end
						end
					end

					if MAFRAMESIGNORECLAMP[name] == nil and MoveAny:IsEnabled("CLAMPWINDOWTOSCREEN", true) and not MoveAny:IsFrameParkedOffScreen(frame) then MoveAny:SetClampedToScreen(frame, true, "UpdateMoveFrames 2") end
					MoveAny:CheckSave(frame, name)
					local function OnMAFrameHidden()
						MoveAny:MAFrameStopMoving(frame, name)
						if MoveAny.CheckSave then MoveAny:CheckSave(frame, name) end
					end

					if not MAHookScript(frame, "OnHide", OnMAFrameHidden) then
						hooksecurefunc(frame, "Hide", OnMAFrameHidden)
						hooksecurefunc(frame, "SetShown", function(sel, shown) if not shown then OnMAFrameHidden() end end)
					end

					if MACanChangeProtectedState(frame) then frame:RegisterForDrag("LeftButton") end
					local gamepadUI = MAIsGamepadUI()
					if not frame:IsMovable() and MACanChangeProtectedState(frame) then frame:SetMovable(true) end

					if name == "StopwatchFrame" and not gamepadUI then
						frame:RegisterForDrag()
						if frame:HasScript("OnDragStart") then frame:SetScript("OnDragStart", nil) end
						if frame:HasScript("OnDragStop") then frame:SetScript("OnDragStop", nil) end
					end

					hooksecurefunc(frame, "StartMoving", function(sel)
						if ma_externalmove[sel] then return end
						if not IsMouseButtonDown("LeftButton") or not sel:IsMouseOver() then return end
						ma_externalmove[sel] = true
						MoveAny:MAFrameStopMoving(sel, name)
					end)

					local function OnFrameMouseDown(sel, btn)
						if ma_externalmove[frame] then return end
						if frame:GetPoint() then
							local fw, fh = frame:GetSize()
							if MoveAny:CanAccessValues(fw, fh) and type(fw) == "number" and type(fh) == "number" then fm:SetSize(fw, fh) end
							fm:ClearAllPoints()
							local fl, ft = frame:GetLeft(), frame:GetTop()
							if MoveAny:CanAccessValues(fl, ft, fh) and fl and ft and fh then
								local x = MoveAny:Snap(fl, MoveAny:GetSnapWindowSize())
								local y = MoveAny:Snap(ft - fh, MoveAny:GetSnapWindowSize())
								fm:SetPoint("BOTTOMLEFT", MoveAny:GetMainPanel(), "BOTTOMLEFT", x, y)
							else
								fm:SetAllPoints(frame)
							end
						end

						if MoveAny:IsEnabled("LOCKWINDOWS", false) then
							pcall(function()
								if MoveAny:IsResetButtonDown(btn) then
									MoveAny:FrameDragInfo(frame, 0)
								else
									MoveAny:FrameDragInfo(frame, 20)
								end
							end)
						elseif (MoveAny:IsEnabled("FRAMESKEYSCALE", false) and MoveAny:IsFrameKeyDown() and btn == "RightButton") or (not MoveAny:IsEnabled("FRAMESKEYSCALE", false) and btn == "RightButton") then
							pcall(function()
								if not MACanChangeProtectedState(frame) then return end
								currentWindowName = name
								MoveAny:UpdateCurrentWindow()
								GameTooltip:Hide()
							end)
						elseif (MoveAny:IsEnabled("FRAMESKEYDRAG", false) and MoveAny:IsFrameKeyDown() and btn == "LeftButton") or (not MoveAny:IsEnabled("FRAMESKEYDRAG", false) and btn == "LeftButton") then
							pcall(function()
								fm:StartMoving()
								fm:SetUserPlaced(false)
								ma_ismoving[fm] = true
								fm:UpdatePreview()
							end)
						elseif (MoveAny:IsEnabled("FRAMESKEYRESET", false) and MoveAny:IsFrameKeyDown() and MoveAny:IsResetButtonDown(btn)) or (not MoveAny:IsEnabled("FRAMESKEYRESET", false) and MoveAny:IsResetButtonDown(btn)) then
							pcall(function()
								MoveAny:SaveFramePointToDB(name, nil, nil, nil, nil, nil)
								MoveAny:SetFrameScale(name, nil)
								MASetScale(frame, 1, "MoveFrames ResetScale " .. name)
								MoveAny:MSG("[" .. name .. "] is reset, reopen the frame.")
							end)
						else
							pcall(function()
								if MoveAny:IsResetButtonDown(btn) then
									MoveAny:FrameDragInfo(frame, 0)
								else
									MoveAny:FrameDragInfo(frame, 20)
								end
							end)
						end
					end

					local function OnFrameMouseUp(sel, btn)
						MoveAny:MAFrameStopMoving(sel, name)
					end

					MoveAny:SetFrameMouseHandlers(frame, OnFrameMouseDown, OnFrameMouseUp)
					if frame.Header and not gamepadUI then
						if frame.Header:HasScript("OnMouseDown") then MAHookScript(frame.Header, "OnMouseDown", function(sel, btn) OnFrameMouseDown(frame, btn) end) end
						if frame.Header:HasScript("OnMouseUp") then MAHookScript(frame.Header, "OnMouseUp", function(sel, btn) OnFrameMouseUp(frame, btn) end) end
					end

					if frame == CharacterFrame and frame.TitleContainer and not gamepadUI then
						if frame.TitleContainer:HasScript("OnMouseDown") then MAHookScript(frame.TitleContainer, "OnMouseDown", function(sel, btn) OnFrameMouseDown(frame, btn) end) end
						if frame.TitleContainer:HasScript("OnMouseUp") then MAHookScript(frame.TitleContainer, "OnMouseUp", function(sel, btn) OnFrameMouseUp(frame, btn) end) end
					end

					if CharacterNameText and frame == CharacterFrame and PaperDollItemsFrame then
						MAHookScript(CharacterNameText, "OnMouseDown", function(sel, btn) OnFrameMouseDown(frame, btn) end)
						MAHookScript(CharacterNameText, "OnMouseUp", function(sel, btn) OnFrameMouseUp(frame, btn) end)
					end

					if name == "StopwatchFrame" and C_Widget.IsWidget(StopwatchTabFrame) then
						MAHookScript(StopwatchTabFrame, "OnMouseDown", function(sel, btn) OnFrameMouseDown(frame, btn) end)
						MAHookScript(StopwatchTabFrame, "OnMouseUp", function(sel, btn) OnFrameMouseUp(frame, btn) end)
					end

					MAHookScript(frame, "OnMouseDown", function(sel, btn) OnFrameMouseDown(sel, btn) end)
					MAHookScript(frame, "OnMouseUp", function(sel, btn) OnFrameMouseUp(sel, btn) end)
					hooksecurefunc(frame, "SetPoint", function(sel, p1, p2, p3, p4, p5)
						if maframesetpoint[sel] or ma_externalmove[sel] then return end
						if MoveAny:IsOffScreenPoint(p2, p3, p4, p5) then
							MoveAny:SetClampedToScreen(sel, false, "UpdateMoveFrames OffScreen")

							return
						end

						if MAFRAMESIGNORECLAMP[name] == nil and MoveAny:IsEnabled("CLAMPWINDOWTOSCREEN", true) and not sel:IsClampedToScreen() then MoveAny:SetClampedToScreen(sel, true, "UpdateMoveFrames OnScreen") end
						if name == "LootFrame" and MoveAny:IsEnabled("MOVELOOTFRAME", false) == false then return end
						local dbp1, _, dbp3, dbp4, dbp5 = MoveAny:GetFramePoint(name)
						if dbp1 and dbp3 then
							local w, h = sel:GetSize()
							local multiPoint = sel:GetNumPoints() > 1
							maframesetpoint[sel] = true
							pcall(MoveAny.SetPoint, MoveAny, sel, dbp1, nil, dbp3, dbp4, dbp5)
							if multiPoint and MoveAny:CanAccessValues(w, h) and MACanChangeProtectedState(sel) then pcall(sel.SetSize, sel, w, h) end
							maframesetpoint[sel] = false
						end
					end)

					hooksecurefunc(frame, "SetScale", function(sel, scale)
						if masetscale_frame[sel] then return end
						if not MoveAny:CanAccessValues(scale) then return end
						masetscale_frame[sel] = true
						MoveAny:SafeExec(sel, function()
							if (name ~= "LootFrame" or MoveAny:IsEnabled("SCALELOOTFRAME", false) ~= false) and (MoveAny:GetFrameScale(name) or (scale and type(scale) == "number")) then
								local sca = MoveAny:GetFrameScale(name) or scale
								if sel.isMaximized and MoveAny:CanAccessValues(sca) and sca and sca > 1 then sca = 1 end
								if MoveAny:IsEnabled("SCALEFRAMES", true) and MoveAny:CanAccessValues(sca, scale) and type(sca) == "number" and sca > 0 and (currentWindowName == nil) and type(scale) == "number" and scale > 0.001 and math.abs(sca - scale) > 0.0001 and MACanChangeProtectedState(sel) then pcall(sel.SetScaleBase or sel.SetScale, sel, sca) end
							end

							masetscale_frame[sel] = false
						end, "UpdateMoveFrames SetScale " .. tostring(name))
					end)

					if MoveAny:IsEnabled("SCALEFRAMES", true) then
						local savedScale = MoveAny:GetFrameScale(name)
						if MoveAny:CanAccessValues(savedScale) and type(savedScale) == "number" and savedScale > 0 then
							local fh = frame:GetHeight()
							if MoveAny:CanAccessValues(fh) and type(fh) == "number" and fh * savedScale > GetScreenHeight() then
								MASetScale(frame, savedScale, "MoveFrames InitScale " .. name)
								MoveAny:After(4, function()
									local curSaved = MoveAny:GetFrameScale(name)
									local curH = frame:GetHeight()
									if MoveAny:CanAccessValues(curSaved, curH) and type(curSaved) == "number" and curSaved > 0 and type(curH) == "number" and curH > 0 and curH * curSaved > GetScreenHeight() then
										if GetScreenHeight() / curH > 0 then MoveAny:SetFrameScale(name, GetScreenHeight() / curH) end
										MASetScale(frame, MoveAny:GetFrameScale(name), "MoveFrames ClampScale " .. name)
									end
								end, "SCALEFRAMES")
							else
								MASetScale(frame, savedScale, "MoveFrames InitScale " .. name)
							end
						else
							local scale = frame:GetScale()
							if MoveAny:CanAccessValues(scale) and type(scale) == "number" and scale > 0 then MASetScale(frame, scale, "MoveFrames InitScale " .. name) end
						end
					end

					if C_Widget.IsWidget(frame) and frame.GetPoint and frame:GetPoint() then
						local p1, p2, p3, p4, p5 = frame:GetPoint()
						if name ~= "LootFrame" or MoveAny:IsEnabled("MOVELOOTFRAME", false) then
							local w, h = frame:GetSize()
							local multiPoint = MoveAny.IsWotLK335 and frame:GetNumPoints() > 1
							MoveAny:SetPoint(frame, p1, p2, p3, p4, p5)
							if multiPoint and w and h and w > 0 and h > 0 and MACanChangeProtectedState(frame) then frame:SetSize(w, h) end
						end
					end
				elseif frame ~= nil and C_Widget.IsWidget(frame) and waitingFrames[name] == nil and frame.Show then
					waitingFrames[name] = true
					hooksecurefunc(frame, "Show", function()
						if waitingFramesDone[name] == nil then
							waitingFramesDone[name] = true
							MoveAny:UpdateMoveFrames("WAITING: " .. name .. " From: " .. from, true, nil)
						end
					end)
				end
				return 1
			end, nam)

			if ret ~= nil then count = count + ret end
		end
	else
		for i, name in pairs(MAFS) do
			local frame = nil
			if not MAFSGiveUp[name] then frame = MoveAny:GetFrameByName(name) end
			if frame ~= nil and C_Widget.IsWidget(frame) and waitingFrames[name] == nil and frame.Show then
				waitingFrames[name] = true
				hooksecurefunc(frame, "Show", function()
					if waitingFramesDone[name] == nil then
						waitingFramesDone[name] = true
						MoveAny:UpdateMoveFrames("WAITING: " .. name .. " From: " .. from, true, nil)
					end
				end)
			end
		end
	end

	MAFSRecountPending()
	if ts ~= nil then
		MoveAny:After(ts, function()
			run = false
			if runId ~= id then MoveAny:UpdateMoveFrames("RETRY: " .. from, force) end
		end, "UpdateMoveFrames 1")
	else
		run = false
	end
end

function MoveAny:MoveParent(receive, from)
	if receive then
		if MACanChangeProtectedState(receive) then
			receive:SetMovable(true)
			receive:EnableMouse(true)
		else
			MoveAny:SafeExec(receive, function()
				if MACanChangeProtectedState(receive) then
					receive:SetMovable(true)
					receive:EnableMouse(true)
				end
			end, "MoveFrames MoveParent " .. tostring(receive))
		end
	end

	if from then MASetEnableMouse(from, false, "MoveFrames MoveParentFrom " .. tostring(from)) end
end

local allowedFrameTypes = {}
allowedFrameTypes["frame"] = true
allowedFrameTypes["Frame"] = true
allowedFrameTypes["FRAME"] = true
function MoveAny:MoveFrames()
	local updatePending = false
	local updateThrottle = 0.1
	local nextUpdateAt = 0
	hooksecurefunc("CreateFrame", function(frameType, frameName, parent, template)
		if allowedFrameTypes[frameType] then
			if mafsPending == 0 then return end
			if run then
				id = id + 1
				return
			end

			if updatePending then return end
			updatePending = true
			local delay = nextUpdateAt - GetTime()
			if delay < 0 then delay = 0 end
			MoveAny:After(delay, function()
				updatePending = false
				nextUpdateAt = GetTime() + updateThrottle
				MoveAny:UpdateMoveFrames("CreateFrame", false)
			end, "CreateFrame UpdateMoveFrames")
		end
	end)

	if MoveAny:IsEnabled("MOVESMALLBAGS", false) then
		for i = 1, 20 do
			if _G["ContainerFrame" .. i] and not MAFS["ContainerFrame" .. i] then MAFS["ContainerFrame" .. i] = "ContainerFrame" .. i end
		end
	end

	if MoveAny:IsEnabled("MOVELOOTFRAME", false) or MoveAny:IsEnabled("SCALELOOTFRAME", false) then MAFS["LootFrame"] = "LootFrame" end
	if MoveAny:IsAddOnLoaded("GW2_UI") == false then
		MAFS["MailFrame"] = "MailFrame"
		MoveAny:MoveParent(MailFrame, SendMailFrame)
	end

	MAFSCheckWrongBuild()
	MoveAny:UpdateMoveFrames("Start", true, 1.4)
	local f = CreateFrame("Frame")
	MoveAny:RegisterEvent(f, "ADDON_LOADED")
	MoveAny:RegisterEvent(f, "PLAYER_ENTERING_WORLD")
	MoveAny:OnEvent(f, function(sel, event, ...)
		if event == "PLAYER_ENTERING_WORLD" then
			if giveUpScheduled then return end
			giveUpScheduled = true
			MoveAny:After(60, function()
				MAFSGiveUpUnresolved()
				MoveAny:UpdateMoveFrames("GIVEUP", true)
			end, "MAFS GiveUp")
			return
		end

		MAFSCheckWrongBuild()
		MAFSRestoreGiveUp()
		MoveAny:UpdateMoveFrames("ADDON_LOADED", true)
		if giveUpScheduled then MoveAny:After(5, function() MAFSGiveUpUnresolved() end, "MAFS GiveUp 2") end
	end, "ADDON_LOADED 123")

	if BattlefieldFrame then MASetEnableMouse(BattlefieldFrame, false, "MoveFrames BattlefieldFrame") end
	if MoveAny.IsWotLK335 and PVPFrame and PVPParentFrame then MASetEnableMouse(PVPFrame, false, "MoveFrames PVPFrame") end
end
