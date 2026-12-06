local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- Criar a Interface Principal
local gui = Instance.new("ScreenGui")
gui.Name = "BogaHub_UI"
gui.ResetOnSpawn = false
gui.Parent = game:GetService("CoreGui")

-- Cores do Boga Hub
local C_Azul = Color3.fromRGB(0, 170, 255)
local C_Vermelho = Color3.fromRGB(255, 60, 60)
local C_Branco = Color3.fromRGB(255, 255, 255)
local C_Fundo = Color3.fromRGB(18, 18, 22)
local C_Hover = Color3.fromRGB(35, 35, 42)
local C_Texto = Color3.fromRGB(240, 240, 240)

-- Painel Principal
local mainFrame = Instance.new("Frame")
mainFrame.Name = "Main"
mainFrame.Size = UDim2.new(0, 250, 0, 320)
mainFrame.Position = UDim2.new(0.5, -125, 0.5, -160)
mainFrame.BackgroundColor3 = C_Fundo
mainFrame.BorderSizePixel = 0
mainFrame.Parent = gui

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", mainFrame)
stroke.Color = C_Azul
stroke.Thickness = 1.5

-- Header (Topo do Painel)
local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, 35)
header.BackgroundColor3 = C_Hover
header.BorderSizePixel = 0
header.Parent = mainFrame
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 1, 0)
title.Position = UDim2.new(0, 15, 0, 0)
title.BackgroundTransparency = 1
title.Text = "BOGA HUB | v1.0"
title.TextColor3 = C_Azul
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

-- Botão Minimizar
local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 30, 0, 30)
minBtn.Position = UDim2.new(1, -35, 0, 2.5)
minBtn.BackgroundTransparency = 1
minBtn.Text = "–"
minBtn.TextColor3 = C_Texto
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 20
minBtn.Parent = header

-- Container de Scripts
local content = Instance.new("Frame")
content.Size = UDim2.new(1, -20, 1, -45)
content.Position = UDim2.new(0, 10, 0, 40)
content.BackgroundTransparency = 1
content.Parent = mainFrame

-- Função para criar botões
local function criarBotao(nome, yPos, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 40)
    btn.Position = UDim2.new(0, 0, 0, yPos)
    btn.BackgroundColor3 = C_Hover
    btn.Text = nome .. " [OFF]"
    btn.TextColor3 = C_Texto
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 13
    btn.AutoButtonColor = false
    btn.Parent = content
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    local ativado = false
    btn.MouseButton1Click:Connect(function()
        ativado = not ativado
        btn.Text = nome .. (ativado and " [ON]" or " [OFF]")
        callback(ativado)
    end)
    return btn
end

-- Variáveis de Estado
local aimOn = false
local espOn = false
local noclipOn = false

-- Criar os Botões
criarBotao("Aim Assist (FOV)", 0, function(v) 
    aimOn = v 
    fov.Visible = v
end)

criarBotao("ESP (Ver Murder/Xerife)", 45, function(v) 
    espOn = v
    if not v then
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character and p.Character:FindFirstChild("Head") then
                local bb = p.Character.Head:FindFirstChild("BogaBB")
                if bb then bb:Destroy() end
            end
        end
    end
end)

criarBotao("Speed 45", 90, function(v) 
    local char = LocalPlayer.Character
    if char and char:FindFirstChildOfClass("Humanoid") then
        char.Humanoid.WalkSpeed = v and 45 or 16
    end
end)

criarBotao("Noclip (Atravessar)", 135, function(v) 
    noclipOn = v 
end)

-- Criar Círculo do FOV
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

-- Lógica de Arrastar o Painel
local dragging, dragInput, dragStart, startPos
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = mainFrame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

-- Lógica Minimizar
local minimizado = false
minBtn.MouseButton1Click:Connect(function()
    minimizado = not minimizado
    if minimizado then
        TweenService:Create(mainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quart), {Size = UDim2.new(0, 250, 0, 35)}):Play()
        content.Visible = false
        minBtn.Text = "+"
    else
        TweenService:Create(mainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quart), {Size = UDim2.new(0, 250, 0, 320)}):Play()
        content.Visible = true
        minBtn.Text = "–"
    end
end)

-- Lógica Noclip
RunService.Stepped:Connect(function()
    if noclipOn then
        local char = LocalPlayer.Character
        if char then
            for _, v in pairs(char:GetDescendants()) do
                if v:IsA("BasePart") and v.CanCollide then
                    v.CanCollide = false
                end
            end
        end
    end
end)

-- FUNÇÃO PARA VER O CARGO DO JOGADOR
local function getPlayerRole(plr)
    if not plr.Character then return "INOCENTE" end
    local temMurder, temXerife = false, false
    
    -- Checa na mão
    for _, obj in pairs(plr.Character:GetChildren()) do
        if obj:IsA("Tool") then
            if obj.Name:upper() == "MURDER" then temMurder = true end
            if obj.Name:upper() == "XERIFE" then temXerife = true end
        end
    end
    -- Checa na mochila
    local bp = plr:FindFirstChild("Backpack")
    if bp then
        for _, obj in pairs(bp:GetChildren()) do
            if obj:IsA("Tool") then
                if obj.Name:upper() == "MURDER" then temMurder = true end
                if obj.Name:upper() == "XERIFE" then temXerife = true end
            end
        end
    end
    
    if temMurder then return "MURDER" end
    if temXerife then return "XERIFE" end
    return "INOCENTE"
end

-- AIMBOT INTELIGENTE
local function updateAim()
    if not aimOn then return end
    
    -- 1. Descobre qual é o SEU cargo
    local meuCargo = getPlayerRole(LocalPlayer)
    
    -- Se você for inocente, o aimbot não faz nada
    if meuCargo == "INOCENTE" then return end

    local alvo, menorDist = nil, 140
    local centro = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local cargoDele = getPlayerRole(p)
            
            -- 2. A MÁGICA DO FILTRO: Se você for XERIFE, só mira no MURDER.
            -- Se você for MURDER, mira em qualquer um.
            local podeMirar = false
            if meuCargo == "MURDER" then 
                podeMirar = true 
            elseif meuCargo == "XERIFE" and cargoDele == "MURDER" then 
                podeMirar = true 
            end

            if podeMirar then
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
    end
    
    if alvo then
        Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Camera.CFrame.Position, alvo.Position), 0.25)
    end
end

-- Lógica do ESP (Inventário)
local function updateESP()
    if not espOn then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local head = p.Character:FindFirstChild("Head")
            if head then
                local bb = head:FindFirstChild("BogaBB")
                if not bb then
                    bb = Instance.new("BillboardGui")
                    bb.Name = "BogaBB"
                    bb.Size = UDim2.new(0, 150, 0, 50)
                    bb.StudsOffset = Vector3.new(0, 2.5, 0)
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
                local cargo = getPlayerRole(p)
                
                if txt then
                    if cargo == "MURDER" then 
                        txt.Text = "🔪 MURDER" 
                        txt.TextColor3 = C_Vermelho 
                    elseif cargo == "XERIFE" then 
                        txt.Text = "🔫 XERIFE" 
                        txt.TextColor3 = C_Azul 
                    else 
                        txt.Text = "INOCENTE" 
                        txt.TextColor3 = C_Branco 
                    end
                end
            end
        end
    end
end

-- Loops de Execução
RunService.RenderStepped:Connect(updateAim)
task.spawn(function()
    while task.wait(0.5) do
        updateESP()
    end
end)
