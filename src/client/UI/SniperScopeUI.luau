--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local HUDTheme = require(script.Parent:WaitForChild("HUDTheme"))

local SniperScopeUI = {}

local overlayFrame: Frame? = nil
local lensFrame: Frame? = nil
local horizLine: Frame? = nil
local vertLine: Frame? = nil
local centerDot: Frame? = nil
local dotStroke: UIStroke? = nil
local stadiaMarks: { Frame } = {}

local function makeMask(parent: Frame, name: string, pos: UDim2, size: UDim2): Frame
    local mask = Instance.new("Frame")
    mask.Name = name
    mask.BackgroundColor3 = Color3.new(0, 0, 0)
    mask.BackgroundTransparency = 0
    mask.BorderSizePixel = 0
    mask.Position = pos
    mask.Size = size
    mask.ZIndex = 12
    mask.Parent = parent
    return mask
end

function SniperScopeUI.Mount(parentGui: ScreenGui): ()
    if overlayFrame ~= nil then
        return
    end

    local root = Instance.new("Frame")
    root.Name = "SniperScopeOverlay"
    root.Size = UDim2.fromScale(1, 1)
    root.BackgroundTransparency = 1
    root.BorderSizePixel = 0
    root.ClipsDescendants = true
    root.Visible = false
    root.ZIndex = 12
    root.Parent = parentGui
    overlayFrame = root

    local lens = Instance.new("Frame")
    lens.Name = "ScopeLens"
    lens.AnchorPoint = Vector2.new(0.5, 0.5)
    lens.Position = UDim2.fromScale(0.5, 0.5)
    lens.Size = UDim2.fromScale(0.84, 0.84)
    lens.BackgroundTransparency = 1
    lens.BorderSizePixel = 0
    lens.ClipsDescendants = false
    lens.ZIndex = 12
    lens.Parent = root
    lensFrame = lens

    local aspect = Instance.new("UIAspectRatioConstraint")
    aspect.AspectRatio = 1
    aspect.DominantAxis = Enum.DominantAxis.Height
    aspect.Parent = lens

    HUDTheme.AddCorner(lens, UDim.new(0.5, 0))

    -- Thick outer circular mask fills the square-to-circle corner triangles cleanly
    local maskStroke = Instance.new("UIStroke")
    maskStroke.Name = "LensBlackoutStroke"
    maskStroke.Color = Color3.new(0, 0, 0)
    maskStroke.Thickness = 480
    maskStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    maskStroke.Parent = lens

    -- 4 seamless opaque perimeter rectangles anchored flush around the lens box
    makeMask(lens, "MaskTop", UDim2.fromScale(-3.5, -4), UDim2.fromScale(8, 4))
    makeMask(lens, "MaskBottom", UDim2.fromScale(-3.5, 1), UDim2.fromScale(8, 4))
    makeMask(lens, "MaskLeft", UDim2.fromScale(-4, -3.5), UDim2.fromScale(4, 8))
    makeMask(lens, "MaskRight", UDim2.fromScale(1, -3.5), UDim2.fromScale(4, 8))

    -- Subtle inner metallic aperture ring
    local rim = Instance.new("Frame")
    rim.Name = "LensApertureRim"
    rim.Size = UDim2.fromScale(1, 1)
    rim.BackgroundTransparency = 1
    rim.BorderSizePixel = 0
    rim.ZIndex = 14
    rim.Parent = lens
    HUDTheme.AddCorner(rim, UDim.new(0.5, 0))
    HUDTheme.AddStroke(rim, Color3.fromRGB(36, 42, 54), 3, 0.1)

    -- Thin horizontal and vertical optical crosshair bars
    local hBar = Instance.new("Frame")
    hBar.Name = "HorizontalReticle"
    hBar.AnchorPoint = Vector2.new(0.5, 0.5)
    hBar.Position = UDim2.fromScale(0.5, 0.5)
    hBar.Size = UDim2.new(1, 0, 0, 1.5)
    hBar.BackgroundColor3 = Color3.new(0, 0, 0)
    hBar.BackgroundTransparency = 0.08
    hBar.BorderSizePixel = 0
    hBar.ZIndex = 13
    hBar.Parent = lens
    horizLine = hBar

    local vBar = Instance.new("Frame")
    vBar.Name = "VerticalReticle"
    vBar.AnchorPoint = Vector2.new(0.5, 0.5)
    vBar.Position = UDim2.fromScale(0.5, 0.5)
    vBar.Size = UDim2.new(0, 1.5, 1, 0)
    vBar.BackgroundColor3 = Color3.new(0, 0, 0)
    vBar.BackgroundTransparency = 0.08
    vBar.BorderSizePixel = 0
    vBar.ZIndex = 13
    vBar.Parent = lens
    vertLine = vBar

    -- 12 precision mil-dot stadia ticks across the 4 cardinal arms
    local offsets = { -0.30, -0.20, -0.10, 0.10, 0.20, 0.30 }
    for _, frac in offsets do
        local hTick = Instance.new("Frame")
        hTick.Name = "MilH"
        hTick.AnchorPoint = Vector2.new(0.5, 0.5)
        hTick.Position = UDim2.fromScale(0.5 + frac, 0.5)
        hTick.Size = UDim2.fromOffset(2, 9)
        hTick.BackgroundColor3 = Color3.new(0, 0, 0)
        hTick.BorderSizePixel = 0
        hTick.ZIndex = 13
        hTick.Parent = lens
        table.insert(stadiaMarks, hTick)

        local vTick = Instance.new("Frame")
        vTick.Name = "MilV"
        vTick.AnchorPoint = Vector2.new(0.5, 0.5)
        vTick.Position = UDim2.fromScale(0.5, 0.5 + frac)
        vTick.Size = UDim2.fromOffset(9, 2)
        vTick.BackgroundColor3 = Color3.new(0, 0, 0)
        vTick.BorderSizePixel = 0
        vTick.ZIndex = 13
        vTick.Parent = lens
        table.insert(stadiaMarks, vTick)
    end

    local dot = Instance.new("Frame")
    dot.Name = "ScopeCenterDot"
    dot.AnchorPoint = Vector2.new(0.5, 0.5)
    dot.Position = UDim2.fromScale(0.5, 0.5)
    dot.Size = UDim2.fromOffset(6, 6)
    dot.BackgroundColor3 = HUDTheme.Tokens.color.enemyHighlightRed
    dot.BorderSizePixel = 0
    dot.ZIndex = 15
    dot.Parent = lens
    HUDTheme.AddCorner(dot, UDim.new(0.5, 0))
    dotStroke = HUDTheme.AddStroke(dot, Color3.new(0, 0, 0), 1, 0.2)
    centerDot = dot
end

function SniperScopeUI.SetVisible(visible: boolean, settings: GameConfig.PlayerSettings): ()
    if overlayFrame == nil then
        return
    end
    overlayFrame.Visible = visible
    if not visible then
        return
    end

    local showBars = settings.scopedBarsEnabled
    if horizLine ~= nil then
        horizLine.Visible = showBars
    end
    if vertLine ~= nil then
        vertLine.Visible = showBars
    end
    for _, tickFrame in stadiaMarks do
        tickFrame.Visible = showBars
    end
    if centerDot ~= nil then
        centerDot.Visible = settings.scopedRedDot
        centerDot.BackgroundColor3 = HUDTheme.FromHex(settings.scopedDotColorHex, HUDTheme.Tokens.color.enemyHighlightRed)
    end
    if dotStroke ~= nil then
        dotStroke.Enabled = settings.scopedRedDot
    end
end

function SniperScopeUI.SetSwayOffset(offsetXPx: number, offsetYPx: number): ()
    if lensFrame == nil then
        return
    end
    lensFrame.Position = UDim2.new(0.5, math.round(offsetXPx), 0.5, math.round(offsetYPx))
end

return table.freeze(SniperScopeUI)
