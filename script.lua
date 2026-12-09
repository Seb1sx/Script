--[[
  MM2 Utilities v2 - Improved Original Script
  - Proper random Lobby / Map spawn TPs (actual SpawnLocations)
  - Under-map laying coin farm (noclip, flat, invisible while farming)
  - Only farms when in a round; waits for coins
  - Goes to roof / safe high spot when bag is full
  - Bigger UI with speed, hitbox size, farm speed, bag size options
  CTRL to toggle menu
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")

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
	bagMax = 40,          -- change to 50 if you have Elite
	underOffset = -25,    -- how far under the map to stay
}

local statusText = "Ready"

-- Helpers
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

local function isInRound()
	-- Simple check: if there are coins or map-related objects, or character Y is not in typical lobby range
	local _, hrp = getChar()
	if not hrp then return false end
	local coins = workspace:FindFirstChild("CoinContainer") or workspace:FindFirstChild("Coins")
	if coins and #coins:GetChildren() > 0 then return true end
	-- Lobby is usually higher; map floors vary. Fallback: check for map folders
	for _, name in ipairs({"Map", "Arena", "Game"}) do
		if workspace:FindFirstChild(name) then return true end
	end
	return false
end

local function getSpawnPoints(isLobby)
	local spots = {}
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("SpawnLocation") or (obj:IsA("BasePart") and obj.Name:lower():find("spawn")) then
			local full = obj:GetFullName():lower()
			local inLobby = full:find("lobby") ~= nil
			if isLobby and inLobby then
				table.insert(spots, obj)
			elseif not isLobby and not inLobby then
				table.insert(spots, obj)
			end
		end
	end
	-- Fallback: all SpawnLocations
	if #spots == 0 then
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("SpawnLocation") then
				table.insert(spots, obj)
			end
		end
	end
	return spots
end

local function randomSpawnTP(isLobby)
	local spots = getSpawnPoints(isLobby)
	if #spots == 0 then return false end
	local pick = spots[math.random(1, #spots)]
	local cf = pick:IsA("BasePart") and (pick.CFrame + Vector3.new(0, 4, 0)) or CFrame.new()
	local _, hrp, hum = getChar()
	if hrp and hum and hum.Health > 0 then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = cf
		return true
	end
	return false
end

-- Coin system
local collectedThisRound = 0

local function findCoins()
	local coins = {}
	local containers = {
		workspace:FindFirstChild("CoinContainer"),
		workspace:FindFirstChild("Coins"),
		workspace:FindFirstChild("coinContainer"),
	}
	for _, c in ipairs(containers) do
		if c then
			for _, obj in ipairs(c:GetDescendants()) do
				if obj:IsA("BasePart") and obj.Transparency < 0.95 then
					table.insert(coins, obj)
				end
			end
		end
	end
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

local function nearestCoin(pos, preferHigh)
	local best, bestScore
	for _, coin in ipairs(findCoins()) do
		if coin.Parent then
			local d = (coin.Position - pos).Magnitude
			local heightBonus = preferHigh and (coin.Position.Y > pos.Y and -50 or 0) or 0
			local score = d + heightBonus
			if not bestScore or score < bestScore then
				best, bestScore = coin, score
			end
		end
	end
	return best
end

-- Noclip + lay flat
local function setNoclip(on)
	local char = me.Character
	if not char then return end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CanCollide = not on
		end
	end
end

local function layFlat(hrp, hum)
	if not hrp or not hum then return end
	hum.PlatformStand = true
	hum.Sit = true
	-- Flatten orientation
	local look = hrp.CFrame.LookVector
	hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + Vector3.new(look.X, 0, look.Z)) * CFrame.Angles(math.rad(90), 0, 0)
end

local function standUp(hum)
	if hum then
		hum.PlatformStand = false
		hum.Sit = false
	end
end

-- Farm state
local farmingActive = false
local underMode = true  -- start under, switch to roof when bag full

local function doFarm(dt)
	if not config.farm then
		if farmingActive then
			setNoclip(false)
			local _, _, hum = getChar()
			standUp(hum)
			farmingActive = false
		end
		return
	end

	if not isInRound() then
		setStatus("Farm waiting for round...")
		return
	end

	local char, hrp, hum = getChar()
	if not hrp or not hum or hum.Health <= 0 then return end

	if not farmingActive then
		farmingActive = true
		setNoclip(true)
		setStatus("Farm started - laying under map")
		-- Slowly lay down
		task.spawn(function()
			for i = 1, 10 do
				if not config.farm then break end
				layFlat(hrp, hum)
				task.wait(0.15)
			end
		end)
	end

	setNoclip(true)
	layFlat(hrp, hum)

	local coins = findCoins()
	if #coins == 0 then
		setStatus("Waiting for coins...")
		-- Stay under map while waiting
		local underY = hrp.Position.Y + config.underOffset
		hrp.CFrame = CFrame.new(hrp.Position.X, underY, hrp.Position.Z)
		return
	end

	-- Bag full check (simple counter or detect no more collectable)
	if collectedThisRound >= config.bagMax then
		underMode = false
		setStatus("Bag full - going to roof / safe spot")
		-- Go high (roof)
		local highY = hrp.Position.Y + 40
		hrp.CFrame = CFrame.new(hrp.Position.X, highY, hrp.Position.Z)
		return
	end

	underMode = true
	local coin = nearestCoin(hrp.Position, false)
	if coin then
		local target = coin.Position + Vector3.new(0, config.underOffset * 0.3, 0)  -- approach from under
		local dir = target - hrp.Position
		local dist = dir.Magnitude
		if dist > 3 then
			local step = math.min(dist, config.farmSpeed * dt)
			hrp.CFrame = CFrame.new(hrp.Position + dir.Unit * step)
		else
			-- Collect by touching
			hrp.CFrame = CFrame.new(coin.Position + Vector3.new(0, -2, 0))
			collectedThisRound = collectedThisRound + 1
			setStatus("Farming... " .. collectedThisRound .. "/" .. config.bagMax)
		end
	else
		-- Stay under
		local underY = hrp.Position.Y + config.underOffset
		hrp.CFrame = CFrame.new(hrp.Position.X, underY, hrp.Position.Z)
	end
end

-- Reset bag on new round (simple timer or when coins disappear)
task.spawn(function()
	while true do
		task.wait(5)
		if not isInRound() then
			collectedThisRound = 0
		end
	end
end)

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
					r.hl.FillTransparency = 0.65
					r.hl.OutlineTransparency = 0
					r.hl.OutlineColor = Color3.fromRGB(255, 70, 70)
					r.hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					r.hl.Parent = espFolder
				end
				r.hl.Adornee = char
				if config.espNames then
					if not r.bill or not r.bill.Parent then
						r.bill = Instance.new("BillboardGui")
						r.bill.Size = UDim2.new(0, 150, 0, 26)
						r.bill.StudsOffset = Vector3.new(0, 2.8, 0)
						r.bill.AlwaysOnTop = true
						r.bill.Parent = espFolder
						local lbl = Instance.new("TextLabel")
						lbl.Size = UDim2.new(1,0,1,0)
						lbl.BackgroundTransparency = 1
						lbl.Font = Enum.Font.GothamBold
						lbl.TextSize = 14
						lbl.TextColor3 = Color3.new(1,1,1)
						lbl.TextStrokeTransparency = 0.35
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

-- UI (bigger, more options)
local gui = Instance.new("ScreenGui")
gui.Name = "MM2UtilV2"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 360, 0, 540)
main.Position = UDim2.new(0.5, -180, 0.5, -270)
main.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 14)
corner.Parent = main

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(130, 90, 220)
stroke.Thickness = 1.8
stroke.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -50, 0, 40)
title.Position = UDim2.new(0, 16, 0, 10)
title.BackgroundTransparency = 1
title.Text = "MM2 Utilities v2"
title.Font = Enum.Font.GothamBold
title.TextSize = 20
title.TextColor3 = Color3.new(1,1,1)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = main

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 32, 0, 32)
closeBtn.Position = UDim2.new(1, -44, 0, 12)
closeBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.new(1,1,1)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 16
closeBtn.Parent = main
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -32, 0, 22)
status.Position = UDim2.new(0, 16, 1, -32)
status.BackgroundTransparency = 1
status.Text = "Ready  |  CTRL = menu"
status.Font = Enum.Font.Gotham
status.TextSize = 13
status.TextColor3 = Color3.fromRGB(170, 170, 190)
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = main

local function updateStatusLabel()
	status.Text = statusText
end

local y = 58
local function addButton(text, callback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -32, 0, 36)
	btn.Position = UDim2.new(0, 16, 0, y)
	btn.BackgroundColor3 = Color3.fromRGB(38, 38, 52)
	btn.Text = text
	btn.TextColor3 = Color3.new(1,1,1)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 14
	btn.Parent = main
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	y = y + 42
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
		btn.BackgroundColor3 = config[key] and Color3.fromRGB(110, 70, 190) or Color3.fromRGB(38, 38, 52)
		if key == "hitbox" then applyHitbox(config.hitbox) end
		if key == "esp" and not config.esp then
			for p in pairs(records) do clearESP(p) end
		end
		if key == "farm" and not config.farm then
			setNoclip(false)
			local _, _, hum = getChar()
			standUp(hum)
			farmingActive = false
		end
		setStatus(label .. (config[key] and " enabled" or " disabled"))
	end)
	return btn
end

local function addSlider(label, key, minV, maxV, step)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, -32, 0, 48)
	frame.Position = UDim2.new(0, 16, 0, y)
	frame.BackgroundTransparency = 1
	frame.Parent = main
	y = y + 54

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 0, 18)
	lbl.BackgroundTransparency = 1
	lbl.Text = label .. ": " .. tostring(config[key])
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 13
	lbl.TextColor3 = Color3.fromRGB(200, 200, 220)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = frame

	local minus = Instance.new("TextButton")
	minus.Size = UDim2.new(0, 28, 0, 24)
	minus.Position = UDim2.new(0, 0, 0, 22)
	minus.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
	minus.Text = "-"
	minus.TextColor3 = Color3.new(1,1,1)
	minus.Font = Enum.Font.GothamBold
	minus.Parent = frame
	Instance.new("UICorner", minus).CornerRadius = UDim.new(0, 6)

	local plus = Instance.new("TextButton")
	plus.Size = UDim2.new(0, 28, 0, 24)
	plus.Position = UDim2.new(1, -28, 0, 22)
	plus.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
	plus.Text = "+"
	plus.TextColor3 = Color3.new(1,1,1)
	plus.Font = Enum.Font.GothamBold
	plus.Parent = frame
	Instance.new("UICorner", plus).CornerRadius = UDim.new(0, 6)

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

addButton("TP Lobby (Random Spawn)", function()
	local ok = randomSpawnTP(true)
	setStatus(ok and "Teleported to Lobby spawn" or "No lobby spawn found")
end)

addButton("TP Map (Random Spawn)", function()
	local ok = randomSpawnTP(false)
	setStatus(ok and "Teleported to Map spawn" or "No map spawn found")
end)

addToggle("Coin Farm (Under Map)", "farm")
addToggle("ESP", "esp")
addToggle("Hitbox Expander", "hitbox")
addToggle("WalkSpeed", "speedOn")
addToggle("JumpPower", "jumpOn")

addSlider("Farm Speed", "farmSpeed", 8, 35, 1)
addSlider("Hitbox Size", "hitboxSize", 4, 20, 1)
addSlider("Walk Speed", "speed", 16, 40, 1)
addSlider("Jump Power", "jump", 50, 120, 5)
addSlider("Bag Max", "bagMax", 20, 60, 5)

addButton("Rejoin", function()
	TeleportService:Teleport(game.PlaceId, me)
end)

closeBtn.MouseButton1Click:Connect(function()
	main.Visible = not main.Visible
end)

-- Main loops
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

	doFarm(dt)

	if config.hitbox then
		applyHitbox(true)
	end

	updateStatusLabel()
end)

task.spawn(function()
	while gui.Parent do
		pcall(updateESP)
		task.wait(0.35)
	end
end)

UIS.InputBegan:Connect(function(input, gpe)
	if gpe then return end
	if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then
		main.Visible = not main.Visible
	end
end)

setStatus("MM2 Utilities v2 loaded  |  CTRL toggles menu")
print("MM2 Utilities v2 loaded")
