local _, D4 = ...
local UI = D4.UI
local WIDTH = 200
local ITEM = 20
local MAXVISIBLE = 12
local BARWIDTH = 20
local STEPPERPAD = 70
local STEPPERHEIGHT = 32
local CreateList

local function UseCustomPopup()
    return D4:IsGamepadUI() or (D4.IsForever ~= nil and D4:IsForever())
end

local function IndexOf(choices, value)
    for index, choice in ipairs(choices) do
        if choice.value == value then return index end
    end

    return nil
end

local function HasChoicePreview(choices)
    for _, choice in ipairs(choices) do
        if choice.texture ~= nil or choice.atlas ~= nil then return true end
    end

    return false
end

local function ApplyPreviewTexture(tex, choice)
    if tex == nil then return end
    if choice == nil or (choice.texture == nil and choice.atlas == nil) then
        tex:Hide()

        return
    end

    if choice.atlas ~= nil and C_Texture ~= nil and C_Texture.GetAtlasInfo ~= nil and C_Texture.GetAtlasInfo(choice.atlas) ~= nil then
        tex:SetAtlas(choice.atlas)
    elseif choice.texture ~= nil then
        tex:SetTexture(choice.texture)
    else
        tex:Hide()

        return
    end

    if choice.texCoord ~= nil and tex.SetTexCoord then
        tex:SetTexCoord(unpack(choice.texCoord))
    elseif tex.SetTexCoord then
        tex:SetTexCoord(0, 1, 0, 1)
    end

    local c = choice.textureColor
    if c ~= nil then
        tex:SetVertexColor(c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1)
    else
        tex:SetVertexColor(1, 1, 1, 1)
    end

    tex:Show()
end

local function StylePreviewFont(fs)
    if fs == nil then return end
    if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
    if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 1) end
end

local function InitMenuPreviewButton(btn, choice)
    if btn == nil or btn.AttachTexture == nil then return end
    local preview = btn:AttachTexture()
    preview:SetDrawLayer("BACKGROUND", 0)
    if btn.leftTexture1 then
        preview:SetPoint("LEFT", btn.leftTexture1, "RIGHT", 2, 0)
    else
        preview:SetPoint("LEFT", btn, "LEFT", 2, 0)
    end

    preview:SetPoint("TOP", btn, "TOP", 0, -2)
    preview:SetPoint("BOTTOM", btn, "BOTTOM", 0, 2)
    preview:SetPoint("RIGHT", btn, "RIGHT", -2, 0)
    ApplyPreviewTexture(preview, choice)
    if btn.highlight and btn.highlight.SetDrawLayer then btn.highlight:SetDrawLayer("ARTWORK", 0) end
    if btn.fontString == nil then return end
    if btn.fontString.SetDrawLayer then btn.fontString:SetDrawLayer("OVERLAY", 2) end
    if btn.leftTexture1 then
        btn.fontString:ClearAllPoints()
        btn.fontString:SetPoint("LEFT", btn.leftTexture1, "RIGHT", 6, 0)
    end

    StylePreviewFont(btn.fontString)
end

local function AddMenuEntry(rootDescription, choice, i, getIndex, Pick, hasPreview)
    if hasPreview and rootDescription.CreateRadio then
        local entry = rootDescription:CreateRadio(
            UI:Text(choice.label),
            function() return getIndex() == i end,
            function() Pick(i) end
        )
        if entry and entry.AddInitializer then
            entry:AddInitializer(function(btn) InitMenuPreviewButton(btn, choice) end)
        end

        return
    end

    rootDescription:CreateButton(UI:Text(choice.label), function() Pick(i) end)
end

local function FindSteppers(control)
    local dec = control.DecrementButton
    local inc = control.IncrementButton
    if dec and inc then return dec, inc end
    local found = {}
    for _, child in ipairs({control:GetChildren()}) do
        if child ~= control.Dropdown and child.SetEnabled and child.GetObjectType and child:GetObjectType() == "Button" then tinsert(found, child) end
    end

    table.sort(found, function(a, b) return (a:GetLeft() or 0) < (b:GetLeft() or 0) end)

    return dec or found[1], inc or found[2]
end

local function StyleListItem(label, selected, hasPreview, p)
    if selected then
        if hasPreview or p.native then
            label:SetTextColor(1, 0.82, 0)
        else
            label:SetTextColor(unpack(p.accent))
        end

        return
    end

    if hasPreview or p.native then
        label:SetTextColor(1, 1, 1)
    else
        label:SetTextColor(unpack(p.text))
    end
end

local function CreateStepper(win, holder, name, tab, choices, width, Pick)
    local control = CreateFrame("Frame", name .. "Control", holder, "SettingsDropdownWithButtonsTemplate")
    control:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
    control:SetWidth(width + STEPPERPAD)
    if control.Dropdown then control.Dropdown:SetWidth(width) end
    local index = 1
    local enabled = true
    local hasPreview = HasChoicePreview(choices)
    local buttonPreview = nil
    if hasPreview and control.Dropdown then
        buttonPreview = control.Dropdown:CreateTexture(nil, "BORDER")
        buttonPreview.d4KeepTexture = true
        buttonPreview:SetPoint("TOPLEFT", control.Dropdown, "TOPLEFT", 4, -4)
        buttonPreview:SetPoint("BOTTOMRIGHT", control.Dropdown, "BOTTOMRIGHT", -24, 4)
        StylePreviewFont(control.Dropdown.Text)
    end

    local function SetLabel(text)
        local dropdown = control.Dropdown
        if dropdown == nil then return end
        if dropdown.SetDefaultText then dropdown:SetDefaultText(text) end
        if dropdown.Update then dropdown:Update() end
        if dropdown.SetText then dropdown:SetText(text) end
    end

    local dec, inc = FindSteppers(control)
    local setEnabled = {}
    local function Lock(button)
        if button == nil then return end
        setEnabled[button] = button.SetEnabled
        local nop = function() end
        button.SetEnabled = nop
        button.Enable = nop
        button.Disable = nop
    end

    Lock(dec)
    Lock(inc)
    local function UpdateSteppers()
        if dec then setEnabled[dec](dec, enabled and index > 1) end
        if inc then setEnabled[inc](inc, enabled and index < #choices) end
    end

    local function UpdateSteppersSoon()
        UpdateSteppers()
        if C_Timer then C_Timer.After(0, UpdateSteppers) end
    end

    if dec then
        dec:SetScript(
            "OnClick",
            function()
                UI:CloseDropdowns()
                if index > 1 then Pick(index - 1) end
            end
        )
    end

    if inc then
        inc:SetScript(
            "OnClick",
            function()
                UI:CloseDropdowns()
                if index < #choices then Pick(index + 1) end
            end
        )
    end

    control:HookScript("OnShow", UpdateSteppersSoon)
    if control.Dropdown and control.Dropdown.SetupMenu and not (D4.IsForever ~= nil and D4:IsForever()) then
        control.Dropdown:SetupMenu(
            function(dropdown, rootDescription)
                UpdateSteppersSoon()
                if hasPreview then
                    if rootDescription.SetMinimumWidth then rootDescription:SetMinimumWidth(math.max(width, 200)) end
                    local maxVis = tab.maxVisible or MAXVISIBLE
                    if #choices > maxVis and rootDescription.SetScrollMode then rootDescription:SetScrollMode(maxVis * (ITEM + 2)) end
                end

                if tab.label then rootDescription:CreateTitle(UI:Text(tab.label)) end
                local function GetIndex()
                    return index
                end

                for i, choice in ipairs(choices) do
                    AddMenuEntry(rootDescription, choice, i, GetIndex, Pick, hasPreview)
                end
            end
        )
    end

    local fallbackList, fallbackItems = nil, nil
    if control.Dropdown then
        local origOpenMenu = control.Dropdown.OpenMenu
        control.Dropdown.OpenMenu = function(sel, ...)
            if UseCustomPopup() then return end
            if origOpenMenu then return origOpenMenu(sel, ...) end
        end

        control.Dropdown:HookScript(
            "OnMouseDown",
            function(sel, button)
                if sel.IsEnabled ~= nil and not sel:IsEnabled() then return end
                if not UseCustomPopup() then return end
                if button ~= nil and button ~= "LeftButton" then return end
                if fallbackList == nil then
                    local list, content, itemWidth = CreateList(win, name .. "GP", sel, width, #choices, tab.maxVisible or MAXVISIBLE)
                    fallbackList = list
                    fallbackItems = {}
                    for i, choice in ipairs(choices) do
                        local item = CreateFrame("Button", name .. "GPItem" .. i, content)
                        fallbackItems[i] = item
                        item:SetSize(itemWidth, ITEM)
                        item:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(i - 1) * ITEM)
                        if hasPreview then
                            item.Preview = item:CreateTexture(nil, "BACKGROUND")
                            item.Preview:SetPoint("TOPLEFT", item, "TOPLEFT", 2, -2)
                            item.Preview:SetPoint("BOTTOMRIGHT", item, "BOTTOMRIGHT", -2, 2)
                            ApplyPreviewTexture(item.Preview, choice)
                        end

                        item.Label = item:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                        item.Label:SetPoint("LEFT", item, "LEFT", hasPreview and 6 or 4, 0)
                        item.Label:SetJustifyH("LEFT")
                        item.Label:SetText(UI:Text(choice.label))
                        if hasPreview then StylePreviewFont(item.Label) end
                        local highlight = item:CreateTexture(nil, "HIGHLIGHT")
                        highlight:SetAllPoints(item)
                        UI:SetSolidColor(highlight, 1, 1, 1, hasPreview and 0.25 or 0.15)
                        item:SetScript(
                            "OnClick",
                            function()
                                UI:CloseDropdowns()
                                Pick(i)
                            end
                        )
                    end
                end

                local wasShown = fallbackList:IsShown()
                UI:CloseDropdowns()
                if not wasShown then
                    local p = UI:GetPalette(win)
                    if fallbackList.ApplyTheme then fallbackList:ApplyTheme(p) end
                    for i, item in ipairs(fallbackItems) do
                        item.Label:SetText(UI:Text(choices[i].label))
                        StyleListItem(item.Label, i == index, hasPreview, p)
                    end

                    UI:OpenDropdown(fallbackList, sel)
                end
            end
        )
        holder:HookScript(
            "OnHide",
            function()
                if fallbackList ~= nil and UI.openList == fallbackList then UI:CloseDropdowns() end
            end
        )
    end

    if win.SkinDropdown then win:SkinDropdown(control, dec, inc) end

    local function SetIndex(newIndex)
        index = newIndex
        local choice = choices[index]
        if choice then SetLabel(UI:Text(choice.label)) end
        if buttonPreview then ApplyPreviewTexture(buttonPreview, choice) end
        UpdateSteppersSoon()
    end

    local function SetEnabled(value)
        enabled = value
        if not value and fallbackList ~= nil and UI.openList == fallbackList then UI:CloseDropdowns() end
        if control.Dropdown then control.Dropdown:SetEnabled(value) end
        if buttonPreview and buttonPreview.SetDesaturated then buttonPreview:SetDesaturated(not value) end
        UpdateSteppers()
    end

    return control, SetIndex, SetEnabled
end

CreateList = function(win, name, button, width, count, maxVisible)
    local visible = math.min(count, maxVisible)
    local list = CreateFrame("Frame", name .. "List", UIParent)
    list:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -2)
    list:SetSize(width, math.max(1, visible * ITEM + 4))
    list:SetFrameStrata("FULLSCREEN_DIALOG")
    list:SetClampedToScreen(true)
    list:EnableMouse(true)
    list:Hide()
    local bg = list:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(list)
    local roundBorder = UI:CreateRoundShape(list, "BACKGROUND", -8, UI.RADIUS.panel, list, 0)
    local roundBg = UI:CreateRoundShape(list, "BACKGROUND", -7, UI.RADIUS.panel - 1, list, 1)
    local function Edge(p1, p2, w, h)
        local t = list:CreateTexture(nil, "BORDER")
        t:SetPoint(p1, list, p1, 0, 0)
        t:SetPoint(p2, list, p2, 0, 0)
        if w then t:SetWidth(w) end
        if h then t:SetHeight(h) end

        return t
    end

    list.bg = bg
    list.roundBorder = roundBorder
    list.roundBg = roundBg
    list.edges = {
        Edge("TOPLEFT", "TOPRIGHT", nil, 1),
        Edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1),
        Edge("TOPLEFT", "BOTTOMLEFT", 1, nil),
        Edge("TOPRIGHT", "BOTTOMRIGHT", 1, nil),
    }
    function list:ApplyTheme(p)
        p = p or UI:GetPalette(win)
        local modern = p.native ~= true
        self.bg:SetShown(not modern)
        self.roundBorder:SetShown(modern)
        self.roundBg:SetShown(modern)
        for _, e in ipairs(self.edges) do
            e:SetShown(not modern)
            if not modern then UI:SetSolidColor(e, unpack(p.cardBorder or p.windowBorder)) end
        end

        if modern then
            self.roundBorder:Paint(p.cardBorder or p.windowBorder)
            self.roundBg:Paint(p.cardBg or p.windowBg)
        else
            UI:SetSolidColor(self.bg, 0.05, 0.05, 0.05, 0.95)
        end
    end

    list:ApplyTheme(UI:GetPalette(win))
    if count <= visible then
        local content = CreateFrame("Frame", name .. "Content", list)
        content:SetPoint("TOPLEFT", list, "TOPLEFT", 2, -2)
        content:SetSize(width - 4, math.max(1, count * ITEM))

        return list, content, width - 4
    end

    local template = nil
    if D4:CheckTemplates("UIPanelScrollFrameTemplate") then template = "UIPanelScrollFrameTemplate" end
    local scroll = CreateFrame("ScrollFrame", name .. "Scroll", list, template)
    scroll:SetPoint("TOPLEFT", list, "TOPLEFT", 2, -2)
    scroll:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", -BARWIDTH, 2)
    local itemWidth = width - 2 - BARWIDTH
    local content = CreateFrame("Frame", name .. "Content", scroll)
    content:SetSize(itemWidth, count * ITEM)
    scroll:SetScrollChild(content)
    if win.SkinScrollBar then
        local bar = scroll.ScrollBar or _G[name .. "ScrollScrollBar"]
        if bar then win:SkinScrollBar(bar) end
    end
    if template == nil then
        scroll:EnableMouseWheel(true)
        scroll:SetScript(
            "OnMouseWheel",
            function(sel, delta)
                local range = math.max(0, count * ITEM - visible * ITEM)
                local offset = math.min(range, math.max(0, sel:GetVerticalScroll() - delta * ITEM))
                sel:SetVerticalScroll(offset)
            end
        )
    end

    return list, content, itemWidth
end

local function CreateFallback(win, holder, name, tab, choices, width, Pick)
    local hasPreview = HasChoicePreview(choices)
    local selectedIndex = 1
    local button = D4:CreateButton(name .. "Button", holder)
    button:SetSize(width, UI.ROW)
    button:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
    local buttonPreview = nil
    if hasPreview then
        buttonPreview = button:CreateTexture(nil, "ARTWORK")
        buttonPreview.d4KeepTexture = true
        buttonPreview:SetPoint("TOPLEFT", button, "TOPLEFT", 4, -4)
        buttonPreview:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -4, 4)
        StylePreviewFont(button.GetFontString and button:GetFontString())
    end

    if win.SkinDropdown then win:SkinDropdown(button) end
    local list, content, itemWidth = CreateList(win, name, button, width, #choices, tab.maxVisible or MAXVISIBLE)
    local items = {}
    for index, choice in ipairs(choices) do
        local item = CreateFrame("Button", name .. "Item" .. index, content)
        items[index] = item
        item:SetSize(itemWidth, ITEM)
        item:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(index - 1) * ITEM)
        if hasPreview then
            item.Preview = item:CreateTexture(nil, "BACKGROUND")
            item.Preview:SetPoint("TOPLEFT", item, "TOPLEFT", 2, -2)
            item.Preview:SetPoint("BOTTOMRIGHT", item, "BOTTOMRIGHT", -2, 2)
            ApplyPreviewTexture(item.Preview, choice)
        end

        item.Label = item:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        item.Label:SetPoint("LEFT", item, "LEFT", hasPreview and 6 or 4, 0)
        item.Label:SetJustifyH("LEFT")
        item.Label:SetText(UI:Text(choice.label))
        if hasPreview then StylePreviewFont(item.Label) end
        local highlight = item:CreateTexture(nil, "HIGHLIGHT")
        highlight:SetAllPoints(item)
        UI:SetSolidColor(highlight, 1, 1, 1, hasPreview and 0.25 or 0.15)
        item:SetScript(
            "OnClick",
            function()
                UI:CloseDropdowns()
                Pick(index)
            end
        )
    end

    button:SetScript(
        "OnClick",
        function()
            local wasShown = list:IsShown()
            UI:CloseDropdowns()
            if not wasShown then
                local p = UI:GetPalette(win)
                if list.ApplyTheme then list:ApplyTheme(p) end
                for index, item in ipairs(items) do
                    item.Label:SetText(UI:Text(choices[index].label))
                    StyleListItem(item.Label, index == selectedIndex, hasPreview, p)
                end

                UI:OpenDropdown(list, button)
                list:SetFrameStrata("TOOLTIP")
                list:SetFrameLevel(math.max(200, (button:GetFrameLevel() or 0) + 30))
            end
        end
    )

    holder:SetScript(
        "OnHide",
        function()
            if UI.openList == list then UI:CloseDropdowns() end
        end
    )
    local function SetIndex(newIndex)
        selectedIndex = newIndex
        local choice = choices[newIndex]
        if choice then button:SetText(UI:Text(choice.label)) end
        if buttonPreview then ApplyPreviewTexture(buttonPreview, choice) end
    end

    local function SetEnabled(value)
        if not value and UI.openList == list then UI:CloseDropdowns() end
        button:SetEnabled(value)
        if buttonPreview and buttonPreview.SetDesaturated then buttonPreview:SetDesaturated(not value) end
    end

    return button, SetIndex, SetEnabled
end

function UI.WindowMixin:AddDropdown(tab)
    tab = tab or {}
    local win = self
    local name = UI:NextName(win, "Dropdown")
    local text = UI:Text(tab.label)
    local choices = tab.choices or {}
    local width = tab.width or WIDTH
    local holder = CreateFrame("Frame", name, win.content)
    holder:SetSize(math.max(1, win.contentWidth - 8), UI.ROW)
    local SetIndex = nil
    local SetControlEnabled = nil
    local function Pick(index)
        local choice = choices[index]
        if choice == nil then return end
        holder.value = choice.value
        SetIndex(index)
        if tab.func then tab.func(choice.value) end
    end

    local anchor = nil
    local height = UI.ROW
    if not D4:IsGamepadUI() and D4:CheckTemplates("SettingsDropdownWithButtonsTemplate") then
        anchor, SetIndex, SetControlEnabled = CreateStepper(win, holder, name, tab, choices, width, Pick)
        height = anchor:GetHeight()
        if height == nil or height <= 0 then height = STEPPERHEIGHT end
    else
        anchor, SetIndex, SetControlEnabled = CreateFallback(win, holder, name, tab, choices, width, Pick)
    end

    holder:SetHeight(height)
    holder.control = anchor
    holder.Label = holder:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    holder.Label:SetPoint("LEFT", anchor, "RIGHT", 8, 0)
    holder.Label:SetText(text)
    function holder:SetValue(newValue)
        local index = IndexOf(choices, newValue)
        if index == nil then return end
        holder.value = newValue
        SetIndex(index)
    end

    function holder:UpdateLabel()
        local newText = UI:Text(tab.label)
        holder.Label:SetText(newText)
        UI:SetLabel(holder.uiElement, newText)
        local index = IndexOf(choices, holder.value)
        if index then SetIndex(index) end
    end

    function holder:SetEnabled(value)
        value = value ~= false
        SetControlEnabled(value)
        if value then
            holder.Label:SetFontObject("GameFontNormal")
        else
            holder.Label:SetFontObject("GameFontDisable")
        end
    end

    local start = IndexOf(choices, tab.value)
    if start == nil and choices[1] then start = 1 end
    if start then
        holder.value = choices[start].value
        SetIndex(start)
    end

    UI:Add(win, holder, height, text, true, tab.search, tab.added, tab)
    if tab.tooltip or tab.tooltipTitle then
        local targets = {holder}
        local target = anchor.Dropdown or anchor
        if target ~= nil then tinsert(targets, target) end
        UI:AttachTooltip(targets, tab.tooltipTitle, tab.tooltip)
    end

    return holder
end

function UI:CreateStandaloneDropdown(win, parent, tab)
    tab = tab or {}
    local choices = tab.choices or {}
    local width = tab.width or 200
    local height = tab.height or UI.ROW
    local name = tab.name or ("D4StandaloneDropdown" .. tostring(math.random(100000, 999999)))
    local holder = CreateFrame("Frame", name, parent)
    holder:SetSize(width, height)
    local button = CreateFrame("Button", name .. "Button", holder)
    button:SetAllPoints(holder)
    local border = UI:CreateRoundShape(button, "BACKGROUND", -8, UI.RADIUS.control, button, 0)
    local bg = UI:CreateRoundShape(button, "BACKGROUND", -7, UI.RADIUS.control - 1, button, 1)
    local chevron = button:CreateTexture(nil, "OVERLAY", nil, 7)
    chevron:SetTexture(UI.MEDIA .. "chevron")
    chevron:SetSize(14, 14)
    chevron:SetPoint("RIGHT", button, "RIGHT", -8, 0)
    local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", button, "LEFT", 10, 0)
    label:SetPoint("RIGHT", chevron, "LEFT", -6, 0)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    local hovered = false
    local selectedIndex = 1
    local list, content, itemWidth = CreateList(win, name, button, width, #choices, tab.maxVisible or MAXVISIBLE)
    local items = {}

    local function GetCurrentPalette()
        local key = (type(win) == "table" and win.design) or D4:GetUIDesign()

        return UI:GetPalette(key)
    end

    local function ApplyTheme()
        local p = GetCurrentPalette()
        local modern = p.native ~= true
        border:SetShown(true)
        bg:SetShown(true)
        border:Paint(hovered and p.accent or (p.cardBorder or p.windowBorder))
        bg:Paint(hovered and (p.hover or p.pillBg or p.control) or (p.control or p.pillBg))
        chevron:SetVertexColor(p.muted[1], p.muted[2], p.muted[3], 1)
        if modern then
            label:SetTextColor(unpack(hovered and {1, 1, 1} or p.text))
        else
            label:SetTextColor(1, 0.92, 0.72)
        end

        if list.ApplyTheme then list:ApplyTheme(p) end
    end

    local function SetIndex(newIndex)
        if choices[newIndex] == nil then return end
        selectedIndex = newIndex
        holder.value = choices[newIndex].value
        label:SetText(UI:Text(choices[newIndex].label))
    end

    local function Pick(newIndex)
        if choices[newIndex] == nil then return end
        SetIndex(newIndex)
        if tab.func then tab.func(choices[newIndex].value) end
    end

    for index, choice in ipairs(choices) do
        local item = CreateFrame("Button", name .. "Item" .. index, content)
        items[index] = item
        item:SetSize(itemWidth, ITEM)
        item:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(index - 1) * ITEM)
        item.Label = item:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        item.Label:SetPoint("LEFT", item, "LEFT", 6, 0)
        item.Label:SetPoint("RIGHT", item, "RIGHT", -6, 0)
        item.Label:SetJustifyH("LEFT")
        item.Label:SetWordWrap(false)
        item.Label:SetText(UI:Text(choice.label))
        local highlight = item:CreateTexture(nil, "HIGHLIGHT")
        highlight:SetAllPoints(item)
        UI:SetSolidColor(highlight, 1, 1, 1, 0.16)
        item:SetScript(
            "OnClick",
            function()
                UI:CloseDropdowns()
                Pick(index)
            end
        )
    end

    button:SetScript(
        "OnClick",
        function()
            local wasShown = list:IsShown()
            UI:CloseDropdowns()
            if not wasShown then
                local p = GetCurrentPalette()
                if list.ApplyTheme then list:ApplyTheme(p) end
                for index, item in ipairs(items) do
                    item.Label:SetText(UI:Text(choices[index].label))
                    StyleListItem(item.Label, index == selectedIndex, false, p)
                end

                UI:OpenDropdown(list, button)
                list:SetFrameStrata("TOOLTIP")
                list:SetFrameLevel(math.max(200, (button:GetFrameLevel() or 0) + 30))
            end
        end
    )
    button:HookScript("OnEnter", function()
        hovered = true
        ApplyTheme()
    end)
    button:HookScript("OnLeave", function()
        hovered = false
        ApplyTheme()
    end)
    holder:HookScript(
        "OnHide",
        function()
            if UI.openList == list then UI:CloseDropdowns() end
        end
    )

    function holder:SetValue(newValue)
        local index = IndexOf(choices, newValue)
        if index then SetIndex(index) end
    end

    function holder:UpdateLabel()
        local index = IndexOf(choices, holder.value)
        if index then SetIndex(index) end
        ApplyTheme()
    end

    function holder:ApplyTheme()
        ApplyTheme()
    end

    local start = IndexOf(choices, tab.value) or 1
    SetIndex(start)
    ApplyTheme()
    if tab.tooltip or tab.tooltipTitle then UI:AttachTooltip({holder, button}, tab.tooltipTitle, tab.tooltip) end

    return holder
end
