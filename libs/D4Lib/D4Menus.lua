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

local function GetMenuPalette()
    local design = (D4.GetUIDesign ~= nil and D4:GetUIDesign()) or (D4.GetDesign ~= nil and D4:GetDesign()) or "forever"
    if D4.GetUIPalette ~= nil then return D4:GetUIPalette(design) end

    return {
        native = true,
        windowBg = {0.06, 0.06, 0.08, 0.96},
        cardBg = {0.06, 0.06, 0.08, 0.96},
        cardBorder = {0.45, 0.45, 0.5, 0.9},
        control = {0.14, 0.14, 0.16, 1},
        hover = {0.2, 0.2, 0.22, 1},
        rowHover = {1, 1, 1, 0.14},
        accent = {1, 0.82, 0, 1},
        accentDark = {0.3, 0.25, 0.1, 1},
        labelText = {1, 0.82, 0},
        text = {1, 1, 1},
        muted = {0.7, 0.7, 0.7},
        disabled = {0.5, 0.5, 0.5},
    }
end

local function CreateMenuCheck(parent)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(14, 14)
    holder:Hide()
    local UI = D4.UI
    local media = UI and UI.MEDIA
    if UI ~= nil and UI.CreateRoundShape ~= nil and media ~= nil then
        holder.border = UI:CreateRoundShape(holder, "BACKGROUND", -8, 3, holder, 0)
        holder.bg = UI:CreateRoundShape(holder, "BACKGROUND", -7, 2, holder, 1)
        holder.mark = holder:CreateTexture(nil, "OVERLAY", nil, 7)
        holder.mark:SetTexture(media .. "check")
        holder.mark:SetPoint("TOPLEFT", holder, "TOPLEFT", -1, 1)
        holder.mark:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", 1, -1)
        holder.radioRing = holder:CreateTexture(nil, "BACKGROUND", nil, -6)
        holder.radioRing:SetTexture(media .. "circle")
        holder.radioRing:SetSize(12, 12)
        holder.radioRing:SetPoint("CENTER", holder, "CENTER", 0, 0)
        holder.radioInner = holder:CreateTexture(nil, "BACKGROUND", nil, -5)
        holder.radioInner:SetTexture(media .. "circle")
        holder.radioInner:SetSize(8, 8)
        holder.radioInner:SetPoint("CENTER", holder, "CENTER", 0, 0)
        holder.radioDot = holder:CreateTexture(nil, "OVERLAY", nil, 7)
        holder.radioDot:SetTexture(media .. "circle")
        holder.radioDot:SetSize(6, 6)
        holder.radioDot:SetPoint("CENTER", holder, "CENTER", 0, 0)
    end

    function holder:Apply(p, checked, isRadio, disabled)
        if self.border == nil then
            self:Hide()

            return
        end

        self:Show()
        if isRadio then
            self.border:SetShown(false)
            self.bg:SetShown(false)
            self.mark:Hide()
            self.radioRing:Show()
            self.radioInner:Show()
            local rc = checked and p.accent or (p.cardBorder or p.windowBorder)
            self.radioRing:SetVertexColor(rc[1], rc[2], rc[3], 1)
            local ic = p.control or p.cardBg
            self.radioInner:SetVertexColor(ic[1], ic[2], ic[3], 1)
            self.radioDot:SetShown(checked)
            if checked then self.radioDot:SetVertexColor(p.accent[1], p.accent[2], p.accent[3], disabled and 0.45 or 1) end

            return
        end

        self.radioRing:Hide()
        self.radioInner:Hide()
        self.radioDot:Hide()
        self.border:SetShown(true)
        self.bg:SetShown(true)
        self.border:Paint(checked and (p.accentDark or p.selected) or (p.cardBorder or p.windowBorder))
        self.bg:Paint(checked and (p.accentDark or p.selected) or (p.control or p.pillBg))
        self.mark:SetShown(checked)
        if checked then self.mark:SetVertexColor(p.accent[1], p.accent[2], p.accent[3], disabled and 0.45 or 1) end
    end

    return holder
end

local function ApplyLevelTheme(frame, p)
    local UI = D4.UI
    local modern = p.native ~= true and UI ~= nil and UI.CreateRoundShape ~= nil
    if modern and frame.roundBorder == nil then
        frame.roundBorder = UI:CreateRoundShape(frame, "BACKGROUND", -8, UI.RADIUS.panel, frame, 0)
        frame.roundBg = UI:CreateRoundShape(frame, "BACKGROUND", -7, UI.RADIUS.panel - 1, frame, 1)
    end

    if modern and frame.roundBorder ~= nil then
        frame.bg:Hide()
        for _, line in ipairs(frame.borders) do
            line:Hide()
        end

        frame.roundBorder:SetShown(true)
        frame.roundBg:SetShown(true)
        frame.roundBorder:Paint(p.cardBorder or p.windowBorder)
        frame.roundBg:Paint(p.cardBg or p.windowBg)
    else
        if frame.roundBorder then frame.roundBorder:SetShown(false) end
        if frame.roundBg then frame.roundBg:SetShown(false) end
        frame.bg:Show()
        SetSolidTexture(frame.bg, unpack(p.windowBg))
        for _, line in ipairs(frame.borders) do
            line:Show()
            SetSolidTexture(line, unpack(p.cardBorder or p.windowBorder))
        end
    end
end

local function StyleCustomRow(row, entry, p)
    local UI = D4.UI
    local modern = p.native ~= true and UI ~= nil and UI.MEDIA ~= nil
    if row.hoverShape then row.hoverShape:SetShown(false) end
    if row.highlight then
        row.highlight:SetAlpha(modern and 0 or 1)
        if not modern then SetSolidTexture(row.highlight, unpack(p.rowHover or {1, 1, 1, 0.14})) end
    end

    if entry.divider then
        SetSolidTexture(row.divider, unpack(p.cardBorder or {0.4, 0.4, 0.45, 0.7}))
        if row.check1 then row.check1:Hide() end
        if row.check2 then row.check2:Hide() end
        if row.chevron then row.chevron:Hide() end

        return 0
    end

    if entry.title then
        if row.check1 then row.check1:Hide() end
        if row.check2 then row.check2:Hide() end
        if row.chevron then row.chevron:Hide() end
        row.label:ClearAllPoints()
        row.label:SetPoint("LEFT", row, "LEFT", 8, 0)
        row.label:SetTextColor(unpack(p.labelText or p.textActive))

        return 8
    end

    local labelLeft = 8
    local useModernChecks = modern and ((entry.dual and type(entry.zone) == "function" and type(entry.azeroth) == "function") or entry.checked ~= nil)
    if useModernChecks then
        row.check1 = row.check1 or CreateMenuCheck(row)
        row.check1:ClearAllPoints()
        row.check1:SetPoint("LEFT", row, "LEFT", 8, 0)
        if entry.dual then
            row.check2 = row.check2 or CreateMenuCheck(row)
            row.check2:ClearAllPoints()
            row.check2:SetPoint("LEFT", row.check1, "RIGHT", 4, 0)
            row.check1:Apply(p, entry.zone() == true, false, entry.disabled)
            row.check2:Apply(p, entry.azeroth() == true, false, entry.disabled)
            labelLeft = 44
        else
            if row.check2 then row.check2:Hide() end
            row.check1:Apply(p, IsChecked(entry), entry.radio == true, entry.disabled)
            labelLeft = 26
        end

        row.label:SetText(entry.text or "")
    else
        if row.check1 then row.check1:Hide() end
        if row.check2 then row.check2:Hide() end
        row.label:SetText(FormatCustomText(entry))
    end

    row.label:ClearAllPoints()
    row.label:SetPoint("LEFT", row, "LEFT", labelLeft, 0)
    row.label:SetTextColor(unpack(entry.disabled and p.disabled or p.text))
    local hasChildren = entry.children ~= nil and #entry.children > 0
    if modern and hasChildren then
        row.arrow:Hide()
        if row.chevron == nil then
            row.chevron = row:CreateTexture(nil, "OVERLAY")
            row.chevron:SetSize(12, 12)
            row.chevron:SetPoint("RIGHT", row, "RIGHT", -6, 0)
        end

        row.chevron:SetTexture(UI.MEDIA .. "chevron")
        row.chevron:SetVertexColor(p.muted[1], p.muted[2], p.muted[3], 1)
        pcall(row.chevron.SetRotation, row.chevron, math.pi / 2)
        row.chevron:Show()
    else
        if row.chevron then row.chevron:Hide() end
        row.arrow:SetShown(hasChildren)
        if hasChildren then row.arrow:SetTextColor(unpack(p.muted)) end
    end

    return labelLeft
end

local function RefreshCustomLevels()
    local p = GetMenuPalette()
    for i = 1, #customLevels do
        local frame = customLevels[i]
        if frame ~= nil and frame:IsShown() and frame.rows ~= nil then
            ApplyLevelTheme(frame, p)
            for _, row in ipairs(frame.rows) do
                if row:IsShown() and row.entry ~= nil then
                    StyleCustomRow(row, row.entry, p)
                end
            end
        end
    end
end

function D4:RefreshCustomContextMenuTheme()
    RefreshCustomLevels()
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
        local p = GetMenuPalette()
        local UI = D4.UI
        if p.native ~= true and UI ~= nil and UI.CreateRoundShape ~= nil then
            if sel.hoverShape == nil then sel.hoverShape = UI:CreateRoundShape(sel, "BACKGROUND", -6, 4, sel, 0) end
            sel.hoverShape:Paint(p.hover or p.control)
            sel.hoverShape:SetShown(true)
        end

        if entry.children ~= nil and #entry.children > 0 then
            ShowCustomLevel(sel.level + 1, entry.children, sel, true)
        else
            CloseCustomFrom(sel.level + 1)
        end
    end)
    row:SetScript("OnLeave", function(sel)
        if sel.hoverShape then sel.hoverShape:SetShown(false) end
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
    local p = GetMenuPalette()
    ApplyLevelTheme(frame, p)
    frame.entries = entries
    local width = MIN_WIDTH
    local y = -MENU_PAD
    for i, entry in ipairs(entries) do
        local row = AcquireCustomRow(frame, i)
        row.entry = entry
        row.level = level
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, y)
        row:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, y)
        if entry.divider then
            row:SetHeight(DIVIDER_HEIGHT)
            row:EnableMouse(false)
            row.divider:Show()
            row.label:Hide()
            row.arrow:Hide()
            StyleCustomRow(row, entry, p)
            y = y - DIVIDER_HEIGHT
        elseif entry.title then
            row:SetHeight(ROW_HEIGHT)
            row:EnableMouse(false)
            row.divider:Hide()
            row.arrow:Hide()
            row.label:Show()
            row.label:SetFontObject(GameFontNormalSmall)
            row.label:SetText(entry.text or "")
            local leftOff = StyleCustomRow(row, entry, p)
            local tw = leftOff + (row.label:GetStringWidth() or 0) + 18
            if tw > width then width = tw end
            y = y - ROW_HEIGHT
        else
            row:SetHeight(ROW_HEIGHT)
            row:EnableMouse(true)
            row.divider:Hide()
            row.label:Show()
            row.label:SetFontObject(entry.disabled and GameFontDisableSmall or GameFontHighlightSmall)
            local leftOff = StyleCustomRow(row, entry, p)
            local hasChildren = entry.children ~= nil and #entry.children > 0
            local tw = leftOff + (row.label:GetStringWidth() or 0) + (hasChildren and 28 or 18)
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
