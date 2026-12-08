-- Construit tout le décor par le code : sol, spawn, parcelles, droppers, lasers, boutons.
-- Aucun modèle à importer : le jeu marche dans un place vide.

local Builder = {}

local PLOT_COLORS = {
	Color3.fromRGB(255, 89, 89),
	Color3.fromRGB(89, 160, 255),
	Color3.fromRGB(110, 220, 110),
	Color3.fromRGB(255, 200, 60),
	Color3.fromRGB(190, 110, 255),
	Color3.fromRGB(255, 140, 200),
}

local CONVEYOR_Z = 15

local function part(props)
	local parent = props.Parent
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		if key ~= "Parent" then
			p[key] = value
		end
	end
	p.Parent = parent
	return p
end

local function billboard(adornee: BasePart, size: UDim2, offsetY: number, text: string, color: Color3)
	local gui = Instance.new("BillboardGui")
	gui.Size = size
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 120
	gui.Adornee = adornee
	gui.Parent = adornee

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.Text = text
	label.Parent = gui
	return label
end

function Builder.BuildWorld()
	if not workspace:FindFirstChild("Baseplate") then
		part({
			Name = "Baseplate",
			Size = Vector3.new(1200, 2, 1200),
			Position = Vector3.new(0, -1, 0),
			Color = Color3.fromRGB(90, 170, 80),
			Material = Enum.Material.Grass,
			Parent = workspace,
		})
	end

	if not workspace:FindFirstChildWhichIsA("SpawnLocation", true) then
		local spawn = Instance.new("SpawnLocation")
		spawn.Anchored = true
		spawn.Size = Vector3.new(14, 1, 14)
		spawn.Position = Vector3.new(0, 0.5, 0)
		spawn.Color = Color3.fromRGB(255, 255, 255)
		spawn.Material = Enum.Material.Neon
		spawn.Neutral = true
		spawn.Parent = workspace
	end

	local board = part({
		Name = "LeaderboardBoard",
		Size = Vector3.new(20, 14, 1),
		CFrame = CFrame.lookAt(Vector3.new(0, 9, -26), Vector3.new(0, 9, 0)),
		Color = Color3.fromRGB(30, 30, 45),
		Material = Enum.Material.SmoothPlastic,
		Parent = workspace,
	})
	return board
end

-- Crée une parcelle vide. Repère local : -Z = entrée (vers le spawn), +X = sens du tapis.
function Builder.BuildPlot(index: number, cf: CFrame, parent: Instance)
	local color = PLOT_COLORS[(index - 1) % #PLOT_COLORS + 1]

	local model = Instance.new("Model")
	model.Name = "Plot" .. index
	model.Parent = parent

	local function at(x: number, y: number, z: number): CFrame
		return cf * CFrame.new(x, y, z)
	end

	part({ Name = "Base", Size = Vector3.new(90, 1, 90), CFrame = at(0, -0.5, 0), Color = color, Material = Enum.Material.Concrete, Parent = model })
	part({ Name = "Path", Size = Vector3.new(10, 1.02, 40), CFrame = at(0, -0.49, -65), Color = Color3.fromRGB(200, 200, 200), Material = Enum.Material.Cobblestone, Parent = model })

	local conveyor = part({ Name = "Conveyor", Size = Vector3.new(66, 1, 6), CFrame = at(0, 0.5, CONVEYOR_Z), Color = Color3.fromRGB(45, 45, 50), Material = Enum.Material.DiamondPlate, Parent = model })
	part({ Name = "RailA", Size = Vector3.new(66, 2, 0.5), CFrame = at(0, 1, CONVEYOR_Z - 3.25), Color = Color3.fromRGB(70, 70, 80), Parent = model })
	part({ Name = "RailB", Size = Vector3.new(66, 2, 0.5), CFrame = at(0, 1, CONVEYOR_Z + 3.25), Color = Color3.fromRGB(70, 70, 80), Parent = model })
	part({ Name = "EndStop", Size = Vector3.new(0.5, 2, 6), CFrame = at(-33.25, 1, CONVEYOR_Z), Color = Color3.fromRGB(70, 70, 80), Parent = model })

	local collector = part({ Name = "Collector", Size = Vector3.new(7, 1, 8), CFrame = at(36.5, 0.5, CONVEYOR_Z), Color = Color3.fromRGB(255, 215, 0), Material = Enum.Material.Neon, Parent = model })
	part({ Name = "CollectorWall", Size = Vector3.new(1, 4, 8), CFrame = at(40.5, 2, CONVEYOR_Z), Color = Color3.fromRGB(255, 170, 0), Parent = model })
	billboard(collector, UDim2.fromOffset(200, 50), 4, "💰 COLLECTEUR", Color3.fromRGB(255, 230, 80))

	local signPart = part({ Name = "Sign", Size = Vector3.new(1, 1, 1), CFrame = at(0, 10, -44), Transparency = 1, CanCollide = false, CanQuery = false, Parent = model })
	local signLabel = billboard(signPart, UDim2.fromOffset(320, 70), 0, "Tycoon libre", Color3.new(1, 1, 1))

	local items = Instance.new("Folder")
	items.Name = "Items"
	items.Parent = model
	local buttons = Instance.new("Folder")
	buttons.Name = "Buttons"
	buttons.Parent = model
	local drops = Instance.new("Folder")
	drops.Name = "Drops"
	drops.Parent = model

	return {
		Index = index,
		CFrame = cf,
		Model = model,
		Conveyor = conveyor,
		Collector = collector,
		SignLabel = signLabel,
		Items = items,
		Buttons = buttons,
		Drops = drops,
		Owner = nil,
		NextDrop = {},
	}
end

function Builder.SetConveyorSpeed(plot, speed: number, fast: boolean)
	plot.Conveyor.AssemblyLinearVelocity = plot.CFrame:VectorToWorldSpace(Vector3.new(speed, 0, 0))
	plot.Conveyor.Color = fast and Color3.fromRGB(0, 120, 200) or Color3.fromRGB(45, 45, 50)
end

-- Construit un objet acheté. Renvoie le laser pour les Upgraders (sinon nil).
function Builder.BuildItem(plot, item)
	local cf = plot.CFrame
	local model = Instance.new("Model")
	model.Name = item.Id
	model.Parent = plot.Items

	local function at(x: number, y: number, z: number): CFrame
		return cf * CFrame.new(x, y, z)
	end

	if item.Type == "Dropper" then
		local x = item.Slot
		part({ Name = "Body", Size = Vector3.new(4, 4, 4), CFrame = at(x, 10, CONVEYOR_Z), Color = item.Color, Material = Enum.Material.Metal, Parent = model })
		part({ Name = "Stripe", Size = Vector3.new(4.1, 0.6, 4.1), CFrame = at(x, 10, CONVEYOR_Z), Color = item.Color, Material = Enum.Material.Neon, Parent = model })
		part({ Name = "Pipe", Size = Vector3.new(1.6, 2, 1.6), CFrame = at(x, 7, CONVEYOR_Z), Color = Color3.fromRGB(60, 60, 60), Parent = model })
		part({ Name = "Pole", Size = Vector3.new(1, 12, 1), CFrame = at(x, 6, CONVEYOR_Z + 5), Color = Color3.fromRGB(60, 60, 60), Parent = model })
		part({ Name = "Arm", Size = Vector3.new(1, 1, 5), CFrame = at(x, 11.5, CONVEYOR_Z + 2.5), Color = Color3.fromRGB(60, 60, 60), Parent = model })
		billboard(model:FindFirstChild("Body") :: BasePart, UDim2.fromOffset(160, 36), 4, item.Name, item.Color)
		return nil
	elseif item.Type == "Upgrader" then
		local x = item.Slot
		part({ Name = "PillarA", Size = Vector3.new(1, 6, 1), CFrame = at(x, 3, CONVEYOR_Z - 4), Color = Color3.fromRGB(40, 40, 40), Parent = model })
		part({ Name = "PillarB", Size = Vector3.new(1, 6, 1), CFrame = at(x, 3, CONVEYOR_Z + 4), Color = Color3.fromRGB(40, 40, 40), Parent = model })
		local top = part({ Name = "Top", Size = Vector3.new(1.5, 1, 9), CFrame = at(x, 6.5, CONVEYOR_Z), Color = Color3.fromRGB(40, 40, 40), Parent = model })
		local laser = part({ Name = "Laser", Size = Vector3.new(0.6, 4, 6), CFrame = at(x, 3, CONVEYOR_Z), Color = item.Color, Material = Enum.Material.Neon, Transparency = 0.35, CanCollide = false, Parent = model })
		billboard(top, UDim2.fromOffset(140, 36), 2.5, item.Name, item.Color)
		return laser
	elseif item.Type == "Walls" then
		local wallColor = item.Color
		part({ Name = "Back", Size = Vector3.new(90, 12, 1), CFrame = at(0, 6, 44.5), Color = wallColor, Material = Enum.Material.Brick, Parent = model })
		part({ Name = "Left", Size = Vector3.new(1, 12, 90), CFrame = at(-44.5, 6, 0), Color = wallColor, Material = Enum.Material.Brick, Parent = model })
		part({ Name = "Right", Size = Vector3.new(1, 12, 90), CFrame = at(44.5, 6, 0), Color = wallColor, Material = Enum.Material.Brick, Parent = model })
		return nil
	end
	return nil
end

function Builder.MakeDrop(plot, item)
	local drop = part({
		Name = "Drop",
		Size = Vector3.new(1.2, 1.2, 1.2),
		CFrame = plot.CFrame * CFrame.new(item.Slot, 5, CONVEYOR_Z),
		Color = item.Color,
		Material = Enum.Material.Neon,
		Anchored = false,
		Parent = plot.Drops,
	})
	return drop
end

function Builder.MakeButton(plot, item, index: number, priceText: string)
	local col = (index - 1) % 6
	local row = math.floor((index - 1) / 6)
	local pad = part({
		Name = "Button_" .. item.Id,
		Size = Vector3.new(6, 0.6, 6),
		CFrame = plot.CFrame * CFrame.new(-30 + col * 12, 0.3, -10 - row * 14),
		Color = Color3.fromRGB(0, 220, 90),
		Material = Enum.Material.Neon,
		Parent = plot.Buttons,
	})
	pad:SetAttribute("Price", item.Price)
	billboard(pad, UDim2.fromOffset(220, 70), 4, item.Name .. "\n" .. priceText, Color3.new(1, 1, 1))
	return pad
end

return Builder
