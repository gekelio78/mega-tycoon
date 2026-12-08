-- Calcule les événements programmés (Config.Events) à partir de l'heure UTC.

local Config = require(script.Parent.Config)

local Events = {}

local function activeAt(event, t: number): boolean
	local d = os.date("!*t", t)
	if event.Days and not table.find(event.Days, d.wday) then
		return false
	end
	return d.hour >= event.StartHour and d.hour < event.EndHour
end

-- Événements en cours, multiplicateur total et heure de fin la plus proche
function Events.Active(t: number)
	local names = {}
	local mult = 1
	local endsAt = nil
	local hour = math.floor(t / 3600)
	for _, event in Config.Events do
		if activeAt(event, t) then
			table.insert(names, event.Name)
			mult *= event.Multiplier
			for i = 1, 72 do
				local s = (hour + i) * 3600
				if not activeAt(event, s) then
					endsAt = endsAt and math.min(endsAt, s) or s
					break
				end
			end
		end
	end
	return names, mult, endsAt
end

-- Prochain événement qui va commencer
function Events.Next(t: number)
	local hour = math.floor(t / 3600)
	for i = 1, 24 * 8 do
		local s = (hour + i) * 3600
		for _, event in Config.Events do
			if activeAt(event, s) and not activeAt(event, s - 3600) then
				return event, s
			end
		end
	end
	return nil, nil
end

return Events
