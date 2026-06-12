--[[
	00_WorldSetup.server.lua
	Backup map builder (primary: Workspace/BuildMap.server.lua).
]]

print("[MiningSim] [WorldSetup] Script started:", script:GetFullName())

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.Logger)
local MapBuilder = require(ReplicatedStorage.Modules.MapBuilder)

MapBuilder.ApplyWorldLighting()

if workspace:FindFirstChild("MiningWorld") then
	Logger.info("WorldSetup", "MiningWorld already exists — skip")
else
	Logger.info("WorldSetup", "Building MiningWorld...")
	MapBuilder.BuildWorld()
	Logger.info("WorldSetup", "MiningWorld built ✅")
end
