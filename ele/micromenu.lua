local _, MoveAny = ...
local hooksecurefunc = MoveAny.hooksecurefunc
local ma_set_s = setmetatable({}, {__mode = "k"})
local ma_SetScaleAdjustment = setmetatable({}, {__mode = "k"})
local microMenuHooks = {}
function MoveAny:UpdateMicroButtonScale(button)
	if button == nil or ma_set_s[button] then return end
	MoveAny:SafeExec(button, function()
		if ma_set_s[button] or not MAMenuBar then return end
		local scale = MAMenuBar:GetScale()
		if not MoveAny:CanAccessValues(scale) or type(scale) ~= "number" or scale <= 0 then return end
		ma_set_s[button] = true
		pcall(button.SetScale, button, scale)
		ma_set_s[button] = false
	end, "UpdateMicroButtonScale:" .. tostring(button:GetName()))
end
function MoveAny:GetMicroButtonSize()
	if MoveAny:GetWoWBuild() == "RETAIL" then return 24, 32 end
	return 24, 33
end

function MoveAny:GetMicroButtonYOffset()
	if MoveAny:GetWoWBuild() == "RETAIL" then return -3 end
	if MoveAny:GetWoWBuild() == "MISTS" then return -3 end
	if MoveAny:GetWoWBuild() == "TBC" then return -3 end
	if MoveAny:GetWoWBuild() == "CLASSIC" then return -3 end
	return -4
end

local petBattleChatHooked = setmetatable({}, {__mode = "k"})
local petBattleChatGuard = setmetatable({}, {__mode = "k"})
function MoveAny:PetBattleChat(frame)
	if not MoveAny:IsPetBattleAvailable() then return end
	if frame == nil then return end
	if not petBattleChatHooked[frame] then
		petBattleChatHooked[frame] = true
		hooksecurefunc(frame, "Hide", function(sel)
			if petBattleChatGuard[sel] then return end
			if MoveAny.IsInPetBattle and MoveAny:IsInPetBattle() then
				petBattleChatGuard[sel] = true
				sel:Show()
				petBattleChatGuard[sel] = false
			end
		end)
	end
end

local microCount = 0
local microBarQueued = false
local microBarDirty = false
local updateBar = false
function MoveAny:DoUpdateMicroBar(from)
	if MoveAny:DEBUG() then
		MoveAny:DEB(">>> EXE <<<", from)
		microCount = microCount + 1
		MoveAny:DEB("UpdateMicroBar", microCount)
	end

	microBarDirty = false
	if updateBar then return end
	updateBar = true
	xpcall(MoveAny.DoUpdateMicroBarNow, geterrorhandler(), MoveAny)
	updateBar = false
end

function MoveAny:DoUpdateMicroBarNow()
	if MoveAny:GetWoWBuild() ~= "RETAIL" and MoveAny:GetWoWBuild() ~= "CLASSIC" and MoveAny:GetWoWBuild() ~= "TBC" and MoveAny:GetWoWBuild() ~= "MISTS" then MoveAny:PetBattleChat(ChatFrame1) end
	if MoveAny.IsPetBattleAvailable and (MoveAny:IsPetBattleAvailable() and MoveAny.IsInPetBattle and MoveAny:IsInPetBattle() or PetBattleFrame and PetBattleFrame:IsShown()) then ChatFrame1:SetShown(true) end
	MoveAny:SetPoint(MAMenuBar, MAMenuBar:GetPoint())
	if MoveAny.UpdateActionBar then MoveAny:UpdateActionBar(MAMenuBar, "DoUpdateMicroBar") end
end

function MoveAny:UpdateMicroBar(from)
	if updateBar then return end
	microBarDirty = true
	if microBarQueued then return end
	microBarQueued = true
	if from ~= "mb" then MoveAny:DoUpdateMicroBar(from) end
	MoveAny:After(0, function()
		microBarQueued = false
		if microBarDirty then MoveAny:DoUpdateMicroBar("QUEUED") end
	end, "UpdateMicroBar")
end

local mmcMoved = false
local mmcScaled = false
local mmcAlpha = false
local mmcAlphaHooked = false
local hideMicroMenuBeforeInit = false
local mbMovedOrScaled = false
local function UpdateMicroMenuContainerVisibility()
	if MicroMenuContainer == nil then return end
	local alpha
	if MAMenuBar then
		local hidden = MoveAny:GetEleOption("MICROMENU", "Hide", false, "UpdateMicroMenuContainerVisibility") or MoveAny:GetParent(MAMenuBar) == MoveAny:GetHidden()
		if hidden or MAMenuBar:GetAlpha() == 0 then
			alpha = 0
		else
			alpha = 1
		end
	elseif hideMicroMenuBeforeInit then
		alpha = 0
	else
		return
	end

	local curAlpha = MicroMenuContainer:GetAlpha()
	if MoveAny:CanAccessValues(curAlpha) and curAlpha == alpha then return end
	mmcAlpha = true
	MicroMenuContainer:SetAlpha(alpha)
	mmcAlpha = false
end

local function HookMicroMenuContainerAlpha()
	if MicroMenuContainer == nil or mmcAlphaHooked then return end
	mmcAlphaHooked = true
	_G.hooksecurefunc(MicroMenuContainer, "SetAlpha", function()
		if mmcAlpha then return end
		UpdateMicroMenuContainerVisibility()
	end)
end

local function HideMicroMenuArt()
	if MicroMenu == nil then return end
	if MicroMenu.BorderArt then MicroMenu.BorderArt:Hide() end
	if MicroMenu.BackgroundArt then MicroMenu.BackgroundArt:Hide() end
end

function MoveAny:InitMicroMenu()
	if MoveAny:IsEnabled("MICROMENU", false) then
		HideMicroMenuArt()
		if MicroMenuContainer and not microMenuHooks.container then
			microMenuHooks.container = true
			_G.hooksecurefunc(MicroMenuContainer, "SetPoint", function(sel, ...)
				if mmcMoved or not MoveAny:IsEnabled("MICROMENU", false) then return end
				mmcMoved = true
				if MoveAny.UpdateMicroBar then MoveAny:UpdateMicroBar("MMC SetPoint") end
				mmcMoved = false
			end)

			_G.hooksecurefunc(MicroMenuContainer, "SetScale", function(sel, ...)
				if mmcScaled or not MoveAny:IsEnabled("MICROMENU", false) then return end
				mmcScaled = true
				if MoveAny.UpdateMicroBar then MoveAny:UpdateMicroBar("MMC SetScale") end
				mmcScaled = false
			end)

			HookMicroMenuContainerAlpha()
		end

		if MicroMenu and MicroMenu.Layout and not microMenuHooks.layout then
			microMenuHooks.layout = true
			_G.hooksecurefunc(MicroMenu, "Layout", function()
				if updateBar or MAMenuBar == nil or not MoveAny:IsEnabled("MICROMENU", false) then return end
				MoveAny:DoUpdateMicroBar("MM Layout")
			end)
		end

		local rawBtns = MoveAny:GetMicroMenuButtons()
		local MBTNS = {}
		if rawBtns then
			for _, v in ipairs(rawBtns) do
				if not (MoveAny:GetWoWBuild() == "CLASSIC" and v == "LFGMicroButton") then tinsert(MBTNS, v) end
			end
		end

		if MicroButtonAndBagsBar and MicroButtonAndBagsBar.MicroBagBar then MicroButtonAndBagsBar.MicroBagBar:Hide() end
		local sw1, sh1 = MoveAny:GetMicroButtonSize()
		local mbc = #MBTNS > 0 and #MBTNS or 11
		local opts = MoveAny:GetEleOptions("MICROMENU")
		opts["ROWS"] = opts["ROWS"] or 1
		local menuBar = _G["MAMenuBar"]
		local createdMenuBar = false
		if menuBar == nil then
			createdMenuBar = true
			menuBar = CreateFrame("Frame", "MAMenuBar", MoveAny:GetMainPanel())
			menuBar:SetSize(sw1 * mbc, sh1)
			if MicroButtonAndBagsBar then
				local p1, _, p3, p4, p5 = MicroButtonAndBagsBar:GetPoint()
				if MoveAny:CanAccessValues(p1, p3, p4, p5) and p1 and p3 then
					menuBar:SetPoint(p1, MoveAny:GetMainPanel(), p3, p4, p5)
				else
					menuBar:SetPoint("BOTTOMRIGHT", MoveAny:GetMainPanel(), "BOTTOMRIGHT", 0, 0)
				end
			elseif MoveAny:GetWoWBuild() ~= "RETAIL" then
				menuBar:SetPoint("BOTTOMRIGHT", MoveAny:GetMainPanel(), "BOTTOMRIGHT", 0, 0)
			else
				menuBar:SetPoint("CENTER", MoveAny:GetMainPanel(), "CENTER", 0, 0)
			end
		else
			menuBar:Show()
		end

		MoveAny:ResetAbBtns(menuBar)
		if createdMenuBar or not microMenuHooks.menuBar then
			microMenuHooks.menuBar = true
			_G.hooksecurefunc(menuBar, "SetParent", function(sel, parent)
				if not MoveAny:IsEnabled("MICROMENU", false) then return end
				if parent == MoveAny:GetHidden() then
					for _, mbname in ipairs(MBTNS) do
						local mb = _G[mbname]
						if mb then MoveAny:HideBtn(mb) end
					end
				else
					for _, mbname in ipairs(MBTNS) do
						local mb = _G[mbname]
						if mb then MoveAny:ShowBtn(mb) end
					end
				end

				UpdateMicroMenuContainerVisibility()
			end)

			_G.hooksecurefunc(menuBar, "SetAlpha", function(sel, alpha)
				if not MoveAny:IsEnabled("MICROMENU", false) then return end
				local hidden = MoveAny:GetParent(sel) == MoveAny:GetHidden()
				for _, mbname in ipairs(MBTNS) do
					local mb = _G[mbname]
					if mb then
						if hidden then
							MoveAny:HideBtn(mb)
						else
							mb:SetAlpha(alpha)
						end
					end
				end

				UpdateMicroMenuContainerVisibility()
			end)

			_G.hooksecurefunc(menuBar, "Hide", function(sel)
				if not MoveAny:IsEnabled("MICROMENU", false) then return end
				if MoveAny:GetParent(sel) == MoveAny:GetHidden() then return end
				for _, mbname in ipairs(MBTNS) do
					local mb = _G[mbname]
					if mb and MoveAny:CanModify(mb) then mb:Show() end
				end
			end)

			if MoveAny:GetWoWBuild() == "RETAIL" then
				_G.hooksecurefunc(menuBar, "SetScale", function()
					if not MoveAny:IsEnabled("MICROMENU", false) then return end
					for _, mbname in ipairs(MBTNS) do
						local mb = _G[mbname]
						if mb then MoveAny:UpdateMicroButtonScale(mb) end
					end
				end)
			end
		end

		if MicroMenu and MicroMenu.SetScaleAdjustment then
			local function ResetMicroScaleAdjustment(sel)
				if ma_SetScaleAdjustment[sel] or not MoveAny:IsEnabled("MICROMENU", false) then return end
				if not MoveAny:CanModify(sel) then
					MoveAny:SafeExec(sel, function() ResetMicroScaleAdjustment(sel) end, "MicroMenu SetScaleAdjustment")
					return
				end

				ma_SetScaleAdjustment[sel] = true
				pcall(sel.SetScaleAdjustment, sel, 1)
				ma_SetScaleAdjustment[sel] = false
			end

			if not microMenuHooks.scaleAdjustment then
				microMenuHooks.scaleAdjustment = true
				_G.hooksecurefunc(MicroMenu, "SetScaleAdjustment", ResetMicroScaleAdjustment)
			end

			ResetMicroScaleAdjustment(MicroMenu)
		end

		if #MBTNS > 0 then
			for i, mbname in ipairs(MBTNS) do
				local mb = _G[mbname]
				if mb then
					MoveAny:RegisterChildAlphaFrame(mb, menuBar)
					local sw2, sh2 = MoveAny:GetMicroButtonSize()
					if MoveAny:GetWoWBuild() == "RETAIL" then
						if MoveAny:CanModify(mb) then mb:SetSize(sw2, sh2) end
						if mb.Background then
							local bw, bh = mb.Background:GetSize()
							if MoveAny:CanAccessValues(bw, bh) and type(bw) == "number" and type(bh) == "number" and MoveAny:CanModify(mb) then
								local dx = math.max(0, (bw - sw2) / 2)
								local dy = math.max(0, (bh - sh2) / 2)
								mb:SetHitRectInsets(-dx, -dx, -dy, -dy)
							end
						end
					elseif MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS" then
						if MoveAny:CanModify(mb) then mb:SetParent(menuBar) end
						MoveAny:SetAbBtnLayout(mb, -2, 2, 24, 33)
					else
						if MoveAny:CanModify(mb) then mb:SetParent(menuBar) end
						MoveAny:SetAbBtnLayout(mb, -2, 22, 24, 33)
					end

					if not microMenuHooks[mb] then
						microMenuHooks[mb] = true
						if i == 1 or mb == MainMenuMicroButton then
							_G.hooksecurefunc(mb, "SetPoint", function(sel, ...)
								if mbMovedOrScaled or not MoveAny:IsEnabled("MICROMENU", false) then return end
								mbMovedOrScaled = true
								if MoveAny.UpdateMicroBar then MoveAny:UpdateMicroBar("mb") end
								mbMovedOrScaled = false
							end)

							_G.hooksecurefunc(mb, "SetScale", function(sel, ...)
								if mbMovedOrScaled or not MoveAny:IsEnabled("MICROMENU", false) then return end
								mbMovedOrScaled = true
								if MoveAny.UpdateMicroBar then MoveAny:UpdateMicroBar("mb") end
								mbMovedOrScaled = false
							end)
						end

						if MoveAny:GetWoWBuild() == "RETAIL" then
							_G.hooksecurefunc(mb, "SetScale", function()
								if not MoveAny:IsEnabled("MICROMENU", false) then return end
								MoveAny:UpdateMicroButtonScale(mb)
							end)
						end
					end

					if MoveAny:CanModify(mb) then
						mb:ClearAllPoints()
						mb:SetPoint("BOTTOM", menuBar, "BOTTOM", 0, MoveAny:GetMicroButtonYOffset())
						if mb ~= StoreMicroButton then mb:Show() end
					end

					if MoveAny:GetWoWBuild() == "RETAIL" then MoveAny:UpdateMicroButtonScale(mb) end
					MoveAny:AddAbBtns(menuBar, mb)
				end
			end

			UpdateMicroMenuContainerVisibility()
			if GuildMicroButton and SocialsMicroButton then
				if MoveAny:CanModify(SocialsMicroButton) then SocialsMicroButton:SetScale(0.5) end
				MoveAny:SetPoint(SocialsMicroButton, "CENTER", GuildMicroButton, "CENTER", 0, 0)
			end

			if not microMenuHooks.events then
				microMenuHooks.events = true
				local f = CreateFrame("Frame")
				MoveAny:RegisterEvent(f, "UNIT_EXITED_VEHICLE", "player")
				MoveAny:RegisterEvent(f, "ACTIONBAR_PAGE_CHANGED")
				MoveAny:RegisterEvent(f, "UPDATE_OVERRIDE_ACTIONBAR")
				MoveAny:RegisterEvent(f, "UPDATE_BONUS_ACTIONBAR")
				MoveAny:RegisterEvent(f, "UPDATE_VEHICLE_ACTIONBAR")
				MoveAny:RegisterEvent(f, "PET_BATTLE_CLOSE")
				MoveAny:RegisterEvent(f, "PET_BATTLE_OPENING_START")
				MoveAny:RegisterEvent(f, "PET_BATTLE_OPENING_DONE")
				f:SetScript("OnEvent", function() if MoveAny:IsEnabled("MICROMENU", false) and MoveAny.UpdateMicroBar then MoveAny:UpdateMicroBar("EVENT") end end)
			end
		end

		if MoveAny.UpdateActionBar then
			MoveAny:AddBarName(menuBar, "MAMenuBar")
			if MoveAny.UpdateMicroBar then MoveAny:UpdateMicroBar("INIT") end
			MoveAny:After(2, function()
				if MoveAny.UpdateMicroBar then MoveAny:UpdateMicroBar("INIT DELAYED") end
				if not microMenuHooks.classicTimer and MoveAny:GetWoWBuild() ~= "RETAIL" and MoveAny:GetWoWBuild() ~= "CLASSIC" and MoveAny:GetWoWBuild() ~= "TBC" and MoveAny:GetWoWBuild() ~= "MISTS" then
					microMenuHooks.classicTimer = true
					local overrideBarShown, overrideBarPlaying, charMicroParent
					function MoveAny:UpdateMicroMenu()
						if not MoveAny:IsEnabled("MICROMENU", false) then return end
						local overrideChanged = false
						local parentChanged = false
						if OverrideActionBar then
							local playing = OverrideActionBar.slideOut and OverrideActionBar.slideOut:IsPlaying() or false
							if OverrideActionBar:IsShown() ~= overrideBarShown or playing ~= overrideBarPlaying then
								overrideBarShown = OverrideActionBar:IsShown()
								overrideBarPlaying = playing
								overrideChanged = true
							end
						end

						if charMicroParent ~= MoveAny:GetParent(CharacterMicroButton) then
							charMicroParent = MoveAny:GetParent(CharacterMicroButton)
							parentChanged = true
						end

						if MoveAny:GetParent(CharacterMicroButton) ~= MAMenuBar and parentChanged and (MAMenuBar.redots == nil or GetTime() + 0.11 > MAMenuBar.redots) then MAMenuBar.redots = GetTime() + 0.11 end
						if overrideChanged and (MAMenuBar.redots == nil or GetTime() + 0.51 > MAMenuBar.redots) then MAMenuBar.redots = GetTime() + 0.51 end
						if MAMenuBar.redots ~= nil and GetTime() > MAMenuBar.redots + 0.1 then
							if CharacterMicroButton then
								for _, v in ipairs(MBTNS) do
									local mmbtn = _G[v]
									if mmbtn and MoveAny:CanModify(mmbtn) then mmbtn:SetParent(MAMenuBar) end
								end
							end

							if MoveAny.UpdateMicroBar then MoveAny:UpdateMicroBar("CLASSIC FIX") end
							MAMenuBar.redots = nil
						end

						MoveAny:After(0.1, MoveAny.UpdateMicroMenu, "UpdateMicroMenu")
					end

					MoveAny:UpdateMicroMenu()
				end
			end, "InitMicroMenu")
		end
	end
end

local earlyMicroHideFrame = CreateFrame("Frame")
earlyMicroHideFrame:RegisterEvent("ADDON_LOADED")
earlyMicroHideFrame:SetScript("OnEvent", function(sel, event, addonName)
	if addonName ~= "MoveAny" then return end
	sel:UnregisterEvent("ADDON_LOADED")
	local profileName = MATABPC and MATABPC["CURRENTPROFILE"] or "DEFAULT"
	local profile = MATAB and MATAB["PROFILES"] and MATAB["PROFILES"][profileName]
	local options = profile and profile["ELES"] and profile["ELES"]["OPTIONS"]
	local microMenuOptions = options and options["MICROMENU"]
	if microMenuOptions and microMenuOptions["ENABLED"] then HideMicroMenuArt() end
	if microMenuOptions and microMenuOptions["ENABLED"] and microMenuOptions["Hide"] then
		hideMicroMenuBeforeInit = true
		HookMicroMenuContainerAlpha()
		UpdateMicroMenuContainerVisibility()
		if MicroMenuContainer == nil then
			local waitForMicroMenu = CreateFrame("Frame")
			waitForMicroMenu:SetScript("OnUpdate", function(w)
				if MicroMenuContainer == nil then return end
				w:SetScript("OnUpdate", nil)
				HookMicroMenuContainerAlpha()
				UpdateMicroMenuContainerVisibility()
			end)
		end
	end
end)
