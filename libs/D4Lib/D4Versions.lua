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
    }

    _G[REGISTRY_KEY] = reg
end

reg.registeredPrefixes = reg.registeredPrefixes or {}
reg.heardChannel = reg.heardChannel or {}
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

local function IsPlainVersion(ver)
    if type(ver) ~= "string" or #ver > 16 then return false end

    return string.match(ver, "^%d+%.%d+$") ~= nil or string.match(ver, "^%d+%.%d+%.%d+$") ~= nil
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

    D4.VersionTab[index] = entry
    reg.byLower[index] = entry
    reg.prefixes[pre] = true
    tinsert(reg.entries, entry)
    reg.entriesDirty = true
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

if reg.frame ~= nil then return end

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

local function HandleIncomingVersion(channel, pref, name, ver, isBatch)
    local key = string.lower(name)
    local entry = reg.byLower[key]
    if entry and (isBatch or entry.prefix == pref) and IsPlainVersion(ver) then
        if ver == entry.version then
            reg.heardChannel[channel .. ":" .. key] = true
        else
            (entry.d4 or D4):CheckVersion(name, ver)
            if entry.foundHigher then reg.heardChannel[channel .. ":" .. key] = true end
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
        if type(msg) ~= "string" or not VERSION_CHANNELS[channel] then return end
        if IsSelfSender(sender) then return end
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
