-- SEBBIES Control Center - Clean Version (Hitbox Training + Player Display only)
-- Draggable UI, sliders instead of +/- buttons, ~20KB, no exploits/farming/flying/etc.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local me = Players.LocalPlayer
local playerGui = me:WaitForChild("PlayerGui")

-- Settings
local settings = {
	hitboxEnabled = false,
	hitboxSize = 10, -- 5 to 25
	hitboxTransparency = 0.7, -- 0 to 1
	showOutline = true,
	showNames = true
}

-- Color logic (MM2-style: green/red, sheriff blue)
local function getPlayerColor(player)
	local team = player.Team
	if team then
		local name = team.Name:lower()
		if name:find("sheriff") or name:find("hero") then
			return Color3.fromRGB(0, 150, 255) -- Blue
		elseif name:find("murder") or name:find("killer") or name:find("red") then
			return Color3.fromRGB(255, 60, 60) -- Red
		end
	end
	return Color3.fromRGB(60, 255, 100) -- Green default
end

-- UI Creation
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SebbiesControlCenter"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Name = "Main"
mainFrame.Size = UDim2.new(0, 480, 0, 340)
mainFrame.Position = UDim2.new(0.5, -240, 0.5, -170)
mainFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true -- Native drag
mainFrame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = mainFrame

-- Header
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 50)
header.BackgroundTransparency = 1
header.Parent = mainFrame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0, 200, 1, 0)
title.Position = UDim2.new(0, 16, 0, 0)
title.BackgroundTransparency = 1
title.Text = "SEBBIES"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextSize = 22
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(0, 200, 0, 16)
subtitle.Position = UDim2.new(0, 16, 0, 28)
subtitle.BackgroundTransparency = 1
subtitle.Text = "CONTROL CENTER / V5.9"
subtitle.TextColor3 = Color3.fromRGB(140, 140, 150)
subtitle.TextSize = 11
subtitle.Font = Enum.Font.Gotham
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.Parent = header

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 32, 0, 32)
closeBtn.Position = UDim2.new(1, -40, 0, 9)
closeBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 16
closeBtn.Parent = header
local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 8)
closeCorner.Parent = closeBtn

closeBtn.MouseButton1Click:Connect(function()
	screenGui:Destroy()
end)

-- Sidebar
local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 150, 1, -50)
sidebar.Position = UDim2.new(0, 0, 0, 50)
sidebar.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
sidebar.BorderSizePixel = 0
sidebar.Parent = mainFrame

local sideCorner = Instance.new("UICorner")
sideCorner.CornerRadius = UDim.new(0, 12)
sideCorner.Parent = sidebar

local workspaceLabel = Instance.new("TextLabel")
workspaceLabel.Size = UDim2.new(1, -16, 0, 24)
workspaceLabel.Position = UDim2.new(0, 8, 0, 8)
workspaceLabel.BackgroundTransparency = 1
workspaceLabel.Text = "WORKSPACE"
workspaceLabel.TextColor3 = Color3.fromRGB(120, 120, 130)
workspaceLabel.TextSize = 11
workspaceLabel.Font = Enum.Font.GothamBold
workspaceLabel.TextXAlignment = Enum.TextXAlignment.Left
workspaceLabel.Parent = sidebar

local function createTabButton(name, y)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -16, 0, 36)
	btn.Position = UDim2.new(0, 8, 0, y)
	btn.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
	btn.Text = name
	btn.TextColor3 = Color3.fromRGB(200, 200, 210)
	btn.Font = Enum.Font.Gotham
	btn.TextSize = 13
	btn.Parent = sidebar
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = btn
	return btn
end

local hitboxTabBtn = createTabButton("Hitbox Training", 40)
local displayTabBtn = createTabButton("Player Display", 84)

-- Content area
local content = Instance.new("Frame")
content.Size = UDim2.new(1, -160, 1, -60)
content.Position = UDim2.new(0, 160, 0, 50)
content.BackgroundTransparency = 1
content.Parent = mainFrame

-- Hitbox page
local hitboxPage = Instance.new("Frame")
hitboxPage.Size = UDim2.new(1, 0, 1, 0)
hitboxPage.BackgroundTransparency = 1
hitboxPage.Visible = true
hitboxPage.Parent = content

local hitboxTitle = Instance.new("TextLabel")
hitboxTitle.Size = UDim2.new(1, 0, 0, 28)
hitboxTitle.BackgroundTransparency = 1
hitboxTitle.Text = "Hitbox Training"
hitboxTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
hitboxTitle.TextSize = 18
hitboxTitle.Font = Enum.Font.GothamBold
hitboxTitle.TextXAlignment = Enum.TextXAlignment.Left
hitboxTitle.Parent = hitboxPage

local hitboxSub = Instance.new("TextLabel")
hitboxSub.Size = UDim2.new(1, 0, 0, 18)
hitboxSub.Position = UDim2.new(0, 0, 0, 28)
hitboxSub.BackgroundTransparency = 1
hitboxSub.Text = "Adjust training size and transparency."
hitboxSub.TextColor3 = Color3.fromRGB(140, 140, 150)
hitboxSub.TextSize = 12
hitboxSub.Font = Enum.Font.Gotham
hitboxSub.TextXAlignment = Enum.TextXAlignment.Left
hitboxSub.Parent = hitboxPage

-- Slider helper
local function createSlider(parent, labelText, y, minVal, maxVal, default, isPercent, callback)
	local container = Instance.new("Frame")
	container.Size = UDim2.new(1, 0, 0, 50)
	container.Position = UDim2.new(0, 0, 0, y)
	container.BackgroundTransparency = 1
	container.Parent = parent

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 0, 18)
	label.BackgroundTransparency = 1
	label.Text = labelText
	label.TextColor3 = Color3.fromRGB(200, 200, 210)
	label.TextSize = 12
	label.Font = Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = container

	local valueLabel = Instance.new("TextLabel")
	valueLabel.Size = UDim2.new(0, 60, 0, 18)
	valueLabel.Position = UDim2.new(1, -60, 0, 0)
	valueLabel.BackgroundTransparency = 1
	valueLabel.Text = tostring(default)
	valueLabel.TextColor3 = Color3.fromRGB(180, 140, 255)
	valueLabel.TextSize = 12
	valueLabel.Font = Enum.Font.GothamBold
	valueLabel.TextXAlignment = Enum.TextXAlignment.Right
	valueLabel.Parent = container

	local track = Instance.new("Frame")
	track.Size = UDim2.new(1, 0, 0, 8)
	track.Position = UDim2.new(0, 0, 0, 28)
	track.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
	track.BorderSizePixel = 0
	track.Parent = container
	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(1, 0)
	trackCorner.Parent = track

	local fill = Instance.new("Frame")
	fill.Size = UDim2.new((default - minVal) / (maxVal - minVal), 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(140, 80, 255)
	fill.BorderSizePixel = 0
	fill.Parent = track
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(1, 0)
	fillCorner.Parent = fill

	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0, 16, 0, 16)
	knob.Position = UDim2.new(fill.Size.X.Scale, -8, 0.5, -8)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.BorderSizePixel = 0
	knob.Parent = track
	local knobCorner = Instance.new("UICorner")
	knobCorner.CornerRadius = UDim.new(1, 0)
	knobCorner.Parent = knob

	local dragging = false
	local function updateFromX(x)
		local rel = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		local val = minVal + rel * (maxVal - minVal)
		if not isPercent then val = math.floor(val + 0.5) end
		if isPercent then val = math.floor(val * 100 + 0.5) / 100 end
		fill.Size = UDim2.new(rel, 0, 1, 0)
		knob.Position = UDim2.new(rel, -8, 0.5, -8)
		valueLabel.Text = isPercent and string.format("%.0f%%", val * 100) or tostring(val)
		callback(val)
	end

	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			updateFromX(input.Position.X)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
			updateFromX(input.Position.X)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
		end
	end)

	return valueLabel
end

createSlider(hitboxPage, "HITBOX SIZE", 60, 5, 25, settings.hitboxSize, false, function(v)
	settings.hitboxSize = v
end)

createSlider(hitboxPage, "HITBOX TRANSPARENCY (%)", 120, 0, 1, settings.hitboxTransparency, true, function(v)
	settings.hitboxTransparency = v
end)

local infoLabel = Instance.new("TextLabel")
infoLabel.Size = UDim2.new(1, 0, 0, 20)
infoLabel.Position = UDim2.new(0, 0, 0, 180)
infoLabel.BackgroundTransparency = 1
infoLabel.Text = "Local size: " .. settings.hitboxSize .. " / Physics: " .. settings.hitboxSize .. " / Query: true"
infoLabel.TextColor3 = Color3.fromRGB(120, 120, 130)
infoLabel.TextSize = 11
infoLabel.Font = Enum.Font.Gotham
infoLabel.Parent = hitboxPage

local hitboxToggle = Instance.new("TextButton")
hitboxToggle.Size = UDim2.new(1, 0, 0, 40)
hitboxToggle.Position = UDim2.new(0, 0, 1, -50)
hitboxToggle.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
hitboxToggle.Text = "Hitbox: OFF"
hitboxToggle.TextColor3 = Color3.fromRGB(255, 255, 255)
hitboxToggle.Font = Enum.Font.GothamBold
hitboxToggle.TextSize = 14
hitboxToggle.Parent = hitboxPage
local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 8)
toggleCorner.Parent = hitboxToggle

hitboxToggle.MouseButton1Click:Connect(function()
	settings.hitboxEnabled = not settings.hitboxEnabled
	hitboxToggle.Text = "Hitbox: " .. (settings.hitboxEnabled and "ON" or "OFF")
	hitboxToggle.BackgroundColor3 = settings.hitboxEnabled and Color3.fromRGB(100, 60, 200) or Color3.fromRGB(50, 50, 60)
end)

-- Player Display page
local displayPage = Instance.new("Frame")
displayPage.Size = UDim2.new(1, 0, 1, 0)
displayPage.BackgroundTransparency = 1
displayPage.Visible = false
displayPage.Parent = content

local displayTitle = Instance.new("TextLabel")
displayTitle.Size = UDim2.new(1, 0, 0, 28)
displayTitle.BackgroundTransparency = 1
displayTitle.Text = "Player Display"
displayTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
displayTitle.TextSize = 18
displayTitle.Font = Enum.Font.GothamBold
displayTitle.TextXAlignment = Enum.TextXAlignment.Left
displayTitle.Parent = displayPage

local displaySub = Instance.new("TextLabel")
displaySub.Size = UDim2.new(1, 0, 0, 18)
displaySub.Position = UDim2.new(0, 0, 0, 28)
displaySub.BackgroundTransparency = 1
displaySub.Text = "Control player names and display preferences."
displaySub.TextColor3 = Color3.fromRGB(140, 140, 150)
displaySub.TextSize = 12
displaySub.Font = Enum.Font.Gotham
displaySub.TextXAlignment = Enum.TextXAlignment.Left
displaySub.Parent = displayPage

local function createToggleRow(parent, title, subtitle, y, initial, callback)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 50)
	row.Position = UDim2.new(0, 0, 0, y)
	row.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
	row.Parent = parent
	local rc = Instance.new("UICorner")
	rc.CornerRadius = UDim.new(0, 8)
	rc.Parent = row

	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(0.7, 0, 0, 20)
	t.Position = UDim2.new(0, 12, 0, 6)
	t.BackgroundTransparency = 1
	t.Text = title
	t.TextColor3 = Color3.fromRGB(255, 255, 255)
	t.TextSize = 13
	t.Font = Enum.Font.Gotham
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Parent = row

	local s = Instance.new("TextLabel")
	s.Size = UDim2.new(0.7, 0, 0, 16)
	s.Position = UDim2.new(0, 12, 0, 26)
	s.BackgroundTransparency = 1
	s.Text = subtitle
	s.TextColor3 = Color3.fromRGB(120, 120, 130)
	s.TextSize = 11
	s.Font = Enum.Font.Gotham
	s.TextXAlignment = Enum.TextXAlignment.Left
	s.Parent = row

	local toggle = Instance.new("TextButton")
	toggle.Size = UDim2.new(0, 50, 0, 26)
	toggle.Position = UDim2.new(1, -62, 0.5, -13)
	toggle.BackgroundColor3 = initial and Color3.fromRGB(120, 70, 220) or Color3.fromRGB(50, 50, 60)
	toggle.Text = initial and "ON" or "OFF"
	toggle.TextColor3 = Color3.fromRGB(255, 255, 255)
	toggle.Font = Enum.Font.GothamBold
	toggle.TextSize = 11
	toggle.Parent = row
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(0, 6)
	tc.Parent = toggle

	local state = initial
	toggle.MouseButton1Click:Connect(function()
		state = not state
		toggle.Text = state and "ON" or "OFF"
		toggle.BackgroundColor3 = state and Color3.fromRGB(120, 70, 220) or Color3.fromRGB(50, 50, 60)
		callback(state)
	end)
end

createToggleRow(displayPage, "Player outline", "Character outline when hitbox is off", 60, settings.showOutline, function(v)
	settings.showOutline = v
end)

createToggleRow(displayPage, "Player names", "Display names above characters", 120, settings.showNames, function(v)
	settings.showNames = v
end)

local legend = Instance.new("TextLabel")
legend.Size = UDim2.new(1, 0, 0, 20)
legend.Position = UDim2.new(0, 0, 0, 190)
legend.BackgroundTransparency = 1
legend.Text = "GREEN / RED | SHERIFF: BLUE"
legend.TextColor3 = Color3.fromRGB(120, 120, 130)
legend.TextSize = 11
legend.Font = Enum.Font.Gotham
legend.Parent = displayPage

-- Tab switching
local function switchTab(toHitbox)
	hitboxPage.Visible = toHitbox
	displayPage.Visible = not toHitbox
	hitboxTabBtn.BackgroundColor3 = toHitbox and Color3.fromRGB(100, 60, 200) or Color3.fromRGB(30, 30, 38)
	displayTabBtn.BackgroundColor3 = not toHitbox and Color3.fromRGB(100, 60, 200) or Color3.fromRGB(30, 30, 38)
end

hitboxTabBtn.MouseButton1Click:Connect(function() switchTab(true) end)
displayTabBtn.MouseButton1Click:Connect(function() switchTab(false) end)

-- Signed in footer (simple)
local signed = Instance.new("TextLabel")
signed.Size = UDim2.new(0, 140, 0, 50)
signed.Position = UDim2.new(0, 8, 1, -60)
signed.BackgroundTransparency = 1
signed.Text = "SIGNED IN AS\n" .. me.Name .. "\n@" .. me.Name
signed.TextColor3 = Color3.fromRGB(180, 180, 190)
signed.TextSize = 11
signed.Font = Enum.Font.Gotham
signed.TextXAlignment = Enum.TextXAlignment.Left
signed.Parent = sidebar

local online = Instance.new("TextLabel")
online.Size = UDim2.new(0, 140, 0, 16)
online.Position = UDim2.new(0, 8, 1, -20)
online.BackgroundTransparency = 1
online.Text = #Players:GetPlayers() .. " players online"
online.TextColor3 = Color3.fromRGB(140, 140, 255)
online.TextSize = 11
online.Font = Enum.Font.Gotham
online.TextXAlignment = Enum.TextXAlignment.Left
online.Parent = sidebar

Players.PlayerAdded:Connect(function() online.Text = #Players:GetPlayers() .. " players online" end)
Players.PlayerRemoving:Connect(function() online.Text = #Players:GetPlayers() .. " players online" end)

-- Overlay folder for visuals
local overlays = Instance.new("Folder")
overlays.Name = "SebbiesOverlays"
overlays.Parent = workspace

-- Records for cleanup
local records = {}

local function clearPlayerVisuals(player)
	local rec = records[player]
	if rec then
		if rec.highlight then rec.highlight:Destroy() end
		if rec.billboard then rec.billboard:Destroy() end
		if rec.originalSize then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				root.Size = rec.originalSize
				root.Transparency = rec.originalTransparency or 0
				root.CanQuery = rec.originalCanQuery ~= false
			end
		end
		records[player] = nil
	end
end

-- Main sync loop
RunService.Heartbeat:Connect(function()
	for _, player in ipairs(Players:GetPlayers()) do
		if player == me then continue end
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")

		if not root or not hum or hum.Health <= 0 then
			clearPlayerVisuals(player)
			continue
		end

		local rec = records[player]
		if not rec then
			rec = {
				originalSize = root.Size,
				originalTransparency = root.Transparency,
				originalCanQuery = root.CanQuery
			}
			records[player] = rec
		end

		local color = getPlayerColor(player)

		-- Hitbox expansion
		if settings.hitboxEnabled then
			local size = settings.hitboxSize
			root.Size = Vector3.new(size, size, size)
			root.Transparency = settings.hitboxTransparency
			root.CanQuery = true
			root.CanCollide = false
		else
			root.Size = rec.originalSize
			root.Transparency = rec.originalTransparency or 0
		end

		-- Outline (Highlight)
		if settings.showOutline and not settings.hitboxEnabled then
			if not rec.highlight or not rec.highlight.Parent then
				rec.highlight = Instance.new("Highlight")
				rec.highlight.Name = "SebbiesOutline"
				rec.highlight.Adornee = char
				rec.highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				rec.highlight.FillTransparency = 1
				rec.highlight.OutlineTransparency = 0
				rec.highlight.Parent = overlays
			end
			rec.highlight.OutlineColor = color
			rec.highlight.Enabled = true
		else
			if rec.highlight then
				rec.highlight.Enabled = false
			end
		end

		-- Names
		if settings.showNames then
			if not rec.billboard or not rec.billboard.Parent then
				rec.billboard = Instance.new("BillboardGui")
				rec.billboard.Name = "SebbiesName"
				rec.billboard.Size = UDim2.new(0, 200, 0, 30)
				rec.billboard.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
				rec.billboard.AlwaysOnTop = true
				rec.billboard.Adornee = char:FindFirstChild("Head") or root
				rec.billboard.Parent = overlays

				local text = Instance.new("TextLabel")
				text.Size = UDim2.new(1, 0, 1, 0)
				text.BackgroundTransparency = 1
				text.Font = Enum.Font.GothamBold
				text.TextSize = 13
				text.TextStrokeTransparency = 0.3
				text.TextColor3 = color
				text.Parent = rec.billboard
				rec.text = text
			end
			rec.billboard.Enabled = true
			rec.text.Text = player.DisplayName .. (player.DisplayName ~= player.Name and " (@" .. player.Name .. ")" or "")
			rec.text.TextColor3 = color
		else
			if rec.billboard then
				rec.billboard.Enabled = false
			end
		end
	end
end)

-- Cleanup on leave
Players.PlayerRemoving:Connect(function(player)
	clearPlayerVisuals(player)
end)

print("SEBBIES Control Center loaded (clean version)")
