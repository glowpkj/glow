-- Glow | Volleyball 4.2
-- Air Movement: steer with normal WASD input while the game's jump/spike state is active.

local Game = {}
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Player = Players.LocalPlayer
local RENDER_NAME = "Glow_Volleyball42_AirSystems"
local controller

local function findCharacterActions()
    local character = Player.Character
    if not character then return nil, "Character not available" end
    local characterScript = character:FindFirstChild("CharacterScript")
    if not characterScript then return nil, "CharacterScript not found" end
    local module = characterScript:FindFirstChild("CharacterActions")
    if not module or not module:IsA("ModuleScript") then return nil, "CharacterActions ModuleScript not found" end
    local ok, actions = pcall(require, module)
    if not ok then return nil, tostring(actions) end
    return actions
end

local nextZIndex = 20
local function create(className, props, parent)
    local object = Instance.new(className)
    if object:IsA("GuiObject") then
        nextZIndex += 1
        object.ZIndex = nextZIndex
    end
    for key, value in pairs(props) do
        if key ~= "ZIndex" then object[key] = value end
    end
    object.Parent = parent
    return object
end

local function addCard(parent, name, description, y)
    local card = create("Frame", {
        Name = name:gsub("%s+", "") .. "Card",
        Position = UDim2.fromOffset(18, y),
        Size = UDim2.new(1, -36, 0, 68),
        BackgroundColor3 = Color3.fromRGB(21, 22, 27),
        BorderSizePixel = 0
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
        TextXAlignment = Enum.TextXAlignment.Left
    }, card)
    create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(15, 33),
        Size = UDim2.new(1, -30, 0, 20),
        Font = Enum.Font.Gotham,
        Text = description,
        TextColor3 = Color3.fromRGB(150, 152, 160),
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left
    }, card)
    return card
end

local function addToggle(card, callback, defaultValue)
    local toggle = create("TextButton", {
        Name = "Toggle",
        Size = UDim2.fromOffset(42, 23),
        Position = UDim2.new(1, -58, 0.5, -11),
        BackgroundColor3 = Color3.fromRGB(55, 56, 63),
        Text = "",
        AutoButtonColor = false
    }, card)
    create("UICorner", {CornerRadius = UDim.new(1, 0)}, toggle)
    local knob = create("Frame", {
        Size = UDim2.fromOffset(17, 17),
        Position = UDim2.fromOffset(3, 3),
        BackgroundColor3 = Color3.fromRGB(245, 245, 248),
        BorderSizePixel = 0
    }, toggle)
    create("UICorner", {CornerRadius = UDim.new(1, 0)}, knob)

    local enabled = defaultValue == true
    local function setEnabled(value)
        enabled = value
        TweenService:Create(toggle, TweenInfo.new(0.2, Enum.EasingStyle.Quint), {
            BackgroundColor3 = enabled and Color3.fromRGB(185, 230, 195) or Color3.fromRGB(55, 56, 63)
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.2, Enum.EasingStyle.Quint), {
            Position = enabled and UDim2.fromOffset(22, 3) or UDim2.fromOffset(3, 3),
            BackgroundColor3 = enabled and Color3.fromRGB(20, 35, 24) or Color3.fromRGB(245, 245, 248)
        }):Play()
        callback(enabled)
    end
    toggle.Activated:Connect(function() setEnabled(not enabled) end)
    return setEnabled
end

function Game.Start(UI)
    Game.Destroy()
    assert(type(UI) == "table" and UI.Content, "[Glow] V5 UI library export missing Content")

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
        TextXAlignment = Enum.TextXAlignment.Left
    }, content)
    create("TextLabel", {
        Position = UDim2.fromOffset(22, 43),
        Size = UDim2.new(1, -44, 0, 20),
        BackgroundTransparency = 1,
        Text = "MOVEMENT",
        TextColor3 = Color3.fromRGB(150, 152, 160),
        TextSize = 11,
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left
    }, content)

    controller = {
        airMovement = false,
        airFacing = false,
        facingActive = false,
        previousAutoRotate = nil,
        connections = {}
    }

    local facingCard = addCard(content, "Air Facing", "Face the camera direction while airborne; cursor stays free.", 78)
    addToggle(facingCard, function(value)
        controller.airFacing = value
        if not value and controller.facingActive then
            local character = Player.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if humanoid and controller.previousAutoRotate ~= nil then humanoid.AutoRotate = controller.previousAutoRotate end
            controller.facingActive = false
            controller.previousAutoRotate = nil
        end
    end)

    local movementCard = addCard(content, "Air Movement", "Use W / A / S / D to steer while airborne in spike state.", 154)
    addToggle(movementCard, function(value)
        controller.airMovement = value
    end)

    local jumpCard = addCard(content, "Native Jump", "Call the game's original CharacterActions:Jump().", 230)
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
        AutoButtonColor = true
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

    local infoCard = addCard(content, "CharacterActions", "Inspect the original jump state in the developer console.", 306)
    local inspect = create("TextButton", {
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
        AutoButtonColor = true
    }, infoCard)
    create("UICorner", {CornerRadius = UDim.new(0, 8)}, inspect)
    table.insert(controller.connections, inspect.Activated:Connect(function()
        local actions, err = findCharacterActions()
        if not actions then warn("[Glow] " .. tostring(err)) return end
        print("[Glow] Jumped:", actions.State and actions.State.Jumped)
        print("[Glow] Ready:", actions.State and actions.State.Ready)
        print("[Glow] Dived:", actions.State and actions.State.Dived)
    end))

    RunService:UnbindFromRenderStep(RENDER_NAME)
    RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Character.Value + 1, function()
        if not controller then return end
        local actions = findCharacterActions()
        local character = Player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local airborneSpike = actions and actions.State and actions.State.Jumped == true

        if not character or not humanoid or not root or not airborneSpike then
            if controller.facingActive then
                if humanoid and controller.previousAutoRotate ~= nil then humanoid.AutoRotate = controller.previousAutoRotate end
                controller.facingActive = false
                controller.previousAutoRotate = nil
            end
            return
        end

        -- Air Facing: camera yaw only. Mouse remains unlocked.
        if controller.airFacing then
            local camera = workspace.CurrentCamera
            if camera then
                local look = camera.CFrame.LookVector
                local direction = Vector3.new(look.X, 0, look.Z)
                if direction.Magnitude > 0.001 then
                    direction = direction.Unit
                    if not controller.facingActive then
                        controller.facingActive = true
                        controller.previousAutoRotate = humanoid.AutoRotate
                        humanoid.AutoRotate = false
                    end
                    root.CFrame = CFrame.lookAt(root.Position, root.Position + direction)
                end
            end
        elseif controller.facingActive then
            if controller.previousAutoRotate ~= nil then humanoid.AutoRotate = controller.previousAutoRotate end
            controller.facingActive = false
            controller.previousAutoRotate = nil
        end

        -- Air Movement: re-apply the normal control vector during the game's
        -- Jumped state. MoveDirection is generated by the player's WASD controls.
        -- No mouse lock, camera lock, or forced vertical velocity.
        if controller.airMovement then
            local moveDirection = humanoid.MoveDirection
            if moveDirection.Magnitude > 0.05 then
                humanoid:Move(moveDirection, false)
            end
        end
    end)
end

function Game.Destroy()
    RunService:UnbindFromRenderStep(RENDER_NAME)
    if controller then
        local character = Player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if controller.facingActive and humanoid and controller.previousAutoRotate ~= nil then
            humanoid.AutoRotate = controller.previousAutoRotate
        end
        for _, connection in ipairs(controller.connections or {}) do pcall(function() connection:Disconnect() end) end
        controller = nil
    end
end

return Game
