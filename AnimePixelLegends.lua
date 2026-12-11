--[[
    NONGFINLAND HUB  //  CELESTIAL HYPERGLASS v10.0 (macOS Edition)
    Game   : [UPD3] Anime Pixel Legends  (PlaceId: 127888232241302 / GameId: 10774764208)
    Upgrades & Fixes (v10.0):
      - Eliminated onTap double-fire toggle bug: uses single MouseButton1Click signal + busy re-entrancy
        lock + post-callback cooldown so slow callbacks (e.g. live PlayerGui scans) can NEVER trigger a
        second click that opens and immediately closes a dropdown in the same click!
      - Instant Inline Accordion Dropdown (W.Dropdown): opens immediately from cached options (<1ms)
        with explicit wrap.Size height (zero nested AutomaticSize glitches), child Active=false safety,
        and non-blocking background rescan + live 1-click active banner pills inside Summon card!
      - Celestial Hyperglass v10.0 visual architecture: precision celestial 4-point star vector icons,
        cyber-glass ambient horizon grid + 12 twinkling starfield motes, metallic title sheen, glass
        traffic-light dock, zebra-frosted stat rows, radial icon auras, and prism shimmer CTAs.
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
        Stats   = nil,
        VIM     = nil,
    }
    pcall(function() Svc.Stats = game:GetService("Stats") end)
    pcall(function() Svc.VIM = game:GetService("VirtualInputManager") end)

    local LP = Svc.Players.LocalPlayer
    while not LP do task.wait() LP = Svc.Players.LocalPlayer end

    local GENV = (type(getgenv) == "function" and getgenv()) or _G
    for _, key in ipairs({"NF_APL", "NongFinlandHub_APL"}) do
        if type(GENV[key]) == "table" and type(GENV[key].Cleanup) == "function" then
            pcall(GENV[key].Cleanup)
        end
    end

    local Env = {Alive = true, Conns = {}, Dirty = false, Busy = {}, Timers = {}, ToastSeen = {}, Ord = 0, GcScannedAt = 0}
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

    -- Single-signal reliable click helper (busy lock + post-callback cooldown = ZERO double-fire toggle bugs)
    local tapErrorNotify = nil
    local function onTap(btn, fn)
        local busy, last = false, 0
        local function fireTap()
            local now = os.clock()
            if busy or (now - last < 0.22) then return end
            busy = true
            last = now
            local ok, err = pcall(fn)
            last = os.clock()
            busy = false
            if not ok then
                warn("[NF APL Tap] " .. tostring(err))
                if type(tapErrorNotify) == "function" then
                    pcall(tapErrorNotify, "UI Action Error", tostring(err), "err")
                end
            end
        end
        pcall(function() btn.Active = true end)
        track(btn.MouseButton1Click:Connect(fireTap))
    end

    -------------------------------------------------------------------------
    -- 1. CONFIG & PERSISTENCE
    -------------------------------------------------------------------------
    local Cfg = {
        Lang = "th", Accent = "violet", GlowFX = true, Scale = 100, ToggleKey = "RightShift", AutoSave = true,
        AutoBattle = true, Speed = 3, FocusBoss = false, TargetMode = "boss",
        AutoSpecial = false, AutoGear = false, Revive = "off", SecretMode = "off",
        PauseInf = false, InfReset = false, ResetWave = 50,
        Overdrive = false, OverMult = 5,
        NatStory = false, NatRaid = false, NatRush = false,
        SkipSummonAnim = false, HideSummon = false, CrestSkip = false,
        Scheduler = false,
        Priority = {"raid", "guildboss", "rush", "erush", "worldboss", "dungeon", "story"},
        PrioOn = {raid = true, guildboss = true, rush = true, erush = true, worldboss = true, dungeon = false, story = true},
        TeamInf = "current", TeamStory = "current", TeamRaid = "current",
        TeamGuildBoss = "current", TeamRush = "current", TeamErush = "current",
        StoryCh = 1, StoryDiff = 1, StoryNext = true, AutoStory = false,
        RaidBoss = "raid_gun", RaidDiff = 1, AutoRaid = false,
        AutoGuildBoss = false, RushId = "bijuu", AutoRush = false, ErushKey = "er_puck", AutoErush = false,
        PerfectMini = true, DungeonBot = false, BoonPrio = "rare",
        ArenaBot = false, WorldBoss = false, OpenBags = false, WorldFight = false,
        Banner = "__standard__", Tier = "normal", RollN = 10, AutoRoll = false, StopRar = 0, AutoFree = false,
        AutoDupes = false, AutoEvolve = false, AutoSkill = false, AutoScroll = false, AutoBestTeam = false,
        AutoBestGear = false, AutoUpGear = false, AutoSalvage = false, SalvageMax = 2,
        AutoHatch = false, EggKind = "hatch", HatchN = 10, AutoExtras = false, AutoRamen = false, RamenMeal = "",
        AutoCrest = false, CrestMin = 3, CrestHero = "leader",
        AutoClaim = false, AutoMissions = false, AutoTavern = false,
        AutoGuildDaily = false, AutoTokenShop = false, AutoAuctionMail = false,
        AntiAfk = true, FpsBoost = false, WalkOn = false, Walk = 24,
        -- Gamepass unlocker (section 9.5)
        PassAll = false, PassVip = false, PassSpeed = false, PassBag = false, PassPetBag = false,
        PassAutoSkip = false, PassDrops = false, PassInstantCrest = false,
        PassMaxSpeed = true, PassSkipSummon = true, PassBanner = true, PassCrestRarity = 3,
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
        GuiGems = nil, GuiPaid = nil, GuiScanAt = 0, ClockOffset = 0,
        FpsNow = 60, PingNow = 0, LiveBanners = {}, BannerMeta = {}, BannerSig = "", LastBannerScan = 0,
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
    -- 3. GAME LINK (LIVE getgc HARVEST FIRST + NON-BLOCKING REMOTES)
    -------------------------------------------------------------------------
    local G = {
        Remotes = nil, Clock = nil, UI = nil, Field = nil, Data = nil, Cached = nil,
        BannerUI = nil, OrigClockSet = nil, DesignSpeed = 1,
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

    local function harvestGame(opts)
        local doGC = type(opts) == "table" and opts.gc == true
        local doReq = type(opts) == "table" and opts.req == true

        local function inspectTable(v)
            if type(v) ~= "table" then return end
            if not G.Defs and type(rawget(v, "Chars")) == "table" and (type(rawget(v, "Banners")) == "table" or type(rawget(v, "BannerById")) == "table") then
                G.Defs = v
                if tonumber(v.DesignSpeed) and v.DesignSpeed > 0 then G.DesignSpeed = v.DesignSpeed end
            elseif not G.BannerUI and type(rawget(v, "Live")) == "function" and type(rawget(v, "FeaturedNow")) == "function" then
                G.BannerUI = v
            elseif not G.Clock and type(rawget(v, "set")) == "function" and type(rawget(v, "now")) == "function" and rawget(v, "k") ~= nil then
                G.Clock, G.OrigClockSet = v, v.set
            elseif not G.UI and type(rawget(v, "data")) == "function" and type(rawget(v, "OnData")) == "function" then
                G.UI = v
            elseif not G.Field and type(rawget(v, "views")) == "table" and type(rawget(v, "SetTurn")) == "function" then
                G.Field = v
            elseif not G.Data and rawget(v, "gems") ~= nil and rawget(v, "owned") ~= nil and rawget(v, "team") ~= nil then
                G.Data = v
            end
        end

        -- Layer A (Fastest 0.1ms): Read upvalues off Roll/HUD button signals without scanning heap
        local getUps = (type(getupvalues) == "function" and getupvalues) or (type(debug) == "table" and type(debug.getupvalues) == "function" and debug.getupvalues) or nil
        if not (G.Defs and G.BannerUI and G.Data and G.UI) and type(getconnections) == "function" and getUps then
            pcall(function()
                local pg = LP:FindFirstChild("PlayerGui")
                local root = pg and (pg:FindFirstChild("HUD") or pg)
                if not root then return end
                local checked = 0
                for _, d in ipairs(root:GetDescendants()) do
                    if d:IsA("GuiButton") then
                        checked = checked + 1
                        if checked > 45 then break end
                        local okC, cs = pcall(getconnections, d.Activated)
                        if okC and type(cs) == "table" then
                            for _, c in ipairs(cs) do
                                local fn = c and c.Function
                                if type(fn) == "function" then
                                    local okU, ups = pcall(getUps, fn)
                                    if okU and type(ups) == "table" then
                                        for _, u in pairs(ups) do
                                            if type(u) == "table" then inspectTable(u) end
                                        end
                                    end
                                end
                            end
                        end
                        if G.Defs and G.BannerUI and G.Data and G.UI then break end
                    end
                end
            end)
        end

        -- Layer B: filtergc if executor supports indexed table filtering
        if type(filtergc) == "function" and (not G.Defs or not G.BannerUI or not G.Data) then
            pcall(function()
                if not G.Defs then
                    for _, v in ipairs(filtergc("table", {Keys = {"Banners", "Chars"}})) do inspectTable(v) end
                end
                if not G.BannerUI then
                    for _, v in ipairs(filtergc("table", {Keys = {"Live", "FeaturedNow"}})) do inspectTable(v) end
                end
                if not G.Data then
                    for _, v in ipairs(filtergc("table", {Keys = {"gems", "owned", "team"}})) do inspectTable(v) end
                end
            end)
        end

        -- Layer C: Full getgc(true) only when explicitly permitted and outside cooldown
        if doGC and type(getgc) == "function" and (os.clock() - Env.GcScannedAt > 45) and not (G.Defs and G.BannerUI and G.Clock and G.UI and G.Field and G.Data) then
            Env.GcScannedAt = os.clock()
            pcall(function()
                for _, v in ipairs(getgc(true)) do
                    if type(v) == "table" then
                        inspectTable(v)
                        if G.Defs and G.BannerUI and G.Clock and G.UI and G.Field and G.Data then break end
                    end
                end
            end)
        end

        -- Layer D: Direct ModuleScript require + getloadedmodules fallback
        if doReq then
            local Shared = Svc.RS:FindFirstChild("Shared")
            local Client = Svc.RS:FindFirstChild("Client")
            if not G.Defs and Shared then
                G.Defs = req(Shared, "Defs")
                if G.Defs and tonumber(G.Defs.DesignSpeed) and G.Defs.DesignSpeed > 0 then G.DesignSpeed = G.Defs.DesignSpeed end
            end
            if not G.BannerUI and Client then G.BannerUI = req(Client, "BannerUI") end
            if not G.Clock and Client then
                G.Clock = req(Client, "Clock")
                if G.Clock and type(G.Clock.set) == "function" then G.OrigClockSet = G.Clock.set end
            end
            if not G.UI and Client then G.UI = req(Client, "UI") end
            if not G.Field and Client then G.Field = req(Client, "Field") end
            if (not G.Defs or not G.BannerUI) and type(getloadedmodules) == "function" then
                pcall(function()
                    for _, m in ipairs(getloadedmodules()) do
                        if typeof(m) == "Instance" and m:IsA("ModuleScript") then
                            if not G.Defs and m.Name == "Defs" then
                                local ok, r = pcall(require, m)
                                if ok and type(r) == "table" and rawget(r, "Banners") then G.Defs = r end
                            elseif not G.BannerUI and m.Name == "BannerUI" then
                                local ok, r = pcall(require, m)
                                if ok and type(r) == "table" and type(rawget(r, "Live")) == "function" then G.BannerUI = r end
                            end
                        end
                    end
                end)
            end
        end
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

    -- Forward reference: filled by the Gamepass Unlocker engine (section 9.5).
    -- applyClock rewrites G.Clock.set, so the unlocker re-hooks itself afterwards.
    local PassApi = nil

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
        if type(PassApi) == "table" and type(PassApi.reassert) == "function" then pcall(PassApi.reassert) end
    end

    -------------------------------------------------------------------------
    -- 4. CELESTIAL AURORA ULTRA GLASS THEME, PALETTES & HELPERS
    -------------------------------------------------------------------------
    local TH = {
        Accents = {
            violet  = Color3.fromRGB(168, 102, 255),
            cyan    = Color3.fromRGB(34, 211, 238),
            pink    = Color3.fromRGB(246, 74, 168),
            gold    = Color3.fromRGB(250, 192, 48),
            emerald = Color3.fromRGB(16, 208, 142),
            crimson = Color3.fromRGB(248, 66, 98),
        },
        Secondaries = {
            violet  = Color3.fromRGB(56, 196, 255),
            cyan    = Color3.fromRGB(152, 96, 255),
            pink    = Color3.fromRGB(128, 152, 255),
            gold    = Color3.fromRGB(255, 98, 86),
            emerald = Color3.fromRGB(56, 189, 248),
            crimson = Color3.fromRGB(148, 78, 255),
        },
        Tertiaries = {
            violet  = Color3.fromRGB(244, 72, 164),
            cyan    = Color3.fromRGB(16, 218, 165),
            pink    = Color3.fromRGB(250, 192, 58),
            gold    = Color3.fromRGB(56, 189, 248),
            emerald = Color3.fromRGB(168, 102, 255),
            crimson = Color3.fromRGB(255, 178, 62),
        },
        Bg = Color3.fromRGB(7, 8, 14), Side = Color3.fromRGB(10, 12, 20), Panel = Color3.fromRGB(16, 19, 30),
        Row = Color3.fromRGB(24, 28, 43), Hover = Color3.fromRGB(35, 40, 60), Sel = Color3.fromRGB(54, 60, 86),
        Off = Color3.fromRGB(42, 46, 62), Pop = Color3.fromRGB(17, 20, 32), Stroke = Color3.fromRGB(54, 61, 88),
        Text = Color3.fromRGB(248, 250, 255), Sub = Color3.fromRGB(174, 182, 208), Dim = Color3.fromRGB(122, 130, 158),
        Green = Color3.fromRGB(50, 224, 114), Red = Color3.fromRGB(255, 95, 87), Yellow = Color3.fromRGB(254, 194, 52),
        MacGreen = Color3.fromRGB(40, 208, 70),
        Accent = nil, Secondary = nil, Tertiary = nil,
        FontOK = pcall(function() return Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold) end),
        WReg = Enum.FontWeight.Regular, WMed = Enum.FontWeight.Medium, WSemi = Enum.FontWeight.SemiBold, WBold = Enum.FontWeight.Bold,
        XL = Enum.TextXAlignment.Left, XC = Enum.TextXAlignment.Center, XR = Enum.TextXAlignment.Right,
        AY = Enum.AutomaticSize.Y, AX = Enum.AutomaticSize.X,
    }
    TH.Accent = TH.Accents[Cfg.Accent] or TH.Accents.violet
    TH.Secondary = TH.Secondaries[Cfg.Accent] or TH.Secondaries.violet
    TH.Tertiary = TH.Tertiaries[Cfg.Accent] or TH.Tertiaries.violet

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
            BackgroundTransparency = 1, FontFace = F(w), TextSize = size or 14, TextColor3 = color or TH.Text,
            TextXAlignment = TH.XL, Size = UDim2.new(1, 0, 0, (size or 14) + 6), TextTruncate = Enum.TextTruncate.AtEnd,
        }, parent)
        if props then for k, v in pairs(props) do o[k] = v end end
        bindT(o, val)
        return o
    end

    -- Pure Geometry Vector Icon Renderer (no cartoon sticker emojis)
    local function drawVectorIcon(parent, kind, sz, col, z)
        sz = sz or 16
        col = col or TH.Sub
        z = z or 17
        local root = new("Frame", {
            BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(sz, sz), ZIndex = z,
        }, parent)
        local fills, rims = {}, {}
        local function pt(xs, ys, ws, hs, rot, rad, alpha)
            local f = new("Frame", {
                BackgroundColor3 = col, BackgroundTransparency = alpha or 0,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(xs, ys), Size = UDim2.fromScale(ws, hs),
                Rotation = rot or 0, ZIndex = z,
            }, root)
            if rad and rad > 0 then corner(f, rad) end
            fills[#fills + 1] = f
            return f
        end
        local function ring(xs, ys, ws, hs, th, rad, rot)
            local f = new("Frame", {
                BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(xs, ys), Size = UDim2.fromScale(ws, hs),
                Rotation = rot or 0, ZIndex = z,
            }, root)
            if rad and rad > 0 then corner(f, rad) end
            rims[#rims + 1] = stroke(f, col, th or 1.6, 0)
            return f
        end

        if kind == "overview" then
            pt(0.28, 0.28, 0.36, 0.36, 0, 2)
            pt(0.72, 0.28, 0.36, 0.36, 0, 2, 0.35)
            pt(0.28, 0.72, 0.36, 0.36, 0, 2, 0.35)
            pt(0.72, 0.72, 0.36, 0.36, 0, 2)
        elseif kind == "battle" then
            pt(0.5, 0.48, 0.14, 0.88, 45, 1)
            pt(0.5, 0.48, 0.14, 0.88, -45, 1)
            pt(0.27, 0.72, 0.24, 0.11, -45, 1)
            pt(0.73, 0.72, 0.24, 0.11, 45, 1)
        elseif kind == "story" then
            ring(0.31, 0.5, 0.4, 0.72, 1.5, 2)
            ring(0.69, 0.5, 0.4, 0.72, 1.5, 2)
            pt(0.5, 0.5, 0.09, 0.68, 0, 1)
        elseif kind == "raid" then
            ring(0.5, 0.48, 0.72, 0.8, 1.7, 5)
            pt(0.5, 0.48, 0.14, 0.48, 0, 1)
            pt(0.5, 0.42, 0.42, 0.13, 0, 1)
        elseif kind == "dungeon" then
            pt(0.5, 0.78, 0.76, 0.15, 0, 2)
            pt(0.22, 0.52, 0.16, 0.44, -12, 2)
            pt(0.5, 0.42, 0.18, 0.58, 0, 2)
            pt(0.78, 0.52, 0.16, 0.44, 12, 2)
        elseif kind == "summon" then
            pt(0.5, 0.5, 0.09, 0.94, 0, 4)
            pt(0.5, 0.5, 0.94, 0.09, 0, 4)
            pt(0.5, 0.5, 0.34, 0.34, 45, 2)
            pt(0.22, 0.22, 0.14, 0.14, 45, 1, 0.25)
            pt(0.78, 0.78, 0.12, 0.12, 45, 1, 0.35)
        elseif kind == "heroes" then
            ring(0.5, 0.31, 0.38, 0.38, 1.6, 99)
            ring(0.5, 0.78, 0.72, 0.34, 1.6, 8)
        elseif kind == "gear" then
            pt(0.56, 0.44, 0.15, 0.84, 45, 2)
            pt(0.33, 0.67, 0.42, 0.12, 45, 1)
            pt(0.22, 0.78, 0.16, 0.16, 45, 2)
        elseif kind == "pets" then
            pt(0.5, 0.64, 0.46, 0.38, 0, 6)
            pt(0.25, 0.34, 0.19, 0.22, -15, 6)
            pt(0.5, 0.24, 0.2, 0.24, 0, 6)
            pt(0.75, 0.34, 0.19, 0.22, 15, 6)
        elseif kind == "crest" then
            ring(0.5, 0.5, 0.62, 0.62, 1.6, 3, 45)
            pt(0.5, 0.5, 0.28, 0.28, 45, 2)
        elseif kind == "rewards" then
            ring(0.5, 0.58, 0.72, 0.56, 1.5, 3)
            pt(0.5, 0.32, 0.82, 0.15, 0, 2)
            pt(0.5, 0.56, 0.12, 0.6, 0, 1)
            ring(0.36, 0.18, 0.24, 0.18, 1.4, 4)
            ring(0.64, 0.18, 0.24, 0.18, 1.4, 4)
        elseif kind == "shop" then
            pt(0.5, 0.22, 0.82, 0.15, 0, 2)
            pt(0.24, 0.52, 0.13, 0.46, 0, 1)
            pt(0.5, 0.52, 0.13, 0.46, 0, 1)
            pt(0.76, 0.52, 0.13, 0.46, 0, 1)
            pt(0.5, 0.82, 0.82, 0.14, 0, 2)
        elseif kind == "auction" then
            pt(0.38, 0.36, 0.46, 0.24, -42, 2)
            pt(0.62, 0.62, 0.13, 0.62, -42, 2)
            pt(0.34, 0.84, 0.48, 0.12, 0, 2)
        elseif kind == "settings" then
            pt(0.5, 0.25, 0.82, 0.1, 0, 1, 0.25)
            pt(0.32, 0.25, 0.24, 0.24, 0, 99)
            pt(0.5, 0.5, 0.82, 0.1, 0, 1, 0.25)
            pt(0.68, 0.5, 0.24, 0.24, 0, 99)
            pt(0.5, 0.75, 0.82, 0.1, 0, 1, 0.25)
            pt(0.38, 0.75, 0.24, 0.24, 0, 99)
        elseif kind == "search" then
            ring(0.43, 0.43, 0.56, 0.56, 1.7, 99)
            pt(0.74, 0.74, 0.14, 0.38, -45, 2)
        elseif kind == "gems" then
            ring(0.5, 0.5, 0.64, 0.64, 1.6, 2, 45)
            pt(0.5, 0.5, 0.28, 0.28, 45, 1, 0.2)
        elseif kind == "paid" then
            ring(0.5, 0.5, 0.72, 0.72, 1.6, 99)
            pt(0.5, 0.5, 0.38, 0.38, 45, 2)
        elseif kind == "power" then
            pt(0.54, 0.32, 0.18, 0.46, 28, 1)
            pt(0.46, 0.68, 0.18, 0.46, 28, 1)
            pt(0.5, 0.5, 0.44, 0.14, 0, 1)
        elseif kind == "wave" then
            pt(0.22, 0.64, 0.16, 0.36, 0, 2)
            pt(0.5, 0.5, 0.16, 0.64, 0, 2)
            pt(0.78, 0.38, 0.16, 0.88, 0, 2)
        elseif kind == "target" then
            ring(0.5, 0.5, 0.82, 0.82, 1.5, 99)
            ring(0.5, 0.5, 0.46, 0.46, 1.4, 99)
            pt(0.5, 0.5, 0.18, 0.18, 0, 99)
        elseif kind == "clock" then
            ring(0.5, 0.5, 0.78, 0.78, 1.6, 99)
            pt(0.5, 0.38, 0.12, 0.28, 0, 1)
            pt(0.6, 0.5, 0.24, 0.12, 0, 1)
        else
            ring(0.5, 0.5, 0.66, 0.66, 1.6, 4, 45)
        end

        local function setColor(nc)
            for _, f in ipairs(fills) do f.BackgroundColor3 = nc end
            for _, r in ipairs(rims) do r.Color = nc end
        end
        return root, setColor
    end

    local UI = {
        AccentBinds = {}, Shimmers = {}, Motes = {}, Refreshers = {}, Live = {}, Pages = {}, PageOrder = {}, CurPage = nil,
        Base = {W = 980, H = 650}, MinW = 820, MinH = 540, MaxW = 1420, MaxH = 920,
        Avatar = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LP.UserId) .. "&w=150&h=150",
        IsPremium = false, RefreshBannerBtn = nil, SyncLiveNow = nil, RefLang = nil, ActiveDropdownClose = nil, RebuildBannerPills = nil,
    }
    pcall(function() UI.IsPremium = LP.MembershipType == Enum.MembershipType.Premium end)

    local function paintAccent(b)
        pcall(function()
            if b[3] == "prism" then
                b[1][b[2]] = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, TH.Accent),
                    ColorSequenceKeypoint.new(0.32, lighten(TH.Accent, 0.42)),
                    ColorSequenceKeypoint.new(0.65, TH.Secondary),
                    ColorSequenceKeypoint.new(0.88, TH.Tertiary),
                    ColorSequenceKeypoint.new(1, TH.Accent),
                })
            elseif b[3] == "seq" then
                b[1][b[2]] = ColorSequence.new(TH.Accent, TH.Secondary)
            elseif b[3] == "sec" then
                b[1][b[2]] = TH.Secondary
            elseif b[3] == "ter" then
                b[1][b[2]] = TH.Tertiary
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
        TH.Accent = TH.Accents[name] or TH.Accents.violet
        TH.Secondary = TH.Secondaries[name] or TH.Secondaries.violet
        TH.Tertiary = TH.Tertiaries[name] or TH.Tertiaries.violet
        for _, b in ipairs(UI.AccentBinds) do paintAccent(b) end
        runRefreshers()
    end
    local function applyLang()
        if type(UI.RefLang) == "function" then pcall(UI.RefLang) end
        for _, b in ipairs(Lang.binds) do pcall(function() b[1][b[2]] = tx(b[3]) end) end
        runRefreshers()
        if type(UI.SyncLiveNow) == "function" then pcall(UI.SyncLiveNow) end
    end

    -------------------------------------------------------------------------
    -- 5. CELESTIAL ULTRA GLASS SHELL, TRIPLE AURORA, BEVELS & TOASTS
    -------------------------------------------------------------------------
    local function buildShell()
        local parentGui = nil
        if type(gethui) == "function" then pcall(function() parentGui = gethui() end) end
        if typeof(parentGui) ~= "Instance" then pcall(function() parentGui = game:GetService("CoreGui") end) end
        local sg = new("ScreenGui", {
            Name = "NF_CelestialAurora_APL", ResetOnSpawn = false, IgnoreGuiInset = true,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 9999,
        })
        if type(syn) == "table" and type(syn.protect_gui) == "function" then pcall(syn.protect_gui, sg) end
        if not pcall(function() sg.Parent = parentGui end) or not sg.Parent then
            sg.Parent = LP:WaitForChild("PlayerGui")
        end
        UI.SG = sg

        -- Glass Toast Stack
        local th = new("Frame", {
            BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -18),
            Size = UDim2.fromOffset(348, 420), ZIndex = 200,
        }, sg)
        local tl = vlist(th, 8)
        tl.VerticalAlignment = Enum.VerticalAlignment.Bottom
        UI.ToastHost = th

        -- Main Holder + 3-Layer Ambient Bloom + Frosted Obsidian Shell
        local holder = new("Frame", {
            Name = "CelestialHolder", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(UI.Base.W, UI.Base.H), ZIndex = 10,
        }, sg)
        UI.Holder = holder
        UI.HScale = new("UIScale", {Scale = 1}, holder)

        local glow2 = new("Frame", {BackgroundTransparency = 0.94, Size = UDim2.new(1, 84, 1, 84), Position = UDim2.fromOffset(-42, -42), Visible = Cfg.GlowFX, ZIndex = 10}, holder)
        corner(glow2, 42)
        bindA(glow2, "BackgroundColor3", "sec")
        UI.Glow2 = glow2

        local glow = new("Frame", {BackgroundTransparency = 0.87, Size = UDim2.new(1, 28, 1, 28), Position = UDim2.fromOffset(-14, -14), Visible = Cfg.GlowFX, ZIndex = 11}, holder)
        corner(glow, 26)
        bindA(glow, "BackgroundColor3")
        UI.Glow = glow

        local win = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.04, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 12}, holder)
        corner(win, 18)
        new("UIGradient", {Rotation = 90, Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(14, 16, 28)),
            ColorSequenceKeypoint.new(0.45, Color3.fromRGB(9, 11, 20)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(6, 7, 14)),
        })}, win)
        local rim = stroke(win, Color3.new(1, 1, 1), 2, 0.18)
        UI.RimGrad = new("UIGradient", {Rotation = 0}, rim)
        bindA(UI.RimGrad, "Color", "prism")
        UI.Win = win

        -- Triple Internal Drifting Aurora Nebulae + Floating Starfield Motes
        local auroraLayer = new("Frame", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, Visible = Cfg.GlowFX, ZIndex = 12}, win)
        UI.AuroraLayer = auroraLayer

        local blobA = new("Frame", {BackgroundTransparency = 0.80, Size = UDim2.fromOffset(500, 500), Position = UDim2.fromOffset(-140, -150), ZIndex = 12}, auroraLayer)
        corner(blobA, 250)
        bindA(blobA, "BackgroundColor3")
        new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1)})}, blobA)
        UI.BlobA = blobA

        local blobB = new("Frame", {BackgroundTransparency = 0.82, Size = UDim2.fromOffset(460, 460), Position = UDim2.new(1, -240, 1, -220), ZIndex = 12}, auroraLayer)
        corner(blobB, 230)
        bindA(blobB, "BackgroundColor3", "sec")
        new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.28), NumberSequenceKeypoint.new(1, 1)})}, blobB)
        UI.BlobB = blobB

        local blobC = new("Frame", {BackgroundTransparency = 0.87, Size = UDim2.fromOffset(360, 360), Position = UDim2.new(0.55, -180, 0.15, -80), ZIndex = 12}, auroraLayer)
        corner(blobC, 180)
        bindA(blobC, "BackgroundColor3", "ter")
        new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.36), NumberSequenceKeypoint.new(1, 1)})}, blobC)
        UI.BlobC = blobC

        -- Subtle Cyber-Glass Ambient Grid Hairlines
        for _, yf in ipairs({0.22, 0.48, 0.74}) do
            new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.955, Position = UDim2.fromScale(0, yf), Size = UDim2.new(1, 0, 0, 1), ZIndex = 12}, auroraLayer)
        end
        for _, xf in ipairs({0.36, 0.68}) do
            new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.96, Position = UDim2.fromScale(xf, 0), Size = UDim2.new(0, 1, 1, 0), ZIndex = 12}, auroraLayer)
        end

        local moteSpecs = {
            {0.14, 0.18, 4, 0.7, 0.0, nil},   {0.28, 0.80, 3, 0.9, 1.3, "sec"},
            {0.44, 0.28, 4, 0.6, 2.4, "ter"}, {0.58, 0.68, 3, 0.8, 3.6, nil},
            {0.74, 0.20, 5, 0.55, 4.7, "sec"},{0.86, 0.76, 4, 0.72, 5.5, "ter"},
            {0.22, 0.50, 3, 0.85, 2.0, nil},  {0.92, 0.44, 4, 0.65, 0.9, "ter"},
            {0.48, 0.88, 3, 0.78, 3.1, "sec"},{0.67, 0.42, 4, 0.62, 1.8, nil},
            {0.36, 0.14, 3, 0.82, 4.2, "ter"},{0.80, 0.58, 3, 0.70, 0.4, "sec"},
        }
        for _, ms in ipairs(moteSpecs) do
            local m = new("Frame", {
                BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.45,
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(ms[1], ms[2]),
                Size = UDim2.fromOffset(ms[3], ms[3]), ZIndex = 12,
            }, auroraLayer)
            corner(m, 99)
            bindA(m, "BackgroundColor3", ms[6])
            UI.Motes[#UI.Motes + 1] = {o = m, bx = ms[1], by = ms[2], sp = ms[4], ph = ms[5]}
        end

        -- Top & Left Specular Glass Bevel Lips
        new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.62, Position = UDim2.fromOffset(22, 0), Size = UDim2.new(1, -44, 0, 1), ZIndex = 30}, win)
        new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.82, Position = UDim2.fromOffset(0, 22), Size = UDim2.new(0, 1, 1, -44), ZIndex = 30}, win)

        -- Ambient Top Aurora Wash
        local wash = new("Frame", {BackgroundTransparency = 0.88, Size = UDim2.new(1, 0, 0, 148), Visible = Cfg.GlowFX, ZIndex = 12}, win)
        bindA(wash, "BackgroundColor3")
        new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})}, wash)
        UI.Wash = wash

        -- Overlay for profile modal (parented to holder with anti-click-through guard)
        local ov = new("Frame", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 120}, holder)
        local ct = new("TextButton", {BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 120, AutoButtonColor = false}, ov)
        corner(ct, 18)
        UI.Overlay, UI.Catcher = ov, ct
    end
    buildShell()

    local function notify(title, msg, kind)
        if not Env.Alive then return end
        local key = tx(title) .. "|" .. tx(msg)
        local now = os.clock()
        if Env.ToastSeen[key] and now - Env.ToastSeen[key] < 0.7 then return end
        Env.ToastSeen[key] = now
        local col = (kind == "ok" and TH.Green) or (kind == "err" and TH.Red) or (kind == "warn" and TH.Yellow) or TH.Accent
        local slot = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 72), ZIndex = 200}, UI.ToastHost)
        local card = new("Frame", {BackgroundColor3 = TH.Panel, BackgroundTransparency = 0.03, Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 0), ZIndex = 201}, slot)
        corner(card, 13)
        stroke(card, col, 1.5, 0.2)
        local bar = new("Frame", {BackgroundColor3 = col, Size = UDim2.fromOffset(4, 42), Position = UDim2.fromOffset(6, 15), ZIndex = 202}, card)
        corner(bar, 2)
        local dot = new("Frame", {BackgroundColor3 = col, Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(18, 16), ZIndex = 202}, card)
        corner(dot, 4)
        Txt(card, tx(title), 14, TH.WBold, TH.Text, {Position = UDim2.fromOffset(34, 9), Size = UDim2.new(1, -44, 0, 20), ZIndex = 202})
        Txt(card, tx(msg), 13, TH.WMed, TH.Sub, {Position = UDim2.fromOffset(34, 30), Size = UDim2.new(1, -44, 0, 34), TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 202})
        task.delay(3.8, function()
            if card.Parent then
                tw(card, 0.25, {BackgroundTransparency = 0.9})
                task.wait(0.26)
                if slot.Parent then slot:Destroy() end
            end
        end)
    end
    tapErrorNotify = notify

    local function fitScale()
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
        local curW = math.max(UI.MinW, UI.Holder.Size.X.Offset)
        local curH = math.max(64, UI.Holder.Size.Y.Offset)
        local fit = math.min((vp.X - 24) / curW, (vp.Y - 24) / math.max(curH, UI.MinH))
        UI.HScale.Scale = math.clamp(math.min(fit, (tonumber(Cfg.Scale) or 100) / 100), 0.44, 1.3)
    end
    fitScale()
    local camConn = nil
    local function hookCamResize()
        if camConn then pcall(function() camConn:Disconnect() end) end
        if workspace.CurrentCamera then
            camConn = track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitScale))
        end
    end
    hookCamResize()
    track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hookCamResize))

    local popupGuardUntil = 0
    local function closePopups()
        if type(UI.ActiveDropdownClose) == "function" then
            pcall(UI.ActiveDropdownClose)
            UI.ActiveDropdownClose = nil
        end
        for _, c in ipairs(UI.Overlay:GetChildren()) do
            if c ~= UI.Catcher then c:Destroy() end
        end
        UI.Catcher.BackgroundTransparency = 1
        UI.Overlay.Visible = false
    end
    onTap(UI.Catcher, function()
        if os.clock() < popupGuardUntil then return end
        closePopups()
    end)

    local function relPos(obj)
        local s = math.max(0.1, UI.HScale.Scale)
        return (obj.AbsolutePosition - UI.Win.AbsolutePosition) / s, obj.AbsoluteSize / s
    end

    -------------------------------------------------------------------------
    -- 6. TITLE BAR, SIDEBAR, HERO STAGE & DUAL-SHIMMER PAGE BUILDER
    -------------------------------------------------------------------------
    local function buildChrome()
        local tb = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.08, Size = UDim2.new(1, 0, 0, 64), ZIndex = 20}, UI.Win)
        new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(18, 21, 36), Color3.fromRGB(11, 13, 24))}, tb)
        local tbLine = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, 2), Position = UDim2.fromOffset(0, 62), ZIndex = 21}, tb)
        bindA(new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(0.5, 0.42), NumberSequenceKeypoint.new(1, 0.12)})}, tbLine), "Color", "prism")
        UI.TitleBar = tb
        UI.DragZone = new("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(82, 0), Size = UDim2.new(1, -530, 1, 0), ZIndex = 20}, tb)

        local lightsDock = new("Frame", {BackgroundColor3 = TH.Row, BackgroundTransparency = 0.35, Position = UDim2.fromOffset(12, 19), Size = UDim2.fromOffset(70, 26), ZIndex = 25}, tb)
        corner(lightsDock, 13)
        stroke(lightsDock, TH.Stroke, 1, 0.35)
        local lights = new("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 25), Size = UDim2.fromOffset(62, 14), ZIndex = 26}, tb)
        UI.Lights, UI.LightGlyphs = lights, {}
        track(lights.MouseEnter:Connect(function() for _, g in ipairs(UI.LightGlyphs) do tw(g, 0.12, {TextTransparency = 0.05}) end end))
        track(lights.MouseLeave:Connect(function() for _, g in ipairs(UI.LightGlyphs) do tw(g, 0.12, {TextTransparency = 1}) end end))

        local logoHalo = new("Frame", {Size = UDim2.fromOffset(54, 54), Position = UDim2.fromOffset(88, 5), BackgroundTransparency = 0.74, ZIndex = 20}, tb)
        corner(logoHalo, 16)
        bindA(logoHalo, "BackgroundColor3")
        local logo = new("Frame", {Size = UDim2.fromOffset(42, 42), Position = UDim2.fromOffset(94, 11), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 21}, tb)
        corner(logo, 12)
        UI.LogoGrad = new("UIGradient", {Rotation = 45}, logo)
        bindA(UI.LogoGrad, "Color", "prism")
        stroke(logo, Color3.new(1, 1, 1), 1.6, 0.35)
        new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.65, Position = UDim2.fromOffset(6, 2), Size = UDim2.new(1, -12, 0, 2), ZIndex = 22}, logo)
        Txt(logo, "NF", 16, TH.WBold, Color3.new(1, 1, 1), {Size = UDim2.fromScale(1, 1), TextXAlignment = TH.XC, ZIndex = 22})

        local hubTitle = Txt(tb, "NONGFINLAND HUB", 16, TH.WBold, Color3.new(1, 1, 1), {Position = UDim2.fromOffset(146, 10), Size = UDim2.fromOffset(164, 22), ZIndex = 21})
        new("UIGradient", {Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(206, 214, 248))}, hubTitle)
        local vPill = new("Frame", {BackgroundColor3 = TH.Accent, BackgroundTransparency = 0.76, Position = UDim2.fromOffset(310, 12), Size = UDim2.fromOffset(50, 20), ZIndex = 21}, tb)
        corner(vPill, 7)
        bindA(vPill, "BackgroundColor3")
        bindA(stroke(vPill, TH.Accent, 1.2, 0.2), "Color")
        Txt(vPill, "v10.0", 10, TH.WBold, Color3.new(1, 1, 1), {Size = UDim2.fromScale(1, 1), TextXAlignment = TH.XC, ZIndex = 22})

        local crumb = new("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(146, 35), Size = UDim2.fromOffset(230, 18), ZIndex = 21}, tb)
        hlist(crumb, 5)
        Txt(crumb, "Anime Pixel Legends  /", 12, TH.WMed, TH.Sub, {AutomaticSize = TH.AX, Size = UDim2.fromOffset(0, 18), TextTruncate = Enum.TextTruncate.None, ZIndex = 21})
        UI.CrumbB = Txt(crumb, "", 12, TH.WBold, TH.Accent, {AutomaticSize = TH.AX, Size = UDim2.fromOffset(0, 18), TextTruncate = Enum.TextTruncate.None, ZIndex = 21})
        bindA(UI.CrumbB, "TextColor3")

        local rb = new("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(1, -366, 1, 0), ZIndex = 26}, tb)
        hlist(rb, 8, Enum.HorizontalAlignment.Right)

        local sw = new("Frame", {BackgroundTransparency = 1, Size = UDim2.fromOffset(32, 32), ZIndex = 27}, rb)
        hlist(sw, 4)
        local sb = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = TH.Row, BackgroundTransparency = 0.08, Size = UDim2.fromOffset(32, 32), ZIndex = 27}, sw)
        corner(sb, 9)
        stroke(sb, TH.Stroke, 1.1, 0.2)
        drawVectorIcon(sb, "search", 15, TH.Sub, 28)
        local sbox = new("TextBox", {
            BackgroundColor3 = TH.Row, Size = UDim2.fromOffset(0, 32), Text = "",
            FontFace = F(TH.WMed), TextSize = 13, TextColor3 = TH.Text, PlaceholderColor3 = TH.Dim, ClearTextOnFocus = false,
            TextXAlignment = TH.XL, Visible = false, ZIndex = 27, ClipsDescendants = true,
        }, sw)
        corner(sbox, 9)
        pad(sbox, 0, 0, 10, 10)
        bindT(sbox, L("Search features...", "ค้นหาฟีเจอร์..."), "PlaceholderText")
        UI.SearchWrap, UI.SearchBtn, UI.SearchBox = sw, sb, sbox

        local tele = new("Frame", {BackgroundColor3 = TH.Row, BackgroundTransparency = 0.08, Size = UDim2.fromOffset(124, 32), ZIndex = 27}, rb)
        corner(tele, 9)
        stroke(tele, TH.Stroke, 1.1, 0.2)
        local tDot = new("Frame", {BackgroundColor3 = TH.Green, Size = UDim2.fromOffset(7, 7), Position = UDim2.fromOffset(10, 12), ZIndex = 28}, tele)
        corner(tDot, 4)
        local tTxt = Txt(tele, "60 FPS • 0ms", 12, TH.WSemi, TH.Text, {Position = UDim2.fromOffset(22, 0), Size = UDim2.new(1, -26, 1, 0), ZIndex = 28})
        UI.TeleDot, UI.TeleTxt = tDot, tTxt

        local lseg = new("Frame", {BackgroundColor3 = TH.Row, BackgroundTransparency = 0.06, Size = UDim2.fromOffset(94, 32), ClipsDescendants = true, ZIndex = 27}, rb)
        corner(lseg, 9)
        stroke(lseg, TH.Stroke, 1.1, 0.18)
        local lThumb = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(44, 26), ZIndex = 28}, lseg)
        corner(lThumb, 7)
        bindA(new("UIGradient", {Rotation = 15}, lThumb), "Color", "seq")
        stroke(lThumb, Color3.new(1, 1, 1), 1, 0.45)
        UI.LangSeg, UI.LangThumb = lseg, lThumb

        local pb = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.14, Size = UDim2.fromOffset(168, 46), ZIndex = 27}, rb)
        corner(pb, 12)
        new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(32, 37, 58), Color3.fromRGB(19, 22, 36))}, pb)
        local pbSt = stroke(pb, TH.Stroke, 1.15, 0.18)
        local av = new("ImageLabel", {Image = UI.Avatar, BackgroundColor3 = TH.Row, Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(5, 5), ZIndex = 28}, pb)
        corner(av, 18)
        local avRing = stroke(av, Color3.new(1, 1, 1), 2, 0.04)
        UI.ProfGrad = new("UIGradient", {Rotation = 0}, avRing)
        bindA(UI.ProfGrad, "Color", "prism")
        local dot = new("Frame", {BackgroundColor3 = TH.Green, Size = UDim2.fromOffset(9, 9), Position = UDim2.fromOffset(32, 32), ZIndex = 30}, pb)
        corner(dot, 5)
        stroke(dot, TH.Bg, 2)
        Txt(pb, LP.DisplayName, 13, TH.WBold, TH.Text, {Position = UDim2.fromOffset(48, 5), Size = UDim2.new(1, -54, 0, 18), ZIndex = 28})
        local bdg = Txt(pb, UI.IsPremium and L("PRO MEMBER", "สมาชิกระดับ PRO") or L("CELESTIAL v10", "CELESTIAL v10"), 10, TH.WBold, TH.Accent, {Position = UDim2.fromOffset(48, 25), Size = UDim2.new(1, -54, 0, 14), ZIndex = 28})
        bindA(bdg, "TextColor3")
        track(pb.MouseEnter:Connect(function() tw(pb, 0.12, {BackgroundTransparency = 0.02}) tw(pbSt, 0.12, {Color = TH.Accent, Transparency = 0.1}) end))
        track(pb.MouseLeave:Connect(function() tw(pb, 0.12, {BackgroundTransparency = 0.14}) tw(pbSt, 0.12, {Color = TH.Stroke, Transparency = 0.18}) end))
        UI.ProfBtn = pb

        local body = new("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 1, -64), ZIndex = 13}, UI.Win)
        local side = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.08, Size = UDim2.new(0, 230, 1, 0), ZIndex = 13}, body)
        new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(13, 15, 26), Color3.fromRGB(8, 10, 18))}, side)
        local sDiv = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.72, Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0), ZIndex = 14}, side)
        bindA(new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.5, 0.65), NumberSequenceKeypoint.new(1, 0.2)})}, sDiv), "Color", "seq")
        local nav = new("ScrollingFrame", {
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -48), ScrollBarThickness = 2, ScrollBarImageColor3 = TH.Dim,
            ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), AutomaticCanvasSize = TH.AY, ZIndex = 14,
        }, side)
        pad(nav, 10, 10, 10, 10)
        local navLay = vlist(nav, 4)
        track(navLay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            nav.CanvasSize = UDim2.fromOffset(0, navLay.AbsoluteContentSize.Y + 20)
        end))

        local foot = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.12, Position = UDim2.new(0, 10, 1, -43), Size = UDim2.new(1, -20, 0, 33), ZIndex = 14}, side)
        corner(foot, 10)
        new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(24, 28, 45), Color3.fromRGB(15, 18, 30))}, foot)
        stroke(foot, TH.Stroke, 1.1, 0.2)
        local fdot = new("Frame", {BackgroundColor3 = TH.Yellow, Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(11, 12), ZIndex = 15}, foot)
        corner(fdot, 4)
        UI.FootDot = fdot
        UI.FootTxt = Txt(foot, "LOADING", 12, TH.WBold, TH.Sub, {Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -30, 1, 0), ZIndex = 15})
        UI.Body, UI.Nav = body, nav
        UI.Content = new("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(230, 0), Size = UDim2.new(1, -230, 1, 0), ClipsDescendants = true, ZIndex = 13}, body)
    end
    buildChrome()

    local function section(val)
        local f = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), ZIndex = 15}, UI.Nav)
        local dash = new("Frame", {Size = UDim2.fromOffset(10, 2), Position = UDim2.fromOffset(10, 17), ZIndex = 15}, f)
        corner(dash, 1)
        bindA(dash, "BackgroundColor3")
        Txt(f, val, 11, TH.WBold, TH.Dim, {Position = UDim2.fromOffset(25, 9), Size = UDim2.new(1, -26, 0, 16), ZIndex = 15})
    end

    local function selectPage(id)
        local P = UI.Pages[id]
        if not P then return end
        UI.CurPage = id
        for pid, Q in pairs(UI.Pages) do
            local on = pid == id
            Q.sf.Visible = on
            Q.sf.Position = UDim2.fromOffset(0, 0)
            Q.hi.Visible = on
            Q.lbl.TextColor3 = on and TH.Text or TH.Sub
            Q.icoWrap.BackgroundColor3 = on and TH.Accent or TH.Row
            Q.icoWrap.BackgroundTransparency = on and 0.12 or 0.25
            if Q.icoSt then Q.icoSt.Color = on and lighten(TH.Accent, 0.35) or TH.Stroke Q.icoSt.Transparency = on and 0.15 or 0.35 end
            Q.setIco(on and Color3.new(1, 1, 1) or TH.Sub)
        end
        UI.CrumbB.Text = tx(P.title)
        closePopups()
        if type(UI.SyncLiveNow) == "function" then pcall(UI.SyncLiveNow) end
    end

    local function buildPageHero(parent, iconKind, titleVal, subVal, chipGetter)
        local card = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.03, Size = UDim2.new(1, 0, 0, 84), ClipsDescendants = true, ZIndex = 15}, parent)
        corner(card, 15)
        new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(23, 27, 45), Color3.fromRGB(13, 15, 27))}, card)
        bindA(stroke(card, TH.Accent, 1.3, 0.32), "Color")
        local topLine = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, 2), ZIndex = 17}, card)
        bindA(new("UIGradient", {}, topLine), "Color", "prism")

        local wash = new("Frame", {BackgroundTransparency = 0.72, Size = UDim2.fromScale(1, 1), ZIndex = 15}, card)
        bindA(wash, "BackgroundColor3")
        new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.55, 0.72), NumberSequenceKeypoint.new(1, 1)})}, wash)

        local wm = new("Frame", {BackgroundTransparency = 0.90, Size = UDim2.fromOffset(96, 96), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, 0), Rotation = 45, ZIndex = 15}, card)
        corner(wm, 18)
        bindA(wm, "BackgroundColor3", "sec")
        bindA(stroke(wm, TH.Accent, 1.3, 0.65), "Color", "sec")
        local wm2 = new("Frame", {BackgroundTransparency = 0.93, Size = UDim2.fromOffset(64, 64), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -92, 0.5, 16), Rotation = 45, ZIndex = 15}, card)
        corner(wm2, 14)
        bindA(wm2, "BackgroundColor3", "ter")
        bindA(stroke(wm2, TH.Accent, 1.1, 0.72), "Color", "ter")

        local beam = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.84, Size = UDim2.fromOffset(180, 220), Position = UDim2.new(-0.25, 0, -0.6, 0), Rotation = 22, Visible = Cfg.GlowFX, ZIndex = 15}, card)
        new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.28), NumberSequenceKeypoint.new(1, 1)})}, beam)
        UI.Shimmers[#UI.Shimmers + 1] = beam

        local badgeHalo = new("Frame", {BackgroundTransparency = 0.76, Size = UDim2.fromOffset(62, 62), Position = UDim2.fromOffset(10, 11), ZIndex = 15}, card)
        corner(badgeHalo, 18)
        bindA(badgeHalo, "BackgroundColor3")
        local badge = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(50, 50), Position = UDim2.fromOffset(16, 17), ZIndex = 16}, card)
        corner(badge, 14)
        bindA(new("UIGradient", {Rotation = 35}, badge), "Color", "seq")
        stroke(badge, Color3.new(1, 1, 1), 1.5, 0.35)
        drawVectorIcon(badge, iconKind, 23, Color3.new(1, 1, 1), 18)

        Txt(card, titleVal, 19, TH.WBold, TH.Text, {Position = UDim2.fromOffset(78, 15), Size = UDim2.new(1, -238, 0, 26), ZIndex = 16})
        Txt(card, subVal, 13, TH.WMed, TH.Sub, {Position = UDim2.fromOffset(78, 45), Size = UDim2.new(1, -238, 0, 20), ZIndex = 16})

        if chipGetter then
            local chip = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.08, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(146, 34), ZIndex = 16}, card)
            corner(chip, 11)
            new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(30, 35, 56), Color3.fromRGB(18, 21, 35))}, chip)
            bindA(stroke(chip, TH.Accent, 1.35, 0.22), "Color")
            local cDot = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 11, 0.5, 0), Size = UDim2.fromOffset(7, 7), ZIndex = 17}, chip)
            corner(cDot, 4)
            bindA(cDot, "BackgroundColor3")
            local ct = Txt(chip, "--", 13, TH.WBold, TH.Text, {Position = UDim2.fromOffset(22, 0), Size = UDim2.new(1, -28, 1, 0), TextXAlignment = TH.XC, ZIndex = 17})
            UI.Live[#UI.Live + 1] = function()
                if not ct.Parent then return false end
                local ok, txt = pcall(chipGetter)
                if ok and txt then ct.Text = tx(txt) end
            end
        end
        return card
    end

    local function newPage(id, iconKind, titleVal, descVal, chipGetter)
        local btn = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = TH.Hover, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), ZIndex = 15}, UI.Nav)
        corner(btn, 11)
        local hi = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.74, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 15}, btn)
        corner(hi, 11)
        bindA(new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.78)})}, hi), "Color", "seq")
        bindA(stroke(hi, TH.Accent, 1.25, 0.22), "Color")
        local bar = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(4, 24), Position = UDim2.fromOffset(1, 10), ZIndex = 16}, hi)
        corner(bar, 2)
        bindA(new("UIGradient", {Rotation = 90}, bar), "Color", "seq")

        local icoWrap = new("Frame", {BackgroundColor3 = TH.Row, BackgroundTransparency = 0.25, Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(9, 7), ZIndex = 16}, btn)
        corner(icoWrap, 9)
        local icoSt = stroke(icoWrap, TH.Stroke, 1, 0.35)
        local _, setIco = drawVectorIcon(icoWrap, iconKind or id, 16, TH.Sub, 17)
        local lbl = Txt(btn, titleVal, 14, TH.WSemi, TH.Sub, {Position = UDim2.fromOffset(47, 0), Size = UDim2.new(1, -68, 1, 0), ZIndex = 16})
        local dot = new("Frame", {Size = UDim2.fromOffset(7, 7), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Visible = false, ZIndex = 16}, btn)
        corner(dot, 4)
        bindA(dot, "BackgroundColor3")
        track(btn.MouseEnter:Connect(function() if UI.CurPage ~= id then tw(btn, 0.12, {BackgroundTransparency = 0.45}) end end))
        track(btn.MouseLeave:Connect(function() tw(btn, 0.12, {BackgroundTransparency = 1}) end))
        onTap(btn, function() selectPage(id) end)

        local sf = new("ScrollingFrame", {
            BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScrollBarThickness = 3, ScrollBarImageColor3 = TH.Dim,
            ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), AutomaticCanvasSize = TH.AY, Visible = false, ZIndex = 14,
        }, UI.Content)
        pad(sf, 14, 20, 14, 14)
        local sfLay = vlist(sf, 12)
        track(sfLay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            sf.CanvasSize = UDim2.fromOffset(0, sfLay.AbsoluteContentSize.Y + 34)
        end))

        local full = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = TH.AY, ZIndex = 14}, sf)
        vlist(full, 12)
        if descVal then
            buildPageHero(full, iconKind or id, titleVal, descVal, chipGetter)
        end

        local row = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = TH.AY, ZIndex = 14}, sf)
        local c1 = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(0.5, -6, 0, 0), AutomaticSize = TH.AY, ZIndex = 14}, row)
        vlist(c1, 12)
        local c2 = new("Frame", {BackgroundTransparency = 1, Position = UDim2.new(0.5, 6, 0, 0), Size = UDim2.new(0.5, -6, 0, 0), AutomaticSize = TH.AY, ZIndex = 14}, row)
        vlist(c2, 12)

        local P = {id = id, title = titleVal, btn = btn, hi = hi, icoWrap = icoWrap, icoSt = icoSt, setIco = setIco, lbl = lbl, dot = dot, sf = sf, full = full, c1 = c1, c2 = c2, keys = {}, rows = {}}
        UI.Pages[id] = P
        UI.PageOrder[#UI.PageOrder + 1] = id
        return P
    end

    -------------------------------------------------------------------------
    -- 7. CELESTIAL BENTO WIDGETS (CARDS, TOGGLES, SEGMENTED, DROPDOWN, SLIDER)
    -------------------------------------------------------------------------
    local W = {}
    local function regRow(P, obj, val, key)
        P.rows[#P.rows + 1] = {obj = obj, val = val}
        if key then P.keys[#P.keys + 1] = key end
    end
    local function hoverRow(row)
        track(row.MouseEnter:Connect(function() tw(row, 0.12, {BackgroundTransparency = 0.52}) end))
        track(row.MouseLeave:Connect(function() tw(row, 0.12, {BackgroundTransparency = 1}) end))
    end
    local function rowLabel(row, labelVal, descVal, rightW)
        local h = descVal and 58 or 44
        Txt(row, labelVal, 14, TH.WSemi, TH.Text, {Position = UDim2.fromOffset(10, descVal and 8 or 0), Size = UDim2.new(1, -(rightW + 24), 0, descVal and 20 or h), ZIndex = 16})
        if descVal then
            Txt(row, descVal, 12, TH.WReg, TH.Sub, {Position = UDim2.fromOffset(10, 30), Size = UDim2.new(1, -(rightW + 24), 0, 18), ZIndex = 16})
        end
    end

    function W.Card(parent, titleVal)
        local card = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.04, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = TH.AY, ClipsDescendants = true, ZIndex = 15}, parent)
        corner(card, 15)
        new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(22, 26, 42), Color3.fromRGB(13, 16, 28))}, card)
        local cst = stroke(card, TH.Stroke, 1.2, 0.12)
        vlist(card, 0)
        local topBar = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, 2), ZIndex = 17}, card)
        local tbG = new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.08), NumberSequenceKeypoint.new(0.65, 0.55), NumberSequenceKeypoint.new(1, 0.92)})}, topBar)
        bindA(tbG, "Color", "prism")
        local head = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = TH.Row, BackgroundTransparency = 0.42, Size = UDim2.new(1, 0, 0, 44), ClipsDescendants = true, ZIndex = 16}, card)
        local hWash = new("Frame", {BackgroundTransparency = 0.84, Size = UDim2.fromScale(1, 1), ZIndex = 16}, head)
        bindA(hWash, "BackgroundColor3")
        new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0.78), NumberSequenceKeypoint.new(1, 1)})}, hWash)
        local chevPill = new("Frame", {BackgroundColor3 = TH.Bg, BackgroundTransparency = 0.15, Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(12, 11), ZIndex = 17}, head)
        corner(chevPill, 7)
        bindA(stroke(chevPill, TH.Accent, 1, 0.45), "Color")
        local chev = Txt(chevPill, "v", 12, TH.WBold, TH.Accent, {Size = UDim2.fromScale(1, 1), TextXAlignment = TH.XC, ZIndex = 18})
        bindA(chev, "TextColor3")
        local hTxt = Txt(head, titleVal, 13, TH.WBold, TH.Text, {Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -54, 1, 0), ZIndex = 17})
        new("Frame", {BackgroundColor3 = TH.Stroke, BackgroundTransparency = 0.45, Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), ZIndex = 17}, head)
        local body = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = TH.AY, ZIndex = 15}, card)
        pad(body, 6, 12, 8, 8)
        vlist(body, 4)
        track(card.MouseEnter:Connect(function() tw(cst, 0.16, {Color = TH.Accent, Transparency = 0.25}) end))
        track(card.MouseLeave:Connect(function() tw(cst, 0.16, {Color = TH.Stroke, Transparency = 0.12}) end))
        onTap(head, function()
            body.Visible = not body.Visible
            chev.Rotation = body.Visible and 0 or -90
            hTxt.TextTransparency = body.Visible and 0 or 0.4
        end)
        return body, card
    end

    function W.Hint(body, val)
        local wrap = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = TH.AY, ZIndex = 16}, body)
        pad(wrap, 3, 5, 10, 10)
        return Txt(wrap, val, 12, TH.WMed, TH.Dim, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = TH.AY, TextWrapped = true, TextTruncate = Enum.TextTruncate.None, ZIndex = 16})
    end

    function W.Toggle(body, P, labelVal, key, onChange, descVal)
        local h = descVal and 58 or 44
        local row = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = TH.Row, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, h), ZIndex = 16}, body)
        corner(row, 9)
        hoverRow(row)
        rowLabel(row, labelVal, descVal, 56)
        local pill = new("Frame", {Size = UDim2.fromOffset(48, 26), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), BackgroundColor3 = TH.Off, ZIndex = 16}, row)
        corner(pill, 13)
        local pillFill = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 16}, pill)
        corner(pillFill, 13)
        bindA(new("UIGradient", {Rotation = 15}, pillFill), "Color", "seq")
        local pSt = stroke(pill, TH.Stroke, 1.1, 0.25)
        local knob = new("Frame", {Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = Color3.fromRGB(186, 192, 212), ZIndex = 17}, pill)
        corner(knob, 10)
        local chk = Txt(knob, "✓", 12, TH.WBold, TH.Accent, {Size = UDim2.fromScale(1, 1), TextXAlignment = TH.XC, TextTransparency = 1, ZIndex = 18})
        local function refresh()
            local on = Cfg[key] == true
            pillFill.Visible = on
            pSt.Color = on and Color3.new(1, 1, 1) or TH.Stroke
            pSt.Transparency = on and 0.45 or 0.25
            knob.Position = on and UDim2.fromOffset(25, 3) or UDim2.fromOffset(3, 3)
            knob.BackgroundColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(186, 192, 212)
            chk.TextColor3 = TH.Accent
            chk.TextTransparency = on and 0 or 1
        end
        refresh()
        UI.Refreshers[#UI.Refreshers + 1] = refresh
        onTap(row, function()
            Cfg[key] = not Cfg[key]
            refresh()
            markDirty()
            if onChange then task.spawn(function() pcall(onChange, Cfg[key]) end) end
        end)
        regRow(P, row, labelVal, key)
        return row
    end

    function W.Segmented(body, P, labelVal, key, opts, onChange, segW)
        segW = segW or 176
        local row = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46), ZIndex = 16}, body)
        rowLabel(row, labelVal, nil, segW)
        local seg = new("Frame", {BackgroundColor3 = TH.Row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(segW, 34), ZIndex = 16}, row)
        corner(seg, 10)
        stroke(seg, TH.Stroke, 1.1, 0.22)
        pad(seg, 3, 3, 3, 3)
        hlist(seg, 3)
        local n, btns = #opts, {}
        local function refresh()
            for _, b in ipairs(btns) do
                local on = Cfg[key] == b.val
                b.fill.Visible = on
                b.st.Transparency = on and 0.45 or 1
                b.lbl.TextColor3 = on and Color3.new(1, 1, 1) or TH.Sub
                b.lbl.Text = tx(b.lab)
            end
        end
        for _, o in ipairs(opts) do
            local b = new("TextButton", {
                AutoButtonColor = false, BackgroundTransparency = 1, Text = "",
                Size = UDim2.new(1 / n, -(3 * (n - 1)) / n, 1, 0), ZIndex = 17,
            }, seg)
            corner(b, 7)
            local fill = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 17}, b)
            corner(fill, 7)
            bindA(new("UIGradient", {Rotation = 15}, fill), "Color", "seq")
            local bst = stroke(b, Color3.new(1, 1, 1), 1, 1)
            local lbl = Txt(b, tx(o[1]), 13, TH.WBold, TH.Sub, {Size = UDim2.fromScale(1, 1), TextXAlignment = TH.XC, ZIndex = 18})
            btns[#btns + 1] = {obj = b, fill = fill, lbl = lbl, val = o[2], lab = o[1], st = bst}
            onTap(b, function()
                Cfg[key] = o[2]
                refresh()
                markDirty()
                if onChange then task.spawn(function() pcall(onChange, o[2]) end) end
            end)
        end
        refresh()
        UI.Refreshers[#UI.Refreshers + 1] = refresh
        regRow(P, row, labelVal)
        return row
    end

    -- Instant Inline Celestial Accordion Dropdown (explicit wrap.Size + instant cache open + zero double-fire!)
    function W.Dropdown(body, P, labelVal, key, options, onChange, ddW)
        ddW = ddW or 204
        local wrap = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48), ClipsDescendants = false, ZIndex = 16}, body)
        vlist(wrap, 0)

        local row = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48), ZIndex = 16}, wrap)
        rowLabel(row, labelVal, nil, ddW)

        local btn = new("TextButton", {
            Text = "", AutoButtonColor = false, Active = true, BackgroundColor3 = Color3.new(1, 1, 1),
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(ddW, 36), ZIndex = 17,
        }, row)
        corner(btn, 10)
        new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(36, 42, 68), Color3.fromRGB(20, 24, 41))}, btn)
        local bst = stroke(btn, TH.Stroke, 1.3, 0.12)

        local sDot = new("Frame", {BackgroundColor3 = TH.Accent, Active = false, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(8, 8), ZIndex = 18}, btn)
        corner(sDot, 4)
        local vt = Txt(btn, "", 13, TH.WBold, TH.Text, {Active = false, Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -58, 1, 0), ZIndex = 18})

        local chevBox = new("Frame", {BackgroundColor3 = TH.Hover, BackgroundTransparency = 0.12, Active = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -5, 0.5, 0), Size = UDim2.fromOffset(26, 26), ZIndex = 18}, btn)
        corner(chevBox, 7)
        local chevSt = stroke(chevBox, TH.Stroke, 1, 0.22)
        local chevTxt = Txt(chevBox, "v", 12, TH.WBold, TH.Accent, {Active = false, Size = UDim2.fromScale(1, 1), TextXAlignment = TH.XC, ZIndex = 19})
        bindA(chevTxt, "TextColor3")

        local drawerHost = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), Visible = false, ClipsDescendants = true, ZIndex = 18}, wrap)
        pad(drawerHost, 2, 6, 8, 8)
        local drawer = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 19}, drawerHost)
        corner(drawer, 12)
        new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(25, 30, 52), Color3.fromRGB(13, 16, 29))}, drawer)
        bindA(stroke(drawer, TH.Accent, 1.5, 0.14), "Color")
        local dTop = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, 2), ZIndex = 21}, drawer)
        bindA(new("UIGradient", {}, dTop), "Color", "prism")

        local listSf = new("ScrollingFrame", {
            BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 1, -2),
            ScrollBarThickness = 3, ScrollBarImageColor3 = TH.Dim, ScrollingDirection = Enum.ScrollingDirection.Y,
            CanvasSize = UDim2.new(), ZIndex = 20,
        }, drawer)
        pad(listSf, 6, 6, 6, 6)
        vlist(listSf, 4)

        local isOpen = false
        local function getOpts(forceRescan)
            if type(options) == "function" then
                local ok, r = pcall(options, forceRescan)
                return (ok and type(r) == "table") and r or {}
            end
            return options
        end

        local function closeDrawer()
            isOpen = false
            drawerHost.Visible = false
            drawerHost.Size = UDim2.new(1, 0, 0, 0)
            wrap.Size = UDim2.new(1, 0, 0, 48)
            chevTxt.Rotation = 0
            chevBox.BackgroundColor3 = TH.Hover
            chevBox.BackgroundTransparency = 0.12
            chevTxt.TextColor3 = TH.Accent
            bst.Color = TH.Stroke
            bst.Transparency = 0.12
            chevSt.Color = TH.Stroke
            if UI.ActiveDropdownClose == closeDrawer then UI.ActiveDropdownClose = nil end
        end

        local populate
        local function refresh()
            local opts = getOpts(false)
            local cur, lab, col = Cfg[key], nil, nil
            for _, o in ipairs(opts) do
                if o[2] == cur then lab, col = o[1], o[4] break end
            end
            if not lab and opts[1] and opts[1][2] ~= nil and type(options) == "function" and key == "Banner" then
                Cfg[key] = opts[1][2]
                lab, col = opts[1][1], opts[1][4]
            end
            vt.Text = lab and tx(lab) or tostring(Cfg[key])
            sDot.BackgroundColor3 = col or TH.Accent
            if isOpen and populate then populate(opts) end
        end

        local popConns = {}
        local function clearPopConns()
            for _, c in ipairs(popConns) do pcall(function() c:Disconnect() end) end
            table.clear(popConns)
        end

        populate = function(opts)
            clearPopConns()
            for _, c in ipairs(listSf:GetChildren()) do
                if c:IsA("GuiObject") then c:Destroy() end
            end
            if type(opts) ~= "table" or #opts == 0 then
                local emptyRow = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 38), ZIndex = 21}, listSf)
                Txt(emptyRow, L("No options found yet", "ยังไม่พบตัวเลือก"), 13, TH.WMed, TH.Sub, {Size = UDim2.fromScale(1, 1), TextXAlignment = TH.XC, ZIndex = 22})
                listSf.CanvasSize = UDim2.fromOffset(0, 52)
                drawerHost.Size = UDim2.new(1, 0, 0, 62)
                if isOpen then wrap.Size = UDim2.new(1, 0, 0, 110) end
                return
            end
            local rowH = 42
            for _, o in ipairs(opts) do
                local sel = (o[2] == Cfg[key])
                local col = o[4] or TH.Accent
                local it = new("TextButton", {
                    AutoButtonColor = false, Active = true, BackgroundColor3 = sel and col or TH.Row,
                    BackgroundTransparency = sel and 0.70 or 0.36, Size = UDim2.new(1, 0, 0, rowH), Text = "", ZIndex = 21,
                }, listSf)
                corner(it, 9)
                local itSt = stroke(it, sel and col or TH.Stroke, sel and 1.35 or 1, sel and 0.2 or 0.5)
                if sel then
                    local bar = new("Frame", {BackgroundColor3 = col, Active = false, Size = UDim2.fromOffset(4, 24), Position = UDim2.fromOffset(4, 9), ZIndex = 22}, it)
                    corner(bar, 2)
                end
                local tagTxt = o[3] and tx(o[3]) or nil
                local rightPad = tagTxt and 100 or 36
                Txt(it, tx(o[1]), 13, sel and TH.WBold or TH.WSemi, sel and TH.Text or Color3.fromRGB(216, 222, 244), {
                    Active = false, Position = UDim2.fromOffset(15, 0), Size = UDim2.new(1, -(rightPad + 15), 1, 0), ZIndex = 22,
                })
                if tagTxt then
                    local chip = new("Frame", {
                        BackgroundColor3 = col, BackgroundTransparency = 0.74, Active = false,
                        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, sel and -32 or -10, 0.5, 0), Size = UDim2.fromOffset(66, 22), ZIndex = 22,
                    }, it)
                    corner(chip, 6)
                    stroke(chip, col, 1, 0.32)
                    Txt(chip, tagTxt, 11, TH.WBold, lighten(col, 0.22), {Active = false, Size = UDim2.fromScale(1, 1), TextXAlignment = TH.XC, ZIndex = 23})
                end
                if sel then
                    local ck = new("Frame", {BackgroundColor3 = col, Active = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(20, 20), ZIndex = 22}, it)
                    corner(ck, 10)
                    Txt(ck, "✓", 12, TH.WBold, Color3.new(1, 1, 1), {Active = false, Size = UDim2.fromScale(1, 1), TextXAlignment = TH.XC, ZIndex = 23})
                end
                popConns[#popConns + 1] = it.MouseEnter:Connect(function()
                    tw(it, 0.1, {BackgroundTransparency = sel and 0.58 or 0.14})
                    tw(itSt, 0.1, {Color = col, Transparency = 0.16})
                end)
                popConns[#popConns + 1] = it.MouseLeave:Connect(function()
                    tw(it, 0.1, {BackgroundTransparency = sel and 0.70 or 0.36})
                    tw(itSt, 0.1, {Color = sel and col or TH.Stroke, Transparency = sel and 0.2 or 0.5})
                end)
                popConns[#popConns + 1] = it.MouseButton1Click:Connect(function()
                    Cfg[key] = o[2]
                    closeDrawer()
                    refresh()
                    markDirty()
                    if onChange then task.spawn(function() pcall(onChange, o[2], o[1]) end) end
                end)
            end
            local cnt = #opts
            local contentH = cnt * rowH + math.max(0, cnt - 1) * 4 + 14
            local visH = math.min(contentH, 236)
            listSf.CanvasSize = UDim2.fromOffset(0, contentH)
            local hostH = visH + 10
            drawerHost.Size = UDim2.new(1, 0, 0, hostH)
            if isOpen then wrap.Size = UDim2.new(1, 0, 0, 48 + hostH) end
        end

        local function openDrawer()
            if type(UI.ActiveDropdownClose) == "function" and UI.ActiveDropdownClose ~= closeDrawer then
                pcall(UI.ActiveDropdownClose)
            end
            UI.ActiveDropdownClose = closeDrawer
            isOpen = true
            -- Instant open using live cache (<1ms); only sync-scan if empty
            local curOpts = getOpts(false)
            if #curOpts == 0 then curOpts = getOpts(true) end
            populate(curOpts)
            drawerHost.Visible = true
            chevTxt.Rotation = 180
            chevBox.BackgroundColor3 = TH.Accent
            chevBox.BackgroundTransparency = 0.08
            chevTxt.TextColor3 = Color3.new(1, 1, 1)
            bst.Color = TH.Accent
            bst.Transparency = 0.06
            chevSt.Color = lighten(TH.Accent, 0.3)
            -- Non-blocking background refresh so newly rotated banners appear without freezing the click
            if type(options) == "function" then
                task.spawn(function()
                    local fresh = getOpts(true)
                    if Env.Alive and isOpen and type(fresh) == "table" and #fresh > 0 then
                        populate(fresh)
                    end
                end)
            end
        end

        refresh()
        UI.Refreshers[#UI.Refreshers + 1] = refresh
        track(btn.MouseEnter:Connect(function()
            if not isOpen then
                tw(bst, 0.12, {Color = TH.Accent, Transparency = 0.1})
                tw(chevSt, 0.12, {Color = TH.Accent, Transparency = 0.14})
            end
        end))
        track(btn.MouseLeave:Connect(function()
            if not isOpen then
                tw(bst, 0.12, {Color = TH.Stroke, Transparency = 0.12})
                tw(chevSt, 0.12, {Color = TH.Stroke, Transparency = 0.22})
            end
        end))
        onTap(btn, function()
            if isOpen then closeDrawer() else openDrawer() end
        end)
        regRow(P, wrap, labelVal)
        return wrap, refresh
    end

    function W.Number(body, P, labelVal, key, minV, maxV, onChange)
        local row = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), ZIndex = 16}, body)
        rowLabel(row, labelVal, nil, 152)
        local box = new("TextBox", {
            BackgroundColor3 = TH.Row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(152, 32),
            FontFace = F(TH.WSemi), TextSize = 14, TextColor3 = TH.Text, Text = tostring(Cfg[key]), TextXAlignment = TH.XL, ClearTextOnFocus = false, ZIndex = 17,
        }, row)
        corner(box, 8)
        pad(box, 0, 0, 10, 10)
        local st = stroke(box, TH.Accent, 1, 1)
        track(box.Focused:Connect(function() st.Color = TH.Accent tw(st, 0.14, {Transparency = 0.2}) end))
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
        local row = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 60), ZIndex = 16}, body)
        Txt(row, labelVal, 14, TH.WSemi, TH.Text, {Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -84, 0, 22), ZIndex = 16})
        local vPill = new("Frame", {BackgroundColor3 = TH.Row, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 4), Size = UDim2.fromOffset(60, 22), ZIndex = 16}, row)
        corner(vPill, 6)
        local val = Txt(vPill, "", 12, TH.WBold, TH.Accent, {Size = UDim2.fromScale(1, 1), TextXAlignment = TH.XC, ZIndex = 17})
        bindA(val, "TextColor3")
        local trk = new("Frame", {BackgroundColor3 = TH.Off, Position = UDim2.fromOffset(10, 38), Size = UDim2.new(1, -20, 0, 7), ZIndex = 16}, row)
        corner(trk, 4)
        local fill = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(0, 1), ZIndex = 17}, trk)
        corner(fill, 4)
        local fGrad = new("UIGradient", {}, fill)
        bindA(fGrad, "Color", "seq")
        local knob = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(17, 17), Position = UDim2.fromScale(0, 0.5), ZIndex = 18}, trk)
        corner(knob, 9)
        bindA(stroke(knob, TH.Accent, 2, 0.12), "Color")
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
        local hit = new("TextButton", {BackgroundTransparency = 1, Text = "", Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, -10), ZIndex = 19}, trk)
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
            Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(1, 1, 1),
            BackgroundTransparency = primary and 1 or 0, Size = size or UDim2.new(1, 0, 0, 38), ClipsDescendants = true, ZIndex = 16,
        }, parent)
        corner(b, 10)
        if primary then
            local bg = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 16}, b)
            corner(bg, 10)
            local g = new("UIGradient", {Rotation = 15}, bg)
            bindA(g, "Color", "seq")
            stroke(bg, Color3.new(1, 1, 1), 1.2, 0.44)
            local sheen = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.80, Size = UDim2.fromOffset(90, 120), Position = UDim2.new(-0.25, 0, -0.5, 0), Rotation = 22, Visible = Cfg.GlowFX, ZIndex = 17}, bg)
            new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.25), NumberSequenceKeypoint.new(1, 1)})}, sheen)
            UI.Shimmers[#UI.Shimmers + 1] = sheen
            track(b.MouseEnter:Connect(function() tw(bg, 0.12, {BackgroundTransparency = 0.12}) end))
            track(b.MouseLeave:Connect(function() tw(bg, 0.12, {BackgroundTransparency = 0}) end))
        elseif danger then
            new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(54, 22, 32), Color3.fromRGB(32, 14, 21))}, b)
            local dst = stroke(b, TH.Red, 1.2, 0.35)
            track(b.MouseEnter:Connect(function() tw(dst, 0.12, {Transparency = 0.08}) end))
            track(b.MouseLeave:Connect(function() tw(dst, 0.12, {Transparency = 0.35}) end))
        else
            new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(34, 39, 62), Color3.fromRGB(20, 24, 39))}, b)
            local sst = stroke(b, TH.Stroke, 1.2, 0.14)
            local lip = new("Frame", {Size = UDim2.fromOffset(3, 18), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), ZIndex = 17}, b)
            corner(lip, 2)
            bindA(lip, "BackgroundColor3")
            track(b.MouseEnter:Connect(function() tw(sst, 0.12, {Color = TH.Accent, Transparency = 0.12}) end))
            track(b.MouseLeave:Connect(function() tw(sst, 0.12, {Color = TH.Stroke, Transparency = 0.14}) end))
        end
        local lbl = Txt(b, labelVal, 14, TH.WBold, primary and Color3.new(1, 1, 1) or (danger and TH.Red or TH.Text), {
            Size = UDim2.fromScale(1, 1), TextXAlignment = TH.XC, ZIndex = 18,
        })
        if primary then new("UIStroke", {Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.65}, lbl) end
        onTap(b, function()
            task.spawn(function()
                local ok, e = pcall(cb, b, lbl)
                if not ok then notify("Error", tostring(e), "err") end
            end)
        end)
        return b, lbl
    end

    function W.Button(body, P, labelVal, cb, style)
        local wrap = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), ZIndex = 16}, body)
        pad(wrap, 3, 3, 8, 8)
        local _, lbl = mkBtn(wrap, labelVal, cb, style, UDim2.fromScale(1, 1))
        regRow(P, wrap, labelVal)
        return wrap, lbl
    end

    function W.Buttons(body, P, defs)
        local wrap = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), ZIndex = 16}, body)
        pad(wrap, 3, 3, 8, 8)
        hlist(wrap, 8)
        local n = #defs
        for _, d in ipairs(defs) do
            mkBtn(wrap, d[1], d[2], d[3], UDim2.new(1 / n, -(8 * (n - 1)) / n, 1, 0))
            regRow(P, wrap, d[1])
        end
        return wrap
    end

    local infoIdx = 0
    function W.Info(body, P, labelVal, getter)
        infoIdx = infoIdx + 1
        local row = new("Frame", {
            BackgroundColor3 = TH.Row, BackgroundTransparency = (infoIdx % 2 == 1) and 0.58 or 0.88,
            Size = UDim2.new(1, 0, 0, 36), ZIndex = 16,
        }, body)
        corner(row, 8)
        if infoIdx % 2 == 1 then stroke(row, TH.Stroke, 1, 0.62) end
        Txt(row, labelVal, 13, TH.WMed, TH.Sub, {Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.48, -12, 1, 0), ZIndex = 16})
        local v = Txt(row, "--", 13, TH.WBold, TH.Text, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0.52, 0, 1, 0), TextXAlignment = TH.XR, ZIndex = 16})
        UI.Live[#UI.Live + 1] = function()
            if not v.Parent then return false end
            local ok, r = pcall(getter)
            v.Text = ok and tx(r) or "--"
        end
        regRow(P, row, labelVal)
        return row
    end

    function W.TextInput(body, P, placeholderVal, btnVal, cb)
        local wrap = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46), ZIndex = 16}, body)
        pad(wrap, 4, 4, 8, 8)
        local box = new("TextBox", {
            BackgroundColor3 = TH.Row, Size = UDim2.new(1, -112, 1, 0), FontFace = F(TH.WSemi), TextSize = 14, TextColor3 = TH.Text,
            PlaceholderColor3 = TH.Dim, Text = "", TextXAlignment = TH.XL, ClearTextOnFocus = false, ZIndex = 17,
        }, wrap)
        corner(box, 8)
        stroke(box, TH.Stroke, 1, 0.25)
        pad(box, 0, 0, 10, 10)
        bindT(box, placeholderVal, "PlaceholderText")
        local b = mkBtn(wrap, btnVal, function() cb(box.Text, box) end, "primary", UDim2.new(0, 104, 1, 0))
        b.Position = UDim2.new(1, -104, 0, 0)
        regRow(P, wrap, btnVal)
        return wrap
    end

    function W.Tile(parent, titleVal, iconKind, getter)
        local t = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.04, ClipsDescendants = true, ZIndex = 15}, parent)
        corner(t, 14)
        new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(24, 28, 46), Color3.fromRGB(14, 16, 28))}, t)
        local tst = stroke(t, TH.Stroke, 1.2, 0.12)
        local topHair = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, 2), ZIndex = 17}, t)
        bindA(new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 0.95)})}, topHair), "Color", "prism")
        local wash = new("Frame", {BackgroundTransparency = 0.80, Size = UDim2.fromScale(1, 1), ZIndex = 15}, t)
        bindA(wash, "BackgroundColor3")
        new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})}, wash)
        local icoBg = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(12, 10), ZIndex = 16}, t)
        corner(icoBg, 9)
        bindA(new("UIGradient", {Rotation = 35}, icoBg), "Color", "seq")
        stroke(icoBg, Color3.new(1, 1, 1), 1, 0.45)
        drawVectorIcon(icoBg, iconKind, 15, Color3.new(1, 1, 1), 17)
        Txt(t, titleVal, 12, TH.WBold, TH.Sub, {Position = UDim2.fromOffset(50, 15), Size = UDim2.new(1, -58, 0, 20), ZIndex = 16})
        local v = Txt(t, "--", 24, TH.WBold, TH.Text, {Position = UDim2.fromOffset(14, 44), Size = UDim2.new(1, -24, 0, 30), ZIndex = 16})
        track(t.MouseEnter:Connect(function() tw(tst, 0.14, {Color = TH.Accent, Transparency = 0.18}) end))
        track(t.MouseLeave:Connect(function() tw(tst, 0.14, {Color = TH.Stroke, Transparency = 0.12}) end))
        UI.Live[#UI.Live + 1] = function()
            if not v.Parent then return false end
            local ok, r = pcall(getter)
            v.Text = ok and tx(r) or "--"
        end
        return t
    end

    -------------------------------------------------------------------------
    -- 8. REAL GAME ACTIONS, 5-LAYER LIVE BANNER SCANNER & PRIORITY SCHEDULER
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

    local function fmtRemain(sec)
        sec = tonumber(sec) or 0
        if sec <= 0 then return "--" end
        local d = math.floor(sec / 86400)
        local h = math.floor((sec % 86400) / 3600)
        local m = math.floor((sec % 3600) / 60)
        local s = math.floor(sec % 60)
        if d > 0 then return string.format("%dd %dh", d, h) end
        if h > 0 then return string.format("%dh %dm", h, m) end
        return string.format("%d:%02d", m, s)
    end

    function Act.charName(key)
        if G.Defs and type(G.Defs.Chars) == "table" and G.Defs.Chars[key] and G.Defs.Chars[key].name then
            return G.Defs.Chars[key].name
        end
        local s = tostring(key or "")
        s = string.gsub(s, "_", " ")
        s = string.gsub(s, "^%l", string.upper)
        return s
    end

    function Act.serverNow(allowDefsCall)
        local okW, nw = pcall(function() return workspace:GetServerTimeNow() end)
        local base = (okW and tonumber(nw) and tonumber(nw) > 1600000000) and tonumber(nw) or os.time()
        if allowDefsCall and G.Defs and type(G.Defs.ServerNow) == "function" then
            local ok, n = pcall(G.Defs.ServerNow)
            if ok and tonumber(n) and tonumber(n) > 1600000000 then
                Rt.ClockOffset = tonumber(n) - base
                return tonumber(n)
            end
        end
        return base + (Rt.ClockOffset or 0)
    end

    function Act.isBannerLive(bn, now)
        if type(bn) ~= "table" or not bn.id then return false end
        if G.Defs and type(G.Defs.BannerLive) == "function" then
            local ok, res = pcall(G.Defs.BannerLive, bn, now)
            if ok then return res == true end
        end
        if bn.forever then return true end
        if bn.runDays then
            local uStart = tonumber(Svc.RS:GetAttribute("UpdateStart"))
            if not uStart then return false end
            return (math.max(uStart, bn.notBefore or 0) <= now) and (now < uStart + bn.runDays * 86400)
        end
        if bn.themed then
            local curId = Svc.RS:GetAttribute("ThemedBanner")
            local ends = tonumber(Svc.RS:GetAttribute("ThemedEnds"))
            if type(curId) == "string" and curId ~= "" and curId ~= bn.id then return false end
            return ends ~= nil and now < ends
        end
        if tonumber(bn.starts) and tonumber(bn.ends) then
            return now >= bn.starts and now < bn.ends
        end
        return false
    end

    function Act.bannerEndsAt(bn)
        if type(bn) ~= "table" then return nil end
        if G.Defs and type(G.Defs.BannerEnds) == "function" then
            local ok, e = pcall(G.Defs.BannerEnds, bn)
            if ok then return tonumber(e) end
        end
        if bn.forever then return nil end
        if bn.runDays then
            local uStart = tonumber(Svc.RS:GetAttribute("UpdateStart"))
            return uStart and (uStart + bn.runDays * 86400) or nil
        end
        if bn.themed then return tonumber(Svc.RS:GetAttribute("ThemedEnds")) end
        return tonumber(bn.ends)
    end

    function Act.getFeaturedMythic(allowBannerUI)
        local key, endsAt = nil, nil
        if allowBannerUI and G.BannerUI and type(G.BannerUI.FeaturedNow) == "function" then
            local ok, k, e = pcall(G.BannerUI.FeaturedNow)
            if ok and type(k) == "string" and k ~= "" then
                key, endsAt = k, tonumber(e)
            end
        end
        if not key then
            local attr = Svc.RS:GetAttribute("FeaturedMythic")
            if type(attr) == "string" and attr ~= "" then key = attr end
            endsAt = endsAt or tonumber(Svc.RS:GetAttribute("FeaturedEnds"))
        end
        if not key and G.Defs and type(G.Defs.FeaturedPool) == "table" and type(G.Defs.FeaturedPool.keys) == "table" then
            key = G.Defs.FeaturedPool.keys[1]
        end
        if not endsAt and G.Defs and type(G.Defs.FeaturedPool) == "table" and tonumber(G.Defs.FeaturedPool.period) then
            local period = G.Defs.FeaturedPool.period
            local n = Act.serverNow(false)
            endsAt = (math.floor(n / period) + 1) * period
        end
        local disp = key and Act.charName(key) or "Featured"
        return key, disp, endsAt
    end

    -- Read-only lookup ONLY for mapping live PlayerGui banner names/IDs when Defs is unavailable
    local TAB_NAME_TO_ID = {
        ["THE GOLDEN AGE"]    = "goldenage",
        ["CLOVER RIVALS"]     = "cloverrivals",
        ["TEMPEST FLAMES"]    = "tempest",
        ["THORNS AND MAGIC"]  = "magus",
        ["THE GREAT TOMB"]    = "greattomb",
        ["ADOLLA BURST"]      = "adolla",
    }
    local TAB_ID_TO_NAME = {}
    for k, v in pairs(TAB_NAME_TO_ID) do TAB_ID_TO_NAME[v] = k end

    local function cleanBannerTabText(rawTxt)
        local s = string.gsub(string.gsub(tostring(rawTxt or ""), "^%s+", ""), "%s+$", "")
        local up = string.upper(s)
        local isExplicit = (string.find(up, "^LIMITED:%s*") ~= nil) or (string.find(up, "^FEATURED:%s*") ~= nil)
        up = string.gsub(up, "^LIMITED:%s*", "")
        up = string.gsub(up, "^FEATURED:%s*", "")
        up = string.gsub(string.gsub(up, "^%s+", ""), "%s+$", "")
        return up, isExplicit
    end

    -- 6-Layer Live Scanner: merges ONLY active banners in the current server + STANDARD!
    function Act.scanLiveBanners()
        local out, meta, seen = {}, {}, {}
        local now = Act.serverNow(true)
        local GOLD_COL = TH.Yellow
        local CYAN_COL = Color3.fromRGB(34, 211, 238)

        local function pushBanner(id, name, tag, endsAt, tagColor, rawTable)
            if type(id) ~= "string" or id == "" or seen[id] then return end
            seen[id] = true
            local rem = (endsAt and endsAt > now) and fmtRemain(endsAt - now) or nil
            local badge = tag or (rem and rem or "LIVE")
            meta[id] = {id = id, name = name or id, ends = endsAt, raw = rawTable, badge = badge, isStd = (id == "__standard__")}
            out[#out + 1] = {name or id, id, badge, tagColor or GOLD_COL}
        end

        -- Layer 1: BannerUI.Live()
        if G.BannerUI and type(G.BannerUI.Live) == "function" then
            local ok, liveArr = pcall(G.BannerUI.Live)
            if ok and type(liveArr) == "table" then
                for _, v in ipairs(liveArr) do
                    if type(v) == "table" and v.id then
                        local ends = Act.bannerEndsAt(v)
                        local rem = (ends and ends > now) and fmtRemain(ends - now) or "LIVE"
                        pushBanner(v.id, v.name or string.upper(v.id), rem, ends, GOLD_COL, v)
                    end
                end
            end
        end

        -- Layer 2: Defs.Banners + Defs.ThemedBanners filtered strictly via BannerLive
        if G.Defs then
            for _, src in ipairs({"Banners", "ThemedBanners"}) do
                local t = G.Defs[src]
                if type(t) == "table" then
                    for _, v in pairs(t) do
                        if type(v) == "table" and v.id and Act.isBannerLive(v, now) then
                            local ends = Act.bannerEndsAt(v)
                            local rem = (ends and ends > now) and fmtRemain(ends - now) or "LIVE"
                            pushBanner(v.id, v.name or string.upper(v.id), rem, ends, GOLD_COL, v)
                        end
                    end
                end
            end
        end

        -- Layer 3: ReplicatedStorage ThemedBanner attribute
        local themedId = Svc.RS:GetAttribute("ThemedBanner")
        local themedEnds = tonumber(Svc.RS:GetAttribute("ThemedEnds")) or 0
        if type(themedId) == "string" and themedId ~= "" and themedEnds > now then
            local bDef = G.Defs and G.Defs.BannerById and G.Defs.BannerById[themedId]
            local nm = (bDef and bDef.name) or TAB_ID_TO_NAME[themedId] or string.upper(themedId)
            pushBanner(themedId, nm, fmtRemain(themedEnds - now), themedEnds, GOLD_COL, bDef)
        end

        -- Layer 4: Live PlayerGui Roll Window Inspector (Banner attributes + UIKit.tabs siblings)
        local pg = LP:FindFirstChild("PlayerGui")
        if pg then
            local rollWin = nil
            for _, d in ipairs(pg:GetDescendants()) do
                if d.Name == "Roll" and d:GetAttribute("Window") == true then
                    rollWin = d
                    break
                end
            end
            if not rollWin then
                for _, d in ipairs(pg:GetDescendants()) do
                    if d.Name == "Roll" and d:IsA("GuiObject") and d:FindFirstChild("LimitedPage", true) then
                        rollWin = d
                        break
                    end
                end
            end
            if not rollWin then rollWin = pg:FindFirstChild("Roll", true) end

            local roots = rollWin and {rollWin} or {pg}

            -- 4A: Check exact BannerUI.BuildPage("Banner" attribute) containers
            for _, root in ipairs(roots) do
                for _, d in ipairs(root:GetDescendants()) do
                    local attrId = nil
                    pcall(function() attrId = d:GetAttribute("Banner") end)
                    if type(attrId) == "string" and attrId ~= "" and not seen[attrId] then
                        local bDef = G.Defs and G.Defs.BannerById and G.Defs.BannerById[attrId]
                        local nm = (bDef and bDef.name) or TAB_ID_TO_NAME[attrId] or string.upper(attrId)
                        local ends = bDef and Act.bannerEndsAt(bDef) or nil
                        local rem = (ends and ends > now) and fmtRemain(ends - now) or nil
                        if not rem then
                            for _, sub in ipairs(d:GetDescendants()) do
                                if sub:IsA("TextLabel") and type(sub.Text) == "string" then
                                    local t = string.upper(sub.Text)
                                    if string.match(t, "^%d+D%s+%d+H") or string.match(t, "^%d+H%s+%d+M") or string.match(t, "^%d+:%d+$") then
                                        rem = sub.Text
                                        break
                                    end
                                end
                            end
                        end
                        pushBanner(attrId, nm, rem or "LIVE", ends, GOLD_COL, bDef)
                    end
                end
            end

            -- 4B: Locate exact UIKit.tabs sibling row beside "STANDARD" (or localized Thai "มาตรฐาน")
            local skipWords = {
                ["STANDARD"] = true, ["มาตรฐาน"] = true,
                ["ALL FIGHTERS"] = true, ["นักสู้ทั้งหมด"] = true, ["ตัวละครทั้งหมด"] = true,
                ["SUMMON FIGHTERS"] = true, ["NEXT UP"] = true, ["SHOW ODDS"] = true, ["HIDE ODDS"] = true, ["AUTO SUMMON"] = true,
            }
            local tabBar = nil
            for _, root in ipairs(roots) do
                for _, obj in ipairs(root:GetDescendants()) do
                    if obj:IsA("TextLabel") and type(obj.Text) == "string" then
                        local cTxt = string.upper(string.gsub(string.gsub(obj.Text, "^%s+", ""), "%s+$", ""))
                        if cTxt == "STANDARD" or cTxt == "มาตรฐาน" then
                            local btn = obj:FindFirstAncestorWhichIsA("GuiButton") or obj.Parent
                            if btn and btn.Parent then
                                tabBar = btn.Parent
                                break
                            end
                        end
                    end
                end
                if tabBar then break end
            end

            local scanRoots = tabBar and {tabBar, rollWin or pg} or roots
            for rIdx, root in ipairs(scanRoots) do
                local strictTab = (tabBar ~= nil and rIdx == 1)
                for _, obj in ipairs(root:GetDescendants()) do
                    if (obj:IsA("TextLabel") or obj:IsA("TextButton")) and type(obj.Text) == "string" and obj.Text ~= "" then
                        local clean, explicit = cleanBannerTabText(obj.Text)
                        if clean ~= "" and not skipWords[clean] and (strictTab or explicit) then
                            local pBtn = obj:FindFirstAncestorWhichIsA("GuiButton") or obj.Parent
                            if not strictTab or (pBtn and pBtn.Parent == tabBar) then
                                local foundId, foundTable, foundName = nil, nil, clean
                                if G.Defs and type(G.Defs.Banners) == "table" then
                                    for _, bn in pairs(G.Defs.Banners) do
                                        if type(bn) == "table" and type(bn.name) == "string" and string.upper(bn.name) == clean then
                                            foundId, foundTable, foundName = bn.id, bn, bn.name
                                            break
                                        end
                                    end
                                end
                                if not foundId and TAB_NAME_TO_ID[clean] then
                                    foundId = TAB_NAME_TO_ID[clean]
                                elseif not foundId and (strictTab or explicit) then
                                    foundId = string.lower(string.gsub(clean, "%W+", ""))
                                end
                                if foundId and not seen[foundId] then
                                    local ends = foundTable and Act.bannerEndsAt(foundTable) or nil
                                    local rem = (ends and ends > now) and fmtRemain(ends - now) or "LIVE"
                                    pushBanner(foundId, foundName, rem, ends, GOLD_COL, foundTable)
                                end
                            end
                        end
                    end
                end
            end
        end

        -- Layer 5: Always append STANDARD (with live Featured Mythic rotation)
        local fKey, fName, fEnds = Act.getFeaturedMythic(true)
        local fRem = (fEnds and fEnds > now) and fmtRemain(fEnds - now) or "20m"
        local stdLabel = fKey and ("STANDARD • " .. tostring(fName)) or "STANDARD"
        meta["__standard__"] = {id = "__standard__", name = stdLabel, shortName = "STANDARD", ends = fEnds, badge = fRem, featuredKey = fKey, featuredName = fName, isStd = true}
        out[#out + 1] = {stdLabel, "__standard__", fRem, CYAN_COL}

        local sigParts = {}
        for _, item in ipairs(out) do sigParts[#sigParts + 1] = item[2] .. ":" .. item[1] end
        local newSig = table.concat(sigParts, "|")
        local sigChanged = (newSig ~= Rt.BannerSig)

        Rt.LiveBanners = out
        Rt.BannerMeta = meta
        Rt.BannerSig = newSig
        Rt.LastBannerScan = os.clock()

        local switched = false
        if not meta[Cfg.Banner] then
            local prev = Cfg.Banner
            Cfg.Banner = (out[1] and out[1][2]) or "__standard__"
            switched = (prev ~= Cfg.Banner)
            markDirty()
        end

        return out, (switched or sigChanged)
    end

    function Act.refreshBanners(manual)
        harvestGame({gc = false, req = false})
        if manual and (not G.Defs or not G.BannerUI) then
            task.spawn(function()
                harvestGame({gc = true, req = true})
                if Env.Alive then
                    Act.scanLiveBanners()
                    runRefreshers()
                    if type(UI.SyncLiveNow) == "function" then pcall(UI.SyncLiveNow) end
                end
            end)
        end
        local list, changed = Act.scanLiveBanners()
        runRefreshers()
        if type(UI.SyncLiveNow) == "function" then pcall(UI.SyncLiveNow) end
        if manual then
            local names = {}
            for _, item in ipairs(list) do
                names[#names + 1] = item[1]
            end
            local summary = table.concat(names, ", ")
            if UI.RefreshBannerBtn and UI.RefreshBannerBtn.Parent then
                local b = UI.RefreshBannerBtn
                b.Text = tx(L("Found " .. #list .. ": " .. summary, "พบ " .. #list .. " ตู้: " .. summary))
                task.delay(2.2, function()
                    if b.Parent then b.Text = tx(L("Refresh Live Banners", "รีเฟรชตู้ที่มีอยู่ตอนนี้")) end
                end)
            end
            local toastBody = tx(L("Active (" .. #list .. "): ", "เปิดอยู่ตอนนี้ (" .. #list .. " ตู้): ")) .. summary .. (changed and tx(L(" • Updated", " • อัปเดตแล้ว")) or "")
            notify(L("Banners Synced", "รีเฟรชตู้สำเร็จ"), toastBody, "ok")
        end
        return list
    end

    function Act.teamPower(d)
        d = d or data()
        if d and G.Meta and type(G.Meta.TeamPower) == "function" then
            local ok, v = pcall(G.Meta.TeamPower, d)
            if ok then return tonumber(v) or 0 end
        end
        return 0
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
        if os.clock() - Rt.LastBannerScan > 12 then Act.scanLiveBanners() end
        local isStd = (Cfg.Banner == "__standard__" or Cfg.Banner == "standard" or Cfg.Banner == "")
        if not isStd and not Rt.BannerMeta[Cfg.Banner] then
            Act.scanLiveBanners()
            runRefreshers()
            isStd = (Cfg.Banner == "__standard__" or Cfg.Banner == "standard" or Cfg.Banner == "")
        end
        if not isStd then
            local bDef = Rt.BannerMeta[Cfg.Banner] and Rt.BannerMeta[Cfg.Banner].raw
            if bDef and not Act.isBannerLive(bDef, Act.serverNow()) then
                Act.refreshBanners(false)
                return false, tx(L("Banner ended - refreshed live banners", "ตู้หมดเวลาแล้ว - รีเฟรชตู้ใหม่ให้แล้ว"))
            end
        end
        local n = free and ((G.Defs and tonumber(G.Defs.FreePulls)) or 10) or Cfg.RollN
        local bannerArg = nil
        if not isStd then bannerArg = Cfg.Banner end
        local featuredArg = nil
        if isStd then featuredArg = select(1, Act.getFeaturedMythic()) end
        local freeArg = nil
        if free then freeArg = "free" end
        local tierArg = nil
        if not free then tierArg = Cfg.Tier end
        local ok, res = invoke("Roll", n, bannerArg, freeArg, featuredArg, tierArg)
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
                if rank >= 4 then Rt.BestHit = (def and def.name) or Act.charName(p.key) end
                if not free and Cfg.StopRar > 0 and rank >= Cfg.StopRar then
                    Cfg.AutoRoll = false
                    runRefreshers()
                    notify(L("JACKPOT", "แจ็กพอต"), L("Got " .. Act.charName(p.key) .. " - auto summon stopped", "ได้ " .. Act.charName(p.key) .. " - หยุดสุ่มอัตโนมัติ"), "ok")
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
    function Opt.banner(forceRescan)
        if not forceRescan and type(Rt.LiveBanners) == "table" and #Rt.LiveBanners > 0 then
            return Rt.LiveBanners
        end
        return Act.scanLiveBanners()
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
    -- 9.5 GAMEPASS UNLOCKER ENGINE
    -- Ported 1:1 from unlock.lua. Same technique, same hooks, same crest queue.
    -- Only the plumbing changed: options table -> Cfg, menu -> page "gamepass".
    -------------------------------------------------------------------------
    local Pass = {
        Ready = false, Active = false, Patched = false, Status = "idle",
        Net = nil, Defs = nil, Crests = nil, UI = nil, Clock = nil,
        ShopUI = nil, CrestsUI = nil, MoreUI = nil,
        Catalog = nil, LastProfile = nil, Unlocked = 0,
        UpdatingSpeed = false, CrestBusy = false, VipTag = nil,
        Base = {}, Wrap = {}, Cache = {},
    }
    PassApi = Pass
    GENV.gamepassUnlocker = Pass

    local PassKey = {
        vip = "PassVip", speed = "PassSpeed", bag = "PassBag", petbag = "PassPetBag",
        autoskip = "PassAutoSkip", drops = "PassDrops", instantcrest = "PassInstantCrest",
    }
    local PassOrder = {"vip", "speed", "bag", "petbag", "autoskip", "drops", "instantcrest"}
    local PassLabel = {
        vip         = L("VIP Pass", "พาส VIP"),
        speed       = L("Max Speed Pass", "พาสความเร็วสูงสุด"),
        bag         = L("Extra Bag Pass", "พาสกระเป๋าเพิ่ม"),
        petbag      = L("Pet Bag Pass", "พาสกระเป๋าสัตว์เลี้ยง"),
        autoskip    = L("Auto Skip Pass", "พาสข้ามอัตโนมัติ"),
        drops       = L("Double Drops Pass", "พาสดรอปคูณสอง"),
        instantcrest = L("Instant Crest Pass", "พาสเครสต์ทันที"),
    }
    local PassFallback = {
        {key = "vip", id = 2075926651}, {key = "speed", id = 2075380687}, {key = "bag", id = 2075980738},
        {key = "petbag", id = 2075542770}, {key = "autoskip", id = 2074504677}, {key = "drops", id = 2094393419},
        {key = "instantcrest", id = 2100116130},
    }

    local function passOn(passKey)
        if not Pass.Active or type(passKey) ~= "string" then return false end
        if Cfg.PassAll then return true end
        local ck = PassKey[passKey]
        return ck ~= nil and Cfg[ck] == true
    end

    -- Original identity dance: client modules are only happy on identity 2.
    local function runAsClient(cb, ...)
        if type(cb) ~= "function" then return false, "invalid callback" end
        local hasGet = type(getthreadidentity) == "function"
        local hasSet = type(setthreadidentity) == "function"
        local prev = hasGet and select(2, pcall(getthreadidentity)) or 8
        if type(prev) ~= "number" then prev = 8 end
        if hasSet and prev ~= 2 then pcall(setthreadidentity, 2) end
        local ok, a, b, c = pcall(cb, ...)
        if hasSet and prev ~= 2 then pcall(setthreadidentity, prev) end
        return ok, a, b, c
    end

    local function passProfile()
        if Pass.UI and type(Pass.UI.data) == "function" then
            local ok, p = pcall(Pass.UI.data)
            if ok and type(p) == "table" then return p end
        end
        return data()
    end

    local function passResolve()
        if Pass.Ready then return true end
        local rs = Svc.RS
        local shared = rs:FindFirstChild("Shared")
        local client = rs:FindFirstChild("Client")
        if not shared then pcall(function() shared = rs:WaitForChild("Shared", 10) end) end
        if not client then pcall(function() client = rs:WaitForChild("Client", 10) end) end
        if not (shared and client) then Pass.Status = "Shared / Client folder not found" return false end

        Pass.Net = req(shared, "Net")
        Pass.Defs = req(shared, "Defs")
        Pass.Crests = req(shared, "Crests")
        Pass.UI = req(client, "UI")
        Pass.Clock = req(client, "Clock")
        Pass.ShopUI = req(client, "ShopUI")
        Pass.CrestsUI = req(client, "CrestsUI")
        Pass.MoreUI = req(client, "MoreUI")

        if not (Pass.Net and Pass.Defs and Pass.UI and Pass.Clock) then
            Pass.Status = "game modules not ready"
            return false
        end

        Pass.Catalog = (type(Pass.Defs.GamePasses) == "table" and #Pass.Defs.GamePasses > 0) and Pass.Defs.GamePasses or PassFallback
        if Pass.VipTag == nil then
            local ok, v = pcall(function() return LP:GetAttribute("VIP") end)
            Pass.VipTag = (ok and v == true)
        end
        Pass.Status = "linked"
        Pass.Ready = true
        return true
    end

    local function passRemote(name, ...)
        if Pass.Net and type(Pass.Net.Func) == "function" then
            local ok, res = pcall(function(...) return Pass.Net.Func(name):InvokeServer(...) end, ...)
            return ok, res
        end
        return invoke(name, ...)
    end

    local function isPlayerProfile(profile)
        if type(profile) ~= "table" then return false end
        if profile == Pass.LastProfile then return true end
        local cur = passProfile()
        if cur and profile == cur then return true end
        return rawget(profile, "passes") ~= nil and rawget(profile, "gems") ~= nil
    end

    local function syncPassProfile(profile)
        if type(profile) ~= "table" then return 0 end
        local cache = Pass.Cache

        if cache.ownedPasses == nil or profile ~= Pass.LastProfile then
            cache.ownedPasses = type(profile.passOwn) == "table" and table.clone(profile.passOwn) or {}
            cache.passIds = type(profile.passes) == "table" and table.clone(profile.passes) or {}
            Pass.LastProfile = profile
        end

        local ownedMap = cache.ownedPasses or {}
        local passList = cache.passIds or {}

        if type(profile.passOwn) ~= "table" then profile.passOwn = {} end
        for key, owned in pairs(ownedMap) do profile.passOwn[key] = owned end

        local rebuiltIds, seenIds = {}, {}
        for _, rawId in ipairs(passList) do
            local numericId = tonumber(rawId)
            if numericId and not seenIds[numericId] then
                seenIds[numericId] = true
                table.insert(rebuiltIds, numericId)
            end
        end

        local unlockedCount = 0
        for _, entry in ipairs(Pass.Catalog or {}) do
            local enabled = passOn(entry.key)
            if enabled then
                profile.passOwn[entry.key] = true
                if entry.id and entry.id ~= 0 and not seenIds[entry.id] then
                    seenIds[entry.id] = true
                    table.insert(rebuiltIds, entry.id)
                end
            end
            if enabled or ownedMap[entry.key] == true then unlockedCount += 1 end
        end
        profile.passes = rebuiltIds

        if passOn("autoskip") and Cfg.PassSkipSummon then
            profile.opts = type(profile.opts) == "table" and profile.opts or {}
            profile.opts.skipSummon = true
            profile.opts.hideSummon = true
        end
        if passOn("speed") and Cfg.PassMaxSpeed then
            profile.speed = Pass.Defs.Speeds or 3
        end

        pcall(function() LP:SetAttribute("VIP", passOn("vip") or (Pass.VipTag == true)) end)
        return unlockedCount
    end

    local function passToast(msg)
        if Pass.UI and type(Pass.UI.toast) == "function" then pcall(runAsClient, Pass.UI.toast, msg) end
        pcall(notify, L("Gamepass", "เกมพาส"), msg, "warn")
    end

    local function passCrestQueue(fighterKey, totalRolls, targetRarity)
        if Pass.CrestBusy then return end
        Pass.CrestBusy = true

        task.spawn(function()
            local profile = passProfile()
            if type(profile) ~= "table" then Pass.CrestBusy = false return end

            if profile.crestPending then
                Pass.CrestBusy = false
                passToast("RESOLVE PENDING CREST FIRST")
                if Pass.CrestsUI and Pass.CrestsUI.WatchPending then runAsClient(Pass.CrestsUI.WatchPending) end
                return
            end

            local bulkOk, bulkResult = passRemote("Crest", "bulk", {fighterKey, totalRolls})
            if bulkOk and type(bulkResult) == "table" and bulkResult.ok then
                Pass.CrestBusy = false
                if Pass.Base.onData then runAsClient(Pass.Base.onData, profile) end
                return
            end

            for _ = 1, totalRolls do
                if not Pass.Active then break end
                local rollOk, response = passRemote("Crest", "auto", {fighterKey, targetRarity})
                if not rollOk or type(response) ~= "table" or not response.ok then break end
                local result = response.res
                if type(result) == "table" then
                    if result.hit then
                        if result.pending and not (type(profile.crests) == "table" and profile.crests[fighterKey]) then
                            passRemote("Crest", "replace")
                        end
                        break
                    end
                    if result.out then break end
                end
                task.wait(0.03)
            end

            Pass.CrestBusy = false
            local freshProfile = passProfile()
            if type(freshProfile) == "table" and Pass.Base.onData then
                local offlineReward = freshProfile.offline
                freshProfile.offline = nil
                runAsClient(Pass.Base.onData, freshProfile)
                freshProfile.offline = offlineReward
            end
        end)
    end

    -- Installs the four hooks. Base funcs are re-captured every time, so the hub's
    -- own Overdrive clock patch can never fight with the unlocker's speed patch.
    local function passInstall()
        if not Pass.Ready then return end
        local B, W = Pass.Base, Pass.Wrap
        local Defs, UI_, Clock_, CrestsUI_ = Pass.Defs, Pass.UI, Pass.Clock, Pass.CrestsUI

        if Clock_ and type(Clock_.set) == "function" and Clock_.set ~= W.set then
            B.set = Clock_.set
            W.set = function(v, ...)
                if Pass.Active and not Pass.UpdatingSpeed and passOn("speed") and Cfg.PassMaxSpeed then
                    v = Pass.Defs.Speeds or 3
                end
                return B.set(v, ...)
            end
            Clock_.set = W.set
        end

        if UI_ and type(UI_.ShowSpeed) == "function" and UI_.ShowSpeed ~= W.showSpeed then
            B.showSpeed = UI_.ShowSpeed
            W.showSpeed = function(v, ...)
                if Pass.Active and not Pass.UpdatingSpeed and passOn("speed") and Cfg.PassMaxSpeed then
                    v = Pass.Defs.Speeds or 3
                end
                return B.showSpeed(v, ...)
            end
            UI_.ShowSpeed = W.showSpeed
        end

        if Defs and type(Defs.HasPass) == "function" and Defs.HasPass ~= W.hasPass then
            B.hasPass = Defs.HasPass
            W.hasPass = function(profile, passKey)
                if passOn(passKey) and isPlayerProfile(profile) then return true end
                return B.hasPass(profile, passKey)
            end
            Defs.HasPass = W.hasPass
        end

        if UI_ and type(UI_.OnData) == "function" and UI_.OnData ~= W.onData then
            B.onData = UI_.OnData
            W.onData = function(profile, ...)
                if Pass.Active and type(profile) == "table" then syncPassProfile(profile) end
                local ok, a, b = runAsClient(B.onData, profile, ...)
                if not ok then warn("[NF APL Pass] UI.OnData: " .. tostring(a)) end
                if Pass.Active and passOn("speed") and Cfg.PassMaxSpeed then
                    Pass.UpdatingSpeed = true
                    if B.set then runAsClient(B.set, Pass.Defs.Speeds or 3) end
                    if B.showSpeed then runAsClient(B.showSpeed, Pass.Defs.Speeds or 3) end
                    Pass.UpdatingSpeed = false
                end
                return a, b
            end
            UI_.OnData = W.onData
        end

        if CrestsUI_ and type(CrestsUI_.Instant) == "function" and CrestsUI_.Instant ~= W.instant then
            B.instant = CrestsUI_.Instant
            W.instant = function(fighterKey, rollAmount)
                local realOwned = Pass.Cache.ownedPasses or {}
                if not Pass.Active or realOwned.instantcrest == true or not passOn("instantcrest") then
                    return B.instant(fighterKey, rollAmount)
                end
                local bulkMax = tonumber(Pass.Crests and Pass.Crests.BulkMax) or 10000
                local count = math.clamp(math.floor(tonumber(rollAmount) or 0), 1, bulkMax)
                local profile = passProfile()
                local tokenCount = (type(profile) == "table" and tonumber(profile.crestTokens)) or 0
                local tokenCost = count * (tonumber(Pass.Crests and Pass.Crests.RollCost) or 1)
                if tokenCount < tokenCost then
                    passToast("NOT ENOUGH CREST TOKENS")
                    return
                end
                passCrestQueue(fighterKey, count, tonumber(Cfg.PassCrestRarity) or 3)
            end
            CrestsUI_.Instant = W.instant
        end

        Pass.Patched = true
    end

    local function passRefreshUi()
        local profile = passProfile()
        if type(profile) ~= "table" then return end
        Pass.Unlocked = syncPassProfile(profile)
        local offlineReward = profile.offline
        profile.offline = nil
        if Pass.Base.onData then runAsClient(Pass.Base.onData, profile) end
        profile.offline = offlineReward
        if Pass.ShopUI and Pass.ShopUI.Refresh then runAsClient(Pass.ShopUI.Refresh) end
        if Pass.UI and Pass.UI.RefreshAutoSkip then runAsClient(Pass.UI.RefreshAutoSkip) end
        if Pass.CrestsUI and Pass.CrestsUI.OnData then runAsClient(Pass.CrestsUI.OnData, profile) end
        if Pass.MoreUI and Pass.MoreUI.OnData then runAsClient(Pass.MoreUI.OnData, profile) end
    end

    local function passRestore()
        local profile = passProfile()
        if type(profile) ~= "table" then return end
        if type(Pass.Cache.ownedPasses) == "table" then profile.passOwn = table.clone(Pass.Cache.ownedPasses) end
        if type(Pass.Cache.passIds) == "table" then profile.passes = table.clone(Pass.Cache.passIds) end
        local offlineReward = profile.offline
        profile.offline = nil
        if Pass.Base.onData then runAsClient(Pass.Base.onData, profile) end
        profile.offline = offlineReward
        pcall(function() LP:SetAttribute("VIP", Pass.VipTag == true) end)
    end

    function Pass.sync()
        if not passResolve() then
            pcall(notify, L("Gamepass", "เกมพาส"), Pass.Status, "err")
            return false
        end
        local any = Cfg.PassAll == true
        if not any then
            for _, k in ipairs(PassOrder) do
                if Cfg[PassKey[k]] == true then any = true break end
            end
        end
        local wasActive = Pass.Active
        Pass.Active = any
        passInstall()
        if any then
            passRefreshUi()
            if not wasActive and Cfg.PassBanner and Pass.UI and Pass.UI.PassBought then
                runAsClient(Pass.UI.PassBought, {key = "all", name = "ALL GAMEPASSES"})
            end
        else
            passRestore()
        end
        return true
    end
    Pass.apply = Pass.sync

    function Pass.reassert()
        if Pass.Active and Pass.Ready then passInstall() end
    end

    function Pass.disable()
        Pass.Active = false
        Pass.CrestBusy = false
        if Pass.Ready then
            local B, W = Pass.Base, Pass.Wrap
            if Pass.Clock and W.set and Pass.Clock.set == W.set then Pass.Clock.set = B.set end
            if Pass.UI and W.showSpeed and Pass.UI.ShowSpeed == W.showSpeed then Pass.UI.ShowSpeed = B.showSpeed end
            if Pass.Defs and W.hasPass and Pass.Defs.HasPass == W.hasPass then Pass.Defs.HasPass = B.hasPass end
            if Pass.UI and W.onData and Pass.UI.OnData == W.onData then Pass.UI.OnData = B.onData end
            if Pass.CrestsUI and W.instant and Pass.CrestsUI.Instant == W.instant then Pass.CrestsUI.Instant = B.instant end
            passRestore()
        end
        Pass.Patched = false
        Pass.Status = "disabled"
    end
    Pass.reset = Pass.disable

    function Pass.info()
        return {
            ready = Pass.Ready, active = Pass.Active, patched = Pass.Patched,
            unlocked = Pass.Unlocked, status = Pass.Status,
            catalog = Pass.Catalog and #Pass.Catalog or 0,
        }
    end

    -------------------------------------------------------------------------
    -- 10. MODULAR PAGE BUILDERS (CELESTIAL HERO + LIVE BANNER DECK)
    -------------------------------------------------------------------------
    local function safePage(name, fn)
        local ok, err = pcall(fn)
        if not ok then
            warn("[NF APL Page " .. name .. "] " .. tostring(err))
            notify("Page Error (" .. name .. ")", tostring(err), "err")
        end
    end

    safePage("Dashboard", function()
        local P = newPage("overview", "overview", L("Dashboard", "แดชบอร์ด"))
        local hero = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.03, Size = UDim2.new(1, 0, 0, 114), ClipsDescendants = true, ZIndex = 15}, P.full)
        corner(hero, 16)
        new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(24, 28, 48), Color3.fromRGB(13, 16, 28))}, hero)
        bindA(stroke(hero, TH.Accent, 1.35, 0.32), "Color")
        local topLine = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, 2), ZIndex = 17}, hero)
        bindA(new("UIGradient", {}, topLine), "Color", "prism")
        local hg = new("Frame", {BackgroundTransparency = 0.76, Size = UDim2.fromScale(1, 1), ZIndex = 15}, hero)
        corner(hg, 15)
        bindA(hg, "BackgroundColor3")
        new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.06), NumberSequenceKeypoint.new(1, 1)})}, hg)
        local hBeam = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.88, Size = UDim2.fromOffset(170, 210), Position = UDim2.new(-0.25, 0, -0.5, 0), Rotation = 22, Visible = Cfg.GlowFX, ZIndex = 15}, hero)
        new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1)})}, hBeam)
        UI.Shimmers[#UI.Shimmers + 1] = hBeam

        local big = new("ImageLabel", {Image = UI.Avatar, BackgroundColor3 = TH.Row, Size = UDim2.fromOffset(72, 72), Position = UDim2.fromOffset(20, 20), ZIndex = 16}, hero)
        corner(big, 36)
        bindA(stroke(big, Color3.new(1, 1, 1), 2.2, 0.08), "Color", "prism")
        Txt(hero, L("Welcome back, " .. LP.DisplayName, "ยินดีต้อนรับกลับ, " .. LP.DisplayName), 20, TH.WBold, TH.Text, {Position = UDim2.fromOffset(106, 24), Size = UDim2.new(1, -124, 0, 28), ZIndex = 16})
        local sub = Txt(hero, "", 13, TH.WMed, TH.Sub, {Position = UDim2.fromOffset(106, 56), Size = UDim2.new(1, -124, 0, 20), ZIndex = 16})
        UI.Live[#UI.Live + 1] = function()
            local mode = Rt.InMode and tx(Sched.Name[Rt.InMode]) or tx(L("Infinite Waves", "เวฟไม่สิ้นสุด"))
            sub.Text = "@" .. LP.Name .. "   •   " .. tx(L("Mode: ", "โหมด: ")) .. mode .. "   •   " .. Rt.Hook
        end

        local grid = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 184), ZIndex = 15}, P.full)
        new("UIGridLayout", {CellSize = UDim2.new(1 / 3, -8, 0, 86), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder}, grid)
        W.Tile(grid, L("GEMS", "เพชร"), "gems", function() local d = data() if d then return fmt(d.gems) end local g = readGuiGems() return g or "--" end)
        W.Tile(grid, L("PAID GEMS", "เพชรพิเศษ"), "paid", function() local d = data() if d then return fmt(d.paidGems or 0) end local _, p = readGuiGems() return p or "--" end)
        W.Tile(grid, L("TEAM POWER", "พลังทีม"), "power", function() local d = data() return d and fmt(Act.teamPower(d)) or "--" end)
        W.Tile(grid, L("BEST WAVE", "เวฟสูงสุด"), "wave", function() local d = data() return d and tostring(d.best or 0) or "--" end)
        W.Tile(grid, L("CURRENT WAVE", "เวฟปัจจุบัน"), "target", function() return Rt.Wave > 0 and tostring(Rt.Wave) or "--" end)
        W.Tile(grid, L("CLIENT CLOCK", "ความเร็วไคลเอนต์"), "clock", function() return Cfg.Overdrive and (tostring(Cfg.OverMult) .. "x") or "1x" end)

        local qa = W.Card(P.c1, L("QUICK ACTIONS", "ทางลัด"))
        W.Button(qa, P, L("Max Everything Now", "อัปทุกอย่างให้สุดตอนนี้"), Act.maxAll, "primary")
        W.Button(qa, P, L("Equip Strongest Team", "จัดทีมแรงสุด"), Act.equipBestTeam)
        W.Button(qa, P, L("Claim All Rewards + Guild", "รับรางวัลทั้งหมด + กิลด์"), function() Act.claimAll(false) Act.guildDaily(false) end)
        W.Button(qa, P, L("Stop All Automation", "หยุดออโต้ทั้งหมด"), Act.stopAll, "danger")

        local st = W.Card(P.c2, L("LIVE STATUS", "สถานะสด"))
        W.Info(st, P, L("Game link", "การเชื่อมต่อเกม"), function() return Rt.Hook end)
        W.Info(st, P, L("Active mode", "โหมดที่รันอยู่"), function() return Rt.InMode and Sched.Name[Rt.InMode] or L("Infinite", "เวฟไม่สิ้นสุด") end)
        W.Info(st, P, L("Live banners", "ตู้กาชาที่เปิดตอนนี้"), function() return tostring(#Rt.LiveBanners) .. " • " .. tostring(Rt.BannerMeta[Cfg.Banner] and Rt.BannerMeta[Cfg.Banner].name or Cfg.Banner) end)
        W.Info(st, P, L("Session pulls", "สุ่มรอบนี้"), function() return tostring(Rt.Pulls) end)
        W.Info(st, P, L("Session time", "เวลาเล่นรอบนี้"), function()
            local s = math.floor(os.clock() - Rt.Start)
            return string.format("%02d:%02d:%02d", math.floor(s / 3600), math.floor((s % 3600) / 60), s % 60)
        end)
    end)

    section(L("GAME MODES", "โหมดเกม"))

    safePage("Battle", function()
        local P = newPage("battle", "battle", L("Battle", "ต่อสู้"), L("Mode priority scheduler, client overdrive & target automation.", "จัดลำดับคิวโหมดเกม เร่งความเร็วไคลเอนต์ และออโต้การต่อสู้"), function() return Cfg.Overdrive and ("Clock x" .. Cfg.OverMult) or "Clock 1x" end)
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
                local row = new("Frame", {BackgroundColor3 = TH.Row, Size = UDim2.new(1, 0, 0, 38), ZIndex = 16}, list)
                corner(row, 9)
                Txt(row, "::", 13, TH.WBold, TH.Dim, {Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(16, 38), ZIndex = 17})
                Txt(row, tostring(i), 13, TH.WSemi, TH.Sub, {Position = UDim2.fromOffset(30, 0), Size = UDim2.fromOffset(18, 38), ZIndex = 17})
                Txt(row, tx(Sched.Name[m]), 14, TH.WMed, Cfg.PrioOn[m] and TH.Text or TH.Dim, {Position = UDim2.fromOffset(52, 0), Size = UDim2.new(1, -158, 1, 0), ZIndex = 17})
                local chk = new("TextButton", {
                    Text = Cfg.PrioOn[m] and "✓" or "", AutoButtonColor = false, FontFace = F(TH.WBold), TextSize = 12, TextColor3 = Color3.new(1, 1, 1),
                    BackgroundColor3 = Cfg.PrioOn[m] and TH.Accent or TH.Off, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -70, 0.5, 0), Size = UDim2.fromOffset(20, 20), ZIndex = 17,
                }, row)
                corner(chk, 6)
                local up = new("TextButton", {Text = "^", AutoButtonColor = false, BackgroundColor3 = TH.Panel, BackgroundTransparency = 0.2, FontFace = F(TH.WBold), TextSize = 12, TextColor3 = i > 1 and TH.Text or TH.Dim, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -38, 0.5, 0), Size = UDim2.fromOffset(24, 24), ZIndex = 17}, row)
                corner(up, 6)
                local dn = new("TextButton", {Text = "v", AutoButtonColor = false, BackgroundColor3 = TH.Panel, BackgroundTransparency = 0.2, FontFace = F(TH.WBold), TextSize = 12, TextColor3 = i < #Cfg.Priority and TH.Text or TH.Dim, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0), Size = UDim2.fromOffset(24, 24), ZIndex = 17}, row)
                corner(dn, 6)
                onTap(chk, function() Cfg.PrioOn[m] = not Cfg.PrioOn[m] markDirty() renderPrio() end)
                onTap(up, function() if i > 1 then Cfg.Priority[i], Cfg.Priority[i - 1] = Cfg.Priority[i - 1], Cfg.Priority[i] markDirty() renderPrio() end end)
                onTap(dn, function() if i < #Cfg.Priority then Cfg.Priority[i], Cfg.Priority[i + 1] = Cfg.Priority[i + 1], Cfg.Priority[i] markDirty() renderPrio() end end)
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
        local P = newPage("story", "story", L("Story", "สตอรี่"), L("Automated chapter progression, difficulty lock & next-stage farm.", "ฟาร์มด่านสตอรี่อัตโนมัติ เลือกระดับความยาก และลงด่านถัดไปเอง"), function() return "Ch " .. Cfg.StoryCh end)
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
        local P = newPage("raid", "raid", L("Raid & Rush", "เรด & รัช"), L("Auto Raid lobbies, Guild Boss, Boss Rush & Elemental Rush.", "สร้าง/เริ่มห้องเรดอัตโนมัติ บอสกิลด์ บอสรัช และรัชธาตุครบชุด"))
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
        local P = newPage("dungeon", "dungeon", L("Dungeon & Arena", "ดันเจี้ยน & อารีน่า"), L("Frame-perfect dungeon timing, AFK dungeon bot & weakest arena sniper.", "กดจังหวะดันเจี้ยนเพอร์เฟกต์ บอท AFK และสไนเปอร์อารีน่า"))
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
        local P = newPage("summon", "summon", L("Summon", "สุ่มกาชา"), L("Live server banners selector & Standard rotation tracking.", "ดึงเฉพาะตู้ที่มีอยู่จริงในเกมตอนนี้ เลือกจากเมนูหรือกดรีเฟรชได้ตลอด"), function() return tostring(#Rt.LiveBanners) .. " " .. tx(L("Banners", "ตู้")) end)

        local bn = W.Card(P.c1, L("LIVE BANNER PICKER", "เลือกตู้กาชาปัจจุบัน"))
        W.Dropdown(bn, P, L("Active Banner", "ตู้ที่เปิดอยู่ตอนนี้"), "Banner", Opt.banner, function(_, lab)
            runRefreshers()
            if type(UI.SyncLiveNow) == "function" then pcall(UI.SyncLiveNow) end
            notify(L("Banner Selected", "เลือกตู้กาชาแล้ว"), tx(L("Pulling from: ", "ตั้งตู้สำหรับสุ่มเป็น: ")) .. tostring(lab or Cfg.Banner), "ok")
        end, 236)

        -- Direct 1-Click Live Banner Quick-Switch Strip (populated dynamically from live server only)
        local pillWrap = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 42), ZIndex = 16}, bn)
        pad(pillWrap, 2, 4, 8, 8)
        local pillBar = new("Frame", {BackgroundColor3 = TH.Row, BackgroundTransparency = 0.15, Size = UDim2.fromScale(1, 1), ZIndex = 16}, pillWrap)
        corner(pillBar, 10)
        stroke(pillBar, TH.Stroke, 1.1, 0.22)
        pad(pillBar, 3, 3, 3, 3)
        hlist(pillBar, 4)

        local pillConns = {}
        local function rebuildBannerPills()
            if not pillBar or not pillBar.Parent then return end
            for _, c in ipairs(pillConns) do pcall(function() c:Disconnect() end) end
            table.clear(pillConns)
            for _, c in ipairs(pillBar:GetChildren()) do
                if c:IsA("GuiObject") then c:Destroy() end
            end
            local list = (type(Rt.LiveBanners) == "table" and #Rt.LiveBanners > 0) and Rt.LiveBanners or Act.scanLiveBanners()
            local cnt = math.max(1, #list)
            for _, item in ipairs(list) do
                local bName, bId, bCol = item[1], item[2], item[4] or TH.Accent
                local shortLbl = (bId == "__standard__") and "STANDARD" or tostring(bName)
                local on = (Cfg.Banner == bId)
                local pb = new("TextButton", {
                    AutoButtonColor = false, Text = "", BackgroundTransparency = 1, Active = true,
                    Size = UDim2.new(1 / cnt, -(4 * (cnt - 1)) / cnt, 1, 0), ZIndex = 17,
                }, pillBar)
                corner(pb, 7)
                local pFill = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 1), Visible = on, ZIndex = 17}, pb)
                corner(pFill, 7)
                new("UIGradient", {Rotation = 15, Color = ColorSequence.new(TH.Accent, TH.Secondary)}, pFill)
                if on then stroke(pb, Color3.new(1, 1, 1), 1, 0.45) end
                local pDot = new("Frame", {
                    BackgroundColor3 = on and Color3.new(1, 1, 1) or bCol, Active = false,
                    AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0), Size = UDim2.fromOffset(7, 7), ZIndex = 18,
                }, pb)
                corner(pDot, 4)
                Txt(pb, shortLbl, 12, TH.WBold, on and Color3.new(1, 1, 1) or TH.Sub, {
                    Active = false, Position = UDim2.fromOffset(21, 0), Size = UDim2.new(1, -26, 1, 0), TextXAlignment = TH.XL, ZIndex = 18,
                })
                local busy = false
                pillConns[#pillConns + 1] = pb.MouseButton1Click:Connect(function()
                    if busy then return end
                    busy = true
                    Cfg.Banner = bId
                    markDirty()
                    runRefreshers()
                    if type(UI.SyncLiveNow) == "function" then pcall(UI.SyncLiveNow) end
                    notify(L("Banner Selected", "เลือกตู้กาชาแล้ว"), tx(L("Pulling from: ", "ตั้งตู้สำหรับสุ่มเป็น: ")) .. tostring(bName), "ok")
                    busy = false
                end)
            end
        end
        UI.RebuildBannerPills = rebuildBannerPills
        UI.Refreshers[#UI.Refreshers + 1] = rebuildBannerPills
        rebuildBannerPills()

        local _, refBtn = W.Button(bn, P, L("Refresh Live Banners", "รีเฟรชตู้ที่มีอยู่ตอนนี้"), function()
            Act.refreshBanners(true)
        end)
        UI.RefreshBannerBtn = refBtn
        W.Segmented(bn, P, L("Tier", "ระดับ"), "Tier", {{L("Normal", "ปกติ"), "normal"}, {L("Gold", "ทอง"), "gold"}, {L("Diamond", "เพชร"), "diamond"}}, nil, 174)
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

        local ss = W.Card(P.c2, L("LIVE BANNER & SESSION", "สถานะตู้สด & สถิติ"))
        W.Info(ss, P, L("Selected banner", "ตู้ที่เลือก"), function()
            local m = Rt.BannerMeta[Cfg.Banner]
            return m and m.name or tostring(Cfg.Banner)
        end)
        W.Info(ss, P, L("Banner ends / rotation", "หมดเขต / รีเฟรช"), function()
            local m = Rt.BannerMeta[Cfg.Banner]
            local now = Act.serverNow(false)
            if m and m.ends and m.ends > now then return fmtRemain(m.ends - now) end
            return (Cfg.Banner == "__standard__") and "20m Rotation" or "LIVE"
        end)
        W.Info(ss, P, L("Standard featured", "มิธิกตู้ Standard"), function()
            local _, nm, ends = Act.getFeaturedMythic(false)
            local now = Act.serverNow(false)
            return tostring(nm) .. ((ends and ends > now) and (" (" .. fmtRemain(ends - now) .. ")") or "")
        end)
        W.Info(ss, P, L("Live banners count", "จำนวนตู้ที่เปิดตอนนี้"), function() return tostring(#Rt.LiveBanners) end)
        W.Info(ss, P, L("Pulls this session", "จำนวนสุ่มรอบนี้"), function() return tostring(Rt.Pulls) end)
        W.Info(ss, P, L("Best hit (Mythic+)", "ตัวดีสุด (มิธิก+)"), function() return Rt.BestHit end)
        W.Info(ss, P, L("Gems", "เพชร"), function() local d = data() return d and fmt(d.gems) or (readGuiGems() or "--") end)
        W.Hint(ss, L("Press Refresh anytime; only active banners in the current game session appear.", "กดปุ่ม 'รีเฟรชตู้ที่มีอยู่ตอนนี้' ได้ตลอด จะดึงเฉพาะตู้ที่ยังเปิดจริงในเกมปัจจุบัน (ไม่มีตู้เก่าค้าง)"))
    end)

    safePage("Heroes", function()
        local P = newPage("heroes", "heroes", L("Heroes", "ฮีโร่"), L("Auto dupe fuse, awakenings, skill tree points, scrolls & best team.", "รวมตัวซ้ำ ปลุกพลัง อัปสกิลทรี สกรอลล์ และจัดทีมพลังสูงสุด"))
        local mx = W.Card(P.c1, L("ACCOUNT MAXER", "อัปบัญชีอัตโนมัติ"))
        W.Button(mx, P, L("Max Everything Now", "อัปทุกอย่างให้สุดตอนนี้"), Act.maxAll, "primary")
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
        local P = newPage("gear", "gear", L("Gear", "อุปกรณ์"), L("Auto-equip strongest pieces, team upgrades & safe salvage.", "ใส่อุปกรณ์แรงสุด อัปเกรดอัตโนมัติ และย่อยของปลอดภัย"))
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
        local P = newPage("pets", "pets", L("Pets & Food", "สัตว์เลี้ยง & อาหาร"), L("Auto egg hatching, cleanup & persistent ramen food buff.", "ฟักไข่สัตว์เลี้ยง ล้างตัวซ้ำ และต้ม/กินราเมงรักษาบัฟ"))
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
        local P = newPage("crest", "crest", L("Crest", "เครสต์"), L("Intelligent crest sniper that only replaces with strictly higher tier.", "สุ่มเครสต์อัตโนมัติ เก็บเฉพาะระดับที่ดีกว่าจนกว่าจะถึงเป้า"))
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
        local P = newPage("rewards", "rewards", L("Rewards", "รางวัล"), L("Claim daily logins, missions, tavern slots & redeem game codes.", "รับรางวัลรายวัน ภารกิจ โรงเตี๊ยม และกรอกโค้ด"))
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
        local P = newPage("shop", "shop", L("Guild & Shop", "กิลด์ & ร้านค้า"), L("Daily guild check-in, auto token shop & loot bags opener.", "เช็กชื่อกิลด์ ซื้อร้านโทเค็น และเปิดถุงรางวัลอัตโนมัติ"))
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
        local P = newPage("auction", "auction", L("Auction", "ประมูล"), L("Auto collect winning auction mail & sold gems.", "รับจดหมายประมูลและซิงก์ยอดเพชรอัตโนมัติ"))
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

    section(L("UNLOCK", "ปลดล็อค"))

    safePage("Gamepass", function()
        local P = newPage("gamepass", "gems", L("Gamepass Unlock", "ปลดล็อคเกมพาส"),
            L("Hooks the game's own pass checks so every paid pass behaves as owned.", "แฮกตัวเช็คพาสของเกมเอง ให้พาสที่ต้องจ่ายทำงานเหมือนซื้อแล้ว"),
            function() return Pass.Active and L("UNLOCKED", "ปลดล็อคแล้ว") or L("OFF", "ปิดอยู่") end)

        local gp = W.Card(P.c1, L("GAMEPASS UNLOCKER", "ปลดล็อคเกมพาส"))
        W.Hint(gp, L("Hooks Defs.HasPass, UI.OnData, Clock.set and UI.ShowSpeed inside the game modules. Pick what you want, then Apply.",
            "แฮกฟังก์ชัน HasPass / OnData / Clock.set / ShowSpeed ในโมดูลของเกม เลือกอันที่ต้องการแล้วกดใช้งาน"))
        W.Toggle(gp, P, L("Unlock ALL Gamepasses", "ปลดล็อคทุกพาส"), "PassAll", function() Pass.sync() end,
            L("Overrides every switch below", "แทนที่สวิตช์ด้านล่างทั้งหมด"))
        for _, k in ipairs(PassOrder) do
            W.Toggle(gp, P, PassLabel[k], PassKey[k], function() Pass.sync() end)
        end
        W.Buttons(gp, P, {
            {L("Apply Now", "ใช้งานตอนนี้"), function()
                if Pass.sync() then
                    notify(L("Gamepass", "เกมพาส"), L("Gamepass unlock applied", "ปลดล็อคเกมพาสแล้ว"), "ok")
                end
            end, "primary"},
            {L("Remove / Restore", "ปิด / คืนค่าเดิม"), function()
                Pass.disable()
                notify(L("Gamepass", "เกมพาส"), L("Original passes restored", "คืนค่าพาสเดิมแล้ว"), "warn")
            end, "danger"},
        })

        local ex = W.Card(P.c2, L("EXTRAS & STATUS", "ตัวเลือกเสริม & สถานะ"))
        W.Toggle(ex, P, L("Force Max Speed", "บังคับความเร็วสูงสุด"), "PassMaxSpeed", function() Pass.sync() end,
            L("Pushes the speed pass value into the client clock", "ใส่ค่าความเร็วของพาสลงนาฬิกาไคลเอนต์"))
        W.Toggle(ex, P, L("Skip Summon Animations", "ข้ามแอนิเมชันสุ่ม"), "PassSkipSummon", function() Pass.sync() end,
            L("Sets skipSummon + hideSummon on the profile", "เปิด skipSummon / hideSummon ในโปรไฟล์"))
        W.Toggle(ex, P, L("Show Unlock Banner", "แสดงแบนเนอร์ปลดล็อค"), "PassBanner",
            nil, L("Plays the in-game pass banner once when it activates", "เล่นแบนเนอร์พาสในเกมหนึ่งครั้งตอนเปิดใช้"))
        W.Dropdown(ex, P, L("Instant Crest Rarity", "ระดับเครสต์ทันที"), "PassCrestRarity", {
            {L("Epic+", "เอพิก+"), 2}, {L("Legendary+", "เลเจนดารี+"), 3}, {L("Mythic+", "มิธิก+"), 4}, {L("Secret", "ซีเคร็ต"), 5},
        })
        W.Info(ex, P, L("Engine", "สถานะเอนจิน"), function()
            if not Pass.Ready then return Pass.Status end
            if not Pass.Active then return L("STANDBY", "พักอยู่") end
            return Pass.Patched and L("ACTIVE", "ทำงานอยู่") or L("UNPATCHED", "ยังไม่ติด hook")
        end)
        W.Info(ex, P, L("Passes detected", "จำนวนพาสที่เจอ"), function() return tostring(Pass.Catalog and #Pass.Catalog or 0) end)
        W.Info(ex, P, L("Unlocked count", "จำนวนที่ปลดล็อค"), function() return tostring(Pass.Unlocked or 0) end)
        W.Info(ex, P, L("Thread identity", "สิทธิ์เธรด"), function()
            if type(getthreadidentity) == "function" then
                local ok, id = pcall(getthreadidentity)
                return ok and tostring(id) or "?"
            end
            return L("not supported", "ไม่รองรับ")
        end)
        W.Button(ex, P, L("Re-hook Game Modules", "ติด hook ใหม่"), function()
            Pass.disable()
            Pass.Ready = false
            Pass.Catalog = nil
            if Pass.sync() then
                notify(L("Gamepass", "เกมพาส"), L("Hooks re-installed", "ติด hook ใหม่แล้ว"), "ok")
            end
        end)
    end)

    section(L("SYSTEM", "ระบบ"))

    safePage("Settings", function()
        local P = newPage("settings", "settings", L("Settings", "ตั้งค่า"), L("Celestial themes, glass FX, keybinds, FPS boost & config.", "เปลี่ยนธีมกระจก Aurora แสงวิบวับ ปุ่มลัด บูสต์ FPS และเซฟค่า"))
        local ui = W.Card(P.c1, L("INTERFACE", "หน้าตา"))
        W.Segmented(ui, P, L("Language", "ภาษา"), "Lang", {{"ไทย", "th"}, {"English", "en"}}, function(v) Lang.cur = v applyLang() end, 150)
        W.Dropdown(ui, P, L("Celestial Glass Theme", "สีธีม Celestial Glass"), "Accent", {
            {L("Violet Prism", "ม่วงคริสตัล"), "violet"}, {L("Cyan Nebula", "ฟ้านีออน"), "cyan"}, {L("Sakura Glow", "ชมพูซากุระ"), "pink"},
            {L("Solar Gold", "ทองโซลาร์"), "gold"}, {L("Emerald Cyber", "เขียวมรกต"), "emerald"}, {L("Crimson Nova", "แดงโนวา"), "crimson"},
        }, function(v) applyAccent(v) end)
        W.Toggle(ui, P, L("Aurora Nebulae & Shimmer FX", "แสงเนบิวลา & ขอบกระจกเรืองแสง"), "GlowFX", function(v)
            UI.Glow.Visible, UI.Glow2.Visible, UI.Wash.Visible, UI.AuroraLayer.Visible = v, v, v, v
            for _, bm in ipairs(UI.Shimmers) do if bm.Parent then bm.Visible = v end end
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
            {L("Load", "โหลด"), function() if loadCfg() then Lang.cur = Cfg.Lang applyAccent(Cfg.Accent) applyLang() Act.refreshBanners(false) fitScale() notify(L("Config", "ตั้งค่า"), L("Loaded", "โหลดแล้ว"), "ok") end end},
            {L("Reset", "รีเซ็ต"), function()
                for k, v in pairs(DEFAULTS) do Cfg[k] = deepCopy(v) end
                Lang.cur = Cfg.Lang applyAccent(Cfg.Accent) applyLang() Act.refreshBanners(false) fitScale() markDirty()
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
        W.Info(ab, P, L("Edition", "เวอร์ชัน"), function() return "Celestial Hyperglass v10.0" end)
        W.Button(ab, P, L("Unload Hub", "ปิดฮับ"), function() if GENV.NF_APL then GENV.NF_APL.Cleanup() end end, "danger")
    end)

    -------------------------------------------------------------------------
    -- 11. TITLE BAR INTERACTIONS, DOUBLE-RING ORB, RESIZE GRIP, SEARCH & PROFILE
    -------------------------------------------------------------------------
    local function wireTitlebar()
        local orb = new("TextButton", {
            Text = "", AutoButtonColor = false, BackgroundColor3 = TH.Panel, Size = UDim2.fromOffset(62, 62),
            Position = UDim2.new(0, 24, 0.5, -31), Visible = false, ZIndex = 150,
        }, UI.SG)
        corner(orb, 31)
        UI.OrbGrad = new("UIGradient", {}, stroke(orb, Color3.new(1, 1, 1), 3, 0))
        bindA(UI.OrbGrad, "Color", "prism")
        local oImg = new("ImageLabel", {Image = UI.Avatar, BackgroundTransparency = 1, Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), ZIndex = 151}, orb)
        corner(oImg, 27)
        UI.Orb = orb

        local function showWin(v)
            Rt.Hidden = not v
            UI.Holder.Visible = v
            orb.Visible = not v
            if v then
                local target = UI.HScale.Scale
                UI.HScale.Scale = target * 0.92
                tw(UI.HScale, 0.24, {Scale = target}, Enum.EasingStyle.Back)
            end
            closePopups()
        end
        UI.ShowWin = showWin

        local function setCollapsed(c)
            Rt.Collapsed = c
            closePopups()
            if c then
                UI.Body.Visible = false
                tw(UI.Holder, 0.24, {Size = UDim2.fromOffset(UI.Base.W, 61)})
            else
                tw(UI.Holder, 0.24, {Size = UDim2.fromOffset(UI.Base.W, UI.Base.H)}, Enum.EasingStyle.Back)
                task.delay(0.1, function() if not Rt.Collapsed then UI.Body.Visible = true end end)
            end
        end

        local function setZoom(z)
            Rt.Zoomed = z
            UI.Base.W, UI.Base.H = z and 1080 or 940, z and 720 or 620
            if not Rt.Collapsed then tw(UI.Holder, 0.24, {Size = UDim2.fromOffset(UI.Base.W, UI.Base.H)}, Enum.EasingStyle.Back) end
            fitScale()
        end

        local function mkLight(i, col, glyph, cb)
            local b = new("TextButton", {
                Text = "", AutoButtonColor = false, BackgroundColor3 = col,
                Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset((i - 1) * 20, 0), ZIndex = 22,
            }, UI.Lights)
            corner(b, 7)
            stroke(b, col:Lerp(Color3.new(0, 0, 0), 0.3), 1, 0.2)
            local g = Txt(b, glyph, 11, TH.WBold, Color3.fromRGB(55, 18, 10), {Size = UDim2.fromScale(1, 1), TextXAlignment = TH.XC, TextTransparency = 1, ZIndex = 23})
            UI.LightGlyphs[#UI.LightGlyphs + 1] = g
            onTap(b, cb)
        end

        mkLight(1, TH.Red, "×", function()
            showWin(false)
            notify(L("Hidden", "ซ่อนหน้าต่าง"), L("Tap the avatar orb or press " .. Cfg.ToggleKey, "แตะวงกลมรูปโปรไฟล์ หรือกด " .. Cfg.ToggleKey))
        end)
        mkLight(2, TH.Yellow, "–", function() setCollapsed(not Rt.Collapsed) end)
        mkLight(3, TH.MacGreen, "+", function() setZoom(not Rt.Zoomed) end)

        local grip = new("TextButton", {
            Text = "//", AutoButtonColor = false, BackgroundTransparency = 1, FontFace = F(TH.WBold), TextSize = 11,
            TextColor3 = TH.Dim, Position = UDim2.new(1, -20, 1, -18), Size = UDim2.fromOffset(18, 16), ZIndex = 35,
        }, UI.Win)
        do
            local res, rStart, rSize = false, nil, nil
            track(grip.InputBegan:Connect(function(i)
                if not Rt.Collapsed and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
                    res, rStart, rSize = true, i.Position, UI.Holder.Size
                end
            end))
            track(Svc.UIS.InputChanged:Connect(function(i)
                if res and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                    local sc = math.max(0.4, UI.HScale.Scale)
                    local d = (i.Position - rStart) / sc
                    UI.Base.W = math.clamp(math.floor(rSize.X.Offset + d.X + 0.5), UI.MinW, UI.MaxW)
                    UI.Base.H = math.clamp(math.floor(rSize.Y.Offset + d.Y + 0.5), UI.MinH, UI.MaxH)
                    UI.Holder.Size = UDim2.fromOffset(UI.Base.W, UI.Base.H)
                end
            end))
            track(Svc.UIS.InputEnded:Connect(function(i)
                if res and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then res = false end
            end))
        end

        local function makeDrag(handle, target, onTapDone)
            local drag, moved, sPos, sInp = false, false, nil, nil
            track(handle.InputBegan:Connect(function(i)
                if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                    drag, moved, sPos, sInp = true, false, target.Position, i.Position
                    local c
                    c = i.Changed:Connect(function()
                        if i.UserInputState == Enum.UserInputState.End then
                            drag = false
                            if c then c:Disconnect() end
                            if not moved and onTapDone then task.spawn(onTapDone) end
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
        makeDrag(UI.DragZone, UI.Holder, nil)
        makeDrag(orb, orb, function() showWin(true) end)

        local lBtns = {}
        local function refLang()
            local isEn = (Lang.cur == "en")
            for _, b in ipairs(lBtns) do
                local on = Lang.cur == b.v
                b.o.TextColor3 = on and Color3.new(1, 1, 1) or TH.Sub
            end
            if UI.LangThumb and UI.LangThumb.Parent then
                local dest = isEn and UDim2.fromOffset(47, 3) or UDim2.fromOffset(3, 3)
                UI.LangThumb.Position = dest
            end
            if UI.CurPage and UI.Pages[UI.CurPage] then UI.CrumbB.Text = tx(UI.Pages[UI.CurPage].title) end
        end
        UI.RefLang = refLang
        for idx, o in ipairs({{"TH", "th"}, {"EN", "en"}}) do
            local xOff = (idx == 1) and 3 or 47
            local b = new("TextButton", {
                AutoButtonColor = false, BackgroundTransparency = 1,
                Position = UDim2.fromOffset(xOff, 3), Size = UDim2.fromOffset(44, 26),
                FontFace = F(TH.WBold), TextSize = 12, Text = o[1], TextColor3 = TH.Sub, ZIndex = 29,
            }, UI.LangSeg)
            corner(b, 7)
            lBtns[#lBtns + 1] = {o = b, v = o[2]}
            onTap(b, function()
                Lang.cur, Cfg.Lang = o[2], o[2]
                markDirty()
                applyLang()
                notify(L("Language", "ภาษา"), o[2] == "en" and "Switched to English" or "เปลี่ยนเป็นภาษาไทยแล้ว", "ok")
            end)
        end
        refLang()
        UI.Refreshers[#UI.Refreshers + 1] = refLang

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
        onTap(UI.SearchBtn, function()
            sOpen = not sOpen
            if sOpen then
                UI.SearchBox.Visible = true
                UI.SearchWrap.Size = UDim2.fromOffset(184, 32)
                UI.SearchBox.Size = UDim2.fromOffset(148, 32)
                UI.SearchBox:CaptureFocus()
            else
                UI.SearchBox.Text = ""
                applySearch("")
                UI.SearchWrap.Size = UDim2.fromOffset(32, 32)
                UI.SearchBox.Size = UDim2.fromOffset(0, 32)
                UI.SearchBox.Visible = false
            end
        end)
        track(UI.SearchBox:GetPropertyChangedSignal("Text"):Connect(function() applySearch(UI.SearchBox.Text) end))

        onTap(UI.ProfBtn, function()
            closePopups()
            popupGuardUntil = os.clock() + 0.25
            UI.Catcher.BackgroundTransparency = 0.52
            UI.Overlay.Visible = true
            local pos, size = relPos(UI.ProfBtn)
            local winW = math.max(320, UI.Win.AbsoluteSize.X / math.max(0.1, UI.HScale.Scale))
            local cardW = 304
            local cardX = math.clamp(pos.X + size.X - cardW, 12, math.max(12, winW - cardW - 12))
            local cardY = pos.Y + size.Y + 8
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
            local card = new("Frame", {
                BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.02, Position = UDim2.fromOffset(cardX, cardY),
                Size = UDim2.fromOffset(cardW, 112 + #rows * 28 + 18), ClipsDescendants = true, ZIndex = 125, Active = true,
            }, UI.Overlay)
            corner(card, 15)
            new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(24, 28, 46), Color3.fromRGB(13, 15, 27))}, card)
            bindA(stroke(card, TH.Accent, 1.5, 0.16), "Color")
            local band = new("Frame", {BackgroundTransparency = 0.42, Size = UDim2.new(1, 0, 0, 62), ZIndex = 126}, card)
            bindA(band, "BackgroundColor3")
            new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.9)}), Rotation = 90}, band)
            local img = new("ImageLabel", {Image = UI.Avatar, BackgroundColor3 = TH.Row, Size = UDim2.fromOffset(66, 66), Position = UDim2.fromOffset(16, 22), ZIndex = 127}, card)
            corner(img, 33)
            stroke(img, TH.Pop, 3)
            Txt(card, LP.DisplayName, 17, TH.WBold, TH.Text, {Position = UDim2.fromOffset(94, 64), Size = UDim2.new(1, -104, 0, 22), ZIndex = 127})
            Txt(card, "@" .. LP.Name, 13, TH.WMed, TH.Sub, {Position = UDim2.fromOffset(94, 86), Size = UDim2.new(1, -104, 0, 18), ZIndex = 127})
            local list = new("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 110), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = TH.AY, ZIndex = 126}, card)
            pad(list, 4, 12, 16, 16)
            vlist(list, 2)
            for _, r in ipairs(rows) do
                local rw = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), ZIndex = 126}, list)
                Txt(rw, tx(r[1]), 13, TH.WMed, TH.Sub, {Size = UDim2.new(0.5, 0, 1, 0), ZIndex = 127})
                local v = Txt(rw, "--", 13, TH.WSemi, TH.Text, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0.5, 0, 1, 0), TextXAlignment = TH.XR, ZIndex = 127})
                local getter = r[2]
                UI.Live[#UI.Live + 1] = function()
                    if not v.Parent or not v:IsDescendantOf(UI.SG) then return false end
                    local ok, val = pcall(getter)
                    v.Text = ok and tostring(val) or "--"
                end
            end
        end)
    end
    wireTitlebar()
    selectPage("overview")

    -------------------------------------------------------------------------
    -- 12. ASYNC GAME HOOKS (NON-BLOCKING getgc FIRST!), DUNGEON CACHE & LOOPS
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

    for _, attrName in ipairs({"ThemedBanner", "ThemedEnds", "FeaturedMythic", "FeaturedEnds", "UpdateStart"}) do
        pcall(function()
            track(Svc.RS:GetAttributeChangedSignal(attrName):Connect(function()
                if Env.Alive then Act.refreshBanners(false) end
            end))
        end)
    end

    -- Non-blocking Discovery: upvalue/filtergc/getgc ONCE, then isolated Shared/Client require!
    task.spawn(function()
        G.Remotes = Svc.RS:FindFirstChild("Remotes") or Svc.RS:WaitForChild("Remotes", 10)
        tryHooks()
        harvestGame({gc = true, req = false})
        Act.refreshBanners(false)

        local Shared = Svc.RS:FindFirstChild("Shared") or Svc.RS:WaitForChild("Shared", 8)
        if Shared then
            for _, n in ipairs({"Defs", "Meta", "Equip", "Story", "Raid", "BossRush", "ElemRush", "Crests", "SkillTree", "Ramen", "Pets", "TokenShop"}) do
                if not G[n] then
                    task.spawn(function()
                        G[n] = req(Shared, n)
                        if n == "Defs" and G.Defs then
                            if tonumber(G.Defs.DesignSpeed) and G.Defs.DesignSpeed > 0 then G.DesignSpeed = G.Defs.DesignSpeed end
                            Act.refreshBanners(false)
                        end
                    end)
                end
            end
        end

        local Client = Svc.RS:FindFirstChild("Client")
        if Client then
            for _, cn in ipairs({"Clock", "Field", "UI", "BannerUI"}) do
                if not G[cn] then
                    task.spawn(function()
                        local res = req(Client, cn)
                        if res then
                            G[cn] = res
                            if cn == "Clock" and type(res.set) == "function" then G.OrigClockSet = res.set end
                            if cn == "BannerUI" then Act.refreshBanners(false) end
                        end
                    end)
                end
            end
        end

        if Cfg.Overdrive then applyClock() end
        if Cfg.PauseInf then fire("Setting", "hold", true) end
        if Cfg.InfReset then fire("Setting", "opt", {"waveReset", Cfg.ResetWave}) end

        for _, delaySec in ipairs({0.6, 2.0, 4.5}) do
            task.wait(delaySec)
            if not Env.Alive then return end
            harvestGame({gc = false, req = false})
            Act.refreshBanners(false)
        end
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

    -- Render loop: Triple Aurora drift, prism rim, shimmer beams, FPS/Ping badge & Perfect Dungeon
    local animT, fpsAvg, teleAt = 0, 60, 0
    track(Svc.Run.RenderStepped:Connect(function(dt)
        if not Env.Alive then return end
        animT = animT + dt
        if dt > 0 then fpsAvg = fpsAvg * 0.9 + (1 / dt) * 0.1 Rt.FpsNow = math.floor(fpsAvg + 0.5) end

        if animT - teleAt >= 0.4 then
            teleAt = animT
            pcall(function()
                local ms = nil
                if type(LP.GetNetworkPing) == "function" then
                    local p = LP:GetNetworkPing()
                    if tonumber(p) and p >= 0 then ms = math.floor(p * 1000 + 0.5) end
                end
                if (not ms or ms == 0) and Svc.Stats then
                    local net = Svc.Stats:FindFirstChild("Network")
                    local ssi = net and net:FindFirstChild("ServerStatsItem")
                    local pingItem = ssi and ssi:FindFirstChild("Data Ping")
                    if pingItem then ms = math.floor(pingItem:GetValue() + 0.5) end
                end
                if ms then Rt.PingNow = ms end
            end)
            pcall(function()
                if UI.TeleTxt then UI.TeleTxt.Text = string.format("%d FPS • %dms", Rt.FpsNow, Rt.PingNow) end
            end)
        end

        if UI.Holder.Visible then
            pcall(function()
                UI.LogoGrad.Rotation = (animT * 52) % 360
                UI.ProfGrad.Rotation = (animT * 75) % 360
                if Cfg.GlowFX then
                    UI.RimGrad.Rotation = (animT * 32) % 360
                    UI.Glow.BackgroundTransparency = 0.86 + 0.04 * math.sin(animT * 1.6)
                    UI.BlobA.Position = UDim2.fromOffset(-140 + math.sin(animT * 0.65) * 44, -150 + math.cos(animT * 0.52) * 34)
                    UI.BlobB.Position = UDim2.new(1, -240 + math.cos(animT * 0.6) * 38, 1, -220 + math.sin(animT * 0.48) * 32)
                    UI.BlobC.Position = UDim2.new(0.55, -180 + math.sin(animT * 0.4) * 58, 0.15, -80 + math.cos(animT * 0.35) * 26)
                    for _, mt in ipairs(UI.Motes) do
                        if mt.o and mt.o.Parent then
                            local t = animT * mt.sp + mt.ph
                            mt.o.Position = UDim2.fromScale(mt.bx + math.sin(t) * 0.018, mt.by + math.cos(t * 0.85) * 0.022)
                            mt.o.BackgroundTransparency = 0.32 + 0.35 * (0.5 + 0.5 * math.sin(t * 2.1))
                        end
                    end
                    local phase = ((animT * 0.28) % 1.55) - 0.28
                    for _, bm in ipairs(UI.Shimmers) do
                        if bm.Parent then bm.Position = UDim2.new(phase, 0, -0.5, 0) end
                    end
                end
            end)
        end
        if UI.Orb.Visible then UI.OrbGrad.Rotation = (animT * 92) % 360 end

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

    loop(3, function()
        tryHooks()
        Act.schedulerStep()
        if due("livebanners", 15) then Act.refreshBanners(false) end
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

    local function syncLiveOnce()
        for i = #UI.Live, 1, -1 do
            local ok, keep = pcall(UI.Live[i])
            if ok and keep == false then table.remove(UI.Live, i) end
        end
    end
    UI.SyncLiveNow = syncLiveOnce
    task.defer(syncLiveOnce)

    loop(0.5, syncLiveOnce)

    -- Decoupled Footer + Page Indicator Heartbeat (never blocked by UI.Live getters)
    loop(0.4, function()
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
        UI.TeleDot.BackgroundColor3 = linked and TH.Green or (G.Remotes and TH.Green or TH.Yellow)
        UI.FootTxt.Text = Rt.Hook .. "  •  v10.0"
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

    -- Re-apply a saved gamepass selection once the game is fully loaded.
    task.delay(3, function()
        if not Env.Alive then return end
        local any = Cfg.PassAll == true
        if not any then
            for _, k in ipairs(PassOrder) do
                if Cfg[PassKey[k]] == true then any = true break end
            end
        end
        if any then pcall(Pass.sync) end
    end)

    GENV.NF_APL = {
        Cleanup = function()
            if not Env.Alive then return end
            if Env.Dirty and Cfg.AutoSave then saveCfg() end
            Env.Alive = false
            Cfg.Overdrive = false
            applyClock()
            if type(PassApi) == "table" and type(PassApi.disable) == "function" then pcall(PassApi.disable) end
            if Cfg.WalkOn then
                local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
                if h then pcall(function() h.WalkSpeed = 16 end) end
            end
            for _, c in ipairs(Env.Conns) do pcall(function() c:Disconnect() end) end
            table.clear(Env.Conns)
            if UI.SG and UI.SG.Parent then UI.SG:Destroy() end
        end,
    }

    notify(L("NONGFINLAND HUB", "NONGFINLAND HUB"), L("Celestial Hyperglass v10.0 loaded • Press " .. Cfg.ToggleKey .. " to hide", "โหลด Celestial Hyperglass v10.0 แล้ว • กด " .. Cfg.ToggleKey .. " เพื่อซ่อน"), "ok")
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
