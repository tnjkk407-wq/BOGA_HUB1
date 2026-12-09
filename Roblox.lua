-- mm2_multitool.lua
-- Painel unificado para MM2 via Delta:
--   1) Coins (Workspace.<Mapa>.CoinContainer.Coin_Server)
--   2) ESP Papeis (Murderer / Sheriff / Innocent via Knife e Gun)
--   3) ESP GunDrop (destaca arma dropada no mapa)
--   4) Auto Kill (quando equipado com Knife)
--   5) Grab Gun (otimizado, sem GetDescendants global a cada frame)
--   6) Evitar Murderer (pausa o Coin Farm se o Murderer chegar perto)
--   7) Anti-AFK (previne desconexao por inatividade durante o farm)
--   8) Silent Aim (redireciona Raycast/FindPartOnRay do workspace sem hook __namecall)
--   9) Minimizar painel (- / + no topo) e contador de moedas coletadas

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local Config = {
    CoinFarmEnabled = false,
    EspEnabled = false,
    GunDropEspEnabled = false,
    AutoKillEnabled = false,
    AutoGrabGunEnabled = false,
    AvoidMurdererEnabled = false,
    AntiAfkEnabled = false,
    SilentAimEnabled = false, -- sem hook __namecall; redireciona metodos diretos do workspace

    MoveSpeed = 32,
    ArriveDistance = 4.2,
    MaxTargetDistance = 700,
    MurdererSafeRadius = 18,
    TouchCooldown = 0.08,
    KillStepDelay = 0.22,
    AntiAfkPulseInterval = 45,
    GunScanInterval = 0.65,
}

if getgenv then
    if getgenv().MM2CoinFarm == nil then getgenv().MM2CoinFarm = Config.CoinFarmEnabled else Config.CoinFarmEnabled = (getgenv().MM2CoinFarm == true) end
    if getgenv().MM2Esp == nil then getgenv().MM2Esp = Config.EspEnabled else Config.EspEnabled = (getgenv().MM2Esp == true) end
    if getgenv().MM2GunDropEsp == nil then getgenv().MM2GunDropEsp = Config.GunDropEspEnabled else Config.GunDropEspEnabled = (getgenv().MM2GunDropEsp == true) end
    if getgenv().MM2AutoKill == nil then getgenv().MM2AutoKill = Config.AutoKillEnabled else Config.AutoKillEnabled = (getgenv().MM2AutoKill == true) end
    if getgenv().MM2AutoGrabGun == nil then getgenv().MM2AutoGrabGun = Config.AutoGrabGunEnabled else Config.AutoGrabGunEnabled = (getgenv().MM2AutoGrabGun == true) end
    if getgenv().MM2AvoidMurderer == nil then getgenv().MM2AvoidMurderer = Config.AvoidMurdererEnabled else Config.AvoidMurdererEnabled = (getgenv().MM2AvoidMurderer == true) end
    if getgenv().MM2AntiAfk == nil then getgenv().MM2AntiAfk = Config.AntiAfkEnabled else Config.AntiAfkEnabled = (getgenv().MM2AntiAfk == true) end
    if getgenv().MM2SilentAim == nil then getgenv().MM2SilentAim = Config.SilentAimEnabled else Config.SilentAimEnabled = (getgenv().MM2SilentAim == true) end
end

local activeTween: Tween? = nil
local loopStarted = false
local idledConn: RBXScriptConnection? = nil
local lastAfkPulse = 0
local lastGunScan = 0
local collectedCoinsCount = 0
local isMinimized = false

local silentHookActive = false
local origWorkspaceRaycast: any = nil
local origFindPartOnRay: any = nil
local origFindPartOnRayIgnore: any = nil
local origFindPartOnRayWhitelist: any = nil

local statusLabel: TextLabel? = nil
local coinBtn: TextButton? = nil
local espBtn: TextButton? = nil
local gunEspBtn: TextButton? = nil
local killBtn: TextButton? = nil
local gunBtn: TextButton? = nil
local avoidBtn: TextButton? = nil
local afkBtn: TextButton? = nil
local silentBtn: TextButton? = nil
local speedLabel: TextLabel? = nil

local espHighlights: { [Player]: Highlight } = {}
local espConnections: { RBXScriptConnection } = {}
local gunDropHighlights: { [Instance]: Highlight } = {}
local queuedGunParts: { BasePart } = {}

local function setStatus(msg: string)
    if statusLabel and statusLabel.Parent then
        statusLabel.Text = string.format("Status [%d]: %s", collectedCoinsCount, tostring(msg))
    end
end

local function styleToggle(btn: TextButton?, active: boolean, activeText: string, offText: string)
    if btn and btn.Parent then
        btn.Text = active and activeText or offText
        btn.BackgroundColor3 = active and Color3.fromRGB(46, 125, 50) or Color3.fromRGB(130, 48, 48)
    end
end

local function syncGlobalsAndButtons()
    styleToggle(coinBtn, Config.CoinFarmEnabled, "Coins: ON", "Coins: OFF")
    styleToggle(espBtn, Config.EspEnabled, "ESP Papeis: ON", "ESP Papeis: OFF")
    styleToggle(gunEspBtn, Config.GunDropEspEnabled, "ESP GunDrop: ON", "ESP GunDrop: OFF")
    styleToggle(killBtn, Config.AutoKillEnabled, "Auto Kill: ON", "Auto Kill: OFF")
    styleToggle(gunBtn, Config.AutoGrabGunEnabled, "Grab Gun: ON", "Grab Gun: OFF")
    styleToggle(avoidBtn, Config.AvoidMurdererEnabled, "Evitar Murder: ON", "Evitar Murder: OFF")
    styleToggle(afkBtn, Config.AntiAfkEnabled, "Anti-AFK: ON", "Anti-AFK: OFF")
    styleToggle(silentBtn, Config.SilentAimEnabled, "Silent Aim: ON", "Silent Aim: OFF")

    if getgenv then
        getgenv().MM2CoinFarm = Config.CoinFarmEnabled
        getgenv().MM2Esp = Config.EspEnabled
        getgenv().MM2GunDropEsp = Config.GunDropEspEnabled
        getgenv().MM2AutoKill = Config.AutoKillEnabled
        getgenv().MM2AutoGrabGun = Config.AutoGrabGunEnabled
        getgenv().MM2AvoidMurderer = Config.AvoidMurdererEnabled
        getgenv().MM2AntiAfk = Config.AntiAfkEnabled
        getgenv().MM2SilentAim = Config.SilentAimEnabled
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
        return Color3.fromRGB(220, 45, 45)
    elseif role == "Sheriff" then
        return Color3.fromRGB(45, 130, 245)
    end
    return Color3.fromRGB(60, 200, 110)
end

-- === ANTI-AFK ===
local function pulseAntiAfk()
    if not Config.AntiAfkEnabled then
        return
    end
    lastAfkPulse = os.clock()

    local cam = workspace.CurrentCamera
    if cam and cam.Parent then
        pcall(function()
            local cur = cam.CFrame
            cam.CFrame = cur * CFrame.Angles(0, math.rad(0.05), 0)
            RunService.Heartbeat:Wait()
            cam.CFrame = cur
        end)
    end

    if type(VirtualUser) == "table" and type(VirtualUser.CaptureController) == "function" and type(VirtualUser.ClickButton2) == "function" then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new(0, 0), workspace.CurrentCamera and workspace.CurrentCamera.CFrame or CFrame.new())
        end)
    end
end

local function setAntiAfkEnabled(state: boolean)
    Config.AntiAfkEnabled = state
    syncGlobalsAndButtons()

    if idledConn then
        pcall(function()
            idledConn:Disconnect()
        end)
        idledConn = nil
    end

    if state then
        idledConn = LocalPlayer.Idled:Connect(function()
            if Config.AntiAfkEnabled then
                pulseAntiAfk()
            end
        end)
        pulseAntiAfk()
    end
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

-- === SILENT AIM PARA SHERIFF (SEM __namecall HOOK) ===
local function getMurdererTargetPart(): BasePart?
    local bestPart: BasePart? = nil
    local bestDist = math.huge
    local _, myRoot = getCharacterParts(LocalPlayer)
    local origin = myRoot and myRoot.Position or nil

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and getPlayerRole(plr) == "Murderer" then
            local char, root, hum = getCharacterParts(plr)
            if char and root and hum and hum.Health > 0 then
                local head = char:FindFirstChild("Head")
                local part: BasePart? = (head and head:IsA("BasePart")) and head or root
                if part and part.Parent and isValidPos(part.Position) then
                    local dist = origin and (part.Position - origin).Magnitude or 0
                    if dist <= Config.MaxTargetDistance and dist < bestDist then
                        bestDist = dist
                        bestPart = part
                    end
                end
            end
        end
    end

    return bestPart
end

local function isHoldingGun(): boolean
    local char = LocalPlayer.Character
    if not char then
        return false
    end
    for _, item in ipairs(char:GetChildren()) do
        if item:IsA("Tool") then
            local n = string.lower(item.Name)
            if string.find(n, "gun", 1, true) or string.find(n, "revolver", 1, true) or string.find(n, "pistol", 1, true) then
                return true
            end
        end
    end
    return false
end

local function setSilentAimEnabled(state: boolean)
    Config.SilentAimEnabled = state
    syncGlobalsAndButtons()

    if state and not silentHookActive then
        origWorkspaceRaycast = origWorkspaceRaycast or workspace.Raycast
        origFindPartOnRay = origFindPartOnRay or workspace.FindPartOnRay
        origFindPartOnRayIgnore = origFindPartOnRayIgnore or workspace.FindPartOnRayWithIgnoreList
        origFindPartOnRayWhitelist = origFindPartOnRayWhitelist or workspace.FindPartOnRayWithWhitelist

        pcall(function()
            if origWorkspaceRaycast then
                workspace.Raycast = function(self: Instance, origin: Vector3, direction: Vector3, params: RaycastParams?)
                    if Config.SilentAimEnabled and self == workspace and isHoldingGun() then
                        local target = getMurdererTargetPart()
                        if target and target.Parent and isValidPos(origin) and isValidPos(target.Position) then
                            local delta = target.Position - origin
                            if delta.Magnitude > 0.01 then
                                local len = math.max(direction.Magnitude, delta.Magnitude + 4)
                                direction = delta.Unit * len
                            end
                        end
                    end
                    return origWorkspaceRaycast(self, origin, direction, params)
                end
            end

            if origFindPartOnRay then
                workspace.FindPartOnRay = function(self: Instance, ray: Ray, ...)
                    if Config.SilentAimEnabled and self == workspace and isHoldingGun() and typeof(ray) == "Ray" then
                        local target = getMurdererTargetPart()
                        if target and target.Parent and isValidPos(ray.Origin) and isValidPos(target.Position) then
                            local delta = target.Position - ray.Origin
                            if delta.Magnitude > 0.01 then
                                local len = math.max(ray.Direction.Magnitude, delta.Magnitude + 4)
                                ray = Ray.new(ray.Origin, delta.Unit * len)
                            end
                        end
                    end
                    return origFindPartOnRay(self, ray, ...)
                end
            end

            if origFindPartOnRayIgnore then
                workspace.FindPartOnRayWithIgnoreList = function(self: Instance, ray: Ray, ...)
                    if Config.SilentAimEnabled and self == workspace and isHoldingGun() and typeof(ray) == "Ray" then
                        local target = getMurdererTargetPart()
                        if target and target.Parent and isValidPos(ray.Origin) and isValidPos(target.Position) then
                            local delta = target.Position - ray.Origin
                            if delta.Magnitude > 0.01 then
                                local len = math.max(ray.Direction.Magnitude, delta.Magnitude + 4)
                                ray = Ray.new(ray.Origin, delta.Unit * len)
                            end
                        end
                    end
                    return origFindPartOnRayIgnore(self, ray, ...)
                end
            end

            if origFindPartOnRayWhitelist then
                workspace.FindPartOnRayWithWhitelist = function(self: Instance, ray: Ray, ...)
                    if Config.SilentAimEnabled and self == workspace and isHoldingGun() and typeof(ray) == "Ray" then
                        local target = getMurdererTargetPart()
                        if target and target.Parent and isValidPos(ray.Origin) and isValidPos(target.Position) then
                            local delta = target.Position - ray.Origin
                            if delta.Magnitude > 0.01 then
                                local len = math.max(ray.Direction.Magnitude, delta.Magnitude + 4)
                                ray = Ray.new(ray.Origin, delta.Unit * len)
                            end
                        end
                    end
                    return origFindPartOnRayWhitelist(self, ray, ...)
                end
            end

            silentHookActive = true
        end)
    elseif not state and silentHookActive then
        pcall(function()
            if origWorkspaceRaycast then workspace.Raycast = origWorkspaceRaycast end
            if origFindPartOnRay then workspace.FindPartOnRay = origFindPartOnRay end
            if origFindPartOnRayIgnore then workspace.FindPartOnRayWithIgnoreList = origFindPartOnRayIgnore end
            if origFindPartOnRayWhitelist then workspace.FindPartOnRayWithWhitelist = origFindPartOnRayWhitelist end
        end)
        silentHookActive = false
    end
end

-- === EVITAR MURDERER NO COIN FARM ===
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

-- === COIN FARM ===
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

-- === AUTO GRAB GUN (OTIMIZADO SEM VARRER WORKSPACE INTEIRO A TODO CICLO) ===
local function isPartInsideAnyCharacter(inst: Instance): boolean
    for _, plr in ipairs(Players:GetPlayers()) do
        local char = plr.Character
        if char and inst:IsDescendantOf(char) then
            return true
        end
    end
    return false
end

local function resolveGunDropPart(inst: Instance): BasePart?
    if not inst or not inst.Parent then
        return nil
    end

    local nameLower = string.lower(inst.Name)
    if inst.Name ~= "GunDrop" and not string.find(nameLower, "gundrop", 1, true) then
        return nil
    end

    if isPartInsideAnyCharacter(inst) then
        return nil
    end

    if inst:IsA("BasePart") then
        return inst
    elseif inst:IsA("Model") then
        local primary = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
        if primary and primary:IsA("BasePart") then
            return primary
        end
    elseif inst:IsA("Tool") then
        local handle = inst:FindFirstChild("Handle")
        if handle and handle:IsA("BasePart") then
            return handle
        end
        return inst:FindFirstChildWhichIsA("BasePart", true)
    end

    return nil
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

local function findActiveDroppedGun(rootPos: Vector3): BasePart?
    while #queuedGunParts > 0 do
        local candidate = table.remove(queuedGunParts, 1)
        if candidate and candidate.Parent and isValidPos(candidate.Position) then
            if (candidate.Position - rootPos).Magnitude <= Config.MaxTargetDistance then
                return candidate
            end
        end
    end

    local now = os.clock()
    if (now - lastGunScan) < Config.GunScanInterval then
        return nil
    end
    lastGunScan = now

    for _, child in ipairs(workspace:GetChildren()) do
        if child.Name ~= "Lobby" then
            local directDrop = resolveGunDropPart(child)
            if directDrop and isValidPos(directDrop.Position) then
                if (directDrop.Position - rootPos).Magnitude <= Config.MaxTargetDistance then
                    return directDrop
                end
            end

            for _, sub in ipairs(child:GetChildren()) do
                local subDrop = resolveGunDropPart(sub)
                if subDrop and isValidPos(subDrop.Position) then
                    if (subDrop.Position - rootPos).Magnitude <= Config.MaxTargetDistance then
                        return subDrop
                    end
                end
            end
        end
    end

    return nil
end

local function clearGunDropEsp()
    for inst, hl in pairs(gunDropHighlights) do
        pcall(function()
            hl:Destroy()
        end)
        gunDropHighlights[inst] = nil
    end
end

local function refreshGunDropEsp()
    clearGunDropEsp()
    if not Config.GunDropEspEnabled then
        return
    end

    for _, child in ipairs(workspace:GetChildren()) do
        if child.Name ~= "Lobby" then
            local targetsToCheck = { child }
            for _, sub in ipairs(child:GetChildren()) do
                table.insert(targetsToCheck, sub)
            end
            for _, inst in ipairs(targetsToCheck) do
                local dropPart = resolveGunDropPart(inst)
                if dropPart and dropPart.Parent then
                    local adorneeTarget: Instance = inst:IsA("Model") and inst or dropPart
                    if not gunDropHighlights[adorneeTarget] then
                        local hl = Instance.new("Highlight")
                        hl.Name = "MM2GunDropHighlight"
                        hl.Adornee = adorneeTarget
                        hl.FillColor = Color3.fromRGB(255, 200, 30)
                        hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                        hl.FillTransparency = 0.35
                        hl.OutlineTransparency = 0.05
                        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                        local ok = pcall(function()
                            hl.Parent = adorneeTarget
                        end)
                        if ok then
                            gunDropHighlights[adorneeTarget] = hl
                        end
                    end
                end
            end
        end
    end
end

workspace.DescendantAdded:Connect(function(desc)
    if not Config.AutoGrabGunEnabled and not Config.GunDropEspEnabled then
        return
    end
    local nameLower = string.lower(desc.Name)
    if desc.Name == "GunDrop" or string.find(nameLower, "gundrop", 1, true) then
        local part = resolveGunDropPart(desc)
        if part then
            if Config.AutoGrabGunEnabled then
                enqueueGunPart(part)
            end
            if Config.GunDropEspEnabled then
                refreshGunDropEsp()
            end
        end
    end
end)

-- === AUTO KILL / KILL ALL ===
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

local function findNextKillTarget(myRootPos: Vector3): (Player?, BasePart?)
    local bestPlr: Player? = nil
    local bestRoot: BasePart? = nil
    local bestDist = math.huge

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local _, tRoot, tHum = getCharacterParts(plr)
            if tRoot and tHum and tHum.Health > 0 and isValidPos(tRoot.Position) then
                local dist = (tRoot.Position - myRootPos).Magnitude
                if dist <= Config.MaxTargetDistance and dist < bestDist then
                    bestDist = dist
                    bestPlr = plr
                    bestRoot = tRoot
                end
            end
        end
    end

    return bestPlr, bestRoot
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

-- === UI ===
local function getUiParent(): Instance
    local okCore, core = pcall(function() return CoreGui end)
    if okCore and core then
        local testOk = pcall(function()
            local f = Instance.new("Folder")
            f.Name = "_DeltaMultiProbe"
            f.Parent = core
            f:Destroy()
        end)
        if testOk then return core end
    end

    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
    return playerGui or workspace
end

local function createPanel()
    local parentTarget = getUiParent()
    local existing = parentTarget:FindFirstChild("MM2MultiToolPanel")
    if existing and existing:IsA("ScreenGui") then
        existing:Destroy()
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "MM2MultiToolPanel"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local fullSize = UDim2.new(0, 276, 0, 356)
    local miniSize = UDim2.new(0, 276, 0, 32)

    local frame = Instance.new("Frame")
    frame.Name = "MainFrame"
    frame.Size = fullSize
    frame.Position = UDim2.new(0.5, -138, 0.14, 0)
    frame.BackgroundColor3 = Color3.fromRGB(22, 24, 28)
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Draggable = true
    frame.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = frame

    local body = Instance.new("Frame")
    body.Name = "Body"
    body.Size = UDim2.new(1, 0, 1, -32)
    body.Position = UDim2.new(0, 0, 0, 32)
    body.BackgroundTransparency = 1
    body.Parent = frame

    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 32)
    header.BackgroundColor3 = Color3.fromRGB(32, 35, 41)
    header.BorderSizePixel = 0
    header.Parent = frame

    local headerCorner = Instance.new("UICorner")
    headerCorner.CornerRadius = UDim.new(0, 8)
    headerCorner.Parent = header

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -66, 1, 0)
    title.Position = UDim2.new(0, 10, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "MM2 Multi Tool"
    title.TextColor3 = Color3.fromRGB(240, 244, 248)
    title.TextSize = 13
    title.Font = Enum.Font.GothamBold
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    local minBtn = Instance.new("TextButton")
    minBtn.Size = UDim2.new(0, 24, 0, 22)
    minBtn.Position = UDim2.new(1, -56, 0.5, -11)
    minBtn.BackgroundColor3 = Color3.fromRGB(65, 72, 85)
    minBtn.Text = "-"
    minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    minBtn.TextSize = 13
    minBtn.Font = Enum.Font.GothamBold
    minBtn.Parent = header

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 24, 0, 22)
    closeBtn.Position = UDim2.new(1, -30, 0.5, -11)
    closeBtn.BackgroundColor3 = Color3.fromRGB(150, 45, 45)
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.TextSize = 11
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.Parent = header

    local function makeBtn(name: string, yPos: number, text: string): TextButton
        local b = Instance.new("TextButton")
        b.Name = name
        b.Size = UDim2.new(1, -20, 0, 26)
        b.Position = UDim2.new(0, 10, 0, yPos)
        b.BackgroundColor3 = Color3.fromRGB(130, 48, 48)
        b.Text = text
        b.TextColor3 = Color3.fromRGB(255, 255, 255)
        b.TextSize = 12
        b.Font = Enum.Font.GothamBold
        b.Parent = body
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 6)
        c.Parent = b
        return b
    end

    local bCoin = makeBtn("CoinBtn", 6, "Coins: OFF")
    local bEsp = makeBtn("EspBtn", 36, "ESP Papeis: OFF")
    local bGunEsp = makeBtn("GunEspBtn", 66, "ESP GunDrop: OFF")
    local bKill = makeBtn("KillBtn", 96, "Auto Kill: OFF")
    local bGun = makeBtn("GunBtn", 126, "Grab Gun: OFF")
    local bAvoid = makeBtn("AvoidBtn", 156, "Evitar Murder: OFF")
    local bAfk = makeBtn("AfkBtn", 186, "Anti-AFK: OFF")
    local bSilent = makeBtn("SilentBtn", 216, "Silent Aim: OFF")

    local spdDown = Instance.new("TextButton")
    spdDown.Size = UDim2.new(0, 32, 0, 24)
    spdDown.Position = UDim2.new(0, 10, 0, 248)
    spdDown.BackgroundColor3 = Color3.fromRGB(55, 60, 70)
    spdDown.Text = "-"
    spdDown.TextColor3 = Color3.fromRGB(255, 255, 255)
    spdDown.TextSize = 14
    spdDown.Font = Enum.Font.GothamBold
    spdDown.Parent = body

    local spdUp = Instance.new("TextButton")
    spdUp.Size = UDim2.new(0, 32, 0, 24)
    spdUp.Position = UDim2.new(1, -42, 0, 248)
    spdUp.BackgroundColor3 = Color3.fromRGB(55, 60, 70)
    spdUp.Text = "+"
    spdUp.TextColor3 = Color3.fromRGB(255, 255, 255)
    spdUp.TextSize = 14
    spdUp.Font = Enum.Font.GothamBold
    spdUp.Parent = body

    local spdLbl = Instance.new("TextLabel")
    spdLbl.Size = UDim2.new(1, -92, 0, 24)
    spdLbl.Position = UDim2.new(0, 46, 0, 248)
    spdLbl.BackgroundTransparency = 1
    spdLbl.Text = "Velocidade: " .. tostring(Config.MoveSpeed)
    spdLbl.TextColor3 = Color3.fromRGB(215, 225, 235)
    spdLbl.TextSize = 11
    spdLbl.Font = Enum.Font.Gotham
    spdLbl.Parent = body

    local stLbl = Instance.new("TextLabel")
    stLbl.Size = UDim2.new(1, -20, 0, 34)
    stLbl.Position = UDim2.new(0, 10, 0, 276)
    stLbl.BackgroundTransparency = 1
    stLbl.Text = "Status [0]: pronto"
    stLbl.TextColor3 = Color3.fromRGB(165, 175, 190)
    stLbl.TextSize = 11
    stLbl.Font = Enum.Font.Gotham
    stLbl.TextXAlignment = Enum.TextXAlignment.Left
    stLbl.TextWrapped = true
    stLbl.Parent = body

    bCoin.MouseButton1Click:Connect(function()
        Config.CoinFarmEnabled = not Config.CoinFarmEnabled
        syncGlobalsAndButtons()
        if not Config.CoinFarmEnabled then cancelActiveTween() end
    end)

    bEsp.MouseButton1Click:Connect(function()
        setEspEnabled(not Config.EspEnabled)
    end)

    bGunEsp.MouseButton1Click:Connect(function()
        Config.GunDropEspEnabled = not Config.GunDropEspEnabled
        syncGlobalsAndButtons()
        refreshGunDropEsp()
    end)

    bKill.MouseButton1Click:Connect(function()
        Config.AutoKillEnabled = not Config.AutoKillEnabled
        syncGlobalsAndButtons()
        if not Config.AutoKillEnabled then cancelActiveTween() end
    end)

    bGun.MouseButton1Click:Connect(function()
        Config.AutoGrabGunEnabled = not Config.AutoGrabGunEnabled
        syncGlobalsAndButtons()
    end)

    bAvoid.MouseButton1Click:Connect(function()
        Config.AvoidMurdererEnabled = not Config.AvoidMurdererEnabled
        syncGlobalsAndButtons()
    end)

    bAfk.MouseButton1Click:Connect(function()
        setAntiAfkEnabled(not Config.AntiAfkEnabled)
    end)

    bSilent.MouseButton1Click:Connect(function()
        setSilentAimEnabled(not Config.SilentAimEnabled)
    end)

    spdDown.MouseButton1Click:Connect(function()
        Config.MoveSpeed = math.max(12, Config.MoveSpeed - 4)
        spdLbl.Text = "Velocidade: " .. tostring(Config.MoveSpeed)
    end)

    spdUp.MouseButton1Click:Connect(function()
        Config.MoveSpeed = math.min(90, Config.MoveSpeed + 4)
        spdLbl.Text = "Velocidade: " .. tostring(Config.MoveSpeed)
    end)

    minBtn.MouseButton1Click:Connect(function()
        isMinimized = not isMinimized
        body.Visible = not isMinimized
        frame.Size = isMinimized and miniSize or fullSize
        minBtn.Text = isMinimized and "+" or "-"
    end)

    closeBtn.MouseButton1Click:Connect(function()
        Config.CoinFarmEnabled = false
        Config.AutoKillEnabled = false
        Config.AutoGrabGunEnabled = false
        Config.GunDropEspEnabled = false
        Config.AvoidMurdererEnabled = false
        setSilentAimEnabled(false)
        setAntiAfkEnabled(false)
        setEspEnabled(false)
        clearGunDropEsp()
        cancelActiveTween()
        gui:Destroy()
    end)

    local mounted = pcall(function() gui.Parent = parentTarget end)
    if not mounted then
        local fallback = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
        if fallback then gui.Parent = fallback end
    end

    coinBtn = bCoin
    espBtn = bEsp
    gunEspBtn = bGunEsp
    killBtn = bKill
    gunBtn = bGun
    avoidBtn = bAvoid
    afkBtn = bAfk
    silentBtn = bSilent
    speedLabel = spdLbl
    statusLabel = stLbl

    syncGlobalsAndButtons()
    if Config.SilentAimEnabled then
        setSilentAimEnabled(true)
    end
    if Config.AntiAfkEnabled then
        setAntiAfkEnabled(true)
    end
    if Config.EspEnabled then
        setEspEnabled(true)
    end
    if Config.GunDropEspEnabled then
        refreshGunDropEsp()
    end
end

createPanel()

task.spawn(function()
    if loopStarted then
        return
    end
    loopStarted = true

    local espAccum = 0
    local gunEspAccum = 0

    while true do
        local dt = RunService.Heartbeat:Wait()

        if Config.AntiAfkEnabled and (os.clock() - lastAfkPulse) >= Config.AntiAfkPulseInterval then
            pulseAntiAfk()
        end

        if Config.EspEnabled then
            espAccum += dt
            if espAccum >= 0.35 then
                espAccum = 0
                refreshAllEsp()
            end
        end

        if Config.GunDropEspEnabled then
            gunEspAccum += dt
            if gunEspAccum >= 0.6 then
                gunEspAccum = 0
                refreshGunDropEsp()
            end
        end

        local _, rootPart, _ = getCharacterParts(LocalPlayer)
        if not rootPart then
            if Config.CoinFarmEnabled or Config.AutoKillEnabled or Config.AutoGrabGunEnabled then
                setStatus("aguardando personagem...")
            end
            task.wait(0.25)
            continue
                        end

        if Config.AutoGrabGunEnabled then
            local gunPart = findActiveDroppedGun(rootPart.Position)
            if gunPart and gunPart.Parent then
                setStatus("arma encontrada, indo pegar...")
                moveToPosition(rootPart, gunPart.Position, function()
                    return Config.AutoGrabGunEnabled and gunPart.Parent ~= nil
                end)
                local _, curRoot = getCharacterParts(LocalPlayer)
                if curRoot and gunPart and gunPart.Parent then
                    triggerTouch(curRoot, gunPart)
                end
                task.wait(0.05)
                continue
            end
        end

        if Config.AutoKillEnabled then
            local knife = equipKnifeIfPresent()
            local targetPlr, targetRoot = findNextKillTarget(rootPart.Position)
            if targetPlr and targetRoot then
                setStatus("atacando " .. targetPlr.Name .. "...")
                moveToPosition(rootPart, targetRoot.Position, function()
                    return Config.AutoKillEnabled and targetRoot.Parent ~= nil
                end)
                local _, curRoot = getCharacterParts(LocalPlayer)
                if curRoot and targetRoot.Parent then
                    performKnifeHit(curRoot, targetRoot, knife)
                end
                task.wait(Config.KillStepDelay)
                continue
            else
                setStatus("sem alvos vivos para Auto Kill")
            end
        end

        if Config.CoinFarmEnabled then
            if isMurdererNear(rootPart.Position) then
                setStatus("Murderer perto — pausado")
                task.wait(0.25)
                continue
            end

            local coinPart, touch, totalCoins = findNearestCoin(rootPart.Position)
            if coinPart and coinPart.Parent then
                setStatus(string.format("coletando moeda (%d no mapa)", totalCoins))
                moveToPosition(rootPart, coinPart.Position, function()
                    if not Config.CoinFarmEnabled or Config.AutoGrabGunEnabled or not coinPart.Parent then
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

        if Config.AntiAfkEnabled then
            setStatus("Anti-AFK ativo em espera")
        elseif not Config.CoinFarmEnabled and not Config.AutoKillEnabled and not Config.AutoGrabGunEnabled then
            setStatus("pronto")
        end
    end
end)

 
