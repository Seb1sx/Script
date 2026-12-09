-- Sebbies Full - Real hitboxes + through-wall outlines + under-map autofarm
-- Ctrl toggles UI. Murderer=red, Sheriff=blue. Hitbox outline replaces character outline.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local me = Players.LocalPlayer

-- Cleanup previous
pcall(function()
    local g = me.PlayerGui:FindFirstChild("SebbiesFull")
    if g then g:Destroy() end
    local o = workspace:FindFirstChild("SebbiesOverlays")
    if o then o:Destroy() end
end)

-- ===== State =====
local showOutlines = false
local showNames = false
local expansionEnabled = false
local farmEnabled = false
local flyEnabled = false
local headSize = 10
local hitboxTrans = 0.55
local farmSpeed = 28

local RED = Color3.fromRGB(255, 60, 60)
local BLUE = Color3.fromRGB(60, 140, 255)
local WHITE = Color3.fromRGB(255, 255, 255)

-- ===== UI =====
local gui = Instance.new("ScreenGui")
gui.Name = "SebbiesFull"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = me:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 400, 0, 400)
panel.Position = UDim2.new(0.5, -200, 0.5, -200)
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
title.Size = UDim2.new(1, -50, 0, 30)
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
    row.Size = UDim2.new(1, -28, 0, 40)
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
    btn.Size = UDim2.new(0, 60, 0, 26)
    btn.Position = UDim2.new(1, -72, 0.5, -13)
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

-- Ctrl toggle UI
UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then
        panel.Visible = not panel.Visible
    end
end)

-- ===== Role detection =====
local function getRole(player)
    if not player or not player.Character then return nil end
    local function check(container)
        if not container then return nil end
        for _, tool in ipairs(container:GetChildren()) do
            if tool:IsA("Tool") then
                local n = tool.Name:lower():gsub("[%s_%-]+", "")
                if n:find("knife") or n == "murderknife" then return "murderer" end
                if n:find("gun") or n:find("revolver") or n:find("sheriff") then return "sheriff" end
            end
        end
    end
    return check(player.Character) or check(player:FindFirstChildOfClass("Backpack"))
end

local function roleColor(player)
    local role = getRole(player)
    if role == "murderer" then return RED end
    if role == "sheriff" then return BLUE end
    return WHITE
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
    if rec.hitboxHL then rec.hitboxHL:Destroy() end
    if rec.hitboxBox then rec.hitboxBox:Destroy() end
    if rec.conn then rec.conn:Disconnect() end
end

local function clearCharacterOutlines()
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
    local color = roleColor(player)
    local role = getRole(player)
    local isTarget = role == "murderer" or role == "sheriff"

    -- Character outline ONLY when hitbox is off
    if showOutlines and not expansionEnabled then
        if not rec.highlight or not rec.highlight.Parent then
            rec.highlight = Instance.new("Highlight")
            rec.highlight.Name = "SebbiesOutline"
            rec.highlight.Adornee = char
            rec.highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            rec.highlight.FillTransparency = 1
            rec.highlight.OutlineTransparency = 0
            rec.highlight.OutlineColor = color
            rec.highlight.Parent = overlays
        end
        rec.highlight.Adornee = char
        rec.highlight.OutlineColor = color
        rec.highlight.Enabled = true
    else
        if rec.highlight then rec.highlight:Destroy(); rec.highlight = nil end
    end

    -- Real hitbox + through-wall outline on the box
    if expansionEnabled and isTarget then
        if not rec.hitbox or not rec.hitbox.Parent then
            rec.hitbox = Instance.new("Part")
            rec.hitbox.Name = "SebbiesRealHitbox"
            rec.hitbox.Anchored = true
            rec.hitbox.CanCollide = false
            rec.hitbox.CanQuery = true
            rec.hitbox.CanTouch = true
            rec.hitbox.Massless = true
            rec.hitbox.CastShadow = false
            rec.hitbox.Material = Enum.Material.Neon
            rec.hitbox.Transparency = hitboxTrans
            rec.hitbox.Size = Vector3.new(headSize, headSize, headSize)
            rec.hitbox.Parent = overlays

            -- White outline that shows through walls (Highlight + SelectionBox)
            rec.hitboxHL = Instance.new("Highlight")
            rec.hitboxHL.Name = "SebbiesHitboxOutline"
            rec.hitboxHL.Adornee = rec.hitbox
            rec.hitboxHL.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            rec.hitboxHL.FillTransparency = 1
            rec.hitboxHL.OutlineTransparency = 0
            rec.hitboxHL.OutlineColor = WHITE
            rec.hitboxHL.Parent = overlays

            rec.hitboxBox = Instance.new("SelectionBox")
            rec.hitboxBox.Name = "SebbiesHitboxEdges"
            rec.hitboxBox.Adornee = rec.hitbox
            rec.hitboxBox.Color3 = WHITE
            rec.hitboxBox.LineThickness = 0.08
            rec.hitboxBox.Transparency = 0
            rec.hitboxBox.SurfaceTransparency = 1
            rec.hitboxBox.Parent = overlays

            rec.conn = RunService.Heartbeat:Connect(function()
                if rec.hitbox and rec.hitbox.Parent and root and root.Parent then
                    rec.hitbox.CFrame = root.CFrame
                end
            end)
        end
        rec.hitbox.Size = Vector3.new(headSize, headSize, headSize)
        rec.hitbox.Transparency = hitboxTrans
        rec.hitbox.Color = color
        if rec.hitboxHL then rec.hitboxHL.OutlineColor = WHITE end
    else
        if rec.hitbox then rec.hitbox:Destroy(); rec.hitbox = nil end
        if rec.hitboxHL then rec.hitboxHL:Destroy(); rec.hitboxHL = nil end
        if rec.hitboxBox then rec.hitboxBox:Destroy(); rec.hitboxBox = nil end
        if rec.conn then rec.conn:Disconnect(); rec.conn = nil end
    end

    -- Names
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
            tl.TextColor3 = color
            tl.TextStrokeTransparency = 0.25
            tl.TextSize = 13
            tl.Font = Enum.Font.GothamBold
            tl.Parent = rec.nameGui
            rec.nameLabel = tl
        end
        rec.nameGui.Adornee = head
        rec.nameGui.Enabled = true
        if rec.nameLabel then rec.nameLabel.TextColor3 = color end
    else
        if rec.nameGui then rec.nameGui:Destroy(); rec.nameGui = nil end
    end
end

local lastSync = 0
RunService.Heartbeat:Connect(function()
    if os.clock() - lastSync < 0.18 then return end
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

-- ===== Autofarm (laying under map) =====
local farmTarget = nil
local farmConn = nil
local originalCanCollide = {}
local floorBaseY = nil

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

local function inLobby()
    local gui = me:FindFirstChildOfClass("PlayerGui")
    if not gui then return true end
    for _, label in ipairs(gui:GetDescendants()) do
        if label:IsA("TextLabel") and label.Visible and label.TextTransparency < 0.9 then
            local t = label.Text:lower():gsub("<[^>]*>", "")
            if t:find("waiting") or t:find("intermission") or t:find("lobby")
                or t:find("round over") or t:find("vote for") or t:find("loading map")
                or t:find("next round") then
                return true
            end
        end
    end
    return false
end

local function canFarm()
    local char = me.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    if inLobby() then return false end
    return true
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

-- Estimate floor height. Floor 1 ~ base, Floor 2 ~ base+12 or so
local function getFloorInfo(coinY)
    if not floorBaseY then
        local char = me.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        floorBaseY = root and root.Position.Y or 5
    end
    local floor1Y = floorBaseY
    local floor2Y = floorBaseY + 12
    -- Classify coin
    if coinY > floorBaseY + 6 then
        return 2, floor2Y
    else
        return 1, floor1Y
    end
end

local function startFarm()
    if farmConn then return end
    farmConn = RunService.Heartbeat:Connect(function(dt)
        if not farmEnabled then return end
        if not canFarm() then
            -- In lobby or dead: stay put, don't move
            local char = me.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then hum.PlatformStand = false end
            farmTarget = nil
            return
        end
        local char = me.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health <= 0 then return end

        if not farmTarget or not farmTarget.Parent or farmTarget.Transparency >= 0.9 then
            farmTarget = findCoin(root)
            if not farmTarget then return end
        end

        local coin = farmTarget
        local floorNum, floorY = getFloorInfo(coin.Position.Y)
        local hideY
        if floorNum == 1 then
            hideY = floorY - 25 -- deep under floor 1
        else
            hideY = floorY - 18 -- under floor 2 / on roof of floor 1, still low
        end

        local goalX, goalZ = coin.Position.X, coin.Position.Z
        local currentY = root.Position.Y
        local distXZ = Vector2.new(root.Position.X - goalX, root.Position.Z - goalZ).Magnitude

        -- Laying orientation (face down-ish)
        local layCFrame = CFrame.new(root.Position) * CFrame.Angles(math.rad(90), 0, 0)

        local targetY = hideY
        -- Only rise in the last ~1.5 studs to touch the coin
        if distXZ < 1.5 then
            targetY = coin.Position.Y - 0.3
        end

        local yDiff = targetY - currentY
        local moveY = math.clamp(yDiff * 6, -farmSpeed, farmSpeed)
        local moveXZ = Vector3.new(goalX - root.Position.X, 0, goalZ - root.Position.Z)
        local xzSpeed = math.min(farmSpeed, moveXZ.Magnitude * 4)
        if moveXZ.Magnitude > 0.1 then
            moveXZ = moveXZ.Unit * xzSpeed
        else
            moveXZ = Vector3.zero
        end

        root.AssemblyLinearVelocity = Vector3.new(moveXZ.X, moveY, moveXZ.Z)
        root.AssemblyAngularVelocity = Vector3.zero
        hum.PlatformStand = true
        hum.AutoRotate = false

        -- Keep laying
        root.CFrame = CFrame.new(root.Position) * CFrame.Angles(math.rad(85), 0, 0)

        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and originalCanCollide[part] == nil then
                originalCanCollide[part] = part.CanCollide
            end
            if part:IsA("BasePart") then part.CanCollide = false end
        end

        -- Collected
        if distXZ < 2 and math.abs(currentY - (coin.Position.Y - 0.5)) < 2 then
            farmTarget = nil
        end
    end)
end

-- ===== Fly =====
local flyConn = nil
local flyKeys = {W=false, A=false, S=false, D=false, Space=false, Q=false}

local function stopFly()
    flyEnabled = false
    if flyConn then flyConn:Disconnect(); flyConn = nil end
    restoreCharacter()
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

        if move.Magnitude > 0.05 then move = move.Unit * 40 else move = Vector3.zero end

        root.AssemblyLinearVelocity = move
        root.AssemblyAngularVelocity = Vector3.zero
        hum.PlatformStand = true
        hum.AutoRotate = false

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
makeRow(50, "Player Outlines", function(on)
    showOutlines = on
    if not on then clearCharacterOutlines() end
end)

makeRow(98, "Player Names", function(on)
    showNames = on
end)

makeRow(146, "Real Hitboxes", function(on)
    expansionEnabled = on
    if on then clearCharacterOutlines() end
end)

makeRow(194, "Autofarm (under map)", function(on)
    farmEnabled = on
    if on then startFarm() else stopFarm() end
end)

makeRow(242, "Fly (WASD + Space/Q)", function(on)
    flyEnabled = on
    if on then startFly() else stopFly() end
end)

local sizeLbl = Instance.new("TextLabel")
sizeLbl.Size = UDim2.new(1, -28, 0, 20)
sizeLbl.Position = UDim2.new(0, 14, 0, 300)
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
    b.Position = UDim2.new(0, x, 0, 326)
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

print("[Sebbies] Full version loaded. Ctrl toggles UI. Hitboxes are real + through-wall outline.")
