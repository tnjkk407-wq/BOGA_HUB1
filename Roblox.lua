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

-- Cores Tema Vampiro
local C_Sangue = Color3.fromRGB(180, 0, 0)
local C_Roxo = Color3.fromRGB(120, 0, 180)
local C_Fundo = Color3.fromRGB(10, 5, 10)
local C_Hover = Color3.fromRGB(25, 15, 25)
local C_Texto = Color3.fromRGB(220, 220, 220)

local mainFrame = Instance.new("Frame")
mainFrame.Name = "Main"
mainFrame.Size = UDim2.new(0, 250, 0, 360)
mainFrame.Position = UDim2.new(0.5, -125, 0.5, -180)
mainFrame.BackgroundColor3 = C_Fundo
mainFrame.BorderSizePixel = 0
mainFrame.Parent = gui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", mainFrame)
stroke.Color = C_Sangue stroke.Thickness = 1.5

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
title.Text = "VAMPIRE MURDER"
title.TextColor3 = C_Sangue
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
        btn.BackgroundColor3 = ativado and C_Roxo or C_Hover
        callback(ativado)
    end)
    return btn
end

local aimOn = false
local espOn = false
local noclipOn = false
local autoPlayOn = false

criarBotao("Aim Assist (Gruda Todos)", 0, function(v) aimOn = v fov.Visible = v end)
criarBotao("ESP (Ver Cargos)", 45, function(v) 
    espOn = v
    if not v then
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character and p.Character:FindFirstChild("Head") then
                local bb = p.Character.Head:FindFirstChild("VampireBB")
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
criarBotao("Noclip (Atravessar)", 135, function(v) noclipOn = v end)
criarBotao("AutoPlay (Jogar Sozinho)", 180, function(v) autoPlayOn = v end)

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

local minimizado = false
minBtn.MouseButton1Click:Connect(function()
    minimizado = not minimizado
    if minimizado then
        TweenService:Create(mainFrame, TweenInfo.new(0.3), {Size = UDim2.new(0, 250, 0, 35)}):Play()
        content.Visible = false minBtn.Text = "+"
    else
        TweenService:Create(mainFrame, TweenInfo.new(0.3), {Size = UDim2.new(0, 250, 0, 360)}):Play()
        content.Visible = true minBtn.Text = "–"
    end
end)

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

-- LÓGICA AUTOPLAY (JOGAR SOZINHO)
task.spawn(function()
    while task.wait(0.2) do
        if autoPlayOn then
            local char = LocalPlayer.Character
            if char and char:FindFirstChild("HumanoidRootPart") then
                local meuCargo = getCargo(LocalPlayer)
                
                -- Se for INOCENTE, foge do Murder e pega moedas
                if meuCargo == "Inocente" then
                    local murderChar = nil
                    for _, p in ipairs(Players:GetPlayers()) do
                        if getCargo(p) == "Murder" and p.Character then
                            murderChar = p.Character
                            break
                        end
                    end
                    
                    -- Se o Murder estiver perto, corre pra longe
                    if murderChar and murderChar:FindFirstChild("HumanoidRootPart") then
                        local dist = (char.HumanoidRootPart.Position - murderChar.HumanoidRootPart.Position).Magnitude
                        if dist < 40 then
                            -- Vai pra direção oposta ao Murder
                            local fogePos = char.HumanoidRootPart.Position + (char.HumanoidRootPart.Position - murderChar.HumanoidRootPart.Position).Unit * 30
                            char:PivotTo(CFrame.new(fogePos))
                        end
                    end
                    
                    -- Procura moedas (Coin) no mapa
                    for _, v in pairs(workspace:GetDescendants()) do
                        if v:IsA("BasePart") and (v.Name:lower() == "coin" or v.Name:lower() == "moeda") then
                            char:PivotTo(CFrame.new(v.Position + Vector3.new(0, 2, 0)))
                            break
                        end
                    end
                    
                -- Se for MURDER, vai atrás dos inocentes
                elseif meuCargo == "Murder" then
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= LocalPlayer and p.Character and getCargo(p) == "Inocente" then
                            local alvoChar = p.Character
                            if alvoChar:FindFirstChild("HumanoidRootPart") then
                                -- Teleporta pra perto do inocente para matar
                                char:PivotTo(alvoChar.HumanoidRootPart.CFrame * CFrame.new(0, 0, -3))
                                break
                            end
                        end
                    end
                    
                -- Se for XERIFE, caça o Murder
                elseif meuCargo == "Xerife" then
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= LocalPlayer and p.Character and getCargo(p) == "Murder" then
                            local alvoChar = p.Character
                            if alvoChar:FindFirstChild("HumanoidRootPart") then
                                -- Fica de olho no murder
                                char:PivotTo(alvoChar.HumanoidRootPart.CFrame * CFrame.new(0, 5, 10))
                                break
                            end
                        end
                    end
                end
            end
        end
    end
end)

-- AIMBOT (FUNCIONA EM QUALQUER CARGO)
local function updateAim()
    if not aimOn then return end

    local alvo, menorDist = nil, 140
    local centro = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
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
    
    if alvo then
        Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Camera.CFrame.Position, alvo.Position), 0.35)
    end
end

local function updateESP()
    if not espOn then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local head = p.Character:FindFirstChild("Head")
            if head then
                local bb = head:FindFirstChild("VampireBB")
                if not bb then
                    bb = Instance.new("BillboardGui")
                    bb.Name = "VampireBB" bb.Size = UDim2.new(0, 150, 0, 50) bb.StudsOffset = Vector3.new(0, 2.5, 0) bb.AlwaysOnTop = true bb.Parent = head
                    local txt = Instance.new("TextLabel", bb)
                    txt.Size = UDim2.new(1, 0, 1, 0) txt.BackgroundTransparency = 1 txt.Font = Enum.Font.GothamBold txt.TextSize = 14 txt.TextStrokeTransparency = 0.5
                end
                local txt = bb:FindFirstChildOfClass("TextLabel")
                local cargo = getCargo(p)
                if txt then
                    if cargo == "Murder" then txt.Text = "MURDER" txt.TextColor3 = C_Sangue 
                    elseif cargo == "Xerife" then txt.Text = "XERIFE" txt.TextColor3 = C_Roxo 
                    else txt.Text = "INOCENTE" txt.TextColor3 = C_Texto end
                end
            end
        end
    end
end

RunService.RenderStepped:Connect(updateAim)
task.spawn(function()
    while task.wait(0.5) do updateESP() end
end)
