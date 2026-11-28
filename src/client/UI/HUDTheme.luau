--!strict

local GameConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameConfig"))

export type ThemeTokens = {
    color: {
        panelDark: Color3,
        cardSlate: Color3,
        cardHover: Color3,
        surfaceOverlay: Color3,
        textPrimary: Color3,
        textMuted: Color3,
        healthGreen: Color3,
        healthLowRed: Color3,
        shieldCyan: Color3,
        enemyHighlightRed: Color3,
        hitmarkerWhite: Color3,
        hitmarkerCritRed: Color3,
        keysGold: Color3,
        rankedPurple: Color3,
        allyCyan: Color3,
        senseiYellow: Color3,
        nosniyPurple: Color3,
        strokeBlack: Color3,
        borderSubtle: Color3,
        streakOrange: Color3,
        dangerRed: Color3,
        successGreen: Color3,
    },
    font: {
        ui: Font,
        uiBold: Font,
        numeric: Font,
    },
    radii: {
        card: UDim,
        button: UDim,
        pill: UDim,
        bar: UDim,
    },
    textSize: {
        caption: number,
        bodySm: number,
        body: number,
        bodyLg: number,
        h3: number,
        h2: number,
        h1: number,
        display: number,
    },
    motion: {
        fast: TweenInfo,
        base: TweenInfo,
        slow: TweenInfo,
    },
}

local function fromHex(hex: string): Color3
    local ok, color = pcall(Color3.fromHex, hex)
    if ok and typeof(color) == "Color3" then
        return color
    end
    return Color3.new(1, 1, 1)
end

local P = GameConfig.PALETTE

local HUDTheme = {}

HUDTheme.Tokens = table.freeze({
    color = table.freeze({
        panelDark = fromHex(P.panelDark),
        cardSlate = fromHex(P.cardSlate),
        cardHover = Color3.fromRGB(37, 44, 60),
        surfaceOverlay = Color3.fromRGB(11, 14, 22),
        textPrimary = fromHex(P.textPrimary),
        textMuted = fromHex(P.textMuted),
        healthGreen = fromHex(P.healthGreen),
        healthLowRed = fromHex(P.healthLowRed),
        shieldCyan = Color3.fromRGB(56, 189, 248),
        enemyHighlightRed = fromHex(P.enemyHighlightRed),
        hitmarkerWhite = fromHex(P.hitmarkerNormalWhite),
        hitmarkerCritRed = fromHex(P.hitmarkerCritRed),
        keysGold = fromHex(P.keysGold),
        rankedPurple = fromHex(P.rankedPurple),
        allyCyan = fromHex(P.allyCyan),
        senseiYellow = fromHex(P.senseiYellow),
        nosniyPurple = fromHex(P.nosniyPurple),
        strokeBlack = fromHex(P.strokeBlack),
        borderSubtle = Color3.fromRGB(52, 60, 78),
        streakOrange = fromHex(GameConfig.WIN_STREAK_END_COLOR_HEX),
        dangerRed = Color3.fromRGB(220, 38, 38),
        successGreen = Color3.fromRGB(34, 197, 94),
    }),
    font = table.freeze({
        ui = Font.fromEnum(Enum.Font.GothamMedium),
        uiBold = Font.fromEnum(Enum.Font.GothamBold),
        numeric = Font.fromEnum(Enum.Font.GothamBlack),
    }),
    radii = table.freeze({
        card = UDim.new(0, 8),
        button = UDim.new(0, 6),
        pill = UDim.new(0.5, 0),
        bar = UDim.new(0, 4),
    }),
    textSize = table.freeze({
        caption = 12,
        bodySm = 14,
        body = 16,
        bodyLg = 18,
        h3 = 22,
        h2 = 28,
        h1 = 36,
        display = 48,
    }),
    motion = table.freeze({
        fast = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        base = TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        slow = TweenInfo.new(0.32, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
    }),
}) :: ThemeTokens

function HUDTheme.FromHex(hex: string, fallback: Color3?): Color3
    local ok, color = pcall(Color3.fromHex, hex)
    if ok and typeof(color) == "Color3" then
        return color
    end
    return fallback or Color3.new(1, 1, 1)
end

function HUDTheme.AddCorner(parent: GuiObject, radius: UDim): UICorner
    local corner = Instance.new("UICorner")
    corner.CornerRadius = radius
    corner.Parent = parent
    return corner
end

function HUDTheme.AddStroke(parent: GuiObject, color: Color3, thickness: number, transparency: number?): UIStroke
    local stroke = Instance.new("UIStroke")
    stroke.Color = color
    stroke.Thickness = thickness
    stroke.Transparency = transparency or 0
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = parent
    return stroke
end

function HUDTheme.AddTextStroke(parent: TextLabel | TextButton | TextBox, thickness: number?): UIStroke
    local stroke = Instance.new("UIStroke")
    stroke.Color = HUDTheme.Tokens.color.strokeBlack
    stroke.Thickness = thickness or 1.5
    stroke.Transparency = 0.15
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
    stroke.Parent = parent
    return stroke
end

function HUDTheme.AddTextConstraint(parent: TextLabel | TextButton | TextBox, maxSize: number, minSize: number?): UITextSizeConstraint
    local c = Instance.new("UITextSizeConstraint")
    c.MaxTextSize = maxSize
    c.MinTextSize = minSize or 10
    c.Parent = parent
    return c
end

function HUDTheme.AddPadding(parent: GuiObject, px: number): UIPadding
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, px)
    pad.PaddingRight = UDim.new(0, px)
    pad.PaddingTop = UDim.new(0, px)
    pad.PaddingBottom = UDim.new(0, px)
    pad.Parent = parent
    return pad
end

function HUDTheme.MakeLabel(
    parent: Instance,
    name: string,
    text: string,
    font: Font,
    maxTextSize: number,
    color: Color3?
): TextLabel
    local label = Instance.new("TextLabel")
    label.Name = name
    label.BackgroundTransparency = 1
    label.BorderSizePixel = 0
    label.Text = text
    label.FontFace = font
    label.TextColor3 = color or HUDTheme.Tokens.color.textPrimary
    label.TextScaled = true
    HUDTheme.AddTextConstraint(label, maxTextSize, 10)
    label.Parent = parent
    return label
end

function HUDTheme.MakeButton(
    parent: Instance,
    name: string,
    text: string,
    bgColor: Color3,
    maxTextSize: number?
): TextButton
    local btn = Instance.new("TextButton")
    btn.Name = name
    btn.AutoButtonColor = false
    btn.BorderSizePixel = 0
    btn.BackgroundColor3 = bgColor
    btn.Text = text
    btn.FontFace = HUDTheme.Tokens.font.uiBold
    btn.TextColor3 = HUDTheme.Tokens.color.textPrimary
    btn.TextScaled = true
    HUDTheme.AddCorner(btn, HUDTheme.Tokens.radii.button)
    HUDTheme.AddTextConstraint(btn, maxTextSize or HUDTheme.Tokens.textSize.body, 10)
    btn.Parent = parent
    return btn
end

return table.freeze(HUDTheme)
