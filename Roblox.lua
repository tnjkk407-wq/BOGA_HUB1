-- mm2_coin_autofarm.lua
-- Auto farm de moedas para MM2 via Delta, ajustado pela estrutura observada no log ao vivo:
--   Workspace.<Mapa>.CoinContainer.Coin_Server (com TouchInterest / BasePart)
-- Controle rapido:
--   getgenv().MM2CoinFarm = true / false
--   getgenv().MM2CoinFarmStop()

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer

local Config = {
    Enabled = true,
    MoveSpeed = 28,           -- studs/s no TweenService
    ArriveDistance = 4.2,     -- distancia considerada como alcancada
    MaxTargetDistance = 600,  -- ignora moedas fora da area util do mapa atual
    TouchCooldown = 0.08,
}

if getgenv then
    if getgenv().MM2CoinFarm == nil then
        getgenv().MM2CoinFarm = Config.Enabled
    end
end

local activeTween: Tween? = nil
local running = false

local function isEnabled(): boolean
    if getgenv and type(getgenv().MM2CoinFarm) == "boolean" then
        return getgenv().MM2CoinFarm
    end
    return Config.Enabled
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

local function findNearestCoin(rootPos: Vector3): (BasePart?, TouchTransmitter?)
    local containers = collectCoinContainers()
    local bestPart: BasePart? = nil
    local bestTouch: TouchTransmitter? = nil
    local bestDist = math.huge

    local function scanRoot(searchRoot: Instance)
        for _, desc in ipairs(searchRoot:GetDescendants()) do
            local part, touch = resolveCoinTarget(desc)
            if part and part.Parent then
                local pos = part.Position
                if isValidPos(pos) then
                    local dist = (pos - rootPos).Magnitude
                    if dist <= Config.MaxTargetDistance and dist < bestDist then
                        bestDist = dist
                        bestPart = part
                        bestTouch = touch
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

    return bestPart, bestTouch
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

local function stopAutofarm()
    Config.Enabled = false
    if getgenv then
        getgenv().MM2CoinFarm = false
    end
    cancelActiveTween()
end

if getgenv then
    getgenv().MM2CoinFarmStop = stopAutofarm
end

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
            task.wait(0.35)
            continue
        end

        local coinPart, touch = findNearestCoin(rootPart.Position)
        if coinPart and coinPart.Parent then
            local targetPos = coinPart.Position
            moveToPosition(rootPart, targetPos)
            if coinPart and coinPart.Parent then
                triggerCoinCollection(rootPart, coinPart, touch)
            end
            task.wait(Config.TouchCooldown)
        else
            task.wait(0.25)
        end

        RunService.Heartbeat:Wait()
    end
end)
