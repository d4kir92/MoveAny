local _, MoveAny = ...
local buffsDelay = 0.1
local weakMeta = {__mode = "k"}
local ma_bb_set_scale = setmetatable({}, weakMeta)
local gridBusy = setmetatable({}, weakMeta)
local gridHooked = setmetatable({}, weakMeta)
local gridInfo = setmetatable({}, weakMeta)
local GRID_ANCHORS = {
    [0] = "AUTO",
    [3] = "TOPLEFT",
    [4] = "TOPRIGHT",
    [5] = "LEFT",
    [6] = "RIGHT",
    [8] = "BOTTOMLEFT",
    [9] = "BOTTOMRIGHT",
}

function MoveAny:GetAuraGridAnchors()
    return GRID_ANCHORS
end

function MoveAny:HasAuraGrid(ele)
    return ele == "BuffFrame" or ele == "DebuffFrame"
end

local function IsAuraGridEnabled(ele)
    if ele == "BuffFrame" then return MoveAny:IsEnabled("BUFFS", false) end
    if ele == "DebuffFrame" then return MoveAny:IsEnabled("DEBUFFS", false) end

    return false
end

local function NormalizeAutoAnchor(p1)
    if p1 == "TOPLEFT" or p1 == "LEFT" then
        return "TOPLEFT"
    elseif p1 == "BOTTOMLEFT" then
        return "BOTTOMLEFT"
    elseif p1 == "BOTTOMRIGHT" or p1 == "BOTTOM" then
        return "BOTTOMRIGHT"
    end

    return "TOPRIGHT"
end

local function ReadAutoAnchorFromRect(root, main)
    local rx, ry = root:GetCenter()
    local rs = root:GetEffectiveScale()
    local mx, my = main:GetCenter()
    local ms = main:GetEffectiveScale()
    if type(rx) ~= "number" or type(ry) ~= "number" or type(rs) ~= "number" then return nil end
    if type(mx) ~= "number" or type(my) ~= "number" or type(ms) ~= "number" then return nil end
    if MoveAny.CanAccessValues and not MoveAny:CanAccessValues(rx, ry, rs, mx, my, ms) then return nil end
    if rs <= 0 or ms <= 0 then return nil end
    local v = (ry * rs >= my * ms) and "TOP" or "BOTTOM"
    local h = (rx * rs >= mx * ms) and "RIGHT" or "LEFT"

    return v .. h
end

local function ResolveAutoAnchorFromRect(root)
    if root == nil or root.GetCenter == nil or root.GetEffectiveScale == nil then return nil end
    local main = MoveAny:GetMainPanel()
    if main == nil or main.GetCenter == nil or main.GetEffectiveScale == nil then return nil end
    local ok, anchor = pcall(ReadAutoAnchorFromRect, root, main)
    if ok and type(anchor) == "string" then return anchor end

    return nil
end

local function ResolveGridAnchor(ele, root, value)
    local point = GRID_ANCHORS[value]
    if point and point ~= "AUTO" then return point end
    local rectAnchor = ResolveAutoAnchorFromRect(root)
    if rectAnchor then return rectAnchor end
    local p1 = MoveAny:GetElePoint(ele)
    if type(p1) == "string" and p1 ~= "" then return NormalizeAutoAnchor(p1) end
    if root and root.GetPoint then
        local ok, rp1 = pcall(root.GetPoint, root)
        if ok and type(rp1) == "string" and rp1 ~= "" then return NormalizeAutoAnchor(rp1) end
    end

    return "TOPRIGHT"
end

local function GridOrder(btn, walkIndex)
    local name = MoveAny:GetName(btn)
    if name then
        local num = tonumber(string.match(name, "(%d+)$"))
        if num then return num end
    end

    return walkIndex
end

local function ReadSafeSize(frame)
    local a, b = frame:GetSize()
    if type(a) ~= "number" or type(b) ~= "number" then return nil end
    if a < 1 then return nil end
    if b < 1 then b = a end

    return a, b
end

local function SafeSize(frame)
    if frame == nil or frame.GetSize == nil then return nil end
    local ok, w, h = pcall(ReadSafeSize, frame)
    if ok and type(w) == "number" then return w, h end

    return nil
end

local function IsTallIconTexture(icon)
    return icon:GetObjectType() == "Texture" and icon:GetHeight() > 1
end

local function AuraIconRegion(btn)
    if btn == nil then return nil end
    local icon = btn.Icon or btn.icon
    if icon == nil then
        local name = MoveAny:GetName(btn)
        if name and name ~= "" then icon = _G[name .. "Icon"] end
    end

    if icon and icon.GetObjectType and icon.GetHeight then
        local ok, tall = pcall(IsTallIconTexture, icon)
        if ok and tall == true then return icon end
    end

    return nil
end

local function ReadIconTextureId(icon)
    local id = icon:GetTexture()
    if type(id) ~= "number" then return nil end
    if MoveAny.CanAccessValue and not MoveAny:CanAccessValue(id) then return nil end

    return id
end

function MoveAny:GetAuraIconTexture(btn)
    if btn == nil then return nil end
    local icon = btn.Icon or btn.icon
    if icon == nil then
        local name = MoveAny:GetName(btn)
        if name and name ~= "" then icon = _G[name .. "Icon"] end
    end

    if icon == nil or icon.GetTexture == nil then return nil end
    local ok, tex = pcall(ReadIconTextureId, icon)
    if ok and type(tex) == "number" then return tex end

    return false
end

local function ReadAuraIconInsets(btn, icon)
    local bl, br, bt, bb = btn:GetLeft(), btn:GetRight(), btn:GetTop(), btn:GetBottom()
    local il, ir, it, ib = icon:GetLeft(), icon:GetRight(), icon:GetTop(), icon:GetBottom()
    if type(bl) ~= "number" or type(br) ~= "number" or type(bt) ~= "number" or type(bb) ~= "number" then return nil end
    if type(il) ~= "number" or type(ir) ~= "number" or type(it) ~= "number" or type(ib) ~= "number" then return nil end

    return math.max(0, il - bl), math.max(0, br - ir), math.max(0, bt - it), math.max(0, ib - bb)
end

local function AuraIconInsets(btn)
    local icon = AuraIconRegion(btn)
    if icon == nil then return 0, 0, 0, 0 end
    local ok, left, right, top, bottom = pcall(ReadAuraIconInsets, btn, icon)
    if ok and type(left) == "number" then return left, right, top, bottom end

    return 0, 0, 0, 0
end

local function IsGridBtnAtPoint(btn, anchor, root, x, y, tol)
    local cp1, cp2, cp3, cp4, cp5 = btn:GetPoint()
    if cp1 ~= anchor or cp2 ~= root or cp3 ~= anchor then return false end
    if type(cp4) ~= "number" or type(cp5) ~= "number" then return false end
    return math.abs(cp4 - x) <= tol and math.abs(cp5 - y) <= tol
end

local function SetGridBtnPoint(btn, anchor, root, x, y)
    btn:ClearAllPoints()
    btn:SetPoint(anchor, root, anchor, x, y)
end

local firstPlace = setmetatable({}, weakMeta)
local function ApplyAuraGrid(btn)
    if btn == nil or gridBusy[btn] then return false end
    local info = gridInfo[btn]
    if info == nil or not IsAuraGridEnabled(info.ele) then return false end
    if btn.IsProtected and InCombatLockdown() and btn:IsProtected() then return false end

    local limit = MoveAny:GetEleOptionFast(info.ele, info.prefix .. "LIMIT", 10)
    if type(limit) ~= "number" or limit < 1 then limit = 1 end
    local spacingX = MoveAny:GetEleOptionFast(info.ele, info.prefix .. "SPACINGX", 4)
    local spacingY = MoveAny:GetEleOptionFast(info.ele, info.prefix .. "SPACINGY", 10)
    if type(spacingX) ~= "number" then spacingX = 4 end
    if type(spacingY) ~= "number" then spacingY = 10 end
    local sw, sh = SafeSize(btn)
    if sw == nil then return false end
    local anchor = ResolveGridAnchor(info.ele, info.root, MoveAny:GetEleOptionFast(info.ele, info.prefix .. "ANCHOR", 0))
    local unit = MoveAny:GetPixelUnit(btn)
    local row = math.floor((info.index - 1) / limit)
    local col = (info.index - 1) % limit
    local x = col * MoveAny:PixelSnap(sw + spacingX, unit)
    local y = row * MoveAny:PixelSnap(sh + spacingY, unit)
    if string.find(anchor, "RIGHT", 1, true) then x = -x end
    if not string.find(anchor, "BOTTOM", 1, true) then y = -y end
    local inLeft, inRight, inTop, inBottom = AuraIconInsets(btn)
    if string.find(anchor, "LEFT", 1, true) then
        x = x - inLeft
    elseif string.find(anchor, "RIGHT", 1, true) then
        x = x + inRight
    else
        x = x + (inRight - inLeft) / 2
    end

    if string.find(anchor, "TOP", 1, true) then
        y = y + inTop
    elseif string.find(anchor, "BOTTOM", 1, true) then
        y = y - inBottom
    else
        y = y - (inBottom - inTop) / 2
    end

    x = MoveAny:PixelSnap(x, unit)
    y = MoveAny:PixelSnap(y, unit)
    local alignX, alignY = MoveAny:GetPixelAlignOffset(btn, info.root, anchor)
    x = x + alignX
    y = y + alignY

    if info.index == 1 then
        local place = firstPlace[btn]
        if place == nil then
            place = {}
            firstPlace[btn] = place
        end

        place.a, place.x, place.y = anchor, x, y
        place.w, place.h = sw, sh
        place.l, place.r, place.t, place.b = inLeft, inRight, inTop, inBottom
    end

    local tol = (unit or 1) * 0.05
    local okSame, same = pcall(IsGridBtnAtPoint, btn, anchor, info.root, x, y, tol)
    if okSame and same then return true end
    gridBusy[btn] = true
    local ok = pcall(SetGridBtnPoint, btn, anchor, info.root, x, y)
    gridBusy[btn] = false

    return ok
end

local function UsableAuraButton(btn)
    if btn == nil or type(btn) ~= "table" then return false end
    if btn.IsShown == nil or not btn:IsShown() then return false end
    if btn.SetPoint == nil or btn.GetSize == nil then return false end

    return true
end

local COLLAPSE_GAP = 2
local collapseBusy = setmetatable({}, weakMeta)
local collapseHooked = setmetatable({}, weakMeta)
local collapseInfo = setmetatable({}, weakMeta)
local function IsCollapseBtnAtPoint(cb, p1, root, p3, px, py)
    local cp1, cp2, cp3, cp4, cp5 = cb:GetPoint()
    if cp1 ~= p1 or cp2 ~= root or cp3 ~= p3 then return false end
    if type(cp4) ~= "number" or type(cp5) ~= "number" then return false end
    if MoveAny.CanAccessValues and not MoveAny:CanAccessValues(cp4, cp5) then return false end
    return math.abs(cp4 - px) <= 0.05 and math.abs(cp5 - py) <= 0.05
end

local function SetCollapseBtnPoint(cb, p1, root, p3, px, py)
    cb:ClearAllPoints()
    cb:SetPoint(p1, root, p3, px, py)
end

local function ApplyCollapseButton(cb)
    if cb == nil or collapseBusy[cb] then return false end
    local info = collapseInfo[cb]
    if info == nil or info.first == nil or not IsAuraGridEnabled(info.ele) then return false end
    if cb.IsProtected and InCombatLockdown() and cb:IsProtected() then return false end
    local place = firstPlace[info.first]
    if place == nil or info.root == nil then return false end
    local iconW = place.w - place.l - place.r
    local iconH = place.h - place.t - place.b
    local iconLeft = place.x - place.w / 2 + place.l
    if string.find(place.a, "LEFT", 1, true) then
        iconLeft = place.x + place.l
    elseif string.find(place.a, "RIGHT", 1, true) then
        iconLeft = place.x - place.r - iconW
    end

    local iconMid = place.y + (place.b - place.t) / 2
    if string.find(place.a, "TOP", 1, true) then
        iconMid = place.y - place.t - iconH / 2
    elseif string.find(place.a, "BOTTOM", 1, true) then
        iconMid = place.y + place.b + iconH / 2
    end

    local p1, px = "RIGHT", iconLeft - COLLAPSE_GAP
    if string.find(info.anchor, "RIGHT", 1, true) then p1, px = "LEFT", iconLeft + iconW + COLLAPSE_GAP end
    local okSame, same = pcall(IsCollapseBtnAtPoint, cb, p1, info.root, place.a, px, iconMid)
    if okSame and same then return true end
    collapseBusy[cb] = true
    local ok = pcall(SetCollapseBtnPoint, cb, p1, info.root, place.a, px, iconMid)
    collapseBusy[cb] = false

    return ok
end

MoveAny.lastAuraGrid = {}
local gridList = {}
local gridSeen = {}
local gridEntryPool = {}
local gridWalk = 0
local function CollectGridChild(child)
    if gridSeen[child] or not UsableAuraButton(child) then return end
    gridSeen[child] = true
    gridWalk = gridWalk + 1
    local entry = gridEntryPool[gridWalk]
    if entry == nil then
        entry = {}
        gridEntryPool[gridWalk] = entry
    end

    entry.btn = child
    entry.order = GridOrder(child, gridWalk)
    entry.walk = gridWalk
    gridList[gridWalk] = entry
end

local function SortGridEntries(a, b)
    if a.order ~= b.order then return a.order < b.order end
    return a.walk < b.walk
end

function MoveAny:LayoutAuraGrid(root, ele, prefix, globalPrefix)
    if root == nil or ele == nil then return 0 end
    local container = root.AuraContainer or root
    if container == nil or container.GetChildren == nil then return 0 end
    wipe(gridList)
    wipe(gridSeen)
    gridWalk = 0
    MoveAny:ForeachChildren(container, CollectGridChild, "MoveAny LayoutAuraGrid")
    if #gridList == 0 and globalPrefix then
        for i = 1, 40 do
            CollectGridChild(_G[globalPrefix .. i])
        end
    end

    table.sort(gridList, SortGridEntries)
    local now = GetTime()
    local gen = MoveAny.eleOptionGen or 0
    local anchor = ResolveGridAnchor(ele, root, MoveAny:GetEleOptionFast(ele, prefix .. "ANCHOR", 0))
    local last = MoveAny.lastAuraGrid[root]
    if last and last.stamp == now and last.gen == gen and last.anchor == anchor and last.n == #gridList then
        local same = true
        for i = 1, #gridList do
            if last[i] ~= gridList[i].btn then
                same = false
                break
            end
        end

        if same then return #gridList end
    end

    last = last or {}
    wipe(last)
    last.stamp = now
    last.gen = gen
    last.anchor = anchor
    last.n = #gridList
    for i = 1, #gridList do
        last[i] = gridList[i].btn
    end

    MoveAny.lastAuraGrid[root] = last
    for index = 1, #gridList do
        local btn = gridList[index].btn
        local info = gridInfo[btn]
        if info == nil then
            info = {}
            gridInfo[btn] = info
        end

        info.ele = ele
        info.prefix = prefix
        info.root = root
        info.index = index

        if gridHooked[btn] == nil then
            gridHooked[btn] = true
            _G.hooksecurefunc(btn, "SetPoint", function(sel) ApplyAuraGrid(sel) end)
        end

        if MoveAny.RegisterChildAlphaFrame then MoveAny:RegisterChildAlphaFrame(btn, root) end
        ApplyAuraGrid(btn)
    end

    for i = #gridList + 1, #gridEntryPool do
        gridEntryPool[i].btn = nil
    end

    local cb = root.CollapseAndExpandButton
    if cb and cb.SetPoint and gridList[1] then
        local cinfo = collapseInfo[cb]
        if cinfo == nil then
            cinfo = {}
            collapseInfo[cb] = cinfo
        end

        cinfo.ele = ele
        cinfo.first = gridList[1].btn
        cinfo.root = root
        cinfo.anchor = anchor

        if collapseHooked[cb] == nil then
            collapseHooked[cb] = true
            _G.hooksecurefunc(cb, "SetPoint", function(sel) ApplyCollapseButton(sel) end)
        end

        if MoveAny.RegisterChildAlphaFrame then MoveAny:RegisterChildAlphaFrame(cb, root) end
        ApplyCollapseButton(cb)
    end

    return #gridList
end

function MoveAny:RefreshAuraGrid(ele, force)
    if not MoveAny:HasAuraGrid(ele) or not IsAuraGridEnabled(ele) then return 0 end
    if ele == "BuffFrame" and BuffFrame then
        if force then MoveAny.lastAuraGrid[BuffFrame] = nil end

        return MoveAny:LayoutAuraGrid(BuffFrame, "BuffFrame", "MABUFF", "BuffButton")
    elseif ele == "DebuffFrame" and DebuffFrame then
        if force then MoveAny.lastAuraGrid[DebuffFrame] = nil end

        return MoveAny:LayoutAuraGrid(DebuffFrame, "DebuffFrame", "MADEBUFF", "DebuffButton")
    end

    return 0
end


local AURA_UPDATE_METHODS = {"UpdateAuras", "UpdateAuraPositions", "UpdateAuraFrames"}
local function IsAuraButtonAtPoint(sel, frame, posX, posY)
    local cp1, cp2, cp3, cp4, cp5 = sel:GetPoint()
    if cp1 ~= "CENTER" or cp2 ~= frame or cp3 ~= "CENTER" then return false end
    if type(cp4) ~= "number" or type(cp5) ~= "number" then return false end
    if MoveAny.CanAccessValues and not MoveAny:CanAccessValues(cp4, cp5) then return false end
    return math.abs(cp4 - posX) <= 0.05 and math.abs(cp5 - posY) <= 0.05
end

local function SetAuraButtonPoint(sel, frame, posX, posY)
    sel:ClearAllPoints()
    sel:SetPoint("CENTER", frame, "CENTER", posX, posY)
end

function MoveAny:CreateTargetFrameMoverSetup(unit, moverName, updateFunction, targetFrameName, configPrefix)
    return function()
        local frame = _G[moverName]
        local targetFrame = _G[targetFrameName]
        if frame == nil or targetFrame == nil then return end
        if frame.maTargetMoverSetup then
            frame:UpdateScaleAndAlpha()
            frame:Update("INIT")

            return
        end

        frame.maTargetMoverSetup = true
        local enableKey = string.upper(moverName)
        function frame:UpdateScaleAndAlpha()
            if not MoveAny:IsEnabled(enableKey, false) then return end
            local scale = frame:GetScale()
            local alpha = frame:GetAlpha()
            for _, bb in pairs(MoveAny[updateFunction]()) do
                if bb then
                    if not (bb.IsProtected and InCombatLockdown() and bb:IsProtected()) then bb:SetScale(scale) end
                    bb:SetAlpha(alpha)
                end
            end
        end

        local weakK = {__mode = "k"}
        local buffSize = nil
        local added = setmetatable({}, weakK)
        local hooked = setmetatable({}, weakK)
        local busy = setmetatable({}, weakK)
        local active = setmetatable({}, weakK)
        local inUpdate = false
        local function PositionAuraButton(sel)
            if sel == nil or busy[sel] or not MoveAny:IsEnabled(enableKey, false) then return end
            local idx = added[sel]
            if idx == nil then return end
            if sel.IsShown and not sel:IsShown() then return end
            if sel.IsProtected and InCombatLockdown() and sel:IsProtected() then return end
            local realSz = SafeSize(sel)
            if buffSize == nil and realSz then buffSize = realSz end
            local sz = realSz or buffSize or 21
            if sz < 10 then sz = 10 end
            local stepW = buffSize or sz
            if stepW < 10 then stepW = sz end
            local mode = MoveAny:GetEleOption(moverName, configPrefix .. "MODE", 0)
            local limit = MoveAny:GetEleOption(moverName, configPrefix .. "LIMIT", 10)
            if type(limit) ~= "number" or limit < 1 then limit = 1 end
            local spacingX = MoveAny:GetEleOption(moverName, configPrefix .. "SPACINGX", 4)
            local spacingY = MoveAny:GetEleOption(moverName, configPrefix .. "SPACINGY", 10)
            if type(spacingX) ~= "number" then spacingX = 4 end
            if type(spacingY) ~= "number" then spacingY = 10 end
            local row = math.floor((idx - 1) / limit)
            local col = (idx - 1) % limit
            local posX = col * (stepW + spacingX)
            local posY = row * (stepW + spacingY)
            if mode ~= 1 then posY = -posY end
            local okSame, same = pcall(IsAuraButtonAtPoint, sel, frame, posX, posY)
            if okSame and same then return end
            busy[sel] = true
            pcall(SetAuraButtonPoint, sel, frame, posX, posY)
            busy[sel] = nil
        end

        function frame:Update(from, preList)
            if inUpdate or not MoveAny:IsEnabled(enableKey, false) then return end
            if targetFrame == nil then return end
            inUpdate = true
            local list = preList or MoveAny[updateFunction]()
            wipe(active)
            for i, bb in ipairs(list) do
                if bb then
                    active[bb] = i
                    added[bb] = i
                    if hooked[bb] == nil then
                        hooked[bb] = true
                        _G.hooksecurefunc(bb, "SetPoint", function(sel) PositionAuraButton(sel) end)
                    end

                    if MoveAny.RegisterChildAlphaFrame then MoveAny:RegisterChildAlphaFrame(bb, frame) end
                    PositionAuraButton(bb)
                end
            end

            for bb in pairs(added) do
                if active[bb] == nil then added[bb] = nil end
            end

            inUpdate = false
        end

        local function RefreshAll(from)
            if not MoveAny:IsEnabled(enableKey, false) then return end
            local list = MoveAny[updateFunction]()
            local scale = frame:GetScale()
            local alpha = frame:GetAlpha()
            for _, bb in pairs(list) do
                if bb then
                    if not (bb.IsProtected and InCombatLockdown() and bb:IsProtected()) then bb:SetScale(scale) end
                    bb:SetAlpha(alpha)
                end
            end

            frame:Update(from, list)
        end

        targetFrame:HookScript("OnShow", function()
            RefreshAll("OnShow")
            if C_Timer and C_Timer.After then C_Timer.After(buffsDelay, function() RefreshAll("OnShowDelay") end) end
        end)

        for _, method in ipairs(AURA_UPDATE_METHODS) do
            if type(targetFrame[method]) == "function" then
                _G.hooksecurefunc(targetFrame, method, function() RefreshAll(method) end)
            end
        end

        local bbf = CreateFrame("FRAME")
        MoveAny:RegisterEvent(bbf, "UNIT_AURA", unit)
        if unit == "target" then
            MoveAny:RegisterEvent(bbf, "PLAYER_TARGET_CHANGED")
        elseif unit == "focus" then
            MoveAny:RegisterEvent(bbf, "PLAYER_FOCUS_CHANGED")
        end

        bbf:SetScript("OnEvent", function(_, event, arg1)
            if event == "UNIT_AURA" and arg1 ~= nil and arg1 ~= unit then return end
            RefreshAll("EVENT")
        end)

        _G.hooksecurefunc(frame, "SetPoint", function() RefreshAll("frame SetPoint") end)
        _G.hooksecurefunc(frame, "SetScale", function(sel)
            if InCombatLockdown() and sel:IsProtected() then return false end
            if ma_bb_set_scale[sel] then return end
            ma_bb_set_scale[sel] = true
            pcall(RefreshAll, "SetScale")
            ma_bb_set_scale[sel] = false
        end)

        _G.hooksecurefunc(frame, "SetAlpha", function() frame:UpdateScaleAndAlpha() end)
        RefreshAll("INIT")
    end
end

function MoveAny:RegisterTargetFrameMover(unit, moverName, lstrKey, updateFunction, targetFrameName, configPrefix)
    local moverFrame = _G[moverName]
    if moverFrame == nil then
        moverFrame = CreateFrame("Frame", moverName, UIParent)
        moverFrame:SetSize(21, 21)
        moverFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end

    MoveAny:RegisterWidget({
        ["name"] = moverName,
        ["lstr"] = lstrKey,
        ["userplaced"] = true,
        ["setup"] = MoveAny:CreateTargetFrameMoverSetup(unit, moverName, updateFunction, targetFrameName, configPrefix),
    })
end
