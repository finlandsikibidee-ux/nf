--[[
    Nongfinland — Multi-Game Loader

    1) Upload this folder structure to your public GitHub repo (finlandsikibidee-ux/nf):
         Loader.lua
         games/Saimai.lua
         games/SnipeForAnimals.lua
    2) In your executor, always run this single command:

         loadstring(game:HttpGet("https://raw.githubusercontent.com/finlandsikibidee-ux/nf/main/Loader.lua"))()

    The loader scans game.PlaceId / game.GameId and loads ONLY the matching game's script.
]]

local BASE_URL   = "https://raw.githubusercontent.com/finlandsikibidee-ux/nf/main/"
local LOADER_URL = BASE_URL .. "Loader.lua"

local ROUTES = {
    places = {
        [94073499984480]  = { name = "Saimai Town",       file = "games/Saimai.lua" },
        [134649509355224] = { name = "Snipe For Animals", file = "games/SnipeForAnimals.lua" },
    },
    games = {
        [10780708770] = { name = "Saimai Town",       file = "games/Saimai.lua" },
        [10776692342] = { name = "Snipe For Animals", file = "games/SnipeForAnimals.lua" },
    },
}

local route = ROUTES.places[game.PlaceId] or ROUTES.games[game.GameId]
if not route then
    local msg = string.format(
        "Unsupported map (PlaceId: %d | GameId: %d)",
        game.PlaceId,
        game.GameId
    )
    warn("[Nongfinland] " .. msg)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "Nongfinland",
            Text = msg,
            Duration = 8,
        })
    end)
    return
end

local targetUrl = BASE_URL .. route.file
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
    warn("[Nongfinland] loader: fetch failed for " .. route.name .. " -> " .. tostring(lastErr))
    return
end

-- Expose loader URL so each game's per-map Auto Run re-enters Loader.lua
getgenv().NongfinlandLoaderUrl = LOADER_URL
getgenv().NongfinlandSource    = targetUrl

local chunk, compileErr = loadstring(body, "Nongfinland_" .. route.name)
if not chunk then
    warn("[Nongfinland] loader: compile error -> " .. tostring(compileErr))
    return
end

local ran, runErr = pcall(chunk)
if not ran then
    warn("[Nongfinland] loader: runtime error -> " .. tostring(runErr))
    return
end

print("[Nongfinland] loaded " .. route.name .. " from " .. targetUrl)
