--[[
    Nongfinland Hub | Anime Pixel Legends (CELESTIAL PRISM EDITION)
    PlaceId: 127888232241302 | GameId: 10774764208
    Loaded via: loadstring(game:HttpGet("https://raw.githubusercontent.com/finlandsikibidee-ux/nf/main/Loader.lua"))()
]]

local THIS_GAME_ID  = 10774764208
local THIS_PLACE_ID = 127888232241302

if getgenv().NongfinlandAPLCleanup then
    pcall(getgenv().NongfinlandAPLCleanup)
end

-- ============================================================================
-- SERVICES
-- ============================================================================
local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService  = game:GetService("UserInputService")
local RunService        = game:GetService("RunService")
local TweenService      = game:GetService("TweenService")
local VirtualUser       = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer

local conns   = {}
local running = true

local function track(c)
    if c then table.insert(conns, c) end
    return c
end

local function tw(obj, t, props, style, dir)
    local info = TweenInfo.new(t or 0.18, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out)
    local anim = TweenService:Create(obj, info, props)
    anim:Play()
    return anim
end

local function fmtNum(n)
    n = tonumber(n) or 0
    if n >= 1e9 then return string.format("%.2fB", n / 1e9) end
    if n >= 1e6 then return string.format("%.2fM", n / 1e6) end
    if n >= 1e3 then return string.format("%.1fK", n / 1e3) end
    return tostring(math.floor(n))
end

-- ============================================================================
-- GAME MODULES & REMOTES (Lazy-resolved, zero GUI blocking)
-- ============================================================================
local function getRemote(name)
    local folder = ReplicatedStorage:FindFirstChild("Remotes")
    return folder and folder:FindFirstChild(name) or nil
end

local function fireNet(name, ...)
    local r = getRemote(name)
    if r and r:IsA("RemoteEvent") then
        local args = { ... }
        return pcall(function() r:FireServer(table.unpack(args)) end)
    end
    return false
end

local function invokeNet(name, ...)
    local r = getRemote(name)
    if r and r:IsA("RemoteFunction") then
        local args = { ... }
        local ok, res = pcall(function() return r:InvokeServer(table.unpack(args)) end)
        if ok then return res end
    end
    return nil
end

local ModCache = {}
local function getMod(folder, name)
    local key = folder .. "." .. name
    if ModCache[key] ~= nil then
        return ModCache[key] or nil
    end
    local ok, mod = pcall(function()
        local f = ReplicatedStorage:FindFirstChild(folder)
        local m = f and f:FindFirstChild(name)
        return m and require(m) or nil
    end)
    ModCache[key] = (ok and type(mod) == "table") and mod or false
    return ModCache[key] or nil
end

-- ============================================================================
-- DATA & CONFIG
-- ============================================================================
local Config = {
    SmartFocus       = false,
    FocusMode        = 1,     -- 1 = Boss Priority, 2 = Lowest HP, 3 = Highest HP
    AutoSpecial      = false,
    AutoGearAbility  = false,
    AutoReviveAgain  = false,
    WaveResetAt      = 0,     -- 0 = off

    AutoRoll         = false,
    BannerIdx        = 1,
    TierIdx          = 1,
    PullAmountIdx    = 2,     -- 1=1, 2=10, 3=50
    StopRarity       = 4,     -- 4=Mythic+, 5=Secret/Divine
    SilentFastRoll   = true,

    AutoStoryLoop    = false,
    StoryChapter     = 1,
    StoryStage       = 1,
    StoryDiffIdx     = 1,
    StoryModeAct     = 1,     -- 1 = Retry Same Stage, 2 = Push Next Stage

    ElemIdx          = 1,
    RaidBossIdx      = 1,
    RaidDiffIdx      = 1,

    AutoClaimLoop    = true,
    ShowMatchHUD     = true,
    AntiAFK          = true,
    WalkSpeed        = 16,
    JumpPower        = 50,
    ToggleKey        = Enum.KeyCode.RightShift,
}

local BANNERS = {
    { id = nil,             name = "Standard (Main)" },
    { id = "goldenage",     name = "The Golden Age" },
    { id = "cloverrivals",  name = "Clover Rivals" },
    { id = "tempest",       name = "Tempest Flames" },
    { id = "magus",         name = "Thorns & Magic" },
    { id = "greattomb",     name = "The Great Tomb" },
    { id = "adolla",        name = "Adolla Burst" },
}
local TIERS         = { "normal", "gold", "diamond" }
local TIER_LABELS   = { "Normal (Gems)", "Gold (Paid)", "Diamond (Paid)" }
local PULL_AMOUNTS  = { 1, 10, 50 }
local STOP_LABELS   = { [3] = "Legendary+", [4] = "Mythic+", [5] = "Secret / Divine only" }
local STORY_DIFFS   = { "Normal", "Hard", "Nightmare", "Abyss" }
local ELEM_KEYS     = { "er_puck", "er_ifrit", "er_adam", "er_guanyin", "er_statue" }
local ELEM_NAMES    = { "Puck (Ice)", "Ifrit (Fire)", "Adam (Light)", "Guanyin", "Statue" }
local RAID_KEYS     = { "raid_gun", "rb_void", "rb_skull", "rb_golem", "rb_frost", "rb_flame", "rb_twin", "sb_gold" }
local RAID_NAMES    = { "Gun Devil", "Void", "Skeleton Knight", "Golem", "Frost", "Flame", "Twin", "Golden" }

local State = {
    gems         = 0,
    paidGems     = 0,
    bestWave     = 0,
    curWave      = 0,
    power        = 0,
    modeText     = "INFINITE",
    rollsDone    = 0,
    specialsCast = 0,
    gearCast     = 0,
    listeningKey = false,
}

local pushToast = function() end

-- Sync live player & wave telemetry via Net.Event("Data") and Net.Event("Battle")
task.spawn(function()
    local evData = getRemote("Data")
    local evBattle = getRemote("Battle")
    if evData and evData:IsA("RemoteEvent") then
        track(evData.OnClientEvent:Connect(function(d)
            if not running or type(d) ~= "table" then return end
            State.gems     = d.gems or State.gems
            State.paidGems = d.paidGems or State.paidGems
            State.bestWave = d.best or State.bestWave
        end))
    end
    if evBattle and evBattle:IsA("RemoteEvent") then
        track(evBattle.OnClientEvent:Connect(function(kind, payload)
            if not running or type(payload) ~= "table" then return end
            if kind == "state" or kind == "wave" then
                if payload.wave then State.curWave = payload.wave end
                if payload.best then State.bestWave = payload.best end
                if payload.raid then
                    State.modeText = "RAID"
                elseif payload.rush then
                    State.modeText = "BOSS RUSH"
                elseif payload.story then
                    State.modeText = "STORY"
                elseif payload.dungeon then
                    State.modeText = "DUNGEON"
                elseif payload.elem then
                    State.modeText = "ELEM RUSH"
                else
                    State.modeText = "INFINITE"
                end
            elseif kind == "defeat" or kind == "cleared" or kind == "storyend" then
                if Config.AutoReviveAgain and kind == "defeat" then
                    task.delay(0.8, function()
                        if running and Config.AutoReviveAgain then
                            invokeNet("Revive", "again")
                        end
                    end)
                end
                if Config.AutoStoryLoop and kind == "storyend" then
                    task.delay(1.0, function()
                        if running and Config.AutoStoryLoop then
                            if Config.StoryModeAct == 2 then
                                invokeNet("Story", "next")
                            else
                                invokeNet("Story", "retry")
                            end
                        end
                    end)
                end
            end
        end))
    end
end)

-- ============================================================================
-- BACKGROUND ENGINE LOOPS
-- ============================================================================
-- 1) Battle Automation: Smart Focus, Auto Special, Auto GearAbility
task.spawn(function()
    local lastTargetId = nil
    local lastSpecCast = {}
    local lastGearCast = {}

    while running do
        if Config.SmartFocus or Config.AutoSpecial or Config.AutoGearAbility then
            local Field = getMod("Client", "Field")
            if Field and type(Field.views) == "table" then
                local bestFoe = nil
                local bestScore = -math.huge

                for _, v in pairs(Field.views) do
                    if type(v) == "table" and v.alive then
                        local now = os.clock()
                        if v.side == "foe" and Config.SmartFocus then
                            local hp = tonumber(v.hp) or 0
                            local sc = 0
                            if Config.FocusMode == 1 then
                                sc = (v.boss and 1e15 or 0) - hp
                            elseif Config.FocusMode == 2 then
                                sc = -hp
                            else
                                sc = hp
                            end
                            if sc > bestScore then
                                bestScore = sc
                                bestFoe = v
                            end
                        elseif v.side == "team" and (v.own == nil or v.own == LocalPlayer.UserId) then
                            if Config.AutoSpecial and (tonumber(v.en) or 0) >= 100 then
                                if (now - (lastSpecCast[v.id] or 0)) >= 0.45 then
                                    lastSpecCast[v.id] = now
                                    State.specialsCast = State.specialsCast + 1
                                    fireNet("Special", v.id)
                                end
                            end
                            if Config.AutoGearAbility then
                                local gearList = {}
                                if type(v.gr) == "table" then
                                    for gid in pairs(v.gr) do gearList[gid] = true end
                                end
                                if type(v.gc) == "table" then
                                    for gid in pairs(v.gc) do gearList[gid] = true end
                                end
                                for gid in pairs(gearList) do
                                    local gKey = tostring(v.id) .. ":" .. tostring(gid)
                                    if (now - (lastGearCast[gKey] or 0)) >= 1.0 then
                                        lastGearCast[gKey] = now
                                        State.gearCast = State.gearCast + 1
                                        fireNet("GearAbility", v.id, gid)
                                    end
                                end
                            end
                        end
                    end
                end

                if Config.SmartFocus and bestFoe and bestFoe.id ~= lastTargetId and bestFoe.id ~= Field.focus then
                    lastTargetId = bestFoe.id
                    fireNet("Target", bestFoe.id)
                elseif Config.SmartFocus and bestFoe and Field.focus ~= bestFoe.id then
                    fireNet("Target", bestFoe.id)
                end
            end
        end
        task.wait(0.2)
    end
end)

-- 2) Auto Summon / Roll Loop
local function doSingleRoll()
    local b = BANNERS[Config.BannerIdx] or BANNERS[1]
    local bannerId = b.id
    local tierId   = TIERS[Config.TierIdx] or "normal"
    local count    = PULL_AMOUNTS[Config.PullAmountIdx] or 10

    local featured = nil
    if bannerId == nil then
        local BannerUI = getMod("Client", "BannerUI")
        if BannerUI and type(BannerUI.FeaturedNow) == "function" then
            local ok, f = pcall(BannerUI.FeaturedNow)
            if ok and f then featured = f end
        end
    end

    if Config.SilentFastRoll then
        fireNet("Setting", "opt", { "skipSummon", true })
        fireNet("Setting", "opt", { "hideSummon", true })
    end

    local res = invokeNet("Roll", count, bannerId, nil, featured, tierId)
    if type(res) == "table" and res.ok then
        State.rollsDone = State.rollsDone + count
        local Defs = getMod("Shared", "Defs")
        if type(res.results) == "table" and Defs and type(Defs.Chars) == "table" then
            local maxR = 0
            local hitNames = {}
            for _, item in ipairs(res.results) do
                local def = Defs.Chars[item.key]
                local isSec = Defs.IsSecret and Defs.IsSecret(item.key)
                local r = math.max(def and def.rarity or 0, isSec and 5 or 0)
                if r >= Config.StopRarity then
                    maxR = math.max(maxR, r)
                    table.insert(hitNames, tostring(def and def.name or item.key))
                end
            end
            if maxR >= Config.StopRarity then
                Config.AutoRoll = false
                pushToast("สุ่มได้ระดับสูง: " .. table.concat(hitNames, ", "), "good")
            end
        end
        return true, res
    end
    return false, res
end

task.spawn(function()
    while running do
        if Config.AutoRoll then
            local ok, res = doSingleRoll()
            if not ok then
                local msg = (type(res) == "table" and res.msg) or ""
                if string.find(string.lower(msg), "gem", 1, true) or string.find(string.lower(msg), "full", 1, true) then
                    Config.AutoRoll = false
                    pushToast("หยุดสุ่มอัตโนมัติ: " .. (msg ~= "" and msg or "ไม่สามารถสุ่มต่อได้"), "warn")
                end
                task.wait(0.8)
            else
                task.wait(0.35)
            end
        else
            task.wait(0.4)
        end
    end
end)

-- 3) Auto Claim Loop (Daily, Group, Missions, Bonus)
task.spawn(function()
    task.wait(2.5)
    local lastClaim = 0
    while running do
        local now = os.clock()
        if Config.AutoClaimLoop and (now - lastClaim) >= 60 then
            lastClaim = now
            invokeNet("Claim", "daily")
            invokeNet("Claim", "group")
            invokeNet("Claim", "all")
            invokeNet("Claim", "bonus")
        end
        task.wait(2)
    end
end)

-- 4) Anti-AFK + Movement
track(LocalPlayer.Idled:Connect(function()
    if not running or not Config.AntiAFK then return end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end))

track(RunService.Heartbeat:Connect(function()
    if not running then return end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        if Config.WalkSpeed ~= 16 and hum.WalkSpeed ~= Config.WalkSpeed then
            hum.WalkSpeed = Config.WalkSpeed
        end
        if Config.JumpPower ~= 50 then
            hum.UseJumpPower = true
            if hum.JumpPower ~= Config.JumpPower then
                hum.JumpPower = Config.JumpPower
            end
        end
    end
end))

-- ============================================================================
-- UI — "CELESTIAL PRISM // ANIME PIXEL LEGENDS" (Cooler x1000)
-- ============================================================================
local guiParent = nil
if type(gethui) == "function" then
    local ok, h = pcall(gethui)
    if ok and typeof(h) == "Instance" then guiParent = h end
end
if not guiParent then
    local ok, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok and typeof(cg) == "Instance" then guiParent = cg end
end
if not guiParent then
    guiParent = LocalPlayer:WaitForChild("PlayerGui")
end

local oldGui = guiParent:FindFirstChild("Nongfinland_APL_Prism")
if oldGui then pcall(function() oldGui:Destroy() end) end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "Nongfinland_APL_Prism"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = guiParent

-- Prismatic Celestial Palette
local PAL = {
    Night     = Color3.fromRGB(8, 10, 20),
    Night2    = Color3.fromRGB(13, 16, 32),
    Sidebar   = Color3.fromRGB(11, 14, 26),
    Card      = Color3.fromRGB(20, 24, 46),
    CardHi    = Color3.fromRGB(29, 35, 64),
    Track     = Color3.fromRGB(40, 48, 82),
    Cyan      = Color3.fromRGB(56, 189, 248),
    Sakura    = Color3.fromRGB(244, 114, 182),
    Gold      = Color3.fromRGB(251, 191, 36),
    Violet    = Color3.fromRGB(167, 139, 250),
    Emerald   = Color3.fromRGB(52, 211, 153),
    Red       = Color3.fromRGB(248, 113, 113),
    Text      = Color3.fromRGB(248, 250, 252),
    Sub       = Color3.fromRGB(148, 163, 184),
    Border    = Color3.fromRGB(56, 68, 108),
}

local PRISM_SEQ = ColorSequence.new({
    ColorSequenceKeypoint.new(0.00, PAL.Cyan),
    ColorSequenceKeypoint.new(0.33, PAL.Sakura),
    ColorSequenceKeypoint.new(0.66, PAL.Gold),
    ColorSequenceKeypoint.new(1.00, PAL.Cyan),
})

local function mk(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

local function corner(o, r)
    return mk("UICorner", { CornerRadius = UDim.new(0, r or 10) }, o)
end

local function stroke(o, col, th, tr)
    return mk("UIStroke", {
        Color = col or PAL.Border,
        Thickness = th or 1,
        Transparency = tr or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, o)
end

local function addNebula(parent, size, col, pos, alpha)
    local holder = mk("Frame", {
        Size = UDim2.fromOffset(size, size),
        Position = pos,
        BackgroundTransparency = 1,
    }, parent)
    for i = 7, 1, -1 do
        local d = size * (i / 7)
        local c = mk("Frame", {
            Size = UDim2.fromOffset(d, d),
            Position = UDim2.new(0.5, -d/2, 0.5, -d/2),
            BackgroundColor3 = col,
            BackgroundTransparency = 1 - (alpha or 0.14) * (1 - (i - 1) / 7),
            BorderSizePixel = 0,
        }, holder)
        corner(c, d)
    end
    return holder
end

-- ============================================================================
-- FLOATING MINI MATCH HUD
-- ============================================================================
local MatchHUD = mk("Frame", {
    Name = "MatchHUD",
    Size = UDim2.fromOffset(330, 74),
    Position = UDim2.new(0.5, -165, 0, 12),
    BackgroundColor3 = PAL.Night,
    BackgroundTransparency = 0.1,
    Visible = Config.ShowMatchHUD,
}, ScreenGui)
corner(MatchHUD, 12)
local hudStroke = stroke(MatchHUD, PAL.Cyan, 1.6, 0.1)
local hudGrad = mk("UIGradient", { Color = PRISM_SEQ }, hudStroke)

local HudTopLbl = mk("TextLabel", {
    Size = UDim2.new(1, -20, 0, 20),
    Position = UDim2.fromOffset(10, 6),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBlack,
    TextSize = 12,
    TextColor3 = PAL.Cyan,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "INFINITE  ·  WAVE 0 (BEST 0)",
}, MatchHUD)

local HudBossLbl = mk("TextLabel", {
    Size = UDim2.new(1, -20, 0, 16),
    Position = UDim2.fromOffset(10, 26),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium,
    TextSize = 11,
    TextColor3 = PAL.Gold,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "Foes: 0  |  Gems: 0  |  Rolls: 0",
}, MatchHUD)

local HudHpBg = mk("Frame", {
    Size = UDim2.new(1, -20, 0, 8),
    Position = UDim2.fromOffset(10, 48),
    BackgroundColor3 = PAL.Track,
    BorderSizePixel = 0,
}, MatchHUD)
corner(HudHpBg, 4)

local HudHpFill = mk("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = PAL.Cyan,
    BorderSizePixel = 0,
}, HudHpBg)
corner(HudHpFill, 4)
mk("UIGradient", { Color = ColorSequence.new(PAL.Cyan, PAL.Sakura) }, HudHpFill)

local HudCastLbl = mk("TextLabel", {
    Size = UDim2.new(1, -20, 0, 14),
    Position = UDim2.fromOffset(10, 57),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextColor3 = PAL.Sub,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "Specials: 0  |  Gear: 0",
}, MatchHUD)

-- ============================================================================
-- DRAGGABLE FLOATING PRISM ORB ("NF")
-- ============================================================================
local FloatOrb = mk("TextButton", {
    Name = "NF_PrismOrb",
    Size = UDim2.fromOffset(54, 54),
    Position = UDim2.new(0, 16, 0.5, -27),
    BackgroundColor3 = PAL.Night2,
    Text = "NF",
    Font = Enum.Font.GothamBlack,
    TextSize = 18,
    TextColor3 = PAL.Text,
    AutoButtonColor = false,
}, ScreenGui)
corner(FloatOrb, 27)
local orbStroke = stroke(FloatOrb, PAL.Cyan, 2.4, 0)
local orbGrad = mk("UIGradient", { Color = PRISM_SEQ }, orbStroke)

-- ============================================================================
-- MAIN CELESTIAL PRISM WINDOW
-- ============================================================================
local Main = mk("Frame", {
    Name = "PrismMain",
    Size = UDim2.fromOffset(660, 456),
    Position = UDim2.new(0.5, -330, 0.5, -228),
    BackgroundColor3 = PAL.Night,
    Visible = true,
}, ScreenGui)
corner(Main, 16)
local mainStroke = stroke(Main, PAL.Cyan, 2.2, 0.04)
local mainGrad = mk("UIGradient", { Color = PRISM_SEQ }, mainStroke)

-- Clipped Nebula & Twinkling Starfield Layer
local BgClip = mk("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    ClipsDescendants = true,
    ZIndex = 0,
}, Main)
corner(BgClip, 16)
addNebula(BgClip, 350, PAL.Cyan,   UDim2.new(-0.12, 0, -0.22, 0), 0.13)
addNebula(BgClip, 320, PAL.Sakura, UDim2.new(0.68, 0, 0.48, 0),   0.13)
addNebula(BgClip, 260, PAL.Gold,   UDim2.new(0.32, 0, 0.65, 0),   0.09)
addNebula(BgClip, 240, PAL.Violet, UDim2.new(0.55, 0, -0.20, 0),  0.11)

local stars = {}
math.randomseed(1337)
for i = 1, 24 do
    local sz = (i % 3 == 0) and 3 or 2
    local st = mk("Frame", {
        Size = UDim2.fromOffset(sz, sz),
        Position = UDim2.new(math.random() * 0.96 + 0.02, 0, math.random() * 0.94 + 0.03, 0),
        BackgroundColor3 = (i % 4 == 0 and PAL.Cyan) or (i % 4 == 1 and PAL.Sakura) or (i % 4 == 2 and PAL.Gold) or PAL.Text,
        BackgroundTransparency = 0.3 + math.random() * 0.5,
        BorderSizePixel = 0,
        ZIndex = 1,
    }, BgClip)
    corner(st, sz)
    table.insert(stars, { inst = st, phase = math.random() * math.pi * 2, speed = 1.2 + math.random() * 2.2 })
end

-- Header Bar
local Header = mk("Frame", {
    Size = UDim2.new(1, -16, 0, 56),
    Position = UDim2.fromOffset(8, 8),
    BackgroundColor3 = PAL.Night2,
    BackgroundTransparency = 0.12,
    ZIndex = 2,
}, Main)
corner(Header, 12)
stroke(Header, PAL.Border, 1, 0.25)

local Emblem = mk("Frame", {
    Size = UDim2.fromOffset(38, 38),
    Position = UDim2.fromOffset(10, 9),
    BackgroundColor3 = PAL.Cyan,
    ZIndex = 3,
}, Header)
corner(Emblem, 10)
mk("UIGradient", { Color = ColorSequence.new(PAL.Cyan, PAL.Sakura), Rotation = 45 }, Emblem)
mk("TextLabel", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Text = "NF",
    Font = Enum.Font.GothamBlack,
    TextSize = 15,
    TextColor3 = PAL.Night,
    ZIndex = 4,
}, Emblem)

mk("TextLabel", {
    Size = UDim2.new(0, 320, 0, 20),
    Position = UDim2.fromOffset(58, 8),
    BackgroundTransparency = 1,
    Text = "NONGFINLAND  //  ANIME PIXEL LEGENDS",
    Font = Enum.Font.GothamBlack,
    TextSize = 14,
    TextColor3 = PAL.Text,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 3,
}, Header)

local HeaderSub = mk("TextLabel", {
    Size = UDim2.new(0, 440, 0, 16),
    Position = UDim2.fromOffset(58, 30),
    BackgroundTransparency = 1,
    Text = "Gems: 0  ·  Paid: 0  ·  Best Wave: 0",
    Font = Enum.Font.GothamMedium,
    TextSize = 11,
    TextColor3 = PAL.Cyan,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 3,
}, Header)

local MinBtn = mk("TextButton", {
    Size = UDim2.fromOffset(30, 30),
    Position = UDim2.new(1, -72, 0.5, -15),
    BackgroundColor3 = PAL.Card,
    Text = "—",
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    TextColor3 = PAL.Text,
    ZIndex = 3,
}, Header)
corner(MinBtn, 8)
stroke(MinBtn, PAL.Border, 1, 0.35)

local CloseBtn = mk("TextButton", {
    Size = UDim2.fromOffset(30, 30),
    Position = UDim2.new(1, -38, 0.5, -15),
    BackgroundColor3 = Color3.fromRGB(58, 22, 36),
    Text = "×",
    Font = Enum.Font.GothamBold,
    TextSize = 17,
    TextColor3 = PAL.Sakura,
    ZIndex = 3,
}, Header)
corner(CloseBtn, 8)
stroke(CloseBtn, PAL.Sakura, 1, 0.45)

-- Dragging
local function makeDraggable(handle, target)
    local dragging, dragStart, startPos
    track(handle.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = inp.Position
            startPos = target.Position
        end
    end))
    track(UserInputService.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local d = inp.Position - dragStart
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end))
    track(UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
end
makeDraggable(Header, Main)
makeDraggable(FloatOrb, FloatOrb)
makeDraggable(MatchHUD, MatchHUD)

-- Sidebar & Content
local Sidebar = mk("Frame", {
    Size = UDim2.new(0, 158, 1, -80),
    Position = UDim2.fromOffset(8, 72),
    BackgroundColor3 = PAL.Sidebar,
    BackgroundTransparency = 0.14,
    ZIndex = 2,
}, Main)
corner(Sidebar, 12)
stroke(Sidebar, PAL.Border, 1, 0.3)

local SideIndicator = mk("Frame", {
    Size = UDim2.fromOffset(4, 24),
    Position = UDim2.fromOffset(4, 15),
    BackgroundColor3 = PAL.Cyan,
    ZIndex = 4,
}, Sidebar)
corner(SideIndicator, 2)
mk("UIGradient", { Color = ColorSequence.new(PAL.Cyan, PAL.Sakura), Rotation = 90 }, SideIndicator)

local SideList = mk("Frame", {
    Size = UDim2.new(1, -12, 1, -16),
    Position = UDim2.fromOffset(6, 8),
    BackgroundTransparency = 1,
    ZIndex = 3,
}, Sidebar)
mk("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, SideList)

local Content = mk("Frame", {
    Size = UDim2.new(1, -182, 1, -80),
    Position = UDim2.fromOffset(174, 72),
    BackgroundColor3 = PAL.Night2,
    BackgroundTransparency = 0.18,
    ZIndex = 2,
}, Main)
corner(Content, 12)
stroke(Content, PAL.Border, 1, 0.3)

-- Toast Stack
local ToastHolder = mk("Frame", {
    Size = UDim2.fromOffset(290, 220),
    Position = UDim2.new(1, -304, 1, -234),
    BackgroundTransparency = 1,
}, ScreenGui)
mk("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 6) }, ToastHolder)

pushToast = function(msg, kind)
    if not running then return end
    local col = (kind == "good" and PAL.Emerald) or (kind == "warn" and PAL.Gold) or PAL.Sakura
    local card = mk("Frame", {
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = PAL.Night2,
        BackgroundTransparency = 0.06,
    }, ToastHolder)
    corner(card, 9)
    stroke(card, col, 1.2, 0.15)
    local bar = mk("Frame", {
        Size = UDim2.new(0, 4, 1, -10),
        Position = UDim2.fromOffset(5, 5),
        BackgroundColor3 = col,
        BorderSizePixel = 0,
    }, card)
    corner(bar, 2)
    mk("TextLabel", {
        Size = UDim2.new(1, -22, 1, 0),
        Position = UDim2.fromOffset(16, 0),
        BackgroundTransparency = 1,
        Text = msg,
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextColor3 = PAL.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, card)
    task.delay(3.5, function()
        if card and card.Parent then
            tw(card, 0.25, { BackgroundTransparency = 1 })
            task.wait(0.26)
            pcall(function() card:Destroy() end)
        end
    end)
end

-- ============================================================================
-- TAB & COMPONENT BUILDERS
-- ============================================================================
local pages    = {}
local navOrder = {}

local function selectTab(name)
    for k, pg in pairs(pages) do
        pg.Visible = (k == name)
    end
    for idx, item in ipairs(navOrder) do
        local isSel = (item.name == name)
        tw(item.btn, 0.16, {
            BackgroundColor3 = isSel and PAL.CardHi or PAL.Sidebar,
            TextColor3 = isSel and PAL.Text or PAL.Sub,
        })
        if isSel then
            tw(SideIndicator, 0.2, { Position = UDim2.fromOffset(4, 8 + (idx - 1) * 44 + 7) })
        end
    end
end

local function createTab(name, iconText, label)
    local btn = mk("TextButton", {
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = PAL.Sidebar,
        Text = "  " .. iconText .. "  " .. label,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = PAL.Sub,
        TextXAlignment = Enum.TextXAlignment.Left,
        AutoButtonColor = false,
        ZIndex = 3,
    }, SideList)
    corner(btn, 9)

    local page = mk("ScrollingFrame", {
        Size = UDim2.new(1, -12, 1, -12),
        Position = UDim2.fromOffset(6, 6),
        BackgroundTransparency = 1,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = PAL.Cyan,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
        ZIndex = 3,
    }, Content)
    mk("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, page)
    mk("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) }, page)

    pages[name] = page
    table.insert(navOrder, { name = name, btn = btn })
    track(btn.MouseButton1Click:Connect(function() selectTab(name) end))
    return page
end

local function addSection(page, title)
    return mk("TextLabel", {
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Text = "✦  " .. title,
        Font = Enum.Font.GothamBlack,
        TextSize = 11,
        TextColor3 = PAL.Gold,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 3,
    }, page)
end

local function addToggle(page, title, desc, defaultVal, onChange)
    local card = mk("Frame", {
        Size = UDim2.new(1, 0, 0, desc and 48 or 38),
        BackgroundColor3 = PAL.Card,
        ZIndex = 3,
    }, page)
    corner(card, 10)
    local st = stroke(card, PAL.Border, 1, 0.35)

    mk("TextLabel", {
        Size = UDim2.new(1, -76, 0, 20),
        Position = UDim2.fromOffset(12, desc and 6 or 9),
        BackgroundTransparency = 1,
        Text = title,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = PAL.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 4,
    }, card)

    if desc then
        mk("TextLabel", {
            Size = UDim2.new(1, -76, 0, 16),
            Position = UDim2.fromOffset(12, 26),
            BackgroundTransparency = 1,
            Text = desc,
            Font = Enum.Font.Gotham,
            TextSize = 10,
            TextColor3 = PAL.Sub,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 4,
        }, card)
    end

    local switch = mk("TextButton", {
        Size = UDim2.fromOffset(46, 22),
        Position = UDim2.new(1, -58, 0.5, -11),
        BackgroundColor3 = defaultVal and PAL.Cyan or PAL.Track,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 4,
    }, card)
    corner(switch, 11)

    local knob = mk("Frame", {
        Size = UDim2.fromOffset(16, 16),
        Position = defaultVal and UDim2.fromOffset(27, 3) or UDim2.fromOffset(3, 3),
        BackgroundColor3 = PAL.Text,
        ZIndex = 5,
    }, switch)
    corner(knob, 8)

    local state = defaultVal
    local function render()
        tw(switch, 0.16, { BackgroundColor3 = state and PAL.Cyan or PAL.Track })
        tw(knob, 0.16, { Position = state and UDim2.fromOffset(27, 3) or UDim2.fromOffset(3, 3) })
        tw(st, 0.16, { Color = state and PAL.Cyan or PAL.Border, Transparency = state and 0.15 or 0.35 })
    end
    render()

    track(switch.MouseButton1Click:Connect(function()
        state = not state
        render()
        pcall(onChange, state)
    end))
    return card
end

local function addCycle(page, title, options, defaultIdx, onChange)
    local card = mk("Frame", {
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = PAL.Card,
        ZIndex = 3,
    }, page)
    corner(card, 10)
    stroke(card, PAL.Border, 1, 0.35)

    mk("TextLabel", {
        Size = UDim2.new(0.46, 0, 1, 0),
        Position = UDim2.fromOffset(12, 0),
        BackgroundTransparency = 1,
        Text = title,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = PAL.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 4,
    }, card)

    local btn = mk("TextButton", {
        Size = UDim2.new(0.50, -14, 0, 26),
        Position = UDim2.new(0.50, 2, 0.5, -13),
        BackgroundColor3 = PAL.Night2,
        Text = tostring(options[defaultIdx]),
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = PAL.Sakura,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 4,
    }, card)
    corner(btn, 7)
    stroke(btn, PAL.Sakura, 1, 0.4)

    local idx = defaultIdx
    track(btn.MouseButton1Click:Connect(function()
        idx = (idx % #options) + 1
        btn.Text = tostring(options[idx])
        pcall(onChange, idx, options[idx])
    end))
    return card
end

local function addSlider(page, title, minV, maxV, stepV, defaultV, onChange)
    local card = mk("Frame", {
        Size = UDim2.new(1, 0, 0, 50),
        BackgroundColor3 = PAL.Card,
        ZIndex = 3,
    }, page)
    corner(card, 10)
    stroke(card, PAL.Border, 1, 0.35)

    mk("TextLabel", {
        Size = UDim2.new(1, -80, 0, 20),
        Position = UDim2.fromOffset(12, 5),
        BackgroundTransparency = 1,
        Text = title,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = PAL.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 4,
    }, card)

    local valLbl = mk("TextLabel", {
        Size = UDim2.fromOffset(60, 20),
        Position = UDim2.new(1, -72, 0, 5),
        BackgroundTransparency = 1,
        Text = tostring(defaultV),
        Font = Enum.Font.GothamBlack,
        TextSize = 12,
        TextColor3 = PAL.Cyan,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 4,
    }, card)

    local bar = mk("Frame", {
        Size = UDim2.new(1, -24, 0, 8),
        Position = UDim2.fromOffset(12, 32),
        BackgroundColor3 = PAL.Track,
        ZIndex = 4,
    }, card)
    corner(bar, 4)

    local pct0 = math.clamp((defaultV - minV) / math.max(maxV - minV, 1), 0, 1)
    local fill = mk("Frame", {
        Size = UDim2.fromScale(pct0, 1),
        BackgroundColor3 = PAL.Cyan,
        ZIndex = 5,
    }, bar)
    corner(fill, 4)
    mk("UIGradient", { Color = ColorSequence.new(PAL.Cyan, PAL.Sakura) }, fill)

    local sliding = false
    local function setFromX(absX)
        local rel = math.clamp((absX - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
        local raw = minV + rel * (maxV - minV)
        local stepped = math.clamp(math.floor((raw / stepV) + 0.5) * stepV, minV, maxV)
        if stepV < 1 then
            stepped = math.floor(stepped * 100 + 0.5) / 100
        end
        fill.Size = UDim2.fromScale((stepped - minV) / math.max(maxV - minV, 1), 1)
        valLbl.Text = tostring(stepped)
        pcall(onChange, stepped)
    end

    track(bar.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            setFromX(inp.Position.X)
        end
    end))
    track(UserInputService.InputChanged:Connect(function(inp)
        if sliding and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            setFromX(inp.Position.X)
        end
    end))
    track(UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            sliding = false
        end
    end))
    return card
end

local function addButton(page, title, color, onClick)
    local btn = mk("TextButton", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = color or PAL.CardHi,
        Text = title,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = PAL.Text,
        ZIndex = 3,
    }, page)
    corner(btn, 9)
    stroke(btn, PAL.Border, 1, 0.25)
    track(btn.MouseButton1Click:Connect(function()
        task.spawn(function() pcall(onClick) end)
    end))
    return btn
end

-- ============================================================================
-- BUILD 5 TABS
-- ============================================================================
local tabBattle  = createTab("Battle",  "⚔", "BATTLE")
local tabSummon  = createTab("Summon",  "✦", "SUMMON & PETS")
local tabModes   = createTab("Modes",   "◈", "AUTO MODES")
local tabRewards = createTab("Rewards", "★", "REWARDS & CODE")
local tabHub     = createTab("Hub",     "⚙", "VISUALS & HUB")

-- TAB 1: BATTLE
addSection(tabBattle, "SMART COMBAT AUTOMATION")
addToggle(tabBattle, "Smart Focus Target (ล็อกเป้าศัตรูอัตโนมัติ)", "เลือกตีบอสก่อน หรือเลือดน้อยสุด/มากสุด ผ่าน Field.views", Config.SmartFocus, function(v)
    Config.SmartFocus = v
end)
addCycle(tabBattle, "ลำดับการล็อกเป้า", { "Boss Priority (บอสก่อน)", "Lowest HP (เลือดน้อยสุด)", "Highest HP (เลือดมากสุด)" }, Config.FocusMode, function(i)
    Config.FocusMode = i
end)
addToggle(tabBattle, "Auto Cast Specials (กดอัลติทันทีที่เต็ม)", "ยิง Special ทันทีเมื่อพลังงานทีมถึง 100%", Config.AutoSpecial, function(v)
    Config.AutoSpecial = v
end)
addToggle(tabBattle, "Auto Gear Abilities (กดสกิลเกียร์อัตโนมัติ)", "ใช้ความสามารถของ Gear บนการ์ดทันทีที่พร้อม", Config.AutoGearAbility, function(v)
    Config.AutoGearAbility = v
end)
addToggle(tabBattle, "Auto Revive / Play Again (เล่นซ้ำเมื่อแพ้)", "รีสตาร์ตทันทีเมื่อขึ้นหน้า Defeat", Config.AutoReviveAgain, function(v)
    Config.AutoReviveAgain = v
end)

addSection(tabBattle, "GAME SPEED & SERVER SETTINGS")
addCycle(tabBattle, "ความเร็วการต่อสู้ (Battle Speed)", { "1x Speed", "2x Speed", "3x Speed", "4x Speed" }, 2, function(i)
    fireNet("Setting", "speed", i)
    pushToast("ตั้งความเร็วต่อสู้เป็น " .. i .. "x", "good")
end)
addButton(tabBattle, "เปิด/สลับ Game Auto Mode (Server Auto)", PAL.CardHi, function()
    local UI = getMod("Client", "UI")
    local d = UI and type(UI.data) == "function" and UI.data()
    local cur = (type(d) == "table" and d.auto == true)
    fireNet("Setting", "auto", not cur)
    pushToast("ส่งคำขอสลับ Game Auto: " .. tostring(not cur), "good")
end)
addSlider(tabBattle, "รีเซ็ต Wave อัตโนมัติที่ Wave (0 = ปิด)", 0, 200, 10, Config.WaveResetAt, function(v)
    Config.WaveResetAt = v
    fireNet("Setting", "opt", { "waveReset", v })
end)
addButton(tabBattle, "เรียก Training Dummy ทดสอบดาเมจ", PAL.Violet, function()
    invokeNet("Social", "dummy")
end)

-- TAB 2: SUMMON & PETS
addSection(tabSummon, "AUTO BANNER SUMMON")
local bannerNames = {}
for _, b in ipairs(BANNERS) do table.insert(bannerNames, b.name) end
addCycle(tabSummon, "ตู้ Banner", bannerNames, Config.BannerIdx, function(i)
    Config.BannerIdx = i
end)
addCycle(tabSummon, "ระดับดวง (Luck Tier)", TIER_LABELS, Config.TierIdx, function(i)
    Config.TierIdx = i
end)
addCycle(tabSummon, "จำนวนสุ่มต่อรอบ", { "x1 Pull", "x10 Pulls", "x50 Pulls" }, Config.PullAmountIdx, function(i)
    Config.PullAmountIdx = i
end)
addCycle(tabSummon, "หยุดอัตโนมัติเมื่อได้", { [1]="Legendary+", [2]="Mythic+", [3]="Secret / Divine" }, 2, function(i)
    Config.StopRarity = (i == 1 and 3) or (i == 2 and 4) or 5
end)
addToggle(tabSummon, "Silent Fast Summon (ข้ามอนิเมชัน + ซ่อนจอสุ่ม)", nil, Config.SilentFastRoll, function(v)
    Config.SilentFastRoll = v
end)
addToggle(tabSummon, "Auto Roll (สุ่มอัตโนมัติต่อเนื่อง)", "สุ่มวนทันทีจนกว่าจะได้ตัวระดับเป้าหมายหรือ Gems หมด", Config.AutoRoll, function(v)
    Config.AutoRoll = v
    pushToast(v and "เริ่ม Auto Roll แล้ว!" or "หยุด Auto Roll แล้ว", v and "good" or "warn")
end)
addButton(tabSummon, "สุ่ม 1 รอบตอนนี้ (Manual Roll)", PAL.Cyan, function()
    local ok, res = doSingleRoll()
    pushToast(ok and "สุ่มสำเร็จ!" or ((type(res) == "table" and res.msg) or "สุ่มไม่สำเร็จ"), ok and "good" or "warn")
end)
addButton(tabSummon, "รับ Free Pull (สุ่มฟรีถ้ามี)", PAL.Emerald, function()
    local res = invokeNet("Roll", 1, nil, "free")
    pushToast((type(res) == "table" and res.ok) and "สุ่มฟรีสำเร็จ!" or "ไม่มี Free Pull ตอนนี้", "warn")
end)

addSection(tabSummon, "PETS & EGGS")
addButton(tabSummon, "ฟักไข่ปกติ x1 (Pet Hatch x1)", PAL.CardHi, function()
    invokeNet("Pet", "hatch", 1)
end)
addButton(tabSummon, "ฟักไข่ปกติ x10 (Pet Hatch x10)", PAL.CardHi, function()
    invokeNet("Pet", "hatch", 10)
end)
addButton(tabSummon, "ฟัก Beast Egg x1 (Boss Rush Egg)", PAL.Gold, function()
    invokeNet("Pet", "beast", 1)
end)
addButton(tabSummon, "เคลียร์/จัดการตัวซ้ำ (Pet Extras)", PAL.CardHi, function()
    invokeNet("Pet", "extras")
end)

-- TAB 3: AUTO MODES (Story, BossRush, ElemRush, Raid, Dungeon, WorldBoss)
addSection(tabModes, "STORY MODE")
addSlider(tabModes, "Chapter (บท)", 1, 14, 1, Config.StoryChapter, function(v)
    Config.StoryChapter = v
end)
addSlider(tabModes, "Stage (ด่านในบท 1-5)", 1, 5, 1, Config.StoryStage, function(v)
    Config.StoryStage = v
end)
addCycle(tabModes, "ความยาก Story", STORY_DIFFS, Config.StoryDiffIdx, function(i)
    Config.StoryDiffIdx = i
end)
addToggle(tabModes, "Auto Story Loop (เล่นด่านถัดไป/ซ้ำอัตโนมัติ)", nil, Config.AutoStoryLoop, function(v)
    Config.AutoStoryLoop = v
    fireNet("Setting", "storyAuto", v)
end)
addCycle(tabModes, "เมื่อจบด่าน Story", { "Retry Same Stage", "Push Next Stage" }, Config.StoryModeAct, function(i)
    Config.StoryModeAct = i
end)
addButton(tabModes, "เริ่มด่าน Story ที่เลือกทันที", PAL.Sakura, function()
    local stageN = (Config.StoryChapter - 1) * 5 + Config.StoryStage
    local r = invokeNet("Story", "start", stageN, Config.StoryDiffIdx)
    pushToast((type(r) == "table" and r.ok) and ("เข้า Story ด่าน " .. stageN) or ((type(r) == "table" and r.msg) or "เข้าไม่สำเร็จ"), "warn")
end)

addSection(tabModes, "BOSS RUSH & ELEMENTAL RUSH")
addButton(tabModes, "เริ่ม Boss Rush (Tailed Beast Rush)", PAL.Gold, function()
    fireNet("Setting", "opt", { "rushAuto", true })
    local r = invokeNet("Rush", "start", "bijuu")
    pushToast((type(r) == "table" and r.ok) and "เข้า Boss Rush แล้ว!" or ((type(r) == "table" and r.msg) or "ไม่สามารถเข้า Boss Rush"), "warn")
end)
addCycle(tabModes, "ธาตุ Elemental Rush", ELEM_NAMES, Config.ElemIdx, function(i)
    Config.ElemIdx = i
end)
addButton(tabModes, "เริ่ม Elemental Rush ที่เลือก", PAL.Cyan, function()
    local r = invokeNet("Elem", "start", ELEM_KEYS[Config.ElemIdx])
    pushToast((type(r) == "table" and r.ok) and "เริ่ม Elemental Rush!" or ((type(r) == "table" and r.msg) or "เข้าไม่ได้"), "warn")
end)

addSection(tabModes, "RAIDS, DUNGEON & WORLD BOSS")
addCycle(tabModes, "บอส Raid", RAID_NAMES, Config.RaidBossIdx, function(i)
    Config.RaidBossIdx = i
end)
addCycle(tabModes, "ระดับ Raid", { "Normal", "Nightmare", "Abyss" }, Config.RaidDiffIdx, function(i)
    Config.RaidDiffIdx = i
end)
addButton(tabModes, "สร้างห้อง & เริ่ม Raid ทันที", PAL.Violet, function()
    fireNet("Setting", "raidAuto", true)
    local r = invokeNet("Raid", "create", Config.RaidDiffIdx, RAID_KEYS[Config.RaidBossIdx])
    if type(r) == "table" and r.ok then
        invokeNet("Raid", "start")
        pushToast("เริ่ม Raid " .. RAID_NAMES[Config.RaidBossIdx] .. "!", "good")
    else
        pushToast((type(r) == "table" and r.msg) or "สร้าง Raid ไม่สำเร็จ", "warn")
    end
end)
addButton(tabModes, "เข้า Dungeon (Solo -> Begin)", PAL.CardHi, function()
    local r = invokeNet("Dungeon", "solo")
    if type(r) == "table" and r.ok then
        task.wait(0.25)
        invokeNet("Dungeon", "begin")
        pushToast("เริ่ม Dungeon Solo แล้ว!", "good")
    end
end)
addButton(tabModes, "เข้าตี World Boss ทันที", PAL.Red, function()
    invokeNet("WorldBoss", "fight")
end)

-- TAB 4: REWARDS & CODES
addSection(tabRewards, "AUTO CLAIM & REWARDS")
addToggle(tabRewards, "Auto Claim Daily / Missions / Group (ทุก 60 วิ)", nil, Config.AutoClaimLoop, function(v)
    Config.AutoClaimLoop = v
end)
addButton(tabRewards, "รับรางวัลทั้งหมด + กระเป๋า WorldBoss & Guild ตอนนี้", PAL.Emerald, function()
    invokeNet("Claim", "daily")
    invokeNet("Claim", "group")
    invokeNet("Claim", "all")
    invokeNet("Claim", "bonus")
    invokeNet("WorldBoss", "openbag")
    invokeNet("Guild", "openbag")
    for s = 1, 4 do
        invokeNet("Tavern", "collect", s)
    end
    pushToast("ส่งคำขอรับรางวัลและเปิดกระเป๋าทั้งหมดแล้ว!", "good")
end)

addSection(tabRewards, "CODE REDEEMER")
local CodeRow = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 38),
    BackgroundColor3 = PAL.Card,
    ZIndex = 3,
}, tabRewards)
corner(CodeRow, 10)
stroke(CodeRow, PAL.Border, 1, 0.35)

local CodeBox = mk("TextBox", {
    Size = UDim2.new(1, -110, 0, 26),
    Position = UDim2.fromOffset(10, 6),
    BackgroundColor3 = PAL.Night2,
    Text = "",
    PlaceholderText = "พิมพ์ Code ที่นี่...",
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextColor3 = PAL.Text,
    PlaceholderColor3 = PAL.Sub,
    ClearTextOnFocus = false,
    ZIndex = 4,
}, CodeRow)
corner(CodeBox, 6)

local RedeemBtn = mk("TextButton", {
    Size = UDim2.fromOffset(88, 26),
    Position = UDim2.new(1, -94, 0.5, -13),
    BackgroundColor3 = PAL.Cyan,
    Text = "REDEEM",
    Font = Enum.Font.GothamBlack,
    TextSize = 11,
    TextColor3 = PAL.Night,
    ZIndex = 4,
}, CodeRow)
corner(RedeemBtn, 6)

track(RedeemBtn.MouseButton1Click:Connect(function()
    local c = CodeBox.Text:gsub("^%s+", ""):gsub("%s+$", "")
    if c == "" then
        pushToast("กรุณาใส่โค้ดก่อน", "warn")
        return
    end
    local r = invokeNet("Code", c)
    if type(r) == "table" and r.ok then
        CodeBox.Text = ""
        pushToast("แลกโค้ด " .. c .. " สำเร็จ!", "good")
    else
        pushToast((type(r) == "table" and r.msg) or "โค้ดไม่ถูกต้องหรือหมดอายุ", "warn")
    end
end))

addSection(tabRewards, "QUICK TOGGLES")
addButton(tabRewards, "สลับ World Explore Auto-Fight (หยุดสุ่มมอนสเตอร์เดินแมพ)", PAL.CardHi, function()
    local WUI = getMod("Client", "WorldUI")
    if WUI and type(WUI.SetWant) == "function" and type(WUI.Want) == "function" then
        local cur = WUI.Want()
        WUI.SetWant(not cur)
        pushToast("World Encounter Auto-Fight: " .. tostring(not cur), "good")
    else
        fireNet("World", "fight", false)
    end
end)

-- TAB 5: VISUALS & HUB
addSection(tabHub, "HUD & PERFORMANCE")
addToggle(tabHub, "Floating Wave / Boss Mini-HUD", nil, Config.ShowMatchHUD, function(v)
    Config.ShowMatchHUD = v
    MatchHUD.Visible = v
end)
addButton(tabHub, "ลดเอฟเฟกต์ (FPS Boost · ปิด VFX หนัก)", PAL.CardHi, function()
    fireNet("Setting", "opt", { "fx", 0 })
    fireNet("Setting", "opt", { "shake", false })
    pushToast("ปรับลดเอฟเฟกต์เรียบร้อย", "good")
end)
addToggle(tabHub, "Anti-AFK (ป้องกันถูกเตะ 20 นาที)", nil, Config.AntiAFK, function(v)
    Config.AntiAFK = v
end)
addSlider(tabHub, "WalkSpeed (ความเร็วเดิน)", 16, 80, 2, Config.WalkSpeed, function(v)
    Config.WalkSpeed = v
end)
addSlider(tabHub, "JumpPower (แรงกระโดด)", 50, 150, 5, Config.JumpPower, function(v)
    Config.JumpPower = v
end)

addSection(tabHub, "HUB CONTROLS")
local KeybindBtn = addButton(tabHub, "ปุ่มซ่อน/เปิดเมนู: RightShift (คลิกเพื่อเปลี่ยน)", PAL.CardHi, function()
    State.listeningKey = true
    pushToast("กดปุ่มคีย์บอร์ดที่ต้องการตั้ง...", "warn")
end)
addButton(tabHub, "ปิดสคริปต์ทั้งหมด (Unload Hub)", Color3.fromRGB(165, 36, 62), function()
    if getgenv().NongfinlandAPLCleanup then
        getgenv().NongfinlandAPLCleanup()
    end
end)

-- ============================================================================
-- LIVE PRISM ANIMATIONS & TELEMETRY REFRESH
-- ============================================================================
local function toggleMain()
    Main.Visible = not Main.Visible
end

track(FloatOrb.MouseButton1Click:Connect(toggleMain))
track(MinBtn.MouseButton1Click:Connect(toggleMain))
track(CloseBtn.MouseButton1Click:Connect(function()
    if getgenv().NongfinlandAPLCleanup then
        getgenv().NongfinlandAPLCleanup()
    end
end))

track(UserInputService.InputBegan:Connect(function(inp, gp)
    if State.listeningKey and inp.UserInputType == Enum.UserInputType.Keyboard and inp.KeyCode ~= Enum.KeyCode.Unknown then
        State.listeningKey = false
        Config.ToggleKey = inp.KeyCode
        KeybindBtn.Text = "ปุ่มซ่อน/เปิดเมนู: " .. inp.KeyCode.Name .. " (คลิกเพื่อเปลี่ยน)"
        pushToast("ตั้งปุ่มเมนูเป็น " .. inp.KeyCode.Name, "good")
        return
    end
    if gp then return end
    if inp.KeyCode == Config.ToggleKey then
        toggleMain()
    end
end))

local prismAngle = 0
local starClock  = 0
track(RunService.RenderStepped:Connect(function(dt)
    if not running then return end
    prismAngle = (prismAngle + dt * 60) % 360
    starClock  = starClock + dt
    mainGrad.Rotation = prismAngle
    orbGrad.Rotation  = (prismAngle * 1.35) % 360
    hudGrad.Rotation  = prismAngle

    if Main.Visible then
        for _, s in ipairs(stars) do
            s.inst.BackgroundTransparency = 0.25 + 0.65 * (0.5 + 0.5 * math.sin(starClock * s.speed + s.phase))
        end
    end
end))

-- Periodic HUD sync
task.spawn(function()
    while running do
        local UI = getMod("Client", "UI")
        if UI and type(UI.data) == "function" then
            local ok, d = pcall(UI.data)
            if ok and type(d) == "table" then
                State.gems     = d.gems or State.gems
                State.paidGems = d.paidGems or State.paidGems
                State.bestWave = d.best or State.bestWave
            end
        end

        local foesAlive = 0
        local totalFoeHp = 0
        local totalFoeMax = 0
        local Field = getMod("Client", "Field")
        if Field and type(Field.views) == "table" then
            for _, v in pairs(Field.views) do
                if type(v) == "table" and v.alive and v.side == "foe" then
                    foesAlive = foesAlive + 1
                    totalFoeHp = totalFoeHp + (tonumber(v.hp) or 0)
                    totalFoeMax = totalFoeMax + (tonumber(v.maxHp) or 0)
                end
            end
        end

        HeaderSub.Text = string.format(
            "Gems: %s  ·  Paid: %s  ·  Best Wave: %d  ·  Rolls: %d",
            fmtNum(State.gems), fmtNum(State.paidGems), State.bestWave, State.rollsDone
        )

        HudTopLbl.Text = string.format("%s  ·  WAVE %d (BEST %d)", State.modeText, State.curWave, State.bestWave)
        HudBossLbl.Text = string.format("Foes: %d  |  HP: %s  |  Gems: %s", foesAlive, fmtNum(totalFoeHp), fmtNum(State.gems))
        local pct = (totalFoeMax > 0) and math.clamp(totalFoeHp / totalFoeMax, 0, 1) or 1
        HudHpFill.Size = UDim2.fromScale(pct, 1)
        HudCastLbl.Text = string.format("Specials: %d  |  Gear: %d  |  Rolls: %d", State.specialsCast, State.gearCast, State.rollsDone)

        task.wait(0.2)
    end
end)

getgenv().NongfinlandAPLCleanup = function()
    running = false
    for _, c in ipairs(conns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(conns)
    if ScreenGui then
        pcall(function() ScreenGui:Destroy() end)
    end
    getgenv().NongfinlandAPLCleanup = nil
end

selectTab("Battle")
pushToast("Nongfinland · Celestial Prism (APL) โหลดสำเร็จ! (RightShift)", "good")
