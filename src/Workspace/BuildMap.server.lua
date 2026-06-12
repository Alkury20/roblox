--[[
	BuildMap.server.lua
	Workspace bootstrap — builds world AND starts game server.
	Runs even when ServerScriptService is broken (Rojo mis-sync).
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

print("[MiningSim] [BuildMap] Script started:", script:GetFullName())

task.wait(0.2)

Lighting.ClockTime = 14
Lighting.Brightness = 2.5

for _, name in { "Baseplate", "PreviewGround" } do
	local obj = workspace:FindFirstChild(name)
	if obj then obj:Destroy() end
end

local modules = ReplicatedStorage:WaitForChild("Modules", 15)
if not modules then
	warn("[MiningSim] [BuildMap] ❌ Modules not found")
	return
end

local GameServer = require(modules:WaitForChild("GameServer"))
GameServer.start("Workspace/BuildMap")
