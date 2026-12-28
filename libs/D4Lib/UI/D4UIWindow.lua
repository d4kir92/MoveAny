local _, D4 = ...
local UI = D4.UI
local windows = 0
local TOP_INSET = 32
local BOTTOM_INSET = 4
local LEFT_INSET = 4
local MODERN_LEFT_INSET = 9
local MODERN_TEMPLATE = "ButtonFrameTemplate"
local CONTENT_TRIM = 56
local SCROLL_LEFT = 8
local RIGHT_INSET = 18
local GRIP_INSET = 32
local HEADER_LIFT = 5
local HEADER_GROW = 5
local FOOTER_TRIM = 3

local function IsProtectedInCombat(frame)
    if frame == nil then return false end
    if not (InCombatLockdown and InCombatLockdown()) then return false end
    if frame.IsProtected == nil then return false end

    return frame:IsProtected() == true
end

local function GetSafeKey(win, suffix)
    local winName = D4:GetName(win, true)
    if winName == "" then winName = "D4UIWindow" end

    return winName .. ":" .. suffix
end

local function DeferProtected(frame, key, func)
    if D4.SafeExec then D4:SafeExec(frame, func, key) end
end

local function KeepWindowOnScreen(win)
    if win.screenBoundsUpdating or win.d4Sizing then return end
    if IsProtectedInCombat(win) then
        DeferProtected(win, GetSafeKey(win, "KeepOnScreen"), function() KeepWindowOnScreen(win) end)

        return
    end
    local scale = win:GetEffectiveScale()
    if scale <= 0 then return end
    local parentScale = UIParent:GetEffectiveScale()
    local screenWidth = UIParent:GetWidth() * parentScale / scale
    local screenHeight = UIParent:GetHeight() * parentScale / scale
    if screenWidth <= 0 or screenHeight <= 0 then return end
    win.screenBoundsUpdating = true
    local tab = win.screenBoundsOptions
    if tab and tab.resizable ~= false and tab.resizable ~= "width" then
        local maxWidth = tab.maxWidth or 0
        local maxHeight = tab.maxHeight or 0
        maxWidth = maxWidth > 0 and math.min(maxWidth, screenWidth) or screenWidth
        maxHeight = maxHeight > 0 and math.min(maxHeight, screenHeight) or screenHeight
        local minWidth = math.min(tab.minWidth or 300, maxWidth)
        local minHeight = math.min(tab.minHeight or 200, maxHeight)
        if win.SetResizeBounds then
            win:SetResizeBounds(minWidth, minHeight, maxWidth, maxHeight)
        else
            if win.SetMinResize then win:SetMinResize(minWidth, minHeight) end
            if win.SetMaxResize then win:SetMaxResize(maxWidth, maxHeight) end
        end
    end

    local width = math.min(win:GetWidth(), screenWidth)
    local height = math.min(win:GetHeight(), screenHeight)
    if width ~= win:GetWidth() or height ~= win:GetHeight() then win:SetSize(width, height) end
    local left, top = win:GetLeft(), win:GetTop()
    if left and top then
        local x = math.max(0, math.min(left, screenWidth - width))
        local y = math.max(height, math.min(top, screenHeight))
        if x ~= left or y ~= top then
            win:ClearAllPoints()
            win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
        end
    end

    win.screenBoundsWidth = screenWidth
    win.screenBoundsHeight = screenHeight
    win.screenBoundsScale = scale
    win.screenBoundsUpdating = false
end

local function SetupScreenBounds(win, tab)
    win.screenBoundsOptions = tab
    D4:SetClampedToScreen(win, true)
    if not IsProtectedInCombat(win) then win:SetClampRectInsets(0, 0, 0, 0) end
    win:HookScript("OnShow", KeepWindowOnScreen)
    win:HookScript("OnSizeChanged", KeepWindowOnScreen)
    win:HookScript("OnUpdate", function(sel, elapsed)
        sel.screenBoundsElapsed = (sel.screenBoundsElapsed or 0) + (elapsed or 0)
        if sel.screenBoundsElapsed < 0.5 then return end
        sel.screenBoundsElapsed = 0
        local scale = sel:GetEffectiveScale()
        if scale <= 0 then return end
        local parentScale = UIParent:GetEffectiveScale()
        local width = UIParent:GetWidth() * parentScale / scale
        local height = UIParent:GetHeight() * parentScale / scale
        if width ~= sel.screenBoundsWidth or height ~= sel.screenBoundsHeight or scale ~= sel.screenBoundsScale then KeepWindowOnScreen(sel) end
    end)
    KeepWindowOnScreen(win)
end

local function FindInset(win)
    if win.InsetBg then return win.InsetBg end
    if win.Inset then return win.Inset end
    local nam = D4:GetName(win, true)
    if nam ~= "" and _G[nam .. "Inset"] then return _G[nam .. "Inset"] end
    local found = nil
    D4:ForeachRegions(
        win,
        function(region)
            if found then return end
            local regionName = D4:GetName(region)
            if regionName and string.find(regionName, "Inset") then found = region end
        end,
        "[D4UI] FindInset"
    )

    if found then return found end
    D4:ForeachChildren(
        win,
        function(child)
            if found then return end
            local childName = D4:GetName(child)
            if childName and string.find(childName, "Inset") then found = child end
        end,
        "[D4UI] FindInset"
    )

    return found
end

local function CaptureInset(win)
    if win.insetFrame == nil then win.insetFrame = FindInset(win) end
    if win.insetFrame == nil then return end
    if win.insetAnchors then return end
    local anchors = {}
    for i = 1, win.insetFrame:GetNumPoints() do
        local point, relativeTo, relativePoint, x, y = win.insetFrame:GetPoint(i)
        tinsert(anchors, {point, relativeTo, relativePoint, x, y})
    end

    if #anchors == 0 then
        anchors = {
            {"TOPLEFT", win, "TOPLEFT", 4, -25},
            {"BOTTOMRIGHT", win, "BOTTOMRIGHT", -6, 4}
        }
    end

    win.insetAnchors = anchors
end

function UI.WindowMixin:UpdateInset(topExtra, bottomExtra)
    CaptureInset(self)
    if self.insetAnchors == nil then return end
    if IsProtectedInCombat(self.insetFrame) then
        DeferProtected(self.insetFrame, GetSafeKey(self, "UpdateInset"), function() self:UpdateBodyLayout() end)

        return
    end

    self.insetFrame:ClearAllPoints()
    for _, anchor in ipairs(self.insetAnchors) do
        local point, relativeTo, relativePoint, x, y = anchor[1], anchor[2], anchor[3], anchor[4], anchor[5]
        if string.find(point, "TOP") then y = y - topExtra end
        if string.find(point, "BOTTOM") then y = y + bottomExtra end
        if string.find(point, "LEFT") then x = x + (self.leftShift or 0) end
        self.insetFrame:SetPoint(point, relativeTo, relativePoint, x, y)
    end
end

function UI.WindowMixin:SetLeftShift(shift)
    shift = math.max(0, shift or 0)
    local delta = shift - (self.leftShift or 0)
    if delta == 0 then return end
    self.leftShift = shift
    self.leftInset = self.leftInset + delta
    self.contentTrim = self.contentTrim + delta
    if self.scrollInset then self.scrollInset.left = self.scrollInset.left + delta end
    self:UpdateContentWidth()
    self:UpdateBodyLayout()
    self:Layout()
end

function UI.WindowMixin:UpdateBodyLayout()
    if self.activeSideTab and self.activeSideTab ~= "settings" then
        local deferred = false
        local function HideChild(child)
            if child == nil then return end
            if IsProtectedInCombat(child) then
                if not deferred then
                    deferred = true
                    DeferProtected(child, GetSafeKey(self, "BodyLayout"), function() self:UpdateBodyLayout() end)
                end

                return
            end

            child:Hide()
        end

        HideChild(self.header)
        HideChild(self.footer)
        HideChild(self.nav)
        HideChild(self.scrollFrame)
        HideChild(self.scrollBar)
        if self.themeChrome ~= nil and self.themeChrome.navBg ~= nil then self.themeChrome.navBg:Hide() end
        self:UpdateInset(0, 0)
        if self.LayoutSideTabPanels then self:LayoutSideTabPanels() end

        return
    end

    local topExtra = 0
    local bottomExtra = 0
    local headerTop = TOP_INSET - HEADER_LIFT - HEADER_GROW / 2
    if self.headerHeight > 0 then topExtra = headerTop + self.headerHeight + HEADER_GROW + UI.SPACING - TOP_INSET end
    if self.footerHeight > 0 then bottomExtra = self.footerHeight + UI.SPACING - FOOTER_TRIM end
    local deferred = false
    local function CheckMutable(child)
        if child == nil then return false end
        if IsProtectedInCombat(child) then
            if not deferred then
                deferred = true
                DeferProtected(child, GetSafeKey(self, "BodyLayout"), function() self:UpdateBodyLayout() end)
            end

            return false
        end

        return true
    end

    if CheckMutable(self.header) then
        self.header:ClearAllPoints()
        self.header:SetPoint("TOPLEFT", self, "TOPLEFT", self.leftInset, -headerTop)
        self.header:SetPoint("TOPRIGHT", self, "TOPRIGHT", -RIGHT_INSET, -headerTop)
        self.header:SetHeight(self.headerHeight + HEADER_GROW)
    end

    if CheckMutable(self.footer) then
        self.footer:ClearAllPoints()
        self.footer:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", self.leftInset, BOTTOM_INSET)
        self.footer:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -GRIP_INSET, BOTTOM_INSET)
        self.footer:SetHeight(self.footerHeight)
    end

    self:UpdateInset(topExtra, bottomExtra)
    local navWidth = self.GetNavWidth and self:GetNavWidth() or 0
    if CheckMutable(self.nav) then
        self.nav:SetShown(navWidth > 0)
        self.nav:ClearAllPoints()
        self.nav:SetPoint("TOPLEFT", self, "TOPLEFT", self.leftInset + 4, -(TOP_INSET + topExtra))
        self.nav:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", self.leftInset + 4, (self.scrollInset and self.scrollInset.bottom or 7) + bottomExtra)
        self.nav:SetWidth(math.max(1, navWidth - 8))
    end

    if self.themeChrome ~= nil then
        local navW = self.GetNavWidth and self:GetNavWidth() or 0
        if self.themeChrome.navBg ~= nil then
            self.themeChrome.navBg:SetShown(navW > 0)
            if navW > 0 then
                self.themeChrome.navBg:ClearAllPoints()
                self.themeChrome.navBg:SetPoint("TOPLEFT", self, "TOPLEFT", 1, -28)
                self.themeChrome.navBg:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 1, 6)
                self.themeChrome.navBg:SetWidth(self.leftInset + navW - 2)
            end
        end
    end

    if self.scrollFrame == nil then return end
    if self.scrollInset == nil then return end
    if CheckMutable(self.scrollFrame) then
        self.scrollFrame:ClearAllPoints()
        self.scrollFrame:SetPoint("TOPLEFT", self, "TOPLEFT", self.scrollInset.left + navWidth, -(TOP_INSET + topExtra))
        self.scrollFrame:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", self.scrollInset.right, self.scrollInset.bottom + bottomExtra)
    end

    if self.scrollBar == nil or self.grip == nil then return end
    local gripLift = math.max(0, GRIP_INSET - self.scrollInset.bottom - bottomExtra)
    if CheckMutable(self.scrollBar) then
        self.scrollBar:ClearAllPoints()
        self.scrollBar:SetPoint("TOPLEFT", self.scrollFrame, "TOPRIGHT", 6, 0)
        self.scrollBar:SetPoint("BOTTOMLEFT", self.scrollFrame, "BOTTOMRIGHT", 6, gripLift)
    end
end

function UI.WindowMixin:GetContentOffset()
    local left = 0
    if self.scrollInset then left = self.scrollInset.left end

    return left - self.leftInset
end

function UI.WindowMixin:AddHeader(tab)
    tab = tab or {}
    if self.header == nil then self.header = CreateFrame("Frame", D4:GetName(self, true) .. "Header", self) end
    self.headerHeight = tab.height or UI.ROW
    self:UpdateBodyLayout()

    return self.header
end

function UI.WindowMixin:AddFooter(tab)
    tab = tab or {}
    if self.footer == nil then self.footer = CreateFrame("Frame", D4:GetName(self, true) .. "Footer", self) end
    self.footerHeight = tab.height or UI.ROW
    self:UpdateBodyLayout()

    return self.footer
end

function UI.WindowMixin:AddDiscordFooter(url)
    if type(url) ~= "string" or url == "" then url = D4.GetDiscordUrl and D4:GetDiscordUrl() or nil end
    if type(url) ~= "string" or url == "" then return nil end
    if self.sideTabs then
        if self.SetDiscordUrl then self:SetDiscordUrl(url) end

        return nil
    end

    local footer = self:AddFooter({
        ["height"] = 24
    })

    local label = footer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("LEFT", footer, "LEFT", 6, 0)
    label:SetText("Discord")
    local boxName = D4:GetName(self, true)
    boxName = boxName ~= "" and (boxName .. "Discord") or nil
    local box = CreateFrame("EditBox", boxName, footer, "InputBoxTemplate")
    box:SetPoint("LEFT", label, "RIGHT", 10, 0)
    box:SetSize(220, 20)
    box:SetAutoFocus(false)
    box:SetText(url)
    if box.SetCursorPosition then box:SetCursorPosition(0) end
    box:SetScript("OnTextChanged", function(sel, userInput)
        if userInput then
            sel:SetText(url)
            sel:HighlightText()
        end
    end)

    box:SetScript("OnEditFocusGained", function(sel)
        sel:SetText(url)
        sel:HighlightText()
    end)

    box:SetScript("OnEditFocusLost", function(sel)
        if sel:GetText() ~= url then sel:SetText(url) end
        sel:HighlightText(0, 0)
    end)

    box:SetScript("OnEscapePressed", function(sel) sel:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(sel) sel:ClearFocus() end)
    footer.DiscordLabel = label
    footer.Discord = box

    return footer
end

local function HasModernScroll()
    if ScrollUtil == nil then return false end
    if ScrollUtil.InitScrollBoxWithScrollBar == nil then return false end
    if CreateScrollBoxLinearView == nil then return false end

    return D4:CheckTemplates("WowScrollBox, MinimalScrollBar")
end

local function CreateModernScroll(win, name)
    local scrollBox = CreateFrame("Frame", name .. "ScrollBox", win, "WowScrollBox")
    win.scrollFrame = scrollBox
    win.scrollInset = {
        ["left"] = win.leftInset + SCROLL_LEFT,
        ["right"] = -28,
        ["bottom"] = 7
    }

    win:UpdateBodyLayout()
    local scrollBar = CreateFrame("EventFrame", name .. "ScrollBar", win, "MinimalScrollBar")
    scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 6, 0)
    scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 6, 0)
    local content = CreateFrame("Frame", name .. "Content", scrollBox)
    content.scrollable = true
    content:SetSize(win.contentWidth, 1)
    local view = CreateScrollBoxLinearView()
    view:SetPanExtent(50)
    ScrollUtil.InitScrollBoxWithScrollBar(scrollBox, scrollBar, view)
    win.scrollBox = scrollBox
    win.scrollBar = scrollBar

    return content
end

local function CreateGrip(win, name)
    local grip = CreateFrame("Button", name .. "Resize", win)
    grip:SetSize(24, 24)
    grip:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -4, 4)
    grip:SetFrameLevel((win:GetFrameLevel() or 0) + 520)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    win:SetScript(
        "OnSizeChanged",
        function(sel, width)
            sel.contentWidth = width - sel.contentTrim - (sel.GetNavWidth and sel:GetNavWidth() or 0)
            sel:Layout()
        end
    )

    win.grip = grip
    win:UpdateBodyLayout()

    return grip
end

local function MakeWidthResizable(win, name, tab)
    local grip = CreateGrip(win, name)
    local function StopSizing()
        if grip:GetScript("OnUpdate") == nil then return end
        grip:SetScript("OnUpdate", nil)
        if tab.onResize then tab.onResize(math.floor(win:GetWidth() + 0.5), math.floor(win:GetHeight() + 0.5)) end
    end

    grip:SetScript(
        "OnMouseDown",
        function()
            if IsProtectedInCombat(win) then return end
            local scale = win:GetEffectiveScale()
            local startX = GetCursorPosition() / scale
            local startWidth = win:GetWidth()
            local shift = win.leftShift or 0
            local minWidth = (tab.minWidth or 300) + shift
            local maxWidth = tab.maxWidth or 0
            if maxWidth > 0 then maxWidth = maxWidth + shift end
            grip:SetScript(
                "OnUpdate",
                function()
                    if IsProtectedInCombat(win) then
                        StopSizing()

                        return
                    end

                    local width = math.max(minWidth, startWidth + GetCursorPosition() / scale - startX)
                    if maxWidth > 0 then width = math.min(maxWidth, width) end
                    win:SetWidth(width)
                end
            )
        end
    )

    grip:SetScript("OnMouseUp", StopSizing)
    grip:SetScript("OnHide", StopSizing)
end

local function MakeResizable(win, name, tab)
    if tab.resizable == "width" then
        MakeWidthResizable(win, name, tab)

        return
    end

    win:SetResizable(true)
    local minWidth = tab.minWidth or 300
    local minHeight = tab.minHeight or 200
    local maxWidth = tab.maxWidth or 0
    local maxHeight = tab.maxHeight or 0
    if win.SetResizeBounds then
        win:SetResizeBounds(minWidth, minHeight, maxWidth, maxHeight)
    elseif win.SetMinResize then
        win:SetMinResize(minWidth, minHeight)
        if maxWidth > 0 and maxHeight > 0 and win.SetMaxResize then win:SetMaxResize(maxWidth, maxHeight) end
    end

    local grip = CreateGrip(win, name)
    local function FinishSizing()
        if not win.d4Sizing then return end
        grip:SetScript("OnUpdate", nil)
        win.d4Sizing = false
        if IsProtectedInCombat(win) then
            DeferProtected(win, name .. ":StopSizing", FinishSizing)

            return
        end

        if tab.onResize then tab.onResize(math.floor(win:GetWidth() + 0.5), math.floor(win:GetHeight() + 0.5)) end
        if tab.onMove then
            local p1, _, p3, p4, p5 = win:GetPoint()
            tab.onMove(p1, p3, p4, p5)
        end
    end

    grip:SetScript(
        "OnMouseDown",
        function(_, button)
            if button ~= nil and button ~= "LeftButton" then return end
            if IsProtectedInCombat(win) then return end
            local left = win:GetLeft()
            local top = win:GetTop()
            local scale = win:GetEffectiveScale()
            if left == nil or top == nil or scale == nil or scale <= 0 then return end
            win:ClearAllPoints()
            win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
            local cx, cy = GetCursorPosition()
            local startX = cx / scale
            local startY = cy / scale
            local startW = win:GetWidth()
            local startH = win:GetHeight()
            local shift = win.leftShift or 0
            local parentScale = UIParent:GetEffectiveScale()
            local screenW = UIParent:GetWidth() * parentScale / scale
            local effMaxW = maxWidth > 0 and math.min(maxWidth + shift, screenW - left) or (screenW - left)
            local effMaxH = maxHeight > 0 and math.min(maxHeight, top) or top
            local effMinW = math.min(minWidth + shift, effMaxW)
            local effMinH = math.min(minHeight, effMaxH)
            win.d4Sizing = true
            grip:SetScript(
                "OnUpdate",
                function()
                    if IsProtectedInCombat(win) then
                        FinishSizing()

                        return
                    end

                    if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
                        FinishSizing()

                        return
                    end

                    local nx, ny = GetCursorPosition()
                    local w = math.max(effMinW, math.min(effMaxW, startW + (nx / scale - startX)))
                    local h = math.max(effMinH, math.min(effMaxH, startH + (startY - ny / scale)))
                    win:SetSize(w, h)
                end
            )
        end
    )

    grip:SetScript("OnMouseUp", FinishSizing)
    grip:SetScript("OnHide", FinishSizing)
end

local function CreateLegacyScroll(win, name)
    local scroll = nil
    if D4:CheckTemplates("UIPanelScrollFrameTemplate") then
        scroll = CreateFrame("ScrollFrame", name .. "Scroll", win, "UIPanelScrollFrameTemplate")
    else
        scroll = CreateFrame("ScrollFrame", name .. "Scroll", win)
    end

    win.scrollFrame = scroll
    win.scrollInset = {
        ["left"] = win.leftInset + SCROLL_LEFT,
        ["right"] = -32,
        ["bottom"] = 22
    }

    win:UpdateBodyLayout()
    local content = CreateFrame("Frame", name .. "Content", scroll)
    content:SetSize(win.contentWidth, 1)
    scroll:SetScrollChild(content)
    win.scroll = scroll

    return content
end

function D4:CreateUIWindowScroll(win, name)
    win.contentWidth = win:GetWidth() - (win.contentTrim or 56)
    if HasModernScroll() then return CreateModernScroll(win, name) end
    return CreateLegacyScroll(win, name)
end

local function UseModernTemplate(tab)
    if tab.modern == false or tab.templates then return false end
    if D4:GetWoWBuild() ~= "RETAIL" then return false end
    if ButtonFrameTemplate_HidePortrait == nil or ButtonFrameTemplate_HideAttic == nil or ButtonFrameTemplate_HideButtonBar == nil then return false end

    return D4:CheckTemplates(MODERN_TEMPLATE)
end

local function ApplyModernTemplate(win)
    ButtonFrameTemplate_HideAttic(win)
    ButtonFrameTemplate_HideButtonBar(win)
    ButtonFrameTemplate_HidePortrait(win)
    if win.TitleText == nil and win.TitleContainer then win.TitleText = win.TitleContainer.TitleText end
    win.leftInset = MODERN_LEFT_INSET
end

function D4:CreateUIWindowFrame(name, parent, templates)
    local modern = UseModernTemplate({templates = templates})
    if modern then templates = MODERN_TEMPLATE end
    local win = D4:CreateFrame(name, parent or UIParent, templates)
    if modern then ApplyModernTemplate(win) end
    SetupScreenBounds(win)
    return win
end

local function ApplyWindowTitle(win, tab)
    local title = UI:Text(tab.title) or ""
    local name, version = title:match("^(.-)%s+(v%d[%w%.%-%_+]*)%s*$")
    if name then
        title = name:match("^(.-)%s+by%s+") or name
    end

    if win.TitleText then win.TitleText:Hide() end
    local bar = CreateFrame("Frame", nil, win)
    bar:SetPoint("TOPLEFT", win, "TOPLEFT", 0, 0)
    bar:SetPoint("TOPRIGHT", win, "TOPRIGHT", 0, 0)
    bar:SetHeight(28)
    bar:SetFrameLevel(win:GetFrameLevel() + 510)
    bar:EnableMouse(false)
    win.titleBar = bar
    bar.Title = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    bar.Title:SetPoint("CENTER", bar, "TOP", 0, -12)
    bar.Title:SetJustifyH("CENTER")
    bar.Title:SetText(title)
    bar.Version = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    bar.Version:SetTextColor(0.6, 0.6, 0.6)
    bar.Version:SetJustifyH("RIGHT")
    bar.Version:SetText(version or "")
    if win.CloseButton then
        bar.Version:SetPoint("RIGHT", win.CloseButton, "LEFT", -4, 0)
    else
        bar.Version:SetPoint("RIGHT", bar, "RIGHT", -8, 0)
    end

    local function UpdateTitleWidth()
        local reserve = bar.Version:GetStringWidth() + 12
        if win.CloseButton then reserve = reserve + win.CloseButton:GetWidth() end
        bar.Title:SetWidth(math.max(1, win:GetWidth() - reserve * 2))
    end

    win:HookScript("OnSizeChanged", UpdateTitleWidth)
    UpdateTitleWidth()
end

local function CaptureNativeChrome(win)
    if win.nativeChrome ~= nil then return win.nativeChrome end
    local list = {}
    local function AddIfChrome(obj)
        if obj == nil or obj == win.CloseButton or obj == win.titleBar or obj == win.header or obj == win.footer or obj == win.nav or obj == win.scrollFrame or obj == win.scrollBar or obj == win.grip or obj == win.themeChrome then return end
        tinsert(list, obj)
    end

    for _, key in ipairs({"Bg", "TitleBg", "TopTileStreaks", "NineSlice", "Inset", "InsetBg", "PortraitContainer", "TopBorder", "BottomBorder", "LeftBorder", "RightBorder", "TopLeftCorner", "TopRightCorner", "BotLeftCorner", "BotRightCorner", "BtnCornerLeft", "BtnCornerRight", "ButtonBottomBorder"}) do
        AddIfChrome(win[key])
    end

    if win.GetRegions then
        local regions = {win:GetRegions()}
        for _, reg in ipairs(regions) do
            AddIfChrome(reg)
        end
    end

    win.nativeChrome = list

    return list
end

local function EnsureThemeChrome(win)
    if win.themeChrome ~= nil then return win.themeChrome end
    local chrome = CreateFrame("Frame", nil, win)
    chrome:SetAllPoints(win)
    chrome:SetFrameLevel(math.max(0, win:GetFrameLevel()))
    chrome:EnableMouse(false)
    chrome.edgeShape = UI:CreateRoundShape(chrome, "BACKGROUND", -8, UI.RADIUS.window, chrome, 0)
    chrome.bgShape = UI:CreateRoundShape(chrome, "BACKGROUND", -7, UI.RADIUS.window - 1, chrome, 1)
    chrome.edgeShape:SetShown(true)
    chrome.bgShape:SetShown(true)
    chrome.titleAnchor = chrome:CreateTexture(nil, "BACKGROUND")
    chrome.titleAnchor:SetPoint("TOPLEFT", chrome, "TOPLEFT", 1, -1)
    chrome.titleAnchor:SetPoint("TOPRIGHT", chrome, "TOPRIGHT", -1, -1)
    chrome.titleAnchor:SetHeight(27)
    chrome.titleShape = UI:CreateRoundShape(chrome, "BACKGROUND", -6, UI.RADIUS.window - 1, chrome.titleAnchor, 0)
    chrome.titleShape:SetShown(true)
    chrome.titleBottom = chrome:CreateTexture(nil, "BACKGROUND", nil, -6)
    chrome.titleBottom:SetPoint("BOTTOMLEFT", chrome.titleAnchor, "BOTTOMLEFT", 0, 0)
    chrome.titleBottom:SetPoint("BOTTOMRIGHT", chrome.titleAnchor, "BOTTOMRIGHT", 0, 0)
    chrome.titleBottom:SetHeight(UI.RADIUS.window)
    chrome.titleLine = chrome:CreateTexture(nil, "ARTWORK")
    chrome.titleLine:SetPoint("TOPLEFT", chrome, "TOPLEFT", 1, -28)
    chrome.titleLine:SetPoint("TOPRIGHT", chrome, "TOPRIGHT", -1, -28)
    chrome.titleLine:SetHeight(1)
    chrome.navBg = chrome:CreateTexture(nil, "BACKGROUND", nil, -5)
    chrome.navBg:Hide()
    chrome:Hide()
    win.themeChrome = chrome

    return chrome
end

function UI.WindowMixin:ApplyDesign()
    local p = UI:GetPalette(self)
    local isNative = p.native == true
    local native = CaptureNativeChrome(self)
    local chrome = EnsureThemeChrome(self)
    for _, obj in ipairs(native) do
        if obj.SetAlpha then obj:SetAlpha(isNative and 1 or 0) end
    end

    chrome:SetShown(not isNative)
    if not isNative then
        chrome.edgeShape:Paint(p.windowBorder)
        chrome.bgShape:Paint(p.windowBg)
        chrome.titleShape:Paint(p.titleBg)
        UI:SetSolidColor(chrome.titleBottom, unpack(p.titleBg))
        UI:SetSolidColor(chrome.titleLine, unpack(p.windowBorder))
        UI:SetSolidColor(chrome.navBg, unpack(p.navBg))
    end

    if self.titleBar then
        if self.titleBar.Title then
            self.titleBar.Title:ClearAllPoints()
            if isNative then
                self.titleBar.Title:SetPoint("CENTER", self.titleBar, "TOP", 0, -12)
            else
                self.titleBar.Title:SetPoint("CENTER", self.titleBar, "CENTER", 0, 0)
            end

            self.titleBar.Title:SetTextColor(unpack(isNative and {1, 0.82, 0} or (p.title or p.textActive)))
        end

        if self.titleBar.Version then self.titleBar.Version:SetTextColor(unpack(p.muted)) end
    end

    self:UpdateBodyLayout()
    self:ApplyThemeToElements()
end

function UI.WindowMixin:SetDesign(design)
    if type(design) ~= "string" or UI.PALETTES[design] == nil then design = "forever" end
    self.design = design
    self:ApplyDesign()
end

function D4:CreateUIWindow(tab)
    tab = tab or {}
    windows = windows + 1
    local name = tab.name or ("D4UIWindow" .. windows)
    local width = tab.width or 420
    local height = tab.height or 520
    local modern = UseModernTemplate(tab)
    local templates = tab.templates
    if modern then templates = MODERN_TEMPLATE end
    local win = D4:CreateFrame(name, tab.parent or UIParent, templates)
    win.leftInset = LEFT_INSET
    if modern then ApplyModernTemplate(win) end
    win.contentTrim = CONTENT_TRIM + win.leftInset - LEFT_INSET
    win:SetSize(width, height)
    win:SetPoint(unpack(tab.pTab or {"CENTER"}))
    win:SetFrameStrata("HIGH")
    win:SetToplevel(true)
    win:HookScript("OnShow", function(sel) sel:Raise() end)
    win:EnableMouse(true)
    if tab.movable ~= false then
        win:SetMovable(true)
        win:RegisterForDrag("LeftButton")
        local function FinishMoving(sel)
            if not sel.d4Moving then return end
            if IsProtectedInCombat(sel) then
                DeferProtected(sel, name .. ":StopMoving", function() FinishMoving(sel) end)

                return
            end

            sel.d4Moving = false
            sel:StopMovingOrSizing()
            if tab.onMove == nil then return end
            local p1, _, p3, p4, p5 = sel:GetPoint()
            tab.onMove(p1, p3, p4, p5)
        end

        win:SetScript(
            "OnDragStart",
            function(sel)
                if IsProtectedInCombat(sel) then return end
                sel.d4Moving = true
                sel:StartMoving()
            end
        )

        win:SetScript("OnDragStop", FinishMoving)
        win:HookScript("OnHide", FinishMoving)
    end

    D4:SetClampedToScreen(win, true)
    ApplyWindowTitle(win, tab)
    if win.CloseButton then
        win.CloseButton:SetScript(
            "OnClick",
            function()
                if tab.onClose then
                    tab.onClose(win)
                elseif IsProtectedInCombat(win) then
                    DeferProtected(win, name .. ":Close", function() win:Hide() end)
                else
                    win:Hide()
                end
            end
        )
    end
    UI:ApplyWindow(win)
    win.headerHeight = 0
    win.footerHeight = 0
    win.contentWidth = width - win.contentTrim
    if HasModernScroll() then
        win.content = CreateModernScroll(win, name)
    else
        win.content = CreateLegacyScroll(win, name)
    end

    win.elements = {}
    win.count = 0
    win.search = nil
    win.category = nil
    win.categoryStack = {}
    win.searching = false
    win.pages = tab.pages == true or tab.navigation == "pages"
    win.navWidth = tab.navWidth
    win.design = (type(tab.design) == "string" and UI.PALETTES[tab.design] ~= nil) and tab.design or "forever"
    if type(tab.design) == "string" and UI.PALETTES[tab.design] ~= nil then UI.design = win.design end
    UI.windows[win] = true
    win.activePage = nil
    win.layoutSuspended = false
    win.getCollapsed = tab.getCollapsed
    win.setCollapsed = tab.setCollapsed
    if tab.resizable ~= false then MakeResizable(win, name, tab) end
    SetupScreenBounds(win, tab)
    if tab.navigation == true or tab.navigation == "pages" or tab.pages == true then win:EnableNavigation() end
    win:HookScript("OnHide", function() UI:CloseDropdowns() end)
    local escClose = tab.escClose
    if escClose == nil then escClose = tab.onClose == nil end
    if escClose and not D4:IsGamepadUI() and UISpecialFrames and not tContains(UISpecialFrames, name) then tinsert(UISpecialFrames, name) end
    if win.CloseButton then
        win:SkinCloseButton(win.CloseButton)
    end

    if win.scrollBar then
        win:SkinScrollBar(win.scrollBar)
    elseif win.scroll and _G[name .. "ScrollScrollBar"] then
        win:SkinScrollBar(_G[name .. "ScrollScrollBar"])
    end

    win:Hide()
    if win.design ~= "forever" then win:ApplyDesign() end
    if D4.MaybeRegisterBlizzOptions then D4:MaybeRegisterBlizzOptions(win, tab) end
    if D4.MaybeSetupSideTabs then D4:MaybeSetupSideTabs(win, tab) end

    return win
end

function UI.WindowMixin:Toggle()
    if IsProtectedInCombat(self) then
        DeferProtected(self, GetSafeKey(self, "Toggle"), function() self:Toggle() end)

        return
    end

    if self:IsShown() then
        self:Hide()
    else
        self:Show()
    end
end
