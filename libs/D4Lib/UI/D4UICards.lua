local _, D4 = ...
local UI = D4.UI
local CARD_GAP = 8
local CHECK_TEX = "Interface\\RaidFrame\\ReadyCheck-Ready"
local GEAR_ATLAS = "QuestLog-icon-setting"
local GEAR_TEX = "Interface\\Buttons\\UI-OptionsButton"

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

    return edges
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
        local choice = card.choice
        local disabledInfo = holder.disabledMap[choice.value]
        local isDisabled = not holder.enabled or choice.disabled == true or (disabledInfo and disabledInfo.disabled == true)
        local isSelected = holder.value == choice.value
        card.isDisabled = isDisabled
        if isSelected then
            UI:SetSolidColor(card.bg, 0.22, 0.18, 0.06, 0.85)
            card.border:SetColor(1, 0.82, 0, 0.95)
            card.check:Show()
        else
            UI:SetSolidColor(card.bg, 0.08, 0.08, 0.09, 0.78)
            card.border:SetColor(0.35, 0.35, 0.38, 0.85)
            card.check:Hide()
        end

        if card.preview then
            if card.preview.SetDesaturated then card.preview:SetDesaturated(isDisabled) end
            card.preview:SetAlpha(isDisabled and 0.45 or 1)
        end

        if isDisabled then
            card.title:SetTextColor(0.55, 0.55, 0.55)
            card.desc:SetTextColor(0.5, 0.5, 0.5)
        elseif isSelected then
            card.title:SetTextColor(1, 0.88, 0.35)
            card.desc:SetTextColor(0.92, 0.92, 0.92)
        else
            card.title:SetTextColor(1, 1, 1)
            card.desc:SetTextColor(0.75, 0.75, 0.75)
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
        for _, card in ipairs(holder.cards) do
            UpdateCardVisual(card)
        end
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
        local mod = card.mod
        local enabled = true
        if mod.getEnabled then enabled = mod.getEnabled() == true end
        if card.check then card.check:SetChecked(enabled) end
        if enabled then
            UI:SetSolidColor(card.bg, 0.09, 0.09, 0.11, 0.82)
            card.border:SetColor(0.45, 0.4, 0.22, 0.75)
            card.title:SetTextColor(1, 0.85, 0.25)
            card.desc:SetTextColor(0.8, 0.8, 0.8)
            if card.icon and card.icon.SetDesaturated then card.icon:SetDesaturated(false) end
        else
            UI:SetSolidColor(card.bg, 0.05, 0.05, 0.06, 0.7)
            card.border:SetColor(0.25, 0.25, 0.28, 0.7)
            card.title:SetTextColor(0.55, 0.55, 0.55)
            card.desc:SetTextColor(0.48, 0.48, 0.48)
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
        for _, card in ipairs(self.cards) do
            RefreshCard(card)
        end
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
