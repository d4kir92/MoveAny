local _, D4 = ...
local UI = D4.UI
local COLLAPSED = "Interface\\Buttons\\UI-PlusButton-Up"
local EXPANDED = "Interface\\Buttons\\UI-MinusButton-Up"

function UI.WindowMixin:AddCategory(tab)
    tab = tab or {}
    local win = self
    local name = UI:NextName(win, "Category")
    local text = UI:Text(tab.label)
    local level = tab.level
    if level == nil then
        level = 1
        if tab.sub then level = 2 end
    end

    if level < 1 then level = 1 end
    local isPageHeader = win.pages == true and (level == 1 or tab.isPage == true)
    local isSubPage = isPageHeader and level > 1
    local descText = tab.desc and UI:Text(tab.desc) or nil
    local rowHeight = descText and (UI.ROW + 16) or UI.ROW
    local header = CreateFrame("Button", name, win.content)
    header:SetSize(win.contentWidth - 8, rowHeight)
    header.Icon = header:CreateTexture(nil, "OVERLAY")
    header.Icon:SetSize(16, 16)
    header.Icon:SetPoint("TOPLEFT", header, "TOPLEFT", 0, -4)
    header.Label = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    if isSubPage then
        header.Icon:Hide()
        local back = CreateFrame("Button", nil, header)
        back:SetSize(20, 20)
        back:SetPoint("TOPLEFT", header, "TOPLEFT", 0, -2)
        back:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up")
        back:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Down")
        back:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
        if win.SkinButton then win:SkinButton(back, -math.pi / 2) end
        header.BackButton = back
        header.Label:SetPoint("LEFT", back, "RIGHT", 4, 0)
    elseif isPageHeader then
        header.Icon:Hide()
        header.Label:SetPoint("TOPLEFT", header, "TOPLEFT", 2, -4)
    else
        header.Label:SetPoint("LEFT", header.Icon, "RIGHT", 4, 0)
    end
    header.Label:SetJustifyH("LEFT")
    header.Label:SetText(text)
    if descText then
        header.Desc = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        header.Desc:SetPoint("TOPLEFT", header.Label, "BOTTOMLEFT", 0, -2)
        header.Desc:SetPoint("RIGHT", header, "RIGHT", tab.toggle and -36 or -4, 0)
        header.Desc:SetJustifyH("LEFT")
        header.Desc:SetTextColor(0.75, 0.75, 0.75)
        header.Desc:SetText(descText)
    end

    header.Line = header:CreateTexture(nil, "ARTWORK")
    header.Line:SetHeight(1)
    header.Line:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    header.Line:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    UI:SetSolidColor(header.Line, 1, 0.82, 0, 0.35)
    local highlight = header:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(header)
    UI:SetSolidColor(highlight, 1, 1, 1, isPageHeader and 0 or 0.1)
    win.categoryStack = win.categoryStack or {}
    win.category = nil
    local parentLevel = level - 1
    while parentLevel >= 1 and win.categoryStack[parentLevel] == nil do
        parentLevel = parentLevel - 1
    end

    if parentLevel >= 1 then win.category = win.categoryStack[parentLevel] end
    local element = UI:Add(win, header, rowHeight, text, true, tab.search, tab.added, tab)
    element.isCategory = true
    element.isPage = isPageHeader
    element.level = level
    element.key = tab.key or tab.search or text
    element.navIcon = tab.navIcon
    element.navSection = tab.navSection
    element.hideInNav = tab.hideInNav == true
    if header.BackButton ~= nil then
        header.BackButton:SetScript("OnClick", function()
            if element.category ~= nil then win:SelectNavElement(element.category) end
        end)
        header.BackButton:SetScript("OnEnter", function(sel)
            if element.category == nil or element.category.frame == nil or element.category.frame.Label == nil then return end
            GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
            GameTooltip:SetText(element.category.frame.Label:GetText() or "", 1, 1, 1)
            GameTooltip:Show()
        end)
        header.BackButton:SetScript("OnLeave", function(sel) if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end end)
    end
    element.collapsed = not isPageHeader and tab.collapsed == true or false
    if not isPageHeader and win.getCollapsed then
        local stored = win.getCollapsed(element.key)
        if stored ~= nil then element.collapsed = stored == true end
    end

    win.categoryStack[level] = element
    local deeper = level + 1
    while win.categoryStack[deeper] do
        win.categoryStack[deeper] = nil
        deeper = deeper + 1
    end

    win.category = element
    if tab.toggle then
        element.hasModuleToggle = true
        element.hideChildrenWhenOff = tab.toggle.hideChildrenWhenOff == true
        element.moduleEnabled = tab.toggle.value ~= false
        local check = D4:CreateCheckButton(name .. "Toggle", header)
        check:SetSize(22, 22)
        check:SetPoint("TOPRIGHT", header, "TOPRIGHT", -2, -2)
        check:SetChecked(element.moduleEnabled)
        if tab.toggle.disabled then check:Disable() end
        if win.SkinCheckButton then win:SkinCheckButton(check) end
        check:SetScript(
            "OnClick",
            function(sel)
                local val = sel:GetChecked() and true or false
                element.moduleEnabled = val
                if tab.toggle.func then tab.toggle.func(val, sel) end
                win:RefreshModuleGrids()
                win:UpdateDependencies()
                win:Layout()
            end
        )
        header.ToggleCheck = check
        function header:SetModuleEnabled(val, skipLayout)
            element.moduleEnabled = val == true
            check:SetChecked(element.moduleEnabled)
            if not skipLayout then
                win:RefreshModuleGrids()
                win:Layout()
            end
        end
        function header:GetModuleEnabled()
            return element.moduleEnabled == true
        end
        win.moduleCategories = win.moduleCategories or {}
        win.moduleCategories[element.key] = header
    end

    local function UpdateIcon()
        if isPageHeader then
            header.Icon:Hide()
            return
        end

        if element.collapsed then
            header.Icon:SetTexture(COLLAPSED)
        else
            header.Icon:SetTexture(EXPANDED)
        end
    end

    if not isPageHeader then
        header:SetScript(
            "OnClick",
            function()
                element.collapsed = not element.collapsed
                if win.setCollapsed then win.setCollapsed(element.key, element.collapsed) end
                UpdateIcon()
                win:Layout()
            end
        )
    else
        header:EnableMouse(false)
    end

    function header:UpdateLabel()
        local newText = UI:Text(tab.label)
        header.Label:SetText(newText)
        if header.Desc and tab.desc then header.Desc:SetText(UI:Text(tab.desc)) end
        UI:SetLabel(element, newText)
    end

    UpdateIcon()
    header.UpdateIcon = UpdateIcon
    header.element = element
    if not isPageHeader and win.SkinCategoryHeader then win:SkinCategoryHeader(header) end

    return header
end
