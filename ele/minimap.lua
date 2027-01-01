local _, MoveAny = ...
local hooksecurefunc = MoveAny.hooksecurefunc
local ma_setalpha = {}
local ma_mm_show = {}
local buttonBag = {buttons = {}, hooked = {}, known = {}, failed = {}, external = {}, byName = {}, lines = {}, blizzard = {GarrisonLandingPageMinimapButton = true, ExpansionLandingPageMinimapButton = true, QueueStatusMinimapButton = true}}

function MoveAny:GetExternalMinimapButtonCollector()
	if MoveAny:IsAddOnLoaded("DaylightUI_InfoPanel") and type(_G.DaylightUI) == "table" then
		local dui = _G.DaylightUI
		if not dui.loggedIn then return "DaylightUI" end
		local api = dui.API
		if type(api) == "table" and type(api.IsModuleEnabled) == "function" and type(api.GetSetting) == "function" and api.IsModuleEnabled("InfoPanel") and api.GetSetting("InfoPanel", "map.enabled") ~= false and api.GetSetting("InfoPanel", "map.drawer") == true then return "DaylightUI" end
	end

	if _G["LeaPlusGlobalMinimapCombinedButtonFrame"] ~= nil or (MoveAny:IsAddOnLoaded("Leatrix_Plus") and type(_G.LeaPlusDB) == "table" and _G.LeaPlusDB["MinimapModder"] == "On" and _G.LeaPlusDB["MinimapButtonBag"] == "On") then return "Leatrix Plus" end
	if MoveAny:IsAddOnLoaded("MinimapButtonButton") or _G["MinimapButtonButton"] ~= nil then return "MinimapButtonButton" end
	if MoveAny:IsAddOnLoaded("MBB") or MoveAny:IsAddOnLoaded("MinimapButtonBag") or MoveAny:IsAddOnLoaded("MinimapButtonBag-Reborn") or MoveAny:IsAddOnLoaded("MinimapButtonBag_Reborn") or _G["MBB_MinimapButtonFrame"] ~= nil then return "MinimapButtonBag" end
	if MoveAny:IsAddOnLoaded("HidingBar") or _G["HidingBarAddon"] ~= nil then return "HidingBar" end
	if MoveAny:IsAddOnLoaded("MinimapButtonFrame") or _G["MinimapButtonFrame"] ~= nil then return "MinimapButtonFrame" end
	if _G["SquareMinimapButtonBar"] ~= nil then return "SquareMinimapButtons" end
	if _G["WTMinimapButtonBar"] ~= nil then return "ElvUI WindTools" end

	return nil
end

function MoveAny:IsMinimapButtonOwnedExternally(button)
	local parent = button and button:GetParent()

	return parent ~= nil and parent ~= buttonBag.menu and parent ~= Minimap and parent ~= MinimapBackdrop
end

function MoveAny:ScheduleMinimapButtonLayout()
	if buttonBag.layoutPending or not buttonBag.enabled then return end
	buttonBag.layoutPending = true
	C_Timer.After(0, function()
		buttonBag.layoutPending = false
		MoveAny:LayoutMinimapButtons()
	end)
end

function MoveAny:ReleaseExternalMinimapButton(button)
	buttonBag.buttons[button] = nil
	buttonBag.external[button] = true
	buttonBag.known[button] = nil
	local name = button and button:GetName()
	if name and buttonBag.byName[name] == button then buttonBag.byName[name] = nil end
	MoveAny:ScheduleMinimapButtonLayout()
end

function MoveAny:ShowMinimapButtonBagTooltip(owner)
	local collector = MoveAny:GetExternalMinimapButtonCollector()
	if collector == nil then return end
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	GameTooltip:AddLine(MoveAny:Trans("LID_MINIMAPBUTTONBAG"))
	GameTooltip:AddLine(format(MoveAny:Trans("LID_MINIMAPBUTTONBAGEXTERNAL"), collector), 1, 0.3, 0.3, true)
	GameTooltip:Show()
end

function MoveAny:SetupMinimapButtonBagCheckBox(cb)
	if cb == nil then return end
	local function Update()
		local blocked = MoveAny:GetExternalMinimapButtonCollector() ~= nil
		cb:SetEnabled(not blocked)
		if cb.Label then cb.Label:SetAlpha(blocked and 0.5 or 1) end
	end

	local function OnEnter(sel)
		MoveAny:ShowMinimapButtonBagTooltip(sel)
	end

	cb:SetMotionScriptsWhileDisabled(true)
	cb:SetScript("OnEnter", OnEnter)
	cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
	if cb.row then
		cb.row:SetMotionScriptsWhileDisabled(true)
		cb.row:SetScript("OnEnter", OnEnter)
		cb.row:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end

	if cb.holder then cb.holder:HookScript("OnShow", Update) end
	buttonBag.updateCheckbox = Update
	Update()
end

function MoveAny:GetMinimapButtonLabel(button)
	local name = button:GetName()
	if name:find("MinimapButton_D4Lib_LibDBIcon_", 1, true) == 1 then return (name:gsub("^MinimapButton_D4Lib_LibDBIcon_", "")) end
	if name:find("LibDBIcon10_", 1, true) == 1 then return (name:gsub("^LibDBIcon10_", "")) end
	return (name:gsub("MinimapButton$", ""))
end

function MoveAny:ShouldCollectMinimapButton(button)
	local choices = MATAB.minimapButtonBag and MATAB.minimapButtonBag.choices
	local choice = choices and choices[button:GetName()]
	if choice ~= nil then return choice end
	local label = MoveAny:GetMinimapButtonLabel(button):lower()
	return not label:find("bug", 1, true) and not label:find("lfg", 1, true)
end

function MoveAny:ReleaseMinimapButton(button)
	local state = buttonBag.buttons[button]
	if not state then return end
	buttonBag.buttons[button] = nil
	if button:GetParent() ~= buttonBag.menu then return end
	button:SetParent(state.parent)
	button:SetFrameStrata(state.strata)
	button:SetFrameLevel(state.level)
	if state.fixedStrata then button:SetFixedFrameStrata(true) end
	if state.fixedLevel then button:SetFixedFrameLevel(true) end
	button:SetScale(state.scale)
	button:ClearAllPoints()
	for _, point in ipairs(state.points) do
		button:SetPoint(unpack(point, 1, 5))
	end

	button:SetScript("OnDragStart", state.dragStart)
	button:SetScript("OnDragStop", state.dragStop)
	if button.D4Think then button.D4Think(true) end
end

function MoveAny:GetMinimapBagOrder()
	MATAB.minimapButtonBag.order = MATAB.minimapButtonBag.order or {}

	return MATAB.minimapButtonBag.order
end

function MoveAny:IsMinimapBagSeparator(key)
	return type(key) == "string" and key:find("MASEP:", 1, true) == 1
end

function MoveAny:IsMinimapBagKeyCollected(key)
	if MoveAny:IsMinimapBagSeparator(key) then return true end
	local button = buttonBag.byName[key]

	return button ~= nil and MoveAny:ShouldCollectMinimapButton(button)
end

function MoveAny:GetMinimapBagKeyLabel(key)
	if MoveAny:IsMinimapBagSeparator(key) then return MoveAny:Trans("LID_MINIMAPBUTTONBAGSEPARATOR") end
	local button = buttonBag.byName[key]

	return button and MoveAny:GetMinimapButtonLabel(button) or key
end

function MoveAny:FindMinimapBagKey(key)
	for i, entry in ipairs(MoveAny:GetMinimapBagOrder()) do
		if entry == key then return i end
	end
end

function MoveAny:SyncMinimapBagOrder()
	local order = MoveAny:GetMinimapBagOrder()
	local listed = {}
	for i = 1, #order do
		local key = order[i]
		if type(key) ~= "string" or listed[key] then
			order[i] = false
		else
			listed[key] = true
		end
	end

	for i = #order, 1, -1 do
		if order[i] == false then tremove(order, i) end
	end

	local missing = {}
	for button in pairs(buttonBag.known) do
		local name = button:GetName()
		if not listed[name] and MoveAny:ShouldCollectMinimapButton(button) then tinsert(missing, name) end
	end

	table.sort(missing, function(a, b) return a:lower() < b:lower() end)
	for _, name in ipairs(missing) do
		tinsert(order, name)
	end
end

function MoveAny:MoveMinimapBagEntry(key, collected, index)
	if InCombatLockdown() or not key then return end
	local order = MoveAny:GetMinimapBagOrder()
	local from = MoveAny:FindMinimapBagKey(key)
	if from then
		tremove(order, from)
		if index and index > from then index = index - 1 end
	end

	if not MoveAny:IsMinimapBagSeparator(key) then
		MATAB.minimapButtonBag.choices = MATAB.minimapButtonBag.choices or {}
		MATAB.minimapButtonBag.choices[key] = collected
	elseif not collected and buttonBag.selected == key then
		buttonBag.selected = nil
	end

	if collected and (index or MoveAny:IsMinimapBagSeparator(key)) then tinsert(order, math.max(1, math.min(index or #order + 1, #order + 1)), key) end
	MoveAny:CollectMinimapButtons()
end

function MoveAny:AddMinimapBagSeparator()
	if InCombatLockdown() then return end
	local db = MATAB.minimapButtonBag
	db.separatorId = (db.separatorId or 0) + 1
	local key = "MASEP:" .. db.separatorId
	local index = buttonBag.selected and MoveAny:IsMinimapBagKeyCollected(buttonBag.selected) and MoveAny:FindMinimapBagKey(buttonBag.selected)
	buttonBag.selected = key
	MoveAny:MoveMinimapBagEntry(key, true, index and index + 1)
end

function MoveAny:GetMinimapBagDropIndex(panel)
	local top = panel.content:GetTop()
	if not top then return #panel.entries + 1 end
	local _, y = GetCursorPosition()
	local pos = math.floor((top - y / panel.content:GetEffectiveScale()) / 28 + 0.5) + 1

	return math.max(1, math.min(#panel.entries + 1, pos))
end

function MoveAny:DropMinimapBagEntry(key)
	local window = buttonBag.settings
	local collectedPanel = window.panels[1]
	if collectedPanel:IsMouseOver() then
		local entries = collectedPanel.entries
		local pos = MoveAny:GetMinimapBagDropIndex(collectedPanel)
		local index
		if entries[pos] then
			index = MoveAny:FindMinimapBagKey(entries[pos])
		elseif entries[#entries] then
			index = (MoveAny:FindMinimapBagKey(entries[#entries]) or #MoveAny:GetMinimapBagOrder()) + 1
		end

		MoveAny:MoveMinimapBagEntry(key, true, index)
	elseif window.panels[2]:IsMouseOver() and MoveAny:IsMinimapBagKeyCollected(key) then
		MoveAny:MoveMinimapBagEntry(key, false)
	end
end

function MoveAny:CreateMinimapBagRow(panel, i)
	local window = buttonBag.settings
	local row = CreateFrame("Button", nil, panel.content)
	panel.rows[i] = row
	row:SetHeight(26)
	row:SetPoint("TOPLEFT", 0, -(i - 1) * 28)
	row:SetPoint("RIGHT", panel.content, "RIGHT")
	row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
	row.selection = row:CreateTexture(nil, "BACKGROUND")
	row.selection:SetAllPoints()
	row.selection:SetColorTexture(0.2, 0.5, 0.8, 0.4)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(20, 20)
	row.icon:SetPoint("LEFT", 4, 0)
	row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	row.label:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
	row.label:SetPoint("RIGHT", row, "RIGHT", -6, 0)
	row.label:SetJustifyH("LEFT")
	row.label:SetWordWrap(false)
	row.line = row:CreateTexture(nil, "ARTWORK")
	row.line:SetHeight(1)
	row.line:SetColorTexture(0.6, 0.6, 0.6, 1)
	row:RegisterForDrag("LeftButton")
	row:SetScript("OnClick", function(sel)
		buttonBag.selected = sel.key
		MoveAny:RefreshMinimapButtonSettings()
	end)
	row:SetScript("OnDragStart", function(sel)
		if InCombatLockdown() then return end
		buttonBag.dragging = sel.key
		window.ghost.label:SetText(MoveAny:GetMinimapBagKeyLabel(sel.key))
		window.ghost:Show()
	end)
	row:SetScript("OnDragStop", function()
		local dragged = buttonBag.dragging
		buttonBag.dragging = nil
		window.ghost:Hide()
		if dragged then MoveAny:DropMinimapBagEntry(dragged) end
		MoveAny:RefreshMinimapButtonSettings()
	end)
	row:SetScript("OnEnter", function(sel)
		GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
		GameTooltip:SetText(MoveAny:GetMinimapBagKeyLabel(sel.key))
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)

	return row
end

function MoveAny:MirrorMinimapButtonFlipBook(button, row)
	local source = button and (button.icon or button.Icon)
	if not source or not button.GetAnimationGroups then return end
	for _, group in ipairs({button:GetAnimationGroups()}) do
		for _, anim in ipairs({group:GetAnimations()}) do
			if anim:GetObjectType() == "FlipBook" and anim:GetTarget() == source then
				row.flipGroup = row.flipGroup or row:CreateAnimationGroup()
				row.flip = row.flip or row.flipGroup:CreateAnimation("FlipBook")
				row.flip:SetTarget(row.icon)
				row.flip:SetFlipBookRows(anim:GetFlipBookRows())
				row.flip:SetFlipBookColumns(anim:GetFlipBookColumns())
				row.flip:SetFlipBookFrames(anim:GetFlipBookFrames())
				row.flip:SetFlipBookFrameWidth(anim:GetFlipBookFrameWidth())
				row.flip:SetFlipBookFrameHeight(anim:GetFlipBookFrameHeight())
				row.flip:SetDuration(anim:GetDuration())
				row.flipGroup:SetLooping(group:GetLooping())
				row.flipGroup:Play()
				row.mirrorFlip = true

				return
			end
		end
	end
end

function MoveAny:SyncMinimapBagRowIcons()
	local window = buttonBag.settings
	for _, panel in ipairs(window.panels) do
		for _, row in ipairs(panel.rows) do
			local button = row:IsShown() and not row.mirrorFlip and buttonBag.byName[row.key]
			local source = button and (button.icon or button.Icon)
			if source and source.GetTexCoord and not (source.GetAtlas and source:GetAtlas()) then row.icon:SetTexCoord(source:GetTexCoord()) end
		end
	end
end

function MoveAny:CreateMinimapBagButton(parent)
	local templates = {"MainMenuFrameButtonTemplate", "GameMenuButtonTemplate", "UIPanelButtonTemplate"}
	if GameMenuFrame and type(GameMenuFrame.buttonTemplate) == "string" then tinsert(templates, 1, GameMenuFrame.buttonTemplate) end
	for _, template in ipairs(templates) do
		if MoveAny:CheckTemplates(template) then
			local ok, button = pcall(CreateFrame, "Button", nil, parent, template)
			if ok and button then return button end
		end
	end

	return CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
end

function MoveAny:ApplyMinimapBagRowTheme(row, p)
	p = p or (buttonBag.settings and MoveAny.UI and MoveAny.UI:GetPalette(buttonBag.settings))
	if row.selection then
		local selCol = p and (p.cardSelected or p.accentSoft) or {0.2, 0.5, 0.8, 0.4}
		row.selection:SetColorTexture(unpack(selCol))
	end

	if MoveAny:IsMinimapBagSeparator(row.key) then
		if row.label then row.label:SetTextColor(unpack(p and p.muted or {0.6, 0.6, 0.6})) end
		if row.line then row.line:SetColorTexture(unpack(p and (p.sectionLine or p.cardBorder) or {0.6, 0.6, 0.6, 1})) end
	else
		if row.label then row.label:SetTextColor(unpack(p and (p.text or p.labelText) or {1, 0.82, 0})) end
	end
end

function MoveAny:FillMinimapBagRow(row, key)
	row.key = key
	row.mirrorFlip = nil
	if row.flipGroup then row.flipGroup:Stop() end
	row.label:SetText(MoveAny:GetMinimapBagKeyLabel(key))
	if MoveAny:IsMinimapBagSeparator(key) then
		row.icon:Hide()
		row.line:ClearAllPoints()
		row.line:SetPoint("LEFT", row, "LEFT", 36 + row.label:GetStringWidth(), 0)
		row.line:SetPoint("RIGHT", row, "RIGHT", -6, 0)
		row.line:Show()
	else
		row.icon:Show()
		row.line:Hide()
		if not pcall(MoveAny.CopyMinimapButtonIcon, MoveAny, buttonBag.byName[key], row.icon) then row.icon:SetTexture(134400) end
		pcall(MoveAny.MirrorMinimapButtonFlipBook, MoveAny, buttonBag.byName[key], row)
	end

	MoveAny:ApplyMinimapBagRowTheme(row)
	row.selection:SetShown(buttonBag.selected == key)
	row:Show()
end

function MoveAny:RefreshMinimapButtonSettings()
	local window = buttonBag.settings
	if not window or not window:IsShown() or buttonBag.dragging then return end
	local lists = {{}, {}}
	for _, key in ipairs(MoveAny:GetMinimapBagOrder()) do
		local button = buttonBag.byName[key]
		if MoveAny:IsMinimapBagSeparator(key) or (button and buttonBag.known[button] and MoveAny:ShouldCollectMinimapButton(button)) then tinsert(lists[1], key) end
	end

	for button in pairs(buttonBag.known) do
		if not MoveAny:ShouldCollectMinimapButton(button) then tinsert(lists[2], button:GetName()) end
	end

	table.sort(lists[2], function(a, b) return MoveAny:GetMinimapBagKeyLabel(a):lower() < MoveAny:GetMinimapBagKeyLabel(b):lower() end)
	if window.titleBar and window.titleBar.Title then
		window.titleBar.Title:SetText(MoveAny:Trans("LID_MINIMAPBUTTONBAG"))
	elseif window.title then
		window.title:SetText(MoveAny:Trans("LID_MINIMAPBUTTONBAG"))
	end

	window.hint:SetText(MoveAny:Trans("LID_MINIMAPBUTTONBAGHINT"))
	window.addSeparator:SetText(MoveAny:Trans("LID_MINIMAPBUTTONBAGADDSEPARATOR"))
	window.removeSeparator:SetText(MoveAny:Trans("LID_MINIMAPBUTTONBAGREMOVESEPARATOR"))
	for side, list in ipairs(lists) do
		local panel = window.panels[side]
		panel.entries = list
		panel.title:SetText(MoveAny:Trans(side == 1 and "LID_MINIMAPBUTTONBAGCOLLECTED" or "LID_MINIMAPBUTTONBAGKEPT"))
		for _, row in ipairs(panel.rows) do
			row:Hide()
		end

		for i, key in ipairs(list) do
			MoveAny:FillMinimapBagRow(panel.rows[i] or MoveAny:CreateMinimapBagRow(panel, i), key)
		end

		panel.content:SetHeight(math.max(1, #list * 28))
		if panel.scrollBox then
			panel.scrollBox:FullUpdate(ScrollBoxConstants.UpdateImmediately)
		else
			panel.scroll:SetVerticalScroll(math.min(panel.scroll:GetVerticalScroll(), math.max(0, #list * 28 - panel.scroll:GetHeight())))
		end
	end

	local selected = buttonBag.selected
	local isSeparator = MoveAny:IsMinimapBagSeparator(selected)
	window.toMinimap:SetEnabled(selected ~= nil and not isSeparator and MoveAny:IsMinimapBagKeyCollected(selected))
	window.toBag:SetEnabled(selected ~= nil and not isSeparator and not MoveAny:IsMinimapBagKeyCollected(selected))
	window.removeSeparator:SetEnabled(isSeparator)
end

function MoveAny:CopyMinimapButtonIcon(button, target)
	local source = button.icon or button.Icon
	if not source or not source.GetTexture then
		target:SetTexture(134400)
		target:SetTexCoord(0, 1, 0, 1)
		target:SetVertexColor(1, 1, 1, 1)

		return
	end

	local atlas = source.GetAtlas and source:GetAtlas()
	if atlas then
		target:SetAtlas(atlas)
	else
		target:SetTexture(source:GetTexture() or 134400)
		target:SetTexCoord(source:GetTexCoord())
	end

	target:SetVertexColor(source:GetVertexColor())
	target:SetDesaturated(source:IsDesaturated() and true or false)
end

function MoveAny:CreateMinimapBagScroll(panel, scrollName)
	if ScrollUtil and ScrollUtil.InitScrollBoxWithScrollBar and CreateScrollBoxLinearView and ScrollBoxConstants and MoveAny:CheckTemplates("WowScrollBox, MinimalScrollBar") then
		panel.scrollBox = CreateFrame("Frame", nil, panel, "WowScrollBox")
		panel.scrollBox:SetPoint("TOPLEFT", 4, -4)
		panel.scrollBox:SetPoint("BOTTOMRIGHT", -22, 4)
		panel.scrollBar = CreateFrame("EventFrame", nil, panel, "MinimalScrollBar")
		panel.scrollBar:SetPoint("TOPLEFT", panel.scrollBox, "TOPRIGHT", 6, 0)
		panel.scrollBar:SetPoint("BOTTOMLEFT", panel.scrollBox, "BOTTOMRIGHT", 6, 0)
		panel.content = CreateFrame("Frame", nil, panel.scrollBox)
		panel.content.scrollable = true
		panel.content:SetSize(218, 1)
		panel.contentInset = 26
		local view = CreateScrollBoxLinearView()
		view:SetPanExtent(28)
		ScrollUtil.InitScrollBoxWithScrollBar(panel.scrollBox, panel.scrollBar, view)

		return
	end

	panel.scroll = CreateFrame("ScrollFrame", scrollName, panel, "UIPanelScrollFrameTemplate")
	panel.scroll:SetPoint("TOPLEFT", 4, -4)
	panel.scroll:SetPoint("BOTTOMRIGHT", -26, 4)
	panel.content = CreateFrame("Frame", nil, panel.scroll)
	panel.content:SetSize(218, 1)
	panel.contentInset = 30
	panel.scroll:SetScrollChild(panel.content)
end

function MoveAny:UpdateMinimapBagDropLine()
	local window = buttonBag.settings
	local panel = window.panels[1]
	if not buttonBag.dragging or not panel:IsMouseOver() or not panel.entries then
		window.dropLine:Hide()

		return
	end

	window.dropLine:ClearAllPoints()
	window.dropLine:SetPoint("TOPLEFT", panel.content, "TOPLEFT", 0, -(MoveAny:GetMinimapBagDropIndex(panel) - 1) * 28 + 1)
	window.dropLine:SetPoint("RIGHT", panel.content, "RIGHT")
	window.dropLine:Show()
end

function MoveAny:CreateMinimapBagResizeGrip(window)
	local db = MATAB.minimapButtonBag
	window:SetResizable(true)
	if window.SetResizeBounds then
		window:SetResizeBounds(520, 360)
	elseif window.SetMinResize then
		window:SetMinResize(520, 360)
	end

	if db.settingsWidth and db.settingsHeight then window:SetSize(math.max(520, db.settingsWidth), math.max(360, db.settingsHeight)) end
	local grip = CreateFrame("Button", nil, window)
	grip:SetSize(16, 16)
	grip:SetPoint("BOTTOMRIGHT", -2, 2)
	grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
	grip:SetScript("OnMouseDown", function() window:StartSizing("BOTTOMRIGHT") end)
	grip:SetScript("OnMouseUp", function()
		window:StopMovingOrSizing()
		db.settingsWidth = math.floor(window:GetWidth() + 0.5)
		db.settingsHeight = math.floor(window:GetHeight() + 0.5)
	end)
end

function MoveAny:ToggleMinimapButtonSettings()
	if InCombatLockdown() then return end
	if not buttonBag.settings then
		local db = MATAB.minimapButtonBag
		local initW = db.settingsWidth and math.max(520, db.settingsWidth) or 580
		local initH = db.settingsHeight and math.max(360, db.settingsHeight) or 460
		local window = MoveAny:CreateUIWindow({
			["name"] = "MAMinimapButtonSettings",
			["parent"] = UIParent,
			["pTab"] = {"CENTER"},
			["width"] = initW,
			["height"] = initH,
			["minWidth"] = 520,
			["minHeight"] = 360,
			["title"] = MoveAny:Trans("LID_MINIMAPBUTTONBAG"),
			["design"] = MoveAny.GetDesign and MoveAny:GetDesign() or nil,
			["sideTabs"] = false,
			["blizzOptions"] = false,
			["footerVersion"] = false,
			["languageButton"] = false,
			["showVersion"] = false,
			["onResize"] = function(w, h)
				db.settingsWidth = math.floor(w + 0.5)
				db.settingsHeight = math.floor(h + 0.5)
			end,
			["onClose"] = function(sel) sel:Hide() end,
		})

		buttonBag.settings = window
		window:SetFrameStrata("DIALOG")
		if window.content then window.content:Hide() end
		if window.scrollFrame then window.scrollFrame:Hide() end
		if window.scrollBar then window.scrollBar:Hide() end
		for _, suffix in ipairs({"ScrollBox", "ScrollBar", "Scroll"}) do
			local part = _G["MAMinimapButtonSettings" .. suffix]
			if part then part:Hide() end
		end

		window.hintFrame = CreateFrame("Frame", nil, window)
		window.hintFrame:SetAllPoints(window)
		window.hintFrame:SetFrameLevel(window:GetFrameLevel() + 10)
		window.hintFrame:EnableMouse(false)
		window.hint = window.hintFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		window.hint:SetPoint("BOTTOMLEFT", window.hintFrame, "BOTTOMLEFT", 16, 12)
		window.hint:SetPoint("BOTTOMRIGHT", window.hintFrame, "BOTTOMRIGHT", -28, 12)
		window.hint:SetJustifyH("CENTER")
		window.panels = {}
		for side = 1, 2 do
			local panel = CreateFrame("Frame", nil, window, "BackdropTemplate")
			window.panels[side] = panel
			if side == 1 then
				panel:SetPoint("TOPLEFT", window, "TOPLEFT", 14, -56)
				panel:SetPoint("BOTTOMRIGHT", window, "BOTTOM", -38, 74)
			else
				panel:SetPoint("TOPLEFT", window, "TOP", 38, -56)
				panel:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -14, 74)
			end

			panel:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1})
			panel:SetBackdropColor(0, 0, 0, 0.5)
			panel:SetBackdropBorderColor(0.35, 0.35, 0.35, 1)
			panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
			panel.title:SetPoint("BOTTOM", panel, "TOP", 0, 6)
			local scrollName = "MAMinimapButtonSettingsPanel" .. side .. "Scroll"
			MoveAny:CreateMinimapBagScroll(panel, scrollName)
			local bar = panel.scrollBar or (panel.scroll and (panel.scroll.ScrollBar or _G[scrollName .. "ScrollBar"]))
			if bar and window.SkinScrollBar then window:SkinScrollBar(bar) end
			panel.rows = {}
			panel:SetScript("OnSizeChanged", function(sel, width)
				sel.content:SetWidth(math.max(1, width - sel.contentInset))
				if sel.scrollBox then sel.scrollBox:FullUpdate(ScrollBoxConstants.UpdateImmediately) end
			end)
		end

		window.dropLine = window.panels[1].content:CreateTexture(nil, "OVERLAY")
		window.dropLine:SetHeight(2)
		window.dropLine:SetColorTexture(1, 0.82, 0, 1)
		window.dropLine:Hide()
		window.addSeparator = MoveAny:CreateMinimapBagButton(window)
		window.addSeparator:SetHeight(22)
		window.addSeparator:SetPoint("TOPLEFT", window.panels[1], "BOTTOMLEFT", 0, -8)
		window.addSeparator:SetPoint("RIGHT", window.panels[1], "CENTER", -2, 0)
		if window.SkinButton then window:SkinButton(window.addSeparator) end
		window.addSeparator:SetScript("OnClick", function() MoveAny:AddMinimapBagSeparator() end)
		window.removeSeparator = MoveAny:CreateMinimapBagButton(window)
		window.removeSeparator:SetHeight(22)
		window.removeSeparator:SetPoint("TOPRIGHT", window.panels[1], "BOTTOMRIGHT", 0, -8)
		window.removeSeparator:SetPoint("LEFT", window.panels[1], "CENTER", 2, 0)
		if window.SkinButton then window:SkinButton(window.removeSeparator) end
		window.removeSeparator:SetScript("OnClick", function()
			if MoveAny:IsMinimapBagSeparator(buttonBag.selected) then MoveAny:MoveMinimapBagEntry(buttonBag.selected, false) end
		end)

		window.toMinimap = MoveAny:CreateMinimapBagButton(window)
		window.toMinimap:SetSize(44, 28)
		window.toMinimap:SetPoint("CENTER", 0, 20)
		window.toMinimap:SetText(">")
		if window.SkinButton then window:SkinButton(window.toMinimap) end
		window.toMinimap:SetScript("OnClick", function() MoveAny:MoveMinimapBagEntry(buttonBag.selected, false) end)
		window.toBag = MoveAny:CreateMinimapBagButton(window)
		window.toBag:SetSize(44, 28)
		window.toBag:SetPoint("CENTER", 0, -20)
		window.toBag:SetText("<")
		if window.SkinButton then window:SkinButton(window.toBag) end
		window.toBag:SetScript("OnClick", function() MoveAny:MoveMinimapBagEntry(buttonBag.selected, true) end)
		local origApplyDesign = window.ApplyDesign
		function window:ApplyDesign()
			origApplyDesign(self)
			local p = MoveAny.UI and MoveAny.UI:GetPalette(self) or nil
			if not p then return end
			if self.hint and p.muted then self.hint:SetTextColor(unpack(p.muted)) end
			if self.dropLine and p.accent then self.dropLine:SetColorTexture(unpack(p.accent)) end
			for _, panel in ipairs(self.panels or {}) do
				if panel.SetBackdropColor and p.cardBg then panel:SetBackdropColor(unpack(p.cardBg)) end
				if panel.SetBackdropBorderColor and p.cardBorder then panel:SetBackdropBorderColor(unpack(p.cardBorder)) end
				if panel.title and (p.labelText or p.textActive) then panel.title:SetTextColor(unpack(p.labelText or p.textActive)) end
				for _, row in ipairs(panel.rows or {}) do
					MoveAny:ApplyMinimapBagRowTheme(row, p)
				end
			end
		end

		window:ApplyDesign()
		window.ghost = CreateFrame("Frame", nil, UIParent)
		window.ghost:SetFrameStrata("TOOLTIP")
		window.ghost:SetSize(220, 26)
		window.ghost.label = window.ghost:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		window.ghost.label:SetAllPoints()
		window.ghost.label:SetJustifyH("LEFT")
		window.ghost:SetScript("OnUpdate", function(sel)
			local x, y = GetCursorPosition()
			local scale = UIParent:GetEffectiveScale()
			sel:ClearAllPoints()
			sel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale + 12, y / scale)
			MoveAny:UpdateMinimapBagDropLine()
		end)
		window.ghost:SetScript("OnHide", function() window.dropLine:Hide() end)
		window.ghost:Hide()
		window:HookScript("OnHide", function()
			buttonBag.dragging = nil
			window.ghost:Hide()
			window:StopMovingOrSizing()
		end)
		window.iconTime = 0
		window:HookScript("OnUpdate", function(sel, elapsed)
			sel.iconTime = sel.iconTime + elapsed
			if sel.iconTime < 0.05 then return end
			sel.iconTime = 0
			MoveAny:SyncMinimapBagRowIcons()
		end)
		window:Hide()
	end

	buttonBag.menu:Hide()
	buttonBag.settings:SetShown(not buttonBag.settings:IsShown())
	MoveAny:CollectMinimapButtons()
end

function MoveAny:LayoutMinimapButtons()
	if buttonBag.updating or InCombatLockdown() or not buttonBag.enabled then return end
	if MoveAny:GetExternalMinimapButtonCollector() then
		MoveAny:UpdateMinimapButtonBag()

		return
	end

	buttonBag.updating = true
	pcall(MoveAny.ArrangeMinimapButtons, MoveAny)
	buttonBag.updating = false
end

function MoveAny:GetMinimapBagGroups()
	local groups, group = {}, {}
	for _, key in ipairs(MoveAny:GetMinimapBagOrder()) do
		if MoveAny:IsMinimapBagSeparator(key) then
			if #group > 0 then
				tinsert(groups, group)
				group = {}
			end
		else
			local button = buttonBag.byName[key]
			if button and buttonBag.buttons[button] and button:IsShown() then tinsert(group, button) end
		end
	end

	if #group > 0 then tinsert(groups, group) end

	return groups
end

function MoveAny:ShowMinimapBagLine(index, y)
	local menu = buttonBag.menu
	local line = buttonBag.lines[index]
	if not line then
		line = menu:CreateTexture(nil, "ARTWORK")
		line:SetHeight(1)
		line:SetColorTexture(0.35, 0.35, 0.35, 1)
		buttonBag.lines[index] = line
	end

	line:ClearAllPoints()
	line:SetPoint("TOPLEFT", menu, "TOPLEFT", 8, -y)
	line:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -8, -y)
	line:Show()
end

function MoveAny:ArrangeMinimapButtons()
	local y, columns, lineCount = 6, 1, 0
	for _, list in ipairs(MoveAny:GetMinimapBagGroups()) do
		local top = y > 6 and y + 9 or y
		local placed = 0
		for _, button in ipairs(list) do
			if pcall(MoveAny.PlaceMinimapButton, MoveAny, button, placed, top) then
				placed = placed + 1
			else
				MoveAny:DropMinimapButton(button)
			end
		end

		if placed > 0 then
			if top > y then
				lineCount = lineCount + 1
				MoveAny:ShowMinimapBagLine(lineCount, y + 4)
			end

			columns = math.max(columns, math.min(6, placed))
			y = top + math.ceil(placed / 6) * 36
		end
	end

	for i = lineCount + 1, #buttonBag.lines do
		buttonBag.lines[i]:Hide()
	end

	buttonBag.menu:SetSize(columns * 36 + 12, math.max(42, y) + 6)
end

function MoveAny:DropMinimapButton(button)
	buttonBag.failed[button] = true
	pcall(MoveAny.ReleaseMinimapButton, MoveAny, button)
	buttonBag.buttons[button] = nil
end

function MoveAny:PlaceMinimapButton(button, index, top)
	local state = buttonBag.buttons[button]
	button:SetParent(buttonBag.menu)
	button:SetFrameStrata(buttonBag.menu:GetFrameStrata())
	if button:GetFrameStrata() ~= buttonBag.menu:GetFrameStrata() and button.SetFixedFrameStrata then
		state.fixedStrata = true
		button:SetFixedFrameStrata(false)
		button:SetFrameStrata(buttonBag.menu:GetFrameStrata())
	end

	button:SetFrameLevel(buttonBag.menu:GetFrameLevel() + 2)
	if button:GetFrameLevel() ~= buttonBag.menu:GetFrameLevel() + 2 and button.SetFixedFrameLevel then
		state.fixedLevel = true
		button:SetFixedFrameLevel(false)
		button:SetFrameLevel(buttonBag.menu:GetFrameLevel() + 2)
	end

	button:SetScale(1)
	button:ClearAllPoints()
	button:SetPoint("CENTER", buttonBag.menu, "TOPRIGHT", -24 - (index % 6) * 36, -(top + 18) - math.floor(index / 6) * 36)
end

function MoveAny:IsMinimapBagCandidate(button)
	if button == buttonBag.toggle or buttonBag.buttons[button] or buttonBag.failed[button] or buttonBag.external[button] then return false end
	if button:IsForbidden() or button:IsProtected() or not button:IsObjectType("Button") then return false end
	local name = button:GetName()
	if name == nil or buttonBag.blizzard[name] then return false end
	return name:find("LibDBIcon10_", 1, true) == 1 or name:find("MinimapButton_D4Lib_LibDBIcon_", 1, true) == 1 or (name ~= "MinimapButton" and name:sub(-13) == "MinimapButton")
end

function MoveAny:CollectMinimapButton(button)
	if not MoveAny:IsMinimapBagCandidate(button) then return end
	buttonBag.known[button] = true
	buttonBag.byName[button:GetName()] = button
	if not MoveAny:ShouldCollectMinimapButton(button) then return end
	local state = {parent = button:GetParent(), scale = button:GetScale(), points = {}, dragStart = button:GetScript("OnDragStart"), dragStop = button:GetScript("OnDragStop")}
	state.strata = button:GetFrameStrata()
	state.level = button:GetFrameLevel()
	for i = 1, button:GetNumPoints() do
		tinsert(state.points, {button:GetPoint(i)})
	end

	buttonBag.buttons[button] = state
	local prevUpdating = buttonBag.updating
	buttonBag.updating = true
	local ok, err = pcall(button.SetParent, button, buttonBag.menu)
	buttonBag.updating = prevUpdating
	if not ok then error(err) end
	button:SetScript("OnDragStart", nil)
	button:SetScript("OnDragStop", nil)
	if not buttonBag.hooked[button] then
		buttonBag.hooked[button] = true
		local function Refresh()
			if buttonBag.updating or not buttonBag.buttons[button] then return end
			if MoveAny:GetExternalMinimapButtonCollector() then
				MoveAny:UpdateMinimapButtonBag()

				return
			end

			if MoveAny:IsMinimapButtonOwnedExternally(button) then
				MoveAny:ReleaseExternalMinimapButton(button)

				return
			end

			MoveAny:ScheduleMinimapButtonLayout()
		end

		hooksecurefunc(button, "SetPoint", Refresh)
		hooksecurefunc(button, "SetParent", Refresh)
		hooksecurefunc(button, "SetScale", Refresh)
		hooksecurefunc(button, "SetFrameStrata", Refresh)
		hooksecurefunc(button, "SetFrameLevel", Refresh)
		if button.SetFixedFrameStrata then hooksecurefunc(button, "SetFixedFrameStrata", Refresh) end
		if button.SetFixedFrameLevel then hooksecurefunc(button, "SetFixedFrameLevel", Refresh) end
		button:HookScript("OnShow", Refresh)
		button:HookScript("OnHide", Refresh)
	end
end

local function TryCollectMinimapButton(button)
	local before = buttonBag.buttons[button]
	if not pcall(MoveAny.CollectMinimapButton, MoveAny, button) then
		MoveAny:DropMinimapButton(button)
		if before then buttonBag.collectChanged = true end
	elseif not before and buttonBag.buttons[button] then
		buttonBag.collectChanged = true
	end
end

function MoveAny:CollectMinimapButtons(onlyIfChanged)
	if not buttonBag.enabled or InCombatLockdown() then return end
	if MoveAny:GetExternalMinimapButtonCollector() then
		MoveAny:UpdateMinimapButtonBag()

		return
	end

	buttonBag.collectChanged = false
	for button in pairs(buttonBag.buttons) do
		if MoveAny:IsMinimapButtonOwnedExternally(button) then
			MoveAny:ReleaseExternalMinimapButton(button)
			buttonBag.collectChanged = true
		else
			local ok, collect = pcall(MoveAny.ShouldCollectMinimapButton, MoveAny, button)
			if not ok or not collect then
				if not pcall(MoveAny.ReleaseMinimapButton, MoveAny, button) then MoveAny:DropMinimapButton(button) end
				buttonBag.collectChanged = true
			end
		end
	end

	MoveAny:ForeachChildren(Minimap, TryCollectMinimapButton, "CollectMinimapButtons")

	local curChildren = Minimap:GetNumChildren()
	local countChanged = curChildren ~= buttonBag.childCount
	buttonBag.childCount = curChildren
	if onlyIfChanged and not buttonBag.collectChanged and not countChanged then return end

	pcall(MoveAny.SyncMinimapBagOrder, MoveAny)
	MoveAny:LayoutMinimapButtons()
	pcall(MoveAny.RefreshMinimapButtonSettings, MoveAny)
end

function MoveAny:UpdateMinimapButtonBag()
	if buttonBag.updateCheckbox then buttonBag.updateCheckbox() end
	if InCombatLockdown() then return end
	local collector = MoveAny:GetExternalMinimapButtonCollector()
	local enabled = MoveAny:IsEnabled("MINIMAPBUTTONBAG", false) and collector == nil
	if not buttonBag.menu then
		if not enabled then return end
		local menu = CreateFrame("Frame", "MAMinimapButtonMenu", UIParent, "BackdropTemplate")
		buttonBag.menu = menu
		menu:SetFrameStrata("DIALOG")
		menu:SetClampedToScreen(true)
		menu:EnableMouse(true)
		menu:SetBackdrop({bgFile = "Interface\\ChatFrame\\ChatFrameBackground", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1, insets = {left = 1, right = 1, top = 1, bottom = 1}})
		menu:SetBackdropBorderColor(0.35, 0.35, 0.35, 1)
		menu:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
		menu:Hide()
		tinsert(UISpecialFrames, "MAMinimapButtonMenu")
		MATAB.minimapButtonBag = MATAB.minimapButtonBag or {minimapPos = 180}
		buttonBag.toggle = MoveAny:CreateMinimapButton({
			name = "MoveAnyButtonBag",
			icon = 133633,
			dbtab = MATAB.minimapButtonBag,
			dbkey = "",
			nobag = true,
			addoncomp = false,
			noalpha = true,
			vTT = {},
			vTTUpdate = function(_, tooltip)
				tooltip:AddLine(MoveAny:Trans("LID_MINIMAPBUTTONBAG"))
				tooltip:AddDoubleLine(MoveAny:Trans("LID_LEFTCLICK"), MoveAny:Trans("LID_MINIMAPBUTTONBAGTOGGLE"))
				tooltip:AddDoubleLine(MoveAny:Trans("LID_RIGHTCLICK"), MoveAny:Trans("LID_MINIMAPBUTTONBAGCONFIG"))
				return false
			end,
			funcL = function()
				if InCombatLockdown() then return end
				MoveAny:CollectMinimapButtons()
				menu:SetShown(not menu:IsShown())
			end,
			funcR = function() MoveAny:ToggleMinimapButtonSettings() end,
		})
		menu:SetPoint("TOPRIGHT", buttonBag.toggle, "BOTTOMLEFT", 0, -4)
	end

	buttonBag.enabled = enabled
	buttonBag.toggle:SetShown(enabled)
	if enabled then
		MoveAny:CollectMinimapButtons()
		if not buttonBag.watcher then
			buttonBag.watcher = CreateFrame("Frame")
			buttonBag.watcher.elapsed = 0
			buttonBag.watcher:SetScript("OnUpdate", function(sel, elapsed)
				sel.elapsed = sel.elapsed + (elapsed or 0)
				if sel.elapsed < 0.5 then return end
				sel.elapsed = 0
				if Minimap:GetNumChildren() ~= buttonBag.childCount then MoveAny:CollectMinimapButtons() end
			end)
		end

		buttonBag.watcher:Show()
		if not buttonBag.ticker then buttonBag.ticker = C_Timer.NewTicker(5, function() MoveAny:CollectMinimapButtons(true) end) end
	else
		buttonBag.layoutPending = false
		if buttonBag.watcher then buttonBag.watcher:Hide() end
		buttonBag.menu:Hide()
		if buttonBag.settings then buttonBag.settings:Hide() end
		if buttonBag.ticker then
			buttonBag.ticker:Cancel()
			buttonBag.ticker = nil
		end

		for button in pairs(buttonBag.buttons) do
			pcall(MoveAny.ReleaseMinimapButton, MoveAny, button)
		end

		wipe(buttonBag.buttons)
	end
end

function MoveAny:InitMinimapButtonBag()
	local function HookDaylightUI()
		if buttonBag.daylightHooked then return end
		local api = type(_G.DaylightUI) == "table" and _G.DaylightUI.API
		if type(api) ~= "table" or type(api.On) ~= "function" then return end
		buttonBag.daylightHooked = true
		api.On("Login", function() MoveAny:UpdateMinimapButtonBag() end, "MoveAny")
		api.On("SettingChanged", function(scope, path)
			if scope == "InfoPanel" and (path == "map.drawer" or path == "map.enabled") then MoveAny:UpdateMinimapButtonBag() end
		end, "MoveAny")
	end

	local events = CreateFrame("Frame")
	events:RegisterEvent("PLAYER_REGEN_ENABLED")
	events:RegisterEvent("PLAYER_REGEN_DISABLED")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:RegisterEvent("ADDON_LOADED")
	events:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_DISABLED" then
			if buttonBag.menu then buttonBag.menu:Hide() end
			if buttonBag.settings then buttonBag.settings:Hide() end
		elseif event == "ADDON_LOADED" then
			HookDaylightUI()
			local want = MoveAny:IsEnabled("MINIMAPBUTTONBAG", false) and MoveAny:GetExternalMinimapButtonCollector() == nil
			if buttonBag.enabled ~= want then MoveAny:UpdateMinimapButtonBag() elseif buttonBag.updateCheckbox then buttonBag.updateCheckbox() end
		else
			HookDaylightUI()
			MoveAny:UpdateMinimapButtonBag()
		end
	end)
	HookDaylightUI()
	MoveAny:UpdateMinimapButtonBag()
end

local minimapAlphaHooked = false
function MoveAny:InitMinimap()
	if not MoveAny:IsEnabled("MINIMAP", false) then return end
	if ElvUI then return end
	if MinimapToggleButton and MoveAny:CanModify(MinimapToggleButton) then MinimapToggleButton:SetParent(MoveAny:GetHidden()) end
	if MinimapBorderTop and MoveAny:CanModify(MinimapBorderTop) then MinimapBorderTop:SetParent(MoveAny:GetHidden()) end
	if not minimapAlphaHooked then
		minimapAlphaHooked = true
		_G.hooksecurefunc(Minimap, "SetAlpha", function(sel)
			if not MoveAny:IsEnabled("MINIMAP", false) then return end
			local alpha = MoveAny:GetMainPanel():GetAlpha()
			if alpha == 0 then
				if ma_setalpha[sel] then return end
				ma_setalpha[sel] = true
				Minimap:SetAlpha(0)
				ma_setalpha[sel] = false
			end
		end)

		if MinimapBackdrop then
			_G.hooksecurefunc(MinimapBackdrop, "SetAlpha", function(sel)
				if not MoveAny:IsEnabled("MINIMAP", false) then return end
				local alpha = MoveAny:GetMainPanel():GetAlpha()
				if alpha == 0 then
					if ma_setalpha[sel] then return end
					ma_setalpha[sel] = true
					MinimapBackdrop:SetAlpha(0)
					ma_setalpha[sel] = false
				end
			end)
		end
	end

	local debugMinimap = false
	local miniMapTab = {"MiniMapMailFrame", "GarrisonLandingPageMinimapButton", "QueueStatusMinimapButton", "MiniMapInstanceDifficulty", "MiniMapChallengeMode", "GuildInstanceDifficulty", "MiniMapLFGFrame", "MiniMapBattlefieldFrame", "MiniMapTracking"}
	if debugMinimap then
		for i, name in pairs(miniMapTab) do
			local btn = _G[name]
			if btn then
				hooksecurefunc(btn, "Hide", function(sel)
					if ma_mm_show[sel] then return end
					ma_mm_show[sel] = true
					sel:Show()
					ma_mm_show[sel] = false
				end)

				btn:Show()
			else
				MoveAny:MSG(tostring(name) .. " not found")
			end
		end
	end
end
