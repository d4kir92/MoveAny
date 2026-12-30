local _, D4 = ...
local deg, atan2 = math.deg, math.atan2
local rad, cos, sin, sqrt, max, min = math.rad, math.cos, math.sin, math.sqrt, math.max, math.min
local floor, ceil = math.floor, math.ceil
local MM_VERSION = 2
local mmRegistry = _G["D4MinimapRegistry"]
if type(mmRegistry) ~= "table" then
    mmRegistry = {
        version = 0,
        pos = {},
        buttons = {},
        isMouseDown = {},
        hoverButtons = {},
        initButtons = {},
        insideMinimap = false,
        minimapHooked = false,
        ltpScheduled = false,
        bagEvents = nil,
        tooltip = nil,
        mmShapes = {
            ["ROUND"] = {true, true, true, true},
            ["SQUARE"] = {false, false, false, false},
            ["CORNER-TOPLEFT"] = {false, false, false, true},
            ["CORNER-TOPRIGHT"] = {false, false, true, false},
            ["CORNER-BOTTOMLEFT"] = {false, true, false, false},
            ["CORNER-BOTTOMRIGHT"] = {true, false, false, false},
            ["SIDE-LEFT"] = {false, true, false, true},
            ["SIDE-RIGHT"] = {true, false, true, false},
            ["SIDE-TOP"] = {false, false, true, true},
            ["SIDE-BOTTOM"] = {true, true, false, false},
            ["TRICORNER-TOPLEFT"] = {false, true, true, true},
            ["TRICORNER-TOPRIGHT"] = {true, false, true, true},
            ["TRICORNER-BOTTOMLEFT"] = {true, true, false, true},
            ["TRICORNER-BOTTOMRIGHT"] = {true, true, true, false},
        },
    }

    _G["D4MinimapRegistry"] = mmRegistry
end

mmRegistry.pos = mmRegistry.pos or {}
mmRegistry.buttons = mmRegistry.buttons or {}
mmRegistry.isMouseDown = mmRegistry.isMouseDown or {}
mmRegistry.hoverButtons = mmRegistry.hoverButtons or {}
mmRegistry.initButtons = mmRegistry.initButtons or {}
local d4_isMouseDown = mmRegistry.isMouseDown
local mmShapes = mmRegistry.mmShapes
local pos = mmRegistry.pos

local function GetSharedTooltip()
    if mmRegistry.tooltip == nil then
        mmRegistry.tooltip = CreateFrame("GameTooltip", "D4LibMinimapButtonTooltip", UIParent, "GameTooltipTemplate")
    end

    return mmRegistry.tooltip
end

local function EnsureMinimapHoverHooks()
    if mmRegistry.minimapHooked or Minimap == nil or Minimap.HookScript == nil then return end
    mmRegistry.minimapHooked = true
    Minimap:HookScript("OnEnter", function()
        mmRegistry.insideMinimap = true
        for btn in pairs(mmRegistry.hoverButtons) do
            if btn.D4Think then btn.D4Think() end
        end
    end)

    Minimap:HookScript("OnLeave", function()
        mmRegistry.insideMinimap = false
        for btn in pairs(mmRegistry.hoverButtons) do
            if btn.D4Think then btn.D4Think() end
        end
    end)
end

local BTNPREFIX = "MinimapButton_D4Lib_LibDBIcon_"
local ALWAYSSHOWKEY = "D4MMBTNALWAYSSHOW"

local function AddRegisteredButton(list, seen, child, skip)
    if type(child) ~= "table" or child == skip or seen[child] then return end
    if child.IsForbidden ~= nil and child:IsForbidden() then return end
    if D4:GetParent(child) ~= Minimap then return end
    local nam = D4:GetName(child)
    if nam and string.find(nam, BTNPREFIX, 1, true) == 1 then
        seen[child] = true
        tinsert(list, child)
    end
end

local function CollectD4Buttons(skip)
    local list = {}
    if Minimap == nil then return list end
    local seen = {}
    for child in pairs(mmRegistry.buttons) do
        AddRegisteredButton(list, seen, child, skip)
    end

    for child in pairs(mmRegistry.pos) do
        AddRegisteredButton(list, seen, child, skip)
    end

    for child in pairs(mmRegistry.hoverButtons) do
        AddRegisteredButton(list, seen, child, skip)
    end

    for child in pairs(mmRegistry.initButtons) do
        AddRegisteredButton(list, seen, child, skip)
    end

    return list
end

local function ForceShowD4Buttons(list)
    if list == nil then return end
    for _, child in ipairs(list) do
        if child.fadeOut then child.fadeOut:Stop() end
        if child.fadeIn then child.fadeIn:Stop() end
        child:SetAlpha(1)
    end
end

local function IsOnMinimap(btn)
    if D4:GetParent(btn) ~= Minimap then return false end
    local _, relativeTo = btn:GetPoint(1)

    return relativeTo == nil or relativeTo == Minimap
end

local function ReleaseD4Buttons(list)
    if list == nil then return end
    for _, child in ipairs(list) do
        if child.D4Think then child.D4Think(true) end
    end
end

local function RefreshD4Buttons()
    for _, child in ipairs(CollectD4Buttons()) do
        if child.D4Think then child.D4Think(true) end
    end
end

local function ToggleAutoHide(btn)
    local enableAutoHide = btn.db[ALWAYSSHOWKEY] ~= false
    btn.db[ALWAYSSHOWKEY] = not enableAutoHide
    if D4.SetSharedSetting then D4:SetSharedSetting(ALWAYSSHOWKEY, not enableAutoHide) end
    RefreshD4Buttons()
    if enableAutoHide then
        D4:MSG(D4:Trans("LID_MMBTNAUTOHIDEON"))
    else
        D4:MSG(D4:Trans("LID_MMBTNAUTOHIDEOFF"))
    end
end

local BAGNAME = "LeaPlusGlobalMinimapCombinedButtonFrame"
local BAGCELL_DEFAULT = 32
local BAGPAD_DEFAULT = 6
local BAGCELL_LEGACY = 30
local bagResizing = false
local function GetButtonBag()
    return _G[BAGNAME]
end

local function HasBagBackdrop(bag)
    return bag ~= nil and bag.GetBackdrop ~= nil and bag:GetBackdrop() ~= nil
end

local function IsExcludedByLeatrix(btn)
    local db = _G["LeaPlusDB"]
    if type(db) ~= "table" then return false end
    local nam = D4:GetName(btn)
    if nam == nil then return false end
    local lowerNam = strlower(nam)
    local short = strlower(string.sub(nam, #BTNPREFIX + 1))
    if short == "" then return false end
    local keep = db["MiniKeepButtons"]
    if type(keep) == "table" then
        if keep[short] or keep[lowerNam] then return true end
        for token, value in pairs(keep) do
            if value == "old" and string.find(strlower(token), short, 1, true) ~= nil then return true end
        end
    end

    if type(db["MiniExcludeList"]) == "string" and string.find(strlower(db["MiniExcludeList"]), short, 1, true) ~= nil then return true end

    return false
end

local function MinCoordStep(values)
    if #values < 2 then return nil end
    table.sort(values)
    local step = nil
    for i = 2, #values do
        local d = values[i] - values[i - 1]
        if d >= 20 and (step == nil or d < step) then step = d end
    end

    return step
end

local function LayoutButtonBag()
    local bag = GetButtonBag()
    if bag == nil or not bag:IsShown() then return end
    local own = {}
    local otherPos = {}
    local xs = {}
    local ys = {}
    local minX, minY = nil, nil
    D4:ForeachChildren(
        bag,
        function(child)
            local nam = D4:GetName(child)
            if nam and string.find(nam, BTNPREFIX, 1, true) == 1 and not child.d4RegisteredDBIcon then
                if child:IsShown() then tinsert(own, child) end
            elseif child:IsShown() then
                for i = 1, child:GetNumPoints() do
                    local point, relativeTo, _, x, y = child:GetPoint(i)
                    if point == "TOPLEFT" and relativeTo == bag and type(x) == "number" and type(y) == "number" then
                        local ay = -y
                        tinsert(otherPos, {
                            x = x,
                            y = ay,
                        })

                        tinsert(xs, x)
                        tinsert(ys, ay)
                        if minX == nil or x < minX then minX = x end
                        if minY == nil or ay < minY then minY = ay end
                        break
                    end
                end
            end
        end,
        "[D4] LayoutButtonBag"
    )

    if #own == 0 then return end
    local hasBackdrop = HasBagBackdrop(bag)
    local pad
    if minX ~= nil and minY ~= nil then
        pad = max(0, floor(min(minX, minY) + 0.5))
    else
        pad = hasBackdrop and BAGPAD_DEFAULT or 0
    end

    local stepX = MinCoordStep(xs)
    local stepY = MinCoordStep(ys)
    local cell
    if stepX ~= nil and stepY ~= nil then
        cell = floor(min(stepX, stepY) + 0.5)
    elseif stepX ~= nil or stepY ~= nil then
        cell = floor((stepX or stepY) + 0.5)
    elseif pad > 0 or hasBackdrop then
        cell = BAGCELL_DEFAULT
    else
        cell = BAGCELL_LEGACY
    end

    local occupied = {}
    local otherCols = 0
    local otherRows = 0
    for _, p in ipairs(otherPos) do
        local col = max(0, floor((p.x - pad) / cell + 0.5))
        local row = max(0, floor((p.y - pad) / cell + 0.5))
        occupied[row * 1000 + col] = true
        otherCols = max(otherCols, col + 1)
        otherRows = max(otherRows, row + 1)
    end

    local sortNames = {}
    for _, child in ipairs(own) do
        sortNames[child] = strlower(D4:GetName(child) or "")
    end

    table.sort(own, function(a, b) return sortNames[a] < sortNames[b] end)
    local total = #otherPos + #own
    local perRow = max(otherCols, min(10, ceil(total / 4)))
    local cols = otherCols
    local rows = otherRows
    local slot = 0
    local btnLevel = (bag.GetFrameLevel and bag:GetFrameLevel() or 4) + 1
    for _, child in ipairs(own) do
        local row, col
        repeat
            row, col = floor(slot / perRow), slot % perRow
            slot = slot + 1
        until not occupied[row * 1000 + col]
        child:SetScale(1)
        child:SetFrameLevel(btnLevel)
        child:ClearAllPoints()
        child:SetPoint("TOPLEFT", bag, "TOPLEFT", pad + col * cell, -(pad + row * cell))
        if child.d4BagBg then
            if hasBackdrop then
                child.d4BagBg:Hide()
            else
                child.d4BagBg:SetSize(cell, cell)
                child.d4BagBg:Show()
            end
        end

        cols = max(cols, col + 1)
        rows = max(rows, row + 1)
    end

    if #otherPos == 0 and bag.GetRegions then
        for _, region in ipairs({bag:GetRegions()}) do
            if region.GetObjectType and region:GetObjectType() == "FontString" then region:Hide() end
        end
    end

    bagResizing = true
    bag:SetSize(cols * cell + pad * 2, rows * cell + pad * 2)
    bagResizing = false
end

local hookedButtonBags = setmetatable({}, {__mode = "k"})
local function MoveToButtonBag(btn, skipLayout)
    local bag = GetButtonBag()
    if bag == nil or btn.d4NoBag or D4:GetParent(btn) == bag or IsExcludedByLeatrix(btn) then return false end
    if not hookedButtonBags[bag] then
        hookedButtonBags[bag] = true
        bag:HookScript("OnShow", function() D4:After(0, LayoutButtonBag, "[D4] ButtonBagLayout") end)
        hooksecurefunc(bag, "SetHeight", function()
            if not bagResizing then LayoutButtonBag() end
        end)
    end

    btn:SetParent(bag)
    btn:SetFrameLevel((bag.GetFrameLevel and bag:GetFrameLevel() or 4) + 1)
    if HasBagBackdrop(bag) then
        if btn.d4BagBg then btn.d4BagBg:Hide() end
    elseif btn.d4BagBg == nil then
        btn.d4BagBg = btn:CreateTexture(nil, "BACKGROUND", nil, -1)
        btn.d4BagBg:SetTexture("Interface\\ChatFrame\\ChatFrameBackground")
        btn.d4BagBg:SetPoint("CENTER")
        btn.d4BagBg:SetSize(BAGCELL_LEGACY, BAGCELL_LEGACY)
        btn.d4BagBg:SetVertexColor(0, 0, 0, 0.5)
    end

    if not skipLayout then LayoutButtonBag() end

    return true
end

local function IgnoreInButtonBags(btn)
    local ignore = _G["MBB_Ignore"]
    local nam = D4:GetName(btn)
    if not btn.d4NoBag or btn.d4MBBIgnored or type(ignore) ~= "table" or nam == nil then return end
    btn.d4MBBIgnored = true
    tinsert(ignore, "^" .. (string.gsub(nam, "%p", "%%%0")) .. "$")
end

local function RegisterWithDBIcon(btn)
    if btn == nil or btn.d4NoBag or btn.d4RegisteredDBIcon or btn.d4Name == nil then return false end
    local dbIcon = LibStub and LibStub("LibDBIcon-1.0", true)
    if type(dbIcon) ~= "table" or type(dbIcon.objects) ~= "table" then return false end
    if dbIcon.objects[btn.d4Name] ~= nil then return false end
    if btn.fadeOut == nil then btn.fadeOut = btn:CreateAnimationGroup() end
    btn.d4RegisteredDBIcon = true
    dbIcon.objects[btn.d4Name] = btn
    if dbIcon.callbacks and dbIcon.callbacks.Fire then dbIcon.callbacks:Fire("LibDBIcon_IconCreated", btn, btn.d4Name) end

    return true
end

local function UpdateButtonBags(btn, skipLayout)
    IgnoreInButtonBags(btn)
    if not RegisterWithDBIcon(btn) then return MoveToButtonBag(btn, skipLayout) end

    return false
end
function D4:UpdatePosition(button, position, parent)
    if parent == nil and GetButtonBag() ~= nil and D4:GetParent(button) == GetButtonBag() then return false end
    if InCombatLockdown() and button:IsProtected() then
        D4:After(0.1, function() D4:UpdatePosition(button, position, parent) end, "UpdatePosition")
        return false
    end

    parent = parent or Minimap
    pos[button] = position or 225
    if parent == Minimap then
        button.ltp = true
        local dbIcon = LibStub and LibStub("LibDBIcon-1.0", true)
        if dbIcon and dbIcon.SetButtonToPosition then
            button:ClearAllPoints()
            dbIcon:SetButtonToPosition(button, pos[button])
            return true
        end
    end
    local angle = rad(pos[button])
    local x, y, q = cos(angle), sin(angle), 1
    if x < 0 then q = q + 1 end
    if y > 0 then q = q + 2 end
    local minimapShape = GetMinimapShape and GetMinimapShape() or "ROUND"
    local qt = mmShapes[minimapShape]
    local horizontalInset = parent == Minimap and 5 or button:GetWidth() * 0.3
    local verticalInset = parent == Minimap and 5 or button:GetHeight() * 0.3
    local w = Minimap:GetWidth() / 2 + horizontalInset
    local h = Minimap:GetHeight() / 2 + verticalInset
    w = w / button:GetScale()
    h = h / button:GetScale()
    if qt[q] then
        x, y = x * w, y * h
    else
        local drw = sqrt(2 * w ^ 2) - 10
        local drh = sqrt(2 * h ^ 2) - 10
        x = max(-w, min(x * drw, w))
        y = max(-h, min(y * drh, h))
    end

    button:ClearAllPoints()
    button:SetPoint("CENTER", parent, "CENTER", x, y)
    return true
end

function D4:GetMMBtn(name)
    return _G[name]
end

function D4:SetAddonCompartmentEnabled(name, enabled)
    local compartment = AddonCompartmentFrame
    local btn = self:GetMMBtn(BTNPREFIX .. name)
    local entry = btn and btn.d4CompartmentEntry
    if not compartment or not entry then return end

    local entries = compartment.registeredAddons
    if type(entries) == "table" then
        for index, registeredEntry in ipairs(entries) do
            if registeredEntry == entry then
                if not enabled and compartment.UpdateDisplay then
                    table.remove(entries, index)
                    compartment:UpdateDisplay()
                end

                return
            end
        end
    elseif btn.d4CompartmentRegistered then
        return
    end

    if enabled and compartment.RegisterAddon then
        compartment:RegisterAddon(entry)
        btn.d4CompartmentRegistered = true
    end
end

function D4:CreateMinimapButton(params)
    if params.icon == nil and params.atlas == nil then
        D4:MSG("[CreateMinimapButton] Missing Icon/Atlas")
        return
    end

    if params.name == nil then
        D4:MSG("[CreateMinimapButton] Missing Name")
        return
    end

    if params.dbtab == nil then
        D4:MSG("[CreateMinimapButton] Missing Database")
        return
    end

    params.sw = params.sw or 31
    params.sh = params.sh or 31
    if params.border == nil then params.border = true end
    params.dbtab[params.name] = params.dbtab[params.name] or {}
    _G["MinimapButton_D4Lib_LibDBIcon_" .. params.name] = CreateFrame("Button", "MinimapButton_D4Lib_LibDBIcon_" .. params.name, params.parent or Minimap)
    local btn = _G["MinimapButton_D4Lib_LibDBIcon_" .. params.name]
    mmRegistry.buttons[btn] = true
    btn:SetFrameLevel(501)
    btn.d4Name = params.name
    btn.d4border = params.border
    btn.d4NoBag = params.nobag == true or params.addoncomp == false
    local d4db = params.dbtab
    local btnState = {
        hide = false,
    }
    btn.d4db = d4db
    btn.db = setmetatable(btnState, {
        __index = d4db,
        __newindex = function(sel, key, value)
            if key == "hide" or key == "lock" then
                rawset(sel, key, value)
            else
                d4db[key] = value
            end
        end,
    })

    btn.db.minimapPos = btn.db.minimapPos or 0
    btn.minimapPos = btn.minimapPos or 0
    btn:SetHighlightTexture(136477)
    local sx = params.sw / 31
    local sy = params.sh / 31
    local modern = AddonCompartmentFrame ~= nil
    btn.background = btn:CreateTexture(nil, "BACKGROUND")
    btn.background:SetTexture(136467)
    if modern then
        btn.background:SetSize(24 * sx, 24 * sy)
        btn.background:SetPoint("CENTER", 0, 0)
    else
        btn.background:SetSize(20 * sx, 20 * sy)
        btn.background:SetPoint("TOPLEFT", 7 * sx, -5 * sy)
    end

    local atlasCoords = nil
    local iconTex = params.icon
    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    if params.icon ~= nil then
        btn.icon:SetTexture(params.icon)
    elseif params.atlas ~= nil and C_Texture and C_Texture.GetAtlasInfo then
        local info = C_Texture.GetAtlasInfo(params.atlas)
        if info ~= nil then
            iconTex = info.file
            atlasCoords = {info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord}
            btn.icon:SetTexture(info.file)
        end
    end

    btn.icon.UpdateCoord = function(tex)
        if btn.isMouseDown and btn.tooltip then btn.tooltip:Hide() end
        if atlasCoords then
            tex:SetTexCoord(atlasCoords[1], atlasCoords[2], atlasCoords[3], atlasCoords[4])
        elseif btn.isMouseDown then
            tex:SetTexCoord(0, 1, 0, 1)
        else
            tex:SetTexCoord(0.05, 0.95, 0.05, 0.95)
        end
    end

    btn.icon:UpdateCoord()

    if params.border == false then
        btn.icon:SetPoint("CENTER", 0, 0)
        btn.icon:SetSize(params.sw * 0.65, params.sh * 0.65)
    elseif modern then
        btn.icon:SetPoint("CENTER", 0, 0)
        btn.icon:SetSize(18 * sx, 18 * sy)
    else
        btn.icon:SetPoint("TOPLEFT", 7 * sx, -6 * sy)
        btn.icon:SetSize(17 * sx, 17 * sy)
    end

    btn:SetSize(params.sw, params.sh)
    if params.point ~= nil and params.parent ~= nil then
        btn.d4NoBag = true
        btn:SetPoint(unpack(params.point))
    else
        D4:UpdatePosition(btn, btn.db.minimapPos)
        btn:RegisterForClicks("AnyUp")
        btn:RegisterForDrag("LeftButton")
        btn:SetMovable(true)
        btn:SetScript("OnDragStart", function(sel)
            if not IsOnMinimap(sel) then return end
            d4_isMouseDown[sel] = true
            sel.d4Siblings = CollectD4Buttons(sel)
            ForceShowD4Buttons(sel.d4Siblings)
            if sel.D4Think then sel.D4Think(true) end
            sel:SetScript("OnUpdate", function(se)
                local mx, my = Minimap:GetCenter()
                local px, py = GetCursorPosition()
                local scale = Minimap:GetEffectiveScale()
                if not mx or not my or not scale or scale <= 0 then return end
                px, py = px / scale, py / scale
                local posi = 0
                if se.db then
                    posi = deg(atan2(py - my, px - mx)) % 360
                    se.db.minimapPos = posi
                else
                    posi = deg(atan2(py - my, px - mx)) % 360
                    se.minimapPos = posi
                end

                D4:UpdatePosition(se, posi)
                ForceShowD4Buttons(se.d4Siblings)
            end)

            sel.tooltip:Hide()
        end)

        btn:SetScript("OnDragStop", function(sel)
            sel:SetScript("OnUpdate", nil)
            d4_isMouseDown[sel] = false
            ReleaseD4Buttons(sel.d4Siblings)
            sel.d4Siblings = nil
            if sel.D4Think then sel.D4Think(true) end
        end)
    end

    btn.overlay = btn:CreateTexture(nil, "OVERLAY")
    btn.border = btn.overlay
    btn.overlay:SetTexture(136430)
    btn.overlay:SetPoint("TOPLEFT", 0, 0)
    if modern then
        btn.overlay:SetSize(50 * sx, 50 * sy)
    else
        btn.overlay:SetSize(53 * sx, 53 * sy)
    end

    if params.border == false then
        btn.overlay:Hide()
        btn.background:Hide()
    end

    local function handleClick(sel, btnName)
        if d4_isMouseDown[sel] then return end
        if btnName == "MiddleButton" and IsShiftKeyDown() and sel.D4Think then
            ToggleAutoHide(sel)
        elseif btnName == "LeftButton" and IsShiftKeyDown() and params.funcSL then
            params:funcSL()
        elseif btnName == "RightButton" and IsShiftKeyDown() and params.funcSR then
            params:funcSR()
        elseif btnName == "LeftButton" and params.funcL then
            params:funcL()
        elseif btnName == "RightButton" and params.funcR then
            params:funcR()
        elseif btnName == "MiddleButton" and params.funcM then
            params:funcM()
        end
    end

    btn:SetScript("OnClick", handleClick)
    btn.tooltip = GetSharedTooltip()
    local function handleEnter(sel)
        local tooltip = GetSharedTooltip()
        btn.tooltip = tooltip
        tooltip:SetOwner(sel, "ANCHOR_RIGHT")
        if params.vTT then
            for i, v in pairs(params.vTT) do
                tooltip:AddDoubleLine(v[1], v[2])
            end
        end

        if params.vTTUpdate then params:vTTUpdate(tooltip) end
        if btn.D4Think and IsOnMinimap(btn) then tooltip:AddDoubleLine(D4:Trans("LID_SHIFTMIDDLECLICK"), D4:Trans("LID_MMBTNAUTOHIDE")) end
        tooltip:Show()
    end

    local function handleLeave(sel)
        local tooltip = GetSharedTooltip()
        if tooltip.IsOwned == nil or tooltip:IsOwned(sel) then tooltip:Hide() end
    end

    btn:SetScript("OnEnter", handleEnter)
    btn:SetScript("OnLeave", handleLeave)
    btn.dataObject = {
        type = "launcher",
        label = params.label or params.name,
        icon = iconTex,
        iconCoords = atlasCoords,
        OnClick = handleClick,
        OnEnter = handleEnter,
        OnLeave = handleLeave,
    }
    if AddonCompartmentFrame and (params.addoncomp == nil or params.addoncomp == true) then
        btn.d4CompartmentEntry = {
            text = params.label or params.name,
            icon = params.icon,
            registerForAnyClick = true,
            notCheckable = true,
            func = function(button, menuInputData, menu)
                local btnName = menuInputData.buttonName
                if btnName == "LeftButton" and IsShiftKeyDown() and params.funcSL then
                    params:funcSL()
                elseif btnName == "RightButton" and IsShiftKeyDown() and params.funcSR then
                    params:funcSR()
                elseif btnName == "MiddleButton" and IsShiftKeyDown() and params.funcSM then
                    params:funcSM()
                elseif btnName == "LeftButton" and params.funcL then
                    params:funcL()
                elseif btnName == "RightButton" and params.funcR then
                    params:funcR()
                elseif btnName == "MiddleButton" and params.funcM then
                    params:funcM()
                end
            end,
            funcOnEnter = function(button)
                MenuUtil.ShowTooltip(button, function(tooltip)
                    if not tooltip or not tooltip.AddLine then return end
                    for i, v in pairs(params.vTT) do
                        tooltip:AddDoubleLine(v[1], v[2])
                    end
                end)
            end,
            funcOnLeave = function(button) MenuUtil.HideTooltip(button) end,
        }
        local compEnabled = params.addoncompEnabled
        if compEnabled == nil and type(params.dbtab) == "table" and params.dbtab["ADDONCOMPARTMENT"] ~= nil then
            compEnabled = params.dbtab["ADDONCOMPARTMENT"] ~= false
        end
        D4:SetAddonCompartmentEnabled(params.name, compEnabled ~= false)
    end

    if not params.noalpha then
        btn.fadeOut = btn:CreateAnimationGroup()
        local animOut = btn.fadeOut:CreateAnimation("Alpha")
        animOut:SetOrder(1)
        animOut:SetDuration(0.1)
        if animOut.SetFromAlpha then animOut:SetFromAlpha(1) end
        if animOut.SetToAlpha then animOut:SetToAlpha(0) end
        animOut:SetStartDelay(0.1)
        if btn.fadeOut and btn.fadeOut.SetToFinalAlpha then btn.fadeOut:SetToFinalAlpha(true) end
        btn.fadeIn = btn:CreateAnimationGroup()
        local animIn = btn.fadeIn:CreateAnimation("Alpha")
        animIn:SetOrder(1)
        animIn:SetDuration(0.1)
        if animIn.SetFromAlpha then animIn:SetFromAlpha(0) end
        if animIn.SetToAlpha then animIn:SetToAlpha(1) end
        animIn:SetStartDelay(0.1)
        if btn.fadeIn and btn.fadeIn.SetToFinalAlpha then btn.fadeIn:SetToFinalAlpha(true) end
        local insideBtn = false
        local oldState = false
        local function BtnThink(force)
            if btn.showOnMouseover then return end
            local onMinimap = IsOnMinimap(btn)
            local leatrix = LeaPlusDB
            local hideWithLeatrix = leatrix and leatrix["MinimapModder"] == "On"
                and leatrix["MinimapButtonBag"] == "Off" and leatrix["HideMiniAddonButtons"] == "On"
                and not IsExcludedByLeatrix(btn)
            local alwaysShow = btn.db[ALWAYSSHOWKEY] ~= false and not hideWithLeatrix
            local shouldShow = not onMinimap or alwaysShow or insideBtn or mmRegistry.insideMinimap or d4_isMouseDown[btn] == true
            if force then oldState = nil end
            if oldState ~= shouldShow then
                oldState = shouldShow
                if not shouldShow then
                    btn.fadeIn:Stop()
                    animOut:SetStartDelay(hideWithLeatrix and 1 or 0.1)
                    animOut:SetDuration(hideWithLeatrix and 0.2 or 0.1)
                    btn.fadeOut:Play()
                elseif onMinimap then
                    btn.fadeOut:Stop()
                    btn.fadeIn:Play()
                    btn:SetAlpha(1)
                else
                    btn.fadeOut:Stop()
                    btn.fadeIn:Stop()
                    btn:SetAlpha(1)
                end
            end
        end

        btn.D4Think = BtnThink
        mmRegistry.hoverButtons[btn] = true
        mmRegistry.initButtons[btn] = true
        EnsureMinimapHoverHooks()
        hooksecurefunc(btn, "SetParent", function() BtnThink() end)
        hooksecurefunc(btn, "SetPoint", function() BtnThink() end)
        btn:HookScript("OnEnter", function()
            insideBtn = true
            BtnThink()
        end)

        btn:HookScript("OnLeave", function()
            insideBtn = false
            BtnThink()
        end)

        if mmRegistry.ltpDone then
            BtnThink(true)
        end
        if D4.RegisterSharedSettings then
            D4:RegisterSharedSettings({
                ["keys"] = {ALWAYSSHOWKEY},
                ["getDB"] = function() return btn.d4db or btn.db end,
                ["get"] = function(key) return btn.db[key] end,
                ["set"] = function(key, value) btn.db[key] = value end,
                ["onChange"] = function() BtnThink(true) end,
            })
        end
    end

    if params.dbkey and params.dbkey ~= "" then
        if D4.IsEnabled then
            if D4:IsEnabled(params.dbkey, D4:GetWoWBuild() ~= "RETAIL") then
                D4:ShowMMBtn(params.name)
            else
                D4:HideMMBtn(params.name)
            end
        else
            if D4:GV(params.dbtab, params.dbkey, D4:GetWoWBuild() ~= "RETAIL") then
                D4:ShowMMBtn(params.name)
            else
                D4:HideMMBtn(params.name)
            end
        end
    elseif params.dbkey == nil then
        D4:MSG("Missing dbkey in CreateMinimapButton", params.name, params.dbkey)
    end

    UpdateButtonBags(btn)
    return btn
end

function D4:ShowMMBtn(name)
    if name == nil then
        D4:MSG("[ShowMMBtn] Missing Name")
        return
    end

    local btn = D4:GetMMBtn("MinimapButton_D4Lib_LibDBIcon_" .. name)
    if btn then
        if btn.db then btn.db.hide = false end
        if btn.d4RegisteredDBIcon and GetButtonBag() ~= nil and not GetButtonBag():IsShown() and not IsExcludedByLeatrix(btn) then
            btn:Hide()
        else
            btn:Show()
            if not btn.d4RegisteredDBIcon then LayoutButtonBag() end
        end

        if D4.UI ~= nil and D4.UI.windows ~= nil then
            for win in pairs(D4.UI.windows) do
                if win.SyncMMBtn then win:SyncMMBtn(name, true) end
            end
        end
    else
        D4:MSG("[ShowMMBtn] Missing Button", name)
    end
end

function D4:HideMMBtn(name)
    if name == nil then
        D4:MSG("[HideMMBtn] Missing Name")
        return
    end

    local btn = D4:GetMMBtn("MinimapButton_D4Lib_LibDBIcon_" .. name)
    if btn then
        if btn.db then btn.db.hide = true end
        btn:Hide()
        if not btn.d4RegisteredDBIcon then LayoutButtonBag() end
        if D4.UI ~= nil and D4.UI.windows ~= nil then
            for win in pairs(D4.UI.windows) do
                if win.SyncMMBtn then win:SyncMMBtn(name, false) end
            end
        end
    else
        D4:MSG("[HideMMBtn] Missing Button", name)
    end
end

function D4:UpdateLTP()
    if not LeaPlusDB or LeaPlusDB["MinimapModder"] ~= "On" then return end
    for button, position in pairs(pos) do
        if IsOnMinimap(button) then D4:UpdatePosition(button, position) end
    end
end

if not mmRegistry.ltpScheduled then
    mmRegistry.ltpScheduled = true
    D4:After(4, function()
        mmRegistry.ltpDone = true
        D4:UpdateLTP()
        for btn in pairs(mmRegistry.initButtons) do
            if btn.D4Think then btn.D4Think(true) end
        end

        wipe(mmRegistry.initButtons)
    end, "UpdateLTP")
end

if mmRegistry.bagEvents == nil then
    local bagEvents = CreateFrame("Frame")
    mmRegistry.bagEvents = bagEvents
    bagEvents:RegisterEvent("PLAYER_LOGIN")
    bagEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
end

if (mmRegistry.version or 0) < MM_VERSION then
    mmRegistry.version = MM_VERSION
    mmRegistry.bagEvents:SetScript("OnEvent", function(sel, event)
        sel:UnregisterEvent(event)
        local movedAny = false
        for _, child in ipairs(CollectD4Buttons()) do
            if UpdateButtonBags(child, true) then movedAny = true end
        end

        if movedAny then LayoutButtonBag() end
    end)
end
