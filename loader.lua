-- Glow | Loader
-- Execute this file in a Roblox Lua executor.
-- Keep this loader small: UI and game logic live in separate files.

local BASE_URL = "https://raw.githubusercontent.com/glowpkj/glow/main"

local function fetchModule(path)
    local url = BASE_URL .. "/" .. path
    local source = game:HttpGet(url)
    local chunk, loadError = loadstring(source)
    assert(chunk, ("[Glow] Failed to compile %s: %s"):format(path, tostring(loadError)))
    return chunk()
end

local ok, err = pcall(function()
    local UI = fetchModule("library/ui.lua")
    local Game = fetchModule("games/volleyball42.lua")

    assert(type(UI) == "table" and type(UI.CreateWindow) == "function", "[Glow] Invalid UI library")
    assert(type(Game) == "table" and type(Game.Start) == "function", "[Glow] Invalid game module")

    local window = UI.CreateWindow({
        Title = "Glow",
        Subtitle = "Volleyball 4.2",
    })

    Game.Start(window)
end)

if not ok then
    warn("[Glow] Loader error: " .. tostring(err))
end
