local AddonName, D4 = ...
local hooksecurefunc = _G["hooksecurefunc"]
local GetBuildInfo = _G["GetBuildInfo"]
local CreateFrame = _G["CreateFrame"]
local InCombatLockdown = _G["InCombatLockdown"]
local GetTime = _G["GetTime"]
local tinsert = _G["tinsert"]
local tremove = _G["tremove"]
local CUSTOM_CLASS_COLORS = _G["CUSTOM_CLASS_COLORS"]
local RAID_CLASS_COLORS = _G["RAID_CLASS_COLORS"]
local GetAtlasInfo = _G["GetAtlasInfo"]
local buildNr = select(4, GetBuildInfo())
local buildName = "CLASSIC"
local isForever = buildNr >= 16000 and buildNr < 20000
local isTitanReforged = buildNr >= 38000 and buildNr < 40000
if buildNr >= 100000 or isForever then
    buildName = "RETAIL"
elseif buildNr >= 50000 then
    buildName = "MISTS"
elseif buildNr >= 40000 then
    buildName = "CATA"
elseif buildNr >= 30000 then
    buildName = "WRATH"
elseif buildNr >= 20000 then
    buildName = "TBC"
end

function D4:GetWoWBuildNr()
    return buildNr
end

function D4:GetWoWBuild()
    return buildName
end

function D4:IsForever()
    return isForever
end

function D4:IsGamepadUI()
    return InputUtil ~= nil and InputUtil.IsGamepadUIEnabled ~= nil and InputUtil.IsGamepadUIEnabled() == true
end

function D4:IsTitanReforged()
    return isTitanReforged
end

local secretApi = {
    isSecret = type(_G["issecretvalue"]) == "function" and _G["issecretvalue"] or nil,
    canAccess = type(_G["canaccessvalue"]) == "function" and _G["canaccessvalue"] or nil,
}

function D4:IsSecret(value)
    local isSecret = secretApi.isSecret
    if isSecret == nil or value == nil then return false end
    local ok, secret = pcall(isSecret, value)
    if not ok then return true end
    return secret == true
end

function D4:HasSecretApi()
    return secretApi.isSecret ~= nil
end

local function IsValueSecret(isSecret, value)
    if value == nil then return false end
    local ok, secret = pcall(isSecret, value)

    return not ok or secret == true
end

function D4:AnySecret(a, b, c, d, ...)
    local isSecret = secretApi.isSecret
    if isSecret == nil then return false end
    if IsValueSecret(isSecret, a) then return true end
    if IsValueSecret(isSecret, b) then return true end
    if IsValueSecret(isSecret, c) then return true end
    if IsValueSecret(isSecret, d) then return true end
    local extra = select("#", ...)
    for i = 1, extra do
        if IsValueSecret(isSecret, select(i, ...)) then return true end
    end

    return false
end

local function CanAccessOne(isSecret, canAccess, value)
    if value == nil then return true end
    local ok, secret = pcall(isSecret, value)
    if ok and secret ~= true then return true end
    if canAccess == nil then return false end
    local okAccess, accessible = pcall(canAccess, value)

    return okAccess and accessible == true
end

function D4:CanAccessValue(value)
    local isSecret = secretApi.isSecret
    if isSecret == nil or value == nil then return true end

    return CanAccessOne(isSecret, secretApi.canAccess, value)
end

function D4:CanAccessValues(a, b, c, d, ...)
    local isSecret = secretApi.isSecret
    if isSecret == nil then return true end
    local canAccess = secretApi.canAccess
    if not CanAccessOne(isSecret, canAccess, a) then return false end
    if not CanAccessOne(isSecret, canAccess, b) then return false end
    if not CanAccessOne(isSecret, canAccess, c) then return false end
    if not CanAccessOne(isSecret, canAccess, d) then return false end
    local extra = select("#", ...)
    for i = 1, extra do
        if not CanAccessOne(isSecret, canAccess, select(i, ...)) then return false end
    end

    return true
end

local sharedLibData = _G["D4LibSharedData"]
if type(sharedLibData) ~= "table" then
    local sharedUnits = {"player"}
    for i = 1, 4 do
        table.insert(sharedUnits, "party" .. i)
    end

    for i = 1, 40 do
        table.insert(sharedUnits, "raid" .. i)
    end

    local sharedSpecRoless = {
        ["DEATHKNIGHT"] = {
            [1] = "TANK",
            [2] = "DAMAGER",
            [3] = "DAMAGER",
        },
        ["DEMONHUNTER"] = {
            [1] = "DAMAGER",
            [2] = "TANK",
            [3] = "DAMAGER",
        },
        ["EVOKER"] = {
            [1] = "DAMAGER",
            [2] = "HEALER",
            [3] = "HEALER",
        },
        ["HUNTER"] = {
            [1] = "DAMAGER",
            [2] = "DAMAGER",
            [3] = "DAMAGER",
        },
        ["MAGE"] = {
            [1] = "DAMAGER",
            [2] = "DAMAGER",
            [3] = "DAMAGER",
        },
        ["MONK"] = {
            [1] = "TANK",
            [2] = "HEALER",
            [3] = "DAMAGER",
        },
        ["PALADIN"] = {
            [1] = "HEALER",
            [2] = "TANK",
            [3] = "DAMAGER",
        },
        ["PRIEST"] = {
            [1] = "HEALER",
            [2] = "HEALER",
            [3] = "DAMAGER",
        },
        ["ROGUE"] = {
            [1] = "DAMAGER",
            [2] = "DAMAGER",
            [3] = "DAMAGER",
        },
        ["SHAMAN"] = {
            [1] = "DAMAGER",
            [2] = "DAMAGER",
            [3] = "HEALER",
        },
        ["WARLOCK"] = {
            [1] = "DAMAGER",
            [2] = "DAMAGER",
            [3] = "DAMAGER",
        },
        ["WARRIOR"] = {
            [1] = "DAMAGER",
            [2] = "DAMAGER",
            [3] = "TANK",
        },
    }

    if buildName == "RETAIL" then
        sharedSpecRoless["DRUID"] = {
            [1] = "DAMAGER",
            [2] = "DAMAGER",
            [3] = "TANK",
            [4] = "HEALER",
        }
    else
        sharedSpecRoless["DRUID"] = {
            [1] = "DAMAGER",
            [2] = "TANK",
            [3] = "HEALER",
        }
    end

    sharedLibData = {
        playerCharKeyCache = {},
        genderNames = {"", "male", "female"},
        invalidAtlas = {},
        raceAtlasFix = {
            ["scourge"] = "undead",
            ["highmountaintauren"] = "highmountain",
            ["lightforgeddraenei"] = "lightforged",
            ["zandalaritroll"] = "zandalari",
            ["harronir"] = "haranir",
            ["earthendwarf"] = "earthen",
        },
        units = sharedUnits,
        specIcons = {
            ["DEATHKNIGHT"] = {
                [1] = 135770,
                [2] = 135773,
                [3] = 135775,
            },
            ["DEMONHUNTER"] = {
                [1] = 1247264,
                [2] = 1247265,
            },
            ["DRUID"] = {
                [1] = 136096,
                [2] = 132115,
                [3] = 132276,
                [4] = 136041,
            },
            ["EVOKER"] = {
                [1] = 4511811,
                [2] = 4511812,
                [3] = 5198700,
            },
            ["HUNTER"] = {
                [1] = 132164,
                [2] = 132222,
                [3] = 132215,
            },
            ["MAGE"] = {
                [1] = 135932,
                [2] = 135812,
                [3] = 135846,
            },
            ["MONK"] = {
                [1] = 608951,
                [2] = 608952,
                [3] = 608953,
            },
            ["PALADIN"] = {
                [1] = 135920,
                [2] = 135893,
                [3] = 135873,
            },
            ["PRIEST"] = {
                [1] = 135940,
                [2] = 135920,
                [3] = 136207,
            },
            ["ROGUE"] = {
                [1] = 136189,
                [2] = 132282,
                [3] = 132320,
            },
            ["SHAMAN"] = {
                [1] = 136048,
                [2] = 132314,
                [3] = 136043,
            },
            ["WARLOCK"] = {
                [1] = 136145,
                [2] = 136172,
                [3] = 136186,
            },
            ["WARRIOR"] = {
                [1] = 132292,
                [2] = 132347,
                [3] = 134952,
            },
        },
        classIds = {
            ["WARRIOR"] = 1,
            ["PALADIN"] = 2,
            ["HUNTER"] = 3,
            ["ROGUE"] = 4,
            ["PRIEST"] = 5,
            ["DEATHKNIGHT"] = 6,
            ["SHAMAN"] = 7,
            ["MAGE"] = 8,
            ["WARLOCK"] = 9,
            ["MONK"] = 10,
            ["DRUID"] = 11,
            ["DEMONHUNTER"] = 12,
            ["EVOKER"] = 13,
        },
        specRoless = sharedSpecRoless,
        frameNameParts = {},
        inspectSlots = {1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18},
        mbtns = nil,
    }

    _G["D4LibSharedData"] = sharedLibData
end

local function GetPlayerRealmName()
    local realm = GetNormalizedRealmName and GetNormalizedRealmName()
    if D4:CanAccessValue(realm) and realm and realm ~= "" then return realm end
    realm = GetRealmName and GetRealmName()
    if D4:CanAccessValue(realm) and realm and realm ~= "" then return realm end
    if not UnitFullName then return nil end
    local _, fullRealm = UnitFullName("player")
    if D4:CanAccessValue(fullRealm) and fullRealm and fullRealm ~= "" then return fullRealm end

    return nil
end

D4.playerCharKeyCache = sharedLibData.playerCharKeyCache
function D4:GetPlayerCharacterKey()
    local cache = self.playerCharKeyCache
    if cache.key and not cache.realmless then return cache.key, cache.name, cache.realm end
    local now = GetTime()
    if cache.key then
        if now - cache.checkedAt < 5 then return cache.key, cache.name, cache.realm end
        cache.checkedAt = now
        local realm = GetPlayerRealmName()
        if realm then
            cache.key = cache.name .. "-" .. realm
            cache.realm = realm
            cache.realmless = nil
        end

        return cache.key, cache.name, cache.realm
    end

    if cache.failedAt and now - cache.failedAt < (isForever and 5 or 0.5) then return end

    local getName = UnitNameUnmodified or UnitName
    local name, surname = getName("player")
    if not self:CanAccessValues(name, surname) or not name or name == "" or name == UNKNOWNOBJECT then
        cache.failedAt = now
        return
    end
    if self:IsForever() and not name:find(" ", 1, true) then
        if not surname or surname == "" then
            cache.failedAt = now
            return
        end
        name = name .. " " .. surname
    end

    local realm = GetPlayerRealmName()
    if not realm then
        if not isForever then
            cache.failedAt = now
            return
        end

        cache.key = name
        cache.name = name
        cache.realm = nil
        cache.realmless = true
        cache.checkedAt = now
        cache.failedAt = nil

        return name, name, nil
    end

    local key = name .. "-" .. realm
    cache.key = key
    cache.name = name
    cache.realm = realm
    cache.realmless = nil
    cache.failedAt = nil

    return key, name, realm
end

D4.oldWow = D4.oldWow or false
if _G["C_Timer"] == nil then
    D4:MSG("[D4] ADD MISSING: C_Timer")
    _G["C_Timer"] = {}
    local f = CreateFrame("Frame")
    f.tab = {}
    f:HookScript("OnUpdate", function()
        for i, v in pairs(f.tab) do
            if v[1] < GetTime() then
                local func = v[2]
                func()
                tremove(f.tab, i)
            end
        end
    end)

    C_Timer.After = function(duration, callback) tinsert(f.tab, {GetTime() + duration, callback}) end
    D4.oldWow = true
end

local afterState = _G["D4AfterState"]
if type(afterState) ~= "table" then
    local eaf = CreateFrame("Frame")
    eaf.tab = {}
    eaf:Hide()
    eaf:SetScript("OnUpdate", function(self)
        local currentTime = GetTime()
        for i = #self.tab, 1, -1 do
            local data = self.tab[i]
            if data[1] <= currentTime then
                local func = data[2]
                table.remove(self.tab, i)
                func()
            end
        end

        if #self.tab == 0 then self:Hide() end
    end)

    local test = CreateFrame("frame")
    afterState = {
        ready = false,
        eaf = eaf,
        test = test,
    }

    test:RegisterEvent("PLAYER_ENTERING_WORLD")
    test:SetScript("OnEvent", function()
        afterState.ready = true
        test:UnregisterEvent("PLAYER_ENTERING_WORLD")
    end)

    _G["D4AfterState"] = afterState
end

function D4:ExtraAfter(duration, callback, from)
    table.insert(afterState.eaf.tab, {GetTime() + duration, callback, from})
    afterState.eaf:Show()
end

if _G["C_Widget"] == nil then
    _G["C_Widget"] = {}
    function C_Widget.IsWidget(frame)
        if frame and frame.GetName then return true end
        return false
    end
end

local countAfter = {}
local countAfterEvents = {}
local debug = false
function D4:SetDebug(bo)
    debug = bo
end

function D4:After(time, callback, from)
    if from == nil then
        D4:INFO("[AFTER] MISSING FROM", time)
        return
    end

    if callback == nil then
        D4:INFO("[AFTER] CALLBACK IS NIL", time, from)
        return
    end

    if debug then
        countAfter[from] = countAfter[from] or 0
        countAfter[from] = countAfter[from] + 1
    end

    if not afterState.ready then
        D4:ExtraAfter(time, callback, from)
        return
    end

    C_Timer.After(time, callback)
end

function D4:GetCountAfter()
    return countAfter
end

function D4:GetCountAfterEvents()
    return countAfterEvents
end

function D4:GetClassColor(class)
    local colorTab = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
    if CUSTOM_CLASS_COLORS == nil and D4:GetWoWBuild() == "CLASSIC" and class == "SHAMAN" then return 0, 0.44, 0.87, "FF0070DE" end
    if colorTab[class] then return colorTab[class].r, colorTab[class].g, colorTab[class].b, colorTab[class].colorStr end
    return 1, 1, 1, "ffffffff"
end

if _G["GetClassColor"] == nil then
    D4.oldWow = true
end

function D4:IsOldWow()
    return D4.oldWow
end

function D4:RegisterEvent(frame, event, unit)
    if C_EventUtils == nil then
        frame:RegisterEvent(event)
        D4:MSG("[D4] MISSING C_EventUtils")
        return
    end

    if C_EventUtils.IsEventValid(event) then
        if unit then
            frame:RegisterUnitEvent(event, unit)
        else
            frame:RegisterEvent(event)
        end
    end
end

function D4:UnregisterEvent(frame, event)
    if C_EventUtils == nil then
        frame:UnregisterEvent(event)
        return
    end

    if C_EventUtils.IsEventValid(event) then frame:UnregisterEvent(event) end
end

function D4:OnEvent(frame, callback, from)
    if from == nil then
        D4:INFO("[D4][OnEvent] Missing from")
        return
    end

    frame:HookScript("OnEvent", function(sel, event, ...)
        if debug then
            countAfterEvents[from] = countAfterEvents[from] or 0
            countAfterEvents[from] = countAfterEvents[from] + 1
        end

        callback(sel, event, ...)
    end)
end

local function CollectFrameValues(getter, frame)
    return {getter(frame)}
end

local function ForeachFrameValues(frame, countGetter, valueGetter, callback)
    local okNum, num = pcall(countGetter, frame)
    if not okNum or not D4:CanAccessValue(num) or type(num) ~= "number" or num <= 0 then return end
    local okList, list = pcall(CollectFrameValues, valueGetter, frame)
    if not okList or type(list) ~= "table" then return end
    for x = 1, #list do
        local ele = list[x]
        if ele == nil then return end
        if ele.IsForbidden == nil or not ele:IsForbidden() then
            local ret = callback(ele, x)
            if ret then return ret end
        end
    end
end

function D4:ForeachChildren(frame, callback, from)
    if frame == nil then
        D4:MSG("[ForeachChildren] frame == nil", from)
        return
    end

    if frame.IsForbidden ~= nil and frame:IsForbidden() then return end

    if frame.GetNumChildren == nil or frame.GetChildren == nil then
        D4:MSG("[ForeachChildren] frame.GetNumChildren == nil or  frame.GetChildren == nil", from)
        return
    end

    if callback == nil then
        D4:MSG("[ForeachChildren] Missing Callback", from)
        return
    end
    return ForeachFrameValues(frame, frame.GetNumChildren, frame.GetChildren, callback)
end

function D4:ForeachRegions(frame, callback, from)
    if frame == nil then
        D4:MSG("[ForeachRegions] frame == nil", from)
        return
    end

    if frame.IsForbidden ~= nil and frame:IsForbidden() then return end

    if frame.GetNumRegions == nil or frame.GetRegions == nil then
        D4:MSG("[ForeachRegions] frame.GetNumRegions == nil or  frame.GetRegions == nil", from)
        return
    end

    if callback == nil then
        D4:MSG("[ForeachRegions] Missing Callback", from)
        return
    end
    return ForeachFrameValues(frame, frame.GetNumRegions, frame.GetRegions, callback)
end

local safeExecState = _G["D4SafeExecState"]
if type(safeExecState) ~= "table" then
    local fSecure = CreateFrame("Frame")
    safeExecState = {
        callbacks = {},
        frame = fSecure,
        registered = false,
    }

    D4:OnEvent(fSecure, function()
        safeExecState.registered = false
        D4:UnregisterEvent(fSecure, "PLAYER_REGEN_ENABLED")
        local pending = safeExecState.callbacks
        safeExecState.callbacks = {}
        for _, func in pairs(pending) do
            pcall(func)
        end
    end, "fSecure")

    _G["D4SafeExecState"] = safeExecState
end

local function QueueSafeExec(from, func)
    local key = tostring(AddonName or "D4") .. ":" .. tostring(from)
    safeExecState.callbacks[key] = func
    if not safeExecState.registered then
        safeExecState.registered = true
        D4:RegisterEvent(safeExecState.frame, "PLAYER_REGEN_ENABLED")
    end
end

function D4:SafeExec(sel, func, from)
    if sel == nil then
        D4:MSG("[D4][SafeExec] MISSING FRAME", from)
        return
    end

    if from == nil then
        D4:MSG("[D4][SafeExec] MISSING FROM", D4:GetName(sel))
        return
    end

    if InCombatLockdown() and sel:IsProtected() then
        QueueSafeExec(from, func)
        return
    end

    local ok = pcall(func)
    if not ok then QueueSafeExec(from, func) end
end

function D4:GetCVar(name)
    if C_CVar and C_CVar.GetCVar then return C_CVar.GetCVar(name) end
    if GetCVar then return GetCVar(name) end
    D4:MSG("[D4][GetCVar] FAILED")
    return nil
end

function D4:GetItemInfo(itemID)
    if itemID == nil then return nil end
    if C_Item and C_Item.GetItemInfo then return C_Item.GetItemInfo(itemID) end
    if GetItemInfo then return GetItemInfo(itemID) end
    D4:MSG("[D4][GetItemInfo] FAILED")
    return nil
end

function D4:GetItemInfoInstant(itemID)
    if itemID == nil then return nil end
    if C_Item and C_Item.GetItemInfoInstant then return C_Item.GetItemInfoInstant(itemID) end
    if GetItemInfoInstant then return GetItemInfoInstant(itemID) end
    D4:MSG("[D4][GetItemInfoInstant] FAILED")
    return nil
end

function D4:GetItemCount(itemID)
    if itemID == nil then return nil end
    if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(itemID) end
    if GetItemCount then return GetItemCount(itemID) end
    D4:MSG("[D4][GetItemCount] FAILED")
    return nil
end

function D4:GetSpellPowerCost(spellId)
    if spellId == nil then return nil end
    if C_Spell and C_Spell.GetSpellPowerCost then return C_Spell.GetSpellPowerCost(spellId) end
    if GetSpellPowerCost then return GetSpellPowerCost(spellId) end
    D4:MSG("[D4][GetSpellPowerCost] FAILED")
    return nil
end

function D4:GetSpellInfo(spellID)
    if spellID == nil then return nil end
    if C_Spell and C_Spell.GetSpellInfo then
        local tab = C_Spell.GetSpellInfo(spellID)
        if tab then return tab.name, nil, tab.iconID, tab.castTime, tab.minRange, tab.maxRange, tab.spellID end
        return tab
    end

    if GetSpellInfo then return GetSpellInfo(spellID) end
    D4:MSG("[D4][GetSpellInfo] FAILED")
    return nil
end

function D4:IsSpellInRange(spellID, spellType, unit)
    if spellID == nil then return nil end
    if C_Spell and C_Spell.IsSpellInRange then return C_Spell.IsSpellInRange(spellID, unit) end
    if IsSpellInRange then return IsSpellInRange(spellID, spellType, unit) end
    D4:MSG("[D4][IsSpellInRange] FAILED")
    return nil
end

function D4:GetSpellCharges(spellID)
    if spellID == nil then return nil end
    if C_Spell and C_Spell.GetSpellCharges then return C_Spell.GetSpellCharges(spellID) end
    if GetSpellCharges then return GetSpellCharges(spellID) end
    D4:MSG("[D4][GetSpellCharges] FAILED")
    return nil
end

function D4:GetSpellCastCount(...)
    if C_Spell and C_Spell.GetSpellCastCount then return C_Spell.GetSpellCastCount(...) end
    if GetSpellCastCount then return GetSpellCastCount(...) end
    D4:MSG("[D4][GetSpellCastCount] FAILED")
    return nil
end

function D4:GetMouseFocus()
    if GetMouseOverWidget then return GetMouseOverWidget() end
    if GetMouseFoci then return GetMouseFoci()[1] end
    if GetMouseFocus then return GetMouseFocus() end
    D4:MSG("[D4][GetMouseFocus] FAILED")
    return nil
end

function D4:GetItemGem(hyperLink, index)
    if C_Item and C_Item.GetItemGem then return C_Item.GetItemGem(hyperLink, index) end
    if GetItemGem then return GetItemGem(hyperLink, index) end
    return nil, nil
end

function D4:GetDetailedItemLevelInfo(itemInfo)
    if C_Item and C_Item.GetDetailedItemLevelInfo then return C_Item.GetDetailedItemLevelInfo(itemInfo) end
    if GetDetailedItemLevelInfo then return GetDetailedItemLevelInfo(itemInfo) end
    return nil, nil, nil
end

function D4:GetContainerItemInfo(bagID, slotID)
    if slotID < 0 then return nil end
    if C_Container and C_Container.GetContainerItemInfo then return C_Container.GetContainerItemInfo(bagID, slotID) end
    if GetContainerItemInfo then return GetContainerItemInfo(bagID, slotID) end
    return nil
end

function D4:GetContainerItemLink(bagID, slotID)
    if slotID < 0 then return nil end
    if C_Container and C_Container.GetContainerItemLink then return C_Container.GetContainerItemLink(bagID, slotID) end
    if GetContainerItemLink then return GetContainerItemLink(bagID, slotID) end
    return nil
end

local function D4GetContainerNumSlots(bagID)
    if C_Container and C_Container.GetContainerNumSlots then return C_Container.GetContainerNumSlots(bagID) end
    if GetContainerNumSlots then return GetContainerNumSlots(bagID) end
    return nil
end

function D4:GetContainerNumSlots(bagID)
    local cur = D4GetContainerNumSlots(bagID)
    if cur == nil then return nil, nil end
    local max = cur
    if bagID == 0 and IsAccountSecured and not IsAccountSecured() then max = cur + 4 end
    return max, cur
end

function D4:UnitAura(...)
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        local data = C_UnitAuras.GetAuraDataByIndex(...)
        if data == nil then return nil end
        if AuraUtil and AuraUtil.UnpackAuraData then return AuraUtil.UnpackAuraData(data) end

        return data.name, data.icon, data.applications, data.dispelName, data.duration, data.expirationTime, data.sourceUnit, data.isStealable, data.nameplateShowPersonal, data.spellId, data.canApplyAura, data.isBossAura, data.isFromPlayerOrPlayerPet, data.nameplateShowAll, data.timeMod, unpack(data.points or {})
    end

    if UnitAura then return UnitAura(...) end
    D4:MSG("[D4][UnitAura] FAILED")
    return nil
end

function D4:LoadAddOn(name)
    if C_AddOns and C_AddOns.LoadAddOn then return C_AddOns.LoadAddOn(name) end
    if LoadAddOn then return LoadAddOn(name) end
    D4:MSG("[D4][LoadAddOn] FAILED")
    return nil
end

function D4:IsAddOnLoaded(name, from)
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        local loaded, _ = C_AddOns.IsAddOnLoaded(name)
        return loaded
    end

    if IsAddOnLoaded then return IsAddOnLoaded(name) end
    D4:MSG("[D4][IsAddOnLoaded] FAILED")
    return nil
end

function D4:IsAddonLoaded(name, from)
    return D4:IsAddOnLoaded(name, from)
end

local atlasExistsCache = {}
function D4:AtlasExists(atlas)
    if type(atlas) ~= "string" or atlas == "" then return false end
    local cached = atlasExistsCache[atlas]
    if cached ~= nil then return cached end
    local exists = false
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
        exists = true
    elseif GetAtlasInfo and GetAtlasInfo(atlas) then
        exists = true
    end
    atlasExistsCache[atlas] = exists
    return exists
end

local function InstallFixIconChat()
    if _G["D4FixIconChatInstalled"] then return end
    _G["D4FixIconChatInstalled"] = true
    local ICON_TAG_LIST_EN = {
        ["star"] = 1,
        ["yellow"] = 1,
        ["cirlce"] = 2,
        ["orange"] = 2,
        ["diamond"] = 3,
        ["triangle"] = 4,
        ["moon"] = 5,
        ["square"] = 6,
        ["blue"] = 6,
        ["cross"] = 7,
        ["red"] = 7,
        ["skull"] = 8,
    }

    local function FixIconChat(sel, event, message, author, ...)
        if ICON_LIST and type(message) == "string" and D4:CanAccessValue(message) and string.find(message, "{", 1, true) then
            for tag in string.gmatch(message, "%b{}") do
                local term = strlower(string.gsub(tag, "[{}]", ""))
                if ICON_TAG_LIST_EN[term] and ICON_LIST[ICON_TAG_LIST_EN[term]] then message = string.gsub(message, tag, ICON_LIST[ICON_TAG_LIST_EN[term]] .. "0|t") end
            end
        end
        return false, message, author, ...
    end

    local ICON_CHAT_EVENTS = {
        "CHAT_MSG_SAY",
        "CHAT_MSG_YELL",
        "CHAT_MSG_GUILD",
        "CHAT_MSG_OFFICER",
        "CHAT_MSG_PARTY",
        "CHAT_MSG_PARTY_LEADER",
        "CHAT_MSG_RAID",
        "CHAT_MSG_RAID_LEADER",
        "CHAT_MSG_RAID_WARNING",
        "CHAT_MSG_INSTANCE_CHAT",
        "CHAT_MSG_INSTANCE_CHAT_LEADER",
        "CHAT_MSG_WHISPER",
        "CHAT_MSG_WHISPER_INFORM",
        "CHAT_MSG_BN_WHISPER",
        "CHAT_MSG_BN_WHISPER_INFORM",
        "CHAT_MSG_CHANNEL",
        "CHAT_MSG_COMMUNITIES_CHANNEL",
        "CHAT_MSG_EMOTE",
        "CHAT_MSG_TEXT_EMOTE",
    }

    D4:After(2, function()
        for i = 1, #ICON_CHAT_EVENTS do
            ChatFrame_AddMessageEventFilter(ICON_CHAT_EVENTS[i], FixIconChat)
        end
    end, "D4 1")
end

InstallFixIconChat()

if D4:GetWoWBuild() == "CLASSIC" and not _G["D4ClassicHealthFixScheduled"] then
    _G["D4ClassicHealthFixScheduled"] = true
    D4:After(2, function()
        TargetFrameTextureFrame.fixedHealth = TargetFrameTextureFrame.fixedHealth or false
        if TargetFrameTextureFrame.fixedHealth == false then
            TargetFrameTextureFrame.fixedHealth = true
            if TargetFrameTextureFrame and TargetFrameTextureFrame.HealthBarText then
                local function TextStatusBar_UpdateTextStringWithValues(statusFrame, textString, value, valueMin, valueMax)
                    if statusFrame.LeftText and statusFrame.RightText then
                        statusFrame.LeftText:SetText("")
                        statusFrame.RightText:SetText("")
                        statusFrame.LeftText:Hide()
                        statusFrame.RightText:Hide()
                    end

                    if (tonumber(valueMax) ~= valueMax or valueMax > 0) and not statusFrame.pauseUpdates then
                        statusFrame:Show()
                        if (statusFrame.cvar and GetCVar(statusFrame.cvar) == "1" and statusFrame.textLockable) or statusFrame.forceShow then
                            textString:Show()
                        elseif statusFrame.lockShow > 0 and (not statusFrame.forceHideText) then
                            textString:Show()
                        else
                            textString:SetText("")
                            textString:Hide()
                            return
                        end

                        if value == 0 and statusFrame.zeroText then
                            textString:SetText(statusFrame.zeroText)
                            statusFrame.isZero = 1
                            textString:Show()
                            return
                        end

                        statusFrame.isZero = nil
                        local valueDisplay = value
                        local valueMaxDisplay = valueMax
                        if statusFrame.numericDisplayTransformFunc then
                            valueDisplay, valueMaxDisplay = statusFrame.numericDisplayTransformFunc(value, valueMax)
                        else
                            valueDisplay = AbbreviateLargeNumbers(value)
                            valueMaxDisplay = AbbreviateLargeNumbers(valueMax)
                        end

                        local shouldUsePrefix = statusFrame.prefix and (statusFrame.alwaysPrefix or not (statusFrame.cvar and GetCVar(statusFrame.cvar) == "1" and statusFrame.textLockable))
                        local displayMode = GetCVar("statusTextDisplay")
                        if statusFrame.showNumeric then displayMode = "NUMERIC" end
                        if statusFrame.disablePercentages and displayMode == "PERCENT" then displayMode = "NUMERIC" end
                        if valueMax <= 0 or displayMode == "NUMERIC" or displayMode == "NONE" then
                            if shouldUsePrefix then
                                textString:SetText(statusFrame.prefix .. " " .. valueDisplay .. " / " .. valueMaxDisplay)
                            else
                                textString:SetText(valueDisplay .. " / " .. valueMaxDisplay)
                            end
                        elseif displayMode == "BOTH" then
                            if statusFrame.LeftText and statusFrame.RightText then
                                if not statusFrame.disablePercentages and (not statusFrame.powerToken or statusFrame.powerToken == "MANA") then
                                    statusFrame.LeftText:SetText(math.ceil((value / valueMax) * 100) .. "%")
                                    statusFrame.LeftText:Show()
                                end

                                statusFrame.RightText:SetText(valueDisplay)
                                statusFrame.RightText:Show()
                                textString:Hide()
                            else
                                valueDisplay = valueDisplay .. " / " .. valueMaxDisplay
                                if not statusFrame.disablePercentages then valueDisplay = "(" .. math.ceil((value / valueMax) * 100) .. "%) " .. valueDisplay end
                            end

                            textString:SetText(valueDisplay)
                        elseif displayMode == "PERCENT" then
                            valueDisplay = math.ceil((value / valueMax) * 100) .. "%"
                            if shouldUsePrefix then
                                textString:SetText(statusFrame.prefix .. " " .. valueDisplay)
                            else
                                textString:SetText(valueDisplay)
                            end
                        end
                    else
                        textString:Hide()
                        textString:SetText("")
                        if not statusFrame.alwaysShow then
                            statusFrame:Hide()
                        else
                            statusFrame:SetValue(0)
                        end
                    end
                end

                if TargetFrameHealthBar and TargetFrameTextureFrame.HealthBarText then hooksecurefunc(TargetFrameHealthBar, "UpdateTextStringWithValues", TextStatusBar_UpdateTextStringWithValues) end
                if TargetFrameManaBar and TargetFrameTextureFrame.ManaBarText then hooksecurefunc(TargetFrameManaBar, "UpdateTextStringWithValues", TextStatusBar_UpdateTextStringWithValues) end
                if FocusFrameHealthBar and FocusFrameTextureFrame.HealthBarText then hooksecurefunc(FocusFrameHealthBar, "UpdateTextStringWithValues", TextStatusBar_UpdateTextStringWithValues) end
                if FocusFrameManaBar and FocusFrameTextureFrame.ManaBarText then hooksecurefunc(FocusFrameManaBar, "UpdateTextStringWithValues", TextStatusBar_UpdateTextStringWithValues) end
            else
                local foundText = false
                local HealthBarTexts = {_G["FocusFrameHealthBar"].RightText, _G["TargetFrameHealthBar"].LeftText, _G["TargetFrameHealthBar"].TextString, _G["TargetFrameTextureFrameDeadText"]}
                for _, healthBar in pairs(HealthBarTexts) do
                    if _G["TargetFrameHealthBar"].TextString ~= nil then foundText = true end
                end

                if foundText == false then
                    _G["TargetFrameTextureFrame"]:CreateFontString("TargetFrameHealthBarText", "BORDER", "TextStatusBarText")
                    _G["TargetFrameTextureFrame"]:CreateFontString("TargetFrameHealthBarTextLeft", "BORDER", "TextStatusBarText")
                    _G["TargetFrameTextureFrame"]:CreateFontString("TargetFrameHealthBarTextRight", "BORDER", "TextStatusBarText")
                    _G["TargetFrameTextureFrame"]:CreateFontString("TargetFrameManaBarText", "BORDER", "TextStatusBarText")
                    _G["TargetFrameTextureFrame"]:CreateFontString("TargetFrameManaBarTextLeft", "BORDER", "TextStatusBarText")
                    _G["TargetFrameTextureFrame"]:CreateFontString("TargetFrameManaBarTextRight", "BORDER", "TextStatusBarText")
                    _G["TargetFrameHealthBarText"]:ClearAllPoints()
                    _G["TargetFrameHealthBarTextLeft"]:ClearAllPoints()
                    _G["TargetFrameHealthBarTextRight"]:ClearAllPoints()
                    _G["TargetFrameManaBarText"]:ClearAllPoints()
                    _G["TargetFrameManaBarTextLeft"]:ClearAllPoints()
                    _G["TargetFrameManaBarTextRight"]:ClearAllPoints()
                    _G["TargetFrameHealthBarText"]:SetPoint("CENTER", _G["TargetFrameHealthBar"], "CENTER", 0, 0)
                    _G["TargetFrameHealthBarTextLeft"]:SetPoint("LEFT", _G["TargetFrameHealthBar"], "LEFT", 0, 0)
                    _G["TargetFrameHealthBarTextRight"]:SetPoint("RIGHT", _G["TargetFrameHealthBar"], "RIGHT", 0, 0)
                    _G["TargetFrameManaBarText"]:SetPoint("CENTER", _G["TargetFrameManaBar"], "CENTER", 0, 0)
                    _G["TargetFrameManaBarTextLeft"]:SetPoint("LEFT", _G["TargetFrameManaBar"], "LEFT", 2, 0)
                    _G["TargetFrameManaBarTextRight"]:SetPoint("RIGHT", _G["TargetFrameManaBar"], "RIGHT", -2, 0)
                    _G["TargetFrameHealthBar"].LeftText = _G["TargetFrameHealthBarTextLeft"]
                    _G["TargetFrameHealthBar"].RightText = _G["TargetFrameHealthBarTextRight"]
                    _G["TargetFrameManaBar"].LeftText = _G["TargetFrameManaBarTextLeft"]
                    _G["TargetFrameManaBar"].RightText = _G["TargetFrameManaBarTextRight"]
                    UnitFrameHealthBar_Initialize("target", _G["TargetFrameHealthBar"], _G["TargetFrameHealthBarText"], true)
                    UnitFrameManaBar_Initialize("target", _G["TargetFrameManaBar"], _G["TargetFrameManaBarText"], true)
                    if FocusFrame then
                        UnitFrameHealthBar_Initialize("focus", _G["FocusFrameHealthBar"], _G["FocusFrameHealthBarText"], true)
                        UnitFrameManaBar_Initialize("focus", _G["FocusFrameManaBar"], _G["FocusFrameManaBarText"], true)
                    end

                    if TextStatusBar_UpdateTextStringWithValues then
                        local function UpdateTextStringWithValues(statusFrame, textString, value, valueMin, valueMax)
                            if statusFrame.LeftText and statusFrame.RightText then
                                statusFrame.LeftText:SetText("")
                                statusFrame.RightText:SetText("")
                                statusFrame.LeftText:Hide()
                                statusFrame.RightText:Hide()
                            end

                            if (tonumber(valueMax) ~= valueMax or valueMax > 0) and not statusFrame.pauseUpdates then
                                statusFrame:Show()
                                if (statusFrame.cvar and GetCVar(statusFrame.cvar) == "1" and statusFrame.textLockable) or statusFrame.forceShow then
                                    textString:Show()
                                elseif statusFrame.lockShow > 0 and (not statusFrame.forceHideText) then
                                    textString:Show()
                                else
                                    textString:SetText("")
                                    textString:Hide()
                                    return
                                end

                                if value == 0 and statusFrame.zeroText then
                                    textString:SetText(statusFrame.zeroText)
                                    statusFrame.isZero = 1
                                    textString:Show()
                                    return
                                end

                                statusFrame.isZero = nil
                                local valueDisplay = value
                                local valueMaxDisplay = valueMax
                                if statusFrame.numericDisplayTransformFunc then
                                    valueDisplay, valueMaxDisplay = statusFrame.numericDisplayTransformFunc(value, valueMax)
                                else
                                    valueDisplay = AbbreviateLargeNumbers(value)
                                    valueMaxDisplay = AbbreviateLargeNumbers(valueMax)
                                end

                                local shouldUsePrefix = statusFrame.prefix and (statusFrame.alwaysPrefix or not (statusFrame.cvar and GetCVar(statusFrame.cvar) == "1" and statusFrame.textLockable))
                                local displayMode = GetCVar("statusTextDisplay")
                                if statusFrame.showNumeric then displayMode = "NUMERIC" end
                                if statusFrame.disablePercentages and displayMode == "PERCENT" then displayMode = "NUMERIC" end
                                if valueMax <= 0 or displayMode == "NUMERIC" or displayMode == "NONE" then
                                    if shouldUsePrefix then
                                        textString:SetText(statusFrame.prefix .. " " .. valueDisplay .. " / " .. valueMaxDisplay)
                                    else
                                        textString:SetText(valueDisplay .. " / " .. valueMaxDisplay)
                                    end
                                elseif displayMode == "BOTH" then
                                    if statusFrame.LeftText and statusFrame.RightText then
                                        if not statusFrame.disablePercentages and (not statusFrame.powerToken or statusFrame.powerToken == "MANA") then
                                            statusFrame.LeftText:SetText(math.ceil((value / valueMax) * 100) .. "%")
                                            statusFrame.LeftText:Show()
                                        end

                                        statusFrame.RightText:SetText(valueDisplay)
                                        statusFrame.RightText:Show()
                                        textString:Hide()
                                    else
                                        valueDisplay = valueDisplay .. " / " .. valueMaxDisplay
                                        if not statusFrame.disablePercentages then valueDisplay = "(" .. math.ceil((value / valueMax) * 100) .. "%) " .. valueDisplay end
                                    end

                                    textString:SetText(valueDisplay)
                                elseif displayMode == "PERCENT" then
                                    valueDisplay = math.ceil((value / valueMax) * 100) .. "%"
                                    if shouldUsePrefix then
                                        textString:SetText(statusFrame.prefix .. " " .. valueDisplay)
                                    else
                                        textString:SetText(valueDisplay)
                                    end
                                end
                            else
                                textString:Hide()
                                textString:SetText("")
                                if not statusFrame.alwaysShow then
                                    statusFrame:Hide()
                                else
                                    statusFrame:SetValue(0)
                                end
                            end
                        end

                        hooksecurefunc("TextStatusBar_UpdateTextStringWithValues", UpdateTextStringWithValues)
                    end
                end
            end
        end
    end, "FixHealth")
end

function D4:ReplaceStr(text, old, new)
    text = tostring(text or "")
    old = tostring(old or "")
    if old == "" then return text end
    new = tostring(new or "")
    local parts = {}
    local startPos = 1
    while true do
        local b, e = text:find(old, startPos, true)
        if not b then
            table.insert(parts, text:sub(startPos))
            break
        end

        table.insert(parts, text:sub(startPos, b - 1))
        table.insert(parts, new)
        startPos = e + 1
    end
    return table.concat(parts)
end

local genderNames = sharedLibData.genderNames
function D4:GetClassAtlas(class)
    return ("classicon-%s"):format(class)
end

function D4:GetClassIcon(class, size)
    size = tonumber(size) or 16
    if size < 0 then size = 0 end
    return "|A:" .. D4:GetClassAtlas(class) .. ":" .. size .. ":" .. size .. ":0:0|a"
end

function D4:GetRaceAtlas(race, gender)
    local raceIcon = ("raceicon-%s-%s"):format(race:lower(), gender:lower())
    if C_Texture.GetAtlasInfo(raceIcon) then return raceIcon end
    return ("raceicon128-%s-%s"):format(race:lower(), gender:lower())
end

local invalidAtlas = sharedLibData.invalidAtlas
local raceAtlasFix = sharedLibData.raceAtlasFix

function D4:GetRaceIcon(race, gender)
    if race == nil then return end
    if gender == nil then return end
    race = race:lower()
    if raceAtlasFix[race] ~= nil and C_Texture.GetAtlasInfo(D4:GetRaceAtlas(race, genderNames[gender])) == nil then race = raceAtlasFix[race] end
    local raceAtlas = D4:GetRaceAtlas(race, genderNames[gender])
    local info = C_Texture.GetAtlasInfo(raceAtlas)
    local atlas = "|A:" .. raceAtlas .. ":16:16:0:0|a"
    if info then
        local zoom = 1 / 0.82
        local atlasPixelW = info.width / (info.rightTexCoord - info.leftTexCoord)
        local atlasPixelH = info.height / (info.bottomTexCoord - info.topTexCoord)
        local uW = info.rightTexCoord - info.leftTexCoord
        local vH = info.bottomTexCoord - info.topTexCoord
        local uCenter = (info.leftTexCoord + info.rightTexCoord) / 2
        local vCenter = (info.topTexCoord + info.bottomTexCoord) / 2
        local cropLeft = (uCenter - uW / zoom / 2) * atlasPixelW
        local cropRight = (uCenter + uW / zoom / 2) * atlasPixelW
        local cropTop = (vCenter - vH / zoom / 2) * atlasPixelH
        local cropBottom = (vCenter + vH / zoom / 2) * atlasPixelH
        atlas = "|T" .. info.file .. ":16:16:0:0:" .. atlasPixelW .. ":" .. atlasPixelH .. ":" .. cropLeft .. ":" .. cropRight .. ":" .. cropTop .. ":" .. cropBottom .. "|t"
        return atlas
    elseif C_Texture.GetAtlasInfo(raceAtlas) == nil then
        if invalidAtlas[raceAtlas] == nil then
            invalidAtlas[raceAtlas] = true
            D4:INFO("[D4][GetRaceIcon] INVALID ATLAS", race, gender)
        end
        return atlas
    end
    return atlas
end

local units = sharedLibData.units
local specIcons = sharedLibData.specIcons
local classIds = sharedLibData.classIds
local specRoless = sharedLibData.specRoless

function D4:GetSpecTable()
    return specRoless
end

function D4:GetRole(unit)
    if UnitGroupRolesAssigned then return UnitGroupRolesAssigned(unit) end
    D4:MSG("[D4] FAILED TO GET ROLE FOR", unit)
    return "NONE"
end

function D4:GetRoleByTab(className, specId)
    return specRoless[className][specId]
end

function D4:GetSpecIcon(className, specId)
    if specId == nil then return nil end
    if GetSpecializationInfoForClassID then
        local classId = classIds[className]
        if classId then
            local _, _, _, icon = GetSpecializationInfoForClassID(classId, specId)
            if icon then return icon end
        end
    end
    return specIcons[className][specId]
end

local icons = {}
local searchIcons = true
function D4:GetTalentIcons()
    if searchIcons then
        if GetSpecialization and GetSpecialization() then
            if GetSpecializationInfo then
                for i = 1, 4 do
                    local name, _, _, icon = GetSpecializationInfo(i)
                    if name and icon then
                        searchIcons = false
                        icons[name] = icon
                    end
                end
            end
        elseif GetPrimaryTalentTree and GetPrimaryTalentTree() then
            if GetTalentTabInfo then
                for i = 1, 4 do
                    local name, _, _, icon = GetTalentTabInfo(i)
                    if name and icon then
                        searchIcons = false
                        icons[name] = icon
                    end
                end
            end
        elseif GetTalentTabInfo then
            for i = 1, 4 do
                local name, _, _, icon = GetTalentTabInfo(i)
                if name and icon then
                    searchIcons = false
                    icons[name] = icon
                end
            end
        end
    end
    return icons
end

local function PackResults(...)
    return {
        ["n"] = select("#", ...),
        ...
    }
end

local function GetCamelotSpecInfo(specInfo, index)
    local result = PackResults(pcall(specInfo.GetSpecializationInfo, index))
    if result[1] then return unpack(result, 1, result.n) end
    return pcall(specInfo.GetSpecializationInfo, {
        ["specializationIndex"] = index
    })
end

local function GetCamelotTraitTab()
    local classTalents, traits = _G["C_ClassTalents"], _G["C_Traits"]
    if classTalents == nil or traits == nil or classTalents.GetActiveConfigID == nil or traits.GetGroupDisplayInfoByTreeID == nil or traits.GetGroupCurrencyInfo == nil then return nil, nil end
    local okConfig, configId = pcall(classTalents.GetActiveConfigID)
    if not okConfig or configId == nil then return nil, nil end
    local okInfo, configInfo = pcall(traits.GetConfigInfo, configId)
    if not okInfo or configInfo == nil or configInfo.treeIDs == nil or configInfo.treeIDs[1] == nil then return nil, nil end
    local okDisplay, displayInfos = pcall(traits.GetGroupDisplayInfoByTreeID, configInfo.treeIDs[1])
    if not okDisplay or displayInfos == nil or #displayInfos == 0 then return nil, nil end
    table.sort(displayInfos, function(a, b) return (a.orderIndex or 0) < (b.orderIndex or 0) end)
    local groupIds = {}
    for _, displayInfo in ipairs(displayInfos) do
        table.insert(groupIds, displayInfo.groupID)
    end

    local okCurrency, groupInfos = pcall(traits.GetGroupCurrencyInfo, configId, groupIds)
    if not okCurrency or groupInfos == nil then return nil, nil end
    local spent = {}
    for _, groupInfo in ipairs(groupInfos) do
        local currencyInfo = groupInfo.currencyInfos and groupInfo.currencyInfos[1]
        if currencyInfo then spent[groupInfo.traitNodeGroupID] = currencyInfo.spent end
    end

    local bestTab, bestIcon, best = nil, nil, 0
    for index, displayInfo in ipairs(displayInfos) do
        local points = spent[displayInfo.groupID] or 0
        if points > best then
            best = points
            bestTab = index
            bestIcon = displayInfo.icon
        end
    end
    return bestTab, bestIcon
end

local function GetCamelotTalentInfo()
    local specInfo = _G["C_SpecializationInfo"]
    if specInfo == nil or specInfo.GetSpecializationInfo == nil then return nil, nil end
    local num = nil
    if specInfo.GetNumSpecializations then
        num = specInfo.GetNumSpecializations()
    elseif _G["GetNumSpecializations"] then
        num = _G["GetNumSpecializations"]()
    end

    num = num or 3
    local specid, icon, best = nil, nil, 0
    for i = 1, num do
        local ok, _, _, _, tex, _, _, points = GetCamelotSpecInfo(specInfo, i)
        if ok and points and points > best then
            best = points
            specid = i
            icon = tex
        end
    end

    if specid then return specid, icon end
    local traitTab, traitIcon = GetCamelotTraitTab()
    if traitTab then return traitTab, traitIcon end

    if specInfo.GetSpecialization then
        local ok, active = pcall(specInfo.GetSpecialization)
        if ok and active then
            local ok2, _, _, _, tex = GetCamelotSpecInfo(specInfo, active)
            if ok2 then return active, tex end
            return active, nil
        end
    end
    return nil, nil
end

function D4:GetTalentInfo()
    local specid, icon
    if D4:IsForever() then
        specid, icon = GetCamelotTalentInfo()
        if specid then
            if icon == nil then
                local _, class = UnitClass("PLAYER")
                icon = D4:GetSpecIcon(class, specid)
            end
            return specid, icon
        end
    end

    if GetSpecialization and GetSpecialization() then
        specid = GetSpecialization()
        if GetSpecializationInfo then icon = select(4, GetSpecializationInfo(specid)) end
        return specid, icon
    elseif D4:GetWoWBuild() ~= "TBC" and GetPrimaryTalentTree and GetPrimaryTalentTree() then
        specid = GetPrimaryTalentTree()
        if specid and GetTalentTabInfo then icon = select(4, GetTalentTabInfo(specid)) end
        return specid, icon
    elseif GetTalentTabInfo then
        local ps = 0
        for i = 1, 4 do
            local _, _, _, iconTexture, pointsSpent = GetTalentTabInfo(i)
            if pointsSpent ~= nil and pointsSpent > ps then
                ps = pointsSpent
                specid = i
                icon = iconTexture
                local _, class = UnitClass("PLAYER")
                if GetActiveTalentGroup and class == "DRUID" and D4:GetWoWBuild() ~= "CATA" and D4:GetWoWBuild() ~= "TBC" then
                    local group = GetActiveTalentGroup()
                    local role = GetTalentGroupRole(group)
                    if role == "DAMAGER" then
                        specid = 2
                        icon = 132115
                    elseif role == "TANK" then
                        specid = 3
                    end
                end
            end

            if icon == nil then
                local _, class = UnitClass("PLAYER")
                icon = D4:GetSpecIcon(class, specid)
                if icon == nil then
                    if class == "DRUID" then
                        icon = 625999
                    elseif class == "HUNTER" then
                        icon = 626000
                    elseif class == "MAGE" then
                        icon = 626001
                    elseif class == "PALADIN" then
                        if specid == 1 then
                            icon = 135920
                        elseif specid == 2 then
                            icon = 135893
                        elseif specid == 3 then
                            icon = 135873
                        end
                    elseif class == "PRIEST" then
                        icon = 626004
                    elseif class == "ROGUE" then
                        icon = 626005
                    elseif class == "SHAMAN" then
                        icon = 626006
                    elseif class == "WARLOCK" then
                        icon = 626007
                    elseif class == "WARRIOR" then
                        icon = 626008
                    end
                end
            end
        end
        return specid, icon
    end
    return nil, nil
end

function D4:GetRoleByGuid(guid)
    if UnitGroupRolesAssigned == nil then return "NONE" end
    for i, unit in pairs(units) do
        if UnitGUID(unit) == guid then return UnitGroupRolesAssigned(unit) end
    end
    return "NONE"
end

function D4:GetRoleIcon(role)
    if D4:IsSecret(role) then return "" end
    if role == "" then return "" end
    if role == "NONE" then return "" end
    if role == "DAMAGER" then
        return "UI-LFG-RoleIcon-DPS"
    elseif role == "HEALER" then
        return "UI-LFG-RoleIcon-HEALER"
    elseif role == "TANK" then
        return "UI-LFG-RoleIcon-TANK"
    end
    return ""
end

function D4:GetHeroSpecId()
    local heroSpecID = nil
    if C_ClassTalents and C_ClassTalents.GetActiveHeroTalentSpec then heroSpecID = C_ClassTalents.GetActiveHeroTalentSpec() end
    return heroSpecID
end

local frameNameParts = sharedLibData.frameNameParts
function D4:GetFrameByName(name)
    local frame = _G[name]
    if type(frame) == "table" then return frame end
    local parts = frameNameParts[name]
    if parts == nil then
        parts = false
        if name:find(".", 1, true) then
            parts = {strsplit(".", name)}
        else
            local baseName, index = name:match("([^%[]+)%[(%d+)%]")
            index = tonumber(index)
            if baseName and index then
                parts = {
                    ["base"] = baseName,
                    ["index"] = index
                }
            end
        end

        frameNameParts[name] = parts
    end

    if not parts then return nil end
    if parts.index then
        local f = _G[parts.base]
        return f and select(parts.index, f:GetRegions()) or nil
    end

    frame = _G[parts[1]]
    for i = 2, #parts do
        if type(frame) ~= "table" then return nil end
        frame = frame[parts[i]]
    end
    return type(frame) == "table" and frame or nil
end

if not _G["D4LoginFixesInstalled"] then
    _G["D4LoginFixesInstalled"] = true
    local f = CreateFrame("Frame")
    D4:RegisterEvent(f, "PLAYER_LOGIN")
    D4:OnEvent(f, function(self)
        D4:UnregisterEvent(self, "PLAYER_LOGIN")
        if GetTrackingTexture then
            local trackingTexture = GetTrackingTexture()
            if trackingTexture and MiniMapTracking and MiniMapTrackingIcon and not MiniMapTrackingIcon:GetTexture() then
                MiniMapTrackingIcon:SetTexture(trackingTexture)
                MiniMapTracking:Show()
            end
        end

        if D4:IsForever() and C_CVar and C_CVar.GetCVar and C_CVar.GetCVar("showKeyring") == "0" then
            C_CVar.SetCVar("showKeyring", "1")
            if KeyRingButton and KeyRingButton.OnBagUpdate then KeyRingButton:OnBagUpdate() end
        end
    end, "MiniMapTracking")
end

function D4:DrawDebug(name, callback, fontSize, sw, sh, p1, p2, p3, p4, p5)
    sw = sw or 100
    sh = sh or 50
    p1 = p1 or "CENTER"
    p2 = p2 or UIParent
    p3 = p3 or "CENTER"
    p4 = p4 or 0
    p5 = p5 or 0
    local fDebug = CreateFrame("Frame", name)
    fDebug:SetSize(sw, sh)
    fDebug:SetPoint(p1, p2, p3, p4, p5)
    fDebug.header = fDebug:CreateFontString(nil, nil, "GameFontNormal")
    fDebug.header:SetPoint("CENTER", fDebug, "CENTER", 0, 200)
    fDebug.header:SetSize(sw, sh)
    fDebug.header:SetJustifyH("LEFT")
    if fontSize then D4:SetFontSize(fDebug.header, fontSize) end
    fDebug.text = fDebug:CreateFontString(nil, nil, "GameFontNormal")
    fDebug.text:SetPoint("CENTER", fDebug, "CENTER", 0, 0)
    fDebug.text:SetSize(sw, sh)
    fDebug.text:SetJustifyH("LEFT")
    if fontSize then D4:SetFontSize(fDebug.text, fontSize) end
    local function Think()
        local text = callback()
        fDebug.text:SetText(text)
        D4:After(0.2, function() Think() end, "D4:DD " .. name)
    end

    Think()
    return fDebug
end

function D4:EasyFind(word, exact)
    word = string.lower(word)
    for i, v in pairs(_G) do
        if exact then
            if i and type(i) == "string" and string.lower(i) == word then D4:MSG("i", i, "v", v) end
            if v and type(v) == "string" and string.lower(v) == word then D4:MSG("i", i, "v", v) end
        else
            if i and type(i) == "string" and string.find(string.lower(i), word, 1, true) then D4:MSG("i", i, "v", v) end
            if v and type(v) == "string" and string.find(string.lower(v), word, 1, true) then D4:MSG("i", i, "v", v) end
        end
    end
end

function D4:FindInGlobal(name, exact, ...)
    local args = {...}
    D4:After(0.1, function()
        for i, v in pairs(_G) do
            if exact then
                if v and type(v) == "string" and v == name then D4:MSG("i", i, "v", v) end
            else
                if v and type(v) == "string" and string.find(v, name, 1, true) then
                    if #args > 0 then
                        local all = true
                        for x, w in pairs(args) do
                            if string.find(v, w, 1, true) == nil then
                                all = false
                                break
                            end
                        end

                        if all then D4:MSG("v", v, "i", i) end
                    else
                        D4:MSG("v", v, "i", i)
                    end
                end
            end
        end
    end, "FindInGlobal")
end

local function RunRoleFix()
    if not PlayerFrame or PlayerFrame.RoleFix ~= nil then return end
    PlayerFrame.RoleFix = true
        D4:AddTrans("enUS", "LID_CHOOSEROLE", "Select Role")
        D4:AddTrans("enUS", "LID_DAMAGER", "Damage")
        D4:AddTrans("enUS", "LID_HEALER", "Healer")
        D4:AddTrans("enUS", "LID_NOROLE", "No Role")
        D4:AddTrans("enUS", "LID_NOTLEADER", "Not Leader")
        D4:AddTrans("enUS", "LID_TANK", "Tank")
        D4:AddTrans("deDE", "LID_CHOOSEROLE", "Rolle wählen")
        D4:AddTrans("deDE", "LID_DAMAGER", "Schadem")
        D4:AddTrans("deDE", "LID_HEALER", "Heiler")
        D4:AddTrans("deDE", "LID_NOROLE", "Keine Rolle")
        D4:AddTrans("deDE", "LID_NOTLEADER", "Nicht Anführer")
        D4:AddTrans("deDE", "LID_TANK", "Schutz")
        D4:AddTrans("esES", "LID_CHOOSEROLE", "Seleccionar rol")
        D4:AddTrans("esES", "LID_DAMAGER", "Daño")
        D4:AddTrans("esES", "LID_HEALER", "Sanador")
        D4:AddTrans("esES", "LID_NOROLE", "Sin rol")
        D4:AddTrans("esES", "LID_NOTLEADER", "No es líder")
        D4:AddTrans("esES", "LID_TANK", "Tanque")
        D4:AddTrans("esMX", "LID_CHOOSEROLE", "Seleccionar rol")
        D4:AddTrans("esMX", "LID_DAMAGER", "Daño")
        D4:AddTrans("esMX", "LID_HEALER", "Sanador")
        D4:AddTrans("esMX", "LID_NOROLE", "Sin rol")
        D4:AddTrans("esMX", "LID_NOTLEADER", "No es líder")
        D4:AddTrans("esMX", "LID_TANK", "Tanque")
        D4:AddTrans("frFR", "LID_CHOOSEROLE", "Choisir un rôle")
        D4:AddTrans("frFR", "LID_DAMAGER", "Dégâts")
        D4:AddTrans("frFR", "LID_HEALER", "Soigneur")
        D4:AddTrans("frFR", "LID_NOROLE", "Aucun rôle")
        D4:AddTrans("frFR", "LID_NOTLEADER", "Pas chef de groupe")
        D4:AddTrans("frFR", "LID_TANK", "Tank")
        D4:AddTrans("itIT", "LID_CHOOSEROLE", "Seleziona ruolo")
        D4:AddTrans("itIT", "LID_DAMAGER", "Danno")
        D4:AddTrans("itIT", "LID_HEALER", "Guaritore")
        D4:AddTrans("itIT", "LID_NOROLE", "Nessun ruolo")
        D4:AddTrans("itIT", "LID_NOTLEADER", "Non sei il capogruppo")
        D4:AddTrans("itIT", "LID_TANK", "Tank")
        D4:AddTrans("koKR", "LID_CHOOSEROLE", "역할 선택")
        D4:AddTrans("koKR", "LID_DAMAGER", "딜러")
        D4:AddTrans("koKR", "LID_HEALER", "힐러")
        D4:AddTrans("koKR", "LID_NOROLE", "역할 없음")
        D4:AddTrans("koKR", "LID_NOTLEADER", "파티장 아님")
        D4:AddTrans("koKR", "LID_TANK", "탱커")
        D4:AddTrans("ptBR", "LID_CHOOSEROLE", "Selecionar função")
        D4:AddTrans("ptBR", "LID_DAMAGER", "Dano")
        D4:AddTrans("ptBR", "LID_HEALER", "Curandeiro")
        D4:AddTrans("ptBR", "LID_NOROLE", "Sem função")
        D4:AddTrans("ptBR", "LID_NOTLEADER", "Não é líder")
        D4:AddTrans("ptBR", "LID_TANK", "Tanque")
        D4:AddTrans("ruRU", "LID_CHOOSEROLE", "Выбрать роль")
        D4:AddTrans("ruRU", "LID_DAMAGER", "Урон")
        D4:AddTrans("ruRU", "LID_HEALER", "Лекарь")
        D4:AddTrans("ruRU", "LID_NOROLE", "Нет роли")
        D4:AddTrans("ruRU", "LID_NOTLEADER", "Не лидер")
        D4:AddTrans("ruRU", "LID_TANK", "Танк")
        D4:AddTrans("zhCN", "LID_CHOOSEROLE", "选择角色")
        D4:AddTrans("zhCN", "LID_DAMAGER", "输出")
        D4:AddTrans("zhCN", "LID_HEALER", "治疗者")
        D4:AddTrans("zhCN", "LID_NOROLE", "无角色")
        D4:AddTrans("zhCN", "LID_NOTLEADER", "不是队长")
        D4:AddTrans("zhCN", "LID_TANK", "坦克")
        D4:AddTrans("zhTW", "LID_CHOOSEROLE", "選擇職責")
        D4:AddTrans("zhTW", "LID_DAMAGER", "輸出")
        D4:AddTrans("zhTW", "LID_HEALER", "治療者")
        D4:AddTrans("zhTW", "LID_NOROLE", "無角色")
        D4:AddTrans("zhTW", "LID_NOTLEADER", "不是隊長")
        D4:AddTrans("zhTW", "LID_TANK", "坦克")
        local function IsRole(unit, role)
            return UnitGroupRolesAssigned(unit) == role
        end

        local function CanClassBeRole(unit, targetRole)
            local tab = D4:GetSpecTable()
            local _, class = UnitClass(unit, targetRole)
            if tab[class] then
                for i, role in pairs(tab[class]) do
                    if role == targetRole then return true end
                end
            else
                D4:MSG("[CanClassBeRole] Failed to find Class", class)
            end
            return false
        end

        local function SetupRoleMenu(ownerRegion, rootDescription, contextData)
            if D4:GetWoWBuild() == "RETAIL" then
                local _, _, difficultyID = GetInstanceInfo()
                if difficultyID ~= 208 then return end
            end

            if rootDescription.EnumerateElementDescriptions then
                for _, elementData in rootDescription:EnumerateElementDescriptions() do
                    if elementData.isD4 then return end
                end
            end

            local unit = contextData.unit
            if unit == nil then return end
            if not UnitIsPlayer(unit) then return end
            if not IsInGroup() and not IsInRaid() then return end
            local isLeader = UnitIsGroupLeader("player")
            local isAssistant = UnitIsGroupAssistant("player")
            local roleMenu = MenuUtil.CreateButton(D4:Trans("LID_CHOOSEROLE") .. " (by D4KiR)")
            roleMenu.isD4 = true
            if D4:GetWoWBuild() == "TBC" then
                rootDescription:Insert(roleMenu, 2)
            else
                local insertIndex = nil
                if rootDescription.EnumerateElementDescriptions then
                    for index, elementData in rootDescription:EnumerateElementDescriptions() do
                        if elementData.text and elementData.text:find(INSTANCE_WALK_IN_LEAVE or "Leave Delve") then
                            insertIndex = index + 1
                            break
                        end
                    end
                end

                if insertIndex then
                    rootDescription:Insert(roleMenu, insertIndex - 1)
                else
                    rootDescription:Insert(roleMenu, 2)
                end
            end

            if UnitIsUnit(unit, "player") or isLeader or isAssistant then
                roleMenu:SetEnabled(true)
            else
                roleMenu:SetEnabled(false)
            end

            local tankBtn = roleMenu:CreateRadio("|TInterface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES:16:16:0:0:64:64:0:19:22:41|t " .. D4:Trans("LID_TANK"), function() return IsRole(unit, "TANK") end, function() UnitSetRole(unit, "TANK") end)
            tankBtn:SetEnabled(CanClassBeRole(unit, "TANK"))
            local healBtn = roleMenu:CreateRadio("|TInterface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES:16:16:0:0:64:64:20:39:1:20|t " .. D4:Trans("LID_HEALER"), function() return IsRole(unit, "HEALER") end, function() UnitSetRole(unit, "HEALER") end)
            healBtn:SetEnabled(CanClassBeRole(unit, "HEALER"))
            local dpsBtn = roleMenu:CreateRadio("|TInterface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES:16:16:0:0:64:64:20:39:22:41|t " .. D4:Trans("LID_DAMAGER"), function() return IsRole(unit, "DAMAGER") end, function() UnitSetRole(unit, "DAMAGER") end)
            dpsBtn:SetEnabled(CanClassBeRole(unit, "DAMAGER"))
            roleMenu:CreateRadio(D4:Trans("LID_NOROLE"), function() return IsRole(unit, "NONE") end, function() UnitSetRole(unit, "NONE") end)
        end

    local menuTypes = {"MENU_UNIT_SELF", "MENU_UNIT_TARGET", "MENU_UNIT_FOCUS", "MENU_UNIT_PARTY", "MENU_UNIT_RAID", "MENU_UNIT_PLAYER", "MENU_UNIT_RAID_PLAYER"}
    for _, menuType in ipairs(menuTypes) do
        Menu.ModifyMenu(menuType, function(ownerRegion, rootDescription, contextData) SetupRoleMenu(ownerRegion, rootDescription, contextData, "target") end)
    end
end

if (D4:GetWoWBuild() == "TBC" or D4:GetWoWBuild() == "RETAIL") and not _G["D4RoleFixScheduled"] then
    _G["D4RoleFixScheduled"] = true
    D4:After(1, RunRoleFix, "SetRole FIX")
end

local inspectReg = _G["D4InspectCacheRegistry"]
if type(inspectReg) ~= "table" then
    inspectReg = {
        inspect = {},
        itemLevel = {},
        inspectCount = 0,
        itemLevelCount = 0,
    }

    _G["D4InspectCacheRegistry"] = inspectReg
end

local inspectCache = inspectReg.inspect
local itemLevelCache = inspectReg.itemLevel
local CACHE_DURATION = 3600
local INSPECT_CACHE_MAX = 500
function D4:GetInspectILvl(unit)
    local totalLevel = 0
    local itemCount = 0
    local slots = sharedLibData.inspectSlots
    for _, slotId in ipairs(slots) do
        local itemLink = GetInventoryItemLink(unit, slotId)
        if itemLink then
            local _, _, _, itemLevel = D4:GetItemInfo(itemLink)
            if itemLevel and itemLevel > 0 then
                totalLevel = totalLevel + itemLevel
                itemCount = itemCount + 1
            end
        end
    end

    if itemCount == 0 then return 0 end
    return totalLevel / itemCount
end

function D4:GetInspectCache(guid)
    local data = inspectCache[guid]
    if data then
        if GetTime() < data then
            return data
        else
            inspectCache[guid] = nil
            inspectReg.inspectCount = math.max(0, inspectReg.inspectCount - 1)
        end
    end
    return nil
end

function D4:SaveToInspectCache(guid)
    if inspectCache[guid] == nil then
        if inspectReg.inspectCount >= INSPECT_CACHE_MAX then
            wipe(inspectCache)
            inspectReg.inspectCount = 0
        end

        inspectReg.inspectCount = inspectReg.inspectCount + 1
    end

    inspectCache[guid] = GetTime() + 4
end

function D4:GetCachedItemLevel(guid)
    local data = itemLevelCache[guid]
    if data then
        if GetTime() < data.expires then
            return data.ilevel
        else
            itemLevelCache[guid] = nil
            inspectReg.itemLevelCount = math.max(0, inspectReg.itemLevelCount - 1)
        end
    end
    return nil
end

function D4:SaveToItemLevelCache(guid, ilevel)
    if itemLevelCache[guid] == nil then
        if inspectReg.itemLevelCount >= INSPECT_CACHE_MAX then
            wipe(itemLevelCache)
            inspectReg.itemLevelCount = 0
        end

        inspectReg.itemLevelCount = inspectReg.itemLevelCount + 1
    end

    itemLevelCache[guid] = {
        ilevel = ilevel,
        expires = GetTime() + CACHE_DURATION
    }
end

function D4:GetMicroMenuButtons()
    if sharedLibData.mbtns == nil then
        local function GetDynamicMicroButtons()
            if not (MicroMenu and MicroMenu.GenerateButtonInfos) then return nil end
            local infos = MicroMenu:GenerateButtonInfos()
            if not infos or #infos == 0 then return nil end
            local dynamic = {}
            for _, info in ipairs(infos) do
                local disabled = (info.gameRule and C_GameRules and C_GameRules.IsGameRuleActive(info.gameRule)) or (info.callback and info.callback())
                local btnName = info.button and info.button.GetName and info.button:GetName()
                if btnName and not disabled then tinsert(dynamic, btnName) end
            end

            if #dynamic > 0 then return dynamic end
            return nil
        end

        local mbtns = {}
        if MICRO_BUTTONS == nil then
            mbtns = {"CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "AchievementMicroButton", "QuestLogMicroButton", "GuildMicroButton", "LFDMicroButton", "CollectionsMicroButton", "EJMicroButton", "StoreMicroButton", "HelpMicroButton", "MainMenuMicroButton"}
        else
            for _, v in pairs(MICRO_BUTTONS) do
                if v ~= "SocialsMicroButton" then tinsert(mbtns, v) end
            end
        end

        if D4:GetWoWBuild() == "RETAIL" then
            mbtns = GetDynamicMicroButtons() or {"CharacterMicroButton", "ProfessionMicroButton", "PlayerSpellsMicroButton", "AchievementMicroButton", "QuestLogMicroButton", "HousingMicroButton", "GuildMicroButton", "LFDMicroButton", "CollectionsMicroButton", "EJMicroButton", "StoreMicroButton", "HelpMicroButton", "MainMenuMicroButton"}
        elseif D4:GetWoWBuild() == "CATA" then
            mbtns = {"CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "AchievementMicroButton", "QuestLogMicroButton", "GuildMicroButton", "LFDMicroButton", "CollectionsMicroButton", "PVPMicroButton", "LFGMicroButton", "EJMicroButton", "StoreMicroButton", "MainMenuMicroButton", "HelpMicroButton"}
        elseif D4:GetWoWBuild() == "MISTS" then
            mbtns = {"CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "AchievementMicroButton", "QuestLogMicroButton", "GuildMicroButton", "PVPMicroButton", "LFGMicroButton", "CollectionsMicroButton", "EJMicroButton", "StoreMicroButton", "MainMenuMicroButton"}
        elseif D4:GetWoWBuild() == "WRATH" then
            mbtns = {"CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "AchievementMicroButton", "QuestLogMicroButton", "GuildMicroButton", "CollectionsMicroButton", "PVPMicroButton", "LFGMicroButton", "MainMenuMicroButton", "HelpMicroButton"}
        elseif D4:GetWoWBuild() == "TBC" then
            mbtns = {"CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "QuestLogMicroButton", "GuildMicroButton", "LFDMicroButton", "WorldMapMicroButton", "MainMenuMicroButton", "HelpMicroButton", "StoreMicroButton"}
        elseif D4:GetWoWBuild() == "CLASSIC" then
            mbtns = {"CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "QuestLogMicroButton", "GuildMicroButton", "LFDMicroButton", "WorldMapMicroButton", "MainMenuMicroButton", "HelpMicroButton"}
        end

        sharedLibData.mbtns = mbtns
    end

    return sharedLibData.mbtns
end

function D4:InstallForeverEmptySystemFilter()
    if not self:IsForever() or _G.D4ForeverEmptySystemFilter then return end
    local addFilter = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
    if type(addFilter) ~= "function" then return end
    _G.D4ForeverEmptySystemFilter = true
    local lastGuildAddonSend = nil
    if C_ChatInfo and C_ChatInfo.SendAddonMessage and hooksecurefunc then
        hooksecurefunc(C_ChatInfo, "SendAddonMessage", function(_, _, channel)
            if D4:CanAccessValue(channel) and channel == "GUILD" then lastGuildAddonSend = GetTime() end
        end)
    end

    addFilter("CHAT_MSG_SYSTEM", function(_, _, message)
        if not D4:CanAccessValue(message) then return false end
        if message == "" and lastGuildAddonSend and GetTime() - lastGuildAddonSend <= 2.0 then return true end

        return false
    end)
end

D4:InstallForeverEmptySystemFilter()
