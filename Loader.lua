--[[
    Nongfinland — Multi-Game Loader

    1) Upload these files to the root of your public GitHub repo (finlandsikibidee-ux/nf):
         Loader.lua
         Saimai.lua
         ThaiLettersBattle.lua
         UntitledBoxingGame.lua
         AnimePixelLegends.lua
    2) In your executor, always run this single command:

         loadstring(game:HttpGet("https://raw.githubusercontent.com/finlandsikibidee-ux/nf/main/Loader.lua"))()

    The loader scans game.PlaceId / game.GameId and loads ONLY the matching game's script.
]]

local BASE_URL   = "https://raw.githubusercontent.com/finlandsikibidee-ux/nf/main/"
local LOADER_URL = BASE_URL .. "Loader.lua"

local ROUTES = {
    places = {
        [94073499984480]  = { name = "Saimai Town",           file = "Saimai.lua" },
        [126700219837221] = { name = "Thai Letters Battle",   file = "ThaiLettersBattle.lua" },
        [13621938427]     = { name = "Untitled Boxing Game",  file = "UntitledBoxingGame.lua" },
        [127888232241302] = { name = "Anime Pixel Legends",   file = "AnimePixelLegends.lua" },
    },
    games = {
        [10780708770] = { name = "Saimai Town",          file = "Saimai.lua" },
        [10773082965] = { name = "Thai Letters Battle",  file = "ThaiLettersBattle.lua" },
        [4730278139]  = { name = "Untitled Boxing Game", file = "UntitledBoxingGame.lua" },
        [10774764208] = { name = "Anime Pixel Legends",  file = "AnimePixelLegends.lua" },
    },
}

local function toast(msg)
    warn("[Nongfinland] " .. msg)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "Nongfinland",
            Text = msg,
            Duration = 8,
        })
    end)
end

local route = ROUTES.places[game.PlaceId] or ROUTES.games[game.GameId]
if not route then
    toast(string.format("Unsupported map (PlaceId: %d | GameId: %d)", game.PlaceId, game.GameId))
    return
end

local targetUrl = BASE_URL .. route.file .. "?t=" .. tostring(os.time())
local body, lastErr

for attempt = 1, 3 do
    local ok, res = pcall(function()
        return game:HttpGet(targetUrl, true)
    end)
    if ok and type(res) == "string" and #res >= 64 and res:sub(1, 1) ~= "<" then
        body = res
        break
    end
    lastErr = res
    if attempt < 3 then
        task.wait(0.5)
    end
end

if not body then
    toast("Fetch failed: " .. route.file .. " (" .. tostring(lastErr) .. ")")
    return
end

-- Expose loader URL so each game's per-map Auto Run re-enters Loader.lua
getgenv().NongfinlandLoaderUrl = LOADER_URL
getgenv().NongfinlandSource    = targetUrl

local chunk, compileErr = loadstring(body, "Nongfinland_" .. route.name)
if not chunk then
    toast("Compile error: " .. tostring(compileErr))
    return
end

local ran, runErr = pcall(chunk)
if not ran then
    toast("Runtime error: " .. tostring(runErr))
    return
end

print("[Nongfinland] loaded " .. route.name .. " from " .. targetUrl)
