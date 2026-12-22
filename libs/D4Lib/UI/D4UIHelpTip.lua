local _, D4 = ...
local UI = D4.UI
local activeTips = {}
local ARROW_ATLAS = "helptip-arrow"
local ARROW_TEX = "Interface\\Tooltips\\UI-Tooltip-Arrow"

local function HasAtlas(name)
    return name ~= nil and C_Texture ~= nil and C_Texture.GetAtlasInfo ~= nil and C_Texture.GetAtlasInfo(name) ~= nil
end

local function GetButtonTextWidth(btn, fallback)
    if btn == nil then return fallback or 60 end
    if btn.GetTextWidth then return btn:GetTextWidth() or fallback or 60 end
    local fs = btn.GetFontString and btn:GetFontString() or btn.Text
    if fs and fs.GetStringWidth then return fs:GetStringWidth() or fallback or 60 end

    return fallback or 60
end

local function SetBorderColor(frame, r, g, b, a)
    for _, edge in ipairs(frame.edges or {}) do
        UI:SetSolidColor(edge, r, g, b, a)
    end
end

local function CreateTipFrame(key)
    local tip = CreateFrame("Frame", nil, UIParent)
    tip:SetFrameStrata("DIALOG")
    tip:SetToplevel(true)
    tip:EnableMouse(true)
    tip.bg = tip:CreateTexture(nil, "BACKGROUND")
    tip.bg:SetAllPoints(tip)
    UI:SetSolidColor(tip.bg, 0.06, 0.06, 0.08, 0.96)

    local top = tip:CreateTexture(nil, "BORDER")
    top:SetPoint("TOPLEFT", tip, "TOPLEFT", 0, 0)
    top:SetPoint("TOPRIGHT", tip, "TOPRIGHT", 0, 0)
    top:SetHeight(2)
    local bottom = tip:CreateTexture(nil, "BORDER")
    bottom:SetPoint("BOTTOMLEFT", tip, "BOTTOMLEFT", 0, 0)
    bottom:SetPoint("BOTTOMRIGHT", tip, "BOTTOMRIGHT", 0, 0)
    bottom:SetHeight(2)
    local left = tip:CreateTexture(nil, "BORDER")
    left:SetPoint("TOPLEFT", tip, "TOPLEFT", 0, -2)
    left:SetPoint("BOTTOMLEFT", tip, "BOTTOMLEFT", 0, 2)
    left:SetWidth(2)
    local right = tip:CreateTexture(nil, "BORDER")
    right:SetPoint("TOPRIGHT", tip, "TOPRIGHT", 0, -2)
    right:SetPoint("BOTTOMRIGHT", tip, "BOTTOMRIGHT", 0, 2)
    right:SetWidth(2)
    tip.edges = {top, bottom, left, right}
    SetBorderColor(tip, 1, 0.82, 0, 0.95)

    local arrow = tip:CreateTexture(nil, "OVERLAY")
    arrow:SetSize(20, 12)
    if HasAtlas(ARROW_ATLAS) and arrow.SetAtlas then
        arrow:SetAtlas(ARROW_ATLAS, false)
    else
        arrow:SetTexture(ARROW_TEX)
        arrow:SetVertexColor(1, 0.82, 0, 1)
    end
    tip.arrow = arrow

    tip.title = tip:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    tip.title:SetPoint("TOPLEFT", tip, "TOPLEFT", 12, -10)
    tip.title:SetPoint("TOPRIGHT", tip, "TOPRIGHT", -12, -10)
    tip.title:SetJustifyH("LEFT")
    tip.title:SetTextColor(1, 0.85, 0.2)

    tip.body = tip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tip.body:SetPoint("TOPLEFT", tip.title, "BOTTOMLEFT", 0, -5)
    tip.body:SetPoint("TOPRIGHT", tip, "TOPRIGHT", -12, -26)
    tip.body:SetJustifyH("LEFT")
    tip.body:SetWordWrap(true)

    tip.dismissBtn = D4:CreateButton(nil, tip)
    tip.dismissBtn:SetHeight(22)
    tip.dismissBtn:SetPoint("BOTTOMRIGHT", tip, "BOTTOMRIGHT", -10, 10)

    tip.actionBtn = D4:CreateButton(nil, tip)
    tip.actionBtn:SetHeight(22)
    tip.actionBtn:SetPoint("RIGHT", tip.dismissBtn, "LEFT", -6, 0)
    tip.actionBtn:Hide()

    D4:SetClampedToScreen(tip, true)
    tip:Hide()

    return tip
end

local function AnchorTip(tip, target, point, offsetX, offsetY)
    local p = point or "BOTTOM"
    local ox = offsetX or 0
    local oy = offsetY or 0
    tip:ClearAllPoints()
    tip.arrow:ClearAllPoints()
    if p == "TOP" then
        tip:SetPoint("BOTTOM", target, "TOP", ox, 12 + oy)
        tip.arrow:SetPoint("TOP", tip, "BOTTOM", 0, 2)
        if tip.arrow.SetRotation then tip.arrow:SetRotation(math.pi) end
    elseif p == "LEFT" then
        tip:SetPoint("RIGHT", target, "LEFT", -12 + ox, oy)
        tip.arrow:SetPoint("LEFT", tip, "RIGHT", -4, 0)
        if tip.arrow.SetRotation then tip.arrow:SetRotation(-math.pi / 2) end
    elseif p == "RIGHT" then
        tip:SetPoint("LEFT", target, "RIGHT", 12 + ox, oy)
        tip.arrow:SetPoint("RIGHT", tip, "LEFT", 4, 0)
        if tip.arrow.SetRotation then tip.arrow:SetRotation(math.pi / 2) end
    else
        tip:SetPoint("TOP", target, "BOTTOM", ox, -12 + oy)
        tip.arrow:SetPoint("BOTTOM", tip, "TOP", 0, -2)
        if tip.arrow.SetRotation then tip.arrow:SetRotation(0) end
    end
end

function D4:DismissUIHelpTip(db, dbKey, key)
    if type(db) == "table" and dbKey ~= nil then db[dbKey] = true end
    if key ~= nil and activeTips[key] then activeTips[key]:Hide() end
end

function D4:HideUIHelpTip(key)
    if key ~= nil and activeTips[key] then activeTips[key]:Hide() end
end

function D4:ShowUIHelpTip(tab)
    tab = tab or {}
    local target = tab.target
    if target == nil or (target.IsVisible ~= nil and not target:IsVisible()) then return nil end
    if type(tab.db) == "table" and tab.dbKey ~= nil and tab.db[tab.dbKey] == true then return nil end
    local key = tab.key or tab.dbKey or "default"
    local tip = activeTips[key]
    if tip == nil then
        tip = CreateTipFrame(key)
        activeTips[key] = tip
    end

    local width = tab.width or 270
    tip:SetWidth(width)
    local titleStr = tab.title and UI:Text(tab.title) or ""
    tip.title:SetText(titleStr)
    tip.body:SetWidth(width - 24)
    tip.body:SetText(UI:Text(tab.text))
    tip.dismissBtn:SetText(UI:Text(tab.dismissLabel or "LID_GOTIT"))
    tip.dismissBtn:SetWidth(math.max(76, math.ceil(GetButtonTextWidth(tip.dismissBtn, 60) + 20)))

    local function Dismiss()
        if type(tab.db) == "table" and tab.dbKey ~= nil then tab.db[tab.dbKey] = true end
        tip:Hide()
        if tab.onDismiss then tab.onDismiss() end
    end

    tip.dismissBtn:SetScript("OnClick", Dismiss)
    if tab.actionLabel and tab.onAction then
        tip.actionBtn:SetText(UI:Text(tab.actionLabel))
        tip.actionBtn:SetWidth(math.max(96, math.ceil(GetButtonTextWidth(tip.actionBtn, 80) + 20)))
        tip.actionBtn:SetScript(
            "OnClick",
            function()
                if type(tab.db) == "table" and tab.dbKey ~= nil then tab.db[tab.dbKey] = true end
                tip:Hide()
                tab.onAction()
            end
        )
        tip.actionBtn:Show()
    else
        tip.actionBtn:Hide()
    end

    local titleH = titleStr ~= "" and ((tip.title:GetStringHeight() or 14) + 5) or 0
    local bodyH = tip.body:GetStringHeight() or 28
    tip:SetHeight(math.max(84, 10 + titleH + bodyH + 42))
    AnchorTip(tip, target, tab.point, tab.offsetX, tab.offsetY)

    tip.currentTarget = target
    tip.hookedTargets = tip.hookedTargets or setmetatable({}, { __mode = "k" })
    if not tip.hookedTargets[target] and target.HookScript then
        tip.hookedTargets[target] = true
        target:HookScript("OnHide", function()
            if tip:IsShown() and tip.currentTarget == target then tip:Hide() end
        end)
    end

    tip:Show()
    tip:Raise()

    return tip
end
