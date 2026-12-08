-- Sauvegarde des joueurs (DataStore).
-- Si le chargement échoue, on ne sauvegarde PAS pour ne jamais écraser une vraie sauvegarde.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local DataService = {}

local store = nil
local okStore, storeOrErr = pcall(function()
	return DataStoreService:GetDataStore(Config.DataStoreName)
end)
if okStore then
	store = storeOrErr
else
	warn("[Data] DataStore indisponible. Dans Studio : Game Settings > Security > Enable Studio Access to API Services.", storeOrErr)
end

local profiles = {} -- [Player] = { Data = table, CanSave = boolean }

local function newData()
	return {
		Cash = Config.StartingCash,
		Rebirths = 0,
		TotalEarned = 0,
		Owned = {},
		Streak = 0,
		LastDailyDay = 0,
		LastSeen = 0,
		Codes = {},
	}
end

local function keyFor(player: Player): string
	return "player_" .. player.UserId
end

function DataService.Load(player: Player)
	local data = nil
	local loaded = false

	if store then
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return store:GetAsync(keyFor(player))
			end)
			if ok then
				data = result
				loaded = true
				break
			end
			warn("[Data] Échec chargement", player.Name, "essai", attempt, result)
			task.wait(attempt)
		end
	end

	if type(data) ~= "table" then
		data = newData()
	end
	for k, v in newData() do
		if data[k] == nil then
			data[k] = v
		end
	end

	profiles[player] = { Data = data, CanSave = loaded }
	return data
end

function DataService.Get(player: Player)
	local profile = profiles[player]
	return profile and profile.Data or nil
end

function DataService.Save(player: Player)
	local profile = profiles[player]
	if not profile or not profile.CanSave or not store then
		return
	end
	local data = profile.Data
	data.LastSeen = os.time()
	local ok, err = pcall(function()
		store:UpdateAsync(keyFor(player), function()
			return data
		end)
	end)
	if not ok then
		warn("[Data] Échec sauvegarde", player.Name, err)
	end
end

function DataService.Release(player: Player)
	DataService.Save(player)
	profiles[player] = nil
end

return DataService
