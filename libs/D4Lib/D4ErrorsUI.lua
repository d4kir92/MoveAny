local AddonName, D4 = ...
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
local CHECK_TEX = "Interface\\RaidFrame\\ReadyCheck-Ready"
local USER_ICON = "Interface\\Icons\\INV_Misc_Note_01"
local DEV_ICON = 132115
local CLOSE_TEX = "Interface\\AddOns\\" .. tostring(AddonName or "D4Lib") .. "\\libs\\D4Lib\\media\\close"

local PAL = {
    bg = { 0.07, 0.08, 0.11, 1.0 },
    header = { 0.10, 0.11, 0.15, 1.0 },
    footer = { 0.09, 0.10, 0.14, 1.0 },
    inset = { 0.05, 0.06, 0.08, 1.0 },
    border = { 0.22, 0.25, 0.31, 0.95 },
    divider = { 0.18, 0.21, 0.27, 0.9 },
    rowOdd = { 0.08, 0.09, 0.12, 0.85 },
    rowEven = { 0.06, 0.07, 0.10, 0.85 },
    rowHover = { 0.13, 0.16, 0.22, 0.96 },
    btnBg = { 0.14, 0.16, 0.22, 0.96 },
    btnHover = { 0.20, 0.24, 0.32, 1.0 },
    btnBorder = { 0.28, 0.32, 0.40, 0.95 },
    primaryBg = { 0.10, 0.36, 0.66, 0.98 },
    primaryHover = { 0.14, 0.45, 0.80, 1.0 },
    primaryBorder = { 0.28, 0.62, 0.96, 0.95 },
    dangerBg = { 0.34, 0.12, 0.14, 0.95 },
    dangerHover = { 0.50, 0.16, 0.18, 1.0 },
    dangerBorder = { 0.68, 0.24, 0.26, 0.95 },
    tabBg = { 0.11, 0.13, 0.17, 0.92 },
    tabHover = { 0.16, 0.19, 0.25, 1.0 },
    tabActive = { 0.17, 0.20, 0.27, 1.0 },
    accentUser = { 0.90, 0.26, 0.28, 1.0 },
    accentDev = { 0.22, 0.68, 0.98, 1.0 },
    accentWarn = { 0.95, 0.65, 0.20, 1.0 },
    accentArchive = { 0.56, 0.50, 0.88, 1.0 },
    accentOld = { 0.42, 0.47, 0.56, 1.0 },
}

local ui = {
    userBtn = nil,
    devBtn = nil,
    userWin = nil,
    devWin = nil,
    pwWin = nil,
    copyWin = nil,
    userTab = nil,
    devTab = nil,
    lastUserMM = nil,
    lastUserComp = nil,
    lastUserCount = nil,
    lastUserHasSession = nil,
    lastDevMM = nil,
    lastDevComp = nil,
    lastDevBadge = nil,
}

local function T(key, ...)
    local d4 = reg.d4 or D4
    if d4 and d4.Trans then return d4:Trans(key, nil, ...) end

    return key
end

local function SetColor(tex, c)
    if tex == nil or c == nil then return end
    if tex.SetColorTexture then
        tex:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
    else
        tex:SetTexture(c[1], c[2], c[3], c[4] or 1)
    end
end

local function SetRGBA(tex, r, g, b, a)
    if tex == nil then return end
    if tex.SetColorTexture then
        tex:SetColorTexture(r, g, b, a or 1)
    else
        tex:SetTexture(r, g, b, a or 1)
    end
end

local function AddBorder(frame, color, thickness)
    local t = thickness or 1
    local c = color or PAL.border
    local edges = {}
    edges.top = frame:CreateTexture(nil, "BORDER")
    edges.top:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    edges.top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    edges.top:SetHeight(t)

    edges.bottom = frame:CreateTexture(nil, "BORDER")
    edges.bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    edges.bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    edges.bottom:SetHeight(t)

    edges.left = frame:CreateTexture(nil, "BORDER")
    edges.left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -t)
    edges.left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, t)
    edges.left:SetWidth(t)

    edges.right = frame:CreateTexture(nil, "BORDER")
    edges.right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -t)
    edges.right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, t)
    edges.right:SetWidth(t)

    function edges:SetBorderColor(col)
        SetColor(self.top, col)
        SetColor(self.bottom, col)
        SetColor(self.left, col)
        SetColor(self.right, col)
    end

    edges:SetBorderColor(c)
    frame.d4Border = edges
    return edges
end

local function ResolveButtonPalette(style)
    if style == "primary" then return PAL.primaryBg, PAL.primaryHover, PAL.primaryBorder end
    if style == "danger" then return PAL.dangerBg, PAL.dangerHover, PAL.dangerBorder end

    return PAL.btnBg, PAL.btnHover, PAL.btnBorder
end

local function CreateFlatButton(parent, width, height, text, onClick, style)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(width, height)
    btn.minWidth = width

    local bgCol, hoverCol, borderCol = ResolveButtonPalette(style)

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(btn)
    SetColor(bg, bgCol)
    btn.bg = bg

    local border = AddBorder(btn, borderCol, 1)
    btn.border = border

    function btn:SetStyle(newStyle)
        bgCol, hoverCol, borderCol = ResolveButtonPalette(newStyle)
        SetColor(bg, bgCol)
        border:SetBorderColor(borderCol)
    end

    local label = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("CENTER", btn, "CENTER", 0, 0)
    label:SetText(text or "")
    label:SetTextColor(0.95, 0.96, 0.98)
    btn.label = label

    local function UpdateWidth()
        local tw = label:GetStringWidth() or 0
        btn:SetWidth(math.max(btn.minWidth or 40, math.ceil(tw + 20)))
    end

    UpdateWidth()

    function btn:SetText(val)
        self.label:SetText(val or "")
        UpdateWidth()
    end

    btn:SetScript("OnEnter", function() SetColor(bg, hoverCol) end)
    btn:SetScript("OnLeave", function() SetColor(bg, bgCol) end)
    btn:SetScript("OnMouseDown", function() label:SetPoint("CENTER", btn, "CENTER", 0, -1) end)
    btn:SetScript("OnMouseUp", function() label:SetPoint("CENTER", btn, "CENTER", 0, 0) end)
    if onClick then btn:SetScript("OnClick", onClick) end

    return btn
end

local function CreateCloseButton(parent, onClick)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(24, 24)

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(btn)
    SetRGBA(bg, 0, 0, 0, 0)

    local icon = btn:CreateTexture(nil, "OVERLAY")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", btn, "CENTER", 0, 0)
    icon:SetTexture(CLOSE_TEX)
    icon:SetVertexColor(0.62, 0.66, 0.72, 1)

    btn:SetScript("OnEnter", function()
        SetRGBA(bg, 0.17, 0.18, 0.21, 0.9)
        icon:SetVertexColor(1, 0.4, 0.4, 1)
    end)
    btn:SetScript("OnLeave", function()
        SetRGBA(bg, 0, 0, 0, 0)
        icon:SetVertexColor(0.62, 0.66, 0.72, 1)
    end)
    btn:SetScript("OnClick", onClick)

    return btn
end

local function CreateModernToggle(parent, label, accent, onClick)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetHeight(22)
    btn.checked = true
    btn.accent = accent or PAL.accentDev

    local box = CreateFrame("Frame", nil, btn)
    box:SetSize(16, 16)
    box:SetPoint("LEFT", btn, "LEFT", 0, 0)
    local boxBg = box:CreateTexture(nil, "BACKGROUND")
    boxBg:SetAllPoints(box)
    SetColor(boxBg, PAL.inset)
    local boxBorder = AddBorder(box, PAL.btnBorder, 1)

    local check = box:CreateTexture(nil, "OVERLAY")
    check:SetSize(12, 12)
    check:SetPoint("CENTER", box, "CENTER", 0, 0)
    check:SetTexture(CHECK_TEX)
    box.check = check

    local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("LEFT", box, "RIGHT", 7, 0)
    fs:SetText(label or "")
    fs:SetTextColor(0.84, 0.87, 0.92)
    btn.label = fs

    local function UpdateVisual()
        if btn.checked then
            SetRGBA(boxBg, btn.accent[1] * 0.35, btn.accent[2] * 0.35, btn.accent[3] * 0.35, 0.95)
            boxBorder:SetBorderColor(btn.accent)
            check:Show()
        else
            SetColor(boxBg, PAL.inset)
            boxBorder:SetBorderColor(PAL.btnBorder)
            check:Hide()
        end
    end

    function btn:SetChecked(val)
        self.checked = val == true
        UpdateVisual()
    end

    function btn:GetChecked()
        return self.checked == true
    end

    btn:SetWidth(math.max(90, (fs:GetStringWidth() or 80) + 28))
    btn:SetScript("OnEnter", function() fs:SetTextColor(1, 1, 1) end)
    btn:SetScript("OnLeave", function() fs:SetTextColor(0.84, 0.87, 0.92) end)
    btn:SetScript("OnClick", function()
        btn.checked = not btn.checked
        UpdateVisual()
        if onClick then onClick(btn.checked) end
    end)

    UpdateVisual()
    return btn
end

local function CreateBadgeCircle(parent, size, r, g, b)
    local badge = CreateFrame("Frame", nil, parent)
    badge:SetSize(size, size)
    badge:SetFrameLevel((parent:GetFrameLevel() or 1) + 6)

    local ring = badge:CreateTexture(nil, "ARTWORK", nil, 1)
    ring:SetPoint("CENTER", badge, "CENTER", 0, 0)
    ring:SetSize(size + 2, size + 2)
    ring:SetTexture(CIRCLE_MASK)
    ring:SetVertexColor(0.05, 0.06, 0.08, 0.95)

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

    function badge:SetColor(col)
        if col then self.fill:SetVertexColor(col[1], col[2], col[3], col[4] or 1) end
    end

    badge:Hide()
    return badge
end

local function SaveWindowLayout(frame, layoutKey)
    if frame == nil or type(layoutKey) ~= "string" or not reg.SetWindowLayout then return end
    local point, _, relPoint, x, y = frame:GetPoint(1)
    local w, h = frame:GetWidth(), frame:GetHeight()
    if type(point) ~= "string" or type(x) ~= "number" or type(y) ~= "number" or type(w) ~= "number" or type(h) ~= "number" then return end
    reg.SetWindowLayout(layoutKey, {
        point = point,
        relPoint = type(relPoint) == "string" and relPoint or point,
        x = x,
        y = y,
        width = w,
        height = h,
    })
end

local function ApplyWindowLayout(frame, layoutKey, minW, minH)
    if frame == nil or type(layoutKey) ~= "string" or not reg.GetWindowLayout then return false end
    local saved = reg.GetWindowLayout(layoutKey)
    if type(saved) ~= "table" then return false end
    local w = math.max(minW or 580, math.min(1200, tonumber(saved.width) or 0))
    local h = math.max(minH or 340, math.min(820, tonumber(saved.height) or 0))
    frame:SetSize(w, h)
    frame:ClearAllPoints()
    frame:SetPoint(saved.point or "CENTER", UIParent, saved.relPoint or saved.point or "CENTER", tonumber(saved.x) or 0, tonumber(saved.y) or 0)
    frame.layoutApplied = true
    return true
end

local function CreateModernWindow(width, height, strata, iconTex, titleText, accent, resizable, minW, minH, layoutKey)
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetSize(width, height)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 30)
    frame:SetFrameStrata(strata or "HIGH")
    if frame.SetToplevel then frame:SetToplevel(true) end
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame.layoutKey = layoutKey
    frame.minLayoutW = minW or 580
    frame.minLayoutH = minH or 340
    frame:SetScript("OnDragStart", function(sel)
        sel:Raise()
        sel:StartMoving()
    end)
    frame:SetScript("OnDragStop", function(sel)
        sel:StopMovingOrSizing()
        if layoutKey then SaveWindowLayout(sel, layoutKey) end
    end)
    frame:SetScript("OnShow", function(sel)
        if layoutKey and not sel.layoutApplied then
            ApplyWindowLayout(sel, layoutKey, sel.minLayoutW, sel.minLayoutH)
        end

        sel:Raise()
    end)

    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(frame)
    SetColor(bg, PAL.bg)
    AddBorder(frame, PAL.border, 1)

    local topGlow = frame:CreateTexture(nil, "OVERLAY")
    topGlow:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    topGlow:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
    topGlow:SetHeight(2)
    SetColor(topGlow, accent or PAL.accentDev)

    local header = CreateFrame("Frame", nil, frame)
    header:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -3)
    header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -3)
    header:SetHeight(38)
    local headerBg = header:CreateTexture(nil, "BACKGROUND")
    headerBg:SetAllPoints(header)
    SetColor(headerBg, PAL.header)
    local headerLine = header:CreateTexture(nil, "BORDER")
    headerLine:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    headerLine:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    headerLine:SetHeight(1)
    SetColor(headerLine, PAL.divider)
    frame.header = header

    if iconTex then
        local icon = header:CreateTexture(nil, "ARTWORK")
        icon:SetSize(20, 20)
        icon:SetPoint("LEFT", header, "LEFT", 12, 0)
        icon:SetTexture(iconTex)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        frame.icon = icon
    end

    local title = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    if frame.icon then
        title:SetPoint("LEFT", frame.icon, "RIGHT", 9, 0)
    else
        title:SetPoint("LEFT", header, "LEFT", 14, 0)
    end

    title:SetText(titleText or "")
    title:SetTextColor(0.95, 0.96, 0.98)
    frame.title = title

    local closeBtn = CreateCloseButton(header, function() frame:Hide() end)
    closeBtn:SetPoint("RIGHT", header, "RIGHT", -8, 0)
    frame.closeBtn = closeBtn

    if resizable then
        frame:SetResizable(true)
        if frame.SetResizeBounds then
            frame:SetResizeBounds(minW or 580, minH or 340, 1200, 820)
        elseif frame.SetMinResize then
            frame:SetMinResize(minW or 580, minH or 340)
        end

        local grip = CreateFrame("Button", nil, frame)
        grip:SetSize(14, 14)
        grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
        grip:SetFrameLevel((frame:GetFrameLevel() or 1) + 10)
        local g1 = grip:CreateTexture(nil, "OVERLAY")
        g1:SetSize(10, 1)
        g1:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -2, 2)
        SetRGBA(g1, 0.45, 0.50, 0.60, 0.7)
        local g2 = grip:CreateTexture(nil, "OVERLAY")
        g2:SetSize(1, 10)
        g2:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -2, 2)
        SetRGBA(g2, 0.45, 0.50, 0.60, 0.7)
        grip:SetScript("OnMouseDown", function() frame:StartSizing("BOTTOMRIGHT") end)
        grip:SetScript("OnMouseUp", function()
            frame:StopMovingOrSizing()
            if layoutKey then SaveWindowLayout(frame, layoutKey) end
        end)
        frame.resizeGrip = grip
    end

    if layoutKey then ApplyWindowLayout(frame, layoutKey, minW, minH) end
    frame:Hide()
    return frame
end

local function HasModernScrollBar()
    local d4 = reg.d4 or D4
    return ScrollBarMixin ~= nil and d4 ~= nil and d4.CheckTemplates ~= nil and d4:CheckTemplates("MinimalScrollBar")
end

local function CreateModernScrollArea(parent)
    local box = CreateFrame("Frame", nil, parent)
    local bg = box:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(box)
    SetColor(bg, PAL.inset)
    AddBorder(box, PAL.divider, 1)

    local scroll = CreateFrame("ScrollFrame", nil, box)
    scroll:SetPoint("TOPLEFT", box, "TOPLEFT", 4, -4)
    scroll:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -16, 4)
    scroll:EnableMouseWheel(true)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(560, 100)
    scroll:SetScrollChild(content)

    local bar = nil
    local syncing = false
    if HasModernScrollBar() then
        bar = CreateFrame("EventFrame", nil, box, "MinimalScrollBar")
        bar:SetPoint("TOPRIGHT", box, "TOPRIGHT", -3, -6)
        bar:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -3, 6)
        bar:RegisterCallback(ScrollBarMixin.Event.OnScroll, function(_, pct)
            if syncing then return end
            local range = math.max(0, (content:GetHeight() or 0) - (scroll:GetHeight() or 0))
            scroll:SetVerticalScroll(pct * range)
        end)
    end

    local function UpdateScrollBar()
        local viewH = scroll:GetHeight() or 1
        local totalH = content:GetHeight() or 1
        local range = math.max(0, totalH - viewH)
        local cur = math.max(0, math.min(range, scroll:GetVerticalScroll() or 0))
        scroll:SetVerticalScroll(cur)
        if bar then
            if range <= 1 then
                bar:Hide()
                scroll:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -4, 4)
            else
                scroll:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -16, 4)
                bar:Show()
                syncing = true
                if bar.SetVisibleExtentPercentage then bar:SetVisibleExtentPercentage(math.max(0.08, math.min(1, viewH / totalH))) end
                if bar.SetScrollPercentage then bar:SetScrollPercentage(cur / range) end
                syncing = false
            end
        end
    end

    scroll:SetScript("OnMouseWheel", function(_, delta)
        local viewH = scroll:GetHeight() or 1
        local totalH = content:GetHeight() or 1
        local range = math.max(0, totalH - viewH)
        if range <= 0 then return end
        local cur = scroll:GetVerticalScroll() or 0
        local nextVal = math.max(0, math.min(range, cur - delta * 40))
        scroll:SetVerticalScroll(nextVal)
        UpdateScrollBar()
    end)

    box.scroll = scroll
    box.content = content
    box.UpdateScrollBar = UpdateScrollBar
    return box
end

local function CreateCopyUrlBox(parent, width, height)
    local wrap = CreateFrame("Frame", nil, parent)
    wrap:SetSize(width or 240, height or 22)
    local bg = wrap:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(wrap)
    SetColor(bg, PAL.inset)
    local border = AddBorder(wrap, PAL.btnBorder, 1)

    local eb = CreateFrame("EditBox", nil, wrap)
    eb:SetPoint("LEFT", wrap, "LEFT", 7, 0)
    eb:SetPoint("RIGHT", wrap, "RIGHT", -7, 0)
    eb:SetHeight(height or 22)
    eb:SetFontObject("GameFontHighlightSmall")
    eb:SetTextColor(0.56, 0.72, 1.0)
    eb:SetAutoFocus(false)
    eb.urlValue = ""
    eb:SetScript("OnEscapePressed", function(sel) sel:ClearFocus() end)
    eb:SetScript("OnEnterPressed", function(sel) sel:ClearFocus() end)
    eb:SetScript("OnEditFocusGained", function(sel)
        border:SetBorderColor(PAL.accentDev)
        sel:HighlightText()
    end)
    eb:SetScript("OnEditFocusLost", function(sel)
        border:SetBorderColor(PAL.btnBorder)
        sel:HighlightText(0, 0)
    end)
    eb:SetScript("OnMouseUp", function(sel)
        sel:SetFocus()
        sel:HighlightText()
    end)
    eb:SetScript("OnTextChanged", function(sel, userInput)
        if userInput and sel:GetText() ~= sel.urlValue then
            sel:SetText(sel.urlValue)
            sel:HighlightText()
        end
    end)

    function wrap:SetUrl(url)
        eb.urlValue = tostring(url or "")
        eb:SetText(eb.urlValue)
    end

    wrap.editBox = eb
    return wrap
end

local function EnsureCopyPopup()
    if ui.copyWin ~= nil then return ui.copyWin end
    local frame = CreateModernWindow(600, 390, "FULLSCREEN_DIALOG", USER_ICON, T("LID_D4ERR_COPYTITLE"), PAL.accentDev, true, 460, 280)

    local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", frame.header, "BOTTOMLEFT", 14, -10)
    hint:SetPoint("TOPRIGHT", frame.header, "BOTTOMRIGHT", -14, -10)
    hint:SetJustifyH("LEFT")
    hint:SetText(T("LID_D4ERR_COPYHINT"))
    hint:SetTextColor(0.62, 0.78, 0.96)
    frame.hint = hint

    local area = CreateModernScrollArea(frame)
    area:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -8)
    area:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -14, 52)
    frame.area = area

    local editBox = CreateFrame("EditBox", nil, area.scroll)
    editBox:SetMultiLine(true)
    editBox:SetFontObject("ChatFontNormal")
    editBox:SetWidth(544)
    editBox:SetAutoFocus(false)
    editBox:SetScript("OnEscapePressed", function() frame:Hide() end)
    editBox:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    editBox:SetScript("OnTextChanged", function(self, userInput)
        if userInput and frame.rawText and self:GetText() ~= frame.rawText then
            self:SetText(frame.rawText)
            self:HighlightText()
        end

        area.UpdateScrollBar()
    end)
    editBox:SetScript("OnKeyDown", function(_, key)
        if key == "C" and ((IsControlKeyDown and IsControlKeyDown()) or (IsMetaKeyDown and IsMetaKeyDown())) and C_Timer and C_Timer.After then
            C_Timer.After(0, function()
                if frame:IsShown() then frame:Hide() end
            end)
        end
    end)

    area.scroll:SetScrollChild(editBox)
    area.content = editBox
    frame.editBox = editBox

    local footer = CreateFrame("Frame", nil, frame)
    footer:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, 1)
    footer:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
    footer:SetHeight(42)
    local footerBg = footer:CreateTexture(nil, "BACKGROUND")
    footerBg:SetAllPoints(footer)
    SetColor(footerBg, PAL.footer)
    local footerLine = footer:CreateTexture(nil, "BORDER")
    footerLine:SetPoint("TOPLEFT", footer, "TOPLEFT", 0, 0)
    footerLine:SetPoint("TOPRIGHT", footer, "TOPRIGHT", 0, 0)
    footerLine:SetHeight(1)
    SetColor(footerLine, PAL.divider)

    local closeBtn = CreateFlatButton(footer, 104, 26, T("LID_D4ERR_CLOSE"), function() frame:Hide() end, "primary")
    closeBtn:SetPoint("RIGHT", footer, "RIGHT", -12, 0)

    local discordLabel = footer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    discordLabel:SetPoint("LEFT", footer, "LEFT", 14, 0)
    discordLabel:SetText(T("LID_D4ERR_DISCORD"))
    discordLabel:SetTextColor(0.56, 0.68, 0.96)
    frame.discordLabel = discordLabel

    local discordBox = CreateCopyUrlBox(footer, 230, 24)
    discordBox:SetPoint("LEFT", discordLabel, "RIGHT", 8, 0)
    discordBox:SetPoint("RIGHT", closeBtn, "LEFT", -12, 0)
    frame.discordBox = discordBox

    frame:SetScript("OnSizeChanged", function()
        if frame.editBox and area.scroll then
            frame.editBox:SetWidth(math.max(200, (area.scroll:GetWidth() or 544) - 8))
            area.UpdateScrollBar()
        end
    end)

    frame:SetScript("OnHide", function()
        if frame.editBox then frame.editBox:ClearFocus() end
        if frame.discordBox and frame.discordBox.editBox then frame.discordBox.editBox:ClearFocus() end
    end)

    ui.copyWin = frame
    return frame
end

local function ShowCopyPopup(text, discordUrl)
    local frame = EnsureCopyPopup()
    frame.rawText = tostring(text or "")
    frame.title:SetText(T("LID_D4ERR_COPYTITLE"))
    frame.hint:SetText(T("LID_D4ERR_COPYHINT"))
    frame.editBox:SetText(frame.rawText)
    if type(discordUrl) == "string" and discordUrl ~= "" then
        frame.discordLabel:SetText(T("LID_D4ERR_DISCORD"))
        frame.discordBox:SetUrl(discordUrl)
        frame.discordLabel:Show()
        frame.discordBox:Show()
    else
        frame.discordLabel:Hide()
        frame.discordBox:Hide()
    end

    frame:Show()
    frame:Raise()
    frame.area.UpdateScrollBar()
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
    if #s > 92 then return string.sub(s, 1, 89) .. "..." end

    return s
end

local function ShowEntryTooltip(owner, entry, isDev)
    if not GameTooltip then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:ClearLines()
    if entry.isOther then
        GameTooltip:AddLine(tostring(entry.source or T("LID_D4ERR_OTHER")), 1, 0.85, 0.3)
        GameTooltip:AddLine(
            string.format(
                "%s  |  %s  |  #%s  |  %dx",
                entry.thisSession == true and T("LID_D4ERR_SESSION_CUR") or T("LID_D4ERR_SESSION_OLD"),
                tostring(entry.flavor or "?"),
                tostring(entry.hash or "?"),
                entry.count or 1
            ),
            0.95,
            0.75,
            0.35
        )
    else
        GameTooltip:AddLine((entry.addon or "?") .. " v" .. (entry.version or "0.0.0"), 1, 0.85, 0.3)
        if isDev then
            GameTooltip:AddLine(
                string.format("%s  |  %s  |  #%s  |  %dx", T("LID_D4ERR_PLAYERS", entry.players or 1), tostring(entry.flavor or "?"), tostring(entry.hash or "?"), entry.totalCount or 1),
                0.55,
                0.82,
                1
            )
        else
            GameTooltip:AddLine(
                string.format("%s  |  #%s  |  %dx", tostring(entry.flavor or "?"), tostring(entry.hash or "?"), entry.count or 1),
                0.55,
                0.82,
                1
            )
        end
    end

    local timeStr = reg.FormatEntryTimeRange and reg.FormatEntryTimeRange(entry, true) or nil
    if timeStr then
        GameTooltip:AddLine(T("LID_D4ERR_TIME") .. ": " .. timeStr, 0.72, 0.78, 0.88)
    end

    if entry.archivedAt and reg.FormatTimestamp then
        local archStr = reg.FormatTimestamp(entry.archivedAt, true)
        if archStr then
            GameTooltip:AddLine(T("LID_D4ERR_ARCHIVE") .. ": " .. archStr, 0.76, 0.72, 0.98)
        end
    end

    GameTooltip:AddLine(tostring(entry.msg or ""), 1, 0.42, 0.42, true)
    if type(entry.stack) == "string" and entry.stack ~= "" then
        GameTooltip:AddLine(" ", 1, 1, 1)
        GameTooltip:AddLine(entry.stack, 0.82, 0.85, 0.90, true)
    end

    if type(entry.locals) == "string" and entry.locals ~= "" then
        GameTooltip:AddLine(" ", 1, 1, 1)
        GameTooltip:AddLine("Locals:", 0.95, 0.78, 0.35)
        GameTooltip:AddLine(entry.locals, 0.72, 0.80, 0.88, true)
    end

    GameTooltip:Show()
end

local function CreateTabButton(parent, accent)
    local tab = CreateFrame("Button", nil, parent)
    tab:SetHeight(28)

    local bg = tab:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(tab)
    SetColor(bg, PAL.tabBg)
    tab.bg = bg

    local border = AddBorder(tab, PAL.divider, 1)
    tab.border = border

    local activeBar = tab:CreateTexture(nil, "OVERLAY")
    activeBar:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 1, 1)
    activeBar:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -1, 1)
    activeBar:SetHeight(2)
    SetColor(activeBar, accent)
    activeBar:Hide()
    tab.activeBar = activeBar

    local label = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", tab, "LEFT", 10, 0)
    tab.label = label

    local badge = CreateBadgeCircle(tab, 18, accent[1], accent[2], accent[3])
    badge:SetPoint("RIGHT", tab, "RIGHT", -7, 0)
    tab.badge = badge

    tab:SetScript("OnEnter", function()
        if not tab.isSelected then SetColor(bg, PAL.tabHover) end
    end)
    tab:SetScript("OnLeave", function()
        if not tab.isSelected then SetColor(bg, PAL.tabBg) end
    end)

    return tab
end

local function LayoutTabs(win, groups, selectedAddon, accent, onSelect)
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
    local maxW = math.max(200, win.tabArea:GetWidth() or 640)
    for i = 1, #groups do
        local g = groups[i]
        local tab = win.tabButtons[i]
        if tab == nil then
            tab = CreateTabButton(win.tabArea, accent)
            win.tabButtons[i] = tab
        end

        local tabLabel = g.isArchive and T("LID_D4ERR_ARCHIVE") or (g.isOther and T("LID_D4ERR_OTHER") or g.addon)
        local tabAccent = g.isArchive and PAL.accentArchive or (g.isOther and PAL.accentWarn or accent)
        tab.label:SetText(tabLabel)
        local textW = tab.label:GetStringWidth() or (#tabLabel * 7)
        local tabW = math.max(96, math.floor(textW + 44))
        if x > 0 and x + tabW > maxW then
            x = 0
            y = y - 32
        end

        tab:ClearAllPoints()
        tab:SetPoint("TOPLEFT", win.tabArea, "TOPLEFT", x, y)
        tab:SetWidth(tabW)
        x = x + tabW + 6

        local isSelected = g.addon == active
        tab.isSelected = isSelected
        SetColor(tab.activeBar, tabAccent)
        if isSelected then
            SetColor(tab.bg, PAL.tabActive)
            tab.border:SetBorderColor(tabAccent)
            tab.activeBar:Show()
            tab.label:SetTextColor(1, 1, 1)
        else
            SetColor(tab.bg, PAL.tabBg)
            tab.border:SetBorderColor(PAL.divider)
            tab.activeBar:Hide()
            tab.label:SetTextColor(0.76, 0.80, 0.86)
        end

        tab.badge:SetCount(g.count)
        if g.sessionCount ~= nil then
            tab.badge:SetColor(g.sessionCount > 0 and tabAccent or PAL.accentOld)
        else
            tab.badge:SetColor(tabAccent)
        end
        tab:SetScript("OnClick", function() onSelect(g.addon) end)
        tab:Show()
    end

    for i = #groups + 1, #win.tabButtons do
        win.tabButtons[i]:Hide()
    end

    if #groups > 0 then
        win.tabArea:SetHeight(math.abs(y) + 32)
        win.tabArea:Show()
    else
        win.tabArea:SetHeight(1)
        win.tabArea:Hide()
    end

    return active
end

local function CreateRowFrame(parent, isDev)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(isDev and 46 or 42)
    row:EnableMouse(true)

    local bg = row:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(row)
    row.bg = bg

    local strip = row:CreateTexture(nil, "ARTWORK")
    strip:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -2)
    strip:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 2)
    strip:SetWidth(3)
    SetColor(strip, isDev and PAL.accentDev or PAL.accentUser)
    row.strip = strip

    local sep = row:CreateTexture(nil, "BORDER")
    sep:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
    sep:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
    sep:SetHeight(1)
    SetColor(sep, PAL.divider)

    local msgText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    msgText:SetJustifyH("LEFT")
    msgText:SetWordWrap(false)
    msgText:SetTextColor(0.95, 0.96, 0.98)
    row.msgText = msgText

    local metaText = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    metaText:SetJustifyH("LEFT")
    metaText:SetWordWrap(false)
    metaText:SetTextColor(0.58, 0.65, 0.75)
    row.metaText = metaText

    local copyBtn = CreateFlatButton(row, 70, 24, T("LID_D4ERR_COPY"), nil, "normal")
    row.copyBtn = copyBtn

    if isDev then
        local ignBtn = CreateFlatButton(row, 70, 24, T("LID_D4ERR_IGNORE"), nil, "normal")
        ignBtn:SetPoint("RIGHT", row, "RIGHT", -8, 0)
        local restoreBtn = CreateFlatButton(row, 84, 24, T("LID_D4ERR_RESTORE"), nil, "primary")
        restoreBtn:SetPoint("RIGHT", ignBtn, "LEFT", -6, 0)
        restoreBtn:Hide()
        copyBtn:SetPoint("RIGHT", ignBtn, "LEFT", -6, 0)
        msgText:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -7)
        msgText:SetPoint("RIGHT", copyBtn, "LEFT", -10, 0)
        metaText:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 12, 7)
        metaText:SetPoint("RIGHT", copyBtn, "LEFT", -10, 0)
        row.ignBtn = ignBtn
        row.restoreBtn = restoreBtn
    else
        copyBtn:SetPoint("RIGHT", row, "RIGHT", -8, 0)
        msgText:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -6)
        msgText:SetPoint("RIGHT", copyBtn, "LEFT", -10, 0)
        metaText:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 12, 6)
        metaText:SetPoint("RIGHT", copyBtn, "LEFT", -10, 0)
    end

    return row
end

local RefreshUserWindow
local RefreshDevWindow
local RefreshButtons

local function BuildListWindowBase(width, height, iconTex, titleKey, accent, layoutKey)
    local win = CreateModernWindow(width, height, "HIGH", iconTex, T(titleKey), accent, true, 580, 340, layoutKey)

    local tabArea = CreateFrame("Frame", nil, win)
    tabArea:SetPoint("TOPLEFT", win.header, "BOTTOMLEFT", 12, -10)
    tabArea:SetPoint("TOPRIGHT", win.header, "BOTTOMRIGHT", -12, -10)
    tabArea:SetHeight(1)
    win.tabArea = tabArea

    local tabBar = CreateFrame("Frame", nil, win)
    tabBar:SetPoint("TOPLEFT", tabArea, "BOTTOMLEFT", 0, -4)
    tabBar:SetPoint("TOPRIGHT", tabArea, "BOTTOMRIGHT", 0, -4)
    tabBar:SetHeight(32)
    local tbBg = tabBar:CreateTexture(nil, "BACKGROUND")
    tbBg:SetAllPoints(tabBar)
    SetColor(tbBg, PAL.header)
    AddBorder(tabBar, PAL.divider, 1)

    local tabBarTitle = tabBar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    tabBarTitle:SetPoint("LEFT", tabBar, "LEFT", 10, 0)
    tabBarTitle:SetJustifyH("LEFT")
    tabBarTitle:SetWordWrap(false)
    win.tabBarTitle = tabBarTitle

    local clearTabBtn = CreateFlatButton(tabBar, 96, 22, T("LID_D4ERR_CLEARTAB"), nil, "danger")
    clearTabBtn:SetPoint("RIGHT", tabBar, "RIGHT", -8, 0)
    win.clearTabBtn = clearTabBtn

    local copyTabBtn = CreateFlatButton(tabBar, 96, 22, T("LID_D4ERR_COPYTAB"), nil, "primary")
    copyTabBtn:SetPoint("RIGHT", clearTabBtn, "LEFT", -6, 0)
    win.copyTabBtn = copyTabBtn

    tabBarTitle:SetPoint("RIGHT", copyTabBtn, "LEFT", -10, 0)
    tabBar:Hide()
    win.tabBar = tabBar

    local footer = CreateFrame("Frame", nil, win)
    footer:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 1, 1)
    footer:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -1, 1)
    footer:SetHeight(44)
    local footerBg = footer:CreateTexture(nil, "BACKGROUND")
    footerBg:SetAllPoints(footer)
    SetColor(footerBg, PAL.footer)
    local footerLine = footer:CreateTexture(nil, "BORDER")
    footerLine:SetPoint("TOPLEFT", footer, "TOPLEFT", 0, 0)
    footerLine:SetPoint("TOPRIGHT", footer, "TOPRIGHT", 0, 0)
    footerLine:SetHeight(1)
    SetColor(footerLine, PAL.divider)
    win.footer = footer

    local listArea = CreateModernScrollArea(win)
    listArea:SetPoint("TOPLEFT", tabBar, "BOTTOMLEFT", 0, -4)
    listArea:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT", -12, 10)
    win.listArea = listArea
    win.scroll = listArea.scroll
    win.content = listArea.content
    win.rows = {}

    local emptyCard = CreateFrame("Frame", nil, listArea)
    emptyCard:SetSize(280, 68)
    emptyCard:SetPoint("CENTER", listArea, "CENTER", 0, 0)
    local ecBg = emptyCard:CreateTexture(nil, "BACKGROUND")
    ecBg:SetAllPoints(emptyCard)
    SetColor(ecBg, PAL.header)
    AddBorder(emptyCard, PAL.divider, 1)

    local ecIcon = emptyCard:CreateTexture(nil, "ARTWORK")
    ecIcon:SetSize(20, 20)
    ecIcon:SetPoint("TOP", emptyCard, "TOP", 0, -12)
    ecIcon:SetTexture(CHECK_TEX)

    local emptyText = emptyCard:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    emptyText:SetPoint("TOP", ecIcon, "BOTTOM", 0, -6)
    emptyText:SetText(T("LID_D4ERR_EMPTY"))
    emptyText:SetTextColor(0.65, 0.70, 0.78)
    win.emptyCard = emptyCard
    win.emptyText = emptyText

    return win
end

local function EnsureUserWindow()
    if ui.userWin ~= nil then return ui.userWin end
    local win = BuildListWindowBase(700, 450, USER_ICON, "LID_D4ERR_TITLE", PAL.accentUser, "user")

    local mmCb = CreateModernToggle(win.footer, T("LID_D4ERR_MMBTN"), PAL.accentUser, function(on)
        reg.SetSetting("D4ERRORS_MMBTN", on)
    end)
    mmCb:SetPoint("LEFT", win.footer, "LEFT", 14, 0)
    win.mmCb = mmCb

    local compCb = CreateModernToggle(win.footer, T("LID_D4ERR_COMP"), PAL.accentUser, function(on)
        reg.SetSetting("D4ERRORS_COMP", on)
    end)
    compCb:SetPoint("LEFT", mmCb, "RIGHT", 16, 0)
    win.compCb = compCb

    local clearAllBtn = CreateFlatButton(win.footer, 94, 26, T("LID_D4ERR_CLEARALL"), function()
        reg.ClearLocalErrors(nil)
    end, "danger")
    clearAllBtn:SetPoint("RIGHT", win.footer, "RIGHT", -16, 0)
    win.clearAllBtn = clearAllBtn

    win.copyTabBtn:SetScript("OnClick", function()
        local bucket = ui.userTab and reg.byAddon[ui.userTab]
        if not bucket or #bucket == 0 then return end
        local parts = {}
        for i = 1, #bucket do
            tinsert(parts, reg.FormatErrorReport(bucket[i], false))
        end

        ShowCopyPopup(table.concat(parts, "\n\n---\n\n"), reg.GetAddonDiscord(ui.userTab))
    end)

    win.clearTabBtn:SetScript("OnClick", function()
        if ui.userTab then reg.ClearLocalErrors(ui.userTab) end
    end)

    local discordBar = CreateFrame("Frame", nil, win)
    discordBar:SetPoint("BOTTOMLEFT", win.footer, "TOPLEFT", 12, 6)
    discordBar:SetPoint("BOTTOMRIGHT", win.footer, "TOPRIGHT", -12, 6)
    discordBar:SetHeight(30)
    local dbBg = discordBar:CreateTexture(nil, "BACKGROUND")
    dbBg:SetAllPoints(discordBar)
    SetColor(dbBg, PAL.header)
    AddBorder(discordBar, PAL.divider, 1)

    local dbLabel = discordBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dbLabel:SetPoint("LEFT", discordBar, "LEFT", 10, 0)
    dbLabel:SetText(T("LID_D4ERR_DISCORD"))
    dbLabel:SetTextColor(0.56, 0.68, 0.96)
    discordBar.label = dbLabel

    local dbBox = CreateCopyUrlBox(discordBar, 260, 22)
    dbBox:SetPoint("LEFT", dbLabel, "RIGHT", 8, 0)
    dbBox:SetPoint("RIGHT", discordBar, "RIGHT", -8, 0)
    discordBar.box = dbBox
    discordBar:Hide()
    win.discordBar = discordBar

    win:SetScript("OnSizeChanged", function() RefreshUserWindow() end)

    ui.userWin = win
    return win
end

RefreshUserWindow = function()
    local win = ui.userWin
    if win == nil or not win:IsShown() then return end
    win.mmCb:SetChecked(reg.GetSetting("D4ERRORS_MMBTN"))
    win.compCb:SetChecked(reg.GetSetting("D4ERRORS_COMP"))
    local groups, total = reg.GetLocalAddonCounts()
    ui.userTab = LayoutTabs(win, groups, ui.userTab, PAL.accentUser, function(addonName)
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
        win.tabBar:Hide()
        if win.discordBar then
            win.discordBar:Hide()
            win.listArea:ClearAllPoints()
            win.listArea:SetPoint("TOPLEFT", win.tabArea, "BOTTOMLEFT", 0, -6)
            win.listArea:SetPoint("BOTTOMRIGHT", win.footer, "TOPRIGHT", -12, 10)
        end

        win.emptyCard:Show()
        for i = 1, #win.rows do
            win.rows[i]:Hide()
        end

        win.content:SetHeight(1)
        win.listArea.UpdateScrollBar()
        return
    end

    win.tabBarTitle:SetText(tostring(ui.userTab or ""))
    win.tabBarTitle:SetTextColor(1, 1, 1)
    win.clearTabBtn:SetText(T("LID_D4ERR_CLEARTAB"))
    win.copyTabBtn:SetText(T("LID_D4ERR_COPYTAB"))
    win.tabBar:Show()

    local discordUrl = reg.GetAddonDiscord and reg.GetAddonDiscord(ui.userTab) or nil
    if win.discordBar then
        win.listArea:ClearAllPoints()
        win.listArea:SetPoint("TOPLEFT", win.tabBar, "BOTTOMLEFT", 0, -4)
        if type(discordUrl) == "string" and discordUrl ~= "" then
            win.discordBar.label:SetText(T("LID_D4ERR_DISCORD"))
            win.discordBar.box:SetUrl(discordUrl)
            win.discordBar:Show()
            win.listArea:SetPoint("BOTTOMRIGHT", win.discordBar, "TOPRIGHT", 0, 6)
        else
            win.discordBar:Hide()
            win.listArea:SetPoint("BOTTOMRIGHT", win.footer, "TOPRIGHT", -12, 10)
        end
    end

    win.emptyCard:Hide()
    local rowW = math.max(500, win.scroll:GetWidth() or 620)
    win.content:SetWidth(rowW)
    for i = 1, #entries do
        local entry = entries[i]
        local row = win.rows[i]
        if row == nil then
            row = CreateRowFrame(win.content, false)
            win.rows[i] = row
        end

        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", win.content, "TOPLEFT", 0, -((i - 1) * 44))
        row:SetWidth(rowW)
        local baseCol = (i % 2 == 1) and PAL.rowOdd or PAL.rowEven
        local isCur = entry.thisSession == true
        SetColor(row.bg, baseCol)
        if isCur then
            SetColor(row.strip, entry.kind == "LUA" and PAL.accentUser or PAL.accentWarn)
            row.msgText:SetTextColor(0.95, 0.96, 0.98)
        else
            SetColor(row.strip, PAL.accentOld)
            row.msgText:SetTextColor(0.66, 0.70, 0.78)
        end

        row.msgText:SetText(FormatShortLine(entry.msg))
        local sessionTag = isCur and ("|cfff87171" .. T("LID_D4ERR_SESSION_CUR") .. "|r") or ("|cff94a3b8" .. T("LID_D4ERR_SESSION_OLD") .. "|r")
        local rowTime = reg.FormatEntryTimeRange and reg.FormatEntryTimeRange(entry, false) or nil
        local timeTag = rowTime and ("  |cff475569/|r  |cffcbd5e1" .. rowTime .. "|r") or ""
        local sentTag = entry.sent and ("  |cff475569/|r  |cff4ade80" .. T("LID_D4ERR_SENT") .. "|r") or ""
        row.metaText:SetText(string.format("%s%s  |cff475569/|r  v%s  |cff475569/|r  %dx  |cff475569/|r  #%s%s", sessionTag, timeTag, tostring(entry.version or "0.0.0"), entry.count or 1, tostring(entry.hash or "?"), sentTag))
        row.copyBtn:SetScript("OnClick", function()
            ShowCopyPopup(reg.FormatErrorReport(entry, false), reg.GetAddonDiscord(entry.addon))
        end)
        row:SetScript("OnEnter", function(self)
            SetColor(self.bg, PAL.rowHover)
            ShowEntryTooltip(self, entry, false)
        end)
        row:SetScript("OnLeave", function(self)
            SetColor(self.bg, baseCol)
            if GameTooltip then GameTooltip:Hide() end
        end)
        row:Show()
    end

    for i = #entries + 1, #win.rows do
        win.rows[i]:Hide()
    end

    win.content:SetHeight(math.max(1, #entries * 44))
    win.listArea.UpdateScrollBar()
end

local function EnsurePasswordWindow()
    if ui.pwWin ~= nil then return ui.pwWin end
    local frame = CreateModernWindow(380, 174, "DIALOG", DEV_ICON, T("LID_D4ERR_DEVTITLE"), PAL.accentDev, false)

    local prompt = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    prompt:SetPoint("TOPLEFT", frame.header, "BOTTOMLEFT", 16, -14)
    prompt:SetText(T("LID_D4ERR_PWENTER"))
    prompt:SetTextColor(0.82, 0.86, 0.92)

    local inputWrap = CreateFrame("Frame", nil, frame)
    inputWrap:SetPoint("TOPLEFT", prompt, "BOTTOMLEFT", 0, -8)
    inputWrap:SetPoint("RIGHT", frame, "RIGHT", -16, 0)
    inputWrap:SetHeight(28)
    local iwBg = inputWrap:CreateTexture(nil, "BACKGROUND")
    iwBg:SetAllPoints(inputWrap)
    SetColor(iwBg, PAL.inset)
    AddBorder(inputWrap, PAL.btnBorder, 1)

    local editBox = CreateFrame("EditBox", nil, inputWrap)
    editBox:SetPoint("TOPLEFT", inputWrap, "TOPLEFT", 8, -2)
    editBox:SetPoint("BOTTOMRIGHT", inputWrap, "BOTTOMRIGHT", -8, 2)
    editBox:SetFontObject("ChatFontNormal")
    editBox:SetAutoFocus(false)
    if editBox.SetPassword then editBox:SetPassword(true) end
    frame.editBox = editBox

    local errLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontRedSmall")
    errLabel:SetPoint("TOPLEFT", inputWrap, "BOTTOMLEFT", 2, -6)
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

    local closeBtn = CreateFlatButton(frame, 96, 26, T("LID_D4ERR_CLOSE"), function() frame:Hide() end, "normal")
    closeBtn:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -16, 14)

    local unlockBtn = CreateFlatButton(frame, 108, 26, T("LID_D4ERR_PWUNLOCK"), Submit, "primary")
    unlockBtn:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)

    ui.pwWin = frame
    return frame
end

local function EnsureDevWindow()
    if ui.devWin ~= nil then return ui.devWin end
    local win = BuildListWindowBase(760, 480, DEV_ICON, "LID_D4ERR_DEVTITLE", PAL.accentDev, "dev")

    local pullBtn = CreateFlatButton(win.header, 110, 24, T("LID_D4ERR_PULL"), function()
        local ok, reason, extra = reg.PullErrors(true)
        if ok then
            win.statusText:SetText("|cff4ade80" .. T("LID_D4ERR_PULLSENT") .. "|r")
        elseif reason == "not_trusted" then
            win.statusText:SetText("|cfffbbf24" .. T("LID_D4ERR_DEVNOPULL") .. "|r")
        elseif reason == "cooldown" then
            win.statusText:SetText("|cfffbbf24" .. T("LID_D4ERR_PULLCOOLDOWN", extra or 0) .. "|r")
        else
            win.statusText:SetText("|cff60a5fa" .. T("LID_D4ERR_PULLSENT") .. "|r")
        end
    end, "primary")
    pullBtn:SetPoint("LEFT", win.title, "RIGHT", 14, 0)
    win.pullBtn = pullBtn

    local statusText = win.header:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusText:SetPoint("LEFT", pullBtn, "RIGHT", 10, 0)
    statusText:SetPoint("RIGHT", win.closeBtn, "LEFT", -10, 0)
    statusText:SetJustifyH("LEFT")
    statusText:SetWordWrap(false)
    statusText:SetText("")
    win.statusText = statusText

    local optBar = CreateFrame("Frame", nil, win)
    optBar:SetPoint("BOTTOMLEFT", win.footer, "TOPLEFT", 12, 6)
    optBar:SetPoint("BOTTOMRIGHT", win.footer, "TOPRIGHT", -12, 6)
    optBar:SetHeight(30)
    local obBg = optBar:CreateTexture(nil, "BACKGROUND")
    obBg:SetAllPoints(optBar)
    SetColor(obBg, PAL.header)
    AddBorder(optBar, PAL.divider, 1)
    win.optBar = optBar

    local latestCb = CreateModernToggle(optBar, T("LID_D4ERR_LATESTONLY"), PAL.accentDev, function(on)
        reg.SetSetting("D4ERRORS_DEV_LATEST_ONLY", on)
    end)
    latestCb:SetPoint("LEFT", optBar, "LEFT", 10, 0)
    win.latestCb = latestCb

    local suppressCb = CreateModernToggle(optBar, T("LID_D4ERR_SUPPRESSBLIZZ"), PAL.accentDev, function(on)
        reg.SetSetting("D4ERRORS_DEV_SUPPRESS_BLIZZ", on)
    end)
    suppressCb:SetPoint("LEFT", latestCb, "RIGHT", 18, 0)
    win.suppressCb = suppressCb

    win.listArea:ClearAllPoints()
    win.listArea:SetPoint("TOPLEFT", win.tabArea, "BOTTOMLEFT", 0, -6)
    win.listArea:SetPoint("BOTTOMRIGHT", optBar, "TOPRIGHT", 0, 6)

    local mmCb = CreateModernToggle(win.footer, T("LID_D4ERR_DEVMMBTN"), PAL.accentDev, function(on)
        reg.SetSetting("D4ERRORS_DEV_MMBTN", on)
    end)
    mmCb:SetPoint("LEFT", win.footer, "LEFT", 14, 0)
    win.mmCb = mmCb

    local compCb = CreateModernToggle(win.footer, T("LID_D4ERR_DEVCOMP"), PAL.accentDev, function(on)
        reg.SetSetting("D4ERRORS_DEV_COMP", on)
    end)
    compCb:SetPoint("LEFT", mmCb, "RIGHT", 14, 0)
    win.compCb = compCb

    local clearAllBtn = CreateFlatButton(win.footer, 94, 26, T("LID_D4ERR_CLEARALL"), function()
        reg.ClearDevInbox(nil)
    end, "danger")
    clearAllBtn:SetPoint("RIGHT", win.footer, "RIGHT", -16, 0)
    win.clearAllBtn = clearAllBtn

    local resetIgnBtn = CreateFlatButton(win.footer, 134, 26, T("LID_D4ERR_RESETIGN"), function()
        reg.ResetDevIgnored()
    end, "normal")
    resetIgnBtn:SetPoint("RIGHT", clearAllBtn, "LEFT", -8, 0)
    win.resetIgnBtn = resetIgnBtn

    win.copyTabBtn:SetScript("OnClick", function()
        if ui.devTab == reg.ARCHIVE_TAB_ID then
            local archiveList = reg.GetDevArchiveEntries and reg.GetDevArchiveEntries() or {}
            if #archiveList == 0 then return end
            local parts = {}
            for i = 1, #archiveList do
                tinsert(parts, reg.FormatErrorReport(archiveList[i], true))
            end

            ShowCopyPopup(table.concat(parts, "\n\n---\n\n"))
            return
        end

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

    win.clearTabBtn:SetScript("OnClick", function()
        if ui.devTab == nil then return end
        if ui.devTab == reg.ARCHIVE_TAB_ID then
            reg.ClearDevArchive(nil)
        else
            reg.ClearDevInbox(ui.devTab)
        end
    end)

    win:SetScript("OnSizeChanged", function() RefreshDevWindow() end)

    ui.devWin = win
    return win
end

RefreshDevWindow = function()
    local win = ui.devWin
    if win == nil or not win:IsShown() then return end
    win.mmCb:SetChecked(reg.GetSetting("D4ERRORS_DEV_MMBTN"))
    win.compCb:SetChecked(reg.GetSetting("D4ERRORS_DEV_COMP"))
    if win.latestCb then win.latestCb:SetChecked(reg.GetSetting("D4ERRORS_DEV_LATEST_ONLY")) end
    if win.suppressCb then win.suppressCb:SetChecked(reg.GetSetting("D4ERRORS_DEV_SUPPRESS_BLIZZ")) end
    local groups = reg.GetDevAddonCounts()
    local archiveEntries = reg.GetDevArchiveEntries and reg.GetDevArchiveEntries() or {}
    if #archiveEntries > 0 then
        tinsert(groups, {
            addon = reg.ARCHIVE_TAB_ID,
            isArchive = true,
            count = #archiveEntries,
            entries = archiveEntries,
        })
    end

    ui.devTab = LayoutTabs(win, groups, ui.devTab, PAL.accentDev, function(addonName)
        ui.devTab = addonName
        RefreshDevWindow()
    end)

    local entries = nil
    local activeGroup = nil
    for i = 1, #groups do
        if groups[i].addon == ui.devTab then
            activeGroup = groups[i]
            entries = groups[i].entries
            break
        end
    end

    local isArchiveTab = activeGroup ~= nil and activeGroup.isArchive == true
    if activeGroup ~= nil then
        local titleLabel = isArchiveTab and (T("LID_D4ERR_ARCHIVE") .. " (7d)") or (activeGroup.isOther and T("LID_D4ERR_OTHER") or tostring(activeGroup.addon or ""))
        win.tabBarTitle:SetText(titleLabel)
        if isArchiveTab then
            win.tabBarTitle:SetTextColor(0.76, 0.72, 0.98)
            win.clearTabBtn:SetText(T("LID_D4ERR_CLEARARCHIVE"))
        else
            win.tabBarTitle:SetTextColor(1, 1, 1)
            win.clearTabBtn:SetText(T("LID_D4ERR_CLEARTAB"))
        end

        win.copyTabBtn:SetText(T("LID_D4ERR_COPYTAB"))
        win.tabBar:Show()
        win.listArea:ClearAllPoints()
        win.listArea:SetPoint("TOPLEFT", win.tabBar, "BOTTOMLEFT", 0, -4)
        win.listArea:SetPoint("BOTTOMRIGHT", win.optBar, "TOPRIGHT", 0, 6)
    else
        win.tabBar:Hide()
        win.listArea:ClearAllPoints()
        win.listArea:SetPoint("TOPLEFT", win.tabArea, "BOTTOMLEFT", 0, -6)
        win.listArea:SetPoint("BOTTOMRIGHT", win.optBar, "TOPRIGHT", 0, 6)
    end

    if entries == nil or #entries == 0 then
        win.emptyText:SetText(isArchiveTab and T("LID_D4ERR_ARCHIVEEMPTY") or T("LID_D4ERR_EMPTY"))
        win.emptyCard:Show()
        for i = 1, #win.rows do
            win.rows[i]:Hide()
        end

        win.content:SetHeight(1)
        win.listArea.UpdateScrollBar()
        return
    end

    win.emptyCard:Hide()
    local rowW = math.max(540, win.scroll:GetWidth() or 680)
    win.content:SetWidth(rowW)
    for i = 1, #entries do
        local entry = entries[i]
        local row = win.rows[i]
        if row == nil then
            row = CreateRowFrame(win.content, true)
            win.rows[i] = row
        end

        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", win.content, "TOPLEFT", 0, -((i - 1) * 48))
        row:SetWidth(rowW)
        local baseCol = (i % 2 == 1) and PAL.rowOdd or PAL.rowEven
        SetColor(row.bg, baseCol)

        row.msgText:SetText(FormatShortLine(entry.msg))
        local rowTime = reg.FormatEntryTimeRange and reg.FormatEntryTimeRange(entry, false) or nil
        local timeTag = rowTime and ("  |cff475569/|r  |cffcbd5e1" .. rowTime .. "|r") or ""
        if isArchiveTab then
            SetColor(row.strip, PAL.accentArchive)
            row.msgText:SetTextColor(0.84, 0.86, 0.92)
            local origin = entry.isOther and tostring(entry.source or T("LID_D4ERR_OTHER")) or tostring(entry.addon or "?")
            local archTime = reg.FormatTimestamp and entry.archivedAt and reg.FormatTimestamp(entry.archivedAt, false) or nil
            local archTag = archTime and ("  |cff475569/|r  |cffc4b5fd" .. T("LID_D4ERR_ARCHIVE") .. ": " .. archTime .. "|r") or ""
            local countVal = entry.isOther and (entry.count or 1) or (entry.totalCount or 1)
            local verTag = (not entry.isOther) and ("  |cff475569/|r  v" .. tostring(entry.version or "0.0.0")) or ""
            row.metaText:SetText(string.format("|cffc4b5fd%s|r%s  |cff475569/|r  %dx%s  |cff475569/|r  #%s%s", origin, timeTag, countVal, verTag, tostring(entry.hash or "?"), archTag))
            row.restoreBtn:SetText(T("LID_D4ERR_RESTORE"))
            row.restoreBtn:Show()
            row.ignBtn:SetStyle("danger")
            row.ignBtn:SetText(T("LID_D4ERR_CLEAR"))
            row.copyBtn:ClearAllPoints()
            row.copyBtn:SetPoint("RIGHT", row.restoreBtn, "LEFT", -6, 0)
            row.restoreBtn:SetScript("OnClick", function()
                reg.RestoreArchivedDevError(entry.hash)
            end)
            row.ignBtn:SetScript("OnClick", function()
                reg.ClearDevArchive(entry.hash)
            end)
        elseif entry.isOther then
            row.restoreBtn:Hide()
            row.ignBtn:SetStyle("normal")
            row.ignBtn:SetText(T("LID_D4ERR_IGNORE"))
            row.copyBtn:ClearAllPoints()
            row.copyBtn:SetPoint("RIGHT", row.ignBtn, "LEFT", -6, 0)
            local isCur = entry.thisSession == true
            if isCur then
                SetColor(row.strip, PAL.accentWarn)
                row.msgText:SetTextColor(0.95, 0.96, 0.98)
            else
                SetColor(row.strip, PAL.accentOld)
                row.msgText:SetTextColor(0.66, 0.70, 0.78)
            end

            local sessionTag = isCur and ("|cfffbbf24" .. T("LID_D4ERR_SESSION_CUR") .. "|r") or ("|cff94a3b8" .. T("LID_D4ERR_SESSION_OLD") .. "|r")
            row.metaText:SetText(
                string.format(
                    "%s%s  |cff475569/|r  |cfffbbf24%s|r  |cff475569/|r  %dx  |cff475569/|r  %s  |cff475569/|r  #%s",
                    sessionTag,
                    timeTag,
                    tostring(entry.source or T("LID_D4ERR_OTHER")),
                    entry.count or 1,
                    tostring(entry.flavor or "?"),
                    tostring(entry.hash or "?")
                )
            )
            row.ignBtn:SetScript("OnClick", function()
                reg.IgnoreDevError(entry.hash)
            end)
        else
            row.restoreBtn:Hide()
            row.ignBtn:SetStyle("normal")
            row.ignBtn:SetText(T("LID_D4ERR_IGNORE"))
            row.copyBtn:ClearAllPoints()
            row.copyBtn:SetPoint("RIGHT", row.ignBtn, "LEFT", -6, 0)
            SetColor(row.strip, PAL.accentDev)
            row.msgText:SetTextColor(0.95, 0.96, 0.98)
            row.metaText:SetText(
                string.format(
                    "|cff60a5fa%s|r%s  |cff475569/|r  %dx  |cff475569/|r  v%s  |cff475569/|r  %s  |cff475569/|r  #%s",
                    T("LID_D4ERR_PLAYERS", entry.players or 1),
                    timeTag,
                    entry.totalCount or 1,
                    tostring(entry.version or "0.0.0"),
                    tostring(entry.flavor or "?"),
                    tostring(entry.hash or "?")
                )
            )
            row.ignBtn:SetScript("OnClick", function()
                reg.IgnoreDevError(entry.hash)
            end)
        end
        row.copyBtn:SetScript("OnClick", function()
            ShowCopyPopup(reg.FormatErrorReport(entry, true))
        end)
        row:SetScript("OnEnter", function(self)
            SetColor(self.bg, PAL.rowHover)
            ShowEntryTooltip(self, entry, true)
        end)
        row:SetScript("OnLeave", function(self)
            SetColor(self.bg, baseCol)
            if GameTooltip then GameTooltip:Hide() end
        end)
        row:Show()
    end

    for i = #entries + 1, #win.rows do
        win.rows[i]:Hide()
    end

    win.content:SetHeight(math.max(1, #entries * 48))
    win.listArea.UpdateScrollBar()
end

local function EnsureUserMinimapButton()
    if ui.userBtn ~= nil then return ui.userBtn end
    local d4 = reg.d4 or D4
    if not d4 or not d4.CreateMinimapButton then return nil end
    local btn = d4:CreateMinimapButton({
        name = "D4Bugs",
        label = "D4KiR Error Log",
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
        btn.d4ErrBadge = CreateBadgeCircle(btn, 16, PAL.accentUser[1], PAL.accentUser[2], PAL.accentUser[3])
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
        btn.d4ErrBadge = CreateBadgeCircle(btn, 16, PAL.accentDev[1], PAL.accentDev[2], PAL.accentDev[3])
        btn.d4ErrBadge:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 3, 3)
        ui.devBtn = btn
    end

    return btn
end

RefreshButtons = function()
    local d4 = reg.d4 or D4
    if not d4 then return end
    local totalLocal, sessionLocal
    if reg.GetLocalBadgeCounts then
        totalLocal, sessionLocal = reg.GetLocalBadgeCounts()
    else
        totalLocal, sessionLocal = select(2, reg.GetLocalAddonCounts())
    end
    local uBtn = EnsureUserMinimapButton()
    if uBtn then
        local showUserMM = totalLocal > 0 and reg.GetSetting("D4ERRORS_MMBTN")
        if ui.lastUserMM ~= showUserMM then
            ui.lastUserMM = showUserMM
            if showUserMM then
                if d4.ShowMMBtn then d4:ShowMMBtn("D4Bugs") end
            else
                if d4.HideMMBtn then d4:HideMMBtn("D4Bugs") end
            end
        end

        local hasSession = (sessionLocal or 0) > 0
        if ui.lastUserCount ~= totalLocal or ui.lastUserHasSession ~= hasSession then
            ui.lastUserCount = totalLocal
            ui.lastUserHasSession = hasSession
            if uBtn.d4ErrBadge then
                uBtn.d4ErrBadge:SetColor(hasSession and PAL.accentUser or PAL.accentOld)
                uBtn.d4ErrBadge:SetCount(totalLocal)
            end

            if uBtn.d4CompartmentEntry then
                uBtn.d4CompartmentEntry.text = totalLocal > 0 and ("D4KiR Error Log (" .. totalLocal .. ")") or "D4KiR Error Log"
            end
        end

        local userComp = reg.GetSetting("D4ERRORS_COMP")
        if ui.lastUserComp ~= userComp then
            ui.lastUserComp = userComp
            if d4.SetAddonCompartmentEnabled then d4:SetAddonCompartmentEnabled("D4Bugs", userComp) end
        end
    end

    if reg.IsDeveloperUnlocked() then
        local totalDev, unreadDev
        if reg.GetDevBadgeCounts then
            totalDev, unreadDev = reg.GetDevBadgeCounts()
        else
            totalDev, unreadDev = select(2, reg.GetDevAddonCounts())
        end
        local dBtn = EnsureDevMinimapButton()
        if dBtn then
            local showDevMM = reg.GetSetting("D4ERRORS_DEV_MMBTN")
            if ui.lastDevMM ~= showDevMM then
                ui.lastDevMM = showDevMM
                if showDevMM then
                    if d4.ShowMMBtn then d4:ShowMMBtn("D4BugsDev") end
                else
                    if d4.HideMMBtn then d4:HideMMBtn("D4BugsDev") end
                end
            end

            local badgeCount = unreadDev > 0 and unreadDev or totalDev
            if ui.lastDevBadge ~= badgeCount then
                ui.lastDevBadge = badgeCount
                if dBtn.d4ErrBadge then dBtn.d4ErrBadge:SetCount(badgeCount) end
                if dBtn.d4CompartmentEntry then
                    dBtn.d4CompartmentEntry.text = badgeCount > 0 and ("D4BugsDev (" .. badgeCount .. ")") or "D4BugsDev"
                end
            end

            local devComp = reg.GetSetting("D4ERRORS_DEV_COMP")
            if ui.lastDevComp ~= devComp then
                ui.lastDevComp = devComp
                if d4.SetAddonCompartmentEnabled then d4:SetAddonCompartmentEnabled("D4BugsDev", devComp) end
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
    elseif cmd == "latest" then
        local nextVal = not reg.GetSetting("D4ERRORS_DEV_LATEST_ONLY")
        reg.SetSetting("D4ERRORS_DEV_LATEST_ONLY", nextVal)
        if d4 and d4.MSG then d4:MSG(T("LID_D4ERR_LATESTONLY") .. ": " .. (nextVal and "ON" or "OFF")) end
    elseif cmd == "suppress" then
        local nextVal = not reg.GetSetting("D4ERRORS_DEV_SUPPRESS_BLIZZ")
        reg.SetSetting("D4ERRORS_DEV_SUPPRESS_BLIZZ", nextVal)
        if d4 and d4.MSG then d4:MSG(T("LID_D4ERR_SUPPRESSBLIZZ") .. ": " .. (nextVal and "ON" or "OFF")) end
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
