local _, D4 = ...
local UI = D4.UI

local function GetButtonTextWidth(btn, fallback)
    if btn == nil then return fallback or 120 end
    if btn.GetTextWidth then return btn:GetTextWidth() or fallback or 120 end
    local fs = btn.GetFontString and btn:GetFontString() or btn.Text
    if fs and fs.GetStringWidth then return fs:GetStringWidth() or fallback or 120 end

    return fallback or 120
end

function D4:CreateUIWizard(tab)
    tab = tab or {}
    local width = tab.width or 520
    local height = tab.height or 440
    local name = tab.name or "D4UIWizard"
    local win = D4:CreateUIWindowFrame(name, UIParent, D4:GetWoWBuild() ~= "RETAIL" and "BasicFrameTemplateWithInset" or nil)
    win:SetSize(width, height)
    win:SetPoint("CENTER")
    win:SetFrameStrata("DIALOG")
    win:SetToplevel(true)
    win:SetMovable(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    if win.CloseButton then win.CloseButton:SetScript("OnClick", function() win:Hide() end) end
    if not D4:IsGamepadUI() and UISpecialFrames and not tContains(UISpecialFrames, name) then tinsert(UISpecialFrames, name) end

    local wizard = {
        ["win"] = win,
        ["steps"] = tab.steps or {},
        ["stepIndex"] = 1,
        ["panels"] = {},
        ["groups"] = {},
        ["finished"] = false,
    }

    local titleText = UI:Text(tab.title)
    if win.SetTitle then
        win:SetTitle(titleText)
    elseif win.TitleText then
        win.TitleText:SetText(titleText)
    end

    local header = CreateFrame("Frame", nil, win)
    header:SetPoint("TOPLEFT", win, "TOPLEFT", 18, -34)
    header:SetPoint("TOPRIGHT", win, "TOPRIGHT", -18, -34)
    header:SetHeight(42)

    local stepBadge = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    stepBadge:SetPoint("TOPRIGHT", header, "TOPRIGHT", 0, -2)
    stepBadge:SetTextColor(0.75, 0.75, 0.75)

    local stepTitle = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    stepTitle:SetPoint("TOPLEFT", header, "TOPLEFT", 0, 0)
    stepTitle:SetPoint("RIGHT", stepBadge, "LEFT", -8, 0)
    stepTitle:SetJustifyH("LEFT")

    local stepDesc = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    stepDesc:SetPoint("TOPLEFT", stepTitle, "BOTTOMLEFT", 0, -4)
    stepDesc:SetPoint("TOPRIGHT", header, "TOPRIGHT", 0, -20)
    stepDesc:SetJustifyH("LEFT")
    stepDesc:SetWordWrap(true)
    stepDesc:SetTextColor(0.82, 0.82, 0.82)

    local sep = win:CreateTexture(nil, "ARTWORK")
    sep:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -2)
    sep:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", 0, -2)
    sep:SetHeight(1)
    UI:SetSolidColor(sep, 1, 0.82, 0, 0.35)

    local body = CreateFrame("Frame", nil, win)
    body:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -10)
    body:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -18, 46)
    wizard.body = body

    local footerSep = win:CreateTexture(nil, "ARTWORK")
    footerSep:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 18, 42)
    footerSep:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -18, 42)
    footerSep:SetHeight(1)
    UI:SetSolidColor(footerSep, 1, 0.82, 0, 0.25)

    local backBtn = D4:CreateButton(name .. "Back", win)
    backBtn:SetSize(96, 24)
    backBtn:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 18, 12)
    backBtn:SetText(UI:Text("LID_BACK"))

    local nextBtn = D4:CreateButton(name .. "Next", win)
    nextBtn:SetSize(110, 24)
    nextBtn:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -18, 12)
    nextBtn:SetText(UI:Text("LID_NEXT"))

    local extraBtn = nil
    if tab.extraFinish then
        extraBtn = D4:CreateButton(name .. "ExtraFinish", win)
        extraBtn:SetHeight(24)
        extraBtn:SetText(UI:Text(tab.extraFinish.label))
        extraBtn:SetWidth(math.max(140, math.ceil(GetButtonTextWidth(extraBtn, 120) + 24)))
        extraBtn:SetPoint("RIGHT", nextBtn, "LEFT", -8, 0)
        extraBtn:SetScript(
            "OnClick",
            function()
                wizard.finished = true
                if tab.onFinish then tab.onFinish(wizard) end
                win:Hide()
                if tab.extraFinish.func then tab.extraFinish.func(wizard) end
            end
        )
        extraBtn:Hide()
    end

    function wizard:CreateChoiceGroup(parent, spec)
        local group = UI:BuildChoiceCards(parent, spec, width - 36)
        tinsert(self.groups, group)

        return group
    end

    local function UpdateStep()
        local count = #wizard.steps
        if count == 0 then return end
        local idx = math.max(1, math.min(count, wizard.stepIndex))
        wizard.stepIndex = idx
        local step = wizard.steps[idx]
        stepTitle:SetText(UI:Text(step.title))
        stepDesc:SetText(UI:Text(step.subtitle))
        if count > 1 then
            stepBadge:SetText(format(UI:Text("LID_STEPOF"), idx, count))
            stepBadge:Show()
        else
            stepBadge:Hide()
        end

        for i = 1, count do
            local panel = wizard.panels[i]
            if panel ~= nil then panel:SetShown(i == idx) end
        end

        backBtn:SetShown(idx > 1)
        if idx < count then
            nextBtn:SetText(UI:Text("LID_NEXT"))
            if extraBtn then extraBtn:Hide() end
        else
            nextBtn:SetText(UI:Text(tab.finishLabel or "LID_FINISH"))
            if extraBtn then extraBtn:Show() end
        end

        if step.onShow and wizard.panels[idx] then step.onShow(wizard.panels[idx], wizard) end
    end

    for i, step in ipairs(wizard.steps) do
        local panel = CreateFrame("Frame", nil, body)
        panel:SetAllPoints(body)
        panel:Hide()
        wizard.panels[i] = panel
        if step.build then step.build(panel, wizard) end
    end

    backBtn:SetScript(
        "OnClick",
        function()
            wizard.stepIndex = math.max(1, wizard.stepIndex - 1)
            UpdateStep()
        end
    )

    nextBtn:SetScript(
        "OnClick",
        function()
            if wizard.stepIndex < #wizard.steps then
                wizard.stepIndex = wizard.stepIndex + 1
                UpdateStep()
            else
                wizard.finished = true
                if tab.onFinish then tab.onFinish(wizard) end
                win:Hide()
            end
        end
    )

    win:SetScript(
        "OnHide",
        function()
            if tab.onClose then tab.onClose(wizard, wizard.finished) end
            wizard.finished = false
        end
    )

    function wizard:ShowStep(idx)
        self.stepIndex = idx or 1
        UpdateStep()
    end

    function wizard:Open(startStep)
        self.finished = false
        self.stepIndex = startStep or 1
        self:RefreshLanguage()
        UpdateStep()
        win:ClearAllPoints()
        win:SetPoint("CENTER")
        win:Show()
        win:Raise()
    end

    function wizard:RefreshLanguage()
        local newTitle = UI:Text(tab.title)
        if win.SetTitle then
            win:SetTitle(newTitle)
        elseif win.TitleText then
            win.TitleText:SetText(newTitle)
        end

        backBtn:SetText(UI:Text("LID_BACK"))
        if extraBtn and tab.extraFinish then
            extraBtn:SetText(UI:Text(tab.extraFinish.label))
            extraBtn:SetWidth(math.max(140, math.ceil(GetButtonTextWidth(extraBtn, 120) + 24)))
        end

        for _, group in ipairs(self.groups) do
            if group.UpdateLabel then group:UpdateLabel() end
        end

        UpdateStep()
    end

    win:Hide()

    return wizard
end
