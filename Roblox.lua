local Players = game:GetService("Players")
     local ReplicatedStorage = game:GetService(
     "ReplicatedStorage")
     local RunService = game:GetService("RunService")
     local UserInputService = game:GetService(
     "UserInputService")
     local LocalPlayer = Players.LocalPlayer

     local env = getgenv and getgenv() or getfenv()

     local cfg = {
         enabled = false,
         block_decline = true,
         anchor_all = false,
         replay_accept = false,
         replay_interval = 0.15,
     }

     local TRADE_HINTS = {"trade", "offer", "swap", "accept",
     "decline", "confirm", "cancel"}
     local DECLINE_HINTS = {"decline", "cancel", "deny",
     "reject", "quit", "leave"}
     local ACCEPT_HINTS = {"accept", "confirm", "agree"}

     local trade_set = {}
     local trade_list = {}
     if env.TradeFreeze and type(env.TradeFreeze.unload) ==
     "function" then
         pcall(env.TradeFreeze.unload)
     end
     local last_fire = nil
     local last_accept = nil
     local replay_thread = nil
     local capture_next = false
     local hook_active = true
     local old_namecall = nil
     local gui_ref = nil
     local refresh = nil
     local status_hook = nil

     local function wrap(func)
         if type(newcclosure) == "function" then
             return newcclosure(func)
         end
         return func
     end

     local function log(message)
         local line = "[TradeFreeze] " .. tostring(message)
         print(line)
         if status_hook then
             status_hook(line)
         end
     end
     local function contains_hint(text, hints)
         local lower = string.lower(text)
         for _, hint in ipairs(hints) do
             if string.find(lower, hint, 1, true) then
                 return true
             end
         end
         return false
     end
     local function packs_hint(hints, ...)
         local count = select("#", ...)
         for i = 1, count do
             local value = select(i, ...)
             if type(value) == "string" and contains_hint(
     value, hints) then
                 return true
             end
         end
         return false
     end

     local function is_candidate(instance)
         if not (instance:IsA("RemoteEvent") or instance:IsA(
     "RemoteFunction") or instance:IsA(
     "UnreliableRemoteEvent")) then
             return false
         end
         return contains_hint(instance.Name, TRADE_HINTS)
     end
     local function scan()
         trade_set = {}
         trade_list = {}
         for _, root in ipairs({ReplicatedStorage, workspace,
     Players}) do
             local ok, descendants = pcall(function()
                 return root:GetDescendants()
             end)
             if ok and descendants then
                 for _, instance in ipairs(descendants) do
                     if is_candidate(instance) then
                         trade_set[instance] = true
                         table.insert(trade_list, instance)
                     end
                 end
             end
         end
         log(("scan: %d candidate remote(s)"):format(
     #trade_list))
         return trade_list
     end

     local function add(remote)
         if typeof(remote) ~= "Instance" then
             log("add: not an Instance")
             return false
         end
         if not (remote:IsA("RemoteEvent") or remote:IsA(
     "RemoteFunction") or remote:IsA("UnreliableRemoteEvent")
     ) then
             log("add: " .. tostring(remote) .. " is not a
     remote")
             return false
         end
         end
         if trade_set[remote] then
             return true
         end
         trade_set[remote] = true
         table.insert(trade_list, remote)
         log("watching " .. remote:GetFullName())
         return true
     end

     local function install_hook()
         local function new_namecall(self, ...)
             if not hook_active or not old_namecall then
                 return old_namecall(self, ...)
             end

             local method = getnamecallmethod()
             if method == "FireServer" or method ==
     "InvokeServer" then
                 local caller = false
                 if type(checkcaller) == "function" then
                     caller = checkcaller()
                 end
                 local packed = table.pack(...)
                 last_fire = {remote = self, method = method,
     args = packed, t = os.clock()}
                 if packs_hint(ACCEPT_HINTS, ...) or
     contains_hint(self.Name, ACCEPT_HINTS) then
                     last_accept = {remote = self, method =
     method, args = packed}
                 end

                 if capture_next and not caller and not
     trade_set[self] then
                     capture_next = false
                     add(self)
                     if refresh then
                         refresh()
                     end
                 end

                 if cfg.enabled and trade_set[self] and not
     caller and cfg.block_decline and packs_hint(
     DECLINE_HINTS, ...) then
                     log(("blocked %s -> %s"):format(method,
     self:GetFullName()))
                     return nil
                 end
             end
             return old_namecall(self, ...)
         end

         if type(hookmetamethod) == "function" then
             local ok = pcall(function()
                 old_namecall = hookmetamethod(game,
     "__namecall", wrap(new_namecall))
             end)
             if ok and old_namecall then
                 log("namecall hook installed")
                 return true
             end
         end
         local meta = getrawmetatable and getrawmetatable(
     game)
         if not meta then
             log("hook failed: executor lacks hookmetamethod/
     getrawmetatable")
             return false
         end
         setreadonly(meta, false)
         old_namecall = meta.__namecall
         meta.__namecall = wrap(new_namecall)
         setreadonly(meta, true)
         log("namecall hook installed (raw metatable)")
         return true
     end

     local function anchor_characters(state)
         for _, player in ipairs(Players:GetPlayers()) do
             local character = player.Character
             if character then
                 local root = character:FindFirstChild(
     "HumanoidRootPart")
                 if root and root:IsA("BasePart") then
                     root.Anchored = state
                 end
             end
         end
     end
     local function stop_replay()
         if replay_thread then
             local thread = replay_thread
             replay_thread = nil
             pcall(task.cancel, thread)
         end
     end

     local function start_replay()
         stop_replay()
         replay_thread = task.spawn(function()
             while cfg.replay_accept and cfg.enabled do
                 local fire = last_accept
                 if fire and fire.remote and fire.remote.
     Parent ~= nil then
                     pcall(function()
                         fire.remote[fire.method](fire.
     remote, table.unpack(fire.args, 1, fire.args.n))
                     end)
                 end
                 task.wait(cfg.replay_interval)
             end
             replay_thread = nil
         end)
     end
     local function unload()
         hook_active = false
         stop_replay()
         anchor_characters(false)
         if gui_ref then
             gui_ref:Destroy()
             gui_ref = nil
         end
         status_hook = nil
         env.TradeFreeze = nil
         print("[TradeFreeze] unloaded")
     end

     env.TradeFreeze = {
         cfg = cfg,
         scan = function()
             local list = scan()
             if refresh then
                 refresh()
             end
             return list
         end,
         add = function(remote)
             local ok = add(remote)
             if refresh then
                 refresh()
             end
             return ok
         end,
         capture = function()
             capture_next = true
             log("capture armed: perform the trade action
     now")
     end,
         list = function()
             return trade_list
         end,
         last = function()
             return last_fire
         end,
         unload = unload,
     }

     local function build_gui()
         local parent = nil
         if type(gethui) == "function" then
             local ok, hui = pcall(gethui)
             if ok and hui then
                 parent = hui
             end
         end
         if not parent then
             parent = LocalPlayer:FindFirstChild("PlayerGui")
     or LocalPlayer:WaitForChild("PlayerGui")
         end

         local screen = Instance.new("ScreenGui")
         screen.Name = "TF_" .. tostring(math.random(100000,
     999999))
         screen.ResetOnSpawn = false
         screen.IgnoreGuiInset = true
         screen.DisplayOrder = 99
         local parent_ok = pcall(function()
             screen.Parent = parent
         end)
         if not parent_ok then
             screen.Parent = LocalPlayer:WaitForChild(
     "PlayerGui")
     end
         gui_ref = screen

         local frame = Instance.new("Frame")
         frame.Name = "Panel"
         frame.Size = UDim2.new(0, 260, 0, 400)
         frame.Position = UDim2.new(0, 16, 0.5, -200)
         frame.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
         frame.BorderSizePixel = 0
         frame.Active = true
         frame.ClipsDescendants = true
         frame.Parent = screen

         local frame_corner = Instance.new("UICorner")
         frame_corner.CornerRadius = UDim.new(0, 10)
         frame_corner.Parent = frame

         local stroke = Instance.new("UIStroke")
         stroke.Color = Color3.fromRGB(70, 70, 82)
         stroke.Thickness = 1
         stroke.Parent = frame

         local title = Instance.new("Frame")
         title.Name = "Title"
         title.Size = UDim2.new(1, 0, 0, 32)
         title.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
         title.BorderSizePixel = 0
         title.Parent = frame

         local title_label = Instance.new("TextLabel")
         title_label.Size = UDim2.new(1, -16, 1, 0)
         title_label.Position = UDim2.new(0, 10, 0, 0)
         title_label.BackgroundTransparency = 1
         title_label.Text = "TRADE FREEZE"
         title_label.TextColor3 = Color3.fromRGB(235, 235,
     240)
     title_label.TextSize = 14
         title_label.Font = Enum.Font.GothamBold
         title_label.TextXAlignment = Enum.TextXAlignment.
     Left
         title_label.Parent = title

         local content = Instance.new("Frame")
         content.Name = "Content"
         content.Size = UDim2.new(1, -16, 1, -44)
         content.Position = UDim2.new(0, 8, 0, 38)
         content.BackgroundTransparency = 1
         content.Parent = frame

         local layout = Instance.new("UIListLayout")
         layout.Padding = UDim.new(0, 6)
         layout.SortOrder = Enum.SortOrder.LayoutOrder
         layout.Parent = content

         local order = 0
         local function next_order(instance)
             order = order + 1
             instance.LayoutOrder = order
             return instance
         end

         local function make_button(text)
             local button = Instance.new("TextButton")
             button.Size = UDim2.new(1, 0, 0, 30)
             button.BackgroundColor3 = Color3.fromRGB(60, 60,
     68)
             button.TextColor3 = Color3.fromRGB(235, 235,
     240)
     button.TextSize = 13
             button.Font = Enum.Font.Code
             button.Text = text
             button.AutoButtonColor = true
             button.BorderSizePixel = 0
             button.Parent = content
             local corner = Instance.new("UICorner")
             corner.CornerRadius = UDim.new(0, 6)
             corner.Parent = button
             next_order(button)
             return button
         end

         local function paint(button, state)
             button.BackgroundColor3 = state and Color3.
     fromRGB(40, 150, 88) or Color3.fromRGB(60, 60, 68)
         end

         local freeze_btn = make_button("Freeze: OFF")
         local block_btn = make_button("Block Decline: ON")
         local anchor_btn = make_button("Anchor Players:
     OFF")
         local replay_btn = make_button("Replay Accept: OFF")
         local rescan_btn = make_button("Rescan Remotes")
         local capture_btn = make_button("Capture Next
     Remote")
     local count_label = Instance.new("TextLabel")
         count_label.Size = UDim2.new(1, 0, 0, 16)
         count_label.BackgroundTransparency = 1
         count_label.TextColor3 = Color3.fromRGB(160, 160,
     172)
         count_label.TextSize = 12
         count_label.Font = Enum.Font.Code
         count_label.TextXAlignment = Enum.TextXAlignment.
     Left
         count_label.Text = "watched remotes: 0"
         count_label.Parent = content
         next_order(count_label)

         local status = Instance.new("TextLabel")
         status.Size = UDim2.new(1, 0, 0, 52)
         status.BackgroundTransparency = 1
         status.TextColor3 = Color3.fromRGB(150, 150, 162)
         status.TextSize = 11
         status.Font = Enum.Font.Code
         status.TextWrapped = true
         status.TextXAlignment = Enum.TextXAlignment.Left
         status.TextYAlignment = Enum.TextYAlignment.Top
         status.Text = "ready"
         status.Parent = content
         next_order(status)

         status_hook = function(line)
             status.Text = string.sub(line, -180)
         end

         refresh = function()
         freeze_btn.Text = "Freeze: " .. (cfg.enabled and
     "ARMED" or "OFF")
             paint(freeze_btn, cfg.enabled)
             block_btn.Text = "Block Decline: " .. (cfg.
     block_decline and "ON" or "OFF")
             paint(block_btn, cfg.block_decline)
             anchor_btn.Text = "Anchor Players: " .. (cfg.
     anchor_all and "ON" or "OFF")
             paint(anchor_btn, cfg.anchor_all)
             replay_btn.Text = "Replay Accept: " .. (cfg.
     replay_accept and "ON" or "OFF")
             paint(replay_btn, cfg.replay_accept)
             count_label.Text = ("watched remotes: %d"):
     format(#trade_list)
         end

         freeze_btn.MouseButton1Click:Connect(function()
             cfg.enabled = not cfg.enabled
             if cfg.enabled then
                 if cfg.replay_accept then
                     start_replay()
                 end
             else
                 stop_replay()
             end
             refresh()
             log("freeze " .. (cfg.enabled and "ARMED" or
     "OFF"))
         end)

         block_btn.MouseButton1Click:Connect(function()
             cfg.block_decline = not cfg.block_decline
             refresh()
             log("block decline " .. (cfg.block_decline and "ON" or "OFF"))
             end)
             anchor_btn.MouseButton1Click:Connect(function()
             cfg.anchor_all = not cfg.anchor_all
             anchor_characters(cfg.anchor_all)
             refresh()
             log("anchor players " .. (cfg.anchor_all and
     "ON" or "OFF"))
         end)

         replay_btn.MouseButton1Click:Connect(function()
             cfg.replay_accept = not cfg.replay_accept
             if cfg.replay_accept and cfg.enabled then
                 start_replay()
             else
                 stop_replay()
             end
             refresh()
             log("replay accept " .. (cfg.replay_accept and
     "ON" or "OFF"))
         end)

         rescan_btn.MouseButton1Click:Connect(function()
             scan()
             refresh()
         end)

         capture_btn.MouseButton1Click:Connect(function()
             capture_next = true
             log("capture armed: perform the trade action
     now")
         end)

         local dragging = false
         local drag_start = nil
         local drag_origin = nil
         
         title.InputBegan:Connect(function(input)
             if input.UserInputType == Enum.UserInputType.
     MouseButton1 or input.UserInputType == Enum.
     UserInputType.Touch then
                 dragging = true
                 drag_start = input.Position
                 drag_origin = frame.Position
             end
         end)

         UserInputService.InputEnded:Connect(function(input)
             if input.UserInputType == Enum.UserInputType == Enum.UserInputType.Touch then
                     local delta = input.Position -
     drag_start
                     frame.Position = UDim2.new(
                         drag_origin.X.Scale,
                         drag_origin.X.Offset + delta.X,
                         drag_origin.Y.Scale,
                         drag_origin.Y.Offset + delta.Y
                     )
                 end
             end
         end)
     end
     
     install_hook()
     scan()
     local gui_ok, gui_err = pcall(build_gui)
     if gui_ok then
         refresh()
     else
         log("gui failed: " .. tostring(gui_err))
     end

     local anchor_accum = 0
     RunService.Heartbeat:Connect(function(dt)
         if cfg.anchor_all then
             anchor_accum = anchor_accum + dt
             if anchor_accum >= 0.5 then
                 anchor_accum = 0
                 anchor_characters(true)
             end
         end
     end)