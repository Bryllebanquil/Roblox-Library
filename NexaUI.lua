--[[
╔══════════════════════════════════════════════════════════════╗
║                    NexaUI  v1.0.0                           ║
║            Roblox Polymorphic GUI Library                   ║
║                                                              ║
║  Styles  :  "glass"  |  "liquid"  |  "neu"                 ║
║  Components: Button, Toggle, Slider, ProgressBar,           ║
║              Dropdown, Tabs, Notify, Window                  ║
║                                                              ║
║  Usage:                                                      ║
║    local NexaUI = require(path.to.NexaUI)                   ║
║    local UI = NexaUI.new(game.Players.LocalPlayer           ║
║                              .PlayerGui)                     ║
║    UI:setStyle("glass")                                      ║
║    UI:setAccent(Color3.fromHex("00E5A0"))                   ║
║    local btn = UI:Button({ ... })                           ║
╚══════════════════════════════════════════════════════════════╝
]]

-- ─────────────────────────────────────────────────────────────
--  MODULE
-- ─────────────────────────────────────────────────────────────
local NexaUI   = {}
NexaUI.__index = NexaUI
NexaUI.Version = "1.0.0"

-- ─────────────────────────────────────────────────────────────
--  SERVICES
-- ─────────────────────────────────────────────────────────────
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService       = game:GetService("RunService")
local Debris           = game:GetService("Debris")

-- ─────────────────────────────────────────────────────────────
--  SOUND IDs
--  Replace these with your own uploaded Roblox audio asset IDs.
--  Default IDs below are public Roblox sounds.
-- ─────────────────────────────────────────────────────────────
local SFX = {
    click   = "rbxassetid://6895079853",
    hover   = "rbxassetid://6026984224",
    toggle  = "rbxassetid://4590662766",
    slide   = "rbxassetid://4590662766",
    open    = "rbxassetid://6026984224",
    notify  = "rbxassetid://9119713951",
    load    = "rbxassetid://9119713951",
}

-- ─────────────────────────────────────────────────────────────
--  INTERNAL HELPERS
-- ─────────────────────────────────────────────────────────────

--- Create and play a short fire-and-forget Sound
local function playSound(parent, id, volume, pitch)
    if not parent or not parent.Parent then return end
    local s       = Instance.new("Sound")
    s.SoundId     = id
    s.Volume      = volume  or 0.45
    s.PlaybackSpeed = pitch or 1
    s.Parent      = parent
    s:Play()
    Debris:AddItem(s, 4)
end

--- Tween wrapper
local function tw(obj, props, dur, style, dir)
    local info = TweenInfo.new(
        dur   or 0.22,
        style or Enum.EasingStyle.Quart,
        dir   or Enum.EasingDirection.Out
    )
    local t = TweenService:Create(obj, info, props)
    t:Play()
    return t
end

--- Instance factory
local function make(class, props, parent)
    local inst = Instance.new(class)
    for k, v in pairs(props) do
        inst[k] = v
    end
    if parent then inst.Parent = parent end
    return inst
end

--- UICorner shorthand
local function corner(parent, radius)
    return make("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, parent)
end

--- UIStroke shorthand
local function stroke(parent, color, transp, thick)
    return make("UIStroke", {
        Color              = color  or Color3.new(1, 1, 1),
        Transparency       = transp or 0.80,
        Thickness          = thick  or 1.5,
        ApplyStrokeMode    = Enum.ApplyStrokeMode.Border,
    }, parent)
end

--- UIGradient shorthand
local function gradient(parent, colorSeq, rotation)
    return make("UIGradient", {
        Color    = colorSeq,
        Rotation = rotation or 0,
    }, parent)
end

--- Clamp helper
local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

-- ─────────────────────────────────────────────────────────────
--  DEFAULT CONFIG
-- ─────────────────────────────────────────────────────────────
local function defaultConfig()
    return {
        style                  = "glass",
        accent                 = Color3.fromRGB(0, 229, 160),
        underline              = Color3.fromRGB(0, 229, 160),
        textColor              = Color3.fromRGB(232, 232, 240),
        mutedColor             = Color3.fromRGB(107, 107, 128),
        radius                 = 12,
        borderWidth            = 1.5,
        sound                  = true,
        -- Glass
        glassTransparency      = 0.82,
        glassHoverTransparency = 0.70,
        glassBorderTransparency= 0.72,
        -- Neumorphism
        neuBg                  = Color3.fromRGB(42, 42, 53),
        neuDark                = Color3.fromRGB(20, 20, 28),
        neuLight               = Color3.fromRGB(62, 62, 76),
        -- Liquid
        liquidBorderTransp     = 0.55,
    }
end

-- ─────────────────────────────────────────────────────────────
--  STYLE APPLIER – returns per-style values for a given config
-- ─────────────────────────────────────────────────────────────
local function styleVals(cfg, hovered)
    local s = cfg.style
    local a = cfg.accent

    if s == "glass" then
        return {
            bgColor     = Color3.new(1, 1, 1),
            bgTransp    = hovered and cfg.glassHoverTransparency or cfg.glassTransparency,
            bColor      = Color3.new(1, 1, 1),
            bTransp     = cfg.glassBorderTransparency,
        }
    elseif s == "neu" then
        return {
            bgColor     = cfg.neuBg,
            bgTransp    = 0,
            bColor      = cfg.neuLight,
            bTransp     = 0.60,
        }
    else -- liquid
        return {
            bgColor     = a,
            bgTransp    = hovered and 0.74 or 0.86,
            bColor      = a,
            bTransp     = cfg.liquidBorderTransp,
        }
    end
end

-- ─────────────────────────────────────────────────────────────
--  CONSTRUCTOR
-- ─────────────────────────────────────────────────────────────
function NexaUI.new(guiParent)
    local self      = setmetatable({}, NexaUI)
    self._cfg       = defaultConfig()
    self._widgets   = {}

    -- Create ScreenGui
    if guiParent:IsA("ScreenGui") then
        self._gui = guiParent
    else
        self._gui = make("ScreenGui", {
            Name              = "NexaUI",
            ResetOnSpawn      = false,
            ZIndexBehavior    = Enum.ZIndexBehavior.Sibling,
            IgnoreGuiInset    = false,
        }, guiParent)
    end

    -- Sound holder (keeps fire-and-forget sounds alive)
    self._sfxHolder = make("Folder", { Name = "_sfx" }, self._gui)

    -- Show loading screen immediately
    self:_loadingScreen()

    return self
end

-- ─────────────────────────────────────────────────────────────
--  LOADING SCREEN
-- ─────────────────────────────────────────────────────────────
function NexaUI:_loadingScreen()
    local cfg = self._cfg

    -- Full-screen overlay
    local overlay = make("Frame", {
        Name                = "NexaUI_Loading",
        Size                = UDim2.new(1, 0, 1, 0),
        BackgroundColor3    = Color3.fromRGB(6, 6, 12),
        BackgroundTransparency = 0,
        ZIndex              = 9999,
    }, self._gui)

    -- Radial glow behind logo
    local glow = make("Frame", {
        Size                = UDim2.new(0, 340, 0, 340),
        Position            = UDim2.new(0.5, -170, 0.5, -210),
        BackgroundColor3    = cfg.accent,
        BackgroundTransparency = 0.91,
        ZIndex              = 9999,
    }, overlay)
    corner(glow, 170)

    -- Pulsing inner glow
    local innerGlow = make("Frame", {
        Size                = UDim2.new(0, 160, 0, 160),
        Position            = UDim2.new(0.5, -80, 0.5, -130),
        BackgroundColor3    = cfg.accent,
        BackgroundTransparency = 0.84,
        ZIndex              = 10000,
    }, overlay)
    corner(innerGlow, 80)

    -- Logo text
    local logo = make("TextLabel", {
        Size                = UDim2.new(0, 280, 0, 70),
        Position            = UDim2.new(0.5, -140, 0.5, -90),
        BackgroundTransparency = 1,
        Text                = "NexaUI",
        TextColor3          = cfg.accent,
        TextScaled          = true,
        Font                = Enum.Font.GothamBold,
        ZIndex              = 10001,
    }, overlay)

    -- Tagline
    local tag = make("TextLabel", {
        Size                = UDim2.new(0, 280, 0, 20),
        Position            = UDim2.new(0.5, -140, 0.5, -18),
        BackgroundTransparency = 1,
        Text                = "ROBLOX  ·  INTERFACE  ·  SYSTEM",
        TextColor3          = cfg.mutedColor,
        TextSize            = 11,
        Font                = Enum.Font.GothamSemibold,
        TextTransparency    = 0.25,
        ZIndex              = 10001,
    }, overlay)

    -- Progress track
    local track = make("Frame", {
        Size                = UDim2.new(0, 240, 0, 3),
        Position            = UDim2.new(0.5, -120, 0.5, 22),
        BackgroundColor3    = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.91,
        ZIndex              = 10001,
    }, overlay)
    corner(track, 2)

    -- Progress fill (animated)
    local fill = make("Frame", {
        Size                = UDim2.new(0, 0, 1, 0),
        BackgroundColor3    = cfg.accent,
        ZIndex              = 10002,
    }, track)
    corner(fill, 2)

    -- Version label
    make("TextLabel", {
        Size                = UDim2.new(0, 120, 0, 18),
        Position            = UDim2.new(0.5, -60, 0.5, 38),
        BackgroundTransparency = 1,
        Text                = "v" .. NexaUI.Version,
        TextColor3          = cfg.mutedColor,
        TextSize            = 11,
        Font                = Enum.Font.Gotham,
        TextTransparency    = 0.5,
        ZIndex              = 10001,
    }, overlay)

    -- Floating particles
    for i = 1, 18 do
        local sz  = math.random(3, 7)
        local dot = make("Frame", {
            Size                = UDim2.new(0, sz, 0, sz),
            Position            = UDim2.new(math.random() * 0.9 + 0.05, 0, math.random() * 0.9 + 0.05, 0),
            BackgroundColor3    = cfg.accent,
            BackgroundTransparency = math.random(60, 85) / 100,
            ZIndex              = 9999,
        }, overlay)
        corner(dot, sz)

        -- Each particle drifts randomly
        task.spawn(function()
            while dot and dot.Parent do
                local tx = math.random(5, 95) / 100
                local ty = math.random(5, 95) / 100
                tw(dot, {
                    Position            = UDim2.new(tx, 0, ty, 0),
                    BackgroundTransparency = math.random(55, 88) / 100,
                }, math.random(18, 35) / 10, Enum.EasingStyle.Sine)
                task.wait(math.random(18, 35) / 10)
            end
        end)
    end

    -- Logo entrance animation (scale from zero)
    logo.TextTransparency    = 1
    tag.TextTransparency     = 1
    glow.BackgroundTransparency = 1
    innerGlow.BackgroundTransparency = 1

    task.spawn(function()
        -- Play load sound
        if cfg.sound then
            playSound(self._sfxHolder, SFX.load, 0.28, 0.85)
        end

        task.wait(0.15)

        -- Fade in glow
        tw(glow,      { BackgroundTransparency = 0.91 }, 0.6, Enum.EasingStyle.Sine)
        tw(innerGlow, { BackgroundTransparency = 0.84 }, 0.5, Enum.EasingStyle.Sine)

        task.wait(0.1)
        tw(logo, { TextTransparency = 0 }, 0.45, Enum.EasingStyle.Quart)
        task.wait(0.25)
        tw(tag,  { TextTransparency = 0.25 }, 0.4, Enum.EasingStyle.Quart)

        -- Progress bar fill over ~1.8 s
        task.wait(0.1)
        tw(fill, { Size = UDim2.new(1, 0, 1, 0) }, 1.8, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)

        -- Pulse the inner glow a couple of times
        task.wait(0.6)
        tw(innerGlow, { BackgroundTransparency = 0.76 }, 0.4, Enum.EasingStyle.Sine)
        task.wait(0.4)
        tw(innerGlow, { BackgroundTransparency = 0.84 }, 0.4, Enum.EasingStyle.Sine)
        task.wait(0.4)
        tw(innerGlow, { BackgroundTransparency = 0.76 }, 0.3, Enum.EasingStyle.Sine)
        task.wait(0.3)
        tw(innerGlow, { BackgroundTransparency = 0.84 }, 0.3, Enum.EasingStyle.Sine)

        -- Wait until progress finishes then fade out overlay
        task.wait(0.5)

        tw(overlay, { BackgroundTransparency = 1 }, 0.55, Enum.EasingStyle.Quart)
        for _, d in ipairs(overlay:GetDescendants()) do
            if d:IsA("TextLabel") then
                tw(d, { TextTransparency = 1 }, 0.45, Enum.EasingStyle.Quart)
            elseif d:IsA("Frame") then
                tw(d, { BackgroundTransparency = 1 }, 0.45, Enum.EasingStyle.Quart)
            end
        end

        task.wait(0.6)
        overlay:Destroy()
    end)
end

-- ─────────────────────────────────────────────────────────────
--  STYLE-CHANGE BROADCASTING
-- ─────────────────────────────────────────────────────────────
function NexaUI:_broadcast()
    local cfg = self._cfg
    for _, w in ipairs(self._widgets) do
        if w._refresh then
            w._refresh(cfg)
        end
    end
end

-- ─────────────────────────────────────────────────────────────
--  PUBLIC CONFIG API
-- ─────────────────────────────────────────────────────────────

--- Switch the active style.  All existing widgets update instantly.
--- @param s string  "glass" | "liquid" | "neu"
function NexaUI:setStyle(s)
    assert(s == "glass" or s == "liquid" or s == "neu",
        "[NexaUI] setStyle: must be 'glass', 'liquid', or 'neu'")
    self._cfg.style = s
    self:_broadcast()
end

function NexaUI:getStyle()       return self._cfg.style       end
function NexaUI:getConfig()
    local t = {}
    for k, v in pairs(self._cfg) do t[k] = v end
    return t
end

--- @param c Color3
function NexaUI:setAccent(c)         self._cfg.accent = c;       self:_broadcast() end
function NexaUI:setUnderline(c)      self._cfg.underline = c;    self:_broadcast() end
function NexaUI:setTextColor(c)      self._cfg.textColor = c;    self:_broadcast() end
function NexaUI:setMutedColor(c)     self._cfg.mutedColor = c;   self:_broadcast() end

--- @param v number  0–50
function NexaUI:setRadius(v)         self._cfg.radius = clamp(v, 0, 50); self:_broadcast() end
--- @param v number  0.5–5
function NexaUI:setBorderWidth(v)    self._cfg.borderWidth = clamp(v, 0.5, 5); self:_broadcast() end
--- @param b boolean
function NexaUI:setSound(b)          self._cfg.sound = b ~= false end

-- Glass tweaks
function NexaUI:setGlassTransparency(v)      self._cfg.glassTransparency = clamp(v,0,1);       self:_broadcast() end
function NexaUI:setGlassHoverTransparency(v) self._cfg.glassHoverTransparency = clamp(v,0,1);  self:_broadcast() end
function NexaUI:setGlassBorderTransparency(v)self._cfg.glassBorderTransparency = clamp(v,0,1); self:_broadcast() end

-- Neumorphism tweaks
function NexaUI:setNeuBackground(c)  self._cfg.neuBg    = c; self:_broadcast() end
function NexaUI:setNeuDarkShadow(c)  self._cfg.neuDark  = c; self:_broadcast() end
function NexaUI:setNeuLightShadow(c) self._cfg.neuLight = c; self:_broadcast() end

-- Liquid tweaks
function NexaUI:setLiquidBorderTransparency(v) self._cfg.liquidBorderTransp = clamp(v,0,1); self:_broadcast() end

--- Apply a whole settings table at once
--- @param t table  { style, accent, radius, ... }
function NexaUI:applySettings(t)
    if t.style              then self._cfg.style              = t.style              end
    if t.accent             then self._cfg.accent             = t.accent             end
    if t.underline          then self._cfg.underline          = t.underline          end
    if t.textColor          then self._cfg.textColor          = t.textColor          end
    if t.mutedColor         then self._cfg.mutedColor         = t.mutedColor         end
    if t.radius             then self._cfg.radius             = clamp(t.radius,0,50) end
    if t.borderWidth        then self._cfg.borderWidth        = clamp(t.borderWidth,0.5,5) end
    if t.sound              ~= nil then self._cfg.sound       = t.sound              end
    if t.glassTransparency  then self._cfg.glassTransparency  = t.glassTransparency  end
    if t.neuBg              then self._cfg.neuBg              = t.neuBg              end
    if t.liquidBorderTransp then self._cfg.liquidBorderTransp = t.liquidBorderTransp end
    self:_broadcast()
end

-- ─────────────────────────────────────────────────────────────
--  WIDGET MANAGEMENT
-- ─────────────────────────────────────────────────────────────
function NexaUI:remove(widget)
    for i, w in ipairs(self._widgets) do
        if w == widget then
            table.remove(self._widgets, i)
            local root = w.frame or w.container
            if root then root:Destroy() end
            return true
        end
    end
    return false
end

function NexaUI:clear()
    for _, w in ipairs(self._widgets) do
        local root = w.frame or w.container
        if root then root:Destroy() end
    end
    self._widgets = {}
end

function NexaUI:destroy()
    self._gui:Destroy()
end

-- ─────────────────────────────────────────────────────────────
--  ██████╗ ██╗   ██╗████████╗████████╗ ██████╗ ███╗   ██╗
--  ██╔══██╗██║   ██║╚══██╔══╝╚══██╔══╝██╔═══██╗████╗  ██║
--  ██████╔╝██║   ██║   ██║      ██║   ██║   ██║██╔██╗ ██║
--  ██╔══██╗██║   ██║   ██║      ██║   ██║   ██║██║╚██╗██║
--  ██████╔╝╚██████╔╝   ██║      ██║   ╚██████╔╝██║ ╚████║
--  ╚═════╝  ╚═════╝    ╚═╝      ╚═╝    ╚═════╝ ╚═╝  ╚═══╝
-- ─────────────────────────────────────────────────────────────
--- @param opts table
--- opts.parent    Instance    Where to place the button
--- opts.text      string      Button label
--- opts.bstyle    string      "default" | "primary" | "danger"
--- opts.size      UDim2
--- opts.position  UDim2
--- opts.onClick   function(widget)
--- opts.disabled  boolean
function NexaUI:Button(opts)
    opts = opts or {}
    local cfg      = self._cfg
    local parent   = opts.parent   or self._gui
    local text     = opts.text     or "Button"
    local bstyle   = opts.bstyle   or "default"
    local sz       = opts.size     or UDim2.new(0, 140, 0, 42)
    local pos      = opts.position or UDim2.new(0, 0, 0, 0)
    local onClick  = opts.onClick
    local disabled = opts.disabled or false

    -- ── Frame ──────────────────────────────────────────────
    local frame = make("TextButton", {
        Name                = "NexaBtn",
        Size                = sz,
        Position            = pos,
        BackgroundColor3    = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.85,
        Text                = "",
        AutoButtonColor     = false,
        ClipsDescendants    = true,
    }, parent)

    local btnCorner = corner(frame, cfg.radius)
    local btnStroke = stroke(frame, Color3.new(1,1,1), 0.78, cfg.borderWidth)

    -- Label
    local label = make("TextLabel", {
        Name                = "Label",
        Size                = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text                = text,
        TextColor3          = cfg.textColor,
        TextSize            = 14,
        Font                = Enum.Font.GothamSemibold,
        ZIndex              = frame.ZIndex + 1,
    }, frame)

    -- Ripple holder
    local rippleHolder = make("Frame", {
        Name                = "Ripples",
        Size                = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        ClipsDescendants    = true,
        ZIndex              = frame.ZIndex,
    }, frame)
    corner(rippleHolder, cfg.radius)

    -- ── Widget table ───────────────────────────────────────
    local widget = {
        frame    = frame,
        _type    = "button",
        _bstyle  = bstyle,
        disabled = disabled,
    }

    -- ── Colour resolver ────────────────────────────────────
    local function resolveColors(c, hovered)
        local sv = styleVals(c, hovered)
        local acR, acG, acB = c.accent.R, c.accent.G, c.accent.B

        if bstyle == "primary" then
            sv.bgColor  = c.accent
            sv.bgTransp = hovered and 0.62 or 0.74
            sv.bColor   = c.accent
            sv.bTransp  = 0.35
        elseif bstyle == "danger" then
            local red   = Color3.fromRGB(255, 72, 72)
            sv.bgColor  = red
            sv.bgTransp = hovered and 0.62 or 0.74
            sv.bColor   = red
            sv.bTransp  = 0.35
        end
        return sv
    end

    -- ── Refresh (called on style change) ───────────────────
    local function refresh(c)
        local sv  = resolveColors(c, false)
        local r   = c.style == "liquid" and math.max(c.radius, 20) or c.radius
        btnCorner.CornerRadius = UDim.new(0, r)
        corner(rippleHolder, r)
        btnStroke.Thickness = c.borderWidth
        frame.BackgroundColor3    = sv.bgColor
        frame.BackgroundTransparency = sv.bgTransp
        btnStroke.Color        = sv.bColor
        btnStroke.Transparency = sv.bTransp

        label.TextColor3 = bstyle == "primary" and c.accent
                        or bstyle == "danger"   and Color3.fromRGB(255, 90, 90)
                        or c.textColor
        label.TextTransparency = disabled and 0.45 or 0
    end

    widget._refresh = refresh
    refresh(cfg)

    -- ── Ripple ─────────────────────────────────────────────
    local function spawnRipple(x, y)
        local ap  = frame.AbsolutePosition
        local as  = frame.AbsoluteSize
        local rx  = x - ap.X
        local ry  = y - ap.Y
        local maxD= math.max(as.X, as.Y) * 2.2

        local rip = make("Frame", {
            Size                = UDim2.new(0, 0, 0, 0),
            Position            = UDim2.new(0, rx, 0, ry),
            AnchorPoint         = Vector2.new(0.5, 0.5),
            BackgroundColor3    = Color3.new(1, 1, 1),
            BackgroundTransparency = 0.62,
            ZIndex              = frame.ZIndex + 3,
        }, rippleHolder)
        corner(rip, 9999)

        tw(rip, {
            Size                = UDim2.new(0, maxD, 0, maxD),
            BackgroundTransparency = 1,
        }, 0.5, Enum.EasingStyle.Quart)
        task.delay(0.5, function() rip:Destroy() end)
    end

    -- ── Input ──────────────────────────────────────────────
    frame.MouseEnter:Connect(function()
        if widget.disabled then return end
        local sv = resolveColors(self._cfg, true)
        tw(frame, { BackgroundTransparency = sv.bgTransp }, 0.14)
        if self._cfg.sound then
            playSound(self._sfxHolder, SFX.hover, 0.14, 1.5)
        end
    end)

    frame.MouseLeave:Connect(function()
        refresh(self._cfg)
    end)

    frame.MouseButton1Down:Connect(function(x, y)
        if widget.disabled then return end
        tw(frame, { Size = UDim2.new(sz.X.Scale, sz.X.Offset - 2,
                                      sz.Y.Scale, sz.Y.Offset - 2) }, 0.07)
        spawnRipple(x, y)
    end)

    frame.MouseButton1Up:Connect(function()
        if widget.disabled then return end
        tw(frame, { Size = sz }, 0.14, Enum.EasingStyle.Back)
    end)

    frame.MouseButton1Click:Connect(function()
        if widget.disabled then return end
        if self._cfg.sound then playSound(self._sfxHolder, SFX.click, 0.40, 1) end
        if onClick then onClick(widget) end
    end)

    -- ── API ────────────────────────────────────────────────
    function widget:setText(t)  label.Text = t  end
    function widget:setDisabled(b)
        self.disabled = b
        refresh(self._refresh and self._refresh or self._cfg)
    end

    table.insert(self._widgets, widget)
    return widget
end

-- ─────────────────────────────────────────────────────────────
--  TOGGLE
-- ─────────────────────────────────────────────────────────────
--- @param opts table
--- opts.parent, opts.position, opts.label string,
--- opts.value boolean, opts.onToggle function(widget, value)
function NexaUI:Toggle(opts)
    opts = opts or {}
    local cfg      = self._cfg
    local parent   = opts.parent   or self._gui
    local label    = opts.label    or ""
    local value    = opts.value    ~= nil and opts.value or false
    local pos      = opts.position or UDim2.new(0, 0, 0, 0)
    local onToggle = opts.onToggle

    local TRACK_W, TRACK_H = 52, 28

    local container = make("Frame", {
        Name                = "NexaToggle",
        Size                = UDim2.new(0, TRACK_W + (#label > 0 and 90 or 0), 0, TRACK_H),
        Position            = pos,
        BackgroundTransparency = 1,
    }, parent)

    local track = make("TextButton", {
        Name                = "Track",
        Size                = UDim2.new(0, TRACK_W, 0, TRACK_H),
        BackgroundColor3    = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.88,
        Text                = "",
        AutoButtonColor     = false,
    }, container)
    local trackCorner = corner(track, TRACK_H / 2)
    local trackStroke = stroke(track, Color3.new(1,1,1), 0.78, cfg.borderWidth)

    local KNOB_D = TRACK_H - 8
    local knob = make("Frame", {
        Name                = "Knob",
        Size                = UDim2.new(0, KNOB_D, 0, KNOB_D),
        Position            = value
                                and UDim2.new(0, TRACK_W - KNOB_D - 3, 0.5, -KNOB_D/2)
                                or  UDim2.new(0, 3, 0.5, -KNOB_D/2),
        BackgroundColor3    = value and cfg.accent or cfg.textColor,
        ZIndex              = track.ZIndex + 1,
    }, track)
    corner(knob, KNOB_D / 2)

    local labelObj = make("TextLabel", {
        Name                = "Label",
        Size                = UDim2.new(0, 84, 1, 0),
        Position            = UDim2.new(0, TRACK_W + 10, 0, 0),
        BackgroundTransparency = 1,
        Text                = label,
        TextColor3          = cfg.mutedColor,
        TextSize            = 13,
        Font                = Enum.Font.Gotham,
        TextXAlignment      = Enum.TextXAlignment.Left,
    }, container)

    local widget = { container = container, track = track, knob = knob, _type = "toggle", _value = value }

    local function refresh(c)
        local active = widget._value
        local r      = TRACK_H / 2
        trackCorner.CornerRadius = UDim.new(0, r)
        trackStroke.Thickness    = c.borderWidth
        labelObj.TextColor3      = c.mutedColor

        if c.style == "glass" then
            track.BackgroundColor3       = active and c.accent or Color3.new(1,1,1)
            track.BackgroundTransparency = active and 0.68     or 0.88
            trackStroke.Color            = active and c.accent or Color3.new(1,1,1)
            trackStroke.Transparency     = active and 0.38     or 0.78
        elseif c.style == "neu" then
            track.BackgroundColor3       = c.neuBg
            track.BackgroundTransparency = 0
            trackStroke.Color            = active and c.accent or c.neuLight
            trackStroke.Transparency     = active and 0.40     or 0.65
        else -- liquid
            track.BackgroundColor3       = c.accent
            track.BackgroundTransparency = active and 0.70 or 0.88
            trackStroke.Color            = c.accent
            trackStroke.Transparency     = active and 0.30 or c.liquidBorderTransp
        end

        knob.BackgroundColor3 = active and c.accent or c.textColor
    end

    widget._refresh = refresh
    refresh(cfg)

    track.MouseButton1Click:Connect(function()
        widget._value = not widget._value
        local v = widget._value
        tw(knob, {
            Position         = v
                                 and UDim2.new(0, TRACK_W - KNOB_D - 3, 0.5, -KNOB_D/2)
                                 or  UDim2.new(0, 3, 0.5, -KNOB_D/2),
            BackgroundColor3 = v and self._cfg.accent or self._cfg.textColor,
        }, 0.22, Enum.EasingStyle.Back)
        refresh(self._cfg)
        if self._cfg.sound then
            playSound(self._sfxHolder, SFX.toggle, 0.38, v and 1.3 or 0.9)
        end
        if onToggle then onToggle(widget, v) end
    end)

    function widget:getValue()   return self._value end
    function widget:setValue(v)
        self._value = v
        tw(knob, {
            Position = v
                         and UDim2.new(0, TRACK_W - KNOB_D - 3, 0.5, -KNOB_D/2)
                         or  UDim2.new(0, 3, 0.5, -KNOB_D/2),
        }, 0.2, Enum.EasingStyle.Back)
        refresh(self._cfg)
    end

    table.insert(self._widgets, widget)
    return widget
end

-- ─────────────────────────────────────────────────────────────
--  SLIDER
-- ─────────────────────────────────────────────────────────────
--- @param opts table
--- opts.parent, opts.position, opts.size UDim2,
--- opts.min number, opts.max number, opts.value number,
--- opts.showValue boolean, opts.onChange function(widget, value)
function NexaUI:Slider(opts)
    opts = opts or {}
    local cfg       = self._cfg
    local parent    = opts.parent    or self._gui
    local min       = opts.min       or 0
    local max       = opts.max       or 100
    local value     = clamp(opts.value or 50, min, max)
    local sz        = opts.size      or UDim2.new(0, 240, 0, 42)
    local pos       = opts.position  or UDim2.new(0, 0, 0, 0)
    local showVal   = opts.showValue ~= false
    local onChange  = opts.onChange

    local container = make("Frame", {
        Name                = "NexaSlider",
        Size                = sz,
        Position            = pos,
        BackgroundTransparency = 1,
    }, parent)

    local TRACK_H = 5
    local track = make("Frame", {
        Name                = "Track",
        Size                = UDim2.new(1, -24, 0, TRACK_H),
        Position            = UDim2.new(0, 12, 0.5, -TRACK_H/2),
        BackgroundColor3    = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.88,
        ClipsDescendants    = true,
    }, container)
    corner(track, TRACK_H)
    local trackStroke = stroke(track, Color3.new(1,1,1), 0.88, 1)

    local ratio = (value - min) / (max - min)

    local fill = make("Frame", {
        Name                = "Fill",
        Size                = UDim2.new(ratio, 0, 1, 0),
        BackgroundColor3    = cfg.accent,
    }, track)
    corner(fill, TRACK_H)

    local KNOB_R = 9
    local knob = make("Frame", {
        Name                = "Knob",
        Size                = UDim2.new(0, KNOB_R*2, 0, KNOB_R*2),
        Position            = UDim2.new(0, 12 + (sz.X.Offset - 24 - KNOB_R*2) * ratio, 0.5, -KNOB_R),
        BackgroundColor3    = cfg.accent,
    }, container)
    corner(knob, KNOB_R)
    stroke(knob, Color3.new(1,1,1), 0.65, 2)

    local valLabel
    if showVal then
        valLabel = make("TextLabel", {
            Name                = "ValLabel",
            Size                = UDim2.new(0, 38, 0, 18),
            Position            = UDim2.new(1, -36, 0, 2),
            BackgroundTransparency = 1,
            Text                = tostring(math.floor(value)),
            TextColor3          = cfg.accent,
            TextSize            = 12,
            Font                = Enum.Font.GothamBold,
            TextXAlignment      = Enum.TextXAlignment.Right,
        }, container)
    end

    local widget = {
        container = container,
        _value    = value,
        _min      = min,
        _max      = max,
        _dragging = false,
        _type     = "slider",
    }

    local function setVal(v)
        v = clamp(v, min, max)
        widget._value = v
        local r2  = (v - min) / (max - min)
        local tw_  = sz.X.Offset - 24 -- track effective width
        fill.Size     = UDim2.new(r2, 0, 1, 0)
        knob.Position = UDim2.new(0, 12 + (tw_ - KNOB_R*2) * r2, 0.5, -KNOB_R)
        if valLabel then valLabel.Text = tostring(math.floor(v)) end
        if onChange then onChange(widget, v) end
    end

    local function refresh(c)
        fill.BackgroundColor3 = c.accent
        knob.BackgroundColor3 = c.accent
        if valLabel then valLabel.TextColor3 = c.accent end

        if c.style == "glass" then
            track.BackgroundColor3       = Color3.new(1,1,1)
            track.BackgroundTransparency = 0.88
            trackStroke.Color            = Color3.new(1,1,1)
            trackStroke.Transparency     = 0.86
        elseif c.style == "neu" then
            track.BackgroundColor3       = c.neuDark
            track.BackgroundTransparency = 0
            trackStroke.Color            = c.neuLight
            trackStroke.Transparency     = 0.7
        else -- liquid
            track.BackgroundColor3       = c.accent
            track.BackgroundTransparency = 0.88
            trackStroke.Color            = c.accent
            trackStroke.Transparency     = c.liquidBorderTransp
        end
    end

    widget._refresh = refresh
    refresh(cfg)

    -- Drag logic
    track.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then
            widget._dragging = true
            if self._cfg.sound then
                playSound(self._sfxHolder, SFX.slide, 0.20, 1.2)
            end
        end
    end)

    UserInputService.InputChanged:Connect(function(inp)
        if not widget._dragging then return end
        if inp.UserInputType ~= Enum.UserInputType.MouseMovement
        and inp.UserInputType ~= Enum.UserInputType.Touch then return end
        local ap  = track.AbsolutePosition
        local as  = track.AbsoluteSize
        local r2  = clamp((inp.Position.X - ap.X) / as.X, 0, 1)
        setVal(min + r2 * (max - min))
    end)

    UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then
            widget._dragging = false
        end
    end)

    function widget:getValue() return self._value end
    function widget:setValue(v) setVal(v) end

    table.insert(self._widgets, widget)
    return widget
end

-- ─────────────────────────────────────────────────────────────
--  PROGRESS BAR
-- ─────────────────────────────────────────────────────────────
--- @param opts table
--- opts.parent, opts.position, opts.size UDim2,
--- opts.value number (0–1), opts.animated boolean
function NexaUI:ProgressBar(opts)
    opts = opts or {}
    local cfg     = self._cfg
    local parent  = opts.parent   or self._gui
    local value   = clamp(opts.value or 0, 0, 1)
    local sz      = opts.size     or UDim2.new(0, 240, 0, 8)
    local pos     = opts.position or UDim2.new(0, 0, 0, 0)
    local barR    = math.floor(sz.Y.Offset / 2)

    local container = make("Frame", {
        Name                = "NexaProgress",
        Size                = sz,
        Position            = pos,
        BackgroundTransparency = 1,
    }, parent)

    local track = make("Frame", {
        Name                = "Track",
        Size                = UDim2.new(1, 0, 1, 0),
        BackgroundColor3    = Color3.new(1,1,1),
        BackgroundTransparency = 0.88,
        ClipsDescendants    = true,
    }, container)
    local trackCorner = corner(track, barR)

    local fill = make("Frame", {
        Name                = "Fill",
        Size                = UDim2.new(value, 0, 1, 0),
        BackgroundColor3    = cfg.accent,
    }, track)
    corner(fill, barR)

    -- Shimmer
    local shimmer = make("Frame", {
        Name                = "Shimmer",
        Size                = UDim2.new(0.35, 0, 1, 0),
        Position            = UDim2.new(-0.35, 0, 0, 0),
        BackgroundColor3    = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.72,
        ZIndex              = fill.ZIndex + 1,
    }, fill)
    corner(shimmer, barR)

    -- Animate shimmer on loop
    task.spawn(function()
        while container and container.Parent do
            shimmer.Position = UDim2.new(-0.35, 0, 0, 0)
            tw(shimmer, { Position = UDim2.new(1.35, 0, 0, 0) },
               1.6, Enum.EasingStyle.Sine)
            task.wait(2.8)
        end
    end)

    local widget = { container = container, _value = value, _type = "progressbar" }

    local function refresh(c)
        fill.BackgroundColor3       = c.accent
        trackCorner.CornerRadius    = UDim.new(0, barR)

        if c.style == "glass" then
            track.BackgroundColor3       = Color3.new(1,1,1)
            track.BackgroundTransparency = 0.88
        elseif c.style == "neu" then
            track.BackgroundColor3       = c.neuDark
            track.BackgroundTransparency = 0
        else -- liquid
            track.BackgroundColor3       = c.accent
            track.BackgroundTransparency = 0.88
        end
    end

    widget._refresh = refresh
    refresh(cfg)

    function widget:setValue(v, animated)
        self._value = clamp(v, 0, 1)
        if animated ~= false then
            tw(fill, { Size = UDim2.new(self._value, 0, 1, 0) },
               0.45, Enum.EasingStyle.Quart)
        else
            fill.Size = UDim2.new(self._value, 0, 1, 0)
        end
    end
    function widget:getValue() return self._value end

    table.insert(self._widgets, widget)
    return widget
end

-- ─────────────────────────────────────────────────────────────
--  DROPDOWN
-- ─────────────────────────────────────────────────────────────
--- @param opts table
--- opts.parent, opts.position, opts.size UDim2,
--- opts.items table of strings, opts.placeholder string,
--- opts.selected string, opts.onChange function(widget, text, index)
function NexaUI:Dropdown(opts)
    opts = opts or {}
    local cfg         = self._cfg
    local parent      = opts.parent      or self._gui
    local items       = opts.items       or {}
    local placeholder = opts.placeholder or "Select…"
    local selected    = opts.selected    or ""
    local sz          = opts.size        or UDim2.new(0, 220, 0, 42)
    local pos         = opts.position    or UDim2.new(0, 0, 0, 0)
    local onChange    = opts.onChange

    local container = make("Frame", {
        Name                = "NexaDropdown",
        Size                = sz,
        Position            = pos,
        BackgroundTransparency = 1,
        ClipsDescendants    = false,
        ZIndex              = 20,
    }, parent)

    -- ── Main button ────────────────────────────────────────
    local btn = make("TextButton", {
        Name                = "Btn",
        Size                = UDim2.new(1, 0, 1, 0),
        BackgroundColor3    = Color3.new(1,1,1),
        BackgroundTransparency = 0.86,
        Text                = "",
        AutoButtonColor     = false,
        ZIndex              = 20,
    }, container)
    local btnCorner = corner(btn, cfg.radius)
    local btnStroke = stroke(btn, Color3.new(1,1,1), 0.76, cfg.borderWidth)

    local selLabel = make("TextLabel", {
        Name                = "SelLabel",
        Size                = UDim2.new(1, -44, 1, 0),
        Position            = UDim2.new(0, 14, 0, 0),
        BackgroundTransparency = 1,
        Text                = selected ~= "" and selected or placeholder,
        TextColor3          = selected ~= "" and cfg.textColor or cfg.mutedColor,
        TextSize            = 13,
        Font                = Enum.Font.Gotham,
        TextXAlignment      = Enum.TextXAlignment.Left,
        ZIndex              = 21,
    }, btn)

    local arrow = make("TextLabel", {
        Name                = "Arrow",
        Size                = UDim2.new(0, 28, 1, 0),
        Position            = UDim2.new(1, -32, 0, 0),
        BackgroundTransparency = 1,
        Text                = "▾",
        TextColor3          = cfg.mutedColor,
        TextSize            = 15,
        Font                = Enum.Font.GothamBold,
        ZIndex              = 21,
    }, btn)

    -- ── List ───────────────────────────────────────────────
    local listH = math.min(#items * 36 + 8, 188)

    local list = make("Frame", {
        Name                = "List",
        Size                = UDim2.new(1, 0, 0, 0),
        Position            = UDim2.new(0, 0, 1, 6),
        BackgroundColor3    = Color3.fromRGB(18, 18, 26),
        BackgroundTransparency = 0.05,
        ClipsDescendants    = true,
        Visible             = false,
        ZIndex              = 80,
    }, container)
    corner(list, cfg.radius)
    stroke(list, Color3.new(1,1,1), 0.80, cfg.borderWidth)

    make("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding   = UDim.new(0, 2),
    }, list)
    make("UIPadding", {
        PaddingTop    = UDim.new(0, 4),
        PaddingBottom = UDim.new(0, 4),
        PaddingLeft   = UDim.new(0, 4),
        PaddingRight  = UDim.new(0, 4),
    }, list)

    local itemBtns = {}
    local widget   = {
        container = container,
        _selected = selected,
        _items    = items,
        _type     = "dropdown",
    }

    for i, itemText in ipairs(items) do
        local ib = make("TextButton", {
            Name                = "Item_" .. i,
            Size                = UDim2.new(1, 0, 0, 32),
            BackgroundColor3    = cfg.accent,
            BackgroundTransparency = 1,
            Text                = itemText,
            TextColor3          = cfg.textColor,
            TextSize            = 13,
            Font                = Enum.Font.Gotham,
            TextXAlignment      = Enum.TextXAlignment.Left,
            AutoButtonColor     = false,
            LayoutOrder         = i,
            ZIndex              = 81,
        }, list)
        corner(ib, math.max(cfg.radius - 3, 4))
        make("UIPadding", { PaddingLeft = UDim.new(0, 12) }, ib)

        ib.MouseEnter:Connect(function()
            tw(ib, { BackgroundTransparency = 0.84 }, 0.10)
        end)
        ib.MouseLeave:Connect(function()
            tw(ib, { BackgroundTransparency = 1 }, 0.10)
        end)

        ib.MouseButton1Click:Connect(function()
            widget._selected      = itemText
            selLabel.Text         = itemText
            selLabel.TextColor3   = self._cfg.textColor
            -- Close
            tw(list,  { Size = UDim2.new(1, 0, 0, 0) }, 0.14)
            tw(arrow, { Rotation = 0 }, 0.14)
            task.delay(0.14, function() list.Visible = false end)
            if self._cfg.sound then
                playSound(self._sfxHolder, SFX.click, 0.32, 1.1)
            end
            if onChange then onChange(widget, itemText, i) end
        end)

        itemBtns[i] = ib
    end

    -- ── Toggle open/close ──────────────────────────────────
    local isOpen = false
    btn.MouseButton1Click:Connect(function()
        isOpen = not isOpen
        if isOpen then
            list.Visible = true
            list.Size    = UDim2.new(1, 0, 0, 0)
            tw(list,  { Size = UDim2.new(1, 0, 0, listH) }, 0.22, Enum.EasingStyle.Back)
            tw(arrow, { Rotation = 180 }, 0.18)
            if self._cfg.sound then
                playSound(self._sfxHolder, SFX.open, 0.22, 1.3)
            end
        else
            tw(list,  { Size = UDim2.new(1, 0, 0, 0) }, 0.14)
            tw(arrow, { Rotation = 0 }, 0.14)
            task.delay(0.14, function() list.Visible = false end)
        end
    end)

    -- ── Refresh ────────────────────────────────────────────
    local function refresh(c)
        local liqR = math.max(c.radius, 18)
        local r    = c.style == "liquid" and liqR or c.radius
        btnCorner.CornerRadius = UDim.new(0, r)
        btnStroke.Thickness    = c.borderWidth
        selLabel.TextColor3    = widget._selected ~= "" and c.textColor or c.mutedColor
        arrow.TextColor3       = c.mutedColor

        if c.style == "glass" then
            btn.BackgroundColor3       = Color3.new(1,1,1)
            btn.BackgroundTransparency = 0.86
            btnStroke.Color            = Color3.new(1,1,1)
            btnStroke.Transparency     = 0.74
        elseif c.style == "neu" then
            btn.BackgroundColor3       = c.neuBg
            btn.BackgroundTransparency = 0
            btnStroke.Color            = c.neuLight
            btnStroke.Transparency     = 0.62
        else
            btn.BackgroundColor3       = c.accent
            btn.BackgroundTransparency = 0.86
            btnStroke.Color            = c.accent
            btnStroke.Transparency     = c.liquidBorderTransp
        end

        for _, ib in ipairs(itemBtns) do
            ib.TextColor3          = c.textColor
            ib.BackgroundColor3    = c.accent
        end
    end

    widget._refresh = refresh
    refresh(cfg)

    function widget:getSelected() return self._selected end
    function widget:close()
        if isOpen then
            isOpen = false
            tw(list,  { Size = UDim2.new(1, 0, 0, 0) }, 0.14)
            tw(arrow, { Rotation = 0 }, 0.14)
            task.delay(0.14, function() list.Visible = false end)
        end
    end

    table.insert(self._widgets, widget)
    return widget
end

-- ─────────────────────────────────────────────────────────────
--  TABS
-- ─────────────────────────────────────────────────────────────
--- @param opts table
--- opts.parent, opts.position, opts.size UDim2,
--- opts.tabs table of strings, opts.default number (1-indexed),
--- opts.contents table of Instances (shown/hidden per tab),
--- opts.onChange function(widget, index, tabName)
function NexaUI:Tabs(opts)
    opts = opts or {}
    local cfg      = self._cfg
    local parent   = opts.parent   or self._gui
    local tabs     = opts.tabs     or { "Tab 1", "Tab 2" }
    local sz       = opts.size     or UDim2.new(0, 320, 0, 44)
    local pos      = opts.position or UDim2.new(0, 0, 0, 0)
    local contents = opts.contents or {}
    local onChange = opts.onChange
    local active   = clamp(opts.default or 1, 1, #tabs)

    local container = make("Frame", {
        Name                = "NexaTabs",
        Size                = sz,
        Position            = pos,
        BackgroundColor3    = Color3.new(1,1,1),
        BackgroundTransparency = 0.91,
    }, parent)
    local contCorner = corner(container, cfg.radius)
    local contStroke = stroke(container, Color3.new(1,1,1), 0.84, cfg.borderWidth)

    make("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding       = UDim.new(0, 4),
    }, container)
    make("UIPadding", {
        PaddingLeft   = UDim.new(0, 4),
        PaddingRight  = UDim.new(0, 4),
        PaddingTop    = UDim.new(0, 4),
        PaddingBottom = UDim.new(0, 4),
    }, container)

    local tabW    = (sz.X.Offset - 8 - 4 * math.max(#tabs - 1, 0)) / #tabs
    local tabBtns = {}
    local dots    = {}

    local widget  = { container = container, _active = active, _type = "tabs" }

    local function setActive(idx)
        widget._active = idx
        local c = self._cfg
        for i, tb in ipairs(tabBtns) do
            local on = i == idx
            tw(tb, { BackgroundTransparency = on and 0.74 or 1 }, 0.18)
            tb:FindFirstChild("Lbl").TextColor3 = on and c.accent or c.mutedColor
            if dots[i] then
                tw(dots[i], { BackgroundTransparency = on and 0.15 or 1 }, 0.18)
            end
        end
        for i, ct in ipairs(contents) do
            if ct then ct.Visible = (i == idx) end
        end
        if onChange then onChange(widget, idx, tabs[idx]) end
    end

    for i, name in ipairs(tabs) do
        local tb = make("TextButton", {
            Name                = "Tab_" .. i,
            Size                = UDim2.new(0, tabW, 1, 0),
            BackgroundColor3    = cfg.accent,
            BackgroundTransparency = i == active and 0.74 or 1,
            Text                = "",
            AutoButtonColor     = false,
            LayoutOrder         = i,
        }, container)
        corner(tb, math.max(cfg.radius - 4, 4))

        make("TextLabel", {
            Name                = "Lbl",
            Size                = UDim2.new(1, 0, 1, -6),
            Position            = UDim2.new(0, 0, 0, 0),
            BackgroundTransparency = 1,
            Text                = name,
            TextColor3          = i == active and cfg.accent or cfg.mutedColor,
            TextSize            = 13,
            Font                = Enum.Font.GothamSemibold,
        }, tb)

        local dot = make("Frame", {
            Name                = "Dot",
            Size                = UDim2.new(0, 4, 0, 4),
            Position            = UDim2.new(0.5, -2, 1, -6),
            BackgroundColor3    = cfg.accent,
            BackgroundTransparency = i == active and 0.15 or 1,
        }, tb)
        corner(dot, 2)
        dots[i] = dot

        tb.MouseButton1Click:Connect(function()
            if self._cfg.sound then
                playSound(self._sfxHolder, SFX.click, 0.24, 1.25)
            end
            setActive(i)
        end)

        tabBtns[i] = tb
    end

    local function refresh(c)
        contCorner.CornerRadius = UDim.new(0, c.radius)
        contStroke.Thickness    = c.borderWidth

        if c.style == "glass" then
            container.BackgroundColor3       = Color3.new(1,1,1)
            container.BackgroundTransparency = 0.91
            contStroke.Color                 = Color3.new(1,1,1)
            contStroke.Transparency          = 0.84
        elseif c.style == "neu" then
            container.BackgroundColor3       = c.neuBg
            container.BackgroundTransparency = 0
            contStroke.Color                 = c.neuLight
            contStroke.Transparency          = 0.64
        else
            container.BackgroundColor3       = c.accent
            container.BackgroundTransparency = 0.88
            contStroke.Color                 = c.accent
            contStroke.Transparency          = c.liquidBorderTransp
        end

        for i, tb in ipairs(tabBtns) do
            local on = i == widget._active
            tb.BackgroundColor3 = c.accent
            tb:FindFirstChild("Lbl").TextColor3 = on and c.accent or c.mutedColor
            if dots[i] then dots[i].BackgroundColor3 = c.accent end
        end
    end

    widget._refresh = refresh
    refresh(cfg)
    setActive(active)

    function widget:setActive(i) setActive(clamp(i, 1, #tabs)) end
    function widget:getActive()  return self._active end

    table.insert(self._widgets, widget)
    return widget
end

-- ─────────────────────────────────────────────────────────────
--  NOTIFICATION / TOAST
-- ─────────────────────────────────────────────────────────────
--- @param opts table
--- opts.title string, opts.message string,
--- opts.type string  "info"|"success"|"warning"|"error"
--- opts.duration number (seconds, default 4),
--- opts.position string  "topright"|"topleft"|"bottomright"|"bottomleft"
function NexaUI:Notify(opts)
    opts = opts or {}
    local cfg      = self._cfg
    local title    = opts.title    or "Notification"
    local message  = opts.message  or ""
    local ntype    = opts.type     or "info"
    local duration = opts.duration or 4
    local anchor   = opts.position or "topright"

    local typeColor = {
        info    = cfg.accent,
        success = Color3.fromRGB(30, 215, 130),
        warning = Color3.fromRGB(255, 185, 30),
        error   = Color3.fromRGB(255, 65, 65),
    }
    local typeIcon = {
        info    = "ℹ",
        success = "✓",
        warning = "⚠",
        error   = "✕",
    }
    local color = typeColor[ntype] or cfg.accent
    local icon  = typeIcon[ntype]  or "ℹ"

    -- Position anchors
    local anchorData = {
        topright    = { ap = Vector2.new(1, 0), p = UDim2.new(1, -18, 0, 18), dir =  1 },
        topleft     = { ap = Vector2.new(0, 0), p = UDim2.new(0, 18, 0, 18),  dir = -1 },
        bottomright = { ap = Vector2.new(1, 1), p = UDim2.new(1, -18, 1, -18), dir =  1 },
        bottomleft  = { ap = Vector2.new(0, 1), p = UDim2.new(0, 18, 1, -18), dir = -1 },
    }
    local ad = anchorData[anchor] or anchorData.topright

    -- Stack offset: count existing notifs at same anchor
    local stackCount = 0
    for _, w in ipairs(self._widgets) do
        if w._type == "notification" and w._anchor == anchor and w.frame and w.frame.Parent then
            stackCount = stackCount + 1
        end
    end
    local stackY  = stackCount * 84
    local bottomSide = anchor:find("bottom") ~= nil
    local stackOff   = UDim2.new(0, 0, 0, bottomSide and -stackY or stackY)

    local NW, NH = 290, 74

    local frame = make("Frame", {
        Name                = "NexaNotify",
        Size                = UDim2.new(0, NW, 0, NH),
        AnchorPoint         = ad.ap,
        Position            = ad.p + stackOff,
        BackgroundColor3    = Color3.new(1,1,1),
        BackgroundTransparency = 0.84,
        ZIndex              = 200,
    }, self._gui)
    corner(frame, cfg.radius)
    stroke(frame, Color3.new(1,1,1), 0.76, cfg.borderWidth)

    -- Left accent bar
    local bar = make("Frame", {
        Name                = "Bar",
        Size                = UDim2.new(0, 3, 1, -16),
        Position            = UDim2.new(0, 8, 0.5, 0),
        AnchorPoint         = Vector2.new(0, 0.5),
        BackgroundColor3    = color,
        ZIndex              = 201,
    }, frame)
    corner(bar, 2)

    -- Icon badge
    local iconBadge = make("Frame", {
        Name                = "IconBadge",
        Size                = UDim2.new(0, 26, 0, 26),
        Position            = UDim2.new(0, 18, 0.5, -13),
        BackgroundColor3    = color,
        BackgroundTransparency = 0.78,
        ZIndex              = 201,
    }, frame)
    corner(iconBadge, 13)
    make("TextLabel", {
        Size                = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text                = icon,
        TextColor3          = color,
        TextSize            = 13,
        Font                = Enum.Font.GothamBold,
        ZIndex              = 202,
    }, iconBadge)

    -- Title
    make("TextLabel", {
        Size                = UDim2.new(1, -58, 0, 22),
        Position            = UDim2.new(0, 52, 0, 9),
        BackgroundTransparency = 1,
        Text                = title,
        TextColor3          = cfg.textColor,
        TextSize            = 13,
        Font                = Enum.Font.GothamBold,
        TextXAlignment      = Enum.TextXAlignment.Left,
        ZIndex              = 201,
    }, frame)

    -- Message
    make("TextLabel", {
        Size                = UDim2.new(1, -58, 0, 30),
        Position            = UDim2.new(0, 52, 0, 30),
        BackgroundTransparency = 1,
        Text                = message,
        TextColor3          = cfg.mutedColor,
        TextSize            = 11,
        Font                = Enum.Font.Gotham,
        TextXAlignment      = Enum.TextXAlignment.Left,
        TextWrapped         = true,
        ZIndex              = 201,
    }, frame)

    -- Close ×
    local closeBtn = make("TextButton", {
        Size                = UDim2.new(0, 22, 0, 22),
        Position            = UDim2.new(1, -26, 0, 6),
        BackgroundTransparency = 1,
        Text                = "×",
        TextColor3          = cfg.mutedColor,
        TextSize            = 20,
        Font                = Enum.Font.GothamBold,
        AutoButtonColor     = false,
        ZIndex              = 202,
    }, frame)

    -- Timer bar
    local timerTrack = make("Frame", {
        Size                = UDim2.new(1, -16, 0, 2),
        Position            = UDim2.new(0, 8, 1, -5),
        BackgroundColor3    = Color3.new(1,1,1),
        BackgroundTransparency = 0.90,
        ZIndex              = 201,
    }, frame)
    corner(timerTrack, 1)
    local timerFill = make("Frame", {
        Size                = UDim2.new(1, 0, 1, 0),
        BackgroundColor3    = color,
        ZIndex              = 202,
    }, timerTrack)
    corner(timerFill, 1)

    -- Slide in
    local slideOffset = ad.dir * (NW + 24)
    frame.Position    = ad.p + stackOff + UDim2.new(0, slideOffset, 0, 0)
    tw(frame, { Position = ad.p + stackOff }, 0.38, Enum.EasingStyle.Back)

    if cfg.sound then
        local pitchMap = { info=1, success=1.2, warning=0.88, error=0.70 }
        playSound(self._sfxHolder, SFX.notify, 0.36, pitchMap[ntype] or 1)
    end

    local widget = { frame = frame, _type = "notification", _anchor = anchor }

    -- Style refresh
    local function refresh(c)
        if c.style == "glass" then
            frame.BackgroundColor3       = Color3.new(1,1,1)
            frame.BackgroundTransparency = 0.84
        elseif c.style == "neu" then
            frame.BackgroundColor3       = c.neuBg
            frame.BackgroundTransparency = 0
        else
            frame.BackgroundColor3       = c.accent
            frame.BackgroundTransparency = 0.84
        end
    end
    widget._refresh = refresh
    refresh(cfg)

    -- Dismiss
    local dismissed = false
    local function dismiss()
        if dismissed then return end
        dismissed = true
        tw(frame, { Position = frame.Position + UDim2.new(0, slideOffset, 0, 0) }, 0.22)
        task.delay(0.24, function()
            frame:Destroy()
            for i, w in ipairs(self._widgets) do
                if w == widget then table.remove(self._widgets, i); break end
            end
        end)
    end

    -- Countdown timer bar
    tw(timerFill, { Size = UDim2.new(0, 0, 1, 0) }, duration, Enum.EasingStyle.Linear)
    task.delay(duration, dismiss)
    closeBtn.MouseButton1Click:Connect(dismiss)

    table.insert(self._widgets, widget)
    return widget
end

-- ─────────────────────────────────────────────────────────────
--  WINDOW  (draggable card container)
-- ─────────────────────────────────────────────────────────────
--- @param opts table
--- opts.parent, opts.position, opts.size UDim2,
--- opts.title string, opts.subtitle string,
--- opts.draggable boolean (default true),
--- opts.closable  boolean (default true)
--- Returns widget with .content Frame (parent your child UI here)
function NexaUI:Window(opts)
    opts = opts or {}
    local cfg       = self._cfg
    local parent    = opts.parent    or self._gui
    local title     = opts.title     or "Window"
    local subtitle  = opts.subtitle  or ""
    local sz        = opts.size      or UDim2.new(0, 380, 0, 260)
    local pos       = opts.position  or UDim2.new(0.5, -190, 0.5, -130)
    local draggable = opts.draggable ~= false
    local closable  = opts.closable  ~= false

    local frame = make("Frame", {
        Name                = "NexaWindow",
        Size                = UDim2.new(0, 0, 0, 0),
        Position            = pos + UDim2.new(0, sz.X.Offset/2, 0, sz.Y.Offset/2),
        BackgroundColor3    = Color3.new(1,1,1),
        BackgroundTransparency = 0.86,
    }, parent)
    local frameCorner = corner(frame, cfg.radius)
    local frameStroke = stroke(frame, Color3.new(1,1,1), 0.76, cfg.borderWidth)

    -- Title bar (also the drag handle)
    local titleBar = make("Frame", {
        Name                = "TitleBar",
        Size                = UDim2.new(1, 0, 0, 50),
        BackgroundTransparency = 1,
    }, frame)

    make("TextLabel", {
        Name                = "Title",
        Size                = UDim2.new(1, closable and -44 or -20, 0, 24),
        Position            = UDim2.new(0, 16, 0, 10),
        BackgroundTransparency = 1,
        Text                = title,
        TextColor3          = cfg.textColor,
        TextSize            = 15,
        Font                = Enum.Font.GothamBold,
        TextXAlignment      = Enum.TextXAlignment.Left,
        ZIndex              = frame.ZIndex + 1,
    }, titleBar)

    if subtitle ~= "" then
        make("TextLabel", {
            Name                = "Subtitle",
            Size                = UDim2.new(1, -44, 0, 16),
            Position            = UDim2.new(0, 16, 0, 30),
            BackgroundTransparency = 1,
            Text                = subtitle,
            TextColor3          = cfg.mutedColor,
            TextSize            = 11,
            Font                = Enum.Font.Gotham,
            TextXAlignment      = Enum.TextXAlignment.Left,
            ZIndex              = frame.ZIndex + 1,
        }, titleBar)
    end

    -- Underline beneath title
    local underline = make("Frame", {
        Name                = "Underline",
        Size                = UDim2.new(0, 60, 0, 2),
        Position            = UDim2.new(0, 16, 0, 46),
        BackgroundColor3    = cfg.underline,
        BackgroundTransparency = 0.35,
        ZIndex              = frame.ZIndex + 1,
    }, frame)
    corner(underline, 1)

    -- Content area
    local content = make("Frame", {
        Name                = "Content",
        Size                = UDim2.new(1, -16, 1, -62),
        Position            = UDim2.new(0, 8, 0, 54),
        BackgroundTransparency = 1,
        ZIndex              = frame.ZIndex + 1,
    }, frame)

    -- Close button
    if closable then
        local closeBtn = make("TextButton", {
            Name                = "CloseBtn",
            Size                = UDim2.new(0, 28, 0, 28),
            Position            = UDim2.new(1, -36, 0, 11),
            BackgroundColor3    = Color3.fromRGB(255, 60, 60),
            BackgroundTransparency = 0.68,
            Text                = "×",
            TextColor3          = Color3.fromRGB(255, 110, 110),
            TextSize            = 18,
            Font                = Enum.Font.GothamBold,
            AutoButtonColor     = false,
            ZIndex              = frame.ZIndex + 2,
        }, frame)
        corner(closeBtn, 14)

        closeBtn.MouseButton1Click:Connect(function()
            tw(frame, {
                BackgroundTransparency = 1,
                Size = UDim2.new(0, sz.X.Offset*0.85, 0, sz.Y.Offset*0.85),
            }, 0.22, Enum.EasingStyle.Quart)
            task.delay(0.23, function() frame:Destroy() end)
        end)
    end

    -- ── Dragging ───────────────────────────────────────────
    if draggable then
        local dragging, dragStart, startPos = false, nil, nil
        titleBar.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging  = true
                dragStart = inp.Position
                startPos  = frame.Position
            end
        end)
        UserInputService.InputChanged:Connect(function(inp)
            if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
                local d = inp.Position - dragStart
                frame.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + d.X,
                    startPos.Y.Scale, startPos.Y.Offset + d.Y
                )
            end
        end)
        UserInputService.InputEnded:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
            end
        end)
    end

    -- ── Refresh ────────────────────────────────────────────
    local widget = { frame = frame, content = content, _type = "window" }

    local function refresh(c)
        frameCorner.CornerRadius = UDim.new(0, c.radius)
        frameStroke.Thickness    = c.borderWidth
        underline.BackgroundColor3 = c.underline

        if c.style == "glass" then
            frame.BackgroundColor3       = Color3.new(1,1,1)
            frame.BackgroundTransparency = 0.86
            frameStroke.Color            = Color3.new(1,1,1)
            frameStroke.Transparency     = 0.76
        elseif c.style == "neu" then
            frame.BackgroundColor3       = c.neuBg
            frame.BackgroundTransparency = 0
            frameStroke.Color            = c.neuLight
            frameStroke.Transparency     = 0.62
        else
            frame.BackgroundColor3       = c.accent
            frame.BackgroundTransparency = 0.88
            frameStroke.Color            = c.accent
            frameStroke.Transparency     = c.liquidBorderTransp
        end

        local tl = titleBar:FindFirstChild("Title")
        if tl then tl.TextColor3 = c.textColor end
        local sl = titleBar:FindFirstChild("Subtitle")
        if sl then sl.TextColor3 = c.mutedColor end
    end

    widget._refresh = refresh
    refresh(cfg)

    -- Appear animation
    tw(frame, { Size = sz, Position = pos }, 0.38, Enum.EasingStyle.Back)

    table.insert(self._widgets, widget)
    return widget
end

-- ─────────────────────────────────────────────────────────────
return NexaUI
