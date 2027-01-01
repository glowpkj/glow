--// GLOW | AUTO GAME DISPATCHER
--// Routes each Roblox PlaceId to its own isolated game module.

local BASE = "https://raw.githubusercontent.com/glowpkj/glow/main/"

local GAME_MODULES = {
    [113723817894570] = {
        name = "8 Ball Royal",
        module = "games/eightballpool.lua",
    },

    [2753915549] = {
        name = "Blox Fruits",
        module = "games/bloxfruits.lua",
    },

    -- Add each future game here:
    -- [PLACE_ID] = { name = "Game name", module = "games/module.lua" },
}

local function fetchModule(path)
    local source = game:HttpGet(BASE .. path .. "?v=" .. tostring(os.time()))
    local chunk, compileError = loadstring(source)
    assert(chunk, "[Glow] Compile error in " .. path .. ": " .. tostring(compileError))
    return chunk()
end

local placeId = game.PlaceId
local selected = GAME_MODULES[placeId]

local ok, err = pcall(function()
    local UI = fetchModule("library/ui.lua")
    assert(type(UI) == "table" and UI.Gui and UI.Content,
        "[Glow] UI library failed to initialize")
    print(("[Glow] UI Library Version: v%s"):format(tostring(UI.Version or "unknown")))

    if not selected then
        local title = UI.Content:FindFirstChild("BrandTitle")
        local subtitle = UI.Content:FindFirstChild("BrandSubtitle")
        if title then title.Text = "GLOW" end
        if subtitle then subtitle.Text = "UNSUPPORTED GAME · " .. tostring(placeId) end
        warn("[Glow] No game module registered for PlaceId:", placeId)
        return
    end

    print(("[Glow] Game detected: %s | PlaceId: %d"):format(selected.name, placeId))

    local Game = fetchModule(selected.module)
    assert(type(Game) == "table" and type(Game.Start) == "function",
        "[Glow] Invalid game module: " .. selected.module)

    Game.Start(UI)
    print("[Glow] Loaded:", selected.name)
end)

if not ok then
    warn("[Glow] Loader error:", tostring(err))
end
