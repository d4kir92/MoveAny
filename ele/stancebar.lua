local _, MoveAny = ...
local hooksecurefunc = MoveAny.hooksecurefunc
local ma_setup = {}
local btnsize = 30
local once = true
local stanceBarCount = -1
function MoveAny:GetStanceBarCount()
	local cou = 0
	if GetNumShapeshiftForms() > 0 then
		cou = GetNumShapeshiftForms()
	else
		cou = NUM_STANCE_SLOTS or 0
	end
	return cou or 0
end

function MoveAny:UpdateStanceBar()
	if _G["StanceButton" .. 1] then btnsize = _G["StanceButton" .. 1]:GetSize() end
	local cou = MoveAny:GetStanceBarCount()
	if StanceBar and cou and stanceBarCount ~= cou then
		stanceBarCount = cou
		MoveAny:ResetAbBtns(StanceBar)
		-- wrong class/no stances: 10
		if cou ~= 10 then
			for i = 1, cou do
				local bb = _G["StanceButton" .. i]
				if bb then
					if ma_setup[bb] == nil then
						ma_setup[bb] = true
						bb:SetSize(btnsize, btnsize)
						bb:SetMovable(true)
						if bb.SetUserPlaced and bb:IsMovable() then bb:SetUserPlaced(false) end
						bb:SetParent(StanceBar)
					end

					MoveAny:AddAbBtns(StanceBar, bb)
				end
			end
		end

		if MoveAny:CanModify(StanceBar) then StanceBar:SetSize(cou * btnsize, btnsize) end
		if MoveAny.UpdateActionBar then MoveAny:UpdateActionBar(StanceBar, "UpdateStanceBar") end
		-- Masque
		if LibStub then
			local MSQ = LibStub("Masque", true)
			if MSQ then
				local MAMasqueGroups = {}
				MAMasqueGroups.Groups = {}
				if once then
					once = false
					MSQ:Register("MoveAny Blizzard Action Bars", function() end, {})
				end

				local abtns = MoveAny:GetAbBtns(StanceBar)
				for y = 1, #abtns do
					local btn = abtns[y]
					if btn then
						local btnName = MoveAny:GetName(btn)
						if _G[btnName .. "FloatingBG"] then _G[btnName .. "FloatingBG"]:SetParent(MoveAny:GetHidden()) end
						local parent = MoveAny:GetName(MoveAny:GetParent(btn))
						local group = nil
						if MAMasqueGroups.Groups["MA " .. parent] == nil then MAMasqueGroups.Groups["MA " .. parent] = MSQ:Group("MA Blizzard Action Bars", "MA " .. parent) end
						group = MAMasqueGroups.Groups["MA " .. parent]
						if not btn.MasqueButtonData then
							btn.MasqueButtonData = {
								Button = btn,
								Icon = _G[btnName .. "IconTexture"],
							}

							group:AddButton(btn, btn.MasqueButtonData, "Item")
						end
					end
				end
			end
		end
	end
end

function MoveAny:SetupStanceBarAnchorButtons()
	if not StanceBarAnchor or StanceBarAnchor.maButtonsSetup then return end
	StanceBarAnchor.maButtonsSetup = true
	for i = 1, 12 do
		local btn = _G["StanceButton" .. i]
		if btn then
			function btn:GetMAEle()
				return StanceBarAnchor
			end

			MoveAny:RegisterChildAlphaFrame(btn, StanceBarAnchor)
			if _G["StanceButton" .. i .. "NormalTexture2"] then
				_G["StanceButton" .. i .. "NormalTexture2"]:ClearAllPoints()
				_G["StanceButton" .. i .. "NormalTexture2"]:SetPoint("CENTER", btn, "CENTER", 0, 0)
			end
		end
	end

	hooksecurefunc(StanceBarAnchor, "SetParent", function(sel, parent) if parent == MoveAny:GetHidden() then StanceBar:SetParent(MoveAny:GetHidden()) end end)
end

function MoveAny:UpdateStanceBarOrientation()
	if MoveAny.ApplyStanceBarPoint then MoveAny.ApplyStanceBarPoint() end
end

function MoveAny:InitStanceBar()
	local enabled, forced = MoveAny:IsInEditModeEnabled("StanceBarAnchor")
	if enabled and not forced then return end
	if MoveAny:IsEnabled("STANCEBARANCHOR", false) then
		if not StanceBarAnchor then
			StanceBarAnchor = CreateFrame("Frame", "StanceBarAnchor", MoveAny:GetMainPanel())
			StanceBarAnchor:SetSize(btnsize, btnsize)
			StanceBarAnchor:SetPoint("BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 0, 120)
		end

		if not StanceBar then
			StanceBar = CreateFrame("Frame", "StanceBar", MoveAny:GetMainPanel())
			StanceBar:SetSize(btnsize, btnsize)
		else
			MoveAny:CaptureWidgetState("StanceBar", StanceBar)
		end

		local setStanceBarPoint = false
		local function ApplyStanceBarPoint()
			if setStanceBarPoint then return end
			setStanceBarPoint = true
			MoveAny:GetEleOptions("StanceBarAnchor")["ORIENTATION"] = MoveAny:GetEleOptions("StanceBarAnchor")["ORIENTATION"] or "CENTERED"
			local orientation = MoveAny:GetEleOptions("StanceBarAnchor")["ORIENTATION"]
			if orientation == "LEFTALIGNED" then
				MoveAny:SetPoint(StanceBar, "LEFT", StanceBarAnchor, "LEFT", 0, 0)
			elseif orientation == "CENTERED" then
				MoveAny:SetPoint(StanceBar, "CENTER", StanceBarAnchor, "CENTER", 0, 0)
			elseif orientation == "RIGHTALIGNED" then
				MoveAny:SetPoint(StanceBar, "RIGHT", StanceBarAnchor, "RIGHT", 0, 0)
			else
				MoveAny:INFO("WRONG ORIENTATION", orientation)
			end

			setStanceBarPoint = false
		end

		MoveAny.ApplyStanceBarPoint = ApplyStanceBarPoint
		hooksecurefunc(StanceBar, StanceBar.SetPointBase and "SetPointBase" or "SetPoint", ApplyStanceBarPoint)
		hooksecurefunc(StanceBarAnchor, "SetScale", function(sel, scale) if MoveAny:CanModify(StanceBar) then (StanceBar.SetScaleBase or StanceBar.SetScale)(StanceBar, scale) end end)
		hooksecurefunc(StanceBarAnchor, "SetAlpha", function(sel, alpha) StanceBar:SetAlpha(alpha) end)
		ApplyStanceBarPoint()
		local cou = MoveAny:GetStanceBarCount()
		if StanceBar.actionButtons then
			for i, v in pairs(StanceBar.actionButtons) do
				if i <= cou then MoveAny:AddAbBtns(StanceBar, v) end
			end
		else
			MoveAny:UpdateStanceBar()
		end

		local stanceEventFrame = CreateFrame("Frame")
		MoveAny:RegisterEvent(stanceEventFrame, "UPDATE_SHAPESHIFT_FORMS")
		MoveAny:RegisterEvent(stanceEventFrame, "PLAYER_ENTERING_WORLD")
		MoveAny:RegisterEvent(stanceEventFrame, "PLAYER_ALIVE")
		MoveAny:OnEvent(stanceEventFrame, function(sel, event) MoveAny:UpdateStanceBar() end, "UpdateStanceBar")
		if MoveAny.UpdateActionBar then
			MoveAny:AddBarName(StanceBar, "StanceBar")
			MoveAny:UpdateActionBar(StanceBar, "InitStanceBar")
		end
	end
end
