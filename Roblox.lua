local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local gui = Instance.new("ScreenGui")
gui.Name = "BogaHub_UI"
gui.ResetOnSpawn = false
gui.Parent = game:GetService("CoreGui")

local C_Azul = Color3.fromRGB(0, 170, 255)
local C_Verde = Color3.fromRGB(52, 199, 89)
local C_Vermelho = Color3.fromRGB(255, 60, 60)
local C_Fundo = Color3.fromRGB(18, 18, 22)
local C_Hover = Color3.fromRGB(35, 35, 42)
local C_Texto = Color3.fromRGB(240, 240, 240)

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 260, 0, 300)
mainFrame.Position = UDim2.new(0.5, -130, 0.5, -150)
mainFrame.BackgroundColor3 = C_Fundo
mainFrame.BorderSizePixel = 0
mainFrame.Parent = gui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", mainFrame)
stroke.Color = C_Azul
stroke.Thickness = 1.5

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 35)
header.BackgroundColor3 = C_Hover
header.BorderSizePixel = 0
header.Parent = mainFrame
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 1, 0)
title.Position = UDim2.new(0, 15, 0, 0)
title.BackgroundTransparency = 1
title.Text = "BOGA HUB | V2"
title.TextColor3 = C_Azul
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 30, 0, 30)
minBtn.Position = UDim2.new(1, -35, 0, 2.5)
minBtn.BackgroundTransparency = 1
minBtn.Text = "–"
minBtn.TextColor3 = C_Texto
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 20
minBtn.Parent = header

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -20, 1, -45)
content.Position = UDim2.new(0, 10, 0, 40)
content.BackgroundTransparency = 1
content.Parent = mainFrame

-- Variáveis de Estado
local aimOn, invOn, espOn, hitboxOn = false, false, false, false

local function criarBotao(nome, yPos, corAtivado, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 35)
    btn.Position = UDim2.new(0, 0, 0, yPos)
    btn.BackgroundColor3 = C_Hover
    btn.Text = nome .. " [OFF]"
    btn.TextColor3 = C_Texto
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 12
    btn.AutoButtonColor = false
    btn.Parent = content
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    local ativado = false
    btn.MouseButton1Click:Connect(function()
        ativado = not ativado
        btn.Text = nome .. (ativado and " [ON]" or " [OFF]")
        btn.BackgroundColor3 = ativado and corAtivado or C_Hover
        callback(ativado)
    end)
    return btn
end

criarBotao("Aim Assist", 0, C_Azul, function(v) aimOn = v fov.Visible = v end)
criarBotao("Inventário Overhead", 40, C_Verde, function(v) invOn = v end)
criarBotao("ESP Box (Cores)", 80, C_Azul, function(v) espOn = v if not v then limparESP() end end)
criarBotao("Hitbox Faca (Grande)", 120, C_Vermelho, function(v) hitboxOn = v end)
criarBotao("Puxar Arma (Longe)", 160, Color3.fromRGB(255, 165, 0), function(v) puxarArmaAtivo = v end)

-- FOV
local fov = Instance.new("Frame")
fov.Size = UDim2.new(0, 280, 0, 280)
fov.AnchorPoint = Vector2.new(0.5, 0.5)
fov.Position = UDim2.new(0.5, 0, 0.5, 0)
fov.BackgroundTransparency = 1
fov.Visible = false
fov.Parent = gui
Instance.new("UICorner", fov).CornerRadius = UDim.new(1, 0)
local fovStroke = Instance.new("UIStroke", fov)
fovStroke.Color = C_Azul
fovStroke.Thickness = 1.5
fovStroke.Transparency = 0.3

-- Arrastar
local dragging, dragInput, dragStart, startPos
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = mainFrame.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

-- Minimizar
local minimizado = false
minBtn.MouseButton1Click:Connect(function()
    minimizado = not minimizado
    mainFrame.Size = minimizado and UDim2.new(0, 260, 0, 35) or UDim2.new(0, 260, 0, 300)
    content.Visible = not minimizado
    minBtn.Text = minimizado and "+" or "–"
end)

-- Função que checa o inventário REAL (Mochila ou Mão)
local function getItems(plr)
    local temFaca, temPistola = false, false
    if not plr.Character then return temFaca, temPistola end
    
    -- Checa na mão
    for _, tool in pairs(plr.Character:GetChildren()) do
        if tool:IsA("Tool") then
            if tool.Name:lower():find("knife") or tool.Name:lower():find("faca") then temFaca = true end
            if tool.Name:lower():find("gun") or tool.Name:lower():find("pistol") or tool.Name:lower():find("pistola") then temPistola = true end
        end
    end
    
    -- Checa na mochila (Backpack)
    local bp = plr:FindFirstChild("Backpack")
    if bp then
        for _, tool in pairs(bp:GetChildren()) do
            if tool:IsA("Tool") then
                if tool.Name:lower():find("knife") or tool.Name:lower():find("faca") then temFaca = true end
                if tool.Name:lower():find("gun") or tool.Name:lower():find("pistol") or tool.Name:lower():find("pistola") then temPistola = true end
            end
        end
    end
    return temFaca, temPistola
end

-- ESP Box e Inventário
local espCache = {}
local function limparESP()
    for _, v in pairs(espCache) do if v then v:Destroy() end end
    espCache = {}
end

local function atualizarESP()
    if not espOn and not invOn and not hitboxOn then return end

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hrp = p.Character:FindFirstChild("HumanoidRootPart")
            local head = p.Character:FindFirstChild("Head")
            local temFaca, temPistola = getItems(p)
            
            -- Hitbox da Faca
            if hitboxOn and hrp and temFaca then
                hrp.Size = Vector3.new(8, 8, 8)
                hrp.Transparency = 0.5
            elseif hrp and hrp.Size == Vector3.new(8,8,8) then
                hrp.Size = Vector3.new(2, 2, 1)
                hrp.Transparency = 1
            end

            -- ESP Box
            if espOn and hrp then
                if not espCache[p] then
                    local box = Instance.new("BoxHandleAdornment")
                    box.Name = "BogaESP"
                    box.Adornee = hrp
                    box.AlwaysOnTop = true
                    box.ZIndex = 5
                    box.Size = Vector3.new(4, 6, 2)
                    box.Parent = hrp
                    espCache[p] = box
                end
                local corESP = Color3.fromRGB(255, 255, 255) -- Inocente
                if temPistola then corESP = C_Azul end
                if temFaca then corESP = C_Vermelho end
                if espCache[p] then espCache[p].Color3 = corESP end
            elseif not espOn and espCache[p] then
                espCache[p]:Destroy()
                espCache[p] = nil
            end

            -- Texto Overhead
            if invOn and head then
                local bb = head:FindFirstChild("BogaBB")
                if not bb then
                    bb = Instance.new("BillboardGui")
                    bb.Name = "BogaBB"
                    bb.Size = UDim2.new(0, 100, 0, 30)
                    bb.StudsOffset = Vector3.new(0, 2, 0)
                    bb.AlwaysOnTop = true
                    bb.Parent = head
                    local txt = Instance.new("TextLabel", bb)
                    txt.Size = UDim2.new(1, 0, 1, 0)
                    txt.BackgroundTransparency = 1
                    txt.Font = Enum.Font.GothamBold
                    txt.TextSize = 14
                    txt.TextStrokeTransparency = 0.5
                end
                local txt = bb:FindFirstChildOfClass("TextLabel")
                if txt then
                    if temFaca then txt.Text = "🔪 Faca" txt.TextColor3 = C_Vermelho
                    elseif temPistola then txt.Text = "🔫 Pistola" txt.TextColor3 = C_Azul
                    else txt.Text = "Inocente" txt.TextColor3 = Color3.new(1,1,1) end
                end
            elseif not invOn and head then
                local bb = head:FindFirstChild("BogaBB")
                if bb then bb:Destroy() end
            end
        end
    end
end

-- Puxar Arma (Xerife)
local puxarArmaAtivo = false
RunService.RenderStepped:Connect(function()
    if puxarArmaAtivo and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
        local hrp = LocalPlayer.Character.HumanoidRootPart
        for _, v in pairs(workspace:GetDescendants()) do
            if v:IsA("Tool") and v.Parent == workspace then -- Arma no chão
                if v.Name:lower():find("gun") or v.Name:lower():find("pistol") then
                    local dist = (v.Handle.Position - hrp.Position).Magnitude
                    if dist < 60 then -- Se estiver num raio de 60 studs
                        v.Handle.CFrame = hrp.CFrame -- Puxa pra você
                    end
                end
            end
        end
    end
end)

-- Aim Assist
local function updateAim()
    if not aimOn then return end
    local alvo, menorDist = nil, 140
    local centro = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local torso = p.Character:FindFirstChild("UpperTorso") or p.Character:FindFirstChild("Torso") or p.Character:FindFirstChild("HumanoidRootPart")
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            if torso and hum and hum.Health > 0 then
                local telaPos, naTela = Camera:WorldToViewportPoint(torso.Position)
                if naTela then
                    local dist = (Vector2.new(telaPos.X, telaPos.Y) - centro).Magnitude
                    if dist < menorDist then
                        menorDist = dist
                        alvo = torso
                    end
                end
            end
        end
    end
    if alvo then
        Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Camera.CFrame.Position, alvo.Position), 0.25)
    end
end

RunService.RenderStepped:Connect(updateAim)

-- Loop Principal
task.spawn(function()
    while task.wait(0.3) do
        pcall(atualizarESP) -- pcall para não crashar se o cara morrer
    end
end)
