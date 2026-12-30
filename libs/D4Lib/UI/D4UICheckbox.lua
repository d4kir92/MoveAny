local _, D4 = ...
local UI = D4.UI

function UI.WindowMixin:AddCheckbox(tab)
    tab = tab or {}
    local win = self
    local name = UI:NextName(win, "Checkbox")
    local holder = CreateFrame("Frame", name .. "Holder", win.content)
    holder:SetSize(math.max(1, win.contentWidth - 8), UI.ROW)
    local cb = D4:CreateCheckButton(name, holder)
    cb:SetSize(UI.ROW, UI.ROW)
    cb:SetHitRectInsets(0, 0, 0, 0)
    cb:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
    cb:SetChecked(tab.value == true or tab.value == 1)
    cb.Label = cb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    cb.Label:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    cb.holder = holder
    holder.Label = cb.Label
    local text = UI:Text(tab.label)
    if tab.textFunc then text = tab.textFunc(cb) or text end
    cb.Label:SetText(text)
    local row = nil
    if tab.onClick then
        row = D4:CreateButton(name .. "Row", holder, true)
        row:SetPoint("TOPLEFT", cb, "TOPRIGHT", 0, 0)
        row:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", 0, 0)
        row:RegisterForClicks("LeftButtonDown", "RightButtonDown")
        row:SetScript("OnClick", function(sel, button) tab.onClick(button, cb) end)
        cb.row = row
    end

    local element = UI:Add(win, holder, UI.ROW, text, true, tab.search, tab.added, tab)
    cb.uiElement = element
    element.checkbox = cb
    element.whatsNewControl = tab.whatsNewControl
    if tab.tooltip or tab.tooltipTitle then
        local tooltipTarget = row or cb
        if not row then
            local function UpdateHitRect()
                local w = holder:GetWidth() or UI.ROW
                if tab.onReset then w = math.max(UI.ROW, w - 68) end
                cb:SetHitRectInsets(0, math.min(0, UI.ROW - w), 0, 0)
            end

            UpdateHitRect()
            holder:HookScript("OnSizeChanged", UpdateHitRect)
        end

        UI:AttachTooltip({tooltipTarget, holder}, tab.tooltipTitle, tab.tooltip)
    end

    function cb:UpdateLabel()
        local newText = UI:Text(tab.label)
        if tab.textFunc then newText = tab.textFunc(cb) or "" end
        cb.Label:SetText(newText)
        UI:SetLabel(element, newText)
    end

    local resetBtn = nil
    if tab.onReset then
        resetBtn = D4:CreateButton(name .. "Reset", holder)
        resetBtn:SetSize(64, 20)
        resetBtn:SetPoint("RIGHT", holder, "RIGHT", 0, 0)
        resetBtn:SetText(RESET or "Reset")
        if win.SkinButton then win:SkinButton(resetBtn) end
        resetBtn:SetEnabled(tab.isCustom == true)
        resetBtn:SetScript("OnClick", function() tab.onReset(cb) end)
        cb.resetButton = resetBtn
    end

    function cb:SetResetEnabled(enabled)
        if resetBtn then resetBtn:SetEnabled(enabled == true) end
    end

    local oldSetEnabled = cb.SetEnabled
    function cb:SetEnabled(value)
        oldSetEnabled(self, value)
        if resetBtn and not value then resetBtn:SetEnabled(false) end
        if row == nil then return end
        if value then
            row:Enable()
        else
            row:Disable()
        end
    end

    cb:SetScript(
        "OnClick",
        function(sel)
            local value = false
            if sel:GetChecked() then value = true end
            if tab.func then tab.func(value, sel) end
            cb:UpdateLabel()
        end
    )

    if win.SkinCheckButton then win:SkinCheckButton(cb) end

    return cb
end
