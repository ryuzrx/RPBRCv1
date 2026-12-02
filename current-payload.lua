--!nocheck
-- RPBRC — loadstring UI. External-style menu that runs inside an executor.
-- Core: ESP, bed ESP, target HUD, aim assist, triggerbot, autoclicker,
-- player picker, fly/speed/jump, anti-AFK, HWID view, detector, clean unload.
-- This is a script, not the RPBRC.app external. It needs an executor.

local genv = (getgenv and getgenv()) or _G
if genv.RPBRC_UNLOAD then pcall(genv.RPBRC_UNLOAD) end
genv.RPBRC_LOADED = true

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local VirtualUser = game:GetService("VirtualUser")
local Lighting = game:GetService("Lighting")
local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then repeat task.wait(0.1) until Players.LocalPlayer; LocalPlayer = Players.LocalPlayer end
local Camera = workspace.CurrentCamera
if not Camera then repeat task.wait(0.1); Camera = workspace.CurrentCamera until Camera end
local task = task or { wait = wait, spawn = spawn, delay = delay }
local mouse1click = mouse1click or (syn and syn.mouse1click)
local mouse1press = mouse1press or (syn and syn.mouse1press)
local mouse1release = mouse1release or (syn and syn.mouse1release)
local function click()
    if mouse1click then return pcall(mouse1click) end
    if mouse1press and mouse1release then
        pcall(mouse1press); task.wait(0.03); return pcall(mouse1release)
    end
    return pcall(function() VirtualUser:ClickButton1(Vector2.new()) end)
end

local ACCENT = Color3.fromRGB(255, 59, 92)
local BG = Color3.fromRGB(9, 9, 11)
local PANEL = Color3.fromRGB(15, 15, 18)
local TEXT = Color3.fromRGB(238, 238, 242)
local MUTED = Color3.fromRGB(125, 125, 135)
local STROKE = Color3.fromRGB(38, 38, 44)

local cfg = {
    visuals = {
        esp = true, box = true, name = true, health = true, distance = true,
        tracer = false, team = true, maxDist = 1200, chams = false,
        bed = true, hud = true, fov = false, fps = false, shaders = false,
    },
    aim = {
        enabled = true, fov = 130, smooth = 0.28, team = true,
        selectedOnly = false, always = true,
        button = Enum.UserInputType.MouseButton2,
    },
    combat = {
        trigger = false, triggerFov = 26, autoclicker = false, cps = 12,
        killaura = false, killRange = 18, killAPS = 8,
        bedNuker = false, bedRange = 24,
        sprint = false, noSlow = false, highJump = false, noFall = false,
        hitboxes = false, keepSprint = false, projectile = false,
    },
    misc = {
        fly = false, flySpeed = 55, speed = 16, jump = 50, antiafk = false,
        autoTool = false, infJump = false, fullbright = false, antiKB = false,
        freecam = false, nuker = false, nukeRadius = 18,
        armorSwitch = false, autoConsume = false,
    },
    selected = nil,
}

local DrawingLib = Drawing
if not DrawingLib then warn("RPBRCv1: Drawing API unavailable; ESP/HUD disabled, UI still loads") end
local function drawing(kind)
    if not DrawingLib then return nil end
    local ok, obj = pcall(function() return DrawingLib.new(kind) end)
    if ok then return obj end
    return nil
end

local function make(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props or {}) do obj[k] = v end
    if parent then obj.Parent = parent end
    return obj
end

local function corner(parent, radius)
    local c = make("UICorner", { CornerRadius = UDim.new(0, radius or 7) }, parent)
    return c
end

local function stroke(parent, color, thickness)
    return make("UIStroke", {
        Color = color or STROKE,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
end

local function hudParent()
    local p = game:GetService("CoreGui")
    pcall(function() if gethui then p = gethui() end end)
    return p
end

local gui = make("ScreenGui", {
    Name = "RPBRCv1",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 9999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, hudParent())
pcall(function()
    if syn and syn.protect_gui then syn.protect_gui(gui)
    elseif protectgui then protectgui(gui) end
end)

local main = make("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(1000, 650),
    Position = UDim2.new(0.5, -500, 0.5, -325),
    BackgroundColor3 = BG,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Active = true,
}, gui)
corner(main, 10); stroke(main, STROKE, 1)

local titlebar = make("Frame", {
    Size = UDim2.new(1, 0, 0, 42),
    BackgroundColor3 = PANEL,
    BorderSizePixel = 0,
}, main)
local logo = make("TextLabel", {
    Size = UDim2.fromOffset(120, 42), Position = UDim2.fromOffset(14, 0),
    BackgroundTransparency = 1, Text = "RPBRCv1", TextColor3 = TEXT,
    Font = Enum.Font.GothamBold, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left,
}, titlebar)
local subtitle = make("TextLabel", {
    Size = UDim2.fromOffset(220, 42), Position = UDim2.fromOffset(132, 0),
    BackgroundTransparency = 1, Text = "RPBRCv1 · universal", TextColor3 = MUTED,
    Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
}, titlebar)
local close = make("TextButton", {
    Size = UDim2.fromOffset(30, 24), Position = UDim2.new(1, -42, 0, 9),
    BackgroundColor3 = Color3.fromRGB(28, 28, 33), Text = "×",
    TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 16, AutoButtonColor = false,
}, titlebar)
corner(close, 5)

local tabbar = make("Frame", {
    Size = UDim2.new(0, 150, 1, -42), Position = UDim2.fromOffset(0, 42),
    BackgroundColor3 = Color3.fromRGB(11, 11, 13), BorderSizePixel = 0,
}, main)
local tablist = make("UIListLayout", {
    Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
}, tabbar)
make("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, tabbar)

local pages = {}
local activeContainer = nil
local pageHolder = make("Frame", {
    Size = UDim2.new(1, -150, 1, -42), Position = UDim2.fromOffset(150, 42),
    BackgroundTransparency = 1, ClipsDescendants = true,
}, main)
local activeTab = nil
local function selectTab(name)
    activeTab = name
    for n, page in pairs(pages) do page.Visible = (n == name) end
    for _, btn in ipairs(tabbar:GetChildren()) do
        if btn:IsA("TextButton") then
            local on = btn.Name == "tab_" .. name
            btn.BackgroundColor3 = on and Color3.fromRGB(28, 20, 23) or Color3.fromRGB(15, 15, 18)
            btn.TextColor3 = on and ACCENT or MUTED
        end
    end
end

local function addTab(name)
    local btn = make("TextButton", {
        Name = "tab_" .. name, Size = UDim2.new(1, 0, 0, 30),
        BackgroundColor3 = Color3.fromRGB(15, 15, 18), Text = name,
        TextColor3 = MUTED, Font = Enum.Font.GothamMedium, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
    }, tabbar)
    make("UIPadding", { PaddingLeft = UDim.new(0, 10) }, btn)
    corner(btn, 6)
    local page = make("ScrollingFrame", {
        Name = "page_" .. name, Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = ACCENT,
        CanvasSize = UDim2.new(0, 0, 0, 0), Visible = false,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, pageHolder)
    local layout = make("UIListLayout", {
        Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
    }, page)
    make("UIPadding", {
        PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 14),
        PaddingRight = UDim.new(0, 14), PaddingBottom = UDim.new(0, 12),
    }, page)
    pages[name] = page
    activeContainer = page
    btn.MouseButton1Click:Connect(function() selectTab(name) end)
    return page
end

local function section(page, text)
    local header = make("TextButton", {
        Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = Color3.fromRGB(17, 17, 21),
        Text = "  ▾  " .. string.upper(text), TextColor3 = ACCENT, Font = Enum.Font.GothamBold,
        TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
    }, page)
    corner(header, 5)
    local content = make("Frame", {
        Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.Y, ClipsDescendants = true,
    }, page)
    local layout = make("UIListLayout", {
        Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
    }, content)
    make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, content)
    header.MouseButton1Click:Connect(function()
        content.Visible = not content.Visible
        header.Text = (content.Visible and "  ▾  " or "  ▸  ") .. string.upper(text)
    end)
    activeContainer = content
    return content
end

local function toggle(page, text, default, callback)
    page = activeContainer or page
    local row = make("Frame", {
        Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1,
    }, page)
    make("TextLabel", {
        Size = UDim2.new(1, -52, 1, 0), BackgroundTransparency = 1,
        Text = text, TextColor3 = TEXT, Font = Enum.Font.Gotham, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    local btn = make("TextButton", {
        Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -40, 0.5, -10),
        BackgroundColor3 = Color3.fromRGB(28, 28, 33), Text = "", AutoButtonColor = false,
    }, row)
    corner(btn, 10)
    local knob = make("Frame", {
        Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(2, 2),
        BackgroundColor3 = MUTED, BorderSizePixel = 0,
    }, btn)
    corner(knob, 8)
    local state = default
    local function set(v, fire)
        state = v
        TweenService:Create(btn, TweenInfo.new(0.15), {
            BackgroundColor3 = v and ACCENT or Color3.fromRGB(28, 28, 33),
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.15), {
            Position = v and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2),
            BackgroundColor3 = v and Color3.fromRGB(255, 255, 255) or MUTED,
        }):Play()
        if fire and callback then callback(v) end
    end
    btn.MouseButton1Click:Connect(function() set(not state, true) end)
    set(default, false)
    return row, function() return state end
end

local function locked(page, text, reason)
    page = activeContainer or page
    local row = make("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1 }, page)
    make("TextLabel", {
        Size = UDim2.new(1, -70, 1, 0), BackgroundTransparency = 1,
        Text = text, TextColor3 = Color3.fromRGB(105, 105, 115), Font = Enum.Font.Gotham,
        TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    make("TextLabel", {
        Size = UDim2.fromOffset(64, 18), Position = UDim2.new(1, -64, 0.5, -9),
        BackgroundColor3 = Color3.fromRGB(24, 24, 28), Text = reason or "SERVER",
        TextColor3 = MUTED, Font = Enum.Font.GothamBold, TextSize = 8,
    }, row)
    return row
end

local function slider(page, text, min, max, default, callback)
    page = activeContainer or page
    local row = make("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1 }, page)
    local label = make("TextLabel", {
        Size = UDim2.new(1, -50, 0, 18), BackgroundTransparency = 1,
        Text = text, TextColor3 = TEXT, Font = Enum.Font.Gotham, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    local value = make("TextLabel", {
        Size = UDim2.fromOffset(50, 18), Position = UDim2.new(1, -50, 0, 0),
        BackgroundTransparency = 1, Text = tostring(default), TextColor3 = ACCENT,
        Font = Enum.Font.GothamMedium, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right,
    }, row)
    local track = make("Frame", {
        Size = UDim2.new(1, 0, 0, 4), Position = UDim2.fromOffset(0, 30),
        BackgroundColor3 = Color3.fromRGB(30, 30, 35), BorderSizePixel = 0,
    }, row); corner(track, 2)
    local fill = make("Frame", {
        Size = UDim2.new((default - min) / (max - min), 0, 1, 0),
        BackgroundColor3 = ACCENT, BorderSizePixel = 0,
    }, track); corner(fill, 2)
    local hit = make("TextButton", {
        Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 22),
        BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
    }, row)
    local dragging = false
    local function apply(x)
        local rel = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        local v = min + (max - min) * rel
        fill.Size = UDim2.new(rel, 0, 1, 0)
        value.Text = tostring(math.floor(v * 10 + 0.5) / 10)
        if callback then callback(v) end
    end
    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true; apply(input.Position.X) end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then apply(input.Position.X) end
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
    return row
end

local function button(page, text, callback)
    page = activeContainer or page
    local btn = make("TextButton", {
        Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Color3.fromRGB(22, 22, 27),
        Text = text, TextColor3 = TEXT, Font = Enum.Font.GothamMedium, TextSize = 12,
        AutoButtonColor = false,
    }, page); corner(btn, 6); stroke(btn, STROKE)
    btn.MouseButton1Click:Connect(callback)
    return btn
end

-- pages
local combat = addTab("Combat")
section(combat, "aim")
toggle(combat, "Aim Assist", cfg.aim.enabled, function(v) cfg.aim.enabled = v end)
slider(combat, "Aim FOV", 30, 400, cfg.aim.fov, function(v) cfg.aim.fov = v end)
slider(combat, "Smoothing", 0.05, 0.9, cfg.aim.smooth, function(v) cfg.aim.smooth = v end)
toggle(combat, "Team Check", cfg.aim.team, function(v) cfg.aim.team = v end)
toggle(combat, "Selected Player Only", cfg.aim.selectedOnly, function(v) cfg.aim.selectedOnly = v end)
toggle(combat, "Aim Always (no RMB)", cfg.aim.always, function(v) cfg.aim.always = v end)
section(combat, "trigger")
toggle(combat, "Triggerbot", cfg.combat.trigger, function(v) cfg.combat.trigger = v end)
slider(combat, "Trigger FOV", 4, 80, cfg.combat.triggerFov, function(v) cfg.combat.triggerFov = v end)
section(combat, "clicker")
toggle(combat, "Auto Clicker", cfg.combat.autoclicker, function(v) cfg.combat.autoclicker = v end)
slider(combat, "CPS", 1, 30, cfg.combat.cps, function(v) cfg.combat.cps = v end)
section(combat, "killaura")
toggle(combat, "Killaura", cfg.combat.killaura, function(v) cfg.combat.killaura = v end)
slider(combat, "Kill Range", 5, 40, cfg.combat.killRange, function(v) cfg.combat.killRange = v end)
slider(combat, "Attacks / sec", 1, 20, cfg.combat.killAPS, function(v) cfg.combat.killAPS = v end)
section(combat, "movement")
toggle(combat, "Sprint", cfg.combat.sprint, function(v) cfg.combat.sprint = v end)
toggle(combat, "No Slow", cfg.combat.noSlow, function(v) cfg.combat.noSlow = v end)
toggle(combat, "High Jump", cfg.combat.highJump, function(v) cfg.combat.highJump = v end)
toggle(combat, "No Fall", cfg.combat.noFall, function(v) cfg.combat.noFall = v end)
toggle(combat, "Hitboxes", cfg.combat.hitboxes, function(v) cfg.combat.hitboxes = v end)
toggle(combat, "Keep Sprint", cfg.combat.keepSprint, function(v) cfg.combat.keepSprint = v end)

local visuals = addTab("Visuals")
section(visuals, "players")
toggle(visuals, "ESP", cfg.visuals.esp, function(v) cfg.visuals.esp = v end)
toggle(visuals, "Box", cfg.visuals.box, function(v) cfg.visuals.box = v end)
toggle(visuals, "Name", cfg.visuals.name, function(v) cfg.visuals.name = v end)
toggle(visuals, "Health Bar", cfg.visuals.health, function(v) cfg.visuals.health = v end)
toggle(visuals, "Distance", cfg.visuals.distance, function(v) cfg.visuals.distance = v end)
toggle(visuals, "Tracer", cfg.visuals.tracer, function(v) cfg.visuals.tracer = v end)
toggle(visuals, "Chams", cfg.visuals.chams, function(v) cfg.visuals.chams = v end)
toggle(visuals, "Team Check", cfg.visuals.team, function(v) cfg.visuals.team = v end)
slider(visuals, "Max Distance", 100, 4000, cfg.visuals.maxDist, function(v) cfg.visuals.maxDist = v end)
section(visuals, "world")
toggle(visuals, "Bed ESP", cfg.visuals.bed, function(v) cfg.visuals.bed = v end)
toggle(visuals, "Target HUD", cfg.visuals.hud, function(v) cfg.visuals.hud = v end)
toggle(visuals, "FOV Circle", cfg.visuals.fov, function(v) cfg.visuals.fov = v end)
section(visuals, "performance")
toggle(visuals, "FPS Booster", cfg.visuals.fps, function(v) cfg.visuals.fps = v end)
toggle(visuals, "Shaders", cfg.visuals.shaders, function(v) cfg.visuals.shaders = v end)

local playersPage = addTab("Players")
section(playersPage, "in server")
local selectedLabel = make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1,
    Text = "selected: none", TextColor3 = MUTED, Font = Enum.Font.Gotham, TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, playersPage)
local list = make("Frame", { Size = UDim2.new(1, 0, 0, 210), BackgroundTransparency = 1 }, playersPage)
local listLayout = make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
local function refreshPlayers()
    for _, c in ipairs(list:GetChildren()) do
        if c:IsA("TextButton") then c:Destroy() end
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            local row = make("TextButton", {
                Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = Color3.fromRGB(18, 18, 22),
                Text = "  " .. p.Name, TextColor3 = TEXT, Font = Enum.Font.Gotham,
                TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
            }, list); corner(row, 5)
            row.MouseButton1Click:Connect(function()
                cfg.selected = (cfg.selected == p and nil or p)
                selectedLabel.Text = "selected: " .. (cfg.selected and cfg.selected.Name or "none")
            end)
        end
    end
end
button(playersPage, "Refresh player list", refreshPlayers)
Players.PlayerAdded:Connect(refreshPlayers)
Players.PlayerRemoving:Connect(function() task.delay(0.2, refreshPlayers) end)
task.spawn(refreshPlayers)

local bedwars = addTab("BedWars")
section(bedwars, "beds")
toggle(bedwars, "Bed ESP", cfg.visuals.bed, function(v) cfg.visuals.bed = v end)
toggle(bedwars, "Bed Nuker", cfg.combat.bedNuker, function(v) cfg.combat.bedNuker = v end)
slider(bedwars, "Bed Nuke Range", 8, 50, cfg.combat.bedRange, function(v) cfg.combat.bedRange = v end)
local alarm = false
toggle(bedwars, "Bed Alarm (chat)", false, function(v) alarm = v end)
section(bedwars, "notes")
make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 54), BackgroundTransparency = 1,
    Text = "Bed ESP scans workspace for BaseParts named bed. Bed colour is read from the part. Bed alarm prints the nearest bed distance.",
    TextWrapped = true, TextColor3 = MUTED, Font = Enum.Font.Gotham, TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
}, bedwars)

local misc = addTab("Misc")
section(misc, "movement")
toggle(misc, "Fly", cfg.misc.fly, function(v) cfg.misc.fly = v end)
slider(misc, "Fly Speed", 10, 200, cfg.misc.flySpeed, function(v) cfg.misc.flySpeed = v end)
slider(misc, "Walk Speed", 8, 200, cfg.misc.speed, function(v)
    cfg.misc.speed = v
    local c = LocalPlayer.Character; local h = c and c:FindFirstChildOfClass("Humanoid")
    if h then h.WalkSpeed = v end
end)
slider(misc, "Jump Power", 20, 200, cfg.misc.jump, function(v)
    cfg.misc.jump = v
    local c = LocalPlayer.Character; local h = c and c:FindFirstChildOfClass("Humanoid")
    if h then h.UseJumpPower = true; h.JumpPower = v end
end)
section(misc, "utility")
toggle(misc, "Auto Tool", cfg.misc.autoTool, function(v) cfg.misc.autoTool = v end)
toggle(misc, "Infinite Jump", cfg.misc.infJump, function(v) cfg.misc.infJump = v end)
toggle(misc, "Anti Knockback", cfg.misc.antiKB, function(v) cfg.misc.antiKB = v end)
toggle(misc, "Fullbright", cfg.misc.fullbright, function(v) cfg.misc.fullbright = v end)
toggle(misc, "Anti AFK", cfg.misc.antiafk, function(v) cfg.misc.antiafk = v end)
toggle(misc, "Freecam", cfg.misc.freecam, function(v) cfg.misc.freecam = v end)
toggle(misc, "Nuker (client)", cfg.misc.nuker, function(v) cfg.misc.nuker = v end)
slider(misc, "Nuke Radius", 6, 50, cfg.misc.nukeRadius, function(v) cfg.misc.nukeRadius = v end)
toggle(misc, "Armor Switch", cfg.misc.armorSwitch, function(v) cfg.misc.armorSwitch = v end)
toggle(misc, "Auto Consume", cfg.misc.autoConsume, function(v) cfg.misc.autoConsume = v end)
local hwid = make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1,
    Text = "HWID: read-only in most executors", TextColor3 = MUTED,
    Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
}, misc)
button(misc, "Spoof HWID getter (session)", function()
    local fake = "RPBRC-" .. tostring(math.random(100000, 999999))
    pcall(function() genv.gethwid = function() return fake end end)
    pcall(function() genv.get_hwid = function() return fake end end)
    hwid.Text = "HWID getter spoofed: " .. fake
end)
local detector = make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1,
    Text = "", TextWrapped = true, TextColor3 = MUTED,
    Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
}, misc)
button(misc, "Run local GUI detector", function()
    local hits = {}
    for _, d in ipairs(game:GetService("CoreGui"):GetDescendants()) do
        if d:IsA("ScreenGui") and d ~= gui then
            local n = d.Name:lower()
            if n:find("esp") or n:find("aim") or n:find("cheat") or n:find("synapse") then
                table.insert(hits, d.Name)
            end
        end
    end
    detector.Text = #hits == 0 and "No obvious cheat GUIs found." or table.concat(hits, ", ")
end)
button(misc, "Unload RPBRC", function() pcall(function() genv.RPBRC_UNLOAD() end) end)

local settings = addTab("Settings")
section(settings, "interface")
make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1,
    Text = "RightShift — show / hide menu", TextColor3 = TEXT,
    Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
}, settings)
make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1,
    Text = "RPBRC is a loadstring UI. It uses executor Drawing and Roblox APIs; it is not the RPBRC.app external and has no task-port attachment.",
    TextWrapped = true, TextColor3 = MUTED, Font = Enum.Font.Gotham, TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
}, settings)
local sanityLabel = make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 76), BackgroundTransparency = 1, Text = "",
    TextWrapped = true, TextColor3 = MUTED, Font = Enum.Font.Gotham, TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
}, settings)
button(settings, "Run sanity check", function()
    local out = {}
    table.insert(out, "Drawing: " .. (DrawingLib and "yes" or "NO (Billboard fallback)") )
    table.insert(out, "mouse1click: " .. (mouse1click and "yes" or "fallback"))
    table.insert(out, "gethui: " .. (gethui and "yes" or "CoreGui"))
    table.insert(out, "writefile: " .. (type(writefile) == "function" and "yes" or "no"))
    table.insert(out, "players: " .. tostring(#Players:GetPlayers()))
    table.insert(out, "camera: " .. (Camera and "yes" or "NO"))
    table.insert(out, "features: " .. tostring(#Players:GetPlayers()) .. " players, client loops active")
    sanityLabel.Text = table.concat(out, "  ·  ")
end)


local blatant = addTab("Blatant")
section(blatant, "blatant")
toggle(blatant, "Fly", cfg.misc.fly, function(v) cfg.misc.fly = v end)
toggle(blatant, "High Jump", cfg.combat.highJump, function(v) cfg.combat.highJump = v end)
toggle(blatant, "Infinite Jump", cfg.misc.infJump, function(v) cfg.misc.infJump = v end)
toggle(blatant, "Keep Sprint", cfg.combat.keepSprint, function(v) cfg.combat.keepSprint = v end)
toggle(blatant, "Killaura", cfg.combat.killaura, function(v) cfg.combat.killaura = v end)
toggle(blatant, "No Fall", cfg.combat.noFall, function(v) cfg.combat.noFall = v end)
toggle(blatant, "No Slow", cfg.combat.noSlow, function(v) cfg.combat.noSlow = v end)
toggle(blatant, "Hitboxes", cfg.combat.hitboxes, function(v) cfg.combat.hitboxes = v end)
locked(blatant, "Anti Fall"); locked(blatant, "Fast Break")
locked(blatant, "Infinite Fly"); locked(blatant, "Long Jump")
toggle(blatant, "Projectile Aimbot", cfg.combat.projectile, function(v) cfg.combat.projectile = v end)
locked(blatant, "Projectile Aura")

local render = addTab("Render")
section(render, "render")
toggle(render, "Bed ESP", cfg.visuals.bed, function(v) cfg.visuals.bed = v end)
toggle(render, "Chams", cfg.visuals.chams, function(v) cfg.visuals.chams = v end)
toggle(render, "ESP", cfg.visuals.esp, function(v) cfg.visuals.esp = v end)
toggle(render, "FPS Booster", cfg.visuals.fps, function(v) cfg.visuals.fps = v end)
toggle(render, "Shaders", cfg.visuals.shaders, function(v) cfg.visuals.shaders = v end)
locked(render, "Bed Plates"); locked(render, "Crop ESP")
locked(render, "Item ESP"); locked(render, "Kit Display")
locked(render, "Kit ESP"); locked(render, "Skin Changer")

local utility = addTab("Utility")
section(utility, "utility")
locked(utility, "Cheat Detector", "LOCAL")
locked(utility, "Device Spoofer", "LOCAL")
toggle(utility, "Nuker (client)", cfg.misc.nuker, function(v) cfg.misc.nuker = v end)
locked(utility, "Anti Suffocate"); locked(utility, "Auto Match Dodge")
locked(utility, "Auto Pearl"); locked(utility, "Auto Shoot")
locked(utility, "Auto Void Drop"); locked(utility, "Fake Lag")
locked(utility, "Infinite Krystal"); locked(utility, "Kit Extender")
locked(utility, "Nick Hider"); locked(utility, "PickUp Range")

local world = addTab("World")
section(world, "world")
toggle(world, "Anti-AFK", cfg.misc.antiafk, function(v) cfg.misc.antiafk = v end)
toggle(world, "Auto Tool", cfg.misc.autoTool, function(v) cfg.misc.autoTool = v end)
toggle(world, "Freecam", cfg.misc.freecam, function(v) cfg.misc.freecam = v end)
locked(world, "Bed Protector"); locked(world, "Block In")
locked(world, "Chest Steal"); locked(world, "Fast Place")
locked(world, "Kit Spy"); locked(world, "Phase Mine")

local inventory = addTab("Inventory")
section(inventory, "inventory")
toggle(inventory, "Armor Switch", cfg.misc.armorSwitch, function(v) cfg.misc.armorSwitch = v end)
toggle(inventory, "Auto Consume", cfg.misc.autoConsume, function(v) cfg.misc.autoConsume = v end)
locked(inventory, "Auto Buy"); locked(inventory, "Auto Chest Split")
locked(inventory, "Auto Fish"); locked(inventory, "Auto Hotbar")
locked(inventory, "Auto Steal"); locked(inventory, "Fast Consume")

local kits = addTab("Kits")
section(kits, "bedwars kits")
for _, name in ipairs({"AutoAbaddon", "AutoAdetunde", "AutoAgni", "AutoArachna", "AutoBeekeeper", "AutoBountyHunter", "AutoBuilder", "AutoCaitlyn", "AutoCard", "AutoCobalt", "AutoCogsworth", "AutoConqueror", "AutoCrocowolf", "AutoCyber"}) do
    locked(kits, name)
end

close.MouseButton1Click:Connect(function() main.Visible = false end)
selectTab("Combat")

-- drag
local dragging, dragInput, dragStart, startPos
titlebar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true; dragStart = input.Position; startPos = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
titlebar.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement then dragInput = input end
end)
UIS.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

-- Drawing objects
local connection
local espCache = {}
local bedCache = {}
local targetHud = drawing("Text")
local fovCircle = drawing("Circle")
if targetHud then
    targetHud.Size = 14; targetHud.Center = true; targetHud.Outline = true
    targetHud.OutlineColor = Color3.new(0, 0, 0); targetHud.Visible = false
end
if fovCircle then
    fovCircle.Thickness = 1; fovCircle.Filled = false; fovCircle.Visible = false
end

local function character(plr)
    local c = plr.Character
    if not c then return nil end
    local h = c:FindFirstChildOfClass("Humanoid")
    local head = c:FindFirstChild("Head")
    local root = c:FindFirstChild("HumanoidRootPart")
    if h and head and root and h.Health > 0 then return c, h, head, root end
    return nil
end

local function visibleTarget(plr)
    if plr == LocalPlayer then return nil end
    local c, h, head, root = character(plr)
    if not c then return nil end
    if cfg.visuals.team and LocalPlayer.Team and plr.Team == LocalPlayer.Team then return nil end
    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local dist = myRoot and (myRoot.Position - root.Position).Magnitude or 0
    if dist > cfg.visuals.maxDist then return nil end
    local screen, on = Camera:WorldToViewportPoint(head.Position)
    if not on or screen.Z <= 0 then return nil end
    return c, h, head, root, dist, screen
end

local function show(o, v) if o then o.Visible = v end end

local fallbackCache = {}
local function fallbackESP()
    for plr, d in pairs(fallbackCache) do
        if not plr.Parent then
            pcall(function() d.hl:Destroy(); d.bb:Destroy() end)
            fallbackCache[plr] = nil
        end
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local c, h, head = character(plr)
            local d = fallbackCache[plr]
            if d and (not d.hl.Parent or not d.bb.Parent) then d = nil; fallbackCache[plr] = nil end
            if c and (cfg.visuals.esp or cfg.visuals.chams) then
                if not d then
                    local hl = Instance.new("Highlight")
                    hl.Name = "RPBRCv1_HL"
                    hl.FillColor = ACCENT; hl.OutlineColor = ACCENT
                    hl.FillTransparency = 0.7; hl.OutlineTransparency = 0.1
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.Adornee = c; hl.Parent = c
                    local bb = Instance.new("BillboardGui")
                    bb.Name = "RPBRCv1_BB"
                    bb.Size = UDim2.fromOffset(160, 34)
                    bb.StudsOffset = Vector3.new(0, 2.3, 0)
                    bb.AlwaysOnTop = true
                    bb.MaxDistance = cfg.visuals.maxDist
                    bb.Adornee = head; bb.Parent = head
                    local label = Instance.new("TextLabel")
                    label.Size = UDim2.fromScale(1, 1)
                    label.BackgroundTransparency = 1
                    label.TextColor3 = Color3.fromRGB(255, 255, 255)
                    label.TextStrokeTransparency = 0
                    label.TextStrokeColor3 = Color3.new(0, 0, 0)
                    label.Font = Enum.Font.GothamBold
                    label.TextSize = 13
                    label.Text = plr.Name
                    label.Parent = bb
                    d = { hl = hl, bb = bb, label = label }
                    fallbackCache[plr] = d
                end
                d.hl.Adornee = c; d.hl.Enabled = cfg.visuals.chams
                d.bb.Adornee = head
                d.bb.Enabled = (DrawingLib == nil) and cfg.visuals.esp
                d.bb.MaxDistance = cfg.visuals.maxDist
                d.label.Text = string.format("%s  %d HP", plr.Name, math.floor(h.Health))
            elseif d then
                d.hl.Enabled = false; d.bb.Enabled = false
            end
        end
    end
end

local function drawESP()
    if not DrawingLib then return end
    for plr, d in pairs(espCache) do
        if not plr.Parent or not cfg.visuals.esp then
            for _, o in pairs(d) do show(o, false) end
        end
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and cfg.visuals.esp then
            local c, h, head, root, dist, screen = visibleTarget(plr)
            local d = espCache[plr]
            if c and d then
                local height = math.clamp(4200 / math.max(dist, 1), 24, 320)
                local width = height * 0.5
                local pos = Vector2.new(screen.X - width / 2, screen.Y - height / 2)
                if cfg.visuals.box then
                    d.box.Visible = true; d.box.Color = ACCENT; d.box.Thickness = 1
                    d.box.Position = pos; d.box.Size = Vector2.new(width, height)
                else show(d.box, false) end
                if cfg.visuals.name then
                    d.name.Visible = true; d.name.Text = plr.Name
                    d.name.Color = Color3.fromRGB(255, 255, 255); d.name.Size = 13
                    d.name.Position = Vector2.new(screen.X, pos.Y - 16)
                else show(d.name, false) end
                if cfg.visuals.health then
                    local frac = math.clamp(h.Health / math.max(h.MaxHealth, 1), 0, 1)
                    d.bg.Visible = true; d.bg.Filled = true; d.bg.Color = Color3.new(0, 0, 0)
                    d.bg.Position = Vector2.new(pos.X - 6, pos.Y); d.bg.Size = Vector2.new(3, height)
                    d.hp.Visible = true; d.hp.Filled = true
                    d.hp.Color = Color3.fromRGB(90, 220, 120)
                    d.hp.Position = Vector2.new(pos.X - 6, pos.Y + height * (1 - frac))
                    d.hp.Size = Vector2.new(3, height * frac)
                else show(d.bg, false); show(d.hp, false) end
                if cfg.visuals.distance then
                    d.dist.Visible = true
                    d.dist.Text = string.format("%d studs", math.floor(dist))
                    d.dist.Color = Color3.fromRGB(190, 190, 200); d.dist.Size = 11
                    d.dist.Position = Vector2.new(screen.X, pos.Y + height + 2)
                else show(d.dist, false) end
                if cfg.visuals.tracer then
                    d.line.Visible = true; d.line.Color = ACCENT; d.line.Thickness = 1
                    d.line.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
                    d.line.To = Vector2.new(screen.X, screen.Y)
                else show(d.line, false) end
            elseif d then
                for _, o in pairs(d) do show(o, false) end
            end
        end
    end
end

local function drawBeds()
    for part, d in pairs(bedCache) do
        if not part.Parent or not cfg.visuals.bed then
            for _, o in pairs(d) do show(o, false) end
        else
            local screen, on = Camera:WorldToViewportPoint(part.Position)
            local dist = (Camera.CFrame.Position - part.Position).Magnitude
            if on and screen.Z > 0 and dist < 260 then
                local h = math.clamp(2200 / math.max(dist, 1), 10, 48)
                d.box.Visible = true; d.box.Color = part.Color
                d.box.Thickness = 1
                d.box.Size = Vector2.new(h, h * 0.55)
                d.box.Position = Vector2.new(screen.X - h / 2, screen.Y - h * 0.27)
                d.text.Visible = dist < 150
                d.text.Text = "BED"
                d.text.Color = part.Color; d.text.Size = 9
                d.text.Position = Vector2.new(screen.X, d.box.Position.Y - 12)
            else
                show(d.box, false); show(d.text, false)
            end
        end
    end
end

local function isCharacterPart(part)
    local model = part:FindFirstAncestorOfClass("Model")
    while model do
        if Players:GetPlayerFromCharacter(model) or model:FindFirstChildOfClass("Humanoid") then return true end
        model = model:FindFirstAncestorOfClass("Model")
    end
    return false
end

local function refreshBeds()
    local seen = {}
    for _, d in ipairs(workspace:GetDescendants()) do
        local n = d.Name:lower()
        if d:IsA("BasePart") and not isCharacterPart(d) and not d:FindFirstAncestorOfClass("Tool")
           and (n == "bed" or n == "bedblock" or n:match("^bed%d+$") or n:find("bed_")) then
            seen[d] = true
            if not bedCache[d] then
                local box = drawing("Square"); local text = drawing("Text")
                if box and text then
                    text.Center = true; text.Outline = true; text.OutlineColor = Color3.new(0, 0, 0)
                    bedCache[d] = { box = box, text = text }
                end
            end
        end
    end
    for part, d in pairs(bedCache) do
        if not seen[part] then
            for _, o in pairs(d) do pcall(function() o:Remove() end) end
            bedCache[part] = nil
        end
    end
end

local lastBedRefresh = 0
local lastAlarm = 0
local function refreshBedsLoop()
    if os.clock() - lastBedRefresh > 2 then
        lastBedRefresh = os.clock()
        pcall(refreshBeds)
    end
end

local function bestTarget()
    local mouse = UIS:GetMouseLocation()
    local best, bestD = nil, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and (not cfg.aim.selectedOnly or cfg.selected == p) then
            local c, h, head, root, dist, screen = visibleTarget(p)
            if c then
                local d = (Vector2.new(screen.X, screen.Y) - mouse).Magnitude
                if d <= cfg.aim.fov and d < bestD then best, bestD = p, d end
            end
        end
    end
    return best
end

local function aimAt(p)
    local c, h, head, root = character(p)
    if not c then return end
    local goal = CFrame.lookAt(Camera.CFrame.Position, head.Position)
    Camera.CFrame = Camera.CFrame:Lerp(goal, math.clamp(cfg.aim.smooth, 0.02, 1))
end

RunService:BindToRenderStep("RPBRCv1_Aim", Enum.RenderPriority.Camera.Value + 1, function()
    if main.Visible or not cfg.aim.enabled then return end
    local held = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    if cfg.aim.always or held then
        local p = bestTarget()
        if p then pcall(aimAt, p) end
    end
end)

local lastClick = 0
local function trigger()
    local p = bestTarget()
    if not p then return end
    local c, h, head = character(p)
    if not c then return end
    local s = Camera:WorldToViewportPoint(head.Position)
    local d = (Vector2.new(s.X, s.Y) - Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)).Magnitude
    if s.Z > 0 and d <= cfg.combat.triggerFov and os.clock() - lastClick > 0.08 then
        lastClick = os.clock()
        pcall(click)
    end
end

local flyBV, flyBG, flyConn
local function stopFly()
    if flyConn then flyConn:Disconnect(); flyConn = nil end
    if flyBV then pcall(function() flyBV:Destroy() end); flyBV = nil end
    if flyBG then pcall(function() flyBG:Destroy() end); flyBG = nil end
    local c = LocalPlayer.Character; local h = c and c:FindFirstChildOfClass("Humanoid")
    if h then h.PlatformStand = false end
end
local function startFly()
    local c = LocalPlayer.Character; local h = c and c:FindFirstChildOfClass("Humanoid")
    local root = c and c:FindFirstChild("HumanoidRootPart")
    if not h or not root then return end
    h.PlatformStand = true
    flyBV = Instance.new("BodyVelocity"); flyBV.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    flyBV.Velocity = Vector3.zero; flyBV.Parent = root
    flyBG = Instance.new("BodyGyro"); flyBG.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
    flyBG.P = 1500; flyBG.Parent = root
    flyConn = RunService.RenderStepped:Connect(function()
        local dir = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then dir = dir + Camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then dir = dir - Camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then dir = dir - Camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then dir = dir + Camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0, 1, 0) end
        if flyBV then flyBV.Velocity = dir.Magnitude > 0 and dir.Unit * cfg.misc.flySpeed or Vector3.zero end
        if flyBG then flyBG.CFrame = Camera.CFrame end
    end)
end

local function toolScore(tool)
    local n = tool.Name:lower()
    local score = tonumber(tool:GetAttribute("Damage")) or 0
    if n:find("sword") then score = score + 50
    elseif n:find("axe") then score = score + 40
    elseif n:find("pickaxe") then score = score + 30
    elseif n:find("bow") then score = score + 10 end
    if n:find("wood") then score = score + 1 end
    if n:find("stone") then score = score + 2 end
    if n:find("iron") then score = score + 3 end
    if n:find("diamond") then score = score + 4 end
    if n:find("emerald") then score = score + 5 end
    return score
end
local function bestTool()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not hum then return nil end
    local best, bestScore = nil, -math.huge
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") then
            local score = toolScore(t)
            if score > bestScore then best, bestScore = t, score end
        end
    end
    local pack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if pack then
        for _, t in ipairs(pack:GetChildren()) do
            if t:IsA("Tool") then
                local score = toolScore(t)
                if score > bestScore then best, bestScore = t, score end
            end
        end
    end
    if best and best.Parent ~= char then pcall(function() hum:EquipTool(best) end) end
    return best
end

local function nearPlayer(range, teamCheck)
    local my = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not my then return nil end
    local best, bd = nil, range
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            local c, h, head, root = character(p)
            if c and (not teamCheck or not LocalPlayer.Team or p.Team ~= LocalPlayer.Team) then
                local d = (root.Position - my.Position).Magnitude
                if d < bd then best, bd = { p = p, head = head, root = root }, d end
            end
        end
    end
    return best, bd
end

local function face(pos)
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if root then
        pcall(function()
            root.CFrame = CFrame.lookAt(root.Position, Vector3.new(pos.X, root.Position.Y, pos.Z))
        end)
    end
end

local function useWeapon()
    local tool = bestTool()
    if tool then
        pcall(function() tool:Activate() end)
    else
        pcall(click)
    end
end

local oldWalk = 16
local function applyMovement()
    local c = LocalPlayer.Character; local h = c and c:FindFirstChildOfClass("Humanoid")
    if not h then return end
    if cfg.misc.fly then startFly() else stopFly() end
    if not cfg.misc.fly then h.WalkSpeed = cfg.misc.speed end
    h.UseJumpPower = true
    h.JumpPower = cfg.misc.jump
end
LocalPlayer.CharacterAdded:Connect(function()
    task.wait(1)
    oldWalk = 16
    applyMovement()
end)


-- extra client features
local hitboxSizes = {}
local function restoreHitboxes()
    for part, size in pairs(hitboxSizes) do
        pcall(function() part.Size = size end)
    end
    table.clear(hitboxSizes)
end
local function applyHitboxes()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local c = plr.Character
            if c then
                for _, part in ipairs(c:GetDescendants()) do
                    if part:IsA("BasePart") and not hitboxSizes[part] then
                        hitboxSizes[part] = part.Size
                        pcall(function() part.Size = part.Size * 1.5 end)
                    end
                end
            end
        end
    end
end

local oldQuality, oldShadows
local shaderEffect
local function applyFPS(on)
    pcall(function()
        if on and not oldQuality then
            oldQuality = settings().Rendering.QualityLevel
            oldShadows = Lighting.GlobalShadows
            settings().Rendering.QualityLevel = 1
            Lighting.GlobalShadows = false
        elseif not on and oldQuality then
            settings().Rendering.QualityLevel = oldQuality
            Lighting.GlobalShadows = oldShadows
            oldQuality, oldShadows = nil, nil
        end
    end)
end
local function applyShaders(on)
    if on and not shaderEffect then
        shaderEffect = Instance.new("ColorCorrectionEffect")
        shaderEffect.Name = "RPBRCv1_Shaders"
        shaderEffect.Saturation = 0.25
        shaderEffect.Contrast = 0.12
        shaderEffect.Brightness = 0.02
        shaderEffect.Parent = Lighting
    elseif not on and shaderEffect then
        pcall(function() shaderEffect:Destroy() end)
        shaderEffect = nil
    end
end

local freecamConnection
local freecamOldType, freecamOldSubject
local function stopFreecam()
    if freecamConnection then freecamConnection:Disconnect(); freecamConnection = nil end
    if freecamOldType then pcall(function() Camera.CameraType = freecamOldType end) end
    if freecamOldSubject then pcall(function() Camera.CameraSubject = freecamOldSubject end) end
    freecamOldType, freecamOldSubject = nil, nil
end
local function startFreecam()
    if freecamConnection then return end
    freecamOldType, freecamOldSubject = Camera.CameraType, Camera.CameraSubject
    Camera.CameraType = Enum.CameraType.Scriptable
    freecamConnection = RunService.RenderStepped:Connect(function(dt)
        local dir = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then dir = dir + Camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then dir = dir - Camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then dir = dir - Camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then dir = dir + Camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0, 1, 0) end
        if dir.Magnitude > 0 then
            Camera.CFrame = Camera.CFrame + dir.Unit * 55 * math.min(dt, 0.1)
        end
    end)
end

-- movement / nofall / keep sprint
RunService.Heartbeat:Connect(function()
    local c = LocalPlayer.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    local root = c and c:FindFirstChild("HumanoidRootPart")
    if not h then return end
    if cfg.combat.highJump then
        h.UseJumpPower = true
        h.JumpPower = 100
    elseif not cfg.combat.highJump and h.JumpPower > 60 then
        h.JumpPower = cfg.misc.jump
    end
    if cfg.misc.fly then return end
    if cfg.combat.noSlow then
        h.WalkSpeed = 32
    elseif cfg.combat.sprint and h.MoveDirection.Magnitude > 0.1 then
        h.WalkSpeed = math.max(cfg.misc.speed, 24)
    else
        h.WalkSpeed = cfg.misc.speed
    end
    if cfg.combat.noFall and root and h:GetState() == Enum.HumanoidStateType.Freefall and root.Velocity.Y < -5 then
        root.Velocity = Vector3.new(root.Velocity.X, 0, root.Velocity.Z)
    end
end)

task.spawn(function()
    while genv.RPBRC_LOADED do
        task.wait(1)
        if cfg.combat.hitboxes then pcall(applyHitboxes) else pcall(restoreHitboxes) end
    end
end)

UIS.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 and cfg.combat.keepSprint then
        local c = LocalPlayer.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if h then
            h.WalkSpeed = 32
            task.delay(0.5, function()
                if h and h.Parent and not cfg.misc.fly then h.WalkSpeed = cfg.misc.speed end
            end)
        end
    end
end)

-- nuker (client-side destroy only)
task.spawn(function()
    while genv.RPBRC_LOADED do
        task.wait(0.4)
        if cfg.misc.nuker then
            local c = LocalPlayer.Character
            local root = c and c:FindFirstChild("HumanoidRootPart")
            if root then
                for _, part in ipairs(workspace:GetDescendants()) do
                    if part:IsA("BasePart") and not part:IsDescendantOf(c) then
                        if (part.Position - root.Position).Magnitude <= cfg.misc.nukeRadius then
                            pcall(function() part:Destroy() end)
                        end
                    end
                end
            end
        end
    end
end)

-- armor switch / auto consume
task.spawn(function()
    while genv.RPBRC_LOADED do
        task.wait(1)
        local c = LocalPlayer.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local pack = LocalPlayer:FindFirstChildOfClass("Backpack")
        if h and pack then
            if cfg.misc.armorSwitch then
                for _, t in ipairs(pack:GetChildren()) do
                    if t:IsA("Tool") and t.Name:lower():find("armor") or t.Name:lower():find("helmet") or t.Name:lower():find("chestplate") or t.Name:lower():find("boots") then
                        pcall(function() h:EquipTool(t) end)
                        break
                    end
                end
            end
            if cfg.misc.autoConsume and h.Health < h.MaxHealth * 0.55 then
                for _, t in ipairs(pack:GetChildren()) do
                    if t:IsA("Tool") then
                        local n = t.Name:lower()
                        if n:find("food") or n:find("potion") or n:find("pearl") or n:find("apple") then
                            pcall(function() h:EquipTool(t); t:Activate() end)
                            break
                        end
                    end
                end
            end
        end
    end
end)

-- projectile aimbot (local projectile steering)
task.spawn(function()
    while genv.RPBRC_LOADED do
        task.wait(0.08)
        if cfg.combat.projectile then
            local target = nearPlayer(300, cfg.visuals.team)
            if target then
                for _, part in ipairs(workspace:GetDescendants()) do
                    if part:IsA("BasePart") and not part:IsDescendantOf(LocalPlayer.Character) then
                        local n = part.Name:lower()
                        if n:find("projectile") or n:find("fireball") or n:find("arrow") or n:find("snowball") then
                            pcall(function()
                                part.CFrame = CFrame.lookAt(part.Position, target.head.Position)
                                part.AssemblyLinearVelocity = (target.head.Position - part.Position).Unit * 180
                            end)
                        end
                    end
                end
            end
        end
    end
end)

-- auto clicker
task.spawn(function()
    while genv.RPBRC_LOADED do
        task.wait(1 / math.max(cfg.combat.cps, 1))
        if cfg.combat.autoclicker and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
            pcall(click)
        end
    end
end)

-- anti-afk
task.spawn(function()
    while genv.RPBRC_LOADED do
        task.wait(45)
        if cfg.misc.antiafk then
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new())
            end)
        end
    end
end)

-- killaura
task.spawn(function()
    while genv.RPBRC_LOADED do
        task.wait(1 / math.max(cfg.combat.killAPS, 1))
        if cfg.combat.killaura then
            local t = nearPlayer(cfg.combat.killRange, cfg.visuals.team)
            if t then
                face(t.head.Position)
                useWeapon()
            end
        end
    end
end)

-- bed nuker
task.spawn(function()
    while genv.RPBRC_LOADED do
        task.wait(0.25)
        if cfg.combat.bedNuker then
            local my = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if my then
                local best, bd = nil, cfg.combat.bedRange
                for part in pairs(bedCache) do
                    if part.Parent then
                        local d = (part.Position - my.Position).Magnitude
                        if d < bd then best, bd = part, d end
                    end
                end
                if best then face(best.Position); useWeapon() end
            end
        end
    end
end)

-- auto tool
task.spawn(function()
    while genv.RPBRC_LOADED do
        task.wait(0.6)
        if cfg.misc.autoTool then pcall(bestTool) end
    end
end)

-- anti knockback (idle stabiliser; server still owns real knockback)
RunService.Heartbeat:Connect(function()
    if cfg.misc.antiKB then
        local c = LocalPlayer.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local root = c and c:FindFirstChild("HumanoidRootPart")
        if h and root and h.MoveDirection.Magnitude < 0.1 then
            root.Velocity = Vector3.new(root.Velocity.X * 0.2, root.Velocity.Y, root.Velocity.Z * 0.2)
        end
    end
end)

UIS.JumpRequest:Connect(function()
    if cfg.misc.infJump then
        local c = LocalPlayer.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if h then pcall(function() h:ChangeState(Enum.HumanoidStateType.Jumping) end) end
    end
end)

local fbOld = nil
local function applyFullbright(on)
    if on and not fbOld then
        fbOld = { Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime,
                  GlobalShadows = Lighting.GlobalShadows, FogEnd = Lighting.FogEnd,
                  Ambient = Lighting.Ambient }
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 1e6
        Lighting.Ambient = Color3.fromRGB(180, 180, 180)
    elseif not on and fbOld then
        Lighting.Brightness = fbOld.Brightness
        Lighting.ClockTime = fbOld.ClockTime
        Lighting.GlobalShadows = fbOld.GlobalShadows
        Lighting.FogEnd = fbOld.FogEnd
        Lighting.Ambient = fbOld.Ambient
        fbOld = nil
    end
end

-- bed alarm
task.spawn(function()
    while genv.RPBRC_LOADED do
        task.wait(1)
        if alarm and os.clock() - lastAlarm > 5 then
            local best, bd = nil, math.huge
            local my = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if my then
                for part in pairs(bedCache) do
                    if part.Parent then
                        local d = (part.Position - my.Position).Magnitude
                        if d < bd then best, bd = part, d end
                    end
                end
            end
            if best and bd < 40 then
                lastAlarm = os.clock()
                pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", {
                    Title = "RPBRCv1", Text = string.format("Bed nearby: %d studs", math.floor(bd)), Duration = 3,
                }) end)
            end
        end
    end
end)

-- main loop
connection = RunService.RenderStepped:Connect(function()
    if not gui.Parent then return end
    if cfg.misc.fly and not flyConn then pcall(startFly)
    elseif not cfg.misc.fly and flyConn then stopFly() end
    pcall(applyFullbright, cfg.misc.fullbright)
    pcall(applyFPS, cfg.visuals.fps)
    pcall(applyShaders, cfg.visuals.shaders)
    if cfg.misc.freecam and not freecamConnection then pcall(startFreecam)
    elseif not cfg.misc.freecam and freecamConnection then stopFreecam() end
    pcall(refreshBedsLoop)
    if cfg.visuals.esp then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and not espCache[p] then
                local box = drawing("Square"); local name = drawing("Text")
                local bg = drawing("Square"); local hp = drawing("Square")
                local dist = drawing("Text"); local line = drawing("Line")
                if box and name and bg and hp and dist and line then
                    name.Center = true; name.Outline = true; name.OutlineColor = Color3.new(0, 0, 0)
                    dist.Center = true; dist.Outline = true; dist.OutlineColor = Color3.new(0, 0, 0)
                    espCache[p] = { box = box, name = name, bg = bg, hp = hp, dist = dist, line = line }
                end
            end
        end
        pcall(drawESP)
    else
        for _, d in pairs(espCache) do for _, o in pairs(d) do show(o, false) end end
    end
    pcall(drawBeds)
    pcall(fallbackESP)
    if cfg.visuals.hud then
        local p = cfg.selected or bestTarget()
        local c, h, head, root = p and character(p)
        if c and targetHud then
            local s, on = Camera:WorldToViewportPoint(head.Position)
            targetHud.Visible = on and s.Z > 0
            targetHud.Text = string.format("%s  %d HP", p.Name, math.floor(h.Health))
            targetHud.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y - 74)
            targetHud.Color = ACCENT
        elseif targetHud then targetHud.Visible = false end
    elseif targetHud then targetHud.Visible = false end
    if fovCircle then
        fovCircle.Visible = cfg.visuals.fov and not main.Visible
        fovCircle.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
        fovCircle.Radius = cfg.aim.fov
        fovCircle.Color = ACCENT
    end
    if cfg.combat.trigger then pcall(trigger) end
end)

-- keybind
local keyConn = UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightShift then main.Visible = not main.Visible end
end)

-- cleanup
local function unload()
    genv.RPBRC_LOADED = false
    cfg.misc.fly = false; cfg.combat.killaura = false; cfg.combat.bedNuker = false
    cfg.misc.autoTool = false; cfg.misc.infJump = false; cfg.misc.antiKB = false
    cfg.misc.autoclicker = false; cfg.combat.autoclicker = false; cfg.combat.trigger = false
    pcall(function() RunService:UnbindFromRenderStep("RPBRCv1_Aim") end)
    if connection then connection:Disconnect() end
    if keyConn then keyConn:Disconnect() end
    stopFly()
    pcall(applyFullbright, false)
    pcall(applyFPS, false)
    pcall(applyShaders, false)
    stopFreecam()
    pcall(restoreHitboxes)
    for _, d in pairs(espCache) do for _, o in pairs(d) do pcall(function() o:Remove() end) end end
    for _, d in pairs(bedCache) do for _, o in pairs(d) do pcall(function() o:Remove() end) end end
    for _, d in pairs(fallbackCache) do pcall(function() d.hl:Destroy(); d.bb:Destroy() end) end
    if targetHud then pcall(function() targetHud:Remove() end) end
    if fovCircle then pcall(function() fovCircle:Remove() end) end
    local c = LocalPlayer.Character; local h = c and c:FindFirstChildOfClass("Humanoid")
    if h then h.WalkSpeed = oldWalk; h.PlatformStand = false end
    pcall(function() gui:Destroy() end)
end
genv.RPBRC_UNLOAD = unload

pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", {
    Title = "RPBRCv1", Text = "Loaded · RightShift to toggle", Duration = 3,
}) end)
