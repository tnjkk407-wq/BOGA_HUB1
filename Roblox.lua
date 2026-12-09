-- mm2_coin_autofarm.lua
-- Auto farm de moedas para MM2 via Delta com painel flutuante de controle.
-- Alvo confirmado pelo log: Workspace.<Mapa>.CoinContainer.Coin_Server (com TouchInterest / BasePart)

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local Config = {
    Enabled = false,          -- comeca desligado para voce ativar pelo botao do painel
    MoveSpeed = 28,           -- studs/s no TweenService
    ArriveDistance = 4.2,     -- distancia considerada como alcancada
    MaxTargetDistance = 600,  -- ignora moedas fora da area util do mapa atual
    TouchCooldown = 0.08,
}

if getgenv then
    if getgenv().MM2CoinFarm == nil then
        getgenv().MM2CoinFarm = Config.Enabled
    else
        Config.Enabled = (getgenv().MM2CoinFarm == true)
    end
end

local activeTween: Tween? = nil
local running = false
local statusLabel: TextLabel? = nil
local toggleButton: TextButton? = nil
local speedLabel: TextLabel? = nil

local function isEnabled(): boolean
    if getgenv and type(getgenv().MM2CoinFarm) == "boolean" then
        return getgenv().MM2CoinFarm
    end
    return Config.Enabled
end

local function setEnabled(state: boolean)
    Config.Enabled = state
    if getgenv then
        getgenv().MM2CoinFarm = state
    end
    if toggleButton and toggleButton.Parent then
        toggleButton.Text = state and "ATIVADO" or "DESATIVADO"
        toggleButton.BackgroundColor3 = state and Color3.fromRGB(46, 125, 50) or Color3.fromRGB(140, 52, 52)
    end
    if statusLabel and statusLabel.Parent then
        statusLabel.Text = state and "Status: buscando moedas..." or "Status: pausado"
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

local function getCharacterParts(): (Model?, BasePart?, Humanoid?)
    local char = LocalPlayer.Character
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

local function resolveCoinTarget(inst: Instance): (BasePart?, TouchTransmitter?)
    if not inst or not inst.Parent then
        return nil, nil
    end

    if inst.Name == "Coin_Server" and inst:IsA("BasePart") then
        local touch = inst:FindFirstChild("TouchInterest")
        if touch and touch:IsA("TouchTransmitter") then
            return inst, touch
        end
        local anyTouch = inst:FindFirstChildWhichIsA("TouchTransmitter", true)
        return inst, anyTouch
    end

    if inst.Name == "TouchInterest" and inst:IsA("TouchTransmitter") then
        local parentPart = inst.Parent
        if parentPart and parentPart:IsA("BasePart") and parentPart.Name == "Coin_Server" then
            return parentPart, inst
        end
    end

    return nil, nil
end

local function collectCoinContainers(): { Instance }
    local containers: { Instance } = {}
    for _, child in ipairs(workspace:GetChildren()) do
        local coinContainer = child:FindFirstChild("CoinContainer")
        if coinContainer then
            table.insert(containers, coinContainer)
        end
    end
    return containers
end

local function findNearestCoin(rootPos: Vector3): (BasePart?, TouchTransmitter?, number)
    local containers = collectCoinContainers()
    local bestPart: BasePart? = nil
    local bestTouch: TouchTransmitter? = nil
    local bestDist = math.huge
    local totalCoins = 0

    local function scanRoot(searchRoot: Instance)
        for _, desc in ipairs(searchRoot:GetDescendants()) do
            local part, touch = resolveCoinTarget(desc)
            if part and part.Parent then
                local pos = part.Position
                if isValidPos(pos) then
                    local dist = (pos - rootPos).Magnitude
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
    end

    if #containers > 0 then
        for _, container in ipairs(containers) do
            if container and container.Parent then
                scanRoot(container)
            end
        end
    else
        scanRoot(workspace)
    end

    return bestPart, bestTouch, totalCoins
end

local function triggerCoinCollection(rootPart: BasePart, coinPart: BasePart, touch: TouchTransmitter?)
    if not rootPart.Parent or not coinPart.Parent then
        return
    end

    if type(firetouchinterest) == "function" then
        pcall(function()
            firetouchinterest(rootPart, coinPart, 0)
            RunService.Heartbeat:Wait()
            firetouchinterest(rootPart, coinPart, 1)
        end)
    end

    if touch and touch.Parent and type(firetouchinterest) == "function" then
        pcall(function()
            local touchOwner = touch.Parent
            if touchOwner and touchOwner:IsA("BasePart") then
                firetouchinterest(rootPart, touchOwner, 0)
                RunService.Heartbeat:Wait()
                firetouchinterest(rootPart, touchOwner, 1)
            end
        end)
    end
end

local function moveToPosition(rootPart: BasePart, targetPos: Vector3): boolean
    cancelActiveTween()

    if not isValidPos(targetPos) then
        return false
    end

    local dist = (targetPos - rootPart.Position).Magnitude
    if dist <= Config.ArriveDistance then
        return true
    end

    local duration = math.clamp(dist / math.max(Config.MoveSpeed, 1), 0.05, 4.0)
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
        if not isEnabled() then
            cancelActiveTween()
            break
        end
        local _, currentRoot, currentHum = getCharacterParts()
        if not currentRoot or not currentHum then
            cancelActiveTween()
            break
        end
        local dt = RunService.Heartbeat:Wait()
        elapsed += dt
        if elapsed > duration + 1.0 then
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

local function getUiParent(): Instance
    local okCore, core = pcall(function()
        return CoreGui
    end)
    if okCore and core then
        local testOk = pcall(function()
            local folder = Instance.new("Folder")
            folder.Name = "_DeltaFarmProbe"
            folder.Parent = core
            folder:Destroy()
        end)
        if testOk then
            return core
        end
    end

    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not playerGui then
        playerGui = LocalPlayer:WaitForChild("PlayerGui", 5)
    end
    return playerGui or workspace
end

local function stopAutofarm()
    setEnabled(false)
    cancelActiveTween()
end

if getgenv then
    getgenv().MM2CoinFarmStop = stopAutofarm
end

local function createControlPanel()
    local parentTarget = getUiParent()
    local existing = parentTarget:FindFirstChild("MM2CoinFarmPanel")
    if existing and existing:IsA("ScreenGui") then
        existing:Destroy()
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "MM2CoinFarmPanel"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local frame = Instance.new("Frame")
    frame.Name = "MainFrame"
    frame.Size = UDim2.new(0, 260, 0, 148)
    frame.Position = UDim2.new(0.5, -130, 0.25, 0)
    frame.BackgroundColor3 = Color3.fromRGB(22, 24, 28)
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Draggable = true
    frame.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = frame

    local header = Instance.new("Frame")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, 32)
    header.BackgroundColor3 = Color3.fromRGB(32, 35, 41)
    header.BorderSizePixel = 0
    header.Parent = frame

    local headerCorner = Instance.new("UICorner")
    headerCorner.CornerRadius = UDim.new(0, 8)
    headerCorner.Parent = header

    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.Size = UDim2.new(1, -42, 1, 0)
    title.Position = UDim2.new(0, 10, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "MM2 Coin Farm"
    title.TextColor3 = Color3.fromRGB(240, 244, 248)
    title.TextSize = 13
    title.Font = Enum.Font.GothamBold
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseButton"
    closeBtn.Size = UDim2.new(0, 24, 0, 22)
    closeBtn.Position = UDim2.new(1, -30, 0.5, -11)
    closeBtn.BackgroundColor3 = Color3.fromRGB(150, 45, 45)
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.TextSize = 11
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.Parent = header

    local toggleBtn = Instance.new("TextButton")
    toggleBtn.Name = "ToggleButton"
    toggleBtn.Size = UDim2.new(1, -20, 0, 34)
    toggleBtn.Position = UDim2.new(0, 10, 0, 40)
    toggleBtn.BackgroundColor3 = Color3.fromRGB(140, 52, 52)
    toggleBtn.Text = "DESATIVADO"
    toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    toggleBtn.TextSize = 13
    toggleBtn.Font = Enum.Font.GothamBold
    toggleBtn.Parent = frame

    local toggleCorner = Instance.new("UICorner")
    toggleCorner.CornerRadius = UDim.new(0, 6)
    toggleCorner.Parent = toggleBtn

    local speedDownBtn = Instance.new("TextButton")
    speedDownBtn.Name = "SpeedDown"
    speedDownBtn.Size = UDim2.new(0, 34, 0, 26)
    speedDownBtn.Position = UDim2.new(0, 10, 0, 82)
    speedDownBtn.BackgroundColor3 = Color3.fromRGB(55, 60, 70)
    speedDownBtn.Text = "-"
    speedDownBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    speedDownBtn.TextSize = 14
    speedDownBtn.Font = Enum.Font.GothamBold
    speedDownBtn.Parent = frame

    local speedUpBtn = Instance.new("TextButton")
    speedUpBtn.Name = "SpeedUp"
    speedUpBtn.Size = UDim2.new(0, 34, 0, 26)
    speedUpBtn.Position = UDim2.new(1, -44, 0, 82)
    speedUpBtn.BackgroundColor3 = Color3.fromRGB(55, 60, 70)
    speedUpBtn.Text = "+"
    speedUpBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    speedUpBtn.TextSize = 14
    speedUpBtn.Font = Enum.Font.GothamBold
    speedUpBtn.Parent = frame

    local spdLabel = Instance.new("TextLabel")
    spdLabel.Name = "SpeedLabel"
    spdLabel.Size = UDim2.new(1, -96, 0, 26)
    spdLabel.Position = UDim2.new(0, 48, 0, 82)
    spdLabel.BackgroundTransparency = 1
    spdLabel.Text = "Velocidade: " .. tostring(Config.MoveSpeed)
    spdLabel.TextColor3 = Color3.fromRGB(215, 225, 235)
    spdLabel.TextSize = 12
    spdLabel.Font = Enum.Font.Gotham
    spdLabel.Parent = frame

    local status = Instance.new("TextLabel")
    status.Name = "StatusLabel"
    status.Size = UDim2.new(1, -20, 0, 22)
    status.Position = UDim2.new(0, 10, 0, 116)
    status.BackgroundTransparency = 1
    status.Text = "Status: pausado"
    status.TextColor3 = Color3.fromRGB(165, 175, 190)
    status.TextSize = 11
    status.Font = Enum.Font.Gotham
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Parent = frame

    toggleBtn.MouseButton1Click:Connect(function()
        setEnabled(not isEnabled())
        if not isEnabled() then
            cancelActiveTween()
        end
    end)

    speedDownBtn.MouseButton1Click:Connect(function()
        Config.MoveSpeed = math.max(10, Config.MoveSpeed - 4)
        spdLabel.Text = "Velocidade: " .. tostring(Config.MoveSpeed)
    end)

    speedUpBtn.MouseButton1Click:Connect(function()
        Config.MoveSpeed = math.min(80, Config.MoveSpeed + 4)
        spdLabel.Text = "Velocidade: " .. tostring(Config.MoveSpeed)
    end)

    closeBtn.MouseButton1Click:Connect(function()
        stopAutofarm()
        gui:Destroy()
    end)

    local mounted = pcall(function()
        gui.Parent = parentTarget
    end)
    if not mounted then
        local fallback = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
        if fallback then
            gui.Parent = fallback
        end
    end

    toggleButton = toggleBtn
    speedLabel = spdLabel
    statusLabel = status
    setEnabled(isEnabled())
end

createControlPanel()

task.spawn(function()
    if running then
        return
    end
    running = true

    while true do
        if not isEnabled() then
            cancelActiveTween()
            task.wait(0.25)
            continue
        end

        local _, rootPart, _ = getCharacterParts()
        if not rootPart then
            if statusLabel and statusLabel.Parent then
                statusLabel.Text = "Status: aguardando personagem..."
            end
            task.wait(0.35)
            continue
        end

        local coinPart, touch, totalCoins = findNearestCoin(rootPart.Position)
        if coinPart and coinPart.Parent then
            if statusLabel and statusLabel.Parent then
                statusLabel.Text = string.format("Status: indo para moeda (%d no mapa)", totalCoins)
            end
            local targetPos = coinPart.Position
            moveToPosition(rootPart, targetPos)
            if coinPart and coinPart.Parent then
                triggerCoinCollection(rootPart, coinPart, touch)
            end
            task.wait(Config.TouchCooldown)
        else
            if statusLabel and statusLabel.Parent then
                statusLabel.Text = "Status: nenhuma moeda ativa no momento"
            end
            task.wait(0.3)
        end

        RunService.Heartbeat:Wait()
    end
end)
