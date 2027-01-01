local _, MoveAny = ...
local maMasqueStanceGroups = {}
local ma_setup = {}
local btnsize = 30
local once = true
local stanceBarCount = -1
local stanceBarHooked = false
function MoveAny:GetStanceBarCount()
	local cou = 0
	if GetNumShapeshiftForms() > 0 then
		cou = GetNumShapeshiftForms()
	else
		cou = NUM_STANCE_SLOTS or 0
	end
	return cou or 0
end

local function SetupStanceButton(bb, stanceBar)
	if ma_setup[bb] ~= nil then return true end
	if not MoveAny:CanModify(bb) then return false end
	ma_setup[bb] = true
	bb:SetSize(btnsize, btnsize)
	bb:SetMovable(true)
	if bb.SetUserPlaced and bb:IsMovable() then bb:SetUserPlaced(false) end
	bb:SetParent(stanceBar)
	return true
end

local function HasCustomStanceSpacing()
	local opts = MoveAny:GetEleOptions("StanceBarAnchor", "StanceBarSpacing")
	local spacing = opts and opts["SPACING"]
	return spacing ~= nil and tonumber(spacing) ~= 2
end

function MoveAny:UpdateStanceBar()
	if not MoveAny:IsEnabled("STANCEBARANCHOR", false) or MoveAny:IsEditModeConflict("StanceBarAnchor") then return end
	if _G["StanceButton" .. 1] then
		local bw = _G["StanceButton" .. 1]:GetSize()
		if MoveAny:CanAccessValues(bw) and type(bw) == "number" and bw > 0 then btnsize = bw end
	end

	local cou = MoveAny:GetStanceBarCount()
	local stanceBar = _G["StanceBar"]
	if stanceBar and cou and stanceBarCount ~= cou then
		local deferred = false
		local isEditModeBar = stanceBar.actionButtons ~= nil
		MoveAny:ResetAbBtns(stanceBar)
		if isEditModeBar then
			for i = 1, cou do
				local v = stanceBar.actionButtons[i]
				if v then MoveAny:AddAbBtns(stanceBar, v) end
			end
		elseif cou ~= 10 then
			for i = 1, cou do
				local bb = _G["StanceButton" .. i]
				if bb then
					if not SetupStanceButton(bb, stanceBar) then deferred = true end
					MoveAny:AddAbBtns(stanceBar, bb)
				end
			end
		end

		if deferred then
			MoveAny:SafeExec(stanceBar, function() MoveAny:UpdateStanceBar() end, "UpdateStanceBar")
		else
			stanceBarCount = cou
		end

		if not isEditModeBar then
			if MoveAny:CanModify(stanceBar) then stanceBar:SetSize(cou * btnsize, btnsize) end
			if MoveAny.UpdateActionBar then MoveAny:UpdateActionBar(stanceBar, "UpdateStanceBar") end
		elseif MoveAny.UpdateActionBar and HasCustomStanceSpacing() then
			MoveAny:UpdateActionBar(stanceBar, "UpdateStanceBar")
		end

		if LibStub then
			local MSQ = LibStub("Masque", true)
			if MSQ then
				if once then
					once = false
					MSQ:Register("MoveAny Blizzard Action Bars", function() end, {})
				end

				local abtns = MoveAny:GetAbBtns(stanceBar)
				for y = 1, #abtns do
					local btn = abtns[y]
					if btn then
						local btnName = MoveAny:GetName(btn)
						if btnName and _G[btnName .. "FloatingBG"] then _G[btnName .. "FloatingBG"]:SetParent(MoveAny:GetHidden()) end
						local parent = MoveAny:GetName(MoveAny:GetParent(btn))
						if btnName and parent then
							local group = maMasqueStanceGroups["MA " .. parent]
							if group == nil then
								group = MSQ:Group("MA Blizzard Action Bars", "MA " .. parent)
								maMasqueStanceGroups["MA " .. parent] = group
							end

							if not MoveAny:GetMasqueButtonData(btn) then
								local data = {
									Button = btn,
									Icon = _G[btnName .. "IconTexture"],
								}

								MoveAny:SetMasqueButtonData(btn, data)
								group:AddButton(btn, data, "Item")
							end
						end
					end
				end
			end
		end
	end
end

local stanceButtonsSetup = setmetatable({}, {__mode = "k"})
function MoveAny:SetupStanceBarAnchorButtons()
	local stanceBarAnchor = _G["StanceBarAnchor"]
	local stanceBar = _G["StanceBar"]
	if not stanceBarAnchor or stanceButtonsSetup[stanceBarAnchor] then return end
	if MoveAny:IsEditModeConflict("StanceBarAnchor") then return end
	stanceButtonsSetup[stanceBarAnchor] = true
	for i = 1, 12 do
		local btn = _G["StanceButton" .. i]
		if btn then
			MoveAny:RegisterChildAlphaFrame(btn, stanceBarAnchor)
			if _G["StanceButton" .. i .. "NormalTexture2"] then
				_G["StanceButton" .. i .. "NormalTexture2"]:ClearAllPoints()
				_G["StanceButton" .. i .. "NormalTexture2"]:SetPoint("CENTER", btn, "CENTER", 0, 0)
			end
		end
	end

	_G.hooksecurefunc(stanceBarAnchor, "SetParent", function(sel, parent)
		if not MoveAny:IsEnabled("STANCEBARANCHOR", false) then return end
		if parent == MoveAny:GetHidden() and stanceBar and not MoveAny:IsEditModeConflict("StanceBarAnchor") then
			if MoveAny:CanModify(stanceBar) then
				stanceBar:SetParent(MoveAny:GetHidden())
			else
				MoveAny:SafeExec(stanceBar, function()
					if MoveAny:IsEnabled("STANCEBARANCHOR", false) and MoveAny:GetParent(stanceBarAnchor) == MoveAny:GetHidden() and MoveAny:CanModify(stanceBar) and not MoveAny:IsEditModeConflict("StanceBarAnchor") then stanceBar:SetParent(MoveAny:GetHidden()) end
				end, "StanceBar SetParent")
			end
		end
	end)
end

function MoveAny:UpdateStanceBarOrientation()
	if MoveAny.ApplyStanceBarPoint then MoveAny.ApplyStanceBarPoint() end
end

function MoveAny:InitStanceBar()
	local enabled, forced = MoveAny:IsInEditModeEnabled("StanceBarAnchor")
	if enabled and not forced then return end
	if MoveAny:IsEnabled("STANCEBARANCHOR", false) then
		local stanceBarAnchor = _G["StanceBarAnchor"]
		if not stanceBarAnchor then
			stanceBarAnchor = CreateFrame("Frame", "StanceBarAnchor", MoveAny:GetMainPanel())
			stanceBarAnchor:SetSize(btnsize, btnsize)
			stanceBarAnchor:SetPoint("BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 0, 120)
		end

		local stanceBar = _G["StanceBar"]
		if not stanceBar then
			stanceBar = CreateFrame("Frame", "StanceBar", MoveAny:GetMainPanel())
			stanceBar:SetSize(btnsize, btnsize)
		else
			MoveAny:CaptureWidgetState("StanceBar", stanceBar)
		end

		local setStanceBarPoint = false
		local pendingStanceBarPoint = false
		local ApplyStanceBarPoint
		local function ApplyStanceBarPointAfterLayout()
			pendingStanceBarPoint = false
			ApplyStanceBarPoint()
		end

		ApplyStanceBarPoint = function()
			if setStanceBarPoint then return end
			if not MoveAny:IsEnabled("STANCEBARANCHOR", false) or MoveAny:IsEditModeConflict("StanceBarAnchor") then return end
			if EditModeManagerFrame and EditModeManagerFrame.layoutApplyInProgress then
				if not pendingStanceBarPoint then
					pendingStanceBarPoint = true
					MoveAny:After(0, ApplyStanceBarPointAfterLayout, "StanceBar LayoutPoint")
				end

				return
			end

			setStanceBarPoint = true
			MoveAny:GetEleOptions("StanceBarAnchor")["ORIENTATION"] = MoveAny:GetEleOptions("StanceBarAnchor")["ORIENTATION"] or "CENTERED"
			local orientation = MoveAny:GetEleOptions("StanceBarAnchor")["ORIENTATION"]
			if orientation == "LEFTALIGNED" then
				MoveAny:SetPoint(stanceBar, "LEFT", stanceBarAnchor, "LEFT", 0, 0)
			elseif orientation == "CENTERED" then
				MoveAny:SetPoint(stanceBar, "CENTER", stanceBarAnchor, "CENTER", 0, 0)
			elseif orientation == "RIGHTALIGNED" then
				MoveAny:SetPoint(stanceBar, "RIGHT", stanceBarAnchor, "RIGHT", 0, 0)
			else
				MoveAny:INFO("WRONG ORIENTATION", orientation)
			end

			setStanceBarPoint = false
		end

		MoveAny.ApplyStanceBarPoint = ApplyStanceBarPoint
		if not stanceBarHooked then
			stanceBarHooked = true
			_G.hooksecurefunc(stanceBar, stanceBar.SetPointBase and "SetPointBase" or "SetPoint", ApplyStanceBarPoint)
			_G.hooksecurefunc(stanceBarAnchor, "SetScale", function(sel, scale)
				if not MoveAny:IsEnabled("STANCEBARANCHOR", false) or MoveAny:IsEditModeConflict("StanceBarAnchor") then return end
				if not MoveAny:CanAccessValues(scale) or type(scale) ~= "number" or scale <= 0 then return end
				local function applyScale()
					if not MoveAny:IsEnabled("STANCEBARANCHOR", false) or MoveAny:IsEditModeConflict("StanceBarAnchor") or not MoveAny:CanModify(stanceBar) then return end
					local cur = stanceBar.GetScale and stanceBar:GetScale()
					if cur and MoveAny:CanAccessValues(cur) and math.abs(cur - scale) < 0.0001 then return end
					(stanceBar.SetScaleBase or stanceBar.SetScale)(stanceBar, scale)
				end

				if MoveAny:CanModify(stanceBar) then
					applyScale()
				else
					MoveAny:SafeExec(stanceBar, applyScale, "StanceBar SetScale")
				end
			end)
			_G.hooksecurefunc(stanceBarAnchor, "SetAlpha", function(sel, alpha)
				if not MoveAny:IsEnabled("STANCEBARANCHOR", false) or MoveAny:IsEditModeConflict("StanceBarAnchor") then return end
				stanceBar:SetAlpha(alpha)
			end)
			local stanceEventFrame = CreateFrame("Frame")
			MoveAny:RegisterEvent(stanceEventFrame, "UPDATE_SHAPESHIFT_FORMS")
			MoveAny:RegisterEvent(stanceEventFrame, "PLAYER_ENTERING_WORLD")
			MoveAny:RegisterEvent(stanceEventFrame, "PLAYER_ALIVE")
			stanceEventFrame:SetScript("OnEvent", function() MoveAny:UpdateStanceBar() end)
		end

		ApplyStanceBarPoint()
		local cou = MoveAny:GetStanceBarCount()
		if stanceBar.actionButtons then
			for i = 1, cou do
				local v = stanceBar.actionButtons[i]
				if v then MoveAny:AddAbBtns(stanceBar, v) end
			end
		else
			MoveAny:UpdateStanceBar()
		end

		if MoveAny.UpdateActionBar then
			MoveAny:AddBarName(stanceBar, "StanceBar")
			if not stanceBar.actionButtons or HasCustomStanceSpacing() then MoveAny:UpdateActionBar(stanceBar, "InitStanceBar") end
		end
	end
end
