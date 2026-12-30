local _, D4 = ...
local UI = D4.UI
local SWATCH = 20

local function Clamp(value, fallback)
    value = tonumber(value)
    if value == nil then return fallback end
    if value < 0 then return 0 end
    if value > 1 then return 1 end

    return value
end

local function ReadColor(value)
    if type(value) ~= "table" then return 1, 1, 1, 1 end
    local r = Clamp(value.r or value.R or value[1], 1)
    local g = Clamp(value.g or value.G or value[2], 1)
    local b = Clamp(value.b or value.B or value[3], 1)
    local a = Clamp(value.a or value.A or value[4], 1)

    return r, g, b, a
end

local function GetDefaultTag()
    local translated = D4.Trans and D4:Trans("LID_DEFAULT") or nil
    if type(translated) == "string" and translated ~= "" and translated ~= "LID_DEFAULT" then return translated end
    return DEFAULT or "Default"
end

function UI.WindowMixin:AddColorPicker(tab)
    tab = tab or {}
    local win = self
    local name = UI:NextName(win, "ColorPicker")
    local text = UI:Text(tab.label)
    local hasOpacity = tab.hasOpacity ~= false
    local holder = CreateFrame("Frame", name, win.content)
    holder:SetSize(math.max(1, win.contentWidth - 8), UI.ROW)
    local swatch = CreateFrame("Button", name .. "Swatch", holder)
    swatch:SetSize(SWATCH, SWATCH)
    swatch:SetPoint("LEFT", holder, "LEFT", 0, 0)
    swatch.SwatchBg = swatch:CreateTexture(nil, "BACKGROUND")
    swatch.SwatchBg:SetSize(SWATCH - 2, SWATCH - 2)
    swatch.SwatchBg:SetPoint("CENTER", swatch, "CENTER", 0, 0)
    UI:SetSolidColor(swatch.SwatchBg, 1, 1, 1, 1)
    swatch.InnerBorder = swatch:CreateTexture(nil, "BORDER")
    swatch.InnerBorder:SetSize(SWATCH - 4, SWATCH - 4)
    swatch.InnerBorder:SetPoint("CENTER", swatch, "CENTER", 0, 0)
    UI:SetSolidColor(swatch.InnerBorder, 0, 0, 0, 1)
    swatch.Color = swatch:CreateTexture(nil, "ARTWORK")
    swatch.Color:SetSize(SWATCH - 6, SWATCH - 6)
    swatch.Color:SetPoint("CENTER", swatch, "CENTER", 0, 0)
    local highlight = swatch:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(swatch)
    UI:SetSolidColor(highlight, 1, 1, 1, 0.2)
    holder.Label = holder:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    holder.Label:SetPoint("LEFT", swatch, "RIGHT", 6, 0)
    holder.Label:SetJustifyH("LEFT")
    holder.control = swatch
    swatch.holder = holder
    local resetBtn = nil
    local function UpdateLabelText()
        text = UI:Text(tab.label)
        if resetBtn and not holder.isCustom then
            holder.Label:SetText(text .. " |cff9d9d9d(" .. GetDefaultTag() .. ")|r")
        else
            holder.Label:SetText(text)
        end
    end

    if tab.onReset then
        resetBtn = D4:CreateButton(name .. "Reset", holder)
        resetBtn:SetSize(64, 20)
        resetBtn:SetPoint("RIGHT", holder, "RIGHT", 0, 0)
        resetBtn:SetText(RESET or "Reset")
        if win.SkinButton then win:SkinButton(resetBtn) end
        holder.Label:SetPoint("RIGHT", resetBtn, "LEFT", -6, 0)
        holder.resetButton = resetBtn
    end

    local function Refresh()
        UI:SetSolidColor(swatch.Color, holder.r, holder.g, holder.b, holder.a)
    end

    function holder:SetValue(r, g, b, a)
        self.r = Clamp(r, 1)
        self.g = Clamp(g, 1)
        self.b = Clamp(b, 1)
        self.a = Clamp(a, 1)
        if not hasOpacity then self.a = 1 end
        Refresh()
    end

    function holder:SetResetEnabled(enabled)
        self.isCustom = enabled == true
        UpdateLabelText()
        if resetBtn then resetBtn:SetEnabled(self.isCustom) end
    end

    function holder:SetEnabled(value)
        swatch:SetEnabled(value == true)
        if resetBtn then resetBtn:SetEnabled(value == true and self.isCustom) end
    end

    function holder:UpdateLabel()
        UpdateLabelText()
        if resetBtn then resetBtn:SetText(RESET or "Reset") end
        if self.uiElement then UI:SetLabel(self.uiElement, text) end
    end

    holder.isCustom = tab.isCustom == true
    UpdateLabelText()
    if resetBtn then
        resetBtn:SetEnabled(holder.isCustom)
        resetBtn:SetScript(
            "OnClick",
            function()
                holder:SetValue(ReadColor(tab.defaultColor))
                holder:SetResetEnabled(false)
                tab.onReset(holder)
            end
        )
    end

    holder:SetValue(ReadColor(tab.value))
    local function Commit(r, g, b, a)
        holder:SetValue(r, g, b, a)
        if resetBtn then holder:SetResetEnabled(true) end
        if tab.func then tab.func(holder.r, holder.g, holder.b, holder.a) end
    end

    swatch:SetScript(
        "OnClick",
        function()
            if ColorPickerFrame == nil then
                D4:MSG("[D4UI][AddColorPicker] Missing ColorPicker")

                return
            end

            local origR, origG, origB, origA = holder.r, holder.g, holder.b, holder.a
            local origCustom = holder.isCustom
            local legacy = ColorPickerFrame.SetupColorPickerAndShow == nil
            local opacity = legacy and (1 - origA) or origA
            D4:ShowColorPicker(
                origR,
                origG,
                origB,
                opacity,
                function()
                    local alpha = 1
                    if ColorPickerFrame.GetColorAlpha then
                        alpha = ColorPickerFrame:GetColorAlpha()
                    elseif OpacitySliderFrame then
                        alpha = OpacitySliderFrame:GetValue()
                    end

                    if legacy then alpha = 1 - alpha end
                    if not hasOpacity then alpha = 1 end
                    local r, g, b = ColorPickerFrame:GetColorRGB()
                    Commit(r, g, b, alpha)
                end,
                function()
                    if resetBtn and not origCustom then
                        holder:SetValue(origR, origG, origB, origA)
                        holder:SetResetEnabled(false)
                        tab.onReset(holder)
                    else
                        Commit(origR, origG, origB, origA)
                    end
                end,
                hasOpacity
            )
        end
    )

    local element = UI:Add(win, holder, UI.ROW, text, true, tab.search, tab.added, tab)
    holder.uiElement = element

    return holder
end
