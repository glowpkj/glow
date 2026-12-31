-- Glow | Loader
-- Loads the supplied V5 frontend library and the Volleyball 4.2 game module.

local BASE_URL = "https://raw.githubusercontent.com/glowpkj/glow/main"

local function fetchModule(path)
    local response = game:HttpGet(BASE_URL .. "/" .. path .. "?v=3")
    local chunk, compileError = loadstring(response)
    assert(chunk, ("[Glow] Compile error in %s: %s"):format(path, tostring(compileError)))
    return chunk()
end

local ok, err = pcall(function()
    local UI = fetchModule("library/ui.lua")
    assert(type(UI) == "table" and UI.Gui and UI.Content, "[Glow] UI library did not return its interface")

    local Game = fetchModule("games/volleyball42.lua")
    assert(type(Game) == "table" and type(Game.Start) == "function", "[Glow] Invalid Volleyball module")

    Game.Start(UI)
end)

if not ok then
    warn("[Glow] Loader error: " .. tostring(err))
end
