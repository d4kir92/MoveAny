local _, D4 = ...
local UI = D4.UI
local HEIGHT = 46
local BOXHEIGHT = 22

function UI.WindowMixin:AddEditbox(tab)
    tab = tab or {}
    local win = self
    local name = UI:NextName(win, "Editbox")
    local text = UI:Text(tab.label)
    local holder = CreateFrame("Frame", name, win.content)
    holder:SetSize(math.max(1, win.contentWidth - 8), HEIGHT)
    holder.Label = holder:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    holder.Label:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
    holder.Label:SetJustifyH("LEFT")
    holder.Label:SetText(text)
    local box = CreateFrame("EditBox", name .. "Box", holder, "InputBoxTemplate")
    box:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", 6, 0)
    box:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -6, 0)
    box:SetHeight(BOXHEIGHT)
    box:SetAutoFocus(false)
    box:SetMaxLetters(tab.maxLetters or 0)
    if tab.numeric then box:SetNumeric(true) end
    box.value = tab.value or ""
    box:SetText(box.value)
    if tab.placeholder then
        box.Hint = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        box.Hint:SetPoint("LEFT", box, "LEFT", 4, 0)
        box.Hint:SetPoint("RIGHT", box, "RIGHT", -4, 0)
        box.Hint:SetJustifyH("LEFT")
        box.Hint:SetText(UI:Text(tab.placeholder))
    end

    local function UpdateHint(value)
        if box.Hint == nil then return end
        if value == "" then
            box.Hint:Show()
        else
            box.Hint:Hide()
        end
    end

    UpdateHint(box.value)
    box:SetScript(
        "OnTextChanged",
        function(sel)
            local value = sel:GetText()
            UpdateHint(value)
            if value == sel.value then return end
            sel.value = value
            holder.value = value
            if tab.func then tab.func(value, sel) end
        end
    )

    box:SetScript(
        "OnEscapePressed",
        function(sel)
            sel:SetText(sel.value or "")
            sel:ClearFocus()
        end
    )

    box:SetScript("OnEnterPressed", function(sel) sel:ClearFocus() end)
    holder.value = box.value
    holder.control = box
    function holder:SetValue(value)
        value = value or ""
        box.value = value
        holder.value = value
        box:SetText(value)
        UpdateHint(value)
    end

    function holder:SetEnabled(value)
        local enabled = value == true
        if box.SetEnabled then
            box:SetEnabled(enabled)
        elseif enabled then
            box:Enable()
        else
            box:Disable()
        end

        box:EnableMouse(enabled)
        if not enabled then box:ClearFocus() end
    end

    local element = UI:Add(win, holder, HEIGHT, text, true, tab.search, tab.added, tab)
    function holder:UpdateLabel()
        local newText = UI:Text(tab.label)
        holder.Label:SetText(newText)
        UI:SetLabel(element, newText)
        if box.Hint and tab.placeholder then box.Hint:SetText(UI:Text(tab.placeholder)) end
    end

    if tab.tooltip then
        local function HideTooltip(sel)
            if GameTooltip:GetOwner() == sel then GameTooltip:Hide() end
        end

        box:HookScript("OnEnter", function(sel)
            GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
            GameTooltip:SetText(UI:Text(tab.tooltip), 1, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        box:HookScript("OnLeave", HideTooltip)
        box:HookScript("OnHide", HideTooltip)
    end

    if win.SkinEditBox then win:SkinEditBox(box, false) end

    return holder
end
