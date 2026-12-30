local AddonName, D4 = ...
local UI = D4.UI
local ST = UI.SideTabs
local Builders = ST.Builders
local GRIP_MARGIN = 28
local ADDON_ROW_HEIGHT = 54
local ADDON_ROW_SPACING = 4

local function GetPanelWidth(panel, win, pad)
    local raw = panel:GetWidth() or 0
    if raw <= 0 then raw = (win:GetWidth() or 420) - (win.leftInset or 4) - 14 end

    return math.max(180, raw - (pad or 0))
end

local function FitButtonWidth(btn, minW, pad)
    if btn == nil then return end
    local fs = btn.GetFontString and btn:GetFontString() or btn.Text
    local tw = fs and fs.GetStringWidth and fs:GetStringWidth() or 0
    btn:SetWidth(math.max(minW or 60, math.ceil(tw + (pad or 22))))
end

local function CreateSectionHeader(parent, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetJustifyH("LEFT")
    fs:SetTextColor(1, 0.82, 0)
    fs:SetText(text or "")

    return fs
end

local function CreateLinkRow(parent, name, getUrl)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(42)

    row.Label = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.Label:SetPoint("TOPLEFT", row, "TOPLEFT", 2, 0)
    row.Label:SetJustifyH("LEFT")
    row.Label:SetTextColor(1, 0.82, 0)

    local btn = D4:CreateButton(name and (name .. "Sel") or nil, row)
    btn:SetSize(74, 20)
    btn:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 2)
    row.SelectBtn = btn

    local box = CreateFrame("EditBox", name, row, "InputBoxTemplate")
    box:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 6, 2)
    box:SetPoint("RIGHT", btn, "LEFT", -8, 0)
    box:SetHeight(20)
    ST.BindCopyBox(box, getUrl)
    row.Box = box

    btn:SetScript("OnClick", function()
        local url = getUrl() or ""
        box:SetText(url)
        box:SetFocus()
        box:HighlightText()
    end)

    return row
end

local function FormatMemory(kb)
    if type(kb) ~= "number" or kb < 0 then return "-" end
    if kb >= 1024 then return string.format("%.2f MB", kb / 1024) end

    return string.format("%.0f KB", kb)
end

local function FormatMs(ms)
    if type(ms) ~= "number" or ms < 0 then return "-" end

    return string.format("%.2f ms", ms)
end

local function CollectWhatsNewEntries(win)
    local list = {}
    for idx, element in ipairs(win.elements or {}) do
        if element.settingLabel and not element.isCategory and not element.isWarningBanner and not element.hidden and element.whatsNew ~= false then
            local added = element.added
            if type(added) == "number" and date then added = date("%Y-%m-%d", added) end
            if type(added) == "string" and string.match(added, "^%d%d%d%d%-%d%d%-%d%d$") then
                local hiddenParent = false
                local path = {}
                local cat = element.category
                while cat do
                    if cat.hidden then
                        hiddenParent = true
                        break
                    end

                    tinsert(path, 1, UI:Text(cat.settingLabel or cat.key or ""))
                    cat = cat.category
                end

                if not hiddenParent then
                    tinsert(list, {
                        added = added,
                        rawAdded = element.added,
                        element = element,
                        path = table.concat(path, " > "),
                        index = idx,
                    })
                end
            end
        end
    end

    table.sort(list, function(a, b)
        if a.added ~= b.added then return a.added > b.added end

        return a.index < b.index
    end)

    return list
end

local function JumpToSetting(win, element)
    if win == nil or element == nil then return end
    win:SelectSideTab("settings")
    if win.searching and win.search and win.search.SetText then
        win.search:SetText("")
        win.search:ClearFocus()
    end

    if win.pages and UI.GetPageCategory then
        local page = UI:GetPageCategory(element)
        if page ~= nil then win.activePage = page end
    end

    local parent = element.category
    while parent do
        if parent.collapsed then
            parent.collapsed = false
            if win.setCollapsed then win.setCollapsed(parent.key, false) end
            if parent.frame and parent.frame.UpdateIcon then parent.frame.UpdateIcon() end
        end

        parent = parent.category
    end

    win:Layout()
    if win.ScrollToOffset and element.offsetY then
        win:ScrollToOffset(math.max(0, element.offsetY - 12))
    end
end

Builders.whatsnew = function(win)
    local winName = D4:GetName(win, true)
    local panelName = winName ~= "" and (winName .. "WhatsNewTabPanel") or "D4UIWhatsNewTab"
    local panel = CreateFrame("Frame", panelName, win)
    panel:Hide()
    panel.headers = {}
    panel.rows = {}

    local hint = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -4)
    hint:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -8, -4)
    hint:SetJustifyH("LEFT")
    panel.hint = hint

    local scrollFrame, content, scrollBox, scrollBar = ST.CreatePanelScroll(panel, panelName)
    scrollFrame:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", -2, -6)
    scrollFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", scrollBox and -24 or -28, scrollBox and 6 or 22)
    panel.scrollFrame = scrollFrame
    panel.content = content
    panel.scrollBox = scrollBox
    panel.scrollBar = scrollBar

    panel.emptyText = content:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    panel.emptyText:SetPoint("TOP", content, "TOP", 0, -24)
    panel.emptyText:SetJustifyH("CENTER")
    panel.emptyText:Hide()

    local function GetDateHeader(i)
        local h = panel.headers[i]
        if h then return h end
        h = CreateFrame("Frame", nil, content)
        h:SetHeight(20)
        h.Label = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        h.Label:SetPoint("LEFT", h, "LEFT", 4, 0)
        h.Label:SetTextColor(1, 0.82, 0)
        h.Line = h:CreateTexture(nil, "ARTWORK")
        h.Line:SetHeight(1)
        h.Line:SetPoint("LEFT", h.Label, "RIGHT", 8, 0)
        h.Line:SetPoint("RIGHT", h, "RIGHT", -4, 0)
        UI:SetSolidColor(h.Line, 1, 0.82, 0, 0.3)
        panel.headers[i] = h

        return h
    end

    local function GetItemRow(i)
        local row = panel.rows[i]
        if row then return row end
        row = CreateFrame("Button", nil, content)
        row.Bg = row:CreateTexture(nil, "BACKGROUND")
        row.Bg:SetAllPoints(row)
        row.Hl = row:CreateTexture(nil, "HIGHLIGHT")
        row.Hl:SetAllPoints(row)
        UI:SetSolidColor(row.Hl, 1, 1, 1, 0.08)
        row.Title = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row.Title:SetPoint("TOPLEFT", row, "TOPLEFT", 8, -5)
        row.Title:SetJustifyH("LEFT")
        if row.Title.SetWordWrap then row.Title:SetWordWrap(true) end
        row.Path = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        row.Path:SetPoint("TOPLEFT", row.Title, "BOTTOMLEFT", 0, -2)
        row.Path:SetJustifyH("LEFT")
        row.Desc = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.Desc:SetPoint("TOPLEFT", row.Path, "BOTTOMLEFT", 0, -2)
        row.Desc:SetJustifyH("LEFT")
        row.Desc:SetTextColor(0.76, 0.76, 0.76)
        if row.Desc.SetWordWrap then row.Desc:SetWordWrap(true) end
        row:SetScript("OnClick", function(sel)
            if sel.targetElement then JumpToSetting(win, sel.targetElement) end
        end)

        panel.rows[i] = row

        return row
    end

    function panel:Refresh()
        self.hint:SetText(UI:Text("LID_CLICKTOJUMP"))
        self.emptyText:SetText(UI:Text("LID_NOWHATSNEW"))
        local entries = CollectWhatsNewEntries(win)
        local width = GetPanelWidth(self, win, 36)
        self.content:SetWidth(width)

        local y = 0
        local hIdx = 0
        local rIdx = 0
        local lastDate = nil
        local newTag = "|cff66ccff[" .. tostring(UI:Text("LID_NEW")) .. "]|r "

        for _, item in ipairs(entries) do
            if item.added ~= lastDate then
                lastDate = item.added
                hIdx = hIdx + 1
                local h = GetDateHeader(hIdx)
                h.Label:SetText(item.added)
                h:ClearAllPoints()
                h:SetPoint("TOPLEFT", self.content, "TOPLEFT", 0, -y)
                h:SetWidth(width)
                h:Show()
                y = y + 24
            end

            rIdx = rIdx + 1
            local row = GetItemRow(rIdx)
            row.targetElement = item.element
            local prefix = UI:IsNew(item.rawAdded) and newTag or ""
            row.Title:SetWidth(width - 16)
            row.Title:SetText(prefix .. tostring(UI:Text(item.element.settingLabel)))

            local pathText = item.path or ""
            row.Path:SetWidth(width - 16)
            row.Path:SetText(pathText)
            row.Path:SetShown(pathText ~= "")

            local descKey = type(item.element.whatsNew) == "string" and item.element.whatsNew or item.element.tooltip or (type(item.element.setting) == "table" and item.element.setting.tooltip)
            local descText = type(descKey) == "string" and UI:Text(descKey) or ""
            row.Desc:ClearAllPoints()
            row.Desc:SetPoint("TOPLEFT", pathText ~= "" and row.Path or row.Title, "BOTTOMLEFT", 0, -2)
            row.Desc:SetWidth(width - 16)
            row.Desc:SetText(descText)
            row.Desc:SetShown(descText ~= "")

            local th = math.max(14, row.Title.GetStringHeight and row.Title:GetStringHeight() or 14)
            local ph = pathText ~= "" and (math.max(12, row.Path.GetStringHeight and row.Path:GetStringHeight() or 12) + 2) or 0
            local dh = descText ~= "" and (math.max(12, row.Desc.GetStringHeight and row.Desc:GetStringHeight() or 12) + 2) or 0
            local rowH = th + ph + dh + 10

            UI:SetSolidColor(row.Bg, rIdx % 2 == 1 and 1 or 0, rIdx % 2 == 1 and 1 or 0, rIdx % 2 == 1 and 1 or 0, rIdx % 2 == 1 and 0.03 or 0.14)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", self.content, "TOPLEFT", 0, -y)
            row:SetSize(width, rowH)
            row:Show()
            y = y + rowH + 3
        end

        for i = hIdx + 1, #self.headers do
            self.headers[i]:Hide()
        end

        for i = rIdx + 1, #self.rows do
            self.rows[i]:Hide()
        end

        self.emptyText:SetShown(#entries == 0)
        self.content:SetHeight(math.max(1, y + 6))
        if self.scrollBox and self.scrollBox.FullUpdate and ScrollBoxConstants then
            self.scrollBox:FullUpdate(ScrollBoxConstants.UpdateImmediately)
        end
    end

    function panel:Layout()
        self:Refresh()
    end

    panel:SetScript("OnSizeChanged", function(sel)
        if sel:IsShown() then sel:Layout() end
    end)

    return panel
end

Builders.info = function(win)
    local winName = D4:GetName(win, true)
    local panelName = winName ~= "" and (winName .. "InfoTabPanel") or "D4UIInfoTab"
    local panel = CreateFrame("Frame", panelName, win)
    panel:Hide()
    panel.cmdRows = {}

    local scrollFrame, content, scrollBox, scrollBar = ST.CreatePanelScroll(panel, panelName)
    scrollFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 4, -4)
    scrollFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", scrollBox and -24 or -28, scrollBox and 6 or 22)
    panel.scrollFrame = scrollFrame
    panel.content = content
    panel.scrollBox = scrollBox
    panel.scrollBar = scrollBar

    panel.Icon = content:CreateTexture(nil, "ARTWORK")
    panel.Icon:SetSize(36, 36)
    panel.Icon:SetPoint("TOPLEFT", content, "TOPLEFT", 8, -8)
    panel.Icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)

    panel.Title = content:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    panel.Title:SetPoint("TOPLEFT", panel.Icon, "TOPRIGHT", 10, -1)
    panel.Title:SetJustifyH("LEFT")

    panel.Version = content:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.Version:SetPoint("TOPLEFT", panel.Title, "BOTTOMLEFT", 0, -2)
    panel.Version:SetJustifyH("LEFT")

    panel.Notes = content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    panel.Notes:SetPoint("TOPLEFT", panel.Icon, "BOTTOMLEFT", 0, -10)
    panel.Notes:SetJustifyH("LEFT")
    panel.Notes:SetTextColor(0.84, 0.84, 0.84)
    if panel.Notes.SetWordWrap then panel.Notes:SetWordWrap(true) end

    panel.CmdHeader = CreateSectionHeader(content, "")
    panel.CmdHint = content:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.CmdHint:SetJustifyH("LEFT")
    if panel.CmdHint.SetWordWrap then panel.CmdHint:SetWordWrap(true) end

    panel.NoCmds = content:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    panel.NoCmds:SetJustifyH("LEFT")

    panel.MinimapHeader = CreateSectionHeader(content, "")
    panel.MinimapText = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    panel.MinimapText:SetJustifyH("LEFT")
    panel.MinimapText:SetTextColor(0.8, 0.8, 0.8)
    if panel.MinimapText.SetWordWrap then panel.MinimapText:SetWordWrap(true) end

    local function GetCmdRow(i)
        local row = panel.cmdRows[i]
        if row then return row end
        row = CreateFrame("Frame", nil, content)
        row:SetHeight(22)
        row.Bg = row:CreateTexture(nil, "BACKGROUND")
        row.Bg:SetAllPoints(row)
        UI:SetSolidColor(row.Bg, 1, 1, 1, 0.04)
        row.Cmd = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        row.Cmd:SetPoint("LEFT", row, "LEFT", 8, 0)
        row.Cmd:SetJustifyH("LEFT")
        row.Cmd:SetTextColor(0.45, 0.82, 1)
        row.Desc = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.Desc:SetPoint("LEFT", row.Cmd, "RIGHT", 10, 0)
        row.Desc:SetPoint("RIGHT", row, "RIGHT", -8, 0)
        row.Desc:SetJustifyH("LEFT")
        row.Desc:SetTextColor(0.78, 0.78, 0.78)
        panel.cmdRows[i] = row

        return row
    end

    function panel:Refresh()
        local width = GetPanelWidth(self, win, 38)
        self.content:SetWidth(width)
        local innerW = math.max(160, width - 16)

        local icon = D4.GetAddonIcon and D4:GetAddonIcon() or nil
        if icon and icon ~= "" then
            self.Icon:SetTexture(icon)
            self.Icon:Show()
        else
            self.Icon:Hide()
        end

        local ver = D4.GetAddonVersion and D4:GetAddonVersion() or nil
        if (ver == nil or ver == "") and D4.GetVersion then ver = D4:GetVersion() end
        self.Title:SetText(type(AddonName) == "string" and AddonName ~= "" and AddonName or "")
        self.Title:SetWidth(math.max(100, innerW - 48))
        self.Version:SetText(ver and ver ~= "" and (UI:Text("LID_VERSION") .. " " .. tostring(ver)) or "")

        local notes = D4.GetAddonMeta and D4:GetAddonMeta("Notes") or nil
        if (notes == nil or notes == "") and ST.FindCatalogEntry then
            local entry = ST.FindCatalogEntry(AddonName)
            notes = entry and entry.desc or ""
        end

        self.Notes:SetWidth(innerW)
        self.Notes:SetText(notes or "")
        local notesH = (notes and notes ~= "") and (math.max(14, self.Notes.GetStringHeight and self.Notes:GetStringHeight() or 14) + 14) or 4
        local y = 52 + notesH

        self.CmdHeader:ClearAllPoints()
        self.CmdHeader:SetPoint("TOPLEFT", self.content, "TOPLEFT", 8, -y)
        self.CmdHeader:SetWidth(innerW)
        self.CmdHeader:SetText(UI:Text("LID_COMMANDS"))
        y = y + 18

        self.CmdHint:ClearAllPoints()
        self.CmdHint:SetPoint("TOPLEFT", self.content, "TOPLEFT", 8, -y)
        self.CmdHint:SetWidth(innerW)
        self.CmdHint:SetText(UI:Text("LID_COMMANDSHINT"))
        local hintH = math.max(12, self.CmdHint.GetStringHeight and self.CmdHint:GetStringHeight() or 12)
        y = y + hintH + 8

        local slashList = D4.GetUserSlashCommands and D4:GetUserSlashCommands(AddonName) or {}
        if #slashList == 0 then
            self.NoCmds:ClearAllPoints()
            self.NoCmds:SetPoint("TOPLEFT", self.content, "TOPLEFT", 8, -y)
            self.NoCmds:SetWidth(innerW)
            self.NoCmds:SetText(UI:Text("LID_NOCOMMANDS"))
            self.NoCmds:Show()
            y = y + 22
        else
            self.NoCmds:Hide()
            for i, item in ipairs(slashList) do
                local row = GetCmdRow(i)
                row.Cmd:SetText(item.cmd)
                row.Desc:SetText(item.desc and UI:Text(item.desc) or "")
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", self.content, "TOPLEFT", 8, -y)
                row:SetWidth(innerW)
                row:Show()
                y = y + 25
            end
        end

        for i = #slashList + 1, #self.cmdRows do
            self.cmdRows[i]:Hide()
        end

        y = y + 12
        self.MinimapHeader:ClearAllPoints()
        self.MinimapHeader:SetPoint("TOPLEFT", self.content, "TOPLEFT", 8, -y)
        self.MinimapHeader:SetWidth(innerW)
        self.MinimapHeader:SetText(UI:Text("LID_MINIMAPHELP"))
        y = y + 18

        self.MinimapText:ClearAllPoints()
        self.MinimapText:SetPoint("TOPLEFT", self.content, "TOPLEFT", 8, -y)
        self.MinimapText:SetWidth(innerW)
        self.MinimapText:SetText(UI:Text("LID_MINIMAPHELPTEXT"))
        local mmH = math.max(24, self.MinimapText.GetStringHeight and self.MinimapText:GetStringHeight() or 24)
        y = y + mmH + 12

        self.content:SetHeight(math.max(1, y))
        if self.scrollBox and self.scrollBox.FullUpdate and ScrollBoxConstants then
            self.scrollBox:FullUpdate(ScrollBoxConstants.UpdateImmediately)
        end
    end

    function panel:Layout()
        self:Refresh()
    end

    panel:SetScript("OnSizeChanged", function(sel)
        if sel:IsShown() then sel:Layout() end
    end)

    return panel
end

local function LayoutButtonRow(container, buttons, maxWidth)
    local x = 0
    local y = 0
    local rowH = 22
    local gapX = 6
    local gapY = 4
    local anyShown = false
    for _, btn in ipairs(buttons) do
        if btn and btn:IsShown() then
            anyShown = true
            local w = btn:GetWidth() or 70
            if x > 0 and x + w > maxWidth then
                x = 0
                y = y + rowH + gapY
            end

            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", container, "TOPLEFT", x, -y)
            x = x + w + gapX
        end
    end

    local totalH = anyShown and (y + rowH + 2) or 0
    container:SetHeight(math.max(1, totalH))

    return totalH
end

Builders.diagnostics = function(win)
    local winName = D4:GetName(win, true)
    local panelName = winName ~= "" and (winName .. "DiagTabPanel") or "D4UIDiagTab"
    local panel = CreateFrame("Frame", panelName, win)
    panel:Hide()
    panel.errorRows = {}

    local scrollFrame, content, scrollBox, scrollBar = ST.CreatePanelScroll(panel, panelName)
    scrollFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 4, -4)
    scrollFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", scrollBox and -24 or -28, scrollBox and 6 or 22)
    panel.scrollFrame = scrollFrame
    panel.content = content
    panel.scrollBox = scrollBox
    panel.scrollBar = scrollBar

    panel.PerfHeader = CreateSectionHeader(content, "")
    panel.PerfStats = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    panel.PerfStats:SetJustifyH("LEFT")
    panel.PerfStats:SetTextColor(0.85, 0.85, 0.85)
    if panel.PerfStats.SetWordWrap then panel.PerfStats:SetWordWrap(true) end

    panel.BtnRow = CreateFrame("Frame", nil, content)
    panel.BtnRow:SetHeight(24)

    panel.OpenProfBtn = D4:CreateButton(panelName .. "OpenProf", panel.BtnRow)
    panel.OpenProfBtn:SetSize(108, 22)
    panel.OpenProfBtn:SetPoint("LEFT", panel.BtnRow, "LEFT", 0, 0)
    panel.OpenProfBtn:SetScript("OnClick", function()
        if D4.ToggleProfiler then D4:ToggleProfiler() end
    end)

    panel.StartStopBtn = D4:CreateButton(panelName .. "StartStop", panel.BtnRow)
    panel.StartStopBtn:SetSize(74, 22)
    panel.StartStopBtn:SetPoint("LEFT", panel.OpenProfBtn, "RIGHT", 6, 0)
    panel.StartStopBtn:SetScript("OnClick", function()
        local preg = _G["D4ProfilerRegistry"]
        local pinfo = type(preg) == "table" and AddonName and preg[AddonName] or nil
        local active = pinfo and type(pinfo.IsActive) == "function" and pinfo.IsActive() == true
        if active then
            if D4.StopProfiler then D4:StopProfiler() end
        else
            if D4.StartProfiler then D4:StartProfiler() end
        end

        panel:Refresh()
    end)

    panel.ReportBtn = D4:CreateButton(panelName .. "Report", panel.BtnRow)
    panel.ReportBtn:SetSize(74, 22)
    panel.ReportBtn:SetPoint("LEFT", panel.StartStopBtn, "RIGHT", 6, 0)
    panel.ReportBtn:SetScript("OnClick", function()
        if D4.ShowProfilerReport then D4:ShowProfilerReport() end
    end)

    panel.ErrHeader = CreateSectionHeader(content, "")
    panel.ErrBtnRow = CreateFrame("Frame", nil, content)
    panel.ErrBtnRow:SetHeight(24)

    panel.CopyAllBtn = D4:CreateButton(panelName .. "CopyAll", panel.ErrBtnRow)
    panel.CopyAllBtn:SetSize(84, 22)
    panel.CopyAllBtn:SetPoint("LEFT", panel.ErrBtnRow, "LEFT", 0, 0)

    panel.ClearBtn = D4:CreateButton(panelName .. "Clear", panel.ErrBtnRow)
    panel.ClearBtn:SetSize(64, 22)
    panel.ClearBtn:SetPoint("LEFT", panel.CopyAllBtn, "RIGHT", 6, 0)

    panel.AllBugsBtn = D4:CreateButton(panelName .. "AllBugs", panel.ErrBtnRow)
    panel.AllBugsBtn:SetSize(134, 22)
    panel.AllBugsBtn:SetPoint("LEFT", panel.ClearBtn, "RIGHT", 6, 0)
    panel.AllBugsBtn:SetScript("OnClick", function()
        if D4.OpenErrorsWindow then D4:OpenErrorsWindow() end
    end)

    panel.EmptyErr = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    panel.EmptyErr:SetJustifyH("LEFT")
    panel.EmptyErr:SetTextColor(0.35, 0.9, 0.45)

    panel.CopyFrame = CreateFrame("Frame", nil, content)
    panel.CopyFrame:SetHeight(96)
    if panel.CopyFrame.SetClipsChildren then panel.CopyFrame:SetClipsChildren(true) end
    panel.CopyFrame:Hide()
    panel.CopyFrame.Bg = panel.CopyFrame:CreateTexture(nil, "BACKGROUND")
    panel.CopyFrame.Bg:SetAllPoints(panel.CopyFrame)
    UI:SetSolidColor(panel.CopyFrame.Bg, 0, 0, 0, 0.45)
    panel.CopyFrame.Hint = panel.CopyFrame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.CopyFrame.Hint:SetPoint("TOPLEFT", panel.CopyFrame, "TOPLEFT", 6, -4)
    panel.CopyFrame.CloseBtn = D4:CreateButton(nil, panel.CopyFrame)
    panel.CopyFrame.CloseBtn:SetSize(56, 18)
    panel.CopyFrame.CloseBtn:SetPoint("TOPRIGHT", panel.CopyFrame, "TOPRIGHT", -4, -2)
    panel.CopyFrame.CloseBtn:SetScript("OnClick", function()
        panel.copyReportText = nil
        panel:Refresh()
    end)

    panel.CopyScroll = CreateFrame("ScrollFrame", panelName .. "CopyScroll", panel.CopyFrame)
    panel.CopyScroll:SetPoint("TOPLEFT", panel.CopyFrame, "TOPLEFT", 6, -22)
    panel.CopyScroll:SetPoint("BOTTOMRIGHT", panel.CopyFrame, "BOTTOMRIGHT", -6, 4)
    if panel.CopyScroll.SetClipsChildren then panel.CopyScroll:SetClipsChildren(true) end
    panel.CopyScroll:EnableMouseWheel(true)
    panel.CopyScroll:SetScript("OnMouseWheel", function(sel, delta)
        local cur = sel:GetVerticalScroll() or 0
        local maxScroll = sel:GetVerticalScrollRange() or 0
        sel:SetVerticalScroll(math.max(0, math.min(maxScroll, cur - delta * 24)))
    end)

    panel.CopyBox = CreateFrame("EditBox", panelName .. "CopyBox", panel.CopyScroll)
    panel.CopyBox:SetMultiLine(true)
    panel.CopyBox:SetFontObject("GameFontHighlightSmall")
    panel.CopyBox:SetAutoFocus(false)
    panel.CopyBox:SetWidth(240)
    ST.BindCopyBox(panel.CopyBox, function() return panel.copyReportText or "" end)
    panel.CopyScroll:SetScrollChild(panel.CopyBox)

    local function ShowCopyText(text)
        panel.copyReportText = text
        panel:Refresh(true)
        panel.CopyBox:SetFocus()
        panel.CopyBox:HighlightText()
    end

    panel.CopyAllBtn:SetScript("OnClick", function()
        local reg = _G["D4ErrorsRegistry"]
        if type(reg) ~= "table" or type(reg.byAddon) ~= "table" or type(reg.FormatErrorReport) ~= "function" then return end
        local bucket = reg.byAddon[AddonName] or {}
        if #bucket == 0 then return end
        local parts = {}
        for _, entry in ipairs(bucket) do
            tinsert(parts, reg.FormatErrorReport(entry, false))
        end

        ShowCopyText(table.concat(parts, "\n\n---\n\n"))
    end)

    panel.ClearBtn:SetScript("OnClick", function()
        local reg = _G["D4ErrorsRegistry"]
        if type(reg) == "table" and type(reg.ClearLocalErrors) == "function" then
            reg.ClearLocalErrors(AddonName)
        end

        panel.copyReportText = nil
        panel:Refresh()
        win:LayoutSideTabs()
    end)

    local function GetErrorRow(i)
        local row = panel.errorRows[i]
        if row then return row end
        row = CreateFrame("Frame", nil, content)
        row:SetHeight(42)
        row.Bg = row:CreateTexture(nil, "BACKGROUND")
        row.Bg:SetAllPoints(row)
        row.CopyBtn = D4:CreateButton(nil, row)
        row.CopyBtn:SetSize(64, 20)
        row.CopyBtn:SetPoint("RIGHT", row, "RIGHT", -6, 0)
        row.Msg = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.Msg:SetPoint("TOPLEFT", row, "TOPLEFT", 6, -5)
        row.Msg:SetPoint("RIGHT", row.CopyBtn, "LEFT", -8, 0)
        row.Msg:SetJustifyH("LEFT")
        row.Msg:SetWordWrap(false)
        row.Meta = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        row.Meta:SetPoint("TOPLEFT", row.Msg, "BOTTOMLEFT", 0, -3)
        row.Meta:SetPoint("RIGHT", row.CopyBtn, "LEFT", -8, 0)
        row.Meta:SetJustifyH("LEFT")
        row.CopyBtn:SetScript("OnClick", function()
            local reg = _G["D4ErrorsRegistry"]
            if row.entry and type(reg) == "table" and type(reg.FormatErrorReport) == "function" then
                ShowCopyText(reg.FormatErrorReport(row.entry, false))
            end
        end)

        panel.errorRows[i] = row

        return row
    end

    function panel:Refresh(skipMemScan)
        local width = GetPanelWidth(self, win, 38)
        self.content:SetWidth(width)
        local innerW = math.max(160, width - 16)
        local y = 8

        self.PerfHeader:ClearAllPoints()
        self.PerfHeader:SetPoint("TOPLEFT", self.content, "TOPLEFT", 8, -y)
        self.PerfHeader:SetWidth(innerW)
        self.PerfHeader:SetText(UI:Text("LID_PERFORMANCE"))
        y = y + 18

        local statParts = {}
        if UpdateAddOnMemoryUsage and GetAddOnMemoryUsage and type(AddonName) == "string" then
            local now = GetTime and GetTime() or 0
            if not skipMemScan and (self.lastMemScan == nil or now - self.lastMemScan >= 2.0) then
                pcall(UpdateAddOnMemoryUsage)
                local ok, mem = pcall(GetAddOnMemoryUsage, AddonName)
                if ok and type(mem) == "number" then self.cachedMem = mem end
                self.lastMemScan = now
            end

            if type(self.cachedMem) == "number" then
                tinsert(statParts, UI:Text("LID_MEMORY") .. ": " .. FormatMemory(self.cachedMem))
            end
        end

        if C_AddOnProfiler and C_AddOnProfiler.GetAddOnMetric and Enum and Enum.AddOnProfilerMetric and type(AddonName) == "string" then
            local okA, avg = pcall(C_AddOnProfiler.GetAddOnMetric, AddonName, Enum.AddOnProfilerMetric.SessionAverageTime)
            if okA and type(avg) == "number" then
                tinsert(statParts, UI:Text("LID_CPUAVG") .. ": " .. FormatMs(avg))
            end

            local okR, recent = pcall(C_AddOnProfiler.GetAddOnMetric, AddonName, Enum.AddOnProfilerMetric.RecentAverageTime)
            if okR and type(recent) == "number" then
                tinsert(statParts, UI:Text("LID_CPURECENT") .. ": " .. FormatMs(recent))
            end
        end

        if #statParts == 0 then tinsert(statParts, UI:Text("LID_MEMORY") .. ": -") end
        self.PerfStats:ClearAllPoints()
        self.PerfStats:SetPoint("TOPLEFT", self.content, "TOPLEFT", 8, -y)
        self.PerfStats:SetWidth(innerW)
        self.PerfStats:SetText(table.concat(statParts, "   |   "))
        local perfH = math.max(14, self.PerfStats.GetStringHeight and self.PerfStats:GetStringHeight() or 14)
        y = y + perfH + 8

        local preg = _G["D4ProfilerRegistry"]
        local pinfo = type(preg) == "table" and AddonName and preg[AddonName] or nil
        local hasProf = pinfo ~= nil or D4.ToggleProfiler ~= nil
        local profActive = pinfo and type(pinfo.IsActive) == "function" and pinfo.IsActive() == true
        self.OpenProfBtn:SetText(UI:Text("LID_OPENPROFILER"))
        FitButtonWidth(self.OpenProfBtn, 96)
        self.StartStopBtn:SetText(UI:Text(profActive and "LID_STOP" or "LID_START"))
        FitButtonWidth(self.StartStopBtn, 68)
        self.ReportBtn:SetText(UI:Text("LID_REPORT"))
        FitButtonWidth(self.ReportBtn, 68)
        self.BtnRow:ClearAllPoints()
        self.BtnRow:SetPoint("TOPLEFT", self.content, "TOPLEFT", 8, -y)
        self.BtnRow:SetWidth(innerW)
        self.BtnRow:SetShown(hasProf)
        if hasProf then
            local btnRowH = LayoutButtonRow(self.BtnRow, { self.OpenProfBtn, self.StartStopBtn, self.ReportBtn }, innerW)
            y = y + btnRowH + 8
        end

        y = y + 8
        local reg = _G["D4ErrorsRegistry"]
        local bucket = type(reg) == "table" and type(reg.byAddon) == "table" and AddonName and reg.byAddon[AddonName] or {}
        local errTitle = UI:Text("LID_D4ERR_TITLE")
        if #bucket > 0 then errTitle = errTitle .. " (" .. tostring(#bucket) .. ")" end
        self.ErrHeader:ClearAllPoints()
        self.ErrHeader:SetPoint("TOPLEFT", self.content, "TOPLEFT", 8, -y)
        self.ErrHeader:SetWidth(innerW)
        self.ErrHeader:SetText(errTitle)
        y = y + 18

        self.CopyAllBtn:SetText(UI:Text("LID_D4ERR_ALLCOPY"))
        FitButtonWidth(self.CopyAllBtn, 80)
        self.ClearBtn:SetText(UI:Text("LID_D4ERR_CLEAR"))
        FitButtonWidth(self.ClearBtn, 60)
        self.AllBugsBtn:SetText(UI:Text("LID_ALLERRORS"))
        FitButtonWidth(self.AllBugsBtn, 124)
        self.CopyAllBtn:SetShown(#bucket > 0)
        self.ClearBtn:SetShown(#bucket > 0)
        self.ErrBtnRow:ClearAllPoints()
        self.ErrBtnRow:SetPoint("TOPLEFT", self.content, "TOPLEFT", 8, -y)
        self.ErrBtnRow:SetWidth(innerW)
        local errBtnH = LayoutButtonRow(self.ErrBtnRow, { self.CopyAllBtn, self.ClearBtn, self.AllBugsBtn }, innerW)
        y = y + errBtnH + 8

        if self.copyReportText and self.copyReportText ~= "" then
            self.CopyFrame.Hint:SetText(UI:Text("LID_D4ERR_COPYHINT"))
            self.CopyFrame.CloseBtn:SetText(UI:Text("LID_D4ERR_CLOSE"))
            FitButtonWidth(self.CopyFrame.CloseBtn, 54, 18)
            self.CopyFrame:ClearAllPoints()
            self.CopyFrame:SetPoint("TOPLEFT", self.content, "TOPLEFT", 8, -y)
            self.CopyFrame:SetWidth(innerW)
            self.CopyBox:SetWidth(math.max(120, innerW - 16))
            self.CopyBox:SetText(self.copyReportText)
            if self.CopyScroll.UpdateScrollChildRect then self.CopyScroll:UpdateScrollChildRect() end
            self.CopyScroll:SetVerticalScroll(0)
            self.CopyFrame:Show()
            y = y + 102
        else
            self.CopyFrame:Hide()
        end

        if #bucket == 0 then
            self.EmptyErr:ClearAllPoints()
            self.EmptyErr:SetPoint("TOPLEFT", self.content, "TOPLEFT", 8, -y)
            self.EmptyErr:SetWidth(innerW)
            self.EmptyErr:SetText(UI:Text("LID_D4ERR_EMPTY"))
            self.EmptyErr:Show()
            y = y + 22
        else
            self.EmptyErr:Hide()
            local copyText = UI:Text("LID_D4ERR_COPY")
            for i, entry in ipairs(bucket) do
                local row = GetErrorRow(i)
                row.entry = entry
                row.CopyBtn:SetText(copyText)
                FitButtonWidth(row.CopyBtn, 60, 18)
                row.Msg:SetText(tostring(entry.msg or ""))
                local meta = tostring(entry.count or 1) .. "x  |  #" .. tostring(entry.hash or "?")
                if reg and type(reg.FormatEntryTimeRange) == "function" then
                    local tstr = reg.FormatEntryTimeRange(entry, false)
                    if tstr and tstr ~= "" then meta = meta .. "  |  " .. tstr end
                end

                row.Meta:SetText(meta)
                UI:SetSolidColor(row.Bg, i % 2 == 1 and 1 or 0, i % 2 == 1 and 1 or 0, i % 2 == 1 and 1 or 0, i % 2 == 1 and 0.03 or 0.14)
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", self.content, "TOPLEFT", 8, -y)
                row:SetWidth(innerW)
                row:Show()
                y = y + 46
            end
        end

        for i = #bucket + 1, #self.errorRows do
            self.errorRows[i]:Hide()
        end

        self.content:SetHeight(math.max(1, y + 8))
        if self.scrollBox and self.scrollBox.FullUpdate and ScrollBoxConstants then
            self.scrollBox:FullUpdate(ScrollBoxConstants.UpdateImmediately)
        end
    end

    function panel:Layout()
        self:Refresh(true)
    end

    panel:SetScript("OnSizeChanged", function(sel)
        if sel:IsShown() then sel:Layout() end
    end)

    return panel
end

Builders.discord = function(win)
    local winName = D4:GetName(win, true)
    local panelName = winName ~= "" and (winName .. "DiscordTabPanel") or "D4UIDiscordTab"
    local panel = CreateFrame("Frame", panelName, win)
    panel:Hide()
    panel.extraRows = {}

    local scrollFrame, content, scrollBox, scrollBar = ST.CreatePanelScroll(panel, panelName)
    scrollFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 4, -4)
    scrollFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", scrollBox and -24 or -28, scrollBox and 6 or 22)
    panel.scrollFrame = scrollFrame
    panel.content = content
    panel.scrollBox = scrollBox
    panel.scrollBar = scrollBar

    panel.Icon = content:CreateTexture(nil, "ARTWORK")
    panel.Icon:SetSize(44, 44)
    panel.Icon:SetPoint("TOP", content, "TOP", 0, -14)
    panel.Icon:SetTexture(ST.DISCORD_ICON)
    panel.Icon:SetTexCoord(0.04, 0.96, 0.04, 0.96)

    panel.Title = content:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    panel.Title:SetPoint("TOP", panel.Icon, "BOTTOM", 0, -8)
    panel.Title:SetJustifyH("CENTER")

    panel.Desc = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    panel.Desc:SetPoint("TOP", panel.Title, "BOTTOM", 0, -6)
    panel.Desc:SetJustifyH("CENTER")
    panel.Desc:SetTextColor(0.82, 0.82, 0.82)
    if panel.Desc.SetWordWrap then panel.Desc:SetWordWrap(true) end

    panel.LinkRow = CreateFrame("Frame", nil, content)
    panel.LinkRow:SetPoint("TOP", panel.Desc, "BOTTOM", 0, -12)
    panel.LinkRow:SetHeight(24)

    local boxName = panelName .. "EditBox"
    local box = CreateFrame("EditBox", boxName, panel.LinkRow, "InputBoxTemplate")
    box:SetPoint("LEFT", panel.LinkRow, "LEFT", 6, 0)
    box:SetHeight(22)
    ST.BindCopyBox(box, function() return ST.GetWindowDiscordUrl(win) end)
    panel.Box = box

    local selectBtn = D4:CreateButton(panelName .. "Select", panel.LinkRow)
    selectBtn:SetSize(78, 22)
    selectBtn:SetPoint("RIGHT", panel.LinkRow, "RIGHT", 0, 0)
    selectBtn:SetScript("OnClick", function()
        local url = ST.GetWindowDiscordUrl(win)
        box:SetText(url)
        box:SetFocus()
        box:HighlightText()
    end)

    box:SetPoint("RIGHT", selectBtn, "LEFT", -8, 0)
    panel.SelectButton = selectBtn

    panel.Hint = content:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.Hint:SetPoint("TOP", panel.LinkRow, "BOTTOM", 0, -6)
    panel.Hint:SetJustifyH("CENTER")
    if panel.Hint.SetWordWrap then panel.Hint:SetWordWrap(true) end

    panel.LinksHeader = CreateSectionHeader(content, "")

    local function BuildLinkDefs()
        local list = {}
        local cfUrl = ST.GetEntryCurseForgeUrl(AddonName)
        if cfUrl then tinsert(list, { label = "CurseForge", url = cfUrl }) end
        local wagoUrl = ST.GetEntryWagoUrl(AddonName)
        if wagoUrl then tinsert(list, { label = "Wago Addons", url = wagoUrl }) end
        local gitUrl = ST.GetEntryGitHubUrl(AddonName)
        if gitUrl then tinsert(list, { label = "GitHub", url = gitUrl }) end
        if type(win.supportLinks) == "table" then
            for _, item in ipairs(win.supportLinks) do
                if type(item) == "table" and type(item.url) == "string" and item.url ~= "" then
                    tinsert(list, { label = UI:Text(item.label or "Link"), url = item.url })
                end
            end
        end

        return list
    end

    function panel:Refresh()
        local url = ST.GetWindowDiscordUrl(win)
        local addonLabel = type(AddonName) == "string" and AddonName ~= "" and AddonName or ""
        local heading = addonLabel ~= "" and (addonLabel .. " " .. UI:Text("LID_DISCORD")) or UI:Text("LID_DISCORD")
        self.Title:SetText(heading)
        self.Desc:SetText(UI:Text("LID_DISCORDDESC"))
        self.SelectButton:SetText(UI:Text("LID_SELECT"))
        FitButtonWidth(self.SelectButton, 74)
        self.Hint:SetText(UI:Text("LID_DISCORDCOPYHINT"))
        self.Box:SetText(url)
        if self.Box.SetCursorPosition then self.Box:SetCursorPosition(0) end
        self:Layout()
    end

    function panel:Layout()
        local width = GetPanelWidth(self, win, 38)
        self.content:SetWidth(width)
        local innerW = math.max(200, width - 24)
        local rowWidth = math.min(360, innerW)
        self.Title:SetWidth(innerW)
        self.Desc:SetWidth(math.min(380, innerW))
        self.LinkRow:SetWidth(rowWidth)
        self.Hint:SetWidth(math.min(380, innerW))

        local descH = math.max(14, self.Desc.GetStringHeight and self.Desc:GetStringHeight() or 28)
        local hintH = math.max(12, self.Hint.GetStringHeight and self.Hint:GetStringHeight() or 14)
        local y = 14 + 44 + 8 + 18 + 6 + descH + 12 + 24 + 6 + hintH + 16

        local linkDefs = BuildLinkDefs()
        self.LinksHeader:SetShown(#linkDefs > 0)
        if #linkDefs > 0 then
            self.LinksHeader:ClearAllPoints()
            self.LinksHeader:SetPoint("TOPLEFT", self.content, "TOPLEFT", 12, -y)
            self.LinksHeader:SetWidth(innerW)
            self.LinksHeader:SetText(UI:Text("LID_PROJECTLINKS"))
            y = y + 20

            local selectLabel = UI:Text("LID_SELECT")
            for i, def in ipairs(linkDefs) do
                local row = self.extraRows[i]
                if row == nil then
                    row = CreateLinkRow(self.content, panelName .. "Link" .. i, function()
                        local cur = self.extraRows[i]

                        return cur and cur.url or ""
                    end)

                    self.extraRows[i] = row
                end

                row.url = def.url
                row.Label:SetText(def.label)
                row.SelectBtn:SetText(selectLabel)
                FitButtonWidth(row.SelectBtn, 70)
                row.Box:SetText(def.url)
                if row.Box.SetCursorPosition then row.Box:SetCursorPosition(0) end
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", self.content, "TOPLEFT", 12, -y)
                row:SetWidth(innerW)
                row:Show()
                y = y + 46
            end
        end

        for i = #linkDefs + 1, #self.extraRows do
            self.extraRows[i]:Hide()
        end

        self.content:SetHeight(math.max(1, y + 8))
        if self.scrollBox and self.scrollBox.FullUpdate and ScrollBoxConstants then
            self.scrollBox:FullUpdate(ScrollBoxConstants.UpdateImmediately)
        end
    end

    panel:SetScript("OnSizeChanged", function(sel)
        if sel:IsShown() then sel:Layout() end
    end)

    return panel
end

local function CreateAddonRow(panel, index)
    local row = CreateFrame("Button", nil, panel.content)
    row:SetHeight(ADDON_ROW_HEIGHT)

    row.Bg = row:CreateTexture(nil, "BACKGROUND")
    row.Bg:SetAllPoints(row)

    row.Highlight = row:CreateTexture(nil, "HIGHLIGHT")
    row.Highlight:SetAllPoints(row)
    UI:SetSolidColor(row.Highlight, 1, 1, 1, 0.08)

    row.Border = row:CreateTexture(nil, "BORDER")
    row.Border:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
    row.Border:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
    row.Border:SetHeight(1)
    UI:SetSolidColor(row.Border, 1, 1, 1, 0.06)

    row.Icon = row:CreateTexture(nil, "ARTWORK")
    row.Icon:SetSize(32, 32)
    row.Icon:SetPoint("LEFT", row, "LEFT", 8, 0)
    row.Icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)

    row.ActionBtn = D4:CreateButton(nil, row)
    row.ActionBtn:SetSize(76, 22)
    row.ActionBtn:SetPoint("RIGHT", row, "RIGHT", -8, 0)

    row.Name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.Name:SetPoint("TOPLEFT", row.Icon, "TOPRIGHT", 10, 0)
    row.Name:SetJustifyH("LEFT")
    row.Name:SetWordWrap(false)

    row.Badge = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.Badge:SetPoint("LEFT", row.Name, "RIGHT", 6, 0)
    row.Badge:SetJustifyH("LEFT")
    row.Badge:SetWordWrap(false)
    row.Badge:SetTextColor(0.35, 0.9, 0.45)

    row.Desc = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.Desc:SetPoint("TOPLEFT", row.Name, "BOTTOMLEFT", 0, -2)
    row.Desc:SetJustifyH("LEFT")
    row.Desc:SetJustifyV("TOP")
    row.Desc:SetTextColor(0.78, 0.78, 0.78)
    if row.Desc.SetWordWrap then row.Desc:SetWordWrap(true) end
    if row.Desc.SetMaxLines then row.Desc:SetMaxLines(2) end

    row:SetScript("OnClick", function(sel)
        if sel.entry then panel:SelectEntry(sel.entry, "cf", true) end
    end)

    row.ActionBtn:SetScript("OnClick", function()
        if row.opener then
            row.opener()
        elseif row.entry then
            panel:SelectEntry(row.entry, "cf", true)
        end
    end)

    row:SetScript("OnEnter", function(sel)
        local entry = sel.entry
        if GameTooltip == nil or entry == nil then return end
        GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
        GameTooltip:SetText(entry.name, 1, 0.82, 0)
        if sel.installed then GameTooltip:AddLine(UI:Text("LID_INSTALLED"), 0.35, 0.9, 0.45) end
        if entry.desc and entry.desc ~= "" then GameTooltip:AddLine(entry.desc, 1, 1, 1, true) end
        GameTooltip:AddLine(" ", 1, 1, 1)
        GameTooltip:AddLine(UI:Text("LID_COPYLINKHINT"), 0.65, 0.78, 1, true)
        GameTooltip:Show()
    end)

    row:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)

    panel.rows[index] = row

    return row
end

Builders.addons = function(win)
    local winName = D4:GetName(win, true)
    local panelName = winName ~= "" and (winName .. "AddonsTabPanel") or "D4UIAddonsTab"
    local panel = CreateFrame("Frame", panelName, win)
    panel:Hide()
    panel.rows = {}
    panel.query = ""
    panel.selectedEntry = nil
    panel.linkMode = "cf"

    local topBar = CreateFrame("Frame", nil, panel)
    topBar:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -4)
    topBar:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -6, -4)
    topBar:SetHeight(24)
    panel.topBar = topBar

    local countText = topBar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    countText:SetPoint("RIGHT", topBar, "RIGHT", -2, 0)
    countText:SetJustifyH("RIGHT")
    panel.countText = countText

    local search = CreateFrame("EditBox", panelName .. "Search", topBar, "InputBoxTemplate")
    search:SetPoint("LEFT", topBar, "LEFT", 6, 0)
    search:SetPoint("RIGHT", countText, "LEFT", -12, 0)
    search:SetHeight(22)
    search:SetAutoFocus(false)
    search.Hint = search:CreateFontString(nil, "ARTWORK", "GameFontDisable")
    search.Hint:SetPoint("LEFT", search, "LEFT", 4, 0)
    search:SetScript("OnTextChanged", function(sel)
        local text = sel:GetText() or ""
        sel.Hint:SetShown(text == "")
        panel.query = string.lower(strtrim and strtrim(text) or text)
        panel:Refresh()
    end)

    search:SetScript("OnEscapePressed", function(sel)
        if sel:GetText() ~= "" then
            sel:SetText("")
        else
            sel:ClearFocus()
        end
    end)

    search:SetScript("OnEnterPressed", function(sel) sel:ClearFocus() end)
    panel.search = search

    local bottomBar = CreateFrame("Frame", nil, panel)
    bottomBar:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 6, 2)
    bottomBar:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -GRIP_MARGIN, 2)
    bottomBar:SetHeight(26)
    panel.bottomBar = bottomBar

    local hintText = bottomBar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hintText:SetPoint("LEFT", bottomBar, "LEFT", 4, 0)
    hintText:SetPoint("RIGHT", bottomBar, "RIGHT", -4, 0)
    hintText:SetJustifyH("LEFT")
    hintText:SetWordWrap(false)
    panel.hintText = hintText

    local function GetSelectedUrl()
        local entry = panel.selectedEntry
        if entry == nil then return "" end
        if panel.linkMode == "wago" then return ST.GetEntryWagoUrl(entry) or ST.GetEntryCurseForgeUrl(entry) or "" end
        if panel.linkMode == "discord" then return ST.GetEntryDiscordUrl(entry.name) or "" end

        return ST.GetEntryCurseForgeUrl(entry) or ST.GetEntryDiscordUrl(entry.name) or ""
    end

    local modeBtns = {}
    local modeDefs = {
        { id = "discord", label = "Discord", width = 54 },
        { id = "wago", label = "Wago", width = 44 },
        { id = "cf", label = "CF", width = 32 },
    }

    local prevBtn = nil
    for _, def in ipairs(modeDefs) do
        local btn = D4:CreateButton(nil, bottomBar)
        btn:SetSize(def.width, 20)
        btn:SetText(def.label)
        if prevBtn == nil then
            btn:SetPoint("RIGHT", bottomBar, "RIGHT", -2, 0)
        else
            btn:SetPoint("RIGHT", prevBtn, "LEFT", -3, 0)
        end

        btn:Hide()
        btn:SetScript("OnClick", function()
            if panel.selectedEntry then panel:SelectEntry(panel.selectedEntry, def.id, true) end
        end)

        modeBtns[def.id] = btn
        prevBtn = btn
    end

    panel.modeBtns = modeBtns

    local selectedLabel = bottomBar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    selectedLabel:SetPoint("LEFT", bottomBar, "LEFT", 4, 0)
    selectedLabel:SetJustifyH("LEFT")
    selectedLabel:SetWordWrap(false)
    selectedLabel:Hide()
    panel.selectedLabel = selectedLabel

    local linkBox = CreateFrame("EditBox", panelName .. "LinkBox", bottomBar, "InputBoxTemplate")
    linkBox:SetPoint("LEFT", selectedLabel, "RIGHT", 10, 0)
    linkBox:SetPoint("RIGHT", prevBtn, "LEFT", -8, 0)
    linkBox:SetHeight(20)
    linkBox:Hide()
    ST.BindCopyBox(linkBox, GetSelectedUrl)
    panel.linkBox = linkBox

    local scrollFrame, content, scrollBox, scrollBar = ST.CreatePanelScroll(panel, panelName)
    scrollFrame:SetPoint("TOPLEFT", topBar, "BOTTOMLEFT", 0, -6)
    scrollFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", scrollBox and -24 or -28, 34)
    panel.scrollFrame = scrollFrame
    panel.content = content
    panel.scrollBox = scrollBox
    panel.scrollBar = scrollBar

    panel.emptyText = content:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    panel.emptyText:SetPoint("TOP", content, "TOP", 0, -24)
    panel.emptyText:SetJustifyH("CENTER")
    panel.emptyText:Hide()

    function panel:LayoutBottomBar()
        if self.selectedEntry == nil then return end
        local barW = GetPanelWidth(self, win, 12 + GRIP_MARGIN)
        self.linkBox:ClearAllPoints()
        if barW < 360 then
            self.selectedLabel:Hide()
            self.linkBox:SetPoint("LEFT", self.bottomBar, "LEFT", 6, 0)
        else
            local maxLabelW = math.max(48, math.min(100, barW - 260))
            self.selectedLabel:SetWidth(maxLabelW)
            self.selectedLabel:Show()
            self.linkBox:SetPoint("LEFT", self.selectedLabel, "RIGHT", 8, 0)
        end

        self.linkBox:SetPoint("RIGHT", prevBtn, "LEFT", -8, 0)
    end

    function panel:SelectEntry(entry, mode, focusBox)
        self.selectedEntry = entry
        if mode then self.linkMode = mode end
        if entry == nil then
            self.hintText:Show()
            self.selectedLabel:Hide()
            self.linkBox:Hide()
            for _, btn in pairs(self.modeBtns) do
                btn:Hide()
            end
        else
            local url = GetSelectedUrl()
            self.hintText:Hide()
            self.selectedLabel:SetText(entry.name)
            self.linkBox:SetText(url)
            self.linkBox:Show()
            for id, btn in pairs(self.modeBtns) do
                btn:Show()
                if btn.SetEnabled then btn:SetEnabled(id ~= self.linkMode) end
            end

            self:LayoutBottomBar()
            if focusBox then
                self.linkBox:SetFocus()
                self.linkBox:HighlightText()
            elseif self.linkBox.SetCursorPosition then
                self.linkBox:SetCursorPosition(0)
            end
        end

        self:UpdateRowHighlight()
    end

    function panel:UpdateRowHighlight()
        for i = 1, self.visibleCount or 0 do
            local row = self.rows[i]
            if row and row.Bg then
                if row.entry == self.selectedEntry then
                    UI:SetSolidColor(row.Bg, 1, 0.82, 0, 0.16)
                elseif i % 2 == 1 then
                    UI:SetSolidColor(row.Bg, 1, 1, 1, 0.03)
                else
                    UI:SetSolidColor(row.Bg, 0, 0, 0, 0.14)
                end
            end
        end
    end

    function panel:Refresh()
        self.search.Hint:SetText(UI:Text("LID_SEARCH"))
        self.hintText:SetText(UI:Text("LID_COPYLINKHINT"))
        self.emptyText:SetText(UI:Text("LID_NOADDONSFOUND"))
        local catalog = ST.GetCatalog()
        local ownLower = type(AddonName) == "string" and string.lower(AddonName) or ""
        local query = self.query or ""
        local totalCount = 0
        local installedCount = 0
        local shown = {}

        for _, entry in ipairs(catalog) do
            if string.lower(entry.name) ~= ownLower and ST.IsEntryCompatible(entry) then
                totalCount = totalCount + 1
                local installed, loaded = ST.GetAddonState(entry.name)
                if installed then installedCount = installedCount + 1 end
                local matched = query == ""
                if not matched then
                    if string.find(string.lower(entry.name), query, 1, true) ~= nil then
                        matched = true
                    elseif entry.desc and string.find(string.lower(entry.desc), query, 1, true) ~= nil then
                        matched = true
                    end
                end

                if matched then
                    tinsert(shown, {
                        entry = entry,
                        installed = installed,
                        loaded = loaded,
                    })
                end
            end
        end

        self.countText:SetText(UI:Text("LID_INSTALLEDCOUNT", installedCount, totalCount))
        self.shownItems = shown
        self:LayoutRows()
    end

    function panel:LayoutRows()
        local shown = self.shownItems
        if shown == nil then
            self:Refresh()

            return
        end

        local scrollWidth = self.scrollFrame:GetWidth() or 0
        if scrollWidth <= 0 then scrollWidth = (win:GetWidth() or 420) - (win.leftInset or 4) - 46 end
        local width = math.max(180, scrollWidth - 4)
        self.content:SetWidth(width)

        local y = 0
        local installedLabel = "[" .. UI:Text("LID_INSTALLED") .. "]"
        local openLabel = UI:Text("LID_OPEN")
        for i, item in ipairs(shown) do
            local row = self.rows[i] or CreateAddonRow(self, i)
            row.entry = item.entry
            row.installed = item.installed
            row.opener = item.loaded and ST.GetAddonOpener(item.entry.name) or nil
            row.Icon:SetTexture(item.entry.icon)
            row.Name:SetText(item.entry.name)
            row.Badge:SetText(item.installed and installedLabel or "")
            row.Badge:SetShown(item.installed)
            row.Desc:SetText(item.entry.desc or "")
            if row.opener ~= nil then
                row.ActionBtn:SetText(openLabel)
                FitButtonWidth(row.ActionBtn, 64)
                row.ActionBtn:Show()
            elseif ST.GetEntryCurseForgeUrl(item.entry) ~= nil then
                row.ActionBtn:SetText("CurseForge")
                FitButtonWidth(row.ActionBtn, 80)
                row.ActionBtn:Show()
            else
                row.ActionBtn:Hide()
            end

            local actionW = row.ActionBtn:IsShown() and (row.ActionBtn:GetWidth() + 16) or 8
            local badgeW = item.installed and ((row.Badge.GetStringWidth and row.Badge:GetStringWidth() or 60) + 10) or 0
            local maxNameW = math.max(48, width - 54 - actionW - badgeW)
            local rawNameW = row.Name.GetStringWidth and row.Name:GetStringWidth() or maxNameW
            row.Name:SetWidth(math.min(rawNameW + 2, maxNameW))

            row.Desc:ClearAllPoints()
            row.Desc:SetPoint("TOPLEFT", row.Name, "BOTTOMLEFT", 0, -2)
            row.Desc:SetPoint("RIGHT", row, "RIGHT", -actionW, 0)
            row.Desc:SetHeight(28)

            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", self.content, "TOPLEFT", 0, -y)
            row:SetWidth(width)
            row:Show()
            y = y + ADDON_ROW_HEIGHT + ADDON_ROW_SPACING
        end

        for i = #shown + 1, #self.rows do
            self.rows[i]:Hide()
        end

        self.visibleCount = #shown
        self.emptyText:SetShown(#shown == 0)
        self.content:SetHeight(math.max(1, y))
        self:UpdateRowHighlight()
        self:LayoutBottomBar()

        if self.scrollBox and self.scrollBox.FullUpdate and ScrollBoxConstants then
            self.scrollBox:FullUpdate(ScrollBoxConstants.UpdateImmediately)
        end
    end

    function panel:Layout()
        self:LayoutRows()
    end

    panel:SetScript("OnSizeChanged", function(sel)
        if sel:IsShown() then sel:Layout() end
    end)

    return panel
end
