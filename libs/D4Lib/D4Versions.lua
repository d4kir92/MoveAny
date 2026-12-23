local AddonName, D4 = ...
local REGISTRY_KEY = "D4VersionsRegistry"
local BATCH_PREFIX = "D4VERSION"
local MAX_BATCH_BYTES = 245
local pre = AddonName .. "D4PREFIX"
if #pre > 16 then pre = BATCH_PREFIX end
D4.VersionTab = D4.VersionTab or {}

local reg = _G[REGISTRY_KEY]
if type(reg) ~= "table" then
    reg = {
        entries = {},
        byLower = {},
        prefixes = {},
        registeredPrefixes = {},
        heardChannel = {},
        broadcastQueue = {},
        broadcastStarted = false,
        pendingBroadcast = false,
        entriesDirty = false,
        chatRegistered = false,
        pendingMin = {},
        outdatedVotes = {},
        outdatedHeard = {},
        outdatedPending = {},
        outdatedSent = {},
    }

    _G[REGISTRY_KEY] = reg
end

reg.registeredPrefixes = reg.registeredPrefixes or {}
reg.heardChannel = reg.heardChannel or {}
reg.pendingMin = reg.pendingMin or {}
reg.outdatedVotes = reg.outdatedVotes or {}
reg.outdatedHeard = reg.outdatedHeard or {}
reg.outdatedPending = reg.outdatedPending or {}
reg.outdatedSent = reg.outdatedSent or {}
reg.prefixes[BATCH_PREFIX] = true
if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
    if not reg.registeredPrefixes[BATCH_PREFIX] then
        reg.registeredPrefixes[BATCH_PREFIX] = true
        C_ChatInfo.RegisterAddonMessagePrefix(BATCH_PREFIX)
    end

    if not reg.registeredPrefixes[pre] then
        reg.registeredPrefixes[pre] = true
        C_ChatInfo.RegisterAddonMessagePrefix(pre)
    end
end

local VERSION_CHANNELS = {
    PARTY = true,
    RAID = true,
    INSTANCE_CHAT = true,
    GUILD = true,
}

local OUTDATED_QUORUM = 2
local OUTDATED_COOLDOWN = 300
local OUTDATED_CANCEL_COUNT = 2
local OUTDATED_MAX_KEYS = 30
local OUTDATED_REASONS = {
    OUTDATED = "LID_D4VER_REASON_OUTDATED",
    BROKEN = "LID_D4VER_REASON_BROKEN",
    SYNC = "LID_D4VER_REASON_SYNC",
    UNSUPPORTED = "LID_D4VER_REASON_UNSUPPORTED",
}

local function NormalizeOutdatedReason(reason)
    if type(reason) == "string" then
        local up = string.upper(reason)
        if OUTDATED_REASONS[up] then return up end
    end

    return "OUTDATED"
end

local function IsPlainVersion(ver)
    if type(ver) ~= "string" or #ver > 16 then return false end

    return string.match(ver, "^%d+%.%d+$") ~= nil or string.match(ver, "^%d+%.%d+%.%d+$") ~= nil
end

local function CompareVersions(verA, verB)
    if not IsPlainVersion(verA) or not IsPlainVersion(verB) then return nil end
    if verA == verB then return 0 end
    local a1, a2, a3 = string.split(".", verA)
    local b1, b2, b3 = string.split(".", verB)
    if D4:IsHigherVersion(a1, a2, a3, b1, b2, b3) then return 1 end
    if D4:IsHigherVersion(b1, b2, b3, a1, a2, a3) then return -1 end

    return 0
end

function D4:SetVersion(icon, ver)
    icon = icon or D4:GetAddonIcon()
    ver = ver or D4:GetAddonVersion()
    if icon == nil then
        D4:MSG("|cffff0000[SetVersion] MISSING ICON AT SetVersion", icon)
        return false
    end

    if ver == nil then
        D4:MSG("|cffff0000[SetVersion] MISSING VERSION AT SetVersion", ver)
        return false
    end

    local index = string.lower(AddonName)
    if D4.VersionTab[index] ~= nil then
        D4:MSG("|cffff0000[SetVersion] VERSION ALREADY SET", AddonName)
        return false
    end

    local entry = {
        name = AddonName,
        version = ver,
        highestVersion = ver,
        icon = icon,
        foundHigher = false,
        prefix = pre,
        d4 = D4,
    }

    local pending = reg.pendingMin[index]
    if pending then
        entry.minVersion = pending.minVersion
        entry.minReason = pending.minReason
        entry.onOutdated = pending.onOutdated
        reg.pendingMin[index] = nil
    end

    D4.VersionTab[index] = entry
    reg.byLower[index] = entry
    reg.prefixes[pre] = true
    tinsert(reg.entries, entry)
    reg.entriesDirty = true
end

function D4:SetMinVersion(minVer, reasonCode, onOutdated)
    if not IsPlainVersion(minVer) then return false end
    local index = string.lower(AddonName)
    local reason = NormalizeOutdatedReason(reasonCode)
    local cb = type(onOutdated) == "function" and onOutdated or nil
    local entry = D4.VersionTab[index] or reg.byLower[index]
    if entry then
        entry.minVersion = minVer
        entry.minReason = reason
        entry.onOutdated = cb
    else
        reg.pendingMin[index] = {
            minVersion = minVer,
            minReason = reason,
            onOutdated = cb,
        }
    end

    return true
end

function D4:NotifyOutdatedPeer(channel, target)
    local index = string.lower(AddonName)
    local entry = D4.VersionTab[index] or reg.byLower[index]
    if entry == nil or entry.minVersion == nil then return false end
    if type(target) == "string" and target ~= "" then
        if reg.SendOutdatedDirect then return reg.SendOutdatedDirect(entry, entry.minVersion, entry.minReason, "WHISPER", target) end

        return false
    end
    if reg.ScheduleOutdatedNotice then return reg.ScheduleOutdatedNotice(entry, channel) end

    return false
end

function D4:GetVersion(name)
    local na = name or AddonName
    if na == nil then
        D4:MSG("|cffff0000[GetVersion] Name is Invalid", AddonName)
        return false
    end

    local key = string.lower(na)
    local entry = D4.VersionTab[key] or reg.byLower[key]
    if entry then return entry.version end

    return nil
end

function D4:FoundHigher(name)
    if name == nil then
        D4:MSG("|cffff0000[FoundHigher] MISSING NAME AT FoundHigher")
        return false
    end

    local key = string.lower(name)
    local entry = D4.VersionTab[key] or reg.byLower[key]
    if entry then return entry.foundHigher end

    return false
end

function D4:IsHigherVersion(ov1, ov2, ov3, cv1, cv2, cv3)
    ov1, ov2, ov3 = tonumber(ov1) or 0, tonumber(ov2) or 0, tonumber(ov3) or 0
    cv1, cv2, cv3 = tonumber(cv1) or 0, tonumber(cv2) or 0, tonumber(cv3) or 0
    if ov1 > cv1 then
        return true
    elseif ov1 == cv1 then
        if ov2 > cv2 then
            return true
        elseif ov2 == cv2 then
            if ov3 > cv3 then return true end
        end
    end

    return false
end

function D4:CheckVersion(name, ver)
    if name == nil then
        D4:MSG("|cffff0000[CheckVersion] MISSING NAME AT CheckVersion")
        return false
    end

    if D4.AnySecret and D4:AnySecret(ver) then return false end
    if not IsPlainVersion(ver) then return false end
    local key = string.lower(name)
    local entry = D4.VersionTab[key] or reg.byLower[key]
    if entry == nil then return false end
    local baseVer = entry.highestVersion or entry.version
    if ver == baseVer then return false end
    local ov1, ov2, ov3 = string.split(".", ver)
    local cv1, cv2, cv3 = string.split(".", baseVer or "0.0.0")
    local higher = D4:IsHigherVersion(ov1, ov2, ov3, cv1, cv2, cv3)
    if higher then
        entry.highestVersion = ver
        if not entry.foundHigher then
            entry.foundHigher = true
            local ownerD4 = entry.d4 or D4
            ownerD4:MSG(string.format("New Version available (v%s -> v%s)", entry.version, ver))
        end
    end
end

local VERSIONS_PROTO = 2
if (reg.protoVersion or 0) >= VERSIONS_PROTO then return end
reg.protoVersion = VERSIONS_PROTO
if reg.frame ~= nil then
    reg.frame:UnregisterAllEvents()
    reg.frame:SetScript("OnEvent", nil)
    reg.chatRegistered = false
end

local function IsSelfSender(sender)
    if type(sender) ~= "string" or sender == "" then return false end
    if D4.GetPlayerCharacterKey then
        local key, ownName = D4:GetPlayerCharacterKey()
        if key and (sender == key or sender == ownName) then return true end
        if ownName and ownName ~= "" then
            local short = strsplit and strsplit("-", sender) or string.match(sender, "^([^%-]+)")
            if short == ownName then return true end
        end
    end

    if UnitName then
        local own = UnitName("player")
        if own and not (D4.AnySecret and D4:AnySecret(own)) then
            local short = strsplit and strsplit("-", sender) or string.match(sender, "^([^%-]+)")
            if sender == own or short == own then return true end
        end
    end

    return false
end

local function GetBroadcastChannel()
    if IsInGroup and LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
    if IsInRaid and IsInRaid() then return "RAID" end
    if IsInGroup and IsInGroup() then return "PARTY" end
    if IsInGuild and IsInGuild() then return "GUILD" end

    return nil
end

local function CanSendVersion()
    if C_ChatInfo == nil or C_ChatInfo.SendAddonMessage == nil then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    if C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then return false end

    return true
end

local function IsDeveloperSender(sender)
    local errReg = _G["D4ErrorsRegistry"]
    if type(errReg) == "table" and type(errReg.IsDeveloperSender) == "function" then
        return errReg.IsDeveloperSender(sender) == true
    end

    return false
end

local function IsDeveloperUnlocked()
    local errReg = _G["D4ErrorsRegistry"]
    if type(errReg) == "table" and type(errReg.IsDeveloperUnlocked) == "function" then
        return errReg.IsDeveloperUnlocked() == true
    end

    return false
end

local function CanSendOnChannel(channel)
    if not CanSendVersion() then return false end
    if channel == "GUILD" then
        if not (IsInGuild and IsInGuild()) then return false end
        if C_GuildInfo and C_GuildInfo.CanSpeakInGuildChat and not C_GuildInfo.CanSpeakInGuildChat() then return false end

        return true
    end
    if channel == "INSTANCE_CHAT" then
        return IsInGroup ~= nil and LE_PARTY_CATEGORY_INSTANCE ~= nil and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) == true
    end
    if channel == "RAID" then return IsInRaid ~= nil and IsInRaid() == true end
    if channel == "PARTY" then return IsInGroup ~= nil and IsInGroup() == true end

    return channel == "WHISPER"
end

local function CountRecentOutdatedHeard(noticeKey, now)
    local bucket = reg.outdatedHeard[noticeKey]
    if not bucket then return 0 end
    local count = 0
    for senderKey, stamp in pairs(bucket) do
        if now - stamp > OUTDATED_COOLDOWN then
            bucket[senderKey] = nil
        else
            count = count + 1
        end
    end

    return count
end

local function RecordOutdatedHeard(noticeKey, senderKey, now)
    local bucket = reg.outdatedHeard[noticeKey]
    if not bucket then
        local keys = 0
        for existingKey in pairs(reg.outdatedHeard) do
            if CountRecentOutdatedHeard(existingKey, now) == 0 then
                reg.outdatedHeard[existingKey] = nil
            else
                keys = keys + 1
            end
        end
        if keys >= OUTDATED_MAX_KEYS then return end
        bucket = {}
        reg.outdatedHeard[noticeKey] = bucket
    end
    bucket[senderKey] = now
end

local function GetOutdatedJitter(channel)
    local maxDelay = 12
    if channel == "GUILD" and GetNumGuildMembers then
        local total, online = GetNumGuildMembers()
        if not (D4.AnySecret and D4:AnySecret(total, online)) and type(online) == "number" and online >= 30 then
            maxDelay = math.min(25, math.max(12, math.floor(online * 0.25)))
        end
    end

    return 2 + math.random() * (maxDelay - 2)
end

local function PrintOutdatedNotice(entry, minVer, reason, byDev, isPreview)
    if not isPreview then entry.outdatedNotifiedMin = minVer end
    local ownerD4 = entry.d4 or D4
    local reasonKey = OUTDATED_REASONS[reason] or OUTDATED_REASONS.OUTDATED
    local reasonText = ownerD4.Trans and ownerD4:Trans(reasonKey) or "This version is outdated."
    local fmt = ownerD4.Trans and ownerD4:Trans("LID_D4VER_OUTDATED_NOTICE") or "Warning: Your version (v%s) is outdated and no longer supported (required: v%s+). %s Please update the addon."
    local text = string.format(fmt, tostring(entry.version or "?"), tostring(minVer), reasonText)
    ownerD4:WARN(text)
    if not isPreview and type(entry.onOutdated) == "function" then
        pcall(entry.onOutdated, minVer, reason, byDev)
    end
end

local function ScheduleOutdatedNotice(entry, channel)
    if entry == nil or entry.minVersion == nil or entry.name == nil or string.find(entry.name, ";") then return false end
    local cmpOwn = CompareVersions(entry.version, entry.minVersion)
    if cmpOwn == nil or cmpOwn < 0 then return false end
    local targetChannel = channel or GetBroadcastChannel()
    if not VERSION_CHANNELS[targetChannel] or not CanSendOnChannel(targetChannel) then return false end
    local minVer = entry.minVersion
    local reason = NormalizeOutdatedReason(entry.minReason)
    local key = string.lower(entry.name)
    local noticeKey = targetChannel .. ":" .. key .. ":" .. minVer .. ":" .. reason
    local now = GetTime and GetTime() or 0
    if reg.outdatedPending[noticeKey] then return false end
    if reg.outdatedSent[noticeKey] and now - reg.outdatedSent[noticeKey] < OUTDATED_COOLDOWN then return false end
    if CountRecentOutdatedHeard(noticeKey, now) >= OUTDATED_CANCEL_COUNT then return false end
    reg.outdatedPending[noticeKey] = true
    local delay = GetOutdatedJitter(targetChannel)
    local function SendScheduled()
        reg.outdatedPending[noticeKey] = nil
        if entry.minVersion ~= minVer or NormalizeOutdatedReason(entry.minReason) ~= reason or not CanSendOnChannel(targetChannel) then return end
        local ts = GetTime and GetTime() or 0
        if CountRecentOutdatedHeard(noticeKey, ts) >= OUTDATED_CANCEL_COUNT then return end
        reg.outdatedSent[noticeKey] = ts
        pcall(C_ChatInfo.SendAddonMessage, BATCH_PREFIX, "U;" .. entry.name .. ";" .. minVer .. ";" .. reason, targetChannel)
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(delay, SendScheduled)
    else
        SendScheduled()
    end

    return true
end

local function SendOutdatedDirect(entry, minVer, reasonCode, channel, target)
    if not IsDeveloperUnlocked() then return false end
    if entry == nil or entry.name == nil or string.find(entry.name, ";") or not IsPlainVersion(minVer) then return false end
    local targetChannel = channel or GetBroadcastChannel()
    if targetChannel == "WHISPER" then
        if type(target) ~= "string" or target == "" or not CanSendVersion() then return false end
    elseif not VERSION_CHANNELS[targetChannel] or not CanSendOnChannel(targetChannel) then
        return false
    end
    local reason = NormalizeOutdatedReason(reasonCode)
    local ok, result = pcall(C_ChatInfo.SendAddonMessage, BATCH_PREFIX, "U;" .. entry.name .. ";" .. minVer .. ";" .. reason, targetChannel, target)

    return ok and (result == nil or result == true or result == 0)
end

reg.ScheduleOutdatedNotice = ScheduleOutdatedNotice
reg.SendOutdatedDirect = SendOutdatedDirect

local function HandleIncomingOutdated(channel, msg, sender)
    local name, minVer, rawReason = string.match(msg, "^U;([^;]+);([^;]+);([^;]*)$")
    if not name or not IsPlainVersion(minVer) then return end
    local key = string.lower(name)
    local entry = reg.byLower[key]
    if entry == nil then return end
    local reason = NormalizeOutdatedReason(rawReason)
    local byDev = IsDeveloperSender(sender)
    if channel == "WHISPER" and not byDev then return end
    local senderKey = string.lower(sender)
    local now = GetTime and GetTime() or 0
    if VERSION_CHANNELS[channel] then
        RecordOutdatedHeard(channel .. ":" .. key .. ":" .. minVer .. ":" .. reason, senderKey, now)
    end
    local cmpOwn = CompareVersions(entry.version, minVer)
    if cmpOwn == nil or cmpOwn >= 0 then return end
    if entry.outdatedNotifiedMin ~= nil then
        local cmpNotified = CompareVersions(entry.outdatedNotifiedMin, minVer)
        if cmpNotified ~= nil and cmpNotified >= 0 then return end
    end
    if byDev then
        PrintOutdatedNotice(entry, minVer, reason, true, false)

        return
    end
    local voteKey = key .. ":" .. minVer .. ":" .. reason
    local votes = reg.outdatedVotes[voteKey]
    if not votes then
        local voteKeys = 0
        for _ in pairs(reg.outdatedVotes) do voteKeys = voteKeys + 1 end
        if voteKeys >= OUTDATED_MAX_KEYS then return end
        votes = {}
        reg.outdatedVotes[voteKey] = votes
    end
    votes[senderKey] = true
    local count = 0
    for _ in pairs(votes) do count = count + 1 end
    if count >= OUTDATED_QUORUM then
        PrintOutdatedNotice(entry, minVer, reason, false, false)
    end
end

local function HandleIncomingVersion(channel, pref, name, ver, isBatch)
    local key = string.lower(name)
    local entry = reg.byLower[key]
    if entry and (isBatch or entry.prefix == pref) and IsPlainVersion(ver) then
        if ver == entry.version then
            reg.heardChannel[channel .. ":" .. key] = true
        else
            (entry.d4 or D4):CheckVersion(name, ver)
            if entry.foundHigher then reg.heardChannel[channel .. ":" .. key] = true end
            if entry.minVersion ~= nil then
                local cmpPeer = CompareVersions(ver, entry.minVersion)
                if cmpPeer == -1 then ScheduleOutdatedNotice(entry, channel) end
            end
        end
    end
end

local function SortVersionEntries()
    if not reg.entriesDirty then return end
    reg.entriesDirty = false
    table.sort(reg.entries, function(a, b) return string.lower(a.name) < string.lower(b.name) end)
    for i = 1, #reg.entries do
        reg.entries[i].id = i
    end
end

local MAX_LOCKDOWN_RETRIES = 4
local PumpBroadcast
PumpBroadcast = function()
    if #reg.broadcastQueue == 0 then
        reg.pendingBroadcast = false
        reg.lockdownRetries = 0
        return
    end

    if not CanSendVersion() then
        reg.pendingBroadcast = true
        if InCombatLockdown and InCombatLockdown() then return end
        reg.lockdownRetries = (reg.lockdownRetries or 0) + 1
        if reg.lockdownRetries <= MAX_LOCKDOWN_RETRIES and C_Timer and C_Timer.After then
            C_Timer.After(15, PumpBroadcast)
        end

        return
    end

    reg.pendingBroadcast = false
    reg.lockdownRetries = 0

    local chatType = GetBroadcastChannel()
    if chatType == nil then
        reg.broadcastQueue = {}
        return
    end

    local batchParts = {}
    local batchLen = 1
    while #reg.broadcastQueue > 0 do
        local candidate = tremove(reg.broadcastQueue, 1)
        if candidate and candidate.version and candidate.name and not candidate.foundHigher then
            local heardKey = chatType .. ":" .. string.lower(candidate.name)
            if not reg.heardChannel[heardKey] and not string.find(candidate.name, "[;=]") then
                local item = candidate.name .. "=" .. candidate.version
                local addedLen = #item + 1
                if #batchParts > 0 and batchLen + addedLen > MAX_BATCH_BYTES then
                    tinsert(reg.broadcastQueue, 1, candidate)
                    break
                end

                tinsert(batchParts, item)
                batchLen = batchLen + addedLen
            end
        end
    end

    if #batchParts > 0 then
        pcall(C_ChatInfo.SendAddonMessage, BATCH_PREFIX, "B;" .. table.concat(batchParts, ";"), chatType)
    end

    if #reg.broadcastQueue > 0 and C_Timer and C_Timer.After then C_Timer.After(1.0, PumpBroadcast) end
end

local f = CreateFrame("FRAME")
reg.frame = f

local function SetChatListening(on)
    if on and not reg.chatRegistered then
        reg.chatRegistered = true
        D4:RegisterEvent(f, "CHAT_MSG_ADDON")
    elseif not on and reg.chatRegistered then
        reg.chatRegistered = false
        D4:UnregisterEvent(f, "CHAT_MSG_ADDON")
    end
end

D4:RegisterEvent(f, "PLAYER_ENTERING_WORLD")
D4:RegisterEvent(f, "PLAYER_REGEN_ENABLED")
D4:RegisterEvent(f, "PLAYER_REGEN_DISABLED")
pcall(D4.RegisterEvent, D4, f, "ADDON_RESTRICTION_STATE_CHANGED")
if reg.broadcastStarted and not (InCombatLockdown and InCombatLockdown()) then SetChatListening(true) end
D4:OnEvent(f, function(_, event, ...)
    if event == "PLAYER_REGEN_ENABLED" then
        if reg.broadcastStarted then SetChatListening(true) end
        if reg.pendingBroadcast and #reg.broadcastQueue > 0 then
            reg.pendingBroadcast = false
            reg.lockdownRetries = 0
            PumpBroadcast()
        end
    elseif event == "ADDON_RESTRICTION_STATE_CHANGED" then
        if reg.pendingBroadcast and #reg.broadcastQueue > 0 and CanSendVersion() then
            reg.pendingBroadcast = false
            reg.lockdownRetries = 0
            PumpBroadcast()
        end
    elseif event == "PLAYER_REGEN_DISABLED" then
        SetChatListening(false)
    elseif event == "CHAT_MSG_ADDON" then
        local pref, msg, channel, sender = ...
        if D4.IsSecret and D4:IsSecret(pref) then return end
        if not reg.prefixes[pref] then return end
        if D4.AnySecret and D4:AnySecret(msg, channel, sender) then return end
        if type(msg) ~= "string" then return end
        if IsSelfSender(sender) then return end
        if pref == BATCH_PREFIX and string.sub(msg, 1, 2) == "U;" then
            if VERSION_CHANNELS[channel] or channel == "WHISPER" then
                HandleIncomingOutdated(channel, msg, sender)
            end

            return
        end
        if not VERSION_CHANNELS[channel] then return end
        if pref == BATCH_PREFIX and string.sub(msg, 1, 2) == "B;" then
            for pair in string.gmatch(string.sub(msg, 3), "[^;]+") do
                local name, ver = string.match(pair, "^([^=]+)=([^=]+)$")
                if name and ver then HandleIncomingVersion(channel, pref, name, ver, true) end
            end
        else
            local a, name, v, ver, extra = string.split(";", msg)
            if a == "A" and v == "V" and extra == nil and name and ver then
                HandleIncomingVersion(channel, pref, name, ver, false)
            end
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        D4:UnregisterEvent(f, event)
        reg.broadcastStarted = true
        if not (InCombatLockdown and InCombatLockdown()) then SetChatListening(true) end
        local delay = 5 + math.random() * 5
        D4:After(delay, function()
            if not (InCombatLockdown and InCombatLockdown()) then SetChatListening(true) end
            if #reg.entries == 0 then return end
            SortVersionEntries()
            reg.broadcastQueue = {}
            for i = 1, #reg.entries do
                tinsert(reg.broadcastQueue, reg.entries[i])
            end

            PumpBroadcast()
        end, "[D4] CHECK VERSION")
    end
end, "VERSION")

if D4.AddSlash then
    D4:AddSlash("d4outdated", function(args)
        if not IsDeveloperUnlocked() then return end
        local parts = {}
        for token in string.gmatch(args or "", "%S+") do
            tinsert(parts, token)
        end
        if #parts == 0 then
            D4:INFO("Usage: /d4outdated <Addon> <minVer> [OUTDATED|BROKEN|SYNC|UNSUPPORTED] [GUILD|PARTY|RAID|Player] | /d4outdated test [Addon] [minVer] [reason]")

            return
        end
        if string.lower(parts[1]) == "test" then
            local addonArg = parts[2] or AddonName
            local entry = reg.byLower[string.lower(addonArg)] or reg.entries[1]
            if not entry then return end
            local minVer = IsPlainVersion(parts[3]) and parts[3] or "9.9.9"
            local reason = NormalizeOutdatedReason(parts[4] or "BROKEN")
            PrintOutdatedNotice(entry, minVer, reason, true, true)

            return
        end
        local addonName, minVer = parts[1], parts[2]
        local entry = addonName and reg.byLower[string.lower(addonName)] or nil
        if not entry or not IsPlainVersion(minVer) then
            D4:WARN("Unknown addon or invalid version: " .. tostring(addonName) .. " " .. tostring(minVer))

            return
        end
        local reason = "OUTDATED"
        local targetStart = 3
        if parts[3] and OUTDATED_REASONS[string.upper(parts[3])] then
            reason = string.upper(parts[3])
            targetStart = 4
        end
        local targetArg = #parts >= targetStart and table.concat(parts, " ", targetStart) or nil
        local channel = GetBroadcastChannel()
        local target = nil
        if targetArg and targetArg ~= "" then
            local upperTarget = string.upper(targetArg)
            if VERSION_CHANNELS[upperTarget] then
                channel = upperTarget
            else
                channel = "WHISPER"
                target = targetArg
            end
        end
        if SendOutdatedDirect(entry, minVer, reason, channel, target) then
            D4:INFO(string.format("Sent outdated notice for %s (v%s+, %s) via %s%s", entry.name, minVer, reason, tostring(channel), target and (" -> " .. target) or ""))
        else
            D4:WARN("Could not send outdated notice (channel unavailable or in combat/lockdown).")
        end
    end, {dev = true})
end
