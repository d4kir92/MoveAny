local _, D4 = ...
local MAX_FRAME_LEVEL = 10000
local FADE_DEFAULT = 50
local FADE_SPEED = 8
local FADE_SNAP = 0.01
local HOVER_MOVE = 2
local STRATA = {"BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP"}
local STRATA_INDEX = {}
for i, strata in ipairs(STRATA) do
    STRATA_INDEX[strata] = i
end

local GetStrataIndex
local function GetStrataIndexChildren(index, skip, ...)
    local count = select("#", ...)
    for i = 1, count do
        local child = select(i, ...)
        if child ~= nil and (child.IsForbidden == nil or not child:IsForbidden()) and child.IsShown ~= nil and child:IsShown() then
            index = GetStrataIndex(child, index, skip)
            if index >= #STRATA then return index end
        end
    end

    return index
end

GetStrataIndex = function(region, index, skip)
    if region == nil or region == skip or index >= #STRATA then return index end
    if region.IsForbidden ~= nil and region:IsForbidden() then return index end
    if region.GetFrameStrata ~= nil then index = max(index, STRATA_INDEX[region:GetFrameStrata()] or 1) end
    if region.GetNumChildren ~= nil and region:GetNumChildren() == 0 then return index end
    if region.GetChildren == nil then return index end

    return GetStrataIndexChildren(index, skip, region:GetChildren())
end

function D4:CreateSizeGrip(parent, size)
    local sizeGrip = CreateFrame("Button", nil, parent)
    sizeGrip:SetSize(size, size)
    sizeGrip:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -2, 2)
    sizeGrip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    sizeGrip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    sizeGrip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    sizeGrip:Hide()

    return sizeGrip
end

function D4:RaiseSizeGrip(sizeGrip, root)
    local now = GetTime()
    if sizeGrip.d4RaiseRoot == root and sizeGrip.d4RaiseTime ~= nil and now - sizeGrip.d4RaiseTime < 1 then return end
    sizeGrip.d4RaiseRoot, sizeGrip.d4RaiseTime = root, now
    local index = GetStrataIndex(root, 1, sizeGrip)
    sizeGrip:SetFrameStrata(STRATA[min(index + 1, #STRATA)])
    sizeGrip:SetFrameLevel(MAX_FRAME_LEVEL)
end

local function IsMoving()
    if IsPlayerMoving ~= nil then return IsPlayerMoving() end

    return (GetUnitSpeed("player") or 0) > 0
end

local function IsMouseLook()
    return IsMouseLooking ~= nil and IsMouseLooking() == true
end

function D4:CreateMoveFader(target, options)
    local fader = {}
    local fadeAlpha = 1
    local baseAlpha = 1
    local settingAlpha = false
    local hoverArmed = true
    local openX = nil
    local openY = nil
    local function Enabled()
        return options.isEnabled ~= nil and options.isEnabled() == true
    end

    local function IsBusy()
        return options.isBusy ~= nil and options.isBusy() == true
    end

    local function IsHovered()
        if IsMouseLook() then
            openX = nil

            return false
        end

        if not hoverArmed then
            local x, y = GetCursorPosition()
            if openX == nil then
                openX, openY = x, y
            end

            if math.abs(x - openX) + math.abs(y - openY) <= HOVER_MOVE then return false end
            hoverArmed = true
        end

        return target:IsMouseOver()
    end

    local function GetTarget()
        if not Enabled() or not IsMoving() or IsBusy() or IsHovered() then return 1 end
        local percent = options.getOpacity ~= nil and tonumber(options.getOpacity()) or FADE_DEFAULT

        return max(0, min(percent, 100)) / 100
    end

    local function SetAlpha()
        settingAlpha = true
        target:SetAlpha(baseAlpha * fadeAlpha)
        settingAlpha = false
    end

    local FADE_IDLE_INTERVAL = 0.2
    local FADE_ACTIVE_INTERVAL = 0.05
    local driverElapsed = 0
    local animating = false
    local function OnUpdate(_, elapsed)
        driverElapsed = driverElapsed + (elapsed or 0)
        if not animating then
            local enabled = Enabled()
            local moving = enabled and IsMoving()
            local interval = (moving or fadeAlpha < 1) and FADE_ACTIVE_INTERVAL or FADE_IDLE_INTERVAL
            if driverElapsed < interval then return end
        end

        local stepElapsed = driverElapsed
        driverElapsed = 0
        local enabled = Enabled()
        local moving = enabled and IsMoving()
        local wanted = 1
        if moving and not IsBusy() and not IsHovered() then
            local percent = options.getOpacity ~= nil and tonumber(options.getOpacity()) or FADE_DEFAULT
            wanted = max(0, min(percent, 100)) / 100
        end

        if wanted ~= fadeAlpha then
            local alpha = fadeAlpha + (wanted - fadeAlpha) * min(1, stepElapsed * FADE_SPEED)
            if math.abs(wanted - alpha) < FADE_SNAP then alpha = wanted end
            fadeAlpha = alpha
            animating = fadeAlpha ~= wanted
            SetAlpha()
        else
            animating = false
            if (enabled or fadeAlpha < 1) and math.abs(target:GetAlpha() - baseAlpha * fadeAlpha) > FADE_SNAP then
                SetAlpha()
            end
        end
    end

    function fader:Reset()
        driverElapsed = FADE_IDLE_INTERVAL
        animating = false
        local faded = fadeAlpha < 1
        fadeAlpha = GetTarget()
        if Enabled() or faded then SetAlpha() end
    end

    function fader:OnShow()
        openX = nil
        hoverArmed = false
        self:Reset()
    end

    function fader:Debug(name)
        D4:INFO(format("%s fade enabled=%s moving=%s mouseOver=%s mouseLook=%s armed=%s busy=%s", name, tostring(Enabled()), tostring(IsMoving()), tostring(target:IsMouseOver()), tostring(IsMouseLook()), tostring(hoverArmed), tostring(IsBusy())))
        D4:INFO(format("%s fade target=%.2f fade=%.2f base=%.2f alpha=%.2f", name, GetTarget(), fadeAlpha, baseAlpha, target:GetAlpha()))
    end

    if options.hookSetAlpha then
        hooksecurefunc(target, "SetAlpha", function()
            if settingAlpha then return end
            if PlayerMovementFrameFader == nil then baseAlpha = target:GetAlpha() end
            if Enabled() or fadeAlpha < 1 then SetAlpha() end
        end)
    end

    target:HookScript("OnShow", function() fader:OnShow() end)
    local driver = CreateFrame("FRAME", nil, target)
    driver:SetScript("OnUpdate", OnUpdate)
    D4:RegisterEvent(driver, "PLAYER_STARTED_MOVING")
    D4:RegisterEvent(driver, "PLAYER_STOPPED_MOVING")
    driver:SetScript("OnEvent", function()
        driverElapsed = FADE_IDLE_INTERVAL
    end)

    return fader
end
