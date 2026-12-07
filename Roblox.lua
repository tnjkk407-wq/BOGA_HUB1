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
mainFrame.Size = UDim2.new(0, 260, 0, 400)
mainFrame.Position = UDim2.new(0.5, -130, 0.5, -200)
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

-- SISTEMA DE ABAS
local tabContainer = Instance.new("Frame")
tabContainer.Size = UDim2.new(1, -20, 0, 30)
tabContainer.Position = UDim2.new(0, 10, 0, 45)
tabContainer.BackgroundTransparency = 1
tabContainer.Parent = mainFrame

local function criarAba(nome, xPos, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 75, 1, 0)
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

-- Páginas
local pageCombate = Instance.new("ScrollingFrame")
pageCombate.Size = UDim2.new(1, -20, 1, -85)
pageCombate.Position = UDim2.new(0, 10, 0, 80)
pageCombate.BackgroundTransparency = 1
pageCombate.ScrollBarThickness = 3
pageCombate.CanvasSize = UDim2.new(0, 0, 0, 400)
pageCombate.Parent = mainFrame

local pageMovimento = pageCombate:Clone()
pageMovimento.Name = "PageMovimento"
pageMovimento.Visible = false
pageMovimento.Parent = mainFrame

local pageFarm = pageCombate:Clone()
pageFarm.Name = "PageFarm"
pageFarm.Visible = false
pageFarm.Parent = mainFrame

local pageTP = pageCombate:Clone()
pageTP.Name = "PageTP"
pageTP.Visible = false
pageTP.Parent = mainFrame

criarAba("Combate", 0, function() pageCombate.Visible = true pageMovimento.Visible = false pageFarm.Visible = false pageTP.Visible = false end)
criarAba("Movimento", 78, function() pageCombate.Visible = false pageMovimento.Visible = true pageFarm.Visible = false pageTP.Visible = false end)
criarAba("Farm/TP", 156, function() pageCombate.Visible = false pageMovimento.Visible = false pageFarm.Visible = true pageTP.Visible = false end)
criarAba("Jogadores", 234, function() pageCombate.Visible = false pageMovimento.Visible = false pageFarm.Visible = false pageTP.Visible = true atualizarListaTP() end)

-- Funções de criação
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
        btn.BackgroundColor3 = ativado and C_Roxo or C_Hover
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

-- Variáveis de Estado
local aimOn, espOn, noclipOn, hitboxOn, autoKillOn, flyOn = false, false, false, false, false, false
local zonaSafeOn, tpGunOn, tpAllOn, tpXerifeOn = false, false, false, false
local speedValue = 16

-- ==========================================
-- ABA COMBATE
-- ==========================================
criarBotao(pageCombate, "Aimbot (Gruda Todos)", 0, function(v) aimOn = v fov.Visible = v end)
criarBotao(pageCombate, "Auto-Kill (Matar Auto)", 40, function(v) autoKillOn = v end)
criarBotao(pageCombate, "Boneco Gigante (Hitbox)", 80, function(v) hitboxOn = v end)
criarBotao(pageCombate, "ESP (Ver Cargos)", 120, function(v) 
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

-- ==========================================
-- ABA MOVIMENTO
-- ==========================================
criarBotao(pageMovimento, "Speed (Correr)", 0, function(v) 
    local char = LocalPlayer.Character
    if char and char:FindFirstChildOfClass("Humanoid") then
        char.Humanoid.WalkSpeed = v and speedValue or 16
    end
end)

local function criarSlider(pai, nome, yPos, minV, maxV, valorInicial, callback)
    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(1, 0, 0, 35)
    bg.Position = UDim2.new(0, 0, 0, yPos)
    bg.BackgroundTransparency = 1
    bg.Parent = pai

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
    barBg.BackgroundColor3 = Color3.fromRGB(45, 25, 45)
    barBg.BorderSizePixel = 0
    barBg.Parent = bg
    Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

    local barFill = Instance.new("Frame")
    barFill.Size = UDim2.new((valorInicial - minV) / (maxV - minV), 0, 1, 0)
    barFill.BackgroundColor3 = C_Sangue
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

criarSlider(pageMovimento, "Velocidade", 40, 16, 150, speedValue, function(v) 
    speedValue = v
    local char = LocalPlayer.Character
    if char and char:FindFirstChildOfClass("Humanoid") then
        char.Humanoid.WalkSpeed = v
    end
end)

criarBotao(pageMovimento, "Fly (Voar)", 85, function(v) flyOn = v end)
criarBotao(pageMovimento, "Noclip (Atravessar)", 125, function(v) noclipOn = v end)

-- ==========================================
-- ABA FARM / TP
-- ==========================================
criarBotao(pageFarm, "Auto Farm (Moedas)", 0, function(v) zonaSafeOn = v end)
criarBotao(pageFarm, "TP Xerife Morto (Gun)", 40, function(v) tpGunOn = v end)
criarBotao(pageFarm, "TP All (Matar Geral)", 80, function(v) tpAllOn = v end)
criarBotao(pageFarm, "TP Xerife (Atrás do Murder)", 120, function(v) tpXerifeOn = v end)

-- ==========================================
-- ABA JOGADORES (TP)
-- ==========================================
local function atualizarListaTP()
    for _, child in pairs(pageTP:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    local y = 0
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

criarBotaoAcao(pageTP, "🔄 Atualizar Lista", 0, function() atualizarListaTP() end)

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
fovStroke.Color = C_Sangue fovStroke.Thickness = 1.5 fovStroke.Transparency = 0.3

-- Arrastar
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
        TweenService:Create(mainFrame, TweenInfo.new(0.3), {Size = UDim2.new(0, 260, 0, 35)}):Play()
        tabContainer.Visible = false
        pageCombate.Visible = false pageMovimento.Visible = false pageFarm.Visible = false pageTP.Visible = false
        minBtn.Text = "+"
    else
        TweenService:Create(mainFrame, TweenInfo.new(0.3), {Size = UDim2.new(0, 260, 0, 400)}):Play()
        tabContainer.Visible = true
        pageCombate.Visible = true
        minBtn.Text = "–"
    end
end)

-- LÓGICA DE NOCLIP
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

-- LÓGICA DE FLY
RunService.Stepped:Connect(function()
    if flyOn then
        local char = LocalPlayer.Character
        if char and char:FindFirstChild("HumanoidRootPart") then
            if not char.HumanoidRootPart:FindFirstChild("VampireFly") then
                local bv = Instance.new("BodyVelocity")
                bv.Name = "VampireFly"
                bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
                bv.Velocity = Vector3.new(0, 0, 0)
                bv.Parent = char.HumanoidRootPart
            end
            
            local hrp = char.HumanoidRootPart
            local moveDir = Vector3.zero
            local camera = workspace.CurrentCamera
            
            local joy = LocalPlayer.PlayerGui:FindFirstChild("TouchGui")
            if joy then
                local thumb = joy:FindFirstChild("TouchControlFrame") and joy.TouchControlFrame:FindFirstChild("Thumbstick")
                if thumb then
                    local x = thumb.Position.X.Scale * 2 - 1
                    local y = -(thumb.Position.Y.Scale * 2 - 1)
                    moveDir = Vector3.new(x, 0, y)
                end
            else
                if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir = moveDir + camera.CFrame.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir = moveDir - camera.CFrame.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir = moveDir - camera.CFrame.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir = moveDir + camera.CFrame.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir = moveDir + Vector3.new(0, 1, 0) end
                if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then moveDir = moveDir - Vector3.new(0, 1, 0) end
            end
            
            if moveDir.Magnitude > 0 then
                hrp.Velocity = moveDir.Unit * 50
            else
                hrp.Velocity = Vector3.new(0, 0, 0)
            end
        end
    else
        local char = LocalPlayer.Character
        if char and char:FindFirstChild("HumanoidRootPart") then
            local bv = char.HumanoidRootPart:FindFirstChild("VampireFly")
            if bv then bv:Destroy() end
        end
    end
end)

-- LÓGICA DE CARGOS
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

-- LÓGICA DE BONECO GIGANTE
RunService.Stepped:Connect(function()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local hrp = p.Character:FindFirstChild("HumanoidRootPart")
            local torso = p.Character:FindFirstChild("UpperTorso") or p.Character:FindFirstChild("Torso")
            local head = p.Character:FindFirstChild("Head")
            
            if hum and hrp then
                if hitboxOn then
                    pcall(function() hum:ScaleTo(3) end)
                    hrp.Size = Vector3.new(12, 12, 12) hrp.Transparency = 0.5 hrp.CanCollide = false
                    if torso then torso.Size = Vector3.new(10, 10, 10) torso.Transparency = 0.5 end
                    if head then head.Size = Vector3.new(6, 6, 6) end
                else
                    pcall(function() hum:ScaleTo(1) end)
                    if hrp.Size == Vector3.new(12, 12, 12) then hrp.Size = Vector3.new(2, 2, 1) hrp.Transparency = 1 end
                    if torso and torso.Size == Vector3.new(10, 10, 10) then torso.Size = Vector3.new(2, 2, 1) torso.Transparency = 0 end
                    if head and head.Size == Vector3.new(6, 6, 6) then head.Size = Vector3.new(1, 1, 1) end
                end
            end
        end
    end
end)

-- LÓGICA DE AIMBOT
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
    if alvo then Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Camera.CFrame.Position, alvo.Position), 0.35) end
end

-- LÓGICA DE AUTO KILL
task.spawn(function()
    while task.wait(0.1) do
        if autoKillOn then
            local meuCargo = getCargo(LocalPlayer)
            local char = LocalPlayer.Character
            
            if char and char:FindFirstChild("HumanoidRootPart") then
                if meuCargo == "Murder" then
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= LocalPlayer and p.Character then
                            local hrpAlvo = p.Character:FindFirstChild("HumanoidRootPart")
                            if hrpAlvo then
                                local dist = (char.HumanoidRootPart.Position - hrpAlvo.Position).Magnitude
                                if dist < 15 then
                                    game:GetService("VirtualUser"):Button1Down(Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2))
                                    task.wait(0.1)
                                    game:GetService("VirtualUser"):Button1Up(Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2))
                                end
                            end
                        end
                    end
                elseif meuCargo == "Xerife" then
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= LocalPlayer and p.Character and getCargo(p) == "Murder" then
                            local hrpMurder = p.Character:FindFirstChild("HumanoidRootPart")
                            if hrpMurder then
                                Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Camera.CFrame.Position, hrpMurder.Position), 0.8)
                                game:GetService("VirtualUser"):Button1Down(Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2))
                                task.wait(0.1)
                                game:GetService("VirtualUser"):Button1Up(Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2))
                            end
                        end
                    end
                end
            end
        end
    end
end)

-- LÓGICA DE AUTO FARM
task.spawn(function()
    while task.wait(0.1) do
        if zonaSafeOn then
            local char = LocalPlayer.Character
            if char and char:FindFirstChild("HumanoidRootPart") then
                local moedaAchada = nil
                for _, v in pairs(workspace:GetDescendants()) do
                    if v:IsA("BasePart") or v:IsA("MeshPart") then
                        local n = v.Name:lower()
                        if n:find("coin") or n:find("moeda") or n:find("cash") or n:find("money") or n == "part" then
                            if v.Size.Magnitude < 5 then
                                moedaAchada = v
                                break
                            end
                        end
                    end
                end
                if moedaAchada then char:PivotTo(CFrame.new(moedaAchada.Position + Vector3.new(0, 3, 0))) end
            end
        end
    end
end)

-- LÓGICA DE TP GUN
task.spawn(function()
    while task.wait(0.5) do
        if tpGunOn then
            local char = LocalPlayer.Character
            if char and char:FindFirstChild("HumanoidRootPart") then
                local gunAchada = nil
                if getnilinstances then
                    for _, v in pairs(getnilinstances()) do
                        pcall(function()
                            if v:IsA("Tool") and (v.Name:lower():find("gun") or v.Name:lower():find("xerife") or v.Name:lower():find("pistol")) then
                                if v.Parent == workspace then gunAchada = v end
                            end
                        end)
                        if gunAchada then break end
                    end
                end
                if not gunAchada then
                    for _, v in pairs(workspace:GetDescendants()) do
                        if v:IsA("Tool") and (v.Name:lower():find("gun") or v.Name:lower():find("xerife")) then
                            gunAchada = v
                            break
                        end
                    end
                end
                if gunAchada then
                    local pos = nil
                    if gunAchada:FindFirstChild("Handle") then pos = gunAchada.Handle.Position
                    elseif gunAchada:IsA("BasePart") then pos = gunAchada.Position end
                    if pos then
                        char:PivotTo(CFrame.new(pos + Vector3.new(0, 2, 0)))
                        task.wait(0.2)
                        gunAchada.Parent = LocalPlayer.Backpack
                    end
                end
            end
        end
    end
end)

-- LÓGICA DE TP ALL
task.spawn(function()
    while task.wait(0.4) do
        if tpAllOn then
            local char = LocalPlayer.Character
            if char and char:FindFirstChild("HumanoidRootPart") then
                local meuCargo = getCargo(LocalPlayer)
                if meuCargo == "Murder" then
                    local alvoMaisProximo = nil
                    local menorDist = 9999
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= LocalPlayer and p.Character and getCargo(p) ~= "Murder" then
                            local hrpAlvo = p.Character:FindFirstChild("HumanoidRootPart")
                            local humAlvo = p.Character:FindFirstChildOfClass("Humanoid")
                            if hrpAlvo and humAlvo and humAlvo.Health > 0 then
                                local dist = (char.HumanoidRootPart.Position - hrpAlvo.Position).Magnitude
                                if dist < menorDist then menorDist = dist alvoMaisProximo = hrpAlvo end
                            end
                        end
                    end
                    if alvoMaisProximo then char:PivotTo(alvoMaisProximo.CFrame * CFrame.new(0, 0, 3)) end
                end
            end
        end
    end
end)

-- LÓGICA DE TP XERIFE
task.spawn(function()
    while task.wait(0.4) do
        if tpXerifeOn then
            local char = LocalPlayer.Character
            if char and char:FindFirstChild("HumanoidRootPart") then
                local meuCargo = getCargo(LocalPlayer)
                if meuCargo == "Xerife" then
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= LocalPlayer and p.Character and getCargo(p) == "Murder" then
                            local hrpMurder = p.Character:FindFirstChild("HumanoidRootPart")
                            if hrpMurder then
                                char:PivotTo(hrpMurder.CFrame * CFrame.new(0, 0, 3))
                                break
                            end
                        end
                    end
                end
            end
        end
    end
end)

-- LÓGICA DE ESP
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
