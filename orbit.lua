--!nocheck
--[[
    RPBRC — orbit interface (Roblox GUI port of the 1660x860 design)

    Run in an executor:
        loadstring(game:HttpGet("https://raw.githubusercontent.com/ryuzrx/RPBRCv1/main/orbit.lua"))()

    Keys:  1-5 paths · F9 hide · / search · Esc close card
]]

local Players    = game:GetService("Players")
local UIS        = game:GetService("UserInputService")
local Tween      = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    LocalPlayer = Players.LocalPlayer
end
print("[RPBRC orbit] booting")

-----------------------------------------------------------------------------
-- design constants (measured from the reference)
-----------------------------------------------------------------------------
local DW, DH   = 1660, 860
local CX, CY   = 669, 432
local R        = 320
local RADII    = { 320, 262, 217, 169, 122, 72 }

local PATHS = {
    { title = "combat",   sub = "修羅道", angle = -90, lr = 136 },
    { title = "render",   sub = "人道",   angle = -30, lr = 168 },
    { title = "utility",  sub = "畜生道", angle =  30, lr = 150 },
    { title = "profiles", sub = "地獄道", angle =  90, lr = 172 },
    { title = "settings", sub = "餓鬼道", angle = 150, lr = 150 },
    { title = "quit",     sub = "天道",   angle = 210, lr = 168 },
}

local MODULES = {
    "antilasso", "antisuffocate", "autodavey", "autosteal", "autotool", "bedalarm",
    "block-in", "crosshair", "fastbreak", "hitfix", "nuker", "phasemine",
}

local MODULE_DATA = {
    nuker = {
        desc = "break blocks around you automatically",
        mode = "health",
        sliders = { { "break range", 30, 1, 100 }, { "break speed", 0.25, 0.05, 2 }, { "update rate", 60, 1, 120 } },
        toggles = { "break bed", "break tesla", "break hive", "break lucky block", "break iron ore", "show healthbar and effects" },
    },
}

-- every other module still opens a card, just with a smaller option set
local DEFAULT_DATA = {
    desc = "module options",
    mode = "default",
    sliders = { { "range", 30, 1, 100 } },
    toggles = { "enabled", "team check", "visible only" },
}

local WHITE  = Color3.fromRGB(255, 255, 255)
local INK    = Color3.fromRGB(245, 245, 246)
local MUTE   = Color3.fromRGB(142, 142, 148)
local LINE   = Color3.fromRGB(27, 27, 30)
local LINE2  = Color3.fromRGB(41, 41, 45)
local BLACK  = Color3.fromRGB(5, 5, 6)

local F_UI    = Enum.Font.Gotham
local F_MED   = Enum.Font.GothamMedium
local F_BOLD  = Enum.Font.GothamBold
local F_CJK   = Enum.Font.SourceSans

-----------------------------------------------------------------------------
-- helpers
-----------------------------------------------------------------------------
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

local function corner(parent, radius)
    return new("UICorner", { CornerRadius = UDim.new(0, radius or 6) }, parent)
end

local function pill(parent)
    return new("UICorner", { CornerRadius = UDim.new(1, 0) }, parent)
end

local function stroke(parent, color, thickness, transparency)
    return new("UIStroke", {
        Color = color or LINE,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
end

local function text(parent, props)
    local defaults = {
        BackgroundTransparency = 1,
        Font = F_UI,
        TextColor3 = INK,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
    }
    for k, v in pairs(props or {}) do defaults[k] = v end
    return new("TextLabel", defaults, parent)
end

local function hudParent()
    local candidates = {}
    pcall(function() if gethui then table.insert(candidates, gethui()) end end)
    pcall(function() table.insert(candidates, game:GetService("CoreGui")) end)
    table.insert(candidates, LocalPlayer:WaitForChild("PlayerGui"))
    for _, c in ipairs(candidates) do
        if c ~= nil and typeof(c) == "Instance" then return c end
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

-- the comma / tomoe mark, built from a ball plus a swept tail
local function tomoe(parent, size)
    local holder = new("Frame", {
        Size = UDim2.fromOffset(size, size * 1.14),
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
    }, parent)

    local ball = new("Frame", {
        Size = UDim2.fromOffset(size * 0.62, size * 0.62),
        Position = UDim2.fromOffset(size * 0.30, size * 0.40),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
    }, holder)
    pill(ball)

    local tail = new("Frame", {
        Size = UDim2.fromOffset(size * 0.30, size * 0.66),
        Position = UDim2.fromOffset(size * 0.42, size * 0.30),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
        Rotation = 28,
        AnchorPoint = Vector2.new(0.5, 0.5),
    }, holder)
    new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, tail)

    return holder
end

-- one straight segment, used to approximate the curved tails
local function segment(parent, x1, y1, x2, y2, color, thickness)
    local dx, dy = x2 - x1, y2 - y1
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 0.5 then return end
    local f = new("Frame", {
        Size = UDim2.fromOffset(len, thickness or 1),
        Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Rotation = math.deg(math.atan2(dy, dx)),
        BackgroundColor3 = color or WHITE,
        BackgroundTransparency = 0.72,
        BorderSizePixel = 0,
    }, parent)
    return f
end

local function curve(parent, x0, y0, x1, y1, color, steps)
    steps = steps or 12
    local mx = (x0 + x1) / 2
    local px, py = x0, y0
    for i = 1, steps do
        local t  = i / steps
        local it = 1 - t
        -- cubic with horizontal control points -> smooth S
        local x = it * it * it * x0 + 3 * it * it * t * (x0 + (x1 - x0) * 0.32)
                + 3 * it * t * t * (x1 - (x1 - x0) * 0.28) + t * t * t * x1
        local y = it * it * it * y0 + 3 * it * it * t * y0
                + 3 * it * t * t * y1 + t * t * t * y1
        segment(parent, px, py, x, y, color, 1)
        px, py = x, y
    end
    local _ = mx
end

-----------------------------------------------------------------------------
-- state
-----------------------------------------------------------------------------
local state = { path = 3, module = "nuker", hidden = false, spin = 0 }

-- forward declared: the widgets below capture these before they are defined
local selectPath, openModule, paintSelection

-----------------------------------------------------------------------------
-- root
-----------------------------------------------------------------------------
local gui = new("ScreenGui", {
    Name = "RPBRC_Orbit",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 9999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

-- Parenting to CoreGui can be silently ignored by some executors. Set it,
-- then verify, then fall back to PlayerGui if the GUI ended up orphaned.
do
    local target = hudParent()
    pcall(function() gui.Parent = target end)
    if gui.Parent == nil then
        pcall(function() gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end)
    end
    if gui.Parent == nil then
        pcall(function() gui.Parent = game:GetService("CoreGui") end)
    end
    if gui.Parent == nil then
        warn("[RPBRC orbit] could not attach the ScreenGui to any parent")
    end
end
gui.Enabled = true
pcall(function()
    if syn and syn.protect_gui then syn.protect_gui(gui) elseif protectgui then protectgui(gui) end
end)

local guiEnabled = true
local root = new("Frame", {
    Size = UDim2.fromOffset(DW, DH),
    BackgroundColor3 = BLACK,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
}, gui)

local scale = new("UIScale", {}, root)
local function viewport()
    local vp = Vector2.new(1280, 720)
    pcall(function() vp = workspace.CurrentCamera.ViewportSize end)
    return vp
end
local function fit()
    local vp = viewport()
    local s = math.min(vp.X / DW, vp.Y / DH)
    if s ~= s or s <= 0.05 then s = 1 end -- NaN or a camera that is not ready yet
    scale.Scale = s
end
fit()
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end
UIS:GetPropertyChangedSignal("TouchEnabled"):Connect(fit)

-- soft glow behind the rings
local glow = new("Frame", {
    Size = UDim2.fromOffset(760, 720),
    Position = UDim2.fromOffset(CX, CY),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundColor3 = Color3.fromRGB(24, 24, 27),
    BorderSizePixel = 0,
    ZIndex = 0,
}, root)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, glow)
new("UIGradient", {
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.72),
        NumberSequenceKeypoint.new(0.55, 0.9),
        NumberSequenceKeypoint.new(1, 1),
    }),
}, glow)

-----------------------------------------------------------------------------
-- rings
-----------------------------------------------------------------------------
local rings = new("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    ZIndex = 2,
}, root)

for i, r in ipairs(RADII) do
    local d = r * 2
    local ring = new("Frame", {
        Size = UDim2.fromOffset(d, d),
        Position = UDim2.fromOffset(CX, CY),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        ZIndex = 2,
    }, rings)
    pill(ring)
    stroke(ring, Color3.fromRGB(209, 209, 209), i == #RADII and 2 or 2, 0.18)
end

-- iris texture, kept subtle
for k = 0, 96 do
    local a = (k / 97) * math.pi * 2
    local r1 = 78 + math.abs(math.sin(k * 78.233)) * 30
    local r2 = 300 + math.abs(math.sin(k * 3.71)) * 18
    local x1, y1 = CX + math.cos(a) * r1, CY + math.sin(a) * r1
    local x2, y2 = CX + math.cos(a) * r2, CY + math.sin(a) * r2
    local f = segment(rings, x1, y1, x2, y2, WHITE, 1)
    if f then f.BackgroundTransparency = 0.965 end
end

-- centre glyph
text(root, {
    Text = "痛",
    Font = F_CJK,
    TextSize = 44,
    TextColor3 = WHITE,
    Size = UDim2.fromOffset(120, 70),
    Position = UDim2.fromOffset(CX, CY),
    AnchorPoint = Vector2.new(0.5, 0.5),
    TextXAlignment = Enum.TextXAlignment.Center,
    ZIndex = 6,
})

-----------------------------------------------------------------------------
-- paths on the ring
-----------------------------------------------------------------------------
local ORB_R = 96
local orbLayer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 }, root)

local orbNodes, labelNodes = {}, {}

for i, p in ipairs(PATHS) do
    local a = math.rad(p.angle)

    local ox, oy = CX + math.cos(a) * ORB_R, CY + math.sin(a) * ORB_R
    local orb = new("Frame", {
        Size = UDim2.fromOffset(34, 38),
        Position = UDim2.fromOffset(ox, oy),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        ZIndex = 5,
    }, orbLayer)
    orbNodes[i] = tomoe(orb, 26)

    local lx, ly = CX + math.cos(a) * (p.lr or 150), CY + math.sin(a) * (p.lr or 150)
    local label = new("Frame", {
        Size = UDim2.fromOffset(150, 40),
        Position = UDim2.fromOffset(lx, ly),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        ZIndex = 5,
    }, orbLayer)
    labelNodes[i] = label

    text(label, {
        Text = p.title,
        Font = F_MED,
        TextSize = 19,
        TextColor3 = Color3.fromRGB(170, 170, 175),
        Size = UDim2.new(1, 0, 0, 22),
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 5,
    })
    text(label, {
        Text = p.sub,
        Font = F_CJK,
        TextSize = 10,
        TextColor3 = Color3.fromRGB(120, 120, 126),
        Position = UDim2.fromOffset(0, 21),
        Size = UDim2.new(1, 0, 0, 14),
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 5,
    })

    local hit = new("TextButton", {
        Size = UDim2.new(1, 30, 1, 20),
        BackgroundTransparency = 1,
        Text = "",
        ZIndex = 6,
    }, label)
    hit.MouseButton1Click:Connect(function() selectPath(i) end)
end

-----------------------------------------------------------------------------
-- left caption, search, hints
-----------------------------------------------------------------------------
local caption = new("Frame", {
    Size = UDim2.fromOffset(300, 90),
    Position = UDim2.fromOffset(308, 342),
    AnchorPoint = Vector2.new(1, 0),
    BackgroundTransparency = 1,
    ZIndex = 3,
}, root)

local capTitle = text(caption, {
    Text = "utility",
    Font = F_MED,
    TextSize = 23,
    TextColor3 = WHITE,
    Size = UDim2.new(1, 0, 0, 28),
    TextXAlignment = Enum.TextXAlignment.Right,
    ZIndex = 3,
})

local capSub = text(caption, {
    Text = "animal path · 12 modules · 0 enabled",
    Font = F_UI,
    TextSize = 12.5,
    TextColor3 = MUTE,
    Position = UDim2.fromOffset(0, 32),
    Size = UDim2.new(1, 0, 0, 18),
    TextXAlignment = Enum.TextXAlignment.Right,
    ZIndex = 3,
})

local searchBox = new("Frame", {
    Size = UDim2.fromOffset(176, 28),
    Position = UDim2.fromOffset(133, 477),
    BackgroundTransparency = 1,
    ZIndex = 3,
}, root)
pill(searchBox)
stroke(searchBox, Color3.fromRGB(90, 90, 96), 1)

local searchInput = new("TextBox", {
    Size = UDim2.new(1, -40, 1, 0),
    Position = UDim2.fromOffset(13, 0),
    BackgroundTransparency = 1,
    Text = "",
    PlaceholderText = "search modules",
    PlaceholderColor3 = Color3.fromRGB(105, 105, 112),
    Font = F_UI,
    TextSize = 12.5,
    TextColor3 = WHITE,
    TextXAlignment = Enum.TextXAlignment.Left,
    ClearTextOnFocus = false,
    ZIndex = 3,
}, searchBox)

local slash = new("Frame", {
    Size = UDim2.fromOffset(17, 17),
    Position = UDim2.new(1, -24, 0.5, -8.5),
    BackgroundTransparency = 1,
    ZIndex = 3,
}, searchBox)
corner(slash, 4)
stroke(slash, Color3.fromRGB(110, 110, 116), 1)
text(slash, {
    Text = "/", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Color3.fromRGB(160, 160, 166),
    Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3,
})

local hints = new("Frame", {
    Size = UDim2.fromOffset(240, 18),
    Position = UDim2.fromOffset(133, 513),
    BackgroundTransparency = 1,
    ZIndex = 3,
}, root)

local function keycap(parent, label, x, w)
    local k = new("Frame", {
        Size = UDim2.fromOffset(w or 18, 16),
        Position = UDim2.fromOffset(x, 0),
        BackgroundTransparency = 1,
        ZIndex = 3,
    }, parent)
    corner(k, 3)
    stroke(k, Color3.fromRGB(110, 110, 116), 1)
    text(k, {
        Text = label, Font = Enum.Font.Code, TextSize = 9.5,
        TextColor3 = Color3.fromRGB(190, 190, 196),
        Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3,
    })
end

keycap(hints, "1", 0)
text(hints, { Text = "–", Font = F_UI, TextSize = 11, TextColor3 = MUTE, Position = UDim2.fromOffset(21, 0), Size = UDim2.fromOffset(10, 16), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })
keycap(hints, "5", 30)
text(hints, { Text = "paths ·", Font = F_UI, TextSize = 11, TextColor3 = MUTE, Position = UDim2.fromOffset(52, 0), Size = UDim2.fromOffset(46, 16), ZIndex = 3 })
keycap(hints, "esc", 100, 26)
text(hints, { Text = "back ·", Font = F_UI, TextSize = 11, TextColor3 = MUTE, Position = UDim2.fromOffset(130, 0), Size = UDim2.fromOffset(44, 16), ZIndex = 3 })
keycap(hints, "F9", 176, 24)
text(hints, { Text = "hide", Font = F_UI, TextSize = 11, TextColor3 = MUTE, Position = UDim2.fromOffset(204, 0), Size = UDim2.fromOffset(40, 16), ZIndex = 3 })

-----------------------------------------------------------------------------
-- module rows
-----------------------------------------------------------------------------
local rowLayer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4 }, root)
local tailLayer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 }, root)

local ROW_X, ROW_W, STEP = 1010, 152, 40
local rowNodes = {}

local function clearRows()
    for _, n in ipairs(rowNodes) do n:Destroy() end
    rowNodes = {}
    for _, c in ipairs(tailLayer:GetChildren()) do
        if c:IsA("Frame") then c:Destroy() end
    end
end

local function buildRows()
    clearRows()
    local n = #MODULES
    local top = CY - STEP * (n - 1) / 2

    for i, name in ipairs(MODULES) do
        local y = top + (i - 1) * STEP
        local dy = y - CY

        -- tail leaves the arc slightly off-row and curves into it
        local sy = y - dy * 0.06
        local rr = math.abs(sy - CY)
        if rr < R then rr = R else rr = rr + 1 end
        local x0 = CX + math.sqrt(math.max(0, rr * rr - (sy - CY) * (sy - CY)))
        local x1 = math.min(x0 + 58, ROW_X + 10 - 4)
        if x1 - x0 > 8 then
            curve(tailLayer, x0, sy, x1, y, WHITE, 10)
        end

        local row = new("TextButton", {
            Size = UDim2.fromOffset(ROW_W, 28),
            Position = UDim2.fromOffset(ROW_X, y),
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = WHITE,
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 4,
        }, rowLayer)
        pill(row)
        stroke(row, WHITE, 1, 1)

        tomoe(row, 9).Position = UDim2.fromOffset(14, 14)

        text(row, {
            Text = name, Font = F_UI, TextSize = 13,
            TextColor3 = Color3.fromRGB(196, 196, 200),
            Position = UDim2.fromOffset(28, 0),
            Size = UDim2.new(1, -60, 1, 0),
            ZIndex = 4,
        })

        text(row, {
            Text = "···", Font = F_BOLD, TextSize = 12,
            TextColor3 = Color3.fromRGB(90, 90, 96),
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -12, 0.5, 0),
            Size = UDim2.fromOffset(30, 20),
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 4,
        })

        row.MouseEnter:Connect(function()
            if state.module ~= name then
                row.BackgroundTransparency = 0.96
            end
        end)
        row.MouseLeave:Connect(function()
            if state.module ~= name then
                row.BackgroundTransparency = 1
            end
        end)
        row.MouseButton1Click:Connect(function() openModule(name) end)

        rowNodes[i] = row
    end
    paintSelection()
end

paintSelection = function()
    for i, row in ipairs(rowNodes) do
        local name = MODULES[i]
        local on = (name == state.module)
        row.BackgroundTransparency = on and 0.93 or 1
        local s = row:FindFirstChildOfClass("UIStroke")
        if s then s.Transparency = on and 0.45 or 1 end
        local lbl = row:FindFirstChildWhichIsA("TextLabel")
        if lbl then lbl.TextColor3 = on and WHITE or Color3.fromRGB(196, 196, 200) end
    end
end

-----------------------------------------------------------------------------
-- detail card
-----------------------------------------------------------------------------
local card = new("Frame", {
    Size = UDim2.fromOffset(298, 714),
    Position = UDim2.fromOffset(1245, 74),
    BackgroundColor3 = Color3.fromRGB(0, 0, 0),
    BorderSizePixel = 0,
    ZIndex = 8,
}, root)
corner(card, 14)
stroke(card, Color3.fromRGB(70, 70, 76), 1, 0.35)

local cardHead = new("Frame", {
    Size = UDim2.new(1, 0, 0, 62),
    BackgroundTransparency = 1,
    ZIndex = 8,
}, card)

tomoe(cardHead, 13).Position = UDim2.fromOffset(28, 30)

local cardTitle = text(cardHead, {
    Text = "nuker", Font = F_BOLD, TextSize = 14.5, TextColor3 = WHITE,
    Position = UDim2.fromOffset(44, 18), Size = UDim2.new(1, -110, 0, 20), ZIndex = 8,
})
local cardMeta = text(cardHead, {
    Text = "utility · unknown", Font = F_UI, TextSize = 9.5, TextColor3 = Color3.fromRGB(120, 120, 126),
    Position = UDim2.fromOffset(44, 36), Size = UDim2.new(1, -110, 0, 14), ZIndex = 8,
})

local cardSwitch = new("Frame", {
    Size = UDim2.fromOffset(30, 16),
    Position = UDim2.new(1, -76, 0, 30),
    BackgroundColor3 = Color3.fromRGB(42, 42, 46),
    BorderSizePixel = 0,
    ZIndex = 8,
}, cardHead)
pill(cardSwitch)
local cardKnob = new("Frame", {
    Size = UDim2.fromOffset(12, 12),
    Position = UDim2.fromOffset(2, 2),
    BackgroundColor3 = Color3.fromRGB(110, 110, 116),
    BorderSizePixel = 0,
    ZIndex = 9,
}, cardSwitch)
pill(cardKnob)
local cardOn = false
new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 10 }, cardSwitch)
    .MouseButton1Click:Connect(function()
        cardOn = not cardOn
        Tween:Create(cardSwitch, TweenInfo.new(0.25), {
            BackgroundColor3 = cardOn and WHITE or Color3.fromRGB(42, 42, 46),
        }):Play()
        Tween:Create(cardKnob, TweenInfo.new(0.28, Enum.EasingStyle.Quad), {
            Position = cardOn and UDim2.fromOffset(16, 2) or UDim2.fromOffset(2, 2),
            BackgroundColor3 = cardOn and BLACK or Color3.fromRGB(110, 110, 116),
        }):Play()
    end)

local closeBtn = new("TextButton", {
    Size = UDim2.fromOffset(18, 18),
    Position = UDim2.new(1, -30, 0, 22),
    BackgroundTransparency = 1,
    Text = "✕",
    Font = F_BOLD,
    TextSize = 12,
    TextColor3 = Color3.fromRGB(150, 150, 156),
    ZIndex = 9,
}, cardHead)
closeBtn.MouseButton1Click:Connect(function()
    Tween:Create(card, TweenInfo.new(0.22), {
        Position = UDim2.fromOffset(1245 + 40, 74), BackgroundTransparency = 1,
    }):Play()
    task.delay(0.22, function() card.Visible = false end)
end)

local rule = new("Frame", {
    Size = UDim2.new(1, -28, 0, 1),
    Position = UDim2.fromOffset(14, 62),
    BackgroundColor3 = Color3.fromRGB(60, 60, 66),
    BackgroundTransparency = 0.55,
    BorderSizePixel = 0,
    ZIndex = 8,
}, card)

local body = new("ScrollingFrame", {
    Size = UDim2.new(1, 0, 1, -108),
    Position = UDim2.fromOffset(0, 63),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = Color3.fromRGB(70, 70, 76),
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    ZIndex = 8,
}, card)

local bodyPad = new("UIPadding", {
    PaddingTop = UDim.new(0, 12),
    PaddingLeft = UDim.new(0, 14),
    PaddingRight = UDim.new(0, 14),
    PaddingBottom = UDim.new(0, 14),
}, body)

local bodyList = new("UIListLayout", {
    Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, body)

local function clearBody()
    for _, c in ipairs(body:GetChildren()) do
        if c:IsA("GuiObject") then c:Destroy() end
    end
end

local function cardDesc(txt)
    return text(body, {
        Text = txt, Font = F_UI, TextSize = 10.5, TextColor3 = Color3.fromRGB(158, 158, 164),
        Size = UDim2.new(1, 0, 0, 16), TextWrapped = true, LayoutOrder = 1, ZIndex = 8,
    })
end

local function cardField(placeholder, order)
    local f = new("TextBox", {
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundColor3 = Color3.fromRGB(10, 10, 12),
        BorderSizePixel = 0,
        Text = "",
        PlaceholderText = placeholder,
        PlaceholderColor3 = Color3.fromRGB(96, 96, 102),
        Font = F_UI,
        TextSize = 10,
        TextColor3 = WHITE,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        LayoutOrder = order or 2,
        ZIndex = 8,
    }, body)
    corner(f, 12)
    stroke(f, LINE, 1)
    new("UIPadding", { PaddingLeft = UDim.new(0, 11) }, f)
    return f
end

local function cardRow(label, order)
    local r = new("Frame", {
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,
        LayoutOrder = order or 3,
        ZIndex = 8,
    }, body)
    text(r, {
        Text = label, Font = F_BOLD, TextSize = 11, TextColor3 = WHITE,
        Size = UDim2.new(1, -90, 1, 0), ZIndex = 8,
    })
    return r
end

local function cardChip(parent, label)
    local chip = new("Frame", {
        Size = UDim2.fromOffset(72, 21),
        Position = UDim2.new(1, -72, 0.5, -10.5),
        BackgroundColor3 = Color3.fromRGB(13, 13, 16),
        BorderSizePixel = 0,
        ZIndex = 8,
    }, parent)
    corner(chip, 6)
    stroke(chip, LINE2, 1)
    text(chip, {
        Text = label, Font = F_UI, TextSize = 10, TextColor3 = WHITE,
        Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -24, 1, 0), ZIndex = 8,
    })
    text(chip, {
        Text = "▾", Font = F_UI, TextSize = 9, TextColor3 = Color3.fromRGB(130, 130, 136),
        Position = UDim2.new(1, -16, 0, 0), Size = UDim2.fromOffset(12, 21),
        TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 8,
    })
    return chip
end

local function cardToggleRow(label, order, default)
    local r = new("Frame", {
        Size = UDim2.new(1, 0, 0, 25),
        BackgroundTransparency = 1,
        LayoutOrder = order,
        ZIndex = 8,
    }, body)
    text(r, { Text = label, Font = F_BOLD, TextSize = 11, TextColor3 = WHITE, Size = UDim2.new(1, -40, 1, 0), ZIndex = 8 })

    local sw = new("Frame", {
        Size = UDim2.fromOffset(30, 16),
        Position = UDim2.new(1, -30, 0.5, -8),
        BackgroundColor3 = default and WHITE or Color3.fromRGB(42, 42, 46),
        BorderSizePixel = 0,
        ZIndex = 8,
    }, r)
    pill(sw)
    local knob = new("Frame", {
        Size = UDim2.fromOffset(12, 12),
        Position = default and UDim2.fromOffset(16, 2) or UDim2.fromOffset(2, 2),
        BackgroundColor3 = default and BLACK or Color3.fromRGB(110, 110, 116),
        BorderSizePixel = 0,
        ZIndex = 9,
    }, sw)
    pill(knob)

    local on = default and true or false
    local btn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 10 }, sw)
    btn.MouseButton1Click:Connect(function()
        on = not on
        Tween:Create(sw, TweenInfo.new(0.22), { BackgroundColor3 = on and WHITE or Color3.fromRGB(42, 42, 46) }):Play()
        Tween:Create(knob, TweenInfo.new(0.26, Enum.EasingStyle.Quad), {
            Position = on and UDim2.fromOffset(16, 2) or UDim2.fromOffset(2, 2),
            BackgroundColor3 = on and BLACK or Color3.fromRGB(110, 110, 116),
        }):Play()
    end)
    return r
end

local function cardSlider(label, value, min, max, order)
    local box = new("Frame", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundTransparency = 1,
        LayoutOrder = order,
        ZIndex = 8,
    }, body)

    text(box, { Text = label, Font = F_BOLD, TextSize = 11, TextColor3 = WHITE, Size = UDim2.new(1, -60, 0, 16), ZIndex = 8 })

    local vbox = new("Frame", {
        Size = UDim2.fromOffset(52, 20),
        Position = UDim2.new(1, -52, 0, 0),
        BackgroundColor3 = Color3.fromRGB(13, 13, 16),
        BorderSizePixel = 0,
        ZIndex = 8,
    }, box)
    corner(vbox, 5)
    stroke(vbox, LINE, 1)
    local vtext = text(vbox, {
        Text = tostring(value), Font = F_UI, TextSize = 10.5, TextColor3 = WHITE,
        Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 8,
    })

    local track = new("Frame", {
        Size = UDim2.new(1, -66, 0, 2),
        Position = UDim2.fromOffset(0, 27),
        BackgroundColor3 = Color3.fromRGB(42, 42, 46),
        BorderSizePixel = 0,
        ZIndex = 8,
    }, box)
    pill(track)

    local frac = (value - min) / (max - min)
    local fill = new("Frame", {
        Size = UDim2.new(frac, 0, 1, 0),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
        ZIndex = 9,
    }, track)
    pill(fill)

    local knob = new("Frame", {
        Size = UDim2.fromOffset(8, 8),
        Position = UDim2.new(frac, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
        ZIndex = 10,
    }, track)
    pill(knob)

    local dragging = false
    local function apply(px)
        local abs = track.AbsolutePosition.X
        local w = math.max(track.AbsoluteSize.X, 1)
        local f = math.clamp((px - abs) / w, 0, 1)
        fill.Size = UDim2.new(f, 0, 1, 0)
        knob.Position = UDim2.new(f, 0, 0.5, 0)
        local v = min + (max - min) * f
        local shown = (max - min) < 10 and string.format("%.2f", v) or tostring(math.floor(v + 0.5))
        vtext.Text = shown
    end

    local hit = new("TextButton", {
        Size = UDim2.new(1, -66, 0, 18),
        Position = UDim2.fromOffset(0, 19),
        BackgroundTransparency = 1,
        Text = "",
        ZIndex = 11,
    }, box)

    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            apply(input.Position.X)
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            apply(input.Position.X)
        end
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)

    return box
end

local function renderCard(name)
    clearBody()
    local data = MODULE_DATA[name] or DEFAULT_DATA
    local order = 0
    local function next()
        order = order + 1
        return order
    end

    cardDesc(data.desc)
    cardField("filter 21 options", next())

    local modeRow = cardRow("break mode", next())
    cardChip(modeRow, data.mode)

    local closest = cardRow("closest break", next())
    do
        local sw = new("Frame", {
            Size = UDim2.fromOffset(30, 16),
            Position = UDim2.new(1, -30, 0.5, -8),
            BackgroundColor3 = Color3.fromRGB(42, 42, 46),
            BorderSizePixel = 0,
            ZIndex = 8,
        }, closest)
        pill(sw)
        local knob = new("Frame", {
            Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(2, 2),
            BackgroundColor3 = Color3.fromRGB(110, 110, 116), BorderSizePixel = 0, ZIndex = 9,
        }, sw)
        pill(knob)
        local on = false
        new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 10 }, sw)
            .MouseButton1Click:Connect(function()
                on = not on
                Tween:Create(sw, TweenInfo.new(0.22), { BackgroundColor3 = on and WHITE or Color3.fromRGB(42, 42, 46) }):Play()
                Tween:Create(knob, TweenInfo.new(0.26, Enum.EasingStyle.Quad), {
                    Position = on and UDim2.fromOffset(16, 2) or UDim2.fromOffset(2, 2),
                    BackgroundColor3 = on and BLACK or Color3.fromRGB(110, 110, 116),
                }):Play()
            end)
    end

    for _, s in ipairs(data.sliders) do
        cardSlider(s[1], s[2], s[3], s[4], next())
    end

    -- custom + add
    local customRow = new("Frame", {
        Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1,
        LayoutOrder = next(), ZIndex = 8,
    }, body)
    local cf = new("TextBox", {
        Size = UDim2.new(1, -52, 1, 0),
        BackgroundColor3 = Color3.fromRGB(10, 10, 12),
        BorderSizePixel = 0, Text = "", Font = F_UI, TextSize = 10, TextColor3 = WHITE,
        TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ZIndex = 8,
    }, customRow)
    corner(cf, 6); stroke(cf, LINE, 1)
    new("UIPadding", { PaddingLeft = UDim.new(0, 10) }, cf)
    local add = new("TextButton", {
        Size = UDim2.fromOffset(44, 24),
        Position = UDim2.new(1, -44, 0, 0),
        BackgroundColor3 = Color3.fromRGB(13, 13, 16),
        BorderSizePixel = 0, Text = "add", Font = F_UI, TextSize = 10,
        TextColor3 = WHITE, ZIndex = 8,
    }, customRow)
    corner(add, 6); stroke(add, LINE2, 1)

    for _, t in ipairs(data.toggles) do
        cardToggleRow(t, next(), true)
    end
end

local cardFoot = new("Frame", {
    Size = UDim2.new(1, 0, 0, 46),
    Position = UDim2.new(0, 0, 1, -46),
    BackgroundColor3 = Color3.fromRGB(0, 0, 0),
    BorderSizePixel = 0,
    ZIndex = 8,
}, card)
new("Frame", {
    Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(60, 60, 66),
    BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 9,
}, cardFoot)
text(cardFoot, {
    Text = "keybind", Font = F_UI, TextSize = 10, TextColor3 = Color3.fromRGB(120, 120, 126),
    Position = UDim2.fromOffset(16, 0), Size = UDim2.fromOffset(80, 46), ZIndex = 8,
})

local function footPill(label, x)
    local p = new("Frame", {
        Size = UDim2.fromOffset(52, 20),
        Position = UDim2.new(1, x, 0.5, -10),
        BackgroundColor3 = Color3.fromRGB(13, 13, 16),
        BorderSizePixel = 0,
        ZIndex = 8,
    }, cardFoot)
    pill(p); stroke(p, LINE2, 1)
    text(p, {
        Text = label, Font = F_UI, TextSize = 9.5, TextColor3 = WHITE,
        Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 8,
    })
end
footPill("none", -120)
footPill("reset", -60)

-----------------------------------------------------------------------------
-- behaviour
-----------------------------------------------------------------------------
selectPath = function(i)
    if PATHS[i].title == "quit" then
        if _G.RPBRC_ORBIT_UNLOAD then _G.RPBRC_ORBIT_UNLOAD() end
        return
    end
    state.path = i
    capTitle.Text = PATHS[i].title
    capSub.Text = ("animal path · %d modules · 0 enabled"):format(#MODULES)

    for j, orb in ipairs(orbNodes) do
        local on = (j == i)
        local size = on and 1.14 or 1
        Tween:Create(orb, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {
            Size = UDim2.fromOffset(34 * size, 38 * size),
        }):Play()
        local lbl = labelNodes[j]
        local t = lbl:FindFirstChildWhichIsA("TextLabel")
        if t then t.TextColor3 = on and WHITE or Color3.fromRGB(170, 170, 175) end
    end
end

openModule = function(name)
    state.module = name
    local data = MODULE_DATA[name] or DEFAULT_DATA
    cardTitle.Text = name
    cardMeta.Text = ("%s · unknown"):format(PATHS[state.path].title)
    card.Visible = true
    card.Position = UDim2.fromOffset(1245 + 40, 74)
    card.BackgroundTransparency = 0
    Tween:Create(card, TweenInfo.new(0.32, Enum.EasingStyle.Quint), {
        Position = UDim2.fromOffset(1245, 74),
    }):Play()
    renderCard(name)
    paintSelection()
    local _ = data
end

-----------------------------------------------------------------------------
-- keys
-----------------------------------------------------------------------------
UIS.InputBegan:Connect(function(input, processed)
    if processed then return end
    local code = input.KeyCode
    if code == Enum.KeyCode.F9 then
        state.hidden = not state.hidden
        root.Visible = not state.hidden
    elseif code == Enum.KeyCode.Escape then
        card.Visible = false
    elseif code == Enum.KeyCode.Slash then
        searchInput:CaptureFocus()
    else
        local n = ({ [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3,
                     [Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5 })[code]
        if n then selectPath(n) end
    end
end)

searchInput:GetPropertyChangedSignal("Text"):Connect(function()
    local q = searchInput.Text:lower()
    for i, row in ipairs(rowNodes) do
        local lbl = row:FindFirstChildWhichIsA("TextLabel")
        if lbl then
            row.Visible = (q == "" or MODULES[i]:lower():find(q, 1, true) ~= nil)
        end
    end
end)

-----------------------------------------------------------------------------
-- boot
-----------------------------------------------------------------------------
buildRows()
renderCard(state.module)
capTitle.Text = PATHS[state.path].title
card.Visible = true

local okBuild, buildErr = pcall(function()
    buildRows()
    renderCard(state.module)
    capTitle.Text = PATHS[state.path].title
    card.Visible = true
end)
if not okBuild then
    warn("[RPBRC orbit] build failed: " .. tostring(buildErr))
end

local vp = viewport()
print(("[RPBRC orbit] ready · parent=%s · viewport=%dx%d · scale=%.2f · rows=%d")
    :format(tostring(gui.Parent and gui.Parent.Name), vp.X, vp.Y, scale.Scale, #rowNodes))

pcall(function()
    game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "RPBRC orbit", Text = "Loaded — F9 toggles the menu", Duration = 4,
    })
end)

local function unload()
    pcall(function() gui:Destroy() end)
    _G.RPBRC_ORBIT_UNLOAD = nil
end
_G.RPBRC_ORBIT_UNLOAD = unload
