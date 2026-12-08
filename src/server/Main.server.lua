-- Cerveau du tycoon : parcelles, argent, achats, drops, rebirth, bonus amis, game pass.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Events = require(ReplicatedStorage.Shared.Events)
local DataService = require(script.Parent.DataService)
local Leaderboard = require(script.Parent.Leaderboard)
local Builder = require(script.Parent.PlotBuilder)

---------------------------------------------------------------- Remotes
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local notify = Instance.new("RemoteEvent")
notify.Name = "Notify"
notify.Parent = remotes
local rebirthRemote = Instance.new("RemoteFunction")
rebirthRemote.Name = "Rebirth"
rebirthRemote.Parent = remotes
local codeRemote = Instance.new("RemoteFunction")
codeRemote.Name = "RedeemCode"
codeRemote.Parent = remotes
remotes.Parent = ReplicatedStorage

---------------------------------------------------------------- Monde
local board = Builder.BuildWorld()
Leaderboard.Start(board)

local tycoonsFolder = Instance.new("Folder")
tycoonsFolder.Name = "Tycoons"
tycoonsFolder.Parent = workspace

local itemIndex = {}
for i, item in Config.Items do
	itemIndex[item.Id] = i
end

local plots = {}
for i = 1, Config.PlotCount do
	local angle = (i - 1) / Config.PlotCount * math.pi * 2
	local pos = Vector3.new(math.cos(angle) * Config.PlotRadius, 0.2, math.sin(angle) * Config.PlotRadius)
	local cf = CFrame.lookAt(pos, Vector3.new(0, 0.2, 0))
	local plot = Builder.BuildPlot(i, cf, tycoonsFolder)
	Builder.SetConveyorSpeed(plot, Config.ConveyorSpeed, false)
	plots[i] = plot
end

local function plotOf(player: Player)
	for _, plot in plots do
		if plot.Owner == player then
			return plot
		end
	end
	return nil
end

---------------------------------------------------------------- Argent
local function getMultiplier(player: Player): number
	local data = DataService.Get(player)
	if not data then
		return 1
	end
	local mult = Config.RebirthMultiplier(data.Rebirths)
	mult *= 1 + (player:GetAttribute("FriendBonus") or 0)
	if player:GetAttribute("DoubleCash") then
		mult *= 2
	end
	mult *= ReplicatedStorage:GetAttribute("EventMult") or 1
	return mult
end

local function updateStats(player: Player)
	local data = DataService.Get(player)
	local stats = player:FindFirstChild("leaderstats")
	if not data or not stats then
		return
	end
	stats.Cash.Value = math.floor(data.Cash)
	stats.Rebirths.Value = data.Rebirths
	player:SetAttribute("Multiplier", getMultiplier(player))
end

local function addCash(player: Player, amount: number)
	local data = DataService.Get(player)
	if not data then
		return
	end
	amount = math.floor(amount)
	data.Cash += amount
	data.TotalEarned += amount
	updateStats(player)
end

---------------------------------------------------------------- Objets et boutons
local refreshButtons -- déclarée plus bas

local function buildItem(plot, item)
	if item.Type == "Speed" then
		Builder.SetConveyorSpeed(plot, Config.FastConveyorSpeed, true)
		return
	end
	local laser = Builder.BuildItem(plot, item)
	if laser then
		local flag = "Up_" .. item.Id
		laser.Touched:Connect(function(hit)
			local value = hit:GetAttribute("DropValue")
			if value and not hit:GetAttribute(flag) then
				hit:SetAttribute(flag, true)
				hit:SetAttribute("DropValue", value * item.Multiplier)
				hit.Color = item.Color
				hit.Size *= 1.15
			end
		end)
	end
end

local function clearPlot(plot)
	plot.Items:ClearAllChildren()
	plot.Buttons:ClearAllChildren()
	plot.Drops:ClearAllChildren()
	plot.NextDrop = {}
	Builder.SetConveyorSpeed(plot, Config.ConveyorSpeed, false)
end

local function purchase(player: Player, item)
	local data = DataService.Get(player)
	if not data or data.Owned[item.Id] then
		return
	end
	if item.Requires and not data.Owned[item.Requires] then
		return
	end
	if data.Cash < item.Price then
		notify:FireClient(player, "need", "Il te manque " .. Format.Money(item.Price - data.Cash) .. " !")
		return
	end
	data.Cash -= item.Price
	data.Owned[item.Id] = true
	updateStats(player)

	local plot = plotOf(player)
	if plot then
		buildItem(plot, item)
		refreshButtons(plot)
	end
	notify:FireClient(player, "buy", item.Name .. " acheté !")
end

local cooldown = {}

function refreshButtons(plot)
	plot.Buttons:ClearAllChildren()
	local owner = plot.Owner
	local data = owner and DataService.Get(owner)
	if not data then
		return
	end
	for i, item in Config.Items do
		local unlocked = not item.Requires or data.Owned[item.Requires]
		if not data.Owned[item.Id] and unlocked then
			local pad = Builder.MakeButton(plot, item, i, Format.Money(item.Price))
			pad.Touched:Connect(function(hit)
				local player = Players:GetPlayerFromCharacter(hit.Parent)
				if not player or player ~= plot.Owner or cooldown[pad] then
					return
				end
				cooldown[pad] = true
				purchase(player, item)
				task.delay(1, function()
					cooldown[pad] = nil
				end)
			end)
		end
	end
end

---------------------------------------------------------------- Parcelles
local function sendHome(player: Player, character: Model)
	local plot = plotOf(player)
	if not plot then
		return
	end
	if character:WaitForChild("HumanoidRootPart", 5) then
		task.wait(0.1)
		character:PivotTo(plot.CFrame * CFrame.new(0, 4, -38) * CFrame.Angles(0, math.pi, 0))
	end
end

local function assignPlot(player: Player)
	for _, plot in plots do
		if not plot.Owner then
			plot.Owner = player
			player:SetAttribute("PlotIndex", plot.Index)
			plot.SignLabel.Text = "Tycoon de " .. player.DisplayName
			local data = DataService.Get(player)
			for _, item in Config.Items do
				if data.Owned[item.Id] then
					buildItem(plot, item)
				end
			end
			refreshButtons(plot)
			return plot
		end
	end
	notify:FireClient(player, "need", "Serveur plein, change de serveur !")
	return nil
end

local function freePlot(plot)
	plot.Owner = nil
	plot.SignLabel.Text = "Tycoon libre"
	clearPlot(plot)
end

---------------------------------------------------------------- Drops (boucle unique, légère)
local function spawnDrop(plot, item)
	local drop = Builder.MakeDrop(plot, item)
	drop:SetAttribute("DropValue", item.Value)
	drop:SetNetworkOwner(nil)
	Debris:AddItem(drop, Config.DropLifetime)
end

for _, plot in plots do
	plot.Collector.Touched:Connect(function(hit)
		local value = hit:GetAttribute("DropValue")
		if not value or hit:GetAttribute("Collected") then
			return
		end
		hit:SetAttribute("Collected", true)
		hit:Destroy()
		local owner = plot.Owner
		if owner then
			addCash(owner, value * getMultiplier(owner))
		end
	end)
end

task.spawn(function()
	while true do
		local now = os.clock()
		for _, plot in plots do
			local owner = plot.Owner
			local data = owner and DataService.Get(owner)
			if data then
				for _, item in Config.Items do
					if item.Type == "Dropper" and data.Owned[item.Id] then
						if now >= (plot.NextDrop[item.Id] or 0) then
							plot.NextDrop[item.Id] = now + item.Interval
							spawnDrop(plot, item)
						end
					end
				end
			end
		end
		task.wait(0.1)
	end
end)

---------------------------------------------------------------- Bonus amis (viral)
local function recomputeFriendBonus()
	for _, p in Players:GetPlayers() do
		task.spawn(function()
			local count = 0
			for _, other in Players:GetPlayers() do
				if other ~= p then
					local ok, isFriend = pcall(function()
						return p:IsFriendsWith(other.UserId)
					end)
					if ok and isFriend then
						count += 1
					end
				end
			end
			if p.Parent then
				p:SetAttribute("FriendBonus", math.min(count * Config.FriendBonus, Config.MaxFriendBonus))
				updateStats(p)
			end
		end)
	end
end

---------------------------------------------------------------- Game pass x2
local function checkDoubleCash(player: Player)
	local id = Config.GamePasses.DoubleCash
	if id == 0 then
		return
	end
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
	end)
	if ok and owns then
		player:SetAttribute("DoubleCash", true)
	end
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if purchased and passId == Config.GamePasses.DoubleCash then
		player:SetAttribute("DoubleCash", true)
		updateStats(player)
		notify:FireAllClients("rebirth", player.DisplayName .. " a débloqué x2 CASH !")
	end
end)

---------------------------------------------------------------- Rebirth
rebirthRemote.OnServerInvoke = function(player: Player)
	local data = DataService.Get(player)
	if not data then
		return false, "Chargement en cours..."
	end
	local cost = Config.RebirthCost(data.Rebirths)
	if data.Cash < cost then
		return false, "Il te faut " .. Format.Money(cost) .. " pour Rebirth"
	end
	data.Rebirths += 1
	data.Cash = Config.StartingCash
	data.Owned = {}

	local plot = plotOf(player)
	if plot then
		clearPlot(plot)
		refreshButtons(plot)
	end
	updateStats(player)
	notify:FireAllClients("rebirth", "♻️ " .. player.DisplayName .. " a fait Rebirth #" .. data.Rebirths .. " !")
	return true, "Rebirth réussi ! Gains " .. Format.Multiplier(Config.RebirthMultiplier(data.Rebirths))
end

---------------------------------------------------------------- Codes promo
codeRemote.OnServerInvoke = function(player: Player, code)
	local data = DataService.Get(player)
	if not data or type(code) ~= "string" or #code > 30 then
		return false, "Code invalide"
	end
	local cleaned = string.upper((string.gsub(code, "%s", "")))
	local reward = Config.Codes[cleaned]
	if not reward then
		return false, "Code invalide"
	end
	if data.Codes[cleaned] then
		return false, "Code déjà utilisé"
	end
	data.Codes[cleaned] = true
	reward = math.floor(reward * Config.RebirthMultiplier(data.Rebirths))
	addCash(player, reward)
	return true, "Code activé : +" .. Format.Money(reward)
end

---------------------------------------------------------------- Événements programmés
task.spawn(function()
	local lastMult = nil
	while true do
		local now = os.time()
		local names, mult, endsAt = Events.Active(now)
		local nextEvent, nextStart = Events.Next(now)
		ReplicatedStorage:SetAttribute("EventText", table.concat(names, " + "))
		ReplicatedStorage:SetAttribute("EventMult", mult)
		ReplicatedStorage:SetAttribute("EventEnds", endsAt or 0)
		ReplicatedStorage:SetAttribute("NextEventName", nextEvent and nextEvent.Name or "")
		ReplicatedStorage:SetAttribute("NextEventStart", nextStart or 0)
		if mult ~= lastMult then
			if lastMult ~= nil and mult > lastMult then
				notify:FireAllClients("rebirth", "🎉 " .. table.concat(names, " + ") .. " commence !")
			end
			lastMult = mult
			for _, player in Players:GetPlayers() do
				updateStats(player)
			end
		end
		task.wait(5)
	end
end)

---------------------------------------------------------------- Récompenses de retour
local function incomePerSecond(data): number
	local base, upgrade = 0, 1
	for _, item in Config.Items do
		if data.Owned[item.Id] then
			if item.Type == "Dropper" then
				base += item.Value / item.Interval
			elseif item.Type == "Upgrader" then
				upgrade *= item.Multiplier
			end
		end
	end
	return base * upgrade * Config.RebirthMultiplier(data.Rebirths)
end

local function grantReturnRewards(player: Player, data)
	local now = os.time()
	local messages = {}

	if data.LastSeen > 0 then
		local away = math.min(now - data.LastSeen, Config.OfflineMaxHours * 3600)
		local earned = math.floor(incomePerSecond(data) * away * Config.OfflineRate)
		if away >= 300 and earned > 0 then
			data.Cash += earned
			data.TotalEarned += earned
			table.insert(messages, { "buy", "💤 Pendant ton absence : +" .. Format.Money(earned) })
		end
	end

	local today = math.floor(now / 86400)
	if today > data.LastDailyDay then
		data.Streak = (data.LastDailyDay == today - 1) and data.Streak + 1 or 1
		data.LastDailyDay = today
		local base = Config.DailyRewards[(data.Streak - 1) % #Config.DailyRewards + 1]
		local reward = math.floor(base * Config.RebirthMultiplier(data.Rebirths))
		data.Cash += reward
		table.insert(messages, { "daily", "🎁 Jour " .. data.Streak .. " d'affilée : +" .. Format.Money(reward) .. " (reviens demain !)" })
	end

	task.delay(4, function()
		for _, msg in messages do
			if player.Parent then
				notify:FireClient(player, msg[1], msg[2])
			end
			task.wait(1.5)
		end
	end)
end

---------------------------------------------------------------- Joueurs
local function onPlayerAdded(player: Player)
	local data = DataService.Load(player)
	if not player.Parent then
		DataService.Release(player)
		return
	end
	grantReturnRewards(player, data)

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local cash = Instance.new("IntValue")
	cash.Name = "Cash"
	cash.Parent = stats
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = stats
	stats.Parent = player

	checkDoubleCash(player)
	assignPlot(player)
	updateStats(player)

	player.CharacterAdded:Connect(function(character)
		sendHome(player, character)
	end)
	if player.Character then
		task.spawn(sendHome, player, player.Character)
	end

	recomputeFriendBonus()
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	local data = DataService.Get(player)
	if data then
		Leaderboard.Submit(player.UserId, data.TotalEarned)
	end
	DataService.Release(player)
	local plot = plotOf(player)
	if plot then
		freePlot(plot)
	end
	task.defer(recomputeFriendBonus)
end)

-- Sauvegarde automatique
task.spawn(function()
	while true do
		task.wait(Config.AutosaveInterval)
		for _, player in Players:GetPlayers() do
			local data = DataService.Get(player)
			if data then
				task.spawn(function()
					DataService.Save(player)
					Leaderboard.Submit(player.UserId, data.TotalEarned)
				end)
			end
		end
	end
end)

-- Sauvegarde quand le serveur s'arrête
game:BindToClose(function()
	local pending = 0
	for _, player in Players:GetPlayers() do
		pending += 1
		task.spawn(function()
			DataService.Save(player)
			pending -= 1
		end)
	end
	local start = os.clock()
	while pending > 0 and os.clock() - start < 25 do
		task.wait()
	end
end)
