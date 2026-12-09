--[[
    NongFinland Hub | Saimai Town Edition (Aurora macOS UI v4.0)
    Target PlaceId: 94073499984480 | GameId: 10780708770
    Auto Run is locked strictly to Saimai Town (game.GameId == 10780708770).
    Skins: Client-side visual preview & local FX only (no server unlock or damage change).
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
    AssetSvc  = game:GetService("AssetService"),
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
-- 2. STATE, CONFIG, THEME & VERIFIED GAME DATA
-- ============================================================
local Env = type(getgenv) == "function" and getgenv() or _G

local Themes = {
    crimson = {
        Name   = "Crimson SBB",
        Accent = Color3.fromRGB(225, 29, 72),
        Bright = Color3.fromRGB(251, 113, 133),
        Deep   = Color3.fromRGB(159, 18, 57),
    },
    sakura = {
        Name   = "Sakura Rose",
        Accent = Color3.fromRGB(236, 72, 153),
        Bright = Color3.fromRGB(249, 168, 212),
        Deep   = Color3.fromRGB(157, 23, 77),
    },
    cyan = {
        Name   = "Aurora Cyan",
        Accent = Color3.fromRGB(6, 182, 212),
        Bright = Color3.fromRGB(103, 232, 249),
        Deep   = Color3.fromRGB(14, 116, 144),
    },
    violet = {
        Name   = "Royal Violet",
        Accent = Color3.fromRGB(139, 92, 246),
        Bright = Color3.fromRGB(196, 181, 253),
        Deep   = Color3.fromRGB(91, 33, 182),
    },
    emerald = {
        Name   = "Emerald OS",
        Accent = Color3.fromRGB(16, 185, 129),
        Bright = Color3.fromRGB(110, 231, 183),
        Deep   = Color3.fromRGB(4, 120, 87),
    },
}

local Pal = {
    BgWin     = Color3.fromRGB(12, 13, 19),
    BgSide    = Color3.fromRGB(16, 17, 24),
    BgCard    = Color3.fromRGB(22, 24, 34),
    BgCardHov = Color3.fromRGB(30, 33, 46),
    BgPanel   = Color3.fromRGB(17, 19, 27),
    BgInput   = Color3.fromRGB(20, 22, 31),
    Border    = Color3.fromRGB(39, 43, 58),
    Text      = Color3.fromRGB(244, 246, 252),
    Sub       = Color3.fromRGB(148, 154, 174),
    Muted     = Color3.fromRGB(98, 104, 122),
    Green     = Color3.fromRGB(34, 197, 94),
    Amber     = Color3.fromRGB(245, 158, 11),
    Red       = Color3.fromRGB(239, 68, 68),
    Cyan      = Color3.fromRGB(56, 189, 248),
    Purple    = Color3.fromRGB(168, 85, 247),
    MacRed    = Color3.fromRGB(255, 95, 86),
    MacYellow = Color3.fromRGB(255, 189, 46),
    MacGreen  = Color3.fromRGB(39, 201, 63),
}

local Cfg = {
    Lang            = "EN",
    Theme           = "crimson",
    Preset          = "Medium",
    Scale           = 1.0,
    Notify          = true,
    ToggleKey       = "RightControl",
    HideCompass     = false,
    UnlockCamZoom   = false,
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
    BatMoveMode     = "Auto",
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
    SkinFxOnHit     = true,
}

local SkinCatalog = {
    bat = {
        { id = "default",     name = "Default",        rarity = "Common",    tag = "Standard", tmpl = "SaimaiTown_Poolcue",    hitFx = "none",           accent = Color3.fromRGB(190, 150, 255), body = Color3.fromRGB(165, 130, 240), trim = Color3.fromRGB(235, 225, 255), meshId = "", colorMap = "", descEN = "Standard pastel poolcue model.", descTH = "ไม้พลูสีรุ้งพาสเทลมาตรฐานของเกม" },
        { id = "firered",     name = "Firered",        rarity = "Epic",      tag = "Has FX",   tmpl = "Firered_Poolcue",       hitFx = "firered",        accent = Color3.fromRGB(255, 60, 60),   body = Color3.fromRGB(145, 24, 24),   trim = Color3.fromRGB(255, 165, 90),  meshId = "", colorMap = "", descEN = "Crimson-black poolcue wrapped in silver chain with fire sparks FX.", descTH = "ไม้พลูแดงดำพันโซ่เงิน ตีตายมีไฟแดงลุก" },
        { id = "purple",      name = "Purple",         rarity = "Epic",      tag = "Has FX",   tmpl = "Purple_Poolcue",        hitFx = "purple",         accent = Color3.fromRGB(170, 70, 255),  body = Color3.fromRGB(85, 28, 150),   trim = Color3.fromRGB(220, 160, 255), meshId = "", colorMap = "", descEN = "Purple-black poolcue wrapped in silver chain with violet lightning FX.", descTH = "ไม้พลูม่วงดำพันโซ่เงิน ตีตายมีไฟม่วงลุก" },
        { id = "y2k",         name = "Y2K Set",        rarity = "Legendary", tag = "Has FX",   tmpl = "DzY2k_Poolcue",         hitFx = "fm_y2k",         accent = Color3.fromRGB(255, 24, 126),  body = Color3.fromRGB(242, 165, 204), trim = Color3.fromRGB(255, 232, 245), meshId = "", colorMap = "rbxassetid://77067817427153", descEN = "Y2K heart poolcue with floating heart aura and kill burst + sound FX.", descTH = "ไม้พลูหัวใจ Y2K มีหัวใจลอยรอบไม้ ตีตายมีหัวใจเด้ง + เสียง" },
        { id = "chicken",     name = "Rubber Chicken", rarity = "Limited",   tag = "Has FX",   tmpl = "RubberChicken_Poolcue", hitFx = "fm_chicken",     accent = Color3.fromRGB(255, 214, 40),  body = Color3.fromRGB(255, 210, 48),  trim = Color3.fromRGB(232, 62, 52),   meshId = "rbxassetid://103981923178414", colorMap = "rbxassetid://71479174370781", descEN = "Limited rubber chicken poolcue with floating chicken aura + squawk SFX.", descTH = "ไม้พลูไก่ยางลิมิเตด มีหัวไก่ลอยรอบไม้ + เสียงไก่ร้อง" },
        { id = "stlsaimai",   name = "Saimai Town",    rarity = "Legendary", tag = "Has FX",   tmpl = "StlSaimai_Poolcue",     hitFx = "fm_stlsaimai",   accent = Color3.fromRGB(255, 120, 210), body = Color3.fromRGB(255, 130, 215), trim = Color3.fromRGB(96, 200, 255),  meshId = "rbxassetid://124570300057798", colorMap = "rbxassetid://82424559509118", descEN = "Pink-blue Saimai Town poolcue with logo burst particle FX.", descTH = "ไม้พลูชมพูฟ้า Saimai Town ตีตายมีโลโก้เด้งกระจาย" },
        { id = "shadowchain", name = "Shadow Chain",   rarity = "Legendary", tag = "Has FX",   tmpl = "ShadowChain_Poolcue",   hitFx = "fm_cursedchain", accent = Color3.fromRGB(140, 90, 255),  body = Color3.fromRGB(26, 24, 34),    trim = Color3.fromRGB(220, 45, 70),   meshId = "", colorMap = "", descEN = "Cursed shadow poolcue bound in chains with crimson lightning burst FX.", descTH = "ไม้พลูเงามืดพันโซ่ต้องสาป ตีตายระเบิดสายฟ้าแดง" },
    },
    knife = {
        { id = "default", name = "Default", rarity = "Common",    tag = "Standard", tmpl = "SaimaiTown_Bottle", hitFx = "none",    accent = Color3.fromRGB(120, 230, 220), body = Color3.fromRGB(115, 235, 215), trim = Color3.fromRGB(215, 150, 255), meshId = "", colorMap = "", descEN = "Rainbow glass bottle standard game model.", descTH = "ปากฉลามขวดแก้วสีรุ้งมาตรฐานของเกม" },
        { id = "firered", name = "Firered", rarity = "Epic",      tag = "Has FX",   tmpl = "Firered_Bottle",    hitFx = "firered", accent = Color3.fromRGB(255, 60, 60),   body = Color3.fromRGB(165, 25, 28),   trim = Color3.fromRGB(255, 145, 75),  meshId = "", colorMap = "", descEN = "Crimson bottle wrapped in silver chain with fire stab FX.", descTH = "มีดแดงพันโซ่เงิน แทงตายมีไฟแดงลุก" },
        { id = "purple",  name = "Purple",  rarity = "Epic",      tag = "Has FX",   tmpl = "Purple_Bottle",     hitFx = "purple",  accent = Color3.fromRGB(170, 70, 255),  body = Color3.fromRGB(108, 36, 176),  trim = Color3.fromRGB(218, 162, 255), meshId = "", colorMap = "", descEN = "Violet bottle wrapped in silver chain with plasma bolt FX.", descTH = "มีดม่วงพันโซ่เงิน แทงตายมีไฟม่วงลุก" },
        { id = "y2k",     name = "Y2K Set", rarity = "Legendary", tag = "Has FX",   tmpl = "DzY2k_Bottle",      hitFx = "fm_y2k",  accent = Color3.fromRGB(237, 59, 149),  body = Color3.fromRGB(246, 125, 185), trim = Color3.fromRGB(255, 224, 240), meshId = "", colorMap = "rbxassetid://101142868104738", descEN = "Y2K heart broken bottle with heart aura and sound FX.", descTH = "ปากฉลามหัวใจ Y2K มีหัวใจลอยรอบมีด แทงตายมีหัวใจเด้ง + เสียง" },
    },
}

local BatMoveModes = {
    { id = "Auto",         spin = "",     labelEN = "Auto (Smart Spin)",       labelTH = "Auto (เลือกหมุนอัตโนมัติ)" },
    { id = "BatShortM90",  spin = "M90",  labelEN = "BatShortM90 (-90 Left)",  labelTH = "BatShortM90 (หมุนซ้าย -90°)" },
    { id = "BatShort180",  spin = "180",  labelEN = "BatShort180 (180 Spin)",  labelTH = "BatShort180 (หมุนขวา 180°)" },
    { id = "BatShortM180", spin = "M180", labelEN = "BatShortM180 (-180 Spin)",labelTH = "BatShortM180 (หมุนซ้าย -180°)" },
    { id = "BatAntiAs",    spin = "W",    labelEN = "BatAntiAs (Forward Hit)", labelTH = "BatAntiAs (ฟาดตรง Anti-AS)" },
}

local RarityColors = {
    Common    = Color3.fromRGB(160, 168, 190),
    Epic      = Color3.fromRGB(168, 85, 247),
    Legendary = Color3.fromRGB(225, 29, 72),
    Limited   = Color3.fromRGB(250, 204, 21),
}

local I18N = {
    EN = {
        subBrand      = "NONGFINLAND HUB",
        searchPh      = "Search features...",
        online        = "ONLINE",
        bannerSub     = "/ Smarter. Faster. Safer.",
        readyTitle    = "Your script is ready",
        readyDesc     = "Configured for Saimai Town. Client-side skin visuals stay local.",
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
        skinsCardLbl  = "Client Skins",
        quoteText     = "\"Better tools.\nBetter game.\"",
        quoteBy       = "/ NongFinland",
        tabBat        = "Bat",
        tabBatDesc    = "Enhance bat targeting, spin-boost moves and skins.",
        tabKnife      = "Knife",
        tabKnifeDesc  = "Enhance knife targeting, executions and skins.",
        tabFist       = "Fist & Kick",
        tabFistDesc   = "Enhance fast punch, guard break and heavy kick combat.",
        tabDef        = "Defense & Utility",
        tabDefDesc    = "Auto dodge, heal, armor, revive helpers, ESP and safe speed.",
        tabSet        = "Settings",
        tabSetDesc    = "Language, macOS theme, preset profiles, keybind and Auto Run.",
        skinModal     = "Weapon Skins",
        skinNote      = "Client-side only (no server unlock or damage change)",
        previewTxt    = "Preview",
        activeTxt     = "Active",
        testFx        = "Test FX",
        equip         = "Equip",
        equipped      = "Equipped",
        unequip       = "Unequip",
        modeModal     = "Bat Move Selector",
        foldTip       = "Window folded — click yellow dot again to expand",
    },
    TH = {
        subBrand      = "NONGFINLAND HUB",
        searchPh      = "ค้นหาฟีเจอร์...",
        online        = "ออนไลน์",
        bannerSub     = "/ แรงกว่า ไวกว่า ปลอดภัยกว่า",
        readyTitle    = "สคริปต์พร้อมใช้งาน",
        readyDesc     = "ตั้งค่าเฉพาะ Saimai Town แล้ว • เสกสกินแสดงผลฝั่งเราปลอดภัย 100%",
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
        skinsCardLbl  = "สกินอาวุธ (ฝั่งเรา)",
        quoteText     = "\"เครื่องมือดีกว่า\nเกมก็สนุกกว่า\"",
        quoteBy       = "/ น้องฟินแลนด์",
        tabBat        = "ไม้พลู",
        tabBatDesc    = "เสริมการล็อกหัว คริติคอล หมุนฟาด และเสกสกินไม้พลู",
        tabKnife      = "ปากฉลาม",
        tabKnifeDesc  = "เสริมการล็อกแทง ปิดงานไว อีโมแดช และเสกสกินปากฉลาม",
        tabFist       = "หมัด & เตะ",
        tabFistDesc   = "ต่อยเร็วอัตโนมัติ ทำลายการ์ด และล็อกเป้าหมายเตะหนัก (Q)",
        tabDef        = "ป้องกัน & ช่วยเล่น",
        tabDefDesc    = "หลบออโต้ พันยา ใส่เกราะ ชุบไว ESP มองผู้เล่น และวิ่งไวแบบปลอดภัย",
        tabSet        = "ตั้งค่า & ระบบ",
        tabSetDesc    = "สลับภาษา ไทย/EN ธีม macOS พรีเซ็ต ปุ่มลัด และออโต้รัน",
        skinModal     = "คลังสกินอาวุธ",
        skinNote      = "แสดงผลเฉพาะฝั่งเราเท่านั้น (ไม่ปลดล็อกฝั่งเซิร์ฟและไม่เพิ่มดาเมจ)",
        previewTxt    = "ดูตัวอย่าง",
        activeTxt     = "กำลังใช้",
        testFx        = "ทดสอบเอฟเฟกต์",
        equip         = "สวมใส่ (ฝั่งเรา)",
        equipped      = "สวมใส่อยู่",
        unequip       = "ถอดสกิน",
        modeModal     = "เลือกท่าฟาดไม้พลู",
        foldTip       = "พับหน้าต่างแล้ว — กดปุ่มสีเหลืองอีกครั้งเพื่อกางออก",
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
    NonceAt        = 0,
    LastClip       = "",
    CloseReviveArm = false,
    Minimized      = false,
    Folded         = false,
    Maximized      = false,
    ActiveTab      = "bat",
    ActiveSkinTab  = "bat",
    SelectedSkin   = { bat = "y2k", knife = "default" },
    ModalMode      = nil,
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
    PlayerRows     = nil,
    UI             = {},
}

local Hub = { Flags = Cfg, Runtime = Rt }
Env.Nongfinland = Hub

local CombatRemote = Svc.RS:FindFirstChild("CombatRemote", true)
local DeathRemote  = Svc.RS:FindFirstChild("SaimaiDeathRemote", true)

-- ============================================================
-- 3. CONFIG PERSISTENCE & PRESETS
-- ============================================================
local function saveConfig()
    if type(writefile) ~= "function" then return false end
    local ok = pcall(function()
        writefile(CONFIG_PATH, Svc.Http:JSONEncode(Cfg))
    end)
    return ok
end

local function loadConfig()
    if type(readfile) ~= "function" or type(isfile) ~= "function" then return false end
    if not pcall(isfile, CONFIG_PATH) or not isfile(CONFIG_PATH) then return false end
    local ok, data = pcall(function()
        return Svc.Http:JSONDecode(readfile(CONFIG_PATH))
    end)
    if ok and type(data) == "table" then
        for k, v in pairs(data) do
            if Cfg[k] ~= nil and type(v) == type(Cfg[k]) then
                Cfg[k] = v
            end
        end
        Rt.ThemeNow = Themes[Cfg.Theme] or Themes.crimson
        return true
    end
    return false
end
loadConfig()

-- ============================================================
-- 4. SAFE GAMEPLAY & SKIN FX HELPERS
-- ============================================================
local Act = {}

function Act.Notify(text)
    if not Cfg.Notify or not Rt.UI.ToastHolder then return end
    task.spawn(function()
        local holder = Rt.UI.ToastHolder
        if not holder or not holder.Parent then return end
        local th = Rt.ThemeNow
        local f = Instance.new("Frame")
        f.Size = UDim2.new(1, 0, 0, 38)
        f.BackgroundColor3 = Pal.BgCard
        f.BackgroundTransparency = 0.05
        f.BorderSizePixel = 0
        f.ZIndex = 70
        f.Parent = holder

        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = f
        local st = Instance.new("UIStroke"); st.Color = th.Accent; st.Thickness = 1; st.Transparency = 0.35; st.Parent = f

        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(0, 3, 0, 18)
        bar.Position = UDim2.new(0, 0, 0.5, -9)
        bar.BackgroundColor3 = th.Accent
        bar.BorderSizePixel = 0
        bar.ZIndex = 71
        bar.Parent = f
        local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 2); bc.Parent = bar

        local lb = Instance.new("TextLabel")
        lb.Size = UDim2.new(1, -22, 1, 0)
        lb.Position = UDim2.new(0, 14, 0, 0)
        lb.BackgroundTransparency = 1
        lb.FontFace = safeFont(Enum.FontWeight.SemiBold)
        lb.TextSize = 12
        lb.TextColor3 = Pal.Text
        lb.TextXAlignment = Enum.TextXAlignment.Left
        lb.TextTruncate = Enum.TextTruncate.AtEnd
        lb.Text = tostring(text)
        lb.ZIndex = 71
        lb.Parent = f

        f.Position = UDim2.new(1, 30, 0, 0)
        Svc.TS:Create(f, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Position = UDim2.new(0, 0, 0, 0),
        }):Play()

        task.delay(2.6, function()
            if f.Parent then
                local t = Svc.TS:Create(f, TweenInfo.new(0.2), { BackgroundTransparency = 1 })
                Svc.TS:Create(lb, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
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

function Act.GetBatModeDef(id)
    for _, m in ipairs(BatMoveModes) do
        if m.id == id then return m end
    end
    return BatMoveModes[1]
end

function Act.GetHeldWeapon()
    local attr = Svc.LP:GetAttribute("SaimaiWeapon")
    if attr == "bat" or attr == "knife" or attr == "fist" then
        return attr
    end
    local ch = Svc.LP.Character
    if ch then
        if ch:FindFirstChild("SaimaiBat") then return "bat" end
        if ch:FindFirstChild("SaimaiKnife") then return "knife" end
    end
    return "fist"
end

function Act.IsSafeArea()
    if Svc.LP:GetAttribute("SaimaiInLobby") == true or Svc.LP:GetAttribute("SaimaiRelaxSafe") == true then
        return true
    end
    local ch = Svc.LP.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    if ch and ch:GetAttribute("SaimaiRelaxSafe") == true then return true end
    if hrp then
        local d = ((hrp.Position - Vector3.new(0, 0, 6000)) * Vector3.new(1, 0, 1)).Magnitude
        if d < 220 then return true end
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
                if opts.preferLowHp and hpRatio <= 0.42 then
                    score = score * 0.45
                end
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
    CombatRemote:FireServer("meleeContact", {
        target     = targetModel,
        swingNonce = Rt.Nonce,
    })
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

function Act.TriggerSkinFX(skinDef, worldPos)
    if not skinDef or skinDef.hitFx == "none" then return end
    local ch = Svc.LP.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    local pos = worldPos or (hrp and hrp.Position + hrp.CFrame.LookVector * 3 + Vector3.new(0, 1.2, 0))
    if not pos then return end

    local ok = pcall(function()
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
    if not ok then
        -- Local stylized particle + sound fallback inside workspace
        local p = Instance.new("Part")
        p.Name = "NF_LocalSkinFx"
        p.Anchored = true
        p.CanCollide = false
        p.CanQuery = false
        p.CanTouch = false
        p.Transparency = 1
        p.Size = Vector3.new(0.4, 0.4, 0.4)
        p.CFrame = CFrame.new(pos)
        p.Parent = workspace

        local pe = Instance.new("ParticleEmitter")
        pe.Enabled = false
        pe.Color = ColorSequence.new(skinDef.accent, skinDef.trim)
        pe.LightEmission = 1
        pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
        pe.Lifetime = NumberRange.new(0.4, 0.75)
        pe.Speed = NumberRange.new(8, 16)
        pe.SpreadAngle = Vector2.new(180, 180)
        pe.Parent = p
        pe:Emit(24)

        local pl = Instance.new("PointLight")
        pl.Color = skinDef.accent
        pl.Range = 12
        pl.Brightness = 3.5
        pl.Parent = p
        Svc.TS:Create(pl, TweenInfo.new(0.45), { Brightness = 0 }):Play()
        Svc.Debris:AddItem(p, 1.2)
    end
end

-- Build 3D Weapon Model safely (used inside ViewportFrame & clean Client Part overlay)
function Act.Build3DModel(weapon, skinDef, forViewport)
    local model = Instance.new("Model")
    model.Name = "NF_Preview_" .. weapon

    -- Inside ViewportFrame we can cleanly clone official SaimaiWeaponModels / WeaponSkins / EditableMesh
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
            if tmpl:IsA("BasePart") then
                addClone(tmpl)
            else
                for _, d in ipairs(tmpl:GetDescendants()) do
                    addClone(d)
                end
            end
        end
        if cloned and #model:GetChildren() > 0 then
            return model
        end
    end

    -- Clean multi-part 3D model (also 100% ClientGuard safe for character attachment: standard Parts/SpecialMesh only, NO MeshPart added)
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
        local shaft = mkPart("NF_Shaft", Vector3.new(0.14, 2.35, 0.14), skinDef.body, Enum.Material.SmoothPlastic, CFrame.identity, Enum.PartType.Cylinder)
        shaft.CFrame = CFrame.Angles(0, 0, math.rad(90))
        local tip = mkPart("NF_Tip", Vector3.new(0.18, 0.28, 0.18), skinDef.trim, Enum.Material.Neon, CFrame.new(0, 1.08, 0))
        local grip = mkPart("NF_Grip", Vector3.new(0.16, 0.56, 0.16), Color3.fromRGB(22, 22, 28), Enum.Material.Fabric, CFrame.new(0, -0.82, 0))
        local ring1 = mkPart("NF_Ring", Vector3.new(0.19, 0.08, 0.19), skinDef.accent, Enum.Material.Neon, CFrame.new(0, -0.52, 0))
        local ring2 = mkPart("NF_Ring2", Vector3.new(0.21, 0.08, 0.21), skinDef.accent, Enum.Material.Neon, CFrame.new(0, 0.45, 0))
        if skinDef.id == "shadowchain" or skinDef.id == "firered" or skinDef.id == "purple" then
            mkPart("NF_ChainA", Vector3.new(0.23, 0.06, 0.23), Color3.fromRGB(200, 205, 220), Enum.Material.Metal, CFrame.new(0, 0.1, 0) * CFrame.Angles(0.3, 0.2, 0.4))
            mkPart("NF_ChainB", Vector3.new(0.23, 0.06, 0.23), skinDef.accent, Enum.Material.Neon, CFrame.new(0, 0.72, 0) * CFrame.Angles(-0.3, 0.5, -0.3))
        end
        if skinDef.id == "y2k" or skinDef.id == "stlsaimai" then
            mkPart("NF_Emblem", Vector3.new(0.28, 0.28, 0.08), skinDef.accent, Enum.Material.Neon, CFrame.new(0, 0.92, 0) * CFrame.Angles(0, 0, math.rad(45)))
        end
        tip.Parent = model; grip.Parent = model; ring1.Parent = model; ring2.Parent = model
        model.PrimaryPart = shaft
    else
        local base = mkPart("NF_Neck", Vector3.new(0.14, 0.36, 0.14), skinDef.body, Enum.Material.Glass, CFrame.new(0, -0.26, 0))
        base.Transparency = 0.15
        local belly = mkPart("NF_Body", Vector3.new(0.26, 0.48, 0.12), skinDef.body, Enum.Material.Glass, CFrame.new(0, 0.12, 0))
        belly.Transparency = 0.15
        local shard1 = mkPart("NF_ShardA", Vector3.new(0.08, 0.34, 0.04), skinDef.trim, Enum.Material.Neon, CFrame.new(-0.06, 0.42, 0) * CFrame.Angles(0, 0, 0.14))
        local shard2 = mkPart("NF_ShardB", Vector3.new(0.08, 0.28, 0.04), skinDef.accent, Enum.Material.Neon, CFrame.new(0.06, 0.39, 0) * CFrame.Angles(0, 0, -0.14))
        local wrap = mkPart("NF_Wrap", Vector3.new(0.28, 0.08, 0.14), skinDef.accent, Enum.Material.Neon, CFrame.new(0, -0.08, 0))
        shard1.Parent = model; shard2.Parent = model; wrap.Parent = model
        model.PrimaryPart = belly
    end

    return model
end

function Act.ClearClientSkin(tool)
    if not tool then return end
    local rec = Rt.SkinVisuals[tool]
    if rec then
        if rec.folder and rec.folder.Parent then
            pcall(function() rec.folder:Destroy() end)
        end
        if rec.originals then
            for part, _ in pairs(rec.originals) do
                if part and part.Parent and part:IsA("BasePart") then
                    pcall(function() part.LocalTransparencyModifier = 0 end)
                end
            end
        end
        Rt.SkinVisuals[tool] = nil
    end
end

function Act.ApplyClientSkinToTool(tool)
    if not tool or not tool.Parent then return end
    local weapon = iff(tool.Name == "SaimaiBat", "bat", iff(tool.Name == "SaimaiKnife", "knife", nil))
    if not weapon then return end

    local skinId = iff(weapon == "bat", Cfg.SkinBat, Cfg.SkinKnife)
    Act.ClearClientSkin(tool)
    if not skinId or skinId == "default" then return end

    local def = Act.GetSkinDef(weapon, skinId)
    if not def then return end

    local anchor = tool:FindFirstChild("MeshAnchor") or tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart")
    if not anchor or not anchor:IsA("BasePart") then return end

    local originals = {}
    for _, d in ipairs(tool:GetDescendants()) do
        if d:IsA("BasePart") and not string.match(d.Name, "^NF_") then
            originals[d] = true
            pcall(function() d.LocalTransparencyModifier = 1 end)
        end
    end

    local folder = Instance.new("Folder")
    folder.Name = "NF_ClientSkinOverlay"
    folder.Parent = tool

    local visModel = Act.Build3DModel(weapon, def, false)
    local prim = visModel.PrimaryPart or visModel:FindFirstChildWhichIsA("BasePart")
    if prim then
        for _, part in ipairs(visModel:GetChildren()) do
            if part:IsA("BasePart") then
                local rel = prim.CFrame:ToObjectSpace(part.CFrame)
                part.CFrame = anchor.CFrame * rel
                local w = Instance.new("WeldConstraint")
                w.Part0 = anchor
                w.Part1 = part
                w.Parent = part
                part.Anchored = false
                part.Parent = folder
            end
        end
        local pe = Instance.new("ParticleEmitter")
        pe.Rate = 5
        pe.Color = ColorSequence.new(def.accent, def.trim)
        pe.LightEmission = 0.9
        pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) })
        pe.Lifetime = NumberRange.new(0.45, 0.8)
        pe.Speed = NumberRange.new(0.8, 2.2)
        pe.SpreadAngle = Vector2.new(180, 180)
        pe.Parent = prim

        local pl = Instance.new("PointLight")
        pl.Color = def.accent
        pl.Range = 8
        pl.Brightness = 1.6
        pl.Parent = prim
    end
    visModel:Destroy()
    Rt.SkinVisuals[tool] = { folder = folder, originals = originals }
end

function Act.SyncEquippedSkins()
    local ch = Svc.LP.Character
    if not ch then return end
    for _, name in ipairs({ "SaimaiBat", "SaimaiKnife" }) do
        local tool = ch:FindFirstChild(name)
        if tool then Act.ApplyClientSkinToTool(tool) end
    end
end

-- ============================================================
-- 5. MACOS UI PRIMITIVES & SHELL BUILDER (100% SYNCHRONOUS)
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

-- Build ScreenGui root synchronously BEFORE waiting on any game remotes
local sg = Instance.new("ScreenGui")
sg.Name = "NongFinland_SaimaiMacOS"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.DisplayOrder = 100
sg.Parent = getGuiParent()
Rt.UI.SG = sg

-- Toast Container
local toastHolder = Instance.new("Frame")
toastHolder.Name = "ToastHolder"
toastHolder.Size = UDim2.new(0, 270, 0, 260)
toastHolder.Position = UDim2.new(1, -286, 0, 18)
toastHolder.BackgroundTransparency = 1
toastHolder.ZIndex = 65
toastHolder.Parent = sg
local toastList = Instance.new("UIListLayout")
toastList.Padding = UDim.new(0, 8)
toastList.VerticalAlignment = Enum.VerticalAlignment.Top
toastList.SortOrder = Enum.SortOrder.LayoutOrder
toastList.Parent = toastHolder
Rt.UI.ToastHolder = toastHolder

-- Main Window Shell
local BASE_W, BASE_H = 920, 595
local BIG_W,  BIG_H  = 1050, 680

local winRoot = Instance.new("Frame")
winRoot.Name = "WinRoot"
winRoot.Size = UDim2.new(0, BASE_W, 0, BASE_H)
winRoot.AnchorPoint = Vector2.new(0.5, 0.5)
winRoot.Position = UDim2.new(0.5, 0, 0.5, 0)
winRoot.BackgroundColor3 = Pal.BgWin
winRoot.BackgroundTransparency = 0.03
winRoot.BorderSizePixel = 0
winRoot.ClipsDescendants = true
winRoot.Parent = sg
UI.Corner(winRoot, 14)
local winStroke = UI.Stroke(winRoot, Pal.Border, 1.3, 0.15)
UI.RegTheme(function(th) winStroke.Color = th.Accent:Lerp(Pal.Border, 0.55) end)
Rt.UI.WinRoot = winRoot

local uiScaleObj = Instance.new("UIScale")
uiScaleObj.Scale = Cfg.Scale
uiScaleObj.Parent = winRoot
Rt.UI.ScaleObj = uiScaleObj

-- Topbar (macOS 3-Color Traffic Lights + NF Logo + Search + Telemetry + TH/EN)
local topbar = Instance.new("Frame")
topbar.Name = "Topbar"
topbar.Size = UDim2.new(1, 0, 0, 48)
topbar.BackgroundColor3 = Pal.BgSide
topbar.BorderSizePixel = 0
topbar.ZIndex = 4
topbar.Parent = winRoot

local topDiv = Instance.new("Frame")
topDiv.Size = UDim2.new(1, 0, 0, 1)
topDiv.Position = UDim2.new(0, 0, 1, -1)
topDiv.BackgroundColor3 = Pal.Border
topDiv.BorderSizePixel = 0
topDiv.ZIndex = 5
topDiv.Parent = topbar

-- macOS Traffic Lights Container
local macGroup = Instance.new("Frame")
macGroup.Size = UDim2.new(0, 60, 0, 20)
macGroup.Position = UDim2.new(0, 16, 0.5, -10)
macGroup.BackgroundTransparency = 1
macGroup.ZIndex = 6
macGroup.Parent = topbar

local function mkTrafficDot(x, col, sym, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 13, 0, 13)
    b.Position = UDim2.new(0, x, 0.5, -6)
    b.BackgroundColor3 = col
    b.Text = ""
    b.FontFace = safeFont(Enum.FontWeight.Bold)
    b.TextSize = 10
    b.TextColor3 = Color3.fromRGB(30, 16, 16)
    b.BorderSizePixel = 0
    b.AutoButtonColor = false
    b.ZIndex = 7
    b.Parent = macGroup
    UI.Corner(b, 7)
    b.MouseEnter:Connect(function() b.Text = sym end)
    b.MouseLeave:Connect(function() b.Text = "" end)
    b.MouseButton1Click:Connect(cb)
    return b
end

-- Title Emblem + Game Name
local emblem = Instance.new("Frame")
emblem.Size = UDim2.new(0, 26, 0, 26)
emblem.Position = UDim2.new(0, 84, 0.5, -13)
emblem.BorderSizePixel = 0
emblem.ZIndex = 6
emblem.Parent = topbar
UI.Corner(emblem, 7)
UI.RegTheme(function(th) emblem.BackgroundColor3 = th.Accent end)

local embTxt = Instance.new("TextLabel")
embTxt.Size = UDim2.new(1, 0, 1, 0)
embTxt.BackgroundTransparency = 1
embTxt.FontFace = safeFont(Enum.FontWeight.Bold)
embTxt.TextSize = 11
embTxt.TextColor3 = Color3.new(1, 1, 1)
embTxt.Text = "NF"
embTxt.ZIndex = 7
embTxt.Parent = emblem

local titleLbl = Instance.new("TextLabel")
titleLbl.Size = UDim2.new(0, 140, 0, 16)
titleLbl.Position = UDim2.new(0, 118, 0, 8)
titleLbl.BackgroundTransparency = 1
titleLbl.FontFace = safeFont(Enum.FontWeight.Bold)
titleLbl.TextSize = 13
titleLbl.TextColor3 = Pal.Text
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.Text = "Saimai Town"
titleLbl.ZIndex = 6
titleLbl.Parent = topbar

local subTitleLbl = Instance.new("TextLabel")
subTitleLbl.Size = UDim2.new(0, 140, 0, 12)
subTitleLbl.Position = UDim2.new(0, 118, 0, 25)
subTitleLbl.BackgroundTransparency = 1
subTitleLbl.FontFace = safeFont(Enum.FontWeight.SemiBold)
subTitleLbl.TextSize = 9
subTitleLbl.TextXAlignment = Enum.TextXAlignment.Left
subTitleLbl.Text = "NONGFINLAND HUB"
subTitleLbl.ZIndex = 6
subTitleLbl.Parent = topbar
UI.RegTheme(function(th) subTitleLbl.TextColor3 = th.Bright end)

-- Search Box (Center Top)
local searchWrap = Instance.new("Frame")
searchWrap.Size = UDim2.new(0, 230, 0, 30)
searchWrap.AnchorPoint = Vector2.new(0.5, 0.5)
searchWrap.Position = UDim2.new(0.49, 0, 0.5, 0)
searchWrap.BackgroundColor3 = Pal.BgInput
searchWrap.BorderSizePixel = 0
searchWrap.ZIndex = 6
searchWrap.Parent = topbar
UI.Corner(searchWrap, 8)
UI.Stroke(searchWrap, Pal.Border, 1)

local searchIcon = Instance.new("TextLabel")
searchIcon.Size = UDim2.new(0, 24, 1, 0)
searchIcon.BackgroundTransparency = 1
searchIcon.FontFace = safeFont(Enum.FontWeight.Bold)
searchIcon.TextSize = 12
searchIcon.TextColor3 = Pal.Muted
searchIcon.Text = "Q"
searchIcon.ZIndex = 7
searchIcon.Parent = searchWrap

local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, -30, 1, 0)
searchBox.Position = UDim2.new(0, 26, 0, 0)
searchBox.BackgroundTransparency = 1
searchBox.FontFace = safeFont(Enum.FontWeight.Medium)
searchBox.TextSize = 12
searchBox.TextColor3 = Pal.Text
searchBox.PlaceholderColor3 = Pal.Muted
searchBox.TextXAlignment = Enum.TextXAlignment.Left
searchBox.ClearTextOnFocus = false
searchBox.Text = ""
searchBox.ZIndex = 7
searchBox.Parent = searchWrap
UI.RegLocale(function() searchBox.PlaceholderText = tr("searchPh") end)
searchBox:GetPropertyChangedSignal("Text"):Connect(function()
    Rt.SearchQuery = searchBox.Text or ""
    UI.FilterSearch()
end)

-- Right Topbar Pills: Live Telemetry + ONLINE + TH/EN
local topStats = Instance.new("TextLabel")
topStats.Size = UDim2.new(0, 118, 0, 26)
topStats.Position = UDim2.new(1, -280, 0.5, -13)
topStats.BackgroundTransparency = 1
topStats.FontFace = safeFont(Enum.FontWeight.SemiBold)
topStats.TextSize = 11
topStats.TextColor3 = Pal.Sub
topStats.TextXAlignment = Enum.TextXAlignment.Right
topStats.Text = "~ 144 FPS • 40 ms"
topStats.ZIndex = 6
topStats.Parent = topbar
Rt.StatLabels.Top = topStats

local onlinePill = Instance.new("Frame")
onlinePill.Size = UDim2.new(0, 84, 0, 26)
onlinePill.Position = UDim2.new(1, -152, 0.5, -13)
onlinePill.BackgroundColor3 = Color3.fromRGB(14, 34, 24)
onlinePill.BorderSizePixel = 0
onlinePill.ZIndex = 6
onlinePill.Parent = topbar
UI.Corner(onlinePill, 13)
UI.Stroke(onlinePill, Pal.Green, 1, 0.45)

local onlineLbl = Instance.new("TextLabel")
onlineLbl.Size = UDim2.new(1, 0, 1, 0)
onlineLbl.BackgroundTransparency = 1
onlineLbl.FontFace = safeFont(Enum.FontWeight.Bold)
onlineLbl.TextSize = 10
onlineLbl.TextColor3 = Pal.Green
onlineLbl.Text = "● ONLINE"
onlineLbl.ZIndex = 7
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
langBtn.ZIndex = 6
langBtn.Parent = topbar
UI.Corner(langBtn, 8)
UI.Stroke(langBtn, Pal.Border, 1)
UI.RegLocale(function() langBtn.Text = iff(Cfg.Lang == "TH", "TH", "EN") end)
langBtn.MouseButton1Click:Connect(function()
    Cfg.Lang = iff(Cfg.Lang == "EN", "TH", "EN")
    UI.RefreshLocale()
    Act.Notify(iff(Cfg.Lang == "TH", "ภาษา: ไทย", "Language: English"))
end)

-- Drag window from Topbar
do
    local dragging, dragStart, startPos
    topbar.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = inp.Position
            startPos = winRoot.Position
        end
    end)
    table.insert(Rt.Conns, Svc.UIS.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local d = inp.Position - dragStart
            local sc = math.max(uiScaleObj.Scale, 0.5)
            winRoot.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X / sc, startPos.Y.Scale, startPos.Y.Offset + d.Y / sc)
        end
    end))
    table.insert(Rt.Conns, Svc.UIS.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
end

-- Left Sidebar + Bottom User Profile Card
local leftSide = Instance.new("Frame")
leftSide.Name = "LeftSidebar"
leftSide.Size = UDim2.new(0, 174, 1, -48)
leftSide.Position = UDim2.new(0, 0, 0, 48)
leftSide.BackgroundColor3 = Pal.BgSide
leftSide.BorderSizePixel = 0
leftSide.ZIndex = 3
leftSide.Parent = winRoot

local leftDiv = Instance.new("Frame")
leftDiv.Size = UDim2.new(0, 1, 1, 0)
leftDiv.Position = UDim2.new(1, -1, 0, 0)
leftDiv.BackgroundColor3 = Pal.Border
leftDiv.BorderSizePixel = 0
leftDiv.Parent = leftSide

local tabScroll = Instance.new("ScrollingFrame")
tabScroll.Size = UDim2.new(1, -12, 1, -96)
tabScroll.Position = UDim2.new(0, 6, 0, 10)
tabScroll.BackgroundTransparency = 1
tabScroll.BorderSizePixel = 0
tabScroll.ScrollBarThickness = 2
tabScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
tabScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
tabScroll.ZIndex = 4
tabScroll.Parent = leftSide
local tabLayout = Instance.new("UIListLayout")
tabLayout.Padding = UDim.new(0, 5)
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Parent = tabScroll
tabLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    tabScroll.CanvasSize = UDim2.new(0, 0, 0, tabLayout.AbsoluteContentSize.Y + 8)
end)

-- User Avatar Profile Card (Bottom Left)
local profCard = Instance.new("TextButton")
profCard.Size = UDim2.new(1, -16, 0, 52)
profCard.Position = UDim2.new(0, 8, 1, -78)
profCard.BackgroundColor3 = Pal.BgCard
profCard.BorderSizePixel = 0
profCard.Text = ""
profCard.AutoButtonColor = false
profCard.ZIndex = 4
profCard.Parent = leftSide
UI.Corner(profCard, 10)
UI.Stroke(profCard, Pal.Border, 1)

local profImg = Instance.new("ImageLabel")
profImg.Size = UDim2.new(0, 34, 0, 34)
profImg.Position = UDim2.new(0, 9, 0.5, -17)
profImg.BackgroundColor3 = Pal.BgPanel
profImg.BorderSizePixel = 0
profImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(Svc.LP.UserId) .. "&w=100&h=100"
profImg.ZIndex = 5
profImg.Parent = profCard
UI.Corner(profImg, 17)
local profRing = UI.Stroke(profImg, Pal.Green, 1.5)

local profDot = Instance.new("Frame")
profDot.Size = UDim2.new(0, 9, 0, 9)
profDot.Position = UDim2.new(0, 34, 0.5, 9)
profDot.BackgroundColor3 = Pal.Green
profDot.BorderSizePixel = 0
profDot.ZIndex = 6
profDot.Parent = profCard
UI.Corner(profDot, 5)
UI.Stroke(profDot, Pal.BgCard, 1.5)

local profName = Instance.new("TextLabel")
profName.Size = UDim2.new(1, -66, 0, 16)
profName.Position = UDim2.new(0, 50, 0, 9)
profName.BackgroundTransparency = 1
profName.FontFace = safeFont(Enum.FontWeight.Bold)
profName.TextSize = 11
profName.TextColor3 = Pal.Text
profName.TextXAlignment = Enum.TextXAlignment.Left
profName.TextTruncate = Enum.TextTruncate.AtEnd
profName.Text = Svc.LP.DisplayName or Svc.LP.Name
profName.ZIndex = 5
profName.Parent = profCard

local profUp = Instance.new("TextLabel")
profUp.Size = UDim2.new(1, -66, 0, 13)
profUp.Position = UDim2.new(0, 50, 0, 27)
profUp.BackgroundTransparency = 1
profUp.FontFace = safeFont(Enum.FontWeight.Medium)
profUp.TextSize = 10
profUp.TextColor3 = Pal.Sub
profUp.TextXAlignment = Enum.TextXAlignment.Left
profUp.Text = "0m 00s"
profUp.ZIndex = 5
profUp.Parent = profCard
Rt.StatLabels.ProfileTime = profUp

local profChev = Instance.new("TextLabel")
profChev.Size = UDim2.new(0, 16, 1, 0)
profChev.Position = UDim2.new(1, -18, 0, 0)
profChev.BackgroundTransparency = 1
profChev.FontFace = safeFont(Enum.FontWeight.Bold)
profChev.TextSize = 13
profChev.TextColor3 = Pal.Muted
profChev.Text = ">"
profChev.ZIndex = 5
profChev.Parent = profCard

local footLbl = Instance.new("TextLabel")
footLbl.Size = UDim2.new(1, -16, 0, 16)
footLbl.Position = UDim2.new(0, 10, 1, -20)
footLbl.BackgroundTransparency = 1
footLbl.FontFace = safeFont(Enum.FontWeight.SemiBold)
footLbl.TextSize = 10
footLbl.TextColor3 = Pal.Muted
footLbl.TextXAlignment = Enum.TextXAlignment.Left
footLbl.Text = "• NongFinland OS"
footLbl.ZIndex = 4
footLbl.Parent = leftSide
UI.RegTheme(function(th)
    footLbl.TextColor3 = th.Bright:Lerp(Pal.Muted, 0.5)
    profRing.Color = th.Accent
end)

-- Right Quick Info & Live Stats Sidebar
local rightSide = Instance.new("Frame")
rightSide.Name = "RightSidebar"
rightSide.Size = UDim2.new(0, 212, 1, -48)
rightSide.Position = UDim2.new(1, -212, 0, 48)
rightSide.BackgroundColor3 = Pal.BgSide
rightSide.BorderSizePixel = 0
rightSide.ZIndex = 3
rightSide.Parent = winRoot

local rightDiv = Instance.new("Frame")
rightDiv.Size = UDim2.new(0, 1, 1, 0)
rightDiv.BackgroundColor3 = Pal.Border
rightDiv.BorderSizePixel = 0
rightDiv.Parent = rightSide

local rightLayout = Instance.new("UIListLayout")
rightLayout.Padding = UDim.new(0, 10)
rightLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
rightLayout.SortOrder = Enum.SortOrder.LayoutOrder
rightLayout.Parent = rightSide
UI.Pad(rightSide, 10, 10, 12, 12)

local function mkSideCard(h, order)
    local c = Instance.new("Frame")
    c.Size = UDim2.new(1, 0, 0, h)
    c.BackgroundColor3 = Pal.BgPanel
    c.BorderSizePixel = 0
    c.LayoutOrder = order
    c.ZIndex = 4
    c.Parent = rightSide
    UI.Corner(c, 10)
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
    kLbl.ZIndex = 5
    kLbl.Parent = parent
    UI.RegLocale(function() kLbl.Text = tr(keyI18n) end)

    local vLbl = Instance.new("TextLabel")
    vLbl.Size = iff(isBadge, UDim2.new(0, 74, 0, 18), UDim2.new(0.52, 0, 0, 18))
    vLbl.Position = iff(isBadge, UDim2.new(1, -74, 0, y), UDim2.new(0.48, 0, 0, y))
    vLbl.BackgroundTransparency = iff(isBadge, 0, 1)
    vLbl.BackgroundColor3 = Color3.fromRGB(16, 40, 50)
    vLbl.FontFace = safeFont(Enum.FontWeight.Bold)
    vLbl.TextSize = 11
    vLbl.TextColor3 = iff(isBadge, Pal.Cyan, Pal.Text)
    vLbl.TextXAlignment = iff(isBadge, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right)
    vLbl.Text = valInit
    vLbl.ZIndex = 5
    vLbl.Parent = parent
    if isBadge then
        UI.Corner(vLbl, 5)
        UI.Stroke(vLbl, Pal.Cyan, 1, 0.5)
    end
    return vLbl
end

-- Quick Info Card
local qCard = mkSideCard(126, 1)
local qHead = Instance.new("TextLabel")
qHead.Size = UDim2.new(1, 0, 0, 18)
qHead.BackgroundTransparency = 1
qHead.FontFace = safeFont(Enum.FontWeight.Bold)
qHead.TextSize = 12
qHead.TextColor3 = Pal.Text
qHead.TextXAlignment = Enum.TextXAlignment.Left
qHead.ZIndex = 5
qHead.Parent = qCard
UI.RegLocale(function() qHead.Text = "ⓘ  " .. tr("quickInfo") end)

mkStatRow(qCard, 26, "gameLbl", "Saimai Town", false)
Rt.StatLabels.Weapon = mkStatRow(qCard, 49, "weaponLbl", "Fist", false)
Rt.StatLabels.Preset = mkStatRow(qCard, 72, "presetLbl", Cfg.Preset, true)
Rt.StatLabels.Status = mkStatRow(qCard, 95, "statusLbl", "● Standby", false)

-- Live Stats Card
local sCard = mkSideCard(126, 2)
local sHead = Instance.new("TextLabel")
sHead.Size = UDim2.new(1, 0, 0, 18)
sHead.BackgroundTransparency = 1
sHead.FontFace = safeFont(Enum.FontWeight.Bold)
sHead.TextSize = 12
sHead.TextColor3 = Pal.Text
sHead.TextXAlignment = Enum.TextXAlignment.Left
sHead.ZIndex = 5
sHead.Parent = sCard
UI.RegLocale(function() sHead.Text = "∿  " .. tr("liveStats") end)

Rt.StatLabels.FPS    = mkStatRow(sCard, 26, "fpsLbl",    "144", false)
Rt.StatLabels.Ping   = mkStatRow(sCard, 49, "pingLbl",   "40 ms", false)
Rt.StatLabels.Uptime = mkStatRow(sCard, 72, "uptimeLbl", "0m 00s", false)
Rt.StatLabels.Nonce  = mkStatRow(sCard, 95, "nonceLbl",  "Waiting", false)
Rt.StatLabels.FPS.TextColor3 = Pal.Green
Rt.StatLabels.Ping.TextColor3 = Pal.Green

-- Quick Skin Shortcut Card
local skinQuick = mkSideCard(78, 3)
local sqHead = Instance.new("TextLabel")
sqHead.Size = UDim2.new(1, 0, 0, 16)
sqHead.BackgroundTransparency = 1
sqHead.FontFace = safeFont(Enum.FontWeight.Bold)
sqHead.TextSize = 11
sqHead.TextColor3 = Pal.Text
sqHead.TextXAlignment = Enum.TextXAlignment.Left
sqHead.ZIndex = 5
sqHead.Parent = skinQuick
UI.RegLocale(function() sqHead.Text = "◆  " .. tr("skinsCardLbl") end)

Rt.StatLabels.SkinBat   = mkStatRow(skinQuick, 22, "tabBat",   Act.GetSkinDef("bat", Cfg.SkinBat).name, false)
Rt.StatLabels.SkinKnife = mkStatRow(skinQuick, 42, "tabKnife", Act.GetSkinDef("knife", Cfg.SkinKnife).name, false)

-- Quote Card
local quoteCard = mkSideCard(94, 4)
local qMark = Instance.new("TextLabel")
qMark.Size = UDim2.new(0, 24, 0, 18)
qMark.BackgroundTransparency = 1
qMark.FontFace = safeFont(Enum.FontWeight.Bold)
qMark.TextSize = 18
qMark.TextColor3 = Pal.Red
qMark.TextXAlignment = Enum.TextXAlignment.Left
qMark.Text = "“"
qMark.ZIndex = 5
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
qBody.ZIndex = 5
qBody.Parent = quoteCard
UI.RegLocale(function() qBody.Text = tr("quoteText") end)

local qAuthor = Instance.new("TextLabel")
qAuthor.Size = UDim2.new(1, 0, 0, 16)
qAuthor.Position = UDim2.new(0, 0, 1, -16)
qAuthor.BackgroundTransparency = 1
qAuthor.FontFace = safeFont(Enum.FontWeight.Bold)
qAuthor.TextSize = 11
qAuthor.TextXAlignment = Enum.TextXAlignment.Right
qAuthor.ZIndex = 5
qAuthor.Parent = quoteCard
UI.RegLocale(function() qAuthor.Text = tr("quoteBy") end)
UI.RegTheme(function(th) qAuthor.TextColor3 = th.Accent end)

-- Center Main Content Holder
local centerWrap = Instance.new("Frame")
centerWrap.Name = "CenterWrap"
centerWrap.Size = UDim2.new(1, -(174 + 212), 1, -48)
centerWrap.Position = UDim2.new(0, 174, 0, 48)
centerWrap.BackgroundColor3 = Pal.BgWin
centerWrap.BorderSizePixel = 0
centerWrap.ZIndex = 3
centerWrap.Parent = winRoot

-- Floating Avatar Orb (when minimized via macOS Red or ToggleKey)
local orb = Instance.new("TextButton")
orb.Name = "FloatingOrb"
orb.Size = UDim2.new(0, 52, 0, 52)
orb.Position = UDim2.new(0, 22, 0.5, -26)
orb.BackgroundColor3 = Pal.BgSide
orb.Text = ""
orb.AutoButtonColor = false
orb.Visible = false
orb.ZIndex = 90
orb.Parent = sg
UI.Corner(orb, 26)
local orbStroke = UI.Stroke(orb, Pal.Red, 2)
UI.RegTheme(function(th) orbStroke.Color = th.Accent end)

local orbAvatar = Instance.new("ImageLabel")
orbAvatar.Size = UDim2.new(1, -6, 1, -6)
orbAvatar.Position = UDim2.new(0, 3, 0, 3)
orbAvatar.BackgroundTransparency = 1
orbAvatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(Svc.LP.UserId) .. "&w=100&h=100"
orbAvatar.ZIndex = 91
orbAvatar.Parent = orb
UI.Corner(orbAvatar, 23)

local function setMinimized(state)
    Rt.Minimized = state
    winRoot.Visible = not state
    orb.Visible = state
end

local function setFolded(state)
    Rt.Folded = state
    local targetH = iff(state, 48, iff(Rt.Maximized, BIG_H, BASE_H))
    local targetW = iff(Rt.Maximized, BIG_W, BASE_W)
    leftSide.Visible = not state
    centerWrap.Visible = not state
    rightSide.Visible = not state
    Svc.TS:Create(winRoot, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, targetW, 0, targetH),
    }):Play()
    if state then Act.Notify(tr("foldTip")) end
end

local function toggleZoom()
    if Rt.Folded then setFolded(false) end
    Rt.Maximized = not Rt.Maximized
    local targetW = iff(Rt.Maximized, BIG_W, BASE_W)
    local targetH = iff(Rt.Maximized, BIG_H, BASE_H)
    Svc.TS:Create(winRoot, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, targetW, 0, targetH),
    }):Play()
end

mkTrafficDot(0,  Pal.MacRed,    "×", function() setMinimized(true) end)
mkTrafficDot(20, Pal.MacYellow, "–", function() setFolded(not Rt.Folded) end)
mkTrafficDot(40, Pal.MacGreen,  "+", function() toggleZoom() end)

-- Draggable Orb with click/drag threshold
do
    local dragOrb, orbStart, orbOrigin, moved
    orb.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragOrb = true
            moved = false
            orbStart = inp.Position
            orbOrigin = orb.Position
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

-- Corner Resize Grip (Bottom Right)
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
            res = true
            rStart = inp.Position
            rSize = winRoot.AbsoluteSize
        end
    end)
    table.insert(Rt.Conns, Svc.UIS.InputChanged:Connect(function(inp)
        if res and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local d = inp.Position - rStart
            local sc = math.max(uiScaleObj.Scale, 0.5)
            winRoot.Size = UDim2.new(0, math.clamp(rSize.X / sc + d.X / sc, 760, 1280), 0, math.clamp(rSize.Y / sc + d.Y / sc, 460, 880))
        end
    end))
    table.insert(Rt.Conns, Svc.UIS.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            res = false
        end
    end))
end

-- ============================================================
-- 6. PAGE & WIDGET FACTORIES
-- ============================================================
local function selectTab(id)
    Rt.ActiveTab = id
    for k, t in pairs(Rt.Tabs) do
        local on = (k == id)
        t.page.Visible = on
        t.bar.Visible = on
        Svc.TS:Create(t.btn, TweenInfo.new(0.15), {
            BackgroundTransparency = iff(on, 0.85, 1),
        }):Play()
        t.lbl.TextColor3 = iff(on, Pal.Text, Pal.Sub)
        t.ico.TextColor3 = iff(on, Rt.ThemeNow.Bright, Pal.Muted)
    end
end

profCard.MouseButton1Click:Connect(function() selectTab("settings") end)

local function createTab(id, icoTxt, labelKey, descKey, order)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -4, 0, 38)
    btn.BackgroundColor3 = Rt.ThemeNow.Accent
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.LayoutOrder = order
    btn.ZIndex = 5
    btn.Parent = tabScroll
    UI.Corner(btn, 8)
    UI.RegTheme(function(th) btn.BackgroundColor3 = th.Accent end)

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(0, 3, 0, 20)
    bar.Position = UDim2.new(0, 0, 0.5, -10)
    bar.BorderSizePixel = 0
    bar.Visible = false
    bar.ZIndex = 6
    bar.Parent = btn
    UI.Corner(bar, 2)
    UI.RegTheme(function(th) bar.BackgroundColor3 = th.Accent end)

    local ico = Instance.new("TextLabel")
    ico.Size = UDim2.new(0, 26, 1, 0)
    ico.Position = UDim2.new(0, 8, 0, 0)
    ico.BackgroundTransparency = 1
    ico.FontFace = safeFont(Enum.FontWeight.Bold)
    ico.TextSize = 13
    ico.TextColor3 = Pal.Muted
    ico.Text = icoTxt
    ico.ZIndex = 6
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
    lbl.ZIndex = 6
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
    page.ZIndex = 4
    page.Parent = centerWrap

    local pLayout = Instance.new("UIListLayout")
    pLayout.Padding = UDim.new(0, 8)
    pLayout.SortOrder = Enum.SortOrder.LayoutOrder
    pLayout.Parent = page
    UI.Pad(page, 14, 14, 12, 16)
    pLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        page.CanvasSize = UDim2.new(0, 0, 0, pLayout.AbsoluteContentSize.Y + 26)
    end)

    -- Shared Welcome Banner (visible on active page top, matches screenshot!)
    if id == "bat" then
        local ban = Instance.new("Frame")
        ban.Size = UDim2.new(1, -6, 0, 78)
        ban.BackgroundColor3 = Pal.BgCard
        ban.BorderSizePixel = 0
        ban.LayoutOrder = 1
        ban.ZIndex = 5
        ban.Parent = page
        UI.Corner(ban, 10)
        local bStroke = UI.Stroke(ban, Pal.Border, 1)
        UI.RegTheme(function(th) bStroke.Color = th.Accent:Lerp(Pal.Border, 0.5) end)

        local bGrad = Instance.new("UIGradient")
        bGrad.Rotation = 15
        bGrad.Color = ColorSequence.new(Color3.fromRGB(48, 16, 28), Pal.BgCard)
        bGrad.Parent = ban
        UI.RegTheme(function(th)
            bGrad.Color = ColorSequence.new(th.Deep:Lerp(Pal.BgCard, 0.55), Pal.BgCard)
        end)

        local lg = Instance.new("Frame")
        lg.Size = UDim2.new(0, 42, 0, 42)
        lg.Position = UDim2.new(0, 16, 0.5, -21)
        lg.BackgroundColor3 = Rt.ThemeNow.Accent
        lg.BorderSizePixel = 0
        lg.ZIndex = 6
        lg.Parent = ban
        UI.Corner(lg, 10)
        UI.RegTheme(function(th) lg.BackgroundColor3 = th.Accent end)

        local lgt = Instance.new("TextLabel")
        lgt.Size = UDim2.new(1, 0, 1, 0)
        lgt.BackgroundTransparency = 1
        lgt.FontFace = safeFont(Enum.FontWeight.Bold)
        lgt.TextSize = 16
        lgt.TextColor3 = Color3.new(1, 1, 1)
        lgt.Text = "NF"
        lgt.ZIndex = 7
        lgt.Parent = lg

        local h1 = Instance.new("TextLabel")
        h1.Size = UDim2.new(0, 210, 0, 22)
        h1.Position = UDim2.new(0, 70, 0, 16)
        h1.BackgroundTransparency = 1
        h1.FontFace = safeFont(Enum.FontWeight.Bold)
        h1.TextSize = 16
        h1.TextColor3 = Pal.Text
        h1.TextXAlignment = Enum.TextXAlignment.Left
        h1.Text = "NongFinland Hub"
        h1.ZIndex = 6
        h1.Parent = ban

        local h2 = Instance.new("TextLabel")
        h2.Size = UDim2.new(0, 210, 0, 14)
        h2.Position = UDim2.new(0, 70, 0, 40)
        h2.BackgroundTransparency = 1
        h2.FontFace = safeFont(Enum.FontWeight.SemiBold)
        h2.TextSize = 10
        h2.TextXAlignment = Enum.TextXAlignment.Left
        h2.ZIndex = 6
        h2.Parent = ban
        UI.RegLocale(function() h2.Text = tr("bannerSub") end)
        UI.RegTheme(function(th) h2.TextColor3 = th.Bright end)

        local rBox = Instance.new("Frame")
        rBox.Size = UDim2.new(0, 214, 0, 52)
        rBox.Position = UDim2.new(1, -226, 0.5, -26)
        rBox.BackgroundColor3 = Pal.BgPanel
        rBox.BackgroundTransparency = 0.2
        rBox.BorderSizePixel = 0
        rBox.ZIndex = 6
        rBox.Parent = ban
        UI.Corner(rBox, 8)
        UI.Stroke(rBox, Pal.Border, 1)

        local r1 = Instance.new("TextLabel")
        r1.Size = UDim2.new(1, -18, 0, 15)
        r1.Position = UDim2.new(0, 10, 0, 7)
        r1.BackgroundTransparency = 1
        r1.FontFace = safeFont(Enum.FontWeight.Bold)
        r1.TextSize = 11
        r1.TextColor3 = Pal.Text
        r1.TextXAlignment = Enum.TextXAlignment.Left
        r1.ZIndex = 7
        r1.Parent = rBox
        UI.RegLocale(function() r1.Text = "🛡  " .. tr("readyTitle") end)

        local r2 = Instance.new("TextLabel")
        r2.Size = UDim2.new(1, -18, 0, 24)
        r2.Position = UDim2.new(0, 10, 0, 23)
        r2.BackgroundTransparency = 1
        r2.FontFace = safeFont(Enum.FontWeight.Regular)
        r2.TextSize = 9
        r2.TextColor3 = Pal.Sub
        r2.TextXAlignment = Enum.TextXAlignment.Left
        r2.TextWrapped = true
        r2.ZIndex = 7
        r2.Parent = rBox
        UI.RegLocale(function() r2.Text = tr("readyDesc") end)
    end

    -- Hero Card per Tab
    local hero = Instance.new("Frame")
    hero.Size = UDim2.new(1, -6, 0, 56)
    hero.BackgroundColor3 = Pal.BgPanel
    hero.BorderSizePixel = 0
    hero.LayoutOrder = 2
    hero.ZIndex = 5
    hero.Parent = page
    UI.Corner(hero, 10)
    UI.Stroke(hero, Pal.Border, 1)

    local hBar = Instance.new("Frame")
    hBar.Size = UDim2.new(0, 4, 0, 28)
    hBar.Position = UDim2.new(0, 0, 0.5, -14)
    hBar.BorderSizePixel = 0
    hBar.ZIndex = 6
    hBar.Parent = hero
    UI.Corner(hBar, 2)
    UI.RegTheme(function(th) hBar.BackgroundColor3 = th.Accent end)

    local hIco = Instance.new("Frame")
    hIco.Size = UDim2.new(0, 32, 0, 32)
    hIco.Position = UDim2.new(0, 14, 0.5, -16)
    hIco.BackgroundColor3 = Pal.BgCard
    hIco.BorderSizePixel = 0
    hIco.ZIndex = 6
    hIco.Parent = hero
    UI.Corner(hIco, 8)
    UI.Stroke(hIco, Pal.Border, 1)

    local hIcoTxt = Instance.new("TextLabel")
    hIcoTxt.Size = UDim2.new(1, 0, 1, 0)
    hIcoTxt.BackgroundTransparency = 1
    hIcoTxt.FontFace = safeFont(Enum.FontWeight.Bold)
    hIcoTxt.TextSize = 14
    hIcoTxt.Text = icoTxt
    hIcoTxt.ZIndex = 7
    hIcoTxt.Parent = hIco
    UI.RegTheme(function(th) hIcoTxt.TextColor3 = th.Bright end)

    local hTit = Instance.new("TextLabel")
    hTit.Size = UDim2.new(1, -130, 0, 18)
    hTit.Position = UDim2.new(0, 56, 0, 10)
    hTit.BackgroundTransparency = 1
    hTit.FontFace = safeFont(Enum.FontWeight.Bold)
    hTit.TextSize = 13
    hTit.TextColor3 = Pal.Text
    hTit.TextXAlignment = Enum.TextXAlignment.Left
    hTit.ZIndex = 6
    hTit.Parent = hero
    UI.RegLocale(function() hTit.Text = tr(labelKey) end)

    local hSub = Instance.new("TextLabel")
    hSub.Size = UDim2.new(1, -130, 0, 14)
    hSub.Position = UDim2.new(0, 56, 0, 30)
    hSub.BackgroundTransparency = 1
    hSub.FontFace = safeFont(Enum.FontWeight.Regular)
    hSub.TextSize = 10
    hSub.TextColor3 = Pal.Sub
    hSub.TextXAlignment = Enum.TextXAlignment.Left
    hSub.ZIndex = 6
    hSub.Parent = hero
    UI.RegLocale(function() hSub.Text = tr(descKey) end)

    local hLine = Instance.new("Frame")
    hLine.Size = UDim2.new(0, 44, 0, 2)
    hLine.Position = UDim2.new(1, -58, 0.5, -1)
    hLine.BorderSizePixel = 0
    hLine.ZIndex = 6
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
    sec.ZIndex = 5
    sec.Parent = page
    UI.Corner(sec, 8)
    local sGrad = Instance.new("UIGradient")
    sGrad.Color = ColorSequence.new(Color3.fromRGB(40, 18, 28), Pal.BgPanel)
    sGrad.Parent = sec
    UI.RegTheme(function(th) sGrad.Color = ColorSequence.new(th.Deep:Lerp(Pal.BgPanel, 0.58), Pal.BgPanel) end)

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(0, 3, 0, 16)
    bar.Position = UDim2.new(0, 8, 0.5, -8)
    bar.BorderSizePixel = 0
    bar.ZIndex = 6
    bar.Parent = sec
    UI.Corner(bar, 2)
    UI.RegTheme(function(th) bar.BackgroundColor3 = th.Accent end)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -30, 1, 0)
    lbl.Position = UDim2.new(0, 18, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.FontFace = safeFont(Enum.FontWeight.Bold)
    lbl.TextSize = 12
    lbl.TextColor3 = Pal.Text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 6
    lbl.Parent = sec
    UI.RegLocale(function() lbl.Text = iff(Cfg.Lang == "TH", titleTH, titleEN) end)
    return sec
end

local function mkBaseRow(page, h, order, tEN, tTH, dEN, dTH)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, -6, 0, h)
    row.BackgroundColor3 = Pal.BgCard
    row.BorderSizePixel = 0
    row.Text = ""
    row.AutoButtonColor = false
    row.LayoutOrder = order or 10
    row.ZIndex = 5
    row.Parent = page
    UI.Corner(row, 9)
    UI.Stroke(row, Pal.Border, 1)

    row.MouseEnter:Connect(function() row.BackgroundColor3 = Pal.BgCardHov end)
    row.MouseLeave:Connect(function() row.BackgroundColor3 = Pal.BgCard end)

    local box = Instance.new("Frame")
    box.Size = UDim2.new(0, 28, 0, 28)
    box.Position = UDim2.new(0, 12, 0.5, -14)
    box.BackgroundColor3 = Pal.BgPanel
    box.BorderSizePixel = 0
    box.ZIndex = 6
    box.Parent = row
    UI.Corner(box, 7)
    local bStroke = UI.Stroke(box, Pal.Border, 1)
    UI.RegTheme(function(th) bStroke.Color = th.Accent:Lerp(Pal.Border, 0.55) end)

    local sym = Instance.new("TextLabel")
    sym.Size = UDim2.new(1, 0, 1, 0)
    sym.BackgroundTransparency = 1
    sym.FontFace = safeFont(Enum.FontWeight.Bold)
    sym.TextSize = 12
    sym.Text = "◇"
    sym.ZIndex = 7
    sym.Parent = box
    UI.RegTheme(function(th) sym.TextColor3 = th.Bright end)

    local tl = Instance.new("TextLabel")
    tl.Size = UDim2.new(1, -130, 0, 16)
    tl.Position = UDim2.new(0, 50, 0, iff(dEN ~= "", 9, 17))
    tl.BackgroundTransparency = 1
    tl.FontFace = safeFont(Enum.FontWeight.Bold)
    tl.TextSize = 12
    tl.TextColor3 = Pal.Text
    tl.TextXAlignment = Enum.TextXAlignment.Left
    tl.ZIndex = 6
    tl.Parent = row
    UI.RegLocale(function() tl.Text = iff(Cfg.Lang == "TH", tTH, tEN) end)

    if dEN ~= "" then
        local dl = Instance.new("TextLabel")
        dl.Size = UDim2.new(1, -130, 0, 13)
        dl.Position = UDim2.new(0, 50, 0, 27)
        dl.BackgroundTransparency = 1
        dl.FontFace = safeFont(Enum.FontWeight.Regular)
        dl.TextSize = 10
        dl.TextColor3 = Pal.Sub
        dl.TextXAlignment = Enum.TextXAlignment.Left
        dl.TextTruncate = Enum.TextTruncate.AtEnd
        dl.ZIndex = 6
        dl.Parent = row
        UI.RegLocale(function() dl.Text = iff(Cfg.Lang == "TH", dTH, dEN) end)
    end

    table.insert(Rt.SearchRows, { obj = row, keys = tEN .. " " .. tTH .. " " .. dEN .. " " .. dTH })
    return row
end

function UI.AddToggle(page, cfgKey, tEN, tTH, dEN, dTH, order, cb)
    local row = mkBaseRow(page, 50, order, tEN, tTH, dEN, dTH)

    local track = Instance.new("Frame")
    track.Size = UDim2.new(0, 40, 0, 20)
    track.Position = UDim2.new(1, -54, 0.5, -10)
    track.BackgroundColor3 = Pal.BgPanel
    track.BorderSizePixel = 0
    track.ZIndex = 6
    track.Parent = row
    UI.Corner(track, 10)
    UI.Stroke(track, Pal.Border, 1)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.Position = UDim2.new(0, 3, 0.5, -7)
    knob.BackgroundColor3 = Pal.Text
    knob.BorderSizePixel = 0
    knob.ZIndex = 7
    knob.Parent = track
    UI.Corner(knob, 7)

    local function render(anim)
        local on = Cfg[cfgKey] == true
        local tCol = iff(on, Rt.ThemeNow.Accent, Pal.BgPanel)
        local kPos = iff(on, UDim2.new(1, -17, 0.5, -7), UDim2.new(0, 3, 0.5, -7))
        if anim then
            Svc.TS:Create(track, TweenInfo.new(0.15), { BackgroundColor3 = tCol }):Play()
            Svc.TS:Create(knob,  TweenInfo.new(0.15), { Position = kPos }):Play()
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
    row.BorderSizePixel = 0
    row.LayoutOrder = order or 10
    row.ZIndex = 5
    row.Parent = page
    UI.Corner(row, 9)
    UI.Stroke(row, Pal.Border, 1)

    local tl = Instance.new("TextLabel")
    tl.Size = UDim2.new(1, -110, 0, 16)
    tl.Position = UDim2.new(0, 14, 0, 10)
    tl.BackgroundTransparency = 1
    tl.FontFace = safeFont(Enum.FontWeight.Bold)
    tl.TextSize = 12
    tl.TextColor3 = Pal.Text
    tl.TextXAlignment = Enum.TextXAlignment.Left
    tl.ZIndex = 6
    tl.Parent = row
    UI.RegLocale(function() tl.Text = iff(Cfg.Lang == "TH", tTH, tEN) end)

    local badge = Instance.new("TextLabel")
    badge.Size = UDim2.new(0, 56, 0, 20)
    badge.Position = UDim2.new(1, -68, 0, 8)
    badge.BackgroundColor3 = Pal.BgPanel
    badge.FontFace = safeFont(Enum.FontWeight.Bold)
    badge.TextSize = 11
    badge.TextColor3 = Pal.Text
    badge.ZIndex = 6
    badge.Parent = row
    UI.Corner(badge, 6)
    UI.Stroke(badge, Pal.Border, 1)

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -28, 0, 5)
    track.Position = UDim2.new(0, 14, 0, 42)
    track.BackgroundColor3 = Pal.BgPanel
    track.BorderSizePixel = 0
    track.ZIndex = 6
    track.Parent = row
    UI.Corner(track, 3)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0.5, 0, 1, 0)
    fill.BorderSizePixel = 0
    fill.ZIndex = 7
    fill.Parent = track
    UI.Corner(fill, 3)
    UI.RegTheme(function(th) fill.BackgroundColor3 = th.Accent end)

    local thumb = Instance.new("Frame")
    thumb.Size = UDim2.new(0, 14, 0, 14)
    thumb.AnchorPoint = Vector2.new(0.5, 0.5)
    thumb.BackgroundColor3 = Pal.Text
    thumb.BorderSizePixel = 0
    thumb.ZIndex = 8
    thumb.Parent = track
    UI.Corner(thumb, 7)

    local function fmtVal(v)
        if step and step < 1 then
            return string.format("%.1f", v) .. (suffix or "")
        end
        return tostring(math.floor(v + 0.5)) .. (suffix or "")
    end

    local function setVal(v, skipCb)
        if step and step > 0 then
            v = math.floor(v / step + 0.5) * step
        end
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
    hit.ZIndex = 9
    hit.Parent = row

    local sliding = false
    local function upd(inp)
        local rel = math.clamp((inp.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        setVal(minV + (maxV - minV) * rel, false)
    end
    hit.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            upd(inp)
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
    arr.TextColor3 = Pal.Sub
    arr.Text = "→"
    arr.ZIndex = 6
    arr.Parent = row
    row.MouseButton1Click:Connect(function() if cb then pcall(cb, row) end end)
    return row
end

-- ============================================================
-- 7. WEAPON SKINS MODAL & BAT PREVIEW SELECTOR MODAL
-- ============================================================
local modalBackdrop = Instance.new("TextButton")
modalBackdrop.Name = "ModalBackdrop"
modalBackdrop.Size = UDim2.new(1, 0, 1, 0)
modalBackdrop.BackgroundColor3 = Color3.new(0, 0, 0)
modalBackdrop.BackgroundTransparency = 0.42
modalBackdrop.Text = ""
modalBackdrop.AutoButtonColor = false
modalBackdrop.Visible = false
modalBackdrop.ZIndex = 40
modalBackdrop.Parent = winRoot

local function buildModals()
    -- WEAPON SKINS MODAL (Matching Screenshots 2 & 6)
    local sm = Instance.new("Frame")
    sm.Name = "WeaponSkinsModal"
    sm.Size = UDim2.new(0, 610, 0, 428)
    sm.AnchorPoint = Vector2.new(0.5, 0.5)
    sm.Position = UDim2.new(0.5, 0, 0.5, 6)
    sm.BackgroundColor3 = Pal.BgSide
    sm.BorderSizePixel = 0
    sm.Visible = false
    sm.ZIndex = 42
    sm.Parent = modalBackdrop
    UI.Corner(sm, 12)
    UI.Stroke(sm, Pal.Border, 1.4)

    local smHead = Instance.new("Frame")
    smHead.Size = UDim2.new(1, 0, 0, 44)
    smHead.BackgroundTransparency = 1
    smHead.ZIndex = 43
    smHead.Parent = sm

    local smTitle = Instance.new("TextLabel")
    smTitle.Size = UDim2.new(1, -70, 1, 0)
    smTitle.Position = UDim2.new(0, 18, 0, 0)
    smTitle.BackgroundTransparency = 1
    smTitle.FontFace = safeFont(Enum.FontWeight.Bold)
    smTitle.TextSize = 14
    smTitle.TextColor3 = Pal.Text
    smTitle.TextXAlignment = Enum.TextXAlignment.Left
    smTitle.ZIndex = 44
    smTitle.Parent = smHead
    UI.RegLocale(function() smTitle.Text = tr("skinModal") end)

    local smClose = Instance.new("TextButton")
    smClose.Size = UDim2.new(0, 26, 0, 26)
    smClose.Position = UDim2.new(1, -38, 0.5, -13)
    smClose.BackgroundColor3 = Pal.BgCard
    smClose.FontFace = safeFont(Enum.FontWeight.Bold)
    smClose.TextSize = 13
    smClose.TextColor3 = Pal.Sub
    smClose.Text = "X"
    smClose.AutoButtonColor = false
    smClose.ZIndex = 44
    smClose.Parent = smHead
    UI.Corner(smClose, 6)
    UI.Stroke(smClose, Pal.Border, 1)

    local smDiv = Instance.new("Frame")
    smDiv.Size = UDim2.new(1, 0, 0, 1)
    smDiv.Position = UDim2.new(0, 0, 0, 44)
    smDiv.BackgroundColor3 = Pal.Border
    smDiv.BorderSizePixel = 0
    smDiv.ZIndex = 43
    smDiv.Parent = sm

    -- Tabs: Bat | Knife
    local tabBat = Instance.new("TextButton")
    tabBat.Size = UDim2.new(0.5, -20, 0, 32)
    tabBat.Position = UDim2.new(0, 14, 0, 56)
    tabBat.FontFace = safeFont(Enum.FontWeight.Bold)
    tabBat.TextSize = 12
    tabBat.AutoButtonColor = false
    tabBat.ZIndex = 44
    tabBat.Parent = sm
    UI.Corner(tabBat, 7)
    local tabBatSt = UI.Stroke(tabBat, Pal.Border, 1)

    local tabKnife = Instance.new("TextButton")
    tabKnife.Size = UDim2.new(0.5, -20, 0, 32)
    tabKnife.Position = UDim2.new(0.5, 6, 0, 56)
    tabKnife.FontFace = safeFont(Enum.FontWeight.Bold)
    tabKnife.TextSize = 12
    tabKnife.AutoButtonColor = false
    tabKnife.ZIndex = 44
    tabKnife.Parent = sm
    UI.Corner(tabKnife, 7)
    local tabKnifeSt = UI.Stroke(tabKnife, Pal.Border, 1)

    UI.RegLocale(function()
        tabBat.Text = tr("tabBat")
        tabKnife.Text = tr("tabKnife")
    end)

    -- Left Skin Scroll List
    local listScroll = Instance.new("ScrollingFrame")
    listScroll.Size = UDim2.new(0, 224, 1, -110)
    listScroll.Position = UDim2.new(0, 14, 0, 98)
    listScroll.BackgroundColor3 = Pal.BgWin
    listScroll.BorderSizePixel = 0
    listScroll.ScrollBarThickness = 3
    listScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    listScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    listScroll.ZIndex = 43
    listScroll.Parent = sm
    UI.Corner(listScroll, 9)
    UI.Stroke(listScroll, Pal.Border, 1)
    UI.Pad(listScroll, 8, 8, 8, 8)
    local lLayout = Instance.new("UIListLayout")
    lLayout.Padding = UDim.new(0, 7)
    lLayout.SortOrder = Enum.SortOrder.LayoutOrder
    lLayout.Parent = listScroll
    lLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        listScroll.CanvasSize = UDim2.new(0, 0, 0, lLayout.AbsoluteContentSize.Y + 14)
    end)

    -- Right 3D Preview Box & Details
    local rightPanel = Instance.new("Frame")
    rightPanel.Size = UDim2.new(1, -264, 1, -110)
    rightPanel.Position = UDim2.new(0, 250, 0, 98)
    rightPanel.BackgroundTransparency = 1
    rightPanel.ZIndex = 43
    rightPanel.Parent = sm

    local vpBox = Instance.new("Frame")
    vpBox.Size = UDim2.new(1, 0, 0, 184)
    vpBox.BackgroundColor3 = Pal.BgWin
    vpBox.BorderSizePixel = 0
    vpBox.ZIndex = 44
    vpBox.Parent = rightPanel
    UI.Corner(vpBox, 9)
    local vpStroke = UI.Stroke(vpBox, Pal.Cyan, 1.4)

    local vp = Instance.new("ViewportFrame")
    vp.Size = UDim2.new(1, -4, 1, -4)
    vp.Position = UDim2.new(0, 2, 0, 2)
    vp.BackgroundTransparency = 1
    vp.Ambient = Color3.fromRGB(190, 185, 205)
    vp.LightColor = Color3.fromRGB(255, 250, 245)
    vp.LightDirection = Vector3.new(-0.5, -0.8, -0.9)
    vp.ZIndex = 45
    vp.Parent = vpBox

    local vpCam = Instance.new("Camera")
    vpCam.FieldOfView = 30
    vpCam.Parent = vp
    vp.CurrentCamera = vpCam

    local pTitle = Instance.new("TextLabel")
    pTitle.Size = UDim2.new(1, 0, 0, 20)
    pTitle.Position = UDim2.new(0, 0, 0, 194)
    pTitle.BackgroundTransparency = 1
    pTitle.FontFace = safeFont(Enum.FontWeight.Bold)
    pTitle.TextSize = 14
    pTitle.TextXAlignment = Enum.TextXAlignment.Left
    pTitle.ZIndex = 44
    pTitle.Parent = rightPanel

    local pDesc = Instance.new("TextLabel")
    pDesc.Size = UDim2.new(1, 0, 0, 32)
    pDesc.Position = UDim2.new(0, 0, 0, 216)
    pDesc.BackgroundTransparency = 1
    pDesc.FontFace = safeFont(Enum.FontWeight.Regular)
    pDesc.TextSize = 11
    pDesc.TextColor3 = Pal.Sub
    pDesc.TextXAlignment = Enum.TextXAlignment.Left
    pDesc.TextWrapped = true
    pDesc.ZIndex = 44
    pDesc.Parent = rightPanel

    local pNote = Instance.new("TextLabel")
    pNote.Size = UDim2.new(1, 0, 0, 16)
    pNote.Position = UDim2.new(0, 0, 0, 254)
    pNote.BackgroundTransparency = 1
    pNote.FontFace = safeFont(Enum.FontWeight.Medium)
    pNote.TextSize = 10
    pNote.TextColor3 = Pal.Muted
    pNote.TextXAlignment = Enum.TextXAlignment.Left
    pNote.ZIndex = 44
    pNote.Parent = rightPanel
    UI.RegLocale(function() pNote.Text = tr("skinNote") end)

    local btnTestFx = Instance.new("TextButton")
    btnTestFx.Size = UDim2.new(0.4, -6, 0, 38)
    btnTestFx.Position = UDim2.new(0, 0, 1, -38)
    btnTestFx.BackgroundColor3 = Pal.BgCard
    btnTestFx.FontFace = safeFont(Enum.FontWeight.Bold)
    btnTestFx.TextSize = 12
    btnTestFx.TextColor3 = Pal.Text
    btnTestFx.AutoButtonColor = false
    btnTestFx.ZIndex = 45
    btnTestFx.Parent = rightPanel
    UI.Corner(btnTestFx, 8)
    UI.Stroke(btnTestFx, Pal.Border, 1)

    local btnEquip = Instance.new("TextButton")
    btnEquip.Size = UDim2.new(0.6, -4, 0, 38)
    btnEquip.Position = UDim2.new(0.4, 4, 1, -38)
    btnEquip.FontFace = safeFont(Enum.FontWeight.Bold)
    btnEquip.TextSize = 12
    btnEquip.TextColor3 = Color3.new(1, 1, 1)
    btnEquip.AutoButtonColor = false
    btnEquip.ZIndex = 45
    btnEquip.Parent = rightPanel
    UI.Corner(btnEquip, 8)
    UI.RegTheme(function(th) btnEquip.BackgroundColor3 = th.Accent end)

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
        vpCam.CFrame = CFrame.new(Vector3.new(0, 0, maxD * 1.85), Vector3.new(0, 0, 0))

        vpStroke.Color = skinDef.accent
        pTitle.Text = skinDef.name .. " (" .. skinDef.rarity .. ")"
        pTitle.TextColor3 = skinDef.accent
        pDesc.Text = iff(Cfg.Lang == "TH", skinDef.descTH, skinDef.descEN)
        btnTestFx.Visible = (skinDef.hitFx ~= "none")
        btnTestFx.Text = tr("testFx")

        local activeId = iff(weapon == "bat", Cfg.SkinBat, Cfg.SkinKnife)
        local isEq = (activeId == skinDef.id)
        btnEquip.Size = iff(skinDef.hitFx ~= "none", UDim2.new(0.6, -4, 0, 38), UDim2.new(1, 0, 0, 38))
        btnEquip.Position = iff(skinDef.hitFx ~= "none", UDim2.new(0.4, 4, 1, -38), UDim2.new(0, 0, 1, -38))
        btnEquip.Text = iff(isEq, tr("equipped"), tr("equip"))
        btnEquip.BackgroundColor3 = iff(isEq, Rt.ThemeNow.Accent, Pal.BgCardHov)
    end

    local function rebuildSkinList()
        for _, c in ipairs(listScroll:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        local w = Rt.ActiveSkinTab
        local isBat = (w == "bat")
        tabBat.BackgroundColor3 = iff(isBat, Rt.ThemeNow.Deep:Lerp(Pal.BgCard, 0.45), Pal.BgWin)
        tabBat.TextColor3 = iff(isBat, Pal.Text, Pal.Sub)
        tabBatSt.Color = iff(isBat, Rt.ThemeNow.Accent, Pal.Border)
        tabKnife.BackgroundColor3 = iff(not isBat, Rt.ThemeNow.Deep:Lerp(Pal.BgCard, 0.45), Pal.BgWin)
        tabKnife.TextColor3 = iff(not isBat, Pal.Text, Pal.Sub)
        tabKnifeSt.Color = iff(not isBat, Rt.ThemeNow.Accent, Pal.Border)

        local selId = Rt.SelectedSkin[w] or "default"
        local activeId = iff(w == "bat", Cfg.SkinBat, Cfg.SkinKnife)
        local list = SkinCatalog[w] or {}
        local selDef = Act.GetSkinDef(w, selId)

        for idx, item in ipairs(list) do
            local isSel = (item.id == selDef.id)
            local isAct = (item.id == activeId)

            local row = Instance.new("TextButton")
            row.Size = UDim2.new(1, 0, 0, 50)
            row.BackgroundColor3 = iff(isSel, Rt.ThemeNow.Deep:Lerp(Pal.BgCard, 0.58), Pal.BgCard)
            row.Text = ""
            row.AutoButtonColor = false
            row.LayoutOrder = idx
            row.ZIndex = 44
            row.Parent = listScroll
            UI.Corner(row, 8)
            UI.Stroke(row, iff(isSel, Rt.ThemeNow.Accent, Pal.Border), 1)

            local rBar = Instance.new("Frame")
            rBar.Size = UDim2.new(0, 3, 0, 28)
            rBar.Position = UDim2.new(0, 6, 0.5, -14)
            rBar.BackgroundColor3 = RarityColors[item.rarity] or item.accent
            rBar.BorderSizePixel = 0
            rBar.ZIndex = 45
            rBar.Parent = row
            UI.Corner(rBar, 2)

            local rTit = Instance.new("TextLabel")
            rTit.Size = UDim2.new(1, -78, 0, 17)
            rTit.Position = UDim2.new(0, 15, 0, 8)
            rTit.BackgroundTransparency = 1
            rTit.FontFace = safeFont(Enum.FontWeight.Bold)
            rTit.TextSize = 12
            rTit.TextColor3 = Pal.Text
            rTit.TextXAlignment = Enum.TextXAlignment.Left
            rTit.Text = item.name
            rTit.ZIndex = 45
            rTit.Parent = row

            local rSub = Instance.new("TextLabel")
            rSub.Size = UDim2.new(1, -78, 0, 13)
            rSub.Position = UDim2.new(0, 15, 0, 27)
            rSub.BackgroundTransparency = 1
            rSub.FontFace = safeFont(Enum.FontWeight.Regular)
            rSub.TextSize = 10
            rSub.TextColor3 = Pal.Sub
            rSub.TextXAlignment = Enum.TextXAlignment.Left
            rSub.Text = item.rarity .. " | " .. item.tag
            rSub.ZIndex = 45
            rSub.Parent = row

            local pill = Instance.new("TextLabel")
            pill.Size = UDim2.new(0, 56, 0, 22)
            pill.Position = UDim2.new(1, -64, 0.5, -11)
            pill.BackgroundColor3 = iff(isAct, Color3.fromRGB(48, 16, 28), Pal.BgPanel)
            pill.FontFace = safeFont(Enum.FontWeight.Bold)
            pill.TextSize = 10
            pill.TextColor3 = iff(isAct, Rt.ThemeNow.Bright, Pal.Sub)
            pill.Text = iff(isAct, tr("activeTxt"), tr("previewTxt"))
            pill.ZIndex = 45
            pill.Parent = row
            UI.Corner(pill, 6)
            UI.Stroke(pill, iff(isAct, Rt.ThemeNow.Accent, Pal.Border), 1)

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
        Act.TriggerSkinFX(selDef)
        Act.Notify("Test FX: " .. selDef.name)
    end)

    btnEquip.MouseButton1Click:Connect(function()
        local w = Rt.ActiveSkinTab
        local selId = Rt.SelectedSkin[w]
        if w == "bat" then
            Cfg.SkinBat = iff(Cfg.SkinBat == selId, "default", selId)
            if Rt.StatLabels.SkinBat then Rt.StatLabels.SkinBat.Text = Act.GetSkinDef("bat", Cfg.SkinBat).name end
        else
            Cfg.SkinKnife = iff(Cfg.SkinKnife == selId, "default", selId)
            if Rt.StatLabels.SkinKnife then Rt.StatLabels.SkinKnife.Text = Act.GetSkinDef("knife", Cfg.SkinKnife).name end
        end
        Act.SyncEquippedSkins()
        rebuildSkinList()
        Act.Notify(w:upper() .. " Skin (Client): " .. Act.GetSkinDef(w, iff(w == "bat", Cfg.SkinBat, Cfg.SkinKnife)).name)
    end)

    tabBat.MouseButton1Click:Connect(function() Rt.ActiveSkinTab = "bat"; rebuildSkinList() end)
    tabKnife.MouseButton1Click:Connect(function() Rt.ActiveSkinTab = "knife"; rebuildSkinList() end)

    -- Viewport gentle spin + interactive mouse drag
    local vpDrag, vpLastX = false, 0
    vp.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            vpDrag = true
            vpLastX = inp.Position.X
        end
    end)
    table.insert(Rt.Conns, Svc.UIS.InputChanged:Connect(function(inp)
        if vpDrag and sm.Visible and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local dx = inp.Position.X - vpLastX
            vpLastX = inp.Position.X
            vpState.yaw = (vpState.yaw + dx * 0.018) % (math.pi * 2)
        end
    end))
    table.insert(Rt.Conns, Svc.UIS.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            vpDrag = false
        end
    end))
    table.insert(Rt.Conns, Svc.Run.RenderStepped:Connect(function(dt)
        if sm.Visible and vpState.model then
            if not vpDrag then
                vpState.yaw = (vpState.yaw + dt * 0.85) % (math.pi * 2)
            end
            vpState.model:PivotTo(CFrame.Angles(0, vpState.yaw, 0) * CFrame.Angles(0, 0, 0.45) * vpState.baseCf)
        end
    end))

    -- BAT PREVIEW / MOVE MODE SELECTOR MODAL
    local bm = Instance.new("Frame")
    bm.Name = "BatMoveModal"
    bm.Size = UDim2.new(0, 380, 0, 326)
    bm.AnchorPoint = Vector2.new(0.5, 0.5)
    bm.Position = UDim2.new(0.5, 0, 0.5, 6)
    bm.BackgroundColor3 = Pal.BgSide
    bm.BorderSizePixel = 0
    bm.Visible = false
    bm.ZIndex = 42
    bm.Parent = modalBackdrop
    UI.Corner(bm, 12)
    UI.Stroke(bm, Pal.Border, 1.4)

    local bmHead = Instance.new("Frame")
    bmHead.Size = UDim2.new(1, 0, 0, 42)
    bmHead.BackgroundTransparency = 1
    bmHead.ZIndex = 43
    bmHead.Parent = bm

    local bmTitle = Instance.new("TextLabel")
    bmTitle.Size = UDim2.new(1, -60, 1, 0)
    bmTitle.Position = UDim2.new(0, 16, 0, 0)
    bmTitle.BackgroundTransparency = 1
    bmTitle.FontFace = safeFont(Enum.FontWeight.Bold)
    bmTitle.TextSize = 13
    bmTitle.TextColor3 = Pal.Text
    bmTitle.TextXAlignment = Enum.TextXAlignment.Left
    bmTitle.ZIndex = 44
    bmTitle.Parent = bmHead
    UI.RegLocale(function() bmTitle.Text = tr("modeModal") end)

    local bmClose = Instance.new("TextButton")
    bmClose.Size = UDim2.new(0, 26, 0, 26)
    bmClose.Position = UDim2.new(1, -36, 0.5, -13)
    bmClose.BackgroundColor3 = Pal.BgCard
    bmClose.FontFace = safeFont(Enum.FontWeight.Bold)
    bmClose.TextSize = 12
    bmClose.TextColor3 = Pal.Sub
    bmClose.Text = "X"
    bmClose.AutoButtonColor = false
    bmClose.ZIndex = 44
    bmClose.Parent = bmHead
    UI.Corner(bmClose, 6)

    local bmList = Instance.new("Frame")
    bmList.Size = UDim2.new(1, -24, 1, -56)
    bmList.Position = UDim2.new(0, 12, 0, 48)
    bmList.BackgroundTransparency = 1
    bmList.ZIndex = 43
    bmList.Parent = bm
    local bmLay = Instance.new("UIListLayout")
    bmLay.Padding = UDim.new(0, 7)
    bmLay.Parent = bmList

    local bmButtons = {}
    local function refreshMoveModal()
        for _, pair in ipairs(bmButtons) do
            local on = (Cfg.BatMoveMode == pair.def.id)
            pair.btn.BackgroundColor3 = iff(on, Rt.ThemeNow.Deep:Lerp(Pal.BgCard, 0.45), Pal.BgCard)
            pair.st.Color = iff(on, Rt.ThemeNow.Accent, Pal.Border)
            pair.lbl.Text = iff(Cfg.Lang == "TH", pair.def.labelTH, pair.def.labelEN)
            pair.tag.Text = iff(on, "●", "")
            pair.tag.TextColor3 = Rt.ThemeNow.Bright
        end
    end

    for _, def in ipairs(BatMoveModes) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, 44)
        b.BackgroundColor3 = Pal.BgCard
        b.Text = ""
        b.AutoButtonColor = false
        b.ZIndex = 44
        b.Parent = bmList
        UI.Corner(b, 8)
        local st = UI.Stroke(b, Pal.Border, 1)

        local lb = Instance.new("TextLabel")
        lb.Size = UDim2.new(1, -48, 1, 0)
        lb.Position = UDim2.new(0, 14, 0, 0)
        lb.BackgroundTransparency = 1
        lb.FontFace = safeFont(Enum.FontWeight.SemiBold)
        lb.TextSize = 12
        lb.TextColor3 = Pal.Text
        lb.TextXAlignment = Enum.TextXAlignment.Left
        lb.ZIndex = 45
        lb.Parent = b

        local tg = Instance.new("TextLabel")
        tg.Size = UDim2.new(0, 24, 1, 0)
        tg.Position = UDim2.new(1, -30, 0, 0)
        tg.BackgroundTransparency = 1
        tg.FontFace = safeFont(Enum.FontWeight.Bold)
        tg.TextSize = 14
        tg.ZIndex = 45
        tg.Parent = b

        table.insert(bmButtons, { def = def, btn = b, st = st, lbl = lb, tag = tg })
        b.MouseButton1Click:Connect(function()
            Cfg.BatMoveMode = def.id
            refreshMoveModal()
            Act.Notify("Bat Mode: " .. def.id)
        end)
    end

    local function closeModals()
        modalBackdrop.Visible = false
        sm.Visible = false
        bm.Visible = false
    end

    smClose.MouseButton1Click:Connect(closeModals)
    bmClose.MouseButton1Click:Connect(closeModals)
    modalBackdrop.MouseButton1Click:Connect(closeModals)

    function Act.OpenSkinsModal(tabName)
        closeModals()
        Rt.ActiveSkinTab = tabName or "bat"
        if not Rt.SelectedSkin[Rt.ActiveSkinTab] then
            Rt.SelectedSkin[Rt.ActiveSkinTab] = iff(Rt.ActiveSkinTab == "bat", Cfg.SkinBat, Cfg.SkinKnife)
        end
        modalBackdrop.Visible = true
        sm.Visible = true
        rebuildSkinList()
    end

    function Act.OpenBatModeModal()
        closeModals()
        modalBackdrop.Visible = true
        bm.Visible = true
        refreshMoveModal()
    end
end
buildModals()

-- ============================================================
-- 8. TAB CONTENT BUILDERS (ISOLATED SCOPES < 40 LOCALS EACH)
-- ============================================================
local pBat   = createTab("bat",     "⚔",  "tabBat",   "tabBatDesc",   1)
local pKnife = createTab("knife",   "◈",  "tabKnife", "tabKnifeDesc", 2)
local pFist  = createTab("fist",    "🛡", "tabFist",  "tabFistDesc",  3)
local pDef   = createTab("defense", "🔧", "tabDef",   "tabDefDesc",   4)
local pSet   = createTab("settings","⚙",  "tabSet",   "tabSetDesc",   5)

do -- BAT PAGE
    UI.AddSection(pBat, "Bat", "ไม้พลู (Bat Combat)", 3)
    UI.AddToggle(pBat, "BatNewCrit",     "New Critical",     "คริหัวออโต้ (New Critical)",     "Increase crit rate when using bat", "เพิ่มโอกาสตีติดคริหัวเมื่อถือไม้พลู", 4)
    UI.AddSlider(pBat, "BatCritHitbox",  "Crit Hitbox",      "ระยะจับหัวคริ (Crit Hitbox)",      2.0, 12.0, 0.5, "",  5)
    UI.AddSlider(pBat, "BatCritRate",    "Crit Rate",        "โอกาสติดคริ (Crit Rate %)",        0,   100,  1,   " %",6)
    UI.AddToggle(pBat, "BatSpinBoost",   "Bat Spin-Boost",   "หมุนตี+พุ่ง (Bat Spin-Boost)",    "Execute selected spin move and lunge on swing", "ฟาดหมุนพร้อมพุ่งล็อกตัวเมื่อคลิกตี", 7)
    UI.AddToggle(pBat, "BatCloseRevive", "Close Revive",     "ตัดชุบ/ตัดยา (Close Revive)",     "Force BatShortM90 (-90° left) on next swing when enemy heals/revives, then restore mode", "บังคับฟาดซ้าย M90 เพื่อตีทะลุตอนศัตรูชุบหรือพันยา", 8)
    UI.AddToggle(pBat, "BatHeadMagnet",  "Bat Head Magnet",  "ดูดระยะหัว (Bat Head Magnet)",    "Head Bat", "ประคองระยะให้ปลายไม้เข้าหัวเป้าหมายพอดี", 9)
    UI.AddToggle(pBat, "BatHeadCamLock", "Head Camera Lock", "ล็อกกล้องที่หัว (Head Camera)",   "Lock camera onto nearest enemy head with bat", "ล็อกมุมกล้องไปที่หัวศัตรูใกล้สุดตอนถือไม้", 10)
    UI.AddLinkRow(pBat, "Bat Preview", "เลือกท่าฟาดไม้พลู (Bat Mode)", "Select bat swing and preferred mode", "เลือกท่าฟาดเช่น BatShortM90 / 180 / M180 หรือ Auto", 11, function()
        Act.OpenBatModeModal()
    end)
    UI.AddLinkRow(pBat, "Bat Skins", "เสกสกินไม้พลู (Client-Side)", "Preview & equip poolcue skins", "ดูตัวอย่าง 3D และใส่สกินไม้พลู (เฉพาะฝั่งเรา)", 12, function()
        Act.OpenSkinsModal("bat")
    end)
    UI.AddToggle(pBat, "BatFastRecovery","Fast Recovery",    "ฟื้นตัวไว (Fast Recovery)",      "Move or dodge faster right after swinging bat", "ขยับหรือแดชต่อได้ไวขึ้นทันทีหลังฟาด", 13)
    UI.AddToggle(pBat, "BatDoubleSwing", "Double Swing",     "ฟาดต่อเนื่อง 2 เป้า (Double Swing)", "Snap onto next nearby target after hit or knockdown", "ตีซ้ำเป้าหมายต่อไปในระยะทันทีหลังโดน", 14)
end

do -- KNIFE PAGE
    UI.AddSection(pKnife, "Knife", "ปากฉลาม (Knife Combat)", 3)
    UI.AddToggle(pKnife, "KnifeLock",      "Knife Lock",  "ล็อกเป้ามีด & ปิดงาน", "Track nearest target and exec finish on low HP", "ติดตามเป้าหมายใกล้สุดและเน้นแทงปิดเลือดน้อย", 4)
    UI.AddToggle(pKnife, "KnifeForceExec", "Force Exec",  "บังคับท่า Exec",      "Always force heavy execution attack when clicking", "บังคับโจมตีหนัก/ท่าปิดฉากเมื่อคลิกแทง", 5)
    UI.AddToggle(pKnife, "KnifeEasyEmo",   "Easy Emo",    "อีโมแดชกดง่าย",      "Perform magnetic spin-stab dash on click with knife", "แทงหมุนแดชเข้าตัวอัตโนมัติเมื่อคลิกถือมีด", 6)
    UI.AddToggle(pKnife, "AutoKnife",      "Auto Knife",  "แทงออโต้ (Auto Knife)", "Automatically stab enemies in range without clicking", "แทงศัตรูในระยะให้อัตโนมัติแบบไม่ต้องกดคลิก", 7)
    UI.AddSlider(pKnife, "KnifeRange",     "Knife Range", "ระยะล็อกปากฉลาม",      5, 30, 1, " st", 8)
    UI.AddLinkRow(pKnife, "Knife Skins", "เสกสกินปากฉลาม (Client-Side)", "Preview & equip", "ดูตัวอย่าง 3D และใส่สกินปากฉลาม (เฉพาะฝั่งเรา)", 9, function()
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
    UI.AddLinkRow(pDef, "Heal / Armor / Revive Now", "กดใช้ พันยา / เกราะ / ชุบ ทันที", "Trigger CombatRemote heal & armor once", "สั่งกดใช้ยาและเกราะทันที 1 ครั้ง", 9, function()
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

    -- Compact Friend Whitelist Selector inside Defense & Utility
    local fwBox = Instance.new("Frame")
    fwBox.Size = UDim2.new(1, -6, 0, 148)
    fwBox.BackgroundColor3 = Pal.BgPanel
    fwBox.BorderSizePixel = 0
    fwBox.LayoutOrder = 18
    fwBox.ZIndex = 5
    fwBox.Parent = pDef
    UI.Corner(fwBox, 9)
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
    fwHead.ZIndex = 6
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
    fwRef.ZIndex = 6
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
    fwList.ZIndex = 6
    fwList.Parent = fwBox
    local fwLay = Instance.new("UIListLayout")
    fwLay.Padding = UDim.new(0, 4)
    fwLay.Parent = fwList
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
                r.ZIndex = 7
                r.Parent = fwList
                UI.Corner(r, 6)

                local av = Instance.new("ImageLabel")
                av.Size = UDim2.new(0, 20, 0, 20)
                av.Position = UDim2.new(0, 6, 0.5, -10)
                av.BackgroundTransparency = 1
                av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(plr.UserId) .. "&w=48&h=48"
                av.ZIndex = 8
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
                nm.ZIndex = 8
                nm.Parent = r

                local ck = Instance.new("TextLabel")
                ck.Size = UDim2.new(0, 20, 0, 20)
                ck.Position = UDim2.new(1, -26, 0.5, -10)
                ck.BackgroundColor3 = iff(on, Rt.ThemeNow.Accent, Pal.BgPanel)
                ck.FontFace = safeFont(Enum.FontWeight.Bold)
                ck.TextSize = 11
                ck.TextColor3 = Color3.new(1, 1, 1)
                ck.Text = iff(on, "✓", "")
                ck.ZIndex = 8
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

do -- SETTINGS PAGE
    UI.AddSection(pSet, "Profile & Interface", "พรีเซ็ต, ภาษา และหน้าตา macOS", 3)

    local function applyPreset(name)
        Cfg.Preset = name
        if Rt.StatLabels.Preset then Rt.StatLabels.Preset.Text = name end
        if name == "Legit" then
            Rt.SliderSetters.BatCritHitbox(5.5)
            Rt.SliderSetters.BatCritRate(55)
            Rt.ToggleSetters.BatSpinBoost(true)
            Rt.ToggleSetters.BatFastRecovery(false)
            Rt.ToggleSetters.AutoKnife(false)
            Rt.ToggleSetters.AutoFistPunch(false)
        elseif name == "Medium" then
            Rt.SliderSetters.BatCritHitbox(7.5)
            Rt.SliderSetters.BatCritRate(100)
            Rt.ToggleSetters.BatSpinBoost(true)
            Rt.ToggleSetters.BatFastRecovery(true)
            Rt.ToggleSetters.BatCloseRevive(true)
        else -- Blatant
            Rt.SliderSetters.BatCritHitbox(11.0)
            Rt.SliderSetters.BatCritRate(100)
            Rt.ToggleSetters.BatNewCrit(true)
            Rt.ToggleSetters.BatSpinBoost(true)
            Rt.ToggleSetters.BatCloseRevive(true)
            Rt.ToggleSetters.BatFastRecovery(true)
            Rt.ToggleSetters.BatDoubleSwing(true)
            Rt.ToggleSetters.KnifeLock(true)
            Rt.ToggleSetters.FastPunchLock(true)
        end
        Act.Notify("Preset applied: " .. name)
    end

    UI.AddLinkRow(pSet, "Preset Mode: Legit / Medium / Blatant", "สลับโปรไฟล์การตั้งค่า (Legit / Medium / Blatant)", "Cycles recommended crit hitbox & recovery defaults", "วนเปลี่ยนความแรงของพรีเซ็ต (Legit / Medium / Blatant)", 4, function()
        local nxt = iff(Cfg.Preset == "Legit", "Medium", iff(Cfg.Preset == "Medium", "Blatant", "Legit"))
        applyPreset(nxt)
    end)

    UI.AddLinkRow(pSet, "Language: English / ไทย", "สลับภาษา: ไทย / English", "Switch full hub localization live", "เปลี่ยนภาษาทั้งเมนูและโมดัลทันที", 5, function()
        Cfg.Lang = iff(Cfg.Lang == "EN", "TH", "EN")
        UI.RefreshLocale()
        Act.Notify(iff(Cfg.Lang == "TH", "สลับเป็นภาษาไทยแล้ว", "Switched to English"))
    end)

    UI.AddLinkRow(pSet, "Theme Color Cycle", "สลับสีธีม macOS", "Crimson SBB / Sakura Rose / Aurora Cyan / Royal Violet / Emerald", "เปลี่ยนสีหลักของหน้าต่างทั้งระบบ", 6, function()
        local order = { "crimson", "sakura", "cyan", "violet", "emerald" }
        local idx = 1
        for i, k in ipairs(order) do
            if k == Cfg.Theme then idx = (i % #order) + 1; break end
        end
        Cfg.Theme = order[idx]
        UI.RefreshTheme()
        Act.Notify("Theme: " .. Themes[Cfg.Theme].Name)
    end)

    UI.AddSlider(pSet, "Scale", "UI Scale", "ขนาดหน้าต่าง (UI Scale)", 0.85, 1.2, 0.05, "x", 7, function(v)
        uiScaleObj.Scale = v
    end)

    UI.AddToggle(pSet, "Notify", "Toast Notifications", "เปิดแจ้งเตือนมุมขวาบน", "Show macOS glass toast alerts", "แสดงข้อความแจ้งเตือนเมื่อกดสลับฟังก์ชัน", 8)
    UI.AddToggle(pSet, "HideCompass", "Hide Game Compass", "ซ่อนเข็มทิศด้านบนเกม", "Sets SaimaiShowCompass attribute cleanly", "ซ่อนแถบเข็มทิศด้านบนจอของเกม Saimai", 9, function(v)
        pcall(function() Svc.LP:SetAttribute("SaimaiShowCompass", not v) end)
    end)
    UI.AddToggle(pSet, "SkinFxOnHit", "Client Skin Aura & FX", "แสดงแสงและเอฟเฟกต์สกิน", "Applies selected Bat/Knife skin aura cleanly on character", "แสดงออร่าและเอฟเฟกต์สกินฝั่งเราเวลาถืออาวุธ", 10, function()
        Act.SyncEquippedSkins()
    end)
    UI.AddToggle(pSet, "FpsBoost", "FPS Boost", "โหมดเร่ง FPS (ลดเงา/ดีเทล)", "Reduces shadows and heavy global FX", "ปิดเงาและลดเอฟเฟกต์โลกช่วยให้ลื่นขึ้น", 11, function(v)
        pcall(function()
            Svc.Lighting.GlobalShadows = not v
            if v then Svc.Lighting.FogEnd = 90000 end
        end)
    end)

    UI.AddSection(pSet, "Auto Run (Locked to Saimai Town) & Config", "ออโต้รันเฉพาะแมพนี้ & บันทึกค่า", 12)
    UI.AddToggle(pSet, "AutoRun", "Auto Run (Saimai Town Only)", "ออโต้รัน (ล็อกเฉพาะ GameId 10780708770)", "Re-executes loader automatically on rejoin inside Saimai Town only", "รันสคริปต์ซ้ำอัตโนมัติตอนย้ายเซิร์ฟเฉพาะใน Saimai Town", 13, function(v)
        if QUEUE_FN then
            local src = iff(v, string.format('if game.GameId == %d then loadstring(game:HttpGet("%s"))() end', THIS_GAME_ID, Env.NongfinlandLoaderUrl or DEFAULT_URL), "")
            pcall(QUEUE_FN, src)
        end
        Act.Notify("Auto Run: " .. iff(v, "ON (Saimai Only)", "OFF"))
    end)

    UI.AddLinkRow(pSet, "Save Config", "บันทึกการตั้งค่า", "Save current toggles, sliders and skin picks to workspace JSON", "เซฟค่าทั้งหมดลงไฟล์ในเครื่อง", 14, function()
        local ok = saveConfig()
        Act.Notify(iff(ok, "Config saved!", "Save unavailable on this executor"))
    end)

    UI.AddLinkRow(pSet, "Unload Hub", "ปิดสคริปต์ทั้งหมด (Unload)", "Disconnect loops, remove ESP & clear client overlays cleanly", "ตัดการเชื่อมต่อสคริปต์และปิดหน้าต่างทิ้งอย่างสะอาด", 15, function()
        pcall(Hub.Stop)
    end)
end

-- ============================================================
-- 9. PASSIVE COMBAT LISTENER, INPUT ASSIST & GAMEPLAY LOOPS
-- ============================================================
local function bindCombatRemote(remote)
    if not remote or Rt.BoundCombatRemote == remote then return end
    Rt.BoundCombatRemote = remote
    table.insert(Rt.Conns, remote.OnClientEvent:Connect(function(evName, payload)
        if type(payload) ~= "table" then return end
        if payload.swingNonce ~= nil then
            Rt.Nonce = tonumber(payload.swingNonce) or payload.swingNonce
            Rt.NonceAt = os.clock()
            Rt.LastClip = tostring(payload.rmClip or "")
            if Rt.StatLabels.Nonce then
                Rt.StatLabels.Nonce.Text = "Synced"
                Rt.StatLabels.Nonce.TextColor3 = Pal.Green
            end

            -- Auto Crit check on active swing with Bat
            local weap = Act.GetHeldWeapon()
            if weap == "bat" and Cfg.BatNewCrit then
                local roll = math.random(1, 100)
                if roll <= Cfg.BatCritRate then
                    local tgt = Act.GetBestTarget(Cfg.BatCritHitbox, { preferHealing = Cfg.BatCloseRevive })
                    if tgt then
                        Act.FireHeadCrit(tgt.model)
                        Act.FireContact(tgt.model)
                    end
                end
            end

            -- Fast Recovery after bat swing
            if weap == "bat" and Cfg.BatFastRecovery then
                task.delay(0.28, function()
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

            -- Double Swing snap & follow-up
            if weap == "bat" and Cfg.BatDoubleSwing then
                task.delay(0.32, function()
                    if not Rt.Running or not Act.CanAct() then return end
                    local nextT = Act.GetBestTarget(math.max(Cfg.BatCritHitbox + 3, 10), { exclude = payload.homingTarget })
                    if nextT then
                        local spin = iff(Cfg.BatCloseRevive and (nextT.model:GetAttribute("SaimaiHealing") == true or nextT.model:GetAttribute("SaimaiReviving") == true), "M90", Act.GetBatModeDef(Cfg.BatMoveMode).spin)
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
        if cr and Rt.Running then
            CombatRemote = cr
            bindCombatRemote(cr)
        end
    end)
end

-- Watch equipped character & weapon skin overlays
local function hookCharacter(ch)
    if not ch then return end
    Act.SyncEquippedSkins()
    table.insert(Rt.Conns, ch.ChildAdded:Connect(function(child)
        if child:IsA("Model") and (child.Name == "SaimaiBat" or child.Name == "SaimaiKnife") then
            task.defer(function() Act.ApplyClientSkinToTool(child) end)
        end
    end))
end
if Svc.LP.Character then hookCharacter(Svc.LP.Character) end
table.insert(Rt.Conns, Svc.LP.CharacterAdded:Connect(function(c) task.delay(0.2, function() hookCharacter(c) end) end))

-- InputBegan handler: Toggle keybind + Bat Spin-Boost / Knife Exec & Emo / Fist & Kick Locks
table.insert(Rt.Conns, Svc.UIS.InputBegan:Connect(function(inp, gp)
    if not Rt.Running then return end
    if gp then return end

    -- UI Toggle Key
    local okKey, kc = pcall(function() return Enum.KeyCode[Cfg.ToggleKey] end)
    if okKey and kc and inp.KeyCode == kc then
        setMinimized(not Rt.Minimized)
        return
    end

    if not Act.CanAct() or Act.IsSafeArea() then return end

    local weap = Act.GetHeldWeapon()
    if inp.UserInputType == Enum.UserInputType.MouseButton1 then
        if weap == "bat" then
            local tgt = Act.GetBestTarget(math.max(Cfg.BatCritHitbox + 4, 14), { preferHealing = Cfg.BatCloseRevive })
            if tgt then
                local needM90 = Cfg.BatCloseRevive and (tgt.model:GetAttribute("SaimaiHealing") == true or tgt.model:GetAttribute("SaimaiReviving") == true)
                local modeDef = Act.GetBatModeDef(Cfg.BatMoveMode)
                local spinDir = iff(needM90, "M90", modeDef.spin)

                if Cfg.BatSpinBoost and CombatRemote then
                    pcall(function()
                        if spinDir ~= "" or Cfg.BatMoveMode == "Auto" then
                            local useSpin = iff(spinDir ~= "", spinDir, "180")
                            Act.FireAttack(tgt.model, useSpin, true, false)
                            CombatRemote:FireServer("spinBoostEngage", { target = tgt.model })
                        end
                    end)
                elseif needM90 then
                    pcall(function() Act.FireAttack(tgt.model, "M90", true, false) end)
                end

                if Cfg.BatNewCrit and math.random(1, 100) <= Cfg.BatCritRate then
                    task.delay(0.06, function()
                        local ch = Svc.LP.Character
                        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
                        if hrp and tgt.hrp and tgt.hrp.Parent then
                            local d = (tgt.hrp.Position - hrp.Position).Magnitude
                            if d <= Cfg.BatCritHitbox + 1.5 then
                                Act.FireHeadCrit(tgt.model)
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
                        if CombatRemote then
                            pcall(function() CombatRemote:FireServer("autoEmoHold", { active = false }) end)
                        end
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
            if tgt then
                pcall(function() Act.FireAttack(tgt.model, "", false, true) end)
            end
        end
    elseif inp.KeyCode == Enum.KeyCode[tostring(Svc.LP:GetAttribute("SaimaiKickKey") or "Q")] then
        if Cfg.HeavyKickLock and CombatRemote then
            local tgt = Act.GetBestTarget(Cfg.FistRange + 4)
            if tgt then
                local ch = Svc.LP.Character
                local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local dir = (tgt.hrp.Position - hrp.Position) * Vector3.new(1, 0, 1)
                    if dir.Magnitude > 0.1 then
                        hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + dir.Unit)
                    end
                    local camLook = workspace.CurrentCamera and (workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)) or dir.Unit
                    CombatRemote:FireServer("heavyKick", {
                        moveState = "still",
                        keyDir    = "W",
                        target    = tgt.model,
                        camLook   = iff(camLook.Magnitude > 0.01, camLook.Unit, dir.Unit),
                    })
                end
            end
        end
    end
end))

-- RenderStepped Loop: Head Camera Lock + Bat Head Magnet + Fist Punch Lock + ClientGuard-Safe Speed
do
    local fpsAvg = 60
    table.insert(Rt.Conns, Svc.Run.RenderStepped:Connect(function(dt)
        if dt > 0 then
            fpsAvg = fpsAvg * 0.92 + (1 / dt) * 0.08
        end
        if not Rt.Running then return end

        local ch = Svc.LP.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local cam = workspace.CurrentCamera

        -- Safe WalkSpeed clamp <= 32 (below ClientGuard >= 33 check!)
        if hum and Cfg.SpeedBoost and ch:GetAttribute("SaimaiRagdoll") ~= true then
            local targetSpd = math.clamp(Cfg.WalkSpeed, 16, 32)
            if hum.WalkSpeed > 4 and hum.WalkSpeed < targetSpd then
                hum.WalkSpeed = targetSpd
            end
        end

        if not Act.CanAct() or Act.IsSafeArea() or not cam or not hrp then return end

        local weap = Act.GetHeldWeapon()
        if weap == "bat" then
            if Cfg.BatHeadCamLock then
                local tgt = Act.GetBestTarget(math.max(Cfg.BatCritHitbox + 6, 16), { preferHealing = Cfg.BatCloseRevive })
                local h = tgt and Act.HeadOf(tgt.model)
                if h then
                    local cur = cam.CFrame.Position
                    local goal = CFrame.lookAt(cur, h.Position)
                    cam.CFrame = cam.CFrame:Lerp(goal, math.clamp(dt * 14, 0, 1))
                end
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
                if d.Magnitude > 0.4 then
                    hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + d.Unit)
                end
            end
        elseif weap == "fist" and Cfg.FistPunchLock then
            local tgt = Act.GetBestTarget(Cfg.FistRange + 2)
            if tgt and ch:GetAttribute("SaimaiAttacking") == true then
                local d = (tgt.hrp.Position - hrp.Position) * Vector3.new(1, 0, 1)
                if d.Magnitude > 0.4 then
                    hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + d.Unit)
                end
            end
        end
    end))

    -- Live UI Telemetry Update Task
    task.spawn(function()
        while Rt.Running do
            local fps = math.floor(fpsAvg + 0.5)
            local pingMs = 0
            pcall(function()
                pingMs = math.floor(Svc.Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
            end)
            local up = math.floor(os.clock() - Rt.StartClock)
            local mins = math.floor(up / 60)
            local secs = up % 60
            local upTxt = string.format("%dm %02ds", mins, secs)

            local colFps = iff(fps >= 90, Pal.Green, iff(fps >= 45, Pal.Amber, Pal.Red))
            local colPing = iff(pingMs <= 80, Pal.Green, iff(pingMs <= 160, Pal.Amber, Pal.Red))

            if Rt.StatLabels.Top then
                Rt.StatLabels.Top.Text = string.format("~ %d FPS • %d ms", fps, pingMs)
            end
            if Rt.StatLabels.FPS then
                Rt.StatLabels.FPS.Text = tostring(fps)
                Rt.StatLabels.FPS.TextColor3 = colFps
            end
            if Rt.StatLabels.Ping then
                Rt.StatLabels.Ping.Text = tostring(pingMs) .. " ms"
                Rt.StatLabels.Ping.TextColor3 = colPing
            end
            if Rt.StatLabels.Uptime then Rt.StatLabels.Uptime.Text = upTxt end
            if Rt.StatLabels.ProfileTime then Rt.StatLabels.ProfileTime.Text = upTxt end
            if Rt.StatLabels.Online then
                Rt.StatLabels.Online.Text = "● " .. tostring(#Svc.Players:GetPlayers()) .. " " .. tr("online")
            end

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

-- Auto Combat Loop (Auto Knife, Auto Fist Punch, Auto Guard Break, Auto Heavy Kick, Bat Auto Crit)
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
                    if t then
                        Act.FireAttack(t.model, "", false, true)
                        Act.FireContact(t.model)
                    end
                end
                if Cfg.AutoGuardBreak and now - lastGuard >= 0.24 then
                    local t = Act.GetBestTarget(Cfg.FistRange)
                    if t then
                        lastGuard = now
                        pcall(function() CombatRemote:FireServer("fistGuardBreak", {}) end)
                    end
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
                    CombatRemote:FireServer("heavyKick", {
                        moveState = "still",
                        keyDir    = "W",
                        target    = t.model,
                        camLook   = dir.Unit,
                    })
                end
            end
        else
            if emoHeld and CombatRemote then
                pcall(function() CombatRemote:FireServer("autoEmoHold", { active = false }) end)
                emoHeld = false
            end
            dt = 0.22
        end
        task.wait(dt)
    end
end)

-- Defense Loop (Auto Dodge, Auto Heal, Auto Armor, Fast Stun Recover)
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
                    lastHeal = now
                    pcall(function() CombatRemote:FireServer("heal", {}) end)
                end
            end

            if Cfg.AutoArmor and ch:GetAttribute("SaimaiArmoring") ~= true then
                local arm = tonumber(ch:GetAttribute("SaimaiArmor") or Svc.LP:GetAttribute("SaimaiArmor")) or 100
                if arm <= 20 and now - lastArmor >= 2.0 then
                    lastArmor = now
                    pcall(function() CombatRemote:FireServer("useArmor", {}) end)
                end
            end

            if Cfg.AutoStunRecover and ch:GetAttribute("SaimaiStunned") == true and now - lastRec >= 0.35 then
                lastRec = now
                pcall(function() CombatRemote:FireServer("stunRecover", {}) end)
            end

            if Cfg.AutoDodge and hrp and now - lastDodge >= 0.65 then
                for _, c in ipairs(Act.CollectCandidates()) do
                    if c.model:GetAttribute("SaimaiAttacking") == true and (c.hrp.Position - hrp.Position).Magnitude <= 11.5 then
                        lastDodge = now
                        local side = iff(math.random(1, 2) == 1, "L", "R")
                        pcall(function() CombatRemote:FireServer("dodge", { side = side, target = c.model }) end)
                        break
                    end
                end
            end
        end
        task.wait(0.18)
    end
end)

-- Lightweight ESP Loop
do
    local espFolder = Instance.new("Folder")
    espFolder.Name = "NF_SaimaiESP"
    espFolder.Parent = sg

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
                            local hl = Instance.new("Highlight")
                            hl.Adornee = c.model
                            hl.FillTransparency = 0.68
                            hl.OutlineTransparency = 0.15
                            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                            hl.Parent = espFolder

                            local bb = Instance.new("BillboardGui")
                            bb.Size = UDim2.new(0, 150, 0, 34)
                            bb.StudsOffset = Vector3.new(0, 3.4, 0)
                            bb.AlwaysOnTop = true
                            bb.Adornee = Act.HeadOf(c.model) or c.hrp
                            bb.Parent = espFolder

                            local lbl = Instance.new("TextLabel")
                            lbl.Size = UDim2.new(1, 0, 1, 0)
                            lbl.BackgroundTransparency = 1
                            lbl.FontFace = safeFont(Enum.FontWeight.Bold)
                            lbl.TextSize = 11
                            lbl.TextStrokeTransparency = 0.25
                            lbl.Parent = bb

                            rec = { hl = hl, bb = bb, lbl = lbl, model = c.model }
                            Rt.EspMap[c.plr] = rec
                        end
                        local isIgn = Cfg.IgnoreFriends and Rt.Ignore[c.plr.Name] == true
                        local col = iff(isIgn, Pal.Green, Rt.ThemeNow.Bright)
                        rec.hl.FillColor = col
                        rec.hl.OutlineColor = col
                        rec.lbl.TextColor3 = col
                        local hp = math.floor(c.hum.Health + 0.5)
                        local wName = tostring(c.plr:GetAttribute("SaimaiWeapon") or "fist")
                        rec.lbl.Text = string.format("%s [%d HP]\n%s • %dm", c.plr.Name, hp, wName, math.floor(d + 0.5))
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
    pcall(function()
        Svc.VU:CaptureController()
        Svc.VU:ClickButton2(Vector2.new())
    end)
end))

function Hub.Stop()
    Rt.Running = false
    for _, c in ipairs(Rt.Conns) do
        pcall(function() c:Disconnect() end)
    end
    Rt.Conns = {}
    for ch, _ in pairs(Rt.SkinVisuals) do
        Act.ClearClientSkin(ch)
    end
    if CombatRemote then
        pcall(function() CombatRemote:FireServer("autoEmoHold", { active = false }) end)
    end
    pcall(function() Svc.LP:SetAttribute("SaimaiInfStamina", false) end)
    pcall(function() sg:Destroy() end)
    if Env.Nongfinland == Hub then
        Env.Nongfinland = nil
    end
end

-- Finalize initial tab + theme + locale
UI.RefreshTheme()
UI.RefreshLocale()
selectTab("bat")
Act.Notify("NongFinland OS | Saimai Town Ready")
print("[NongFinland] Saimai Town macOS Hub loaded | CombatRemote=" .. tostring(CombatRemote ~= nil))
