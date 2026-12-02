--!nocheck
--[[
    RPBRCv1 — universal executor menu
    Interface : Rayfield (custom monochrome theme)
    Style     : black / white, no neon, no icon clutter

    Features
      Visuals   ESP (box/name/health/distance/tracer/chams), bed ESP, bed alarm,
                target HUD, FOV ring, watermark, fullbright, FPS boost, grading
      Combat    aim assist (part select, smoothing, visibility), triggerbot,
                auto clicker, killaura
      Movement  speed, jump, fly, infinite jump, no fall, noclip, anti-knockback
      Utility   anti-AFK, auto tool, freecam, hitbox expander, nuker, bed nuker,
                HWID view/spoof, GUI detector, clean unload
      Players   live list, select, spectate

    This is a loadstring script. It needs an executor — it is not the external app.
]]

local genv = (getgenv and getgenv()) or _G
if genv.RPBRC_UNLOAD then pcall(genv.RPBRC_UNLOAD) end
genv.RPBRC_LOADED = true
genv.RPBRC_VERSION = "2.0.0"

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local Lighting   = game:GetService("Lighting")
local Stats      = game:GetService("Stats")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    LocalPlayer = Players.LocalPlayer
end
local Camera = workspace.CurrentCamera
while not Camera do
    task.wait(0.1)
    Camera = workspace.CurrentCamera
end

local mouse1click   = mouse1click or (syn and syn.mouse1click)
local mouse1press   = mouse1press or (syn and syn.mouse1press)
local mouse1release = mouse1release or (syn and syn.mouse1release)

local function click()
    if mouse1click then return pcall(mouse1click) end
    if mouse1press and mouse1release then
        pcall(mouse1press)
        task.wait(0.03)
        return pcall(mouse1release)
    end
    return pcall(function() VirtualUser:ClickButton1(Vector2.new()) end)
end

-- ---------------------------------------------------------------------------
-- config
-- ---------------------------------------------------------------------------

local C = {
    visual = {
        esp = true, box = true, name = true, health = true, distance = true,
        tracer = false, chams = false, team = true, maxDist = 1500,
        bed = true, bedDist = 320, alarm = false,
        hud = true, fovRing = false, watermark = true,
        fullbright = false, fpsBoost = false, grade = false,
    },
    combat = {
        aim = true, aimFov = 130, aimSmooth = 0.28, aimPart = "Head",
        aimTeam = true, aimVisible = false, aimAlways = false,
        trigger = false, triggerFov = 24, triggerDelay = 0.06,
        clicker = false, cps = 12,
        killaura = false, killRange = 18, killAps = 8,
    },
    move = {
        speed = 16, jump = 50, fly = false, flySpeed = 55,
        infJump = false, noFall = false, noclip = false,
        antiKb = false, sprint = false,
    },
    util = {
        antiAfk = false, autoTool = false, freecam = false,
        hitbox = false, nuker = false, nukeRadius = 18,
        bedNuke = false, bedNukeRange = 24,
    },
    selected = nil,
    aimHeld = false,
}

-- ---------------------------------------------------------------------------
-- notifications
-- ---------------------------------------------------------------------------

local Rayfield

local function notify(text, duration)
    if Rayfield then
        pcall(function()
            Rayfield:Notify({ Title = "RPBRCv1", Content = tostring(text), Duration = duration or 4 })
        end)
        return
    end
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "RPBRCv1", Text = tostring(text), Duration = duration or 4,
        })
    end)
end

-- ---------------------------------------------------------------------------
-- interface
-- ---------------------------------------------------------------------------

local RAYFIELD_URL = "https://sirius.menu/rayfield"

local okRay, rayResult = pcall(function()
    return loadstring(game:HttpGet(RAYFIELD_URL))()
end)

if not okRay or not rayResult then
    notify("Interface failed to load — check your executor", 8)
    genv.RPBRC_LOADED = false
    error("RPBRCv1: could not load Rayfield (" .. tostring(rayResult) .. ")", 0)
end

Rayfield = rayResult

-- monochrome: white accents, near-black surfaces, no saturated colour anywhere
local MONO = {
    TextColor = Color3.fromRGB(238, 238, 238),

    Background = Color3.fromRGB(10, 10, 11),
    Topbar     = Color3.fromRGB(16, 16, 17),
    Shadow     = Color3.fromRGB(0, 0, 0),

    NotificationBackground        = Color3.fromRGB(14, 14, 15),
    NotificationActionsBackground = Color3.fromRGB(236, 236, 236),

    TabBackground         = Color3.fromRGB(18, 18, 19),
    TabStroke             = Color3.fromRGB(40, 40, 42),
    TabBackgroundSelected = Color3.fromRGB(236, 236, 236),
    TabTextColor          = Color3.fromRGB(165, 165, 170),
    SelectedTabTextColor  = Color3.fromRGB(10, 10, 11),

    ElementBackground      = Color3.fromRGB(18, 18, 19),
    ElementBackgroundHover = Color3.fromRGB(26, 26, 28),
    SecondaryElementBackground = Color3.fromRGB(14, 14, 15),
    ElementStroke          = Color3.fromRGB(38, 38, 40),
    SecondaryElementStroke = Color3.fromRGB(30, 30, 32),

    SliderBackground = Color3.fromRGB(42, 42, 45),
    SliderProgress   = Color3.fromRGB(236, 236, 236),
    SliderStroke     = Color3.fromRGB(255, 255, 255),

    ToggleBackground          = Color3.fromRGB(28, 28, 30),
    ToggleEnabled             = Color3.fromRGB(236, 236, 236),
    ToggleDisabled            = Color3.fromRGB(72, 72, 76),
    ToggleEnabledStroke       = Color3.fromRGB(255, 255, 255),
    ToggleDisabledStroke      = Color3.fromRGB(92, 92, 96),
    ToggleEnabledOuterStroke  = Color3.fromRGB(128, 128, 132),
    ToggleDisabledOuterStroke = Color3.fromRGB(60, 60, 64),

    DropdownSelected   = Color3.fromRGB(30, 30, 32),
    DropdownUnselected = Color3.fromRGB(16, 16, 17),

    InputBackground = Color3.fromRGB(14, 14, 15),
    InputStroke     = Color3.fromRGB(42, 42, 45),
    PlaceholderColor = Color3.fromRGB(148, 148, 152),
}

local Window = Rayfield:CreateWindow({
    Name = "RPBRCv1",
    LoadingTitle = "RPBRCv1",
    LoadingSubtitle = "universal",
    Theme = MONO,
    DisableRayfieldPrompts = true,
    DisableBuildWarnings = true,
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "RPBRCv1",
        FileName = "interface",
    },
    KeySystem = false,
})

local ACCENT = Color3.fromRGB(236, 236, 236)
local DIM    = Color3.fromRGB(150, 150, 155)

-- ---------------------------------------------------------------------------
-- tabs
-- ---------------------------------------------------------------------------

local tabVisual  = Window:CreateTab("Visuals", nil)
local tabCombat  = Window:CreateTab("Combat", nil)
local tabMove    = Window:CreateTab("Movement", nil)
local tabUtil    = Window:CreateTab("Utility", nil)
local tabPlayers = Window:CreateTab("Players", nil)
local tabConfig  = Window:CreateTab("Settings", nil)

-- ---------------------------------------------------------------------------
-- drawing helpers
-- ---------------------------------------------------------------------------

local DrawingLib = Drawing
if not DrawingLib then
    notify("Drawing API unavailable — using Highlight fallback", 6)
end

local function newDrawing(kind)
    if not DrawingLib then return nil end
    local ok, obj = pcall(function() return DrawingLib.new(kind) end)
    if ok then return obj end
    return nil
end

local function show(obj, visible)
    if obj then obj.Visible = visible end
end

local function removeDrawing(obj)
    if not obj then return end
    pcall(function() obj:Remove() end)
end

-- ---------------------------------------------------------------------------
-- target helpers
-- ---------------------------------------------------------------------------

local function characterOf(plr)
    if not plr then return nil end
    local char = plr.Character
    if not char then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local head = char:FindFirstChild("Head")
    local root = char:FindFirstChild("HumanoidRootPart")
    if hum and head and root and hum.Health > 0 then
        return char, hum, head, root
    end
    return nil
end

local function myRoot()
    local char = LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function myHumanoid()
    local char = LocalPlayer.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function isTeammate(plr, enabled)
    if not enabled then return false end
    if LocalPlayer.Team == nil or plr.Team == nil then return false end
    return plr.Team == LocalPlayer.Team
end

local function aimPoint(char, hum, head, root)
    if C.combat.aimPart == "Torso" then
        local torso = char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or root
        return torso and torso.Position or head.Position
    elseif C.combat.aimPart == "Root" then
        return root.Position
    end
    return head.Position
end

local function rayParams()
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local ignore = {}
    if LocalPlayer.Character then table.insert(ignore, LocalPlayer.Character) end
    params.FilterDescendantsInstances = ignore
    return params
end

local function canSee(part)
    if not C.combat.aimVisible or not part then return true end
    local origin = Camera.CFrame.Position
    local ok, result = pcall(function()
        return workspace:Raycast(origin, part.Position - origin, rayParams())
    end)
    if not ok then return true end
    return result == nil
end

local function targetInfo(plr)
    if plr == LocalPlayer then return nil end
    local char, hum, head, root = characterOf(plr)
    if not char then return nil end

    local mine = myRoot()
    local dist = mine and (mine.Position - root.Position).Magnitude or 0
    if dist > C.visual.maxDist then return nil end

    local screen, onScreen = Camera:WorldToViewportPoint(head.Position)
    if not onScreen or screen.Z <= 0 then return nil end

    return {
        char = char, hum = hum, head = head, root = root,
        dist = dist, screen = screen,
    }
end

-- ---------------------------------------------------------------------------
-- ESP
-- ---------------------------------------------------------------------------

local espCache   = {}
local fallbackCache = {}

local function destroyESP(plr)
    local d = espCache[plr]
    if d then
        for _, obj in pairs(d) do removeDrawing(obj) end
        espCache[plr] = nil
    end
    local f = fallbackCache[plr]
    if f then
        pcall(function() f.highlight:Destroy() end)
        pcall(function() f.billboard:Destroy() end)
        fallbackCache[plr] = nil
    end
end

local function ensureESP(plr)
    if espCache[plr] or not DrawingLib then return espCache[plr] end
    local box   = newDrawing("Square")
    local name  = newDrawing("Text")
    local hpBg  = newDrawing("Square")
    local hp    = newDrawing("Square")
    local dist  = newDrawing("Text")
    local tracer = newDrawing("Line")
    if not (box and name and hpBg and hp and dist and tracer) then
        removeDrawing(box); removeDrawing(name); removeDrawing(hpBg)
        removeDrawing(hp); removeDrawing(dist); removeDrawing(tracer)
        return nil
    end
    name.Center = true;  name.Outline = true;  name.OutlineColor = Color3.new(0, 0, 0)
    dist.Center = true;  dist.Outline = true;  dist.OutlineColor = Color3.new(0, 0, 0)
    hpBg.Filled = true;  hpBg.Color = Color3.fromRGB(18, 18, 18)
    hp.Filled = true;    hp.Color = Color3.fromRGB(236, 236, 236)
    box.Thickness = 1;   box.Color = ACCENT
    tracer.Thickness = 1; tracer.Color = DIM

    espCache[plr] = { box = box, name = name, hpBg = hpBg, hp = hp, dist = dist, tracer = tracer }
    return espCache[plr]
end

local function ensureFallback(plr, char, hum, head)
    local f = fallbackCache[plr]
    if f and f.highlight.Parent and f.billboard.Parent then return f end
    destroyESP(plr)

    local highlight = Instance.new("Highlight")
    highlight.Name = "RPBRCv1_HL"
    highlight.FillColor = Color3.fromRGB(236, 236, 236)
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.FillTransparency = 0.82
    highlight.OutlineTransparency = 0.25
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Adornee = char
    highlight.Parent = char

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "RPBRCv1_BB"
    billboard.Size = UDim2.fromOffset(170, 34)
    billboard.StudsOffset = Vector3.new(0, 2.6, 0)
    billboard.AlwaysOnTop = true
    billboard.Adornee = head
    billboard.Parent = head

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextStrokeTransparency = 0
    label.TextStrokeColor3 = Color3.new(0, 0, 0)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.Text = plr.Name
    label.Parent = billboard

    f = { highlight = highlight, billboard = billboard, label = label }
    fallbackCache[plr] = f
    return f
end

local function renderESP()
    for plr, d in pairs(espCache) do
        if not plr.Parent then
            destroyESP(plr)
        else
            local info = C.visual.esp and not isTeammate(plr, C.visual.team) and targetInfo(plr)
            if not info then
                for _, obj in pairs(d) do show(obj, false) end
            else
                local height = math.clamp(4200 / math.max(info.dist, 1), 26, 340)
                local width  = height * 0.48
                local x, y   = info.screen.X, info.screen.Y
                local left   = x - width / 2
                local top    = y - height / 2

                show(d.box, C.visual.box)
                if C.visual.box then
                    d.box.Position = Vector2.new(left, top)
                    d.box.Size = Vector2.new(width, height)
                    d.box.Color = ACCENT
                end

                show(d.name, C.visual.name)
                if C.visual.name then
                    d.name.Text = plr.Name
                    d.name.Size = 13
                    d.name.Position = Vector2.new(x, top - 15)
                    d.name.Color = Color3.fromRGB(255, 255, 255)
                end

                show(d.hpBg, C.visual.health)
                show(d.hp, C.visual.health)
                if C.visual.health then
                    local frac = math.clamp(info.hum.Health / math.max(info.hum.MaxHealth, 1), 0, 1)
                    d.hpBg.Position = Vector2.new(left - 6, top)
                    d.hpBg.Size = Vector2.new(3, height)
                    d.hp.Position = Vector2.new(left - 6, top + height * (1 - frac))
                    d.hp.Size = Vector2.new(3, height * frac)
                end

                show(d.dist, C.visual.distance)
                if C.visual.distance then
                    d.dist.Text = string.format("%d studs", math.floor(info.dist))
                    d.dist.Size = 11
                    d.dist.Position = Vector2.new(x, top + height + 3)
                    d.dist.Color = DIM
                end

                show(d.tracer, C.visual.tracer)
                if C.visual.tracer then
                    d.tracer.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
                    d.tracer.To = Vector2.new(x, y)
                    d.tracer.Color = DIM
                end
            end
        end
    end
end

local function renderFallback()
    for plr, f in pairs(fallbackCache) do
        if not plr.Parent then
            destroyESP(plr)
        else
            local char, hum, head = characterOf(plr)
            local active = char and C.visual.esp and not isTeammate(plr, C.visual.team)
            if active then
                local mine = myRoot()
                local root = char:FindFirstChild("HumanoidRootPart")
                local dist = (mine and root) and (mine.Position - root.Position).Magnitude or 0
                if dist > C.visual.maxDist then active = false end
            end
            if active then
                f.highlight.Adornee = char
                f.billboard.Adornee = head
                f.highlight.Enabled = C.visual.chams or C.visual.esp
                f.billboard.Enabled = C.visual.esp
                f.label.Text = string.format("%s  %d", plr.Name, math.floor(hum.Health))
            else
                f.highlight.Enabled = false
                f.billboard.Enabled = false
            end
        end
    end
end

-- ---------------------------------------------------------------------------
-- bed ESP
-- ---------------------------------------------------------------------------

local bedCache = {}
local lastBedScan = 0

local function isBedPart(part)
    local n = part.Name:lower()
    return n == "bed" or n == "bedblock" or n == "bed_block"
        or n:match("^bed%d+$") ~= nil or n:find("bed_", 1, true) ~= nil
end

local function isCharacterPart(part)
    local model = part:FindFirstAncestorOfClass("Model")
    while model do
        if Players:GetPlayerFromCharacter(model) or model:FindFirstChildOfClass("Humanoid") then
            return true
        end
        model = model:FindFirstAncestorOfClass("Model")
    end
    return false
end

local function scanBeds()
    local seen = {}
    for _, part in ipairs(workspace:GetDescendants()) do
        if part:IsA("BasePart") and isBedPart(part)
            and not isCharacterPart(part)
            and not part:FindFirstAncestorOfClass("Tool") then
            seen[part] = true
            if not bedCache[part] then
                local box = newDrawing("Square")
                local label = newDrawing("Text")
                if box and label then
                    box.Thickness = 1
                    label.Center = true
                    label.Outline = true
                    label.OutlineColor = Color3.new(0, 0, 0)
                    bedCache[part] = { box = box, label = label }
                else
                    removeDrawing(box)
                    removeDrawing(label)
                end
            end
        end
    end
    for part, d in pairs(bedCache) do
        if not seen[part] then
            removeDrawing(d.box)
            removeDrawing(d.label)
            bedCache[part] = nil
        end
    end
end

local function renderBeds()
    local mine = myRoot()
    for part, d in pairs(bedCache) do
        if not part.Parent or not C.visual.bed then
            show(d.box, false)
            show(d.label, false)
        else
            local dist = mine and (part.Position - mine.Position).Magnitude or 0
            local screen, on = Camera:WorldToViewportPoint(part.Position)
            if on and screen.Z > 0 and dist <= C.visual.bedDist then
                local size = math.clamp(2400 / math.max(dist, 1), 10, 54)
                d.box.Position = Vector2.new(screen.X - size / 2, screen.Y - size * 0.28)
                d.box.Size = Vector2.new(size, size * 0.56)
                d.box.Color = ACCENT
                show(d.box, true)
                show(d.label, dist < 160)
                d.label.Text = "BED"
                d.label.Size = 9
                d.label.Position = Vector2.new(screen.X, d.box.Position.Y - 12)
                d.label.Color = ACCENT
            else
                show(d.box, false)
                show(d.label, false)
            end
        end
    end
end

-- ---------------------------------------------------------------------------
-- on-screen extras: target HUD + FOV ring + watermark
-- ---------------------------------------------------------------------------

local hudTarget = newDrawing("Text")
if hudTarget then
    hudTarget.Size = 14
    hudTarget.Center = true
    hudTarget.Outline = true
    hudTarget.OutlineColor = Color3.new(0, 0, 0)
    hudTarget.Color = ACCENT
    hudTarget.Visible = false
end

local fovRing = newDrawing("Circle")
if fovRing then
    fovRing.Thickness = 1
    fovRing.Filled = false
    fovRing.Color = DIM
    fovRing.Visible = false
end

local function hudParent()
    local ok, coreGui = pcall(function() return game:GetService("CoreGui") end)
    local parent = ok and coreGui or nil
    pcall(function()
        if gethui then parent = gethui() end
    end)
    return parent or LocalPlayer:WaitForChild("PlayerGui")
end

local watermarkGui, watermarkLabel
if C.visual.watermark then
    pcall(function()
        watermarkGui = Instance.new("ScreenGui")
        watermarkGui.Name = "RPBRCv1_Watermark"
        watermarkGui.ResetOnSpawn = false
        watermarkGui.IgnoreGuiInset = true
        watermarkGui.DisplayOrder = 10000
        watermarkGui.Parent = hudParent()

        watermarkLabel = Instance.new("TextLabel")
        watermarkLabel.Size = UDim2.fromOffset(260, 18)
        watermarkLabel.Position = UDim2.fromOffset(16, 12)
        watermarkLabel.BackgroundTransparency = 1
        watermarkLabel.Font = Enum.Font.GothamMedium
        watermarkLabel.TextSize = 12
        watermarkLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        watermarkLabel.TextStrokeTransparency = 0.7
        watermarkLabel.TextXAlignment = Enum.TextXAlignment.Left
        watermarkLabel.Text = "RPBRCv1"
        watermarkLabel.Parent = watermarkGui
    end)
end

local function setWatermark(on)
    if not watermarkGui then return end
    watermarkGui.Enabled = on
end

-- ---------------------------------------------------------------------------
-- visual toggles that touch the world
-- ---------------------------------------------------------------------------

local savedLighting
local function applyFullbright(on)
    if on and not savedLighting then
        savedLighting = {
            Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime,
            GlobalShadows = Lighting.GlobalShadows, FogEnd = Lighting.FogEnd,
            Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient,
        }
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 1e6
        Lighting.Ambient = Color3.fromRGB(190, 190, 190)
        Lighting.OutdoorAmbient = Color3.fromRGB(190, 190, 190)
    elseif not on and savedLighting then
        for key, value in pairs(savedLighting) do Lighting[key] = value end
        savedLighting = nil
    end
end

local savedQuality, savedShadows
local function applyFPS(on)
    pcall(function()
        if on and not savedQuality then
            savedQuality = settings().Rendering.QualityLevel
            savedShadows = Lighting.GlobalShadows
            settings().Rendering.QualityLevel = 1
            Lighting.GlobalShadows = false
        elseif not on and savedQuality then
            settings().Rendering.QualityLevel = savedQuality
            Lighting.GlobalShadows = savedShadows
            savedQuality, savedShadows = nil, nil
        end
    end)
end

local gradeEffect
local function applyGrade(on)
    if on and not gradeEffect then
        gradeEffect = Instance.new("ColorCorrectionEffect")
        gradeEffect.Name = "RPBRCv1_Grade"
        gradeEffect.Saturation = -0.35
        gradeEffect.Contrast = 0.12
        gradeEffect.Brightness = 0.02
        gradeEffect.Parent = Lighting
    elseif not on and gradeEffect then
        pcall(function() gradeEffect:Destroy() end)
        gradeEffect = nil
    end
end

-- ---------------------------------------------------------------------------
-- combat
-- ---------------------------------------------------------------------------

local renderConnection
local lastClick = 0

local function bestTarget()
    local mouse = UIS:GetMouseLocation()
    local best, bestDist = nil, math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        local info = targetInfo(plr)
        if info and not isTeammate(plr, C.combat.aimTeam) then
            local off = (Vector2.new(info.screen.X, info.screen.Y) - mouse).Magnitude
            if off <= C.combat.aimFov and off < bestDist and canSee(info.head) then
                best, bestDist = { plr = plr, info = info }, off
            end
        end
    end
    return best
end

local function aimAt(entry)
    local point = aimPoint(entry.info.char, entry.info.hum, entry.info.head, entry.info.root)
    local goal = CFrame.lookAt(Camera.CFrame.Position, point)
    Camera.CFrame = Camera.CFrame:Lerp(goal, math.clamp(C.combat.aimSmooth, 0.02, 1))
end

local function nearestPlayer(range)
    local mine = myRoot()
    if not mine then return nil end
    local best, bestDist = nil, range
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and not isTeammate(plr, C.combat.aimTeam) then
            local char, hum, head, root = characterOf(plr)
            if char then
                local dist = (root.Position - mine.Position).Magnitude
                if dist < bestDist then
                    best, bestDist = { plr = plr, char = char, hum = hum, head = head, root = root }, dist
                end
            end
        end
    end
    return best, bestDist
end

local function facePosition(position)
    local root = myRoot()
    if not root then return end
    pcall(function()
        root.CFrame = CFrame.lookAt(root.Position, Vector3.new(position.X, root.Position.Y, position.Z))
    end)
end

local function toolScore(tool)
    local name = tool.Name:lower()
    local score = tonumber(tool:GetAttribute("Damage")) or 0
    if name:find("sword", 1, true) then score += 60
    elseif name:find("axe", 1, true) then score += 50
    elseif name:find("pickaxe", 1, true) then score += 40
    elseif name:find("bow", 1, true) then score += 12 end
    if name:find("emerald", 1, true) then score += 6
    elseif name:find("diamond", 1, true) then score += 5
    elseif name:find("iron", 1, true) then score += 4
    elseif name:find("stone", 1, true) then score += 3
    elseif name:find("wood", 1, true) then score += 2 end
    return score
end

local function bestTool()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not hum then return nil end
    local best, bestScore = nil, -math.huge
    local function consider(container)
        for _, tool in ipairs(container:GetChildren()) do
            if tool:IsA("Tool") then
                local score = toolScore(tool)
                if score > bestScore then best, bestScore = tool, score end
            end
        end
    end
    consider(char)
    local pack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if pack then consider(pack) end
    if best and best.Parent ~= char then
        pcall(function() hum:EquipTool(best) end)
    end
    return best
end

local function swing()
    local tool = bestTool()
    if tool then
        pcall(function() tool:Activate() end)
    else
        pcall(click)
    end
end

local function runTrigger()
    if not C.combat.trigger then return end
    local target = bestTarget()
    if not target then return end
    local screen = target.info.screen
    local centre = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    local off = (Vector2.new(screen.X, screen.Y) - centre).Magnitude
    if screen.Z > 0 and off <= C.combat.triggerFov and os.clock() - lastClick > C.combat.triggerDelay then
        lastClick = os.clock()
        click()
    end
end

-- ---------------------------------------------------------------------------
-- movement
-- ---------------------------------------------------------------------------

local flyVelocity, flyGyro, flyConnection

local function stopFly()
    if flyConnection then flyConnection:Disconnect(); flyConnection = nil end
    if flyVelocity then pcall(function() flyVelocity:Destroy() end); flyVelocity = nil end
    if flyGyro then pcall(function() flyGyro:Destroy() end); flyGyro = nil end
    local hum = myHumanoid()
    if hum then hum.PlatformStand = false end
end

local function startFly()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not hum or not root then return end

    hum.PlatformStand = true
    flyVelocity = Instance.new("BodyVelocity")
    flyVelocity.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    flyVelocity.Velocity = Vector3.zero
    flyVelocity.Parent = root

    flyGyro = Instance.new("BodyGyro")
    flyGyro.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
    flyGyro.P = 1800
    flyGyro.Parent = root

    flyConnection = RunService.RenderStepped:Connect(function()
        local direction = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then direction += Camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then direction -= Camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then direction -= Camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then direction += Camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then direction += Vector3.new(0, 1, 0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then direction -= Vector3.new(0, 1, 0) end
        if flyVelocity then
            flyVelocity.Velocity = direction.Magnitude > 0 and direction.Unit * C.move.flySpeed or Vector3.zero
        end
        if flyGyro then flyGyro.CFrame = Camera.CFrame end
    end)
end

local noclipConnection
local function applyNoclip(on)
    if on and not noclipConnection then
        noclipConnection = RunService.Stepped:Connect(function()
            local char = LocalPlayer.Character
            if not char then return end
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then part.CanCollide = false end
            end
        end)
    elseif not on and noclipConnection then
        noclipConnection:Disconnect()
        noclipConnection = nil
    end
end

local hitboxOriginal = {}
local function applyHitboxes()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local char = plr.Character
            if char then
                for _, part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") and not hitboxOriginal[part] then
                        hitboxOriginal[part] = part.Size
                        pcall(function() part.Size = part.Size * 1.6 end)
                    end
                end
            end
        end
    end
end

local function restoreHitboxes()
    for part, size in pairs(hitboxOriginal) do
        pcall(function() part.Size = size end)
    end
    hitboxOriginal = {}
end

local freecamConnection, savedCameraType, savedCameraSubject
local function stopFreecam()
    if freecamConnection then freecamConnection:Disconnect(); freecamConnection = nil end
    if savedCameraType then pcall(function() Camera.CameraType = savedCameraType end) end
    if savedCameraSubject then pcall(function() Camera.CameraSubject = savedCameraSubject end) end
    savedCameraType, savedCameraSubject = nil, nil
end

local function startFreecam()
    if freecamConnection then return end
    savedCameraType, savedCameraSubject = Camera.CameraType, Camera.CameraSubject
    Camera.CameraType = Enum.CameraType.Scriptable
    freecamConnection = RunService.RenderStepped:Connect(function(dt)
        local direction = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then direction += Camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then direction -= Camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then direction -= Camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then direction += Camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then direction += Vector3.new(0, 1, 0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then direction -= Vector3.new(0, 1, 0) end
        if direction.Magnitude > 0 then
            Camera.CFrame = Camera.CFrame + direction.Unit * 60 * math.min(dt, 0.1)
        end
    end)
end

-- ---------------------------------------------------------------------------
-- player list
-- ---------------------------------------------------------------------------

local playerOptions = {}
local playerDropdown

local function refreshPlayerList()
    playerOptions = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            table.insert(playerOptions, plr.Name)
        end
    end
    if #playerOptions == 0 then playerOptions = { "— empty —" } end
    if playerDropdown then
        pcall(function() playerDropdown:Refresh(playerOptions) end)
    end
end

-- ---------------------------------------------------------------------------
-- visuals tab
-- ---------------------------------------------------------------------------

tabVisual:CreateSection("Players")

tabVisual:CreateToggle({
    Name = "ESP",
    CurrentValue = C.visual.esp,
    Flag = "esp",
    Callback = function(value) C.visual.esp = value end,
})

tabVisual:CreateToggle({
    Name = "Box", CurrentValue = C.visual.box, Flag = "esp_box",
    Callback = function(value) C.visual.box = value end,
})

tabVisual:CreateToggle({
    Name = "Name", CurrentValue = C.visual.name, Flag = "esp_name",
    Callback = function(value) C.visual.name = value end,
})

tabVisual:CreateToggle({
    Name = "Health", CurrentValue = C.visual.health, Flag = "esp_health",
    Callback = function(value) C.visual.health = value end,
})

tabVisual:CreateToggle({
    Name = "Distance", CurrentValue = C.visual.distance, Flag = "esp_distance",
    Callback = function(value) C.visual.distance = value end,
})

tabVisual:CreateToggle({
    Name = "Tracer", CurrentValue = C.visual.tracer, Flag = "esp_tracer",
    Callback = function(value) C.visual.tracer = value end,
})

tabVisual:CreateToggle({
    Name = "Chams", CurrentValue = C.visual.chams, Flag = "esp_chams",
    Callback = function(value) C.visual.chams = value end,
})

tabVisual:CreateToggle({
    Name = "Team Check", CurrentValue = C.visual.team, Flag = "esp_team",
    Callback = function(value) C.visual.team = value end,
})

tabVisual:CreateSlider({
    Name = "Max Distance",
    Range = { 100, 5000 },
    Increment = 50,
    Suffix = " studs",
    CurrentValue = C.visual.maxDist,
    Flag = "esp_maxdist",
    Callback = function(value) C.visual.maxDist = value end,
})

tabVisual:CreateSection("World")

tabVisual:CreateToggle({
    Name = "Bed ESP", CurrentValue = C.visual.bed, Flag = "bed_esp",
    Callback = function(value)
        C.visual.bed = value
        if not value then
            for part, d in pairs(bedCache) do
                show(d.box, false); show(d.label, false)
            end
        end
    end,
})

tabVisual:CreateSlider({
    Name = "Bed Distance",
    Range = { 50, 800 },
    Increment = 10,
    Suffix = " studs",
    CurrentValue = C.visual.bedDist,
    Flag = "bed_dist",
    Callback = function(value) C.visual.bedDist = value end,
})

tabVisual:CreateToggle({
    Name = "Bed Alarm", CurrentValue = C.visual.alarm, Flag = "bed_alarm",
    Callback = function(value) C.visual.alarm = value end,
})

tabVisual:CreateSection("Screen")

tabVisual:CreateToggle({
    Name = "Target HUD", CurrentValue = C.visual.hud, Flag = "hud",
    Callback = function(value) C.visual.hud = value end,
})

tabVisual:CreateToggle({
    Name = "FOV Ring", CurrentValue = C.visual.fovRing, Flag = "fov_ring",
    Callback = function(value) C.visual.fovRing = value end,
})

tabVisual:CreateToggle({
    Name = "Watermark", CurrentValue = C.visual.watermark, Flag = "watermark",
    Callback = function(value)
        C.visual.watermark = value
        setWatermark(value)
    end,
})

tabVisual:CreateSection("Rendering")

tabVisual:CreateToggle({
    Name = "Fullbright", CurrentValue = C.visual.fullbright, Flag = "fullbright",
    Callback = function(value)
        C.visual.fullbright = value
        pcall(applyFullbright, value)
    end,
})

tabVisual:CreateToggle({
    Name = "FPS Boost", CurrentValue = C.visual.fpsBoost, Flag = "fpsboost",
    Callback = function(value)
        C.visual.fpsBoost = value
        pcall(applyFPS, value)
    end,
})

tabVisual:CreateToggle({
    Name = "Monochrome Grade", CurrentValue = C.visual.grade, Flag = "grade",
    Callback = function(value)
        C.visual.grade = value
        pcall(applyGrade, value)
    end,
})

-- ---------------------------------------------------------------------------
-- combat tab
-- ---------------------------------------------------------------------------

tabCombat:CreateSection("Aim assist")

tabCombat:CreateToggle({
    Name = "Enabled", CurrentValue = C.combat.aim, Flag = "aim",
    Callback = function(value) C.combat.aim = value end,
})

tabCombat:CreateSlider({
    Name = "Field of view",
    Range = { 10, 500 },
    Increment = 5,
    Suffix = " px",
    CurrentValue = C.combat.aimFov,
    Flag = "aim_fov",
    Callback = function(value) C.combat.aimFov = value end,
})

tabCombat:CreateSlider({
    Name = "Smoothing",
    Range = { 0.02, 1 },
    Increment = 0.01,
    Suffix = "",
    CurrentValue = C.combat.aimSmooth,
    Flag = "aim_smooth",
    Callback = function(value) C.combat.aimSmooth = value end,
})

tabCombat:CreateDropdown({
    Name = "Aim part",
    Options = { "Head", "Torso", "Root" },
    CurrentOption = { C.combat.aimPart },
    Flag = "aim_part",
    Callback = function(option)
        if type(option) == "table" then option = option[1] end
        C.combat.aimPart = option
    end,
})

tabCombat:CreateToggle({
    Name = "Team check", CurrentValue = C.combat.aimTeam, Flag = "aim_team",
    Callback = function(value) C.combat.aimTeam = value end,
})

tabCombat:CreateToggle({
    Name = "Visible only", CurrentValue = C.combat.aimVisible, Flag = "aim_visible",
    Callback = function(value) C.combat.aimVisible = value end,
})

tabCombat:CreateToggle({
    Name = "Always aim (ignore keybind)", CurrentValue = C.combat.aimAlways, Flag = "aim_always",
    Callback = function(value) C.combat.aimAlways = value end,
})

tabCombat:CreateKeybind({
    Name = "Aim keybind",
    CurrentKeybind = "E",
    HoldToInteract = true,
    Flag = "aim_key",
    Callback = function(held)
        C.aimHeld = held == true
    end,
})

tabCombat:CreateSection("Triggerbot")

tabCombat:CreateToggle({
    Name = "Enabled", CurrentValue = C.combat.trigger, Flag = "trigger",
    Callback = function(value) C.combat.trigger = value end,
})

tabCombat:CreateSlider({
    Name = "Trigger FOV",
    Range = { 2, 120 },
    Increment = 1,
    Suffix = " px",
    CurrentValue = C.combat.triggerFov,
    Flag = "trigger_fov",
    Callback = function(value) C.combat.triggerFov = value end,
})

tabCombat:CreateSlider({
    Name = "Delay",
    Range = { 0.01, 0.5 },
    Increment = 0.01,
    Suffix = " s",
    CurrentValue = C.combat.triggerDelay,
    Flag = "trigger_delay",
    Callback = function(value) C.combat.triggerDelay = value end,
})

tabCombat:CreateSection("Auto clicker")

tabCombat:CreateToggle({
    Name = "Enabled", CurrentValue = C.combat.clicker, Flag = "clicker",
    Callback = function(value) C.combat.clicker = value end,
})

tabCombat:CreateSlider({
    Name = "CPS",
    Range = { 1, 30 },
    Increment = 1,
    Suffix = " /s",
    CurrentValue = C.combat.cps,
    Flag = "cps",
    Callback = function(value) C.combat.cps = value end,
})

tabCombat:CreateSection("Killaura")

tabCombat:CreateToggle({
    Name = "Enabled", CurrentValue = C.combat.killaura, Flag = "killaura",
    Callback = function(value) C.combat.killaura = value end,
})

tabCombat:CreateSlider({
    Name = "Range",
    Range = { 4, 60 },
    Increment = 1,
    Suffix = " studs",
    CurrentValue = C.combat.killRange,
    Flag = "kill_range",
    Callback = function(value) C.combat.killRange = value end,
})

tabCombat:CreateSlider({
    Name = "Attacks / second",
    Range = { 1, 20 },
    Increment = 1,
    Suffix = " /s",
    CurrentValue = C.combat.killAps,
    Flag = "kill_aps",
    Callback = function(value) C.combat.killAps = value end,
})

-- ---------------------------------------------------------------------------
-- movement tab
-- ---------------------------------------------------------------------------

tabMove:CreateSection("Ground")

tabMove:CreateSlider({
    Name = "Walk speed",
    Range = { 8, 200 },
    Increment = 1,
    Suffix = "",
    CurrentValue = C.move.speed,
    Flag = "speed",
    Callback = function(value)
        C.move.speed = value
        local hum = myHumanoid()
        if hum then hum.WalkSpeed = value end
    end,
})

tabMove:CreateSlider({
    Name = "Jump power",
    Range = { 20, 200 },
    Increment = 1,
    Suffix = "",
    CurrentValue = C.move.jump,
    Flag = "jump",
    Callback = function(value)
        C.move.jump = value
        local hum = myHumanoid()
        if hum then
            hum.UseJumpPower = true
            hum.JumpPower = value
        end
    end,
})

tabMove:CreateToggle({
    Name = "Sprint", CurrentValue = C.move.sprint, Flag = "sprint",
    Callback = function(value) C.move.sprint = value end,
})

tabMove:CreateToggle({
    Name = "Infinite jump", CurrentValue = C.move.infJump, Flag = "infjump",
    Callback = function(value) C.move.infJump = value end,
})

tabMove:CreateToggle({
    Name = "No fall", CurrentValue = C.move.noFall, Flag = "nofall",
    Callback = function(value) C.move.noFall = value end,
})

tabMove:CreateToggle({
    Name = "Anti knockback", CurrentValue = C.move.antiKb, Flag = "antikb",
    Callback = function(value) C.move.antiKb = value end,
})

tabMove:CreateSection("Flight")

tabMove:CreateToggle({
    Name = "Fly", CurrentValue = C.move.fly, Flag = "fly",
    Callback = function(value)
        C.move.fly = value
        if value then pcall(startFly) else pcall(stopFly) end
    end,
})

tabMove:CreateSlider({
    Name = "Fly speed",
    Range = { 10, 300 },
    Increment = 5,
    Suffix = "",
    CurrentValue = C.move.flySpeed,
    Flag = "fly_speed",
    Callback = function(value) C.move.flySpeed = value end,
})

tabMove:CreateSection("Collision")

tabMove:CreateToggle({
    Name = "Noclip", CurrentValue = C.move.noclip, Flag = "noclip",
    Callback = function(value)
        C.move.noclip = value
        pcall(applyNoclip, value)
    end,
})

-- ---------------------------------------------------------------------------
-- utility tab
-- ---------------------------------------------------------------------------

tabUtil:CreateSection("Automation")

tabUtil:CreateToggle({
    Name = "Anti-AFK", CurrentValue = C.util.antiAfk, Flag = "antiafk",
    Callback = function(value) C.util.antiAfk = value end,
})

tabUtil:CreateToggle({
    Name = "Auto tool", CurrentValue = C.util.autoTool, Flag = "autotool",
    Callback = function(value) C.util.autoTool = value end,
})

tabUtil:CreateToggle({
    Name = "Freecam", CurrentValue = C.util.freecam, Flag = "freecam",
    Callback = function(value)
        C.util.freecam = value
        if value then pcall(startFreecam) else pcall(stopFreecam) end
    end,
})

tabUtil:CreateSection("Targets")

tabUtil:CreateToggle({
    Name = "Hitbox expander", CurrentValue = C.util.hitbox, Flag = "hitbox",
    Callback = function(value)
        C.util.hitbox = value
        if not value then pcall(restoreHitboxes) end
    end,
})

tabUtil:CreateToggle({
    Name = "Bed nuker", CurrentValue = C.util.bedNuke, Flag = "bednuke",
    Callback = function(value) C.util.bedNuke = value end,
})

tabUtil:CreateSlider({
    Name = "Bed nuke range",
    Range = { 8, 60 },
    Increment = 1,
    Suffix = " studs",
    CurrentValue = C.util.bedNukeRange,
    Flag = "bednuke_range",
    Callback = function(value) C.util.bedNukeRange = value end,
})

tabUtil:CreateToggle({
    Name = "Nuker (client)", CurrentValue = C.util.nuker, Flag = "nuker",
    Callback = function(value) C.util.nuker = value end,
})

tabUtil:CreateSlider({
    Name = "Nuke radius",
    Range = { 6, 60 },
    Increment = 1,
    Suffix = " studs",
    CurrentValue = C.util.nukeRadius,
    Flag = "nuke_radius",
    Callback = function(value) C.util.nukeRadius = value end,
})

tabUtil:CreateSection("Diagnostics")

tabUtil:CreateButton({
    Name = "Show HWID",
    Callback = function()
        local hwid = "unavailable"
        pcall(function()
            if gethwid then hwid = gethwid() end
        end)
        notify("HWID: " .. tostring(hwid), 8)
    end,
})

tabUtil:CreateButton({
    Name = "Spoof HWID getter (session)",
    Callback = function()
        local fake = "RPBRC-" .. tostring(math.random(100000, 999999))
        pcall(function() genv.gethwid = function() return fake end end)
        pcall(function() genv.get_hwid = function() return fake end end)
        notify("HWID getter spoofed: " .. fake, 6)
    end,
})

tabUtil:CreateButton({
    Name = "Detect local cheat GUIs",
    Callback = function()
        local hits = {}
        pcall(function()
            local target = gethui and gethui() or game:GetService("CoreGui")
            for _, descendant in ipairs(target:GetDescendants()) do
                if descendant:IsA("ScreenGui") and descendant.Name ~= "RPBRCv1_Watermark" then
                    local n = descendant.Name:lower()
                    if n:find("esp", 1, true) or n:find("aim", 1, true)
                        or n:find("cheat", 1, true) or n:find("synapse", 1, true) then
                        table.insert(hits, descendant.Name)
                    end
                end
            end
        end)
        notify(#hits == 0 and "No obvious cheat GUIs found" or table.concat(hits, ", "), 8)
    end,
})

tabUtil:CreateButton({
    Name = "Copy diagnostics",
    Callback = function()
        local info = string.format(
            "RPBRCv1 %s | drawing=%s | exec=%s | players=%d",
            genv.RPBRC_VERSION,
            DrawingLib and "yes" or "no",
            tostring(identifyexecutor and identifyexecutor() or "unknown"),
            #Players:GetPlayers()
        )
        pcall(function() setclipboard(info) end)
        notify(info, 8)
    end,
})

-- ---------------------------------------------------------------------------
-- players tab
-- ---------------------------------------------------------------------------

tabPlayers:CreateSection("In server")

playerDropdown = tabPlayers:CreateDropdown({
    Name = "Select player",
    Options = { "— empty —" },
    CurrentOption = {},
    Flag = "selected_player",
    Callback = function(option)
        if type(option) == "table" then option = option[1] end
        if not option or option == "— empty —" then
            C.selected = nil
            return
        end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Name == option then
                C.selected = plr
                return
            end
        end
    end,
})

tabPlayers:CreateButton({
    Name = "Refresh list",
    Callback = function()
        refreshPlayerList()
        notify("Player list refreshed", 3)
    end,
})

tabPlayers:CreateButton({
    Name = "Spectate selected",
    Callback = function()
        if not C.selected then
            notify("No player selected", 4)
            return
        end
        local char = C.selected.Character
        if char and char:FindFirstChild("Humanoid") then
            Camera.CameraSubject = char:FindFirstChild("Humanoid")
            notify("Spectating " .. C.selected.Name, 4)
        else
            notify("Player has no character", 4)
        end
    end,
})

tabPlayers:CreateButton({
    Name = "Stop spectating",
    Callback = function()
        local hum = myHumanoid()
        if hum then
            Camera.CameraSubject = hum
            notify("Spectate stopped", 3)
        end
    end,
})

tabPlayers:CreateButton({
    Name = "Clear selection",
    Callback = function()
        C.selected = nil
        notify("Selection cleared", 3)
    end,
})

refreshPlayerList()

Players.PlayerAdded:Connect(function() task.delay(0.5, refreshPlayerList) end)
Players.PlayerRemoving:Connect(function(plr)
    if C.selected == plr then C.selected = nil end
    task.delay(0.5, refreshPlayerList)
end)

-- ---------------------------------------------------------------------------
-- settings tab
-- ---------------------------------------------------------------------------

tabConfig:CreateSection("Interface")

tabConfig:CreateParagraph({
    Title = "Keybind",
    Content = "The Rayfield keybind toggles this menu. Rebind it from the Rayfield settings panel.",
})

tabConfig:CreateParagraph({
    Title = "Config",
    Content = "Interface settings save automatically to the RPBRCv1 folder in your executor workspace.",
})

tabConfig:CreateSection("Session")

tabConfig:CreateButton({
    Name = "Sanity check",
    Callback = function()
        local lines = {
            "version " .. tostring(genv.RPBRC_VERSION),
            "drawing " .. (DrawingLib and "yes" or "no"),
            "click " .. (mouse1click and "native" or "fallback"),
            "players " .. tostring(#Players:GetPlayers()),
            "camera " .. (Camera and "yes" or "no"),
            "writefile " .. (type(writefile) == "function" and "yes" or "no"),
        }
        notify(table.concat(lines, "  ·  "), 10)
    end,
})

tabConfig:CreateButton({
    Name = "Unload RPBRC",
    Callback = function()
        if genv.RPBRC_UNLOAD then pcall(genv.RPBRC_UNLOAD) end
    end,
})

-- ---------------------------------------------------------------------------
-- loops
-- ---------------------------------------------------------------------------

local lastAlarm = 0
local frames, fpsClock = 0, os.clock()
local fpsValue = 60

renderConnection = RunService.RenderStepped:Connect(function(dt)
    -- interface toggles
    if C.move.fly and not flyConnection then pcall(startFly)
    elseif not C.move.fly and flyConnection then pcall(stopFly) end

    if C.util.freecam and not freecamConnection then pcall(startFreecam)
    elseif not C.util.freecam and freecamConnection then pcall(stopFreecam) end

    -- world rendering
    if C.visual.esp then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then
                if not DrawingLib then
                    local char, hum, head = characterOf(plr)
                    if char then ensureFallback(plr, char, hum, head) end
                elseif not espCache[plr] then
                    ensureESP(plr)
                end
            end
        end
    end

    pcall(renderESP)
    pcall(renderFallback)

    if os.clock() - lastBedScan > 2 then
        lastBedScan = os.clock()
        pcall(scanBeds)
    end
    pcall(renderBeds)

    -- aim
    if C.combat.aim and (C.combat.aimAlways or C.aimHeld
        or UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)) then
        local target = bestTarget()
        if target then pcall(aimAt, target) end
    end

    if C.combat.trigger then pcall(runTrigger) end

    -- target HUD
    if hudTarget then
        local hudPlr = C.selected
        local hudInfo = hudPlr and targetInfo(hudPlr)
        if not hudInfo then
            local picked = bestTarget()
            if picked then
                hudPlr = picked.plr
                hudInfo = picked.info
            end
        end
        if C.visual.hud and hudInfo then
            hudTarget.Visible = true
            hudTarget.Text = string.format("%s  %d hp", hudPlr.Name, math.floor(hudInfo.hum.Health))
            hudTarget.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y - 80)
            hudTarget.Color = ACCENT
        else
            hudTarget.Visible = false
        end
    end

    if fovRing then
        if C.visual.fovRing then
            fovRing.Visible = true
            fovRing.Radius = C.combat.aimFov
            fovRing.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
            fovRing.Color = DIM
        else
            fovRing.Visible = false
        end
    end

    -- watermark clock
    frames += 1
    local now = os.clock()
    if now - fpsClock >= 0.5 then
        fpsValue = math.floor(frames / (now - fpsClock) + 0.5)
        frames = 0
        fpsClock = now
        if watermarkLabel and C.visual.watermark then
            local ping = "—"
            pcall(function() ping = tostring(math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())) end)
            watermarkLabel.Text = string.format("RPBRCv1  ·  %d fps  ·  %s ms", fpsValue, ping)
        end
    end
end)

-- movement / state loop -----------------------------------------------------

RunService.Heartbeat:Connect(function()
    local hum = myHumanoid()
    local root = myRoot()
    if not hum then return end

    if not C.move.fly then
        local target = C.move.speed
        if C.move.sprint and hum.MoveDirection.Magnitude > 0.1 then
            target = math.max(target, 24)
        end
        hum.WalkSpeed = target
    end

    if C.move.noFall and root and hum:GetState() == Enum.HumanoidStateType.Freefall and root.Velocity.Y < -5 then
        root.Velocity = Vector3.new(root.Velocity.X, 0, root.Velocity.Z)
    end

    if C.move.antiKb and root and hum.MoveDirection.Magnitude < 0.1 then
        root.Velocity = Vector3.new(root.Velocity.X * 0.15, root.Velocity.Y, root.Velocity.Z * 0.15)
    end
end)

UIS.JumpRequest:Connect(function()
    if C.move.infJump then
        local hum = myHumanoid()
        if hum then
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
        end
    end
end)

LocalPlayer.CharacterAdded:Connect(function()
    task.wait(1.5)
    local hum = myHumanoid()
    if hum then
        hum.UseJumpPower = true
        hum.JumpPower = C.move.jump
        hum.WalkSpeed = C.move.speed
    end
end)

-- background workers --------------------------------------------------------

task.spawn(function()
    while genv.RPBRC_LOADED do
        task.wait(0.2)
        if C.combat.clicker then
            local holding = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
            if holding then pcall(click) end
        end
        task.wait(1 / math.max(C.combat.cps, 1))
    end
end)

task.spawn(function()
    while genv.RPBRC_LOADED do
        task.wait(1 / math.max(C.combat.killAps, 1))
        if C.combat.killaura then
            local target = nearestPlayer(C.combat.killRange)
            if target then
                pcall(facePosition, target.head.Position)
                pcall(swing)
            end
        end
    end
end)

task.spawn(function()
    while genv.RPBRC_LOADED do
        task.wait(0.3)
        if C.util.bedNuke then
            local mine = myRoot()
            if mine then
                local best, bestDist = nil, C.util.bedNukeRange
                for part in pairs(bedCache) do
                    if part.Parent then
                        local dist = (part.Position - mine.Position).Magnitude
                        if dist < bestDist then best, bestDist = part, dist end
                    end
                end
                if best then
                    pcall(facePosition, best.Position)
                    pcall(swing)
                end
            end
        end
    end
end)

task.spawn(function()
    while genv.RPBRC_LOADED do
        task.wait(0.6)
        if C.util.autoTool then pcall(bestTool) end
    end
end)

task.spawn(function()
    while genv.RPBRC_LOADED do
        task.wait(0.5)
        if C.util.hitbox then pcall(applyHitboxes) else pcall(restoreHitboxes) end
    end
end)

task.spawn(function()
    while genv.RPBRC_LOADED do
        task.wait(0.4)
        if C.util.nuker then
            local mine = myRoot()
            local char = LocalPlayer.Character
            if mine and char then
                for _, part in ipairs(workspace:GetDescendants()) do
                    if part:IsA("BasePart") and not part:IsDescendantOf(char) then
                        if (part.Position - mine.Position).Magnitude <= C.util.nukeRadius then
                            pcall(function() part:Destroy() end)
                        end
                    end
                end
            end
        end
    end
end)

task.spawn(function()
    while genv.RPBRC_LOADED do
        task.wait(45)
        if C.util.antiAfk then
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new())
            end)
        end
    end
end)

task.spawn(function()
    while genv.RPBRC_LOADED do
        task.wait(1)
        if C.visual.alarm and os.clock() - lastAlarm > 5 then
            local mine = myRoot()
            if mine then
                local best, bestDist = nil, math.huge
                for part in pairs(bedCache) do
                    if part.Parent then
                        local dist = (part.Position - mine.Position).Magnitude
                        if dist < bestDist then best, bestDist = part, dist end
                    end
                end
                if best and bestDist < 40 then
                    lastAlarm = os.clock()
                    notify(string.format("Bed nearby: %d studs", math.floor(bestDist)), 3)
                end
            end
        end
    end
end)

-- ---------------------------------------------------------------------------
-- unload
-- ---------------------------------------------------------------------------

local function unload()
    genv.RPBRC_LOADED = false

    C.move.fly = false
    C.util.freecam = false
    C.util.hitbox = false
    C.combat.killaura = false
    C.combat.clicker = false
    C.combat.trigger = false
    C.util.bedNuke = false
    C.util.nuker = false

    if renderConnection then renderConnection:Disconnect(); renderConnection = nil end
    pcall(stopFly)
    pcall(stopFreecam)
    pcall(applyNoclip, false)
    pcall(restoreHitboxes)

    for plr in pairs(espCache) do destroyESP(plr) end
    for plr in pairs(fallbackCache) do destroyESP(plr) end
    for part, d in pairs(bedCache) do
        removeDrawing(d.box)
        removeDrawing(d.label)
    end
    bedCache = {}

    removeDrawing(hudTarget)
    removeDrawing(fovRing)
    pcall(applyFullbright, false)
    pcall(applyFPS, false)
    pcall(applyGrade, false)

    if watermarkGui then pcall(function() watermarkGui:Destroy() end) end

    local hum = myHumanoid()
    if hum then
        hum.WalkSpeed = 16
        hum.JumpPower = 50
        hum.PlatformStand = false
    end

    pcall(function() Rayfield:Destroy() end)
    genv.RPBRC_UNLOAD = nil
end

genv.RPBRC_UNLOAD = unload

notify("RPBRCv1 loaded — " .. genv.RPBRC_VERSION, 4)
