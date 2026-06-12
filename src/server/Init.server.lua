--[[
	Init.server.lua
	Ensures Remotes exist (backup if not synced via Rojo).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

print("[MiningSim] [Init] Script started:", script:GetFullName())

local shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Logger = shared and require(shared:WaitForChild("Logger")) or nil

local function log(msg: string)
	if Logger then
		Logger.info("Init", msg)
	else
		print("[MiningSim] [Init]", msg)
	end
end

local Config = require(ReplicatedStorage.Shared.Config)

local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
if not remotesFolder then
	log("Creating Remotes folder")
	remotesFolder = Instance.new("Folder")
	remotesFolder.Name = "Remotes"
	remotesFolder.Parent = ReplicatedStorage
else
	log("Remotes folder exists")
end

local function ensureRemote(className: string, name: string)
	local existing = remotesFolder:FindFirstChild(name)
	if not existing or existing.ClassName ~= className then
		if existing then existing:Destroy() end
		local remote = Instance.new(className)
		remote.Name = name
		remote.Parent = remotesFolder
		log("Created remote: " .. name)
	else
		log("Remote OK: " .. name)
	end
end

ensureRemote("RemoteFunction", Config.REMOTES.GetState)
ensureRemote("RemoteEvent", Config.REMOTES.StateUpdated)

log("Init complete ✅")
