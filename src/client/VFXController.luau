--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioFX = require(Shared:WaitForChild("AudioFX"))
local CombatMath = require(Shared:WaitForChild("CombatMath"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local ClientState = require(script.Parent:WaitForChild("ClientState"))
local HUDTheme = require(script.Parent:WaitForChild("UI"):WaitForChild("HUDTheme"))
local MovementController = require(script.Parent:WaitForChild("MovementController"))
local ViewmodelController = require(script.Parent:WaitForChild("ViewmodelController"))

type ClientProjectile = {
    id: number,
    weaponId: string,
    pos: Vector3,
    vel: Vector3,
    gravity: number,
    radius: number,
    bouncesLeft: number,
    expiresAt: number,
    part: BasePart,
}

local VFXController = {}

local localPlayer = Players.LocalPlayer
local initialized = false
local vfxFolder: Folder? = nil

local activeProjectiles: { [number]: ClientProjectile } = {}
local activeZoneVisuals: { BasePart } = {}
local decalRing: { BasePart } = {}
local MAX_DECALS = 40
local lastSyncedPhase = "Lobby"

local flashOverlay: Frame? = nil
local frostOverlay: Frame? = nil
local burnOverlay: Frame? = nil
local lowHpOverlay: Frame? = nil
local paintOverlay: Frame? = nil
local frostEdges: { Frame } = {}
local burnEdges: { Frame } = {}
local lowHpEdges: { Frame } = {}
local blindUntil = 0
local blindTotal = 3.0
local dmgFlashUntil = 0

local worldProjParams = RaycastParams.new()
worldProjParams.FilterType = Enum.RaycastFilterType.Exclude

local function getVfxFolder(): Folder
    if vfxFolder ~= nil and vfxFolder.Parent ~= nil then
        return vfxFolder
    end
    local existing = Workspace:FindFirstChild("ClientVFX")
    if existing ~= nil and existing:IsA("Folder") then
        vfxFolder = existing
        return existing
    end
    local f = Instance.new("Folder")
    f.Name = "ClientVFX"
    f.Parent = Workspace
    vfxFolder = f
    return f
end

local function makePart(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, transparency: number?): Part
    local p = Instance.new("Part")
    p.Anchored = true
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.CastShadow = false
    p.Size = size
    p.CFrame = cf
    p.Color = color
    p.Material = material
    p.Transparency = transparency or 0
    p.Parent = getVfxFolder()
    return p
end

local function createEdgeVignette(parent: Instance, name: string, color: Color3, zIndex: number): (Frame, { Frame })
    local container = Instance.new("Frame")
    container.Name = name
    container.Size = UDim2.fromScale(1, 1)
    container.BackgroundTransparency = 1
    container.BorderSizePixel = 0
    container.Visible = false
    container.ZIndex = zIndex
    container.Parent = parent

    local edges: { Frame } = {}
    local defs = {
        { name = "Top", size = UDim2.fromScale(1, 0.22), pos = UDim2.fromScale(0, 0), rot = 90 },
        { name = "Bottom", size = UDim2.fromScale(1, 0.22), pos = UDim2.fromScale(0, 0.78), rot = -90 },
        { name = "Left", size = UDim2.fromScale(0.16, 1), pos = UDim2.fromScale(0, 0), rot = 0 },
        { name = "Right", size = UDim2.fromScale(0.16, 1), pos = UDim2.fromScale(0.84, 0), rot = 180 },
    }
    for _, d in defs do
        local f = Instance.new("Frame")
        f.Name = d.name
        f.Size = d.size
        f.Position = d.pos
        f.BackgroundColor3 = color
        f.BorderSizePixel = 0
        f.BackgroundTransparency = 0.35
        local grad = Instance.new("UIGradient")
        grad.Rotation = d.rot
        grad.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.15),
            NumberSequenceKeypoint.new(0.55, 0.75),
            NumberSequenceKeypoint.new(1, 1.0),
        })
        grad.Parent = f
        f.Parent = container
        table.insert(edges, f)
    end
    return container, edges
end

function VFXController.TriggerDamageVignette(): ()
    dmgFlashUntil = os.clock() + 0.35
end

function VFXController.TriggerPaintSplatter(): ()
    if paintOverlay == nil then
        return
    end
    local palette = {
        Color3.fromRGB(0, 210, 255),
        Color3.fromRGB(250, 204, 21),
        Color3.fromRGB(34, 197, 94),
        Color3.fromRGB(239, 68, 68),
        Color3.fromRGB(168, 85, 247),
    }
    for _ = 1, 4 do
        local blob = Instance.new("Frame")
        blob.AnchorPoint = Vector2.new(0.5, 0.5)
        blob.Position = UDim2.fromScale(math.random(12, 88) / 100, math.random(12, 88) / 100)
        local sz = math.random(60, 140)
        blob.Size = UDim2.fromOffset(sz, sz * math.random(75, 115) / 100)
        blob.BackgroundColor3 = palette[math.random(1, #palette)]
        blob.BackgroundTransparency = 0.25
        blob.BorderSizePixel = 0
        blob.ZIndex = 36
        HUDTheme.AddCorner(blob, UDim.new(0.5, 0))
        blob.Parent = paintOverlay
        TweenService:Create(blob, TweenInfo.new(2.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            BackgroundTransparency = 1,
        }):Play()
        task.delay(2.25, function()
            if blob.Parent ~= nil then
                blob:Destroy()
            end
        end)
    end
end

function VFXController.MountScreenOverlays(parentGui: ScreenGui): ()
    if flashOverlay ~= nil then
        return
    end

    local paint = Instance.new("Frame")
    paint.Name = "PaintSplatterOverlay"
    paint.Size = UDim2.fromScale(1, 1)
    paint.BackgroundTransparency = 1
    paint.BorderSizePixel = 0
    paint.ZIndex = 36
    paint.Parent = parentGui
    paintOverlay = paint

    local flash = Instance.new("Frame")
    flash.Name = "FlashbangOverlay"
    flash.Size = UDim2.fromScale(1, 1)
    flash.BackgroundColor3 = Color3.new(1, 1, 1)
    flash.BackgroundTransparency = 1
    flash.BorderSizePixel = 0
    flash.Visible = false
    flash.ZIndex = 40
    flash.Parent = parentGui
    flashOverlay = flash

    frostOverlay, frostEdges = createEdgeVignette(parentGui, "CryoFrostVignette", Color3.fromRGB(125, 211, 252), 35)
    burnOverlay, burnEdges = createEdgeVignette(parentGui, "BurnVignette", Color3.fromRGB(249, 115, 22), 34)
    lowHpOverlay, lowHpEdges = createEdgeVignette(parentGui, "DamageVignette", HUDTheme.Tokens.color.healthLowRed, 33)
end

function VFXController.ClearRoundEffects(): ()
    for id, proj in activeProjectiles do
        if proj.part.Parent ~= nil then
            proj.part:Destroy()
        end
        activeProjectiles[id] = nil
    end
    for _, z in activeZoneVisuals do
        if z.Parent ~= nil then
            z:Destroy()
        end
    end
    table.clear(activeZoneVisuals)
    for _, dec in decalRing do
        if dec.Parent ~= nil then
            dec:Destroy()
        end
    end
    table.clear(decalRing)
    table.clear(ClientState.ActiveStatusEffects)
    blindUntil = 0
    dmgFlashUntil = 0
end

function VFXController.SpawnMuzzleFlash(pos: Vector3, color: Color3): ()
    local flash = makePart(Vector3.new(0.42, 0.42, 0.42), CFrame.new(pos), color:Lerp(Color3.new(1, 0.96, 0.8), 0.55), Enum.Material.Neon, 0.08)
    flash.Shape = Enum.PartType.Ball
    local light = Instance.new("PointLight")
    light.Color = color:Lerp(Color3.fromRGB(255, 220, 150), 0.6)
    light.Brightness = 2.4
    light.Range = 9
    light.Shadows = false
    light.Parent = flash

    TweenService:Create(flash, TweenInfo.new(0.055, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = Vector3.new(0.05, 0.05, 0.05),
        Transparency = 1,
    }):Play()
    task.delay(0.065, function()
        if flash.Parent ~= nil then
            flash:Destroy()
        end
    end)
end

function VFXController.SpawnTracer(origin: Vector3, target: Vector3, color: Color3, width: number?): ()
    local delta = target - origin
    local len = delta.Magnitude
    if len < 0.2 then
        return
    end
    local w = width or 0.08
    local mid = origin + delta * 0.5
    local upRef = if math.abs(delta.Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
    local cf = CFrame.lookAt(mid, target, upRef)
    local beam = makePart(Vector3.new(w, w, len), cf, color, Enum.Material.Neon, 0.1)
    TweenService:Create(beam, TweenInfo.new(0.11, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Transparency = 1,
        Size = Vector3.new(0.01, 0.01, len),
    }):Play()
    task.delay(0.12, function()
        if beam.Parent ~= nil then
            beam:Destroy()
        end
    end)
end

function VFXController.SpawnImpact(pos: Vector3, normal: Vector3, color: Color3, isPaintball: boolean?): ()
    if isPaintball then
        local upRef = if math.abs(normal.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
        local splat = makePart(
            Vector3.new(2.2, 2.2, 0.08),
            CFrame.lookAt(pos + normal * 0.05, pos + normal * 2, upRef),
            color,
            Enum.Material.SmoothPlastic,
            0.05
        )
        splat.Shape = Enum.PartType.Cylinder
        splat.CFrame = CFrame.lookAt(pos + normal * 0.05, pos + normal * 2, upRef) * CFrame.Angles(0, math.rad(90), 0)
        table.insert(decalRing, splat)
        if #decalRing > MAX_DECALS then
            local old = table.remove(decalRing, 1)
            if old ~= nil and old.Parent ~= nil then
                old:Destroy()
            end
        end
        return
    end

    local spark = makePart(Vector3.new(0.45, 0.45, 0.45), CFrame.new(pos + normal * 0.15), color, Enum.Material.Neon, 0.1)
    spark.Shape = Enum.PartType.Ball
    TweenService:Create(spark, TweenInfo.new(0.16), {
        Size = Vector3.new(0.05, 0.05, 0.05),
        Transparency = 1,
    }):Play()
    task.delay(0.18, function()
        if spark.Parent ~= nil then
            spark:Destroy()
        end
    end)
end

function VFXController.SpawnShellCasing(portCf: CFrame?): ()
    if portCf == nil then
        return
    end
    local casing = Instance.new("Part")
    casing.Size = Vector3.new(0.08, 0.08, 0.22)
    casing.CFrame = portCf
    casing.Color = Color3.fromRGB(234, 179, 8)
    casing.Material = Enum.Material.Metal
    casing.CanCollide = false
    casing.CanQuery = false
    casing.CanTouch = false
    casing.Anchored = false
    casing.CastShadow = false
    casing.Parent = getVfxFolder()
    casing.AssemblyLinearVelocity = portCf.RightVector * 10 + portCf.UpVector * 6
    casing.AssemblyAngularVelocity = Vector3.new(12, 18, 8)
    task.delay(0.45, function()
        if casing.Parent ~= nil then
            casing:Destroy()
        end
    end)
end

function VFXController.SpawnAirRing(pos: Vector3): ()
    local ring = makePart(Vector3.new(4.2, 0.12, 4.2), CFrame.new(pos), HUDTheme.Tokens.color.allyCyan, Enum.Material.Neon, 0.25)
    ring.Shape = Enum.PartType.Cylinder
    ring.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
    TweenService:Create(ring, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = Vector3.new(0.12, 7.5, 7.5),
        Transparency = 1,
    }):Play()
    task.delay(0.30, function()
        if ring.Parent ~= nil then
            ring:Destroy()
        end
    end)
end

function VFXController.SpawnSlideSparks(pos: Vector3, _dir: Vector3): ()
    local puff = makePart(Vector3.new(1.1, 0.25, 1.1), CFrame.new(pos), Color3.fromRGB(250, 204, 21), Enum.Material.Neon, 0.3)
    TweenService:Create(puff, TweenInfo.new(0.22), {
        Size = Vector3.new(2.0, 0.05, 2.0),
        Transparency = 1,
    }):Play()
    task.delay(0.24, function()
        if puff.Parent ~= nil then
            puff:Destroy()
        end
    end)
end

function VFXController.SpawnDamageNumber(worldPos: Vector3, amount: number, isCrit: boolean): ()
    local settings = ClientState.Profile.settings
    if not settings.damageNumbersEnabled or amount <= 0 then
        return
    end
    local anchor = makePart(Vector3.new(0.1, 0.1, 0.1), CFrame.new(worldPos + Vector3.new(0, 1.2, 0)), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, 1)
    local bbg = Instance.new("BillboardGui")
    bbg.Size = UDim2.fromOffset(90, 36)
    bbg.AlwaysOnTop = true
    bbg.Adornee = anchor
    bbg.Parent = anchor

    local colorHex = if isCrit then settings.damageNumberCritHex else settings.damageNumberNormalHex
    local lbl = HUDTheme.MakeLabel(
        bbg,
        "DmgLabel",
        if isCrit then `{math.round(amount)}!` else `{math.round(amount)}`,
        HUDTheme.Tokens.font.numeric,
        if isCrit then 26 else 20,
        HUDTheme.FromHex(colorHex, Color3.new(1, 1, 1))
    )
    lbl.Size = UDim2.fromScale(1, 1)
    HUDTheme.AddTextStroke(lbl, 2)

    local riseGoal = anchor.CFrame + Vector3.new((math.random() - 0.5) * 1.4, 2.4, (math.random() - 0.5) * 1.4)
    TweenService:Create(anchor, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        CFrame = riseGoal,
    }):Play()
    TweenService:Create(lbl, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        TextTransparency = 1,
    }):Play()
    task.delay(0.58, function()
        if anchor.Parent ~= nil then
            anchor:Destroy()
        end
    end)
end

local function spawnZoneVisual(center: Vector3, radius: number, color: Color3, duration: number, isDome: boolean): ()
    local part = makePart(
        if isDome then Vector3.new(radius * 2, radius * 2, radius * 2) else Vector3.new(radius * 2, 0.35, radius * 2),
        CFrame.new(center),
        color,
        if isDome then Enum.Material.ForceField else Enum.Material.Neon,
        if isDome then 0.55 else 0.45
    )
    part.Shape = if isDome then Enum.PartType.Ball else Enum.PartType.Cylinder
    if not isDome then
        part.CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90))
    end
    table.insert(activeZoneVisuals, part)
    task.delay(duration, function()
        if part.Parent ~= nil then
            part:Destroy()
        end
    end)
end

function VFXController.Init(): ()
    if initialized then
        return
    end
    initialized = true

    MovementController.OnDoubleJump(function(pos: Vector3)
        VFXController.SpawnAirRing(pos)
    end)
    MovementController.OnSlideFx(function(pos: Vector3, dir: Vector3)
        VFXController.SpawnSlideSparks(pos, dir)
    end)

    ClientState.Subscribe("Match", function()
        local phase = ClientState.Match.phase
        if phase ~= lastSyncedPhase then
            lastSyncedPhase = phase
            if phase == "RoundCountdown" or phase == "Lobby" then
                VFXController.ClearRoundEffects()
            end
        end
    end)

    Remotes.Get("WeaponFx").OnClientEvent:Connect(function(
        rawShooterId: unknown,
        rawWeaponId: unknown,
        rawOrigin: unknown,
        rawHitPos: unknown,
        rawNormal: unknown,
        rawHitSomething: unknown,
        _rawRicochet: unknown,
        _rawHeadshot: unknown
    )
        if typeof(rawShooterId) ~= "number" or typeof(rawWeaponId) ~= "string" then
            return
        end
        if typeof(rawOrigin) ~= "Vector3" or typeof(rawHitPos) ~= "Vector3" then
            return
        end
        local spec = WeaponConfig.Get(rawWeaponId)
        local accent = if spec ~= nil
            then Color3.fromRGB(spec.accentColor.r, spec.accentColor.g, spec.accentColor.b)
            else Color3.fromRGB(255, 220, 120)
        local startPos = rawOrigin
        local isLocal = rawShooterId == localPlayer.UserId
        local skipLocalFlash = false
        if isLocal then
            local muzzlePos = ViewmodelController.GetMuzzleWorldPosition()
            if muzzlePos ~= nil then
                startPos = muzzlePos
            end
            if spec ~= nil and ClientState.IsAds and ClientState.IsCircularSniperScope(spec) then
                skipLocalFlash = true
            end
            if spec ~= nil and spec.slot ~= "Melee" and spec.slot ~= "Utility" and spec.id ~= "bow" and spec.id ~= "crossbow" then
                VFXController.SpawnShellCasing(ViewmodelController.GetEjectPortWorldCFrame())
            end
        else
            AudioFX.PlayLocal("WeaponFire", 0.32, AudioFX.GetWeaponFirePitch(rawWeaponId))
        end
        if not skipLocalFlash and (spec == nil or (spec.slot ~= "Melee" and spec.slot ~= "Utility")) then
            VFXController.SpawnMuzzleFlash(startPos, accent)
        end
        VFXController.SpawnTracer(startPos, rawHitPos, accent, if rawWeaponId == "energy_rifle" or rawWeaponId == "sniper" then 0.12 else 0.07)
        if rawHitSomething == true and typeof(rawNormal) == "Vector3" then
            VFXController.SpawnImpact(rawHitPos, rawNormal, accent, rawWeaponId == "paintball_gun")
        end
    end)

    Remotes.Get("ProjectileSpawn").OnClientEvent:Connect(function(
        rawId: unknown,
        _rawOwnerId: unknown,
        rawWeaponId: unknown,
        rawOrigin: unknown,
        rawVel: unknown,
        rawGravity: unknown,
        rawRadius: unknown,
        rawBounces: unknown,
        rawLifetime: unknown
    )
        if typeof(rawId) ~= "number" or typeof(rawWeaponId) ~= "string" or typeof(rawOrigin) ~= "Vector3" or typeof(rawVel) ~= "Vector3" then
            return
        end
        local spec = WeaponConfig.Get(rawWeaponId)
        local color = if spec ~= nil
            then Color3.fromRGB(spec.accentColor.r, spec.accentColor.g, spec.accentColor.b)
            else Color3.fromRGB(250, 204, 21)
        local radius = if typeof(rawRadius) == "number" then rawRadius else 0.4
        local orb = makePart(Vector3.new(radius * 2, radius * 2, radius * 2), CFrame.new(rawOrigin), color, Enum.Material.Neon, 0.05)
        orb.Shape = Enum.PartType.Ball
        activeProjectiles[rawId] = {
            id = rawId,
            weaponId = rawWeaponId,
            pos = rawOrigin,
            vel = rawVel,
            gravity = if typeof(rawGravity) == "number" then rawGravity else 0,
            radius = radius,
            bouncesLeft = if typeof(rawBounces) == "number" then rawBounces else 0,
            expiresAt = os.clock() + (if typeof(rawLifetime) == "number" then rawLifetime else 4),
            part = orb,
        }
    end)

    Remotes.Get("ProjectileImpact").OnClientEvent:Connect(function(
        rawId: unknown,
        rawCenter: unknown,
        rawNormal: unknown,
        rawWeaponId: unknown,
        rawRadius: unknown
    )
        if typeof(rawId) == "number" and activeProjectiles[rawId] ~= nil then
            local p = activeProjectiles[rawId]
            activeProjectiles[rawId] = nil
            if p.part.Parent ~= nil then
                p.part:Destroy()
            end
        end
        if typeof(rawCenter) ~= "Vector3" then
            return
        end
        local weaponId = if typeof(rawWeaponId) == "string" then rawWeaponId else "grenade"
        local radius = if typeof(rawRadius) == "number" then rawRadius else 8
        local normal = if typeof(rawNormal) == "Vector3" then rawNormal else Vector3.yAxis

        if weaponId == "smoke_grenade" then
            spawnZoneVisual(rawCenter, radius, Color3.fromRGB(148, 163, 184), 15.0, true)
        elseif weaponId == "molotov" or weaponId == "flare_gun" then
            spawnZoneVisual(rawCenter, radius, Color3.fromRGB(249, 115, 22), 7.0, false)
            AudioFX.PlayLocal("Explosion", 0.6)
        elseif weaponId == "flashbang" then
            VFXController.SpawnImpact(rawCenter, normal, Color3.new(1, 1, 1), false)
        elseif weaponId == "freeze_ray" then
            AudioFX.PlayLocal("Freeze", 0.8)
            spawnZoneVisual(rawCenter, math.max(4, radius * 0.5), Color3.fromRGB(56, 189, 248), 1.0, true)
        elseif weaponId == "paintball_gun" then
            local palette = {
                Color3.fromRGB(239, 68, 68),
                Color3.fromRGB(34, 197, 94),
                Color3.fromRGB(56, 189, 248),
                Color3.fromRGB(250, 204, 21),
                Color3.fromRGB(168, 85, 247),
            }
            VFXController.SpawnImpact(rawCenter, normal, palette[math.random(1, #palette)], true)
            local char = localPlayer.Character
            local root = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
            if root ~= nil and root:IsA("BasePart") and (root.Position - rawCenter).Magnitude <= 9.5 then
                VFXController.TriggerPaintSplatter()
            end
        elseif weaponId == "warpstone" then
            AudioFX.PlayLocal("Warpstone", 0.8)
            VFXController.SpawnAirRing(rawCenter)
        elseif radius >= 6 then
            AudioFX.PlayLocal("Explosion", 0.85)
            local blast = makePart(Vector3.new(2, 2, 2), CFrame.new(rawCenter), Color3.fromRGB(251, 146, 60), Enum.Material.Neon, 0.2)
            blast.Shape = Enum.PartType.Ball
            TweenService:Create(blast, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Size = Vector3.new(radius * 2, radius * 2, radius * 2),
                Transparency = 1,
            }):Play()
            task.delay(0.30, function()
                if blast.Parent ~= nil then
                    blast:Destroy()
                end
            end)
        else
            VFXController.SpawnImpact(rawCenter, normal, Color3.fromRGB(250, 204, 21), false)
        end
    end)

    Remotes.Get("DamageFeedback").OnClientEvent:Connect(function(
        _rawVictimId: unknown,
        rawDamage: unknown,
        rawIsHs: unknown,
        _rawKilled: unknown,
        rawHitPos: unknown,
        _rawWeaponId: unknown,
        rawFlag: unknown
    )
        if rawFlag == "KatanaDeflect" then
            AudioFX.PlayLocal("KatanaDeflect", 1.0)
            return
        elseif rawFlag == "RiotShield" then
            AudioFX.PlayLocal("ShieldBlock", 0.9)
            return
        end
        if typeof(rawDamage) == "number" and rawDamage > 0 and typeof(rawHitPos) == "Vector3" then
            VFXController.SpawnDamageNumber(rawHitPos, rawDamage, rawIsHs == true)
        end
    end)

    Remotes.Get("StatusEffect").OnClientEvent:Connect(function(
        rawUserId: unknown,
        rawEffect: unknown,
        rawDuration: unknown,
        _rawMag: unknown
    )
        if rawUserId ~= localPlayer.UserId or typeof(rawEffect) ~= "string" or typeof(rawDuration) ~= "number" then
            return
        end
        local now = os.clock()
        ClientState.ActiveStatusEffects[rawEffect] = now + rawDuration
        ClientState.Notify("StatusEffects")
        if rawEffect == "Blind" then
            blindTotal = math.max(0.2, rawDuration)
            blindUntil = now + blindTotal
            AudioFX.PlayLocal("Flashbang", 0.85)
        elseif rawEffect == "Freeze" then
            AudioFX.PlayLocal("Freeze", 0.9)
        elseif rawEffect == "SpeedBoost" then
            AudioFX.PlayLocal("WarHorn", 0.9)
        end
    end)

    Remotes.Get("AbilityEffect").OnClientEvent:Connect(function(
        rawUserId: unknown,
        rawName: unknown,
        rawPayload: unknown
    )
        if typeof(rawUserId) ~= "number" or typeof(rawName) ~= "string" then
            return
        end
        if rawName == "KatanaDeflect" then
            AudioFX.PlayLocal("KatanaDeflect", 0.65)
            local plr = Players:GetPlayerByUserId(rawUserId)
            local char = if plr ~= nil then plr.Character else nil
            local root = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
            if root ~= nil and root:IsA("BasePart") then
                spawnZoneVisual(root.Position, 3.2, HUDTheme.Tokens.color.allyCyan, 1.0, true)
            end
        elseif rawName == "Airblast" and typeof(rawPayload) == "table" then
            local p = rawPayload :: { origin: unknown, dir: unknown }
            if typeof(p.origin) == "Vector3" and typeof(p.dir) == "Vector3" then
                VFXController.SpawnTracer(p.origin, p.origin + p.dir * 22, Color3.fromRGB(186, 230, 253), 0.85)
            end
        elseif rawName == "BlastImpulse" and rawUserId == localPlayer.UserId and typeof(rawPayload) == "table" then
            local p = rawPayload :: { impulse: unknown }
            if typeof(p.impulse) == "Vector3" then
                MovementController.ApplyImpulse(p.impulse)
            end
        elseif rawName == "Move_DoubleJump" and rawUserId ~= localPlayer.UserId then
            local plr = Players:GetPlayerByUserId(rawUserId)
            local char = if plr ~= nil then plr.Character else nil
            local root = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
            if root ~= nil and root:IsA("BasePart") then
                VFXController.SpawnAirRing(root.Position - Vector3.new(0, 2.5, 0))
            end
        end
    end)

    RunService.Heartbeat:Connect(function(rawDt: number)
        local dt = math.min(rawDt, 0.05)
        local now = os.clock()

        -- Step visual client projectiles cleanly (reusing module RaycastParams)
        worldProjParams.FilterDescendantsInstances = { getVfxFolder() }

        for id, proj in activeProjectiles do
            if now >= proj.expiresAt or proj.part.Parent == nil then
                if proj.part.Parent ~= nil then
                    proj.part:Destroy()
                end
                activeProjectiles[id] = nil
                continue
            end
            local nextPos, nextVel = CombatMath.StepProjectile(proj.pos, proj.vel, proj.gravity, dt)
            local hit = Workspace:Raycast(proj.pos, nextPos - proj.pos, worldProjParams)
            if hit ~= nil and proj.bouncesLeft > 0 then
                proj.bouncesLeft -= 1
                nextPos = hit.Position + hit.Normal * 0.15
                nextVel = CombatMath.ReflectVelocity(nextVel, hit.Normal, 0.55)
            end
            proj.pos = nextPos
            proj.vel = nextVel
            proj.part.CFrame = CFrame.new(nextPos)
        end

        -- Screen status overlays
        if flashOverlay ~= nil then
            if now < blindUntil then
                local rem = math.clamp((blindUntil - now) / blindTotal, 0, 1)
                flashOverlay.Visible = true
                flashOverlay.BackgroundColor3 = if ClientState.Profile.settings.darkFlashbang
                    then Color3.fromRGB(10, 12, 18)
                    else Color3.new(1, 1, 1)
                flashOverlay.BackgroundTransparency = math.clamp(1 - rem * 1.15, 0, 1)
            else
                flashOverlay.Visible = false
            end
        end

        if frostOverlay ~= nil then
            local frozenRem = math.max(0, (ClientState.ActiveStatusEffects.Freeze or 0) - now)
            local slowRem = math.max(0, (ClientState.ActiveStatusEffects.Slow or 0) - now)
            local showFrost = frozenRem > 0 or slowRem > 0
            frostOverlay.Visible = showFrost
            if showFrost then
                local edgeT = if frozenRem > 0 then 0.15 else 0.55
                for _, edge in frostEdges do
                    edge.BackgroundTransparency = edgeT
                end
            end
        end

        if burnOverlay ~= nil then
            local burnRem = math.max(0, (ClientState.ActiveStatusEffects.Burn or 0) - now)
            burnOverlay.Visible = burnRem > 0
            if burnRem > 0 then
                local pulse = 0.28 + math.sin(now * 10) * 0.10
                for _, edge in burnEdges do
                    edge.BackgroundTransparency = pulse
                end
            end
        end

        if lowHpOverlay ~= nil then
            local low = ClientState.CurrentHealth > 0 and ClientState.CurrentHealth <= 45
            local hitPulse = now < dmgFlashUntil
            lowHpOverlay.Visible = low or hitPulse
            if low or hitPulse then
                local edgeT = if hitPulse
                    then math.clamp(0.15 + (1 - (dmgFlashUntil - now) / 0.35) * 0.55, 0.15, 0.75)
                    else (0.35 + math.sin(now * 6) * 0.12)
                for _, edge in lowHpEdges do
                    edge.BackgroundTransparency = edgeT
                end
            end
        end
    end)
end

return table.freeze(VFXController)
