--[[
    NONGFINLAND HUB  //  AURORA OS v3.5 (macOS Edition)
    Game   : [UPD3] Anime Pixel Legends  (PlaceId: 127888232241302 / GameId: 10774764208)
    Design : macOS traffic lights (Hide to Avatar Orb / Fold Window / Zoom), Profile Card,
             Search, TH/EN live toggle, Aurora animated border & glow, Valen-style 2-column cards.
    Remotes: 100% verified from UPD3_Anime_Pixel_Legends_20261209_193824.lua dump.
             Note: Damage, gems, and RNG rolls are server-authoritative; this hub automates
             real game remotes, client clock pacing, and frame-perfect dungeon inputs.
]]

local function main()
    local Svc = {
        Players = game:GetService("Players"),
        RS      = game:GetService("ReplicatedStorage"),
        Run     = game:GetService("RunService"),
        Tween   = game:GetService("TweenService"),
        UIS     = game:GetService("UserInputService"),
        Http    = game:GetService("HttpService"),
        VU      = game:GetService("VirtualUser"),
        VIM     = nil,
    }
    pcall(function() Svc.VIM = game:GetService("VirtualInputManager") end)

    local LP = Svc.Players.LocalPlayer
    while not LP do task.wait() LP = Svc.Players.LocalPlayer end

    local GENV = (type(getgenv) == "function" and getgenv()) or _G
    for _, key in ipairs({"NF_APL", "NongFinlandHub_APL"}) do
        if type(GENV[key]) == "table" and type(GENV[key].Cleanup) == "function" then
            pcall(GENV[key].Cleanup)
        end
    end

    local Env = {Alive = true, Conns = {}, Dirty = false, Busy = {}, Timers = {}, ToastSeen = {}, Ord = 0}
    local function track(c) if c then Env.Conns[#Env.Conns + 1] = c end return c end
    local function due(k, s)
        local n = os.clock()
        if (Env.Timers[k] or 0) <= n then Env.Timers[k] = n + s return true end
        return false
    end
    local function guard(name, fn)
        if Env.Busy[name] then return end
        Env.Busy[name] = true
        local ok, e = pcall(fn)
        Env.Busy[name] = false
        if not ok then warn("[NF APL] " .. name .. ": " .. tostring(e)) end
    end

    -------------------------------------------------------------------------
    -- 1. CONFIG & PERSISTENCE
    -------------------------------------------------------------------------
    local Cfg = {
        Lang = "th", Accent = "violet", GlowFX = true, Scale = 100, ToggleKey = "RightShift", AutoSave = true,
        -- Battle & Overdrive
        AutoBattle = true, Speed = 3, FocusBoss = false, TargetMode = "boss",
        AutoSpecial = false, AutoGear = false, Revive = "off", SecretMode = "off",
        PauseInf = false, InfReset = false, ResetWave = 50,
        Overdrive = false, OverMult = 5,
        NatStory = false, NatRaid = false, NatRush = false,
        SkipSummonAnim = false, HideSummon = false, CrestSkip = false,
        -- Priority Scheduler & Team Per Mode
        Scheduler = false,
        Priority = {"raid", "guildboss", "rush", "erush", "worldboss", "dungeon", "story"},
        PrioOn = {raid = true, guildboss = true, rush = true, erush = true, worldboss = true, dungeon = false, story = true},
        TeamInf = "current", TeamStory = "current", TeamRaid = "current",
        TeamGuildBoss = "current", TeamRush = "current", TeamErush = "current",
        -- Modes
        StoryCh = 1, StoryDiff = 1, StoryNext = true, AutoStory = false,
        RaidBoss = "raid_gun", RaidDiff = 1, AutoRaid = false,
        AutoGuildBoss = false, RushId = "bijuu", AutoRush = false, ErushKey = "er_puck", AutoErush = false,
        -- Dungeon, Arena & World
        PerfectMini = true, DungeonBot = false, BoonPrio = "rare",
        ArenaBot = false, WorldBoss = false, OpenBags = false, WorldFight = false,
        -- Summon
        Banner = "goldenage", Tier = "normal", RollN = 10, AutoRoll = false, StopRar = 0, AutoFree = false,
        -- Heroes & Gear
        AutoDupes = false, AutoEvolve = false, AutoSkill = false, AutoScroll = false, AutoBestTeam = false,
        AutoBestGear = false, AutoUpGear = false, AutoSalvage = false, SalvageMax = 2,
        -- Pets, Food & Crest
        AutoHatch = false, EggKind = "hatch", HatchN = 10, AutoExtras = false, AutoRamen = false, RamenMeal = "",
        AutoCrest = false, CrestMin = 3, CrestHero = "leader",
        -- Rewards, Guild, Shop & Auction
        AutoClaim = false, AutoMissions = false, AutoTavern = false,
        AutoGuildDaily = false, AutoTokenShop = false, AutoAuctionMail = false,
        -- Misc
        AntiAfk = true, FpsBoost = false, WalkOn = false, Walk = 24,
    }

    local function deepCopy(t)
        if type(t) ~= "table" then return t end
        local o = {}
        for k, v in pairs(t) do o[k] = deepCopy(v) end
        return o
    end
    local DEFAULTS = deepCopy(Cfg)
    local CFG_DIR = "NongFinlandHub"
    local CFG_PATH = CFG_DIR .. "/APL_v35_" .. tostring(LP.UserId) .. ".json"
    local function canFS()
        return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
    end
    local function markDirty() Env.Dirty = true end

    local function validatePriority()
        local need = {raid = true, guildboss = true, rush = true, erush = true, worldboss = true, dungeon = true, story = true}
        local seen, ok = {}, type(Cfg.Priority) == "table" and #Cfg.Priority == 7
        if ok then
            for _, m in ipairs(Cfg.Priority) do
                if not need[m] or seen[m] then ok = false break end
                seen[m] = true
            end
        end
        if not ok then Cfg.Priority = deepCopy(DEFAULTS.Priority) end
        if type(Cfg.PrioOn) ~= "table" then Cfg.PrioOn = deepCopy(DEFAULTS.PrioOn) end
        for m in pairs(need) do
            if type(Cfg.PrioOn[m]) ~= "boolean" then Cfg.PrioOn[m] = DEFAULTS.PrioOn[m] end
        end
    end

    local function saveCfg()
        if not canFS() then return false end
        local ok = pcall(function()
            if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(CFG_DIR) then
                makefolder(CFG_DIR)
            end
            writefile(CFG_PATH, Svc.Http:JSONEncode(Cfg))
        end)
        Env.Dirty = false
        return ok
    end

    local function loadCfg()
        if not canFS() then return false end
        local ok, dec = pcall(function()
            if not isfile(CFG_PATH) then return nil end
            return Svc.Http:JSONDecode(readfile(CFG_PATH))
        end)
        if ok and type(dec) == "table" then
            for k, v in pairs(dec) do
                if DEFAULTS[k] ~= nil and type(v) == type(DEFAULTS[k]) then Cfg[k] = v end
            end
            validatePriority()
            return true
        end
        return false
    end
    loadCfg()
    validatePriority()

    local Rt = {
        InMode = nil, ModeSince = 0, ModeLabel = "INFINITE", ModeFail = {},
        Wave = 0, ServerSpeed = nil, DgTurn = nil, Hook = "LOADING",
        Start = os.clock(), LastRv = 0, ArenaPause = 0,
        Pulls = 0, BestHit = "-", Collapsed = false, Zoomed = false, Hidden = false, WaitKey = false,
        GuiGems = nil, GuiPaid = nil, GuiScanAt = 0,
    }

    -------------------------------------------------------------------------
    -- 2. BILINGUAL SYSTEM (TH / EN)
    -------------------------------------------------------------------------
    local Lang = {cur = (Cfg.Lang == "en") and "en" or "th", binds = {}}
    local function L(en, th) return {en = en, th = th or en} end
    local function tx(v)
        if type(v) == "table" then return v[Lang.cur] or v.en or "" end
        return v == nil and "" or tostring(v)
    end
    local function bindT(obj, val, prop)
        prop = prop or "Text"
        pcall(function() obj[prop] = tx(val) end)
        if type(val) == "table" then Lang.binds[#Lang.binds + 1] = {obj, prop, val} end
    end

    -------------------------------------------------------------------------
    -- 3. GAME LINK (NON-BLOCKING REMOTES + LIVE getgc TABLES)
    -------------------------------------------------------------------------
    local G = {
        Remotes = nil, Clock = nil, UI = nil, Field = nil, Data = nil, Cached = nil,
        OrigClockSet = nil, DesignSpeed = 1,
        Defs = nil, Meta = nil, Equip = nil, Story = nil, Raid = nil, BossRush = nil,
        ElemRush = nil, Crests = nil, SkillTree = nil, Ramen = nil, Pets = nil, TokenShop = nil,
    }

    local function req(parent, name)
        if not parent then return nil end
        local m = parent:FindFirstChild(name)
        if not (m and m:IsA("ModuleScript")) then return nil end
        local ok, r = pcall(require, m)
        return (ok and type(r) == "table") and r or nil
    end

    local function remote(name, cls)
        local f = G.Remotes
        if not (f and f.Parent) then
            f = Svc.RS:FindFirstChild("Remotes")
            G.Remotes = f
        end
        if not f then return nil end
        local r = f:FindFirstChild(name)
        return (r and r.ClassName == cls) and r or nil
    end
    local function fire(name, ...)
        local r = remote(name, "RemoteEvent")
        if r then return pcall(r.FireServer, r, ...) end
        return false
    end
    local function invoke(name, ...)
        local r = remote(name, "RemoteFunction")
        if r then return pcall(r.InvokeServer, r, ...) end
        return false, nil
    end
    local function okRes(ok, res)
        return ok == true and (type(res) ~= "table" or res.ok ~= false)
    end

    local function data()
        if G.UI and type(G.UI.data) == "function" then
            local ok, d = pcall(G.UI.data)
            if ok and type(d) == "table" and (d.gems ~= nil or d.owned ~= nil) then
                G.Cached = d
                return d
            end
        end
        if type(G.Data) == "table" and (G.Data.gems ~= nil or G.Data.owned ~= nil) then return G.Data end
        return G.Cached
    end

    local function readGuiGems()
        local now = os.clock()
        if now - Rt.GuiScanAt < 1.5 and Rt.GuiGems then return Rt.GuiGems, Rt.GuiPaid end
        Rt.GuiScanAt = now
        local pg = LP:FindFirstChild("PlayerGui")
        if not pg then return nil, nil end
        local bg = pg:FindFirstChild("BlueGems", true)
        local pm = pg:FindFirstChild("PaidGems", true)
        local gl = bg and bg:FindFirstChildOfClass("TextLabel")
        local pl = pm and pm:FindFirstChildOfClass("TextLabel")
        if gl then Rt.GuiGems = gl.Text end
        if pl then Rt.GuiPaid = pl.Text end
        return Rt.GuiGems, Rt.GuiPaid
    end

    local function applyClock()
        local C = G.Clock
        if not C then return end
        pcall(function()
            if Cfg.Overdrive then
                C.set = function(a1)
                    C.speed = tonumber(a1) or C.speed or 1
                    local m = Cfg.Overdrive and math.clamp(tonumber(Cfg.OverMult) or 1, 1, 25) or 1
                    C.k = m / G.DesignSpeed
                end
                C.k = math.clamp(tonumber(Cfg.OverMult) or 1, 1, 25) / G.DesignSpeed
            elseif type(G.OrigClockSet) == "function" then
                C.set = G.OrigClockSet
                G.OrigClockSet(C.speed or Rt.ServerSpeed or 1)
            else
                C.k = (tonumber(C.speed) or 1) / G.DesignSpeed
            end
        end)
    end

    -------------------------------------------------------------------------
    -- 4. THEME, FONTS & HELPERS (ALL PACKED IN TH / UI TABLES)
    -------------------------------------------------------------------------
    local TH = {
        Accents = {
            violet  = Color3.fromRGB(158, 92, 250),
            cyan    = Color3.fromRGB(34, 211, 238),
            pink    = Color3.fromRGB(236, 72, 153),
            gold    = Color3.fromRGB(245, 184, 46),
            emerald = Color3.fromRGB(16, 185, 129),
            crimson = Color3.fromRGB(244, 63, 94),
        },
        Bg = Color3.fromRGB(14, 14, 18), Side = Color3.fromRGB(17, 17, 22), Panel = Color3.fromRGB(23, 23, 29),
        Row = Color3.fromRGB(32, 32, 39), Hover = Color3.fromRGB(40, 40, 49), Sel = Color3.fromRGB(58, 58, 68),
        Off = Color3.fromRGB(52, 52, 60), Pop = Color3.fromRGB(28, 28, 35), Stroke = Color3.fromRGB(43, 43, 53),
        Text = Color3.fromRGB(240, 240, 246), Sub = Color3.fromRGB(154, 154, 168), Dim = Color3.fromRGB(102, 102, 116),
        Green = Color3.fromRGB(52, 199, 89), Red = Color3.fromRGB(255, 95, 87), Yellow = Color3.fromRGB(254, 188, 46),
        MacGreen = Color3.fromRGB(40, 200, 64),
        Accent = nil,
        FontOK = pcall(function() return Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold) end),
        WReg = Enum.FontWeight.Regular, WMed = Enum.FontWeight.Medium, WSemi = Enum.FontWeight.SemiBold, WBold = Enum.FontWeight.Bold,
        XL = Enum.TextXAlignment.Left, XC = Enum.TextXAlignment.Center, XR = Enum.TextXAlignment.Right,
        AY = Enum.AutomaticSize.Y, AX = Enum.AutomaticSize.X,
    }
    TH.Accent = TH.Accents[Cfg.Accent] or TH.Accents.violet

    local function lighten(c, a) return c:Lerp(Color3.new(1, 1, 1), a or 0.25) end
    local function F(w)
        if TH.FontOK then return Font.new("rbxasset://fonts/families/BuilderSans.json", w or TH.WMed) end
        return Font.fromEnum(Enum.Font.GothamMedium)
    end
    local function new(cls, props, parent)
        local o = Instance.new(cls)
        if o:IsA("GuiObject") then
            Env.Ord = Env.Ord + 1
            o.LayoutOrder = Env.Ord
            o.BorderSizePixel = 0
        end
        if props then for k, v in pairs(props) do o[k] = v end end
        if parent then o.Parent = parent end
        return o
    end
    local function corner(o, r) return new("UICorner", {CornerRadius = UDim.new(0, r or 8)}, o) end
    local function stroke(o, c, th, tr)
        return new("UIStroke", {Color = c or TH.Stroke, Thickness = th or 1, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
    end
    local function pad(o, t, b, l, r)
        return new("UIPadding", {PaddingTop = UDim.new(0, t or 0), PaddingBottom = UDim.new(0, b or 0), PaddingLeft = UDim.new(0, l or 0), PaddingRight = UDim.new(0, r or 0)}, o)
    end
    local function vlist(o, gap)
        return new("UIListLayout", {Padding = UDim.new(0, gap or 0), SortOrder = Enum.SortOrder.LayoutOrder}, o)
    end
    local function hlist(o, gap, ha, va)
        return new("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, gap or 0), SortOrder = Enum.SortOrder.LayoutOrder,
            HorizontalAlignment = ha or Enum.HorizontalAlignment.Left, VerticalAlignment = va or Enum.VerticalAlignment.Center,
        }, o)
    end
    local function tw(o, t, p, style)
        local ok, twObj = pcall(function()
            return Svc.Tween:Create(o, TweenInfo.new(t or 0.18, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), p)
        end)
        if ok and twObj then twObj:Play() return twObj end
    end
    local function Txt(parent, val, size, w, color, props)
        local o = new("TextLabel", {
            BackgroundTransparency = 1, FontFace = F(w), TextSize = size or 13, TextColor3 = color or TH.Text,
            TextXAlignment = TH.XL, Size = UDim2.new(1, 0, 0, (size or 13) + 6), TextTruncate = Enum.TextTruncate.AtEnd,
        }, parent)
        if props then for k, v in pairs(props) do o[k] = v end end
        bindT(o, val)
        return o
    end

    local UI = {
        AccentBinds = {}, Refreshers = {}, Live = {}, Pages = {}, PageOrder = {}, CurPage = nil,
        Base = {W = 860, H = 580},
        Avatar = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LP.UserId) .. "&w=150&h=150",
        IsPremium = false,
    }
    pcall(function() UI.IsPremium = LP.MembershipType == Enum.MembershipType.Premium end)

    local function paintAccent(b)
        pcall(function()
            if b[3] == "prism" then
                b[1][b[2]] = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, TH.Accent),
                    ColorSequenceKeypoint.new(0.45, lighten(TH.Accent, 0.35)),
                    ColorSequenceKeypoint.new(0.75, Color3.fromRGB(34, 211, 238)),
                    ColorSequenceKeypoint.new(1, TH.Accent),
                })
            elseif b[3] == "seq" then
                b[1][b[2]] = ColorSequence.new(TH.Accent, lighten(TH.Accent, 0.38))
            else
                b[1][b[2]] = TH.Accent
            end
        end)
    end
    local function bindA(obj, prop, mode)
        local b = {obj, prop, mode}
        UI.AccentBinds[#UI.AccentBinds + 1] = b
        paintAccent(b)
    end
    local function runRefreshers()
        for _, f in ipairs(UI.Refreshers) do pcall(f, true) end
    end
    local function applyAccent(name)
        TH.Accent = TH.Accents[name] or TH.Accent
        for _, b in ipairs(UI.AccentBinds) do paintAccent(b) end
        runRefreshers()
    end
    local function applyLang()
        for _, b in ipairs(Lang.binds) do pcall(function() b[1][b[2]] = tx(b[3]) end) end
        runRefreshers()
    end

    -------------------------------------------------------------------------
    -- 5. SCREEN, AURORA WINDOW SHELL, TOASTS & OVERLAY
    -------------------------------------------------------------------------
    local function buildShell()
        local parentGui = nil
        if type(gethui) == "function" then pcall(function() parentGui = gethui() end) end
        if typeof(parentGui) ~= "Instance" then pcall(function() parentGui = game:GetService("CoreGui") end) end
        local sg = new("ScreenGui", {
            Name = "NF_AuroraOS_APL", ResetOnSpawn = false, IgnoreGuiInset = true,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 9999,
        })
        if type(syn) == "table" and type(syn.protect_gui) == "function" then pcall(syn.protect_gui, sg) end
        if not pcall(function() sg.Parent = parentGui end) or not sg.Parent then
            sg.Parent = LP:WaitForChild("PlayerGui")
        end
        UI.SG = sg

        -- Toast stack
        local th = new("Frame", {
            BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -18),
            Size = UDim2.fromOffset(325, 420), ZIndex = 200,
        }, sg)
        local tl = vlist(th, 8)
        tl.VerticalAlignment = Enum.VerticalAlignment.Bottom
        UI.ToastHost = th

        -- Main Window Holder + Aurora Ambient Aura + Rotating Rim
        local holder = new("Frame", {
            Name = "AuroraHolder", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(UI.Base.W, UI.Base.H), ZIndex = 10,
        }, sg)
        UI.Holder = holder
        UI.HScale = new("UIScale", {Scale = 1}, holder)

        local glow2 = new("Frame", {BackgroundTransparency = 0.96, Size = UDim2.new(1, 66, 1, 66), Position = UDim2.fromOffset(-33, -33), ZIndex = 10}, holder)
        corner(glow2, 36)
        bindA(glow2, "BackgroundColor3")
        UI.Glow2 = glow2

        local glow = new("Frame", {BackgroundTransparency = 0.89, Size = UDim2.new(1, 24, 1, 24), Position = UDim2.fromOffset(-12, -12), ZIndex = 11}, holder)
        corner(glow, 22)
        bindA(glow, "BackgroundColor3")
        UI.Glow = glow

        local win = new("Frame", {BackgroundColor3 = TH.Bg, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 12}, holder)
        corner(win, 15)
        local rim = stroke(win, Color3.new(1, 1, 1), 1.4, 0.45)
        UI.RimGrad = new("UIGradient", {Rotation = 0}, rim)
        bindA(UI.RimGrad, "Color", "prism")
        UI.Win = win

        -- Subtle top aurora wash inside window
        local wash = new("Frame", {BackgroundTransparency = 0.93, Size = UDim2.new(1, 0, 0, 120), ZIndex = 12}, win)
        bindA(wash, "BackgroundColor3")
        new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})}, wash)
        UI.Wash = wash

        -- Overlay for dropdowns / profile popup
        local ov = new("Frame", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 100}, win)
        local ct = new("TextButton", {BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 100, AutoButtonColor = false}, ov)
        UI.Overlay, UI.Catcher = ov, ct
    end
    buildShell()

    local function notify(title, msg, kind)
        if not Env.Alive then return end
        local key = tx(title) .. "|" .. tx(msg)
        local now = os.clock()
        if Env.ToastSeen[key] and now - Env.ToastSeen[key] < 1.5 then return end
        Env.ToastSeen[key] = now
        local col = (kind == "ok" and TH.Green) or (kind == "err" and TH.Red) or (kind == "warn" and TH.Yellow) or TH.Accent
        local slot = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 60), ZIndex = 200}, UI.ToastHost)
        local card = new("Frame", {BackgroundColor3 = TH.Panel, Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(360, 0), ZIndex = 201}, slot)
        corner(card, 12)
        stroke(card, col, 1, 0.55)
        local dot = new("Frame", {BackgroundColor3 = col, Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(14, 15), ZIndex = 202}, card)
        corner(dot, 4)
        Txt(card, tx(title), 13, TH.WBold, TH.Text, {Position = UDim2.fromOffset(30, 8), Size = UDim2.new(1, -40, 0, 18), ZIndex = 202})
        Txt(card, tx(msg), 12, TH.WReg, TH.Sub, {Position = UDim2.fromOffset(30, 27), Size = UDim2.new(1, -40, 0, 26), TextWrapped = true, ZIndex = 202})
        tw(card, 0.34, {Position = UDim2.fromOffset(0, 0)}, Enum.EasingStyle.Back)
        task.delay(3.4, function()
            if card.Parent then
                tw(card, 0.28, {Position = UDim2.fromOffset(360, 0)})
                task.wait(0.3)
                if slot.Parent then slot:Destroy() end
            end
        end)
    end

    local function fitScale()
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
        local fit = math.min((vp.X - 28) / UI.Base.W, (vp.Y - 28) / UI.Base.H)
        UI.HScale.Scale = math.clamp(math.min(fit, (tonumber(Cfg.Scale) or 100) / 100), 0.44, 1.3)
    end
    fitScale()
    if workspace.CurrentCamera then
        track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitScale))
    end

    local function closePopups()
        for _, c in ipairs(UI.Overlay:GetChildren()) do
            if c ~= UI.Catcher then c:Destroy() end
        end
        UI.Overlay.Visible = false
    end
    track(UI.Catcher.MouseButton1Click:Connect(closePopups))

    local function relPos(obj)
        local s = UI.HScale.Scale
        return (obj.AbsolutePosition - UI.Win.AbsolutePosition) / s, obj.AbsoluteSize / s
    end

    -------------------------------------------------------------------------
    -- 6. TITLE BAR, SIDEBAR & CONTENT CONTAINERS
    -------------------------------------------------------------------------
    local function buildChrome()
        local tb = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 58), ZIndex = 20}, UI.Win)
        new("Frame", {BackgroundColor3 = TH.Stroke, Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromOffset(0, 58), ZIndex = 20}, UI.Win)
        UI.TitleBar = tb

        -- macOS Traffic Lights
        local lights = new("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 22), Size = UDim2.fromOffset(62, 14), ZIndex = 21}, tb)
        UI.Lights, UI.LightGlyphs = lights, {}
        track(lights.MouseEnter:Connect(function() for _, g in ipairs(UI.LightGlyphs) do tw(g, 0.12, {TextTransparency = 0.05}) end end))
        track(lights.MouseLeave:Connect(function() for _, g in ipairs(UI.LightGlyphs) do tw(g, 0.12, {TextTransparency = 1}) end end))

        -- Glowing NF Prism Emblem
        local logo = new("Frame", {Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(88, 11), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 21}, tb)
        corner(logo, 10)
        UI.LogoGrad = new("UIGradient", {Rotation = 45}, logo)
        bindA(UI.LogoGrad, "Color", "prism")
        stroke(logo, Color3.new(1, 1, 1), 1, 0.78)
        Txt(logo, "NF", 15, TH.WBold, Color3.new(1, 1, 1), {Size = UDim2.fromScale(1, 1), TextXAlignment = TH.XC, ZIndex = 22})

        Txt(tb, "NONGFINLAND HUB", 16, TH.WBold, TH.Text, {Position = UDim2.fromOffset(134, 10), Size = UDim2.fromOffset(200, 20), ZIndex = 21})
        local crumb = new("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(134, 31), Size = UDim2.fromOffset(250, 16), ZIndex = 21}, tb)
        hlist(crumb, 5)
        Txt(crumb, "Anime Pixel Legends  /", 12, TH.WMed, TH.Sub, {AutomaticSize = TH.AX, Size = UDim2.fromOffset(0, 16), TextTruncate = Enum.TextTruncate.None, ZIndex = 21})
        UI.CrumbB = Txt(crumb, "", 12, TH.WBold, TH.Text, {AutomaticSize = TH.AX, Size = UDim2.fromOffset(0, 16), TextTruncate = Enum.TextTruncate.None, ZIndex = 21})

        -- Search button + expandable box
        local sb = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = TH.Row, BackgroundTransparency = 1, Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(382, 14), ZIndex = 21}, tb)
        corner(sb, 8)
        Txt(sb, "🔍", 14, TH.WMed, TH.Sub, {Size = UDim2.fromScale(1, 1), TextXAlignment = TH.XC, TextTransparency = 0.2, ZIndex = 22})
        local sbox = new("TextBox", {
            BackgroundColor3 = TH.Row, Size = UDim2.fromOffset(0, 30), Position = UDim2.fromOffset(416, 14), Text = "",
            FontFace = F(TH.WMed), TextSize = 13, TextColor3 = TH.Text, PlaceholderColor3 = TH.Dim, ClearTextOnFocus = false,
            TextXAlignment = TH.XL, Visible = false, ZIndex = 21, ClipsDescendants = true,
        }, tb)
        corner(sbox, 8)
        pad(sbox, 0, 0, 10, 10)
        bindT(sbox, L("Search features...", "ค้นหาฟีเจอร์..."), "PlaceholderText")
        UI.SearchBtn, UI.SearchBox = sb, sbox

        -- Right cluster: TH/EN toggle + Profile pill
        local rb = new("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0, 310, 1, 0), ZIndex = 21}, tb)
        hlist(rb, 10, Enum.HorizontalAlignment.Right)

        local lseg = new("Frame", {BackgroundColor3 = TH.Row, Size = UDim2.fromOffset(76, 26), ZIndex = 21}, rb)
        corner(lseg, 8)
        pad(lseg, 3, 3, 3, 3)
        hlist(lseg, 2)
        UI.LangSeg = lseg

        local pb = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = TH.Row, BackgroundTransparency = 1, Size = UDim2.fromOffset(172, 42), ZIndex = 21}, rb)
        corner(pb, 10)
        local av = new("ImageLabel", {Image = UI.Avatar, BackgroundColor3 = TH.Row, Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(4, 4), ZIndex = 22}, pb)
        corner(av, 17)
        bindA(stroke(av, TH.Accent, 1.6, 0.2), "Color")
        local dot = new("Frame", {BackgroundColor3 = TH.Green, Size = UDim2.fromOffset(10, 10), Position = UDim2.fromOffset(29, 29), ZIndex = 24}, pb)
        corner(dot, 5)
        stroke(dot, TH.Bg, 2)
        Txt(pb, LP.DisplayName, 13, TH.WBold, TH.Text, {Position = UDim2.fromOffset(46, 5), Size = UDim2.new(1, -50, 0, 17), ZIndex = 22})
        local bdg = Txt(pb, UI.IsPremium and L("👑 PREMIUM", "👑 พรีเมียม") or L("◆ SOVEREIGN", "◆ สมาชิก NF"), 11, TH.WBold, TH.Accent, {Position = UDim2.fromOffset(46, 22), Size = UDim2.new(1, -50, 0, 15), ZIndex = 22})
        bindA(bdg, "TextColor3")
        track(pb.MouseEnter:Connect(function() tw(pb, 0.12, {BackgroundTransparency = 0.4}) end))
        track(pb.MouseLeave:Connect(function() tw(pb, 0.12, {BackgroundTransparency = 1}) end))
        UI.ProfBtn = pb

        -- Body: Sidebar + Content
        local body = new("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 59), Size = UDim2.new(1, 0, 1, -59), ZIndex = 13}, UI.Win)
        local side = new("Frame", {BackgroundColor3 = TH.Side, Size = UDim2.new(0, 194, 1, 0), ZIndex = 13}, body)
        new("Frame", {BackgroundColor3 = TH.Stroke, Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0), ZIndex = 14}, side)
        local nav = new("ScrollingFrame", {
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -34), ScrollBarThickness = 2, ScrollBarImageColor3 = TH.Dim,
            ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), AutomaticCanvasSize = TH.AY, ZIndex = 14,
        }, side)
        pad(nav, 10, 10, 10, 10)
        local navLay = vlist(nav, 3)
        track(navLay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            nav.CanvasSize = UDim2.fromOffset(0, navLay.AbsoluteContentSize.Y + 20)
        end))

        local foot = new("Frame", {BackgroundTransparency = 1, Position = UDim2.new(0, 0, 1, -32), Size = UDim2.new(1, 0, 0, 32), ZIndex = 14}, side)
        local fdot = new("Frame", {BackgroundColor3 = TH.Yellow, Size = UDim2.fromOffset(7, 7), Position = UDim2.fromOffset(18, 13), ZIndex = 15}, foot)
        corner(fdot, 4)
        UI.FootDot = fdot
        UI.FootTxt = Txt(foot, "LOADING", 11, TH.WSemi, TH.Sub, {Position = UDim2.fromOffset(32, 7), Size = UDim2.new(1, -40, 0, 18), ZIndex = 15})
        UI.Body, UI.Nav = body, nav
        UI.Content = new("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(194, 0), Size = UDim2.new(1, -194, 1, 0), ClipsDescendants = true, ZIndex = 13}, body)
    end
    buildChrome()

    local function section(val)
        local f = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), ZIndex = 15}, UI.Nav)
        Txt(f, val, 11, TH.WBold, TH.Dim, {Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -10, 0, 16), ZIndex = 15})
    end

    local function selectPage(id)
        local P = UI.Pages[id]
        if not P then return end
        UI.CurPage = id
        for pid, Q in pairs(UI.Pages) do
            local on = pid == id
            Q.sf.Visible = on
            Q.hi.Visible = on
            Q.lbl.TextColor3 = on and TH.Text or TH.Sub
            Q.ico.TextTransparency = on and 0 or 0.4
        end
        UI.CrumbB.Text = tx(P.title)
        P.sf.Position = UDim2.fromOffset(0, 10)
        tw(P.sf, 0.24, {Position = UDim2.fromOffset(0, 0)})
        closePopups()
    end

    local function newPage(id, icon, titleVal)
        local btn = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = TH.Hover, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), ZIndex = 15}, UI.Nav)
        corner(btn, 9)
        local hi = new("Frame", {BackgroundTransparency = 0.72, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 15}, btn)
        corner(hi, 9)
        bindA(hi, "BackgroundColor3")
        new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.85)})}, hi)
        bindA(stroke(hi, TH.Accent, 1, 0.5), "Color")
        local bar = new("Frame", {Size = UDim2.fromOffset(3, 18), Position = UDim2.fromOffset(0, 9), ZIndex = 16}, hi)
        corner(bar, 2)
        bindA(bar, "BackgroundColor3")
        local ico = Txt(btn, icon, 14, TH.WMed, TH.Text, {Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(22, 36), TextXAlignment = TH.XC, TextTransparency = 0.4, ZIndex = 16})
        local lbl = Txt(btn, titleVal, 13, TH.WSemi, TH.Sub, {Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -62, 1, 0), ZIndex = 16})
        local dot = new("Frame", {Size = UDim2.fromOffset(7, 7), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Visible = false, ZIndex = 16}, btn)
        corner(dot, 4)
        bindA(dot, "BackgroundColor3")
        track(btn.MouseEnter:Connect(function() if UI.CurPage ~= id then tw(btn, 0.12, {BackgroundTransparency = 0.5}) end end))
        track(btn.MouseLeave:Connect(function() tw(btn, 0.12, {BackgroundTransparency = 1}) end))
        track(btn.MouseButton1Click:Connect(function() selectPage(id) end))

        local sf = new("ScrollingFrame", {
            BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScrollBarThickness = 3, ScrollBarImageColor3 = TH.Dim,
            ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), AutomaticCanvasSize = TH.AY, Visible = false, ZIndex = 14,
        }, UI.Content)
        pad(sf, 14, 18, 14, 14)
        local sfLay = vlist(sf, 12)
        track(sfLay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            sf.CanvasSize = UDim2.fromOffset(0, sfLay.AbsoluteContentSize.Y + 32)
        end))
        local full = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = TH.AY, ZIndex = 14}, sf)
        vlist(full, 12)
        local row = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = TH.AY, ZIndex = 14}, sf)
        local c1 = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(0.5, -6, 0, 0), AutomaticSize = TH.AY, ZIndex = 14}, row)
        vlist(c1, 12)
        local c2 = new("Frame", {BackgroundTransparency = 1, Position = UDim2.new(0.5, 6, 0, 0), Size = UDim2.new(0.5, -6, 0, 0), AutomaticSize = TH.AY, ZIndex = 14}, row)
        vlist(c2, 12)

        local P = {id = id, title = titleVal, btn = btn, hi = hi, ico = ico, lbl = lbl, dot = dot, sf = sf, full = full, c1 = c1, c2 = c2, keys = {}, rows = {}}
        UI.Pages[id] = P
        UI.PageOrder[#UI.PageOrder + 1] = id
        return P
    end

    -------------------------------------------------------------------------
    -- 7. WIDGETS (COLLAPSIBLE CARDS, TOGGLES, SEGMENTED, DROPDOWN, SLIDER)
    -------------------------------------------------------------------------
    local W = {}
    local function regRow(P, obj, val, key)
        P.rows[#P.rows + 1] = {obj = obj, val = val}
        if key then P.keys[#P.keys + 1] = key end
    end
    local function hoverRow(row)
        track(row.MouseEnter:Connect(function() tw(row, 0.12, {BackgroundTransparency = 0.55}) end))
        track(row.MouseLeave:Connect(function() tw(row, 0.12, {BackgroundTransparency = 1}) end))
    end
    local function rowLabel(row, labelVal, descVal, rightW)
        local h = descVal and 50 or 38
        Txt(row, labelVal, 13, TH.WMed, TH.Text, {Position = UDim2.fromOffset(10, descVal and 7 or 0), Size = UDim2.new(1, -(rightW + 22), 0, descVal and 18 or h), ZIndex = 16})
        if descVal then
            Txt(row, descVal, 11, TH.WReg, TH.Dim, {Position = UDim2.fromOffset(10, 26), Size = UDim2.new(1, -(rightW + 22), 0, 16), ZIndex = 16})
        end
    end

    function W.Card(parent, titleVal)
        local card = new("Frame", {BackgroundColor3 = TH.Panel, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = TH.AY, ZIndex = 15}, parent)
        corner(card, 12)
        stroke(card, TH.Stroke, 1)
        vlist(card, 0)
        local head = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 38), ZIndex = 16}, card)
        local chev = Txt(head, "▾", 12, TH.WBold, TH.Sub, {Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(14, 12), TextXAlignment = TH.XC, ZIndex = 16})
        Txt(head, titleVal, 11, TH.WBold, TH.Sub, {Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -44, 1, 0), ZIndex = 16})
        local body = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = TH.AY, ZIndex = 15}, card)
        pad(body, 0, 10, 8, 8)
        vlist(body, 2)
        track(head.MouseButton1Click:Connect(function()
            body.Visible = not body.Visible
            tw(chev, 0.18, {Rotation = body.Visible and 0 or -90})
        end))
        return body, card
    end

    function W.Hint(body, val)
        return Txt(body, val, 11, TH.WMed, TH.Dim, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = TH.AY, TextWrapped = true, TextTruncate = Enum.TextTruncate.None, ZIndex = 16})
    end

    function W.Toggle(body, P, labelVal, key, onChange, descVal)
        local h = descVal and 50 or 38
        local row = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = TH.Row, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, h), ZIndex = 16}, body)
        corner(row, 8)
        hoverRow(row)
        rowLabel(row, labelVal, descVal, 44)
        local pill = new("Frame", {Size = UDim2.fromOffset(42, 24), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), BackgroundColor3 = TH.Off, ZIndex = 16}, row)
        corner(pill, 12)
        local knob = new("Frame", {Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = Color3.fromRGB(152, 152, 162), ZIndex = 17}, pill)
        corner(knob, 9)
        local chk = Txt(knob, "✓", 11, TH.WBold, TH.Accent, {Size = UDim2.fromScale(1, 1), TextXAlignment = TH.XC, TextTransparency = 1, ZIndex = 18})
        local function refresh(instant)
            local on = Cfg[key] == true
            local d = instant and 0 or 0.18
            tw(pill, d, {BackgroundColor3 = on and TH.Accent or TH.Off})
            tw(knob, d, {Position = on and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3), BackgroundColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(152, 152, 162)})
            chk.TextColor3 = TH.Accent
            tw(chk, d, {TextTransparency = on and 0 or 1})
        end
        refresh(true)
        UI.Refreshers[#UI.Refreshers + 1] = refresh
        track(row.MouseButton1Click:Connect(function()
            Cfg[key] = not Cfg[key]
            refresh(false)
            markDirty()
            if onChange then task.spawn(function() pcall(onChange, Cfg[key]) end) end
        end))
        regRow(P, row, labelVal, key)
        return row
    end

    function W.Segmented(body, P, labelVal, key, opts, onChange, segW)
        segW = segW or 168
        local row = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), ZIndex = 16}, body)
        rowLabel(row, labelVal, nil, segW)
        local seg = new("Frame", {BackgroundColor3 = TH.Row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(segW, 30), ZIndex = 16}, row)
        corner(seg, 8)
        pad(seg, 3, 3, 3, 3)
        hlist(seg, 3)
        local n, btns = #opts, {}
        local function refresh()
            for _, b in ipairs(btns) do
                local on = Cfg[key] == b.val
                b.obj.BackgroundTransparency = on and 0 or 1
                b.obj.TextColor3 = on and TH.Text or TH.Sub
                b.obj.Text = tx(b.lab)
            end
        end
        for _, o in ipairs(opts) do
            local b = new("TextButton", {
                AutoButtonColor = false, BackgroundColor3 = TH.Sel, BackgroundTransparency = 1,
                Size = UDim2.new(1 / n, -(3 * (n - 1)) / n, 1, 0), FontFace = F(TH.WSemi), TextSize = 12, TextColor3 = TH.Sub, Text = tx(o[1]), ZIndex = 17,
            }, seg)
            corner(b, 6)
            btns[#btns + 1] = {obj = b, val = o[2], lab = o[1]}
            track(b.MouseButton1Click:Connect(function()
                Cfg[key] = o[2]
                refresh()
                markDirty()
                if onChange then task.spawn(function() pcall(onChange, o[2]) end) end
            end))
        end
        refresh()
        UI.Refreshers[#UI.Refreshers + 1] = refresh
        regRow(P, row, labelVal)
        return row
    end

    local function openList(anchor, options, current, onPick)
        closePopups()
        UI.Overlay.Visible = true
        local pos, size = relPos(anchor)
        local n = #options
        local h = math.min(n * 30 + 8, 230)
        local wpx = math.max(size.X, 165)
        local winH = UI.Win.AbsoluteSize.Y / UI.HScale.Scale
        local y = pos.Y + size.Y + 4
        if y + h > winH - 8 then y = math.max(8, pos.Y - h - 4) end
        local pop = new("ScrollingFrame", {
            BackgroundColor3 = TH.Pop, Position = UDim2.fromOffset(pos.X + size.X - wpx, y), Size = UDim2.fromOffset(wpx, 0),
            ScrollBarThickness = 3, ScrollBarImageColor3 = TH.Dim, CanvasSize = UDim2.fromOffset(0, n * 30 + 8), ZIndex = 110, ClipsDescendants = true,
        }, UI.Overlay)
        corner(pop, 10)
        stroke(pop, TH.Stroke, 1)
        pad(pop, 4, 4, 4, 4)
        vlist(pop, 0)
        for _, o in ipairs(options) do
            local sel = o[2] == current
            local it = new("TextButton", {AutoButtonColor = false, BackgroundColor3 = TH.Hover, BackgroundTransparency = sel and 0.4 or 1, Size = UDim2.new(1, 0, 0, 30), Text = "", ZIndex = 111}, pop)
            corner(it, 6)
            Txt(it, tx(o[1]), 13, sel and TH.WSemi or TH.WMed, sel and TH.Text or TH.Sub, {Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -34, 1, 0), ZIndex = 112})
            if sel then
                Txt(it, "✓", 13, TH.WBold, TH.Accent, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.fromOffset(16, 30), TextXAlignment = TH.XC, ZIndex = 112})
            end
            track(it.MouseEnter:Connect(function() tw(it, 0.1, {BackgroundTransparency = 0.5}) end))
            track(it.MouseLeave:Connect(function() tw(it, 0.1, {BackgroundTransparency = sel and 0.4 or 1}) end))
            track(it.MouseButton1Click:Connect(function() closePopups() pcall(onPick, o[2]) end))
        end
        tw(pop, 0.18, {Size = UDim2.fromOffset(wpx, h)})
    end

    function W.Dropdown(body, P, labelVal, key, options, onChange, ddW)
        ddW = ddW or 154
        local row = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), ZIndex = 16}, body)
        rowLabel(row, labelVal, nil, ddW)
        local btn = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = TH.Row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(ddW, 30), ZIndex = 16}, row)
        corner(btn, 8)
        local vt = Txt(btn, "", 12, TH.WSemi, TH.Text, {Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -28, 1, 0), ZIndex = 17})
        Txt(btn, "▾", 11, TH.WBold, TH.Sub, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.fromOffset(12, 30), TextXAlignment = TH.XC, ZIndex = 17})
        local function getOpts()
            if type(options) == "function" then
                local ok, r = pcall(options)
                return (ok and type(r) == "table") and r or {}
            end
            return options
        end
        local function refresh()
            local cur, lab = Cfg[key], nil
            for _, o in ipairs(getOpts()) do if o[2] == cur then lab = o[1] break end end
            vt.Text = lab and tx(lab) or tostring(cur)
        end
        refresh()
        UI.Refreshers[#UI.Refreshers + 1] = refresh
        track(btn.MouseEnter:Connect(function() tw(btn, 0.12, {BackgroundColor3 = TH.Hover}) end))
        track(btn.MouseLeave:Connect(function() tw(btn, 0.12, {BackgroundColor3 = TH.Row}) end))
        track(btn.MouseButton1Click:Connect(function()
            openList(btn, getOpts(), Cfg[key], function(v)
                Cfg[key] = v
                refresh()
                markDirty()
                if onChange then task.spawn(function() pcall(onChange, v) end) end
            end)
        end))
        regRow(P, row, labelVal)
        return row
    end

    function W.Number(body, P, labelVal, key, minV, maxV, onChange)
        local row = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), ZIndex = 16}, body)
        rowLabel(row, labelVal, nil, 144)
        local box = new("TextBox", {
            BackgroundColor3 = TH.Row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(144, 30),
            FontFace = F(TH.WSemi), TextSize = 13, TextColor3 = TH.Text, Text = tostring(Cfg[key]), TextXAlignment = TH.XL, ClearTextOnFocus = false, ZIndex = 17,
        }, row)
        corner(box, 8)
        pad(box, 0, 0, 10, 10)
        local st = stroke(box, TH.Accent, 1, 1)
        track(box.Focused:Connect(function() st.Color = TH.Accent tw(st, 0.14, {Transparency = 0.25}) end))
        track(box.FocusLost:Connect(function()
            tw(st, 0.14, {Transparency = 1})
            local n = math.clamp(math.floor(tonumber((string.gsub(box.Text, "[^%d]", ""))) or Cfg[key]), minV, maxV)
            Cfg[key] = n
            box.Text = tostring(n)
            markDirty()
            if onChange then task.spawn(function() pcall(onChange, n) end) end
        end))
        UI.Refreshers[#UI.Refreshers + 1] = function() if not box:IsFocused() then box.Text = tostring(Cfg[key]) end end
        regRow(P, row, labelVal)
        return row
    end

    function W.Slider(body, P, labelVal, key, minV, maxV, suffix, onChange)
        suffix = suffix or ""
        local row = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 54), ZIndex = 16}, body)
        Txt(row, labelVal, 13, TH.WMed, TH.Text, {Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -80, 0, 20), ZIndex = 16})
        local val = Txt(row, "", 13, TH.WBold, TH.Accent, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 4), Size = UDim2.fromOffset(70, 20), TextXAlignment = TH.XR, ZIndex = 16})
        bindA(val, "TextColor3")
        local trk = new("Frame", {BackgroundColor3 = TH.Off, Position = UDim2.fromOffset(10, 34), Size = UDim2.new(1, -20, 0, 6), ZIndex = 16}, row)
        corner(trk, 3)
        local fill = new("Frame", {Size = UDim2.fromScale(0, 1), ZIndex = 17}, trk)
        corner(fill, 3)
        bindA(fill, "BackgroundColor3")
        local knob = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(16, 16), Position = UDim2.fromScale(0, 0.5), ZIndex = 18}, trk)
        corner(knob, 8)
        local function refresh()
            local v = math.clamp(tonumber(Cfg[key]) or minV, minV, maxV)
            local a = (v - minV) / math.max(1, maxV - minV)
            fill.Size = UDim2.fromScale(a, 1)
            knob.Position = UDim2.fromScale(a, 0.5)
            val.Text = tostring(v) .. suffix
        end
        refresh()
        UI.Refreshers[#UI.Refreshers + 1] = refresh
        local drag = false
        local function setX(x)
            local a = math.clamp((x - trk.AbsolutePosition.X) / math.max(1, trk.AbsoluteSize.X), 0, 1)
            local v = math.floor(minV + a * (maxV - minV) + 0.5)
            if v ~= Cfg[key] then
                Cfg[key] = v
                refresh()
                markDirty()
                if onChange then task.spawn(function() pcall(onChange, v) end) end
            end
        end
        local hit = new("TextButton", {BackgroundTransparency = 1, Text = "", Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, -9), ZIndex = 19}, trk)
        track(hit.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = true setX(i.Position.X) end
        end))
        track(Svc.UIS.InputChanged:Connect(function(i)
            if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then setX(i.Position.X) end
        end))
        track(Svc.UIS.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
        end))
        regRow(P, row, labelVal)
        return row
    end

    local function mkBtn(parent, labelVal, cb, style, size)
        local primary, danger = style == "primary", style == "danger"
        local b = new("TextButton", {
            AutoButtonColor = false, BackgroundColor3 = TH.Row, Size = size or UDim2.new(1, 0, 0, 34),
            FontFace = F(TH.WSemi), TextSize = 13, TextColor3 = danger and TH.Red or TH.Text, ZIndex = 16,
        }, parent)
        corner(b, 8)
        bindT(b, labelVal)
        if primary then
            bindA(b, "BackgroundColor3")
            b.TextColor3 = Color3.new(1, 1, 1)
        else
            stroke(b, TH.Stroke, 1)
        end
        track(b.MouseEnter:Connect(function() tw(b, 0.12, {BackgroundColor3 = primary and lighten(TH.Accent, 0.14) or TH.Hover}) end))
        track(b.MouseLeave:Connect(function() tw(b, 0.12, {BackgroundColor3 = primary and TH.Accent or TH.Row}) end))
        track(b.MouseButton1Click:Connect(function()
            task.spawn(function()
                local ok, e = pcall(cb)
                if not ok then notify("Error", tostring(e), "err") end
            end)
        end))
        return b
    end

    function W.Button(body, P, labelVal, cb, style)
        local wrap = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), ZIndex = 16}, body)
        pad(wrap, 3, 3, 8, 8)
        mkBtn(wrap, labelVal, cb, style, UDim2.fromScale(1, 1))
        regRow(P, wrap, labelVal)
        return wrap
    end

    function W.Buttons(body, P, defs)
        local wrap = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), ZIndex = 16}, body)
        pad(wrap, 3, 3, 8, 8)
        hlist(wrap, 8)
        local n = #defs
        for _, d in ipairs(defs) do
            mkBtn(wrap, d[1], d[2], d[3], UDim2.new(1 / n, -(8 * (n - 1)) / n, 1, 0))
            regRow(P, wrap, d[1])
        end
        return wrap
    end

    function W.Info(body, P, labelVal, getter)
        local row = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), ZIndex = 16}, body)
        Txt(row, labelVal, 12, TH.WMed, TH.Sub, {Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0.5, -10, 1, 0), ZIndex = 16})
        local v = Txt(row, "--", 12, TH.WSemi, TH.Text, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0.5, 0, 1, 0), TextXAlignment = TH.XR, ZIndex = 16})
        UI.Live[#UI.Live + 1] = function()
            if not v.Parent then return false end
            local ok, r = pcall(getter)
            v.Text = ok and tx(r) or "--"
        end
        regRow(P, row, labelVal)
        return row
    end

    function W.TextInput(body, P, placeholderVal, btnVal, cb)
        local wrap = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 42), ZIndex = 16}, body)
        pad(wrap, 4, 4, 8, 8)
        local box = new("TextBox", {
            BackgroundColor3 = TH.Row, Size = UDim2.new(1, -108, 1, 0), FontFace = F(TH.WSemi), TextSize = 13, TextColor3 = TH.Text,
            PlaceholderColor3 = TH.Dim, Text = "", TextXAlignment = TH.XL, ClearTextOnFocus = false, ZIndex = 17,
        }, wrap)
        corner(box, 8)
        pad(box, 0, 0, 10, 10)
        bindT(box, placeholderVal, "PlaceholderText")
        local b = mkBtn(wrap, btnVal, function() cb(box.Text, box) end, "primary", UDim2.new(0, 100, 1, 0))
        b.Position = UDim2.new(1, -100, 0, 0)
        regRow(P, wrap, btnVal)
        return wrap
    end

    function W.Tile(parent, titleVal, icon, getter)
        local t = new("Frame", {BackgroundColor3 = TH.Panel, ZIndex = 15}, parent)
        corner(t, 12)
        stroke(t, TH.Stroke, 1)
        local bar = new("Frame", {Size = UDim2.fromOffset(3, 26), Position = UDim2.fromOffset(0, 24), ZIndex = 16}, t)
        corner(bar, 2)
        bindA(bar, "BackgroundColor3")
        Txt(t, icon, 15, TH.WMed, TH.Text, {Position = UDim2.fromOffset(14, 12), Size = UDim2.fromOffset(20, 20), TextXAlignment = TH.XC, ZIndex = 16})
        Txt(t, titleVal, 11, TH.WBold, TH.Sub, {Position = UDim2.fromOffset(40, 12), Size = UDim2.new(1, -48, 0, 18), ZIndex = 16})
        local v = Txt(t, "--", 20, TH.WBold, TH.Text, {Position = UDim2.fromOffset(14, 38), Size = UDim2.new(1, -24, 0, 26), ZIndex = 16})
        UI.Live[#UI.Live + 1] = function()
            if not v.Parent then return false end
            local ok, r = pcall(getter)
            v.Text = ok and tx(r) or "--"
        end
        return t
    end

    -------------------------------------------------------------------------
    -- 8. REAL GAME ACTIONS & PRIORITY SCHEDULER (DUMP-VERIFIED)
    -------------------------------------------------------------------------
    local Act = {}
    local function fmt(n)
        n = tonumber(n) or 0
        local a = math.abs(n)
        if a >= 1e12 then return string.format("%.2fT", n / 1e12) end
        if a >= 1e9 then return string.format("%.2fB", n / 1e9) end
        if a >= 1e6 then return string.format("%.2fM", n / 1e6) end
        if a >= 1e3 then return string.format("%.1fK", n / 1e3) end
        return tostring(math.floor(n + 0.5))
    end

    function Act.teamPower(d)
        d = d or data()
        if d and G.Meta and type(G.Meta.TeamPower) == "function" then
            local ok, v = pcall(G.Meta.TeamPower, d)
            if ok then return tonumber(v) or 0 end
        end
        return 0
    end

    function Act.charName(key)
        if G.Defs and type(G.Defs.Chars) == "table" and G.Defs.Chars[key] then
            return G.Defs.Chars[key].name or key
        end
        return tostring(key)
    end

    function Act.bestTeam(d)
        d = d or data()
        if not (d and type(d.owned) == "table" and G.Meta and type(G.Meta.FighterStats) == "function" and type(G.Meta.Power) == "function") then
            return nil
        end
        local bon = {}
        if type(G.Meta.TeamBonusOf) == "function" then
            local ok, b = pcall(G.Meta.TeamBonusOf, d)
            if ok and type(b) == "table" then bon = b end
        end
        local list = {}
        for key, stars in pairs(d.owned) do
            if (tonumber(stars) or 0) > 0 then
                local ok, st = pcall(G.Meta.FighterStats, d, key, nil, nil, bon[key])
                if ok and st then
                    local ok2, p = pcall(G.Meta.Power, st)
                    if ok2 then list[#list + 1] = {k = key, p = tonumber(p) or 0} end
                end
            end
        end
        table.sort(list, function(a, b) return a.p > b.p end)
        local size = (G.Defs and tonumber(G.Defs.TeamSize)) or 4
        local out = {}
        for i = 1, math.min(size, #list) do out[i] = list[i].k end
        return #out > 0 and out or nil
    end

    local function sameTeam(a, b)
        if type(a) ~= "table" or type(b) ~= "table" or #a ~= #b then return false end
        for i = 1, #a do if a[i] ~= b[i] then return false end end
        return true
    end

    function Act.applyTeam(choice)
        local d = data()
        if not d or choice == "current" then return false end
        local list = nil
        if choice == "best" then
            list = Act.bestTeam(d)
        else
            local n = tonumber(string.match(tostring(choice), "^slot(%d+)$"))
            if n and type(d.teams) == "table" then
                local t = d.teams[n] or d.teams[tostring(n)]
                if type(t) == "table" and #t > 0 then list = t end
            end
        end
        if not list then return false end
        if sameTeam(d.team, list) then return true end
        fire("SetTeam", list)
        task.wait(0.45)
        return true
    end

    function Act.equipBestTeam()
        local list = Act.bestTeam()
        if not list then notify(L("Team", "ทีม"), L("Game data not ready yet", "ข้อมูลเกมยังไม่พร้อม"), "warn") return end
        local d = data()
        if d and sameTeam(d.team, list) then notify(L("Team", "ทีม"), L("Already strongest team", "ทีมแรงสุดอยู่แล้ว"), "ok") return end
        fire("SetTeam", list)
        notify(L("Team", "ทีม"), L("Equipped top power team", "จัดทีมพลังสูงสุดแล้ว"), "ok")
    end

    function Act.dupes()
        local d = data()
        if not (d and type(d.dupes) == "table") then return end
        local n = 0
        for key, cnt in pairs(d.dupes) do
            if (tonumber(cnt) or 0) > 0 and okRes(invoke("Level", "dupe", key)) then n = n + 1 end
            task.wait(0.08)
        end
        if n > 0 then notify(L("Heroes", "ฮีโร่"), L("Fused dupes on " .. n .. " unit(s)", "รวมตัวซ้ำ " .. n .. " ตัว"), "ok") end
    end

    function Act.evolve()
        local d = data()
        if not (d and type(d.owned) == "table") then return end
        local n = 0
        for key in pairs(d.owned) do
            if not (d.evo and d.evo[key] == true) then
                local can = true
                if G.Defs and type(G.Defs.CanAwaken) == "function" then
                    local ok, flag = pcall(G.Defs.CanAwaken, d, key)
                    can = ok and flag == true
                end
                if can and okRes(invoke("Evolve", key)) then n = n + 1 end
                if can then task.wait(0.1) end
            end
        end
        if n > 0 then notify(L("Heroes", "ฮีโร่"), L("Awakened " .. n .. " unit(s)", "ปลุกพลัง " .. n .. " ตัว"), "ok") end
    end

    function Act.skill()
        local d, ST = data(), G.SkillTree
        if not (d and ST and ST.Enabled ~= false and type(d.owned) == "table") then return end
        local spent = 0
        for key in pairs(d.owned) do
            local okU, un = pcall(ST.Unlocked, d, key)
            local okF, free = pcall(ST.Free, d, key)
            if okU and un and okF and (tonumber(free) or 0) > 0 then
                local okT, tree = pcall(ST.TreeOf, key)
                local okC, counts = pcall(ST.Counts, d, key)
                if okT and type(tree) == "table" and okC and type(counts) == "table" then
                    local per = tonumber(ST.PerBranch) or 8
                    for _ = 1, math.min(tonumber(free) or 0, 12) do
                        local pick = nil
                        for b in ipairs(tree) do if (counts[b] or 0) < per then pick = b break end end
                        if not pick then break end
                        if okRes(invoke("Skill", "spend", key, pick)) then
                            counts[pick] = (counts[pick] or 0) + 1
                            spent = spent + 1
                        else break end
                        task.wait(0.08)
                    end
                end
            end
        end
        if spent > 0 then notify(L("Skill Tree", "สกิลทรี"), L("Spent " .. spent .. " point(s)", "ใช้แต้ม " .. spent .. " แต้ม"), "ok") end
    end

    function Act.scrolls()
        local d = data()
        if not (d and type(d.scrolls) == "table" and type(d.team) == "table") then return end
        for _, key in ipairs(d.team) do
            for sid, qty in pairs(d.scrolls) do
                if (tonumber(qty) or 0) > 0 then invoke("Level", "scroll", key, sid, qty) task.wait(0.08) end
            end
        end
    end

    function Act.bond()
        local d = data()
        local k = d and type(d.team) == "table" and d.team[1]
        if k and okRes(invoke("Bond", "focus", k)) then
            notify(L("Bond", "บอนด์"), L("Bond focus: " .. Act.charName(k), "โฟกัสบอนด์: " .. Act.charName(k)), "ok")
        end
    end

    local function gearScore(g)
        if type(g) ~= "table" then return 0 end
        local s = (tonumber(g.r) or 1) * 10000 + (tonumber(g.l) or 0) * 500
        if G.Equip and type(G.Equip.Value) == "function" then
            local ok, vals = pcall(G.Equip.Value, g)
            if ok and type(vals) == "table" then
                for k, v in pairs(vals) do
                    local x = tonumber(v) or 0
                    if k == "atk" then s = s + x * 4 elseif k == "hp" then s = s + x * 0.5 else s = s + x * 250 end
                end
            end
        end
        return s
    end

    local function wearer(d, gid)
        if G.Meta and type(G.Meta.Wearer) == "function" then
            local ok, w = pcall(G.Meta.Wearer, d, gid)
            if ok then return w end
        end
        if type(d.equip) == "table" then
            for k, slots in pairs(d.equip) do
                if type(slots) == "table" then
                    for _, id in ipairs(slots) do if id == gid then return k end end
                end
            end
        end
        return nil
    end

    function Act.bestGear()
        local d = data()
        if not (d and type(d.gear) == "table" and type(d.team) == "table") then return end
        local slots = (G.Meta and tonumber(G.Meta.GearSlots)) or 3
        local pool = {}
        for gid, g in pairs(d.gear) do
            if type(g) == "table" then
                local isEq = true
                if G.Equip and type(G.Equip.Is) == "function" then
                    local ok, r = pcall(G.Equip.Is, g)
                    isEq = ok and r
                end
                if isEq then pool[#pool + 1] = {id = gid, s = gearScore(g)} end
            end
        end
        table.sort(pool, function(a, b) return a.s > b.s end)
        local used, changed = {}, 0
        for _, key in ipairs(d.team) do
            for slot = 1, slots do
                local cur = d.equip and d.equip[key] and d.equip[key][slot]
                local curS = (cur and cur ~= "" and d.gear[cur]) and gearScore(d.gear[cur]) or -1
                if cur and cur ~= "" then used[cur] = true end
                for _, c in ipairs(pool) do
                    if c.s > curS and not used[c.id] and not wearer(d, c.id) then
                        local dup = nil
                        if G.Meta and type(G.Meta.SameNameSlot) == "function" then
                            local ok, r = pcall(G.Meta.SameNameSlot, d, key, c.id)
                            if ok then dup = r end
                        end
                        if not dup or dup == slot then
                            if okRes(invoke("Gear", "equip", key, slot, c.id)) then
                                used[c.id] = true
                                changed = changed + 1
                                task.wait(0.08)
                                break
                            end
                        end
                    end
                end
            end
        end
        if changed > 0 then notify(L("Gear", "อุปกรณ์"), L("Equipped " .. changed .. " better piece(s)", "ใส่ของที่ดีกว่า " .. changed .. " ชิ้น"), "ok") end
    end

    function Act.upgradeGear()
        local d = data()
        if not (d and type(d.team) == "table" and type(d.equip) == "table") then return end
        local n = 0
        for _, key in ipairs(d.team) do
            local slots = d.equip[key]
            if type(slots) == "table" then
                for _, gid in ipairs(slots) do
                    if type(gid) == "string" and gid ~= "" and d.gear and d.gear[gid] then
                        if okRes(invoke("Gear", "upgrade", gid)) then n = n + 1 end
                        task.wait(0.08)
                    end
                end
            end
        end
        if n > 0 then notify(L("Gear", "อุปกรณ์"), L("Upgraded " .. n .. " level(s)", "อัปเกรด " .. n .. " ครั้ง"), "ok") end
    end

    function Act.salvage(manual)
        local d = data()
        if not (d and type(d.gear) == "table") then return end
        local ids = {}
        for gid, g in pairs(d.gear) do
            if type(g) == "table" and not g.lk and (tonumber(g.r) or 99) <= Cfg.SalvageMax and not wearer(d, gid) then
                ids[#ids + 1] = gid
            end
        end
        if #ids == 0 then
            if manual then notify(L("Salvage", "ย่อยของ"), L("Nothing to salvage", "ไม่มีของให้ย่อย"), "warn") end
            return
        end
        if okRes(invoke("Gear", "salvagemany", ids)) then
            notify(L("Salvage", "ย่อยของ"), L("Salvaged " .. #ids .. " piece(s) (locked/worn skipped)", "ย่อยแล้ว " .. #ids .. " ชิ้น (ข้ามของล็อก/ที่ใส่อยู่)"), "ok")
        end
    end

    function Act.claimAll(silent)
        for _, k in ipairs({"daily", "group", "all", "bonus", "offline"}) do invoke("Claim", k) task.wait(0.08) end
        if not silent then notify(L("Rewards", "รางวัล"), L("Claimed daily / group / missions / bonus", "รับรางวัลรายวัน/กลุ่ม/ภารกิจ/โบนัสแล้ว"), "ok") end
    end
    function Act.missions()
        if not (G.Meta and type(G.Meta.Missions) == "table") then return end
        for _, m in ipairs(G.Meta.Missions) do
            if type(m) == "table" and m.id then invoke("Claim", "mission", m.id) task.wait(0.06) end
        end
    end
    function Act.tavern()
        for slot = 1, 6 do invoke("Tavern", "collect", slot) task.wait(0.05) end
    end
    function Act.guildDaily(manual)
        invoke("Guild", "checkin")
        task.wait(0.08)
        invoke("Guild", "claim")
        task.wait(0.08)
        invoke("Guild", "bossclaim")
        if manual then notify(L("Guild", "กิลด์"), L("Checked in & claimed guild rewards", "เช็กชื่อและรับรางวัลกิลด์แล้ว"), "ok") end
    end
    function Act.auctionMail(manual)
        local ok, res = invoke("Auction", "claim", nil)
        if manual then
            if okRes(ok, res) then notify(L("Auction", "ประมูล"), L("Claimed auction mail!", "รับจดหมายประมูลแล้ว!"), "ok")
            else notify(L("Auction", "ประมูล"), tostring(type(res) == "table" and res.msg or tx(L("No mail to claim", "ไม่มีจดหมายให้รับ"))), "warn") end
        end
    end
    function Act.tokenShop(manual)
        local d, TS = data(), G.TokenShop
        if not (d and TS and type(TS.Shops) == "table") then
            if manual then notify(L("Shop", "ร้านค้า"), L("TokenShop not loaded", "ยังโหลด TokenShop ไม่ได้"), "warn") end
            return
        end
        local bought = 0
        for sid, shop in pairs(TS.Shops) do
            if type(shop) == "table" and type(shop.items) == "table" then
                local coins = math.huge
                if type(TS.Coins) == "function" then
                    local ok, c = pcall(TS.Coins, d, sid)
                    if ok then coins = tonumber(c) or 0 end
                end
                for _, it in ipairs(shop.items) do
                    local price = tonumber(it.price) or 0
                    if it.id and price <= coins and okRes(invoke("TokenShop", "buy", sid, it.id)) then
                        bought = bought + 1
                        coins = coins - price
                    end
                    task.wait(0.05)
                end
            end
        end
        if manual or bought > 0 then notify(L("Shop", "ร้านค้า"), L("Bought " .. bought .. " item(s)", "ซื้อแล้ว " .. bought .. " ชิ้น"), bought > 0 and "ok" or "warn") end
    end
    function Act.openBags() invoke("WorldBoss", "openbag") invoke("Guild", "openbag") end

    function Act.ramen(manual)
        local d, R, id = data(), G.Ramen, Cfg.RamenMeal
        if not (d and R and id ~= "") then
            if manual then notify(L("Ramen", "ราเมง"), L("Pick a meal first", "เลือกเมนูก่อน"), "warn") end
            return
        end
        if not manual and type(R.Meal) == "function" then
            local ok, cur = pcall(R.Meal, d)
            if ok and cur then return end
        end
        local have = 0
        if type(R.Food) == "function" then local ok, n = pcall(R.Food, d, id) if ok then have = tonumber(n) or 0 end end
        if have < 1 then invoke("Ramen", "cook", id, 1) task.wait(0.15) end
        invoke("Ramen", "eat", id, manual and true or nil)
    end

    function Act.hatch(manual)
        local d, PT = data(), G.Pets
        local eggKey, n = Cfg.EggKind == "beast" and "beast" or "egg", Cfg.HatchN
        if d and PT and type(PT.Eggs) == "function" then
            local ok, have = pcall(PT.Eggs, d, eggKey)
            if ok then
                have = tonumber(have) or 0
                if have < 1 then
                    if manual then notify(L("Pets", "สัตว์เลี้ยง"), L("No eggs left", "ไข่หมดแล้ว"), "warn") end
                    return false
                end
                n = math.min(n, have)
            end
        end
        return okRes(invoke("Pet", Cfg.EggKind == "beast" and "beast" or "hatch", n))
    end

    function Act.summon(free)
        local n = free and ((G.Defs and tonumber(G.Defs.FreePulls)) or 10) or Cfg.RollN
        local ok, res = invoke("Roll", n, Cfg.Banner, free and "free" or nil, nil, (not free) and Cfg.Tier or nil)
        if not ok or type(res) ~= "table" then return false, nil end
        if res.ok == false then return false, res.msg end
        if type(res.results) == "table" then
            Rt.Pulls = Rt.Pulls + #res.results
            for _, p in ipairs(res.results) do
                local def = G.Defs and G.Defs.Chars and G.Defs.Chars[p.key]
                local sec = false
                if G.Defs and type(G.Defs.IsSecret) == "function" then
                    local okS, s = pcall(G.Defs.IsSecret, p.key)
                    sec = okS and s
                end
                local rank = math.max((def and tonumber(def.rarity)) or 0, sec and 5 or 0)
                if rank >= 4 then Rt.BestHit = (def and def.name) or tostring(p.key) end
                if not free and Cfg.StopRar > 0 and rank >= Cfg.StopRar then
                    Cfg.AutoRoll = false
                    runRefreshers()
                    notify(L("JACKPOT", "แจ็กพอต"), L("Got " .. tostring((def and def.name) or p.key) .. " - auto summon stopped", "ได้ " .. tostring((def and def.name) or p.key) .. " - หยุดสุ่มอัตโนมัติ"), "ok")
                    break
                end
            end
        end
        return true, nil
    end

    function Act.crestStep()
        local d, CR = data(), G.Crests
        if not (d and CR and type(CR.Defs) == "table") then return end
        local target = Cfg.CrestHero
        if target == "leader" or target == "" then target = type(d.team) == "table" and d.team[1] or nil end
        if not target then return end
        local cur = nil
        if type(CR.Of) == "function" then local ok, c = pcall(CR.Of, d, target) if ok then cur = c end end
        local curR = (cur and CR.Defs[cur] and CR.Defs[cur].r) or 0
        local function pendId(p) return type(p) == "table" and (p.id or p.key or p[1]) or p end
        if d.crestPending then
            local p = pendId(d.crestPending)
            local pr = (p and CR.Defs[p] and CR.Defs[p].r) or 0
            invoke("Crest", pr > curR and "replace" or "keep")
            return
        end
        if curR >= Cfg.CrestMin then
            Cfg.AutoCrest = false
            runRefreshers()
            notify(L("Crest", "เครสต์"), L("Target rarity reached!", "ได้ระดับที่ต้องการแล้ว!"), "ok")
            return
        end
        if (tonumber(d.crestTokens) or 0) < (tonumber(CR.RollCost) or 1) then
            Cfg.AutoCrest = false
            runRefreshers()
            notify(L("Crest", "เครสต์"), L("Out of crest tokens", "โทเค็นเครสต์หมด"), "warn")
            return
        end
        local ok, res = invoke("Crest", "roll", target)
        local p = ok and type(res) == "table" and pendId(res.pending or res.crest or res.new) or nil
        if not p then local d2 = data() p = d2 and pendId(d2.crestPending) end
        if type(p) == "string" and CR.Defs[p] then
            local pr = CR.Defs[p].r or 0
            invoke("Crest", pr > curR and "replace" or "keep")
            if pr > curR then notify(L("Crest", "เครสต์"), L("Upgraded: " .. tostring(CR.Defs[p].name or p), "อัปเกรด: " .. tostring(CR.Defs[p].name or p)), "ok") end
        end
    end

    function Act.arenaFight(manual)
        local ok, res = invoke("Arena", "find")
        if not ok or type(res) ~= "table" then return false end
        if res.ok == false or type(res.list) ~= "table" or #res.list == 0 then
            if manual then notify(L("Arena", "อารีน่า"), tostring(res.msg or tx(L("No opponents / no fights left", "ไม่มีคู่แข่ง / หมดสิทธิ์สู้"))), "warn") end
            return false, true
        end
        table.sort(res.list, function(a, b)
            return ((a.bot and 0 or 1e15) + (tonumber(a.power) or 1e14)) < ((b.bot and 0 or 1e15) + (tonumber(b.power) or 1e14))
        end)
        local pick = res.list[1]
        local ok2, r2 = invoke("Arena", "fight", pick.userId)
        if okRes(ok2, r2) then
            notify(L("Arena", "อารีน่า"), L("Fighting weakest (PWR " .. fmt(pick.power) .. ")", "กำลังสู้กับเป้าที่อ่อนสุด (พลัง " .. fmt(pick.power) .. ")"), "ok")
            return true
        end
        return false, type(r2) == "table" and r2.msg ~= nil
    end

    -- Priority Scheduler Tables
    local Sched = {
        Name = {
            raid = L("Raid", "เรด"), guildboss = L("Guild Boss", "บอสกิลด์"), rush = L("Boss Rush", "บอสรัช"),
            erush = L("Elemental Rush", "รัชธาตุ"), worldboss = L("World Boss", "บอสโลก"),
            dungeon = L("Dungeon", "ดันเจี้ยน"), story = L("Story", "สตอรี่"), arena = L("Arena", "อารีน่า"),
        },
        Team = {raid = "TeamRaid", guildboss = "TeamGuildBoss", rush = "TeamRush", erush = "TeamErush", story = "TeamStory"},
        Timeout = {raid = 900, guildboss = 240, rush = 1500, erush = 700, worldboss = 240, dungeon = 1800, story = 900, arena = 200},
        Auto = {raid = "AutoRaid", guildboss = "AutoGuildBoss", rush = "AutoRush", erush = "AutoErush", worldboss = "WorldBoss", dungeon = "DungeonBot", story = "AutoStory"},
        Start = {
            raid = function() invoke("Raid", "create", Cfg.RaidDiff, Cfg.RaidBoss) task.wait(0.4) return okRes(invoke("Raid", "start")) end,
            guildboss = function() return okRes(invoke("Guild", "bossstart")) end,
            rush = function() return okRes(invoke("Rush", "start", Cfg.RushId)) end,
            erush = function() return okRes(invoke("Elem", "start", Cfg.ErushKey)) end,
            worldboss = function() return okRes(invoke("WorldBoss", "fight")) end,
            dungeon = function() if not okRes(invoke("Dungeon", "solo", nil)) then return false end task.wait(0.35) invoke("Dungeon", "begin", nil) return true end,
            story = function() return okRes(invoke("Story", "start", Cfg.StoryCh, Cfg.StoryDiff)) end,
        },
    }

    function Act.modeEnabled(m)
        return Cfg[Sched.Auto[m]] == true or (Cfg.Scheduler and Cfg.PrioOn[m] == true)
    end
    function Act.endMode() Rt.InMode, Rt.ModeLabel, Rt.DgTurn = nil, "INFINITE", nil end
    function Act.startMode(m, manual)
        local tk = Sched.Team[m]
        if tk then Act.applyTeam(Cfg[tk]) end
        local f = Sched.Start[m]
        if not f then return false end
        local ok, r = pcall(f)
        if ok and r then
            Rt.InMode, Rt.ModeSince, Rt.ModeLabel = m, os.clock(), string.upper(Sched.Name[m].en)
            notify(L("Mode", "โหมด"), L("Started " .. Sched.Name[m].en, "เริ่ม " .. Sched.Name[m].th), "ok")
            return true
        end
        Rt.ModeFail[m] = os.clock() + 25
        if manual then notify(L("Mode", "โหมด"), L(Sched.Name[m].en .. " is not ready", Sched.Name[m].th .. " ยังไม่พร้อม"), "warn") end
        return false
    end

    function Act.schedulerStep()
        local now = os.clock()
        if Rt.InMode then
            if now - Rt.ModeSince > (Sched.Timeout[Rt.InMode] or 900) then Act.endMode() end
            return
        end
        for _, m in ipairs(Cfg.Priority) do
            if Act.modeEnabled(m) and (Rt.ModeFail[m] or 0) < now then
                if Act.startMode(m) then return end
            end
        end
        if Cfg.ArenaBot and Rt.ArenaPause < now and due("arena", 12) then
            local started, empty = Act.arenaFight(false)
            if started then Rt.InMode, Rt.ModeSince, Rt.ModeLabel = "arena", now, "ARENA" return
            elseif empty then Rt.ArenaPause = now + 180 end
        end
        if Cfg.Scheduler and Cfg.TeamInf ~= "current" and due("teaminf", 20) then Act.applyTeam(Cfg.TeamInf) end
    end

    function Act.stopAll()
        local keys = {
            "Scheduler", "AutoStory", "AutoRaid", "AutoGuildBoss", "AutoRush", "AutoErush", "DungeonBot", "ArenaBot",
            "WorldBoss", "AutoRoll", "AutoFree", "AutoCrest", "AutoHatch", "AutoExtras", "AutoRamen", "AutoDupes",
            "AutoEvolve", "AutoSkill", "AutoScroll", "AutoBestTeam", "AutoBestGear", "AutoUpGear", "AutoSalvage",
            "AutoClaim", "AutoMissions", "AutoTavern", "AutoGuildDaily", "AutoTokenShop", "AutoAuctionMail", "OpenBags",
        }
        for _, k in ipairs(keys) do Cfg[k] = false end
        Act.endMode()
        runRefreshers()
        markDirty()
        notify(L("Automation", "ระบบอัตโนมัติ"), L("All automation stopped", "หยุดระบบอัตโนมัติทั้งหมดแล้ว"), "warn")
    end

    function Act.maxAll()
        notify(L("Account", "บัญชี"), L("Running full account max pass...", "กำลังอัปทุกอย่างให้สุด..."))
        guard("max", function()
            Act.dupes() Act.evolve() Act.equipBestTeam() task.wait(0.25)
            Act.scrolls() Act.skill() Act.bond() Act.bestGear() Act.upgradeGear()
        end)
        notify(L("Account", "บัญชี"), L("Max pass complete", "อัปเสร็จครบแล้ว"), "ok")
    end

    -------------------------------------------------------------------------
    -- 9. DYNAMIC OPTION LISTS
    -------------------------------------------------------------------------
    local Opt = {}
    function Opt.teams()
        return {
            {L("Current", "ทีมปัจจุบัน"), "current"}, {L("Best Power", "พลังสูงสุด"), "best"},
            {L("Slot 1", "ช่อง 1"), "slot1"}, {L("Slot 2", "ช่อง 2"), "slot2"},
            {L("Slot 3", "ช่อง 3"), "slot3"}, {L("Slot 4", "ช่อง 4"), "slot4"},
        }
    end
    function Opt.raidBoss()
        local out = {}
        if G.Raid and type(G.Raid.List) == "table" then
            for _, k in ipairs(G.Raid.List) do
                out[#out + 1] = {G.Raid.Bosses and G.Raid.Bosses[k] and G.Raid.Bosses[k].name or k, k}
            end
        end
        if #out == 0 then
            for _, k in ipairs({"raid_gun", "rb_void", "rb_skull", "rb_golem", "rb_frost", "rb_flame", "rb_twin", "sb_gold"}) do out[#out + 1] = {k, k} end
        end
        return out
    end
    function Opt.raidDiff()
        local out = {}
        if G.Raid and type(G.Raid.Diffs) == "table" then
            for i, v in ipairs(G.Raid.Diffs) do out[#out + 1] = {type(v) == "table" and v.name or ("Tier " .. i), i} end
        end
        if #out == 0 then for i = 1, 4 do out[i] = {"Tier " .. i, i} end end
        return out
    end
    function Opt.storyDiff()
        local out = {}
        if G.Story and type(G.Story.Diffs) == "table" then
            for i, v in ipairs(G.Story.Diffs) do out[#out + 1] = {type(v) == "table" and v.name or tostring(i), i} end
        end
        if #out == 0 then
            out = {{L("Normal", "ปกติ"), 1}, {L("Hard", "ยาก"), 2}, {L("Nightmare", "ฝันร้าย"), 3}, {L("Abyss", "อเวจี"), 4}}
        end
        return out
    end
    function Opt.rush()
        local out = {}
        if G.BossRush and type(G.BossRush.Rushes) == "table" then
            for _, r in ipairs(G.BossRush.Rushes) do if type(r) == "table" and r.id then out[#out + 1] = {r.name or r.id, r.id} end end
        end
        return #out > 0 and out or {{"Bijuu", "bijuu"}}
    end
    function Opt.erush()
        local out = {}
        local list = (G.ElemRush and type(G.ElemRush.List) == "table") and G.ElemRush.List or {"er_puck", "er_ifrit", "er_adam", "er_guanyin", "er_statue"}
        for _, k in ipairs(list) do
            local nm = G.Defs and G.Defs.Bosses and G.Defs.Bosses[k] and G.Defs.Bosses[k].name or string.gsub(k, "^er_", "")
            out[#out + 1] = {string.upper(nm), k}
        end
        return out
    end
    function Opt.banner()
        local out, seen = {}, {}
        local function add(id, nm)
            if type(id) == "string" and not seen[id] then seen[id] = true out[#out + 1] = {nm or id, id} end
        end
        for _, src in ipairs({"Banners", "ThemedBanners"}) do
            local t = G.Defs and G.Defs[src]
            if type(t) == "table" then
                for k, v in pairs(t) do
                    local id = type(v) == "table" and (v.id or v.key) or (type(k) == "string" and k)
                    add(id or (type(k) == "string" and k), type(v) == "table" and v.name or nil)
                end
            end
        end
        for _, id in ipairs({"goldenage", "cloverrivals", "tempest", "magus", "greattomb", "adolla"}) do add(id) end
        return out
    end
    function Opt.salvage()
        local out = {}
        if G.Meta and type(G.Meta.GearRarities) == "table" then
            for i, r in ipairs(G.Meta.GearRarities) do
                if i > 5 then break end
                out[#out + 1] = {"≤ " .. tostring(type(r) == "table" and r.name or i), i}
            end
        end
        return #out > 0 and out or {{"≤ Common", 1}, {"≤ Uncommon", 2}, {"≤ Rare", 3}, {"≤ Epic", 4}}
    end
    function Opt.meals()
        local out = {}
        if G.Ramen and type(G.Ramen.MealById) == "table" then
            for id, m in pairs(G.Ramen.MealById) do out[#out + 1] = {type(m) == "table" and m.name or tostring(id), id} end
            table.sort(out, function(a, b) return tostring(a[1]) < tostring(b[1]) end)
        end
        return #out > 0 and out or {{L("(loading...)", "(กำลังโหลด...)"), ""}}
    end
    function Opt.crestHero()
        local out = {{L("Team Leader", "หัวหน้าทีม"), "leader"}}
        local d = data()
        if d and type(d.team) == "table" then
            for _, k in ipairs(d.team) do out[#out + 1] = {Act.charName(k), k} end
        end
        return out
    end

    -------------------------------------------------------------------------
    -- 10. MODULAR PAGE BUILDERS (ZERO CHUNK LOCAL OVERFLOW)
    -------------------------------------------------------------------------
    local function safePage(name, fn)
        local ok, err = pcall(fn)
        if not ok then
            warn("[NF APL Page " .. name .. "] " .. tostring(err))
            notify("Page Error (" .. name .. ")", tostring(err), "err")
        end
    end

    safePage("Dashboard", function()
        local P = newPage("overview", "🏠", L("Dashboard", "แดชบอร์ด"))
        local hero = new("Frame", {BackgroundColor3 = TH.Panel, Size = UDim2.new(1, 0, 0, 92), ZIndex = 15}, P.full)
        corner(hero, 14)
        stroke(hero, TH.Stroke, 1)
        local hg = new("Frame", {BackgroundTransparency = 0.8, Size = UDim2.fromScale(1, 1), ZIndex = 15}, hero)
        corner(hg, 14)
        bindA(hg, "BackgroundColor3")
        new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1)})}, hg)
        local big = new("ImageLabel", {Image = UI.Avatar, BackgroundColor3 = TH.Row, Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(16, 16), ZIndex = 16}, hero)
        corner(big, 30)
        bindA(stroke(big, TH.Accent, 2, 0.1), "Color")
        Txt(hero, L("Welcome back, " .. LP.DisplayName, "ยินดีต้อนรับกลับ, " .. LP.DisplayName), 18, TH.WBold, TH.Text, {Position = UDim2.fromOffset(92, 18), Size = UDim2.new(1, -110, 0, 24), ZIndex = 16})
        local sub = Txt(hero, "", 12, TH.WMed, TH.Sub, {Position = UDim2.fromOffset(92, 46), Size = UDim2.new(1, -110, 0, 18), ZIndex = 16})
        UI.Live[#UI.Live + 1] = function()
            local mode = Rt.InMode and tx(Sched.Name[Rt.InMode]) or tx(L("Infinite Waves", "เวฟไม่สิ้นสุด"))
            sub.Text = "@" .. LP.Name .. "   •   " .. tx(L("Mode: ", "โหมด: ")) .. mode .. "   •   " .. Rt.Hook
        end

        local grid = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 170), ZIndex = 15}, P.full)
        new("UIGridLayout", {CellSize = UDim2.new(1 / 3, -8, 0, 78), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder}, grid)
        W.Tile(grid, L("GEMS", "เพชร"), "💎", function() local d = data() if d then return fmt(d.gems) end local g = readGuiGems() return g or "--" end)
        W.Tile(grid, L("PAID GEMS", "เพชรพิเศษ"), "💗", function() local d = data() if d then return fmt(d.paidGems or 0) end local _, p = readGuiGems() return p or "--" end)
        W.Tile(grid, L("TEAM POWER", "พลังทีม"), "⚡", function() local d = data() return d and fmt(Act.teamPower(d)) or "--" end)
        W.Tile(grid, L("BEST WAVE", "เวฟสูงสุด"), "🌊", function() local d = data() return d and tostring(d.best or 0) or "--" end)
        W.Tile(grid, L("CURRENT WAVE", "เวฟปัจจุบัน"), "🎯", function() return Rt.Wave > 0 and tostring(Rt.Wave) or "--" end)
        W.Tile(grid, L("CLIENT CLOCK", "ความเร็วไคลเอนต์"), "⏱️", function() return Cfg.Overdrive and (tostring(Cfg.OverMult) .. "x") or "1x" end)

        local qa = W.Card(P.c1, L("QUICK ACTIONS", "ทางลัด"))
        W.Button(qa, P, L("⚡ Max Everything Now", "⚡ อัปทุกอย่างให้สุดตอนนี้"), Act.maxAll, "primary")
        W.Button(qa, P, L("Equip Strongest Team", "จัดทีมแรงสุด"), Act.equipBestTeam)
        W.Button(qa, P, L("Claim All Rewards + Guild", "รับรางวัลทั้งหมด + กิลด์"), function() Act.claimAll(false) Act.guildDaily(false) end)
        W.Button(qa, P, L("Stop All Automation", "หยุดออโต้ทั้งหมด"), Act.stopAll, "danger")

        local st = W.Card(P.c2, L("LIVE STATUS", "สถานะสด"))
        W.Info(st, P, L("Game link", "การเชื่อมต่อเกม"), function() return Rt.Hook end)
        W.Info(st, P, L("Active mode", "โหมดที่รันอยู่"), function() return Rt.InMode and Sched.Name[Rt.InMode] or L("Infinite", "เวฟไม่สิ้นสุด") end)
        W.Info(st, P, L("Scheduler", "ตัวจัดคิวโหมด"), function() return Cfg.Scheduler and L("ON", "เปิด") or L("OFF", "ปิด") end)
        W.Info(st, P, L("Session pulls", "สุ่มรอบนี้"), function() return tostring(Rt.Pulls) end)
        W.Info(st, P, L("Session time", "เวลาเล่นรอบนี้"), function()
            local s = math.floor(os.clock() - Rt.Start)
            return string.format("%02d:%02d:%02d", math.floor(s / 3600), math.floor((s % 3600) / 60), s % 60)
        end)
    end)

    section(L("GAME MODES", "โหมดเกม"))

    safePage("Battle", function()
        local P = newPage("battle", "⚔️", L("Battle", "ต่อสู้"))
        local pr = W.Card(P.c1, L("PRIORITY", "ลำดับความสำคัญ"))
        W.Hint(pr, L("Top mode that is ready runs first. Tick to enable.", "โหมดบนสุดที่พร้อมจะรันก่อน ติ๊กเพื่อเปิดใช้"))
        W.Toggle(pr, P, L("Auto Mode Scheduler", "ตัวจัดคิวโหมดอัตโนมัติ"), "Scheduler", function(v)
            notify(L("Scheduler", "ตัวจัดคิว"), v and L("Scheduler running", "เริ่มจัดคิวโหมด") or L("Scheduler stopped", "หยุดจัดคิวโหมด"), v and "ok" or "warn")
        end)
        local list = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = TH.AY, ZIndex = 16}, pr)
        pad(list, 4, 2, 6, 6)
        vlist(list, 6)
        local function renderPrio()
            for _, c in ipairs(list:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
            for i, m in ipairs(Cfg.Priority) do
                local row = new("Frame", {BackgroundColor3 = TH.Row, Size = UDim2.new(1, 0, 0, 34), ZIndex = 16}, list)
                corner(row, 8)
                Txt(row, "⋮⋮", 12, TH.WBold, TH.Dim, {Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(14, 34), ZIndex = 17})
                Txt(row, tostring(i), 12, TH.WSemi, TH.Sub, {Position = UDim2.fromOffset(30, 0), Size = UDim2.fromOffset(16, 34), ZIndex = 17})
                Txt(row, tx(Sched.Name[m]), 13, TH.WMed, Cfg.PrioOn[m] and TH.Text or TH.Dim, {Position = UDim2.fromOffset(52, 0), Size = UDim2.new(1, -150, 1, 0), ZIndex = 17})
                local chk = new("TextButton", {
                    Text = Cfg.PrioOn[m] and "✓" or "", AutoButtonColor = false, FontFace = F(TH.WBold), TextSize = 11, TextColor3 = Color3.new(1, 1, 1),
                    BackgroundColor3 = Cfg.PrioOn[m] and TH.Accent or TH.Off, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -66, 0.5, 0), Size = UDim2.fromOffset(18, 18), ZIndex = 17,
                }, row)
                corner(chk, 5)
                local up = new("TextButton", {Text = "▲", AutoButtonColor = false, BackgroundTransparency = 1, FontFace = F(TH.WBold), TextSize = 10, TextColor3 = i > 1 and TH.Text or TH.Dim, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -34, 0.5, 0), Size = UDim2.fromOffset(24, 26), ZIndex = 17}, row)
                local dn = new("TextButton", {Text = "▼", AutoButtonColor = false, BackgroundTransparency = 1, FontFace = F(TH.WBold), TextSize = 10, TextColor3 = i < #Cfg.Priority and TH.Text or TH.Dim, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(24, 26), ZIndex = 17}, row)
                track(chk.MouseButton1Click:Connect(function() Cfg.PrioOn[m] = not Cfg.PrioOn[m] markDirty() renderPrio() end))
                track(up.MouseButton1Click:Connect(function() if i > 1 then Cfg.Priority[i], Cfg.Priority[i - 1] = Cfg.Priority[i - 1], Cfg.Priority[i] markDirty() renderPrio() end end))
                track(dn.MouseButton1Click:Connect(function() if i < #Cfg.Priority then Cfg.Priority[i], Cfg.Priority[i + 1] = Cfg.Priority[i + 1], Cfg.Priority[i] markDirty() renderPrio() end end))
            end
        end
        renderPrio()
        UI.Refreshers[#UI.Refreshers + 1] = renderPrio

        local tm = W.Card(P.c1, L("TEAM PER MODE", "ทีมแต่ละโหมด"))
        W.Dropdown(tm, P, L("Infinite Team", "ทีมเวฟไม่สิ้นสุด"), "TeamInf", Opt.teams)
        W.Dropdown(tm, P, L("Story Team", "ทีมสตอรี่"), "TeamStory", Opt.teams)
        W.Dropdown(tm, P, L("Raid Team", "ทีมเรด"), "TeamRaid", Opt.teams)
        W.Dropdown(tm, P, L("Guild Boss Team", "ทีมบอสกิลด์"), "TeamGuildBoss", Opt.teams)
        W.Dropdown(tm, P, L("Boss Rush Team", "ทีมบอสรัช"), "TeamRush", Opt.teams)
        W.Dropdown(tm, P, L("Elemental Team", "ทีมรัชธาตุ"), "TeamErush", Opt.teams)

        local od = W.Card(P.c1, L("CLIENT OVERDRIVE", "โอเวอร์ไดรฟ์ไคลเอนต์"))
        W.Toggle(od, P, L("Clock Overdrive", "เร่งนาฬิกาเกม"), "Overdrive", function(v)
            applyClock()
            notify(L("Overdrive", "โอเวอร์ไดรฟ์"), v and L("Client clock x" .. Cfg.OverMult, "เร่งไคลเอนต์ x" .. Cfg.OverMult) or L("Restored", "คืนค่าปกติ"), v and "ok" or "warn")
        end, L("Speeds up client battle pacing past 3x", "เร่งจังหวะแอนิเมชันและดีเลย์ฝั่งไคลเอนต์เกิน 3x"))
        W.Slider(od, P, L("Multiplier", "ตัวคูณ"), "OverMult", 1, 25, "x", function() if Cfg.Overdrive then applyClock() end end)

        local bt = W.Card(P.c2, L("BATTLE", "การต่อสู้"))
        W.Toggle(bt, P, L("Auto Battle", "ต่อสู้อัตโนมัติ"), "AutoBattle", function(v) fire("Setting", "auto", v) end)
        W.Segmented(bt, P, L("Battle Speed", "ความเร็วต่อสู้"), "Speed", {{"1x", 1}, {"2x", 2}, {"3x", 3}}, function(v) fire("Setting", "speed", v) end, 150)
        W.Toggle(bt, P, L("Focus Boss First", "โฟกัสบอสก่อน"), "FocusBoss")
        W.Dropdown(bt, P, L("Target Rule", "กฎเลือกเป้า"), "TargetMode", {
            {L("Boss > Highest HP", "บอส > เลือดมากสุด"), "boss"}, {L("Lowest HP", "เลือดน้อยสุด"), "low"}, {L("Highest HP", "เลือดมากสุด"), "high"},
        })
        W.Toggle(bt, P, L("Instant Auto Special", "กดอัลติทันที"), "AutoSpecial")
        W.Toggle(bt, P, L("Auto Gear Ability", "ใช้สกิลอุปกรณ์อัตโนมัติ"), "AutoGear")
        W.Dropdown(bt, P, L("Auto Revive", "ชุบอัตโนมัติ"), "Revive", {
            {L("Off", "ปิด"), "off"}, {L("Try Again", "เริ่มใหม่"), "again"}, {L("Token", "ใช้โทเค็น"), "token"},
        })
        W.Dropdown(bt, P, L("Secret Boss", "บอสลับ"), "SecretMode", {
            {L("Ask (Off)", "ถาม (ปิด)"), "off"}, {L("Auto Fight", "สู้อัตโนมัติ"), "fight"}, {L("Ignore", "ข้าม"), "ignore"},
        }, function(v)
            fire("Setting", "opt", {"sbAuto", v == "fight"})
            fire("Setting", "opt", {"sbIgnore", v == "ignore"})
        end)

        local inf = W.Card(P.c2, L("INFINITE WAVES", "เวฟไม่สิ้นสุด"))
        W.Toggle(inf, P, L("Pause Infinite", "หยุดเวฟชั่วคราว"), "PauseInf", function(v) fire("Setting", "hold", v) end)
        W.Toggle(inf, P, L("Infinite Reset", "รีเซ็ตเวฟอัตโนมัติ"), "InfReset", function(v) fire("Setting", "opt", {"waveReset", v and Cfg.ResetWave or 0}) end)
        W.Number(inf, P, L("Reset After Wave", "รีเซ็ตหลังเวฟ"), "ResetWave", 1, 99999, function(n) if Cfg.InfReset then fire("Setting", "opt", {"waveReset", n}) end end)

        local ig = W.Card(P.c2, L("IN-GAME AUTO", "ออโต้ในเกม"))
        W.Toggle(ig, P, L("Story Auto (native)", "ออโต้สตอรี่ (ในเกม)"), "NatStory", function(v) fire("Setting", "storyAuto", v) end)
        W.Toggle(ig, P, L("Raid Auto (native)", "ออโต้เรด (ในเกม)"), "NatRaid", function(v) fire("Setting", "raidAuto", v) end)
        W.Toggle(ig, P, L("Boss Rush Auto (native)", "ออโต้บอสรัช (ในเกม)"), "NatRush", function(v) fire("Setting", "opt", {"rushAuto", v}) end)
        W.Toggle(ig, P, L("Skip Summon Animation", "ข้ามแอนิเมชันสุ่ม"), "SkipSummonAnim", function(v) fire("Setting", "opt", {"skipSummon", v}) end)
        W.Toggle(ig, P, L("Hide Summon Screen", "ซ่อนหน้าจอสุ่ม"), "HideSummon", function(v) fire("Setting", "opt", {"hideSummon", v}) end)
        W.Toggle(ig, P, L("Crest Auto Skip", "ข้ามเครสต์อัตโนมัติ"), "CrestSkip", function(v) fire("Setting", "crestSkip", v) end)
        W.Buttons(ig, P, {{L("Resync", "ซิงก์ใหม่"), function() fire("Resync") end}, {L("Ready", "พร้อม"), function() fire("Ready") end}})
    end)

    safePage("Story", function()
        local P = newPage("story", "📖", L("Story", "สตอรี่"))
        local sc = W.Card(P.c1, L("STORY FARM", "ฟาร์มสตอรี่"))
        W.Slider(sc, P, L("Chapter", "บท"), "StoryCh", 1, 20, "")
        W.Dropdown(sc, P, L("Difficulty", "ความยาก"), "StoryDiff", Opt.storyDiff)
        W.Toggle(sc, P, L("Auto Story Loop", "วนสตอรี่อัตโนมัติ"), "AutoStory")
        W.Toggle(sc, P, L("Go Next Stage After Clear", "ไปด่านถัดไปเมื่อผ่าน"), "StoryNext", nil, L("Off = retry the same stage", "ปิด = เล่นด่านเดิมซ้ำ"))
        W.Buttons(sc, P, {{L("Start", "เริ่ม"), function() Act.startMode("story", true) end, "primary"}, {L("Next", "ถัดไป"), function() invoke("Story", "next") end}})
        W.Buttons(sc, P, {{L("Retry", "เล่นซ้ำ"), function() invoke("Story", "retry") end}, {L("Leave", "ออก"), function() invoke("Story", "leave") Act.endMode() end, "danger"}})

        local info = W.Card(P.c2, L("STORY INFO", "ข้อมูลสตอรี่"))
        W.Hint(info, L("On storyend the hub sends next or retry automatically. Pair with Battle > Priority to rotate Story with Raid & Rush.", "เมื่อจบด่าน ระบบจะส่ง next หรือ retry ให้อัตโนมัติ ใช้คู่กับ Battle > Priority เพื่อสลับโหมดเอง"))
        W.Info(info, P, L("Assigned team", "ทีมที่ตั้งไว้"), function() return Cfg.TeamStory end)
    end)

    safePage("RaidRush", function()
        local P = newPage("raid", "🛡️", L("Raid & Rush", "เรด & รัช"))
        local rc = W.Card(P.c1, L("RAID", "เรด"))
        W.Dropdown(rc, P, L("Boss", "บอส"), "RaidBoss", Opt.raidBoss)
        W.Dropdown(rc, P, L("Difficulty", "ความยาก"), "RaidDiff", Opt.raidDiff)
        W.Toggle(rc, P, L("Auto Raid Loop", "วนเรดอัตโนมัติ"), "AutoRaid")
        W.Buttons(rc, P, {{L("Create + Start", "สร้าง + เริ่ม"), function() Act.startMode("raid", true) end, "primary"}, {L("Leave", "ออก"), function() invoke("Raid", "leave") Act.endMode() end, "danger"}})

        local gb = W.Card(P.c1, L("GUILD BOSS & DUMMY", "บอสกิลด์ & หุ่นฝึก"))
        W.Toggle(gb, P, L("Auto Guild Boss", "ตีบอสกิลด์อัตโนมัติ"), "AutoGuildBoss")
        W.Buttons(gb, P, {
            {L("Fight Guild Boss", "ตีบอสกิลด์"), function() Act.startMode("guildboss", true) end, "primary"},
            {L("Claim Boss", "รับของบอส"), function() invoke("Guild", "bossclaim") end},
        })
        W.Buttons(gb, P, {{L("Start Dummy", "เริ่มหุ่นฝึก"), function() invoke("Dummy", "start") end}, {L("Quit Dummy", "ออกหุ่นฝึก"), function() invoke("Dummy", "quit") end, "danger"}})

        local ru = W.Card(P.c2, L("BOSS RUSH", "บอสรัช"))
        W.Dropdown(ru, P, L("Rush", "รัช"), "RushId", Opt.rush)
        W.Toggle(ru, P, L("Auto Boss Rush", "บอสรัชอัตโนมัติ"), "AutoRush", nil, L("Auto continue on every win", "กดไปต่ออัตโนมัติทุกครั้งที่ชนะ"))
        W.Buttons(ru, P, {
            {L("Start", "เริ่ม"), function() Act.startMode("rush", true) end, "primary"},
            {L("Continue", "ไปต่อ"), function() invoke("Rush", "continue") end},
            {L("Leave", "ออก"), function() invoke("Rush", "leave") Act.endMode() end, "danger"},
        })

        local er = W.Card(P.c2, L("ELEMENTAL RUSH", "รัชธาตุ"))
        W.Dropdown(er, P, L("Boss", "บอส"), "ErushKey", Opt.erush)
        W.Toggle(er, P, L("Auto Elemental Rush", "รัชธาตุอัตโนมัติ"), "AutoErush")
        W.Buttons(er, P, {{L("Start", "เริ่ม"), function() Act.startMode("erush", true) end, "primary"}, {L("Leave", "ออก"), function() invoke("Elem", "leave") Act.endMode() end, "danger"}})
    end)

    safePage("DungeonArena", function()
        local P = newPage("dungeon", "👑", L("Dungeon & Arena", "ดันเจี้ยน & อารีน่า"))
        local dg = W.Card(P.c1, L("DUNGEON GOD MODE", "ดันเจี้ยนโหมดเทพ"))
        W.Toggle(dg, P, L("Perfect Crit & Perfect Dodge", "คริเพอร์เฟกต์ & หลบเพอร์เฟกต์"), "PerfectMini", nil, L("Taps the green zone on every timing bar", "กดตรงโซนเขียวของแถบจังหวะทุกครั้ง"))
        W.Toggle(dg, P, L("AFK Dungeon Bot", "บอทดันเจี้ยน AFK"), "DungeonBot", nil, L("Draft, turns, boons & restart hands-free", "เลือกตัว เล่นเทิร์น เลือกบัฟ และเริ่มใหม่เอง"))
        W.Dropdown(dg, P, L("Boon Priority", "บัฟที่เลือกก่อน"), "BoonPrio", {
            {L("Rare Boost", "บัฟหายาก"), "rare"}, {L("Chest", "หีบ"), "chest"}, {L("Boost", "บัฟปกติ"), "common"}, {L("Cursed", "บัฟต้องสาป"), "cursed"},
        })
        W.Buttons(dg, P, {{L("Play Solo", "เล่นเดี่ยว"), function() Act.startMode("dungeon", true) end, "primary"}, {L("Leave", "ออก"), function() invoke("Dungeon", "leave", nil) Act.endMode() end, "danger"}})

        local ar = W.Card(P.c2, L("ARENA SNIPER", "สไนเปอร์อารีน่า"))
        W.Toggle(ar, P, L("Auto Arena (weakest first)", "อารีน่าอัตโนมัติ (อ่อนสุดก่อน)"), "ArenaBot", nil, L("Prefers bots, then lowest power", "เลือกบอทก่อน แล้วค่อยพลังต่ำสุด"))
        W.Button(ar, P, L("Snipe Weakest Now", "ตีตัวอ่อนสุดตอนนี้"), function()
            if Act.arenaFight(true) then Rt.InMode, Rt.ModeSince = "arena", os.clock() end
        end, "primary")

        local wb = W.Card(P.c2, L("WORLD BOSS & OVERWORLD", "บอสโลก & แมพหลัก"))
        W.Toggle(wb, P, L("Auto World Boss", "ตีบอสโลกอัตโนมัติ"), "WorldBoss")
        W.Toggle(wb, P, L("Auto Open Loot Bags", "เปิดถุงรางวัลอัตโนมัติ"), "OpenBags")
        W.Toggle(wb, P, L("Overworld Auto Fight", "ตีมอนในแมพอัตโนมัติ"), "WorldFight", function(v) fire("World", "fight", v) end)
        W.Button(wb, P, L("Open All Bags Now", "เปิดถุงทั้งหมดตอนนี้"), Act.openBags)
    end)

    section(L("SUMMON & UNITS", "กาชา & ยูนิต"))

    safePage("Summon", function()
        local P = newPage("summon", "✨", L("Summon", "สุ่มกาชา"))
        local bn = W.Card(P.c1, L("BANNER", "ตู้กาชา"))
        W.Dropdown(bn, P, L("Banner", "ตู้"), "Banner", Opt.banner)
        W.Segmented(bn, P, L("Tier", "ระดับ"), "Tier", {{L("Normal", "ปกติ"), "normal"}, {L("Gold", "ทอง"), "gold"}, {L("Diamond", "เพชร"), "diamond"}}, nil, 170)
        W.Segmented(bn, P, L("Pulls", "จำนวน"), "RollN", {{"x1", 1}, {"x10", 10}, {"x50", 50}}, nil, 150)
        W.Dropdown(bn, P, L("Stop When Hit", "หยุดเมื่อได้"), "StopRar", {
            {L("Never", "ไม่หยุด"), 0}, {L("Legendary+", "เลเจนดารี+"), 3}, {L("Mythic+", "มิธิก+"), 4}, {L("Secret", "ซีเคร็ต"), 5},
        })
        W.Toggle(bn, P, L("Auto Summon", "สุ่มอัตโนมัติ"), "AutoRoll")
        W.Toggle(bn, P, L("Auto Free Pulls", "รับสุ่มฟรีอัตโนมัติ"), "AutoFree")
        W.Button(bn, P, L("Summon Now", "สุ่มตอนนี้"), function()
            local ok, msg = Act.summon(false)
            if not ok then notify(L("Summon", "สุ่ม"), tostring(msg or tx(L("Failed", "ไม่สำเร็จ"))), "warn") end
        end, "primary")

        local ss = W.Card(P.c2, L("SESSION", "สถิติรอบนี้"))
        W.Info(ss, P, L("Pulls this session", "จำนวนสุ่มรอบนี้"), function() return tostring(Rt.Pulls) end)
        W.Info(ss, P, L("Best hit (Mythic+)", "ตัวดีสุด (มิธิก+)"), function() return Rt.BestHit end)
        W.Info(ss, P, L("Gems", "เพชร"), function() local d = data() return d and fmt(d.gems) or (readGuiGems() or "--") end)
        W.Hint(ss, L("RNG is server-side; the hub automates rolling & stops on target rarity.", "ผลกาชาสุ่มฝั่งเซิร์ฟเวอร์ ฮับช่วยสุ่มและหยุดตามระดับที่ตั้งไว้"))
    end)

    safePage("Heroes", function()
        local P = newPage("heroes", "🦸", L("Heroes", "ฮีโร่"))
        local mx = W.Card(P.c1, L("ACCOUNT MAXER", "อัปบัญชีอัตโนมัติ"))
        W.Button(mx, P, L("⚡ Max Everything Now", "⚡ อัปทุกอย่างให้สุดตอนนี้"), Act.maxAll, "primary")
        W.Toggle(mx, P, L("Auto Fuse Dupes", "รวมตัวซ้ำอัตโนมัติ"), "AutoDupes")
        W.Toggle(mx, P, L("Auto Awaken", "ปลุกพลังอัตโนมัติ"), "AutoEvolve")
        W.Toggle(mx, P, L("Auto Skill Tree", "อัปสกิลทรีอัตโนมัติ"), "AutoSkill")
        W.Toggle(mx, P, L("Auto Feed Scrolls", "ป้อนสกรอลล์อัตโนมัติ"), "AutoScroll")
        W.Toggle(mx, P, L("Keep Strongest Team", "คงทีมแรงสุดตลอด"), "AutoBestTeam")
        W.Buttons(mx, P, {{L("Best Team", "ทีมแรงสุด"), Act.equipBestTeam}, {L("Bond Leader", "บอนด์หัวหน้า"), Act.bond}})

        local ti = W.Card(P.c2, L("TEAM", "ทีม"))
        W.Info(ti, P, L("Team power", "พลังทีม"), function() return fmt(Act.teamPower()) end)
        for i = 1, 4 do
            W.Info(ti, P, L("Slot " .. i, "ช่อง " .. i), function()
                local d = data()
                local k = d and type(d.team) == "table" and d.team[i]
                return k and Act.charName(k) or "-"
            end)
        end
        W.Info(ti, P, L("Owned units", "ยูนิตที่มี"), function()
            local d, n = data(), 0
            if d and type(d.owned) == "table" then for _ in pairs(d.owned) do n = n + 1 end end
            return tostring(n)
        end)
    end)

    safePage("Gear", function()
        local P = newPage("gear", "🗡️", L("Gear", "อุปกรณ์"))
        local sg = W.Card(P.c1, L("SMART GEAR", "อุปกรณ์อัจฉริยะ"))
        W.Toggle(sg, P, L("Auto Equip Best Gear", "ใส่ของดีสุดอัตโนมัติ"), "AutoBestGear")
        W.Toggle(sg, P, L("Auto Upgrade Team Gear", "อัปของทีมอัตโนมัติ"), "AutoUpGear")
        W.Button(sg, P, L("Equip Best Gear Now", "ใส่ของดีสุดตอนนี้"), Act.bestGear, "primary")
        W.Buttons(sg, P, {{L("Take Reforge", "รับค่าใหม่"), function() invoke("Gear", "take") end}, {L("Keep Old", "เก็บค่าเดิม"), function() invoke("Gear", "keep") end}})

        local sv = W.Card(P.c2, L("SAFE SALVAGE", "ย่อยของแบบปลอดภัย"))
        W.Dropdown(sv, P, L("Salvage Up To", "ย่อยถึงระดับ"), "SalvageMax", Opt.salvage)
        W.Toggle(sv, P, L("Auto Salvage", "ย่อยของอัตโนมัติ"), "AutoSalvage")
        W.Button(sv, P, L("Salvage Now", "ย่อยตอนนี้"), function() Act.salvage(true) end, "danger")
        W.Hint(sv, L("Locked gear and anything worn by any fighter is always skipped.", "ของที่ล็อกและของที่ฮีโร่ใส่อยู่จะถูกข้ามเสมอ"))
    end)

    safePage("PetsFood", function()
        local P = newPage("pets", "🐾", L("Pets & Food", "สัตว์เลี้ยง & อาหาร"))
        local pe = W.Card(P.c1, L("PETS", "สัตว์เลี้ยง"))
        W.Segmented(pe, P, L("Egg", "ไข่"), "EggKind", {{L("Normal", "ปกติ"), "hatch"}, {L("Beast", "บีสต์"), "beast"}}, nil, 150)
        W.Segmented(pe, P, L("Amount", "จำนวน"), "HatchN", {{"x1", 1}, {"x10", 10}}, nil, 120)
        W.Toggle(pe, P, L("Auto Hatch", "ฟักไข่อัตโนมัติ"), "AutoHatch")
        W.Toggle(pe, P, L("Auto Clean Extras", "ล้างตัวซ้ำอัตโนมัติ"), "AutoExtras")
        W.Buttons(pe, P, {{L("Hatch Now", "ฟักตอนนี้"), function() Act.hatch(true) end, "primary"}, {L("Clean Extras", "ล้างตัวซ้ำ"), function() invoke("Pet", "extras") end}})

        local fd = W.Card(P.c2, L("RAMEN BUFF", "บัฟราเมง"))
        W.Dropdown(fd, P, L("Meal", "เมนู"), "RamenMeal", Opt.meals, nil, 160)
        W.Toggle(fd, P, L("Auto Cook & Eat", "ทำและกินอัตโนมัติ"), "AutoRamen", nil, L("Re-eats when the buff expires", "กินใหม่เมื่อบัฟหมด"))
        W.Button(fd, P, L("Cook + Eat Now", "ทำ + กินตอนนี้"), function() Act.ramen(true) end, "primary")
    end)

    safePage("Crest", function()
        local P = newPage("crest", "🔮", L("Crest", "เครสต์"))
        local cr = W.Card(P.c1, L("CREST SNIPER", "สไนเปอร์เครสต์"))
        W.Dropdown(cr, P, L("Hero", "ฮีโร่"), "CrestHero", Opt.crestHero, nil, 160)
        W.Dropdown(cr, P, L("Stop At", "หยุดเมื่อได้"), "CrestMin", {
            {L("Epic+", "เอพิก+"), 2}, {L("Legendary+", "เลเจนดารี+"), 3}, {L("Mythic+", "มิธิก+"), 4}, {L("Secret", "ซีเคร็ต"), 5},
        })
        W.Toggle(cr, P, L("Auto Reroll Crest", "สุ่มเครสต์อัตโนมัติ"), "AutoCrest", nil, L("Keeps upgrades only, stops at target", "เก็บเฉพาะที่ดีกว่า หยุดเมื่อถึงเป้า"))
        W.Buttons(cr, P, {{L("Keep Old", "เก็บอันเดิม"), function() invoke("Crest", "keep") end}, {L("Equip New", "ใส่อันใหม่"), function() invoke("Crest", "replace") end, "primary"}})

        local ci = W.Card(P.c2, L("CREST INFO", "ข้อมูลเครสต์"))
        W.Info(ci, P, L("Crest tokens", "โทเค็นเครสต์"), function() local d = data() return d and fmt(d.crestTokens or 0) or "--" end)
        W.Info(ci, P, L("Leader crest", "เครสต์หัวหน้า"), function()
            local d, CR = data(), G.Crests
            local k = d and type(d.team) == "table" and d.team[1]
            if not (k and CR and type(CR.Of) == "function") then return "-" end
            local ok, c = pcall(CR.Of, d, k)
            return ok and c and CR.Defs[c] and CR.Defs[c].name or "-"
        end)
    end)

    section(L("AUTOMATION", "ระบบอัตโนมัติ"))

    safePage("Rewards", function()
        local P = newPage("rewards", "🎁", L("Rewards", "รางวัล"))
        local rw = W.Card(P.c1, L("AUTO CLAIM", "รับรางวัลอัตโนมัติ"))
        W.Toggle(rw, P, L("Auto Claim All", "รับทั้งหมดอัตโนมัติ"), "AutoClaim", nil, L("Daily, group, missions, bonus, offline", "รายวัน กลุ่ม ภารกิจ โบนัส ออฟไลน์"))
        W.Toggle(rw, P, L("Auto Claim Each Mission", "รับภารกิจทีละอันอัตโนมัติ"), "AutoMissions")
        W.Toggle(rw, P, L("Auto Collect Tavern", "เก็บโรงเตี๊ยมอัตโนมัติ"), "AutoTavern")
        W.Button(rw, P, L("Claim Everything Now", "รับทุกอย่างตอนนี้"), function()
            Act.claimAll(true) Act.missions() Act.tavern()
            notify(L("Rewards", "รางวัล"), L("Everything claimed", "รับครบแล้ว"), "ok")
        end, "primary")

        local cd = W.Card(P.c2, L("CODES", "โค้ด"))
        W.TextInput(cd, P, L("Enter code...", "ใส่โค้ด..."), L("Redeem", "แลก"), function(text, box)
            local code = string.gsub(text or "", "%s+", "")
            if code == "" then return end
            local ok, res = invoke("Code", code)
            if okRes(ok, res) then notify(L("Code", "โค้ด"), L("Redeemed " .. code, "แลกโค้ด " .. code .. " แล้ว"), "ok") box.Text = ""
            else notify(L("Code", "โค้ด"), tostring(type(res) == "table" and res.msg or tx(L("Invalid or used", "โค้ดผิดหรือใช้แล้ว"))), "err") end
        end)
    end)

    safePage("GuildShop", function()
        local P = newPage("shop", "🏰", L("Guild & Shop", "กิลด์ & ร้านค้า"))
        local gd = W.Card(P.c1, L("GUILD DAILY", "กิลด์รายวัน"))
        W.Toggle(gd, P, L("Auto Guild Check-in & Claim", "เช็กชื่อ & รับของกิลด์อัตโนมัติ"), "AutoGuildDaily")
        W.Button(gd, P, L("Check-in & Claim Guild Now", "เช็กชื่อ & รับของกิลด์ตอนนี้"), function() Act.guildDaily(true) end, "primary")

        local ts = W.Card(P.c1, L("TOKEN SHOP", "ร้านโทเค็น"))
        W.Toggle(ts, P, L("Auto Buy Affordable Items", "ซื้อของที่ซื้อได้อัตโนมัติ"), "AutoTokenShop")
        W.Button(ts, P, L("Buy All Affordable Now", "ซื้อทั้งหมดตอนนี้"), function() Act.tokenShop(true) end, "primary")

        local bg = W.Card(P.c2, L("LOOT BAGS", "ถุงรางวัล"))
        W.Toggle(bg, P, L("Auto Open Bags", "เปิดถุงอัตโนมัติ"), "OpenBags")
        W.Button(bg, P, L("Open World Boss & Guild Bags", "เปิดถุงบอสโลก & กิลด์"), Act.openBags)
    end)

    safePage("Auction", function()
        local P = newPage("auction", "🔨", L("Auction", "ประมูล"))
        local au = W.Card(P.c1, L("AUCTION MAIL & SYNC", "จดหมายประมูล & ซิงก์"))
        W.Toggle(au, P, L("Auto Claim Auction Mail", "รับจดหมายประมูลอัตโนมัติ"), "AutoAuctionMail", nil, L("Collects won items & sold gems automatically", "เก็บของที่ประมูลได้และเพชรที่ขายได้อัตโนมัติ"))
        W.Buttons(au, P, {
            {L("Claim Mail Now", "รับจดหมายตอนนี้"), function() Act.auctionMail(true) end, "primary"},
            {L("Sync My Auctions", "ซิงก์รายการของฉัน"), function() invoke("Auction", "mine") notify(L("Auction", "ประมูล"), L("Synced", "ซิงก์แล้ว"), "ok") end},
        })
        local ai = W.Card(P.c2, L("BALANCE", "ยอดเงิน"))
        W.Info(ai, P, L("Gems", "เพชร"), function() local d = data() return d and fmt(d.gems) or (readGuiGems() or "--") end)
        W.Info(ai, P, L("Paid gems", "เพชรพิเศษ"), function() local d = data() return d and fmt(d.paidGems or 0) or "--" end)
    end)

    section(L("SYSTEM", "ระบบ"))

    safePage("Settings", function()
        local P = newPage("settings", "⚙️", L("Settings", "ตั้งค่า"))
        local ui = W.Card(P.c1, L("INTERFACE", "หน้าตา"))
        W.Segmented(ui, P, L("Language", "ภาษา"), "Lang", {{"ไทย", "th"}, {"English", "en"}}, function(v) Lang.cur = v applyLang() end, 150)
        W.Dropdown(ui, P, L("Accent Color", "สีหลัก"), "Accent", {
            {L("Violet", "ม่วง"), "violet"}, {L("Cyan", "ฟ้า"), "cyan"}, {L("Pink", "ชมพู"), "pink"},
            {L("Gold", "ทอง"), "gold"}, {L("Emerald", "เขียวมรกต"), "emerald"}, {L("Crimson", "แดง"), "crimson"},
        }, function(v) applyAccent(v) end)
        W.Toggle(ui, P, L("Aurora Border & Glow", "ขอบแสง Aurora"), "GlowFX", function(v)
            UI.Glow.Visible, UI.Glow2.Visible, UI.Wash.Visible = v, v, v
        end)
        W.Slider(ui, P, L("UI Scale", "ขนาด UI"), "Scale", 60, 130, "%", fitScale)
        W.Button(ui, P, L("Change Toggle Key", "เปลี่ยนปุ่มเปิด/ปิด"), function()
            Rt.WaitKey = true
            notify(L("Keybind", "ปุ่มลัด"), L("Press any key...", "กดปุ่มที่ต้องการ..."))
        end)
        W.Info(ui, P, L("Current key", "ปุ่มปัจจุบัน"), function() return Rt.WaitKey and "..." or Cfg.ToggleKey end)

        local cf = W.Card(P.c1, L("CONFIG", "การตั้งค่า"))
        W.Toggle(cf, P, L("Auto Save", "บันทึกอัตโนมัติ"), "AutoSave", nil, canFS() and L("Saved to workspace/" .. CFG_PATH, "บันทึกที่ workspace/" .. CFG_PATH) or L("Executor has no writefile", "ตัวรันไม่รองรับ writefile"))
        W.Buttons(cf, P, {
            {L("Save", "บันทึก"), function() notify(L("Config", "ตั้งค่า"), saveCfg() and L("Saved", "บันทึกแล้ว") or L("Save failed", "บันทึกไม่ได้"), "ok") end, "primary"},
            {L("Load", "โหลด"), function() if loadCfg() then Lang.cur = Cfg.Lang applyAccent(Cfg.Accent) applyLang() fitScale() notify(L("Config", "ตั้งค่า"), L("Loaded", "โหลดแล้ว"), "ok") end end},
            {L("Reset", "รีเซ็ต"), function()
                for k, v in pairs(DEFAULTS) do Cfg[k] = deepCopy(v) end
                Lang.cur = Cfg.Lang applyAccent(Cfg.Accent) applyLang() fitScale() markDirty()
                notify(L("Config", "ตั้งค่า"), L("Defaults restored", "คืนค่าเริ่มต้นแล้ว"), "warn")
            end, "danger"},
        })

        local pf = W.Card(P.c2, L("PERFORMANCE & PLAYER", "ประสิทธิภาพ & ผู้เล่น"))
        W.Toggle(pf, P, L("FPS Boost (no FX)", "เพิ่ม FPS (ปิดเอฟเฟกต์)"), "FpsBoost", function(v)
            fire("Setting", "opt", {"fx", v and 0 or 2})
            fire("Setting", "opt", {"shake", not v})
            if v then pcall(function() for _, o in ipairs(workspace:GetDescendants()) do if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") then o.Enabled = false end end end) end
        end)
        W.Toggle(pf, P, L("Anti-AFK", "กันหลุด AFK"), "AntiAfk")
        W.Toggle(pf, P, L("Custom WalkSpeed", "ปรับความเร็วเดิน"), "WalkOn", function(v)
            local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
            if h and not v then h.WalkSpeed = 16 end
        end)
        W.Slider(pf, P, L("WalkSpeed", "ความเร็วเดิน"), "Walk", 16, 120, "")

        local ab = W.Card(P.c2, L("ABOUT", "เกี่ยวกับ"))
        W.Info(ab, P, L("Executor", "ตัวรัน"), function()
            if type(identifyexecutor) == "function" then local ok, n = pcall(identifyexecutor) if ok and n then return tostring(n) end end
            return "Unknown"
        end)
        W.Info(ab, P, L("Live hook (getgc)", "ลิงก์ตารางเกม (getgc)"), function() return type(getgc) == "function" and L("Supported", "รองรับ") or L("Not supported", "ไม่รองรับ") end)
        W.Info(ab, P, L("Edition", "เวอร์ชัน"), function() return "Aurora OS 3.5" end)
        W.Button(ab, P, L("Unload Hub", "ปิดฮับ"), function() if GENV.NF_APL then GENV.NF_APL.Cleanup() end end, "danger")
    end)

    -------------------------------------------------------------------------
    -- 11. TITLE BAR INTERACTIONS (MACOS LIGHTS, AVATAR ORB, SEARCH, PROFILE)
    -------------------------------------------------------------------------
    local function wireTitlebar()
        local orb = new("TextButton", {
            Text = "", AutoButtonColor = false, BackgroundColor3 = TH.Panel, Size = UDim2.fromOffset(56, 56),
            Position = UDim2.new(0, 24, 0.5, -28), Visible = false, ZIndex = 150,
        }, UI.SG)
        corner(orb, 28)
        UI.OrbGrad = new("UIGradient", {}, stroke(orb, Color3.new(1, 1, 1), 2.5, 0))
        bindA(UI.OrbGrad, "Color", "prism")
        local oImg = new("ImageLabel", {Image = UI.Avatar, BackgroundTransparency = 1, Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), ZIndex = 151}, orb)
        corner(oImg, 24)
        UI.Orb = orb

        local function showWin(v)
            Rt.Hidden = not v
            UI.Holder.Visible = v
            orb.Visible = not v
            if v then
                local target = UI.HScale.Scale
                UI.HScale.Scale = target * 0.93
                tw(UI.HScale, 0.22, {Scale = target})
            end
            closePopups()
        end
        UI.ShowWin = showWin

        local function setCollapsed(c)
            Rt.Collapsed = c
            closePopups()
            if c then
                UI.Body.Visible = false
                tw(UI.Holder, 0.24, {Size = UDim2.fromOffset(UI.Base.W, 59)})
            else
                tw(UI.Holder, 0.24, {Size = UDim2.fromOffset(UI.Base.W, UI.Base.H)})
                task.delay(0.1, function() if not Rt.Collapsed then UI.Body.Visible = true end end)
            end
        end

        local function setZoom(z)
            Rt.Zoomed = z
            UI.Base.W, UI.Base.H = z and 1020 or 860, z and 680 or 580
            if not Rt.Collapsed then tw(UI.Holder, 0.24, {Size = UDim2.fromOffset(UI.Base.W, UI.Base.H)}) end
            fitScale()
        end

        local function mkLight(i, col, glyph, cb)
            local b = new("TextButton", {
                Text = "", AutoButtonColor = false, BackgroundColor3 = col,
                Size = UDim2.fromOffset(13, 13), Position = UDim2.fromOffset((i - 1) * 20, 0), ZIndex = 22,
            }, UI.Lights)
            corner(b, 7)
            stroke(b, col:Lerp(Color3.new(0, 0, 0), 0.3), 1, 0.2)
            local g = Txt(b, glyph, 11, TH.WBold, Color3.fromRGB(55, 18, 10), {Size = UDim2.fromScale(1, 1), TextXAlignment = TH.XC, TextTransparency = 1, ZIndex = 23})
            UI.LightGlyphs[#UI.LightGlyphs + 1] = g
            track(b.MouseButton1Click:Connect(cb))
        end

        mkLight(1, TH.Red, "×", function()
            showWin(false)
            notify(L("Hidden", "ซ่อนหน้าต่าง"), L("Tap the avatar orb or press " .. Cfg.ToggleKey, "แตะวงกลมรูปโปรไฟล์ หรือกด " .. Cfg.ToggleKey))
        end)
        mkLight(2, TH.Yellow, "–", function() setCollapsed(not Rt.Collapsed) end)
        mkLight(3, TH.MacGreen, "+", function() setZoom(not Rt.Zoomed) end)

        local function makeDrag(handle, target, onTap)
            local drag, moved, sPos, sInp = false, false, nil, nil
            track(handle.InputBegan:Connect(function(i)
                if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                    drag, moved, sPos, sInp = true, false, target.Position, i.Position
                    local c
                    c = i.Changed:Connect(function()
                        if i.UserInputState == Enum.UserInputState.End then
                            drag = false
                            if c then c:Disconnect() end
                            if not moved and onTap then task.spawn(onTap) end
                        end
                    end)
                end
            end))
            track(Svc.UIS.InputChanged:Connect(function(i)
                if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                    local d = i.Position - sInp
                    if d.Magnitude > 5 then moved = true end
                    if moved then target.Position = UDim2.new(sPos.X.Scale, sPos.X.Offset + d.X, sPos.Y.Scale, sPos.Y.Offset + d.Y) end
                end
            end))
        end
        makeDrag(UI.TitleBar, UI.Holder, nil)
        makeDrag(orb, orb, function() showWin(true) end)

        -- Language quick switch
        local lBtns = {}
        local function refLang()
            for _, b in ipairs(lBtns) do
                local on = Lang.cur == b.v
                b.o.BackgroundTransparency = on and 0 or 1
                b.o.TextColor3 = on and TH.Text or TH.Sub
            end
            if UI.CurPage and UI.Pages[UI.CurPage] then UI.CrumbB.Text = tx(UI.Pages[UI.CurPage].title) end
        end
        for _, o in ipairs({{"TH", "th"}, {"EN", "en"}}) do
            local b = new("TextButton", {
                AutoButtonColor = false, BackgroundColor3 = TH.Sel, BackgroundTransparency = 1,
                Size = UDim2.new(0.5, -1, 1, 0), FontFace = F(TH.WBold), TextSize = 11, Text = o[1], TextColor3 = TH.Sub, ZIndex = 22,
            }, UI.LangSeg)
            corner(b, 6)
            lBtns[#lBtns + 1] = {o = b, v = o[2]}
            track(b.MouseButton1Click:Connect(function() Lang.cur, Cfg.Lang = o[2], o[2] markDirty() applyLang() end))
        end
        refLang()
        UI.Refreshers[#UI.Refreshers + 1] = refLang

        -- Search across all pages (TH + EN)
        local sOpen = false
        local function matchVal(val, q)
            if q == "" then return true end
            if string.find(string.lower(tx(val)), q, 1, true) then return true end
            if type(val) == "table" then
                if string.find(string.lower(val.en or ""), q, 1, true) or string.find(val.th or "", q, 1, true) then return true end
            end
            return false
        end
        local function applySearch(raw)
            local q = string.lower(raw or "")
            local first = nil
            for _, id in ipairs(UI.PageOrder) do
                local Pg = UI.Pages[id]
                local hit = q ~= "" and matchVal(Pg.title, q)
                local any = q == "" or hit
                for _, r in ipairs(Pg.rows) do
                    local m = q == "" or hit or matchVal(r.val, q)
                    r.obj.Visible = m
                    if m then any = true end
                end
                Pg.btn.Visible = any
                if any and not first then first = id end
            end
            if q ~= "" and UI.CurPage and not UI.Pages[UI.CurPage].btn.Visible and first then selectPage(first) end
        end
        track(UI.SearchBtn.MouseButton1Click:Connect(function()
            sOpen = not sOpen
            if sOpen then
                UI.SearchBox.Visible = true
                tw(UI.SearchBox, 0.2, {Size = UDim2.fromOffset(186, 30)})
                UI.SearchBox:CaptureFocus()
            else
                UI.SearchBox.Text = ""
                applySearch("")
                tw(UI.SearchBox, 0.2, {Size = UDim2.fromOffset(0, 30)})
                task.delay(0.2, function() if not sOpen then UI.SearchBox.Visible = false end end)
            end
        end))
        track(UI.SearchBox:GetPropertyChangedSignal("Text"):Connect(function() applySearch(UI.SearchBox.Text) end))

        -- Profile popup card
        track(UI.ProfBtn.MouseButton1Click:Connect(function()
            closePopups()
            UI.Overlay.Visible = true
            local pos, size = relPos(UI.ProfBtn)
            local card = new("Frame", {BackgroundColor3 = TH.Pop, Position = UDim2.fromOffset(pos.X + size.X - 284, pos.Y + size.Y + 8), Size = UDim2.fromOffset(284, 0), ClipsDescendants = true, ZIndex = 120}, UI.Overlay)
            corner(card, 14)
            stroke(card, TH.Stroke, 1)
            local band = new("Frame", {BackgroundTransparency = 0.55, Size = UDim2.new(1, 0, 0, 58), ZIndex = 120}, card)
            bindA(band, "BackgroundColor3")
            new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.9)}), Rotation = 90}, band)
            local img = new("ImageLabel", {Image = UI.Avatar, BackgroundColor3 = TH.Row, Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(16, 22), ZIndex = 122}, card)
            corner(img, 32)
            stroke(img, TH.Pop, 3)
            Txt(card, LP.DisplayName, 16, TH.WBold, TH.Text, {Position = UDim2.fromOffset(92, 60), Size = UDim2.new(1, -100, 0, 20), ZIndex = 122})
            Txt(card, "@" .. LP.Name, 12, TH.WMed, TH.Sub, {Position = UDim2.fromOffset(92, 80), Size = UDim2.new(1, -100, 0, 16), ZIndex = 122})
            local list = new("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 104), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = TH.AY, ZIndex = 121}, card)
            pad(list, 4, 12, 16, 16)
            vlist(list, 2)
            local rows = {
                {L("User ID", "ไอดีผู้ใช้"), function() return tostring(LP.UserId) end},
                {L("Account age", "อายุบัญชี"), function() return tostring(LP.AccountAge) .. tx(L(" days", " วัน")) end},
                {L("Membership", "สมาชิก"), function() return UI.IsPremium and "Premium" or "Free" end},
                {L("Gems", "เพชร"), function() local d = data() return d and fmt(d.gems) or (readGuiGems() or "--") end},
                {L("Paid gems", "เพชรพิเศษ"), function() local d = data() return d and fmt(d.paidGems or 0) or "--" end},
                {L("Team power", "พลังทีม"), function() return fmt(Act.teamPower()) end},
                {L("Best wave", "เวฟสูงสุด"), function() local d = data() return d and tostring(d.best or 0) or "--" end},
                {L("Session", "เวลาเล่น"), function() local s = math.floor(os.clock() - Rt.Start) return string.format("%02d:%02d:%02d", math.floor(s / 3600), math.floor((s % 3600) / 60), s % 60) end},
                {L("Game link", "การเชื่อมต่อ"), function() return Rt.Hook end},
            }
            for _, r in ipairs(rows) do
                local rw = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), ZIndex = 121}, list)
                Txt(rw, tx(r[1]), 12, TH.WMed, TH.Sub, {Size = UDim2.new(0.5, 0, 1, 0), ZIndex = 122})
                local v = Txt(rw, "--", 12, TH.WSemi, TH.Text, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0.5, 0, 1, 0), TextXAlignment = TH.XR, ZIndex = 122})
                local getter = r[2]
                UI.Live[#UI.Live + 1] = function()
                    if not v.Parent or not v:IsDescendantOf(UI.SG) then return false end
                    local ok, val = pcall(getter)
                    v.Text = ok and tostring(val) or "--"
                end
            end
            tw(card, 0.22, {Size = UDim2.fromOffset(284, 104 + #rows * 26 + 18)})
        end))
    end
    wireTitlebar()
    selectPage("overview")

    -------------------------------------------------------------------------
    -- 12. ASYNC GAME HOOKS, DUNGEON CACHE & LOOPS
    -------------------------------------------------------------------------
    local Dg = {mini = nil, perfect = nil, marker = nil, tap = nil, panel = nil, who = nil, bAtk = nil, bSkill = nil, bUlt = nil,
        choice = nil, result = nil, scanAt = 0, key = "", startX = nil, moved = false, tapped = false, actAt = 0}

    local function scanDungeon()
        local now = os.clock()
        if now - Dg.scanAt < 0.25 then return end
        Dg.scanAt = now
        local pg = LP:FindFirstChild("PlayerGui")
        if not pg then return end
        if not (Dg.mini and Dg.mini.Parent) then Dg.mini, Dg.perfect, Dg.marker = pg:FindFirstChild("DungeonMini", true), nil, nil end
        if Dg.mini and not (Dg.perfect and Dg.perfect.Parent) then
            Dg.perfect = Dg.mini:FindFirstChild("MiniPerfect", true)
            Dg.marker = Dg.mini:FindFirstChild("MiniMarker", true)
        end
        if not (Dg.tap and Dg.tap.Parent) then Dg.tap = pg:FindFirstChild("MiniTap", true) end
        if not (Dg.panel and Dg.panel.Parent) then
            Dg.panel = pg:FindFirstChild("TurnPanel", true)
            Dg.who = Dg.panel and Dg.panel:FindFirstChild("TurnWho", true)
            Dg.bAtk = Dg.panel and Dg.panel:FindFirstChild("Turn_attack", true)
            Dg.bSkill = Dg.panel and Dg.panel:FindFirstChild("Turn_skill", true)
            Dg.bUlt = Dg.panel and Dg.panel:FindFirstChild("Turn_ult", true)
        end
        if not (Dg.choice and Dg.choice.Parent) then Dg.choice = pg:FindFirstChild("DungeonChoice", true) end
        if not (Dg.result and Dg.result.Parent) then Dg.result = pg:FindFirstChild("DungeonResult", true) end
    end

    local function fireGui(btn, inputOnly)
        if not btn then return false end
        if not inputOnly and type(firesignal) == "function" then
            pcall(firesignal, btn.Activated)
            pcall(firesignal, btn.MouseButton1Click)
            return true
        end
        if type(getconnections) == "function" then
            if not inputOnly then
                local fired = false
                for _, sig in ipairs({btn.MouseButton1Click, btn.Activated}) do
                    local ok, cs = pcall(getconnections, sig)
                    if ok and type(cs) == "table" then for _, c in ipairs(cs) do pcall(c.Fire, c) fired = true end end
                end
                if fired then return true end
            end
            local ok, cs = pcall(getconnections, btn.InputBegan)
            if ok and type(cs) == "table" and #cs > 0 then
                local fake = {UserInputType = Enum.UserInputType.MouseButton1, UserInputState = Enum.UserInputState.Begin, KeyCode = Enum.KeyCode.Unknown}
                for _, c in ipairs(cs) do pcall(c.Fire, c, fake) end
                return true
            end
        end
        return false
    end

    local hooked = {data = false, battle = false}
    local function onBattle(kind, p)
        if type(kind) == "table" then p, kind = kind, "state" end
        if type(p) ~= "table" then p = {} end
        local now = os.clock()
        if kind == "wave" then
            Rt.Wave = tonumber(p.n or p.wave or p.w or p.num) or (Rt.Wave + 1)
        elseif kind == "state" then
            if p.speed then Rt.ServerSpeed = tonumber(p.speed) end
            if type(p.dg) == "table" then Rt.DgTurn = p.dg end
        elseif kind == "dgturn" then
            Rt.DgTurn = p
            if not Rt.InMode then Rt.InMode, Rt.ModeSince, Rt.ModeLabel = "dungeon", now, "DUNGEON" end
        elseif kind == "rvoffer" then
            if Cfg.Revive ~= "off" and now - Rt.LastRv > 2 then
                Rt.LastRv = now
                local mode, d = Cfg.Revive, data()
                if mode == "token" and not (d and (tonumber(d.reviveTokens) or 0) > 0) then mode = "again" end
                task.delay(0.55, function() invoke("Revive", mode) end)
            end
        elseif kind == "secret" then
            if Cfg.SecretMode == "fight" then task.spawn(function() invoke("Secret", "fight") end)
            elseif Cfg.SecretMode == "ignore" then task.spawn(function() invoke("Secret", "ignore") end) end
        elseif kind == "rushwin" then
            if Act.modeEnabled("rush") then task.delay(0.55, function() invoke("Rush", "continue") end) end
        elseif kind == "storyend" then
            if Act.modeEnabled("story") then
                task.delay(1.1, function()
                    if okRes(invoke("Story", Cfg.StoryNext and "next" or "retry")) then Rt.InMode, Rt.ModeSince = "story", os.clock()
                    else Act.endMode() end
                end)
            else Act.endMode() end
        elseif kind == "dgend" then
            Act.endMode()
            if Act.modeEnabled("dungeon") then task.delay(1.1, function() invoke("Dungeon", "leave", nil) end) end
        elseif kind == "raidend" or kind == "rushend" or kind == "erushend" or kind == "arenaend" or kind == "gbossend" then
            Act.endMode()
        elseif kind == "defeat" then
            if Cfg.Revive == "off" and Rt.InMode and Rt.InMode ~= "dungeon" then
                task.delay(5, function() if Rt.InMode then Act.endMode() end end)
            end
        end
    end

    local function tryHooks()
        if not hooked.data then
            local ev = remote("Data", "RemoteEvent")
            if ev then hooked.data = true track(ev.OnClientEvent:Connect(function(d) if type(d) == "table" then G.Cached = d end end)) end
        end
        if not hooked.battle then
            local ev = remote("Battle", "RemoteEvent")
            if ev then hooked.battle = true track(ev.OnClientEvent:Connect(function(a, b) pcall(onBattle, a, b) end)) end
        end
    end

    task.spawn(function()
        local Shared = Svc.RS:WaitForChild("Shared", 10)
        local Client = Svc.RS:WaitForChild("Client", 10)
        G.Remotes = Svc.RS:WaitForChild("Remotes", 10)
        tryHooks()
        if Shared then
            for _, n in ipairs({"Defs", "Meta", "Equip", "Story", "Raid", "BossRush", "ElemRush", "Crests", "SkillTree", "Ramen", "Pets", "TokenShop"}) do
                G[n] = req(Shared, n)
            end
            if G.Defs and tonumber(G.Defs.DesignSpeed) and G.Defs.DesignSpeed > 0 then G.DesignSpeed = G.Defs.DesignSpeed end
        end
        if type(getgc) == "function" then
            pcall(function()
                for _, v in ipairs(getgc(true)) do
                    if type(v) == "table" then
                        if not G.Clock and type(rawget(v, "set")) == "function" and type(rawget(v, "now")) == "function" and rawget(v, "k") ~= nil and rawget(v, "speed") ~= nil then
                            G.Clock, G.OrigClockSet = v, v.set
                        elseif not G.UI and type(rawget(v, "data")) == "function" and type(rawget(v, "OnData")) == "function" then
                            G.UI = v
                        elseif not G.Field and type(rawget(v, "views")) == "table" and type(rawget(v, "SetTurn")) == "function" then
                            G.Field = v
                        elseif not G.Data and rawget(v, "gems") ~= nil and rawget(v, "owned") ~= nil and rawget(v, "team") ~= nil then
                            G.Data = v
                        end
                    end
                    if G.Clock and G.UI and G.Field and G.Data then break end
                end
            end)
        end
        if Client then
            if not G.Clock then G.Clock = req(Client, "Clock") if G.Clock and type(G.Clock.set) == "function" then G.OrigClockSet = G.Clock.set end end
            if not G.Field then G.Field = req(Client, "Field") end
            if not G.UI then G.UI = req(Client, "UI") end
        end
        if Cfg.Overdrive then applyClock() end
        if Cfg.PauseInf then fire("Setting", "hold", true) end
        if Cfg.InfReset then fire("Setting", "opt", {"waveReset", Cfg.ResetWave}) end
        runRefreshers()
    end)

    local function loop(interval, fn)
        task.spawn(function()
            while Env.Alive do
                local ok, e = pcall(fn)
                if not ok then warn("[NF APL loop] " .. tostring(e)) end
                task.wait(interval)
            end
        end)
    end

    -- Render loop: Aurora glow/rim animations + Frame-Perfect Dungeon Dodge/Crit
    local animT = 0
    track(Svc.Run.RenderStepped:Connect(function(dt)
        if not Env.Alive then return end
        animT = animT + dt
        if UI.Holder.Visible then
            UI.LogoGrad.Rotation = (animT * 52) % 360
            if Cfg.GlowFX then
                UI.RimGrad.Rotation = (animT * 28) % 360
                UI.Glow.BackgroundTransparency = 0.89 + 0.04 * math.sin(animT * 1.6)
            end
        end
        if UI.Orb.Visible then UI.OrbGrad.Rotation = (animT * 85) % 360 end

        if Cfg.PerfectMini and Dg.mini and Dg.mini.Visible and Dg.tap and Dg.tap.Visible and Dg.perfect and Dg.marker then
            local pPos, pSize, mPos = Dg.perfect.Position.X.Scale, Dg.perfect.Size.X.Scale, Dg.marker.Position.X.Scale
            local key = string.format("%.4f_%.4f", pPos, pSize)
            if Dg.key ~= key then Dg.key, Dg.startX, Dg.moved, Dg.tapped = key, mPos, false, false end
            if math.abs(mPos - (Dg.startX or mPos)) > 0.008 then Dg.moved = true end
            if Dg.moved and not Dg.tapped then
                local mid, half = pPos + pSize * 0.5, math.max(0.012, pSize * 0.36)
                if mPos >= mid - half and mPos <= mid + half then
                    Dg.tapped = true
                    if Svc.VIM then
                        pcall(function()
                            Svc.VIM:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
                            Svc.VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
                        end)
                    end
                    fireGui(Dg.tap, true)
                end
            end
        elseif Dg.key ~= "" then
            Dg.key, Dg.moved, Dg.tapped = "", false, false
        end
    end))

    -- Fast combat + AFK Dungeon Bot + WalkSpeed loop
    loop(0.15, function()
        scanDungeon()
        local views = G.Field and G.Field.views
        if type(views) == "table" then
            if Cfg.FocusBoss then
                local best, bestS = nil, nil
                for _, v in pairs(views) do
                    if v and v.side == "foe" and v.alive ~= false and (tonumber(v.hp) or 0) > 0 then
                        local hp = tonumber(v.hp) or 0
                        local s = (Cfg.TargetMode == "low" and -hp) or (Cfg.TargetMode == "high" and hp) or ((v.boss and 1e15 or 0) + hp)
                        if not bestS or s > bestS then bestS, best = s, v.id end
                    end
                end
                if best and G.Field.focus ~= best and due("target", 0.5) then fire("Target", best) end
            end
            if Cfg.AutoSpecial or Cfg.AutoGear then
                local d = data()
                for _, v in pairs(views) do
                    if v and v.side == "team" and v.own ~= false and v.alive ~= false then
                        if Cfg.AutoSpecial and (tonumber(v.en) or 0) >= 100 and due("sp" .. tostring(v.id), 0.4) then fire("Special", v.id) end
                        if Cfg.AutoGear and type(v.gr) == "table" and d and type(d.equip) == "table" and v.key and type(d.equip[v.key]) == "table" then
                            for slot, ready in pairs(v.gr) do
                                local gid = d.equip[v.key][slot]
                                if ready == true and gid and gid ~= "" and due("ga" .. tostring(v.id) .. slot, 0.6) then fire("GearAbility", v.id, gid) end
                            end
                        end
                    end
                end
            end
        end

        if Cfg.DungeonBot then
            local now, pg = os.clock(), LP:FindFirstChild("PlayerGui")
            if pg and now >= Dg.actAt then
                if Dg.result and Dg.result.Visible then
                    Dg.actAt = now + 2
                    invoke("Dungeon", "leave", nil)
                elseif Dg.choice and Dg.choice.Visible then
                    Dg.actAt = now + 0.6
                    local base, bestI, bestR = {rare = 3, chest = 2, common = 1, cursed = 0}, 1, -1
                    for i = 1, 3 do
                        local c = Dg.choice:FindFirstChild("Choice_" .. i, true)
                        if c and c.Visible then
                            local tl = c:FindFirstChild("Tier", true)
                            local t = tl and string.upper(tl.Text) or ""
                            local kind = (string.find(t, "CURSED") and "cursed") or (string.find(t, "RARE") and "rare") or (string.find(t, "CHEST") and "chest") or "common"
                            local r = base[kind] + (kind == Cfg.BoonPrio and 10 or 0)
                            if r > bestR then bestR, bestI = r, i end
                        end
                    end
                    invoke("Dungeon", "boon", bestI)
                elseif Dg.panel and Dg.panel.Visible and Dg.who and string.find(string.upper(Dg.who.Text), "'S TURN") and not (Dg.mini and Dg.mini.Visible) then
                    Dg.actAt = now + 0.6
                    local function ready(b)
                        if not (b and b.Visible) then return false end
                        local ok, col = pcall(function() return b.ImageColor3 end)
                        if not ok or typeof(col) ~= "Color3" then return true end
                        return (math.max(col.R, col.G, col.B) - math.min(col.R, col.G, col.B)) > 0.08
                    end
                    local zone = tonumber(Rt.DgTurn and Rt.DgTurn.zone) or 0.6
                    local pickBtn, act = nil, nil
                    if ready(Dg.bUlt) then pickBtn, act = Dg.bUlt, "ult"
                    elseif ready(Dg.bSkill) then pickBtn, act = Dg.bSkill, "skill"
                    elseif Dg.bAtk and Dg.bAtk.Visible then pickBtn, act = Dg.bAtk, "attack" end
                    if pickBtn and not fireGui(pickBtn) then invoke("Dungeon", "act", {a = act, aim = zone}) end
                else
                    local d1 = pg:FindFirstChild("Draft_1", true)
                    if d1 and d1.Visible then Dg.actAt = now + 0.8 invoke("Dungeon", "pick", 1)
                    else
                        local wn = pg:FindFirstChild("WeaponNote", true)
                        if wn and wn.Visible then Dg.actAt = now + 0.8 invoke("Dungeon", "weapon", 1) end
                    end
                end
            end
        end

        if Cfg.WalkOn then
            local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
            if h and h.WalkSpeed ~= Cfg.Walk then h.WalkSpeed = Cfg.Walk end
        end
    end)

    -- Economy loop (summon, crest, pets, battle speed sync)
    loop(0.5, function()
        local d = data()
        if Cfg.AutoBattle and d and d.auto == false and due("auto", 3) then fire("Setting", "auto", true) end
        if d and G.Defs and type(G.Defs.MaxSpeed) == "function" and due("speed", 6) then
            local ok, mx = pcall(G.Defs.MaxSpeed, d)
            local target = math.min(Cfg.Speed, ok and tonumber(mx) or Cfg.Speed)
            if Rt.ServerSpeed and Rt.ServerSpeed ~= target then fire("Setting", "speed", target) end
        end
        if Cfg.AutoRoll and not Env.Busy.roll and due("roll", Cfg.RollN == 50 and 2.2 or 1.15) then
            guard("roll", function()
                local ok, msg = Act.summon(false)
                if not ok and msg and not string.find(string.lower(tostring(msg)), "fast", 1, true) then
                    Cfg.AutoRoll = false
                    runRefreshers()
                    notify(L("Summon", "สุ่ม"), tostring(msg), "warn")
                end
            end)
        end
        if Cfg.AutoFree and due("free", 90) then guard("free", function() Act.summon(true) end) end
        if Cfg.AutoCrest and due("crest", 1.6) then guard("crest", Act.crestStep) end
        if Cfg.AutoHatch and due("hatch", 2.5) then
            guard("hatch", function()
                if Act.hatch(false) == false then
                    local dd, PT = data(), G.Pets
                    if dd and PT and type(PT.Eggs) == "function" then
                        local okE, n = pcall(PT.Eggs, dd, Cfg.EggKind == "beast" and "beast" or "egg")
                        if okE and (tonumber(n) or 0) < 1 then
                            Cfg.AutoHatch = false
                            runRefreshers()
                            notify(L("Pets", "สัตว์เลี้ยง"), L("No eggs left - auto hatch off", "ไข่หมด - ปิดฟักอัตโนมัติ"), "warn")
                        end
                    end
                end
            end)
        end
        if Cfg.AutoExtras and due("extras", 20) then invoke("Pet", "extras") end
    end)

    -- Progression, scheduler, claims, guild & auction loop
    loop(3, function()
        tryHooks()
        Act.schedulerStep()
        if due("maxer", 6) then
            guard("maxer", function()
                if Cfg.AutoDupes then Act.dupes() end
                if Cfg.AutoEvolve then Act.evolve() end
                if Cfg.AutoSkill then Act.skill() end
                if Cfg.AutoScroll then Act.scrolls() end
                if Cfg.AutoBestTeam and not Rt.InMode then
                    local list, d = Act.bestTeam(), data()
                    if list and d and not sameTeam(d.team, list) then fire("SetTeam", list) end
                end
                if Cfg.AutoBestGear then Act.bestGear() end
                if Cfg.AutoUpGear then Act.upgradeGear() end
                if Cfg.AutoSalvage then Act.salvage(false) end
            end)
        end
        if Cfg.AutoClaim and due("claim", 60) then guard("claim", function() Act.claimAll(true) end) end
        if Cfg.AutoMissions and due("missions", 45) then guard("missions", Act.missions) end
        if Cfg.AutoTavern and due("tavern", 60) then guard("tavern", Act.tavern) end
        if Cfg.AutoGuildDaily and due("gdaily", 90) then guard("gdaily", function() Act.guildDaily(false) end) end
        if Cfg.AutoTokenShop and due("tshop", 120) then guard("tshop", function() Act.tokenShop(false) end) end
        if Cfg.AutoAuctionMail and due("amail", 60) then guard("amail", function() Act.auctionMail(false) end) end
        if Cfg.OpenBags and due("bags", 45) then Act.openBags() end
        if Cfg.AutoRamen and due("ramen", 30) then guard("ramen", function() Act.ramen(false) end) end
    end)

    -- Live UI stats, sidebar active status dots, and footer link indicator
    loop(0.5, function()
        for i = #UI.Live, 1, -1 do
            local ok, keep = pcall(UI.Live[i])
            if ok and keep == false then table.remove(UI.Live, i) end
        end
        for _, Pg in pairs(UI.Pages) do
            local on = false
            for _, k in ipairs(Pg.keys) do
                if Cfg[k] == true and k ~= "AutoBattle" and k ~= "AntiAfk" and k ~= "PerfectMini" and k ~= "AutoSave" and k ~= "StoryNext" and k ~= "GlowFX" then
                    on = true
                    break
                end
            end
            Pg.dot.Visible = on
        end
        local linked = data() ~= nil
        Rt.Hook = linked and "LIVE SYNC" or (G.Remotes and "REMOTE MODE" or "LOADING")
        UI.FootDot.BackgroundColor3 = linked and TH.Green or (G.Remotes and TH.Yellow or TH.Red)
        UI.FootTxt.Text = Rt.Hook .. "  •  v3.5"
    end)

    loop(2, function() if Env.Dirty and Cfg.AutoSave then saveCfg() end end)

    -------------------------------------------------------------------------
    -- 13. KEYBIND, ANTI-AFK & CLEANUP
    -------------------------------------------------------------------------
    track(Svc.UIS.InputBegan:Connect(function(i, gpe)
        if not Env.Alive then return end
        if Rt.WaitKey and i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode ~= Enum.KeyCode.Unknown then
            Rt.WaitKey = false
            Cfg.ToggleKey = i.KeyCode.Name
            markDirty()
            notify(L("Keybind", "ปุ่มลัด"), L("Toggle key: " .. i.KeyCode.Name, "ปุ่มเปิด/ปิด: " .. i.KeyCode.Name), "ok")
            return
        end
        if gpe then return end
        local okK, kc = pcall(function() return Enum.KeyCode[Cfg.ToggleKey] end)
        if okK and kc and i.KeyCode == kc then UI.ShowWin(Rt.Hidden) end
    end))

    track(LP.Idled:Connect(function()
        if not (Env.Alive and Cfg.AntiAfk) then return end
        pcall(function() Svc.VU:CaptureController() Svc.VU:ClickButton2(Vector2.new()) end)
    end))

    GENV.NF_APL = {
        Cleanup = function()
            if not Env.Alive then return end
            if Env.Dirty and Cfg.AutoSave then saveCfg() end
            Env.Alive = false
            Cfg.Overdrive = false
            applyClock()
            for _, c in ipairs(Env.Conns) do pcall(function() c:Disconnect() end) end
            table.clear(Env.Conns)
            if UI.SG and UI.SG.Parent then UI.SG:Destroy() end
        end,
    }

    notify(L("NONGFINLAND HUB", "NONGFINLAND HUB"), L("Aurora OS v3.5 loaded • Press " .. Cfg.ToggleKey .. " to hide", "โหลด Aurora OS v3.5 แล้ว • กด " .. Cfg.ToggleKey .. " เพื่อซ่อน"), "ok")
end

local ok, err = pcall(main)
if not ok then
    warn("[NongFinlandHub_APL] Fatal: " .. tostring(err))
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "NongFinland Hub Error",
            Text = tostring(err),
            Duration = 8,
        })
    end)
end
