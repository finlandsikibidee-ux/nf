--[[
    NONGFINLAND HUB // ASTRAL SOVEREIGN (CELESTIAL PRISM v2)
    Game: [UPD3] Anime Pixel Legends (PlaceId: 127888232241302 / GameId: 10774764208)
    Author: AERO x NongFinland
    Note: Real dump-verified remotes, Client.Clock Overdrive, Frame-Perfect Dungeon Dodge/Crit,
          Full AFK Dungeon/Arena/Story/Rush/Raid Bots, Meta Team/Gear Optimizer & Account Maxer.
]]

local function safeRun()
    local Players = game:GetService("Players")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local RunService = game:GetService("RunService")
    local TweenService = game:GetService("TweenService")
    local UserInputService = game:GetService("UserInputService")
    local VirtualUser = game:GetService("VirtualUser")
    local CoreGui = game:GetService("CoreGui")

    local lp = Players.LocalPlayer
    if not lp then
        Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
        lp = Players.LocalPlayer
    end

    local okVim, VIM = pcall(function()
        return game:GetService("VirtualInputManager")
    end)
    if not okVim then VIM = nil end

    -- Clean previous instance if re-executed
    local GEN = (type(getgenv) == "function" and getgenv()) or _G
    if GEN.NongFinlandHub_APL and type(GEN.NongFinlandHub_APL.Cleanup) == "function" then
        pcall(GEN.NongFinlandHub_APL.Cleanup)
    end

    -------------------------------------------------------------------------
    -- 1. VERIFIED GAME MODULES & REMOTE RESOLVER
    -------------------------------------------------------------------------
    local G = {
        RemotesFolder = nil,
        Clock = nil,
        UI = nil,
        Field = nil,
        DirectData = nil,
        Defs = nil,
        Meta = nil,
        Equip = nil,
        Story = nil,
        Raid = nil,
        BossRush = nil,
        ElemRush = nil,
        Crests = nil,
        SkillTree = nil,
        Bond = nil,
        Ramen = nil,
        Pets = nil,
        TokenShop = nil,
        OrigClockSet = nil,
        DesignSpeed = 1,
        ModulesReady = false,
        HookMode = "LOADING",
    }

    local S_CachedData = nil

    local function reqSafe(parent, name)
        if not parent then return nil end
        local child = parent:FindFirstChild(name)
        if not child or not child:IsA("ModuleScript") then return nil end
        local ok, mod = pcall(require, child)
        if ok and type(mod) == "table" then return mod end
        return nil
    end

    local function getRemotesFolder()
        if G.RemotesFolder and G.RemotesFolder.Parent then
            return G.RemotesFolder
        end
        G.RemotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
        return G.RemotesFolder
    end

    -- Pure non-blocking remote resolver (never calls Shared.Net WaitForChild)
    local function getRemote(name, kind)
        local folder = getRemotesFolder()
        if not folder then return nil end
        local r = folder:FindFirstChild(name)
        if not r then return nil end
        if kind == "Event" and not r:IsA("RemoteEvent") then return nil end
        if kind == "Func" and not r:IsA("RemoteFunction") then return nil end
        return r
    end

    local function fireEv(name, ...)
        local r = getRemote(name, "Event")
        if r then
            return pcall(r.FireServer, r, ...)
        end
        return false
    end

    local function callFn(name, ...)
        local r = getRemote(name, "Func")
        if r then
            return pcall(r.InvokeServer, r, ...)
        end
        return false, nil
    end

    local function getData()
        if G.UI and type(G.UI.data) == "function" then
            local ok, d = pcall(G.UI.data)
            if ok and type(d) == "table" and (d.gems ~= nil or d.owned ~= nil or d.team ~= nil) then
                S_CachedData = d
                return d
            end
        end
        if type(G.DirectData) == "table" and (G.DirectData.gems ~= nil or G.DirectData.owned ~= nil) then
            return G.DirectData
        end
        if type(S_CachedData) == "table" then
            return S_CachedData
        end
        return nil
    end

    -------------------------------------------------------------------------
    -- 2. STATE & CLEANUP REGISTRY
    -------------------------------------------------------------------------
    local S = {
        Unloaded = false,
        Visible = true,
        HudVisible = false,
        ToggleKey = Enum.KeyCode.RightShift,
        WaitingKey = false,
        Conns = {},

        -- Live telemetry from Battle/Data events
        WaveText = "LOBBY / IDLE",
        ModeText = "NORMAL",
        BossHpText = "--",
        BossPct = 0,
        BattleState = {},
        DungeonTurn = nil,

        -- Tab 1: Overdrive & Combat
        ClockOverdrive = false,
        ClockMult = 5,
        KeepServerMaxSpeed = true,
        KeepAutoBattle = true,
        SmartTarget = false,
        TargetMode = "BOSS", -- "BOSS", "LOW", "HIGH"
        AutoSpecial = false,
        AutoGearSkill = false,
        AutoSecretFight = false,
        AutoSecretIgnore = false,
        AutoRevive = false,
        ReviveMode = "again", -- "again" or "token"

        -- Tab 2: Dungeon & PvP
        AutoPerfectMini = true,
        AutoDungeonBot = false,
        DungeonStatus = "IDLE",
        AutoArenaBot = false,
        ArenaStatus = "IDLE",
        AutoWorldBoss = false,
        AutoOpenBags = false,
        WorldAutoFight = false,

        -- Tab 3: Auto Modes
        StoryStage = 1,
        StoryDiff = 1,
        AutoStory = false,
        StoryRetry = true,
        AutoBossRush = false,
        ElemKey = "er_puck",
        AutoElemRush = false,
        RaidBoss = "raid_gun",
        RaidDiff = 1,
        AutoRaid = false,

        -- Tab 4: Maxer & Gear
        AutoDupes = false,
        AutoEvolve = false,
        AutoSkillTree = false,
        AutoScrolls = false,
        AutoBestGearLoop = false,
        AutoUpgradeGear = false,
        SalvageMaxRarity = 2, -- 1=Common, 2=Uncommon, 3=Rare, 4=Epic
        AutoSalvage = false,

        -- Tab 5: Gacha, Crest & Pets
        BannerId = "goldenage",
        BannerTier = "normal",
        RollCount = 10,
        AutoRoll = false,
        AutoFreeRoll = false,
        StopRarity = 0, -- 0=Off, 4=Mythic+, 5=Secret+
        CrestCharMode = "LEADER",
        CrestMinRarity = 3, -- 2=Epic, 3=Legendary, 4=Mythic, 5=Secret (Shared.Crests.Rarities)
        AutoCrest = false,
        PetEggKind = "hatch", -- "hatch" or "beast"
        PetCount = 10,
        AutoHatchPets = false,
        AutoSellExtraPets = false,

        -- Tab 6: Rewards & Perf
        AutoClaim = false,
        AutoTavern = false,
        RamenMeal = "tonkotsu",
        AutoRamen = false,
        FpsBoost = false,
        AntiAfk = true,
        WalkSpeed = 24,
        JumpPower = 50,
        WalkEnabled = false,
    }

    local function regConn(c)
        if c then table.insert(S.Conns, c) end
        return c
    end

    local function fmt(n)
        n = tonumber(n) or 0
        local absN = math.abs(n)
        if absN >= 1e12 then return string.format("%.2fT", n / 1e12) end
        if absN >= 1e9 then return string.format("%.2fB", n / 1e9) end
        if absN >= 1e6 then return string.format("%.2fM", n / 1e6) end
        if absN >= 1e3 then return string.format("%.1fK", n / 1e3) end
        return tostring(math.floor(n + 0.5))
    end

    local function applyClockState()
        if not G.Clock then return end
        pcall(function()
            local mult = S.ClockOverdrive and math.clamp(tonumber(S.ClockMult) or 1, 1, 25) or 1
            if S.ClockOverdrive then
                G.Clock.set = function(a1)
                    G.Clock.speed = tonumber(a1) or G.Clock.speed or 1
                    local m = S.ClockOverdrive and math.clamp(tonumber(S.ClockMult) or 1, 1, 25) or 1
                    G.Clock.k = m / G.DesignSpeed
                end
                G.Clock.k = mult / G.DesignSpeed
            else
                if type(G.OrigClockSet) == "function" then
                    G.Clock.set = G.OrigClockSet
                    local d = getData()
                    local sp = (d and d.speed) or G.Clock.speed or 1
                    G.OrigClockSet(sp)
                else
                    G.Clock.k = 1 / G.DesignSpeed
                end
            end
        end)
    end

    -------------------------------------------------------------------------
    -- 3. SIGNAL & EXECUTOR HELPERS
    -------------------------------------------------------------------------
    local function fireGuiSignal(btn, mouseObjOnly)
        if not btn then return false end
        if type(firesignal) == "function" then
            if not mouseObjOnly then
                pcall(firesignal, btn.Activated)
                pcall(firesignal, btn.MouseButton1Click)
                return true
            end
        end
        if type(getconnections) == "function" then
            if not mouseObjOnly then
                local ok1, c1 = pcall(getconnections, btn.MouseButton1Click)
                if ok1 and type(c1) == "table" then
                    for _, conn in ipairs(c1) do pcall(conn.Fire, conn) end
                end
                local ok2, c2 = pcall(getconnections, btn.Activated)
                if ok2 and type(c2) == "table" then
                    for _, conn in ipairs(c2) do pcall(conn.Fire, conn) end
                end
                if (ok1 and #c1 > 0) or (ok2 and #c2 > 0) then return true end
            end
            local ok3, c3 = pcall(getconnections, btn.InputBegan)
            if ok3 and type(c3) == "table" and #c3 > 0 then
                local fakeInput = {
                    UserInputType = Enum.UserInputType.MouseButton1,
                    UserInputState = Enum.UserInputState.Begin,
                    KeyCode = Enum.KeyCode.Unknown,
                }
                for _, conn in ipairs(c3) do
                    pcall(conn.Fire, conn, fakeInput)
                end
                return true
            end
        end
        return false
    end

    -------------------------------------------------------------------------
    -- 4. THEME & CELESTIAL PRISM v2 UI FRAMEWORK (780 x 540)
    -------------------------------------------------------------------------
    local C = {
        Bg = Color3.fromRGB(8, 9, 20),
        Chassis = Color3.fromRGB(12, 14, 30),
        Card = Color3.fromRGB(17, 20, 42),
        CardAlt = Color3.fromRGB(22, 26, 54),
        Rail = Color3.fromRGB(10, 12, 26),
        Text = Color3.fromRGB(244, 247, 255),
        Dim = Color3.fromRGB(148, 163, 198),
        Gold = Color3.fromRGB(250, 204, 21),
        Cyan = Color3.fromRGB(34, 211, 238),
        Violet = Color3.fromRGB(168, 85, 247),
        Pink = Color3.fromRGB(236, 72, 153),
        Green = Color3.fromRGB(52, 211, 153),
        Red = Color3.fromRGB(248, 113, 113),
        Border = Color3.fromRGB(56, 68, 116),
    }

    local guiName = "NF_AstralSovereign_APL"
    local parentGui = nil
    if type(gethui) == "function" then
        pcall(function() parentGui = gethui() end)
    end
    if not parentGui then
        local ok, _ = pcall(function() parentGui = CoreGui end)
        if not ok or not parentGui then
            parentGui = lp:WaitForChild("PlayerGui")
        end
    end

    local sg = Instance.new("ScreenGui")
    sg.Name = guiName
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    if type(syn) == "table" and type(syn.protect_gui) == "function" then
        pcall(syn.protect_gui, sg)
    end
    local okPar = pcall(function() sg.Parent = parentGui end)
    if not okPar then sg.Parent = lp:WaitForChild("PlayerGui") end

    local function newInst(cls, props, parent)
        local obj = Instance.new(cls)
        if props then
            for k, v in pairs(props) do obj[k] = v end
        end
        if parent then obj.Parent = parent end
        return obj
    end

    local function addCorner(obj, r)
        return newInst("UICorner", {CornerRadius = UDim.new(0, r or 10)}, obj)
    end

    local function addStroke(obj, col, thick, trans)
        return newInst("UIStroke", {
            Color = col or C.Border,
            Thickness = thick or 1,
            Transparency = trans or 0.35,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }, obj)
    end

    local function addGrad(obj, c0, c1, rot)
        return newInst("UIGradient", {
            Color = ColorSequence.new(c0, c1),
            Rotation = rot or 45,
        }, obj)
    end

    local function tw(obj, dur, props, style)
        local t = TweenService:Create(obj, TweenInfo.new(dur or 0.18, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
        t:Play()
        return t
    end

    local function makeDraggable(handle, target, onTap)
        local dragging, moved, dragStart, startPos
        regConn(handle.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                moved = false
                dragStart = inp.Position
                startPos = target.Position
                local endedConn
                endedConn = inp.Changed:Connect(function()
                    if inp.UserInputState == Enum.UserInputState.End then
                        dragging = false
                        if endedConn then endedConn:Disconnect() end
                        if not moved and type(onTap) == "function" then
                            task.spawn(onTap)
                        end
                    end
                end)
            end
        end))
        regConn(UserInputService.InputChanged:Connect(function(inp)
            if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                local d = inp.Position - dragStart
                if d.Magnitude > 6 then moved = true end
                if moved then
                    target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
                end
            end
        end))
    end

    -- Toast Notification System
    local toastHolder = newInst("Frame", {
        Name = "ToastStack",
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(310, 260),
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -18, 1, -18),
        ZIndex = 90,
    }, sg)
    newInst("UIListLayout", {
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 7),
    }, toastHolder)

    local lastToastMap = {}
    local function toast(msg, col)
        if S.Unloaded then return end
        local now = os.clock()
        if lastToastMap[msg] and (now - lastToastMap[msg]) < 1.6 then return end
        lastToastMap[msg] = now
        col = col or C.Cyan

        local card = newInst("Frame", {
            Size = UDim2.fromOffset(296, 38),
            BackgroundColor3 = Color3.fromRGB(14, 16, 34),
            BackgroundTransparency = 1,
            ZIndex = 91,
            ClipsDescendants = true,
        }, toastHolder)
        addCorner(card, 9)
        local st = addStroke(card, col, 1.3, 1)
        local bar = newInst("Frame", {
            Size = UDim2.fromOffset(4, 38),
            BackgroundColor3 = col,
            BorderSizePixel = 0,
            ZIndex = 92,
        }, card)
        local lbl = newInst("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -18, 1, 0),
            Position = UDim2.fromOffset(12, 0),
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextColor3 = C.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Text = tostring(msg),
            TextTransparency = 1,
            ZIndex = 92,
        }, card)

        tw(card, 0.2, {BackgroundTransparency = 0.08})
        tw(st, 0.2, {Transparency = 0.25})
        tw(lbl, 0.2, {TextTransparency = 0})
        task.delay(2.7, function()
            if not card.Parent then return end
            tw(card, 0.25, {BackgroundTransparency = 1})
            tw(st, 0.25, {Transparency = 1})
            tw(lbl, 0.25, {TextTransparency = 1})
            tw(bar, 0.25, {BackgroundTransparency = 1})
            task.delay(0.28, function()
                if card.Parent then card:Destroy() end
            end)
        end)
    end

    -- Main Window Container (780 x 540 + Viewport Guard UIScale)
    local mainRoot = newInst("Frame", {
        Name = "AstralRoot",
        Size = UDim2.fromOffset(780, 540),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        BackgroundColor3 = C.Bg,
        BackgroundTransparency = 0.03,
        ClipsDescendants = false,
        ZIndex = 10,
    }, sg)
    addCorner(mainRoot, 16)

    local uiScale = newInst("UIScale", {Scale = 1}, mainRoot)
    local function updateScale()
        local cam = workspace.CurrentCamera
        if not cam then return end
        local vp = cam.ViewportSize
        if vp.X > 0 and vp.Y > 0 then
            uiScale.Scale = math.clamp(math.min((vp.X - 24) / 780, (vp.Y - 24) / 540), 0.58, 1)
        end
    end
    updateScale()
    if workspace.CurrentCamera then
        regConn(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale))
    end

    -- Triple Ambient Outer Glow
    local outerAura = newInst("Frame", {
        Size = UDim2.new(1, 22, 1, 22),
        Position = UDim2.fromOffset(-11, -11),
        BackgroundColor3 = Color3.fromRGB(80, 40, 180),
        BackgroundTransparency = 0.88,
        ZIndex = 8,
    }, mainRoot)
    addCorner(outerAura, 22)
    addGrad(outerAura, C.Violet, C.Cyan, 35)

    -- 4-Stop Rotating Prismatic Border
    local mainStroke = addStroke(mainRoot, Color3.new(1, 1, 1), 2, 0.08)
    local prismGrad = newInst("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, C.Gold),
            ColorSequenceKeypoint.new(0.32, C.Cyan),
            ColorSequenceKeypoint.new(0.66, C.Violet),
            ColorSequenceKeypoint.new(0.85, C.Pink),
            ColorSequenceKeypoint.new(1.0, C.Gold),
        }),
        Rotation = 0,
    }, mainStroke)

    -- Clipped Inner Canvas
    local clipBox = newInst("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = C.Chassis,
        BackgroundTransparency = 0.04,
        ClipsDescendants = true,
        ZIndex = 11,
    }, mainRoot)
    addCorner(clipBox, 16)
    addGrad(clipBox, Color3.fromRGB(11, 13, 28), Color3.fromRGB(18, 15, 36), 130)

    -- Twinkling Starfield inside Clipped Canvas
    local stars = {}
    for i = 1, 24 do
        local sz = (i % 3 == 0) and 3 or 2
        local star = newInst("Frame", {
            Size = UDim2.fromOffset(sz, sz),
            Position = UDim2.fromScale(((i * 37) % 97) / 100, ((i * 53) % 94) / 100),
            BackgroundColor3 = (i % 3 == 0 and C.Gold) or (i % 2 == 0 and C.Cyan) or Color3.new(1, 1, 1),
            BackgroundTransparency = 0.68,
            BorderSizePixel = 0,
            ZIndex = 12,
        }, clipBox)
        addCorner(star, 99)
        table.insert(stars, {obj = star, phase = i * 0.7})
    end

    -------------------------------------------------------------------------
    -- 5. HEADER & LIVE TELEMETRY BAR
    -------------------------------------------------------------------------
    local header = newInst("Frame", {
        Size = UDim2.new(1, 0, 0, 86),
        BackgroundColor3 = Color3.fromRGB(14, 16, 36),
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        ZIndex = 14,
        ClipsDescendants = true,
    }, clipBox)
    addGrad(header, Color3.fromRGB(18, 22, 50), Color3.fromRGB(14, 15, 32), 0)

    local shimmerStrip = newInst("Frame", {
        Size = UDim2.new(0, 180, 1, 0),
        Position = UDim2.fromScale(-0.3, 0),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.94,
        BorderSizePixel = 0,
        ZIndex = 14,
    }, header)
    addGrad(shimmerStrip, Color3.fromRGB(34, 211, 238), Color3.fromRGB(250, 204, 21), 0)

    newInst("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.new(0, 0, 1, -1),
        BackgroundColor3 = C.Cyan,
        BackgroundTransparency = 0.65,
        BorderSizePixel = 0,
        ZIndex = 16,
    }, header)

    -- Emblem Logo
    local emblem = newInst("Frame", {
        Size = UDim2.fromOffset(42, 42),
        Position = UDim2.fromOffset(14, 8),
        BackgroundColor3 = Color3.fromRGB(20, 24, 52),
        ZIndex = 16,
    }, header)
    addCorner(emblem, 11)
    local embStroke = addStroke(emblem, Color3.new(1, 1, 1), 1.6, 0.05)
    local embGrad = addGrad(embStroke, C.Gold, C.Cyan, 45)
    newInst("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Font = Enum.Font.GothamBlack,
        Text = "NF",
        TextSize = 16,
        TextColor3 = C.Gold,
        ZIndex = 17,
    }, emblem)

    local titleLbl = newInst("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(66, 7),
        Size = UDim2.fromOffset(420, 24),
        Font = Enum.Font.GothamBlack,
        Text = "NONGFINLAND  //  ASTRAL SOVEREIGN",
        TextSize = 17,
        TextColor3 = C.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 16,
    }, header)
    addGrad(titleLbl, C.Gold, C.Cyan, 0)

    newInst("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(66, 29),
        Size = UDim2.fromOffset(460, 16),
        Font = Enum.Font.GothamMedium,
        Text = "ANIME PIXEL LEGENDS  •  CELESTIAL PRISM v2  •  OP AUTOMATION SUITE",
        TextSize = 11,
        TextColor3 = C.Dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 16,
    }, header)

    -- Header Buttons (Keybind, HUD Toggle, Minimize, Close)
    local function mkHdrBtn(xOff, w, txt, col, cb)
        local b = newInst("TextButton", {
            Size = UDim2.fromOffset(w, 26),
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, xOff, 0, 12),
            BackgroundColor3 = Color3.fromRGB(24, 28, 56),
            Font = Enum.Font.GothamBold,
            Text = txt,
            TextSize = 11,
            TextColor3 = col or C.Text,
            AutoButtonColor = false,
            ZIndex = 18,
        }, header)
        addCorner(b, 7)
        addStroke(b, col or C.Border, 1, 0.45)
        regConn(b.MouseEnter:Connect(function() tw(b, 0.12, {BackgroundColor3 = Color3.fromRGB(36, 42, 82)}) end))
        regConn(b.MouseLeave:Connect(function() tw(b, 0.12, {BackgroundColor3 = Color3.fromRGB(24, 28, 56)}) end))
        regConn(b.MouseButton1Click:Connect(cb))
        return b
    end

    -- 6-Pill Live Telemetry Strip
    local teleStrip = newInst("Frame", {
        Size = UDim2.new(1, -24, 0, 28),
        Position = UDim2.fromOffset(12, 52),
        BackgroundColor3 = Color3.fromRGB(10, 12, 26),
        BackgroundTransparency = 0.25,
        ZIndex = 15,
    }, header)
    addCorner(teleStrip, 8)
    addStroke(teleStrip, C.Border, 1, 0.55)
    newInst("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 6),
    }, teleStrip)

    local telePills = {}
    local function mkTelePill(key, title, col)
        local p = newInst("Frame", {
            Size = UDim2.fromOffset(118, 22),
            BackgroundColor3 = Color3.fromRGB(20, 24, 48),
            ZIndex = 16,
        }, teleStrip)
        addCorner(p, 6)
        addStroke(p, col, 1, 0.65)
        local l = newInst("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -8, 1, 0),
            Position = UDim2.fromOffset(4, 0),
            Font = Enum.Font.GothamBold,
            Text = title .. ": --",
            TextSize = 10,
            TextColor3 = col,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 17,
        }, p)
        telePills[key] = {frame = p, lbl = l, prefix = title}
    end

    mkTelePill("gems", "GEMS", C.Cyan)
    mkTelePill("paid", "PAID", C.Pink)
    mkTelePill("power", "PWR", C.Gold)
    mkTelePill("wave", "STAGE", C.Text)
    mkTelePill("clock", "CLOCK", C.Green)
    mkTelePill("bot", "BOT", C.Violet)

    -------------------------------------------------------------------------
    -- 6. BODY: ORBITAL NAV RAIL + CONTENT PAGES
    -------------------------------------------------------------------------
    local body = newInst("Frame", {
        Size = UDim2.new(1, 0, 1, -86),
        Position = UDim2.fromOffset(0, 86),
        BackgroundTransparency = 1,
        ZIndex = 14,
    }, clipBox)

    local navRail = newInst("Frame", {
        Size = UDim2.new(0, 172, 1, 0),
        BackgroundColor3 = C.Rail,
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        ZIndex = 15,
    }, body)
    newInst("Frame", {
        Size = UDim2.new(0, 1, 1, 0),
        Position = UDim2.new(1, -1, 0, 0),
        BackgroundColor3 = C.Border,
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        ZIndex = 16,
    }, navRail)

    local navScroll = newInst("Frame", {
        Size = UDim2.new(1, -12, 1, -16),
        Position = UDim2.fromOffset(6, 10),
        BackgroundTransparency = 1,
        ZIndex = 16,
    }, navRail)
    newInst("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, navScroll)

    -- Active sliding indicator bar
    local activeBar = newInst("Frame", {
        Size = UDim2.fromOffset(3, 26),
        Position = UDim2.fromOffset(4, 18),
        BackgroundColor3 = C.Gold,
        BorderSizePixel = 0,
        ZIndex = 20,
    }, navRail)
    addCorner(activeBar, 99)
    addGrad(activeBar, C.Gold, C.Cyan, 90)

    local contentHolder = newInst("Frame", {
        Size = UDim2.new(1, -172, 1, 0),
        Position = UDim2.fromOffset(172, 0),
        BackgroundTransparency = 1,
        ZIndex = 15,
    }, body)

    -- Floating Drag Orb ("NF")
    local orb = newInst("Frame", {
        Name = "NF_StarOrb",
        Size = UDim2.fromOffset(52, 52),
        Position = UDim2.new(0, 22, 0.5, -26),
        BackgroundColor3 = Color3.fromRGB(14, 16, 36),
        ZIndex = 80,
    }, sg)
    addCorner(orb, 99)
    local orbStroke = addStroke(orb, Color3.new(1, 1, 1), 2.2, 0.05)
    local orbGrad = newInst("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, C.Gold),
            ColorSequenceKeypoint.new(0.5, C.Cyan),
            ColorSequenceKeypoint.new(1, C.Violet),
        }),
        Rotation = 0,
    }, orbStroke)
    local orbTxt = newInst("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Font = Enum.Font.GothamBlack,
        Text = "✦ NF",
        TextSize = 13,
        TextColor3 = C.Gold,
        ZIndex = 82,
    }, orb)
    local orbHit = newInst("TextButton", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Text = "",
        ZIndex = 83,
    }, orb)

    local function toggleGui(force)
        if force ~= nil then
            S.Visible = force
        else
            S.Visible = not S.Visible
        end
        mainRoot.Visible = S.Visible
        if S.Visible then
            uiScale.Scale = 0.92
            local cam = workspace.CurrentCamera
            local targetSc = 1
            if cam and cam.ViewportSize.X > 0 then
                targetSc = math.clamp(math.min((cam.ViewportSize.X - 24) / 780, (cam.ViewportSize.Y - 24) / 540), 0.58, 1)
            end
            tw(uiScale, 0.2, {Scale = targetSc})
        end
    end

    makeDraggable(header, mainRoot)
    makeDraggable(orbHit, orb, function() toggleGui() end)

    -- Draggable Live Match Floating HUD
    local matchHud = newInst("Frame", {
        Name = "NF_LiveMatchHUD",
        Size = UDim2.fromOffset(356, 72),
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 12),
        BackgroundColor3 = Color3.fromRGB(10, 12, 26),
        BackgroundTransparency = 0.08,
        Visible = false,
        ZIndex = 70,
    }, sg)
    addCorner(matchHud, 12)
    local hudStroke = addStroke(matchHud, Color3.new(1, 1, 1), 1.6, 0.15)
    local hudGrad = addGrad(hudStroke, C.Cyan, C.Gold, 0)
    makeDraggable(matchHud, matchHud)

    local hudWaveLbl = newInst("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(12, 6),
        Size = UDim2.fromOffset(220, 18),
        Font = Enum.Font.GothamBlack,
        Text = "WAVE: IDLE",
        TextSize = 12,
        TextColor3 = C.Gold,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 72,
    }, matchHud)
    local hudSpeedLbl = newInst("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -118, 0, 6),
        Size = UDim2.fromOffset(106, 18),
        Font = Enum.Font.GothamBold,
        Text = "CLOCK 1x",
        TextSize = 11,
        TextColor3 = C.Cyan,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 72,
    }, matchHud)
    local hudHpBack = newInst("Frame", {
        Position = UDim2.fromOffset(12, 28),
        Size = UDim2.new(1, -24, 0, 16),
        BackgroundColor3 = Color3.fromRGB(22, 25, 48),
        ZIndex = 72,
    }, matchHud)
    addCorner(hudHpBack, 6)
    local hudHpFill = newInst("Frame", {
        Size = UDim2.fromScale(0, 1),
        BackgroundColor3 = C.Red,
        BorderSizePixel = 0,
        ZIndex = 73,
    }, hudHpBack)
    addCorner(hudHpFill, 6)
    addGrad(hudHpFill, C.Pink, C.Gold, 0)
    local hudHpTxt = newInst("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Font = Enum.Font.GothamBold,
        Text = "TARGET: NONE",
        TextSize = 10,
        TextColor3 = C.Text,
        ZIndex = 74,
    }, hudHpBack)
    local hudBotLbl = newInst("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(12, 48),
        Size = UDim2.new(1, -24, 0, 18),
        Font = Enum.Font.GothamMedium,
        Text = "BOTS READY  •  PERFECT DODGE/CRIT: ON",
        TextSize = 10,
        TextColor3 = C.Dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 72,
    }, matchHud)

    local hudBtn = mkHdrBtn(-138, 66, "HUD OFF", C.Cyan, function()
        S.HudVisible = not S.HudVisible
        matchHud.Visible = S.HudVisible
    end)
    local keyBtn = mkHdrBtn(-70, 62, S.ToggleKey.Name, C.Gold, function()
        S.WaitingKey = true
    end)
    mkHdrBtn(-38, 26, "−", C.Dim, function() toggleGui(false) end)
    mkHdrBtn(-8, 26, "×", C.Red, function() toggleGui(false) end)

    -------------------------------------------------------------------------
    -- 7. CLEAN MODULAR UI BUILDERS (ZERO 200-LOCAL OVERFLOW)
    -------------------------------------------------------------------------
    local tabs = {}
    local activeTabId = nil

    local function selectTab(id)
        activeTabId = id
        for i, t in ipairs(tabs) do
            local on = (t.id == id)
            t.page.Visible = on
            tw(t.btn, 0.16, {
                BackgroundColor3 = on and Color3.fromRGB(26, 30, 64) or Color3.fromRGB(14, 16, 34),
                BackgroundTransparency = on and 0.05 or 0.45,
            })
            tw(t.lbl, 0.16, {TextColor3 = on and C.Text or C.Dim})
            tw(t.iconLbl, 0.16, {TextColor3 = on and C.Gold or C.Dim})
            t.stroke.Transparency = on and 0.25 or 0.85
            if on then
                local yTarget = 10 + (i - 1) * 48 + 8
                tw(activeBar, 0.2, {Position = UDim2.fromOffset(4, yTarget)})
            end
        end
    end

    local function createTab(id, iconGlyph, labelText)
        local btn = newInst("TextButton", {
            Size = UDim2.new(1, 0, 0, 42),
            BackgroundColor3 = Color3.fromRGB(14, 16, 34),
            BackgroundTransparency = 0.45,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 17,
        }, navScroll)
        addCorner(btn, 9)
        local st = addStroke(btn, C.Cyan, 1.2, 0.85)
        local ic = newInst("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(12, 0),
            Size = UDim2.fromOffset(22, 42),
            Font = Enum.Font.GothamBlack,
            Text = iconGlyph,
            TextSize = 14,
            TextColor3 = C.Dim,
            ZIndex = 18,
        }, btn)
        local lb = newInst("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(36, 0),
            Size = UDim2.new(1, -40, 1, 0),
            Font = Enum.Font.GothamBold,
            Text = labelText,
            TextSize = 11,
            TextColor3 = C.Dim,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 18,
        }, btn)

        local page = newInst("ScrollingFrame", {
            Size = UDim2.new(1, -20, 1, -18),
            Position = UDim2.fromOffset(10, 10),
            BackgroundTransparency = 1,
            ScrollBarThickness = 4,
            ScrollBarImageColor3 = C.Cyan,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Visible = false,
            ZIndex = 16,
        }, contentHolder)
        local pageLay = newInst("UIListLayout", {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder}, page)
        newInst("UIPadding", {PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 14)}, page)
        regConn(pageLay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            page.CanvasSize = UDim2.fromOffset(0, pageLay.AbsoluteContentSize.Y + 24)
        end))

        regConn(btn.MouseButton1Click:Connect(function() selectTab(id) end))
        table.insert(tabs, {id = id, btn = btn, stroke = st, iconLbl = ic, lbl = lb, page = page})
        return page
    end

    local function createCard(parent, title, accent, badgeText)
        accent = accent or C.Cyan
        local card = newInst("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = C.Card,
            BackgroundTransparency = 0.08,
            ZIndex = 17,
        }, parent)
        addCorner(card, 11)
        addStroke(card, accent, 1.1, 0.62)

        local top = newInst("Frame", {
            Size = UDim2.new(1, 0, 0, 30),
            BackgroundColor3 = Color3.fromRGB(22, 26, 54),
            BackgroundTransparency = 0.2,
            BorderSizePixel = 0,
            ZIndex = 18,
        }, card)
        addCorner(top, 11)
        newInst("Frame", {
            Size = UDim2.fromOffset(4, 16),
            Position = UDim2.fromOffset(10, 7),
            BackgroundColor3 = accent,
            BorderSizePixel = 0,
            ZIndex = 19,
        }, top)
        newInst("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(22, 0),
            Size = UDim2.new(1, -120, 1, 0),
            Font = Enum.Font.GothamBlack,
            Text = string.upper(title),
            TextSize = 12,
            TextColor3 = accent,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 19,
        }, top)
        if badgeText then
            local bdg = newInst("TextLabel", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -10, 0.5, 0),
                Size = UDim2.fromOffset(110, 18),
                BackgroundColor3 = Color3.fromRGB(12, 15, 32),
                Font = Enum.Font.GothamBold,
                Text = badgeText,
                TextSize = 10,
                TextColor3 = C.Gold,
                ZIndex = 19,
            }, top)
            addCorner(bdg, 5)
            addStroke(bdg, C.Gold, 1, 0.55)
        end

        local inner = newInst("Frame", {
            Position = UDim2.fromOffset(0, 30),
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 18,
        }, card)
        newInst("UIPadding", {
            PaddingTop = UDim.new(0, 8),
            PaddingBottom = UDim.new(0, 10),
            PaddingLeft = UDim.new(0, 10),
            PaddingRight = UDim.new(0, 10),
        }, inner)
        newInst("UIListLayout", {Padding = UDim.new(0, 7)}, inner)
        return inner
    end

    local function addRow2(parent)
        local row = newInst("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 18,
        }, parent)
        local c1 = newInst("Frame", {
            Size = UDim2.new(0.5, -4, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 18,
        }, row)
        newInst("UIListLayout", {Padding = UDim.new(0, 7)}, c1)
        local c2 = newInst("Frame", {
            Position = UDim2.new(0.5, 4, 0, 0),
            Size = UDim2.new(0.5, -4, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 18,
        }, row)
        newInst("UIListLayout", {Padding = UDim.new(0, 7)}, c2)
        return c1, c2
    end

    local uiUpdaters = {}

    local function addToggle(parent, label, key, onChange, col)
        col = col or C.Green
        local btn = newInst("TextButton", {
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundColor3 = Color3.fromRGB(23, 27, 56),
            Text = "",
            AutoButtonColor = false,
            ZIndex = 19,
        }, parent)
        addCorner(btn, 8)
        local st = addStroke(btn, C.Border, 1, 0.5)
        newInst("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(10, 0),
            Size = UDim2.new(1, -60, 1, 0),
            Font = Enum.Font.GothamBold,
            Text = label,
            TextSize = 11,
            TextColor3 = C.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 20,
        }, btn)

        local pill = newInst("Frame", {
            Size = UDim2.fromOffset(42, 20),
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -8, 0.5, 0),
            BackgroundColor3 = Color3.fromRGB(38, 42, 74),
            ZIndex = 20,
        }, btn)
        addCorner(pill, 99)
        local knob = newInst("Frame", {
            Size = UDim2.fromOffset(14, 14),
            Position = UDim2.fromOffset(3, 3),
            BackgroundColor3 = Color3.new(1, 1, 1),
            ZIndex = 21,
        }, pill)
        addCorner(knob, 99)

        local function refresh(instant)
            local on = S[key] == true
            local d = instant and 0 or 0.16
            tw(pill, d, {BackgroundColor3 = on and col or Color3.fromRGB(38, 42, 74)})
            tw(knob, d, {Position = on and UDim2.fromOffset(25, 3) or UDim2.fromOffset(3, 3)})
            tw(st, d, {Color = on and col or C.Border, Transparency = on and 0.15 or 0.55})
        end
        refresh(true)
        table.insert(uiUpdaters, function() refresh(true) end)

        regConn(btn.MouseButton1Click:Connect(function()
            S[key] = not S[key]
            refresh(false)
            if type(onChange) == "function" then
                pcall(onChange, S[key])
            end
        end))
        return btn
    end

    local function addButton(parent, text, accent, cb, height)
        accent = accent or C.Cyan
        local btn = newInst("TextButton", {
            Size = UDim2.new(1, 0, 0, height or 34),
            BackgroundColor3 = Color3.fromRGB(26, 32, 66),
            Font = Enum.Font.GothamBlack,
            Text = text,
            TextSize = 11,
            TextColor3 = accent,
            AutoButtonColor = false,
            ZIndex = 19,
        }, parent)
        addCorner(btn, 8)
        local st = addStroke(btn, accent, 1.2, 0.35)
        regConn(btn.MouseEnter:Connect(function() tw(btn, 0.12, {BackgroundColor3 = Color3.fromRGB(36, 44, 88)}) end))
        regConn(btn.MouseLeave:Connect(function() tw(btn, 0.12, {BackgroundColor3 = Color3.fromRGB(26, 32, 66)}) end))
        regConn(btn.MouseButton1Click:Connect(function()
            tw(st, 0.1, {Color = C.Gold})
            task.delay(0.15, function() if st.Parent then tw(st, 0.2, {Color = accent}) end end)
            if type(cb) == "function" then task.spawn(cb) end
        end))
        return btn
    end

    local function addSlider(parent, label, key, minV, maxV, suffix, presets, onChange)
        suffix = suffix or ""
        local box = newInst("Frame", {
            Size = UDim2.new(1, 0, 0, presets and 76 or 52),
            BackgroundColor3 = Color3.fromRGB(21, 25, 52),
            ZIndex = 19,
        }, parent)
        addCorner(box, 8)
        addStroke(box, C.Border, 1, 0.55)

        local hdr = newInst("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(10, 5),
            Size = UDim2.new(1, -90, 0, 18),
            Font = Enum.Font.GothamBold,
            Text = label,
            TextSize = 11,
            TextColor3 = C.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 20,
        }, box)
        local valLbl = newInst("TextLabel", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -10, 0, 5),
            Size = UDim2.fromOffset(80, 18),
            Font = Enum.Font.GothamBlack,
            Text = tostring(S[key]) .. suffix,
            TextSize = 12,
            TextColor3 = C.Gold,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 20,
        }, box)

        local track = newInst("Frame", {
            Position = UDim2.fromOffset(10, 30),
            Size = UDim2.new(1, -20, 0, 10),
            BackgroundColor3 = Color3.fromRGB(11, 13, 28),
            ZIndex = 20,
        }, box)
        addCorner(track, 99)
        local fill = newInst("Frame", {
            Size = UDim2.fromScale(math.clamp((S[key] - minV) / math.max(1, maxV - minV), 0, 1), 1),
            BackgroundColor3 = C.Cyan,
            BorderSizePixel = 0,
            ZIndex = 21,
        }, track)
        addCorner(fill, 99)
        addGrad(fill, C.Cyan, C.Gold, 0)

        local function setVal(v)
            v = math.clamp(math.floor(v + 0.5), minV, maxV)
            S[key] = v
            valLbl.Text = tostring(v) .. suffix
            fill.Size = UDim2.fromScale((v - minV) / math.max(1, maxV - minV), 1)
            if type(onChange) == "function" then pcall(onChange, v) end
        end

        local dragging = false
        local function updateFromX(xPos)
            local absX = track.AbsolutePosition.X
            local absW = math.max(1, track.AbsoluteSize.X)
            local p = math.clamp((xPos - absX) / absW, 0, 1)
            setVal(minV + p * (maxV - minV))
        end

        local hit = newInst("TextButton", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 1, 10),
            Position = UDim2.fromOffset(0, -5),
            Text = "",
            ZIndex = 22,
        }, track)
        regConn(hit.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                updateFromX(inp.Position.X)
            end
        end))
        regConn(UserInputService.InputEnded:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end))
        regConn(UserInputService.InputChanged:Connect(function(inp)
            if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                updateFromX(inp.Position.X)
            end
        end))

        if presets then
            local pRow = newInst("Frame", {
                Position = UDim2.fromOffset(10, 47),
                Size = UDim2.new(1, -20, 0, 22),
                BackgroundTransparency = 1,
                ZIndex = 20,
            }, box)
            newInst("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, pRow)
            for _, pv in ipairs(presets) do
                local pb = newInst("TextButton", {
                    Size = UDim2.fromOffset(48, 22),
                    BackgroundColor3 = Color3.fromRGB(30, 35, 70),
                    Font = Enum.Font.GothamBold,
                    Text = tostring(pv) .. suffix,
                    TextSize = 10,
                    TextColor3 = C.Gold,
                    AutoButtonColor = false,
                    ZIndex = 21,
                }, pRow)
                addCorner(pb, 6)
                addStroke(pb, C.Gold, 1, 0.55)
                regConn(pb.MouseButton1Click:Connect(function() setVal(pv) end))
            end
        end

        return box, setVal
    end

    local function addChips(parent, label, key, options, onChange)
        local box = newInst("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = Color3.fromRGB(21, 25, 52),
            ZIndex = 19,
        }, parent)
        addCorner(box, 8)
        addStroke(box, C.Border, 1, 0.55)
        newInst("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 7), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, box)
        newInst("UIListLayout", {Padding = UDim.new(0, 5)}, box)

        newInst("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 14),
            Font = Enum.Font.GothamBold,
            Text = label,
            TextSize = 10,
            TextColor3 = C.Dim,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 20,
        }, box)

        local grid = newInst("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 20,
        }, box)
        newInst("UIGridLayout", {
            CellSize = UDim2.fromOffset(#options <= 3 and 84 or 76, 24),
            CellPadding = UDim2.fromOffset(5, 5),
        }, grid)

        local chipBtns = {}
        local function refresh()
            for _, item in ipairs(chipBtns) do
                local active = (S[key] == item.val)
                item.btn.BackgroundColor3 = active and Color3.fromRGB(36, 48, 92) or Color3.fromRGB(14, 16, 34)
                item.btn.TextColor3 = active and C.Gold or C.Dim
                item.st.Color = active and C.Gold or C.Border
                item.st.Transparency = active and 0.1 or 0.65
            end
        end

        for _, opt in ipairs(options) do
            local txt = type(opt) == "table" and opt[1] or tostring(opt)
            local val = type(opt) == "table" and opt[2] or opt
            local b = newInst("TextButton", {
                BackgroundColor3 = Color3.fromRGB(14, 16, 34),
                Font = Enum.Font.GothamBold,
                Text = txt,
                TextSize = 10,
                TextColor3 = C.Dim,
                TextTruncate = Enum.TextTruncate.AtEnd,
                AutoButtonColor = false,
                ZIndex = 21,
            }, grid)
            addCorner(b, 6)
            local st = addStroke(b, C.Border, 1, 0.65)
            table.insert(chipBtns, {btn = b, st = st, val = val})
            regConn(b.MouseButton1Click:Connect(function()
                S[key] = val
                refresh()
                if type(onChange) == "function" then pcall(onChange, val) end
            end))
        end
        refresh()
        table.insert(uiUpdaters, refresh)
        return box
    end

    local function addStatusLine(parent, text, col)
        local lbl = newInst("TextLabel", {
            Size = UDim2.new(1, 0, 0, 18),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamMedium,
            Text = text,
            TextSize = 11,
            TextColor3 = col or C.Dim,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 19,
        }, parent)
        return lbl
    end

    -------------------------------------------------------------------------
    -- 8. REAL GAME ACTION ENGINES (DUMP-VERIFIED)
    -------------------------------------------------------------------------
    local Actions = {}

    function Actions.RunDupes()
        local d = getData()
        if not d or type(d.dupes) ~= "table" then return 0 end
        local total = 0
        for charKey, cnt in pairs(d.dupes) do
            if (tonumber(cnt) or 0) > 0 then
                local ok, res = callFn("Level", "dupe", charKey)
                if ok and type(res) == "table" and res.ok then
                    total = total + 1
                end
                task.wait(0.08)
            end
        end
        if total > 0 then toast("Auto-Fused Dupes on " .. total .. " Unit(s)!", C.Gold) end
        return total
    end

    function Actions.RunEvolve()
        local d = getData()
        if not d or type(d.owned) ~= "table" then return 0 end
        local count = 0
        for charKey, _ in pairs(d.owned) do
            if not (d.evo and d.evo[charKey] == true) then
                local canEvo = true
                if G.Defs and type(G.Defs.CanAwaken) == "function" then
                    local okC, flag = pcall(G.Defs.CanAwaken, d, charKey)
                    canEvo = okC and flag == true
                end
                if canEvo then
                    local ok, res = callFn("Evolve", charKey)
                    if ok and type(res) == "table" and res.ok then
                        count = count + 1
                    end
                    task.wait(0.1)
                end
            end
        end
        if count > 0 then toast("Auto-Evolved " .. count .. " Unit(s)!", C.Violet) end
        return count
    end

    function Actions.RunSkillTree()
        local d = getData()
        if not d or not G.SkillTree or not G.SkillTree.Enabled then return 0 end
        if type(d.owned) ~= "table" then return 0 end
        local spent = 0
        for charKey, _ in pairs(d.owned) do
            local okU, unlocked = pcall(G.SkillTree.Unlocked, d, charKey)
            local okF, freePts = pcall(G.SkillTree.Free, d, charKey)
            if okU and unlocked and okF and (tonumber(freePts) or 0) > 0 then
                local okT, tree = pcall(G.SkillTree.TreeOf, charKey)
                local okC, counts = pcall(G.SkillTree.Counts, d, charKey)
                if okT and type(tree) == "table" and okC and type(counts) == "table" then
                    local perBranch = tonumber(G.SkillTree.PerBranch) or 8
                    for _ = 1, math.min(freePts, 12) do
                        local chosenBranch, chosenNode = nil, nil
                        for bIdx, branch in ipairs(tree) do
                            local curN = counts[bIdx] or 0
                            if curN < perBranch and branch.nodes and branch.nodes[curN + 1] then
                                chosenBranch = bIdx
                                chosenNode = curN + 1
                                break
                            end
                        end
                        if not chosenBranch then break end
                        local ok, res = callFn("Skill", "spend", charKey, chosenBranch, {b = chosenBranch, i = chosenNode})
                        if ok and type(res) == "table" and res.ok then
                            counts[chosenBranch] = chosenNode
                            spent = spent + 1
                        else
                            break
                        end
                        task.wait(0.08)
                    end
                end
            end
        end
        if spent > 0 then toast("Spent " .. spent .. " Skill Tree Point(s)!", C.Cyan) end
        return spent
    end

    function Actions.RunScrolls()
        local d = getData()
        if not d or type(d.scrolls) ~= "table" or type(d.team) ~= "table" then return 0 end
        local used = 0
        for _, charKey in ipairs(d.team) do
            for scrollId, qty in pairs(d.scrolls) do
                if (tonumber(qty) or 0) > 0 then
                    local ok, res = callFn("Level", "scroll", charKey, scrollId, qty)
                    if ok and type(res) == "table" and res.ok then
                        used = used + 1
                    end
                    task.wait(0.08)
                end
            end
        end
        if used > 0 then toast("Fed Scrolls to Team Units!", C.Green) end
        return used
    end

    function Actions.EquipBestTeam()
        local d = getData()
        if not d or type(d.owned) ~= "table" or not G.Meta or type(G.Meta.FighterStats) ~= "function" then
            toast("Meta module not ready yet", C.Red)
            return false
        end
        local list = {}
        local teamBon = {}
        if type(G.Meta.TeamBonusOf) == "function" then
            pcall(function() teamBon = G.Meta.TeamBonusOf(d) or {} end)
        end
        for charKey, stars in pairs(d.owned) do
            if (tonumber(stars) or 0) > 0 then
                local okS, st = pcall(G.Meta.FighterStats, d, charKey, nil, nil, teamBon[charKey])
                local pwr = 0
                if okS and st and type(G.Meta.Power) == "function" then
                    local okP, pv = pcall(G.Meta.Power, st)
                    if okP then pwr = tonumber(pv) or 0 end
                end
                table.insert(list, {key = charKey, pwr = pwr})
            end
        end
        table.sort(list, function(a, b) return a.pwr > b.pwr end)
        local maxTeam = (G.Defs and tonumber(G.Defs.TeamSize)) or 5
        local newTeam = {}
        for i = 1, math.min(#list, maxTeam) do
            table.insert(newTeam, list[i].key)
        end
        if #newTeam > 0 then
            fireEv("SetTeam", newTeam)
            toast("Equipped Top " .. #newTeam .. " Strongest Units!", C.Gold)
            return true
        end
        return false
    end

    local function gearScore(g)
        if type(g) ~= "table" then return 0 end
        local score = (tonumber(g.r) or 1) * 10000 + (tonumber(g.l) or 0) * 500
        if G.Equip and type(G.Equip.Value) == "function" then
            local okV, vals = pcall(G.Equip.Value, g)
            if okV and type(vals) == "table" then
                for k, v in pairs(vals) do
                    local num = tonumber(v) or 0
                    if k == "atk" then score = score + num * 4
                    elseif k == "hp" then score = score + num * 0.5
                    else score = score + num * 250 end
                end
            end
        end
        return score
    end

    function Actions.EquipBestGear()
        local d = getData()
        if not d or type(d.gear) ~= "table" or type(d.team) ~= "table" then return 0 end
        local slotsMax = (G.Meta and tonumber(G.Meta.GearSlots)) or 3
        local pool = {}
        for gid, g in pairs(d.gear) do
            if type(g) == "table" and (not G.Equip or G.Equip.Is(g)) then
                table.insert(pool, {id = gid, g = g, score = gearScore(g)})
            end
        end
        table.sort(pool, function(a, b) return a.score > b.score end)

        local changed = 0
        local claimedIds = {}
        for _, charKey in ipairs(d.team) do
            for slotIdx = 1, slotsMax do
                local curId = d.equip and d.equip[charKey] and d.equip[charKey][slotIdx]
                local curG = curId and curId ~= "" and d.gear[curId] or nil
                local curScore = curG and gearScore(curG) or -1
                if curId and curId ~= "" then claimedIds[curId] = true end

                for _, cand in ipairs(pool) do
                    if cand.score > curScore and not claimedIds[cand.id] then
                        local wearer = (G.Meta and type(G.Meta.Wearer) == "function") and G.Meta.Wearer(d, cand.id) or nil
                        if not wearer then
                            local dupSlot = (G.Meta and type(G.Meta.SameNameSlot) == "function") and G.Meta.SameNameSlot(d, charKey, cand.id) or nil
                            if not dupSlot or dupSlot == slotIdx then
                                local ok, res = callFn("Gear", "equip", charKey, slotIdx, cand.id)
                                if ok and type(res) == "table" and res.ok then
                                    claimedIds[cand.id] = true
                                    changed = changed + 1
                                    break
                                end
                                task.wait(0.08)
                            end
                        end
                    end
                end
            end
        end
        if changed > 0 then toast("Equipped " .. changed .. " Better Gear Piece(s)!", C.Cyan) end
        return changed
    end

    function Actions.SalvageTrashGear()
        local d = getData()
        if not d or type(d.gear) ~= "table" then return 0 end
        local ids = {}
        for gid, g in pairs(d.gear) do
            if type(g) == "table" and not g.lk and (tonumber(g.r) or 99) <= S.SalvageMaxRarity then
                local wearer = (G.Meta and type(G.Meta.Wearer) == "function") and G.Meta.Wearer(d, gid) or nil
                if not wearer then
                    table.insert(ids, gid)
                end
            end
        end
        if #ids > 0 then
            local ok, res = callFn("Gear", "salvagemany", ids)
            if ok and type(res) == "table" and res.ok then
                toast("Safely Salvaged " .. #ids .. " Weak Gear!", C.Gold)
                return #ids
            end
        end
        return 0
    end

    function Actions.UpgradeEquippedGear()
        local d = getData()
        if not d or type(d.team) ~= "table" or type(d.equip) ~= "table" then return 0 end
        local ups = 0
        for _, charKey in ipairs(d.team) do
            local slots = d.equip[charKey]
            if type(slots) == "table" then
                for _, gid in ipairs(slots) do
                    if type(gid) == "string" and gid ~= "" and d.gear and d.gear[gid] then
                        local ok, res = callFn("Gear", "upgrade", gid)
                        if ok and type(res) == "table" and res.ok then
                            ups = ups + 1
                        end
                        task.wait(0.08)
                    end
                end
            end
        end
        if ups > 0 then toast("Upgraded " .. ups .. " Gear Level(s)!", C.Green) end
        return ups
    end

    function Actions.FocusBondLeader()
        local d = getData()
        if not d or type(d.team) ~= "table" or not d.team[1] then return false end
        local ok, res = callFn("Bond", "focus", d.team[1])
        if ok and type(res) == "table" and res.ok then
            toast("Focused Bond on " .. tostring(d.team[1]), C.Pink)
            return true
        end
        return false
    end

    function Actions.ClaimAllRewards()
        callFn("Claim", "daily")
        task.wait(0.08)
        callFn("Claim", "group")
        task.wait(0.08)
        callFn("Claim", "all")
        task.wait(0.08)
        callFn("Claim", "bonus")
        task.wait(0.08)
        callFn("Claim", "offline")
        toast("Claimed Daily/Group/Missions/Bonus!", C.Green)
    end

    function Actions.MaxEverythingNow()
        toast("Running Full Account Optimization...", C.Gold)
        Actions.RunDupes()
        Actions.RunEvolve()
        Actions.EquipBestTeam()
        task.wait(0.15)
        Actions.RunScrolls()
        Actions.RunSkillTree()
        Actions.FocusBondLeader()
        Actions.EquipBestGear()
        Actions.UpgradeEquippedGear()
        toast("Account Max Pass Complete!", C.Gold)
    end

    -------------------------------------------------------------------------
    -- 9. BATTLE/DATA LISTENER & FAST DUNGEON UI CACHE (ZERO LAG)
    -------------------------------------------------------------------------
    local dgCache = {
        miniFrame = nil,
        miniPerfect = nil,
        miniMarker = nil,
        miniTap = nil,
        turnPanel = nil,
        turnWho = nil,
        btnAttack = nil,
        btnSkill = nil,
        btnUlt = nil,
        choiceFrame = nil,
        resultFrame = nil,
        lastScan = 0,
        lastSessionKey = "",
        startX = nil,
        hasMoved = false,
        tappedThisPrompt = false,
        lastActTime = 0,
    }

    local function scanDungeonUI()
        local now = os.clock()
        if (now - dgCache.lastScan) < 0.25 then return end
        dgCache.lastScan = now
        local pg = lp:FindFirstChild("PlayerGui")
        if not pg then return end

        if not (dgCache.miniFrame and dgCache.miniFrame.Parent) then
            dgCache.miniFrame = pg:FindFirstChild("DungeonMini", true)
            dgCache.miniPerfect = nil
            dgCache.miniMarker = nil
            dgCache.miniTap = nil
        end
        if dgCache.miniFrame and not (dgCache.miniPerfect and dgCache.miniPerfect.Parent) then
            dgCache.miniPerfect = dgCache.miniFrame:FindFirstChild("MiniPerfect", true)
            dgCache.miniMarker = dgCache.miniFrame:FindFirstChild("MiniMarker", true)
        end
        if not (dgCache.miniTap and dgCache.miniTap.Parent) then
            dgCache.miniTap = pg:FindFirstChild("MiniTap", true)
        end
        if not (dgCache.turnPanel and dgCache.turnPanel.Parent) then
            dgCache.turnPanel = pg:FindFirstChild("TurnPanel", true)
            dgCache.turnWho = dgCache.turnPanel and dgCache.turnPanel:FindFirstChild("TurnWho", true)
            dgCache.btnAttack = dgCache.turnPanel and dgCache.turnPanel:FindFirstChild("Turn_attack", true)
            dgCache.btnSkill = dgCache.turnPanel and dgCache.turnPanel:FindFirstChild("Turn_skill", true)
            dgCache.btnUlt = dgCache.turnPanel and dgCache.turnPanel:FindFirstChild("Turn_ult", true)
        end
        if not (dgCache.choiceFrame and dgCache.choiceFrame.Parent) then
            dgCache.choiceFrame = pg:FindFirstChild("DungeonChoice", true)
        end
        if not (dgCache.resultFrame and dgCache.resultFrame.Parent) then
            dgCache.resultFrame = pg:FindFirstChild("DungeonResult", true)
        end
    end

    -- Build Tab safely so one error never blanks the rest of the UI
    local function safeSection(label, fn)
        local okS, errS = pcall(fn)
        if not okS then
            warn("[APL UI " .. label .. "] " .. tostring(errS))
            toast("UI Err (" .. label .. "): " .. tostring(errS), C.Red)
        end
    end

    -------------------------------------------------------------------------
    -- 9. BUILD ALL 6 TABS FIRST (SYNCHRONOUS, ZERO BLOCKING CALLS)
    -------------------------------------------------------------------------

    -- TAB 1: OVERDRIVE & COMBAT
    safeSection("Overdrive", function()
        local pg = createTab("overdrive", "⚡", "OVERDRIVE")

        local clkCard = createCard(pg, "CLIENT CLOCK OVERDRIVE (BEYOND 3X CAP)", C.Gold, "REAL HOOK")
        addToggle(clkCard, "Enable Client Clock Overdrive (Accelerates Battle Animations & Delays)", "ClockOverdrive", function(on)
            applyClockState()
            if on then toast("Clock Overdrive " .. S.ClockMult .. "x ACTIVE!", C.Gold)
            else toast("Clock Speed Restored to Server Default", C.Dim) end
        end, C.Gold)
        addSlider(clkCard, "Overdrive Multiplier", "ClockMult", 1, 25, "x", {1, 3, 5, 10, 15, 25}, function()
            if S.ClockOverdrive then applyClockState() end
        end)
        addStatusLine(clkCard, "Hooks ReplicatedStorage.Client.Clock.set & scales Clock.k dynamically (truth: server dmg is server-side).", C.Dim)

        local c1, c2 = addRow2(pg)
        local cbt = createCard(c1, "TURBO COMBAT", C.Cyan)
        addToggle(cbt, "Smart Target Focus", "SmartTarget", nil, C.Cyan)
        addChips(cbt, "Target Priority", "TargetMode", {{"BOSS", "BOSS"}, {"LOW HP", "LOW"}, {"HIGH HP", "HIGH"}})
        addToggle(cbt, "Zero-Delay Auto Special", "AutoSpecial", nil, C.Gold)
        addToggle(cbt, "Auto Gear Ability", "AutoGearSkill", nil, C.Pink)
        addToggle(cbt, "Force Server Max Speed", "KeepServerMaxSpeed", function(on)
            if on then fireEv("Setting", "speed", 3) end
        end, C.Green)

        local rec = createCard(c2, "SECRET BOSS & RECOVERY", C.Violet)
        addToggle(rec, "Auto Fight Secret Boss", "AutoSecretFight", function(on)
            if on then
                S.AutoSecretIgnore = false
                fireEv("Setting", "opt", {"sbAuto", true})
                callFn("Secret", "fight")
            end
        end, C.Gold)
        addToggle(rec, "Auto Ignore Secret Boss", "AutoSecretIgnore", function(on)
            if on then
                S.AutoSecretFight = false
                callFn("Secret", "ignore")
            end
        end, C.Red)
        addToggle(rec, "Auto Revive / Again", "AutoRevive", nil, C.Green)
        addChips(rec, "Revive Method", "ReviveMode", {{"AGAIN", "again"}, {"TOKEN", "token"}})
        addToggle(rec, "Keep Server Auto-Battle ON", "KeepAutoBattle", function(on)
            if on then fireEv("Setting", "auto", true) end
        end, C.Cyan)
        local bRow1, bRow2 = addRow2(rec)
        addButton(bRow1, "RESYNC WAVE", C.Cyan, function() fireEv("Resync"); toast("Wave Resync Sent", C.Cyan) end, 28)
        addButton(bRow2, "FORCE READY", C.Green, function() fireEv("Ready"); toast("Ready Signal Sent", C.Green) end, 28)
    end)

    -- TAB 2: DUNGEON & PVP
    safeSection("DungeonPvP", function()
        local pg = createTab("dungeon", "👑", "DUNGEON & PVP")

        local dgCard = createCard(pg, "DUNGEON GOD BOT & FRAME-PERFECT DODGE/CRIT", C.Gold, "OP ENGINE")
        addToggle(dgCard, "AUTO PERFECT CRIT & PERFECT DODGE (HITS GREEN ZONE EVERY TIME)", "AutoPerfectMini", function(on)
            toast(on and "Perfect Crit & Dodge ARMED!" or "Perfect Crit & Dodge Paused", on and C.Gold or C.Dim)
        end, C.Gold)
        addToggle(dgCard, "FULL AFK SOLO DUNGEON BOT (Draft + Turn + Best Boon + Restart)", "AutoDungeonBot", function(on)
            S.DungeonStatus = on and "RUNNING..." or "IDLE"
            toast(on and "Full AFK Solo Dungeon Bot STARTED!" or "Dungeon Bot Stopped", on and C.Green or C.Dim)
        end, C.Green)
        local d1, d2 = addRow2(dgCard)
        addButton(d1, "START SOLO DUNGEON", C.Gold, function()
            callFn("Dungeon", "solo", nil)
            task.wait(0.25)
            callFn("Dungeon", "begin", nil)
            toast("Started Solo Dungeon!", C.Gold)
        end, 30)
        addButton(d2, "LEAVE DUNGEON", C.Red, function()
            callFn("Dungeon", "leave", nil)
            toast("Left Dungeon", C.Red)
        end, 30)
        addStatusLine(dgCard, "Watches DungeonMini (MiniMarker vs MiniPerfect) on RenderStepped + Space/MiniTap input!", C.Dim)

        local r1, r2 = addRow2(pg)
        local arCard = createCard(r1, "ARENA WINBOT SNIPER", C.Pink)
        addToggle(arCard, "Auto Arena Bot (Weakest / Bots)", "AutoArenaBot", function(on)
            toast(on and "Arena Sniper Bot STARTED!" or "Arena Bot Stopped", on and C.Pink or C.Dim)
        end, C.Pink)
        addButton(arCard, "SNIPE WEAKEST OPPONENT NOW", C.Gold, function()
            local ok, res = callFn("Arena", "find")
            if ok and type(res) == "table" and type(res.list) == "table" and #res.list > 0 then
                table.sort(res.list, function(a, b)
                    local sa = (a.bot and 0 or 1e15) + (tonumber(a.power) or 1e14)
                    local sb = (b.bot and 0 or 1e15) + (tonumber(b.power) or 1e14)
                    return sa < sb
                end)
                local pick = res.list[1]
                callFn("Arena", "fight", pick.userId)
                toast("Fought Arena Target (Pwr: " .. fmt(pick.power or 0) .. ")", C.Pink)
            else
                toast("No Arena Targets / On Cooldown", C.Red)
            end
        end, 32)

        local wbCard = createCard(r2, "WORLD BOSS & OVERWORLD", C.Cyan)
        addToggle(wbCard, "Auto Fight World Boss", "AutoWorldBoss", nil, C.Gold)
        addToggle(wbCard, "Auto Open WorldBoss & Guild Bags", "AutoOpenBags", nil, C.Green)
        addToggle(wbCard, "Overworld Auto-Fight", "WorldAutoFight", function(on)
            fireEv("World", "fight", on)
        end, C.Cyan)
        addButton(wbCard, "OPEN ALL BOSS/GUILD BAGS NOW", C.Gold, function()
            callFn("WorldBoss", "openbag")
            callFn("Guild", "openbag")
            toast("Opened WorldBoss & Guild Bags!", C.Gold)
        end, 30)
    end)

    -- TAB 3: AUTO MODES (STORY / RUSH / ELEM / RAID / DUMMY)
    safeSection("AutoModes", function()
        local pg = createTab("modes", "⚔", "AUTO MODES")
        local c1, c2 = addRow2(pg)

        -- Dynamic Chapter & Boss Lists with Fallbacks
        local maxChapters = (G.Story and G.Story.Chapters and #G.Story.Chapters) or 12
        local elemOpts = {}
        if G.ElemRush and type(G.ElemRush.List) == "table" then
            for _, k in ipairs(G.ElemRush.List) do
                table.insert(elemOpts, {string.upper(string.gsub(k, "er_", "")), k})
            end
        else
            elemOpts = {{"PUCK", "er_puck"}, {"IFRIT", "er_ifrit"}, {"ADAM", "er_adam"}, {"GUANYIN", "er_guanyin"}, {"STATUE", "er_statue"}}
        end

        local raidOpts = {}
        if G.Raid and type(G.Raid.List) == "table" then
            for _, k in ipairs(G.Raid.List) do
                local nm = (G.Raid.Bosses and G.Raid.Bosses[k] and G.Raid.Bosses[k].name) or k
                table.insert(raidOpts, {string.upper(nm), k})
            end
        else
            raidOpts = {
                {"GUN", "raid_gun"}, {"VOID", "rb_void"}, {"SKULL", "rb_skull"}, {"GOLEM", "rb_golem"},
                {"FROST", "rb_frost"}, {"FLAME", "rb_flame"}, {"TWIN", "rb_twin"}, {"GOLD", "sb_gold"}
            }
        end

        local stCard = createCard(c1, "STORY AUTO-FARM", C.Cyan)
        addSlider(stCard, "Story Chapter", "StoryStage", 1, math.max(12, maxChapters), "")
        addChips(stCard, "Difficulty", "StoryDiff", {{"NORM", 1}, {"HARD", 2}, {"NIGHT", 3}, {"ABYSS", 4}})
        addToggle(stCard, "Auto Story Loop", "AutoStory", function(on)
            fireEv("Setting", "storyAuto", on)
        end, C.Green)
        addToggle(stCard, "Advance Next Stage on Clear", "StoryRetry", nil, C.Cyan)
        local sb1, sb2 = addRow2(stCard)
        addButton(sb1, "START STORY", C.Gold, function() callFn("Story", "start", S.StoryStage, S.StoryDiff) end, 28)
        addButton(sb2, "LEAVE STORY", C.Red, function() callFn("Story", "leave") end, 28)

        local ruCard = createCard(c2, "BOSS RUSH & ELEM RUSH", C.Violet)
        addToggle(ruCard, "Auto Boss Rush (Bijuu Loop)", "AutoBossRush", function(on)
            if on then fireEv("Setting", "opt", {"rushAuto", true}) end
        end, C.Gold)
        local rb1, rb2 = addRow2(ruCard)
        addButton(rb1, "START BIJUU", C.Gold, function() callFn("Rush", "start", "bijuu") end, 28)
        addButton(rb2, "CONTINUE / LEAVE", C.Violet, function() callFn("Rush", "continue") end, 28)

        addChips(ruCard, "Elemental Rush Boss", "ElemKey", elemOpts)
        addToggle(ruCard, "Auto Elemental Rush", "AutoElemRush", nil, C.Cyan)
        local eb1, eb2 = addRow2(ruCard)
        addButton(eb1, "START ELEM", C.Cyan, function() callFn("Elem", "start", S.ElemKey) end, 28)
        addButton(eb2, "START DUMMY", C.Green, function() callFn("Dummy", "start") end, 28)

        local rdCard = createCard(pg, "RAID BOT & DUNGEON DUMMY", C.Pink)
        addChips(rdCard, "Raid Boss Target", "RaidBoss", raidOpts)
        addChips(rdCard, "Raid Difficulty", "RaidDiff", {{"TIER 1", 1}, {"TIER 2", 2}, {"TIER 3", 3}, {"TIER 4", 4}})
        addToggle(rdCard, "Auto Create & Start Raid Loop", "AutoRaid", function(on)
            fireEv("Setting", "raidAuto", on)
        end, C.Gold)
        local rd1, rd2 = addRow2(rdCard)
        addButton(rd1, "CREATE + START RAID", C.Gold, function()
            callFn("Raid", "create", S.RaidDiff, S.RaidBoss)
            task.wait(0.25)
            callFn("Raid", "start")
        end, 30)
        addButton(rd2, "LEAVE RAID / QUIT DUMMY", C.Red, function()
            callFn("Raid", "leave")
            callFn("Dummy", "quit")
        end, 30)
    end)

    -- TAB 4: ACCOUNT MAXER & GEAR OPTIMIZER
    safeSection("AccountMaxer", function()
        local pg = createTab("maxer", "▲", "MAXER & GEAR")

        local heroCard = createCard(pg, "ONE-CLICK FULL ACCOUNT OVERHAUL", C.Gold, "META POWER")
        local h1, h2 = addRow2(heroCard)
        addButton(h1, "⚡ MAX EVERYTHING NOW", C.Gold, function() Actions.MaxEverythingNow() end, 38)
        addButton(h2, "👑 EQUIP TOP POWER TEAM", C.Cyan, function() Actions.EquipBestTeam() end, 38)

        local lCol, rCol = addRow2(pg)
        local uCard = createCard(lCol, "UNIT PROGRESSION MAXER", C.Violet)
        addToggle(uCard, "Auto Fuse All Dupes", "AutoDupes", function(on) if on then task.spawn(Actions.RunDupes) end end, C.Gold)
        addToggle(uCard, "Auto Evolve Ready Units", "AutoEvolve", function(on) if on then task.spawn(Actions.RunEvolve) end end, C.Violet)
        addToggle(uCard, "Auto Spend Skill Tree Points", "AutoSkillTree", function(on) if on then task.spawn(Actions.RunSkillTree) end end, C.Cyan)
        addToggle(uCard, "Auto Feed Scrolls to Team", "AutoScrolls", function(on) if on then task.spawn(Actions.RunScrolls) end end, C.Green)
        addButton(uCard, "FOCUS BOND ON LEADER", C.Pink, function() Actions.FocusBondLeader() end, 30)

        local gCard = createCard(rCol, "SMART GEAR & SAFE SALVAGER", C.Cyan)
        addToggle(gCard, "Auto Equip Best Gear on Team", "AutoBestGearLoop", function(on) if on then task.spawn(Actions.EquipBestGear) end end, C.Cyan)
        addToggle(gCard, "Auto Upgrade Team Gear", "AutoUpgradeGear", function(on) if on then task.spawn(Actions.UpgradeEquippedGear) end end, C.Green)
        addChips(gCard, "Salvage Cutoff (Skips Locked & Equipped)", "SalvageMaxRarity", {
            {"COMMON (1)", 1}, {"<= UNCOMM (2)", 2}, {"<= RARE (3)", 3}, {"<= EPIC (4)", 4}
        })
        addToggle(gCard, "Auto Salvage Weak Unworn Gear", "AutoSalvage", function(on) if on then task.spawn(Actions.SalvageTrashGear) end end, C.Red)
        addButton(gCard, "SALVAGE FILTERED GEAR NOW", C.Red, function() Actions.SalvageTrashGear() end, 30)
        local rf1, rf2 = addRow2(gCard)
        addButton(rf1, "TAKE REFORGE", C.Gold, function() callFn("Gear", "take"); toast("Took Reforge Roll", C.Gold) end, 28)
        addButton(rf2, "KEEP OLD GEAR", C.Dim, function() callFn("Gear", "keep"); toast("Kept Old Gear", C.Dim) end, 28)
    end)

    -- TAB 5: GACHA, CREST & PETS
    safeSection("GachaCrest", function()
        local pg = createTab("gacha", "✦", "GACHA & CREST")
        local c1, c2 = addRow2(pg)

        local banOpts = {
            {"GOLDEN AGE", "goldenage"}, {"CLOVER", "cloverrivals"}, {"TEMPEST", "tempest"},
            {"MAGUS", "magus"}, {"TOMB", "greattomb"}, {"ADOLLA", "adolla"}
        }

        local bnCard = createCard(c1, "BANNER AUTO SUMMONER", C.Gold)
        addChips(bnCard, "Banner", "BannerId", banOpts)
        addChips(bnCard, "Tier", "BannerTier", {{"NORMAL", "normal"}, {"GOLD", "gold"}, {"DIAMOND", "diamond"}})
        addChips(bnCard, "Pull Amount", "RollCount", {{"x1", 1}, {"x10", 10}, {"x50", 50}})
        addChips(bnCard, "Auto-Stop Rarity", "StopRarity", {{"OFF", 0}, {"MYTHIC+", 4}, {"SECRET+", 5}})
        addToggle(bnCard, "Auto Roll Selected Banner", "AutoRoll", nil, C.Gold)
        addToggle(bnCard, "Auto Claim Free Summon", "AutoFreeRoll", nil, C.Green)
        addButton(bnCard, "ROLL BANNER NOW", C.Cyan, function()
            callFn("Roll", S.RollCount, S.BannerId, false, nil, S.BannerTier)
            toast("Rolled " .. S.BannerId .. " x" .. S.RollCount, C.Gold)
        end, 30)

        local crCard = createCard(c2, "SMART CREST SNIPER", C.Pink)
        addChips(crCard, "Target Min Crest Rarity", "CrestMinRarity", {{"EPIC+", 2}, {"LEG+", 3}, {"MYTH+", 4}, {"SECRET", 5}})
        addToggle(crCard, "Auto Reroll Crest (Leader)", "AutoCrest", function(on)
            if on then fireEv("Setting", "crestSkip", true) end
        end, C.Pink)
        addStatusLine(crCard, "Rolls Crests on your Team Leader & stops cleanly once target rarity hits.", C.Dim)
        local cr1, cr2 = addRow2(crCard)
        addButton(cr1, "ROLL CREST 1X", C.Gold, function()
            local d = getData()
            local k = d and d.team and d.team[1]
            if k then callFn("Crest", "roll", k) else toast("No Team Leader Found", C.Red) end
        end, 28)
        addButton(cr2, "EQUIP NEW CREST", C.Green, function() callFn("Crest", "replace") end, 28)

        local ptCard = createCard(pg, "PET EGG HATCHER & AUTO CLEANER", C.Cyan)
        local p1, p2 = addRow2(ptCard)
        addChips(p1, "Egg Kind", "PetEggKind", {{"NORMAL", "hatch"}, {"BEAST", "beast"}})
        addChips(p2, "Hatch Count", "PetCount", {{"x1", 1}, {"x10", 10}})
        local p3, p4 = addRow2(ptCard)
        addToggle(p3, "Auto Hatch Pets", "AutoHatchPets", nil, C.Cyan)
        addToggle(p4, "Auto Clean Extra Pets", "AutoSellExtraPets", nil, C.Violet)
        local p5, p6 = addRow2(ptCard)
        addButton(p5, "HATCH PETS NOW", C.Gold, function() callFn("Pet", S.PetEggKind, S.PetCount) end, 28)
        addButton(p6, "CLEAN EXTRAS NOW", C.Red, function() callFn("Pet", "extras"); toast("Cleaned Extra Pets", C.Cyan) end, 28)
    end)

    -- TAB 6: REWARDS, RAMEN, CODES & HUB
    safeSection("RewardsHub", function()
        local pg = createTab("rewards", "🎁", "REWARDS & HUB")
        local c1, c2 = addRow2(pg)

        local rwCard = createCard(c1, "REWARDS, TAVERN & RAMEN", C.Green)
        addToggle(rwCard, "Auto Claim Daily/Missions/Bonus", "AutoClaim", nil, C.Green)
        addToggle(rwCard, "Auto Collect Tavern", "AutoTavern", nil, C.Gold)

        local ramenOpts = {{"TONKOTSU", "tonkotsu"}, {"MISO", "miso"}, {"SHOYU", "shoyu"}, {"TEMPURA", "tempura"}}
        if G.Ramen and type(G.Ramen.Meals) == "table" then
            ramenOpts = {}
            for _, m in ipairs(G.Ramen.Meals) do
                if m.id then table.insert(ramenOpts, {string.upper(m.name or m.id), m.id}) end
                if #ramenOpts >= 6 then break end
            end
        end
        addChips(rwCard, "Ramen Buff Meal", "RamenMeal", ramenOpts)
        addToggle(rwCard, "Auto Cook & Eat Ramen", "AutoRamen", nil, C.Pink)
        addButton(rwCard, "CLAIM ALL REWARDS NOW", C.Gold, function() Actions.ClaimAllRewards() end, 30)
        addButton(rwCard, "BUY TOKEN SHOP (CREST/SCROLL)", C.Cyan, function()
            if not G.TokenShop or type(G.TokenShop.Shops) ~= "table" then
                toast("TokenShop module not loaded", C.Red)
                return
            end
            local bought = 0
            for shopId, shopDef in pairs(G.TokenShop.Shops) do
                if type(shopDef) == "table" and type(shopDef.items) == "table" then
                    for _, item in ipairs(shopDef.items) do
                        local okB, resB = callFn("TokenShop", "buy", shopId, item.id)
                        if okB and type(resB) == "table" and resB.ok then
                            bought = bought + 1
                        end
                        task.wait(0.06)
                    end
                end
            end
            toast("Bought " .. bought .. " TokenShop Item(s)!", bought > 0 and C.Gold or C.Dim)
        end, 28)

        local hbCard = createCard(c2, "CODES, PERF & UTILITIES", C.Cyan)
        local codeBox = newInst("TextBox", {
            Size = UDim2.new(1, 0, 0, 32),
            BackgroundColor3 = Color3.fromRGB(11, 13, 28),
            Font = Enum.Font.GothamBold,
            PlaceholderText = "Enter Game Code Here...",
            PlaceholderColor3 = C.Dim,
            Text = "",
            TextSize = 11,
            TextColor3 = C.Gold,
            ClearTextOnFocus = false,
            ZIndex = 20,
        }, hbCard)
        addCorner(codeBox, 7)
        addStroke(codeBox, C.Border, 1, 0.45)

        addButton(hbCard, "REDEEM ENTERED CODE", C.Green, function()
            local str = string.gsub(codeBox.Text or "", "%s+", "")
            if #str > 0 then
                local ok, res = callFn("Code", str)
                if ok and type(res) == "table" and res.ok then
                    toast("Code Redeemed: " .. str, C.Green)
                else
                    toast((type(res) == "table" and res.msg) or "Invalid/Used Code", C.Red)
                end
            end
        end, 28)

        addToggle(hbCard, "Extreme FPS Boost (Zero FX)", "FpsBoost", function(on)
            fireEv("Setting", "opt", {"fx", on and 0 or 2})
            fireEv("Setting", "opt", {"shake", not on})
            if on then
                pcall(function()
                    for _, desc in ipairs(workspace:GetDescendants()) do
                        if desc:IsA("ParticleEmitter") or desc:IsA("Trail") or desc:IsA("Beam") then
                            desc.Enabled = false
                        end
                    end
                end)
            end
            toast(on and "Extreme FPS Boost ON" or "FX Restored", on and C.Green or C.Dim)
        end, C.Green)

        addToggle(hbCard, "Anti-AFK (Zero Idle Kick)", "AntiAfk", nil, C.Cyan)
        addToggle(hbCard, "Custom WalkSpeed & Jump", "WalkEnabled", function(on)
            local ch = lp.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.WalkSpeed = on and S.WalkSpeed or 16
                hum.JumpPower = on and S.JumpPower or 50
            end
        end, C.Gold)
        addSlider(hbCard, "WalkSpeed", "WalkSpeed", 16, 120, "")
        addButton(hbCard, "UNLOAD NONGFINLAND HUB", C.Red, function()
            if GEN.NongFinlandHub_APL and GEN.NongFinlandHub_APL.Cleanup then
                GEN.NongFinlandHub_APL.Cleanup()
            end
        end, 32)
    end)

    selectTab("overdrive")

    -------------------------------------------------------------------------
    -- 10. ASYNC LIVE GAME SINGLETON DISCOVERY & REMOTE LISTENERS (NON-BLOCKING)
    -------------------------------------------------------------------------
    local guiTeleCache = { gemsText = nil, paidText = nil, lastGuiScan = 0 }
    local function readPlayerGuiTextFallback()
        local now = os.clock()
        if (now - guiTeleCache.lastGuiScan) < 1.5 and guiTeleCache.gemsText then
            return guiTeleCache.gemsText, guiTeleCache.paidText
        end
        guiTeleCache.lastGuiScan = now
        local pg = lp:FindFirstChild("PlayerGui")
        if not pg then return nil, nil end
        local bg = pg:FindFirstChild("BlueGems", true)
        local pgm = pg:FindFirstChild("PaidGems", true)
        local gLbl = bg and bg:FindFirstChildOfClass("TextLabel")
        local pLbl = pgm and pgm:FindFirstChildOfClass("TextLabel")
        if gLbl then guiTeleCache.gemsText = gLbl.Text end
        if pLbl then guiTeleCache.paidText = pLbl.Text end
        return guiTeleCache.gemsText, guiTeleCache.paidText
    end

    local hookedRemotes = { data = false, battle = false }
    local function tryHookRemotes()
        if not hookedRemotes.data then
            local dataEv = getRemote("Data", "Event")
            if dataEv then
                hookedRemotes.data = true
                regConn(dataEv.OnClientEvent:Connect(function(d)
                    if not S.Unloaded and type(d) == "table" then
                        S_CachedData = d
                    end
                end))
            end
        end
        if not hookedRemotes.battle then
            local battleEv = getRemote("Battle", "Event")
            if battleEv then
                hookedRemotes.battle = true
                regConn(battleEv.OnClientEvent:Connect(function(kind, payload)
                    if S.Unloaded then return end
                    if type(kind) == "table" then
                        payload = kind
                        kind = "state"
                    end
                    if type(payload) ~= "table" then return end
                    S.BattleState = payload

                    if kind == "wave" or payload.wave then
                        local m = tostring(payload.mode or (payload.dg and "DUNGEON") or (payload.raid and "RAID") or (payload.rush and "RUSH") or (payload.story and "STORY") or "WORLD")
                        S.ModeText = string.upper(m)
                        S.WaveText = S.ModeText .. " W" .. tostring(payload.wave or payload.w or "?")
                    elseif kind == "state" and payload.dg then
                        S.WaveText = "DUNGEON F" .. tostring(payload.dg.floor or 1)
                        S.DungeonTurn = payload.dg
                    elseif kind == "dgturn" then
                        S.WaveText = "DUNGEON F" .. tostring(payload.floor or 1)
                        S.DungeonTurn = payload
                    elseif kind == "dgchoice" then
                        S.WaveText = "DUNGEON PICK"
                    elseif kind == "secret" or payload.secretOffer or payload.secret then
                        if S.AutoSecretFight then
                            task.spawn(function() callFn("Secret", "fight") end)
                        elseif S.AutoSecretIgnore then
                            task.spawn(function() callFn("Secret", "ignore") end)
                        end
                    elseif kind == "dgend" and S.AutoDungeonBot then
                        task.spawn(function()
                            task.wait(0.6)
                            callFn("Dungeon", "leave", nil)
                            task.wait(0.5)
                            callFn("Dungeon", "solo", nil)
                            task.wait(0.35)
                            callFn("Dungeon", "begin", nil)
                        end)
                    elseif (kind == "raidend" or kind == "rushend" or kind == "rushwin" or payload.defeat or payload.revive or payload.state == "defeat") then
                        if payload.defeat or payload.revive or payload.state == "defeat" then
                            if S.AutoRevive then
                                task.spawn(function()
                                    task.wait(0.2)
                                    callFn("Revive", S.ReviveMode)
                                end)
                            end
                        end
                        if S.AutoBossRush and (kind == "rushwin" or kind == "rushend") then
                            task.spawn(function()
                                task.wait(0.35)
                                callFn("Rush", kind == "rushwin" and "continue" or "start", "bijuu")
                            end)
                        end
                    end

                    if payload.storyEnd and S.AutoStory then
                        task.spawn(function()
                            task.wait(0.35)
                            callFn("Story", S.StoryRetry and "next" or "retry", S.StoryStage, S.StoryDiff)
                        end)
                    end
                end))
            end
        end
    end

    task.spawn(function()
        local Shared = ReplicatedStorage:WaitForChild("Shared", 8)
        local Client = ReplicatedStorage:WaitForChild("Client", 8)
        G.RemotesFolder = ReplicatedStorage:WaitForChild("Remotes", 8)
        tryHookRemotes()

        -- 1. Load stateless Shared defs safely
        if Shared then
            G.Defs = reqSafe(Shared, "Defs")
            G.Meta = reqSafe(Shared, "Meta")
            G.Equip = reqSafe(Shared, "Equip")
            G.Story = reqSafe(Shared, "Story")
            G.Raid = reqSafe(Shared, "Raid")
            G.BossRush = reqSafe(Shared, "BossRush")
            G.ElemRush = reqSafe(Shared, "ElemRush")
            G.Crests = reqSafe(Shared, "Crests")
            G.SkillTree = reqSafe(Shared, "SkillTree")
            G.Bond = reqSafe(Shared, "Bond")
            G.Ramen = reqSafe(Shared, "Ramen")
            G.Pets = reqSafe(Shared, "Pets")
            G.TokenShop = reqSafe(Shared, "TokenShop")
            if G.Defs and tonumber(G.Defs.DesignSpeed) and G.Defs.DesignSpeed > 0 then
                G.DesignSpeed = G.Defs.DesignSpeed
            end
        end

        -- 2. Locate REAL live game tables via getgc(true) so Clock/UI/Field aren't isolated copies
        if type(getgc) == "function" then
            pcall(function()
                for _, v in ipairs(getgc(true)) do
                    if type(v) == "table" then
                        if not G.Clock and type(rawget(v, "set")) == "function" and type(rawget(v, "now")) == "function" and rawget(v, "k") ~= nil and rawget(v, "speed") ~= nil then
                            G.Clock = v
                            G.OrigClockSet = v.set
                        elseif not G.UI and type(rawget(v, "data")) == "function" and type(rawget(v, "OnData")) == "function" then
                            local okD, dt = pcall(v.data)
                            if okD and type(dt) == "table" and (dt.gems ~= nil or dt.owned ~= nil) then
                                G.UI = v
                                S_CachedData = dt
                            elseif not G.UI then
                                G.UI = v
                            end
                        elseif not G.Field and type(rawget(v, "views")) == "table" and type(rawget(v, "SetTurn")) == "function" then
                            G.Field = v
                        elseif not G.DirectData and rawget(v, "gems") ~= nil and rawget(v, "owned") ~= nil and rawget(v, "team") ~= nil then
                            G.DirectData = v
                            S_CachedData = v
                        end
                    end
                    if G.Clock and G.UI and G.Field and G.DirectData then break end
                end
            end)
        end

        -- 3. Fallback require for Clock/Field if getgc didn't attach
        if Client then
            if not G.Clock then
                G.Clock = reqSafe(Client, "Clock")
                if G.Clock and type(G.Clock.set) == "function" then
                    G.OrigClockSet = G.Clock.set
                end
            end
            if not G.Field then
                G.Field = reqSafe(Client, "Field")
            end
        end

        G.HookMode = (G.DirectData or (G.UI and getData())) and "LIVE SYNC" or "REMOTE MODE"
        G.ModulesReady = true
        if S.ClockOverdrive then applyClockState() end
    end)

    -- Frame-Perfect RenderStepped Loop (Animated Border + Stars + Perfect Dodge/Crit)
    local lastTeleUpdate = 0
    regConn(RunService.RenderStepped:Connect(function()
        if S.Unloaded then return end
        local t = os.clock()

        if S.Visible then
            prismGrad.Rotation = (t * 42) % 360
            embGrad.Rotation = (t * 70) % 360
            local sweepX = ((t * 0.45) % 1.8) - 0.4
            shimmerStrip.Position = UDim2.fromScale(sweepX, 0)
            for _, s in ipairs(stars) do
                s.obj.BackgroundTransparency = 0.45 + 0.45 * math.sin(t * 2.2 + s.phase)
            end
        end
        orbGrad.Rotation = (t * 55) % 360
        if S.HudVisible then hudGrad.Rotation = (t * 36) % 360 end

        -- Auto Perfect Dodge & Crit (0-frame lag via cached UI instances)
        if S.AutoPerfectMini then
            if dgCache.miniFrame and dgCache.miniFrame.Visible and dgCache.miniTap and dgCache.miniTap.Visible and dgCache.miniPerfect and dgCache.miniMarker then
                local pPos = dgCache.miniPerfect.Position.X.Scale
                local pSize = dgCache.miniPerfect.Size.X.Scale
                local mPos = dgCache.miniMarker.Position.X.Scale
                local sKey = string.format("%.4f_%.4f", pPos, pSize)
                if dgCache.lastSessionKey ~= sKey then
                    dgCache.lastSessionKey = sKey
                    dgCache.startX = mPos
                    dgCache.hasMoved = false
                    dgCache.tappedThisPrompt = false
                end
                if math.abs(mPos - (dgCache.startX or mPos)) > 0.008 then
                    dgCache.hasMoved = true
                end
                if dgCache.hasMoved and not dgCache.tappedThisPrompt then
                    local pMid = pPos + pSize * 0.5
                    local half = math.max(0.015, pSize * 0.4)
                    if mPos >= (pMid - half) and mPos <= (pMid + half) then
                        dgCache.tappedThisPrompt = true
                        if VIM then
                            pcall(function()
                                VIM:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
                                VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
                            end)
                        end
                        fireGuiSignal(dgCache.miniTap, true)
                    end
                end
            else
                dgCache.lastSessionKey = ""
                dgCache.hasMoved = false
                dgCache.tappedThisPrompt = false
            end
        end

        -- Live Telemetry & HUD Update (3Hz)
        if (t - lastTeleUpdate) >= 0.3 then
            lastTeleUpdate = t
            scanDungeonUI()
            tryHookRemotes()

            local d = getData()
            local gTxt, pTxt = nil, nil
            if d then
                gTxt = fmt(d.gems or 0)
                pTxt = fmt(d.paidGems or 0)
            else
                gTxt, pTxt = readPlayerGuiTextFallback()
            end
            local pwr = 0
            if d and G.Meta and type(G.Meta.TeamPower) == "function" then
                local okP, pv = pcall(G.Meta.TeamPower, d)
                if okP then pwr = pv or 0 end
            end

            local bossHp, bossMax, bossName = nil, nil, nil
            if G.Field and type(G.Field.views) == "table" then
                for _, v in pairs(G.Field.views) do
                    if v and v.side == "foe" and v.alive ~= false and (v.hp or 0) > 0 then
                        if v.boss or not bossHp or (v.hp > bossHp) then
                            bossHp = v.hp
                            bossMax = math.max(1, v.maxHp or v.hp)
                            bossName = v.key or "FOE"
                        end
                    end
                end
            end

            if bossHp then
                S.BossPct = math.clamp(bossHp / bossMax, 0, 1)
                S.BossHpText = string.format("%s (%s / %s)", string.upper(tostring(bossName)), fmt(bossHp), fmt(bossMax))
            else
                S.BossPct = 0
                S.BossHpText = "NO ACTIVE TARGET"
            end

            local activeBots = {}
            if S.AutoDungeonBot then table.insert(activeBots, "DUNGEON") end
            if S.AutoArenaBot then table.insert(activeBots, "ARENA") end
            if S.AutoStory then table.insert(activeBots, "STORY") end
            if S.AutoBossRush then table.insert(activeBots, "RUSH") end
            if S.AutoRaid then table.insert(activeBots, "RAID") end
            if S.AutoElemRush then table.insert(activeBots, "ELEM") end
            local botStr = #activeBots > 0 and table.concat(activeBots, "+") or "IDLE"

            local multStr = S.ClockOverdrive and (tostring(S.ClockMult) .. "x OD") or "1x"
            telePills.gems.lbl.Text = "GEMS: " .. (gTxt or "--")
            telePills.paid.lbl.Text = "PAID: " .. (pTxt or "--")
            telePills.power.lbl.Text = "PWR: " .. (d and fmt(pwr) or G.HookMode)
            telePills.wave.lbl.Text = S.WaveText
            telePills.clock.lbl.Text = "CLK: " .. multStr
            telePills.bot.lbl.Text = "BOT: " .. botStr

            hudBtn.Text = S.HudVisible and "HUD ON" or "HUD OFF"
            hudBtn.TextColor3 = S.HudVisible and C.Green or C.Cyan
            keyBtn.Text = S.WaitingKey and "..." or S.ToggleKey.Name

            if S.HudVisible then
                hudWaveLbl.Text = S.WaveText
                hudSpeedLbl.Text = "CLOCK " .. multStr
                hudHpTxt.Text = S.BossHpText
                hudHpFill.Size = UDim2.fromScale(S.BossPct, 1)
                hudBotLbl.Text = "PWR: " .. fmt(pwr) .. "  •  BOT: " .. botStr .. (S.AutoPerfectMini and "  •  PERF-DODGE" or "")
            end
        end
    end))

    -------------------------------------------------------------------------
    -- 11. BACKGROUND AUTOMATION LOOPS (NON-BLOCKING & SAFE)
    -------------------------------------------------------------------------
    -- Loop A: Fast Combat (Target, Special, GearAbility, Dungeon Turn Bot) - 0.15s tick
    task.spawn(function()
        while not S.Unloaded do
            task.wait(0.15)
            local views = G.Field and G.Field.views
            if type(views) == "table" then
                -- Smart Target
                if S.SmartTarget then
                    local bestFoe, bestScore = nil, nil
                    for _, v in pairs(views) do
                        if v and v.side == "foe" and v.alive ~= false and (tonumber(v.hp) or 0) > 0 then
                            local hp = tonumber(v.hp) or 0
                            local sc
                            if S.TargetMode == "BOSS" then
                                sc = (v.boss and 1e15 or 0) + hp
                            elseif S.TargetMode == "LOW" then
                                sc = -hp
                            else
                                sc = hp
                            end
                            if not bestScore or sc > bestScore then
                                bestScore = sc
                                bestFoe = v.id
                            end
                        end
                    end
                    if bestFoe and (not G.Field or G.Field.focus ~= bestFoe) then
                        fireEv("Target", bestFoe)
                    end
                end

                -- Auto Special & Auto GearAbility
                local d = getData()
                for _, v in pairs(views) do
                    if v and v.side == "team" and v.own ~= false and v.alive ~= false then
                        if S.AutoSpecial and (tonumber(v.en) or 0) >= 100 then
                            fireEv("Special", v.id)
                        end
                        if S.AutoGearSkill and type(v.gr) == "table" and d and type(d.equip) == "table" and v.key and d.equip[v.key] then
                            for slotIdx, ready in ipairs(v.gr) do
                                if ready == true and d.equip[v.key][slotIdx] and d.equip[v.key][slotIdx] ~= "" then
                                    fireEv("GearAbility", v.id, d.equip[v.key][slotIdx])
                                end
                            end
                        end
                    end
                end
            end

            -- Full AFK Solo Dungeon Bot
            if S.AutoDungeonBot then
                local now = os.clock()
                local pg = lp:FindFirstChild("PlayerGui")
                if pg and (now - dgCache.lastActTime) > 0.45 then
                    if dgCache.resultFrame and dgCache.resultFrame.Visible then
                        dgCache.lastActTime = now + 0.6
                        callFn("Dungeon", "leave", nil)
                        task.wait(0.55)
                        callFn("Dungeon", "solo", nil)
                        task.wait(0.35)
                        callFn("Dungeon", "begin", nil)
                    elseif dgCache.choiceFrame and dgCache.choiceFrame.Visible then
                        dgCache.lastActTime = now + 0.35
                        local bestIdx, bestRank = 1, -1
                        for i = 1, 3 do
                            local cBtn = dgCache.choiceFrame:FindFirstChild("Choice_" .. i, true)
                            if cBtn and cBtn.Visible then
                                local tierLbl = cBtn:FindFirstChild("Tier", true)
                                local tStr = tierLbl and string.upper(tierLbl.Text) or ""
                                local rk = string.find(tStr, "CURSED") and 4 or string.find(tStr, "RARE") and 3 or string.find(tStr, "CHEST") and 2 or 1
                                if rk > bestRank then bestRank = rk; bestIdx = i end
                            end
                        end
                        callFn("Dungeon", "boon", bestIdx)
                    elseif dgCache.turnPanel and dgCache.turnPanel.Visible and dgCache.turnWho and string.find(string.upper(dgCache.turnWho.Text), "'S TURN") then
                        local miniVis = dgCache.miniFrame and dgCache.miniFrame.Visible
                        if not miniVis then
                            dgCache.lastActTime = now + 0.4
                            local acted = false
                            local function isReadyBtn(b)
                                if not b or not b.Visible then return false end
                                local col = b.ImageColor3
                                -- Grey in APL UIKit is approx (0.35..0.5, 0.35..0.5, 0.35..0.5)
                                local sat = math.max(col.R, col.G, col.B) - math.min(col.R, col.G, col.B)
                                return sat > 0.08
                            end
                            local z = tonumber(S.DungeonTurn and S.DungeonTurn.zone) or 0.6
                            if isReadyBtn(dgCache.btnUlt) then
                                acted = fireGuiSignal(dgCache.btnUlt)
                                if not acted then callFn("Dungeon", "act", {a = "ult", aim = z}); acted = true end
                            elseif isReadyBtn(dgCache.btnSkill) then
                                acted = fireGuiSignal(dgCache.btnSkill)
                                if not acted then callFn("Dungeon", "act", {a = "skill", aim = z}); acted = true end
                            elseif dgCache.btnAttack and dgCache.btnAttack.Visible then
                                acted = fireGuiSignal(dgCache.btnAttack)
                                if not acted then callFn("Dungeon", "act", {a = "attack", aim = z}); acted = true end
                            end
                        end
                    else
                        -- Check for Draft Pick or Weapon Pick screens cleanly
                        local draft1 = pg:FindFirstChild("Draft_1", true)
                        if draft1 and draft1.Visible then
                            dgCache.lastActTime = now + 0.5
                            callFn("Dungeon", "pick", 1)
                        else
                            local wpn = pg:FindFirstChild("WeaponNote", true)
                            if wpn and wpn.Visible then
                                dgCache.lastActTime = now + 0.5
                                callFn("Dungeon", "weapon", 1)
                            end
                        end
                    end
                end
            end

            -- WalkSpeed keepalive
            if S.WalkEnabled and lp.Character then
                local hum = lp.Character:FindFirstChildOfClass("Humanoid")
                if hum then
                    hum.WalkSpeed = S.WalkSpeed
                    hum.JumpPower = S.JumpPower
                end
            end
        end
    end)

    -- Loop B: Medium Loop (Modes, Arena, Summon, Crest, Pets, Account Maxer, Claims) - 1.2s tick
    task.spawn(function()
        local slowTick = 0
        while not S.Unloaded do
            task.wait(1.2)
            slowTick = slowTick + 1
            local d = getData()

            if S.KeepServerMaxSpeed and d and d.speed ~= nil and G.Defs and type(G.Defs.MaxSpeed) == "function" then
                local okM, maxSp = pcall(G.Defs.MaxSpeed, d)
                if okM and maxSp and d.speed < maxSp then
                    fireEv("Setting", "speed", maxSp)
                end
            end
            if S.KeepAutoBattle and d and d.auto == false then
                fireEv("Setting", "auto", true)
            end

            -- Banner Rolls
            if S.AutoRoll then
                if not d or (d.gems or 0) >= 100 then
                    local ok, res = callFn("Roll", S.RollCount, S.BannerId, nil, nil, S.BannerTier)
                    if ok and type(res) == "table" then
                        if not res.ok then
                            local m = string.lower(tostring(res.msg or ""))
                            if string.find(m, "gem") or string.find(m, "enough") then
                                S.AutoRoll = false
                                for _, up in ipairs(uiUpdaters) do pcall(up) end
                                toast("Auto-Roll Stopped: Out of Gems", C.Red)
                            end
                        elseif type(res.results) == "table" and S.StopRarity > 0 then
                            for _, pull in ipairs(res.results) do
                                local def = G.Defs and G.Defs.Chars and G.Defs.Chars[pull.key]
                                local isSec = G.Defs and type(G.Defs.IsSecret) == "function" and G.Defs.IsSecret(pull.key)
                                local rk = math.max((def and tonumber(def.rarity)) or 0, isSec and 5 or 0)
                                if rk >= S.StopRarity then
                                    S.AutoRoll = false
                                    for _, up in ipairs(uiUpdaters) do pcall(up) end
                                    toast("HIT TARGET UNIT: " .. tostring((def and def.name) or pull.key) .. "!", C.Gold)
                                    break
                                end
                            end
                        end
                    end
                end
            elseif S.AutoFreeRoll then
                local pullFree = (G.Defs and tonumber(G.Defs.FreePulls)) or 10
                callFn("Roll", pullFree, S.BannerId, "free", nil, nil)
            end

            -- Crest Auto Reroller
            if S.AutoCrest and d and d.team and d.team[1] and G.Crests then
                local leader = d.team[1]
                local curId = type(G.Crests.Of) == "function" and G.Crests.Of(d, leader) or nil
                local curR = (curId and G.Crests.Defs[curId] and G.Crests.Defs[curId].r) or 0

                if d.crestPending then
                    local newR = (G.Crests.Defs[d.crestPending] and G.Crests.Defs[d.crestPending].r) or 0
                    if newR > curR or newR >= S.CrestMinRarity then
                        callFn("Crest", "replace")
                        toast("Equipped Better Crest (" .. tostring(d.crestPending) .. ")!", C.Gold)
                    else
                        callFn("Crest", "keep")
                    end
                elseif curR >= S.CrestMinRarity then
                    S.AutoCrest = false
                    for _, up in ipairs(uiUpdaters) do pcall(up) end
                    toast("Crest Reached Target Rarity!", C.Gold)
                elseif (d.crestTokens or 0) >= (tonumber(G.Crests.RollCost) or 1) then
                    local ok, res = callFn("Crest", "roll", leader)
                    local dNow = getData()
                    local pend = (ok and type(res) == "table" and (res.pending or res.crestPending or res.new)) or (dNow and dNow.crestPending)
                    if pend then
                        local newR = (G.Crests.Defs[pend] and G.Crests.Defs[pend].r) or 0
                        if newR > curR or newR >= S.CrestMinRarity then
                            callFn("Crest", "replace")
                            toast("Upgraded Crest Rarity (" .. newR .. ")!", C.Gold)
                        else
                            callFn("Crest", "keep")
                        end
                    end
                end
            end

            -- Pet Auto Hatch & Clean Extras
            if S.AutoHatchPets then
                callFn("Pet", S.PetEggKind, S.PetCount)
            end
            if S.AutoSellExtraPets and (slowTick % 3 == 0) then
                callFn("Pet", "extras")
            end

            -- Auto Account Maxer (every 3.6s)
            if (slowTick % 3 == 0) then
                if S.AutoDupes then Actions.RunDupes() end
                if S.AutoEvolve then Actions.RunEvolve() end
                if S.AutoSkillTree then Actions.RunSkillTree() end
                if S.AutoScrolls then Actions.RunScrolls() end
                if S.AutoBestGearLoop then Actions.EquipBestGear() end
                if S.AutoUpgradeGear then Actions.UpgradeEquippedGear() end
                if S.AutoSalvage then Actions.SalvageTrashGear() end
            end

            -- Mode Loops & Arena (every ~4.8s so never spams)
            if (slowTick % 4 == 0) then
                local inFight = (S.ModeText ~= "WORLD" and S.WaveText ~= "LOBBY / IDLE" and string.find(S.WaveText, "DUNGEON"))
                if S.AutoArenaBot then
                    local okA, resA = callFn("Arena", "find")
                    if okA and type(resA) == "table" and type(resA.list) == "table" and #resA.list > 0 then
                        table.sort(resA.list, function(a, b)
                            local sa = (a.bot and 0 or 1e15) + (tonumber(a.power) or 1e14)
                            local sb = (b.bot and 0 or 1e15) + (tonumber(b.power) or 1e14)
                            return sa < sb
                        end)
                        callFn("Arena", "fight", resA.list[1].userId)
                    end
                end

                if S.AutoStory and not string.find(S.WaveText, "STORY") then
                    callFn("Story", "start", S.StoryStage, S.StoryDiff)
                elseif S.AutoBossRush then
                    callFn("Rush", "continue")
                    if not string.find(S.WaveText, "RUSH") then
                        callFn("Rush", "start", "bijuu")
                    end
                elseif S.AutoElemRush and not string.find(S.WaveText, "ELEM") then
                    callFn("Elem", "start", S.ElemKey)
                elseif S.AutoRaid and not string.find(S.WaveText, "RAID") then
                    local okC, resC = callFn("Raid", "create", S.RaidDiff, S.RaidBoss)
                    if okC and type(resC) == "table" and resC.ok then
                        task.wait(0.25)
                        callFn("Raid", "start")
                    else
                        callFn("Raid", "start")
                    end
                end

                if S.AutoWorldBoss then callFn("WorldBoss", "fight") end
                if S.AutoOpenBags then callFn("WorldBoss", "openbag"); callFn("Guild", "openbag") end
            end

            -- Rewards / Tavern / Ramen (every ~8.4s)
            if (slowTick % 7 == 0) then
                if S.AutoClaim then Actions.ClaimAllRewards() end
                if S.AutoTavern then
                    for slot = 1, 6 do callFn("Tavern", "collect", slot) end
                end
                if S.AutoRamen and d and G.Ramen and type(G.Ramen.Meal) == "function" then
                    local okM, curMeal = pcall(G.Ramen.Meal, d)
                    if okM and not curMeal then
                        callFn("Ramen", "cook", S.RamenMeal, 1)
                        task.wait(0.12)
                        callFn("Ramen", "eat", S.RamenMeal, true)
                    end
                end
            end
        end
    end)

    -------------------------------------------------------------------------
    -- 12. INPUT KEYBIND & ANTI-AFK & CLEANUP HOOK
    -------------------------------------------------------------------------
    regConn(UserInputService.InputBegan:Connect(function(inp, gpe)
        if S.Unloaded then return end
        if S.WaitingKey and inp.KeyCode ~= Enum.KeyCode.Unknown then
            S.ToggleKey = inp.KeyCode
            S.WaitingKey = false
            toast("Toggle Key Set: " .. inp.KeyCode.Name, C.Gold)
            return
        end
        if not gpe and inp.KeyCode == S.ToggleKey then
            toggleGui()
        end
    end))

    regConn(lp.Idled:Connect(function()
        if S.Unloaded or not S.AntiAfk then return end
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end))

    GEN.NongFinlandHub_APL = {
        Cleanup = function()
            S.Unloaded = true
            S.ClockOverdrive = false
            applyClockState()
            for _, c in ipairs(S.Conns) do
                pcall(function() c:Disconnect() end)
            end
            table.clear(S.Conns)
            if sg and sg.Parent then sg:Destroy() end
        end,
    }

    toast("NongFinland // Astral Sovereign v2 Loaded!", C.Gold)
end

local ok, err = pcall(safeRun)
if not ok then
    warn("[NongFinlandHub_APL] Error: " .. tostring(err))
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "NongFinland Hub Error",
            Text = tostring(err),
            Duration = 8,
        })
    end)
end
