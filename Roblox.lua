-- mm2_multitool.lua
-- Destroyer Script — Painel unificado para MM2 (Roblox / Mobile & Desktop)

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local Config = {
    AutofarmEnabled = false,
    EspEnabled = false,
    KillAuraEnabled = false,
    TpGunEnabled = false,
    AvoidMurdererEnabled = false,
    AutoShotEnabled = false,
    AimbotMurderEnabled = false,
    FovCircleEnabled = false,
    EmoteSpamEnabled = false,

    MoveSpeed = 32,
    ArriveDistance = 4.2,
    MaxTargetDistance = 700,
    MurdererSafeRadius = 18,
    AutoShotMaxDistance = 260,
    AutoShotCooldown = 0.04,
    KillAuraRange = 99999,
    KillAuraCooldown = 0.14,

    -- Aimbot Murder & FOV
    FovRadius = 150,
    AimSmoothness = 1.0,
    AimInstantSnap = true,
    AimInstantFireOnLock = true,
    AimLeadTime = 0.14,
    AimJumpBoost = 0.12,
    AimWallCheck = false, -- por padrao sem bloquear por parede instavel; pode ativar se quiser

    -- Emote / Anim Spam
    EmoteSpamInterval = 0.22,
    SelectedEmoteIndex = 1,
    CustomEmoteId = "",

    TouchCooldown = 0.08,
    GunScanInterval = 0.25,
}

local EmotePresets = {
    { name = "Sit / Sentar", id = "rbxassetid://2506281703" },
    { name = "Dance 1", id = "rbxassetid://507771019" },
    { name = "Dance 2", id = "rbxassetid://507776043" },
    { name = "Dance 3", id = "rbxassetid://507777268" },
    { name = "Wave / Acenar", id = "rbxassetid://507770239" },
    { name = "Point / Apontar", id = "rbxassetid://507770453" },
    { name = "Laugh / Rir", id = "rbxassetid://507770818" },
    { name = "Cheer / Torcer", id = "rbxassetid://507770677" },
}

if getgenv then
    local function syncBool(key: string, envName: string)
        if getgenv()[envName] == nil then
            getgenv()[envName] = Config[key]
        else
            Config[key] = (getgenv()[envName] == true)
        end
    end

    syncBool("AutofarmEnabled", "MM2Autofarm")
    syncBool("EspEnabled", "MM2Esp")
    syncBool("KillAuraEnabled", "MM2KillAura")
    syncBool("TpGunEnabled", "MM2TpGun")
    syncBool("AvoidMurdererEnabled", "MM2AvoidMurderer")
    syncBool("AutoShotEnabled", "MM2AutoShot")
    syncBool("AimbotMurderEnabled", "MM2AimbotMurder")
    syncBool("FovCircleEnabled", "MM2FovCircle")
    syncBool("EmoteSpamEnabled", "MM2EmoteSpam")
end

local activeTween: Tween? = nil
local loopStarted = false
local lastGunScan = 0
local lastAutoShotTime = 0
local lastKillAuraTime = 0
local lastEmoteTime = 0
local collectedCoinsCount = 0
local isMinimized = false
local isClosing = false
local activeTab = "Combat"
local lastTargetPosByPlr: { [Player]: { pos: Vector3, t: number } } = {}

local statusLabel: TextLabel? = nil
local speedLabel: TextLabel? = nil
local fovLabel: TextLabel? = nil
local emotePresetLabel: TextLabel? = nil
local emoteIdBox: TextBox? = nil

local toggleControllers: { [string]: { setVisual: (boolean) -> () } } = {}
local fovGui: ScreenGui? = nil
local fovFrame: Frame? = nil
local fovStroke: UIStroke? = nil

local espHighlights: { [Player]: Highlight } = {}
local espConnections: { RBXScriptConnection } = {}
local queuedGunParts: { BasePart } = {}

local activeEmoteTrack: AnimationTrack? = nil
local activeEmoteAnim: Animation? = nil

local function setStatus(msg: string)
    if statusLabel and statusLabel.Parent then
        statusLabel.Text = string.format("Status [%d]: %s", collectedCoinsCount, tostring(msg))
    end
end

local function getUiParent(): Instance
    local okCore, core = pcall(function() return CoreGui end)
    if okCore and core then
        local testOk = pcall(function()
            local f = Instance.new("Folder")
            f.Name = "_DestroyerProbe"
            f.Parent = core
            f:Destroy()
        end)
        if testOk then return core end
    end

    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
    return playerGui or workspace
end

local function syncGlobalsAndButtons()
    for key, ctrl in pairs(toggleControllers) do
        if ctrl and ctrl.setVisual then
            ctrl.setVisual(Config[key] == true)
        end
    end

    if getgenv then
        getgenv().MM2Autofarm = Config.AutofarmEnabled
        getgenv().MM2Esp = Config.EspEnabled
        getgenv().MM2KillAura = Config.KillAuraEnabled
        getgenv().MM2TpGun = Config.TpGunEnabled
        getgenv().MM2AvoidMurderer = Config.AvoidMurdererEnabled
        getgenv().MM2AutoShot = Config.AutoShotEnabled
        getgenv().MM2AimbotMurder = Config.AimbotMurderEnabled
        getgenv().MM2FovCircle = Config.FovCircleEnabled
        getgenv().MM2EmoteSpam = Config.EmoteSpamEnabled
    end
end

local function cancelActiveTween()
    if activeTween then
        pcall(function()
            activeTween:Cancel()
        end)
        activeTween = nil
    end
end

local function isFiniteNumber(n: number): boolean
    return type(n) == "number" and n == n and n > -math.huge and n < math.huge
end

local function isValidPos(pos: Vector3): boolean
    return isFiniteNumber(pos.X) and isFiniteNumber(pos.Y) and isFiniteNumber(pos.Z)
end

local function getCharacterParts(plr: Player?): (Model?, BasePart?, Humanoid?)
    local targetPlr = plr or LocalPlayer
    local char = targetPlr.Character
    if not char or not char.Parent then
        return nil, nil, nil
    end

    local root = char:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") or not root.Parent then
        return nil, nil, nil
    end

    if not isValidPos(root.Position) then
        return nil, nil, nil
    end

    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        return nil, nil, nil
    end

    return char, root, humanoid
end

local function playerHasToolNamed(plr: Player, toolNameLower: string): boolean
    local char = plr.Character
    if char then
        for _, item in ipairs(char:GetChildren()) do
            if item:IsA("Tool") and string.find(string.lower(item.Name), toolNameLower, 1, true) then
                return true
            end
        end
    end

    local backpack = plr:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, item in ipairs(backpack:GetChildren()) do
            if item:IsA("Tool") and string.find(string.lower(item.Name), toolNameLower, 1, true) then
                return true
            end
        end
    end

    return false
end

local function getPlayerRole(plr: Player): string
    if playerHasToolNamed(plr, "knife") then
        return "Murderer"
    end
    if playerHasToolNamed(plr, "gun") or playerHasToolNamed(plr, "revolver") or playerHasToolNamed(plr, "pistol") then
        return "Sheriff"
    end
    return "Innocent"
end

local function getRoleColor(role: string): Color3
    if role == "Murderer" then
        return Color3.fromRGB(235, 64, 78)
    elseif role == "Sheriff" then
        return Color3.fromRGB(64, 156, 255)
    end
    return Color3.fromRGB(72, 214, 132)
end

-- === CIRCULO FOV ===
local function destroyFovCircle()
    if fovGui then
        pcall(function()
            fovGui:Destroy()
        end)
    end
    fovGui = nil
    fovFrame = nil
    fovStroke = nil
end

local function updateFovCircleVisual(locked: boolean?)
    if not Config.FovCircleEnabled then
        destroyFovCircle()
        return
    end

    if not fovGui or not fovGui.Parent or not fovFrame then
        destroyFovCircle()
        local parentTarget = getUiParent()

        local gui = Instance.new("ScreenGui")
        gui.Name = "DestroyerFovOverlay"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 115

        local ring = Instance.new("Frame")
        ring.Name = "FovRing"
        ring.AnchorPoint = Vector2.new(0.5, 0.5)
        ring.Position = UDim2.new(0.5, 0, 0.5, 0)
        ring.BackgroundTransparency = 1
        ring.BorderSizePixel = 0
        ring.Parent = gui

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(1, 0)
        corner.Parent = ring

        local stroke = Instance.new("UIStroke")
        stroke.Thickness = 1.6
        stroke.Transparency = 0.2
        stroke.Color = Color3.fromRGB(168, 120, 255)
        stroke.Parent = ring

        local centerDot = Instance.new("Frame")
        centerDot.Name = "CenterDot"
        centerDot.AnchorPoint = Vector2.new(0.5, 0.5)
        centerDot.Position = UDim2.new(0.5, 0, 0.5, 0)
        centerDot.Size = UDim2.new(0, 4, 0, 4)
        centerDot.BackgroundColor3 = Color3.fromRGB(220, 200, 255)
        centerDot.BorderSizePixel = 0
        centerDot.Parent = ring
        Instance.new("UICorner", centerDot).CornerRadius = UDim.new(1, 0)

        local mounted = pcall(function()
            gui.Parent = parentTarget
        end)
        if not mounted then
            local fallback = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
            if fallback then
                gui.Parent = fallback
            end
        end

        fovGui = gui
        fovFrame = ring
        fovStroke = stroke
    end

    local diameter = math.clamp(Config.FovRadius * 2, 40, 900)
    fovFrame.Size = UDim2.new(0, diameter, 0, diameter)
    if fovStroke then
        fovStroke.Color = locked and Color3.fromRGB(255, 82, 108) or Color3.fromRGB(168, 120, 255)
    end
end

local function setFovCircleEnabled(state: boolean)
    Config.FovCircleEnabled = state
    syncGlobalsAndButtons()
    updateFovCircleVisual(false)
end

-- === EMOTE / ANIMATION SPAM ===
local function normalizeAssetId(raw: string): string
    local trimmed = string.gsub(tostring(raw or ""), "^%s*(.-)%s*$", "%1")
    if trimmed == "" then
        return ""
    end
    if string.match(trimmed, "^%d+$") then
        return "rbxassetid://" .. trimmed
    end
    if string.find(trimmed, "rbxassetid://", 1, true) then
        return trimmed
    end
    local digits = string.match(trimmed, "(%d+)")
    if digits then
        return "rbxassetid://" .. digits
    end
    return ""
end

local function getActiveEmoteAssetId(): (string, string)
    local custom = normalizeAssetId(Config.CustomEmoteId)
    if custom ~= "" then
        return custom, "ID Custom (" .. custom .. ")"
    end
    local preset = EmotePresets[Config.SelectedEmoteIndex] or EmotePresets[1]
    return preset.id, preset.name
end

local function stopEmoteTrack()
    if activeEmoteTrack then
        pcall(function()
            activeEmoteTrack:Stop(0.05)
            activeEmoteTrack:Destroy()
        end)
        activeEmoteTrack = nil
    end
    if activeEmoteAnim then
        pcall(function()
            activeEmoteAnim:Destroy()
        end)
        activeEmoteAnim = nil
    end
end

local function pulseEmoteOnce()
    local _, _, hum = getCharacterParts(LocalPlayer)
    if not hum then
        return
    end

    local assetId = getActiveEmoteAssetId()
    if assetId == "" then
        return
    end

    stopEmoteTrack()

    local animator = hum:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = hum
    end

    local anim = Instance.new("Animation")
    anim.AnimationId = assetId

    local ok, track = pcall(function()
        return animator:LoadAnimation(anim)
    end)

    if ok and track then
        activeEmoteAnim = anim
        activeEmoteTrack = track
        pcall(function()
            track.Priority = Enum.AnimationPriority.Action4
            track.Looped = false
            track:Play(0.05, 1, 1.35)
        end)
    else
        pcall(function()
            anim:Destroy()
        end)
    end
end

local function stepEmoteSpam()
    if not Config.EmoteSpamEnabled then
        return
    end
    local now = os.clock()
    if (now - lastEmoteTime) < Config.EmoteSpamInterval then
        return
    end
    lastEmoteTime = now
    pulseEmoteOnce()
end

-- === ESP DE PAPEIS ===
local function clearEsp()
    for _, conn in ipairs(espConnections) do
        pcall(function()
            conn:Disconnect()
        end)
    end
    table.clear(espConnections)

    for _, hl in pairs(espHighlights) do
        pcall(function()
            hl:Destroy()
        end)
    end
    table.clear(espHighlights)
end

local function updatePlayerHighlight(plr: Player)
    if plr == LocalPlayer then
        return
    end

    local existing = espHighlights[plr]
    if not Config.EspEnabled then
        if existing then
            pcall(function() existing:Destroy() end)
            espHighlights[plr] = nil
        end
        return
    end

    local char = plr.Character
    if not char or not char.Parent then
        if existing then
            pcall(function() existing:Destroy() end)
            espHighlights[plr] = nil
        end
        return
    end

    local role = getPlayerRole(plr)
    local color = getRoleColor(role)

    if not existing or not existing.Parent or existing.Adornee ~= char then
        if existing then
            pcall(function() existing:Destroy() end)
        end
        local hl = Instance.new("Highlight")
        hl.Name = "MM2RoleHighlight"
        hl.Adornee = char
        hl.FillColor = color
        hl.OutlineColor = Color3.fromRGB(255, 255, 255)
        hl.FillTransparency = 0.45
        hl.OutlineTransparency = 0.1
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        local ok = pcall(function()
            hl.Parent = char
        end)
        if ok then
            espHighlights[plr] = hl
        end
    else
        existing.FillColor = color
    end
end

local function refreshAllEsp()
    for _, plr in ipairs(Players:GetPlayers()) do
        updatePlayerHighlight(plr)
    end
end

local function setEspEnabled(state: boolean)
    Config.EspEnabled = state
    syncGlobalsAndButtons()
    clearEsp()
    if state then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then
                table.insert(espConnections, plr.CharacterAdded:Connect(function()
                    task.wait(0.2)
                    updatePlayerHighlight(plr)
                end))
                table.insert(espConnections, plr.CharacterRemoving:Connect(function()
                    updatePlayerHighlight(plr)
                end))
            end
        end
        table.insert(espConnections, Players.PlayerAdded:Connect(function(plr)
            table.insert(espConnections, plr.CharacterAdded:Connect(function()
                task.wait(0.2)
                updatePlayerHighlight(plr)
            end))
        end))
        refreshAllEsp()
    end
end

-- === AIMBOT MURDER (TRAVA FORTE + DISPARO INSTANTANEO) & AUTO SHOT ===
local function computePredictedMurderPos(plr: Player, part: BasePart, origin: Vector3): Vector3
    local now = os.clock()
    local curPos = part.Position
    local vel = part.AssemblyLinearVelocity
    if not isValidPos(vel) or vel.Magnitude < 0.05 then
        local prev = lastTargetPosByPlr[plr]
        if prev and (now - prev.t) > 0.005 and (now - prev.t) < 0.5 then
            vel = (curPos - prev.pos) / (now - prev.t)
        else
            vel = Vector3.zero
        end
    end
    lastTargetPosByPlr[plr] = { pos = curPos, t = now }

    local dist = (curPos - origin).Magnitude
    local travelTime = Config.AimLeadTime + math.clamp(dist / 520, 0, 0.16)
    local predicted = curPos + (vel * travelTime)

    if math.abs(vel.Y) > 1.5 then
        predicted += Vector3.new(0, vel.Y * Config.AimJumpBoost, 0)
    end

    return isValidPos(predicted) and predicted or curPos
end

local function findGunToolAnywhere(): Tool?
    local char = LocalPlayer.Character
    if char then
        for _, item in ipairs(char:GetChildren()) do
            if item:IsA("Tool") then
                local n = string.lower(item.Name)
                if string.find(n, "gun", 1, true) or string.find(n, "revolver", 1, true) or string.find(n, "pistol", 1, true) then
                    return item
                end
            end
        end
    end

    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if backpack then
        for _, item in ipairs(backpack:GetChildren()) do
            if item:IsA("Tool") then
                local n = string.lower(item.Name)
                if string.find(n, "gun", 1, true) or string.find(n, "revolver", 1, true) or string.find(n, "pistol", 1, true) then
                    if hum then
                        pcall(function()
                            hum:EquipTool(item)
                        end)
                    end
                    return item
                end
            end
        end
    end

    return nil
end

local function triggerGunFire(gunTool: Tool?, aimWorldPos: Vector3?): boolean
    if not gunTool or not gunTool.Parent then
        return false
    end
    local now = os.clock()
    if (now - lastAutoShotTime) < Config.AutoShotCooldown then
        return false
    end
    lastAutoShotTime = now

    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if root and root:IsA("BasePart") and aimWorldPos and isValidPos(aimWorldPos) then
        -- Orienta o personagem para o alvo para evitar que o tiro saia de costas no servidor
        pcall(function()
            local flatDir = Vector3.new(aimWorldPos.X - root.Position.X, 0, aimWorldPos.Z - root.Position.Z)
            if flatDir.Magnitude > 0.05 then
                root.CFrame = CFrame.lookAt(root.Position, root.Position + flatDir.Unit)
            end
        end)
    end

    pcall(function()
        gunTool:Activate()
    end)

    -- Disparo via RemoteEvent / Click / Tool activation caso o Tool exija evento interno
    local handle = gunTool:FindFirstChild("Handle")
    if handle and handle:IsA("BasePart") and aimWorldPos and isValidPos(aimWorldPos) then
        for _, desc in ipairs(gunTool:GetDescendants()) do
            if desc:IsA("RemoteEvent") then
                pcall(function()
                    desc:FireServer(aimWorldPos)
                end)
            end
        end
    end

    return true
end

local function findMurderTargetForAimbot(maxDist: number, useFov: boolean): (Player?, BasePart?, Vector3?, boolean)
    local char, root, hum = getCharacterParts(LocalPlayer)
    if not char or not root or not hum or hum.Health <= 0 then
        return nil, nil, nil, false
    end

    local cam = workspace.CurrentCamera
    if not cam or not cam.Parent or not isValidPos(cam.CFrame.Position) then
        return nil, nil, nil, false
    end

    local origin = cam.CFrame.Position
    local viewportCenter = Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)

    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.FilterDescendantsInstances = { char, cam }
    rayParams.IgnoreWater = true

    local bestPlr: Player? = nil
    local bestPart: BasePart? = nil
    local bestAimPos: Vector3? = nil
    local bestOnAim = false
    local bestScore = math.huge

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and getPlayerRole(plr) == "Murderer" then
            local tChar, tRoot, tHum = getCharacterParts(plr)
            if tChar and tRoot and tHum and tHum.Health > 0 then
                local head = tChar:FindFirstChild("Head")
                local aimPart: BasePart? = (head and head:IsA("BasePart")) and head or tRoot
                if aimPart and aimPart.Parent and isValidPos(aimPart.Position) then
                    local aimPos = computePredictedMurderPos(plr, aimPart, origin)
                    local delta = aimPos - origin
                    local dist = delta.Magnitude
                    if dist > 0.05 and dist <= maxDist then
                        local screenPos, onScreen = cam:WorldToViewportPoint(aimPos)
                        if onScreen and screenPos.Z > 0 then
                            local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - viewportCenter).Magnitude
                            if not useFov or screenDist <= Config.FovRadius then
                                local visible = true
                                if Config.AimWallCheck then
                                    local okRay, result = pcall(function()
                                        return workspace:Raycast(origin, delta.Unit * (dist + 1.5), rayParams)
                                    end)
                                    visible = okRay and result ~= nil and result.Instance ~= nil and result.Instance:IsDescendantOf(tChar)
                                end

                                if visible and screenDist < bestScore then
                                    bestScore = screenDist
                                    bestPlr = plr
                                    bestPart = aimPart
                                    bestAimPos = aimPos
                                    bestOnAim = (screenDist <= math.max(32, Config.FovRadius * 0.35))
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    return bestPlr, bestPart, bestAimPos, bestOnAim
end

local function applyCameraLock(aimPos: Vector3): boolean
    local cam = workspace.CurrentCamera
    if not cam or not cam.Parent or not isValidPos(cam.CFrame.Position) or not isValidPos(aimPos) then
        return false
    end

    local snapped = false
    pcall(function()
        local goal = CFrame.lookAt(cam.CFrame.Position, aimPos)
        if Config.AimInstantSnap then
            -- Reaplica duas vezes no frame para vencer CameraScript / mouselock
            cam.CFrame = goal
            cam.CFrame = goal
            snapped = true
        else
            local alpha = math.clamp(Config.AimSmoothness, 0.1, 1)
            cam.CFrame = cam.CFrame:Lerp(goal, alpha)
            snapped = (cam.CFrame.LookVector:Dot(goal.LookVector) >= 0.992)
        end
    end)

    return snapped
end

local function stepAimbotAndAutoShot()
    local useFov = Config.FovCircleEnabled
    local targetPlr, targetPart, aimPos, alreadyOnAim = findMurderTargetForAimbot(Config.AutoShotMaxDistance, useFov)

    if Config.FovCircleEnabled then
        updateFovCircleVisual(targetPlr ~= nil)
    end

    if not targetPlr or not targetPart or not aimPos then
        return
    end

    local snappedNow = false
    if Config.AimbotMurderEnabled then
        snappedNow = applyCameraLock(aimPos)
    end

    local gunTool = findGunToolAnywhere()
    if not gunTool then
        return
    end

    if Config.AimbotMurderEnabled and Config.AimInstantFireOnLock then
        if snappedNow or alreadyOnAim then
            triggerGunFire(gunTool, aimPos)
        end
        return
    end

    if Config.AutoShotEnabled then
        triggerGunFire(gunTool, aimPos)
    end
end

-- === EVITAR MURDERER NO AUTOFARM ===
local function isMurdererNear(myPos: Vector3): boolean
    if not Config.AvoidMurdererEnabled then
        return false
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and getPlayerRole(plr) == "Murderer" then
            local _, mRoot, mHum = getCharacterParts(plr)
            if mRoot and mHum and mHum.Health > 0 and isValidPos(mRoot.Position) then
                if (mRoot.Position - myPos).Magnitude <= Config.MurdererSafeRadius then
                    return true
                end
            end
        end
    end

    return false
end

-- === MOVIMENTO E TOQUE ===
local function moveToPosition(rootPart: BasePart, targetPos: Vector3, allowContinueFn: (() -> boolean)?): boolean
    cancelActiveTween()

    if not isValidPos(targetPos) then
        return false
    end

    local dist = (targetPos - rootPart.Position).Magnitude
    if dist <= Config.ArriveDistance then
        return true
    end

    local duration = math.clamp(dist / math.max(Config.MoveSpeed, 1), 0.04, 3.5)
    local goalCFrame = CFrame.new(targetPos + Vector3.new(0, 1.5, 0))
    local info = TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)

    local ok, tweenOrErr = pcall(function()
        return TweenService:Create(rootPart, info, { CFrame = goalCFrame })
    end)
    if not ok or not tweenOrErr then
        return false
    end

    activeTween = tweenOrErr
    local completed = false
    local conn: RBXScriptConnection? = nil

    conn = activeTween.Completed:Connect(function(state)
        completed = (state == Enum.PlaybackState.Completed)
    end)

    activeTween:Play()

    local elapsed = 0
    while activeTween and activeTween.PlaybackState == Enum.PlaybackState.Playing do
        if allowContinueFn and not allowContinueFn() then
            cancelActiveTween()
            break
        end
        local _, currentRoot, currentHum = getCharacterParts(LocalPlayer)
        if not currentRoot or not currentHum then
            cancelActiveTween()
            break
        end
        local dt = RunService.Heartbeat:Wait()
        elapsed += dt
        if elapsed > duration + 0.9 then
            cancelActiveTween()
            break
        end
    end

    if conn then
        conn:Disconnect()
    end
    activeTween = nil

    return completed
end

local function triggerTouch(rootPart: BasePart, targetPart: BasePart)
    if not rootPart.Parent or not targetPart.Parent then
        return
    end
    if type(firetouchinterest) == "function" then
        pcall(function()
            firetouchinterest(rootPart, targetPart, 0)
            RunService.Heartbeat:Wait()
            firetouchinterest(rootPart, targetPart, 1)
        end)
    end
end

-- === AUTOFARM (COINS) ===
local function resolveCoinTarget(inst: Instance): (BasePart?, TouchTransmitter?)
    if not inst or not inst.Parent then
        return nil, nil
    end

    if inst.Name == "Coin_Server" and inst:IsA("BasePart") then
        local touch = inst:FindFirstChild("TouchInterest")
        if touch and touch:IsA("TouchTransmitter") then
            return inst, touch
        end
        return inst, inst:FindFirstChildWhichIsA("TouchTransmitter", true)
    end

    if inst.Name == "TouchInterest" and inst:IsA("TouchTransmitter") then
        local parentPart = inst.Parent
        if parentPart and parentPart:IsA("BasePart") and parentPart.Name == "Coin_Server" then
            return parentPart, inst
        end
    end

    return nil, nil
end

local function findNearestCoin(rootPos: Vector3): (BasePart?, TouchTransmitter?, number)
    local bestPart: BasePart? = nil
    local bestTouch: TouchTransmitter? = nil
    local bestDist = math.huge
    local totalCoins = 0

    local containers: { Instance } = {}
    for _, child in ipairs(workspace:GetChildren()) do
        local cc = child:FindFirstChild("CoinContainer")
        if cc then
            table.insert(containers, cc)
        end
    end

    local function scanRoot(searchRoot: Instance)
        for _, desc in ipairs(searchRoot:GetDescendants()) do
            local part, touch = resolveCoinTarget(desc)
            if part and part.Parent and isValidPos(part.Position) then
                local dist = (part.Position - rootPos).Magnitude
                if dist <= Config.MaxTargetDistance then
                    totalCoins += 1
                    if dist < bestDist then
                        bestDist = dist
                        bestPart = part
                        bestTouch = touch
                    end
                end
            end
        end
    end

    if #containers > 0 then
        for _, c in ipairs(containers) do
            if c.Parent then scanRoot(c) end
        end
    else
        scanRoot(workspace)
    end

    return bestPart, bestTouch, totalCoins
end

-- === TP GUN (PUXAR ARMA PARA O INVENTARIO/PERSONAGEM SEM MOVER O BONECO ATE LA) ===
local function isPartInsideAnyCharacter(inst: Instance): boolean
    for _, plr in ipairs(Players:GetPlayers()) do
        local char = plr.Character
        if char and inst:IsDescendantOf(char) then
            return true
        end
    end
    return false
end

local function resolveGunDropEntry(inst: Instance): (BasePart?, Tool?, Instance)
    if not inst or not inst.Parent then
        return nil, nil, inst
    end

    local nameLower = string.lower(inst.Name)
    if inst.Name ~= "GunDrop" and not string.find(nameLower, "gundrop", 1, true) and not string.find(nameLower, "gun", 1, true) then
        return nil, nil, inst
    end

    if inst.Name ~= "GunDrop" and not string.find(nameLower, "gundrop", 1, true) then
        -- Ignora ferramentas ja na mao/mochila de jogadores
        if isPartInsideAnyCharacter(inst) or (LocalPlayer:FindFirstChildOfClass("Backpack") and inst:IsDescendantOf(LocalPlayer:FindFirstChildOfClass("Backpack"))) then
            return nil, nil, inst
        end
        return nil, nil, inst
    end

    if isPartInsideAnyCharacter(inst) then
        return nil, nil, inst
    end

    local toolRef: Tool? = inst:IsA("Tool") and inst or inst:FindFirstAncestorOfClass("Tool")
    if not toolRef and inst:IsA("Model") then
        toolRef = inst:FindFirstChildWhichIsA("Tool", true)
    end

    if inst:IsA("BasePart") then
        return inst, toolRef, inst
    elseif inst:IsA("Model") then
        local primary = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
        if primary and primary:IsA("BasePart") then
            return primary, toolRef, inst
        end
    elseif inst:IsA("Tool") then
        local handle = inst:FindFirstChild("Handle")
        if handle and handle:IsA("BasePart") then
            return handle, inst, inst
        end
        local anyPart = inst:FindFirstChildWhichIsA("BasePart", true)
        if anyPart and anyPart:IsA("BasePart") then
            return anyPart, inst, inst
        end
    end

    return nil, toolRef, inst
end

local function pullGunToInventory(rootPart: BasePart, dropPart: BasePart, toolRef: Tool?, rootEntry: Instance): boolean
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if not char or not rootPart or not rootPart.Parent then
        return false
    end

    -- 1) Tenta clonar ou mover Tool/GunDrop diretamente para Backpack / Character
    local targetContainer: Instance? = backpack or char
    if toolRef and toolRef.Parent then
        pcall(function()
            toolRef.Parent = targetContainer
        end)
    elseif rootEntry and rootEntry.Parent then
        if rootEntry:IsA("Tool") or string.lower(rootEntry.Name) == "gundrop" then
            pcall(function()
                rootEntry.Parent = targetContainer
            end)
        end
    end

    -- 2) Traz todas as BaseParts da arma/drop para frente do seu personagem (sem mover seu boneco ate la)
    local function bringPartsToPlayer(container: Instance?)
        if not container then return end
        for _, d in ipairs(container:GetDescendants()) do
            if d:IsA("BasePart") and isValidPos(rootPart.Position) then
                pcall(function()
                    d.Anchored = false
                    d.CanCollide = false
                    d.CFrame = rootPart.CFrame * CFrame.new(0, 0.5, -1.5)
                end)
                triggerTouch(rootPart, d)
            end
        end
    end

    if dropPart and dropPart.Parent and isValidPos(rootPart.Position) then
        pcall(function()
            dropPart.Anchored = false
            dropPart.CanCollide = false
            dropPart.CFrame = rootPart.CFrame * CFrame.new(0, 0.5, -1.5)
        end)
        triggerTouch(rootPart, dropPart)
        if rootEntry and rootEntry ~= dropPart then
            bringPartsToPlayer(rootEntry)
        end

        local touch = dropPart:FindFirstChildWhichIsA("TouchTransmitter", true)
        if touch and touch.Parent and touch.Parent:IsA("BasePart") then
            triggerTouch(rootPart, touch.Parent)
        end

        local prompt = dropPart:FindFirstChildWhichIsA("ProximityPrompt", true)
            or (rootEntry and rootEntry:FindFirstChildWhichIsA("ProximityPrompt", true))
        if prompt and prompt:IsA("ProximityPrompt") and type(fireproximityprompt) == "function" then
            pcall(function()
                fireproximityprompt(prompt)
            end)
        end
    end

    return true
end

local function enqueueGunPart(part: BasePart?)
    if not part or not part.Parent then
        return
    end
    for i = #queuedGunParts, 1, -1 do
        local item = queuedGunParts[i]
        if not item or not item.Parent then
            table.remove(queuedGunParts, i)
        elseif item == part then
            return
        end
    end
    table.insert(queuedGunParts, part)
end

local function stepTpGun(rootPart: BasePart): boolean
    local function tryClaim(inst: Instance): boolean
        local dropPart, toolRef, entry = resolveGunDropEntry(inst)
        if dropPart and dropPart.Parent and isValidPos(dropPart.Position) then
            return pullGunToInventory(rootPart, dropPart, toolRef, entry)
        end
        return false
    end

    while #queuedGunParts > 0 do
        local candidate = table.remove(queuedGunParts, 1)
        if candidate and candidate.Parent and tryClaim(candidate) then
            return true
        end
    end

    local now = os.clock()
    if (now - lastGunScan) < Config.GunScanInterval then
        return false
    end
    lastGunScan = now

    for _, child in ipairs(workspace:GetChildren()) do
        if child.Name ~= "Lobby" then
            if tryClaim(child) then
                return true
            end
            for _, sub in ipairs(child:GetChildren()) do
                if tryClaim(sub) then
                    return true
                end
            end
        end
    end

    return false
end

workspace.DescendantAdded:Connect(function(desc)
    if not Config.TpGunEnabled then
        return
    end
    local nameLower = string.lower(desc.Name)
    if desc.Name == "GunDrop" or string.find(nameLower, "gundrop", 1, true) then
        local part = resolveGunDropEntry(desc)
        if part then
            enqueueGunPart(part)
        end
    end
end)

-- === KILL AURA GLOBAL (FACADA EM TODOS OS ALVOS VIVOS DO MAPA) ===
local function equipKnifeIfPresent(): Tool?
    local char = LocalPlayer.Character
    if char then
        for _, item in ipairs(char:GetChildren()) do
            if item:IsA("Tool") and string.find(string.lower(item.Name), "knife", 1, true) then
                return item
            end
        end
    end

    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if backpack and hum then
        for _, item in ipairs(backpack:GetChildren()) do
            if item:IsA("Tool") and string.find(string.lower(item.Name), "knife", 1, true) then
                pcall(function()
                    hum:EquipTool(item)
                end)
                return item
            end
        end
    end

    return nil
end

local function performKnifeHit(myRoot: BasePart, targetRoot: BasePart, knifeTool: Tool?)
    if knifeTool and knifeTool.Parent then
        pcall(function()
            knifeTool:Activate()
        end)
        local handle = knifeTool:FindFirstChild("Handle")
        if handle and handle:IsA("BasePart") then
            triggerTouch(handle, targetRoot)
        end
    end
    triggerTouch(myRoot, targetRoot)
end

local function stepKillAuraGlobal()
    if not Config.KillAuraEnabled then
        return
    end

    local now = os.clock()
    if (now - lastKillAuraTime) < Config.KillAuraCooldown then
        return
    end

    local _, myRoot, myHum = getCharacterParts(LocalPlayer)
    if not myRoot or not myHum or myHum.Health <= 0 then
        return
    end

    local knife = equipKnifeIfPresent()
    if not knife then
        setStatus("Kill Aura: equipe ou tenha uma Knife")
        return
    end

    local hitCount = 0
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local _, tRoot, tHum = getCharacterParts(plr)
            if tRoot and tHum and tHum.Health > 0 and isValidPos(tRoot.Position) then
                if (tRoot.Position - myRoot.Position).Magnitude <= Config.KillAuraRange then
                    performKnifeHit(myRoot, tRoot, knife)
                    hitCount += 1
                end
            end
        end
    end

    if hitCount > 0 then
        lastKillAuraTime = now
        setStatus(string.format("Kill Aura global: %d alvo(s)", hitCount))
    end
end

-- === INTERFACE MODERNA COM ANIMACOES ===
local function createPanel()
    local parentTarget = getUiParent()
    local existing = parentTarget:FindFirstChild("MM2MultiToolPanel")
    if existing and existing:IsA("ScreenGui") then
        existing:Destroy()
    end

    table.clear(toggleControllers)
    isClosing = false
    isMinimized = false

    local gui = Instance.new("ScreenGui")
    gui.Name = "MM2MultiToolPanel"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local fullWidth = 316
    local fullHeight = 408
    local miniHeight = 46

    local fullSize = UDim2.new(0, fullWidth, 0, fullHeight)
    local miniSize = UDim2.new(0, fullWidth, 0, miniHeight)

    local frame = Instance.new("Frame")
    frame.Name = "MainFrame"
    frame.Size = UDim2.new(0, fullWidth, 0, 10)
    frame.Position = UDim2.new(0.5, -math.floor(fullWidth / 2), 0.14, -14)
    frame.BackgroundColor3 = Color3.fromRGB(16, 17, 24)
    frame.BackgroundTransparency = 0.08
    frame.BorderSizePixel = 0
    frame.ClipsDescendants = true
    frame.Active = true
    frame.Parent = gui

    local frameCorner = Instance.new("UICorner")
    frameCorner.CornerRadius = UDim.new(0, 14)
    frameCorner.Parent = frame

    local frameStroke = Instance.new("UIStroke")
    frameStroke.Thickness = 1.5
    frameStroke.Color = Color3.fromRGB(122, 92, 235)
    frameStroke.Transparency = 0.25
    frameStroke.Parent = frame

    local bgGrad = Instance.new("UIGradient")
    bgGrad.Rotation = 135
    bgGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 24, 34)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(13, 14, 20)),
    })
    bgGrad.Parent = frame

    local accentBar = Instance.new("Frame")
    accentBar.Name = "AccentBar"
    accentBar.Size = UDim2.new(1, 0, 0, 3)
    accentBar.Position = UDim2.new(0, 0, 0, 0)
    accentBar.BackgroundColor3 = Color3.fromRGB(145, 102, 255)
    accentBar.BorderSizePixel = 0
    accentBar.Parent = frame

    local accentGrad = Instance.new("UIGradient")
    accentGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(108, 92, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(218, 96, 205)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(64, 185, 255)),
    })
    accentGrad.Parent = accentBar

    local header = Instance.new("Frame")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, 44)
    header.Position = UDim2.new(0, 0, 0, 2)
    header.BackgroundColor3 = Color3.fromRGB(24, 26, 36)
    header.BackgroundTransparency = 0.35
    header.BorderSizePixel = 0
    header.Parent = frame

    local badge = Instance.new("Frame")
    badge.Size = UDim2.new(0, 26, 0, 26)
    badge.Position = UDim2.new(0, 12, 0.5, -13)
    badge.BackgroundColor3 = Color3.fromRGB(124, 88, 245)
    badge.BorderSizePixel = 0
    badge.Parent = header
    Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 8)

    local badgeTxt = Instance.new("TextLabel")
    badgeTxt.Size = UDim2.new(1, 0, 1, 0)
    badgeTxt.BackgroundTransparency = 1
    badgeTxt.Text = "D"
    badgeTxt.TextColor3 = Color3.fromRGB(255, 255, 255)
    badgeTxt.TextSize = 14
    badgeTxt.Font = Enum.Font.GothamBlack
    badgeTxt.Parent = badge

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -118, 0, 20)
    title.Position = UDim2.new(0, 46, 0, 6)
    title.BackgroundTransparency = 1
    title.Text = "Destroyer Script"
    title.TextColor3 = Color3.fromRGB(244, 246, 255)
    title.TextSize = 14
    title.Font = Enum.Font.GothamBold
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    local subTitle = Instance.new("TextLabel")
    subTitle.Size = UDim2.new(1, -118, 0, 14)
    subTitle.Position = UDim2.new(0, 46, 0, 24)
    subTitle.BackgroundTransparency = 1
    subTitle.Text = "MM2 Suite  •  Combat • Farm • Visual"
    subTitle.TextColor3 = Color3.fromRGB(145, 154, 182)
    subTitle.TextSize = 10
    subTitle.Font = Enum.Font.Gotham
    subTitle.TextXAlignment = Enum.TextXAlignment.Left
    subTitle.Parent = header

    local function makeHeaderBtn(text: string, xOffset: number, bgColor: Color3): TextButton
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 26, 0, 24)
        btn.Position = UDim2.new(1, xOffset, 0.5, -12)
        btn.BackgroundColor3 = bgColor
        btn.Text = text
        btn.TextColor3 = Color3.fromRGB(245, 247, 255)
        btn.TextSize = 13
        btn.Font = Enum.Font.GothamBold
        btn.AutoButtonColor = false
        btn.BorderSizePixel = 0
        btn.Parent = header
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

        btn.MouseEnter:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.14), { BackgroundTransparency = 0.15 }):Play()
        end)
        btn.MouseLeave:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.14), { BackgroundTransparency = 0 }):Play()
        end)
        return btn
    end

    local minBtn = makeHeaderBtn("-", -64, Color3.fromRGB(48, 53, 72))
    local closeBtn = makeHeaderBtn("X", -34, Color3.fromRGB(185, 52, 68))

    local dragging = false
    local dragStart: Vector3? = nil
    local dragOrigin: UDim2? = nil

    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            dragOrigin = frame.Position
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and dragStart and dragOrigin and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(
                dragOrigin.X.Scale,
                dragOrigin.X.Offset + delta.X,
                dragOrigin.Y.Scale,
                dragOrigin.Y.Offset + delta.Y
            )
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            dragStart = nil
            dragOrigin = nil
        end
    end)

    local body = Instance.new("Frame")
    body.Name = "Body"
    body.Size = UDim2.new(1, 0, 1, -46)
    body.Position = UDim2.new(0, 0, 0, 46)
    body.BackgroundTransparency = 1
    body.Parent = frame

    local tabBar = Instance.new("Frame")
    tabBar.Name = "TabBar"
    tabBar.Size = UDim2.new(1, -24, 0, 32)
    tabBar.Position = UDim2.new(0, 12, 0, 6)
    tabBar.BackgroundColor3 = Color3.fromRGB(24, 26, 36)
    tabBar.BorderSizePixel = 0
    tabBar.Parent = body
    Instance.new("UICorner", tabBar).CornerRadius = UDim.new(0, 9)

    local tabIndicator = Instance.new("Frame")
    tabIndicator.Name = "TabIndicator"
    tabIndicator.Size = UDim2.new(1/3, -4, 1, -4)
    tabIndicator.Position = UDim2.new(0, 2, 0, 2)
    tabIndicator.BackgroundColor3 = Color3.fromRGB(118, 84, 238)
    tabIndicator.BorderSizePixel = 0
    tabIndicator.ZIndex = 1
    tabIndicator.Parent = tabBar
    Instance.new("UICorner", tabIndicator).CornerRadius = UDim.new(0, 7)

    local pagesHolder = Instance.new("Frame")
    pagesHolder.Name = "PagesHolder"
    pagesHolder.Size = UDim2.new(1, -24, 1, -82)
    pagesHolder.Position = UDim2.new(0, 12, 0, 44)
    pagesHolder.BackgroundTransparency = 1
    pagesHolder.Parent = body

    local pages: { [string]: ScrollingFrame } = {}
    local tabButtons: { [string]: TextButton } = {}
    local tabOrder = {
        { key = "Combat", label = "Combat" },
        { key = "Farm", label = "Farm & TP" },
        { key = "Visual", label = "Visual & Emote" },
    }

    local function createPage(pageKey: string): ScrollingFrame
        local scroller = Instance.new("ScrollingFrame")
        scroller.Name = pageKey .. "Page"
        scroller.Size = UDim2.new(1, 0, 1, 0)
        scroller.BackgroundTransparency = 1
        scroller.BorderSizePixel = 0
        scroller.ScrollBarThickness = 3
        scroller.ScrollBarImageColor3 = Color3.fromRGB(122, 92, 235)
        scroller.AutomaticCanvasSize = Enum.AutomaticSize.Y
        scroller.CanvasSize = UDim2.new(0, 0, 0, 0)
        scroller.Visible = (pageKey == activeTab)
        scroller.Parent = pagesHolder

        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, 7)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Parent = scroller

        local pad = Instance.new("UIPadding")
        pad.PaddingTop = UDim.new(0, 2)
        pad.PaddingBottom = UDim.new(0, 6)
        pad.PaddingRight = UDim.new(0, 2)
        pad.Parent = scroller

        pages[pageKey] = scroller
        return scroller
    end

    local combatPage = createPage("Combat")
    local farmPage = createPage("Farm")
    local visualPage = createPage("Visual")

    local function switchTab(targetKey: string, index: number)
        activeTab = targetKey
        for key, pg in pairs(pages) do
            pg.Visible = (key == targetKey)
        end
        for key, btn in pairs(tabButtons) do
            local isSel = (key == targetKey)
            TweenService:Create(btn, TweenInfo.new(0.18), {
                TextColor3 = isSel and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(152, 160, 186)
            }):Play()
        end
        TweenService:Create(tabIndicator, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Position = UDim2.new((index - 1) / 3, 2, 0, 2)
        }):Play()
    end

    for idx, tabInfo in ipairs(tabOrder) do
        local tBtn = Instance.new("TextButton")
        tBtn.Name = tabInfo.key .. "TabBtn"
        tBtn.Size = UDim2.new(1/3, 0, 1, 0)
        tBtn.Position = UDim2.new((idx - 1) / 3, 0, 0, 0)
        tBtn.BackgroundTransparency = 1
        tBtn.Text = tabInfo.label
        tBtn.TextColor3 = (idx == 1) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(152, 160, 186)
        tBtn.TextSize = 11
        tBtn.Font = Enum.Font.GothamBold
        tBtn.ZIndex = 2
        tBtn.Parent = tabBar

        tBtn.MouseButton1Click:Connect(function()
            switchTab(tabInfo.key, idx)
        end)
        tabButtons[tabInfo.key] = tBtn
    end

    local function addToggleCard(parentPage: Instance, order: number, titleText: string, subtitleText: string, configKey: string, onToggle: ((boolean) -> ())?)
        local card = Instance.new("TextButton")
        card.Name = configKey .. "Card"
        card.Size = UDim2.new(1, 0, 0, 44)
        card.BackgroundColor3 = Color3.fromRGB(25, 28, 39)
        card.Text = ""
        card.AutoButtonColor = false
        card.BorderSizePixel = 0
        card.LayoutOrder = order
        card.Parent = parentPage
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

        local cardStroke = Instance.new("UIStroke")
        cardStroke.Thickness = 1
        cardStroke.Color = Color3.fromRGB(44, 49, 68)
        cardStroke.Parent = card

        local lblTitle = Instance.new("TextLabel")
        lblTitle.Size = UDim2.new(1, -64, 0, 18)
        lblTitle.Position = UDim2.new(0, 12, 0, 6)
        lblTitle.BackgroundTransparency = 1
        lblTitle.Text = titleText
        lblTitle.TextColor3 = Color3.fromRGB(238, 241, 252)
        lblTitle.TextSize = 12
        lblTitle.Font = Enum.Font.GothamBold
        lblTitle.TextXAlignment = Enum.TextXAlignment.Left
        lblTitle.Parent = card

        local lblSub = Instance.new("TextLabel")
        lblSub.Size = UDim2.new(1, -64, 0, 14)
        lblSub.Position = UDim2.new(0, 12, 0, 24)
        lblSub.BackgroundTransparency = 1
        lblSub.Text = subtitleText
        lblSub.TextColor3 = Color3.fromRGB(138, 146, 174)
        lblSub.TextSize = 10
        lblSub.Font = Enum.Font.Gotham
        lblSub.TextXAlignment = Enum.TextXAlignment.Left
        lblSub.Parent = card

        local pill = Instance.new("Frame")
        pill.Size = UDim2.new(0, 40, 0, 20)
        pill.Position = UDim2.new(1, -50, 0.5, -10)
        pill.BackgroundColor3 = Color3.fromRGB(54, 59, 80)
        pill.BorderSizePixel = 0
        pill.Parent = card
        Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

        local knob = Instance.new("Frame")
        knob.Size = UDim2.new(0, 14, 0, 14)
        knob.Position = UDim2.new(0, 3, 0.5, -7)
        knob.BackgroundColor3 = Color3.fromRGB(245, 247, 255)
        knob.BorderSizePixel = 0
        knob.Parent = pill
        Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

        local function setVisual(active: boolean)
            local pillColor = active and Color3.fromRGB(118, 84, 238) or Color3.fromRGB(54, 59, 80)
            local strokeColor = active and Color3.fromRGB(132, 98, 248) or Color3.fromRGB(44, 49, 68)
            local knobPos = active and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
            TweenService:Create(pill, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundColor3 = pillColor }):Play()
            TweenService:Create(cardStroke, TweenInfo.new(0.18), { Color = strokeColor }):Play()
            TweenService:Create(knob, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = knobPos }):Play()
        end

        toggleControllers[configKey] = { setVisual = setVisual }

        card.MouseEnter:Connect(function()
            TweenService:Create(card, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(31, 35, 49) }):Play()
        end)
        card.MouseLeave:Connect(function()
            TweenService:Create(card, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(25, 28, 39) }):Play()
        end)

        card.MouseButton1Click:Connect(function()
            local nextState = not (Config[configKey] == true)
            Config[configKey] = nextState
            syncGlobalsAndButtons()
            if onToggle then
                onToggle(nextState)
            end
        end)
    end

    local function addStepperCard(parentPage: Instance, order: number, labelPrefix: string, getValue: () -> number, onStep: (number) -> ()): TextLabel
        local card = Instance.new("Frame")
        card.Size = UDim2.new(1, 0, 0, 36)
        card.BackgroundColor3 = Color3.fromRGB(25, 28, 39)
        card.BorderSizePixel = 0
        card.LayoutOrder = order
        card.Parent = parentPage
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

        local st = Instance.new("UIStroke")
        st.Thickness = 1
        st.Color = Color3.fromRGB(44, 49, 68)
        st.Parent = card

        local downBtn = Instance.new("TextButton")
        downBtn.Size = UDim2.new(0, 28, 0, 24)
        downBtn.Position = UDim2.new(0, 8, 0.5, -12)
        downBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 68)
        downBtn.Text = "-"
        downBtn.TextColor3 = Color3.fromRGB(245, 247, 255)
        downBtn.TextSize = 14
        downBtn.Font = Enum.Font.GothamBold
        downBtn.BorderSizePixel = 0
        downBtn.Parent = card
        Instance.new("UICorner", downBtn).CornerRadius = UDim.new(0, 7)

        local upBtn = Instance.new("TextButton")
        upBtn.Size = UDim2.new(0, 28, 0, 24)
        upBtn.Position = UDim2.new(1, -36, 0.5, -12)
        upBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 68)
        upBtn.Text = "+"
        upBtn.TextColor3 = Color3.fromRGB(245, 247, 255)
        upBtn.TextSize = 14
        upBtn.Font = Enum.Font.GothamBold
        upBtn.BorderSizePixel = 0
        upBtn.Parent = card
        Instance.new("UICorner", upBtn).CornerRadius = UDim.new(0, 7)

        local valLbl = Instance.new("TextLabel")
        valLbl.Size = UDim2.new(1, -84, 1, 0)
        valLbl.Position = UDim2.new(0, 42, 0, 0)
        valLbl.BackgroundTransparency = 1
        valLbl.Text = labelPrefix .. tostring(getValue())
        valLbl.TextColor3 = Color3.fromRGB(220, 226, 244)
        valLbl.TextSize = 11
        valLbl.Font = Enum.Font.GothamBold
        valLbl.Parent = card

        downBtn.MouseButton1Click:Connect(function()
            onStep(-1)
            valLbl.Text = labelPrefix .. tostring(getValue())
        end)

        upBtn.MouseButton1Click:Connect(function()
            onStep(1)
            valLbl.Text = labelPrefix .. tostring(getValue())
        end)

        return valLbl
    end

    -- === ABA 1: COMBAT ===
    addToggleCard(combatPage, 1, "Aimbot Murder", "Trava forte no Murder e atira na hora", "AimbotMurderEnabled")
    addToggleCard(combatPage, 2, "Auto Shot", "Dispara automaticamente quando o Murder entra na mira", "AutoShotEnabled")
    addToggleCard(combatPage, 3, "Circulo FOV", "Exibe o anel do campo de visao do Aimbot Murder", "FovCircleEnabled", function(state)
        setFovCircleEnabled(state)
    end)
    fovLabel = addStepperCard(combatPage, 4, "Raio FOV: ", function()
        return Config.FovRadius
    end, function(dir)
        Config.FovRadius = math.clamp(Config.FovRadius + (dir * 15), 40, 420)
        if Config.FovCircleEnabled then
            updateFovCircleVisual(false)
        end
    end)
    addToggleCard(combatPage, 5, "Kill Aura", "Facada em todos os jogadores vivos do mapa com Knife", "KillAuraEnabled")

    -- === ABA 2: FARM & TP ===
    addToggleCard(farmPage, 1, "Autofarm", "Coleta moedas automaticamente pelo mapa", "AutofarmEnabled", function(state)
        if not state then cancelActiveTween() end
    end)
    addToggleCard(farmPage, 2, "TP Gun", "Puxa a gun dropada para o inventario sem mover o boneco", "TpGunEnabled")
    addToggleCard(farmPage, 3, "Evitar Murder", "Pausa o Autofarm se o Murderer chegar perto", "AvoidMurdererEnabled")
    speedLabel = addStepperCard(farmPage, 4, "Velocidade Move: ", function()
        return Config.MoveSpeed
    end, function(dir)
        Config.MoveSpeed = math.clamp(Config.MoveSpeed + (dir * 4), 12, 90)
    end)

    -- === ABA 3: VISUAL & EMOTE ===
    addToggleCard(visualPage, 1, "ESP Papeis", "Destaca Murderer (vermelho), Sheriff (azul) e Inocentes", "EspEnabled", function(state)
        setEspEnabled(state)
    end)
    addToggleCard(visualPage, 2, "Emote / Anim Spam", "Executa e spamma emotes/animacoes mesmo sem possuir", "EmoteSpamEnabled", function(state)
        if state then
            pulseEmoteOnce()
        else
            stopEmoteTrack()
        end
    end)

    local emoteBoxCard = Instance.new("Frame")
    emoteBoxCard.Size = UDim2.new(1, 0, 0, 80)
    emoteBoxCard.BackgroundColor3 = Color3.fromRGB(25, 28, 39)
    emoteBoxCard.BorderSizePixel = 0
    emoteBoxCard.LayoutOrder = 3
    emoteBoxCard.Parent = visualPage
    Instance.new("UICorner", emoteBoxCard).CornerRadius = UDim.new(0, 10)

    local eStroke = Instance.new("UIStroke")
    eStroke.Thickness = 1
    eStroke.Color = Color3.fromRGB(44, 49, 68)
    eStroke.Parent = emoteBoxCard

    local prevEmoteBtn = Instance.new("TextButton")
    prevEmoteBtn.Size = UDim2.new(0, 28, 0, 24)
    prevEmoteBtn.Position = UDim2.new(0, 8, 0, 8)
    prevEmoteBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 68)
    prevEmoteBtn.Text = "<"
    prevEmoteBtn.TextColor3 = Color3.fromRGB(245, 247, 255)
    prevEmoteBtn.TextSize = 13
    prevEmoteBtn.Font = Enum.Font.GothamBold
    prevEmoteBtn.BorderSizePixel = 0
    prevEmoteBtn.Parent = emoteBoxCard
    Instance.new("UICorner", prevEmoteBtn).CornerRadius = UDim.new(0, 7)

    local nextEmoteBtn = Instance.new("TextButton")
    nextEmoteBtn.Size = UDim2.new(0, 28, 0, 24)
    nextEmoteBtn.Position = UDim2.new(1, -36, 0, 8)
    nextEmoteBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 68)
    nextEmoteBtn.Text = ">"
    nextEmoteBtn.TextColor3 = Color3.fromRGB(245, 247, 255)
    nextEmoteBtn.TextSize = 13
    nextEmoteBtn.Font = Enum.Font.GothamBold
    nextEmoteBtn.BorderSizePixel = 0
    nextEmoteBtn.Parent = emoteBoxCard
    Instance.new("UICorner", nextEmoteBtn).CornerRadius = UDim.new(0, 7)

    local pLbl = Instance.new("TextLabel")
    pLbl.Size = UDim2.new(1, -84, 0, 24)
    pLbl.Position = UDim2.new(0, 42, 0, 8)
    pLbl.BackgroundTransparency = 1
    pLbl.Text = "Emote: " .. EmotePresets[Config.SelectedEmoteIndex].name
    pLbl.TextColor3 = Color3.fromRGB(232, 236, 252)
    pLbl.TextSize = 11
    pLbl.Font = Enum.Font.GothamBold
    pLbl.Parent = emoteBoxCard
    emotePresetLabel = pLbl

    local idInput = Instance.new("TextBox")
    idInput.Size = UDim2.new(1, -76, 0, 28)
    idInput.Position = UDim2.new(0, 8, 0, 42)
    idInput.BackgroundColor3 = Color3.fromRGB(18, 20, 29)
    idInput.PlaceholderText = "ID Animacao opcional (ex: 507771019)"
    idInput.PlaceholderColor3 = Color3.fromRGB(115, 122, 148)
    idInput.Text = Config.CustomEmoteId
    idInput.TextColor3 = Color3.fromRGB(240, 244, 255)
    idInput.TextSize = 11
    idInput.Font = Enum.Font.Code
    idInput.ClearTextOnFocus = false
    idInput.BorderSizePixel = 0
    idInput.Parent = emoteBoxCard
    Instance.new("UICorner", idInput).CornerRadius = UDim.new(0, 7)
    emoteIdBox = idInput

    local playOnceBtn = Instance.new("TextButton")
    playOnceBtn.Size = UDim2.new(0, 56, 0, 28)
    playOnceBtn.Position = UDim2.new(1, -64, 0, 42)
    playOnceBtn.BackgroundColor3 = Color3.fromRGB(118, 84, 238)
    playOnceBtn.Text = "Tocar"
    playOnceBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    playOnceBtn.TextSize = 11
    playOnceBtn.Font = Enum.Font.GothamBold
    playOnceBtn.BorderSizePixel = 0
    playOnceBtn.Parent = emoteBoxCard
    Instance.new("UICorner", playOnceBtn).CornerRadius = UDim.new(0, 7)

    prevEmoteBtn.MouseButton1Click:Connect(function()
        Config.SelectedEmoteIndex -= 1
        if Config.SelectedEmoteIndex < 1 then
            Config.SelectedEmoteIndex = #EmotePresets
        end
        pLbl.Text = "Emote: " .. EmotePresets[Config.SelectedEmoteIndex].name
        if Config.EmoteSpamEnabled then
            pulseEmoteOnce()
        end
    end)

    nextEmoteBtn.MouseButton1Click:Connect(function()
        Config.SelectedEmoteIndex += 1
        if Config.SelectedEmoteIndex > #EmotePresets then
            Config.SelectedEmoteIndex = 1
        end
        pLbl.Text = "Emote: " .. EmotePresets[Config.SelectedEmoteIndex].name
        if Config.EmoteSpamEnabled then
            pulseEmoteOnce()
        end
    end)

    idInput.FocusLost:Connect(function()
        Config.CustomEmoteId = idInput.Text
        if Config.EmoteSpamEnabled then
            pulseEmoteOnce()
        end
    end)

    playOnceBtn.MouseButton1Click:Connect(function()
        Config.CustomEmoteId = idInput.Text
        pulseEmoteOnce()
    end)

    local footer = Instance.new("Frame")
    footer.Name = "Footer"
    footer.Size = UDim2.new(1, -24, 0, 28)
    footer.Position = UDim2.new(0, 12, 1, -34)
    footer.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
    footer.BorderSizePixel = 0
    footer.Parent = body
    Instance.new("UICorner", footer).CornerRadius = UDim.new(0, 8)

    local stLbl = Instance.new("TextLabel")
    stLbl.Size = UDim2.new(1, -16, 1, 0)
    stLbl.Position = UDim2.new(0, 8, 0, 0)
    stLbl.BackgroundTransparency = 1
    stLbl.Text = "Status [0]: pronto"
    stLbl.TextColor3 = Color3.fromRGB(168, 178, 206)
    stLbl.TextSize = 11
    stLbl.Font = Enum.Font.Gotham
    stLbl.TextXAlignment = Enum.TextXAlignment.Left
    stLbl.TextTruncate = Enum.TextTruncate.AtEnd
    stLbl.Parent = footer
    statusLabel = stLbl

    minBtn.MouseButton1Click:Connect(function()
        if isClosing then return end
        isMinimized = not isMinimized
        minBtn.Text = isMinimized and "+" or "-"
        if isMinimized then
            TweenService:Create(frame, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                Size = miniSize
            }):Play()
            task.delay(0.18, function()
                if isMinimized and body and body.Parent then
                    body.Visible = false
                end
            end)
        else
            body.Visible = true
            TweenService:Create(frame, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                Size = fullSize
            }):Play()
        end
    end)

    closeBtn.MouseButton1Click:Connect(function()
        if isClosing then return end
        isClosing = true

        Config.AutofarmEnabled = false
        Config.KillAuraEnabled = false
        Config.TpGunEnabled = false
        Config.AvoidMurdererEnabled = false
        Config.AutoShotEnabled = false
        Config.AimbotMurderEnabled = false
        Config.EmoteSpamEnabled = false
        setFovCircleEnabled(false)
        setEspEnabled(false)
        stopEmoteTrack()
        cancelActiveTween()

        local shrink = TweenService:Create(frame, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
            Size = UDim2.new(0, fullWidth, 0, 0),
            BackgroundTransparency = 1,
        })
        shrink.Completed:Connect(function()
            gui:Destroy()
        end)
        shrink:Play()
    end)

    local mounted = pcall(function() gui.Parent = parentTarget end)
    if not mounted then
        local fallback = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
        if fallback then gui.Parent = fallback end
    end

    syncGlobalsAndButtons()
    if Config.EspEnabled then
        setEspEnabled(true)
    end
    if Config.FovCircleEnabled then
        updateFovCircleVisual(false)
    end

    TweenService:Create(frame, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = fullSize,
        Position = UDim2.new(0.5, -math.floor(fullWidth / 2), 0.14, 0),
    }):Play()
end

createPanel()

task.spawn(function()
    if loopStarted then
        return
    end
    loopStarted = true

    local espAccum = 0

    while true do
        local dt = RunService.Heartbeat:Wait()

        if Config.AimbotMurderEnabled or Config.AutoShotEnabled or Config.FovCircleEnabled then
            stepAimbotAndAutoShot()
        end

        if Config.KillAuraEnabled then
            stepKillAuraGlobal()
        end

        if Config.EmoteSpamEnabled then
            stepEmoteSpam()
        end

        if Config.EspEnabled then
            espAccum += dt
            if espAccum >= 0.35 then
                espAccum = 0
                refreshAllEsp()
            end
        end

        local _, rootPart, _ = getCharacterParts(LocalPlayer)
        if not rootPart then
            if Config.AutofarmEnabled or Config.TpGunEnabled then
                setStatus("aguardando personagem...")
            end
            task.wait(0.25)
            continue
        end

        if Config.TpGunEnabled then
            if stepTpGun(rootPart) then
                setStatus("puxando arma para o inventario...")
            end
        end

        if Config.AutofarmEnabled then
            if isMurdererNear(rootPart.Position) then
                setStatus("Murderer perto — pausado")
                task.wait(0.25)
                continue
            end

            local coinPart, touch, totalCoins = findNearestCoin(rootPart.Position)
            if coinPart and coinPart.Parent then
                setStatus(string.format("coletando moeda (%d no mapa)", totalCoins))
                moveToPosition(rootPart, coinPart.Position, function()
                    if not Config.AutofarmEnabled or not coinPart.Parent then
                        return false
                    end
                    local _, r = getCharacterParts(LocalPlayer)
                    return not (r and isMurdererNear(r.Position))
                end)
                local _, curRoot = getCharacterParts(LocalPlayer)
                if curRoot and coinPart.Parent then
                    triggerTouch(curRoot, coinPart)
                    if touch and touch.Parent and touch.Parent:IsA("BasePart") then
                        triggerTouch(curRoot, touch.Parent)
                    end
                    collectedCoinsCount += 1
                end
                task.wait(Config.TouchCooldown)
                continue
            else
                setStatus("nenhuma moeda ativa no momento")
            end
        end

        if not Config.AutofarmEnabled and not Config.TpGunEnabled then
            if Config.AimbotMurderEnabled then
                setStatus("Aimbot Murder ativo")
            elseif Config.KillAuraEnabled then
                setStatus("Kill Aura global ativo")
            elseif Config.EmoteSpamEnabled then
                setStatus("Emote Spam ativo")
            else
                setStatus("pronto")
            end
        end
    end
end)
