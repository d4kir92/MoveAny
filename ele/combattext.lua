local _, MoveAny = ...
local hookedCombatText = false
local hookedCombatTextFrame = false
local shiftGroup = nil
local shiftAnim = nil
local shiftX, shiftY = nil, nil
function MoveAny:ResetMACombatText()
	if shiftGroup then shiftGroup:Stop() end
	shiftX, shiftY = nil, nil
end

function MoveAny:UpdateMACombatText()
	if not MoveAny:IsEnabled("MACombatText", false) then
		MoveAny:ResetMACombatText()
		return
	end

	local frame = MACombatText
	if shiftGroup == nil or frame == nil or CombatText == nil or CombatText.textLocations == nil then return end
	local startX = CombatText.textLocations.startX or 0
	local startY = CombatText.textLocations.startY
	local cx, cy = frame:GetCenter()
	local wcx = WorldFrame:GetCenter()
	local wbottom = WorldFrame:GetBottom()
	local k = CombatText:GetEffectiveScale()
	local fScale = frame:GetEffectiveScale()
	local wfScale = WorldFrame:GetEffectiveScale()
	if startY == nil or cx == nil or cy == nil or wcx == nil or wbottom == nil then return end
	if MoveAny.CanAccessValues and not MoveAny:CanAccessValues(cx, cy, wcx, wbottom, startX, startY, k, fScale, wfScale) then return end
	if issecretvalue and (issecretvalue(cx) or issecretvalue(cy) or issecretvalue(wcx) or issecretvalue(wbottom) or issecretvalue(startX) or issecretvalue(startY) or issecretvalue(k) or issecretvalue(fScale) or issecretvalue(wfScale)) then return end
	if type(k) ~= "number" or k <= 0 or type(fScale) ~= "number" or type(wfScale) ~= "number" then return end
	local mScale = fScale / k
	local wScale = wfScale / k
	local dx = cx * mScale - wcx * wScale - startX
	local dy = cy * mScale - wbottom * wScale - startY
	if dx == shiftX and dy == shiftY and shiftGroup:IsPlaying() then return end
	shiftX = dx
	shiftY = dy
	shiftGroup:Stop()
	shiftAnim:SetOffset(dx, dy)
	shiftGroup:Play()
end

function MoveAny:HookMACombatText()
	if hookedCombatText or CombatText == nil or CombatText.UpdateDisplayedMessages == nil then return false end
	hookedCombatText = true
	shiftGroup = CombatText:CreateAnimationGroup()
	shiftAnim = shiftGroup:CreateAnimation("Translation")
	shiftAnim:SetDuration(0.001)
	shiftAnim:SetEndDelay(100000000)
	shiftGroup:SetScript("OnFinished", function() MoveAny:UpdateMACombatText() end)
	CombatText:HookScript("OnShow", function() MoveAny:UpdateMACombatText() end)
	_G.hooksecurefunc(CombatText, "UpdateDisplayedMessages", function() MoveAny:UpdateMACombatText() end)
	MoveAny:UpdateMACombatText()

	return true
end

function MoveAny:InitMACombatText()
	if not MoveAny:IsEnabled("MACombatText", false) then return end
	local frame = _G["MACombatText"]
	if frame == nil then
		frame = CreateFrame("Frame", "MACombatText", MoveAny:GetMainPanel())
		frame:SetSize(50, 50)
		frame:SetPoint("CENTER", MoveAny:GetMainPanel(), "CENTER", 0, 0)
	else
		frame:Show()
	end

	if not hookedCombatTextFrame then
		hookedCombatTextFrame = true
		_G.hooksecurefunc(frame, "SetPoint", function() MoveAny:UpdateMACombatText() end)
		_G.hooksecurefunc(frame, "SetScale", function() MoveAny:UpdateMACombatText() end)
	end

	if not MoveAny:HookMACombatText() then
		local f = CreateFrame("Frame")
		MoveAny:RegisterEvent(f, "ADDON_LOADED")
		f:SetScript("OnEvent", function(sel, event, addonName)
			if addonName == "Blizzard_CombatText" and MoveAny:HookMACombatText() then sel:UnregisterAllEvents() end
		end)
	else
		MoveAny:UpdateMACombatText()
	end
end
