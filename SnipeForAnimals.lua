--[[
    Nongfinland Hub | Snipe For Animals
    Single-file executor build — v3 "deep space" (Multi-Game Ready)

    PlaceId: 134649509355224 | GameId: 10776692342
    Remotes & modules verified from Snipe_For_Animals_20261208_233443.lua dump.
    Auto Run is locked strictly to Snipe For Animals (game.GameId == 10776692342).
]]

if getgenv().Nongfinland then
    pcall(function() getgenv().Nongfinland.Stop() end)
end

local Players           = game:GetService("Players")
local RS                = game:GetService("ReplicatedStorage")
local UIS               = game:GetService("UserInputService")
local VU                = game:GetService("VirtualUser")
local TS                = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local LP                = Players.LocalPlayer

local THIS_GAME_ID = 10776692342

local Hub = {
    Running   = true,
    Game      = "Snipe For Animals",
    Flags     = {},
    Conns     = {},
    Toggles   = {},
    Listening = false,
}
getgenv().Nongfinland = Hub

-- ============================================================
-- remotes & shared modules (verified from dump)
-- ============================================================
local Remotes = RS:FindFirstChild("Remotes")
local function getRemote(name)
    return Remotes and Remotes:FindFirstChild(name) or nil
end

local R = {
    HerdShoot        = getRemote("HerdShoot"),
    HerdList         = getRemote("HerdList"),
    HerdSpawn        = getRemote("HerdSpawn"),
    HerdKill         = getRemote("HerdKill"),
    HerdRefused      = getRemote("HerdRefused"),
    ShotFx           = getRemote("ShotFx"),
    ShotTarget       = getRemote("ShotTarget"),
    LuckySnipeSwitch = getRemote("LuckySnipeSwitch"),
    EggAction        = getRemote("EggAction"),
    EggState         = getRemote("EggState"),
    GunShopBuy       = getRemote("GunShopBuy"),
    GunShopEquip     = getRemote("GunShopEquip"),
    AfkUpgrade       = getRemote("AfkUpgrade"),
    EventClaim       = getRemote("EventClaim"),
    ClaimTrail       = getRemote("ClaimTrail"),
    SnowGlobeHit     = getRemote("SnowGlobeHit"),
}

local Shared = RS:FindFirstChild("Shared")
local ScopeReach, HerdMod, GunShop = nil, nil, nil

-- Load optional game modules asynchronously AFTER GUI creation so executor require() never blocks boot
local function loadSharedModulesAsync()
    if not Shared then return end
    for _, entry in ipairs({
        { "ScopeReach", function(m) ScopeReach = m end },
        { "Herd",       function(m) HerdMod = m end },
        { "GunShop",    function(m) GunShop = m end },
    }) do
        task.spawn(function()
            local mod = Shared:FindFirstChild(entry[1])
            if mod and mod:IsA("ModuleScript") then
                local ok, res = pcall(require, mod)
                if ok and type(res) == "table" then
                    entry[2](res)
                end
            end
        end)
    end
end

local DEFAULT_URL = "https://raw.githubusercontent.com/finlandsikibidee-ux/nf/main/Loader.lua"
local SELF_URL    = getgenv().NongfinlandLoaderUrl or DEFAULT_URL

local QUEUE_FN = queue_on_teleport
    or queueonteleport
    or (syn and syn.queue_on_teleport)
    or (fluxus and fluxus.queue_on_teleport)

-- ============================================================
-- palette — deep space + gold
-- ============================================================
local ACCENT      = Color3.fromRGB(238, 172, 68)
local ACCENT_DEEP = Color3.fromRGB(188, 122, 30)
local ACCENT_SOFT = Color3.fromRGB(255, 224, 164)
local WINDOW_A    = Color3.fromRGB(14, 13, 28)
local WINDOW_B    = Color3.fromRGB(6, 6, 15)
local SIDEBAR     = Color3.fromRGB(19, 18, 34)
local CONTENT     = Color3.fromRGB(23, 22, 40)
local CARD        = Color3.fromRGB(33, 32, 54)
local CARD_HOVER  = Color3.fromRGB(42, 41, 67)
local TRACK       = Color3.fromRGB(56, 54, 82)
local TXT         = Color3.fromRGB(242, 240, 252)
local SUB         = Color3.fromRGB(148, 145, 176)
local RED         = Color3.fromRGB(244, 108, 118)
local GREEN       = Color3.fromRGB(104, 214, 142)
local LINE        = Color3.fromRGB(48, 46, 74)
local NEB_A       = Color3.fromRGB(122, 82, 255)
local NEB_B       = Color3.fromRGB(58, 178, 255)
local NEB_C       = Color3.fromRGB(214, 88, 196)

-- ============================================================
-- flags
-- ============================================================
Hub.Flags = {
    Notify           = true,
    AutoSnipe        = false,
    AutoLine         = true,
    PrioritizeRarest = true,
    UseLuckySnipe    = false,
    SnipeDelay       = 0.35,
    AutoShotTargets  = false,
    AutoEquipBest    = false,
    AutoSellAll      = false,
    SellInterval     = 5,
    AutoBuyGun       = false,
    AutoAfkUpgrade   = false,
    AutoSnowGlobe    = false,
    SpeedEnabled     = false,
    WalkSpeed        = 32,
    AutoRun          = false,
    SnipeKey         = Enum.KeyCode.C,
    ToggleKey        = Enum.KeyCode.K,
}

-- ============================================================
-- ui helpers
-- ============================================================
local function corner(o, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 8)
    c.Parent = o
    return c
end

local function stroke(o, col, th, tr)
    local s = Instance.new("UIStroke")
    s.Color = col or LINE
    s.Thickness = th or 1
    s.Transparency = tr or 0
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = o
    return s
end

local function grad(o, c1, c2, rot)
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new(c1, c2)
    g.Rotation = rot or 90
    g.Parent = o
    return g
end

local function tw(o, time, goal, style)
    local info = TweenInfo.new(time or 0.16, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local t = TS:Create(o, info, goal)
    t:Play()
    return t
end

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do
        o[k] = v
    end
    if parent then o.Parent = parent end
    return o
end

local function mkLabel(props, parent)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.BorderSizePixel = 0
    l.Font = Enum.Font.Gotham
    l.TextColor3 = TXT
    l.TextSize = 13
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextYAlignment = Enum.TextYAlignment.Center
    l.TextTruncate = Enum.TextTruncate.AtEnd
    for k, v in pairs(props or {}) do
        l[k] = v
    end
    if parent then l.Parent = parent end
    return l
end

local function makeGlow(parent, size, color, pos, strength)
    local holder = new("Frame", {
        Size = UDim2.new(0, size, 0, size),
        Position = pos,
        BackgroundTransparency = 1,
    }, parent)

    local layers = 8
    for i = layers, 1, -1 do
        local d = size * (i / layers)
        local c = new("Frame", {
            Size = UDim2.new(0, d, 0, d),
            Position = UDim2.new(0.5, -d / 2, 0.5, -d / 2),
            BackgroundColor3 = color,
            BackgroundTransparency = 1 - (strength or 0.10) * (1 - (i - 1) / layers),
            BorderSizePixel = 0,
        }, holder)
        corner(c, d / 2)
    end

    local us = Instance.new("UIScale")
    us.Parent = holder

    return holder, us
end

-- ============================================================
-- gui root
-- ============================================================
local sg = Instance.new("ScreenGui")
sg.Name = "Nongfinland"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.DisplayOrder = 999
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

if syn and type(syn.protect_gui) == "function" then
    pcall(syn.protect_gui, sg)
end

local function resolveParent()
    if type(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and typeof(h) == "Instance" then return h end
    end
    return game:GetService("CoreGui")
end

local parentGui = resolveParent()
local okParent = pcall(function() sg.Parent = parentGui end)
if not okParent or not sg.Parent then
    sg.Parent = LP:WaitForChild("PlayerGui")
end
Hub.Gui = sg

-- ============================================================
-- window shell
-- ============================================================
local BASE_W, BASE_H = 664, 486
local BIG_W, BIG_H   = 880, 646
local MIN_W, MIN_H   = 560, 420

local winRoot = new("Frame", {
    Size = UDim2.new(0, BASE_W, 0, BASE_H),
    Position = UDim2.new(0.5, -BASE_W / 2, 0.5, -BASE_H / 2),
    BackgroundTransparency = 1,
    ZIndex = 1,
}, sg)

local shadow = new("Frame", {
    Size = UDim2.new(1, 0, 1, 0),
    Position = UDim2.new(0, 0, 0, 12),
    BackgroundColor3 = Color3.new(0, 0, 0),
    BackgroundTransparency = 0.5,
    BorderSizePixel = 0,
    ZIndex = 1,
}, winRoot)
corner(shadow, 20)

local main = new("Frame", {
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundColor3 = WINDOW_A,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    ZIndex = 2,
}, winRoot)
corner(main, 14)
stroke(main, Color3.fromRGB(58, 54, 96), 1)
grad(main, WINDOW_A, WINDOW_B, 90)

local uiScale = Instance.new("UIScale")
uiScale.Scale = 0.94
uiScale.Parent = winRoot
tw(uiScale, 0.22, { Scale = 1 })

-- ---------------- background: nebula + stars ----------------
local bgLayer = new("Frame", {
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundTransparency = 1,
    ZIndex = 1,
}, main)

local glowA, glowAUs = makeGlow(bgLayer, 300, NEB_A, UDim2.new(0, -110, 0, -120), 0.13)
local glowB, glowBUs = makeGlow(bgLayer, 260, NEB_B, UDim2.new(1, -150, 1, -110), 0.10)
local glowC, glowCUs = makeGlow(bgLayer, 220, NEB_C, UDim2.new(1, -110, 0, -90), 0.08)

local starLayer = new("Frame", {
    Size = UDim2.new(1, -24, 1, -24),
    Position = UDim2.new(0, 12, 0, 12),
    BackgroundTransparency = 1,
    ZIndex = 2,
}, main)

local stars = {}
for i = 1, 72 do
    local sz = (math.random() < 0.25) and 2 or 1
    local col = (math.random() < 0.22) and Color3.fromRGB(255, 228, 176) or Color3.fromRGB(206, 214, 255)
    local s = new("Frame", {
        Size = UDim2.new(0, sz, 0, sz),
        Position = UDim2.new(math.random(0, 1000) / 1000, 0, math.random(0, 1000) / 1000, 0),
        BackgroundColor3 = col,
        BackgroundTransparency = 0.3,
        BorderSizePixel = 0,
    }, starLayer)
    corner(s, sz)

    table.insert(stars, {
        obj = s,
        speed = 0.7 + math.random() * 2.1,
        phase = math.random() * 6.28,
        base = 0.25 + math.random() * 0.35,
        amp = 0.2 + math.random() * 0.35,
    })
end

-- ---------------- title bar ----------------
local titleBar = new("Frame", {
    Size = UDim2.new(1, 0, 0, 62),
    BackgroundTransparency = 1,
    ZIndex = 5,
}, main)

local logo = new("Frame", {
    Size = UDim2.new(0, 34, 0, 34),
    Position = UDim2.new(0, 18, 0.5, -17),
    BackgroundColor3 = ACCENT,
    BorderSizePixel = 0,
    ZIndex = 2,
}, titleBar)
corner(logo, 11)
grad(logo, ACCENT_SOFT, ACCENT_DEEP, 45)
local logoStroke = stroke(logo, ACCENT_SOFT, 1.6, 0.55)

mkLabel({
    Text = "N", Font = Enum.Font.GothamBold, TextSize = 18,
    TextColor3 = Color3.fromRGB(32, 22, 6),
    Size = UDim2.new(1, 0, 1, 0),
    TextXAlignment = Enum.TextXAlignment.Center,
    ZIndex = 3,
}, logo)

mkLabel({
    Text = "Nongfinland", Font = Enum.Font.GothamBold, TextSize = 17,
    Size = UDim2.new(0, 220, 0, 20), Position = UDim2.new(0, 62, 0, 14),
}, titleBar)

mkLabel({
    Text = "Snipe For Animals", TextSize = 11, TextColor3 = SUB,
    Size = UDim2.new(0, 220, 0, 14), Position = UDim2.new(0, 62, 0, 34),
}, titleBar)

local sheen = new("Frame", {
    Size = UDim2.new(0, 170, 1, 0),
    Position = UDim2.new(0, -220, 0, 0),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0,
    ZIndex = 1,
}, titleBar)
local sheenGrad = Instance.new("UIGradient")
sheenGrad.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 1),
    NumberSequenceKeypoint.new(0.5, 0.955),
    NumberSequenceKeypoint.new(1, 1),
})
sheenGrad.Rotation = 0
sheenGrad.Parent = sheen

local function topButton(xoff, glyph)
    local b = new("TextButton", {
        Size = UDim2.new(0, 28, 0, 28),
        Position = UDim2.new(1, xoff, 0.5, -14),
        BackgroundColor3 = Color3.fromRGB(30, 29, 50),
        Text = "",
        BorderSizePixel = 0,
        AutoButtonColor = false,
        ZIndex = 2,
    }, titleBar)
    corner(b, 8)
    if glyph then
        mkLabel({
            Text = glyph, Font = Enum.Font.GothamBold, TextSize = 16,
            TextColor3 = SUB, Size = UDim2.new(1, 0, 1, 0),
            TextXAlignment = Enum.TextXAlignment.Center,
            ZIndex = 3,
        }, b)
    end
    b.MouseEnter:Connect(function()
        tw(b, 0.14, { BackgroundColor3 = Color3.fromRGB(44, 42, 70) })
    end)
    b.MouseLeave:Connect(function()
        tw(b, 0.14, { BackgroundColor3 = Color3.fromRGB(30, 29, 50) })
    end)
    return b
end

local closeBtn = topButton(-42, "×")
local maxBtn = topButton(-76)
local minBtn = topButton(-110)

local maxIcon = new("Frame", {
    Size = UDim2.new(0, 10, 0, 10),
    Position = UDim2.new(0.5, -5, 0.5, -5),
    BackgroundTransparency = 1,
    ZIndex = 3,
}, maxBtn)
stroke(maxIcon, SUB, 1.4)
corner(maxIcon, 2)

local minIcon = new("Frame", {
    Size = UDim2.new(0, 10, 0, 2),
    Position = UDim2.new(0.5, -5, 0.5, -1),
    BackgroundColor3 = SUB,
    BorderSizePixel = 0,
    ZIndex = 3,
}, minBtn)
corner(minIcon, 1)

local pill = new("Frame", {
    Size = UDim2.new(0, 66, 0, 26),
    Position = UDim2.new(1, -190, 0.5, -13),
    BackgroundColor3 = Color3.fromRGB(44, 36, 22),
    BorderSizePixel = 0,
    ZIndex = 2,
}, titleBar)
corner(pill, 8)
stroke(pill, Color3.fromRGB(88, 70, 38), 1)
mkLabel({
    Text = "HUB", Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = SUB,
    Size = UDim2.new(0, 26, 1, 0), Position = UDim2.new(0, 9, 0, 0),
    ZIndex = 3,
}, pill)
local pillKey = mkLabel({
    Text = "K", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = ACCENT,
    Size = UDim2.new(0, 22, 1, 0), Position = UDim2.new(1, -30, 0, 0),
    TextXAlignment = Enum.TextXAlignment.Center,
    ZIndex = 3,
}, pill)

local dragArea = new("Frame", {
    Size = UDim2.new(1, -200, 1, 0),
    BackgroundTransparency = 1,
    ZIndex = 6,
}, titleBar)

local dragging, dragStart, startPos
dragArea.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = winRoot.Position
    end
end)

table.insert(Hub.Conns, UIS.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        winRoot.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end))

table.insert(Hub.Conns, UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end))

-- ---------------- sidebar ----------------
local sidePanel = new("Frame", {
    Size = UDim2.new(0, 170, 1, -80),
    Position = UDim2.new(0, 14, 0, 66),
    BackgroundColor3 = SIDEBAR,
    BorderSizePixel = 0,
    ZIndex = 3,
}, main)
corner(sidePanel, 12)
stroke(sidePanel, Color3.fromRGB(44, 42, 72), 1)

local tabList = new("Frame", {
    Size = UDim2.new(1, -16, 0, 240),
    Position = UDim2.new(0, 8, 0, 10),
    BackgroundTransparency = 1,
}, sidePanel)

local tabLayout = Instance.new("UIListLayout")
tabLayout.Padding = UDim.new(0, 4)
tabLayout.Parent = tabList

local statusWrap = new("Frame", {
    Size = UDim2.new(1, -24, 0, 34),
    Position = UDim2.new(0, 12, 1, -44),
    BackgroundTransparency = 1,
}, sidePanel)

local statusDot = new("Frame", {
    Size = UDim2.new(0, 7, 0, 7),
    Position = UDim2.new(0, 0, 0.5, -3),
    BackgroundColor3 = R.HerdShoot and GREEN or RED,
    BorderSizePixel = 0,
}, statusWrap)
corner(statusDot, 4)

mkLabel({
    Text = R.HerdShoot and "HerdShoot ready" or "HerdShoot missing",
    TextSize = 10, TextColor3 = SUB,
    Size = UDim2.new(1, -16, 0, 14), Position = UDim2.new(0, 15, 0, 2),
}, statusWrap)

mkLabel({
    Text = "v3  •  deep space",
    TextSize = 9, TextColor3 = Color3.fromRGB(104, 100, 138),
    Size = UDim2.new(1, 0, 0, 12), Position = UDim2.new(0, 15, 0, 17),
}, statusWrap)

-- ---------------- content ----------------
local contentHolder = new("Frame", {
    Size = UDim2.new(1, -198, 1, -80),
    Position = UDim2.new(0, 184, 0, 66),
    BackgroundColor3 = CONTENT,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    ZIndex = 3,
}, main)
corner(contentHolder, 12)
stroke(contentHolder, Color3.fromRGB(46, 44, 76), 1)

local pageTitle = mkLabel({
    Text = "Auto Snipe", Font = Enum.Font.GothamBold, TextSize = 16,
    Size = UDim2.new(1, -32, 0, 20), Position = UDim2.new(0, 16, 0, 14),
}, contentHolder)

local pageSub = mkLabel({
    Text = "", TextSize = 11, TextColor3 = SUB,
    Size = UDim2.new(1, -32, 0, 14), Position = UDim2.new(0, 16, 0, 34),
}, contentHolder)

new("Frame", {
    Size = UDim2.new(1, -32, 0, 1),
    Position = UDim2.new(0, 16, 0, 54),
    BackgroundColor3 = LINE,
    BorderSizePixel = 0,
}, contentHolder)

-- ---------------- pages ----------------
local PAGE_X, PAGE_Y = 10, 64

local function newPage()
    local sf = new("ScrollingFrame", {
        Size = UDim2.new(1, -20, 1, -68),
        Position = UDim2.new(0, PAGE_X, 0, PAGE_Y),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = ACCENT,
        ScrollBarImageTransparency = 0.35,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Visible = false,
        ClipsDescendants = true,
    }, contentHolder)

    local ll = Instance.new("UIListLayout")
    ll.Padding = UDim.new(0, 8)
    ll.Parent = sf
    ll:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        sf.CanvasSize = UDim2.new(0, 0, 0, ll.AbsoluteContentSize.Y + 12)
    end)

    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 4)
    pad.PaddingRight = UDim.new(0, 4)
    pad.Parent = sf

    return sf
end

local pageSnipe = newPage()
local pageFarm  = newPage()
local pageEvent = newPage()
local pageRun   = newPage()

-- ---------------- tabs ----------------
local tabs = {}

local function buildIcon(kind, parent, color)
    local holder = new("Frame", {
        Size = UDim2.new(0, 15, 0, 15),
        Position = UDim2.new(0, 12, 0.5, -7.5),
        BackgroundTransparency = 1,
    }, parent)

    if kind == "grid" then
        for i = 1, 4 do
            local x = (i - 1) % 2
            local y = math.floor((i - 1) / 2)
            local sq = new("Frame", {
                Size = UDim2.new(0, 6, 0, 6),
                Position = UDim2.new(0, x * 9, 0, y * 9),
                BackgroundColor3 = color,
                BorderSizePixel = 0,
            }, holder)
            corner(sq, 2)
        end
    elseif kind == "orbit" then
        local ring = new("Frame", {
            Size = UDim2.new(0, 13, 0, 13),
            Position = UDim2.new(0, 1, 0, 1),
            BackgroundTransparency = 1,
        }, holder)
        stroke(ring, color, 1.4)
        corner(ring, 7)

        local sat = new("Frame", {
            Size = UDim2.new(0, 4, 0, 4),
            Position = UDim2.new(0, 11, 0, 0),
            BackgroundColor3 = color,
            BorderSizePixel = 0,
        }, holder)
        corner(sat, 2)
    else
        local ring = new("Frame", {
            Size = UDim2.new(0, 13, 0, 13),
            Position = UDim2.new(0, 1, 0, 1),
            BackgroundTransparency = 1,
        }, holder)
        stroke(ring, color, 1.6)
        corner(ring, 7)

        local dot = new("Frame", {
            Size = UDim2.new(0, 4, 0, 4),
            Position = UDim2.new(0.5, -2, 0.5, -2),
            BackgroundColor3 = color,
            BorderSizePixel = 0,
        }, holder)
        corner(dot, 2)
    end
    return holder
end

local function tintIcon(holder, color)
    for _, ch in ipairs(holder:GetChildren()) do
        if ch:IsA("Frame") then
            if ch.BackgroundTransparency < 1 then
                ch.BackgroundColor3 = color
            end
            local s = ch:FindFirstChildOfClass("UIStroke")
            if s then s.Color = color end
        end
    end
end

local function addTab(name, kind, title, subtitle)
    local item = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundColor3 = Color3.fromRGB(25, 24, 42),
        Text = "",
        BorderSizePixel = 0,
        AutoButtonColor = false,
    }, tabList)
    corner(item, 9)

    local bar = new("Frame", {
        Size = UDim2.new(0, 3, 0, 16),
        Position = UDim2.new(0, 0, 0.5, -8),
        BackgroundColor3 = ACCENT,
        BorderSizePixel = 0,
        BackgroundTransparency = 1,
    }, item)
    corner(bar, 2)

    local icon = buildIcon(kind, item, SUB)

    local txt = mkLabel({
        Text = name, Font = Enum.Font.GothamBold, TextSize = 12,
        TextColor3 = SUB,
        Size = UDim2.new(1, -44, 1, 0), Position = UDim2.new(0, 38, 0, 0),
    }, item)

    local tab = {
        item = item, bar = bar, icon = icon, txt = txt,
        page = nil, title = title, sub = subtitle,
    }
    table.insert(tabs, tab)

    item.MouseEnter:Connect(function()
        if not tab.active then tw(item, 0.14, { BackgroundColor3 = Color3.fromRGB(31, 30, 52) }) end
    end)
    item.MouseLeave:Connect(function()
        if not tab.active then tw(item, 0.14, { BackgroundColor3 = Color3.fromRGB(25, 24, 42) }) end
    end)

    return tab
end

local tabSnipe = addTab("Auto Snipe", "ring",  "Auto Snipe",       "ยิงสัตว์อัตโนมัติในระยะสโคป + เป้าพิเศษ")
local tabFarm  = addTab("Farm & Shop", "grid", "Farm & Shop",      "สัตว์เลี้ยง ปืน อัปเกรด AFK และรับรางวัล")
local tabEvent = addTab("Event & TP",  "ring", "Event & Teleport", "อีเวนต์ SnowGlobe วาร์ปจุดสำคัญ และความเร็ว")
local tabRun   = addTab("Auto Run",   "orbit", "Auto Run",         "รันซ้ำอัตโนมัติเฉพาะแมพ Snipe For Animals")

tabSnipe.page = pageSnipe
tabFarm.page  = pageFarm
tabEvent.page = pageEvent
tabRun.page   = pageRun

local function selectTab(tab)
    for _, t in ipairs(tabs) do
        t.active = false
        t.page.Visible = false
        t.bar.BackgroundTransparency = 1
        t.item.BackgroundColor3 = Color3.fromRGB(25, 24, 42)
        t.txt.TextColor3 = SUB
        tintIcon(t.icon, SUB)
    end
    tab.active = true
    tab.page.Visible = true
    tab.bar.BackgroundTransparency = 0
    tab.item.BackgroundColor3 = Color3.fromRGB(44, 36, 24)
    tab.txt.TextColor3 = ACCENT
    tintIcon(tab.icon, ACCENT)
    pageTitle.Text = tab.title
    pageSub.Text = tab.sub

    tab.page.Position = UDim2.new(0, PAGE_X + 14, 0, PAGE_Y)
    tw(tab.page, 0.18, { Position = UDim2.new(0, PAGE_X, 0, PAGE_Y) })
end

tabSnipe.item.MouseButton1Click:Connect(function() selectTab(tabSnipe) end)
tabFarm.item.MouseButton1Click:Connect(function() selectTab(tabFarm) end)
tabEvent.item.MouseButton1Click:Connect(function() selectTab(tabEvent) end)
tabRun.item.MouseButton1Click:Connect(function() selectTab(tabRun) end)

-- ============================================================
-- widgets
-- ============================================================
local function addSection(parent, text)
    local holder = new("Frame", {
        Size = UDim2.new(1, -8, 0, 26),
        BackgroundTransparency = 1,
    }, parent)

    mkLabel({
        Text = text, Font = Enum.Font.GothamBold, TextSize = 9,
        TextColor3 = ACCENT,
        Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 2, 0, 4),
    }, holder)

    new("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.new(0, 0, 0, 24),
        BackgroundColor3 = LINE,
        BorderSizePixel = 0,
    }, holder)

    return holder
end

local function addToggle(parent, id, name, desc, default, cb)
    local h = desc and 64 or 48
    local row = new("TextButton", {
        Size = UDim2.new(1, -8, 0, h),
        BackgroundColor3 = CARD,
        Text = "",
        BorderSizePixel = 0,
        AutoButtonColor = false,
    }, parent)
    corner(row, 10)

    row.MouseEnter:Connect(function() tw(row, 0.14, { BackgroundColor3 = CARD_HOVER }) end)
    row.MouseLeave:Connect(function() tw(row, 0.14, { BackgroundColor3 = CARD }) end)

    mkLabel({
        Text = name, Font = Enum.Font.GothamBold, TextSize = 13,
        Size = UDim2.new(1, -80, 0, 16), Position = UDim2.new(0, 14, 0, desc and 12 or 16),
    }, row)

    if desc then
        mkLabel({
            Text = desc, TextSize = 10, TextColor3 = SUB,
            Size = UDim2.new(1, -80, 0, 14), Position = UDim2.new(0, 14, 0, 33),
        }, row)
    end

    local dot = new("Frame", {
        Size = UDim2.new(0, 24, 0, 24),
        Position = UDim2.new(1, -38, 0.5, -12),
        BackgroundColor3 = TRACK,
        BorderSizePixel = 0,
    }, row)
    corner(dot, 12)

    local check = mkLabel({
        Text = "✓", Font = Enum.Font.GothamBold, TextSize = 13,
        TextColor3 = Color3.fromRGB(30, 21, 6),
        Size = UDim2.new(1, 0, 1, 0),
        TextXAlignment = Enum.TextXAlignment.Center,
        TextTransparency = 1,
    }, dot)

    local state = default and true or false
    local function render(animate)
        if animate then
            tw(dot, 0.15, { BackgroundColor3 = state and ACCENT or TRACK })
        else
            dot.BackgroundColor3 = state and ACCENT or TRACK
        end
        check.TextTransparency = state and 0 or 1
    end
    render(false)

    Hub.Toggles[id] = function(v)
        state = v and true or false
        render(true)
    end

    row.MouseButton1Click:Connect(function()
        state = not state
        render(true)
        if cb then pcall(cb, state) end
    end)

    return row
end

local function addSlider(parent, name, min, max, default, cb)
    local row = new("Frame", {
        Size = UDim2.new(1, -8, 0, 70),
        BackgroundColor3 = CARD,
        BorderSizePixel = 0,
    }, parent)
    corner(row, 10)

    mkLabel({
        Text = name, Font = Enum.Font.GothamBold, TextSize = 13,
        Size = UDim2.new(1, -110, 0, 16), Position = UDim2.new(0, 14, 0, 12),
    }, row)

    local val = mkLabel({
        Text = tostring(default), Font = Enum.Font.GothamBold, TextSize = 13,
        TextColor3 = ACCENT, TextXAlignment = Enum.TextXAlignment.Right,
        Size = UDim2.new(0, 74, 0, 16), Position = UDim2.new(1, -88, 0, 12),
    }, row)

    local track = new("Frame", {
        Size = UDim2.new(1, -28, 0, 4),
        Position = UDim2.new(0, 14, 0, 46),
        BackgroundColor3 = TRACK,
        BorderSizePixel = 0,
    }, row)
    corner(track, 2)

    local fill = new("Frame", {
        Size = UDim2.new((default - min) / (max - min), 0, 1, 0),
        BackgroundColor3 = ACCENT,
        BorderSizePixel = 0,
    }, track)
    corner(fill, 2)
    grad(fill, ACCENT_SOFT, ACCENT_DEEP, 0)

    local knob = new("Frame", {
        Size = UDim2.new(0, 14, 0, 14),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new((default - min) / (max - min), 0, 0.5, 0),
        BackgroundColor3 = ACCENT_SOFT,
        BorderSizePixel = 0,
    }, track)
    corner(knob, 7)
    stroke(knob, ACCENT_DEEP, 2)

    local function set(v)
        v = math.clamp(v, min, max)
        local frac = (v - min) / (max - min)
        fill.Size = UDim2.new(frac, 0, 1, 0)
        knob.Position = UDim2.new(frac, 0, 0.5, 0)
        val.Text = tostring(math.floor(v * 100 + 0.5) / 100)
        if cb then pcall(cb, v) end
    end

    local hit = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 30),
        Position = UDim2.new(0, 0, 0, 36),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
    }, row)

    local sliding = false
    local function upd(input)
        local rel = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        set(min + (max - min) * rel)
    end

    hit.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            upd(i)
        end
    end)

    table.insert(Hub.Conns, UIS.InputChanged:Connect(function(i)
        if sliding and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            upd(i)
        end
    end))

    table.insert(Hub.Conns, UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            sliding = false
        end
    end))

    set(default)
    return row
end

local function addKeybind(parent, name, desc, defaultKey, cb)
    local row = new("Frame", {
        Size = UDim2.new(1, -8, 0, 60),
        BackgroundColor3 = CARD,
        BorderSizePixel = 0,
    }, parent)
    corner(row, 10)

    mkLabel({
        Text = name, Font = Enum.Font.GothamBold, TextSize = 13,
        Size = UDim2.new(1, -110, 0, 16), Position = UDim2.new(0, 14, 0, 12),
    }, row)

    mkLabel({
        Text = desc or "", TextSize = 10, TextColor3 = SUB,
        Size = UDim2.new(1, -110, 0, 14), Position = UDim2.new(0, 14, 0, 31),
    }, row)

    local currentKey = defaultKey

    local btn = new("TextButton", {
        Size = UDim2.new(0, 64, 0, 28),
        Position = UDim2.new(1, -78, 0.5, -14),
        BackgroundColor3 = Color3.fromRGB(48, 41, 28),
        Text = currentKey.Name,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = ACCENT,
        BorderSizePixel = 0,
        AutoButtonColor = false,
    }, row)
    corner(btn, 8)
    stroke(btn, Color3.fromRGB(82, 68, 42), 1)

    local listening = false
    btn.MouseButton1Click:Connect(function()
        listening = true
        Hub.Listening = true
        btn.Text = "..."
        btn.TextColor3 = ACCENT_SOFT
    end)

    table.insert(Hub.Conns, UIS.InputBegan:Connect(function(input)
        if not listening then return end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end

        if input.KeyCode == Enum.KeyCode.Escape then
            listening = false
            Hub.Listening = false
            btn.Text = currentKey.Name
            btn.TextColor3 = ACCENT
            return
        end

        listening = false
        Hub.Listening = false
        currentKey = input.KeyCode
        btn.Text = currentKey.Name
        btn.TextColor3 = ACCENT
        if cb then pcall(cb, input.KeyCode) end
    end))

    return row
end

local function addAction(parent, name, desc, cb)
    local row = new("TextButton", {
        Size = UDim2.new(1, -8, 0, desc and 56 or 44),
        BackgroundColor3 = CARD,
        Text = "",
        BorderSizePixel = 0,
        AutoButtonColor = false,
    }, parent)
    corner(row, 10)

    row.MouseEnter:Connect(function() tw(row, 0.14, { BackgroundColor3 = CARD_HOVER }) end)
    row.MouseLeave:Connect(function() tw(row, 0.14, { BackgroundColor3 = CARD }) end)

    mkLabel({
        Text = name, Font = Enum.Font.GothamBold, TextSize = 13,
        Size = UDim2.new(1, -60, 0, 16), Position = UDim2.new(0, 14, 0, desc and 10 or 14),
    }, row)

    if desc then
        mkLabel({
            Text = desc, TextSize = 10, TextColor3 = SUB,
            Size = UDim2.new(1, -60, 0, 14), Position = UDim2.new(0, 14, 0, 29),
        }, row)
    end

    mkLabel({
        Text = "›", Font = Enum.Font.GothamBold, TextSize = 18,
        TextColor3 = ACCENT, TextXAlignment = Enum.TextXAlignment.Center,
        Size = UDim2.new(0, 20, 1, 0), Position = UDim2.new(1, -32, 0, 0),
    }, row)

    row.MouseButton1Click:Connect(function()
        if cb then pcall(cb) end
    end)

    return row
end

local function addInfo(parent, title, value, valueColor)
    local row = new("Frame", {
        Size = UDim2.new(1, -8, 0, 54),
        BackgroundColor3 = CARD,
        BorderSizePixel = 0,
    }, parent)
    corner(row, 10)

    mkLabel({
        Text = title, Font = Enum.Font.GothamBold, TextSize = 12,
        Size = UDim2.new(1, -28, 0, 16), Position = UDim2.new(0, 14, 0, 10),
    }, row)

    mkLabel({
        Text = value, TextSize = 10, TextColor3 = valueColor or SUB,
        Size = UDim2.new(1, -28, 0, 14), Position = UDim2.new(0, 14, 0, 29),
    }, row)

    return row
end

-- ============================================================
-- toasts
-- ============================================================
local toasts = {}

local function restack()
    for i, t in ipairs(toasts) do
        tw(t, 0.18, { Position = UDim2.new(1, -276, 0, 18 + (i - 1) * 48) })
    end
end

local function notify(text)
    if not Hub.Flags.Notify then return end

    local holder = new("Frame", {
        Size = UDim2.new(0, 250, 0, 40),
        Position = UDim2.new(1, 0, 0, 18),
        BackgroundColor3 = Color3.fromRGB(27, 26, 46),
        BorderSizePixel = 0,
        ZIndex = 50,
    }, sg)
    corner(holder, 10)
    stroke(holder, Color3.fromRGB(78, 66, 44), 1)

    local accentBar = new("Frame", {
        Size = UDim2.new(0, 3, 0, 18),
        Position = UDim2.new(0, 0, 0.5, -9),
        BackgroundColor3 = ACCENT,
        BorderSizePixel = 0,
        ZIndex = 51,
    }, holder)
    corner(accentBar, 2)

    mkLabel({
        Text = text, Font = Enum.Font.GothamBold, TextSize = 12,
        Size = UDim2.new(1, -26, 1, 0), Position = UDim2.new(0, 14, 0, 0),
        ZIndex = 51,
    }, holder)

    table.insert(toasts, 1, holder)
    restack()

    task.delay(2.4, function()
        for i, t in ipairs(toasts) do
            if t == holder then
                table.remove(toasts, i)
                break
            end
        end
        pcall(function() holder:Destroy() end)
        restack()
    end)
end
Hub.Notify = notify

-- ============================================================
-- background animation
-- ============================================================
task.spawn(function()
    local t0 = os.clock()
    while Hub.Running do
        local t = os.clock() - t0

        for i = 1, #stars do
            local s = stars[i]
            s.obj.BackgroundTransparency = s.base + s.amp * math.sin(t * s.speed + s.phase)
        end

        starLayer.Position = UDim2.new(0, 12 + math.sin(t * 0.09) * 7, 0, 12 + math.cos(t * 0.07) * 5)

        glowAUs.Scale = 0.94 + 0.10 * math.sin(t * 0.35)
        glowBUs.Scale = 0.92 + 0.12 * math.sin(t * 0.28 + 2.1)
        glowCUs.Scale = 0.95 + 0.09 * math.sin(t * 0.42 + 4.0)

        glowA.Position = UDim2.new(0, -110 + math.sin(t * 0.18) * 14, 0, -120 + math.cos(t * 0.14) * 10)
        glowB.Position = UDim2.new(1, -150 + math.cos(t * 0.16) * 12, 1, -110 + math.sin(t * 0.12) * 12)

        logoStroke.Transparency = 0.45 + 0.25 * math.sin(t * 1.4)

        task.wait(0.07)
    end
end)

task.spawn(function()
    while Hub.Running do
        sheen.Position = UDim2.new(0, -220, 0, 0)
        local t = tw(sheen, 1.5, { Position = UDim2.new(1, 90, 0, 0) }, Enum.EasingStyle.Linear)
        t.Completed:Wait()
        task.wait(3.6)
    end
end)

-- ============================================================
-- game helpers (Snipe For Animals)
-- ============================================================
local function getHRP()
    local char = LP.Character
    return char and char:FindFirstChild("HumanoidRootPart") or nil
end

local function teleportTo(cf)
    local hrp = getHRP()
    if hrp and cf then
        hrp.CFrame = cf
    end
end

local function getShootingLineCFrame()
    local zones = CollectionService:GetTagged("ScopeZone")
    for _, z in ipairs(zones) do
        if z:IsA("BasePart") and z:IsDescendantOf(workspace) then
            return z.CFrame * CFrame.new(0, z.Size.Y / 2 + 3, 0)
        end
    end
    return nil
end

local function isOnShootingLine()
    local hrp = getHRP()
    if not hrp then return false end
    for _, z in ipairs(CollectionService:GetTagged("ScopeZone")) do
        if z:IsA("BasePart") and z:IsDescendantOf(workspace) then
            local rel = z.CFrame:PointToObjectSpace(hrp.Position)
            if math.abs(rel.X) <= z.Size.X * 0.55 and math.abs(rel.Z) <= z.Size.Z * 0.55 then
                return true
            end
        end
    end
    return false
end

local function canShootZ(z)
    if ScopeReach and type(ScopeReach.canShoot) == "function" then
        local ok, res = pcall(ScopeReach.canShoot, LP, z)
        if ok then return res == true end
    end
    return true
end

local function animalScore(model)
    local name = model.Name
    if HerdMod and type(HerdMod.catchOdds) == "function" then
        local ok, odds = pcall(HerdMod.catchOdds, name, 1, nil)
        if ok and type(odds) == "number" then
            return odds
        end
    end
    local ok, pivot = pcall(function() return model:GetPivot().Position end)
    return ok and pivot and math.abs(pivot.Z) or 0
end

local function pickBestHerdAnimal()
    local herdView = workspace:FindFirstChild("HerdView")
    if not herdView then return nil, nil end

    local bestModel, bestId, bestScore = nil, nil, -math.huge
    for _, m in ipairs(herdView:GetChildren()) do
        if m:IsA("Model") then
            local hid = m:GetAttribute("HerdId")
            if hid ~= nil then
                local okPos, pos = pcall(function() return m:GetPivot().Position end)
                if okPos and pos and canShootZ(pos.Z) then
                    local score = Hub.Flags.PrioritizeRarest and animalScore(m) or -math.abs(pos.Z)
                    if score > bestScore then
                        bestModel, bestId, bestScore = m, hid, score
                    end
                end
            end
        end
    end
    return bestModel, bestId
end

local function buyAndEquipBestGun()
    if not (R.GunShopBuy and R.GunShopEquip) then return end
    local money = tonumber(LP:GetAttribute("Money")) or 0
    local currentGun = tonumber(LP:GetAttribute("GunId")) or 1

    if GunShop and GunShop.Guns then
        local owned = {}
        if type(GunShop.owned) == "function" then
            local ok, res = pcall(GunShop.owned, LP)
            if ok and type(res) == "table" then owned = res end
        end

        local bestOwnedId = currentGun
        for _, g in ipairs(GunShop.Guns) do
            local id = g[1]
            local price = g[4]
            if type(GunShop.price) == "function" then
                local ok, p = pcall(GunShop.price, LP, { Id = id, Price = price })
                if ok and type(p) == "number" then price = p end
            end
            if owned[id] then
                if id > bestOwnedId then bestOwnedId = id end
            elseif type(price) == "number" and money >= price then
                pcall(function() R.GunShopBuy:FireServer(id) end)
                if id > bestOwnedId then bestOwnedId = id end
            end
        end

        if bestOwnedId and bestOwnedId ~= currentGun then
            pcall(function() R.GunShopEquip:FireServer(bestOwnedId) end)
        end
    else
        -- Fallback when executor cannot require(GunShop): try buying/equipping next gun IDs cleanly
        for id = currentGun + 1, math.min(currentGun + 3, 25) do
            pcall(function() R.GunShopBuy:FireServer(id) end)
            pcall(function() R.GunShopEquip:FireServer(id) end)
        end
    end
end

local function claimAllTrails()
    if not R.ClaimTrail then return end
    local stages = workspace:FindFirstChild("Stages")
    if not stages then return end
    for _, st in ipairs(stages:GetChildren()) do
        pcall(function() R.ClaimTrail:FireServer(st.Name) end)
    end
end

-- ============================================================
-- TAB 1: AUTO SNIPE
-- ============================================================
addSection(pageSnipe, "ระบบยิงอัตโนมัติ")

addToggle(pageSnipe, "notify", "เปิดแจ้งเตือน", "แสดงข้อความแจ้งเตือนมุมขวาบน", true, function(v)
    Hub.Flags.Notify = v
end)

addToggle(pageSnipe, "autosnipe", "ออโต้ยิงสัตว์ (Auto Snipe)", "สแกน HerdView ในระยะสโคปแล้วยิงผ่าน HerdShoot", false, function(v)
    Hub.Flags.AutoSnipe = v
    notify("Auto Snipe: " .. (v and "ON" or "OFF"))
end)

addToggle(pageSnipe, "autoline", "ดึงตัวขึ้นเส้นยิงอัตโนมัติ", "วาร์ปไปยืนบน ScopeZone เพื่อไม่ให้เซิร์ฟปฏิเสธ (Line)", true, function(v)
    Hub.Flags.AutoLine = v
end)

addToggle(pageSnipe, "rarest", "เลือกยิงตัวหายากก่อน", "จัดลำดับความหายากจาก Herd.catchOdds ก่อนยิง", true, function(v)
    Hub.Flags.PrioritizeRarest = v
end)

addToggle(pageSnipe, "luckysnipe", "เปิด Lucky Snipe", "ซิงก์ LuckySnipeSwitch และส่งค่า Lucky ตอนยิง", false, function(v)
    Hub.Flags.UseLuckySnipe = v
    if R.LuckySnipeSwitch then
        pcall(function() R.LuckySnipeSwitch:FireServer(v) end)
    end
    notify("Lucky Snipe: " .. (v and "ON" or "OFF"))
end)

addSlider(pageSnipe, "ดีเลย์การยิง (วินาที)", 0.3, 2.0, 0.35, function(v)
    Hub.Flags.SnipeDelay = v
end)

addToggle(pageSnipe, "shottarget", "ออโต้ยิงเป้าพิเศษ (ShotTarget)", "ยิงวัตถุแท็ก ShotTarget ในระยะสโคปอัตโนมัติ", false, function(v)
    Hub.Flags.AutoShotTargets = v
    notify("Auto ShotTarget: " .. (v and "ON" or "OFF"))
end)

addSection(pageSnipe, "KEYBINDS")

addKeybind(pageSnipe, "เปิดปิด Auto Snipe", "ปุ่มลัดเปิดปิดการยิงสัตว์อัตโนมัติ", Enum.KeyCode.C, function(k)
    Hub.Flags.SnipeKey = k
end)

addKeybind(pageSnipe, "ซ่อน / แสดงเมนู", "ย่อเมนูเป็นปุ่มลอย", Enum.KeyCode.K, function(k)
    Hub.Flags.ToggleKey = k
    pillKey.Text = k.Name
end)

-- ============================================================
-- TAB 2: FARM & SHOP
-- ============================================================
addSection(pageFarm, "สัตว์เลี้ยงและกระเป๋า")

addToggle(pageFarm, "equipbest", "ออโต้ใส่สัตว์เลี้ยงดีสุด", "เรียก EggAction: EquipBest อัตโนมัติเมื่อกระเป๋าอัปเดต", false, function(v)
    Hub.Flags.AutoEquipBest = v
    if v and R.EggAction then
        pcall(function() R.EggAction:FireServer("EquipBest") end)
    end
    notify("Auto Equip Best: " .. (v and "ON" or "OFF"))
end)

addToggle(pageFarm, "sellall", "ออโต้ขายสัตว์ทั้งหมด", "เรียก EggAction: SellAll ตามรอบเวลาที่ตั้งไว้", false, function(v)
    Hub.Flags.AutoSellAll = v
    notify("Auto Sell All: " .. (v and "ON" or "OFF"))
end)

addSlider(pageFarm, "รอบเวลาขายอัตโนมัติ (วินาที)", 2, 60, 5, function(v)
    Hub.Flags.SellInterval = v
end)

addAction(pageFarm, "ใส่สัตว์เลี้ยงดีสุดตอนนี้", "ส่ง EquipBest ทันทีหนึ่งครั้ง", function()
    if R.EggAction then
        pcall(function() R.EggAction:FireServer("EquipBest") end)
        notify("Equipped best pets")
    end
end)

addAction(pageFarm, "ขายสัตว์ทั้งหมดตอนนี้", "ส่ง SellAll ทันทีหนึ่งครั้ง", function()
    if R.EggAction then
        pcall(function() R.EggAction:FireServer("SellAll") end)
        notify("Sold all pets")
    end
end)

addSection(pageFarm, "ปืนและอัปเกรด")

addToggle(pageFarm, "autobuygun", "ออโต้ซื้อและใส่ปืนดีสุด", "เช็กเงินแล้วซื้อ/ใส่ปืนระดับสูงสุดที่ซื้อได้อัตโนมัติ", false, function(v)
    Hub.Flags.AutoBuyGun = v
    if v then buyAndEquipBestGun() end
    notify("Auto Buy Gun: " .. (v and "ON" or "OFF"))
end)

addToggle(pageFarm, "afkupgrade", "ออโต้อัปเกรด AFK Dummy", "เรียก AfkUpgrade อัตโนมัติทุก 3 วินาที", false, function(v)
    Hub.Flags.AutoAfkUpgrade = v
    notify("Auto AFK Upgrade: " .. (v and "ON" or "OFF"))
end)

addAction(pageFarm, "รับรางวัล Event Claim", "เรียก EventClaim หนึ่งครั้ง", function()
    if R.EventClaim then
        pcall(function() R.EventClaim:InvokeServer() end)
        notify("Requested EventClaim")
    else
        notify("EventClaim remote missing")
    end
end)

addAction(pageFarm, "รับ Trail ทุกด่านที่ปลดแล้ว", "วนส่ง ClaimTrail ให้ทุก Stage ในแมพ", function()
    claimAllTrails()
    notify("Claimed available trails")
end)

-- ============================================================
-- TAB 3: EVENT & TELEPORT
-- ============================================================
addSection(pageEvent, "อีเวนต์ SNOWGLOBE")

addToggle(pageEvent, "snowglobe", "ออโต้ตี SnowGlobe (Yeti / Boss)", "สแกน YetiId และบอสแล้วยิงผ่าน SnowGlobeHit", false, function(v)
    Hub.Flags.AutoSnowGlobe = v
    notify("Auto SnowGlobe: " .. (v and "ON" or "OFF"))
end)

addSection(pageEvent, "วาร์ปจุดสำคัญ")

addAction(pageEvent, "วาร์ปไปเส้นยิง (ScopeZone)", "ย้ายตัวละครไปยืนบนเส้นยิงทันที", function()
    local cf = getShootingLineCFrame()
    if cf then
        teleportTo(cf)
        notify("Teleported to Shooting Line")
    else
        notify("ScopeZone not found")
    end
end)

addAction(pageEvent, "วาร์ปไปร้านปืน (GunShopPad)", "ย้ายตัวละครไปหน้าร้านขายปืน", function()
    local pads = CollectionService:GetTagged("GunShopPad")
    for _, p in ipairs(pads) do
        if p:IsA("BasePart") then
            teleportTo(p.CFrame * CFrame.new(0, 4, 0))
            notify("Teleported to Gun Shop")
            return
        end
    end
    notify("GunShopPad not found")
end)

addAction(pageEvent, "วาร์ปไปจุด AFK Station ของตัวเอง", "ย้ายไปหน้าป้าย AFK ประจำตัว", function()
    local stations = workspace:FindFirstChild("AfkStations")
    local mine = stations and stations:FindFirstChild(tostring(LP.UserId))
    if mine then
        local ok, cf = pcall(function() return mine:GetPivot() end)
        if ok and cf then
            teleportTo(cf * CFrame.new(0, 4, 0))
            notify("Teleported to AFK Station")
            return
        end
    end
    notify("AFK Station not found")
end)

addSection(pageEvent, "การเคลื่อนที่")

addToggle(pageEvent, "speed", "เปิดวิ่งไว (WalkSpeed)", "ปรับความเร็วเดินของตัวละคร", false, function(v)
    Hub.Flags.SpeedEnabled = v
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.WalkSpeed = v and Hub.Flags.WalkSpeed or 16
    end
end)

addSlider(pageEvent, "ความเร็วเดิน", 16, 120, 32, function(v)
    Hub.Flags.WalkSpeed = v
    if Hub.Flags.SpeedEnabled then
        local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = v end
    end
end)

-- ============================================================
-- TAB 4: AUTO RUN (LOCKED TO SNIPE FOR ANIMALS ONLY)
-- ============================================================
local function queueSelf(on)
    if not QUEUE_FN then return false, "executor ไม่รองรับ queue_on_teleport" end

    local code = ""
    if on then
        code = string.format(
            'if game.GameId == %d then loadstring(game:HttpGet("%s"))() end',
            THIS_GAME_ID,
            SELF_URL
        )
    end

    return pcall(QUEUE_FN, code)
end

local function setAutoRun(on)
    Hub.Flags.AutoRun = on
    if on then
        local ok, err = queueSelf(true)
        if ok then
            notify("Auto Run (SFA only): ON")
        else
            notify("Auto Run: executor ไม่รองรับ")
            if err then warn("[Nongfinland] queue failed: " .. tostring(err)) end
        end
    else
        pcall(queueSelf, false)
        notify("Auto Run: OFF")
    end
end

addSection(pageRun, "ออโต้รัน (เฉพาะ Snipe For Animals)")

addToggle(pageRun, "autorun", "ออโต้รันเฉพาะแมพนี้", "รีจอย/ย้ายเซิร์ฟใน Snipe For Animals แล้วรันเอง (ไม่รันในแมพอื่น)", false, function(v)
    setAutoRun(v)
end)

addSection(pageRun, "สถานะ")

addInfo(
    pageRun,
    "Executor รองรับคิวอัตโนมัติ",
    QUEUE_FN and "รองรับ — ล็อกเฉพาะ GameId " .. tostring(THIS_GAME_ID) or "ไม่รองรับ — ใช้ตัวเฝ้า GUI แทน",
    QUEUE_FN and GREEN or RED
)

addInfo(pageRun, "แหล่งที่ใช้รันซ้ำ", SELF_URL)

addAction(pageRun, "ทดสอบคิวตอนนี้", "สั่งคิวเฉพาะ Snipe For Animals ทันทีหนึ่งครั้ง", function()
    local ok, err = queueSelf(true)
    if ok then
        notify("Queued for Snipe For Animals only")
    else
        notify("Queue failed")
        if err then warn("[Nongfinland] " .. tostring(err)) end
    end
end)

addAction(pageRun, "ล้างคิว", "ยกเลิกการรันอัตโนมัติที่ตั้งไว้", function()
    pcall(queueSelf, false)
    notify("Queue cleared")
end)

task.spawn(function()
    while Hub.Running do
        task.wait(2)
        if Hub.Flags.AutoRun and not sg.Parent and game.GameId == THIS_GAME_ID then
            pcall(function()
                loadstring(game:HttpGet(SELF_URL))()
            end)
            break
        end
    end
end)

-- ============================================================
-- BACKGROUND LOOPS
-- ============================================================

-- Auto Snipe loop
task.spawn(function()
    while Hub.Running do
        if Hub.Flags.AutoSnipe and R.HerdShoot then
            pcall(function()
                if Hub.Flags.AutoLine and not isOnShootingLine() then
                    local lineCf = getShootingLineCFrame()
                    if lineCf then teleportTo(lineCf) end
                end

                local model, herdId = pickBestHerdAnimal()
                if model and herdId ~= nil then
                    local okPos, pos = pcall(function() return model:GetPivot().Position end)
                    if okPos and pos and R.ShotFx then
                        R.ShotFx:FireServer(pos)
                    end
                    R.HerdShoot:FireServer(herdId, Hub.Flags.UseLuckySnipe == true)
                end
            end)
            task.wait(math.max(Hub.Flags.SnipeDelay, 0.3))
        else
            task.wait(0.2)
        end
    end
end)

-- Auto ShotTarget loop
task.spawn(function()
    while Hub.Running do
        if Hub.Flags.AutoShotTargets and R.ShotTarget then
            pcall(function()
                for _, part in ipairs(CollectionService:GetTagged("ShotTarget")) do
                    if part:IsA("BasePart") and part:IsDescendantOf(workspace) and canShootZ(part.Position.Z) then
                        if R.ShotFx then R.ShotFx:FireServer(part.Position) end
                        R.ShotTarget:FireServer(part, part.Position)
                        task.wait(0.15)
                    end
                end
            end)
            task.wait(0.35)
        else
            task.wait(0.25)
        end
    end
end)

-- Auto Equip Best on EggState update
if R.EggState then
    table.insert(Hub.Conns, R.EggState.OnClientEvent:Connect(function()
        if Hub.Running and Hub.Flags.AutoEquipBest and R.EggAction then
            pcall(function() R.EggAction:FireServer("EquipBest") end)
        end
    end))
end

-- Auto Sell All loop
task.spawn(function()
    while Hub.Running do
        if Hub.Flags.AutoSellAll and R.EggAction then
            pcall(function() R.EggAction:FireServer("SellAll") end)
            task.wait(math.max(Hub.Flags.SellInterval, 2))
        else
            task.wait(0.5)
        end
    end
end)

-- Auto Buy Gun & AFK Upgrade loop
task.spawn(function()
    while Hub.Running do
        if Hub.Flags.AutoBuyGun then
            pcall(buyAndEquipBestGun)
        end
        if Hub.Flags.AutoAfkUpgrade and R.AfkUpgrade then
            pcall(function() R.AfkUpgrade:FireServer() end)
        end
        task.wait(3)
    end
end)

-- Auto SnowGlobe Event loop
task.spawn(function()
    while Hub.Running do
        if Hub.Flags.AutoSnowGlobe and R.SnowGlobeHit then
            pcall(function()
                local hitYeti = false
                for _, inst in ipairs(workspace:GetDescendants()) do
                    if inst:IsA("Model") then
                        local yid = inst:GetAttribute("YetiId")
                        if yid ~= nil then
                            R.SnowGlobeHit:FireServer("Yeti", yid)
                            hitYeti = true
                            task.wait(0.1)
                        end
                    end
                end
                if not hitYeti and (RS:GetAttribute("SnowGlobeCore") ~= nil or RS:GetAttribute("SnowGlobeDown") ~= nil) then
                    R.SnowGlobeHit:FireServer("Boss", true)
                end
            end)
            task.wait(0.25)
        else
            task.wait(0.4)
        end
    end
end)

-- WalkSpeed persistence
task.spawn(function()
    while Hub.Running do
        if Hub.Flags.SpeedEnabled then
            local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
            if hum and hum.WalkSpeed ~= Hub.Flags.WalkSpeed then
                hum.WalkSpeed = Hub.Flags.WalkSpeed
            end
        end
        task.wait(0.4)
    end
end)

-- ============================================================
-- MINIMIZE / ORB / RESIZE
-- ============================================================
local orb = new("TextButton", {
    Size = UDim2.new(0, 48, 0, 48),
    Position = UDim2.new(0, 20, 0.5, -24),
    BackgroundColor3 = ACCENT,
    Text = "N",
    TextColor3 = Color3.fromRGB(32, 22, 6),
    Font = Enum.Font.GothamBold,
    TextSize = 19,
    BorderSizePixel = 0,
    Visible = false,
    AutoButtonColor = false,
    ZIndex = 5,
}, sg)
corner(orb, 24)
stroke(orb, ACCENT_SOFT, 1.6, 0.4)
grad(orb, ACCENT_SOFT, ACCENT_DEEP, 45)
Hub.Orb = orb

local orbitDot = new("Frame", {
    Size = UDim2.new(0, 5, 0, 5),
    BackgroundColor3 = ACCENT_SOFT,
    BorderSizePixel = 0,
    ZIndex = 6,
}, orb)
corner(orbitDot, 3)

local minimized = false

local function setMinimized(state)
    minimized = state
    winRoot.Visible = not state
    orb.Visible = state
end

minBtn.MouseButton1Click:Connect(function() setMinimized(true) end)
orb.MouseButton1Click:Connect(function() setMinimized(false) end)
closeBtn.MouseButton1Click:Connect(function() pcall(function() Hub.Stop() end) end)

local maximized = false
maxBtn.MouseButton1Click:Connect(function()
    maximized = not maximized
    if maximized then
        tw(winRoot, 0.2, { Size = UDim2.new(0, BIG_W, 0, BIG_H) })
    else
        tw(winRoot, 0.2, { Size = UDim2.new(0, BASE_W, 0, BASE_H) })
    end
end)

task.spawn(function()
    local a = 0
    while Hub.Running do
        a = a + 0.06
        local r = 31
        orbitDot.Position = UDim2.new(0.5, math.cos(a * 1.7) * r - 2.5, 0.5, math.sin(a * 1.7) * r - 2.5)
        task.wait(0.05)
    end
end)

local grip = new("TextButton", {
    Size = UDim2.new(0, 18, 0, 18),
    Position = UDim2.new(1, -20, 1, -20),
    BackgroundTransparency = 1,
    Text = "",
    AutoButtonColor = false,
    ZIndex = 8,
}, main)

for i = 1, 3 do
    local ln = new("Frame", {
        Size = UDim2.new(0, 3 + i * 3, 0, 1),
        Position = UDim2.new(1, -4 - i * 3, 1, -6 - i * 4),
        BackgroundColor3 = Color3.fromRGB(86, 82, 122),
        BorderSizePixel = 0,
    }, grip)
    corner(ln, 1)
end

local resizing, resizeStart, resizeSize
grip.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        resizing = true
        resizeStart = i.Position
        resizeSize = winRoot.AbsoluteSize
    end
end)

table.insert(Hub.Conns, UIS.InputChanged:Connect(function(i)
    if resizing and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - resizeStart
        local w = math.clamp(resizeSize.X + d.X, MIN_W, 1100)
        local h = math.clamp(resizeSize.Y + d.Y, MIN_H, 820)
        winRoot.Size = UDim2.new(0, w, 0, h)
    end
end))

table.insert(Hub.Conns, UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        resizing = false
    end
end))

-- ============================================================
-- KEYBINDS
-- ============================================================
local function syncToggle(id, v)
    local f = Hub.Toggles[id]
    if f then f(v) end
end

table.insert(Hub.Conns, UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if Hub.Listening then return end
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end

    local f = Hub.Flags

    if input.KeyCode == f.ToggleKey then
        setMinimized(not minimized)
        return
    end

    if input.KeyCode == f.SnipeKey then
        f.AutoSnipe = not f.AutoSnipe
        syncToggle("autosnipe", f.AutoSnipe)
        notify("Auto Snipe: " .. (f.AutoSnipe and "ON" or "OFF"))
    end
end))

-- ============================================================
-- ANTI-AFK
-- ============================================================
table.insert(Hub.Conns, LP.Idled:Connect(function()
    pcall(function()
        VU:CaptureController()
        VU:ClickButton2(Vector2.new())
    end)
end))

-- ============================================================
-- STOP
-- ============================================================
function Hub.Stop()
    Hub.Running = false

    for _, c in ipairs(Hub.Conns) do
        pcall(function() c:Disconnect() end)
    end
    Hub.Conns = {}

    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if hum and Hub.Flags.SpeedEnabled then
        pcall(function() hum.WalkSpeed = 16 end)
    end

    pcall(function() sg:Destroy() end)
    if getgenv().Nongfinland == Hub then
        getgenv().Nongfinland = nil
    end
end

-- ============================================================
-- BOOT
-- ============================================================
selectTab(tabSnipe)
notify("Nongfinland | Snipe For Animals loaded")
print("[Nongfinland] Snipe For Animals loaded | HerdShoot=" .. tostring(R.HerdShoot ~= nil))
loadSharedModulesAsync()
