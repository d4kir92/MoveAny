local _, MoveAny = ...
local ma_abtn_hide = {}
local ma_hide = {}
local ma_setup = {}
local MAMaxAB = 10
local btns = {}
local abpoints = {}
local abs = {}
local hooksecurefunc = MoveAny.hooksecurefunc
local CreateFrame = _G["CreateFrame"]
local tinsert = _G["tinsert"]
local LibStub = _G["LibStub"]
local GetActionBarToggles = _G["GetActionBarToggles"]
local InCombatLockdown = _G["InCombatLockdown"]
local IsMouseButtonDown = _G["IsMouseButtonDown"]
local GetOverrideBarIndex = _G["GetOverrideBarIndex"]
local GetTempShapeshiftBarIndex = _G["GetTempShapeshiftBarIndex"]
local GetVehicleBarIndex = _G["GetVehicleBarIndex"]
local UnitClass = _G["UnitClass"]
function MoveAny:GetAllActionBars()
	return abs
end

btns[1] = "ActionButton"
btns[3] = "MultiBarRightButton" --"MultiBarRightButton"
btns[4] = "MultiBarLeftButton" --"MultiBarLeftButton"
btns[5] = "MultiBarBottomRightButton" --"MultiBarBottomRightButton"
btns[6] = "MultiBarBottomLeftButton" --"MultiBarBottomLeftButton"
local function MASetPoint(name, po, pa, re, px, py, rows)
	abpoints[name] = {}
	abpoints[name]["PO"] = po
	abpoints[name]["PA"] = pa
	abpoints[name]["RE"] = re
	abpoints[name]["PX"] = px
	abpoints[name]["PY"] = py
	abpoints[name]["ROWS"] = rows
end

local combatPending = {}
function MoveAny:CanModify(frame)
	if frame == nil then return false end
	if frame.IsForbidden and frame:IsForbidden() then return false end
	if frame.CanChangeProtectedState and not frame:CanChangeProtectedState() then return false end
	if not InCombatLockdown() then return true end
	if frame.IsProtected and frame:IsProtected() then return false end
	return true
end

local dSpacing = 2
local dFlipped = false
local BarNames = {}
function MoveAny:AddBarName(frame, name)
	BarNames[frame] = name
end

local visiTab = {}
visiTab[1] = 5
visiTab[2] = 4
visiTab[3] = 2
visiTab[4] = 3
function MoveAny:UpdateVisi()
	if not GetActionBarToggles then return end
	local barVisibles = {GetActionBarToggles()}
	if not InCombatLockdown() then
		for i = 1, #visiTab do
			if visiTab[i] and abs[visiTab[i]] then
				local bar = abs[visiTab[i]]
				if i ~= 4 and barVisibles[i] or barVisibles[i] and barVisibles[i - 1] then
					if not bar:IsShown() then (bar.ShowBase or bar.Show)(bar) end
				else
					if bar:IsShown() then (bar.HideBase or bar.Hide)(bar) end
				end
			end
		end
	end
end

local visiPending = false
local visiFrame = CreateFrame("Frame")
MoveAny:RegisterEvent(visiFrame, "CVAR_UPDATE")
MoveAny:RegisterEvent(visiFrame, "PLAYER_ENTERING_WORLD")
MoveAny:RegisterEvent(visiFrame, "PLAYER_REGEN_ENABLED")
MoveAny:OnEvent(visiFrame, function(sel, event, cvar)
	if event == "PLAYER_REGEN_ENABLED" then
		if visiPending then
			visiPending = false
			MoveAny:UpdateVisi()
		end

		if MoveAny.UpdateCombatPending then MoveAny:UpdateCombatPending() end
	elseif event == "PLAYER_ENTERING_WORLD" or cvar == "enableMultiActionBars" then
		if InCombatLockdown() then
			visiPending = true
		else
			MoveAny:UpdateVisi()
		end
	end
end, "UpdateVisi")

MoveAny:UpdateVisi()
function MoveAny:CheckIfMicroMenuInVehicle(frame)
	if frame == MAMenuBar and ((PetBattleFrame and PetBattleFrame:IsShown()) or (OverrideActionBar and OverrideActionBar:IsShown())) then return true end
	return false
end

local abbtns = {}
local emptyAbBtns = {}
function MoveAny:ResetAbBtns(frame)
	if frame == nil then
		MoveAny:INFO("[ResetAbBtns] frame IS NIL")
		return emptyAbBtns
	end

	local name = MoveAny:GetName(frame)
	if name == nil then
		MoveAny:INFO("[ResetAbBtns] name IS NIL")
		return
	end

	if abbtns[name] then
		wipe(abbtns[name])
	else
		abbtns[name] = {}
	end
end

function MoveAny:AddAbBtns(frame, btn)
	if frame == nil then
		MoveAny:INFO("[AddAbBtns] frame IS NIL")
		return
	end

	local name = MoveAny:GetName(frame)
	if name == nil then
		MoveAny:INFO("[AddAbBtns] name IS NIL")
		return
	end

	abbtns[name] = abbtns[name] or {}
	if not tContains(abbtns[name], btn) then tinsert(abbtns[name], btn) end
end

function MoveAny:GetAbBtns(frame)
	if frame == nil then
		MoveAny:INFO("[GetAbBtns] frame IS NIL")
		return emptyAbBtns
	end

	local name = MoveAny:GetName(frame)
	if name == nil then
		MoveAny:INFO("[GetAbBtns] name IS NIL")
		return
	end

	abbtns[name] = abbtns[name] or {}
	return abbtns[name]
end

local ma_setpoint_ab = false
local insideUpdateActionBar = {}
local pendingBarUpdate = {}
local function ScheduleUpdateActionBar(bar, from)
	if pendingBarUpdate[bar] then return end
	pendingBarUpdate[bar] = true
	C_Timer.After(0, function()
		pendingBarUpdate[bar] = false
		MoveAny:UpdateActionBar(bar, from)
	end)
end

local HiddenButtons = {}
local hookedHidden = {}
function MoveAny:SetupHide(btn)
	if hookedHidden[btn] == nil then
		hookedHidden[btn] = true
		hooksecurefunc(btn, "SetAlpha", function(sel, alpha) if HiddenButtons[sel] ~= nil and alpha and alpha > 0 then sel:SetAlpha(0) end end)
		hooksecurefunc(btn, "EnableMouse", function(sel, enabled) if HiddenButtons[sel] ~= nil and enabled then sel:EnableMouse(false) end end)
	end
end

function MoveAny:HideBtn(btn)
	HiddenButtons[btn] = true
	MoveAny:SetupHide(btn)
	btn:SetAlpha(0)
	if MoveAny:CanModify(btn) then
		btn:EnableMouse(false)
		if MoveAny:GetWoWBuild() == "RETAIL" and btn == MainMenuMicroButton then
			-- On Retail it is only hidden when changed parent
			btn:SetParent(MoveAny:GetHidden())
		end
	elseif MAMenuBar then
		combatPending[MAMenuBar] = true
	end
end

function MoveAny:ShowBtn(btn)
	HiddenButtons[btn] = nil
	MoveAny:SetupHide(btn)
	btn:SetAlpha(1)
	if MoveAny:CanModify(btn) then
		btn:EnableMouse(true)
		if MoveAny:GetWoWBuild() == "RETAIL" and btn == MainMenuMicroButton then
			local parent = MicroMenu or MAMenuBar
			if parent then btn:SetParent(parent) end
		end
	elseif MAMenuBar then
		combatPending[MAMenuBar] = true
	end
end

function MoveAny:IsHiddenBtn(btn)
	return HiddenButtons[btn]
end

function MoveAny:UpdateActionBar(bar, from)
	if ma_setpoint_ab then return end
	if insideUpdateActionBar[bar] then return end
	ma_setpoint_ab = true
	insideUpdateActionBar[bar] = true
	xpcall(function(frame)
		local name = MoveAny:GetName(frame) or BarNames[frame]
		if name == "StanceBar" then name = "StanceBarAnchor" end
		local opts = MoveAny:GetEleOptions(name, "UpdateActionBar")
		if frame == MAMenuBar and (opts["Hide"] or MoveAny:GetParent(frame) == MoveAny:GetHidden()) then
			local abtns = MoveAny:GetAbBtns(frame)
			for i = 1, #abtns do
				MoveAny:HideBtn(abtns[i])
			end
			ma_setpoint_ab = false
			insideUpdateActionBar[frame] = false
			return
		end
		opts["ROWS"] = opts["ROWS"] or nil
		opts["SPACING"] = opts["SPACING"] or dSpacing
		opts["FLIPPED"] = opts["FLIPPED"] or dFlipped
		local flipped = opts["FLIPPED"]
		if opts["ROWS"] == nil and abpoints[name] and abpoints[name]["ROWS"] then opts["ROWS"] = abpoints[name]["ROWS"] end
		local rows = tonumber(opts["ROWS"] or 1)
		local spacing = tonumber(opts["SPACING"])
		local offset = opts["OFFSET"] or 0
		if frame == MAMenuBar then
			local canModify = MoveAny:CanModify(frame)
			if not canModify then combatPending[frame] = true end
			if MoveAny:CheckIfMicroMenuInVehicle(frame) then
				if canModify then frame:SetScale(1) end
				rows = 2
				if MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS" then
					spacing = 15
					if C_Widget.IsWidget(PetBattleFrame) and PetBattleFrame:IsShown() then
						MoveAny:SetPoint(frame, "BOTTOMRIGHT", PetBattleFrame.BottomFrame, "BOTTOMRIGHT", -20, 10)
					elseif C_Widget.IsWidget(OverrideActionBar) and OverrideActionBar:IsShown() then
						MoveAny:SetPoint(frame, "BOTTOMRIGHT", PetBattleFrame.BottomFrame, "BOTTOMRIGHT", 3, -3)
					end
				else
					if C_Widget.IsWidget(PetBattleFrame) and PetBattleFrame:IsShown() then
						MoveAny:SetPoint(frame, "BOTTOMRIGHT", PetBattleFrame.BottomFrame, "BOTTOMRIGHT", -20, 10)
					elseif C_Widget.IsWidget(OverrideActionBar) and OverrideActionBar:IsShown() then
						MoveAny:SetPoint(frame, "BOTTOMRIGHT", PetBattleFrame.BottomFrame, "BOTTOMRIGHT", 30, 10)
					end
				end

				if canModify then
					frame:SetFrameLevel(1003)
					frame:SetFrameStrata("DIALOG")
				end
			elseif canModify then
				frame:SetScale(frame:GetScale() or 1)
				frame:SetFrameLevel(1)
				frame:SetFrameStrata("MEDIUM")
			end
		end

		if frame == MAMenuBar then
			if MoveAny:GetWoWBuild() == "RETAIL" then
				if rows == 13 then
					if HelpMicroButton then MoveAny:ShowBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:ShowBtn(MainMenuMicroButton) end
				elseif rows == 3 or rows == 4 or rows == 6 or rows == 7 or rows == 8 or rows == 9 or rows == 12 then
					if HelpMicroButton then MoveAny:HideBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:ShowBtn(MainMenuMicroButton) end
				elseif rows == 11 or rows == 1 then
					if HelpMicroButton then MoveAny:HideBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:ShowBtn(MainMenuMicroButton) end
				elseif rows == 10 or rows == 5 or rows == 2 then
					if HelpMicroButton then MoveAny:HideBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:ShowBtn(MainMenuMicroButton) end
				else
					if HelpMicroButton then MoveAny:HideBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:ShowBtn(MainMenuMicroButton) end
				end
			elseif MoveAny:GetWoWBuild() == "TBC" then
				if SocialsMicroButton then MoveAny:HideBtn(SocialsMicroButton) end
				if rows == 3 or rows == 9 then
					if HelpMicroButton then MoveAny:ShowBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:ShowBtn(MainMenuMicroButton) end
					if StoreMicroButton then MoveAny:ShowBtn(StoreMicroButton) end
				elseif rows == 1 or rows == 2 or rows == 3 or rows == 4 or rows == 5 or rows == 6 or rows == 7 or rows == 8 then
					if HelpMicroButton then MoveAny:ShowBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:ShowBtn(MainMenuMicroButton) end
					if StoreMicroButton then MoveAny:HideBtn(StoreMicroButton) end
				else
					if HelpMicroButton then MoveAny:HideBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:ShowBtn(MainMenuMicroButton) end
				end
			elseif MoveAny:GetWoWBuild() == "MISTS" then
				if rows == 1 or rows == 2 or rows == 3 or rows == 4 or rows == 6 or rows == 7 or rows == 8 or rows == 9 or rows == 12 then
					if HelpMicroButton then MoveAny:ShowBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:ShowBtn(MainMenuMicroButton) end
				elseif rows == 11 then
					if HelpMicroButton then MoveAny:HideBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:ShowBtn(MainMenuMicroButton) end
				elseif rows == 10 or rows == 5 then
					if HelpMicroButton then MoveAny:HideBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:HideBtn(MainMenuMicroButton) end
				else
					if HelpMicroButton then MoveAny:HideBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:ShowBtn(MainMenuMicroButton) end
				end
			elseif MoveAny:GetWoWBuild() == "CATA" then
				if rows == 1 or rows == 2 or rows == 3 or rows == 4 or rows == 6 or rows == 7 or rows == 8 or rows == 9 or rows == 12 then
					if HelpMicroButton then MoveAny:ShowBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:ShowBtn(MainMenuMicroButton) end
				elseif rows == 11 then
					if HelpMicroButton then MoveAny:HideBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:ShowBtn(MainMenuMicroButton) end
				elseif rows == 10 or rows == 5 then
					if HelpMicroButton then MoveAny:HideBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:HideBtn(MainMenuMicroButton) end
				else
					if HelpMicroButton then MoveAny:HideBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:ShowBtn(MainMenuMicroButton) end
				end
			elseif MoveAny:GetWoWBuild() == "WRATH" then
				if rows == 11 or rows == 9 or rows == 8 or rows == 7 or rows == 6 or rows == 4 or rows == 1 then
					if HelpMicroButton then MoveAny:ShowBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:ShowBtn(MainMenuMicroButton) end
				elseif rows == 10 or rows == 5 or rows == 2 then
					if HelpMicroButton then MoveAny:HideBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:ShowBtn(MainMenuMicroButton) end
				else
					if HelpMicroButton then MoveAny:HideBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:HideBtn(MainMenuMicroButton) end
				end
			elseif MoveAny:GetWoWBuild() == "CLASSIC" then
				if SocialsMicroButton then MoveAny:HideBtn(SocialsMicroButton) end
				if rows == 1 or rows == 2 or rows == 3 or rows == 4 or rows == 5 or rows == 6 or rows == 7 or rows == 8 then
					if HelpMicroButton then MoveAny:ShowBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:ShowBtn(MainMenuMicroButton) end
				else
					if HelpMicroButton then MoveAny:HideBtn(HelpMicroButton) end
					if MainMenuMicroButton then MoveAny:ShowBtn(MainMenuMicroButton) end
				end
			else
				MoveAny:INFO("Missing WoW Build for MAMenuBar (MicroMenu)")
			end
		end

		local maxbtns = 0
		local abtns = MoveAny:GetAbBtns(frame)
		for i = 1, #abtns do
			local abtn = abtns[i]
			if MoveAny:GetParent(abtn) ~= MoveAny:GetHidden() and HiddenButtons[abtn] == nil then maxbtns = maxbtns + 1 end
		end

		if maxbtns == 0 then maxbtns = 1 end
		opts["COUNT"] = tonumber(opts["COUNT"] or maxbtns)
		local count = opts["COUNT"] or maxbtns
		local maxB = maxbtns
		if frame ~= MAMenuBar and frame ~= StanceBar then
			if count > 0 then maxB = count end
		else
			maxB = maxbtns
		end

		local cols = maxB / rows
		if cols % 1 ~= 0 then cols = math.ceil(cols) end
		local abBtnsList = MoveAny:GetAbBtns(frame)
		if abBtnsList and abBtnsList[1] then
			local firstBtn = abBtnsList[1]
			local fSizeW, fSizeH = firstBtn:GetSize()
			local layout = MoveAny:GetAbBtnLayout(firstBtn)
			local ofx = layout and layout.ofx or 0
			local ofy = layout and layout.ofy or 0
			local rsw = layout and layout.rsw
			local rsh = layout and layout.rsh
			if rsw then
				fSizeW = MoveAny:MathR(rsw, 0)
			else
				fSizeW = MoveAny:MathR(fSizeW, 0)
			end

			if rsh then
				fSizeH = MoveAny:MathR(rsh, 0)
			else
				fSizeH = MoveAny:MathR(fSizeH, 0)
			end

			local id = 1
			local abtns2 = MoveAny:GetAbBtns(frame)
			for i = 1, #abtns2 do
				local abtn = abtns2[i]
				if MoveAny:CanModify(abtn) then
					abtn:ClearAllPoints()
					if flipped then
						abtn:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", (id - 1) % cols * (fSizeW + spacing) + ofx + offset, ((id - 1) / cols - (id - 1) % cols / cols) * (fSizeH + spacing) + ofy - offset)
					else
						local topPad = 1
						if frame == MAMenuBar and MoveAny:GetWoWBuild() == "RETAIL" then topPad = 0 end
						abtn:SetPoint("TOPLEFT", frame, "TOPLEFT", (id - 1) % cols * (fSizeW + spacing) + ofx + offset, topPad - ((id - 1) / cols - (id - 1) % cols / cols) * (fSizeH + spacing) + ofy - offset)
					end

					if ma_setup[abtn] == nil then
						ma_setup[abtn] = true
						if frame == MAMenuBar then
							hooksecurefunc(abtn, "Hide", function(sel)
								if ma_abtn_hide[sel] then return end
								if not MoveAny:CanModify(sel) then
									combatPending[frame] = true
									return
								end

								ma_abtn_hide[sel] = true
								sel:Show()
								ma_abtn_hide[sel] = false
							end)
						else
							hooksecurefunc(abtn, "Show", function(sel)
								if ma_abtn_hide[sel] then return end
								if ma_hide[sel] and sel:IsShown() then
									if not MoveAny:CanModify(sel) then
										combatPending[frame] = true
										return
									end

									ma_abtn_hide[sel] = true
									sel:Hide()
									ma_abtn_hide[sel] = false
								end
							end)
						end
					end

					if frame ~= MAMenuBar and frame ~= StanceBar and count > 0 and i > count then
						ma_hide[abtn] = true
						abtn:SetParent(MoveAny:GetHidden())
						if abtn:IsShown() then abtn:Hide() end
					end

					if frame == MAMenuBar then
						ma_hide[abtn] = false
						if not abtn:IsShown() then abtn:Show() end
					end
				else
					combatPending[frame] = true
				end

				if MoveAny:GetParent(abtn) ~= MoveAny:GetHidden() and HiddenButtons[abtn] == nil then id = id + 1 end
			end

			if MoveAny:CanModify(frame) then
				frame:SetSize(cols * (fSizeW + spacing) - spacing + offset * 2, rows * (fSizeH + spacing) - spacing + offset * 2)
				if frame ~= StanceBar then
					local sw, sh = frame:GetSize()
					local osw, osh = MoveAny:GetEleSize(name)
					sw = MoveAny:MathR(sw)
					sh = MoveAny:MathR(sh)
					if osw ~= sw or osh ~= sh then MoveAny:SetEleSize(name, sw, sh) end
					local mover = MoveAny:GetDragFromName(name)
					if mover then mover:SetSize(frame:GetSize()) end
				end
			else
				combatPending[frame] = true
			end
		end

		ma_setpoint_ab = false
		insideUpdateActionBar[frame] = false
	end, function(err)
		ma_setpoint_ab = false
		insideUpdateActionBar[bar] = false
		MoveAny:ERR("[UpdateActionBar] Error: " .. tostring(err))
	end, bar)
end

local pendingList = {}
function MoveAny:UpdateCombatPending()
	wipe(pendingList)
	for frame in pairs(combatPending) do
		tinsert(pendingList, frame)
		combatPending[frame] = nil
	end

	for i = 1, #pendingList do
		local frame = pendingList[i]
		if frame == MAMenuBar and MoveAny.UpdateMicroBar then
			MoveAny:UpdateMicroBar("PLAYER_REGEN_ENABLED")
		else
			MoveAny:UpdateActionBar(frame, "PLAYER_REGEN_ENABLED")
		end
	end
end

function MoveAny:InitActionBarLayouts()
	if MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC" or MoveAny:GetWoWBuild() == "MISTS" then
		MASetPoint("MainMenuBar", "BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 0, 0, 1) -- MainMenuBar
		MASetPoint("MultiBarBottomLeft", "BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 0, -60, 1) -- MultiBarBottomLeft
		MASetPoint("MultiBarBottomRight", "BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 0, -120, 1) -- MultiBarBottomRight
		MASetPoint("MultiBarRight", "RIGHT", MoveAny:GetMainPanel(), "RIGHT", 0, 0, 12) -- MultiBarRight
		MASetPoint("MultiBarLeft", "RIGHT", MoveAny:GetMainPanel(), "RIGHT", -36, 0, 12) -- MultiBarLeft
		MASetPoint("MultiBar" .. 5, "BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 0, 0, 1) -- "MultiBar" .. 5
		MASetPoint("MultiBar" .. 6, "BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 0, 0, 1) -- "MultiBar" .. 6
		MASetPoint("MultiBar" .. 7, "CENTER", MoveAny:GetMainPanel(), "CENTER", 0, 0, 1) -- "MultiBar" .. 7
		MASetPoint("MultiBar" .. 8, "CENTER", MoveAny:GetMainPanel(), "CENTER", -360, 1 * 36, 1)
		MASetPoint("MultiBar" .. 9, "CENTER", MoveAny:GetMainPanel(), "CENTER", -360, 2 * 36, 1)
	elseif MoveAny:GetWoWBuild() == "MISTS" then
		MASetPoint("MainActionBar", "BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 0, 0, 1) -- MainMenuBar
		MASetPoint("MultiBarBottomLeft", "BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 0, -60, 1) -- MultiBarBottomLeft
		MASetPoint("MultiBarBottomRight", "BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 0, -120, 1) -- MultiBarBottomRight
		MASetPoint("MultiBarRight", "RIGHT", MoveAny:GetMainPanel(), "RIGHT", 0, 0, 12) -- MultiBarRight
		MASetPoint("MultiBarLeft", "RIGHT", MoveAny:GetMainPanel(), "RIGHT", -36, 0, 12) -- MultiBarLeft
		MASetPoint("MultiBar" .. 5, "BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 0, 0, 1) -- "MultiBar" .. 5
		MASetPoint("MultiBar" .. 6, "BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 0, 0, 1) -- "MultiBar" .. 6
		MASetPoint("MultiBar" .. 7, "CENTER", MoveAny:GetMainPanel(), "CENTER", 0, 0, 1) -- "MultiBar" .. 7
		MASetPoint("MultiBar" .. 8, "CENTER", MoveAny:GetMainPanel(), "CENTER", -360, 1 * 36, 1)
		MASetPoint("MultiBar" .. 9, "CENTER", MoveAny:GetMainPanel(), "CENTER", -360, 2 * 36, 1)
	else
		MASetPoint("MAActionBar" .. 1, "BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 0, 0, 1)
		MASetPoint("MAActionBar" .. 3, "RIGHT", MoveAny:GetMainPanel(), "RIGHT", 0, 0, 12)
		MASetPoint("MAActionBar" .. 4, "RIGHT", MoveAny:GetMainPanel(), "RIGHT", -36, 0, 12)
		MASetPoint("MAActionBar" .. 5, "BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 360, 0, 2)
		MASetPoint("MAActionBar" .. 6, "BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 0, 36, 1)
		MASetPoint("MAActionBar" .. 7, "BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", -360, 0, 2)
		MASetPoint("MAActionBar" .. 8, "CENTER", MoveAny:GetMainPanel(), "CENTER", -360, 0 * 36, 1)
		MASetPoint("MAActionBar" .. 9, "CENTER", MoveAny:GetMainPanel(), "CENTER", -360, 1 * 36, 1)
		MASetPoint("MAActionBar" .. 10, "CENTER", MoveAny:GetMainPanel(), "CENTER", -360, 2 * 36, 1)
	end
end

local once = true
function MoveAny:CustomBars()
	if (MoveAny:GetWoWBuild() ~= "RETAIL" and MoveAny:GetWoWBuild() ~= "CLASSIC" and MoveAny:GetWoWBuild() ~= "TBC") and MoveAny:IsEnabled("ACTIONBARS", false) then
		for i = 0, 3 do
			local texture = _G["MainMenuMaxLevelBar" .. i]
			if texture then
				hooksecurefunc(texture, "Show", function(sel)
					if ma_hide[sel] then return end
					ma_hide[sel] = true
					sel:Hide()
					ma_hide[sel] = false
				end)

				texture:Hide()
			end
		end

		if _G["StanceBarLeft"] then
			hooksecurefunc(_G["StanceBarLeft"], "Show", function(sel)
				if ma_hide[sel] then return end
				ma_hide[sel] = true
				sel:Hide()
				ma_hide[sel] = false
			end)

			_G["StanceBarLeft"]:Hide()
		end

		if _G["StanceBarMiddle"] then
			hooksecurefunc(_G["StanceBarMiddle"], "Show", function(sel)
				if ma_hide[sel] then return end
				ma_hide[sel] = true
				sel:Hide()
				ma_hide[sel] = false
			end)

			_G["StanceBarMiddle"]:Hide()
		end

		if _G["StanceBarRight"] then
			hooksecurefunc(_G["StanceBarRight"], "Show", function(sel)
				if ma_hide[sel] then return end
				ma_hide[sel] = true
				sel:Hide()
				ma_hide[sel] = false
			end)

			_G["StanceBarRight"]:Hide()
		end

		if _G["SlidingActionBarTexture0"] then
			hooksecurefunc(_G["SlidingActionBarTexture0"], "Show", function(sel)
				if ma_hide[sel] then return end
				ma_hide[sel] = true
				sel:Hide()
				ma_hide[sel] = false
			end)

			_G["SlidingActionBarTexture0"]:Hide()
		end

		if _G["SlidingActionBarTexture1"] then
			hooksecurefunc(_G["SlidingActionBarTexture1"], "Show", function(sel)
				if ma_hide[sel] then return end
				ma_hide[sel] = true
				sel:Hide()
				ma_hide[sel] = false
			end)

			_G["SlidingActionBarTexture1"]:Hide()
		end
	end

	for i = 1, MAMaxAB do
		if i ~= 2 and i <= 6 and MoveAny:IsEnabled("ACTIONBARS", false) or MoveAny:IsEnabled("ACTIONBAR" .. i, false) then
			local name = "MAActionBar" .. i
			_G[name] = CreateFrame("Frame", name, MoveAny:GetMainPanel(), "SecureHandlerStateTemplate")
			local bar = _G[name]
			bar:SetFrameLevel(4)
			bar:SetSize(36 * 12, 36)
			bar:SetPoint(abpoints[name]["PO"], abpoints[name]["PA"], abpoints[name]["RE"], abpoints[name]["PX"], abpoints[name]["PY"])
			if i > 1 then bar:SetAttribute("actionpage", i) end
			MoveAny:ResetAbBtns(bar)
			tinsert(abs, bar)
			for x = 1, 12 do
				local btnname = "ActionBar" .. i .. "Button" .. x
				if btns[i] then btnname = btns[i] .. x end
				local btn = _G[btnname]
				local id = (i - 1) * 12 + x
				if btn == nil then
					btn = MoveAny:CreateCheckButton(btnname, bar, "ActionBarButtonTemplate, SecureActionButtonTemplate")
					--btn.commandName = "CLICK " .. btnname
					btn:SetAttribute("action", id)
					btn:HookScript("OnMouseDown", function(sel)
						if not InCombatLockdown() then
							if GetCVar("ActionButtonUseKeyDown") == "1" then
								if MoveAny:GetMouseFocus() == sel and IsMouseButtonDown("LeftButton") then
									btn:RegisterForClicks("AnyUp")
								else
									btn:RegisterForClicks("AnyDown")
								end
							else
								btn:RegisterForClicks("AnyUp")
							end
						end
					end)
				else
					btn.bindingID = x
					if not InCombatLockdown() then btn:RegisterForClicks("AnyUp") end
				end

				if btn.cooldown then hooksecurefunc(bar, "SetAlpha", function(sel, alpha) btn.cooldown:SetAlpha(alpha) end) end
				local alwaysShow = GetCVarBool("alwaysShowActionBars")
				local alwaysShowInt = nil
				if alwaysShow then
					alwaysShowInt = 1
				else
					alwaysShowInt = 0
				end

				btn:SetAttribute("statehidden", false)
				btn:SetAttribute("showgrid", alwaysShowInt)
				if _G[btnname .. "FloatingBG"] == nil then
					_G[btnname .. "FloatingBG"] = btn:CreateTexture(btnname .. "FloatingBG", "BACKGROUND")
					_G[btnname .. "FloatingBG"]:SetParent(btn)
					_G[btnname .. "FloatingBG"]:SetPoint("TOPLEFT", -15, 15)
					_G[btnname .. "FloatingBG"]:SetPoint("BOTTOMRIGHT", 15, -15)
					_G[btnname .. "FloatingBG"]:SetTexture("Interface/Buttons/UI-Quickslot")
					_G[btnname .. "FloatingBG"]:SetVertexColor(1, 1, 0, 0.4)
					_G[btnname .. "FloatingBG"]:SetDrawLayer("BACKGROUND", -1)
				end

				btn:SetParent(bar)
				btn:ClearAllPoints()
				btn:SetPoint("TOPLEFT", MoveAny:GetParent(btn), "TOPLEFT", (x - 1) * 36, 0)
				btn:SetSize(36, 36)
				hooksecurefunc(btn, "SetPoint", function(sel, ...)
					if ma_setpoint_ab then return end
					ScheduleUpdateActionBar(_G[name], "BTN SetPoint")
				end)

				hooksecurefunc(btn, "SetParent", function(sel, ...)
					if ma_setpoint_ab then return end
					ScheduleUpdateActionBar(_G[name], "BTN SetParent")
				end)

				hooksecurefunc(btn, "SetSize", function(sel, ...)
					if ma_setpoint_ab then return end
					ScheduleUpdateActionBar(_G[name], "BTN SetSize")
				end)

				MoveAny:AddAbBtns(bar, btn)
			end

			MoveAny:UpdateActionBar(_G[name], "CustomBars")
		end
	end

	-- Masque
	if once then
		once = false
		if LibStub then
			local MSQ = LibStub("Masque", true)
			if MSQ then
				MSQ:Register("MoveAny Blizzard Action Bars", function() end, {})
				local MAMasqueGroups = {}
				MAMasqueGroups.Groups = {}
				for x, bar in pairs(abs) do
					for y, btn in pairs(MoveAny:GetAbBtns(bar)) do
						if btn then
							local btnName = MoveAny:GetName(btn)
							if _G[btnName .. "FloatingBG"] then _G[btnName .. "FloatingBG"]:SetParent(MoveAny:GetHidden()) end
							local parent = MoveAny:GetName(MoveAny:GetParent(btn))
							local group = nil
							if MAMasqueGroups.Groups["MA " .. parent] == nil then MAMasqueGroups.Groups["MA " .. parent] = MSQ:Group("MA Blizzard Action Bars", "MA " .. parent) end
							group = MAMasqueGroups.Groups["MA " .. parent]
							local data = MoveAny:GetMasqueButtonData(btn)
							if not data then
								data = {
									Button = btn,
									Icon = _G[btnName .. "IconTexture"],
								}

								MoveAny:SetMasqueButtonData(btn, data)
							end

							group:AddButton(btn, data, "Item")
						end
					end
				end
			end
		end
	end

	MoveAny:InitActionBar1()
end

function MoveAny:InitActionBar1()
	local build = MoveAny:GetWoWBuild()
	if build ~= "RETAIL" and build ~= "CLASSIC" and build ~= "TBC" and build ~= "MISTS" then
		local frame = _G["MAActionBar" .. 1]
		if frame then
			for i = 1, 12 do
				frame:SetFrameRef("ActionButton" .. i, _G["ActionButton" .. i])
			end

			if build ~= "CLASSIC" then
				for i = 1, 6 do
					local ob = _G["OverrideActionBarButton" .. i]
					if ob then frame:SetFrameRef("OverrideActionBarButton" .. i, ob) end
				end
			end

			frame:Execute([[
				buttons = table.new()
				for i = 1, 12 do
					buttons[i] = self:GetFrameRef('ActionButton'..i)
				end
				overridebuttons = table.new()
				for i = 1, 6 do
					overridebuttons[i] = self:GetFrameRef('OverrideActionBarButton'..i)
				end
			]])
			local showButtons
			if build == "CLASSIC" then
				showButtons = [[
					for i = 1, 12 do
						local btn = buttons[i]
						if btn then btn:Show() end
					end
				]]
			else
				showButtons = [[
					if HasOverrideActionBar() or HasVehicleActionBar() or HasTempShapeshiftActionBar() then
						for i = 1, 12 do
							local btn = overridebuttons[i]
							if btn and btn:GetAttribute('statehidden') then
								btn:Hide()
							else
								btn = buttons[i]
								if btn then btn:Show() end
							end
						end
					else
						for i = 1, 12 do
							local btn = buttons[i]
							if btn then btn:Show() end
						end
					end
				]]
			end

			frame:SetAttribute("_onstate-page", [[
				if newstate == "possess" or newstate == "dragon" or newstate == "11" then
					if HasVehicleActionBar() then
						newstate = GetVehicleBarIndex()
					elseif HasOverrideActionBar() then
						newstate = GetOverrideBarIndex()
					elseif HasTempShapeshiftActionBar() then
						newstate = GetTempShapeshiftBarIndex()
					elseif HasBonusActionBar() then
						newstate = GetBonusBarIndex()
					else
						newstate = nil
					end

					if not newstate then
						print("[MOVEANY] FAILED TO FIND NEWSTATE!: " .. tostring(newstate))
						newstate = 12
					end
				end

				self:SetAttribute("actionpage", newstate)
			]] .. showButtons)
			--[[
				https://wowwiki-archive.fandom.com/wiki/API_GetBonusBarOffset
				Offsets:
				Caster: 0 -> 6
				Cat: 1 -> 7
				Tree of Life: 2 -> 8 (Cat-Stealth)
				Bear: 3 -> 9
				Moonkin: 4 -> 10
			]]
			local barParts = {}
			barParts[1] = "[overridebar]" .. GetOverrideBarIndex() .. ";[shapeshift]" .. GetTempShapeshiftBarIndex() .. ";[vehicleui]" .. GetVehicleBarIndex() .. ";[possessbar]16;"
			for i = 6, 2, -1 do
				barParts[#barParts + 1] = "[bonusbar:5,bar:" .. i .. "]" .. i .. ";[bonusbar:4,bar:" .. i .. "]" .. i .. ";[bonusbar:3,bar:" .. i .. "]" .. i .. ";[bonusbar:2,bar:" .. i .. "]" .. i .. ";[bonusbar:1,bar:" .. i .. "]" .. i .. ";"
			end

			local _, class = UnitClass("player")
			if class == "DRUID" and MoveAny:IsEnabled("CHANGEONCATSTEALTH", true) then barParts[#barParts + 1] = "[bonusbar:1,stealth]8;" end
			barParts[#barParts + 1] = "[bonusbar:5]11;[bonusbar:4]10;[bonusbar:3]9;[bonusbar:2]8;[bonusbar:1]7;[bar:6]6;[bar:5]5;[bar:4]4;[bar:3]3;[bar:2]2;1"
			RegisterStateDriver(frame, "page", table.concat(barParts))
		end
	end
end
