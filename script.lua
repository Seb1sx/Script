--[[
  MM2 Utilities - Original script (not affiliated with Moondiety or any other hub)
  Features:
  - Teleport to Lobby (random lobby spawn)
  - Teleport to Map (random map/player spawn area)
  - Coin auto-farm (nearest)
  - WalkSpeed / JumpPower
  - Simple player ESP (names + highlight)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local me = Players.LocalPlayer
local playerGui = me:WaitForChild("PlayerGui")

-- // Config
local config = {
	farm = false,
	farmSpeed = 28,
	speedOn = false,
	speed = 20,
	jumpOn = false,
	jump = 50,
	esp = false,
	espNames = true,
	espBox = true,
}

-- // Helpers
local function character()
	local c = me.Character
	if not c then return end
	local hrp = c:FindFirstChild("HumanoidRootPart")
	local hum = c:FindFirstChildOfClass("Humanoid")
	return c, hrp, hum
end

local function safeTP(cf)
	local _, hrp, hum = character()
	if not hrp or not hum or hum.Health <= 0 then return false end
	pcall(function()
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = cf
	end)
	return true
end

local function collectSpawns(folderNames, keyword)
	local spots = {}
	local function scan(inst)
		if not inst then return end
		for _, obj in ipairs(inst:GetDescendants()) do
			if obj:IsA("SpawnLocation") or obj:IsA("BasePart") then
				local n = obj.Name:lower()
				if keyword then
					if n:find(keyword, 1, true) then
						table.insert(spots, obj)
					end
				else
					if obj:IsA("SpawnLocation") then
						table.insert(spots, obj)
					end
				end
			end
		end
	end
	for _, name in ipairs(folderNames) do
		local f = workspace:FindFirstChild(name) or workspace:FindFirstChild(name, true)
		scan(f)
	end
	-- also scan whole workspace for SpawnLocations if still empty
	if #spots == 0 then
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("SpawnLocation") then
				table.insert(spots, obj)
			end
		end
	end
	return spots
end

local function randomFrom(list)
	if not list or #list == 0 then return nil end
	return list[math.random(1, #list)]
end

local function partCF(obj)
	if obj:IsA("BasePart") then
		return obj.CFrame + Vector3.new(0, 4, 0)
	end
	if obj:IsA("Model") and obj.PrimaryPart then
		return obj.PrimaryPart.CFrame + Vector3.new(0, 4, 0)
	end
	return nil
end

-- Lobby / Map teleports (random spawn)
local function tpLobby()
	local spots = collectSpawns({"Lobby", "lobby", "LobbySpawn", "Spawns", "Map"}, "lobby")
	if #spots == 0 then
		spots = collectSpawns({"Lobby", "lobby"}, nil)
	end
	local pick = randomFrom(spots)
	if pick then
		local cf = partCF(pick)
		if cf then
			safeTP(cf)
			return true, "Lobby spawn"
		end
	end
	-- fallback: common MM2 lobby height
	local _, hrp = character()
	if hrp then
		safeTP(CFrame.new(hrp.Position.X, 120, hrp.Position.Z))
		return true, "Lobby fallback"
	end
	return false, "No lobby spawns found"
end

local function tpMap()
	local spots = collectSpawns({"Map", "Arena", "Game", "Spawns", "SpawnPoints"}, "spawn")
	if #spots == 0 then
		spots = collectSpawns({"Map", "Arena", "Game"}, nil)
	end
	-- prefer SpawnLocations not in lobby
	local filtered = {}
	for _, s in ipairs(spots) do
		local n = (s:GetFullName() or ""):lower()
		if not n:find("lobby", 1, true) then
			table.insert(filtered, s)
		end
	end
	if #filtered > 0 then spots = filtered end
	local pick = randomFrom(spots)
	if pick then
		local cf = partCF(pick)
		if cf then
			safeTP(cf)
			return true, "Map spawn"
		end
	end
	return false, "No map spawns found"
end

-- Coin farm
local function findCoins()
	local coins = {}
	local containers = {
		workspace:FindFirstChild("CoinContainer"),
		workspace:FindFirstChild("Coins"),
		workspace:FindFirstChild("coinContainer"),
	}
	for _, c in ipairs(workspace:GetChildren()) do
		local n = c.Name:lower()
		if n:find("coin", 1, true) then
			table.insert(containers, c)
		end
	end
	for _, container in ipairs(containers) do
		if container then
			for _, obj in ipairs(container:GetDescendants()) do
				if obj:IsA("BasePart") and obj.Name:lower():find("coin", 1, true) then
					if obj.Transparency < 0.95 then
						table.insert(coins, obj)
					end
				elseif obj:IsA("BasePart") and container.Name:lower():find("coin", 1, true) then
					if obj.Transparency < 0.95 and obj.Size.Magnitude < 8 then
						table.insert(coins, obj)
					end
				end
			end
		end
	end
	-- tagged
	pcall(function()
		for _, obj in ipairs(game:GetService("CollectionService"):GetTagged("Coin")) do
			if obj:IsA("BasePart") then table.insert(coins, obj) end
		end
	end)
	return coins
end

local function nearestCoin(hrp)
	local best, bestDist
	for _, coin in ipairs(findCoins()) do
		if coin.Parent then
			local d = (coin.Position - hrp.Position).Magnitude
			if not bestDist or d < bestDist then
				best, bestDist = coin, d
			end
		end
	end
	return best, bestDist
end

-- ESP
local espFolder = Instance.new("Folder")
espFolder.Name = "MM2UtilESP"
espFolder.Parent = workspace

local espRecords = {}

local function clearESP(player)
	local r = espRecords[player]
	if not r then return end
	if r.highlight then r.highlight:Destroy() end
	if r.bill then r.bill:Destroy() end
	espRecords[player] = nil
end

local function syncESP()
	if not config.esp then
		for p in pairs(espRecords) do clearESP(p) end
		return
	end
	local seen = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= me and player.Character then
			local char = player.Character
			local hum = char:FindFirstChildOfClass("Humanoid")
			local head = char:FindFirstChild("Head")
			if hum and hum.Health > 0 and head then
				seen[player] = true
				local rec = espRecords[player]
				if not rec then
					rec = {}
					espRecords[player] = rec
				end
				if config.espBox then
					if not rec.highlight or not rec.highlight.Parent then
						rec.highlight = Instance.new("Highlight")
						rec.highlight.Name = "MM2ESP"
						rec.highlight.FillTransparency = 1
						rec.highlight.OutlineTransparency = 0
						rec.highlight.OutlineColor = Color3.fromRGB(255, 90, 100)
						rec.highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						rec.highlight.Parent = espFolder
					end
					rec.highlight.Adornee = char
					rec.highlight.Enabled = true
				elseif rec.highlight then
					rec.highlight.Enabled = false
				end
				if config.espNames then
					if not rec.bill or not rec.bill.Parent then
						rec.bill = Instance.new("BillboardGui")
						rec.bill.Name = "MM2Name"
						rec.bill.Size = UDim2.new(0, 160, 0, 28)
						rec.bill.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
						rec.bill.AlwaysOnTop = true
						rec.bill.Parent = espFolder
						local t = Instance.new("TextLabel")
						t.Size = UDim2.new(1, 0, 1, 0)
						t.BackgroundTransparency = 1
						t.Font = Enum.Font.GothamBold
						t.TextSize = 13
						t.TextStrokeTransparency = 0.3
						t.TextColor3 = Color3.fromRGB(255, 255, 255)
						t.Parent = rec.bill
						rec.text = t
					end
					rec.bill.Adornee = head
					rec.text.Text = player.DisplayName
				elseif rec.bill then
					rec.bill.Enabled = false
				end
			end
		end
	end
	for p in pairs(espRecords) do
		if not seen[p] then clearESP(p) end
	end
end

-- // UI
local gui = Instance.new("ScreenGui")
gui.Name = "MM2UtilitiesUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local accent = Color3.fromRGB(120, 90, 255)
local bg = Color3.fromRGB(18, 18, 26)
local card = Color3.fromRGB(28, 28, 40)
local ink = Color3.fromRGB(240, 240, 250)
local muted = Color3.fromRGB(160, 160, 180)

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 10)
	c.Parent = o
end

local panel = Instance.new("Frame")
panel.Name = "Main"
panel.Size = UDim2.new(0, 340, 0, 420)
panel.Position = UDim2.new(0.5, -170, 0.5, -210)
panel.BackgroundColor3 = bg
panel.BorderSizePixel = 0
panel.Active = true
panel.Draggable = true
panel.Parent = gui
corner(panel, 14)

local stroke = Instance.new("UIStroke")
stroke.Color = accent
stroke.Thickness = 1.2
stroke.Transparency = 0.4
stroke.Parent = panel

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Text = "MM2 Utilities"
title.Font = Enum.Font.GothamBold
title.TextSize = 20
title.TextColor3 = ink
title.TextXAlignment = Enum.TextXAlignment.Left
title.Position = UDim2.new(0, 18, 0, 14)
title.Size = UDim2.new(1, -60, 0, 28)
title.Parent = panel

local sub = Instance.new("TextLabel")
sub.BackgroundTransparency = 1
sub.Text = "ORIGINAL  ·  NOT AFFILIATED"
sub.Font = Enum.Font.GothamBold
sub.TextSize = 10
sub.TextColor3 = muted
sub.TextXAlignment = Enum.TextXAlignment.Left
sub.Position = UDim2.new(0, 18, 0, 40)
sub.Size = UDim2.new(1, -40, 0, 16)
sub.Parent = panel

local close = Instance.new("TextButton")
close.Text = "X"
close.Font = Enum.Font.GothamBold
close.TextSize = 14
close.TextColor3 = ink
close.BackgroundColor3 = card
close.Size = UDim2.new(0, 32, 0, 32)
close.Position = UDim2.new(1, -44, 0, 14)
close.BorderSizePixel = 0
close.Parent = panel
corner(close, 8)
close.MouseButton1Click:Connect(function()
	panel.Visible = not panel.Visible
end)

local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Text = "Ready"
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextColor3 = muted
status.Position = UDim2.new(0, 18, 1, -28)
status.Size = UDim2.new(1, -36, 0, 18)
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = panel

local function setStatus(msg)
	status.Text = tostring(msg)
end

local y = 66
local function makeButton(text, callback)
	local b = Instance.new("TextButton")
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.TextColor3 = ink
	b.BackgroundColor3 = card
	b.BorderSizePixel = 0
	b.Size = UDim2.new(1, -36, 0, 36)
	b.Position = UDim2.new(0, 18, 0, y)
	b.Parent = panel
	corner(b, 9)
	y = y + 42
	b.MouseButton1Click:Connect(function()
		local ok, err = pcall(callback, b)
		if not ok then setStatus("Error: " .. tostring(err)) end
	end)
	return b
end

local function makeToggle(label, key, onChange)
	local b = makeButton(label .. "  |  OFF", function(btn)
		config[key] = not config[key]
		btn.Text = label .. (config[key] and "  |  ON" or "  |  OFF")
		btn.BackgroundColor3 = config[key] and accent or card
		if onChange then onChange(config[key]) end
	end)
	return b
end

makeButton("Teleport → Lobby (random spawn)", function()
	local ok, msg = tpLobby()
	setStatus(ok and ("TP Lobby: " .. msg) or msg)
end)

makeButton("Teleport → Map (random spawn)", function()
	local ok, msg = tpMap()
	setStatus(ok and ("TP Map: " .. msg) or msg)
end)

makeToggle("Auto Farm Coins", "farm", function(on)
	setStatus(on and "Farming coins..." or "Farm stopped")
end)

makeToggle("ESP (outline + names)", "esp", function(on)
	if not on then
		for p in pairs(espRecords) do clearESP(p) end
	end
	setStatus(on and "ESP on" or "ESP off")
end)

makeToggle("WalkSpeed", "speedOn")
makeToggle("JumpPower", "jumpOn")

makeButton("Rejoin Server", function()
	local ts = game:GetService("TeleportService")
	ts:Teleport(game.PlaceId, me)
end)

-- // Loops
local speedApplied, jumpApplied = false, false
local speedOrig, jumpOrig = 16, 50

RunService.Heartbeat:Connect(function(dt)
	local _, hrp, hum = character()
	if not hum then return end

	if config.speedOn then
		if not speedApplied then speedOrig = hum.WalkSpeed end
		speedApplied = true
		hum.WalkSpeed = config.speed
	elseif speedApplied then
		hum.WalkSpeed = speedOrig
		speedApplied = false
	end

	if config.jumpOn then
		if not jumpApplied then jumpOrig = hum.JumpPower end
		jumpApplied = true
		hum.UseJumpPower = true
		hum.JumpPower = config.jump
	elseif jumpApplied then
		hum.JumpPower = jumpOrig
		jumpApplied = false
	end

	if config.farm and hrp and hum.Health > 0 then
		local coin = nearestCoin(hrp)
		if coin then
			local target = coin.Position + Vector3.new(0, 2.5, 0)
			local pos = hrp.Position
			local dir = target - pos
			local dist = dir.Magnitude
			if dist > 1.5 then
				local step = math.min(dist, config.farmSpeed * dt)
				hrp.CFrame = CFrame.new(pos + dir.Unit * step)
			else
				hrp.CFrame = CFrame.new(target)
			end
		end
	end
end)

task.spawn(function()
	while gui.Parent do
		pcall(syncESP)
		task.wait(0.35)
	end
end)

UIS.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then
		panel.Visible = not panel.Visible
	end
end)

setStatus("Ready  ·  CTRL toggles menu")
print("[MM2 Utilities] Loaded (original)")
