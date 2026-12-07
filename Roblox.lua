if game.CoreGui:FindFirstChild("MM2DARKCLASSICHUB") then
    game.CoreGui.MM2DARKCLASSICHUB:Destroy()
end

if game.PlaceId ~= 142823291 then
    game:GetService("Players").LocalPlayer:Kick("Apenas Murder Mystery 2!")
    return
end

local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local Mouse = LocalPlayer:GetMouse()

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MM2DARKCLASSICHUB"
ScreenGui.Parent = CoreGui
ScreenGui.ResetOnSpawn = false

local MainFrame = Instance.new("Frame")
MainFrame.Parent = ScreenGui
MainFrame.BackgroundColor3 = Color3.fromRGB(12, 12, 16)
MainFrame.BackgroundTransparency = 0.08
MainFrame.Position = UDim2.new(0.5, -170, 0.5, -220)
MainFrame.Size = UDim2.new(0, 340, 0, 450)
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.ClipsDescendants = true

local UICornerMain = Instance.new("UICorner")
UICornerMain.CornerRadius = UDim.new(0, 10)
UICornerMain.Parent = MainFrame

local UIStrokeMain = Instance.new("UIStroke")
UIStrokeMain.Color = Color3.fromRGB(180, 0, 0)
UIStrokeMain.Thickness = 1.8
UIStrokeMain.Parent = MainFrame

local TitleBar = Instance.new("Frame")
TitleBar.Parent = MainFrame
TitleBar.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
TitleBar.BackgroundTransparency = 0.05
TitleBar.Size = UDim2.new(1, 0, 0, 38)
Instance.new("UICorner", TitleBar).CornerRadius = UDim.new(0, 10)

local Title = Instance.new("TextLabel")
Title.Parent = TitleBar
Title.BackgroundTransparency = 1
Title.Size = UDim2.new(1, -45, 1, 0)
Title.Position = UDim2.new(0, 14, 0, 0)
Title.Font = Enum.Font.GothamBold
Title.Text = "VAMPIRE MM2"
Title.TextColor3 = Color3.fromRGB(255, 50, 50)
Title.TextSize = 12
Title.TextXAlignment = Enum.TextXAlignment.Left

local MinimizeBtn = Instance.new("TextButton")
MinimizeBtn.Parent = TitleBar
MinimizeBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 42)
MinimizeBtn.BackgroundTransparency = 0.5
MinimizeBtn.Position = UDim2.new(1, -34, 0.5, -13)
MinimizeBtn.Size = UDim2.new(0, 26, 0, 26)
MinimizeBtn.Font = Enum.Font.GothamBold
MinimizeBtn.Text = "─"
MinimizeBtn.TextColor3 = Color3.fromRGB(200, 200, 220)
MinimizeBtn.TextSize = 13
Instance.new("UICorner", MinimizeBtn).CornerRadius = UDim.new(0, 6)

local NavBar = Instance.new("Frame")
NavBar.Parent = MainFrame
NavBar.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
NavBar.BackgroundTransparency = 0.4
NavBar.Position = UDim2.new(0, 10, 0, 46)
NavBar.Size = UDim2.new(1, -20, 0, 36)
Instance.new("UICorner", NavBar).CornerRadius = UDim.new(0, 8)

local NavLayout = Instance.new("UIListLayout")
NavLayout.Parent = NavBar
NavLayout.FillDirection = Enum.FillDirection.Horizontal
NavLayout.SortOrder = Enum.SortOrder.LayoutOrder
NavLayout.Padding = UDim.new(0, 3)

local function createTabButton(text, order)
    local btn = Instance.new("TextButton")
    btn.Parent = NavBar
    btn.BackgroundColor3 = Color3.fromRGB(22, 22, 30)
    btn.BackgroundTransparency = 0.4
    btn.Size = UDim2.new(0.33, -2, 1, 0)
    btn.Font = Enum.Font.GothamBold
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(130, 130, 160)
    btn.TextSize = 10
    btn.LayoutOrder = order
    btn.AutoButtonColor = false
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
    return btn
end

local VampireTabBtn = createTabButton("VAMPIRE", 1)
local UniversalTabBtn = createTabButton("UNIVERSAL", 2)
local MiscTabBtn = createTabButton("MISC", 3)

local PagesContainer = Instance.new("Frame")
PagesContainer.Parent = MainFrame
PagesContainer.BackgroundTransparency = 1
PagesContainer.Position = UDim2.new(0, 0, 0, 88)
PagesContainer.Size = UDim2.new(1, 0, 1, -88)

local function createPage()
    local page = Instance.new("ScrollingFrame")
    page.Parent = PagesContainer
    page.Active = true
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.Size = UDim2.new(1, 0, 1, 0)
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.ScrollBarThickness = 3
    page.ScrollBarImageColor3 = Color3.fromRGB(180, 0, 0)
    page.Visible = false
    local layout = Instance.new("UIListLayout")
    layout.Parent = page
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 8)
    local padding = Instance.new("UIPadding")
    padding.Parent = page
    padding.PaddingTop = UDim.new(0, 4)
    padding.PaddingLeft = UDim.new(0, 12)
    padding.PaddingRight = UDim.new(0, 12)
    padding.PaddingBottom = UDim.new(0, 16)
    return page
end

local VampirePage = createPage()
VampirePage.Visible = true
local UniversalPage = createPage()
local MiscPage = createPage()

local tabs = {
    {btn = VampireTabBtn, page = VampirePage},
    {btn = UniversalTabBtn, page = UniversalPage},
    {btn = MiscTabBtn, page = MiscPage}
}

for _, t in ipairs(tabs) do
    t.btn.MouseButton1Click:Connect(function()
        for _, other in ipairs(tabs) do
            other.page.Visible = false
            TweenService:Create(other.btn, TweenInfo.new(0.2), {TextColor3 = Color3.fromRGB(130, 130, 160), BackgroundColor3 = Color3.fromRGB(22, 22, 30)}):Play()
        end
        t.page.Visible = true
        TweenService:Create(t.btn, TweenInfo.new(0.2), {TextColor3 = Color3.fromRGB(255, 255, 255), BackgroundColor3 = Color3.fromRGB(120, 0, 0)}):Play()
    end)
end
VampireTabBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
VampireTabBtn.BackgroundColor3 = Color3.fromRGB(120, 0, 0)

local function createCategory(parent, text)
    local lbl = Instance.new("TextLabel")
    lbl.Parent = parent
    lbl.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
    lbl.BackgroundTransparency = 0.5
    lbl.Size = UDim2.new(1, 0, 0, 26)
    lbl.Font = Enum.Font.GothamBold
    lbl.Text = "  " .. text
    lbl.TextColor3 = Color3.fromRGB(200, 50, 50)
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 5)
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(60, 20, 20)
    stroke.Thickness = 1
    stroke.Parent = lbl
    return lbl
end

local function createButton(parent, name, callback)
    local btn = Instance.new("TextButton")
    btn.Parent = parent
    btn.BackgroundColor3 = Color3.fromRGB(24, 24, 34)
    btn.BackgroundTransparency = 0.15
    btn.Size = UDim2.new(1, 0, 0, 34)
    btn.Font = Enum.Font.GothamMedium
    btn.Text = "  " .. name
    btn.TextColor3 = Color3.fromRGB(220, 220, 240)
    btn.TextSize = 11
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.AutoButtonColor = false
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(60, 60, 85)
    stroke.Thickness = 1
    stroke.Parent = btn
    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(60, 20, 30)}):Play()
        stroke.Color = Color3.fromRGB(180, 0, 0)
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(24, 24, 34)}):Play()
        stroke.Color = Color3.fromRGB(60, 60, 85)
    end)
    btn.MouseButton1Click:Connect(callback)
    return btn
end

-- === FUNÇÕES DO VAMPIRE ===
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

createCategory(VampirePage, "ESP E CARGOS")
local espEnabled = false
createButton(VampirePage, "Toggle ESP (Ver Cargos)", function()
    espEnabled = not espEnabled
    if espEnabled then
        task.spawn(function()
            while espEnabled do
                task.wait(0.5)
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer and p.Character then
                        local head = p.Character:FindFirstChild("Head")
                        if head then
                            local bb = head:FindFirstChild("VampireESP")
                            if not bb then
                                bb = Instance.new("BillboardGui")
                                bb.Name = "VampireESP"
                                bb.Size = UDim2.new(0, 150, 0, 50)
                                bb.StudsOffset = Vector3.new(0, 2.5, 0)
                                bb.AlwaysOnTop = true
                                bb.Parent = head
                                local txt = Instance.new("TextLabel", bb)
                                txt.Name = "Txt"
                                txt.Size = UDim2.new(1, 0, 1, 0)
                                txt.BackgroundTransparency = 1
                                txt.Font = Enum.Font.GothamBold
                                txt.TextSize = 14
                                txt.TextStrokeTransparency = 0.5
                            end
                            local txt = bb:FindFirstChild("Txt")
                            local cargo = getCargo(p)
                            if txt then
                                if cargo == "Murder" then txt.Text = "MURDER" txt.TextColor3 = Color3.fromRGB(255, 0, 0)
                                elseif cargo == "Xerife" then txt.Text = "XERIFE" txt.TextColor3 = Color3.fromRGB(0, 170, 255)
                                else txt.Text = "INOCENTE" txt.TextColor3 = Color3.fromRGB(255, 255, 255) end
                            end
                        end
                    end
                end
            end
        end)
    else
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character and p.Character:FindFirstChild("Head") then
                local bb = p.Character.Head:FindFirstChild("VampireESP")
                if bb then bb:Destroy() end
            end
        end
    end
end)

createCategory(VampirePage, "AIMBOT")
local aimbotEnabled = false
createButton(VampirePage, "Toggle Aimbot", function()
    aimbotEnabled = not aimbotEnabled
    if aimbotEnabled then
        task.spawn(function()
            while aimbotEnabled do
                RunService.RenderStepped:Wait()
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
        end)
    end
end)

createCategory(VampirePage, "PEGAR GUN")
createButton(VampirePage, "Auto-Pegar Gun", function()
    local char = LocalPlayer.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then return end
    local function pegarGun()
        for _, v in pairs(workspace:GetDescendants()) do
            if v.Name:lower():find("gun") or v.Name:lower():find("xerife") or v.Name:lower():find("pistol") then
                if v:IsA("Tool") or v:IsA("MeshPart") or v:IsA("Part") or v:IsA("Model") then
                    local pos = nil
                    if v:IsA("BasePart") then pos = v.Position
                    elseif v:FindFirstChild("Handle") then pos = v.Handle.Position
                    elseif v:IsA("Model") and v:FindFirstChildOfClass("BasePart") then pos = v:FindFirstChildOfClass("BasePart").Position end
                    if pos then
                        char:PivotTo(CFrame.new(pos + Vector3.new(0, 2, 0)))
                        task.wait(0.2)
                        if v:IsA("Tool") then pcall(function() v.Parent = LocalPlayer.Backpack end) end
                        return true
                    end
                end
            end
        end
        return false
    end
    pegarGun()
end)

-- === UNIVERSAL TAB ===
createCategory(UniversalPage, "SCRIPTS")
createButton(UniversalPage, "Infinite Yield (Admin)", function()
    loadstring(game:HttpGet("https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source"))()
end)

createCategory(UniversalPage, "CHEATS")
local noclipEnabled = false
RunService.Stepped:Connect(function()
    if noclipEnabled and LocalPlayer.Character then
        for _, part in pairs(LocalPlayer.Character:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    end
end)
createButton(UniversalPage, "Toggle Noclip", function() noclipEnabled = not noclipEnabled end)

local flyEnabled = false
createButton(UniversalPage, "Toggle Fly", function()
    flyEnabled = not flyEnabled
    if flyEnabled then
        local uis = UserInputService
        local keys = {W = false, S = false, A = false, D = false}
        uis.InputBegan:Connect(function(input)
            if input.KeyCode == Enum.KeyCode.W then keys.W = true end
            if input.KeyCode == Enum.KeyCode.S then keys.S = true end
            if input.KeyCode == Enum.KeyCode.A then keys.A = true end
            if input.KeyCode == Enum.KeyCode.D then keys.D = true end
        end)
        uis.InputEnded:Connect(function(input)
            if input.KeyCode == Enum.KeyCode.W then keys.W = false end
            if input.KeyCode == Enum.KeyCode.S then keys.S = false end
            if input.KeyCode == Enum.KeyCode.A then keys.A = false end
            if input.KeyCode == Enum.KeyCode.D then keys.D = false end
        end)
        RunService.RenderStepped:Connect(function(dt)
            if not flyEnabled then return end
            local char = LocalPlayer.Character
            if char and char:FindFirstChild("HumanoidRootPart") then
                local hrp = char.HumanoidRootPart
                local moveDir = Vector3.new()
                if keys.W then moveDir = moveDir + Camera.CFrame.LookVector end
                if keys.S then moveDir = moveDir - Camera.CFrame.LookVector end
                if keys.A then moveDir = moveDir - Camera.CFrame.RightVector end
                if keys.D then moveDir = moveDir + Camera.CFrame.RightVector end
                hrp.Velocity = Vector3.new(0, 0, 0)
                hrp.CFrame = hrp.CFrame + (moveDir * 50 * dt)
            end
        end)
    end
end)

local infJumpEnabled = false
UserInputService.JumpRequest:Connect(function()
    if infJumpEnabled and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
        LocalPlayer.Character.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)
createButton(UniversalPage, "Toggle Infinite Jump", function() infJumpEnabled = not infJumpEnabled end)

-- === MISC TAB ===
createCategory(MiscPage, "TP E FLING")
local selectedTarget = nil
local DropdownBtn = Instance.new("TextButton")
DropdownBtn.Parent = MiscPage
DropdownBtn.BackgroundColor3 = Color3.fromRGB(24, 24, 34)
DropdownBtn.Size = UDim2.new(1, 0, 0, 36)
DropdownBtn.Font = Enum.Font.GothamMedium
DropdownBtn.Text = "  Escolher Alvo..."
DropdownBtn.TextColor3 = Color3.fromRGB(200, 200, 220)
DropdownBtn.TextSize = 11
DropdownBtn.TextXAlignment = Enum.TextXAlignment.Left
Instance.new("UICorner", DropdownBtn).CornerRadius = UDim.new(0, 6)

local isOpen = false
local PlayerList = Instance.new("ScrollingFrame")
PlayerList.Parent = MiscPage
PlayerList.Size = UDim2.new(1, 0, 0, 0)
PlayerList.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
PlayerList.Visible = false
PlayerList.AutomaticCanvasSize = Enum.AutomaticSize.Y
Instance.new("UICorner", PlayerList).CornerRadius = UDim.new(0, 6)
local layout = Instance.new("UIListLayout", PlayerList)
layout.Padding = UDim.new(0, 4)

DropdownBtn.MouseButton1Click:Connect(function()
    isOpen = not isOpen
    PlayerList.Visible = isOpen
    TweenService:Create(PlayerList, TweenInfo.new(0.2), {Size = isOpen and UDim2.new(1, 0, 0, 120) or UDim2.new(1, 0, 0, 0)}):Play()
    if isOpen then
        for _, c in pairs(PlayerList:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
        for _, p in pairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then
                local btn = Instance.new("TextButton", PlayerList)
                btn.Size = UDim2.new(1, 0, 0, 28)
                btn.BackgroundColor3 = Color3.fromRGB(28, 28, 40)
                btn.Text = "  " .. p.Name
                btn.TextColor3 = Color3.fromRGB(220, 220, 240)
                btn.Font = Enum.Font.GothamMedium
                btn.TextSize = 11
                btn.TextXAlignment = Enum.TextXAlignment.Left
                btn.MouseButton1Click:Connect(function()
                    selectedTarget = p
                    DropdownBtn.Text = "  Alvo: " .. p.Name
                    isOpen = false
                    PlayerList.Visible = false
                    TweenService:Create(PlayerList, TweenInfo.new(0.2), {Size = UDim2.new(1, 0, 0, 0)}):Play()
                end)
            end
        end
    end
end)

createButton(MiscPage, "Teleport to Target", function()
    if selectedTarget and selectedTarget.Character and selectedTarget.Character:FindFirstChild("HumanoidRootPart") then
        if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
            LocalPlayer.Character.HumanoidRootPart.CFrame = selectedTarget.Character.HumanoidRootPart.CFrame * CFrame.new(0, 3, 0)
        end
    end
end)

local flingActive = false
createButton(MiscPage, "Fling Target", function()
    if not selectedTarget or not selectedTarget.Character then return end
    flingActive = not flingActive
    if flingActive then
        task.spawn(function()
            while flingActive do
                RunService.Heartbeat:Wait()
                if not selectedTarget or not selectedTarget.Character or not selectedTarget.Character:FindFirstChild("HumanoidRootPart") then flingActive = false break end
                local myHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if myHrp then myHrp.CFrame = selectedTarget.Character.HumanoidRootPart.CFrame end
            end
        end)
    end
end)
