-- Sebbies Clean V7.4 - Working version
-- Fixed: double-click, lag, stacked buttons, dead autofarm, outlines/names

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local me = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- State
local showOutlines = false
local showNames = false
local expansionEnabled = false
local farmEnabled = false
local farmSpeed = 22
local headSize = 10
local hitboxTrans = 0.5

-- UI
local gui = Instance.new("ScreenGui")
gui.Name = "SebbiesClean"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = me:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.new(0, 420, 0, 380)
panel.Position = UDim2.new(0.5, -210, 0.5, -190)
panel.BackgroundColor3 = Color3.fromRGB(19, 18, 26)
panel.BorderSizePixel = 0
panel.Active = true
panel.Draggable = true
panel.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = panel

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(91, 76, 138)
stroke.Transparency = 0.4
stroke.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 0, 36)
title.Position = UDim2.new(0, 12, 0, 8)
title.BackgroundTransparency = 1
title.Text = "SEBBIES"
title.TextColor3 = Color3.fromRGB(240, 240, 255)
title.TextSize = 22
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local close = Instance.new("TextButton")
close.Size = UDim2.new(0, 30, 0, 30)
close.Position = UDim2.new(1, -38, 0, 10)
close.BackgroundColor3 = Color3.fromRGB(40, 38, 55)
close.Text = "X"
close.TextColor3 = Color3.fromRGB(220, 220, 230)
close.TextSize = 16
close.Font = Enum.Font.GothamBold
close.Parent = panel
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 6)

local function makeToggle(y, labelText, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -24, 0, 44)
    row.Position = UDim2.new(0, 12, 0, y)
    row.BackgroundColor3 = Color3.fromRGB(33, 32, 44)
    row.BorderSizePixel = 0
    row.Parent = panel
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -90, 1, 0)
    lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = Color3.fromRGB(230, 230, 240)
    lbl.TextSize = 14
    lbl.Font = Enum.Font.GothamBold
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 64, 0, 28)
    btn.Position = UDim2.new(1, -76, 0.5, -14)
    btn.BackgroundColor3 = Color3.fromRGB(50, 48, 70)
    btn.Text = "OFF"
    btn.TextColor3 = Color3.fromRGB(230, 230, 240)
    btn.TextSize = 13
    btn.Font = Enum.Font.GothamBold
    btn.Parent = row
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    local on = false
    btn.MouseButton1Click:Connect(function()
        on = not on
        btn.Text = on and "ON" or "OFF"
        btn.BackgroundColor3 = on and Color3.fromRGB(120, 90, 200) or Color3.fromRGB(50, 48, 70)
        callback(on)
    end)
    return btn
end

-- Overlays folder
local overlays = Instance.new("Folder")
overlays.Name = "SebbiesOverlays"
overlays.Parent = workspace

-- Records for outlines/names
local records = {}

local function clearRecord(rec)
    if rec.highlight then rec.highlight:Destroy() end
    if rec.nameGui then rec.nameGui:Destroy() end
    if rec.hitbox then rec.hitbox:Destroy() end
    if rec.conn then rec.conn:Disconnect() end
end

local function syncPlayer(player)
    if player == me then return end
    local char = player.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then
        if records[player] then clearRecord(records[player]); records[player] = nil end
        return
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then
        if records[player] then clearRecord(records[player]); records[player] = nil end
        return
    end

    local rec = records[player]
    if not rec or rec.char ~= char then
        if rec then clearRecord(rec) end
        rec = {char = char}
        records[player] = rec
    end

    local root = char:FindFirstChild("HumanoidRootPart")
    local head = char:FindFirstChild("Head") or root

    -- Outline
    if showOutlines then
        if not rec.highlight or not rec.highlight.Parent then
            rec.highlight = Instance.new("Highlight")
            rec.highlight.Name = "SebbiesOutline"
            rec.highlight.Adornee = char
            rec.highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            rec.highlight.FillTransparency = 1
            rec.highlight.OutlineTransparency = 0
            rec.highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
            rec.highlight.Parent = overlays
        end
        rec.highlight.Adornee = char
        rec.highlight.Enabled = true
    else
        if rec.highlight then rec.highlight:Destroy(); rec.highlight = nil end
    end

    -- Name
    if showNames then
        if not rec.nameGui or not rec.nameGui.Parent then
            rec.nameGui = Instance.new("BillboardGui")
            rec.nameGui.Name = "SebbiesName"
            rec.nameGui.AlwaysOnTop = true
            rec.nameGui.Size = UDim2.new(0, 200, 0, 30)
            rec.nameGui.StudsOffset = Vector3.new(0, 2.8, 0)
            rec.nameGui.Adornee = head
            rec.nameGui.Parent = overlays
            local tl = Instance.new("TextLabel")
            tl.Size = UDim2.new(1, 0, 1, 0)
            tl.BackgroundTransparency = 1
            tl.Text = player.DisplayName .. (player.DisplayName ~= player.Name and " (@" .. player.Name .. ")" or "")
            tl.TextColor3 = Color3.fromRGB(255, 255, 255)
            tl.TextStrokeTransparency = 0.3
            tl.TextSize = 14
            tl.Font = Enum.Font.GothamBold
            tl.Parent = rec.nameGui
            rec.nameLabel = tl
        end
        rec.nameGui.Adornee = head
        rec.nameGui.Enabled = true
    else
        if rec.nameGui then rec.nameGui:Destroy(); rec.nameGui = nil end
    end

    -- Visible hitbox (only when expansion on, for murderer/sheriff-like)
    if expansionEnabled and root then
        if not rec.hitbox or not rec.hitbox.Parent then
            rec.hitbox = Instance.new("Part")
            rec.hitbox.Name = "SebbiesHitbox"
            rec.hitbox.Anchored = true
            rec.hitbox.CanCollide = false
            rec.hitbox.CanQuery = false
            rec.hitbox.CanTouch = false
            rec.hitbox.Massless = true
            rec.hitbox.CastShadow = false
            rec.hitbox.Material = Enum.Material.Neon
            rec.hitbox.Color = Color3.fromRGB(80, 170, 255)
            rec.hitbox.Transparency = hitboxTrans
            rec.hitbox.Size = Vector3.new(headSize, headSize, headSize)
            rec.hitbox.Parent = overlays
            if not rec.conn then
                rec.conn = RunService.Heartbeat:Connect(function()
                    if rec.hitbox and rec.hitbox.Parent and root and root.Parent then
                        rec.hitbox.CFrame = root.CFrame
                    end
                end)
            end
        end
        rec.hitbox.Size = Vector3.new(headSize, headSize, headSize)
        rec.hitbox.Transparency = hitboxTrans
        rec.hitbox.CFrame = root.CFrame
    else
        if rec.hitbox then rec.hitbox:Destroy(); rec.hitbox = nil end
        if rec.conn then rec.conn:Disconnect(); rec.conn = nil end
    end
end

-- Main loop (throttled)
local lastSync = 0
RunService.Heartbeat:Connect(function()
    if os.clock() - lastSync < 0.25 then return end
    lastSync = os.clock()
    for _, p in ipairs(Players:GetPlayers()) do
        pcall(syncPlayer, p)
    end
    -- Cleanup gone players
    for p, rec in pairs(records) do
        if not p.Parent or p.Character ~= rec.char then
            clearRecord(rec)
            records[p] = nil
        end
    end
end)

-- Simple autofarm
local farmTarget = nil
local farmConn = nil
local function stopFarm()
    farmEnabled = false
    if farmConn then farmConn:Disconnect(); farmConn = nil end
    farmTarget = nil
    local char = me.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then hum.PlatformStand = false end
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = true end
        end
    end
end

local function findNearestCoin(root)
    local best, dist
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Transparency < 0.9 and obj.Name:lower():find("coin") then
            local d = (obj.Position - root.Position).Magnitude
            if not dist or d < dist then best, dist = obj, d end
        end
    end
    return best
end

local function startFarm()
    if farmConn then return end
    farmConn = RunService.Heartbeat:Connect(function(dt)
        if not farmEnabled then return end
        local char = me.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health <= 0 then return end

        if not farmTarget or not farmTarget.Parent or farmTarget.Transparency >= 0.95 then
            farmTarget = findNearestCoin(root)
            if not farmTarget then return end
        end

        local goal = farmTarget.Position + Vector3.new(0, 1, 0)
        local delta = goal - root.Position
        local dist = delta.Magnitude
        if dist < 3 then
            farmTarget = nil
            return
        end

        local move = delta.Unit * math.min(farmSpeed, dist * 4)
        root.AssemblyLinearVelocity = move
        root.AssemblyAngularVelocity = Vector3.zero
        hum.PlatformStand = true
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    end)
end

-- Buttons
makeToggle(56, "Player Outlines", function(on)
    showOutlines = on
end)

makeToggle(108, "Player Names", function(on)
    showNames = on
end)

makeToggle(160, "Hitbox Expansion", function(on)
    expansionEnabled = on
end)

makeToggle(212, "Autofarm Coins", function(on)
    farmEnabled = on
    if on then startFarm() else stopFarm() end
end)

-- Size slider simple
local sizeLabel = Instance.new("TextLabel")
sizeLabel.Size = UDim2.new(1, -24, 0, 24)
sizeLabel.Position = UDim2.new(0, 12, 0, 268)
sizeLabel.BackgroundTransparency = 1
sizeLabel.Text = "Hitbox Size: " .. headSize
sizeLabel.TextColor3 = Color3.fromRGB(200, 200, 220)
sizeLabel.TextSize = 13
sizeLabel.Font = Enum.Font.Gotham
sizeLabel.TextXAlignment = Enum.TextXAlignment.Left
sizeLabel.Parent = panel

local sizeDown = Instance.new("TextButton")
sizeDown.Size = UDim2.new(0, 36, 0, 28)
sizeDown.Position = UDim2.new(0, 12, 0, 296)
sizeDown.BackgroundColor3 = Color3.fromRGB(50, 48, 70)
sizeDown.Text = "-"
sizeDown.TextColor3 = Color3.fromRGB(230, 230, 240)
sizeDown.TextSize = 18
sizeDown.Font = Enum.Font.GothamBold
sizeDown.Parent = panel
Instance.new("UICorner", sizeDown).CornerRadius = UDim.new(0, 6)
sizeDown.MouseButton1Click:Connect(function()
    headSize = math.clamp(headSize - 1, 5, 25)
    sizeLabel.Text = "Hitbox Size: " .. headSize
end)

local sizeUp = Instance.new("TextButton")
sizeUp.Size = UDim2.new(0, 36, 0, 28)
sizeUp.Position = UDim2.new(0, 56, 0, 296)
sizeUp.BackgroundColor3 = Color3.fromRGB(50, 48, 70)
sizeUp.Text = "+"
sizeUp.TextColor3 = Color3.fromRGB(230, 230, 240)
sizeUp.TextSize = 18
sizeUp.Font = Enum.Font.GothamBold
sizeUp.Parent = panel
Instance.new("UICorner", sizeUp).CornerRadius = UDim.new(0, 6)
sizeUp.MouseButton1Click:Connect(function()
    headSize = math.clamp(headSize + 1, 5, 25)
    sizeLabel.Text = "Hitbox Size: " .. headSize
end)

close.MouseButton1Click:Connect(function()
    stopFarm()
    for _, rec in pairs(records) do clearRecord(rec) end
    gui:Destroy()
    overlays:Destroy()
end)

print("[Sebbies Clean] Loaded. Outlines, names, hitbox, and autofarm ready.")
