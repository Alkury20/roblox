--[[
	Config.lua
	Shared game constants used by server and client.
]]

local Config = {}

-- Economy
Config.STARTING_MONEY = 10
Config.GAME_TITLE = "MINING COMPANY SIMULATOR"
Config.GAME_SUBTITLE = "Shafts • Upgrade • Expand"
Config.ORE_SELL_PRICE_BASE = 5

-- Mining cycle (seconds between ore batches)
Config.MINE_TICK_INTERVAL = 2
Config.ORE_CONVEYOR_SPEED = 14 -- studs per second along belt
Config.ORE_SPAWN_STAGGER = 0.45 -- delay between multiple ore chunks

-- Mine upgrade levels — increase ore sell price (requires at least one shaft)
Config.MINE_LEVELS = {
	{ level = 1, orePriceMultiplier = 1.0, upgradeCost = 250, label = "Basic Refinery" },
	{ level = 2, orePriceMultiplier = 1.35, upgradeCost = 750, label = "Quality Smelter" },
	{ level = 3, orePriceMultiplier = 1.75, upgradeCost = 2000, label = "Industrial Grade" },
	{ level = 4, orePriceMultiplier = 2.25, upgradeCost = 5000, label = "Premium Ore" },
	{ level = 5, orePriceMultiplier = 3.0, upgradeCost = 12000, label = "Elite Export" },
}

Config.MAX_MINE_LEVEL = #Config.MINE_LEVELS

-- Additional mine shafts — each adds passive ore; cost scales with owned count
Config.MAX_MINE_SHAFTS = 4
Config.FIRST_SHAFT_COST = 10
Config.NEW_MINE_BASE_COST = 180
Config.NEW_MINE_COST_MULTIPLIER = 2.15
Config.ORE_PER_SHAFT_PER_TICK = 1

-- Shaft positions on plot (relative to plot center)
Config.MINE_SHAFT_OFFSETS = {
	Vector3.new(0, 0, -8),
	Vector3.new(-24, 0, -14),
	Vector3.new(24, 0, -14),
	Vector3.new(0, 0, -30),
}

-- Workers — each miner produces fixed ore per tick (independent of mine upgrade level)
Config.ORE_PER_MINER_PER_TICK = 1
Config.WORKER_BASE_COST = 75
Config.WORKER_COST_MULTIPLIER = 1.65

-- DataStore
Config.DATASTORE_NAME = "MiningCompanySimulator_v4"
Config.AUTOSAVE_INTERVAL = 60

-- World layout — hub + ring mountains
Config.PLOT_ORIGIN = Vector3.new(0, 0, 0)

-- Plot slots on central hub (X, Y offset, Z) — up to 6 players
Config.PLOT_SLOTS = {
	Vector3.new(-70, 0, -25),
	Vector3.new(70, 0, -25),
	Vector3.new(-70, 0, 35),
	Vector3.new(70, 0, 35),
	Vector3.new(0, 0, -75),
	Vector3.new(0, 0, 75),
}

Config.WORLD = {
	SIZE = 600,
	HUB_RADIUS = 125,
	MOUNTAIN_INNER = 145,
	MOUNTAIN_OUTER = 290,
	TERRAIN_SURFACE_Y = 0,
	PLOT_ELEVATION = 4,
	Grass = Color3.fromRGB(45, 80, 40),
	Concrete = Color3.fromRGB(85, 88, 92),
	ConcreteDark = Color3.fromRGB(55, 58, 62),
	HubFloor = Color3.fromRGB(72, 75, 80),
	Wood = Color3.fromRGB(90, 64, 40),
	Road = Color3.fromRGB(50, 50, 55),
	RoadLine = Color3.fromRGB(220, 180, 60),
	Gravel = Color3.fromRGB(120, 110, 95),
	Metal = Color3.fromRGB(100, 105, 115),
	Rock = Color3.fromRGB(58, 56, 54),
	SpawnNeon = Color3.fromRGB(255, 180, 60),
	MAX_PLOT_SLOTS = 6,
}

Config.ORE_TYPES = {
	{ name = "Iron", color = Color3.fromRGB(130, 120, 110), glow = Color3.fromRGB(160, 150, 140), material = Enum.Material.Metal, rarity = 1 },
	{ name = "Copper", color = Color3.fromRGB(180, 100, 60), glow = Color3.fromRGB(220, 130, 70), material = Enum.Material.Metal, rarity = 2 },
	{ name = "Gold", color = Color3.fromRGB(220, 180, 50), glow = Color3.fromRGB(255, 220, 80), material = Enum.Material.Neon, rarity = 3 },
	{ name = "Crystal", color = Color3.fromRGB(120, 80, 220), glow = Color3.fromRGB(160, 120, 255), material = Enum.Material.Neon, rarity = 4 },
}

function Config.GetPlotOffset(plotIndex: number): Vector3
	local slot = Config.PLOT_SLOTS[plotIndex + 1]
	if not slot then
		local fallbackX = (plotIndex - 2) * 100
		slot = Vector3.new(fallbackX, 0, 0)
	end
	return Config.PLOT_ORIGIN + slot + Vector3.new(0, Config.WORLD.PLOT_ELEVATION, 0)
end

Config.REMOTES = {
	GetState = "GetState",
	StateUpdated = "StateUpdated",
}

Config.HUD = {
	Background = Color3.fromRGB(10, 12, 18),
	Accent = Color3.fromRGB(255, 200, 80),
	Money = Color3.fromRGB(90, 220, 130),
	Income = Color3.fromRGB(160, 200, 255),
	Text = Color3.fromRGB(235, 240, 255),
}

Config.TERMINAL = {
	Frame = Color3.fromRGB(22, 26, 34),
	Header = Color3.fromRGB(255, 160, 50),
	Label = Color3.fromRGB(130, 140, 160),
	Value = Color3.fromRGB(240, 245, 255),
	Accent = Color3.fromRGB(80, 200, 120),
}

Config.PLATES = {
	Upgrade = Color3.fromRGB(255, 140, 40),
	UpgradeGlow = Color3.fromRGB(255, 180, 80),
	BuyMine = Color3.fromRGB(255, 210, 50),
	NewMine = Color3.fromRGB(80, 200, 120),
	NewMineGlow = Color3.fromRGB(120, 255, 160),
	Hire = Color3.fromRGB(50, 130, 255),
	HireGlow = Color3.fromRGB(100, 180, 255),
	Disabled = Color3.fromRGB(55, 58, 68),
}

function Config.GetNewMineCost(ownedShafts: number): number?
	if ownedShafts >= Config.MAX_MINE_SHAFTS then
		return nil
	end
	if ownedShafts == 0 then
		return Config.FIRST_SHAFT_COST
	end
	return math.floor(Config.NEW_MINE_BASE_COST * (Config.NEW_MINE_COST_MULTIPLIER ^ (ownedShafts - 1)))
end

function Config.GetOreSellPrice(mineLevel: number): number
	if mineLevel < 1 then
		return Config.ORE_SELL_PRICE_BASE
	end
	local cfg = Config.MINE_LEVELS[mineLevel]
	local mult = cfg and cfg.orePriceMultiplier or 1
	return math.floor(Config.ORE_SELL_PRICE_BASE * mult)
end

function Config.GetPlotDimensions(mineCount: number): (number, number)
	local extra = math.max(0, mineCount - 1)
	local width = 90 + extra * 22
	local depth = 70 + math.max(0, mineCount - 2) * 16
	return width, depth
end

function Config.GetIncomePerSecond(orePerTick: number, oreSellPrice: number?): number
	if orePerTick <= 0 then
		return 0
	end
	local price = oreSellPrice or Config.ORE_SELL_PRICE_BASE
	return (orePerTick * price) / Config.MINE_TICK_INTERVAL
end

return Config
