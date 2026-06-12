--[[
	Logger.lua
	Shared debug logger — prints detailed info to Output (Studio → View → Output).
]]

local Logger = {}

local PREFIX = "[MiningSim]"

function Logger.info(tag: string, message: string, ...)
	local extra = { ... }
	if #extra > 0 then
		print(string.format("%s [%s] %s | %s", PREFIX, tag, message, table.concat(extra, " ")))
	else
		print(string.format("%s [%s] %s", PREFIX, tag, message))
	end
end

function Logger.warn(tag: string, message: string, ...)
	local extra = { ... }
	if #extra > 0 then
		warn(string.format("%s [%s] ⚠ %s | %s", PREFIX, tag, message, table.concat(extra, " ")))
	else
		warn(string.format("%s [%s] ⚠ %s", PREFIX, tag, message))
	end
end

function Logger.error(tag: string, message: string, err: any?)
	if err then
		warn(string.format("%s [%s] ❌ %s → %s", PREFIX, tag, message, tostring(err)))
	else
		warn(string.format("%s [%s] ❌ %s", PREFIX, tag, message))
	end
end

function Logger.trace(tag: string, fn: () -> ())
	local ok, err = pcall(fn)
	if not ok then
		Logger.error(tag, "pcall failed", err)
		return false, err
	end
	return true
end

function Logger.listChildren(parent: Instance, tag: string?)
	local label = tag or parent.Name
	local names = {}
	for _, child in parent:GetChildren() do
		table.insert(names, child.Name .. "(" .. child.ClassName .. ")")
	end
	if #names == 0 then
		Logger.warn(label, "NO CHILDREN in " .. parent:GetFullName())
	else
		Logger.info(label, parent:GetFullName() .. " children (" .. #names .. "):", table.concat(names, ", "))
	end
end

function Logger.auditPlot(plot: Model?)
	if not plot then
		Logger.error("Audit", "plot is nil")
		return
	end

	local alwaysRequired = {
		"PlotPlatform",
		"InfoBoard",
		"NewMinePlate",
		"UpgradePlate",
		"HirePlate",
		"WorkerArea",
		"Workers",
	}

	local mineRequired = {
		"MineStructure",
		"Warehouse",
		"Conveyor",
		"ConveyorPath",
	}

	local hasMine = plot:FindFirstChild("MineStructure") ~= nil
	local required = table.clone(alwaysRequired)
	if hasMine then
		for _, name in mineRequired do
			table.insert(required, name)
		end
	end

	Logger.info("Audit", "Checking plot:", plot:GetFullName())
	local missing = {}
	for _, name in required do
		local obj = plot:FindFirstChild(name)
		if obj then
			Logger.info("Audit", "  ✅", name, "→", obj.ClassName)
		else
			table.insert(missing, name)
			Logger.warn("Audit", "  ❌ MISSING:", name)
		end
	end

	if #missing == 0 then
		Logger.info("Audit", "Plot OK — all objects present")
	else
		Logger.error("Audit", "Plot INCOMPLETE — missing:", table.concat(missing, ", "))
	end

	Logger.listChildren(plot, "Audit")
end

function Logger.auditWorkspace()
	Logger.info("Audit", "─── Workspace snapshot ───")
	Logger.listChildren(workspace, "Workspace")

	local world = workspace:FindFirstChild("MiningWorld")
	if world then
		Logger.listChildren(world, "MiningWorld")
		for _, child in world:GetChildren() do
			if child:IsA("Model") and child.Name:match("_MinePlot$") then
				Logger.auditPlot(child)
			end
		end
	else
		Logger.error("Audit", "MiningWorld NOT FOUND in Workspace")
	end

	Logger.info("Audit", "─── ServerScriptService ───")
	local sss = game:GetService("ServerScriptService")
	Logger.listChildren(sss, "ServerScriptService")

	Logger.info("Audit", "─── ReplicatedStorage ───")
	local rs = game:GetService("ReplicatedStorage")
	Logger.listChildren(rs, "ReplicatedStorage")
	local modules = rs:FindFirstChild("Modules")
	if modules then
		Logger.listChildren(modules, "Modules")
	end
end

return Logger
