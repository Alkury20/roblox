--[[
	MineService.lua
	Mining loop — only runs when player owns a mine (level >= 1).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Logger = require(ReplicatedStorage.Shared.Logger)
local MoneyService = require(ReplicatedStorage.Modules.MoneyService)
local UpgradeService = require(ReplicatedStorage.Modules.UpgradeService)
local WorkerService = require(ReplicatedStorage.Modules.WorkerService)
local PlotVisualService = require(ReplicatedStorage.Modules.PlotVisualService)

local MineService = {}

local runningLoops: { [Player]: boolean } = {}
local playerPlots: { [Player]: Model } = {}

function MineService.SetPlayerPlot(player: Player, plot: Model)
	playerPlots[player] = plot
end

function MineService.IsLoopRunning(player: Player): boolean
	return runningLoops[player] == true
end

function MineService.CalculateOrePerTick(player: Player): number
	local totalOre, _, _ = WorkerService.CalculateMinerOre(player)
	return totalOre
end

function MineService.GetMinerProduction(player: Player): (number, { number }, number)
	return WorkerService.CalculateMinerOre(player)
end

function MineService.StartMiningLoop(player: Player, onStateChanged: (Player) -> ())
	if runningLoops[player] then
		return
	end
	if not UpgradeService.HasMine(player) then
		Logger.info("MineService", "No mine yet — loop not started for", player.Name)
		return
	end

	runningLoops[player] = true
	Logger.info("MineService", "Mining loop STARTED for", player.Name)

	task.spawn(function()
		while runningLoops[player] and player.Parent do
			task.wait(Config.MINE_TICK_INTERVAL)

			if not player.Parent or not UpgradeService.HasMine(player) then
				break
			end

			local plot = playerPlots[player]
			if plot then
				local totalOre, orePerMiner, orePerShaft = WorkerService.CalculateMinerOre(player)
				if totalOre > 0 then
					local earningsPerOre = UpgradeService.GetOreSellPrice(player)
					local delivered = 0

					PlotVisualService.ProcessVisualTick(plot, orePerMiner, orePerShaft, earningsPerOre, function()
						MoneyService.AddMoney(player, earningsPerOre)
						delivered += 1
						if delivered >= totalOre then
							onStateChanged(player)
						end
					end)
				end
			end
		end

		runningLoops[player] = nil
	end)
end

function MineService.StopMiningLoop(player: Player)
	runningLoops[player] = nil
end

function MineService.ClearPlayer(player: Player)
	MineService.StopMiningLoop(player)
	playerPlots[player] = nil
end

return MineService
