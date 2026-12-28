local _, D4 = ...
local UI = D4.UI
local NAV_WIDTH = 150
local NAV_ROW = 20
local NAV_ROW_ICON = 23
local NAV_SUB_ROW = 19
local NAV_SECTION_ROW = 19
local NAV_KEY = "D4UI_NAVIGATION"
local ICON_OPEN = "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up"
local ICON_CLOSED = "Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up"

local function ApplyNavIcon(tex, spec)
    if tex == nil or spec == nil then return false end
    if type(spec) == "table" then
        if spec.atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(spec.atlas) and tex.SetAtlas then
            tex:SetAtlas(spec.atlas, false)

            return true
        end

        spec = spec.fallback or spec.file or spec.texture or spec.icon
    end

    if type(spec) == "string" and spec ~= "" then
        tex:SetTexture(spec)
        if string.find(string.lower(spec), "interface\\icons\\", 1, true) then
            tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        else
            tex:SetTexCoord(0, 1, 0, 1)
        end

        return true
    end

    return false
end

function UI.WindowMixin:GetNavWidth()
    if self.nav == nil or self.navCollapsed then return 0 end

    return self.navWidth or NAV_WIDTH
end

function UI.WindowMixin:UpdateContentWidth()
    self.contentWidth = self:GetWidth() - self.contentTrim - self:GetNavWidth()
end

local function IsNavEntry(win, element)
    if not element.isCategory then return false end
    if element.hidden or element.hideInNav or not element.match then return false end
    local parent = element.category
    while parent do
        if parent.hidden then return false end
        if parent.navCollapsed and not win.searching then return false end
        if parent.hideChildrenWhenOff and parent.moduleEnabled == false and not win.searching then return false end
        parent = parent.category
    end

    return true
end

local function GetActiveNavRoot(win)
    if win == nil then return nil end
    if win.pages and win.activePage ~= nil then return UI:GetRootCategory(win.activePage) end
    if win.navSelected ~= nil then return UI:GetRootCategory(win.navSelected) end
    for _, element in ipairs(win.elements or {}) do
        if element.isCategory and element.level == 1 and not element.hidden and not element.hideInNav then return element end
    end

    return nil
end

local function SyncNavAccordion(win, clearManual)
    local activeRoot = GetActiveNavRoot(win)
    win.navActiveRoot = activeRoot
    for _, element in ipairs(win.elements or {}) do
        if element.isCategory and element.level == 1 then
            if clearManual then element.navManualToggle = nil end
            if not element.navManualToggle then
                element.navCollapsed = element ~= activeRoot
            end
        end
    end
end

local function IsNavCollapsed(win, element)
    if element.navCollapsed == nil then
        if element.level == 1 then
            element.navCollapsed = element ~= GetActiveNavRoot(win)
        else
            element.navCollapsed = false
            if win.getCollapsed then element.navCollapsed = win.getCollapsed("NAV_" .. tostring(element.key)) == true end
        end
    end

    return element.navCollapsed
end

local function CreateNavButton(win, index)
    local nav = win.nav
    local btn = CreateFrame("Button", nil, nav)
    btn:SetHeight(NAV_ROW)
    btn.Selected = btn:CreateTexture(nil, "BACKGROUND")
    btn.Selected:SetAllPoints(btn)
    UI:SetSolidColor(btn.Selected, 1, 0.82, 0, 0.2)
    btn.SelectedRound = UI:CreateRoundShape(btn, "BACKGROUND", -7, UI.RADIUS.control, btn, 0)
    btn.Accent = btn:CreateTexture(nil, "ARTWORK")
    btn.Accent:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, -2)
    btn.Accent:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 0, 2)
    btn.Accent:SetWidth(3)
    UI:SetSolidColor(btn.Accent, 0.35, 0.72, 1, 0.95)
    btn.Accent:Hide()
    btn.AccentAnchor = btn:CreateTexture(nil, "BACKGROUND")
    btn.AccentAnchor:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -3)
    btn.AccentAnchor:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 1, 3)
    btn.AccentAnchor:SetWidth(3)
    btn.AccentRound = UI:CreateRoundShape(btn, "ARTWORK", 7, 1.5, btn.AccentAnchor, 0)
    local highlight = btn:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(btn)
    UI:SetSolidColor(highlight, 1, 1, 1, 0.1)
    btn.Highlight = highlight
    btn.Icon = btn:CreateTexture(nil, "OVERLAY")
    btn.Icon:SetSize(15, 15)
    btn.Icon:Hide()
    btn.Label = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    btn.Label:SetJustifyH("LEFT")
    btn.Label:SetWordWrap(false)
    btn.NewDot = btn:CreateTexture(nil, "OVERLAY")
    btn.NewDot:SetSize(7, 7)
    btn.NewDot:SetPoint("RIGHT", btn, "RIGHT", -3, 0)
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("collections-icon-favorites") then
        btn.NewDot:SetAtlas("collections-icon-favorites")
    else
        btn.NewDot:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
    end

    btn.NewDot:SetDesaturated(true)
    btn.NewDot:SetVertexColor(0.4, 0.8, 1, 1)
    btn:SetScript("OnClick", function(sel) win:SelectNavElement(sel.element) end)
    btn.Toggle = CreateFrame("Button", nil, btn)
    btn.Toggle:SetSize(14, 14)
    btn.Toggle:SetPoint("LEFT", btn, "LEFT", 3, 0)
    btn.Toggle:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
    btn.ToggleChevron = btn.Toggle:CreateTexture(nil, "OVERLAY")
    btn.ToggleChevron:SetSize(12, 12)
    btn.ToggleChevron:SetPoint("CENTER", btn.Toggle, "CENTER", 0, 0)
    btn.ToggleChevron:Hide()
    btn.Toggle:SetScript("OnClick", function()
        local element = btn.element
        if element == nil then return end
        element.navCollapsed = not IsNavCollapsed(win, element)
        element.navManualToggle = true
        if element.level > 1 and win.setCollapsed then win.setCollapsed("NAV_" .. tostring(element.key), element.navCollapsed) end
        win:ScrollNav(0)
    end)

    nav.buttons[index] = btn

    return btn
end

local function CreateNavSection(win, index)
    local nav = win.nav
    local sec = CreateFrame("Frame", nil, nav)
    sec:SetHeight(NAV_SECTION_ROW)
    sec.Line = sec:CreateTexture(nil, "ARTWORK")
    sec.Line:SetPoint("TOPLEFT", sec, "TOPLEFT", 6, -1)
    sec.Line:SetPoint("TOPRIGHT", sec, "TOPRIGHT", -8, -1)
    sec.Line:SetHeight(1)
    UI:SetSolidColor(sec.Line, 0.45, 0.56, 0.72, 0.25)
    sec.Label = sec:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    sec.Label:SetPoint("BOTTOMLEFT", sec, "BOTTOMLEFT", 8, 2)
    sec.Label:SetPoint("BOTTOMRIGHT", sec, "BOTTOMRIGHT", -6, 2)
    sec.Label:SetJustifyH("LEFT")
    sec.Label:SetWordWrap(false)
    sec.Label:SetTextColor(0.56, 0.68, 0.82)
    nav.sections[index] = sec

    return sec
end

function UI.WindowMixin:GetScrollOffset()
    if self.scrollBox and self.scrollBox.GetDerivedScrollRange and self.scrollBox.GetScrollPercentage then return self.scrollBox:GetDerivedScrollRange() * (self.scrollBox:GetScrollPercentage() or 0) end
    if self.scroll then return self.scroll:GetVerticalScroll() end
    return 0
end

function UI.WindowMixin:ScrollToOffset(offset)
    offset = math.max(0, offset)
    if self.scrollBox and self.scrollBox.GetDerivedScrollRange and self.scrollBox.SetScrollPercentage then
        local range = self.scrollBox:GetDerivedScrollRange()
        if range > 0 then self.scrollBox:SetScrollPercentage(math.min(1, offset / range)) end
    elseif self.scroll then
        self.scroll:SetVerticalScroll(math.min(offset, self.scroll:GetVerticalScrollRange()))
    end
end

function UI.WindowMixin:GetActivePage()
    return self.activePage
end

function UI.WindowMixin:SelectPage(target)
    local element = target
    if type(target) == "string" then
        element = nil
        for _, entry in ipairs(self.elements) do
            if entry.isCategory and entry.key == target then
                element = entry
                break
            end
        end
    elseif type(target) == "table" and target.element ~= nil then
        element = target.element
    end

    if element == nil then return false end
    if self.searching and self.search and self.search.SetText then
        self.search:SetText("")
        self.search:ClearFocus()
    end

    self:SelectNavElement(element)

    return true
end

function UI.WindowMixin:SelectNavElement(element)
    if element == nil then return end
    if self.pages then
        local page = UI:GetPageCategory(element)
        if page ~= nil then self.activePage = page end
        if self.searching and self.search and self.search.SetText then
            self.search:SetText("")
            self.search:ClearFocus()
        end
    end

    local parent = element
    while parent do
        if parent.collapsed then
            parent.collapsed = false
            if self.setCollapsed then self.setCollapsed(parent.key, false) end
            if parent.frame.UpdateIcon then parent.frame.UpdateIcon() end
        end

        parent = parent.category
    end

    self.navSelected = element
    SyncNavAccordion(self, true)
    self:Layout()
    local targetOffset = (self.pages and element == self.activePage) and 0 or ((element.offsetY or 0) - UI.PADDING)
    self:ScrollToOffset(targetOffset)
    self:UpdateNavSelection(true)
end

function UI.WindowMixin:UpdateNavSelection(keep)
    local nav = self.nav
    if nav == nil then return end
    local selected = keep and self.navSelected or nil
    if self.pages and not self.searching then
        if selected == nil or UI:GetPageCategory(selected) ~= self.activePage then
            selected = self.activePage
        end
    elseif selected == nil then
        local offset = self:GetScrollOffset() + UI.PADDING + 2
        for i = 1, nav.count or 0 do
            local element = nav.buttons[i].element
            if element.offsetY and element.offsetY <= offset then selected = element end
        end

        if selected == nil and nav.buttons[1] and (nav.count or 0) > 0 then selected = nav.buttons[1].element end
    end

    self.navSelected = selected
    local newRoot = GetActiveNavRoot(self)
    if newRoot ~= nil and newRoot ~= self.navActiveRoot and not self.navRefreshing then
        SyncNavAccordion(self, true)
        self:RefreshNav()

        return
    end

    local p = UI:GetPalette(self)
    local modern = p.native ~= true
    for i = 1, nav.count or 0 do
        local btn = nav.buttons[i]
        local isSel = btn.element == selected
        if modern then
            btn.Selected:Hide()
            if btn.SelectedRound then btn.SelectedRound:SetShown(isSel) end
            if btn.Accent then btn.Accent:Hide() end
            if btn.AccentRound then btn.AccentRound:SetShown(isSel and nav.modernStyle == true) end
        else
            if btn.SelectedRound then btn.SelectedRound:SetShown(false) end
            if btn.AccentRound then btn.AccentRound:SetShown(false) end
            btn.Selected:SetShown(isSel)
            if btn.Accent ~= nil then btn.Accent:SetShown(isSel and nav.modernStyle == true) end
        end
    end
end

function UI.WindowMixin:ScrollNav(delta)
    local nav = self.nav
    if nav == nil then return end
    local contentH = nav.totalHeight or ((nav.count or 0) * NAV_ROW)
    local maxOffset = math.max(0, contentH - nav:GetHeight())
    nav.offset = math.max(0, math.min(maxOffset, (nav.offset or 0) + delta))
    self:RefreshNav()
end

function UI.WindowMixin:RefreshNav()
    local nav = self.nav
    if nav == nil then return end
    self.navRefreshing = true
    nav.sections = nav.sections or {}
    SyncNavAccordion(self, false)
    local index = 0
    local secIndex = 0
    local hasNew = {}
    local hasChildren = {}
    local hasAnyIcon = false
    local hasAnySection = false
    for _, element in ipairs(self.elements) do
        if element.isCategory and not element.hidden and not element.hideInNav then
            if element.navIcon ~= nil then hasAnyIcon = true end
            if element.navSection ~= nil then hasAnySection = true end
            if element.category and not (element.category.hideChildrenWhenOff and element.category.moduleEnabled == false) then hasChildren[element.category] = true end
        end

        if not element.hidden and element.added and UI:IsNew(element.added) then
            local parent = element.isCategory and element or element.category
            while parent do
                hasNew[parent] = true
                parent = parent.category
            end
        end
    end

    nav.modernStyle = hasAnyIcon or hasAnySection
    local p = UI:GetPalette(self)
    local modernTheme = p.native ~= true
    if nav.Line then UI:SetSolidColor(nav.Line, unpack(p.navLine)) end
    local y = 0
    local lastSection = nil
    for _, element in ipairs(self.elements) do
        if element.isCategory then IsNavCollapsed(self, element) end
        if IsNavEntry(self, element) then
            if element.level == 1 and element.navSection ~= nil and element.navSection ~= lastSection then
                secIndex = secIndex + 1
                local sec = nav.sections[secIndex] or CreateNavSection(self, secIndex)
                local topGap = y > 0 and 6 or 2
                y = y + topGap
                sec.Line:SetShown(y > topGap)
                UI:SetSolidColor(sec.Line, unpack(p.sectionLine))
                sec.Label:SetTextColor(unpack(p.sectionText))
                sec.Label:SetText(string.upper(UI:Text(element.navSection)))
                sec:ClearAllPoints()
                sec:SetPoint("TOPLEFT", nav, "TOPLEFT", 0, -y + (nav.offset or 0))
                sec:SetPoint("RIGHT", nav, "RIGHT", -3, 0)
                sec:Show()
                y = y + NAV_SECTION_ROW
                lastSection = element.navSection
            end

            index = index + 1
            local btn = nav.buttons[index] or CreateNavButton(self, index)
            local rowHeight = element.level > 1 and NAV_SUB_ROW or (hasAnyIcon and NAV_ROW_ICON or NAV_ROW)
            btn:SetHeight(rowHeight)
            btn.element = element
            UI:SetSolidColor(btn.Selected, unpack(p.accentSoft))
            if btn.SelectedRound then btn.SelectedRound:Paint(p.selected or p.accentSoft) end
            if btn.Accent then UI:SetSolidColor(btn.Accent, unpack(p.accent)) end
            if btn.AccentRound then btn.AccentRound:Paint(p.accent) end

            if element.level == 1 then
                btn.Label:SetFontObject("GameFontNormal")
            else
                btn.Label:SetFontObject("GameFontHighlightSmall")
            end

            local indent = (element.level - 1) * 8
            local canToggle = hasChildren[element] == true
            local rightToggle = hasAnyIcon and element.level == 1
            btn.Toggle:ClearAllPoints()
            if rightToggle then
                btn.Toggle:SetPoint("RIGHT", btn, "RIGHT", -4, 0)
            else
                btn.Toggle:SetPoint("LEFT", btn, "LEFT", 3 + indent, 0)
            end

            btn.Toggle:SetShown(canToggle)
            if canToggle then
                local collapsed = element.navCollapsed == true
                if modernTheme and UI.MEDIA ~= nil then
                    local nt = btn.Toggle.GetNormalTexture and btn.Toggle:GetNormalTexture()
                    if nt then nt:SetAlpha(0) end
                    local ht = btn.Toggle.GetHighlightTexture and btn.Toggle:GetHighlightTexture()
                    if ht then ht:SetAlpha(0) end
                    btn.ToggleChevron:SetTexture(UI.MEDIA .. "chevron")
                    btn.ToggleChevron:SetVertexColor(p.muted[1], p.muted[2], p.muted[3], 1)
                    pcall(btn.ToggleChevron.SetRotation, btn.ToggleChevron, collapsed and (math.pi / 2) or 0)
                    btn.ToggleChevron:Show()
                else
                    btn.ToggleChevron:Hide()
                    local icon = collapsed and "Interface\\Buttons\\UI-PlusButton-Up" or "Interface\\Buttons\\UI-MinusButton-Up"
                    btn.Toggle:SetNormalTexture(icon)
                    local nt = btn.Toggle.GetNormalTexture and btn.Toggle:GetNormalTexture()
                    if nt then nt:SetAlpha(1) end
                    local ht = btn.Toggle.GetHighlightTexture and btn.Toggle:GetHighlightTexture()
                    if ht then ht:SetAlpha(1) end
                end
            else
                btn.ToggleChevron:Hide()
            end

            local labelLeft = 8 + indent
            if hasAnyIcon and element.level > 1 then
                labelLeft = 24 + (element.level - 2) * 10
            elseif not rightToggle and (canToggle or not hasAnyIcon) then
                labelLeft = 18 + indent
            end

            if element.navIcon ~= nil and ApplyNavIcon(btn.Icon, element.navIcon) then
                btn.Icon:ClearAllPoints()
                btn.Icon:SetPoint("LEFT", btn, "LEFT", labelLeft, 0)
                btn.Icon:SetDesaturated(element.hasModuleToggle and element.moduleEnabled == false)
                btn.Icon:SetAlpha(element.hasModuleToggle and element.moduleEnabled == false and 0.45 or 1)
                btn.Icon:Show()
                labelLeft = labelLeft + 19
            else
                btn.Icon:Hide()
            end

            local labelRight = (rightToggle and canToggle) and -20 or -14
            btn.Label:ClearAllPoints()
            btn.Label:SetPoint("LEFT", btn, "LEFT", labelLeft, 0)
            btn.Label:SetPoint("RIGHT", btn, "RIGHT", labelRight, 0)
            btn.NewDot:ClearAllPoints()
            btn.NewDot:SetPoint("RIGHT", btn, "RIGHT", (rightToggle and canToggle) and -18 or -3, 0)
            btn.NewDot:SetShown(hasNew[element] == true)
            btn.Label:SetText(element.frame.Label and element.frame.Label:GetText() or "")
            if element.hasModuleToggle and element.moduleEnabled == false then
                btn.Label:SetTextColor(unpack(p.disabled))
            elseif element.level == 1 then
                if nav.modernStyle then
                    btn.Label:SetTextColor(unpack(p.text))
                else
                    btn.Label:SetTextColor(unpack(p.textActive))
                end
            else
                btn.Label:SetTextColor(unpack(p.muted))
            end

            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", nav, "TOPLEFT", 0, -y + (nav.offset or 0))
            btn:SetPoint("RIGHT", nav, "RIGHT", -3, 0)
            btn:Show()
            y = y + rowHeight
        end
    end

    for i = index + 1, #nav.buttons do
        nav.buttons[i]:Hide()
    end

    for i = secIndex + 1, #nav.sections do
        nav.sections[i]:Hide()
    end

    nav.count = index
    nav.totalHeight = y + 4
    self:UpdateNavSelection(true)
    self.navRefreshing = false
end

function UI.WindowMixin:UpdateNavToggle()
    if self.navToggle == nil then return end
    local icon = self.navCollapsed and ICON_CLOSED or ICON_OPEN
    self.navToggle:SetNormalTexture(icon)
    self.navToggle:SetPushedTexture(string.gsub(icon, "%-Up$", "-Down"))
end

function UI.WindowMixin:SetNavCollapsed(collapsed)
    self.navCollapsed = collapsed == true
    if self.setCollapsed then self.setCollapsed(NAV_KEY, self.navCollapsed) end
    self:UpdateNavToggle()
    self:UpdateBodyLayout()
    self:UpdateContentWidth()
    self:Layout()
end

function UI.WindowMixin:EnableNavigation()
    if self.nav then return self.nav end
    local win = self
    local name = D4:GetName(win, true)
    local nav = CreateFrame("Frame", name .. "Nav", win)
    if nav.SetClipsChildren then nav:SetClipsChildren(true) end
    nav.Line = nav:CreateTexture(nil, "ARTWORK")
    nav.Line:SetPoint("TOPRIGHT", nav, "TOPRIGHT", 0, 0)
    nav.Line:SetPoint("BOTTOMRIGHT", nav, "BOTTOMRIGHT", 0, 0)
    nav.Line:SetWidth(1)
    UI:SetSolidColor(nav.Line, 1, 0.82, 0, 0.35)
    nav.buttons = {}
    nav.offset = 0
    nav.count = 0
    nav:EnableMouseWheel(true)
    nav:SetScript("OnMouseWheel", function(_, delta) win:ScrollNav(-delta * NAV_ROW * 2) end)
    nav:SetScript("OnSizeChanged", function() win:ScrollNav(0) end)
    win.nav = nav
    if win.getCollapsed then win.navCollapsed = win.getCollapsed(NAV_KEY) == true end
    local header = win.header or win:AddHeader({["height"] = 32})
    local toggle = CreateFrame("Button", name .. "NavToggle", header)
    toggle:SetSize(26, 26)
    toggle:SetPoint("LEFT", header, "LEFT", 2, 1)
    toggle:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    toggle:SetScript("OnClick", function() win:SetNavCollapsed(not win.navCollapsed) end)
    win.navToggle = toggle
    if win.SkinNavToggle then win:SkinNavToggle(toggle) end
    if win.scrollBox and win.scrollBox.RegisterCallback and BaseScrollBoxEvents and BaseScrollBoxEvents.OnScroll then
        win.scrollBox:RegisterCallback(BaseScrollBoxEvents.OnScroll, function() win:UpdateNavSelection() end, nav)
    elseif win.scroll then
        win.scroll:HookScript("OnVerticalScroll", function() win:UpdateNavSelection() end)
    end

    win:UpdateNavToggle()
    win:UpdateBodyLayout()
    win:UpdateContentWidth()
    win:Layout()

    return nav
end
