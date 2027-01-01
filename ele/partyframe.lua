local _, MoveAny = ...
local TOOLTIP_PROXY_NAME = "MAPartyMemberBuffTooltip"
local tooltipHooksInstalled = false
local tooltipProxyHooksInstalled = false
local tooltipProxy = nil
local tooltipActive = false
local inTooltipSetPoint = false
local inTooltipSetScale = false
local inTooltipSetAlpha = false

local function IsPartyBuffTooltipHidden()
	return tooltipActive and MoveAny:GetEleOption(TOOLTIP_PROXY_NAME, "Hide", false) == true
end

local function SetPartyBuffTooltipMouse(enabled)
	if not PartyMemberBuffTooltip then return end
	if PartyMemberBuffTooltip.EnableMouse then PartyMemberBuffTooltip:EnableMouse(enabled) end
	if PartyMemberBuffTooltip.BuffContainer then
		MoveAny:ForeachChildren(PartyMemberBuffTooltip.BuffContainer, function(child)
			if child and child.EnableMouse then child:EnableMouse(enabled) end
		end, "PartyMemberBuffTooltip BuffContainer")
	end

	if PartyMemberBuffTooltip.DebuffContainer then
		MoveAny:ForeachChildren(PartyMemberBuffTooltip.DebuffContainer, function(child)
			if child and child.EnableMouse then child:EnableMouse(enabled) end
		end, "PartyMemberBuffTooltip DebuffContainer")
	end

	for i = 1, 16 do
		local b = _G["PartyMemberBuffTooltipBuff" .. i]
		if b and b.EnableMouse then b:EnableMouse(enabled) end
	end

	for i = 1, 8 do
		local d = _G["PartyMemberBuffTooltipDebuff" .. i]
		if d and d.EnableMouse then d:EnableMouse(enabled) end
	end
end

local function ApplyPartyBuffTooltipPosition()
	if not tooltipActive or not tooltipProxy or not PartyMemberBuffTooltip then return end
	if inTooltipSetPoint then return end
	inTooltipSetPoint = true
	local p1, _, p3 = tooltipProxy:GetPoint()
	p1 = p1 or "TOPLEFT"
	p3 = p3 or p1
	PartyMemberBuffTooltip:ClearAllPoints()
	PartyMemberBuffTooltip:SetPoint(p1, tooltipProxy, p3, 0, 0)
	inTooltipSetPoint = false
end

local function ApplyPartyBuffTooltipScale()
	if not tooltipActive or not tooltipProxy or not PartyMemberBuffTooltip then return end
	if inTooltipSetScale then return end
	local scale = tooltipProxy:GetScale()
	if not scale or scale <= 0 then return end
	inTooltipSetScale = true
	PartyMemberBuffTooltip:SetScale(scale)
	inTooltipSetScale = false
end

local function ApplyPartyBuffTooltipAlpha()
	if not tooltipActive or not tooltipProxy or not PartyMemberBuffTooltip then return end
	if inTooltipSetAlpha then return end
	local alpha = tooltipProxy:GetAlpha()
	inTooltipSetAlpha = true
	PartyMemberBuffTooltip:SetAlpha(alpha)
	if PartyMemberBuffTooltip.NineSlice then PartyMemberBuffTooltip.NineSlice:SetAlpha(alpha) end
	inTooltipSetAlpha = false
end

local function ApplyPartyBuffTooltipLayer()
	if not tooltipActive or not PartyMemberBuffTooltip then return end
	local strata, level = MoveAny:GetEleLayer(TOOLTIP_PROXY_NAME)
	if strata and strata ~= "" then
		PartyMemberBuffTooltip:SetFrameStrata(strata)
	else
		PartyMemberBuffTooltip:SetFrameStrata("TOOLTIP")
	end

	if level and level > 0 then PartyMemberBuffTooltip:SetFrameLevel(level) end
end

local function ApplyPartyBuffTooltipMouse()
	if not tooltipActive then return end
	local clickThrough = MoveAny:GetEleOption(TOOLTIP_PROXY_NAME, "ClickThrough", false) == true
	SetPartyBuffTooltipMouse(not clickThrough)
end

local function ApplyPartyBuffTooltipState()
	if not tooltipActive or not PartyMemberBuffTooltip then return end
	if IsPartyBuffTooltipHidden() then
		PartyMemberBuffTooltip:Hide()
		return
	end

	ApplyPartyBuffTooltipScale()
	ApplyPartyBuffTooltipAlpha()
	ApplyPartyBuffTooltipLayer()
	ApplyPartyBuffTooltipMouse()
	ApplyPartyBuffTooltipPosition()
end

local function IsScaledBuffTooltipOwner(frame)
	if type(frame) ~= "table" or (frame.IsForbidden and frame:IsForbidden()) or frame.GetEffectiveScale == nil then return false end
	if PartyFrame and frame.GetParent and frame:GetParent() == PartyFrame then return MoveAny:IsEnabled("PARTYFRAME", false) end
	if PetFrame and frame == PetFrame then return MoveAny:IsEnabled("MAPETFRAME", false) end
	local name = frame.GetName and frame:GetName()
	if type(name) == "string" and string.sub(name, 1, 16) == "PartyMemberFrame" then return MoveAny:IsEnabled("PARTYFRAME", false) end
	return false
end

function MoveAny:InitPartyMemberBuffTooltipHooks()
	if tooltipHooksInstalled or not PartyMemberBuffTooltip then return end
	tooltipHooksInstalled = true
	_G.hooksecurefunc(PartyMemberBuffTooltip, "SetPoint", function(sel, point, relativeTo, relativePoint, xOfs, yOfs)
		if inTooltipSetPoint then return end
		if tooltipActive then
			ApplyPartyBuffTooltipPosition()
			return
		end

		if not MoveAny:CanAccessValues(point, relativeTo, relativePoint, xOfs, yOfs) then return end
		if type(point) ~= "string" or type(relativePoint) ~= "string" or type(xOfs) ~= "number" or type(yOfs) ~= "number" then return end
		if not IsScaledBuffTooltipOwner(relativeTo) then return end
		local ownerScale = relativeTo:GetEffectiveScale()
		local ttScale = sel:GetEffectiveScale()
		if not MoveAny:CanAccessValues(ownerScale, ttScale) or not ownerScale or not ttScale or ownerScale <= 0 or ttScale <= 0 then return end
		local ratio = ownerScale / ttScale
		if math.abs(ratio - 1) <= 0.001 then return end
		inTooltipSetPoint = true
		sel:ClearAllPoints()
		sel:SetPoint(point, relativeTo, relativePoint, xOfs * ratio, yOfs * ratio)
		inTooltipSetPoint = false
	end)

	_G.hooksecurefunc(PartyMemberBuffTooltip, "SetScale", function()
		if tooltipActive and not inTooltipSetScale then ApplyPartyBuffTooltipScale() end
	end)

	_G.hooksecurefunc(PartyMemberBuffTooltip, "SetAlpha", function()
		if tooltipActive and not inTooltipSetAlpha then ApplyPartyBuffTooltipAlpha() end
	end)

	_G.hooksecurefunc(PartyMemberBuffTooltip, "Show", function(sel)
		if IsPartyBuffTooltipHidden() then sel:Hide() end
	end)

	if PartyMemberBuffTooltip.UpdateTooltip then
		_G.hooksecurefunc(PartyMemberBuffTooltip, "UpdateTooltip", function()
			if tooltipActive then ApplyPartyBuffTooltipState() end
		end)
	elseif type(PartyMemberBuffTooltip_Update) == "function" then
		_G.hooksecurefunc("PartyMemberBuffTooltip_Update", function()
			if tooltipActive then ApplyPartyBuffTooltipState() end
		end)
	end
end

function MoveAny:InitPartyMemberBuffTooltipMover()
	if not PartyMemberBuffTooltip then return false end
	if not MoveAny:IsEnabled("PARTYMEMBERBUFFTOOLTIP", false) then return false end
	MoveAny:InitPartyMemberBuffTooltipHooks()
	local proxy = _G[TOOLTIP_PROXY_NAME]
	if proxy == nil then
		proxy = CreateFrame("Frame", TOOLTIP_PROXY_NAME, MoveAny:GetMainPanel())
		proxy:SetSize(151, 49)
		proxy:SetPoint("TOPLEFT", MoveAny:GetMainPanel(), "TOPLEFT", 200, -150)
	end

	proxy:Show()
	tooltipProxy = proxy

	if not tooltipProxyHooksInstalled then
		tooltipProxyHooksInstalled = true
		_G.hooksecurefunc(proxy, "SetPoint", function()
			if tooltipActive and PartyMemberBuffTooltip:IsShown() then ApplyPartyBuffTooltipPosition() end
		end)

		_G.hooksecurefunc(proxy, "SetScale", function()
			if tooltipActive then ApplyPartyBuffTooltipScale() end
		end)

		_G.hooksecurefunc(proxy, "SetAlpha", function()
			if not tooltipActive then return end
			if IsPartyBuffTooltipHidden() then
				PartyMemberBuffTooltip:Hide()
			else
				ApplyPartyBuffTooltipAlpha()
			end
		end)

		_G.hooksecurefunc(proxy, "EnableMouse", function()
			if tooltipActive then ApplyPartyBuffTooltipMouse() end
		end)

		_G.hooksecurefunc(proxy, "SetFrameStrata", function()
			if tooltipActive then ApplyPartyBuffTooltipLayer() end
		end)

		_G.hooksecurefunc(proxy, "SetFrameLevel", function()
			if tooltipActive then ApplyPartyBuffTooltipLayer() end
		end)
	end

	tooltipActive = true
	MoveAny:RegisterWidget({
		["name"] = TOOLTIP_PROXY_NAME,
		["lstr"] = "LID_PARTYMEMBERBUFFTOOLTIP",
		["userplaced"] = true,
		["onRelease"] = function()
			tooltipActive = false
			if PartyMemberBuffTooltip then
				inTooltipSetScale = true
				PartyMemberBuffTooltip:SetScale(1)
				inTooltipSetScale = false
				inTooltipSetAlpha = true
				PartyMemberBuffTooltip:SetAlpha(1)
				if PartyMemberBuffTooltip.NineSlice then PartyMemberBuffTooltip.NineSlice:SetAlpha(1) end
				inTooltipSetAlpha = false
				PartyMemberBuffTooltip:SetFrameStrata("TOOLTIP")
				SetPartyBuffTooltipMouse(true)
			end
		end
	})

	ApplyPartyBuffTooltipState()
	return true
end

function MoveAny:InitPartyFrame()
	MoveAny:InitPartyMemberBuffTooltipHooks()
end

function MoveAny:IsRaidStylePartyFrames()
	if EditModeManagerFrame == nil or EditModeManagerFrame.UseRaidStylePartyFrames == nil then return false end
	local ok, res = pcall(EditModeManagerFrame.UseRaidStylePartyFrames, EditModeManagerFrame)
	return ok and res == true
end

function MoveAny:CanMovePartyMembers()
	return PartyFrame ~= nil and PartyFrame.PartyMemberFramePool ~= nil
end

local partyMemberMoversInitialized = false
local partyMemberProxies = {}
function MoveAny:InitPartyMemberMovers()
	if not MoveAny:CanMovePartyMembers() then return false end
	if not MoveAny:IsEnabled("PARTYMEMBERFRAMES", false) then return false end
	if MoveAny:IsRaidStylePartyFrames() then return false end
	local spacing = PartyFrame.spacing or 10
	for i = 1, 4 do
		local proxy = partyMemberProxies[i] or _G["MAPartyMemberFrame" .. i]
		if proxy == nil then
			proxy = CreateFrame("Frame", "MAPartyMemberFrame" .. i, MoveAny:GetMainPanel())
			proxy:SetSize(120, 53)
			proxy:SetPoint("TOPLEFT", PartyFrame, "TOPLEFT", 0, -(i - 1) * (53 + spacing))
		end

		partyMemberProxies[i] = proxy
	end

	if not partyMemberMoversInitialized then
		partyMemberMoversInitialized = true
		local busy = false
		local pending = false
		local function ApplyNow()
			for memberFrame in PartyFrame.PartyMemberFramePool:EnumerateActive() do
				local proxy = partyMemberProxies[memberFrame.layoutIndex]
				if proxy then
					local pScaleVal = proxy:GetScale()
					if MoveAny:CanAccessValues(pScaleVal) and type(pScaleVal) == "number" and pScaleVal > 0 then memberFrame:SetScale(pScaleVal) end
					memberFrame:SetAlpha(proxy:GetAlpha())
					memberFrame:ClearAllPoints()
					memberFrame:SetPoint("TOPLEFT", proxy, "TOPLEFT", 0, 0)
					local mEff, pEff = memberFrame:GetEffectiveScale(), proxy:GetEffectiveScale()
					local mw, mh = memberFrame:GetWidth(), memberFrame:GetHeight()
					local pw, ph = proxy:GetWidth(), proxy:GetHeight()
					if MoveAny:CanAccessValues(mEff, pEff, mw, mh, pw, ph) and type(mEff) == "number" and type(pEff) == "number" and pEff > 0 and type(mw) == "number" and type(mh) == "number" and type(pw) == "number" and type(ph) == "number" then
						local ratio = mEff / pEff
						local w = mw * ratio
						local h = mh * ratio
						if w > 0 and h > 0 and (math.abs(pw - w) > 0.5 or math.abs(ph - h) > 0.5) then proxy:SetSize(w, h) end
					end
				end
			end
		end

		local function Apply()
			if busy or not MoveAny:IsEnabled("PARTYMEMBERFRAMES", false) or MoveAny:IsRaidStylePartyFrames() then return end
			if InCombatLockdown() then
				pending = true
				return
			end

			pending = false
			busy = true
			pcall(ApplyNow)
			busy = false
		end

		for i, proxy in ipairs(partyMemberProxies) do
			_G.hooksecurefunc(proxy, "SetAlpha", function(sel, alpha)
				if not MoveAny:IsEnabled("PARTYMEMBERFRAMES", false) then return end
				for memberFrame in PartyFrame.PartyMemberFramePool:EnumerateActive() do
					if memberFrame.layoutIndex == i then memberFrame:SetAlpha(alpha) end
				end
			end)

			_G.hooksecurefunc(proxy, "SetScale", Apply)
		end

		_G.hooksecurefunc(PartyFrame, "Layout", Apply)
		_G.hooksecurefunc(PartyFrame, "InitializePartyMemberFrames", Apply)
		_G.hooksecurefunc(PartyFrame, "UpdatePartyFrames", Apply)
		local combatFrame = CreateFrame("Frame")
		MoveAny:RegisterEvent(combatFrame, "PLAYER_REGEN_ENABLED")
		combatFrame:SetScript("OnEvent", function() if pending then Apply() end end)
		MoveAny.ApplyPartyMemberMovers = Apply
	end

	if MoveAny.ApplyPartyMemberMovers then MoveAny.ApplyPartyMemberMovers() end
	for i = 1, 4 do
		MoveAny:RegisterWidget({
			["name"] = "MAPartyMemberFrame" .. i,
			["lstr"] = "LID_PARTYMEMBERFRAME",
			["lstri"] = i,
			["userplaced"] = true
		})
	end
	return true
end

function MoveAny:ShowPartyMembersTooltip(owner)
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	GameTooltip:AddLine(MoveAny:Trans("LID_PARTYMEMBERFRAMES"))
	if MoveAny:IsRaidStylePartyFrames() then
		local partyLabel = HUD_EDIT_MODE_PARTY_FRAMES_LABEL or MoveAny:Trans("LID_PARTYFRAME")
		local raidStyleLabel = HUD_EDIT_MODE_SETTING_UNIT_FRAME_RAID_STYLE_PARTY_FRAMES or "Use Raid-Style Party Frames"
		GameTooltip:AddLine(format(MoveAny:Trans("LID_PARTYMEMBERFRAMESRAIDSTYLE"), partyLabel, raidStyleLabel), 1, 0.3, 0.3, true)
	else
		GameTooltip:AddLine(MoveAny:Trans("LID_PARTYMEMBERFRAMESDESC"), 1, 1, 1, true)
	end

	GameTooltip:Show()
end

function MoveAny:SetupPartyMembersCheckBox(cb)
	if cb == nil then return end
	local function Update()
		local raidStyle = MoveAny:IsRaidStylePartyFrames()
		cb:SetEnabled(not raidStyle)
		if cb.Label then
			if raidStyle then
				cb.Label:SetAlpha(0.5)
			else
				cb.Label:SetAlpha(1)
			end
		end
	end

	local function OnEnter(sel)
		MoveAny:ShowPartyMembersTooltip(sel)
	end

	local function OnLeave()
		GameTooltip:Hide()
	end

	cb:SetMotionScriptsWhileDisabled(true)
	cb:SetScript("OnEnter", OnEnter)
	cb:SetScript("OnLeave", OnLeave)
	if cb.row then
		cb.row:SetMotionScriptsWhileDisabled(true)
		cb.row:SetScript("OnEnter", OnEnter)
		cb.row:SetScript("OnLeave", OnLeave)
	end

	if cb.holder then cb.holder:HookScript("OnShow", Update) end
	if EventRegistry and EventRegistry.RegisterCallback then EventRegistry:RegisterCallback("EditMode.Exit", Update, cb) end
	Update()
end
