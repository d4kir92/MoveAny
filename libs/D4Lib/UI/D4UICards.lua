local _, D4 = ...
local UI = D4.UI
local CARD_GAP = 8
local CHECK_TEX = "Interface\\RaidFrame\\ReadyCheck-Ready"
local GEAR_ATLAS = "QuestLog-icon-setting"
local GEAR_TEX = "Interface\\Buttons\\UI-OptionsButton"
local NAV_ATLAS = "common-icon-forwardarrow"
local NAV_TEX = "Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up"

local function HasAtlas(name)
    return name ~= nil and C_Texture ~= nil and C_Texture.GetAtlasInfo ~= nil and C_Texture.GetAtlasInfo(name) ~= nil
end

local function SetImage(tex, spec)
    if tex == nil or spec == nil then return false end
    if spec.atlas and HasAtlas(spec.atlas) and tex.SetAtlas then
        tex:SetAtlas(spec.atlas, false)
        return true
    end

    if spec.texture or spec.icon then
        tex:SetTexture(spec.texture or spec.icon)
        if spec.texCoord then
            tex:SetTexCoord(unpack(spec.texCoord))
        else
            tex:SetTexCoord(0, 1, 0, 1)
        end

        return true
    end

    return false
end

local function AddBorder(frame, thickness)
    local t = thickness or 1
    local edges = {}
    edges.top = frame:CreateTexture(nil, "OVERLAY")
    edges.top:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    edges.top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    edges.top:SetHeight(t)
    edges.bottom = frame:CreateTexture(nil, "OVERLAY")
    edges.bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    edges.bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    edges.bottom:SetHeight(t)
    edges.left = frame:CreateTexture(nil, "OVERLAY")
    edges.left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -t)
    edges.left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, t)
    edges.left:SetWidth(t)
    edges.right = frame:CreateTexture(nil, "OVERLAY")
    edges.right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -t)
    edges.right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, t)
    edges.right:SetWidth(t)
    function edges:SetColor(r, g, b, a)
        UI:SetSolidColor(self.top, r, g, b, a)
        UI:SetSolidColor(self.bottom, r, g, b, a)
        UI:SetSolidColor(self.left, r, g, b, a)
        UI:SetSolidColor(self.right, r, g, b, a)
    end

    function edges:SetShown(shown)
        self.top:SetShown(shown)
        self.bottom:SetShown(shown)
        self.left:SetShown(shown)
        self.right:SetShown(shown)
    end

    return edges
end

local function ApplyCardSurface(card, p, bgColor, borderColor, radius)
    local modern = p.native ~= true
    if card.roundBorder == nil and UI.CreateRoundShape ~= nil then
        local r = radius or UI.RADIUS.panel
        card.roundBorder = UI:CreateRoundShape(card, "BACKGROUND", -8, r, card, 0)
        card.roundBg = UI:CreateRoundShape(card, "BACKGROUND", -7, math.max(1, r - 1), card, 1)
    end

    if modern and card.roundBorder ~= nil then
        if card.bg then card.bg:Hide() end
        if card.border then card.border:SetShown(false) end
        card.roundBorder:SetShown(true)
        card.roundBg:SetShown(true)
        card.roundBorder:Paint(borderColor)
        card.roundBg:Paint(bgColor)
    else
        if card.roundBorder then card.roundBorder:SetShown(false) end
        if card.roundBg then card.roundBg:SetShown(false) end
        if card.bg then
            card.bg:Show()
            UI:SetSolidColor(card.bg, unpack(bgColor))
        end

        if card.border then
            card.border:SetShown(true)
            card.border:SetColor(unpack(borderColor))
        end
    end
end

function UI:BuildChoiceCards(parent, tab, width)
    tab = tab or {}
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetWidth(math.max(1, width or 400))
    local headerOffset = 0
    if tab.label then
        holder.Label = holder:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        holder.Label:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -2)
        holder.Label:SetJustifyH("LEFT")
        holder.Label:SetText(UI:Text(tab.label))
        headerOffset = 20
        if tab.desc then
            holder.Desc = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            holder.Desc:SetPoint("TOPLEFT", holder.Label, "BOTTOMLEFT", 0, -2)
            holder.Desc:SetPoint("RIGHT", holder, "RIGHT", -2, 0)
            holder.Desc:SetJustifyH("LEFT")
            holder.Desc:SetTextColor(0.72, 0.72, 0.72)
            holder.Desc:SetText(UI:Text(tab.desc))
            headerOffset = headerOffset + 16
        end
    end

    local choices = tab.choices or {}
    local cols = math.max(1, tab.columns or #choices)
    local hasImages = false
    for _, choice in ipairs(choices) do
        if choice.texture or choice.atlas or choice.icon then
            hasImages = true
            break
        end
    end

    local imageHeight = tab.imageHeight or (hasImages and 74 or 0)
    local imageAspect = tab.imageAspect or 2
    local maxImageHeight = tab.maxImageHeight or (hasImages and math.max(imageHeight, 120) or 0)
    local textBlockHeight = tab.textHeight or (hasImages and math.max(46, (tab.cardHeight or (imageHeight + 52)) - imageHeight) or (tab.cardHeight or 56))
    local cardHeight = hasImages and (imageHeight + textBlockHeight) or textBlockHeight
    holder.value = tab.value
    holder.enabled = true
    holder.cards = {}
    holder.disabledMap = {}

    local function UpdateCardVisual(card)
        local p = UI:GetPalette(tab.win)
        local choice = card.choice
        local disabledInfo = holder.disabledMap[choice.value]
        local isDisabled = not holder.enabled or choice.disabled == true or (disabledInfo and disabledInfo.disabled == true)
        local isSelected = holder.value == choice.value
        card.isDisabled = isDisabled
        if isSelected then
            ApplyCardSurface(card, p, p.cardSelected, p.accent, UI.RADIUS.panel)
            card.check:Show()
        else
            ApplyCardSurface(card, p, p.cardBg, p.cardBorder, UI.RADIUS.panel)
            card.check:Hide()
        end

        if card.preview then
            if card.preview.SetDesaturated then card.preview:SetDesaturated(isDisabled) end
            card.preview:SetAlpha(isDisabled and 0.45 or 1)
        end

        if isDisabled then
            card.title:SetTextColor(unpack(p.disabled))
            card.desc:SetTextColor(unpack(p.disabled))
        elseif isSelected then
            card.title:SetTextColor(unpack(p.textActive))
            card.desc:SetTextColor(unpack(p.text))
        else
            card.title:SetTextColor(unpack(p.text))
            card.desc:SetTextColor(unpack(p.muted))
        end

        local note = disabledInfo and disabledInfo.note or choice.disabledText
        if isDisabled and note and note ~= "" then
            card.desc:SetText("|cffff8000" .. UI:Text(note) .. "|r")
        else
            card.desc:SetText(UI:Text(choice.desc))
        end

        card:SetAlpha(isDisabled and 0.75 or 1)
    end

    local function RefreshAll()
        local p = UI:GetPalette(tab.win)
        if holder.Label then holder.Label:SetTextColor(unpack(p.textActive)) end
        if holder.Desc then holder.Desc:SetTextColor(unpack(p.muted)) end
        for _, card in ipairs(holder.cards) do
            UpdateCardVisual(card)
        end
    end

    function holder:ApplyTheme()
        RefreshAll()
    end

    for index, choice in ipairs(choices) do
        local card = CreateFrame("Button", nil, holder)
        card.choice = choice
        card:SetHeight(cardHeight)
        card.bg = card:CreateTexture(nil, "BACKGROUND")
        card.bg:SetAllPoints(card)
        card.border = AddBorder(card, 1)
        local hl = card:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(card)
        UI:SetSolidColor(hl, 1, 1, 1, 0.08)
        local textTop = -8
        if imageHeight > 0 then
            local frame = CreateFrame("Frame", nil, card)
            frame:SetPoint("TOPLEFT", card, "TOPLEFT", 6, -6)
            frame:SetPoint("TOPRIGHT", card, "TOPRIGHT", -6, -6)
            frame:SetHeight(imageHeight)
            local imgBg = frame:CreateTexture(nil, "BACKGROUND")
            imgBg:SetAllPoints(frame)
            UI:SetSolidColor(imgBg, 0.02, 0.02, 0.03, 0.9)
            local img = frame:CreateTexture(nil, "ARTWORK")
            img:SetPoint("CENTER", frame, "CENTER", 0, 0)
            SetImage(img, choice)
            AddBorder(frame, 1):SetColor(0.25, 0.25, 0.28, 0.9)
            card.previewFrame = frame
            card.preview = img
            textTop = -(imageHeight + 11)
        end

        local checkParent = card.previewFrame or card
        card.check = checkParent:CreateTexture(nil, "OVERLAY")
        card.check:SetSize(16, 16)
        card.check:SetPoint("TOPRIGHT", checkParent, "TOPRIGHT", -4, -4)
        card.check:SetTexture(CHECK_TEX)
        card.check:Hide()

        card.title = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        card.title:SetPoint("TOPLEFT", card, "TOPLEFT", 8, textTop)
        card.title:SetPoint("TOPRIGHT", card, "TOPRIGHT", card.previewFrame and -8 or -24, textTop)
        card.title:SetJustifyH("LEFT")
        card.title:SetWordWrap(false)
        card.title:SetText(UI:Text(choice.label))

        card.desc = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        card.desc:SetPoint("TOPLEFT", card.title, "BOTTOMLEFT", 0, -3)
        card.desc:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -8, 6)
        card.desc:SetJustifyH("LEFT")
        card.desc:SetJustifyV("TOP")
        card.desc:SetWordWrap(true)
        card.desc:SetText(UI:Text(choice.desc))

        card:SetScript(
            "OnClick",
            function()
                if card.isDisabled then return end
                holder.value = choice.value
                RefreshAll()
                if tab.func then tab.func(choice.value, holder) end
            end
        )

        card:SetScript(
            "OnEnter",
            function(sel)
                local tip = choice.tooltip or choice.desc
                if tip == nil or tip == "" then return end
                GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
                GameTooltip:SetText(UI:Text(choice.label), 1, 1, 1)
                GameTooltip:AddLine(UI:Text(tip), nil, nil, nil, true)
                GameTooltip:Show()
            end
        )

        card:SetScript("OnLeave", function(sel) if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end end)
        holder.cards[index] = card
    end

    function holder:OnLayout(availWidth)
        local w = math.max(120, availWidth or self:GetWidth())
        self:SetWidth(w)
        local effCols = cols
        while effCols > 1 and ((w - (effCols - 1) * CARD_GAP) / effCols) < 120 do
            effCols = effCols - 1
        end

        local cardW = math.floor((w - (effCols - 1) * CARD_GAP) / effCols)
        if hasImages then
            local maxW = tab.maxCardWidth or math.floor(maxImageHeight * imageAspect + 14)
            if cardW > maxW then cardW = maxW end
        end

        local curImgH = imageHeight
        local curCardH = cardHeight
        if hasImages then
            local innerW = math.max(1, cardW - 14)
            curImgH = math.floor(math.max(44, math.min(maxImageHeight, innerW / imageAspect)) + 0.5)
            curCardH = curImgH + textBlockHeight
        end

        local rows = math.ceil(#self.cards / effCols)
        for index, card in ipairs(self.cards) do
            local col = (index - 1) % effCols
            local row = math.floor((index - 1) / effCols)
            card:ClearAllPoints()
            card:SetSize(cardW, curCardH)
            card:SetPoint("TOPLEFT", self, "TOPLEFT", col * (cardW + CARD_GAP), -(headerOffset + row * (curCardH + CARD_GAP)))
            if card.previewFrame and card.preview then
                local aspect = card.choice.aspect or imageAspect
                local innerW = math.max(1, cardW - 14)
                local imgW = math.min(innerW, math.floor(curImgH * aspect + 0.5))
                local imgH = math.min(curImgH, math.floor(imgW / aspect + 0.5))
                card.previewFrame:SetHeight(curImgH + 2)
                card.preview:SetSize(math.max(1, imgW), math.max(1, imgH))
                local titleY = -(curImgH + 13)
                card.title:ClearAllPoints()
                card.title:SetPoint("TOPLEFT", card, "TOPLEFT", 8, titleY)
                card.title:SetPoint("TOPRIGHT", card, "TOPRIGHT", -8, titleY)
            end
        end

        local totalHeight = headerOffset + rows * curCardH + math.max(0, rows - 1) * CARD_GAP + 4
        self:SetHeight(totalHeight)

        return totalHeight
    end

    function holder:SetValue(val)
        self.value = val
        RefreshAll()
    end

    function holder:GetValue()
        return self.value
    end

    function holder:SetEnabled(enabled)
        self.enabled = enabled ~= false
        RefreshAll()
    end

    function holder:SetChoiceDisabled(val, disabled, note)
        self.disabledMap[val] = {["disabled"] = disabled == true, ["note"] = note}
        RefreshAll()
    end

    function holder:Refresh()
        if tab.getValue then self.value = tab.getValue() end
        RefreshAll()
    end

    function holder:UpdateLabel()
        if self.Label and tab.label then self.Label:SetText(UI:Text(tab.label)) end
        if self.Desc and tab.desc then self.Desc:SetText(UI:Text(tab.desc)) end
        for _, card in ipairs(self.cards) do
            card.title:SetText(UI:Text(card.choice.label))
        end

        RefreshAll()
    end

    RefreshAll()
    holder:OnLayout(width or 400)

    return holder
end

function UI.WindowMixin:AddChoiceCards(tab)
    tab = tab or {}
    tab.win = self
    local win = self
    local holder = UI:BuildChoiceCards(win.content, tab, math.max(1, win.contentWidth - 8))
    local keywords = tab.search or ""
    for _, choice in ipairs(tab.choices or {}) do
        keywords = keywords .. " " .. UI:Text(choice.label) .. " " .. UI:Text(choice.desc)
    end

    local element = UI:Add(win, holder, holder:GetHeight(), UI:Text(tab.label), true, keywords, tab.added, tab)
    holder.uiElement = element

    return holder
end

function UI.WindowMixin:AddActionRow(tab)
    tab = tab or {}
    local win = self
    local holder = CreateFrame("Frame", nil, win.content)
    holder:SetWidth(math.max(1, win.contentWidth - 8))
    holder.buttons = {}
    local topOffset = 0
    if tab.label then
        holder.Label = holder:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        holder.Label:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -2)
        holder.Label:SetText(UI:Text(tab.label))
        topOffset = 20
    end

    local keywords = tab.search or ""
    for index, spec in ipairs(tab.buttons or {}) do
        local btn = D4:CreateButton(UI:NextName(win, "ActionBtn"), holder)
        btn:SetHeight(spec.height or 24)
        btn.spec = spec
        btn:SetText(UI:Text(spec.label))
        btn:SetWidth(spec.width or math.max(130, (btn:GetTextWidth() or 100) + 26))
        if win.SkinButton then win:SkinButton(btn) end
        btn:SetScript("OnClick", function(sel) if spec.func then spec.func(sel) end end)
        if spec.tooltip then
            btn:HookScript(
                "OnEnter",
                function(sel)
                    GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
                    GameTooltip:SetText(UI:Text(spec.tooltipTitle or spec.label), 1, 1, 1)
                    GameTooltip:AddLine(UI:Text(spec.tooltip), nil, nil, nil, true)
                    GameTooltip:Show()
                end
            )
            btn:HookScript("OnLeave", function(sel) if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end end)
        end

        keywords = keywords .. " " .. UI:Text(spec.label)
        holder.buttons[index] = btn
    end

    function holder:OnLayout(availWidth)
        local w = math.max(120, availWidth or self:GetWidth())
        self:SetWidth(w)
        local x, y, rowH = 0, topOffset, 24
        for _, btn in ipairs(self.buttons) do
            local bw = btn.spec.width or math.max(130, (btn:GetTextWidth() or 100) + 26)
            btn:SetWidth(math.min(bw, w))
            if x > 0 and x + btn:GetWidth() > w then
                x = 0
                y = y + rowH + 6
            end

            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
            x = x + btn:GetWidth() + CARD_GAP
        end

        local totalHeight = y + rowH + 4
        self:SetHeight(totalHeight)

        return totalHeight
    end

    function holder:SetEnabled(enabled)
        for _, btn in ipairs(self.buttons) do
            btn:SetEnabled(enabled ~= false)
        end
    end

    function holder:UpdateLabel()
        if self.Label and tab.label then self.Label:SetText(UI:Text(tab.label)) end
        for _, btn in ipairs(self.buttons) do
            btn:SetText(UI:Text(btn.spec.label))
        end

        self:OnLayout(self:GetWidth())
    end

    local totalH = holder:OnLayout(math.max(1, win.contentWidth - 8))
    local element = UI:Add(win, holder, totalH, UI:Text(tab.label), true, keywords, tab.added, tab)
    holder.uiElement = element

    return holder
end

function UI.WindowMixin:AddWarningBanner(tab)
    tab = tab or {}
    local win = self
    local holder = CreateFrame("Frame", nil, win.content)
    holder:SetWidth(math.max(120, win.contentWidth - 8))
    holder.bg = holder:CreateTexture(nil, "BACKGROUND")
    holder.bg:SetAllPoints(holder)
    holder.accent = holder:CreateTexture(nil, "BORDER")
    holder.accent:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
    holder.accent:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", 0, 0)
    holder.accent:SetWidth(4)
    holder.borderTop = holder:CreateTexture(nil, "BORDER")
    holder.borderTop:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
    holder.borderTop:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 0, 0)
    holder.borderTop:SetHeight(1)
    holder.borderBottom = holder:CreateTexture(nil, "BORDER")
    holder.borderBottom:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", 0, 0)
    holder.borderBottom:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", 0, 0)
    holder.borderBottom:SetHeight(1)
    holder.borderRight = holder:CreateTexture(nil, "BORDER")
    holder.borderRight:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 0, 0)
    holder.borderRight:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", 0, 0)
    holder.borderRight:SetWidth(1)

    holder.icon = holder:CreateTexture(nil, "ARTWORK")
    holder.icon:SetSize(28, 28)
    holder.icon:SetPoint("TOPLEFT", holder, "TOPLEFT", 12, -11)
    local isInfo = tab.style == "info"
    holder.icon:SetTexture(tab.icon or (isInfo and "Interface\\FriendsFrame\\InformationIcon" or "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew"))

    holder.title = holder:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    holder.title:SetPoint("TOPLEFT", holder, "TOPLEFT", 48, -10)
    holder.title:SetPoint("TOPRIGHT", holder, "TOPRIGHT", -12, -10)
    holder.title:SetJustifyH("LEFT")
    holder.title:SetWordWrap(true)

    holder.body = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    holder.body:SetPoint("TOPLEFT", holder.title, "BOTTOMLEFT", 0, -4)
    holder.body:SetPoint("TOPRIGHT", holder, "TOPRIGHT", -12, -28)
    holder.body:SetJustifyH("LEFT")
    holder.body:SetWordWrap(true)

    local function SetTexCol(tex, r, g, b, a)
        if tex.SetColorTexture ~= nil then
            tex:SetColorTexture(r, g, b, a or 1)
        else
            tex:SetTexture("Interface\\Buttons\\WHITE8X8")
            tex:SetVertexColor(r, g, b, a or 1)
        end
    end

    function holder:ApplyTheme(p)
        local isLight = p ~= nil and p.isLight == true
        if isInfo then
            if isLight then
                SetTexCol(self.bg, 0.90, 0.95, 1.0, 0.98)
                SetTexCol(self.accent, 0.16, 0.48, 0.85, 1)
                SetTexCol(self.borderTop, 0.36, 0.62, 0.88, 0.8)
                SetTexCol(self.borderBottom, 0.36, 0.62, 0.88, 0.8)
                SetTexCol(self.borderRight, 0.36, 0.62, 0.88, 0.8)
                self.title:SetTextColor(0.10, 0.34, 0.68)
                self.body:SetTextColor(0.12, 0.22, 0.34)
            else
                SetTexCol(self.bg, 0.06, 0.13, 0.22, 0.92)
                SetTexCol(self.accent, 0.32, 0.68, 0.98, 1)
                SetTexCol(self.borderTop, 0.24, 0.54, 0.82, 0.78)
                SetTexCol(self.borderBottom, 0.24, 0.54, 0.82, 0.78)
                SetTexCol(self.borderRight, 0.24, 0.54, 0.82, 0.78)
                self.title:SetTextColor(0.54, 0.82, 1.0)
                self.body:SetTextColor(0.86, 0.92, 0.98)
            end
        elseif isLight then
            SetTexCol(self.bg, 0.99, 0.92, 0.86, 0.98)
            SetTexCol(self.accent, 0.85, 0.28, 0.06, 1)
            SetTexCol(self.borderTop, 0.85, 0.42, 0.16, 0.8)
            SetTexCol(self.borderBottom, 0.85, 0.42, 0.16, 0.8)
            SetTexCol(self.borderRight, 0.85, 0.42, 0.16, 0.8)
            self.title:SetTextColor(0.75, 0.20, 0.04)
            self.body:SetTextColor(0.28, 0.14, 0.06)
        else
            SetTexCol(self.bg, 0.25, 0.09, 0.04, 0.92)
            SetTexCol(self.accent, 0.96, 0.42, 0.10, 1)
            SetTexCol(self.borderTop, 0.82, 0.36, 0.10, 0.78)
            SetTexCol(self.borderBottom, 0.82, 0.36, 0.10, 0.78)
            SetTexCol(self.borderRight, 0.82, 0.36, 0.10, 0.78)
            self.title:SetTextColor(1, 0.72, 0.22)
            self.body:SetTextColor(0.96, 0.89, 0.80)
        end
    end

    function holder:OnLayout(availWidth)
        local w = math.max(160, availWidth or self:GetWidth())
        self:SetWidth(w)
        local textW = math.max(80, w - 60)
        self.title:SetWidth(textW)
        self.body:SetWidth(textW)
        local titleH = math.max(16, self.title:GetStringHeight() or 16)
        local bodyH = math.max(24, self.body:GetStringHeight() or 28)
        local totalHeight = math.max(54, math.ceil(titleH + bodyH + 24))
        self:SetHeight(totalHeight)
        if self.uiElement ~= nil then self.uiElement.height = totalHeight end

        return totalHeight
    end

    function holder:UpdateLabel()
        self.title:SetText(UI:Text(tab.title or ""))
        self.body:SetText(UI:Text(tab.text or ""))
        self:OnLayout(self:GetWidth())
    end

    holder:UpdateLabel()
    holder:ApplyTheme(UI:GetPalette(win))
    local keywords = (tab.search or "") .. " " .. UI:Text(tab.title or "") .. " " .. UI:Text(tab.text or "")
    local totalH = holder:OnLayout(math.max(160, win.contentWidth - 8))
    local element = UI:Add(win, holder, totalH, UI:Text(tab.title or ""), true, keywords, tab.added, tab)
    element.isWarningBanner = true
    holder.uiElement = element

    return holder
end

function UI.WindowMixin:AddModuleGrid(tab)
    tab = tab or {}
    local win = self
    local holder = CreateFrame("Frame", nil, win.content)
    holder:SetWidth(math.max(1, win.contentWidth - 8))
    local topOffset = 0
    if tab.label then
        holder.Label = holder:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        holder.Label:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -2)
        holder.Label:SetText(UI:Text(tab.label))
        topOffset = 20
    end

    local cols = math.max(1, tab.columns or 2)
    local cardHeight = tab.cardHeight or 54
    holder.cards = {}
    local keywords = tab.search or ""

    local function RefreshCard(card)
        local p = UI:GetPalette(win)
        local mod = card.mod
        local enabled = true
        if mod.getEnabled then enabled = mod.getEnabled() == true end
        if card.check then card.check:SetChecked(enabled) end
        if enabled then
            ApplyCardSurface(card, p, p.cardBg, p.cardBorder, UI.RADIUS.panel)
            card.title:SetTextColor(unpack(p.textActive))
            card.desc:SetTextColor(unpack(p.muted))
            if card.icon and card.icon.SetDesaturated then card.icon:SetDesaturated(false) end
        else
            ApplyCardSurface(card, p, p.cardBgOff, p.cardBorderOff, UI.RADIUS.panel)
            card.title:SetTextColor(unpack(p.disabled))
            card.desc:SetTextColor(unpack(p.disabled))
            if card.icon and card.icon.SetDesaturated then card.icon:SetDesaturated(true) end
        end
    end

    for index, mod in ipairs(tab.modules or {}) do
        local card = CreateFrame("Button", nil, holder)
        card.mod = mod
        card:SetHeight(cardHeight)
        card.bg = card:CreateTexture(nil, "BACKGROUND")
        card.bg:SetAllPoints(card)
        card.border = AddBorder(card, 1)
        local hl = card:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(card)
        UI:SetSolidColor(hl, 1, 1, 1, 0.07)

        local leftPad = 8
        if mod.icon or mod.atlas then
            local ico = card:CreateTexture(nil, "ARTWORK")
            ico:SetSize(24, 24)
            ico:SetPoint("LEFT", card, "LEFT", 8, 0)
            SetImage(ico, mod)
            card.icon = ico
            leftPad = 38
        end

        local rightPad = 8
        local hasPage = mod.hasPage ~= false
        local function OpenPage()
            if not hasPage then
                if card.check and mod.setEnabled then
                    local nextVal = not (card.check:GetChecked() and true or false)
                    card.check:SetChecked(nextVal)
                    mod.setEnabled(nextVal)
                    RefreshCard(card)
                    win:SyncModuleToggle(mod.pageKey or mod.key, nextVal)
                end

                return
            end

            if mod.onConfigure then
                mod.onConfigure(win)
            elseif mod.pageKey or mod.key then
                win:SelectPage(mod.pageKey or mod.key)
            end
        end

        local gear = nil
        if hasPage then
            gear = CreateFrame("Button", nil, card)
            gear:SetSize(20, 20)
            gear:SetPoint("RIGHT", card, "RIGHT", -6, 0)
            local gearIcon = gear:CreateTexture(nil, "ARTWORK")
            gearIcon:SetAllPoints(gear)
            if HasAtlas(GEAR_ATLAS) and gearIcon.SetAtlas then
                gearIcon:SetAtlas(GEAR_ATLAS)
            else
                gearIcon:SetTexture(GEAR_TEX)
            end

            gear:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
            gear:SetScript("OnClick", OpenPage)
            gear:SetScript(
                "OnEnter",
                function(sel)
                    GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
                    GameTooltip:SetText(UI:Text("LID_CONFIGURE"), 1, 1, 1)
                    GameTooltip:Show()
                end
            )
            gear:SetScript("OnLeave", function(sel) if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end end)
            card.gear = gear
            rightPad = 30
        end

        if mod.getEnabled and mod.setEnabled then
            local check = D4:CreateCheckButton(UI:NextName(win, "ModCheck"), card)
            check:SetSize(22, 22)
            if gear ~= nil then
                check:SetPoint("RIGHT", gear, "LEFT", -2, 0)
                rightPad = 56
            else
                check:SetPoint("RIGHT", card, "RIGHT", -8, 0)
                rightPad = 34
            end

            check:SetScript(
                "OnClick",
                function(sel)
                    local val = sel:GetChecked() and true or false
                    mod.setEnabled(val)
                    RefreshCard(card)
                    win:SyncModuleToggle(mod.pageKey or mod.key, val)
                end
            )
            if win.SkinCheckButton then win:SkinCheckButton(check) end
            card.check = check
        end

        card.title = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        card.title:SetPoint("TOPLEFT", card, "TOPLEFT", leftPad, -8)
        card.title:SetPoint("TOPRIGHT", card, "TOPRIGHT", -rightPad, -8)
        card.title:SetJustifyH("LEFT")
        card.title:SetWordWrap(false)
        card.title:SetText(UI:Text(mod.label))

        card.desc = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        card.desc:SetPoint("TOPLEFT", card.title, "BOTTOMLEFT", 0, -2)
        card.desc:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -rightPad, 6)
        card.desc:SetJustifyH("LEFT")
        card.desc:SetJustifyV("TOP")
        card.desc:SetWordWrap(true)
        card.desc:SetText(UI:Text(mod.desc))

        card:SetScript("OnClick", OpenPage)
        card:SetScript(
            "OnEnter",
            function(sel)
                if not mod.desc then return end
                GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
                GameTooltip:SetText(UI:Text(mod.label), 1, 1, 1)
                GameTooltip:AddLine(UI:Text(mod.desc), nil, nil, nil, true)
                GameTooltip:Show()
            end
        )
        card:SetScript("OnLeave", function(sel) if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end end)
        RefreshCard(card)
        keywords = keywords .. " " .. UI:Text(mod.label) .. " " .. UI:Text(mod.desc)
        holder.cards[index] = card
    end

    function holder:OnLayout(availWidth)
        local w = math.max(160, availWidth or self:GetWidth())
        self:SetWidth(w)
        local effCols = w < 340 and 1 or cols
        local cardW = math.floor((w - (effCols - 1) * CARD_GAP) / effCols)
        local rows = math.ceil(#self.cards / effCols)
        for index, card in ipairs(self.cards) do
            local col = (index - 1) % effCols
            local row = math.floor((index - 1) / effCols)
            card:ClearAllPoints()
            card:SetWidth(cardW)
            card:SetPoint("TOPLEFT", self, "TOPLEFT", col * (cardW + CARD_GAP), -(topOffset + row * (cardHeight + CARD_GAP)))
        end

        local totalHeight = topOffset + rows * cardHeight + math.max(0, rows - 1) * CARD_GAP + 4
        self:SetHeight(totalHeight)

        return totalHeight
    end

    function holder:Refresh()
        local p = UI:GetPalette(win)
        if self.Label then self.Label:SetTextColor(unpack(p.textActive)) end
        for _, card in ipairs(self.cards) do
            RefreshCard(card)
        end
    end

    function holder:ApplyTheme()
        self:Refresh()
    end

    function holder:UpdateLabel()
        if self.Label and tab.label then self.Label:SetText(UI:Text(tab.label)) end
        for _, card in ipairs(self.cards) do
            card.title:SetText(UI:Text(card.mod.label))
            card.desc:SetText(UI:Text(card.mod.desc))
        end

        self:Refresh()
    end

    local totalH = holder:OnLayout(math.max(1, win.contentWidth - 8))
    local element = UI:Add(win, holder, totalH, UI:Text(tab.label or "LID_MODULES"), true, keywords, tab.added, tab)
    holder.uiElement = element
    win.moduleGrids = win.moduleGrids or {}
    tinsert(win.moduleGrids, holder)

    return holder
end

local MATRIX_ROW_H = 28
local MATRIX_HEAD_H = 30
local MATRIX_COLHEAD_H = 20
local MATRIX_EXTRA_H = 24
local MATRIX_GROUP_GAP = 10
local MATRIX_COL_ZONE = 48
local MATRIX_COL_AZEROTH = 54
local MATRIX_COL_MINIMAP = 54
local MATRIX_COL_SIZE = 108
local MATRIX_COL_BTN = 22

local function SetCroppedIcon(tex, spec)
    if tex == nil or spec == nil then return false end
    if type(spec) == "string" then
        tex:SetTexture(spec)
        if string.find(string.lower(spec), "interface\\icons\\", 1, true) then
            tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        else
            tex:SetTexCoord(0, 1, 0, 1)
        end

        return true
    end

    if type(spec) == "table" then
        if spec.atlas and HasAtlas(spec.atlas) and tex.SetAtlas then
            tex:SetAtlas(spec.atlas, false)

            return true
        end

        local path = spec.fallback or spec.file or spec.texture or spec.icon
        if path then
            tex:SetTexture(path)
            if spec.texCoord then
                tex:SetTexCoord(unpack(spec.texCoord))
            elseif string.find(string.lower(path), "interface\\icons\\", 1, true) then
                tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            else
                tex:SetTexCoord(0, 1, 0, 1)
            end

            return true
        end
    end

    return false
end

local function CreatePillButton(parent, text, onClick, win)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetHeight(22)
    btn.bg = btn:CreateTexture(nil, "BACKGROUND")
    btn.bg:SetAllPoints(btn)
    btn.border = AddBorder(btn, 1)
    btn.hl = btn:CreateTexture(nil, "HIGHLIGHT")
    btn.hl:SetAllPoints(btn)
    btn.label = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    btn.label:SetPoint("CENTER", btn, "CENTER", 0, 0)
    btn.label:SetText(text or "")
    btn:SetWidth(math.max(54, (btn.label:GetStringWidth() or 40) + 16))
    btn:SetScript("OnClick", onClick)
    function btn:ApplyTheme(p)
        p = p or UI:GetPalette(win)
        ApplyCardSurface(self, p, p.pillBg, p.pillBorder, UI.RADIUS.control)
        UI:SetSolidColor(self.hl, unpack(p.rowHover))
        self.label:SetTextColor(unpack(p.pillText))
    end

    function btn:SetLabelText(newText)
        self.label:SetText(newText or "")
        self:SetWidth(math.max(54, (self.label:GetStringWidth() or 40) + 16))
    end

    btn:ApplyTheme(UI:GetPalette(win))

    return btn
end

local function CreateCompactSizeBar(parent, cfg, onChange, win)
    local minVal = cfg.min or 50
    local maxVal = cfg.max or 200
    local step = cfg.step or 5
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetSize(MATRIX_COL_SIZE, 20)
    local track = CreateFrame("Button", nil, bar)
    track:SetPoint("LEFT", bar, "LEFT", 2, 0)
    track:SetSize(64, 16)
    track:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local rail = track:CreateTexture(nil, "BACKGROUND")
    rail:SetPoint("LEFT", track, "LEFT", 0, 0)
    rail:SetPoint("RIGHT", track, "RIGHT", 0, 0)
    rail:SetHeight(4)
    local fill = track:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("LEFT", rail, "LEFT", 0, 0)
    fill:SetHeight(4)
    fill:SetWidth(1)
    local thumb = track:CreateTexture(nil, "OVERLAY")
    thumb:SetSize(7, 13)
    thumb:SetPoint("CENTER", rail, "LEFT", 0, 0)
    local readout = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    readout:SetPoint("LEFT", track, "RIGHT", 4, 0)
    readout:SetPoint("RIGHT", bar, "RIGHT", -2, 0)
    readout:SetJustifyH("RIGHT")
    bar.enabled = true
    bar.value = cfg.default or 100
    function bar:ApplyTheme(p)
        p = p or UI:GetPalette(win)
        UI:SetSolidColor(rail, unpack(p.trackBg))
        UI:SetSolidColor(fill, unpack(p.trackFill))
        if p.native ~= true and UI.MEDIA ~= nil then
            thumb:SetSize(11, 11)
            thumb:SetTexture(UI.MEDIA .. "circle")
            local tc = p.thumb or p.accent
            thumb:SetVertexColor(tc[1], tc[2], tc[3], 1)
        else
            thumb:SetSize(7, 13)
            UI:SetSolidColor(thumb, unpack(p.thumb))
        end

        readout:SetTextColor(unpack(p.text))
    end

    bar:ApplyTheme(UI:GetPalette(win))

    local function ClampSnap(v)
        v = math.max(minVal, math.min(maxVal, v))
        v = minVal + math.floor((v - minVal) / step + 0.5) * step

        return math.max(minVal, math.min(maxVal, v))
    end

    local function UpdateVisual(v)
        bar.value = ClampSnap(v or cfg.default or 100)
        local span = math.max(1, maxVal - minVal)
        local pct = (bar.value - minVal) / span
        local trackW = math.max(1, track:GetWidth())
        local px = math.max(0, math.min(trackW, pct * trackW))
        fill:SetWidth(math.max(1, px))
        thumb:ClearAllPoints()
        thumb:SetPoint("CENTER", rail, "LEFT", px, 0)
        readout:SetText(tostring(bar.value) .. "%")
    end

    local function ValueFromCursor()
        local left = track:GetLeft()
        local w = track:GetWidth()
        local scale = track:GetEffectiveScale()
        if left == nil or w == nil or w <= 0 or scale == nil or scale <= 0 then return bar.value end
        local cx = GetCursorPosition() / scale
        local pct = math.max(0, math.min(1, (cx - left) / w))

        return ClampSnap(minVal + pct * (maxVal - minVal))
    end

    local dragging = false
    local function CommitValue(v)
        local snapped = ClampSnap(v)
        if snapped == bar.value then return end
        UpdateVisual(snapped)
        if onChange then onChange(snapped) end
    end

    track:SetScript(
        "OnMouseDown",
        function(_, button)
            if not bar.enabled then return end
            if button == "RightButton" then
                CommitValue(cfg.default or 100)

                return
            end

            if button == "LeftButton" then
                dragging = true
                UpdateVisual(ValueFromCursor())
            end
        end
    )
    track:SetScript(
        "OnUpdate",
        function()
            if not dragging then return end
            if not IsMouseButtonDown or not IsMouseButtonDown("LeftButton") then
                dragging = false
                if onChange then onChange(bar.value) end

                return
            end

            UpdateVisual(ValueFromCursor())
        end
    )
    track:SetScript(
        "OnMouseUp",
        function(_, button)
            if button == "LeftButton" and dragging then
                dragging = false
                UpdateVisual(ValueFromCursor())
                if onChange then onChange(bar.value) end
            end
        end
    )
    track:SetScript(
        "OnEnter",
        function(sel)
            GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
            GameTooltip:SetText(UI:Text(cfg.tooltipTitle or "LID_PINSIZE"), 1, 1, 1)
            GameTooltip:AddLine(tostring(bar.value) .. "% (" .. tostring(minVal) .. "% - " .. tostring(maxVal) .. "%)", 0.78, 0.86, 0.96)
            if cfg.resetHint then GameTooltip:AddLine(UI:Text(cfg.resetHint), 0.65, 0.72, 0.82, true) end
            GameTooltip:Show()
        end
    )
    track:SetScript("OnLeave", function(sel) if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end end)

    function bar:SetValue(v)
        UpdateVisual(v)
    end

    function bar:SetEnabledState(enabled)
        self.enabled = enabled == true
        self:SetAlpha(self.enabled and 1 or 0.4)
        track:EnableMouse(self.enabled)
    end

    UpdateVisual(cfg.default or 100)

    return bar
end

local function ApplyNavButtonTheme(btn, p)
    if btn == nil then return end
    if p.native ~= true and UI.MEDIA ~= nil then
        btn.tex:SetSize(14, 14)
        btn.tex:SetTexture(UI.MEDIA .. "chevron")
        pcall(btn.tex.SetRotation, btn.tex, math.pi / 2)
        local nc = btn.hovered and p.accent or p.muted
        btn.tex:SetVertexColor(nc[1], nc[2], nc[3], 1)

        return
    end

    btn.tex:SetSize(16, 16)
    if HasAtlas(NAV_ATLAS) and btn.tex.SetAtlas then
        btn.tex:SetAtlas(NAV_ATLAS)
    else
        btn.tex:SetTexture(NAV_TEX)
    end

    pcall(btn.tex.SetRotation, btn.tex, 0)
    btn.tex:SetVertexColor(1, 1, 1, 1)
end

local function CreateExtraRow(parent, win, extra, refreshAll, rightOff)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(MATRIX_EXTRA_H)
    row.extra = extra
    local controlRight = rightOff or 6
    if extra.kind == "checkbox" then
        local cb = D4:CreateCheckButton(UI:NextName(win, "MatExCB"), row)
        cb:SetSize(18, 18)
        cb:SetPoint("LEFT", row, "LEFT", 6, 0)
        local lbl = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        lbl:SetPoint("LEFT", cb, "RIGHT", 4, 0)
        lbl:SetPoint("RIGHT", row, "RIGHT", -6, 0)
        lbl:SetJustifyH("LEFT")
        lbl:SetWordWrap(false)
        lbl:SetText(UI:Text(extra.label))
        cb:SetScript(
            "OnClick",
            function(sel)
                local v = sel:GetChecked() and true or false
                if extra.set then extra.set(v) end
                refreshAll()
            end
        )
        if win.SkinCheckButton then win:SkinCheckButton(cb) end
        row.cb = cb
        row.lbl = lbl
        function row:Refresh()
            local v = extra.get and extra.get() == true or false
            cb:SetChecked(v)
            local en = extra.isEnabled == nil or extra.isEnabled() == true
            if en then cb:Enable() else cb:Disable() end
            row:SetAlpha(en and 1 or 0.5)
        end

        function row:UpdateLabel()
            lbl:SetText(UI:Text(extra.label))
        end
    elseif extra.kind == "cycle" then
        local lbl = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        lbl:SetPoint("LEFT", row, "LEFT", 8, 0)
        lbl:SetJustifyH("LEFT")
        lbl:SetTextColor(0.84, 0.88, 0.94)
        lbl:SetText(UI:Text(extra.label))
        local pill = CreatePillButton(row, "", function()
            local choices = extra.choices or {}
            if #choices == 0 then return end
            local cur = extra.get and extra.get() or choices[1].value
            local nextIdx = 1
            for i, ch in ipairs(choices) do
                if ch.value == cur then
                    nextIdx = (i % #choices) + 1
                    break
                end
            end

            if extra.set then extra.set(choices[nextIdx].value) end
            refreshAll()
        end, win)
        pill:SetPoint("RIGHT", row, "RIGHT", -controlRight, 0)
        lbl:SetPoint("RIGHT", pill, "LEFT", -8, 0)
        row.lbl = lbl
        row.pill = pill
        function row:Refresh()
            local cur = extra.get and extra.get() or nil
            local text = tostring(cur or "")
            for _, ch in ipairs(extra.choices or {}) do
                if ch.value == cur then
                    text = UI:Text(ch.label)
                    break
                end
            end

            pill:SetLabelText(text)
            local en = extra.isEnabled == nil or extra.isEnabled() == true
            pill:EnableMouse(en)
            row:SetAlpha(en and 1 or 0.5)
        end

        function row:UpdateLabel()
            lbl:SetText(UI:Text(extra.label))
            self:Refresh()
        end
    elseif extra.kind == "slider" then
        local lbl = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        lbl:SetPoint("LEFT", row, "LEFT", 8, 0)
        lbl:SetJustifyH("LEFT")
        lbl:SetTextColor(0.84, 0.88, 0.94)
        lbl:SetText(UI:Text(extra.label))
        local sbar = CreateCompactSizeBar(row, extra, function(v)
            if extra.set then extra.set(v) end
            refreshAll()
        end, win)
        sbar:SetPoint("RIGHT", row, "RIGHT", -controlRight, 0)
        lbl:SetPoint("RIGHT", sbar, "LEFT", -8, 0)
        row.lbl = lbl
        row.sbar = sbar
        function row:Refresh()
            if extra.get then sbar:SetValue(extra.get()) end
            local en = extra.isEnabled == nil or extra.isEnabled() == true
            sbar:SetEnabledState(en)
        end

        function row:UpdateLabel()
            lbl:SetText(UI:Text(extra.label))
        end
    end

    if extra.desc then
        row:EnableMouse(true)
        row:SetScript(
            "OnEnter",
            function(sel)
                GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
                GameTooltip:SetText(UI:Text(extra.label), 1, 1, 1)
                GameTooltip:AddLine(UI:Text(extra.desc), nil, nil, nil, true)
                GameTooltip:Show()
            end
        )
        row:SetScript("OnLeave", function(sel) if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end end)
    end

    function row:ApplyTheme(p)
        if self.lbl then self.lbl:SetTextColor(unpack(p.text)) end
        if self.pill then self.pill:ApplyTheme(p) end
        if self.sbar then self.sbar:ApplyTheme(p) end
    end

    return row
end

function UI.WindowMixin:AddIconMatrix(tab)
    tab = tab or {}
    local win = self
    local holder = CreateFrame("Frame", UI:NextName(win, "IconMatrix"), win.content)
    holder.groups = {}
    holder.filterText = ""
    holder.hasFilterMatch = true
    local keywords = tab.search or ""

    local toolbarH = 0
    local actionBtns = {}
    local summaryText = nil
    if tab.actions or tab.summaryFunc then
        toolbarH = 30
        local tb = CreateFrame("Frame", nil, holder)
        tb:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
        tb:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 0, 0)
        tb:SetHeight(26)
        if tab.summaryFunc then
            summaryText = tb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            summaryText:SetPoint("LEFT", tb, "LEFT", 2, 0)
            summaryText:SetTextColor(0.68, 0.78, 0.9)
        end

        local prevBtn = nil
        local actions = tab.actions or {}
        for i = #actions, 1, -1 do
            local act = actions[i]
            local btn = CreatePillButton(tb, UI:Text(act.label), function()
                if act.func then act.func() end
                holder:Refresh()
                win:RefreshModuleGrids()
                win:UpdateDependencies()
            end, win)
            if prevBtn == nil then
                btn:SetPoint("RIGHT", tb, "RIGHT", 0, 0)
            else
                btn:SetPoint("RIGHT", prevBtn, "LEFT", -6, 0)
            end

            btn.act = act
            tinsert(actionBtns, btn)
            prevBtn = btn
        end

        holder.toolbar = tb
    end

    local cols = tab.columns or {}
    local showZone = cols.zone ~= false
    local showAzeroth = cols.azeroth ~= false
    local showMinimap = cols.minimap ~= false
    local showSize = cols.size ~= false
    local showCfg = cols.configure ~= false

    local hasExpandCol = false
    local hasNavCol = false
    if showCfg then
        for _, gDef in ipairs(tab.groups or {}) do
            for _, rDef in ipairs(gDef.rows or {}) do
                if rDef.extras and #rDef.extras > 0 then hasExpandCol = true end
                if rDef.onConfigure ~= nil then hasNavCol = true end
            end
        end
    end

    local navRight = 4
    local expandRight = hasNavCol and (navRight + MATRIX_COL_BTN) or 4
    local cfgColW = 4
    if hasNavCol and hasExpandCol then
        cfgColW = 4 + MATRIX_COL_BTN * 2 + 4
    elseif hasNavCol or hasExpandCol then
        cfgColW = 4 + MATRIX_COL_BTN + 4
    end

    local extraRightOff = showSize and math.max(6, cfgColW - 8) or 6

    local function RefreshAll()
        holder:Refresh()
        win:RefreshModuleGrids()
        win:UpdateDependencies()
    end

    for gIdx, gDef in ipairs(tab.groups or {}) do
        local gCard = CreateFrame("Frame", nil, holder)
        gCard.def = gDef
        gCard.collapsed = gDef.collapsed == true
        if win.getCollapsed and gDef.key then
            local saved = win.getCollapsed("MAT_" .. gDef.key)
            if saved ~= nil then gCard.collapsed = saved == true end
        end

        gCard.bg = gCard:CreateTexture(nil, "BACKGROUND")
        gCard.bg:SetAllPoints(gCard)
        UI:SetSolidColor(gCard.bg, 0.06, 0.08, 0.12, 0.88)
        gCard.border = AddBorder(gCard, 1)
        gCard.border:SetColor(0.22, 0.29, 0.4, 0.82)

        local head = CreateFrame("Button", nil, gCard)
        head:SetPoint("TOPLEFT", gCard, "TOPLEFT", 1, -1)
        head:SetPoint("TOPRIGHT", gCard, "TOPRIGHT", -1, -1)
        head:SetHeight(MATRIX_HEAD_H)
        head.bg = head:CreateTexture(nil, "BACKGROUND")
        head.bg:SetAllPoints(head)
        UI:SetSolidColor(head.bg, 0.1, 0.14, 0.21, 0.96)
        local headHl = head:CreateTexture(nil, "HIGHLIGHT")
        headHl:SetAllPoints(head)
        head.hl = headHl

        head.chev = head:CreateTexture(nil, "OVERLAY")
        head.chev:SetSize(14, 14)
        head.chev:SetPoint("LEFT", head, "LEFT", 7, 0)

        head.check = D4:CreateCheckButton(UI:NextName(win, "MatGrpCB"), head)
        head.check:SetSize(20, 20)
        head.check:SetPoint("LEFT", head.chev, "RIGHT", 4, 0)
        if win.SkinCheckButton then win:SkinCheckButton(head.check) end
        head.check:SetScript(
            "OnClick",
            function()
                local state = gCard:GetGroupState()
                local target = state ~= "all"
                if gDef.setGroup then
                    gDef.setGroup(target)
                else
                    for _, rWrap in ipairs(gCard.rows) do
                        local r = rWrap.def
                        if r.setEnabled then r.setEnabled(target) end
                    end
                end

                RefreshAll()
            end
        )

        local titleLeft = 52
        if gDef.icon then
            head.icon = head:CreateTexture(nil, "OVERLAY")
            head.icon:SetSize(16, 16)
            head.icon:SetPoint("LEFT", head.check, "RIGHT", 5, 0)
            SetCroppedIcon(head.icon, gDef.icon)
            titleLeft = 74
        end

        head.title = head:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        head.title:SetPoint("LEFT", head, "LEFT", titleLeft, 0)
        head.title:SetTextColor(0.92, 0.96, 1)
        head.title:SetText(UI:Text(gDef.label))

        head.count = head:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        head.count:SetPoint("LEFT", head.title, "RIGHT", 8, 0)
        head.count:SetTextColor(0.54, 0.76, 0.96)

        if gDef.action then
            local actBtn = CreatePillButton(head, UI:Text(gDef.action.label), function()
                if gDef.action.func then gDef.action.func() end
            end, win)
            actBtn:SetHeight(20)
            actBtn:SetPoint("RIGHT", head, "RIGHT", -6, 0)
            head.actionBtn = actBtn
        end

        head:SetScript(
            "OnClick",
            function()
                gCard.collapsed = not gCard.collapsed
                if win.setCollapsed and gDef.key then win.setCollapsed("MAT_" .. gDef.key, gCard.collapsed) end
                win:Layout()
            end
        )

        local colHead = CreateFrame("Frame", nil, gCard)
        colHead:SetPoint("TOPLEFT", gCard, "TOPLEFT", 1, -(1 + MATRIX_HEAD_H))
        colHead:SetPoint("TOPRIGHT", gCard, "TOPRIGHT", -1, -(1 + MATRIX_HEAD_H))
        colHead:SetHeight(MATRIX_COLHEAD_H)
        colHead.bg = colHead:CreateTexture(nil, "BACKGROUND")
        colHead.bg:SetAllPoints(colHead)
        UI:SetSolidColor(colHead.bg, 0.08, 0.1, 0.15, 0.95)
        colHead.sep = colHead:CreateTexture(nil, "ARTWORK")
        colHead.sep:SetPoint("BOTTOMLEFT", colHead, "BOTTOMLEFT", 0, 0)
        colHead.sep:SetPoint("BOTTOMRIGHT", colHead, "BOTTOMRIGHT", 0, 0)
        colHead.sep:SetHeight(1)
        UI:SetSolidColor(colHead.sep, 0.22, 0.29, 0.4, 0.55)

        local function MakeColHeader(textKey, tooltipKey, width)
            local f = CreateFrame("Frame", nil, colHead)
            f:SetSize(width, MATRIX_COLHEAD_H)
            f.text = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            f.text:SetAllPoints(f)
            f.text:SetJustifyH("CENTER")
            f.text:SetTextColor(0.62, 0.72, 0.86)
            f.text:SetText(UI:Text(textKey))
            f.textKey = textKey
            if tooltipKey then
                f:EnableMouse(true)
                f:SetScript(
                    "OnEnter",
                    function(sel)
                        GameTooltip:SetOwner(sel, "ANCHOR_TOP")
                        GameTooltip:SetText(UI:Text(textKey), 1, 1, 1)
                        GameTooltip:AddLine(UI:Text(tooltipKey), nil, nil, nil, true)
                        GameTooltip:Show()
                    end
                )
                f:SetScript("OnLeave", function(sel) if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end end)
            end

            return f
        end

        colHead.nameLbl = colHead:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        colHead.nameLbl:SetPoint("LEFT", colHead, "LEFT", 10, 0)
        colHead.nameLbl:SetTextColor(0.62, 0.72, 0.86)
        colHead.nameLbl:SetText(UI:Text(cols.nameLabel or "LID_CATEGORY"))

        colHead.cols = {}
        local rightOff = cfgColW
        if showSize then
            local h = MakeColHeader(cols.sizeLabel or "LID_PINSIZE", cols.sizeDesc, MATRIX_COL_SIZE)
            h:SetPoint("RIGHT", colHead, "RIGHT", -rightOff, 0)
            colHead.cols.size = h
            rightOff = rightOff + MATRIX_COL_SIZE
        end

        if showMinimap then
            local h = MakeColHeader(cols.minimapLabel or "LID_MINIMAP", cols.minimapDesc, MATRIX_COL_MINIMAP)
            h:SetPoint("RIGHT", colHead, "RIGHT", -rightOff, 0)
            colHead.cols.minimap = h
            rightOff = rightOff + MATRIX_COL_MINIMAP
        end

        if showAzeroth then
            local h = MakeColHeader(cols.azerothLabel or "LID_AZEROTHMAP", cols.azerothDesc, MATRIX_COL_AZEROTH)
            h:SetPoint("RIGHT", colHead, "RIGHT", -rightOff, 0)
            colHead.cols.azeroth = h
            rightOff = rightOff + MATRIX_COL_AZEROTH
        end

        if showZone then
            local h = MakeColHeader(cols.zoneLabel or "LID_ZONEMAP", cols.zoneDesc, MATRIX_COL_ZONE)
            h:SetPoint("RIGHT", colHead, "RIGHT", -rightOff, 0)
            colHead.cols.zone = h
            rightOff = rightOff + MATRIX_COL_ZONE
        end

        gCard.head = head
        gCard.colHead = colHead
        gCard.rows = {}
        gCard.controlsWidth = rightOff
        keywords = keywords .. " " .. UI:Text(gDef.label)

        for rIdx, rDef in ipairs(gDef.rows or {}) do
            local rWrap = CreateFrame("Frame", nil, gCard)
            rWrap.def = rDef
            rWrap.expanded = false
            rWrap.matched = true
            local rFrame = CreateFrame("Button", nil, rWrap)
            rFrame:SetPoint("TOPLEFT", rWrap, "TOPLEFT", 0, 0)
            rFrame:SetPoint("TOPRIGHT", rWrap, "TOPRIGHT", 0, 0)
            rFrame:SetHeight(MATRIX_ROW_H)
            rFrame.bg = rFrame:CreateTexture(nil, "BACKGROUND")
            rFrame.bg:SetAllPoints(rFrame)
            if rIdx % 2 == 0 then
                UI:SetSolidColor(rFrame.bg, 0.08, 0.1, 0.14, 0.6)
            else
                UI:SetSolidColor(rFrame.bg, 0.05, 0.07, 0.1, 0.45)
            end

            rFrame.hl = rFrame:CreateTexture(nil, "HIGHLIGHT")
            rFrame.hl:SetAllPoints(rFrame)
            rFrame.rowIndex = rIdx

            local leftOff = 10
            if rDef.icon then
                rFrame.icon = rFrame:CreateTexture(nil, "OVERLAY")
                rFrame.icon:SetSize(18, 18)
                rFrame.icon:SetPoint("LEFT", rFrame, "LEFT", leftOff, 0)
                SetCroppedIcon(rFrame.icon, rDef.icon)
                leftOff = leftOff + 24
            end

            rFrame.title = rFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            rFrame.title:SetPoint("LEFT", rFrame, "LEFT", leftOff, 0)
            rFrame.title:SetPoint("RIGHT", rFrame, "RIGHT", -(rightOff + 6), 0)
            rFrame.title:SetJustifyH("LEFT")
            rFrame.title:SetWordWrap(false)
            rFrame.title:SetText(UI:Text(rDef.label))

            if rDef.added and UI:IsNew(rDef.added) then
                local dot = rFrame:CreateTexture(nil, "OVERLAY")
                dot:SetSize(6, 6)
                dot:SetPoint("LEFT", rFrame, "LEFT", 2, 0)
                UI:SetSolidColor(dot, 0.4, 0.8, 1, 1)
                rFrame.newDot = dot
            end

            rFrame:SetScript(
                "OnClick",
                function()
                    if rDef.getEnabled and rDef.setEnabled then
                        rDef.setEnabled(not rDef.getEnabled())
                        RefreshAll()
                    elseif rDef.onConfigure then
                        rDef.onConfigure()
                    end
                end
            )
            rFrame:SetScript(
                "OnEnter",
                function(sel)
                    if not rDef.desc and not rDef.tooltipFunc then return end
                    GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
                    GameTooltip:SetText(UI:Text(rDef.label), 1, 1, 1)
                    if rDef.desc then GameTooltip:AddLine(UI:Text(rDef.desc), nil, nil, nil, true) end
                    if rDef.tooltipFunc then rDef.tooltipFunc(GameTooltip) end
                    GameTooltip:Show()
                end
            )
            rFrame:SetScript("OnLeave", function(sel) if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end end)

            local colOff = cfgColW
            if hasNavCol and rDef.onConfigure then
                local navBtn = CreateFrame("Button", nil, rFrame)
                navBtn:SetSize(18, 18)
                navBtn:SetPoint("RIGHT", rFrame, "RIGHT", -navRight, 0)
                navBtn.tex = navBtn:CreateTexture(nil, "ARTWORK")
                navBtn.tex:SetPoint("CENTER", navBtn, "CENTER", 0, 0)
                navBtn.tex:SetSize(14, 14)
                navBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
                navBtn:SetScript("OnClick", function() rDef.onConfigure() end)
                navBtn:SetScript(
                    "OnEnter",
                    function(sel)
                        sel.hovered = true
                        local pal = UI:GetPalette(win)
                        if pal.native ~= true and UI.MEDIA ~= nil then
                            sel.tex:SetVertexColor(pal.accent[1], pal.accent[2], pal.accent[3], 1)
                        end

                        GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
                        GameTooltip:SetText(UI:Text("LID_OPENPAGE"), 1, 1, 1)
                        if rDef.pageTooltip then GameTooltip:AddLine(UI:Text(rDef.pageTooltip), 0.78, 0.86, 0.96, true) end
                        GameTooltip:Show()
                    end
                )
                navBtn:SetScript(
                    "OnLeave",
                    function(sel)
                        sel.hovered = false
                        local pal = UI:GetPalette(win)
                        if pal.native ~= true and UI.MEDIA ~= nil then
                            sel.tex:SetVertexColor(pal.muted[1], pal.muted[2], pal.muted[3], 1)
                        end

                        if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end
                    end
                )
                rFrame.navBtn = navBtn
            end

            if hasExpandCol and rDef.extras and #rDef.extras > 0 then
                local cfgBtn = CreateFrame("Button", nil, rFrame)
                cfgBtn:SetSize(18, 18)
                cfgBtn:SetPoint("RIGHT", rFrame, "RIGHT", -expandRight, 0)
                cfgBtn.tex = cfgBtn:CreateTexture(nil, "ARTWORK")
                cfgBtn.tex:SetAllPoints(cfgBtn)
                if HasAtlas(GEAR_ATLAS) and cfgBtn.tex.SetAtlas then
                    cfgBtn.tex:SetAtlas(GEAR_ATLAS)
                else
                    cfgBtn.tex:SetTexture(GEAR_TEX)
                end

                cfgBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
                cfgBtn:SetScript(
                    "OnClick",
                    function()
                        rWrap.expanded = not rWrap.expanded
                        holder:Refresh()
                        win:Layout()
                    end
                )
                cfgBtn:SetScript(
                    "OnEnter",
                    function(sel)
                        GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
                        GameTooltip:SetText(UI:Text(rDef.configureTooltip or "LID_CONFIGURE"), 1, 1, 1)
                        GameTooltip:Show()
                    end
                )
                cfgBtn:SetScript("OnLeave", function(sel) if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end end)
                rFrame.cfgBtn = cfgBtn
            end

            if showSize then
                if rDef.getSize and rDef.setSize then
                    local sbar = CreateCompactSizeBar(rFrame, {
                        min = rDef.sizeMin or 50,
                        max = rDef.sizeMax or 200,
                        step = rDef.sizeStep or 5,
                        default = rDef.sizeDefault or 100,
                        tooltipTitle = cols.sizeLabel or "LID_PINSIZE",
                        resetHint = cols.sizeResetHint,
                    }, function(v)
                        rDef.setSize(v)
                        RefreshAll()
                    end, win)
                    sbar:SetPoint("RIGHT", rFrame, "RIGHT", -colOff, 0)
                    rFrame.sizeBar = sbar
                else
                    local dash = rFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    dash:SetPoint("RIGHT", rFrame, "RIGHT", -colOff, 0)
                    dash:SetWidth(MATRIX_COL_SIZE)
                    dash:SetJustifyH("CENTER")
                    dash:SetTextColor(0.35, 0.4, 0.48)
                    dash:SetText("-")
                end

                colOff = colOff + MATRIX_COL_SIZE
            end

            local function AddColCheck(getter, setter, colWidth)
                if getter and setter then
                    local cb = D4:CreateCheckButton(UI:NextName(win, "MatColCB"), rFrame)
                    cb:SetSize(20, 20)
                    cb:SetPoint("CENTER", rFrame, "RIGHT", -(colOff + colWidth * 0.5), 0)
                    cb:SetScript(
                        "OnClick",
                        function(sel)
                            setter(sel:GetChecked() and true or false)
                            RefreshAll()
                        end
                    )
                    if win.SkinCheckButton then win:SkinCheckButton(cb) end

                    return cb
                end

                local dash = rFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                dash:SetPoint("CENTER", rFrame, "RIGHT", -(colOff + colWidth * 0.5), 0)
                dash:SetTextColor(0.35, 0.4, 0.48)
                dash:SetText("-")

                return nil
            end

            if showMinimap then
                rFrame.minimapCB = AddColCheck(rDef.getMinimap, rDef.setMinimap, MATRIX_COL_MINIMAP)
                colOff = colOff + MATRIX_COL_MINIMAP
            end

            if showAzeroth then
                rFrame.azerothCB = AddColCheck(rDef.getAzeroth, rDef.setAzeroth, MATRIX_COL_AZEROTH)
                colOff = colOff + MATRIX_COL_AZEROTH
            end

            if showZone then
                rFrame.zoneCB = AddColCheck(rDef.getZone, rDef.setZone, MATRIX_COL_ZONE)
                colOff = colOff + MATRIX_COL_ZONE
            end

            rWrap.rowFrame = rFrame
            rWrap.extraRows = {}
            if rDef.extras and #rDef.extras > 0 then
                local drawer = CreateFrame("Frame", nil, rWrap)
                drawer:SetPoint("TOPLEFT", rWrap, "TOPLEFT", 18, -MATRIX_ROW_H)
                drawer:SetPoint("TOPRIGHT", rWrap, "TOPRIGHT", -6, -MATRIX_ROW_H)
                drawer.bg = drawer:CreateTexture(nil, "BACKGROUND")
                drawer.bg:SetAllPoints(drawer)
                UI:SetSolidColor(drawer.bg, 0.04, 0.06, 0.09, 0.94)
                drawer.bar = drawer:CreateTexture(nil, "ARTWORK")
                drawer.bar:SetPoint("TOPLEFT", drawer, "TOPLEFT", 0, 0)
                drawer.bar:SetPoint("BOTTOMLEFT", drawer, "BOTTOMLEFT", 0, 0)
                drawer.bar:SetWidth(2)
                for eIdx, ex in ipairs(rDef.extras) do
                    local er = CreateExtraRow(drawer, win, ex, RefreshAll, extraRightOff)
                    er:SetPoint("TOPLEFT", drawer, "TOPLEFT", 4, -(2 + (eIdx - 1) * MATRIX_EXTRA_H))
                    er:SetPoint("TOPRIGHT", drawer, "TOPRIGHT", -2, -(2 + (eIdx - 1) * MATRIX_EXTRA_H))
                    rWrap.extraRows[eIdx] = er
                    keywords = keywords .. " " .. UI:Text(ex.label) .. " " .. (ex.search or "")
                end

                drawer:SetHeight(#rDef.extras * MATRIX_EXTRA_H + 4)
                drawer:Hide()
                rWrap.drawer = drawer
            end

            local rowKw = string.lower(UI:Text(rDef.label) .. " " .. UI:Text(rDef.desc or "") .. " " .. (rDef.search or "") .. " " .. UI:Text(gDef.label))
            for _, ex in ipairs(rDef.extras or {}) do
                rowKw = rowKw .. " " .. string.lower(UI:Text(ex.label) .. " " .. (ex.search or ""))
            end

            rWrap.searchText = rowKw
            keywords = keywords .. " " .. UI:Text(rDef.label) .. " " .. (rDef.search or "")
            gCard.rows[rIdx] = rWrap
        end

        function gCard:GetGroupState()
            if gDef.getGroupState then return gDef.getGroupState() end
            local total, active = 0, 0
            for _, rWrap in ipairs(self.rows) do
                local r = rWrap.def
                if r.getEnabled then
                    total = total + 1
                    if r.getEnabled() then active = active + 1 end
                end
            end

            if total == 0 or active == 0 then return "none", 0, total end
            if active == total then return "all", active, total end

            return "some", active, total
        end

        holder.groups[gIdx] = gCard
    end

    function holder:ApplyTheme(p)
        p = p or UI:GetPalette(win)
        if summaryText then summaryText:SetTextColor(unpack(p.muted)) end
        for _, btn in ipairs(actionBtns) do
            btn:ApplyTheme(p)
        end

        for _, gCard in ipairs(self.groups) do
            local modern = p.native ~= true
            ApplyCardSurface(gCard, p, p.cardBg, p.cardBorder, UI.RADIUS.panel)
            if gCard.head.roundBg == nil and UI.CreateRoundShape ~= nil then
                gCard.head.roundBg = UI:CreateRoundShape(gCard.head, "BACKGROUND", -6, UI.RADIUS.panel - 1, gCard.head, 0)
            end

            if modern and gCard.head.roundBg ~= nil then
                gCard.head.bg:Hide()
                gCard.head.roundBg:SetShown(true)
                gCard.head.roundBg:Paint(p.cardHead)
            else
                if gCard.head.roundBg then gCard.head.roundBg:SetShown(false) end
                gCard.head.bg:Show()
                UI:SetSolidColor(gCard.head.bg, unpack(p.cardHead))
            end

            if gCard.head.hl then UI:SetSolidColor(gCard.head.hl, unpack(p.rowHover)) end
            gCard.head.title:SetTextColor(unpack(p.labelText or p.textActive))
            gCard.head.count:SetTextColor(unpack(p.accent))
            if gCard.head.chev then
                local open = self.filterText ~= "" or not gCard.collapsed
                if p.native ~= true and UI.MEDIA ~= nil then
                    gCard.head.chev:SetTexture(UI.MEDIA .. "chevron")
                    gCard.head.chev:SetVertexColor(p.muted[1], p.muted[2], p.muted[3], 1)
                    pcall(gCard.head.chev.SetRotation, gCard.head.chev, open and 0 or (math.pi / 2))
                else
                    gCard.head.chev:SetTexture(open and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
                    gCard.head.chev:SetVertexColor(1, 1, 1, 1)
                    pcall(gCard.head.chev.SetRotation, gCard.head.chev, 0)
                end
            end
            if gCard.head.actionBtn then gCard.head.actionBtn:ApplyTheme(p) end
            UI:SetSolidColor(gCard.colHead.bg, unpack(p.cardSubHead))
            UI:SetSolidColor(gCard.colHead.sep, unpack(p.cardBorder))
            gCard.colHead.nameLbl:SetTextColor(unpack(p.muted))
            for _, ch in pairs(gCard.colHead.cols) do
                ch.text:SetTextColor(unpack(p.muted))
            end

            for _, rWrap in ipairs(gCard.rows) do
                local r = rWrap.def
                local rf = rWrap.rowFrame
                local enabled = r.getEnabled == nil or r.getEnabled() == true
                UI:SetSolidColor(rf.bg, unpack((rf.rowIndex or 1) % 2 == 0 and p.rowEven or p.rowOdd))
                if rf.hl then UI:SetSolidColor(rf.hl, unpack(p.rowHover)) end
                rf.title:SetTextColor(unpack(enabled and p.text or p.disabled))
                if rf.sizeBar then rf.sizeBar:ApplyTheme(p) end
                if rf.cfgBtn then rf.cfgBtn.tex:SetVertexColor(unpack(rWrap.expanded and p.accent or {1, 1, 1, 1})) end
                ApplyNavButtonTheme(rf.navBtn, p)
                if rWrap.drawer then
                    UI:SetSolidColor(rWrap.drawer.bg, unpack(p.drawerBg))
                    if rWrap.drawer.bar then UI:SetSolidColor(rWrap.drawer.bar, unpack(p.accent)) end
                end

                for _, er in ipairs(rWrap.extraRows) do
                    if er.ApplyTheme then er:ApplyTheme(p) end
                end
            end
        end
    end

    function holder:Refresh()
        local p = UI:GetPalette(win)
        self:ApplyTheme(p)
        if summaryText and tab.summaryFunc then summaryText:SetText(tab.summaryFunc()) end
        for _, gCard in ipairs(self.groups) do
            local state, active, total = gCard:GetGroupState()
            gCard.head.check.d4Partial = state == "some"
            gCard.head.check:SetChecked(state ~= "none")
            if p.native then
                local ct = gCard.head.check.GetCheckedTexture and gCard.head.check:GetCheckedTexture()
                if ct then
                    ct:SetDesaturated(state == "some")
                    ct:SetAlpha(state == "some" and 0.55 or 1)
                end
            elseif gCard.head.check.d4RefreshSkin then
                gCard.head.check.d4RefreshSkin()
            end

            if total ~= nil and total > 0 then
                gCard.head.count:SetText(string.format("%d/%d", active or 0, total))
            else
                gCard.head.count:SetText("")
            end

            for _, rWrap in ipairs(gCard.rows) do
                local r = rWrap.def
                local rf = rWrap.rowFrame
                local enabled = r.getEnabled == nil or r.getEnabled() == true
                if rf.icon then
                    rf.icon:SetDesaturated(not enabled)
                    rf.icon:SetAlpha(enabled and 1 or 0.45)
                end

                rf.title:SetTextColor(unpack(enabled and p.text or p.disabled))
                if rf.zoneCB then rf.zoneCB:SetChecked(r.getZone() == true) end
                if rf.azerothCB then rf.azerothCB:SetChecked(r.getAzeroth() == true) end
                if rf.minimapCB then rf.minimapCB:SetChecked(r.getMinimap() == true) end
                if rf.sizeBar then
                    rf.sizeBar:SetValue(r.getSize())
                    rf.sizeBar:SetEnabledState(enabled)
                end

                if rf.cfgBtn then
                    if rWrap.expanded then
                        rf.cfgBtn.tex:SetVertexColor(unpack(p.accent))
                    else
                        rf.cfgBtn.tex:SetVertexColor(1, 1, 1, 1)
                    end
                end

                for _, er in ipairs(rWrap.extraRows) do
                    if er.Refresh then er:Refresh() end
                end
            end
        end
    end

    function holder:OnFilter(query)
        self.filterText = string.lower(query or "")
        local anyMatch = self.filterText == ""
        for _, gCard in ipairs(self.groups) do
            local grpMatch = self.filterText == "" or string.find(string.lower(UI:Text(gCard.def.label)), self.filterText, 1, true) ~= nil
            local gAny = false
            for _, rWrap in ipairs(gCard.rows) do
                rWrap.matched = grpMatch or string.find(rWrap.searchText, self.filterText, 1, true) ~= nil
                if rWrap.matched then
                    gAny = true
                    anyMatch = true
                end
            end

            gCard.matched = gAny
        end

        self.hasFilterMatch = anyMatch
    end

    function holder:HasFilterMatch()
        return self.hasFilterMatch == true
    end

    local function LayoutMatrixGroup(gCard, w, y, searching)
        if searching and not gCard.matched then
            gCard:Hide()

            return y
        end

        gCard:ClearAllPoints()
        gCard:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -y)
        gCard:SetWidth(w)
        local open = searching or not gCard.collapsed
        local p = UI:GetPalette(win)
        if p.native ~= true and UI.MEDIA ~= nil then
            gCard.head.chev:SetTexture(UI.MEDIA .. "chevron")
            gCard.head.chev:SetVertexColor(p.muted[1], p.muted[2], p.muted[3], 1)
            pcall(gCard.head.chev.SetRotation, gCard.head.chev, open and 0 or (math.pi / 2))
        else
            gCard.head.chev:SetTexture(open and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
            gCard.head.chev:SetVertexColor(1, 1, 1, 1)
            pcall(gCard.head.chev.SetRotation, gCard.head.chev, 0)
        end
        local gy = 1 + MATRIX_HEAD_H
        if not open then
            gCard.colHead:Hide()
            for _, rWrap in ipairs(gCard.rows) do
                rWrap:Hide()
            end

            gCard:SetHeight(gy + 1)
            gCard:Show()

            return y + gy + 1 + MATRIX_GROUP_GAP
        end

        gCard.colHead:Show()
        gy = gy + MATRIX_COLHEAD_H
        for _, rWrap in ipairs(gCard.rows) do
            if searching and not rWrap.matched then
                rWrap:Hide()
            else
                local rh = MATRIX_ROW_H
                if rWrap.drawer then
                    local showDrawer = rWrap.expanded or (searching and rWrap.matched)
                    rWrap.drawer:SetShown(showDrawer)
                    if showDrawer then rh = rh + rWrap.drawer:GetHeight() + 3 end
                end

                rWrap:ClearAllPoints()
                rWrap:SetPoint("TOPLEFT", gCard, "TOPLEFT", 1, -gy)
                rWrap:SetPoint("TOPRIGHT", gCard, "TOPRIGHT", -1, -gy)
                rWrap:SetHeight(rh)
                rWrap:Show()
                gy = gy + rh
            end
        end

        gy = gy + 2
        gCard:SetHeight(gy)
        gCard:Show()

        return y + gy + MATRIX_GROUP_GAP
    end

    function holder:OnLayout(availWidth)
        local w = math.max(320, availWidth or self:GetWidth())
        self:SetWidth(w)
        local y = toolbarH
        local searching = self.filterText ~= ""
        for _, gCard in ipairs(self.groups) do
            y = LayoutMatrixGroup(gCard, w, y, searching)
        end

        local totalH = math.max(24, y)
        self:SetHeight(totalH)

        return totalH
    end

    function holder:UpdateLabel()
        for _, btn in ipairs(actionBtns) do
            btn:SetLabelText(UI:Text(btn.act.label))
        end

        for _, gCard in ipairs(self.groups) do
            gCard.head.title:SetText(UI:Text(gCard.def.label))
            if gCard.head.actionBtn and gCard.def.action then gCard.head.actionBtn:SetLabelText(UI:Text(gCard.def.action.label)) end
            gCard.colHead.nameLbl:SetText(UI:Text(cols.nameLabel or "LID_CATEGORY"))
            for _, ch in pairs(gCard.colHead.cols) do
                ch.text:SetText(UI:Text(ch.textKey))
            end

            for _, rWrap in ipairs(gCard.rows) do
                rWrap.rowFrame.title:SetText(UI:Text(rWrap.def.label))
                for _, er in ipairs(rWrap.extraRows) do
                    if er.UpdateLabel then er:UpdateLabel() end
                end
            end
        end

        self:Refresh()
    end

    holder:Refresh()
    local totalH = holder:OnLayout(math.max(320, win.contentWidth - 8))
    local element = UI:Add(win, holder, totalH, UI:Text(tab.label or "LID_MAPICONS"), true, keywords, tab.added, tab)
    holder.uiElement = element
    win.iconMatrices = win.iconMatrices or {}
    tinsert(win.iconMatrices, holder)

    return holder
end
