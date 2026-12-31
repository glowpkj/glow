-- Glow | Volleyball 4.2
-- Game-specific controls mount inside the supplied Glow V5 frontend.

local Game = {}
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Player = Players.LocalPlayer
local RENDER_NAME = "Glow_Volleyball42_AirFacing"
local controller

local function findCharacterActions()
    local character = Player.Character
    if not character then return nil, "Character not available" end

    local characterScript = character:FindFirstChild("CharacterScript")
    if not characterScript then return nil, "CharacterScript not found in character" end

    local module = characterScript:FindFirstChild("CharacterActions")
    if not module or not module:IsA("ModuleScript") then
        return nil, "CharacterActions ModuleScript not found"
    end

    local ok, actions = pcall(require, module)
    if not ok then return nil, tostring(actions) end
    return actions
end

local function create(className, props, parent)
    local object = Instance.new(className)
    for key, value in pairs(props) do object[key] = value end
    object.Parent = parent
    return object
end

local function addCard(parent, name, description, y)
    local card = create("Frame", {
        Name = name,
        Position = UDim2.fromOffset(18, y),
        Size = UDim2.new(1, -36, 0, 68),
        BackgroundColor3 = Color3.fromRGB(21, 22, 27),
        BorderSizePixel = 0,
    }, parent)
    create("UICorner", {CornerRadius = UDim.new(0, 11)}, card)

    create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(15, 9),
        Size = UDim2.new(1, -90, 0, 23),
        Font = Enum.Font.GothamMedium,
        Text = name,
        TextColor3 = Color3.fromRGB(245, 245, 248),
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, card)

    create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(15, 33),
        Size = UDim2.new(1, -30, 0, 20),
        Font = Enum.Font.Gotham,
        Text = description,
        TextColor3 = Color3.fromRGB(150, 152, 160),
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, card)

    return card
end

local function addToggle(card, callback)
    local toggle = create("TextButton", {
        Name = "Toggle",
        Size = UDim2.fromOffset(42, 23),
        Position = UDim2.new(1, -58, 0.5, -11),
        BackgroundColor3 = Color3.fromRGB(55, 56, 63),
        Text = "",
        AutoButtonColor = false,
    }, card)
    create("UICorner", {CornerRadius = UDim.new(1, 0)}, toggle)

    local knob = create("Frame", {
        Size = UDim2.fromOffset(17, 17),
        Position = UDim2.fromOffset(3, 3),
        BackgroundColor3 = Color3.fromRGB(245, 245, 248),
        BorderSizePixel = 0,
    }, toggle)
    create("UICorner", {CornerRadius = UDim.new(1, 0)}, knob)

    local enabled = false
    local function setEnabled(value)
        enabled = value
        local targetPosition = enabled and UDim2.fromOffset(22, 3) or UDim2.fromOffset(3, 3)
        local targetColor = enabled and Color3.fromRGB(185, 230, 195) or Color3.fromRGB(55, 56, 63)
        game:GetService("TweenService"):Create(toggle, TweenInfo.new(0.2), {BackgroundColor3 = targetColor}):Play()
        game:GetService("TweenService"):Create(knob, TweenInfo.new(0.2), {Position = targetPosition}):Play()
        callback(enabled)
    end

    toggle.Activated:Connect(function() setEnabled(not enabled) end)
    return setEnabled
end

function Game.Start(UI)
    Game.Destroy()

    assert(type(UI) == "table" and UI.Content, "[Glow] Invalid UI library export")
    local content = UI.Content

    local title = create("TextLabel", {
        Name = "GameTitle",
        Position = UDim2.fromOffset(22, 15),
        Size = UDim2.new(1, -44, 0, 25),
        BackgroundTransparency = 1,
        Text = "VOLLEYBALL 4.2",
        TextColor3 = Color3.fromRGB(245, 245, 248),
        TextSize = 17,
        Font = Enum.Font.GothamSemibold,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, content)

    local subtitle = create("TextLabel", {
        Position = UDim2.fromOffset(22, 43),
        Size = UDim2.new(1, -44, 0, 20),
        BackgroundTransparency = 1,
        Text = "Movement",
        TextColor3 = Color3.fromRGB(150, 152, 160),
        TextSize = 12,
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, content)

    local facingCard = addCard(content, "Air Facing", "Rotate toward camera while airborne; mouse stays free.", 82)

    controller = {enabled = false, active = false, connections = {}}

    local function stopFacing()
        if not controller or not controller.active then return end
        controller.active = false
        local character = Player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid and controller.previousAutoRotate ~= nil then
            humanoid.AutoRotate = controller.previousAutoRotate
        end
        controller.previousAutoRotate = nil
    end

    addToggle(facingCard, function(enabled)
        if controller then
            controller.enabled = enabled
            if not enabled then stopFacing() end
        end
    end)

    local jumpCard = addCard(content, "Native Jump", "Call the game's own CharacterActions:Jump().", 160)
    local jumpButton = create("TextButton", {
        Name = "TestJump",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -16, 0.5, 0),
        Size = UDim2.fromOffset(82, 30),
        BackgroundColor3 = Color3.fromRGB(43, 44, 51),
        BorderSizePixel = 0,
        Text = "JUMP",
        TextColor3 = Color3.fromRGB(245, 245, 248),
        TextSize = 11,
        Font = Enum.Font.GothamSemibold,
        AutoButtonColor = true,
    }, jumpCard)
    create("UICorner", {CornerRadius = UDim.new(0, 8)}, jumpButton)

    table.insert(controller.connections, jumpButton.Activated:Connect(function()
        local actions, err = findCharacterActions()
        if not actions or type(actions.Jump) ~= "function" then
            warn("[Glow] Native jump unavailable: " .. tostring(err))
            return
        end
        local ok, failure = pcall(function() actions:Jump() end)
        if not ok then warn("[Glow] Jump failed: " .. tostring(failure)) end
    end))

    local diagnosticCard = addCard(content, "CharacterActions", "Print module/state details for movement mapping.", 238)
    local inspectButton = create("TextButton", {
        Name = "Inspect",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -16, 0.5, 0),
        Size = UDim2.fromOffset(82, 30),
        BackgroundColor3 = Color3.fromRGB(43, 44, 51),
        BorderSizePixel = 0,
        Text = "INSPECT",
        TextColor3 = Color3.fromRGB(245, 245, 248),
        TextSize = 10,
        Font = Enum.Font.GothamSemibold,
        AutoButtonColor = true,
    }, diagnosticCard)
    create("UICorner", {CornerRadius = UDim.new(0, 8)}, inspectButton)

    table.insert(controller.connections, inspectButton.Activated:Connect(function()
        local actions, err = findCharacterActions()
        if not actions then warn("[Glow] " .. tostring(err)) return end
        print("[Glow] CharacterActions keys:")
        for key, value in pairs(actions) do
            print("  ", key, typeof(value))
        end
        print("[Glow] State:")
        if actions.State then
            for key, value in pairs(actions.State) do
                print("  ", key, typeof(value), value)
            end
        end
    end))

    RunService:UnbindFromRenderStep(RENDER_NAME)
    RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Character.Value + 1, function()
        if not controller or not controller.enabled then stopFacing() return end

        local actions = findCharacterActions()
        local character = Player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")

        if not actions or not humanoid or not root or not actions.State or actions.State.Jumped ~= true then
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

        -- Keep cursor unlocked. This only changes the character's yaw.
        UserInputService.MouseBehavior = Enum.MouseBehavior.Default
        UserInputService.MouseIconEnabled = true
        root.CFrame = CFrame.lookAt(root.Position, root.Position + direction)
    end)
end

function Game.Destroy()
    RunService:UnbindFromRenderStep(RENDER_NAME)
    if controller then
        controller.enabled = false
        if controller.active then
            local character = Player.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if humanoid and controller.previousAutoRotate ~= nil then
                humanoid.AutoRotate = controller.previousAutoRotate
            end
        end
        for _, connection in ipairs(controller.connections or {}) do
            pcall(function() connection:Disconnect() end)
        end
        controller = nil
    end
end

return Game
