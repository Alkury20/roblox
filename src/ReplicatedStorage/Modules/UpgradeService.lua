--[[
	UpgradeService.lua
	Mine quality upgrades — increases ore sell price (requires owned shaft).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(ReplicatedStorage.Modules.DataService)
local MoneyService = require(ReplicatedStorage.Modules.MoneyService)
local MineShaftService = require(ReplicatedStorage.Modules.MineShaftService)

local UpgradeService = {}

function UpgradeService.GetLevel(player: Player): number
	local data = DataService.GetSessionData(player)
	return data and data.mineLevel or 0
end

function UpgradeService.HasMine(player: Player): boolean
	return MineShaftService.HasMine(player)
end

function UpgradeService.GetLevelConfig(level: number)
	return Config.MINE_LEVELS[level]
end

function UpgradeService.GetOreSellPrice(player: Player): number
	return Config.GetOreSellPrice(UpgradeService.GetLevel(player))
end

function UpgradeService.GetUpgradeCost(player: Player): number?
	local data = DataService.GetSessionData(player)
	if not data or data.mineCount < 1 then
		return nil
	end

	if data.mineLevel >= Config.MAX_MINE_LEVEL then
		return nil
	end

	local nextLevel = data.mineLevel + 1
	local nextConfig = UpgradeService.GetLevelConfig(nextLevel)
	if not nextConfig then
		return nil
	end

	return nextConfig.upgradeCost
end

function UpgradeService.CanUpgrade(player: Player): boolean
	if not MineShaftService.HasMine(player) then
		return false
	end
	local cost = UpgradeService.GetUpgradeCost(player)
	if not cost then
		return false
	end
	return MoneyService.CanAfford(player, cost)
end

function UpgradeService.Upgrade(player: Player): (boolean, string?)
	local data = DataService.GetSessionData(player)
	if not data then
		return false, "No player data"
	end

	if not MineShaftService.HasMine(player) then
		return false, "Buy a mine shaft first"
	end

	if data.mineLevel >= Config.MAX_MINE_LEVEL then
		return false, "Mine is already max level"
	end

	local cost = UpgradeService.GetUpgradeCost(player)
	if not cost then
		return false, "No upgrade available"
	end

	local paid, _ = MoneyService.RemoveMoney(player, cost)
	if not paid then
		return false, "Not enough money"
	end

	data.mineLevel += 1
	return true, nil
end

return UpgradeService
