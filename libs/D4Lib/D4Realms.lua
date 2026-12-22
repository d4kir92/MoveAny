local _, D4 = ...
local REGISTRY_KEY = "D4RealmsRegistry"
local shared = _G[REGISTRY_KEY]
if type(shared) ~= "table" then
    shared = {
        initRealms = false,
        initRealmLangs = false,
        missingRealmNameOnce = true,
        missingRealms = {},
        realms = {},
        realmsSupported = false,
        missingRealmLangs = {},
        realmLangs = {},
        missingRegionOnce = true,
        missingWoWBuildOnce = true,
        fallbackRealmsLoaded = false,
        realmData = {},
        ownerAddon = D4,
    }

    _G[REGISTRY_KEY] = shared
end

local region = GetCurrentRegion and GetCurrentRegion() or 1
local missingRealms = shared.missingRealms
local realms = shared.realms
local missingRealmLangs = shared.missingRealmLangs
local realmLangs = shared.realmLangs
local realmData = shared.realmData
local regions = {
    ["US"] = 1,
    ["KR"] = 2,
    ["EU"] = 3,
    ["TW"] = 4,
}

local regionsWithoutRealms = {
    [5] = true,
    [72] = true,
    [90] = true,
}

local realmLocales = {"enUS", "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW"}
local function IsUkrainianLetters(str)
    return str:match("[\192-\199]") ~= nil
end

local function IsRussianLetters(str)
    return str:match("[\192-\255]") ~= nil
end

local function IsChineseLetters(str)
    return str:match("[\228-\233]") ~= nil
end

local function IsKoreanLetters(str)
    return str:match("[\234-\237]") ~= nil
end

function D4:ShouldLoadRealmData()
    return not D4:IsForever() and shared.ownerAddon == D4 and not shared.fallbackRealmsLoaded
end

function D4:AddRealmData(func)
    if not D4:ShouldLoadRealmData() then return end
    table.insert(realmData, func)
end

function D4:MissingRealmRegion(reg)
    if regionsWithoutRealms[reg] then return end
    if D4:IsForever() then return end
    if shared.missingRegionOnce == false then return end
    shared.missingRegionOnce = false
    D4:MSG("[D4] Missing REGION", reg)
end

local function NormalizeRealmName(name)
    return string.lower(string.gsub(name, "[%s%-]", ""))
end

local function LoadRealmLocale(locale)
    local loaded = {}
    for i = 1, #realmData do
        realmData[i](loaded, region, regions, locale)
    end

    for name, val in pairs(loaded) do
        local key = NormalizeRealmName(name)
        if realms[key] == nil then realms[key] = val end
    end
end

local function LoadFallbackRealms()
    if shared.fallbackRealmsLoaded then return end
    shared.fallbackRealmsLoaded = true
    local clientLocale = GetLocale()
    for i = 1, #realmLocales do
        if realmLocales[i] ~= clientLocale then LoadRealmLocale(realmLocales[i]) end
    end

    shared.realmsSupported = next(realms) ~= nil
    for i = #realmData, 1, -1 do
        realmData[i] = nil
    end
end

local function InitRealms()
    if shared.initRealms then return end
    shared.initRealms = true
    if D4:IsForever() then return end
    if #realmData == 0 and shared.missingWoWBuildOnce then
        shared.missingWoWBuildOnce = false
        D4:MSG("[D4] Missing WoW-Build", D4:GetWoWBuildNr())
    end

    LoadRealmLocale(GetLocale())
    shared.realmsSupported = next(realms) ~= nil
    if shared.realmsSupported == false then LoadFallbackRealms() end
end

local function FindRealmLang(realmName)
    local key = NormalizeRealmName(realmName)
    if realms[key] == nil then LoadFallbackRealms() end
    return realms[key]
end

function D4:GetRealmLang(realmName)
    if D4:IsForever() or D4:IsSecret(realmName) then return "" end
    InitRealms()
    if shared.realmsSupported == false then return "" end
    if realmName == nil then
        if shared.missingRealmNameOnce then
            shared.missingRealmNameOnce = false
            D4:MSG("[D4] Realmname is nil!")
        end
        return ""
    end

    if realmName == "" and GetRealmName then realmName = GetRealmName() end
    if type(realmName) ~= "string" or realmName == "" or D4:IsSecret(realmName) then return "" end
    local realmLang = FindRealmLang(realmName)
    if realmLang == nil then
        if IsUkrainianLetters(realmName) then
            return "ukUA"
        elseif IsRussianLetters(realmName) then
            return "ruRU"
        elseif IsChineseLetters(realmName) then
            return "zhCN"
        elseif IsKoreanLetters(realmName) then
            return "koKR"
        else
            if missingRealms[realmName] == nil then
                missingRealms[realmName] = true
                D4:MSG("[D4][GetRealmLang] Missing Realm-Language", realmName)
            end
            return ""
        end
    end
    return realmLang
end

local function AddRealmLangs(lang, names)
    for i = 1, #names do
        realmLangs[names[i]] = lang
    end
end

local function InitRealmLangs()
    AddRealmLangs("deDE", {"Deutsch", "German", "Allemand", "Alemán", "Alemão", "Tedesco", "Нем.", "독일어", "德國", "德语",})
    AddRealmLangs("esES", {"Spanish", "Spanisch", "Español", "Espagnol", "Espanhol", "Spagnolo", "Исп.", "스페인어", "西班牙", "西班牙语", "Latin America", "Lateinamerika", "América Latina", "America Latina", "Amérique latine", "Латинская Америка", "拉丁美洲", "라틴 아메리카",})
    AddRealmLangs("frFR", {"French", "Französisch", "Français", "Francés", "Francês", "Francese", "Франц.", "프랑스어", "法國", "法语",})
    AddRealmLangs("itIT", {"Italian", "Italienisch", "Italiano", "Italien", "Итальянск.", "이탈리아어", "義大利", "意大利语",})
    AddRealmLangs("koKR", {"Korea", "Corea", "Coreia", "Corée", "Корея", "한국", "韓國", "韩国",})
    AddRealmLangs("ptBR", {"Brazil", "Brasilien", "Brasil", "Brasile", "Brésil", "Бразилия", "브라질", "巴西",})
    AddRealmLangs("ruRU", {"Russian", "Russisch", "Russe", "Ruso", "Russo", "Русский", "러시아어", "俄羅斯", "俄语",})
    AddRealmLangs("chTW", {"Taiwan", "Taiwán", "Taïwan", "Тайвань", "대만", "台灣", "中国台湾",})
    AddRealmLangs("enGB", {"Oceanic", "Oceania", "Oceánico", "Océanique", "Ozeanisch", "Океания", "오세아니아", "大洋洲", "英國",})
    local enLang = "enUS"
    if region == regions["EU"] then enLang = "enGB" end
    AddRealmLangs(enLang, {"English", "Englisch", "Anglais", "Inglés", "Inglês", "Inglese", "Англ.", "영어", "英语", "United States", "Vereinigte Staaten", "Estados Unidos", "États-Unis", "Stati Uniti", "США", "미국", "美国", "美國", "US East", "USA Ost", "미국 동부", "美東", "US West", "USA West", "미국 서부", "美西", "Global", "Globale", "Mondial", "Глобальный", "글로벌", "全球", "Seasonal", "Saisonbedingt", "Saisonnier", "Sazonal", "De temporada", "Stagionale", "Сезонные", "시즌", "赛季", "賽季", "Classic Era", "Classic-Ära", "Klassisch", "Era Classic", "Ère classique", "Clásicos", "Классические", "클래식 시대", "經典時期", "旧世经典服务器（60级）", "Hardcore", "Extrême", "Серьезный", "하드코어", "专家模式", "專家模式", "Anniversary", "Anniversaire", "Aniversario", "Aniversário", "Jubiläum", "Годовщина", "기념일", "周年纪念版", "週年慶", "Legacy", "Legado", "Héritage", "낭만", "旧版", "懷舊", "Active", "Aktiv", "Actif", "Activos", "Ativo", "Активные", "활성화", "激活", "現行",})
    AddRealmLangs("koKR", {"koKR",})
    AddRealmLangs("ruRU", {"ruRU",})
    AddRealmLangs("ukUA", {"ukUA",})
    AddRealmLangs("zhCN", {"zhCN",})
end

function D4:GetRealmFlag(realmName)
    if D4:IsForever() or D4:IsSecret(realmName) then return "" end
    if shared.initRealmLangs == false then
        shared.initRealmLangs = true
        InitRealmLangs()
    end

    if realmName == "" and GetRealmName then realmName = GetRealmName() end
    if type(realmName) ~= "string" or realmName == "" or D4:IsSecret(realmName) then return "" end
    local realmLang = D4:GetRealmLang(realmName)
    if realmLang == nil or realmLang == "" then return "" end
    if realmLangs[realmLang] == nil then
        if missingRealmLangs[realmLang] == nil then
            missingRealmLangs[realmLang] = true
            D4:MSG("[D4] Missing realmsLangs", realmName, realmLang)
        end
        return ""
    end
    return realmLangs[realmLang]
end

function D4:LoadRealms()
    InitRealms()
    InitRealmLangs()
end
