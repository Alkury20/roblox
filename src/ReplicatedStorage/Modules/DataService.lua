--[[
	DataService.lua
	Handles player data persistence via DataStoreService.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local DataService = {}

local dataStore = DataStoreService:GetDataStore(Config.DATASTORE_NAME)
local sessionData: { [Player]: { money: number, mineLevel: number, mineCount: number, workers: number } } = {}

local function getDefaultData()
	return {
		money = Config.STARTING_MONEY or 10,
		mineLevel = 0,
		mineCount = 0,
		workers = 0,
	}
end

function DataService.GetSessionData(player: Player)
	return sessionData[player]
end

function DataService.LoadPlayer(player: Player)
	local key = "player_" .. player.UserId
	local data = getDefaultData()

	local success, result = pcall(function()
		return dataStore:GetAsync(key)
	end)

	if success and typeof(result) == "table" then
		data.money = typeof(result.money) == "number" and result.money or Config.STARTING_MONEY
		data.workers = typeof(result.workers) == "number" and result.workers or 0

		if typeof(result.mineCount) == "number" then
			data.mineCount = result.mineCount
			data.mineLevel = typeof(result.mineLevel) == "number" and result.mineLevel or 0
		else
			-- Migrate v3 saves: mineLevel doubled as ownership + upgrade tier
			local legacyLevel = typeof(result.mineLevel) == "number" and result.mineLevel or 0
			if legacyLevel > 0 then
				data.mineCount = 1
				data.mineLevel = math.clamp(legacyLevel, 1, Config.MAX_MINE_LEVEL)
			end
		end
	else
		if not success then
			warn("[DataService] Failed to load data for", player.Name, result)
		end
	end

	data.mineCount = math.clamp(data.mineCount or 0, 0, Config.MAX_MINE_SHAFTS)
	if data.mineCount == 0 then
		data.mineLevel = 0
	else
		data.mineLevel = math.clamp(data.mineLevel or 1, 1, Config.MAX_MINE_LEVEL)
	end
	data.workers = math.max(0, math.floor(data.workers or 0))
	data.money = math.max(0, math.floor(data.money or Config.STARTING_MONEY))

	sessionData[player] = data
	return data
end

function DataService.SavePlayer(player: Player)
	local data = sessionData[player]
	if not data then
		return false
	end

	local key = "player_" .. player.UserId
	local success, err = pcall(function()
		dataStore:SetAsync(key, {
			money = data.money,
			mineLevel = data.mineLevel,
			mineCount = data.mineCount,
			workers = data.workers,
		})
	end)

	if not success then
		warn("[DataService] Failed to save data for", player.Name, err)
	end

	return success
end

function DataService.ClearSession(player: Player)
	sessionData[player] = nil
end

function DataService.StartAutoSave()
	task.spawn(function()
		while true do
			task.wait(Config.AUTOSAVE_INTERVAL)
			for _, player in Players:GetPlayers() do
				DataService.SavePlayer(player)
			end
		end
	end)
end

return DataService
