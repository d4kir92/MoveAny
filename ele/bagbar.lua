local _, MoveAny = ...
local hooksecurefunc = MoveAny.hooksecurefunc
local KEYBAG = {"KeyRingButton"}
local SMALLBAGS = {"CharacterBag3Slot", "CharacterBag2Slot", "CharacterBag1Slot", "CharacterBag0Slot"}
local BAGS = {"CharacterBag3Slot", "CharacterBag2Slot", "CharacterBag1Slot", "CharacterBag0Slot"}
local HIDEGROUPS = {{"HideSmallBags", SMALLBAGS}, {"HideKeyBag", KEYBAG}, {"HideReagentBag", {"CharacterReagentBag0Slot"}}}
local hiddenDividers = setmetatable({}, {__mode = "k"})
local hiddenBagsTemp = {}
local function UpdateBagDividerPool(pool)
	if not pool or not pool.EnumerateActive then return end
	for divider in pool:EnumerateActive() do
		local hide = false
		for i = 1, divider:GetNumPoints() do
			local _, relativeTo = divider:GetPoint(i)
			if MoveAny:CanAccessValues(relativeTo) and relativeTo and hiddenBagsTemp[relativeTo] then
				hide = true
				break
			end
		end

		if hide then
			divider:Hide()
			hiddenDividers[divider] = true
		elseif hiddenDividers[divider] then
			divider:Show()
			hiddenDividers[divider] = nil
		end
	end
end

local function UpdateBagDividers()
	if not BagsBar then return end
	wipe(hiddenBagsTemp)
	for _, group in ipairs(HIDEGROUPS) do
		if MoveAny:GetEleOption("BagsBar", group[1], false) then
			for _, v in ipairs(group[2]) do
				if _G[v] then hiddenBagsTemp[_G[v]] = true end
			end
		end
	end

	UpdateBagDividerPool(BagsBar.HorizontalDividersPool)
	UpdateBagDividerPool(BagsBar.VerticalDividersPool)
end

function MoveAny:BAGSTryAdd(fra, index)
	if fra == nil then return end
	if not tContains(BAGS, fra) then
		if index then
			tinsert(BAGS, index, tostring(fra))
		else
			tinsert(BAGS, tostring(fra))
		end
	end
end

local hookedBags = {}
local run = false
local hooksetsize = nil
local ma_bags_setsize = false
local ma_bags_setsize_frame = {}
local ma_bags_setpoint = {}
local ma_setparent = {}
local ma_show_guard = {}
local ma_setup = {}
local ma_px = {}
local ma_psh = {}
local ma_ph = {}
function MoveAny:UpdateBags()
	if run then return end
	run = true
	for _, group in ipairs(HIDEGROUPS) do
		local hide = MoveAny:GetEleOption("BagsBar", group[1], false)
		for _, v in ipairs(group[2]) do
			local bag = _G[v]
			if bag then
				if hide then
					MoveAny:HideFrame(bag)
				else
					MoveAny:ShowFrame(bag)
				end
			end
		end
	end

	MoveAny:BAGSTryAdd("CharacterReagentBag0Slot", 1)
	MoveAny:BAGSTryAdd("KeyRingButton", 1)
	MoveAny:BAGSTryAdd("BagBarExpandToggle", #BAGS + 1)
	MoveAny:BAGSTryAdd("BagToggle", #BAGS)
	MoveAny:BAGSTryAdd("MainMenuBarBackpackButton")
	local sw, sh = 0, 0
	for i, mbname in pairs(BAGS) do
		local bb = _G[mbname]
		local parent = bb and MoveAny:GetParent(bb)
		local alpha = bb and bb:GetAlpha()
		if bb ~= nil and bb:IsShown() and parent and parent:IsShown() and MoveAny:CanAccessValues(alpha) and type(alpha) == "number" and alpha > 0 then
			if not tContains(hookedBags, mbname) then
				tinsert(hookedBags, mbname)
				hooksecurefunc(bb, "SetParent", function(sel, newParent)
					if run then return end
					if ma_setparent[sel] then return end
					ma_setparent[sel] = true
					MoveAny:UpdateBags()
					ma_setparent[sel] = false
				end)
			end

			local w, h = bb:GetSize()
			if MoveAny:CanAccessValues(w, h) and type(w) == "number" and type(h) == "number" then
				sw = sw + w
				if h > sh then sh = h end
			end
		end
	end

	if BagsBar then
		if sw > 0 and sh > 0 and MoveAny:CanModify(BagsBar) then BagsBar:SetSize(sw, sh) end
		local BagsBarDrag = MoveAny:GetDragFromName("BagsBar")
		if BagsBarDrag then
			if hooksetsize == nil then
				hooksetsize = true
				hooksecurefunc(BagsBarDrag, "SetSize", function(sel, w, h)
					if InCombatLockdown() and sel:IsProtected() then return false end
					if ma_bags_setsize then return end
					ma_bags_setsize = true
					MoveAny:UpdateBags()
					ma_bags_setsize = false
				end)
			end

			if sw > 0 and sh > 0 then BagsBarDrag:SetSize(sw, sh) end
		end

		local x = 0
		local deferred = false
		for i, mbname in pairs(BAGS) do
			local bb = _G[mbname]
			local parent = bb and MoveAny:GetParent(bb)
			local alpha = bb and bb:GetAlpha()
			if bb ~= nil and bb:IsShown() and parent and parent:IsShown() and MoveAny:CanAccessValues(alpha) and type(alpha) == "number" and alpha > 0 then
				local w, h = bb:GetSize()
				if MoveAny:CanAccessValues(w, h) and type(w) == "number" and type(h) == "number" then
					if MainMenuBarArtFrame and parent == MainMenuBarArtFrame then
						if MoveAny:CanModify(bb) then
							bb:SetParent(BagsBar)
						else
							deferred = true
						end
					end

					if ma_setup[bb] == nil then
						ma_setup[bb] = true
						_G.hooksecurefunc(bb, "SetPoint", function(sel, ...)
							if not MoveAny:IsEnabled("BAGS", false) then return end
							if ma_bags_setpoint[sel] then return end
							if ma_px[sel] == nil or ma_psh[sel] == nil or ma_ph[sel] == nil then return end
							ma_bags_setpoint[sel] = true
							MoveAny:SetPoint(sel, "TOPLEFT", BagsBar, "TOPLEFT", ma_px[sel], -(ma_psh[sel] / 2 - ma_ph[sel] / 2))
							ma_bags_setpoint[sel] = false
						end)

						MoveAny:RegisterChildAlphaFrame(bb, BagsBar)
					end

					ma_px[bb] = x
					ma_psh[bb] = sh
					ma_ph[bb] = h
					if MoveAny:CanModify(bb) then
						local clearFn = bb.ClearAllPointsBase or bb.ClearAllPoints
						local setFn = bb.SetPointBase or bb.SetPoint
						clearFn(bb)
						setFn(bb, "TOPLEFT", BagsBar, "TOPLEFT", x, -(sh / 2 - h / 2))
					else
						deferred = true
					end

					x = x + w
				end
			end
		end

		if deferred then MoveAny:SafeExec(BagsBar, function() MoveAny:UpdateBags() end, "UpdateBags Combat") end
	end

	UpdateBagDividers()
	run = false
end

local once = true
local maBagNormalScaled = setmetatable({}, {__mode = "k"})
function MoveAny:InitBags()
	if MoveAny:IsEnabled("BAGS", false) then
		if not BagsBar then
			local created = CreateFrame("Frame", "BagsBar", MoveAny:GetMainPanel())
			created:SetSize(100, 100)
		end

		if BagsBar then
			if MicroButtonAndBagsBar and MicroButtonAndBagsBar.MicroBagBar then MicroButtonAndBagsBar.MicroBagBar:Hide() end
			if BagsBar.UpdateDividers then hooksecurefunc(BagsBar, "UpdateDividers", UpdateBagDividers) end
			hooksecurefunc(BagsBar, "SetSize", function(sel, w, h)
				if InCombatLockdown() and sel:IsProtected() then return false end
				if ma_bags_setsize_frame[sel] then return end
				ma_bags_setsize_frame[sel] = true
				MoveAny:UpdateBags()
				ma_bags_setsize_frame[sel] = false
			end)

			if MicroButtonAndBagsBar then
				MoveAny:SetPoint(BagsBar, "BOTTOMRIGHT", MoveAny:GetMainPanel(), "BOTTOMRIGHT", 0, 36)
			elseif MoveAny:GetWoWBuild() ~= "RETAIL" and MoveAny:GetWoWBuild() ~= "CLASSIC" and MoveAny:GetWoWBuild() ~= "TBC" and MoveAny:GetWoWBuild() ~= "MISTS" then
				MoveAny:SetPoint(BagsBar, "BOTTOMRIGHT", MoveAny:GetMainPanel(), "BOTTOMRIGHT", 0, 36)
			else
				MoveAny:SetPoint(BagsBar, "CENTER", MoveAny:GetMainPanel(), "CENTER", 0, 0)
			end

			for i, mbname in pairs(BAGS) do
				local bb = _G[mbname]
				if bb and (MoveAny:GetWoWBuild() ~= "RETAIL" and MoveAny:GetWoWBuild() ~= "CLASSIC" and MoveAny:GetWoWBuild() ~= "TBC" and MoveAny:GetWoWBuild() ~= "MISTS") then
					hooksecurefunc(bb, "Hide", function(sel)
						if ma_show_guard[sel] or not MoveAny:CanModify(sel) then return end
						ma_show_guard[sel] = true
						sel:Show()
						ma_show_guard[sel] = false
					end)

					if MoveAny:CanModify(bb) then bb:Show() end
				end
			end

			MoveAny:UpdateBags()
		end
	end

	MoveAny:After(1, function()
		for i, v in pairs(BAGS) do
			local bagF = _G[v]
			local NT = _G[v .. "NormalTexture"]
			if NT and bagF and maBagNormalScaled[NT] == nil then
				maBagNormalScaled[NT] = true
				if NT:GetTexture() == 130841 then
					local sw, sh = bagF:GetSize()
					if MoveAny:CanAccessValues(sw, sh) and type(sw) == "number" and type(sh) == "number" then
						local scale = 1.66
						NT:SetSize(sw * scale, sh * scale)
					end
				end
			end
		end

		if once then
			once = false
			if LibStub then
				local MSQ = LibStub("Masque", true)
				if MSQ then
					local group = MSQ:Group("MA Blizzard Bags")
					for i, v in pairs(BAGS) do
						if v ~= "KeyRingButton" and v ~= "BagToggle" then
							local btn = _G[v]
							if btn and not MoveAny:GetMasqueButtonData(btn) then
								local data = {
									Button = btn,
									Icon = _G[v .. "IconTexture"],
								}

								MoveAny:SetMasqueButtonData(btn, data)
								group:AddButton(btn, data, "Item")
							end
						end
					end
				end
			end
		end
	end, "InitBags")
end
