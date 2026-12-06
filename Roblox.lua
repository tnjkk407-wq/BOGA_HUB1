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
mainFrame.Size = UDim2.new(0, 280, 0, 500) -- Aumentei a altura
mainFrame.Position = UDim2.new(0.5, -140, 0.5, -250)
mainFrame.BackgroundColor3 = C_Fundo
mainFrame.BorderSizePixel = 0
mainFrame.Parent = gui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", mainFrame)
stroke.Color = C_Azul stroke.Thickness = 1.5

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
title.Text = "BOGA HUB | MM2 V3.0"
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

-- Usando ScrollingFrame para caber tudo
local content = Instance.new("ScrollingFrame")
content.Size = UDim2.new(1, -20, 1, -45)
content.Position = UDim2.new(0, 10, 0, 40)
content.BackgroundTransparency = 1
content.ScrollBarThickness = 4
content.CanvasSize = UDim2.new(0, 0, 0, 700) -- Altura do conteúdo interno
content.Parent = mainFrame

local aimOn, invOn, hitboxOn, autoTiroOn, flyOn, noclipOn, flingOn, espOn = false, false, false, false, false, false, false, false
local speedValue = 16
local flySpeed = 50
local flyConnection = nil

-- Função Toggle
local function criarBotao(nome, yPos, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 30)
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
        callback(ativado)
    end)
    return btn
end

-- Função Slider
local function criarSlider(nome, yPos, minV, maxV, valorInicial, callback)
    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(1, 0, 0, 35)
    bg.Position = UDim2.new(0, 0, 0, yPos)
    bg.BackgroundTransparency = 1
    bg.Parent = content

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 0, 15)
    label.BackgroundTransparency = 1
    label.Text = nome .. ": " .. valorInicial
    label.TextColor3 = C_Texto
    label.Font = Enum.Font.GothamSemibold
    label.TextSize = 11
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = bg

    local barBg = Instance.new("Frame")
    barBg.Size = UDim2.new(1, 0, 0, 6)
    barBg.Position = UDim2.new(0, 0, 0, 20)
    barBg.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
    barBg.BorderSizePixel = 0
    barBg.Parent = bg
    Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

    local barFill = Instance.new("Frame")
    barFill.Size = UDim2.new((valorInicial - minV) / (maxV - minV), 0, 1, 0)
    barFill.BackgroundColor3 = C_Azul
    barFill.BorderSizePixel = 0
    barFill.Parent = barBg
    Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.Parent = barBg

    local draggingSlider = false
    btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingSlider = true
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingSlider = false
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local mousePos = UserInputService:GetMouseLocation().X
            local barPos = barBg.AbsolutePosition.X
            local barSize = barBg.AbsoluteSize.X
            local percent = math.clamp((mousePos - barPos) / barSize, 0, 1)
            
            barFill.Size = UDim2.new(percent, 0, 1, 0)
            local val = math.floor(minV + (maxV - minV) * percent)
            label.Text = nome .. ": " .. val
            callback(val)
        end
    end)
end

-- BOTÕES DO HUB
criarBotao("Aim Assist", 0, function(v) aimOn = v fov.Visible = v end)
criarBotao("Inventário", 35, function(v) invOn = v end)
criarBotao("Hitbox Faca", 70, function(v) hitboxOn = v end)
criarBotao("Auto-Tiro (Xerife)", 105, function(v) autoTiroOn = v end)
criarBotao("ESP Assassino (Vermelho)", 140, function(v) 
    espOn = v 
    if not v then
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then
                for _, v in pairs(p.Character:GetChildren()) do
                    if v.Name == "BogaESP" then v:Destroy() end
                end
            end
        end
    end
end)

criarBotao("Fly (Voar)", 175, function(v) 
    flyOn = v
    local char = LocalPlayer.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    if flyOn then
        local bv = Instance.new("BodyVelocity")
        bv.Name = "BogaFly"
        bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
        bv.Velocity = Vector3.zero
        bv.Parent = hrp
        
        flyConnection = RunService.RenderStepped:Connect(function()
            if not flyOn or not char or not char:FindFirstChild("HumanoidRootPart") then return end
            local moveDir = Vector3.zero
            
            -- Movimento baseado no toque na tela (Mobile)
            local touch = UserInputService:GetFocusedTextBox()
            local joystick = game.Players.LocalPlayer.PlayerGui:FindFirstChild("TouchGui")
            if joystick then
                local thumbstick = joystick:FindFirstChild("TouchControlFrame"):FindFirstChild("Thumbstick")
                if thumbstick then
                    local x = thumbstick.Position.X.Scale * 2 - 1
                    local y = -(thumbstick.Position.Y.Scale * 2 - 1)
                    moveDir = Vector3.new(x, 0, y)
                end
            end
            
            -- Se não tiver joystick (PC), usa WASD
            if moveDir.Magnitude == 0 then
                moveDir = Camera.CFrame.LookVector * (UserInputService:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
                moveDir = moveDir + (Camera.CFrame.LookVector * -1) * (UserInputService:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
                moveDir = moveDir + (Camera.CFrame.RightVector) * (UserInputService:IsKeyDown(Enum.KeyCode.D) and 1 or 0)
                moveDir = moveDir + (Camera.CFrame.RightVector * -1) * (UserInputService:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
            end
            
            if moveDir.Magnitude > 0 then
                char.HumanoidRootPart.Velocity = moveDir.Unit * flySpeed
            else
                char.HumanoidRootPart.Velocity = Vector3.new(0, 0, 0)
            end
        end)
    else
        if flyConnection then flyConnection:Disconnect() end
        local bv = hrp:FindFirstChild("BogaFly")
        if bv then bv:Destroy() end
        hrp.Velocity = Vector3.zero
    end
end)
criarSlider("Velocidade do Fly", 210, 20, 300, flySpeed, function(v) flySpeed = v end)

criarBotao("Speed (Correr)", 250, function(v) 
    local char = LocalPlayer.Character
    if char and char:FindFirstChildOfClass("Humanoid") then
        char.Humanoid.WalkSpeed = v and speedValue or 16
    end
end)
criarSlider("Velocidade do Speed", 285, 16, 200, speedValue, function(v) 
    speedValue = v
    local char = LocalPlayer.Character
    if char and char:FindFirstChildOfClass("Humanoid") then
        -- Pega o botão do Speed e vê se tá ON
        local btnSpeed = content:GetChildren()[9] 
        if btnSpeed and btnSpeed.Text:find("%[ON%]") then
            char.Humanoid.WalkSpeed = v
        end
    end
end)

criarBotao("Noclip (Atravessar)", 325, function(v) noclipOn = v end)

criarBotao("Fling 500 (Arremessar)", 360, function(v) flingOn = v end)

-- BOTÃO DE EMERGÊNCIA: DESBUGAR / IR PRO CHÃO
criarBotao("TP para o Chão (Desbugar)", 395, function(v) 
    local char = LocalPlayer.Character
    if char then
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.CFrame = CFrame.new(hrp.Position.X, 50, hrp.Position.Z)
        end
    end
    -- Desativa o botão automaticamente depois de clicar
    v = false
    for _, child in pairs(content:GetChildren()) do
        if child.Text and child.Text:find("TP para o Chão") then
            child.Text = "TP para o Chão (Desbugar) [OFF]"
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

-- Arrastar Janela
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

-- Minimizar
local minimizado = false
minBtn.MouseButton1Click:Connect(function()
    minimizado = not minimizado
    mainFrame.Size = minimizado and UDim2.new(0, 280, 0, 35) or UDim2.new(0, 280, 0, 500)
    content.Visible = not minimizado
    minBtn.Text = minimizado and "+" or "–"
end)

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

-- Lógica Fling 500
RunService.Stepped:Connect(function()
    if flingOn then
        local char = LocalPlayer.Character
        if char then
            for _, v in pairs(char:GetDescendants()) do
                if v:IsA("BasePart") then
                    v.Velocity = Vector3.new(500000, 500000, 500000) -- Fling Bruto
                end
            end
        end
    end
end)

-- Lógica ESP Assassino
RunService.RenderStepped:Connect(function()
    if not espOn then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local temFaca, _ = getItems(p)
            local hrp = p.Character:FindFirstChild("HumanoidRootPart")
            if hrp and temFaca then
                if not hrp:FindFirstChild("BogaESP") then
                    local box = Instance.new("SelectionBox")
                    box.Name = "BogaESP"
                    box.Adornee = hrp
                    box.Color3 = C_Vermelho
                    box.LineThickness = 0.1
                    box.Parent = hrp
                end
            else
                if hrp and hrp:FindFirstChild("BogaESP") then
                    hrp.BogaESP:Destroy()
                end
            end
        end
    end
end)

-- Atualização da Mira e Tiro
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
        if alvo then Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Camera.CFrame.Position, alvo.Position), 0.25) end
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

-- Loop Visual (Inventário e Hitbox)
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

                    if invOn and head then
                        local bb = head:FindFirstChild("BogaBB")
                        if not bb then
                            bb = Instance.new("BillboardGui") bb.Name = "BogaBB" bb.Size = UDim2.new(0, 100, 0, 30) bb.StudsOffset = Vector3.new(0, 2, 0) bb.AlwaysOnTop = true bb.Parent = head
                            local txt = Instance.new("TextLabel", bb) txt.Size = UDim2.new(1, 0, 1, 0) txt.BackgroundTransparency = 1 txt.Font = Enum.Font.GothamBold txt.TextSize = 14 txt.TextStrokeTransparency = 0.5
                        end
                        local txt = bb:FindFirstChildOfClass("TextLabel")
                        if txt then
                            if temFaca then txt.Text = "MURDER" txt.TextColor3 = C_Vermelho
                            elseif temPistola then txt.Text = "XERIFE" txt.TextColor3 = C_Azul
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
