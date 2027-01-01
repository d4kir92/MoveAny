local _, MoveAny = ...
local hooksecurefunc = MoveAny.hooksecurefunc
local ma_aef_hide = setmetatable({}, {__mode = "k"})
local ma_setup = setmetatable({}, {__mode = "k"})
local ma_aef_setalpha = setmetatable({}, {__mode = "k"})
local ma_aef_setpoint = setmetatable({}, {__mode = "k"})
local ma_aef_hooked = setmetatable({}, {__mode = "k"})
local ma_aef_proxy_hooked = setmetatable({}, {__mode = "k"})
local function ApplyArenaScale(target, scale, key)
	if not MoveAny:CanAccessValues(scale) or type(scale) ~= "number" or scale <= 0 then return end
	local function apply()
		if not MoveAny:CanModify(target) then return end
		(target.SetScaleBase or target.SetScale)(target, scale)
	end

	if MoveAny:CanModify(target) then
		apply()
	else
		MoveAny:SafeExec(target, apply, key)
	end
end

function MoveAny:InitArenaEnemyFrames()
	if MoveAny:IsEnabled("ARENAENEMYFRAMES", false) and _G["Arena_LoadUI"] then
		if _G["ArenaEnemyFrame" .. 1] == nil and _G["Arena_LoadUI"] then _G["Arena_LoadUI"]() end
		if ArenaEnemyFrames then
			local arenaFrames = ArenaEnemyFrames
			if _G["ArenaEnemyFrame" .. 1] then
				local sw, sh = _G["ArenaEnemyFrame" .. 1]:GetSize()
				if MoveAny:CanAccessValues(sw, sh) and type(sw) == "number" and type(sh) == "number" and MoveAny:CanModify(arenaFrames) then arenaFrames:SetSize(sw, sh * 5 + 4 * 21) end
			end

			local MAArenaEnemyFrames = _G["MAArenaEnemyFrames"]
			if MAArenaEnemyFrames == nil then
				MAArenaEnemyFrames = CreateFrame("FRAME", "MAArenaEnemyFrames", MoveAny:GetMainPanel())
				local aw, ah = arenaFrames:GetSize()
				if MoveAny:CanAccessValues(aw, ah) and type(aw) == "number" and type(ah) == "number" then MAArenaEnemyFrames:SetSize(aw, ah) end
				MAArenaEnemyFrames:SetPoint("TOPRIGHT", MoveAny:GetMainPanel(), "TOPRIGHT", 100, 100)
			else
				MAArenaEnemyFrames:Show()
			end

			MoveAny:SetPoint(arenaFrames, "CENTER", MAArenaEnemyFrames, "CENTER", 0, 0)
			if not ma_aef_hooked[arenaFrames] then
				ma_aef_hooked[arenaFrames] = true
				_G.hooksecurefunc(arenaFrames, arenaFrames.SetPointBase and "SetPointBase" or "SetPoint", function(sel)
					if not MoveAny:IsEnabled("ARENAENEMYFRAMES", false) or ma_aef_setpoint[sel] or not MoveAny:CanModify(sel) then return end
					ma_aef_setpoint[sel] = true
					MoveAny:SetPoint(sel, "CENTER", MAArenaEnemyFrames, "CENTER", 0, 0)
					ma_aef_setpoint[sel] = false
				end)
			end

			if not ma_aef_proxy_hooked[MAArenaEnemyFrames] then
				ma_aef_proxy_hooked[MAArenaEnemyFrames] = true
				_G.hooksecurefunc(MAArenaEnemyFrames, "SetScale", function(sel, scale)
					if not MoveAny:IsEnabled("ARENAENEMYFRAMES", false) then return end
					ApplyArenaScale(arenaFrames, scale, "ArenaEnemyFrames SetScale")
				end)

				_G.hooksecurefunc(MAArenaEnemyFrames, "SetAlpha", function(sel, alpha)
					if not MoveAny:IsEnabled("ARENAENEMYFRAMES", false) then return end
					arenaFrames:SetAlpha(alpha)
				end)
			end

			if MoveAny:GetEleOption("MAArenaEnemyFrames", "Hide", false, "Hide6") then
				for i = 1, 5 do
					local bb = _G["ArenaEnemyFrame" .. i]
					if bb then
						if ma_setup[bb] == nil then
							ma_setup[bb] = true
							_G.hooksecurefunc(bb, "SetAlpha", function()
								if ma_aef_setalpha[bb] or not MoveAny:IsEnabled("ARENAENEMYFRAMES", false) then return end
								ma_aef_setalpha[bb] = true
								if MoveAny:GetEleOption("MAArenaEnemyFrames", "Hide", false, "Hide7") then
									bb:SetAlpha(0)
									if MoveAny:CanModify(bb) then bb:EnableMouse(false) end
								end

								ma_aef_setalpha[bb] = false
							end)
						end

						if MoveAny:GetEleOption("MAArenaEnemyFrames", "Hide", false, "Hide8") then
							bb:SetAlpha(0)
							if MoveAny:CanModify(bb) then bb:EnableMouse(false) end
						end
					end
				end
			end

			if MoveAny:DEBUG() then
				hooksecurefunc(arenaFrames, "Hide", function(sel)
					if ma_aef_hide[sel] or not MoveAny:CanModify(sel) then return end
					ma_aef_hide[sel] = true
					sel:Show()
					ma_aef_hide[sel] = false
				end)

				if MoveAny:CanModify(arenaFrames) then arenaFrames:Show() end
				for i = 1, 5 do
					local aef = _G["ArenaEnemyFrame" .. i]
					if aef then
						hooksecurefunc(aef, "Hide", function(sel)
							if ma_aef_hide[sel] or not MoveAny:CanModify(sel) then return end
							ma_aef_hide[sel] = true
							sel:Show()
							ma_aef_hide[sel] = false
						end)

						if MoveAny:CanModify(aef) then aef:Show() end
					end
				end
			end
		end
	end
end

function MoveAny:InitArenaPrepFrames()
	if MoveAny:IsEnabled("ARENAPREPFRAMES", false) and _G["Arena_LoadUI"] then
		if _G["ArenaPrepFrame" .. 1] == nil and _G["Arena_LoadUI"] then _G["Arena_LoadUI"]() end
		if ArenaPrepFrames then
			local prepFrames = ArenaPrepFrames
			if _G["ArenaPrepFrame" .. 1] then
				local sw, sh = _G["ArenaPrepFrame" .. 1]:GetSize()
				if MoveAny:CanAccessValues(sw, sh) and type(sw) == "number" and type(sh) == "number" and MoveAny:CanModify(prepFrames) then prepFrames:SetSize(sw, sh * 5 + 4 * 21) end
			end

			local MAArenaPrepFrames = _G["MAArenaPrepFrames"]
			if MAArenaPrepFrames == nil then
				MAArenaPrepFrames = CreateFrame("FRAME", "MAArenaPrepFrames", MoveAny:GetMainPanel())
				local pw, ph = prepFrames:GetSize()
				if MoveAny:CanAccessValues(pw, ph) and type(pw) == "number" and type(ph) == "number" then MAArenaPrepFrames:SetSize(pw, ph) end
				MAArenaPrepFrames:SetPoint("TOPRIGHT", MoveAny:GetMainPanel(), "TOPRIGHT", 100, 100)
			else
				MAArenaPrepFrames:Show()
			end

			MoveAny:SetPoint(prepFrames, "CENTER", MAArenaPrepFrames, "CENTER", 0, 0)
			if not ma_aef_hooked[prepFrames] then
				ma_aef_hooked[prepFrames] = true
				_G.hooksecurefunc(prepFrames, prepFrames.SetPointBase and "SetPointBase" or "SetPoint", function(sel)
					if not MoveAny:IsEnabled("ARENAPREPFRAMES", false) or ma_aef_setpoint[sel] or not MoveAny:CanModify(sel) then return end
					ma_aef_setpoint[sel] = true
					MoveAny:SetPoint(sel, "CENTER", MAArenaPrepFrames, "CENTER", 0, 0)
					ma_aef_setpoint[sel] = false
				end)
			end

			if not ma_aef_proxy_hooked[MAArenaPrepFrames] then
				ma_aef_proxy_hooked[MAArenaPrepFrames] = true
				_G.hooksecurefunc(MAArenaPrepFrames, "SetScale", function(sel, scale)
					if not MoveAny:IsEnabled("ARENAPREPFRAMES", false) then return end
					ApplyArenaScale(prepFrames, scale, "ArenaPrepFrames SetScale")
				end)

				_G.hooksecurefunc(MAArenaPrepFrames, "SetAlpha", function(sel, alpha)
					if not MoveAny:IsEnabled("ARENAPREPFRAMES", false) then return end
					prepFrames:SetAlpha(alpha)
				end)
			end

			if MoveAny:GetEleOption("MAArenaPrepFrames", "Hide", false, "Hide9") then
				for i = 1, 5 do
					local bb = _G["ArenaPrepFrame" .. i]
					if bb then
						if ma_setup[bb] == nil then
							ma_setup[bb] = true
							_G.hooksecurefunc(bb, "SetAlpha", function()
								if ma_aef_setalpha[bb] or not MoveAny:IsEnabled("ARENAPREPFRAMES", false) then return end
								ma_aef_setalpha[bb] = true
								if MoveAny:GetEleOption("MAArenaPrepFrames", "Hide", false, "Hide10") then
									bb:SetAlpha(0)
									if MoveAny:CanModify(bb) then bb:EnableMouse(false) end
								end

								ma_aef_setalpha[bb] = false
							end)
						end

						if MoveAny:GetEleOption("MAArenaPrepFrames", "Hide", false, "Hide11") then
							bb:SetAlpha(0)
							if MoveAny:CanModify(bb) then bb:EnableMouse(false) end
						end
					end
				end
			end

			if MoveAny:DEBUG() then
				hooksecurefunc(prepFrames, "Hide", function(sel)
					if ma_aef_hide[sel] or not MoveAny:CanModify(sel) then return end
					ma_aef_hide[sel] = true
					sel:Show()
					ma_aef_hide[sel] = false
				end)

				if MoveAny:CanModify(prepFrames) then prepFrames:Show() end
				for i = 1, 5 do
					local apf = _G["ArenaPrepFrame" .. i]
					if apf then
						hooksecurefunc(apf, "Hide", function(sel)
							if ma_aef_hide[sel] or not MoveAny:CanModify(sel) then return end
							ma_aef_hide[sel] = true
							sel:Show()
							ma_aef_hide[sel] = false
						end)

						if MoveAny:CanModify(apf) then apf:Show() end
					end
				end
			end
		end
	end
end
