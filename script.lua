--[[
  MM2 Utilities - Original Script
  Features:
  - Random Lobby TP
  - Random Map TP
  - Coin Auto-Farm
  - Player ESP (Highlight + Names)
  - Hitbox Expander (client-side)
  - WalkSpeed / JumpPower
  - Simple clean UI
  CTRL to toggle menu
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")

local me = Players.LocalPlayer
local playerGui = me:WaitForChild("PlayerGui")

-- Config
local config = {
	farm = false,
	farmSpeed = 25,
	esp = false,
	espNames = true,
	hitbox = false,
	hitboxSize = 10,
	speedOn = false,
	speed = 22,
	jumpOn = false,
	jump = 50,
}

-- Helpers
local function getChar()
	local char = me.Character
	if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	return char, hrp, hum
end

local function teleport(cf)
	local _, hrp, hum = getChar()
	if not hrp or not hum or hum.Health <= 0 then return false end
	pcall(function()
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = cf
	end)
	return true
end

local function getSpawns(keywords)
	local list = {}
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("BasePart") or obj:IsA("SpawnLocation") then
			local name = obj.Name:lower()
			local full = obj:GetFullName():lower()
			local match = false
			if keywords then
				for _, kw in ipairs(keywords) do
					if name:find(kw) or full:find(kw) then
						match = true
						break
					end
				end
			else
				match = obj:IsA("SpawnLocation")
			end
			if match then
				table.insert(list, obj)
			end
		end
	end
	return list
end

local function randomTP(keywords, fallbackY)
	local spots = getSpawns(keywords)
	if #spots == 0 and not keywords then
		spots = getSpawns(nil)
	end
	if #spots > 0 then
		local pick = spots[math.random(1, #spots)]
		local cf = (pick:IsA("BasePart") and pick.CFrame or CFrame.new()) + Vector3.new(0, 4, 0)
		return teleport(cf)
	elseif fallbackY then
		local _, hrp = getChar()
		if hrp then
			return teleport(CFrame.new(hrp.Position.X, fallbackY, hrp.Position.Z))
		end
	end
	return false
end

-- Coin farm
local function findCoins()
	local coins = {}
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("BasePart") and obj.Name:lower():find("coin") and obj.Transparency < 0.9 then
			table.insert(coins, obj)
		end
	end
	pcall(function()
		for _, obj in ipairs(game:GetService("CollectionService"):GetTagged("Coin")) do
			if obj:IsA("BasePart") then table.insert(coins, obj) end
		end
	end)
	return coins
end

local function nearestCoin(pos)
	local best, dist
	for _, coin in ipairs(findCoins()) do
		if coin.Parent then
			local d = (coin.Position - pos).Magnitude
			if not dist or d < dist then
				best, dist = coin, d
			end
		end
	end
	return best
end

-- ESP
local espFolder = Instance.new("Folder")
espFolder.Name = "MM2_ESP"
espFolder.Parent = workspace

local records = {}

local function clearESP(player)
	local r = records[player]
	if r then
		if r.hl then r.hl:Destroy() end
		if r.bill then r.bill:Destroy() end
		records[player] = nil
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
					r.hl.FillTransparency = 0.7
					r.hl.OutlineTransparency = 0
					r.hl.OutlineColor = Color3.fromRGB(255, 80, 80)
					r.hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					r.hl.Parent = espFolder
				end
				r.hl.Adornee = char
				if config.espNames then
					if not r.bill or not r.bill.Parent then
						r.bill = Instance.new("BillboardGui")
						r.bill.Size = UDim2.new(0, 140, 0, 24)
						r.bill.StudsOffset = Vector3.new(0, 2.5, 0)
						r.bill.AlwaysOnTop = true
						r.bill.Parent = espFolder
						local lbl = Instance.new("TextLabel")
						lbl.Size = UDim2.new(1,0,1,0)
						lbl.BackgroundTransparency = 1
						lbl.Font = Enum.Font.GothamBold
						lbl.TextSize = 13
						lbl.TextColor3 = Color3.new(1,1,1)
						lbl.TextStrokeTransparency = 0.4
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
local originalSizes = {}

local function applyHitbox(on)
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= me and p.Character then
			local hrp = p.Character:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				if on then
					if not originalSizes[hrp] then
						originalSizes[hrp] = hrp.Size
					end
					hrp.Size = Vector3.new(config.hitboxSize, config.hitboxSize, config.hitboxSize)
					hrp.CanQuery = true
					hrp.CanTouch = true
				else
					if originalSizes[hrp] then
						hrp.Size = originalSizes[hrp]
						originalSizes[hrp] = nil
					end
				end
			end
		end
	end
end

-- UI
local gui = Instance.new("ScreenGui")
gui.Name = "MM2Util"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 280, 0, 420)
main.Position = UDim2.new(0.5, -140, 0.5, -210)
main.BackgroundColor3 = Color3.fromRGB(22, 22, 30)
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = main

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(140, 100, 255)
stroke.Thickness = 1.5
stroke.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 0, 36)
title.Position = UDim2.new(0, 12, 0, 8)
title.BackgroundTransparency = 1
title.Text = "MM2 Utilities"
title.Font = Enum.Font.GothamBold
title.TextSize = 18
title.TextColor3 = Color3.new(1,1,1)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = main

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 28, 0, 28)
closeBtn.Position = UDim2.new(1, -36, 0, 8)
closeBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.new(1,1,1)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.Parent = main
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -24, 0, 20)
status.Position = UDim2.new(0, 12, 1, -28)
status.BackgroundTransparency = 1
status.Text = "Ready  |  CTRL = menu"
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextColor3 = Color3.fromRGB(180, 180, 200)
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = main

local function setStatus(txt)
	status.Text = txt
end

local y = 50
local function addButton(text, callback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -24, 0, 34)
	btn.Position = UDim2.new(0, 12, 0, y)
	btn.BackgroundColor3 = Color3.fromRGB(35, 35, 50)
	btn.Text = text
	btn.TextColor3 = Color3.new(1,1,1)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 14
	btn.Parent = main
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	y = y + 40
	btn.MouseButton1Click:Connect(function()
		pcall(callback, btn)
	end)
	return btn
end

local function addToggle(label, key)
	local btn
	btn = addButton(label .. "  OFF", function()
		config[key] = not config[key]
		btn.Text = label .. (config[key] and "  ON" or "  OFF")
		btn.BackgroundColor3 = config[key] and Color3.fromRGB(100, 70, 200) or Color3.fromRGB(35, 35, 50)
		if key == "hitbox" then
			applyHitbox(config.hitbox)
		elseif key == "esp" and not config.esp then
			for p in pairs(records) do clearESP(p) end
		end
		setStatus(label .. (config[key] and " enabled" or " disabled"))
	end)
	return btn
end

addButton("TP Lobby (Random)", function()
	local ok = randomTP({"lobby"}, 120)
	setStatus(ok and "Teleported to Lobby" or "No lobby spawn found")
end)

addButton("TP Map (Random)", function()
	local ok = randomTP({"map", "spawn", "arena"}, nil)
	setStatus(ok and "Teleported to Map" or "No map spawn found")
end)

addToggle("Coin Farm", "farm")
addToggle("ESP", "esp")
addToggle("Hitbox Expander", "hitbox")
addToggle("WalkSpeed", "speedOn")
addToggle("JumpPower", "jumpOn")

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

	if config.farm and hrp and hum.Health > 0 then
		local coin = nearestCoin(hrp.Position)
		if coin then
			local target = coin.Position + Vector3.new(0, 3, 0)
			local dir = target - hrp.Position
			local dist = dir.Magnitude
			if dist > 2 then
				hrp.CFrame = CFrame.new(hrp.Position + dir.Unit * math.min(dist, config.farmSpeed * dt))
			else
				hrp.CFrame = CFrame.new(target)
			end
		end
	end

	if config.hitbox then
		applyHitbox(true)
	end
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

setStatus("Loaded  |  CTRL toggles menu")
print("MM2 Utilities loaded")
