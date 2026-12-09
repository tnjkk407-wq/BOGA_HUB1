-- mm2_coin_scanner.lua
-- Execute dentro do jogo (com rodada ativa) via Delta para descobrir o layout real de moedas
-- e exibir um painel flutuante com log e botao de copiar.

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local ScannerConfig = {
    MaxDescendants = 4000,     -- limite para evitar travar o cliente em mapas grandes
    MaxPrinted = 40,           -- quantidade maxima de exemplos impressos por execucao
    IncludeNonCoinHints = false, -- mude para true se quiser ver TouchTransmitter fora de "coin"
}

local logLines: { string } = {}
local consoleTextBox: TextBox? = nil
local copyButton: TextButton? = nil
local statusLabel: TextLabel? = nil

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
            folder.Name = "_DeltaLogProbe"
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

local function createConsolePanel()
    local parentTarget = getUiParent()
    local existing = parentTarget:FindFirstChild("MM2CoinLogPanel")
    if existing and existing:IsA("ScreenGui") then
        existing:Destroy()
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "MM2CoinLogPanel"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local frame = Instance.new("Frame")
    frame.Name = "MainFrame"
    frame.Size = UDim2.new(0, 460, 0, 290)
    frame.Position = UDim2.new(0.5, -230, 0.5, -145)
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
    title.Size = UDim2.new(1, -210, 1, 0)
    title.Position = UDim2.new(0, 12, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "MM2 Coin Scanner Log"
    title.TextColor3 = Color3.fromRGB(240, 244, 248)
    title.TextSize = 14
    title.Font = Enum.Font.GothamBold
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    local copyBtn = Instance.new("TextButton")
    copyBtn.Name = "CopyButton"
    copyBtn.Size = UDim2.new(0, 82, 0, 24)
    copyBtn.Position = UDim2.new(1, -184, 0.5, -12)
    copyBtn.BackgroundColor3 = Color3.fromRGB(46, 125, 50)
    copyBtn.Text = "Copiar"
    copyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    copyBtn.TextSize = 12
    copyBtn.Font = Enum.Font.GothamBold
    copyBtn.Parent = header

    local clearBtn = Instance.new("TextButton")
    clearBtn.Name = "ClearButton"
    clearBtn.Size = UDim2.new(0, 56, 0, 24)
    clearBtn.Position = UDim2.new(1, -96, 0.5, -12)
    clearBtn.BackgroundColor3 = Color3.fromRGB(70, 76, 88)
    clearBtn.Text = "Limpar"
    clearBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    clearBtn.TextSize = 12
    clearBtn.Font = Enum.Font.GothamBold
    clearBtn.Parent = header

    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseButton"
    closeBtn.Size = UDim2.new(0, 28, 0, 24)
    closeBtn.Position = UDim2.new(1, -34, 0.5, -12)
    closeBtn.BackgroundColor3 = Color3.fromRGB(150, 45, 45)
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.TextSize = 12
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.Parent = header

    local status = Instance.new("TextLabel")
    status.Name = "StatusLabel"
    status.Size = UDim2.new(1, -24, 0, 20)
    status.Position = UDim2.new(0, 12, 0, 40)
    status.BackgroundTransparency = 1
    status.Text = "Dica: toque em Copiar ou selecione o texto abaixo"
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
    copyButton = copyBtn
    statusLabel = status
    refreshConsoleUi()
end

local function getRootPos(): Vector3?
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if root and root:IsA("BasePart") then
        return root.Position
    end
    return nil
end

local function isCoinLikeName(name: string): boolean
    local n = string.lower(name)
    return string.find(n, "coin", 1, true) ~= nil
        or string.find(n, "token", 1, true) ~= nil
        or string.find(n, "candy", 1, true) ~= nil
        or string.find(n, "beachball", 1, true) ~= nil
end

local function describeInstance(inst: Instance, rootPos: Vector3?): string
    local part: BasePart? = nil
    if inst:IsA("BasePart") then
        part = inst
    elseif inst:IsA("Model") then
        part = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
    end

    local hasTouch = inst:FindFirstChildWhichIsA("TouchTransmitter", true) ~= nil
    local distStr = "n/a"
    if part and rootPos then
        distStr = string.format("%.1f", (part.Position - rootPos).Magnitude)
    end

    local attrs = {}
    for k, v in pairs(inst:GetAttributes()) do
        table.insert(attrs, tostring(k) .. "=" .. tostring(v))
    end
    local attrStr = (#attrs > 0) and (" attrs={" .. table.concat(attrs, ", ") .. "}") or ""

    return string.format(
        "[%s] path=%s | touch=%s | dist=%s%s",
        inst.ClassName,
        inst:GetFullName(),
        tostring(hasTouch),
        distStr,
        attrStr
    )
end

local function runScan()
    createConsolePanel()

    local rootPos = getRootPos()
    local parentCounts: { [string]: number } = {}
    local nameCounts: { [string]: number } = {}
    local printed = 0
    local scanned = 0

    logLine("=== MM2 COIN SCANNER: INICIO ===")

    for _, desc in ipairs(workspace:GetDescendants()) do
        scanned += 1
        if scanned > ScannerConfig.MaxDescendants then
            logLine("[WARN] Limite MaxDescendants atingido (" .. tostring(ScannerConfig.MaxDescendants) .. ").")
            break
        end

        local matchedByName = isCoinLikeName(desc.Name)
        local matchedByTouch = ScannerConfig.IncludeNonCoinHints and desc:IsA("TouchTransmitter")

        if matchedByName or matchedByTouch then
            local targetInst = matchedByTouch and (desc.Parent or desc) or desc
            local parentName = targetInst.Parent and targetInst.Parent:GetFullName() or "nil"

            nameCounts[targetInst.Name] = (nameCounts[targetInst.Name] or 0) + 1
            parentCounts[parentName] = (parentCounts[parentName] or 0) + 1

            if printed < ScannerConfig.MaxPrinted then
                printed += 1
                logLine(string.format("#%d %s", printed, describeInstance(targetInst, rootPos)))
            end
        end
    end

    logLine("--- RESUMO POR NOME ---")
    for name, count in pairs(nameCounts) do
        logLine(string.format("  nome='%s' -> %d ocorrencias", name, count))
    end

    logLine("--- RESUMO POR PAI / CONTAINER ---")
    for parentPath, count in pairs(parentCounts) do
        logLine(string.format("  pai='%s' -> %d ocorrencias", parentPath, count))
    end

    logLine(string.format("=== FIM (varridos=%d, impressos=%d) ===", scanned, printed))
end

runScan()
