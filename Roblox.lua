-- mm2_multitool.lua
-- Painel unificado para MM2 via Delta:
--   1) Coin Farm (Workspace.<Mapa>.CoinContainer.Coin_Server)
--   2) ESP de Papeis (Murderer / Sheriff / Innocent via Knife e Gun)
--   3) Auto Kill / Kill All (quando equipado com Knife)
--   4) Auto Grab Gun (vai ate a arma dropada assim que aparecer no workspace)
--   5) Silent Aim Sheriff (mira no Murderer ao atirar; depende do fluxo da Gun na build atual)

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local Config = {
    CoinFarmEnabled = false,
    EspEnabled = false,
    AutoKillEnabled = false,
    AutoGrabGunEnabled = false,
    SilentAimEnabled = false,

    MoveSpeed = 32,
    ArriveDistance = 4.2,
    MaxTargetDistance = 700,
    SilentAimMaxFov = 360,     -- 360 = ignora limite de angulo na tela e pega o Murderer valido
    TouchCooldown = 0.08,
    KillStepDelay = 0.22,
}

if getgenv then
    if getgenv().MM2CoinFarm == nil then getgenv().MM2CoinFarm = Config.CoinFarmEnabled else Config.CoinFarmEnabled = (getgenv().MM2CoinFarm == true) end
    if getgenv().MM2Esp == nil then getgenv().MM2Esp = Config.EspEnabled else Config.EspEnabled = (getgenv().MM2Esp == true) end
    if getgenv().MM2AutoKill == nil then getgenv().MM2AutoKill = Config.AutoKillEnabled else Config.AutoKillEnabled = (getgenv().MM2AutoKill == true) end
    if getgenv().MM2AutoGrabGun == nil then getgenv().MM2AutoGrabGun = Config.AutoGrabGunEnabled else Config.AutoGrabGunEnabled = (getgenv().MM2AutoGrabGun == true) end
    if getgenv().MM2SilentAim == nil then getgenv().MM2SilentAim = Config.SilentAimEnabled else Config.SilentAimEnabled = (getgenv().MM2SilentAim == true) end
end

local activeTween: Tween? = nil
local loopStarted = false
local namecallHookInstalled = false

local statusLabel: TextLabel? = nil
local coinBtn: TextButton? = nil
local espBtn: TextButton? = nil
local killBtn: TextButton? = nil
local gunBtn: TextButton? = nil
local silentBtn: TextButton? = nil
local speedLabel: TextLabel? = nil

local espHighlights: { [Player]: Highlight } = {}
local espConnections: { RBXScriptConnection } = {}
local queuedGunParts: { BasePart } = {}

local function setStatus(msg: string)
    if statusLabel and statusLabel.Parent then
        statusLabel.Text = "Status: " .. tostring(msg)
    end
end

local function styleToggle(btn: TextButton?, active: boolean, activeText: string, offText: string)
    if btn and btn.Parent then
        btn.Text = active and activeText or offText
        btn.BackgroundColor3 = active and Color3.fromRGB(46, 125, 50) or Color3.fromRGB(130, 48, 48)
    end
end

local function syncButtons()
    styleToggle(coinBtn, Config.CoinFarmEnabled, "Coins: ON", "Coins: OFF")
    styleToggle(espBtn, Config.EspEnabled, "ESP Papeis: ON", "ESP Papeis: OFF")
    styleToggle(killBtn, Config.AutoKillEnabled, "Auto Kill: ON", "Auto Kill: OFF")
    styleToggle(gunBtn, Config.AutoGrabGunEnabled, "Grab Gun: ON", "Grab Gun: OFF")
    styleToggle(silentBtn, Config.SilentAimEnabled, "Silent Aim: ON", "Silent Aim: OFF")
    if getgenv then
        getgenv().MM2CoinFarm = Config.CoinFarmEnabled
        getgenv().MM2Esp = Config.EspEnabled
        getgenv().MM2AutoKill = Config.AutoKillEnabled
        getgenv().MM2AutoGrabGun = Config.AutoGrabGunEnabled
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
    syncButtons()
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

-- === SILENT AIM (SHERIFF -> MURDERER) ===
local function getMurdererAimPart(): BasePart?
    local bestPart: BasePart? = nil
    local bestDist = math.huge
    local _, myRoot = getCharacterParts(LocalPlayer)
    local origin = myRoot and myRoot.Position or nil

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and getPlayerRole(plr) == "Murderer" then
            local char, root, hum = getCharacterParts(plr)
            if char and root and hum and hum.Health > 0 then
                local head = char:FindFirstChild("Head")
                local aimPart: BasePart? = (head and head:IsA("BasePart")) and head or root
                if aimPart and aimPart.Parent and isValidPos(aimPart.Position) then
                    local dist = origin and (aimPart.Position - origin).Magnitude or 0
                    if dist <= Config.MaxTargetDistance and dist < bestDist then
                        bestDist = dist
                        bestPart = aimPart
                    end
                end
            end
        end
    end

    return bestPart
end

local function sanitizeArgForTarget(arg: any, targetPos: Vector3, originPos: Vector3?): any
    local t = typeof(arg)
    if t == "Vector3" then
        if originPos and (arg - originPos).Magnitude > 2.0 then
            return targetPos
        end
        return arg
    elseif t == "CFrame" then
        if originPos and (arg.Position - originPos).Magnitude > 2.0 then
            return CFrame.lookAt(arg.Position, targetPos)
        end
        return arg
    end
    return arg
end

local function installNamecallHook()
    if namecallHookInstalled then
        return
    end
    if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then
        return
    end

    local ok = pcall(function()
        local oldNamecall: any = nil
        oldNamecall = hookmetamethod(game, "__namecall", function(self: any, ...: any)
            if Config.SilentAimEnabled and not checkcaller() then
                local method = getnamecallmethod()
                local targetPart = getMurdererAimPart()
                if targetPart and targetPart.Parent then
                    local targetPos = targetPart.Position
                    local _, myRoot = getCharacterParts(LocalPlayer)
                    local originPos = myRoot and myRoot.Position or nil

                    if method == "Raycast" and self == workspace then
                        local args = { ... }
                        if #args >= 2 and typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
                            local rayOrigin: Vector3 = args[1]
                            local rayDir: Vector3 = args[2]
                            local desiredDir = (targetPos - rayOrigin)
                            if desiredDir.Magnitude > 0.001 then
                                args[2] = desiredDir.Unit * math.max(rayDir.Magnitude, desiredDir.Magnitude)
                                return oldNamecall(self, table.unpack(args))
                            end
                        end
                    elseif method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" or method == "FindPartOnRayWithWhitelist" then
                        local args = { ... }
                        if #args >= 1 and typeof(args[1]) == "Ray" then
                            local r: Ray = args[1]
                            local desiredDir = (targetPos - r.Origin)
                            if desiredDir.Magnitude > 0.001 then
                                args[1] = Ray.new(r.Origin, desiredDir.Unit * math.max(r.Direction.Magnitude, desiredDir.Magnitude))
                                return oldNamecall(self, table.unpack(args))
                            end
                        end
                    elseif (method == "FireServer" or method == "InvokeServer") and typeof(self) == "Instance" then
                        if self:IsA("RemoteEvent") or self:IsA("RemoteFunction") then
                            local args = { ... }
                            local changed = false
                            for i = 1, #args do
                                local updated = sanitizeArgForTarget(args[i], targetPos, originPos)
                                if updated ~= args[i] then
                                    args[i] = updated
                                    changed = true
                                end
                            end
                            if changed then
                                return oldNamecall(self, table.unpack(args))
                            end
                        end
                    end
                end
            end
            return oldNamecall(self, ...)
        end)
        namecallHookInstalled = true
    end)

    if not ok then
        namecallHookInstalled = false
    end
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

-- === AUTO GRAB GUN ===
local function isDroppedGunCandidate(inst: Instance): BasePart?
    if not inst or not inst.Parent then
        return nil
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr.Character and inst:IsDescendantOf(plr.Character) then
            return nil
        end
    end

    local nameLower = string.lower(inst.Name)
    local isDropName = (inst.Name == "GunDrop") or string.find(nameLower, "gundrop", 1, true) ~= nil

    if isDropName then
        if inst:IsA("BasePart") then
            return inst
        elseif inst:IsA("Model") then
            local p = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
            if p then return p end
        elseif inst:IsA("Tool") then
            local handle = inst:FindFirstChild("Handle")
            if handle and handle:IsA("BasePart") then
                return handle
            end
            return inst:FindFirstChildWhichIsA("BasePart", true)
        end
    end

    return nil
end

local function enqueueGunPart(part: BasePart?)
    if not part or not part.Parent then
        return
    end
    for _, existing in ipairs(queuedGunParts) do
        if existing == part then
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

    for _, desc in ipairs(workspace:GetDescendants()) do
        local part = isDroppedGunCandidate(desc)
        if part and part.Parent and isValidPos(part.Position) then
            if (part.Position - rootPos).Magnitude <= Config.MaxTargetDistance then
                return part
            end
        end
    end

    return nil
end

workspace.DescendantAdded:Connect(function(desc)
    if not Config.AutoGrabGunEnabled then
        return
    end
    local part = isDroppedGunCandidate(desc)
    if part then
        enqueueGunPart(part)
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

    local frame = Instance.new("Frame")
    frame.Name = "MainFrame"
    frame.Size = UDim2.new(0, 276, 0, 268)
    frame.Position = UDim2.new(0.5, -138, 0.18, 0)
    frame.BackgroundColor3 = Color3.fromRGB(22, 24, 28)
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Draggable = true
    frame.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = frame

    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 32)
    header.BackgroundColor3 = Color3.fromRGB(32, 35, 41)
    header.BorderSizePixel = 0
    header.Parent = frame

    local headerCorner = Instance.new("UICorner")
    headerCorner.CornerRadius = UDim.new(0, 8)
    headerCorner.Parent = header

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -40, 1, 0)
    title.Position = UDim2.new(0, 10, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "MM2 Multi Tool"
    title.TextColor3 = Color3.fromRGB(240, 244, 248)
    title.TextSize = 13
    title.Font = Enum.Font.GothamBold
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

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
        b.Size = UDim2.new(1, -20, 0, 28)
        b.Position = UDim2.new(0, 10, 0, yPos)
        b.BackgroundColor3 = Color3.fromRGB(130, 48, 48)
        b.Text = text
        b.TextColor3 = Color3.fromRGB(255, 255, 255)
        b.TextSize = 12
        b.Font = Enum.Font.GothamBold
        b.Parent = frame
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 6)
        c.Parent = b
        return b
    end

    local bCoin = makeBtn("CoinBtn", 38, "Coins: OFF")
    local bEsp = makeBtn("EspBtn", 70, "ESP Papeis: OFF")
    local bKill = makeBtn("KillBtn", 102, "Auto Kill: OFF")
    local bGun = makeBtn("GunBtn", 134, "Grab Gun: OFF")
    local bSilent = makeBtn("SilentBtn", 166, "Silent Aim: OFF")

    local spdDown = Instance.new("TextButton")
    spdDown.Size = UDim2.new(0, 32, 0, 24)
    spdDown.Position = UDim2.new(0, 10, 0, 200)
    spdDown.BackgroundColor3 = Color3.fromRGB(55, 60, 70)
    spdDown.Text = "-"
    spdDown.TextColor3 = Color3.fromRGB(255, 255, 255)
    spdDown.TextSize = 14
    spdDown.Font = Enum.Font.GothamBold
    spdDown.Parent = frame

    local spdUp = Instance.new("TextButton")
    spdUp.Size = UDim2.new(0, 32, 0, 24)
    spdUp.Position = UDim2.new(1, -42, 0, 200)
    spdUp.BackgroundColor3 = Color3.fromRGB(55, 60, 70)
    spdUp.Text = "+"
    spdUp.TextColor3 = Color3.fromRGB(255, 255, 255)
    spdUp.TextSize = 14
    spdUp.Font = Enum.Font.GothamBold
    spdUp.Parent = frame

    local spdLbl = Instance.new("TextLabel")
    spdLbl.Size = UDim2.new(1, -92, 0, 24)
    spdLbl.Position = UDim2.new(0, 46, 0, 200)
    spdLbl.BackgroundTransparency = 1
    spdLbl.Text = "Velocidade: " .. tostring(Config.MoveSpeed)
    spdLbl.TextColor3 = Color3.fromRGB(215, 225, 235)
    spdLbl.TextSize = 11
    spdLbl.Font = Enum.Font.Gotham
    spdLbl.Parent = frame

    local stLbl = Instance.new("TextLabel")
    stLbl.Size = UDim2.new(1, -20, 0, 28)
    stLbl.Position = UDim2.new(0, 10, 0, 230)
    stLbl.BackgroundTransparency = 1
    stLbl.Text = "Status: pronto"
    stLbl.TextColor3 = Color3.fromRGB(165, 175, 190)
    stLbl.TextSize = 11
    stLbl.Font = Enum.Font.Gotham
    stLbl.TextXAlignment = Enum.TextXAlignment.Left
    stLbl.TextTruncate = Enum.TextTruncate.AtEnd
    stLbl.Parent = frame

    bCoin.MouseButton1Click:Connect(function()
        Config.CoinFarmEnabled = not Config.CoinFarmEnabled
        syncButtons()
        if not Config.CoinFarmEnabled then cancelActiveTween() end
    end)

    bEsp.MouseButton1Click:Connect(function()
        setEspEnabled(not Config.EspEnabled)
    end)

    bKill.MouseButton1Click:Connect(function()
        Config.AutoKillEnabled = not Config.AutoKillEnabled
        syncButtons()
        if not Config.AutoKillEnabled then cancelActiveTween() end
    end)

    bGun.MouseButton1Click:Connect(function()
        Config.AutoGrabGunEnabled = not Config.AutoGrabGunEnabled
        syncButtons()
    end)

    bSilent.MouseButton1Click:Connect(function()
        Config.SilentAimEnabled = not Config.SilentAimEnabled
        if Config.SilentAimEnabled then
            installNamecallHook()
        end
        syncButtons()
    end)
    spdDown.MouseButton1Click:Connect(function()
        Config.MoveSpeed = math.max(12, Config.MoveSpeed - 4)
        spdLbl.Text = "Velocidade: " .. tostring(Config.MoveSpeed)
    end)

    spdUp.MouseButton1Click:Connect(function()
        Config.MoveSpeed = math.min(90, Config.MoveSpeed + 4)
        spdLbl.Text = "Velocidade: " .. tostring(Config.MoveSpeed)
    end)

    closeBtn.MouseButton1Click:Connect(function()
        Config.CoinFarmEnabled = false
        Config.AutoKillEnabled = false
        Config.AutoGrabGunEnabled = false
        Config.SilentAimEnabled = false
        setEspEnabled(false)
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
    killBtn = bKill
    gunBtn = bGun
    silentBtn = bSilent
    speedLabel = spdLbl
    statusLabel = stLbl
    syncButtons()
    if Config.SilentAimEnabled then
        installNamecallHook()
    end
    if Config.EspEnabled then
        setEspEnabled(true)
    end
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

        if Config.EspEnabled then
            espAccum += dt
            if espAccum >= 0.35 then
                espAccum = 0
                refreshAllEsp()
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
                if gunPart and gunPart.Parent then
                    triggerTouch(rootPart, gunPart)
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
            local coinPart, touch, totalCoins = findNearestCoin(rootPart.Position)
            if coinPart and coinPart.Parent then
                setStatus(string.format("coletando moeda (%d no mapa)", totalCoins))
                moveToPosition(rootPart, coinPart.Position, function()
                    return Config.CoinFarmEnabled and not Config.AutoGrabGunEnabled and coinPart.Parent ~= nil
                end)
                local _, curRoot = getCharacterParts(LocalPlayer)
                if curRoot and coinPart.Parent then
                    triggerTouch(curRoot, coinPart)
                    if touch and touch.Parent and touch.Parent:IsA("BasePart") then
                        triggerTouch(curRoot, touch.Parent)
                    end
                end
                task.wait(Config.TouchCooldown)
                continue
            else
                setStatus("nenhuma moeda ativa no momento")
            end
        end

        if Config.SilentAimEnabled then
            local aimTarget = getMurdererAimPart()
            if aimTarget then
                setStatus("Silent Aim ativo -> alvo em " .. aimTarget:GetFullName())
            else
                setStatus("Silent Aim ativo (sem Murderer detectado)")
            end
        elseif not Config.CoinFarmEnabled and not Config.AutoKillEnabled and not Config.AutoGrabGunEnabled then
            setStatus("pronto")
        end
    end
end)
