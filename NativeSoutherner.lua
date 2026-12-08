--[[
    Nongfinland Hub | Native Southerner
    PlaceId: 129481103505596 | GameId: 10775400864
    Loaded via: loadstring(game:HttpGet("https://raw.githubusercontent.com/finlandsikibidee-ux/nf/main/Loader.lua"))()
]]

local THIS_GAME_ID  = 10775400864
local THIS_PLACE_ID = 129481103505596
local LOADER_URL    = getgenv().NongfinlandLoaderUrl
    or "https://raw.githubusercontent.com/finlandsikibidee-ux/nf/main/Loader.lua"

if getgenv().NongfinlandNSCleanup then
    pcall(getgenv().NongfinlandNSCleanup)
end

-- Services
local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService  = game:GetService("UserInputService")
local RunService        = game:GetService("RunService")
local StarterGui        = game:GetService("StarterGui")
local VirtualUser       = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer

local conns   = {}
local running = true

local function track(c)
    if c then table.insert(conns, c) end
    return c
end

local function toast(msg)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "Nongfinland · NS",
            Text = msg,
            Duration = 4,
        })
    end)
end

-- Remote helpers (resolved lazily so UI always opens immediately)
local function getRemote(name)
    local folder = ReplicatedStorage:FindFirstChild("Remotes")
    if not folder then return nil end
    return folder:FindFirstChild(name)
end

local function invokeRemote(name, ...)
    local r = getRemote(name)
    if not r or not r:IsA("RemoteFunction") then return nil end
    local args = { ... }
    local ok, res = pcall(function()
        return r:InvokeServer(table.unpack(args))
    end)
    if ok then return res end
    return nil
end

local function fireRemote(name, ...)
    local r = getRemote(name)
    if not r or not r:IsA("RemoteEvent") then return false end
    local args = { ... }
    local ok = pcall(function()
        r:FireServer(table.unpack(args))
    end)
    return ok
end

-- Lazy-load ReelSim (never blocks GUI creation)
local ReelSimModule = nil
local function getReelSim()
    if ReelSimModule then return ReelSimModule end
    local ok, mod = pcall(function()
        local shared = ReplicatedStorage:FindFirstChild("Shared")
        local rs = shared and shared:FindFirstChild("ReelSim")
        return rs and require(rs) or nil
    end)
    if ok and type(mod) == "table" and type(mod.new) == "function" and type(mod.step) == "function" then
        ReelSimModule = mod
        return mod
    end
    return nil
end

-- ============================================================================
-- CONFIG & STATS
-- ============================================================================
local Config = {
    AutoFish        = false,
    LegitReelDelay  = true,   -- waits realistic reel time vs fast finish
    CastPower       = 1.0,
    IllegalAction   = 1,      -- 1 = Keep, 2 = Release
    AutoSellFish    = false,

    AutoHarvest     = false,
    HarvestPlots    = 12,
    AutoSellFruit   = false,
    AutoRubberTap   = false,
    AutoSellCrab    = false,

    AutoClaimDaily  = true,
    AutoClaimPlay   = true,
    AutoClaimGroup  = false,

    AntiAFK         = true,
    WalkSpeed       = 16,
    JumpPower       = 50,
    AutoRun         = false,
}

local Stats = {
    fishCaught   = 0,
    harvestCount = 0,
    stateText    = "พร้อมใช้งาน",
    activeCastId = nil,
    fishingBusy  = false,
}

local refreshStatusUI = function() end

-- ============================================================================
-- AUTO FISHING ENGINE (CastLine -> FishingEvent Bite -> HookFish -> ReelSim -> MinigameResult)
-- ============================================================================
local function solveReel(params)
    local rs = getReelSim()
    if not rs or type(params) ~= "table" then
        return true, {}, 60
    end
    local sim = rs.new(params)
    local toggles = {}
    local hold = false
    local maxSteps = math.min(params.maxSteps or 3600, 4000)
    local maxToggles = rs.MAX_TOGGLES or 1500

    for _ = 1, maxSteps do
        local center = (sim.zonePos or 0) + (sim.zs or 0.2) * 0.5
        local wantHold = center < (sim.fishPos or 0.5)
        if wantHold ~= hold and #toggles < maxToggles then
            hold = wantHold
            table.insert(toggles, sim.steps)
        end
        rs.step(sim, hold)
        if sim.broken then
            return false, toggles, sim.steps
        end
        if (sim.progress or 0) >= 1 then
            return true, toggles, sim.steps
        end
        if (sim.progress or 0) <= 0 then
            return false, toggles, sim.steps
        end
    end
    return (sim.progress or 0) >= 1, toggles, sim.steps
end

local function getAimVector()
    local cam = workspace.CurrentCamera
    if cam then
        local lv = cam.CFrame.LookVector
        local flat = Vector3.new(lv.X, 0, lv.Z)
        if flat.Magnitude > 0.001 then
            return flat.Unit
        end
    end
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        return hrp.CFrame.LookVector
    end
    return Vector3.new(0, 0, -1)
end

local function handleBite(castId)
    if not running or not Config.AutoFish then return end
    if Stats.fishingBusy or Stats.activeCastId ~= castId then return end
    Stats.fishingBusy = true
    Stats.stateText = "ปลากินเบ็ด! กำลังดึง..."
    refreshStatusUI()

    task.spawn(function()
        local hookRes = invokeRemote("HookFish", castId)
        if hookRes and hookRes.ok and hookRes.args and hookRes.args.params then
            local won, toggles, steps = solveReel(hookRes.args.params)
            if Config.LegitReelDelay then
                local waitSec = math.clamp((steps or 60) * (1 / 60), 0.6, 4.5)
                task.wait(waitSec)
            else
                task.wait(0.15)
            end
            if running then
                local res = invokeRemote("MinigameResult", castId, won, toggles or {}, steps or 0)
                if res and res.ok then
                    Stats.fishCaught = Stats.fishCaught + 1
                    Stats.stateText = "จับปลาได้แล้ว! (" .. Stats.fishCaught .. ")"
                else
                    Stats.stateText = "รอเหวี่ยงเบ็ดใหม่..."
                end
            end
        end
        Stats.activeCastId = nil
        Stats.fishingBusy = false
        refreshStatusUI()
    end)
end

-- Hook FishingEvent asynchronously
task.spawn(function()
    local t0 = os.clock()
    local ev = nil
    while running and not ev and (os.clock() - t0 < 20) do
        ev = getRemote("FishingEvent")
        if not ev then task.wait(0.5) end
    end
    if not running or not ev then return end

    track(ev.OnClientEvent:Connect(function(kind, data)
        if not running or type(data) ~= "table" then return end
        if kind == "Bite" and data.castId then
            if Config.AutoFish and Stats.activeCastId == data.castId then
                handleBite(data.castId)
            end
        elseif kind == "Lost" or kind == "Ended" then
            if data.castId and data.castId == Stats.activeCastId then
                Stats.activeCastId = nil
                Stats.fishingBusy = false
                refreshStatusUI()
            end
        elseif kind == "Caught" and data.fish and data.fish.id then
            if Config.AutoFish and data.fish.illegal then
                local choice = (Config.IllegalAction == 2) and "Release" or "Keep"
                task.delay(0.25, function()
                    if running then
                        invokeRemote("IllegalChoice", data.fish.id, choice)
                    end
                end)
            end
        end
    end))
end)

-- Auto Fish Cast Loop
task.spawn(function()
    local lastCast = 0
    while running do
        if Config.AutoFish and not Stats.fishingBusy and not Stats.activeCastId then
            if (os.clock() - lastCast) >= 1.2 then
                lastCast = os.clock()
                Stats.stateText = "กำลังเหวี่ยงเบ็ด..."
                refreshStatusUI()
                fireRemote("FishCharge", true)
                task.wait(0.15)
                local res = invokeRemote("CastLine", Config.CastPower, getAimVector())
                if res and res.ok and res.args and res.args.castId then
                    Stats.activeCastId = res.args.castId
                    Stats.stateText = "รอปลากินเบ็ด..."
                    refreshStatusUI()
                else
                    Stats.stateText = "ต้องถือเบ็ดใกล้แหล่งน้ำ"
                    refreshStatusUI()
                    task.wait(1.5)
                end
            end
        elseif Config.AutoFish and Stats.activeCastId and not Stats.fishingBusy and (os.clock() - lastCast) >= 22 then
            -- Timeout safety reset
            invokeRemote("CancelCast")
            Stats.activeCastId = nil
        end
        task.wait(0.3)
    end
end)

-- ============================================================================
-- BACKGROUND FARMING & REWARDS LOOPS
-- ============================================================================
task.spawn(function()
    task.wait(2.0)
    local lastHarvest = 0
    local lastSell    = 0
    local lastClaim   = 0
    local lastRubber  = 0

    while running do
        local now = os.clock()

        if Config.AutoHarvest and (now - lastHarvest) >= 4.0 then
            lastHarvest = now
            for i = 1, Config.HarvestPlots do
                if not running or not Config.AutoHarvest then break end
                local r = invokeRemote("GardenAction", "Harvest", i)
                if r and r.ok then
                    Stats.harvestCount = Stats.harvestCount + 1
                    refreshStatusUI()
                end
                task.wait(0.12)
            end
        end

        if Config.AutoRubberTap and (now - lastRubber) >= 1.2 then
            lastRubber = now
            invokeRemote("RubberJob", "TapFinish")
        end

        if (now - lastSell) >= 8.0 then
            lastSell = now
            if Config.AutoSellFruit then
                invokeRemote("SellFruit")
            end
            if Config.AutoSellCrab then
                invokeRemote("TrapSellBag")
            end
            if Config.AutoSellFish then
                invokeRemote("SellLoad")
            end
        end

        if (now - lastClaim) >= 60.0 then
            lastClaim = now
            if Config.AutoClaimDaily then
                invokeRemote("DailyAction", "Claim")
            end
            if Config.AutoClaimPlay then
                invokeRemote("DailyAction", "ClaimPlay")
            end
            if Config.AutoClaimGroup then
                invokeRemote("DailyAction", "GroupClaim")
            end
        end

        task.wait(0.5)
    end
end)

-- Anti-AFK
track(LocalPlayer.Idled:Connect(function()
    if not running or not Config.AntiAFK then return end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end))

-- WalkSpeed & JumpPower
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

-- Per-map Auto Run on Rejoin (locked strictly to THIS_GAME_ID)
local function applyAutoRun(enabled)
    Config.AutoRun = enabled
    if not enabled then return end
    local qot = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
    if type(qot) == "function" then
        local payload = string.format(
            'if game.GameId == %d then loadstring(game:HttpGet(%q))() end',
            THIS_GAME_ID, LOADER_URL
        )
        pcall(qot, payload)
    end
end

-- ============================================================================
-- DEEP SPACE UI (Immediately visible + draggable NF button + RightShift)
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

local oldGui = guiParent:FindFirstChild("Nongfinland_NS_Hub")
if oldGui then pcall(function() oldGui:Destroy() end) end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "Nongfinland_NS_Hub"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = guiParent

local C = {
    Bg       = Color3.fromRGB(13, 16, 26),
    Panel    = Color3.fromRGB(20, 25, 40),
    Card     = Color3.fromRGB(27, 34, 54),
    CardHi   = Color3.fromRGB(36, 46, 72),
    Accent   = Color3.fromRGB(96, 165, 250),
    AccentDk = Color3.fromRGB(37, 99, 235),
    Green    = Color3.fromRGB(52, 211, 153),
    Red      = Color3.fromRGB(248, 113, 113),
    Text     = Color3.fromRGB(241, 245, 249),
    Muted    = Color3.fromRGB(148, 163, 184),
    Stroke   = Color3.fromRGB(51, 65, 85),
}

local function corner(inst, r)
    local u = Instance.new("UICorner")
    u.CornerRadius = UDim.new(0, r or 8)
    u.Parent = inst
    return u
end

local function stroke(inst, col, th)
    local s = Instance.new("UIStroke")
    s.Color = col or C.Stroke
    s.Thickness = th or 1
    s.Parent = inst
    return s
end

-- Draggable Floating Toggle Pill
local FloatBtn = Instance.new("TextButton")
FloatBtn.Name = "NF_Toggle"
FloatBtn.Size = UDim2.fromOffset(48, 48)
FloatBtn.Position = UDim2.new(0, 16, 0.5, -24)
FloatBtn.BackgroundColor3 = C.AccentDk
FloatBtn.Text = "NF"
FloatBtn.Font = Enum.Font.GothamBold
FloatBtn.TextSize = 18
FloatBtn.TextColor3 = C.Text
FloatBtn.Parent = ScreenGui
corner(FloatBtn, 24)
stroke(FloatBtn, C.Accent, 2)

-- Main Window
local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.fromOffset(500, 390)
Main.Position = UDim2.new(0.5, -250, 0.5, -195)
Main.BackgroundColor3 = C.Bg
Main.Visible = true
Main.Parent = ScreenGui
corner(Main, 12)
stroke(Main, C.Stroke, 1.5)

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 44)
Header.BackgroundColor3 = C.Panel
Header.Parent = Main
corner(Header, 12)

local HeaderFix = Instance.new("Frame")
HeaderFix.Size = UDim2.new(1, 0, 0, 12)
HeaderFix.Position = UDim2.new(0, 0, 1, -12)
HeaderFix.BackgroundColor3 = C.Panel
HeaderFix.BorderSizePixel = 0
HeaderFix.Parent = Header

local TitleLbl = Instance.new("TextLabel")
TitleLbl.Size = UDim2.new(1, -60, 1, 0)
TitleLbl.Position = UDim2.fromOffset(14, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Text = "Nongfinland  ·  Native Southerner"
TitleLbl.Font = Enum.Font.GothamBold
TitleLbl.TextSize = 16
TitleLbl.TextColor3 = C.Text
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.Parent = Header

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.fromOffset(30, 26)
MinBtn.Position = UDim2.new(1, -38, 0.5, -13)
MinBtn.BackgroundColor3 = C.Card
MinBtn.Text = "—"
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 14
MinBtn.TextColor3 = C.Text
MinBtn.Parent = Header
corner(MinBtn, 6)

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
            local delta = inp.Position - dragStart
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
    track(UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
end

makeDraggable(Header, Main)
makeDraggable(FloatBtn, FloatBtn)

-- Status Banner
local StatusBar = Instance.new("Frame")
StatusBar.Size = UDim2.new(1, -20, 0, 32)
StatusBar.Position = UDim2.fromOffset(10, 50)
StatusBar.BackgroundColor3 = C.Card
StatusBar.Parent = Main
corner(StatusBar, 8)
stroke(StatusBar, C.Stroke, 1)

local StatusLbl = Instance.new("TextLabel")
StatusLbl.Size = UDim2.new(1, -16, 1, 0)
StatusLbl.Position = UDim2.fromOffset(8, 0)
StatusLbl.BackgroundTransparency = 1
StatusLbl.Font = Enum.Font.GothamMedium
StatusLbl.TextSize = 12
StatusLbl.TextColor3 = C.Muted
StatusLbl.TextXAlignment = Enum.TextXAlignment.Left
StatusLbl.Text = "พร้อมใช้งาน"
StatusLbl.Parent = StatusBar

-- Tabs
local TabsBar = Instance.new("Frame")
TabsBar.Size = UDim2.new(1, -20, 0, 32)
TabsBar.Position = UDim2.fromOffset(10, 88)
TabsBar.BackgroundTransparency = 1
TabsBar.Parent = Main

local TabsLayout = Instance.new("UIListLayout")
TabsLayout.FillDirection = Enum.FillDirection.Horizontal
TabsLayout.Padding = UDim.new(0, 6)
TabsLayout.Parent = TabsBar

local ContentHolder = Instance.new("Frame")
ContentHolder.Size = UDim2.new(1, -20, 1, -134)
ContentHolder.Position = UDim2.fromOffset(10, 126)
ContentHolder.BackgroundTransparency = 1
ContentHolder.Parent = Main

local tabPages   = {}
local tabButtons = {}

local function selectTab(name)
    for k, page in pairs(tabPages) do
        page.Visible = (k == name)
    end
    for k, btn in pairs(tabButtons) do
        btn.BackgroundColor3 = (k == name) and C.AccentDk or C.Card
        btn.TextColor3 = (k == name) and C.Text or C.Muted
    end
end

local function createTab(name, label)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.25, -5, 1, 0)
    btn.BackgroundColor3 = C.Card
    btn.Text = label
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.TextColor3 = C.Muted
    btn.Parent = TabsBar
    corner(btn, 7)

    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.fromScale(1, 1)
    page.BackgroundTransparency = 1
    page.ScrollBarThickness = 5
    page.ScrollBarImageColor3 = C.Stroke
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Visible = false
    page.Parent = ContentHolder

    local list = Instance.new("UIListLayout")
    list.Padding = UDim.new(0, 6)
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Parent = page

    local pad = Instance.new("UIPadding")
    pad.PaddingRight = UDim.new(0, 6)
    pad.PaddingBottom = UDim.new(0, 8)
    pad.Parent = page

    tabPages[name] = page
    tabButtons[name] = btn
    track(btn.MouseButton1Click:Connect(function() selectTab(name) end))
    return page
end

-- Builders
local function addSection(parent, text)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 0, 20)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.TextColor3 = C.Accent
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = parent
    return lbl
end

local function addToggle(parent, title, defaultVal, onChange)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundColor3 = C.Card
    row.Parent = parent
    corner(row, 8)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -76, 1, 0)
    lbl.Position = UDim2.fromOffset(10, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = title
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 13
    lbl.TextColor3 = C.Text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromOffset(56, 22)
    btn.Position = UDim2.new(1, -64, 0.5, -11)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.Parent = row
    corner(btn, 11)

    local state = defaultVal
    local function render()
        btn.BackgroundColor3 = state and C.Green or C.Stroke
        btn.Text = state and "ON" or "OFF"
        btn.TextColor3 = state and C.Bg or C.Muted
    end
    render()

    track(btn.MouseButton1Click:Connect(function()
        state = not state
        render()
        pcall(onChange, state)
    end))
    return row
end

local function addCycle(parent, title, options, defaultIdx, onChange)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundColor3 = C.Card
    row.Parent = parent
    corner(row, 8)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.5, 0, 1, 0)
    lbl.Position = UDim2.fromOffset(10, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = title
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 13
    lbl.TextColor3 = C.Text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.46, -12, 0, 24)
    btn.Position = UDim2.new(0.54, 4, 0.5, -12)
    btn.BackgroundColor3 = C.CardHi
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.TextColor3 = C.Accent
    btn.Parent = row
    corner(btn, 6)

    local idx = defaultIdx
    local function render() btn.Text = tostring(options[idx]) end
    render()

    track(btn.MouseButton1Click:Connect(function()
        idx = (idx % #options) + 1
        render()
        pcall(onChange, idx, options[idx])
    end))
    return row
end

local function addButton(parent, title, color, onClick)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 32)
    btn.BackgroundColor3 = color or C.AccentDk
    btn.Text = title
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.TextColor3 = C.Text
    btn.Parent = parent
    corner(btn, 8)
    track(btn.MouseButton1Click:Connect(function()
        task.spawn(function() pcall(onClick) end)
    end))
    return btn
end

local function addStepper(parent, title, minV, maxV, stepV, defaultV, onChange)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundColor3 = C.Card
    row.Parent = parent
    corner(row, 8)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -130, 1, 0)
    lbl.Position = UDim2.fromOffset(10, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = title
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 13
    lbl.TextColor3 = C.Text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local minus = Instance.new("TextButton")
    minus.Size = UDim2.fromOffset(28, 22)
    minus.Position = UDim2.new(1, -104, 0.5, -11)
    minus.BackgroundColor3 = C.CardHi
    minus.Text = "-"
    minus.Font = Enum.Font.GothamBold
    minus.TextSize = 14
    minus.TextColor3 = C.Text
    minus.Parent = row
    corner(minus, 6)

    local valLbl = Instance.new("TextLabel")
    valLbl.Size = UDim2.fromOffset(40, 22)
    valLbl.Position = UDim2.new(1, -74, 0.5, -11)
    valLbl.BackgroundTransparency = 1
    valLbl.Font = Enum.Font.GothamBold
    valLbl.TextSize = 12
    valLbl.TextColor3 = C.Accent
    valLbl.Parent = row

    local plus = Instance.new("TextButton")
    plus.Size = UDim2.fromOffset(28, 22)
    plus.Position = UDim2.new(1, -34, 0.5, -11)
    plus.BackgroundColor3 = C.CardHi
    plus.Text = "+"
    plus.Font = Enum.Font.GothamBold
    plus.TextSize = 14
    plus.TextColor3 = C.Text
    plus.Parent = row
    corner(plus, 6)

    local val = defaultV
    local function render() valLbl.Text = tostring(val) end
    render()

    track(minus.MouseButton1Click:Connect(function()
        val = math.max(minV, val - stepV)
        render()
        pcall(onChange, val)
    end))
    track(plus.MouseButton1Click:Connect(function()
        val = math.min(maxV, val + stepV)
        render()
        pcall(onChange, val)
    end))
    return row
end

-- ============================================================================
-- TABS CONTENT
-- ============================================================================
local tabFish   = createTab("Fish",   "ตกปลา")
local tabFarm   = createTab("Farm",   "สวน/งาน")
local tabUtil   = createTab("Util",   "รางวัล/รถ")
local tabSet    = createTab("Set",    "ตั้งค่า")

-- TAB 1: FISHING
addSection(tabFish, "ระบบตกปลาออโต้ (ถือเบ็ดหันหน้าเข้าหาน้ำ)")
addToggle(tabFish, "Auto Fish (เหวี่ยง + ดึงมินิเกมออโต้)", Config.AutoFish, function(v)
    Config.AutoFish = v
    if not v and Stats.activeCastId then
        invokeRemote("CancelCast")
        Stats.activeCastId = nil
        Stats.fishingBusy = false
    end
    Stats.stateText = v and "เปิดตกปลาออโต้แล้ว" or "หยุดตกปลาแล้ว"
    refreshStatusUI()
end)
addToggle(tabFish, "รอเวลาดึงแบบเนียน (แนะนำ)", Config.LegitReelDelay, function(v)
    Config.LegitReelDelay = v
end)
addCycle(tabFish, "ปลาผิดกฎหมาย (Illegal Fish)", { "เก็บไว้ (Keep)", "ปล่อย (Release)" }, Config.IllegalAction, function(i)
    Config.IllegalAction = i
end)
addToggle(tabFish, "Auto Sell ปลาในลัง (SellLoad)", Config.AutoSellFish, function(v)
    Config.AutoSellFish = v
end)
addButton(tabFish, "ขายปลาในลังตอนนี้ (SellLoad)", C.Green, function()
    local r = invokeRemote("SellLoad")
    toast((r and r.ok) and "ขายปลาเรียบร้อย" or "ยังไม่มีปลาหรืออยู่ห่างจุดขาย")
end)
addButton(tabFish, "ยกเลิกเบ็ดค้าง (CancelCast)", C.CardHi, function()
    invokeRemote("CancelCast")
    Stats.activeCastId = nil
    Stats.fishingBusy = false
    refreshStatusUI()
end)

-- TAB 2: GARDEN, CRAB TRAP & RUBBER JOB
addSection(tabFarm, "สวนผลไม้ (Garden)")
addToggle(tabFarm, "Auto Harvest เก็บผลผลิตทุกแปลง", Config.AutoHarvest, function(v)
    Config.AutoHarvest = v
end)
addStepper(tabFarm, "จำนวนแปลงที่จะเก็บ", 4, 24, 2, Config.HarvestPlots, function(v)
    Config.HarvestPlots = v
end)
addToggle(tabFarm, "Auto Sell ผลไม้อัตโนมัติ (SellFruit)", Config.AutoSellFruit, function(v)
    Config.AutoSellFruit = v
end)
addButton(tabFarm, "ขายผลไม้ตอนนี้ (SellFruit)", C.Green, function()
    invokeRemote("SellFruit")
    toast("ส่งคำขอขายผลไม้แล้ว")
end)

addSection(tabFarm, "ดักปู & งานกรีดยาง")
addToggle(tabFarm, "Auto Sell ถุงปู (TrapSellBag)", Config.AutoSellCrab, function(v)
    Config.AutoSellCrab = v
end)
addToggle(tabFarm, "Auto กรีดยาง (RubberJob TapFinish)", Config.AutoRubberTap, function(v)
    Config.AutoRubberTap = v
end)
addButton(tabFarm, "ขายปูตอนนี้ (TrapSellBag)", C.AccentDk, function()
    invokeRemote("TrapSellBag")
    toast("ส่งคำขอขายปูแล้ว")
end)
addButton(tabFarm, "วางลอบดักปู (TrapDeploy - Fish)", C.CardHi, function()
    invokeRemote("TrapDeploy", "Fish", "Right")
end)
addButton(tabFarm, "ซื้อลอบดักปู (TrapBuy)", C.CardHi, function()
    invokeRemote("TrapBuy")
end)

-- TAB 3: REWARDS, VEHICLES & PLAYER
addSection(tabUtil, "รับรางวัลอัตโนมัติ")
addToggle(tabUtil, "Auto Claim ล็อกอินรายวัน", Config.AutoClaimDaily, function(v)
    Config.AutoClaimDaily = v
end)
addToggle(tabUtil, "Auto Claim รางวัลออนไลน์ (Playtime)", Config.AutoClaimPlay, function(v)
    Config.AutoClaimPlay = v
end)
addToggle(tabUtil, "Auto Claim รางวัลกลุ่ม (Group)", Config.AutoClaimGroup, function(v)
    Config.AutoClaimGroup = v
end)
addButton(tabUtil, "รับรางวัลทั้งหมดตอนนี้", C.Green, function()
    invokeRemote("DailyAction", "Claim")
    invokeRemote("DailyAction", "ClaimPlay")
    invokeRemote("DailyAction", "GroupClaim")
    toast("ส่งคำขอรับรางวัลทั้งหมดแล้ว")
end)

addSection(tabUtil, "คำสั่งด่วน (รถ / กฎหมาย / ตัวละคร)")
addButton(tabUtil, "แก้รถติด / คว่ำ (VehicleUnstuck)", C.AccentDk, function()
    invokeRemote("VehicleUnstuck")
    toast("ส่งคำสั่งแก้รถติดแล้ว")
end)
addButton(tabUtil, "จ่ายค่าประกันตัว (JailPayBail)", C.CardHi, function()
    invokeRemote("JailPayBail")
end)
addToggle(tabUtil, "Anti-AFK (กันหลุด 20 นาที)", Config.AntiAFK, function(v)
    Config.AntiAFK = v
end)
addStepper(tabUtil, "ความเร็วเดิน (WalkSpeed)", 16, 80, 4, Config.WalkSpeed, function(v)
    Config.WalkSpeed = v
end)
addStepper(tabUtil, "แรงกระโดด (JumpPower)", 50, 150, 10, Config.JumpPower, function(v)
    Config.JumpPower = v
end)

-- TAB 4: SETTINGS
addSection(tabSet, "ตั้งค่า Hub")
addToggle(tabSet, "Auto Run ตอนรีจอยน์แมพนี้ (ล็อกเฉพาะ NS)", Config.AutoRun, function(v)
    applyAutoRun(v)
    toast(v and "เปิด Auto Run เฉพาะแมพนี้แล้ว" or "ปิด Auto Run แล้ว")
end)
addButton(tabSet, "ปิดสคริปต์ทั้งหมด (Unload Hub)", C.Red, function()
    if getgenv().NongfinlandNSCleanup then
        getgenv().NongfinlandNSCleanup()
    end
end)

refreshStatusUI = function()
    if not running or not StatusLbl then return end
    StatusLbl.Text = string.format(
        "%s  |  ปลา: %d  |  เก็บสวน: %d",
        Stats.stateText, Stats.fishCaught, Stats.harvestCount
    )
end

local function toggleMain()
    Main.Visible = not Main.Visible
end

track(FloatBtn.MouseButton1Click:Connect(toggleMain))
track(MinBtn.MouseButton1Click:Connect(toggleMain))
track(UserInputService.InputBegan:Connect(function(inp, gp)
    if gp then return end
    if inp.KeyCode == Enum.KeyCode.RightShift then
        toggleMain()
    end
end))

getgenv().NongfinlandNSCleanup = function()
    running = false
    for _, c in ipairs(conns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(conns)
    if ScreenGui then
        pcall(function() ScreenGui:Destroy() end)
    end
    getgenv().NongfinlandNSCleanup = nil
end

selectTab("Fish")
refreshStatusUI()
toast("โหลด Nongfinland · Native Southerner สำเร็จ! (RightShift ซ่อน/เปิด)")
