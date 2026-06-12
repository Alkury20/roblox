--[[
	MineShaftService.lua
	Buy additional mine shafts — each shaft adds passive ore production.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(ReplicatedStorage.Modules.DataService)
local MoneyService = require(ReplicatedStorage.Modules.MoneyService)

local MineShaftService = {}

function MineShaftService.GetMineCount(player: Player): number
	local data = DataService.GetSessionData(player)
	return data and data.mineCount or 0
end

function MineShaftService.HasMine(player: Player): boolean
	return MineShaftService.GetMineCount(player) >= 1
end

function MineShaftService.GetShaftOrePerTick(player: Player): number
	return MineShaftService.GetMineCount(player) * Config.ORE_PER_SHAFT_PER_TICK
end

function MineShaftService.GetNewMineCost(player: Player): number?
	local count = MineShaftService.GetMineCount(player)
	return Config.GetNewMineCost(count)
end

function MineShaftService.CanBuyNewMine(player: Player): boolean
	local cost = MineShaftService.GetNewMineCost(player)
	if not cost then
		return false
	end
	return MoneyService.CanAfford(player, cost)
end

function MineShaftService.BuyNewMine(player: Player): (boolean, string?, boolean)
	local data = DataService.GetSessionData(player)
	if not data then
		return false, "No player data", false
	end

	if data.mineCount >= Config.MAX_MINE_SHAFTS then
		return false, "Max mine shafts reached", false
	end

	local cost = MineShaftService.GetNewMineCost(player)
	if not cost then
		return false, "No mine available", false
	end

	local wasFirstPurchase = data.mineCount == 0

	local paid, _ = MoneyService.RemoveMoney(player, cost)
	if not paid then
		return false, "Not enough money", false
	end

	data.mineCount += 1
	if wasFirstPurchase then
		data.mineLevel = 1
	end

	return true, nil, wasFirstPurchase
end

return MineShaftService
