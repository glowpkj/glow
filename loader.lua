-- Glow | Generic Loader
-- Loads only the reusable frontend. Game-specific modules are added separately.

local URL = "https://raw.githubusercontent.com/glowpkj/glow/main/library/ui.lua?v=4"

local ok, result = pcall(function()
    local source = game:HttpGet(URL)
    local chunk, compileError = loadstring(source)
    assert(chunk, "[Glow] UI compile error: " .. tostring(compileError))

    local UI = chunk()
    assert(type(UI) == "table" and UI.Gui and UI.Main and UI.Content,
        "[Glow] UI library did not initialize correctly")

    print("[Glow] Frontend loaded.")
    return UI
end)

if not ok then
    warn("[Glow] Loader error: " .. tostring(result))
end
