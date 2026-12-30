local _, D4 = ...
local UI = D4.UI

local function GetSettingID(element, since)
    if not element.settingLabel or element.isCategory or element.isWarningBanner or element.hidden or element.whatsNew == false then return end
    local added = element.added
    if type(added) == "number" then added = date("%Y-%m-%d", added) end
    if type(added) ~= "string" or not added:match("^%d%d%d%d%-%d%d%-%d%d$") or since and added < since then return end

    local id = tostring(element.added) .. ":" .. element.settingLabel
    if element.frame and element.frame.slider and element.keywords and element.keywords ~= "" then id = id .. ":" .. element.keywords end
    local category = element.category
    while category do
        if category.hidden then return end
        id = (category.settingLabel or category.key) .. ":" .. id
        category = category.category
    end

    return id
end

local function GetCategories(element)
    local list = {}
    local category = element.category
    while category do
        table.insert(list, 1, category)
        category = category.category
    end

    return list
end

local function CreateHideConfirm(win, db, getSettingsCheckbox)
    local box = CreateFrame("Frame", nil, win)
    box:SetSize(340, 118)
    box:SetPoint("CENTER", win, "CENTER", 0, 0)
    box:SetFrameStrata("DIALOG")
    box:SetFrameLevel(win:GetFrameLevel() + 100)
    box:EnableMouse(true)
    box.Bg = box:CreateTexture(nil, "BACKGROUND")
    box.Bg:SetAllPoints(box)
    box.Edges = {}
    local edges = {
        { "TOPLEFT", "TOPRIGHT", 0, 1 },
        { "BOTTOMLEFT", "BOTTOMRIGHT", 0, 1 },
        { "TOPLEFT", "BOTTOMLEFT", 1, 0 },
        { "TOPRIGHT", "BOTTOMRIGHT", 1, 0 },
    }
    for _, edge in ipairs(edges) do
        local line = box:CreateTexture(nil, "BORDER")
        line:SetPoint(edge[1], box, edge[1], 0, 0)
        line:SetPoint(edge[2], box, edge[2], 0, 0)
        if edge[3] > 0 then line:SetWidth(edge[3]) end
        if edge[4] > 0 then line:SetHeight(edge[4]) end
        table.insert(box.Edges, line)
    end

    box.Text = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    box.Text:SetPoint("TOPLEFT", box, "TOPLEFT", 16, -16)
    box.Text:SetPoint("TOPRIGHT", box, "TOPRIGHT", -16, -16)
    box.Text:SetJustifyH("CENTER")
    if box.Text.SetWordWrap then box.Text:SetWordWrap(true) end
    box.YesBtn = D4:CreateButton(nil, box)
    box.YesBtn:SetSize(110, 24)
    box.YesBtn:SetPoint("BOTTOMRIGHT", box, "BOTTOM", -6, 12)
    box.YesBtn:SetText(YES or "Yes")
    if win.SkinButton then win:SkinButton(box.YesBtn) end
    box.YesBtn:SetScript("OnClick", function()
        box:Hide()
        db.enabled = false
        local cb = getSettingsCheckbox()
        if cb then cb:SetChecked(false) end
        win:Hide()
    end)

    box.NoBtn = D4:CreateButton(nil, box)
    box.NoBtn:SetSize(110, 24)
    box.NoBtn:SetPoint("BOTTOMLEFT", box, "BOTTOM", 6, 12)
    box.NoBtn:SetText(NO or "No")
    if win.SkinButton then win:SkinButton(box.NoBtn) end
    box.NoBtn:SetScript("OnClick", function() box:Hide() end)

    function box:ApplyTheme(p)
        p = p or UI:GetPalette(win)
        local bgCol = p.native and {0.08, 0.09, 0.12, 0.97} or (p.cardBg or p.windowBg)
        local borderCol = p.native and {1, 0.82, 0, 0.7} or (p.cardBorder or p.windowBorder)
        UI:SetSolidColor(self.Bg, unpack(bgCol))
        for _, line in ipairs(self.Edges) do
            UI:SetSolidColor(line, unpack(borderCol))
        end

        self.Text:SetTextColor(unpack(p.text))
    end

    box:ApplyTheme(UI:GetPalette(win))
    win:HookScript("OnHide", function() box:Hide() end)

    return box
end

local function GetTooltipFields(element)
    if element == nil then return nil, nil end
    local setting = type(element.setting) == "table" and element.setting or nil
    local tooltipTitle = element.tooltipTitle or (setting and setting.tooltipTitle)
    local tooltip = element.tooltip or (setting and setting.tooltip)

    return tooltipTitle, tooltip
end

local function AttachTooltipIndicator(control, hasTooltip)
    if not hasTooltip or control == nil then return end
    local holder = control.holder or control
    local label = holder.Label or control.Label
    if holder == nil or label == nil then return end
    local icon = holder:CreateTexture(nil, "OVERLAY")
    icon:SetSize(13, 13)
    icon:SetTexture("Interface\\FriendsFrame\\InformationIcon")
    icon:SetPoint("LEFT", label, "RIGHT", 6, 0)
    icon:SetAlpha(0.75)
    control.whatsNewInfoIcon = icon
end

function D4:CreateUIWhatsNew(tab)
    local db = tab.db
    db.seen = db.seen or {}
    local notice = {}
    local win, heading, hintText, hideButton, settingsCheckbox, refreshLanguageButton, confirmBox
    local rows = {}

    function notice:RefreshLanguage()
        if not win then return end
        heading:SetText(UI:Text("LID_WHATSNEW"))
        if hintText then hintText:SetText(UI:Text("LID_WHATSNEW_HOVERHINT")) end
        hideButton:SetText(UI:Text("LID_HIDEWHATSNEW"))
        for _, row in pairs(rows) do
            if not row.element.hidden then
                if row.control then
                    if row.control.UpdateLabel then row.control:UpdateLabel() end
                elseif row.category then
                    if row.header.UpdateLabel then
                        row.header:UpdateLabel()
                    else
                        local text = UI:Text(row.category.settingLabel)
                        row.header.Label:SetText(text)
                        UI:SetLabel(row.element, text)
                    end
                else
                    local setting = row.setting
                    row.label:SetText(UI:Text(setting.settingLabel))
                    row.text:SetWidth(win.contentWidth - 16)
                    row.text:SetText(UI:Text(setting.whatsNew))
                    row.element.height = row.label:GetStringHeight() + 6
                    if setting.whatsNew then row.element.height = row.element.height + row.text:GetStringHeight() + 4 end
                    row.element.frame:SetHeight(row.element.height)
                end
            end
        end

        if refreshLanguageButton then refreshLanguageButton() end
        if win.Language and win.Language.UpdateLanguage then win.Language:UpdateLanguage() end
        win:Layout()
    end

    local function AddHeader(category, id)
        local catSetting = type(category.setting) == "table" and category.setting or nil
        local desc = nil
        if catSetting ~= nil then
            if type(catSetting.whatsNew) == "string" then
                desc = catSetting.whatsNew
            elseif category.level ~= nil and category.level > 1 and type(catSetting.desc) == "string" then
                desc = catSetting.desc
            end
        end

        local header = win:AddCategory({label = category.settingLabel, desc = desc, key = id, added = category.added, level = category.level})
        win.category = nil
        win.categoryStack = {}
        return {category = category, header = header, element = header.element}
    end

    local function AddBannerRow(bannerElement)
        local opts = bannerElement.setting or {}
        local banner = win:AddWarningBanner({
            title = opts.title,
            text = opts.text,
            icon = opts.icon,
            style = opts.style,
            added = opts.added,
        })
        win.category = nil
        win.categoryStack = {}
        return {control = banner, element = banner.uiElement}
    end

    local function AddCheckboxRow(setting)
        local source, options = setting.checkbox, setting.setting
        local tooltipTitle, tooltip = GetTooltipFields(setting)
        local hasTooltip = tooltip ~= nil or tooltipTitle ~= nil
        local control = win:AddCheckbox({
            label = options.label,
            added = options.added,
            textFunc = options.textFunc,
            tooltipTitle = tooltipTitle,
            tooltip = tooltip,
            value = source:GetChecked(),
            func = function(value)
                source:SetChecked(value)
                if options.func then options.func(value, source) end
                if win.UpdateDependencies then win:UpdateDependencies() end
            end
        })
        AttachTooltipIndicator(control, hasTooltip)
        return {control = control, source = source, element = control.uiElement, hasTooltip = hasTooltip}
    end

    local function AddSliderRow(setting)
        local source, options = setting.frame, setting.setting
        local tooltipTitle, tooltip = GetTooltipFields(setting)
        local hasTooltip = tooltip ~= nil or tooltipTitle ~= nil
        local control = win:AddSlider({
            label = options.label,
            added = options.added,
            min = options.min,
            max = options.max,
            step = options.step,
            decimals = options.decimals,
            commitOnRelease = options.commitOnRelease,
            tooltipTitle = tooltipTitle,
            tooltip = tooltip,
            value = source.value,
            func = function(value)
                if source.value ~= value then source.slider:SetValue(value) end
                if win.UpdateDependencies then win:UpdateDependencies() end
            end
        })
        AttachTooltipIndicator(control, hasTooltip)
        return {control = control, sliderSource = source, element = control.uiElement, hasTooltip = hasTooltip}
    end

    local function AddDropdownRow(setting)
        local source, options = setting.frame, setting.setting
        local tooltipTitle, tooltip = GetTooltipFields(setting)
        local hasTooltip = tooltip ~= nil or tooltipTitle ~= nil
        local control = win:AddDropdown({
            label = options.label,
            added = options.added,
            width = options.width,
            choices = options.choices,
            tooltipTitle = tooltipTitle,
            tooltip = tooltip,
            value = source.value,
            func = function(value)
                source:SetValue(value)
                if options.func then options.func(value) end
                if win.UpdateDependencies then win:UpdateDependencies() end
            end
        })
        AttachTooltipIndicator(control, hasTooltip)
        return {control = control, dropdownSource = source, element = control.uiElement, hasTooltip = hasTooltip}
    end

    local function AddRow(setting)
        if setting.whatsNewControl then
            local control = setting.whatsNewControl(win)
            return {control = control, element = control.uiElement}
        end

        if setting.checkbox and setting.setting then return AddCheckboxRow(setting) end
        if setting.frame and setting.frame.slider and setting.setting then return AddSliderRow(setting) end
        if setting.frame and setting.frame.SetValue and setting.setting and setting.setting.choices then return AddDropdownRow(setting) end

        local holder = CreateFrame("Frame", nil, win.content)
        local label = holder:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        label:SetPoint("TOPLEFT", holder, "TOPLEFT", 4, -3)
        local body = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        body:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -4)
        body:SetWidth(win.contentWidth - 16)
        body:SetJustifyH("LEFT")
        holder.Label = label
        return {label = label, text = body, element = UI:Add(win, holder, UI.ROW, nil, true, nil, setting.added)}
    end

    local function Show(onlyNew)
        if db.enabled == false then return end
        local settings = tab.getSettings()
        local entries = {}
        for _, setting in ipairs(settings.elements) do
            local id = GetSettingID(setting, tab.since)
            if id and (not onlyNew or not db.seen[id]) then
                entries[#entries + 1] = {id = id, setting = setting}
            end
        end
        if #entries == 0 then return end

        local settingsDesign = type(settings) == "table" and type(settings.design) == "string" and settings.design or nil
        local tabDesign = type(tab.design) == "string" and tab.design or nil
        local targetDesign = settingsDesign or tabDesign or UI.design or "forever"
        if not win then
            win = D4:CreateUIWindow({
                name = tab.name,
                title = tab.title,
                blizzOptions = false,
                sideTabs = false,
                design = targetDesign,
                width = db.width or 520,
                height = db.height or 500,
                minWidth = 460,
                minHeight = 260,
                onResize = function(width, height)
                    db.width = width
                    db.height = height
                    notice:RefreshLanguage()
                end
            })
            if tab.addLanguageButton then
                refreshLanguageButton = tab.addLanguageButton(win)
            elseif win.AddLanguageButton then
                win:AddLanguageButton()
            end
            local header = win:AddHeader()
            heading = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
            heading:SetPoint("LEFT", header, "LEFT", 8, 0)
            hintText = header:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            hintText:SetPoint("LEFT", heading, "RIGHT", 12, 0)
            hintText:SetPoint("RIGHT", header, "RIGHT", -8, 0)
            hintText:SetJustifyH("RIGHT")
            if hintText.SetWordWrap then hintText:SetWordWrap(false) end
            hintText:Hide()

            local footer = win:AddFooter()
            hideButton = D4:CreateButton(win:GetName() .. "Hide", footer)
            hideButton:SetSize(300, UI.ROW)
            hideButton:SetPoint("LEFT", footer, "LEFT", 4, 0)
            if win.SkinButton then win:SkinButton(hideButton) end
            local function ShowHideConfirm()
                if confirmBox == nil then
                    confirmBox = CreateHideConfirm(win, db, function() return settingsCheckbox end)
                end

                confirmBox:ApplyTheme(UI:GetPalette(win))
                confirmBox.Text:SetText(UI:Text("LID_HIDEWHATSNEWCONFIRM"))
                confirmBox:Show()
                confirmBox:Raise()
            end

            hideButton:SetScript("OnClick", ShowHideConfirm)

            local okButton = D4:CreateButton(win:GetName() .. "OK", footer)
            okButton:SetSize(100, UI.ROW)
            okButton:SetPoint("RIGHT", footer, "RIGHT", -4, 0)
            okButton:SetText(OKAY or "OK")
            if win.SkinButton then win:SkinButton(okButton) end
            okButton:SetScript("OnClick", function() win:Hide() end)

            local origApplyDesign = win.ApplyDesign
            function win:ApplyDesign()
                origApplyDesign(self)
                local p = UI:GetPalette(self)
                if heading then heading:SetTextColor(unpack(p.labelText or p.textActive)) end
                if hintText and p.muted then hintText:SetTextColor(unpack(p.muted)) end
                if confirmBox and confirmBox.ApplyTheme then confirmBox:ApplyTheme(p) end
            end

            win:ApplyDesign()
        elseif win.design ~= targetDesign and win.SetDesign then
            win:SetDesign(targetDesign)
        end

        for _, row in pairs(rows) do
            row.element.hidden = true
            row.element.noticeOrder = math.huge
        end

        local categoryBanners = {}
        for _, el in ipairs(settings.elements or {}) do
            if el.isWarningBanner and not el.hidden and el.whatsNew ~= false and el.category ~= nil and type(el.setting) == "table" then
                categoryBanners[el.category] = categoryBanners[el.category] or {}
                table.insert(categoryBanners[el.category], el)
            end
        end

        local depsByFrame = {}
        for _, dep in ipairs(settings.dependencies or {}) do
            if dep.frame ~= nil then
                depsByFrame[dep.frame] = depsByFrame[dep.frame] or {}
                table.insert(depsByFrame[dep.frame], dep)
            end
        end

        local order, shown, hasAnyTooltip = 0, {}, false
        local function Place(id, row, depth, parent)
            rows[id] = row
            order = order + 1
            row.element.hidden = false
            row.element.noticeOrder = order
            row.element.depth = depth
            row.element.category = parent
        end

        local function PlaceCategoryBanners(category, headerID, depth, headerElement)
            local banners = categoryBanners[category]
            if banners == nil then return end
            for bIdx, bannerEl in ipairs(banners) do
                local bannerID = headerID .. ":banner:" .. bIdx
                local bannerRow = rows[bannerID] or AddBannerRow(bannerEl)
                bannerRow.setting = bannerEl
                Place(bannerID, bannerRow, depth, headerElement)
            end
        end

        local function RegisterRowDependencies(row, entrySetting)
            if row.control == nil or row.depsRegistered then return end
            local origControl = entrySetting.checkbox or entrySetting.frame
            local deps = origControl ~= nil and depsByFrame[origControl] or nil
            if deps == nil or #deps == 0 then return end
            row.depsRegistered = true
            win:AddDependency(row.control, function()
                for _, dep in ipairs(deps) do
                    if dep.isEnabled ~= nil and dep.isEnabled() ~= true then return false end
                end

                return true
            end, 0)
        end

        for _, entry in ipairs(entries) do
            local path, parent = "", nil
            local categories = GetCategories(entry.setting)
            for depth, category in ipairs(categories) do
                path = path .. ":" .. (category.settingLabel or category.key or "")
                local headerID = "category" .. path
                local header = rows[headerID] or AddHeader(category, headerID)
                if not shown[headerID] then
                    shown[headerID] = true
                    Place(headerID, header, depth - 1, parent)
                    PlaceCategoryBanners(category, headerID, depth, header.element)
                end
                parent = header.element
            end

            local row = rows[entry.id] or AddRow(entry.setting)
            row.setting = entry.setting
            if row.hasTooltip then hasAnyTooltip = true end
            if row.source then row.control:SetChecked(row.source:GetChecked()) end
            if row.sliderSource then row.control.slider:SetValue(row.sliderSource.value) end
            if row.dropdownSource then row.control:SetValue(row.dropdownSource.value) end
            RegisterRowDependencies(row, entry.setting)

            local baseDepth = entry.setting.category ~= nil and ((entry.setting.category.depth or 0) + 1) or 0
            local extraDepth = math.max(0, (entry.setting.depth or 0) - baseDepth)
            Place(entry.id, row, #categories + extraDepth, parent)
        end
        table.sort(win.elements, function(left, right) return (left.noticeOrder or math.huge) < (right.noticeOrder or math.huge) end)

        if hintText then hintText:SetShown(hasAnyTooltip) end
        if win.UpdateDependencies then win:UpdateDependencies() end
        win:Show()
        notice:RefreshLanguage()
        win:Raise()
        for _, entry in ipairs(entries) do
            db.seen[entry.id] = true
        end
    end

    function notice:ShowIfNew()
        Show(true)
    end

    function notice:AddSettingsCheckbox(settings, added)
        settingsCheckbox = settings:AddCheckbox({
            label = "LID_SHOWWHATSNEW",
            added = added,
            whatsNew = false,
            value = db.enabled ~= false,
            func = function(value)
                db.enabled = value
                if value then
                    Show(false)
                elseif win then
                    win:Hide()
                end
            end
        })
        return settingsCheckbox
    end

    return notice
end
