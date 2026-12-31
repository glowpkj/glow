--// GLOW | 8 BALL POOL LOADER
--// Dedicated entry point. Leaves the generic loader and all other game modules untouched.

local BASE = "https://raw.githubusercontent.com/glowpkj/glow/main/"
local function loadRemote(path)
    local source = game:HttpGet(BASE .. path .. "?v=1")
    local chunk, compileError = loadstring(source)
    assert(chunk, "[Glow 8Ball] Compile error in " .. path .. ": " .. tostring(compileError))
    return chunk()
end

local ok, err = pcall(function()
    local UI = loadRemote("library/ui.lua")
    assert(type(UI) == "table" and UI.Gui and UI.Content, "[Glow 8Ball] UI library failed")

    local Game = loadRemote("games/eightballpool.lua")
    assert(type(Game) == "table" and type(Game.Start) == "function", "[Glow 8Ball] Game module invalid")

    Game.Start(UI)
    print("[Glow 8Ball] Loaded.")
end)

if not ok then
    warn("[Glow 8Ball] Loader error: " .. tostring(err))
end
