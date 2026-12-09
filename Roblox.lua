-- mm2_coin_live_watch.lua
-- Modo ao vivo: fica aberto, registra o que aparece e o que some/e coletado quando voce chega perto ou pega.

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local WatchConfig = {
    MaxInitialScan = 25000,
    MaxLogLines = 350,
    NearbyRadius = 12, -- distancia em studs para anotar interacao proxima ao personagem
}

local logLines: { string } = {}
local consoleTextBox: TextBox? = nil
local statusLabel: TextLabel? = nil
local activeConnections: { RBXScriptConnection } = {}
local isWatching = false

local function getFullLogText(): string
    return table.concat(logLines, "\n")
end

local function refreshConsoleUi()
    local fullText = getFullLogText()
    if consoleTextBox and consoleTextBox.Parent then
        consoleTextBox.Text = fullText
    end
end

local function logLine(msg: string)
    local line = tostring(msg)
    table.insert(logLines, line)
    if #logLines > WatchConfig.MaxLogLines then
        table.remove(logLines, 1)
    end
    print(line)
    refreshConsoleUi()
end

local function copyLogToClipboard(): boolean
    local textToCopy = getFullLogText()
    if textToCopy == "" then
        return false
    end

    if type(setclipboard) == "function" then
        local ok = pcall(function()
            setclipboard(textToCopy)
        end)
        if ok then
            return true
        end
    end

    if type(toclipboard) == "function" then
        local ok = pcall(function()
            toclipboard(textToCopy)
        end)
        if ok then
            return true
        end
    end

    return false
end

local function getUiParent(): Instance
    local okCore, core = pcall(function()
        return CoreGui
    end)
    if okCore and core then
        local testOk = pcall(function()
            local folder = Instance.new("Folder")
            folder.Name = "_DeltaWatchProbe"
            folder.Parent = core
            folder:Destroy()
        end)
        if testOk then
            return core
        end
    end

    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not playerGui then
        playerGui = LocalPlayer:WaitForChild("PlayerGui", 5)
    end
    return playerGui or workspace
end

local function getRootPos(): Vector3?
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if root and root:IsA("BasePart") then
        return root.Position
    end
    return nil
end

local function getPartPosition(inst: Instance): Vector3?
    if inst:IsA("BasePart") then
        return inst.Position
    elseif inst:IsA("Model") then
        local p = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
        if p then
            return p.Position
        end
    end
    return nil
end

local function isCharacterDescendant(inst: Instance): boolean
    for _, plr in ipairs(Players:GetPlayers()) do
        local char = plr.Character
        if char and inst:IsDescendantOf(char) then
            return true
        end
    end
    return false
end

local function isInterestingInstance(inst: Instance): boolean
    if isCharacterDescendant(inst) then
        return false
    end
    if inst:IsA("TouchTransmitter") then
        return true
    end
    local n = string.lower(inst.Name)
    return string.find(n, "coin", 1, true) ~= nil
        or string.find(n, "token", 1, true) ~= nil
        or string.find(n, "candy", 1, true) ~= nil
        or string.find(n, "beachball", 1, true) ~= nil
        or string.find(n, "gem", 1, true) ~= nil
        or string.find(n, "cash", 1, true) ~= nil
end

local function stopWatching()
    isWatching = false
    for _, conn in ipairs(activeConnections) do
        pcall(function()
            conn:Disconnect()
        end)
    end
    table.clear(activeConnections)
    if statusLabel then
        statusLabel.Text = "Monitor parado."
    end
end

local function hookInstanceRemoval(inst: Instance)
    local fullPath = inst:GetFullName()
    local className = inst.ClassName

    local conn: RBXScriptConnection? = nil
    conn = inst.Destroying:Connect(function()
        local rootPos = getRootPos()
        local itemPos = getPartPosition(inst)
        local distInfo = "n/a"
        if rootPos and itemPos then
            distInfo = string.format("%.1f", (itemPos - rootPos).Magnitude)
        end
        logLine(string.format("[REMOVIDO] [%s] path=%s | dist_player=%s", className, fullPath, distInfo))
        if conn then
            conn:Disconnect()
        end
    end)
    table.insert(activeConnections, conn)
end

local function startWatching()
    stopWatching()
    isWatching = true

    local rootPos = getRootPos()
    local existingWatched = 0
    local scanned = 0

    logLine("=== LIVE WATCH: INICIADO ===")

    for _, desc in ipairs(workspace:GetDescendants()) do
        scanned += 1
        if scanned > WatchConfig.MaxInitialScan then
            logLine("[WARN] Limite inicial atingido (" .. tostring(WatchConfig.MaxInitialScan) .. "). Seguindo apenas com eventos novos.")
            break
        end

        if isInterestingInstance(desc) then
            existingWatched += 1
            hookInstanceRemoval(desc)
            if existingWatched <= 20 then
                local pos = getPartPosition(desc)
                local distStr = (pos and rootPos) and string.format("%.1f", (pos - rootPos).Magnitude) or "n/a"
                logLine(string.format("[EXISTENTE] [%s] path=%s | dist=%s", desc.ClassName, desc:GetFullName(), distStr))
            end
        end
    end

    logLine(string.format("[RESUMO INICIAL] varridos=%d | observados_para_remocao=%d", scanned, existingWatched))

    local addedConn = workspace.DescendantAdded:Connect(function(desc)
        if not isWatching then
            return
        end
        if isInterestingInstance(desc) then
            hookInstanceRemoval(desc)
            local pPos = getRootPos()
            local oPos = getPartPosition(desc)
            local distStr = (pPos and oPos) and string.format("%.1f", (oPos - pPos).Magnitude) or "n/a"
            logLine(string.format("[NOVO] [%s] path=%s | dist=%s", desc.ClassName, desc:GetFullName(), distStr))
        end
    end)
    table.insert(activeConnections, addedConn)

    if statusLabel then
        statusLabel.Text = "AO VIVO: va ate uma moeda e pegue para ver o log."
    end
end

local function createConsolePanel()
    local parentTarget = getUiParent()
    local existing = parentTarget:FindFirstChild("MM2CoinLivePanel")
    if existing and existing:IsA("ScreenGui") then
        existing:Destroy()
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "MM2CoinLivePanel"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local frame = Instance.new("Frame")
    frame.Name = "MainFrame"
    frame.Size = UDim2.new(0, 470, 0, 310)
    frame.Position = UDim2.new(0.5, -235, 0.5, -155)
    frame.BackgroundColor3 = Color3.fromRGB(22, 24, 28)
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Draggable = true
    frame.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = frame

    local header = Instance.new("Frame")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, 36)
    header.BackgroundColor3 = Color3.fromRGB(32, 35, 41)
    header.BorderSizePixel = 0
    header.Parent = frame

    local headerCorner = Instance.new("UICorner")
    headerCorner.CornerRadius = UDim.new(0, 8)
    headerCorner.Parent = header

    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.Size = UDim2.new(1, -245, 1, 0)
    title.Position = UDim2.new(0, 12, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "MM2 Live Coin Watch"
    title.TextColor3 = Color3.fromRGB(240, 244, 248)
    title.TextSize = 14
    title.Font = Enum.Font.GothamBold
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    local toggleBtn = Instance.new("TextButton")
    toggleBtn.Name = "ToggleButton"
    toggleBtn.Size = UDim2.new(0, 68, 0, 24)
    toggleBtn.Position = UDim2.new(1, -258, 0.5, -12)
    toggleBtn.BackgroundColor3 = Color3.fromRGB(38, 98, 168)
    toggleBtn.Text = "Parar"
    toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    toggleBtn.TextSize = 11
    toggleBtn.Font = Enum.Font.GothamBold
    toggleBtn.Parent = header

    local copyBtn = Instance.new("TextButton")
    copyBtn.Name = "CopyButton"
    copyBtn.Size = UDim2.new(0, 74, 0, 24)
    copyBtn.Position = UDim2.new(1, -184, 0.5, -12)
    copyBtn.BackgroundColor3 = Color3.fromRGB(46, 125, 50)
    copyBtn.Text = "Copiar"
    copyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    copyBtn.TextSize = 11
    copyBtn.Font = Enum.Font.GothamBold
    copyBtn.Parent = header

    local clearBtn = Instance.new("TextButton")
    clearBtn.Name = "ClearButton"
    clearBtn.Size = UDim2.new(0, 56, 0, 24)
    clearBtn.Position = UDim2.new(1, -104, 0.5, -12)
    clearBtn.BackgroundColor3 = Color3.fromRGB(70, 76, 88)
    clearBtn.Text = "Limpar"
    clearBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    clearBtn.TextSize = 11
    clearBtn.Font = Enum.Font.GothamBold
    clearBtn.Parent = header

    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseButton"
    closeBtn.Size = UDim2.new(0, 28, 0, 24)
    closeBtn.Position = UDim2.new(1, -42, 0.5, -12)
    closeBtn.BackgroundColor3 = Color3.fromRGB(150, 45, 45)
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.TextSize = 11
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.Parent = header

    local status = Instance.new("TextLabel")
    status.Name = "StatusLabel"
    status.Size = UDim2.new(1, -24, 0, 20)
    status.Position = UDim2.new(0, 12, 0, 40)
    status.BackgroundTransparency = 1
    status.Text = "Iniciando monitor ao vivo..."
    status.TextColor3 = Color3.fromRGB(165, 175, 190)
    status.TextSize = 11
    status.Font = Enum.Font.Gotham
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Parent = frame

    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "LogScroll"
    scroll.Size = UDim2.new(1, -24, 1, -72)
    scroll.Position = UDim2.new(0, 12, 0, 62)
    scroll.BackgroundColor3 = Color3.fromRGB(14, 16, 20)
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 6
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.XY
    scroll.Parent = frame

    local box = Instance.new("TextBox")
    box.Name = "LogTextBox"
    box.Size = UDim2.new(1, -12, 0, 0)
    box.Position = UDim2.new(0, 6, 0, 6)
    box.AutomaticSize = Enum.AutomaticSize.XY
    box.BackgroundTransparency = 1
    box.ClearTextOnFocus = false
    box.MultiLine = true
    box.TextEditable = false
    box.TextWrapped = false
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.TextYAlignment = Enum.TextYAlignment.Top
    box.TextColor3 = Color3.fromRGB(215, 225, 235)
    box.TextSize = 11
    box.Font = Enum.Font.Code
    box.Text = ""
    box.Parent = scroll

    toggleBtn.MouseButton1Click:Connect(function()
        if isWatching then
            stopWatching()
            toggleBtn.Text = "Ativar"
        else
            startWatching()
            toggleBtn.Text = "Parar"
        end
    end)

    copyBtn.MouseButton1Click:Connect(function()
        local ok = copyLogToClipboard()
        if ok then
            status.Text = "Copiado para a area de transferencia."
        else
            box:CaptureFocus()
            status.Text = "setclipboard indisponivel; texto focado para copiar manual."
        end
    end)

    clearBtn.MouseButton1Click:Connect(function()
        table.clear(logLines)
        box.Text = ""
        status.Text = "Log limpo."
    end)

    closeBtn.MouseButton1Click:Connect(function()
        stopWatching()
        gui:Destroy()
    end)

    local mounted = pcall(function()
        gui.Parent = parentTarget
    end)
    if not mounted then
        local fallback = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
        if fallback then
            gui.Parent = fallback
        end
    end

    consoleTextBox = box
    statusLabel = status
    refreshConsoleUi()
end

createConsolePanel()
startWatching()
