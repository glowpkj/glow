-- Glow | Volleyball 4.2
-- Game-specific actions stay here; the reusable UI stays in library/ui.lua.

local Game = {}

local function findCharacterActions()
    local player = game:GetService("Players").LocalPlayer
    local playerScripts = player:FindFirstChild("PlayerScripts")
    if not playerScripts then
        return nil, "PlayerScripts not found"
    end

    local characterScript = playerScripts:FindFirstChild("CharacterScript", true)
    if not characterScript then
        return nil, "CharacterScript not found under PlayerScripts"
    end

    local actionsModule = characterScript:FindFirstChild("CharacterActions", true)
    if not actionsModule or not actionsModule:IsA("ModuleScript") then
        return nil, "CharacterActions ModuleScript not found"
    end

    local ok, actions = pcall(require, actionsModule)
    if not ok then
        return nil, "Could not require CharacterActions: " .. tostring(actions)
    end
    return actions
end

function Game.Start(window)
    local tab = window:CreateTab("Movement")

    tab:AddButton("Testar pulo", function()
        local actions, err = findCharacterActions()
        assert(actions, err)
        assert(type(actions.Jump) == "function", "CharacterActions.Jump() unavailable")
        actions:Jump()
    end)

    tab:AddButton("Verificar módulos", function()
        local actions, err = findCharacterActions()
        if actions then
            print("[Glow] CharacterActions encontrado; Jump:", type(actions.Jump))
        else
            warn("[Glow] " .. tostring(err))
        end
    end)

    local info = window:CreateTab("Info")
    info:AddButton("Abrir console", function()
        print("[Glow] Glow carregado para Volleyball 4.2.")
        print("[Glow] Próximo módulo planejado: Auto Shiftlock.")
    end)
end

return Game
