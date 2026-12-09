-- Sebbies Working - Clean rewrite
-- Fixes: double-click, outlines stuck on, fly camera lock, dead autofarm

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local me = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- ===== State =====
local showOutlines = false
local showNames = false
local expansionEnabled = false
local farmEnabled = false
local flyEnabled = false
local farmSpeed = 25
local flySpeed = 40
local headSize = 10
local hitboxTrans = 0.45

-- ===== Cleanup old stuff =====
pcall(function()
    local old = me.PlayerGui:FindFirstChild("SebbiesClean")
    if old then old:Destroy() end
    local old2 = me.PlayerGui:FindFirstChild("SebbiesWorking")
    if old2 then old2:Destroy() end
    local ov = workspace:FindFirstChild("SebbiesOverlays")
    if ov then ov:Destroy() end
end)

-- ===== UI =====
local gui = Instance.new("ScreenGui")
gui.Name = "SebbiesWorking"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = me:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 400, 0, 420)
panel.Position = UDim2.new(0.5, -200, 0.5, -210)
panel.BackgroundColor3 = Color3.fromRGB(18, 17, 25)
panel.BorderSizePixel = 0
panel.Active = true
panel.Draggable = true
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(90, 75, 140)
stroke.Transparency = 0.35
stroke.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -50, 0, 32)
title.Position = UDim2.new(0, 14, 0, 10)
title.BackgroundTransparency = 1
title.Text = "SEBBIES"
title.TextColor3 = Color3.fromRGB(245, 245, 255)
title.TextSize = 20
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local close = Instance.new("TextButton")
close.Size = UDim2.new(0, 28, 0, 28)
close.Position = UDim2.new(1, -40, 0, 12)
close.BackgroundColor3 = Color3.fromRGB(40, 38, 55)
close.Text = "X"
close.TextColor3 = Color3.fromRGB(220, 220, 230)
close.TextSize = 15
close.Font = Enum.Font.GothamBold
close.Parent = panel
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 6)

local function makeRow(y, labelText, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -28, 0, 42)
    row.Position = UDim2.new(0, 14, 0, y)
    row.BackgroundColor3 = Color3.fromRGB(32, 30, 42)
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
    btn.Size = UDim2.new(0, 62, 0, 26)
    btn.Position = UDim2.new(1, -74, 0.5, -13)
    btn.BackgroundColor3 = Color3.fromRGB(48, 46, 64)
    btn.Text = "OFF"
    btn.TextColor3 = Color3.fromRGB(230, 230, 240)
    btn.TextSize = 12
    btn.Font = Enum.Font.GothamBold
    btn.Parent = row
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    local on = false
    btn.MouseButton1Click:Connect(function()
        on = not on
        btn.Text = on and "ON" or "OFF"
        btn.BackgroundColor3 = on and Color3.fromRGB(115, 85, 195) or Color3.fromRGB(48, 46, 64)
        callback(on)
    end)
    return btn
end

-- ===== Overlays =====
local overlays = Instance.new("Folder")
overlays.Name = "SebbiesOverlays"
overlays.Parent = workspace

local records = {}

local function destroyRecord(rec)
    if rec.highlight then rec.highlight:Destroy() end
    if rec.nameGui then rec.nameGui:Destroy() end
    if rec.hitbox then rec.hitbox:Destroy() end
    if rec.conn then rec.conn:Disconnect() end
end

local function clearAllOutlines()
    for _, rec in pairs(records) do
        if rec.highlight then rec.highlight:Destroy(); rec.highlight = nil end
    end
end

local function syncOne(player)
    if player == me then return end
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not root or not hum or hum.Health <= 0 then
        if records[player] then destroyRecord(records[player]); records[player] = nil end
        return
    end

    local rec = records[player]
    if not rec or rec.char ~= char then
        if rec then destroyRecord(rec) end
        rec = {char = char}
        records[player] = rec
    end

    local head = char:FindFirstChild("Head") or root

    -- Outline (only when enabled)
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
        if rec.highlight then
            rec.highlight:Destroy()
            rec.highlight = nil
        end
    end

    -- Name
    if showNames then
        if not rec.nameGui or not rec.nameGui.Parent then
            rec.nameGui = Instance.new("BillboardGui")
            rec.nameGui.AlwaysOnTop = true
            rec.nameGui.Size = UDim2.new(0, 180, 0, 28)
            rec.nameGui.StudsOffset = Vector3.new(0, 2.6, 0)
            rec.nameGui.Adornee = head
            rec.nameGui.Parent = overlays
            local tl = Instance.new("TextLabel")
            tl.Size = UDim2.new(1, 0, 1, 0)
            tl.BackgroundTransparency = 1
            tl.Text = player.DisplayName .. (player.DisplayName ~= player.Name and " (@" .. player.Name .. ")" or "")
            tl.TextColor3 = Color3.fromRGB(255, 255, 255)
            tl.TextStrokeTransparency = 0.25
            tl.TextSize = 13
            tl.Font = Enum.Font.GothamBold
            tl.Parent = rec.nameGui
        end
        rec.nameGui.Adornee = head
        rec.nameGui.Enabled = true
    else
        if rec.nameGui then rec.nameGui:Destroy(); rec.nameGui = nil end
    end

    -- Visible hitbox
    if expansionEnabled then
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
            rec.hitbox.Color = Color3.fromRGB(70, 160, 255)
            rec.hitbox.Transparency = hitboxTrans
            rec.hitbox.Size = Vector3.new(headSize, headSize, headSize)
            rec.hitbox.Parent = overlays
            rec.conn = RunService.Heartbeat:Connect(function()
                if rec.hitbox and rec.hitbox.Parent and root and root.Parent then
                    rec.hitbox.CFrame = root.CFrame
                end
            end)
        end
        rec.hitbox.Size = Vector3.new(headSize, headSize, headSize)
        rec.hitbox.Transparency = hitboxTrans
    else
        if rec.hitbox then rec.hitbox:Destroy(); rec.hitbox = nil end
        if rec.conn then rec.conn:Disconnect(); rec.conn = nil end
    end
end

-- Throttled sync
local lastSync = 0
RunService.Heartbeat:Connect(function()
    if os.clock() - lastSync < 0.2 then return end
    lastSync = os.clock()
    for _, p in ipairs(Players:GetPlayers()) do
        pcall(syncOne, p)
    end
    for p, rec in pairs(records) do
        if not p.Parent or (p.Character and p.Character ~= rec.char) then
            destroyRecord(rec)
            records[p] = nil
        end
    end
end)

-- ===== Autofarm =====
local farmTarget = nil
local farmConn = nil
local originalCanCollide = {}

local function restoreCharacter()
    local char = me.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.PlatformStand = false
        hum.AutoRotate = true
        hum.Sit = false
    end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = originalCanCollide[part] ~= false
        end
    end
    originalCanCollide = {}
end

local function stopFarm()
    farmEnabled = false
    if farmConn then farmConn:Disconnect(); farmConn = nil end
    farmTarget = nil
    restoreCharacter()
end

local function findCoin(root)
    local best, bestDist
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Transparency < 0.85 then
            local n = obj.Name:lower()
            if n:find("coin") or n:find("token") or n:find("cash") then
                local d = (obj.Position - root.Position).Magnitude
                if not bestDist or d < bestDist then
                    best, bestDist = obj, d
                end
            end
        end
    end
    return best
end

local function startFarm()
    if farmConn then return end
    farmConn = RunService.Heartbeat:Connect(function()
        if not farmEnabled then return end
        local char = me.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health <= 0 then return end

        if not farmTarget or not farmTarget.Parent or farmTarget.Transparency >= 0.9 then
            farmTarget = findCoin(root)
            if not farmTarget then return end
        end

        local goal = farmTarget.Position + Vector3.new(0, 1.2, 0)
        local delta = goal - root.Position
        local dist = delta.Magnitude
        if dist < 2.5 then
            farmTarget = nil
            return
        end

        local spd = math.min(farmSpeed, dist * 5)
        root.AssemblyLinearVelocity = delta.Unit * spd
        root.AssemblyAngularVelocity = Vector3.zero
        hum.PlatformStand = true

        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and originalCanCollide[part] == nil then
                originalCanCollide[part] = part.CanCollide
            end
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    end)
end

-- ===== Fly =====
local flyConn = nil
local flyKeys = {W = false, A = false, S = false, D = false, Space = false, Q = false}

local function stopFly()
    flyEnabled = false
    if flyConn then flyConn:Disconnect(); flyConn = nil end
    restoreCharacter()
    -- Restore camera
    if camera then
        camera.CameraType = Enum.CameraType.Custom
    end
end

local function startFly()
    if flyConn then return end
    flyConn = RunService.Heartbeat:Connect(function()
        if not flyEnabled then return end
        local char = me.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not root or not hum then return end

        local cam = workspace.CurrentCamera
        if not cam then return end

        local look = cam.CFrame.LookVector
        local right = cam.CFrame.RightVector
        local move = Vector3.zero
        if flyKeys.W then move = move + look end
        if flyKeys.S then move = move - look end
        if flyKeys.A then move = move - right end
        if flyKeys.D then move = move + right end
        if flyKeys.Space then move = move + Vector3.new(0, 1, 0) end
        if flyKeys.Q then move = move + Vector3.new(0, -1, 0) end

        if move.Magnitude > 0.05 then
            move = move.Unit * flySpeed
        else
            move = Vector3.zero
        end

        root.AssemblyLinearVelocity = move
        root.AssemblyAngularVelocity = Vector3.zero
        hum.PlatformStand = true
        hum.AutoRotate = false

        -- Face camera only while moving
        if move.Magnitude > 0.1 then
            local flat = Vector3.new(look.X, 0, look.Z)
            if flat.Magnitude > 0.1 then
                root.CFrame = CFrame.lookAt(root.Position, root.Position + flat)
            end
        end

        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    end)
end

UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == Enum.KeyCode.W then flyKeys.W = true end
    if input.KeyCode == Enum.KeyCode.A then flyKeys.A = true end
    if input.KeyCode == Enum.KeyCode.S then flyKeys.S = true end
    if input.KeyCode == Enum.KeyCode.D then flyKeys.D = true end
    if input.KeyCode == Enum.KeyCode.Space then flyKeys.Space = true end
    if input.KeyCode == Enum.KeyCode.Q then flyKeys.Q = true end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.W then flyKeys.W = false end
    if input.KeyCode == Enum.KeyCode.A then flyKeys.A = false end
    if input.KeyCode == Enum.KeyCode.S then flyKeys.S = false end
    if input.KeyCode == Enum.KeyCode.D then flyKeys.D = false end
    if input.KeyCode == Enum.KeyCode.Space then flyKeys.Space = false end
    if input.KeyCode == Enum.KeyCode.Q then flyKeys.Q = false end
end)

-- ===== Buttons =====
makeRow(52, "Player Outlines", function(on)
    showOutlines = on
    if not on then clearAllOutlines() end
end)

makeRow(102, "Player Names", function(on)
    showNames = on
end)

makeRow(152, "Hitbox Expansion", function(on)
    expansionEnabled = on
end)

makeRow(202, "Autofarm Coins", function(on)
    farmEnabled = on
    if on then startFarm() else stopFarm() end
end)

makeRow(252, "Fly (WASD + Space/Q)", function(on)
    flyEnabled = on
    if on then startFly() else stopFly() end
end)

-- Size controls
local sizeLbl = Instance.new("TextLabel")
sizeLbl.Size = UDim2.new(1, -28, 0, 22)
sizeLbl.Position = UDim2.new(0, 14, 0, 310)
sizeLbl.BackgroundTransparency = 1
sizeLbl.Text = "Hitbox Size: " .. headSize
sizeLbl.TextColor3 = Color3.fromRGB(190, 190, 210)
sizeLbl.TextSize = 13
sizeLbl.Font = Enum.Font.Gotham
sizeLbl.TextXAlignment = Enum.TextXAlignment.Left
sizeLbl.Parent = panel

local function sizeBtn(x, text, delta)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 32, 0, 26)
    b.Position = UDim2.new(0, x, 0, 338)
    b.BackgroundColor3 = Color3.fromRGB(48, 46, 64)
    b.Text = text
    b.TextColor3 = Color3.fromRGB(230, 230, 240)
    b.TextSize = 16
    b.Font = Enum.Font.GothamBold
    b.Parent = panel
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    b.MouseButton1Click:Connect(function()
        headSize = math.clamp(headSize + delta, 5, 25)
        sizeLbl.Text = "Hitbox Size: " .. headSize
    end)
end
sizeBtn(14, "-", -1)
sizeBtn(52, "+", 1)

close.MouseButton1Click:Connect(function()
    stopFarm()
    stopFly()
    for _, rec in pairs(records) do destroyRecord(rec) end
    gui:Destroy()
    overlays:Destroy()
end)

print("[Sebbies] Clean version loaded. All toggles work on first click.")
