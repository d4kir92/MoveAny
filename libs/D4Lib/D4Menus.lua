local AddonName, D4 = ...
local fallbackMenu = nil
local customLevels = {}
local customWatcher = nil
local customOwner = nil
local customOpenTime = 0
local hookedOwners = setmetatable({}, {__mode = "k"})
local ROW_HEIGHT = 20
local DIVIDER_HEIGHT = 8
local MENU_PAD = 6
local MIN_WIDTH = 150
local MAX_WIDTH = 360
local CHECK_ON = "|TInterface\\Buttons\\UI-CheckBox-Check:14:14|t "
local CHECK_OFF = "|TInterface\\Buttons\\UI-CheckBox-Up:14:14|t "
local RADIO_ON = "|TInterface\\Buttons\\UI-RadioButton:12:12:0:0:64:16:16:32:0:16|t "
local RADIO_OFF = "|TInterface\\Buttons\\UI-RadioButton:12:12:0:0:64:16:0:16:0:16|t "

local function IsChecked(entry)
    if type(entry.checked) == "function" then return entry.checked() == true end

    return entry.checked == true
end

local function SetSolidTexture(tex, r, g, b, a)
    if tex.SetColorTexture then
        tex:SetColorTexture(r, g, b, a)
    else
        tex:SetTexture(r, g, b, a)
    end
end

local function FormatCustomText(entry)
    if entry.dual and type(entry.getText) == "function" then return entry.getText(entry) end
    local text = entry.text or ""
    if entry.checked ~= nil then
        local on = IsChecked(entry)
        if entry.radio then
            return (on and RADIO_ON or RADIO_OFF) .. text
        end

        return (on and CHECK_ON or CHECK_OFF) .. text
    end

    return text
end

local function CloseCustomFrom(startLevel)
    for i = startLevel, #customLevels do
        local frame = customLevels[i]
        if frame ~= nil then
            frame:Hide()
            frame.entries = nil
        end
    end

    if startLevel <= 1 then
        customOwner = nil
        if customWatcher ~= nil then customWatcher:UnregisterAllEvents() end
    end
end

local function IsMouseOverCustomMenu()
    for i = 1, #customLevels do
        local frame = customLevels[i]
        if frame ~= nil and frame:IsShown() and frame:IsMouseOver() then return true end
    end

    return false
end

local function RefreshCustomLevels()
    for i = 1, #customLevels do
        local frame = customLevels[i]
        if frame ~= nil and frame:IsShown() and frame.rows ~= nil then
            for _, row in ipairs(frame.rows) do
                if row:IsShown() and row.entry ~= nil and not row.entry.divider and not row.entry.title then
                    row.label:SetText(FormatCustomText(row.entry))
                end
            end
        end
    end
end

local function ResolveAnchorFrame(anchor)
    if type(anchor) == "string" then
        if string.lower(anchor) == "cursor" then return nil end
        anchor = _G[anchor]
    end

    if type(anchor) == "table" and anchor.GetObjectType ~= nil then
        if anchor.IsForbidden ~= nil and anchor:IsForbidden() then return nil end

        return anchor
    end

    return nil
end

local ShowCustomLevel

local function GetCustomLevel(level)
    local frame = customLevels[level]
    if frame ~= nil then return frame end
    frame = CreateFrame("Frame", AddonName .. "D4CustomMenu" .. level, UIParent)
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetFrameLevel(200 + level * 10)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame.bg = frame:CreateTexture(nil, "BACKGROUND")
    frame.bg:SetAllPoints(frame)
    SetSolidTexture(frame.bg, 0.06, 0.06, 0.08, 0.96)
    frame.borders = {}
    local edges = {
        {"TOPLEFT", "TOPRIGHT", 0, 1},
        {"BOTTOMLEFT", "BOTTOMRIGHT", 0, 1},
        {"TOPLEFT", "BOTTOMLEFT", 1, 0},
        {"TOPRIGHT", "BOTTOMRIGHT", 1, 0},
    }
    for idx, edge in ipairs(edges) do
        local line = frame:CreateTexture(nil, "BORDER")
        line:SetPoint(edge[1], frame, edge[1])
        line:SetPoint(edge[2], frame, edge[2])
        if edge[3] > 0 then line:SetWidth(edge[3]) end
        if edge[4] > 0 then line:SetHeight(edge[4]) end
        SetSolidTexture(line, 0.45, 0.45, 0.5, 0.9)
        frame.borders[idx] = line
    end

    frame.rows = {}
    frame:Hide()
    customLevels[level] = frame

    return frame
end

local function AcquireCustomRow(frame, index)
    local row = frame.rows[index]
    if row ~= nil then return row end
    row = CreateFrame("Button", nil, frame)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.highlight = row:CreateTexture(nil, "HIGHLIGHT")
    row.highlight:SetAllPoints(row)
    SetSolidTexture(row.highlight, 1, 1, 1, 0.14)
    row.divider = row:CreateTexture(nil, "ARTWORK")
    row.divider:SetHeight(1)
    row.divider:SetPoint("LEFT", row, "LEFT", 6, 0)
    row.divider:SetPoint("RIGHT", row, "RIGHT", -6, 0)
    SetSolidTexture(row.divider, 0.4, 0.4, 0.45, 0.7)
    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.label:SetPoint("LEFT", row, "LEFT", 8, 0)
    row.label:SetJustifyH("LEFT")
    row.arrow = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.arrow:SetPoint("RIGHT", row, "RIGHT", -6, 0)
    row.arrow:SetText(">")
    row:SetScript("OnEnter", function(sel)
        local entry = sel.entry
        if entry == nil or entry.disabled then return end
        if entry.children ~= nil and #entry.children > 0 then
            ShowCustomLevel(sel.level + 1, entry.children, sel, true)
        else
            CloseCustomFrom(sel.level + 1)
        end
    end)
    row:SetScript("OnClick", function(sel, button)
        local entry = sel.entry
        if entry == nil or entry.disabled or entry.divider or entry.title then return end
        local res = nil
        if entry.func ~= nil then res = entry.func(button) end
        local keep = entry.keepOpen or entry.dual or (MenuResponse ~= nil and res == MenuResponse.Refresh)
        if keep then
            RefreshCustomLevels()
        elseif entry.children ~= nil and #entry.children > 0 then
            ShowCustomLevel(sel.level + 1, entry.children, sel, true)
        else
            CloseCustomFrom(1)
        end
    end)
    frame.rows[index] = row

    return row
end

ShowCustomLevel = function(level, entries, anchor, isSubmenu)
    CloseCustomFrom(level + 1)
    local frame = GetCustomLevel(level)
    frame.entries = entries
    local width = MIN_WIDTH
    local y = -MENU_PAD
    for i, entry in ipairs(entries) do
        local row = AcquireCustomRow(frame, i)
        row.entry = entry
        row.level = level
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, y)
        row:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, y)
        if entry.divider then
            row:SetHeight(DIVIDER_HEIGHT)
            row:EnableMouse(false)
            row.divider:Show()
            row.label:Hide()
            row.arrow:Hide()
            y = y - DIVIDER_HEIGHT
        elseif entry.title then
            row:SetHeight(ROW_HEIGHT)
            row:EnableMouse(false)
            row.divider:Hide()
            row.arrow:Hide()
            row.label:Show()
            row.label:SetFontObject(GameFontNormalSmall)
            row.label:SetText(entry.text or "")
            local tw = (row.label:GetStringWidth() or 0) + 24
            if tw > width then width = tw end
            y = y - ROW_HEIGHT
        else
            row:SetHeight(ROW_HEIGHT)
            row:EnableMouse(true)
            row.divider:Hide()
            row.label:Show()
            row.label:SetFontObject(entry.disabled and GameFontDisableSmall or GameFontHighlightSmall)
            row.label:SetText(FormatCustomText(entry))
            local hasChildren = entry.children ~= nil and #entry.children > 0
            row.arrow:SetShown(hasChildren)
            local tw = (row.label:GetStringWidth() or 0) + (hasChildren and 36 or 24)
            if tw > width then width = tw end
            y = y - ROW_HEIGHT
        end

        row:Show()
    end

    for i = #entries + 1, #frame.rows do
        frame.rows[i]:Hide()
    end

    if width > MAX_WIDTH then width = MAX_WIDTH end
    frame:SetSize(width, math.max(ROW_HEIGHT, -y + MENU_PAD))
    anchor = ResolveAnchorFrame(anchor)
    frame:ClearAllPoints()
    if isSubmenu and anchor ~= nil then
        local right = anchor:GetRight() or 0
        local screenW = UIParent:GetWidth() or 1200
        if right + width > screenW then
            frame:SetPoint("TOPRIGHT", anchor, "TOPLEFT", -2, MENU_PAD)
        else
            frame:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 2, MENU_PAD)
        end
    elseif anchor ~= nil then
        frame:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    else
        local scale = UIParent:GetEffectiveScale() or 1
        if scale == 0 then scale = 1 end
        local cx, cy = GetCursorPosition()
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", cx / scale, cy / scale)
    end

    frame:Show()
end

function D4:CloseCustomContextMenu()
    CloseCustomFrom(1)
end

function D4:ShowCustomContextMenu(owner, entries, anchor)
    if entries == nil or #entries == 0 then return false end
    if customLevels[1] ~= nil and customLevels[1]:IsShown() and customOwner == owner then
        CloseCustomFrom(1)

        return true
    end

    if customWatcher == nil then
        customWatcher = CreateFrame("Frame")
        customWatcher:SetScript("OnEvent", function()
            if GetTime() <= customOpenTime then return end
            if not IsMouseOverCustomMenu() then CloseCustomFrom(1) end
        end)
    end

    customOwner = owner
    customOpenTime = GetTime() + 0.05
    pcall(customWatcher.RegisterEvent, customWatcher, "GLOBAL_MOUSE_DOWN")
    if owner ~= nil and type(owner) == "table" and owner.HookScript ~= nil and not hookedOwners[owner] then
        hookedOwners[owner] = true
        owner:HookScript("OnHide", function(sel)
            if customOwner == sel then CloseCustomFrom(1) end
        end)
    end

    local resolvedAnchor = nil
    if anchor ~= nil then
        resolvedAnchor = ResolveAnchorFrame(anchor)
    else
        resolvedAnchor = ResolveAnchorFrame(owner)
    end

    ShowCustomLevel(1, entries, resolvedAnchor, false)

    return true
end

function D4:ShouldUseCustomContextMenu()
    if D4.IsGamepadUI ~= nil and D4:IsGamepadUI() then return true end
    if D4.IsForever ~= nil and D4:IsForever() then return true end

    return false
end

function D4:ShowContextMenu(owner, entries, anchor)
    if entries == nil or #entries == 0 then return false end
    if D4:ShouldUseCustomContextMenu() then return D4:ShowCustomContextMenu(owner, entries, anchor) end
    if MenuUtil ~= nil and MenuUtil.CreateContextMenu ~= nil then
        MenuUtil.CreateContextMenu(owner, function(_, rootDescription)
            for _, entry in ipairs(entries) do
                if entry.divider then
                    rootDescription:CreateDivider()
                elseif entry.checked ~= nil then
                    rootDescription:CreateRadio(entry.text, function() return IsChecked(entry) end, entry.func)
                else
                    rootDescription:CreateButton(entry.text, entry.func)
                end
            end
        end)

        return true
    end

    if UIDropDownMenu_Initialize == nil or ToggleDropDownMenu == nil then return false end
    if fallbackMenu == nil then fallbackMenu = CreateFrame("Frame", AddonName .. "D4ContextMenu", UIParent, "UIDropDownMenuTemplate") end
    UIDropDownMenu_Initialize(fallbackMenu, function()
        for _, entry in ipairs(entries) do
            if entry.divider then
                if UIDropDownMenu_AddSeparator ~= nil then
                    UIDropDownMenu_AddSeparator()
                else
                    local info = UIDropDownMenu_CreateInfo()
                    info.text = ""
                    info.disabled = true
                    info.notCheckable = true
                    UIDropDownMenu_AddButton(info)
                end
            else
                local info = UIDropDownMenu_CreateInfo()
                info.text = entry.text
                info.func = entry.func
                if entry.checked ~= nil then
                    info.checked = IsChecked(entry)
                else
                    info.notCheckable = true
                end

                UIDropDownMenu_AddButton(info)
            end
        end
    end, "MENU")

    ToggleDropDownMenu(1, nil, fallbackMenu, anchor or owner, 0, 0)

    return true
end

function D4:SetDropdownText(dropdown, text)
    if dropdown == nil then return end
    if dropdown.SetDefaultText then dropdown:SetDefaultText(text) end
    if dropdown.Update then dropdown:Update() end
    if dropdown.SetText then dropdown:SetText(text) end
end

function D4:SetupDropdownSteppers(control, onPrevious, onNext, lock, dropdown)
    dropdown = dropdown or control.Dropdown
    local previous = control.DecrementButton
    local following = control.IncrementButton
    if previous == nil or following == nil then
        local found = {}
        for _, child in ipairs({control:GetChildren()}) do
            if child ~= dropdown and child.SetEnabled and child.GetObjectType and child:GetObjectType() == "Button" then tinsert(found, child) end
        end

        table.sort(found, function(a, b) return (a:GetLeft() or 0) < (b:GetLeft() or 0) end)
        previous = previous or found[1]
        following = following or found[2]
    end

    local setEnabled = {}
    local function Prepare(button, onClick)
        if button == nil then return end
        setEnabled[button] = button.SetEnabled
        if lock then
            local nop = function() end
            button.SetEnabled = nop
            button.Enable = nop
            button.Disable = nop
        end

        if onClick then button:SetScript("OnClick", function() onClick() end) end
    end

    Prepare(previous, onPrevious)
    Prepare(following, onNext)
    local steppers = {
        ["previous"] = previous,
        ["following"] = following,
    }

    function steppers:SetEnabled(previousEnabled, followingEnabled)
        if previous then setEnabled[previous](previous, previousEnabled == true) end
        if following then setEnabled[following](following, followingEnabled == true) end
    end

    return steppers
end
