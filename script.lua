-- SEBBIES Control Center V1.6
-- Looks for role values, white in lobby, red only on real enemies

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local me = Players.LocalPlayer
if not me then return end

print("[SEBBIES] Starting V1.6...")

local settings = {
	hitboxEnabled = false,
	hitboxSize = 10,
	hitboxTransparency = 0.7,
	showOutline = true,
	showNames = true
}

local function isFullyInvisible(character)
	local total, visible = 0, 0
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			total += 1
			if part.Transparency < 0.95 then visible += 1 end
		end
	end
	return total > 0 and visible == 0
end

-- Check common role value names
local function getRole(player)
	local char = player.Character
	local function check(obj)
		if not obj then return nil end
		for _, v in ipairs(obj:GetChildren()) do
			local n = v.Name:lower()
			if n == "role" or n == "status" or n == "enemy" or n == "murderer" or n == "opponent" or n == "teamrole" or n == "class" then
				if v:IsA("StringValue") or v:IsA("IntValue") then
					return tostring(v.Value):lower()
				elseif v:IsA("BoolValue") then
					return v.Value and "enemy" or "friendly"
				end
			end
		end
		return nil
	end
	return check(char) or check(player)
end

-- Simple lobby check: if local player Y is high or no role set on anyone
local function isInLobby()
	local char = me.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root.Position.Y > 150 then return true end
	-- If no one has a role value, treat as lobby
	local hasRole = false
	for _, plr in ipairs(Players:GetPlayers()) do
		if getRole(plr) then hasRole = true break end
	end
	return not hasRole
end

local function getOutlineColor(player)
	if isInLobby() then
		return Color3.fromRGB(255, 255, 255)
	end
	local role = getRole(player)
	if role then
		if role:find("enemy") or role:find("murder") or role:find("opponent") or role:find("bad") then
			return Color3.fromRGB(255, 60, 60)
		end
		if role:find("team") or role:find("friend") or role:find("innocent") or role:find("good") then
			return Color3.fromRGB(60, 255, 100)
		end
	end
	-- Fallback to team
	if player.Team and me.Team and player.Team == me.Team then
		return Color3.fromRGB(60, 255, 100)
	end
	if player.Team and me.Team and player.Team ~= me.Team then
		return Color3.fromRGB(255, 60, 60)
	end
	return Color3.fromRGB(255, 255, 255)
end

local function isEnemy(player)
	if isInLobby() then return false end
	local color = getOutlineColor(player)
	return color == Color3.fromRGB(255, 60, 60)
end

-- Clean old
pcall(function()
	for _, g in ipairs(CoreGui:GetChildren()) do
		if g.Name == "SebbiesControlCenter" then g:Destroy() end
	end
end)
pcall(function()
	local pg = me:FindFirstChild("PlayerGui")
	if pg then
		for _, g in ipairs(pg:GetChildren()) do
			if g.Name == "SebbiesControlCenter" then g:Destroy() end
		end
	end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "SebbiesControlCenter"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 999
gui.IgnoreGuiInset = true

local parented = false
pcall(function()
	gui.Parent = CoreGui
	parented = true
end)
if not parented then
	pcall(function()
		gui.Parent = me:WaitForChild("PlayerGui", 5)
		parented = true
	end)
end
if not parented then
	warn("[SEBBIES] Failed to parent GUI")
	return
end

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 560, 0, 360)
main.Position = UDim2.new(0.5, -280, 0.5, -180)
main.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
main.BorderSizePixel = 0
main.Active = true
main.Parent = gui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = main

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not gameProcessed and input.KeyCode == Enum.KeyCode.LeftControl then
		main.Visible = not main.Visible
	end
end)

-- Header
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 48)
header.BackgroundTransparency = 1
header.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0, 200, 0, 24)
title.Position = UDim2.new(0, 16, 0, 4)
title.BackgroundTransparency = 1
title.Text = "SEBBIES"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextSize = 20
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local sub = Instance.new("TextLabel")
sub.Size = UDim2.new(0, 200, 0, 14)
sub.Position = UDim2.new(0, 16, 0, 26)
sub.BackgroundTransparency = 1
sub.Text = "CONTROL CENTER / V1.6"
sub.TextColor3 = Color3.fromRGB(130, 130, 140)
sub.TextSize = 10
sub.Font = Enum.Font.Gotham
sub.TextXAlignment = Enum.TextXAlignment.Left
sub.Parent = header

local close = Instance.new("TextButton")
close.Size = UDim2.new(0, 28, 0, 28)
close.Position = UDim2.new(1, -40, 0, 10)
close.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
close.Text = "X"
close.TextColor3 = Color3.fromRGB(255, 255, 255)
close.Font = Enum.Font.GothamBold
close.TextSize = 14
close.Parent = header
local closeC = Instance.new("UICorner")
closeC.CornerRadius = UDim.new(0, 6)
closeC.Parent = close
close.MouseButton1Click:Connect(function()
	main.Visible = false
end)

-- Sidebar
local side = Instance.new("Frame")
side.Size = UDim2.new(0, 150, 1, -48)
side.Position = UDim2.new(0, 0, 0, 48)
side.BackgroundColor3 = Color3.fromRGB(12, 12, 16)
side.BorderSizePixel = 0
side.Parent = main
local sideC = Instance.new("UICorner")
sideC.CornerRadius = UDim.new(0, 12)
sideC.Parent = side

local ws = Instance.new("TextLabel")
ws.Size = UDim2.new(1, -12, 0, 16)
ws.Position = UDim2.new(0, 10, 0, 8)
ws.BackgroundTransparency = 1
ws.Text = "WORKSPACE"
ws.TextColor3 = Color3.fromRGB(110, 110, 120)
ws.TextSize = 10
ws.Font = Enum.Font.GothamBold
ws.TextXAlignment = Enum.TextXAlignment.Left
ws.Parent = side

local function tabBtn(text, y)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -20, 0, 34)
	b.Position = UDim2.new(0, 10, 0, y)
	b.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
	b.Text = text
	b.TextColor3 = Color3.fromRGB(210, 210, 220)
	b.Font = Enum.Font.Gotham
	b.TextSize = 12
	b.Parent = side
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = b
	return b
end

local hitboxBtn = tabBtn("Hitbox Training", 34)
local displayBtn = tabBtn("Player Display", 74)

-- Content
local content = Instance.new("Frame")
content.Size = UDim2.new(1, -160, 1, -56)
content.Position = UDim2.new(0, 160, 0, 48)
content.BackgroundTransparency = 1
content.Parent = main

local hitboxPage = Instance.new("Frame")
hitboxPage.Size = UDim2.new(1, 0, 1, 0)
hitboxPage.BackgroundTransparency = 1
hitboxPage.Visible = true
hitboxPage.Parent = content

local hTitle = Instance.new("TextLabel")
hTitle.Size = UDim2.new(1, 0, 0, 24)
hTitle.BackgroundTransparency = 1
hTitle.Text = "Hitbox Training"
hTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
hTitle.TextSize = 16
hTitle.Font = Enum.Font.GothamBold
hTitle.TextXAlignment = Enum.TextXAlignment.Left
hTitle.Parent = hitboxPage

local hSub = Instance.new("TextLabel")
hSub.Size = UDim2.new(1, 0, 0, 14)
hSub.Position = UDim2.new(0, 0, 0, 22)
hSub.BackgroundTransparency = 1
hSub.Text = "Adjust training size and transparency."
hSub.TextColor3 = Color3.fromRGB(140, 140, 150)
hSub.TextSize = 11
hSub.Font = Enum.Font.Gotham
hSub.TextXAlignment = Enum.TextXAlignment.Left
hSub.Parent = hitboxPage

local function makeSlider(parent, label, y, min, max, default, percent, onChange)
	local box = Instance.new("Frame")
	box.Size = UDim2.new(1, -20, 0, 52)
	box.Position = UDim2.new(0, 0, 0, y)
	box.BackgroundTransparency = 1
	box.Parent = parent

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -70, 0, 16)
	lbl.BackgroundTransparency = 1
	lbl.Text = label
	lbl.TextColor3 = Color3.fromRGB(200, 200, 210)
	lbl.TextSize = 11
	lbl.Font = Enum.Font.Gotham
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = box

	local val = Instance.new("TextLabel")
	val.Size = UDim2.new(0, 60, 0, 16)
	val.Position = UDim2.new(1, -60, 0, 0)
	val.BackgroundTransparency = 1
	val.Text = percent and string.format("%.0f%%", default * 100) or tostring(default)
	val.TextColor3 = Color3.fromRGB(170, 130, 255)
	val.TextSize = 11
	val.Font = Enum.Font.GothamBold
	val.TextXAlignment = Enum.TextXAlignment.Right
	val.Parent = box

	local track = Instance.new("Frame")
	track.Size = UDim2.new(1, 0, 0, 6)
	track.Position = UDim2.new(0, 0, 0, 28)
	track.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
	track.BorderSizePixel = 0
	track.Parent = box
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(1, 0)
	tc.Parent = track

	local fill = Instance.new("Frame")
	local ratio = (default - min) / (max - min)
	fill.Size = UDim2.new(ratio, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(130, 80, 255)
	fill.BorderSizePixel = 0
	fill.Parent = track
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(1, 0)
	fc.Parent = fill

	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0, 12, 0, 12)
	knob.Position = UDim2.new(ratio, -6, 0.5, -6)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.BorderSizePixel = 0
	knob.Parent = track
	local kc = Instance.new("UICorner")
	kc.CornerRadius = UDim.new(1, 0)
	kc.Parent = knob

	local sDrag = false
	local function setFromX(x)
		local r = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		local v = min + r * (max - min)
		if not percent then v = math.floor(v + 0.5) end
		fill.Size = UDim2.new(r, 0, 1, 0)
		knob.Position = UDim2.new(r, -6, 0.5, -6)
		val.Text = percent and string.format("%.0f%%", v * 100) or tostring(v)
		onChange(v)
	end

	track.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then
			sDrag = true
			setFromX(i.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(i)
		if sDrag and i.UserInputType == Enum.UserInputType.MouseMovement then
			setFromX(i.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then sDrag = false end
	end)
end

makeSlider(hitboxPage, "HITBOX SIZE", 46, 5, 25, settings.hitboxSize, false, function(v)
	settings.hitboxSize = v
end)
makeSlider(hitboxPage, "HITBOX TRANSPARENCY (%)", 104, 0, 1, settings.hitboxTransparency, true, function(v)
	settings.hitboxTransparency = v
end)

local info = Instance.new("TextLabel")
info.Size = UDim2.new(1, -20, 0, 14)
info.Position = UDim2.new(0, 0, 0, 162)
info.BackgroundTransparency = 1
info.Text = "Local size: 10 / Physics: 10 / Query: true"
info.TextColor3 = Color3.fromRGB(110, 110, 120)
info.TextSize = 10
info.Font = Enum.Font.Gotham
info.Parent = hitboxPage

local toggle = Instance.new("TextButton")
toggle.Size = UDim2.new(1, -20, 0, 36)
toggle.Position = UDim2.new(0, 0, 1, -46)
toggle.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
toggle.Text = "Hitbox: OFF"
toggle.TextColor3 = Color3.fromRGB(255, 255, 255)
toggle.Font = Enum.Font.GothamBold
toggle.TextSize = 13
toggle.Parent = hitboxPage
local tc2 = Instance.new("UICorner")
tc2.CornerRadius = UDim.new(0, 6)
tc2.Parent = toggle

toggle.MouseButton1Click:Connect(function()
	settings.hitboxEnabled = not settings.hitboxEnabled
	toggle.Text = "Hitbox: " .. (settings.hitboxEnabled and "ON" or "OFF")
	toggle.BackgroundColor3 = settings.hitboxEnabled and Color3.fromRGB(120, 70, 220) or Color3.fromRGB(45, 45, 55)
end)

-- Display page
local displayPage = Instance.new("Frame")
displayPage.Size = UDim2.new(1, 0, 1, 0)
displayPage.BackgroundTransparency = 1
displayPage.Visible = false
displayPage.Parent = content

local dTitle = Instance.new("TextLabel")
dTitle.Size = UDim2.new(1, 0, 0, 24)
dTitle.BackgroundTransparency = 1
dTitle.Text = "Player Display"
dTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
dTitle.TextSize = 16
dTitle.Font = Enum.Font.GothamBold
dTitle.TextXAlignment = Enum.TextXAlignment.Left
dTitle.Parent = displayPage

local dSub = Instance.new("TextLabel")
dSub.Size = UDim2.new(1, 0, 0, 14)
dSub.Position = UDim2.new(0, 0, 0, 22)
dSub.BackgroundTransparency = 1
dSub.Text = "Control player names and display preferences."
dSub.TextColor3 = Color3.fromRGB(140, 140, 150)
dSub.TextSize = 11
dSub.Font = Enum.Font.Gotham
dSub.TextXAlignment = Enum.TextXAlignment.Left
dSub.Parent = displayPage

local function toggleRow(parent, title, subtitle, y, start, cb)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -20, 0, 48)
	row.Position = UDim2.new(0, 0, 0, y)
	row.BackgroundColor3 = Color3.fromRGB(26, 26, 34)
	row.Parent = parent
	local rc = Instance.new("UICorner")
	rc.CornerRadius = UDim.new(0, 6)
	rc.Parent = row

	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(0.62, 0, 0, 16)
	t.Position = UDim2.new(0, 10, 0, 6)
	t.BackgroundTransparency = 1
	t.Text = title
	t.TextColor3 = Color3.fromRGB(255, 255, 255)
	t.TextSize = 12
	t.Font = Enum.Font.Gotham
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Parent = row

	local s = Instance.new("TextLabel")
	s.Size = UDim2.new(0.62, 0, 0, 12)
	s.Position = UDim2.new(0, 10, 0, 26)
	s.BackgroundTransparency = 1
	s.Text = subtitle
	s.TextColor3 = Color3.fromRGB(120, 120, 130)
	s.TextSize = 10
	s.Font = Enum.Font.Gotham
	s.TextXAlignment = Enum.TextXAlignment.Left
	s.Parent = row

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 46, 0, 22)
	btn.Position = UDim2.new(1, -56, 0.5, -11)
	btn.BackgroundColor3 = start and Color3.fromRGB(120, 70, 220) or Color3.fromRGB(50, 50, 60)
	btn.Text = start and "ON" or "OFF"
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 10
	btn.Parent = row
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0, 5)
	bc.Parent = btn

	local st = start
	btn.MouseButton1Click:Connect(function()
		st = not st
		btn.Text = st and "ON" or "OFF"
		btn.BackgroundColor3 = st and Color3.fromRGB(120, 70, 220) or Color3.fromRGB(50, 50, 60)
		cb(st)
	end)
end

toggleRow(displayPage, "Player outline", "Character outline when hitbox is off", 46, settings.showOutline, function(v)
	settings.showOutline = v
end)
toggleRow(displayPage, "Player names", "Display names above characters", 100, settings.showNames, function(v)
	settings.showNames = v
end)

local legend = Instance.new("TextLabel")
legend.Size = UDim2.new(1, -20, 0, 14)
legend.Position = UDim2.new(0, 0, 0, 156)
legend.BackgroundTransparency = 1
legend.Text = "LOBBY: WHITE | ENEMY: RED | TEAM: GREEN"
legend.TextColor3 = Color3.fromRGB(110, 110, 120)
legend.TextSize = 10
legend.Font = Enum.Font.Gotham
legend.Parent = displayPage

local function switch(toHitbox)
	hitboxPage.Visible = toHitbox
	displayPage.Visible = not toHitbox
	hitboxBtn.BackgroundColor3 = toHitbox and Color3.fromRGB(120, 70, 220) or Color3.fromRGB(28, 28, 36)
	displayBtn.BackgroundColor3 = not toHitbox and Color3.fromRGB(120, 70, 220) or Color3.fromRGB(28, 28, 36)
end
hitboxBtn.MouseButton1Click:Connect(function() switch(true) end)
displayBtn.MouseButton1Click:Connect(function() switch(false) end)

-- Footer
local signed = Instance.new("TextLabel")
signed.Size = UDim2.new(0, 140, 0, 40)
signed.Position = UDim2.new(0, 10, 1, -56)
signed.BackgroundTransparency = 1
signed.Text = "SIGNED IN AS\n" .. me.Name .. "\n@" .. me.Name
signed.TextColor3 = Color3.fromRGB(180, 180, 190)
signed.TextSize = 10
signed.Font = Enum.Font.Gotham
signed.TextXAlignment = Enum.TextXAlignment.Left
signed.Parent = side

local online = Instance.new("TextLabel")
online.Size = UDim2.new(0, 140, 0, 14)
online.Position = UDim2.new(0, 10, 1, -18)
online.BackgroundTransparency = 1
online.Text = #Players:GetPlayers() .. " players online"
online.TextColor3 = Color3.fromRGB(140, 140, 255)
online.TextSize = 10
online.Font = Enum.Font.Gotham
online.TextXAlignment = Enum.TextXAlignment.Left
online.Parent = side

Players.PlayerAdded:Connect(function() online.Text = #Players:GetPlayers() .. " players online" end)
Players.PlayerRemoving:Connect(function() online.Text = #Players:GetPlayers() .. " players online" end)

-- Overlays
local overlays = Instance.new("Folder")
overlays.Name = "SebbiesOverlays"
overlays.Parent = workspace

local records = {}

local function cleanup(player)
	local r = records[player]
	if not r then return end
	if r.highlight then r.highlight:Destroy() end
	if r.billboard then r.billboard:Destroy() end
	if r.hitboxVis then r.hitboxVis:Destroy() end
	if r.hitboxOutline then r.hitboxOutline:Destroy() end
	if r.limbOutlines then
		for _, box in pairs(r.limbOutlines) do
			if box and box.Parent then box:Destroy() end
		end
	end
	if r.origSize and player.Character then
		local root = player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			root.Size = r.origSize
			root.Transparency = r.origTrans or 0
		end
	end
	records[player] = nil
end

local function syncGhostOutlines(rec, character, color)
	if not rec.limbOutlines then rec.limbOutlines = {} end
	local seen = {}
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			seen[part] = true
			local box = rec.limbOutlines[part]
			if not box or not box.Parent then
				box = Instance.new("SelectionBox")
				box.Name = "SebbiesLimbOutline"
				box.Adornee = part
				box.LineThickness = 0.03
				box.SurfaceTransparency = 1
				box.Transparency = 0
				box.Parent = overlays
				rec.limbOutlines[part] = box
			end
			box.Color3 = color
			box.Visible = true
		end
	end
	for part, box in pairs(rec.limbOutlines) do
		if not seen[part] or not part.Parent then
			if box and box.Parent then box:Destroy() end
			rec.limbOutlines[part] = nil
		end
	end
end

task.spawn(function()
	while gui and gui.Parent do
		pcall(function()
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr == me then continue end
				local char = plr.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")

				if not root or not hum or hum.Health <= 0 then
					cleanup(plr)
					continue
				end

				local rec = records[plr]
				if not rec then
					rec = {
						origSize = root.Size,
						origTrans = root.Transparency,
						limbOutlines = {}
					}
					records[plr] = rec
					hum.Died:Connect(function()
						cleanup(plr)
					end)
				end

				local outlineColor = getOutlineColor(plr)
				local enemy = isEnemy(plr)
				local size = settings.hitboxSize
				local ghost = isFullyInvisible(char)

				-- Hitbox only on enemies
				if settings.hitboxEnabled and enemy then
					root.Size = Vector3.new(size, size, size)
					root.Transparency = settings.hitboxTransparency
					root.CanQuery = true
					root.CanCollide = false

					if not rec.hitboxVis or not rec.hitboxVis.Parent then
						rec.hitboxVis = Instance.new("BoxHandleAdornment")
						rec.hitboxVis.Name = "SebbiesHitbox"
						rec.hitboxVis.Adornee = root
						rec.hitboxVis.AlwaysOnTop = true
						rec.hitboxVis.ZIndex = 10
						rec.hitboxVis.Parent = overlays
					end
					rec.hitboxVis.Size = Vector3.new(size, size, size)
					rec.hitboxVis.Color3 = outlineColor
					rec.hitboxVis.Transparency = settings.hitboxTransparency
					rec.hitboxVis.Visible = true

					if not rec.hitboxOutline or not rec.hitboxOutline.Parent then
						rec.hitboxOutline = Instance.new("SelectionBox")
						rec.hitboxOutline.Name = "SebbiesHitboxOutline"
						rec.hitboxOutline.Adornee = root
						rec.hitboxOutline.LineThickness = 0.04
						rec.hitboxOutline.SurfaceTransparency = 1
						rec.hitboxOutline.Transparency = 0
						rec.hitboxOutline.Parent = overlays
					end
					rec.hitboxOutline.Color3 = outlineColor
					rec.hitboxOutline.Visible = true
				else
					root.Size = rec.origSize
					root.Transparency = rec.origTrans or 0
					if rec.hitboxVis then rec.hitboxVis.Visible = false end
					if rec.hitboxOutline then rec.hitboxOutline.Visible = false end
				end

				-- Outline
				if settings.showOutline and not (settings.hitboxEnabled and enemy) then
					if ghost then
						if rec.highlight then rec.highlight.Enabled = false end
						syncGhostOutlines(rec, char, outlineColor)
					else
						if rec.limbOutlines then
							for _, box in pairs(rec.limbOutlines) do
								if box then box.Visible = false end
							end
						end
						if not rec.highlight or not rec.highlight.Parent then
							rec.highlight = Instance.new("Highlight")
							rec.highlight.Name = "SebbiesOutline"
							rec.highlight.Adornee = char
							rec.highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
							rec.highlight.FillTransparency = 1
							rec.highlight.OutlineTransparency = 0
							rec.highlight.Parent = overlays
						end
						rec.highlight.OutlineColor = outlineColor
						rec.highlight.Enabled = true
					end
				else
					if rec.highlight then rec.highlight.Enabled = false end
					if rec.limbOutlines then
						for _, box in pairs(rec.limbOutlines) do
							if box then box.Visible = false end
						end
					end
				end

				-- Names white
				if settings.showNames then
					if not rec.billboard or not rec.billboard.Parent then
						rec.billboard = Instance.new("BillboardGui")
						rec.billboard.Name = "SebbiesName"
						rec.billboard.Size = UDim2.new(0, 180, 0, 24)
						rec.billboard.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
						rec.billboard.AlwaysOnTop = true
						rec.billboard.Adornee = char:FindFirstChild("Head") or root
						rec.billboard.Parent = overlays

						local txt = Instance.new("TextLabel")
						txt.Size = UDim2.new(1, 0, 1, 0)
						txt.BackgroundTransparency = 1
						txt.Font = Enum.Font.GothamBold
						txt.TextSize = 12
						txt.TextStrokeTransparency = 0.2
						txt.TextColor3 = Color3.fromRGB(255, 255, 255)
						txt.Parent = rec.billboard
						rec.text = txt
					end
					rec.billboard.Enabled = true
					rec.text.Text = plr.DisplayName .. (plr.DisplayName ~= plr.Name and " (@" .. plr.Name .. ")" or "")
				else
					if rec.billboard then rec.billboard.Enabled = false end
				end
			end
		end)
		task.wait(0.2)
	end
end)

print("[SEBBIES] V1.6 loaded")
