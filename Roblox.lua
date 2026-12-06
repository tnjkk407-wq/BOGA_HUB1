local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local gui = Instance.new("ScreenGui")
gui.Name = "BogaHub_UI"
gui.ResetOnSpawn = false
gui.Parent = game:GetService("CoreGui")

local C_Azul = Color3.fromRGB(0, 170, 255)
local C_Vermelho = Color3.fromRGB(255, 60, 60)
local C_Fundo = Color3.fromRGB(18, 18, 22)
local C_Hover = Color3.fromRGB(35, 35, 42)
local C_Texto = Color3.fromRGB(240, 240, 240)

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 300, 0, 400)
mainFrame.Position = UDim2.new(0.5, -150, 0.5, -200)
mainFrame.BackgroundColor3 = C_Fundo
mainFrame.BorderSizePixel = 0
mainFrame.Parent = gui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", mainFrame)
stroke.Color = C_Azul stroke.Thickness = 1.5

-- Header e Arrastar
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
title.Text = "BOGA HUB | v4.0"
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

local dragging, dragInput, dragStart, startPos
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true dragStart = input.Position startPos = mainFrame.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
end)

-- SISTEMA DE ABAS
local tabContainer = Instance.new("Frame")
tabContainer.Size = UDim2.new(1, -20, 0, 30)
tabContainer.Position = UDim2.new(0, 10, 0, 40)
tabContainer.BackgroundTransparency = 1
tabContainer.Parent = mainFrame

local function criarAba(nome, xPos, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 85, 1, 0)
    btn.Position = UDim2.new(0, xPos, 0, 0)
    btn.BackgroundColor3 = C_Hover
    btn.Text = nome
    btn.TextColor3 = C_Texto
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.AutoButtonColor = false
    btn.Parent = tabContainer
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    btn.MouseButton1Click:Connect(callback)
    return btn
end

-- Conteúdo das Abas
local pageMain = Instance.new("ScrollingFrame")
pageMain.Size = UDim2.new(1, -20, 1, -80)
pageMain.Position = UDim2.new(0, 10, 0, 75)
pageMain.BackgroundTransparency = 1
pageMain.ScrollBarThickness = 3
pageMain.CanvasSize = UDim2.new(0, 0, 0, 450)
pageMain.Parent = mainFrame

local pageSkin = pageMain:Clone()
pageSkin.Name = "PageSkin"
pageSkin.Visible = false
pageSkin.CanvasSize = UDim2.new(0, 0, 0, 300)
pageSkin.Parent = mainFrame

local pageChat = pageMain:Clone()
pageChat.Name = "PageChat"
pageChat.Visible = false
pageChat.CanvasSize = UDim2.new(0, 0, 0, 200)
pageChat.Parent = mainFrame

-- Lógica de Trocar Aba
criarAba("Principal", 0, function()
    pageMain.Visible = true pageSkin.Visible = false pageChat.Visible = false
end)
criarAba("Skins/Emotes", 90, function()
    pageMain.Visible = false pageSkin.Visible = true pageChat.Visible = false
end)
criarAba("Chat", 180, function()
    pageMain.Visible = false pageSkin.Visible = false pageChat.Visible = true
end)

-- FUNÇÕES DE CRIAÇÃO DE BOTÕES
local function criarBotao(pai, nome, yPos, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 30)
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
        callback(ativado)
    end)
    return btn
end

local function criarBotaoAcao(pai, nome, yPos, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 30)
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
        btn.BackgroundColor3 = Color3.new(1,1,1)
        task.wait(0.1)
        btn.BackgroundColor3 = C_Hover
        callback()
    end)
    return btn
end

-- VARIÁVEIS DE ESTADO
local aimOn, invOn, hitboxOn, autoTiroOn, noclipOn, flingOn, espOn, spamChatOn = false, false, false, false, false, false, false, false
local speedValue = 16

-- ==========================================
-- ABA PRINCIPAL
-- ==========================================
criarBotao(pageMain, "Aim Assist", 0, function(v) aimOn = v fov.Visible = v end)
criarBotao(pageMain, "Inventário", 35, function(v) invOn = v end)
criarBotao(pageMain, "Hitbox Faca", 70, function(v) hitboxOn = v end)
criarBotao(pageMain, "Auto-Tiro (Xerife)", 105, function(v) autoTiroOn = v end)
criarBotao(pageMain, "ESP Assassino", 140, function(v) 
    espOn = v 
    if not v then
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                local esp = p.Character.HumanoidRootPart:FindFirstChild("BogaESP")
                if esp then esp:Destroy() end
            end
        end
    end
end)
criarBotao(pageMain, "Speed (Correr)", 175, function(v) 
    local char = LocalPlayer.Character
    if char and char:FindFirstChildOfClass("Humanoid") then
        char.Humanoid.WalkSpeed = v and speedValue or 16
    end
end)
criarBotao(pageMain, "Noclip (Atravessar)", 210, function(v) noclipOn = v end)
criarBotao(pageMain, "Fling 500 (Arremessar)", 245, function(v) flingOn = v end)

criarBotaoAcao(pageMain, "TP para o Chão (Desbugar)", 280, function() 
    local char = LocalPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        char.HumanoidRootPart.CFrame = CFrame.new(char.HumanoidRootPart.Position.X, 50, char.HumanoidRootPart.Position.Z)
    end
end)

-- ==========================================
-- ABA SKINS (EMOTES)
-- ==========================================
local function tocarEmote(idAnimacao)
    local char = LocalPlayer.Character
    if char then
        local anim = Instance.new("Animation")
        anim.AnimationId = "rbxassetid://" .. idAnimacao
        local track = char:FindFirstChildOfClass("Humanoid"):LoadAnimation(anim)
        track:Play()
        task.wait(3)
        track:Stop()
        anim:Destroy()
    end
end

criarBotaoAcao(pageSkin, "Dançar (Dance)", 0, function() tocarEmote("507771019") end)
criarBotaoAcao(pageSkin, "Rir (Laugh)", 35, function() tocarEmote("507770818") end)
criarBotaoAcao(pageSkin, "Acenar (Wave)", 70, function() tocarEmote("507770239") end)
criarBotaoAcao(pageSkin, "Apontar (Point)", 105, function() tocarEmote("507770453") end)

-- ==========================================
-- ABA CHAT
-- ==========================================
criarBotao(pageChat, "Spam 'ez fácil' no Chat", 0, function(v) spamChatOn = v end)
criarBotaoAcao(pageChat, "Mandar 'ez fácil' 1x", 35, function() 
    game:GetService("ReplicatedStorage").DefaultChatSystemChatEvents.SayMessageRequest:FireServer("ez fácil", "All")
end)

task.spawn(function()
    while task.wait(1) do
        if spamChatOn then
            pcall(function()
                game:GetService("ReplicatedStorage").DefaultChatSystemChatEvents.SayMessageRequest:FireServer("ez fácil", "All")
            end)
        end
    end
end)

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
fovStroke.Color = C_Azul fovStroke.Thickness = 1.5 fovStroke.Transparency = 0.3

-- MINIMIZAR
local minimizado = false
minBtn.MouseButton1Click:Connect(function()
    minimizado = not minimizado
    mainFrame.Size = minimizado and UDim2.new(0, 300, 0, 35) or UDim2.new(0, 300, 0, 400)
    pageMain.Visible = not minimizado and true or false
    pageSkin.Visible = false
    pageChat.Visible = false
    tabContainer.Visible = not minimizado
    minBtn.Text = minimizado and "+" or "–"
end)

-- LÓGICA DE ITENS
local function getItems(plr)
    local temFaca, temPistola = false, false
    if not plr.Character then return temFaca, temPistola end
    for _, tool in pairs(plr.Character:GetChildren()) do
        if tool:IsA("Tool") then
            if tool.Name:lower() == "knife" then temFaca = true end
            if tool.Name:lower() == "gun" then temPistola = true end
        end
    end
    local bp = plr:FindFirstChild("Backpack")
    if bp then
        for _, tool in pairs(bp:GetChildren()) do
            if tool:IsA("Tool") then
                if tool.Name:lower() == "knife" then temFaca = true end
                if tool.Name:lower() == "gun" then temPistola = true end
            end
        end
    end
    return temFaca, temPistola
end

-- NOCLIP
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

-- FLING REAL (Gira o personagem na velocidade da luz)
local flingLoop = RunService.Heartbeat:Connect(function()
    if flingOn then
        local char = LocalPlayer.Character
        if char then
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if hrp then
                for _, v in pairs(char:GetDescendants()) do
                    if v:IsA("BasePart") then
                        v.CanCollide = false
                        v.Velocity = Vector3.new(0, 500000, 0) -- Força Van der Graaf
                        v.RotVelocity = Vector3.new(500000, 500000, 500000) -- Gira insanamente
                    end
                end
            end
        end
    end
end)

-- AIMBOT E AUTO TIRO
RunService.RenderStepped:Connect(function()
    local estouComFaca = false
    local estouComPistola = false
    local char = LocalPlayer.Character
    
    if char then
        for _, tool in pairs(char:GetChildren()) do
            if tool:IsA("Tool") then
                if tool.Name:lower() == "knife" then estouComFaca = true end
                if tool.Name:lower() == "gun" then estouComPistola = true end
            end
        end
    end

    if aimOn and (estouComFaca or estouComPistola) then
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
                        if dist < menorDist then menorDist = dist alvo = torso end
                    end
                end
            end
        end
        if alvo then 
            -- Conserto do Aimbot para não travar
            local lookCFrame = CFrame.lookAt(Camera.CFrame.Position, alvo.Position)
            Camera.CFrame = Camera.CFrame:Lerp(lookCFrame, 0.25) 
        end
    end

    if autoTiroOn and estouComPistola then
        local assassino = nil
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                local temFaca = getItems(p)
                if temFaca then
                    assassino = p.Character:FindFirstChild("UpperTorso") or p.Character:FindFirstChild("Torso") or p.Character:FindFirstChild("HumanoidRootPart")
                    if assassino then break end
                end
            end
        end
        
        if assassino then
            Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Camera.CFrame.Position, assassino.Position), 0.8)
            VirtualUser:Button1Down(Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2))
            VirtualUser:Button1Up(Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2))
        end
    end
end)

-- LOOP VISUAL
task.spawn(function()
    while task.wait(0.3) do
        pcall(function()
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then
                    local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                    local head = p.Character:FindFirstChild("Head")
                    local temFaca, temPistola = getItems(p)
                    
                    if hitboxOn and hrp and temFaca then
                        hrp.Size = Vector3.new(8, 8, 8) hrp.Transparency = 0.5
                    elseif hrp and hrp.Size == Vector3.new(8,8,8) then
                        hrp.Size = Vector3.new(2, 2, 1) hrp.Transparency = 1
                    end

                    if espOn and hrp and temFaca then
                        if not hrp:FindFirstChild("BogaESP") then
                            local box = Instance.new("SelectionBox")
                            box.Name = "BogaESP"
                            box.Adornee = hrp
                            box.Color3 = C_Vermelho
                            box.LineThickness = 0.1
                            box.Parent = hrp
                        end
                    end

                    if invOn and head then
                        local bb = head:FindFirstChild("BogaBB")
                        if not bb then
                            bb = Instance.new("BillboardGui") bb.Name = "BogaBB" bb.Size = UDim2.new(0, 100, 0, 30) bb.StudsOffset = Vector3.new(0, 2, 0) bb.AlwaysOnTop = true bb.Parent = head
                            local txt = Instance.new("TextLabel", bb) txt.Size = UDim2.new(1, 0, 1, 0) txt.BackgroundTransparency = 1 txt.Font = Enum.Font.GothamBold txt.TextSize = 14 txt.TextStrokeTransparency = 0.5
                        end
                        local txt = bb:FindFirstChildOfClass("TextLabel")
                        if txt then
                            if temFaca then txt.Text = "🔪 Knife" txt.TextColor3 = C_Vermelho
                            elseif temPistola then txt.Text = "🔫 Gun" txt.TextColor3 = C_Azul
                            else txt.Text = "Inocente" txt.TextColor3 = Color3.new(1, 1, 1) end
                        end
                    elseif not invOn and head then
                        local bb = head:FindFirstChild("BogaBB") if bb then bb:Destroy() end
                    end
                end
            end
        end)
    end
end)
