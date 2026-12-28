local AddonName, D4 = ...
local REGISTRY_KEY = "D4ErrorsRegistry"

local reg = _G[REGISTRY_KEY]
if type(reg) ~= "table" then
    reg = {
        initialized = false,
        inCapture = false,
        inWrappedHandler = false,
        lastWrappedCaptured = false,
        bugGrabberHooked = false,
        bugGrabberEventHooked = false,
        bugGrabberCallbackHooked = false,
        dbLoaded = false,
        devUnlocked = false,
        trustedDevCache = nil,
        addons = {},
        addonsLower = {},
        addonList = {},
        highestVersions = {},
        rawToEntry = {},
        rawToEntryCount = 0,
        ignoredRaw = {},
        ignoredRawCount = 0,
        byHash = {},
        byAddon = {},
        totalUnique = 0,
        secWindow = 0,
        secCount = 0,
        sentHashes = {},
        settings = {
            D4ERRORS_MMBTN = true,
            D4ERRORS_COMP = true,
            D4ERRORS_DEV_MMBTN = true,
            D4ERRORS_DEV_COMP = true,
            D4ERRORS_DEV_LATEST_ONLY = true,
            D4ERRORS_DEV_SUPPRESS_BLIZZ = true,
        },
        stamps = {},
        devInbox = {},
        devOther = {},
        devOtherRaw = {},
        devOtherRawCount = 0,
        devArchive = {},
        devIgnored = {},
        pendingNeeds = {},
        incomingChunks = {},
        lastAckAt = {},
        lastAnsweredQ = 0,
        lastPullAt = 0,
        reqCounter = 0,
        uploading = {},
        uiListeners = {},
        pendingChannelUpdate = false,
        pendingLeaves = {},
        pendingHides = {},
        lastJoinAt = 0,
        worldEntered = false,
        worldEnteredAt = 0,
        joinDeadline = 0,
        joinRetryScheduled = false,
        moveScheduled = false,
        channelFilterInstalled = false,
        mmUserDB = {},
        mmDevDB = {},
        winPos = {},
        heardHave = {},
        heardNeed = {},
        sendQueue = {},
        sendQueueSet = {},
        sendPumpActive = false,
        lastSendAt = 0,
        inSecWindow = 0,
        inSecCount = 0,
        dbDirty = false,
        saveScheduled = false,
        uiScheduled = false,
        pendingUI = false,
        addonMsgRegistered = false,
        ownShortCache = nil,
        ownServerCache = nil,
        defaultDiscord = "https://discord.gg/UeBsafs",
        addonDiscord = {
            ["achievementsutils"] = "https://discord.gg/TZX4MkbKAe",
            ["armoryutils"] = "https://discord.gg/wg8QrPfuyT",
            ["autoqueue"] = "https://discord.gg/ANzs7J9ZpA",
            ["azerothcompendium"] = "https://discord.gg/k35hthYBAj",
            ["blizztrackerprofiler"] = "https://discord.gg/TqW9gHS84j",
            ["centered"] = "https://discord.gg/Ja7AVgUUNb",
            ["chatutils"] = "https://discord.gg/tbF4eq4sVf",
            ["cooldownmanagerutils"] = "https://discord.gg/EZUCsBfhgY",
            ["cvars"] = "https://discord.gg/bhMKRMCa8d",
            ["d4kir moveandimprove"] = "https://discord.gg/UeBsafs",
            ["darkmode"] = "https://discord.gg/AYB3qR5hQm",
            ["debufftracker"] = "https://discord.gg/WQkPhpJ5BA",
            ["draidframes"] = "https://discord.gg/Cs4H255UzU",
            ["dunitframes"] = "https://discord.gg/GGTwQMjUjN",
            ["emoteswheel"] = "https://discord.gg/SxTnDG6BPy",
            ["eventssounds"] = "https://discord.gg/AP5Ya2qjqH",
            ["expansionutils"] = "https://discord.gg/CSppjSyt8M",
            ["guildhelper"] = "https://discord.gg/m5dsYVnUWU",
            ["healerhelper"] = "https://discord.gg/3Zjmv9GXpg",
            ["healerprotection"] = "https://discord.gg/GsfjVk8Ugn",
            ["highlevelalert"] = "https://discord.gg/xncuPV4P",
            ["improveany"] = "https://discord.gg/AWcDfvcYCN",
            ["interrupttrack"] = "https://discord.gg/qFurNgNqgm",
            ["lfgutils"] = "https://discord.gg/nNeqnEyK6j",
            ["lossofcontrolmessages"] = "https://discord.gg/erdUqggk2P",
            ["maputils"] = "https://discord.gg/RaQas87749",
            ["midnightnameplates"] = "https://discord.gg/QXqHq4GpJX",
            ["missingpower"] = "https://discord.gg/ZyES2uX8Tp",
            ["moveany"] = "https://discord.gg/qxpK6PKYAD",
            ["murlocrpg"] = "https://discord.gg/AEk2pJT7ES",
            ["notebooktodoplaner"] = "https://discord.gg/TMpa43vcsE",
            ["personalresource"] = "https://discord.gg/HCZnVS769k",
            ["rateplayer"] = "https://discord.gg/ZQxaZZnSgA",
            ["specbistooltip"] = "https://discord.gg/SvfCbfZDKp",
            ["streamermode"] = "https://discord.gg/zmSX7WY67y",
            ["tankhelper"] = "https://discord.gg/Ymv5MamPd5",
            ["threatmeter"] = "https://discord.gg/ubr6xnWyvS",
            ["tooltiputils"] = "https://discord.gg/H4vPHky8W8",
            ["trainerspells"] = "https://discord.gg/ccgyNzSnfF",
            ["unitframeutils"] = "https://discord.gg/kKrBgrK9Ru",
            ["worldmappin"] = "https://discord.gg/QDfHYk8GPe",
        },
    }

    function reg.NormalizeDiscordUrl(url)
        if type(url) ~= "string" then return nil end
        local trimmed = url:gsub("^%s+", ""):gsub("%s+$", "")
        if trimmed == "" then return nil end
        if trimmed:sub(1, 8) ~= "https://" and trimmed:sub(1, 7) ~= "http://" then
            trimmed = "https://" .. trimmed
        end

        return trimmed
    end

    function reg.RegisterAddon(name, d4)
        if type(name) ~= "string" or name == "" or reg.addons[name] ~= nil then return end
        local low = string.lower(name)
        local version = "0.0.0"
        if d4 and d4.GetAddonVersion then
            local v = d4:GetAddonVersion()
            if type(v) == "string" and v ~= "" then version = v end
        end

        local icon = d4 and d4.GetAddonIcon and d4:GetAddonIcon() or nil
        local discord = nil
        if d4 and d4.GetAddonMeta then
            discord = reg.NormalizeDiscordUrl(d4:GetAddonMeta("X-Discord"))
        end

        if discord == nil then discord = reg.addonDiscord[low] or reg.defaultDiscord end
        local info = {
            name = name,
            lower = low,
            patSlash = "addons/" .. low .. "/",
            patBack = "addons\\" .. low .. "\\",
            d4 = d4,
            version = version,
            icon = icon,
            discord = discord,
        }

        reg.addons[name] = info
        reg.addonsLower[low] = info
        tinsert(reg.addonList, info)
        if reg.d4 == nil then reg.d4 = d4 end
    end

    _G[REGISTRY_KEY] = reg
end

reg.RegisterAddon(AddonName, D4)

function D4:SetDiscordUrl(url)
    local norm = reg.NormalizeDiscordUrl(url)
    if norm == nil or type(AddonName) ~= "string" or AddonName == "" then return end
    local info = reg.addons[AddonName]
    if info then info.discord = norm end
end

function D4:GetDiscordUrl()
    if type(AddonName) ~= "string" or AddonName == "" then return nil end
    local info = reg.addons[AddonName]
    if info and type(info.discord) == "string" and info.discord ~= "" then return info.discord end
    if reg.GetAddonDiscord then return reg.GetAddonDiscord(AddonName) end

    return nil
end

function D4:GetErrorsRegistry()
    return reg
end

if reg.initialized then return end
reg.initialized = true

local OTHER_TAB_ID = "__OTHER__"
local ARCHIVE_TAB_ID = "__ARCHIVE__"
local ARCHIVE_TTL = 7 * 24 * 60 * 60
local PREFIX = "D4LibErr"
local CHANNEL_DEFAULT = "D4LibErr"
local CHANNEL_PASSWORD = "d4er9271"
local DEV_PW_HASH = "9d328d6db951cbe4"

local DEV_GUIDS = {
    ["Player-6855-0014A410"] = "Dakir Klaue",
    ["Player-6855-0BBEADAA"] = "Dakir Durstig",
    ["Player-6944-001833C7"] = "Dakir Flitzhuf",
    ["Player-6938-011B4142"] = "Xira Mondwächter",
}

local DEV_NAMES = {
    "Dakir Klaue-CAMWOWEURealmPvE",
    "Dakir Durstig-CAMWOWEURealmPvE",
    "Dakir Flitzhuf-CAMWOWEURealmRP",
    "Xira Mondwächter-CAMWOWEURealmPvP",
}

local DEFAULT_DISCORD = reg.defaultDiscord
local ADDON_DISCORD = reg.addonDiscord

local SETTING_KEYS = {
    "D4ERRORS_MMBTN",
    "D4ERRORS_COMP",
    "D4ERRORS_DEV_MMBTN",
    "D4ERRORS_DEV_COMP",
    "D4ERRORS_DEV_LATEST_ONLY",
    "D4ERRORS_DEV_SUPPRESS_BLIZZ",
}

local LIMITS = {
    maxPerSecond = 5,
    maxLocalUnique = 40,
    maxRawToEntry = 200,
    maxIgnoredRaw = 200,
    maxSentStored = 100,
    maxIgnoredHashes = 200,
    maxInbox = 80,
    maxDevOther = 40,
    maxDevArchive = 120,
    pullCooldown = 30,
    answerCooldown = 60,
    ackCooldown = 10,
    needCooldown = 15,
    maxHashesPerPull = 6,
    maxKnownInPull = 22,
    maxPayloadBytes = 900,
    chunkBytes = 190,
    maxChunks = 6,
    maxHeardHave = 3,
    sendInterval = 0.8,
    maxSendQueue = 12,
    maxInboundPerSec = 20,
    maxIncomingChunks = 16,
    chunkTTL = 60,
    saveDebounce = 3.0,
    uiDebounce = 0.25,
}

reg.OTHER_TAB_ID = OTHER_TAB_ID
reg.ARCHIVE_TAB_ID = ARCHIVE_TAB_ID
reg.devArchive = reg.devArchive or {}

function reg.GetAddonDiscord(addonName)
    if type(addonName) ~= "string" or addonName == "" then return nil end
    local low = string.lower(addonName)
    local info = reg.addons[addonName] or reg.addonsLower[low]
    if info and type(info.discord) == "string" and info.discord ~= "" then return info.discord end
    if ADDON_DISCORD[low] then return ADDON_DISCORD[low] end
    if info then return DEFAULT_DISCORD end

    return nil
end

reg.highestVersions = reg.highestVersions or {}

local function ParseVersionTuple(ver)
    if type(ver) ~= "string" then return nil end
    local clean = ver:gsub("^%s+", ""):gsub("%s+$", ""):gsub("^[vV]", "")
    local a, b, c = clean:match("^(%d+)%.(%d+)%.?(%d*)$")
    if a == nil then return nil end

    return tonumber(a) or 0, tonumber(b) or 0, tonumber(c) or 0
end

local function IsVersionOlder(ver, ownVer)
    if ver == ownVer then return false end
    local v1, v2, v3 = ParseVersionTuple(ver)
    local o1, o2, o3 = ParseVersionTuple(ownVer)
    if v1 == nil or o1 == nil then return false end
    if v1 ~= o1 then return v1 < o1 end
    if v2 ~= o2 then return v2 < o2 end

    return v3 < o3
end

local function PickHigherVersion(a, b)
    if ParseVersionTuple(b) == nil then return a end
    if a == nil or ParseVersionTuple(a) == nil then return b end
    if IsVersionOlder(a, b) then return b end

    return a
end

local function RecordKnownVersion(addonName, ver)
    if type(addonName) ~= "string" or addonName == "" then return false end
    if ParseVersionTuple(ver) == nil then return false end
    local low = string.lower(addonName)
    local cur = reg.highestVersions[low]
    if cur == nil or IsVersionOlder(cur, ver) then
        reg.highestVersions[low] = ver
        return cur ~= nil
    end

    return false
end

local function GetMetadataVersion(addonName)
    if type(addonName) ~= "string" or addonName == "" then return nil end
    if C_AddOns and C_AddOns.GetAddOnMetadata then
        local ok, v = pcall(C_AddOns.GetAddOnMetadata, addonName, "Version")
        if ok and type(v) == "string" and v ~= "" then return v end
    elseif GetAddOnMetadata then
        local ok, v = pcall(GetAddOnMetadata, addonName, "Version")
        if ok and type(v) == "string" and v ~= "" then return v end
    end

    return nil
end

function reg.GetOwnAddonVersion(addonName)
    if type(addonName) ~= "string" or addonName == "" then return nil end
    local low = string.lower(addonName)
    local vReg = _G["D4VersionsRegistry"]
    if type(vReg) == "table" and type(vReg.byLower) == "table" then
        local vEntry = vReg.byLower[low]
        if vEntry and type(vEntry.version) == "string" and vEntry.version ~= "" then return vEntry.version end
    end

    local info = reg.addons[addonName] or reg.addonsLower[low]
    if info then
        if info.d4 and info.d4.GetVersion then
            local v = info.d4:GetVersion(info.name)
            if type(v) == "string" and v ~= "" then return v end
        end

        if type(info.version) == "string" and info.version ~= "" and info.version ~= "0.0.0" then return info.version end
    end

    local metaVer = GetMetadataVersion(addonName)
    if metaVer ~= nil and metaVer ~= "0.0.0" then return metaVer end

    return nil
end

function reg.GetLatestAddonVersion(addonName)
    if type(addonName) ~= "string" or addonName == "" then return nil end
    local low = string.lower(addonName)
    local best = PickHigherVersion(nil, reg.GetOwnAddonVersion(addonName))
    local vReg = _G["D4VersionsRegistry"]
    if type(vReg) == "table" and type(vReg.byLower) == "table" then
        local vEntry = vReg.byLower[low]
        if vEntry then
            best = PickHigherVersion(best, vEntry.highestVersion)
            best = PickHigherVersion(best, vEntry.version)
        end
    end

    best = PickHigherVersion(best, reg.highestVersions[low])
    for _, entry in pairs(reg.devInbox) do
        if type(entry.addon) == "string" and string.lower(entry.addon) == low then
            best = PickHigherVersion(best, entry.version)
        end
    end

    return best
end

function reg.IsCurrentAddonVersion(addonName, ver)
    local latestVer = reg.GetLatestAddonVersion(addonName)
    if latestVer == nil then return true end
    if type(ver) ~= "string" or ver == "" or ver == "0.0.0" then return false end

    return not IsVersionOlder(ver, latestVer)
end

local function Hash32(str, seed, mult)
    local h = seed or 5381
    local m = mult or 33
    for i = 1, #str do
        h = (h * m + string.byte(str, i)) % 4294967296
    end

    return h
end

local function HashPassword(pw)
    if type(pw) ~= "string" then return "" end
    local s = "D4ErrSalt2026#92:" .. pw
    local h1 = 5381
    local h2 = 2166136261
    for r = 1, 256 do
        local step = s .. ":" .. r .. ":" .. h1 .. ":" .. h2
        h1 = Hash32(step, h1, 33)
        h2 = Hash32(h2 .. ":" .. step, h2, 65599)
    end

    return string.format("%08x%08x", h1, h2)
end

local function NormalizeErrorText(text)
    if type(text) ~= "string" then return "" end
    local s = text
    s = s:gsub("|c%x%x%x%x%x%x%x%x", "")
    s = s:gsub("|r", "")
    s = s:gsub("0[xX]%x+", "0xX")
    s = s:gsub("table: %x+", "table: X")
    s = s:gsub("function: %x+", "function: X")
    s = s:gsub("userdata: %x+", "userdata: X")
    s = s:gsub("00000[0-9A-Fa-f]+", "0xX")
    s = s:gsub("%s+", " ")

    return s
end

local function Shorten(text, maxLen)
    if type(text) ~= "string" then return "" end
    if #text <= maxLen then return text end

    return string.sub(text, 1, maxLen - 3) .. "..."
end

local function CleanStack(stack)
    if type(stack) ~= "string" or stack == "" then return "" end
    local out = {}
    for line in stack:gmatch("[^\r\n]+") do
        local low = string.lower(line)
        if not low:find("d4errors.lua", 1, true) and not low:find("d4errorsui.lua", 1, true) and not low:find("buggrabber", 1, true) then
            local trimmed = line:gsub("^%s+", ""):gsub("%s+$", "")
            if trimmed ~= "" then
                tinsert(out, trimmed)
                if #out >= 8 then break end
            end
        end
    end

    return table.concat(out, "\n")
end

local function CaptureLocals(preLocals)
    local d4 = reg.d4
    if type(preLocals) == "string" and (d4 == nil or not d4.CanAccessValue or d4:CanAccessValue(preLocals)) then
        local trimmed = preLocals:gsub("^%s+", ""):gsub("%s+$", "")
        if trimmed ~= "" then return Shorten(trimmed, 700) end
    end

    if type(debuglocals) ~= "function" then return nil end
    for level = 4, 6 do
        local ok, loc = pcall(debuglocals, level)
        if ok and type(loc) == "string" and (d4 == nil or not d4.CanAccessValue or d4:CanAccessValue(loc)) then
            local trimmed = loc:gsub("^%s+", ""):gsub("%s+$", "")
            if trimmed ~= "" then return Shorten(trimmed, 700) end
        end
    end

    return nil
end

local function FirstStackLines(stack)
    if type(stack) ~= "string" or stack == "" then return "" end
    local out = {}
    for line in stack:gmatch("[^\r\n]+") do
        tinsert(out, NormalizeErrorText(line))
        if #out >= 2 then break end
    end

    return table.concat(out, "|")
end

local function ComputeErrorHash(addonName, version, rawMsg, cleanedStack)
    local normMsg = NormalizeErrorText(rawMsg)
    local topStack = FirstStackLines(cleanedStack)
    local sig = addonName .. "|" .. (version or "0.0.0") .. "|" .. normMsg .. "|" .. topStack

    return string.format("%08x", Hash32(sig, 2166136261, 65599))
end

local function IsInternalCatcherLine(low)
    return low:find("d4errors.lua", 1, true) ~= nil or low:find("d4errorsui.lua", 1, true) ~= nil or low:find("buggrabber", 1, true) ~= nil
end

local function IsMissingFileLoadWarning(msg)
    if type(msg) ~= "string" then return false end
    local low = string.lower(msg)
    if not low:find("lua_warning:", 1, true) then return false end
    if not low:find("error loading ", 1, true) then return false end

    return low:find("interface/addons/", 1, true) ~= nil or low:find("interface\\addons\\", 1, true) ~= nil
end

local function MatchAddonFromText(text)
    if type(text) ~= "string" or text == "" then return nil end
    for line in text:gmatch("[^\r\n]+") do
        local low = string.lower(line)
        if not IsInternalCatcherLine(low) and (low:find("addons/", 1, true) or low:find("addons\\", 1, true)) then
            local norm = low:gsub("\\", "/")
            for folder in norm:gmatch("addons/([^/]+)/") do
                if folder:sub(1, 9) ~= "blizzard_" then
                    return reg.addonsLower[folder]
                end
            end
        end
    end

    return nil
end

local function ScanLineForSource(line)
    local norm = line:gsub("\\", "/")
    local normLow = string.lower(norm)
    local blizz = nil
    local pos = 1
    while true do
        local s, e = normLow:find("addons/", pos, true)
        if s == nil then break end
        local slash = norm:find("/", e + 1, true)
        if slash == nil then break end
        local folder = norm:sub(e + 1, slash - 1)
        if folder ~= "" then
            if string.lower(folder):sub(1, 9) ~= "blizzard_" then return folder, blizz end
            if blizz == nil then blizz = folder end
        end

        pos = slash + 1
    end

    if blizz == nil then blizz = norm:match("%[?(Blizzard_[%w_]+)/") end

    return nil, blizz
end

local function ScanOtherSource(text)
    if type(text) ~= "string" or text == "" then return nil, nil end
    local blizz = nil
    for line in text:gmatch("[^\r\n]+") do
        local low = string.lower(line)
        if not IsInternalCatcherLine(low) then
            local third, lineBlizz = ScanLineForSource(line)
            if third then return third, blizz or lineBlizz end
            if blizz == nil and lineBlizz then blizz = lineBlizz end
        end
    end

    return nil, blizz
end

local function DetectOtherSource(rawKey, cleanedStack)
    local third, blizz = ScanOtherSource(rawKey)
    if third then return third end
    local thirdStack, blizzStack = ScanOtherSource(cleanedStack)
    if thirdStack then return thirdStack end
    local firstBlizz = blizz or blizzStack
    if type(rawKey) == "string" and rawKey:sub(1, 9) == "[string \"" then
        if firstBlizz == "Blizzard_ChatFrameBase" or (type(cleanedStack) == "string" and cleanedStack:find("RunScript", 1, true)) then
            return "/run"
        end

        return firstBlizz or "Script"
    end

    if firstBlizz then return firstBlizz end

    return "Other"
end

local function GetFlavorLabel()
    local d4 = reg.d4
    if d4 and d4.IsForever and d4:IsForever() then return "Forever" end
    if d4 and d4.IsTitanReforged and d4:IsTitanReforged() then return "Titan" end
    if d4 and d4.GetWoWBuild then return d4:GetWoWBuild() end

    return "WOW"
end

local function GetBuildString()
    if GetBuildInfo then
        local ver, build, _, toc = GetBuildInfo()
        return tostring(ver or "?") .. "." .. tostring(build or "?") .. " (" .. tostring(toc or "?") .. ")"
    end

    return "?"
end

local function GetServerID(guid)
    if type(guid) ~= "string" then return nil end
    if reg.d4 and reg.d4.CanAccessValue and not reg.d4:CanAccessValue(guid) then return nil end

    return guid:match("^Player%-(%d+)%-")
end

local function GetOwnRealm()
    local d4 = reg.d4
    local realm = GetNormalizedRealmName and GetNormalizedRealmName()
    if (d4 == nil or d4:CanAccessValue(realm)) and type(realm) == "string" and realm ~= "" then return realm end
    realm = GetRealmName and GetRealmName()
    if (d4 == nil or d4:CanAccessValue(realm)) and type(realm) == "string" and realm ~= "" then return realm:gsub("%s", "") end

    return ""
end

local function NormalizeRealm(realm)
    if type(realm) ~= "string" then return "" end
    local clean = string.lower(realm:gsub("%s", ""))
    if clean:sub(1, 6) == "camwow" then return clean:gsub("%d+", "") end

    return clean
end

local function RealmsMatch(a, b)
    local na = NormalizeRealm(a)
    local nb = NormalizeRealm(b)
    if na == "" or nb == "" then return false end

    return na == nb
end

local function SplitSenderName(name)
    if type(name) ~= "string" or name == "" then return nil, "" end
    local short, realm = name:match("^(.-)%-(.*)$")
    if short then return string.lower(short), string.lower(realm:gsub("%s", "")) end

    return string.lower(name), ""
end

local function GetOwnShortName()
    if reg.ownShortCache and reg.ownShortCache ~= "" then return reg.ownShortCache end
    local d4 = reg.d4
    local getName = UnitNameUnmodified or UnitName
    if not getName then return "" end
    local name, surname = getName("player")
    if d4 and d4.CanAccessValues and not d4:CanAccessValues(name, surname) then return "" end
    if type(name) ~= "string" or name == "" then return "" end
    if d4 and d4.IsForever and d4:IsForever() and not name:find(" ", 1, true) and type(surname) == "string" and surname ~= "" then
        name = name .. " " .. surname
    end

    reg.ownShortCache = name
    return name
end

local function GetOwnServerID()
    if reg.ownServerCache ~= nil then return reg.ownServerCache end
    local sid = GetServerID(UnitGUID and UnitGUID("player"))
    if sid ~= nil then reg.ownServerCache = sid end

    return sid
end

local function PruneTimestampMap(map, maxEntries)
    if type(map) ~= "table" then return end
    local keys = {}
    for k in pairs(map) do
        tinsert(keys, k)
    end

    if #keys <= maxEntries then return end
    table.sort(keys, function(a, b) return (tonumber(map[a]) or 0) > (tonumber(map[b]) or 0) end)
    for i = maxEntries + 1, #keys do
        map[keys[i]] = nil
    end
end

local function PruneInbox(inbox, maxEntries)
    if type(inbox) ~= "table" then return end
    local keys = {}
    for k in pairs(inbox) do
        tinsert(keys, k)
    end

    if #keys <= maxEntries then return end
    table.sort(keys, function(a, b)
        local ea, eb = inbox[a], inbox[b]
        return (ea and ea.lastTime or 0) > (eb and eb.lastTime or 0)
    end)

    for i = maxEntries + 1, #keys do
        inbox[keys[i]] = nil
    end
end

local function CollectDBs()
    local seen = {}
    local list = {}
    local shared = _G["D4SharedSettingsRegistry"]
    if type(shared) == "table" and type(shared.entries) == "table" then
        for i = 1, #shared.entries do
            local entry = shared.entries[i]
            if type(entry) == "table" and type(entry.getDB) == "function" then
                local ok, db = pcall(entry.getDB)
                if ok and type(db) == "table" and not seen[db] then
                    seen[db] = true
                    tinsert(list, db)
                end
            end
        end
    end

    for i = 1, #reg.addonList do
        local info = reg.addonList[i]
        if info.d4 and info.d4.GetDbTab then
            local db = info.d4:GetDbTab()
            if type(db) == "table" and not seen[db] then
                seen[db] = true
                tinsert(list, db)
            end
        end
    end

    return list
end

local function HasAnyEntry(tbl)
    if type(tbl) ~= "table" then return false end

    return next(tbl) ~= nil
end

local function CopyInboxEntry(src)
    local senders = {}
    if type(src.senders) == "table" then
        for k, v in pairs(src.senders) do
            senders[k] = v
        end
    end

    local locals = type(src.locals) == "string" and src.locals ~= "" and src.locals or nil

    return {
        hash = src.hash,
        addon = src.addon,
        version = src.version,
        flavor = src.flavor,
        build = src.build,
        locale = src.locale,
        msg = src.msg,
        stack = src.stack,
        locals = locals,
        players = src.players or 1,
        totalCount = src.totalCount or 1,
        firstTime = src.firstTime or 0,
        lastTime = src.lastTime or 0,
        unread = src.unread == true,
        senders = senders,
    }
end

local function CopyLocalEntry(src)
    local locals = type(src.locals) == "string" and src.locals ~= "" and src.locals or nil

    return {
        hash = src.hash,
        addon = src.addon,
        version = src.version,
        kind = src.kind or "LUA",
        msg = src.msg,
        stack = src.stack,
        locals = locals,
        flavor = src.flavor,
        build = src.build,
        locale = src.locale,
        count = src.count or 1,
        firstTime = src.firstTime or 0,
        lastTime = src.lastTime or 0,
        sent = src.sent == true,
    }
end

local function CopyOtherEntry(src)
    local locals = type(src.locals) == "string" and src.locals ~= "" and src.locals or nil

    return {
        hash = src.hash,
        addon = OTHER_TAB_ID,
        source = src.source or "Other",
        kind = src.kind or "LUA",
        msg = src.msg,
        stack = src.stack,
        locals = locals,
        flavor = src.flavor,
        build = src.build,
        locale = src.locale,
        count = src.count or 1,
        firstTime = src.firstTime or 0,
        lastTime = src.lastTime or 0,
        unread = src.unread == true,
        isOther = true,
    }
end

local function CopyArchiveEntry(src, archivedAt, wasIgnored)
    local isOther = src.isOther == true
    local copy = isOther and CopyOtherEntry(src) or CopyInboxEntry(src)
    if type(src.locals) == "string" and src.locals ~= "" then copy.locals = src.locals end
    copy.archivedAt = tonumber(archivedAt) or tonumber(src.archivedAt) or time()
    copy.wasIgnored = wasIgnored == true or src.wasIgnored == true
    copy.unread = false

    return copy
end

local function PruneDevArchive()
    if type(reg.devArchive) ~= "table" then
        reg.devArchive = {}
        return
    end

    local cutoff = time() - ARCHIVE_TTL
    local keys = {}
    for h, entry in pairs(reg.devArchive) do
        local ts = type(entry) == "table" and (tonumber(entry.archivedAt) or tonumber(entry.lastTime) or 0) or 0
        if type(entry) ~= "table" or ts < cutoff then
            reg.devArchive[h] = nil
        else
            tinsert(keys, h)
        end
    end

    if #keys <= LIMITS.maxDevArchive then return end
    table.sort(keys, function(a, b)
        local ea, eb = reg.devArchive[a], reg.devArchive[b]

        return (ea and ea.archivedAt or 0) > (eb and eb.archivedAt or 0)
    end)

    for i = LIMITS.maxDevArchive + 1, #keys do
        reg.devArchive[keys[i]] = nil
    end
end

local function ArchiveDevEntry(entry, wasIgnored)
    if type(entry) ~= "table" or type(entry.hash) ~= "string" or entry.hash == "" then return end
    if not reg.IsDeveloperUnlocked() then return end
    local now = time()
    local cur = reg.devArchive[entry.hash]
    local copy = CopyArchiveEntry(entry, now, wasIgnored)
    if cur ~= nil then
        copy.firstTime = (cur.firstTime and cur.firstTime > 0 and copy.firstTime and copy.firstTime > 0) and math.min(cur.firstTime, copy.firstTime) or (copy.firstTime or cur.firstTime or 0)
        copy.lastTime = math.max(cur.lastTime or 0, copy.lastTime or 0)
        if copy.isOther then
            copy.count = math.max(cur.count or 1, copy.count or 1)
        else
            copy.totalCount = math.max(cur.totalCount or 1, copy.totalCount or 1)
            copy.players = math.max(cur.players or 1, copy.players or 1)
        end
    end

    reg.devArchive[entry.hash] = copy
end

local function PruneDevOther()
    local keys = {}
    for h in pairs(reg.devOther) do
        tinsert(keys, h)
    end

    if #keys <= LIMITS.maxDevOther then return end
    table.sort(keys, function(a, b)
        local ea, eb = reg.devOther[a], reg.devOther[b]
        if (ea and ea.thisSession == true) ~= (eb and eb.thisSession == true) then
            return ea and ea.thisSession == true
        end

        return (ea and ea.lastTime or 0) > (eb and eb.lastTime or 0)
    end)

    local drop = {}
    for i = LIMITS.maxDevOther + 1, #keys do
        local h = keys[i]
        drop[h] = true
        reg.devOther[h] = nil
    end

    local rawCount = 0
    for rawKey, entry in pairs(reg.devOtherRaw) do
        if drop[entry.hash] then
            reg.devOtherRaw[rawKey] = nil
        else
            rawCount = rawCount + 1
        end
    end

    reg.devOtherRawCount = rawCount
end

local function PruneLocalErrors()
    local keys = {}
    for h in pairs(reg.byHash) do
        tinsert(keys, h)
    end

    if #keys <= LIMITS.maxLocalUnique then return end
    table.sort(keys, function(a, b)
        local ea, eb = reg.byHash[a], reg.byHash[b]
        if (ea and ea.thisSession == true) ~= (eb and eb.thisSession == true) then
            return ea and ea.thisSession == true
        end

        return (ea and ea.lastTime or 0) > (eb and eb.lastTime or 0)
    end)

    local drop = {}
    for i = LIMITS.maxLocalUnique + 1, #keys do
        local h = keys[i]
        drop[h] = true
        reg.byHash[h] = nil
    end

    for addonName, bucket in pairs(reg.byAddon) do
        for i = #bucket, 1, -1 do
            if drop[bucket[i].hash] then tremove(bucket, i) end
        end

        if #bucket == 0 then reg.byAddon[addonName] = nil end
    end

    local rawCount = 0
    for rawKey, entry in pairs(reg.rawToEntry) do
        if drop[entry.hash] then
            reg.rawToEntry[rawKey] = nil
        else
            rawCount = rawCount + 1
        end
    end

    reg.rawToEntryCount = rawCount
    reg.totalUnique = LIMITS.maxLocalUnique
end

local function CopyWinLayout(src)
    if type(src) ~= "table" then return nil end
    local w = tonumber(src.width)
    local h = tonumber(src.height)
    local x = tonumber(src.x)
    local y = tonumber(src.y)
    if w == nil or h == nil or x == nil or y == nil then return nil end
    if w < 200 or h < 150 then return nil end
    local point = type(src.point) == "string" and src.point ~= "" and src.point or "CENTER"
    local relPoint = type(src.relPoint) == "string" and src.relPoint ~= "" and src.relPoint or point

    return {
        point = point,
        relPoint = relPoint,
        x = math.floor(x + 0.5),
        y = math.floor(y + 0.5),
        width = math.floor(w + 0.5),
        height = math.floor(h + 0.5),
        stamp = tonumber(src.stamp) or 0,
    }
end

function reg.GetWindowLayout(key)
    if type(key) ~= "string" then return nil end

    return reg.winPos[key]
end

function reg.SetWindowLayout(key, layout)
    if type(key) ~= "string" then return end
    local copy = CopyWinLayout(layout)
    if copy == nil then return end
    local prev = reg.winPos[key]
    local prevStamp = prev and tonumber(prev.stamp) or 0
    copy.stamp = math.max(time(), prevStamp + 1)
    reg.winPos[key] = copy
    reg.SaveDB()
end

function reg.SaveDB()
    reg.dbDirty = false
    local dbs = CollectDBs()
    if #dbs == 0 then return end
    PruneTimestampMap(reg.sentHashes, LIMITS.maxSentStored)
    PruneTimestampMap(reg.devIgnored, LIMITS.maxIgnoredHashes)
    PruneInbox(reg.devInbox, LIMITS.maxInbox)
    PruneDevOther()
    PruneDevArchive()
    PruneLocalErrors()
    local isDev = reg.IsDeveloperUnlocked()
    if not isDev then reg.devArchive = {} end
    local hasInbox = HasAnyEntry(reg.devInbox)
    local hasOther = HasAnyEntry(reg.devOther)
    local hasArchive = isDev and HasAnyEntry(reg.devArchive)
    local hasIgnored = HasAnyEntry(reg.devIgnored)
    local hasLocal = HasAnyEntry(reg.byHash)
    local hasSent = HasAnyEntry(reg.sentHashes)
    local hasWinPos = HasAnyEntry(reg.winPos)
    for i = 1, #dbs do
        local db = dbs[i]
        db.D4ERRORS = db.D4ERRORS or {}
        local store = db.D4ERRORS
        store.settings = store.settings or {}
        store.stamps = store.stamps or {}
        for j = 1, #SETTING_KEYS do
            local key = SETTING_KEYS[j]
            store.settings[key] = reg.settings[key] ~= false
            store.stamps[key] = reg.stamps[key] or 0
        end

        if reg.devUnlocked then
            store.devUnlocked = true
        else
            store.devUnlocked = nil
        end

        if reg.mmUserDB and type(reg.mmUserDB.minimapPos) == "number" then
            store.mmUserPos = reg.mmUserDB.minimapPos
        end

        if reg.mmDevDB and type(reg.mmDevDB.minimapPos) == "number" then
            store.mmDevPos = reg.mmDevDB.minimapPos
        end

        if i == 1 then
            if hasSent then
                store.sent = {}
                for h, ts in pairs(reg.sentHashes) do
                    store.sent[h] = ts
                end
            else
                store.sent = nil
            end

            if hasWinPos then
                store.winPos = {}
                for k, lay in pairs(reg.winPos) do
                    local copy = CopyWinLayout(lay)
                    if copy then store.winPos[k] = copy end
                end
            else
                store.winPos = nil
            end

            if hasIgnored then
                store.ignored = {}
                for h, ts in pairs(reg.devIgnored) do
                    store.ignored[h] = ts
                end
            else
                store.ignored = nil
            end

            if hasInbox then
                store.inbox = {}
                for h, entry in pairs(reg.devInbox) do
                    store.inbox[h] = CopyInboxEntry(entry)
                end
            else
                store.inbox = nil
            end

            if hasOther then
                store.devOther = {}
                for h, entry in pairs(reg.devOther) do
                    store.devOther[h] = CopyOtherEntry(entry)
                end
            else
                store.devOther = nil
            end

            if hasArchive then
                store.devArchive = {}
                for h, entry in pairs(reg.devArchive) do
                    store.devArchive[h] = CopyArchiveEntry(entry)
                end
            else
                store.devArchive = nil
            end

            if hasLocal then
                store.localErrors = {}
                for h, entry in pairs(reg.byHash) do
                    store.localErrors[h] = CopyLocalEntry(entry)
                end
            else
                store.localErrors = nil
            end
        else
            store.sent = nil
            store.winPos = nil
            store.ignored = nil
            store.inbox = nil
            store.devOther = nil
            store.devArchive = nil
            store.localErrors = nil
        end
    end
end

function reg.ScheduleSaveDB()
    reg.dbDirty = true
    if reg.saveScheduled then return end
    if C_Timer and C_Timer.After then
        reg.saveScheduled = true
        C_Timer.After(LIMITS.saveDebounce, function()
            reg.saveScheduled = false
            if reg.dbDirty then reg.SaveDB() end
        end)
    else
        reg.SaveDB()
    end
end

local function MergeStoreSettings(store)
    if type(store.settings) ~= "table" then return end
    local stamps = type(store.stamps) == "table" and store.stamps or {}
    for j = 1, #SETTING_KEYS do
        local key = SETTING_KEYS[j]
        if store.settings[key] ~= nil then
            local stamp = tonumber(stamps[key]) or 0
            local curStamp = tonumber(reg.stamps[key]) or -1
            if stamp > curStamp or (stamp == curStamp and store.settings[key] == false) then
                reg.settings[key] = store.settings[key] ~= false
                reg.stamps[key] = stamp
            end
        end
    end
end

local function MergeStoreInbox(store)
    if type(store.inbox) ~= "table" then return end
    for h, entry in pairs(store.inbox) do
        if type(h) == "string" and type(entry) == "table" and not reg.devIgnored[h] then
            RecordKnownVersion(entry.addon, entry.version)
            local cur = reg.devInbox[h]
            if cur == nil or (entry.lastTime or 0) > (cur.lastTime or 0) then
                reg.devInbox[h] = CopyInboxEntry(entry)
            end
        end
    end
end

local function MergeStoreDevOther(store)
    if type(store.devOther) ~= "table" then return end
    for h, entry in pairs(store.devOther) do
        if type(h) == "string" and type(entry) == "table" then
            local cur = reg.devOther[h]
            if cur == nil then
                local copy = CopyOtherEntry(entry)
                copy.hash = h
                copy.thisSession = false
                reg.devOther[h] = copy
            elseif (entry.lastTime or 0) > (cur.lastTime or 0) then
                cur.count = math.max(cur.count or 1, entry.count or 1)
                cur.lastTime = entry.lastTime
            end
        end
    end

    PruneDevOther()
end

local function MergeStoreDevArchive(store)
    if type(store.devArchive) ~= "table" then return end
    local cutoff = time() - ARCHIVE_TTL
    for h, entry in pairs(store.devArchive) do
        if type(h) == "string" and type(entry) == "table" then
            local ts = tonumber(entry.archivedAt) or tonumber(entry.lastTime) or 0
            if ts >= cutoff then
                local cur = reg.devArchive[h]
                if cur == nil or ts > (cur.archivedAt or 0) then
                    local copy = CopyArchiveEntry(entry, ts, entry.wasIgnored)
                    copy.hash = h
                    reg.devArchive[h] = copy
                end
            end
        end
    end

    PruneDevArchive()
end

local function MergeStoreWinPos(store)
    if type(store.winPos) ~= "table" then return end
    for k, lay in pairs(store.winPos) do
        local copy = CopyWinLayout(lay)
        if copy then
            local cur = reg.winPos[k]
            if cur == nil or (copy.stamp or 0) > (cur.stamp or 0) then
                reg.winPos[k] = copy
            end
        end
    end
end

local function MergeStoreLocalErrors(store)
    if type(store.localErrors) ~= "table" then return end
    local isDev = reg.IsDeveloperUnlocked()
    for h, entry in pairs(store.localErrors) do
        if type(h) == "string" and type(entry) == "table" and type(entry.addon) == "string" and entry.addon ~= "" and (isDev or not IsMissingFileLoadWarning(entry.msg)) then
            local cur = reg.byHash[h]
            if cur == nil then
                local copy = CopyLocalEntry(entry)
                copy.hash = h
                copy.thisSession = false
                if reg.sentHashes[h] ~= nil then copy.sent = true end
                reg.byHash[h] = copy
                reg.byAddon[copy.addon] = reg.byAddon[copy.addon] or {}
                tinsert(reg.byAddon[copy.addon], copy)
                reg.totalUnique = reg.totalUnique + 1
            elseif (entry.lastTime or 0) > (cur.lastTime or 0) then
                cur.count = math.max(cur.count or 1, entry.count or 1)
                cur.lastTime = entry.lastTime
                if entry.sent then cur.sent = true end
            end
        end
    end

    PruneLocalErrors()
end

function reg.LoadDB()
    local dbs = CollectDBs()
    if #dbs == 0 then return false end
    for i = 1, #dbs do
        local store = dbs[i].D4ERRORS
        if type(store) == "table" then
            MergeStoreSettings(store)
            if type(store.sent) == "table" then
                for h, ts in pairs(store.sent) do
                    if type(h) == "string" and (reg.sentHashes[h] == nil or (tonumber(ts) or 0) > (tonumber(reg.sentHashes[h]) or 0)) then
                        reg.sentHashes[h] = tonumber(ts) or time()
                    end
                end
            end

            if store.devUnlocked == true then reg.devUnlocked = true end
            if type(store.ignored) == "table" then
                for h, ts in pairs(store.ignored) do
                    if type(h) == "string" then
                        reg.devIgnored[h] = math.max(tonumber(reg.devIgnored[h]) or 0, tonumber(ts) or time())
                    end
                end
            end

            if type(store.mmUserPos) == "number" and reg.mmUserDB.minimapPos == nil then
                reg.mmUserDB.minimapPos = store.mmUserPos
            end

            if type(store.mmDevPos) == "number" and reg.mmDevDB.minimapPos == nil then
                reg.mmDevDB.minimapPos = store.mmDevPos
            end

            MergeStoreWinPos(store)
        end
    end

    local isDev = reg.IsDeveloperUnlocked()
    for i = 1, #dbs do
        local store = dbs[i].D4ERRORS
        if type(store) == "table" then
            MergeStoreInbox(store)
            MergeStoreDevOther(store)
            if isDev then MergeStoreDevArchive(store) end
            MergeStoreLocalErrors(store)
        end
    end

    if isDev then
        PruneDevArchive()
        reg.ignoredRaw = {}
        reg.ignoredRawCount = 0
    else
        reg.devArchive = {}
    end

    for h, entry in pairs(reg.byHash) do
        if reg.sentHashes[h] ~= nil then entry.sent = true end
    end

    reg.dbLoaded = true
    reg.NotifyUI()
    return true
end

function reg.GetSetting(key)
    return reg.settings[key] ~= false
end

function reg.SetSetting(key, value)
    local on = value ~= false
    reg.settings[key] = on
    local cur = tonumber(reg.stamps[key]) or 0
    reg.stamps[key] = math.max(time(), cur + 1)
    reg.SaveDB()
    reg.NotifyUI(true)
end

function reg.AddUIListener(fn)
    if type(fn) == "function" then tinsert(reg.uiListeners, fn) end
end

function reg.NotifyUI(immediate)
    if InCombatLockdown and InCombatLockdown() then
        reg.pendingUI = true
        return
    end

    if immediate or not (C_Timer and C_Timer.After) then
        reg.pendingUI = false
        reg.uiScheduled = false
        for i = 1, #reg.uiListeners do
            pcall(reg.uiListeners[i])
        end

        return
    end

    if reg.uiScheduled then return end
    reg.uiScheduled = true
    C_Timer.After(LIMITS.uiDebounce, function()
        reg.uiScheduled = false
        if InCombatLockdown and InCombatLockdown() then
            reg.pendingUI = true
            return
        end

        reg.pendingUI = false
        for i = 1, #reg.uiListeners do
            pcall(reg.uiListeners[i])
        end
    end)
end

local function IsDeveloperOnOwnServer(short)
    local ownServer = GetOwnServerID()
    if ownServer == nil then return false end
    for guid, devName in pairs(DEV_GUIDS) do
        if GetServerID(guid) == ownServer and string.lower(devName) == short then return true end
    end

    return false
end

function reg.IsTrustedDeveloper()
    if reg.trustedDevCache ~= nil then return reg.trustedDevCache end
    local d4 = reg.d4
    local guid = UnitGUID and UnitGUID("player")
    local validGuid = guid and (d4 == nil or d4:CanAccessValue(guid)) and type(guid) == "string" and guid ~= ""
    if validGuid and DEV_GUIDS[guid] then
        reg.trustedDevCache = true
        return true
    end

    local ownShort = GetOwnShortName()
    local ownRealm = GetOwnRealm()
    if ownShort == "" then return false end
    local shortLow = string.lower(ownShort)
    local realmNorm = NormalizeRealm(ownRealm)
    local nameMatched = false
    for i = 1, #DEV_NAMES do
        local devShort, devRealm = SplitSenderName(DEV_NAMES[i])
        if shortLow == devShort then
            nameMatched = true
            if devRealm == "" or realmNorm == "" or RealmsMatch(ownRealm, devRealm) then
                if realmNorm ~= "" or devRealm == "" then reg.trustedDevCache = true end
                return true
            end
        end
    end

    if validGuid and (not nameMatched or realmNorm ~= "") then
        reg.trustedDevCache = false
    end

    return false
end

function reg.IsDeveloperUnlocked()
    return reg.IsTrustedDeveloper() or reg.devUnlocked == true
end

function reg.TryUnlockDeveloper(password)
    if type(password) ~= "string" or password == "" then return false end
    if HashPassword(password) ~= DEV_PW_HASH then return false end
    reg.devUnlocked = true
    reg.ignoredRaw = {}
    reg.ignoredRawCount = 0
    reg.SaveDB()
    reg.NotifyUI(true)
    return true
end

function reg.IsDeveloperSender(sender)
    local short, realm = SplitSenderName(sender)
    if short == nil then return false end
    local ownRealm = GetOwnRealm()
    if (realm == "" or RealmsMatch(realm, ownRealm)) and IsDeveloperOnOwnServer(short) then return true end
    if realm == "" then realm = ownRealm end
    if NormalizeRealm(realm) == "" then return false end
    for i = 1, #DEV_NAMES do
        local devShort, devRealm = SplitSenderName(DEV_NAMES[i])
        if short == devShort and (devRealm == "" or RealmsMatch(realm, devRealm)) then return true end
    end

    return false
end

function reg.GetChannelName()
    local d4 = reg.d4
    if d4 == nil or not d4.IsForever or not d4:IsForever() then return CHANNEL_DEFAULT end
    local serverID = GetServerID(UnitGUID and UnitGUID("player"))
    if serverID and serverID ~= "" then return string.sub("D4Err" .. serverID, 1, 31) end
    local realm = NormalizeRealm(GetOwnRealm()):gsub("^camwow", ""):gsub("[^%w]", "")
    if realm == "" then return nil end

    return string.sub("D4Err" .. realm, 1, 31)
end

local function GetChannelID(name)
    if type(name) ~= "string" or name == "" or GetChannelName == nil then return 0 end
    local id = GetChannelName(name)

    return tonumber(id) or 0
end

local function IsChannelRestricted()
    if InCombatLockdown and InCombatLockdown() then return true end
    if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then return true end
    if C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive and Enum and Enum.AddOnRestrictionType then
        for _, kind in pairs(Enum.AddOnRestrictionType) do
            local ok, active = pcall(C_RestrictedActions.IsAddOnRestrictionActive, kind)
            if ok and active == true then return true end
        end
    end

    return false
end

local function HideChannel(name)
    if type(name) ~= "string" or name == "" then return end
    if IsChannelRestricted() then
        reg.pendingHides[name] = true
        return
    end

    local remove = ChatFrame_RemoveChannel or (ChatFrameUtil and ChatFrameUtil.RemoveChannel) or (ChatFrameMixin and ChatFrameMixin.RemoveChannel)
    if remove == nil then return end
    for i = 1, (NUM_CHAT_WINDOWS or 10) do
        local frame = _G["ChatFrame" .. i]
        if frame then pcall(remove, frame, name) end
    end
end

local function InstallChannelNoticeFilter()
    if reg.channelFilterInstalled then return end
    if not ChatFrame_AddMessageEventFilter then return end
    reg.channelFilterInstalled = true
    local function Filter(_, _, _, _, _, channelName, _, _, _, _, channelBaseName)
        local target = reg.GetChannelName()
        if target == nil then return false end
        local d4 = reg.d4
        if d4 and d4.CanAccessValues and not d4:CanAccessValues(channelName, channelBaseName) then return false end
        local targetLow = string.lower(target)
        if type(channelBaseName) == "string" and string.lower(channelBaseName) == targetLow then return true end
        if type(channelName) == "string" then
            local stripped = channelName:gsub("^%d+%.%s*", "")
            if string.lower(stripped) == targetLow then return true end
        end

        return false
    end

    ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL_NOTICE", Filter)
    ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL_NOTICE_USER", Filter)
end

local IsAddonOutdated

function reg.HasUnsentErrors()
    for hash, entry in pairs(reg.byHash) do
        if not entry.sent and reg.sentHashes[hash] == nil and not IsMissingFileLoadWarning(entry.msg) and not IsAddonOutdated(entry.addon) then return true end
    end

    return false
end

local evFrame
local function UpdateAddonMsgRegistration()
    if evFrame == nil then return end
    local shouldListen = (not (InCombatLockdown and InCombatLockdown())) and (reg.IsTrustedDeveloper() or reg.HasUnsentErrors())
    if shouldListen and not reg.addonMsgRegistered then
        reg.addonMsgRegistered = true
        pcall(evFrame.RegisterEvent, evFrame, "CHAT_MSG_ADDON")
    elseif not shouldListen and reg.addonMsgRegistered then
        reg.addonMsgRegistered = false
        pcall(evFrame.UnregisterEvent, evFrame, "CHAT_MSG_ADDON")
    end
end

local JOIN_MIN_DELAY = 8
local JOIN_RETRY_DELAY = 4
local JOIN_MAX_WAIT = 45

local function IsAddonManagedChannel(name, ownLow)
    if type(name) ~= "string" or name == "" then return false end
    local low = string.lower(name)
    if low == ownLow or low == "maputils" or low == "d4liberr" then return true end
    if string.sub(low, 1, 5) == "d4err" then return true end

    return false
end

local function HasDefaultChannels(ownChannel)
    if GetChannelList == nil then
        if GetChannelName == nil then return true end
        local id, chName = GetChannelName(1)
        local d4 = reg.d4
        if d4 and d4.CanAccessValues and not d4:CanAccessValues(id, chName) then return true end
        local ownLow = type(ownChannel) == "string" and string.lower(ownChannel) or ""

        return type(id) == "number" and id > 0 and not IsAddonManagedChannel(chName, ownLow)
    end

    local list = {GetChannelList()}
    local ownLow = type(ownChannel) == "string" and string.lower(ownChannel) or ""
    local d4 = reg.d4
    for i = 1, #list, 3 do
        local id, chName = list[i], list[i + 1]
        if (d4 == nil or d4.CanAccessValues == nil or d4:CanAccessValues(id, chName)) and type(id) == "number" and id > 0 and not IsAddonManagedChannel(chName, ownLow) then
            return true
        end
    end

    return false
end

local function MoveChannelLast(name)
    reg.moveScheduled = false
    if type(name) ~= "string" or name == "" then return end
    local swap = (C_ChatInfo and C_ChatInfo.SwapChatChannelsByChannelIndex) or SwapChatChannelsByChannelIndex
    if GetChannelList == nil or swap == nil then return end
    if IsChannelRestricted() then
        reg.pendingChannelUpdate = true
        return
    end

    local own = GetChannelID(name)
    if own <= 0 then return end
    local list = {GetChannelList()}
    local ownLow = string.lower(name)
    local d4 = reg.d4
    local occupied = {}
    local target = 0
    for i = 1, #list, 3 do
        local id, chName = list[i], list[i + 1]
        if (d4 == nil or d4.CanAccessValues == nil or d4:CanAccessValues(id, chName)) and type(id) == "number" and id > 0 then
            tinsert(occupied, id)
            if not IsAddonManagedChannel(chName, ownLow) and id > target then
                target = id
            end
        end
    end

    if target <= 0 or own >= target then return end
    table.sort(occupied)
    local startPos = nil
    for i = 1, #occupied do
        if occupied[i] == own then
            startPos = i
            break
        end
    end

    if startPos == nil then return end
    for i = startPos, #occupied - 1 do
        if occupied[i] >= target then break end
        pcall(swap, occupied[i], occupied[i + 1])
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(0.5, function() HideChannel(name) end)
    end
end

local function ScheduleMoveChannelLast(delay)
    if reg.moveScheduled then return end
    local channel = reg.GetChannelName()
    if channel == nil then return end
    if C_Timer and C_Timer.After then
        reg.moveScheduled = true
        C_Timer.After(delay or 1.0, function() MoveChannelLast(reg.GetChannelName()) end)
    else
        MoveChannelLast(channel)
    end
end

local function ScheduleJoinRetry(delay)
    if reg.joinRetryScheduled then return end
    if not (C_Timer and C_Timer.After) then return end
    reg.joinRetryScheduled = true
    C_Timer.After(delay or JOIN_RETRY_DELAY, function()
        reg.joinRetryScheduled = false
        reg.UpdateChannelMembership()
    end)
end

function reg.UpdateChannelMembership(forceJoin)
    UpdateAddonMsgRegistration()
    local channel = reg.GetChannelName()
    if channel == nil then return end
    if IsChannelRestricted() then
        reg.pendingChannelUpdate = true
        return
    end

    reg.pendingChannelUpdate = false
    InstallChannelNoticeFilter()
    local wanted = reg.IsTrustedDeveloper() or reg.HasUnsentErrors()
    local id = GetChannelID(channel)
    if wanted and id == 0 then
        local now = GetTime and GetTime() or 0
        if not forceJoin then
            if not reg.worldEntered then
                reg.pendingChannelUpdate = true
                return
            end

            local elapsed = now - (reg.worldEnteredAt or 0)
            if elapsed < JOIN_MIN_DELAY then
                ScheduleJoinRetry(JOIN_MIN_DELAY - elapsed + 0.5)
                return
            end

            if not HasDefaultChannels(channel) then
                if IsInInstance and IsInInstance() then
                    reg.joinDeadline = now + JOIN_MAX_WAIT
                    ScheduleJoinRetry(JOIN_RETRY_DELAY)
                    return
                end

                if now < (reg.joinDeadline or 0) then
                    ScheduleJoinRetry(JOIN_RETRY_DELAY)
                    return
                end
            end
        end

        if reg.lastJoinAt > 0 and now - reg.lastJoinAt < 20 then return end
        reg.lastJoinAt = now
        reg.pendingLeaves[channel] = nil
        local join = JoinTemporaryChannel or JoinChannelByName
        if join then
            pcall(join, channel, CHANNEL_PASSWORD)
            if C_Timer and C_Timer.After then
                C_Timer.After(1.0, function()
                    HideChannel(channel)
                    ScheduleMoveChannelLast(0.2)
                end)
                C_Timer.After(3.5, function()
                    HideChannel(channel)
                    ScheduleMoveChannelLast(0.2)
                end)
            else
                HideChannel(channel)
                MoveChannelLast(channel)
            end
        end
    elseif wanted and id > 0 then
        reg.pendingLeaves[channel] = nil
        HideChannel(channel)
        ScheduleMoveChannelLast(0.5)
    elseif not wanted and id > 0 then
        if LeaveChannelByName then pcall(LeaveChannelByName, channel) end
    end
end

local function SendChannelPacketRaw(payload)
    if type(payload) ~= "string" or #payload > 255 then return false end
    if not C_ChatInfo or not C_ChatInfo.SendAddonMessage then return false end
    if IsChannelRestricted() then return false end
    local channel = reg.GetChannelName()
    if channel == nil then return false end
    local id = GetChannelID(channel)
    if id <= 0 then return false end
    local ok, res = pcall(C_ChatInfo.SendAddonMessage, PREFIX, payload, "CHANNEL", id)

    return ok == true and (res == nil or res == true or res == 0)
end

local PumpSendQueue
PumpSendQueue = function()
    reg.sendPumpActive = false
    if #reg.sendQueue == 0 then return end
    if IsChannelRestricted() then return end
    local now = GetTime and GetTime() or 0
    local wait = LIMITS.sendInterval - (now - reg.lastSendAt)
    if wait > 0 and C_Timer and C_Timer.After then
        reg.sendPumpActive = true
        C_Timer.After(wait, PumpSendQueue)
        return
    end

    local payload = tremove(reg.sendQueue, 1)
    if payload then
        reg.sendQueueSet[payload] = nil
        if SendChannelPacketRaw(payload) then reg.lastSendAt = now end
    end

    if #reg.sendQueue > 0 and C_Timer and C_Timer.After then
        reg.sendPumpActive = true
        C_Timer.After(LIMITS.sendInterval, PumpSendQueue)
    end
end

local function SendChannelPacket(payload)
    if type(payload) ~= "string" or #payload > 255 then return false end
    if reg.sendQueueSet[payload] then return true end
    if #reg.sendQueue >= LIMITS.maxSendQueue then return false end
    local now = GetTime and GetTime() or 0
    if #reg.sendQueue == 0 and not reg.sendPumpActive and not IsChannelRestricted() and (now - reg.lastSendAt >= LIMITS.sendInterval or reg.lastSendAt == 0) then
        if SendChannelPacketRaw(payload) then
            reg.lastSendAt = now
            return true
        end

        return false
    end

    reg.sendQueueSet[payload] = true
    tinsert(reg.sendQueue, payload)
    if not reg.sendPumpActive and C_Timer and C_Timer.After then
        reg.sendPumpActive = true
        C_Timer.After(LIMITS.sendInterval, PumpSendQueue)
    end

    return true
end

IsAddonOutdated = function(addonName)
    local info = reg.addons[addonName]
    if info and info.d4 and info.d4.FoundHigher then
        local ok, higher = pcall(info.d4.FoundHigher, info.d4, addonName)
        if ok and higher == true then return true end
    end

    return false
end

local function SanitizeField(text)
    if type(text) ~= "string" then return "" end
    local s = text:gsub("\r\n", "\n"):gsub("\r", "\n"):gsub("\n", "\\n"):gsub(";", ","):gsub("|", "/")

    return s
end

local function UnsanitizeField(text)
    if type(text) ~= "string" then return "" end

    return text:gsub("\\n", "\n")
end

local function CountTable(tbl)
    local n = 0
    if type(tbl) == "table" then
        for _ in pairs(tbl) do
            n = n + 1
        end
    end

    return n
end

local function DropQueuedForHash(hash)
    if type(hash) ~= "string" or hash == "" then return end
    reg.uploading[hash] = nil
    local hPrefix = "H;" .. hash .. ";"
    local dPrefix = "D;" .. hash .. ";"
    for i = #reg.sendQueue, 1, -1 do
        local payload = reg.sendQueue[i]
        if type(payload) == "string" and (string.sub(payload, 1, #hPrefix) == hPrefix or string.sub(payload, 1, #dPrefix) == dPrefix) then
            tremove(reg.sendQueue, i)
            reg.sendQueueSet[payload] = nil
        end
    end
end

local function SendAck(hash)
    local now = GetTime and GetTime() or 0
    if reg.lastAckAt[hash] and now - reg.lastAckAt[hash] < LIMITS.ackCooldown then return end
    reg.lastAckAt[hash] = now
    SendChannelPacket("A;" .. hash)
end

local function HandlePullRequest(sender, knownCsv, isSelf)
    if not (isSelf and reg.IsTrustedDeveloper()) and not reg.IsDeveloperSender(sender) then return end
    local now = GetTime and GetTime() or 0
    if not isSelf and reg.lastAnsweredQ > 0 and now - reg.lastAnsweredQ < LIMITS.answerCooldown then return end
    local known = {}
    if type(knownCsv) == "string" and knownCsv ~= "" then
        for h in knownCsv:gmatch("[0-9a-fA-F]+") do
            if #h == 8 then known[string.lower(h)] = true end
        end
    end

    local toReport = {}
    local markedAny = false
    for hash, entry in pairs(reg.byHash) do
        if not entry.sent and reg.sentHashes[hash] == nil then
            if known[hash] then
                entry.sent = true
                reg.sentHashes[hash] = time()
                DropQueuedForHash(hash)
                markedAny = true
            elseif not IsMissingFileLoadWarning(entry.msg) and not IsAddonOutdated(entry.addon) then
                tinsert(toReport, entry)
            end
        end
    end

    if markedAny then
        reg.ScheduleSaveDB()
        reg.NotifyUI()
    end

    if #toReport == 0 then
        reg.UpdateChannelMembership()
        return
    end

    if not isSelf then reg.lastAnsweredQ = now end
    reg.heardHave = {}
    reg.heardNeed = {}
    local jitter = isSelf and 0.15 or (1.0 + math.random() * 11.0)
    local sentCount = 0
    for i = 1, #toReport do
        if sentCount >= LIMITS.maxHashesPerPull then break end
        sentCount = sentCount + 1
        local entry = toReport[i]
        local delay = jitter + (sentCount - 1) * 0.9
        local function SendHash()
            if entry.sent or reg.sentHashes[entry.hash] ~= nil then return end
            if reg.heardNeed[entry.hash] then return end
            if (reg.heardHave[entry.hash] or 0) >= LIMITS.maxHeardHave then return end
            local packet = string.format(
                "H;%s;%s;%s;%s;%d",
                entry.hash,
                SanitizeField(Shorten(entry.addon, 36)),
                SanitizeField(Shorten(entry.version, 18)),
                SanitizeField(Shorten(entry.flavor, 14)),
                entry.count or 1
            )

            SendChannelPacket(packet)
        end

        if C_Timer and C_Timer.After then
            C_Timer.After(delay, SendHash)
        else
            SendHash()
        end
    end
end

local function HandleHavePacket(sender, hash, addon, ver, flavor, countStr)
    if not reg.IsTrustedDeveloper() then return end
    if type(hash) ~= "string" or not hash:match("^[0-9a-fA-F]+$") or #hash ~= 8 then return end
    hash = string.lower(hash)
    if type(addon) ~= "string" or addon == "" or #addon > 40 or not addon:match("^[%w_%-%s]+$") then return end
    if type(ver) ~= "string" or #ver > 20 then ver = "0.0.0" end
    if type(flavor) ~= "string" or #flavor > 16 then flavor = "WOW" end
    local count = math.max(1, math.min(99999, tonumber(countStr) or 1))
    if reg.devIgnored[hash] then
        SendAck(hash)
        return
    end

    local raised = RecordKnownVersion(addon, ver)
    if raised then reg.NotifyUI() end
    if reg.GetSetting("D4ERRORS_DEV_LATEST_ONLY") and not reg.IsCurrentAddonVersion(addon, ver) then
        return
    end

    local senderShort = SplitSenderName(sender) or "unknown"
    local existing = reg.devInbox[hash]
    if existing then
        local prev = existing.senders[senderShort] or 0
        if count > prev then
            existing.totalCount = (existing.totalCount or 0) + (count - prev)
            existing.senders[senderShort] = count
        elseif prev == 0 then
            existing.senders[senderShort] = count
            existing.totalCount = (existing.totalCount or 0) + count
        end

        existing.players = CountTable(existing.senders)
        existing.lastTime = time()
        reg.ScheduleSaveDB()
        reg.NotifyUI()
        SendAck(hash)
        return
    end

    local now = GetTime and GetTime() or 0
    local pending = reg.pendingNeeds[hash]
    if pending == nil then
        pending = {
            addon = addon,
            version = ver,
            flavor = flavor,
            senders = {},
            totalCount = 0,
            requestedAt = 0,
        }

        reg.pendingNeeds[hash] = pending
    end

    local prev = pending.senders[senderShort] or 0
    if count > prev then
        pending.totalCount = pending.totalCount + (count - prev)
        pending.senders[senderShort] = count
    end

    if now - (pending.requestedAt or 0) >= LIMITS.needCooldown then
        pending.requestedAt = now
        SendChannelPacket("N;" .. hash .. ";" .. senderShort)
    end
end

local function HandleNeedPacket(sender, hash, targetShort, isSelf)
    if not (isSelf and reg.IsTrustedDeveloper()) and not reg.IsDeveloperSender(sender) then return end
    if type(hash) ~= "string" or #hash ~= 8 then return end
    hash = string.lower(hash)
    local ownLow = string.lower(GetOwnShortName())
    if ownLow == "" or string.lower(targetShort or "") ~= ownLow then return end
    local entry = reg.byHash[hash]
    if entry == nil or entry.sent or reg.sentHashes[hash] ~= nil or IsMissingFileLoadWarning(entry.msg) then return end
    if reg.uploading[hash] then return end
    reg.uploading[hash] = true
    local rawPayload = SanitizeField(entry.locale or "enUS")
        .. "|" .. SanitizeField(Shorten(entry.build or "?", 40))
        .. "|" .. SanitizeField(Shorten(entry.msg or "", 320))
        .. "|" .. SanitizeField(Shorten(entry.stack or "", 520))
    if #rawPayload > LIMITS.maxPayloadBytes then rawPayload = string.sub(rawPayload, 1, LIMITS.maxPayloadBytes) end
    local chunks = {}
    local pos = 1
    while pos <= #rawPayload and #chunks < LIMITS.maxChunks do
        tinsert(chunks, string.sub(rawPayload, pos, pos + LIMITS.chunkBytes - 1))
        pos = pos + LIMITS.chunkBytes
    end

    if #chunks == 0 then chunks[1] = "" end
    local total = #chunks
    for idx = 1, total do
        local chunk = chunks[idx]
        local delay = (idx - 1) * 0.35
        local function SendChunk()
            if entry.sent or reg.sentHashes[hash] ~= nil or reg.byHash[hash] == nil then
                reg.uploading[hash] = nil
                return
            end

            SendChannelPacket(string.format("D;%s;%d;%d;%s", hash, idx, total, chunk))
            if idx == total then reg.uploading[hash] = nil end
        end

        if delay == 0 or not (C_Timer and C_Timer.After) then
            SendChunk()
        else
            C_Timer.After(delay, SendChunk)
        end
    end
end

local function CleanupStaleChunks(now)
    local count = 0
    for key, buf in pairs(reg.incomingChunks) do
        if now - (buf.createdAt or 0) > LIMITS.chunkTTL then
            reg.incomingChunks[key] = nil
        else
            count = count + 1
        end
    end

    for h, pend in pairs(reg.pendingNeeds) do
        if now - (pend.requestedAt or 0) > LIMITS.chunkTTL then reg.pendingNeeds[h] = nil end
    end

    return count
end

local function HandleDataPacket(sender, hash, idxStr, totalStr, chunk)
    if not reg.IsTrustedDeveloper() then return end
    if type(hash) ~= "string" or not hash:match("^[0-9a-fA-F]+$") or #hash ~= 8 then return end
    hash = string.lower(hash)
    if reg.devIgnored[hash] then
        SendAck(hash)
        return
    end

    local idx = tonumber(idxStr)
    local total = tonumber(totalStr)
    if idx == nil or total == nil or idx < 1 or total < 1 or total > LIMITS.maxChunks or idx > total then return end
    local now = GetTime and GetTime() or 0
    local activeChunks = CleanupStaleChunks(now)
    local senderShort = SplitSenderName(sender) or "unknown"
    local key = hash .. ":" .. senderShort
    local buf = reg.incomingChunks[key]
    if buf == nil or buf.total ~= total then
        if buf == nil and activeChunks >= LIMITS.maxIncomingChunks then return end
        buf = {
            total = total,
            received = 0,
            parts = {},
            createdAt = now,
        }

        reg.incomingChunks[key] = buf
    end

    if buf.parts[idx] == nil then
        buf.parts[idx] = chunk or ""
        buf.received = buf.received + 1
    end

    if buf.received < total then return end
    reg.incomingChunks[key] = nil
    local full = table.concat(buf.parts, "")
    local locale, build, msg, stack = full:match("^([^|]*)|([^|]*)|([^|]*)|(.*)$")
    if msg == nil then return end
    local pending = reg.pendingNeeds[hash]
    reg.pendingNeeds[hash] = nil
    if pending then RecordKnownVersion(pending.addon, pending.version) end
    if pending and reg.GetSetting("D4ERRORS_DEV_LATEST_ONLY") and not reg.IsCurrentAddonVersion(pending.addon, pending.version) then
        return
    end
    local msgText = UnsanitizeField(msg)
    if IsMissingFileLoadWarning(msgText) then
        SendAck(hash)
        return
    end
    local senders = pending and pending.senders or { [senderShort] = 1 }
    if senders[senderShort] == nil then senders[senderShort] = 1 end
    local nowEpoch = time()
    reg.devInbox[hash] = {
        hash = hash,
        addon = pending and pending.addon or "Unknown",
        version = pending and pending.version or "0.0.0",
        flavor = pending and pending.flavor or "WOW",
        build = UnsanitizeField(build),
        locale = UnsanitizeField(locale),
        msg = msgText,
        stack = UnsanitizeField(stack),
        senders = senders,
        players = CountTable(senders),
        totalCount = pending and math.max(1, pending.totalCount) or 1,
        firstTime = nowEpoch,
        lastTime = nowEpoch,
        unread = true,
    }

    reg.ScheduleSaveDB()
    reg.NotifyUI()
    SendAck(hash)
end

local function HandleAckPacket(sender, hash, isSelf)
    if not (isSelf and reg.IsTrustedDeveloper()) and not reg.IsDeveloperSender(sender) then return end
    if type(hash) ~= "string" or #hash ~= 8 then return end
    hash = string.lower(hash)
    reg.sentHashes[hash] = time()
    local entry = reg.byHash[hash]
    if entry then entry.sent = true end
    DropQueuedForHash(hash)
    reg.ScheduleSaveDB()
    reg.NotifyUI(true)
    reg.UpdateChannelMembership()
end

function reg.OnAddonMessage(prefix, msg, channel, sender)
    local d4 = reg.d4
    if d4 and d4.CanAccessValue and not d4:CanAccessValue(prefix) then return end
    if prefix ~= PREFIX then return end
    if d4 and d4.CanAccessValues and not d4:CanAccessValues(msg, channel, sender) then return end
    if channel ~= "CHANNEL" then return end
    if type(msg) ~= "string" or type(sender) ~= "string" then return end
    local now = GetTime and GetTime() or 0
    if now - reg.inSecWindow >= 1 then
        reg.inSecWindow = now
        reg.inSecCount = 0
    end

    if reg.inSecCount >= LIMITS.maxInboundPerSec then return end
    reg.inSecCount = reg.inSecCount + 1
    local ownLow = string.lower(GetOwnShortName())
    local senderShort = SplitSenderName(sender)
    local isSelf = ownLow ~= "" and senderShort == ownLow
    if isSelf and not reg.IsTrustedDeveloper() then return end
    local kind = string.sub(msg, 1, 2)
    if kind == "Q;" then
        local _, knownCsv = msg:match("^Q;([^;]*);(.*)$")
        HandlePullRequest(sender, knownCsv, isSelf)
    elseif kind == "H;" then
        local hash, addon, ver, flavor, countStr = msg:match("^H;([^;]+);([^;]+);([^;]+);([^;]+);([^;]+)$")
        if type(hash) == "string" and #hash == 8 then
            local hLow = string.lower(hash)
            reg.heardHave[hLow] = (reg.heardHave[hLow] or 0) + 1
        end

        HandleHavePacket(sender, hash, addon, ver, flavor, countStr)
    elseif kind == "N;" then
        local hash, targetShort = msg:match("^N;([^;]+);([^;]+)$")
        if type(hash) == "string" and #hash == 8 and ((isSelf and reg.IsTrustedDeveloper()) or reg.IsDeveloperSender(sender)) then
            reg.heardNeed[string.lower(hash)] = true
        end

        HandleNeedPacket(sender, hash, targetShort, isSelf)
    elseif kind == "D;" then
        local hash, idxStr, totalStr, chunk = msg:match("^D;([^;]+);([^;]+);([^;]+);(.*)$")
        HandleDataPacket(sender, hash, idxStr, totalStr, chunk)
    elseif kind == "A;" then
        local hash = msg:match("^A;([^;]+)$")
        HandleAckPacket(sender, hash, isSelf)
    end
end

function reg.PullErrors(manual)
    if not reg.IsTrustedDeveloper() then
        return false, "not_trusted"
    end

    local now = GetTime and GetTime() or 0
    if reg.lastPullAt > 0 and now - reg.lastPullAt < LIMITS.pullCooldown then
        return false, "cooldown", math.ceil(LIMITS.pullCooldown - (now - reg.lastPullAt))
    end

    reg.UpdateChannelMembership(manual == true)
    local channel = reg.GetChannelName()
    local id = GetChannelID(channel)
    if id <= 0 then
        if C_Timer and C_Timer.After and manual then
            C_Timer.After(2.0, function() reg.PullErrors(false) end)
        end

        return false, "joining"
    end

    reg.lastPullAt = now
    reg.reqCounter = reg.reqCounter + 1
    local known = {}
    for h in pairs(reg.devInbox) do
        if #known >= LIMITS.maxKnownInPull then break end
        tinsert(known, h)
    end

    for h in pairs(reg.devIgnored) do
        if #known >= LIMITS.maxKnownInPull then break end
        tinsert(known, h)
    end

    local packet = "Q;" .. reg.reqCounter .. ";" .. table.concat(known, ",")
    local ok = SendChannelPacket(packet)
    return ok, ok and "sent" or "restricted"
end

function reg.FormatTimestamp(ts, full)
    local n = tonumber(ts)
    if n == nil or n <= 0 or type(date) ~= "function" then return nil end
    if full then
        local ok, s = pcall(date, "%Y-%m-%d %H:%M:%S", n)
        if ok and type(s) == "string" and s ~= "" then return s end
        return nil
    end

    local okDay, day = pcall(date, "%Y-%m-%d", n)
    local okNow, today = pcall(date, "%Y-%m-%d")
    local fmt = (okDay and okNow and day == today) and "%H:%M:%S" or "%Y-%m-%d %H:%M"
    local ok, s = pcall(date, fmt, n)
    if ok and type(s) == "string" and s ~= "" then return s end

    return nil
end

function reg.FormatEntryTimeRange(entry, full)
    if type(entry) ~= "table" then return nil end
    local firstTs = tonumber(entry.firstTime) or 0
    local lastTs = tonumber(entry.lastTime) or 0
    if lastTs <= 0 then lastTs = firstTs end
    if firstTs <= 0 then firstTs = lastTs end
    if lastTs <= 0 then return nil end
    local lastStr = reg.FormatTimestamp(lastTs, full)
    if lastStr == nil then return nil end
    if full and firstTs > 0 and firstTs < lastTs then
        local firstStr = reg.FormatTimestamp(firstTs, true)
        if firstStr and firstStr ~= lastStr then return firstStr .. " -> " .. lastStr end
    end

    return lastStr
end

function reg.FormatErrorReport(entry, isDev)
    if type(entry) ~= "table" then return "" end
    local lines
    if entry.isOther then
        lines = {
            "Source: " .. tostring(entry.source or "Other"),
            "Client: " .. tostring(entry.flavor or "?") .. " " .. tostring(entry.build or "?") .. " (" .. tostring(entry.locale or "?") .. ")",
            "Hash: " .. tostring(entry.hash or "?"),
            "Count: " .. tostring(entry.count or 1) .. "x",
        }
    else
        lines = {
            "Addon: " .. tostring(entry.addon or "?") .. " v" .. tostring(entry.version or "0.0.0"),
            "Client: " .. tostring(entry.flavor or "?") .. " " .. tostring(entry.build or "?") .. " (" .. tostring(entry.locale or "?") .. ")",
            "Hash: " .. tostring(entry.hash or "?"),
        }

        if isDev then
            tinsert(lines, "Players: " .. tostring(entry.players or 1) .. " | Total: " .. tostring(entry.totalCount or 1) .. "x")
        else
            tinsert(lines, "Count: " .. tostring(entry.count or 1) .. "x")
        end
    end

    local timeStr = reg.FormatEntryTimeRange(entry, true)
    if timeStr then tinsert(lines, "Time: " .. timeStr) end
    tinsert(lines, "Error: " .. tostring(entry.msg or ""))
    if type(entry.stack) == "string" and entry.stack ~= "" then
        tinsert(lines, "Stack:\n" .. entry.stack)
    end

    if type(entry.locals) == "string" and entry.locals ~= "" then
        tinsert(lines, "Locals:\n" .. entry.locals)
    end

    return table.concat(lines, "\n")
end

function reg.GetLocalBadgeCounts()
    local total = 0
    local sessionTotal = 0
    for _, entry in pairs(reg.byHash) do
        total = total + 1
        if entry.thisSession == true then sessionTotal = sessionTotal + 1 end
    end

    return total, sessionTotal
end

function reg.GetDevBadgeCounts()
    local total = 0
    local unread = 0
    local latestOnly = reg.GetSetting("D4ERRORS_DEV_LATEST_ONLY")
    for hash, entry in pairs(reg.devInbox) do
        if not reg.devIgnored[hash] and (not latestOnly or reg.IsCurrentAddonVersion(entry.addon, entry.version)) then
            total = total + 1
            if entry.unread then unread = unread + 1 end
        end
    end

    for _, entry in pairs(reg.devOther) do
        total = total + 1
        if entry.unread then unread = unread + 1 end
    end

    return total, unread
end

function reg.GetLocalAddonCounts()
    local list = {}
    local total = 0
    local sessionTotal = 0
    for addonName, bucket in pairs(reg.byAddon) do
        local n = #bucket
        if n > 0 then
            table.sort(bucket, function(a, b)
                if (a.thisSession == true) ~= (b.thisSession == true) then
                    return a.thisSession == true
                end

                return (a.lastTime or 0) > (b.lastTime or 0)
            end)

            local sCount = 0
            for i = 1, n do
                if bucket[i].thisSession == true then sCount = sCount + 1 end
            end

            total = total + n
            sessionTotal = sessionTotal + sCount
            tinsert(list, { addon = addonName, count = n, sessionCount = sCount, entries = bucket })
        end
    end

    table.sort(list, function(a, b)
        if (a.sessionCount > 0) ~= (b.sessionCount > 0) then
            return a.sessionCount > 0
        end

        return a.addon < b.addon
    end)

    return list, total, sessionTotal
end

function reg.GetDevAddonCounts()
    local grouped = {}
    local total = 0
    local unread = 0
    local latestOnly = reg.GetSetting("D4ERRORS_DEV_LATEST_ONLY")
    for hash, entry in pairs(reg.devInbox) do
        if not reg.devIgnored[hash] and (not latestOnly or reg.IsCurrentAddonVersion(entry.addon, entry.version)) then
            local addonName = entry.addon or "Unknown"
            grouped[addonName] = grouped[addonName] or {}
            tinsert(grouped[addonName], entry)
            total = total + 1
            if entry.unread then unread = unread + 1 end
        end
    end

    local list = {}
    for addonName, bucket in pairs(grouped) do
        table.sort(bucket, function(a, b) return (a.lastTime or 0) > (b.lastTime or 0) end)
        tinsert(list, { addon = addonName, count = #bucket, entries = bucket })
    end

    table.sort(list, function(a, b) return a.addon < b.addon end)
    local otherList = {}
    local otherSession = 0
    for _, entry in pairs(reg.devOther) do
        tinsert(otherList, entry)
        total = total + 1
        if entry.unread then unread = unread + 1 end
        if entry.thisSession == true then otherSession = otherSession + 1 end
    end

    if #otherList > 0 then
        table.sort(otherList, function(a, b)
            if (a.thisSession == true) ~= (b.thisSession == true) then
                return a.thisSession == true
            end

            return (a.lastTime or 0) > (b.lastTime or 0)
        end)

        tinsert(list, { addon = OTHER_TAB_ID, isOther = true, count = #otherList, sessionCount = otherSession, entries = otherList })
    end

    return list, total, unread
end

function reg.ClearLocalErrors(addonName)
    if addonName then
        local bucket = reg.byAddon[addonName]
        if bucket then
            for i = 1, #bucket do
                local h = bucket[i].hash
                reg.byHash[h] = nil
                DropQueuedForHash(h)
            end

            reg.byAddon[addonName] = nil
        end

        local rawCount = 0
        for rawKey, entry in pairs(reg.rawToEntry) do
            if entry.addon == addonName then
                reg.rawToEntry[rawKey] = nil
            else
                rawCount = rawCount + 1
            end
        end

        reg.rawToEntryCount = rawCount
        local total = 0
        for _ in pairs(reg.byHash) do
            total = total + 1
        end

        reg.totalUnique = total
    else
        for h in pairs(reg.byHash) do
            DropQueuedForHash(h)
        end

        reg.byAddon = {}
        reg.byHash = {}
        reg.rawToEntry = {}
        reg.rawToEntryCount = 0
        reg.totalUnique = 0
    end

    reg.SaveDB()
    reg.NotifyUI(true)
    reg.UpdateChannelMembership()
end

function reg.RemoveDevOther(hash)
    if type(hash) ~= "string" then return end
    local prev = reg.devOther[hash]
    if prev ~= nil then ArchiveDevEntry(prev, false) end
    reg.devOther[hash] = nil
    local rawCount = 0
    for rawKey, entry in pairs(reg.devOtherRaw) do
        if entry.hash == hash then
            reg.devOtherRaw[rawKey] = nil
        else
            rawCount = rawCount + 1
        end
    end

    reg.devOtherRawCount = rawCount
    reg.SaveDB()
    reg.NotifyUI()
end

function reg.IgnoreDevError(hash)
    if type(hash) ~= "string" then return end
    if reg.devOther[hash] ~= nil then
        reg.RemoveDevOther(hash)
        return
    end

    local prev = reg.devInbox[hash]
    if prev ~= nil then ArchiveDevEntry(prev, true) end
    reg.devIgnored[hash] = time()
    reg.devInbox[hash] = nil
    reg.SaveDB()
    reg.NotifyUI()
end

function reg.GetDevArchiveEntries()
    if not reg.IsDeveloperUnlocked() then return {} end
    PruneDevArchive()
    local list = {}
    for _, entry in pairs(reg.devArchive) do
        tinsert(list, entry)
    end

    table.sort(list, function(a, b)
        if (a.archivedAt or 0) ~= (b.archivedAt or 0) then
            return (a.archivedAt or 0) > (b.archivedAt or 0)
        end

        return (a.lastTime or 0) > (b.lastTime or 0)
    end)

    return list
end

function reg.RestoreArchivedDevError(hash)
    if type(hash) ~= "string" or not reg.IsDeveloperUnlocked() then return false end
    local entry = reg.devArchive[hash]
    if entry == nil then return false end
    reg.devArchive[hash] = nil
    if entry.isOther then
        local copy = CopyOtherEntry(entry)
        copy.hash = hash
        copy.unread = false
        copy.thisSession = false
        reg.devOther[hash] = copy
    else
        reg.devIgnored[hash] = nil
        local copy = CopyInboxEntry(entry)
        copy.hash = hash
        copy.unread = false
        reg.devInbox[hash] = copy
    end

    reg.SaveDB()
    reg.NotifyUI(true)

    return true
end

function reg.ClearDevArchive(hash)
    if type(hash) == "string" then
        reg.devArchive[hash] = nil
    else
        reg.devArchive = {}
    end

    reg.SaveDB()
    reg.NotifyUI(true)
end

function reg.MarkAllDevRead()
    local changed = false
    for _, entry in pairs(reg.devInbox) do
        if entry.unread then
            entry.unread = false
            changed = true
        end
    end

    for _, entry in pairs(reg.devOther) do
        if entry.unread then
            entry.unread = false
            changed = true
        end
    end

    if changed then
        reg.SaveDB()
        reg.NotifyUI()
    end
end

function reg.ClearDevInbox(addonName)
    if addonName == ARCHIVE_TAB_ID then
        reg.ClearDevArchive(nil)

        return
    elseif addonName == OTHER_TAB_ID then
        for _, entry in pairs(reg.devOther) do
            ArchiveDevEntry(entry, false)
        end

        reg.devOther = {}
        reg.devOtherRaw = {}
        reg.devOtherRawCount = 0
    elseif addonName then
        for h, entry in pairs(reg.devInbox) do
            if (entry.addon or "Unknown") == addonName then
                ArchiveDevEntry(entry, false)
                reg.devInbox[h] = nil
                reg.sentHashes[h] = nil
                if reg.byHash[h] ~= nil then reg.byHash[h].sent = false end
            end
        end
    else
        for _, entry in pairs(reg.devInbox) do
            ArchiveDevEntry(entry, false)
        end

        for _, entry in pairs(reg.devOther) do
            ArchiveDevEntry(entry, false)
        end

        reg.devInbox = {}
        reg.devOther = {}
        reg.devOtherRaw = {}
        reg.devOtherRawCount = 0
        reg.sentHashes = {}
        for _, entry in pairs(reg.byHash) do
            entry.sent = false
        end
    end

    reg.SaveDB()
    reg.NotifyUI(true)
    reg.UpdateChannelMembership()
end

function reg.ResetDevIgnored()
    reg.devIgnored = {}
    reg.sentHashes = {}
    for _, entry in pairs(reg.byHash) do
        entry.sent = false
    end

    reg.SaveDB()
    reg.NotifyUI()
    reg.UpdateChannelMembership()
end

function reg.CaptureError(rawMsg, preStack, kind, explicitAddon, preLocals)
    if reg.inCapture then return false end
    if rawMsg == nil then return false end
    local d4 = reg.d4
    if d4 and d4.CanAccessValue and not d4:CanAccessValue(rawMsg) then return false end
    local rawKey = tostring(rawMsg)
    if rawKey == "" then return false end
    local existingRaw = reg.rawToEntry[rawKey]
    if existingRaw ~= nil then
        local wasOld = existingRaw.thisSession ~= true
        existingRaw.count = existingRaw.count + 1
        existingRaw.lastTime = time()
        existingRaw.thisSession = true
        reg.ScheduleSaveDB()
        if wasOld then reg.NotifyUI() end
        return true
    end

    if explicitAddon == nil and reg.IsDeveloperUnlocked() then
        local existingOther = reg.devOtherRaw[rawKey]
        if existingOther ~= nil then
            local wasOld = existingOther.thisSession ~= true or not existingOther.unread
            existingOther.count = (existingOther.count or 1) + 1
            existingOther.lastTime = time()
            existingOther.thisSession = true
            existingOther.unread = true
            reg.ScheduleSaveDB()
            if wasOld then reg.NotifyUI() end
            return true
        end
    end

    if explicitAddon == nil and reg.ignoredRaw[rawKey] then return false end
    if IsMissingFileLoadWarning(rawKey) and not reg.IsDeveloperUnlocked() then
        if explicitAddon == nil and reg.ignoredRawCount < LIMITS.maxIgnoredRaw then
            reg.ignoredRaw[rawKey] = true
            reg.ignoredRawCount = reg.ignoredRawCount + 1
        end

        return false
    end
    local now = GetTime and GetTime() or 0
    if now - reg.secWindow >= 1 then
        reg.secWindow = now
        reg.secCount = 0
    end

    if reg.secCount >= LIMITS.maxPerSecond then return false end
    reg.inCapture = true
    local ok, captured = pcall(function()
        local info = explicitAddon and reg.addons[explicitAddon] or MatchAddonFromText(rawKey)
        local stack = preStack
        local cleanedStack = nil
        if info == nil then
            if stack == nil and debugstack then stack = debugstack(4, 12, 0) end
            cleanedStack = CleanStack(stack)
            info = MatchAddonFromText(cleanedStack)
        end

        if info == nil then
            if reg.IsDeveloperUnlocked() then
                local source = DetectOtherSource(rawKey, cleanedStack)
                local otherHash = ComputeErrorHash(OTHER_TAB_ID, source, rawKey, cleanedStack)
                local byOther = reg.devOther[otherHash]
                if byOther ~= nil then
                    local wasOld = byOther.thisSession ~= true or not byOther.unread
                    byOther.count = (byOther.count or 1) + 1
                    byOther.lastTime = time()
                    byOther.thisSession = true
                    byOther.unread = true
                    if reg.devOtherRaw[rawKey] == nil and reg.devOtherRawCount < LIMITS.maxRawToEntry then
                        reg.devOtherRaw[rawKey] = byOther
                        reg.devOtherRawCount = reg.devOtherRawCount + 1
                    end

                    reg.ScheduleSaveDB()
                    if wasOld then reg.NotifyUI() end
                    return true
                end

                reg.secCount = reg.secCount + 1
                local nowEpoch = time()
                local otherEntry = {
                    hash = otherHash,
                    addon = OTHER_TAB_ID,
                    source = source,
                    kind = kind or "LUA",
                    msg = Shorten(rawKey, 350),
                    stack = Shorten(cleanedStack, 700),
                    locals = CaptureLocals(preLocals),
                    flavor = GetFlavorLabel(),
                    build = GetBuildString(),
                    locale = GetLocale and GetLocale() or "enUS",
                    count = 1,
                    firstTime = nowEpoch,
                    lastTime = nowEpoch,
                    unread = true,
                    thisSession = true,
                    isOther = true,
                }

                reg.devOther[otherHash] = otherEntry
                if reg.devOtherRaw[rawKey] == nil and reg.devOtherRawCount < LIMITS.maxRawToEntry then
                    reg.devOtherRaw[rawKey] = otherEntry
                    reg.devOtherRawCount = reg.devOtherRawCount + 1
                end

                PruneDevOther()
                reg.ScheduleSaveDB()
                reg.NotifyUI()
                return true
            end

            if reg.ignoredRawCount < LIMITS.maxIgnoredRaw then
                reg.ignoredRaw[rawKey] = true
                reg.ignoredRawCount = reg.ignoredRawCount + 1
            end

            return false
        end

        if cleanedStack == nil then
            if stack == nil and debugstack then stack = debugstack(4, 12, 0) end
            cleanedStack = CleanStack(stack)
        end
        local version = info.version
        if info.d4 and info.d4.GetVersion then
            local v = info.d4:GetVersion(info.name)
            if type(v) == "string" and v ~= "" then version = v end
        end

        local hash = ComputeErrorHash(info.name, version, rawKey, cleanedStack)
        local byHash = reg.byHash[hash]
        if byHash ~= nil then
            local wasOld = byHash.thisSession ~= true
            byHash.count = byHash.count + 1
            byHash.lastTime = time()
            byHash.thisSession = true
            if reg.rawToEntry[rawKey] == nil and reg.rawToEntryCount < LIMITS.maxRawToEntry then
                reg.rawToEntry[rawKey] = byHash
                reg.rawToEntryCount = reg.rawToEntryCount + 1
            end

            reg.ScheduleSaveDB()
            if wasOld then reg.NotifyUI() end
            return true
        end

        if reg.totalUnique >= LIMITS.maxLocalUnique then return false end
        reg.secCount = reg.secCount + 1
        reg.totalUnique = reg.totalUnique + 1
        local nowEpoch = time()
        local entry = {
            hash = hash,
            addon = info.name,
            version = version,
            kind = kind or "LUA",
            msg = Shorten(rawKey, 350),
            stack = Shorten(cleanedStack, 700),
            locals = reg.IsDeveloperUnlocked() and CaptureLocals(preLocals) or nil,
            flavor = GetFlavorLabel(),
            build = GetBuildString(),
            locale = GetLocale and GetLocale() or "enUS",
            count = 1,
            firstTime = nowEpoch,
            lastTime = nowEpoch,
            sent = reg.sentHashes[hash] ~= nil,
            thisSession = true,
        }

        reg.byHash[hash] = entry
        if reg.rawToEntry[rawKey] == nil and reg.rawToEntryCount < LIMITS.maxRawToEntry then
            reg.rawToEntry[rawKey] = entry
            reg.rawToEntryCount = reg.rawToEntryCount + 1
        end
        reg.byAddon[info.name] = reg.byAddon[info.name] or {}
        tinsert(reg.byAddon[info.name], entry)
        reg.ScheduleSaveDB()
        reg.NotifyUI()
        if not entry.sent and not IsMissingFileLoadWarning(entry.msg) then reg.UpdateChannelMembership() end
        return true
    end)

    reg.inCapture = false
    return ok and captured == true
end

local function ResolveBugGrabberObject(payload)
    if type(payload) == "table" then return payload end
    local bg = _G["BugGrabber"]
    if type(bg) ~= "table" or type(payload) ~= "string" then return nil end
    if type(bg.GetErrorByID) == "function" then
        local ok, obj = pcall(bg.GetErrorByID, bg, payload)
        if ok and type(obj) == "table" then return obj end
        local okDot, objDot = pcall(bg.GetErrorByID, payload)
        if okDot and type(objDot) == "table" then return objDot end
    end

    return nil
end

local function HandleBugGrabberPayload(payload)
    if reg.inWrappedHandler and reg.lastWrappedCaptured then return end
    local errObj = ResolveBugGrabberObject(payload)
    if type(errObj) ~= "table" or type(errObj.message) ~= "string" then return end
    local msg = errObj.message
    local stack = errObj.stack
    if type(stack) ~= "string" or stack == "" then
        local first, rest = msg:match("^([^\r\n]+)\r?\n(.*)$")
        if first then
            msg = first
            stack = rest
        end
    end

    reg.CaptureError(msg, stack, "LUA", nil, errObj.locals)
end

local function HookBugGrabber()
    local bg = _G["BugGrabber"]
    if type(bg) == "table" then
        reg.bugGrabberHooked = true
        if type(bg.RegisterCallback) ~= "function" and type(bg.setupCallbacks) == "function" then
            pcall(bg.setupCallbacks)
        end

        if not reg.bugGrabberCallbackHooked and type(bg.RegisterCallback) == "function" then
            reg.bugGrabberCallbackHooked = true
            local target = {}
            pcall(bg.RegisterCallback, target, "BugGrabber_BugGrabbed", function(_, payload)
                HandleBugGrabberPayload(payload)
            end)
        end
    end

    if not reg.bugGrabberEventHooked and EventRegistry and type(EventRegistry.RegisterCallback) == "function" then
        reg.bugGrabberEventHooked = true
        pcall(EventRegistry.RegisterCallback, EventRegistry, "BugGrabber.BugGrabbed", function(_, payload)
            if reg.bugGrabberCallbackHooked then return end
            HandleBugGrabberPayload(payload)
        end, reg)
    end
end

local function ShouldSuppressBlizzardPopup()
    if not reg.IsDeveloperUnlocked() then return false end
    if not reg.GetSetting("D4ERRORS_DEV_SUPPRESS_BLIZZ") then return false end
    if reg.bugGrabberHooked or _G["BugGrabber"] ~= nil then return false end

    return true
end

local function InstallErrorHandler()
    if type(geterrorhandler) ~= "function" or type(seterrorhandler) ~= "function" then return end
    local orig = geterrorhandler()
    if type(orig) ~= "function" then return end
    seterrorhandler(function(msg, ...)
        reg.inWrappedHandler = true
        local okCap, captured = pcall(reg.CaptureError, msg, nil, "LUA", nil, nil)
        reg.lastWrappedCaptured = okCap and captured == true
        if ShouldSuppressBlizzardPopup() then
            reg.inWrappedHandler = false
            reg.lastWrappedCaptured = false
            return
        end

        local okOrig, a, b, c = pcall(orig, msg, ...)
        reg.inWrappedHandler = false
        reg.lastWrappedCaptured = false
        if okOrig then return a, b, c end
    end)
end

InstallErrorHandler()
HookBugGrabber()

if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
    pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX)
end

evFrame = CreateFrame("Frame")
for _, ev in ipairs({
    "ADDON_LOADED",
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "PLAYER_LOGOUT",
    "PLAYER_REGEN_DISABLED",
    "PLAYER_REGEN_ENABLED",
    "ADDON_RESTRICTION_STATE_CHANGED",
    "ADDON_ACTION_BLOCKED",
    "ADDON_ACTION_FORBIDDEN",
    "CHAT_MSG_CHANNEL_NOTICE",
}) do
    pcall(evFrame.RegisterEvent, evFrame, ev)
end

local loginPullScheduled = false
local function RunLoginSync()
    reg.LoadDB()
    if reg.IsTrustedDeveloper() then
        reg.UpdateChannelMembership()
        if C_Timer and C_Timer.After then
            C_Timer.After(3, function() reg.PullErrors(false) end)
        end
    elseif reg.HasUnsentErrors() then
        reg.UpdateChannelMembership()
    end
end

evFrame:SetScript("OnEvent", function(_, event, a1, a2, a3, a4, _, _, _, _, a9)
    if event == "CHAT_MSG_ADDON" then
        reg.OnAddonMessage(a1, a2, a3, a4)
    elseif event == "CHAT_MSG_CHANNEL_NOTICE" then
        local channel = reg.GetChannelName()
        if channel then
            local d4 = reg.d4
            if (d4 == nil or d4.CanAccessValue == nil or d4:CanAccessValue(a9)) and type(a9) == "string" and string.lower(a9) == string.lower(channel) then
                HideChannel(channel)
                if C_Timer and C_Timer.After then
                    C_Timer.After(0.5, function() HideChannel(channel) end)
                end
            end

            if GetChannelID(channel) > 0 then
                ScheduleMoveChannelLast(1.0)
            end
        end
    elseif event == "ADDON_LOADED" then
        if a1 == "!BugGrabber" or a1 == "BugGrabber" then HookBugGrabber() end
    elseif event == "PLAYER_LOGIN" then
        reg.trustedDevCache = nil
        pcall(evFrame.UnregisterEvent, evFrame, "ADDON_LOADED")
        HookBugGrabber()
        InstallChannelNoticeFilter()
        reg.LoadDB()
        UpdateAddonMsgRegistration()
        if C_Timer and C_Timer.After then
            C_Timer.After(1.5, function()
                reg.LoadDB()
                reg.UpdateChannelMembership()
            end)
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        local now = GetTime and GetTime() or 0
        if not reg.worldEntered then
            reg.worldEntered = true
            reg.worldEnteredAt = now
            reg.joinDeadline = now + JOIN_MAX_WAIT
        end

        local channel = reg.GetChannelName()
        if channel and GetChannelID(channel) > 0 then
            HideChannel(channel)
            ScheduleMoveChannelLast(1.0)
        end

        if not loginPullScheduled then
            loginPullScheduled = true
            pcall(evFrame.UnregisterEvent, evFrame, "PLAYER_ENTERING_WORLD")
            if C_Timer and C_Timer.After then C_Timer.After(12, RunLoginSync) end
        end
    elseif event == "PLAYER_LOGOUT" then
        if reg.dbDirty then reg.SaveDB() end
    elseif event == "PLAYER_REGEN_DISABLED" then
        UpdateAddonMsgRegistration()
    elseif event == "PLAYER_REGEN_ENABLED" or event == "ADDON_RESTRICTION_STATE_CHANGED" then
        UpdateAddonMsgRegistration()
        if not IsChannelRestricted() then
            for channel in pairs(reg.pendingHides) do
                reg.pendingHides[channel] = nil
                HideChannel(channel)
            end

            if reg.pendingChannelUpdate then reg.UpdateChannelMembership() end
            if #reg.sendQueue > 0 and not reg.sendPumpActive then PumpSendQueue() end
        end

        if reg.pendingUI and not (InCombatLockdown and InCombatLockdown()) then reg.NotifyUI(true) end
    elseif event == "ADDON_ACTION_BLOCKED" then
        if type(a1) == "string" and reg.addons[a1] then
            reg.CaptureError("[ADDON_ACTION_BLOCKED] " .. tostring(a2 or ""), nil, "BLOCKED", a1)
        end
    elseif event == "ADDON_ACTION_FORBIDDEN" then
        if type(a1) == "string" and reg.addons[a1] then
            reg.CaptureError("[ADDON_ACTION_FORBIDDEN] " .. tostring(a2 or ""), nil, "FORBIDDEN", a1)
        end
    end
end)
