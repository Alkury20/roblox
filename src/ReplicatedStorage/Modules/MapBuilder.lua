--[[
	MapBuilder.lua
	Builds world hub and detailed per-player mining plots.
]]

local MapBuilder = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Logger = require(ReplicatedStorage.Shared.Logger)
local WorldBuilder = require(ReplicatedStorage.Modules.WorldBuilder)

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	return p
end

local function addLight(parent: BasePart, color: Color3, brightness: number)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness
	light.Range = 14
	light.Parent = parent
	return light
end

local function addSurfaceText(parent: BasePart, face: Enum.NormalId, text: string, textColor: Color3, size: number?)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = parent

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = textColor
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = gui
	return gui
end

-- ─── World (delegates to WorldBuilder) ───────────────────────

function MapBuilder.ApplyWorldLighting()
	WorldBuilder.ApplyWorldLighting()
end

local function buildLampPost(parent: Instance, position: Vector3, name: string?)
	local post = part({
		Name = name or "LampPost",
		Size = Vector3.new(0.5, 8, 0.5),
		Position = position + Vector3.new(0, 4, 0),
		Color = Config.WORLD.Metal,
		Material = Enum.Material.Metal,
		Parent = parent,
	})

	local lamp = part({
		Name = "Lamp",
		Size = Vector3.new(1.2, 0.8, 1.2),
		Position = position + Vector3.new(0, 8.2, 0),
		Color = Color3.fromRGB(255, 230, 150),
		Material = Enum.Material.Neon,
		Parent = parent,
	})
	addLight(lamp, Color3.fromRGB(255, 200, 120), 2)
	return post
end

-- ─── Player plot base ────────────────────────────────────────

local function buildPlotFence(plot: Model, plotOffset: Vector3)
	local fenceFolder = Instance.new("Folder")
	fenceFolder.Name = "PlotFence"
	fenceFolder.Parent = plot

	local halfW, halfD = 46, 36
	local fenceH = 2.8
	local y = 1.4 + plotOffset.Y

	local function rail(name: string, size: Vector3, pos: Vector3)
		part({
			Name = name,
			Size = size,
			Position = pos,
			Color = Config.WORLD.Wood,
			Material = Enum.Material.Wood,
			Parent = fenceFolder,
		})
	end

	rail("FenceBack", Vector3.new(halfW * 2 - 4, fenceH, 0.4), plotOffset + Vector3.new(0, y, -halfD))
	rail("FenceLeft", Vector3.new(0.4, fenceH, halfD * 2 - 8), plotOffset + Vector3.new(-halfW, y, -2))
	rail("FenceRight", Vector3.new(0.4, fenceH, halfD * 2 - 8), plotOffset + Vector3.new(halfW, y, -2))

	rail("FenceFrontL", Vector3.new(18, fenceH, 0.4), plotOffset + Vector3.new(-21, y, halfD))
	rail("FenceFrontR", Vector3.new(18, fenceH, 0.4), plotOffset + Vector3.new(21, y, halfD))

	for _, corner in {
		Vector3.new(-halfW, y + 1, -halfD),
		Vector3.new(halfW, y + 1, -halfD),
		Vector3.new(-halfW, y + 1, halfD),
		Vector3.new(halfW, y + 1, halfD),
	} do
		part({
			Name = "FencePost",
			Size = Vector3.new(1, 4.5, 1),
			Position = plotOffset + corner,
			Color = Config.WORLD.Wood,
			Material = Enum.Material.Wood,
			Parent = fenceFolder,
		})
	end
end

local function buildPlayerPlotBase(plot: Model, plotOffset: Vector3, player: Player)
	local baseFolder = Instance.new("Folder")
	baseFolder.Name = "PlotBase"
	baseFolder.Parent = plot

	part({
		Name = "PlotIsland",
		Size = Vector3.new(96, 2, 76),
		Position = plotOffset + Vector3.new(0, -0.6, 0),
		Color = Config.WORLD.HubFloor,
		Material = Enum.Material.Concrete,
		Parent = baseFolder,
	})

	part({
		Name = "PlotFoundation",
		Size = Vector3.new(92, 1.2, 72),
		Position = plotOffset + Vector3.new(0, 0.1, 0),
		Color = Config.WORLD.ConcreteDark,
		Material = Enum.Material.Slate,
		Parent = baseFolder,
	})

	for _, edge in {
		{ "TrimFront", Vector3.new(90, 0.35, 0.8), Vector3.new(0, 0.85, 35) },
		{ "TrimBack", Vector3.new(90, 0.35, 0.8), Vector3.new(0, 0.85, -35) },
		{ "TrimLeft", Vector3.new(0.8, 0.35, 70), Vector3.new(-45, 0.85, 0) },
		{ "TrimRight", Vector3.new(0.8, 0.35, 70), Vector3.new(45, 0.85, 0) },
	} do
		part({
			Name = edge[1],
			Size = edge[2],
			Position = plotOffset + edge[3],
			Color = Config.WORLD.ConcreteDark,
			Material = Enum.Material.Concrete,
			Parent = baseFolder,
		})
	end

	for i = 0, 5 do
		part({
			Name = "ApproachPath_" .. i,
			Size = Vector3.new(6, 0.25, 5),
			Position = plotOffset + Vector3.new(-12 + i * 5, 0.65, 38 + i * 2),
			Color = Config.WORLD.Gravel,
			Material = Enum.Material.Slate,
			Parent = baseFolder,
		})
	end

	buildPlotFence(plot, plotOffset)

	for _, corner in {
		{ Vector3.new(-44, 0, -34), "Lamp_FL" },
		{ Vector3.new(44, 0, -34), "Lamp_FR" },
		{ Vector3.new(-44, 0, 34), "Lamp_BL" },
		{ Vector3.new(44, 0, 34), "Lamp_BR" },
	} do
		buildLampPost(baseFolder, plotOffset + corner[1], corner[2])
	end

	local sign = part({
		Name = "PlotSign",
		Size = Vector3.new(16, 5, 0.5),
		Position = plotOffset + Vector3.new(0, 4, 40),
		Color = Color3.fromRGB(22, 26, 34),
		Material = Enum.Material.Metal,
		Parent = baseFolder,
	})

	part({
		Name = "PlotSignPostL",
		Size = Vector3.new(0.6, 5, 0.6),
		Position = plotOffset + Vector3.new(-7, 2.5, 40),
		Color = Config.WORLD.Wood,
		Material = Enum.Material.Wood,
		Parent = baseFolder,
	})
	part({
		Name = "PlotSignPostR",
		Size = Vector3.new(0.6, 5, 0.6),
		Position = plotOffset + Vector3.new(7, 2.5, 40),
		Color = Config.WORLD.Wood,
		Material = Enum.Material.Wood,
		Parent = baseFolder,
	})

	local signGui = Instance.new("SurfaceGui")
	signGui.Face = Enum.NormalId.Front
	signGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	signGui.PixelsPerStud = 40
	signGui.Parent = sign

	local signLabel = Instance.new("TextLabel")
	signLabel.Size = UDim2.fromScale(1, 1)
	signLabel.BackgroundTransparency = 1
	signLabel.Text = player.Name .. "\nMINING CO."
	signLabel.TextColor3 = Config.TERMINAL.Header
	signLabel.TextScaled = true
	signLabel.Font = Enum.Font.GothamBlack
	signLabel.Parent = signGui
end

-- ─── World hub ───────────────────────────────────────────────

function MapBuilder.BuildWorld()
	Logger.info("MapBuilder", "BuildWorld() called")

	if workspace:FindFirstChild("MiningWorld") then
		Logger.info("MapBuilder", "MiningWorld already exists — reusing")
		return workspace.MiningWorld
	end

	MapBuilder.ApplyWorldLighting()

	local world = Instance.new("Folder")
	world.Name = "MiningWorld"
	world.Parent = workspace

	WorldBuilder.Build(world)

	Logger.info("MapBuilder", "BuildWorld DONE — children:", #world:GetChildren())
	return world
end

-- ─── Info terminal board ─────────────────────────────────────

local function buildInfoBoard(plot: Model, plotOffset: Vector3)
	local boardPos = plotOffset + Vector3.new(47, 15, 0)
	local board = part({
		Name = "InfoBoard",
		Size = Vector3.new(32, 32, 0.8),
		Color = Color3.fromRGB(18, 22, 30),
		Material = Enum.Material.Metal,
		Parent = plot,
	})
	board.CFrame = CFrame.new(boardPos) * CFrame.Angles(0, math.rad(-90), 0)

	part({
		Name = "InfoBoardPost",
		Size = Vector3.new(1.6, 16, 1.6),
		Position = boardPos + Vector3.new(1.6, -6, 0),
		Color = Color3.fromRGB(55, 58, 68),
		Material = Enum.Material.Metal,
		Parent = plot,
	})

	local gui = Instance.new("SurfaceGui")
	gui.Name = "TerminalGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 90
	gui.Parent = board

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Config.TERMINAL.Frame
	frame.BorderSizePixel = 0
	frame.Parent = gui

	local title = Instance.new("TextLabel")
	title.Name = "GameTitle"
	title.Size = UDim2.new(1, -20, 0, 52)
	title.Position = UDim2.new(0, 10, 0, 10)
	title.BackgroundTransparency = 1
	title.Text = Config.GAME_TITLE
	title.TextColor3 = Config.TERMINAL.Header
	title.TextSize = 40
	title.Font = Enum.Font.GothamBlack
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = frame

	local subtitle = Instance.new("TextLabel")
	subtitle.Name = "GameSubtitle"
	subtitle.Size = UDim2.new(1, -20, 0, 28)
	subtitle.Position = UDim2.new(0, 10, 0, 58)
	subtitle.BackgroundTransparency = 1
	subtitle.Text = Config.GAME_SUBTITLE
	subtitle.TextColor3 = Config.TERMINAL.Label
	subtitle.TextSize = 22
	subtitle.Font = Enum.Font.Gotham
	subtitle.TextXAlignment = Enum.TextXAlignment.Left
	subtitle.Parent = frame

	local divider = Instance.new("Frame")
	divider.Size = UDim2.new(1, -20, 0, 3)
	divider.Position = UDim2.new(0, 10, 0, 92)
	divider.BackgroundColor3 = Config.TERMINAL.Header
	divider.BorderSizePixel = 0
	divider.Parent = frame

	local rows = {
		{ key = "CompanyValue", label = "COMPANY" },
		{ key = "BalanceValue", label = "BALANCE" },
		{ key = "LevelValue", label = "ORE PRICE" },
		{ key = "ShaftsValue", label = "MINE SHAFTS" },
		{ key = "WorkersValue", label = "MINERS" },
		{ key = "ProductionValue", label = "TOTAL INCOME" },
		{ key = "MinerOutputValue", label = "EACH MINER" },
		{ key = "UpgradeValue", label = "UPGRADE PRICE" },
		{ key = "NewMineValue", label = "NEW SHAFT" },
		{ key = "HireValue", label = "HIRE WORKER" },
	}

	for i, row in rows do
		local y = 102 + (i - 1) * 40
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(0.44, 0, 0, 42)
		lbl.Position = UDim2.new(0, 12, 0, y)
		lbl.BackgroundTransparency = 1
		lbl.Text = row.label
		lbl.TextColor3 = Config.TERMINAL.Label
		lbl.TextSize = 26
		lbl.Font = Enum.Font.GothamBold
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = frame

		local val = Instance.new("TextLabel")
		val.Name = row.key
		val.Size = UDim2.new(0.52, -12, 0, 42)
		val.Position = UDim2.new(0.46, 0, 0, y)
		val.BackgroundTransparency = 1
		val.Text = "—"
		val.TextColor3 = Config.TERMINAL.Value
		val.TextSize = 30
		val.Font = Enum.Font.GothamBold
		val.TextXAlignment = Enum.TextXAlignment.Right
		val.TextWrapped = true
		val.Parent = frame
	end
end

-- ─── Pressure plates ─────────────────────────────────────────

local function buildPressurePlate(plot: Model, name: string, position: Vector3, color: Color3, labelText: string)
	local plate = part({
		Name = name,
		Size = Vector3.new(12, 0.6, 12),
		Position = position,
		Color = color,
		Material = Enum.Material.Neon,
		Parent = plot,
	})
	addLight(plate, color, 3)

	-- Floating label visible from far away
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.new(0, 160, 0, 50)
	billboard.StudsOffset = Vector3.new(0, 3, 0)
	billboard.AlwaysOnTop = false
	billboard.Parent = plate

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.TextStrokeTransparency = 0.3
	lbl.TextScaled = true
	lbl.Font = Enum.Font.GothamBold
	lbl.Parent = billboard

	addSurfaceText(plate, Enum.NormalId.Top, labelText, Color3.new(1, 1, 1))

	return plate
end

-- ─── Conveyor + warehouse ──────────────────────────────────────

local function buildConveyorAndWarehouse(plot: Model, plotOffset: Vector3, mineCount: number, mineLevel: number)
	local conveyorCount = math.clamp(mineCount, 1, 4)
	local conveyorFolder = plot:FindFirstChild("ConveyorPath") or Instance.new("Folder")
	conveyorFolder.Name = "ConveyorPath"
	conveyorFolder.Parent = plot
	conveyorFolder:ClearAllChildren()

	local beltFolder = plot:FindFirstChild("Conveyor") or Instance.new("Folder")
	beltFolder.Name = "Conveyor"
	beltFolder.Parent = plot
	beltFolder:ClearAllChildren()

	for _, child in plot:GetChildren() do
		if child.Name:match("^OrePile_") or child.Name == "WarehouseRoof" then
			child:Destroy()
		end
	end

	local plotW = Config.GetPlotDimensions(mineCount)
	local warehouseX = plotW / 2 - 8

	local startPos = plotOffset + Vector3.new(-4, 1.5, 4)
	local endPos = plotOffset + Vector3.new(warehouseX - 8, 1.5, 4)

	for c = 0, conveyorCount - 1 do
		local zOff = c * 3 - (conveyorCount - 1) * 1.5
		local segCount = 5
		for i = 0, segCount - 1 do
			local t = i / (segCount - 1)
			local pos = startPos:Lerp(endPos, t) + Vector3.new(0, 0, zOff)
			part({
				Name = "BeltSegment_" .. c .. "_" .. i,
				Size = Vector3.new(7, 0.5, 2.2),
				Position = pos,
				Color = Color3.fromRGB(25, 25, 30),
				Material = Enum.Material.DiamondPlate,
				Parent = beltFolder,
			})
		end
	end

	-- Invisible waypoints for ore tween
	local wpCount = 4
	for i = 0, wpCount do
		local t = i / wpCount
		local pos = startPos:Lerp(endPos, t)
		local wp = part({
			Name = string.format("Waypoint_%02d", i),
			Size = Vector3.new(1, 1, 1),
			Position = pos,
			Transparency = 1,
			CanCollide = false,
			Parent = conveyorFolder,
		})
	end

	local warehouse = plot:FindFirstChild("Warehouse")
	if not warehouse then
		warehouse = part({
			Name = "Warehouse",
			Size = Vector3.new(16, 8, 14),
			Position = plotOffset + Vector3.new(warehouseX, 4.5, 4),
			Color = Color3.fromRGB(180, 165, 140),
			Material = Enum.Material.Brick,
			Parent = plot,
		})
	else
		(warehouse :: Part).Position = plotOffset + Vector3.new(warehouseX, 4.5, 4)
	end

	part({
		Name = "WarehouseRoof",
		Size = Vector3.new(18, 0.8, 16),
		Position = plotOffset + Vector3.new(warehouseX, 9, 4),
		Color = Color3.fromRGB(100, 95, 88),
		Material = Enum.Material.Slate,
		Parent = plot,
	})

	addSurfaceText(warehouse :: Part, Enum.NormalId.Front, "ORE DEPOT", Color3.fromRGB(255, 200, 80))

	for i = 0, math.min(mineCount + mineLevel, 8) do
		part({
			Name = "OrePile_" .. i,
			Size = Vector3.new(2, 1.5, 2),
			Position = plotOffset + Vector3.new(warehouseX - 2 + (i % 3) * 2, 9.2, 2 + math.floor(i / 3) * 2),
			Color = Color3.fromRGB(80, 60, 45),
			Material = Enum.Material.Slate,
			Parent = plot,
		})
	end
end

-- ─── Mine shafts ─────────────────────────────────────────────

local function buildSingleShaft(parent: Model, plotOffset: Vector3, shaftIndex: number, mineLevel: number)
	local shaftOffset = Config.MINE_SHAFT_OFFSETS[shaftIndex] or Vector3.new(0, 0, -8)
	local center = plotOffset + shaftOffset
	local depth = 5 + mineLevel * 1.5
	local width = 8 + math.min(mineLevel, 3) * 1.5

	local shaftFolder = Instance.new("Model")
	shaftFolder.Name = "Shaft_" .. shaftIndex
	shaftFolder.Parent = parent

	part({
		Name = "EntranceFrameL",
		Size = Vector3.new(1, 7, 1),
		Position = center + Vector3.new(-width / 2, 4, 0),
		Color = Color3.fromRGB(70, 50, 35),
		Material = Enum.Material.Wood,
		Parent = shaftFolder,
	})
	part({
		Name = "EntranceFrameR",
		Size = Vector3.new(1, 7, 1),
		Position = center + Vector3.new(width / 2, 4, 0),
		Color = Color3.fromRGB(70, 50, 35),
		Material = Enum.Material.Wood,
		Parent = shaftFolder,
	})
	part({
		Name = "EntranceLintel",
		Size = Vector3.new(width + 2, 1, 1.5),
		Position = center + Vector3.new(0, 8.5, 0),
		Color = Color3.fromRGB(55, 38, 25),
		Material = Enum.Material.Wood,
		Parent = shaftFolder,
	})

	part({
		Name = "Tunnel",
		Size = Vector3.new(width, 5.5, depth),
		Position = center + Vector3.new(0, 3, -depth / 2),
		Color = Color3.fromRGB(45, 42, 40),
		Material = Enum.Material.Rock,
		Parent = shaftFolder,
	})

	for i = 0, math.min(mineLevel, 3) do
		local z = -2 - i * (depth / (mineLevel + 2))
		part({
			Name = "Support_L_" .. i,
			Size = Vector3.new(0.7, 5.5, 0.7),
			Position = center + Vector3.new(-width / 2 + 1, 3, z),
			Color = Color3.fromRGB(90, 65, 40),
			Material = Enum.Material.Wood,
			Parent = shaftFolder,
		})
		part({
			Name = "Support_R_" .. i,
			Size = Vector3.new(0.7, 5.5, 0.7),
			Position = center + Vector3.new(width / 2 - 1, 3, z),
			Color = Color3.fromRGB(90, 65, 40),
			Material = Enum.Material.Wood,
			Parent = shaftFolder,
		})
	end

	local sign = part({
		Name = "ShaftSign",
		Size = Vector3.new(3.5, 2.5, 0.3),
		Position = center + Vector3.new(width / 2 + 2.5, 4, 1),
		Color = Color3.fromRGB(220, 180, 0),
		Material = Enum.Material.SmoothPlastic,
		Parent = shaftFolder,
	})
	addSurfaceText(sign, Enum.NormalId.Front, "SHAFT " .. shaftIndex, Color3.fromRGB(30, 30, 30))

	for i = 0, math.min(mineLevel - 1, 2) do
		local lamp = part({
			Name = "Lamp_" .. i,
			Size = Vector3.new(0.5, 0.5, 0.5),
			Position = center + Vector3.new(-width / 2 + 1.5, 5.5, -3 - i * 3),
			Color = Color3.fromRGB(255, 230, 150),
			Material = Enum.Material.Neon,
			Parent = shaftFolder,
		})
		addLight(lamp, Color3.fromRGB(255, 200, 100), 1.2)
	end

	if mineLevel >= 3 and shaftIndex == 1 then
		part({
			Name = "Generator",
			Size = Vector3.new(3.5, 2.5, 2.5),
			Position = center + Vector3.new(-width / 2 - 3.5, 1.8, 2),
			Color = Color3.fromRGB(60, 65, 70),
			Material = Enum.Material.DiamondPlate,
			Parent = shaftFolder,
		})
	end

	local oreSpawn = part({
		Name = "OreSpawn",
		Size = Vector3.new(2, 2, 2),
		Position = center + Vector3.new(0, 2, 4),
		Transparency = 1,
		CanCollide = false,
		Parent = shaftFolder,
	})

	local workerTarget = part({
		Name = "WorkerTarget",
		Size = Vector3.new(2, 1, 2),
		Position = center + Vector3.new(0, 1, 1),
		Transparency = 1,
		CanCollide = false,
		Parent = shaftFolder,
	})

	shaftFolder.PrimaryPart = oreSpawn
	return shaftFolder
end

function MapBuilder.ResizePlotPlatform(plot: Model, plotOffset: Vector3, mineCount: number)
	local width, depth = Config.GetPlotDimensions(math.max(mineCount, 1))
	local platform = plot:FindFirstChild("PlotPlatform")
	if platform and platform:IsA("BasePart") then
		platform.Size = Vector3.new(width, 1, depth)
		platform.Position = plotOffset + Vector3.new(0, 0.5, 0)
	end

	local island = plot:FindFirstChild("PlotBase") and plot.PlotBase:FindFirstChild("PlotIsland")
	if island and island:IsA("BasePart") then
		island.Size = Vector3.new(width + 6, 2, depth + 6)
		island.Position = plotOffset + Vector3.new(0, -0.6, 0)
	end

	local foundation = plot:FindFirstChild("PlotBase") and plot.PlotBase:FindFirstChild("PlotFoundation")
	if foundation and foundation:IsA("BasePart") then
		foundation.Size = Vector3.new(width + 2, 1.2, depth + 2)
		foundation.Position = plotOffset + Vector3.new(0, 0.1, 0)
	end
end

function MapBuilder.BuildMineShafts(plot: Model, plotOffset: Vector3, mineCount: number, mineLevel: number)
	Logger.info("MapBuilder", "BuildMineShafts count=", mineCount, "level=", mineLevel)

	local existing = plot:FindFirstChild("MineStructure")
	if existing then
		existing:Destroy()
	end

	if mineCount < 1 then
		return
	end

	MapBuilder.ResizePlotPlatform(plot, plotOffset, mineCount)

	local mineFolder = Instance.new("Model")
	mineFolder.Name = "MineStructure"
	mineFolder.Parent = plot

	for i = 1, mineCount do
		buildSingleShaft(mineFolder, plotOffset, i, mineLevel)
	end

	local primaryShaft = mineFolder:FindFirstChild("Shaft_1")
	if primaryShaft and primaryShaft.PrimaryPart then
		mineFolder.PrimaryPart = primaryShaft.PrimaryPart
	end

	buildConveyorAndWarehouse(plot, plotOffset, mineCount, mineLevel)
	Logger.info("MapBuilder", "BuildMineShafts DONE — shafts:", mineCount)
end

function MapBuilder.BuildMineStructure(plot: Model, plotOffset: Vector3, level: number)
	MapBuilder.BuildMineShafts(plot, plotOffset, 1, level)
end

function MapBuilder.ClearMineInfrastructure(plot: Model)
	for _, name in { "MineStructure", "Conveyor", "ConveyorPath", "Warehouse", "WarehouseRoof" } do
		local obj = plot:FindFirstChild(name)
		if obj then obj:Destroy() end
	end
	for _, child in plot:GetChildren() do
		if child.Name:match("^OrePile_") or child.Name:match("^Placeholder") or child.Name == "MinePlaceholder" then
			child:Destroy()
		end
	end
end

-- ─── Full player plot ────────────────────────────────────────

function MapBuilder.BuildPlayerPlot(player: Player, plotIndex: number, mineCount: number?, mineLevel: number?): Model
	local count = mineCount or 0
	local level = mineLevel or 0
	local plotOffset = Config.GetPlotOffset(plotIndex)

	Logger.info("MapBuilder", "BuildPlayerPlot START", player.Name, "index=", plotIndex, "shafts=", count, "level=", level)
	Logger.info("MapBuilder", "Plot offset:", tostring(plotOffset))

	local world = workspace:FindFirstChild("MiningWorld")
	if not world then
		Logger.warn("MapBuilder", "MiningWorld missing — creating now")
		world = MapBuilder.BuildWorld()
	else
		Logger.info("MapBuilder", "MiningWorld found:", world:GetFullName())
	end

	-- Remove old PreviewGround if present (legacy)
	local preview = workspace:FindFirstChild("PreviewGround")
	if preview then preview:Destroy() end

	local plot = Instance.new("Model")
	plot.Name = player.Name .. "_MinePlot"
	plot:SetAttribute("OwnerUserId", player.UserId)
	plot:SetAttribute("PlotIndex", plotIndex)
	plot.Parent = world

	buildPlayerPlotBase(plot, plotOffset, player)

	local plotW, plotD = Config.GetPlotDimensions(math.max(count, 1))

	local platform = part({
		Name = "PlotPlatform",
		Size = Vector3.new(plotW, 1, plotD),
		Position = plotOffset + Vector3.new(0, 0.5, 0),
		Color = Config.WORLD.Concrete,
		Material = Enum.Material.Concrete,
		Parent = plot,
	})

	part({
		Name = "WorkerArea",
		Size = Vector3.new(24, 0.2, 14),
		Position = plotOffset + Vector3.new(-20, 1.1, 20),
		Color = Color3.fromRGB(65, 68, 72),
		Material = Enum.Material.Slate,
		Transparency = 0.3,
		Parent = plot,
	})

	local workersFolder = Instance.new("Folder")
	workersFolder.Name = "Workers"
	workersFolder.Parent = plot

	-- Mine infrastructure only after first shaft purchase
	if count >= 1 then
		MapBuilder.BuildMineShafts(plot, plotOffset, count, level)
	end

	buildInfoBoard(plot, plotOffset)

	local plateZ = plotD / 2 - 8
	buildPressurePlate(plot, "NewMinePlate", plotOffset + Vector3.new(-16, 1.3, plateZ), Config.PLATES.NewMine, "⛏ NEW SHAFT")
	buildPressurePlate(plot, "UpgradePlate", plotOffset + Vector3.new(16, 1.3, plateZ), Config.PLATES.Disabled, "⬆ UPGRADE PRICE")
	buildPressurePlate(plot, "HirePlate", plotOffset + Vector3.new(0, 1.3, plateZ + 6), Config.PLATES.Disabled, "🔒 NEED MINE")

	plot.PrimaryPart = platform
	Logger.info("MapBuilder", "BuildPlayerPlot DONE:", plot:GetFullName(), "children=", #plot:GetChildren())
	return plot
end

function MapBuilder.TeleportPlayerToPlot(player: Player, plot: Model)
	local character = player.Character or player.CharacterAdded:Wait()
	local hrp = character:WaitForChild("HumanoidRootPart", 10)
	if hrp and plot.PrimaryPart then
		hrp.CFrame = plot.PrimaryPart.CFrame + Vector3.new(0, 4, 25)
	end
end

return MapBuilder
