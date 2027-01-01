local _, MoveAny = ...
local maWeakK = {__mode = "k"}
local ma_enablemouse = setmetatable({}, maWeakK)
local ma_setpoint_bbtn = setmetatable({}, maWeakK)
local maDebuffChildSetup = setmetatable({}, maWeakK)
local maDebuffDebugTex = setmetatable({}, maWeakK)
local maMasqueDebuffs = nil
local maDebuffBarHooked = false
local btnsize = 36
local MADEBUFFLIMIT = 10
local MADEBUFFSPACINGX = 4
local MADEBUFFSPACINGY = 10
local once = true
local MADebuffBar = nil
function MoveAny:GetDebuffBar()
	return MADebuffBar
end

function MoveAny:GetDebuffPosition(name, p1, p3)
	MoveAny:GetEleOptions(name, "GetBuffPosition")["MADEBUFFMODE"] = MoveAny:GetEleOptions(name, "GetBuffPosition")["MADEBUFFMODE"] or 0
	if MoveAny:GetEleOptions(name, "GetBuffPosition")["MADEBUFFMODE"] == 0 then
		if p1 == "TOPLEFT" or p1 == "LEFT" then
			return "TOPLEFT", "TOPLEFT"
		elseif p1 == "TOPRIGHT" or p1 == "RIGHT" or p1 == "TOP" or p1 == "CENTER" then
			return "TOPRIGHT", "TOPRIGHT"
		elseif p1 == "BOTTOMLEFT" then
			return "BOTTOMLEFT", "BOTTOMLEFT"
		elseif p1 == "BOTTOMRIGHT" or p1 == "BOTTOM" then
			return "BOTTOMRIGHT", "BOTTOMRIGHT"
		end
	elseif MoveAny:GetEleOptions(name, "GetBuffPosition")["MADEBUFFMODE"] == 1 then
		return "TOPRIGHT", "TOPRIGHT"
	elseif MoveAny:GetEleOptions(name, "GetBuffPosition")["MADEBUFFMODE"] == 2 then
		return "TOPLEFT", "TOPLEFT"
	elseif MoveAny:GetEleOptions(name, "GetBuffPosition")["MADEBUFFMODE"] == 3 then
		return "BOTTOMRIGHT", "BOTTOMRIGHT"
	elseif MoveAny:GetEleOptions(name, "GetBuffPosition")["MADEBUFFMODE"] == 4 then
		return "BOTTOMLEFT", "BOTTOMLEFT"
	elseif MoveAny:GetEleOptions(name, "GetBuffPosition")["MADEBUFFMODE"] == 5 then
		return "CENTER", "CENTER"
	end
	return "TOPRIGHT", "TOPRIGHT"
end

local started = false
local function SafeSetDebuffMouse(sel, enabled)
	if not MoveAny:CanModify(sel) then
		MoveAny:SafeExec(sel, function()
			if MoveAny:CanModify(sel) then
				ma_enablemouse[sel] = true
				sel:EnableMouse(enabled)
				ma_enablemouse[sel] = nil
			end
		end, "DebuffBar EnableMouse " .. tostring(sel))
		return
	end

	ma_enablemouse[sel] = true
	sel:EnableMouse(enabled)
	ma_enablemouse[sel] = nil
end

function MoveAny:InitDebuffBar()
	local buff = BuffFrame or DebuffFrame
	if MoveAny:IsEnabled("DEBUFFS", false) and DebuffFrame == nil and buff ~= nil then
		MADebuffBar = _G["MADebuffBar"]
		if MADebuffBar == nil then
			MADebuffBar = CreateFrame("Frame", "MADebuffBar", MoveAny:GetMainPanel())
			MADebuffBar:EnableMouse(false)
			function MADebuffBar:GetRealEle()
				return BuffFrame or DebuffFrame
			end

			MADebuffBar:ClearAllPoints()
			MADebuffBar:SetPoint("CENTER", MoveAny:GetMainPanel(), "CENTER", 0, 0)
		else
			MADebuffBar:Show()
		end

		if MoveAny:GetWoWBuild() ~= "RETAIL" and MoveAny:GetWoWBuild() ~= "CLASSIC" and MoveAny:GetWoWBuild() ~= "TBC" and MoveAny:GetWoWBuild() ~= "MISTS" then
			if MoveAny:IsEnabled("BUFFS", false) then
				MADebuffBar:SetSize(btnsize * 10, btnsize * 3)
			else
				MADebuffBar:SetSize(btnsize * 10, btnsize * 6)
			end
		else
			local sw1, sh1 = buff:GetSize()
			if MoveAny:CanAccessValues(sw1, sh1) and type(sw1) == "number" and type(sh1) == "number" then MADebuffBar:SetSize(sw1, sh1) end
		end

		local DebuffButton1 = _G["DebuffButton1"]
		if MoveAny:DEBUG() and DebuffButton1 and maDebuffDebugTex[DebuffButton1] == nil then
			local dbt = DebuffButton1:CreateTexture()
			dbt:SetAllPoints(DebuffButton1)
			dbt:SetColorTexture(0, 1, 1, 1)
			maDebuffDebugTex[DebuffButton1] = dbt
			MADebuffBar.t = MADebuffBar:CreateTexture()
			MADebuffBar.t:SetAllPoints(MADebuffBar)
			MADebuffBar.t:SetColorTexture(1, 0, 0, 0.2)
		end

		local rel = "RIGHT"
		local dirH = "LEFT"
		local dirV = "BOTTOM"
		function MoveAny:UpdateDebuffDirections()
			local p1, _, p3, _, _ = MADebuffBar:GetPoint()
			local bp1, bp3 = MoveAny:GetDebuffPosition("MADebuffBar", p1, p3)
			rel = "RIGHT"
			if bp1 == "TOPLEFT" then
				rel = "LEFT"
			elseif bp1 == "LEFT" then
				rel = "LEFT"
			elseif bp1 == "BOTTOMLEFT" then
				rel = "LEFT"
			end

			dirH = "LEFT"
			if rel == "LEFT" then dirH = "RIGHT" end
			dirV = "BOTTOM"
			if bp3 == "BOTTOMLEFT" then
				dirV = "TOP"
			elseif bp3 == "BOTTOM" then
				dirV = "TOP"
			elseif bp3 == "BOTTOMRIGHT" then
				dirV = "TOP"
			end
		end

		MoveAny:UpdateDebuffDirections()
		function MoveAny:UpdateDebuffs(from)
			if not MoveAny:IsEnabled("DEBUFFS", false) then return end
			started = true
			MADEBUFFLIMIT = MoveAny:GetEleOption("MADebuffBar", "MADEBUFFLIMIT", 10)
			MADEBUFFSPACINGX = MoveAny:GetEleOption("MADebuffBar", "MADEBUFFSPACINGX", 4)
			MADEBUFFSPACINGY = MoveAny:GetEleOption("MADebuffBar", "MADEBUFFSPACINGY", 10)
			MoveAny:UpdateDebuffDirections()
			local clickThrough = MoveAny:GetEleOption("MADebuffBar", "ClickThrough", false, "ClickThrough5")
			for bid = 1, 32 do
				local bbtn = _G["DebuffButton" .. bid]
				if bbtn then
					if maDebuffChildSetup[bbtn] == nil then
						maDebuffChildSetup[bbtn] = true
						_G.hooksecurefunc(bbtn, "EnableMouse", function(sel, bo)
							if ma_enablemouse[sel] or not MoveAny:IsEnabled("DEBUFFS", false) then return end
							if MoveAny:GetEleOption("MADebuffBar", "ClickThrough", false, "ClickThrough5") and bo ~= false then SafeSetDebuffMouse(sel, false) end
						end)

						MoveAny:RegisterChildAlphaFrame(bbtn, MADebuffBar)
						_G.hooksecurefunc(bbtn, "SetPoint", function(sel, ...)
							if ma_setpoint_bbtn[sel] or not MoveAny:IsEnabled("DEBUFFS", false) then return end
							ma_setpoint_bbtn[sel] = true
							local p1, _, p3, _, _ = MADebuffBar:GetPoint()
							local bp1, bp3 = MoveAny:GetDebuffPosition("MADebuffBar", p1, p3)
							local sw2, sh2 = sel:GetSize()
							local numBuffs = 1
							local prevBuff = nil
							for i = 1, 32 do
								local btn = _G["DebuffButton" .. i]
								if i == bid then break end
								if btn and MoveAny:GetParent(btn) == MADebuffBar then
									numBuffs = numBuffs + 1
									prevBuff = btn
								end
							end

							local count = 0
							local id = numBuffs + count
							local caly = (id - 0.1) / MADEBUFFLIMIT
							local cy = caly - caly % 1
							if MoveAny:GetParent(bbtn) == MADebuffBar then
								if numBuffs == 1 then
									local posx = 0
									if rel == "RIGHT" then
										posx = -count * (sw2 + MADEBUFFSPACINGX)
									else
										posx = count * (sw2 + MADEBUFFSPACINGX)
									end

									local posy = 0
									if MADEBUFFLIMIT == 1 then
										posx = 0
										if dirV == "BOTTOM" then
											posy = 0
										else
											posy = 30 + MADEBUFFSPACINGY
										end
									end

									pcall(MoveAny.SetPoint, MoveAny, sel, bp1, MADebuffBar, bp3, posx, posy)
								else
									if id % MADEBUFFLIMIT == 1 or MADEBUFFLIMIT == 1 then
										if dirV == "BOTTOM" then
											pcall(MoveAny.SetPoint, MoveAny, sel, bp1, MADebuffBar, bp3, 0, -cy * (sh2 + MADEBUFFSPACINGY))
										else
											pcall(MoveAny.SetPoint, MoveAny, sel, bp1, MADebuffBar, bp3, 0, cy * (sh2 + MADEBUFFSPACINGY))
										end
									elseif prevBuff then
										if rel == "RIGHT" then
											pcall(MoveAny.SetPoint, MoveAny, sel, rel, prevBuff, dirH, -MADEBUFFSPACINGX, 0)
										else
											pcall(MoveAny.SetPoint, MoveAny, sel, rel, prevBuff, dirH, MADEBUFFSPACINGX, 0)
										end
									end
								end
							end

							ma_setpoint_bbtn[sel] = nil
						end)
					end

					if MoveAny:GetParent(bbtn) ~= MADebuffBar and MoveAny:CanModify(bbtn) then bbtn:SetParent(MADebuffBar) end
					if clickThrough then SafeSetDebuffMouse(bbtn, false) end
					MoveAny:StyleAuraDuration(bbtn, "MADebuffBar", "MADEBUFFDURATION")
					if MoveAny:CanModify(bbtn) then
						bbtn:ClearAllPoints()
						bbtn:SetPoint("CENTER", 0, 0)
					end
				end
			end

			if LibStub then
				local MSQ = LibStub("Masque", true)
				if MSQ then
					if once or maMasqueDebuffs == nil then
						once = false
						MSQ:Register("Buffs", function() end, {})
						maMasqueDebuffs = MSQ:Group("MA Blizzard Buffs")
					end

					for i = 1, 32 do
						local btn = _G["DebuffButton" .. i]
						if btn and not MoveAny:GetMasqueButtonData(btn) then
							local data = {
								Button = btn,
								Icon = _G["DebuffButton" .. i .. "Icon"] or _G["DebuffButton" .. i .. "IconTexture"] or btn.Icon,
							}

							MoveAny:SetMasqueButtonData(btn, data)
							maMasqueDebuffs:AddButton(btn, data, "Item")
						end
					end
				end
			end
		end

		if not maDebuffBarHooked then
			maDebuffBarHooked = true
			if MADebuffBar then _G.hooksecurefunc(MADebuffBar, "SetPoint", function(sel, ...) MoveAny:UpdateDebuffs("SetPoint") end) end
			local f = CreateFrame("FRAME")
			MoveAny:RegisterEvent(f, "UNIT_AURA", "player")
			f:SetScript("OnEvent", function(sel, event, unit)
				if event == "UNIT_AURA" and (unit == nil or unit == "player") then MoveAny:UpdateDebuffs("event") end
			end)
		end

		MoveAny:After(1, function() if not started then MoveAny:UpdateDebuffs("Init") end end, "UpdateDebuffs")
	end
end
