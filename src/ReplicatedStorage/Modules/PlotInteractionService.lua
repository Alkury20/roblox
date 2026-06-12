--[[
	PlotInteractionService.lua
	Physical pressure plates: new shaft, upgrade ore price, hire worker.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Logger = require(ReplicatedStorage.Shared.Logger)
local UpgradeService = require(ReplicatedStorage.Modules.UpgradeService)
local MineShaftService = require(ReplicatedStorage.Modules.MineShaftService)
local WorkerService = require(ReplicatedStorage.Modules.WorkerService)
local PlotVisualService = require(ReplicatedStorage.Modules.PlotVisualService)

local PlotInteractionService = {}

local debounce: { [Player]: { [string]: number } } = {}

local function isOwner(player: Player, plot: Model): boolean
	return plot:GetAttribute("OwnerUserId") == player.UserId
end

local function canTrigger(player: Player, action: string): boolean
	debounce[player] = debounce[player] or {}
	local last = debounce[player][action] or 0
	if os.clock() - last < 1.2 then
		return false
	end
	debounce[player][action] = os.clock()
	return true
end

function PlotInteractionService.BindPlot(
	plot: Model,
	player: Player,
	onStateChanged: (Player) -> (),
	onMinePurchased: ((Player) -> ())?
)
	Logger.info("Plates", "Binding plates for", player.Name)

	local upgradePlate = plot:FindFirstChild("UpgradePlate")
	local newMinePlate = plot:FindFirstChild("NewMinePlate")
	local hirePlate = plot:FindFirstChild("HirePlate")

	local function onNewMineTouch(hit: BasePart)
		local touchPlayer = game:GetService("Players"):GetPlayerFromCharacter(hit.Parent)
		if not touchPlayer or touchPlayer ~= player or not isOwner(player, plot) then return end
		if not canTrigger(player, "newMine") then return end

		local success, _, wasFirstPurchase = MineShaftService.BuyNewMine(player)
		if success then
			local mineCount = MineShaftService.GetMineCount(player)
			local mineLevel = UpgradeService.GetLevel(player)
			PlotVisualService.SetupMineLayout(plot, mineCount, mineLevel)
			PlotVisualService.SyncWorkers(plot, WorkerService.GetWorkerCount(player))
			PlotVisualService.FlashPlate(newMinePlate :: BasePart, Config.PLATES.NewMineGlow)

			if wasFirstPurchase and onMinePurchased then
				Logger.info("Plates", "First shaft purchased by", player.Name)
				onMinePurchased(player)
			end
			onStateChanged(player)
		else
			PlotVisualService.FlashPlate(newMinePlate :: BasePart, Color3.fromRGB(255, 60, 60))
		end
	end

	local function onUpgradeTouch(hit: BasePart)
		local touchPlayer = game:GetService("Players"):GetPlayerFromCharacter(hit.Parent)
		if not touchPlayer or touchPlayer ~= player or not isOwner(player, plot) then return end
		if not MineShaftService.HasMine(player) then return end
		if not canTrigger(player, "upgrade") then return end

		local success = UpgradeService.Upgrade(player)
		if success then
			local mineCount = MineShaftService.GetMineCount(player)
			local mineLevel = UpgradeService.GetLevel(player)
			PlotVisualService.SetupMineLayout(plot, mineCount, mineLevel)
			PlotVisualService.FlashPlate(upgradePlate :: BasePart, Config.PLATES.UpgradeGlow)
			onStateChanged(player)
		else
			PlotVisualService.FlashPlate(upgradePlate :: BasePart, Color3.fromRGB(255, 60, 60))
		end
	end

	local function onHireTouch(hit: BasePart)
		local touchPlayer = game:GetService("Players"):GetPlayerFromCharacter(hit.Parent)
		if not touchPlayer or touchPlayer ~= player or not isOwner(player, plot) then return end
		if not MineShaftService.HasMine(player) then return end
		if not canTrigger(player, "hire") then return end

		local success = WorkerService.Hire(player)
		if success then
			PlotVisualService.FlashPlate(hirePlate :: BasePart, Config.PLATES.HireGlow)
			PlotVisualService.SyncWorkers(plot, WorkerService.GetWorkerCount(player))
			onStateChanged(player)
		else
			PlotVisualService.FlashPlate(hirePlate :: BasePart, Color3.fromRGB(255, 60, 60))
		end
	end

	if newMinePlate and newMinePlate:IsA("BasePart") then
		newMinePlate.Touched:Connect(onNewMineTouch)
	end
	if upgradePlate and upgradePlate:IsA("BasePart") then
		upgradePlate.Touched:Connect(onUpgradeTouch)
	end
	if hirePlate and hirePlate:IsA("BasePart") then
		hirePlate.Touched:Connect(onHireTouch)
	end
end

function PlotInteractionService.ClearPlayer(player: Player)
	debounce[player] = nil
end

return PlotInteractionService
