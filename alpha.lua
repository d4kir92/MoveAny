local _, MoveAny = ...
local dufloaded = false
local MAAF = {}
local MAAFS = {}
local alphasReady = false
local isresting = nil
local ismounted = nil
local isskyriding = nil
local invehicle = nil
local incombat = nil
local inpetbattle = nil
local isstealthed = nil
local lastEle = nil
local hookedAlphaFrames = setmetatable({}, {__mode = "k"})
local hookedChildren = setmetatable({}, {__mode = "k"})
local hoverSets = setmetatable({}, {__mode = "k"})
local maFrameShow = {}
function MoveAny:SetMAShow(frame, val)
    maFrameShow[frame] = val
end

function MoveAny:GetMAShow(frame)
    return maFrameShow[frame]
end

local fullHP = false
local enumAlpha = {}
enumAlpha.INIT = "INIT"
enumAlpha.ADDED = "ADDED"
enumAlpha.COMBAT = "COMBAT"
enumAlpha.RESTING = "RESTING"
enumAlpha.FULLHEALTH = "FULLHEALTH"
enumAlpha.AURA = "AURA"
enumAlpha.VEHICLE = "VEHICLE"
enumAlpha.PETBATTLE = "PETBATTLE"
enumAlpha.BONUSBAR = "BONUSBAR"
enumAlpha.ZONE = "ZONE"
enumAlpha.OLD = "OLD"
function MoveAny:GetEnumAlpha()
    return enumAlpha
end

function MoveAny:GetAlphaFrames()
    return MAAF
end

local eleAlphaCache = {}

local function HasHovered(parentAlphaFrame)
    local set = hoverSets[parentAlphaFrame]
    if set == nil then return false end
    for f in pairs(set) do
        if f.IsVisible and not f:IsVisible() then set[f] = nil end
    end

    return next(set) ~= nil
end

function MoveAny:RemoveAlphaFrame(frame)
    MAAFS[frame] = nil
    hoverSets[frame] = nil
    eleAlphaCache[frame] = nil
    if lastEle == frame then lastEle = nil end
    for i = #MAAF, 1, -1 do
        if MAAF[i] == frame then tremove(MAAF, i) end
    end
end

local function makeAlphaEnterLeave(parentAlphaFrame)
    local onEnter = function(sel)
        if not alphasReady or not MAAFS[parentAlphaFrame] then return end
        if MoveAny:GetParent(parentAlphaFrame) == MoveAny:GetHidden() then return end
        local key = sel or parentAlphaFrame
        local set = hoverSets[parentAlphaFrame]
        if set == nil then
            set = {}
            hoverSets[parentAlphaFrame] = set
        end

        set[key] = true
        MoveAny:SetMouseEleAlpha(parentAlphaFrame, parentAlphaFrame)
    end

    local onLeave = function(sel)
        if not alphasReady then return end
        local key = sel or parentAlphaFrame
        local set = hoverSets[parentAlphaFrame]
        if set then set[key] = nil end
        if HasHovered(parentAlphaFrame) then return end
        if lastEle == parentAlphaFrame then lastEle = nil end
        if MAAFS[parentAlphaFrame] then MoveAny:UpdateAlpha(parentAlphaFrame, lastEle) end
    end

    return onEnter, onLeave
end

function MoveAny:AddAlphaFrame(frame)
    if frame == nil or MAAFS[frame] then return end
    if frame.IsForbidden and frame:IsForbidden() then return end
    MAAF[#MAAF + 1] = frame
    MAAFS[frame] = true
    if hookedAlphaFrames[frame] or not frame.IsMouseEnabled or not frame.HookScript then return end
    local mouseEnabled = frame:IsMouseEnabled()
    if MoveAny:IsSecret(mouseEnabled) or not mouseEnabled then return end
    hookedAlphaFrames[frame] = true
    local onEnter, onLeave = makeAlphaEnterLeave(frame)
    frame:HookScript("OnEnter", onEnter)
    frame:HookScript("OnLeave", onLeave)
    if frame.HasScript and frame:HasScript("OnHide") then frame:HookScript("OnHide", onLeave) end
end

function MoveAny:RegisterChildAlphaFrame(child, parentAlphaFrame)
    if not child or not parentAlphaFrame then return end
    if child.IsForbidden and child:IsForbidden() then return end
    if not child.IsMouseEnabled or not child.HookScript then return end
    local mouseEnabled = child:IsMouseEnabled()
    if MoveAny:IsSecret(mouseEnabled) or not mouseEnabled then return end
    if child == UIParent then return end
    if child == MoveAny:GetMainPanel() then return end
    if hookedChildren[child] then return end
    hookedChildren[child] = true
    local onEnter, onLeave = makeAlphaEnterLeave(parentAlphaFrame)
    child:HookScript("OnEnter", onEnter)
    child:HookScript("OnLeave", onLeave)
    if child.HasScript and child:HasScript("OnHide") then child:HookScript("OnHide", onLeave) end
end

function MoveAny:IsAlphaFrame(frame)
    return MAAFS[frame] == true
end

function MoveAny:SetEleAlpha(ele, alpha)
    if ele and eleAlphaCache[ele] ~= alpha then
        eleAlphaCache[ele] = alpha
        ele:SetAlpha(alpha)
    end
end

function MoveAny:InvalidateEleAlphaCache(ele)
    if ele then
        eleAlphaCache[ele] = nil
    else
        wipe(eleAlphaCache)
    end
end

function MoveAny:IsPetBattleAvailable()
    if C_PetBattles and C_PetJournal and C_PetJournal.IsPetBattleUnlocked then return C_PetJournal.IsPetBattleUnlocked() == true or C_PetJournal.IsPetBattleUnlocked() == false end
    return false
end

function MoveAny:IsInPetBattle()
    local inPetBattle = false
    if C_PetBattles then inPetBattle = C_PetBattles.IsInBattle() end
    return inPetBattle
end

function MoveAny:IsChatClosed()
    for i = 1, 12 do
        if _G["ChatFrame" .. i .. "EditBox"] and _G["ChatFrame" .. i .. "EditBox"]:HasFocus() then return false end
    end
    return true
end

function MoveAny:CurrentChatTab()
    for i = 1, 12 do
        local ct = _G["ChatFrame" .. i .. "EditBox"]
        if ct and ct:IsShown() then return i end
    end
    return 0
end

function MoveAny:IsExpansionAtLeast(expansion)
    if GetClassicExpansionLevel then return GetClassicExpansionLevel() >= expansion end
    if GetExpansionLevel then return GetExpansionLevel() >= expansion end
    return false
end

function MoveAny:IsVehicleAlphaSupported()
    return UnitInVehicle ~= nil and MoveAny:IsExpansionAtLeast(LE_EXPANSION_WRATH_OF_THE_LICH_KING or 2)
end

function MoveAny:IsSkyridingAlphaSupported()
    return MoveAny:IsExpansionAtLeast(LE_EXPANSION_DRAGONFLIGHT or 9)
end

function MoveAny:IsDragonriding()
    if not MoveAny:IsSkyridingAlphaSupported() then return false end
    return GetBonusBarIndex() == 11 and GetBonusBarOffset() == 5
end

function MoveAny:UpdateAlphaCombat(inCom)
    if incombat ~= inCom then
        incombat = inCom
        MoveAny:SafeUpdateAlphas(MoveAny:GetEnumAlpha().COMBAT)
    end
end

function MoveAny:InitAlphaCombat()
    MoveAny:UpdateAlphaCombat(InCombatLockdown())
    local alphaFrameCombat = CreateFrame("Frame")
    MoveAny:RegisterEvent(alphaFrameCombat, "PLAYER_REGEN_DISABLED")
    MoveAny:RegisterEvent(alphaFrameCombat, "PLAYER_REGEN_ENABLED")
    MoveAny:OnEvent(alphaFrameCombat, function(sel, event, ...)
        if event == "PLAYER_REGEN_DISABLED" then
            MoveAny:UpdateAlphaCombat(true)
        else
            MoveAny:UpdateAlphaCombat(false)
        end
    end, "alphaFrameCombat")
end

function MoveAny:UpdateAlphaResting()
    if IsResting and isresting ~= IsResting() then
        isresting = IsResting()
        MoveAny:SafeUpdateAlphas(MoveAny:GetEnumAlpha().RESTING)
    end
end

function MoveAny:InitAlphaResting()
    MoveAny:UpdateAlphaResting()
    local alphaFrameResting = CreateFrame("Frame")
    MoveAny:RegisterEvent(alphaFrameResting, "PLAYER_UPDATE_RESTING")
    MoveAny:OnEvent(alphaFrameResting, function(sel, event, ...) MoveAny:UpdateAlphaResting() end, "alphaFrameResting")
end

function MoveAny:IsFullHealthAlphaSupported()
    if MoveAny:GetWoWBuildNr() >= 120000 then return false end
    if MoveAny:IsForever() then return false end
    return true
end

function MoveAny:UpdateAlphaFullHealth()
    if incombat then return end
    if not MoveAny:IsFullHealthAlphaSupported() then return end
    local hp = UnitHealth("player")
    local hpMax = UnitHealthMax("player")
    if hp == nil or hpMax == nil then return end
    if MoveAny:IsSecret(hp) or MoveAny:IsSecret(hpMax) then return end
    local newFullHP = hp >= hpMax
    if fullHP ~= newFullHP then
        fullHP = newFullHP
        MoveAny:SafeUpdateAlphas(MoveAny:GetEnumAlpha().FULLHEALTH)
    end
end

function MoveAny:InitAlphaFullHealth()
    if not MoveAny:IsFullHealthAlphaSupported() then return end
    MoveAny:UpdateAlphaFullHealth()
    local alphaFrameHealth = CreateFrame("Frame")
    MoveAny:RegisterEvent(alphaFrameHealth, "UNIT_HEALTH", "player")
    MoveAny:OnEvent(alphaFrameHealth, function(sel, event, ...) MoveAny:UpdateAlphaFullHealth() end, "alphaFrameHealth")
end

function MoveAny:UpdateAlphaBonusBar()
    local updateAlpha = false
    if MoveAny.IsDragonriding then
        local v = MoveAny:IsDragonriding()
        if isskyriding ~= v then
            isskyriding = v
            updateAlpha = true
        end
    end

    if updateAlpha then MoveAny:SafeUpdateAlphas(MoveAny:GetEnumAlpha().BONUSBAR) end
end

function MoveAny:InitAlphaBonusBar()
    MoveAny:UpdateAlphaBonusBar()
    local alphaFrameBonusBar = CreateFrame("Frame")
    MoveAny:RegisterEvent(alphaFrameBonusBar, "UPDATE_BONUS_ACTIONBAR")
    MoveAny:OnEvent(alphaFrameBonusBar, function(sel, event, ...) MoveAny:UpdateAlphaBonusBar() end, "alphaFrameBonusBar")
end

function MoveAny:UpdateAlphaAura()
    local updateAlpha = false
    if IsMounted then
        local v = IsMounted()
        if ismounted ~= v then
            ismounted = v
            updateAlpha = true
        end
    end

    if IsStealthed then
        local v = IsStealthed()
        if isstealthed ~= v then
            isstealthed = v
            updateAlpha = true
        end
    end

    if updateAlpha then MoveAny:SafeUpdateAlphas(MoveAny:GetEnumAlpha().AURA) end
end

function MoveAny:InitAlphaAura()
    MoveAny:UpdateAlphaAura()
    local alphaFrameAura = CreateFrame("Frame")
    MoveAny:RegisterEvent(alphaFrameAura, "UNIT_AURA", "player")
    MoveAny:RegisterEvent(alphaFrameAura, "PLAYER_MOUNT_DISPLAY_CHANGED")
    MoveAny:RegisterEvent(alphaFrameAura, "PLAYER_CONTROL_GAINED")
    MoveAny:RegisterEvent(alphaFrameAura, "PLAYER_CONTROL_LOST")
    MoveAny:OnEvent(alphaFrameAura, function(sel, event, ...)
        MoveAny:UpdateAlphaAura()
        if event ~= "UNIT_AURA" then MoveAny:After(0.3, function() MoveAny:UpdateAlphaAura() end, "alphaFrameAura") end
    end, "alphaFrameAura")
end

function MoveAny:UpdateAlphaVehicle()
    if UnitInVehicle then
        local v = UnitInVehicle("player")
        if invehicle ~= v then
            invehicle = v
            MoveAny:SafeUpdateAlphas(MoveAny:GetEnumAlpha().VEHICLE)
        end
    end
end

function MoveAny:InitAlphaVehicle()
    if not MoveAny:IsVehicleAlphaSupported() then return end
    MoveAny:UpdateAlphaVehicle()
    local alphaFrameVehicle = CreateFrame("Frame")
    MoveAny:RegisterEvent(alphaFrameVehicle, "UNIT_ENTERED_VEHICLE")
    MoveAny:RegisterEvent(alphaFrameVehicle, "UNIT_EXITED_VEHICLE")
    MoveAny:OnEvent(alphaFrameVehicle, function(sel, event, ...) MoveAny:UpdateAlphaVehicle() end, "alphaFrameVehicle")
end

function MoveAny:UpdateAlphaPetBattle()
    local newState = C_PetBattles and C_PetBattles.IsInBattle() or false
    if inpetbattle ~= newState then
        inpetbattle = newState
        MoveAny:SafeUpdateAlphas(MoveAny:GetEnumAlpha().PETBATTLE)
    end
end

function MoveAny:InitAlphaPetBattle()
    if not MoveAny:IsPetBattleAvailable() then return end
    MoveAny:UpdateAlphaPetBattle()
    local alphaFramePetBattle = CreateFrame("Frame")
    MoveAny:RegisterEvent(alphaFramePetBattle, "PET_BATTLE_CLOSE")
    MoveAny:RegisterEvent(alphaFramePetBattle, "PET_BATTLE_OPENING_DONE")
    MoveAny:RegisterEvent(alphaFramePetBattle, "PET_BATTLE_OVER")
    MoveAny:OnEvent(alphaFramePetBattle, function(sel, event, ...) MoveAny:UpdateAlphaPetBattle() end, "alphaFramePetBattle")
end

function MoveAny:UpdateAlphaZone()
    MoveAny:InvalidateEleAlphaCache()
    MoveAny:UpdateAlphaCombat(InCombatLockdown())
    MoveAny:UpdateAlphaResting()
    if MoveAny:IsFullHealthAlphaSupported() then MoveAny:UpdateAlphaFullHealth() end
    MoveAny:UpdateAlphaBonusBar()
    MoveAny:UpdateAlphaAura()
    MoveAny:UpdateAlphaVehicle()
    MoveAny:UpdateAlphaPetBattle()
    MoveAny:SafeUpdateAlphas(MoveAny:GetEnumAlpha().ZONE)
end

function MoveAny:InitAlphaZone()
    local alphaFrameZone = CreateFrame("Frame")
    MoveAny:RegisterEvent(alphaFrameZone, "PLAYER_ENTERING_WORLD")
    MoveAny:OnEvent(alphaFrameZone, function(sel, event, ...)
        MoveAny:UpdateAlphaZone()
        MoveAny:After(0.5, function() MoveAny:UpdateAlphaZone() end, "alphaFrameZone")
    end, "alphaFrameZone")
end

function MoveAny:InitAlphas()
    MoveAny:InitAlphaCombat()
    MoveAny:InitAlphaResting()
    MoveAny:InitAlphaFullHealth()
    MoveAny:InitAlphaBonusBar()
    MoveAny:InitAlphaAura()
    MoveAny:InitAlphaVehicle()
    MoveAny:InitAlphaPetBattle()
    MoveAny:InitAlphaZone()
    dufloaded = MoveAny:IsAddOnLoaded("DUnitFrames")
    alphasReady = true
    MoveAny:SafeUpdateAlphas(MoveAny:GetEnumAlpha().INIT)
end

local function ApplyMouseEleAlpha(ele, last)
    if ele then eleAlphaCache[ele] = nil end
    MoveAny:UpdateAlphas("SETMOUSEELE", ele, lastEle)
    lastEle = last
end

function MoveAny:SetMouseEleAlpha(ele, last)
    pcall(ApplyMouseEleAlpha, ele, last)
end

function MoveAny:UpdateAlpha(ele, mouseEle)
    if ele == nil then
        MoveAny:MSG("UpdateAlphas: ele is nil")
    else
        local name = MoveAny:GetFrameName(ele)
        if name ~= nil then
            local opts = MoveAny:GetCachedAlphaOptions(name)
            if not dufloaded or (dufloaded and ele ~= PlayerFrame and ele ~= TargetFrame) then
                if maFrameShow[ele] == false then
                    MoveAny:SetEleAlpha(ele, 0)
                elseif inpetbattle then
                    MoveAny:SetEleAlpha(ele, opts.petBattle)
                elseif ele == mouseEle then
                    MoveAny:SetEleAlpha(ele, 1)
                elseif incombat then
                    MoveAny:SetEleAlpha(ele, opts.inCombat)
                elseif opts.fullHPEnabled and fullHP then
                    MoveAny:SetEleAlpha(ele, opts.fullHealth)
                elseif UnitInVehicle and invehicle then
                    MoveAny:SetEleAlpha(ele, opts.inVehicle)
                elseif isskyriding then
                    MoveAny:SetEleAlpha(ele, opts.skyriding)
                elseif IsMounted and ismounted then
                    MoveAny:SetEleAlpha(ele, opts.mounted)
                elseif IsResting and isresting then
                    MoveAny:SetEleAlpha(ele, opts.resting)
                elseif IsStealthed and isstealthed then
                    MoveAny:SetEleAlpha(ele, opts.stealthed)
                elseif not incombat then
                    MoveAny:SetEleAlpha(ele, opts.notInCombat)
                end
            end
        end
    end
end

local alphaOptionsCache = {}
function MoveAny:InvalidateAlphaOptionsCache(name)
    if name then
        alphaOptionsCache[name] = nil
    else
        wipe(alphaOptionsCache)
    end
end

function MoveAny:GetCachedAlphaOptions(name)
    if alphaOptionsCache[name] then return alphaOptionsCache[name] end
    local opts = {
        inCombat = MoveAny:GetEleOption(name, "ALPHAINCOMBAT", 1, "Alpha1"),
        fullHealth = MoveAny:GetEleOption(name, "ALPHAISFULLHEALTH", 1, "Alpha2"),
        inVehicle = MoveAny:GetEleOption(name, "ALPHAINVEHICLE", 1, "Alpha3"),
        mounted = MoveAny:GetEleOption(name, "ALPHAISMOUNTED", 1, "Alpha4"),
        resting = MoveAny:GetEleOption(name, "ALPHAINRESTEDAREA", 1, "Alpha5"),
        stealthed = MoveAny:GetEleOption(name, "ALPHAISSTEALTHED", 1, "Alpha6"),
        petBattle = MoveAny:GetEleOption(name, "ALPHAISINPETBATTLE", 1, "Alpha7"),
        notInCombat = MoveAny:GetEleOption(name, "ALPHANOTINCOMBAT", 1, "Alpha8"),
        skyriding = MoveAny:GetEleOption(name, "ALPHAISSKYRIDING", 1, "Alpha9"),
        fullHPEnabled = MoveAny:GetEleOption(name, "FULLHPENABLED", false, "fullhp2"),
    }

    alphaOptionsCache[name] = opts
    return opts
end

local timeStampAlpha = 0
local retryAlpha = false
local retryScheduled = false
local delayAlpha = 0.08
local pendingAlphaFrom, pendingMouseEle, pendingLastMouseEle
local function RunRetryAlpha()
    retryScheduled = false
    if retryAlpha then
        retryAlpha = false
        local from, mouseEle, lastMouseEle = pendingAlphaFrom, pendingMouseEle, pendingLastMouseEle
        pendingAlphaFrom, pendingMouseEle, pendingLastMouseEle = nil, nil, nil
        MoveAny:SafeUpdateAlphas(from, mouseEle, lastMouseEle)
    end
end

function MoveAny:SafeUpdateAlphas(from, mouseEle, lastMouseEle)
    if timeStampAlpha >= GetTime() then
        retryAlpha = true
        pendingAlphaFrom, pendingMouseEle, pendingLastMouseEle = from, mouseEle, lastMouseEle
        if not retryScheduled then
            retryScheduled = true
            MoveAny:After(delayAlpha + 0.02, RunRetryAlpha, "retryAlpha")
        end

        return
    end

    retryAlpha = false
    timeStampAlpha = GetTime() + delayAlpha
    MoveAny:UpdateAlphas(from, mouseEle, lastMouseEle)
end

function MoveAny:UpdateAlphas(from, mouseEle, lastMouseEle)
    if not alphasReady then return end
    if mouseEle or lastMouseEle then
        if mouseEle then MoveAny:UpdateAlpha(mouseEle, mouseEle) end
        if lastMouseEle and lastMouseEle ~= mouseEle then MoveAny:UpdateAlpha(lastMouseEle, mouseEle) end
    else
        if lastEle and (not MAAFS[lastEle] or not HasHovered(lastEle)) then lastEle = nil end
        local frames = MoveAny:GetAlphaFrames()
        for i = 1, #frames do
            MoveAny:UpdateAlpha(frames[i], lastEle)
        end
    end
end
