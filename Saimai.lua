--[[
    NongFinland Hub | Saimai Town Edition (macOS Ultra Glass OS v6.0)
    Target PlaceId: 94073499984480 | GameId: 10780708770
    Auto Run is locked strictly to Saimai Town (game.GameId == 10780708770).
    Skin Unlock Engine: Real SaimaiWeaponModels 3D swap, SaimaiUI SkinData unlock hooks,
    native RainbowUI.SkinHitFx combat/kill FX, plus optional Aura / Slash Trail / Arcs VFX.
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
        Name   = "Crimson Nova",
        Accent = Color3.fromRGB(235, 36, 86),
        Bright = Color3.fromRGB(255, 118, 152),
        Deep   = Color3.fromRGB(150, 14, 52),
        GlowB  = Color3.fromRGB(120, 42, 235),
    },
    sakura = {
        Name   = "Sakura Glass",
        Accent = Color3.fromRGB(240, 74, 162),
        Bright = Color3.fromRGB(255, 175, 224),
        Deep   = Color3.fromRGB(152, 22, 82),
        GlowB  = Color3.fromRGB(92, 178, 255),
    },
    cyan = {
        Name   = "Aurora Prism",
        Accent = Color3.fromRGB(14, 186, 222),
        Bright = Color3.fromRGB(125, 238, 255),
        Deep   = Color3.fromRGB(12, 108, 148),
        GlowB  = Color3.fromRGB(139, 92, 246),
    },
    violet = {
        Name   = "Phantom Violet",
        Accent = Color3.fromRGB(148, 92, 255),
        Bright = Color3.fromRGB(205, 182, 255),
        Deep   = Color3.fromRGB(88, 30, 185),
        GlowB  = Color3.fromRGB(236, 72, 153),
    },
    emerald = {
        Name   = "Emerald Cyber",
        Accent = Color3.fromRGB(16, 198, 134),
        Bright = Color3.fromRGB(120, 245, 192),
        Deep   = Color3.fromRGB(6, 116, 82),
        GlowB  = Color3.fromRGB(56, 189, 248),
    },
}

local Pal = {
    BgWin     = Color3.fromRGB(10, 11, 17),
    BgSide    = Color3.fromRGB(14, 15, 22),
    BgCard    = Color3.fromRGB(20, 22, 32),
    BgCardHov = Color3.fromRGB(28, 31, 45),
    BgPanel   = Color3.fromRGB(16, 18, 26),
    BgInput   = Color3.fromRGB(19, 21, 31),
    Border    = Color3.fromRGB(44, 48, 66),
    Text      = Color3.fromRGB(246, 248, 255),
    Sub       = Color3.fromRGB(154, 160, 182),
    Muted     = Color3.fromRGB(102, 108, 128),
    Green     = Color3.fromRGB(34, 211, 106),
    Amber     = Color3.fromRGB(250, 176, 32),
    Red       = Color3.fromRGB(244, 72, 92),
    Cyan      = Color3.fromRGB(56, 189, 248),
    Purple    = Color3.fromRGB(172, 92, 255),
    MacRed    = Color3.fromRGB(255, 95, 86),
    MacYellow = Color3.fromRGB(255, 189, 46),
    MacGreen  = Color3.fromRGB(39, 201, 63),
}

local Cfg = {
    Lang            = "TH",
    Theme           = "crimson",
    Preset          = "Medium",
    Scale           = 1.0,
    Notify          = true,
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

    -- Client Skins & VFX
    SkinBat         = "y2k",
    SkinKnife       = "default",
    SkinHitFxMode   = "kill",
    SkinFxOnHit     = true,
    SkinVfxTrail    = true,
    SkinVfxArcs     = true,
    SkinScreenFx    = true,
}

-- Exact texture & audio IDs verified from Saimai_Town_20261210_010238.lua (FivemSkinFx / SkinHitFx / WeaponSkins)
local FxTex = {
    Fire            = "rbxasset://textures/particles/fire_main.dds",
    Smoke           = "rbxasset://textures/particles/smoke_main.dds",
    Sparkles        = "rbxasset://textures/particles/sparkles_main.dds",
    RgbSmoke        = "rbxassetid://113251448416518",
    Y2kHeart        = "rbxassetid://99242885800896",
    Y2kGlowHearts   = "rbxassetid://106149070257663",
    ChickenHead     = "rbxassetid://121258886564612",
    SaimaiLogo      = "rbxassetid://112405650172379",
    CcCrimsonExpl   = "rbxassetid://99956387430125",
    CcShockwave     = "rbxassetid://116538791681137",
    CcMetalSpark    = "rbxassetid://92840023291819",
    CcSilverRing    = "rbxassetid://106702857020643",
    CcLightning     = "rbxassetid://82739646817348",
    CcEnergySpiral  = "rbxassetid://92071181511255",
    CcDarkSmoke     = "rbxassetid://120858597856622",
    CcGlowParticle  = "rbxassetid://108157649193830",
    ThunderArcs     = "rbxassetid://133963455628386",
    ScreenY2k       = "rbxassetid://91151512500124",
    ScreenChicken   = "rbxassetid://116603874835326",
}

local FxSounds = {
    hit_default = { id = "rbxassetid://94189780628667", vol = 0.7, speed = 1.15 },
    firered     = { id = "rbxassetid://94189780628667", vol = 1.1, speed = 1.0 },
    purple      = { id = "rbxassetid://94189780628667", vol = 1.1, speed = 1.06 },
    fm_y2k      = { id = "rbxassetid://125184592449347", vol = 0.8, speed = 1.0 },
    fm_chicken  = { id = "rbxassetid://77099205203954",  vol = 0.35, speed = 1.25 },
    fm_cursedchain = { id = "rbxassetid://81703923577875", vol = 0.85, speed = 1.0 },
}

local SkinCatalog = {
    bat = {
        { id = "default",     name = "Default",        rarity = "Common",    tag = "Rainbow VFX", tmpl = "SaimaiTown_Poolcue",    hitFx = "nf_rainbow",    accent = Color3.fromRGB(190, 150, 255), body = Color3.fromRGB(165, 130, 240), trim = Color3.fromRGB(120, 245, 255), meshId = "", colorMap = "", auraTex = FxTex.RgbSmoke,      auraGrid = nil,                            burstTex = FxTex.Sparkles,      arcCol = Color3.fromRGB(190, 220, 255), screenFx = "", descEN = "Upgraded pastel rainbow prism aura, star trail & rainbow hit burst.", descTH = "ไม้พลูสีรุ้งพาสเทล + ออร่ารุ้งระยิบระยับ + เอฟเฟกต์ตีติดดาว" },
        { id = "firered",     name = "Firered",        rarity = "Epic",      tag = "Full VFX",    tmpl = "Firered_Poolcue",       hitFx = "firered",       accent = Color3.fromRGB(255, 62, 52),   body = Color3.fromRGB(145, 24, 24),   trim = Color3.fromRGB(255, 175, 85),  meshId = "", colorMap = "", auraTex = FxTex.Fire,          auraGrid = nil,                            burstTex = FxTex.Fire,          arcCol = Color3.fromRGB(255, 110, 65),  screenFx = "", descEN = "Crimson-black poolcue with fire aura, red electric arcs & inferno hit burst.", descTH = "ไม้พลูแดงดำพันโซ่เงิน + ไฟแดงลุก + สายฟ้าแดงแลบตลอดเวลา" },
        { id = "purple",      name = "Purple",         rarity = "Epic",      tag = "Full VFX",    tmpl = "Purple_Poolcue",        hitFx = "purple",        accent = Color3.fromRGB(178, 72, 255),  body = Color3.fromRGB(85, 28, 150),   trim = Color3.fromRGB(224, 165, 255), meshId = "", colorMap = "", auraTex = FxTex.ThunderArcs,   auraGrid = nil,                            burstTex = FxTex.Fire,          arcCol = Color3.fromRGB(208, 130, 255), screenFx = "", descEN = "Violet plasma poolcue with crackling lightning arcs & thunder hit burst.", descTH = "ไม้พลูม่วงดำพันโซ่เงิน + สายฟ้าม่วงแลบ + ระเบิดไฟม่วงตอนตี" },
        { id = "y2k",         name = "Y2K Set",        rarity = "Legendary", tag = "Full VFX",    tmpl = "DzY2k_Poolcue",         hitFx = "fm_y2k",        accent = Color3.fromRGB(255, 32, 138),  body = Color3.fromRGB(242, 165, 204), trim = Color3.fromRGB(255, 232, 245), meshId = "", colorMap = "rbxassetid://77067817427153", auraTex = FxTex.Y2kGlowHearts, auraGrid = Enum.ParticleFlipbookLayout.Grid2x2, burstTex = FxTex.Y2kHeart, arcCol = Color3.fromRGB(255, 110, 195), screenFx = FxTex.ScreenY2k, descEN = "Y2K heart poolcue with floating glow hearts, neon pink trail & Y2K burst + SFX.", descTH = "ไม้พลูหัวใจ Y2K + หัวใจเรืองแสงลอยรอบไม้ + เสียง/กรอบจอ + ระเบิดหัวใจ" },
        { id = "chicken",     name = "Rubber Chicken", rarity = "Limited",   tag = "Full VFX",    tmpl = "RubberChicken_Poolcue", hitFx = "fm_chicken",    accent = Color3.fromRGB(255, 214, 40),  body = Color3.fromRGB(255, 210, 48),  trim = Color3.fromRGB(255, 110, 42),  meshId = "rbxassetid://103981923178414", colorMap = "rbxassetid://71479174370781", auraTex = FxTex.ChickenHead, auraGrid = nil, burstTex = FxTex.ChickenHead, arcCol = Color3.fromRGB(255, 224, 90), screenFx = FxTex.ScreenChicken, descEN = "Limited rubber chicken poolcue with spinning chicken heads, squawk SFX & screen FX.", descTH = "ไม้พลูไก่ยางลิมิเตด + หัวไก่ลอยรอบไม้ + เสียงไก่ร้อง + กรอบจอ" },
        { id = "stlsaimai",   name = "Saimai Town",    rarity = "Legendary", tag = "Full VFX",    tmpl = "StlSaimai_Poolcue",     hitFx = "fm_stlsaimai",  accent = Color3.fromRGB(255, 120, 210), body = Color3.fromRGB(255, 130, 215), trim = Color3.fromRGB(96, 200, 255),  meshId = "rbxassetid://124570300057798", colorMap = "rbxassetid://82424559509118", auraTex = FxTex.SaimaiLogo, auraGrid = nil, burstTex = FxTex.SaimaiLogo, arcCol = Color3.fromRGB(130, 215, 255), screenFx = "", descEN = "Pink-cyan Saimai Town signature poolcue with floating emblem aura & pop burst.", descTH = "ไม้พลูชมพูฟ้า Saimai Town + โลโก้ลอยรอบไม้ + ระเบิดโลโก้เด้ง" },
        { id = "shadowchain", name = "Shadow Chain",   rarity = "Legendary", tag = "Full VFX",    tmpl = "ShadowChain_Poolcue",   hitFx = "fm_cursedchain",accent = Color3.fromRGB(228, 38, 72),   body = Color3.fromRGB(26, 24, 34),    trim = Color3.fromRGB(155, 95, 255),  meshId = "", colorMap = "", auraTex = FxTex.CcGlowParticle, auraGrid = nil,                            burstTex = FxTex.CcCrimsonExpl, arcCol = Color3.fromRGB(255, 70, 95),   screenFx = "", descEN = "Cursed shadow poolcue with dark smoke, crimson shockwave & lightning explosion.", descTH = "ไม้พลูเงามืดพันโซ่ต้องสาป + ควันมืด + ระเบิดคลื่นพลังแดง + สายฟ้าฟาด" },
    },
    knife = {
        { id = "default", name = "Default", rarity = "Common",    tag = "Rainbow VFX", tmpl = "SaimaiTown_Bottle", hitFx = "nf_rainbow", accent = Color3.fromRGB(120, 235, 225), body = Color3.fromRGB(115, 235, 215), trim = Color3.fromRGB(220, 150, 255), meshId = "", colorMap = "", auraTex = FxTex.RgbSmoke,      auraGrid = nil,                            burstTex = FxTex.Sparkles, arcCol = Color3.fromRGB(145, 250, 245), screenFx = "", descEN = "Rainbow glass bottle with shimmering aura & prismatic slash trail.", descTH = "ปากฉลามขวดแก้วสีรุ้ง + ออร่ารุ้ง + รอยฟันสีรุ้งเรืองแสง" },
        { id = "firered", name = "Firered", rarity = "Epic",      tag = "Full VFX",    tmpl = "Firered_Bottle",    hitFx = "firered",    accent = Color3.fromRGB(255, 62, 52),   body = Color3.fromRGB(165, 25, 28),   trim = Color3.fromRGB(255, 160, 75),  meshId = "", colorMap = "", auraTex = FxTex.Fire,          auraGrid = nil,                            burstTex = FxTex.Fire,     arcCol = Color3.fromRGB(255, 110, 65),  screenFx = "", descEN = "Crimson chain bottle with flame aura, red bolts & stab sparks.", descTH = "มีดแดงพันโซ่เงิน + ไฟแดงลุก + สายฟ้าแดงแลบรอบมีด" },
        { id = "purple",  name = "Purple",  rarity = "Epic",      tag = "Full VFX",    tmpl = "Purple_Bottle",     hitFx = "purple",     accent = Color3.fromRGB(178, 72, 255),  body = Color3.fromRGB(108, 36, 176),  trim = Color3.fromRGB(220, 165, 255), meshId = "", colorMap = "", auraTex = FxTex.ThunderArcs,   auraGrid = nil,                            burstTex = FxTex.Fire,     arcCol = Color3.fromRGB(205, 125, 255), screenFx = "", descEN = "Violet chain bottle with thunder aura, plasma arcs & stab explosion.", descTH = "มีดม่วงพันโซ่เงิน + สายฟ้าม่วงแลบ + แทงติดระเบิดม่วง" },
        { id = "y2k",     name = "Y2K Set", rarity = "Legendary", tag = "Full VFX",    tmpl = "DzY2k_Bottle",      hitFx = "fm_y2k",     accent = Color3.fromRGB(237, 59, 149),  body = Color3.fromRGB(246, 125, 185), trim = Color3.fromRGB(255, 224, 240), meshId = "", colorMap = "rbxassetid://101142868104738", auraTex = FxTex.Y2kGlowHearts, auraGrid = Enum.ParticleFlipbookLayout.Grid2x2, burstTex = FxTex.Y2kHeart, arcCol = Color3.fromRGB(255, 120, 200), screenFx = FxTex.ScreenY2k, descEN = "Y2K heart bottle with floating heart aura, slash trail & heart pop SFX.", descTH = "ปากฉลามหัวใจ Y2K + หัวใจลอยรอบมีด + แทงมีหัวใจเด้งพร้อมเสียง" },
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
        bannerSub     = "/ Aurora macOS Edition • All-Skin VFX Engine",
        readyTitle    = "Ultra System Ready",
        readyDesc     = "Saimai Town loaded • Client 3D Skins & Real-Time VFX Active",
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
        skinsCardLbl  = "Active Skin VFX",
        quoteText     = "\"Sleeker UI.\nEvery swing glows.\"",
        quoteBy       = "/ NongFinland OS",
        tabBat        = "Bat",
        tabBatDesc    = "Enhance bat crit hitbox, spin-boost moves and 3D VFX skins.",
        tabKnife      = "Knife",
        tabKnifeDesc  = "Enhance knife targeting, executions, easy emo and VFX skins.",
        tabFist       = "Fist & Kick",
        tabFistDesc   = "Enhance fast punch lock, guard break and heavy kick combat.",
        tabDef        = "Defense & Utility",
        tabDefDesc    = "Auto dodge, heal, armor, revive carry, ESP and safe mobility.",
        tabSet        = "Settings",
        tabSetDesc    = "Language, glass themes, presets, VFX options & Auto Run.",
        skinModal     = "Weapon Skins & VFX Vault (All Unlocked)",
        skinNote      = "All Bat & Knife skins unlocked in both Hub & Saimai Skin UI + real 3D models & native Hit FX",
        previewTxt    = "Preview",
        activeTxt     = "Active",
        testFx        = "Test VFX Burst",
        equip         = "Equip Skin + VFX",
        equipped      = "Equipped (Active)",
        foldTip       = "macOS Window Folded — click yellow dot to expand",
    },
    TH = {
        subBrand      = "NONGFINLAND ULTRA OS",
        searchPh      = "ค้นหาฟีเจอร์...",
        online        = "ออนไลน์",
        bannerSub     = "/ macOS Ultra Glass • ระบบเอฟเฟกต์สกินครบทุกอัน",
        readyTitle    = "ระบบพร้อมใช้งานเต็มรูปแบบ",
        readyDesc     = "โหลดแมพ Saimai Town แล้ว • เสกสกิน + ออร่า + รอยฟัน + ระเบิดตีครบ",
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
        skinsCardLbl  = "สกิน & VFX ที่ใช้",
        quoteText     = "\"หน้าตาสวยระดับ Ultra\nทุกสกินมีออร่าครบ\"",
        quoteBy       = "/ น้องฟินแลนด์ OS",
        tabBat        = "ไม้พลู",
        tabBatDesc    = "คริหัวแม่นๆ Spin-Boost ตัดชุบ ดูดหัว และสกินไม้พลูพร้อม VFX",
        tabKnife      = "ปากฉลาม",
        tabKnifeDesc  = "ล็อกเป้าปิดงาน ท่า Exec อีโมแดช แทงออโต้ และสกินพร้อม VFX",
        tabFist       = "หมัด & เตะ",
        tabFistDesc   = "ล็อกต่อยเร็ว ทำลายการ์ดอัตโนมัติ และล็อกเป้าเตะหนัก (Q)",
        tabDef        = "ป้องกัน & ช่วยเล่น",
        tabDefDesc   = "หลบออโต้ พันยา ใส่เกราะ ชุบไว ESP มองผู้เล่น และวิ่งไวปลอดภัย",
        tabSet        = "ตั้งค่า & ระบบ",
        tabSetDesc   = "สลับภาษา ไทย/EN ธีมกระจก macOS พรีเซ็ต ปรับ VFX และออโต้รัน",
        skinModal     = "คลังเสกสกินอาวุธ & VFX (ปลดล็อกครบทุกสกิน)",
        skinNote      = "ปลดล็อกสกินไม้พลูและมีดครบทั้งในฮับและหน้าสกินของเกม + โมเดล 3D แท้ + เอฟเฟกต์ตี/คิลแท้",
        previewTxt    = "ดูตัวอย่าง",
        activeTxt     = "ใช้อยู่",
        testFx        = "ทดสอบ VFX",
        equip         = "ใส่สกิน + เปิด VFX",
        equipped      = "ใส่อยู่ (VFX ทำงาน)",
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
    SelectedSkin   = { bat = Cfg.SkinBat or "y2k", knife = Cfg.SkinKnife or "default" },
    ThemeNow       = Themes[Cfg.Theme] or Themes.crimson,
    SearchQuery    = "",
    EspMap         = {},
    SkinVisuals    = setmetatable({}, { __mode = "k" }),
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

function Act.Notify(text)
    if not Cfg.Notify or not Rt.UI.ToastHolder then return end
    task.spawn(function()
        local holder = Rt.UI.ToastHolder
        if not holder or not holder.Parent then return end
        local th = Rt.ThemeNow
        local f = Instance.new("Frame")
        f.Size = UDim2.new(1, 0, 0, 40)
        f.BackgroundColor3 = Pal.BgCard
        f.BackgroundTransparency = 0.08
        f.BorderSizePixel = 0
        f.ZIndex = 75
        f.Parent = holder

        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = f
        local st = Instance.new("UIStroke"); st.Color = th.Accent; st.Thickness = 1.2; st.Transparency = 0.25; st.Parent = f

        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(0, 3.5, 0, 20)
        bar.Position = UDim2.new(0, 2, 0.5, -10)
        bar.BackgroundColor3 = th.Bright
        bar.BorderSizePixel = 0
        bar.ZIndex = 76
        bar.Parent = f
        local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 2); bc.Parent = bar

        local lb = Instance.new("TextLabel")
        lb.Size = UDim2.new(1, -24, 1, 0)
        lb.Position = UDim2.new(0, 15, 0, 0)
        lb.BackgroundTransparency = 1
        lb.FontFace = safeFont(Enum.FontWeight.SemiBold)
        lb.TextSize = 12
        lb.TextColor3 = Pal.Text
        lb.TextXAlignment = Enum.TextXAlignment.Left
        lb.TextTruncate = Enum.TextTruncate.AtEnd
        lb.Text = tostring(text)
        lb.ZIndex = 76
        lb.Parent = f

        f.Position = UDim2.new(1, 30, 0, 0)
        Svc.TS:Create(f, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Position = UDim2.new(0, 0, 0, 0),
        }):Play()

        task.delay(2.5, function()
            if f.Parent then
                local t = Svc.TS:Create(f, TweenInfo.new(0.22), { BackgroundTransparency = 1 })
                Svc.TS:Create(lb, TweenInfo.new(0.22), { TextTransparency = 1 }):Play()
                Svc.TS:Create(st, TweenInfo.new(0.22), { Transparency = 1 }):Play()
                t:Play()
                t.Completed:Wait()
                pcall(function() f:Destroy() end)
            end
        end)
    end)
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

function Act.CollectCandidates()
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

-- Play crisp localized sound + screen edge flash + particle burst + shockwave + lightning bolts for ANY skin (including Default!)
function Act.ShowScreenFlash(texId)
    if not Cfg.SkinScreenFx or not texId or texId == "" then return end
    local screenGui = Rt.UI.SG
    if not screenGui or not screenGui.Parent then return end
    local old = screenGui:FindFirstChild("NF_ScreenFx")
    if old then old:Destroy() end
    local img = Instance.new("ImageLabel")
    img.Name = "NF_ScreenFx"
    img.Size = UDim2.fromScale(1, 1)
    img.BackgroundTransparency = 1
    img.Image = texId
    img.ScaleType = Enum.ScaleType.Stretch
    img.ImageTransparency = 1
    img.ZIndex = 2
    img.Parent = screenGui
    Svc.TS:Create(img, TweenInfo.new(0.18), { ImageTransparency = 0.15 }):Play()
    task.delay(1.25, function()
        if img.Parent then
            local tw = Svc.TS:Create(img, TweenInfo.new(0.55), { ImageTransparency = 1 })
            tw:Play()
            tw.Completed:Wait()
            if img.Parent then img:Destroy() end
        end
    end)
end

function Act.SpawnBoltBurst(pos, color)
    for _ = 1, 3 do
        local dir = Vector3.new(math.random() * 2 - 1, math.random() * 1.1 + 0.1, math.random() * 2 - 1)
        if dir.Magnitude < 0.05 then dir = Vector3.new(0, 1, 0) end
        dir = dir.Unit
        local prev = pos
        for step = 1, 4 do
            local nextP = pos + dir * (step * 0.72) + iff(step < 4, Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.55, Vector3.zero)
            local seg = Instance.new("Part")
            seg.Name = "NF_FxBolt"
            seg.Anchored = true
            seg.CanCollide = false
            seg.CanQuery = false
            seg.CanTouch = false
            seg.CastShadow = false
            seg.Material = Enum.Material.Neon
            seg.Color = color
            seg.Size = Vector3.new(0.06, 0.06, (nextP - prev).Magnitude)
            seg.CFrame = CFrame.lookAt((prev + nextP) * 0.5, nextP)
            seg.Parent = workspace
            Svc.TS:Create(seg, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1 }):Play()
            Svc.Debris:AddItem(seg, 0.32)
            prev = nextP
        end
    end
end

function Act.TriggerSkinFX(skinDef, worldPos, isMajor)
    if not skinDef then return end
    local ch = Svc.LP.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    local pos = worldPos or (hrp and hrp.Position + hrp.CFrame.LookVector * 3.2 + Vector3.new(0, 0.8, 0))
    if not pos then return end

    -- Try native game SkinHitFx / FivemSkinFx first when skin uses native FX IDs (firered / purple / fm_*)
    local usedNative = false
    if skinDef.hitFx ~= "nf_rainbow" then
        usedNative = pcall(function()
            local rui = Svc.RS:FindFirstChild("RainbowUI") or (Svc.RS:FindFirstChild("Shared") and Svc.RS.Shared:FindFirstChild("RainbowUI"))
            local hitMod = rui and rui:FindFirstChild("SkinHitFx")
            if hitMod and hitMod:IsA("ModuleScript") then
                local fx = require(hitMod)
                if type(fx) == "table" and type(fx.play) == "function" then
                    fx.play(skinDef.hitFx, pos, false)
                    return
                end
            end
            error("fallback")
        end)
    end

    -- Also ALWAYS spawn enhanced local multi-layer burst (ensures Default rainbow & every skin have dramatic, crisp VFX!)
    local anchor = Instance.new("Part")
    anchor.Name = "NF_SkinBurst"
    anchor.Anchored = true
    anchor.CanCollide = false
    anchor.CanQuery = false
    anchor.CanTouch = false
    anchor.Transparency = 1
    anchor.Size = Vector3.new(0.4, 0.4, 0.4)
    anchor.CFrame = CFrame.new(pos)
    anchor.Parent = workspace

    local peCore = Instance.new("ParticleEmitter")
    peCore.Enabled = false
    peCore.Texture = skinDef.burstTex or FxTex.Sparkles
    peCore.Color = ColorSequence.new(skinDef.accent, skinDef.trim)
    peCore.LightEmission = 1
    peCore.LightInfluence = 0
    peCore.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.25),
        NumberSequenceKeypoint.new(0.25, iff(isMajor, 1.35, 0.95)),
        NumberSequenceKeypoint.new(1, 0),
    })
    peCore.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.25), NumberSequenceKeypoint.new(1, 1) })
    peCore.Lifetime = NumberRange.new(0.45, 0.9)
    peCore.Speed = NumberRange.new(5, 13)
    peCore.SpreadAngle = Vector2.new(180, 180)
    peCore.RotSpeed = NumberRange.new(-160, 160)
    peCore.Drag = 2.5
    peCore.Parent = anchor
    peCore:Emit(iff(isMajor, 18, 10))

    -- Secondary spark/shockwave ring for Default / all skins
    if not usedNative or skinDef.id == "shadowchain" or skinDef.id == "firered" or skinDef.id == "purple" or skinDef.id == "default" then
        local peSpark = Instance.new("ParticleEmitter")
        peSpark.Enabled = false
        peSpark.Texture = iff(skinDef.id == "default", FxTex.RgbSmoke, FxTex.Sparkles)
        peSpark.Color = ColorSequence.new(skinDef.trim, skinDef.accent)
        peSpark.LightEmission = 1
        peSpark.Orientation = iff(skinDef.id == "default", Enum.ParticleOrientation.FacingCamera, Enum.ParticleOrientation.VelocityParallel)
        peSpark.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
        peSpark.Lifetime = NumberRange.new(0.35, 0.65)
        peSpark.Speed = NumberRange.new(8, 18)
        peSpark.SpreadAngle = Vector2.new(180, 180)
        peSpark.Parent = anchor
        peSpark:Emit(iff(isMajor, 16, 8))

        Act.SpawnBoltBurst(pos, skinDef.arcCol or skinDef.accent)
    end

    -- Neon expanding ring shockwave
    local ring = Instance.new("Part")
    ring.Name = "NF_ShockRing"
    ring.Anchored = true
    ring.CanCollide = false
    ring.CanQuery = false
    ring.CanTouch = false
    ring.CastShadow = false
    ring.Shape = Enum.PartType.Cylinder
    ring.Material = Enum.Material.Neon
    ring.Color = skinDef.accent
    ring.Transparency = 0.25
    ring.Size = Vector3.new(0.08, 0.6, 0.6)
    ring.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
    ring.Parent = workspace
    Svc.TS:Create(ring, TweenInfo.new(0.36, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = Vector3.new(0.06, iff(isMajor, 7.2, 4.8), iff(isMajor, 7.2, 4.8)),
        Transparency = 1,
    }):Play()
    Svc.Debris:AddItem(ring, 0.4)

    local pl = Instance.new("PointLight")
    pl.Color = skinDef.accent
    pl.Range = 14
    pl.Brightness = iff(isMajor, 4.5, 2.8)
    pl.Parent = anchor
    Svc.TS:Create(pl, TweenInfo.new(0.45), { Brightness = 0 }):Play()
    Svc.Debris:AddItem(anchor, 1.3)

    -- Sound & optional screen edge flash on Test FX or major crit/hit
    if isMajor then
        if skinDef.screenFx and skinDef.screenFx ~= "" then
            Act.ShowScreenFlash(skinDef.screenFx)
        end
        if not usedNative then
            local sDef = FxSounds[skinDef.hitFx] or FxSounds.hit_default
            local snd = Instance.new("Sound")
            snd.SoundId = sDef.id
            snd.Volume = sDef.vol
            snd.PlaybackSpeed = sDef.speed
            snd.Parent = Svc.SoundSvc
            pcall(function() snd:Play() end)
            Svc.Debris:AddItem(snd, 3)
        end
    end
end

-- Build 3D model safely (ViewportFrame clones official SaimaiWeaponModels; Character uses safe Parts/SpecialMesh so ClientGuard never flags)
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
-- 4B. REAL SAIMAI SKIN UNLOCK ENGINE (KUY INTEGRATED + EXTRA VFX)
-- ============================================================
function Act.ClearExtraVfx(model)
    if not model then return end
    local rec = Rt.SkinVisuals[model]
    if rec and rec.folder and rec.folder.Parent then
        pcall(function() rec.folder:Destroy() end)
    end
    local leftover = model:FindFirstChild("NF_SkinVfx")
    if leftover then pcall(function() leftover:Destroy() end) end
    local oldOv = model:FindFirstChild("NF_ClientSkinOverlay")
    if oldOv then pcall(function() oldOv:Destroy() end) end
    Rt.SkinVisuals[model] = nil
end

function Act.AttachExtraVfx(weapon, model, grip, skinId)
    if not model or not model.Parent then return end
    Act.ClearExtraVfx(model)
    if not Cfg.SkinFxOnHit then return end

    local def = Act.GetSkinDef(weapon, skinId)
    if not def then return end
    local anchor = grip or model:FindFirstChild("Handle") or model:FindFirstChild("VisualMesh")
    if not (anchor and anchor:IsA("BasePart")) then return end

    local folder = Instance.new("Folder")
    folder.Name = "NF_SkinVfx"
    folder.Parent = model

    local carry = Instance.new("Part")
    carry.Name = "NF_VfxCarrier"
    carry.Size = Vector3.new(0.2, iff(weapon == "bat", 2.2, 0.9), 0.2)
    carry.Transparency = 1
    carry.Anchored = false
    carry.CanCollide = false
    carry.CanQuery = false
    carry.CanTouch = false
    carry.CastShadow = false
    carry.Massless = true
    carry.CFrame = anchor.CFrame
    local w = Instance.new("WeldConstraint")
    w.Part0 = anchor
    w.Part1 = carry
    w.Parent = carry
    carry.Parent = folder

    local pe1 = Instance.new("ParticleEmitter")
    pe1.Name = "NF_AuraSprite"
    pe1.Texture = def.auraTex or FxTex.Sparkles
    pe1.Color = ColorSequence.new(def.accent, def.trim)
    if def.auraGrid then
        pe1.FlipbookLayout = def.auraGrid
        pe1.FlipbookMode = Enum.ParticleFlipbookMode.Random
    end
    pe1.LightEmission = 1
    pe1.LightInfluence = 0
    pe1.Brightness = 2
    pe1.Rate = 6
    pe1.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.1),
        NumberSequenceKeypoint.new(0.25, 0.36),
        NumberSequenceKeypoint.new(1, 0),
    })
    pe1.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
    pe1.Lifetime = NumberRange.new(0.7, 1.1)
    pe1.Speed = NumberRange.new(0.4, 1.4)
    pe1.SpreadAngle = Vector2.new(180, 180)
    pe1.Acceleration = Vector3.new(0, 1.4, 0)
    pe1.RotSpeed = NumberRange.new(-90, 90)
    pe1.Parent = carry

    local pe2 = Instance.new("ParticleEmitter")
    pe2.Name = "NF_AuraSparks"
    pe2.Texture = FxTex.Sparkles
    pe2.Color = ColorSequence.new(def.trim, Color3.new(1, 1, 1))
    pe2.LightEmission = 1
    pe2.Rate = 8
    pe2.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0) })
    pe2.Lifetime = NumberRange.new(0.4, 0.75)
    pe2.Speed = NumberRange.new(1.0, 2.6)
    pe2.SpreadAngle = Vector2.new(180, 180)
    pe2.Parent = carry

    local pl = Instance.new("PointLight")
    pl.Color = def.accent
    pl.Range = 9
    pl.Brightness = 1.9
    pl.Parent = carry

    if Cfg.SkinVfxTrail then
        local halfLen = iff(weapon == "bat", 1.15, 0.48)
        local a0 = Instance.new("Attachment"); a0.Name = "NF_T0"; a0.Position = Vector3.new(0, -halfLen * 0.45, 0); a0.Parent = carry
        local a1 = Instance.new("Attachment"); a1.Name = "NF_T1"; a1.Position = Vector3.new(0, halfLen, 0); a1.Parent = carry
        local trObj = Instance.new("Trail")
        trObj.Name = "NF_SlashTrail"
        trObj.Attachment0 = a0
        trObj.Attachment1 = a1
        trObj.Lifetime = 0.28
        trObj.MinLength = 0.08
        trObj.LightEmission = 1
        trObj.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, def.accent),
            ColorSequenceKeypoint.new(0.5, def.trim),
            ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
        })
        trObj.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.15),
            NumberSequenceKeypoint.new(1, 1),
        })
        trObj.WidthScale = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(1, 0.15),
        })
        trObj.Parent = carry
    end

    Rt.SkinVisuals[model] = { folder = folder, host = carry, def = def, weapon = weapon }
end

function Act.ClearClientSkin(tool)
    Act.ClearExtraVfx(tool)
end

do
    local P   = Svc.LP
    local RS  = Svc.RS
    local RUN = Svc.Run

    local SLOTS     = { bat = "SaimaiBat", knife = "SaimaiKnife" }
    local SKIN_ATTR = { bat = "SaimaiSkin_bat", knife = "SaimaiSkin_knife" }
    local TAG       = "ClientSkinPart"
    local REACH     = 12
    local TICK      = 0.15
    local ARC       = "SkinWeaponArcs"

    local S = nil

    local function initSkinUnlockEngine()
        local CAT
        if not pcall(function()
            local ui = RS:FindFirstChild("SaimaiUI") or RS:WaitForChild("SaimaiUI", 12)
            local pages = ui and (ui:FindFirstChild("Pages") or ui:WaitForChild("Pages", 8))
            local skinPage = pages and (pages:FindFirstChild("Skin") or pages:WaitForChild("Skin", 8))
            local skinData = skinPage and (skinPage:FindFirstChild("SkinData") or skinPage:WaitForChild("SkinData", 8))
            CAT = require(skinData)
        end) or type(CAT) ~= "table" or type(CAT.Weapons) ~= "table" then
            warn("[NongFinland][skin] catalog missing")
            return
        end

        local okFx, FXS = pcall(function()
            return require(RS.RainbowUI.WeaponSkins)
        end)

        local stamp = RS:FindFirstChild("SaimaiSkinUnlockRuntime")
        if not stamp then
            stamp = Instance.new("Folder")
            stamp.Name = "SaimaiSkinUnlockRuntime"
            stamp.Parent = RS
        end
        local GEN = (tonumber(stamp:GetAttribute("Gen")) or 0) + 1
        stamp:SetAttribute("Gen", GEN)

        S = { pick = {}, built = {}, hooks = {}, gen = GEN, hitFxMode = (Cfg.SkinHitFxMode == "hit") and "hit" or "kill" }

        local function alive()
            return Rt.Running and stamp.Parent ~= nil and tonumber(stamp:GetAttribute("Gen")) == S.gen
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

        -- Sync ALL live skins from SaimaiUI.Pages.Skin.SkinData into Hub SkinCatalog (including any newly added skins!)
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
                        tag      = hitFxName and "Native HitFX" or "3D Unlock",
                        tmpl     = (type(sk.templateName) == "string") and sk.templateName or "",
                        hitFx    = hitFxName or "nf_rainbow",
                        accent   = acc,
                        body     = acc:Lerp(Color3.fromRGB(28, 30, 44), 0.45),
                        trim     = acc:Lerp(Color3.new(1, 1, 1), 0.4),
                        meshId   = "",
                        colorMap = "",
                        auraTex  = FxTex.Sparkles,
                        auraGrid = nil,
                        burstTex = FxTex.Sparkles,
                        arcCol   = acc,
                        screenFx = "",
                        descEN   = "Unlocked official Saimai Town skin with real 3D template model & native FX.",
                        descTH   = "สกินแท้จากเกม Saimai Town ปลดล็อกโมเดล 3D และเอฟเฟกต์ตีครบชุด",
                    }
                    table.insert(SkinCatalog[slot], newEntry)
                    byCat[sk.id] = newEntry
                end
            end
        end

        local function partOf(inst)
            return inst and inst:FindFirstChild("VisualMesh"), inst and inst:FindFirstChild("Handle")
        end

        local function wipe(slot, model)
            for _, d in ipairs(model:GetDescendants()) do
                if d:GetAttribute(TAG)
                    or d.Name == TAG
                    or d.Name == "FivemAura"
                    or d.Name == "ClientSkinVisual"
                    or d.Name == "NF_SkinVfx"
                    or d.Name == "NF_ClientSkinOverlay" then
                    d:Destroy()
                end
            end
            Rt.SkinVisuals[model] = nil
            local vm = model:FindFirstChild("VisualMesh")
            if vm then
                vm.Transparency = 0
            end
            S.built[slot] = "default"
        end

        local function parkArcs()
            local f = workspace:FindFirstChild(ARC)
            if not f then return end
            for _, c in ipairs(f:GetChildren()) do
                if c:IsA("BasePart") then
                    c.Transparency = 1
                    c.CFrame = CFrame.new(0, -1e4, 0)
                end
            end
        end

        local function dropBursts()
            for _, c in ipairs(workspace:GetChildren()) do
                if c.Name == "SkinHitFx" or c.Name == "FivemSkinFx" then
                    c:Destroy()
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

        local function build(slot)
            if not alive() then return end
            local ch = P.Character
            local model = ch and ch:FindFirstChild(SLOTS[slot])
            if not model then return end
            local vm, grip = partOf(model)
            if not (vm and grip) then return end

            wipe(slot, model)
            parkArcs()
            dropBursts()

            model:SetAttribute("SkinHitFx", nil)

            local id = S.pick[slot] or "default"
            local skin = id ~= "default" and BY[slot] and BY[slot][id]
            if not skin then
                model:SetAttribute("WeaponSkin", "default")
                S.built[slot] = "default"
                Act.AttachExtraVfx(slot, model, grip, "default")
                return
            end

            model:SetAttribute("SkinHitFx", fxOf(slot, id))
            model:SetAttribute("WeaponSkin", id)

            local pack = RS:FindFirstChild("SaimaiWeaponModels")
            local name = skin.templateName
            local tmpl = pack and type(name) == "string" and pack:FindFirstChild(name)
            if not tmpl then
                model:SetAttribute("WeaponSkin", "default")
                model:SetAttribute("SkinHitFx", nil)
                S.built[slot] = "default"
                Act.AttachExtraVfx(slot, model, grip, "default")
                return warn("[NongFinland][skin] no template " .. tostring(slot) .. "/" .. tostring(id))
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
                model:SetAttribute("WeaponSkin", "default")
                model:SetAttribute("SkinHitFx", nil)
                S.built[slot] = "default"
                Act.AttachExtraVfx(slot, model, grip, "default")
                return
            end

            local m = okFx and FXS and FXS.Weapons and FXS.Weapons[slot] and FXS.Weapons[slot].Skins and FXS.Weapons[slot].Skins[id]
            local scale = (tonumber(m and m.MeshScale) or 1)
                * (tonumber(model:GetAttribute("WeaponScale")) or 1)
            local pivot = tmpl:GetPivot()
            local box = Instance.new("Model")
            local out = {}

            for _, s in ipairs(src) do
                local p = strip(s)
                p.Name = TAG
                p:SetAttribute(TAG, true)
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
                out[#out + 1] = p
            end

            local centre = box:GetBoundingBox().Position
            for _, p in ipairs(out) do
                p.CFrame = vm.CFrame * CFrame.new(-centre) * p.CFrame
                p.Parent = vm
            end
            box:Destroy()
            vm.Transparency = 1

            for _, p in ipairs(out) do
                local w = Instance.new("WeldConstraint")
                w.Part0 = grip
                w.Part1 = p
                w.Parent = p
                p.Anchored = false
            end

            S.built[slot] = id
            Act.AttachExtraVfx(slot, model, grip, id)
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
            local k = SKIN_ATTR[slot]
            if k and P:GetAttribute(k) ~= id then
                P:SetAttribute(k, id)
            end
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

        local function sync(slot, model, want, fx)
            if model:GetAttribute("WeaponSkin") ~= want then
                model:SetAttribute("WeaponSkin", want)
            end
            if model:GetAttribute("SkinHitFx") ~= fx then
                model:SetAttribute("SkinHitFx", fx)
            end

            local vm = model:FindFirstChild("VisualMesh")
            if vm and want ~= "default" then
                if vm.Transparency ~= 1 then vm.Transparency = 1 end
                for _, c in ipairs(vm:GetChildren()) do
                    if c:GetAttribute(TAG) then
                        if c.Transparency ~= 0 then c.Transparency = 0 end
                        if c.LocalTransparencyModifier ~= 0 then c.LocalTransparencyModifier = 0 end
                    end
                end
            end

            local fb = model:FindFirstChild("ClientVisualMesh")
            if fb then
                local t = want ~= "default" and 1 or 0
                if fb.Transparency ~= t then fb.Transparency = t end
                if fb.LocalTransparencyModifier ~= t then fb.LocalTransparencyModifier = t end
            end
        end

        local seen = setmetatable({}, { __mode = "k" })

        local function watch(slot, model)
            if seen[model] then return end
            seen[model] = true
            local function bump()
                if not alive() then return end
                local want = S.pick[slot] or "default"
                sync(slot, model, want, want ~= "default" and fxOf(slot, want) or nil)
            end
            hook(model:GetAttributeChangedSignal("WeaponSkin"):Connect(bump))
            hook(model:GetAttributeChangedSignal("SkinHitFx"):Connect(bump))
        end

        local function onChar(ch)
            if not ch then return end
            hook(ch.ChildAdded:Connect(function(c)
                if not alive() then return end
                for slot, name in pairs(SLOTS) do
                    if c.Name == name then
                        task.delay(0.1, build, slot)
                    end
                end
            end))
        end

        onChar(P.Character)
        hook(P.CharacterAdded:Connect(function(ch)
            task.wait(0.3)
            if not alive() then return end
            onChar(ch)
            for slot in pairs(SLOTS) do
                build(slot)
            end
        end))

        local acc = 0
        local beat
        beat = RUN.Heartbeat:Connect(function(dt)
            if not alive() then
                beat:Disconnect()
                return
            end
            acc = acc + dt
            if acc < TICK then return end
            acc = 0

            local ch = P.Character
            if not ch then return end

            for slot, name in pairs(SLOTS) do
                local model = ch:FindFirstChild(name)
                if model then
                    watch(slot, model)

                    local want = S.pick[slot] or "default"
                    local on = want ~= "default"
                    local vm = model:FindFirstChild("VisualMesh")
                    local have = false

                    if vm then
                        for _, c in ipairs(vm:GetChildren()) do
                            if c:GetAttribute(TAG) then
                                have = true
                                if on then
                                    if c.Transparency ~= 0 then c.Transparency = 0 end
                                    if c.LocalTransparencyModifier ~= 0 then c.LocalTransparencyModifier = 0 end
                                end
                            end
                        end
                    end

                    if not on then
                        if have or S.built[slot] ~= "default" then
                            wipe(slot, model)
                            parkArcs()
                            local _, grip = partOf(model)
                            Act.AttachExtraVfx(slot, model, grip, "default")
                        end
                    elseif not have or S.built[slot] ~= want then
                        build(slot)
                    elseif vm and vm.Transparency ~= 1 then
                        vm.Transparency = 1
                    end

                    local fx = on and fxOf(slot, want) or nil
                    if model:GetAttribute("WeaponSkin") ~= want then
                        model:SetAttribute("WeaponSkin", want)
                    end
                    if model:GetAttribute("SkinHitFx") ~= fx then
                        model:SetAttribute("SkinHitFx", fx)
                    end

                    local fb = model:FindFirstChild("ClientVisualMesh")
                    if fb then
                        local t = on and 1 or 0
                        if fb.Transparency ~= t then fb.Transparency = t end
                        if fb.LocalTransparencyModifier ~= t then fb.LocalTransparencyModifier = t end
                    end
                end
            end
        end)
        hook(beat)

        function S.cleanup()
            pcall(function()
                if stamp and stamp.Parent and tonumber(stamp:GetAttribute("Gen")) == S.gen then
                    stamp:SetAttribute("Gen", S.gen + 1)
                end
            end)
            for _, c in ipairs(S.hooks) do
                pcall(function() c:Disconnect() end)
            end
            S.hooks = {}
            local ch = P.Character
            if ch then
                for _, name in pairs(SLOTS) do
                    local m = ch:FindFirstChild(name)
                    if m then Act.ClearExtraVfx(m) end
                end
            end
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
            if not okHit or not alive() or type(payload) ~= "table" then return end
            local slot = SWING[payload.sfx]
            if not slot then return end
            if type(payload.fx) == "string" and payload.fx ~= "" then return end

            local ch = P.Character
            local model = ch and ch:FindFirstChild(SLOTS[slot])
            local grip = model and model:FindFirstChild("Handle")
            if not grip then return end

            local part = payload.part
            if typeof(part) == "Instance" and part:IsDescendantOf(ch) then return end

            local pos = payload.pos
            if typeof(pos) ~= "Vector3" then
                pos = (typeof(part) == "Instance" and part:IsA("BasePart")) and part.Position or nil
            end
            if not pos or (grip.Position - pos).Magnitude > REACH then return end

            local now = os.clock()
            local qx = math.floor(pos.X * 10 + 0.5)
            local qy = math.floor(pos.Y * 10 + 0.5)
            local qz = math.floor(pos.Z * 10 + 0.5)

            if lsfx == payload.sfx and now - lat < 0.12 then return end
            if lsfx == payload.sfx and lx == qx and ly == qy and lz == qz and now - lat < 0.25 then return end
            lsfx, lat, lx, ly, lz = payload.sfx, now, qx, qy, qz

            local fx = fxOf(slot, S.pick[slot] or "default")
            if not fx then return end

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
                if workspace:GetAttribute("SkinHitFxMode") ~= mode then
                    workspace:SetAttribute("SkinHitFxMode", mode)
                end
            end
            return S.hitFxMode
        end

        do
            local saved = workspace:GetAttribute("SkinHitFxMode")
            if saved == "hit" or saved == "kill" then
                S.hitFxMode = saved
                Cfg.SkinHitFxMode = saved
            else
                workspace:SetAttribute("SkinHitFxMode", S.hitFxMode)
            end
            hook(workspace:GetAttributeChangedSignal("SkinHitFxMode"):Connect(function()
                local v = workspace:GetAttribute("SkinHitFxMode")
                if v == "hit" or v == "kill" then
                    S.hitFxMode = v
                    Cfg.SkinHitFxMode = v
                end
            end))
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

        local function snapshot(slot)
            local ch = P.Character
            local model = ch and ch:FindFirstChild(SLOTS[slot])
            if not model then return string.format("%-6s -", slot) end
            local vm = model:FindFirstChild("VisualMesh")
            local clones, aura = 0, 0
            if vm then
                for _, c in ipairs(vm:GetChildren()) do
                    if c:GetAttribute(TAG) then clones = clones + 1
                    elseif c.Name == "FivemAura" then aura = aura + 1 end
                end
            end
            return string.format("%-6s pick=%-9s attr=%-9s skin=%-9s fx=%-10s clones=%d aura=%d mesh=%.0f",
                slot,
                tostring(S.pick[slot]),
                tostring(P:GetAttribute(SKIN_ATTR[slot])),
                tostring(model:GetAttribute("WeaponSkin")),
                tostring(model:GetAttribute("SkinHitFx")),
                clones, aura, vm and vm.Transparency or -1)
        end

        function S.verify()
            local rows = { string.format("[skin] gen=%d mode=%s", S.gen, S.hitFxMode) }
            for slot in pairs(SLOTS) do
                rows[#rows + 1] = snapshot(slot)
            end
            local f = workspace:FindFirstChild(ARC)
            if f then
                local live = 0
                for _, c in ipairs(f:GetChildren()) do
                    if c:IsA("BasePart") and c.Transparency < 1 then live = live + 1 end
                end
                rows[#rows + 1] = "arcs   live=" .. live .. "/" .. #f:GetChildren()
            end
            return table.concat(rows, "\n")
        end

        S.build = build
        S.track = swing
        S.fxOf  = fxOf
        _G.SAIMAI_SKIN_UNLOCK = S
        Hub.SkinUnlock = S

        -- Pick initial skin per slot (prefer saved Hub config if present, else player's live attribute, else default)
        for slot, k in pairs(SKIN_ATTR) do
            local cfgPick = iff(slot == "bat", Cfg.SkinBat, Cfg.SkinKnife)
            local curAttr = P:GetAttribute(k)
            local want = "default"
            if LoadedFromConfig and type(cfgPick) == "string" and BY[slot] and BY[slot][cfgPick] then
                want = cfgPick
            elseif type(curAttr) == "string" and curAttr ~= "" and BY[slot] and BY[slot][curAttr] then
                want = curAttr
            elseif type(cfgPick) == "string" and BY[slot] and BY[slot][cfgPick] then
                want = cfgPick
            end
            S.pick[slot] = want
            if P:GetAttribute(k) ~= want then
                P:SetAttribute(k, want)
            end
            syncHubLabels(slot, want)
        end

        for slot in pairs(SLOTS) do
            build(slot)
        end

        local summary = {}
        for slot in pairs(SKIN_ATTR) do
            local w
            for _, x in ipairs(CAT.Weapons) do
                if x.id == slot then w = x break end
            end
            summary[#summary + 1] = string.format("%s=%s (%d/%d)",
                slot, tostring(S.pick[slot]),
                w and type(CAT.getVisibleSkins) == "function" and #CAT.getVisibleSkins(P, w) or 0,
                w and #w.skins or 0)
        end
        print("[NongFinland][SkinUnlock] Active: " .. table.concat(summary, " | "))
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
            for slot, name in pairs(SLOTS) do
                local want = iff(slot == "bat", Cfg.SkinBat, Cfg.SkinKnife)
                if S.pick[slot] ~= want and type(S.equip) == "function" then
                    S.equip(nil, slot, want)
                else
                    local ch = P.Character
                    local model = ch and ch:FindFirstChild(name)
                    if model then
                        local _, grip = model:FindFirstChild("VisualMesh"), model:FindFirstChild("Handle")
                        Act.AttachExtraVfx(slot, model, grip, S.pick[slot] or "default")
                    end
                end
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

-- Ambient Electric / Energy Weapon Arcs Loop (gives every equipped skin crackling neon arcs like other players' Firered/ShadowChain!)
task.spawn(function()
    while Rt.Running do
        task.wait(0.32 + math.random() * 0.28)
        if Cfg.SkinFxOnHit and Cfg.SkinVfxArcs and Svc.LP.Character then
            for tool, rec in pairs(Rt.SkinVisuals) do
                if tool.Parent == Svc.LP.Character and rec.host and rec.host.Parent then
                    local cf = rec.host.CFrame
                    local span = iff(rec.weapon == "bat", 1.15, 0.45)
                    local pStart = (cf * CFrame.new(0, -span * 0.5, 0)).Position
                    local col = rec.def.arcCol or rec.def.accent
                    local prev = pStart
                    for i = 1, 4 do
                        local yOff = -span * 0.5 + (span * 1.45) * (i / 4)
                        local jitter = iff(i < 4, Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 0.24, Vector3.zero)
                        local nxt = (cf * CFrame.new(0, yOff, 0)).Position + jitter
                        local arc = Instance.new("Part")
                        arc.Name = "NF_WeapArc"
                        arc.Anchored = true
                        arc.CanCollide = false
                        arc.CanQuery = false
                        arc.CanTouch = false
                        arc.CastShadow = false
                        arc.Material = Enum.Material.Neon
                        arc.Color = col
                        arc.Size = Vector3.new(0.032, 0.032, (nxt - prev).Magnitude)
                        arc.CFrame = CFrame.lookAt((prev + nxt) * 0.5, nxt)
                        arc.Parent = workspace
                        Svc.Debris:AddItem(arc, 0.14)
                        prev = nxt
                    end
                end
            end
        end
    end
end)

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
-- 5. ULTRA MACOS GLASS UI SHELL
-- ============================================================
local UI = {}

function UI.Corner(p, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 8); c.Parent = p; return c
end

function UI.Stroke(p, col, th, trVal)
    local s = Instance.new("UIStroke")
    s.Color = col or Pal.Border
    s.Thickness = th or 1
    s.Transparency = trVal or 0
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = p
    return s
end

function UI.Pad(p, l, r, t, b)
    local u = Instance.new("UIPadding")
    u.PaddingLeft = UDim.new(0, l or 0)
    u.PaddingRight = UDim.new(0, r or l or 0)
    u.PaddingTop = UDim.new(0, t or l or 0)
    u.PaddingBottom = UDim.new(0, b or t or l or 0)
    u.Parent = p
    return u
end

function UI.RegLocale(setter)
    table.insert(Rt.LocaleHooks, setter)
    pcall(setter)
end

function UI.RegTheme(setter)
    table.insert(Rt.ThemeHooks, setter)
    pcall(setter, Rt.ThemeNow)
end

function UI.RefreshLocale()
    for _, fn in ipairs(Rt.LocaleHooks) do pcall(fn) end
end

function UI.RefreshTheme()
    Rt.ThemeNow = Themes[Cfg.Theme] or Themes.crimson
    for _, fn in ipairs(Rt.ThemeHooks) do pcall(fn, Rt.ThemeNow) end
end

function UI.FilterSearch()
    local q = string.lower(Rt.SearchQuery or "")
    for _, entry in ipairs(Rt.SearchRows) do
        if entry.obj and entry.obj.Parent then
            if q == "" then
                entry.obj.Visible = true
            else
                local txt = string.lower(entry.keys or "")
                entry.obj.Visible = (string.find(txt, q, 1, true) ~= nil)
            end
        end
    end
end

local sg = Instance.new("ScreenGui")
sg.Name = "NongFinland_SaimaiMacOS_Ultra"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.DisplayOrder = 100
sg.Parent = getGuiParent()
Rt.UI.SG = sg

-- Toast Container
local toastHolder = Instance.new("Frame")
toastHolder.Name = "ToastHolder"
toastHolder.Size = UDim2.new(0, 280, 0, 260)
toastHolder.Position = UDim2.new(1, -296, 0, 18)
toastHolder.BackgroundTransparency = 1
toastHolder.ZIndex = 70
toastHolder.Parent = sg
local tList = Instance.new("UIListLayout")
tList.Padding = UDim.new(0, 8)
tList.SortOrder = Enum.SortOrder.LayoutOrder
tList.Parent = toastHolder
Rt.UI.ToastHolder = toastHolder

-- Main Window Shell (Deep Carbon Glass + Ambient Aurora Glow)
local BASE_W, BASE_H = 936, 610
local BIG_W,  BIG_H  = 1060, 690

local winRoot = Instance.new("Frame")
winRoot.Name = "WinRoot"
winRoot.Size = UDim2.new(0, BASE_W, 0, BASE_H)
winRoot.AnchorPoint = Vector2.new(0.5, 0.5)
winRoot.Position = UDim2.new(0.5, 0, 0.5, 0)
winRoot.BackgroundColor3 = Pal.BgWin
winRoot.BackgroundTransparency = 0.05
winRoot.BorderSizePixel = 0
winRoot.ClipsDescendants = true
winRoot.Parent = sg
UI.Corner(winRoot, 16)
local winStroke = UI.Stroke(winRoot, Pal.Border, 1.5, 0.1)
UI.RegTheme(function(th) winStroke.Color = th.Accent:Lerp(Pal.Border, 0.38) end)
Rt.UI.WinRoot = winRoot

local uiScaleObj = Instance.new("UIScale")
uiScaleObj.Scale = Cfg.Scale
uiScaleObj.Parent = winRoot

-- Animated Aurora Nebulae Blobs inside frosted shell (x1000 cooler ambient depth!)
local auroraLayer = Instance.new("Frame")
auroraLayer.Size = UDim2.new(1, 0, 1, 0)
auroraLayer.BackgroundTransparency = 1
auroraLayer.ClipsDescendants = true
auroraLayer.ZIndex = 1
auroraLayer.Parent = winRoot

local blobA = Instance.new("Frame")
blobA.Size = UDim2.new(0, 420, 0, 420)
blobA.Position = UDim2.new(0, -110, 0, -120)
blobA.BackgroundTransparency = 0.84
blobA.BorderSizePixel = 0
blobA.ZIndex = 1
blobA.Parent = auroraLayer
UI.Corner(blobA, 210)
local gA = Instance.new("UIGradient")
gA.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
gA.Parent = blobA
UI.RegTheme(function(th) blobA.BackgroundColor3 = th.Accent end)

local blobB = Instance.new("Frame")
blobB.Size = UDim2.new(0, 380, 0, 380)
blobB.Position = UDim2.new(1, -240, 1, -220)
blobB.BackgroundTransparency = 0.86
blobB.BorderSizePixel = 0
blobB.ZIndex = 1
blobB.Parent = auroraLayer
UI.Corner(blobB, 190)
local gB = Instance.new("UIGradient")
gB.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
gB.Parent = blobB
UI.RegTheme(function(th) blobB.BackgroundColor3 = th.GlowB end)

-- Specular Top Rim Sheen (macOS Sonoma frosted window lip)
local topSpecular = Instance.new("Frame")
topSpecular.Size = UDim2.new(1, -32, 0, 1)
topSpecular.Position = UDim2.new(0, 16, 0, 0)
topSpecular.BackgroundColor3 = Color3.new(1, 1, 1)
topSpecular.BackgroundTransparency = 0.72
topSpecular.BorderSizePixel = 0
topSpecular.ZIndex = 10
topSpecular.Parent = winRoot

-- Drift aurora slowly in background
task.spawn(function()
    local a = 0
    while Rt.Running do
        a = a + 0.025
        blobA.Position = UDim2.new(0, -110 + math.sin(a) * 32, 0, -120 + math.cos(a * 0.8) * 26)
        blobB.Position = UDim2.new(1, -240 + math.cos(a * 0.9) * 30, 1, -220 + math.sin(a * 0.7) * 24)
        task.wait(0.05)
    end
end)

-- ============================================================
-- TOPBAR (macOS Traffic Lights + Neon NF Emblem + Search + Telemetry)
-- ============================================================
local topbar = Instance.new("Frame")
topbar.Name = "Topbar"
topbar.Size = UDim2.new(1, 0, 0, 50)
topbar.BackgroundColor3 = Pal.BgSide
topbar.BackgroundTransparency = 0.14
topbar.BorderSizePixel = 0
topbar.ZIndex = 5
topbar.Parent = winRoot

local topDiv = Instance.new("Frame")
topDiv.Size = UDim2.new(1, 0, 0, 1)
topDiv.Position = UDim2.new(0, 0, 1, -1)
topDiv.BackgroundColor3 = Pal.Border
topDiv.BorderSizePixel = 0
topDiv.ZIndex = 6
topDiv.Parent = topbar

local macGroup = Instance.new("Frame")
macGroup.Size = UDim2.new(0, 62, 0, 22)
macGroup.Position = UDim2.new(0, 16, 0.5, -11)
macGroup.BackgroundTransparency = 1
macGroup.ZIndex = 7
macGroup.Parent = topbar

local function mkTrafficDot(x, col, sym, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 13, 0, 13)
    b.Position = UDim2.new(0, x, 0.5, -6)
    b.BackgroundColor3 = col
    b.Text = ""
    b.FontFace = safeFont(Enum.FontWeight.Bold)
    b.TextSize = 10
    b.TextColor3 = Color3.fromRGB(28, 12, 12)
    b.BorderSizePixel = 0
    b.AutoButtonColor = false
    b.ZIndex = 8
    b.Parent = macGroup
    UI.Corner(b, 7)
    local s = UI.Stroke(b, Color3.new(1, 1, 1), 1, 0.72)
    b.MouseEnter:Connect(function()
        b.Text = sym
        Svc.TS:Create(b, TweenInfo.new(0.12), { Size = UDim2.new(0, 15, 0, 15), Position = UDim2.new(0, x - 1, 0.5, -7) }):Play()
        s.Transparency = 0.35
    end)
    b.MouseLeave:Connect(function()
        b.Text = ""
        Svc.TS:Create(b, TweenInfo.new(0.12), { Size = UDim2.new(0, 13, 0, 13), Position = UDim2.new(0, x, 0.5, -6) }):Play()
        s.Transparency = 0.72
    end)
    b.MouseButton1Click:Connect(cb)
    return b
end

local emblem = Instance.new("Frame")
emblem.Size = UDim2.new(0, 28, 0, 28)
emblem.Position = UDim2.new(0, 86, 0.5, -14)
emblem.BorderSizePixel = 0
emblem.ZIndex = 7
emblem.Parent = topbar
UI.Corner(emblem, 8)
local embGrad = Instance.new("UIGradient")
embGrad.Rotation = 45
embGrad.Parent = emblem
UI.RegTheme(function(th)
    emblem.BackgroundColor3 = th.Accent
    embGrad.Color = ColorSequence.new(th.Bright, th.Deep)
end)

local embTxt = Instance.new("TextLabel")
embTxt.Size = UDim2.new(1, 0, 1, 0)
embTxt.BackgroundTransparency = 1
embTxt.FontFace = safeFont(Enum.FontWeight.Bold)
embTxt.TextSize = 12
embTxt.TextColor3 = Color3.new(1, 1, 1)
embTxt.Text = "NF"
embTxt.ZIndex = 8
embTxt.Parent = emblem

local tTitle = Instance.new("TextLabel")
tTitle.Size = UDim2.new(0, 145, 0, 16)
tTitle.Position = UDim2.new(0, 122, 0, 9)
tTitle.BackgroundTransparency = 1
tTitle.FontFace = safeFont(Enum.FontWeight.Bold)
tTitle.TextSize = 13
tTitle.TextColor3 = Pal.Text
tTitle.TextXAlignment = Enum.TextXAlignment.Left
tTitle.Text = "Saimai Town"
tTitle.ZIndex = 7
tTitle.Parent = topbar

local tSub = Instance.new("TextLabel")
tSub.Size = UDim2.new(0, 150, 0, 12)
tSub.Position = UDim2.new(0, 122, 0, 26)
tSub.BackgroundTransparency = 1
tSub.FontFace = safeFont(Enum.FontWeight.Bold)
tSub.TextSize = 9
tSub.TextXAlignment = Enum.TextXAlignment.Left
tSub.ZIndex = 7
tSub.Parent = topbar
UI.RegLocale(function() tSub.Text = tr("subBrand") end)
UI.RegTheme(function(th) tSub.TextColor3 = th.Bright end)

-- Frosted Search Capsule
local searchWrap = Instance.new("Frame")
searchWrap.Size = UDim2.new(0, 236, 0, 31)
searchWrap.AnchorPoint = Vector2.new(0.5, 0.5)
searchWrap.Position = UDim2.new(0.5, 6, 0.5, 0)
searchWrap.BackgroundColor3 = Pal.BgInput
searchWrap.BackgroundTransparency = 0.12
searchWrap.BorderSizePixel = 0
searchWrap.ZIndex = 7
searchWrap.Parent = topbar
UI.Corner(searchWrap, 9)
local sStroke = UI.Stroke(searchWrap, Pal.Border, 1)

local sIco = Instance.new("TextLabel")
sIco.Size = UDim2.new(0, 26, 1, 0)
sIco.BackgroundTransparency = 1
sIco.FontFace = safeFont(Enum.FontWeight.Bold)
sIco.TextSize = 12
sIco.TextColor3 = Pal.Muted
sIco.Text = "⌕"
sIco.ZIndex = 8
sIco.Parent = searchWrap

local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, -50, 1, 0)
searchBox.Position = UDim2.new(0, 26, 0, 0)
searchBox.BackgroundTransparency = 1
searchBox.FontFace = safeFont(Enum.FontWeight.Medium)
searchBox.TextSize = 12
searchBox.TextColor3 = Pal.Text
searchBox.PlaceholderColor3 = Pal.Muted
searchBox.TextXAlignment = Enum.TextXAlignment.Left
searchBox.ClearTextOnFocus = false
searchBox.Text = ""
searchBox.ZIndex = 8
searchBox.Parent = searchWrap
UI.RegLocale(function() searchBox.PlaceholderText = tr("searchPh") end)
searchBox.Focused:Connect(function() sStroke.Color = Rt.ThemeNow.Accent end)
searchBox.FocusLost:Connect(function() sStroke.Color = Pal.Border end)

local sClear = Instance.new("TextButton")
sClear.Size = UDim2.new(0, 22, 1, 0)
sClear.Position = UDim2.new(1, -24, 0, 0)
sClear.BackgroundTransparency = 1
sClear.FontFace = safeFont(Enum.FontWeight.Bold)
sClear.TextSize = 11
sClear.TextColor3 = Pal.Muted
sClear.Text = "×"
sClear.Visible = false
sClear.ZIndex = 8
sClear.Parent = searchWrap
sClear.MouseButton1Click:Connect(function() searchBox.Text = "" end)
searchBox:GetPropertyChangedSignal("Text"):Connect(function()
    Rt.SearchQuery = searchBox.Text or ""
    sClear.Visible = (Rt.SearchQuery ~= "")
    UI.FilterSearch()
end)

-- Right Topbar Pills
local topStats = Instance.new("TextLabel")
topStats.Size = UDim2.new(0, 118, 0, 26)
topStats.Position = UDim2.new(1, -284, 0.5, -13)
topStats.BackgroundTransparency = 1
topStats.FontFace = safeFont(Enum.FontWeight.SemiBold)
topStats.TextSize = 11
topStats.TextColor3 = Pal.Sub
topStats.TextXAlignment = Enum.TextXAlignment.Right
topStats.Text = "~ 144 FPS • 40 ms"
topStats.ZIndex = 7
topStats.Parent = topbar
Rt.StatLabels.Top = topStats

local onlinePill = Instance.new("Frame")
onlinePill.Size = UDim2.new(0, 88, 0, 26)
onlinePill.Position = UDim2.new(1, -156, 0.5, -13)
onlinePill.BackgroundColor3 = Color3.fromRGB(12, 36, 24)
onlinePill.BorderSizePixel = 0
onlinePill.ZIndex = 7
onlinePill.Parent = topbar
UI.Corner(onlinePill, 13)
UI.Stroke(onlinePill, Pal.Green, 1, 0.4)

local onlineLbl = Instance.new("TextLabel")
onlineLbl.Size = UDim2.new(1, 0, 1, 0)
onlineLbl.BackgroundTransparency = 1
onlineLbl.FontFace = safeFont(Enum.FontWeight.Bold)
onlineLbl.TextSize = 10
onlineLbl.TextColor3 = Pal.Green
onlineLbl.Text = "● ONLINE"
onlineLbl.ZIndex = 8
onlineLbl.Parent = onlinePill
Rt.StatLabels.Online = onlineLbl

local langBtn = Instance.new("TextButton")
langBtn.Size = UDim2.new(0, 50, 0, 26)
langBtn.Position = UDim2.new(1, -60, 0.5, -13)
langBtn.BackgroundColor3 = Pal.BgCard
langBtn.FontFace = safeFont(Enum.FontWeight.Bold)
langBtn.TextSize = 10
langBtn.TextColor3 = Pal.Text
langBtn.AutoButtonColor = false
langBtn.ZIndex = 7
langBtn.Parent = topbar
UI.Corner(langBtn, 8)
local lStroke = UI.Stroke(langBtn, Pal.Border, 1)
UI.RegTheme(function(th) lStroke.Color = th.Accent:Lerp(Pal.Border, 0.55) end)
UI.RegLocale(function() langBtn.Text = iff(Cfg.Lang == "TH", "TH", "EN") end)
langBtn.MouseButton1Click:Connect(function()
    Cfg.Lang = iff(Cfg.Lang == "EN", "TH", "EN")
    UI.RefreshLocale()
    Act.Notify(iff(Cfg.Lang == "TH", "ภาษา: ไทย", "Language: English"))
end)

-- Window Drag from Topbar
do
    local drag, dStart, sPos
    topbar.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            drag = true; dStart = inp.Position; sPos = winRoot.Position
        end
    end)
    table.insert(Rt.Conns, Svc.UIS.InputChanged:Connect(function(inp)
        if drag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local d = inp.Position - dStart
            local sc = math.max(uiScaleObj.Scale, 0.5)
            winRoot.Position = UDim2.new(sPos.X.Scale, sPos.X.Offset + d.X / sc, sPos.Y.Scale, sPos.Y.Offset + d.Y / sc)
        end
    end))
    table.insert(Rt.Conns, Svc.UIS.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            drag = false
        end
    end))
end

-- ============================================================
-- LEFT SIDEBAR + ANIMATED PROFILE DOCK CARD
-- ============================================================
local leftSide = Instance.new("Frame")
leftSide.Size = UDim2.new(0, 178, 1, -50)
leftSide.Position = UDim2.new(0, 0, 0, 50)
leftSide.BackgroundColor3 = Pal.BgSide
leftSide.BackgroundTransparency = 0.16
leftSide.BorderSizePixel = 0
leftSide.ZIndex = 4
leftSide.Parent = winRoot

local leftDiv = Instance.new("Frame")
leftDiv.Size = UDim2.new(0, 1, 1, 0)
leftDiv.Position = UDim2.new(1, -1, 0, 0)
leftDiv.BackgroundColor3 = Pal.Border
leftDiv.BorderSizePixel = 0
leftDiv.Parent = leftSide

local tabScroll = Instance.new("ScrollingFrame")
tabScroll.Size = UDim2.new(1, -12, 1, -104)
tabScroll.Position = UDim2.new(0, 6, 0, 10)
tabScroll.BackgroundTransparency = 1
tabScroll.BorderSizePixel = 0
tabScroll.ScrollBarThickness = 2
tabScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
tabScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
tabScroll.ZIndex = 5
tabScroll.Parent = leftSide
local tabLayout = Instance.new("UIListLayout")
tabLayout.Padding = UDim.new(0, 6)
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Parent = tabScroll
tabLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    tabScroll.CanvasSize = UDim2.new(0, 0, 0, tabLayout.AbsoluteContentSize.Y + 10)
end)

local profCard = Instance.new("TextButton")
profCard.Size = UDim2.new(1, -16, 0, 58)
profCard.Position = UDim2.new(0, 8, 1, -82)
profCard.BackgroundColor3 = Pal.BgCard
profCard.BackgroundTransparency = 0.08
profCard.BorderSizePixel = 0
profCard.Text = ""
profCard.AutoButtonColor = false
profCard.ZIndex = 5
profCard.Parent = leftSide
UI.Corner(profCard, 11)
local profSt = UI.Stroke(profCard, Pal.Border, 1)

local profRingWrap = Instance.new("Frame")
profRingWrap.Size = UDim2.new(0, 38, 0, 38)
profRingWrap.Position = UDim2.new(0, 8, 0.5, -19)
profRingWrap.BorderSizePixel = 0
profRingWrap.ZIndex = 6
profRingWrap.Parent = profCard
UI.Corner(profRingWrap, 19)
local ringGrad = Instance.new("UIGradient")
ringGrad.Parent = profRingWrap
UI.RegTheme(function(th)
    profRingWrap.BackgroundColor3 = Color3.new(1, 1, 1)
    ringGrad.Color = ColorSequence.new(th.Bright, th.GlowB)
    profSt.Color = th.Accent:Lerp(Pal.Border, 0.65)
end)
task.spawn(function()
    while Rt.Running do
        ringGrad.Rotation = (ringGrad.Rotation + 3) % 360
        task.wait(0.03)
    end
end)

local profImg = Instance.new("ImageLabel")
profImg.Size = UDim2.new(1, -4, 1, -4)
profImg.Position = UDim2.new(0, 2, 0, 2)
profImg.BackgroundColor3 = Pal.BgPanel
profImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(Svc.LP.UserId) .. "&w=100&h=100"
profImg.ZIndex = 7
profImg.Parent = profRingWrap
UI.Corner(profImg, 17)

local profDot = Instance.new("Frame")
profDot.Size = UDim2.new(0, 9, 0, 9)
profDot.Position = UDim2.new(0, 37, 0.5, 10)
profDot.BackgroundColor3 = Pal.Green
profDot.BorderSizePixel = 0
profDot.ZIndex = 8
profDot.Parent = profCard
UI.Corner(profDot, 5)
UI.Stroke(profDot, Pal.BgCard, 1.5)

local profName = Instance.new("TextLabel")
profName.Size = UDim2.new(1, -72, 0, 16)
profName.Position = UDim2.new(0, 52, 0, 8)
profName.BackgroundTransparency = 1
profName.FontFace = safeFont(Enum.FontWeight.Bold)
profName.TextSize = 11
profName.TextColor3 = Pal.Text
profName.TextXAlignment = Enum.TextXAlignment.Left
profName.TextTruncate = Enum.TextTruncate.AtEnd
profName.Text = Svc.LP.DisplayName or Svc.LP.Name
profName.ZIndex = 6
profName.Parent = profCard

local profUp = Instance.new("TextLabel")
profUp.Size = UDim2.new(1, -72, 0, 12)
profUp.Position = UDim2.new(0, 52, 0, 25)
profUp.BackgroundTransparency = 1
profUp.FontFace = safeFont(Enum.FontWeight.Medium)
profUp.TextSize = 10
profUp.TextColor3 = Pal.Sub
profUp.TextXAlignment = Enum.TextXAlignment.Left
profUp.Text = "0m 00s"
profUp.ZIndex = 6
profUp.Parent = profCard
Rt.StatLabels.ProfileTime = profUp

local vipTag = Instance.new("TextLabel")
vipTag.Size = UDim2.new(0, 44, 0, 13)
vipTag.Position = UDim2.new(0, 52, 0, 40)
vipTag.BackgroundTransparency = 0.25
vipTag.FontFace = safeFont(Enum.FontWeight.Bold)
vipTag.TextSize = 8
vipTag.Text = "ULTRA"
vipTag.ZIndex = 6
vipTag.Parent = profCard
UI.Corner(vipTag, 4)
UI.RegTheme(function(th)
    vipTag.BackgroundColor3 = th.Deep
    vipTag.TextColor3 = th.Bright
end)

local footLbl = Instance.new("TextLabel")
footLbl.Size = UDim2.new(1, -16, 0, 16)
footLbl.Position = UDim2.new(0, 10, 1, -19)
footLbl.BackgroundTransparency = 1
footLbl.FontFace = safeFont(Enum.FontWeight.Bold)
footLbl.TextSize = 10
footLbl.TextXAlignment = Enum.TextXAlignment.Left
footLbl.Text = "◆ NongFinland v6.0"
footLbl.ZIndex = 5
footLbl.Parent = leftSide
UI.RegTheme(function(th) footLbl.TextColor3 = th.Bright:Lerp(Pal.Muted, 0.45) end)

-- ============================================================
-- RIGHT TELEMETRY SIDEBAR (Quick Info + Live Stats + Skin Shortcut + Quote)
-- ============================================================
local rightSide = Instance.new("Frame")
rightSide.Size = UDim2.new(0, 214, 1, -50)
rightSide.Position = UDim2.new(1, -214, 0, 50)
rightSide.BackgroundColor3 = Pal.BgSide
rightSide.BackgroundTransparency = 0.16
rightSide.BorderSizePixel = 0
rightSide.ZIndex = 4
rightSide.Parent = winRoot

local rightDiv = Instance.new("Frame")
rightDiv.Size = UDim2.new(0, 1, 1, 0)
rightDiv.BackgroundColor3 = Pal.Border
rightDiv.BorderSizePixel = 0
rightDiv.Parent = rightSide

local rLayout = Instance.new("UIListLayout")
rLayout.Padding = UDim.new(0, 10)
rLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
rLayout.SortOrder = Enum.SortOrder.LayoutOrder
rLayout.Parent = rightSide
UI.Pad(rightSide, 10, 10, 12, 12)

local function mkSideCard(h, order)
    local c = Instance.new("Frame")
    c.Size = UDim2.new(1, 0, 0, h)
    c.BackgroundColor3 = Pal.BgPanel
    c.BackgroundTransparency = 0.08
    c.BorderSizePixel = 0
    c.LayoutOrder = order
    c.ZIndex = 5
    c.Parent = rightSide
    UI.Corner(c, 11)
    UI.Stroke(c, Pal.Border, 1)
    UI.Pad(c, 12, 12, 10, 10)
    return c
end

local function mkStatRow(parent, y, keyI18n, valInit, isBadge)
    local kLbl = Instance.new("TextLabel")
    kLbl.Size = UDim2.new(0.48, 0, 0, 18)
    kLbl.Position = UDim2.new(0, 0, 0, y)
    kLbl.BackgroundTransparency = 1
    kLbl.FontFace = safeFont(Enum.FontWeight.Medium)
    kLbl.TextSize = 11
    kLbl.TextColor3 = Pal.Sub
    kLbl.TextXAlignment = Enum.TextXAlignment.Left
    kLbl.ZIndex = 6
    kLbl.Parent = parent
    UI.RegLocale(function() kLbl.Text = tr(keyI18n) end)

    local vLbl = Instance.new("TextLabel")
    vLbl.Size = iff(isBadge, UDim2.new(0, 74, 0, 18), UDim2.new(0.52, 0, 0, 18))
    vLbl.Position = iff(isBadge, UDim2.new(1, -74, 0, y), UDim2.new(0.48, 0, 0, y))
    vLbl.BackgroundTransparency = iff(isBadge, 0.15, 1)
    vLbl.BackgroundColor3 = Color3.fromRGB(16, 42, 54)
    vLbl.FontFace = safeFont(Enum.FontWeight.Bold)
    vLbl.TextSize = 11
    vLbl.TextColor3 = iff(isBadge, Pal.Cyan, Pal.Text)
    vLbl.TextXAlignment = iff(isBadge, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right)
    vLbl.Text = valInit
    vLbl.ZIndex = 6
    vLbl.Parent = parent
    if isBadge then
        UI.Corner(vLbl, 5)
        UI.Stroke(vLbl, Pal.Cyan, 1, 0.45)
    end
    return vLbl
end

local qCard = mkSideCard(124, 1)
local qHead = Instance.new("TextLabel")
qHead.Size = UDim2.new(1, 0, 0, 18)
qHead.BackgroundTransparency = 1
qHead.FontFace = safeFont(Enum.FontWeight.Bold)
qHead.TextSize = 12
qHead.TextColor3 = Pal.Text
qHead.TextXAlignment = Enum.TextXAlignment.Left
qHead.ZIndex = 6
qHead.Parent = qCard
UI.RegLocale(function() qHead.Text = "ⓘ  " .. tr("quickInfo") end)
mkStatRow(qCard, 25, "gameLbl",   "Saimai Town", false)
Rt.StatLabels.Weapon = mkStatRow(qCard, 48, "weaponLbl", "Fist", false)
Rt.StatLabels.Preset = mkStatRow(qCard, 71, "presetLbl", Cfg.Preset, true)
Rt.StatLabels.Status = mkStatRow(qCard, 94, "statusLbl", "● Standby", false)

local sCard = mkSideCard(124, 2)
local sHead = Instance.new("TextLabel")
sHead.Size = UDim2.new(1, 0, 0, 18)
sHead.BackgroundTransparency = 1
sHead.FontFace = safeFont(Enum.FontWeight.Bold)
sHead.TextSize = 12
sHead.TextColor3 = Pal.Text
sHead.TextXAlignment = Enum.TextXAlignment.Left
sHead.ZIndex = 6
sHead.Parent = sCard
UI.RegLocale(function() sHead.Text = "∿  " .. tr("liveStats") end)
Rt.StatLabels.FPS    = mkStatRow(sCard, 25, "fpsLbl",    "144", false)
Rt.StatLabels.Ping   = mkStatRow(sCard, 48, "pingLbl",   "40 ms", false)
Rt.StatLabels.Uptime = mkStatRow(sCard, 71, "uptimeLbl", "0m 00s", false)
Rt.StatLabels.Nonce  = mkStatRow(sCard, 94, "nonceLbl",  "Waiting", false)
Rt.StatLabels.FPS.TextColor3 = Pal.Green
Rt.StatLabels.Ping.TextColor3 = Pal.Green

local skinQuick = mkSideCard(84, 3)
local sqHead = Instance.new("TextLabel")
sqHead.Size = UDim2.new(1, 0, 0, 16)
sqHead.BackgroundTransparency = 1
sqHead.FontFace = safeFont(Enum.FontWeight.Bold)
sqHead.TextSize = 11
sqHead.TextColor3 = Pal.Text
sqHead.TextXAlignment = Enum.TextXAlignment.Left
sqHead.ZIndex = 6
sqHead.Parent = skinQuick
UI.RegLocale(function() sqHead.Text = "✦  " .. tr("skinsCardLbl") end)
Rt.StatLabels.SkinBat   = mkStatRow(skinQuick, 24, "tabBat",   Act.GetSkinDef("bat", Cfg.SkinBat).name, false)
Rt.StatLabels.SkinKnife = mkStatRow(skinQuick, 46, "tabKnife", Act.GetSkinDef("knife", Cfg.SkinKnife).name, false)

local sqBtn = Instance.new("TextButton")
sqBtn.Size = UDim2.new(1, 0, 1, 0)
sqBtn.BackgroundTransparency = 1
sqBtn.Text = ""
sqBtn.ZIndex = 7
sqBtn.Parent = skinQuick
sqBtn.MouseButton1Click:Connect(function()
    if Act.OpenSkinsModal then Act.OpenSkinsModal("bat") end
end)

local quoteCard = mkSideCard(94, 4)
local qMark = Instance.new("TextLabel")
qMark.Size = UDim2.new(0, 24, 0, 18)
qMark.BackgroundTransparency = 1
qMark.FontFace = safeFont(Enum.FontWeight.Bold)
qMark.TextSize = 18
qMark.Text = "“"
qMark.TextXAlignment = Enum.TextXAlignment.Left
qMark.ZIndex = 6
qMark.Parent = quoteCard
UI.RegTheme(function(th) qMark.TextColor3 = th.Accent end)

local qBody = Instance.new("TextLabel")
qBody.Size = UDim2.new(1, 0, 0, 36)
qBody.Position = UDim2.new(0, 0, 0, 20)
qBody.BackgroundTransparency = 1
qBody.FontFace = safeFont(Enum.FontWeight.Medium)
qBody.TextSize = 11
qBody.TextColor3 = Pal.Sub
qBody.TextXAlignment = Enum.TextXAlignment.Left
qBody.TextWrapped = true
qBody.ZIndex = 6
qBody.Parent = quoteCard
UI.RegLocale(function() qBody.Text = tr("quoteText") end)

local qAuthor = Instance.new("TextLabel")
qAuthor.Size = UDim2.new(1, 0, 0, 16)
qAuthor.Position = UDim2.new(0, 0, 1, -16)
qAuthor.BackgroundTransparency = 1
qAuthor.FontFace = safeFont(Enum.FontWeight.Bold)
qAuthor.TextSize = 11
qAuthor.TextXAlignment = Enum.TextXAlignment.Right
qAuthor.ZIndex = 6
qAuthor.Parent = quoteCard
UI.RegLocale(function() qAuthor.Text = tr("quoteBy") end)
UI.RegTheme(function(th) qAuthor.TextColor3 = th.Bright end)

local centerWrap = Instance.new("Frame")
centerWrap.Size = UDim2.new(1, -(178 + 214), 1, -50)
centerWrap.Position = UDim2.new(0, 178, 0, 50)
centerWrap.BackgroundTransparency = 1
centerWrap.BorderSizePixel = 0
centerWrap.ZIndex = 4
centerWrap.Parent = winRoot

-- ============================================================
-- FLOATING CYBER-GLASS AVATAR ORB (Dual Spinning Neon Rings)
-- ============================================================
local orb = Instance.new("TextButton")
orb.Name = "FloatingOrb"
orb.Size = UDim2.new(0, 58, 0, 58)
orb.Position = UDim2.new(0, 24, 0.5, -29)
orb.BackgroundColor3 = Pal.BgSide
orb.Text = ""
orb.AutoButtonColor = false
orb.Visible = false
orb.ZIndex = 90
orb.Parent = sg
UI.Corner(orb, 29)
local orbStroke = UI.Stroke(orb, Pal.Red, 2.2)
local orbGrad = Instance.new("UIGradient")
orbGrad.Parent = orbStroke
UI.RegTheme(function(th)
    orbStroke.Color = Color3.new(1, 1, 1)
    orbGrad.Color = ColorSequence.new(th.Bright, th.GlowB)
end)
task.spawn(function()
    while Rt.Running do
        orbGrad.Rotation = (orbGrad.Rotation + 4) % 360
        task.wait(0.03)
    end
end)

local orbAvatar = Instance.new("ImageLabel")
orbAvatar.Size = UDim2.new(1, -8, 1, -8)
orbAvatar.Position = UDim2.new(0, 4, 0, 4)
orbAvatar.BackgroundTransparency = 1
orbAvatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(Svc.LP.UserId) .. "&w=100&h=100"
orbAvatar.ZIndex = 91
orbAvatar.Parent = orb
UI.Corner(orbAvatar, 25)

local function setMinimized(state)
    Rt.Minimized = state
    winRoot.Visible = not state
    orb.Visible = state
end

local function setFolded(state)
    Rt.Folded = state
    local targetH = iff(state, 50, iff(Rt.Maximized, BIG_H, BASE_H))
    local targetW = iff(Rt.Maximized, BIG_W, BASE_W)
    leftSide.Visible = not state
    centerWrap.Visible = not state
    rightSide.Visible = not state
    Svc.TS:Create(winRoot, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, targetW, 0, targetH),
    }):Play()
    if state then Act.Notify(tr("foldTip")) end
end

local function toggleZoom()
    if Rt.Folded then setFolded(false) end
    Rt.Maximized = not Rt.Maximized
    Svc.TS:Create(winRoot, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, iff(Rt.Maximized, BIG_W, BASE_W), 0, iff(Rt.Maximized, BIG_H, BASE_H)),
    }):Play()
end

mkTrafficDot(0,  Pal.MacRed,    "×", function() setMinimized(true) end)
mkTrafficDot(20, Pal.MacYellow, "–", function() setFolded(not Rt.Folded) end)
mkTrafficDot(40, Pal.MacGreen,  "+", function() toggleZoom() end)

do
    local dragOrb, orbStart, orbOrigin, moved
    orb.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragOrb = true; moved = false; orbStart = inp.Position; orbOrigin = orb.Position
        end
    end)
    table.insert(Rt.Conns, Svc.UIS.InputChanged:Connect(function(inp)
        if dragOrb and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local d = inp.Position - orbStart
            if d.Magnitude > 5 then moved = true end
            orb.Position = UDim2.new(orbOrigin.X.Scale, orbOrigin.X.Offset + d.X, orbOrigin.Y.Scale, orbOrigin.Y.Offset + d.Y)
        end
    end))
    table.insert(Rt.Conns, Svc.UIS.InputEnded:Connect(function(inp)
        if dragOrb and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
            dragOrb = false
            if not moved then setMinimized(false) end
        end
    end))
end

do
    local grip = Instance.new("TextButton")
    grip.Size = UDim2.new(0, 18, 0, 18)
    grip.Position = UDim2.new(1, -20, 1, -20)
    grip.BackgroundTransparency = 1
    grip.Text = "◢"
    grip.FontFace = safeFont(Enum.FontWeight.Bold)
    grip.TextSize = 11
    grip.TextColor3 = Pal.Muted
    grip.ZIndex = 12
    grip.Parent = winRoot
    local res, rStart, rSize
    grip.InputBegan:Connect(function(inp)
        if not Rt.Folded and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
            res = true; rStart = inp.Position; rSize = winRoot.AbsoluteSize
        end
    end)
    table.insert(Rt.Conns, Svc.UIS.InputChanged:Connect(function(inp)
        if res and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local d = inp.Position - rStart
            local sc = math.max(uiScaleObj.Scale, 0.5)
            winRoot.Size = UDim2.new(0, math.clamp(rSize.X / sc + d.X / sc, 780, 1300), 0, math.clamp(rSize.Y / sc + d.Y / sc, 480, 900))
        end
    end))
    table.insert(Rt.Conns, Svc.UIS.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then res = false end
    end))
end

-- ============================================================
-- 6. PAGE & ANIMATED GLASS WIDGET FACTORIES
-- ============================================================
local function selectTab(id)
    Rt.ActiveTab = id
    for k, t in pairs(Rt.Tabs) do
        local on = (k == id)
        t.page.Visible = on
        t.bar.Visible = on
        Svc.TS:Create(t.btn, TweenInfo.new(0.16), { BackgroundTransparency = iff(on, 0.82, 1) }):Play()
        t.lbl.TextColor3 = iff(on, Pal.Text, Pal.Sub)
        t.ico.TextColor3 = iff(on, Rt.ThemeNow.Bright, Pal.Muted)
    end
end

profCard.MouseButton1Click:Connect(function() selectTab("settings") end)

local function createTab(id, icoTxt, labelKey, descKey, order)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -4, 0, 39)
    btn.BackgroundColor3 = Rt.ThemeNow.Accent
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.LayoutOrder = order
    btn.ZIndex = 6
    btn.Parent = tabScroll
    UI.Corner(btn, 9)
    UI.RegTheme(function(th) btn.BackgroundColor3 = th.Accent end)

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(0, 3.5, 0, 22)
    bar.Position = UDim2.new(0, 0, 0.5, -11)
    bar.BorderSizePixel = 0
    bar.Visible = false
    bar.ZIndex = 7
    bar.Parent = btn
    UI.Corner(bar, 2)
    UI.RegTheme(function(th) bar.BackgroundColor3 = th.Bright end)

    local ico = Instance.new("TextLabel")
    ico.Size = UDim2.new(0, 26, 1, 0)
    ico.Position = UDim2.new(0, 8, 0, 0)
    ico.BackgroundTransparency = 1
    ico.FontFace = safeFont(Enum.FontWeight.Bold)
    ico.TextSize = 13
    ico.TextColor3 = Pal.Muted
    ico.Text = icoTxt
    ico.ZIndex = 7
    ico.Parent = btn

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -40, 1, 0)
    lbl.Position = UDim2.new(0, 36, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.FontFace = safeFont(Enum.FontWeight.SemiBold)
    lbl.TextSize = 12
    lbl.TextColor3 = Pal.Sub
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.ZIndex = 7
    lbl.Parent = btn
    UI.RegLocale(function() lbl.Text = tr(labelKey) end)

    local page = Instance.new("ScrollingFrame")
    page.Name = "Page_" .. id
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 4
    page.ScrollBarImageColor3 = Pal.Border
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.Visible = false
    page.ZIndex = 5
    page.Parent = centerWrap

    local pLayout = Instance.new("UIListLayout")
    pLayout.Padding = UDim.new(0, 8)
    pLayout.SortOrder = Enum.SortOrder.LayoutOrder
    pLayout.Parent = page
    UI.Pad(page, 14, 14, 12, 18)
    pLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        page.CanvasSize = UDim2.new(0, 0, 0, pLayout.AbsoluteContentSize.Y + 26)
    end)

    -- Ultra Shimmer Welcome Banner on Main Bat Page
    if id == "bat" then
        local ban = Instance.new("Frame")
        ban.Size = UDim2.new(1, -6, 0, 84)
        ban.BackgroundColor3 = Pal.BgCard
        ban.BackgroundTransparency = 0.08
        ban.BorderSizePixel = 0
        ban.ClipsDescendants = true
        ban.LayoutOrder = 1
        ban.ZIndex = 6
        ban.Parent = page
        UI.Corner(ban, 12)
        local bStroke = UI.Stroke(ban, Pal.Border, 1.3)
        UI.RegTheme(function(th) bStroke.Color = th.Accent:Lerp(Pal.Border, 0.35) end)

        local bGrad = Instance.new("UIGradient")
        bGrad.Rotation = 18
        bGrad.Parent = ban
        UI.RegTheme(function(th)
            bGrad.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, th.Deep:Lerp(Pal.BgCard, 0.35)),
                ColorSequenceKeypoint.new(0.55, Pal.BgCard),
                ColorSequenceKeypoint.new(1, th.GlowB:Lerp(Pal.BgCard, 0.72)),
            })
        end)

        -- Animated shimmer beam sweeping diagonally across the banner
        local beam = Instance.new("Frame")
        beam.Size = UDim2.new(0, 120, 2, 0)
        beam.Position = UDim2.new(-0.3, 0, -0.5, 0)
        beam.Rotation = 25
        beam.BackgroundColor3 = Color3.new(1, 1, 1)
        beam.BackgroundTransparency = 0.93
        beam.BorderSizePixel = 0
        beam.ZIndex = 7
        beam.Parent = ban
        task.spawn(function()
            while Rt.Running do
                beam.Position = UDim2.new(-0.35, 0, -0.5, 0)
                local t = Svc.TS:Create(beam, TweenInfo.new(2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
                    Position = UDim2.new(1.25, 0, -0.5, 0),
                })
                t:Play()
                t.Completed:Wait()
                task.wait(2.2)
            end
        end)

        local lg = Instance.new("Frame")
        lg.Size = UDim2.new(0, 44, 0, 44)
        lg.Position = UDim2.new(0, 16, 0.5, -22)
        lg.BorderSizePixel = 0
        lg.ZIndex = 8
        lg.Parent = ban
        UI.Corner(lg, 11)
        local lgG = Instance.new("UIGradient"); lgG.Rotation = 45; lgG.Parent = lg
        UI.RegTheme(function(th)
            lg.BackgroundColor3 = Color3.new(1, 1, 1)
            lgG.Color = ColorSequence.new(th.Bright, th.Accent)
        end)

        local lgt = Instance.new("TextLabel")
        lgt.Size = UDim2.new(1, 0, 1, 0)
        lgt.BackgroundTransparency = 1
        lgt.FontFace = safeFont(Enum.FontWeight.Bold)
        lgt.TextSize = 17
        lgt.TextColor3 = Color3.new(1, 1, 1)
        lgt.Text = "NF"
        lgt.ZIndex = 9
        lgt.Parent = lg

        local h1 = Instance.new("TextLabel")
        h1.Size = UDim2.new(0, 220, 0, 22)
        h1.Position = UDim2.new(0, 72, 0, 18)
        h1.BackgroundTransparency = 1
        h1.FontFace = safeFont(Enum.FontWeight.Bold)
        h1.TextSize = 16
        h1.TextColor3 = Pal.Text
        h1.TextXAlignment = Enum.TextXAlignment.Left
        h1.Text = "NongFinland Hub Ultra"
        h1.ZIndex = 8
        h1.Parent = ban

        local h2 = Instance.new("TextLabel")
        h2.Size = UDim2.new(0, 230, 0, 15)
        h2.Position = UDim2.new(0, 72, 0, 42)
        h2.BackgroundTransparency = 1
        h2.FontFace = safeFont(Enum.FontWeight.SemiBold)
        h2.TextSize = 10
        h2.TextXAlignment = Enum.TextXAlignment.Left
        h2.ZIndex = 8
        h2.Parent = ban
        UI.RegLocale(function() h2.Text = tr("bannerSub") end)
        UI.RegTheme(function(th) h2.TextColor3 = th.Bright end)

        local rBox = Instance.new("Frame")
        rBox.Size = UDim2.new(0, 212, 0, 56)
        rBox.Position = UDim2.new(1, -224, 0.5, -28)
        rBox.BackgroundColor3 = Pal.BgPanel
        rBox.BackgroundTransparency = 0.18
        rBox.BorderSizePixel = 0
        rBox.ZIndex = 8
        rBox.Parent = ban
        UI.Corner(rBox, 9)
        UI.Stroke(rBox, Pal.Border, 1)

        local r1 = Instance.new("TextLabel")
        r1.Size = UDim2.new(1, -18, 0, 16)
        r1.Position = UDim2.new(0, 10, 0, 8)
        r1.BackgroundTransparency = 1
        r1.FontFace = safeFont(Enum.FontWeight.Bold)
        r1.TextSize = 11
        r1.TextColor3 = Pal.Text
        r1.TextXAlignment = Enum.TextXAlignment.Left
        r1.ZIndex = 9
        r1.Parent = rBox
        UI.RegLocale(function() r1.Text = "🛡  " .. tr("readyTitle") end)

        local r2 = Instance.new("TextLabel")
        r2.Size = UDim2.new(1, -18, 0, 24)
        r2.Position = UDim2.new(0, 10, 0, 25)
        r2.BackgroundTransparency = 1
        r2.FontFace = safeFont(Enum.FontWeight.Regular)
        r2.TextSize = 9
        r2.TextColor3 = Pal.Sub
        r2.TextXAlignment = Enum.TextXAlignment.Left
        r2.TextWrapped = true
        r2.ZIndex = 9
        r2.Parent = rBox
        UI.RegLocale(function() r2.Text = tr("readyDesc") end)
    end

    -- Hero Card
    local hero = Instance.new("Frame")
    hero.Size = UDim2.new(1, -6, 0, 58)
    hero.BackgroundColor3 = Pal.BgPanel
    hero.BackgroundTransparency = 0.08
    hero.BorderSizePixel = 0
    hero.LayoutOrder = 2
    hero.ZIndex = 6
    hero.Parent = page
    UI.Corner(hero, 11)
    UI.Stroke(hero, Pal.Border, 1)

    local hBar = Instance.new("Frame")
    hBar.Size = UDim2.new(0, 4, 0, 30)
    hBar.Position = UDim2.new(0, 0, 0.5, -15)
    hBar.BorderSizePixel = 0
    hBar.ZIndex = 7
    hBar.Parent = hero
    UI.Corner(hBar, 2)
    UI.RegTheme(function(th) hBar.BackgroundColor3 = th.Bright end)

    local hIco = Instance.new("Frame")
    hIco.Size = UDim2.new(0, 34, 0, 34)
    hIco.Position = UDim2.new(0, 14, 0.5, -17)
    hIco.BackgroundColor3 = Pal.BgCard
    hIco.BorderSizePixel = 0
    hIco.ZIndex = 7
    hIco.Parent = hero
    UI.Corner(hIco, 9)
    local hIcoSt = UI.Stroke(hIco, Pal.Border, 1)
    UI.RegTheme(function(th) hIcoSt.Color = th.Accent:Lerp(Pal.Border, 0.45) end)

    local hIcoTxt = Instance.new("TextLabel")
    hIcoTxt.Size = UDim2.new(1, 0, 1, 0)
    hIcoTxt.BackgroundTransparency = 1
    hIcoTxt.FontFace = safeFont(Enum.FontWeight.Bold)
    hIcoTxt.TextSize = 15
    hIcoTxt.Text = icoTxt
    hIcoTxt.ZIndex = 8
    hIcoTxt.Parent = hIco
    UI.RegTheme(function(th) hIcoTxt.TextColor3 = th.Bright end)

    local hTit = Instance.new("TextLabel")
    hTit.Size = UDim2.new(1, -120, 0, 18)
    hTit.Position = UDim2.new(0, 58, 0, 10)
    hTit.BackgroundTransparency = 1
    hTit.FontFace = safeFont(Enum.FontWeight.Bold)
    hTit.TextSize = 13
    hTit.TextColor3 = Pal.Text
    hTit.TextXAlignment = Enum.TextXAlignment.Left
    hTit.ZIndex = 7
    hTit.Parent = hero
    UI.RegLocale(function() hTit.Text = tr(labelKey) end)

    local hSub = Instance.new("TextLabel")
    hSub.Size = UDim2.new(1, -120, 0, 14)
    hSub.Position = UDim2.new(0, 58, 0, 31)
    hSub.BackgroundTransparency = 1
    hSub.FontFace = safeFont(Enum.FontWeight.Regular)
    hSub.TextSize = 10
    hSub.TextColor3 = Pal.Sub
    hSub.TextXAlignment = Enum.TextXAlignment.Left
    hSub.ZIndex = 7
    hSub.Parent = hero
    UI.RegLocale(function() hSub.Text = tr(descKey) end)

    local hLine = Instance.new("Frame")
    hLine.Size = UDim2.new(0, 48, 0, 2)
    hLine.Position = UDim2.new(1, -60, 0.5, -1)
    hLine.BorderSizePixel = 0
    hLine.ZIndex = 7
    hLine.Parent = hero
    UI.RegTheme(function(th) hLine.BackgroundColor3 = th.Accent end)

    Rt.Tabs[id] = { btn = btn, bar = bar, ico = ico, lbl = lbl, page = page }
    btn.MouseButton1Click:Connect(function() selectTab(id) end)
    return page
end

function UI.AddSection(page, titleEN, titleTH, order)
    local sec = Instance.new("Frame")
    sec.Size = UDim2.new(1, -6, 0, 32)
    sec.BackgroundColor3 = Pal.BgCard
    sec.BorderSizePixel = 0
    sec.LayoutOrder = order or 3
    sec.ZIndex = 6
    sec.Parent = page
    UI.Corner(sec, 8)
    local sGrad = Instance.new("UIGradient")
    sGrad.Parent = sec
    UI.RegTheme(function(th) sGrad.Color = ColorSequence.new(th.Deep:Lerp(Pal.BgPanel, 0.52), Pal.BgPanel) end)

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(0, 3.5, 0, 16)
    bar.Position = UDim2.new(0, 8, 0.5, -8)
    bar.BorderSizePixel = 0
    bar.ZIndex = 7
    bar.Parent = sec
    UI.Corner(bar, 2)
    UI.RegTheme(function(th) bar.BackgroundColor3 = th.Bright end)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -30, 1, 0)
    lbl.Position = UDim2.new(0, 19, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.FontFace = safeFont(Enum.FontWeight.Bold)
    lbl.TextSize = 12
    lbl.TextColor3 = Pal.Text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 7
    lbl.Parent = sec
    UI.RegLocale(function() lbl.Text = iff(Cfg.Lang == "TH", titleTH, titleEN) end)
    return sec
end

local function mkBaseRow(page, h, order, tEN, tTH, dEN, dTH)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, -6, 0, h)
    row.BackgroundColor3 = Pal.BgCard
    row.BackgroundTransparency = 0.08
    row.BorderSizePixel = 0
    row.Text = ""
    row.AutoButtonColor = false
    row.LayoutOrder = order or 10
    row.ZIndex = 6
    row.Parent = page
    UI.Corner(row, 10)
    local rSt = UI.Stroke(row, Pal.Border, 1)

    row.MouseEnter:Connect(function()
        Svc.TS:Create(row, TweenInfo.new(0.14), { BackgroundColor3 = Pal.BgCardHov }):Play()
        rSt.Color = Rt.ThemeNow.Accent:Lerp(Pal.Border, 0.45)
    end)
    row.MouseLeave:Connect(function()
        Svc.TS:Create(row, TweenInfo.new(0.14), { BackgroundColor3 = Pal.BgCard }):Play()
        rSt.Color = Pal.Border
    end)

    local box = Instance.new("Frame")
    box.Size = UDim2.new(0, 28, 0, 28)
    box.Position = UDim2.new(0, 12, 0.5, -14)
    box.BackgroundColor3 = Pal.BgPanel
    box.BorderSizePixel = 0
    box.ZIndex = 7
    box.Parent = row
    UI.Corner(box, 8)
    local bStroke = UI.Stroke(box, Pal.Border, 1)
    UI.RegTheme(function(th) bStroke.Color = th.Accent:Lerp(Pal.Border, 0.5) end)

    local sym = Instance.new("TextLabel")
    sym.Size = UDim2.new(1, 0, 1, 0)
    sym.BackgroundTransparency = 1
    sym.FontFace = safeFont(Enum.FontWeight.Bold)
    sym.TextSize = 12
    sym.Text = "◇"
    sym.ZIndex = 8
    sym.Parent = box
    UI.RegTheme(function(th) sym.TextColor3 = th.Bright end)

    local tl = Instance.new("TextLabel")
    tl.Size = UDim2.new(1, -132, 0, 16)
    tl.Position = UDim2.new(0, 50, 0, iff(dEN ~= "", 9, 17))
    tl.BackgroundTransparency = 1
    tl.FontFace = safeFont(Enum.FontWeight.Bold)
    tl.TextSize = 12
    tl.TextColor3 = Pal.Text
    tl.TextXAlignment = Enum.TextXAlignment.Left
    tl.ZIndex = 7
    tl.Parent = row
    UI.RegLocale(function() tl.Text = iff(Cfg.Lang == "TH", tTH, tEN) end)

    if dEN ~= "" then
        local dl = Instance.new("TextLabel")
        dl.Size = UDim2.new(1, -132, 0, 13)
        dl.Position = UDim2.new(0, 50, 0, 27)
        dl.BackgroundTransparency = 1
        dl.FontFace = safeFont(Enum.FontWeight.Regular)
        dl.TextSize = 10
        dl.TextColor3 = Pal.Sub
        dl.TextXAlignment = Enum.TextXAlignment.Left
        dl.TextTruncate = Enum.TextTruncate.AtEnd
        dl.ZIndex = 7
        dl.Parent = row
        UI.RegLocale(function() dl.Text = iff(Cfg.Lang == "TH", dTH, dEN) end)
    end

    table.insert(Rt.SearchRows, { obj = row, keys = tEN .. " " .. tTH .. " " .. dEN .. " " .. dTH })
    return row
end

function UI.AddToggle(page, cfgKey, tEN, tTH, dEN, dTH, order, cb)
    local row = mkBaseRow(page, 50, order, tEN, tTH, dEN, dTH)

    local track = Instance.new("Frame")
    track.Size = UDim2.new(0, 42, 0, 22)
    track.Position = UDim2.new(1, -56, 0.5, -11)
    track.BackgroundColor3 = Pal.BgPanel
    track.BorderSizePixel = 0
    track.ZIndex = 7
    track.Parent = row
    UI.Corner(track, 11)
    local trSt = UI.Stroke(track, Pal.Border, 1)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = UDim2.new(0, 3, 0.5, -8)
    knob.BackgroundColor3 = Pal.Text
    knob.BorderSizePixel = 0
    knob.ZIndex = 8
    knob.Parent = track
    UI.Corner(knob, 8)

    local function render(anim)
        local on = Cfg[cfgKey] == true
        local tCol = iff(on, Rt.ThemeNow.Accent, Pal.BgPanel)
        local kPos = iff(on, UDim2.new(1, -19, 0.5, -8), UDim2.new(0, 3, 0.5, -8))
        trSt.Color = iff(on, Rt.ThemeNow.Bright, Pal.Border)
        if anim then
            Svc.TS:Create(track, TweenInfo.new(0.16), { BackgroundColor3 = tCol }):Play()
            Svc.TS:Create(knob,  TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = kPos }):Play()
        else
            track.BackgroundColor3 = tCol
            knob.Position = kPos
        end
    end
    render(false)
    UI.RegTheme(function() render(false) end)

    Rt.ToggleSetters[cfgKey] = function(val, skipCb)
        Cfg[cfgKey] = val and true or false
        render(true)
        if not skipCb and cb then pcall(cb, Cfg[cfgKey]) end
    end

    row.MouseButton1Click:Connect(function()
        Cfg[cfgKey] = not Cfg[cfgKey]
        render(true)
        if cb then pcall(cb, Cfg[cfgKey]) end
    end)
    return row
end

function UI.AddSlider(page, cfgKey, tEN, tTH, minV, maxV, step, suffix, order, cb)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -6, 0, 62)
    row.BackgroundColor3 = Pal.BgCard
    row.BackgroundTransparency = 0.08
    row.BorderSizePixel = 0
    row.LayoutOrder = order or 10
    row.ZIndex = 6
    row.Parent = page
    UI.Corner(row, 10)
    UI.Stroke(row, Pal.Border, 1)

    local tl = Instance.new("TextLabel")
    tl.Size = UDim2.new(1, -110, 0, 16)
    tl.Position = UDim2.new(0, 14, 0, 10)
    tl.BackgroundTransparency = 1
    tl.FontFace = safeFont(Enum.FontWeight.Bold)
    tl.TextSize = 12
    tl.TextColor3 = Pal.Text
    tl.TextXAlignment = Enum.TextXAlignment.Left
    tl.ZIndex = 7
    tl.Parent = row
    UI.RegLocale(function() tl.Text = iff(Cfg.Lang == "TH", tTH, tEN) end)

    local badge = Instance.new("TextLabel")
    badge.Size = UDim2.new(0, 58, 0, 20)
    badge.Position = UDim2.new(1, -70, 0, 8)
    badge.BackgroundColor3 = Pal.BgPanel
    badge.FontFace = safeFont(Enum.FontWeight.Bold)
    badge.TextSize = 11
    badge.TextColor3 = Pal.Text
    badge.ZIndex = 7
    badge.Parent = row
    UI.Corner(badge, 6)
    local bSt = UI.Stroke(badge, Pal.Border, 1)
    UI.RegTheme(function(th) bSt.Color = th.Accent:Lerp(Pal.Border, 0.55) end)

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -28, 0, 5)
    track.Position = UDim2.new(0, 14, 0, 42)
    track.BackgroundColor3 = Pal.BgPanel
    track.BorderSizePixel = 0
    track.ZIndex = 7
    track.Parent = row
    UI.Corner(track, 3)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0.5, 0, 1, 0)
    fill.BorderSizePixel = 0
    fill.ZIndex = 8
    fill.Parent = track
    UI.Corner(fill, 3)
    local fGrad = Instance.new("UIGradient"); fGrad.Parent = fill
    UI.RegTheme(function(th)
        fill.BackgroundColor3 = Color3.new(1, 1, 1)
        fGrad.Color = ColorSequence.new(th.Deep, th.Bright)
    end)

    local thumb = Instance.new("Frame")
    thumb.Size = UDim2.new(0, 15, 0, 15)
    thumb.AnchorPoint = Vector2.new(0.5, 0.5)
    thumb.BackgroundColor3 = Pal.Text
    thumb.BorderSizePixel = 0
    thumb.ZIndex = 9
    thumb.Parent = track
    UI.Corner(thumb, 8)
    local thSt = UI.Stroke(thumb, Pal.Border, 2)
    UI.RegTheme(function(th) thSt.Color = th.Accent end)

    local function fmtVal(v)
        if step and step < 1 then return string.format("%.1f", v) .. (suffix or "") end
        return tostring(math.floor(v + 0.5)) .. (suffix or "")
    end

    local function setVal(v, skipCb)
        if step and step > 0 then v = math.floor(v / step + 0.5) * step end
        v = math.clamp(v, minV, maxV)
        Cfg[cfgKey] = v
        local frac = (v - minV) / math.max(maxV - minV, 0.0001)
        fill.Size = UDim2.new(frac, 0, 1, 0)
        thumb.Position = UDim2.new(frac, 0, 0.5, 0)
        badge.Text = fmtVal(v)
        if not skipCb and cb then pcall(cb, v) end
    end
    setVal(Cfg[cfgKey] or minV, true)
    Rt.SliderSetters[cfgKey] = setVal

    local hit = Instance.new("TextButton")
    hit.Size = UDim2.new(1, 0, 0, 28)
    hit.Position = UDim2.new(0, 0, 0, 30)
    hit.BackgroundTransparency = 1
    hit.Text = ""
    hit.AutoButtonColor = false
    hit.ZIndex = 10
    hit.Parent = row

    local sliding = false
    local function upd(inp)
        local rel = math.clamp((inp.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        setVal(minV + (maxV - minV) * rel, false)
    end
    hit.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            sliding = true; upd(inp)
        end
    end)
    table.insert(Rt.Conns, Svc.UIS.InputChanged:Connect(function(inp)
        if sliding and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            upd(inp)
        end
    end))
    table.insert(Rt.Conns, Svc.UIS.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            sliding = false
        end
    end))

    table.insert(Rt.SearchRows, { obj = row, keys = tEN .. " " .. tTH })
    return row
end

function UI.AddLinkRow(page, tEN, tTH, dEN, dTH, order, cb)
    local row = mkBaseRow(page, 50, order, tEN, tTH, dEN, dTH)
    local arr = Instance.new("TextLabel")
    arr.Size = UDim2.new(0, 24, 1, 0)
    arr.Position = UDim2.new(1, -34, 0, 0)
    arr.BackgroundTransparency = 1
    arr.FontFace = safeFont(Enum.FontWeight.Bold)
    arr.TextSize = 16
    arr.Text = "→"
    arr.ZIndex = 7
    arr.Parent = row
    UI.RegTheme(function(th) arr.TextColor3 = th.Bright end)
    row.MouseButton1Click:Connect(function() if cb then pcall(cb, row) end end)
    return row
end

-- ============================================================
-- 7. WEAPON SKINS & VFX VAULT MODAL
-- ============================================================
local modalBackdrop = Instance.new("TextButton")
modalBackdrop.Name = "ModalBackdrop"
modalBackdrop.Size = UDim2.new(1, 0, 1, 0)
modalBackdrop.BackgroundColor3 = Color3.new(0, 0, 0)
modalBackdrop.BackgroundTransparency = 0.36
modalBackdrop.Text = ""
modalBackdrop.AutoButtonColor = false
modalBackdrop.Visible = false
modalBackdrop.ZIndex = 45
modalBackdrop.Parent = winRoot

local function buildSkinsModal()
    local sm = Instance.new("Frame")
    sm.Name = "WeaponSkinsModal"
    sm.Size = UDim2.new(0, 642, 0, 448)
    sm.AnchorPoint = Vector2.new(0.5, 0.5)
    sm.Position = UDim2.new(0.5, 0, 0.5, 6)
    sm.BackgroundColor3 = Pal.BgSide
    sm.BackgroundTransparency = 0.04
    sm.BorderSizePixel = 0
    sm.ZIndex = 46
    sm.Parent = modalBackdrop
    UI.Corner(sm, 14)
    local smSt = UI.Stroke(sm, Pal.Border, 1.5)

    local smHead = Instance.new("Frame")
    smHead.Size = UDim2.new(1, 0, 0, 46)
    smHead.BackgroundTransparency = 1
    smHead.ZIndex = 47
    smHead.Parent = sm

    local smTitle = Instance.new("TextLabel")
    smTitle.Size = UDim2.new(1, -70, 1, 0)
    smTitle.Position = UDim2.new(0, 18, 0, 0)
    smTitle.BackgroundTransparency = 1
    smTitle.FontFace = safeFont(Enum.FontWeight.Bold)
    smTitle.TextSize = 14
    smTitle.TextColor3 = Pal.Text
    smTitle.TextXAlignment = Enum.TextXAlignment.Left
    smTitle.ZIndex = 48
    smTitle.Parent = smHead
    UI.RegLocale(function() smTitle.Text = "✦  " .. tr("skinModal") end)

    local smClose = Instance.new("TextButton")
    smClose.Size = UDim2.new(0, 28, 0, 28)
    smClose.Position = UDim2.new(1, -40, 0.5, -14)
    smClose.BackgroundColor3 = Pal.BgCard
    smClose.FontFace = safeFont(Enum.FontWeight.Bold)
    smClose.TextSize = 13
    smClose.TextColor3 = Pal.Sub
    smClose.Text = "×"
    smClose.AutoButtonColor = false
    smClose.ZIndex = 48
    smClose.Parent = smHead
    UI.Corner(smClose, 7)
    UI.Stroke(smClose, Pal.Border, 1)

    local smDiv = Instance.new("Frame")
    smDiv.Size = UDim2.new(1, 0, 0, 1)
    smDiv.Position = UDim2.new(0, 0, 0, 46)
    smDiv.BackgroundColor3 = Pal.Border
    smDiv.BorderSizePixel = 0
    smDiv.ZIndex = 47
    smDiv.Parent = sm

    local tabBat = Instance.new("TextButton")
    tabBat.Size = UDim2.new(0.5, -20, 0, 34)
    tabBat.Position = UDim2.new(0, 14, 0, 56)
    tabBat.FontFace = safeFont(Enum.FontWeight.Bold)
    tabBat.TextSize = 12
    tabBat.AutoButtonColor = false
    tabBat.ZIndex = 48
    tabBat.Parent = sm
    UI.Corner(tabBat, 8)
    local tabBatSt = UI.Stroke(tabBat, Pal.Border, 1)

    local tabKnife = Instance.new("TextButton")
    tabKnife.Size = UDim2.new(0.5, -20, 0, 34)
    tabKnife.Position = UDim2.new(0.5, 6, 0, 56)
    tabKnife.FontFace = safeFont(Enum.FontWeight.Bold)
    tabKnife.TextSize = 12
    tabKnife.AutoButtonColor = false
    tabKnife.ZIndex = 48
    tabKnife.Parent = sm
    UI.Corner(tabKnife, 8)
    local tabKnifeSt = UI.Stroke(tabKnife, Pal.Border, 1)

    UI.RegLocale(function()
        tabBat.Text = tr("tabBat")
        tabKnife.Text = tr("tabKnife")
    end)

    local listScroll = Instance.new("ScrollingFrame")
    listScroll.Size = UDim2.new(0, 236, 1, -114)
    listScroll.Position = UDim2.new(0, 14, 0, 100)
    listScroll.BackgroundColor3 = Pal.BgWin
    listScroll.BorderSizePixel = 0
    listScroll.ScrollBarThickness = 3
    listScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    listScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    listScroll.ZIndex = 47
    listScroll.Parent = sm
    UI.Corner(listScroll, 10)
    UI.Stroke(listScroll, Pal.Border, 1)
    UI.Pad(listScroll, 8, 8, 8, 8)
    local lLayout = Instance.new("UIListLayout")
    lLayout.Padding = UDim.new(0, 7)
    lLayout.SortOrder = Enum.SortOrder.LayoutOrder
    lLayout.Parent = listScroll
    lLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        listScroll.CanvasSize = UDim2.new(0, 0, 0, lLayout.AbsoluteContentSize.Y + 14)
    end)

    local rightPanel = Instance.new("Frame")
    rightPanel.Size = UDim2.new(1, -276, 1, -114)
    rightPanel.Position = UDim2.new(0, 262, 0, 100)
    rightPanel.BackgroundTransparency = 1
    rightPanel.ZIndex = 47
    rightPanel.Parent = sm

    local vpBox = Instance.new("Frame")
    vpBox.Size = UDim2.new(1, 0, 0, 198)
    vpBox.BackgroundColor3 = Pal.BgWin
    vpBox.BorderSizePixel = 0
    vpBox.ZIndex = 48
    vpBox.Parent = rightPanel
    UI.Corner(vpBox, 10)
    local vpStroke = UI.Stroke(vpBox, Pal.Cyan, 1.5)

    local vp = Instance.new("ViewportFrame")
    vp.Size = UDim2.new(1, -4, 1, -4)
    vp.Position = UDim2.new(0, 2, 0, 2)
    vp.BackgroundTransparency = 1
    vp.Ambient = Color3.fromRGB(195, 190, 210)
    vp.LightColor = Color3.fromRGB(255, 250, 245)
    vp.LightDirection = Vector3.new(-0.5, -0.8, -0.9)
    vp.ZIndex = 49
    vp.Parent = vpBox

    local vpCam = Instance.new("Camera")
    vpCam.FieldOfView = 30
    vpCam.Parent = vp
    vp.CurrentCamera = vpCam

    local vpHint = Instance.new("TextLabel")
    vpHint.Size = UDim2.new(0, 130, 0, 18)
    vpHint.Position = UDim2.new(1, -138, 0, 8)
    vpHint.BackgroundColor3 = Pal.BgPanel
    vpHint.BackgroundTransparency = 0.25
    vpHint.FontFace = safeFont(Enum.FontWeight.SemiBold)
    vpHint.TextSize = 9
    vpHint.TextColor3 = Pal.Sub
    vpHint.Text = "Drag 3D • 360° Preview"
    vpHint.ZIndex = 50
    vpHint.Parent = vpBox
    UI.Corner(vpHint, 5)

    local pTitle = Instance.new("TextLabel")
    pTitle.Size = UDim2.new(1, 0, 0, 22)
    pTitle.Position = UDim2.new(0, 0, 0, 206)
    pTitle.BackgroundTransparency = 1
    pTitle.FontFace = safeFont(Enum.FontWeight.Bold)
    pTitle.TextSize = 14
    pTitle.TextXAlignment = Enum.TextXAlignment.Left
    pTitle.ZIndex = 48
    pTitle.Parent = rightPanel

    local pDesc = Instance.new("TextLabel")
    pDesc.Size = UDim2.new(1, 0, 0, 34)
    pDesc.Position = UDim2.new(0, 0, 0, 229)
    pDesc.BackgroundTransparency = 1
    pDesc.FontFace = safeFont(Enum.FontWeight.Regular)
    pDesc.TextSize = 11
    pDesc.TextColor3 = Pal.Sub
    pDesc.TextXAlignment = Enum.TextXAlignment.Left
    pDesc.TextWrapped = true
    pDesc.ZIndex = 48
    pDesc.Parent = rightPanel

    local pNote = Instance.new("TextLabel")
    pNote.Size = UDim2.new(1, 0, 0, 16)
    pNote.Position = UDim2.new(0, 0, 0, 268)
    pNote.BackgroundTransparency = 1
    pNote.FontFace = safeFont(Enum.FontWeight.Medium)
    pNote.TextSize = 10
    pNote.TextColor3 = Pal.Muted
    pNote.TextXAlignment = Enum.TextXAlignment.Left
    pNote.ZIndex = 48
    pNote.Parent = rightPanel
    UI.RegLocale(function() pNote.Text = tr("skinNote") end)

    local btnTestFx = Instance.new("TextButton")
    btnTestFx.Size = UDim2.new(0.42, -5, 0, 40)
    btnTestFx.Position = UDim2.new(0, 0, 1, -40)
    btnTestFx.BackgroundColor3 = Pal.BgCard
    btnTestFx.FontFace = safeFont(Enum.FontWeight.Bold)
    btnTestFx.TextSize = 12
    btnTestFx.TextColor3 = Pal.Text
    btnTestFx.AutoButtonColor = false
    btnTestFx.ZIndex = 49
    btnTestFx.Parent = rightPanel
    UI.Corner(btnTestFx, 9)
    UI.Stroke(btnTestFx, Pal.Border, 1)

    local btnEquip = Instance.new("TextButton")
    btnEquip.Size = UDim2.new(0.58, -5, 0, 40)
    btnEquip.Position = UDim2.new(0.42, 5, 1, -40)
    btnEquip.FontFace = safeFont(Enum.FontWeight.Bold)
    btnEquip.TextSize = 12
    btnEquip.TextColor3 = Color3.new(1, 1, 1)
    btnEquip.AutoButtonColor = false
    btnEquip.ZIndex = 49
    btnEquip.Parent = rightPanel
    UI.Corner(btnEquip, 9)

    local vpState = { model = nil, baseCf = CFrame.identity, yaw = 0 }

    local function showPreview(weapon, skinDef)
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
        smSt.Color = skinDef.accent:Lerp(Pal.Border, 0.45)
        pTitle.Text = skinDef.name .. " (" .. skinDef.rarity .. ")"
        pTitle.TextColor3 = skinDef.accent
        pDesc.Text = iff(Cfg.Lang == "TH", skinDef.descTH, skinDef.descEN)
        btnTestFx.Text = tr("testFx")

        local activeId = iff(weapon == "bat", Cfg.SkinBat, Cfg.SkinKnife)
        local isEq = (activeId == skinDef.id)
        btnEquip.Text = iff(isEq, tr("equipped"), tr("equip"))
        btnEquip.BackgroundColor3 = iff(isEq, skinDef.accent, Pal.BgCardHov)
    end

    local function rebuildSkinList()
        for _, c in ipairs(listScroll:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        local w = Rt.ActiveSkinTab
        local isBat = (w == "bat")
        tabBat.BackgroundColor3 = iff(isBat, Rt.ThemeNow.Deep:Lerp(Pal.BgCard, 0.4), Pal.BgWin)
        tabBat.TextColor3 = iff(isBat, Pal.Text, Pal.Sub)
        tabBatSt.Color = iff(isBat, Rt.ThemeNow.Accent, Pal.Border)
        tabKnife.BackgroundColor3 = iff(not isBat, Rt.ThemeNow.Deep:Lerp(Pal.BgCard, 0.4), Pal.BgWin)
        tabKnife.TextColor3 = iff(not isBat, Pal.Text, Pal.Sub)
        tabKnifeSt.Color = iff(not isBat, Rt.ThemeNow.Accent, Pal.Border)

        local selId = Rt.SelectedSkin[w] or "default"
        local activeId = iff(w == "bat", Cfg.SkinBat, Cfg.SkinKnife)
        local selDef = Act.GetSkinDef(w, selId)

        for idx, item in ipairs(SkinCatalog[w] or {}) do
            local isSel = (item.id == selDef.id)
            local isAct = (item.id == activeId)

            local row = Instance.new("TextButton")
            row.Size = UDim2.new(1, 0, 0, 52)
            row.BackgroundColor3 = iff(isSel, item.accent:Lerp(Pal.BgCard, 0.78), Pal.BgCard)
            row.Text = ""
            row.AutoButtonColor = false
            row.LayoutOrder = idx
            row.ZIndex = 48
            row.Parent = listScroll
            UI.Corner(row, 8)
            UI.Stroke(row, iff(isSel, item.accent, Pal.Border), 1)

            local rBar = Instance.new("Frame")
            rBar.Size = UDim2.new(0, 3.5, 0, 30)
            rBar.Position = UDim2.new(0, 6, 0.5, -15)
            rBar.BackgroundColor3 = RarityColors[item.rarity] or item.accent
            rBar.BorderSizePixel = 0
            rBar.ZIndex = 49
            rBar.Parent = row
            UI.Corner(rBar, 2)

            local rTit = Instance.new("TextLabel")
            rTit.Size = UDim2.new(1, -82, 0, 17)
            rTit.Position = UDim2.new(0, 15, 0, 8)
            rTit.BackgroundTransparency = 1
            rTit.FontFace = safeFont(Enum.FontWeight.Bold)
            rTit.TextSize = 12
            rTit.TextColor3 = Pal.Text
            rTit.TextXAlignment = Enum.TextXAlignment.Left
            rTit.Text = item.name
            rTit.ZIndex = 49
            rTit.Parent = row

            local rSub = Instance.new("TextLabel")
            rSub.Size = UDim2.new(1, -82, 0, 13)
            rSub.Position = UDim2.new(0, 15, 0, 28)
            rSub.BackgroundTransparency = 1
            rSub.FontFace = safeFont(Enum.FontWeight.Regular)
            rSub.TextSize = 10
            rSub.TextColor3 = Pal.Sub
            rSub.TextXAlignment = Enum.TextXAlignment.Left
            rSub.Text = item.rarity .. " | " .. item.tag
            rSub.ZIndex = 49
            rSub.Parent = row

            local pill = Instance.new("TextLabel")
            pill.Size = UDim2.new(0, 58, 0, 22)
            pill.Position = UDim2.new(1, -66, 0.5, -11)
            pill.BackgroundColor3 = iff(isAct, item.accent:Lerp(Pal.BgWin, 0.72), Pal.BgPanel)
            pill.FontFace = safeFont(Enum.FontWeight.Bold)
            pill.TextSize = 10
            pill.TextColor3 = iff(isAct, item.accent, Pal.Sub)
            pill.Text = iff(isAct, tr("activeTxt"), tr("previewTxt"))
            pill.ZIndex = 49
            pill.Parent = row
            UI.Corner(pill, 6)
            UI.Stroke(pill, iff(isAct, item.accent, Pal.Border), 1)

            row.MouseButton1Click:Connect(function()
                Rt.SelectedSkin[w] = item.id
                rebuildSkinList()
            end)
        end

        showPreview(w, selDef)
    end

    btnTestFx.MouseButton1Click:Connect(function()
        local w = Rt.ActiveSkinTab
        local selDef = Act.GetSkinDef(w, Rt.SelectedSkin[w])
        Act.TriggerSkinFX(selDef, nil, true)
        Act.Notify("VFX Test: " .. selDef.name)
    end)

    btnEquip.MouseButton1Click:Connect(function()
        local w = Rt.ActiveSkinTab
        local selId = Rt.SelectedSkin[w]
        if w == "bat" then
            Cfg.SkinBat = selId
            if Rt.StatLabels.SkinBat then Rt.StatLabels.SkinBat.Text = Act.GetSkinDef("bat", Cfg.SkinBat).name end
        else
            Cfg.SkinKnife = selId
            if Rt.StatLabels.SkinKnife then Rt.StatLabels.SkinKnife.Text = Act.GetSkinDef("knife", Cfg.SkinKnife).name end
        end
        if Act.EquipSkin then
            Act.EquipSkin(w, selId)
        else
            Act.SyncEquippedSkins()
        end
        rebuildSkinList()
        local eqDef = Act.GetSkinDef(w, iff(w == "bat", Cfg.SkinBat, Cfg.SkinKnife))
        Act.TriggerSkinFX(eqDef, nil, true)
        Act.Notify("Equipped " .. eqDef.name .. " (3D Skin + FX)!")
    end)

    Act.RefreshSkinsModal = function()
        if modalBackdrop.Visible then
            rebuildSkinList()
        end
    end

    tabBat.MouseButton1Click:Connect(function() Rt.ActiveSkinTab = "bat"; rebuildSkinList() end)
    tabKnife.MouseButton1Click:Connect(function() Rt.ActiveSkinTab = "knife"; rebuildSkinList() end)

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

    smClose.MouseButton1Click:Connect(function() modalBackdrop.Visible = false end)
    modalBackdrop.MouseButton1Click:Connect(function() modalBackdrop.Visible = false end)

    function Act.OpenSkinsModal(tabName)
        Rt.ActiveSkinTab = tabName or "bat"
        if not Rt.SelectedSkin[Rt.ActiveSkinTab] then
            Rt.SelectedSkin[Rt.ActiveSkinTab] = iff(Rt.ActiveSkinTab == "bat", Cfg.SkinBat, Cfg.SkinKnife)
        end
        modalBackdrop.Visible = true
        rebuildSkinList()
    end
end
buildSkinsModal()

-- ============================================================
-- 8. TAB CONTENT BUILDERS (NO BAT PREVIEW!)
-- ============================================================
local pBat   = createTab("bat",     "⚔",  "tabBat",   "tabBatDesc",   1)
local pKnife = createTab("knife",   "◈",  "tabKnife", "tabKnifeDesc", 2)
local pFist  = createTab("fist",    "🛡", "tabFist",  "tabFistDesc",  3)
local pDef   = createTab("defense", "🔧", "tabDef",   "tabDefDesc",   4)
local pSet   = createTab("settings","⚙",  "tabSet",   "tabSetDesc",   5)

do -- BAT PAGE (Bat Preview REMOVED per request!)
    UI.AddSection(pBat, "Bat", "ไม้พลู (Bat Combat)", 3)
    UI.AddToggle(pBat, "BatNewCrit",     "New Critical",     "คริหัวออโต้ (New Critical)",     "Increase crit rate when using bat", "เพิ่มโอกาสตีติดคริหัวเมื่อถือไม้พลู", 4)
    UI.AddSlider(pBat, "BatCritHitbox",  "Crit Hitbox",      "ระยะจับหัวคริ (Crit Hitbox)",      2.0, 12.0, 0.5, "",  5)
    UI.AddSlider(pBat, "BatCritRate",    "Crit Rate",        "โอกาสติดคริ (Crit Rate %)",        0,   100,  1,   " %",6)
    UI.AddToggle(pBat, "BatSpinBoost",   "Bat Spin-Boost",   "หมุนตี+พุ่ง (Bat Spin-Boost)",    "Execute smart spin move and lunge on swing", "ฟาดหมุนพร้อมพุ่งล็อกตัวเมื่อคลิกตี", 7)
    UI.AddToggle(pBat, "BatCloseRevive", "Close Revive",     "ตัดชุบ/ตัดยา (Close Revive)",     "Force BatShortM90 (-90° left) on next swing when enemy heals/revives", "บังคับฟาดซ้าย M90 เพื่อตีทะลุตอนศัตรูชุบหรือพันยา", 8)
    UI.AddToggle(pBat, "BatHeadMagnet",  "Bat Head Magnet",  "ดูดระยะหัว (Bat Head Magnet)",    "Head Bat", "ประคองระยะให้ปลายไม้เข้าหัวเป้าหมายพอดี", 9)
    UI.AddToggle(pBat, "BatHeadCamLock", "Head Camera Lock", "ล็อกกล้องที่หัว (Head Camera)",   "Lock camera onto nearest enemy head with bat", "ล็อกมุมกล้องไปที่หัวศัตรูใกล้สุดตอนถือไม้", 10)
    UI.AddLinkRow(pBat, "Bat Skins & VFX", "เสกสกินไม้พลู + เอฟเฟกต์ครบทุกสกิน", "Preview & equip poolcue skins with aura, trail & hit FX", "ดูตัวอย่าง 3D ใส่สกิน และเปิดออร่า/รอยฟัน/ระเบิดตีทุกสกิน", 11, function()
        Act.OpenSkinsModal("bat")
    end)
    UI.AddToggle(pBat, "BatFastRecovery","Fast Recovery",    "ฟื้นตัวไว (Fast Recovery)",      "Move or dodge faster right after swinging bat", "ขยับหรือแดชต่อได้ไวขึ้นทันทีหลังฟาด", 12)
    UI.AddToggle(pBat, "BatDoubleSwing", "Double Swing",     "ฟาดต่อเนื่อง 2 เป้า (Double Swing)", "Snap onto next nearby target after hit or knockdown", "ตีซ้ำเป้าหมายต่อไปในระยะทันทีหลังโดน", 13)
end

do -- KNIFE PAGE
    UI.AddSection(pKnife, "Knife", "ปากฉลาม (Knife Combat)", 3)
    UI.AddToggle(pKnife, "KnifeLock",      "Knife Lock",  "ล็อกเป้ามีด & ปิดงาน", "Track nearest target and exec finish on low HP", "ติดตามเป้าหมายใกล้สุดและเน้นแทงปิดเลือดน้อย", 4)
    UI.AddToggle(pKnife, "KnifeForceExec", "Force Exec",  "บังคับท่า Exec",      "Always force heavy execution attack when clicking", "บังคับโจมตีหนัก/ท่าปิดฉากเมื่อคลิกแทง", 5)
    UI.AddToggle(pKnife, "KnifeEasyEmo",   "Easy Emo",    "อีโมแดชกดง่าย",      "Perform magnetic spin-stab dash on click with knife", "แทงหมุนแดชเข้าตัวอัตโนมัติเมื่อคลิกถือมีด", 6)
    UI.AddToggle(pKnife, "AutoKnife",      "Auto Knife",  "แทงออโต้ (Auto Knife)", "Automatically stab enemies in range without clicking", "แทงศัตรูในระยะให้อัตโนมัติแบบไม่ต้องกดคลิก", 7)
    UI.AddSlider(pKnife, "KnifeRange",     "Knife Range", "ระยะล็อกปากฉลาม",      5, 30, 1, " st", 8)
    UI.AddLinkRow(pKnife, "Knife Skins & VFX", "เสกสกินปากฉลาม + เอฟเฟกต์ครบทุกสกิน", "Preview & equip bottle skins with aura, trail & hit FX", "ดูตัวอย่าง 3D ใส่สกิน และเปิดออร่า/รอยฟัน/ระเบิดแทง", 9, function()
        Act.OpenSkinsModal("knife")
    end)
end

do -- FIST & KICK PAGE
    UI.AddSection(pFist, "Fist & Kick", "หมัด & เตะหนัก (Unarmed)", 3)
    UI.AddToggle(pFist, "FistPunchLock",  "Fast Punch Lock",  "ล็อกเป้าหมัด",         "Aim lock and stick to target during fast punches", "ล็อกเป้าและหันหน้าตามศัตรูตอนต่อย", 4)
    UI.AddToggle(pFist, "AutoFistPunch",  "Auto Fast Punch",  "ต่อยออโต้ (Auto Fist)", "Continuously throw fast punches near enemies", "ออกหมัดอัตโนมัติเมื่อศัตรูอยู่ในระยะ", 5)
    UI.AddToggle(pFist, "AutoGuardBreak", "Auto Guard Break", "ทำลายการ์ดออโต้",       "Automatically break blocking guards in melee range", "เจาะการ์ดศัตรูในระยะประชิดอัตโนมัติ", 6)
    UI.AddToggle(pFist, "HeavyKickLock",  "Heavy Kick Lock",  "ล็อกเป้าเตะหนัก (Q)",   "Lock onto closest enemy when pressing Q heavy kick", "ล็อกทิศทางไปหาเป้าหมายใกล้สุดตอนกดเตะ Q", 7)
    UI.AddToggle(pFist, "AutoHeavyKick",  "Auto Heavy Kick",  "เตะหนักออโต้",         "Automatically trigger aimed heavy kick near targets", "ออกท่าเตะหนักใส่ศัตรูใกล้ตัวอัตโนมัติ", 8)
    UI.AddSlider(pFist, "FistRange",      "Melee Lock Range", "ระยะต่อย / เตะ",         5, 25, 1, " st", 9)
end

do -- DEFENSE & UTILITY PAGE
    UI.AddSection(pDef, "Defense & Recovery", "ป้องกัน & ฟื้นฟู", 3)
    UI.AddToggle(pDef, "AutoDodge",       "Auto Dodge",        "หลบหมัดออโต้",         "Auto trigger dodge step when nearby enemy attacks", "กดหลบอัตโนมัติเมื่อศัตรูใกล้ตัวเริ่มง้างตี", 4)
    UI.AddToggle(pDef, "AutoHeal",        "Auto Heal",         "พันยาอัตโนมัติ",         "Automatically fire heal when HP drops below threshold", "กดพันยาให้อัตโนมัติเมื่อเลือดต่ำกว่าค่าที่ตั้ง", 5)
    UI.AddSlider(pDef, "HealHpPct",       "Heal Below HP%",    "เกณฑ์เลือดพันยา (%)",    15, 90, 5, " %", 6)
    UI.AddToggle(pDef, "AutoArmor",       "Auto Use Armor",    "ใส่เกราะอัตโนมัติ",      "Equip armor automatically when missing in fight", "กดใส่เกราะให้อัตโนมัติเมื่อเกราะหมด", 7)
    UI.AddToggle(pDef, "AutoStunRecover", "Fast Stun Recover", "ฟื้นสตันไว",           "Auto send stunRecover when staggered", "ส่งสัญญาณฟื้นตัวอัตโนมัติเวลาติดสตัน", 8)
    UI.AddLinkRow(pDef, "Heal / Armor Now", "กดใช้ พันยา / เกราะ ทันที", "Trigger CombatRemote heal & armor once", "สั่งกดใช้ยาและเกราะทันที 1 ครั้ง", 9, function()
        if CombatRemote then
            CombatRemote:FireServer("heal", {})
            CombatRemote:FireServer("useArmor", {})
            Act.Notify("Sent heal + useArmor")
        end
    end)
    UI.AddLinkRow(pDef, "Carry / Drop (G)", "อุ้ม / ปล่อย เพื่อน (G)", "Toggle teammate carry via SaimaiDeathRemote", "สั่งอุ้มหรือปล่อยร่างเพื่อนร่วมทีม", 10, function()
        if not DeathRemote then DeathRemote = Svc.RS:FindFirstChild("SaimaiDeathRemote", true) end
        if DeathRemote then DeathRemote:FireServer("toggleCarry") end
    end)

    UI.AddSection(pDef, "Mobility, ESP & Target Filter", "เคลื่อนที่, มองผู้เล่น & ยกเว้นเพื่อน", 11)
    UI.AddToggle(pDef, "SpeedBoost",    "Safe Sprint Boost",  "วิ่งไว (ค่าปลอดภัยไม่โดน Flag)", "Increases WalkSpeed safely (capped <= 32 below ClientGuard threshold)", "เพิ่มความเร็ววิ่งในระดับปลอดภัยต่ำกว่าเกณฑ์ตรวจจับ (<33)", 12)
    UI.AddSlider(pDef, "WalkSpeed",     "WalkSpeed Cap",      "ความเร็ววิ่ง (ปลอดภัย <=32)",     16, 32, 1, "", 13)
    UI.AddToggle(pDef, "InfStamina",    "Infinite Stamina",   "สตามิน่าไม่ลด",                  "Locks SaimaiInfStamina attribute on client", "วิ่งและหลบได้ต่อเนื่องสตามิน่าเต็ม 100%", 14, function(v)
        pcall(function() Svc.LP:SetAttribute("SaimaiInfStamina", v) end)
    end)
    UI.AddToggle(pDef, "TargetBots",    "Target Bots / Dummies", "ล็อกหุ่นซ้อม & บอทด้วย",       "Allow aim & auto combat locks on SaimaiBots/Dummies", "ให้ระบบล็อกหุ่นทดสอบ (Dummies) และบอทในแมพได้", 15)
    UI.AddToggle(pDef, "Esp",           "Player ESP (HP & Weapon)", "มองผู้เล่น + เลือด + อาวุธ", "Shows Name, HP, Held Weapon & Highlight", "แสดงชื่อ แถบเลือด อาวุธที่ถือ และไฮไลต์ผ่านกำแพง", 16)
    UI.AddToggle(pDef, "IgnoreFriends", "Ignore Selected Friends", "ยกเว้นเพื่อนที่เลือกไว้",     "Skip checked players below in all locks & auto attacks", "ไม่ล็อกและไม่ตีผู้เล่นที่ติ๊กถูกไว้ด้านล่าง", 17)

    local fwBox = Instance.new("Frame")
    fwBox.Size = UDim2.new(1, -6, 0, 148)
    fwBox.BackgroundColor3 = Pal.BgPanel
    fwBox.BorderSizePixel = 0
    fwBox.LayoutOrder = 18
    fwBox.ZIndex = 6
    fwBox.Parent = pDef
    UI.Corner(fwBox, 10)
    UI.Stroke(fwBox, Pal.Border, 1)

    local fwHead = Instance.new("TextLabel")
    fwHead.Size = UDim2.new(1, -90, 0, 26)
    fwHead.Position = UDim2.new(0, 12, 0, 4)
    fwHead.BackgroundTransparency = 1
    fwHead.FontFace = safeFont(Enum.FontWeight.Bold)
    fwHead.TextSize = 11
    fwHead.TextColor3 = Pal.Sub
    fwHead.TextXAlignment = Enum.TextXAlignment.Left
    fwHead.Text = "Whitelist Players"
    fwHead.ZIndex = 7
    fwHead.Parent = fwBox

    local fwRef = Instance.new("TextButton")
    fwRef.Size = UDim2.new(0, 68, 0, 22)
    fwRef.Position = UDim2.new(1, -76, 0, 6)
    fwRef.BackgroundColor3 = Pal.BgCard
    fwRef.FontFace = safeFont(Enum.FontWeight.Bold)
    fwRef.TextSize = 10
    fwRef.TextColor3 = Pal.Text
    fwRef.Text = "Refresh"
    fwRef.AutoButtonColor = false
    fwRef.ZIndex = 7
    fwRef.Parent = fwBox
    UI.Corner(fwRef, 6)

    local fwList = Instance.new("ScrollingFrame")
    fwList.Size = UDim2.new(1, -16, 1, -36)
    fwList.Position = UDim2.new(0, 8, 0, 32)
    fwList.BackgroundTransparency = 1
    fwList.BorderSizePixel = 0
    fwList.ScrollBarThickness = 3
    fwList.AutomaticCanvasSize = Enum.AutomaticSize.Y
    fwList.CanvasSize = UDim2.new(0, 0, 0, 0)
    fwList.ZIndex = 7
    fwList.Parent = fwBox
    local fwLay = Instance.new("UIListLayout"); fwLay.Padding = UDim.new(0, 4); fwLay.Parent = fwList
    fwLay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        fwList.CanvasSize = UDim2.new(0, 0, 0, fwLay.AbsoluteContentSize.Y + 6)
    end)

    local function refreshIgnoreUI()
        for _, ch in ipairs(fwList:GetChildren()) do
            if ch:IsA("TextButton") then ch:Destroy() end
        end
        for _, plr in ipairs(Svc.Players:GetPlayers()) do
            if plr ~= Svc.LP then
                local on = Rt.Ignore[plr.Name] == true
                local r = Instance.new("TextButton")
                r.Size = UDim2.new(1, -6, 0, 30)
                r.BackgroundColor3 = iff(on, Color3.fromRGB(48, 24, 34), Pal.BgCard)
                r.Text = ""
                r.AutoButtonColor = false
                r.ZIndex = 8
                r.Parent = fwList
                UI.Corner(r, 6)

                local av = Instance.new("ImageLabel")
                av.Size = UDim2.new(0, 20, 0, 20)
                av.Position = UDim2.new(0, 6, 0.5, -10)
                av.BackgroundTransparency = 1
                av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(plr.UserId) .. "&w=48&h=48"
                av.ZIndex = 9
                av.Parent = r
                UI.Corner(av, 10)

                local nm = Instance.new("TextLabel")
                nm.Size = UDim2.new(1, -66, 1, 0)
                nm.Position = UDim2.new(0, 32, 0, 0)
                nm.BackgroundTransparency = 1
                nm.FontFace = safeFont(Enum.FontWeight.SemiBold)
                nm.TextSize = 11
                nm.TextColor3 = Pal.Text
                nm.TextXAlignment = Enum.TextXAlignment.Left
                nm.Text = plr.DisplayName .. " (@" .. plr.Name .. ")"
                nm.TextTruncate = Enum.TextTruncate.AtEnd
                nm.ZIndex = 9
                nm.Parent = r

                local ck = Instance.new("TextLabel")
                ck.Size = UDim2.new(0, 20, 0, 20)
                ck.Position = UDim2.new(1, -26, 0.5, -10)
                ck.BackgroundColor3 = iff(on, Rt.ThemeNow.Accent, Pal.BgPanel)
                ck.FontFace = safeFont(Enum.FontWeight.Bold)
                ck.TextSize = 11
                ck.TextColor3 = Color3.new(1, 1, 1)
                ck.Text = iff(on, "✓", "")
                ck.ZIndex = 9
                ck.Parent = r
                UI.Corner(ck, 5)

                r.MouseButton1Click:Connect(function()
                    Rt.Ignore[plr.Name] = iff(Rt.Ignore[plr.Name], nil, true)
                    refreshIgnoreUI()
                end)
            end
        end
    end
    refreshIgnoreUI()
    fwRef.MouseButton1Click:Connect(refreshIgnoreUI)
    table.insert(Rt.Conns, Svc.Players.PlayerAdded:Connect(function() task.delay(0.3, refreshIgnoreUI) end))
    table.insert(Rt.Conns, Svc.Players.PlayerRemoving:Connect(function() task.delay(0.1, refreshIgnoreUI) end))
end

do -- SETTINGS PAGE (including granular Skin VFX toggles & Ultra themes!)
    UI.AddSection(pSet, "Interface, Theme & Skin VFX Controls", "หน้าตา, ธีมกระจก macOS และเอฟเฟกต์สกิน", 3)

    local function applyPreset(name)
        Cfg.Preset = name
        if Rt.StatLabels.Preset then Rt.StatLabels.Preset.Text = name end
        if name == "Legit" then
            Rt.SliderSetters.BatCritHitbox(5.5); Rt.SliderSetters.BatCritRate(55)
            Rt.ToggleSetters.BatSpinBoost(true); Rt.ToggleSetters.BatFastRecovery(false)
        elseif name == "Medium" then
            Rt.SliderSetters.BatCritHitbox(7.5); Rt.SliderSetters.BatCritRate(100)
            Rt.ToggleSetters.BatSpinBoost(true); Rt.ToggleSetters.BatFastRecovery(true); Rt.ToggleSetters.BatCloseRevive(true)
        else
            Rt.SliderSetters.BatCritHitbox(11.0); Rt.SliderSetters.BatCritRate(100)
            Rt.ToggleSetters.BatNewCrit(true); Rt.ToggleSetters.BatSpinBoost(true); Rt.ToggleSetters.BatCloseRevive(true)
            Rt.ToggleSetters.BatFastRecovery(true); Rt.ToggleSetters.BatDoubleSwing(true)
            Rt.ToggleSetters.KnifeLock(true); Rt.ToggleSetters.FistPunchLock(true)
        end
        Act.Notify("Preset: " .. name)
    end

    UI.AddLinkRow(pSet, "Preset: Legit / Medium / Blatant", "สลับโหมดการตั้งค่า (Legit / Medium / Blatant)", "Cycles balanced crit & combat presets", "วนเปลี่ยนความแรงของระบบอัตโนมัติ", 4, function()
        applyPreset(iff(Cfg.Preset == "Legit", "Medium", iff(Cfg.Preset == "Medium", "Blatant", "Legit")))
    end)

    UI.AddLinkRow(pSet, "Language: ไทย / English", "สลับภาษา: ไทย / English", "Switch full localization live", "เปลี่ยนภาษาทั้งเมนูทันที", 5, function()
        Cfg.Lang = iff(Cfg.Lang == "EN", "TH", "EN")
        UI.RefreshLocale()
        Act.Notify(iff(Cfg.Lang == "TH", "ภาษา: ไทย", "Language: English"))
    end)

    UI.AddLinkRow(pSet, "Glass Theme Color Cycle", "สลับสีธีม Ultra Glass (5 สี)", "Crimson Nova / Sakura Glass / Aurora Prism / Phantom Violet / Emerald Cyber", "เปลี่ยนสีหลักและแสง Aurora พื้นหลังหน้าต่าง", 6, function()
        local order = { "crimson", "sakura", "cyan", "violet", "emerald" }
        local idx = 1
        for i, k in ipairs(order) do if k == Cfg.Theme then idx = (i % #order) + 1; break end end
        Cfg.Theme = order[idx]
        UI.RefreshTheme()
        Act.Notify("Theme: " .. Themes[Cfg.Theme].Name)
    end)

    UI.AddLinkRow(pSet, "Native Skin Hit FX Mode (Kill / Hit)", "สลับโหมดเอฟเฟกต์ตีสกิน (Kill / ทุกครั้งที่ตี)", "Switch native SkinHitFx between Kill Only & Every Hit", "สลับการแสดงเอฟเฟกต์สกินแท้ระหว่าง ตอนคิล (kill) หรือ ทุกครั้งที่ตีโดน (hit)", 7, function()
        local nextMode = iff(Cfg.SkinHitFxMode == "kill", "hit", "kill")
        local applied = Act.SetHitFxMode and Act.SetHitFxMode(nextMode) or nextMode
        Act.Notify("Skin Hit FX Mode: " .. string.upper(tostring(applied)))
    end)
    UI.AddToggle(pSet, "SkinFxOnHit",  "Skin Aura + Swing Burst VFX", "เปิดเอฟเฟกต์สกิน (ออร่า + ระเบิดตี)", "Master toggle for all client weapon aura & hit bursts", "เปิด/ปิดออร่ารอบอาวุธและเอฟเฟกต์ตอนตีทุกสกิน", 8, function() Act.SyncEquippedSkins() end)
    UI.AddToggle(pSet, "SkinVfxTrail", "Weapon Swing Slash Trail",    "รอยฟันเรืองแสง (Slash Trail)",       "Glowing motion ribbon following weapon swings", "แสดงเส้นแสงตามจังหวะเหวี่ยงไม้หรือมีด", 9, function() Act.SyncEquippedSkins() end)
    UI.AddToggle(pSet, "SkinVfxArcs",  "Electric / Energy Arcs",      "สายฟ้าแลบรอบไม้/มีด (Arcs)",          "Crackling energy bolts dancing around equipped weapon", "สร้างสายฟ้าพลังแลบรอบอาวุธแบบเรียลไทม์", 10)
    UI.AddToggle(pSet, "SkinScreenFx", "Kill / Crit Screen Overlay",  "กรอบจอเอฟเฟกต์ (Screen FX)",         "Shows Y2K / Chicken screen glow on heavy crit bursts", "แสดงกรอบจอสกินเวลาตีติดคริหนัก", 11)
    UI.AddSlider(pSet, "Scale", "UI Scale", "ขนาดหน้าต่าง (UI Scale)", 0.85, 1.2, 0.05, "x", 12, function(v) uiScaleObj.Scale = v end)
    UI.AddToggle(pSet, "Notify", "Toast Notifications", "เปิดแจ้งเตือนมุมขวาบน", "Show glass toast alerts", "แสดงข้อความแจ้งเตือน", 13)
    UI.AddToggle(pSet, "HideCompass", "Hide Game Compass", "ซ่อนเข็มทิศด้านบนเกม", "Hides top compass HUD", "ซ่อนเข็มทิศของเกม Saimai", 14, function(v) pcall(function() Svc.LP:SetAttribute("SaimaiShowCompass", not v) end) end)
    UI.AddToggle(pSet, "FpsBoost", "FPS Boost", "โหมดเร่ง FPS (ลดเงา/ดีเทล)", "Reduces global shadows", "ปิดเงาช่วยให้ลื่นขึ้น", 15, function(v) pcall(function() Svc.Lighting.GlobalShadows = not v end) end)

    UI.AddSection(pSet, "Auto Run (Locked to Saimai Town) & Config", "ออโต้รันเฉพาะแมพนี้ & บันทึกค่า", 16)
    UI.AddToggle(pSet, "AutoRun", "Auto Run (Saimai Town Only)", "ออโต้รัน (ล็อกเฉพาะ GameId 10780708770)", "Queues reload inside Saimai Town only", "รันสคริปต์ซ้ำอัตโนมัติตอนย้ายเซิร์ฟเฉพาะแมพนี้", 17, function(v)
        if QUEUE_FN then
            local src = iff(v, string.format('if game.GameId == %d then loadstring(game:HttpGet("%s"))() end', THIS_GAME_ID, Env.NongfinlandLoaderUrl or DEFAULT_URL), "")
            pcall(QUEUE_FN, src)
        end
        Act.Notify("Auto Run: " .. iff(v, "ON (Saimai Only)", "OFF"))
    end)

    UI.AddLinkRow(pSet, "Save Config", "บันทึกการตั้งค่า", "Save settings & selected client skins", "เซฟค่าทั้งหมดลงไฟล์ในเครื่อง", 18, function()
        Act.Notify(iff(saveConfig(), "Config saved!", "Save unavailable on this executor"))
    end)

    UI.AddLinkRow(pSet, "Unload Hub", "ปิดสคริปต์ทั้งหมด (Unload)", "Cleanly disconnect loops & remove overlays", "ตัดการเชื่อมต่อสคริปต์และปิดหน้าต่างทิ้งอย่างสะอาด", 19, function()
        pcall(Hub.Stop)
    end)
end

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
            if (weap == "bat" or weap == "knife") and Cfg.SkinFxOnHit then
                local sDef = Act.GetSkinDef(weap, iff(weap == "bat", Cfg.SkinBat, Cfg.SkinKnife))
                if sDef then
                    local tgt = Act.GetBestTarget(iff(weap == "bat", math.max(Cfg.BatCritHitbox + 2, 10), Cfg.KnifeRange))
                    if tgt then
                        task.delay(0.12, function()
                            if tgt.hrp and tgt.hrp.Parent then
                                Act.TriggerSkinFX(sDef, tgt.hrp.Position + Vector3.new(0, 0.8, 0), false)
                            end
                        end)
                    else
                        local ch = Svc.LP.Character
                        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
                        if hrp then
                            task.delay(0.10, function()
                                if hrp.Parent then
                                    Act.TriggerSkinFX(sDef, hrp.Position + hrp.CFrame.LookVector * 3.1 + Vector3.new(0, 0.7, 0), false)
                                end
                            end)
                        end
                    end
                end
            end

            if weap == "bat" and Cfg.BatNewCrit then
                if math.random(1, 100) <= Cfg.BatCritRate then
                    local tgt = Act.GetBestTarget(Cfg.BatCritHitbox, { preferHealing = Cfg.BatCloseRevive })
                    if tgt then
                        Act.FireHeadCrit(tgt.model)
                        Act.FireContact(tgt.model)
                        if Cfg.SkinFxOnHit and tgt.hrp then
                            Act.TriggerSkinFX(Act.GetSkinDef("bat", Cfg.SkinBat), tgt.hrp.Position + Vector3.new(0, 1.6, 0), true)
                        end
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
                        if Cfg.SkinFxOnHit and nextT.hrp then
                            Act.TriggerSkinFX(Act.GetSkinDef("bat", Cfg.SkinBat), nextT.hrp.Position + Vector3.new(0, 1, 0), false)
                        end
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

    local okKey, kc = pcall(function() return Enum.KeyCode[Cfg.ToggleKey] end)
    if okKey and kc and inp.KeyCode == kc then setMinimized(not Rt.Minimized); return end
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
                            if Cfg.SkinFxOnHit then
                                Act.TriggerSkinFX(Act.GetSkinDef("bat", Cfg.SkinBat), tgt.hrp.Position + Vector3.new(0, 1.4, 0), true)
                            end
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
                if Cfg.SkinFxOnHit and tgt.hrp then
                    Act.TriggerSkinFX(Act.GetSkinDef("knife", Cfg.SkinKnife), tgt.hrp.Position + Vector3.new(0, 0.8, 0), Cfg.KnifeForceExec)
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

            local colFps = iff(fps >= 90, Pal.Green, iff(fps >= 45, Pal.Amber, Pal.Red))
            local colPing = iff(pingMs <= 80, Pal.Green, iff(pingMs <= 160, Pal.Amber, Pal.Red))
            if Rt.StatLabels.Top then Rt.StatLabels.Top.Text = string.format("~ %d FPS • %d ms", fps, pingMs) end
            if Rt.StatLabels.FPS then Rt.StatLabels.FPS.Text = tostring(fps); Rt.StatLabels.FPS.TextColor3 = colFps end
            if Rt.StatLabels.Ping then Rt.StatLabels.Ping.Text = tostring(pingMs) .. " ms"; Rt.StatLabels.Ping.TextColor3 = colPing end
            if Rt.StatLabels.Uptime then Rt.StatLabels.Uptime.Text = upTxt end
            if Rt.StatLabels.ProfileTime then Rt.StatLabels.ProfileTime.Text = upTxt end
            if Rt.StatLabels.Online then Rt.StatLabels.Online.Text = "● " .. tostring(#Svc.Players:GetPlayers()) .. " " .. tr("online") end
            if Rt.StatLabels.Weapon then
                local w = Act.GetHeldWeapon()
                Rt.StatLabels.Weapon.Text = iff(w == "bat", "Bat", iff(w == "knife", "Knife", "Fist"))
            end
            local anyCombat = Cfg.BatNewCrit or Cfg.BatDoubleSwing or Cfg.KnifeLock or Cfg.AutoKnife or Cfg.AutoFistPunch or Cfg.AutoHeavyKick or Cfg.AutoDodge
            if Rt.StatLabels.Status then
                Rt.StatLabels.Status.Text = iff(anyCombat, "● Enabled", "● Standby")
                Rt.StatLabels.Status.TextColor3 = iff(anyCombat, Pal.Green, Pal.Sub)
            end
            task.wait(0.5)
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
    for ch, _ in pairs(Rt.SkinVisuals) do Act.ClearClientSkin(ch) end
    if CombatRemote then pcall(function() CombatRemote:FireServer("autoEmoHold", { active = false }) end) end
    pcall(function() Svc.LP:SetAttribute("SaimaiInfStamina", false) end)
    pcall(function() sg:Destroy() end)
    if Env.Nongfinland == Hub then Env.Nongfinland = nil end
end

UI.RefreshTheme()
UI.RefreshLocale()
selectTab("bat")
Act.Notify("NongFinland OS v6.0 | Skin Unlock + Native 3D & HitFX Ready")
print("[NongFinland] Saimai Town macOS Ultra v6.0 loaded | CombatRemote=" .. tostring(CombatRemote ~= nil))
