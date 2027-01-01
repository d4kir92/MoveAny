local _, MoveAny = ...
local clientVersion, _, _, clientToc = GetBuildInfo()
if type(clientVersion) ~= "string" or not string.find(clientVersion, "^3%.3%.") or (tonumber(clientToc) or 30300) >= 30400 then return end
MoveAny.IsWotLK335 = true
MoveAny.oldWow = true
local realG = _G
local compat = {}
compat.fallbackTexture = "Interface\\Icons\\INV_Misc_QuestionMark"
compat.texturePaths = {
	[132115] = "Interface\\Icons\\Ability_Druid_CatForm",
	[133633] = "Interface\\Icons\\INV_Misc_Bag_08",
	[134400] = "Interface\\Icons\\INV_Misc_QuestionMark",
	[135994] = "Interface\\Icons\\Trade_Engineering",
	[136430] = "Interface\\Minimap\\MiniMap-TrackingBorder",
}

compat.legacyTemplates = {
	["UIPanelScrollFrameTemplate"] = true,
	["UIPanelButtonTemplate"] = true,
	["UICheckButtonTemplate"] = true,
	["OptionsSliderTemplate"] = true,
	["InputBoxTemplate"] = true,
	["ActionBarButtonTemplate"] = true,
	["SecureActionButtonTemplate"] = true,
}

compat.extraMoveFrames = {"AudioOptionsFrame", "GuildInfoFrame", "GuildMemberDetailFrame", "GuildControlPopupFrame", "GuildRegistrarFrame", "PetitionFrame", "ArenaFrame", "ArenaRegistrarFrame", "LFDParentFrame", "LFRParentFrame", "LFDDungeonReadyDialog", "RaidInfoFrame", "CalendarViewEventFrame", "CalendarCreateEventFrame", "ColorPickerFrame", "TokenFramePopup", "GearManagerDialog", "MacroPopupFrame", "ReputationDetailFrame", "StaticPopup3", "StaticPopup4", "GMSurveyFrame", "BarberShopFrame"}
compat.disabledOptions = {}
compat.slashCommands = {}
compat.slashCount = 0
compat.nameCount = 0
compat.pendingForward = {}
compat.forwardedChildren = setmetatable({}, {__mode = "k"})
compat.skipForward = {
	["WorldMapFrame"] = true
}

function compat.Noop()
end

function compat.ReturnFalse()
	return false
end

function compat.Method(object, name)
	local meta = getmetatable(object)
	local index = meta and meta.__index
	if type(index) == "table" then return index[name] end

	return nil
end

function compat.ResolveTexture(texture)
	if type(texture) == "string" and string.find(texture, "^%d+$") then texture = tonumber(texture) end
	if type(texture) == "number" and texture > 1 then return compat.texturePaths[texture] or compat.fallbackTexture end

	return texture
end

function compat.MapFrameLevel(level)
	if level <= 40 then return level end
	if level >= 5000 then return 120 end

	return math.min(40 + math.floor((level - 40) / 40), 90)
end

function compat.MapDragLevel(level)
	return math.max(1, math.min(10 + math.floor((level - 120) / 3), 60))
end

function compat.SetFrameLevel(sel, level)
	local setLevel = compat.Method(sel, "SetFrameLevel")
	if type(level) ~= "number" then return setLevel(sel, level) end
	local actual = compat.dragLeveling and compat.MapDragLevel(level) or compat.MapFrameLevel(level)
	sel.maVirtualLevel = level
	sel.maActualLevel = actual
	setLevel(sel, actual)
	local bar = sel.titleBar
	if type(bar) == "table" and bar.SetFrameLevel then compat.Method(bar, "SetFrameLevel")(bar, actual + 10) end
end

function compat.GetFrameLevel(sel)
	local actual = compat.Method(sel, "GetFrameLevel")(sel)
	if sel.maVirtualLevel and actual == sel.maActualLevel then return sel.maVirtualLevel end

	return actual
end

function compat.SetTexture(sel, texture, ...)
	return compat.Method(sel, "SetTexture")(sel, compat.ResolveTexture(texture), ...)
end

function compat.CreateTexture(sel, ...)
	local texture = compat.Method(sel, "CreateTexture")(sel, ...)
	if texture then texture.SetTexture = compat.SetTexture end

	return texture
end

function compat.SafeSetPoint(sel, point, ...)
	if point == nil then return end

	return compat.Method(sel, "SetPoint")(sel, point, ...)
end

function compat.Prepare(frame, templates)
	if type(frame) ~= "table" or frame.maCompat335 then return frame end
	if type(templates) == "string" and string.find(templates, "Secure") then return frame end
	frame.maCompat335 = true
	frame.SetFrameLevel = compat.SetFrameLevel
	frame.GetFrameLevel = compat.GetFrameLevel
	if frame.CreateTexture then frame.CreateTexture = compat.CreateTexture end

	return frame
end

function compat.CleanTemplates(templates)
	if type(templates) ~= "string" or realG.BackdropTemplateMixin then return templates end
	local list = {}
	for part in string.gmatch(templates, "[^,%s]+") do
		if part ~= "BackdropTemplate" then list[#list + 1] = part end
	end

	if #list == 0 then return nil end

	return table.concat(list, ",")
end

function compat.CreateFrame(frameType, name, parent, templates, ...)
	templates = compat.CleanTemplates(templates)

	return compat.Prepare(realG.CreateFrame(frameType, name, parent, templates, ...), templates)
end

function compat.DoesTemplateExist(name)
	return compat.legacyTemplates[name] == true
end

function compat.xpcall(func, handler, ...)
	local count = select("#", ...)
	if count == 0 then return xpcall(func, handler) end
	local args = {...}

	return xpcall(function() return func(unpack(args, 1, count)) end, handler)
end

function compat.NextName()
	compat.nameCount = compat.nameCount + 1

	return "MoveAny335Frame" .. compat.nameCount
end

function compat.Pack(...)
	return {
		n = select("#", ...),
		...
	}
end

compat.env = setmetatable(
	{
		xpcall = compat.xpcall,
		CreateFrame = compat.CreateFrame,
		DoesTemplateExist = realG.DoesTemplateExist or compat.DoesTemplateExist,
		VERTICAL_MULTI_BAR_WIDTH = realG.VERTICAL_MULTI_BAR_WIDTH or 38,
		VERTICAL_MULTI_BAR_HORIZONTAL_SPACING = realG.VERTICAL_MULTI_BAR_HORIZONTAL_SPACING or 2,
		VERTICAL_MULTI_BAR_HEIGHT = realG.VERTICAL_MULTI_BAR_HEIGHT or 500,
	},
	{
		__index = realG,
		__newindex = realG
	}
)

compat.stanceSides = {
	["Left"] = true,
	["Middle"] = true,
	["Right"] = true
}

compat.stanceG = setmetatable(
	{},
	{
		__index = function(_, key)
			local value = realG[key]
			if value ~= nil or type(key) ~= "string" then return value end
			local suffix = string.match(key, "^StanceButton(.*)$")
			if suffix then return realG["ShapeshiftButton" .. suffix] end
			local side = string.match(key, "^StanceBar(%a+)$")
			if side and compat.stanceSides[side] then return realG["ShapeshiftBar" .. side] end

			return nil
		end,
		__newindex = realG
	}
)

compat.stanceEnv = setmetatable(
	{
		_G = compat.stanceG
	},
	{
		__index = compat.env,
		__newindex = realG
	}
)

function compat.MovePairs(tab)
	if type(tab) == "table" then
		if compat.moveFrames == nil and rawget(tab, "CharacterFrame") == "CharacterFrame" then
			compat.moveFrames = tab
			for _, name in ipairs(compat.extraMoveFrames) do
				if rawget(tab, name) == nil then rawset(tab, name, name) end
			end
		end

		if tab == compat.moveFrames then
			for name in next, tab do
				if type(name) == "string" and not compat.skipForward[name] then compat.pendingForward[name] = true end
			end
		end
	end

	return pairs(tab)
end

compat.moveEnv = setmetatable(
	{
		pairs = compat.MovePairs
	},
	{
		__index = compat.env,
		__newindex = realG
	}
)

compat.envFor = {
	["UpdateStanceBar"] = compat.stanceEnv,
	["SetupStanceBarAnchorButtons"] = compat.stanceEnv,
	["CustomBars"] = compat.stanceEnv,
	["UpdateMoveFrames"] = compat.moveEnv,
}

function compat.ForwardClicks(frame, parent, depth)
	local onDown, onUp = MoveAny:GetFrameMouseHandlers(frame)
	if not onDown or not onUp then return end
	for _, child in ipairs({parent:GetChildren()}) do
		if child and not compat.forwardedChildren[child] and child.GetObjectType and child:GetObjectType() == "Frame" then
			compat.forwardedChildren[child] = true
			if child:IsMouseEnabled() and child:GetScript("OnMouseDown") == nil and child:GetScript("OnMouseUp") == nil and child:GetScript("OnDragStart") == nil then
				child:HookScript("OnMouseDown", function(_, btn) onDown(frame, btn) end)
				child:HookScript("OnMouseUp", function(_, btn) onUp(frame, btn) end)
			end

			if depth < 2 then compat.ForwardClicks(frame, child, depth + 1) end
		end
	end
end

function compat.ForwardPendingFrames()
	if InCombatLockdown() then return end
	for name in pairs(compat.pendingForward) do
		local frame = MoveAny:GetFrameByName(name)
		local onDown, onUp = MoveAny:GetFrameMouseHandlers(frame)
		if frame and onDown and onUp then
			compat.pendingForward[name] = nil
			if not frame:IsMouseEnabled() then frame:EnableMouse(true) end
			compat.ForwardClicks(frame, frame, 1)
		end
	end
end

function compat.FindSlashHandler(command)
	local own = compat.slashCommands[command]
	if own then return own end
	for id, handler in pairs(SlashCmdList) do
		local i = 1
		local alias = realG["SLASH_" .. id .. i]
		while type(alias) == "string" do
			if string.lower(alias) == command then return handler end
			i = i + 1
			alias = realG["SLASH_" .. id .. i]
		end
	end

	return nil
end

function compat.RegisterSlash(command, handler)
	if compat.FindSlashHandler(command) then return end
	compat.slashCommands[command] = handler
	compat.slashCount = compat.slashCount + 1
	local id = "MOVEANY335_" .. compat.slashCount
	realG["SLASH_" .. id .. "1"] = command
	SlashCmdList[id] = handler
end

compat.overrides = {}
function compat.overrides.GetAddonIcon(original)
	return function(sel, ...) return compat.ResolveTexture(original(sel, ...) or 135994) end
end

function compat.overrides.SetIconTexture(original)
	return function(sel, texture, icon, noCrop) return original(sel, texture, compat.ResolveTexture(icon), noCrop) end
end

function compat.overrides.CreateMinimapButton(original)
	return function(sel, params)
		if type(params) == "table" and params.icon ~= nil then params.icon = compat.ResolveTexture(params.icon) end

		return original(sel, params)
	end
end

function compat.overrides.RaiseSizeGrip(original)
	return function(sel, sizeGrip, root)
		compat.Prepare(sizeGrip)

		return original(sel, sizeGrip, root)
	end
end

function compat.overrides.RegisterEvent(original)
	return function(sel, frame, event, unit)
		if realG.C_EventUtils == nil then return frame:RegisterEvent(event) end

		return original(sel, frame, event, unit)
	end
end

function compat.overrides.IsAddOnLoaded(original)
	return function(sel, ...) return original(sel, ...) and true or false end
end

function compat.overrides.CreateFrame(original)
	return function(sel, name, parent, templates)
		if name == nil and not (templates and sel:CheckTemplates(templates)) then name = compat.NextName() end

		return original(sel, name, parent, templates)
	end
end

function compat.overrides.CreateCheckButton(original)
	return function(sel, name, parent, templates)
		if templates and sel:CheckTemplates(templates) then return original(sel, name, parent, templates) end
		local checkButton = compat.Prepare(realG.CreateFrame("CheckButton", name, parent, "UICheckButtonTemplate"))
		local getChecked = checkButton.GetChecked
		checkButton.GetChecked = function(self) return getChecked(self) and true or false end

		return checkButton
	end
end

function compat.overrides.SetReloadAction()
	return function(sel, button, enabled)
		if not button or InCombatLockdown() then return false end
		button.maReload = enabled ~= false
		if not button.maReloadHooked then
			button.maReloadHooked = true
			button:HookScript("OnClick", function(self) if self.maReload and not InCombatLockdown() then ReloadUI() end end)
		end

		button:RegisterForClicks("LeftButtonUp")

		return true
	end
end

function compat.overrides.AddSlash()
	return function(sel, name, func)
		if type(name) ~= "string" or type(func) ~= "function" then return end
		compat.RegisterSlash("/" .. string.lower(name), function(args) return func(args or "") end)
	end
end

function compat.overrides.AddSlashAlias()
	return function(sel, name, target)
		if type(name) ~= "string" or type(target) ~= "string" then return end
		target = string.match(target, "^/?([^%s]+)$")
		if not target then return end
		target = string.lower(target)
		compat.RegisterSlash(
			"/" .. string.lower(name),
			function(args)
				local handler = compat.FindSlashHandler("/" .. target)
				if handler then return handler(args or "") end
				if target == "reload" or target == "reloadui" then return ReloadUI() end
			end
		)
	end
end

function compat.overrides.MoveParent(original)
	return function(sel, receive, from)
		if receive == nil or from == nil then return end

		return original(sel, receive, from)
	end
end

function compat.overrides.IsEnabled(original)
	return function(sel, element, ...)
		if compat.disabledOptions[element] then return false end

		return original(sel, element, ...)
	end
end

function compat.overrides.UpdateDragLevel(original)
	return function(sel, dragframe)
		for _, frame in pairs(sel:GetDragFrames()) do
			compat.Prepare(frame)
		end

		compat.Prepare(dragframe)
		compat.dragLeveling = true
		local ok, err = pcall(original, sel, dragframe)
		compat.dragLeveling = false
		if not ok then geterrorhandler()(err) end
	end
end

function compat.overrides.RegisterWidgetRaw(original)
	return function(sel, tab)
		local results = compat.Pack(original(sel, tab))
		local dragframe = type(tab) == "table" and tab.name and sel:GetDragFromName(tab.name)
		if dragframe and not InCombatLockdown() then
			compat.Prepare(dragframe)
			dragframe:EnableMouse(true)
			compat.Method(dragframe, "EnableKeyboard")(dragframe, false)
			dragframe.EnableKeyboard = compat.Noop
		end

		return unpack(results, 1, results.n)
	end
end

function compat.overrides.CreateUIWindow(original)
	return function(sel, ...)
		local win = original(sel, ...)
		if type(win) == "table" then
			compat.Prepare(win)
			if win.titleBar then compat.Method(win.titleBar, "SetFrameLevel")(win.titleBar, compat.Method(win, "GetFrameLevel")(win) + 10) end
		end

		return win
	end
end

function compat.overrides.InitMALock(original)
	return function(sel, ...)
		local results = compat.Pack(original(sel, ...))
		for i = 1, 6 do
			local hover = realG["Moveany_hover" .. i]
			if hover then hover.SetPoint = compat.SafeSetPoint end
		end

		return unpack(results, 1, results.n)
	end
end

function compat.overrides.UpdateMoveFrames(original)
	return function(sel, ...)
		local results = compat.Pack(original(sel, ...))
		compat.ForwardPendingFrames()

		return unpack(results, 1, results.n)
	end
end

function compat.overrides.CustomBars(original)
	return function(sel, ...)
		local results = compat.Pack(original(sel, ...))
		if not sel:IsEnabled("ACTIONBARS", false) then return unpack(results, 1, results.n) end
		local bonusBar = realG.BonusActionBarFrame
		if bonusBar and not compat.bonusBarHooked and not InCombatLockdown() then
			compat.bonusBarHooked = true
			bonusBar:SetParent(sel:GetHidden())
			hooksecurefunc(bonusBar, "SetParent", function(bar, parent) if parent ~= MoveAny:GetHidden() and not InCombatLockdown() then bar:SetParent(MoveAny:GetHidden()) end end)
		end

		return unpack(results, 1, results.n)
	end
end

function compat.overrides.InitActionBar1()
	return function(sel)
		local frame = realG.MAActionBar1
		if not frame then return end
		for i = 1, 12 do
			frame:SetFrameRef("ActionButton" .. i, realG["ActionButton" .. i])
		end

		frame:Execute([[
			buttons = newtable()
			for i = 1, 12 do
				buttons[i] = self:GetFrameRef("ActionButton" .. i)
			end
		]])
		frame:SetAttribute("_onstate-page", [[
			self:SetAttribute("actionpage", tonumber(newstate) or 1)
			for i = 1, 12 do
				local btn = buttons[i]
				if btn then btn:Show() end
			end
		]])
		local conditions = {"[bonusbar:5]11;"}
		for i = 6, 2, -1 do
			conditions[#conditions + 1] = "[bar:" .. i .. "]" .. i .. ";"
		end

		local _, class = UnitClass("player")
		if class == "DRUID" and sel:IsEnabled("CHANGEONCATSTEALTH", true) then conditions[#conditions + 1] = "[bonusbar:1,stealth]8;" end
		conditions[#conditions + 1] = "[bonusbar:4]10;[bonusbar:3]9;[bonusbar:2]8;[bonusbar:1]7;1"
		RegisterStateDriver(frame, "page", table.concat(conditions))
	end
end

setmetatable(
	MoveAny,
	{
		__newindex = function(tab, key, value)
			if type(value) == "function" then
				pcall(setfenv, value, compat.envFor[key] or compat.env)
				local override = compat.overrides[key]
				if override then value = override(value) end
			end

			rawset(tab, key, value)
		end
	}
)

if realG.GroupLootContainer == nil then compat.disabledOptions["GROUPLOOTCONTAINER"] = true end
if realG.CharacterNameText and realG.CharacterNameText.HookScript == nil then realG.CharacterNameText.HookScript = compat.Noop end
if RAID_CLASS_COLORS then
	for _, color in pairs(RAID_CLASS_COLORS) do
		if type(color) == "table" and color.colorStr == nil then color.colorStr = string.format("ff%02x%02x%02x", (color.r or 1) * 255, (color.g or 1) * 255, (color.b or 1) * 255) end
	end
end

if realG.GetClassColor == nil then
	realG.GetClassColor = function(class)
		local color = (realG.CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS or {})[class]
		if color then return color.r, color.g, color.b, color.colorStr end

		return 1, 1, 1, "ffffffff"
	end
end

if realG.C_Timer == nil then
	compat.timers = {}
	compat.dueTimers = {}
	compat.timerFrame = CreateFrame("Frame")
	compat.timerFrame:Hide()
	compat.timerFrame:SetScript(
		"OnUpdate",
		function(sel)
			local now = GetTime()
			local limit = #compat.timers
			local due = compat.dueTimers
			local dueCount = 0
			local index = 1
			while index <= limit do
				local timer = compat.timers[index]
				if timer.cancelled then
					table.remove(compat.timers, index)
					limit = limit - 1
				elseif timer.due <= now then
					if timer.remaining then timer.remaining = timer.remaining - 1 end
					if timer.repeating and not (timer.remaining and timer.remaining <= 0) then
						timer.due = now + timer.duration
						index = index + 1
					else
						timer.cancelled = true
						table.remove(compat.timers, index)
						limit = limit - 1
					end

					dueCount = dueCount + 1
					due[dueCount] = timer
				else
					index = index + 1
				end
			end

			for i = 1, dueCount do
				local timer = due[i]
				due[i] = nil
				local ok, err = pcall(timer.callback, timer.handle)
				if not ok then geterrorhandler()(err) end
			end

			if #compat.timers == 0 then sel:Hide() end
		end
	)

	compat.timerHandle = {}
	compat.timerHandle.__index = compat.timerHandle
	function compat.timerHandle:Cancel()
		self.timer.cancelled = true
	end

	function compat.timerHandle:IsCancelled()
		return self.timer.cancelled == true
	end

	function compat.AddTimer(duration, callback, repeating, iterations)
		duration = math.max(tonumber(duration) or 0, 0)
		local timer = {
			due = GetTime() + duration,
			duration = duration,
			callback = callback,
			repeating = repeating,
			remaining = iterations
		}

		timer.handle = setmetatable(
			{
				timer = timer
			}, compat.timerHandle
		)

		compat.timers[#compat.timers + 1] = timer
		compat.timerFrame:Show()

		return timer.handle
	end

	realG.C_Timer = {
		After = function(duration, callback)
			compat.AddTimer(duration, callback, false)
		end,
		NewTimer = function(duration, callback) return compat.AddTimer(duration, callback, false) end,
		NewTicker = function(duration, callback, iterations) return compat.AddTimer(duration, callback, true, iterations) end,
	}
end

compat.frameMethods = {
	SetShown = function(sel, shown)
		if shown then
			sel:Show()
		else
			sel:Hide()
		end
	end,
	SetEnabled = function(sel, enabled)
		if enabled then
			if sel.Enable then sel:Enable() end
		elseif sel.Disable then
			sel:Disable()
		end
	end,
	RegisterUnitEvent = function(sel, event) return sel:RegisterEvent(event) end,
	SetResizeBounds = function(sel, minWidth, minHeight, maxWidth, maxHeight)
		if sel.SetMinResize and minWidth and minHeight then sel:SetMinResize(minWidth, minHeight) end
		if sel.SetMaxResize and maxWidth and maxHeight and maxWidth > 0 and maxHeight > 0 then sel:SetMaxResize(maxWidth, maxHeight) end
	end,
	GetResizeBounds = function(sel)
		local minWidth, minHeight, maxWidth, maxHeight
		if sel.GetMinResize then minWidth, minHeight = sel:GetMinResize() end
		if sel.GetMaxResize then maxWidth, maxHeight = sel:GetMaxResize() end

		return minWidth or 0, minHeight or 0, maxWidth or 0, maxHeight or 0
	end,
	IsForbidden = compat.ReturnFalse,
	IsAnchoringRestricted = compat.ReturnFalse,
	SetIgnoreParentAlpha = compat.Noop,
	SetIgnoreParentScale = compat.Noop,
	SetClipsChildren = compat.Noop,
	SetFixedFrameStrata = compat.Noop,
	SetFixedFrameLevel = compat.Noop,
	SetObeyStepOnDrag = compat.Noop,
	SetSnapToPixelGrid = compat.Noop,
	SetTexelSnappingBias = compat.Noop,
	SetPropagateKeyboardInput = compat.Noop,
	SetMotionScriptsWhileDisabled = compat.Noop,
}

compat.regionMethods = {
	SetShown = compat.frameMethods.SetShown,
	IsForbidden = compat.ReturnFalse,
	IsAnchoringRestricted = compat.ReturnFalse,
	SetIgnoreParentAlpha = compat.Noop,
	SetIgnoreParentScale = compat.Noop,
	SetSnapToPixelGrid = compat.Noop,
	SetTexelSnappingBias = compat.Noop,
	IsMouseEnabled = compat.ReturnFalse,
	EnableMouse = compat.Noop,
	SetScale = compat.Noop,
	GetScale = function() return 1 end,
	GetEffectiveScale = function(sel)
		local parent = sel:GetParent()
		if parent and parent.GetEffectiveScale then return parent:GetEffectiveScale() end

		return UIParent:GetEffectiveScale()
	end,
}

compat.textureMethods = {
	SetColorTexture = function(sel, r, g, b, a)
		sel:SetTexture(r or 1, g or 1, b or 1, a or 1)
	end,
	SetAtlas = function(sel)
		sel:SetTexture(nil)
	end,
	GetAtlas = function() return nil end,
}

for name, func in pairs(compat.regionMethods) do
	compat.textureMethods[name] = compat.textureMethods[name] or func
end

compat.alphaMethods = {
	SetFromAlpha = function(sel, from)
		sel.maFromAlpha = from
		if sel.maToAlpha then sel:SetChange(sel.maToAlpha - from) end
	end,
	SetToAlpha = function(sel, to)
		sel.maToAlpha = to
		sel:SetChange(to - (sel.maFromAlpha or 1))
	end,
	SetToFinalAlpha = compat.Noop,
	IsForbidden = compat.ReturnFalse,
}

function compat.FillMethods(object, methods)
	if object == nil then return end
	local meta = getmetatable(object)
	local index = meta and meta.__index
	if type(index) ~= "table" then return end
	for name, func in pairs(methods) do
		if index[name] == nil then index[name] = func end
	end
end

compat.probe = CreateFrame("Frame")
compat.probe:Hide()
for _, frameType in ipairs({"Frame", "Button", "CheckButton", "Slider", "EditBox", "ScrollFrame", "StatusBar", "Cooldown", "GameTooltip", "Model", "PlayerModel", "ColorSelect", "MessageFrame", "ScrollingMessageFrame", "SimpleHTML"}) do
	local ok, object = pcall(CreateFrame, frameType, nil, compat.probe)
	if ok and object then
		compat.FillMethods(object, compat.frameMethods)
		object:Hide()
	end
end

compat.FillMethods(realG.Minimap, compat.frameMethods)
compat.FillMethods(compat.probe:CreateTexture(), compat.textureMethods)
compat.FillMethods(compat.probe:CreateFontString(), compat.regionMethods)
compat.animationGroup = compat.probe:CreateAnimationGroup()
compat.FillMethods(
	compat.animationGroup,
	{
		IsForbidden = compat.ReturnFalse,
		SetToFinalAlpha = compat.Noop
	}
)

compat.alphaOk, compat.alphaAnimation = pcall(compat.animationGroup.CreateAnimation, compat.animationGroup, "Alpha")
if compat.alphaOk and compat.alphaAnimation then compat.FillMethods(compat.alphaAnimation, compat.alphaMethods) end
