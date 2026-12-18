-- AetherForge GitHub Bridge (StarterPlayer > StarterPlayerScripts)
-- Requests the server-cached GitHub manifest and displays connection status.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local bridge = ReplicatedStorage:WaitForChild("AetherForge", 20)
if not bridge then
    warn("[AetherForge] Server bridge missing. Add the ServerScriptService script.")
    return
end

local fetch = bridge:WaitForChild("FetchManifest", 20)
if not fetch then
    warn("[AetherForge] FetchManifest RemoteFunction missing.")
    return
end

local gui = Instance.new("ScreenGui")
gui.Name = "AetherForgeConnection"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "StatusPanel"
panel.AnchorPoint = Vector2.new(1, 0)
panel.Position = UDim2.new(1, -18, 0, 18)
panel.Size = UDim2.fromOffset(260, 72)
panel.BackgroundColor3 = Color3.fromRGB(18, 20, 29)
panel.BorderSizePixel = 0
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(14, 8)
title.Size = UDim2.new(1, -28, 0, 22)
title.Font = Enum.Font.GothamBold
title.Text = "AETHERFORGE"
title.TextColor3 = Color3.fromRGB(235, 238, 255)
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local status = Instance.new("TextLabel")
status.Name = "ConnectionStatus"
status.BackgroundTransparency = 1
status.Position = UDim2.fromOffset(14, 33)
status.Size = UDim2.new(1, -28, 0, 24)
status.Font = Enum.Font.Gotham
status.Text = "Connecting to GitHub..."
status.TextColor3 = Color3.fromRGB(180, 190, 210)
status.TextSize = 12
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = panel

local ok, result = pcall(function()
    return fetch:InvokeServer()
end)

if ok and type(result) == "table" and result.schema == "aetherforge.roblox.v1" then
    status.Text = "GitHub connected  •  v" .. tostring(result.version or "?")
    status.TextColor3 = Color3.fromRGB(105, 230, 160)
    print("[AetherForge] Manifest loaded:", result.version, "categories:", #(result.textureCategories or {}))
else
    status.Text = "Offline • Check HTTP / Server Script"
    status.TextColor3 = Color3.fromRGB(255, 150, 120)
    warn("[AetherForge] Manifest request failed:", result)
end
