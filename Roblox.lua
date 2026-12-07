local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local Stats = game:GetService("Stats")

local LP = Players.LocalPlayer
if not LP then
    repeat task.wait(0.1) LP = Players.LocalPlayer until LP ~= nil
end
local PlayerGui = LP:WaitForChild("PlayerGui")

print("[VampireMurder] Carregando...")

local M = { alive = true, guis = {}, conns = {}, painters = {}, themeListeners = {}, binds = {} }
local VERSION = {}
local WHITE = Color3.fromRGB(255, 255, 255)

local function track(conn) table.insert(M.conns, conn) return conn end
local function new(class, props, parent)
    local inst = Instance.new(class)
    if props then for k, v in pairs(props) do inst[k] = v end end
    if parent then inst.Parent = parent end
    return inst
end
local function corner(inst, radius)
    local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, radius) c.Parent = inst return c
end
local function addStroke(inst, color, thickness, transparency)
    local s = Instance.new("UIStroke") s.Color = color s.Thickness = thickness or 1 s.Transparency = transparency or 0 s.Parent = inst return s
end
local function executor(name)
    local ok, fn = pcall(function() return rawget(_G, name) end)
    if ok and type(fn) == "function" then return fn end
    ok, fn = pcall(function() return getgenv()[name] end)
    if ok and type(fn) == "function" then return fn end
    return nil
end

if _G.__BESTCLIENT_UNINJECT then pcall(_G.__BESTCLIENT_UNINJECT) end
_G.__BestClientVersion = VERSION

do
    local restore = executor("restorefunction")
    if _G.__AUTOMATION_SILENT_OLD and restore then
        pcall(function() restore(_G.__AUTOMATION_SILENT_OLD) end)
    end
    _G.__AUTOMATION_SILENT_OLD = nil
    _G.__AUTOMATION_OLD_DRAWINGS = nil
    for _, obj in pairs(workspace:GetDescendants()) do
        if obj:IsA("Highlight") and (obj.Name:match("^ESP_") or obj.Name == "GunESP") then pcall(function() obj:Destroy() end) end
    end
    for _, name in ipairs({ "VampireMurderMenu", "VampireMurderNotifs", "VampireMurderWatermark",
                            "VampireMurderAdmin", "VampireMurderESP", "AutomationMenu", "AutomationNotifs" }) do
        local old = PlayerGui:FindFirstChild(name)
        if old then old:Destroy() end
    end
    for _, obj in pairs(workspace:GetChildren()) do
        if obj.Name == "HB_Real" or obj.Name:match("^HB_") then obj:Destroy() end
    end
end

M.Config = {
    theme = "Vampire",
    activeTab = "esp",
    killauraMode = "medium",
    language = "pt",
    toggles = {},
    sliders = {},
    binds = {},
    windowPos = nil,
    watermark = { visible = true, pos = nil },
}

do
    local FILE = "vampire_murder_config.json"
    local writefile = executor("writefile") local readfile = executor("readfile")
    local isfile = executor("isfile") local delfile = executor("delfile")

    function M.saveConfig()
        if not writefile then return end
        local ok, encoded = pcall(function() return HttpService:JSONEncode(M.Config) end)
        if ok and type(encoded) == "string" then pcall(writefile, FILE, encoded) end
    end

    local scheduled = false
    function M.saveDebounced()
        if scheduled then return end
        scheduled = true
        task.delay(0.35, function() scheduled = false M.saveConfig() end)
    end

    function M.deleteConfig()
        if delfile then pcall(delfile, FILE) elseif writefile then pcall(writefile, FILE, "{}") end
    end

    if readfile and isfile then
        local okExists, exists = pcall(isfile, FILE)
        if okExists and exists then
            local okRead, content = pcall(readfile, FILE)
            if okRead and type(content) == "string" then
                local okDecode, data = pcall(function() return HttpService:JSONDecode(content) end)
                if okDecode and type(data) == "table" then
                    local C = M.Config
                    if type(data.theme) == "string" then C.theme = data.theme end
                    if type(data.activeTab) == "string" then C.activeTab = data.activeTab end
                    if type(data.killauraMode) == "string" then C.killauraMode = data.killauraMode end
                    if type(data.language) == "string" then C.language = data.language end
                    if type(data.toggles) == "table" then C.toggles = data.toggles end
                    if type(data.sliders) == "table" then C.sliders = data.sliders end
                    if type(data.binds) == "table" then C.binds = data.binds end
                    if type(data.windowPos) == "table" then C.windowPos = data.windowPos end
                    if type(data.watermark) == "table" then
                        if type(data.watermark.visible) == "boolean" then C.watermark.visible = data.watermark.visible end
                        if type(data.watermark.pos) == "table" then C.watermark.pos = data.watermark.pos end
                    end
                end
            end
        end
    end
end

-- TEMAS (Focado em Vampiro)
do
    local Themes = {
        Vampire = { title = "Vampiro", preview = Color3.fromRGB(180, 0, 0),
            bg = Color3.fromRGB(12, 5, 12), bgDeep = Color3.fromRGB(6, 2, 6), bgLight = Color3.fromRGB(18, 10, 18),
            card = Color3.fromRGB(25, 15, 25), cardHover = Color3.fromRGB(35, 20, 35), cardActive = Color3.fromRGB(60, 20, 40),
            accent = Color3.fromRGB(180, 0, 0), accentSoft = Color3.fromRGB(255, 50, 50), accentDim = Color3.fromRGB(100, 0, 0),
            text = Color3.fromRGB(255, 240, 240), textDim = Color3.fromRGB(200, 170, 170), textMuted = Color3.fromRGB(140, 100, 100),
            success = Color3.fromRGB(100, 220, 150), danger = Color3.fromRGB(255, 50, 50), warning = Color3.fromRGB(255, 200, 80),
            info = Color3.fromRGB(120, 0, 180), stroke = Color3.fromRGB(60, 20, 20), strokeSoft = Color3.fromRGB(40, 15, 15) },
        Sakura = { title = "Sakura", preview = Color3.fromRGB(240, 130, 180),
            bg = Color3.fromRGB(22, 14, 20), bgDeep = Color3.fromRGB(16, 10, 14), bgLight = Color3.fromRGB(30, 20, 28),
            card = Color3.fromRGB(36, 24, 34), cardHover = Color3.fromRGB(48, 34, 44), cardActive = Color3.fromRGB(65, 40, 58),
            accent = Color3.fromRGB(240, 130, 180), accentSoft = Color3.fromRGB(255, 175, 210), accentDim = Color3.fromRGB(160, 80, 120),
            text = Color3.fromRGB(255, 240, 250), textDim = Color3.fromRGB(220, 180, 200), textMuted = Color3.fromRGB(145, 110, 130),
            success = Color3.fromRGB(120, 230, 160), danger = Color3.fromRGB(255, 100, 130), warning = Color3.fromRGB(255, 200, 120),
            info = Color3.fromRGB(130, 180, 255), stroke = Color3.fromRGB(60, 40, 52), strokeSoft = Color3.fromRGB(42, 28, 38) },
        Cyber = { title = "Cyberpunk", preview = Color3.fromRGB(0, 240, 255),
            bg = Color3.fromRGB(8, 12, 20), bgDeep = Color3.fromRGB(4, 6, 12), bgLight = Color3.fromRGB(12, 18, 28),
            card = Color3.fromRGB(16, 24, 36), cardHover = Color3.fromRGB(22, 34, 48), cardActive = Color3.fromRGB(0, 50, 70),
            accent = Color3.fromRGB(0, 240, 255), accentSoft = Color3.fromRGB(100, 255, 255), accentDim = Color3.fromRGB(0, 140, 160),
            text = Color3.fromRGB(230, 250, 255), textDim = Color3.fromRGB(140, 200, 220), textMuted = Color3.fromRGB(70, 110, 130),
            success = Color3.fromRGB(0, 255, 140), danger = Color3.fromRGB(255, 60, 120), warning = Color3.fromRGB(255, 220, 60),
            info = Color3.fromRGB(0, 200, 255), stroke = Color3.fromRGB(0, 80, 100), strokeSoft = Color3.fromRGB(0, 45, 60) },
    }

    local ORDER = { "Vampire", "Sakura", "Cyber" }
    local current = M.Config.theme
    if not Themes[current] then current = "Vampire" end
    M.Config.theme = current

    M.Themes = Themes
    M.ThemeOrder = ORDER
    M.Theme = Themes[current]

    function M.paint(inst, prop, role) table.insert(M.painters, { inst = inst, prop = prop, role = role }) end
    function M.onTheme(fn) table.insert(M.themeListeners, fn) end

    function M.setTheme(name)
        local t = Themes[name]
        if not t then return end
        current = name
        M.Theme = t
        M.Config.theme = name
        M.saveConfig()
        for _, entry in ipairs(M.painters) do
            if entry.inst and entry.inst.Parent then
                pcall(function() entry.inst[entry.prop] = t[entry.role] end)
            end
        end
        for _, fn in ipairs(M.themeListeners) do pcall(fn, t) end
    end
end

-- TRADUÇÃO PT-BR
do
    local PACKS = {
        pt = {
            logo = "VAMPIRE MURDER",
            tagline = "v1.0 · edição de sangue",

            tab_visual = "Visual", tab_combat = "Combate", tab_hvh = "HVH",
            tab_farm = "Farm", tab_move = "Movimento", tab_util = "Utilidades",
            tab_look = "Visual", tab_dev = "DEV",

            sub_visual = "ESP, nomes, armas",
            sub_combat = "KillAura e modos",
            sub_hvh = "Hitboxes e ações em massa",
            sub_farm = "Coleta automática de moedas",
            sub_move = "Fly, noclip, velocidade",
            sub_util = "Utilidades, config e jogadores",
            sub_look = "Temas e idioma",
            sub_dev = "Equipe do projeto",

            sec_players = "ESP de Jogadores",
            sec_gun = "ESP da Arma",
            sec_modes = "Modo KillAura",
            sec_aura = "Kill Aura",
            sec_hitbox = "Hitbox (HVH)",
            sec_actions = "Ações",
            sec_coins = "Farm de Moedas",
            sec_move = "Movimento",
            sec_wm = "Marca d'Água",
            sec_util = "Utilidades",
            sec_config = "Configuração",
            sec_players_list = "Jogadores",
            sec_themes = "Temas",
            sec_lang = "Idioma da Interface",
            sec_dev = "Desenvolvedor",
            sec_beta = "Beta Testers",
            sec_about = "Sobre",

            esp_players = "ESP de Jogadores",
            esp_players_d = "Destaca jogadores pelo cargo",
            esp_tags = "Nomes",
            esp_tags_d = "Nome, HP e cargo acima da cabeça",
            gun_esp = "ESP da Arma",
            gun_esp_d = "Destaca armas caídas",
            tp_gun = "TP para Arma e Voltar",
            auto_grab = "Pegar Arma Auto",
            auto_grab_d = "TP automático para a arma",
            killaura = "KILL AURA",
            killaura_d = "Xerife — mira, Murderer — voo + golpe",
            kill_cd = "Cooldown (seg)",
            aim_smooth = "Suavidade da Mira",
            fly_speed = "Velocidade de Voo",
            hitbox_size = "Tamanho da Hitbox (1-20x)",
            remove_hb = "Remover Hitboxes",
            diagnostic = "DIAGNÓSTICO (F9)",
            autofarm = "Farm Automático de Moedas",
            autofarm_d = "Limite de tentativas no slider abaixo",
            attempts = "Tentativas por Moeda",
            reset_coins = "Resetar Memória de Moedas",
            farm_info = "TENTATIVAS POR MOEDA: %d.\nSe após a última tentativa a moeda ainda existir,\nela é marcada como ruim. Reset no botão acima.",
            fly = "Fly (WASD)",
            fly_d = "Voo pela câmera, Space / Ctrl",
            noclip = "Noclip",
            noclip_d = "Atravessar paredes",
            walkspeed = "Velocidade de Caminhada",
            walkspeed_d = "Sua própria velocidade",
            speed_value = "Valor da Velocidade",
            watermark = "Marca d'Água",
            watermark_d = "FPS, ping e modo",
            wm_reset = "Resetar posição da marca d'água",
            fullbright = "Claridade Total",
            fullbright_d = "Iluminação forte",
            refresh_roles = "Atualizar Cargos",
            fix_col = "Consertar Colisões",
            save_cfg = "Salvar Configuração",
            reset_cfg = "Resetar Configurações",
            uninject = "UNINJECT (salvar config)",
            uninject_clear = "UNINJECT + limpar config",
            mode_legit = "LEGIT",
            mode_medium = "MÉDIO",
            mode_hvh = "HVH",
            mode_desc = "legit — honesto · médio — equilíbrio · hvh — hardcore",
            theme_pick = "Clique no card para aplicar",
            lang_hint = "Idioma aplica na hora",
            apply = "Aplicar",
            about_text = "3 modos KillAura · Farm de Moedas · ESP · KillAura\nPainel Admin (O) · Temas e Idiomas\nFeito para a comunidade",
            copy_hint = "Clique no card para copiar o nick",
            role_lead = "Desenvolvedor Líder",
            role_beta = "Beta Tester",
            press_key = "Pressione uma tecla...",
            bind_cancel = "ESC — cancelar · Backspace — limpar",
            yes = "sim", no = "não", on = "ligado", off = "desligado",
            loaded = "VAMPIRE MURDER v1.0 · carregado",
            theme_toast = "Tema: %s",
            lang_toast = "Idioma: Português",
            roles_updated = "Cargos atualizados",
            cfg_saved = "Configuração salva",
            cfg_reset = "Configurações resetadas",
            wm_reset_toast = "Marca d'água resetada",
            coins_reset = "Memória de moedas resetada",
            hb_removed = "Hitboxes removidas",
            no_weapon = "KillAura ON · sem arma",
            diag_msg = "Impresso no console (F9)",
            cols_fixed = "Colisões restauradas",
            sec_aim = "KILLAURA · XERIFE",
            sec_melee = "KILLAURA · MURDERER",
            aim_camera = "Aimbot de Câmera",
            aim_camera_d = "Gira a câmera suavemente para o alvo",
            aim_shoot = "Tiro Auto · Câmera",
            aim_shoot_d = "Atira quando a câmera está no alvo",
            cross_enable = "Aimbot de Mira",
            cross_enable_d = "Move a mira (cursor), não a câmera",
            cross_shoot = "Tiro Auto · Mira",
            cross_shoot_d = "Atira quando a mira está no alvo",
            cross_tol = "Tolerância da mira (px)",
            no_mousemove = "mousemoverel não é suportado — a mira não pode mover",
            aim_only = "Só Murderer",
            aim_only_d = "Atirar apenas no assassino",
            aim_wall = "Checar Parede",
            aim_wall_d = "Não atirar através de paredes",
            aim_fov = "FOV (graus)",
            aim_cd = "Cooldown do tiro",
            aim_pred = "Predição (seg)",
            melee_enable = "Aura de Murderer",
            melee_enable_d = "Legit: mira + hitbox, sem TP/voo",
            melee_aim = "Mira do cursor",
            melee_aim_d = "Move o cursor no alvo",
            melee_range = "Alcance (distância da facada)",
            melee_cd = "Delay da facada",
            melee_tp = "Teletransporte",
            melee_tp_d = "Voar até o alvo",
            no_gun = "KillAura · sem arma",
            mode_toast = "KillAura · %s",
        },
    }

    local listeners = {}
    local current = M.Config.language
    if current ~= "pt" then current = "pt" end
    M.Config.language = current

    function M.t(key, ...)
        local pack = PACKS[current] or PACKS.pt
        local value = pack[key]
        if value == nil then value = PACKS.pt[key] or tostring(key) end
        if select("#", ...) > 0 then
            local ok, formatted = pcall(string.format, value, ...)
            if ok then return formatted end
        end
        return value
    end

    function M.getLang() return current end
    function M.onLang(fn) table.insert(listeners, fn) end
    function M.setLang(code)
        if code ~= "pt" and code ~= "en" then return end
        if code == current then return end
        current = code
        M.Config.language = code
        M.saveConfig()
        for _, fn in ipairs(listeners) do pcall(fn, code) end
    end
end

-- CHAVES DE CARGO
local SHERIFF_KEYS = { "gun", "revolver", "pistol", "firearm" }
local MURDERER_KEYS = { "knife", "bat", "axe", "chainsaw", "sword", "cleaver", "machete",
    "scythe", "pickaxe", "wrench", "crowbar", "screwdriver", "hammer", "sabre", "spiked", "dagger" }

local function containsAny(str, list)
    local lower = string.lower(str)
    for _, key in ipairs(list) do
        if string.find(lower, key, 1, true) then return true end
    end
    return false
end

-- CARGOS
do
    local cache = {}
    local lastFetch = 0

    M.roleCache = cache
    M.ROLE_COLORS = {
        Murderer = Color3.fromRGB(255, 80, 100),
        Sheriff = Color3.fromRGB(80, 155, 255),
        Innocent = Color3.fromRGB(255, 255, 255),
    }

    function M.getRole(plr)
        local cached = cache[plr]
        if cached and tick() - lastFetch < 2 then return cached end
        local role = "Innocent"
        local char = plr.Character
        if char then
            for _, obj in pairs(char:GetChildren()) do
                if obj:IsA("Tool") then
                    if containsAny(obj.Name, SHERIFF_KEYS) then role = "Sheriff" break end
                    if containsAny(obj.Name, MURDERER_KEYS) then role = "Murderer" break end
                end
            end
        end
        if role == "Innocent" then
            local bp = plr:FindFirstChild("Backpack")
            if bp then
                for _, obj in pairs(bp:GetChildren()) do
                    if obj:IsA("Tool") then
                        if containsAny(obj.Name, SHERIFF_KEYS) then role = "Sheriff" break end
                        if containsAny(obj.Name, MURDERER_KEYS) then role = "Murderer" break end
                    end
                end
            end
        end
        cache[plr] = role
        lastFetch = tick()
        return role
    end
end
