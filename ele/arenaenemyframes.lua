local _, MoveAny = ...
local hooksecurefunc = MoveAny.hooksecurefunc
local ma_aef_hide = setmetatable({}, {__mode = "k"})
local ma_setup = setmetatable({}, {__mode = "k"})
local ma_aef_setalpha = setmetatable({}, {__mode = "k"})
local ma_aef_setpoint = setmetatable({}, {__mode = "k"})
local ma_aef_hooked = setmetatable({}, {__mode = "k"})
function MoveAny:InitArenaEnemyFrames()
	if MoveAny:IsEnabled("ARENAENEMYFRAMES", false) and _G["Arena_LoadUI"] then
		if _G["ArenaEnemyFrame" .. 1] == nil and _G["Arena_LoadUI"] then _G["Arena_LoadUI"]() end
		if ArenaEnemyFrames then
			local arenaFrames = ArenaEnemyFrames
			if _G["ArenaEnemyFrame" .. 1] then
				local sw, sh = _G["ArenaEnemyFrame" .. 1]:GetSize()
				ArenaEnemyFrames:SetSize(sw, sh * 5 + 4 * 21)
			end

			local MAArenaEnemyFrames = CreateFrame("FRAME", "MAArenaEnemyFrames", MoveAny:GetMainPanel())
			MAArenaEnemyFrames:SetSize(arenaFrames:GetSize())
			MAArenaEnemyFrames:SetPoint("TOPRIGHT", MoveAny:GetMainPanel(), "TOPRIGHT", 100, 100)
			MoveAny:SetPoint(arenaFrames, "CENTER", MAArenaEnemyFrames, "CENTER", 0, 0)
			if not ma_aef_hooked[arenaFrames] then
				ma_aef_hooked[arenaFrames] = true
				hooksecurefunc(arenaFrames, arenaFrames.SetPointBase and "SetPointBase" or "SetPoint", function(sel)
					if ma_aef_setpoint[sel] or not MoveAny:CanModify(sel) then return end
					ma_aef_setpoint[sel] = true
					MoveAny:SetPoint(sel, "CENTER", MAArenaEnemyFrames, "CENTER", 0, 0)
					ma_aef_setpoint[sel] = false
				end)
			end

			hooksecurefunc(MAArenaEnemyFrames, "SetScale", function(sel, scale)
				if InCombatLockdown() and sel:IsProtected() then return false end
				if scale and type(scale) == "number" then arenaFrames:SetScale(scale) end
			end)

			hooksecurefunc(MAArenaEnemyFrames, "SetAlpha", function(sel, alpha) arenaFrames:SetAlpha(alpha) end)
			if MoveAny:GetEleOption("MAArenaEnemyFrames", "Hide", false, "Hide6") then
				for i = 1, 5 do
					local bb = _G["ArenaEnemyFrame" .. i]
					if bb then
						if ma_setup[bb] == nil then
							ma_setup[bb] = true
							hooksecurefunc(bb, "SetAlpha", function()
								if ma_aef_setalpha[bb] then return end
								ma_aef_setalpha[bb] = true
								if MoveAny:GetEleOption("MAArenaEnemyFrames", "Hide", false, "Hide7") then
									bb:SetAlpha(0)
									if not InCombatLockdown() then bb:EnableMouse(false) end
								end

								ma_aef_setalpha[bb] = false
							end)
						end

						if MoveAny:GetEleOption("MAArenaEnemyFrames", "Hide", false, "Hide8") then
							bb:SetAlpha(0)
							if not InCombatLockdown() then bb:EnableMouse(false) end
						end
					end
				end
			end

			if MoveAny:DEBUG() then
				hooksecurefunc(arenaFrames, "Hide", function(sel)
					if ma_aef_hide[sel] then return end
					ma_aef_hide[sel] = true
					sel:Show()
					ma_aef_hide[sel] = false
				end)

				arenaFrames:Show()
				for i = 1, 5 do
					hooksecurefunc(_G["ArenaEnemyFrame" .. i], "Hide", function(sel)
						if ma_aef_hide[sel] then return end
						ma_aef_hide[sel] = true
						sel:Show()
						ma_aef_hide[sel] = false
					end)

					_G["ArenaEnemyFrame" .. i]:Show()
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
				prepFrames:SetSize(sw, sh * 5 + 4 * 21)
			end

			local MAArenaPrepFrames = CreateFrame("FRAME", "MAArenaPrepFrames", MoveAny:GetMainPanel())
			MAArenaPrepFrames:SetSize(prepFrames:GetSize())
			MAArenaPrepFrames:SetPoint("TOPRIGHT", MoveAny:GetMainPanel(), "TOPRIGHT", 100, 100)
			MoveAny:SetPoint(prepFrames, "CENTER", MAArenaPrepFrames, "CENTER", 0, 0)
			if not ma_aef_hooked[prepFrames] then
				ma_aef_hooked[prepFrames] = true
				hooksecurefunc(prepFrames, prepFrames.SetPointBase and "SetPointBase" or "SetPoint", function(sel)
					if ma_aef_setpoint[sel] or not MoveAny:CanModify(sel) then return end
					ma_aef_setpoint[sel] = true
					MoveAny:SetPoint(sel, "CENTER", MAArenaPrepFrames, "CENTER", 0, 0)
					ma_aef_setpoint[sel] = false
				end)
			end

			hooksecurefunc(MAArenaPrepFrames, "SetScale", function(sel, scale)
				if InCombatLockdown() and sel:IsProtected() then return false end
				if scale and type(scale) == "number" then prepFrames:SetScale(scale) end
			end)

			hooksecurefunc(MAArenaPrepFrames, "SetAlpha", function(sel, alpha) prepFrames:SetAlpha(alpha) end)
			if MoveAny:GetEleOption("MAArenaPrepFrames", "Hide", false, "Hide9") then
				for i = 1, 5 do
					local bb = _G["ArenaPrepFrame" .. i]
					if bb then
						if ma_setup[bb] == nil then
							ma_setup[bb] = true
							hooksecurefunc(bb, "SetAlpha", function()
								if ma_aef_setalpha[bb] then return end
								ma_aef_setalpha[bb] = true
								if MoveAny:GetEleOption("MAArenaPrepFrames", "Hide", false, "Hide10") then
									bb:SetAlpha(0)
									if not InCombatLockdown() then bb:EnableMouse(false) end
								end

								ma_aef_setalpha[bb] = false
							end)
						end

						if MoveAny:GetEleOption("MAArenaPrepFrames", "Hide", false, "Hide11") then
							bb:SetAlpha(0)
							if not InCombatLockdown() then bb:EnableMouse(false) end
						end
					end
				end
			end

			if MoveAny:DEBUG() then
				hooksecurefunc(prepFrames, "Hide", function(sel)
					if ma_aef_hide[sel] then return end
					ma_aef_hide[sel] = true
					sel:Show()
					ma_aef_hide[sel] = false
				end)

				prepFrames:Show()
				for i = 1, 5 do
					hooksecurefunc(_G["ArenaPrepFrame" .. i], "Hide", function(sel)
						if ma_aef_hide[sel] then return end
						ma_aef_hide[sel] = true
						sel:Show()
						ma_aef_hide[sel] = false
					end)

					_G["ArenaPrepFrame" .. i]:Show()
				end
			end
		end
	end
end
