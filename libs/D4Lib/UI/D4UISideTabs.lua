local AddonName, D4 = ...
local UI = D4.UI
UI.SideTabs = UI.SideTabs or {}
local ST = UI.SideTabs
ST.Builders = ST.Builders or {}

local CATALOG_VERSION = 2
local DEFAULT_DISCORD = "https://discord.gg/UeBsafs"
local SETTINGS_ICON = 134063
local WHATSNEW_ICON = 134331
local INFO_ICON = 133738
local DIAGNOSTICS_ICON = 134065
local ADDONS_ICON = 132115
local DISCORD_ICON = "Interface\\AddOns\\" .. tostring(AddonName or "D4Lib") .. "\\libs\\D4Lib\\media\\discord"
local MODERN_TAB_TEMPLATE = "LargeSideTabButtonTemplate"
local MODERN_TAB_SCALE = 0.72
local MODERN_TAB_TOP = 28
local MODERN_TAB_X = -2
local MODERN_TAB_GAP = 3
local CLASSIC_TAB_TOP = 32
local CLASSIC_TAB_X = 0
local CLASSIC_TAB_GAP = 10
local PANEL_TOP = 32
local PANEL_BOTTOM = 8
local PANEL_RIGHT = 10
local GRIP_INSET = 32
local CIRCLE_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

ST.DISCORD_ICON = DISCORD_ICON

local function EnsureCatalog()
    local existing = _G["D4AddonCatalog"]
    if type(existing) == "table" and (existing.version or 0) >= CATALOG_VERSION and type(existing.list) == "table" then return existing.list end
    local list = {
        {
            name = "AchievementsUtils",
            icon = 133176,
            cf = 1689580,
            wago = "rN4k5dGD",
            git = "AchievementsUtils",
            flavors = "RFWCM",
            desc = "Adds search, suggestions, watch list, related tabs, tooltips, and reminders to the achievement window.",
        },
        {
            name = "ArmoryUtils",
            icon = 134952,
            cf = 1327367,
            wago = "XKq90jKy",
            git = "ArmoryUtils",
            flavors = "RFVTWCM",
            desc = "Shows item level, enchants, and gems on character and inspect frames.",
        },
        {
            name = "AutoQueue",
            icon = 136056,
            cf = 1330030,
            wago = "aNDmgp6o",
            git = "AutoQueue",
            flavors = "RFVTWCM",
            desc = "Automatically accepts ready checks and queues.",
        },
        {
            name = "AzerothCompendium",
            icon = 133737,
            cf = 1698451,
            wago = "qGZAX2Kd",
            git = "AzerothCompendium",
            flavors = "FVTWCM",
            desc = "Dungeon and raid journal with loot, quests, maps, dungeon tracker, PvP, and reputation rewards.",
        },
        {
            name = "BlizzTrackerProfiler",
            icon = 134376,
            cf = 1837947,
            wago = "RNL458No",
            git = "BlizzTrackerProfiler",
            flavors = "RFVTWCM",
            desc = "Tracks CPU and memory usage of all addons with a timeline graph.",
        },
        {
            name = "Centered",
            icon = 132222,
            cf = 386754,
            wago = "25NRrvN3",
            git = "Centered",
            flavors = "RFVTWCM",
            desc = "Centers user interface elements cleanly on screen.",
        },
        {
            name = "ChatUtils",
            icon = 133457,
            cf = 1070933,
            wago = "v63oE76b",
            git = "chatutils",
            flavors = "RFVTWCM",
            desc = "Adds guild/group invites, class/race/item icons, and handy chat features.",
        },
        {
            name = "CooldownManagerUtils",
            icon = 134376,
            cf = 1709871,
            wago = "YK9xEe6L",
            git = "CooldownManagerUtils",
            flavors = "RF",
            desc = "Adds buff, proc, and active aura reminders to the Cooldown Manager.",
        },
        {
            name = "CVARs",
            icon = 134063,
            cf = 909920,
            wago = "EGPXajG1",
            git = "CVARs",
            flavors = "RFVTWCM",
            desc = "Configure hidden and advanced WoW console variables (CVars).",
        },
        {
            name = "DarkMode",
            icon = 136122,
            cf = 812982,
            wago = "VBNBDqKx",
            git = "DarkMode",
            flavors = "RFVTWCM",
            desc = "Darkens or tints the default World of Warcraft user interface.",
        },
        {
            name = "DebuffTracker",
            icon = 132100,
            cf = 1744988,
            wago = "v63QVpGb",
            git = "DebuffTracker",
            flavors = "RF",
            desc = "Shows important debuffs on you and your tank as two movable Edit Mode icon bars.",
        },
        {
            name = "DRaidFrames",
            icon = 254652,
            cf = 402235,
            wago = "qv63roNb",
            git = "DRaidFrames",
            flavors = "RFVTWCM",
            desc = "Clean, customizable raid frames by D4KiR.",
        },
        {
            name = "DUnitFrames",
            icon = 134167,
            cf = 409653,
            wago = "kRNLAb6o",
            git = "DUnitFrames",
            flavors = "FVTWCM",
            desc = "Clean, customizable unit frames by D4KiR.",
        },
        {
            name = "EmotesWheel",
            icon = 132333,
            cf = 1818907,
            wago = "qKQgkoNx",
            git = "EmotesWheel",
            flavors = "RFVTWCM",
            desc = "Opens a radial emote wheel with a keybind to pick emotes with the mouse.",
        },
        {
            name = "EventsSounds",
            icon = 134227,
            cf = 1878270,
            wago = "rN4rMvKD",
            git = "EventsSounds",
            flavors = "RFVTWCM",
            desc = "Play customizable sounds on game events like Level Up and Critical Hits.",
        },
        {
            name = "ExpansionUtils",
            icon = 133740,
            cf = 449513,
            wago = "XrNkvzGa",
            git = "ExpansionUtils",
            flavors = "RF",
            desc = "Character overview, weekly progress, Great Vault shortcuts, and expansion conveniences.",
        },
        {
            name = "GuildHelper",
            icon = 135026,
            cf = 1787470,
            wago = "b6XyB0Kp",
            git = "GuildHelper",
            flavors = "RFVTWCM",
            desc = "Guild roster, group finder, events, crafting orders, raid history, and guild bank.",
        },
        {
            name = "HealerHelper",
            icon = 134149,
            cf = 1091858,
            wago = "EGPXoWG1",
            git = "HealerHelper",
            flavors = "RFVTWCM",
            desc = "Adds quick-cast healing action buttons directly to party and raid frames.",
        },
        {
            name = "HealerProtection",
            icon = 135923,
            cf = 318461,
            wago = "LvNAy9No",
            git = "HealerProtection",
            flavors = "FVTWCM",
            desc = "Announces important healer status (OOM, Aggro, Drinking) in chat.",
        },
        {
            name = "HighLevelAlert",
            icon = 136219,
            cf = 852302,
            wago = "QNlqq46e",
            git = "HighLevelAlert",
            flavors = "RFVTWCM",
            desc = "Displays a warning and plays a sound when high-level elite enemies are nearby.",
        },
        {
            name = "ImproveAny",
            icon = 136033,
            cf = 646135,
            wago = "5bGoV1K0",
            git = "ImproveAny",
            flavors = "RFVTWCM",
            desc = "Collection of quality-of-life improvements for the default user interface.",
        },
        {
            name = "InterruptTrack",
            icon = 132219,
            cf = 1684295,
            wago = "kNM3gEKz",
            git = "InterruptTrack",
            flavors = "RFVTWCM",
            desc = "Tracks party interrupt cooldowns in real time and shows the kick rotation.",
        },
        {
            name = "LfgUtils",
            icon = 134148,
            cf = 1707352,
            wago = "RNL4apNo",
            git = "LfgUtils",
            flavors = "RFVTWCM",
            desc = "Enhances the group finder with language flags, class icons, scores, and filters.",
        },
        {
            name = "LossOfControlMessages",
            icon = 135860,
            cf = 391012,
            wago = "anKW5rNE",
            git = "LossOfControlMessages",
            flavors = "RFVTWCM",
            desc = "Posts customizable chat messages when you suffer crowd control.",
        },
        {
            name = "MapUtils",
            icon = 134269,
            cf = 1463967,
            wago = "ANzkwg64",
            git = "MapUtils",
            flavors = "FVTWCM",
            desc = "Better world map with transport routes, dungeon maps, quests, party/guild pins, and zone levels.",
        },
        {
            name = "MidnightNameplates",
            icon = 136142,
            cf = 1360002,
            wago = "mKOvW16x",
            git = "MidnightNameplates",
            flavors = "FVTWCM",
            desc = "Replaces default nameplates with clean Midnight-style nameplates.",
        },
        {
            name = "MissingPower",
            icon = 136048,
            cf = 341275,
            wago = "RXKqO8Ny",
            git = "MissingPower",
            flavors = "FVTWCM",
            desc = "Shows how many times you can cast a spell with your current resource.",
        },
        {
            name = "MoveAny",
            icon = 135994,
            cf = 646134,
            wago = "e56n3pK9",
            git = "MoveAny",
            flavors = "RFVTWCM",
            desc = "Unlock, move, scale, and customize almost any user interface element.",
        },
        {
            name = "MurlocRPG",
            icon = 134169,
            cf = 1656392,
            wago = "aNDMz96o",
            git = "MurlocRPG",
            flavors = "RFVTWCM",
            desc = "A small turn-based Murloc RPG playable right inside World of Warcraft.",
        },
        {
            name = "NotebookTodoPlaner",
            icon = 134328,
            cf = 1745098,
            wago = "n6VYZoNd",
            git = "NotebookTodoPlaner",
            flavors = "RFVTWCM",
            desc = "Global and per-character notes, checklists, and to-do planner.",
        },
        {
            name = "PersonalResource",
            icon = 136075,
            cf = 1638833,
            wago = "O67D2jK3",
            git = "PersonalResource",
            flavors = "FVTWCM",
            desc = "Customizable personal resource display for Health, Mana, Energy, and Rage.",
        },
        {
            name = "RatePlayer",
            icon = 135946,
            cf = 472655,
            wago = "PANzVMN4",
            git = "RatePlayer",
            flavors = "RFVTWCM",
            desc = "Rate other players and attach personal notes shown on tooltips.",
        },
        {
            name = "SpecBisTooltip",
            icon = 136031,
            cf = 827800,
            wago = "56n9g2N9",
            git = "SpecBisTooltip",
            flavors = "RFVTWCM",
            desc = "Shows top specializations and BiS info directly on tooltips.",
        },
        {
            name = "StreamerMode",
            icon = 132150,
            cf = 573691,
            wago = "baND79Go",
            git = "StreamerMode",
            flavors = "RFVTWCM",
            desc = "Hides character names, realm names, and sensitive info for streaming.",
        },
        {
            name = "TankHelper",
            icon = 132362,
            cf = 398385,
            wago = "lQNlmP6e",
            git = "TankHelper",
            flavors = "RFVTWCM",
            desc = "Quick raid target markers, pull timer, and tanking utilities.",
        },
        {
            name = "ThreatMeter",
            icon = 132117,
            cf = 868151,
            wago = "j6jzz16R",
            git = "ThreatMeter",
            flavors = "RFVTWCM",
            desc = "Displays the highest threat percentage of nearby enemies.",
        },
        {
            name = "TooltipUtils",
            icon = 132252,
            cf = 1355651,
            wago = "BNBe7MGx",
            git = "TooltipUtils",
            flavors = "RFVTWCM",
            desc = "Enhances tooltips with party XP bars, item comparisons, and extra info.",
        },
        {
            name = "TrainerSpells",
            icon = 133741,
            cf = 1596644,
            wago = "L6J9VWNv",
            git = "TrainerSpells",
            flavors = "FVTWCM",
            desc = "Shows spells and recipes you can learn at class and profession trainers.",
        },
        {
            name = "UnitFrameUtils",
            icon = 236373,
            cf = 1668911,
            wago = "ZKxZjpNk",
            git = "UnitFrameUtils",
            flavors = "RFVTWCM",
            desc = "Adds item level, Mythic+ rating, realm flags, leader, and raid target icons to unit frames.",
        },
        {
            name = "WorldMapPin",
            icon = 132181,
            cf = 603848,
            wago = "Rn6V8LGd",
            git = "WorldMapPin",
            flavors = "FVTWCM",
            desc = "Place a world map pin and follow its direction in 3D.",
        },
    }

    local byLower = {}
    for _, entry in ipairs(list) do
        byLower[string.lower(entry.name)] = entry
    end

    _G["D4AddonCatalog"] = {
        version = CATALOG_VERSION,
        list = list,
        byLower = byLower,
    }

    return list
end

function ST.GetCatalog()
    return EnsureCatalog()
end

function ST.FindCatalogEntry(name)
    EnsureCatalog()
    local cat = _G["D4AddonCatalog"]
    if type(name) ~= "string" or name == "" or type(cat) ~= "table" or type(cat.byLower) ~= "table" then return nil end

    return cat.byLower[string.lower(name)]
end

function ST.GetCurrentFlavorCode()
    if D4.IsForever and D4:IsForever() == true then return "F" end
    local build = D4.GetWoWBuild and D4:GetWoWBuild() or "RETAIL"
    if build == "RETAIL" then return "R" end
    if build == "CLASSIC" then return "V" end
    if build == "TBC" then return "T" end
    if build == "WRATH" then return "W" end
    if build == "CATA" then return "C" end
    if build == "MISTS" then return "M" end

    return "R"
end

function ST.IsEntryCompatible(entry)
    if type(entry) ~= "table" then return false end
    local flavors = entry.flavors
    if type(flavors) ~= "string" or flavors == "" then return true end
    local code = ST.GetCurrentFlavorCode()

    return string.find(flavors, code, 1, true) ~= nil
end

function ST.GetAddonState(name)
    local exists = false
    if C_AddOns and C_AddOns.GetAddOnInfo then
        local ok, info, _, _, _, reason = pcall(C_AddOns.GetAddOnInfo, name)
        exists = ok and info ~= nil and reason ~= "MISSING"
    elseif GetAddOnInfo then
        local ok, info, _, _, _, reason = pcall(GetAddOnInfo, name)
        exists = ok and info ~= nil and reason ~= "MISSING"
    end

    local loaded = false
    if exists then
        if C_AddOns and C_AddOns.IsAddOnLoaded then
            local ok, isLoaded = pcall(C_AddOns.IsAddOnLoaded, name)
            loaded = ok and isLoaded == true
        elseif IsAddOnLoaded then
            local ok, isLoaded = pcall(IsAddOnLoaded, name)
            loaded = ok and isLoaded == true
        end
    end

    return exists, loaded
end

function ST.GetAddonOpener(name)
    local openers = _G["D4AddonOpeners"]
    if type(openers) ~= "table" or type(name) ~= "string" then return nil end

    return openers[string.lower(name)]
end

function ST.GetEntryDiscordUrl(name)
    local reg = _G["D4ErrorsRegistry"]
    if type(reg) == "table" then
        if type(reg.GetAddonDiscord) == "function" then
            local url = reg.GetAddonDiscord(name)
            if type(url) == "string" and url ~= "" then return url end
        end

        if type(reg.addonDiscord) == "table" and type(name) == "string" then
            local url = reg.addonDiscord[string.lower(name)]
            if type(url) == "string" and url ~= "" then return url end
        end
    end

    return DEFAULT_DISCORD
end

function ST.GetEntryCurseForgeUrl(entryOrName)
    local entry = type(entryOrName) == "table" and entryOrName or ST.FindCatalogEntry(entryOrName)
    local cf = entry and entry.cf or nil
    if cf == nil and entryOrName == AddonName and D4.GetAddonMeta then
        local meta = D4:GetAddonMeta("X-Curse-Project-ID")
        if type(meta) == "string" and meta ~= "" then cf = meta end
    end

    if cf == nil or tostring(cf) == "" then return nil end

    return "https://www.curseforge.com/projects/" .. tostring(cf)
end

function ST.GetEntryWagoUrl(entryOrName)
    local entry = type(entryOrName) == "table" and entryOrName or ST.FindCatalogEntry(entryOrName)
    local wago = entry and entry.wago or nil
    if wago == nil and entryOrName == AddonName and D4.GetAddonMeta then
        local meta = D4:GetAddonMeta("X-Wago-ID")
        if type(meta) == "string" and meta ~= "" then wago = meta end
    end

    if wago == nil or tostring(wago) == "" then return nil end

    return "https://addons.wago.io/addons/" .. tostring(wago)
end

function ST.GetEntryGitHubUrl(entryOrName)
    local entry = type(entryOrName) == "table" and entryOrName or ST.FindCatalogEntry(entryOrName)
    local git = entry and entry.git or nil
    if type(git) ~= "string" or git == "" then return nil end

    return "https://github.com/d4kir92/" .. git
end

function ST.GetWindowDiscordUrl(win)
    if win and type(win.discordUrl) == "string" and win.discordUrl ~= "" then return win.discordUrl end
    if D4.GetDiscordUrl then
        local url = D4:GetDiscordUrl()
        if type(url) == "string" and url ~= "" then return url end
    end

    return DEFAULT_DISCORD
end

function ST.BindCopyBox(box, getUrl)
    box:SetAutoFocus(false)
    box:SetScript("OnTextChanged", function(sel, userInput)
        if userInput then
            local url = getUrl() or ""
            sel:SetText(url)
            sel:HighlightText()
        end
    end)

    box:SetScript("OnEditFocusGained", function(sel)
        local url = getUrl() or ""
        sel:SetText(url)
        sel:HighlightText()
    end)

    box:SetScript("OnEditFocusLost", function(sel)
        local url = getUrl() or ""
        if sel:GetText() ~= url then sel:SetText(url) end
        sel:HighlightText(0, 0)
    end)

    box:SetScript("OnEscapePressed", function(sel) sel:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(sel) sel:ClearFocus() end)
end

local function HasModernScroll()
    if ScrollUtil == nil then return false end
    if ScrollUtil.InitScrollBoxWithScrollBar == nil then return false end
    if CreateScrollBoxLinearView == nil then return false end

    return D4:CheckTemplates("WowScrollBox, MinimalScrollBar")
end

function ST.CreatePanelScroll(panel, name)
    if HasModernScroll() then
        local scrollBox = CreateFrame("Frame", name .. "ScrollBox", panel, "WowScrollBox")
        local scrollBar = CreateFrame("EventFrame", name .. "ScrollBar", panel, "MinimalScrollBar")
        scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 6, 0)
        scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 6, 0)
        local content = CreateFrame("Frame", name .. "Content", scrollBox)
        content.scrollable = true
        content:SetSize(200, 1)
        local view = CreateScrollBoxLinearView()
        view:SetPanExtent(50)
        ScrollUtil.InitScrollBoxWithScrollBar(scrollBox, scrollBar, view)
        local win = panel and panel.GetParent and panel:GetParent()
        if win and win.SkinScrollBar then win:SkinScrollBar(scrollBar) end

        return scrollBox, content, scrollBox, scrollBar
    end

    local scroll = nil
    if D4:CheckTemplates("UIPanelScrollFrameTemplate") then
        scroll = CreateFrame("ScrollFrame", name .. "Scroll", panel, "UIPanelScrollFrameTemplate")
    else
        scroll = CreateFrame("ScrollFrame", name .. "Scroll", panel)
    end

    local content = CreateFrame("Frame", name .. "Content", scroll)
    content:SetSize(200, 1)
    scroll:SetScrollChild(content)
    local win = panel and panel.GetParent and panel:GetParent()
    if win and win.SkinScrollBar then
        local bar = scroll.ScrollBar or _G[name .. "ScrollScrollBar"]
        if bar then win:SkinScrollBar(bar) end
    end

    return scroll, content, nil, nil
end

local function HasSideTabsWindow()
    for win in pairs(UI.windows or {}) do
        if win.sideTabs == true then return true end
    end

    return false
end

local function IsAutoSideTabsWindow(tab)
    if type(tab) ~= "table" then return false end
    if tab.sideTabs == false then return false end
    if tab.sideTabs == true then return true end
    if HasSideTabsWindow() then return false end
    if tab.parent ~= nil and tab.parent ~= UIParent then return false end
    local name = tab.name
    if type(name) ~= "string" or name == "" then return false end
    local lower = string.lower(name)

    return string.sub(lower, -8) == "settings" or string.sub(lower, -7) == "options"
end

local function HasWhatsNewEntries(win)
    local hasAny = false
    local hasFresh = false
    for _, element in ipairs(win.elements or {}) do
        if element.settingLabel and not element.isCategory and not element.hidden and element.whatsNew ~= false then
            local added = element.added
            if type(added) == "number" and date then added = date("%Y-%m-%d", added) end
            if type(added) == "string" and string.match(added, "^%d%d%d%d%-%d%d%-%d%d$") then
                hasAny = true
                if UI:IsNew(element.added) then
                    hasFresh = true
                    break
                end
            end
        end
    end

    return hasAny, hasFresh
end

local function GetOwnErrorCount()
    local reg = _G["D4ErrorsRegistry"]
    if type(reg) ~= "table" or type(reg.byAddon) ~= "table" or type(AddonName) ~= "string" then return 0 end
    local bucket = reg.byAddon[AddonName]

    return type(bucket) == "table" and #bucket or 0
end

local function AttachBadge(tab)
    local badge = CreateFrame("Frame", nil, tab)
    badge:SetSize(18, 18)
    badge:SetPoint("TOPRIGHT", tab, "TOPRIGHT", 3, 3)
    badge:SetFrameLevel(tab:GetFrameLevel() + 10)
    badge:Hide()

    badge.Bg = badge:CreateTexture(nil, "BACKGROUND")
    badge.Bg:SetAllPoints(badge)
    UI:SetSolidColor(badge.Bg, 0.88, 0.22, 0.24, 1)
    if badge.CreateMaskTexture and badge.Bg.AddMaskTexture then
        badge.Mask = badge:CreateMaskTexture()
        badge.Mask:SetTexture(CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        badge.Mask:SetAllPoints(badge.Bg)
        badge.Bg:AddMaskTexture(badge.Mask)
    end

    badge.Text = badge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    badge.Text:SetPoint("CENTER", badge, "CENTER", 0, 0)
    badge.Text:SetJustifyH("CENTER")
    badge.Text:SetTextColor(1, 1, 1)
    tab.Badge = badge

    function tab:SetTabBadge(val, r, g, b)
        if val == nil or val == false or val == 0 then
            self.Badge:Hide()

            return
        end

        UI:SetSolidColor(self.Badge.Bg, r or 0.88, g or 0.22, b or 0.24, 1)
        if val == "dot" then
            self.Badge:SetSize(10, 10)
            self.Badge.Text:SetText("")
        else
            local num = tonumber(val)
            local label = num and (num > 99 and "99+" or tostring(num)) or tostring(val)
            local size = #label > 2 and 24 or (#label > 1 and 20 or 18)
            self.Badge:SetSize(size, 18)
            self.Badge.Text:SetText(label)
        end

        self.Badge:Show()
    end
end

local function CreateSideTabButton(win, def)
    local winName = D4:GetName(win, true)
    local tabName = winName ~= "" and (winName .. "SideTab_" .. tostring(def.id)) or nil
    local useModern = D4.CheckTemplates and D4:CheckTemplates(MODERN_TAB_TEMPLATE)
    local tab = nil
    if useModern then
        tab = CreateFrame("Frame", tabName, win, MODERN_TAB_TEMPLATE)
        tab:SetScale(MODERN_TAB_SCALE)
        tab.isModernSideTab = true
        tab.iconTexture = def.icon
        if tab.Icon then
            tab.Icon:ClearAllPoints()
            tab.Icon:SetPoint("CENTER", -4, 0)
            tab.Icon:SetSize(36, 36)
            tab.Icon:SetTexture(def.icon)
            tab.Icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
        end

        function tab:SetTabSelected(selected)
            self.selected = selected == true
            if self.Icon then
                self.Icon:SetTexture(self.iconTexture)
                self.Icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
                self.Icon:SetSize(36, 36)
            end

            if self.SelectedTexture then self.SelectedTexture:SetShown(self.selected) end
        end

        if tab.HighlightTexture then tab.HighlightTexture:Hide() end
        tab:EnableMouse(true)
        if tab.SetCustomOnMouseUpHandler then
            tab:SetCustomOnMouseUpHandler(function(_, button, upInside)
                if button == "LeftButton" and upInside then win:SelectSideTab(def.id) end
            end)
        else
            tab:SetScript("OnMouseUp", function(_, button)
                if button == "LeftButton" then
                    if PlaySound and SOUNDKIT and SOUNDKIT.IG_CHARACTER_INFO_TAB then PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB) end
                    win:SelectSideTab(def.id)
                end
            end)
        end
    else
        tab = CreateFrame("Button", tabName, win)
        tab:SetSize(32, 32)
        tab.isModernSideTab = false
        tab.iconTexture = def.icon
        tab.Background = tab:CreateTexture(nil, "BACKGROUND")
        tab.Background:SetTexture("Interface\\SpellBook\\SpellBook-SkillLineTab")
        tab.Background:SetSize(64, 64)
        tab.Background:SetPoint("TOPLEFT", tab, "TOPLEFT", -3, 11)
        tab.Icon = tab:CreateTexture(nil, "ARTWORK")
        tab.Icon:SetAllPoints(tab)
        tab.Icon:SetTexture(def.icon)
        tab.Icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
        tab:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        tab.SelectedTexture = tab:CreateTexture(nil, "OVERLAY")
        tab.SelectedTexture:SetTexture("Interface\\Buttons\\CheckButtonHilight")
        tab.SelectedTexture:SetBlendMode("ADD")
        tab.SelectedTexture:SetAllPoints(tab)
        tab.SelectedTexture:Hide()
        function tab:SetTabSelected(selected)
            self.selected = selected == true
            self.SelectedTexture:SetShown(self.selected)
        end

        tab:SetScript("OnClick", function()
            if PlaySound and SOUNDKIT and SOUNDKIT.IG_CHARACTER_INFO_TAB then PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB) end
            win:SelectSideTab(def.id)
        end)
    end

    AttachBadge(tab)
    tab.id = def.id
    tab.def = def
    tab.labelKey = def.label or def.labelKey or def.id
    tab.tooltipText = UI:Text(tab.labelKey)
    tab:SetScript("OnEnter", function(sel)
        if sel.isModernSideTab and sel.HighlightTexture and sel.HighlightTexture.SetShown then sel.HighlightTexture:SetShown(true) end
        if GameTooltip == nil then return end
        GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
        GameTooltip:SetText(UI:Text(sel.labelKey))
        GameTooltip:Show()
    end)

    tab:SetScript("OnLeave", function(sel)
        if sel.isModernSideTab and sel.HighlightTexture and sel.HighlightTexture.SetShown then sel.HighlightTexture:SetShown(false) end
        if GameTooltip then GameTooltip:Hide() end
    end)

    tab:SetTabSelected(false)
    if win and win.SkinSideTab then win:SkinSideTab(tab) end

    return tab
end

local function IsProtectedInCombat(frame)
    if frame == nil then return false end
    if not (InCombatLockdown and InCombatLockdown()) then return false end
    if frame.IsProtected == nil then return false end

    return frame:IsProtected() == true
end

local function GetScrollBottomOffset(scrollFrame)
    if scrollFrame == nil or scrollFrame.GetNumPoints == nil then return 6 end
    for i = 1, scrollFrame:GetNumPoints() do
        local point, _, _, _, y = scrollFrame:GetPoint(i)
        if type(point) == "string" and string.find(point, "BOTTOM", 1, true) and type(y) == "number" then return y end
    end

    return 6
end

local function AnchorSideTabPanel(win, panel)
    if panel == nil then return end
    local bottom = PANEL_BOTTOM
    if win.footer and win.footer:IsShown() and (win.footerHeight or 0) > 0 then
        bottom = PANEL_BOTTOM + win.footerHeight + 4
    end

    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", win, "TOPLEFT", (win.leftInset or 4) + 4, -PANEL_TOP)
    panel:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -PANEL_RIGHT, bottom)
    if panel.scrollBar ~= nil and panel.scrollFrame ~= nil then
        local scrollBottom = GetScrollBottomOffset(panel.scrollFrame)
        local gripLift = win.grip ~= nil and math.max(0, GRIP_INSET - bottom - scrollBottom) or 0
        panel.scrollBar:ClearAllPoints()
        panel.scrollBar:SetPoint("TOPLEFT", panel.scrollFrame, "TOPRIGHT", 6, 0)
        panel.scrollBar:SetPoint("BOTTOMLEFT", panel.scrollFrame, "BOTTOMRIGHT", 6, gripLift)
    end
end

local SetSettingsWidgetsShown

local function SetSettingsWidgetShown(win, frame, shown)
    if frame == nil then return end
    if IsProtectedInCombat(frame) then
        if D4.SafeExec then
            local winName = D4:GetName(win, true)
            if winName == "" then winName = "D4UIWindow" end
            D4:SafeExec(frame, function()
                local wantSettings = (win.activeSideTab == nil or win.activeSideTab == "settings")
                SetSettingsWidgetsShown(win, wantSettings)
                if wantSettings then
                    win:UpdateBodyLayout()
                else
                    win:LayoutSideTabPanels()
                end
            end, winName .. ":SideTabWidgets")
        end

        return
    end

    frame:SetShown(shown)
end

SetSettingsWidgetsShown = function(win, shown)
    SetSettingsWidgetShown(win, win.header, shown)
    SetSettingsWidgetShown(win, win.footer, shown)
    local showNav = shown and (win.GetNavWidth and win:GetNavWidth() > 0 or false)
    SetSettingsWidgetShown(win, win.nav, showNav)
    if win.themeChrome ~= nil and win.themeChrome.navBg ~= nil then win.themeChrome.navBg:SetShown(showNav) end
    SetSettingsWidgetShown(win, win.scrollFrame, shown)
    SetSettingsWidgetShown(win, win.scrollBar, shown)
end

function UI.WindowMixin:SetDiscordUrl(url)
    if type(url) ~= "string" or url == "" then return end
    self.discordUrl = url
    if self.sideTabPanels and self.sideTabPanels.discord and self.sideTabPanels.discord:IsShown() then
        self.sideTabPanels.discord:Refresh()
    end
end

function UI.WindowMixin:SetSupportLinks(links)
    if type(links) ~= "table" then return end
    self.supportLinks = links
    if self.sideTabPanels and self.sideTabPanels.discord and self.sideTabPanels.discord:IsShown() then
        self.sideTabPanels.discord:Refresh()
    end
end

function UI.WindowMixin:GetActiveSideTab()
    return self.activeSideTab or "settings"
end

function UI.WindowMixin:LayoutSideTabPanels()
    if self.sideTabPanels == nil then return end
    local active = self.activeSideTab
    local panel = active and self.sideTabPanels[active] or nil
    if panel and panel:IsShown() then
        AnchorSideTabPanel(self, panel)
        if panel.Layout then panel:Layout() end
        local def = self.sideTabDefs and self.sideTabDefs[active]
        if def and def.onLayout then def.onLayout(panel, self) end
    end
end

function UI.WindowMixin:LayoutSideTabs()
    if self.sideTabs == nil or self.sideTabLayoutSuspended or type(self.sideTabList) ~= "table" then return end
    table.sort(self.sideTabList, function(a, b)
        local oa = a.order or 100
        local ob = b.order or 100
        if oa ~= ob then return oa < ob end

        return (a.insertIndex or 0) < (b.insertIndex or 0)
    end)

    local previous = nil
    local activeStillVisible = false
    for _, def in ipairs(self.sideTabList) do
        local tab = self.sideTabButtons[def.id]
        if tab then
            local visible = true
            if type(def.visible) == "function" then
                visible = def.visible(self) == true
            elseif def.visible == false then
                visible = false
            end

            tab:SetShown(visible)
            if visible then
                if def.id == self.activeSideTab then activeStillVisible = true end
                tab:ClearAllPoints()
                if previous == nil then
                    if tab.isModernSideTab then
                        tab:SetPoint("TOPLEFT", self, "TOPRIGHT", MODERN_TAB_X / MODERN_TAB_SCALE, -MODERN_TAB_TOP / MODERN_TAB_SCALE)
                    else
                        tab:SetPoint("TOPLEFT", self, "TOPRIGHT", CLASSIC_TAB_X, -CLASSIC_TAB_TOP)
                    end
                else
                    local gap = tab.isModernSideTab and (MODERN_TAB_GAP / MODERN_TAB_SCALE) or CLASSIC_TAB_GAP
                    tab:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -gap)
                end

                if type(def.badge) == "function" then
                    local val, r, g, b = def.badge(self)
                    tab:SetTabBadge(val, r, g, b)
                else
                    tab:SetTabBadge(nil)
                end

                previous = tab
            end
        end
    end

    if not activeStillVisible and self.activeSideTab and self.activeSideTab ~= "settings" then
        self:SelectSideTab("settings")
    end
end

function UI.WindowMixin:SelectSideTab(tabId)
    if self.sideTabs == nil then return end
    tabId = tabId or "settings"
    if self.sideTabButtons == nil or self.sideTabButtons[tabId] == nil then tabId = "settings" end
    local def = self.sideTabDefs and self.sideTabDefs[tabId]
    if def and type(def.visible) == "function" and not def.visible(self) then tabId = "settings" end
    self.activeSideTab = tabId
    if UI.CloseDropdowns then UI:CloseDropdowns() end

    for id, btn in pairs(self.sideTabButtons) do
        btn:SetTabSelected(id == tabId)
    end

    self.sideTabPanels = self.sideTabPanels or {}
    for id, panel in pairs(self.sideTabPanels) do
        if id ~= tabId then panel:Hide() end
    end

    if tabId == "settings" then
        SetSettingsWidgetsShown(self, true)
        self:UpdateBodyLayout()
        self:Layout()

        return
    end

    SetSettingsWidgetsShown(self, false)
    self:UpdateInset(0, 0)

    local panel = self.sideTabPanels[tabId]
    if panel == nil and def then
        if type(def.build) == "function" then
            local winName = D4:GetName(self, true)
            local pName = winName ~= "" and (winName .. "SideTabPanel_" .. tostring(tabId)) or nil
            panel = CreateFrame("Frame", pName, self)
            panel:Hide()
            def.build(panel, self)
        elseif type(ST.Builders[tabId]) == "function" then
            panel = ST.Builders[tabId](self)
        end

        self.sideTabPanels[tabId] = panel
    end

    if panel then
        AnchorSideTabPanel(self, panel)
        panel:Show()
        if panel.Refresh then panel:Refresh() end
        if def and type(def.onShow) == "function" then def.onShow(panel, self) end
        if self.SkinPanelControls then self:SkinPanelControls(panel) end
        if panel.Refresh and not panel.d4RefreshHooked and hooksecurefunc ~= nil then
            panel.d4RefreshHooked = true
            hooksecurefunc(panel, "Refresh", function()
                if self.SkinPanelControls then self:SkinPanelControls(panel) end
            end)
        end
    end
end

function UI.WindowMixin:RefreshSideTabs()
    if self.sideTabs == nil then return end
    for id, btn in pairs(self.sideTabButtons or {}) do
        btn.tooltipText = UI:Text(btn.labelKey)
        local def = self.sideTabDefs and self.sideTabDefs[id]
        local panel = self.sideTabPanels and self.sideTabPanels[id]
        if panel and def and type(def.onRefreshLanguage) == "function" then def.onRefreshLanguage(panel, self) end
    end

    self:LayoutSideTabs()
    if self.sideTabPanels then
        local active = self.sideTabPanels[self.activeSideTab]
        if active and active:IsShown() and active.Refresh then active:Refresh() end
    end
end

function UI.WindowMixin:AddSideTab(def)
    if type(def) ~= "table" or type(def.id) ~= "string" or def.id == "" then return nil end
    if not self.sideTabs then self:EnableSideTabs() end
    if self.sideTabDefs[def.id] ~= nil then
        local existing = self.sideTabDefs[def.id]
        for k, v in pairs(def) do
            existing[k] = v
        end

        local btn = self.sideTabButtons[def.id]
        if btn then
            if def.icon then
                btn.iconTexture = def.icon
                if btn.Icon then btn.Icon:SetTexture(def.icon) end
            end

            if def.label or def.labelKey then
                btn.labelKey = def.label or def.labelKey
                btn.tooltipText = UI:Text(btn.labelKey)
            end
        end

        self:LayoutSideTabs()

        return btn
    end

    self.sideTabInsertCount = (self.sideTabInsertCount or 0) + 1
    def.insertIndex = self.sideTabInsertCount
    if def.order == nil then def.order = 45 end
    self.sideTabDefs[def.id] = def
    tinsert(self.sideTabList, def)
    local tab = CreateSideTabButton(self, def)
    self.sideTabButtons[def.id] = tab
    self:LayoutSideTabs()

    return tab
end

function UI.WindowMixin:RemoveSideTab(id)
    if not self.sideTabs or type(id) ~= "string" or id == "settings" then return end
    local btn = self.sideTabButtons and self.sideTabButtons[id]
    if btn then btn:Hide() end
    local panel = self.sideTabPanels and self.sideTabPanels[id]
    if panel then panel:Hide() end
    if self.sideTabDefs then self.sideTabDefs[id] = nil end
    if self.sideTabButtons then self.sideTabButtons[id] = nil end
    if self.sideTabPanels then self.sideTabPanels[id] = nil end
    if type(self.sideTabList) == "table" then
        for i = #self.sideTabList, 1, -1 do
            if self.sideTabList[i].id == id then
                table.remove(self.sideTabList, i)
                break
            end
        end
    end

    if self.activeSideTab == id then self:SelectSideTab("settings") end
    self:LayoutSideTabs()
end

local function EnsureErrorListener(win)
    if win == nil or win.errListenerRegistered then return end
    local reg = _G["D4ErrorsRegistry"]
    if type(reg) ~= "table" or type(reg.AddUIListener) ~= "function" then return end
    win.errListenerRegistered = true
    reg.AddUIListener(function()
        if win.sideTabs then
            win:LayoutSideTabs()
            if win.activeSideTab == "diagnostics" and win.sideTabPanels and win.sideTabPanels.diagnostics and win.sideTabPanels.diagnostics:IsShown() then
                win.sideTabPanels.diagnostics:Refresh()
            end
        end
    end)
end

function UI.WindowMixin:EnableSideTabs(opts)
    if self.sideTabs then return self.sideTabButtons end
    opts = type(opts) == "table" and opts or {}
    self.sideTabs = true
    self.activeSideTab = "settings"
    self.sideTabButtons = {}
    self.sideTabPanels = {}
    self.sideTabDefs = {}
    self.sideTabList = {}
    self.sideTabInsertCount = 0
    if type(opts.discordUrl) == "string" and opts.discordUrl ~= "" then self.discordUrl = opts.discordUrl end
    if type(opts.supportLinks) == "table" then self.supportLinks = opts.supportLinks end

    local builtins = {
        {
            id = "settings",
            label = "LID_SETTINGS",
            icon = SETTINGS_ICON,
            order = 10,
        },
        {
            id = "whatsnew",
            label = "LID_WHATSNEW",
            icon = WHATSNEW_ICON,
            order = 20,
            visible = function(win)
                local hasAny = HasWhatsNewEntries(win)

                return hasAny
            end,
            badge = function(win)
                local _, hasFresh = HasWhatsNewEntries(win)
                if hasFresh then return "dot", 0.35, 0.78, 1 end

                return nil
            end,
        },
        {
            id = "info",
            label = "LID_INFOANDHELP",
            icon = INFO_ICON,
            order = 30,
        },
        {
            id = "diagnostics",
            label = "LID_DIAGNOSTICS",
            icon = DIAGNOSTICS_ICON,
            order = 40,
            badge = function()
                local count = GetOwnErrorCount()
                if count > 0 then return count, 0.9, 0.22, 0.24 end

                return nil
            end,
        },
        {
            id = "discord",
            label = "LID_LINKS",
            icon = DISCORD_ICON,
            order = 50,
        },
        {
            id = "addons",
            label = "LID_OTHERADDONS",
            icon = ADDONS_ICON,
            order = 60,
        },
    }

    self.sideTabLayoutSuspended = true
    for _, def in ipairs(builtins) do
        self:AddSideTab(def)
    end

    self.sideTabLayoutSuspended = false
    self:LayoutSideTabs()
    self.sideTabButtons.settings:SetTabSelected(true)
    self:HookScript("OnShow", function(sel)
        EnsureErrorListener(sel)
        sel:LayoutSideTabs()
    end)

    self:HookScript("OnHide", function(sel)
        if sel.activeSideTab ~= "settings" then sel:SelectSideTab("settings") end
    end)

    self:HookScript("OnSizeChanged", function(sel)
        if sel.activeSideTab and sel.activeSideTab ~= "settings" then sel:LayoutSideTabPanels() end
    end)

    EnsureErrorListener(self)

    return self.sideTabButtons
end

function D4:MaybeSetupSideTabs(win, tab)
    if win == nil or not IsAutoSideTabsWindow(tab) then return nil end

    return win:EnableSideTabs(tab)
end
