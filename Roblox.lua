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
local C_Fundo = Color3.fromRGB(18, 18, 22)
local C_Hover = Color3.fromRGB(35, 35, 42)
local C_Texto = Color3.fromRGB(240, 240, 240)

-- Painel Principal
local mainFrame = Instance.new("Frame")
mainFrame.Name = "Main"
mainFrame.Size = UDim2.new(0, 250, 0, 220)
mainFrame.Position = UDim2.new(0.5, -125, 0.5, -110)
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

-- Container de Scripts (Onde ficam os botões)
local content = Instance.new("Frame")
content.Size = UDim2.new(1, -20, 1, -45)
content.Position = UDim2.new(0, 10, 0, 40)
content.BackgroundTransparency = 1
content.Parent = mainFrame

-- Função para criar botões com visual bonito
local function criarBotao(nome, yPos, corAtivado, callback)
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
        btn.BackgroundColor3 = ativado and corAtivado or C_Hover
        callback(ativado)
    end)
    return btn
end

-- Variáveis de Estado
local aimOn = false
local invOn = false

-- Criar os Botões
criarBotao("Aim Assist (FOV)", 0, C_Azul, function(v) 
    aimOn = v 
    fov.Visible = v
end)

criarBotao("Inventário Overhead", 50, Color3.fromRGB(52, 199, 89), function(v) 
    invOn = v
    if not v then
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character and p.Character:FindFirstChild("Head") then
                local bb = p.Character.Head:FindFirstChild("BogaBB")
                if bb then bb:Destroy() end
            end
        end
    end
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
        TweenService:Create(mainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quart), {Size = UDim2.new(0, 250, 0, 220)}):Play()
        content.Visible = true
        minBtn.Text = "–"
    end
end)

-- Lógica Aim Assist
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

-- Lógica Inventário
local function updateInv()
    if not invOn then return end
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
                    txt.TextColor3 = C_Texto
                    txt.Font = Enum.Font.GothamBold
                    txt.TextStrokeTransparency = 0.5
                end
                
                local txt = bb:FindFirstChildOfClass("TextLabel")
                local txtFinal = ""
                if p.Character:FindFirstChild("Faca") or p.Character:FindFirstChild("Knife") then txtFinal = txtFinal .. "Faca " end
                if p.Character:FindFirstChild("Pistola") or p.Character:FindFirstChild("Gun") then txtFinal = txtFinal .. "Pistola" end
                
                if txt then
                    txt.Text = (txtFinal == "") and "Vazio" or txtFinal
                    txt.TextColor3 = (txtFinal == "") and Color3.fromRGB(150, 150, 150) or C_Azul
                end
            end
        end
    end
end

-- Loops de Execução
RunService.RenderStepped:Connect(updateAim)
task.spawn(function()
    while task.wait(0.5) do
        updateInv()
    end
end)
