--// GLOWPKJ UI V5 | REUSABLE LIBRARY
--// Rounded panel, hover drag handle, minimize-to-square, maximize, smooth open/close.
--// Exports: Gui, Main, Content, Destroy()

local VERSION = "5.1.0"

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local Player = Players.LocalPlayer
local ENV = (getgenv and getgenv()) or _G
local GUI_NAME = "GlowPKJ_UI"

local previous = ENV.__GLOWPKJ_STATE
if previous then
    for _, connection in ipairs(previous.connections or {}) do pcall(function() connection:Disconnect() end) end
    for _, animation in pairs(previous.tweens or {}) do pcall(function() animation:Cancel() end) end
    if previous.gui then pcall(function() previous.gui:Destroy() end) end
end

local State = {connections = {}, tweens = {}, gui = nil}
ENV.__GLOWPKJ_STATE = State

local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(State.connections, connection)
    return connection
end

local function tween(object, properties, info)
    if State.tweens[object] then State.tweens[object]:Cancel() end
    local animation = TS:Create(object, info or TweenInfo.new(0.48, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), properties)
    State.tweens[object] = animation
    animation:Play()
    return animation
end

local function round(object, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = object
end

local parent
if type(gethui) == "function" then
    local ok, result = pcall(gethui)
    if ok then parent = result end
end
parent = parent or CoreGui
local old = parent:FindFirstChild(GUI_NAME)
if old then old:Destroy() end

local Gui = Instance.new("ScreenGui")
Gui.Name = GUI_NAME
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.DisplayOrder = 999999
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
Gui.Parent = parent
State.gui = Gui

local COLORS = {
    Background = Color3.fromRGB(13, 14, 17),
    White = Color3.fromRGB(245, 245, 248),
    Muted = Color3.fromRGB(155, 155, 165),
    Hover = Color3.fromRGB(255, 255, 255),
    Surface = Color3.fromRGB(21, 22, 27)
}

local NORMAL_SIZE = UDim2.fromOffset(720, 500)
local NORMAL_POSITION = UDim2.fromScale(0.5, 0.5)
local MINI_SIZE = UDim2.fromOffset(54, 54)
local MINI_POSITION = UDim2.new(0, 43, 0.5, 0)

local Main = Instance.new("CanvasGroup")
Main.Name = "Main"
Main.AnchorPoint = Vector2.new(0.5, 0.5)
Main.Position = NORMAL_POSITION
Main.Size = NORMAL_SIZE
Main.BackgroundColor3 = COLORS.Background
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
Main.GroupTransparency = 1
Main.ZIndex = 1
Main.Parent = Gui
round(Main, 15)

local Scale = Instance.new("UIScale")
Scale.Scale = 0.78
Scale.Parent = Main

local Content = Instance.new("Frame")
Content.Name = "Content"
Content.Position = UDim2.fromOffset(0, 40)
Content.Size = UDim2.new(1, 0, 1, -40)
Content.BackgroundTransparency = 1
Content.ZIndex = 10
Content.Parent = Main

local BrandTitle = Instance.new("TextLabel")
BrandTitle.Name = "BrandTitle"
BrandTitle.Position = UDim2.fromOffset(22, 15)
BrandTitle.Size = UDim2.new(1, -44, 0, 25)
BrandTitle.BackgroundTransparency = 1
BrandTitle.Text = "GLOW"
BrandTitle.TextColor3 = COLORS.White
BrandTitle.TextSize = 17
BrandTitle.Font = Enum.Font.GothamSemibold
BrandTitle.TextXAlignment = Enum.TextXAlignment.Left
BrandTitle.ZIndex = 20
BrandTitle.Parent = Content

local BrandSubtitle = Instance.new("TextLabel")
BrandSubtitle.Name = "BrandSubtitle"
BrandSubtitle.Position = UDim2.fromOffset(22, 43)
BrandSubtitle.Size = UDim2.new(1, -44, 0, 20)
BrandSubtitle.BackgroundTransparency = 1
BrandSubtitle.Text = "Workspace"
BrandSubtitle.TextColor3 = COLORS.Muted
BrandSubtitle.TextSize = 11
BrandSubtitle.Font = Enum.Font.Gotham
BrandSubtitle.TextXAlignment = Enum.TextXAlignment.Left
BrandSubtitle.ZIndex = 20
BrandSubtitle.Parent = Content

local DragZone = Instance.new("TextButton")
DragZone.Name = "DragZone"
DragZone.AnchorPoint = Vector2.new(0.5, 0)
DragZone.Position = UDim2.fromScale(0.5, 0)
DragZone.Size = UDim2.fromOffset(160, 34)
DragZone.BackgroundTransparency = 1
DragZone.Text = ""
DragZone.AutoButtonColor = false
DragZone.ZIndex = 20
DragZone.Parent = Main

local DragLine = Instance.new("Frame")
DragLine.Name = "DragLine"
DragLine.AnchorPoint = Vector2.new(0.5, 0.5)
DragLine.Position = UDim2.fromOffset(80, 2)
DragLine.Size = UDim2.fromOffset(36, 2)
DragLine.BackgroundColor3 = COLORS.White
DragLine.BackgroundTransparency = 1
DragLine.BorderSizePixel = 0
DragLine.ZIndex = 21
DragLine.Parent = DragZone
round(DragLine, 20)

local Controls = Instance.new("Frame")
Controls.Name = "Controls"
Controls.AnchorPoint = Vector2.new(1, 0)
Controls.Position = UDim2.new(1, -10, 0, 8)
Controls.Size = UDim2.fromOffset(108, 30)
Controls.BackgroundTransparency = 1
Controls.ZIndex = 30
Controls.Parent = Main

local Layout = Instance.new("UIListLayout")
Layout.FillDirection = Enum.FillDirection.Horizontal
Layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
Layout.VerticalAlignment = Enum.VerticalAlignment.Center
Layout.Padding = UDim.new(0, 4)
Layout.Parent = Controls

local minimized, maximized, transitioning, closing, destroyed = false, false, true, false, false
local restoreSize, restorePosition = NORMAL_SIZE, NORMAL_POSITION
local restoreWasMaximized = false
local hovering, dragging = false, false
local dragStart, dragOrigin, activeTouch

local function updateHandle()
    if destroyed then return end
    local visible = (hovering or dragging) and not maximized and not minimized
    tween(DragLine, {
        Size = dragging and UDim2.fromOffset(92, 6) or (visible and UDim2.fromOffset(76, 5) or UDim2.fromOffset(36, 2)),
        Position = UDim2.fromOffset(80, visible and 13 or 2),
        BackgroundTransparency = dragging and 0.05 or (visible and 0.2 or 1)
    }, TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out))
end

connect(DragZone.MouseEnter, function() hovering = true; updateHandle() end)
connect(DragZone.MouseLeave, function() hovering = false; updateHandle() end)

connect(DragZone.InputBegan, function(input)
    if transitioning or maximized or minimized or closing then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        dragOrigin = Main.Position
        if input.UserInputType == Enum.UserInputType.Touch then activeTouch = input end
        updateHandle()
    end
end)

connect(UIS.InputChanged, function(input)
    if not dragging or destroyed then return end
    local mouse = input.UserInputType == Enum.UserInputType.MouseMovement
    local touch = input.UserInputType == Enum.UserInputType.Touch
    if not mouse and not touch then return end
    if activeTouch and input ~= activeTouch then return end
    if activeTouch and not touch then return end
    local delta = input.Position - dragStart
    Main.Position = UDim2.new(dragOrigin.X.Scale, dragOrigin.X.Offset + delta.X, dragOrigin.Y.Scale, dragOrigin.Y.Offset + delta.Y)
end)

connect(UIS.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input == activeTouch then
        dragging = false
        activeTouch = nil
        updateHandle()
    end
end)

local function createControl(name, symbol, order, callback)
    local button = Instance.new("TextButton")
    button.Name = name
    button.LayoutOrder = order
    button.Size = UDim2.fromOffset(32, 28)
    button.BackgroundColor3 = COLORS.Hover
    button.BackgroundTransparency = 1
    button.Text = symbol
    button.TextColor3 = COLORS.Muted
    button.TextSize = 18
    button.Font = Enum.Font.Gotham
    button.AutoButtonColor = false
    button.ZIndex = 31
    button.Parent = Controls
    round(button, 8)
    local scale = Instance.new("UIScale")
    scale.Parent = button
    connect(button.MouseEnter, function()
        tween(button, {BackgroundTransparency = 0.92, TextColor3 = COLORS.White}, TweenInfo.new(0.18, Enum.EasingStyle.Quint))
    end)
    connect(button.MouseLeave, function()
        tween(button, {BackgroundTransparency = 1, TextColor3 = COLORS.Muted}, TweenInfo.new(0.2, Enum.EasingStyle.Quint))
        tween(scale, {Scale = 1}, TweenInfo.new(0.2, Enum.EasingStyle.Quint))
    end)
    connect(button.MouseButton1Down, function() tween(scale, {Scale = 0.86}, TweenInfo.new(0.12)) end)
    connect(button.MouseButton1Up, function() tween(scale, {Scale = 1}, TweenInfo.new(0.24, Enum.EasingStyle.Back)) end)
    connect(button.Activated, function() if not transitioning and not closing then callback() end end)
    return button
end

local RestoreHitbox = Instance.new("TextButton")
RestoreHitbox.Name = "RestoreHitbox"
RestoreHitbox.Size = UDim2.fromScale(1, 1)
RestoreHitbox.BackgroundTransparency = 1
RestoreHitbox.Text = ""
RestoreHitbox.AutoButtonColor = false
RestoreHitbox.Visible = false
RestoreHitbox.ZIndex = 100
RestoreHitbox.Parent = Main

local function transitionWindow(properties)
    if transitioning or destroyed then return false end
    transitioning, dragging, activeTouch, hovering = true, false, nil, false
    updateHandle()
    local animation = tween(Main, properties)
    animation.Completed:Wait()
    if destroyed then return false end
    transitioning = false
    return true
end

local function minimizePanel()
    if minimized or transitioning or closing then return end
    restoreSize, restorePosition, restoreWasMaximized = Main.Size, Main.Position, maximized
    minimized, maximized = true, false
    DragZone.Visible, Controls.Visible, Content.Visible = false, false, false
    if transitionWindow({Size = MINI_SIZE, Position = MINI_POSITION}) and not destroyed then RestoreHitbox.Visible = true end
end

local function restorePanel()
    if not minimized or transitioning or closing then return end
    RestoreHitbox.Visible = false
    if not transitionWindow({Size = restoreSize, Position = restorePosition}) then return end
    minimized, maximized = false, restoreWasMaximized
    Content.Visible, Controls.Visible = true, true
    DragZone.Visible = not maximized
    updateHandle()
end
connect(RestoreHitbox.Activated, restorePanel)

local function maximizePanel()
    if transitioning or minimized or closing then return end
    if not maximized then
        restoreSize, restorePosition = Main.Size, Main.Position
        maximized = true
        DragZone.Visible = false
        local viewport = workspace.CurrentCamera.ViewportSize
        transitionWindow({Size = UDim2.fromOffset(viewport.X - 24, viewport.Y - 24), Position = UDim2.fromScale(0.5, 0.5)})
    else
        maximized = false
        if transitionWindow({Size = restoreSize, Position = restorePosition}) then DragZone.Visible = true; updateHandle() end
    end
end

local function closePanel()
    if transitioning or closing then return end
    closing = true
    tween(Scale, {Scale = 0.82}, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.In))
    tween(Main, {GroupTransparency = 1}, TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.In)).Completed:Wait()
    if not destroyed then Gui:Destroy() end
end

createControl("Minimize", "−", 1, minimizePanel)
createControl("Maximize", "□", 2, maximizePanel)
createControl("Close", "×", 3, closePanel)

connect(Gui.Destroying, function()
    destroyed = true
    for _, connection in ipairs(State.connections) do pcall(function() connection:Disconnect() end) end
    for _, animation in pairs(State.tweens) do pcall(function() animation:Cancel() end) end
    table.clear(State.connections)
    table.clear(State.tweens)
end)

tween(Main, {GroupTransparency = 0}, TweenInfo.new(0.42, Enum.EasingStyle.Quint, Enum.EasingDirection.Out))
local opening = tween(Scale, {Scale = 1}, TweenInfo.new(0.68, Enum.EasingStyle.Back, Enum.EasingDirection.Out))
opening.Completed:Wait()
if not destroyed then transitioning = false end

State.Version = VERSION
State.Gui = Gui
State.Main = Main
State.Content = Content
State.Controls = Controls
State.Destroy = function()
    if Gui and Gui.Parent then Gui:Destroy() end
end

return State
