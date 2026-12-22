local _, D4 = ...
local GUILDINVITE_OWNERS = "D4GuildInviteOwners"
local GUILDINVITE_INSTANCES = "D4GuildInviteInstances"
local GUILDINVITE_POPUP = "D4GuildInviteCopyPopup"
local GUILDINVITE_EVENTS = {"CHAT_MSG_WHISPER", "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_CHANNEL", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER"}
function D4:GetGuildInviteOwner()
    local cached = _G.D4GuildInviteBestOwner
    if cached ~= nil then return cached end
    local owners = _G[GUILDINVITE_OWNERS]
    if owners == nil then return nil end
    local best, bestPriority
    for name, priority in pairs(owners) do
        if best == nil or priority > bestPriority or (priority == bestPriority and name < best) then best, bestPriority = name, priority end
    end

    _G.D4GuildInviteBestOwner = best

    return best
end

function D4:GetGuildInviteInstance()
    local instances = _G[GUILDINVITE_INSTANCES]

    return instances and instances[D4:GetGuildInviteOwner()]
end

function D4:IsGuildInviteProtected()
    return (D4.GetWoWBuild ~= nil and D4:GetWoWBuild() == "RETAIL") or (D4.IsForever ~= nil and D4:IsForever() == true)
end

local function EnsureGuildInviteCopyPopup()
    local existing = _G[GUILDINVITE_POPUP]
    if existing ~= nil then return existing end
    local template = BackdropTemplateMixin and "BackdropTemplate" or nil
    local frame = CreateFrame("Frame", nil, UIParent, template)
    frame:SetSize(380, 132)
    frame:SetPoint("TOP", UIParent, "TOP", 0, -180)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    if frame.SetBackdrop then
        frame:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true,
            tileSize = 32,
            edgeSize = 24,
            insets = {
                left = 6,
                right = 6,
                top = 6,
                bottom = 6
            }
        })
    end

    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", frame, "TOP", 0, -14)
    frame.title = title

    local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("TOP", frame, "TOP", 0, -36)
    hint:SetWidth(344)
    hint:SetJustifyH("CENTER")
    if hint.SetWordWrap then hint:SetWordWrap(true) end
    frame.hint = hint

    local editBox = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    editBox:SetSize(336, 24)
    editBox:SetAutoFocus(false)
    editBox:SetPoint("TOP", hint, "BOTTOM", 0, -10)
    editBox:SetScript("OnEscapePressed", function() frame:Hide() end)
    editBox:SetScript("OnEnterPressed", function() frame:Hide() end)
    editBox:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    editBox:SetScript("OnTextChanged", function(self, userInput)
        if userInput and frame.command and self:GetText() ~= frame.command then
            self:SetText(frame.command)
            self:HighlightText()
        end
    end)
    editBox:SetScript("OnKeyDown", function(_, key)
        if key == "C" and ((IsControlKeyDown and IsControlKeyDown()) or (IsMetaKeyDown and IsMetaKeyDown())) and C_Timer and C_Timer.After then
            C_Timer.After(0, function()
                if frame:IsShown() then frame:Hide() end
            end)
        end
    end)
    frame.editBox = editBox

    local closeBtn = D4.CreateButton and D4:CreateButton(nil, frame) or CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    closeBtn:SetSize(100, 24)
    closeBtn:SetPoint("BOTTOM", frame, "BOTTOM", 0, 14)
    closeBtn:SetText(CLOSE or "Close")
    closeBtn:SetScript("OnClick", function() frame:Hide() end)
    frame.closeBtn = closeBtn

    frame:SetScript("OnHide", function()
        if frame.editBox then frame.editBox:ClearFocus() end
    end)

    frame:Hide()
    _G[GUILDINVITE_POPUP] = frame

    return frame
end

function D4:ShowGuildInviteCopyPopup(name, promptText)
    if type(name) ~= "string" or not D4:CanAccessValue(name) or name == "" then return false end
    local frame = EnsureGuildInviteCopyPopup()
    local command = "/ginvite " .. name
    frame.command = command
    frame.title:SetText(D4:Trans("LID_GUILDINVITETITLE"))
    local hint = D4:Trans("LID_GUILDINVITECOPYHINT")
    if type(promptText) == "string" and promptText ~= "" then
        frame.hint:SetText(promptText .. "\n" .. hint)
    else
        frame.hint:SetText(hint)
    end

    local hintHeight = frame.hint.GetStringHeight and frame.hint:GetStringHeight() or 24
    if hintHeight < 20 then hintHeight = 20 end
    frame:SetHeight(math.max(126, math.floor(hintHeight + 102)))
    frame.editBox:SetText(command)
    frame:Show()
    if frame.Raise then frame:Raise() end
    frame.editBox:SetFocus()
    frame.editBox:HighlightText()

    return true
end

function D4:InviteToGuild(name, promptText)
    if type(name) ~= "string" or not D4:CanAccessValue(name) or name == "" then return end
    if D4:IsGuildInviteProtected() then
        D4:ShowGuildInviteCopyPopup(name, promptText)
        return
    end

    if C_GuildInfo and C_GuildInfo.Invite then
        C_GuildInfo.Invite(name)
    elseif GuildInvite then
        GuildInvite(name)
    end
end

function D4:HandleGuildInviteLink(link, button)
    if type(link) ~= "string" or not D4:CanAccessValue(link) or link:sub(1, 5) ~= "ginv:" then return false end
    local instance = D4:GetGuildInviteInstance()
    if instance == nil then return false end
    local name = link:sub(6)
    if button == "MiddleButton" then
        if not (InCombatLockdown and InCombatLockdown()) then
            if ToggleGuildFrame then
                ToggleGuildFrame()
            elseif ToggleCommunitiesFrame then
                ToggleCommunitiesFrame()
            elseif CommunitiesFrame then
                CommunitiesFrame:Show()
            end
        end
    else
        D4:InviteToGuild(name)
    end

    return true
end

function D4:HookGuildInviteLinks()
    if _G.D4GuildInviteLinksHooked then return end
    _G.D4GuildInviteLinksHooked = true
    if D4:GetWoWBuild() ~= "RETAIL" and ItemRefTooltip and ItemRefTooltip.SetHyperlink then
        local original = ItemRefTooltip.SetHyperlink
        ItemRefTooltip.SetHyperlink = function(tooltip, link, ...)
            if D4:HandleGuildInviteLink(link, select(2, ...)) then return end

            return original(tooltip, link, ...)
        end
    else
        hooksecurefunc("SetItemRef", function(link, _, button) D4:HandleGuildInviteLink(link, button) end)
    end
end

function D4:CreateGuildInvite(options)
    options = options or {}
    local owner = options.owner or "D4"
    _G[GUILDINVITE_OWNERS] = _G[GUILDINVITE_OWNERS] or {}
    _G[GUILDINVITE_OWNERS][owner] = options.priority or 0
    _G.D4GuildInviteBestOwner = nil
    _G[GUILDINVITE_INSTANCES] = _G[GUILDINVITE_INSTANCES] or {}
    local Invite = {
        owner = owner
    }

    _G[GUILDINVITE_INSTANCES][owner] = Invite
    function Invite:IsActive()
        return D4:GetGuildInviteOwner() == self.owner
    end

    function Invite:Get(key)
        return options.get and options.get(key)
    end

    function Invite:Trans(key)
        return options.trans and options.trans(key) or key
    end

    function Invite:Linkify(msg, name)
        local function replace(text)
            return (text:gsub("%f[%a]([gG][iI][nN][vV])%f[%A]", function(word) return "|cffffff00|Hginv:" .. name .. "|h[" .. word .. "]|h|r" end))
        end

        local parts = {}
        local position = 1
        for first, link, last in msg:gmatch("()(|H.-|h.-|h)()") do
            parts[#parts + 1] = replace(msg:sub(position, first - 1))
            parts[#parts + 1] = link
            position = last
        end

        parts[#parts + 1] = replace(msg:sub(position))

        return table.concat(parts)
    end

    function Invite:Filter(msg, name, ...)
        if not self:IsActive() or not self:Get("LINKS") then return false end
        if not D4:CanAccessValues(msg, name) or type(msg) ~= "string" or type(name) ~= "string" or name == "" then return false end
        if not msg:find("[gG][iI][nN][vV]") then return false end

        return false, self:Linkify(msg, name), name, ...
    end

    function Invite:IsOwnMessage(name, guid)
        if type(guid) == "string" and guid ~= "" and UnitGUID then
            local ownGuid = UnitGUID("player")
            if D4:CanAccessValue(ownGuid) and type(ownGuid) == "string" and ownGuid ~= "" then return guid == ownGuid end
        end
        local key, ownName = D4:GetPlayerCharacterKey()
        if key and (name == key or name == ownName) then return true end
        local short = strsplit("-", name)
        if key and not D4:IsForever() then return short == ownName end

        local legacyName = UnitName("player")
        return D4:CanAccessValue(legacyName) and short == legacyName
    end

    function Invite:IsRequest(msg)
        local word = self:Get("WORD")
        if type(word) ~= "string" then return false end
        word = strlower(strtrim(word))
        if word == "" then return false end
        local command, rest = strlower(strtrim(msg)):match("^(%S+)%s+(.+)$")

        return command == "ginv" and rest == word
    end

    function Invite:ShowPopup(name)
        if D4:IsGuildInviteProtected() then
            local tmpl = self:Trans("LID_GUILDINVITEPOPUP")
            local okFmt, promptText = pcall(string.format, tmpl, name)
            D4:ShowGuildInviteCopyPopup(name, okFmt and promptText or tmpl)
            return
        end

        StaticPopupDialogs.D4_GUILDINVITE = StaticPopupDialogs.D4_GUILDINVITE or {
            button1 = INVITE or "Invite",
            button2 = DECLINE or "Decline",
            OnAccept = function(_, data) D4:InviteToGuild(data) end,
            timeout = 120,
            whileDead = true,
            hideOnEscape = true,
            preferredIndex = 3
        }

        StaticPopupDialogs.D4_GUILDINVITE.text = self:Trans("LID_GUILDINVITEPOPUP")
        StaticPopup_Show("D4_GUILDINVITE", name, nil, name)
    end

    function Invite:OnChat(msg, name, guid)
        if not self:IsActive() or not self:Get("KEYWORD") then return end
        if not IsInGuild() or (CanGuildInvite and not CanGuildInvite()) then return end
        if not D4:CanAccessValue(msg) or type(msg) ~= "string" or not msg:find("[gG][iI][nN][vV]") then return end
        if not D4:CanAccessValues(name, guid) or type(name) ~= "string" or name == "" then return end
        if self:IsOwnMessage(name, guid) or not self:IsRequest(msg) then return end
        self:ShowPopup(name)
    end

    local function filter(_, _, msg, name, ...)
        return Invite:Filter(msg, name, ...)
    end

    for _, event in ipairs(GUILDINVITE_EVENTS) do
        if ChatFrame_AddMessageEventFilter then
            ChatFrame_AddMessageEventFilter(event, filter)
        elseif ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter then
            ChatFrameUtil.AddMessageEventFilter(event, filter)
        end
    end

    local frame = CreateFrame("Frame")
    for _, event in ipairs(GUILDINVITE_EVENTS) do
        if not options.whisperOnly or event == "CHAT_MSG_WHISPER" then frame:RegisterEvent(event) end
    end

    frame:SetScript("OnEvent", function(_, _, msg, name, _, _, _, _, _, _, _, _, _, guid) Invite:OnChat(msg, name, guid) end)
    D4:HookGuildInviteLinks()

    return Invite
end
