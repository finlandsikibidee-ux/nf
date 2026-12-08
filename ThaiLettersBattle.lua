--[[
    Nongfinland Hub | Thai Letters Battle (เชื่อมคำ / สงครามตัวอักษรไทย)
    PlaceId: 126700219837221 | GameId: 10773082965
    Loaded via: loadstring(game:HttpGet("https://raw.githubusercontent.com/finlandsikibidee-ux/nf/main/Loader.lua"))()
]]

local THIS_GAME_ID  = 10773082965
local THIS_PLACE_ID = 126700219837221
local LOADER_URL    = getgenv().NongfinlandLoaderUrl
    or "https://raw.githubusercontent.com/finlandsikibidee-ux/nf/main/Loader.lua"
local DICT_URL      = "https://raw.githubusercontent.com/PyThaiNLP/pythainlp/dev/pythainlp/corpus/words_th.txt"
local DICT_CACHE    = "Nongfinland_TLB_words_th.txt"

-- Clean up previous instance if re-executed
if getgenv().NongfinlandTLBCleanup then
    pcall(getgenv().NongfinlandTLBCleanup)
end

-- Services
local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService  = game:GetService("UserInputService")
local RunService        = game:GetService("RunService")
local StarterGui        = game:GetService("StarterGui")
local VirtualUser       = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local MY_KEY      = "u" .. tostring(LocalPlayer.UserId)

-- Safe helpers
local conns   = {}
local running = true

local function track(c)
    if c then table.insert(conns, c) end
    return c
end

local function toast(msg)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "Nongfinland · TLB",
            Text = msg,
            Duration = 4,
        })
    end)
end

-- Remotes (resolved safely without blocking GUI creation)
local RemotesFolder = nil
local RemoteMatch   = nil
local RemoteInput   = nil
local RemoteRequest = nil
local RemoteBoost   = nil

local function resolveRemotes()
    if RemoteMatch and RemoteInput and RemoteRequest then return true end
    local rf = ReplicatedStorage:FindFirstChild("Remotes")
    if not rf then return false end
    RemotesFolder = rf
    RemoteMatch   = rf:FindFirstChild("Match")
    RemoteInput   = rf:FindFirstChild("MatchInput")
    RemoteRequest = rf:FindFirstChild("Request")
    RemoteBoost   = rf:FindFirstChild("Boost")
    return (RemoteMatch ~= nil and RemoteInput ~= nil and RemoteRequest ~= nil)
end

local function sendRequest(action, arg)
    if not resolveRemotes() then return nil end
    local ok, res = pcall(function()
        return RemoteRequest:InvokeServer(action, arg)
    end)
    if ok then return res end
    return nil
end

local function sendWordRaw(word)
    if not resolveRemotes() then return false end
    local ok = pcall(function()
        RemoteInput:FireServer({ t = "word", text = word })
    end)
    return ok
end

-- ============================================================================
-- THAI TEXT VALIDATION (mirrors ReplicatedStorage.Shared.ThaiText)
-- ============================================================================
local function isPureThaiWord(s)
    if type(s) ~= "string" or #s == 0 then return false end
    local len = 0
    local ok = pcall(function()
        for _, cp in utf8.codes(s) do
            len = len + 1
            if not ((cp >= 3585 and cp <= 3642) or (cp >= 3648 and cp <= 3662)) then
                error("nonthai")
            end
        end
    end)
    if not ok then return false end
    return len >= 2 and len <= 30
end

local function utf8LenSafe(s)
    local ok, l = pcall(utf8.len, s)
    if ok and type(l) == "number" then return l end
    return #s
end

-- ============================================================================
-- DICTIONARY ENGINE (Fallback + Async 62K PyThaiNLP + Auto-Learn)
-- ============================================================================
local DictWords    = {}  -- array of { w = string, len = number }
local DictSeen     = {}  -- [word] = true
local Blacklist    = {}  -- [word] = true (rejected unknown/filtered words)
local LearnedCount = 0
local DictStatus   = "กำลังโหลดพจนานุกรม..."

local function addWordToDict(raw, isLearned)
    if type(raw) ~= "string" then return false end
    local w = raw:gsub("^%s+", ""):gsub("%s+$", "")
    if w == "" or DictSeen[w] or Blacklist[w] then return false end
    if not isPureThaiWord(w) then return false end
    local l = utf8LenSafe(w)
    DictSeen[w] = true
    table.insert(DictWords, { w = w, len = l })
    if isLearned then LearnedCount = LearnedCount + 1 end
    return true
end

-- Built-in fallback so auto-answer works instantly even before HTTP finishes
local FALLBACK_WORDS = {
    "ประเทศไทย","กรุงเทพมหานคร","มหาวิทยาลัย","วิทยาศาสตร์","คอมพิวเตอร์","เทคโนโลยี","โทรศัพท์","อินเทอร์เน็ต",
    "โรงเรียน","นักเรียน","คุณครู","หนังสือ","ห้องสมุด","ดินสอ","ปากกา","ยางลบ","กระเป๋า","กระดาษ","สมุดบันทึก",
    "ครอบครัว","พ่อแม่","พี่น้อง","เพื่อนบ้าน","ความรัก","ความสุข","ความหวัง","ความฝัน","ความจริง","ความหมาย",
    "อาหารไทย","ต้มยำกุ้ง","ผัดไทย","ส้มตำ","ข้าวผัด","แกงเขียวหวาน","ข้าวเหนียวมะม่วง","น้ำปลา","กระเทียม","พริกไทย",
    "ธรรมชาติ","ภูเขา","ทะเลสาบ","แม่น้ำ","น้ำตก","ป่าไม้","ดอกไม้","ต้นไม้","ใบไม้","แสงแดด","สายฝน","ท้องฟ้า",
    "พระอาทิตย์","พระจันทร์","ดวงดาว","ก้อนเมฆ","สายรุ้ง","พายุฝน","อากาศหนาว","ฤดูร้อน","ฤดูหนาว","ฤดูฝน",
    "สัตว์เลี้ยง","ช้างเผือก","เสือโคร่ง","สิงโต","กระต่าย","กระรอก","นกแก้ว","ผีเสื้อ","ปลาทอง","เต่าทะเล","จระเข้",
    "รถยนต์","รถไฟ","เครื่องบิน","เรือสำราญ","จักรยาน","รถจักรยานยนต์","สนามบิน","สถานีรถไฟ","ถนนหนทาง","สะพานลอย",
    "โรงพยาบาล","คุณหมอ","พยาบาล","ยารักษาโรค","สุขภาพ","ออกกำลังกาย","ฟุตบอล","บาสเกตบอล","แบดมินตัน","ว่ายน้ำ",
    "ดนตรีไทย","กีตาร์","เปียโน","กลองชุด","ภาพยนตร์","ละครโทรทัศน์","การ์ตูน","ศิลปะ","จิตรกรรม","ประติมากรรม",
    "เศรษฐกิจ","การเงิน","ธนาคาร","ตลาดหลักทรัพย์","ธุรกิจ","การค้าขาย","อุตสาหกรรม","เกษตรกรรม","การท่องเที่ยว",
    "วัฒนธรรม","ประเพณี","สงกรานต์","ลอยกระทง","วัดวาอาราม","พระพุทธรูป","โบราณสถาน","ประวัติศาสตร์","ภูมิศาสตร์",
    "ภาษาไทย","ภาษาอังกฤษ","พจนานุกรม","ตัวอักษร","พยัญชนะ","วรรณยุกต์","ประโยค","บทความ","นวนิยาย","กวีนิพนธ์",
    "ความสามารถ","ประสบการณ์","ประสิทธิภาพ","มาตรฐาน","พัฒนาการ","เปลี่ยนแปลง","ความรับผิดชอบ","ความสามัคคี",
    "จินตนาการ","ความคิดสร้างสรรค์","การสื่อสาร","สารสนเทศ","ประชาธิปไตย","ยุติธรรม","อิสรภาพ","สันติภาพ",
    "พลังงาน","ไฟฟ้า","อิเล็กทรอนิกส์","จักรวาล","อวกาศ","ดาวเคราะห์","นักบินอวกาศ","กล้องโทรทรรศน์",
    "ปฏิทิน","นาฬิกา","เวลาว่าง","วันหยุด","เทศกาล","ของขวัญ","งานเลี้ยง","ความทรงจำ","อนาคต","ปัจจุบัน","อดีต",
    "สีแดง","สีเขียว","สีน้ำเงิน","สีเหลือง","สีม่วง","สีส้ม","สีชมพู","สีขาว","สีดำ","สีน้ำตาล","สีทอง","สีเงิน",
    "มกราคม","กุมภาพันธ์","มีนาคม","เมษายน","พฤษภาคม","มิถุนายน","กรกฎาคม","สิงหาคม","กันยายน","ตุลาคม","พฤศจิกายน","ธันวาคม",
    "วันจันทร์","วันอังคาร","วันพุธ","วันพฤหัสบดี","วันศุกร์","วันเสาร์","วันอาทิตย์",
    "ก๋วยเตี๋ยว","ขนมหวาน","ไอศกรีม","ช็อกโกแลต","กาแฟเย็น","ชาเขียว","น้ำส้ม","แตงโม","ทุเรียน","มังคุด","เงาะ","ลำไย","สับปะรด",
    "บ้านเรือน","คอนโดมิเนียม","ห้องนอน","ห้องครัว","ห้องน้ำ","หน้าต่าง","ประตูบ้าน","บันได","หลังคา","สวนสาธารณะ",
    "เสื้อผ้า","รองเท้า","หมวกแก๊ป","แว่นตา","กระเป๋าสตางค์","ร่มกันฝน","ผ้าห่ม","หมอนข้าง","เตียงนอน","โต๊ะทำงาน",
    "ความเร็ว","ความแข็งแรง","ความอดทน","ความพยายาม","ความสำเร็จ","ชัยชนะ","การแข่งขัน","นักกีฬา","ผู้ชนะ","รางวัล",
    "ผจญภัย","มหัศจรรย์","ลึกลับ","ตำนาน","นิทาน","มังกร","ฟีนิกซ์","อัศวิน","ปราสาท","อาณาจักร","จักรพรรดิ","ราชา","ราชินี",
    "ฉลาด","ขยัน","ซื่อสัตย์","กตัญญู","เมตตา","กรุณา","สุภาพ","เรียบร้อย","อ่อนโยน","กล้าหาญ","เข้มแข็ง","ร่าเริง","สดใส",
    "ตื่นเต้น","ประทับใจ","ภูมิใจ","สบายใจ","มั่นใจ","ตั้งใจ","เข้าใจ","สนใจ","ใส่ใจ","จริงใจ","ห่วงใย","คิดถึง",
}
for _, w in ipairs(FALLBACK_WORDS) do
    addWordToDict(w, false)
end

local function parseDictionaryText(text)
    if type(text) ~= "string" or #text < 100 then return 0 end
    local added = 0
    local batch = 0
    for line in text:gmatch("[^\r\n]+") do
        if addWordToDict(line, false) then
            added = added + 1
        end
        batch = batch + 1
        if batch >= 4000 then
            batch = 0
            task.wait()
        end
    end
    return added
end

-- ============================================================================
-- STATE & CONFIG
-- ============================================================================
local Config = {
    AutoAnswer     = true,
    VerifiedMode   = true,     -- Pre-check with server "check" remote (100% accurate)
    Strategy       = 1,        -- 1 = Max Points (7-14), 2 = Balanced (4-9), 3 = Short & Fast (2-6)
    DelayIdx       = 2,        -- 1=0.30s, 2=0.50s, 3=0.85s, 4=1.40s
    RandomJitter   = true,
    MaxWordsIdx    = 1,        -- 1=Unlimited, 2=15, 3=25, 4=40
    AntiStun       = true,
    AutoLearn      = true,

    AutoFarm       = false,
    FarmModeIdx    = 1,        -- 1=Solo Easy, 2=Solo Med, 3=Solo Hard, 4=Quick Join
    AutoClaimGift  = true,
    AutoClaimLogin = true,

    AutoUseX2      = false,
    AutoUseReveal  = false,

    AntiAFK        = true,
    WalkSpeed      = 16,
    JumpPower      = 50,
    AutoRun        = false,
}

local STRATEGIES = { "Max Points (คำยาว)", "Balanced (สมดุล)", "Short & Fast (คำสั้น)" }
local DELAYS     = { 0.30, 0.50, 0.85, 1.40 }
local MAX_WORDS  = { 0, 15, 25, 40 }
local FARM_MODES = { "Solo ง่าย", "Solo กลาง", "Solo ยาก", "Quick Join โต๊ะ" }

-- Live match state
local Match = {
    active     = false,
    phase      = "idle", -- idle | start | reveal | play | results | podium
    mode       = "table",
    round      = 0,
    rounds     = 5,
    letters    = {},
    startsAt   = 0,
    endsAt     = 0,
    stunUntil  = 0,
    usedWords  = {},     -- [word] = true for current round
    sentCount  = 0,
    okCount    = 0,
    totalPts   = 0,
    roundToken = 0,
    podiumAt   = 0,
}

local function serverNow()
    local ok, t = pcall(function() return workspace:GetServerTimeNow() end)
    return (ok and t) or os.clock()
end

local function matchesAllLetters(word, letters)
    for i = 1, #letters do
        if not string.find(word, letters[i], 1, true) then
            return false
        end
    end
    return true
end

local function scoreCandidate(entry, strategy)
    local l = entry.len
    if strategy == 1 then
        -- Max Points: sweet spot 7..14 chars (MaxLenPoints = 12, longer = more unique/rare)
        if l >= 7 and l <= 14 then return 1000 + l * 10 end
        if l > 14 then return 900 - (l - 14) * 5 end
        return 500 + l * 40
    elseif strategy == 2 then
        -- Balanced: 4..9 chars
        if l >= 4 and l <= 9 then return 1000 + l * 5 end
        return 700 - math.abs(l - 6) * 20
    else
        -- Short & Fast: 2..6 chars
        if l >= 2 and l <= 6 then return 1000 - l * 10 end
        return 600 - l * 15
    end
end

local function findCandidates(letters, limit)
    if not letters or #letters == 0 then return {} end
    local res = {}
    local strat = Config.Strategy
    for i = 1, #DictWords do
        local entry = DictWords[i]
        local w = entry.w
        if not Match.usedWords[w] and not Blacklist[w] and matchesAllLetters(w, letters) then
            table.insert(res, { w = w, s = scoreCandidate(entry, strat) + math.random(0, 15) })
        end
    end
    table.sort(res, function(a, b) return a.s > b.s end)
    local out = {}
    local cap = math.min(#res, limit or 120)
    for i = 1, cap do
        out[i] = res[i].w
    end
    return out
end

-- Forward declaration for UI refresh callbacks
local refreshStatusUI      = function() end
local refreshSuggestionsUI = function() end

-- ============================================================================
-- AUTO ANSWER ENGINE
-- ============================================================================
local function startRoundSolver(token)
    task.spawn(function()
        -- Wait until play phase starts
        while running and Match.roundToken == token do
            local remStart = Match.startsAt - serverNow()
            if remStart <= 0.05 then break end
            task.wait(math.min(0.15, remStart))
        end
        if not running or Match.roundToken ~= token then return end
        Match.phase = "play"
        refreshStatusUI()

        -- Optional auto-use owned boosts (never opens Robux prompt)
        if Config.AutoUseX2 and (LocalPlayer:GetAttribute("BoostX2") or 0) > 0 then
            task.spawn(sendRequest, "boostUse", { item = "x2" })
        end
        if Config.AutoUseReveal and (LocalPlayer:GetAttribute("BoostReveal") or 0) > 0 then
            task.spawn(sendRequest, "boostUse", { item = "reveal" })
        end

        local candidates = findCandidates(Match.letters, 200)
        refreshSuggestionsUI(candidates)

        local idx = 1
        while running and Match.roundToken == token and Match.phase == "play" do
            if serverNow() >= Match.endsAt - 0.15 then break end

            if not Config.AutoAnswer then
                task.wait(0.25)
                continue
            end

            -- Respect Max Words cap
            local maxW = MAX_WORDS[Config.MaxWordsIdx] or 0
            if maxW > 0 and Match.okCount >= maxW then
                task.wait(0.3)
                continue
            end

            -- Respect Anti-Stun
            if Config.AntiStun and serverNow() < Match.stunUntil then
                task.wait(math.min(0.25, Match.stunUntil - serverNow() + 0.05))
                continue
            end

            -- Refill candidates if dictionary finished loading mid-round
            if idx > #candidates then
                candidates = findCandidates(Match.letters, 200)
                idx = 1
                if #candidates == 0 then
                    task.wait(0.5)
                    continue
                end
            end

            local word = candidates[idx]
            idx = idx + 1

            if not word or Match.usedWords[word] or Blacklist[word] then
                continue
            end

            if Config.VerifiedMode then
                -- Ask server "check" remote first for 100% accuracy
                local res = sendRequest("check", word)
                if not running or Match.roundToken ~= token or Match.phase ~= "play" then break end
                local st = res and res.state or "busy"
                if st == "ok" or st == "rare" then
                    Match.usedWords[word] = true
                    Match.sentCount = Match.sentCount + 1
                    sendWordRaw(word)
                    refreshStatusUI()
                    local d = DELAYS[Config.DelayIdx] or 0.50
                    if Config.RandomJitter then
                        d = math.max(0.26, d + (math.random() * 0.24 - 0.12))
                    end
                    task.wait(d)
                elseif st == "unknown" or st == "rejected" or st == "notthai" or st == "toolong" or st == "short" then
                    Blacklist[word] = true
                    task.wait(0.27) -- LiveChecksPerSecond = 4
                elseif st == "used" then
                    Match.usedWords[word] = true
                    task.wait(0.27)
                elseif st == "closed" then
                    break
                else
                    -- busy: retry next tick
                    idx = idx - 1
                    task.wait(0.32)
                end
            else
                -- Direct fast submit (relies on 62K Thai dictionary + reject blacklist)
                Match.usedWords[word] = true
                Match.sentCount = Match.sentCount + 1
                sendWordRaw(word)
                refreshStatusUI()
                local d = DELAYS[Config.DelayIdx] or 0.50
                if Config.RandomJitter then
                    d = math.max(0.26, d + (math.random() * 0.24 - 0.12))
                end
                task.wait(d)
            end
        end
    end)
end

-- ============================================================================
-- MATCH & BOOST REMOTE LISTENERS
-- ============================================================================
local function hookRemotes()
    task.spawn(function()
        local t0 = os.clock()
        while running and not resolveRemotes() and (os.clock() - t0 < 20) do
            task.wait(0.5)
        end
        if not running or not RemoteMatch then return end

        track(RemoteMatch.OnClientEvent:Connect(function(msg)
            if not running or type(msg) ~= "table" then return end
            local t = msg.t

            if t == "start" then
                Match.active    = true
                Match.phase     = "start"
                Match.mode      = msg.mode or "table"
                Match.rounds    = msg.rounds or 5
                Match.round     = 0
                Match.letters   = {}
                Match.usedWords = {}
                Match.sentCount = 0
                Match.okCount   = 0
                Match.totalPts  = 0
                Match.stunUntil = 0
                refreshStatusUI()
                refreshSuggestionsUI({})

            elseif t == "round" then
                Match.active     = true
                Match.phase      = "reveal"
                Match.round      = msg.n or (Match.round + 1)
                Match.rounds     = msg.rounds or Match.rounds
                Match.letters    = msg.letters or {}
                Match.startsAt   = msg.startsAt or (serverNow() + 1)
                Match.endsAt     = msg.endsAt or (Match.startsAt + 30)
                Match.usedWords  = {}
                Match.sentCount  = 0
                Match.okCount    = 0
                Match.stunUntil  = 0
                Match.roundToken = Match.roundToken + 1
                refreshStatusUI()
                startRoundSolver(Match.roundToken)

            elseif t == "found" then
                if msg.word then
                    Match.usedWords[msg.word] = true
                    if Config.AutoLearn then
                        addWordToDict(msg.word, true)
                    end
                end
                Match.okCount  = Match.okCount + 1
                Match.totalPts = msg.total or (Match.totalPts + (msg.points or 0))
                refreshStatusUI()

            elseif t == "reject" then
                if msg.word and msg.reason ~= "slow" and msg.reason ~= "stunned" then
                    Blacklist[msg.word] = true
                end
                if msg.reason == "stunned" then
                    Match.stunUntil = math.max(Match.stunUntil, serverNow() + 2.0)
                end

            elseif t == "roundEnd" then
                Match.phase      = "results"
                Match.roundToken = Match.roundToken + 1
                -- Auto-learn valid words from all players/bots in round results
                if Config.AutoLearn and type(msg.results) == "table" then
                    for _, r in ipairs(msg.results) do
                        if type(r) == "table" and type(r.words) == "table" then
                            for _, w in ipairs(r.words) do
                                local wordStr = (type(w) == "table" and w.word) or (type(w) == "string" and w)
                                if wordStr then
                                    addWordToDict(wordStr, true)
                                end
                            end
                        end
                    end
                end
                refreshStatusUI()
                refreshSuggestionsUI({})

            elseif t == "podium" then
                Match.phase      = "podium"
                Match.active     = false
                Match.podiumAt   = os.clock()
                Match.roundToken = Match.roundToken + 1
                refreshStatusUI()
                refreshSuggestionsUI({})

            elseif t == "abort" then
                Match.phase      = "idle"
                Match.active     = false
                Match.roundToken = Match.roundToken + 1
                refreshStatusUI()
                refreshSuggestionsUI({})

            elseif t == "prank" then
                if msg.target == MY_KEY or msg.key ~= MY_KEY then
                    local untilT = msg.untilTime or msg.stunUntil or (serverNow() + 5.2)
                    Match.stunUntil = math.max(Match.stunUntil, untilT)
                end
            end
        end))

        if RemoteBoost then
            track(RemoteBoost.OnClientEvent:Connect(function(msg)
                if not running or type(msg) ~= "table" then return end
                if msg.t == "prank" and msg.key ~= MY_KEY then
                    local untilT = msg.untilTime or msg.stunUntil or (serverNow() + 5.2)
                    Match.stunUntil = math.max(Match.stunUntil, untilT)
                end
            end))
        end
    end)
end

-- ============================================================================
-- BACKGROUND LOOPS (Dictionary, Auto Farm, Auto Claim, Movement, Anti-AFK)
-- ============================================================================
-- 1) Async Dictionary Loader
task.spawn(function()
    local cached = nil
    if type(isfile) == "function" and type(readfile) == "function" then
        local ok, exists = pcall(isfile, DICT_CACHE)
        if ok and exists then
            local ok2, data = pcall(readfile, DICT_CACHE)
            if ok2 and type(data) == "string" and #data > 50000 then
                cached = data
            end
        end
    end

    if cached then
        DictStatus = "กำลังโหลดจากแคช..."
        refreshStatusUI()
        parseDictionaryText(cached)
        DictStatus = string.format("พร้อม (%d คำ · แคช)", #DictWords)
        refreshStatusUI()
        return
    end

    DictStatus = "กำลังดาวน์โหลดพจนานุกรมไทย..."
    refreshStatusUI()
    local ok, body = pcall(function()
        return game:HttpGet(DICT_URL, true)
    end)
    if ok and type(body) == "string" and #body > 50000 then
        if type(writefile) == "function" then
            pcall(writefile, DICT_CACHE, body)
        end
        parseDictionaryText(body)
        DictStatus = string.format("พร้อม (%d คำ)", #DictWords)
    else
        DictStatus = string.format("โหมดสำรอง (%d คำ)", #DictWords)
    end
    refreshStatusUI()
end)

-- 2) Auto Farm & Auto Claim Loop
task.spawn(function()
    task.wait(2.5)
    local lastClaim = 0
    local lastFarmTry = 0

    while running do
        local now = os.clock()

        if (now - lastClaim) >= 45 then
            lastClaim = now
            if Config.AutoClaimLogin then
                pcall(sendRequest, "loginClaim")
            end
            if Config.AutoClaimGift then
                pcall(sendRequest, "gift")
            end
        end

        if Config.AutoFarm and not Match.active and (now - Match.podiumAt) >= 6.5 and (now - lastFarmTry) >= 4.0 then
            lastFarmTry = now
            local fm = Config.FarmModeIdx
            if fm == 1 then
                sendRequest("solo", 1)
            elseif fm == 2 then
                sendRequest("solo", 2)
            elseif fm == 3 then
                sendRequest("solo", 3)
            else
                sendRequest("quick")
            end
        end

        task.wait(1.0)
    end
end)

-- 3) Anti-AFK
track(LocalPlayer.Idled:Connect(function()
    if not running or not Config.AntiAFK then return end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end))

-- 4) Movement (WalkSpeed & JumpPower)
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

-- 5) Per-map Auto Run on Rejoin (locked strictly to THIS_GAME_ID)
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

local oldGui = guiParent:FindFirstChild("Nongfinland_TLB_Hub")
if oldGui then pcall(function() oldGui:Destroy() end) end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "Nongfinland_TLB_Hub"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = guiParent

-- Palette (Deep Space)
local C = {
    Bg       = Color3.fromRGB(13, 16, 26),
    Panel    = Color3.fromRGB(20, 25, 40),
    Card     = Color3.fromRGB(27, 34, 54),
    CardHi   = Color3.fromRGB(36, 46, 72),
    Accent   = Color3.fromRGB(96, 165, 250),
    AccentDk = Color3.fromRGB(37, 99, 235),
    Green    = Color3.fromRGB(52, 211, 153),
    Red      = Color3.fromRGB(248, 113, 113),
    Amber    = Color3.fromRGB(251, 191, 36),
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

-- Draggable Floating Toggle Pill ("NF")
local FloatBtn = Instance.new("TextButton")
FloatBtn.Name = "NF_Toggle"
FloatBtn.Size = UDim2.fromOffset(48, 48)
FloatBtn.Position = UDim2.new(0, 16, 0.5, -24)
FloatBtn.BackgroundColor3 = C.AccentDk
FloatBtn.Text = "NF"
FloatBtn.Font = Enum.Font.GothamBold
FloatBtn.TextSize = 18
FloatBtn.TextColor3 = C.Text
FloatBtn.AutoButtonColor = true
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

-- Header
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
TitleLbl.Size = UDim2.new(1, -110, 1, 0)
TitleLbl.Position = UDim2.fromOffset(14, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Text = "Nongfinland  ·  Thai Letters Battle"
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

-- Make frame draggable helper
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

-- Live Status Banner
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
StatusLbl.Text = "กำลังโหลดพจนานุกรม..."
StatusLbl.Parent = StatusBar

-- Tabs Bar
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

    track(btn.MouseButton1Click:Connect(function()
        selectTab(name)
    end))
    return page
end

-- UI Control Builders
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
    btn.TextColor3 = C.Bg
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
    lbl.Size = UDim2.new(0.48, 0, 1, 0)
    lbl.Position = UDim2.fromOffset(10, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = title
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 13
    lbl.TextColor3 = C.Text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.48, -12, 0, 24)
    btn.Position = UDim2.new(0.52, 4, 0.5, -12)
    btn.BackgroundColor3 = C.CardHi
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.TextColor3 = C.Accent
    btn.Parent = row
    corner(btn, 6)

    local idx = defaultIdx
    local function render()
        btn.Text = tostring(options[idx])
    end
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
    local function render()
        lbl.Text = title
        valLbl.Text = tostring(val)
    end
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
-- BUILD TABS
-- ============================================================================
local tabAnswer = createTab("Answer", "ตอบออโต้")
local tabFarm   = createTab("Farm",   "ฟาร์ม/ห้อง")
local tabPlayer = createTab("Player", "ตัวช่วย")
local tabSet    = createTab("Set",    "ตั้งค่า")

-- TAB 1: AUTO ANSWER
addSection(tabAnswer, "ระบบตอบคำถามอัตโนมัติ")
addToggle(tabAnswer, "Auto Answer (ตอบคำถามออโต้)", Config.AutoAnswer, function(v)
    Config.AutoAnswer = v
    refreshStatusUI()
end)
addToggle(tabAnswer, "100% Verified (เช็คเซิร์ฟเวอร์ก่อนส่ง ถูกตลอด)", Config.VerifiedMode, function(v)
    Config.VerifiedMode = v
end)
addCycle(tabAnswer, "แนวทางการเลือกคำ", STRATEGIES, Config.Strategy, function(i)
    Config.Strategy = i
end)
addCycle(tabAnswer, "ความเร็วการส่ง", { "0.30s (ไวสุด)", "0.50s (เร็ว)", "0.85s (เนียน)", "1.40s (ช้ามาก)" }, Config.DelayIdx, function(i)
    Config.DelayIdx = i
end)
addToggle(tabAnswer, "Random Jitter (สุ่มจังหวะให้เหมือนคน)", Config.RandomJitter, function(v)
    Config.RandomJitter = v
end)
addCycle(tabAnswer, "จำกัดจำนวนคำต่อรอบ", { "ไม่จำกัด", "15 คำ", "25 คำ", "40 คำ" }, Config.MaxWordsIdx, function(i)
    Config.MaxWordsIdx = i
end)
addToggle(tabAnswer, "Anti-Stun (รออัตโนมัติตอนโดนแกล้ง)", Config.AntiStun, function(v)
    Config.AntiStun = v
end)
addToggle(tabAnswer, "Auto-Learn (จำคำใหม่จากผู้เล่นอื่น)", Config.AutoLearn, function(v)
    Config.AutoLearn = v
end)

addSection(tabAnswer, "คำแนะนำสด (คลิกเพื่อส่งทันที)")
local SugBox = Instance.new("Frame")
SugBox.Size = UDim2.new(1, 0, 0, 74)
SugBox.BackgroundColor3 = C.Card
SugBox.Parent = tabAnswer
corner(SugBox, 8)

local SugGrid = Instance.new("UIGridLayout")
SugGrid.CellSize = UDim2.new(0.25, -6, 0, 28)
SugGrid.CellPadding = UDim2.fromOffset(5, 5)
SugGrid.Parent = SugBox

local SugPad = Instance.new("UIPadding")
SugPad.PaddingTop = UDim.new(0, 6)
SugPad.PaddingLeft = UDim.new(0, 6)
SugPad.PaddingRight = UDim.new(0, 6)
SugPad.Parent = SugBox

-- TAB 2: FARM & MATCH
addSection(tabFarm, "ฟาร์มเหรียญ & XP อัตโนมัติ (AFK)")
addToggle(tabFarm, "Auto Play Loop (เล่นวนอัตโนมัติ)", Config.AutoFarm, function(v)
    Config.AutoFarm = v
    toast(v and "เปิดฟาร์มวนอัตโนมัติแล้ว" or "ปิดฟาร์มวนแล้ว")
end)
addCycle(tabFarm, "โหมดฟาร์ม", FARM_MODES, Config.FarmModeIdx, function(i)
    Config.FarmModeIdx = i
end)

addSection(tabFarm, "รับรางวัลอัตโนมัติ")
addToggle(tabFarm, "Auto Claim ของขวัญทุก 5 นาที", Config.AutoClaimGift, function(v)
    Config.AutoClaimGift = v
end)
addToggle(tabFarm, "Auto Claim ล็อกอินรายวัน", Config.AutoClaimLogin, function(v)
    Config.AutoClaimLogin = v
end)
addButton(tabFarm, "รับรางวัลทั้งหมดตอนนี้ (Gift + Login)", C.Green, function()
    sendRequest("loginClaim")
    sendRequest("gift")
    toast("ส่งคำขอรับรางวัลแล้ว")
end)

addSection(tabFarm, "คำสั่งห้องเกมด่วน")
addButton(tabFarm, "Quick Join (เข้าโต๊ะว่างทันที)", C.AccentDk, function()
    sendRequest("quick")
end)
addButton(tabFarm, "เริ่มโหมด Solo (บอทง่าย)", C.CardHi, function()
    sendRequest("solo", 1)
end)
addButton(tabFarm, "เริ่มโหมด Solo (บอทกลาง)", C.CardHi, function()
    sendRequest("solo", 2)
end)
addButton(tabFarm, "เริ่มโหมด Solo (บอทยาก)", C.CardHi, function()
    sendRequest("solo", 3)
end)
addButton(tabFarm, "เริ่ม Daily Challenge", C.CardHi, function()
    sendRequest("startDaily")
end)
addButton(tabFarm, "เติมบอทเข้าโต๊ะ (Fill Bots)", C.CardHi, function()
    sendRequest("fillBots", 1)
end)
addButton(tabFarm, "ออกจากโต๊ะ / ออกจาก Solo", C.Red, function()
    sendRequest("leave")
    sendRequest("quitSolo")
end)

-- TAB 3: BOOSTS & PLAYER
addSection(tabPlayer, "ใช้ Boost ที่มีอยู่แล้วอัตโนมัติ (ไม่เด้งซื้อ Robux)")
addToggle(tabPlayer, "Auto Use x2 แต้ม (ใช้เฉพาะที่มี)", Config.AutoUseX2, function(v)
    Config.AutoUseX2 = v
end)
addToggle(tabPlayer, "Auto Use เฉลย 8 คำ (ใช้เฉพาะที่มี)", Config.AutoUseReveal, function(v)
    Config.AutoUseReveal = v
end)

addSection(tabPlayer, "ตัวละคร & ป้องกันหลุด")
addToggle(tabPlayer, "Anti-AFK (กันเตะตอนยืนเฉย 20 นาที)", Config.AntiAFK, function(v)
    Config.AntiAFK = v
end)
addStepper(tabPlayer, "ความเร็วเดิน (WalkSpeed)", 16, 80, 4, Config.WalkSpeed, function(v)
    Config.WalkSpeed = v
end)
addStepper(tabPlayer, "แรงกระโดด (JumpPower)", 50, 150, 10, Config.JumpPower, function(v)
    Config.JumpPower = v
end)

-- TAB 4: SETTINGS
addSection(tabSet, "ตั้งค่า Hub")
addToggle(tabSet, "Auto Run ตอนรีจอยน์แมพนี้ (ล็อกเฉพาะ TLB)", Config.AutoRun, function(v)
    applyAutoRun(v)
    toast(v and "เปิด Auto Run เฉพาะแมพนี้แล้ว" or "ปิด Auto Run แล้ว")
end)
addButton(tabSet, "ล้างแคชคำที่ถูกปฏิเสธ (Reset Blacklist)", C.CardHi, function()
    table.clear(Blacklist)
    toast("ล้าง Blacklist เรียบร้อย")
end)
addButton(tabSet, "ปิดสคริปต์ทั้งหมด (Unload Hub)", C.Red, function()
    if getgenv().NongfinlandTLBCleanup then
        getgenv().NongfinlandTLBCleanup()
    end
end)

-- Wire live UI callbacks
refreshStatusUI = function()
    if not running or not StatusLbl then return end
    local lettersStr = (#Match.letters > 0) and table.concat(Match.letters, " ") or "-"
    StatusLbl.Text = string.format(
        "%s  |  รอบ %d/%d [%s]  |  ถูก %d คำ (+%d แต้ม)",
        DictStatus, Match.round, Match.rounds, lettersStr, Match.okCount, Match.totalPts
    )
end

refreshSuggestionsUI = function(list)
    if not running or not SugBox then return end
    for _, ch in ipairs(SugBox:GetChildren()) do
        if ch:IsA("TextButton") then ch:Destroy() end
    end
    if not list or #list == 0 then return end
    local count = math.min(#list, 8)
    for i = 1, count do
        local w = list[i]
        local b = Instance.new("TextButton")
        b.BackgroundColor3 = C.CardHi
        b.Text = w
        b.Font = Enum.Font.GothamMedium
        b.TextSize = 11
        b.TextColor3 = C.Text
        b.TextTruncate = Enum.TextTruncate.AtEnd
        b.Parent = SugBox
        corner(b, 6)
        track(b.MouseButton1Click:Connect(function()
            if not Match.usedWords[w] then
                Match.usedWords[w] = true
                sendWordRaw(w)
                b.BackgroundColor3 = C.Green
                b.TextColor3 = C.Bg
            end
        end))
    end
end

-- Toggle visibility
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

-- Cleanup handle
getgenv().NongfinlandTLBCleanup = function()
    running = false
    Match.roundToken = Match.roundToken + 1
    for _, c in ipairs(conns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(conns)
    if ScreenGui then
        pcall(function() ScreenGui:Destroy() end)
    end
    getgenv().NongfinlandTLBCleanup = nil
end

selectTab("Answer")
refreshStatusUI()
hookRemotes()
toast("โหลด Nongfinland · Thai Letters Battle สำเร็จ! (RightShift ซ่อน/เปิด)")
