--// GLOW | BLOX FRUITS MODULE
--// PlaceId: 2753915549
--// Game-specific entry point. Add tested features here as separate sections.

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local BloxFruits = {}

function BloxFruits.Start(UI)
    assert(game.PlaceId == 2753915549, "[Glow:BloxFruits] Wrong PlaceId")
    assert(UI and UI.Content, "[Glow:BloxFruits] Glow UI is unavailable")

    local content = UI.Content

    local title = content:FindFirstChild("BrandTitle")
    local subtitle = content:FindFirstChild("BrandSubtitle")

    if title then
        title.Text = "GLOW · BLOX FRUITS"
    end

    if subtitle then
        subtitle.Text = ("PLACE %d  ·  %s"):format(game.PlaceId, LocalPlayer.DisplayName)
    end

    local status = Instance.new("TextLabel")
    status.Name = "GameStatus"
    status.Position = UDim2.fromOffset(22, 82)
    status.Size = UDim2.new(1, -44, 0, 24)
    status.BackgroundTransparency = 1
    status.Text = "Blox Fruits module loaded · ready for features"
    status.TextColor3 = Color3.fromRGB(190, 190, 200)
    status.TextSize = 13
    status.Font = Enum.Font.Gotham
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Parent = content

    print("[Glow:BloxFruits] Module initialized")
    print(("[Glow:BloxFruits] PlaceId=%d | Player=%s"):format(game.PlaceId, LocalPlayer.Name))
end

return BloxFruits
