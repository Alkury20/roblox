--[[
	GameServer.lua
	Main server logic — called from ServerScriptService/Main OR Workspace/BuildMap.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameServer = {}
local started = false

function GameServer.start(caller: string?)
	if started then
		warn("[MiningSim] [GameServer] Already started — skip duplicate call from", caller or "?")
		return
	end
	started = true

	print("[MiningSim] [GameServer] Starting... caller=", caller or "unknown")

	local shared = ReplicatedStorage:WaitForChild("Shared", 15)
	local modules = ReplicatedStorage:WaitForChild("Modules", 15)
	if not shared or not modules then
		error("[MiningSim] [GameServer] Shared or Modules missing")
	end

	local Logger = require(shared.Logger)

	local function safeRequire(path: Instance, label: string)
		Logger.info("GameServer", "Requiring", label)
		local ok, result = pcall(require, path)
		if not ok then
			Logger.error("GameServer", "Require FAILED: " .. label, result)
			return nil
		end
		return result
	end

	local MapBuilder = safeRequire(modules.MapBuilder, "MapBuilder")
	local Config = safeRequire(shared.Config, "Config")
	local DataService = safeRequire(modules.DataService, "DataService")
	local MoneyService = safeRequire(modules.MoneyService, "MoneyService")
	local MineService = safeRequire(modules.MineService, "MineService")
	local WorkerService = safeRequire(modules.WorkerService, "WorkerService")
	local UpgradeService = safeRequire(modules.UpgradeService, "UpgradeService")
	local MineShaftService = safeRequire(modules.MineShaftService, "MineShaftService")
	local PlotVisualService = safeRequire(modules.PlotVisualService, "PlotVisualService")
	local PlotInteractionService = safeRequire(modules.PlotInteractionService, "PlotInteractionService")

	if not MapBuilder or not Config or not DataService then
		error("[MiningSim] [GameServer] Critical modules missing")
	end

	MapBuilder.ApplyWorldLighting()

	Logger.info("GameServer", "All modules loaded ✅")

	if not workspace:FindFirstChild("MiningWorld") then
		Logger.info("GameServer", "Building MiningWorld...")
		MapBuilder.BuildWorld()
	end

	-- Remotes
	local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
	if not remotesFolder then
		remotesFolder = Instance.new("Folder")
		remotesFolder.Name = "Remotes"
		remotesFolder.Parent = ReplicatedStorage
	end

	local function ensureRemote(className: string, name: string)
		local r = remotesFolder:FindFirstChild(name)
		if not r or r.ClassName ~= className then
			if r then r:Destroy() end
			r = Instance.new(className)
			r.Name = name
			r.Parent = remotesFolder
		end
		return r
	end

	local getStateRemote = ensureRemote("RemoteFunction", Config.REMOTES.GetState) :: RemoteFunction
	local stateUpdatedRemote = ensureRemote("RemoteEvent", Config.REMOTES.StateUpdated) :: RemoteEvent

	local playerPlots: { [Player]: Model } = {}
	local nextPlotIndex = -1

	local function getMineLabel(level: number): string
		local cfg = Config.MINE_LEVELS[level]
		return cfg and cfg.label or "Mine"
	end

	local function buildPlayerState(player: Player)
		local level = UpgradeService.GetLevel(player)
		local mineCount = MineShaftService.GetMineCount(player)
		local hasMine = MineShaftService.HasMine(player)
		local orePerTick, _, _ = WorkerService.CalculateMinerOre(player)
		local minerCount = WorkerService.GetActiveMinerCount(player)
		local oreSellPrice = UpgradeService.GetOreSellPrice(player)
		return {
			money = MoneyService.GetMoney(player),
			mineLevel = level,
			mineCount = mineCount,
			hasMine = hasMine,
			maxMineLevel = Config.MAX_MINE_LEVEL,
			maxMineShafts = Config.MAX_MINE_SHAFTS,
			mineLabel = if hasMine then getMineLabel(level) else "No mine",
			workers = WorkerService.GetWorkerCount(player),
			minerCount = minerCount,
			orePerTick = orePerTick,
			oreSellPrice = oreSellPrice,
			mineTickInterval = Config.MINE_TICK_INTERVAL,
			incomePerSecond = Config.GetIncomePerSecond(orePerTick, oreSellPrice),
			upgradeCost = UpgradeService.GetUpgradeCost(player),
			canUpgrade = UpgradeService.CanUpgrade(player),
			newMineCost = MineShaftService.GetNewMineCost(player),
			canBuyNewMine = MineShaftService.CanBuyNewMine(player),
			hireCost = WorkerService.GetHireCost(player),
			canHire = WorkerService.CanHire(player),
		}
	end

	local function refreshPlot(player: Player)
		local plot = playerPlots[player]
		local state = buildPlayerState(player)
		if plot then
			PlotVisualService.UpdateInfoBoard(plot, player, state)
			PlotVisualService.UpdatePlateStates(plot, state)
		end
		stateUpdatedRemote:FireClient(player, state)
	end

	local function setupPlayerPlot(player: Player)
		Logger.info("GameServer", "setupPlayerPlot:", player.Name)
		local mineCount = MineShaftService.GetMineCount(player)
		local level = UpgradeService.GetLevel(player)
		nextPlotIndex += 1

		local plot = MapBuilder.BuildPlayerPlot(player, nextPlotIndex, mineCount, level)
		playerPlots[player] = plot
		MineService.SetPlayerPlot(player, plot)

		Logger.auditPlot(plot)

		PlotVisualService.SyncWorkers(plot, WorkerService.GetWorkerCount(player))
		PlotInteractionService.BindPlot(plot, player, refreshPlot, function(p)
			Logger.info("GameServer", "Mine purchased — starting income loop for", p.Name)
			MineService.StartMiningLoop(p, refreshPlot)
		end)
		MapBuilder.TeleportPlayerToPlot(player, plot)
		refreshPlot(player)

		Logger.info("GameServer", "Plot ready ✅", plot:GetFullName())
	end

	local function onPlayerAdded(player: Player)
		Logger.info("GameServer", "PlayerAdded:", player.Name)
		local ok, err = pcall(function()
			DataService.LoadPlayer(player)
			MoneyService.EnsureStartingBalance(player)
			setupPlayerPlot(player)
			if MineShaftService.HasMine(player) then
				MineService.StartMiningLoop(player, refreshPlot)
			else
				Logger.info("GameServer", "No mine yet for", player.Name, "— waiting for purchase")
			end
		end)
		if not ok then
			Logger.error("GameServer", "Setup FAILED:", err)
		end

		player.CharacterAdded:Connect(function()
			local plot = playerPlots[player]
			if plot then
				task.defer(function()
					MapBuilder.TeleportPlayerToPlot(player, plot)
				end)
			end
		end)
	end

	local function onPlayerRemoving(player: Player)
		MineService.ClearPlayer(player)
		PlotInteractionService.ClearPlayer(player)
		DataService.SavePlayer(player)
		DataService.ClearSession(player)
		local plot = playerPlots[player]
		if plot then plot:Destroy() end
		playerPlots[player] = nil
	end

	getStateRemote.OnServerInvoke = function(player: Player)
		if not DataService.GetSessionData(player) then return nil end
		return buildPlayerState(player)
	end

	DataService.StartAutoSave()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			DataService.SavePlayer(player)
		end
	end)

	Logger.info("GameServer", "Server started OK ✅")
	Logger.auditWorkspace()
end

return GameServer
