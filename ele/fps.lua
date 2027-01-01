local _, MoveAny = ...
local config_update = 1
local fpsGen = 0
function MoveAny:InitMAFPSFrame()
	if MoveAny:IsEnabled("MAFPSFrame", false) then
		local frame = _G["MAFPSFrame"]
		if frame == nil then
			frame = CreateFrame("Frame", "MAFPSFrame", MoveAny:GetMainPanel())
			frame:SetSize(100, 20)
			frame:SetPoint("TOPLEFT", MoveAny:GetMainPanel(), "TOPLEFT", 0, 0)
			frame.fps = frame:CreateFontString(nil, "BACKGROUND", "GameFontNormal")
			frame.fps:SetPoint("CENTER", frame, "CENTER", 0, 0)
			MoveAny:SetFontSize(frame.fps, 14, "THINOUTLINE")
		else
			frame:Show()
		end

		fpsGen = fpsGen + 1
		local myGen = fpsGen
		local function RunFPSThink()
			if myGen ~= fpsGen or not MoveAny:IsEnabled("MAFPSFrame", false) then return end
			frame.fps:SetText(format("|cff3FC7EBFPS|r: %4d", GetFramerate()))
			MoveAny:After(config_update, RunFPSThink, "FPSThink")
		end

		MoveAny.FPSThink = RunFPSThink
		RunFPSThink()
	end
end
