--[[
	Main.server.lua
	Thin entry point — delegates to GameServer module.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
print("[MiningSim] [Main] Script started:", script:GetFullName())

local GameServer = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameServer"))
GameServer.start("ServerScriptService/Main")
