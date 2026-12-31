local _, D4 = ...
local GUILDMAP_OWNERS = "D4GuildMapOwners"
local GUILDMAP_HOOKS = "D4GuildMapHooks"
local GUILDMAP_MAPS = "D4GuildMapInstances"
local MOD32 = 4294967296
local shareNonceCounter = 0

local function XorByte(a, b)
    if bit ~= nil and bit.bxor ~= nil then return bit.bxor(a, b) end
    local res, p = 0, 1
    while a > 0 or b > 0 do
        local ra, rb = a % 2, b % 2
        if ra ~= rb then res = res + p end
        a = (a - ra) / 2
        b = (b - rb) / 2
        p = p * 2
    end

    return res
end

local function Hash64(seed1, seed2, str)
    local h1, h2 = seed1, seed2
    for i = 1, #str do
        local b = string.byte(str, i)
        h1 = (h1 * 65521 + b * 257 + i * 17) % MOD32
        h2 = (h2 * 65519 + b * 131 + (h1 % 65536)) % MOD32
    end

    for round = 1, 8 do
        h1 = (h1 * 65497 + (h2 % 65536) + round * 4099) % MOD32
        h2 = (h2 * 65479 + (h1 % 65536) + round * 8191) % MOD32
    end

    return format("%08X%08X", h1, h2), h1, h2
end

function D4:NormalizePositionShareMode(mode, fallbackBool)
    if mode == "OFF" or mode == "SAFE" or mode == "ALWAYS" then return mode end
    if mode == true then return "ALWAYS" end
    if mode == false then return "OFF" end
    if fallbackBool == true then return "ALWAYS" end

    return "OFF"
end

function D4:IsSafePositionShareZone()
    if IsInInstance ~= nil then
        local inInst, instType = IsInInstance()
        if not D4:AnySecret(inInst, instType) and inInst and (instType == "pvp" or instType == "arena") then return false end
    end

    local pvpType = nil
    if C_PvP ~= nil and C_PvP.GetZonePVPInfo ~= nil then
        local ok, info = pcall(C_PvP.GetZonePVPInfo)
        if ok and not D4:AnySecret(info) then
            if type(info) == "table" then
                pvpType = info.pvpType
            elseif type(info) == "string" then
                pvpType = info
            end
        end
    end

    if pvpType == nil and GetZonePVPInfo ~= nil then
        local ok, info = pcall(GetZonePVPInfo)
        if ok and not D4:AnySecret(info) and type(info) == "string" then pvpType = info end
    end

    if D4:AnySecret(pvpType) then pvpType = nil end
    if pvpType == "sanctuary" then return true end
    if pvpType == "contested" or pvpType == "hostile" or pvpType == "arena" or pvpType == "combat" then return false end
    if UnitIsPVPFreeForAll ~= nil then
        local ffa = UnitIsPVPFreeForAll("player")
        if not D4:AnySecret(ffa) and ffa then return false end
    end

    if UnitIsPVP ~= nil then
        local pvp = UnitIsPVP("player")
        if not D4:AnySecret(pvp) and pvp then return false end
    end

    return true
end

function D4:GetGuildPasswordKey()
    if IsInGuild == nil or not IsInGuild() then return nil end
    local guildName = GetGuildInfo ~= nil and GetGuildInfo("player") or nil
    if D4:AnySecret(guildName) or type(guildName) ~= "string" or guildName == "" then return nil end
    local realm = (GetNormalizedRealmName ~= nil and GetNormalizedRealmName()) or (GetRealmName ~= nil and GetRealmName()) or ""
    if D4:AnySecret(realm) or type(realm) ~= "string" then realm = "" end
    realm = realm:gsub("[%s%-']", "")

    return realm .. ":" .. guildName
end

function D4:IsPlayerGuildMaster()
    if IsInGuild == nil or not IsInGuild() then return false end
    if GetGuildInfo ~= nil then
        local guildName, _, rankIndex = GetGuildInfo("player")
        if not D4:AnySecret(guildName, rankIndex) and type(guildName) == "string" and guildName ~= "" and type(rankIndex) == "number" then
            return rankIndex == 0
        end
    end

    if IsGuildLeader ~= nil then
        local ok, isLeader = pcall(IsGuildLeader)
        if ok and not D4:AnySecret(isLeader) then return isLeader == true end
    end

    return false
end

function D4:ComputeGuildPasswordTag(guildKey, password)
    if type(guildKey) ~= "string" or guildKey == "" or type(password) ~= "string" or password == "" then return nil end
    local hex = Hash64(2050792981, 1374274471, "MU_TAG:" .. guildKey .. "\000" .. password)

    return string.sub(hex, 1, 8)
end

function D4:EncryptGuildPosition(guildKey, password, plaintext)
    if type(guildKey) ~= "string" or guildKey == "" or type(password) ~= "string" or password == "" or type(plaintext) ~= "string" or plaintext == "" then return nil end
    local tag8 = D4:ComputeGuildPasswordTag(guildKey, password)
    if tag8 == nil then return nil end
    shareNonceCounter = (shareNonceCounter + 1) % 65536
    local nowVal = math.floor(((GetTime ~= nil and GetTime() or 0) * 1000) % 16777216)
    local rndVal = math.random(0, 65535)
    local nonceVal = (nowVal + shareNonceCounter * 257 + rndVal * 13) % 16777216
    local nonce6 = format("%06X", nonceVal)
    local _, h1, h2 = Hash64(324478056, 2615118030, guildKey .. "\000" .. password .. "\000" .. nonce6)
    local out = {}
    for i = 1, #plaintext do
        h1 = (h1 * 65521 + (h2 % 65536) + i * 31) % MOD32
        h2 = (h2 * 65519 + (h1 % 65536) + i * 97) % MOD32
        local ks = math.floor(h1 / 65536) % 256
        out[i] = format("%02X", XorByte(string.byte(plaintext, i), ks))
    end

    local hexCipher = table.concat(out)
    local macHex = Hash64(610839777, 324508639, guildKey .. "\000" .. password .. "\000" .. nonce6 .. "\000" .. hexCipher)
    local mac8 = string.sub(macHex, 1, 8)

    return format("GE%s:%s:%s:%s", tag8, nonce6, mac8, hexCipher)
end

function D4:DecryptGuildPosition(guildKey, password, message)
    if type(guildKey) ~= "string" or guildKey == "" or type(password) ~= "string" or password == "" or type(message) ~= "string" then return nil end
    local tag8, nonce6, mac8, hexCipher = message:match("^GE(%x%x%x%x%x%x%x%x):(%x+):(%x%x%x%x%x%x%x%x):(%x+)$")
    if tag8 == nil or (#hexCipher % 2) ~= 0 or #hexCipher == 0 then return nil end
    if tag8 ~= D4:ComputeGuildPasswordTag(guildKey, password) then return nil end
    local expectedMac = string.sub(Hash64(610839777, 324508639, guildKey .. "\000" .. password .. "\000" .. nonce6 .. "\000" .. hexCipher), 1, 8)
    if mac8 ~= expectedMac then return nil end
    local _, h1, h2 = Hash64(324478056, 2615118030, guildKey .. "\000" .. password .. "\000" .. nonce6)
    local out = {}
    local idx = 0
    for i = 1, #hexCipher, 2 do
        idx = idx + 1
        local b = tonumber(string.sub(hexCipher, i, i + 1), 16)
        if b == nil then return nil end
        h1 = (h1 * 65521 + (h2 % 65536) + idx * 31) % MOD32
        h2 = (h2 * 65519 + (h1 % 65536) + idx * 97) % MOD32
        local ks = math.floor(h1 / 65536) % 256
        out[idx] = string.char(XorByte(b, ks))
    end

    return table.concat(out)
end

function D4:SyncGuildPassword(sourceOwner, guildKey, password, usePassword, activeTag, broadcast)
    if type(guildKey) ~= "string" or guildKey == "" then return end
    for hookOwner, hooks in pairs(_G[GUILDMAP_HOOKS] or {}) do
        if hookOwner ~= sourceOwner and hooks.onGuildPasswordSync ~= nil then
            hooks.onGuildPasswordSync(guildKey, password, usePassword, activeTag)
        end
    end

    if broadcast then
        local active = D4:GetActiveGuildMap()
        if active ~= nil and active.BroadcastPasswordState ~= nil then
            active.BroadcastPasswordState(guildKey, activeTag)
        end
    end
end
function D4:AttachGuildMapHooks()
    local attached = _G.D4GuildMapAttached
    for hookOwner, hooks in pairs(_G[GUILDMAP_HOOKS]) do
        if hooks.attach ~= nil then
            for mapOwner, guild in pairs(_G[GUILDMAP_MAPS]) do
                local key = hookOwner .. ":" .. mapOwner
                if not attached[key] then
                    attached[key] = true
                    hooks.attach(guild)
                end
            end
        end
    end
end

function D4:MarkGuildMapDirty()
    for _, guild in pairs(_G[GUILDMAP_MAPS] or {}) do
        guild.dirty = true
    end
end

function D4:GetActiveGuildMap()
    local maps = _G[GUILDMAP_MAPS]
    local owner = D4:GetGuildMapOwner()

    return maps ~= nil and owner ~= nil and maps[owner] or nil
end

function D4:GetGuildMapOwner()
    local cached = _G.D4GuildMapBestOwner
    if cached ~= nil then return cached end
    local owners = _G[GUILDMAP_OWNERS]
    if owners == nil then return nil end
    local best, bestPriority
    for name, priority in pairs(owners) do
        if best == nil or priority > bestPriority or (priority == bestPriority and name < best) then best, bestPriority = name, priority end
    end

    _G.D4GuildMapBestOwner = best

    return best
end

function D4:CreateGuildMap(options)
    if WorldMapFrame == nil or C_Map == nil or C_Map.GetBestMapForUnit == nil or C_Map.GetPlayerMapPosition == nil or C_Map.GetMapRectOnMap == nil then return nil end
    options = options or {}
    local owner = options.owner or "D4"
    _G[GUILDMAP_OWNERS] = _G[GUILDMAP_OWNERS] or {}
    _G[GUILDMAP_OWNERS][owner] = options.priority or 0
    _G.D4GuildMapBestOwner = nil
    _G[GUILDMAP_HOOKS] = _G[GUILDMAP_HOOKS] or {}
    _G[GUILDMAP_MAPS] = _G[GUILDMAP_MAPS] or {}
    _G.D4GuildMapAttached = _G.D4GuildMapAttached or {}
    _G[GUILDMAP_HOOKS][owner] = {
        isHidden = options.isHidden,
        getClip = options.getClip,
        getZoneSpace = options.getZoneSpace,
        setPinScale = options.setPinScale,
        getPinSizeFactor = options.getPinSizeFactor,
        attach = options.attach,
        getFriends = options.getFriends,
        isFriend = options.isFriend,
        friendLabel = options.friendLabel,
        getCommunities = options.getCommunities,
        getCommunityZones = options.getCommunityZones,
        isCommunity = options.isCommunity,
        communityLabel = options.communityLabel,
        getShareMode = options.getShareMode,
        getGuildPasswordConfig = options.getGuildPasswordConfig,
        onGuildPasswordState = options.onGuildPasswordState,
        onGuildPasswordSync = options.onGuildPasswordSync
    }

    local Guild = {
        owner = owner,
        prefix = "MapUtils",
        tag = "G",
        scale = 10000,
        sendInterval = 10,
        tickInterval = 5,
        minSendGap = 5,
        taxiInterval = 20,
        heartbeat = 90,
        afkHeartbeat = 150,
        moveEpsilon = 0.005,
        expireOwn = 180,
        startJitterMin = 2,
        startJitterMax = 12,
        checkInterval = 0.1,
        memberInterval = 0.5,
        settleDelay = 0.25,
        pruneInterval = 2,
        dotSize = 12,
        levelDotSize = 16,
        levelFontSize = 9,
        levelOffsetX = 1,
        nameFontSize = 10,
        crownSize = 12,
        crownOverlap = 5,
        nameCrownOverlap = 1,
        crownAtlas = "UI-HUD-UnitFrame-Player-Group-LeaderIcon",
        crownTexture = "Interface\\GroupFrame\\UI-Group-LeaderIcon",
        statusIcons = {"Interface\\FriendsFrame\\StatusIcon-Away", "Interface\\FriendsFrame\\StatusIcon-DnD"},
        border = 1.5,
        mask = "Interface\\CharacterFrame\\TempPortraitAlphaMask",
        fallbackColor = {
            r = 0.2,
            g = 1,
            b = 0.4
        },
        textColor = {
            r = 1,
            g = 1,
            b = 1
        },
        friendColor = {
            r = 0.51,
            g = 0.77,
            b = 1
        },
        communityColor = {
            r = 1,
            g = 0.67,
            b = 0.2
        },
        guildColor = {
            r = 0.25,
            g = 1,
            b = 0.25
        },
        drawList = {},
        drawn = {},
        members = {},
        pins = {},
        rects = {},
        online = {},
        ranks = {},
        rosterLevels = {},
        statuses = {},
        rosterZones = {},
        rosterSeen = {},
        selfNames = {},
        selfSenderCache = {},
        selfSenderCacheSize = 0,
        projVisited = {},
        kinship = {},
        elapsed = 0,
        sincePrune = 0,
        lastPinUpdate = 0,
        dirty = true,
        memberDirty = false,
        lastSent = {},
        sources = {
            MapUtils = 180,
            GuildHelper = 180,
            GuildMapDots = 15,
            GuildMap = 20,
            GuildAtlas = 150,
            GuildCrest = 30,
            Kinship = 1900,
            OpenMap = 150
        },
        ownSources = {
            MapUtils = true,
            GuildHelper = true
        }
    }

    function Guild.GetClassColor(class)
        local color = options.getClassColor and options.getClassColor(class)
        return color or RAID_CLASS_COLORS[class or ""] or Guild.fallbackColor
    end

    function Guild.IsActive()
        return D4:GetGuildMapOwner() == Guild.owner
    end

    function Guild.IsSecret(...)
        return D4:AnySecret(...)
    end

    function Guild.GetConfig(key, default)
        if D4.GetConfig == nil then return default end

        return D4:GetConfig(key, default) == true
    end

    function Guild.IsShown()
        return Guild.IsActive() and Guild.GetConfig("GUILDMEMBERPINS", true)
    end

    function Guild.GetShareMode()
        local allHooks = _G[GUILDMAP_HOOKS] or {}
        local ownHooks = allHooks[Guild.owner]
        if ownHooks ~= nil and ownHooks.getShareMode ~= nil then
            local mode = ownHooks.getShareMode()
            if mode ~= nil then return D4:NormalizePositionShareMode(mode) end
        end

        for hookOwner, hooks in pairs(allHooks) do
            if hookOwner ~= Guild.owner and hooks.getShareMode ~= nil then
                local mode = hooks.getShareMode()
                if mode ~= nil then return D4:NormalizePositionShareMode(mode) end
            end
        end

        if D4.GetConfig ~= nil then
            local rawMode = D4:GetConfig("GUILDMEMBERSHAREMODE", nil)
            if rawMode ~= nil then return D4:NormalizePositionShareMode(rawMode) end
            local rawBool = D4:GetConfig("GUILDMEMBERSHARE", false)

            return D4:NormalizePositionShareMode(rawBool)
        end

        return "OFF"
    end

    function Guild.IsSharingEnabled()
        return Guild.IsActive() and Guild.GetShareMode() ~= "OFF"
    end

    function Guild.CanShareNow()
        local mode = Guild.GetShareMode()
        if mode == "ALWAYS" then return true end
        if mode == "SAFE" then return D4:IsSafePositionShareZone() end

        return false
    end

    function Guild.IsSharing()
        return Guild.IsActive() and Guild.CanShareNow()
    end

    function Guild.GetPasswordConfig(guildKey)
        guildKey = guildKey or D4:GetGuildPasswordKey()
        if guildKey == nil then return nil, false, nil end
        local allHooks = _G[GUILDMAP_HOOKS] or {}
        local fallbackPwd, fallbackUse, fallbackActive = nil, false, nil
        local function CheckHook(hooks)
            if hooks == nil or hooks.getGuildPasswordConfig == nil then return nil end
            local pwd, usePwd, activeTag = hooks.getGuildPasswordConfig(guildKey)
            if type(pwd) == "string" and pwd ~= "" then return pwd, usePwd == true, activeTag end
            if activeTag ~= nil and fallbackActive == nil then fallbackPwd, fallbackUse, fallbackActive = pwd, usePwd == true, activeTag end

            return nil
        end

        local pwd, usePwd, activeTag = CheckHook(allHooks[Guild.owner])
        if pwd ~= nil then return pwd, usePwd, activeTag end
        for hookOwner, hooks in pairs(allHooks) do
            if hookOwner ~= Guild.owner then
                pwd, usePwd, activeTag = CheckHook(hooks)
                if pwd ~= nil then return pwd, usePwd, activeTag end
            end
        end

        return fallbackPwd, fallbackUse, fallbackActive
    end

    function Guild.NotifyPasswordState(guildKey, activeTag)
        if type(guildKey) ~= "string" or guildKey == "" then return end
        for _, hooks in pairs(_G[GUILDMAP_HOOKS] or {}) do
            if hooks.onGuildPasswordState ~= nil then hooks.onGuildPasswordState(guildKey, activeTag) end
        end
    end

    function Guild.IsSenderGuildMaster(sender)
        if type(sender) ~= "string" or sender == "" then return false end
        local name = Guild.GetName(sender)
        if Guild.leader == nil then Guild.UpdateRoster() end

        return Guild.leader ~= nil and name == Guild.leader
    end

    function Guild.AnnouncePasswordOnLogin()
        if not Guild.IsActive() or not IsInGuild() or not D4:IsPlayerGuildMaster() then return end
        local guildKey = D4:GetGuildPasswordKey()
        if guildKey == nil then return end
        local pwd, _, activeTag = Guild.GetPasswordConfig(guildKey)
        if type(pwd) ~= "string" or pwd == "" then return end
        local tag = (type(activeTag) == "string" and activeTag ~= "") and activeTag or D4:ComputeGuildPasswordTag(guildKey, pwd)
        if tag ~= nil then Guild.BroadcastPasswordState(guildKey, tag) end
    end

    function Guild.BroadcastPasswordState(guildKey, activeTag)
        if not Guild.IsActive() or not IsInGuild() or not D4:IsPlayerGuildMaster() then return false end
        if C_ChatInfo == nil or C_ChatInfo.SendAddonMessage == nil then return false end
        if InCombatLockdown and InCombatLockdown() then return false end
        if C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then return false end
        if C_GuildInfo ~= nil and C_GuildInfo.CanSpeakInGuildChat ~= nil and not C_GuildInfo.CanSpeakInGuildChat() then return false end
        guildKey = guildKey or D4:GetGuildPasswordKey()
        if guildKey == nil then return false end
        if activeTag == nil then
            local _, _, storedTag = Guild.GetPasswordConfig(guildKey)
            activeTag = storedTag
        end

        local msg = (type(activeTag) == "string" and activeTag ~= "") and ("GP1:" .. activeTag) or "GP0"

        return Guild.Send(msg)
    end

    function Guild.IsHiddenOn(mapID, kind)
        for _, hooks in pairs(_G[GUILDMAP_HOOKS]) do
            if hooks.isHidden ~= nil and hooks.isHidden(mapID, kind or "guild") then return true end
        end

        return false
    end

    function Guild.GetFriends()
        for _, hooks in pairs(_G[GUILDMAP_HOOKS]) do
            local friends = hooks.getFriends ~= nil and hooks.getFriends()
            if friends then return friends end
        end
    end

    function Guild.IsFriend(name)
        for _, hooks in pairs(_G[GUILDMAP_HOOKS]) do
            if hooks.isFriend ~= nil and hooks.isFriend(name) then return true end
        end

        return false
    end

    function Guild.GetFriendLabel()
        for _, hooks in pairs(_G[GUILDMAP_HOOKS]) do
            local label = hooks.friendLabel ~= nil and hooks.friendLabel()
            if label then return label end
        end

        return FRIEND or "Friend"
    end

    function Guild.GetCommunities()
        for _, hooks in pairs(_G[GUILDMAP_HOOKS]) do
            local communities = hooks.getCommunities ~= nil and hooks.getCommunities()
            if communities then return communities end
        end
    end

    function Guild.GetCommunityZones()
        for _, hooks in pairs(_G[GUILDMAP_HOOKS]) do
            local zones = hooks.getCommunityZones ~= nil and hooks.getCommunityZones()
            if zones then return zones end
        end
    end

    function Guild.IsCommunity(name)
        for _, hooks in pairs(_G[GUILDMAP_HOOKS]) do
            local community = hooks.isCommunity ~= nil and hooks.isCommunity(name)
            if community then return community end
        end

        return false
    end

    function Guild.GetCommunityLabel()
        for _, hooks in pairs(_G[GUILDMAP_HOOKS]) do
            local label = hooks.communityLabel ~= nil and hooks.communityLabel()
            if label then return label end
        end

        return "Community"
    end

    function Guild.GetRelationText(member)
        local parts = {}
        local function Add(text, color)
            parts[#parts + 1] = format("|cff%02x%02x%02x%s|r", math.floor(color.r * 255 + 0.5), math.floor(color.g * 255 + 0.5), math.floor(color.b * 255 + 0.5), text)
        end

        if member.friend then Add(Guild.GetFriendLabel(), Guild.friendColor) end
        if member.community then Add(type(member.community) == "string" and member.community or Guild.GetCommunityLabel(), Guild.communityColor) end
        if member.guild then Add(GUILD or "Guild", Guild.guildColor) end

        return #parts > 0 and table.concat(parts, ", ") or nil
    end

    function Guild.GetClip(mapID)
        local low, high = 0, 1
        for _, hooks in pairs(_G[GUILDMAP_HOOKS]) do
            if hooks.getClip ~= nil then
                local hookLow, hookHigh = hooks.getClip(mapID)
                if hookLow ~= nil and hookLow < low then low = hookLow end
                if hookHigh ~= nil and hookHigh > high then high = hookHigh end
            end
        end

        return low, high
    end

    function Guild.SetPinScale(pin, scale)
        for _, hooks in pairs(_G[GUILDMAP_HOOKS]) do
            if hooks.setPinScale ~= nil then hooks.setPinScale(pin, scale) end
        end
    end

    function Guild.GetPinSizeFactor(kind)
        for _, hooks in pairs(_G[GUILDMAP_HOOKS]) do
            if hooks.getPinSizeFactor ~= nil then
                local factor = hooks.getPinSizeFactor(kind or "guild")
                if type(factor) == "number" and factor > 0 then return factor end
            end
        end

        return 1
    end

    function Guild.GetName(sender)
        if Ambiguate ~= nil then return Ambiguate(sender, "none") end

        return sender
    end

    function Guild.GetOwnRosterName()
        if Guild.ownRosterName ~= nil then return Guild.ownRosterName end
        if not D4:IsForever() or UnitGUID == nil or GetNumGuildMembers == nil or GetGuildRosterInfo == nil then return nil end
        local guid = UnitGUID("player")
        if guid == nil or D4:AnySecret(guid) then return nil end
        for index = 1, GetNumGuildMembers() or 0 do
            local memberName, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, memberGUID = GetGuildRosterInfo(index)
            if memberGUID == guid and type(memberName) == "string" then
                Guild.ownRosterName = strlower(strsplit("-", memberName))
                wipe(Guild.selfSenderCache)
                Guild.selfSenderCacheSize = 0

                return Guild.ownRosterName
            end
        end
    end

    function Guild.IsSelfSender(sender)
        local key, ownName = D4:GetPlayerCharacterKey()
        local own = Guild.ownRosterName
        if own == nil and type(sender) == "string" then own = Guild.GetOwnRosterName() end
        if type(sender) == "string" and (key ~= nil or own ~= nil or Guild.ownUnitName ~= nil) then
            if Guild.selfSenderKey ~= key or Guild.selfSenderOwn ~= own then
                wipe(Guild.selfSenderCache)
                Guild.selfSenderCacheSize = 0
                Guild.selfSenderKey = key
                Guild.selfSenderOwn = own
            end
            local cached = Guild.selfSenderCache[sender]
            if cached ~= nil then return cached end
        end

        local matched = false
        if key and (sender == key or sender == ownName) then
            matched = true
        elseif not key or D4:IsForever() then
            local name, realm = Guild.ownUnitName, Guild.ownUnitRealm
            if name == nil then
                name, realm = UnitFullName("player")
                if not D4:CanAccessValues(name, realm) or name == nil then return key == nil end
                if name ~= UNKNOWNOBJECT and name ~= "" then
                    Guild.ownUnitName, Guild.ownUnitRealm = name, realm
                    Guild.ownUnitFull = (realm ~= nil and realm ~= "") and (name .. "-" .. realm) or nil
                end
            end
            if sender == name or (Guild.ownUnitFull ~= nil and sender == Guild.ownUnitFull) then
                matched = true
            end
        end
        if not matched and own ~= nil and type(sender) == "string" then
            matched = own == strlower(strsplit("-", sender))
        end

        if type(sender) == "string" and (key ~= nil or own ~= nil or Guild.ownUnitName ~= nil) then
            if Guild.selfSenderCacheSize >= 1000 then
                wipe(Guild.selfSenderCache)
                Guild.selfSenderCacheSize = 0
            end
            Guild.selfSenderCache[sender] = matched
            Guild.selfSenderCacheSize = Guild.selfSenderCacheSize + 1
        end

        return matched
    end

    function Guild.IsSelf(sender, name)
        if Guild.IsSelfSender(sender) then return true end
        local unitName = Guild.ownUnitName
        if unitName == nil then
            local u = UnitName("player")
            if D4:CanAccessValue(u) and type(u) == "string" and u ~= "" and u ~= UNKNOWNOBJECT then
                unitName = u
                Guild.ownUnitName = u
            end
        end
        if unitName and name == unitName then return true end
        if Guild.ownUnitSpaced == nil and UnitName ~= nil then
            local first, second = UnitName("player", true)
            if D4:CanAccessValues(first, second) and type(first) == "string" and first ~= "" and first ~= UNKNOWNOBJECT then
                if type(second) == "string" and second ~= "" then
                    Guild.ownUnitSpaced = first .. " " .. second
                    Guild.ownUnitDashed = first .. "-" .. second
                else
                    Guild.ownUnitSpaced = false
                end
            end
        end
        if Guild.ownUnitSpaced and (name == Guild.ownUnitSpaced or sender == Guild.ownUnitSpaced or name == Guild.ownUnitDashed) then return true end

        return false
    end

    function Guild.GetOwnPosition()
        local mapID = C_Map.GetBestMapForUnit("player")
        if D4:AnySecret(mapID) or type(mapID) ~= "number" then return nil end
        local pos = C_Map.GetPlayerMapPosition(mapID, "player")
        if pos == nil then return nil end
        local x, y = pos:GetXY()
        if D4:AnySecret(x, y) or type(x) ~= "number" or type(y) ~= "number" or (x == 0 and y == 0) then return nil end

        return mapID, x, y
    end

    function Guild.CanSend()
        if not Guild.IsSharing() or not IsInGuild() or C_ChatInfo == nil or C_ChatInfo.SendAddonMessage == nil then return false end
        if InCombatLockdown and InCombatLockdown() then return false end
        if C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then return false end
        if C_GuildInfo ~= nil and C_GuildInfo.CanSpeakInGuildChat ~= nil and not C_GuildInfo.CanSpeakInGuildChat() then return false end

        return true
    end

    function Guild.Send(message)
        local ok, result = pcall(C_ChatInfo.SendAddonMessage, Guild.prefix, message, "GUILD")

        return ok and (result == nil or result == true or result == 0)
    end

    function Guild.GetOnlineCount()
        if GetNumGuildMembers == nil then return 0 end
        local now = GetTime()
        if Guild.onlineCountTime ~= nil and now - Guild.onlineCountTime < 15 then return Guild.onlineCount or 0 end
        local total, online = GetNumGuildMembers()
        if D4:AnySecret(total, online) then return Guild.onlineCount or 0 end
        local count = 0
        if type(online) == "number" and online > 0 then
            count = online
        elseif type(total) == "number" and total > 0 and GetGuildRosterInfo ~= nil then
            for index = 1, total do
                local _, _, _, _, _, _, _, _, isOnline = GetGuildRosterInfo(index)
                if not D4:AnySecret(isOnline) and isOnline then count = count + 1 end
            end
        end
        if count > 0 or (type(total) == "number" and total > 0) then
            Guild.onlineCount = count
            Guild.onlineCountTime = now
        end

        return count
    end

    function Guild.GetMoveInterval()
        local online = Guild.GetOnlineCount()
        if online >= 150 then return 25 end
        if online >= 80 then return 20 end
        if online >= 30 then return 15 end

        return Guild.sendInterval
    end

    function Guild.Broadcast()
        if not Guild.CanSend() then return end
        local last = Guild.lastSent
        local now = GetTime()
        if last.time ~= nil and now - last.time < Guild.minSendGap then return end
        local mapID, x, y = Guild.GetOwnPosition()
        if mapID == nil then return end
        local taxi = UnitOnTaxi ~= nil and UnitOnTaxi("player")
        local faction = UnitFactionGroup("player")
        local afk = UnitIsAFK ~= nil and UnitIsAFK("player")
        if Guild.IsSecret(taxi, faction) then return end
        if Guild.IsSecret(afk) then afk = false end
        taxi = taxi and 1 or 0
        afk = afk and true or false
        if faction ~= "Horde" and faction ~= "Alliance" then faction = "" end
        local zoneChanged = last.mapID == nil or last.mapID ~= mapID
        local stateChanged = last.taxi ~= taxi or last.faction ~= faction
        local moved = last.x == nil or math.abs(last.x - x) > Guild.moveEpsilon or math.abs(last.y - y) > Guild.moveEpsilon
        local requiredGap
        if zoneChanged or stateChanged then
            requiredGap = Guild.minSendGap
        elseif moved then
            requiredGap = Guild.GetMoveInterval()
            if taxi == 1 and requiredGap < Guild.taxiInterval then requiredGap = Guild.taxiInterval end
        else
            requiredGap = afk and Guild.afkHeartbeat or Guild.heartbeat
        end
        local gap = requiredGap > Guild.minSendGap and (requiredGap - 0.1) or Guild.minSendGap
        if last.time ~= nil and now - last.time < gap then return end
        local _, class = UnitClass("player")
        local body = format("%d:%d:%d:%s:%d:%s:%d:%s", mapID, x * Guild.scale + 0.5, y * Guild.scale + 0.5, class or "", UnitLevel("player") or 0, Guild.owner, taxi, faction)
        local message = Guild.tag .. body
        local guildKey = D4:GetGuildPasswordKey()
        if guildKey ~= nil then
            local pwd, usePwd, activeTag = Guild.GetPasswordConfig(guildKey)
            local canEncrypt = usePwd == true and type(pwd) == "string" and pwd ~= "" and (D4:IsPlayerGuildMaster() or (type(activeTag) == "string" and activeTag ~= "" and D4:ComputeGuildPasswordTag(guildKey, pwd) == activeTag))
            if canEncrypt then
                local encrypted = D4:EncryptGuildPosition(guildKey, pwd, body)
                if encrypted ~= nil then message = encrypted end
            end
        end

        if Guild.Send(message) then last.mapID, last.x, last.y, last.time, last.taxi, last.faction = mapID, x, y, now, taxi, faction end
    end

    function Guild.RefreshTicker()
        local isActive = Guild.IsActive()
        local inGuild = IsInGuild and IsInGuild() or false
        local active = isActive and Guild.IsSharingEnabled() and inGuild
        if Guild.updater ~= nil then Guild.updater:SetShown(isActive) end
        if Guild.frame ~= nil then
            local wantAddon = isActive and inGuild
            if wantAddon and not Guild.addonRegistered then
                Guild.addonRegistered = true
                Guild.frame:RegisterEvent("CHAT_MSG_ADDON")
            elseif not wantAddon and Guild.addonRegistered then
                Guild.addonRegistered = false
                Guild.frame:UnregisterEvent("CHAT_MSG_ADDON")
            end

            if isActive and not Guild.rosterEventsRegistered then
                Guild.rosterEventsRegistered = true
                Guild.frame:RegisterEvent("PLAYER_GUILD_UPDATE")
                Guild.frame:RegisterEvent("GROUP_ROSTER_UPDATE")
                Guild.frame:RegisterEvent("GUILD_ROSTER_UPDATE")
            elseif not isActive and Guild.rosterEventsRegistered then
                Guild.rosterEventsRegistered = false
                Guild.frame:UnregisterEvent("PLAYER_GUILD_UPDATE")
                Guild.frame:UnregisterEvent("GROUP_ROSTER_UPDATE")
                Guild.frame:UnregisterEvent("GUILD_ROSTER_UPDATE")
            end

            if active and not Guild.zoneEventRegistered then
                Guild.zoneEventRegistered = true
                Guild.frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
                Guild.frame:RegisterEvent("ZONE_CHANGED")
                if Guild.frame.RegisterUnitEvent ~= nil then
                    pcall(Guild.frame.RegisterUnitEvent, Guild.frame, "UNIT_FACTION", "player")
                else
                    pcall(Guild.frame.RegisterEvent, Guild.frame, "UNIT_FACTION")
                end
            elseif not active and Guild.zoneEventRegistered then
                Guild.zoneEventRegistered = false
                Guild.frame:UnregisterEvent("ZONE_CHANGED_NEW_AREA")
                Guild.frame:UnregisterEvent("ZONE_CHANGED")
                pcall(Guild.frame.UnregisterEvent, Guild.frame, "UNIT_FACTION")
            end
        end

        if active and Guild.ticker == nil and not Guild.initialBroadcastPending then
            Guild.tickerGen = (Guild.tickerGen or 0) + 1
            local gen = Guild.tickerGen
            Guild.initialBroadcastPending = true
            local minDelay = Guild.startJitterMin or 2
            local maxDelay = Guild.startJitterMax or 12
            local delay = minDelay + math.random() * math.max(0, maxDelay - minDelay)
            C_Timer.After(delay, function()
                if Guild.tickerGen ~= gen then return end
                Guild.initialBroadcastPending = false
                local stillActive = Guild.IsActive() and Guild.IsSharingEnabled() and (IsInGuild and IsInGuild() or false)
                if not stillActive then return end
                Guild.Broadcast()
                if Guild.ticker == nil then
                    Guild.ticker = C_Timer.NewTicker(Guild.tickInterval, Guild.Broadcast)
                end
            end)
        elseif not active then
            if Guild.initialBroadcastPending then
                Guild.tickerGen = (Guild.tickerGen or 0) + 1
                Guild.initialBroadcastPending = false
            end
            if Guild.ticker ~= nil then
                Guild.ticker:Cancel()
                Guild.ticker = nil
            end
        end
    end

    function Guild.Store(sender, source, mapID, x, y, class, level, taxi, faction)
        if type(mapID) ~= "number" or type(x) ~= "number" or type(y) ~= "number" or mapID <= 0 then return end
        if x < 0 or x > 1 or y < 0 or y > 1 or (x == 0 and y == 0) then return end
        local name = Guild.GetName(sender)
        if name == nil or name == "" or Guild.IsSelf(sender, name) then return end
        Guild.online[name] = true
        local now = GetTime()
        local member = Guild.members[name]
        if member == nil then
            member = {
                name = name
            }

            Guild.members[name] = member
        elseif not Guild.ownSources[source] and Guild.ownSources[member.source or ""] and now < member.expire then
            return
        end

        member.source = source
        member.taxi = taxi == "1"
        member.faction = (faction == "Horde" or faction == "Alliance") and faction or nil
        member.mapID, member.x, member.y = mapID, x, y
        if type(class) == "string" and RAID_CLASS_COLORS[class] ~= nil then member.class = class end
        if type(level) == "number" and level > 0 then member.level = level end
        member.time = now
        member.expire = now + (Guild.sources[source] or Guild.expireOwn)
        Guild.memberDirty = true
    end

    function Guild.Remove(sender, source)
        local name = Guild.GetName(sender)
        local member = name and Guild.members[name]
        if member ~= nil and member.source == source then
            Guild.members[name] = nil
            Guild.memberDirty = true
        end
    end

    function Guild.OnKinshipChunk(sender, body)
        local id, index, total, chunk = body:match("^(%d+):(%d+):(%d+):(.*)$")
        index, total = tonumber(index), tonumber(total)
        if id == nil or total < 1 or total > 30 or index < 1 or index > total then return end
        local now = GetTime()
        for key, partial in pairs(Guild.kinship) do
            if now - partial.time > 30 then Guild.kinship[key] = nil end
        end

        local key = sender .. "#" .. id
        local partial = Guild.kinship[key]
        if partial == nil then
            partial = {
                total = total,
                count = 0,
                parts = {},
                time = now
            }

            Guild.kinship[key] = partial
        end

        if partial.total ~= total or partial.parts[index] ~= nil then return end
        partial.parts[index] = chunk
        partial.count = partial.count + 1
        if partial.count < total then return end
        Guild.kinship[key] = nil
        local fields = {}
        for pair in table.concat(partial.parts):gmatch("[^;]+") do
            local k, v = pair:match("^(%w+)=(.*)$")
            if k == "c" or k == "l" or k == "mp" or k == "px" or k == "py" then fields[k] = v:gsub("~(%x%x)", function(h) return string.char(tonumber(h, 16)) end) end
        end

        local x, y = tonumber(fields.px), tonumber(fields.py)
        if x == nil or y == nil then return end
        Guild.Store(sender, "Kinship", tonumber(fields.mp), x / 1000, y / 1000, fields.c, tonumber(fields.l))
    end

    Guild.parsers = {
        MapUtils = function(message, sender)
            if message:sub(1, 1) ~= Guild.tag then return end
            local second = message:sub(2, 2)
            if second == "P" then
                local guildKey = D4:GetGuildPasswordKey()
                if guildKey == nil then return end
                if not Guild.IsSenderGuildMaster(sender) then
                    if Guild.leader == nil then
                        Guild.pendingPasswordMsg = {sender = sender, message = message}
                        Guild.RequestRoster()
                    end

                    return
                end

                if message == "GP0" then
                    Guild.NotifyPasswordState(guildKey, false)
                else
                    local tag8 = message:match("^GP1:(%x%x%x%x%x%x%x%x)$")
                    if tag8 ~= nil then Guild.NotifyPasswordState(guildKey, tag8) end
                end

                return
            end

            local body = nil
            if second == "E" then
                local tag8 = message:match("^GE(%x%x%x%x%x%x%x%x):")
                local guildKey = D4:GetGuildPasswordKey()
                if tag8 == nil or guildKey == nil then return end
                local pwd, _, activeTag = Guild.GetPasswordConfig(guildKey)
                local fromGM = Guild.IsSenderGuildMaster(sender)
                if activeTag == nil or (fromGM and activeTag ~= tag8) then
                    Guild.NotifyPasswordState(guildKey, tag8)
                end

                if type(pwd) ~= "string" or pwd == "" then return end
                body = D4:DecryptGuildPosition(guildKey, pwd, message)
                if body == nil then return end
            else
                body = message:sub(2)
            end

            local mapID, x, y, class, level, source, taxi, faction = strsplit(":", body)
            x, y = tonumber(x), tonumber(y)
            if x == nil or y == nil then return end
            if not Guild.ownSources[source or ""] then source = "MapUtils" end
            Guild.Store(sender, source, tonumber(mapID), x / Guild.scale, y / Guild.scale, class, tonumber(level), taxi, faction)
        end,
        GMD1 = function(message, sender)
            local tag, mapID, x, y, class = strsplit("|", message)
            x, y = tonumber(x), tonumber(y)
            if tag ~= "P" or x == nil or y == nil then return end
            Guild.Store(sender, "GuildMapDots", tonumber(mapID), x / Guild.scale, y / Guild.scale, class)
        end,
        GuildMapEx1 = function(message, sender)
            local _, _, level, class, _, x, y, mapID = strsplit(",", message)
            Guild.Store(sender, "GuildMap", tonumber(mapID), tonumber(x), tonumber(y), class and class:upper(), tonumber(level))
        end,
        GQHMAP = function(message, sender)
            if message == "0" then return Guild.Remove(sender, "GuildAtlas") end
            local mapID, x, y = message:match("^1;(%d+);([%d%.]+);([%d%.]+)$")
            Guild.Store(sender, "GuildAtlas", tonumber(mapID), tonumber(x), tonumber(y))
        end,
        GCF1 = function(message, sender)
            local mapID, x, y, class, level = message:match("^1~POS~[^~]*~(%d+)~([%d%.]+)~([%d%.]+)~(%u+)~(%d+)~%d+$")
            Guild.Store(sender, "GuildCrest", tonumber(mapID), tonumber(x), tonumber(y), class, tonumber(level))
        end,
        OpenMapLoc = function(message, sender)
            local kind, mapID, x, y, class, level = strsplit("\t", message)
            if kind == "L0" then return Guild.Remove(sender, "OpenMap") end
            if kind ~= "L1" then return end
            Guild.Store(sender, "OpenMap", tonumber(mapID), tonumber(x), tonumber(y), class, tonumber(level))
        end,
        Kinship = function(message, sender)
            local kind, body = message:match("^(%u):(.*)$")
            if kind == "P" then
                local mapID, x, y = body:match("^(%d+):(%d+):(%d+):")
                x, y = tonumber(x), tonumber(y)
                if x == nil or y == nil then return end
                Guild.Store(sender, "Kinship", tonumber(mapID), x / 1000, y / 1000)
            elseif kind == "D" then
                Guild.OnKinshipChunk(sender, body)
            end
        end
    }

    function Guild.UpdateRoster()
        if GetNumGuildMembers == nil or GetGuildRosterInfo == nil then return end
        local count = GetNumGuildMembers()
        if D4:AnySecret(count) or type(count) ~= "number" then return end
        Guild.rosterDirty = nil
        Guild.rosterLoaded = true
        Guild.dirty = true
        wipe(Guild.online)
        wipe(Guild.ranks)
        wipe(Guild.rosterLevels)
        wipe(Guild.statuses)
        local leader
        local selfNames = Guild.selfNames
        local stable = D4:GetPlayerCharacterKey() ~= nil
        local hasSecret = D4.HasSecretApi ~= nil and D4:HasSecretApi()
        local function RecordRosterZone(name, zone, class)
            local isSelf = selfNames[name]
            if isSelf == nil then
                isSelf = Guild.IsSelf(name, name)
                if stable then selfNames[name] = isSelf end
            end

            if isSelf then return end
            local entry = Guild.rosterZones[name] or {guild = true}
            entry.name = name
            entry.zone = zone
            entry.class = class
            Guild.rosterZones[name] = entry
            Guild.rosterSeen[name] = true
        end

        for index = 1, count do
            local name, rank, rankIndex, level, _, zone, _, _, online, status, class, _, _, mobile = GetGuildRosterInfo(index)
            if (not hasSecret or not D4:AnySecret(name, rank, rankIndex, online)) and type(name) == "string" then
                name = Guild.GetName(name)
                Guild.online[name] = online and true or false
                Guild.ranks[name] = type(rank) == "string" and rank or nil
                if (not hasSecret or not D4:IsSecret(level)) and type(level) == "number" and level > 0 then Guild.rosterLevels[name] = level end
                if rankIndex == 0 then leader = name end
                if online and (not hasSecret or not D4:IsSecret(status)) then Guild.statuses[name] = Guild.ParseStatus(status) end
                if online and (not hasSecret or not D4:AnySecret(zone, class, mobile)) and not mobile and type(zone) == "string" and zone ~= "" then
                    RecordRosterZone(name, zone, class)
                end
            end
        end

        for name in pairs(Guild.rosterZones) do
            if not Guild.rosterSeen[name] then Guild.rosterZones[name] = nil end
        end

        wipe(Guild.rosterSeen)

        if Guild.leader ~= leader then
            Guild.leader = leader
            Guild.dirty = true
        end

        if Guild.leader ~= nil and Guild.pendingPasswordMsg ~= nil then
            local pending = Guild.pendingPasswordMsg
            Guild.pendingPasswordMsg = nil
            Guild.parsers.MapUtils(pending.message, pending.sender)
        end

        for name in pairs(Guild.members) do
            if Guild.online[name] == false then
                Guild.members[name] = nil
                Guild.dirty = true
            end
        end
    end

    function Guild.ParseStatus(status)
        if status == 1 or status == 2 then return status end
        if type(status) == "string" then
            if status == CHAT_FLAG_AFK or status == "<AFK>" then return 1 end
            if status == CHAT_FLAG_DND or status == "<DND>" then return 2 end
        end

        return nil
    end

    function Guild.GetStatusIcon(name, fallbackStatus)
        local status = (name and Guild.statuses[name]) or fallbackStatus

        return status and Guild.statusIcons[status]
    end

    function Guild.GetStatusMarkup(name, fallbackStatus)
        local icon = Guild.GetStatusIcon(name, fallbackStatus)

        return icon and ("|T" .. icon .. ":0|t") or ""
    end

    function Guild.QueueRoster()
        if Guild.rosterQueued then return end
        Guild.rosterQueued = true
        C_Timer.After(1, function()
            Guild.rosterQueued = nil
            Guild.UpdateRoster()
        end)
    end

    function Guild.RequestRoster()
        local now = GetTime()
        if Guild.lastRoster ~= nil and now - Guild.lastRoster < 30 then return end
        Guild.lastRoster = now
        if C_GuildInfo ~= nil and C_GuildInfo.GuildRoster ~= nil then
            pcall(C_GuildInfo.GuildRoster)
        elseif GuildRoster ~= nil then
            pcall(GuildRoster)
        end
    end

    function Guild.Prune()
        local now = GetTime()
        for name, member in pairs(Guild.members) do
            if now > member.expire then
                Guild.members[name] = nil
                Guild.memberDirty = true
            end
        end
    end

    function Guild.GetRect(sourceID, targetID)
        local bySource = Guild.rects[sourceID]
        if bySource == nil then
            bySource = {}
            Guild.rects[sourceID] = bySource
        end

        local rect = bySource[targetID]
        if rect == nil then
            local minX, maxX, minY, maxY = C_Map.GetMapRectOnMap(sourceID, targetID)
            if minX ~= nil and maxX ~= nil and minY ~= nil and maxY ~= nil and minX < maxX and minY < maxY then
                rect = {minX, maxX, minY, maxY}
            else
                rect = false
            end

            bySource[targetID] = rect
        end

        return rect or nil
    end

    function Guild.Project(sourceID, targetID, x, y)
        local visited = wipe(Guild.projVisited)
        while sourceID ~= targetID do
            if visited[sourceID] then return nil end
            visited[sourceID] = true
            local rect = Guild.GetRect(sourceID, targetID)
            if rect ~= nil then return rect[1] + x * (rect[2] - rect[1]), rect[3] + y * (rect[4] - rect[3]) end
            rect = Guild.GetRect(targetID, sourceID)
            if rect ~= nil then return (x - rect[1]) / (rect[2] - rect[1]), (y - rect[3]) / (rect[4] - rect[3]) end
            local info = C_Map.GetMapInfo(sourceID)
            local parentID = info and info.parentMapID
            if parentID == nil or parentID == 0 then return nil end
            rect = Guild.GetRect(sourceID, parentID)
            if rect == nil then return nil end
            x, y = rect[1] + x * (rect[2] - rect[1]), rect[3] + y * (rect[4] - rect[3])
            sourceID = parentID
        end

        return x, y
    end

    function Guild.IsGrouped(name)
        return UnitInParty(name) or UnitInRaid(name)
    end

    function Guild.IsLeader(name)
        return name == Guild.leader
    end

    function Guild.HasCrownAtlas()
        return C_Texture ~= nil and C_Texture.GetAtlasInfo ~= nil and C_Texture.GetAtlasInfo(Guild.crownAtlas) ~= nil
    end

    function Guild.GetCrownMarkup()
        if CreateAtlasMarkup ~= nil and Guild.HasCrownAtlas() then return CreateAtlasMarkup(Guild.crownAtlas, 14, 14) end

        return "|T" .. Guild.crownTexture .. ":14:14|t"
    end

    function Guild.OnPinEnter(pin)
        if pin.zoneMembers ~= nil then
            GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
            local zones = {}
            local commonZone
            for index, member in ipairs(pin.zoneMembers) do
                local info = member.mapID and C_Map.GetMapInfo(member.mapID)
                local rosterMember = Guild.rosterZones[member.name]
                local zone = member.zone or (info and info.name) or (rosterMember and rosterMember.zone)
                zones[index] = zone
                if index == 1 then
                    commonZone = zone
                elseif zone ~= commonZone then
                    commonZone = nil
                end
            end

            local anyFriend = false
            local anyCommunity = false
            for _, member in ipairs(pin.zoneMembers) do
                if member.friend then anyFriend = true end
                if member.community then anyCommunity = true end
            end

            GameTooltip:SetText(commonZone or ((anyFriend or anyCommunity) and Guild.GetRelationText({friend = anyFriend or nil, community = anyCommunity or nil, guild = true})) or GUILD)
            for index, member in ipairs(pin.zoneMembers) do
                local color = Guild.GetClassColor(member.class)
                local details = {}
                local rank = member.guild and (member.rank or Guild.ranks[member.name]) or nil
                local level = Guild.rosterLevels[member.name] or member.level
                local relation = (anyFriend or anyCommunity) and Guild.GetRelationText(member)
                if relation then details[#details + 1] = relation end
                if rank ~= nil and rank ~= "" then details[#details + 1] = rank end
                if level ~= nil then details[#details + 1] = format("%s %d", LEVEL or "Level", level) end
                if commonZone == nil and zones[index] ~= nil then details[#details + 1] = zones[index] end
                local text = Guild.GetStatusMarkup(member.name, member.status) .. member.name
                if #details > 0 then text = text .. " (" .. table.concat(details, ", ") .. ")" end
                GameTooltip:AddLine(text, color.r, color.g, color.b, true)
            end
            GameTooltip:Show()

            return
        end

        local member = pin.member
        if member == nil then return end
        GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
        local color = Guild.GetClassColor(member.class)
        GameTooltip:SetText(Guild.GetStatusMarkup(member.name, member.status) .. member.name, color.r, color.g, color.b)
        local relation = (member.friend or member.community) and Guild.GetRelationText(member)
        if relation then GameTooltip:AddLine(relation, 1, 1, 1) end
        local rank = member.guild ~= false and (member.rank or Guild.ranks[member.name]) or nil
        if rank ~= nil then
            if (member.debug and Guild.debug.crown) or (not member.debug and Guild.IsLeader(member.name)) then rank = Guild.GetCrownMarkup() .. " " .. rank end
            GameTooltip:AddLine(rank, 0.25, 1, 0.25)
        end

        local info = C_Map.GetMapInfo(member.mapID)
        if member.level ~= nil then GameTooltip:AddLine(format("%s %d", LEVEL or "Level", member.level), 1, 1, 1) end
        if member.taxi then
            local labels = Guild.debugLabels[GetLocale()] or Guild.debugLabels.enUS
            GameTooltip:AddLine(labels.flying, 1, 0.82, 0)
        end
        if info ~= nil and info.name ~= nil then GameTooltip:AddLine(info.name, 1, 1, 1) end
        GameTooltip:AddLine(format(D4:Trans("LID_GUILDMEMBERSEEN"), math.max(0, math.floor(GetTime() - member.time))), 0.7, 0.7, 0.7)
        if member.source ~= nil then GameTooltip:AddLine(member.source, 0.5, 0.5, 0.5) end
        GameTooltip:Show()
    end

    function Guild.CreatePin(canvas)
        local pin = CreateFrame("Frame", nil, canvas)
        pin:EnableMouse(true)
        pin.border = pin:CreateTexture(nil, "BACKGROUND")
        pin.border:SetAllPoints()
        pin.border:SetTexture(Guild.mask)
        pin.border:SetVertexColor(0, 0, 0, 0.9)
        pin.dot = pin:CreateTexture(nil, "ARTWORK")
        pin.dot:SetTexture(Guild.mask)
        pin.mask = pin:CreateMaskTexture()
        pin.mask:SetTexture(Guild.mask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        pin.mask:SetAllPoints(pin.dot)
        pin.dot:AddMaskTexture(pin.mask)
        pin.crown = pin:CreateTexture(nil, "OVERLAY")
        if pin.crown.SetAtlas ~= nil and Guild.HasCrownAtlas() then
            pin.crown:SetAtlas(Guild.crownAtlas)
        else
            pin.crown:SetTexture(Guild.crownTexture)
        end

        pin.level = pin:CreateFontString(nil, "OVERLAY")
        pin.name = pin:CreateFontString(nil, "OVERLAY")
        pin:SetScript("OnEnter", Guild.OnPinEnter)
        pin:SetScript("OnLeave", function(sel) if GameTooltip:IsOwned(sel) then GameTooltip:Hide() end end)
        pin:SetScript("OnHide", function(sel) if GameTooltip:IsOwned(sel) then GameTooltip:Hide() end end)

        return pin
    end

    function Guild.SetLabel(label, text, size, color)
        if text == nil then
            label:Hide()

            return
        end

        if label.size ~= size then
            label:SetFont(STANDARD_TEXT_FONT, size, "OUTLINE")
            label.size = size
        end

        label:SetText(text)
        label:SetTextColor(color.r, color.g, color.b, 1)
        label:Show()
    end

    function Guild.GetPinLevel(canvas)
        if not InCombatLockdown() and WorldMapFrame.GetPinFrameLevelsManager ~= nil then
            local manager = WorldMapFrame:GetPinFrameLevelsManager()
            if manager ~= nil and manager.GetValidFrameLevel ~= nil then
                local ok, level = pcall(manager.GetValidFrameLevel, manager, "PIN_FRAME_LEVEL_GROUP_MEMBER")
                if ok and type(level) == "number" then return level end
            end
        end

        return canvas:GetFrameLevel() + 30
    end

    Guild.debug = {enabled = false, taxi = false, crown = false, y = 0}
    Guild.debugArrows = {}
    if type(_G["D4GuildMapDebugLabels"]) ~= "table" then
        _G["D4GuildMapDebugLabels"] = {
            deDE = {flying = "Auf einem Taxiflug", crown = "Gildenleiter-Krone", enabled = "Eigenen Gildenmarker testen", taxi = "Taxiflug", title = "Gildenmarker-Test", y = "Y-Versatz"},
            enUS = {flying = "On a taxi flight", crown = "Guild leader crown", enabled = "Test own guild marker", taxi = "Taxi flight", title = "Guild marker test", y = "Y offset"},
            esES = {flying = "En un vuelo de transporte", crown = "Corona de maestro de hermandad", enabled = "Probar mi marcador de hermandad", taxi = "Vuelo de transporte", title = "Prueba de marcador", y = "Desplazamiento Y"},
            esMX = {flying = "En un vuelo de transporte", crown = "Corona de maestro de hermandad", enabled = "Probar mi marcador de hermandad", taxi = "Vuelo de transporte", title = "Prueba de marcador", y = "Desplazamiento Y"},
            frFR = {flying = "Sur un trajet aérien", crown = "Couronne de chef de guilde", enabled = "Tester mon marqueur de guilde", taxi = "Trajet aérien", title = "Test du marqueur de guilde", y = "Décalage Y"},
            itIT = {flying = "Su un volo di trasporto", crown = "Corona del capogilda", enabled = "Prova il mio indicatore di gilda", taxi = "Volo di trasporto", title = "Prova indicatore di gilda", y = "Scostamento Y"},
            koKR = {flying = "비행 경로로 이동 중", crown = "길드장 왕관", enabled = "내 길드 지도 표시 테스트", taxi = "비행 경로 이동", title = "길드 지도 표시 테스트", y = "Y 오프셋"},
            ptBR = {flying = "Em um voo de transporte", crown = "Coroa do mestre da guilda", enabled = "Testar meu marcador de guilda", taxi = "Voo de transporte", title = "Teste de marcador da guilda", y = "Deslocamento Y"},
            ruRU = {flying = "В полёте на такси", crown = "Корона главы гильдии", enabled = "Проверить свой маркер гильдии", taxi = "Полёт на такси", title = "Проверка маркера гильдии", y = "Смещение Y"},
            zhCN = {flying = "正在乘坐飞行坐骑", crown = "公会会长皇冠", enabled = "测试自己的公会标记", taxi = "飞行路线", title = "公会标记测试", y = "Y轴偏移"},
            zhTW = {flying = "正在搭乘飛行坐騎", crown = "公會會長皇冠", enabled = "測試自己的公會標記", taxi = "飛行路線", title = "公會標記測試", y = "Y軸偏移"}
        }
    end

    Guild.debugLabels = _G["D4GuildMapDebugLabels"]

    function Guild.SetDebugArrowHidden(hidden)
        if not hidden and not Guild.debugArrowHidden then return end
        Guild.debugArrowHidden = hidden
        if hidden and WorldMapFrame.EnumeratePinsByTemplate ~= nil then
            for pin in WorldMapFrame:EnumeratePinsByTemplate("GroupMembersPinTemplate") do
                if pin.SetShouldShowUnits ~= nil then
                    if not Guild.debugArrows[pin] then
                        Guild.debugArrows[pin] = true
                        hooksecurefunc(pin, "SetShouldShowUnits", function(arrow, unit, shown)
                            if Guild.debugArrowHidden and unit == "player" and shown then arrow:SetShouldShowUnits("player", false) end
                        end)
                    end
                    pin:SetShouldShowUnits("player", false)
                    if pin.StopPlayerPing ~= nil then pin:StopPlayerPing() end
                end
            end
        elseif not hidden then
            for pin in pairs(Guild.debugArrows) do
                if pin.UpdateShownUnits ~= nil then pin:UpdateShownUnits() end
            end
        end
    end

    function Guild.UpdateDebugMember()
        local debug = Guild.debug
        local mapID, x, y
        if debug.enabled and Guild.IsActive() then mapID, x, y = Guild.GetOwnPosition() end
        if mapID == nil then
            Guild.members[debug] = nil
            return
        end
        local member = Guild.members[debug] or {}
        Guild.members[debug] = member
        member.debug = true
        member.name = UnitName("player")
        member.mapID, member.x, member.y = mapID, x, y
        member.class = select(2, UnitClass("player"))
        member.level = UnitLevel("player")
        local _, rank = GetGuildInfo("player")
        member.rank = not Guild.IsSecret(rank) and type(rank) == "string" and rank or nil
        member.faction = UnitFactionGroup("player")
        member.taxi = debug.taxi
        member.source = Guild.owner
        member.time, member.expire = GetTime(), math.huge
    end

    function Guild.ToggleDebugMenu()
        if Guild.debugMenu ~= nil then
            Guild.debugMenu:SetShown(not Guild.debugMenu:IsShown())
            return
        end
        local labels = Guild.debugLabels[GetLocale()] or Guild.debugLabels.enUS
        local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
        Guild.debugMenu = frame
        frame:SetSize(350, 235)
        frame:SetPoint("CENTER")
        frame:SetFrameStrata("DIALOG")
        frame:SetClampedToScreen(true)
        frame:EnableMouse(true)
        frame:SetMovable(true)
        frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart", frame.StartMoving)
        frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
        frame:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1})
        frame:SetBackdropColor(0.08, 0.08, 0.08, 0.98)
        frame:SetBackdropBorderColor(0.4, 0.4, 0.4, 1)
        local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 16, -16)
        title:SetText(labels.title)
        local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT")
        close:SetScript("OnClick", function() frame:Hide() end)
        for index, key in ipairs({"enabled", "taxi", "crown"}) do
            local check = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
            check:SetPoint("TOPLEFT", 14, -42 - (index - 1) * 32)
            check:SetChecked(Guild.debug[key])
            local label = check.text or check.Text or check:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            label:ClearAllPoints()
            label:SetPoint("LEFT", check, "RIGHT", 2, 0)
            label:SetText(labels[key])
            check:SetScript("OnClick", function(button)
                Guild.debug[key] = button:GetChecked() == true
                Guild.UpdateDebugMember()
                Guild.dirty = true
                Guild.UpdatePins()
            end)
        end
        local slider = CreateFrame("Slider", nil, frame, "OptionsSliderTemplate")
        slider:SetPoint("TOPLEFT", 28, -175)
        slider:SetSize(290, 18)
        slider:SetMinMaxValues(-100, 100)
        slider:SetValueStep(1)
        slider:SetObeyStepOnDrag(true)
        slider.Low = slider.Low or slider:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        slider.High = slider.High or slider:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        slider.Text = slider.Text or slider:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        slider.Low:SetPoint("TOPLEFT", slider, "BOTTOMLEFT", 0, -2)
        slider.High:SetPoint("TOPRIGHT", slider, "BOTTOMRIGHT", 0, -2)
        slider.Text:SetPoint("BOTTOM", slider, "TOP", 0, 3)
        slider.Low:SetText("-100")
        slider.High:SetText("100")
        slider:SetValue(Guild.debug.y)
        slider.Text:SetText(labels.y .. ": " .. Guild.debug.y)
        slider:SetScript("OnValueChanged", function(control, value)
            Guild.debug.y = math.floor(value + 0.5)
            control.Text:SetText(labels.y .. ": " .. Guild.debug.y)
            Guild.dirty = true
            Guild.UpdatePins()
        end)
    end

    function Guild.GetZoneSpace(mapID)
        if mapID == nil or (not Guild.GetConfig("GUILDMEMBERZONES", true) and Guild.GetCommunityZones() == nil) then return nil end
        for _, hooks in pairs(_G[GUILDMAP_HOOKS]) do
            if hooks.getZoneSpace ~= nil then
                local space = hooks.getZoneSpace(mapID)
                if space ~= nil then return space end
            end
        end
    end

    function Guild.GetZonePoints(mapID, space)
        if Guild.zoneMapID == mapID and Guild.zoneSpaceID == space then return Guild.zonePoints end
        Guild.zoneMapID, Guild.zoneSpaceID = mapID, space
        local points = {}
        Guild.zonePoints = points
        local zoneType = Enum and Enum.UIMapType and Enum.UIMapType.Zone
        if zoneType == nil or C_Map.GetMapChildrenInfo == nil then return points end
        local info = C_Map.GetMapInfo(mapID)
        local currentZone = info and info.mapType == zoneType and info.name
        if currentZone then points[currentZone] = {x = 0.5, y = 0.5} end
        local hostRect = space ~= nil and space ~= mapID and Guild.GetRect(mapID, space)
        local sourceMap = hostRect and space or mapID
        for _, zone in ipairs(C_Map.GetMapChildrenInfo(sourceMap, zoneType, true) or {}) do
            if zone.name ~= currentZone then
                local x, y = Guild.Project(zone.mapID, sourceMap, 0.5, 0.5)
                if x and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
                    if hostRect then
                        x = (x - hostRect[1]) / (hostRect[2] - hostRect[1])
                        y = (y - hostRect[3]) / (hostRect[4] - hostRect[3])
                    end
                    if points[zone.name] == nil then
                        points[zone.name] = {x = x, y = y}
                    else
                        points[zone.name] = false
                    end
                end
            end
        end

        return points
    end

    Guild.pieClasses = {}
    Guild.pieCounts = {}
    Guild.pieSectors = {}
    Guild.pieColors = {}
    Guild.pieSig = {}
    Guild.zoneOrder = {}
    Guild.zoneGroups = {}
    Guild.zoneAdded = {}
    Guild.zoneGroupPool = {}
    Guild.mergePoints = {}
    Guild.mergePointPool = {}
    Guild.mergeGroups = {}
    Guild.mergeGroupPool = {}
    Guild.mergeMemberPool = {}

    function Guild.DrawZonePie(pin, members, size, inset, fontSize)
        local classes = wipe(Guild.pieClasses)
        local counts = wipe(Guild.pieCounts)
        for _, member in ipairs(members) do
            local class = member.class or ""
            if counts[class] == nil then
                classes[#classes + 1] = class
                counts[class] = 0
            end
            counts[class] = counts[class] + 1
        end
        table.sort(classes)

        if pin.pie == nil then
            pin.pie = CreateFrame("Frame", nil, pin)
            pin.pie:SetAllPoints()
            pin.pie:SetFrameLevel(pin:GetFrameLevel() + 1)
            pin.pie.count = pin.pie:CreateFontString(nil, "OVERLAY")
            pin.pie.count:SetPoint("CENTER")
            pin.pie.runs = {}
        end

        local pie = pin.pie
        local targetLevel = pin:GetFrameLevel() + 1
        if pie:GetFrameLevel() ~= targetLevel then pie:SetFrameLevel(targetLevel) end
        pie:Show()
        Guild.SetLabel(pie.count, #members > 1 and #members or nil, fontSize, Guild.textColor)
        local signature = wipe(Guild.pieSig)
        local sectors = wipe(Guild.pieSectors)
        local colors = wipe(Guild.pieColors)
        local total = 0
        for _, class in ipairs(classes) do
            total = total + counts[class]
            sectors[#sectors + 1] = total / #members
            local color = Guild.GetClassColor(class)
            colors[#colors + 1] = color
            signature[#signature + 1] = format("%s:%d:%.3f:%.3f:%.3f", class, counts[class], color.r, color.g, color.b)
        end
        local key = table.concat(signature, "|")
        if pie.key == key and pie.size ~= nil and math.abs(pie.size - size) < 0.01 and pie.inset ~= nil and math.abs(pie.inset - inset) < 0.01 then return end
        pie.key, pie.size, pie.inset = key, size, inset

        local resolution = 24
        local pixel = size / resolution
        local radius = resolution / 2 - inset / pixel
        local radiusSq = radius * radius
        local used = 0
        for row = 0, resolution - 1 do
            local y = row + 0.5 - resolution / 2
            local ySq = y * y
            local start, previous
            for column = 0, resolution do
                local x = column + 0.5 - resolution / 2
                local sector
                if x * x + ySq < radiusSq then
                    local angle = (math.atan2(x, -y) / (2 * math.pi)) % 1
                    sector = 1
                    while angle >= sectors[sector] do sector = sector + 1 end
                end
                if sector ~= previous then
                    if previous ~= nil then
                        used = used + 1
                        local run = pie.runs[used]
                        if run == nil then
                            run = pie:CreateTexture(nil, "ARTWORK")
                            pie.runs[used] = run
                        end
                        local color = colors[previous]
                        run:SetColorTexture(color.r, color.g, color.b)
                        run:SetPoint("TOPLEFT", pie, "TOPLEFT", start * pixel, -row * pixel)
                        run:SetSize((column - start) * pixel, pixel)
                        run:Show()
                    end
                    start, previous = column, sector
                end
            end
        end
        for index = used + 1, #pie.runs do pie.runs[index]:Hide() end
    end

    function Guild.PrepareGroupPin(pin, members, zone)
        table.sort(members, function(a, b) return a.name < b.name end)
        pin.member, pin.zone, pin.zoneMembers = nil, zone, members
        pin.pieDirty = true
        local communityOnly = #members > 0
        for _, member in ipairs(members) do
            if not member.community or member.guild or member.friend then
                communityOnly = false
                break
            end
        end
        if communityOnly then
            pin.border:SetVertexColor(Guild.communityColor.r, Guild.communityColor.g, Guild.communityColor.b, 1)
        else
            pin.border:SetVertexColor(0, 0, 0, 0.9)
        end
        pin.dot:Hide()
        pin.level:Hide()
        pin.name:Hide()
        pin.crown:Hide()
    end

    function Guild.SetGroupPin(pin, members, zone, size, scale)
        Guild.PrepareGroupPin(pin, members, zone)
        pin.pieDirty = nil
        Guild.DrawZonePie(pin, members, size, Guild.border / scale, Guild.levelFontSize / scale)
    end

    local function CompareMergePoints(a, b)
        if a.x == b.x then return a.index < b.index end

        return a.x < b.x
    end

    local function GetMergeRoot(point)
        while point.root ~= point do
            point.root = point.root.root
            point = point.root
        end

        return point
    end

    function Guild.MergeOverlappingPins(canvas, count, size, scale)
        local points = wipe(Guild.mergePoints)
        local pointPool = Guild.mergePointPool
        local pCount = 0
        local maxSize = size
        for index = 1, count do
            local pin = Guild.pins[index]
            if not (pin.member and pin.member.debug) then
                local _, _, _, x, y = pin:GetPoint(1)
                local pinSize = pin:GetWidth()
                if pinSize == nil or pinSize <= 0 then pinSize = size end
                if pinSize > maxSize then maxSize = pinSize end
                pCount = pCount + 1
                local point = pointPool[pCount]
                if point == nil then
                    point = {}
                    pointPool[pCount] = point
                end

                point.pin, point.x, point.y, point.size, point.index, point.root = pin, x, y, pinSize, index, point
                points[#points + 1] = point
            end
        end
        table.sort(points, CompareMergePoints)

        for index, point in ipairs(points) do
            for otherIndex = index + 1, #points do
                local other = points[otherIndex]
                local dx = other.x - point.x
                if dx >= maxSize then break end
                local limit = (point.size + other.size) * 0.5
                local dy = other.y - point.y
                if dx * dx + dy * dy < limit * limit then GetMergeRoot(other).root = GetMergeRoot(point) end
            end
        end

        local groups = wipe(Guild.mergeGroups)
        local groupPool = Guild.mergeGroupPool
        local gCount = 0
        for _, point in ipairs(points) do
            local root = GetMergeRoot(point)
            local group = groups[root]
            if group == nil then
                gCount = gCount + 1
                group = groupPool[gCount]
                if group == nil then
                    group = {}
                    groupPool[gCount] = group
                else
                    wipe(group)
                end

                groups[root] = group
            end
            group[#group + 1] = point
        end

        local memberPool = Guild.mergeMemberPool
        local mCount = 0
        for _, group in pairs(groups) do
            if #group > 1 then
                mCount = mCount + 1
                local members = memberPool[mCount]
                if members == nil then
                    members = {}
                    memberPool[mCount] = members
                else
                    wipe(members)
                end

                local x, y, groupSize = 0, 0, 0
                local pin = group[1].pin
                for _, point in ipairs(group) do
                    local other = point.pin
                    if other.zoneMembers then
                        for _, member in ipairs(other.zoneMembers) do
                            members[#members + 1] = member
                        end
                    else
                        members[#members + 1] = other.member
                    end
                    x, y = x + point.x, y + point.y
                    if point.size > groupSize then groupSize = point.size end
                    if other ~= pin then
                        other.pieDirty = nil
                        other:Hide()
                    end
                end
                if groupSize > 0 then pin:SetSize(groupSize, groupSize) end
                Guild.PrepareGroupPin(pin, members, nil)
                Guild.SetPinScale(pin, scale)
                pin:ClearAllPoints()
                pin:SetPoint("CENTER", canvas, "TOPLEFT", x / #group, y / #group)
            end
        end
    end

    function Guild.UpdateZonePins(canvas, mapID, count, scale, width, height, level, guildSize, communitySize, guildShown, friends, communities, communityZones)
        local showGuildZones = guildShown and Guild.GetConfig("GUILDMEMBERZONES", true)
        local showCommunityZones = communityZones ~= nil
        if not showGuildZones and not showCommunityZones then return count end
        local now = GetTime()
        local groups = wipe(Guild.zoneGroups)
        local zoneAdded = wipe(Guild.zoneAdded)
        local groupPool = Guild.zoneGroupPool
        local gCount = 0
        local function AcquireZoneGroup(zone)
            local group = groups[zone]
            if group ~= nil then return group end
            gCount = gCount + 1
            group = groupPool[gCount]
            if group == nil then
                group = {}
                groupPool[gCount] = group
            else
                wipe(group)
            end

            groups[zone] = group
            return group
        end

        local function IsTracked(name)
            local tracked = Guild.members[name]
            local friend = friends and friends[name]
            local comm = communities and communities[name]

            return (tracked ~= nil and tracked.expire > now) or (friend ~= nil and friend.expire > now) or (comm ~= nil and comm.expire > now)
        end

        if showGuildZones then
            for name, member in pairs(Guild.rosterZones) do
                if not IsTracked(name) and not Guild.IsGrouped(name) then
                    member.guild = true
                    member.friend = Guild.IsFriend(name) or nil
                    member.community = Guild.IsCommunity(name) or nil
                    local group = AcquireZoneGroup(member.zone)
                    group[#group + 1] = member
                    zoneAdded[name] = member
                end
            end
        end

        if showCommunityZones then
            for name, member in pairs(communityZones) do
                local existing = zoneAdded[name]
                if existing ~= nil then
                    existing.community = member.community or existing.community
                elseif not IsTracked(name) and not Guild.IsGrouped(name) then
                    member.guild = Guild.online[name] ~= nil or nil
                    member.friend = Guild.IsFriend(name) or nil
                    member.community = member.clubName or member.community or true
                    local group = AcquireZoneGroup(member.zone)
                    group[#group + 1] = member
                    zoneAdded[name] = member
                end
            end
        end
        if next(groups) == nil then return count end

        local zoneOrder = wipe(Guild.zoneOrder)
        for zone in pairs(groups) do
            zoneOrder[#zoneOrder + 1] = zone
        end
        table.sort(zoneOrder)

        local points = Guild.GetZonePoints(mapID, Guild.GetZoneSpace(mapID))
        for _, zone in ipairs(zoneOrder) do
            local point = points[zone]
            if point then
                local members = groups[zone]
                local onlyCommunity = true
                for _, member in ipairs(members) do
                    if member.guild or member.friend or not member.community then
                        onlyCommunity = false
                        break
                    end
                end
                local pinSize = onlyCommunity and communitySize or guildSize
                count = count + 1
                local pin = Guild.pins[count]
                if pin == nil then
                    pin = Guild.CreatePin(canvas)
                    Guild.pins[count] = pin
                end
                if pin:GetFrameLevel() ~= level then pin:SetFrameLevel(level) end
                pin:SetSize(pinSize, pinSize)
                Guild.PrepareGroupPin(pin, members, zone)
                Guild.SetPinScale(pin, scale)
                pin:ClearAllPoints()
                pin:SetPoint("CENTER", canvas, "TOPLEFT", width * point.x, -height * point.y)
                pin:Show()
            end
        end

        return count
    end

    function Guild.HidePins()
        Guild.SetDebugArrowHidden(false)
        for _, pin in ipairs(Guild.pins) do
            pin:Hide()
        end
    end

    function Guild.CollectMembers(guildShown, friends, communities, now)
        local list, drawn = Guild.drawList, Guild.drawn
        wipe(list)
        wipe(drawn)
        if guildShown then
            for name, member in pairs(Guild.members) do
                if member.debug then
                    member.guild, member.friend, member.community = true, nil, nil
                    list[#list + 1] = member
                elseif member.expire > now and not Guild.IsGrouped(name) then
                    member.guild = true
                    member.friend = Guild.IsFriend(name) or nil
                    member.community = Guild.IsCommunity(name) or nil
                    list[#list + 1] = member
                    drawn[name] = true
                end
            end
        end

        if friends then
            for name, member in pairs(friends) do
                local tracked = Guild.members[name]
                local guildFresh = guildShown and tracked ~= nil and tracked.expire > now
                if member.expire > now and not drawn[name] and not guildFresh and not Guild.IsGrouped(name) then
                    member.friend = true
                    member.guild = Guild.online[name] ~= nil or nil
                    member.community = Guild.IsCommunity(name) or nil
                    list[#list + 1] = member
                    drawn[name] = true
                end
            end

            if not guildShown then
                for name, member in pairs(Guild.members) do
                    if not member.debug and not drawn[name] and member.expire > now and Guild.IsFriend(name) and not Guild.IsGrouped(name) then
                        member.guild, member.friend = true, true
                        member.community = Guild.IsCommunity(name) or nil
                        list[#list + 1] = member
                        drawn[name] = true
                    end
                end
            end
        end

        if communities then
            for name, member in pairs(communities) do
                local tracked = Guild.members[name]
                local guildFresh = guildShown and tracked ~= nil and tracked.expire > now
                if member.expire > now and not drawn[name] and not guildFresh and not Guild.IsGrouped(name) then
                    member.community = member.clubName or Guild.IsCommunity(name) or true
                    member.guild = Guild.online[name] ~= nil or nil
                    member.friend = Guild.IsFriend(name) or nil
                    list[#list + 1] = member
                    drawn[name] = true
                end
            end

            if not guildShown then
                for name, member in pairs(Guild.members) do
                    local community = not member.debug and not drawn[name] and member.expire > now and Guild.IsCommunity(name)
                    if community and not Guild.IsGrouped(name) then
                        member.guild = true
                        member.community = community
                        member.friend = Guild.IsFriend(name) or nil
                        list[#list + 1] = member
                        drawn[name] = true
                    end
                end
            end
        end

        return list
    end

    function Guild.UpdatePins()
        if not Guild.IsActive() then
            Guild.HidePins()

            return
        end

        local canvas = WorldMapFrame:GetCanvas()
        local mapID = WorldMapFrame:GetMapID()
        local guildShown = mapID ~= nil and Guild.IsShown() and not Guild.IsHiddenOn(mapID, "guild")
        local friends = mapID ~= nil and not Guild.IsHiddenOn(mapID, "friend") and Guild.GetFriends() or nil
        local communityAllowed = mapID ~= nil and not Guild.IsHiddenOn(mapID, "community")
        local communities = communityAllowed and Guild.GetCommunities() or nil
        local communityZones = communityAllowed and Guild.GetCommunityZones() or nil
        if canvas == nil or mapID == nil or (not guildShown and friends == nil and communities == nil and communityZones == nil) then
            Guild.HidePins()

            return
        end

        local scale = canvas:GetScale()
        local width, height = canvas:GetWidth(), canvas:GetHeight()
        if scale == nil or scale <= 0 or width <= 0 or height <= 0 then
            Guild.HidePins()

            return
        end

        local showLevel = Guild.GetConfig("GUILDMEMBERLEVEL", false)
        local showName = Guild.GetConfig("GUILDMEMBERNAME", false)
        local baseDot = showLevel and Guild.levelDotSize or Guild.dotSize
        local guildFactor = Guild.GetPinSizeFactor("guild")
        local friendFactor = Guild.GetPinSizeFactor("friend")
        local communityFactor = Guild.GetPinSizeFactor("community")
        local guildSize = (baseDot * guildFactor) / scale
        local communitySize = (baseDot * communityFactor) / scale
        local level = Guild.GetPinLevel(canvas)
        local low, high = Guild.GetClip(mapID)
        local count = 0
        local debugVisible = false
        local now = GetTime()
        for _, member in ipairs(Guild.CollectMembers(guildShown, friends, communities, now)) do
            local x, y = Guild.Project(member.mapID, mapID, member.x, member.y)
            if x ~= nil and x >= low and x <= high and y >= low and y <= high then
                count = count + 1
                local pin = Guild.pins[count]
                if pin == nil then
                    pin = Guild.CreatePin(canvas)
                    Guild.pins[count] = pin
                end

                local factor = member.friend and friendFactor or (member.community and not member.guild and communityFactor) or guildFactor
                local size = (baseDot * factor) / scale
                local inset = (Guild.border * factor) / scale
                local levelSize = (Guild.levelFontSize * factor) / scale
                local nameSize = (Guild.nameFontSize * factor) / scale
                local crownSize = (Guild.crownSize * factor) / scale
                local crownOverlap = (Guild.crownOverlap * factor) / scale
                local levelOffsetX = (Guild.levelOffsetX * factor) / scale
                local nameCrownOverlap = (Guild.nameCrownOverlap * factor) / scale
                pin.member, pin.zone, pin.zoneMembers, pin.pieDirty = member, nil, nil, nil
                if member.friend then
                    pin.border:SetVertexColor(Guild.friendColor.r, Guild.friendColor.g, Guild.friendColor.b, 1)
                elseif member.community and not member.guild then
                    pin.border:SetVertexColor(Guild.communityColor.r, Guild.communityColor.g, Guild.communityColor.b, 1)
                else
                    pin.border:SetVertexColor(0, 0, 0, 0.9)
                end
                pin.dot:Show()
                if pin.pie ~= nil then pin.pie:Hide() end
                if pin:GetFrameLevel() ~= level then pin:SetFrameLevel(level) end
                pin:SetSize(size, size)
                pin.dot:ClearAllPoints()
                pin.dot:SetPoint("TOPLEFT", inset, -inset)
                pin.dot:SetPoint("BOTTOMRIGHT", -inset, inset)
                local color = Guild.GetClassColor(member.class)
                local taxiIcon = member.taxi and (member.faction == "Horde" and 132268 or member.faction == "Alliance" and 132239)
                local icon = Guild.GetStatusIcon(member.name, member.status) or taxiIcon
                pin.dot:SetTexture(icon or Guild.mask)
                if icon then
                    pin.dot:SetVertexColor(1, 1, 1, 1)
                else
                    pin.dot:SetVertexColor(color.r, color.g, color.b, 1)
                end
                pin.level:ClearAllPoints()
                pin.level:SetPoint("CENTER", (member.level or 0) < 10 and levelOffsetX or 0, 0)
                Guild.SetLabel(pin.level, showLevel and not icon and member.level or nil, levelSize, Guild.textColor)
                Guild.SetLabel(pin.name, showName and member.name or nil, nameSize, color)
                pin.name:ClearAllPoints()
                if (member.debug and Guild.debug.crown) or (not member.debug and member.guild and Guild.IsLeader(member.name)) then
                    pin.crown:SetSize(crownSize, crownSize)
                    pin.crown:ClearAllPoints()
                    pin.crown:SetPoint("BOTTOM", pin, "TOP", 0, -crownOverlap)
                    pin.crown:Show()
                    pin.name:SetPoint("BOTTOM", pin.crown, "TOP", 0, -nameCrownOverlap)
                else
                    pin.crown:Hide()
                    pin.name:SetPoint("BOTTOM", pin, "TOP")
                end

                Guild.SetPinScale(pin, scale)
                pin:ClearAllPoints()
                pin:SetPoint("CENTER", canvas, "TOPLEFT", width * x, -height * y + (member.debug and Guild.debug.y / scale or 0))
                if member.debug then debugVisible = true end
                pin:Show()
            end
        end

        count = Guild.UpdateZonePins(canvas, mapID, count, scale, width, height, level, guildSize, communitySize, guildShown, friends, communities, communityZones)
        Guild.MergeOverlappingPins(canvas, count, guildSize, scale)
        for index = 1, count do
            local pin = Guild.pins[index]
            if pin.pieDirty and pin:IsShown() then
                pin.pieDirty = nil
                local pinSize = pin:GetWidth()
                if pinSize == nil or pinSize <= 0 then pinSize = guildSize end
                local pinFactor = baseDot > 0 and (pinSize * scale / baseDot) or guildFactor
                Guild.DrawZonePie(pin, pin.zoneMembers, pinSize, (Guild.border * pinFactor) / scale, (Guild.levelFontSize * pinFactor) / scale)
            end
        end
        Guild.SetDebugArrowHidden(debugVisible)
        for index = count + 1, #Guild.pins do
            Guild.pins[index].pieDirty = nil
            Guild.pins[index]:Hide()
        end
    end

    function Guild.OnUpdate(_, elapsed)
        if not Guild.IsActive() then return end
        Guild.elapsed = Guild.elapsed + elapsed
        if Guild.elapsed < Guild.checkInterval then return end
        Guild.sincePrune = Guild.sincePrune + Guild.elapsed
        Guild.elapsed = 0
        if Guild.sincePrune >= Guild.pruneInterval then
            Guild.sincePrune = 0
            Guild.Prune()
            if Guild.GetConfig("GUILDMEMBERZONES", true) and IsInGuild() then Guild.RequestRoster() end
        end

        local canvas = WorldMapFrame:GetCanvas()
        local mapID = WorldMapFrame:GetMapID()
        local scale = canvas and canvas:GetScale()
        local width = canvas and canvas:GetWidth()
        local zoneSpace = Guild.GetZoneSpace(mapID)
        Guild.UpdateDebugMember()
        local now = GetTime()
        local memberDue = Guild.memberDirty and (now - Guild.lastPinUpdate >= Guild.memberInterval)
        local onlyScale = not Guild.debug.enabled and not Guild.dirty and not memberDue and mapID == Guild.lastMapID and width == Guild.lastWidth and zoneSpace == Guild.lastZoneSpace
        if onlyScale and scale == Guild.lastScale then return end
        if onlyScale then
            if Guild.settleScale ~= scale then
                Guild.settleScale, Guild.settleAt = scale, now

                return
            end

            if now - Guild.settleAt < Guild.settleDelay then return end
        end
        Guild.dirty = false
        Guild.memberDirty = false
        Guild.lastPinUpdate = now
        Guild.lastMapID, Guild.lastScale, Guild.lastWidth, Guild.lastZoneSpace = mapID, scale, width, zoneSpace
        Guild.UpdatePins()
    end

    function Guild.Refresh()
        Guild.dirty = true
        Guild.RefreshTicker()
        if not Guild.IsActive() then Guild.HidePins() end
    end

    function Guild.OnEvent(_, event, ...)
        if not Guild.IsActive() then
            if event ~= "CHAT_MSG_ADDON" then Guild.RefreshTicker() end

            return
        end

        if event == "CHAT_MSG_ADDON" then
            local prefix, message, chatType, sender = ...
            if D4:AnySecret(prefix) then return end
            local parser = Guild.parsers[prefix]
            if parser == nil or D4:AnySecret(message, chatType, sender) or chatType ~= "GUILD" then return end
            if type(message) ~= "string" or type(sender) ~= "string" or message == "" or #message > 255 or Guild.IsSelfSender(sender) then return end
            pcall(parser, message, sender)

            return
        end

        if event == "ZONE_CHANGED_NEW_AREA" or event == "ZONE_CHANGED" or event == "UNIT_FACTION" then
            if event == "UNIT_FACTION" then
                local unit = ...
                if unit ~= nil and unit ~= "player" then return end
            end

            if Guild.ticker ~= nil then Guild.Broadcast() end

            return
        end

        if event == "GROUP_ROSTER_UPDATE" then
            Guild.dirty = true

            return
        end

        if event == "GUILD_ROSTER_UPDATE" then
            Guild.onlineCountTime = nil
            if WorldMapFrame:IsShown() then
                Guild.QueueRoster()
            else
                Guild.rosterDirty = true
            end

            return
        end

        if event == "PLAYER_LOGIN" then
            local inGuild = IsInGuild and IsInGuild() and true or false
            local guildName = inGuild and GetGuildInfo and GetGuildInfo("player") or nil
            if not D4:AnySecret(guildName) then
                if guildName == "" then guildName = nil end
                Guild.lastGuildKnown = true
                Guild.lastInGuild = inGuild
                Guild.lastGuildName = guildName
            end
        elseif event == "PLAYER_GUILD_UPDATE" then
            local unit = ...
            if unit ~= nil and unit ~= "player" then return end
            local inGuild = IsInGuild and IsInGuild() and true or false
            local guildName = inGuild and GetGuildInfo and GetGuildInfo("player") or nil
            if D4:AnySecret(guildName) then return end
            if guildName == "" then guildName = nil end
            if Guild.lastGuildKnown and Guild.lastInGuild == inGuild and guildName == Guild.lastGuildName then return end
            if Guild.lastGuildKnown and Guild.lastInGuild and inGuild and guildName == nil then return end
            if Guild.lastGuildKnown and Guild.lastInGuild and inGuild and Guild.lastGuildName == nil and guildName ~= nil then
                Guild.lastGuildName = guildName
                Guild.onlineCountTime = nil

                return
            end
            Guild.lastGuildKnown = true
            Guild.lastInGuild = inGuild
            Guild.lastGuildName = guildName
            Guild.onlineCount = nil
            Guild.onlineCountTime = nil
            Guild.lastSent.mapID = nil
            Guild.gmPasswordAnnounced = nil
            Guild.pendingPasswordMsg = nil
            wipe(Guild.selfNames)
            wipe(Guild.selfSenderCache)
            Guild.selfSenderCacheSize = 0
            Guild.selfSenderKey = nil
            Guild.selfSenderOwn = nil
            Guild.ownRosterName = nil
            Guild.leader = nil
            wipe(Guild.online)
            wipe(Guild.kinship)
            wipe(Guild.rosterZones)
            wipe(Guild.rosterLevels)
            wipe(Guild.statuses)
            wipe(Guild.ranks)
            wipe(Guild.members)
            Guild.lastRoster = nil
            Guild.rosterDirty = true
            Guild.rosterLoaded = nil
            Guild.dirty = true
            if inGuild and WorldMapFrame:IsShown() then Guild.RequestRoster() end
        end

        if Guild.IsActive() and not Guild.gmPasswordAnnounced and IsInGuild ~= nil and IsInGuild() then
            Guild.gmPasswordAnnounced = true
            C_Timer.After(4, Guild.AnnouncePasswordOnLogin)
        end
        Guild.RefreshTicker()
    end

    if C_ChatInfo ~= nil and C_ChatInfo.RegisterAddonMessagePrefix ~= nil then
        _G["D4GuildMapRegisteredPrefixes"] = _G["D4GuildMapRegisteredPrefixes"] or {}
        local regPrefixes = _G["D4GuildMapRegisteredPrefixes"]
        for prefix in pairs(Guild.parsers) do
            if not regPrefixes[prefix] then
                regPrefixes[prefix] = true
                C_ChatInfo.RegisterAddonMessagePrefix(prefix)
            end
        end
    end

    Guild.frame = CreateFrame("Frame")
    Guild.frame:RegisterEvent("PLAYER_LOGIN")
    Guild.addonRegistered = false
    Guild.rosterEventsRegistered = false
    Guild.zoneEventRegistered = false
    Guild.RefreshTicker()
    Guild.frame:SetScript("OnEvent", D4.ProfileEvent ~= nil and D4.ProfileEvent("guildmap OnEvent", Guild.OnEvent) or Guild.OnEvent)
    Guild.updater = CreateFrame("Frame", nil, WorldMapFrame)
    Guild.updater:SetScript("OnUpdate", D4.Profile ~= nil and D4.Profile("guildmap OnUpdate", Guild.OnUpdate) or Guild.OnUpdate)
    Guild.updater:SetShown(Guild.IsActive())
    WorldMapFrame:HookScript("OnShow", function()
        if not Guild.IsActive() then return end
        Guild.dirty = true
        Guild.elapsed = Guild.checkInterval
        Guild.sincePrune = Guild.pruneInterval
        if IsInGuild() then
            if Guild.rosterDirty or not Guild.rosterLoaded then Guild.UpdateRoster() end
            Guild.RequestRoster()
        end
    end)

    WorldMapFrame:HookScript("OnHide", Guild.HidePins)

    _G.D4GuildMapDebugOwners = _G.D4GuildMapDebugOwners or {}
    _G.D4GuildMapDebugOwners[owner] = Guild
    SLASH_D4GUILDMAP1 = "/d4guildmap"
    SlashCmdList.D4GUILDMAP = function(message)
        if strtrim(message):lower() ~= "debug" then return end
        local active = _G.D4GuildMapDebugOwners[D4:GetGuildMapOwner()]
        if active ~= nil then active.ToggleDebugMenu() end
    end

    _G[GUILDMAP_MAPS][owner] = Guild
    for _, other in pairs(_G[GUILDMAP_MAPS]) do
        if other ~= Guild then
            other.RefreshTicker()
            if not other.IsActive() then other.HidePins() end
        end
    end
    D4:AttachGuildMapHooks()

    return Guild
end
