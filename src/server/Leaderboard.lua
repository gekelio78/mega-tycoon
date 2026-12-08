-- Classement mondial (top 10 des plus riches de tous les temps), affiché sur un panneau au spawn.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)

local Leaderboard = {}

local ods = nil
local ok, result = pcall(function()
	return DataStoreService:GetOrderedDataStore(Config.LeaderboardStoreName)
end)
if ok then
	ods = result
end

local nameCache = {}

local function nameOf(userId: number): string
	if nameCache[userId] then
		return nameCache[userId]
	end
	local okName, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	nameCache[userId] = okName and name or "???"
	return nameCache[userId]
end

function Leaderboard.Submit(userId: number, value: number)
	if not ods or value <= 0 then
		return
	end
	pcall(function()
		ods:SetAsync(tostring(userId), math.floor(value))
	end)
end

function Leaderboard.Start(board: BasePart)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = board

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0.16, 0)
	title.BackgroundColor3 = Color3.fromRGB(255, 170, 0)
	title.TextColor3 = Color3.new(1, 1, 1)
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.Text = "🏆 TOP 10 DES PLUS RICHES"
	title.Parent = gui

	local list = Instance.new("TextLabel")
	list.Position = UDim2.new(0.05, 0, 0.18, 0)
	list.Size = UDim2.new(0.9, 0, 0.8, 0)
	list.BackgroundTransparency = 1
	list.TextColor3 = Color3.new(1, 1, 1)
	list.Font = Enum.Font.GothamBold
	list.TextScaled = true
	list.TextXAlignment = Enum.TextXAlignment.Left
	list.TextYAlignment = Enum.TextYAlignment.Top
	list.Text = "Chargement..."
	list.Parent = gui

	task.spawn(function()
		while true do
			if ods then
				local okPage, pages = pcall(function()
					return ods:GetSortedAsync(false, 10)
				end)
				if okPage then
					local lines = {}
					for rank, entry in pages:GetCurrentPage() do
						local medal = rank == 1 and "🥇" or rank == 2 and "🥈" or rank == 3 and "🥉" or (rank .. ".")
						table.insert(lines, medal .. " " .. nameOf(tonumber(entry.key) or 0) .. "  " .. Format.Money(entry.value))
					end
					list.Text = #lines > 0 and table.concat(lines, "\n") or "Sois le premier !"
				end
			else
				list.Text = "Classement indisponible dans Studio"
			end
			task.wait(60)
		end
	end)
end

return Leaderboard
