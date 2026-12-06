local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local Lighting = game:GetService("Lighting")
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
title.Text = "BOGA HUB | v1.0"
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

local tabContainer = Instance.new("Frame")
tabContainer.Size = UDim2.new(1, -20, 0, 30)
tabContainer.Position = UDim2.new(0, 10, 0, 40)
tabContainer.BackgroundTransparency = 1
tabContainer.Parent = mainFrame

local function criarAba(nome, xPos, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 135, 1, 0)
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

local pageMain = Instance.new("ScrollingFrame")
pageMain.Size = UDim2.new(1, -20, 1, -80)
pageMain.Position = UDim2.new(0, 10, 0, 75)
pageMain.BackgroundTransparency = 1
pageMain.ScrollBarThickness = 3
pageMain.CanvasSize = UDim2.new(0, 0, 0, 400)
pageMain.Parent = mainFrame

local pageTP = pageMain:Clone()
pageTP.Name = "PageTP"
pageTP.Visible = false
pageTP.CanvasSize = UDim2.new(0, 0, 0, 500)
pageTP.Parent = mainFrame

criarAba("Principal", 0, function()
    pageMain.Visible = true pageTP.Visible = false
end)
criarAba("TP Jogadores", 145, function()
    pageMain.Visible = false pageTP.Visible = true
    atualizarListaTP()
end)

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
        btn.BackgroundColor3 = C_Azul
        task.wait(0.1)
        btn.BackgroundColor3 = C_Hover
        callback()
    end)
    return btn
end

local function criarSlider(nome, yPos, minV, maxV, valorInicial, callback)
    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(1, 0, 0, 35)
    bg.Position = UDim2.new(0, 0, 0, yPos)
    bg.BackgroundTransparency = 1
    bg.Parent = pageMain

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

local aimOn, invOn, noclipOn, espOn, flingOn, fpsOn = false, false, false, false, false, false
local speedValue = 16

criarBotao(pageMain, "Aim Assist + Auto-Tiro", 0, function(v) aimOn = v fov.Visible = v end)
criarBotao(pageMain, "Inventário", 35, function(v) invOn = v end)
criarBotao(pageMain, "ESP MURDER (Vermelho)", 70, function(v) 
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
criarBotao(pageMain, "Speed (Correr)", 105, function(v) 
    local char = LocalPlayer.Character
    if char and char:FindFirstChildOfClass("Humanoid") then
        char.Humanoid.WalkSpeed = v and speedValue or 16
    end
end)
criarSlider("Velocidade do Speed", 140, 16, 200, speedValue, function(v) 
    speedValue = v
    local char = LocalPlayer.Character
    if char and char:FindFirstChildOfClass("Humanoid") then
        char.Humanoid.WalkSpeed = v
    end
end)
criarBotao(pageMain, "Noclip (Atravessar)", 180, function(v) noclipOn = v end)
criarBotao(pageMain, "Fling 500 (Arremessar)", 215, function(v) flingOn = v end)

criarBotao(pageMain, "FPS Boost (Modo Liso)", 250, function(v)
    fpsOn = v
    if fpsOn then
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 9e9
        Lighting.Brightness = 0
        for _, v in pairs(Lighting:GetChildren()) do
            if v:IsA("Sky") or v:IsA("Atmosphere") or v:IsA("BloomEffect") or v:IsA("BlurEffect") or v:IsA("SunRaysEffect") then
                v:Destroy()
            end
        end
        settings().Rendering.QualityLevel = 1
        for _, v in pairs(workspace:GetDescendants()) do
            if v:IsA("BasePart") or v:IsA("MeshPart") then
                v.Material = Enum.Material.SmoothPlastic
                v.Reflectance = 0
            elseif v:IsA("Decal") or v:IsA("Texture") then
                v.Transparency = 1
            elseif v:IsA("ParticleEmitter") or v:IsA("Fire") or v:IsA("Smoke") or v:IsA("Sparkles") then
                v.Enabled = false
            end
        end
    else
        Lighting.GlobalShadows = true
        Lighting.Brightness = 2
        settings().Rendering.QualityLevel = 10
    end
end)

local listaY = 0
local function atualizarListaTP()
    for _, child in pairs(pageTP:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end
    listaY = 0
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            criarBotaoAcao(pageTP, "TP -> " .. p.Name, listaY, function()
                local char = LocalPlayer.Character
                local alvoChar = p.Character
                if char and alvoChar and alvoChar:FindFirstChild("HumanoidRootPart") then
                    char:PivotTo(alvoChar.HumanoidRootPart.CFrame * CFrame.new(0, 3, 0))
                end
            end)
            listaY = listaY + 35
        end
    end
end
criarBotaoAcao(pageTP, "🔄 Atualizar Lista", 0, function() atualizarListaTP() end)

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

local minimizado = false
minBtn.MouseButton1Click:Connect(function()
    minimizado = not minimizado
    mainFrame.Size = minimizado and UDim2.new(0, 300, 0, 35) or UDim2.new(0, 300, 0, 400)
    pageMain.Visible = not minimizado and true or false
    pageTP.Visible = false
    tabContainer.Visible = not minimizado
    minBtn.Text = minimizado and "+" or "–"
end)

-- LÓGICA DE ITENS (MURDER e XERIFE)
local function getItems(plr)
    local temMurder, temXerife = false, false
    if not plr.Character then return temMurder, temXerife end
    
    -- Checa na mão
    for _, tool in pairs(plr.Character:GetChildren()) do
        if tool:IsA("Tool") then
            if tool.Name:upper() == "MURDER" then temMurder = true end
            if tool.Name:upper() == "XERIFE" then temXerife = true end
        end
    end
    
    -- Checa na mochila
    local bp = plr:FindFirstChild("Backpack")
    if bp then
        for _, tool in pairs(bp:GetChildren()) do
            if tool:IsA("Tool") then
                if tool.Name:upper() == "MURDER" then temMurder = true end
                if tool.Name:upper() == "XERIFE" then temXerife = true end
            end
        end
    end
    return temMurder, temXerife
end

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

local flingLoop = RunService.Heartbeat:Connect(function()
    if flingOn then
        local char = LocalPlayer.Character
        if char and char:FindFirstChild("HumanoidRootPart") then
            for _, v in pairs(char:GetDescendants()) do
                if v:IsA("BasePart") then
                    v.CanCollide = false
                    v.Velocity = Vector3.new(0, 500000, 0)
                    v.RotVelocity = Vector3.new(500000, 500000, 500000)
                end
            end
        end
    end
end)

-- AIMBOT DEFINITIVO (MURDER / XERIFE)
RunService.RenderStepped:Connect(function()
    local estouComMurder = false
    local estouComXerife = false
    local char = LocalPlayer.Character
    
    if char then
        for _, tool in pairs(char:GetChildren()) do
            if tool:IsA("Tool") then
                if tool.Name:upper() == "MURDER" then estouComMurder = true end
                if tool.Name:upper() == "XERIFE" then estouComXerife = true end
            end
        end
    end

    -- Só ativa se estiver com MURDER ou XERIFE na mão
    if aimOn and (estouComMurder or estouComXerife) then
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
            local lookCFrame = CFrame.lookAt(Camera.CFrame.Position, alvo.Position)
            Camera.CFrame = Camera.CFrame:Lerp(lookCFrame, 0.3)
            
            -- Auto-Tiro (só se tiver com a XERIFE)
            if estouComXerife then
                VirtualUser:Button1Down(Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2))
                task.wait(0.01)
                VirtualUser:Button1Up(Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2))
            end
        end
    end
end)

-- LOOP VISUAL (INVENTÁRIO E ESP)
task.spawn(function()
    while task.wait(0.3) do
        pcall(function()
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then
                    local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                    local head = p.Character:FindFirstChild("Head")
                    local temMurder, temXerife = getItems(p)
                    
                    if espOn and hrp and temMurder then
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
                            if temMurder then txt.Text = "🔪 MURDER" txt.TextColor3 = C_Vermelho
                            elseif temXerife then txt.Text = "🔫 XERIFE" txt.TextColor3 = C_Azul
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
