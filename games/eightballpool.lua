--// GLOW | 8 BALL POOL MODULE
--// Separate game module. Does not modify or replace other game modules.
--// Client-side visual tracker: table discovery, ball ESP, motion vectors and estimated cue path.

local Game = {}
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local Player = Players.LocalPlayer
local ENV = (getgenv and getgenv()) or _G
local RENDER_KEY = "Glow_8BallPool_Tracker"
local BALL_RADIUS = 0.105

local state = {
    enabled = false,
    esp = true,
    trajectory = true,
    collisions = true,
    tableFolder = nil,
    physicalTable = nil,
    balls = {},
    drawings = {},
    connections = {},
    lastPositions = {},
    lastSample = os.clock(),
    whiteDirection = nil,
    whiteSpeed = 0,
}

local function makeDrawing(kind)
    if type(Drawing) ~= "table" or type(Drawing.new) ~= "function" then return nil end
    local ok, obj = pcall(Drawing.new, kind)
    if ok then
        obj.Visible = false
        table.insert(state.drawings, obj)
        return obj
    end
end

local function hideDrawings()
    for _, obj in ipairs(state.drawings) do
        pcall(function() obj.Visible = false end)
    end
end

local function getReferencePosition()
    local character = Player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if root then return root.Position end
    local camera = Workspace.CurrentCamera
    return camera and camera.CFrame.Position
end

local function getTableCenter(folder)
    local sum, count = Vector3.zero, 0
    for i = 0, 15 do
        local ball = folder:FindFirstChild("Ball" .. i)
        if ball and ball:IsA("BasePart") then
            sum += ball.Position
            count += 1
        end
    end
    if count == 0 then return nil end
    return sum / count, count
end

local function findActiveTable()
    local client = Workspace:FindFirstChild("ClientBalls")
    local tables = Workspace:FindFirstChild("Tables")
    if not client or not tables then return nil end

    local reference = getReferencePosition()
    local best, bestDistance

    for _, folder in ipairs(client:GetChildren()) do
        local physical = tables:FindFirstChild(folder.Name)
        local center, count = getTableCenter(folder)
        if physical and center and count >= 8 then
            local distance = reference and (center - reference).Magnitude or math.huge
            if not bestDistance or distance < bestDistance then
                best = {visual = folder, physical = physical, center = center, count = count}
                bestDistance = distance
            end
        end
    end
    return best
end

local function clearBallDrawings()
    for _, data in pairs(state.balls) do
        if data.circle then pcall(function() data.circle:Remove() end) end
        if data.label then pcall(function() data.label:Remove() end) end
        if data.velocityLine then pcall(function() data.velocityLine:Remove() end) end
    end
    state.balls = {}
end

local function bindTable(candidate)
    clearBallDrawings()
    state.tableFolder = candidate.visual
    state.physicalTable = candidate.physical
    for i = 0, 15 do
        local ball = candidate.visual:FindFirstChild("Ball" .. i)
        if ball and ball:IsA("BasePart") then
            state.balls[i] = {
                part = ball,
                previous = ball.Position,
                velocity = Vector3.zero,
                circle = makeDrawing("Circle"),
                label = makeDrawing("Text"),
                velocityLine = makeDrawing("Line"),
                trail = {},
            }
            local d = state.balls[i]
            if d.circle then
                d.circle.Thickness = 1.5
                d.circle.NumSides = 24
                d.circle.Radius = 8
                d.circle.Color = (i == 0) and Color3.fromRGB(255,255,255) or Color3.fromRGB(110,210,255)
            end
            if d.label then
                d.label.Size = 13
                d.label.Center = true
                d.label.Outline = true
                d.label.Color = Color3.fromRGB(245,245,248)
            end
            if d.velocityLine then
                d.velocityLine.Thickness = 2
                d.velocityLine.Color = Color3.fromRGB(255,205,110)
            end
        end
    end
    print(("[Glow 8Ball] Mesa detectada: %s | %d bolas"):format(candidate.visual.Name, candidate.count))
end

local function project(position)
    local camera = Workspace.CurrentCamera
    if not camera then return nil end
    -- Drawing coordinates include the Roblox GUI inset; WorldToScreenPoint matches them.
    local point, visible = camera:WorldToScreenPoint(position)
    if not visible or point.Z <= 0 then return nil end
    return Vector2.new(point.X, point.Y)
end

local function getCueDirection()
    -- Use the actual mouse aim ray on the table plane, not camera forward.
    local white = state.balls[0]
    if not white or not white.part then return nil end

    local mouse = Player:GetMouse()
    local hit = mouse and mouse.Hit
    if hit then
        local origin = white.part.Position
        local target = hit.Position
        local direction = Vector3.new(target.X - origin.X, 0, target.Z - origin.Z)
        if direction.Magnitude > 0.05 then
            return direction.Unit
        end
    end

    -- While a shot is moving, use measured motion as a fallback.
    if state.whiteDirection and state.whiteSpeed > 0.15 then
        return state.whiteDirection
    end
    return nil
end

local function setLine(line, fromWorld, toWorld)
    if not line then return end
    local a, b = project(fromWorld), project(toWorld)
    if a and b then
        line.From = a
        line.To = b
        line.Visible = true
    else
        line.Visible = false
    end
end

local function drawTrajectory()
    if not state.trajectory or not state.enabled then
        for _, line in ipairs({state.trajectoryLine, state.collisionLine, state.objectLine, state.cueDeflectionLine}) do
            if line then line.Visible = false end
        end
        return
    end

    local white = state.balls[0]
    local direction = getCueDirection()
    if not white or not white.part or not direction then
        for _, line in ipairs({state.trajectoryLine, state.collisionLine, state.objectLine, state.cueDeflectionLine}) do
            if line then line.Visible = false end
        end
        return
    end

    local origin = white.part.Position
    local radius = math.max(white.part.Size.X, white.part.Size.Z) * 0.5
    local maxDistance = 30
    local nearest, nearestAlong, nearestNormal

    -- Find the first ball whose collision circle intersects the projected cue path.
    for id, data in pairs(state.balls) do
        if id ~= 0 and data.part and data.part.Parent then
            local offset = data.part.Position - origin
            local planar = Vector3.new(offset.X, 0, offset.Z)
            local along = planar:Dot(direction)
            local perpendicularVector = planar - direction * along
            local combinedRadius = radius + math.max(data.part.Size.X, data.part.Size.Z) * 0.5
            local perpendicular = perpendicularVector.Magnitude

            if along > 0 and along < maxDistance and perpendicular <= combinedRadius then
                local contactAlong = along - math.sqrt(math.max(combinedRadius * combinedRadius - perpendicular * perpendicular, 0))
                if contactAlong >= 0 and (not nearestAlong or contactAlong < nearestAlong) then
                    nearest = data
                    nearestAlong = contactAlong
                    local cueContact = origin + direction * contactAlong
                    local targetCenter = data.part.Position
                    local normal = Vector3.new(targetCenter.X - cueContact.X, 0, targetCenter.Z - cueContact.Z)
                    if normal.Magnitude > 0.001 then nearestNormal = normal.Unit end
                end
            end
        end
    end

    if not state.trajectoryLine then
        state.trajectoryLine = makeDrawing("Line")
        if state.trajectoryLine then
            state.trajectoryLine.Thickness = 2
            state.trajectoryLine.Color = Color3.fromRGB(90,220,160)
        end
    end
    if not state.objectLine then
        state.objectLine = makeDrawing("Line")
        if state.objectLine then
            state.objectLine.Thickness = 2
            state.objectLine.Color = Color3.fromRGB(255,190,90)
        end
    end
    if not state.cueDeflectionLine then
        state.cueDeflectionLine = makeDrawing("Line")
        if state.cueDeflectionLine then
            state.cueDeflectionLine.Thickness = 1.5
            state.cueDeflectionLine.Color = Color3.fromRGB(100,175,255)
        end
    end
    if not state.collisionLine then
        state.collisionLine = makeDrawing("Circle")
        if state.collisionLine then
            state.collisionLine.Radius = 7
            state.collisionLine.Thickness = 2
            state.collisionLine.Color = Color3.fromRGB(255,190,90)
        end
    end

    local planeY = origin.Y
    if nearest and nearestNormal and nearestAlong then
        local cueContact = origin + direction * nearestAlong
        local targetPosition = nearest.part.Position
        local objectDirection = nearestNormal

        setLine(state.trajectoryLine, origin, cueContact)
        setLine(state.objectLine, targetPosition, targetPosition + objectDirection * 9)

        -- Equal-mass, frictionless 2D collision approximation.
        local normalSpeed = direction:Dot(objectDirection)
        local cueRemainder = direction - objectDirection * normalSpeed
        if cueRemainder.Magnitude > 0.08 then
            setLine(state.cueDeflectionLine, cueContact, cueContact + cueRemainder.Unit * 6)
        else
            state.cueDeflectionLine.Visible = false
        end

        if state.collisionLine then
            local marker = project(targetPosition)
            if marker then
                state.collisionLine.Position = marker
                state.collisionLine.Visible = state.collisions
            else
                state.collisionLine.Visible = false
            end
        end
    else
        setLine(state.trajectoryLine, origin, origin + direction * maxDistance)
        if state.objectLine then state.objectLine.Visible = false end
        if state.cueDeflectionLine then state.cueDeflectionLine.Visible = false end
        if state.collisionLine then state.collisionLine.Visible = false end
    end
end

local function update()
    if not state.enabled then hideDrawings(); return end

    local current = findActiveTable()
    if current and (not state.tableFolder or current.visual ~= state.tableFolder) then
        bindTable(current)
    end
    if not state.tableFolder then return end

    local now = os.clock()
    local dt = math.max(now - state.lastSample, 1/240)
    state.lastSample = now

    for id, data in pairs(state.balls) do
        local part = data.part
        if not part or not part.Parent then
            if data.circle then data.circle.Visible = false end
            if data.label then data.label.Visible = false end
            if data.velocityLine then data.velocityLine.Visible = false end
            continue
        end

        local position = part.Position
        local velocity = (position - data.previous) / dt
        data.previous = position
        data.velocity = velocity

        if id == 0 then
            local horizontal = Vector3.new(velocity.X, 0, velocity.Z)
            if horizontal.Magnitude > 0.08 then
                state.whiteDirection = horizontal.Unit
                state.whiteSpeed = horizontal.Magnitude
            else
                state.whiteSpeed = 0
            end
        end

        local screen = project(position)
        if screen and state.esp then
            if data.circle then
                data.circle.Position = screen
                data.circle.Visible = true
            end
            if data.label then
                data.label.Position = screen + Vector2.new(0, 13)
                data.label.Text = (id == 0 and "CUE" or ("BALL " .. id))
                data.label.Visible = true
            end
            if data.velocityLine and velocity.Magnitude > 0.15 then
                local finish = project(position + velocity.Unit * math.min(velocity.Magnitude * 0.25, 3))
                if finish then
                    data.velocityLine.From = screen
                    data.velocityLine.To = finish
                    data.velocityLine.Visible = true
                else
                    data.velocityLine.Visible = false
                end
            elseif data.velocityLine then
                data.velocityLine.Visible = false
            end
        else
            if data.circle then data.circle.Visible = false end
            if data.label then data.label.Visible = false end
            if data.velocityLine then data.velocityLine.Visible = false end
        end
    end

    drawTrajectory()
end

local function makeToggle(parent, y, title, subtitle, initial, callback)
    local card = Instance.new("Frame")
    card.Position = UDim2.fromOffset(18, y)
    card.Size = UDim2.new(1, -36, 0, 66)
    card.BackgroundColor3 = Color3.fromRGB(21,22,27)
    card.BorderSizePixel = 0
    card.ZIndex = 21
    card.Parent = parent
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = card

    local heading = Instance.new("TextLabel")
    heading.Position = UDim2.fromOffset(14, 8)
    heading.Size = UDim2.new(1, -80, 0, 22)
    heading.BackgroundTransparency = 1
    heading.Font = Enum.Font.GothamMedium
    heading.Text = title
    heading.TextSize = 13
    heading.TextColor3 = Color3.fromRGB(245,245,248)
    heading.TextXAlignment = Enum.TextXAlignment.Left
    heading.ZIndex = 22
    heading.Parent = card

    local desc = Instance.new("TextLabel")
    desc.Position = UDim2.fromOffset(14, 32)
    desc.Size = UDim2.new(1, -80, 0, 18)
    desc.BackgroundTransparency = 1
    desc.Font = Enum.Font.Gotham
    desc.Text = subtitle
    desc.TextSize = 10
    desc.TextColor3 = Color3.fromRGB(150,152,160)
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.ZIndex = 22
    desc.Parent = card

    local button = Instance.new("TextButton")
    button.Position = UDim2.new(1, -56, 0.5, -11)
    button.Size = UDim2.fromOffset(40, 22)
    button.BackgroundColor3 = Color3.fromRGB(55,56,63)
    button.Text = ""
    button.ZIndex = 23
    button.Parent = card
    local bc = Instance.new("UICorner")
    bc.CornerRadius = UDim.new(1,0)
    bc.Parent = button
    local knob = Instance.new("Frame")
    knob.Position = UDim2.fromOffset(initial and 21 or 3, 3)
    knob.Size = UDim2.fromOffset(16,16)
    knob.BackgroundColor3 = Color3.fromRGB(245,245,248)
    knob.ZIndex = 24
    knob.Parent = button
    local kc = Instance.new("UICorner")
    kc.CornerRadius = UDim.new(1,0)
    kc.Parent = knob

    local enabled = initial
    local function set(value)
        enabled = value
        button.BackgroundColor3 = enabled and Color3.fromRGB(145,205,160) or Color3.fromRGB(55,56,63)
        knob.Position = UDim2.fromOffset(enabled and 21 or 3, 3)
        callback(enabled)
    end
    button.Activated:Connect(function() set(not enabled) end)
    set(enabled)
end

function Game.Start(UI)
    Game.Destroy()
    assert(UI and UI.Content, "[Glow 8Ball] Glow UI V5 not loaded")

    local content = UI.Content
    local header = content:FindFirstChild("BrandTitle")
    local subtitle = content:FindFirstChild("BrandSubtitle")
    if header then header.Text = "GLOW · 8 BALL POOL" end
    if subtitle then subtitle.Text = "LIVE TABLE TRACKER" end

    makeToggle(content, 82, "Ball ESP", "Labels and outlines for all visible balls", true, function(v) state.esp = v end)
    makeToggle(content, 156, "Trajectory", "Estimated cue-ball path and first contact", true, function(v) state.trajectory = v end)
    makeToggle(content, 230, "Collision estimate", "Highlight the nearest ball in the projected path", true, function(v) state.collisions = v end)
    makeToggle(content, 304, "Enable tracker", "Detect active table and update live positions", true, function(v)
        state.enabled = v
        if not v then hideDrawings() end
    end)

    local status = Instance.new("TextLabel")
    status.Position = UDim2.fromOffset(20, 382)
    status.Size = UDim2.new(1, -40, 0, 32)
    status.BackgroundTransparency = 1
    status.Text = "Waiting for table..."
    status.TextColor3 = Color3.fromRGB(155,155,165)
    status.Font = Enum.Font.Gotham
    status.TextSize = 11
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.ZIndex = 22
    status.Parent = content

    table.insert(state.connections, RunService.RenderStepped:Connect(function()
        if not state.enabled then status.Text = "Tracker disabled"; return end
        update()
        status.Text = state.tableFolder and ("Tracking: " .. state.tableFolder.Name .. " · " .. tostring(#(function()
            local t = {}
            for _ in pairs(state.balls) do table.insert(t, true) end
            return t
        end)()) .. "/16 balls") or "Searching for active table..."
    end))
end

function Game.Destroy()
    RunService:UnbindFromRenderStep(RENDER_KEY)
    for _, connection in ipairs(state.connections) do pcall(function() connection:Disconnect() end) end
    state.connections = {}
    hideDrawings()
    for _, drawing in ipairs(state.drawings) do pcall(function() drawing:Remove() end) end
    state.drawings = {}
    clearBallDrawings()
    state.enabled = false
    state.tableFolder = nil
    state.whiteDirection = nil
    state.whiteSpeed = 0
end

return Game
