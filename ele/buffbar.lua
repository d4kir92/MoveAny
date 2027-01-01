local _, MoveAny = ...
local maWeakK = {__mode = "k"}
local ma_db_setpoint = setmetatable({}, maWeakK)
local ma_buffsetpoint = setmetatable({}, maWeakK)
local ma_enablemouse = setmetatable({}, maWeakK)
local ma_debuffsetpoint = setmetatable({}, maWeakK)
local ma_setpoint_bbtn = setmetatable({}, maWeakK)
local ma_setpoint_te1 = setmetatable({}, maWeakK)
local ma_setpoint_te2 = setmetatable({}, maWeakK)
local ma_setpoint_te3 = setmetatable({}, maWeakK)
local maBuffChildSetup = setmetatable({}, maWeakK)
local maBuffDebugTex = setmetatable({}, maWeakK)
local maMasqueBuffs = nil
local maBuffBarHooks = {}
local btnsize = 36
local MABUFFLIMIT = 10
local MABUFFSPACINGX = 4
local MABUFFSPACINGY = 10
local MADEBUFFSPACING = 140
function MoveAny:GetBuffPosition(name, p1, p3)
	MoveAny:GetEleOptions(name, "GetBuffPosition")["MABUFFMODE"] = MoveAny:GetEleOptions(name, "GetBuffPosition")["MABUFFMODE"] or 0
	if MoveAny:GetEleOptions(name, "GetBuffPosition")["MABUFFMODE"] == 0 then
		if p1 == "TOPLEFT" or p1 == "LEFT" then
			return "TOPLEFT", "TOPLEFT"
		elseif p1 == "TOPRIGHT" or p1 == "RIGHT" or p1 == "TOP" or p1 == "CENTER" then
			return "TOPRIGHT", "TOPRIGHT"
		elseif p1 == "BOTTOMLEFT" then
			return "BOTTOMLEFT", "BOTTOMLEFT"
		elseif p1 == "BOTTOMRIGHT" or p1 == "BOTTOM" then
			return "BOTTOMRIGHT", "BOTTOMRIGHT"
		end
	elseif MoveAny:GetEleOptions(name, "GetBuffPosition")["MABUFFMODE"] == 1 then
		return "TOPRIGHT", "TOPRIGHT"
	elseif MoveAny:GetEleOptions(name, "GetBuffPosition")["MABUFFMODE"] == 2 then
		return "TOPLEFT", "TOPLEFT"
	elseif MoveAny:GetEleOptions(name, "GetBuffPosition")["MABUFFMODE"] == 3 then
		return "BOTTOMRIGHT", "BOTTOMRIGHT"
	elseif MoveAny:GetEleOptions(name, "GetBuffPosition")["MABUFFMODE"] == 4 then
		return "BOTTOMLEFT", "BOTTOMLEFT"
	elseif MoveAny:GetEleOptions(name, "GetBuffPosition")["MABUFFMODE"] == 5 then
		return "CENTER", "CENTER"
	end
	return "TOPRIGHT", "TOPRIGHT"
end

local once = true
local function SafeSetBuffMouse(sel, enabled)
	if not MoveAny:CanModify(sel) then
		MoveAny:SafeExec(sel, function()
			if MoveAny:CanModify(sel) then
				ma_enablemouse[sel] = true
				sel:EnableMouse(enabled)
				ma_enablemouse[sel] = nil
			end
		end, "BuffBar EnableMouse " .. tostring(sel))
		return
	end

	ma_enablemouse[sel] = true
	sel:EnableMouse(enabled)
	ma_enablemouse[sel] = nil
end

local function SafeBuffReparent(sel, parent, tag)
	if not MoveAny:CanModify(sel) then
		MoveAny:SafeExec(sel, function()
			if MoveAny:CanModify(sel) then
				sel:SetMovable(true)
				if sel.SetUserPlaced and sel:IsMovable() then sel:SetUserPlaced(false) end
				sel:SetParent(parent)
			end
		end, tag)
		return
	end

	sel:SetMovable(true)
	if sel.SetUserPlaced and sel:IsMovable() then sel:SetUserPlaced(false) end
	sel:SetParent(parent)
end

local dbtab = {}
function MoveAny:InitBuffBar()
	if MoveAny:IsEnabled("BUFFS", false) and (MoveAny:GetWoWBuild() ~= "RETAIL" and MoveAny:GetWoWBuild() ~= "CLASSIC" and MoveAny:GetWoWBuild() ~= "TBC" and MoveAny:GetWoWBuild() ~= "MISTS") and BuffFrame ~= nil then
		local MABuffBar = _G["MABuffBar"]
		if MABuffBar == nil then
			MABuffBar = CreateFrame("Frame", "MABuffBar", MoveAny:GetMainPanel())
			local sw1, sh1 = BuffFrame:GetSize()
			MABuffBar:SetSize(sw1, sh1)
			function MABuffBar:GetRealEle()
				return BuffFrame
			end

			MABuffBar:ClearAllPoints()
			MABuffBar:SetPoint("TOPRIGHT", MoveAny:GetMainPanel(), "TOPRIGHT", -165, -32)
		else
			MABuffBar:Show()
		end

		if MoveAny:IsEnabled("DEBUFFS", false) then
			MABuffBar:SetSize(btnsize * 10, btnsize * 3)
		else
			MABuffBar:SetSize(btnsize * 10, btnsize * 6)
		end

		if not MoveAny:IsEnabled("DEBUFFS", false) then
			local debuffHolder = DebuffFrame or _G["MABuffBarDebuffHolder"]
			if debuffHolder == nil then
				local sw, sh = BuffFrame:GetSize()
				debuffHolder = CreateFrame("FRAME", "MABuffBarDebuffHolder", MoveAny:GetMainPanel())
				debuffHolder:SetSize(sw, sh)
				debuffHolder:SetPoint("CENTER", 0, 0)
			end

			function MoveAny:UpdateDebuffs(from)
				if not MoveAny:IsEnabled("BUFFS", false) or MoveAny:IsEnabled("DEBUFFS", false) then return end
				MABUFFLIMIT = MoveAny:GetEleOption("MABuffBar", "MABUFFLIMIT", 10)
				MABUFFSPACINGX = MoveAny:GetEleOption("MABuffBar", "MABUFFSPACINGX", 4)
				MABUFFSPACINGY = MoveAny:GetEleOption("MABuffBar", "MABUFFSPACINGY", 10)
				local p1, _, p3 = MABuffBar:GetPoint()
				local bp1 = MoveAny:GetBuffPosition("MABuffBar", p1, p3)
				local left = bp1 == "TOPLEFT" or bp1 == "LEFT" or bp1 == "BOTTOMLEFT"
				local bottom = bp1 == "BOTTOMLEFT" or bp1 == "BOTTOM" or bp1 == "BOTTOMRIGHT"
				if left then
					if bottom then
						MoveAny:SetPoint(debuffHolder, "BOTTOMLEFT", MABuffBar, "BOTTOMLEFT", 0, MADEBUFFSPACING + 2 * MABUFFSPACINGY)
					else
						MoveAny:SetPoint(debuffHolder, "TOPLEFT", MABuffBar, "TOPLEFT", 0, -(MADEBUFFSPACING + 2 * MABUFFSPACINGY))
					end
				else
					if bottom then
						MoveAny:SetPoint(debuffHolder, "BOTTOMRIGHT", MABuffBar, "BOTTOMRIGHT", 0, MADEBUFFSPACING + 2 * MABUFFSPACINGY)
					else
						MoveAny:SetPoint(debuffHolder, "TOPRIGHT", MABuffBar, "TOPRIGHT", 0, -(MADEBUFFSPACING + 2 * MABUFFSPACINGY))
					end
				end

				local olddb = nil
				for i = 1, 32 do
					local db = _G["DebuffButton" .. i]
					if db then
						if dbtab[i] == nil then
							dbtab[i] = {}
							_G.hooksecurefunc(db, "SetPoint", function(sel, o1, o2, o3, o4, o5)
								if ma_db_setpoint[sel] or not MoveAny:IsEnabled("BUFFS", false) or MoveAny:IsEnabled("DEBUFFS", false) then return end
								ma_db_setpoint[sel] = true
								pcall(MoveAny.SetPoint, MoveAny, sel, dbtab[i]["p1"], dbtab[i]["p2"], dbtab[i]["p3"], dbtab[i]["p4"], dbtab[i]["p5"])
								ma_db_setpoint[sel] = nil
							end)

							MoveAny:RegisterChildAlphaFrame(db, MABuffBar)
						end

						MoveAny:StyleAuraDuration(db, "MABuffBar", "MABUFFDURATION")
						if olddb then
							if left then
								dbtab[i]["p1"] = "LEFT"
								dbtab[i]["p2"] = olddb
								dbtab[i]["p3"] = "RIGHT"
								dbtab[i]["p4"] = MABUFFSPACINGX
								dbtab[i]["p5"] = 0
								MoveAny:SetPoint(db, "LEFT", olddb, "RIGHT", MABUFFSPACINGX, 0)
							else
								dbtab[i]["p1"] = "RIGHT"
								dbtab[i]["p2"] = olddb
								dbtab[i]["p3"] = "LEFT"
								dbtab[i]["p4"] = -MABUFFSPACINGX
								dbtab[i]["p5"] = 0
								MoveAny:SetPoint(db, "RIGHT", olddb, "LEFT", -MABUFFSPACINGX, 0)
							end
						else
							if left then
								dbtab[i]["p1"] = "TOPLEFT"
								dbtab[i]["p2"] = debuffHolder
								dbtab[i]["p3"] = "TOPLEFT"
								dbtab[i]["p4"] = 0
								dbtab[i]["p5"] = 0
								MoveAny:SetPoint(db, "TOPLEFT", debuffHolder, "TOPLEFT", 0, 0)
							else
								dbtab[i]["p1"] = "TOPRIGHT"
								dbtab[i]["p2"] = debuffHolder
								dbtab[i]["p3"] = "TOPRIGHT"
								dbtab[i]["p4"] = 0
								dbtab[i]["p5"] = 0
								MoveAny:SetPoint(db, "TOPRIGHT", debuffHolder, "TOPRIGHT", 0, 0)
							end
						end

						olddb = db
					else
						break
					end
				end
			end

			if not maBuffBarHooks.debuffHolder then
				maBuffBarHooks.debuffHolder = true
				_G.hooksecurefunc(debuffHolder, "SetPoint", function(sel, ...)
					if ma_debuffsetpoint[sel] or not MoveAny:IsEnabled("BUFFS", false) or MoveAny:IsEnabled("DEBUFFS", false) then return end
					ma_debuffsetpoint[sel] = true
					if MoveAny.UpdateDebuffs then pcall(MoveAny.UpdateDebuffs, MoveAny, "SetPoint 3") end
					ma_debuffsetpoint[sel] = nil
				end)

				_G.hooksecurefunc(MABuffBar, "SetPoint", function(sel, ...)
					if ma_debuffsetpoint[sel] or not MoveAny:IsEnabled("BUFFS", false) or MoveAny:IsEnabled("DEBUFFS", false) then return end
					ma_debuffsetpoint[sel] = true
					if MoveAny.UpdateDebuffs then pcall(MoveAny.UpdateDebuffs, MoveAny, "SetPoint 2") end
					ma_debuffsetpoint[sel] = nil
				end)

				local f = CreateFrame("FRAME")
				MoveAny:RegisterEvent(f, "UNIT_AURA", "player")
				f:SetScript("OnEvent", function(sel, event, arg1)
					if event == "UNIT_AURA" and (arg1 == nil or arg1 == "player") and MoveAny:IsEnabled("BUFFS", false) and not MoveAny:IsEnabled("DEBUFFS", false) and MoveAny.UpdateDebuffs then MoveAny:UpdateDebuffs("event 2") end
				end)
			end

			MoveAny:SetPoint(debuffHolder, "TOPRIGHT", MABuffBar, "TOPRIGHT", 0, -128)
		end

		if not maBuffBarHooks.buffFrame then
			maBuffBarHooks.buffFrame = true
			_G.hooksecurefunc(BuffFrame, "SetPoint", function(sel, ...)
				if ma_buffsetpoint[sel] or not MoveAny:IsEnabled("BUFFS", false) then return end
				ma_buffsetpoint[sel] = true
				SafeBuffReparent(sel, MABuffBar, "BuffFrame SetParent")
				local ax, ay = MoveAny:GetPixelAlignOffset(sel, MABuffBar, "TOPRIGHT")
				pcall(MoveAny.SetPoint, MoveAny, sel, "TOPRIGHT", MABuffBar, "TOPRIGHT", ax, ay)
				ma_buffsetpoint[sel] = nil
			end)
		end

		MoveAny:SetPoint(BuffFrame, "TOPRIGHT", MABuffBar, "TOPRIGHT", 0, 0)
		if MoveAny:DEBUG() and maBuffDebugTex[BuffFrame] == nil then
			local bft = BuffFrame:CreateTexture()
			bft:SetAllPoints(BuffFrame)
			bft:SetColorTexture(0, 1, 1, 1)
			maBuffDebugTex[BuffFrame] = bft
			MABuffBar.t = MABuffBar:CreateTexture()
			MABuffBar.t:SetAllPoints(MABuffBar)
			MABuffBar.t:SetColorTexture(1, 0, 0, 0.2)
		end

		local rel = "RIGHT"
		local dirH = "LEFT"
		local dirV = "BOTTOM"
		function MoveAny:UpdateBuffDirections()
			local p1, _, p3, _, _ = MABuffBar:GetPoint()
			local bp1, bp3 = MoveAny:GetBuffPosition("MABuffBar", p1, p3)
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

		MoveAny:UpdateBuffDirections()
		if TempEnchant1 and not maBuffBarHooks.te1 then
			maBuffBarHooks.te1 = true
			MoveAny:RegisterChildAlphaFrame(TempEnchant1, MABuffBar)
			_G.hooksecurefunc(TempEnchant1, "SetPoint", function(sel, ...)
				if ma_setpoint_te1[sel] or not MoveAny:IsEnabled("BUFFS", false) then return end
				ma_setpoint_te1[sel] = true
				SafeBuffReparent(sel, MABuffBar, "TempEnchant1 SetParent")
				local p1, _, p3, _, _ = MABuffBar:GetPoint()
				local bp1, bp3 = MoveAny:GetBuffPosition("MABuffBar", p1, p3)
				local x = 0
				if GetCVarBool("consolidateBuffs") then
					if MoveAny:GetWoWBuild() == "CLASSIC" then
						SetCVar("consolidateBuffs", false)
						MoveAny:INFO("Consolidate Buffs is 'true', but classic era don't have this. Setting it to 'false'.")
					else
						x = x + 1
					end
				end

				if dirH == "LEFT" then
					pcall(MoveAny.SetPoint, MoveAny, sel, bp1, MABuffBar, bp3, x * -(30 + MABUFFSPACINGX), 0)
				else
					pcall(MoveAny.SetPoint, MoveAny, sel, bp1, MABuffBar, bp3, x * (30 + MABUFFSPACINGX), 0)
				end

				ma_setpoint_te1[sel] = nil
			end)
		end

		if TempEnchant2 and not maBuffBarHooks.te2 then
			maBuffBarHooks.te2 = true
			MoveAny:RegisterChildAlphaFrame(TempEnchant2, MABuffBar)
			_G.hooksecurefunc(TempEnchant2, "SetPoint", function(sel, ...)
				if ma_setpoint_te2[sel] or not MoveAny:IsEnabled("BUFFS", false) then return end
				ma_setpoint_te2[sel] = true
				SafeBuffReparent(sel, MABuffBar, "TempEnchant2 SetParent")
				local p1, _, p3, _, _ = MABuffBar:GetPoint()
				local bp1, bp3 = MoveAny:GetBuffPosition("MABuffBar", p1, p3)
				local x = 1
				if GetCVarBool("consolidateBuffs") then
					if MoveAny:GetWoWBuild() == "CLASSIC" then
						SetCVar("consolidateBuffs", false)
						MoveAny:INFO("Consolidate Buffs is 'true', but classic era don't have this. Setting it to 'false'.")
					else
						x = x + 1
					end
				end

				local posy = 0
				if MABUFFLIMIT == 1 then posy = -30 - MABUFFSPACINGY end
				if dirH == "LEFT" then
					pcall(MoveAny.SetPoint, MoveAny, sel, bp1, MABuffBar, bp3, x * -(30 + MABUFFSPACINGX), posy)
				else
					pcall(MoveAny.SetPoint, MoveAny, sel, bp1, MABuffBar, bp3, x * (30 + MABUFFSPACINGX), 0)
				end

				ma_setpoint_te2[sel] = nil
			end)
		end

		if TempEnchant3 and not maBuffBarHooks.te3 then
			maBuffBarHooks.te3 = true
			MoveAny:RegisterChildAlphaFrame(TempEnchant3, MABuffBar)
			_G.hooksecurefunc(TempEnchant3, "SetPoint", function(sel, ...)
				if ma_setpoint_te3[sel] or not MoveAny:IsEnabled("BUFFS", false) then return end
				ma_setpoint_te3[sel] = true
				SafeBuffReparent(sel, MABuffBar, "TempEnchant3 SetParent")
				local p1, _, p3, _, _ = MABuffBar:GetPoint()
				local bp1, bp3 = MoveAny:GetBuffPosition("MABuffBar", p1, p3)
				local x = 2
				if GetCVarBool("consolidateBuffs") then
					if MoveAny:GetWoWBuild() == "CLASSIC" then
						SetCVar("consolidateBuffs", false)
						MoveAny:INFO("Consolidate Buffs is 'true', but classic era don't have this. Setting it to 'false'.")
					else
						x = x + 1
					end
				end

				if dirH == "LEFT" then
					pcall(MoveAny.SetPoint, MoveAny, sel, bp1, MABuffBar, bp3, -x * (30 + MABUFFSPACINGX), 0)
				else
					pcall(MoveAny.SetPoint, MoveAny, sel, bp1, MABuffBar, bp3, x * (30 + MABUFFSPACINGX), 0)
				end

				ma_setpoint_te3[sel] = nil
			end)
		end

		function MoveAny:GetEnchantCount()
			local count = 0
			local e1, _, _, _, e2, _, _, _, e3, _, _, _ = GetWeaponEnchantInfo()
			if e1 then count = count + 1 end
			if e2 then count = count + 1 end
			if e3 then count = count + 1 end
			return count
		end

		function MoveAny:UpdateBuffs()
			if not MoveAny:IsEnabled("BUFFS", false) then return end
			MABUFFLIMIT = MoveAny:GetEleOption("MABuffBar", "MABUFFLIMIT", 10)
			MABUFFSPACINGX = MoveAny:GetEleOption("MABuffBar", "MABUFFSPACINGX", 4)
			MABUFFSPACINGY = MoveAny:GetEleOption("MABuffBar", "MABUFFSPACINGY", 10)
			MoveAny:UpdateBuffDirections()
			if ConsolidatedBuffs and MoveAny:CanModify(ConsolidatedBuffs) then ConsolidatedBuffs:SetParent(MABuffBar) end
			local bax, bay = MoveAny:GetPixelAlignOffset(BuffFrame, MABuffBar, "TOPRIGHT")
			MoveAny:SetPoint(BuffFrame, "TOPRIGHT", MABuffBar, "TOPRIGHT", bax, bay)
			if TempEnchant1 then
				if MoveAny:CanModify(TempEnchant1) then TempEnchant1:SetPoint("CENTER", 0, 0) end
				MoveAny:StyleAuraDuration(TempEnchant1, "MABuffBar", "MABUFFDURATION")
			end

			if TempEnchant2 then
				if MoveAny:CanModify(TempEnchant2) then TempEnchant2:SetPoint("CENTER", 0, 0) end
				MoveAny:StyleAuraDuration(TempEnchant2, "MABuffBar", "MABUFFDURATION")
			end

			if TempEnchant3 then
				if MoveAny:CanModify(TempEnchant3) then TempEnchant3:SetPoint("CENTER", 0, 0) end
				MoveAny:StyleAuraDuration(TempEnchant3, "MABuffBar", "MABUFFDURATION")
			end

			local clickThrough = MoveAny:GetEleOption("MABuffBar", "ClickThrough", false, "ClickThrough7")
			for bid = 1, 32 do
				local bbtn = _G["BuffButton" .. bid]
				if bbtn then
					if maBuffChildSetup[bbtn] == nil then
						maBuffChildSetup[bbtn] = true
						MoveAny:RegisterChildAlphaFrame(bbtn, MABuffBar)
						_G.hooksecurefunc(bbtn, "EnableMouse", function(sel, bo)
							if ma_enablemouse[sel] or not MoveAny:IsEnabled("BUFFS", false) then return end
							if MoveAny:GetEleOption("MABuffBar", "ClickThrough", false, "ClickThrough7") and bo ~= false then SafeSetBuffMouse(sel, false) end
						end)

						_G.hooksecurefunc(bbtn, "SetPoint", function(sel, ...)
							if ma_setpoint_bbtn[sel] or not MoveAny:IsEnabled("BUFFS", false) then return end
							ma_setpoint_bbtn[sel] = true
							local p1, _, p3, _, _ = MABuffBar:GetPoint()
							local bp1, bp3 = MoveAny:GetBuffPosition("MABuffBar", p1, p3)
							local sw2, sh2 = sel:GetSize()
							local numBuffs = 1
							local prevBuff = nil
							for i = 1, 32 do
								local btn = _G["BuffButton" .. i]
								if i == bid then break end
								if btn and MoveAny:GetParent(btn) == BuffFrame then
									numBuffs = numBuffs + 1
									prevBuff = btn
								end
							end

							local count = MoveAny:GetEnchantCount()
							if GetCVarBool("consolidateBuffs") then
								if MoveAny:GetWoWBuild() == "CLASSIC" then
									SetCVar("consolidateBuffs", false)
									MoveAny:INFO("Consolidate Buffs is 'true', but classic era don't have this. Setting it to 'false'.")
								else
									count = count + 1
								end
							end

							local id = numBuffs + count
							local caly = (id - 0.1) / MABUFFLIMIT
							local cy = caly - caly % 1
							if MoveAny:GetParent(bbtn) == BuffFrame then
								if numBuffs == 1 then
									local posx = 0
									if rel == "RIGHT" then
										posx = -count * (sw2 + MABUFFSPACINGX)
									else
										posx = count * (sw2 + MABUFFSPACINGX)
									end

									local posy = 0
									if MABUFFLIMIT == 1 then
										posx = 0
										if dirV == "BOTTOM" then
											posy = -30 - MABUFFSPACINGY
										else
											posy = 30 + MABUFFSPACINGY
										end
									end

									pcall(MoveAny.SetPoint, MoveAny, sel, bp1, MABuffBar, bp3, posx, posy)
								else
									if id % MABUFFLIMIT == 1 or MABUFFLIMIT == 1 then
										if dirV == "BOTTOM" then
											pcall(MoveAny.SetPoint, MoveAny, sel, bp1, MABuffBar, bp3, 0, -cy * (sh2 + MABUFFSPACINGY))
										else
											pcall(MoveAny.SetPoint, MoveAny, sel, bp1, MABuffBar, bp3, 0, cy * (sh2 + MABUFFSPACINGY))
										end
									elseif prevBuff then
										if rel == "RIGHT" then
											pcall(MoveAny.SetPoint, MoveAny, sel, rel, prevBuff, dirH, -MABUFFSPACINGX, 0)
										else
											pcall(MoveAny.SetPoint, MoveAny, sel, rel, prevBuff, dirH, MABUFFSPACINGX, 0)
										end
									end
								end
							end

							ma_setpoint_bbtn[sel] = nil
						end)
					end

					if clickThrough then SafeSetBuffMouse(bbtn, false) end
					MoveAny:StyleAuraDuration(bbtn, "MABuffBar", "MABUFFDURATION")
					if MoveAny:CanModify(bbtn) then
						bbtn:ClearAllPoints()
						bbtn:SetPoint("CENTER", 0, 0)
					end
				end
			end

			if LibStub then
				local MSQ = LibStub("Masque", true)
				if MSQ then
					if once or maMasqueBuffs == nil then
						once = false
						MSQ:Register("Buffs", function() end, {})
						maMasqueBuffs = MSQ:Group("MA Blizzard Buffs")
					end

					for i = 1, 32 do
						local btn = _G["BuffButton" .. i]
						if btn and not MoveAny:GetMasqueButtonData(btn) then
							local data = {
								Button = btn,
								Icon = _G["BuffButton" .. i .. "Icon"] or _G["BuffButton" .. i .. "IconTexture"] or btn.Icon,
							}

							MoveAny:SetMasqueButtonData(btn, data)
							maMasqueBuffs:AddButton(btn, data, "Item")
						end

						local btn2 = _G["DebuffButton" .. i]
						if btn2 and not MoveAny:GetMasqueButtonData(btn2) then
							local data2 = {
								Button = btn2,
								Icon = _G["DebuffButton" .. i .. "Icon"] or _G["DebuffButton" .. i .. "IconTexture"] or btn2.Icon,
							}

							MoveAny:SetMasqueButtonData(btn2, data2)
							maMasqueBuffs:AddButton(btn2, data2, "Item")
						end
					end

					for i = 1, 3 do
						local btn = _G["TempEnchant" .. i]
						if btn and not MoveAny:GetMasqueButtonData(btn) then
							local data = {
								Button = btn,
								Icon = _G["TempEnchant" .. i .. "IconTexture"],
							}

							MoveAny:SetMasqueButtonData(btn, data)
							maMasqueBuffs:AddButton(btn, data, "Item")
						end
					end
				end
			end
		end

		if not maBuffBarHooks.bar then
			maBuffBarHooks.bar = true
			_G.hooksecurefunc(MABuffBar, "SetPoint", function(sel, ...) MoveAny:UpdateBuffs() end)
			local f = CreateFrame("FRAME")
			MoveAny:RegisterEvent(f, "UNIT_AURA", "player")
			f:SetScript("OnEvent", function(sel, event, unit)
				if event == "UNIT_AURA" and (unit == nil or unit == "player") then MoveAny:UpdateBuffs() end
			end)
		end

		MoveAny:After(1, MoveAny.UpdateBuffs, "UpdateBuffs")
	end
end
