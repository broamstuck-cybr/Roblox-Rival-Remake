--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local HUDTheme = require(script.Parent:WaitForChild("HUDTheme"))

local CrosshairHitmarkerUI = {}

local rootFrame: Frame? = nil
local crosshairHolder: Frame? = nil
local dotFrame: Frame? = nil
local circleFrame: Frame? = nil
local barTop: Frame? = nil
local barBottom: Frame? = nil
local barLeft: Frame? = nil
local barRight: Frame? = nil

local chargeBarBg: Frame? = nil
local chargeBarFill: Frame? = nil

local hitmarkerHolder: Frame? = nil
local prongs: { Frame } = {}

local hitmarkerTimer = 0
local hitmarkerDuration = GameConfig.HUD_LAYOUT.hitmarkerProng.fadeDurationSec
local hitmarkerIsCrit = false
local hitmarkerIsKill = false

local function makeCrosshairBar(parent: Instance, name: string): Frame
    local f = Instance.new("Frame")
    f.Name = name
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.BackgroundColor3 = Color3.new(1, 1, 1)
    f.BorderSizePixel = 0
    f.ZIndex = 10
    HUDTheme.AddStroke(f, Color3.new(0, 0, 0), 1.2, 0.15)
    f.Parent = parent
    return f
end

function CrosshairHitmarkerUI.Mount(parentGui: ScreenGui): ()
    if rootFrame ~= nil then
        return
    end

    local root = Instance.new("Frame")
    root.Name = "ReticleAndHitmarkerRoot"
    root.AnchorPoint = Vector2.new(0.5, 0.5)
    root.Position = UDim2.fromScale(0.5, 0.5)
    root.Size = UDim2.fromOffset(180, 180)
    root.BackgroundTransparency = 1
    root.BorderSizePixel = 0
    root.ZIndex = 10
    root.Parent = parentGui
    rootFrame = root

    local ch = Instance.new("Frame")
    ch.Name = "Crosshair"
    ch.AnchorPoint = Vector2.new(0.5, 0.5)
    ch.Position = UDim2.fromScale(0.5, 0.5)
    ch.Size = UDim2.fromScale(1, 1)
    ch.BackgroundTransparency = 1
    ch.ZIndex = 10
    ch.Parent = root
    crosshairHolder = ch

    local dot = Instance.new("Frame")
    dot.Name = "CenterDot"
    dot.AnchorPoint = Vector2.new(0.5, 0.5)
    dot.Position = UDim2.fromScale(0.5, 0.5)
    dot.Size = UDim2.fromOffset(4, 4)
    dot.BackgroundColor3 = Color3.new(1, 1, 1)
    dot.BorderSizePixel = 0
    dot.ZIndex = 11
    HUDTheme.AddCorner(dot, UDim.new(0.5, 0))
    HUDTheme.AddStroke(dot, Color3.new(0, 0, 0), 1.2, 0.15)
    dot.Parent = ch
    dotFrame = dot

    local circle = Instance.new("Frame")
    circle.Name = "ReticleCircle"
    circle.AnchorPoint = Vector2.new(0.5, 0.5)
    circle.Position = UDim2.fromScale(0.5, 0.5)
    circle.Size = UDim2.fromOffset(28, 28)
    circle.BackgroundTransparency = 1
    circle.BorderSizePixel = 0
    circle.ZIndex = 10
    HUDTheme.AddCorner(circle, UDim.new(0.5, 0))
    HUDTheme.AddStroke(circle, Color3.new(1, 1, 1), 1.5, 0.15)
    circle.Parent = ch
    circleFrame = circle

    barTop = makeCrosshairBar(ch, "BarTop")
    barBottom = makeCrosshairBar(ch, "BarBottom")
    barLeft = makeCrosshairBar(ch, "BarLeft")
    barRight = makeCrosshairBar(ch, "BarRight")

    -- Weapon charge / spinup / channel meter just below reticle
    local cBg = Instance.new("Frame")
    cBg.Name = "ChargeMeterBg"
    cBg.AnchorPoint = Vector2.new(0.5, 0)
    cBg.Position = UDim2.new(0.5, 0, 0.5, 24)
    cBg.Size = UDim2.fromOffset(64, 5)
    cBg.BackgroundColor3 = HUDTheme.Tokens.color.panelDark
    cBg.BackgroundTransparency = 0.25
    cBg.BorderSizePixel = 0
    cBg.Visible = false
    cBg.ZIndex = 10
    HUDTheme.AddCorner(cBg, UDim.new(0.5, 0))
    HUDTheme.AddStroke(cBg, Color3.new(0, 0, 0), 1, 0.25)
    cBg.Parent = root
    chargeBarBg = cBg

    local cFill = Instance.new("Frame")
    cFill.Name = "Fill"
    cFill.Size = UDim2.fromScale(0, 1)
    cFill.BackgroundColor3 = HUDTheme.Tokens.color.allyCyan
    cFill.BorderSizePixel = 0
    cFill.ZIndex = 11
    HUDTheme.AddCorner(cFill, UDim.new(0.5, 0))
    cFill.Parent = cBg
    chargeBarFill = cFill

    -- 4-Prong Animated X-Hitmarker
    local hm = Instance.new("Frame")
    hm.Name = "XHitmarker"
    hm.AnchorPoint = Vector2.new(0.5, 0.5)
    hm.Position = UDim2.fromScale(0.5, 0.5)
    hm.Size = UDim2.fromOffset(100, 100)
    hm.BackgroundTransparency = 1
    hm.Visible = false
    hm.ZIndex = 16
    hm.Parent = root
    hitmarkerHolder = hm

    local prongSpec = GameConfig.HUD_LAYOUT.hitmarkerProng
    for i = 1, 4 do
        local prong = Instance.new("Frame")
        prong.Name = `Prong{i}`
        prong.AnchorPoint = Vector2.new(0.5, 0.5)
        prong.Size = UDim2.fromOffset(prongSpec.thicknessPx, prongSpec.lengthPx)
        prong.BackgroundColor3 = HUDTheme.Tokens.color.hitmarkerWhite
        prong.BorderSizePixel = 0
        prong.ZIndex = 16
        HUDTheme.AddCorner(prong, UDim.new(0, 1))
        HUDTheme.AddStroke(prong, Color3.new(0, 0, 0), 1, 0.25)
        prong.Parent = hm
        table.insert(prongs, prong)
    end
end

function CrosshairHitmarkerUI.TriggerHitmarker(isCrit: boolean, isKill: boolean): ()
    hitmarkerIsCrit = isCrit
    hitmarkerIsKill = isKill
    hitmarkerTimer = hitmarkerDuration
end

function CrosshairHitmarkerUI.Update(
    dt: number,
    settings: GameConfig.PlayerSettings,
    spreadDeg: number,
    isAds: boolean,
    isInspecting: boolean,
    isScopedOverlayVisible: boolean,
    chargeRatio: number
): ()
    if crosshairHolder == nil then
        return
    end

    local showCrosshair = not isScopedOverlayVisible
    if isAds and not settings.showCrosshairWhileAiming then
        showCrosshair = false
    end
    if isInspecting and not settings.showCrosshairWhileInspecting then
        showCrosshair = false
    end
    crosshairHolder.Visible = showCrosshair

    if showCrosshair then
        local scale = math.clamp(settings.crosshairScale, 0.4, 3.0)
        local gap = math.clamp(6 + spreadDeg * 2.4, 4, 38) * scale
        local barLen = 8 * scale
        local barThick = math.max(1.5, 2 * scale)
        local outlineEnabled = settings.crosshairOutline

        if dotFrame ~= nil then
            dotFrame.Visible = settings.crosshairDot
            local dotSize = math.max(2, math.round(4 * scale))
            dotFrame.Size = UDim2.fromOffset(dotSize, dotSize)
            local stroke = dotFrame:FindFirstChildOfClass("UIStroke")
            if stroke ~= nil then
                stroke.Enabled = outlineEnabled
            end
        end

        if circleFrame ~= nil then
            circleFrame.Visible = settings.crosshairCircle
            local cSize = math.round((gap * 2) + 8 * scale)
            circleFrame.Size = UDim2.fromOffset(cSize, cSize)
        end

        local barsVisible = settings.crosshairBars
        local centerOffset = gap + barLen * 0.5
        if barTop ~= nil and barBottom ~= nil and barLeft ~= nil and barRight ~= nil then
            barTop.Visible = barsVisible
            barBottom.Visible = barsVisible
            barLeft.Visible = barsVisible
            barRight.Visible = barsVisible

            barTop.Size = UDim2.fromOffset(barThick, barLen)
            barBottom.Size = UDim2.fromOffset(barThick, barLen)
            barLeft.Size = UDim2.fromOffset(barLen, barThick)
            barRight.Size = UDim2.fromOffset(barLen, barThick)

            barTop.Position = UDim2.new(0.5, 0, 0.5, -centerOffset)
            barBottom.Position = UDim2.new(0.5, 0, 0.5, centerOffset)
            barLeft.Position = UDim2.new(0.5, -centerOffset, 0.5, 0)
            barRight.Position = UDim2.new(0.5, centerOffset, 0.5, 0)

            for _, bar in { barTop, barBottom, barLeft, barRight } do
                local st = bar:FindFirstChildOfClass("UIStroke")
                if st ~= nil then
                    st.Enabled = outlineEnabled
                end
            end
        end
    end

    if chargeBarBg ~= nil and chargeBarFill ~= nil then
        local showCharge = chargeRatio > 0.01 and not settings.overrideSpecialCrosshairs
        chargeBarBg.Visible = showCharge
        if showCharge then
            local clamped = math.clamp(chargeRatio, 0, 1)
            chargeBarFill.Size = UDim2.fromScale(clamped, 1)
            chargeBarFill.BackgroundColor3 = if clamped >= 0.99
                then HUDTheme.Tokens.color.keysGold
                else HUDTheme.Tokens.color.allyCyan
        end
    end

    if hitmarkerHolder ~= nil then
        if hitmarkerTimer > 0 then
            hitmarkerTimer = math.max(0, hitmarkerTimer - dt)
            local alpha = hitmarkerTimer / hitmarkerDuration -- 1 -> 0
            hitmarkerHolder.Visible = true

            local hmScale = math.clamp(settings.hitmarkerScale, 0.5, 2.5)
                * (if hitmarkerIsKill then 1.32 elseif hitmarkerIsCrit then 1.22 else 1.0)
            local baseRot = settings.hitmarkerRotationDeg
            local spec = GameConfig.HUD_LAYOUT.hitmarkerProng
            local pulseGap = spec.gapPx * hmScale + alpha * (if hitmarkerIsKill then 11 elseif hitmarkerIsCrit then 9 else 5)
            local len = spec.lengthPx * hmScale
            local thick = math.max(2, spec.thicknessPx * hmScale)
            local dist = pulseGap + len * 0.5

            local baseTransp = if hitmarkerIsCrit or hitmarkerIsKill
                then settings.hitmarkerCritTransparency
                else settings.hitmarkerTransparency
            local fadeTransp = math.clamp(baseTransp + (1 - alpha) * (1 - baseTransp), 0, 1)
            local color = if hitmarkerIsKill
                then HUDTheme.Tokens.color.hitmarkerCritRed
                elseif hitmarkerIsCrit then HUDTheme.Tokens.color.keysGold
                else HUDTheme.Tokens.color.hitmarkerWhite

            -- Angles at baseRot + 0/90/180/270 so default 45 deg produces a clean X
            local angles = { baseRot, baseRot + 90, baseRot + 180, baseRot + 270 }
            for i, prong in prongs do
                local deg = angles[i]
                local rad = math.rad(deg)
                local dx = math.sin(rad) * dist
                local dy = -math.cos(rad) * dist
                prong.Position = UDim2.new(0.5, dx, 0.5, dy)
                prong.Size = UDim2.fromOffset(thick, len)
                prong.Rotation = deg
                prong.BackgroundColor3 = color
                prong.BackgroundTransparency = fadeTransp
                local st = prong:FindFirstChildOfClass("UIStroke")
                if st ~= nil then
                    st.Transparency = math.clamp(fadeTransp + 0.15, 0, 1)
                end
            end
        else
            hitmarkerHolder.Visible = false
        end
    end
end

return table.freeze(CrosshairHitmarkerUI)
