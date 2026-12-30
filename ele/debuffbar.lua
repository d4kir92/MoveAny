local _, MoveAny = ...
local hooksecurefunc = MoveAny.hooksecurefunc
local ma_enablemouse = {}
local ma_setpoint_bbtn = {}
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
function MoveAny:InitDebuffBar()
	local buff = BuffFrame or DebuffFrame
	if MoveAny:IsEnabled("DEBUFFS", false) and DebuffFrame == nil then
		MADebuffBar = CreateFrame("Frame", "MADebuffBar", MoveAny:GetMainPanel())
		MADebuffBar:EnableMouse(false)
		local sw1, sh1 = buff:GetSize()
		MADebuffBar:SetSize(sw1, sh1)
		MADebuffBar:SetPoint(buff:GetPoint())
		function MADebuffBar:GetRealEle()
			return BuffFrame or DebuffFrame
		end

		if DebuffFrame then
			MADebuffBar:SetPoint("TOPRIGHT", MoveAny:GetMainPanel(), "TOPRIGHT", -165, -32)
		else
			MADebuffBar:SetPoint("CENTER", MoveAny:GetMainPanel(), "CENTER", 0, 0)
		end

		if MoveAny:GetWoWBuild() ~= "RETAIL" and MoveAny:GetWoWBuild() ~= "CLASSIC" and MoveAny:GetWoWBuild() ~= "TBC" and MoveAny:GetWoWBuild() ~= "MISTS" then
			if MoveAny:IsEnabled("BUFFS", false) then
				MADebuffBar:SetSize(btnsize * 10, btnsize * 3)
			else
				MADebuffBar:SetSize(btnsize * 10, btnsize * 6)
			end
		else
			sw1, sh1 = buff:GetSize()
			MADebuffBar:SetSize(sw1, sh1)
		end

local function SafeDisableDebuffMouse(sel)
	if not MoveAny:CanModify(sel) then
		MoveAny:SafeExec(sel, function()
			if MoveAny:CanModify(sel) then
				ma_enablemouse[sel] = true
				sel:EnableMouse(false)
				ma_enablemouse[sel] = false
			end
		end, "DebuffBar EnableMouse " .. tostring(sel))
		return
	end

	ma_enablemouse[sel] = true
	sel:EnableMouse(false)
	ma_enablemouse[sel] = false
end

local maDebuffChildSetup = setmetatable({}, {__mode = "k"})
local maDebuffDebugTex = setmetatable({}, {__mode = "k"})
local maMasqueDebuffs = nil
local DebuffButton1 = _G["DebuffButton1"]
		if MoveAny:DEBUG() and DebuffButton1 then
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
			started = true
			MADEBUFFLIMIT = MoveAny:GetEleOption("MADebuffBar", "MADEBUFFLIMIT", 10)
			MADEBUFFSPACINGX = MoveAny:GetEleOption("MADebuffBar", "MADEBUFFSPACINGX", 4)
			MADEBUFFSPACINGY = MoveAny:GetEleOption("MADebuffBar", "MADEBUFFSPACINGY", 10)
			MoveAny:UpdateDebuffDirections()
			if (MoveAny:GetWoWBuild() == "RETAIL" or MoveAny:GetWoWBuild() == "CLASSIC" or MoveAny:GetWoWBuild() == "TBC") and DebuffFrame ~= nil then
				MoveAny:ForeachChildren(DebuffFrame.AuraContainer, function(child)
					if child then
						child:SetParent(MADebuffBar)
						if maDebuffChildSetup[child] == nil then
							maDebuffChildSetup[child] = true
							MoveAny:RegisterChildAlphaFrame(child, MADebuffBar)
							if MoveAny:GetEleOption("MADebuffBar", "ClickThrough", false, "ClickThrough4") then
								hooksecurefunc(child, "EnableMouse", function(sel, bo)
									if ma_enablemouse[sel] then return end
									SafeDisableDebuffMouse(sel)
								end)

								SafeDisableDebuffMouse(child)
							end
						end

						MoveAny:StyleAuraDuration(child, "MADebuffBar", "MADEBUFFDURATION")
					end
				end, "Debuffbar")
			else
				for bid = 1, 32 do
					local bbtn = _G["DebuffButton" .. bid]
					if bbtn then
						if maDebuffChildSetup[bbtn] == nil then
							maDebuffChildSetup[bbtn] = true
							if MoveAny:GetEleOption("MADebuffBar", "ClickThrough", false, "ClickThrough5") then
								hooksecurefunc(bbtn, "EnableMouse", function(sel, bo)
									if ma_enablemouse[sel] then return end
									SafeDisableDebuffMouse(sel)
								end)

								SafeDisableDebuffMouse(bbtn)
							end

							bbtn:SetParent(MADebuffBar)
							MoveAny:RegisterChildAlphaFrame(bbtn, MADebuffBar)
							hooksecurefunc(bbtn, "SetPoint", function(sel, ...)
								if ma_setpoint_bbtn[sel] then return end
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

										MoveAny:SetPoint(sel, bp1, MADebuffBar, bp3, posx, posy)
									else
										if id % MADEBUFFLIMIT == 1 or MADEBUFFLIMIT == 1 then
											if dirV == "BOTTOM" then
												MoveAny:SetPoint(sel, bp1, MADebuffBar, bp3, 0, -cy * (sh2 + MADEBUFFSPACINGY))
											else
												MoveAny:SetPoint(sel, bp1, MADebuffBar, bp3, 0, cy * (sh2 + MADEBUFFSPACINGY))
											end
										elseif prevBuff then
											if rel == "RIGHT" then
												MoveAny:SetPoint(sel, rel, prevBuff, dirH, -MADEBUFFSPACINGX, 0)
											else
												MoveAny:SetPoint(sel, rel, prevBuff, dirH, MADEBUFFSPACINGX, 0)
											end
										end
									end
								end

								ma_setpoint_bbtn[sel] = false
							end)
						end

						MoveAny:StyleAuraDuration(bbtn, "MADebuffBar", "MADEBUFFDURATION")
						bbtn:ClearAllPoints()
						bbtn:SetPoint("CENTER", 0, 0)
					end
				end
			end

			if LibStub then
				local MSQ = LibStub("Masque", true)
				if MSQ then
					if once then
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

		if MADebuffBar then hooksecurefunc(MADebuffBar, "SetPoint", function(sel, ...) MoveAny:UpdateDebuffs("SetPoint") end) end
		local f = CreateFrame("FRAME")
		MoveAny:RegisterEvent(f, "UNIT_AURA", "player")
		MoveAny:OnEvent(f, function(sel, event, ...)
			if event == "UNIT_AURA" then
				local unit = ...
				if unit and unit == "player" then MoveAny:UpdateDebuffs("event") end
			end
		end, "UpdateDebuffs")

		MoveAny:After(1, function() if not started then MoveAny:UpdateDebuffs("Init") end end, "UpdateDebuffs")
	end
end
