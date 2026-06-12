--[[
	WorldBuilder.lua
	Central hub surrounded by ring mountains, ore deposits, mine entrances.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Logger = require(ReplicatedStorage.Shared.Logger)

local WorldBuilder = {}

local ENTRANCE_ANGLES = {
	0, math.pi / 4, math.pi / 2, 3 * math.pi / 4,
	math.pi, -3 * math.pi / 4, -math.pi / 2, -math.pi / 4,
}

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
	light.Range = 16
	light.Parent = parent
	return light
end

local function addSurfaceText(parent: BasePart, face: Enum.NormalId, text: string, textColor: Color3)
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
end

function WorldBuilder.ApplyWorldLighting()
	local lighting = game:GetService("Lighting")

	lighting.ClockTime = 15.2
	lighting.Brightness = 1.8
	lighting.Ambient = Color3.fromRGB(70, 68, 72)
	lighting.OutdoorAmbient = Color3.fromRGB(95, 90, 85)
	lighting.ColorShift_Top = Color3.fromRGB(210, 185, 150)
	lighting.ColorShift_Bottom = Color3.fromRGB(60, 55, 50)
	lighting.EnvironmentDiffuseScale = 0.45
	lighting.EnvironmentSpecularScale = 0.4
	lighting.GlobalShadows = true

	local atmosphere = lighting:FindFirstChildOfClass("Atmosphere")
	if not atmosphere then
		atmosphere = Instance.new("Atmosphere")
		atmosphere.Parent = lighting
	end
	atmosphere.Density = 0.42
	atmosphere.Offset = 0.2
	atmosphere.Color = Color3.fromRGB(165, 155, 140)
	atmosphere.Decay = Color3.fromRGB(110, 100, 90)
	atmosphere.Glare = 0.12
	atmosphere.Haze = 2.4

	local bloom = lighting:FindFirstChildOfClass("BloomEffect")
	if not bloom then
		bloom = Instance.new("BloomEffect")
		bloom.Parent = lighting
	end
	bloom.Intensity = 0.55
	bloom.Size = 24
	bloom.Threshold = 1.1

	local colorCorrection = lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if not colorCorrection then
		colorCorrection = Instance.new("ColorCorrectionEffect")
		colorCorrection.Parent = lighting
	end
	colorCorrection.Contrast = 0.08
	colorCorrection.Saturation = 0.05
	colorCorrection.TintColor = Color3.fromRGB(255, 245, 230)
end

local function isNearEntrance(angle: number): boolean
	for _, entrance in ENTRANCE_ANGLES do
		local diff = math.abs(((angle - entrance + math.pi) % (2 * math.pi)) - math.pi)
		if diff < 0.22 then
			return true
		end
	end
	return false
end

local function flattenHubTerrain(terrain: Terrain)
	local topY = Config.WORLD.TERRAIN_SURFACE_Y
	local hubR = Config.WORLD.HUB_RADIUS + 20

	terrain:FillBlock(CFrame.new(0, topY - 10, 0), Vector3.new(hubR * 2, 20, hubR * 2), Enum.Material.Air)
	terrain:FillCylinder(CFrame.new(0, topY - 2, 0), hubR, 4, Enum.Material.Slate)

	for _, slot in Config.PLOT_SLOTS do
		terrain:FillBlock(CFrame.new(slot.X, topY - 8, slot.Z), Vector3.new(102, 16, 82), Enum.Material.Air)
		terrain:FillBlock(CFrame.new(slot.X, topY - 2, slot.Z), Vector3.new(98, 4, 78), Enum.Material.Slate)
	end
end

local function carveMountainEntrances(terrain: Terrain)
	for _, angle in ENTRANCE_ANGLES do
		local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
		for dist = Config.WORLD.HUB_RADIUS, Config.WORLD.MOUNTAIN_OUTER - 20, 12 do
			local pos = dir * dist
			terrain:FillBlock(CFrame.new(pos.X, 12, pos.Z), Vector3.new(18, 36, 18), Enum.Material.Air)
		end
	end
end

local function buildRingMountains(terrain: Terrain)
	for i = 0, 27 do
		local angle = i * (math.pi * 2 / 28) + (i * 0.23) + math.sin(i * 1.7) * 0.15
		if isNearEntrance(angle) then
			continue
		end

		local dist = Config.WORLD.MOUNTAIN_INNER + (i % 6) * 14 + (i % 3) * 8
		local height = 38 + (i % 8) * 9 + (i % 5) * 4
		local mx = math.cos(angle) * dist
		local mz = math.sin(angle) * dist
		local radius = 32 + (i % 5) * 7

		terrain:FillBall(CFrame.new(mx, height * 0.38, mz), radius, Enum.Material.Rock)
		terrain:FillBall(
			CFrame.new(mx + math.sin(i) * 18, height * 0.28, mz + math.cos(i * 0.8) * 16),
			radius * 0.72,
			Enum.Material.Rock
		)
		terrain:FillBall(
			CFrame.new(mx - math.cos(i * 1.3) * 12, height * 0.55, mz + math.sin(i * 1.1) * 10),
			radius * 0.45,
			Enum.Material.Basalt
		)
	end
end

local function buildTerrainRelief(): boolean
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if not terrain then
		Logger.warn("WorldBuilder", "Terrain not found")
		return false
	end

	terrain:Clear()
	terrain:FillBlock(
		CFrame.new(0, -12, 0),
		Vector3.new(Config.WORLD.SIZE + 40, 24, Config.WORLD.SIZE + 40),
		Enum.Material.Rock
	)

	flattenHubTerrain(terrain)
	buildRingMountains(terrain)
	carveMountainEntrances(terrain)
	flattenHubTerrain(terrain)

	Logger.info("WorldBuilder", "Ring mountains + hub terrain ✅")
	return true
end

local function buildFallbackGround(parent: Instance)
	part({
		Name = "Ground",
		Size = Vector3.new(Config.WORLD.SIZE, 4, Config.WORLD.SIZE),
		Position = Vector3.new(0, -2, 0),
		Color = Config.WORLD.Rock,
		Material = Enum.Material.Rock,
		Parent = parent,
	})
end

local function buildOreVein(parent: Instance, basePos: Vector3, facing: Vector3, oreType)
	local vein = Instance.new("Model")
	vein.Name = "OreVein_" .. oreType.name
	vein.Parent = parent

	local look = CFrame.lookAt(basePos, basePos + facing)
	for j = 0, 3 do
		local offset = look * CFrame.new((j - 1.5) * 2.2, (j % 2) * 1.2 - 0.5, -j * 0.8)
		part({
			Name = "OreChunk_" .. j,
			Size = Vector3.new(3 + (j % 2), 2.5, 2 + (j % 2)),
			CFrame = offset,
			Color = oreType.color,
			Material = oreType.material,
			Parent = vein,
		})
		local glow = part({
			Name = "OreGlow_" .. j,
			Size = Vector3.new(2, 2, 2),
			CFrame = offset * CFrame.new(0, 0, -0.5),
			Color = oreType.glow,
			Material = Enum.Material.Neon,
			Transparency = 0.35,
			Parent = vein,
		})
		if oreType.rarity >= 3 then
			addLight(glow, oreType.glow, 1.2)
		end
	end

	part({
		Name = "RockShell",
		Size = Vector3.new(10, 8, 6),
		CFrame = look * CFrame.new(0, 0, 2),
		Color = Config.WORLD.Rock,
		Material = Enum.Material.Rock,
		Transparency = 0.15,
		Parent = vein,
	})
end

local function buildOreDeposits(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "OreDeposits"
	folder.Parent = parent

	for i = 0, 31 do
		local angle = i * (math.pi * 2 / 32) + math.sin(i * 2.1) * 0.2
		local dist = Config.WORLD.MOUNTAIN_INNER + 15 + (i % 7) * 16
		local depthTier = math.clamp(math.floor((dist - Config.WORLD.MOUNTAIN_INNER) / 22) + 1, 1, 4)
		local oreType = Config.ORE_TYPES[depthTier]

		local mx = math.cos(angle) * dist
		local mz = math.sin(angle) * dist
		local height = 14 + (i % 6) * 6 + depthTier * 4
		local facing = Vector3.new(-mx, 0.2, -mz).Unit

		buildOreVein(folder, Vector3.new(mx, height, mz), facing, oreType)
	end
end

local function buildMineEntrance(parent: Instance, angle: number, index: number)
	local elev = Config.WORLD.PLOT_ELEVATION
	local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local basePos = dir * (Config.WORLD.HUB_RADIUS + 8)

	local entrance = Instance.new("Model")
	entrance.Name = "MineEntrance_" .. index
	entrance.Parent = parent

	local baseCF = CFrame.new(basePos + Vector3.new(0, elev + 5, 0)) * CFrame.lookAt(basePos, basePos + dir)

	for side = -1, 1, 2 do
		part({
			Name = "Frame_" .. side,
			Size = Vector3.new(1.2, 10, 1.2),
			CFrame = baseCF * CFrame.new(side * 5, 0, 0),
			Color = Config.WORLD.Wood,
			Material = Enum.Material.Wood,
			Parent = entrance,
		})
	end

	local lintelCF = CFrame.new(basePos + Vector3.new(0, elev + 10.5, 0)) * CFrame.lookAt(basePos, basePos + dir)
	part({
		Name = "Lintel",
		Size = Vector3.new(12, 1, 1.5),
		CFrame = lintelCF,
		Color = Config.WORLD.Wood,
		Material = Enum.Material.Wood,
		Parent = entrance,
	})

	part({
		Name = "TunnelMouth",
		Size = Vector3.new(10, 8, 6),
		CFrame = CFrame.new(basePos + Vector3.new(0, elev + 4, 0)) * CFrame.lookAt(basePos, basePos + dir) * CFrame.new(0, 0, -4),
		Color = Config.WORLD.Rock,
		Material = Enum.Material.Rock,
		Parent = entrance,
	})

	local lamp = part({
		Name = "EntranceLamp",
		Size = Vector3.new(0.8, 0.8, 0.8),
		CFrame = lintelCF * CFrame.new(0, -1, 0),
		Color = Color3.fromRGB(255, 200, 100),
		Material = Enum.Material.Neon,
		Parent = entrance,
	})
	addLight(lamp, Color3.fromRGB(255, 180, 80), 2.5)

	local sign = part({
		Name = "EntranceSign",
		Size = Vector3.new(8, 3, 0.3),
		CFrame = lintelCF * CFrame.new(0, 2, 0),
		Color = Color3.fromRGB(30, 32, 38),
		Material = Enum.Material.Metal,
		Parent = entrance,
	})
	addSurfaceText(sign, Enum.NormalId.Front, "⛏ MINING ZONE", Config.TERMINAL.Header)

	for step = 0, 5 do
		part({
			Name = "Path_" .. step,
			Size = Vector3.new(8, 0.3, 6),
			Position = (basePos * (1 - step * 0.08) + dir * (-step * 6)) + Vector3.new(0, elev + 0.2, 0),
			Color = Config.WORLD.Gravel,
			Material = Enum.Material.Slate,
			Parent = entrance,
		})
	end
end

local function buildCentralHub(parent: Instance)
	local elev = Config.WORLD.PLOT_ELEVATION
	local hubSize = Config.WORLD.HUB_RADIUS * 2

	part({
		Name = "HubFloor",
		Size = Vector3.new(hubSize, 0.6, hubSize),
		Position = Vector3.new(0, elev + 0.3, 0),
		Color = Config.WORLD.HubFloor,
		Material = Enum.Material.Concrete,
		Parent = parent,
	})

	part({
		Name = "HubBorder",
		Size = Vector3.new(hubSize + 4, 0.4, hubSize + 4),
		Position = Vector3.new(0, elev + 0.05, 0),
		Color = Config.WORLD.ConcreteDark,
		Material = Enum.Material.Metal,
		Parent = parent,
	})

	for i = 0, 11 do
		local angle = i * (math.pi * 2 / 12)
		local ringPos = Vector3.new(math.cos(angle) * (Config.WORLD.HUB_RADIUS - 4), elev + 0.7, math.sin(angle) * (Config.WORLD.HUB_RADIUS - 4))
		local marker = part({
			Name = "HubLight_" .. i,
			Size = Vector3.new(1, 0.5, 1),
			Position = ringPos,
			Color = Config.WORLD.SpawnNeon,
			Material = Enum.Material.Neon,
			Parent = parent,
		})
		addLight(marker, Config.WORLD.SpawnNeon, 1.8)
	end

	for i, angle in ENTRANCE_ANGLES do
		local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
		for step = 0, 8 do
			local dist = 20 + step * 12
			if dist > Config.WORLD.HUB_RADIUS - 6 then
				break
			end
			part({
				Name = string.format("RadialRoad_%d_%d", i, step),
				Size = Vector3.new(10, 0.25, 8),
				CFrame = CFrame.new(dir * dist + Vector3.new(0, elev + 0.45, 0)) * CFrame.lookAt(Vector3.zero, dir),
				Color = Config.WORLD.Gravel,
				Material = Enum.Material.Slate,
				Parent = parent,
			})
		end
	end

	part({
		Name = "SpawnPlaza",
		Size = Vector3.new(36, 0.4, 36),
		Position = Vector3.new(0, elev + 0.5, 0),
		Color = Config.WORLD.ConcreteDark,
		Material = Enum.Material.Neon,
		Transparency = 0.85,
		Parent = parent,
	})

	local sign = part({
		Name = "WelcomeSign",
		Size = Vector3.new(32, 10, 0.6),
		Position = Vector3.new(0, elev + 8, -35),
		Color = Color3.fromRGB(22, 26, 34),
		Material = Enum.Material.Metal,
		Parent = parent,
	})

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.Parent = sign

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = Config.GAME_TITLE .. "\n" .. Config.GAME_SUBTITLE .. "\n⛊ SAFE HUB"
	lbl.TextColor3 = Config.TERMINAL.Header
	lbl.TextScaled = true
	lbl.Font = Enum.Font.GothamBlack
	lbl.Parent = gui

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "MainSpawn"
	spawn.Size = Vector3.new(16, 1, 16)
	spawn.Position = Vector3.new(0, elev + 0.65, 0)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Color = Config.WORLD.SpawnNeon
	spawn.Material = Enum.Material.Neon
	spawn.Parent = parent
	addLight(spawn, Config.WORLD.SpawnNeon, 3)
end

local function buildMountainDetails(parent: Instance)
	local details = Instance.new("Folder")
	details.Name = "MountainDetails"
	details.Parent = parent

	for i = 0, 15 do
		local angle = i * (math.pi * 2 / 16) + 0.4
		if isNearEntrance(angle) then
			continue
		end
		local dist = Config.WORLD.MOUNTAIN_INNER + 30 + (i % 4) * 20
		local mx = math.cos(angle) * dist
		local mz = math.sin(angle) * dist
		local h = 20 + (i % 5) * 8

		part({
			Name = "Crack_" .. i,
			Size = Vector3.new(1, 12 + (i % 3) * 4, 8),
			CFrame = CFrame.new(mx, h, mz) * CFrame.Angles(0, angle, math.rad(15)),
			Color = Color3.fromRGB(35, 33, 32),
			Material = Enum.Material.Slate,
			Parent = details,
		})
	end

	for i = 0, 7 do
		buildMineEntrance(details, ENTRANCE_ANGLES[i + 1], i)
	end
end

function WorldBuilder.Build(parent: Instance)
	if not buildTerrainRelief() then
		buildFallbackGround(parent)
	end

	buildCentralHub(parent)
	buildOreDeposits(parent)
	buildMountainDetails(parent)
end

return WorldBuilder
