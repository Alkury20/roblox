--[[
	Diagnostics.server.lua
	Runs 2 seconds after server start and prints full project audit to Output.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

task.defer(function()
	task.wait(2)

	local ok, Logger = pcall(function()
		return require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Logger"))
	end)

	if not ok then
		warn("[MiningSim] [Diagnostics] Logger not found — is Shared/Logger.lua synced?")
		return
	end

	Logger.info("Diagnostics", "========== STARTUP AUDIT (t+2s) ==========")
	Logger.auditWorkspace()

	local players = game:GetService("Players"):GetPlayers()
	Logger.info("Diagnostics", "Players online:", #players)
	for _, player in players do
		Logger.info("Diagnostics", "  Player:", player.Name, "UserId=" .. player.UserId)
	end

	Logger.info("Diagnostics", "========== END AUDIT ==========")
end)

print("[MiningSim] [Diagnostics] Scheduled — audit in 2 seconds")
