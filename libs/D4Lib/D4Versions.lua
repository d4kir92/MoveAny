local AddonName, D4 = ...
local REGISTRY_KEY = "D4VersionsRegistry"
local pre = AddonName .. "D4PREFIX"
if #pre > 16 then pre = "D4VERSION" end
D4.VersionTab = D4.VersionTab or {}
if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(pre) end

local reg = _G[REGISTRY_KEY]
if type(reg) ~= "table" then
    reg = {
        entries = {},
        byLower = {},
        prefixes = {},
        broadcastQueue = {},
        broadcastStarted = false,
        chatRegistered = false,
    }

    _G[REGISTRY_KEY] = reg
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
        icon = icon,
        foundHigher = false,
        prefix = pre,
        d4 = D4,
    }

    D4.VersionTab[index] = entry
    reg.byLower[index] = entry
    reg.prefixes[pre] = true
    tinsert(reg.entries, entry)
    table.sort(reg.entries, function(a, b) return string.lower(a.name) < string.lower(b.name) end)
    for i = 1, #reg.entries do
        reg.entries[i].id = i
    end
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
    if entry == nil or entry.foundHigher then return false end
    local ov1, ov2, ov3 = string.split(".", ver)
    local cv1, cv2, cv3 = string.split(".", entry.version or "0.0.0")
    local higher = D4:IsHigherVersion(ov1, ov2, ov3, cv1, cv2, cv3)
    if higher then
        entry.foundHigher = true
        local ownerD4 = entry.d4 or D4
        ownerD4:MSG(string.format("New Version available (v%s -> v%s)", entry.version, ver))
    end
end

if reg.frame ~= nil then return end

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

local PumpBroadcast
PumpBroadcast = function()
    if #reg.broadcastQueue == 0 then return end
    if not CanSendVersion() then
        if C_Timer and C_Timer.After then C_Timer.After(5, PumpBroadcast) end
        return
    end

    local chatType = GetBroadcastChannel()
    if chatType == nil then
        reg.broadcastQueue = {}
        return
    end

    local entry = tremove(reg.broadcastQueue, 1)
    if entry and entry.version and entry.prefix then
        pcall(C_ChatInfo.SendAddonMessage, entry.prefix, string.format("A;%s;V;%s", entry.name, entry.version), chatType)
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
D4:OnEvent(f, function(_, event, ...)
    if event == "PLAYER_REGEN_ENABLED" then
        if reg.broadcastStarted then SetChatListening(true) end
    elseif event == "PLAYER_REGEN_DISABLED" then
        SetChatListening(false)
    elseif event == "CHAT_MSG_ADDON" then
        local pref, msg, channel = ...
        if D4.AnySecret and D4:AnySecret(pref, msg, channel) then return end
        if not reg.prefixes[pref] or type(msg) ~= "string" or not VERSION_CHANNELS[channel] then return end
        local a, name, v, ver, extra = string.split(";", msg)
        if a == "A" and v == "V" and extra == nil and name and ver then
            local entry = reg.byLower[string.lower(name)]
            if entry and entry.prefix == pref and not entry.foundHigher then
                (entry.d4 or D4):CheckVersion(name, ver)
            end
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        D4:UnregisterEvent(f, event)
        D4:After(5, function()
            reg.broadcastStarted = true
            if not (InCombatLockdown and InCombatLockdown()) then SetChatListening(true) end
            if #reg.entries == 0 then return end
            reg.broadcastQueue = {}
            for i = 1, #reg.entries do
                tinsert(reg.broadcastQueue, reg.entries[i])
            end

            PumpBroadcast()
        end, "[D4] CHECK VERSION")
    end
end, "VERSION")
