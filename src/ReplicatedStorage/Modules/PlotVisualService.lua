--[[
	PlotVisualService.lua
	Runtime visuals: info board, ore conveyor, income popups, mine setup, worker NPCs.
]]

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local MapBuilder = require(ReplicatedStorage.Modules.MapBuilder)

local PlotVisualService = {}

local function formatMoney(amount: number): string
	return string.format("$%s", tostring(math.floor(amount)))
end

local function formatShortfall(cost: number?, money: number): string
	if not cost then
		return "MAX"
	end
	local need = math.max(0, math.ceil(cost - money))
	if need <= 0 then
		return formatMoney(cost)
	end
	return "NEED " .. formatMoney(need)
end

local function getInfoGui(plot: Model): SurfaceGui?
	local board = plot:FindFirstChild("InfoBoard")
	if board and board:IsA("BasePart") then
		local gui = board:FindFirstChild("TerminalGui")
		if gui and gui:IsA("SurfaceGui") then
			return gui
		end
	end
	return nil
end

local function setLabel(gui: SurfaceGui, name: string, text: string)
	local label = gui:FindFirstChild(name, true)
	if label and label:IsA("TextLabel") then
		label.Text = text
	end
end

local function setPlateBillboard(plate: BasePart, text: string)
	local billboard = plate:FindFirstChildOfClass("BillboardGui")
	if billboard then
		local lbl = billboard:FindFirstChildOfClass("TextLabel")
		if lbl then
			lbl.Text = text
		end
	end
end

local function getShaftOreStartCF(plot: Model, shaftIndex: number?): CFrame?
	local mineStructure = plot:FindFirstChild("MineStructure")
	if not mineStructure then
		return nil
	end

	local shaft = if shaftIndex
		then mineStructure:FindFirstChild("Shaft_" .. shaftIndex)
		else mineStructure:FindFirstChild("Shaft_1")

	local spawnPart = shaft and (shaft:FindFirstChild("OreSpawn") or shaft.PrimaryPart)
	if spawnPart and spawnPart:IsA("BasePart") then
		return spawnPart.CFrame + Vector3.new(0, 1.2, 0)
	end
	return nil
end

local function collectSharedBeltPath(plot: Model): { CFrame }
	local path: { CFrame } = {}

	local beltFolder = plot:FindFirstChild("Conveyor")
	if beltFolder then
		local segments: { BasePart } = {}
		for _, child in beltFolder:GetChildren() do
			if child:IsA("BasePart") and child.Name:match("^BeltSegment_0_") then
				table.insert(segments, child)
			end
		end
		table.sort(segments, function(a, b)
			local ai = tonumber(a.Name:match("_(%d+)$")) or 0
			local bi = tonumber(b.Name:match("_(%d+)$")) or 0
			return ai < bi
		end)
		for _, seg in segments do
			table.insert(path, seg.CFrame + Vector3.new(0, seg.Size.Y / 2 + 0.6, 0))
		end
	end

	if #path == 0 then
		local mineStart = getShaftOreStartCF(plot, 1)
		if mineStart then
			table.insert(path, mineStart)
		end
	end

	local warehouse = plot:FindFirstChild("Warehouse")
	if warehouse and warehouse:IsA("BasePart") then
		table.insert(path, warehouse.CFrame + Vector3.new(0, warehouse.Size.Y / 2 + 1, 0))
	end

	return path
end

local function createOreChunk(): Part
	local ore = Instance.new("Part")
	ore.Name = "OreChunk"
	ore.Size = Vector3.new(1.6, 1.3, 1.6)
	ore.Shape = Enum.PartType.Ball
	ore.Material = Enum.Material.Slate
	ore.Color = Color3.fromRGB(110, 85, 60)
	ore.Anchored = true
	ore.CanCollide = false
	ore.CastShadow = true

	local highlight = Instance.new("Highlight")
	highlight.FillColor = Color3.fromRGB(180, 140, 90)
	highlight.OutlineColor = Color3.fromRGB(80, 60, 40)
	highlight.FillTransparency = 0.5
	highlight.Parent = ore

	return ore
end

local function moveOreAlongPath(ore: Part, path: { CFrame }, onComplete: () -> ())
	if #path == 0 then
		if ore.Parent then ore:Destroy() end
		onComplete()
		return
	end

	task.spawn(function()
		local currentCF = path[1]
		ore.CFrame = currentCF

		for i = 2, #path do
			if not ore.Parent then break end

			local fromCF = ore.CFrame
			local toCF = path[i]
			local distance = (toCF.Position - fromCF.Position).Magnitude
			if distance >= 0.05 then
				local duration = math.max(distance / Config.ORE_CONVEYOR_SPEED, 0.15)
				local spin = distance / 2.5

				local tween = TweenService:Create(ore, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
					CFrame = toCF * CFrame.Angles(spin, 0, 0),
				})
				tween:Play()
				tween.Completed:Wait()
			end
		end

		if ore.Parent then
			local shrink = TweenService:Create(ore, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Size = Vector3.new(0.2, 0.2, 0.2),
				Transparency = 1,
			})
			shrink:Play()
			shrink.Completed:Wait()
			ore:Destroy()
		end

		onComplete()
	end)
end

function PlotVisualService.UpdateInfoBoard(plot: Model, player: Player, state)
	local gui = getInfoGui(plot)
	if not gui then return end

	local incomePerSec = state.incomePerSecond or 0
	local orePrice = state.oreSellPrice or Config.ORE_SELL_PRICE_BASE

	if state.hasMine then
		local upgradeText = if state.upgradeCost
			then formatMoney(state.upgradeCost) .. (if state.canUpgrade then "" else " (need more $)")
			else "MAX LEVEL"
		local newMineText = if state.newMineCost
			then formatMoney(state.newMineCost) .. (if state.canBuyNewMine then "" else " (need more $)")
			else "MAX SHAFTS"

		setLabel(gui, "LevelValue", string.format("Lv.%d — $%d/ore", state.mineLevel, orePrice))
		setLabel(gui, "ShaftsValue", string.format("%d / %d shafts", state.mineCount or 1, state.maxMineShafts or 4))
		setLabel(gui, "ProductionValue", string.format("$%.1f/s • %d ore/tick", incomePerSec, state.orePerTick or 0))
		setLabel(gui, "MinerOutputValue", string.format("%d ore / miner • %d / shaft", Config.ORE_PER_MINER_PER_TICK, Config.ORE_PER_SHAFT_PER_TICK))
		setLabel(gui, "UpgradeValue", upgradeText)
		setLabel(gui, "NewMineValue", newMineText)
	else
		setLabel(gui, "LevelValue", "NONE — buy a shaft!")
		setLabel(gui, "ShaftsValue", "0 shafts")
		setLabel(gui, "ProductionValue", "$0 / sec")
		setLabel(gui, "MinerOutputValue", "—")
		setLabel(gui, "UpgradeValue", "— need shaft first")
		setLabel(gui, "NewMineValue", formatMoney(state.newMineCost or Config.FIRST_SHAFT_COST) .. " to start")
	end

	setLabel(gui, "CompanyValue", player.Name .. " Mining Co.")
	setLabel(gui, "BalanceValue", formatMoney(state.money))
	setLabel(gui, "WorkersValue", if state.hasMine
		then string.format("%d miners", state.minerCount or 1)
		else "0 miners")

	if state.hasMine then
		setLabel(gui, "HireValue", formatMoney(state.hireCost) .. (if state.canHire then "" else " (need more $)"))
	else
		setLabel(gui, "HireValue", "— need shaft first")
	end
end

function PlotVisualService.UpdatePlateStates(plot: Model, state)
	local upgradePlate = plot:FindFirstChild("UpgradePlate")
	local newMinePlate = plot:FindFirstChild("NewMinePlate")
	local hirePlate = plot:FindFirstChild("HirePlate")
	local money = state.money or 0

	if newMinePlate and newMinePlate:IsA("BasePart") then
		if state.newMineCost then
			if state.canBuyNewMine then
				setPlateBillboard(newMinePlate, "⛏ NEW SHAFT — " .. formatMoney(state.newMineCost))
			else
				setPlateBillboard(newMinePlate, "⛏ " .. formatShortfall(state.newMineCost, money))
			end
			newMinePlate.Color = if state.canBuyNewMine then Config.PLATES.NewMine else Config.PLATES.Disabled
		else
			setPlateBillboard(newMinePlate, "⛏ MAX SHAFTS")
			newMinePlate.Color = Config.PLATES.Disabled
		end
		local light = newMinePlate:FindFirstChildOfClass("PointLight")
		if light then light.Enabled = state.canBuyNewMine == true end
	end

	if upgradePlate and upgradePlate:IsA("BasePart") then
		if state.hasMine then
			if state.upgradeCost then
				if state.canUpgrade then
					setPlateBillboard(upgradePlate, "⬆ ORE PRICE — " .. formatMoney(state.upgradeCost))
				else
					setPlateBillboard(upgradePlate, "⬆ " .. formatShortfall(state.upgradeCost, money))
				end
				upgradePlate.Color = if state.canUpgrade then Config.PLATES.Upgrade else Config.PLATES.Disabled
			else
				setPlateBillboard(upgradePlate, "⬆ MAX PRICE")
				upgradePlate.Color = Config.PLATES.Disabled
			end
		else
			setPlateBillboard(upgradePlate, "🔒 NEED SHAFT")
			upgradePlate.Color = Config.PLATES.Disabled
		end
		local light = upgradePlate:FindFirstChildOfClass("PointLight")
		if light then light.Enabled = state.canUpgrade == true end
	end

	if hirePlate and hirePlate:IsA("BasePart") then
		if state.hasMine then
			local cost = state.hireCost or Config.WORKER_BASE_COST
			if state.canHire then
				setPlateBillboard(hirePlate, "👷 HIRE — " .. formatMoney(cost))
			else
				setPlateBillboard(hirePlate, "👷 " .. formatShortfall(cost, money))
			end
			hirePlate.Color = if state.canHire then Config.PLATES.Hire else Config.PLATES.Disabled
			local light = hirePlate:FindFirstChildOfClass("PointLight")
			if light then light.Enabled = state.canHire == true end
		else
			setPlateBillboard(hirePlate, "🔒 NEED SHAFT")
			hirePlate.Color = Config.PLATES.Disabled
			local light = hirePlate:FindFirstChildOfClass("PointLight")
			if light then light.Enabled = false end
		end
	end
end

function PlotVisualService.FlashPlate(plate: BasePart, glowColor: Color3)
	local original = plate.Color
	plate.Color = glowColor
	task.delay(0.25, function()
		if plate.Parent then plate.Color = original end
	end)
end

function PlotVisualService.ShowIncomePopup(plot: Model, amount: number)
	local warehouse = plot:FindFirstChild("Warehouse")
	if not warehouse or not warehouse:IsA("BasePart") then return end

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.new(0, 120, 0, 40)
	billboard.StudsOffset = Vector3.new(0, 4, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = warehouse

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "+" .. formatMoney(amount)
	label.TextColor3 = Config.HUD.Money
	label.TextStrokeTransparency = 0.5
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = billboard

	TweenService:Create(billboard, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		StudsOffset = Vector3.new(0, 10, 0),
	}):Play()

	task.delay(1.2, function() billboard:Destroy() end)
end

function PlotVisualService.PlayMinerSwing(plot: Model, workerIndex: number?)
	local workersFolder = plot:FindFirstChild("Workers")
	if not workersFolder then return end

	local index = workerIndex or 1
	local npc = workersFolder:FindFirstChild("Worker_" .. index)
	if not npc or not npc:IsA("Model") then return end

	local pickaxe = npc:FindFirstChild("Pickaxe")
	local root = npc.PrimaryPart
	if not pickaxe or not pickaxe:IsA("BasePart") or not root then return end

	local restCF = root.CFrame * CFrame.new(1.1, 0, -0.5) * CFrame.Angles(math.rad(35), math.rad(15), 0)
	local swingCF = root.CFrame * CFrame.new(1.2, 0.4, -0.9) * CFrame.Angles(math.rad(-65), math.rad(20), 0)

	local swing = TweenService:Create(pickaxe, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = swingCF,
	})
	local recover = TweenService:Create(pickaxe, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		CFrame = restCF,
	})
	pickaxe.CFrame = restCF
	swing:Play()
	swing.Completed:Wait()
	recover:Play()
end

function PlotVisualService.SpawnOreOnConveyor(plot: Model, shaftIndex: number?, workerIndex: number?, onDelivered: () -> ())
	if workerIndex then
		task.spawn(function()
			PlotVisualService.PlayMinerSwing(plot, workerIndex)
		end)
	end

	local path = collectSharedBeltPath(plot)
	if #path < 2 then
		onDelivered()
		return
	end

	local shaftStart = getShaftOreStartCF(plot, shaftIndex or 1)
	if shaftStart then
		path[1] = shaftStart
	end

	local ore = createOreChunk()
	ore.Parent = plot
	moveOreAlongPath(ore, path, onDelivered)
end

function PlotVisualService.ProcessVisualTick(
	plot: Model,
	orePerMiner: { number },
	orePerShaft: { number },
	earningsPerOre: number,
	onEachDelivery: () -> ()
)
	local delayIndex = 0

	for minerIndex, oreCount in orePerMiner do
		for _ = 1, oreCount do
			delayIndex += 1
			local miner = minerIndex
			local stagger = (delayIndex - 1) * Config.ORE_SPAWN_STAGGER
			task.delay(stagger, function()
				PlotVisualService.SpawnOreOnConveyor(plot, 1, miner, function()
					PlotVisualService.ShowIncomePopup(plot, earningsPerOre)
					onEachDelivery()
				end)
			end)
		end
	end

	for shaftIndex, oreCount in orePerShaft do
		for _ = 1, oreCount do
			delayIndex += 1
			local shaft = shaftIndex
			local stagger = (delayIndex - 1) * Config.ORE_SPAWN_STAGGER
			task.delay(stagger, function()
				PlotVisualService.SpawnOreOnConveyor(plot, shaft, nil, function()
					PlotVisualService.ShowIncomePopup(plot, earningsPerOre)
					onEachDelivery()
				end)
			end)
		end
	end
end

function PlotVisualService.SetupMineLayout(plot: Model, mineCount: number, mineLevel: number)
	local plotIndex = plot:GetAttribute("PlotIndex") or 0
	local plotOffset = Config.GetPlotOffset(plotIndex)

	MapBuilder.ClearMineInfrastructure(plot)

	if mineCount >= 1 then
		MapBuilder.BuildMineShafts(plot, plotOffset, mineCount, mineLevel)
	end
end

function PlotVisualService.SetupMineLevel(plot: Model, level: number)
	local mineStructure = plot:FindFirstChild("MineStructure")
	local shaftCount = 0
	if mineStructure then
		for _, child in mineStructure:GetChildren() do
			if child.Name:match("^Shaft_") then
				shaftCount += 1
			end
		end
	end
	PlotVisualService.SetupMineLayout(plot, math.max(shaftCount, if level >= 1 then 1 else 0), level)
end

function PlotVisualService.RebuildMine(plot: Model, _player: Player, mineCount: number, mineLevel: number)
	PlotVisualService.SetupMineLayout(plot, mineCount, mineLevel)
end

function PlotVisualService.SpawnWorkerNPC(plot: Model, workerIndex: number)
	local workersFolder = plot:FindFirstChild("Workers")
	if not workersFolder or workersFolder:FindFirstChild("Worker_" .. workerIndex) then return end
	if not plot:FindFirstChild("MineStructure") then return end

	local mineStructure = plot:FindFirstChild("MineStructure")
	local primaryShaft = mineStructure and mineStructure:FindFirstChild("Shaft_1")
	local mineTarget = primaryShaft and primaryShaft:FindFirstChild("WorkerTarget")
	local targetPos = if mineTarget and mineTarget:IsA("BasePart") then mineTarget.Position else plot:GetPivot().Position

	local offsetX = ((workerIndex - 1) % 3) * 3.5 - 3.5
	local basePos = targetPos + Vector3.new(offsetX, 0, 1.5)

	local npc = Instance.new("Model")
	npc.Name = "Worker_" .. workerIndex

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(1, 1, 1)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CFrame = CFrame.new(basePos + Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, math.rad(180), 0)
	root.Parent = npc

	local torso = Instance.new("Part")
	torso.Name = "Torso"
	torso.Size = Vector3.new(2, 2.2, 1)
	torso.Color = Color3.fromRGB(45, 95, 160)
	torso.Material = Enum.Material.Fabric
	torso.Anchored = true
	torso.CanCollide = false
	torso.CFrame = root.CFrame
	torso.Parent = npc

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(1.2, 1.2, 1.2)
	head.Shape = Enum.PartType.Ball
	head.Color = Color3.fromRGB(255, 205, 148)
	head.Anchored = true
	head.CanCollide = false
	head.CFrame = root.CFrame * CFrame.new(0, 1.6, 0)
	head.Parent = npc

	local helmet = Instance.new("Part")
	helmet.Name = "Helmet"
	helmet.Size = Vector3.new(1.35, 0.55, 1.35)
	helmet.Color = Color3.fromRGB(255, 210, 50)
	helmet.Material = Enum.Material.SmoothPlastic
	helmet.Anchored = true
	helmet.CanCollide = false
	helmet.CFrame = head.CFrame * CFrame.new(0, 0.35, 0)
	helmet.Parent = npc

	local pickaxe = Instance.new("Part")
	pickaxe.Name = "Pickaxe"
	pickaxe.Size = Vector3.new(0.35, 2.6, 0.35)
	pickaxe.Color = Color3.fromRGB(120, 125, 135)
	pickaxe.Material = Enum.Material.Metal
	pickaxe.Anchored = true
	pickaxe.CanCollide = false
	pickaxe.CFrame = root.CFrame * CFrame.new(1.1, 0, -0.5) * CFrame.Angles(math.rad(35), math.rad(15), 0)
	pickaxe.Parent = npc

	npc.PrimaryPart = root
	npc.Parent = workersFolder

	task.spawn(function()
		while npc.Parent and pickaxe.Parent do
			task.wait(Config.MINE_TICK_INTERVAL * 0.9)
			if npc.Parent then
				PlotVisualService.PlayMinerSwing(plot, workerIndex)
			end
		end
	end)
end

function PlotVisualService.GetVisibleWorkerCount(plot: Model, hiredCount: number): number
	if not plot:FindFirstChild("MineStructure") then
		return 0
	end
	return 1 + hiredCount
end

function PlotVisualService.SyncWorkers(plot: Model, hiredCount: number)
	local workersFolder = plot:FindFirstChild("Workers")
	if not workersFolder then return end

	local visibleCount = PlotVisualService.GetVisibleWorkerCount(plot, hiredCount)

	for _, child in workersFolder:GetChildren() do
		if child:IsA("Model") and child.Name:match("^Worker_") then
			local index = tonumber(child.Name:match("%d+"))
			if index and index > visibleCount then child:Destroy() end
		end
	end

	for i = 1, visibleCount do
		PlotVisualService.SpawnWorkerNPC(plot, i)
	end
end

return PlotVisualService
