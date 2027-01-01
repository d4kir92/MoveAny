local _, MoveAny = ...
local ma_vsisetpoint = setmetatable({}, {__mode = "k"})
local tries = 0
local vsiHooked = false
function MoveAny:InitMAVehicleSeatIndicator()
	if not MoveAny:IsEnabled("VEHICLESEATINDICATOR", false) then return end
	tries = tries + 1
	if VehicleSeatIndicator then
		local MAVehicleSeatIndicator = _G["MAVehicleSeatIndicator"]
		if MAVehicleSeatIndicator == nil then
			MAVehicleSeatIndicator = CreateFrame("Frame", "MAVehicleSeatIndicator", MoveAny:GetMainPanel())
			MAVehicleSeatIndicator:SetSize(100, 100)
			MAVehicleSeatIndicator:SetPoint("TOPRIGHT", MoveAny:GetMainPanel(), "TOPRIGHT", -300, -300)
		else
			MAVehicleSeatIndicator:Show()
		end

		if not vsiHooked then
			vsiHooked = true
			_G.hooksecurefunc(MAVehicleSeatIndicator, "SetPoint", function(sel, ...)
				if ma_vsisetpoint[sel] or not MoveAny:IsEnabled("VEHICLESEATINDICATOR", false) then return end
				ma_vsisetpoint[sel] = true
				sel:SetMovable(true)
				if sel.SetUserPlaced and sel:IsMovable() then sel:SetUserPlaced(false) end
				MoveAny:SetPoint(VehicleSeatIndicator, "CENTER", MAVehicleSeatIndicator, "CENTER", 0, 0)
				ma_vsisetpoint[sel] = false
			end)

			_G.hooksecurefunc(MAVehicleSeatIndicator, "SetScale", function(sel, scale)
				if not MoveAny:IsEnabled("VEHICLESEATINDICATOR", false) then return end
				if not MoveAny:CanAccessValues(scale) or type(scale) ~= "number" or scale <= 0 then return end
				local function applyScale()
					if not MoveAny:IsEnabled("VEHICLESEATINDICATOR", false) or not MoveAny:CanModify(VehicleSeatIndicator) then return end
					(VehicleSeatIndicator.SetScaleBase or VehicleSeatIndicator.SetScale)(VehicleSeatIndicator, scale)
				end

				if MoveAny:CanModify(VehicleSeatIndicator) then
					applyScale()
				else
					MoveAny:SafeExec(VehicleSeatIndicator, applyScale, "VehicleSeatIndicator SetScale")
				end
			end)

			_G.hooksecurefunc(MAVehicleSeatIndicator, "SetAlpha", function(sel, alpha)
				if not MoveAny:IsEnabled("VEHICLESEATINDICATOR", false) then return end
				VehicleSeatIndicator:SetAlpha(alpha)
			end)

			_G.hooksecurefunc(VehicleSeatIndicator, VehicleSeatIndicator.SetPointBase and "SetPointBase" or "SetPoint", function(sel, ...)
				if ma_vsisetpoint[sel] or not MoveAny:IsEnabled("VEHICLESEATINDICATOR", false) then return end
				ma_vsisetpoint[sel] = true
				if MoveAny:CanModify(sel) then
					sel:SetMovable(true)
					if sel.SetUserPlaced and sel:IsMovable() then sel:SetUserPlaced(false) end
				end

				MoveAny:SetPoint(sel, "CENTER", MAVehicleSeatIndicator, "CENTER", 0, 0)
				ma_vsisetpoint[sel] = false
			end)
		end

		MoveAny:SetPoint(VehicleSeatIndicator, "CENTER", MAVehicleSeatIndicator, "CENTER", 0, 0)
	elseif tries < 10 then
		MoveAny:After(1, MoveAny.InitMAVehicleSeatIndicator, "InitMAVehicleSeatIndicator")
	end
end
