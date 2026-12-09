-- Sebbies Full - Real root expansion + through-wall outline + under-map autofarm + auto gun + kill all
-- Ctrl toggles UI. Murderer=red, Sheriff=blue. Kill All equips knife and kills living players while you stand still.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local me = Players.LocalPlayer

pcall(function()
    local g = me.PlayerGui:FindFirstChild("SebbiesFull")
    if g then g:Destroy() end
    local o = workspace:FindFirstChild("SebbiesOverlays")
    if o then o:Destroy() end
end)

-- State
local showOutlines = false
local showNames = false
local expansionEnabled = false
local farmEnabled = false
local flyEnabled = false
local autoGun = false
local headSize = 8
local farmSpeed = 40

local RED = Color3.fromRGB(255, 50, 50)
local BLUE = Color3.fromRGB(50, 130, 255)
local WHITE = Color3.fromRGB(255, 255, 255)

-- UI
local gui = Instance.new("ScreenGui")
gui.Name = "SebbiesFull"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = me:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 400, 0, 480)
panel.Position = UDim2.new(0.5, -200, 0.5, -240)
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

UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then
        panel.Visible = not panel.Visible
    end
end)

-- Role detection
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

local function isMurderer()
    return getRole(me) == "murderer"
end

-- Overlays
local overlays = Instance.new("Folder")
overlays.Name = "SebbiesOverlays"
overlays.Parent = workspace

local records = {}
local originalSizes = {}

local function restoreRoot(root)
    if originalSizes[root] then
        pcall(function() root.Size = originalSizes[root] end)
        originalSizes[root] = nil
    end
end

local function destroyRecord(rec)
    if rec.highlight then rec.highlight:Destroy() end
    if rec.nameGui then rec.nameGui:Destroy() end
    if rec.hitboxHL then rec.hitboxHL:Destroy() end
    if rec.visual then rec.visual:Destroy() end
    if rec.root then restoreRoot(rec.root) end
    if rec.conn then rec.conn:Disconnect() end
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
        rec = {char = char, root = root}
        records[player] = rec
    end

    local head = char:FindFirstChild("Head") or root
    local color = roleColor(player)
    local role = getRole(player)
    local isTarget = role == "murderer" or role == "sheriff"

    -- Character outline for everyone except targets when hitboxes on
    local shouldCharOutline = showOutlines and not (expansionEnabled and isTarget)
    if shouldCharOutline then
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

    -- Real hitbox: expand actual root so game hits register
    if expansionEnabled and isTarget then
        if not originalSizes[root] then
            originalSizes[root] = root.Size
        end
        local newSize = Vector3.new(headSize, headSize, headSize)
        if (root.Size - newSize).Magnitude > 0.1 then
            pcall(function() root.Size = newSize end)
        end

        -- Visual box with white AlwaysOnTop outline (same style as character outlines)
        if not rec.visual or not rec.visual.Parent then
            rec.visual = Instance.new("Part")
            rec.visual.Name = "SebbiesVisualBox"
            rec.visual.Anchored = true
            rec.visual.CanCollide = false
            rec.visual.CanQuery = false
            rec.visual.CanTouch = false
            rec.visual.Massless = true
            rec.visual.CastShadow = false
            rec.visual.Material = Enum.Material.Neon
            rec.visual.Transparency = 0.55
            rec.visual.Color = color
            rec.visual.Size = newSize
            rec.visual.Parent = overlays

            rec.hitboxHL = Instance.new("Highlight")
            rec.hitboxHL.Name = "SebbiesHitboxOutline"
            rec.hitboxHL.Adornee = rec.visual
            rec.hitboxHL.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            rec.hitboxHL.FillTransparency = 0.8
            rec.hitboxHL.OutlineTransparency = 0
            rec.hitboxHL.OutlineColor = WHITE
            rec.hitboxHL.FillColor = WHITE
            rec.hitboxHL.Parent = overlays

            rec.conn = RunService.Heartbeat:Connect(function()
                if rec.visual and rec.visual.Parent and root and root.Parent then
                    rec.visual.CFrame = root.CFrame
                    rec.visual.Size = Vector3.new(headSize, headSize, headSize)
                end
            end)
        end
        rec.visual.Color = color
        if rec.hitboxHL then
            rec.hitboxHL.Adornee = rec.visual
            rec.hitboxHL.OutlineColor = WHITE
            rec.hitboxHL.Enabled = true
        end
    else
        restoreRoot(root)
        if rec.visual then rec.visual:Destroy(); rec.visual = nil end
        if rec.hitboxHL then rec.hitboxHL:Destroy(); rec.hitboxHL = nil end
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
    if os.clock() - lastSync < 0.15 then return end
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

-- Autofarm
local farmTarget = nil
local farmConn = nil
local originalCanCollide = {}

local function inLobby()
    local pg = me:FindFirstChildOfClass("PlayerGui")
    if not pg then return true end
    for _, label in ipairs(pg:GetDescendants()) do
        if label:IsA("TextLabel") and label.Visible and label.TextTransparency < 0.9 then
            local t = label.Text:lower():gsub("<[^>]*>", "")
            if t:find("waiting") or t:find("intermission") or t:find("lobby")
                or t:find("round over") or t:find("vote for") or t:find("loading map") then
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

local cachedContainer = nil
local nextContainerSearch = 0
local function coinContainer()
    if cachedContainer and cachedContainer:IsDescendantOf(workspace) then return cachedContainer end
    if os.clock() < nextContainerSearch then return nil end
    nextContainerSearch = os.clock() + 1
    for _, name in ipairs({"CoinContainer", "CoinContainer_Server", "CoinContainerClient", "CoinContainer_Client"}) do
        local c = workspace:FindFirstChild(name, true)
        if c then cachedContainer = c; return c end
    end
    return nil
end

local function findCoin(root)
    local container = coinContainer()
    local scopes = {}
    if container then scopes[1] = container end
    scopes[#scopes+1] = workspace
    local best, bestDist
    for _, scope in ipairs(scopes) do
        for _, obj in ipairs(scope:GetDescendants()) do
            if obj:IsA("BasePart") and obj.Transparency < 0.99 then
                local n = obj.Name:lower()
                local pn = obj.Parent and obj.Parent.Name:lower() or ""
                if n:find("coin") or n == "token" or n:find("cash") or n:find("money") or n:find("xp") or pn:find("coin") then
                    local d = (obj.Position - root.Position).Magnitude
                    if not bestDist or d < bestDist then
                        best, bestDist = obj, d
                    end
                end
            end
        end
        if best then break end
    end
    return best
end

local function startFarm()
    if farmConn then return end
    farmConn = RunService.Heartbeat:Connect(function()
        if not farmEnabled then return end
        if not canFarm() then
            farmTarget = nil
            return
        end
        local char = me.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health <= 0 then return end

        if not farmTarget or not farmTarget.Parent or farmTarget.Transparency >= 0.95 then
            farmTarget = findCoin(root)
            if not farmTarget then return end
        end

        local coin = farmTarget
        local hideY = math.min(coin.Position.Y, root.Position.Y) - 50
        local distXZ = Vector2.new(root.Position.X - coin.Position.X, root.Position.Z - coin.Position.Z).Magnitude
        local targetY = hideY
        if distXZ < 2 then
            targetY = coin.Position.Y - 0.4
        end

        local step = farmSpeed * 0.04
        local nx = root.Position.X + math.clamp(coin.Position.X - root.Position.X, -step, step)
        local nz = root.Position.Z + math.clamp(coin.Position.Z - root.Position.Z, -step, step)
        local ny = root.Position.Y + math.clamp(targetY - root.Position.Y, -25, 25) * 0.35

        root.CFrame = CFrame.new(nx, ny, nz) * CFrame.Angles(math.rad(90), 0, 0)
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        hum.PlatformStand = true
        hum.AutoRotate = false

        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and originalCanCollide[part] == nil then
                originalCanCollide[part] = part.CanCollide
            end
            if part:IsA("BasePart") then part.CanCollide = false end
        end

        if distXZ < 1.8 and math.abs(root.Position.Y - (coin.Position.Y - 0.4)) < 2.5 then
            farmTarget = nil
        end
    end)
end

-- Auto grab gun (throttled)
local gunConn = nil
local lastGunCheck = 0
local function stopAutoGun()
    autoGun = false
    if gunConn then gunConn:Disconnect(); gunConn = nil end
end

local function startAutoGun()
    if gunConn then return end
    gunConn = RunService.Heartbeat:Connect(function()
        if not autoGun then return end
        if os.clock() - lastGunCheck < 0.5 then return end
        lastGunCheck = os.clock()
        local char = me.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local hasGun = false
        for _, t in ipairs(char:GetChildren()) do
            if t:IsA("Tool") and (t.Name:lower():find("gun") or t.Name:lower():find("revolver")) then hasGun = true end
        end
        if not hasGun then
            for _, t in ipairs(me.Backpack:GetChildren()) do
                if t:IsA("Tool") and (t.Name:lower():find("gun") or t.Name:lower():find("revolver")) then hasGun = true end
            end
        end
        if hasGun then return end

        local closest, closestDist
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("Tool") and (obj.Name:lower():find("gun") or obj.Name:lower():find("revolver")) then
                local handle = obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart")
                if handle then
                    local d = (handle.Position - root.Position).Magnitude
                    if not closestDist or d < closestDist then
                        closest, closestDist = handle, d
                    end
                end
            end
        end
        if closest then
            pcall(function()
                local old = root.CFrame
                root.CFrame = closest.CFrame
                firetouchinterest(root, closest, 0)
                task.wait(0.05)
                firetouchinterest(root, closest, 1)
                task.wait(0.05)
                root.CFrame = old
            end)
        end
    end)
end

-- Kill All (murderer only, stand still, requip knife, hit once)
local function killAll()
    if not isMurderer() then
        print("[Sebbies] Kill All only works as murderer")
        return
    end
    local char = me.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not char or not root then return end
    local knife = nil
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") and t.Name:lower():find("knife") then
            t.Parent = me.Backpack
            knife = t
        end
    end
    if not knife then
        for _, t in ipairs(me.Backpack:GetChildren()) do
            if t:IsA("Tool") and t.Name:lower():find("knife") then
                knife = t
                break
            end
        end
    end
    if not knife then return end
    knife.Parent = char
    task.wait(0.15)
    local handle = knife:FindFirstChild("Handle")
    if not handle then return end

    local oldCFrame = root.CFrame
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= me and p.Character then
            local pr = p.Character:FindFirstChild("HumanoidRootPart")
            local ph = p.Character:FindFirstChildOfClass("Humanoid")
            if pr and ph and ph.Health > 0 then
                pcall(function()
                    root.CFrame = pr.CFrame
                    firetouchinterest(handle, pr, 0)
                    task.wait(0.03)
                    firetouchinterest(handle, pr, 1)
                    task.wait(0.03)
                end)
            end
        end
    end
    pcall(function() root.CFrame = oldCFrame end)
end

-- Fly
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

-- Buttons
makeRow(50, "Player Outlines", function(on) showOutlines = on end)
makeRow(98, "Player Names", function(on) showNames = on end)
makeRow(146, "Real Hitboxes", function(on) expansionEnabled = on end)
makeRow(194, "Autofarm (under map)", function(on)
    farmEnabled = on
    if on then startFarm() else stopFarm() end
end)
makeRow(242, "Auto Grab Gun", function(on)
    autoGun = on
    if on then startAutoGun() else stopAutoGun() end
end)
makeRow(290, "Fly (WASD + Space/Q)", function(on)
    flyEnabled = on
    if on then startFly() else stopFly() end
end)

-- Kill All button
local killBtn = Instance.new("TextButton")
killBtn.Size = UDim2.new(1, -28, 0, 36)
killBtn.Position = UDim2.new(0, 14, 0, 340)
killBtn.BackgroundColor3 = Color3.fromRGB(180, 40, 40)
killBtn.Text = "KILL ALL (Murderer only)"
killBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
killBtn.TextSize = 14
killBtn.Font = Enum.Font.GothamBold
killBtn.Parent = panel
Instance.new("UICorner", killBtn).CornerRadius = UDim.new(0, 8)
killBtn.MouseButton1Click:Connect(killAll)

local sizeLbl = Instance.new("TextLabel")
sizeLbl.Size = UDim2.new(1, -28, 0, 20)
sizeLbl.Position = UDim2.new(0, 14, 0, 385)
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
    b.Position = UDim2.new(0, x, 0, 410)
    b.BackgroundColor3 = Color3.fromRGB(48, 46, 64)
    b.Text = text
    b.TextColor3 = Color3.fromRGB(230, 230, 240)
    b.TextSize = 16
    b.Font = Enum.Font.GothamBold
    b.Parent = panel
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    b.MouseButton1Click:Connect(function()
        headSize = math.clamp(headSize + delta, 4, 20)
        sizeLbl.Text = "Hitbox Size: " .. headSize
    end)
end
sizeBtn(14, "-", -1)
sizeBtn(52, "+", 1)

close.MouseButton1Click:Connect(function()
    stopFarm()
    stopFly()
    stopAutoGun()
    for _, rec in pairs(records) do destroyRecord(rec) end
    gui:Destroy()
    overlays:Destroy()
end)

print("[Sebbies] Loaded. Kill All requips knife and hits living players while you stand still.")
