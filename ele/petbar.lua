local _, MoveAny = ...
local ma_setparent = setmetatable({}, {__mode = "k"})
local ma_petbtn_hooked = setmetatable({}, {__mode = "k"})
local ma_petbar_hooked = false
local btnsize = 36
local once = true
local bar = nil
local petbarReady = false
local maMasquePetGroups = {}
local function HasCustomPetBarLayout()
	local opts = MoveAny:GetEleOptions("PetActionBar", "PetBarLayout")
	if not opts then return false end
	if opts["SPACING"] ~= nil and tonumber(opts["SPACING"]) ~= 2 then return true end
	if opts["ROWS"] ~= nil and tonumber(opts["ROWS"]) ~= 1 then return true end
	if opts["COUNT"] ~= nil and tonumber(opts["COUNT"]) > 0 and tonumber(opts["COUNT"]) ~= 10 then return true end
	if opts["OFFSET"] ~= nil and tonumber(opts["OFFSET"]) ~= 0 then return true end
	if opts["FLIPPED"] == true then return true end
	return false
end

function MoveAny:UpdatePetBar()
	if bar and MoveAny:IsEnabled("PETBAR", false) then
		if bar == PetActionBar and MoveAny:IsEditModeConflict("PetActionBar") then return end
		if LibStub then
			local MSQ = LibStub("Masque", true)
			if MSQ then
				if once then
					once = false
					MSQ:Register("MoveAny Blizzard Action Bars", function() end, {})
				end

				local abtns = MoveAny:GetAbBtns(bar)
				for y = 1, #abtns do
					local btn = abtns[y]
					if btn then
						local btnName = MoveAny:GetName(btn)
						if btnName and _G[btnName .. "FloatingBG"] then _G[btnName .. "FloatingBG"]:SetParent(MoveAny:GetHidden()) end
						local parent = "MAPetBar"
						local group = maMasquePetGroups["MA " .. parent]
						if group == nil then
							group = MSQ:Group("MA Blizzard Action Bars", "MA " .. parent)
							maMasquePetGroups["MA " .. parent] = group
						end

						if btnName and not MoveAny:GetMasqueButtonData(btn) then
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

		if MoveAny.UpdateActionBar then
			MoveAny:AddBarName(bar, bar == PetActionBar and "PetActionBar" or "MAPetBar")
			if bar ~= PetActionBar or HasCustomPetBarLayout() then MoveAny:UpdateActionBar(bar, "UpdatePetBar") end
		end
	end
end

local petbarEventFrame = CreateFrame("Frame")
MoveAny:RegisterEvent(petbarEventFrame, "PET_BAR_UPDATE")
MoveAny:RegisterEvent(petbarEventFrame, "UNIT_PET")
MoveAny:RegisterEvent(petbarEventFrame, "UPDATE_BONUS_ACTIONBAR")
MoveAny:OnEvent(petbarEventFrame, function(sel, event, unit)
	if event == "UNIT_PET" and unit ~= "player" then return end
	if petbarReady then MoveAny:UpdatePetBar() end
end, "UpdatePetBar")

function MoveAny:InitPetBar()
	if MoveAny:IsEnabled("PETBAR", false) then
		if PetActionBar then
			local enabled, forced = MoveAny:IsInEditModeEnabled("PetActionBar")
			if enabled and not forced then return end
		end
		if not PetActionBar then
			bar = _G["MAPetBar"]
			if bar == nil then
				bar = CreateFrame("Frame", "MAPetBar", MoveAny:GetMainPanel())
				bar:SetPoint("BOTTOM", MoveAny:GetMainPanel(), "BOTTOM", 0, 110)
			else
				bar:Show()
			end

			MoveAny:ResetAbBtns(bar)
			if _G["PetActionButton" .. 1] then
				local bw = _G["PetActionButton" .. 1]:GetSize()
				if MoveAny:CanAccessValues(bw) and type(bw) == "number" and bw > 0 then btnsize = bw end
			end

			for i = 1, 10 do
				local bb = _G["PetActionButton" .. i]
				if bb then
					local function attachPetBtn(btn)
						if not MoveAny:IsEnabled("PETBAR", false) then return end
						if not MoveAny:CanModify(btn) then
							MoveAny:SafeExec(btn, function() attachPetBtn(btn) end, "PetBar Attach " .. tostring(i))
							return
						end

						ma_setparent[btn] = true
						btn:SetSize(btnsize, btnsize)
						btn:SetParent(bar)
						btn:SetMovable(true)
						if btn.SetUserPlaced and btn:IsMovable() then btn:SetUserPlaced(false) end
						ma_setparent[btn] = false
					end

					if not ma_petbtn_hooked[bb] then
						ma_petbtn_hooked[bb] = true
						_G.hooksecurefunc(bb, "SetParent", function(sel)
							if ma_setparent[sel] or not MoveAny:IsEnabled("PETBAR", false) then return end
							if MoveAny:GetParent(sel) == MoveAny:GetHidden() then return end
							attachPetBtn(sel)
						end)
					end

					attachPetBtn(bb)
					MoveAny:AddAbBtns(bar, bb)
				end
			end

			bar:SetSize(10 * btnsize, btnsize)
			if not ma_petbar_hooked then
				ma_petbar_hooked = true
				_G.hooksecurefunc(bar, "SetPoint", function()
					if not MoveAny:IsEnabled("PETBAR", false) then return end
					if MoveAny.UpdateActionBar then MoveAny:UpdateActionBar(bar, "MAPetBar SetPoint") end
				end)

				if ShowPetActionBar then
					_G.hooksecurefunc("ShowPetActionBar", function()
						if not MoveAny:IsEnabled("PETBAR", false) then return end
						bar:SetAlpha(1)
						MoveAny:SetMAShow(bar, true)
					end)

					_G.hooksecurefunc("HidePetActionBar", function()
						if not MoveAny:IsEnabled("PETBAR", false) then return end
						if UnitExists("pet") then
							bar:SetAlpha(1)
							MoveAny:SetMAShow(bar, true)
						else
							bar:SetAlpha(0)
							MoveAny:SetMAShow(bar, false)
						end
					end)
				else
					MoveAny:MSG("MISSING ShowPetActionBar")
				end
			end

			petbarReady = true
			MoveAny:UpdatePetBar()
		else
			MoveAny:ResetAbBtns(PetActionBar)
			for i = 1, 12 do
				local btn = _G["PetActionButton" .. i]
				if btn then MoveAny:AddAbBtns(PetActionBar, btn) end
			end

			bar = PetActionBar
			petbarReady = true
			MoveAny:UpdatePetBar()
		end
	end
end
