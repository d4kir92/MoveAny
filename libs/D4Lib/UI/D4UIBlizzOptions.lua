local AddonName, D4 = ...
local state = nil
local openers = _G["D4AddonOpeners"]
if type(openers) ~= "table" then
    openers = {}
    _G["D4AddonOpeners"] = openers
end

local function StoreOpener(openFunc)
    if type(AddonName) ~= "string" or AddonName == "" or type(openFunc) ~= "function" then return end
    openers[string.lower(AddonName)] = openFunc
end

local function IsAutoSettingsWindow(tab)
    if type(tab) ~= "table" then return false end
    if tab.blizzOptions == false then return false end
    if tab.blizzOptions == true then return true end
    if tab.parent ~= nil and tab.parent ~= UIParent then return false end
    local name = tab.name
    if type(name) ~= "string" or name == "" then return false end
    local lower = string.lower(name)

    return string.sub(lower, -8) == "settings" or string.sub(lower, -7) == "options"
end

local function CloseBlizzOptions()
    if InCombatLockdown and InCombatLockdown() then return end
    if SettingsPanel and SettingsPanel:IsShown() then
        if D4.IsGamepadUI and D4:IsGamepadUI() then return end
        if D4.GetWoWBuild and D4:GetWoWBuild() ~= "RETAIL" then return end
        if SettingsPanel.IsForbidden and SettingsPanel:IsForbidden() then return end
        if SettingsPanel.HasUnappliedSettings and SettingsPanel:HasUnappliedSettings() then return end
        SettingsPanel:Hide()
    elseif InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then
        if not (InterfaceOptionsFrame.IsForbidden and InterfaceOptionsFrame:IsForbidden()) then
            InterfaceOptionsFrame:Hide()
        end

        if GameMenuFrame and GameMenuFrame:IsShown() and not (GameMenuFrame.IsForbidden and GameMenuFrame:IsForbidden()) then
            GameMenuFrame:Hide()
        end
    end
end

local function GetAddonVersionText()
    local version = D4.GetAddonVersion and D4:GetAddonVersion() or nil
    if (version == nil or version == "") and D4.GetVersion then version = D4:GetVersion() end
    if type(version) == "string" and version ~= "" then return "v" .. version end

    return ""
end

local function RefreshPanel(entry)
    local panel = entry.panel
    if panel == nil then return end
    local icon = D4.GetAddonIcon and D4:GetAddonIcon() or nil
    if icon ~= nil and icon ~= "" then
        panel.Icon:SetTexture(icon)
        panel.Icon:Show()
        panel.Title:ClearAllPoints()
        panel.Title:SetPoint("TOPLEFT", panel.Icon, "TOPRIGHT", 12, -1)
    else
        panel.Icon:Hide()
        panel.Title:ClearAllPoints()
        panel.Title:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
    end

    panel.Title:SetText(entry.displayName or AddonName)
    panel.Version:SetText(GetAddonVersionText())
    local notes = D4.GetAddonMeta and D4:GetAddonMeta("Notes") or nil
    if type(notes) == "string" and notes ~= "" then
        panel.Notes:SetText(notes)
        panel.Notes:Show()
        panel.OpenButton:ClearAllPoints()
        panel.OpenButton:SetPoint("TOPLEFT", panel.Notes, "BOTTOMLEFT", 0, -18)
    else
        panel.Notes:SetText("")
        panel.Notes:Hide()
        panel.OpenButton:ClearAllPoints()
        panel.OpenButton:SetPoint("TOPLEFT", panel.Divider, "BOTTOMLEFT", 0, -18)
    end

    local label = D4.Trans and D4:Trans("LID_OPENSETTINGS") or "Open Settings"
    panel.OpenButton:SetText(label)
    local fs = panel.OpenButton.GetFontString and panel.OpenButton:GetFontString() or panel.OpenButton.Text
    local textWidth = fs and fs.GetStringWidth and fs:GetStringWidth() or 0
    panel.OpenButton:SetSize(math.max(200, math.ceil(textWidth) + 40), 30)
end

local function CreateCanvasPanel(entry)
    local panelName = (AddonName or "D4Addon") .. "BlizzOptionsPanel"
    local panel = CreateFrame("Frame", panelName)
    panel.Icon = panel:CreateTexture(nil, "ARTWORK")
    panel.Icon:SetSize(32, 32)
    panel.Icon:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
    panel.Title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    panel.Title:SetJustifyH("LEFT")
    panel.Version = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    panel.Version:SetPoint("TOPLEFT", panel.Title, "BOTTOMLEFT", 0, -2)
    panel.Version:SetTextColor(0.6, 0.6, 0.6)
    panel.Version:SetJustifyH("LEFT")
    panel.Divider = panel:CreateTexture(nil, "ARTWORK")
    panel.Divider:SetHeight(1)
    panel.Divider:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -60)
    panel.Divider:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -16, -60)
    if panel.Divider.SetColorTexture then
        panel.Divider:SetColorTexture(0.5, 0.5, 0.5, 0.25)
    else
        panel.Divider:SetTexture(0.5, 0.5, 0.5, 0.25)
    end

    panel.Notes = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    panel.Notes:SetPoint("TOPLEFT", panel.Divider, "BOTTOMLEFT", 0, -14)
    panel.Notes:SetPoint("TOPRIGHT", panel.Divider, "BOTTOMRIGHT", 0, -14)
    panel.Notes:SetJustifyH("LEFT")
    panel.Notes:SetJustifyV("TOP")
    if panel.Notes.SetWordWrap then panel.Notes:SetWordWrap(true) end
    panel.OpenButton = D4:CreateButton(panelName .. "OpenButton", panel)
    panel.OpenButton:SetSize(200, 30)
    panel.OpenButton:SetScript(
        "OnClick",
        function()
            CloseBlizzOptions()
            if type(entry.openFunc) == "function" then entry.openFunc() end
        end
    )

    panel:SetScript("OnShow", function() RefreshPanel(entry) end)
    entry.panel = panel
    RefreshPanel(entry)

    return panel
end

local function RegisterCanvas(panel, name)
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, name)
        Settings.RegisterAddOnCategory(category)

        return category
    elseif InterfaceOptions_AddCategory then
        panel.name = name
        InterfaceOptions_AddCategory(panel)

        return panel
    end

    return nil
end

function D4:RegisterBlizzOptions(openFunc, opts)
    if type(openFunc) ~= "function" then return nil end
    opts = type(opts) == "table" and opts or {}
    local isAuto = opts.auto == true
    if state ~= nil then
        if isAuto then return state.category end
        state.openFunc = openFunc
        state.explicit = true
        StoreOpener(openFunc)
        if type(opts.name) == "string" and opts.name ~= "" then state.displayName = opts.name end
        RefreshPanel(state)

        return state.category
    end

    StoreOpener(openFunc)
    local displayName = type(opts.name) == "string" and opts.name ~= "" and opts.name or AddonName
    if type(displayName) ~= "string" or displayName == "" then return nil end
    local entry = {
        ["displayName"] = displayName,
        ["openFunc"] = openFunc,
        ["explicit"] = not isAuto
    }

    local panel = CreateCanvasPanel(entry)
    local category = RegisterCanvas(panel, displayName)
    if category == nil then return nil end
    entry.category = category
    state = entry

    return category
end

function D4:GetBlizzOptionsCategory()
    return state and state.category or nil
end

function D4:MaybeRegisterBlizzOptions(win, tab)
    if win == nil or not IsAutoSettingsWindow(tab) then return nil end
    local openFunc = function()
        if win:IsShown() then
            win:Raise()

            return
        end

        if type(tab.onOpen) == "function" then
            tab.onOpen(win)
        elseif tab.onClose ~= nil and type(D4.ToggleSettings) == "function" then
            D4:ToggleSettings()
        else
            win:Show()
            win:Raise()
        end
    end

    return D4:RegisterBlizzOptions(openFunc, {
        ["auto"] = true
    })
end
