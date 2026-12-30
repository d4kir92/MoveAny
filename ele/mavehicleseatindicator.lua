local _, MoveAny = ...
local hooksecurefunc = MoveAny.hooksecurefunc
local ma_vsisetpoint = setmetatable({}, {__mode = "k"})
local tries = 0
local vsiInitialized = false
function MoveAny:InitMAVehicleSeatIndicator()
	if vsiInitialized or not MoveAny:IsEnabled("VEHICLESEATINDICATOR", false) then return end
	tries = tries + 1
	if VehicleSeatIndicator then
		vsiInitialized = true
		local MAVehicleSeatIndicator = _G["MAVehicleSeatIndicator"] or CreateFrame("Frame", "MAVehicleSeatIndicator", MoveAny:GetMainPanel())
		MAVehicleSeatIndicator:SetSize(100, 100)
		MAVehicleSeatIndicator:SetPoint("TOPRIGHT", MoveAny:GetMainPanel(), "TOPRIGHT", -300, -300)
		hooksecurefunc(MAVehicleSeatIndicator, "SetPoint", function(sel, ...)
			if ma_vsisetpoint[sel] then return end
			ma_vsisetpoint[sel] = true
			sel:SetMovable(true)
			if sel.SetUserPlaced and sel:IsMovable() then sel:SetUserPlaced(false) end
			MoveAny:SetPoint(VehicleSeatIndicator, "CENTER", MAVehicleSeatIndicator, "CENTER", 0, 0)
			ma_vsisetpoint[sel] = false
		end)

		hooksecurefunc(MAVehicleSeatIndicator, "SetScale", function(sel, scale)
			if InCombatLockdown() and sel:IsProtected() then return false end
			if scale and type(scale) == "number" and MoveAny:CanModify(VehicleSeatIndicator) then (VehicleSeatIndicator.SetScaleBase or VehicleSeatIndicator.SetScale)(VehicleSeatIndicator, scale) end
		end)

		hooksecurefunc(MAVehicleSeatIndicator, "SetAlpha", function(sel, alpha) VehicleSeatIndicator:SetAlpha(alpha) end)
		hooksecurefunc(VehicleSeatIndicator, VehicleSeatIndicator.SetPointBase and "SetPointBase" or "SetPoint", function(sel, ...)
			if ma_vsisetpoint[sel] then return end
			ma_vsisetpoint[sel] = true
			if MoveAny:CanModify(sel) then
				sel:SetMovable(true)
				if sel.SetUserPlaced and sel:IsMovable() then sel:SetUserPlaced(false) end
			end
			MoveAny:SetPoint(sel, "CENTER", MAVehicleSeatIndicator, "CENTER", 0, 0)
			ma_vsisetpoint[sel] = false
		end)

		MoveAny:SetPoint(VehicleSeatIndicator, "CENTER", MAVehicleSeatIndicator, "CENTER", 0, 0)
	elseif tries < 10 then
		MoveAny:After(1, MoveAny.InitMAVehicleSeatIndicator, "InitMAVehicleSeatIndicator")
	end
end
