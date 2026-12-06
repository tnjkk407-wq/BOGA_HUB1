local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local gui = Instance.new("ScreenGui")
gui.Name = "VampireMurder_UI"
gui.ResetOnSpawn = false
gui.Parent = game:GetService("CoreGui")

-- Cores do Tema Vampiro
local C_Sangue = Color3.fromRGB(180, 0, 0)
local C_Roxo = Color3.fromRGB(120, 0, 180)
local C_Fundo = Color3.fromRGB(10, 5, 10)
local C_Hover = Color3.fromRGB(25, 15, 25)
local C_Texto = Color3.fromRGB(220, 220, 220)

local mainFrame = Instance.new("Frame")
mainFrame.Name = "Main"
mainFrame.Size = UDim2.new(0, 280, 0, 420)
mainFrame.Position = UDim2.new(0.5, -140, 0.5, -210)
mainFrame.BackgroundColor3 = C_Fundo
mainFrame.BorderSizePixel = 0
mainFrame.Parent = gui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", mainFrame)
stroke.Color = C_Sangue stroke.Thickness = 1.5

-- Header
local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, 40)
header.BackgroundColor3 = Color3.fromRGB(15, 5, 15)
header.BorderSizePixel = 0
header.Parent = mainFrame
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 1, 0)
title.Position = UDim2.new(0, 15, 0, 0)
title.BackgroundTransparency = 1
title.Text = "🩸 VAMPIRE MURDER"
title.TextColor3 = C_Sangue
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 30, 0, 30)
minBtn.Position = UDim2.new(1, -35, 0, 5)
minBtn.BackgroundTransparency = 1
minBtn.Text = "–"
minBtn.TextColor3 = C_Texto
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 20
minBtn.Parent = header

-- Sistema de Abas
local tabContainer = Instance.new("Frame")
tabContainer.Size = UDim2.new(1, -20, 0, 30)
tabContainer.Position = UDim2.new(0, 10, 0, 45)
tabContainer.BackgroundTransparency = 1
tabContainer.Parent = mainFrame

local function criarAba(nome, xPos, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 62, 1, 0)
    btn.Position = UDim2.new(0, xPos, 0, 0)
    btn.BackgroundColor3 = C_Hover
    btn.Text = nome
    btn.TextColor3 = C_Texto
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.AutoButtonColor = false
    btn.Parent = tabContainer
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    btn.MouseButton1Click:Connect(callback)
    return btn
end

-- Páginas (Scrolling para n bugar)
local pageIno = Instance.new("ScrollingFrame")
pageIno.Size = UDim2.new(1, -20, 1, -85)
pageIno.Position = UDim2.new(0, 10, 0, 80)
pageIno.BackgroundTransparency = 1
pageIno.ScrollBarThickness = 3
pageIno.CanvasSize = UDim2.new(0, 0, 0, 300)
pageIno.Parent = mainFrame

local pageMurder = pageIno:Clone()
pageMurder.Name = "PageMurder"
pageMurder.Visible = false
pageMurder.Parent = mainFrame

local pageXerife = pageIno:Clone()
pageXerife.Name = "PageXerife"
pageXerife.Visible = false
pageXerife.Parent = mainFrame

local pageTP = pageIno:Clone()
pageTP.Name = "PageTP"
pageTP.Visible = false
pageTP.CanvasSize = UDim2.new(0, 0, 0, 500)
pageTP.Parent = mainFrame

-- Controle das Abas
criarAba("Inocente", 0, function() pageIno.Visible = true pageMurder.Visible = false pageXerife.Visible = false pageTP.Visible = false end)
criarAba("Murder", 67, function() pageIno.Visible = false pageMurder.Visible = true pageXerife.Visible = false pageTP.Visible = false end)
criarAba("Xerife", 134, function() pageIno.Visible = false pageMurder.Visible = false pageXerife.Visible = true pageTP.Visible = false end)
criarAba("TP", 201, function() pageIno.Visible = false pageMurder.Visible = false pageXerife.Visible = false pageTP.Visible = true atualizarTP() end)

-- Funções Utilitárias
local function criarBotao(pai, nome, yPos, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 35)
    btn.Position = UDim2.new(0, 0, 0, yPos)
    btn.BackgroundColor3 = C_Hover
    btn.Text = nome .. " [OFF]"
    btn.TextColor3 = C_Texto
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 12
    btn.AutoButtonColor = false
    btn.Parent = pai
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    local ativado = false
    btn.MouseButton1Click:Connect(function()
        ativado = not ativado
        btn.Text = nome .. (ativado and " [ON]" or " [OFF]")
        btn.BackgroundColor3 = ativado and Color3.fromRGB(40, 10, 40) or C_Hover
        callback(ativado)
    end)
    return btn
end

local function criarBotaoAcao(pai, nome, yPos, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 35)
    btn.Position = UDim2.new(0, 0, 0, yPos)
    btn.BackgroundColor3 = C_Hover
    btn.Text = nome
    btn.TextColor3 = C_Texto
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 12
    btn.AutoButtonColor = false
    btn.Parent = pai
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    btn.MouseButton1Click:Connect(function()
        btn.BackgroundColor3 = C_Sangue
        task.wait(0.1)
        btn.BackgroundColor3 = C_Hover
        callback()
    end)
end

-- Variáveis Globais
local autoCoinOn = false
local aimMurderOn = false
local hitboxMurderOn = false
local aimXerifeOn = false
local noclipOn = false

-- LÓGICA DE CARGO (MURDER/XERIFE)
local function getCargo(plr)
    if not plr.Character then return "Inocente" end
    local temMurder, temXerife = false, false
    local function checarObj(obj)
        if not obj then return end
        local name = obj.Name:lower()
        if obj:IsA("Tool") then
            if name:find("knife") or name:find("murder") or name:find("faca") then temMurder = true end
            if name:find("gun") or name:find("sheriff") or name:find("xerife") then temXerife = true end
        end
    end
    for _, obj in pairs(plr.Character:GetChildren()) do checarObj(obj) end
    local bp = plr:FindFirstChild("Backpack")
    if bp then for _, obj in pairs(bp:GetChildren()) do checarObj(obj) end end
    if getnilinstances then
        for _, obj in pairs(getnilinstances()) do
            pcall(function()
                if obj:IsA("Tool") and (obj.Parent == plr or (obj.Parent and obj.Parent.Parent == plr)) then checarObj(obj) end
            end)
        end
    end
    if temMurder then return "Murder" end
    if temXerife then return "Xerife" end
    return "Inocente"
end

-- ================= ABA INOCENTE (AUTOCOIN) =================
criarBotao(pageIno, "AutoCoin (Ir nas Moedas)", 0, function(v) autoCoinOn = v end)
criarBotao(pageIno, "Speed 45", 40, function(v) 
    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") then
        LocalPlayer.Character.Humanoid.WalkSpeed = v and 45 or 16
    end
end)
criarBotao(pageIno, "Noclip (Atravessar)", 80, function(v) noclipOn = v end)

task.spawn(function()
    while task.wait(0.1) do
        if autoCoinOn then
            local char = LocalPlayer.Character
            if char and char:FindFirstChild("HumanoidRootPart") then
                for _, v in pairs(workspace:GetDescendants()) do
                    if v.Name:lower() == "coin" or v.Name:lower() == "moeda" then
                        if v:IsA("BasePart") then
                            char:PivotTo(CFrame.new(v.Position + Vector3.new(0, 1, 0)))
                            break
                        end
                    end
                end
            end
        end
    end
end)

-- ================= ABA MURDER =================
criarBotao(pageMurder, "Hitbox em Todos", 0, function(v) hitboxMurderOn = v end)
criarBotao(pageMurder, "Aimbot (Em Todos)", 40, function(v) aimMurderOn = v fov.Visible = v end)

-- ================= ABA XERIFE =================
criarBotao(pageXerife, "Aimbot (Só no Murder)", 0, function(v) aimXerifeOn = v fov.Visible = v end)

-- ================= ABA TP =================
local function atualizarTP()
    for _, child in pairs(pageTP:GetChildren()) do
        if child:IsA("TextButton") and child.Name ~= "Atualizar" then child:Destroy() end
    end
    local y = 40
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            criarBotaoAcao(pageTP, "TP -> " .. p.Name, y, function()
                if LocalPlayer.Character and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                    LocalPlayer.Character:PivotTo(p.Character.HumanoidRootPart.CFrame * CFrame.new(0, 3, 0))
                end
            end)
            y = y + 40
        end
    end
end
local btnAtt = Instance.new("TextButton")
btnAtt.Name = "Atualizar"
btnAtt.Size = UDim2.new(1, 0, 0, 30)
btnAtt.Position = UDim2.new(0, 0, 0, 0)
btnAtt.BackgroundColor3 = C_Sangue
btnAtt.Text = "🔄 Atualizar Jogadores"
btnAtt.TextColor3 = C_Texto
btnAtt.Font = Enum.Font.GothamBold
btnAtt.Parent = pageTP
Instance.new("UICorner", btnAtt).CornerRadius = UDim.new(0, 6)
btnAtt.MouseButton1Click:Connect(atualizarTP)

-- ================= FOV (Mira) =================
local fov = Instance.new("Frame")
fov.Size = UDim2.new(0, 280, 0, 280)
fov.AnchorPoint = Vector2.new(0.5, 0.5)
fov.Position = UDim2.new(0.5, 0, 0.5, 0)
fov.BackgroundTransparency = 1
fov.Visible = false
fov.Parent = gui
Instance.new("UICorner", fov).CornerRadius = UDim.new(1, 0)
local fovStroke = Instance.new("UIStroke", fov)
fovStroke.Color = C_Sangue fovStroke.Thickness = 1.5 fovStroke.Transparency = 0.3

-- Arrastar Painel
local dragging, dragInput, dragStart, startPos
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true dragStart = input.Position startPos = mainFrame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
end)
UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

-- Minimizar
local minimizado = false
minBtn.MouseButton1Click:Connect(function()
    minimizado = not minimizado
    if minimizado then
        TweenService:Create(mainFrame, TweenInfo.new(0.3), {Size = UDim2.new(0, 280, 0, 40)}):Play()
        tabContainer.Visible = false
        pageIno.Visible = false pageMurder.Visible = false pageXerife.Visible = false pageTP.Visible = false
        minBtn.Text = "+"
    else
        TweenService:Create(mainFrame, TweenInfo.new(0.3), {Size = UDim2.new(0, 280, 0, 420)}):Play()
        tabContainer.Visible = true
        pageIno.Visible = true
        minBtn.Text = "–"
    end
end)

-- Lógica Noclip
RunService.Stepped:Connect(function()
    if noclipOn then
        local char = LocalPlayer.Character
        if char then
            for _, v in pairs(char:GetDescendants()) do
                if v:IsA("BasePart") and v.CanCollide then v.CanCollide = false end
            end
        end
    end
end)

-- Lógica Hitbox Gigante
RunService.Stepped:Connect(function()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hrp = p.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                if hitboxMurderOn then
                    hrp.Size = Vector3.new(15, 15, 15)
                    hrp.Transparency = 0.5
                else
                    if hrp.Size == Vector3.new(15, 15, 15) then
                        hrp.Size = Vector3.new(2, 2, 1)
                        hrp.Transparency = 1
                    end
                end
            end
        end
    end
end)

-- Lógica Aimbot (Murder e Xerife)
RunService.RenderStepped:Connect(function()
    if not aimMurderOn and not aimXerifeOn then return end
    
    local meuCargo = getCargo(LocalPlayer)
    local alvo, menorDist = nil, 140
    local centro = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local cargoDele = getCargo(p)
            local podeMirar = false
            
            -- Se a aba Murder estiver ligada, mira em todos
            if aimMurderOn and meuCargo == "Murder" then podeMirar = true end
            -- Se a aba Xerife estiver ligada, mira só no Murder
            if aimXerifeOn and meuCargo == "Xerife" and cargoDele == "Murder" then podeMirar = true end

            if podeMirar then
                local torso = p.Character:FindFirstChild("UpperTorso") or p.Character:FindFirstChild("Torso") or p.Character:FindFirstChild("Head")
                local hum = p.Character:FindFirstChildOfClass("Humanoid")
                
                if torso and hum and hum.Health > 0 then
                    local telaPos, naTela = Camera:WorldToViewportPoint(torso.Position)
                    if naTela then
                        local dist = (Vector2.new(telaPos.X, telaPos.Y) - centro).Magnitude
                        if dist < menorDist then menorDist = dist alvo = torso end
                    end
                end
            end
        end
    end
    
    if alvo then
        Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Camera.CFrame.Position, alvo.Position), 0.35)
    end
end)
