local AddonName, D4 = ...
local REGISTRY_KEY = "D4SlashCmdsRegistry"
local reg = _G[REGISTRY_KEY]
if type(reg) ~= "table" then
    reg = {
        cmds = {},
        hooked = {},
        lastText = {},
        byAddon = {},
        watcher = nil,
        fcfHooked = false,
    }

    _G[REGISTRY_KEY] = reg
end

reg.byAddon = reg.byAddon or {}
local cmds = reg.cmds
local hooked = reg.hooked
local lastText = reg.lastText
local byAddon = reg.byAddon

local DEV_PATTERNS = {
    "profile",
    "prof$",
    "debug",
    "test",
    "dev",
    "dump",
    "taint",
    "bench",
    "unlock",
    "mute",
    "report",
    "atlasviewer",
    "^/d4err",
    "^/d4bugs$",
    "^/d4outdated$",
    "^/d4profile",
    "^/mapdocks$",
    "^/mappins$",
    "^/cmucharges$",
    "whatsnew$",
}

local function IsDevSlash(cmd)
    if type(cmd) ~= "string" then return true end
    local low = string.lower(cmd)
    for _, pat in ipairs(DEV_PATTERNS) do
        if string.find(low, pat) ~= nil then return true end
    end

    return false
end

local function RecordAddonSlash(key, opts)
    if type(AddonName) ~= "string" or AddonName == "" then return end
    local bucket = byAddon[AddonName]
    if bucket == nil then
        bucket = {}
        byAddon[AddonName] = bucket
    end

    for _, item in ipairs(bucket) do
        if item.cmd == key then
            if type(opts) == "table" then
                if opts.dev ~= nil then item.dev = opts.dev == true end
                if type(opts.desc) == "string" and opts.desc ~= "" then item.desc = opts.desc end
            end

            return
        end
    end

    local dev = nil
    local desc = nil
    if type(opts) == "table" then
        if opts.dev ~= nil then dev = opts.dev == true end
        if type(opts.desc) == "string" and opts.desc ~= "" then desc = opts.desc end
    end

    tinsert(bucket, {
        cmd = key,
        dev = dev,
        desc = desc,
    })
end

local function GetEditBoxText(editBox)
    if type(editBox) ~= "table" then return nil end
    if type(editBox.GetText) ~= "function" then return nil end
    local ok, text = pcall(editBox.GetText, editBox)
    if not ok then return nil end
    if not D4:CanAccessValue(text) then return nil end
    if type(text) ~= "string" then return nil end

    return text
end

local function FindCmd(text)
    if type(text) ~= "string" then return nil end
    if string.sub(text, 1, 1) ~= "/" then return nil end
    local cmd, args = string.match(text, "^(/%S+)%s*(.*)$")
    if not cmd then return nil end
    local func = cmds[string.lower(cmd)]
    if not func then return nil end

    return func, args or ""
end

local function OnKeyDown(editBox, key)
    if key ~= "ENTER" and key ~= "NUMPADENTER" then return end
    local action, args = FindCmd(GetEditBoxText(editBox))
    if not action then return end
    if type(action) == "string" then
        lastText[editBox] = nil
        editBox:SetText("/" .. action .. (args ~= "" and " " .. args or ""))
        return
    end

    lastText[editBox] = nil
    editBox:SetText("")
    action(args)
end

local function OnTextChanged(editBox)
    local text = GetEditBoxText(editBox)
    if text and text ~= "" then lastText[editBox] = text end
end

local function OnEnterPressed(editBox)
    local text = lastText[editBox]
    lastText[editBox] = nil
    local action, args = FindCmd(text)
    if type(action) ~= "function" then return end
    action(args)
end

local function HookEditBox(editBox)
    if type(editBox) ~= "table" then return end
    if hooked[editBox] then return end
    if type(editBox.HookScript) ~= "function" then return end
    hooked[editBox] = true
    editBox:HookScript("OnKeyDown", OnKeyDown)
    editBox:HookScript("OnTextChanged", OnTextChanged)
    editBox:HookScript("OnEnterPressed", OnEnterPressed)
end

local function HookChatFrame(name)
    local frame = _G[name]
    if not frame then return end
    HookEditBox(frame.editBox or _G[name .. "EditBox"])
end

local function HookChatEditBoxes()
    local names = _G["CHAT_FRAMES"]
    if type(names) == "table" then
        for _, name in pairs(names) do
            if type(name) == "string" then HookChatFrame(name) end
        end
    end

    for i = 1, (_G["NUM_CHAT_WINDOWS"] or 10) do
        HookChatFrame("ChatFrame" .. i)
    end
end

if reg.watcher == nil then
    local watcher = CreateFrame("FRAME")
    watcher:SetScript("OnEvent", HookChatEditBoxes)
    for _, ev in ipairs({"PLAYER_LOGIN", "UPDATE_CHAT_WINDOWS", "UPDATE_FLOATING_CHAT_WINDOWS"}) do
        pcall(watcher.RegisterEvent, watcher, ev)
    end

    reg.watcher = watcher
end

if not reg.fcfHooked and type(_G["FCF_OpenTemporaryWindow"]) == "function" then
    reg.fcfHooked = true
    hooksecurefunc("FCF_OpenTemporaryWindow", HookChatEditBoxes)
end

function D4:AddSlash(name, func, opts)
    if type(name) ~= "string" then return end
    if type(func) ~= "function" then return end
    local key = "/" .. string.lower(name)
    if cmds[key] then return end
    cmds[key] = func
    RecordAddonSlash(key, opts)
    HookChatEditBoxes()
end

function D4:AddSlashAlias(name, target, opts)
    if type(name) ~= "string" then return end
    if type(target) ~= "string" then return end
    target = string.match(target, "^/?([^%s]+)$")
    if not target then return end
    local key = "/" .. string.lower(name)
    if cmds[key] then return end
    cmds[key] = string.lower(target)
    RecordAddonSlash(key, opts)
    HookChatEditBoxes()
end

function D4:GetUserSlashCommands(addonName)
    local target = type(addonName) == "string" and addonName ~= "" and addonName or AddonName
    local bucket = target and byAddon[target] or nil
    local result = {}
    if type(bucket) ~= "table" then return result end
    for _, item in ipairs(bucket) do
        local isDev = item.dev
        if isDev == nil then isDev = IsDevSlash(item.cmd) end
        if not isDev then
            tinsert(result, {
                cmd = item.cmd,
                desc = item.desc,
            })
        end
    end

    table.sort(result, function(a, b) return a.cmd < b.cmd end)

    return result
end
