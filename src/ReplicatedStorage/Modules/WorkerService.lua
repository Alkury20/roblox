--[[
	WorkerService.lua
	Handles hiring workers (requires owned mine shaft).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(ReplicatedStorage.Modules.DataService)
local MoneyService = require(ReplicatedStorage.Modules.MoneyService)
local MineShaftService = require(ReplicatedStorage.Modules.MineShaftService)

local WorkerService = {}

function WorkerService.GetWorkerCount(player: Player): number
	local data = DataService.GetSessionData(player)
	return data and data.workers or 0
end

function WorkerService.GetActiveMinerCount(player: Player): number
	if not MineShaftService.HasMine(player) then
		return 0
	end
	return 1 + WorkerService.GetWorkerCount(player)
end

function WorkerService.CalculateMinerOre(player: Player): (number, { number }, { number })
	if not MineShaftService.HasMine(player) then
		return 0, {}, {}
	end

	local hired = WorkerService.GetWorkerCount(player)
	local minerCount = 1 + hired
	local orePerMiner: { number } = {}
	local perMiner = Config.ORE_PER_MINER_PER_TICK

	for i = 1, minerCount do
		orePerMiner[i] = perMiner
	end

	local workerTotal = minerCount * perMiner
	local shaftCount = MineShaftService.GetMineCount(player)
	local orePerShaft: { number } = {}
	for i = 1, shaftCount do
		orePerShaft[i] = Config.ORE_PER_SHAFT_PER_TICK
	end
	local shaftTotal = shaftCount * Config.ORE_PER_SHAFT_PER_TICK

	return workerTotal + shaftTotal, orePerMiner, orePerShaft
end

function WorkerService.GetHireCost(player: Player): number
	local workers = WorkerService.GetWorkerCount(player)
	return math.floor(Config.WORKER_BASE_COST * (Config.WORKER_COST_MULTIPLIER ^ workers))
end

function WorkerService.CanHire(player: Player): boolean
	if not MineShaftService.HasMine(player) then
		return false
	end
	return MoneyService.CanAfford(player, WorkerService.GetHireCost(player))
end

function WorkerService.Hire(player: Player): (boolean, string?)
	if not MineShaftService.HasMine(player) then
		return false, "Buy a mine first"
	end

	local data = DataService.GetSessionData(player)
	if not data then
		return false, "No player data"
	end

	local cost = WorkerService.GetHireCost(player)
	local paid, _ = MoneyService.RemoveMoney(player, cost)
	if not paid then
		return false, "Not enough money"
	end

	data.workers += 1
	return true, nil
end

return WorkerService
