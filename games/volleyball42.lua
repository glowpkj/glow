-- Glow | Volleyball 4.2
-- Game-specific actions stay here; reusable UI stays in library/ui.lua.

local Game = {}
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local PLAYER = Players.LocalPlayer
local RENDER_NAME = "Glow_Volleyball42_AirFacing"

local controller

local function findCharacterActions()
    local character = PLAYER.Character
    if not character then
        return nil, "Character not available"
    end

    local characterScript = character:FindFirstChild("CharacterScript")
    if not characterScript then
        return nil, "Character.CharacterScript not found"
    end

    local module = characterScript:FindFirstChild("CharacterActions")
    if not module or not module:IsA("ModuleScript") then
        return nil, "CharacterActions ModuleScript not found"
    end

    local ok, actions = pcall(require, module)
    if not ok then
        return nil, "Could not require CharacterActions: " .. tostring(actions)
    end

    return actions
end

local function getCharacterParts()
    local character = PLAYER.Character
    if not character then return end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")

    if humanoid and root then
        return character, humanoid, root
    end
end

local function stopFacing()
    if not controller or not controller.active then return end

    controller.active = false
    local _, humanoid = getCharacterParts()

    if humanoid and controller.previousAutoRotate ~= nil then
        humanoid.AutoRotate = controller.previousAutoRotate
    end

    controller.previousAutoRotate = nil
end

local function destroyController()
    if not controller then return end

    controller.enabled = false
    stopFacing()
    RunService:UnbindFromRenderStep(RENDER_NAME)

    if controller.characterConnection then
        controller.characterConnection:Disconnect()
    end

    controller = nil
end

function Game.Start(window)
    destroyController()

    controller = {
        enabled = false,
        active = false,
        previousAutoRotate = nil,
    }

    local tab = window:CreateTab("Movement")

    tab:AddButton("Testar pulo", function()
        local actions, err = findCharacterActions()
        assert(actions, err)
        assert(type(actions.Jump) == "function", "CharacterActions.Jump() unavailable")
        actions:Jump()
    end)

    tab:AddToggle("Air Facing", false, function(enabled)
        controller.enabled = enabled
        if not enabled then
            stopFacing()
        end
    end)

    tab:AddButton("Verificar módulos", function()
        local actions, err = findCharacterActions()
        if actions then
            print("[Glow] CharacterActions encontrado; Jump:", type(actions.Jump))
            print("[Glow] Estado Jumped:", actions.State and actions.State.Jumped)
        else
            warn("[Glow] " .. tostring(err))
        end
    end)

    controller.characterConnection = PLAYER.CharacterAdded:Connect(function()
        stopFacing()
    end)

    RunService:UnbindFromRenderStep(RENDER_NAME)
    RunService:BindToRenderStep(
        RENDER_NAME,
        Enum.RenderPriority.Character.Value + 1,
        function()
            if not controller or not controller.enabled then
                stopFacing()
                return
            end

            local actions = findCharacterActions()
            local _, humanoid, root = getCharacterParts()

            if not actions or not humanoid or not root then
                stopFacing()
                return
            end

            local state = actions.State
            if not state or state.Jumped ~= true then
                stopFacing()
                return
            end

            local camera = workspace.CurrentCamera
            if not camera then return end

            local look = camera.CFrame.LookVector
            local direction = Vector3.new(look.X, 0, look.Z)

            if direction.Magnitude < 0.001 then return end
            direction = direction.Unit

            if not controller.active then
                controller.active = true
                controller.previousAutoRotate = humanoid.AutoRotate
                humanoid.AutoRotate = false
            end

            -- Keep the cursor free; only rotate the character toward camera yaw.
            UserInputService.MouseBehavior = Enum.MouseBehavior.Default
            UserInputService.MouseIconEnabled = true

            local position = root.Position
            root.CFrame = CFrame.lookAt(position, position + direction)
        end
    )

    local info = window:CreateTab("Info")
    info:AddButton("Status", function()
        print("[Glow] Volleyball 4.2 module loaded.")
        print("[Glow] Air Facing:", controller and controller.enabled or false)
        print("[Glow] Mouse remains unlocked.")
    end)
end

Game.Destroy = destroyController

return Game
