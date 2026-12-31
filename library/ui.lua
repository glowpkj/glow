-- Glow UI | Minimal reusable frontend library
-- API: CreateWindow, CreateTab, AddButton, AddToggle, Destroy

local UI = {}

local function make(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

function UI.CreateWindow(options)
    options = options or {}
    local player = game:GetService("Players").LocalPlayer
    local playerGui = player:WaitForChild("PlayerGui")

    local parent = playerGui
    if typeof(gethui) == "function" then
        local ok, customGui = pcall(gethui)
        if ok and customGui then parent = customGui end
    end

    local old = parent:FindFirstChild("GlowUI")
    if old then old:Destroy() end

    local gui = make("ScreenGui", {
        Name = "GlowUI",
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    }, parent)

    local main = make("Frame", {
        Name = "Main",
        Size = UDim2.fromOffset(420, 300),
        Position = UDim2.new(0.5, -210, 0.5, -150),
        BackgroundColor3 = Color3.fromRGB(18, 18, 21),
        BorderSizePixel = 0,
    }, gui)
    make("UICorner", {CornerRadius = UDim.new(0, 12)}, main)
    make("UIStroke", {Color = Color3.fromRGB(55, 55, 62), Thickness = 1}, main)

    local header = make("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, 54),
        BackgroundColor3 = Color3.fromRGB(25, 25, 29),
        BorderSizePixel = 0,
    }, main)
    make("UICorner", {CornerRadius = UDim.new(0, 12)}, header)

    make("TextLabel", {
        Name = "Title",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(16, 7),
        Size = UDim2.new(1, -60, 0, 22),
        Font = Enum.Font.GothamSemibold,
        Text = options.Title or "Glow",
        TextColor3 = Color3.fromRGB(245, 245, 248),
        TextSize = 16,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, header)

    make("TextLabel", {
        Name = "Subtitle",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(16, 29),
        Size = UDim2.new(1, -60, 0, 16),
        Font = Enum.Font.Gotham,
        Text = options.Subtitle or "",
        TextColor3 = Color3.fromRGB(145, 145, 155),
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, header)

    local close = make("TextButton", {
        Name = "Close",
        Position = UDim2.new(1, -38, 0, 12),
        Size = UDim2.fromOffset(26, 26),
        BackgroundColor3 = Color3.fromRGB(48, 48, 55),
        BorderSizePixel = 0,
        Font = Enum.Font.GothamSemibold,
        Text = "×",
        TextColor3 = Color3.fromRGB(235, 235, 240),
        TextSize = 18,
        AutoButtonColor = true,
    }, header)
    make("UICorner", {CornerRadius = UDim.new(1, 0)}, close)

    local tabs = make("Frame", {
        Name = "Tabs",
        Position = UDim2.fromOffset(12, 66),
        Size = UDim2.new(1, -24, 0, 30),
        BackgroundTransparency = 1,
    }, main)
    make("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, tabs)

    local content = make("ScrollingFrame", {
        Name = "Content",
        Position = UDim2.fromOffset(12, 104),
        Size = UDim2.new(1, -24, 1, -116),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Color3.fromRGB(105, 105, 118),
    }, main)
    make("UIListLayout", {
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, content)

    -- Dragging is handled by the header; no external UI dependency required.
    local UserInputService = game:GetService("UserInputService")
    local dragging, dragStart, startPosition
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = main.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            main.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
        end
    end)

    local window = { _gui = gui, _tabs = tabs, _content = content, _activeTab = nil }

    function window:CreateTab(name)
        local button = make("TextButton", {
            Name = tostring(name),
            Size = UDim2.fromOffset(100, 28),
            BackgroundColor3 = Color3.fromRGB(35, 35, 41),
            BorderSizePixel = 0,
            Font = Enum.Font.GothamMedium,
            Text = tostring(name),
            TextColor3 = Color3.fromRGB(190, 190, 200),
            TextSize = 11,
        }, self._tabs)
        make("UICorner", {CornerRadius = UDim.new(0, 7)}, button)

        local page = make("Frame", {
            Name = tostring(name) .. "Page",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Visible = false,
        }, self._content)
        make("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, page)

        local tab = {_page = page, _button = button}
        function tab:AddButton(label, callback)
            local control = make("TextButton", {
                Size = UDim2.new(1, -4, 0, 38),
                BackgroundColor3 = Color3.fromRGB(34, 34, 40),
                BorderSizePixel = 0,
                Font = Enum.Font.GothamMedium,
                Text = tostring(label),
                TextColor3 = Color3.fromRGB(238, 238, 243),
                TextSize = 12,
                AutoButtonColor = true,
            }, self._page)
            make("UICorner", {CornerRadius = UDim.new(0, 8)}, control)
            control.Activated:Connect(function()
                if type(callback) == "function" then
                    local ok, err = pcall(callback)
                    if not ok then warn("[Glow UI] " .. tostring(err)) end
                end
            end)
            return control
        end

        function tab:AddToggle(label, defaultValue, callback)
            local enabled = defaultValue == true
            local control = make("TextButton", {
                Size = UDim2.new(1, -4, 0, 38),
                BackgroundColor3 = Color3.fromRGB(34, 34, 40),
                BorderSizePixel = 0,
                Font = Enum.Font.GothamMedium,
                TextColor3 = Color3.fromRGB(238, 238, 243),
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                AutoButtonColor = true,
            }, self._page)
            make("UICorner", {CornerRadius = UDim.new(0, 8)}, control)
            local function refresh()
                control.Text = string.format("   %s     [%s]", tostring(label), enabled and "ON" or "OFF")
            end
            refresh()
            control.Activated:Connect(function()
                enabled = not enabled
                refresh()
                if type(callback) == "function" then
                    local ok, err = pcall(callback, enabled)
                    if not ok then warn("[Glow UI] " .. tostring(err)) end
                end
            end)
            return control
        end

        button.Activated:Connect(function()
            if self._activeTab then
                self._activeTab._page.Visible = false
                self._activeTab._button.BackgroundColor3 = Color3.fromRGB(35, 35, 41)
                self._activeTab._button.TextColor3 = Color3.fromRGB(190, 190, 200)
            end
            self._activeTab = tab
            page.Visible = true
            button.BackgroundColor3 = Color3.fromRGB(75, 75, 92)
            button.TextColor3 = Color3.fromRGB(255, 255, 255)
        end)

        if not self._activeTab then button:Activate() end
        return tab
    end

    function window:Destroy()
        if self._gui then self._gui:Destroy() end
    end

    close.Activated:Connect(function() window:Destroy() end)
    return window
end

return UI

--// LIBRARY EXPORT
-- Expose the existing V5 interface so the loader and game modules can
-- mount game-specific controls without replacing or rebuilding the frontend.
State.Gui = Gui
State.Main = Main
State.Content = Content
State.Controls = Controls
State.Destroy = function()
    if Gui and Gui.Parent then
        Gui:Destroy()
    end
end

return State
