--[[
    Nongfinland Hub | Untitled Boxing Game (OBSIDIAN CHAMPION EDITION)
    PlaceId: 13621938427 | GameId: 4730278139
    Loaded via: loadstring(game:HttpGet("https://raw.githubusercontent.com/finlandsikibidee-ux/nf/main/Loader.lua"))()
]]

local THIS_GAME_ID  = 4730278139
local THIS_PLACE_ID = 13621938427
local LOADER_URL    = getgenv().NongfinlandLoaderUrl
    or "https://raw.githubusercontent.com/finlandsikibidee-ux/nf/main/Loader.lua"

if getgenv().NongfinlandUBGCleanup then
    pcall(getgenv().NongfinlandUBGCleanup)
end

-- ============================================================================
-- SERVICES
-- ============================================================================
local Players            = game:GetService("Players")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local ReplicatedFirst    = game:GetService("ReplicatedFirst")
local UserInputService   = game:GetService("UserInputService")
local RunService         = game:GetService("RunService")
local TweenService       = game:GetService("TweenService")
local StarterGui         = game:GetService("StarterGui")
local VirtualUser        = game:GetService("VirtualUser")
local VirtualInputManager = game:GetService("VirtualInputManager")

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

-- ============================================================================
-- GAME BRIDGES & STATE ACCESSORS (Verified from game dump)
-- ============================================================================
local BridgeNet2   = nil
local Bridges      = {}
local MobileEvents = nil
local KeybindsMod  = nil

local function getBridge(name)
    if Bridges[name] then return Bridges[name] end
    if not BridgeNet2 then
        local ok, b = pcall(function()
            return require(ReplicatedFirst:WaitForChild("BridgeNet2", 5))
        end)
        if ok and b then BridgeNet2 = b end
    end
    if BridgeNet2 and type(BridgeNet2.ReferenceBridge) == "function" then
        local ok, ref = pcall(BridgeNet2.ReferenceBridge, name)
        if ok and ref then
            Bridges[name] = ref
            return ref
        end
    end
    return nil
end

local function fireBridge(name, ...)
    local br = getBridge(name)
    if not br then return false end
    local args = { ... }
    local ok = pcall(function()
        br:Fire(table.unpack(args))
    end)
    return ok
end

local function getMobileEvent(name)
    if not MobileEvents then
        MobileEvents = ReplicatedStorage:FindFirstChild("MobileEvents")
    end
    return MobileEvents and MobileEvents:FindFirstChild(name)
end

local function fireMobileEvent(name, ...)
    local ev = getMobileEvent(name)
    if ev and ev:IsA("BindableEvent") then
        local args = { ... }
        return pcall(function() ev:Fire(table.unpack(args)) end)
    end
    return false
end

local function getDashKey()
    if not KeybindsMod then
        pcall(function()
            local m = ReplicatedStorage:FindFirstChild("Keybinds")
            if m then KeybindsMod = require(m) end
        end)
    end
    if KeybindsMod and type(KeybindsMod.GetKeybind) == "function" then
        local ok, kc = pcall(KeybindsMod.GetKeybind, "Dash")
        if ok and typeof(kc) == "EnumItem" then return kc end
    end
    return Enum.KeyCode.Space
end

local function getStatesFolder(plrName)
    local states = workspace:FindFirstChild("States")
    if not states then return nil end
    return states:FindFirstChild(plrName or LocalPlayer.Name)
end

local function getMyStates()
    local st = getStatesFolder(LocalPlayer.Name)
    if not st then return nil, nil, nil end
    return st:FindFirstChild("CharacterData"), st:FindFirstChild("PlayerData"), st:FindFirstChild("Occupied")
end

local function getOpponentChar()
    local cd, _, occ = getMyStates()
    if cd and cd:FindFirstChild("Opponent") and cd.Opponent.Value then
        return cd.Opponent.Value
    end
    if occ and occ:FindFirstChild("LockedOn") and occ.LockedOn.Value then
        return occ.LockedOn.Value
    end
    return nil
end

local function getVal(folder, name, fallback)
    local obj = folder and folder:FindFirstChild(name)
    if obj and obj.Value ~= nil then return obj.Value end
    return fallback
end

-- ============================================================================
-- CONFIG & LIVE STATS
-- ============================================================================
local Config = {
    AutoPD           = true,
    DodgeTiming      = 1,     -- 1 = Perfect Window ("Perfect"), 2 = Early Safe ("IncomingDodgeDirection")
    AutoBlock        = false,
    MinBlockEnergy   = 18,
    AutoCounter      = true,
    CounterType      = 1,     -- 1 = Heavy, 2 = Light Combo, 3 = Ult if ready else Heavy
    AutoCombat       = false,
    AttackStyle      = 1,     -- 1 = Light + Heavy Mix, 2 = Light Spam, 3 = Heavy + Feint
    AutoUlt          = true,
    AutoLockOn       = true,
    AutoFollow       = false,
    FollowDist       = 5.5,

    MatchHUD         = true,
    OpponentESP      = true,
    AttackAlert      = true,

    AutoSpin         = false,
    SpinMode         = 1,     -- 1 = Normal (TrySpin), 2 = Lucky (TryLuckySpin)
    SpinDelay        = 0.35,
    TargetStyleIdx   = 1,

    AutoClaimDaily   = true,
    AutoClaimQuests  = true,
    AntiAFK          = true,
    WalkSpeed        = 16,
    JumpPower        = 50,
    ToggleKey        = Enum.KeyCode.RightShift,
    AutoRun          = false,
}

local TARGET_STYLES = {
    "Chronos", "Hawk", "Ghost", "Hitman", "Freedom", "IronFist", "IronFistRework",
    "Slugger", "Sendo", "Bullet", "SwitchHit", "Joe", "Supernova", "Volk",
    "Takamura", "Ryu", "Akuma", "VoidSamurai", "Monstrosity", "Surgeon",
    "AssassinShiny", "CoyoteShiny", "FirstHeroShiny", "GodspeedShiny", "NanomachinesShiny",
}

local LiveStats = {
    pdCount      = 0,
    counterCount = 0,
    spinsDone    = 0,
    lastAction   = "Standby",
    lastDodgeAt  = 0,
    lastAttackAt = 0,
    isBlocking   = false,
    listeningKey = false,
}

-- Forward UI callbacks
local pushToast       = function() end
local updateHUDCard   = function() end
local updateHeaderBar = function() end

-- ============================================================================
-- COMBAT AUTOMATION ENGINE
-- ============================================================================
local function pressKeyTap(keyCode, holdTime)
    pcall(function()
        VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
    end)
    task.delay(holdTime or 0.04, function()
        pcall(function()
            VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
        end)
    end)
end

local function performDirectionalDash(dirName)
    local now = os.clock()
    if (now - LiveStats.lastDodgeAt) < 0.28 then return end
    LiveStats.lastDodgeAt = now

    -- Unblock first if we are holding block
    if LiveStats.isBlocking then
        LiveStats.isBlocking = false
        fireMobileEvent("SetBlock", false)
    end

    local dirKey = Enum.KeyCode.A
    if dirName == "Right" then
        dirKey = Enum.KeyCode.D
    elseif dirName == "Backward" then
        dirKey = Enum.KeyCode.S
    elseif dirName == "Forward" then
        dirKey = Enum.KeyCode.W
    end

    pcall(function()
        VirtualInputManager:SendKeyEvent(true, dirKey, false, game)
    end)
    RunService.RenderStepped:Wait()
    if not fireMobileEvent("TryDash") then
        pressKeyTap(getDashKey(), 0.05)
    end
    task.delay(0.09, function()
        pcall(function()
            VirtualInputManager:SendKeyEvent(false, dirKey, false, game)
        end)
    end)
end

local function performAttack(kind)
    if kind == "Ultimate" then
        fireMobileEvent("TryPunch", { IsUltimate = true })
    elseif kind == "Heavy" then
        fireMobileEvent("TryPunch", { IsHeavy = true })
    else
        fireMobileEvent("TryPunch")
    end
end

-- Watch LocalPlayer.Character attributes for Perfect Dodge & Auto Block
local charAttrConns = {}
local function clearCharAttrConns()
    for _, c in ipairs(charAttrConns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(charAttrConns)
end

local function bindCharacter(char)
    clearCharAttrConns()
    if not char then return end

    -- 1) Perfect window attribute ("Perfect") -> instant exact directional dash
    table.insert(charAttrConns, char:GetAttributeChangedSignal("Perfect"):Connect(function()
        if not running or not Config.AutoPD or Config.DodgeTiming ~= 1 then return end
        local perf = char:GetAttribute("Perfect")
        if perf ~= nil then
            local dir = char:GetAttribute("NeededDirection") or char:GetAttribute("IncomingDodgeDirection") or "Left"
            if dir == "Both" then dir = "Left" end
            LiveStats.pdCount = LiveStats.pdCount + 1
            LiveStats.lastAction = "Perfect Dodge (" .. tostring(dir) .. ")"
            performDirectionalDash(dir)
        end
    end))

    -- 2) Early incoming swing attribute ("IncomingDodgeDirection") -> Early Dodge or Auto Block
    table.insert(charAttrConns, char:GetAttributeChangedSignal("IncomingDodgeDirection"):Connect(function()
        if not running then return end
        local dir = char:GetAttribute("IncomingDodgeDirection")
        if dir ~= nil then
            if Config.AutoPD and Config.DodgeTiming == 2 then
                if dir == "Both" then dir = "Left" end
                LiveStats.pdCount = LiveStats.pdCount + 1
                LiveStats.lastAction = "Safe Dodge (" .. tostring(dir) .. ")"
                performDirectionalDash(dir)
            elseif Config.AutoBlock and not Config.AutoPD then
                local cd, _, occ = getMyStates()
                local blockE = getVal(cd, "BlockEnergy", 100)
                local equipped = getVal(occ, "Equipped", false)
                if equipped and blockE >= Config.MinBlockEnergy then
                    LiveStats.isBlocking = true
                    LiveStats.lastAction = "Auto Block"
                    fireMobileEvent("SetBlock", true)
                end
            end
        else
            if LiveStats.isBlocking and Config.AutoBlock then
                LiveStats.isBlocking = false
                fireMobileEvent("SetBlock", false)
            end
        end
    end))
end

track(LocalPlayer.CharacterAdded:Connect(bindCharacter))
if LocalPlayer.Character then
    bindCharacter(LocalPlayer.Character)
end

-- Main Combat Loop (Auto Counter, Auto Combat, Auto Ult, Auto Lock-On, Auto Follow)
task.spawn(function()
    local comboStep = 0
    while running do
        local opp = getOpponentChar()
        local myChar = LocalPlayer.Character
        local cd, _, occ = getMyStates()
        local equipped = getVal(occ, "Equipped", false)

        if myChar and opp and opp.Parent then
            local myHRP  = myChar:FindFirstChild("HumanoidRootPart")
            local oppHRP = opp:FindFirstChild("HumanoidRootPart")
            local dist   = (myHRP and oppHRP) and (myHRP.Position - oppHRP.Position).Magnitude or 999

            -- Auto Lock-On
            if Config.AutoLockOn and occ and occ:FindFirstChild("LockedOn") and occ.LockedOn.Value ~= opp then
                pcall(function() occ.LockedOn.Value = opp end)
            end

            -- Auto Follow Opponent (move toward ring opponent when enabled)
            if Config.AutoFollow and myHRP and oppHRP and dist > Config.FollowDist and dist < 60 then
                local hum = myChar:FindFirstChildOfClass("Humanoid")
                if hum then
                    local dir = (oppHRP.Position - myHRP.Position)
                    local targetPos = oppHRP.Position - Vector3.new(dir.X, 0, dir.Z).Unit * (Config.FollowDist - 0.8)
                    hum:MoveTo(targetPos)
                end
            end

            if equipped and dist <= 13 then
                local myStamina = getVal(cd, "Stamina", 100)
                local myUlt     = getVal(cd, "UltimateEnergy", 0)
                local myStunned = getVal(cd, "Stunned", false) or getVal(occ, "Stunned", false)
                local oppState  = getStatesFolder(opp.Name)
                local oppCD     = oppState and oppState:FindFirstChild("CharacterData")
                local oppOcc    = oppState and oppState:FindFirstChild("Occupied")
                local oppPDStun = (opp:GetAttribute("PDStunUntil") or 0) > os.clock()
                local oppStun   = oppPDStun or getVal(oppCD, "Stunned", false) or getVal(oppOcc, "Stunned", false)

                local now = os.clock()

                -- Auto Ultimate
                if Config.AutoUlt and myUlt >= 100 and not myStunned and (now - LiveStats.lastAttackAt) >= 0.45 then
                    LiveStats.lastAttackAt = now
                    LiveStats.lastAction = "Ultimate!"
                    performAttack("Ultimate")

                -- Auto Counter when opponent is PD-stunned or stunned
                elseif Config.AutoCounter and oppStun and not myStunned and myStamina > 10 and (now - LiveStats.lastAttackAt) >= 0.35 then
                    LiveStats.lastAttackAt = now
                    LiveStats.counterCount = LiveStats.counterCount + 1
                    LiveStats.lastAction = "Counter Punish!"
                    if Config.CounterType == 3 and myUlt >= 100 then
                        performAttack("Ultimate")
                    elseif Config.CounterType == 2 then
                        performAttack("Light")
                    else
                        performAttack("Heavy")
                    end

                -- Auto Combat
                elseif Config.AutoCombat and not myStunned and myStamina > 18 and (now - LiveStats.lastAttackAt) >= 0.32 then
                    LiveStats.lastAttackAt = now
                    comboStep = (comboStep % 5) + 1
                    if Config.AttackStyle == 1 then
                        if comboStep == 5 then
                            performAttack("Heavy")
                        else
                            performAttack("Light")
                        end
                    elseif Config.AttackStyle == 2 then
                        performAttack("Light")
                    else
                        -- Heavy + Feint mix
                        performAttack("Heavy")
                        if comboStep % 2 == 0 then
                            task.delay(0.14, function()
                                if running and Config.AutoCombat then
                                    performAttack("Light")
                                end
                            end)
                        end
                    end
                end
            end
        end

        task.wait(0.08)
    end
end)

-- ============================================================================
-- AUTO SPIN, REWARDS, MOVEMENT & ESP LOOPS
-- ============================================================================
-- Auto Spin Loop
task.spawn(function()
    while running do
        if Config.AutoSpin then
            local _, pd, _ = getMyStates()
            local curStyle = getVal(pd, "Style", "Basic")
            local target = TARGET_STYLES[Config.TargetStyleIdx] or "Chronos"
            if curStyle == target then
                Config.AutoSpin = false
                pushToast("ได้สไตล์ " .. target .. " แล้ว! หยุดหมุนอัตโนมัติ", "good")
            else
                if Config.SpinMode == 2 then
                    fireBridge("TryLuckySpin")
                else
                    fireBridge("TrySpin")
                end
                LiveStats.spinsDone = LiveStats.spinsDone + 1
                LiveStats.lastAction = "Spinning -> " .. target
            end
            task.wait(math.max(0.2, Config.SpinDelay))
        else
            task.wait(0.4)
        end
    end
end)

-- Auto Claim Daily & Quests Loop
task.spawn(function()
    task.wait(3)
    local lastClaim = 0
    while running do
        local now = os.clock()
        if (now - lastClaim) >= 60 then
            lastClaim = now
            if Config.AutoClaimDaily then
                fireBridge("ClaimDaily", false)
            end
            if Config.AutoClaimQuests then
                fireBridge("RequestQuestData")
                fireBridge("QuestAction", { Action = "ClaimAllRewards" })
            end
        end
        task.wait(2)
    end
end)

-- Opponent Neon Highlight ESP
local espHighlight = nil
local function updateESP()
    local opp = getOpponentChar()
    if Config.OpponentESP and opp and opp.Parent then
        if not espHighlight or espHighlight.Parent ~= opp then
            if espHighlight then pcall(function() espHighlight:Destroy() end) end
            espHighlight = Instance.new("Highlight")
            espHighlight.Name = "NF_OppESP"
            espHighlight.FillColor = Color3.fromRGB(255, 56, 92)
            espHighlight.OutlineColor = Color3.fromRGB(245, 158, 11)
            espHighlight.FillTransparency = 0.72
            espHighlight.OutlineTransparency = 0.05
            espHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            espHighlight.Parent = opp
        end
    else
        if espHighlight then
            pcall(function() espHighlight:Destroy() end)
            espHighlight = nil
        end
    end
end

-- Anti-AFK
track(LocalPlayer.Idled:Connect(function()
    if not running or not Config.AntiAFK then return end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end))

-- WalkSpeed / JumpPower / ESP tick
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

-- Auto Run (strictly locked to GameId == 4730278139)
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
-- UI — "OBSIDIAN CHAMPION // CYBER-RING" (Cooler x1000)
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

local oldGui = guiParent:FindFirstChild("Nongfinland_UBG_Champion")
if oldGui then pcall(function() oldGui:Destroy() end) end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "Nongfinland_UBG_Champion"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = guiParent

-- Luxury Cyber-Ring Palette
local PAL = {
    Obsidian    = Color3.fromRGB(9, 10, 18),
    Obsidian2   = Color3.fromRGB(15, 16, 28),
    Sidebar     = Color3.fromRGB(13, 14, 24),
    Glass       = Color3.fromRGB(22, 24, 42),
    GlassHover  = Color3.fromRGB(32, 35, 60),
    Track       = Color3.fromRGB(44, 48, 76),
    Crimson     = Color3.fromRGB(255, 56, 92),
    Gold        = Color3.fromRGB(245, 180, 56),
    Violet      = Color3.fromRGB(139, 92, 246),
    Cyan        = Color3.fromRGB(56, 189, 248),
    Emerald     = Color3.fromRGB(52, 211, 153),
    Text        = Color3.fromRGB(248, 250, 252),
    Sub         = Color3.fromRGB(148, 163, 184),
    Border      = Color3.fromRGB(54, 58, 92),
}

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

local function addAuraBlob(parent, size, color, pos, alpha)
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
            BackgroundColor3 = color,
            BackgroundTransparency = 1 - (alpha or 0.14) * (1 - (i - 1) / 7),
            BorderSizePixel = 0,
        }, holder)
        corner(c, d)
    end
    return holder
end

-- ============================================================================
-- FLOATING MATCH HUD OVERLAY (Compact live fighter telemetry)
-- ============================================================================
local MatchOverlay = mk("Frame", {
    Name = "MatchHUD",
    Size = UDim2.fromOffset(310, 82),
    Position = UDim2.new(0.5, -155, 0, 14),
    BackgroundColor3 = PAL.Obsidian,
    BackgroundTransparency = 0.12,
    Visible = Config.MatchHUD,
}, ScreenGui)
corner(MatchOverlay, 12)
local hudStroke = stroke(MatchOverlay, PAL.Crimson, 1.5, 0.15)
local hudGrad = mk("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, PAL.Crimson),
        ColorSequenceKeypoint.new(0.5, PAL.Gold),
        ColorSequenceKeypoint.new(1, PAL.Violet),
    }),
}, hudStroke)

local HudOppName = mk("TextLabel", {
    Size = UDim2.new(1, -20, 0, 20),
    Position = UDim2.fromOffset(10, 6),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextColor3 = PAL.Text,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "OPPONENT: WAITING FOR MATCH...",
}, MatchOverlay)

local HudStatsLbl = mk("TextLabel", {
    Size = UDim2.new(1, -20, 0, 18),
    Position = UDim2.fromOffset(10, 26),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium,
    TextSize = 11,
    TextColor3 = PAL.Gold,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "Style: -  |  PD: 0  |  Counters: 0",
}, MatchOverlay)

local HudBarBg = mk("Frame", {
    Size = UDim2.new(1, -20, 0, 8),
    Position = UDim2.fromOffset(10, 50),
    BackgroundColor3 = PAL.Track,
    BorderSizePixel = 0,
}, MatchOverlay)
corner(HudBarBg, 4)

local HudBarFill = mk("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = PAL.Crimson,
    BorderSizePixel = 0,
}, HudBarBg)
corner(HudBarFill, 4)
mk("UIGradient", { Color = ColorSequence.new(PAL.Crimson, PAL.Gold) }, HudBarFill)

local HudActionLbl = mk("TextLabel", {
    Size = UDim2.new(1, -20, 0, 16),
    Position = UDim2.fromOffset(10, 62),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextColor3 = PAL.Sub,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "Status: Standby",
}, MatchOverlay)

-- ============================================================================
-- DRAGGABLE FLOATING NEON "NF" ORB
-- ============================================================================
local FloatOrb = mk("TextButton", {
    Name = "NF_Orb",
    Size = UDim2.fromOffset(52, 52),
    Position = UDim2.new(0, 18, 0.5, -26),
    BackgroundColor3 = PAL.Obsidian2,
    Text = "NF",
    Font = Enum.Font.GothamBlack,
    TextSize = 18,
    TextColor3 = PAL.Text,
    AutoButtonColor = false,
}, ScreenGui)
corner(FloatOrb, 26)
local orbStroke = stroke(FloatOrb, PAL.Gold, 2.2, 0)
local orbGrad = mk("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, PAL.Crimson),
        ColorSequenceKeypoint.new(0.5, PAL.Gold),
        ColorSequenceKeypoint.new(1, PAL.Violet),
    }),
}, orbStroke)

-- ============================================================================
-- MAIN OBSIDIAN CHAMPION WINDOW
-- ============================================================================
local Main = mk("Frame", {
    Name = "ChampionMain",
    Size = UDim2.fromOffset(640, 440),
    Position = UDim2.new(0.5, -320, 0.5, -220),
    BackgroundColor3 = PAL.Obsidian,
    Visible = true,
}, ScreenGui)
corner(Main, 16)

local mainStroke = stroke(Main, PAL.Gold, 2, 0.05)
local mainBorderGrad = mk("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, PAL.Crimson),
        ColorSequenceKeypoint.new(0.35, PAL.Gold),
        ColorSequenceKeypoint.new(0.7, PAL.Violet),
        ColorSequenceKeypoint.new(1, PAL.Crimson),
    }),
}, mainStroke)

-- Clipped ambient nebula background
local BgClip = mk("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    ClipsDescendants = true,
    ZIndex = 0,
}, Main)
corner(BgClip, 16)
local blob1 = addAuraBlob(BgClip, 340, PAL.Crimson, UDim2.new(-0.12, 0, -0.2, 0), 0.12)
local blob2 = addAuraBlob(BgClip, 320, PAL.Violet,  UDim2.new(0.65, 0, 0.5, 0),   0.13)
local blob3 = addAuraBlob(BgClip, 240, PAL.Gold,    UDim2.new(0.3, 0, -0.25, 0),  0.09)

-- Header Bar
local Header = mk("Frame", {
    Size = UDim2.new(1, -16, 0, 54),
    Position = UDim2.fromOffset(8, 8),
    BackgroundColor3 = PAL.Obsidian2,
    BackgroundTransparency = 0.15,
    ZIndex = 2,
}, Main)
corner(Header, 12)
stroke(Header, PAL.Border, 1, 0.3)

local Emblem = mk("Frame", {
    Size = UDim2.fromOffset(36, 36),
    Position = UDim2.fromOffset(10, 9),
    BackgroundColor3 = PAL.Crimson,
    ZIndex = 3,
}, Header)
corner(Emblem, 10)
mk("UIGradient", { Color = ColorSequence.new(PAL.Crimson, PAL.Gold), Rotation = 45 }, Emblem)
mk("TextLabel", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Text = "NF",
    Font = Enum.Font.GothamBlack,
    TextSize = 15,
    TextColor3 = PAL.Obsidian,
    ZIndex = 4,
}, Emblem)

mk("TextLabel", {
    Size = UDim2.new(0, 260, 0, 20),
    Position = UDim2.fromOffset(56, 8),
    BackgroundTransparency = 1,
    Text = "NONGFINLAND  //  UBG CHAMPION",
    Font = Enum.Font.GothamBlack,
    TextSize = 14,
    TextColor3 = PAL.Text,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 3,
}, Header)

local HeaderSub = mk("TextLabel", {
    Size = UDim2.new(0, 320, 0, 16),
    Position = UDim2.fromOffset(56, 29),
    BackgroundTransparency = 1,
    Text = "Style: ...  ·  Cash: ...",
    Font = Enum.Font.GothamMedium,
    TextSize = 11,
    TextColor3 = PAL.Gold,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 3,
}, Header)

local MinBtn = mk("TextButton", {
    Size = UDim2.fromOffset(30, 30),
    Position = UDim2.new(1, -72, 0.5, -15),
    BackgroundColor3 = PAL.Glass,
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
    BackgroundColor3 = Color3.fromRGB(58, 22, 34),
    Text = "×",
    Font = Enum.Font.GothamBold,
    TextSize = 17,
    TextColor3 = PAL.Crimson,
    ZIndex = 3,
}, Header)
corner(CloseBtn, 8)
stroke(CloseBtn, PAL.Crimson, 1, 0.45)

-- Draggable helper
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
makeDraggable(FloatOrb, FloatOrb)
makeDraggable(MatchOverlay, MatchOverlay)

-- Body: Sidebar + Content Area
local Sidebar = mk("Frame", {
    Size = UDim2.new(0, 152, 1, -78),
    Position = UDim2.fromOffset(8, 70),
    BackgroundColor3 = PAL.Sidebar,
    BackgroundTransparency = 0.15,
    ZIndex = 2,
}, Main)
corner(Sidebar, 12)
stroke(Sidebar, PAL.Border, 1, 0.35)

local SideIndicator = mk("Frame", {
    Size = UDim2.fromOffset(4, 24),
    Position = UDim2.fromOffset(4, 16),
    BackgroundColor3 = PAL.Gold,
    ZIndex = 4,
}, Sidebar)
corner(SideIndicator, 2)

local SideList = mk("Frame", {
    Size = UDim2.new(1, -12, 1, -16),
    Position = UDim2.fromOffset(6, 8),
    BackgroundTransparency = 1,
    ZIndex = 3,
}, Sidebar)
mk("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, SideList)

local Content = mk("Frame", {
    Size = UDim2.new(1, -176, 1, -78),
    Position = UDim2.fromOffset(168, 70),
    BackgroundColor3 = PAL.Obsidian2,
    BackgroundTransparency = 0.2,
    ZIndex = 2,
}, Main)
corner(Content, 12)
stroke(Content, PAL.Border, 1, 0.35)

-- Toast Stack
local ToastHolder = mk("Frame", {
    Size = UDim2.fromOffset(270, 220),
    Position = UDim2.new(1, -284, 1, -234),
    BackgroundTransparency = 1,
}, ScreenGui)
mk("UIListLayout", {
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    Padding = UDim.new(0, 6),
}, ToastHolder)

pushToast = function(msg, kind)
    if not running then return end
    local col = (kind == "good" and PAL.Emerald) or (kind == "warn" and PAL.Gold) or PAL.Crimson
    local card = mk("Frame", {
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = PAL.Obsidian2,
        BackgroundTransparency = 0.08,
    }, ToastHolder)
    corner(card, 9)
    stroke(card, col, 1.2, 0.2)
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
-- TAB SYSTEM & CUSTOM CONTROLS
-- ============================================================================
local pages = {}
local navBtns = {}
local navOrder = {}

local function selectTab(name)
    for k, pg in pairs(pages) do
        pg.Visible = (k == name)
    end
    for idx, item in ipairs(navOrder) do
        local isSel = (item.name == name)
        local btn = item.btn
        tw(btn, 0.16, {
            BackgroundColor3 = isSel and PAL.GlassHover or PAL.Sidebar,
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
        ScrollBarImageColor3 = PAL.Crimson,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
        ZIndex = 3,
    }, Content)
    mk("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, page)
    mk("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) }, page)

    pages[name] = page
    navBtns[name] = btn
    table.insert(navOrder, { name = name, btn = btn })

    track(btn.MouseButton1Click:Connect(function() selectTab(name) end))
    return page
end

local function addSection(page, title)
    return mk("TextLabel", {
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Text = "◆  " .. title,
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
        BackgroundColor3 = PAL.Glass,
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
        BackgroundColor3 = defaultVal and PAL.Crimson or PAL.Track,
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
        tw(switch, 0.16, { BackgroundColor3 = state and PAL.Crimson or PAL.Track })
        tw(knob, 0.16, { Position = state and UDim2.fromOffset(27, 3) or UDim2.fromOffset(3, 3) })
        tw(st, 0.16, { Color = state and PAL.Crimson or PAL.Border, Transparency = state and 0.15 or 0.35 })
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
        BackgroundColor3 = PAL.Glass,
        ZIndex = 3,
    }, page)
    corner(card, 10)
    stroke(card, PAL.Border, 1, 0.35)

    mk("TextLabel", {
        Size = UDim2.new(0.48, 0, 1, 0),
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
        Size = UDim2.new(0.48, -14, 0, 26),
        Position = UDim2.new(0.52, 2, 0.5, -13),
        BackgroundColor3 = PAL.Obsidian2,
        Text = tostring(options[defaultIdx]),
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = PAL.Gold,
        ZIndex = 4,
    }, card)
    corner(btn, 7)
    stroke(btn, PAL.Gold, 1, 0.45)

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
        BackgroundColor3 = PAL.Glass,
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
        TextColor3 = PAL.Gold,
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

    local pct0 = math.clamp((defaultV - minV) / (maxV - minV), 0, 1)
    local fill = mk("Frame", {
        Size = UDim2.fromScale(pct0, 1),
        BackgroundColor3 = PAL.Crimson,
        ZIndex = 5,
    }, bar)
    corner(fill, 4)
    mk("UIGradient", { Color = ColorSequence.new(PAL.Crimson, PAL.Gold) }, fill)

    local sliding = false
    local function setFromX(absX)
        local rel = math.clamp((absX - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
        local raw = minV + rel * (maxV - minV)
        local stepped = math.floor((raw / stepV) + 0.5) * stepV
        stepped = math.clamp(stepped, minV, maxV)
        if stepV < 1 then
            stepped = math.floor(stepped * 100 + 0.5) / 100
        end
        local pct = (stepped - minV) / (maxV - minV)
        fill.Size = UDim2.fromScale(pct, 1)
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
        BackgroundColor3 = color or PAL.Crimson,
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
local tabCombat = createTab("Combat", "⚔", "COMBAT")
local tabVisual = createTab("Visual", "◎", "TELEMETRY")
local tabSpin   = createTab("Spin",   "✦", "STYLE SPIN")
local tabFarm   = createTab("Farm",   "★", "REWARDS")
local tabSet    = createTab("Set",    "⚙", "SETTINGS")

-- TAB 1: COMBAT
addSection(tabCombat, "PERFECT DODGE & DEFENSE")
addToggle(tabCombat, "Auto Perfect Dodge (PD ออโต้)", "จับสัญญาณทิศทางหมัดคู่ต่อสู้แล้วหลบตรงทิศทันที", Config.AutoPD, function(v)
    Config.AutoPD = v
    pushToast(v and "เปิด Auto Perfect Dodge แล้ว" or "ปิด Auto PD", v and "good" or "warn")
end)
addCycle(tabCombat, "จังหวะหลบ (Dodge Timing)", { "Perfect Window (แม่นยำ)", "Early Safe (หลบไว)" }, Config.DodgeTiming, function(i)
    Config.DodgeTiming = i
end)
addToggle(tabCombat, "Auto Block / Parry", "ยกการ์ดอัตโนมัติเมื่อคู่ต่อสู้ง้างหมัด (ทำงานเมื่อปิด Auto PD)", Config.AutoBlock, function(v)
    Config.AutoBlock = v
    if not v and LiveStats.isBlocking then
        LiveStats.isBlocking = false
        fireMobileEvent("SetBlock", false)
    end
end)
addSlider(tabCombat, "Block Energy ขั้นต่ำสำหรับ Auto Block", 5, 60, 5, Config.MinBlockEnergy, function(v)
    Config.MinBlockEnergy = v
end)

addSection(tabCombat, "OFFENSE & COUNTER")
addToggle(tabCombat, "Auto Counter Punish", "สวนหมัดทันทีเมื่ออีกฝั่งติด PD Stun หรือ Stun", Config.AutoCounter, function(v)
    Config.AutoCounter = v
end)
addCycle(tabCombat, "ท่าสวน (Counter Move)", { "Heavy (M2 แรง)", "Light Combo (M1)", "Ult -> Heavy" }, Config.CounterType, function(i)
    Config.CounterType = i
end)
addToggle(tabCombat, "Auto Combat (ต่อยคอมโบอัตโนมัติ)", "ออกหมัดอัตโนมัติเมื่ออยู่ในระยะคู่ต่อสู้", Config.AutoCombat, function(v)
    Config.AutoCombat = v
end)
addCycle(tabCombat, "รูปแบบคอมโบ", { "Light + Heavy Mix", "Light Spam", "Heavy + Feint" }, Config.AttackStyle, function(i)
    Config.AttackStyle = i
end)
addToggle(tabCombat, "Auto Ultimate (กดอัลติทันทีเมื่อเต็ม 100%)", nil, Config.AutoUlt, function(v)
    Config.AutoUlt = v
end)

addSection(tabCombat, "RING TARGETING")
addToggle(tabCombat, "Auto Lock-On (ล็อกเป้าคู่ต่อสู้อัตโนมัติ)", nil, Config.AutoLockOn, function(v)
    Config.AutoLockOn = v
end)
addToggle(tabCombat, "Auto Follow (เดินเข้าหาระยะชกอัตโนมัติ)", nil, Config.AutoFollow, function(v)
    Config.AutoFollow = v
end)
addSlider(tabCombat, "ระยะ Follow (Studs)", 4, 12, 0.5, Config.FollowDist, function(v)
    Config.FollowDist = v
end)

-- TAB 2: TELEMETRY & ESP
addSection(tabVisual, "LIVE OPPONENT & HUD")
local TelemetryCard = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 92),
    BackgroundColor3 = PAL.Glass,
    ZIndex = 3,
}, tabVisual)
corner(TelemetryCard, 10)
stroke(TelemetryCard, PAL.Gold, 1.2, 0.35)

local TeleOppLbl = mk("TextLabel", {
    Size = UDim2.new(1, -20, 0, 22),
    Position = UDim2.fromOffset(10, 6),
    BackgroundTransparency = 1,
    Text = "Opponent: None",
    Font = Enum.Font.GothamBlack,
    TextSize = 13,
    TextColor3 = PAL.Gold,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 4,
}, TelemetryCard)

local TeleDetailLbl = mk("TextLabel", {
    Size = UDim2.new(1, -20, 0, 56),
    Position = UDim2.fromOffset(10, 30),
    BackgroundTransparency = 1,
    Text = "HP: - | Stamina: - | Block: -\nStyle: - | Ult: -",
    Font = Enum.Font.GothamMedium,
    TextSize = 11,
    TextColor3 = PAL.Text,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    ZIndex = 4,
}, TelemetryCard)

addToggle(tabVisual, "Floating Match HUD (แถบสถานะบนจอ)", nil, Config.MatchHUD, function(v)
    Config.MatchHUD = v
    MatchOverlay.Visible = v
end)
addToggle(tabVisual, "Opponent Highlight ESP (กรอบเรืองแสงคู่ต่อสู้)", nil, Config.OpponentESP, function(v)
    Config.OpponentESP = v
    updateESP()
end)

-- TAB 3: STYLE & SPIN
addSection(tabSpin, "AUTO STYLE SPINNER")
addCycle(tabSpin, "สไตล์เป้าหมาย (Target Style)", TARGET_STYLES, Config.TargetStyleIdx, function(i)
    Config.TargetStyleIdx = i
end)
addCycle(tabSpin, "ประเภทการหมุน", { "Normal Spin (TrySpin)", "Lucky Spin (TryLuckySpin)" }, Config.SpinMode, function(i)
    Config.SpinMode = i
end)
addSlider(tabSpin, "ความเร็วในการหมุน (วินาที)", 0.2, 1.5, 0.05, Config.SpinDelay, function(v)
    Config.SpinDelay = v
end)
addToggle(tabSpin, "Auto Spin (หมุนจนกว่าจะได้สไตล์เป้าหมาย)", "จะหยุดอัตโนมัติทันทีเมื่อสุ่มได้สไตล์ที่เลือก", Config.AutoSpin, function(v)
    Config.AutoSpin = v
    if v then pushToast("เริ่ม Auto Spin หา " .. TARGET_STYLES[Config.TargetStyleIdx], "warn") end
end)
addButton(tabSpin, "หมุน 1 ครั้งทันที (Normal Spin)", PAL.Violet, function()
    fireBridge("TrySpin")
    LiveStats.spinsDone = LiveStats.spinsDone + 1
end)
addButton(tabSpin, "หมุน Lucky Spin 1 ครั้ง", PAL.Gold, function()
    fireBridge("TryLuckySpin")
    LiveStats.spinsDone = LiveStats.spinsDone + 1
end)

-- TAB 4: REWARDS & UTILITIES
addSection(tabFarm, "AUTO REWARDS")
addToggle(tabFarm, "Auto Claim Daily (รับรางวัลรายวันอัตโนมัติ)", nil, Config.AutoClaimDaily, function(v)
    Config.AutoClaimDaily = v
end)
addToggle(tabFarm, "Auto Claim Quests (รับรางวัลเควสทั้งหมด)", nil, Config.AutoClaimQuests, function(v)
    Config.AutoClaimQuests = v
end)
addButton(tabFarm, "กดรับ Daily + Quests ตอนนี้ทันที", PAL.Emerald, function()
    fireBridge("ClaimDaily", false)
    fireBridge("RequestQuestData")
    fireBridge("QuestAction", { Action = "ClaimAllRewards" })
    pushToast("ส่งคำขอรับรางวัล Daily & Quests แล้ว!", "good")
end)

addSection(tabFarm, "PROTECTION & MOVEMENT")
addToggle(tabFarm, "Anti-AFK (กันโดนเตะเมื่อยืนเฉย)", nil, Config.AntiAFK, function(v)
    Config.AntiAFK = v
end)
addSlider(tabFarm, "WalkSpeed (ความเร็วเดิน)", 16, 60, 2, Config.WalkSpeed, function(v)
    Config.WalkSpeed = v
end)
addSlider(tabFarm, "JumpPower (แรงกระโดด)", 50, 120, 5, Config.JumpPower, function(v)
    Config.JumpPower = v
end)

-- TAB 5: SETTINGS
addSection(tabSet, "HUB & TELEPORT")
addToggle(tabSet, "Auto Run ตอนรีจอยน์แมพนี้ (ล็อกเฉพาะ UBG)", nil, Config.AutoRun, function(v)
    applyAutoRun(v)
    pushToast(v and "เปิด Auto Run เฉพาะแมพนี้แล้ว" or "ปิด Auto Run แล้ว", "good")
end)

local KeybindBtn = addButton(tabSet, "ปุ่มเปิด/ปิดเมนู: RightShift (คลิกเพื่อเปลี่ยน)", PAL.GlassHover, function()
    LiveStats.listeningKey = true
    pushToast("กดปุ่มบนคีย์บอร์ดที่ต้องการตั้ง...", "warn")
end)

addButton(tabSet, "ปิดสคริปต์ทั้งหมด (Unload Hub)", Color3.fromRGB(160, 32, 54), function()
    if getgenv().NongfinlandUBGCleanup then
        getgenv().NongfinlandUBGCleanup()
    end
end)

-- ============================================================================
-- LIVE UI ANIMATION & TELEMETRY REFRESH
-- ============================================================================
local function toggleMain()
    Main.Visible = not Main.Visible
end

track(FloatOrb.MouseButton1Click:Connect(toggleMain))
track(MinBtn.MouseButton1Click:Connect(toggleMain))
track(CloseBtn.MouseButton1Click:Connect(function()
    if getgenv().NongfinlandUBGCleanup then
        getgenv().NongfinlandUBGCleanup()
    end
end))

track(UserInputService.InputBegan:Connect(function(inp, gp)
    if LiveStats.listeningKey and inp.UserInputType == Enum.UserInputType.Keyboard and inp.KeyCode ~= Enum.KeyCode.Unknown then
        LiveStats.listeningKey = false
        Config.ToggleKey = inp.KeyCode
        KeybindBtn.Text = "ปุ่มเปิด/ปิดเมนู: " .. inp.KeyCode.Name .. " (คลิกเพื่อเปลี่ยน)"
        pushToast("ตั้งปุ่มเมนูเป็น " .. inp.KeyCode.Name, "good")
        return
    end
    if gp then return end
    if inp.KeyCode == Config.ToggleKey then
        toggleMain()
    end
end))

-- Smooth rotating border gradient + aura breathing + telemetry tick
local rotAngle = 0
track(RunService.RenderStepped:Connect(function(dt)
    if not running then return end
    rotAngle = (rotAngle + dt * 55) % 360
    mainBorderGrad.Rotation = rotAngle
    orbGrad.Rotation = (rotAngle * 1.4) % 360
    hudGrad.Rotation = rotAngle
end))

task.spawn(function()
    while running do
        local cd, pd, _ = getMyStates()
        local myStyle = getVal(pd, "Style", "...")
        local myCash  = getVal(pd, "Cash", 0)
        HeaderSub.Text = string.format("Style: %s  ·  Cash: %s  ·  PD: %d", tostring(myStyle), tostring(myCash), LiveStats.pdCount)

        local opp = getOpponentChar()
        updateESP()
        if opp and opp.Parent then
            local oppState = getStatesFolder(opp.Name)
            local ocd = oppState and oppState:FindFirstChild("CharacterData")
            local opd = oppState and oppState:FindFirstChild("PlayerData")
            local oStyle = getVal(opd, "Style", "?")
            local oHP    = math.floor(getVal(ocd, "Health", 100) + 0.5)
            local oStam  = math.floor(getVal(ocd, "Stamina", 100) + 0.5)
            local oBlk   = math.floor(getVal(ocd, "BlockEnergy", 100) + 0.5)
            local oUlt   = math.floor(getVal(ocd, "UltimateEnergy", 0) + 0.5)

            HudOppName.Text = "OPPONENT: " .. opp.Name .. " [" .. tostring(oStyle) .. "]"
            HudStatsLbl.Text = string.format("HP: %d  |  Stam: %d  |  Block: %d  |  Ult: %d%%", oHP, oStam, oBlk, oUlt)
            HudBarFill.Size = UDim2.fromScale(math.clamp(oHP / 100, 0, 1), 1)
            HudActionLbl.Text = string.format("Action: %s  |  PD: %d  |  Counters: %d", LiveStats.lastAction, LiveStats.pdCount, LiveStats.counterCount)

            TeleOppLbl.Text = "Opponent: " .. opp.Name
            TeleDetailLbl.Text = string.format(
                "Style: %s  |  Ult: %d%%\nHP: %d  |  Stamina: %d  |  Block: %d\nPDs: %d  |  Counters: %d  |  Spins: %d",
                tostring(oStyle), oUlt, oHP, oStam, oBlk, LiveStats.pdCount, LiveStats.counterCount, LiveStats.spinsDone
            )
        else
            HudOppName.Text = "OPPONENT: WAITING FOR MATCH..."
            HudStatsLbl.Text = string.format("Your Style: %s  |  PD: %d  |  Counters: %d", tostring(myStyle), LiveStats.pdCount, LiveStats.counterCount)
            HudBarFill.Size = UDim2.fromScale(1, 1)
            HudActionLbl.Text = "Action: " .. LiveStats.lastAction

            TeleOppLbl.Text = "Opponent: None (Standby)"
            TeleDetailLbl.Text = string.format(
                "Your Style: %s  |  Cash: %s\nPDs: %d  |  Counters: %d  |  Spins: %d",
                tostring(myStyle), tostring(myCash), LiveStats.pdCount, LiveStats.counterCount, LiveStats.spinsDone
            )
        end
        task.wait(0.15)
    end
end)

getgenv().NongfinlandUBGCleanup = function()
    running = false
    clearCharAttrConns()
    if LiveStats.isBlocking then
        fireMobileEvent("SetBlock", false)
    end
    if espHighlight then
        pcall(function() espHighlight:Destroy() end)
        espHighlight = nil
    end
    for _, c in ipairs(conns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(conns)
    if ScreenGui then
        pcall(function() ScreenGui:Destroy() end)
    end
    getgenv().NongfinlandUBGCleanup = nil
end

selectTab("Combat")
pushToast("Nongfinland · UBG Champion โหลดสำเร็จ! (RightShift)", "good")
