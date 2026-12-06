--[[
    Nongfinland — Loader

    1) Upload Nongfinland.lua somewhere public (GitHub repo / gist / pastebin raw).
    2) Put the RAW url into SRC below.
    3) In the executor run:

         loadstring(game:HttpGet("https://raw.githubusercontent.com/<you>/<repo>/main/Loader.lua"))()

    Raw URL shapes:
      GitHub repo : https://raw.githubusercontent.com/<user>/<repo>/<branch>/<path>
      GitHub gist : https://gist.githubusercontent.com/<user>/<gistid>/raw/<file>
]]

local SRC = "https://raw.githubusercontent.com/finlandsikibidee-ux/nf/main/Nongfinland.lua"

local ok, body = pcall(function()
    return game:HttpGet(SRC, true)
end)

if not ok or type(body) ~= "string" or #body < 64 then
    warn("[Nongfinland] loader: fetch failed -> " .. tostring(body))
    return
end

-- a 404 page / repo login wall comes back as HTML, not Lua
if body:sub(1, 1) == "<" then
    warn("[Nongfinland] loader: got HTML instead of Lua. Check the raw URL and that the repo is public.")
    return
end

-- tell the hub where it came from, so its Auto Run tab can re-fetch it
getgenv().NongfinlandSource = SRC

local chunk, err = loadstring(body, "Nongfinland")
if not chunk then
    warn("[Nongfinland] loader: compile error -> " .. tostring(err))
    return
end

local ran, runErr = pcall(chunk)
if not ran then
    warn("[Nongfinland] loader: runtime error -> " .. tostring(runErr))
    return
end

print("[Nongfinland] loaded from " .. SRC)
