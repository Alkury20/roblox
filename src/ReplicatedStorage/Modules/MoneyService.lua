--[[
	MoneyService.lua
	Manages player currency operations.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(ReplicatedStorage.Modules.DataService)

local MoneyService = {}

function MoneyService.GetMoney(player: Player): number
	local data = DataService.GetSessionData(player)
	return data and data.money or 0
end

function MoneyService.CanAfford(player: Player, amount: number): boolean
	return MoneyService.GetMoney(player) >= amount
end

function MoneyService.AddMoney(player: Player, amount: number): number
	local data = DataService.GetSessionData(player)
	if not data or amount <= 0 then
		return MoneyService.GetMoney(player)
	end

	data.money = math.floor(data.money + amount)
	return data.money
end

function MoneyService.RemoveMoney(player: Player, amount: number): (boolean, number)
	local data = DataService.GetSessionData(player)
	if not data or amount <= 0 then
		return true, MoneyService.GetMoney(player)
	end

	if data.money < amount then
		return false, data.money
	end

	data.money = math.floor(data.money - amount)
	return true, data.money
end

function MoneyService.EnsureStartingBalance(player: Player)
	local data = DataService.GetSessionData(player)
	if not data then
		return
	end

	if data.money < 0 then
		data.money = Config.STARTING_MONEY
	end
end

return MoneyService
