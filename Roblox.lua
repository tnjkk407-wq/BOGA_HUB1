local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local gui = Instance.new("ScreenGui")
gui.Name = "VampireMurder_UI"
gui.ResetOnSpawn = false
gui.Parent = game:GetService("CoreGui")

local C_Sangue = Color3.fromRGB(180, 0, 0)
local C_Roxo = Color3.fromRGB(120, 0, 180)
local C_Fundo = Color3.fromRGB(10, 5, 10)
local C_Hover = Color3.fromRGB(25, 15, 25)
local C_Texto = Color3.fromRGB(220, 220, 220)

local mainFrame = Instance.new("Frame")
mainFrame.Name = "Main"
mainFrame.Size = UDim2.new(0, 280, 0, 500)
mainFrame.Position = UDim2.new(0.5, -140, 0.5, -250)
mainFrame.BackgroundColor3 = C_Fundo
mainFrame.BorderSizePixel = 0
mainFrame.Parent = gui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", mainFrame)
stroke.Color = C_Sangue stroke.Thickness = 1.5

-- Header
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

-- Sistema de Abas
local tabContainer = Instance.new("Frame")
tabContainer.Size = UDim2.new(1, -20, 0, 30)
tabContainer.Position = UDim2.new(0, 10, 0, 45)
tabContainer.BackgroundTransparency = 1
tabContainer.Parent = mainFrame

local function criarAba(nome, xPos, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 81, 1, 0)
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

local pageMain = Instance.new("ScrollingFrame")
pageMain.Size = UDim2.new(1, -20, 1, -85)
pageMain.Position = UDim2.new(0, 10, 0, 80)
pageMain.BackgroundTransparency = 1
pageMain.ScrollBarThickness = 3
pageMain.CanvasSize = UDim2.new(0, 0, 0, 600)
pageMain.Parent = mainFrame

local pageKeys = pageMain:Clone()
pageKeys.Name = "PageKeys"
pageKeys.Visible = false
pageKeys.CanvasSize = UDim2.new(0, 0, 0, 600)
pageKeys.Parent = mainFrame

criarAba("Principal", 0, function() pageMain.Visible = true pageKeys.Visible = false end)
criarAba("Fling", 83, function() pageMain.Visible = false pageKeys.Visible = true atualizarFlingList() end)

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

-- Variáveis
local aimOn, espOn, noclipOn, autoFarmOn, hitboxOn = false, false, false, false, false
local tpGunOn, tpAllOn, autoKillOn, flyOn = false, false, false, false
local flingAlvo = nil

-- Página Principal
criarBotao(pageMain, "Aimbot (Gruda Todos)", 0, function(v) aimOn = v fov.Visible = v end)
criarBotao(pageMain, "Auto-Kill (Matar Auto)", 40, function(v) autoKillOn = v end)
criarBotao(pageMain, "Boneco Gigante (Largo)", 80, function(v) hitboxOn = v end)
criarBotao(pageMain, "ESP (Ver Cargos)", 120, function(v) 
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
criarBotao(pageMain, "Speed 45", 160, function(v) 
    local char = LocalPlayer.Character
    if char and char:FindFirstChildOfClass("Humanoid") then
        char.Humanoid.WalkSpeed = v and 45 or 16
    end
end)
criarBotao(pageMain, "Fly (Voar)", 200, function(v) flyOn = v end)
criarBotao(pageMain, "Noclip (Atravessar)", 240, function(v) noclipOn = v end)
criarBotao(pageMain, "AutoFarm (Pegar Moedas)", 280, function(v) autoFarmOn = v end)
criarBotao(pageMain, "TP Xerife Morto (Gun)", 320, function(v) tpGunOn = v end)
criarBotao(pageMain, "TP All (Matar Geral)", 360, function(v) tpAllOn = v end)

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

-- Arrastar e Minimizar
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
        TweenService:Create(mainFrame, TweenInfo.new(0.3), {Size = UDim2.new(0, 280, 0, 35)}):Play()
        tabContainer.Visible = false
        pageMain.Visible = false pageKeys.Visible = false
        minBtn.Text = "+"
    else
        TweenService:Create(mainFrame, TweenInfo.new(0.3), {Size = UDim2.new(0, 280, 0, 500)}):Play()
        tabContainer.Visible = true
        pageMain.Visible = true
        minBtn.Text = "–"
    end
end)

-- Noclip e Fly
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

RunService.Stepped:Connect(function()
    if flyOn then
        local char = LocalPlayer.Character
        if char and char:FindFirstChild("HumanoidRootPart") then
            if not char.HumanoidRootPart:FindFirstChild("VampireFly") then
                local bv = Instance.new("BodyVelocity")
                bv.Name = "VampireFly" bv.MaxForce = Vector3.new(1e5, 1e5, 1e5) bv.Velocity = Vector3.zero
                bv.Parent = char.HumanoidRootPart
            end
            local hrp = char.HumanoidRootPart
            local moveDir = Vector3.zero
            local camera = workspace.CurrentCamera
            local joy = LocalPlayer.PlayerGui:FindFirstChild("TouchGui")
            if joy and joy:FindFirstChild("TouchControlFrame") then
                local thumb = joy.TouchControlFrame:FindFirstChild("Thumbstick")
                if thumb then
                    moveDir = Vector3.new(thumb.Position.X.Scale * 2 - 1, 0, -(thumb.Position.Y.Scale * 2 - 1))
                end
            else
                if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir = moveDir + camera.CFrame.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir = moveDir - camera.CFrame.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir = moveDir - camera.CFrame.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir = moveDir + camera.CFrame.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir = moveDir + Vector3.new(0, 1, 0) end
            end
            if moveDir.Magnitude > 0 then hrp.Velocity = moveDir.Unit * 50 else hrp.Velocity = Vector3.zero end
        end
    else
        local char = LocalPlayer.Character
        if char and char:FindFirstChild("HumanoidRootPart") then
            local bv = char.HumanoidRootPart:FindFirstChild("VampireFly")
            if bv then bv:Destroy() end
        end
    end
end)

-- Cargo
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
    if temMurder then return "Murder" end
    if temXerife then return "Xerife" end
    return "Inocente"
end

-- FLING SYSTEM
local function darFling(alvo)
    if alvo and alvo.Character and alvo.Character:FindFirstChild("HumanoidRootPart") then
        local hrp = alvo.Character.HumanoidRootPart
        -- Cria um BodyVelocity insano pra jogar o cara pro espaço
        local bv = Instance.new("BodyVelocity")
        bv.Velocity = Vector3.new(0, 5000, 0)
        bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
        bv.Parent = hrp
        task.delay(0.5, function() bv:Destroy() end)
    end
end

local function atualizarFlingList()
    -- Limpa a lista antiga
    for _, child in pairs(pageKeys:GetChildren()) do
        if child:IsA("TextButton") and child.Name ~= "Att" then child:Destroy() end
    end
    
    local y = 45
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            criarBotaoAcao(pageKeys, "Fling -> " .. p.Name, y, function()
                darFling(p)
            end)
            y = y + 40
        end
    end
end

criarBotaoAcao(pageKeys, "🔄 Atualizar Jogadores", 0, function()
    atualizarFlingList()
end)

-- AUTOFARM (PEGA MOEDAS SOZINHO)
task.spawn(function()
    while task.wait(0.2) do
        if autoFarmOn then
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
                if moedaAchada then
                    char:PivotTo(CFrame.new(moedaAchada.Position + Vector3.new(0, 3, 0)))
                end
            end
        end
    end
end)

-- Boneco Gigante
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

-- Aimbot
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

-- Auto Kill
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
                            if hrpAlvo and (char.HumanoidRootPart.Position - hrpAlvo.Position).Magnitude < 15 then
                                VirtualUser:Button1Down(Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2))
                                task.wait(0.1)
                                VirtualUser:Button1Up(Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2))
                            end
                        end
                    end
                elseif meuCargo == "Xerife" then
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= LocalPlayer and p.Character and getCargo(p) == "Murder" then
                            local hrpMurder = p.Character:FindFirstChild("HumanoidRootPart")
                            if hrpMurder then
                                Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Camera.CFrame.Position, hrpMurder.Position), 0.8)
                                VirtualUser:Button1Down(Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2))
                                task.wait(0.1)
                                VirtualUser:Button1Up(Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2))
                            end
                        end
                    end
                end
            end
        end
    end
end)

-- TP All e TP Gun
task.spawn(function()
    while task.wait(0.4) do
        if tpAllOn then
            local char = LocalPlayer.Character
            if char and char:FindFirstChild("HumanoidRootPart") and getCargo(LocalPlayer) == "Murder" then
                local alvo, menorDist = nil, 9999
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer and p.Character and getCargo(p) ~= "Murder" then
                        local hrpAlvo = p.Character:FindFirstChild("HumanoidRootPart")
                        if hrpAlvo then
                            local dist = (char.HumanoidRootPart.Position - hrpAlvo.Position).Magnitude
                            if dist < menorDist then menorDist = dist alvo = hrpAlvo end
                        end
                    end
                end
                if alvo then char:PivotTo(alvo.CFrame * CFrame.new(0, 0, 3)) end
            end
        end
    end
end)

task.spawn(function()
    while task.wait(0.5) do
        if tpGunOn then
            local char = LocalPlayer.Character
            if char and char:FindFirstChild("HumanoidRootPart") then
                for _, v in pairs(workspace:GetDescendants()) do
                    if v:IsA("Tool") and (v.Name:lower():find("gun") or v.Name:lower():find("xerife")) then
                        if v:FindFirstChild("Handle") then
                            char:PivotTo(CFrame.new(v.Handle.Position + Vector3.new(0, 2, 0)))
                            task.wait(0.2)
                            v.Parent = LocalPlayer.Backpack
                        end
                    end
                end
            end
        end
    end
end)

RunService.RenderStepped:Connect(updateAim)
