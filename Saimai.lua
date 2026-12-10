--[[
    NongFinland Hub | Saimai Town Edition (Carbon-Obsidian Studio OS v7.0)
    Target PlaceId: 94073499984480 | GameId: 10780708770
    Auto Run is locked strictly to Saimai Town (game.GameId == 10780708770).
    Skin Engine: Integrated Saimai Skin Unlock Runtime (SaimaiWeaponModels + native RainbowUI.SkinHitFx).
]]

do
    local g = type(getgenv) == "function" and getgenv() or _G
    if g.Nongfinland and type(g.Nongfinland.Stop) == "function" then
        pcall(g.Nongfinland.Stop)
    end
end

-- ============================================================
-- 1. SERVICES & ENVIRONMENT
-- ============================================================
local Svc = {
    Players   = game:GetService("Players"),
    RS        = game:GetService("ReplicatedStorage"),
    Run       = game:GetService("RunService"),
    UIS       = game:GetService("UserInputService"),
    TS        = game:GetService("TweenService"),
    VU        = game:GetService("VirtualUser"),
    Stats     = game:GetService("Stats"),
    Debris    = game:GetService("Debris"),
    Lighting  = game:GetService("Lighting"),
    SoundSvc  = game:GetService("SoundService"),
    CoreGui   = game:GetService("CoreGui"),
    Http      = game:GetService("HttpService"),
}
Svc.LP = Svc.Players.LocalPlayer

local THIS_GAME_ID = 10780708770
local DEFAULT_URL = "https://raw.githubusercontent.com/finlandsikibidee-ux/nf/main/Loader.lua"
local QUEUE_FN = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
local CONFIG_PATH = "NongFinland_SaimaiTown.json"

local function iff(c, a, b)
    if c then return a end
    return b
end

local function safeFont(weight)
    local ok, f = pcall(function()
        return Font.new("rbxasset://fonts/families/BuilderSans.json", weight or Enum.FontWeight.Regular)
    end)
    if ok and f then return f end
    return Enum.Font.GothamMedium
end

local function getGuiParent()
    if type(gethui) == "function" then
        local ok, p = pcall(gethui)
        if ok and p then return p end
    end
    local okC, cg = pcall(function() return Svc.CoreGui end)
    if okC and cg then return cg end
    return Svc.LP:FindFirstChildOfClass("PlayerGui")
end

-- ============================================================
-- 2. STATE, CONFIG, THEMES & VERIFIED SAIMAI SKIN + VFX DATA
-- ============================================================
local Env = type(getgenv) == "function" and getgenv() or _G

local Themes = {
    crimson = {
        Name   = "Tokyo Noir",
        Accent = Color3.fromRGB(255, 42, 84),
        Bright = Color3.fromRGB(255, 138, 164),
        Deep   = Color3.fromRGB(132, 14, 42),
        GlowB  = Color3.fromRGB(245, 196, 81),
    },
    sakura = {
        Name   = "Shibuya Gold",
        Accent = Color3.fromRGB(244, 190, 79),
        Bright = Color3.fromRGB(255, 232, 168),
        Deep   = Color3.fromRGB(128, 86, 18),
        GlowB  = Color3.fromRGB(255, 108, 62),
    },
    cyan = {
        Name   = "Surgical Ice",
        Accent = Color3.fromRGB(26, 214, 245),
        Bright = Color3.fromRGB(158, 244, 255),
        Deep   = Color3.fromRGB(10, 96, 132),
        GlowB  = Color3.fromRGB(88, 124, 255),
    },
    violet = {
        Name   = "Royal Amethyst",
        Accent = Color3.fromRGB(156, 102, 255),
        Bright = Color3.fromRGB(218, 194, 255),
        Deep   = Color3.fromRGB(74, 34, 156),
        GlowB  = Color3.fromRGB(242, 74, 148),
    },
    emerald = {
        Name   = "Phantom Jade",
        Accent = Color3.fromRGB(20, 214, 138),
        Bright = Color3.fromRGB(152, 250, 206),
        Deep   = Color3.fromRGB(10, 104, 68),
        GlowB  = Color3.fromRGB(48, 188, 246),
    },
}

local Pal = {
    BgWin     = Color3.fromRGB(8, 9, 13),
    BgSide    = Color3.fromRGB(11, 12, 18),
    BgCard    = Color3.fromRGB(16, 18, 26),
    BgCardHov = Color3.fromRGB(23, 26, 38),
    BgPanel   = Color3.fromRGB(13, 15, 22),
    BgInput   = Color3.fromRGB(15, 17, 25),
    Border    = Color3.fromRGB(36, 40, 56),
    Text      = Color3.fromRGB(246, 248, 255),
    Sub       = Color3.fromRGB(150, 158, 184),
    Muted     = Color3.fromRGB(96, 104, 128),
    Green     = Color3.fromRGB(34, 218, 126),
    Amber     = Color3.fromRGB(245, 196, 81),
    Red       = Color3.fromRGB(255, 62, 92),
    Cyan      = Color3.fromRGB(42, 214, 245),
    Purple    = Color3.fromRGB(168, 106, 255),
    MacRed    = Color3.fromRGB(255, 95, 86),
    MacYellow = Color3.fromRGB(255, 189, 46),
    MacGreen  = Color3.fromRGB(39, 201, 63),
}

local Cfg = {
    Lang            = "TH",
    Theme           = "ObsidianCrimson",
    Preset          = "Medium",
    Scale           = 1.0,
    Notify          = true,
    UseWallpaper    = true,
    ToggleKey       = "RightControl",
    HideCompass     = false,
    FpsBoost        = false,
    AutoRun         = false,

    -- Bat
    BatNewCrit      = false,
    BatCritHitbox   = 7.5,
    BatCritRate     = 100,
    BatSpinBoost    = true,
    BatCloseRevive  = false,
    BatHeadMagnet   = false,
    BatHeadCamLock  = false,
    BatFastRecovery = false,
    BatDoubleSwing  = false,

    -- Knife
    KnifeLock       = false,
    KnifeForceExec  = false,
    KnifeEasyEmo    = false,
    AutoKnife       = false,
    KnifeRange      = 14,

    -- Fist & Kick
    FistPunchLock   = false,
    AutoFistPunch   = false,
    AutoGuardBreak  = false,
    HeavyKickLock   = false,
    AutoHeavyKick   = false,
    FistRange       = 10,

    -- Defense & Utility
    AutoDodge       = false,
    AutoHeal        = false,
    HealHpPct       = 50,
    AutoArmor       = false,
    AutoStunRecover = false,
    SpeedBoost      = false,
    WalkSpeed       = 28,
    InfStamina      = false,
    TargetBots      = true,
    Esp             = false,
    EspMaxDist      = 240,
    IgnoreFriends   = false,

    -- Client Skins
    SkinBat         = "default",
    SkinKnife       = "default",
    SkinHitFxMode   = "kill",
}

local SkinCatalog = {
    bat = {
        { id = "default",     name = "Default",        rarity = "Common",    tag = "Default",   tmpl = "SaimaiTown_Poolcue",    hitFx = "",               accent = Color3.fromRGB(190, 150, 255), body = Color3.fromRGB(165, 130, 240), trim = Color3.fromRGB(120, 245, 255), meshId = "", colorMap = "", descEN = "Default Saimai Town poolcue.", descTH = "ไม้พลูมาตรฐานของเกม Saimai Town" },
        { id = "firered",     name = "Firered",        rarity = "Epic",      tag = "Skin",      tmpl = "Firered_Poolcue",       hitFx = "firered",        accent = Color3.fromRGB(255, 62, 52),   body = Color3.fromRGB(145, 24, 24),   trim = Color3.fromRGB(255, 175, 85),  meshId = "", colorMap = "", descEN = "Crimson-black Firered poolcue with native hit FX.", descTH = "ไม้พลู Firered แดงดำ พร้อมเอฟเฟกต์แท้จากเกม" },
        { id = "purple",      name = "Purple",         rarity = "Epic",      tag = "Skin",      tmpl = "Purple_Poolcue",        hitFx = "purple",         accent = Color3.fromRGB(178, 72, 255),  body = Color3.fromRGB(85, 28, 150),   trim = Color3.fromRGB(224, 165, 255), meshId = "", colorMap = "", descEN = "Violet Purple poolcue with native hit FX.", descTH = "ไม้พลู Purple ม่วงดำ พร้อมเอฟเฟกต์แท้จากเกม" },
        { id = "y2k",         name = "Y2K Set",        rarity = "Legendary", tag = "Skin",      tmpl = "DzY2k_Poolcue",         hitFx = "fm_y2k",         accent = Color3.fromRGB(255, 32, 138),  body = Color3.fromRGB(242, 165, 204), trim = Color3.fromRGB(255, 232, 245), meshId = "", colorMap = "rbxassetid://77067817427153", descEN = "Y2K heart poolcue with native hit FX.", descTH = "ไม้พลูหัวใจ Y2K พร้อมเอฟเฟกต์แท้จากเกม" },
        { id = "chicken",     name = "Rubber Chicken", rarity = "Limited",   tag = "Skin",      tmpl = "RubberChicken_Poolcue", hitFx = "fm_chicken",     accent = Color3.fromRGB(255, 214, 40),  body = Color3.fromRGB(255, 210, 48),  trim = Color3.fromRGB(255, 110, 42),  meshId = "rbxassetid://103981923178414", colorMap = "rbxassetid://71479174370781", descEN = "Limited rubber chicken poolcue with native hit FX.", descTH = "ไม้พลูไก่ยางลิมิเตด พร้อมเอฟเฟกต์แท้จากเกม" },
        { id = "stlsaimai",   name = "Saimai Town",    rarity = "Legendary", tag = "Skin",      tmpl = "StlSaimai_Poolcue",     hitFx = "fm_stlsaimai",   accent = Color3.fromRGB(255, 120, 210), body = Color3.fromRGB(255, 130, 215), trim = Color3.fromRGB(96, 200, 255),  meshId = "rbxassetid://124570300057798", colorMap = "rbxassetid://82424559509118", descEN = "Pink-cyan Saimai Town signature poolcue with native hit FX.", descTH = "ไม้พลู Saimai Town พร้อมเอฟเฟกต์แท้จากเกม" },
        { id = "shadowchain", name = "Shadow Chain",   rarity = "Legendary", tag = "Skin",      tmpl = "ShadowChain_Poolcue",   hitFx = "fm_cursedchain", accent = Color3.fromRGB(228, 38, 72),   body = Color3.fromRGB(26, 24, 34),    trim = Color3.fromRGB(155, 95, 255),  meshId = "", colorMap = "", descEN = "Shadow Chain poolcue with native hit FX.", descTH = "ไม้พลู Shadow Chain พร้อมเอฟเฟกต์แท้จากเกม" },
    },
    knife = {
        { id = "default", name = "Default", rarity = "Common",    tag = "Default", tmpl = "SaimaiTown_Bottle", hitFx = "",        accent = Color3.fromRGB(120, 235, 225), body = Color3.fromRGB(115, 235, 215), trim = Color3.fromRGB(220, 150, 255), meshId = "", colorMap = "", descEN = "Default Saimai Town bottle.", descTH = "ปากฉลามมาตรฐานของเกม Saimai Town" },
        { id = "firered", name = "Firered", rarity = "Epic",      tag = "Skin",    tmpl = "Firered_Bottle",    hitFx = "firered", accent = Color3.fromRGB(255, 62, 52),   body = Color3.fromRGB(165, 25, 28),   trim = Color3.fromRGB(255, 160, 75),  meshId = "", colorMap = "", descEN = "Firered bottle with native hit FX.", descTH = "ปากฉลาม Firered พร้อมเอฟเฟกต์แท้จากเกม" },
        { id = "purple",  name = "Purple",  rarity = "Epic",      tag = "Skin",    tmpl = "Purple_Bottle",     hitFx = "purple",  accent = Color3.fromRGB(178, 72, 255),  body = Color3.fromRGB(108, 36, 176),  trim = Color3.fromRGB(220, 165, 255), meshId = "", colorMap = "", descEN = "Purple bottle with native hit FX.", descTH = "ปากฉลาม Purple พร้อมเอฟเฟกต์แท้จากเกม" },
        { id = "y2k",     name = "Y2K Set", rarity = "Legendary", tag = "Skin",    tmpl = "DzY2k_Bottle",      hitFx = "fm_y2k",  accent = Color3.fromRGB(237, 59, 149),  body = Color3.fromRGB(246, 125, 185), trim = Color3.fromRGB(255, 224, 240), meshId = "", colorMap = "rbxassetid://101142868104738", descEN = "Y2K heart bottle with native hit FX.", descTH = "ปากฉลามหัวใจ Y2K พร้อมเอฟเฟกต์แท้จากเกม" },
    },
}

local RarityColors = {
    Common    = Color3.fromRGB(120, 215, 255),
    Epic      = Color3.fromRGB(172, 92, 255),
    Legendary = Color3.fromRGB(244, 42, 98),
    Limited   = Color3.fromRGB(250, 204, 21),
}

local I18N = {
    EN = {
        subBrand      = "NONGFINLAND ULTRA OS",
        searchPh      = "Search features...",
        online        = "ONLINE",
        bannerSub     = "/ Aurora macOS Edition • Saimai Skin Unlock",
        readyTitle    = "Ultra System Ready",
        readyDesc     = "Saimai Town loaded • Combat & Skin Unlock Active",
        quickInfo     = "Quick Info",
        gameLbl       = "Game",
        weaponLbl     = "Weapon",
        presetLbl     = "Preset",
        statusLbl     = "Status",
        liveStats     = "Live Stats",
        fpsLbl        = "FPS",
        pingLbl       = "Ping",
        uptimeLbl     = "Uptime",
        nonceLbl      = "Nonce",
        skinsCardLbl  = "Active Skins",
        quoteText     = "\"Sleeker UI.\nBuilt for Saimai.\"",
        quoteBy       = "/ NongFinland OS",
        tabBat        = "Bat",
        tabBatDesc    = "Enhance bat crit hitbox, spin-boost moves and weapon skins.",
        tabKnife      = "Knife",
        tabKnifeDesc  = "Enhance knife targeting, executions, easy emo and weapon skins.",
        tabFist       = "Fist & Kick",
        tabFistDesc   = "Enhance fast punch lock, guard break and heavy kick combat.",
        tabDef        = "Defense & Utility",
        tabDefDesc    = "Auto dodge, heal, armor, revive carry, ESP and safe mobility.",
        tabSet        = "Settings",
        tabSetDesc    = "Language, glass themes, presets, Hit FX mode & Auto Run.",
        skinModal     = "WEAPON SKIN VAULT",
        skinNote      = "Unlocks all Saimai weapon skins with native RainbowUI.SkinHitFx",
        previewTxt    = "Preview",
        activeTxt     = "Active",
        equip         = "Equip Skin",
        equipped      = "Equipped",
        foldTip       = "macOS Window Folded — click yellow dot to expand",
    },
    TH = {
        subBrand      = "NONGFINLAND ULTRA OS",
        searchPh      = "ค้นหาฟีเจอร์...",
        online        = "ออนไลน์",
        bannerSub     = "/ macOS Ultra Glass • ระบบเสกสกิน Saimai Town",
        readyTitle    = "ระบบพร้อมใช้งานเต็มรูปแบบ",
        readyDesc     = "โหลดแมพ Saimai Town แล้ว • ระบบต่อสู้ & เสกสกินพร้อมใช้งาน",
        quickInfo     = "ข้อมูลด่วน",
        gameLbl       = "แมพ",
        weaponLbl     = "อาวุธที่ถือ",
        presetLbl     = "โหมดตั้งค่า",
        statusLbl     = "สถานะระบบ",
        liveStats     = "สถิติสด",
        fpsLbl        = "FPS",
        pingLbl       = "ปิง",
        uptimeLbl     = "เวลาทำงาน",
        nonceLbl      = "ซิงค์หมัด",
        skinsCardLbl  = "สกินที่ใช้อยู่",
        quoteText     = "\"หน้าตาสวยระดับ Ultra\nเสกสกินครบทุกอัน\"",
        quoteBy       = "/ น้องฟินแลนด์ OS",
        tabBat        = "ไม้พลู",
        tabBatDesc    = "คริหัวแม่นๆ Spin-Boost ตัดชุบ ดูดหัว และเสกสกินไม้พลู",
        tabKnife      = "ปากฉลาม",
        tabKnifeDesc  = "ล็อกเป้าปิดงาน ท่า Exec อีโมแดช แทงออโต้ และเสกสกินปากฉลาม",
        tabFist       = "หมัด & เตะ",
        tabFistDesc   = "ล็อกต่อยเร็ว ทำลายการ์ดอัตโนมัติ และล็อกเป้าเตะหนัก (Q)",
        tabDef        = "ป้องกัน & ช่วยเล่น",
        tabDefDesc   = "หลบออโต้ พันยา ใส่เกราะ ชุบไว ESP มองผู้เล่น และวิ่งไวปลอดภัย",
        tabSet        = "ตั้งค่า & ระบบ",
        tabSetDesc   = "สลับภาษา ไทย/EN ธีมกระจก macOS พรีเซ็ต โหมด Hit FX และออโต้รัน",
        skinModal     = "คลังเสกสกินอาวุธ",
        skinNote      = "ปลดล็อกสกินอาวุธครบทุกอัน พร้อมระบบเอฟเฟกต์ตีแท้จากเกม",
        previewTxt    = "ดูตัวอย่าง",
        activeTxt     = "ใช้อยู่",
        equip         = "ใส่สกิน",
        equipped      = "ใส่อยู่",
        foldTip       = "พับหน้าต่างแล้ว — กดปุ่มเหลืองอีกทีเพื่อกางออก",
    },
}

local function tr(k)
    local t = I18N[Cfg.Lang] or I18N.EN
    return t[k] or I18N.EN[k] or k
end

local Rt = {
    Running        = true,
    StartClock     = os.clock(),
    Conns          = {},
    Ignore         = {},
    Nonce          = nil,
    LastClip       = "",
    Minimized      = false,
    Folded         = false,
    Maximized      = false,
    ActiveTab      = "bat",
    ActiveSkinTab  = "bat",
    SelectedSkin   = { bat = Cfg.SkinBat or "default", knife = Cfg.SkinKnife or "default" },
    ThemeNow       = Themes[Cfg.Theme] or Themes.crimson,
    SearchQuery    = "",
    EspMap         = {},
    LocaleHooks    = {},
    ToggleSetters  = {},
    SliderSetters  = {},
    ThemeHooks     = {},
    SearchRows     = {},
    StatLabels     = {},
    Tabs           = {},
    UI             = {},
}

local Hub = { Flags = Cfg, Runtime = Rt }
Env.Nongfinland = Hub

local CombatRemote = Svc.RS:FindFirstChild("CombatRemote", true)
local DeathRemote  = Svc.RS:FindFirstChild("SaimaiDeathRemote", true)

-- ============================================================
-- 3. CONFIG SAVE / LOAD
-- ============================================================
local function saveConfig()
    if type(writefile) ~= "function" then return false end
    return pcall(function() writefile(CONFIG_PATH, Svc.Http:JSONEncode(Cfg)) end)
end

local function loadConfig()
    if type(readfile) ~= "function" or type(isfile) ~= "function" then return false end
    if not pcall(isfile, CONFIG_PATH) or not isfile(CONFIG_PATH) then return false end
    local ok, data = pcall(function() return Svc.Http:JSONDecode(readfile(CONFIG_PATH)) end)
    if ok and type(data) == "table" then
        for k, v in pairs(data) do
            if Cfg[k] ~= nil and type(v) == type(Cfg[k]) then
                Cfg[k] = v
            end
        end
        Rt.ThemeNow = Themes[Cfg.Theme] or Themes.crimson
        Rt.SelectedSkin.bat = Cfg.SkinBat
        Rt.SelectedSkin.knife = Cfg.SkinKnife
        return true
    end
    return false
end
local LoadedFromConfig = loadConfig()

-- ============================================================
-- 4. COMBAT & CLIENT ALL-SKIN 3D + FULL VFX ENGINE
-- ============================================================
local Act = {}

function Act.Notify(text, icon)
    if not Cfg.Notify then return end
    if Rt.UI and Rt.UI.WindUI then
        pcall(function()
            Rt.UI.WindUI:Notify({
                Title    = "NongFinland Hub",
                Content  = tostring(text),
                Duration = 2.0,
                Icon     = icon or "sparkles",
            })
        end)
    end
end

function Act.GetSkinDef(weapon, id)
    local list = SkinCatalog[weapon]
    if not list then return nil end
    for _, item in ipairs(list) do
        if item.id == id then return item end
    end
    return list[1]
end

function Act.GetHeldWeapon()
    local attr = Svc.LP:GetAttribute("SaimaiWeapon")
    if attr == "bat" or attr == "knife" or attr == "fist" then return attr end
    local ch = Svc.LP.Character
    if ch then
        if ch:FindFirstChild("SaimaiBat") then return "bat" end
        if ch:FindFirstChild("SaimaiKnife") then return "knife" end
    end
    return "fist"
end

function Act.IsSafeArea()
    if Svc.LP:GetAttribute("SaimaiInLobby") == true or Svc.LP:GetAttribute("SaimaiRelaxSafe") == true then return true end
    local ch = Svc.LP.Character
    if ch and ch:GetAttribute("SaimaiRelaxSafe") == true then return true end
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    if hrp and ((hrp.Position - Vector3.new(0, 0, 6000)) * Vector3.new(1, 0, 1)).Magnitude < 220 then
        return true
    end
    return false
end

function Act.CanAct()
    if Svc.LP:GetAttribute("SaimaiDead") == true then return false end
    local ch = Svc.LP.Character
    if not ch then return false end
    local hum = ch:FindFirstChildOfClass("Humanoid")
    local hrp = ch:FindFirstChild("HumanoidRootPart")
    if not hum or not hrp or hum.Health <= 0 then return false end
    if ch:GetAttribute("SaimaiRagdoll") == true then return false end
    return true
end

local candCache, candCacheAt = {}, 0
function Act.CollectCandidates(force)
    local now = os.clock()
    if not force and (now - candCacheAt) < 0.12 then
        return candCache
    end
    local list = {}
    for _, plr in ipairs(Svc.Players:GetPlayers()) do
        if plr ~= Svc.LP and not (Cfg.IgnoreFriends and Rt.Ignore[plr.Name]) then
            local ch = plr.Character
            if ch and plr:GetAttribute("SaimaiDead") ~= true and plr:GetAttribute("SaimaiInLobby") ~= true then
                local hum = ch:FindFirstChildOfClass("Humanoid")
                local hrp = ch:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 then
                    table.insert(list, { model = ch, hum = hum, hrp = hrp, plr = plr, isBot = false })
                end
            end
        end
    end
    if Cfg.TargetBots then
        for _, folderName in ipairs({ "SaimaiBots", "SaimaiDummies" }) do
            local folder = workspace:FindFirstChild(folderName)
            if folder then
                for _, npc in ipairs(folder:GetChildren()) do
                    if npc:IsA("Model") then
                        local hum = npc:FindFirstChildOfClass("Humanoid")
                        local hrp = npc:FindFirstChild("HumanoidRootPart")
                        if hum and hrp and hum.Health > 0 then
                            table.insert(list, { model = npc, hum = hum, hrp = hrp, plr = nil, isBot = true })
                        end
                    end
                end
            end
        end
    end
    candCache = list
    candCacheAt = now
    return list
end

function Act.GetBestTarget(maxDist, opts)
    opts = opts or {}
    local myCh = Svc.LP.Character
    local myHrp = myCh and myCh:FindFirstChild("HumanoidRootPart")
    if not myHrp then return nil end

    local best, bestScore = nil, math.huge
    for _, c in ipairs(Act.CollectCandidates()) do
        if c.model ~= opts.exclude then
            local dist = (c.hrp.Position - myHrp.Position).Magnitude
            if dist <= (maxDist or 22) then
                local hpRatio = c.hum.Health / math.max(c.hum.MaxHealth, 1)
                local score = dist
                if opts.preferLowHp and hpRatio <= 0.42 then score = score * 0.45 end
                if opts.preferHealing and (c.model:GetAttribute("SaimaiHealing") == true or c.model:GetAttribute("SaimaiReviving") == true) then
                    score = score * 0.5
                end
                if score < bestScore then
                    bestScore = score
                    best = c
                end
            end
        end
    end
    return best
end

function Act.HeadOf(model)
    if not model then return nil end
    return model:FindFirstChild("Head") or model:FindFirstChild("HeadVisual") or model:FindFirstChild("HumanoidRootPart")
end

-- Build 3D model safely for Skins Modal ViewportFrame preview
function Act.Build3DModel(weapon, skinDef, forViewport)
    local model = Instance.new("Model")
    model.Name = "NF_3D_" .. weapon

    if forViewport then
        local cloned = false
        local swm = Svc.RS:FindFirstChild("SaimaiWeaponModels")
        local tmpl = swm and skinDef.tmpl ~= "" and swm:FindFirstChild(skinDef.tmpl)
        if not tmpl then
            local ws = Svc.RS:FindFirstChild("WeaponSkins")
            local sub = ws and ws:FindFirstChild(weapon)
            tmpl = sub and sub:FindFirstChild(skinDef.id)
        end
        if tmpl then
            local function addClone(obj)
                if obj:IsA("BasePart") then
                    local c = obj:Clone()
                    for _, ch in ipairs(c:GetDescendants()) do
                        if ch:IsA("Script") or ch:IsA("LocalScript") or ch:IsA("Motor6D") or ch:IsA("Weld") or ch:IsA("WeldConstraint") then
                            ch:Destroy()
                        end
                    end
                    c.Anchored = true
                    c.CanCollide = false
                    c.Parent = model
                    cloned = true
                end
            end
            if tmpl:IsA("BasePart") then addClone(tmpl)
            else for _, d in ipairs(tmpl:GetDescendants()) do addClone(d) end end
        end
        if cloned and #model:GetChildren() > 0 then return model end
    end

    local function mkPart(name, size, col, mat, cf, shape)
        local p = Instance.new("Part")
        p.Name = name
        p.Size = size
        p.Color = col
        p.Material = mat or Enum.Material.SmoothPlastic
        p.CFrame = cf
        p.Anchored = forViewport
        p.CanCollide = false
        p.CanQuery = false
        p.CanTouch = false
        p.Massless = true
        p.CastShadow = forViewport
        if shape then p.Shape = shape end
        p.Parent = model
        return p
    end

    if skinDef.meshId ~= "" then
        local host = mkPart("NF_SkinMesh", iff(weapon == "bat", Vector3.new(0.28, 2.35, 0.28), Vector3.new(0.25, 1.05, 0.25)), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.identity)
        local sm = Instance.new("SpecialMesh")
        sm.MeshType = Enum.MeshType.FileMesh
        sm.MeshId = skinDef.meshId
        if skinDef.colorMap ~= "" then sm.TextureId = skinDef.colorMap end
        sm.Scale = iff(weapon == "bat", Vector3.new(1.25, 1.25, 1.25), Vector3.new(1.5, 1.5, 1.5))
        sm.Parent = host
        model.PrimaryPart = host
        return model
    end

    if weapon == "bat" then
        local shaft = mkPart("NF_Shaft", Vector3.new(0.14, 2.35, 0.14), skinDef.body, Enum.Material.SmoothPlastic, CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)
        mkPart("NF_Tip",  Vector3.new(0.18, 0.28, 0.18), skinDef.trim, Enum.Material.Neon, CFrame.new(0, 1.08, 0))
        mkPart("NF_Grip", Vector3.new(0.16, 0.56, 0.16), Color3.fromRGB(22, 22, 28), Enum.Material.Fabric, CFrame.new(0, -0.82, 0))
        mkPart("NF_R1",   Vector3.new(0.19, 0.08, 0.19), skinDef.accent, Enum.Material.Neon, CFrame.new(0, -0.52, 0))
        mkPart("NF_R2",   Vector3.new(0.21, 0.08, 0.21), skinDef.accent, Enum.Material.Neon, CFrame.new(0, 0.45, 0))
        if skinDef.id == "shadowchain" or skinDef.id == "firered" or skinDef.id == "purple" then
            mkPart("NF_ChA", Vector3.new(0.23, 0.06, 0.23), Color3.fromRGB(205, 210, 225), Enum.Material.Metal, CFrame.new(0, 0.1, 0) * CFrame.Angles(0.3, 0.2, 0.4))
            mkPart("NF_ChB", Vector3.new(0.23, 0.06, 0.23), skinDef.accent, Enum.Material.Neon, CFrame.new(0, 0.72, 0) * CFrame.Angles(-0.3, 0.5, -0.3))
        end
        model.PrimaryPart = shaft
    else
        local belly = mkPart("NF_Body", Vector3.new(0.26, 0.48, 0.12), skinDef.body, Enum.Material.Glass, CFrame.new(0, 0.12, 0))
        belly.Transparency = 0.15
        local base = mkPart("NF_Neck", Vector3.new(0.14, 0.36, 0.14), skinDef.body, Enum.Material.Glass, CFrame.new(0, -0.26, 0))
        base.Transparency = 0.15
        mkPart("NF_ShA", Vector3.new(0.08, 0.34, 0.04), skinDef.trim, Enum.Material.Neon, CFrame.new(-0.06, 0.42, 0) * CFrame.Angles(0, 0, 0.14))
        mkPart("NF_ShB", Vector3.new(0.08, 0.28, 0.04), skinDef.accent, Enum.Material.Neon, CFrame.new(0.06, 0.39, 0) * CFrame.Angles(0, 0, -0.14))
        mkPart("NF_Wrap", Vector3.new(0.28, 0.08, 0.14), skinDef.accent, Enum.Material.Neon, CFrame.new(0, -0.08, 0))
        model.PrimaryPart = belly
    end
    return model
end

-- ============================================================
-- 4B. SAIMAI SKIN UNLOCK ENGINE (CLIENTGUARD-SAFE / ZERO-FLAG)
-- ============================================================
-- Verified against decompiled SaimaiClient.ClientGuard:
--   1. Never writes LocalPlayer SaimaiSkin_bat/knife attributes (avoids Attr_Bat / Attr_Knife)
--   2. Never writes model WeaponSkin attribute (avoids ModelAttr_SaimaiBat/Knife)
--   3. Never writes VisualMesh.Transparency (uses LocalTransparencyModifier = 1; avoids SwapMesh_)
--   4. Never parents MeshParts inside Character/Weapon (renders in CurrentCamera; avoids FakeMesh_ / ClonedSkin_)
--   5. Keeps native RainbowUI.SkinHitFx (kill / hit mode) without extra fake VFX
do
    local P   = Svc.LP
    local RS  = Svc.RS
    local RUN = Svc.Run

    local SLOTS      = { bat = "SaimaiBat", knife = "SaimaiKnife" }
    local SKIN_ATTR  = { bat = "SaimaiSkin_bat", knife = "SaimaiSkin_knife" }
    local REACH      = 12
    local BIND_NAME  = "NF_SaimaiSkinPose"
    local STAGE_NAME = "NF_SkinStage"

    local S = nil
    local stageFolder = nil

    local function ensureStage()
        local cam = workspace.CurrentCamera
        if not cam then return nil end
        if stageFolder and stageFolder.Parent == cam then
            return stageFolder
        end
        if stageFolder and stageFolder.Parent then
            stageFolder.Parent = cam
            return stageFolder
        end
        local old = cam:FindFirstChild(STAGE_NAME)
        if old then pcall(function() old:Destroy() end) end
        stageFolder = Instance.new("Folder")
        stageFolder.Name = STAGE_NAME
        stageFolder.Parent = cam
        return stageFolder
    end

    local function syncHubLabels(slot, id)
        if slot == "bat" then
            Cfg.SkinBat = id
            Rt.SelectedSkin.bat = id
            if Rt.StatLabels.SkinBat then
                local d = Act.GetSkinDef("bat", id)
                Rt.StatLabels.SkinBat.Text = d and d.name or id
            end
        elseif slot == "knife" then
            Cfg.SkinKnife = id
            Rt.SelectedSkin.knife = id
            if Rt.StatLabels.SkinKnife then
                local d = Act.GetSkinDef("knife", id)
                Rt.StatLabels.SkinKnife.Text = d and d.name or id
            end
        end
        if type(Act.RefreshSkinsModal) == "function" then
            pcall(Act.RefreshSkinsModal)
        end
        if type(Act.RefreshOverviewCards) == "function" then
            pcall(Act.RefreshOverviewCards)
        end
    end

    local function initSkinUnlockEngine()
        local CAT
        if not pcall(function()
            local ui = RS:FindFirstChild("SaimaiUI") or RS:WaitForChild("SaimaiUI", 12)
            local pages = ui and (ui:FindFirstChild("Pages") or ui:WaitForChild("Pages", 8))
            local skinPage = pages and (pages:FindFirstChild("Skin") or pages:WaitForChild("Skin", 8))
            local skinData = skinPage and (skinPage:FindFirstChild("SkinData") or skinPage:WaitForChild("SkinData", 8))
            CAT = require(skinData)
        end) or type(CAT) ~= "table" or type(CAT.Weapons) ~= "table" then
            return warn("[skin] catalog missing")
        end

        local okFx, FXS = pcall(function()
            return require(RS.RainbowUI.WeaponSkins)
        end)

        local GEN = (tonumber(Env.NF_SaimaiSkinGen) or 0) + 1
        Env.NF_SaimaiSkinGen = GEN

        S = {
            pick = {}, built = {}, slots = {}, hooks = {}, gen = GEN,
            lastBuildTry = {},
            hitFxMode = (Cfg.SkinHitFxMode == "hit") and "hit" or "kill",
        }

        local function alive()
            return Rt.Running and tonumber(Env.NF_SaimaiSkinGen) == S.gen
        end

        local function hook(conn)
            S.hooks[#S.hooks + 1] = conn
        end

        local BY = {}
        local FXM = {}

        for _, w in ipairs(CAT.Weapons) do
            local m = {}
            for _, s in ipairs(w.skins) do
                m[s.id] = s
            end
            BY[w.id] = m
        end

        if okFx and type(FXS) == "table" and type(FXS.Weapons) == "table" then
            for slot, w in pairs(FXS.Weapons) do
                local m = {}
                if type(w) == "table" and type(w.Skins) == "table" then
                    for id, s in pairs(w.Skins) do
                        if type(s) == "table" and type(s.HitFx) == "string" and s.HitFx ~= "" then
                            m[id] = s.HitFx
                        end
                    end
                end
                FXM[slot] = m
            end
        end

        local function fxOf(slot, id)
            local m = FXM[slot]
            return m and m[id]
        end

        -- Sync all skins from SaimaiUI.Pages.Skin.SkinData into Hub SkinCatalog
        for _, w in ipairs(CAT.Weapons) do
            local slot = w.id
            SkinCatalog[slot] = SkinCatalog[slot] or {}
            local byCat = {}
            for _, entry in ipairs(SkinCatalog[slot]) do
                byCat[entry.id] = entry
            end
            for _, sk in ipairs(w.skins) do
                local hitFxName = fxOf(slot, sk.id)
                local existing = byCat[sk.id]
                if existing then
                    if type(sk.name) == "string" and sk.name ~= "" then existing.name = sk.name end
                    if type(sk.templateName) == "string" and sk.templateName ~= "" then existing.tmpl = sk.templateName end
                    if type(sk.rarity) == "string" and sk.rarity ~= "" then existing.rarity = sk.rarity end
                    if hitFxName then existing.hitFx = hitFxName end
                else
                    local rar = (type(sk.rarity) == "string" and sk.rarity ~= "") and sk.rarity or "Legendary"
                    local acc = RarityColors[rar] or Color3.fromRGB(235, 36, 86)
                    local newEntry = {
                        id       = sk.id,
                        name     = (type(sk.name) == "string" and sk.name ~= "") and sk.name or tostring(sk.id),
                        rarity   = rar,
                        tag      = hitFxName and "Native HitFX" or "Skin",
                        tmpl     = (type(sk.templateName) == "string") and sk.templateName or "",
                        hitFx    = hitFxName or "",
                        accent   = acc,
                        body     = acc:Lerp(Color3.fromRGB(28, 30, 44), 0.45),
                        trim     = acc:Lerp(Color3.new(1, 1, 1), 0.4),
                        meshId   = "",
                        colorMap = "",
                        descEN   = "Official Saimai Town skin with native Hit FX.",
                        descTH   = "สกินแท้จากเกม Saimai Town พร้อมเอฟเฟกต์ตีแท้",
                    }
                    table.insert(SkinCatalog[slot], newEntry)
                    byCat[sk.id] = newEntry
                end
            end
        end

        local function strip(src)
            local c = src:Clone()
            for _, d in ipairs(c:GetChildren()) do
                if not (d:IsA("DataModelMesh")
                    or d:IsA("Decal")
                    or d:IsA("SurfaceAppearance")
                    or d:IsA("Texture")) then
                    d:Destroy()
                end
            end
            return c
        end

        local function restoreMeshVisibility(model)
            if not model then return end
            local vm = model:FindFirstChild("VisualMesh")
            if vm and vm:IsA("BasePart") then
                pcall(function() vm.LocalTransparencyModifier = 0 end)
            end
            local fb = model:FindFirstChild("ClientVisualMesh")
            if fb and fb:IsA("BasePart") then
                pcall(function() fb.LocalTransparencyModifier = 0 end)
            end
        end

        local function clearSlotStage(slot)
            local rec = S.slots[slot]
            if rec then
                if rec.folder and rec.folder.Parent then
                    pcall(function() rec.folder:Destroy() end)
                end
                if rec.model then
                    restoreMeshVisibility(rec.model)
                end
                S.slots[slot] = nil
            end
            local st = ensureStage()
            if st then
                local old = st:FindFirstChild("Slot_" .. slot)
                if old then pcall(function() old:Destroy() end) end
            end
            S.built[slot] = "default"
        end

        local build

        build = function(slot)
            if not alive() then return end
            clearSlotStage(slot)

            local ch = P.Character
            local model = ch and ch:FindFirstChild(SLOTS[slot])
            if not model then return end
            local vm = model:FindFirstChild("VisualMesh")
            if not (vm and vm:IsA("BasePart")) then return end

            local id = S.pick[slot] or "default"
            local skin = id ~= "default" and BY[slot] and BY[slot][id]
            if not skin then
                restoreMeshVisibility(model)
                S.built[slot] = "default"
                return
            end

            local pack = RS:FindFirstChild("SaimaiWeaponModels")
            local name = skin.templateName
            local tmpl = pack and type(name) == "string" and pack:FindFirstChild(name)
            if not tmpl then
                restoreMeshVisibility(model)
                S.built[slot] = "default"
                return warn("[skin] no template " .. tostring(slot) .. "/" .. tostring(id))
            end

            local src = {}
            if tmpl:IsA("BasePart") then
                src[1] = tmpl
            else
                for _, d in ipairs(tmpl:GetDescendants()) do
                    if d:IsA("BasePart") then
                        src[#src + 1] = d
                    end
                end
            end
            if #src == 0 then
                restoreMeshVisibility(model)
                S.built[slot] = "default"
                return
            end

            local stage = ensureStage()
            if not stage then return end

            local slotFolder = Instance.new("Folder")
            slotFolder.Name = "Slot_" .. slot
            slotFolder.Parent = stage

            local m = okFx and FXS and FXS.Weapons and FXS.Weapons[slot] and FXS.Weapons[slot].Skins and FXS.Weapons[slot].Skins[id]
            local scale = (tonumber(m and m.MeshScale) or 1)
                * (tonumber(model:GetAttribute("WeaponScale")) or 1)
            local pivot = tmpl:GetPivot()
            local box = Instance.new("Model")
            local temp = {}

            for _, s in ipairs(src) do
                local p = strip(s)
                p.Name = "SkinPart"
                p.Anchored = true
                p.CanCollide = false
                p.CanQuery = false
                p.CanTouch = false
                p.CastShadow = false
                p.Massless = true
                local lcf = pivot:ToObjectSpace(s.CFrame)
                p.Size = s.Size * scale
                p.CFrame = CFrame.new(lcf.Position * scale) * lcf.Rotation
                p.Parent = box
                temp[#temp + 1] = { p = p, localCf = p.CFrame }
            end

            local centre = box:GetBoundingBox().Position
            local parts = {}
            for _, item in ipairs(temp) do
                local relCf = CFrame.new(-centre) * item.localCf
                item.p.CFrame = vm.CFrame * relCf
                item.p.Parent = slotFolder
                parts[#parts + 1] = { p = item.p, rel = relCf }
            end
            box:Destroy()

            -- Hide original mesh ONLY via LocalTransparencyModifier (ClientGuard checks Transparency >= 0.9)
            pcall(function() vm.LocalTransparencyModifier = 1 end)
            local fb = model:FindFirstChild("ClientVisualMesh")
            if fb and fb:IsA("BasePart") then
                pcall(function() fb.LocalTransparencyModifier = 1 end)
            end

            S.slots[slot] = {
                id = id,
                model = model,
                vm = vm,
                fb = fb,
                folder = slotFolder,
                parts = parts,
            }
            S.built[slot] = id
        end

        CAT.isSkinOwned = function(_, _, id)
            return type(id) == "string" and id ~= ""
        end

        S.equip = function(_, slot, id)
            if not alive()
                or type(slot) ~= "string"
                or type(id) ~= "string"
                or not (BY[slot] and BY[slot][id]) then
                return false
            end
            S.pick[slot] = id
            syncHubLabels(slot, id)
            build(slot)
            return true
        end

        CAT.equipSkin = S.equip

        CAT.getEquippedSkin = function(_, weapon)
            local id = S.pick[weapon]
            if type(id) == "string" and id ~= "" then
                return id
            end
            return "default"
        end

        -- Per-frame pose sync inside CurrentCamera (zero Character/Weapon descendants, zero ClientGuard flags)
        pcall(function() RUN:UnbindFromRenderStep(BIND_NAME) end)
        RUN:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Character.Value + 5, function()
            if not alive() then
                pcall(function() RUN:UnbindFromRenderStep(BIND_NAME) end)
                return
            end
            local bPick = S.pick.bat or "default"
            local kPick = S.pick.knife or "default"
            if bPick == "default" and kPick == "default" and not S.slots.bat and not S.slots.knife then
                return
            end
            local ch = P.Character
            if not ch then return end
            local now = os.clock()
            for slot, name in pairs(SLOTS) do
                local want = S.pick[slot] or "default"
                local rec = S.slots[slot]
                if want == "default" then
                    if rec then clearSlotStage(slot) end
                else
                    local model = ch:FindFirstChild(name)
                    if model then
                        if not rec or rec.model ~= model or rec.id ~= want or not (rec.folder and rec.folder.Parent) then
                            if (now - (S.lastBuildTry[slot] or 0)) >= 0.5 then
                                S.lastBuildTry[slot] = now
                                build(slot)
                                rec = S.slots[slot]
                            end
                        end
                        if rec and rec.vm and rec.vm.Parent and #rec.parts > 0 then
                            local vm = rec.vm
                            if vm.LocalTransparencyModifier ~= 1 then vm.LocalTransparencyModifier = 1 end
                            local fb = rec.fb
                            if fb and fb.Parent and fb.LocalTransparencyModifier ~= 1 then
                                fb.LocalTransparencyModifier = 1
                            end
                            local vcf = vm.CFrame
                            for _, item in ipairs(rec.parts) do
                                if item.p and item.p.Parent then
                                    item.p.CFrame = vcf * item.rel
                                end
                            end
                        end
                    elseif rec then
                        clearSlotStage(slot)
                    end
                end
            end
        end)

        hook(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
            if alive() then
                ensureStage()
                for slot in pairs(SLOTS) do build(slot) end
            end
        end))

        hook(P.CharacterAdded:Connect(function()
            task.delay(0.3, function()
                if not alive() then return end
                for slot in pairs(SLOTS) do build(slot) end
            end)
        end))

        function S.cleanup()
            Env.NF_SaimaiSkinGen = (tonumber(Env.NF_SaimaiSkinGen) or 0) + 1
            pcall(function() RUN:UnbindFromRenderStep(BIND_NAME) end)
            for _, c in ipairs(S.hooks) do
                pcall(function() c:Disconnect() end)
            end
            S.hooks = {}
            for slot in pairs(SLOTS) do
                clearSlotStage(slot)
            end
            local ch = P.Character
            if ch then
                for _, name in pairs(SLOTS) do
                    restoreMeshVisibility(ch:FindFirstChild(name))
                end
            end
            if stageFolder and stageFolder.Parent then
                pcall(function() stageFolder:Destroy() end)
            end
            stageFolder = nil
        end

        local okHit, FX = pcall(function()
            return require(RS.RainbowUI.SkinHitFx)
        end)

        if okHit and type(FX) == "table" and type(FX.play) == "function" then
            local raw = FX.play
            local px, py, pz, pat
            FX.play = function(name, pos, self)
                if type(name) ~= "string" or typeof(pos) ~= "Vector3" then
                    return
                end
                local now = os.clock()
                local qx = math.floor(pos.X * 100 + 0.5)
                local qy = math.floor(pos.Y * 100 + 0.5)
                local qz = math.floor(pos.Z * 100 + 0.5)
                if pat and S.playName == name
                    and px == qx and py == qy and pz == qz
                    and now - pat < 0.08 then
                    return
                end
                pat, px, py, pz = now, qx, qy, qz
                S.playName = name
                return raw(name, pos, self)
            end
        end

        local SWING = {
            batHit = "bat",
            batHeadCrit = "bat",
            knifeStab = "knife",
            knifeStabHeavy = "knife",
        }

        local lsfx, lat, lx, ly, lz = nil, 0, 0, 0, 0

        local function swing(payload)
            if not okHit or not alive() or type(payload) ~= "table" then
                return
            end
            local slot = SWING[payload.sfx]
            if not slot then
                return
            end
            if type(payload.fx) == "string" and payload.fx ~= "" then
                return
            end

            local ch = P.Character
            local model = ch and ch:FindFirstChild(SLOTS[slot])
            local grip = model and model:FindFirstChild("Handle")
            if not grip then
                return
            end

            local part = payload.part
            if typeof(part) == "Instance" and part:IsDescendantOf(ch) then
                return
            end

            local pos = payload.pos
            if typeof(pos) ~= "Vector3" then
                pos = (typeof(part) == "Instance" and part:IsA("BasePart")) and part.Position or nil
            end
            if not pos or (grip.Position - pos).Magnitude > REACH then
                return
            end

            local now = os.clock()
            local qx = math.floor(pos.X * 10 + 0.5)
            local qy = math.floor(pos.Y * 10 + 0.5)
            local qz = math.floor(pos.Z * 10 + 0.5)

            if lsfx == payload.sfx and now - lat < 0.12 then
                return
            end
            if lsfx == payload.sfx and lx == qx and ly == qy and lz == qz and now - lat < 0.25 then
                return
            end
            lsfx, lat, lx, ly, lz = payload.sfx, now, qx, qy, qz

            local fx = fxOf(slot, S.pick[slot] or "default")
            if not fx then
                return
            end

            if S.hitFxMode ~= "kill" then
                FX.play(fx, pos, false)
                return
            end

            local hum
            if typeof(part) == "Instance" then
                local m = part:FindFirstAncestorOfClass("Model")
                hum = m and m:FindFirstChildOfClass("Humanoid")
            end
            if not hum or hum.Health <= 0 then
                FX.play(fx, pos, false)
                return
            end
            task.delay(0.18, function()
                if hum.Parent and hum.Health <= 0 then
                    FX.play(fx, pos, false)
                end
            end)
        end

        S.setHitFxMode = function(mode)
            if mode == "hit" or mode == "kill" then
                S.hitFxMode = mode
                Cfg.SkinHitFxMode = mode
            end
            return S.hitFxMode
        end

        local reliable = RS:FindFirstChild("CombatRemote")
        if reliable and reliable:IsA("RemoteEvent") then
            hook(reliable.OnClientEvent:Connect(function(kind, payload)
                if kind == "combatSfx" then
                    swing(payload)
                end
            end))
        end

        local fast = RS:FindFirstChild("SaimaiSfxUnreliable")
        if fast and fast:IsA("UnreliableRemoteEvent") then
            hook(fast.OnClientEvent:Connect(swing))
        end

        function S.verify()
            local rows = { string.format("[skin] gen=%d mode=%s zeroflag=true", S.gen, S.hitFxMode) }
            for slot in pairs(SLOTS) do
                local rec = S.slots[slot]
                rows[#rows + 1] = string.format("%-6s pick=%-12s parts=%d", slot, tostring(S.pick[slot]), rec and #rec.parts or 0)
            end
            return table.concat(rows, "\n")
        end

        S.build = build
        S.track = swing
        _G.SAIMAI_SKIN_UNLOCK = S
        Hub.SkinUnlock = S

        -- Read-only initial pick (NEVER calls P:SetAttribute!)
        for slot, k in pairs(SKIN_ATTR) do
            local cfgPick = iff(slot == "bat", Cfg.SkinBat, Cfg.SkinKnife)
            local cur = P:GetAttribute(k)
            local id = "default"
            if LoadedFromConfig and type(cfgPick) == "string" and cfgPick ~= "" and BY[slot] and BY[slot][cfgPick] then
                id = cfgPick
            elseif type(cur) == "string" and cur ~= "" and BY[slot] and BY[slot][cur] then
                id = cur
            end
            S.pick[slot] = id
            syncHubLabels(slot, id)
        end

        for slot in pairs(SLOTS) do
            build(slot)
        end
        if type(Act.RefreshSkinDropdowns) == "function" then
            pcall(Act.RefreshSkinDropdowns)
        end
    end

    function Act.EquipSkin(slot, id)
        if slot == "bat" then Cfg.SkinBat = id
        elseif slot == "knife" then Cfg.SkinKnife = id end
        if S and type(S.equip) == "function" then
            return S.equip(nil, slot, id)
        end
        return false
    end

    function Act.SetHitFxMode(mode)
        Cfg.SkinHitFxMode = (mode == "hit") and "hit" or "kill"
        if S and type(S.setHitFxMode) == "function" then
            return S.setHitFxMode(Cfg.SkinHitFxMode)
        end
        return Cfg.SkinHitFxMode
    end

    function Act.SyncEquippedSkins()
        if S and type(S.build) == "function" then
            for slot in pairs(SLOTS) do
                local want = iff(slot == "bat", Cfg.SkinBat, Cfg.SkinKnife)
                S.pick[slot] = want
                S.build(slot)
            end
        end
    end

    function Act.CleanupSkinUnlock()
        if S and type(S.cleanup) == "function" then
            pcall(S.cleanup)
        end
    end

    task.spawn(initSkinUnlockEngine)
end

function Act.FireAttack(targetModel, spinDir, boostSpin, rmbHeld)
    if not CombatRemote then CombatRemote = Svc.RS:FindFirstChild("CombatRemote", true) end
    if not CombatRemote then return false end
    local cam = workspace.CurrentCamera
    local camLook = cam and (cam.CFrame.LookVector * Vector3.new(1, 0, 1)) or Vector3.new(0, 0, -1)
    if camLook.Magnitude < 0.01 then camLook = Vector3.new(0, 0, -1) end
    CombatRemote:FireServer("attack", {
        moveState = "still",
        shiftHeld = false,
        rmbHeld   = rmbHeld and true or false,
        stealth   = false,
        target    = targetModel,
        spinDir   = spinDir or "",
        boostSpin = boostSpin and true or false,
        camLook   = camLook.Unit,
        moveDir   = Vector3.zero,
    })
    return true
end

function Act.FireContact(targetModel)
    if not CombatRemote or not targetModel or not Rt.Nonce then return end
    CombatRemote:FireServer("meleeContact", { target = targetModel, swingNonce = Rt.Nonce })
end

function Act.FireHeadCrit(targetModel)
    if not CombatRemote or not targetModel or not Rt.Nonce then return end
    local h = Act.HeadOf(targetModel)
    CombatRemote:FireServer("batHeadCrit", {
        target     = targetModel,
        swingNonce = Rt.Nonce,
        hitPt      = h and h.Position or targetModel:GetPivot().Position,
    })
end

-- ============================================================
-- 5. ULTRA WINDUI v8.0 SHELL (5 CUSTOM THEMES + 3D SKIN VAULT)
-- ============================================================
local WindUI = loadstring(game:HttpGet(
    "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"
))()

-- Lightweight ScreenGui for ESP + Draggable Neon Toggle Pill + 3D Skin Preview Modal
local sg = Instance.new("ScreenGui")
sg.Name = "NongFinland_SaimaiOverlay"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.DisplayOrder = 999
sg.Parent = getGuiParent()
Rt.UI.SG = sg
Rt.UI.WindUI = WindUI

-- Map legacy theme keys to WindUI theme names
local LegacyThemeMap = {
    crimson = "ObsidianCrimson",
    violet  = "CyberAmethyst",
    cyan    = "SurgicalIce",
    sakura  = "AxelSunset",
    emerald = "PhantomJade",
}
if LegacyThemeMap[Cfg.Theme] then
    Cfg.Theme = LegacyThemeMap[Cfg.Theme]
end

local ThemeAccents = {
    ObsidianCrimson = { Accent = Color3.fromHex("#FF2A5F"), Bright = Color3.fromHex("#FF7AA0"), Bg = Color3.fromHex("#0A0910") },
    CyberAmethyst   = { Accent = Color3.fromHex("#A855F7"), Bright = Color3.fromHex("#E879F9"), Bg = Color3.fromHex("#0B0814") },
    SurgicalIce     = { Accent = Color3.fromHex("#00E5FF"), Bright = Color3.fromHex("#7CEEFF"), Bg = Color3.fromHex("#070E14") },
    AxelSunset      = { Accent = Color3.fromHex("#FF8800"), Bright = Color3.fromHex("#FFCC00"), Bg = Color3.fromHex("#161109") },
    PhantomJade     = { Accent = Color3.fromHex("#10B981"), Bright = Color3.fromHex("#5EEAD4"), Bg = Color3.fromHex("#06110D") },
}
if not ThemeAccents[Cfg.Theme] then Cfg.Theme = "ObsidianCrimson" end
Rt.ThemeNow = ThemeAccents[Cfg.Theme]

-- Register 5 Ultra-Cool Custom WindUI Themes
local function registerThemes()
    local defs = {
        {
            Name = "ObsidianCrimson",
            Accent = "#FF2A5F", Background = "#09090F", Outline = "#FF3B6B",
            Text = "#F7F7FF", Placeholder = "#9AA0B8", Button = "#18131E", ButtonHover = "#271A2B",
            Icon = "#FF5C8A", Hover = "#FF4D79", WindowBackground = "#08080D",
            TabBackground = "#14111B", TabTitle = "#EDEBF6", TabIcon = "#FF5C8A",
            ElementBackground = "#12101A", ElementBackgroundHover = "#1E1626",
            ElementTitle = "#F7F7FF", ElementDesc = "#B8B2CC", ElementIcon = "#FF4D79",
            PopupBackground = "#0E0C15", PopupTitle = "#F7F7FF", PopupContent = "#D8D2E8", PopupIcon = "#FF5C8A",
            Toggle = "#1E1726", ToggleBar = "#FF2A5F", Checkbox = "#1E1726", CheckboxIcon = "#FF7AA0",
            Slider = "#1E1726", SliderThumb = "#FF3B6B",
        },
        {
            Name = "CyberAmethyst",
            Accent = "#A855F7", Background = "#0B0814", Outline = "#C084FC",
            Text = "#F6F2FF", Placeholder = "#A594C8", Button = "#1A122B", ButtonHover = "#281A42",
            Icon = "#E879F9", Hover = "#C084FC", WindowBackground = "#090612",
            TabBackground = "#150F24", TabTitle = "#EFE8FF", TabIcon = "#D946EF",
            ElementBackground = "#140E22", ElementBackgroundHover = "#22163A",
            ElementTitle = "#F6F2FF", ElementDesc = "#C4B5E6", ElementIcon = "#C084FC",
            PopupBackground = "#110B1E", PopupTitle = "#F6F2FF", PopupContent = "#DCCDF8", PopupIcon = "#E879F9",
            Toggle = "#201536", ToggleBar = "#A855F7", Checkbox = "#201536", CheckboxIcon = "#F0ABFC",
            Slider = "#201536", SliderThumb = "#C084FC",
        },
        {
            Name = "SurgicalIce",
            Accent = "#00E5FF", Background = "#070D14", Outline = "#22D3EE",
            Text = "#F0FBFF", Placeholder = "#7FB2C4", Button = "#0E1D2A", ButtonHover = "#142D40",
            Icon = "#38BDF8", Hover = "#22D3EE", WindowBackground = "#060B12",
            TabBackground = "#0C1824", TabTitle = "#E0F7FF", TabIcon = "#22D3EE",
            ElementBackground = "#0B1622", ElementBackgroundHover = "#122436",
            ElementTitle = "#F0FBFF", ElementDesc = "#9AD4E6", ElementIcon = "#38BDF8",
            PopupBackground = "#09131E", PopupTitle = "#F0FBFF", PopupContent = "#BEEBFF", PopupIcon = "#22D3EE",
            Toggle = "#112436", ToggleBar = "#00E5FF", Checkbox = "#112436", CheckboxIcon = "#7CEEFF",
            Slider = "#112436", SliderThumb = "#22D3EE",
        },
        {
            Name = "AxelSunset",
            Accent = "#FF8800", Background = "#161109", Outline = "#FFAA00",
            Text = "#FFF8E7", Placeholder = "#E6A845", Button = "#2C1D09", ButtonHover = "#3D270B",
            Icon = "#FFCC00", Hover = "#FFBE33", WindowBackground = "#140F08",
            TabBackground = "#241808", TabTitle = "#F5E6C8", TabIcon = "#FFBB00",
            ElementBackground = "#241707", ElementBackgroundHover = "#332009",
            ElementTitle = "#FFF8E7", ElementDesc = "#FFBE4D", ElementIcon = "#FFAA00",
            PopupBackground = "#1A1208", PopupTitle = "#FFF8E7", PopupContent = "#FFD275", PopupIcon = "#FFCC00",
            Toggle = "#2C1D09", ToggleBar = "#FF9D00", Checkbox = "#2C1D09", CheckboxIcon = "#FFD000",
            Slider = "#2C1D09", SliderThumb = "#FFAA00",
        },
        {
            Name = "PhantomJade",
            Accent = "#10B981", Background = "#06110D", Outline = "#34D399",
            Text = "#ECFDF5", Placeholder = "#7BB59F", Button = "#0D241C", ButtonHover = "#14362A",
            Icon = "#34D399", Hover = "#2DD4BF", WindowBackground = "#050E0A",
            TabBackground = "#0B1E17", TabTitle = "#D1FAE5", TabIcon = "#34D399",
            ElementBackground = "#0A1B15", ElementBackgroundHover = "#122B22",
            ElementTitle = "#ECFDF5", ElementDesc = "#9ED9C3", ElementIcon = "#34D399",
            PopupBackground = "#081712", PopupTitle = "#ECFDF5", PopupContent = "#BBF7D0", PopupIcon = "#34D399",
            Toggle = "#102A20", ToggleBar = "#10B981", Checkbox = "#102A20", CheckboxIcon = "#6EE7B7",
            Slider = "#102A20", SliderThumb = "#34D399",
        },
    }

    for _, t in ipairs(defs) do
        pcall(function()
            WindUI:AddTheme({
                Name                         = t.Name,
                Accent                       = Color3.fromHex(t.Accent),
                Background                   = Color3.fromHex(t.Background),
                BackgroundTransparency       = 0,
                Outline                      = Color3.fromHex(t.Outline),
                Text                         = Color3.fromHex(t.Text),
                Placeholder                  = Color3.fromHex(t.Placeholder),
                Button                       = Color3.fromHex(t.Button),
                ButtonHover                  = Color3.fromHex(t.ButtonHover),
                Icon                         = Color3.fromHex(t.Icon),
                Hover                        = Color3.fromHex(t.Hover),
                WindowBackground             = Color3.fromHex(t.WindowBackground),
                WindowShadow                 = Color3.fromHex("#000000"),
                WindowTopbarButtonIcon       = Color3.fromHex(t.Icon),
                WindowTopbarTitle            = Color3.fromHex(t.Text),
                WindowTopbarAuthor           = Color3.fromHex(t.Outline),
                WindowTopbarIcon             = Color3.fromHex(t.Accent),
                TabBackground                = Color3.fromHex(t.TabBackground),
                TabTitle                     = Color3.fromHex(t.TabTitle),
                TabIcon                      = Color3.fromHex(t.TabIcon),
                ElementBackground            = Color3.fromHex(t.ElementBackground),
                ElementBackgroundHover       = Color3.fromHex(t.ElementBackgroundHover),
                ElementTitle                 = Color3.fromHex(t.ElementTitle),
                ElementDesc                  = Color3.fromHex(t.ElementDesc),
                ElementIcon                  = Color3.fromHex(t.ElementIcon),
                PopupBackground              = Color3.fromHex(t.PopupBackground),
                PopupBackgroundTransparency  = 0,
                PopupTitle                   = Color3.fromHex(t.PopupTitle),
                PopupContent                 = Color3.fromHex(t.PopupContent),
                PopupIcon                    = Color3.fromHex(t.PopupIcon),
                DialogBackground             = Color3.fromHex(t.PopupBackground),
                DialogBackgroundTransparency = 0,
                DialogTitle                  = Color3.fromHex(t.PopupTitle),
                DialogContent                = Color3.fromHex(t.PopupContent),
                DialogIcon                   = Color3.fromHex(t.PopupIcon),
                Toggle                       = Color3.fromHex(t.Toggle),
                ToggleBar                    = Color3.fromHex(t.ToggleBar),
                Checkbox                     = Color3.fromHex(t.Checkbox),
                CheckboxIcon                 = Color3.fromHex(t.CheckboxIcon),
                Slider                       = Color3.fromHex(t.Slider),
                SliderThumb                  = Color3.fromHex(t.SliderThumb),
            })
        end)
    end
end
registerThemes()

local WALLPAPER_ID = "rbxassetid://86949082023913"

local Window = WindUI:CreateWindow({
    Title  = "NongFinland Hub — Saimai Town",
    Author = "Studio OS v8.0 • Zero-Flag",
    Folder = "NongFinland_Saimai",

    Size    = UDim2.fromOffset(640, 480),
    MinSize = Vector2.new(560, 380),
    MaxSize = Vector2.new(900, 620),

    Transparent                 = true,
    Theme                       = Cfg.Theme,
    Resizable                   = true,
    SideBarWidth                = 205,
    BackgroundImageTransparency = 0.52,
    HideSearchBar               = true,
    ScrollBarEnabled            = false,

    User = {
        Enabled   = true,
        Anonymous = false,
        Callback  = function()
            Act.Notify("Logged in as " .. Svc.LP.DisplayName .. " (@" .. Svc.LP.Name .. ")", "user")
        end,
    },
})
Rt.UI.Window = Window

if Cfg.UseWallpaper then
    pcall(function() Window:SetBackgroundImage(WALLPAPER_ID) end)
end

pcall(function() WindUI:SetTheme(Cfg.Theme) end)
pcall(function()
    local kc = Enum.KeyCode[Cfg.ToggleKey] or Enum.KeyCode.RightControl
    Window:SetToggleKey(kc)
end)

-- Glowing Topbar Badges
pcall(function()
    Window:Tag({ Title = "v8.0",      Icon = "zap",    Color = Color3.fromHex("#38BDF8"), Radius = 6 })
    Window:Tag({ Title = "Zero-Flag", Icon = "shield", Color = Color3.fromHex("#10B981"), Radius = 6 })
    Window:Tag({ Title = "Saimai",    Icon = "flame",  Color = Color3.fromHex("#FF2A5F"), Radius = 6 })
end)

pcall(function()
    Window:EditOpenButton({
        Title           = "NongFinland Hub",
        CornerRadius    = UDim.new(0, 14),
        StrokeThickness = 2,
        Color           = ColorSequence.new(
            Color3.fromHex("FF2A5F"),
            Color3.fromHex("7C3AED")
        ),
        OnlyMobile = true,
        Enabled    = true,
        Draggable  = true,
    })
end)

-- ============================================================
-- 6. DRAGGABLE NEON FLOATING TOGGLE PILL (PC + MOBILE)
-- ============================================================
local pillBtn = Instance.new("TextButton")
pillBtn.Name = "NF_TogglePill"
pillBtn.Size = UDim2.fromOffset(146, 36)
pillBtn.Position = UDim2.new(0, 14, 0, 14)
pillBtn.BackgroundColor3 = Rt.ThemeNow.Bg
pillBtn.BackgroundTransparency = 0.12
pillBtn.Text = ""
pillBtn.AutoButtonColor = false
pillBtn.ZIndex = 20
pillBtn.Parent = sg
do
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = pillBtn
    local st = Instance.new("UIStroke"); st.Name = "PillStroke"; st.Color = Rt.ThemeNow.Accent; st.Thickness = 1.5; st.Transparency = 0.15; st.Parent = pillBtn
    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(165, 165, 195))
    grad.Rotation = 90
    grad.Parent = pillBtn

    local dot = Instance.new("Frame")
    dot.Name = "PillDot"
    dot.Size = UDim2.fromOffset(8, 8)
    dot.Position = UDim2.new(0, 12, 0.5, -4)
    dot.BackgroundColor3 = Rt.ThemeNow.Accent
    dot.BorderSizePixel = 0
    dot.ZIndex = 21
    dot.Parent = pillBtn
    local dc = Instance.new("UICorner"); dc.CornerRadius = UDim.new(1, 0); dc.Parent = dot

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -30, 1, 0)
    lbl.Position = UDim2.new(0, 26, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.FontFace = safeFont(Enum.FontWeight.Bold)
    lbl.TextSize = 12
    lbl.TextColor3 = Pal.Text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = "NongFinland"
    lbl.ZIndex = 21
    lbl.Parent = pillBtn

    local dragging, moved, dragStart, startPos = false, false, nil, nil
    pillBtn.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            dragStart = inp.Position
            startPos = pillBtn.Position
        end
    end)
    table.insert(Rt.Conns, Svc.UIS.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local delta = inp.Position - dragStart
            if delta.Magnitude > 5 then moved = true end
            pillBtn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
    table.insert(Rt.Conns, Svc.UIS.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            if dragging and not moved then
                pcall(function() Window:Toggle() end)
            end
            dragging = false
        end
    end))
end

local function refreshPillTheme()
    local th = ThemeAccents[Cfg.Theme] or ThemeAccents.ObsidianCrimson
    Rt.ThemeNow = th
    pillBtn.BackgroundColor3 = th.Bg
    local st = pillBtn:FindFirstChild("PillStroke")
    if st then st.Color = th.Accent end
    local dot = pillBtn:FindFirstChild("PillDot")
    if dot then dot.BackgroundColor3 = th.Accent end
end

-- ============================================================
-- 7. OPTIONAL 360° 3D SKIN PREVIEW MODAL (MATCHES WINDUI THEME)
-- ============================================================
local modalBackdrop = Instance.new("TextButton")
modalBackdrop.Name = "NF_3DSkinBackdrop"
modalBackdrop.Size = UDim2.new(1, 0, 1, 0)
modalBackdrop.BackgroundColor3 = Color3.new(0, 0, 0)
modalBackdrop.BackgroundTransparency = 0.42
modalBackdrop.Text = ""
modalBackdrop.AutoButtonColor = false
modalBackdrop.Visible = false
modalBackdrop.ZIndex = 45
modalBackdrop.Parent = sg

do
    local sm = Instance.new("Frame")
    sm.Name = "WeaponSkinsModal"
    sm.Size = UDim2.new(0, 620, 0, 420)
    sm.AnchorPoint = Vector2.new(0.5, 0.5)
    sm.Position = UDim2.new(0.5, 0, 0.5, 0)
    sm.BackgroundColor3 = Color3.fromHex("#0C0B13")
    sm.BackgroundTransparency = 0.04
    sm.BorderSizePixel = 0
    sm.ZIndex = 46
    sm.Parent = modalBackdrop
    local smC = Instance.new("UICorner"); smC.CornerRadius = UDim.new(0, 14); smC.Parent = sm
    local smSt = Instance.new("UIStroke"); smSt.Color = Rt.ThemeNow.Accent; smSt.Thickness = 1.5; smSt.Parent = sm

    local smTitle = Instance.new("TextLabel")
    smTitle.Size = UDim2.new(1, -60, 0, 44)
    smTitle.Position = UDim2.new(0, 18, 0, 0)
    smTitle.BackgroundTransparency = 1
    smTitle.FontFace = safeFont(Enum.FontWeight.Bold)
    smTitle.TextSize = 14
    smTitle.TextColor3 = Pal.Text
    smTitle.TextXAlignment = Enum.TextXAlignment.Left
    smTitle.Text = "✦  3D WEAPON SKIN VAULT (ZERO-FLAG)"
    smTitle.ZIndex = 48
    smTitle.Parent = sm

    local smClose = Instance.new("TextButton")
    smClose.Size = UDim2.new(0, 28, 0, 28)
    smClose.Position = UDim2.new(1, -38, 0, 8)
    smClose.BackgroundColor3 = Pal.BgCard
    smClose.FontFace = safeFont(Enum.FontWeight.Bold)
    smClose.TextSize = 14
    smClose.TextColor3 = Pal.Sub
    smClose.Text = "×"
    smClose.AutoButtonColor = false
    smClose.ZIndex = 48
    smClose.Parent = sm
    local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 7); cc.Parent = smClose

    local tabBat = Instance.new("TextButton")
    tabBat.Size = UDim2.new(0.5, -20, 0, 32)
    tabBat.Position = UDim2.new(0, 14, 0, 50)
    tabBat.FontFace = safeFont(Enum.FontWeight.Bold)
    tabBat.TextSize = 12
    tabBat.Text = "ไม้พลู (Bat)"
    tabBat.AutoButtonColor = false
    tabBat.ZIndex = 48
    tabBat.Parent = sm
    local tbC = Instance.new("UICorner"); tbC.CornerRadius = UDim.new(0, 8); tbC.Parent = tabBat
    local tabBatSt = Instance.new("UIStroke"); tabBatSt.Color = Pal.Border; tabBatSt.Parent = tabBat

    local tabKnife = Instance.new("TextButton")
    tabKnife.Size = UDim2.new(0.5, -20, 0, 32)
    tabKnife.Position = UDim2.new(0.5, 6, 0, 50)
    tabKnife.FontFace = safeFont(Enum.FontWeight.Bold)
    tabKnife.TextSize = 12
    tabKnife.Text = "ปากฉลาม (Knife)"
    tabKnife.AutoButtonColor = false
    tabKnife.ZIndex = 48
    tabKnife.Parent = sm
    local tkC = Instance.new("UICorner"); tkC.CornerRadius = UDim.new(0, 8); tkC.Parent = tabKnife
    local tabKnifeSt = Instance.new("UIStroke"); tabKnifeSt.Color = Pal.Border; tabKnifeSt.Parent = tabKnife

    local listScroll = Instance.new("ScrollingFrame")
    listScroll.Size = UDim2.new(0, 224, 1, -104)
    listScroll.Position = UDim2.new(0, 14, 0, 92)
    listScroll.BackgroundColor3 = Pal.BgWin
    listScroll.BorderSizePixel = 0
    listScroll.ScrollBarThickness = 3
    listScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    listScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    listScroll.ZIndex = 47
    listScroll.Parent = sm
    local lsC = Instance.new("UICorner"); lsC.CornerRadius = UDim.new(0, 10); lsC.Parent = listScroll
    local lsPad = Instance.new("UIPadding"); lsPad.PaddingTop = UDim.new(0, 6); lsPad.PaddingBottom = UDim.new(0, 6); lsPad.PaddingLeft = UDim.new(0, 6); lsPad.PaddingRight = UDim.new(0, 6); lsPad.Parent = listScroll
    local lLay = Instance.new("UIListLayout"); lLay.Padding = UDim.new(0, 6); lLay.SortOrder = Enum.SortOrder.LayoutOrder; lLay.Parent = listScroll

    local rightPanel = Instance.new("Frame")
    rightPanel.Size = UDim2.new(1, -264, 1, -104)
    rightPanel.Position = UDim2.new(0, 250, 0, 92)
    rightPanel.BackgroundTransparency = 1
    rightPanel.ZIndex = 47
    rightPanel.Parent = sm

    local vpBox = Instance.new("Frame")
    vpBox.Size = UDim2.new(1, 0, 0, 206)
    vpBox.BackgroundColor3 = Pal.BgWin
    vpBox.BorderSizePixel = 0
    vpBox.ZIndex = 48
    vpBox.Parent = rightPanel
    local vbC = Instance.new("UICorner"); vbC.CornerRadius = UDim.new(0, 10); vbC.Parent = vpBox
    local vpStroke = Instance.new("UIStroke"); vpStroke.Color = Rt.ThemeNow.Accent; vpStroke.Thickness = 1.5; vpStroke.Parent = vpBox

    local vp = Instance.new("ViewportFrame")
    vp.Size = UDim2.new(1, -4, 1, -4)
    vp.Position = UDim2.new(0, 2, 0, 2)
    vp.BackgroundTransparency = 1
    vp.Ambient = Color3.fromRGB(195, 190, 210)
    vp.LightColor = Color3.fromRGB(255, 250, 245)
    vp.LightDirection = Vector3.new(-0.5, -0.8, -0.9)
    vp.ZIndex = 49
    vp.Parent = vpBox
    local vpCam = Instance.new("Camera"); vpCam.FieldOfView = 30; vpCam.Parent = vp
    vp.CurrentCamera = vpCam

    local pTitle = Instance.new("TextLabel")
    pTitle.Size = UDim2.new(1, 0, 0, 22)
    pTitle.Position = UDim2.new(0, 0, 0, 214)
    pTitle.BackgroundTransparency = 1
    pTitle.FontFace = safeFont(Enum.FontWeight.Bold)
    pTitle.TextSize = 14
    pTitle.TextXAlignment = Enum.TextXAlignment.Left
    pTitle.ZIndex = 48
    pTitle.Parent = rightPanel

    local pDesc = Instance.new("TextLabel")
    pDesc.Size = UDim2.new(1, 0, 0, 34)
    pDesc.Position = UDim2.new(0, 0, 0, 238)
    pDesc.BackgroundTransparency = 1
    pDesc.FontFace = safeFont(Enum.FontWeight.Regular)
    pDesc.TextSize = 11
    pDesc.TextColor3 = Pal.Sub
    pDesc.TextXAlignment = Enum.TextXAlignment.Left
    pDesc.TextWrapped = true
    pDesc.ZIndex = 48
    pDesc.Parent = rightPanel

    local btnEquip = Instance.new("TextButton")
    btnEquip.Size = UDim2.new(1, 0, 0, 38)
    btnEquip.Position = UDim2.new(0, 0, 1, -38)
    btnEquip.FontFace = safeFont(Enum.FontWeight.Bold)
    btnEquip.TextSize = 12
    btnEquip.TextColor3 = Color3.new(1, 1, 1)
    btnEquip.AutoButtonColor = false
    btnEquip.ZIndex = 49
    btnEquip.Parent = rightPanel
    local beC = Instance.new("UICorner"); beC.CornerRadius = UDim.new(0, 9); beC.Parent = btnEquip

    local vpState = { model = nil, baseCf = CFrame.identity, yaw = 0 }

    local function showPreview(weapon, skinDef)
        if not skinDef then return end
        if vpState.model then vpState.model:Destroy(); vpState.model = nil end
        local m = Act.Build3DModel(weapon, skinDef, true)
        local cf, sz = m:GetBoundingBox()
        local orient = CFrame.identity
        if sz.Y >= sz.X and sz.Y >= sz.Z then
            orient = CFrame.Angles(0, 0, math.rad(-90))
        elseif sz.Z > sz.X and sz.Z > sz.Y then
            orient = CFrame.Angles(0, math.rad(90), 0)
        end
        vpState.baseCf = orient * CFrame.new(-cf.Position) * m:GetPivot()
        local maxD = math.max(sz.X, sz.Y, sz.Z, 0.7)
        m:PivotTo(CFrame.Angles(0, vpState.yaw, 0) * CFrame.Angles(0, 0, 0.45) * vpState.baseCf)
        m.Parent = vp
        vpState.model = m
        vpCam.CFrame = CFrame.new(Vector3.new(0, 0, maxD * 1.8), Vector3.new(0, 0, 0))

        vpStroke.Color = skinDef.accent
        smSt.Color = skinDef.accent:Lerp(Pal.Border, 0.35)
        pTitle.Text = skinDef.name .. " (" .. skinDef.rarity .. ")"
        pTitle.TextColor3 = skinDef.accent
        pDesc.Text = iff(Cfg.Lang == "TH", skinDef.descTH, skinDef.descEN)

        local activeId = iff(weapon == "bat", Cfg.SkinBat, Cfg.SkinKnife)
        local isEq = (activeId == skinDef.id)
        btnEquip.Text = iff(isEq, "ใส่อยู่ (Equipped)", "ใส่สกิน (Equip Skin)")
        btnEquip.BackgroundColor3 = iff(isEq, skinDef.accent, Pal.BgCardHov)
    end

    local function rebuildSkinList()
        for _, c in ipairs(listScroll:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        local w = Rt.ActiveSkinTab
        local isBat = (w == "bat")
        tabBat.BackgroundColor3 = iff(isBat, Rt.ThemeNow.Accent:Lerp(Pal.BgCard, 0.72), Pal.BgWin)
        tabBat.TextColor3 = iff(isBat, Pal.Text, Pal.Sub)
        tabBatSt.Color = iff(isBat, Rt.ThemeNow.Accent, Pal.Border)
        tabKnife.BackgroundColor3 = iff(not isBat, Rt.ThemeNow.Accent:Lerp(Pal.BgCard, 0.72), Pal.BgWin)
        tabKnife.TextColor3 = iff(not isBat, Pal.Text, Pal.Sub)
        tabKnifeSt.Color = iff(not isBat, Rt.ThemeNow.Accent, Pal.Border)

        local selId = Rt.SelectedSkin[w] or "default"
        local activeId = iff(w == "bat", Cfg.SkinBat, Cfg.SkinKnife)
        local selDef = Act.GetSkinDef(w, selId)

        for idx, item in ipairs(SkinCatalog[w] or {}) do
            local isSel = (selDef and item.id == selDef.id)
            local isAct = (item.id == activeId)

            local row = Instance.new("TextButton")
            row.Size = UDim2.new(1, 0, 0, 44)
            row.BackgroundColor3 = iff(isSel, item.accent:Lerp(Pal.BgCard, 0.78), Pal.BgCard)
            row.Text = ""
            row.AutoButtonColor = false
            row.LayoutOrder = idx
            row.ZIndex = 48
            row.Parent = listScroll
            local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 8); rc.Parent = row
            local rs = Instance.new("UIStroke"); rs.Color = iff(isSel, item.accent, Pal.Border); rs.Parent = row

            local rTit = Instance.new("TextLabel")
            rTit.Size = UDim2.new(1, -68, 0, 18)
            rTit.Position = UDim2.new(0, 12, 0, 6)
            rTit.BackgroundTransparency = 1
            rTit.FontFace = safeFont(Enum.FontWeight.Bold)
            rTit.TextSize = 12
            rTit.TextColor3 = Pal.Text
            rTit.TextXAlignment = Enum.TextXAlignment.Left
            rTit.Text = item.name
            rTit.ZIndex = 49
            rTit.Parent = row

            local rSub = Instance.new("TextLabel")
            rSub.Size = UDim2.new(1, -68, 0, 13)
            rSub.Position = UDim2.new(0, 12, 0, 24)
            rSub.BackgroundTransparency = 1
            rSub.FontFace = safeFont(Enum.FontWeight.Regular)
            rSub.TextSize = 10
            rSub.TextColor3 = Pal.Sub
            rSub.TextXAlignment = Enum.TextXAlignment.Left
            rSub.Text = item.rarity
            rSub.ZIndex = 49
            rSub.Parent = row

            if isAct then
                local pill = Instance.new("TextLabel")
                pill.Size = UDim2.new(0, 50, 0, 20)
                pill.Position = UDim2.new(1, -56, 0.5, -10)
                pill.BackgroundColor3 = item.accent:Lerp(Pal.BgWin, 0.72)
                pill.FontFace = safeFont(Enum.FontWeight.Bold)
                pill.TextSize = 9
                pill.TextColor3 = item.accent
                pill.Text = "ACTIVE"
                pill.ZIndex = 49
                pill.Parent = row
                local pc = Instance.new("UICorner"); pc.CornerRadius = UDim.new(0, 5); pc.Parent = pill
            end

            row.MouseButton1Click:Connect(function()
                Rt.SelectedSkin[w] = item.id
                rebuildSkinList()
            end)
        end

        showPreview(w, selDef)
    end

    btnEquip.MouseButton1Click:Connect(function()
        local w = Rt.ActiveSkinTab
        local selId = Rt.SelectedSkin[w]
        Act.EquipSkin(w, selId)
        rebuildSkinList()
        local eqDef = Act.GetSkinDef(w, selId)
        Act.Notify("Equipped " .. (eqDef and eqDef.name or selId), "sparkles")
    end)

    Act.RefreshSkinsModal = function()
        if modalBackdrop.Visible then rebuildSkinList() end
    end

    tabBat.MouseButton1Click:Connect(function() Rt.ActiveSkinTab = "bat"; rebuildSkinList() end)
    tabKnife.MouseButton1Click:Connect(function() Rt.ActiveSkinTab = "knife"; rebuildSkinList() end)
    smClose.MouseButton1Click:Connect(function() modalBackdrop.Visible = false end)
    modalBackdrop.MouseButton1Click:Connect(function() modalBackdrop.Visible = false end)

    local vpDrag, vpLastX = false, 0
    vp.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            vpDrag = true; vpLastX = inp.Position.X
        end
    end)
    table.insert(Rt.Conns, Svc.UIS.InputChanged:Connect(function(inp)
        if vpDrag and modalBackdrop.Visible and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local dx = inp.Position.X - vpLastX; vpLastX = inp.Position.X
            vpState.yaw = (vpState.yaw + dx * 0.018) % (math.pi * 2)
        end
    end))
    table.insert(Rt.Conns, Svc.UIS.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then vpDrag = false end
    end))
    table.insert(Rt.Conns, Svc.Run.RenderStepped:Connect(function(dt)
        if modalBackdrop.Visible and vpState.model then
            if not vpDrag then vpState.yaw = (vpState.yaw + dt * 0.9) % (math.pi * 2) end
            vpState.model:PivotTo(CFrame.Angles(0, vpState.yaw, 0) * CFrame.Angles(0, 0, 0.45) * vpState.baseCf)
        end
    end))

    function Act.OpenSkinsModal(tabName)
        Rt.ActiveSkinTab = tabName or "bat"
        Rt.SelectedSkin[Rt.ActiveSkinTab] = iff(Rt.ActiveSkinTab == "bat", Cfg.SkinBat, Cfg.SkinKnife)
        modalBackdrop.Visible = true
        rebuildSkinList()
    end
end

-- ============================================================
-- 8. WINDUI SECTIONS & TABS (ALL FEATURES PRESERVED 100%)
-- ============================================================
local secDash   = Window:Section({ Title = "Dashboard",       Opened = true })
local secCombat = Window:Section({ Title = "Combat",          Opened = true })
local secUtil   = Window:Section({ Title = "Utility & Skins", Opened = true })
local secSys    = Window:Section({ Title = "System",          Opened = true })

local tabHome  = secDash:Tab({   Title = "Overview",           Icon = "home",     Locked = false })
local tabBat   = secCombat:Tab({ Title = "ไม้พลู (Bat)",       Icon = "sword",    Locked = false })
local tabKnife = secCombat:Tab({ Title = "ปากฉลาม (Knife)",    Icon = "scissors", Locked = false })
local tabFist  = secCombat:Tab({ Title = "หมัด & เตะ",         Icon = "flame",    Locked = false })
local tabDef   = secUtil:Tab({   Title = "ป้องกัน & ESP",      Icon = "shield",   Locked = false })
local tabSkins = secUtil:Tab({   Title = "เสกสกิน (Skins)",    Icon = "sparkles", Locked = false })
local tabSet   = secSys:Tab({    Title = "ตั้งค่า (Settings)", Icon = "settings", Locked = false })

local Widgets = { Toggles = {}, Sliders = {}, Dropdowns = {} }

local function buildSkinChoices(slot)
    local vals, map = {}, {}
    for _, item in ipairs(SkinCatalog[slot] or {}) do
        local label = item.name .. " (" .. item.id .. ")"
        vals[#vals + 1] = label
        map[label] = item.id
    end
    return vals, map
end

local function skinLabelFor(slot, id)
    local d = Act.GetSkinDef(slot, id)
    return (d and d.name or tostring(id)) .. " (" .. tostring(id) .. ")"
end

-- -------------------- OVERVIEW TAB --------------------
tabHome:Section({ Title = "Live Telemetry & Status" })
tabHome:Divider()

local statsPara = tabHome:Paragraph({
    Title = "Live Telemetry",
    Desc  = "FPS: -- | Ping: -- ms | Uptime: 0m 00s\nOnline: -- | Weapon: -- | Nonce: Waiting",
})

local loadoutPara = tabHome:Paragraph({
    Title = "Active Loadout (Zero-Flag ClientGuard-Safe)",
    Desc  = "Preset: " .. Cfg.Preset .. " | Theme: " .. Cfg.Theme .. "\nBat Skin: " .. Cfg.SkinBat .. " | Knife Skin: " .. Cfg.SkinKnife .. " | Hit FX: " .. string.upper(Cfg.SkinHitFxMode),
})

tabHome:Section({ Title = "Quick Actions" })
tabHome:Divider()

tabHome:Button({
    Title = "เปิดคลังตัวอย่างสกิน 3D (360° Skin Vault)",
    Desc  = "ดูโมเดล 3D และเลือกใส่สกินไม้พลู / ปากฉลามแบบ Zero-Flag",
    Callback = function() Act.OpenSkinsModal("bat") end,
})

tabHome:Button({
    Title = "กดใช้ พันยา / เกราะ ทันที (Heal + Armor)",
    Desc  = "สั่งยิง CombatRemote heal และ useArmor ทันที 1 ครั้ง",
    Callback = function()
        if CombatRemote then
            CombatRemote:FireServer("heal", {})
            CombatRemote:FireServer("useArmor", {})
            Act.Notify("Sent heal + useArmor", "heart")
        end
    end,
})

tabHome:Button({
    Title = "บันทึกการตั้งค่าทั้งหมด (Save Config)",
    Desc  = "เซฟค่าเปิด/ปิด สกิน และธีมลงไฟล์ในเครื่อง",
    Callback = function()
        Act.Notify(iff(saveConfig(), "Config saved!", "Save unavailable on this executor"), "save")
    end,
})

function Act.RefreshOverviewCards()
    local bDef = Act.GetSkinDef("bat", Cfg.SkinBat)
    local kDef = Act.GetSkinDef("knife", Cfg.SkinKnife)
    local desc = string.format(
        "Preset: %s | Theme: %s\nBat: %s | Knife: %s | Hit FX: %s",
        tostring(Cfg.Preset), tostring(Cfg.Theme),
        bDef and bDef.name or tostring(Cfg.SkinBat),
        kDef and kDef.name or tostring(Cfg.SkinKnife),
        string.upper(tostring(Cfg.SkinHitFxMode))
    )
    pcall(function() loadoutPara:SetDesc(desc) end)
    if Widgets.SkinsStatusPara then
        pcall(function()
            Widgets.SkinsStatusPara:SetDesc(string.format(
                "Bat: %s\nKnife: %s\nNative Hit FX Mode: %s • ClientGuard Zero-Flag: ON",
                bDef and bDef.name or tostring(Cfg.SkinBat),
                kDef and kDef.name or tostring(Cfg.SkinKnife),
                string.upper(tostring(Cfg.SkinHitFxMode))
            ))
        end)
    end
end

function Act.UpdateTelemetry(fps, pingMs, upTxt, onlineCount, heldWeapon)
    local wLabel = iff(heldWeapon == "bat", "Bat", iff(heldWeapon == "knife", "Knife", "Fist"))
    local nonceTxt = iff(Rt.Nonce ~= nil, "Synced", "Waiting")
    local txt = string.format(
        "FPS: %d | Ping: %d ms | Uptime: %s\nOnline: %d | Weapon: %s | Nonce: %s",
        fps, pingMs, upTxt, onlineCount, wLabel, nonceTxt
    )
    pcall(function() statsPara:SetDesc(txt) end)
end

-- -------------------- BAT TAB --------------------
tabBat:Section({ Title = "ไม้พลู (Bat Combat)" })
tabBat:Divider()

Widgets.Toggles.BatNewCrit = tabBat:Toggle({
    Title = "คริหัวออโต้ (New Critical)",
    Desc  = "เพิ่มโอกาสตีติดคริหัวเมื่อถือไม้พลู",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.BatNewCrit,
    Callback = function(v)
        Cfg.BatNewCrit = v
        Act.Notify(iff(v, "เปิด คริหัวออโต้ (New Critical)", "ปิด คริหัวออโต้"), "sword")
    end,
})

tabBat:Keybind({
    Title = "คีย์ลัด เปิด/ปิด คริหัวออโต้",
    Desc  = "กดปุ่มเพื่อสลับ New Critical ทันที",
    Value = "X",
    Callback = function()
        local nxt = not Cfg.BatNewCrit
        Cfg.BatNewCrit = nxt
        pcall(function() Widgets.Toggles.BatNewCrit:Set(nxt) end)
        Act.Notify(iff(nxt, "เปิด คริหัวออโต้ !!", "ปิด คริหัวออโต้ !!"), "sword")
    end,
})

Widgets.Sliders.BatCritHitbox = tabBat:Slider({
    Title = "ระยะจับหัวคริ (Crit Hitbox)",
    Desc  = "ปรับระยะจับหัวสำหรับ New Critical",
    Step  = 0.5,
    Value = { Min = 2.0, Max = 12.0, Default = Cfg.BatCritHitbox },
    Callback = function(v) Cfg.BatCritHitbox = v end,
})

Widgets.Sliders.BatCritRate = tabBat:Slider({
    Title = "โอกาสติดคริ (Crit Rate %)",
    Desc  = "เปอร์เซ็นต์การยิงคริหัวเมื่อตี",
    Step  = 1,
    Value = { Min = 0, Max = 100, Default = Cfg.BatCritRate },
    Callback = function(v) Cfg.BatCritRate = v end,
})

Widgets.Toggles.BatSpinBoost = tabBat:Toggle({
    Title = "หมุนตี + พุ่ง (Bat Spin-Boost)",
    Desc  = "ฟาดหมุนพร้อมพุ่งล็อกตัวเมื่อคลิกตี",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.BatSpinBoost,
    Callback = function(v) Cfg.BatSpinBoost = v end,
})

Widgets.Toggles.BatCloseRevive = tabBat:Toggle({
    Title = "ตัดชุบ / ตัดยา (Close Revive)",
    Desc  = "บังคับฟาดซ้าย M90 เพื่อตีทะลุตอนศัตรูชุบหรือพันยา",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.BatCloseRevive,
    Callback = function(v) Cfg.BatCloseRevive = v end,
})

Widgets.Toggles.BatHeadMagnet = tabBat:Toggle({
    Title = "ดูดระยะหัว (Bat Head Magnet)",
    Desc  = "ประคองระยะให้ปลายไม้เข้าหัวเป้าหมายพอดี",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.BatHeadMagnet,
    Callback = function(v) Cfg.BatHeadMagnet = v end,
})

Widgets.Toggles.BatHeadCamLock = tabBat:Toggle({
    Title = "ล็อกกล้องที่หัว (Head Camera Lock)",
    Desc  = "ล็อกมุมกล้องไปที่หัวศัตรูใกล้สุดตอนถือไม้",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.BatHeadCamLock,
    Callback = function(v) Cfg.BatHeadCamLock = v end,
})

Widgets.Toggles.BatFastRecovery = tabBat:Toggle({
    Title = "ฟื้นตัวไว (Fast Recovery)",
    Desc  = "ขยับหรือแดชต่อได้ไวขึ้นทันทีหลังฟาด",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.BatFastRecovery,
    Callback = function(v) Cfg.BatFastRecovery = v end,
})

Widgets.Toggles.BatDoubleSwing = tabBat:Toggle({
    Title = "ฟาดต่อเนื่อง 2 เป้า (Double Swing)",
    Desc  = "ตีซ้ำเป้าหมายต่อไปในระยะทันทีหลังโดน",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.BatDoubleSwing,
    Callback = function(v) Cfg.BatDoubleSwing = v end,
})

tabBat:Button({
    Title = "เปิดคลังเสกสกินไม้พลู (Bat Skins 3D)",
    Desc  = "ดูตัวอย่าง 3D และเลือกเสกสกินไม้พลู",
    Callback = function() Act.OpenSkinsModal("bat") end,
})

-- -------------------- KNIFE TAB --------------------
tabKnife:Section({ Title = "ปากฉลาม (Knife Combat)" })
tabKnife:Divider()

Widgets.Toggles.KnifeLock = tabKnife:Toggle({
    Title = "ล็อกเป้ามีด & ปิดงาน (Knife Lock)",
    Desc  = "ติดตามเป้าหมายใกล้สุดและเน้นแทงปิดเลือดน้อย",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.KnifeLock,
    Callback = function(v) Cfg.KnifeLock = v end,
})

Widgets.Toggles.KnifeForceExec = tabKnife:Toggle({
    Title = "บังคับท่า Exec (Force Exec)",
    Desc  = "บังคับโจมตีหนัก/ท่าปิดฉากเมื่อคลิกแทง",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.KnifeForceExec,
    Callback = function(v) Cfg.KnifeForceExec = v end,
})

Widgets.Toggles.KnifeEasyEmo = tabKnife:Toggle({
    Title = "อีโมแดชกดง่าย (Easy Emo)",
    Desc  = "แทงหมุนแดชเข้าตัวอัตโนมัติเมื่อถือปากฉลาม",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.KnifeEasyEmo,
    Callback = function(v)
        Cfg.KnifeEasyEmo = v
        Act.Notify(iff(v, "เปิด Easy Emo !!", "ปิด Easy Emo !!"), "scissors")
    end,
})

tabKnife:Keybind({
    Title = "คีย์ลัด เปิด/ปิด Easy Emo",
    Desc  = "กดปุ่มเพื่อสลับ Easy Emo ทันที",
    Value = "C",
    Callback = function()
        local nxt = not Cfg.KnifeEasyEmo
        Cfg.KnifeEasyEmo = nxt
        pcall(function() Widgets.Toggles.KnifeEasyEmo:Set(nxt) end)
        Act.Notify(iff(nxt, "เปิด Easy Emo !!", "ปิด Easy Emo !!"), "scissors")
    end,
})

Widgets.Toggles.AutoKnife = tabKnife:Toggle({
    Title = "แทงออโต้ (Auto Knife)",
    Desc  = "แทงศัตรูในระยะให้อัตโนมัติแบบไม่ต้องกดคลิก",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.AutoKnife,
    Callback = function(v) Cfg.AutoKnife = v end,
})

Widgets.Sliders.KnifeRange = tabKnife:Slider({
    Title = "ระยะล็อกปากฉลาม (Knife Range)",
    Desc  = "ปรับระยะการทำงานของ Knife Lock / Auto Knife / Easy Emo",
    Step  = 1,
    Value = { Min = 5, Max = 30, Default = Cfg.KnifeRange },
    Callback = function(v) Cfg.KnifeRange = v end,
})

tabKnife:Button({
    Title = "เปิดคลังเสกสกินปากฉลาม (Knife Skins 3D)",
    Desc  = "ดูตัวอย่าง 3D และเลือกเสกสกินปากฉลาม",
    Callback = function() Act.OpenSkinsModal("knife") end,
})

-- -------------------- FIST & KICK TAB --------------------
tabFist:Section({ Title = "หมัด & เตะหนัก (Unarmed)" })
tabFist:Divider()

Widgets.Toggles.FistPunchLock = tabFist:Toggle({
    Title = "ล็อกเป้าหมัด (Fast Punch Lock)",
    Desc  = "ล็อกเป้าและหันหน้าตามศัตรูตอนต่อย",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.FistPunchLock,
    Callback = function(v) Cfg.FistPunchLock = v end,
})

Widgets.Toggles.AutoFistPunch = tabFist:Toggle({
    Title = "ต่อยออโต้ (Auto Fast Punch)",
    Desc  = "ออกหมัดอัตโนมัติเมื่อศัตรูอยู่ในระยะ",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.AutoFistPunch,
    Callback = function(v) Cfg.AutoFistPunch = v end,
})

Widgets.Toggles.AutoGuardBreak = tabFist:Toggle({
    Title = "ทำลายการ์ดออโต้ (Auto Guard Break)",
    Desc  = "เจาะการ์ดศัตรูในระยะประชิดอัตโนมัติ",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.AutoGuardBreak,
    Callback = function(v) Cfg.AutoGuardBreak = v end,
})

Widgets.Toggles.HeavyKickLock = tabFist:Toggle({
    Title = "ล็อกเป้าเตะหนัก (Heavy Kick Lock Q)",
    Desc  = "ล็อกทิศทางไปหาเป้าหมายใกล้สุดตอนกดเตะ Q",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.HeavyKickLock,
    Callback = function(v) Cfg.HeavyKickLock = v end,
})

Widgets.Toggles.AutoHeavyKick = tabFist:Toggle({
    Title = "เตะหนักออโต้ (Auto Heavy Kick)",
    Desc  = "ออกท่าเตะหนักใส่ศัตรูใกล้ตัวอัตโนมัติ",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.AutoHeavyKick,
    Callback = function(v) Cfg.AutoHeavyKick = v end,
})

Widgets.Sliders.FistRange = tabFist:Slider({
    Title = "ระยะต่อย / เตะ (Melee Lock Range)",
    Desc  = "ปรับระยะการทำงานของหมัดและเตะหนัก",
    Step  = 1,
    Value = { Min = 5, Max = 25, Default = Cfg.FistRange },
    Callback = function(v) Cfg.FistRange = v end,
})

-- -------------------- DEFENSE & ESP TAB --------------------
tabDef:Section({ Title = "ป้องกัน & ฟื้นฟู (Defense & Recovery)" })
tabDef:Divider()

Widgets.Toggles.AutoDodge = tabDef:Toggle({
    Title = "หลบหมัดออโต้ (Auto Dodge)",
    Desc  = "กดหลบอัตโนมัติเมื่อศัตรูใกล้ตัวเริ่มง้างตี",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.AutoDodge,
    Callback = function(v) Cfg.AutoDodge = v end,
})

tabDef:Keybind({
    Title = "คีย์ลัด เปิด/ปิด Auto Dodge",
    Desc  = "กดปุ่มเพื่อสลับหลบหมัดออโต้ทันที",
    Value = "V",
    Callback = function()
        local nxt = not Cfg.AutoDodge
        Cfg.AutoDodge = nxt
        pcall(function() Widgets.Toggles.AutoDodge:Set(nxt) end)
        Act.Notify(iff(nxt, "เปิด Auto Dodge !!", "ปิด Auto Dodge !!"), "shield")
    end,
})

Widgets.Toggles.AutoHeal = tabDef:Toggle({
    Title = "พันยาอัตโนมัติ (Auto Heal)",
    Desc  = "กดพันยาให้อัตโนมัติเมื่อเลือดต่ำกว่าค่าที่ตั้ง",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.AutoHeal,
    Callback = function(v) Cfg.AutoHeal = v end,
})

Widgets.Sliders.HealHpPct = tabDef:Slider({
    Title = "เกณฑ์เลือดพันยา (Heal Below HP%)",
    Desc  = "พันยาอัตโนมัติเมื่อเลือดต่ำกว่าเปอร์เซ็นต์นี้",
    Step  = 5,
    Value = { Min = 15, Max = 90, Default = Cfg.HealHpPct },
    Callback = function(v) Cfg.HealHpPct = v end,
})

Widgets.Toggles.AutoArmor = tabDef:Toggle({
    Title = "ใส่เกราะอัตโนมัติ (Auto Use Armor)",
    Desc  = "กดใส่เกราะให้อัตโนมัติเมื่อเกราะหมด",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.AutoArmor,
    Callback = function(v) Cfg.AutoArmor = v end,
})

Widgets.Toggles.AutoStunRecover = tabDef:Toggle({
    Title = "ฟื้นสตันไว (Fast Stun Recover)",
    Desc  = "ส่งสัญญาณฟื้นตัวอัตโนมัติเวลาติดสตัน",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.AutoStunRecover,
    Callback = function(v) Cfg.AutoStunRecover = v end,
})

tabDef:Button({
    Title = "กดใช้ พันยา / เกราะ ทันที",
    Desc  = "สั่งยิง heal และ useArmor ทันที",
    Callback = function()
        if CombatRemote then
            CombatRemote:FireServer("heal", {})
            CombatRemote:FireServer("useArmor", {})
            Act.Notify("Sent heal + useArmor", "heart")
        end
    end,
})

tabDef:Button({
    Title = "อุ้ม / ปล่อย เพื่อน (Carry / Drop G)",
    Desc  = "สั่งอุ้มหรือปล่อยร่างเพื่อนร่วมทีมผ่าน SaimaiDeathRemote",
    Callback = function()
        if not DeathRemote then DeathRemote = Svc.RS:FindFirstChild("SaimaiDeathRemote", true) end
        if DeathRemote then DeathRemote:FireServer("toggleCarry") end
    end,
})

tabDef:Section({ Title = "เคลื่อนที่, ESP & ยกเว้นเพื่อน" })
tabDef:Divider()

Widgets.Toggles.SpeedBoost = tabDef:Toggle({
    Title = "วิ่งไวปลอดภัย (Safe Sprint Boost <= 32)",
    Desc  = "เพิ่มความเร็ววิ่งต่ำกว่าเกณฑ์ตรวจจับ ClientGuard (< 33)",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.SpeedBoost,
    Callback = function(v) Cfg.SpeedBoost = v end,
})

Widgets.Sliders.WalkSpeed = tabDef:Slider({
    Title = "ความเร็ววิ่ง (WalkSpeed Cap)",
    Desc  = "จำกัดสูงสุด 32 เพื่อความปลอดภัยจาก ClientGuard",
    Step  = 1,
    Value = { Min = 16, Max = 32, Default = math.clamp(Cfg.WalkSpeed, 16, 32) },
    Callback = function(v) Cfg.WalkSpeed = v end,
})

Widgets.Toggles.InfStamina = tabDef:Toggle({
    Title = "สตามิน่าไม่ลด (Infinite Stamina)",
    Desc  = "วิ่งและหลบได้ต่อเนื่องสตามิน่าเต็ม 100%",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.InfStamina,
    Callback = function(v)
        Cfg.InfStamina = v
        pcall(function() Svc.LP:SetAttribute("SaimaiInfStamina", v) end)
    end,
})

Widgets.Toggles.TargetBots = tabDef:Toggle({
    Title = "ล็อกหุ่นซ้อม & บอท (Target Bots / Dummies)",
    Desc  = "ให้ระบบล็อกหุ่นทดสอบและบอทในแมพได้",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.TargetBots,
    Callback = function(v) Cfg.TargetBots = v end,
})

Widgets.Toggles.Esp = tabDef:Toggle({
    Title = "มองผู้เล่น + เลือด + อาวุธ (Player ESP)",
    Desc  = "แสดงชื่อ แถบเลือด อาวุธที่ถือ และไฮไลต์ผ่านกำแพง",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.Esp,
    Callback = function(v) Cfg.Esp = v end,
})

Widgets.Toggles.IgnoreFriends = tabDef:Toggle({
    Title = "ยกเว้นเพื่อนที่เลือกไว้ (Ignore Friends)",
    Desc  = "ไม่ล็อกและไม่ตีผู้เล่นที่เลือกไว้ในรายการด้านล่าง",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.IgnoreFriends,
    Callback = function(v) Cfg.IgnoreFriends = v end,
})

local function collectPlayerNames()
    local list = {}
    for _, plr in ipairs(Svc.Players:GetPlayers()) do
        if plr ~= Svc.LP then
            list[#list + 1] = plr.Name
        end
    end
    table.sort(list)
    return list
end

local friendDD = tabDef:Dropdown({
    Title     = "เลือกเพื่อนที่จะไม่ตี (Whitelist Players)",
    Desc      = "เลือกได้หลายคน — ระบบจะข้ามผู้เล่นเหล่านี้ในทุกล็อก",
    Values    = collectPlayerNames(),
    Value     = {},
    Multi     = true,
    AllowNone = true,
    Callback  = function(selected)
        Rt.Ignore = {}
        if type(selected) == "table" then
            for _, name in ipairs(selected) do
                Rt.Ignore[name] = true
            end
        end
    end,
})

tabDef:Button({
    Title = "รีเฟรชรายชื่อผู้เล่น (Refresh Players)",
    Desc  = "อัปเดตรายชื่อผู้เล่นในเซิร์ฟเวอร์ล่าสุด",
    Callback = function()
        pcall(function() friendDD:Refresh(collectPlayerNames()) end)
        Act.Notify("Refreshed player whitelist", "users")
    end,
})

table.insert(Rt.Conns, Svc.Players.PlayerAdded:Connect(function()
    task.delay(0.5, function() pcall(function() friendDD:Refresh(collectPlayerNames()) end) end)
end))
table.insert(Rt.Conns, Svc.Players.PlayerRemoving:Connect(function()
    task.delay(0.2, function() pcall(function() friendDD:Refresh(collectPlayerNames()) end) end)
end))

-- -------------------- SKIN VAULT TAB --------------------
tabSkins:Section({ Title = "คลังเสกสกิน (Zero-Flag ClientGuard-Safe)" })
tabSkins:Divider()

Widgets.SkinsStatusPara = tabSkins:Paragraph({
    Title = "สกินที่ใส่อยู่ (Active Skins)",
    Desc  = "Bat: " .. Cfg.SkinBat .. "\nKnife: " .. Cfg.SkinKnife .. "\nNative Hit FX Mode: " .. string.upper(Cfg.SkinHitFxMode) .. " • ClientGuard Zero-Flag: ON",
})

local batChoices, batLabelToId = buildSkinChoices("bat")
local knifeChoices, knifeLabelToId = buildSkinChoices("knife")
local refreshingSkinDD = false

local batSkinDD = tabSkins:Dropdown({
    Title     = "เสกสกินไม้พลู (Bat Skin)",
    Desc      = "เลือกสกินไม้พลูแท้จากเกม (เรนเดอร์ Zero-Flag ไม่โดน ClientGuard เตะ)",
    Values    = batChoices,
    Value     = skinLabelFor("bat", Cfg.SkinBat),
    Multi     = false,
    AllowNone = false,
    Callback  = function(val)
        if refreshingSkinDD then return end
        local id = batLabelToId[val] or "default"
        if id == Cfg.SkinBat then return end
        Act.EquipSkin("bat", id)
        Act.Notify("Bat Skin: " .. tostring(val), "sparkles")
    end,
})

local knifeSkinDD = tabSkins:Dropdown({
    Title     = "เสกสกินปากฉลาม (Knife Skin)",
    Desc      = "เลือกสกินปากฉลามแท้จากเกม (เรนเดอร์ Zero-Flag ไม่โดน ClientGuard เตะ)",
    Values    = knifeChoices,
    Value     = skinLabelFor("knife", Cfg.SkinKnife),
    Multi     = false,
    AllowNone = false,
    Callback  = function(val)
        if refreshingSkinDD then return end
        local id = knifeLabelToId[val] or "default"
        if id == Cfg.SkinKnife then return end
        Act.EquipSkin("knife", id)
        Act.Notify("Knife Skin: " .. tostring(val), "sparkles")
    end,
})

function Act.RefreshSkinDropdowns()
    if refreshingSkinDD then return end
    refreshingSkinDD = true
    batChoices, batLabelToId = buildSkinChoices("bat")
    knifeChoices, knifeLabelToId = buildSkinChoices("knife")
    pcall(function() batSkinDD:Refresh(batChoices) end)
    pcall(function() knifeSkinDD:Refresh(knifeChoices) end)
    refreshingSkinDD = false
    Act.RefreshOverviewCards()
end

tabSkins:Dropdown({
    Title     = "โหมดเอฟเฟกต์ตีสกินแท้ (Native SkinHitFx Mode)",
    Desc      = "เลือกแสดงเอฟเฟกต์สกินแท้ตอนคิล (kill) หรือทุกครั้งที่ตีโดน (hit)",
    Values    = { "kill", "hit" },
    Value     = Cfg.SkinHitFxMode,
    Multi     = false,
    AllowNone = false,
    Callback  = function(val)
        local applied = Act.SetHitFxMode(val)
        Act.RefreshOverviewCards()
        Act.Notify("Skin Hit FX Mode: " .. string.upper(tostring(applied)), "zap")
    end,
})

tabSkins:Button({
    Title = "เปิดหน้าต่างดูโมเดลสกิน 3D (360° Preview)",
    Desc  = "หมุนดูโมเดล 3D และกดใส่สกินได้ทันที",
    Callback = function() Act.OpenSkinsModal("bat") end,
})

tabSkins:Button({
    Title = "รีเซ็ตสกินกลับเป็น Default",
    Desc  = "ถอดสกินไม้พลูและปากฉลามกลับเป็นค่าเริ่มต้น",
    Callback = function()
        Act.EquipSkin("bat", "default")
        Act.EquipSkin("knife", "default")
        Act.Notify("Reset skins to Default", "rotate-ccw")
    end,
})

-- -------------------- SETTINGS TAB --------------------
tabSet:Section({ Title = "ธีม & หน้าตา (Theme & Presets)" })
tabSet:Divider()

local function applyPreset(name)
    Cfg.Preset = name
    if name == "Legit" then
        Cfg.BatCritHitbox = 5.5; Cfg.BatCritRate = 55; Cfg.BatSpinBoost = true; Cfg.BatFastRecovery = false
    elseif name == "Medium" then
        Cfg.BatCritHitbox = 7.5; Cfg.BatCritRate = 100; Cfg.BatSpinBoost = true; Cfg.BatFastRecovery = true; Cfg.BatCloseRevive = true
    else
        Cfg.BatCritHitbox = 11.0; Cfg.BatCritRate = 100; Cfg.BatNewCrit = true; Cfg.BatSpinBoost = true; Cfg.BatCloseRevive = true
        Cfg.BatFastRecovery = true; Cfg.BatDoubleSwing = true; Cfg.KnifeLock = true; Cfg.FistPunchLock = true
    end
    pcall(function() Widgets.Sliders.BatCritHitbox:Set(Cfg.BatCritHitbox) end)
    pcall(function() Widgets.Sliders.BatCritRate:Set(Cfg.BatCritRate) end)
    for _, k in ipairs({ "BatNewCrit", "BatSpinBoost", "BatCloseRevive", "BatFastRecovery", "BatDoubleSwing", "KnifeLock", "FistPunchLock" }) do
        if Widgets.Toggles[k] then pcall(function() Widgets.Toggles[k]:Set(Cfg[k]) end) end
    end
    Act.RefreshOverviewCards()
    Act.Notify("Preset: " .. name, "sliders")
end

tabSet:Dropdown({
    Title     = "พรีเซ็ตการต่อสู้ (Combat Preset)",
    Desc      = "เลือกความแรงของระบบอัตโนมัติ (Legit / Medium / Blatant)",
    Values    = { "Legit", "Medium", "Blatant" },
    Value     = Cfg.Preset,
    Multi     = false,
    AllowNone = false,
    Callback  = function(val) applyPreset(val) end,
})

tabSet:Dropdown({
    Title     = "ธีมหน้าต่าง (Ultra WindUI Theme)",
    Desc      = "เปลี่ยนสีธีมทั้งเมนูแบบเรียลไทม์ (5 ธีมพรีเมียม)",
    Values    = { "ObsidianCrimson", "CyberAmethyst", "SurgicalIce", "AxelSunset", "PhantomJade" },
    Value     = Cfg.Theme,
    Multi     = false,
    AllowNone = false,
    Callback  = function(val)
        Cfg.Theme = val
        pcall(function() WindUI:SetTheme(val) end)
        refreshPillTheme()
        Act.RefreshOverviewCards()
        Act.Notify("Theme: " .. val, "palette")
    end,
})

tabSet:Toggle({
    Title = "ภาพพื้นหลังกระจก (Window Wallpaper)",
    Desc  = "เปิด/ปิดภาพพื้นหลังโปร่งแสงด้านหลังเมนู",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.UseWallpaper,
    Callback = function(v)
        Cfg.UseWallpaper = v
        pcall(function() Window:SetBackgroundImage(iff(v, WALLPAPER_ID, "")) end)
    end,
})

tabSet:Keybind({
    Title = "ปุ่มเปิด/ปิดเมนู (Toggle UI Key)",
    Desc  = "ค่าเริ่มต้น RightControl (กดเปลี่ยนเป็น K หรือปุ่มอื่นได้)",
    Value = Cfg.ToggleKey,
    Callback = function(keyName)
        if type(keyName) == "string" and Enum.KeyCode[keyName] then
            Cfg.ToggleKey = keyName
            pcall(function() Window:SetToggleKey(Enum.KeyCode[keyName]) end)
        end
    end,
})

tabSet:Toggle({
    Title = "เปิดแจ้งเตือน (Notifications)",
    Desc  = "แสดงแจ้งเตือน WindUI มุมจอ",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.Notify,
    Callback = function(v) Cfg.Notify = v end,
})

tabSet:Toggle({
    Title = "ซ่อนเข็มทิศด้านบนเกม (Hide Compass)",
    Desc  = "ซ่อนเข็มทิศ HUD ของเกม Saimai",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.HideCompass,
    Callback = function(v)
        Cfg.HideCompass = v
        pcall(function() Svc.LP:SetAttribute("SaimaiShowCompass", not v) end)
    end,
})

tabSet:Toggle({
    Title = "โหมดเร่ง FPS (FPS Boost)",
    Desc  = "ปิดเงา GlobalShadows ช่วยให้เกมลื่นขึ้น",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.FpsBoost,
    Callback = function(v)
        Cfg.FpsBoost = v
        pcall(function() Svc.Lighting.GlobalShadows = not v end)
    end,
})

tabSet:Section({ Title = "Auto Run (Saimai Only) & Config" })
tabSet:Divider()

tabSet:Toggle({
    Title = "ออโต้รัน (ล็อกเฉพาะ Saimai Town)",
    Desc  = "รันสคริปต์ซ้ำอัตโนมัติตอนย้ายเซิร์ฟเฉพาะ GameId 10780708770",
    Icon  = "circle-check-big",
    Type  = "Checkbox",
    Value = Cfg.AutoRun,
    Callback = function(v)
        Cfg.AutoRun = v
        if QUEUE_FN then
            local src = iff(v, string.format('if game.GameId == %d then loadstring(game:HttpGet("%s"))() end', THIS_GAME_ID, Env.NongfinlandLoaderUrl or DEFAULT_URL), "")
            pcall(QUEUE_FN, src)
        end
        Act.Notify("Auto Run: " .. iff(v, "ON (Saimai Only)", "OFF"), "repeat")
    end,
})

tabSet:Button({
    Title = "บันทึกการตั้งค่า (Save Config)",
    Desc  = "เซฟค่าทั้งหมดลงไฟล์ในเครื่อง",
    Callback = function()
        Act.Notify(iff(saveConfig(), "Config saved!", "Save unavailable on this executor"), "save")
    end,
})

tabSet:Button({
    Title = "ปิดสคริปต์ทั้งหมด (Unload Hub)",
    Desc  = "ตัดการเชื่อมต่อสคริปต์ ลบ ESP และปิดหน้าต่างทั้งหมดอย่างสะอาด",
    Callback = function() pcall(Hub.Stop) end,
})

pcall(function() tabBat:Select() end)
Act.RefreshOverviewCards()

-- ============================================================
-- 9. PASSIVE COMBAT LISTENER, HIT VFX HOOKS & AUTOMATION
-- ============================================================
local function bindCombatRemote(remote)
    if not remote or Rt.BoundCombatRemote == remote then return end
    Rt.BoundCombatRemote = remote
    table.insert(Rt.Conns, remote.OnClientEvent:Connect(function(evName, payload)
        if type(payload) ~= "table" then return end
        if payload.swingNonce ~= nil then
            Rt.Nonce = tonumber(payload.swingNonce) or payload.swingNonce
            Rt.LastClip = tostring(payload.rmClip or "")
            if Rt.StatLabels.Nonce then
                Rt.StatLabels.Nonce.Text = "Synced"
                Rt.StatLabels.Nonce.TextColor3 = Pal.Green
            end

            local weap = Act.GetHeldWeapon()

            if weap == "bat" and Cfg.BatNewCrit then
                if math.random(1, 100) <= Cfg.BatCritRate then
                    local tgt = Act.GetBestTarget(Cfg.BatCritHitbox, { preferHealing = Cfg.BatCloseRevive })
                    if tgt then
                        Act.FireHeadCrit(tgt.model)
                        Act.FireContact(tgt.model)
                    end
                end
            end

            if weap == "bat" and Cfg.BatFastRecovery then
                task.delay(0.26, function()
                    local ch = Svc.LP.Character
                    if ch then
                        pcall(function() Svc.LP:SetAttribute("SaimaiClientSwapLock", 0) end)
                        local rS = Svc.RS:FindFirstChild("Shared")
                        local mp = rS and rS:FindFirstChild("SaimaiMotorPlayer")
                        if mp and mp:IsA("ModuleScript") then
                            local ok, m = pcall(require, mp)
                            if ok and type(m) == "table" and type(m.stop) == "function" then
                                pcall(m.stop, ch, "action", 0.1)
                            end
                        end
                    end
                end)
            end

            if weap == "bat" and Cfg.BatDoubleSwing then
                task.delay(0.3, function()
                    if not Rt.Running or not Act.CanAct() then return end
                    local nextT = Act.GetBestTarget(math.max(Cfg.BatCritHitbox + 3, 10), { exclude = payload.homingTarget })
                    if nextT then
                        local spin = iff(Cfg.BatCloseRevive and (nextT.model:GetAttribute("SaimaiHealing") == true or nextT.model:GetAttribute("SaimaiReviving") == true), "M90", "180")
                        Act.FireAttack(nextT.model, spin, Cfg.BatSpinBoost, false)
                        Act.FireContact(nextT.model)
                        if Cfg.BatNewCrit then Act.FireHeadCrit(nextT.model) end
                    end
                end)
            end
        end
    end))
end

if CombatRemote then
    bindCombatRemote(CombatRemote)
else
    task.spawn(function()
        local cr = Svc.RS:WaitForChild("CombatRemote", 25)
        if cr and Rt.Running then CombatRemote = cr; bindCombatRemote(cr) end
    end)
end

-- Character weapon skin application is managed cleanly by the Skin Unlock Engine (Section 4B).

-- User Input Handling
table.insert(Rt.Conns, Svc.UIS.InputBegan:Connect(function(inp, gp)
    if not Rt.Running or gp then return end
    if not Act.CanAct() or Act.IsSafeArea() then return end

    local weap = Act.GetHeldWeapon()
    if inp.UserInputType == Enum.UserInputType.MouseButton1 then
        if weap == "bat" then
            local tgt = Act.GetBestTarget(math.max(Cfg.BatCritHitbox + 4, 14), { preferHealing = Cfg.BatCloseRevive })
            if tgt then
                local needM90 = Cfg.BatCloseRevive and (tgt.model:GetAttribute("SaimaiHealing") == true or tgt.model:GetAttribute("SaimaiReviving") == true)
                local spinDir = iff(needM90, "M90", "180")
                if Cfg.BatSpinBoost and CombatRemote then
                    pcall(function()
                        Act.FireAttack(tgt.model, spinDir, true, false)
                        CombatRemote:FireServer("spinBoostEngage", { target = tgt.model })
                    end)
                elseif needM90 then
                    pcall(function() Act.FireAttack(tgt.model, "M90", true, false) end)
                end

                if Cfg.BatNewCrit and math.random(1, 100) <= Cfg.BatCritRate then
                    task.delay(0.06, function()
                        local ch = Svc.LP.Character
                        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
                        if hrp and tgt.hrp and tgt.hrp.Parent and (tgt.hrp.Position - hrp.Position).Magnitude <= Cfg.BatCritHitbox + 1.5 then
                            Act.FireHeadCrit(tgt.model)
                        end
                    end)
                end
            end
        elseif weap == "knife" then
            local tgt = Act.GetBestTarget(Cfg.KnifeRange + 4, { preferLowHp = Cfg.KnifeLock })
            if tgt then
                if Cfg.KnifeEasyEmo and CombatRemote then
                    pcall(function()
                        Act.FireAttack(tgt.model, "M180", true, true)
                        CombatRemote:FireServer("autoEmoHold", { active = true, target = tgt.model })
                        Act.FireContact(tgt.model)
                    end)
                    task.delay(0.28, function()
                        if CombatRemote then pcall(function() CombatRemote:FireServer("autoEmoHold", { active = false }) end) end
                    end)
                elseif Cfg.KnifeForceExec and CombatRemote then
                    pcall(function()
                        Act.FireAttack(tgt.model, "M180", true, true)
                        Act.FireContact(tgt.model)
                    end)
                end
            end
        elseif weap == "fist" and Cfg.FistPunchLock then
            local tgt = Act.GetBestTarget(Cfg.FistRange + 2)
            if tgt then pcall(function() Act.FireAttack(tgt.model, "", false, true) end) end
        end
    elseif inp.KeyCode == Enum.KeyCode[tostring(Svc.LP:GetAttribute("SaimaiKickKey") or "Q")] then
        if Cfg.HeavyKickLock and CombatRemote then
            local tgt = Act.GetBestTarget(Cfg.FistRange + 4)
            local ch = Svc.LP.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            if tgt and hrp then
                local dir = (tgt.hrp.Position - hrp.Position) * Vector3.new(1, 0, 1)
                if dir.Magnitude > 0.1 then hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + dir.Unit) end
                local camLook = workspace.CurrentCamera and (workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)) or dir.Unit
                CombatRemote:FireServer("heavyKick", {
                    moveState = "still", keyDir = "W", target = tgt.model,
                    camLook = iff(camLook.Magnitude > 0.01, camLook.Unit, dir.Unit),
                })
            end
        end
    end
end))

-- RenderStepped Lock & Safe Speed + Telemetry
do
    local fpsAvg = 60
    table.insert(Rt.Conns, Svc.Run.RenderStepped:Connect(function(dt)
        if dt > 0 then fpsAvg = fpsAvg * 0.92 + (1 / dt) * 0.08 end
        if not Rt.Running then return end
        if not (Cfg.SpeedBoost or Cfg.BatHeadCamLock or Cfg.BatHeadMagnet or Cfg.KnifeLock or Cfg.FistPunchLock) then
            return
        end

        local ch = Svc.LP.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local cam = workspace.CurrentCamera

        if hum and Cfg.SpeedBoost and ch:GetAttribute("SaimaiRagdoll") ~= true then
            local spd = math.clamp(Cfg.WalkSpeed, 16, 32)
            if hum.WalkSpeed > 4 and hum.WalkSpeed < spd then hum.WalkSpeed = spd end
        end

        if not Act.CanAct() or Act.IsSafeArea() or not cam or not hrp then return end

        local weap = Act.GetHeldWeapon()
        if weap == "bat" then
            if Cfg.BatHeadCamLock then
                local tgt = Act.GetBestTarget(math.max(Cfg.BatCritHitbox + 6, 16), { preferHealing = Cfg.BatCloseRevive })
                local h = tgt and Act.HeadOf(tgt.model)
                if h then cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, h.Position), math.clamp(dt * 14, 0, 1)) end
            end
            if Cfg.BatHeadMagnet then
                local tgt = Act.GetBestTarget(Cfg.BatCritHitbox + 3)
                local h = tgt and Act.HeadOf(tgt.model)
                if h then
                    local d = (h.Position - hrp.Position) * Vector3.new(1, 0, 1)
                    if d.Magnitude > 2.2 and d.Magnitude <= Cfg.BatCritHitbox + 2.5 then
                        local unit = d.Unit
                        hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + unit)
                        if ch:GetAttribute("SaimaiAttacking") == true then
                            hrp.CFrame = hrp.CFrame + unit * math.min(dt * 12, d.Magnitude - 2.0)
                        end
                    end
                end
            end
        elseif weap == "knife" and Cfg.KnifeLock then
            local tgt = Act.GetBestTarget(Cfg.KnifeRange + 2, { preferLowHp = true })
            if tgt and ch:GetAttribute("SaimaiAttacking") == true then
                local d = (tgt.hrp.Position - hrp.Position) * Vector3.new(1, 0, 1)
                if d.Magnitude > 0.4 then hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + d.Unit) end
            end
        elseif weap == "fist" and Cfg.FistPunchLock then
            local tgt = Act.GetBestTarget(Cfg.FistRange + 2)
            if tgt and ch:GetAttribute("SaimaiAttacking") == true then
                local d = (tgt.hrp.Position - hrp.Position) * Vector3.new(1, 0, 1)
                if d.Magnitude > 0.4 then hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + d.Unit) end
            end
        end
    end))

    task.spawn(function()
        while Rt.Running do
            local fps = math.floor(fpsAvg + 0.5)
            local pingMs = 0
            pcall(function() pingMs = math.floor(Svc.Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5) end)
            local up = math.floor(os.clock() - Rt.StartClock)
            local upTxt = string.format("%dm %02ds", math.floor(up / 60), up % 60)

            if type(Act.UpdateTelemetry) == "function" then
                pcall(Act.UpdateTelemetry, fps, pingMs, upTxt, #Svc.Players:GetPlayers(), Act.GetHeldWeapon())
            end
            task.wait(2.5)
        end
    end)
end

-- Auto Combat Loop
task.spawn(function()
    local emoHeld = false
    local lastKick, lastGuard = 0, 0
    while Rt.Running do
        local dt = 0.14
        if Act.CanAct() and not Act.IsSafeArea() and CombatRemote then
            local weap = Act.GetHeldWeapon()
            local now = os.clock()
            if weap == "bat" and Cfg.BatNewCrit then
                local t = Act.GetBestTarget(Cfg.BatCritHitbox, { preferHealing = Cfg.BatCloseRevive })
                if t and Rt.Nonce and math.random(1, 100) <= Cfg.BatCritRate then
                    Act.FireHeadCrit(t.model)
                end
            elseif weap == "knife" and (Cfg.AutoKnife or Cfg.KnifeEasyEmo) then
                local t = Act.GetBestTarget(Cfg.KnifeRange, { preferLowHp = Cfg.KnifeLock })
                if t then
                    local spin = iff(Cfg.KnifeForceExec or Cfg.KnifeEasyEmo, "M180", "")
                    Act.FireAttack(t.model, spin, Cfg.KnifeForceExec or Cfg.KnifeEasyEmo, true)
                    Act.FireContact(t.model)
                    if Cfg.KnifeEasyEmo then
                        CombatRemote:FireServer("autoEmoHold", { active = true, target = t.model })
                        emoHeld = true
                    end
                elseif emoHeld then
                    CombatRemote:FireServer("autoEmoHold", { active = false })
                    emoHeld = false
                end
            elseif weap == "fist" then
                if Cfg.AutoFistPunch then
                    local t = Act.GetBestTarget(Cfg.FistRange)
                    if t then Act.FireAttack(t.model, "", false, true); Act.FireContact(t.model) end
                end
                if Cfg.AutoGuardBreak and now - lastGuard >= 0.24 then
                    local t = Act.GetBestTarget(Cfg.FistRange)
                    if t then lastGuard = now; pcall(function() CombatRemote:FireServer("fistGuardBreak", {}) end) end
                end
            end
            if Cfg.AutoHeavyKick and now - lastKick >= 1.25 then
                local t = Act.GetBestTarget(Cfg.FistRange + 2)
                if t then
                    lastKick = now
                    local ch = Svc.LP.Character
                    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
                    local dir = hrp and ((t.hrp.Position - hrp.Position) * Vector3.new(1, 0, 1)) or Vector3.new(0, 0, -1)
                    if dir.Magnitude < 0.05 then dir = Vector3.new(0, 0, -1) end
                    CombatRemote:FireServer("heavyKick", { moveState = "still", keyDir = "W", target = t.model, camLook = dir.Unit })
                end
            end
        else
            if emoHeld and CombatRemote then pcall(function() CombatRemote:FireServer("autoEmoHold", { active = false }) end); emoHeld = false end
            dt = 0.22
        end
        task.wait(dt)
    end
end)

-- Defense Loop
task.spawn(function()
    local lastDodge, lastHeal, lastArmor, lastRec = 0, 0, 0, 0
    while Rt.Running do
        local now = os.clock()
        local ch = Svc.LP.Character
        if ch and CombatRemote and not Act.IsSafeArea() and Svc.LP:GetAttribute("SaimaiDead") ~= true then
            local hum = ch:FindFirstChildOfClass("Humanoid")
            local hrp = ch:FindFirstChild("HumanoidRootPart")
            if Cfg.AutoHeal and hum and hum.Health > 0 and hum.Health < (hum.MaxHealth * (Cfg.HealHpPct / 100)) then
                if ch:GetAttribute("SaimaiHealing") ~= true and now - lastHeal >= 1.2 then
                    lastHeal = now; pcall(function() CombatRemote:FireServer("heal", {}) end)
                end
            end
            if Cfg.AutoArmor and ch:GetAttribute("SaimaiArmoring") ~= true then
                local arm = tonumber(ch:GetAttribute("SaimaiArmor") or Svc.LP:GetAttribute("SaimaiArmor")) or 100
                if arm <= 20 and now - lastArmor >= 2.0 then
                    lastArmor = now; pcall(function() CombatRemote:FireServer("useArmor", {}) end)
                end
            end
            if Cfg.AutoStunRecover and ch:GetAttribute("SaimaiStunned") == true and now - lastRec >= 0.35 then
                lastRec = now; pcall(function() CombatRemote:FireServer("stunRecover", {}) end)
            end
            if Cfg.AutoDodge and hrp and now - lastDodge >= 0.65 then
                for _, c in ipairs(Act.CollectCandidates()) do
                    if c.model:GetAttribute("SaimaiAttacking") == true and (c.hrp.Position - hrp.Position).Magnitude <= 11.5 then
                        lastDodge = now
                        pcall(function() CombatRemote:FireServer("dodge", { side = iff(math.random(1, 2) == 1, "L", "R"), target = c.model }) end)
                        break
                    end
                end
            end
        end
        task.wait(0.18)
    end
end)

-- ESP Loop
do
    local espFolder = Instance.new("Folder"); espFolder.Name = "NF_SaimaiESP"; espFolder.Parent = sg
    local function clearEsp()
        for _, rec in pairs(Rt.EspMap) do
            if rec.hl then pcall(function() rec.hl:Destroy() end) end
            if rec.bb then pcall(function() rec.bb:Destroy() end) end
        end
        Rt.EspMap = {}
    end
    task.spawn(function()
        while Rt.Running do
            if not Cfg.Esp then
                if next(Rt.EspMap) ~= nil then clearEsp() end
                task.wait(0.4)
            else
                local seen = {}
                local myCh = Svc.LP.Character
                local myHrp = myCh and myCh:FindFirstChild("HumanoidRootPart")
                for _, c in ipairs(Act.CollectCandidates()) do
                    local d = iff(myHrp, (c.hrp.Position - myHrp.Position).Magnitude, 0)
                    if d <= Cfg.EspMaxDist and not c.isBot and c.plr then
                        seen[c.plr] = true
                        local rec = Rt.EspMap[c.plr]
                        if not rec or not rec.hl or not rec.hl.Parent or rec.model ~= c.model then
                            if rec then
                                if rec.hl then pcall(function() rec.hl:Destroy() end) end
                                if rec.bb then pcall(function() rec.bb:Destroy() end) end
                            end
                            local hl = Instance.new("Highlight"); hl.Adornee = c.model; hl.FillTransparency = 0.68; hl.OutlineTransparency = 0.15; hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop; hl.Parent = espFolder
                            local bb = Instance.new("BillboardGui"); bb.Size = UDim2.new(0, 150, 0, 34); bb.StudsOffset = Vector3.new(0, 3.4, 0); bb.AlwaysOnTop = true; bb.Adornee = Act.HeadOf(c.model) or c.hrp; bb.Parent = espFolder
                            local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.new(1, 0, 1, 0); lbl.BackgroundTransparency = 1; lbl.FontFace = safeFont(Enum.FontWeight.Bold); lbl.TextSize = 11; lbl.TextStrokeTransparency = 0.25; lbl.Parent = bb
                            rec = { hl = hl, bb = bb, lbl = lbl, model = c.model }
                            Rt.EspMap[c.plr] = rec
                        end
                        local col = iff(Cfg.IgnoreFriends and Rt.Ignore[c.plr.Name] == true, Pal.Green, Rt.ThemeNow.Bright)
                        rec.hl.FillColor = col; rec.hl.OutlineColor = col; rec.lbl.TextColor3 = col
                        rec.lbl.Text = string.format("%s [%d HP]\n%s • %dm", c.plr.Name, math.floor(c.hum.Health + 0.5), tostring(c.plr:GetAttribute("SaimaiWeapon") or "fist"), math.floor(d + 0.5))
                    end
                end
                for plr, rec in pairs(Rt.EspMap) do
                    if not seen[plr] then
                        if rec.hl then pcall(function() rec.hl:Destroy() end) end
                        if rec.bb then pcall(function() rec.bb:Destroy() end) end
                        Rt.EspMap[plr] = nil
                    end
                end
                task.wait(0.25)
            end
        end
        clearEsp()
    end)
end

-- Anti-AFK & Clean Shutdown
table.insert(Rt.Conns, Svc.LP.Idled:Connect(function()
    pcall(function() Svc.VU:CaptureController(); Svc.VU:ClickButton2(Vector2.new()) end)
end))

function Hub.Stop()
    Rt.Running = false
    if Act.CleanupSkinUnlock then pcall(Act.CleanupSkinUnlock) end
    for _, c in ipairs(Rt.Conns) do pcall(function() c:Disconnect() end) end
    Rt.Conns = {}
    if CombatRemote then pcall(function() CombatRemote:FireServer("autoEmoHold", { active = false }) end) end
    pcall(function() Svc.LP:SetAttribute("SaimaiInfStamina", false) end)
    if Rt.UI and Rt.UI.Window then pcall(function() Rt.UI.Window:Destroy() end) end
    pcall(function() sg:Destroy() end)
    if Env.Nongfinland == Hub then Env.Nongfinland = nil end
end

Act.Notify("NongFinland Hub v8.0 | Zero-Flag WindUI Ready", "sparkles")
print("[NongFinland] Saimai Town WindUI v8.0 loaded | ZeroFlag=true | CombatRemote=" .. tostring(CombatRemote ~= nil))
