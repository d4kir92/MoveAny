local _, D4 = ...
local sharedTrans = _G["D4SharedTranslations"]
if type(sharedTrans) ~= "table" then
    sharedTrans = {}
    _G["D4SharedTranslations"] = sharedTrans
end

local sharedState = _G["D4SharedTransState"]
if type(sharedState) ~= "table" then
    sharedState = {}
    _G["D4SharedTransState"] = sharedState
end

local missingTranslationsEn = {}
local missingTranslations = {}
local missingLang = {}
local langs = {}
langs["enUS"] = true
langs["deDE"] = true
langs["esES"] = true
langs["esMX"] = true
langs["frFR"] = true
langs["itIT"] = true
langs["koKR"] = true
langs["ptBR"] = true
langs["ruRU"] = true
langs["zhCN"] = true
langs["zhTW"] = true
function D4:TryTrans(key, lang, ...)
    if key == nil then return "" end
    if key:find("LID_") then return D4:Trans(key, lang, ...) end
    return key
end

local clientLocale = GetLocale()
D4.LANGUAGES = {
    {"English", "enUS"},
    {"Deutsch", "deDE"},
    {"Español (España)", "esES"},
    {"Español (México)", "esMX"},
    {"Français", "frFR"},
    {"Italiano", "itIT"},
    {"한국어", "koKR"},
    {"Português (Brasil)", "ptBR"},
    {"Русский", "ruRU"},
    {"简体中文", "zhCN"},
    {"繁體中文", "zhTW"},
}
D4.LanguageNames = {}
for _, info in ipairs(D4.LANGUAGES) do
    D4.LanguageNames[info[2]] = info[1]
end

local function ResolveLangDB(opts)
    if type(opts) ~= "table" then return nil end
    if type(opts.getDB) == "function" then
        local db = opts.getDB()
        if type(db) == "table" then return db end
    end

    if type(opts.db) == "table" then return opts.db end
    return nil
end

function D4:InitLanguage(opts)
    self.d4LangOpts = type(opts) == "table" and opts or {}
    local db = ResolveLangDB(self.d4LangOpts)
    local key = self.d4LangOpts.key or "LANGUAGE"
    local stored = db ~= nil and db[key] or nil
    if stored ~= nil and self.LanguageNames[stored] ~= nil then
        self.activeLang = stored
    elseif self.LanguageNames[clientLocale] ~= nil then
        self.activeLang = clientLocale
    else
        self.activeLang = "enUS"
    end

    if self.UI ~= nil and self.UI.windows ~= nil then
        for win in pairs(self.UI.windows) do
            if win.Language and win.Language.UpdateLanguage then win.Language:UpdateLanguage() end
        end
    end

    return self.activeLang
end

function D4:GetLanguage()
    if self.d4LangOpts ~= nil then
        local db = ResolveLangDB(self.d4LangOpts)
        local key = self.d4LangOpts.key or "LANGUAGE"
        local stored = db ~= nil and db[key] or nil
        if stored ~= nil and self.LanguageNames[stored] ~= nil then
            self.activeLang = stored
            return stored
        end
    end

    if self.activeLang ~= nil and self.LanguageNames[self.activeLang] ~= nil then return self.activeLang end
    if self.LanguageNames[clientLocale] ~= nil then return clientLocale end
    return "enUS"
end

function D4:GetLanguageName(lang)
    lang = lang or self:GetLanguage()
    return self.LanguageNames[lang] or lang
end

function D4:SetLanguage(lang)
    if self.LanguageNames[lang] == nil or lang == self:GetLanguage() then return end
    self.activeLang = lang
    local opts = self.d4LangOpts
    if opts ~= nil then
        local db = ResolveLangDB(opts)
        local key = opts.key or "LANGUAGE"
        if db ~= nil then
            if lang == clientLocale then
                db[key] = nil
            else
                db[key] = lang
            end
        end
    end

    if self.UI ~= nil and self.UI.windows ~= nil then
        for win in pairs(self.UI.windows) do
            if win.RefreshLanguage then win:RefreshLanguage() end
        end
    end

    if self.WhatsNew ~= nil and self.WhatsNew.RefreshLanguage then self.WhatsNew:RefreshLanguage() end
    if opts ~= nil and type(opts.onChange) == "function" then opts.onChange(lang) end
end

function D4:Trans(key, lang, ...)
    if lang == nil then lang = self.activeLang or clientLocale end
    if key ~= nil and select("#", ...) == 0 then
        local trans = D4.trans
        if trans ~= nil then
            local values = trans[lang]
            local value = values ~= nil and values[key] or nil
            if value ~= nil then return value end
        end

        local sharedValues = sharedTrans[lang]
        if sharedValues ~= nil then
            local value = sharedValues[key]
            if value ~= nil then return value end
        end
    end

    D4.trans = D4.trans or {}
    if key and strfind(key, "LID_", 1, true) == nil then
        D4:INFO("[D4] PREFIX missing:", key)
        return key
    end

    if langs[lang] == nil then
        missingLang[lang] = true
        local ver = "MISSING"
        if D4.GetVersion then ver = D4:GetVersion() end
        D4:MSG("[GET] LANGUAGE IS MISSING [" .. lang .. "]", ver, "(", ..., ")")
    end

    D4.trans[lang] = D4.trans[lang] or {}
    local hasEn = (D4.trans["enUS"] and D4.trans["enUS"][key] ~= nil) or (sharedTrans["enUS"] and sharedTrans["enUS"][key] ~= nil)
    if key and key ~= "" and key ~= "LID_" and (D4.trans["enUS"] or sharedTrans["enUS"]) and not hasEn and missingTranslationsEn[key] == nil then
        missingTranslationsEn[key] = true
        local ver = "MISSING"
        if D4.GetVersion then ver = D4:GetVersion() end
        D4:MSG("TRANSLATION-KEY IS MISSING [" .. key .. "]", ver, "(", lang, ..., ")")
    end

    local result = nil
    if D4.trans[lang][key] ~= nil then
        result = D4.trans[lang][key]
    elseif sharedTrans[lang] and sharedTrans[lang][key] ~= nil then
        result = sharedTrans[lang][key]
    elseif D4.trans["enUS"] and D4.trans["enUS"][key] ~= nil then
        result = D4.trans["enUS"][key]
    elseif sharedTrans["enUS"] and sharedTrans["enUS"][key] ~= nil then
        result = sharedTrans["enUS"][key]
    else
        if key and key ~= "" and key ~= "LID_" and missingTranslations[key] == nil then
            missingTranslations[key] = true
            local ver = "MISSING"
            if D4.GetVersion then ver = D4:GetVersion() end
            D4:MSG("TRANSLATION MISSING [" .. key .. "]", ver, "(", lang, ..., ")")
        end
        return key
    end

    if select(1, ...) then result = string.format(result, ...) end
    return result or key
end

function D4:AddTrans(lang, key, value)
    D4.trans = D4.trans or {}
    if lang == nil then
        D4:MSG("[D4:AddTrans] lang is nil")
        return false
    end

    if key and strfind(key, "LID_", 1, true) == nil then
        D4:MSG("[D4:AddTrans] Missing LID_ for " .. key)
        return false
    end

    if langs[lang] == nil then
        missingLang[lang] = true
        local ver = "MISSING"
        if D4.GetVersion then ver = D4:GetVersion() end
        D4:MSG("[ADD] LANGUAGE IS MISSING [" .. lang .. "]", ver, "(", value, ")")
    end

    if key == nil then
        D4:MSG("[D4][AddTrans] key is nil")
        return false
    end

    if value == nil then
        D4:MSG("[D4][AddTrans] value is nil")
        return false
    end

    D4.trans[lang] = D4.trans[lang] or {}
    D4.trans[lang][key] = value
end

local CORE_TRANS_VERSION = 3
if (sharedState.coreLoadedVersion or 0) >= CORE_TRANS_VERSION then return end
sharedState.coreLoadedVersion = CORE_TRANS_VERSION
sharedState.coreLoaded = true
local prevTrans = D4.trans
D4.trans = sharedTrans

D4:AddTrans("enUS", "LID_ALTLEFTCLICK", "Alt + Leftclick")
D4:AddTrans("enUS", "LID_ALTMIDDLECLICK", "Alt + Middleclick")
D4:AddTrans("enUS", "LID_ALTRIGHTCLICK", "Alt + Rightclick")
D4:AddTrans("enUS", "LID_CTRLLEFTCLICK", "Ctrl + Leftclick")
D4:AddTrans("enUS", "LID_CTRLMIDDLECLICK", "Ctrl + Middleclick")
D4:AddTrans("enUS", "LID_CTRLRIGHTCLICK", "Ctrl + Rightclick")
D4:AddTrans("enUS", "LID_D4ERR_ALLCOPY", "Copy All")
D4:AddTrans("enUS", "LID_D4ERR_ARCHIVE", "Archive")
D4:AddTrans("enUS", "LID_D4ERR_ARCHIVEEMPTY", "Archive is empty (entries are kept for 7 days).")
D4:AddTrans("enUS", "LID_D4ERR_CLEAR", "Clear")
D4:AddTrans("enUS", "LID_D4ERR_CLEARALL", "Clear All")
D4:AddTrans("enUS", "LID_D4ERR_CLEARARCHIVE", "Clear Archive")
D4:AddTrans("enUS", "LID_D4ERR_CLEARTAB", "Clear Tab")
D4:AddTrans("enUS", "LID_D4ERR_CLOSE", "Close")
D4:AddTrans("enUS", "LID_D4ERR_COMP", "Addon Compartment")
D4:AddTrans("enUS", "LID_D4ERR_COPY", "Copy")
D4:AddTrans("enUS", "LID_D4ERR_COPYHINT", "Press Ctrl+C to copy the error report.")
D4:AddTrans("enUS", "LID_D4ERR_COPYTAB", "Copy Tab")
D4:AddTrans("enUS", "LID_D4ERR_COPYTITLE", "Copy Error Report")
D4:AddTrans("enUS", "LID_D4ERR_DEVCOMP", "Dev Addon Compartment")
D4:AddTrans("enUS", "LID_D4ERR_DEVMMBTN", "Dev Minimap Button")
D4:AddTrans("enUS", "LID_D4ERR_DEVNOPULL", "Network pull is restricted to whitelisted developer characters.")
D4:AddTrans("enUS", "LID_D4ERR_DEVTITLE", "D4KiR Dev Error Inbox")
D4:AddTrans("enUS", "LID_D4ERR_DISCORD", "Report on Discord:")
D4:AddTrans("enUS", "LID_D4ERR_EMPTY", "No errors recorded.")
D4:AddTrans("enUS", "LID_D4ERR_IGNORE", "Done")
D4:AddTrans("enUS", "LID_D4ERR_LATESTONLY", "Only latest version")
D4:AddTrans("enUS", "LID_D4ERR_MMBTN", "Minimap Button (on errors)")
D4:AddTrans("enUS", "LID_D4ERR_OTHER", "Other")
D4:AddTrans("enUS", "LID_D4ERR_PLAYERS", "%d players")
D4:AddTrans("enUS", "LID_D4ERR_PULL", "Pull Errors")
D4:AddTrans("enUS", "LID_D4ERR_PULLCOOLDOWN", "Pull on cooldown (%ds).")
D4:AddTrans("enUS", "LID_D4ERR_PULLSENT", "Requested error reports.")
D4:AddTrans("enUS", "LID_D4ERR_PWENTER", "Enter developer password:")
D4:AddTrans("enUS", "LID_D4ERR_PWUNLOCK", "Unlock")
D4:AddTrans("enUS", "LID_D4ERR_PWWRONG", "Invalid password.")
D4:AddTrans("enUS", "LID_D4ERR_RESETIGN", "Reset Ignored")
D4:AddTrans("enUS", "LID_D4ERR_RESTORE", "Restore")
D4:AddTrans("enUS", "LID_D4ERR_SENT", "Sent")
D4:AddTrans("enUS", "LID_D4ERR_SESSION_CUR", "Current session")
D4:AddTrans("enUS", "LID_D4ERR_SESSION_OLD", "Previous session")
D4:AddTrans("enUS", "LID_D4ERR_SUPPRESSBLIZZ", "Suppress Blizzard error popup")
D4:AddTrans("enUS", "LID_D4ERR_TIME", "Time")
D4:AddTrans("enUS", "LID_D4ERR_TITLE", "D4KiR Error Log")
D4:AddTrans("enUS", "LID_D4ERR_TTDEV", "Open received developer error reports")
D4:AddTrans("enUS", "LID_D4ERR_TTUSER", "Open captured addon errors")
D4:AddTrans("enUS", "LID_D4VER_OUTDATED_NOTICE", "Warning: Your version (v%s) is outdated and no longer supported (required: v%s+). %s Please update the addon.")
D4:AddTrans("enUS", "LID_D4VER_REASON_BROKEN", "This version has a critical issue.")
D4:AddTrans("enUS", "LID_D4VER_REASON_OUTDATED", "This version is outdated.")
D4:AddTrans("enUS", "LID_D4VER_REASON_SYNC", "Sync is blocked for this version.")
D4:AddTrans("enUS", "LID_D4VER_REASON_UNSUPPORTED", "This version is no longer supported.")
D4:AddTrans("enUS", "LID_DEFAULT", "Default")
D4:AddTrans("enUS", "LID_GUILDINVITECOPYHINT", "Press Ctrl+C to copy, then paste into chat and press Enter.")
D4:AddTrans("enUS", "LID_GUILDINVITETITLE", "Guild Invite")
D4:AddTrans("enUS", "LID_HIDEMINIMAPBUTTON", "Hide Minimap Button")
D4:AddTrans("enUS", "LID_LEFTCLICK", "Leftclick")
D4:AddTrans("enUS", "LID_MIDDLECLICK", "Middleclick")
D4:AddTrans("enUS", "LID_MMBTNAUTOHIDE", "Auto-hide minimap buttons")
D4:AddTrans("enUS", "LID_MMBTNAUTOHIDEOFF", "Auto-hide for minimap buttons disabled (all addons).")
D4:AddTrans("enUS", "LID_MMBTNAUTOHIDEON", "Auto-hide for minimap buttons enabled (all addons).")
D4:AddTrans("enUS", "LID_OPENSETTINGS", "Open Settings")
D4:AddTrans("enUS", "LID_RIGHTCLICK", "Rightclick")
D4:AddTrans("enUS", "LID_SHIFTLEFTCLICK", "Shift + Leftclick")
D4:AddTrans("enUS", "LID_SHIFTMIDDLECLICK", "Shift + Middleclick")
D4:AddTrans("enUS", "LID_SHIFTRIGHTCLICK", "Shift + Rightclick")
D4:AddTrans("deDE", "LID_ALTLEFTCLICK", "Alt + Linksklick")
D4:AddTrans("deDE", "LID_ALTMIDDLECLICK", "Alt + Mittlererklick")
D4:AddTrans("deDE", "LID_ALTRIGHTCLICK", "Alt + Rechtsklick")
D4:AddTrans("deDE", "LID_CTRLLEFTCLICK", "Strg + Linksklick")
D4:AddTrans("deDE", "LID_CTRLMIDDLECLICK", "Strg + Mittlererklick")
D4:AddTrans("deDE", "LID_CTRLRIGHTCLICK", "Strg + Rechtsklick")
D4:AddTrans("deDE", "LID_D4ERR_ALLCOPY", "Alle kopieren")
D4:AddTrans("deDE", "LID_D4ERR_ARCHIVE", "Archiv")
D4:AddTrans("deDE", "LID_D4ERR_ARCHIVEEMPTY", "Archiv ist leer (Einträge werden 7 Tage aufbewahrt).")
D4:AddTrans("deDE", "LID_D4ERR_CLEAR", "Leeren")
D4:AddTrans("deDE", "LID_D4ERR_CLEARALL", "Alle leeren")
D4:AddTrans("deDE", "LID_D4ERR_CLEARARCHIVE", "Archiv leeren")
D4:AddTrans("deDE", "LID_D4ERR_CLEARTAB", "Tab leeren")
D4:AddTrans("deDE", "LID_D4ERR_CLOSE", "Schließen")
D4:AddTrans("deDE", "LID_D4ERR_COMP", "Addon-Fach")
D4:AddTrans("deDE", "LID_D4ERR_COPY", "Kopieren")
D4:AddTrans("deDE", "LID_D4ERR_COPYHINT", "Strg+C drücken, um den Fehlerbericht zu kopieren.")
D4:AddTrans("deDE", "LID_D4ERR_COPYTAB", "Tab kopieren")
D4:AddTrans("deDE", "LID_D4ERR_COPYTITLE", "Fehlerbericht kopieren")
D4:AddTrans("deDE", "LID_D4ERR_DEVCOMP", "Dev Addon-Fach")
D4:AddTrans("deDE", "LID_D4ERR_DEVMMBTN", "Dev Minimap-Knopf")
D4:AddTrans("deDE", "LID_D4ERR_DEVNOPULL", "Netzwerk-Abruf ist nur für freigegebene Entwickler-Charaktere erlaubt.")
D4:AddTrans("deDE", "LID_D4ERR_DEVTITLE", "D4KiR Dev-Fehlerpostfach")
D4:AddTrans("deDE", "LID_D4ERR_DISCORD", "Auf Discord melden:")
D4:AddTrans("deDE", "LID_D4ERR_EMPTY", "Keine Fehler erfasst.")
D4:AddTrans("deDE", "LID_D4ERR_IGNORE", "Erledigt")
D4:AddTrans("deDE", "LID_D4ERR_LATESTONLY", "Nur neueste Version")
D4:AddTrans("deDE", "LID_D4ERR_MMBTN", "Minimap-Knopf (bei Fehlern)")
D4:AddTrans("deDE", "LID_D4ERR_OTHER", "Andere")
D4:AddTrans("deDE", "LID_D4ERR_PLAYERS", "%d Spieler")
D4:AddTrans("deDE", "LID_D4ERR_PULL", "Fehler abrufen")
D4:AddTrans("deDE", "LID_D4ERR_PULLCOOLDOWN", "Abruf auf Abklingzeit (%ds).")
D4:AddTrans("deDE", "LID_D4ERR_PULLSENT", "Fehlerberichte angefordert.")
D4:AddTrans("deDE", "LID_D4ERR_PWENTER", "Entwickler-Passwort eingeben:")
D4:AddTrans("deDE", "LID_D4ERR_PWUNLOCK", "Freischalten")
D4:AddTrans("deDE", "LID_D4ERR_PWWRONG", "Falsches Passwort.")
D4:AddTrans("deDE", "LID_D4ERR_RESETIGN", "Ignorierte zurücksetzen")
D4:AddTrans("deDE", "LID_D4ERR_RESTORE", "Wiederherstellen")
D4:AddTrans("deDE", "LID_D4ERR_SENT", "Gesendet")
D4:AddTrans("deDE", "LID_D4ERR_SESSION_CUR", "Diese Sitzung")
D4:AddTrans("deDE", "LID_D4ERR_SESSION_OLD", "Vorherige Sitzung")
D4:AddTrans("deDE", "LID_D4ERR_SUPPRESSBLIZZ", "Blizzard-Fehlerfenster ausblenden")
D4:AddTrans("deDE", "LID_D4ERR_TIME", "Uhrzeit")
D4:AddTrans("deDE", "LID_D4ERR_TITLE", "D4KiR Fehlerprotokoll")
D4:AddTrans("deDE", "LID_D4ERR_TTDEV", "Empfangene Entwickler-Fehlerberichte öffnen")
D4:AddTrans("deDE", "LID_D4ERR_TTUSER", "Erfasste Addon-Fehler öffnen")
D4:AddTrans("deDE", "LID_D4VER_OUTDATED_NOTICE", "Warnung: Deine Version (v%s) ist veraltet und wird nicht mehr unterstützt (erforderlich: v%s+). %s Bitte aktualisiere das Addon.")
D4:AddTrans("deDE", "LID_D4VER_REASON_BROKEN", "Diese Version enthält ein kritisches Problem.")
D4:AddTrans("deDE", "LID_D4VER_REASON_OUTDATED", "Diese Version ist veraltet.")
D4:AddTrans("deDE", "LID_D4VER_REASON_SYNC", "Die Synchronisierung ist für diese Version blockiert.")
D4:AddTrans("deDE", "LID_D4VER_REASON_UNSUPPORTED", "Diese Version wird nicht mehr unterstützt.")
D4:AddTrans("deDE", "LID_DEFAULT", "Standard")
D4:AddTrans("deDE", "LID_GUILDINVITECOPYHINT", "Strg+C zum Kopieren drücken, dann im Chat einfügen und Enter drücken.")
D4:AddTrans("deDE", "LID_GUILDINVITETITLE", "Gildeneinladung")
D4:AddTrans("deDE", "LID_HIDEMINIMAPBUTTON", "Minimapknopf verstecken")
D4:AddTrans("deDE", "LID_LEFTCLICK", "Linksklick")
D4:AddTrans("deDE", "LID_MIDDLECLICK", "Mittlererklick")
D4:AddTrans("deDE", "LID_MMBTNAUTOHIDE", "Minimap-Buttons automatisch ausblenden")
D4:AddTrans("deDE", "LID_MMBTNAUTOHIDEOFF", "Automatisches Ausblenden der Minimap-Buttons deaktiviert (alle Addons).")
D4:AddTrans("deDE", "LID_MMBTNAUTOHIDEON", "Automatisches Ausblenden der Minimap-Buttons aktiviert (alle Addons).")
D4:AddTrans("deDE", "LID_OPENSETTINGS", "Einstellungen öffnen")
D4:AddTrans("deDE", "LID_RIGHTCLICK", "Rechtsklick")
D4:AddTrans("deDE", "LID_SHIFTLEFTCLICK", "Shift + Linksklick")
D4:AddTrans("deDE", "LID_SHIFTMIDDLECLICK", "Shift + Mittlererklick")
D4:AddTrans("deDE", "LID_SHIFTRIGHTCLICK", "Shift + Rechtsklick")
D4:AddTrans("esES", "LID_ALTLEFTCLICK", "Alt + clic izquierdo")
D4:AddTrans("esES", "LID_ALTMIDDLECLICK", "Alt + clic central")
D4:AddTrans("esES", "LID_ALTRIGHTCLICK", "Alt + clic derecho")
D4:AddTrans("esES", "LID_CTRLLEFTCLICK", "Ctrl + clic izquierdo")
D4:AddTrans("esES", "LID_CTRLMIDDLECLICK", "Ctrl + clic central")
D4:AddTrans("esES", "LID_CTRLRIGHTCLICK", "Ctrl + clic derecho")
D4:AddTrans("esES", "LID_D4ERR_ALLCOPY", "Copiar todo")
D4:AddTrans("esES", "LID_D4ERR_ARCHIVE", "Archivo")
D4:AddTrans("esES", "LID_D4ERR_ARCHIVEEMPTY", "El archivo está vacío (las entradas se guardan 7 días).")
D4:AddTrans("esES", "LID_D4ERR_CLEAR", "Limpiar")
D4:AddTrans("esES", "LID_D4ERR_CLEARALL", "Limpiar todo")
D4:AddTrans("esES", "LID_D4ERR_CLEARARCHIVE", "Vaciar archivo")
D4:AddTrans("esES", "LID_D4ERR_CLEARTAB", "Limpiar pestaña")
D4:AddTrans("esES", "LID_D4ERR_CLOSE", "Cerrar")
D4:AddTrans("esES", "LID_D4ERR_COMP", "Compartimento de addons")
D4:AddTrans("esES", "LID_D4ERR_COPY", "Copiar")
D4:AddTrans("esES", "LID_D4ERR_COPYHINT", "Pulsa Ctrl+C para copiar el informe de error.")
D4:AddTrans("esES", "LID_D4ERR_COPYTAB", "Copiar pestaña")
D4:AddTrans("esES", "LID_D4ERR_COPYTITLE", "Copiar informe de error")
D4:AddTrans("esES", "LID_D4ERR_DEVCOMP", "Compartimento Dev")
D4:AddTrans("esES", "LID_D4ERR_DEVMMBTN", "Botón Dev del minimapa")
D4:AddTrans("esES", "LID_D4ERR_DEVNOPULL", "La solicitud de red está restringida a personajes de desarrollador autorizados.")
D4:AddTrans("esES", "LID_D4ERR_DEVTITLE", "Bandeja de errores Dev de D4KiR")
D4:AddTrans("esES", "LID_D4ERR_DISCORD", "Reportar en Discord:")
D4:AddTrans("esES", "LID_D4ERR_EMPTY", "No hay errores registrados.")
D4:AddTrans("esES", "LID_D4ERR_IGNORE", "Hecho")
D4:AddTrans("esES", "LID_D4ERR_LATESTONLY", "Solo última versión")
D4:AddTrans("esES", "LID_D4ERR_MMBTN", "Botón del minimapa (con errores)")
D4:AddTrans("esES", "LID_D4ERR_OTHER", "Otros")
D4:AddTrans("esES", "LID_D4ERR_PLAYERS", "%d jugadores")
D4:AddTrans("esES", "LID_D4ERR_PULL", "Pedir errores")
D4:AddTrans("esES", "LID_D4ERR_PULLCOOLDOWN", "Solicitud en reutilización (%ds).")
D4:AddTrans("esES", "LID_D4ERR_PULLSENT", "Informes de error solicitados.")
D4:AddTrans("esES", "LID_D4ERR_PWENTER", "Introduce la contraseña de desarrollador:")
D4:AddTrans("esES", "LID_D4ERR_PWUNLOCK", "Desbloquear")
D4:AddTrans("esES", "LID_D4ERR_PWWRONG", "Contraseña incorrecta.")
D4:AddTrans("esES", "LID_D4ERR_RESETIGN", "Restablecer ignorados")
D4:AddTrans("esES", "LID_D4ERR_RESTORE", "Restaurar")
D4:AddTrans("esES", "LID_D4ERR_SENT", "Enviado")
D4:AddTrans("esES", "LID_D4ERR_SESSION_CUR", "Sesión actual")
D4:AddTrans("esES", "LID_D4ERR_SESSION_OLD", "Sesión anterior")
D4:AddTrans("esES", "LID_D4ERR_SUPPRESSBLIZZ", "Ocultar ventana de errores de Blizzard")
D4:AddTrans("esES", "LID_D4ERR_TIME", "Hora")
D4:AddTrans("esES", "LID_D4ERR_TITLE", "Registro de errores de D4KiR")
D4:AddTrans("esES", "LID_D4ERR_TTDEV", "Abrir informes de error recibidos")
D4:AddTrans("esES", "LID_D4ERR_TTUSER", "Abrir errores de addons capturados")
D4:AddTrans("esES", "LID_D4VER_OUTDATED_NOTICE", "Aviso: Tu versión (v%s) está obsoleta y ya no es compatible (requerida: v%s+). %s Por favor, actualiza el addon.")
D4:AddTrans("esES", "LID_D4VER_REASON_BROKEN", "Esta versión tiene un problema crítico.")
D4:AddTrans("esES", "LID_D4VER_REASON_OUTDATED", "Esta versión está obsoleta.")
D4:AddTrans("esES", "LID_D4VER_REASON_SYNC", "La sincronización está bloqueada para esta versión.")
D4:AddTrans("esES", "LID_D4VER_REASON_UNSUPPORTED", "Esta versión ya no es compatible.")
D4:AddTrans("esES", "LID_DEFAULT", "Predeterminado")
D4:AddTrans("esES", "LID_GUILDINVITECOPYHINT", "Pulsa Ctrl+C para copiar, pégalo en el chat y pulsa Intro.")
D4:AddTrans("esES", "LID_GUILDINVITETITLE", "Invitación de hermandad")
D4:AddTrans("esES", "LID_HIDEMINIMAPBUTTON", "Ocultar botón del minimapa")
D4:AddTrans("esES", "LID_LEFTCLICK", "Clic izquierdo")
D4:AddTrans("esES", "LID_MIDDLECLICK", "Clic central")
D4:AddTrans("esES", "LID_MMBTNAUTOHIDE", "Ocultar automáticamente los botones del minimapa")
D4:AddTrans("esES", "LID_MMBTNAUTOHIDEOFF", "Ocultación automática de los botones del minimapa desactivada (todos los addons).")
D4:AddTrans("esES", "LID_MMBTNAUTOHIDEON", "Ocultación automática de los botones del minimapa activada (todos los addons).")
D4:AddTrans("esES", "LID_OPENSETTINGS", "Abrir ajustes")
D4:AddTrans("esES", "LID_RIGHTCLICK", "Clic derecho")
D4:AddTrans("esES", "LID_SHIFTLEFTCLICK", "Shift + clic izquierdo")
D4:AddTrans("esES", "LID_SHIFTMIDDLECLICK", "Shift + clic central")
D4:AddTrans("esES", "LID_SHIFTRIGHTCLICK", "Shift + clic derecho")
D4:AddTrans("esMX", "LID_ALTLEFTCLICK", "Alt + clic izquierdo")
D4:AddTrans("esMX", "LID_ALTMIDDLECLICK", "Alt + clic central")
D4:AddTrans("esMX", "LID_ALTRIGHTCLICK", "Alt + clic derecho")
D4:AddTrans("esMX", "LID_CTRLLEFTCLICK", "Ctrl + clic izquierdo")
D4:AddTrans("esMX", "LID_CTRLMIDDLECLICK", "Ctrl + clic central")
D4:AddTrans("esMX", "LID_CTRLRIGHTCLICK", "Ctrl + clic derecho")
D4:AddTrans("esMX", "LID_D4ERR_ALLCOPY", "Copiar todo")
D4:AddTrans("esMX", "LID_D4ERR_ARCHIVE", "Archivo")
D4:AddTrans("esMX", "LID_D4ERR_ARCHIVEEMPTY", "El archivo está vacío (las entradas se guardan 7 días).")
D4:AddTrans("esMX", "LID_D4ERR_CLEAR", "Limpiar")
D4:AddTrans("esMX", "LID_D4ERR_CLEARALL", "Limpiar todo")
D4:AddTrans("esMX", "LID_D4ERR_CLEARARCHIVE", "Vaciar archivo")
D4:AddTrans("esMX", "LID_D4ERR_CLEARTAB", "Limpiar pestaña")
D4:AddTrans("esMX", "LID_D4ERR_CLOSE", "Cerrar")
D4:AddTrans("esMX", "LID_D4ERR_COMP", "Compartimento de addons")
D4:AddTrans("esMX", "LID_D4ERR_COPY", "Copiar")
D4:AddTrans("esMX", "LID_D4ERR_COPYHINT", "Presiona Ctrl+C para copiar el informe de error.")
D4:AddTrans("esMX", "LID_D4ERR_COPYTAB", "Copiar pestaña")
D4:AddTrans("esMX", "LID_D4ERR_COPYTITLE", "Copiar informe de error")
D4:AddTrans("esMX", "LID_D4ERR_DEVCOMP", "Compartimento Dev")
D4:AddTrans("esMX", "LID_D4ERR_DEVMMBTN", "Botón Dev del minimapa")
D4:AddTrans("esMX", "LID_D4ERR_DEVNOPULL", "La solicitud de red está restringida a personajes de desarrollador autorizados.")
D4:AddTrans("esMX", "LID_D4ERR_DEVTITLE", "Bandeja de errores Dev de D4KiR")
D4:AddTrans("esMX", "LID_D4ERR_DISCORD", "Reportar en Discord:")
D4:AddTrans("esMX", "LID_D4ERR_EMPTY", "No hay errores registrados.")
D4:AddTrans("esMX", "LID_D4ERR_IGNORE", "Listo")
D4:AddTrans("esMX", "LID_D4ERR_LATESTONLY", "Solo última versión")
D4:AddTrans("esMX", "LID_D4ERR_MMBTN", "Botón del minimapa (con errores)")
D4:AddTrans("esMX", "LID_D4ERR_OTHER", "Otros")
D4:AddTrans("esMX", "LID_D4ERR_PLAYERS", "%d jugadores")
D4:AddTrans("esMX", "LID_D4ERR_PULL", "Pedir errores")
D4:AddTrans("esMX", "LID_D4ERR_PULLCOOLDOWN", "Solicitud en reutilización (%ds).")
D4:AddTrans("esMX", "LID_D4ERR_PULLSENT", "Informes de error solicitados.")
D4:AddTrans("esMX", "LID_D4ERR_PWENTER", "Ingresa la contraseña de desarrollador:")
D4:AddTrans("esMX", "LID_D4ERR_PWUNLOCK", "Desbloquear")
D4:AddTrans("esMX", "LID_D4ERR_PWWRONG", "Contraseña incorrecta.")
D4:AddTrans("esMX", "LID_D4ERR_RESETIGN", "Restablecer ignorados")
D4:AddTrans("esMX", "LID_D4ERR_RESTORE", "Restaurar")
D4:AddTrans("esMX", "LID_D4ERR_SENT", "Enviado")
D4:AddTrans("esMX", "LID_D4ERR_SESSION_CUR", "Sesión actual")
D4:AddTrans("esMX", "LID_D4ERR_SESSION_OLD", "Sesión anterior")
D4:AddTrans("esMX", "LID_D4ERR_SUPPRESSBLIZZ", "Ocultar ventana de errores de Blizzard")
D4:AddTrans("esMX", "LID_D4ERR_TIME", "Hora")
D4:AddTrans("esMX", "LID_D4ERR_TITLE", "Registro de errores de D4KiR")
D4:AddTrans("esMX", "LID_D4ERR_TTDEV", "Abrir informes de error recibidos")
D4:AddTrans("esMX", "LID_D4ERR_TTUSER", "Abrir errores de addons capturados")
D4:AddTrans("esMX", "LID_D4VER_OUTDATED_NOTICE", "Aviso: Tu versión (v%s) está obsoleta y ya no es compatible (requerida: v%s+). %s Por favor, actualiza el addon.")
D4:AddTrans("esMX", "LID_D4VER_REASON_BROKEN", "Esta versión tiene un problema crítico.")
D4:AddTrans("esMX", "LID_D4VER_REASON_OUTDATED", "Esta versión está obsoleta.")
D4:AddTrans("esMX", "LID_D4VER_REASON_SYNC", "La sincronización está bloqueada para esta versión.")
D4:AddTrans("esMX", "LID_D4VER_REASON_UNSUPPORTED", "Esta versión ya no es compatible.")
D4:AddTrans("esMX", "LID_DEFAULT", "Predeterminado")
D4:AddTrans("esMX", "LID_GUILDINVITECOPYHINT", "Presiona Ctrl+C para copiar, pégalo en el chat y presiona Intro.")
D4:AddTrans("esMX", "LID_GUILDINVITETITLE", "Invitación de hermandad")
D4:AddTrans("esMX", "LID_HIDEMINIMAPBUTTON", "Ocultar botón del minimapa")
D4:AddTrans("esMX", "LID_LEFTCLICK", "Clic izquierdo")
D4:AddTrans("esMX", "LID_MIDDLECLICK", "Clic central")
D4:AddTrans("esMX", "LID_MMBTNAUTOHIDE", "Ocultar automáticamente los botones del minimapa")
D4:AddTrans("esMX", "LID_MMBTNAUTOHIDEOFF", "Ocultación automática de los botones del minimapa desactivada (todos los addons).")
D4:AddTrans("esMX", "LID_MMBTNAUTOHIDEON", "Ocultación automática de los botones del minimapa activada (todos los addons).")
D4:AddTrans("esMX", "LID_OPENSETTINGS", "Abrir ajustes")
D4:AddTrans("esMX", "LID_RIGHTCLICK", "Clic derecho")
D4:AddTrans("esMX", "LID_SHIFTLEFTCLICK", "Shift + clic izquierdo")
D4:AddTrans("esMX", "LID_SHIFTMIDDLECLICK", "Shift + clic central")
D4:AddTrans("esMX", "LID_SHIFTRIGHTCLICK", "Shift + clic derecho")
D4:AddTrans("frFR", "LID_ALTLEFTCLICK", "Alt + clic gauche")
D4:AddTrans("frFR", "LID_ALTMIDDLECLICK", "Alt + clic molette")
D4:AddTrans("frFR", "LID_ALTRIGHTCLICK", "Alt + clic droit")
D4:AddTrans("frFR", "LID_CTRLLEFTCLICK", "Ctrl + clic gauche")
D4:AddTrans("frFR", "LID_CTRLMIDDLECLICK", "Ctrl + clic molette")
D4:AddTrans("frFR", "LID_CTRLRIGHTCLICK", "Ctrl + clic droit")
D4:AddTrans("frFR", "LID_D4ERR_ALLCOPY", "Tout copier")
D4:AddTrans("frFR", "LID_D4ERR_ARCHIVE", "Archives")
D4:AddTrans("frFR", "LID_D4ERR_ARCHIVEEMPTY", "Les archives sont vides (conservées 7 jours).")
D4:AddTrans("frFR", "LID_D4ERR_CLEAR", "Effacer")
D4:AddTrans("frFR", "LID_D4ERR_CLEARALL", "Tout effacer")
D4:AddTrans("frFR", "LID_D4ERR_CLEARARCHIVE", "Vider les archives")
D4:AddTrans("frFR", "LID_D4ERR_CLEARTAB", "Effacer l'onglet")
D4:AddTrans("frFR", "LID_D4ERR_CLOSE", "Fermer")
D4:AddTrans("frFR", "LID_D4ERR_COMP", "Compartiment d'addons")
D4:AddTrans("frFR", "LID_D4ERR_COPY", "Copier")
D4:AddTrans("frFR", "LID_D4ERR_COPYHINT", "Appuyez sur Ctrl+C pour copier le rapport d'erreur.")
D4:AddTrans("frFR", "LID_D4ERR_COPYTAB", "Copier l'onglet")
D4:AddTrans("frFR", "LID_D4ERR_COPYTITLE", "Copier le rapport d'erreur")
D4:AddTrans("frFR", "LID_D4ERR_DEVCOMP", "Compartiment Dev")
D4:AddTrans("frFR", "LID_D4ERR_DEVMMBTN", "Bouton Dev minicarte")
D4:AddTrans("frFR", "LID_D4ERR_DEVNOPULL", "La récupération réseau est réservée aux personnages développeur autorisés.")
D4:AddTrans("frFR", "LID_D4ERR_DEVTITLE", "Boîte d'erreurs Dev D4KiR")
D4:AddTrans("frFR", "LID_D4ERR_DISCORD", "Signaler sur Discord :")
D4:AddTrans("frFR", "LID_D4ERR_EMPTY", "Aucune erreur enregistrée.")
D4:AddTrans("frFR", "LID_D4ERR_IGNORE", "Terminé")
D4:AddTrans("frFR", "LID_D4ERR_LATESTONLY", "Dernière version uniquement")
D4:AddTrans("frFR", "LID_D4ERR_MMBTN", "Bouton minicarte (si erreurs)")
D4:AddTrans("frFR", "LID_D4ERR_OTHER", "Autres")
D4:AddTrans("frFR", "LID_D4ERR_PLAYERS", "%d joueurs")
D4:AddTrans("frFR", "LID_D4ERR_PULL", "Récupérer erreurs")
D4:AddTrans("frFR", "LID_D4ERR_PULLCOOLDOWN", "Récupération en recharge (%ds).")
D4:AddTrans("frFR", "LID_D4ERR_PULLSENT", "Rapports d'erreur demandés.")
D4:AddTrans("frFR", "LID_D4ERR_PWENTER", "Mot de passe développeur :")
D4:AddTrans("frFR", "LID_D4ERR_PWUNLOCK", "Déverrouiller")
D4:AddTrans("frFR", "LID_D4ERR_PWWRONG", "Mot de passe incorrect.")
D4:AddTrans("frFR", "LID_D4ERR_RESETIGN", "Réinitialiser ignorés")
D4:AddTrans("frFR", "LID_D4ERR_RESTORE", "Restaurer")
D4:AddTrans("frFR", "LID_D4ERR_SENT", "Envoyé")
D4:AddTrans("frFR", "LID_D4ERR_SESSION_CUR", "Session actuelle")
D4:AddTrans("frFR", "LID_D4ERR_SESSION_OLD", "Session précédente")
D4:AddTrans("frFR", "LID_D4ERR_SUPPRESSBLIZZ", "Masquer la fenêtre d'erreur Blizzard")
D4:AddTrans("frFR", "LID_D4ERR_TIME", "Heure")
D4:AddTrans("frFR", "LID_D4ERR_TITLE", "Journal d'erreurs D4KiR")
D4:AddTrans("frFR", "LID_D4ERR_TTDEV", "Ouvrir les rapports d'erreur reçus")
D4:AddTrans("frFR", "LID_D4ERR_TTUSER", "Ouvrir les erreurs d'addons capturées")
D4:AddTrans("frFR", "LID_D4VER_OUTDATED_NOTICE", "Avertissement : Votre version (v%s) est obsolète et n'est plus prise en charge (requise : v%s+). %s Veuillez mettre à jour l'addon.")
D4:AddTrans("frFR", "LID_D4VER_REASON_BROKEN", "Cette version présente un problème critique.")
D4:AddTrans("frFR", "LID_D4VER_REASON_OUTDATED", "Cette version est obsolète.")
D4:AddTrans("frFR", "LID_D4VER_REASON_SYNC", "La synchronisation est bloquée pour cette version.")
D4:AddTrans("frFR", "LID_D4VER_REASON_UNSUPPORTED", "Cette version n'est plus prise en charge.")
D4:AddTrans("frFR", "LID_DEFAULT", "Défaut")
D4:AddTrans("frFR", "LID_GUILDINVITECOPYHINT", "Appuyez sur Ctrl+C pour copier, collez dans le chat puis appuyez sur Entrée.")
D4:AddTrans("frFR", "LID_GUILDINVITETITLE", "Invitation de guilde")
D4:AddTrans("frFR", "LID_HIDEMINIMAPBUTTON", "Masquer le bouton de la minicarte")
D4:AddTrans("frFR", "LID_LEFTCLICK", "Clic gauche")
D4:AddTrans("frFR", "LID_MIDDLECLICK", "Clic molette")
D4:AddTrans("frFR", "LID_MMBTNAUTOHIDE", "Masquer automatiquement les boutons de la minicarte")
D4:AddTrans("frFR", "LID_MMBTNAUTOHIDEOFF", "Masquage automatique des boutons de la minicarte désactivé (tous les addons).")
D4:AddTrans("frFR", "LID_MMBTNAUTOHIDEON", "Masquage automatique des boutons de la minicarte activé (tous les addons).")
D4:AddTrans("frFR", "LID_OPENSETTINGS", "Ouvrir les paramètres")
D4:AddTrans("frFR", "LID_RIGHTCLICK", "Clic droit")
D4:AddTrans("frFR", "LID_SHIFTLEFTCLICK", "Shift + clic gauche")
D4:AddTrans("frFR", "LID_SHIFTMIDDLECLICK", "Shift + clic molette")
D4:AddTrans("frFR", "LID_SHIFTRIGHTCLICK", "Shift + clic droit")
D4:AddTrans("itIT", "LID_ALTLEFTCLICK", "Alt + clic sinistro")
D4:AddTrans("itIT", "LID_ALTMIDDLECLICK", "Alt + clic centrale")
D4:AddTrans("itIT", "LID_ALTRIGHTCLICK", "Alt + clic destro")
D4:AddTrans("itIT", "LID_CTRLLEFTCLICK", "Ctrl + clic sinistro")
D4:AddTrans("itIT", "LID_CTRLMIDDLECLICK", "Ctrl + clic centrale")
D4:AddTrans("itIT", "LID_CTRLRIGHTCLICK", "Ctrl + clic destro")
D4:AddTrans("itIT", "LID_D4ERR_ALLCOPY", "Copia tutto")
D4:AddTrans("itIT", "LID_D4ERR_ARCHIVE", "Archivio")
D4:AddTrans("itIT", "LID_D4ERR_ARCHIVEEMPTY", "L'archivio è vuoto (voci conservate per 7 giorni).")
D4:AddTrans("itIT", "LID_D4ERR_CLEAR", "Pulisci")
D4:AddTrans("itIT", "LID_D4ERR_CLEARALL", "Pulisci tutto")
D4:AddTrans("itIT", "LID_D4ERR_CLEARARCHIVE", "Svuota archivio")
D4:AddTrans("itIT", "LID_D4ERR_CLEARTAB", "Pulisci scheda")
D4:AddTrans("itIT", "LID_D4ERR_CLOSE", "Chiudi")
D4:AddTrans("itIT", "LID_D4ERR_COMP", "Scomparto addon")
D4:AddTrans("itIT", "LID_D4ERR_COPY", "Copia")
D4:AddTrans("itIT", "LID_D4ERR_COPYHINT", "Premi Ctrl+C per copiare il rapporto di errore.")
D4:AddTrans("itIT", "LID_D4ERR_COPYTAB", "Copia scheda")
D4:AddTrans("itIT", "LID_D4ERR_COPYTITLE", "Copia rapporto di errore")
D4:AddTrans("itIT", "LID_D4ERR_DEVCOMP", "Scomparto Dev")
D4:AddTrans("itIT", "LID_D4ERR_DEVMMBTN", "Pulsante Dev minimappa")
D4:AddTrans("itIT", "LID_D4ERR_DEVNOPULL", "La richiesta di rete è riservata ai personaggi sviluppatore autorizzati.")
D4:AddTrans("itIT", "LID_D4ERR_DEVTITLE", "Posta errori Dev D4KiR")
D4:AddTrans("itIT", "LID_D4ERR_DISCORD", "Segnala su Discord:")
D4:AddTrans("itIT", "LID_D4ERR_EMPTY", "Nessun errore registrato.")
D4:AddTrans("itIT", "LID_D4ERR_IGNORE", "Fatto")
D4:AddTrans("itIT", "LID_D4ERR_LATESTONLY", "Solo ultima versione")
D4:AddTrans("itIT", "LID_D4ERR_MMBTN", "Pulsante minimappa (con errori)")
D4:AddTrans("itIT", "LID_D4ERR_OTHER", "Altri")
D4:AddTrans("itIT", "LID_D4ERR_PLAYERS", "%d giocatori")
D4:AddTrans("itIT", "LID_D4ERR_PULL", "Richiedi errori")
D4:AddTrans("itIT", "LID_D4ERR_PULLCOOLDOWN", "Richiesta in recupero (%ds).")
D4:AddTrans("itIT", "LID_D4ERR_PULLSENT", "Rapporti di errore richiesti.")
D4:AddTrans("itIT", "LID_D4ERR_PWENTER", "Inserisci la password sviluppatore:")
D4:AddTrans("itIT", "LID_D4ERR_PWUNLOCK", "Sblocca")
D4:AddTrans("itIT", "LID_D4ERR_PWWRONG", "Password non valida.")
D4:AddTrans("itIT", "LID_D4ERR_RESETIGN", "Ripristina ignorati")
D4:AddTrans("itIT", "LID_D4ERR_RESTORE", "Ripristina")
D4:AddTrans("itIT", "LID_D4ERR_SENT", "Inviato")
D4:AddTrans("itIT", "LID_D4ERR_SESSION_CUR", "Sessione attuale")
D4:AddTrans("itIT", "LID_D4ERR_SESSION_OLD", "Sessione precedente")
D4:AddTrans("itIT", "LID_D4ERR_SUPPRESSBLIZZ", "Nascondi finestra errori Blizzard")
D4:AddTrans("itIT", "LID_D4ERR_TIME", "Ora")
D4:AddTrans("itIT", "LID_D4ERR_TITLE", "Registro errori D4KiR")
D4:AddTrans("itIT", "LID_D4ERR_TTDEV", "Apri i rapporti di errore ricevuti")
D4:AddTrans("itIT", "LID_D4ERR_TTUSER", "Apri gli errori addon registrati")
D4:AddTrans("itIT", "LID_D4VER_OUTDATED_NOTICE", "Avviso: La tua versione (v%s) è obsoleta e non è più supportata (richiesta: v%s+). %s Aggiorna l'addon.")
D4:AddTrans("itIT", "LID_D4VER_REASON_BROKEN", "Questa versione ha un problema critico.")
D4:AddTrans("itIT", "LID_D4VER_REASON_OUTDATED", "Questa versione è obsoleta.")
D4:AddTrans("itIT", "LID_D4VER_REASON_SYNC", "La sincronizzazione è bloccata per questa versione.")
D4:AddTrans("itIT", "LID_D4VER_REASON_UNSUPPORTED", "Questa versione non è più supportata.")
D4:AddTrans("itIT", "LID_DEFAULT", "Predefinito")
D4:AddTrans("itIT", "LID_GUILDINVITECOPYHINT", "Premi Ctrl+C per copiare, incolla in chat e premi Invio.")
D4:AddTrans("itIT", "LID_GUILDINVITETITLE", "Invito di gilda")
D4:AddTrans("itIT", "LID_HIDEMINIMAPBUTTON", "Nascondi pulsante minimappa")
D4:AddTrans("itIT", "LID_LEFTCLICK", "Clic sinistro")
D4:AddTrans("itIT", "LID_MIDDLECLICK", "Clic centrale")
D4:AddTrans("itIT", "LID_MMBTNAUTOHIDE", "Nascondi automaticamente i pulsanti della minimappa")
D4:AddTrans("itIT", "LID_MMBTNAUTOHIDEOFF", "Occultamento automatico dei pulsanti della minimappa disattivato (tutti gli addon).")
D4:AddTrans("itIT", "LID_MMBTNAUTOHIDEON", "Occultamento automatico dei pulsanti della minimappa attivato (tutti gli addon).")
D4:AddTrans("itIT", "LID_OPENSETTINGS", "Apri impostazioni")
D4:AddTrans("itIT", "LID_RIGHTCLICK", "Clic destro")
D4:AddTrans("itIT", "LID_SHIFTLEFTCLICK", "Shift + clic sinistro")
D4:AddTrans("itIT", "LID_SHIFTMIDDLECLICK", "Shift + clic centrale")
D4:AddTrans("itIT", "LID_SHIFTRIGHTCLICK", "Shift + clic destro")
D4:AddTrans("koKR", "LID_ALTLEFTCLICK", "Alt + 왼쪽 클릭")
D4:AddTrans("koKR", "LID_ALTMIDDLECLICK", "Alt + 가운데 클릭")
D4:AddTrans("koKR", "LID_ALTRIGHTCLICK", "Alt + 오른쪽 클릭")
D4:AddTrans("koKR", "LID_CTRLLEFTCLICK", "Ctrl + 왼쪽 클릭")
D4:AddTrans("koKR", "LID_CTRLMIDDLECLICK", "Ctrl + 가운데 클릭")
D4:AddTrans("koKR", "LID_CTRLRIGHTCLICK", "Ctrl + 오른쪽 클릭")
D4:AddTrans("koKR", "LID_D4ERR_ALLCOPY", "모두 복사")
D4:AddTrans("koKR", "LID_D4ERR_ARCHIVE", "보관함")
D4:AddTrans("koKR", "LID_D4ERR_ARCHIVEEMPTY", "보관함이 비어 있습니다 (7일간 보관됨).")
D4:AddTrans("koKR", "LID_D4ERR_CLEAR", "지우기")
D4:AddTrans("koKR", "LID_D4ERR_CLEARALL", "모두 지우기")
D4:AddTrans("koKR", "LID_D4ERR_CLEARARCHIVE", "보관함 비우기")
D4:AddTrans("koKR", "LID_D4ERR_CLEARTAB", "탭 지우기")
D4:AddTrans("koKR", "LID_D4ERR_CLOSE", "닫기")
D4:AddTrans("koKR", "LID_D4ERR_COMP", "애드온 보관함")
D4:AddTrans("koKR", "LID_D4ERR_COPY", "복사")
D4:AddTrans("koKR", "LID_D4ERR_COPYHINT", "Ctrl+C를 눌러 오류 보고서를 복사하세요.")
D4:AddTrans("koKR", "LID_D4ERR_COPYTAB", "탭 복사")
D4:AddTrans("koKR", "LID_D4ERR_COPYTITLE", "오류 보고서 복사")
D4:AddTrans("koKR", "LID_D4ERR_DEVCOMP", "Dev 애드온 보관함")
D4:AddTrans("koKR", "LID_D4ERR_DEVMMBTN", "Dev 미니맵 버튼")
D4:AddTrans("koKR", "LID_D4ERR_DEVNOPULL", "네트워크 수집은 허용된 개발자 캐릭터만 사용할 수 있습니다.")
D4:AddTrans("koKR", "LID_D4ERR_DEVTITLE", "D4KiR 개발자 오류 수신함")
D4:AddTrans("koKR", "LID_D4ERR_DISCORD", "Discord에 제보:")
D4:AddTrans("koKR", "LID_D4ERR_EMPTY", "기록된 오류가 없습니다.")
D4:AddTrans("koKR", "LID_D4ERR_IGNORE", "완료")
D4:AddTrans("koKR", "LID_D4ERR_LATESTONLY", "최신 버전만")
D4:AddTrans("koKR", "LID_D4ERR_MMBTN", "미니맵 버튼 (오류 시)")
D4:AddTrans("koKR", "LID_D4ERR_OTHER", "기타")
D4:AddTrans("koKR", "LID_D4ERR_PLAYERS", "%d명")
D4:AddTrans("koKR", "LID_D4ERR_PULL", "오류 가져오기")
D4:AddTrans("koKR", "LID_D4ERR_PULLCOOLDOWN", "가져오기 재사용 대기시간 (%ds).")
D4:AddTrans("koKR", "LID_D4ERR_PULLSENT", "오류 보고서를 요청했습니다.")
D4:AddTrans("koKR", "LID_D4ERR_PWENTER", "개발자 비밀번호 입력:")
D4:AddTrans("koKR", "LID_D4ERR_PWUNLOCK", "잠금 해제")
D4:AddTrans("koKR", "LID_D4ERR_PWWRONG", "비밀번호가 올바르지 않습니다.")
D4:AddTrans("koKR", "LID_D4ERR_RESETIGN", "무시 목록 초기화")
D4:AddTrans("koKR", "LID_D4ERR_RESTORE", "복원")
D4:AddTrans("koKR", "LID_D4ERR_SENT", "전송됨")
D4:AddTrans("koKR", "LID_D4ERR_SESSION_CUR", "현재 세션")
D4:AddTrans("koKR", "LID_D4ERR_SESSION_OLD", "이전 세션")
D4:AddTrans("koKR", "LID_D4ERR_SUPPRESSBLIZZ", "블리자드 오류 창 숨기기")
D4:AddTrans("koKR", "LID_D4ERR_TIME", "시간")
D4:AddTrans("koKR", "LID_D4ERR_TITLE", "D4KiR 오류 기록")
D4:AddTrans("koKR", "LID_D4ERR_TTDEV", "수신된 개발자 오류 보고서 열기")
D4:AddTrans("koKR", "LID_D4ERR_TTUSER", "기록된 애드온 오류 열기")
D4:AddTrans("koKR", "LID_D4VER_OUTDATED_NOTICE", "경고: 현재 버전(v%s)은 오래되어 더 이상 지원되지 않습니다(필수: v%s+). %s 애드온을 업데이트하세요.")
D4:AddTrans("koKR", "LID_D4VER_REASON_BROKEN", "이 버전에는 심각한 문제가 있습니다.")
D4:AddTrans("koKR", "LID_D4VER_REASON_OUTDATED", "이 버전은 오래되었습니다.")
D4:AddTrans("koKR", "LID_D4VER_REASON_SYNC", "이 버전에서는 동기화가 차단되었습니다.")
D4:AddTrans("koKR", "LID_D4VER_REASON_UNSUPPORTED", "이 버전은 더 이상 지원되지 않습니다.")
D4:AddTrans("koKR", "LID_DEFAULT", "기본값")
D4:AddTrans("koKR", "LID_GUILDINVITECOPYHINT", "Ctrl+C로 복사한 뒤 채팅창에 붙여넣고 Enter를 누르세요.")
D4:AddTrans("koKR", "LID_GUILDINVITETITLE", "길드 초대")
D4:AddTrans("koKR", "LID_HIDEMINIMAPBUTTON", "미니맵 버튼 숨기기")
D4:AddTrans("koKR", "LID_LEFTCLICK", "왼쪽 클릭")
D4:AddTrans("koKR", "LID_MIDDLECLICK", "가운데 클릭")
D4:AddTrans("koKR", "LID_MMBTNAUTOHIDE", "미니맵 버튼 자동 숨기기")
D4:AddTrans("koKR", "LID_MMBTNAUTOHIDEOFF", "미니맵 버튼 자동 숨기기 비활성화 (모든 애드온).")
D4:AddTrans("koKR", "LID_MMBTNAUTOHIDEON", "미니맵 버튼 자동 숨기기 활성화 (모든 애드온).")
D4:AddTrans("koKR", "LID_OPENSETTINGS", "설정 열기")
D4:AddTrans("koKR", "LID_RIGHTCLICK", "오른쪽 클릭")
D4:AddTrans("koKR", "LID_SHIFTLEFTCLICK", "Shift + 왼쪽 클릭")
D4:AddTrans("koKR", "LID_SHIFTMIDDLECLICK", "Shift + 가운데 클릭")
D4:AddTrans("koKR", "LID_SHIFTRIGHTCLICK", "Shift + 오른쪽 클릭")
D4:AddTrans("ptBR", "LID_ALTLEFTCLICK", "Alt + clique esquerdo")
D4:AddTrans("ptBR", "LID_ALTMIDDLECLICK", "Alt + clique do meio")
D4:AddTrans("ptBR", "LID_ALTRIGHTCLICK", "Alt + clique direito")
D4:AddTrans("ptBR", "LID_CTRLLEFTCLICK", "Ctrl + clique esquerdo")
D4:AddTrans("ptBR", "LID_CTRLMIDDLECLICK", "Ctrl + clique do meio")
D4:AddTrans("ptBR", "LID_CTRLRIGHTCLICK", "Ctrl + clique direito")
D4:AddTrans("ptBR", "LID_D4ERR_ALLCOPY", "Copiar tudo")
D4:AddTrans("ptBR", "LID_D4ERR_ARCHIVE", "Arquivo")
D4:AddTrans("ptBR", "LID_D4ERR_ARCHIVEEMPTY", "O arquivo está vazio (itens mantidos por 7 dias).")
D4:AddTrans("ptBR", "LID_D4ERR_CLEAR", "Limpar")
D4:AddTrans("ptBR", "LID_D4ERR_CLEARALL", "Limpar tudo")
D4:AddTrans("ptBR", "LID_D4ERR_CLEARARCHIVE", "Limpar arquivo")
D4:AddTrans("ptBR", "LID_D4ERR_CLEARTAB", "Limpar aba")
D4:AddTrans("ptBR", "LID_D4ERR_CLOSE", "Fechar")
D4:AddTrans("ptBR", "LID_D4ERR_COMP", "Compartimento de addons")
D4:AddTrans("ptBR", "LID_D4ERR_COPY", "Copiar")
D4:AddTrans("ptBR", "LID_D4ERR_COPYHINT", "Pressione Ctrl+C para copiar o relatório de erro.")
D4:AddTrans("ptBR", "LID_D4ERR_COPYTAB", "Copiar aba")
D4:AddTrans("ptBR", "LID_D4ERR_COPYTITLE", "Copiar relatório de erro")
D4:AddTrans("ptBR", "LID_D4ERR_DEVCOMP", "Compartimento Dev")
D4:AddTrans("ptBR", "LID_D4ERR_DEVMMBTN", "Botão Dev do minimapa")
D4:AddTrans("ptBR", "LID_D4ERR_DEVNOPULL", "A coleta pela rede é restrita a personagens de desenvolvedor autorizados.")
D4:AddTrans("ptBR", "LID_D4ERR_DEVTITLE", "Caixa de erros Dev D4KiR")
D4:AddTrans("ptBR", "LID_D4ERR_DISCORD", "Reportar no Discord:")
D4:AddTrans("ptBR", "LID_D4ERR_EMPTY", "Nenhum erro registrado.")
D4:AddTrans("ptBR", "LID_D4ERR_IGNORE", "Concluído")
D4:AddTrans("ptBR", "LID_D4ERR_LATESTONLY", "Apenas versão mais recente")
D4:AddTrans("ptBR", "LID_D4ERR_MMBTN", "Botão do minimapa (com erros)")
D4:AddTrans("ptBR", "LID_D4ERR_OTHER", "Outros")
D4:AddTrans("ptBR", "LID_D4ERR_PLAYERS", "%d jogadores")
D4:AddTrans("ptBR", "LID_D4ERR_PULL", "Buscar erros")
D4:AddTrans("ptBR", "LID_D4ERR_PULLCOOLDOWN", "Busca em recarga (%ds).")
D4:AddTrans("ptBR", "LID_D4ERR_PULLSENT", "Relatórios de erro solicitados.")
D4:AddTrans("ptBR", "LID_D4ERR_PWENTER", "Digite a senha de desenvolvedor:")
D4:AddTrans("ptBR", "LID_D4ERR_PWUNLOCK", "Desbloquear")
D4:AddTrans("ptBR", "LID_D4ERR_PWWRONG", "Senha inválida.")
D4:AddTrans("ptBR", "LID_D4ERR_RESETIGN", "Redefinir ignorados")
D4:AddTrans("ptBR", "LID_D4ERR_RESTORE", "Restaurar")
D4:AddTrans("ptBR", "LID_D4ERR_SENT", "Enviado")
D4:AddTrans("ptBR", "LID_D4ERR_SESSION_CUR", "Sessão atual")
D4:AddTrans("ptBR", "LID_D4ERR_SESSION_OLD", "Sessão anterior")
D4:AddTrans("ptBR", "LID_D4ERR_SUPPRESSBLIZZ", "Ocultar janela de erro da Blizzard")
D4:AddTrans("ptBR", "LID_D4ERR_TIME", "Hora")
D4:AddTrans("ptBR", "LID_D4ERR_TITLE", "Registro de erros D4KiR")
D4:AddTrans("ptBR", "LID_D4ERR_TTDEV", "Abrir relatórios de erro recebidos")
D4:AddTrans("ptBR", "LID_D4ERR_TTUSER", "Abrir erros de addons capturados")
D4:AddTrans("ptBR", "LID_D4VER_OUTDATED_NOTICE", "Aviso: Sua versão (v%s) está desatualizada e não é mais suportada (necessária: v%s+). %s Por favor, atualize o addon.")
D4:AddTrans("ptBR", "LID_D4VER_REASON_BROKEN", "Esta versão possui um problema crítico.")
D4:AddTrans("ptBR", "LID_D4VER_REASON_OUTDATED", "Esta versão está desatualizada.")
D4:AddTrans("ptBR", "LID_D4VER_REASON_SYNC", "A sincronização está bloqueada para esta versão.")
D4:AddTrans("ptBR", "LID_D4VER_REASON_UNSUPPORTED", "Esta versão não é mais suportada.")
D4:AddTrans("ptBR", "LID_DEFAULT", "Padrão")
D4:AddTrans("ptBR", "LID_GUILDINVITECOPYHINT", "Pressione Ctrl+C para copiar, cole no chat e pressione Enter.")
D4:AddTrans("ptBR", "LID_GUILDINVITETITLE", "Convite de guilda")
D4:AddTrans("ptBR", "LID_HIDEMINIMAPBUTTON", "Ocultar botão do minimapa")
D4:AddTrans("ptBR", "LID_LEFTCLICK", "Clique esquerdo")
D4:AddTrans("ptBR", "LID_MIDDLECLICK", "Clique do meio")
D4:AddTrans("ptBR", "LID_MMBTNAUTOHIDE", "Ocultar automaticamente os botões do minimapa")
D4:AddTrans("ptBR", "LID_MMBTNAUTOHIDEOFF", "Ocultação automática dos botões do minimapa desativada (todos os addons).")
D4:AddTrans("ptBR", "LID_MMBTNAUTOHIDEON", "Ocultação automática dos botões do minimapa ativada (todos os addons).")
D4:AddTrans("ptBR", "LID_OPENSETTINGS", "Abrir configurações")
D4:AddTrans("ptBR", "LID_RIGHTCLICK", "Clique direito")
D4:AddTrans("ptBR", "LID_SHIFTLEFTCLICK", "Shift + clique esquerdo")
D4:AddTrans("ptBR", "LID_SHIFTMIDDLECLICK", "Shift + clique do meio")
D4:AddTrans("ptBR", "LID_SHIFTRIGHTCLICK", "Shift + clique direito")
D4:AddTrans("ruRU", "LID_ALTLEFTCLICK", "Alt + ЛКМ")
D4:AddTrans("ruRU", "LID_ALTMIDDLECLICK", "Alt + Middleclick")
D4:AddTrans("ruRU", "LID_ALTRIGHTCLICK", "Alt + ПКМ")
D4:AddTrans("ruRU", "LID_CTRLLEFTCLICK", "Ctrl + ЛКМ")
D4:AddTrans("ruRU", "LID_CTRLMIDDLECLICK", "Ctrl + Middleclick")
D4:AddTrans("ruRU", "LID_CTRLRIGHTCLICK", "Ctrl + ПКМ")
D4:AddTrans("ruRU", "LID_D4ERR_ALLCOPY", "Копировать все")
D4:AddTrans("ruRU", "LID_D4ERR_ARCHIVE", "Архив")
D4:AddTrans("ruRU", "LID_D4ERR_ARCHIVEEMPTY", "Архив пуст (записи хранятся 7 дней).")
D4:AddTrans("ruRU", "LID_D4ERR_CLEAR", "Очистить")
D4:AddTrans("ruRU", "LID_D4ERR_CLEARALL", "Очистить всё")
D4:AddTrans("ruRU", "LID_D4ERR_CLEARARCHIVE", "Очистить архив")
D4:AddTrans("ruRU", "LID_D4ERR_CLEARTAB", "Очистить вкладку")
D4:AddTrans("ruRU", "LID_D4ERR_CLOSE", "Закрыть")
D4:AddTrans("ruRU", "LID_D4ERR_COMP", "Меню аддонов")
D4:AddTrans("ruRU", "LID_D4ERR_COPY", "Копировать")
D4:AddTrans("ruRU", "LID_D4ERR_COPYHINT", "Нажмите Ctrl+C, чтобы скопировать отчет об ошибке.")
D4:AddTrans("ruRU", "LID_D4ERR_COPYTAB", "Копировать вкладку")
D4:AddTrans("ruRU", "LID_D4ERR_COPYTITLE", "Копировать отчет об ошибке")
D4:AddTrans("ruRU", "LID_D4ERR_DEVCOMP", "Dev меню аддонов")
D4:AddTrans("ruRU", "LID_D4ERR_DEVMMBTN", "Dev кнопка миникарты")
D4:AddTrans("ruRU", "LID_D4ERR_DEVNOPULL", "Сетевой запрос доступен только разрешенным персонажам разработчика.")
D4:AddTrans("ruRU", "LID_D4ERR_DEVTITLE", "Входящие ошибки Dev D4KiR")
D4:AddTrans("ruRU", "LID_D4ERR_DISCORD", "Сообщить в Discord:")
D4:AddTrans("ruRU", "LID_D4ERR_EMPTY", "Ошибок не зафиксировано.")
D4:AddTrans("ruRU", "LID_D4ERR_IGNORE", "Готово")
D4:AddTrans("ruRU", "LID_D4ERR_LATESTONLY", "Только последняя версия")
D4:AddTrans("ruRU", "LID_D4ERR_MMBTN", "Кнопка миникарты (при ошибках)")
D4:AddTrans("ruRU", "LID_D4ERR_OTHER", "Другие")
D4:AddTrans("ruRU", "LID_D4ERR_PLAYERS", "%d игроков")
D4:AddTrans("ruRU", "LID_D4ERR_PULL", "Запросить ошибки")
D4:AddTrans("ruRU", "LID_D4ERR_PULLCOOLDOWN", "Запрос на перезарядке (%ds).")
D4:AddTrans("ruRU", "LID_D4ERR_PULLSENT", "Запрос отчетов отправлен.")
D4:AddTrans("ruRU", "LID_D4ERR_PWENTER", "Введите пароль разработчика:")
D4:AddTrans("ruRU", "LID_D4ERR_PWUNLOCK", "Разблокировать")
D4:AddTrans("ruRU", "LID_D4ERR_PWWRONG", "Неверный пароль.")
D4:AddTrans("ruRU", "LID_D4ERR_RESETIGN", "Сбросить игнор")
D4:AddTrans("ruRU", "LID_D4ERR_RESTORE", "Восстановить")
D4:AddTrans("ruRU", "LID_D4ERR_SENT", "Отправлено")
D4:AddTrans("ruRU", "LID_D4ERR_SESSION_CUR", "Текущая сессия")
D4:AddTrans("ruRU", "LID_D4ERR_SESSION_OLD", "Прошлая сессия")
D4:AddTrans("ruRU", "LID_D4ERR_SUPPRESSBLIZZ", "Скрывать окно ошибок Blizzard")
D4:AddTrans("ruRU", "LID_D4ERR_TIME", "Время")
D4:AddTrans("ruRU", "LID_D4ERR_TITLE", "Журнал ошибок D4KiR")
D4:AddTrans("ruRU", "LID_D4ERR_TTDEV", "Открыть полученные отчеты об ошибках")
D4:AddTrans("ruRU", "LID_D4ERR_TTUSER", "Открыть записанные ошибки аддонов")
D4:AddTrans("ruRU", "LID_D4VER_OUTDATED_NOTICE", "Внимание: ваша версия (v%s) устарела и больше не поддерживается (требуется: v%s+). %s Пожалуйста, обновите аддон.")
D4:AddTrans("ruRU", "LID_D4VER_REASON_BROKEN", "В этой версии есть критическая проблема.")
D4:AddTrans("ruRU", "LID_D4VER_REASON_OUTDATED", "Эта версия устарела.")
D4:AddTrans("ruRU", "LID_D4VER_REASON_SYNC", "Синхронизация для этой версии заблокирована.")
D4:AddTrans("ruRU", "LID_D4VER_REASON_UNSUPPORTED", "Эта версия больше не поддерживается.")
D4:AddTrans("ruRU", "LID_DEFAULT", "По умолчанию")
D4:AddTrans("ruRU", "LID_GUILDINVITECOPYHINT", "Нажмите Ctrl+C для копирования, вставьте в чат и нажмите Enter.")
D4:AddTrans("ruRU", "LID_GUILDINVITETITLE", "Приглашение в гильдию")
D4:AddTrans("ruRU", "LID_HIDEMINIMAPBUTTON", "Скрыть иконку на миникарте")
D4:AddTrans("ruRU", "LID_LEFTCLICK", "ЛКМ")
D4:AddTrans("ruRU", "LID_MIDDLECLICK", "Middleclick")
D4:AddTrans("ruRU", "LID_MMBTNAUTOHIDE", "Автоматически скрывать кнопки миникарты")
D4:AddTrans("ruRU", "LID_MMBTNAUTOHIDEOFF", "Автоскрытие кнопок миникарты выключено (все аддоны).")
D4:AddTrans("ruRU", "LID_MMBTNAUTOHIDEON", "Автоскрытие кнопок миникарты включено (все аддоны).")
D4:AddTrans("ruRU", "LID_OPENSETTINGS", "Открыть настройки")
D4:AddTrans("ruRU", "LID_RIGHTCLICK", "ПКМ")
D4:AddTrans("ruRU", "LID_SHIFTLEFTCLICK", "Shift + ЛКМ")
D4:AddTrans("ruRU", "LID_SHIFTMIDDLECLICK", "Shift + Middleclick")
D4:AddTrans("ruRU", "LID_SHIFTRIGHTCLICK", "Shift + ПКМ")
D4:AddTrans("zhCN", "LID_ALTLEFTCLICK", "Alt + 左键点击")
D4:AddTrans("zhCN", "LID_ALTMIDDLECLICK", "Alt + 中键点击")
D4:AddTrans("zhCN", "LID_ALTRIGHTCLICK", "Alt + 右键点击")
D4:AddTrans("zhCN", "LID_CTRLLEFTCLICK", "Ctrl + 左键点击")
D4:AddTrans("zhCN", "LID_CTRLMIDDLECLICK", "Ctrl + 中键点击")
D4:AddTrans("zhCN", "LID_CTRLRIGHTCLICK", "Ctrl + 右键点击")
D4:AddTrans("zhCN", "LID_D4ERR_ALLCOPY", "全部复制")
D4:AddTrans("zhCN", "LID_D4ERR_ARCHIVE", "归档")
D4:AddTrans("zhCN", "LID_D4ERR_ARCHIVEEMPTY", "归档为空（记录保留 7 天）。")
D4:AddTrans("zhCN", "LID_D4ERR_CLEAR", "清空")
D4:AddTrans("zhCN", "LID_D4ERR_CLEARALL", "全部清空")
D4:AddTrans("zhCN", "LID_D4ERR_CLEARARCHIVE", "清空归档")
D4:AddTrans("zhCN", "LID_D4ERR_CLEARTAB", "清空标签页")
D4:AddTrans("zhCN", "LID_D4ERR_CLOSE", "关闭")
D4:AddTrans("zhCN", "LID_D4ERR_COMP", "插件抽屉")
D4:AddTrans("zhCN", "LID_D4ERR_COPY", "复制")
D4:AddTrans("zhCN", "LID_D4ERR_COPYHINT", "按 Ctrl+C 复制错误报告。")
D4:AddTrans("zhCN", "LID_D4ERR_COPYTAB", "复制标签页")
D4:AddTrans("zhCN", "LID_D4ERR_COPYTITLE", "复制错误报告")
D4:AddTrans("zhCN", "LID_D4ERR_DEVCOMP", "Dev 插件抽屉")
D4:AddTrans("zhCN", "LID_D4ERR_DEVMMBTN", "Dev 小地图按钮")
D4:AddTrans("zhCN", "LID_D4ERR_DEVNOPULL", "网络拉取仅限白名单开发者角色使用。")
D4:AddTrans("zhCN", "LID_D4ERR_DEVTITLE", "D4KiR 开发者错误收件箱")
D4:AddTrans("zhCN", "LID_D4ERR_DISCORD", "在 Discord 上反馈:")
D4:AddTrans("zhCN", "LID_D4ERR_EMPTY", "暂无错误记录。")
D4:AddTrans("zhCN", "LID_D4ERR_IGNORE", "完成")
D4:AddTrans("zhCN", "LID_D4ERR_LATESTONLY", "仅最新版本")
D4:AddTrans("zhCN", "LID_D4ERR_MMBTN", "小地图按钮（有错误时）")
D4:AddTrans("zhCN", "LID_D4ERR_OTHER", "其他")
D4:AddTrans("zhCN", "LID_D4ERR_PLAYERS", "%d 名玩家")
D4:AddTrans("zhCN", "LID_D4ERR_PULL", "拉取错误")
D4:AddTrans("zhCN", "LID_D4ERR_PULLCOOLDOWN", "拉取冷却中（%ds）。")
D4:AddTrans("zhCN", "LID_D4ERR_PULLSENT", "已请求错误报告。")
D4:AddTrans("zhCN", "LID_D4ERR_PWENTER", "输入开发者密码：")
D4:AddTrans("zhCN", "LID_D4ERR_PWUNLOCK", "解锁")
D4:AddTrans("zhCN", "LID_D4ERR_PWWRONG", "密码错误。")
D4:AddTrans("zhCN", "LID_D4ERR_RESETIGN", "重置已忽略")
D4:AddTrans("zhCN", "LID_D4ERR_RESTORE", "恢复")
D4:AddTrans("zhCN", "LID_D4ERR_SENT", "已发送")
D4:AddTrans("zhCN", "LID_D4ERR_SESSION_CUR", "本次会话")
D4:AddTrans("zhCN", "LID_D4ERR_SESSION_OLD", "上次会话")
D4:AddTrans("zhCN", "LID_D4ERR_SUPPRESSBLIZZ", "隐藏暴雪错误弹窗")
D4:AddTrans("zhCN", "LID_D4ERR_TIME", "时间")
D4:AddTrans("zhCN", "LID_D4ERR_TITLE", "D4KiR 错误日志")
D4:AddTrans("zhCN", "LID_D4ERR_TTDEV", "打开收到的开发者错误报告")
D4:AddTrans("zhCN", "LID_D4ERR_TTUSER", "打开捕获的插件错误")
D4:AddTrans("zhCN", "LID_D4VER_OUTDATED_NOTICE", "警告：你的版本 (v%s) 已过时且不再受支持（需要：v%s+）。%s 请更新插件。")
D4:AddTrans("zhCN", "LID_D4VER_REASON_BROKEN", "此版本存在严重问题。")
D4:AddTrans("zhCN", "LID_D4VER_REASON_OUTDATED", "此版本已过时。")
D4:AddTrans("zhCN", "LID_D4VER_REASON_SYNC", "此版本的同步已被阻止。")
D4:AddTrans("zhCN", "LID_D4VER_REASON_UNSUPPORTED", "此版本不再受支持。")
D4:AddTrans("zhCN", "LID_DEFAULT", "默认")
D4:AddTrans("zhCN", "LID_GUILDINVITECOPYHINT", "按 Ctrl+C 复制，然后粘贴到聊天框并按回车键。")
D4:AddTrans("zhCN", "LID_GUILDINVITETITLE", "公会邀请")
D4:AddTrans("zhCN", "LID_HIDEMINIMAPBUTTON", "隐藏小地图按钮")
D4:AddTrans("zhCN", "LID_LEFTCLICK", "左键点击")
D4:AddTrans("zhCN", "LID_MIDDLECLICK", "中键点击")
D4:AddTrans("zhCN", "LID_MMBTNAUTOHIDE", "自动隐藏小地图按钮")
D4:AddTrans("zhCN", "LID_MMBTNAUTOHIDEOFF", "小地图按钮自动隐藏已禁用（所有插件）。")
D4:AddTrans("zhCN", "LID_MMBTNAUTOHIDEON", "小地图按钮自动隐藏已启用（所有插件）。")
D4:AddTrans("zhCN", "LID_OPENSETTINGS", "打开设置")
D4:AddTrans("zhCN", "LID_RIGHTCLICK", "右键点击")
D4:AddTrans("zhCN", "LID_SHIFTLEFTCLICK", "Shift + 左键点击")
D4:AddTrans("zhCN", "LID_SHIFTMIDDLECLICK", "Shift + 中键点击")
D4:AddTrans("zhCN", "LID_SHIFTRIGHTCLICK", "Shift + 右键点击")
D4:AddTrans("zhTW", "LID_ALTLEFTCLICK", "Alt + 左鍵點擊")
D4:AddTrans("zhTW", "LID_ALTMIDDLECLICK", "Alt + 中鍵點擊")
D4:AddTrans("zhTW", "LID_ALTRIGHTCLICK", "Alt + 右鍵點擊")
D4:AddTrans("zhTW", "LID_CTRLLEFTCLICK", "Ctrl + 左鍵點擊")
D4:AddTrans("zhTW", "LID_CTRLMIDDLECLICK", "Ctrl + 中鍵點擊")
D4:AddTrans("zhTW", "LID_CTRLRIGHTCLICK", "Ctrl + 右鍵點擊")
D4:AddTrans("zhTW", "LID_D4ERR_ALLCOPY", "全部複製")
D4:AddTrans("zhTW", "LID_D4ERR_ARCHIVE", "封存")
D4:AddTrans("zhTW", "LID_D4ERR_ARCHIVEEMPTY", "封存為空（記錄保留 7 天）。")
D4:AddTrans("zhTW", "LID_D4ERR_CLEAR", "清空")
D4:AddTrans("zhTW", "LID_D4ERR_CLEARALL", "全部清空")
D4:AddTrans("zhTW", "LID_D4ERR_CLEARARCHIVE", "清空封存")
D4:AddTrans("zhTW", "LID_D4ERR_CLEARTAB", "清空分頁")
D4:AddTrans("zhTW", "LID_D4ERR_CLOSE", "關閉")
D4:AddTrans("zhTW", "LID_D4ERR_COMP", "插件抽屜")
D4:AddTrans("zhTW", "LID_D4ERR_COPY", "複製")
D4:AddTrans("zhTW", "LID_D4ERR_COPYHINT", "按 Ctrl+C 複製錯誤報告。")
D4:AddTrans("zhTW", "LID_D4ERR_COPYTAB", "複製分頁")
D4:AddTrans("zhTW", "LID_D4ERR_COPYTITLE", "複製錯誤報告")
D4:AddTrans("zhTW", "LID_D4ERR_DEVCOMP", "Dev 插件抽屜")
D4:AddTrans("zhTW", "LID_D4ERR_DEVMMBTN", "Dev 小地圖按鈕")
D4:AddTrans("zhTW", "LID_D4ERR_DEVNOPULL", "網路拉取僅限白名單開發者角色使用。")
D4:AddTrans("zhTW", "LID_D4ERR_DEVTITLE", "D4KiR 開發者錯誤收件匣")
D4:AddTrans("zhTW", "LID_D4ERR_DISCORD", "在 Discord 上回報:")
D4:AddTrans("zhTW", "LID_D4ERR_EMPTY", "尚無錯誤記錄。")
D4:AddTrans("zhTW", "LID_D4ERR_IGNORE", "完成")
D4:AddTrans("zhTW", "LID_D4ERR_LATESTONLY", "僅最新版本")
D4:AddTrans("zhTW", "LID_D4ERR_MMBTN", "小地圖按鈕（有錯誤時）")
D4:AddTrans("zhTW", "LID_D4ERR_OTHER", "其他")
D4:AddTrans("zhTW", "LID_D4ERR_PLAYERS", "%d 位玩家")
D4:AddTrans("zhTW", "LID_D4ERR_PULL", "拉取錯誤")
D4:AddTrans("zhTW", "LID_D4ERR_PULLCOOLDOWN", "拉取冷卻中（%ds）。")
D4:AddTrans("zhTW", "LID_D4ERR_PULLSENT", "已請求錯誤報告。")
D4:AddTrans("zhTW", "LID_D4ERR_PWENTER", "輸入開發者密碼：")
D4:AddTrans("zhTW", "LID_D4ERR_PWUNLOCK", "解鎖")
D4:AddTrans("zhTW", "LID_D4ERR_PWWRONG", "密碼錯誤。")
D4:AddTrans("zhTW", "LID_D4ERR_RESETIGN", "重設已忽略")
D4:AddTrans("zhTW", "LID_D4ERR_RESTORE", "還原")
D4:AddTrans("zhTW", "LID_D4ERR_SENT", "已傳送")
D4:AddTrans("zhTW", "LID_D4ERR_SESSION_CUR", "本次工作階段")
D4:AddTrans("zhTW", "LID_D4ERR_SESSION_OLD", "先前工作階段")
D4:AddTrans("zhTW", "LID_D4ERR_SUPPRESSBLIZZ", "隱藏暴雪錯誤彈窗")
D4:AddTrans("zhTW", "LID_D4ERR_TIME", "時間")
D4:AddTrans("zhTW", "LID_D4ERR_TITLE", "D4KiR 錯誤記錄")
D4:AddTrans("zhTW", "LID_D4ERR_TTDEV", "開啟收到的開發者錯誤報告")
D4:AddTrans("zhTW", "LID_D4ERR_TTUSER", "開啟擷取的插件錯誤")
D4:AddTrans("zhTW", "LID_D4VER_OUTDATED_NOTICE", "警告：你的版本 (v%s) 已過時且不再受支援（需要：v%s+）。%s 請更新插件。")
D4:AddTrans("zhTW", "LID_D4VER_REASON_BROKEN", "此版本存在嚴重問題。")
D4:AddTrans("zhTW", "LID_D4VER_REASON_OUTDATED", "此版本已過時。")
D4:AddTrans("zhTW", "LID_D4VER_REASON_SYNC", "此版本的同步已被封鎖。")
D4:AddTrans("zhTW", "LID_D4VER_REASON_UNSUPPORTED", "此版本不再受支援。")
D4:AddTrans("zhTW", "LID_DEFAULT", "預設")
D4:AddTrans("zhTW", "LID_GUILDINVITECOPYHINT", "按 Ctrl+C 複製，然後貼上到聊天視窗並按 Enter。")
D4:AddTrans("zhTW", "LID_GUILDINVITETITLE", "公會邀請")
D4:AddTrans("zhTW", "LID_HIDEMINIMAPBUTTON", "隱藏小地圖按鈕")
D4:AddTrans("zhTW", "LID_LEFTCLICK", "左鍵點擊")
D4:AddTrans("zhTW", "LID_MIDDLECLICK", "中鍵點擊")
D4:AddTrans("zhTW", "LID_MMBTNAUTOHIDE", "自動隱藏小地圖按鈕")
D4:AddTrans("zhTW", "LID_MMBTNAUTOHIDEOFF", "小地圖按鈕自動隱藏已停用（所有插件）。")
D4:AddTrans("zhTW", "LID_MMBTNAUTOHIDEON", "小地圖按鈕自動隱藏已啟用（所有插件）。")
D4:AddTrans("zhTW", "LID_OPENSETTINGS", "開啟設定")
D4:AddTrans("zhTW", "LID_RIGHTCLICK", "右鍵點擊")
D4:AddTrans("zhTW", "LID_SHIFTLEFTCLICK", "Shift + 左鍵點擊")
D4:AddTrans("zhTW", "LID_SHIFTMIDDLECLICK", "Shift + 中鍵點擊")
D4:AddTrans("zhTW", "LID_SHIFTRIGHTCLICK", "Shift + 右鍵點擊")
D4.trans = prevTrans
