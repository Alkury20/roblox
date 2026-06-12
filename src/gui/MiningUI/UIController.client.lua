print("[MiningSim] [UI] Client HUD started:", script:GetFullName())

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local screenGui = script.Parent :: ScreenGui

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local remotesFolder = ReplicatedStorage:WaitForChild("Remotes", 15)
if not remotesFolder then
	return
end

local getStateRemote = remotesFolder:WaitForChild(Config.REMOTES.GetState, 10) :: RemoteFunction
local stateUpdatedRemote = remotesFolder:WaitForChild(Config.REMOTES.StateUpdated, 10) :: RemoteEvent

if screenGui.Parent ~= playerGui then
	screenGui.Parent = playerGui
end

local hud = Config.HUD

local bar = Instance.new("Frame")
bar.Name = "TopHUD"
bar.Size = UDim2.new(0, 360, 0, 56)
bar.Position = UDim2.new(0.5, -180, 0, 10)
bar.BackgroundColor3 = hud.Background
bar.BackgroundTransparency = 0.15
bar.BorderSizePixel = 0
bar.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = bar

local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "GameTitle"
titleLabel.Size = UDim2.new(1, -16, 0, 18)
titleLabel.Position = UDim2.new(0, 8, 0, 4)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = Config.GAME_TITLE
titleLabel.TextColor3 = hud.Accent
titleLabel.TextSize = 13
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = bar

local balanceLabel = Instance.new("TextLabel")
balanceLabel.Name = "Balance"
balanceLabel.Size = UDim2.new(0.5, -8, 0, 24)
balanceLabel.Position = UDim2.new(0, 8, 0, 24)
balanceLabel.BackgroundTransparency = 1
balanceLabel.Text = "$0"
balanceLabel.TextColor3 = hud.Money
balanceLabel.TextSize = 22
balanceLabel.Font = Enum.Font.GothamBold
balanceLabel.TextXAlignment = Enum.TextXAlignment.Left
balanceLabel.Parent = bar

local incomeLabel = Instance.new("TextLabel")
incomeLabel.Name = "Income"
incomeLabel.Size = UDim2.new(0.5, -8, 0, 24)
incomeLabel.Position = UDim2.new(0.5, 0, 0, 24)
incomeLabel.BackgroundTransparency = 1
incomeLabel.Text = "$0/s"
incomeLabel.TextColor3 = hud.Income
incomeLabel.TextSize = 20
incomeLabel.Font = Enum.Font.Gotham
incomeLabel.TextXAlignment = Enum.TextXAlignment.Right
incomeLabel.Parent = bar

local function applyState(state)
	if not state then
		return
	end
	balanceLabel.Text = "$" .. tostring(state.money)
	incomeLabel.Text = string.format("$%.1f/s", state.incomePerSecond or 0)
end

stateUpdatedRemote.OnClientEvent:Connect(applyState)

task.spawn(function()
	applyState(getStateRemote:InvokeServer())
end)
