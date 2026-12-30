local _, D4 = ...
local X = 0
local Y = 0
local PARENT = nil
local TAB = nil
local TABIsNil = false
function D4:GetName(frame, bStr)
    if frame == nil then
        if bStr then
            return ""
        else
            return nil
        end
    end

    if type(frame) == "table" and type(frame.GetName) == "function" then
        local ok, name = pcall(frame.GetName, frame)
        if ok and name ~= nil then return name end
    end

    if bStr then
        return ""
    else
        return nil
    end
end

function D4:GetParent(frame)
    if frame == nil then return nil end
    if type(frame) == "table" and type(frame.GetParent) == "function" then
        local ok, parent = pcall(frame.GetParent, frame)
        if ok then return parent end
    end

    return nil
end

function D4:GetText(frame)
    if frame == nil then return nil end
    if type(frame) == "table" and type(frame.GetText) == "function" then
        local ok, text = pcall(frame.GetText, frame)
        if ok then return text end
    end

    return nil
end

local function ApplyClampedToScreen(frame, value)
    if frame == nil then return false end
    if InCombatLockdown() and frame:IsProtected() then return false end
    if type(frame) == "table" and type(frame.SetClampedToScreen) == "function" then
        frame:SetClampedToScreen(value)
        return true
    end
end

function D4:SetClampedToScreen(frame, value, from)
    if frame == nil then return end
    if value == nil then return end
    local ok = pcall(ApplyClampedToScreen, frame, value)
    return ok
end

function D4:TrySetParent(frame, parent)
    if frame == nil then
        D4:INFO("[D4] Missing Frame for TrySetParent", frame)
        return false
    end

    if parent == nil then
        D4:INFO("[D4] Missing Parent for TrySetParent", parent)
        return false
    end

    if frame:IsProtected() and InCombatLockdown() then return false end
    if type(frame) == "table" and type(frame.SetParent) == "function" then
        local ok = pcall(frame.SetParent, frame, parent)
        if ok then return true end
        return false
    end

    return true
end

function D4:TrySetScale(frame, scale)
    if frame == nil then
        D4:INFO("[D4] Missing Frame for TrySetScale", frame)
        return false
    end

    if scale == nil then
        D4:INFO("[D4] Missing Scale for TrySetScale", scale)
        return false
    end

    if frame:IsProtected() and InCombatLockdown() then return false end
    if type(frame) == "table" and type(frame.SetScale) == "function" then
        local ok = pcall(frame.SetScale, frame, scale)
        if ok then return true end
        return false
    end

    return true
end

function D4:TryRun(callback, ...)
    if callback == nil then return end
    local ok, ret = pcall(callback, ...)
    if ok then return ret end
    return nil
end

function D4:TrySec(callback, ...)
    if callback == nil then return end
    local ok, ret = securecall(function(...) return callback(...) end, ...)
    if ok then return ret end
    return nil
end

function D4:SetFontSize(element, fontSize, newFontFlags)
    if not element then return end
    if element.GetFont == nil then return end
    if not fontSize then return end
    local fontType, _, fontFlags = element:GetFont()
    if fontType == nil then
        D4:MSG("SetFontSize FAILED #1:", D4:GetName(element))
        return
    end

    element:SetFont(fontType, fontSize, newFontFlags or fontFlags)
end

function D4:AddCategory(tab)
    if tab.parent == nil then
        D4:MSG("[D4] Missing Parent for AddCategory")
        return
    end

    tab.sw = tab.sw or 25
    tab.sh = tab.sh or 25
    tab.pTab = tab.pTab or {"CENTER"}
    tab.parent.f = tab.parent:CreateFontString(nil, nil, "GameFontNormal")
    tab.parent.f:SetPoint(unpack(tab.pTab))
    if tab.key and tab.name and tab.name == "" then D4:INFO("[D4][AddCategory] " .. tab.key .. " has no name") end
    tab.parent.f:SetText(D4:Trans("LID_" .. tab.name))
end

function D4:CreateCheckbox(tab, text)
    if tab.parent == nil then
        D4:MSG("[D4] Missing Parent for CreateCheckbox")
        return
    end

    if text == nil then text = true end
    tab.sw = tab.sw or 25
    tab.sh = tab.sh or 25
    tab.pTab = tab.pTab or {"CENTER"}
    tab.value = tab.value or nil
    local cb = D4:CreateCheckButton(tab.name, tab.parent)
    cb:SetSize(tab.sw, tab.sh)
    cb:SetPoint(unpack(tab.pTab))
    if tab.value == true or tab.value == 1 then
        cb:SetChecked(true)
    else
        cb:SetChecked(false)
    end

    cb:SetHitRectInsets(0, 0, 0, 0)
    cb:SetScript("OnClick", function(sel) tab:funcV(sel:GetChecked()) end)
    if text then
        cb.f = cb:CreateFontString(nil, nil, "GameFontNormal")
        cb.f:SetPoint("LEFT", cb, "RIGHT", 0, 0)
        if tab.key and tab.name and tab.name == "" then D4:INFO("[D4][CreateCheckbox] " .. tab.key .. " has no name") end
        cb.f:SetText(D4:Trans("LID_" .. tab.name))
    end
    return cb
end

function D4:CreateCheckboxForCVAR(tab)
    if tab.name == nil then
        D4:MSG("[D4] Missing name for [CreateCheckboxForCVAR]")
        return
    end

    if tab.parent == nil then
        D4:MSG("[D4] Missing Parent for CreateCheckbox")
        return
    end

    tab.sw = tab.sw or 25
    tab.sh = tab.sh or 25
    tab.pTab = tab.pTab or {"CENTER"}
    tab.value = tab.value or nil
    local cb = D4:CreateCheckbox(tab)
    if cb then
        local cb2 = D4:CreateCheckButton(tab.name, tab.parent)
        cb2:SetSize(tab.sw, tab.sh)
        local p1, p2, p3 = unpack(tab.pTab)
        cb2:SetPoint(p1, p2 + 25, p3)
        cb2:SetChecked(tab.value2)
        cb2:SetScript("OnClick", function(sel) tab:funcV2(sel:GetChecked()) end)
        cb.f:SetPoint("LEFT", cb, "RIGHT", 25, 0)
        return cb
    end
    return nil
end

function D4:CreateSliderForCVAR(tab)
    if tab.name == nil then
        D4:MSG("[D4] Missing name for [CreateSliderForCVAR]")
        return
    end

    tab.sw = tab.sw or 25
    tab.sh = tab.sh or 25
    tab.parent = tab.parent or UIParent
    tab.pTab = tab.pTab or "CENTER"
    tab.value = tab.value or nil
    local cb = D4:CreateCheckbox(tab, false)
    tab.sw = 430
    tab.value = tab.value2
    tab.key = tab.key or tab.name or ""
    tab.pTab = {tab.pTab[1], tab.pTab[2] + 32, tab.pTab[3] - 18}
    tab.defaultValue = tab.defaultValue or nil
    D4:CreateSlider(tab)
    return cb
end

function D4:CreateEditBox(tab)
    if tab.parent == nil then
        D4:MSG("[D4] Missing Parent for CreateEditBox")
        return
    end

    tab.sw = tab.sw or 200
    tab.sh = tab.sh or 25
    tab.pTab = tab.pTab or {"CENTER"}
    tab.value = tab.value or nil
    tab.prefix = tab.prefix or ""
    tab.suffix = tab.suffix or ""
    tab.numeric = tab.numeric or false
    local cb = CreateFrame("EditBox", tab.name, tab.parent, "InputBoxTemplate")
    cb:SetSize(tab.sw, tab.sh)
    cb:SetPoint(unpack(tab.pTab))
    cb:SetText(tab.value)
    cb:SetAutoFocus(false)
    cb:SetNumeric(tab.numeric)
    cb:SetScript("OnTextChanged", function(sel) tab:funcV(sel:GetText()) end)
    cb.f = cb:CreateFontString(nil, nil, "GameFontNormal")
    cb.f:SetPoint("LEFT", cb, "RIGHT", 10, 0)
    if tab.key and tab.name and tab.name == "" then D4:INFO("[D4][CreateEditBox] " .. tab.key .. " has no name") end
    if tab.name and tab.name ~= "" then cb.f:SetText(tab.prefix .. D4:Trans("LID_" .. tab.name) .. tab.suffix) end
    return cb
end

function D4:CreateSlider(tab)
    if tab.parent == nil then
        D4:MSG("[D4] Missing Parent for CreateSlider")
        return
    end

    if tab.key == nil then
        D4:MSG("[D4][CreateSlider] Missing format string:", tab.key, tab.value)
        return
    elseif tab.value == nil or type(tonumber(tab.value)) ~= "number" then
        D4:MSG("[D4][CreateSlider] Missing value:", tab.key, tab.value)
        return
    end

    tab.sw = tab.sw or 200
    tab.sh = tab.sh or 25
    tab.pTab = tab.pTab or {"CENTER"}
    tab.value = tab.value or 1
    tab.vmin = tab.vmin or 1
    tab.vmax = tab.vmax or 1
    tab.steps = tab.steps or 1
    tab.decimals = tab.decimals or 0
    tab.key = tab.key or tab.name or ""
    tab.defaultValue = tab.defaultValue or nil
    local slider = nil
    if DoesTemplateExist and DoesTemplateExist("MinimalSliderTemplate") then
        slider = CreateFrame("Slider", tab.key, tab.parent, "MinimalSliderTemplate")
    elseif DoesTemplateExist and DoesTemplateExist("UISliderTemplate") then
        slider = CreateFrame("Slider", tab.key, tab.parent, "UISliderTemplate")
    else
        slider = CreateFrame("Slider", tab.key, tab.parent, "OptionsSliderTemplate")
    end

    slider:SetSize(tab.sw, 16)
    slider:SetPoint(unpack(tab.pTab))
    if _G[tab.key .. "Low"] then
        slider.Low = _G[tab.key .. "Low"]
    elseif slider.Low == nil then
        slider.Low = slider:CreateFontString(nil, nil, "GameFontNormal")
        slider.Low:SetPoint("BOTTOMLEFT", slider, "BOTTOMLEFT", 0, -12)
        slider.Low:SetTextColor(1, 1, 1)
    end

    if _G[tab.key .. "High"] then
        slider.High = _G[tab.key .. "High"]
    elseif slider.High == nil then
        slider.High = slider:CreateFontString(nil, nil, "GameFontNormal")
        slider.High:SetPoint("BOTTOMRIGHT", slider, "BOTTOMRIGHT", 0, -12)
        slider.High:SetTextColor(1, 1, 1)
    end

    if _G[tab.key .. "High"] then _G[tab.key .. "High"] = slider.High end
    if slider.Text == nil then
        slider.Text = slider:CreateFontString(nil, nil, "GameFontNormal")
        slider.Text:SetPoint("TOP", slider, "TOP", 0, 16)
        slider.Text:SetTextColor(1, 1, 1)
    end

    slider.Low:SetText(tab.vmin)
    slider.High:SetText(tab.vmax)
    if tab.name and tab.key and tab.key == "" then D4:INFO("[D4][CreateSlider] " .. tab.name .. " has no key") end
    local struct = D4:Trans("LID_" .. tab.key)
    if struct and tab.value then
        local text = string.format(struct, tab.value)
        if tab.defaultValue then text = string.format("%s (%s: %s)", text, D4:Trans("LID_DEFAULT"), tab.defaultValue) end
        slider.Text:SetText(text)
    end

    D4:SetFontSize(slider.Low, 10, "THINOUTLINE")
    D4:SetFontSize(slider.High, 10, "THINOUTLINE")
    D4:SetFontSize(slider.Text, 10, "THINOUTLINE")
    slider:SetMinMaxValues(tab.vmin, tab.vmax)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    slider:SetValueStep(tab.steps)
    if tab.value then slider:SetValue(tab.value) end
    slider:SetScript("OnValueChanged", function(sel, val)
        val = string.format("%." .. tab.decimals .. "f", string.format("%." .. tab.decimals .. "f", val / tab.steps) * tab.steps)
        val = tonumber(val)
        if TAB and val ~= TAB[tab.key] then TAB[tab.key] = val end
        if tab.funcV2 then
            tab:funcV2(val)
        elseif tab.funcV then
            tab:funcV(val)
        end

        if tab.func then tab:func(val) end
        local struct2 = D4:Trans("LID_" .. tab.key)
        if struct2 then
            local text = string.format(struct2, val)
            if tab.defaultValue then text = string.format("%s (%s: %s)", text, D4:Trans("LID_DEFAULT"), tab.defaultValue) end
            slider.Text:SetText(text)
        else
            D4:MSG("[D4][CreateSlider][OnValueChanged] Missing format string:", tab.key)
        end
    end)

    if slider.SetText == nil then
        function slider:SetText(text)
            slider.Text:SetText(text)
        end
    end
    return slider
end

function D4:GetColor(name, from)
    if TAB == nil then
        D4:MSG("[D4] [GetColor] Missing TAB", from)
        return 0, 0, 0, 0
    end

    local r = TAB[name .. "_R"] or 0
    local g = TAB[name .. "_G"] or 0
    local b = TAB[name .. "_B"] or 0
    local a = TAB[name .. "_A"] or 0
    return r, g, b, a
end

function D4:SetColor(name, r, g, b, a)
    if TAB == nil then
        D4:MSG("[SetColor] Missing TAB")
        return
    end

    TAB[name .. "_R"] = r or 0
    TAB[name .. "_G"] = g or 0
    TAB[name .. "_B"] = b or 0
    TAB[name .. "_A"] = a or 0
end

function D4:ShowColorPicker(r, g, b, a, changedCallback, revertCallback, hasOpacity)
    if ColorPickerFrame == nil then
        D4:MSG("[ShowColorPicker] Missing ColorPicker")
        return
    end

    local useOpacity = hasOpacity ~= false
    local prev = {r, g, b, a}
    if ColorPickerFrame.SetupColorPickerAndShow then
        local info = {}
        info.swatchFunc = changedCallback
        info.hasOpacity = useOpacity
        info.opacityFunc = changedCallback
        info.cancelFunc = function()
            if type(revertCallback) == "function" then
                revertCallback(prev)
            elseif type(changedCallback) == "function" then
                changedCallback(prev)
            end
        end

        info.r = r
        info.g = g
        info.b = b
        info.opacity = a
        ColorPickerFrame:SetupColorPickerAndShow(info)
    elseif ColorPickerFrame.SetColorRGB then
        ColorPickerFrame.func = nil
        ColorPickerFrame.opacityFunc = nil
        ColorPickerFrame.cancelFunc = nil
        ColorPickerFrame:SetColorRGB(r, g, b)
        ColorPickerFrame.hasOpacity = useOpacity
        ColorPickerFrame.opacity = a
        ColorPickerFrame.previousValues = prev
        ColorPickerFrame.func = changedCallback
        ColorPickerFrame.opacityFunc = changedCallback
        ColorPickerFrame.cancelFunc = revertCallback or changedCallback
        ColorPickerFrame:Hide()
        ColorPickerFrame:Show()
    else
        D4:MSG("[ShowColorPicker] Missing ColorPicker")
    end
end

function D4:AddColorPicker(key, value, func, x, y)
    if TAB == nil then
        D4:MSG("[D4][AddColorPicker] Missing TAB")
        return
    end

    if key and key == "" then
        D4:INFO("[D4][AddColorPicker] has no key")
        return
    end

    if TAB[key .. "_R"] == nil then TAB[key .. "_R"] = value.R end
    if TAB[key .. "_G"] == nil then TAB[key .. "_G"] = value.G end
    if TAB[key .. "_B"] == nil then TAB[key .. "_B"] = value.B end
    if TAB[key .. "_A"] == nil then TAB[key .. "_A"] = value.A end
    local btn = D4:CreateButton(key, PARENT)
    btn:SetSize(180, 25)
    btn:SetPoint("TOPLEFT", PARENT, "TOPLEFT", x, Y)
    btn:SetText(D4:Trans("LID_" .. key))
    btn:SetScript("OnClick", function()
        if ColorPickerFrame == nil then
            D4:MSG("[D4][AddColorPicker] Missing ColorPicker")
            return
        end

        local r, g, b, a = D4:GetColor(key)
        local origR, origG, origB, origA = r, g, b, a
        local legacy = ColorPickerFrame.SetupColorPickerAndShow == nil
        local opacity = legacy and (1 - a) or a
        D4:ShowColorPicker(
            r,
            g,
            b,
            opacity,
            function()
                local alpha = 1
                if ColorPickerFrame.GetColorAlpha then
                    alpha = ColorPickerFrame:GetColorAlpha()
                elseif OpacitySliderFrame then
                    alpha = OpacitySliderFrame:GetValue()
                end

                if legacy then alpha = 1 - alpha end
                local newR, newG, newB = ColorPickerFrame:GetColorRGB()
                D4:SetColor(key, newR, newG, newB, alpha)
                if func then func() end
            end,
            function()
                D4:SetColor(key, origR, origG, origB, origA)
                if func then func() end
            end,
            true
        )
    end)
end

function D4:CheckTemplates(templates)
    if templates == nil then return false end
    templates = string.gsub(templates, "%s", "")
    local tab = {strsplit(",", templates)}
    for i, v in ipairs(tab) do
        if not (DoesTemplateExist and DoesTemplateExist(v)) then return false end
    end
    return true
end

function D4:CreateFrame(name, parent, templates)
    if templates and D4:CheckTemplates(templates) then
        return CreateFrame("Frame", name, parent, templates)
    elseif DoesTemplateExist and DoesTemplateExist("BasicFrameTemplateWithInset") then
        return CreateFrame("Frame", name, parent, "BasicFrameTemplateWithInset")
    else
        local fra = CreateFrame("Frame", name, parent)
        fra.TitleText = fra:CreateFontString(nil, nil, "GameFontNormal")
        fra.TitleText:SetPoint("TOP", fra, "TOP", 0, -4)
        fra.CloseButton = D4:CreateButton(name .. ".CloseButton", fra)
        fra.CloseButton:SetPoint("TOPRIGHT", fra, "TOPRIGHT", 0, 0)
        fra.CloseButton:SetSize(25, 25)
        fra.CloseButton:SetText("X")
        fra.CloseButton:SetScript("OnClick", function(sel, btm) fra:Hide() end)
        fra.bg = fra:CreateTexture(name .. ".bg", "ARTWORK")
        fra.bg:SetAllPoints(fra)
        if fra.bg.SetColorTexture then
            fra.bg:SetColorTexture(0.03, 0.03, 0.03, 0.5)
        else
            fra.bg:SetTexture(0.03, 0.03, 0.03, 0.5)
        end
        return fra
    end
end

function D4:GetUIButtonTemplate()
    if DoesTemplateExist then
        for _, template in ipairs({"BigRedThreeSliceButtonTemplate", "GameMenuButtonTemplate", "UIPanelButtonTemplate"}) do
            if DoesTemplateExist(template) then return template end
        end
    end
end

function D4:CreateButton(name, parent, noDefaultTemplate, templates)
    noDefaultTemplate = noDefaultTemplate or false
    if noDefaultTemplate then
        return CreateFrame("Button", name, parent, templates)
    elseif templates and D4:CheckTemplates(templates) then
        return CreateFrame("Button", name, parent, templates)
    elseif D4:GetUIButtonTemplate() then
        local button = CreateFrame("Button", name, parent, D4:GetUIButtonTemplate())
        button:SetNormalFontObject(GameFontNormal)
        button:SetHighlightFontObject(GameFontHighlight)
        button:SetDisabledFontObject(GameFontDisable)
        return button
    else
        local btn = CreateFrame("Button", name, parent)
        btn.bg = btn:CreateTexture(name .. ".bg", "ARTWORK")
        btn.bg:SetAllPoints(btn)
        if btn.bg.SetColorTexture then
            btn.bg:SetColorTexture(0.03, 0.03, 0.03, 0.5)
        else
            btn.bg:SetTexture(0.03, 0.03, 0.03, 0.5)
        end

        btn.Text = btn:CreateFontString(nil, nil, "GameFontNormal")
        btn.Text:SetPoint("CENTER", btn, "CENTER", 0, 0)
        function btn:SetText(text)
            btn.Text:SetText(text)
        end
        return btn
    end
end

function D4:SetReloadAction(button, enabled)
    if not button or InCombatLockdown() then return false end
    local actionType = nil
    local macrotext = nil
    if enabled ~= false then
        actionType = "macro"
        macrotext = "/reload"
    end

    button:RegisterForClicks("LeftButtonUp")
    button:SetAttribute("useOnKeyDown", false)
    button:SetAttribute("type", actionType)
    button:SetAttribute("macrotext", macrotext)
    return true
end

function D4:CreateReloadButton(name, parent, enabled)
    local template = D4:GetUIButtonTemplate()
    local templates = "SecureActionButtonTemplate"
    if template then templates = template .. "," .. templates end
    local button = D4:CreateButton(name, parent, false, templates)
    button:SetNormalFontObject(GameFontNormal)
    button:SetHighlightFontObject(GameFontHighlight)
    button:SetDisabledFontObject(GameFontDisable)
    D4:SetReloadAction(button, enabled)
    return button
end

function D4:CreateCheckButton(name, parent, templates)
    if templates and D4:CheckTemplates(templates) then
        return CreateFrame("CheckButton", name, parent, templates)
    elseif DoesTemplateExist and DoesTemplateExist("ChatConfigCheckButtonTemplate") then
        return CreateFrame("CheckButton", name, parent, "ChatConfigCheckButtonTemplate")
    else
        local btn = CreateFrame("Button", name, parent)
        btn.cb = CreateFrame("CheckButton", name .. ".cb", btn)
        btn.cb:SetSize(24, 24)
        btn.cb:SetPoint("LEFT", btn, "LEFT", 0, 0)
        btn.cb:HookScript("OnClick", function(sel, button)
            btn:Click()
            if btn.cb:GetChecked() then
                btn.X:SetText("X")
            else
                btn.X:SetText("")
            end
        end)

        btn.bg = btn:CreateTexture(name .. ".bg", "ARTWORK")
        btn.bg:SetAllPoints(btn.cb)
        if btn.bg.SetColorTexture then
            btn.bg:SetColorTexture(0.03, 0.03, 0.03, 0.5)
        else
            btn.bg:SetTexture(0.03, 0.03, 0.03, 0.5)
        end

        btn.X = btn.cb:CreateFontString(nil, nil, "GameFontNormal")
        btn.X:SetPoint("CENTER", btn.cb, "CENTER", 0, 0)
        btn.Text = btn:CreateFontString(nil, nil, "GameFontNormal")
        btn.Text:SetPoint("CENTER", btn, "CENTER", 0, 0)
        function btn:SetText(text)
            btn.Text:SetText(text)
        end

        function btn:SetChecked(bo)
            if bo then
                btn.X:SetText("X")
            else
                btn.X:SetText("")
            end

            btn.cb:SetChecked(bo)
        end

        function btn:GetChecked()
            return btn.cb:GetChecked()
        end
        return btn
    end
end

function D4:CreateWindow(tab)
    tab.parent = tab.parent or UIParent
    tab.sw = tab.sw or 100
    tab.sh = tab.sh or 100
    tab.pTab = tab.pTab or {"CENTER"}
    tab.title = tab.title or ""
    tab.templates = tab.templates
    local fra = D4:CreateFrame(tab.name, tab.parent, tab.templates)
    fra:SetSize(tab.sw, tab.sh)
    fra:SetPoint(unpack(tab.pTab))
    D4:SetClampedToScreen(fra, true)
    fra:SetMovable(true)
    fra:EnableMouse(true)
    fra:RegisterForDrag("LeftButton")
    fra:SetScript("OnDragStart", fra.StartMoving)
    fra:SetScript("OnDragStop", fra.StopMovingOrSizing)
    fra:Hide()
    if fra.TitleText then fra.TitleText:SetText(tab.title) end
    return fra
end

function D4:SetAppendX(newX)
    X = newX
end

function D4:GetAppendX()
    return X
end

function D4:SetAppendY(newY)
    Y = newY
end

function D4:GetAppendY()
    return Y
end

function D4:SetAppendParent(newParent)
    PARENT = newParent
end

function D4:GetAppendParent()
    return PARENT
end

function D4:SetAppendTab(newTab)
    TAB = newTab
end

function D4:AppendCategory(name, x, y)
    if Y == 0 then
        Y = Y - 5
    else
        Y = Y - 50
    end

    D4:AddCategory({
        ["name"] = name,
        ["parent"] = PARENT,
        ["pTab"] = {"TOPLEFT", x or X, y or Y},
    })

    Y = Y - 20
    return Y
end

function D4:AppendCheckbox(key, value, func, x, y)
    value = value or false
    x = x or X
    if TAB == nil then
        if TABIsNil == false then
            TABIsNil = true
            D4:MSG("TAB is nil #1")
        end
        return Y
    end

    local val = TAB[key]
    if val == nil then
        TAB[key] = value
        val = TAB[key]
    end

    D4:CreateCheckbox({
        ["name"] = key,
        ["parent"] = PARENT,
        ["pTab"] = {"TOPLEFT", x or X, y or Y},
        ["value"] = val,
        ["funcV"] = function(sel, checked)
            TAB[key] = checked
            if func then func(sel, checked) end
        end
    })

    Y = Y - 20
    return Y
end

function D4:AppendSlider(key, value, min, max, steps, decimals, func, lstr)
    Y = Y - 24
    if key == nil then
        D4:MSG("[D4][AppendSlider] Missing key:", key, value)
        return
    elseif value == nil then
        D4:MSG("[D4][AppendSlider] Missing value:", key, value)
        return
    end

    if TAB == nil then
        if TABIsNil == false then
            TABIsNil = true
            D4:MSG("TAB is nil #2")
        end
        return Y
    end

    if TAB[key] == nil then TAB[key] = value end
    if TAB[key] and not (type(TAB[key]) == "number" or type(TAB[key]) == "string") then
        D4:MSG("[D4][AppendSlider] WRONG TYPE value:", TAB[key])
        return
    end

    local slider = {}
    slider.key = key
    slider.parent = PARENT
    slider.value = TAB[key]
    slider.vmin = min
    slider.vmax = max
    slider.sw = 460
    slider.steps = steps
    slider.decimals = decimals
    slider.color = {0, 1, 0, 1}
    slider.func = func
    slider.pTab = {"TOPLEFT", X + 5, Y}
    slider.defaultValue = slider.defaultValue or nil
    D4:CreateSlider(slider)
    Y = Y - 30
end

function D4:AppendColorPicker(key, value, func, x)
    D4:AddColorPicker(key, value, func, x)
    Y = Y - 30
end

function D4:AppendEditbox(key, value, func, x, y, numeric, tab, prefix, suffix, lstr)
    value = value or false
    x = x or X
    if tab == nil and TAB == nil then
        if TABIsNil == false then
            TABIsNil = true
            D4:MSG("TAB is nil #1")
        end
        return Y
    end

    local t = tab or TAB
    local val = t[key]
    if val == nil then
        t[key] = value
        val = t[key]
    end

    Y = Y - 4
    local eb = D4:CreateEditBox({
        ["name"] = lstr or key,
        ["parent"] = PARENT,
        ["pTab"] = {"TOPLEFT", x or X, y or Y},
        ["value"] = val,
        ["funcV"] = function(sel, text)
            if numeric then text = tonumber(text) end
            t[key] = text
            if func then func(sel, text) end
        end,
        ["prefix"] = prefix,
        ["suffix"] = suffix,
        ["numeric"] = numeric
    })

    Y = Y - 20
    return Y, eb
end

function D4:CreateDropdown(key, value, choices, parent, func)
    if TAB == nil then
        D4:MSG("[D4] Missing TAB in CreateDropdown")
        return
    end

    local tab = TAB
    if tab[key] == nil then tab[key] = value end
    if key and key == "" then
        D4:INFO("[D4][CreateDropdown] has no key")
        return nil
    end

    if choices[tab[key]] == nil then
        D4:INFO("[D4][CreateDropdown] key not exists in TAB")
        return nil
    end

    local DropDown = nil
    Y = Y - 18
    if DoesTemplateExist and DoesTemplateExist("SettingsDropdownWithButtonsTemplate") then
        local control = CreateFrame("Frame", key, parent, "SettingsDropdownWithButtonsTemplate")
        control:SetPoint("TOPLEFT", X + 5, Y)
        DropDown = control
        control:SetWidth(270)
        control.Dropdown:SetWidth(200)
        local function SetLabel(txt)
            control.Dropdown:SetDefaultText(txt)
            if control.Dropdown.Update then control.Dropdown:Update() end
            if control.Dropdown.SetText then control.Dropdown:SetText(txt) end
        end

        SetLabel(D4:Trans("LID_" .. choices[tab[key]]))
        local order = {}
        for data in pairs(choices) do
            tinsert(order, data)
        end

        table.sort(order, function(a, b)
            if type(a) == type(b) then return a < b end
            return tostring(a) < tostring(b)
        end)

        local btnPrev = control.DecrementButton
        local btnNext = control.IncrementButton
        if btnPrev == nil or btnNext == nil then
            local found = {}
            for _, child in ipairs({control:GetChildren()}) do
                if child ~= control.Dropdown and child.SetEnabled and child.GetObjectType and child:GetObjectType() == "Button" then tinsert(found, child) end
            end

            table.sort(found, function(a, b) return (a:GetLeft() or 0) < (b:GetLeft() or 0) end)
            btnPrev = btnPrev or found[1]
            btnNext = btnNext or found[2]
        end

        local function GetIndex()
            for i, data in ipairs(order) do
                if data == tab[key] then return i end
            end
            return 1
        end

        local setEnabled = {}
        local function LockButton(btn)
            if btn == nil then return end
            setEnabled[btn] = btn.SetEnabled
            local nop = function() end
            btn.SetEnabled = nop
            btn.Enable = nop
            btn.Disable = nop
        end

        LockButton(btnPrev)
        LockButton(btnNext)
        local function UpdateSteppers()
            local i = GetIndex()
            if btnPrev then setEnabled[btnPrev](btnPrev, i > 1) end
            if btnNext then setEnabled[btnNext](btnNext, i < #order) end
        end

        local function UpdateSteppersSoon()
            UpdateSteppers()
            C_Timer.After(0, UpdateSteppers)
        end

        local function SetValue(data)
            tab[key] = data
            SetLabel(D4:Trans("LID_" .. choices[data]))
            UpdateSteppersSoon()
            if func then func(data) end
        end

        if btnPrev then
            btnPrev:SetScript("OnClick", function()
                local i = GetIndex()
                if i > 1 then SetValue(order[i - 1]) end
            end)
        end

        if btnNext then
            btnNext:SetScript("OnClick", function()
                local i = GetIndex()
                if i < #order then SetValue(order[i + 1]) end
            end)
        end

        control:HookScript("OnShow", UpdateSteppersSoon)
        UpdateSteppersSoon()
        control.Dropdown:SetupMenu(function(dropdown, rootDescription)
            UpdateSteppersSoon()
            if key and key == "" then D4:INFO("[D4][ control.Dropdown] has no key") end
            rootDescription:CreateTitle(D4:Trans("LID_" .. key))
            for _, data in ipairs(order) do
                local name = choices[data]
                if key and name and name == "" then D4:INFO("[D4][ control.Dropdown] " .. key .. " has no name") end
                rootDescription:CreateButton(D4:Trans("LID_" .. name), function() SetValue(data) end)
            end
        end)
    else
        local ddName = "D4DropDown_" .. tostring(key or "Menu")
        DropDown = CreateFrame("Frame", ddName, parent, "UIDropDownMenuTemplate")
        DropDown:SetPoint("TOPLEFT", -10, Y)
        UIDropDownMenu_SetWidth(DropDown, 200)
        function DropDown:SetValue(newValue)
            tab[key] = newValue
            local label = choices[newValue] and D4:Trans("LID_" .. choices[newValue]) or tostring(newValue)
            UIDropDownMenu_SetText(DropDown, label)
            CloseDropDownMenus()
            if func then func(newValue) end
        end

        local function InitDropDownMenu(frame, level)
            local info = UIDropDownMenu_CreateInfo()
            if level == 1 then
                for data, name in pairs(choices) do
                    if name and name == "" then
                        D4:INFO("[D4][CreateDropdown] has no name")
                        return nil
                    end

                    info.text = D4:Trans("LID_" .. name)
                    info.arg1 = data
                    info.checked = name == choices[tab[key]]
                    info.func = DropDown.SetValue
                    UIDropDownMenu_AddButton(info)
                end
            end
        end

        UIDropDownMenu_Initialize(DropDown, InitDropDownMenu)
        UIDropDownMenu_SetText(DropDown, choices[tab[key]] and D4:Trans("LID_" .. choices[tab[key]]) or "")
    end

    local text = parent:CreateFontString(nil, nil, "GameFontNormal")
    text:SetPoint("BOTTOMLEFT", DropDown, "TOPLEFT", X + 16, 2)
    text:SetText(D4:Trans("LID_" .. key))
    return DropDown
end

function D4:AppendDropdown(key, value, choices, func)
    Y = Y - 10
    D4:CreateDropdown(key, value, choices, PARENT, func)
    Y = Y - 30
end
