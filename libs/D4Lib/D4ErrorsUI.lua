local _, D4 = ...
local reg = D4.GetErrorsRegistry and D4:GetErrorsRegistry() or _G["D4ErrorsRegistry"]
if type(reg) ~= "table" then return end

function D4:OpenErrorsWindow()
    if reg.OpenUserWindow then reg.OpenUserWindow() end
end

function D4:OpenDevErrorsWindow()
    if reg.OpenDevWindow then reg.OpenDevWindow() end
end

if reg.uiInitialized then return end
reg.uiInitialized = true

local CIRCLE_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local USER_ICON = "Interface\\Icons\\INV_Misc_Note_01"
local DEV_ICON = 132115

local ui = {
    userBtn = nil,
    devBtn = nil,
    userWin = nil,
    devWin = nil,
    pwWin = nil,
    copyWin = nil,
    userTab = nil,
    devTab = nil,
}

local function T(key, ...)
    local d4 = reg.d4 or D4
    if d4 and d4.Trans then return d4:Trans(key, nil, ...) end

    return key
end

local function ApplyBackdrop(frame)
    if frame.SetBackdrop then
        frame:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true,
            tileSize = 32,
            edgeSize = 24,
            insets = {
                left = 6,
                right = 6,
                top = 6,
                bottom = 6,
            },
        })
    end
end

local function CreateDialogFrame(width, height, strata)
    local template = BackdropTemplateMixin and "BackdropTemplate" or nil
    local frame = CreateFrame("Frame", nil, UIParent, template)
    frame:SetSize(width, height)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 30)
    frame:SetFrameStrata(strata or "HIGH")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    ApplyBackdrop(frame)
    frame:Hide()

    return frame
end

local function CreateActionButton(parent, width, height, text, onClick)
    local d4 = reg.d4 or D4
    local btn = (d4 and d4.CreateButton and d4:CreateButton(nil, parent)) or CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(width, height)
    btn:SetText(text or "")
    if onClick then btn:SetScript("OnClick", onClick) end

    return btn
end

local function CreateCheckButton(parent, label, onClick)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(22, 22)
    local fs = cb:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    fs:SetText(label or "")
    cb.label = fs
    if onClick then
        cb:SetScript("OnClick", function(self)
            onClick(self:GetChecked() == true)
        end)
    end

    return cb
end

local function CreateBadgeCircle(parent, size, r, g, b)
    local badge = CreateFrame("Frame", nil, parent)
    badge:SetSize(size, size)
    badge:SetFrameLevel((parent:GetFrameLevel() or 1) + 6)

    local ring = badge:CreateTexture(nil, "ARTWORK", nil, 1)
    ring:SetPoint("CENTER", badge, "CENTER", 0, 0)
    ring:SetSize(size + 2, size + 2)
    ring:SetTexture(CIRCLE_MASK)
    ring:SetVertexColor(0, 0, 0, 0.9)

    local fill = badge:CreateTexture(nil, "ARTWORK", nil, 2)
    fill:SetAllPoints(badge)
    fill:SetTexture(CIRCLE_MASK)
    fill:SetVertexColor(r, g, b, 1)

    local text = badge:CreateFontString(nil, "OVERLAY", "GameFontHighlightExtraSmall")
    text:SetPoint("CENTER", badge, "CENTER", 0, 0)
    text:SetJustifyH("CENTER")
    badge.text = text
    badge.fill = fill

    function badge:SetCount(n)
        local count = tonumber(n) or 0
        if count <= 0 then
            self:Hide()
            return
        end

        if count > 99 then
            self.text:SetText("99+")
        else
            self.text:SetText(tostring(count))
        end

        self:Show()
    end

    badge:Hide()
    return badge
end

local function EnsureCopyPopup()
    if ui.copyWin ~= nil then return ui.copyWin end
    local frame = CreateDialogFrame(560, 360, "FULLSCREEN_DIALOG")
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", frame, "TOP", 0, -14)
    title:SetText(T("LID_D4ERR_COPYTITLE"))
    frame.title = title

    local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("TOP", title, "BOTTOM", 0, -4)
    hint:SetText(T("LID_D4ERR_COPYHINT"))
    frame.hint = hint

    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -56)
    scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -36, 48)

    local editBox = CreateFrame("EditBox", nil, scroll)
    editBox:SetMultiLine(true)
    editBox:SetFontObject("ChatFontNormal")
    editBox:SetWidth(500)
    editBox:SetAutoFocus(false)
    editBox:SetScript("OnEscapePressed", function() frame:Hide() end)
    editBox:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    editBox:SetScript("OnTextChanged", function(self, userInput)
        if userInput and frame.rawText and self:GetText() ~= frame.rawText then
            self:SetText(frame.rawText)
            self:HighlightText()
        end
    end)
    editBox:SetScript("OnKeyDown", function(_, key)
        if key == "C" and ((IsControlKeyDown and IsControlKeyDown()) or (IsMetaKeyDown and IsMetaKeyDown())) and C_Timer and C_Timer.After then
            C_Timer.After(0, function()
                if frame:IsShown() then frame:Hide() end
            end)
        end
    end)

    scroll:SetScrollChild(editBox)
    frame.editBox = editBox

    local closeBtn = CreateActionButton(frame, 100, 24, T("LID_D4ERR_CLOSE"), function() frame:Hide() end)
    closeBtn:SetPoint("BOTTOM", frame, "BOTTOM", 0, 14)

    frame:SetScript("OnHide", function()
        if frame.editBox then frame.editBox:ClearFocus() end
    end)

    ui.copyWin = frame
    return frame
end

local function ShowCopyPopup(text)
    local frame = EnsureCopyPopup()
    frame.rawText = tostring(text or "")
    frame.title:SetText(T("LID_D4ERR_COPYTITLE"))
    frame.hint:SetText(T("LID_D4ERR_COPYHINT"))
    frame.editBox:SetText(frame.rawText)
    frame:Show()
    frame:Raise()
    frame.editBox:SetFocus()
    frame.editBox:HighlightText()
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function()
            if frame:IsShown() and frame.editBox then
                frame.editBox:SetFocus()
                frame.editBox:HighlightText()
            end
        end)
    end
end

local function FormatShortLine(msg)
    if type(msg) ~= "string" then return "" end
    local s = msg:gsub("\r\n", " "):gsub("\n", " "):gsub("%s+", " ")
    if #s > 88 then return string.sub(s, 1, 85) .. "..." end

    return s
end

local function ShowEntryTooltip(owner, entry, isDev)
    if not GameTooltip then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:ClearLines()
    GameTooltip:AddLine((entry.addon or "?") .. " v" .. (entry.version or "0.0.0"), 1, 0.82, 0)
    if isDev then
        GameTooltip:AddLine(
            string.format("%s | %s | #%s | %d×", T("LID_D4ERR_PLAYERS", entry.players or 1), tostring(entry.flavor or "?"), tostring(entry.hash or "?"), entry.totalCount or 1),
            0.65,
            0.85,
            1
        )
    else
        GameTooltip:AddLine(
            string.format("%s | #%s | %d×", tostring(entry.flavor or "?"), tostring(entry.hash or "?"), entry.count or 1),
            0.65,
            0.85,
            1
        )
    end

    GameTooltip:AddLine(tostring(entry.msg or ""), 1, 0.35, 0.35, true)
    if type(entry.stack) == "string" and entry.stack ~= "" then
        GameTooltip:AddLine(" ", 1, 1, 1)
        GameTooltip:AddLine(entry.stack, 0.85, 0.85, 0.85, true)
    end

    GameTooltip:Show()
end

local function CreateTabButton(parent, badgeR, badgeG, badgeB)
    local tab = CreateFrame("Button", nil, parent)
    tab:SetHeight(26)

    local bg = tab:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(tab)
    bg:SetColorTexture(0.16, 0.16, 0.2, 0.9)
    tab.bg = bg

    local border = tab:CreateTexture(nil, "BORDER")
    border:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 0, 0)
    border:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", 0, 0)
    border:SetHeight(2)
    border:SetColorTexture(0.95, 0.75, 0.2, 1)
    border:Hide()
    tab.activeLine = border

    local label = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("LEFT", tab, "LEFT", 8, 0)
    tab.label = label

    local badge = CreateBadgeCircle(tab, 18, badgeR, badgeG, badgeB)
    badge:SetPoint("RIGHT", tab, "RIGHT", -6, 0)
    tab.badge = badge

    return tab
end

local function LayoutTabs(win, groups, selectedAddon, badgeR, badgeG, badgeB, onSelect)
    win.tabButtons = win.tabButtons or {}
    local active = selectedAddon
    local found = false
    for i = 1, #groups do
        if groups[i].addon == active then
            found = true
            break
        end
    end

    if not found then
        active = groups[1] and groups[1].addon or nil
    end

    local x = 0
    local y = 0
    local maxW = (win.tabArea:GetWidth() or 640)
    for i = 1, #groups do
        local g = groups[i]
        local tab = win.tabButtons[i]
        if tab == nil then
            tab = CreateTabButton(win.tabArea, badgeR, badgeG, badgeB)
            win.tabButtons[i] = tab
        end

        tab.label:SetText(g.addon)
        local textW = tab.label:GetStringWidth() or (#g.addon * 7)
        local tabW = math.max(92, math.floor(textW + 38))
        if x > 0 and x + tabW > maxW then
            x = 0
            y = y - 30
        end

        tab:ClearAllPoints()
        tab:SetPoint("TOPLEFT", win.tabArea, "TOPLEFT", x, y)
        tab:SetWidth(tabW)
        x = x + tabW + 6

        local isSelected = g.addon == active
        if isSelected then
            tab.bg:SetColorTexture(0.28, 0.28, 0.36, 1)
            tab.activeLine:Show()
            tab.label:SetTextColor(1, 0.9, 0.4)
        else
            tab.bg:SetColorTexture(0.14, 0.14, 0.18, 0.9)
            tab.activeLine:Hide()
            tab.label:SetTextColor(0.85, 0.85, 0.85)
        end

        tab.badge:SetCount(g.count)
        tab:SetScript("OnClick", function() onSelect(g.addon) end)
        tab:Show()
    end

    for i = #groups + 1, #win.tabButtons do
        win.tabButtons[i]:Hide()
    end

    local tabHeight = (#groups > 0) and (math.abs(y) + 30) or 4
    win.tabArea:SetHeight(tabHeight)
    return active
end

local function CreateRowFrame(parent, isDev)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(isDev and 40 or 34)
    row:EnableMouse(true)

    local bg = row:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(row)
    row.bg = bg

    local msgText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    msgText:SetJustifyH("LEFT")
    msgText:SetWordWrap(false)
    row.msgText = msgText

    local metaText = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    metaText:SetJustifyH("LEFT")
    metaText:SetWordWrap(false)
    row.metaText = metaText

    local copyBtn = CreateActionButton(row, 68, 22, T("LID_D4ERR_COPY"))
    row.copyBtn = copyBtn

    if isDev then
        local ignBtn = CreateActionButton(row, 68, 22, T("LID_D4ERR_IGNORE"))
        ignBtn:SetPoint("RIGHT", row, "RIGHT", -6, 0)
        copyBtn:SetPoint("RIGHT", ignBtn, "LEFT", -6, 0)
        msgText:SetPoint("TOPLEFT", row, "TOPLEFT", 8, -5)
        msgText:SetPoint("RIGHT", copyBtn, "LEFT", -8, 0)
        metaText:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 8, 5)
        metaText:SetPoint("RIGHT", copyBtn, "LEFT", -8, 0)
        row.ignBtn = ignBtn
    else
        copyBtn:SetPoint("RIGHT", row, "RIGHT", -6, 0)
        msgText:SetPoint("TOPLEFT", row, "TOPLEFT", 8, -4)
        msgText:SetPoint("RIGHT", copyBtn, "LEFT", -8, 0)
        metaText:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 8, 4)
        metaText:SetPoint("RIGHT", copyBtn, "LEFT", -8, 0)
    end

    return row
end

local RefreshUserWindow
local RefreshDevWindow
local RefreshButtons

local function EnsureUserWindow()
    if ui.userWin ~= nil then return ui.userWin end
    local win = CreateDialogFrame(680, 440, "HIGH")

    local icon = win:CreateTexture(nil, "OVERLAY")
    icon:SetSize(20, 20)
    icon:SetPoint("TOPLEFT", win, "TOPLEFT", 14, -12)
    icon:SetTexture(USER_ICON)

    local title = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("LEFT", icon, "RIGHT", 8, 0)
    title:SetText(T("LID_D4ERR_TITLE"))
    win.title = title

    local closeX = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    closeX:SetPoint("TOPRIGHT", win, "TOPRIGHT", -4, -4)
    closeX:SetScript("OnClick", function() win:Hide() end)

    local tabArea = CreateFrame("Frame", nil, win)
    tabArea:SetPoint("TOPLEFT", win, "TOPLEFT", 16, -42)
    tabArea:SetPoint("TOPRIGHT", win, "TOPRIGHT", -16, -42)
    tabArea:SetHeight(30)
    win.tabArea = tabArea

    local scroll = CreateFrame("ScrollFrame", nil, win, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", tabArea, "BOTTOMLEFT", 0, -8)
    scroll:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -36, 48)
    win.scroll = scroll

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(616, 200)
    scroll:SetScrollChild(content)
    win.content = content
    win.rows = {}

    local emptyText = win:CreateFontString(nil, "OVERLAY", "GameFontDisableLarge")
    emptyText:SetPoint("CENTER", scroll, "CENTER", 0, 0)
    emptyText:SetText(T("LID_D4ERR_EMPTY"))
    win.emptyText = emptyText

    local mmCb = CreateCheckButton(win, T("LID_D4ERR_MMBTN"), function(on)
        reg.SetSetting("D4ERRORS_MMBTN", on)
    end)
    mmCb:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 14, 14)
    win.mmCb = mmCb

    local compCb = CreateCheckButton(win, T("LID_D4ERR_COMP"), function(on)
        reg.SetSetting("D4ERRORS_COMP", on)
    end)
    compCb:SetPoint("LEFT", mmCb.label, "RIGHT", 16, 0)
    win.compCb = compCb

    local clearBtn = CreateActionButton(win, 82, 24, T("LID_D4ERR_CLEAR"), function()
        reg.ClearLocalErrors(nil)
    end)
    clearBtn:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -16, 14)

    local copyAllBtn = CreateActionButton(win, 108, 24, T("LID_D4ERR_ALLCOPY"), function()
        local bucket = ui.userTab and reg.byAddon[ui.userTab]
        if not bucket or #bucket == 0 then return end
        local parts = {}
        for i = 1, #bucket do
            tinsert(parts, reg.FormatErrorReport(bucket[i], false))
        end

        ShowCopyPopup(table.concat(parts, "\n\n---\n\n"))
    end)
    copyAllBtn:SetPoint("RIGHT", clearBtn, "LEFT", -8, 0)
    win.copyAllBtn = copyAllBtn

    ui.userWin = win
    return win
end

RefreshUserWindow = function()
    local win = ui.userWin
    if win == nil or not win:IsShown() then return end
    win.mmCb:SetChecked(reg.GetSetting("D4ERRORS_MMBTN"))
    win.compCb:SetChecked(reg.GetSetting("D4ERRORS_COMP"))
    local groups, total = reg.GetLocalAddonCounts()
    ui.userTab = LayoutTabs(win, groups, ui.userTab, 0.85, 0.16, 0.16, function(addonName)
        ui.userTab = addonName
        RefreshUserWindow()
    end)

    local entries = nil
    for i = 1, #groups do
        if groups[i].addon == ui.userTab then
            entries = groups[i].entries
            break
        end
    end

    if total == 0 or entries == nil or #entries == 0 then
        win.emptyText:Show()
        for i = 1, #win.rows do
            win.rows[i]:Hide()
        end

        win.content:SetHeight(100)
        return
    end

    win.emptyText:Hide()
    local rowW = math.max(540, (win.scroll:GetWidth() or 616) - 4)
    win.content:SetWidth(rowW)
    for i = 1, #entries do
        local entry = entries[i]
        local row = win.rows[i]
        if row == nil then
            row = CreateRowFrame(win.content, false)
            win.rows[i] = row
        end

        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", win.content, "TOPLEFT", 0, -((i - 1) * 36))
        row:SetWidth(rowW)
        if i % 2 == 1 then
            row.bg:SetColorTexture(0.12, 0.12, 0.16, 0.85)
        else
            row.bg:SetColorTexture(0.08, 0.08, 0.11, 0.85)
        end

        row.msgText:SetText(FormatShortLine(entry.msg))
        local sentTag = entry.sent and (" |cff44dd66[" .. T("LID_D4ERR_SENT") .. "]|r") or ""
        row.metaText:SetText(string.format("v%s  |  %dx  |  #%s%s", tostring(entry.version or "0.0.0"), entry.count or 1, tostring(entry.hash or "?"), sentTag))
        row.copyBtn:SetScript("OnClick", function()
            ShowCopyPopup(reg.FormatErrorReport(entry, false))
        end)
        row:SetScript("OnEnter", function(self) ShowEntryTooltip(self, entry, false) end)
        row:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        row:Show()
    end

    for i = #entries + 1, #win.rows do
        win.rows[i]:Hide()
    end

    win.content:SetHeight(math.max(100, #entries * 36))
end

local function EnsurePasswordWindow()
    if ui.pwWin ~= nil then return ui.pwWin end
    local frame = CreateDialogFrame(360, 152, "DIALOG")
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", frame, "TOP", 0, -14)
    title:SetText(T("LID_D4ERR_DEVTITLE"))

    local prompt = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    prompt:SetPoint("TOP", title, "BOTTOM", 0, -8)
    prompt:SetText(T("LID_D4ERR_PWENTER"))

    local editBox = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    editBox:SetSize(240, 24)
    editBox:SetPoint("TOP", prompt, "BOTTOM", 0, -8)
    editBox:SetAutoFocus(false)
    if editBox.SetPassword then editBox:SetPassword(true) end
    frame.editBox = editBox

    local errLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontRedSmall")
    errLabel:SetPoint("TOP", editBox, "BOTTOM", 0, -4)
    errLabel:SetText("")
    frame.errLabel = errLabel

    local function Submit()
        local pw = editBox:GetText() or ""
        if reg.TryUnlockDeveloper(pw) then
            editBox:SetText("")
            errLabel:SetText("")
            frame:Hide()
            RefreshButtons()
            D4:OpenDevErrorsWindow()
        else
            errLabel:SetText(T("LID_D4ERR_PWWRONG"))
            editBox:SetFocus()
            editBox:HighlightText()
        end
    end

    editBox:SetScript("OnEnterPressed", Submit)
    editBox:SetScript("OnEscapePressed", function() frame:Hide() end)

    local unlockBtn = CreateActionButton(frame, 100, 24, T("LID_D4ERR_PWUNLOCK"), Submit)
    unlockBtn:SetPoint("BOTTOMRIGHT", frame, "BOTTOM", -6, 12)

    local closeBtn = CreateActionButton(frame, 100, 24, T("LID_D4ERR_CLOSE"), function() frame:Hide() end)
    closeBtn:SetPoint("BOTTOMLEFT", frame, "BOTTOM", 6, 12)

    ui.pwWin = frame
    return frame
end

local function EnsureDevWindow()
    if ui.devWin ~= nil then return ui.devWin end
    local win = CreateDialogFrame(720, 470, "HIGH")

    local icon = win:CreateTexture(nil, "OVERLAY")
    icon:SetSize(20, 20)
    icon:SetPoint("TOPLEFT", win, "TOPLEFT", 14, -12)
    icon:SetTexture(DEV_ICON)

    local title = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("LEFT", icon, "RIGHT", 8, 0)
    title:SetText(T("LID_D4ERR_DEVTITLE"))

    local closeX = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    closeX:SetPoint("TOPRIGHT", win, "TOPRIGHT", -4, -4)
    closeX:SetScript("OnClick", function() win:Hide() end)

    local statusText = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusText:SetPoint("RIGHT", closeX, "LEFT", -8, 0)
    statusText:SetText("")
    win.statusText = statusText

    local pullBtn = CreateActionButton(win, 110, 24, T("LID_D4ERR_PULL"), function()
        local ok, reason, extra = reg.PullErrors(true)
        if ok then
            win.statusText:SetText("|cff44dd66" .. T("LID_D4ERR_PULLSENT") .. "|r")
        elseif reason == "not_trusted" then
            win.statusText:SetText("|cffffaa33" .. T("LID_D4ERR_DEVNOPULL") .. "|r")
        elseif reason == "cooldown" then
            win.statusText:SetText("|cffffcc44" .. T("LID_D4ERR_PULLCOOLDOWN", extra or 0) .. "|r")
        else
            win.statusText:SetText("|cff88ccff" .. T("LID_D4ERR_PULLSENT") .. "|r")
        end
    end)
    pullBtn:SetPoint("LEFT", title, "RIGHT", 16, 0)
    win.pullBtn = pullBtn

    local tabArea = CreateFrame("Frame", nil, win)
    tabArea:SetPoint("TOPLEFT", win, "TOPLEFT", 16, -42)
    tabArea:SetPoint("TOPRIGHT", win, "TOPRIGHT", -16, -42)
    tabArea:SetHeight(30)
    win.tabArea = tabArea

    local scroll = CreateFrame("ScrollFrame", nil, win, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", tabArea, "BOTTOMLEFT", 0, -8)
    scroll:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -36, 48)
    win.scroll = scroll

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(656, 200)
    scroll:SetScrollChild(content)
    win.content = content
    win.rows = {}

    local emptyText = win:CreateFontString(nil, "OVERLAY", "GameFontDisableLarge")
    emptyText:SetPoint("CENTER", scroll, "CENTER", 0, 0)
    emptyText:SetText(T("LID_D4ERR_EMPTY"))
    win.emptyText = emptyText

    local mmCb = CreateCheckButton(win, T("LID_D4ERR_DEVMMBTN"), function(on)
        reg.SetSetting("D4ERRORS_DEV_MMBTN", on)
    end)
    mmCb:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 14, 14)
    win.mmCb = mmCb

    local compCb = CreateCheckButton(win, T("LID_D4ERR_DEVCOMP"), function(on)
        reg.SetSetting("D4ERRORS_DEV_COMP", on)
    end)
    compCb:SetPoint("LEFT", mmCb.label, "RIGHT", 14, 0)
    win.compCb = compCb

    local clearBtn = CreateActionButton(win, 74, 24, T("LID_D4ERR_CLEAR"), function()
        reg.ClearDevInbox(nil)
    end)
    clearBtn:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -16, 14)

    local resetIgnBtn = CreateActionButton(win, 118, 24, T("LID_D4ERR_RESETIGN"), function()
        reg.ResetDevIgnored()
    end)
    resetIgnBtn:SetPoint("RIGHT", clearBtn, "LEFT", -6, 0)

    local copyAllBtn = CreateActionButton(win, 98, 24, T("LID_D4ERR_ALLCOPY"), function()
        local groups = reg.GetDevAddonCounts()
        for i = 1, #groups do
            if groups[i].addon == ui.devTab then
                local parts = {}
                for j = 1, #groups[i].entries do
                    tinsert(parts, reg.FormatErrorReport(groups[i].entries[j], true))
                end

                ShowCopyPopup(table.concat(parts, "\n\n---\n\n"))
                return
            end
        end
    end)
    copyAllBtn:SetPoint("RIGHT", resetIgnBtn, "LEFT", -6, 0)

    ui.devWin = win
    return win
end

RefreshDevWindow = function()
    local win = ui.devWin
    if win == nil or not win:IsShown() then return end
    win.mmCb:SetChecked(reg.GetSetting("D4ERRORS_DEV_MMBTN"))
    win.compCb:SetChecked(reg.GetSetting("D4ERRORS_DEV_COMP"))
    local groups, total = reg.GetDevAddonCounts()
    ui.devTab = LayoutTabs(win, groups, ui.devTab, 0.15, 0.55, 0.9, function(addonName)
        ui.devTab = addonName
        RefreshDevWindow()
    end)

    local entries = nil
    for i = 1, #groups do
        if groups[i].addon == ui.devTab then
            entries = groups[i].entries
            break
        end
    end

    if total == 0 or entries == nil or #entries == 0 then
        win.emptyText:Show()
        for i = 1, #win.rows do
            win.rows[i]:Hide()
        end

        win.content:SetHeight(100)
        return
    end

    win.emptyText:Hide()
    local rowW = math.max(580, (win.scroll:GetWidth() or 656) - 4)
    win.content:SetWidth(rowW)
    for i = 1, #entries do
        local entry = entries[i]
        local row = win.rows[i]
        if row == nil then
            row = CreateRowFrame(win.content, true)
            win.rows[i] = row
        end

        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", win.content, "TOPLEFT", 0, -((i - 1) * 42))
        row:SetWidth(rowW)
        if i % 2 == 1 then
            row.bg:SetColorTexture(0.12, 0.14, 0.18, 0.85)
        else
            row.bg:SetColorTexture(0.08, 0.1, 0.13, 0.85)
        end

        row.msgText:SetText(FormatShortLine(entry.msg))
        row.metaText:SetText(
            string.format(
                "%s  |  %dx  |  v%s  |  %s  |  #%s",
                T("LID_D4ERR_PLAYERS", entry.players or 1),
                entry.totalCount or 1,
                tostring(entry.version or "0.0.0"),
                tostring(entry.flavor or "?"),
                tostring(entry.hash or "?")
            )
        )
        row.copyBtn:SetScript("OnClick", function()
            ShowCopyPopup(reg.FormatErrorReport(entry, true))
        end)
        row.ignBtn:SetScript("OnClick", function()
            reg.IgnoreDevError(entry.hash)
        end)
        row:SetScript("OnEnter", function(self) ShowEntryTooltip(self, entry, true) end)
        row:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        row:Show()
    end

    for i = #entries + 1, #win.rows do
        win.rows[i]:Hide()
    end

    win.content:SetHeight(math.max(100, #entries * 42))
end

local function EnsureUserMinimapButton()
    if ui.userBtn ~= nil then return ui.userBtn end
    local d4 = reg.d4 or D4
    if not d4 or not d4.CreateMinimapButton then return nil end
    local btn = d4:CreateMinimapButton({
        name = "D4Bugs",
        icon = USER_ICON,
        dbtab = reg.mmUserDB,
        dbkey = "",
        addoncomp = true,
        addoncompEnabled = reg.GetSetting("D4ERRORS_COMP"),
        vTT = {
            { T("LID_D4ERR_TITLE"), "" },
            { T("LID_LEFTCLICK"), T("LID_D4ERR_TTUSER") },
        },
        funcL = function() reg.OpenUserWindow() end,
        funcR = function() reg.OpenUserWindow() end,
    })

    if btn then
        btn:HookScript("OnDragStop", function() reg.SaveDB() end)
        btn.d4ErrBadge = CreateBadgeCircle(btn, 16, 0.85, 0.16, 0.16)
        btn.d4ErrBadge:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 3, 3)
        ui.userBtn = btn
    end

    return btn
end

local function EnsureDevMinimapButton()
    if not reg.IsDeveloperUnlocked() then return nil end
    if ui.devBtn ~= nil then return ui.devBtn end
    local d4 = reg.d4 or D4
    if not d4 or not d4.CreateMinimapButton then return nil end
    local btn = d4:CreateMinimapButton({
        name = "D4BugsDev",
        icon = DEV_ICON,
        dbtab = reg.mmDevDB,
        dbkey = "",
        addoncomp = true,
        addoncompEnabled = reg.GetSetting("D4ERRORS_DEV_COMP"),
        vTT = {
            { T("LID_D4ERR_DEVTITLE"), "" },
            { T("LID_LEFTCLICK"), T("LID_D4ERR_TTDEV") },
        },
        funcL = function() reg.OpenDevWindow() end,
        funcR = function() reg.PullErrors(true) end,
    })

    if btn then
        btn:HookScript("OnDragStop", function() reg.SaveDB() end)
        btn.d4ErrBadge = CreateBadgeCircle(btn, 16, 0.15, 0.55, 0.9)
        btn.d4ErrBadge:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 3, 3)
        ui.devBtn = btn
    end

    return btn
end

RefreshButtons = function()
    local d4 = reg.d4 or D4
    if not d4 then return end
    local _, totalLocal = reg.GetLocalAddonCounts()
    local uBtn = EnsureUserMinimapButton()
    if uBtn then
        if totalLocal > 0 and reg.GetSetting("D4ERRORS_MMBTN") then
            if d4.ShowMMBtn then d4:ShowMMBtn("D4Bugs") end
        else
            if d4.HideMMBtn then d4:HideMMBtn("D4Bugs") end
        end

        if uBtn.d4ErrBadge then uBtn.d4ErrBadge:SetCount(totalLocal) end
        if uBtn.d4CompartmentEntry then
            uBtn.d4CompartmentEntry.text = totalLocal > 0 and ("D4Bugs (" .. totalLocal .. ")") or "D4Bugs"
        end

        if d4.SetAddonCompartmentEnabled then
            d4:SetAddonCompartmentEnabled("D4Bugs", reg.GetSetting("D4ERRORS_COMP"))
        end
    end

    if reg.IsDeveloperUnlocked() then
        local _, totalDev, unreadDev = reg.GetDevAddonCounts()
        local dBtn = EnsureDevMinimapButton()
        if dBtn then
            if reg.GetSetting("D4ERRORS_DEV_MMBTN") then
                if d4.ShowMMBtn then d4:ShowMMBtn("D4BugsDev") end
            else
                if d4.HideMMBtn then d4:HideMMBtn("D4BugsDev") end
            end

            local badgeCount = unreadDev > 0 and unreadDev or totalDev
            if dBtn.d4ErrBadge then dBtn.d4ErrBadge:SetCount(badgeCount) end
            if dBtn.d4CompartmentEntry then
                dBtn.d4CompartmentEntry.text = badgeCount > 0 and ("D4BugsDev (" .. badgeCount .. ")") or "D4BugsDev"
            end

            if d4.SetAddonCompartmentEnabled then
                d4:SetAddonCompartmentEnabled("D4BugsDev", reg.GetSetting("D4ERRORS_DEV_COMP"))
            end
        end
    end
end

function reg.OpenUserWindow()
    local win = EnsureUserWindow()
    if win:IsShown() then
        win:Hide()
        return
    end

    win:Show()
    win:Raise()
    RefreshUserWindow()
end

function reg.OpenDevWindow()
    if not reg.IsDeveloperUnlocked() then
        local pw = EnsurePasswordWindow()
        pw.errLabel:SetText("")
        pw.editBox:SetText("")
        pw:Show()
        pw:Raise()
        pw.editBox:SetFocus()
        return
    end

    local win = EnsureDevWindow()
    if win:IsShown() then
        win:Hide()
        return
    end

    reg.MarkAllDevRead()
    win:Show()
    win:Raise()
    RefreshDevWindow()
end

reg.AddUIListener(function()
    RefreshButtons()
    RefreshUserWindow()
    RefreshDevWindow()
end)

_G["SLASH_D4BUGS1"] = "/d4bugs"
SlashCmdList["D4BUGS"] = function(msg)
    local cmd = string.lower((msg or ""):match("^%s*(.-)%s*$") or "")
    local d4 = reg.d4 or D4
    if cmd == "mmbtn" or cmd == "minimap" then
        local nextVal = not reg.GetSetting("D4ERRORS_MMBTN")
        reg.SetSetting("D4ERRORS_MMBTN", nextVal)
        if d4 and d4.MSG then d4:MSG(T("LID_D4ERR_MMBTN") .. ": " .. (nextVal and "ON" or "OFF")) end
    elseif cmd == "comp" or cmd == "compartment" then
        local nextVal = not reg.GetSetting("D4ERRORS_COMP")
        reg.SetSetting("D4ERRORS_COMP", nextVal)
        if d4 and d4.MSG then d4:MSG(T("LID_D4ERR_COMP") .. ": " .. (nextVal and "ON" or "OFF")) end
    elseif cmd == "clear" then
        reg.ClearLocalErrors(nil)
    else
        D4:OpenErrorsWindow()
    end
end

_G["SLASH_D4ERRDEV1"] = "/d4errdev"
SlashCmdList["D4ERRDEV"] = function(msg)
    local cmd = string.lower((msg or ""):match("^%s*(.-)%s*$") or "")
    local d4 = reg.d4 or D4
    if not reg.IsDeveloperUnlocked() then
        D4:OpenDevErrorsWindow()
        return
    end

    if cmd == "pull" then
        local ok, reason, extra = reg.PullErrors(true)
        if d4 and d4.MSG then
            if ok then
                d4:MSG(T("LID_D4ERR_PULLSENT"))
            elseif reason == "not_trusted" then
                d4:MSG(T("LID_D4ERR_DEVNOPULL"))
            elseif reason == "cooldown" then
                d4:MSG(T("LID_D4ERR_PULLCOOLDOWN", extra or 0))
            end
        end
    elseif cmd == "mmbtn" or cmd == "minimap" then
        local nextVal = not reg.GetSetting("D4ERRORS_DEV_MMBTN")
        reg.SetSetting("D4ERRORS_DEV_MMBTN", nextVal)
        if d4 and d4.MSG then d4:MSG(T("LID_D4ERR_DEVMMBTN") .. ": " .. (nextVal and "ON" or "OFF")) end
    elseif cmd == "comp" or cmd == "compartment" then
        local nextVal = not reg.GetSetting("D4ERRORS_DEV_COMP")
        reg.SetSetting("D4ERRORS_DEV_COMP", nextVal)
        if d4 and d4.MSG then d4:MSG(T("LID_D4ERR_DEVCOMP") .. ": " .. (nextVal and "ON" or "OFF")) end
    else
        D4:OpenDevErrorsWindow()
    end
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(sel)
    sel:UnregisterEvent("PLAYER_LOGIN")
    RefreshButtons()
    if C_Timer and C_Timer.After then
        C_Timer.After(2.0, RefreshButtons)
    end
end)
