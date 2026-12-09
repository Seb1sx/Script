--[[
  MM2 Utilities v7
  More options, better farm & teleports
  CTRL to toggle
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local CollectionService = game:GetService("CollectionService")

local me = Players.LocalPlayer
local playerGui = me:WaitForChild("PlayerGui")

local config = {
	farm = false,
	farmSpeed = 18,
	esp = false,
	espNames = true,
	hitbox = false,
	hitboxSize = 8,
	speedOn = false,
	speed = 16,
	jumpOn = false,
	jump = 50,
	bagMax = 40,
	underY = -32,
	roofOffset = 48,
	noclip = false,
	fly = false,
	flySpeed = 50,
}

local statusText = "Ready"
local collected = 0
local farming = false
local lastCoin = nil
local stuckTime = 0
local flying = false

local function getChar()
	local char = me.Character
	if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	return char, hrp, hum
end

local function setStatus(txt)
	statusText = txt
end

local function isMapLoaded()
	if workspace:FindFirstChild("Map") or workspace:FindFirstChild("Arena") or workspace:FindFirstChild("Game") then
		return true
	end
	local coins = workspace:FindFirstChild("CoinContainer") or workspace:FindFirstChild("Coins") or workspace:FindFirstChild("coinContainer")
	if coins and #coins:GetChildren() > 0 then return true end
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("SpawnLocation") then
			local full = obj:GetFullName():lower()
			if not full:find("lobby") and not full:find("vote") then
				return true
			end
		end
	end
	return false
end

local function isInRound()
	local coins = workspace:FindFirstChild("CoinContainer") or workspace:FindFirstChild("Coins") or workspace:FindFirstChild("coinContainer")
	if coins and #coins:GetChildren() > 0 then return true end
	if workspace:FindFirstChild("Map") or workspace:FindFirstChild("Arena") then return true end
	return false
end

local function getLobbySpawns()
	local spots = {}
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("SpawnLocation") then
			local full = obj:GetFullName():lower()
			local name = obj.Name:lower()
			if full:find("lobby") and not (full:find("vote") or full:find("voting") or name:find("vote")) then
				table.insert(spots, obj)
			end
		end
	end
	if #spots == 0 then
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("SpawnLocation") then
				local full = obj:GetFullName():lower()
				if full:find("lobby") then table.insert(spots, obj) end
			end
		end
	end
	return spots
end

local function getMapSpawns()
	local spots = {}
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("SpawnLocation") then
			local full = obj:GetFullName():lower()
			if not full:find("lobby") and not full:find("vote") then
				table.insert(spots, obj)
			end
		end
	end
	return spots
end

local function teleportTo(cf)
	local _, hrp, hum = getChar()
	if not hrp or not hum or hum.Health <= 0 then return false end
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	hrp.CFrame = cf
	return true
end

local function tpLobby()
	local spots = getLobbySpawns()
	if #spots == 0 then
		setStatus("No lobby spawns found")
		return
	end
	local pick = spots[math.random(1, #spots)]
	if teleportTo(pick.CFrame + Vector3.new(0, 4, 0)) then
		setStatus("Teleported to Lobby spawn")
	else
		setStatus("Failed to teleport")
	end
end

local function tpMap()
	if not isMapLoaded() then
		setStatus("Map has not loaded yet")
		return
	end
	local spots = getMapSpawns()
	if #spots == 0 then
		setStatus("No map spawns found")
		return
	end
	local pick = spots[math.random(1, #spots)]
	if teleportTo(pick.CFrame + Vector3.new(0, 4, 0)) then
		setStatus("Teleported to Map spawn")
	else
		setStatus("Failed to teleport")
	end
end

local function findCoins()
	local coins = {}
	local cont = workspace:FindFirstChild("CoinContainer") or workspace:FindFirstChild("Coins") or workspace:FindFirstChild("coinContainer")
	if cont then
		for _, o in ipairs(cont:GetDescendants()) do
			if o:IsA("BasePart") and o.Transparency < 0.95 and o.Name:lower():find("coin") then
				table.insert(coins, o)
			end
		end
	end
	for _, o in ipairs(workspace:GetDescendants()) do
		if o:IsA("BasePart") and o.Name:lower():find("coin") and o.Transparency < 0.9 and not o:IsDescendantOf(me.Character or game) then
			table.insert(coins, o)
		end
	end
	pcall(function()
		for _, o in ipairs(CollectionService:GetTagged("Coin")) do
			if o:IsA("BasePart") then table.insert(coins, o) end
		end
	end)
	return coins
end

local function nearestCoin(pos)
	local best, dist
	for _, c in ipairs(findCoins()) do
		if c.Parent and c.Transparency < 0.95 then
			local d = (c.Position - pos).Magnitude
			if not dist or d < dist then best, dist = c, d end
		end
	end
	return best, dist
end

local function setNoclip(on)
	local char = me.Character
	if not char then return end
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CanCollide = not on
		end
	end
end

local function layFlat(hrp, hum)
	if not hrp or not hum then return end
	hum.PlatformStand = true
	hum.Sit = true
	local look = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
	if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
	hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + look) * CFrame.Angles(math.rad(90), 0, 0)
end

local function standUp(hum)
	if hum then
		hum.PlatformStand = false
		hum.Sit = false
	end
end

local function doFarm(dt)
	if not config.farm then
		if farming then
			setNoclip(false)
			local _, _, hum = getChar()
			standUp(hum)
			farming = false
			lastCoin = nil
		end
		return
	end

	if not isInRound() then
		setStatus("Farm: waiting for round...")
		collected = 0
		return
	end

	local char, hrp, hum = getChar()
	if not hrp or not hum or hum.Health <= 0 then return end

	if not farming then
		farming = true
		setNoclip(true)
		setStatus("Farm: going under map...")
		local targetY = hrp.Position.Y + config.underY
		hrp.CFrame = CFrame.new(hrp.Position.X, targetY, hrp.Position.Z)
		task.spawn(function()
			for i = 1, 10 do
				if not config.farm then break end
				layFlat(hrp, hum)
				task.wait(0.08)
			end
		end)
	end

	setNoclip(true)
	layFlat(hrp, hum)

	local coins = findCoins()
	if #coins == 0 then
		setStatus("Farm: waiting for coins...")
		local targetY = hrp.Position.Y + config.underY
		hrp.CFrame = CFrame.new(hrp.Position.X, targetY, hrp.Position.Z)
		return
	end

	if collected >= config.bagMax then
		setStatus("Bag full - going to roof")
		local targetY = hrp.Position.Y + config.roofOffset
		hrp.CFrame = CFrame.new(hrp.Position.X, targetY, hrp.Position.Z)
		return
	end

	local coin, dist = nearestCoin(hrp.Position)
	if coin then
		lastCoin = coin
		local approach = Vector3.new(coin.Position.X, coin.Position.Y + config.underY * 0.4, coin.Position.Z)
		local dir = approach - hrp.Position
		local d = dir.Magnitude
		if d > 6 then
			local step = math.min(d, config.farmSpeed * dt * 2)
			hrp.CFrame = CFrame.new(hrp.Position + dir.Unit * step)
			stuckTime = 0
		else
			hrp.CFrame = CFrame.new(coin.Position + Vector3.new(0, -1.5, 0))
			stuckTime = stuckTime + dt
			if stuckTime > 0.4 then
				local nudge = Vector3.new(math.random(-3, 3), -0.5, math.random(-3, 3))
				hrp.CFrame = CFrame.new(coin.Position + nudge)
				stuckTime = 0
			end
			if dist and dist < 8 then
				collected = collected + 1
				setStatus("Farming " .. collected .. "/" .. config.bagMax)
			end
		end
	else
		local targetY = hrp.Position.Y + config.underY
		hrp.CFrame = CFrame.new(hrp.Position.X, targetY, hrp.Position.Z)
	end
end

-- Fly
local function doFly(dt)
	if not config.fly then
		if flying then
			local _, hrp, hum = getChar()
			if hum then hum.PlatformStand = false end
			flying = false
		end
		return
	end
	local _, hrp, hum = getChar()
	if not hrp or not hum then return end
	if not flying then
		flying = true
		hum.PlatformStand = true
	end
	local move = Vector3.zero
	if UIS:IsKeyDown(Enum.KeyCode.W) then move = move + hrp.CFrame.LookVector end
	if UIS:IsKeyDown(Enum.KeyCode.S) then move = move - hrp.CFrame.LookVector end
	if UIS:IsKeyDown(Enum.KeyCode.A) then move = move - hrp.CFrame.RightVector end
	if UIS:IsKeyDown(Enum.KeyCode.D) then move = move + hrp.CFrame.RightVector end
	if UIS:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.new(0,1,0) end
	if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then move = move - Vector3.new(0,1,0) end
	if move.Magnitude > 0 then
		hrp.AssemblyLinearVelocity = move.Unit * config.flySpeed
	else
		hrp.AssemblyLinearVelocity = Vector3.zero
	end
end

-- ESP
local espFolder = Instance.new("Folder")
espFolder.Name = "MM2_ESP"
espFolder.Parent = workspace
local records = {}

local function clearESP(p)
	local r = records[p]
	if r then
		if r.hl then r.hl:Destroy() end
		if r.bill then r.bill:Destroy() end
		records[p] = nil
	end
end

local function updateESP()
	if not config.esp then
		for p in pairs(records) do clearESP(p) end
		return
	end
	local seen = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= me and p.Character then
			local char = p.Character
			local hum = char:FindFirstChildOfClass("Humanoid")
			local head = char:FindFirstChild("Head")
			if hum and hum.Health > 0 and head then
				seen[p] = true
				local r = records[p] or {}
				records[p] = r
				if not r.hl or not r.hl.Parent then
					r.hl = Instance.new("Highlight")
					r.hl.FillTransparency = 0.6
					r.hl.OutlineTransparency = 0
					r.hl.OutlineColor = Color3.fromRGB(255, 55, 55)
					r.hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					r.hl.Parent = espFolder
				end
				r.hl.Adornee = char
				if config.espNames then
					if not r.bill or not r.bill.Parent then
						r.bill = Instance.new("BillboardGui")
						r.bill.Size = UDim2.new(0, 160, 0, 28)
						r.bill.StudsOffset = Vector3.new(0, 3, 0)
						r.bill.AlwaysOnTop = true
						r.bill.Parent = espFolder
						local lbl = Instance.new("TextLabel")
						lbl.Size = UDim2.new(1,0,1,0)
						lbl.BackgroundTransparency = 1
						lbl.Font = Enum.Font.GothamBold
						lbl.TextSize = 14
						lbl.TextColor3 = Color3.new(1,1,1)
						lbl.TextStrokeTransparency = 0.3
						lbl.Parent = r.bill
						r.lbl = lbl
					end
					r.bill.Adornee = head
					r.lbl.Text = p.DisplayName
				end
			end
		end
	end
	for p in pairs(records) do
		if not seen[p] then clearESP(p) end
	end
end

-- Hitbox
local origSizes = {}
local function applyHitbox(on)
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= me and p.Character then
			local hrp = p.Character:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				if on then
					if not origSizes[hrp] then origSizes[hrp] = hrp.Size end
					hrp.Size = Vector3.new(config.hitboxSize, config.hitboxSize, config.hitboxSize)
					hrp.CanQuery = true
					hrp.CanTouch = true
				else
					if origSizes[hrp] then
						hrp.Size = origSizes[hrp]
						origSizes[hrp] = nil
					end
				end
			end
		end
	end
end

-- UI
local gui = Instance.new("ScreenGui")
gui.Name = "MM2UtilV7"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 360, 0, 500)
main.Position = UDim2.new(0.5, -180, 0.5, -250)
main.BackgroundColor3 = Color3.fromRGB(14, 14, 20)
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.ClipsDescendants = true
main.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = main

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(80, 60, 140)
stroke.Thickness = 1
stroke.Parent = main

local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 38)
titleBar.BackgroundColor3 = Color3.fromRGB(22, 22, 30)
titleBar.BorderSizePixel = 0
titleBar.Parent = main
Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 12)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 1, 0)
title.Position = UDim2.new(0, 14, 0, 0)
title.BackgroundTransparency = 1
title.Text = "MM2 Utilities v7"
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextColor3 = Color3.new(1,1,1)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = titleBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 24, 0, 24)
closeBtn.Position = UDim2.new(1, -32, 0.5, -12)
closeBtn.BackgroundColor3 = Color3.fromRGB(36, 36, 50)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.new(1,1,1)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 13
closeBtn.Parent = titleBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 5)

local content = Instance.new("ScrollingFrame")
content.Size = UDim2.new(1, -12, 1, -78)
content.Position = UDim2.new(0, 6, 0, 44)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ScrollBarThickness = 3
content.CanvasSize = UDim2.new(0, 0, 0, 0)
content.AutomaticCanvasSize = Enum.AutomaticSize.Y
content.Parent = main

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = content

local pad = Instance.new("UIPadding")
pad.PaddingTop = UDim.new(0, 2)
pad.PaddingBottom = UDim.new(0, 6)
pad.PaddingLeft = UDim.new(0, 2)
pad.PaddingRight = UDim.new(0, 2)
pad.Parent = content

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -12, 0, 20)
status.Position = UDim2.new(0, 6, 1, -26)
status.BackgroundTransparency = 1
status.Text = "Ready  |  CTRL = menu"
status.Font = Enum.Font.Gotham
status.TextSize = 11
status.TextColor3 = Color3.fromRGB(140, 140, 160)
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = main

local function updateStatusLabel()
	status.Text = statusText
end

local order = 0
local function nextOrder()
	order = order + 1
	return order
end

local function addSection(text)
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -4, 0, 22)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 12
	lbl.TextColor3 = Color3.fromRGB(160, 140, 200)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.LayoutOrder = nextOrder()
	lbl.Parent = content
end

local function addButton(text, callback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -4, 0, 34)
	btn.BackgroundColor3 = Color3.fromRGB(28, 28, 40)
	btn.Text = text
	btn.TextColor3 = Color3.new(1,1,1)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.LayoutOrder = nextOrder()
	btn.Parent = content
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
	btn.MouseButton1Click:Connect(function()
		pcall(callback, btn)
		updateStatusLabel()
	end)
	return btn
end

local function addToggle(label, key)
	local btn
	btn = addButton(label .. "  OFF", function()
		config[key] = not config[key]
		btn.Text = label .. (config[key] and "  ON" or "  OFF")
		btn.BackgroundColor3 = config[key] and Color3.fromRGB(75, 50, 140) or Color3.fromRGB(28, 28, 40)
		if key == "hitbox" then applyHitbox(config.hitbox) end
		if key == "esp" and not config.esp then
			for p in pairs(records) do clearESP(p) end
		end
		if key == "farm" and not config.farm then
			setNoclip(false)
			local _, _, hum = getChar()
			standUp(hum)
			farming = false
			lastCoin = nil
		end
		if key == "noclip" then setNoclip(config.noclip) end
		setStatus(label .. (config[key] and " enabled" or " disabled"))
	end)
	return btn
end

local function addSlider(label, key, minV, maxV, step)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, -4, 0, 44)
	frame.BackgroundTransparency = 1
	frame.LayoutOrder = nextOrder()
	frame.Parent = content

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 0, 16)
	lbl.BackgroundTransparency = 1
	lbl.Text = label .. ": " .. tostring(config[key])
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 12
	lbl.TextColor3 = Color3.fromRGB(170, 170, 190)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = frame

	local minus = Instance.new("TextButton")
	minus.Size = UDim2.new(0, 26, 0, 22)
	minus.Position = UDim2.new(0, 0, 0, 20)
	minus.BackgroundColor3 = Color3.fromRGB(38, 38, 52)
	minus.Text = "-"
	minus.TextColor3 = Color3.new(1,1,1)
	minus.Font = Enum.Font.GothamBold
	minus.Parent = frame
	Instance.new("UICorner", minus).CornerRadius = UDim.new(0, 5)

	local plus = Instance.new("TextButton")
	plus.Size = UDim2.new(0, 26, 0, 22)
	plus.Position = UDim2.new(1, -26, 0, 20)
	plus.BackgroundColor3 = Color3.fromRGB(38, 38, 52)
	plus.Text = "+"
	plus.TextColor3 = Color3.new(1,1,1)
	plus.Font = Enum.Font.GothamBold
	plus.Parent = frame
	Instance.new("UICorner", plus).CornerRadius = UDim.new(0, 5)

	local function refresh()
		lbl.Text = label .. ": " .. tostring(config[key])
	end

	minus.MouseButton1Click:Connect(function()
		config[key] = math.max(minV, config[key] - step)
		refresh()
	end)
	plus.MouseButton1Click:Connect(function()
		config[key] = math.min(maxV, config[key] + step)
		refresh()
	end)
end

addSection("TELEPORT")
addButton("TP Lobby", tpLobby)
addButton("TP Map", tpMap)

addSection("FARM")
addToggle("Coin Farm", "farm")
addSlider("Farm Speed", "farmSpeed", 8, 32, 1)
addSlider("Under Offset", "underY", -60, -8, 4)
addSlider("Bag Max", "bagMax", 20, 60, 5)

addSection("PLAYER")
addToggle("ESP", "esp")
addToggle("Hitbox Expander", "hitbox")
addToggle("WalkSpeed", "speedOn")
addToggle("JumpPower", "jumpOn")
addToggle("Noclip", "noclip")
addToggle("Fly", "fly")
addSlider("Hitbox Size", "hitboxSize", 4, 22, 1)
addSlider("Walk Speed", "speed", 16, 45, 1)
addSlider("Jump Power", "jump", 50, 130, 5)
addSlider("Fly Speed", "flySpeed", 20, 120, 5)

addSection("MISC")
addButton("Rejoin", function()
	TeleportService:Teleport(game.PlaceId, me)
end)

closeBtn.MouseButton1Click:Connect(function()
	main.Visible = not main.Visible
end)

-- Loops
local origSpeed, origJump = 16, 50
local speedSet, jumpSet = false, false

RunService.Heartbeat:Connect(function(dt)
	local _, hrp, hum = getChar()
	if not hum then return end

	if config.speedOn then
		if not speedSet then origSpeed = hum.WalkSpeed end
		speedSet = true
		hum.WalkSpeed = config.speed
	elseif speedSet then
		hum.WalkSpeed = origSpeed
		speedSet = false
	end

	if config.jumpOn then
		if not jumpSet then origJump = hum.JumpPower end
		jumpSet = true
		hum.UseJumpPower = true
		hum.JumpPower = config.jump
	elseif jumpSet then
		hum.JumpPower = origJump
		jumpSet = false
	end

	if config.noclip then setNoclip(true) end

	doFarm(dt)
	doFly(dt)

	if config.hitbox then applyHitbox(true) end
	updateStatusLabel()
end)

task.spawn(function()
	while gui.Parent do
		pcall(updateESP)
		task.wait(0.3)
	end
end)

UIS.InputBegan:Connect(function(input, gpe)
	if gpe then return end
	if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then
		main.Visible = not main.Visible
	end
end)

setStatus("MM2 Utilities v7 loaded  |  CTRL toggles menu")
print("MM2 Utilities v7 loaded")
