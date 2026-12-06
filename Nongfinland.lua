--[[
    Nongfinland Hub | Saimai Town
    Single-file executor build — v3 "deep space"

    Run:
      1) paste this whole file into your executor and hit Execute
      2) or host it and run:  loadstring(game:HttpGet("<raw url>"))()
]]

if getgenv().Nongfinland then
    pcall(function() getgenv().Nongfinland.Stop() end)
end

local Players = game:GetService("Players")
local RS      = game:GetService("ReplicatedStorage")
local UIS     = game:GetService("UserInputService")
local VU      = game:GetService("VirtualUser")
local TS      = game:GetService("TweenService")
local LP      = Players.LocalPlayer

local Hub = {
    Running   = true,
    Flags     = {},
    Conns     = {},
    Ignore    = {},
    Toggles   = {},
    Listening = false,
}
getgenv().Nongfinland = Hub

local CombatRemote = RS:FindFirstChild("CombatRemote", true)

-- where this hub lives, so auto-run can re-fetch it
local DEFAULT_URL = "https://raw.githubusercontent.com/finlandsikibidee-ux/nf/main/Loader.lua"
local SELF_URL = getgenv().NongfinlandSource or DEFAULT_URL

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
    Notify       = true,
    SmoothHotbar = false,
    AutoEmo      = false,
    EmoRange     = 15,
    Crit         = false,
    CritRange    = 15,
    CritDelay    = 0.2,
    Dance        = false,
    NoEmoFriends = false,
    AutoRun      = false,
    EmoKey       = Enum.KeyCode.C,
    CritKey      = Enum.KeyCode.X,
    DanceKey     = Enum.KeyCode.V,
    ToggleKey    = Enum.KeyCode.K,
}

-- ============================================================
-- helpers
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

-- soft glow built from stacked circles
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
    Text = "Saimai Town", TextSize = 11, TextColor3 = SUB,
    Size = UDim2.new(0, 220, 0, 14), Position = UDim2.new(0, 62, 0, 34),
}, titleBar)

-- sheen that sweeps across the header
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
    Size = UDim2.new(1, -16, 0, 220),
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
    BackgroundColor3 = CombatRemote and GREEN or RED,
    BorderSizePixel = 0,
}, statusWrap)
corner(statusDot, 4)

mkLabel({
    Text = CombatRemote and "CombatRemote ready" or "CombatRemote missing",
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
    Text = "Main Menu", Font = Enum.Font.GothamBold, TextSize = 16,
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

local pageMain = newPage()
local pageEmo = newPage()
local pageRun = newPage()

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

local tabMain = addTab("Main", "grid", "Main Menu", "ระบบหลักของฮับ")
local tabEmo = addTab("Emo Settings", "ring", "Emo Settings", "ตั้งค่าการอีโมและคนที่ไม่อีโม")
local tabRun = addTab("Auto Run", "orbit", "Auto Run", "รันสคริปต์ซ้ำอัตโนมัติหลังเปลี่ยนแมพ")

tabMain.page = pageMain
tabEmo.page = pageEmo
tabRun.page = pageRun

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

tabMain.item.MouseButton1Click:Connect(function() selectTab(tabMain) end)
tabEmo.item.MouseButton1Click:Connect(function() selectTab(tabEmo) end)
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

    table.insert(Hub.Conns, UIS.InputBegan:Connect(function(input, gp)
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

-- header sheen sweep
task.spawn(function()
    while Hub.Running do
        sheen.Position = UDim2.new(0, -220, 0, 0)
        local t = tw(sheen, 1.5, { Position = UDim2.new(1, 90, 0, 0) }, Enum.EasingStyle.Linear)
        t.Completed:Wait()
        task.wait(3.6)
    end
end)

-- ============================================================
-- swingNonce capture
-- ============================================================
Hub.Nonce = nil
if CombatRemote then
    table.insert(Hub.Conns, CombatRemote.OnClientEvent:Connect(function(...)
        for i = 1, select("#", ...) do
            local a = select(i, ...)
            if type(a) == "table" and a.swingNonce ~= nil then
                Hub.Nonce = tonumber(a.swingNonce) or a.swingNonce
                break
            end
        end
    end))
end

-- ============================================================
-- MAIN TAB
-- ============================================================
addSection(pageMain, "ระบบหลัก")

addToggle(pageMain, "notify", "เปิดแจ้งเตือน", "แสดงข้อความแจ้งเตือนมุมขวาบน", true, function(v)
    Hub.Flags.Notify = v
end)

addToggle(pageMain, "hotbar", "เปิดปุ่มเนียนในกระเป๋า (PC)", "แสดงปุ่มเปิดปิดในกระเป๋าเพื่อความเนียน", false, function(v)
    Hub.Flags.SmoothHotbar = v
    local pg = LP:FindFirstChild("PlayerGui")
    local hud = pg and pg:FindFirstChild("HotbarHUD")
    if hud then hud.Enabled = v end
end)

addSection(pageMain, "ออโต้อีโม")

addToggle(pageMain, "autoemo", "ออโต้อีโม (โกง)", "ตีอัตโนมัติและอีโมเมื่อพันยา, เซ หรือชุบ", false, function(v)
    Hub.Flags.AutoEmo = v
    notify("Auto Emo: " .. (v and "ON" or "OFF"))
end)

addSlider(pageMain, "ระยะอีโม", 5, 60, 15, function(v)
    Hub.Flags.EmoRange = v
end)

addKeybind(pageMain, "เปิดปิด ออโต้อีโม", "กดปุ่ม ปิดเปิด ออโต้อีโม", Enum.KeyCode.C, function(k)
    Hub.Flags.EmoKey = k
end)

addSection(pageMain, "คริติคอล")

addToggle(pageMain, "crit", "เพิ่มโอกาสคริ", "ทำให้ไม้คริง่ายขึ้น", false, function(v)
    Hub.Flags.Crit = v
    notify("Crit Boost: " .. (v and "ON" or "OFF"))
end)

addSlider(pageMain, "ระยะเพิ่มคริ", 5, 60, 15, function(v)
    Hub.Flags.CritRange = v
end)

addSlider(pageMain, "ดีเลคริ", 0.05, 2, 0.2, function(v)
    Hub.Flags.CritDelay = v
end)

addKeybind(pageMain, "เปิดปิด เพิ่มคริ", "กดปุ่ม ปิดเปิด เพิ่มคริ", Enum.KeyCode.X, function(k)
    Hub.Flags.CritKey = k
end)

addSection(pageMain, "อื่นๆ")

addToggle(pageMain, "dance", "ตัวรำ", "ตัวจะรำ ภาพไม่ตรง เรื้อนๆ", false, function(v)
    Hub.Flags.Dance = v
    Hub.SetDance(v)
end)

addKeybind(pageMain, "เปิดปิด ตัวรำ", "กดปุ่ม ปิดเปิด ตัวรำ", Enum.KeyCode.V, function(k)
    Hub.Flags.DanceKey = k
end)

addSection(pageMain, "INTERFACE")

addKeybind(pageMain, "ซ่อน / แสดงเมนู", "ย่อเมนูเป็นปุ่มลอย", Enum.KeyCode.K, function(k)
    Hub.Flags.ToggleKey = k
    pillKey.Text = k.Name
end)

-- ============================================================
-- EMO SETTINGS TAB
-- ============================================================
addSection(pageEmo, "รายชื่อผู้เล่น")

local picker = new("Frame", {
    Size = UDim2.new(1, -8, 0, 330),
    BackgroundColor3 = CARD,
    BorderSizePixel = 0,
}, pageEmo)
corner(picker, 10)

mkLabel({
    Text = "เลือกคนที่จะไม่อีโม", Font = Enum.Font.GothamBold, TextSize = 13,
    Size = UDim2.new(1, -28, 0, 16), Position = UDim2.new(0, 14, 0, 12),
}, picker)

mkLabel({
    Text = "กดที่ชื่อเพื่อเพิ่มหรือเอาออก", TextSize = 10, TextColor3 = SUB,
    Size = UDim2.new(1, -28, 0, 14), Position = UDim2.new(0, 14, 0, 30),
}, picker)

local list = new("ScrollingFrame", {
    Size = UDim2.new(1, -20, 0, 258),
    Position = UDim2.new(0, 10, 0, 56),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = ACCENT,
    ScrollBarImageTransparency = 0.4,
    CanvasSize = UDim2.new(0, 0, 0, 0),
}, picker)

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 5)
listLayout.Parent = list
listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    list.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y + 8)
end)

local function refreshPlayers()
    for _, c in ipairs(list:GetChildren()) do
        if c:IsA("GuiObject") and c.Name == "PlayerRow" then
            c:Destroy()
        end
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local selected = Hub.Ignore[plr.Name] and true or false

            local row = new("TextButton", {
                Name = "PlayerRow",
                Size = UDim2.new(1, -6, 0, 44),
                BackgroundColor3 = selected and Color3.fromRGB(56, 45, 27) or Color3.fromRGB(43, 42, 66),
                Text = "",
                BorderSizePixel = 0,
                AutoButtonColor = false,
            }, list)
            corner(row, 8)

            local avatar = new("ImageLabel", {
                Size = UDim2.new(0, 28, 0, 28),
                Position = UDim2.new(0, 9, 0.5, -14),
                BackgroundColor3 = Color3.fromRGB(30, 29, 48),
                BorderSizePixel = 0,
                Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(plr.UserId) .. "&w=48&h=48",
            }, row)
            corner(avatar, 14)
            local avStroke = stroke(avatar, selected and ACCENT or Color3.fromRGB(64, 62, 94), 1.4)

            mkLabel({
                Text = plr.Name, Font = Enum.Font.GothamBold, TextSize = 12,
                TextColor3 = TXT,
                Size = UDim2.new(1, -110, 1, 0), Position = UDim2.new(0, 46, 0, 0),
            }, row)

            local mark = new("Frame", {
                Size = UDim2.new(0, 20, 0, 20),
                Position = UDim2.new(1, -30, 0.5, -10),
                BackgroundColor3 = selected and ACCENT or Color3.fromRGB(56, 54, 84),
                BorderSizePixel = 0,
            }, row)
            corner(mark, 10)

            if selected then
                mkLabel({
                    Text = "✓", Font = Enum.Font.GothamBold, TextSize = 11,
                    TextColor3 = Color3.fromRGB(30, 21, 6),
                    Size = UDim2.new(1, 0, 1, 0),
                    TextXAlignment = Enum.TextXAlignment.Center,
                }, mark)
            end

            row.MouseButton1Click:Connect(function()
                Hub.Ignore[plr.Name] = (not Hub.Ignore[plr.Name]) or nil
                local on = Hub.Ignore[plr.Name] and true or false

                row.BackgroundColor3 = on and Color3.fromRGB(56, 45, 27) or Color3.fromRGB(43, 42, 66)
                mark.BackgroundColor3 = on and ACCENT or Color3.fromRGB(56, 54, 84)
                avStroke.Color = on and ACCENT or Color3.fromRGB(64, 62, 94)

                for _, ch in ipairs(mark:GetChildren()) do
                    if ch:IsA("TextLabel") then ch:Destroy() end
                end
                if on then
                    mkLabel({
                        Text = "✓", Font = Enum.Font.GothamBold, TextSize = 11,
                        TextColor3 = Color3.fromRGB(30, 21, 6),
                        Size = UDim2.new(1, 0, 1, 0),
                        TextXAlignment = Enum.TextXAlignment.Center,
                    }, mark)
                end
            end)
        end
    end
end

refreshPlayers()
Hub.RefreshPlayers = refreshPlayers

addAction(pageEmo, "รีเฟรชรายชื่อ", "ดึงรายชื่อผู้เล่นในเซิร์ฟเวอร์ใหม่", function()
    refreshPlayers()
    notify("Refreshed player list")
end)

addToggle(pageEmo, "nofriend", "ไม่อีโมเพื่อน", "ข้ามคนที่เลือกไว้ด้านบน", false, function(v)
    Hub.Flags.NoEmoFriends = v
end)

-- ============================================================
-- AUTO RUN TAB
-- ============================================================
local function queueSelf(on)
    if not QUEUE_FN then return false, "executor ไม่รองรับ queue_on_teleport" end

    local code = ""
    if on then
        code = string.format('loadstring(game:HttpGet("%s"))()', SELF_URL)
    end

    return pcall(QUEUE_FN, code)
end

local function setAutoRun(on)
    Hub.Flags.AutoRun = on
    if on then
        local ok, err = queueSelf(true)
        if ok then
            notify("Auto Run: ON")
        else
            notify("Auto Run: executor ไม่รองรับ")
            if err then warn("[Nongfinland] queue failed: " .. tostring(err)) end
        end
    else
        pcall(queueSelf, false)
        notify("Auto Run: OFF")
    end
end

addSection(pageRun, "ออโต้รัน")

addToggle(pageRun, "autorun", "ออโต้รันหลังเปลี่ยนแมพ", "วาร์ปหรือเปลี่ยนเซิร์ฟเวอร์แล้วสคริปต์กลับมาเอง", false, function(v)
    setAutoRun(v)
end)

addSection(pageRun, "สถานะ")

addInfo(
    pageRun,
    "Executor รองรับคิวอัตโนมัติ",
    QUEUE_FN and "รองรับ — พร้อมใช้งาน" or "ไม่รองรับ — ใช้ตัวเฝ้า GUI แทน",
    QUEUE_FN and GREEN or RED
)

addInfo(pageRun, "แหล่งที่ใช้รันซ้ำ", SELF_URL)

addAction(pageRun, "ทดสอบคิวตอนนี้", "สั่งคิวทันทีหนึ่งครั้ง", function()
    local ok, err = queueSelf(true)
    if ok then
        notify("Queued for next teleport")
    else
        notify("Queue failed")
        if err then warn("[Nongfinland] " .. tostring(err)) end
    end
end)

addAction(pageRun, "ล้างคิว", "ยกเลิกการรันอัตโนมัติที่ตั้งไว้", function()
    pcall(queueSelf, false)
    notify("Queue cleared")
end)

addSection(pageRun, "หมายเหตุ")

addInfo(
    pageRun,
    "ถ้า executor ไม่รองรับ",
    "เปิด Auto Run แล้วสคริปต์จะเฝ้า GUI ไว้ ถ้าหลุดจะรันใหม่ให้ในรอบถัดไป",
    SUB
)

-- watchdog: if the GUI disappears while Auto Run is on, re-execute
task.spawn(function()
    while Hub.Running do
        task.wait(2)
        if Hub.Flags.AutoRun and not sg.Parent then
            pcall(function()
                loadstring(game:HttpGet(SELF_URL))()
            end)
            break
        end
    end
end)

-- ============================================================
-- TARGETING
-- ============================================================
local function getNearestTarget(range)
    local char = LP.Character
    if not char then return nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end

    local best, bestD = nil, math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and not (Hub.Flags.NoEmoFriends and Hub.Ignore[plr.Name]) then
            local c = plr.Character
            if c then
                local phrp = c:FindFirstChild("HumanoidRootPart")
                local hum = c:FindFirstChildOfClass("Humanoid")
                if phrp and hum and hum.Health > 0 then
                    local d = (phrp.Position - hrp.Position).Magnitude
                    if d <= range and d < bestD then
                        best, bestD = c, d
                    end
                end
            end
        end
    end
    return best
end
Hub.GetTarget = getNearestTarget

local function headOf(model)
    return model:FindFirstChild("Head") or model:FindFirstChild("HeadVisual")
end

-- ============================================================
-- AUTO EMO LOOP
-- ============================================================
task.spawn(function()
    local held = false
    while Hub.Running do
        if Hub.Flags.AutoEmo and CombatRemote then
            pcall(function()
                local t = getNearestTarget(Hub.Flags.EmoRange)
                if t then
                    local cam = workspace.CurrentCamera
                    CombatRemote:FireServer("attack", {
                        moveState = "still",
                        shiftHeld = false,
                        stealth = false,
                        target = t,
                        spinDir = "",
                        boostSpin = false,
                        camLook = cam.CFrame.LookVector * Vector3.new(1, 0, 1),
                        moveDir = Vector3.zero,
                    })

                    if Hub.Nonce then
                        CombatRemote:FireServer("meleeContact", {
                            target = t,
                            swingNonce = Hub.Nonce,
                        })
                    end

                    CombatRemote:FireServer("autoEmoHold", { active = true })
                    held = true
                elseif held then
                    CombatRemote:FireServer("autoEmoHold", { active = false })
                    held = false
                end
            end)
            task.wait(0.15)
        else
            if held and CombatRemote then
                pcall(function() CombatRemote:FireServer("autoEmoHold", { active = false }) end)
                held = false
            end
            task.wait(0.2)
        end
    end
end)

-- ============================================================
-- CRIT LOOP
-- ============================================================
task.spawn(function()
    while Hub.Running do
        if Hub.Flags.Crit and CombatRemote then
            pcall(function()
                local t = getNearestTarget(Hub.Flags.CritRange)
                if t and Hub.Nonce then
                    local h = headOf(t)
                    CombatRemote:FireServer("batHeadCrit", {
                        target = t,
                        swingNonce = Hub.Nonce,
                        hitPt = h and h.Position or t:GetPivot().Position,
                    })
                end
            end)
            task.wait(math.max(Hub.Flags.CritDelay, 0.05))
        else
            task.wait(0.15)
        end
    end
end)

-- ============================================================
-- DANCE
-- ============================================================
local danceTrack

function Hub.SetDance(on)
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return end

    if on then
        if danceTrack then pcall(function() danceTrack:Stop() end) end
        local anim = Instance.new("Animation")
        anim.AnimationId = "rbxassetid://507771019"
        local animator = hum:FindFirstChildOfClass("Animator") or hum
        local ok, track = pcall(function() return animator:LoadAnimation(anim) end)
        if ok and track then
            track.Looped = true
            track:Play()
            danceTrack = track
        end
    else
        if danceTrack then pcall(function() danceTrack:Stop() end) end
        danceTrack = nil
    end
end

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

minBtn.MouseButton1Click:Connect(function()
    setMinimized(true)
end)

orb.MouseButton1Click:Connect(function()
    setMinimized(false)
end)

closeBtn.MouseButton1Click:Connect(function()
    pcall(function() Hub.Stop() end)
end)

local maximized = false
maxBtn.MouseButton1Click:Connect(function()
    maximized = not maximized
    if maximized then
        tw(winRoot, 0.2, { Size = UDim2.new(0, BIG_W, 0, BIG_H) })
    else
        tw(winRoot, 0.2, { Size = UDim2.new(0, BASE_W, 0, BASE_H) })
    end
end)

-- orbiting particle around the orb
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

    if input.KeyCode == f.EmoKey then
        f.AutoEmo = not f.AutoEmo
        syncToggle("autoemo", f.AutoEmo)
        notify("Auto Emo: " .. (f.AutoEmo and "ON" or "OFF"))
    elseif input.KeyCode == f.CritKey then
        f.Crit = not f.Crit
        syncToggle("crit", f.Crit)
        notify("Crit Boost: " .. (f.Crit and "ON" or "OFF"))
    elseif input.KeyCode == f.DanceKey then
        f.Dance = not f.Dance
        syncToggle("dance", f.Dance)
        Hub.SetDance(f.Dance)
        notify("Dance: " .. (f.Dance and "ON" or "OFF"))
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

    pcall(function() Hub.SetDance(false) end)
    if CombatRemote then
        pcall(function() CombatRemote:FireServer("autoEmoHold", { active = false }) end)
    end

    pcall(function() sg:Destroy() end)
    if getgenv().Nongfinland == Hub then
        getgenv().Nongfinland = nil
    end
end

-- ============================================================
-- BOOT
-- ============================================================
selectTab(tabMain)
notify("Nongfinland loaded")
print("[Nongfinland] loaded | CombatRemote=" .. tostring(CombatRemote ~= nil))
