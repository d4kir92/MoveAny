local AddonName, D4 = ...
local REGISTRY_KEY = "D4ErrorsRegistry"
local PREFIX = "D4LibErr"
local CHANNEL_DEFAULT = "D4LibErr"
local CHANNEL_PASSWORD = "d4er9271"
local DEV_PW_HASH = "9d328d6db951cbe4"

local DEV_GUIDS = {
    ["Player-6855-0014A410"] = "Dakir Klaue",
    ["Player-6944-001833C7"] = "Dakir Flitzhuf",
    ["Player-6938-011B4142"] = "Xira Mondwächter",
}

local DEV_NAMES = {
    "Dakir Klaue-CAMWOWEURealmPvE",
    "Dakir Flitzhuf-CAMWOWEURealmRP",
    "Xira Mondwächter-CAMWOWEURealmPvP",
}

local SETTING_KEYS = {
    "D4ERRORS_MMBTN",
    "D4ERRORS_COMP",
    "D4ERRORS_DEV_MMBTN",
    "D4ERRORS_DEV_COMP",
}

local LIMITS = {
    maxPerSecond = 5,
    maxLocalUnique = 40,
    maxIgnoredRaw = 200,
    maxSentStored = 100,
    maxIgnoredHashes = 200,
    maxInbox = 80,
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

local reg = _G[REGISTRY_KEY]
if type(reg) ~= "table" then
    reg = {
        initialized = false,
        inCapture = false,
        bugGrabberHooked = false,
        dbLoaded = false,
        devUnlocked = false,
        addons = {},
        addonsLower = {},
        addonList = {},
        rawToEntry = {},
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
        },
        stamps = {},
        devInbox = {},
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
        channelFilterInstalled = false,
        mmUserDB = {},
        mmDevDB = {},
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
    }

    _G[REGISTRY_KEY] = reg
end

local function SafeVersion(d4)
    if d4 and d4.GetAddonVersion then
        local v = d4:GetAddonVersion()
        if type(v) == "string" and v ~= "" then return v end
    end

    return "0.0.0"
end

local function SafeIcon(d4)
    if d4 and d4.GetAddonIcon then return d4:GetAddonIcon() end

    return nil
end

if type(AddonName) == "string" and AddonName ~= "" and reg.addons[AddonName] == nil then
    local low = string.lower(AddonName)
    local info = {
        name = AddonName,
        lower = low,
        patSlash = "addons/" .. low .. "/",
        patBack = "addons\\" .. low .. "\\",
        d4 = D4,
        version = SafeVersion(D4),
        icon = SafeIcon(D4),
    }

    reg.addons[AddonName] = info
    reg.addonsLower[low] = info
    tinsert(reg.addonList, info)
    if reg.d4 == nil then reg.d4 = D4 end
end

function D4:GetErrorsRegistry()
    return reg
end

if reg.initialized then return end
reg.initialized = true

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

local function MatchAddonFromText(text)
    if type(text) ~= "string" or text == "" then return nil end
    local low = string.lower(text)
    if not low:find("addons/", 1, true) and not low:find("addons\\", 1, true) then return nil end
    local firstAddon, firstPos = nil, nil
    for i = 1, #reg.addonList do
        local info = reg.addonList[i]
        local p = low:find(info.patSlash, 1, true) or low:find(info.patBack, 1, true)
        if p and (firstPos == nil or p < firstPos) then
            firstPos = p
            firstAddon = info
        end
    end

    if firstAddon == nil then return nil end
    local anyPos = low:find("addons/", 1, true) or low:find("addons\\", 1, true)
    if anyPos and anyPos < firstPos then
        local otherPos = low:find("addons\\", 1, true)
        if otherPos and otherPos < anyPos then anyPos = otherPos end
        if anyPos < firstPos then return nil end
    end

    return firstAddon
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

    return {
        hash = src.hash,
        addon = src.addon,
        version = src.version,
        flavor = src.flavor,
        build = src.build,
        locale = src.locale,
        msg = src.msg,
        stack = src.stack,
        players = src.players or 1,
        totalCount = src.totalCount or 1,
        firstTime = src.firstTime or 0,
        lastTime = src.lastTime or 0,
        unread = src.unread == true,
        senders = senders,
    }
end

function reg.SaveDB()
    reg.dbDirty = false
    local dbs = CollectDBs()
    if #dbs == 0 then return end
    PruneTimestampMap(reg.sentHashes, LIMITS.maxSentStored)
    PruneTimestampMap(reg.devIgnored, LIMITS.maxIgnoredHashes)
    PruneInbox(reg.devInbox, LIMITS.maxInbox)
    local hasInbox = HasAnyEntry(reg.devInbox)
    local hasIgnored = HasAnyEntry(reg.devIgnored)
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

        store.sent = {}
        for h, ts in pairs(reg.sentHashes) do
            store.sent[h] = ts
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
        else
            store.ignored = nil
            store.inbox = nil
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
            local cur = reg.devInbox[h]
            if cur == nil or (entry.lastTime or 0) > (cur.lastTime or 0) then
                reg.devInbox[h] = CopyInboxEntry(entry)
            end
        end
    end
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

            MergeStoreInbox(store)
        end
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
    local d4 = reg.d4
    local guid = UnitGUID and UnitGUID("player")
    if guid and (d4 == nil or d4:CanAccessValue(guid)) and DEV_GUIDS[guid] then return true end
    local ownShort = GetOwnShortName()
    local ownRealm = GetOwnRealm()
    if ownShort == "" then return false end
    local shortLow = string.lower(ownShort)
    local realmNorm = NormalizeRealm(ownRealm)
    for i = 1, #DEV_NAMES do
        local devShort, devRealm = SplitSenderName(DEV_NAMES[i])
        if shortLow == devShort and (devRealm == "" or realmNorm == "" or RealmsMatch(ownRealm, devRealm)) then return true end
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
        if not entry.sent and reg.sentHashes[hash] == nil and not IsAddonOutdated(entry.addon) then return true end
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

function reg.UpdateChannelMembership()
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
        if reg.lastJoinAt > 0 and now - reg.lastJoinAt < 20 then return end
        reg.lastJoinAt = now
        reg.pendingLeaves[channel] = nil
        local join = JoinTemporaryChannel or JoinChannelByName
        if join then
            pcall(join, channel, CHANNEL_PASSWORD)
            if C_Timer and C_Timer.After then
                C_Timer.After(1.5, function() HideChannel(channel) end)
            end
        end
    elseif wanted and id > 0 then
        reg.pendingLeaves[channel] = nil
        HideChannel(channel)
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
    local ok = pcall(C_ChatInfo.SendAddonMessage, PREFIX, payload, "CHANNEL", id)

    return ok == true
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

local function SendAck(hash)
    local now = GetTime and GetTime() or 0
    if reg.lastAckAt[hash] and now - reg.lastAckAt[hash] < LIMITS.ackCooldown then return end
    reg.lastAckAt[hash] = now
    SendChannelPacket("A;" .. hash)
end

local function HandlePullRequest(sender, knownCsv)
    if not reg.IsDeveloperSender(sender) then return end
    local now = GetTime and GetTime() or 0
    if reg.lastAnsweredQ > 0 and now - reg.lastAnsweredQ < LIMITS.answerCooldown then return end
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
                markedAny = true
            elseif not IsAddonOutdated(entry.addon) then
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

    reg.lastAnsweredQ = now
    reg.heardHave = {}
    reg.heardNeed = {}
    local jitter = 1.0 + math.random() * 11.0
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

local function HandleNeedPacket(sender, hash, targetShort)
    if not reg.IsDeveloperSender(sender) then return end
    if type(hash) ~= "string" or #hash ~= 8 then return end
    hash = string.lower(hash)
    local ownLow = string.lower(GetOwnShortName())
    if ownLow == "" or string.lower(targetShort or "") ~= ownLow then return end
    local entry = reg.byHash[hash]
    if entry == nil or entry.sent or reg.sentHashes[hash] ~= nil then return end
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
        msg = UnsanitizeField(msg),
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

local function HandleAckPacket(sender, hash)
    if not reg.IsDeveloperSender(sender) then return end
    if type(hash) ~= "string" or #hash ~= 8 then return end
    hash = string.lower(hash)
    reg.sentHashes[hash] = time()
    local entry = reg.byHash[hash]
    if entry then entry.sent = true end
    reg.ScheduleSaveDB()
    reg.NotifyUI()
    reg.UpdateChannelMembership()
end

function reg.OnAddonMessage(prefix, msg, channel, sender)
    if prefix ~= PREFIX or channel ~= "CHANNEL" then return end
    local d4 = reg.d4
    if d4 and d4.CanAccessValues and not d4:CanAccessValues(prefix, msg, channel, sender) then return end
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
    if ownLow ~= "" and senderShort == ownLow then return end
    local kind = string.sub(msg, 1, 2)
    if kind == "Q;" then
        local _, knownCsv = msg:match("^Q;([^;]*);(.*)$")
        HandlePullRequest(sender, knownCsv)
    elseif kind == "H;" then
        local hash, addon, ver, flavor, countStr = msg:match("^H;([^;]+);([^;]+);([^;]+);([^;]+);([^;]+)$")
        if type(hash) == "string" and #hash == 8 then
            local hLow = string.lower(hash)
            reg.heardHave[hLow] = (reg.heardHave[hLow] or 0) + 1
        end

        HandleHavePacket(sender, hash, addon, ver, flavor, countStr)
    elseif kind == "N;" then
        local hash, targetShort = msg:match("^N;([^;]+);([^;]+)$")
        if type(hash) == "string" and #hash == 8 and reg.IsDeveloperSender(sender) then
            reg.heardNeed[string.lower(hash)] = true
        end

        HandleNeedPacket(sender, hash, targetShort)
    elseif kind == "D;" then
        local hash, idxStr, totalStr, chunk = msg:match("^D;([^;]+);([^;]+);([^;]+);(.*)$")
        HandleDataPacket(sender, hash, idxStr, totalStr, chunk)
    elseif kind == "A;" then
        local hash = msg:match("^A;([^;]+)$")
        HandleAckPacket(sender, hash)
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

    reg.UpdateChannelMembership()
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

function reg.FormatErrorReport(entry, isDev)
    if type(entry) ~= "table" then return "" end
    local lines = {
        "Addon: " .. tostring(entry.addon or "?") .. " v" .. tostring(entry.version or "0.0.0"),
        "Client: " .. tostring(entry.flavor or "?") .. " " .. tostring(entry.build or "?") .. " (" .. tostring(entry.locale or "?") .. ")",
        "Hash: " .. tostring(entry.hash or "?"),
    }

    if isDev then
        tinsert(lines, "Players: " .. tostring(entry.players or 1) .. " | Total: " .. tostring(entry.totalCount or 1) .. "x")
    else
        tinsert(lines, "Count: " .. tostring(entry.count or 1) .. "x")
    end

    tinsert(lines, "Error: " .. tostring(entry.msg or ""))
    if type(entry.stack) == "string" and entry.stack ~= "" then
        tinsert(lines, "Stack:\n" .. entry.stack)
    end

    return table.concat(lines, "\n")
end

function reg.GetLocalAddonCounts()
    local list = {}
    local total = 0
    for addonName, bucket in pairs(reg.byAddon) do
        local n = #bucket
        if n > 0 then
            total = total + n
            tinsert(list, { addon = addonName, count = n, entries = bucket })
        end
    end

    table.sort(list, function(a, b) return a.addon < b.addon end)
    return list, total
end

function reg.GetDevAddonCounts()
    local grouped = {}
    local total = 0
    local unread = 0
    for hash, entry in pairs(reg.devInbox) do
        if not reg.devIgnored[hash] then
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
    return list, total, unread
end

function reg.ClearLocalErrors(addonName)
    if addonName then
        local bucket = reg.byAddon[addonName]
        if bucket then
            for i = 1, #bucket do
                reg.byHash[bucket[i].hash] = nil
            end

            reg.byAddon[addonName] = nil
        end

        for rawKey, entry in pairs(reg.rawToEntry) do
            if entry.addon == addonName then reg.rawToEntry[rawKey] = nil end
        end

        local total = 0
        for _ in pairs(reg.byHash) do
            total = total + 1
        end

        reg.totalUnique = total
    else
        reg.byAddon = {}
        reg.byHash = {}
        reg.rawToEntry = {}
        reg.totalUnique = 0
    end

    reg.NotifyUI()
    reg.UpdateChannelMembership()
end

function reg.IgnoreDevError(hash)
    if type(hash) ~= "string" then return end
    reg.devIgnored[hash] = time()
    reg.devInbox[hash] = nil
    reg.SaveDB()
    reg.NotifyUI()
end

function reg.MarkAllDevRead()
    local changed = false
    for _, entry in pairs(reg.devInbox) do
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
    if addonName then
        for h, entry in pairs(reg.devInbox) do
            if entry.addon == addonName then reg.devInbox[h] = nil end
        end
    else
        reg.devInbox = {}
    end

    reg.SaveDB()
    reg.NotifyUI()
end

function reg.ResetDevIgnored()
    reg.devIgnored = {}
    reg.SaveDB()
    reg.NotifyUI()
end

function reg.CaptureError(rawMsg, preStack, kind, explicitAddon)
    if reg.inCapture then return false end
    if rawMsg == nil then return false end
    local d4 = reg.d4
    if d4 and d4.CanAccessValue and not d4:CanAccessValue(rawMsg) then return false end
    local rawKey = tostring(rawMsg)
    if rawKey == "" then return false end
    local existingRaw = reg.rawToEntry[rawKey]
    if existingRaw ~= nil then
        existingRaw.count = existingRaw.count + 1
        existingRaw.lastTime = time()
        return true
    end

    if explicitAddon == nil and reg.ignoredRaw[rawKey] then return false end
    local now = GetTime and GetTime() or 0
    if now - reg.secWindow >= 1 then
        reg.secWindow = now
        reg.secCount = 0
    end

    if reg.secCount >= LIMITS.maxPerSecond then return false end
    if reg.totalUnique >= LIMITS.maxLocalUnique then return false end
    reg.inCapture = true
    local ok, captured = pcall(function()
        local info = explicitAddon and reg.addons[explicitAddon] or MatchAddonFromText(rawKey)
        local stack = preStack
        if info == nil then
            if stack == nil and debugstack then stack = debugstack(3, 6, 0) end
            info = MatchAddonFromText(stack)
        end

        if info == nil then
            if reg.ignoredRawCount < LIMITS.maxIgnoredRaw then
                reg.ignoredRaw[rawKey] = true
                reg.ignoredRawCount = reg.ignoredRawCount + 1
            end

            return false
        end

        if stack == nil and debugstack then stack = debugstack(3, 10, 0) end
        local cleanedStack = CleanStack(stack)
        local version = info.version
        if info.d4 and info.d4.GetVersion then
            local v = info.d4:GetVersion(info.name)
            if type(v) == "string" and v ~= "" then version = v end
        end

        local hash = ComputeErrorHash(info.name, version, rawKey, cleanedStack)
        local byHash = reg.byHash[hash]
        if byHash ~= nil then
            byHash.count = byHash.count + 1
            byHash.lastTime = time()
            reg.rawToEntry[rawKey] = byHash
            return true
        end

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
            flavor = GetFlavorLabel(),
            build = GetBuildString(),
            locale = GetLocale and GetLocale() or "enUS",
            count = 1,
            firstTime = nowEpoch,
            lastTime = nowEpoch,
            sent = reg.sentHashes[hash] ~= nil,
        }

        reg.byHash[hash] = entry
        reg.rawToEntry[rawKey] = entry
        reg.byAddon[info.name] = reg.byAddon[info.name] or {}
        tinsert(reg.byAddon[info.name], entry)
        reg.NotifyUI()
        if not entry.sent then reg.UpdateChannelMembership() end
        return true
    end)

    reg.inCapture = false
    return ok and captured == true
end

local function HookBugGrabber()
    if reg.bugGrabberHooked then return end
    local bg = _G["BugGrabber"]
    if type(bg) ~= "table" or type(bg.RegisterCallback) ~= "function" then return end
    reg.bugGrabberHooked = true
    local target = {}
    pcall(bg.RegisterCallback, target, "BugGrabber_BugGrabbed", function(_, errObj)
        if type(errObj) == "table" and errObj.message then
            reg.CaptureError(errObj.message, errObj.stack, "LUA", nil)
        end
    end)
end

local function InstallErrorHandler()
    if type(geterrorhandler) ~= "function" or type(seterrorhandler) ~= "function" then return end
    local orig = geterrorhandler()
    if type(orig) ~= "function" then return end
    seterrorhandler(function(msg, ...)
        pcall(reg.CaptureError, msg, nil, "LUA", nil)
        return orig(msg, ...)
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

evFrame:SetScript("OnEvent", function(_, event, a1, a2, a3, a4)
    if event == "CHAT_MSG_ADDON" then
        reg.OnAddonMessage(a1, a2, a3, a4)
    elseif event == "ADDON_LOADED" then
        if a1 == "!BugGrabber" or a1 == "BugGrabber" then HookBugGrabber() end
    elseif event == "PLAYER_LOGIN" then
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
        if not loginPullScheduled then
            loginPullScheduled = true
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
