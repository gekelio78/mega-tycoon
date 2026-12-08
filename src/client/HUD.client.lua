-- Interface joueur : argent animé, gains flottants, multiplicateur, rebirth, x2 cash, notifications.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local player = Players.LocalPlayer
local leaderstats = player:WaitForChild("leaderstats")
local cashValue = leaderstats:WaitForChild("Cash")
local rebirthValue = leaderstats:WaitForChild("Rebirths")

local function make(className: string, props, children)
	local obj = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			obj[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = obj
	end
	obj.Parent = props.Parent
	return obj
end

local function corner(r)
	return make("UICorner", { CornerRadius = UDim.new(0, r or 14) })
end

local function stroke(color)
	return make("UIStroke", { Color = color or Color3.new(0, 0, 0), Thickness = 3 })
end

local gui = make("ScreenGui", {
	Name = "TycoonHUD",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	Parent = player:WaitForChild("PlayerGui"),
})

---------------------------------------------------------------- Argent
local cashScale = make("UIScale", { Scale = 1 })
local cashFrame = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(260, 56),
	BackgroundColor3 = Color3.fromRGB(30, 160, 60),
	Parent = gui,
}, { corner(18), stroke(Color3.fromRGB(10, 70, 25)), cashScale })

local cashLabel = make("TextLabel", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	TextScaled = true,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "💰 $0",
	Parent = cashFrame,
}, { make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }) })

local multLabel = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 68),
	Size = UDim2.fromOffset(300, 24),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	TextScaled = true,
	TextColor3 = Color3.fromRGB(255, 230, 90),
	TextStrokeTransparency = 0.3,
	Text = "",
	Parent = gui,
})

-- Compteur qui défile + gains flottants
local shown = make("NumberValue", { Value = cashValue.Value })
shown.Changed:Connect(function(v)
	cashLabel.Text = "💰 " .. Format.Money(v)
end)
cashLabel.Text = "💰 " .. Format.Money(cashValue.Value)

local lastCash = cashValue.Value
local pendingGain = 0

local function floatGain(amount: number)
	local label = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, math.random(-60, 60), 0, 70),
		Size = UDim2.fromOffset(160, 32),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		TextColor3 = Color3.fromRGB(120, 255, 120),
		TextStrokeTransparency = 0,
		Text = "+" .. Format.Money(amount),
		Parent = gui,
	})
	local tween = TweenService:Create(label, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = label.Position + UDim2.fromOffset(0, 70),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	tween:Play()
	tween.Completed:Connect(function()
		label:Destroy()
	end)
end

cashValue.Changed:Connect(function(newValue)
	local diff = newValue - lastCash
	lastCash = newValue
	TweenService:Create(shown, TweenInfo.new(0.35), { Value = newValue }):Play()
	if diff > 0 then
		pendingGain += diff
		cashScale.Scale = 1.08
		TweenService:Create(cashScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
end)

task.spawn(function()
	while true do
		task.wait(0.6)
		if pendingGain > 0 then
			floatGain(pendingGain)
			pendingGain = 0
		end
	end
end)

local function refreshMultiplier()
	local mult = player:GetAttribute("Multiplier") or 1
	local friends = player:GetAttribute("FriendBonus") or 0
	local text = "Gains " .. Format.Multiplier(mult)
	if friends > 0 then
		text ..= "  •  👥 Amis +" .. math.floor(friends * 100) .. "%"
	else
		text ..= "  •  Invite un ami : +20 % !"
	end
	multLabel.Text = text
end
player:GetAttributeChangedSignal("Multiplier"):Connect(refreshMultiplier)
player:GetAttributeChangedSignal("FriendBonus"):Connect(refreshMultiplier)
refreshMultiplier()

---------------------------------------------------------------- Notifications
local toastHolder = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 100),
	Size = UDim2.fromOffset(420, 200),
	BackgroundTransparency = 1,
	Parent = gui,
}, { make("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6) }) })

local TOAST_COLORS = {
	need = Color3.fromRGB(220, 50, 50),
	buy = Color3.fromRGB(40, 180, 80),
	rebirth = Color3.fromRGB(150, 70, 255),
	daily = Color3.fromRGB(255, 140, 0),
	info = Color3.fromRGB(40, 120, 220),
}

local function toast(kind: string, text: string)
	local label = make("TextLabel", {
		Size = UDim2.fromOffset(380, 36),
		BackgroundColor3 = TOAST_COLORS[kind] or TOAST_COLORS.info,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		Text = text,
		Parent = toastHolder,
	}, { corner(10), make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }) })
	task.delay(2.5, function()
		local tween = TweenService:Create(label, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1 })
		tween:Play()
		tween.Completed:Wait()
		label:Destroy()
	end)
end

remotes:WaitForChild("Notify").OnClientEvent:Connect(toast)

---------------------------------------------------------------- Boutons
local function bigButton(text: string, color: Color3, posY: number)
	return make("TextButton", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -12, 1, posY),
		Size = UDim2.fromOffset(200, 64),
		BackgroundColor3 = color,
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		Text = text,
		Parent = gui,
	}, { corner(16), stroke(), make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }) })
end

local rebirthButton = bigButton("", Color3.fromRGB(150, 70, 255), -12)
local confirming = false

local function refreshRebirth()
	if confirming then
		return
	end
	local r = rebirthValue.Value
	rebirthButton.Text = "♻️ REBIRTH " .. Format.Money(Config.RebirthCost(r)) .. "\n→ " .. Format.Multiplier(Config.RebirthMultiplier(r + 1))
	rebirthButton.AutoButtonColor = cashValue.Value >= Config.RebirthCost(r)
	rebirthButton.BackgroundColor3 = cashValue.Value >= Config.RebirthCost(r) and Color3.fromRGB(150, 70, 255) or Color3.fromRGB(90, 70, 120)
end
rebirthValue.Changed:Connect(refreshRebirth)
cashValue.Changed:Connect(refreshRebirth)
refreshRebirth()

rebirthButton.Activated:Connect(function()
	if not confirming then
		confirming = true
		rebirthButton.Text = "Sûr ? Tu repars de zéro\n(clique encore)"
		task.delay(3, function()
			confirming = false
			refreshRebirth()
		end)
		return
	end
	confirming = false
	local ok, message = remotes:WaitForChild("Rebirth"):InvokeServer()
	toast(ok and "rebirth" or "need", message)
	refreshRebirth()
end)

local passId = Config.GamePasses.DoubleCash
if passId ~= 0 then
	local doubleButton = bigButton("💸 x2 CASH", Color3.fromRGB(255, 170, 0), -86)
	local function refreshDouble()
		doubleButton.Visible = not player:GetAttribute("DoubleCash")
	end
	player:GetAttributeChangedSignal("DoubleCash"):Connect(refreshDouble)
	refreshDouble()
	doubleButton.Activated:Connect(function()
		MarketplaceService:PromptGamePassPurchase(player, passId)
	end)
end

---------------------------------------------------------------- Événements programmés
local eventLabel = make("TextLabel", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 12, 0.42, 0),
	Size = UDim2.fromOffset(230, 52),
	BackgroundColor3 = Color3.fromRGB(40, 40, 60),
	BackgroundTransparency = 0.15,
	Font = Enum.Font.GothamBold,
	TextScaled = true,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "",
	Parent = gui,
}, { corner(12), make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }) })

local function countdown(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local h = math.floor(seconds / 3600)
	local m = math.floor(seconds % 3600 / 60)
	local s = seconds % 60
	if h > 0 then
		return string.format("%dh%02d", h, m)
	end
	return string.format("%d:%02d", m, s)
end

task.spawn(function()
	while true do
		local now = workspace:GetServerTimeNow()
		local active = ReplicatedStorage:GetAttribute("EventText") or ""
		if active ~= "" then
			eventLabel.BackgroundColor3 = Color3.fromRGB(255, 120, 0)
			eventLabel.Text = "🔥 " .. active .. "\nfin dans " .. countdown((ReplicatedStorage:GetAttribute("EventEnds") or now) - now)
		else
			local name = ReplicatedStorage:GetAttribute("NextEventName") or ""
			eventLabel.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
			eventLabel.Text = name ~= "" and ("⏰ " .. name .. "\ndans " .. countdown((ReplicatedStorage:GetAttribute("NextEventStart") or now) - now)) or ""
		end
		eventLabel.Visible = eventLabel.Text ~= ""
		task.wait(1)
	end
end)

---------------------------------------------------------------- Codes promo + inviter
local codeBox = make("TextBox", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 12, 1, -12),
	Size = UDim2.fromOffset(150, 44),
	BackgroundColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBold,
	TextScaled = true,
	PlaceholderText = "Code promo",
	Text = "",
	ClearTextOnFocus = false,
	Parent = gui,
}, { corner(10), stroke(), make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }) })

local codeButton = make("TextButton", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 168, 1, -12),
	Size = UDim2.fromOffset(64, 44),
	BackgroundColor3 = Color3.fromRGB(40, 180, 80),
	Font = Enum.Font.FredokaOne,
	TextScaled = true,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "OK",
	Parent = gui,
}, { corner(10), stroke() })

codeButton.Activated:Connect(function()
	if codeBox.Text == "" then
		return
	end
	local ok, message = remotes:WaitForChild("RedeemCode"):InvokeServer(codeBox.Text)
	toast(ok and "buy" or "need", message)
	if ok then
		codeBox.Text = ""
	end
end)

local SocialService = game:GetService("SocialService")
local inviteButton = make("TextButton", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 12, 1, -64),
	Size = UDim2.fromOffset(220, 48),
	BackgroundColor3 = Color3.fromRGB(0, 160, 255),
	Font = Enum.Font.FredokaOne,
	TextScaled = true,
	TextColor3 = Color3.new(1, 1, 1),
	Text = "👥 Inviter (+20 %)",
	Parent = gui,
}, { corner(12), stroke(), make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }) })

inviteButton.Activated:Connect(function()
	local ok, canInvite = pcall(function()
		return SocialService:CanSendGameInviteAsync(player)
	end)
	if ok and canInvite then
		SocialService:PromptGameInvite(player)
	else
		toast("need", "Invitations indisponibles sur ce compte")
	end
end)

---------------------------------------------------------------- Flèche-guide vers le prochain achat
local beamAttach = nil
local guideBeam = make("Beam", {
	Parent = workspace,
	Color = ColorSequence.new(Color3.fromRGB(0, 255, 120)),
	Width0 = 0.6,
	Width1 = 0.6,
	FaceCamera = true,
	LightEmission = 1,
	Transparency = NumberSequence.new(0.2),
	Segments = 1,
})

local function cheapestButton()
	local index = player:GetAttribute("PlotIndex")
	local tycoons = workspace:FindFirstChild("Tycoons")
	local plot = index and tycoons and tycoons:FindFirstChild("Plot" .. index)
	if not plot then
		return nil
	end
	local best, bestPrice = nil, math.huge
	for _, pad in plot.Buttons:GetChildren() do
		local price = pad:GetAttribute("Price")
		if price and price < bestPrice then
			best, bestPrice = pad, price
		end
	end
	return best
end

task.spawn(function()
	while true do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local target = cheapestButton()
		if root and target then
			if not beamAttach or beamAttach.Parent ~= root then
				beamAttach = make("Attachment", { Name = "GuideSource", Parent = root })
			end
			local targetAttach = target:FindFirstChild("GuideTarget")
			if not targetAttach then
				targetAttach = make("Attachment", { Name = "GuideTarget", Position = Vector3.new(0, 0.5, 0), Parent = target })
			end
			guideBeam.Attachment0 = beamAttach
			guideBeam.Attachment1 = targetAttach
			local affordable = cashValue.Value >= (target:GetAttribute("Price") or math.huge)
			local close = (root.Position - target.Position).Magnitude < 10
			guideBeam.Enabled = affordable and not close
		else
			guideBeam.Enabled = false
		end
		task.wait(0.5)
	end
end)

toast("info", "Suis la flèche verte et marche sur les boutons pour acheter !")
