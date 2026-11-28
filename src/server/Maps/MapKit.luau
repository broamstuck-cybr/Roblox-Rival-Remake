--!strict

local CollectionService = game:GetService("CollectionService")

local ArchKit = require("../ArchKit")

export type ArchLayers = {
    primary: Folder,
    sub: Folder,
    joinery: Folder,
    micro: Folder,
}

local MapKit = {}

-- Cohesive RIVALS Material & Color Palette (clean contrast, zero neon overload)
MapKit.COL = table.freeze({
    ARENA_WHITE = Color3.fromRGB(238, 241, 246),
    ARENA_GRID = Color3.fromRGB(196, 204, 216),
    ARENA_MID = Color3.fromRGB(148, 158, 174),
    ARENA_WALL = Color3.fromRGB(224, 228, 236),
    SLATE = Color3.fromRGB(44, 50, 62),
    SLATE_DARK = Color3.fromRGB(24, 28, 36),
    SLATE_MID = Color3.fromRGB(72, 82, 98),
    CONCRETE = Color3.fromRGB(168, 174, 184),
    CONCRETE_DARK = Color3.fromRGB(112, 118, 128),
    ASPHALT = Color3.fromRGB(48, 52, 60),
    STEEL = Color3.fromRGB(132, 142, 158),
    RUST_RED = Color3.fromRGB(186, 54, 46),
    BARREL_RED = Color3.fromRGB(224, 44, 44),
    CRANE_YELLOW = Color3.fromRGB(238, 178, 32),
    BUS_YELLOW = Color3.fromRGB(248, 196, 36),
    SENSEI_YELLOW = Color3.fromRGB(250, 204, 21),
    NOSNIY_PURPLE = Color3.fromRGB(168, 85, 247),
    RANKED_PURPLE = Color3.fromRGB(147, 51, 234),
    ALLY_CYAN = Color3.fromRGB(0, 210, 255),
    ENEMY_RED = Color3.fromRGB(239, 68, 68),
    HEALTH_GREEN = Color3.fromRGB(34, 197, 94),
    WOOD_WARM = Color3.fromRGB(142, 94, 52),
    WOOD_DARK = Color3.fromRGB(98, 62, 34),
    BRICK_TAN = Color3.fromRGB(184, 148, 108),
    CLASSIC_GREEN = Color3.fromRGB(76, 154, 68),
    CLASSIC_STONE = Color3.fromRGB(128, 134, 142),
    CLASSIC_BLACK = Color3.fromRGB(36, 38, 44),
    CLASSIC_SAND = Color3.fromRGB(214, 188, 126),
    SPLASH_BLUE = Color3.fromRGB(42, 166, 238),
    SPLASH_CORAL = Color3.fromRGB(248, 108, 76),
    SPLASH_LIME = Color3.fromRGB(92, 218, 96),
    SPLASH_WATER = Color3.fromRGB(24, 168, 224),
    DOCKS_WATER = Color3.fromRGB(18, 84, 128),
    BACKROOMS_WALL = Color3.fromRGB(204, 188, 118),
    BACKROOMS_TRIM = Color3.fromRGB(156, 140, 84),
    BACKROOMS_CARPET = Color3.fromRGB(172, 158, 104),
    OBSIDIAN = Color3.fromRGB(26, 24, 34),
    BASALT = Color3.fromRGB(48, 42, 56),
    LAVA = Color3.fromRGB(244, 96, 28),
    GOLD = Color3.fromRGB(255, 197, 0),
    WHITE = Color3.fromRGB(246, 248, 252),
})

function MapKit.CreateLayers(parent: Instance): ArchLayers
    local primary = Instance.new("Folder")
    primary.Name = "PrimaryFrame"
    primary.Parent = parent

    local sub = Instance.new("Folder")
    sub.Name = "StructuralSubAssemblies"
    sub.Parent = parent

    local joinery = Instance.new("Folder")
    joinery.Name = "MechanicalJoinery"
    joinery.Parent = parent

    local micro = Instance.new("Folder")
    micro.Name = "SurfaceMicroDetails"
    micro.Parent = parent

    return {
        primary = primary,
        sub = sub,
        joinery = joinery,
        micro = micro,
    }
end

function MapKit.MakePart(
    parent: Instance,
    name: string,
    size: Vector3,
    cf: CFrame,
    color: Color3,
    material: Enum.Material?,
    transparency: number?,
    canCollide: boolean?
): Part
    local isThin = math.min(size.X, size.Y, size.Z) < 0.35
    local mat = material or Enum.Material.SmoothPlastic
    local collide = if canCollide ~= nil then canCollide else true
    return ArchKit.CreatePart({
        name = name,
        size = size,
        cframe = cf,
        color = color,
        material = mat,
        transparency = transparency,
        canCollide = collide,
        castShadow = not isThin and mat ~= Enum.Material.Neon and collide,
        parent = parent,
    })
end

function MapKit.MakeWedge(
    parent: Instance,
    name: string,
    size: Vector3,
    cf: CFrame,
    color: Color3,
    material: Enum.Material?
): WedgePart
    return ArchKit.CreateWedge({
        name = name,
        size = size,
        cframe = cf,
        color = color,
        material = material or Enum.Material.SmoothPlastic,
        canCollide = true,
        parent = parent,
    })
end

function MapKit.AddPointLight(parent: BasePart, color: Color3, brightness: number, range: number): PointLight
    local light = Instance.new("PointLight")
    light.Name = "FixtureLight"
    light.Color = color
    light.Brightness = brightness
    light.Range = range
    light.Shadows = false
    CollectionService:AddTag(light, "ArenaLight")
    light.Parent = parent
    return light
end

function MapKit.AddBillboard(adorn: BasePart, text: string, accent: Color3, studsUp: number?): TextLabel
    local bb = Instance.new("BillboardGui")
    bb.Name = "Sign"
    bb.Size = UDim2.fromOffset(220, 60)
    bb.StudsOffset = Vector3.new(0, studsUp or 5.5, 0)
    bb.AlwaysOnTop = true
    bb.MaxDistance = 135

    local bg = Instance.new("Frame")
    bg.Size = UDim2.fromScale(1, 1)
    bg.BackgroundColor3 = Color3.fromRGB(17, 20, 28)
    bg.BackgroundTransparency = 0.14
    bg.BorderSizePixel = 0
    bg.Parent = bb

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = bg

    local stroke = Instance.new("UIStroke")
    stroke.Color = accent
    stroke.Thickness = 2
    stroke.Parent = bg

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.fromScale(1, 1)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(248, 250, 252)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextScaled = true
    lbl.Parent = bg

    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 8)
    pad.PaddingTop = UDim.new(0, 4)
    pad.PaddingBottom = UDim.new(0, 4)
    pad.Parent = lbl

    bb.Parent = adorn
    return lbl
end

-- Signature RIVALS White-Grid Floor Deck (non-coplanar 0.06/0.07/0.08 stud strips, zero z-fighting)
function MapKit.AddArenaGridFloor(
    L: ArchLayers,
    ox: number,
    oy: number,
    oz: number,
    sizeX: number,
    sizeZ: number,
    gridStep: number,
    baseColor: Color3,
    gridColor: Color3,
    midColor: Color3
): Part
    local deck = MapKit.MakePart(
        L.primary,
        "ArenaGridDeck",
        Vector3.new(sizeX, 4, sizeZ),
        CFrame.new(ox, oy - 2, oz),
        baseColor,
        Enum.Material.SmoothPlastic
    )

    local halfX = math.floor(sizeX * 0.5 / gridStep) * gridStep
    local halfZ = math.floor(sizeZ * 0.5 / gridStep) * gridStep

    for gx = -halfX, halfX, gridStep do
        if math.abs(gx) <= sizeX * 0.48 then
            -- Bottom at oy - 0.02, top at oy + 0.06 (zero z-fighting)
            MapKit.MakePart(
                L.micro,
                `GridX_{gx}`,
                Vector3.new(0.24, 0.08, sizeZ - 2),
                CFrame.new(ox + gx, oy + 0.02, oz),
                gridColor,
                Enum.Material.SmoothPlastic,
                nil,
                false
            )
        end
    end

    for gz = -halfZ, halfZ, gridStep do
        if gz ~= 0 and math.abs(gz) <= sizeZ * 0.48 then
            -- Slightly higher top (oy + 0.07) so X/Z intersections never flicker
            MapKit.MakePart(
                L.micro,
                `GridZ_{gz}`,
                Vector3.new(sizeX - 2, 0.08, 0.24),
                CFrame.new(ox, oy + 0.03, oz + gz),
                gridColor,
                Enum.Material.SmoothPlastic,
                nil,
                false
            )
        end
    end

    -- Center divider line (proud by 0.09 studs)
    MapKit.MakePart(
        L.micro,
        "MidfieldDivider",
        Vector3.new(sizeX - 2, 0.10, 0.9),
        CFrame.new(ox, oy + 0.04, oz),
        midColor,
        Enum.Material.SmoothPlastic,
        nil,
        false
    )

    return deck
end

-- Multi-layered architectural cover block (0.12-0.24 stud non-coplanar trims)
function MapKit.AddLayeredBlock(
    L: ArchLayers,
    name: string,
    cf: CFrame,
    size: Vector3,
    bodyCol: Color3,
    bodyMat: Enum.Material,
    trimCol: Color3,
    capCol: Color3
): Part
    local core = MapKit.MakePart(L.primary, `{name}_Core`, size, cf, bodyCol, bodyMat)
    MapKit.MakePart(
        L.sub,
        `{name}_Plinth`,
        Vector3.new(size.X + 0.36, 0.44, size.Z + 0.36),
        cf * CFrame.new(0, -size.Y * 0.5 + 0.22, 0),
        trimCol,
        Enum.Material.Metal
    )
    MapKit.MakePart(
        L.sub,
        `{name}_Cap`,
        Vector3.new(size.X + 0.28, 0.24, size.Z + 0.28),
        cf * CFrame.new(0, size.Y * 0.5 + 0.10, 0),
        capCol,
        Enum.Material.SmoothPlastic
    )
    for _, side in { -1, 1 } do
        MapKit.MakePart(
            L.joinery,
            `{name}_Rib_{side}`,
            Vector3.new(0.22, math.max(0.4, size.Y - 0.5), size.Z + 0.20),
            cf * CFrame.new(side * (size.X * 0.5 - 0.06), 0, 0),
            trimCol,
            Enum.Material.Metal,
            nil,
            false
        )
    end
    MapKit.MakePart(
        L.micro,
        `{name}_TrimStrip`,
        Vector3.new(math.max(0.6, size.X - 0.6), 0.14, size.Z + 0.24),
        cf * CFrame.new(0, size.Y * 0.5 - 0.24, 0),
        capCol,
        Enum.Material.SmoothPlastic,
        nil,
        false
    )
    return core
end

function MapKit.AddSlideRamp(
    L: ArchLayers,
    name: string,
    size: Vector3,
    cf: CFrame,
    rampCol: Color3,
    trimCol: Color3,
    outRamps: { BasePart }
): WedgePart
    local slopeDeg = math.deg(math.atan2(size.Y, size.Z))
    local ramp = MapKit.MakeWedge(L.primary, name, size, cf, rampCol, Enum.Material.SmoothPlastic)
    ramp:SetAttribute("RampSlopeDeg", slopeDeg)
    ramp:SetAttribute("RampBoostMultiplier", 1.48)
    CollectionService:AddTag(ramp, "SlideRamp")
    table.insert(outRamps, ramp)

    local slopeLen = math.sqrt(size.Y * size.Y + size.Z * size.Z)
    local slopePitch = math.atan2(size.Y, size.Z)
    for _, side in { -1, 1 } do
        local curbX = side * (size.X * 0.5 + 0.34)
        MapKit.MakeWedge(
            L.sub,
            `{name}_Curb_{side}`,
            Vector3.new(0.68, size.Y + 0.35, size.Z),
            cf * CFrame.new(curbX, 0.175, 0),
            trimCol,
            Enum.Material.Metal
        )
        MapKit.MakePart(
            L.micro,
            `{name}_Rail_{side}`,
            Vector3.new(0.16, 0.14, math.max(1, slopeLen - 0.6)),
            cf * CFrame.new(curbX, 0.36, 0) * CFrame.Angles(slopePitch, 0, 0),
            trimCol,
            Enum.Material.SmoothPlastic,
            nil,
            false
        )
    end
    return ramp
end

function MapKit.AddJumpPad(
    L: ArchLayers,
    name: string,
    floorPos: Vector3,
    accent: Color3,
    outPads: { BasePart }
): BasePart
    MapKit.MakePart(
        L.sub,
        `{name}_Base`,
        Vector3.new(8.6, 0.45, 8.6),
        CFrame.new(floorPos + Vector3.new(0, 0.225, 0)),
        MapKit.COL.SLATE,
        Enum.Material.Metal
    )
    local pad = MapKit.MakePart(
        L.micro,
        name,
        Vector3.new(6.8, 0.32, 6.8),
        CFrame.new(floorPos + Vector3.new(0, 0.54, 0)),
        accent,
        Enum.Material.Neon
    )
    pad:SetAttribute("JumpBoost", 96)
    CollectionService:AddTag(pad, "JumpPad")
    MapKit.AddPointLight(pad, accent, 1.0, 16)
    table.insert(outPads, pad)
    return pad
end

function MapKit.AddExplosiveBarrel(
    L: ArchLayers,
    name: string,
    basePos: Vector3,
    outBarrels: { BasePart },
    outCanisters: { BasePart }
): BasePart
    local cf = CFrame.new(basePos + Vector3.new(0, 2.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
    local barrel = ArchKit.CreateCylinder({
        name = name,
        length = 4.2,
        diameter = 2.6,
        cframe = cf,
        color = MapKit.COL.BARREL_RED,
        material = Enum.Material.Metal,
        canCollide = true,
        parent = L.sub,
    })
    barrel:SetAttribute("IsExplosiveBarrel", true)
    barrel:SetAttribute("Health", 50)
    barrel:SetAttribute("MaxHealth", 50)
    barrel:SetAttribute("BarrelDestroyed", false)
    barrel:SetAttribute("Damage", 75)
    barrel:SetAttribute("Radius", 16)
    barrel:SetAttribute("HomeCFrame", cf)
    CollectionService:AddTag(barrel, "ExplosiveBarrel")
    CollectionService:AddTag(barrel, "ExplosiveCanister")
    table.insert(outBarrels, barrel)
    table.insert(outCanisters, barrel)
    return barrel
end

function MapKit.AddBreakableWindow(
    L: ArchLayers,
    name: string,
    size: Vector3,
    cf: CFrame,
    outWindows: { BasePart }
): BasePart
    local win = MapKit.MakePart(
        L.sub,
        name,
        size,
        cf,
        Color3.fromRGB(162, 212, 240),
        Enum.Material.Glass,
        0.45,
        true
    )
    win:SetAttribute("IsBreakableWindow", true)
    win:SetAttribute("Broken", false)
    win:SetAttribute("WindowHp", 20)
    CollectionService:AddTag(win, "BreakableWindow")
    table.insert(outWindows, win)
    return win
end

function MapKit.AddLadder(L: ArchLayers, name: string, basePos: Vector3, height: number, yawRad: number): TrussPart
    local truss = Instance.new("TrussPart")
    truss.Name = name
    truss.Size = Vector3.new(2.2, height, 2.2)
    truss.CFrame = CFrame.new(basePos + Vector3.new(0, height * 0.5, 0)) * CFrame.Angles(0, yawRad, 0)
    truss.Color = MapKit.COL.SLATE_MID
    truss.Material = Enum.Material.Metal
    truss.Style = Enum.Style.AlternatingSupports
    truss.Anchored = true
    truss.CanCollide = true
    truss.Parent = L.joinery
    return truss
end

function MapKit.AddZipline(
    L: ArchLayers,
    name: string,
    pStart: Vector3,
    pEnd: Vector3,
    outZiplines: { Model }
): Model
    local m = Instance.new("Model")
    m.Name = name
    m.Parent = L.joinery

    local startPart = MapKit.MakePart(m, "StartPoint", Vector3.new(1.4, 2.2, 1.4), CFrame.new(pStart), MapKit.COL.SLATE_DARK, Enum.Material.Metal)
    local endPart = MapKit.MakePart(m, "EndPoint", Vector3.new(1.4, 2.2, 1.4), CFrame.new(pEnd), MapKit.COL.SLATE_DARK, Enum.Material.Metal)
    local delta = pEnd - pStart
    local len = delta.Magnitude
    local mid = (pStart + pEnd) * 0.5
    local upAxis = if len > 1e-3 and math.abs(delta.Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
    local cableCf = if len > 1e-3 then CFrame.lookAt(mid, pEnd, upAxis) else CFrame.new(mid)
    local cable = MapKit.MakePart(m, "Cable", Vector3.new(0.28, 0.28, math.max(1, len)), cableCf, MapKit.COL.CLASSIC_BLACK, Enum.Material.Metal, nil, false)

    m.PrimaryPart = cable
    m:SetAttribute("StartPos", pStart)
    m:SetAttribute("EndPos", pEnd)
    startPart:SetAttribute("ZiplinePartner", pEnd)
    endPart:SetAttribute("ZiplinePartner", pStart)
    CollectionService:AddTag(m, "Zipline")
    CollectionService:AddTag(cable, "ZiplineCable")
    table.insert(outZiplines, m)
    return m
end

function MapKit.AddTrampoline(
    L: ArchLayers,
    name: string,
    size: Vector3,
    cf: CFrame,
    color: Color3,
    mat: Enum.Material,
    transparency: number?,
    isWeakWater: boolean,
    outTramps: { BasePart }
): BasePart
    local tramp = MapKit.MakePart(L.primary, name, size, cf, color, mat, transparency, true)
    tramp:SetAttribute("IsWeakWaterTrampoline", isWeakWater)
    tramp:SetAttribute("BounceVelocity", if isWeakWater then 44 else 74)
    CollectionService:AddTag(tramp, "Trampoline")
    table.insert(outTramps, tramp)
    return tramp
end

function MapKit.AddHazardWater(L: ArchLayers, name: string, size: Vector3, cf: CFrame, outWater: { BasePart }): BasePart
    local water = MapKit.MakePart(L.primary, name, size, cf, MapKit.COL.DOCKS_WATER, Enum.Material.Glass, 0.16, false)
    water:SetAttribute("InstantEliminate", true)
    CollectionService:AddTag(water, "HazardWater")
    table.insert(outWater, water)
    return water
end

function MapKit.AddBounceLava(L: ArchLayers, name: string, size: Vector3, cf: CFrame, outLava: { BasePart }): BasePart
    local lava = MapKit.MakePart(L.primary, name, size, cf, MapKit.COL.LAVA, Enum.Material.CrackedLava, nil, true)
    lava:SetAttribute("MinDamage", 10)
    lava:SetAttribute("MaxDamage", 70)
    lava:SetAttribute("BounceVelocity", 82)
    CollectionService:AddTag(lava, "BounceLava")
    table.insert(outLava, lava)
    return lava
end

function MapKit.AddOobZone(L: ArchLayers, name: string, size: Vector3, cf: CFrame, warningText: string, outOob: { BasePart }): BasePart
    local zone = MapKit.MakePart(L.micro, name, size, cf, MapKit.COL.ENEMY_RED, Enum.Material.SmoothPlastic, 1, false)
    zone.CanQuery = false
    zone:SetAttribute("OobWarning", warningText)
    CollectionService:AddTag(zone, "OobZone")
    table.insert(outOob, zone)
    return zone
end

function MapKit.AddJumpShard(L: ArchLayers, name: string, pos: Vector3, outShards: { BasePart }): BasePart
    local shard = MapKit.MakePart(
        L.micro,
        name,
        Vector3.new(1.5, 2.6, 1.5),
        CFrame.new(pos) * CFrame.Angles(math.rad(16), math.rad(45), 0),
        MapKit.COL.ALLY_CYAN,
        Enum.Material.Neon,
        0.1,
        false
    )
    shard:SetAttribute("Collected", false)
    CollectionService:AddTag(shard, "JumpShard")
    MapKit.AddPointLight(shard, MapKit.COL.ALLY_CYAN, 1.4, 18)
    table.insert(outShards, shard)
    return shard
end

function MapKit.AddTeamSpawns(
    parent: Instance,
    ox: number,
    oy: number,
    oz: number,
    zDist: number,
    xSpan: number?,
    spawnYOffset: number?
): ({ SpawnLocation }, { SpawnLocation })
    local dx = xSpan or 12
    local sy = oy + (spawnYOffset or 3.2)
    local teamA: { SpawnLocation } = {}
    local teamB: { SpawnLocation } = {}

    local offsets = { 0, -dx, dx, -dx * 2, dx * 2 }
    for i, xOff in offsets do
        table.insert(teamA, ArchKit.CreateSpawn(`TeamA_Spawn_{i}`, CFrame.new(ox + xOff, sy, oz - zDist) * CFrame.Angles(0, math.pi, 0), BrickColor.new("Bright blue"), parent))
        table.insert(teamB, ArchKit.CreateSpawn(`TeamB_Spawn_{i}`, CFrame.new(ox + xOff, sy, oz + zDist), BrickColor.new("Bright red"), parent))
    end
    return teamA, teamB
end

function MapKit.AddTriTeamSpawns(
    parent: Instance,
    ox: number,
    oy: number,
    oz: number,
    radiusX: number,
    radiusZ: number
): { SpawnLocation }
    local sy = oy + 3.2
    return {
        ArchKit.CreateSpawn("TeamC_Spawn_1", CFrame.new(ox - radiusX, sy, oz) * CFrame.Angles(0, -math.pi * 0.5, 0), BrickColor.new("Bright yellow"), parent),
        ArchKit.CreateSpawn("TeamC_Spawn_2", CFrame.new(ox - radiusX, sy, oz - 12) * CFrame.Angles(0, -math.pi * 0.5, 0), BrickColor.new("Bright yellow"), parent),
        ArchKit.CreateSpawn("TeamC_Spawn_3", CFrame.new(ox + radiusX, sy, oz + radiusZ * 0.15) * CFrame.Angles(0, math.pi * 0.5, 0), BrickColor.new("Bright yellow"), parent),
    }
end

function MapKit.AddFfaSpawns(
    parent: Instance,
    ox: number,
    oy: number,
    oz: number,
    rx: number,
    rz: number,
    yOff: number?
): { SpawnLocation }
    local sy = oy + (yOff or 3.2)
    local coords = {
        { 0, -rz, math.pi },
        { 0, rz, 0 },
        { -rx, 0, -math.pi * 0.5 },
        { rx, 0, math.pi * 0.5 },
        { -rx * 0.7, -rz * 0.7, math.pi * 0.75 },
        { rx * 0.7, -rz * 0.7, -math.pi * 0.75 },
        { -rx * 0.7, rz * 0.7, -math.pi * 0.25 },
        { rx * 0.7, rz * 0.7, math.pi * 0.25 },
    }
    local out: { SpawnLocation } = {}
    for i, c in coords do
        table.insert(out, ArchKit.CreateSpawn(`FFA_Spawn_{i}`, CFrame.new(ox + c[1], sy, oz + c[2]) * CFrame.Angles(0, c[3], 0), nil, parent))
    end
    return out
end

function MapKit.AddSpawnBarrier(L: ArchLayers, name: string, size: Vector3, cf: CFrame, color: Color3): BasePart
    -- Kept non-colliding initially so combat/movement is never soft-locked when round begins
    local bar = MapKit.MakePart(L.micro, name, size, cf, color, Enum.Material.ForceField, 0.85, false)
    bar.CanQuery = false
    CollectionService:AddTag(bar, "ArenaBarrier")
    return bar
end

-- Build a clean blocky R15-proportioned NPC or Range Dummy with Humanoid + RootPart + Head
function MapKit.BuildBlockyNpc(
    parent: Instance,
    spawnCf: CFrame,
    name: string,
    suitColor: Color3,
    skinColor: Color3,
    accentColor: Color3,
    maxHp: number,
    propText: string?
): (Model, Humanoid, BasePart)
    local m = Instance.new("Model")
    m.Name = name

    local hrp = MapKit.MakePart(m, "HumanoidRootPart", Vector3.new(2.0, 2.0, 1.0), spawnCf, suitColor, Enum.Material.SmoothPlastic, 0, true)
    MapKit.MakePart(m, "TorsoDetail", Vector3.new(2.08, 1.75, 1.08), spawnCf * CFrame.new(0, 0.05, 0), accentColor, Enum.Material.SmoothPlastic, 0, false)
    MapKit.MakePart(m, "LeftLeg", Vector3.new(0.88, 2.0, 0.92), spawnCf * CFrame.new(-0.52, -2.0, 0), MapKit.COL.SLATE_DARK, Enum.Material.SmoothPlastic, 0, false)
    MapKit.MakePart(m, "RightLeg", Vector3.new(0.88, 2.0, 0.92), spawnCf * CFrame.new(0.52, -2.0, 0), MapKit.COL.SLATE_DARK, Enum.Material.SmoothPlastic, 0, false)
    MapKit.MakePart(m, "LeftArm", Vector3.new(0.82, 1.85, 0.88), spawnCf * CFrame.new(-1.45, 0.05, 0), suitColor, Enum.Material.SmoothPlastic, 0, false)
    MapKit.MakePart(m, "RightArm", Vector3.new(0.82, 1.85, 0.88), spawnCf * CFrame.new(1.45, 0.05, 0), suitColor, Enum.Material.SmoothPlastic, 0, false)

    local _head = MapKit.MakePart(m, "Head", Vector3.new(1.32, 1.32, 1.32), spawnCf * CFrame.new(0, 1.75, 0), skinColor, Enum.Material.SmoothPlastic, 0, true)
    MapKit.MakePart(m, "EyeL", Vector3.new(0.18, 0.24, 0.08), spawnCf * CFrame.new(-0.26, 1.82, -0.66), MapKit.COL.SLATE_DARK, Enum.Material.SmoothPlastic, 0, false)
    MapKit.MakePart(m, "EyeR", Vector3.new(0.18, 0.24, 0.08), spawnCf * CFrame.new(0.26, 1.82, -0.66), MapKit.COL.SLATE_DARK, Enum.Material.SmoothPlastic, 0, false)

    if propText ~= nil then
        local book = MapKit.MakePart(m, "HeldProp", Vector3.new(1.1, 0.85, 0.18), spawnCf * CFrame.new(0.95, 0.15, -0.75) * CFrame.Angles(math.rad(-22), math.rad(15), 0), accentColor, Enum.Material.SmoothPlastic, 0, false)
        ArchKit.AddSurfaceText(book, Enum.NormalId.Front, propText, MapKit.COL.WHITE, MapKit.COL.SLATE_DARK, 0.05)
    end

    local hum = Instance.new("Humanoid")
    hum.MaxHealth = maxHp
    hum.Health = maxHp
    hum.BreakJointsOnDeath = false
    hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
    hum.Parent = m
    -- WHY: Disable permanent Dead state on anchored NPCs/Range Dummies so server-side HP reset revives cleanly
    pcall(function()
        hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
    end)

    m.PrimaryPart = hrp
    m:SetAttribute("HomeCFrame", spawnCf)
    m.Parent = parent
    return m, hum, hrp
end

-- Build a 2-story climbable building with accessible doorways, interior floor, rooftop ladder & breakable windows
function MapKit.AddTwoStoryBuilding(
    L: ArchLayers,
    name: string,
    centerBase: Vector3,
    sizeX: number,
    sizeZ: number,
    wallCol: Color3,
    roofCol: Color3,
    trimCol: Color3,
    ladderYaw: number,
    outWindows: { BasePart }
)
    local h1 = 11
    local h2 = 11
    local totalH = h1 + h2
    local hx, hz = sizeX * 0.5, sizeZ * 0.5

    -- Ground slab + 2nd floor (offset +1.8X to leave clean interior ladder stairwell) + roof slab
    MapKit.MakePart(L.primary, `{name}_Floor1`, Vector3.new(sizeX, 0.8, sizeZ), CFrame.new(centerBase + Vector3.new(0, 0.4, 0)), MapKit.COL.CONCRETE_DARK, Enum.Material.Concrete)
    MapKit.MakePart(L.primary, `{name}_Floor2`, Vector3.new(math.max(6, sizeX - 6.8), 0.9, sizeZ - 3.6), CFrame.new(centerBase + Vector3.new(1.8, h1, 0)), MapKit.COL.CONCRETE, Enum.Material.Concrete)
    MapKit.MakePart(L.primary, `{name}_Roof`, Vector3.new(sizeX + 0.5, 1.0, sizeZ + 0.5), CFrame.new(centerBase + Vector3.new(0, totalH + 0.5, 0)), roofCol, Enum.Material.Metal)
    MapKit.MakePart(L.sub, `{name}_RoofTrim`, Vector3.new(sizeX + 0.8, 0.22, sizeZ + 0.8), CFrame.new(centerBase + Vector3.new(0, totalH + 1.11, 0)), trimCol, Enum.Material.Metal, nil, false)

    -- 4 perimeter walls with wide ground-floor doorways + 2nd-floor breakable sniper windows
    for _, sideZ in { -1, 1 } do
        local wz = centerBase.Z + sideZ * (hz - 0.7)
        -- Ground pillars flanking doorway
        MapKit.MakePart(L.primary, `{name}_PillarZ_{sideZ}_L`, Vector3.new(sizeX * 0.34, h1, 1.4), CFrame.new(centerBase.X - sizeX * 0.33, centerBase.Y + h1 * 0.5, wz), wallCol, Enum.Material.Concrete)
        MapKit.MakePart(L.primary, `{name}_PillarZ_{sideZ}_R`, Vector3.new(sizeX * 0.34, h1, 1.4), CFrame.new(centerBase.X + sizeX * 0.33, centerBase.Y + h1 * 0.5, wz), wallCol, Enum.Material.Concrete)
        -- 2nd floor flanks + window lintel/sill + breakable window
        MapKit.MakePart(L.primary, `{name}_UpWallL_{sideZ}`, Vector3.new(sizeX * 0.28, h2, 1.4), CFrame.new(centerBase.X - sizeX * 0.36, centerBase.Y + h1 + h2 * 0.5, wz), wallCol, Enum.Material.Concrete)
        MapKit.MakePart(L.primary, `{name}_UpWallR_{sideZ}`, Vector3.new(sizeX * 0.28, h2, 1.4), CFrame.new(centerBase.X + sizeX * 0.36, centerBase.Y + h1 + h2 * 0.5, wz), wallCol, Enum.Material.Concrete)
        MapKit.MakePart(L.sub, `{name}_WinSill_{sideZ}`, Vector3.new(sizeX * 0.44, 3.2, 1.4), CFrame.new(centerBase.X, centerBase.Y + h1 + 1.6, wz), wallCol, Enum.Material.Concrete)
        MapKit.MakePart(L.sub, `{name}_WinHead_{sideZ}`, Vector3.new(sizeX * 0.44, 2.2, 1.4), CFrame.new(centerBase.X, centerBase.Y + totalH - 1.1, wz), wallCol, Enum.Material.Concrete)
        MapKit.AddBreakableWindow(L, `{name}_Window_{sideZ}`, Vector3.new(sizeX * 0.44, 5.6, 0.35), CFrame.new(centerBase.X, centerBase.Y + h1 + 6.0, wz), outWindows)
    end

    for _, sideX in { -1, 1 } do
        local wx = centerBase.X + sideX * (hx - 0.7)
        MapKit.MakePart(L.primary, `{name}_SideWallA_{sideX}`, Vector3.new(1.4, totalH, sizeZ * 0.32), CFrame.new(wx, centerBase.Y + totalH * 0.5, centerBase.Z - sizeZ * 0.34), wallCol, Enum.Material.Concrete)
        MapKit.MakePart(L.primary, `{name}_SideWallB_{sideX}`, Vector3.new(1.4, totalH, sizeZ * 0.32), CFrame.new(wx, centerBase.Y + totalH * 0.5, centerBase.Z + sizeZ * 0.34), wallCol, Enum.Material.Concrete)
        MapKit.MakePart(L.sub, `{name}_SideUpper_{sideX}`, Vector3.new(1.4, h2, sizeZ * 0.36), CFrame.new(wx, centerBase.Y + h1 + h2 * 0.5, centerBase.Z), wallCol, Enum.Material.Concrete)
    end

    -- Interior access ladder (1st -> 2nd floor) + exterior rooftop ladder flush against wall
    MapKit.AddLadder(L, `{name}_InteriorLadder`, centerBase + Vector3.new(-hx + 2.0, 0, 0), h1 + 0.5, math.pi * 0.5)
    local extDir = CFrame.Angles(0, ladderYaw, 0).LookVector
    local wallSpan = if math.abs(extDir.X) > math.abs(extDir.Z) then hx else hz
    MapKit.AddLadder(L, `{name}_RoofLadder`, centerBase + extDir * (wallSpan + 1.1), totalH + 0.5, ladderYaw)
end

return table.freeze(MapKit)
