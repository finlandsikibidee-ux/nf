--[[
    Nongfinland Hub | Saimai Town
    Single-file executor build.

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
local LP      = Players.LocalPlayer

local Hub = {
    Running = true,
    Flags   = {},
    Conns   = {},
    Ignore  = {},
    Toggles = {},
    Listening = false,
}
getgenv().Nongfinland = Hub

-- CombatRemote may sit anywhere under ReplicatedStorage
local CombatRemote = RS:FindFirstChild("CombatRemote", true)

-- ---------------- palette ----------------
local ACCENT  = Color3.fromRGB(150, 100, 255)
local ACCENT2 = Color3.fromRGB(200, 170, 255)
local BG      = Color3.fromRGB(16, 16, 22)
local PANEL   = Color3.fromRGB(28, 28, 38)
local PANEL2  = Color3.fromRGB(40, 40, 54)
local TXT     = Color3.fromRGB(238, 238, 248)
local SUB     = Color3.fromRGB(150, 150, 168)
local RED     = Color3.fromRGB(255, 110, 110)

-- ---------------- flags ----------------
Hub.Flags = {
    Notify        = true,
    SmoothHotbar  = false,
    AutoEmo       = false,
    EmoRange      = 15,
    Crit          = false,
    CritRange     = 15,
    CritDelay     = 0.2,
    Dance         = false,
    NoEmoFriends  = false,
    EmoKey        = Enum.KeyCode.C,
    CritKey       = Enum.KeyCode.X,
    DanceKey      = Enum.KeyCode.V,
}

-- ---------------- helpers ----------------
local function corner(o, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 8)
    c.Parent = o
    return c
end

local function stroke(o, col, th)
    local s = Instance.new("UIStroke")
    s.Color = col or Color3.fromRGB(70, 60, 110)
    s.Thickness = th or 1
    s.Parent = o
    return s
end

local function label(parent, text, size, color, bold)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Size = size
    l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
    l.Text = text
    l.TextColor3 = color or TXT
    l.TextSize = 14
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextTruncate = Enum.TextTruncate.AtEnd
    l.Parent = parent
    return l
end

-- ---------------- gui root ----------------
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

-- ---------------- window ----------------
local main = Instance.new("Frame")
main.Size = UDim2.new(0, 470, 0, 440)
main.Position = UDim2.new(0.5, -235, 0.5, -220)
main.BackgroundColor3 = BG
main.BorderSizePixel = 0
main.Parent = sg
corner(main, 12)
stroke(main, Color3.fromRGB(80, 65, 130), 1.5)

local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 44)
titleBar.BackgroundTransparency = 1
titleBar.Parent = main

local title = label(titleBar, "Nongfinland", UDim2.new(0, 200, 0, 24), ACCENT, true)
title.Position = UDim2.new(0, 16, 0, 8)
title.TextSize = 18

local sub = label(titleBar, "Saimai Town", UDim2.new(0, 200, 0, 14), SUB)
sub.Position = UDim2.new(0, 16, 0, 28)
sub.TextSize = 11

local function topBtn(text, xoff, col)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 26, 0, 26)
    b.Position = UDim2.new(1, xoff, 0, 9)
    b.BackgroundColor3 = PANEL2
    b.Text = text
    b.TextColor3 = col or TXT
    b.Font = Enum.Font.GothamBold
    b.TextSize = 15
    b.BorderSizePixel = 0
    b.Parent = titleBar
    corner(b, 6)
    return b
end

local minBtn = topBtn("–", -66)
local closeBtn = topBtn("×", -36, RED)

-- drag (mouse + touch)
local dragging, dragStart, startPos
titleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = main.Position
    end
end)

table.insert(Hub.Conns, UIS.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end))

table.insert(Hub.Conns, UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end))

-- ---------------- tabs ----------------
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -20, 0, 32)
tabBar.Position = UDim2.new(0, 10, 0, 48)
tabBar.BackgroundTransparency = 1
tabBar.Parent = main

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 6)
tabLayout.Parent = tabBar

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -20, 1, -92)
content.Position = UDim2.new(0, 10, 0, 86)
content.BackgroundTransparency = 1
content.Parent = main

local function newPage()
    local sf = Instance.new("ScrollingFrame")
    sf.Size = UDim2.new(1, 0, 1, 0)
    sf.BackgroundTransparency = 1
    sf.BorderSizePixel = 0
    sf.ScrollBarThickness = 4
    sf.ScrollBarImageColor3 = ACCENT
    sf.CanvasSize = UDim2.new(0, 0, 0, 0)
    sf.Visible = false
    sf.Parent = content

    local ll = Instance.new("UIListLayout")
    ll.Padding = UDim.new(0, 6)
    ll.Parent = sf
    ll:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        sf.CanvasSize = UDim2.new(0, 0, 0, ll.AbsoluteContentSize.Y + 8)
    end)
    return sf
end

local pageMain = newPage()
local pageEmo = newPage()
local tabButtons = {}

local function makeTab(name, page)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 110, 1, 0)
    b.BackgroundColor3 = PANEL
    b.Text = name
    b.TextColor3 = SUB
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.BorderSizePixel = 0
    b.Parent = tabBar
    corner(b, 8)

    b.MouseButton1Click:Connect(function()
        for _, p in ipairs({pageMain, pageEmo}) do p.Visible = false end
        for _, t in ipairs(tabButtons) do
            t.BackgroundColor3 = PANEL
            t.TextColor3 = SUB
        end
        page.Visible = true
        b.BackgroundColor3 = ACCENT
        b.TextColor3 = Color3.new(1, 1, 1)
    end)

    table.insert(tabButtons, b)
    return b
end

makeTab("Main", pageMain)
makeTab("Emo Settings", pageEmo)

-- ---------------- widgets ----------------
local function addSection(parent, text)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, -10, 0, 26)
    f.BackgroundTransparency = 1
    f.Parent = parent
    local l = label(f, text, UDim2.new(1, 0, 1, 0), ACCENT, true)
    l.TextSize = 13
    return f
end

local function addToggle(parent, name, desc, default, cb)
    local h = desc and 54 or 40
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -10, 0, h)
    row.BackgroundColor3 = PANEL
    row.BorderSizePixel = 0
    row.Parent = parent
    corner(row, 8)

    local t = label(row, name, UDim2.new(1, -80, 0, 18), TXT, true)
    t.Position = UDim2.new(0, 12, 0, desc and 8 or 11)

    if desc then
        local d = label(row, desc, UDim2.new(1, -80, 0, 14), SUB)
        d.Position = UDim2.new(0, 12, 0, 28)
        d.TextSize = 11
    end

    local sw = Instance.new("Frame")
    sw.Size = UDim2.new(0, 42, 0, 22)
    sw.Position = UDim2.new(1, -54, 0.5, -11)
    sw.BackgroundColor3 = PANEL2
    sw.BorderSizePixel = 0
    sw.Parent = row
    corner(sw, 11)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = UDim2.new(0, 3, 0.5, -8)
    knob.BackgroundColor3 = Color3.fromRGB(210, 210, 220)
    knob.BorderSizePixel = 0
    knob.Parent = sw
    corner(knob, 8)

    local state = default and true or false
    local function render()
        sw.BackgroundColor3 = state and ACCENT or PANEL2
        knob.Position = state and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
    end
    render()

    -- lets keybinds push the visual state back into the switch
    Hub.Toggles[name] = function(v)
        state = v and true or false
        render()
    end

    local btn = Instance.new("TextButton")
    btn.BackgroundTransparency = 1
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.Text = ""
    btn.Parent = row
    btn.MouseButton1Click:Connect(function()
        state = not state
        render()
        if cb then pcall(cb, state) end
    end)

    return row
end

local function addSlider(parent, name, desc, min, max, default, cb)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -10, 0, 58)
    row.BackgroundColor3 = PANEL
    row.BorderSizePixel = 0
    row.Parent = parent
    corner(row, 8)

    local t = label(row, name, UDim2.new(1, -90, 0, 18), TXT, true)
    t.Position = UDim2.new(0, 12, 0, 8)

    local val = label(row, tostring(default), UDim2.new(0, 70, 0, 18), ACCENT, true)
    val.Position = UDim2.new(1, -82, 0, 8)
    val.TextXAlignment = Enum.TextXAlignment.Right

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -24, 0, 6)
    bar.Position = UDim2.new(0, 12, 0, 38)
    bar.BackgroundColor3 = PANEL2
    bar.BorderSizePixel = 0
    bar.Parent = row
    corner(bar, 3)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = ACCENT
    fill.BorderSizePixel = 0
    fill.Parent = bar
    corner(fill, 3)

    local function set(v)
        v = math.clamp(v, min, max)
        fill.Size = UDim2.new((v - min) / (max - min), 0, 1, 0)
        val.Text = tostring(math.floor(v * 100 + 0.5) / 100)
        if cb then pcall(cb, v) end
    end

    local track = Instance.new("TextButton")
    track.BackgroundTransparency = 1
    track.Size = UDim2.new(1, 0, 0, 24)
    track.Position = UDim2.new(0, 0, 0, 30)
    track.Text = ""
    track.Parent = row

    local drag = false
    local function upd(input)
        local rel = math.clamp((input.Position.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
        set(min + (max - min) * rel)
    end

    track.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = true
            upd(i)
        end
    end)

    table.insert(Hub.Conns, UIS.InputChanged:Connect(function(i)
        if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            upd(i)
        end
    end))

    table.insert(Hub.Conns, UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = false
        end
    end))

    set(default)
    return row
end

local function addKeybind(parent, name, desc, defaultKey, cb)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -10, 0, 44)
    row.BackgroundColor3 = PANEL
    row.BorderSizePixel = 0
    row.Parent = parent
    corner(row, 8)

    local t = label(row, name, UDim2.new(1, -100, 0, 18), TXT, true)
    t.Position = UDim2.new(0, 12, 0, 6)

    local d = label(row, desc or "", UDim2.new(1, -100, 0, 14), SUB)
    d.Position = UDim2.new(0, 12, 0, 24)
    d.TextSize = 11

    local currentKey = defaultKey

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 56, 0, 26)
    btn.Position = UDim2.new(1, -68, 0.5, -13)
    btn.BackgroundColor3 = PANEL2
    btn.Text = currentKey.Name
    btn.TextColor3 = ACCENT
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.BorderSizePixel = 0
    btn.Parent = row
    corner(btn, 6)

    local listening = false
    btn.MouseButton1Click:Connect(function()
        listening = true
        Hub.Listening = true
        btn.Text = "..."
    end)

    table.insert(Hub.Conns, UIS.InputBegan:Connect(function(input, gp)
        if not listening then return end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end

        if input.KeyCode == Enum.KeyCode.Escape then
            listening = false
            Hub.Listening = false
            btn.Text = currentKey.Name
            return
        end

        listening = false
        Hub.Listening = false
        currentKey = input.KeyCode
        btn.Text = currentKey.Name
        if cb then pcall(cb, input.KeyCode) end
    end))

    return row
end

local function addButton(parent, name, desc, cb)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -10, 0, desc and 50 or 38)
    row.BackgroundColor3 = PANEL
    row.BorderSizePixel = 0
    row.Parent = parent
    corner(row, 8)

    local t = label(row, name, UDim2.new(1, -20, 0, 18), TXT, true)
    t.Position = UDim2.new(0, 12, 0, desc and 8 or 10)

    if desc then
        local d = label(row, desc, UDim2.new(1, -20, 0, 14), SUB)
        d.Position = UDim2.new(0, 12, 0, 28)
        d.TextSize = 11
    end

    local btn = Instance.new("TextButton")
    btn.BackgroundTransparency = 1
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.Text = ""
    btn.Parent = row
    btn.MouseButton1Click:Connect(function()
        if cb then pcall(cb) end
    end)

    return row
end

-- ---------------- notify ----------------
local function notify(text)
    if not Hub.Flags.Notify then return end
    local f = Instance.new("Frame")
    f.Size = UDim2.new(0, 280, 0, 40)
    f.Position = UDim2.new(0.5, -140, 0, 18)
    f.BackgroundColor3 = PANEL
    f.BorderSizePixel = 0
    f.Parent = sg
    corner(f, 8)
    stroke(f, ACCENT, 1)

    local l = label(f, text, UDim2.new(1, -20, 1, 0), TXT, true)
    l.Position = UDim2.new(0, 10, 0, 0)
    l.TextXAlignment = Enum.TextXAlignment.Center

    task.delay(2.5, function()
        pcall(function() f:Destroy() end)
    end)
end
Hub.Notify = notify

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
addSection(pageMain, "MAIN MENU")

addToggle(pageMain, "เปิดแจ้งเตือน", nil, true, function(v)
    Hub.Flags.Notify = v
end)

addToggle(pageMain, "เปิดปุ่มเนียนในกระเป๋า (PC)", "แสดงปุ่มเปิดปิดในกระเป๋าเพื่อความเนียน", false, function(v)
    Hub.Flags.SmoothHotbar = v
    local pg = LP:FindFirstChild("PlayerGui")
    local hud = pg and pg:FindFirstChild("HotbarHUD")
    if hud then hud.Enabled = v end
end)

addToggle(pageMain, "ออโต้อีโม (โกง)", "ตีอัตโนมัติและอีโมเมื่อพันยา, เซ หรือชุบ", false, function(v)
    Hub.Flags.AutoEmo = v
    notify("Auto Emo: " .. (v and "ON" or "OFF"))
end)

addSlider(pageMain, "ระยะอีโม", "ปรับระยะในการอีโม", 5, 60, 15, function(v)
    Hub.Flags.EmoRange = v
end)

addKeybind(pageMain, "เปิดปิด ออโต้อีโม", "กดปุ่ม ปิดเปิด ออโต้อีโม", Enum.KeyCode.C, function(k)
    Hub.Flags.EmoKey = k
end)

addToggle(pageMain, "เพิ่มโอกาสคริ", "ทำให้ไม้คริง่ายขึ้น", false, function(v)
    Hub.Flags.Crit = v
    notify("Crit Boost: " .. (v and "ON" or "OFF"))
end)

addSlider(pageMain, "ระยะเพิ่มคริ", "ปรับระยะเพิ่มคริ", 5, 60, 15, function(v)
    Hub.Flags.CritRange = v
end)

addSlider(pageMain, "ดีเลคริ", "ปรับดีเลคริ (Random Settings)", 0.05, 2, 0.2, function(v)
    Hub.Flags.CritDelay = v
end)

addKeybind(pageMain, "เปิดปิด เพิ่มคริ", "กดปุ่ม ปิดเปิด เพิ่มคริ", Enum.KeyCode.X, function(k)
    Hub.Flags.CritKey = k
end)

addToggle(pageMain, "ตัวรำ", "ตัวจะรำ ภาพไม่ตรง เรื้อนๆ", false, function(v)
    Hub.Flags.Dance = v
    Hub.SetDance(v)
end)

addKeybind(pageMain, "เปิดปิด ตัวรำ", "กดปุ่ม ปิดเปิด ตัวรำ", Enum.KeyCode.V, function(k)
    Hub.Flags.DanceKey = k
end)

-- ============================================================
-- EMO SETTINGS TAB
-- ============================================================
addSection(pageEmo, "EMO SETTINGS")

local picker = Instance.new("Frame")
picker.Size = UDim2.new(1, -10, 0, 210)
picker.BackgroundColor3 = PANEL
picker.BorderSizePixel = 0
picker.Parent = pageEmo
corner(picker, 8)

local pt = label(picker, "เลือกคนที่จะไม่อีโม", UDim2.new(1, -20, 0, 18), TXT, true)
pt.Position = UDim2.new(0, 12, 0, 8)

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -20, 0, 160)
list.Position = UDim2.new(0, 10, 0, 32)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 4
list.ScrollBarImageColor3 = ACCENT
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.Parent = picker

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 4)
listLayout.Parent = list
listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    list.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y + 6)
end)

local function refreshPlayers()
    for _, c in ipairs(list:GetChildren()) do
        if c:IsA("TextButton") then c:Destroy() end
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local b = Instance.new("TextButton")
            b.Size = UDim2.new(1, -6, 0, 28)
            b.BackgroundColor3 = Hub.Ignore[plr.Name] and ACCENT or PANEL2
            b.Text = " " .. plr.Name
            b.TextColor3 = TXT
            b.TextSize = 13
            b.Font = Enum.Font.Gotham
            b.TextXAlignment = Enum.TextXAlignment.Left
            b.BorderSizePixel = 0
            b.Parent = list
            corner(b, 6)

            b.MouseButton1Click:Connect(function()
                Hub.Ignore[plr.Name] = (not Hub.Ignore[plr.Name]) or nil
                b.BackgroundColor3 = Hub.Ignore[plr.Name] and ACCENT or PANEL2
            end)
        end
    end
end

refreshPlayers()
Hub.RefreshPlayers = refreshPlayers

addButton(pageEmo, "Refresh Player Dropdown", "รีเฟรชรายชื่อผู้เล่น", function()
    refreshPlayers()
    notify("Refreshed player list")
end)

addToggle(pageEmo, "ไม่อีโมเพื่อน", "ไม่อีโมเพื่อนที่เลือกไว้", false, function(v)
    Hub.Flags.NoEmoFriends = v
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
                    -- 1) attack so the server issues a fresh swingNonce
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

                    -- 2) reuse the captured nonce for meleeContact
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
-- KEYBINDS
-- ============================================================
local function syncToggle(name, v)
    local f = Hub.Toggles[name]
    if f then f(v) end
end

table.insert(Hub.Conns, UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if Hub.Listening then return end
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end

    local f = Hub.Flags
    if input.KeyCode == f.EmoKey then
        f.AutoEmo = not f.AutoEmo
        syncToggle("ออโต้อีโม (โกง)", f.AutoEmo)
        notify("Auto Emo: " .. (f.AutoEmo and "ON" or "OFF"))
    elseif input.KeyCode == f.CritKey then
        f.Crit = not f.Crit
        syncToggle("เพิ่มโอกาสคริ", f.Crit)
        notify("Crit Boost: " .. (f.Crit and "ON" or "OFF"))
    elseif input.KeyCode == f.DanceKey then
        f.Dance = not f.Dance
        syncToggle("ตัวรำ", f.Dance)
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
-- MINIMIZE / ORB / CLOSE
-- ============================================================
local minimized = false

local orb = Instance.new("TextButton")
orb.Size = UDim2.new(0, 46, 0, 46)
orb.Position = UDim2.new(0, 20, 0.5, -23)
orb.BackgroundColor3 = ACCENT
orb.Text = "N"
orb.TextColor3 = Color3.new(1, 1, 1)
orb.Font = Enum.Font.GothamBold
orb.TextSize = 20
orb.BorderSizePixel = 0
orb.Visible = false
orb.Parent = sg
corner(orb, 23)
stroke(orb, ACCENT2, 1.5)
Hub.Orb = orb

minBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    main.Visible = not minimized
    orb.Visible = minimized
end)

orb.MouseButton1Click:Connect(function()
    minimized = false
    main.Visible = true
    orb.Visible = false
end)

closeBtn.MouseButton1Click:Connect(function()
    pcall(function() Hub.Stop() end)
end)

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
-- OPEN DEFAULT TAB
-- ============================================================
pageMain.Visible = true
tabButtons[1].BackgroundColor3 = ACCENT
tabButtons[1].TextColor3 = Color3.new(1, 1, 1)

notify("Nongfinland loaded")
print("[Nongfinland] loaded | CombatRemote=" .. tostring(CombatRemote ~= nil))
