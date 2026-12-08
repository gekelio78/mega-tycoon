-- Tous les réglages du jeu sont ici : prix, gains, rebirth, game pass.
-- Change les chiffres pour équilibrer le jeu sans toucher au reste du code.

local Config = {}

Config.StartingCash = 50
Config.PlotCount = 6 -- mets aussi "Max Players" = 6 dans les paramètres du jeu
Config.PlotRadius = 140
Config.DropLifetime = 20
Config.AutosaveInterval = 60
Config.DataStoreName = "MegaTycoonData_v1"
Config.LeaderboardStoreName = "MegaTycoonTop_v1"

Config.ConveyorSpeed = 10
Config.FastConveyorSpeed = 18

-- Rebirth : remet à zéro mais multiplie les gains pour toujours
Config.RebirthBaseCost = 100000
Config.RebirthCostGrowth = 2.5
Config.RebirthBonus = 0.5 -- +50 % par rebirth

-- Bonus viral : jouer avec ses amis rapporte plus
Config.FriendBonus = 0.2 -- +20 % par ami dans le serveur
Config.MaxFriendBonus = 1.0 -- plafond +100 %

-- Retour quotidien : récompense qui grandit chaque jour d'affilée (puis recommence)
Config.DailyRewards = { 100, 250, 500, 1000, 2500, 5000, 15000 }

-- Gains pendant l'absence (le joueur a une raison de revenir)
Config.OfflineMaxHours = 8
Config.OfflineRate = 0.25 -- 25 % des gains normaux

-- Codes promo à donner sur TikTok / Discord (code = argent offert)
Config.Codes = {
	LANCEMENT = 500,
	MERCI100 = 2000,
}

-- Événements automatiques, en heure UTC (Paris = UTC+1 l'hiver, UTC+2 l'été)
-- Days : 1 = dimanche ... 7 = samedi. Sans Days = tous les jours.
Config.Events = {
	{ Name = "Week-end x2", Multiplier = 2, Days = { 7, 1 }, StartHour = 0, EndHour = 24 },
	{ Name = "Happy Hour x3", Multiplier = 3, StartHour = 17, EndHour = 18 },
}

-- Mets l'ID de ton game pass "x2 Cash" (0 = désactivé)
Config.GamePasses = {
	DoubleCash = 0,
}

-- Progression. Type : Dropper, Upgrader, Speed, Walls
-- Slot = position sur le tapis (de -26 à 26)
Config.Items = {
	{ Id = "dropper_1", Name = "Dropper basique", Type = "Dropper", Price = 25, Value = 1, Interval = 2, Slot = -26, Color = Color3.fromRGB(163, 162, 165) },
	{ Id = "dropper_2", Name = "Dropper bronze", Type = "Dropper", Price = 120, Value = 4, Interval = 2, Slot = -18, Requires = "dropper_1", Color = Color3.fromRGB(205, 127, 50) },
	{ Id = "conveyor_speed", Name = "Tapis turbo", Type = "Speed", Price = 300, Requires = "dropper_2", Color = Color3.fromRGB(0, 170, 255) },
	{ Id = "dropper_3", Name = "Dropper argent", Type = "Dropper", Price = 600, Value = 10, Interval = 2, Slot = -10, Requires = "dropper_2", Color = Color3.fromRGB(220, 220, 230) },
	{ Id = "upgrader_1", Name = "Laser x2", Type = "Upgrader", Price = 1500, Multiplier = 2, Slot = 18, Requires = "dropper_3", Color = Color3.fromRGB(0, 255, 120) },
	{ Id = "walls", Name = "Murs de la base", Type = "Walls", Price = 2500, Requires = "upgrader_1", Color = Color3.fromRGB(90, 90, 110) },
	{ Id = "dropper_4", Name = "Dropper or", Type = "Dropper", Price = 6000, Value = 30, Interval = 2, Slot = -2, Requires = "upgrader_1", Color = Color3.fromRGB(255, 200, 0) },
	{ Id = "dropper_5", Name = "Dropper diamant", Type = "Dropper", Price = 20000, Value = 90, Interval = 2, Slot = 6, Requires = "dropper_4", Color = Color3.fromRGB(80, 230, 255) },
	{ Id = "upgrader_2", Name = "Laser x3", Type = "Upgrader", Price = 45000, Multiplier = 3, Slot = 26, Requires = "dropper_5", Color = Color3.fromRGB(255, 0, 200) },
	{ Id = "mega_dropper", Name = "MÉGA dropper", Type = "Dropper", Price = 90000, Value = 300, Interval = 1.5, Slot = 12, Requires = "upgrader_2", Color = Color3.fromRGB(255, 60, 60) },
}

function Config.RebirthCost(rebirths: number): number
	return math.floor(Config.RebirthBaseCost * Config.RebirthCostGrowth ^ rebirths)
end

function Config.RebirthMultiplier(rebirths: number): number
	return 1 + rebirths * Config.RebirthBonus
end

return Config
