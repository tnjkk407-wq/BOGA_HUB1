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
local C_Fundo = Color3.fromRGB(18, 18, 22)
local C_Hover = Color3.fromRGB(35, 35, 42)
local C_Texto = Color3.fromRGB(240, 240, 240)

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 280, 0, 380)
mainFrame.Position = UDim2.new(0.5, -140, 0.5, -190)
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
title.Text = "BOGA HUB | MM2 V2.0"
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
local flyOn, noclipOn, espOn = false, false, false
local speedValue = 16
local flySpeed = 50
local flyConnection = nil

-- Função para criar Toggle Buttons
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

-- Função para criar Sliders (Barrinhas de Velocidade)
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

-- Adicionando os Botões e Sliders
criarBotao("Fly", 0, function(v) 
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
            local moveDir = Camera.CFrame.LookVector * (UserInputService:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
            moveDir = moveDir + (Camera.CFrame.LookVector * -1) * (UserInputService:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
            moveDir = moveDir + (Camera.CFrame.RightVector) * (UserInputService:IsKeyDown(Enum.KeyCode.D) and 1 or 0)
            moveDir = moveDir + (Camera.CFrame.RightVector * -1) * (UserInputService:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
            
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir = moveDir + Vector3.new(0, 1, 0) end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then moveDir = moveDir + Vector3.new(0, -1, 0) end
            
            if moveDir.Magnitude > 0 then
                char.HumanoidRootPart.Velocity = moveDir.Unit * flySpeed
            else
                char.HumanoidRootPart.Velocity = Vector3.zero
            end
        end)
    else
        if flyConnection then flyConnection:Disconnect() end
        local bv = hrp:FindFirstChild("BogaFly")
        if bv then bv:Destroy() end
        hrp.Velocity = Vector3.zero
    end
end)

criarSlider("Velocidade do Fly", 35, 10, 500, flySpeed, function(v) flySpeed = v end)

criarBotao("Speed", 75, function(v) 
    local char = LocalPlayer.Character
    if char and char:FindFirstChildOfClass("Humanoid") then
        char.Humanoid.WalkSpeed = v and speedValue or 16
    end
end)

criarSlider("Velocidade do Speed", 110, 16, 200, speedValue, function(v) 
    speedValue = v
    local char = LocalPlayer.Character
    if char and char:FindFirstChildOfClass("Humanoid") then
        -- Só aplica se o botão de Speed estiver ligado
        local btnSpeed = content:GetChildren()[6] -- Referência ao botão Speed
        if btnSpeed and btnSpeed.Text:find("%[ON%]") then
            char.Humanoid.WalkSpeed = v
        end
    end
end)

criarBotao("NOCLIP", 150, function(v) noclipOn = v end)

criarBotao("ESP GUN", 185, function(v) 
    espOn = v 
    if not v then
        for _, v in pairs(workspace:GetChildren()) do
            if v.Name == "BogaESPLine" then v:Destroy() end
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
    mainFrame.Size = minimizado and UDim2.new(0, 280, 0, 35) or UDim2.new(0, 280, 0, 380)
    content.Visible = not minimizado
    minBtn.Text = minimizado and "+" or "–"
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

-- Lógica ESP Gun
RunService.RenderStepped:Connect(function()
    if not espOn then return end
    local char = LocalPlayer.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then return end
    local hrp = char.HumanoidRootPart

    local gunPos = nil
    for _, v in pairs(workspace:GetDescendants()) do
        if v.Name == "Gun" and (v:IsA("Tool") or v:IsA("Model")) then
            if v:FindFirstChild("Handle") then gunPos = v.Handle.Position
            elseif v:FindFirstChild("HumanoidRootPart") then gunPos = v.HumanoidRootPart.Position
            elseif v:IsA("BasePart") then gunPos = v.Position
            end
            if gunPos then break end
        end
    end

    local espLine = workspace:FindFirstChild("BogaESPLine")
    if gunPos then
        if not espLine then
            espLine = Instance.new("Part")
            espLine.Name = "BogaESPLine"
            espLine.Anchored = true
            espLine.CanCollide = false
            espLine.Material = Enum.Material.Neon
            espLine.Color = C_Azul
            espLine.Transparency = 0.5
            espLine.Parent = workspace
        end
        local distance = (hrp.Position - gunPos).Magnitude
        espLine.Size = Vector3.new(0.2, 0.2, distance)
        espLine.CFrame = CFrame.lookAt(hrp.Position, gunPos) * CFrame.new(0, 0, -distance/2)
    elseif espLine then
        espLine:Destroy()
    end
end)
