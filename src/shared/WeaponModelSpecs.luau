--!strict

local SkinsWrapsConfig = require(script.Parent.SkinsWrapsConfig)

export type ColorRole =
    | "Primary"
    | "Secondary"
    | "Accent"
    | "Metal"
    | "Gunmetal"
    | "Grip"
    | "Optic"
    | "Brass"

export type LayerSet = {
    primary: Folder,
    sub: Folder,
    joinery: Folder,
    micro: Folder,
}

export type Palette = {
    primary: Color3,
    primaryMat: Enum.Material,
    secondary: Color3,
    secondaryMat: Enum.Material,
    accent: Color3,
    metal: Color3,
    gunmetal: Color3,
    grip: Color3,
    optic: Color3,
    brass: Color3,
}

export type DefaultFinish = {
    primary: Color3,
    primaryMat: Enum.Material,
    secondary: Color3,
    secondaryMat: Enum.Material,
    accent: Color3?,
}

export type AddPartFn = (
    parent: Instance,
    name: string,
    size: Vector3,
    cf: CFrame,
    role: ColorRole,
    pal: Palette,
    shape: Enum.PartType?,
    transparency: number?
) -> Part

export type WeaponSpecResult = {
    muzzlePos: Vector3,
    charmPos: Vector3,
    leftGrip: Vector3?,
    rightGrip: Vector3?,
}

export type WeaponBuilderFn = (layers: LayerSet, pal: Palette, addPart: AddPartFn) -> WeaponSpecResult

export type SightEjectSpec = {
    sightPos: Vector3,
    ejectPos: Vector3?,
}

local WeaponModelSpecs = {}

local function tagAnim(p: Part, group: string): Part
    p:SetAttribute("AnimGroup", group)
    return p
end

local function animPart(p: Part, name: string, group: string?): Part
    p.Name = name
    if group ~= nil then
        p:SetAttribute("AnimGroup", group)
    end
    return p
end

local function addCyl(
    parent: Instance,
    name: string,
    len: number,
    diam: number,
    cf: CFrame,
    role: ColorRole,
    pal: Palette,
    addPart: AddPartFn,
    transparency: number?
): Part
    return addPart(
        parent,
        name,
        Vector3.new(len, diam, diam),
        cf * CFrame.Angles(0, math.rad(90), 0),
        role,
        pal,
        Enum.PartType.Cylinder,
        transparency
    )
end

local function addVerticalCyl(
    parent: Instance,
    name: string,
    height: number,
    diam: number,
    cf: CFrame,
    role: ColorRole,
    pal: Palette,
    addPart: AddPartFn,
    transparency: number?
): Part
    return addPart(
        parent,
        name,
        Vector3.new(height, diam, diam),
        cf * CFrame.Angles(0, 0, math.rad(90)),
        role,
        pal,
        Enum.PartType.Cylinder,
        transparency
    )
end

local function addRailRibs(
    L: LayerSet,
    pal: Palette,
    addPart: AddPartFn,
    prefix: string,
    yTop: number,
    zStart: number,
    zEnd: number,
    count: number,
    width: number
)
    -- Step rails slightly proud (+0.015) above receiver top to eliminate coplanar z-fighting
    addPart(
        L.joinery,
        `{prefix}_RailBase`,
        Vector3.new(width, 0.032, math.abs(zEnd - zStart) + 0.04),
        CFrame.new(0, yTop + 0.016, (zStart + zEnd) * 0.5),
        "Gunmetal",
        pal,
        nil,
        nil
    )
    for i = 0, count - 1 do
        local t = if count > 1 then i / (count - 1) else 0.5
        local z = zStart + (zEnd - zStart) * t
        addPart(
            L.micro,
            `{prefix}_Slot_{i}`,
            Vector3.new(width + 0.016, 0.024, 0.032),
            CFrame.new(0, yTop + 0.044, z),
            "Metal",
            pal,
            nil,
            nil
        )
    end
end

local function addReflexOptic(
    L: LayerSet,
    pal: Palette,
    addPart: AddPartFn,
    centerPos: Vector3,
    prefix: string
)
    addPart(L.joinery, `{prefix}_Base`, Vector3.new(0.11, 0.045, 0.24), CFrame.new(centerPos + Vector3.new(0, -0.05, 0)), "Gunmetal", pal, nil, nil)
    addPart(L.sub, `{prefix}_HoodL`, Vector3.new(0.025, 0.11, 0.16), CFrame.new(centerPos + Vector3.new(-0.055, 0.02, 0)), "Primary", pal, nil, nil)
    addPart(L.sub, `{prefix}_HoodR`, Vector3.new(0.025, 0.11, 0.16), CFrame.new(centerPos + Vector3.new(0.055, 0.02, 0)), "Primary", pal, nil, nil)
    addPart(L.sub, `{prefix}_HoodTop`, Vector3.new(0.135, 0.025, 0.16), CFrame.new(centerPos + Vector3.new(0, 0.08, 0)), "Secondary", pal, nil, nil)
    addPart(L.micro, `{prefix}_Lens`, Vector3.new(0.085, 0.085, 0.022), CFrame.new(centerPos + Vector3.new(0, 0.02, -0.05)), "Optic", pal, nil, 0.35)
    addPart(L.micro, `{prefix}_ReticleDot`, Vector3.new(0.018, 0.018, 0.026), CFrame.new(centerPos + Vector3.new(0, 0.02, -0.048)), "Accent", pal, nil, nil)
end

local function addTubeScope(
    L: LayerSet,
    pal: Palette,
    addPart: AddPartFn,
    centerPos: Vector3,
    length: number,
    diam: number,
    prefix: string
)
    addPart(L.joinery, `{prefix}_RingF`, Vector3.new(0.09, 0.12, 0.08), CFrame.new(centerPos + Vector3.new(0, -diam * 0.55, -length * 0.26)), "Gunmetal", pal, nil, nil)
    addPart(L.joinery, `{prefix}_RingR`, Vector3.new(0.09, 0.12, 0.08), CFrame.new(centerPos + Vector3.new(0, -diam * 0.55, length * 0.26)), "Gunmetal", pal, nil, nil)
    addCyl(L.sub, `{prefix}_Tube`, length, diam, CFrame.new(centerPos), "Gunmetal", pal, addPart, nil)
    addCyl(L.sub, `{prefix}_BellF`, length * 0.28, diam * 1.32, CFrame.new(centerPos + Vector3.new(0, 0, -length * 0.42)), "Primary", pal, addPart, nil)
    addCyl(L.sub, `{prefix}_BellR`, length * 0.22, diam * 1.18, CFrame.new(centerPos + Vector3.new(0, 0, length * 0.40)), "Primary", pal, addPart, nil)
    addPart(L.micro, `{prefix}_TurretTop`, Vector3.new(0.055, 0.055, 0.055), CFrame.new(centerPos + Vector3.new(0, diam * 0.65, 0)), "Metal", pal, nil, nil)
    addCyl(L.micro, `{prefix}_LensF`, 0.025, diam * 1.12, CFrame.new(centerPos + Vector3.new(0, 0, -length * 0.56)), "Optic", pal, addPart, 0.3)
    addCyl(L.micro, `{prefix}_LensR`, 0.025, diam * 0.98, CFrame.new(centerPos + Vector3.new(0, 0, length * 0.51)), "Optic", pal, addPart, 0.3)
end

local function addTacticalStock(
    L: LayerSet,
    pal: Palette,
    addPart: AddPartFn,
    zAttach: number,
    yLine: number
)
    addCyl(L.sub, "BufferTube", 0.62, 0.11, CFrame.new(0, yLine, zAttach + 0.30), "Gunmetal", pal, addPart, nil)
    addPart(L.primary, "StockBody", Vector3.new(0.14, 0.24, 0.52), CFrame.new(0, yLine - 0.04, zAttach + 0.58), "Secondary", pal, nil, nil)
    addPart(L.sub, "StockButtPad", Vector3.new(0.155, 0.34, 0.09), CFrame.new(0, yLine - 0.08, zAttach + 0.86), "Grip", pal, nil, nil)
    addPart(L.micro, "StockSlingLoop", Vector3.new(0.17, 0.04, 0.07), CFrame.new(0, yLine + 0.04, zAttach + 0.72), "Metal", pal, nil, nil)
end

local function addPistolGrip(
    L: LayerSet,
    pal: Palette,
    addPart: AddPartFn,
    pos: Vector3,
    name: string,
    tiltDeg: number?,
    size: Vector3?
)
    local sz = size or Vector3.new(0.13, 0.42, 0.17)
    local angle = math.rad(tiltDeg or -18)
    addPart(L.sub, name, sz, CFrame.new(pos) * CFrame.Angles(angle, 0, 0), "Grip", pal, nil, nil)
    addPart(L.micro, `{name}_Backstrap`, Vector3.new(sz.X + 0.018, sz.Y * 0.78, 0.045), CFrame.new(pos) * CFrame.Angles(angle, 0, 0) * CFrame.new(0, 0, sz.Z * 0.46), "Secondary", pal, nil, nil)
end

local function addTriggerGuard(L: LayerSet, pal: Palette, addPart: AddPartFn, pos: Vector3)
    addPart(L.joinery, "TriggerLoopBot", Vector3.new(0.055, 0.03, 0.22), CFrame.new(pos + Vector3.new(0, -0.09, 0)), "Gunmetal", pal, nil, nil)
    addPart(L.joinery, "TriggerLoopFront", Vector3.new(0.055, 0.14, 0.03), CFrame.new(pos + Vector3.new(0, -0.02, -0.10)), "Gunmetal", pal, nil, nil)
    addPart(L.micro, "TriggerBlade", Vector3.new(0.028, 0.09, 0.035), CFrame.new(pos + Vector3.new(0, -0.02, 0.01)) * CFrame.Angles(math.rad(20), 0, 0), "Metal", pal, nil, nil)
end

-- ============================================================================
-- AUTHENTIC ROBLOX RIVALS DEFAULT PALETTES (WHEN NO SKIN/WRAP EQUIPPED)
-- ============================================================================

WeaponModelSpecs.DefaultFinishes = {
    -- 17 Primaries
    assault_rifle = { primary = Color3.fromRGB(48, 54, 66), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(32, 36, 44), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(255, 165, 45) },
    burst_rifle = { primary = Color3.fromRGB(64, 72, 62), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(36, 40, 46), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(56, 210, 140) },
    shotgun = { primary = Color3.fromRGB(56, 62, 72), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(118, 72, 42), secondaryMat = Enum.Material.Wood, accent = Color3.fromRGB(239, 68, 68) },
    sniper = { primary = Color3.fromRGB(62, 74, 58), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(30, 34, 42), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(255, 58, 58) },
    bow = { primary = Color3.fromRGB(44, 48, 56), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(132, 86, 52), secondaryMat = Enum.Material.Wood, accent = Color3.fromRGB(0, 210, 255) },
    crossbow = { primary = Color3.fromRGB(52, 58, 68), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(98, 64, 40), secondaryMat = Enum.Material.Wood, accent = Color3.fromRGB(250, 204, 21) },
    gunblade = { primary = Color3.fromRGB(48, 56, 70), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(205, 216, 230), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(0, 210, 255) },
    rpg = { primary = Color3.fromRGB(68, 86, 54), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(134, 82, 46), secondaryMat = Enum.Material.Wood, accent = Color3.fromRGB(239, 68, 68) },
    wildcat = { primary = Color3.fromRGB(34, 38, 48), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(54, 62, 76), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(0, 210, 255) },
    energy_rifle = { primary = Color3.fromRGB(224, 232, 242), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(42, 50, 66), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(0, 224, 255) },
    flamethrower = { primary = Color3.fromRGB(196, 48, 36), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(44, 48, 56), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(255, 138, 30) },
    grenade_launcher = { primary = Color3.fromRGB(52, 58, 68), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(32, 36, 44), secondaryMat = Enum.Material.SmoothPlastic, accent = Color3.fromRGB(250, 180, 32) },
    minigun = { primary = Color3.fromRGB(42, 46, 54), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(68, 76, 88), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(255, 175, 40) },
    paintball_gun = { primary = Color3.fromRGB(38, 118, 224), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(220, 228, 238), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(34, 224, 130) },
    distortion = { primary = Color3.fromRGB(28, 24, 42), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(76, 42, 130), secondaryMat = Enum.Material.SmoothPlastic, accent = Color3.fromRGB(186, 85, 255) },
    permafrost = { primary = Color3.fromRGB(228, 240, 250), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(74, 152, 216), secondaryMat = Enum.Material.Ice, accent = Color3.fromRGB(108, 228, 255) },
    scepter = { primary = Color3.fromRGB(118, 48, 175), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(235, 184, 52), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(216, 140, 255) },
    -- 12 Secondaries
    handgun = { primary = Color3.fromRGB(46, 52, 62), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(28, 32, 38), secondaryMat = Enum.Material.SmoothPlastic, accent = Color3.fromRGB(255, 200, 60) },
    uzi = { primary = Color3.fromRGB(42, 46, 54), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(26, 28, 34), secondaryMat = Enum.Material.SmoothPlastic, accent = Color3.fromRGB(255, 170, 48) },
    revolver = { primary = Color3.fromRGB(178, 188, 200), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(122, 72, 40), secondaryMat = Enum.Material.Wood, accent = Color3.fromRGB(255, 197, 0) },
    shorty = { primary = Color3.fromRGB(58, 64, 74), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(124, 74, 42), secondaryMat = Enum.Material.Wood, accent = Color3.fromRGB(239, 68, 68) },
    spray = { primary = Color3.fromRGB(52, 58, 68), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(32, 36, 44), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(56, 189, 248) },
    daggers = { primary = Color3.fromRGB(186, 198, 214), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(44, 48, 58), secondaryMat = Enum.Material.SmoothPlastic, accent = Color3.fromRGB(255, 72, 72) },
    flare_gun = { primary = Color3.fromRGB(236, 98, 26), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(44, 48, 56), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(255, 168, 42) },
    exogun = { primary = Color3.fromRGB(220, 228, 240), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(42, 52, 72), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(0, 220, 255) },
    energy_pistols = { primary = Color3.fromRGB(224, 232, 244), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(36, 44, 60), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(0, 210, 255) },
    slingshot = { primary = Color3.fromRGB(184, 44, 44), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(250, 204, 21), secondaryMat = Enum.Material.SmoothPlastic, accent = Color3.fromRGB(34, 216, 128) },
    warper = { primary = Color3.fromRGB(234, 238, 246), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(42, 48, 60), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(147, 51, 234) },
    glass_cannon = { primary = Color3.fromRGB(148, 226, 255), primaryMat = Enum.Material.Glass, secondary = Color3.fromRGB(224, 182, 56), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(186, 242, 255) },
    -- 11 Melees
    fists = { primary = Color3.fromRGB(34, 38, 48), primaryMat = Enum.Material.Fabric, secondary = Color3.fromRGB(210, 52, 52), secondaryMat = Enum.Material.SmoothPlastic, accent = Color3.fromRGB(255, 84, 68) },
    chainsaw = { primary = Color3.fromRGB(218, 72, 28), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(58, 64, 74), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(255, 165, 45) },
    knife = { primary = Color3.fromRGB(192, 202, 216), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(32, 36, 44), secondaryMat = Enum.Material.SmoothPlastic, accent = Color3.fromRGB(239, 68, 68) },
    scythe = { primary = Color3.fromRGB(34, 36, 46), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(168, 38, 48), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(255, 64, 76) },
    katana = { primary = Color3.fromRGB(212, 222, 234), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(30, 32, 42), secondaryMat = Enum.Material.Fabric, accent = Color3.fromRGB(250, 204, 21) },
    riot_shield = { primary = Color3.fromRGB(34, 42, 56), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(66, 76, 94), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(56, 189, 248) },
    battle_axe = { primary = Color3.fromRGB(166, 176, 190), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(108, 68, 40), secondaryMat = Enum.Material.Wood, accent = Color3.fromRGB(245, 158, 11) },
    trowel = { primary = Color3.fromRGB(184, 194, 208), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(132, 82, 46), secondaryMat = Enum.Material.Wood, accent = Color3.fromRGB(234, 179, 8) },
    spear = { primary = Color3.fromRGB(124, 78, 44), primaryMat = Enum.Material.Wood, secondary = Color3.fromRGB(198, 208, 222), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(250, 204, 21) },
    maul = { primary = Color3.fromRGB(58, 64, 76), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(110, 72, 44), secondaryMat = Enum.Material.Wood, accent = Color3.fromRGB(245, 158, 11) },
    glast_shard = { primary = Color3.fromRGB(152, 232, 255), primaryMat = Enum.Material.Glass, secondary = Color3.fromRGB(230, 246, 255), secondaryMat = Enum.Material.Ice, accent = Color3.fromRGB(120, 240, 255) },
    -- 15 Utilities
    grenade = { primary = Color3.fromRGB(78, 94, 62), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(48, 54, 62), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(239, 68, 68) },
    smoke_grenade = { primary = Color3.fromRGB(132, 140, 152), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(34, 197, 94), secondaryMat = Enum.Material.SmoothPlastic, accent = Color3.fromRGB(186, 230, 253) },
    flashbang = { primary = Color3.fromRGB(98, 106, 118), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(234, 179, 8), secondaryMat = Enum.Material.SmoothPlastic, accent = Color3.fromRGB(255, 250, 200) },
    molotov = { primary = Color3.fromRGB(168, 92, 34), primaryMat = Enum.Material.Glass, secondary = Color3.fromRGB(236, 232, 220), secondaryMat = Enum.Material.Fabric, accent = Color3.fromRGB(255, 120, 28) },
    war_horn = { primary = Color3.fromRGB(218, 206, 176), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(48, 52, 62), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(250, 204, 21) },
    satchel = { primary = Color3.fromRGB(112, 96, 74), primaryMat = Enum.Material.Fabric, secondary = Color3.fromRGB(40, 44, 52), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(255, 56, 56) },
    holodome = { primary = Color3.fromRGB(46, 56, 74), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(210, 224, 240), secondaryMat = Enum.Material.SmoothPlastic, accent = Color3.fromRGB(0, 210, 255) },
    freeze_ray = { primary = Color3.fromRGB(224, 238, 250), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(56, 168, 232), secondaryMat = Enum.Material.Ice, accent = Color3.fromRGB(125, 235, 255) },
    jump_pad = { primary = Color3.fromRGB(42, 48, 60), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(96, 108, 128), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(34, 216, 128) },
    subspace_tripmine = { primary = Color3.fromRGB(36, 38, 48), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(168, 85, 247), secondaryMat = Enum.Material.Neon, accent = Color3.fromRGB(236, 72, 153) },
    medkit = { primary = Color3.fromRGB(238, 242, 248), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(220, 38, 38), secondaryMat = Enum.Material.SmoothPlastic, accent = Color3.fromRGB(34, 197, 94) },
    warpstone = { primary = Color3.fromRGB(36, 32, 48), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(147, 51, 234), secondaryMat = Enum.Material.Glass, accent = Color3.fromRGB(192, 132, 252) },
    grappler = { primary = Color3.fromRGB(46, 52, 64), primaryMat = Enum.Material.Metal, secondary = Color3.fromRGB(218, 158, 42), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(56, 189, 248) },
    elixir = { primary = Color3.fromRGB(190, 240, 224), primaryMat = Enum.Material.Glass, secondary = Color3.fromRGB(196, 152, 52), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(34, 216, 128) },
    rng_dice = { primary = Color3.fromRGB(46, 26, 78), primaryMat = Enum.Material.SmoothPlastic, secondary = Color3.fromRGB(147, 51, 234), secondaryMat = Enum.Material.Metal, accent = Color3.fromRGB(255, 197, 0) },
} :: { [string]: DefaultFinish }

-- ============================================================================
-- EXACT SIGHT-LINE ADS ANCHORS & SHELL EJECTION PORTS (ALL 55 WEAPONS)
-- ============================================================================

WeaponModelSpecs.SightAndEject = {
    -- 17 Primaries
    assault_rifle = { sightPos = Vector3.new(0, 0.42, -0.06), ejectPos = Vector3.new(0.13, 0.14, -0.18) },
    burst_rifle = { sightPos = Vector3.new(0, 0.52, -0.06), ejectPos = Vector3.new(0.12, 0.14, 0.42) },
    shotgun = { sightPos = Vector3.new(0, 0.32, 0.12), ejectPos = Vector3.new(0.14, 0.12, -0.16) },
    sniper = { sightPos = Vector3.new(0, 0.44, -0.12), ejectPos = Vector3.new(0.14, 0.14, 0.04) },
    bow = { sightPos = Vector3.new(0.11, 0.20, -0.48), ejectPos = nil },
    crossbow = { sightPos = Vector3.new(0, 0.44, 0.02), ejectPos = nil },
    gunblade = { sightPos = Vector3.new(0, 0.42, -0.06), ejectPos = Vector3.new(0.13, 0.16, -0.16) },
    rpg = { sightPos = Vector3.new(-0.24, 0.24, -0.30), ejectPos = nil },
    wildcat = { sightPos = Vector3.new(0, 0.38, -0.08), ejectPos = Vector3.new(0.12, 0.15, -0.16) },
    energy_rifle = { sightPos = Vector3.new(0, 0.42, 0.04), ejectPos = nil },
    flamethrower = { sightPos = Vector3.new(0, 0.38, -0.12), ejectPos = nil },
    grenade_launcher = { sightPos = Vector3.new(0, 0.42, -0.08), ejectPos = Vector3.new(0.16, 0.12, -0.10) },
    minigun = { sightPos = Vector3.new(0, 0.46, 0.08), ejectPos = Vector3.new(0.24, 0.06, 0.20) },
    paintball_gun = { sightPos = Vector3.new(0, 0.34, -0.12), ejectPos = nil },
    distortion = { sightPos = Vector3.new(0, 0.38, -0.08), ejectPos = nil },
    permafrost = { sightPos = Vector3.new(0, 0.38, -0.04), ejectPos = Vector3.new(0.12, 0.14, -0.12) },
    scepter = { sightPos = Vector3.new(0, 0.30, -0.78), ejectPos = nil },
    -- 12 Secondaries
    handgun = { sightPos = Vector3.new(0, 0.28, 0.06), ejectPos = Vector3.new(0.10, 0.19, -0.18) },
    uzi = { sightPos = Vector3.new(0, 0.34, -0.40), ejectPos = Vector3.new(0.12, 0.18, -0.16) },
    revolver = { sightPos = Vector3.new(0, 0.31, -0.18), ejectPos = Vector3.new(0.12, 0.10, -0.02) },
    shorty = { sightPos = Vector3.new(0, 0.26, -0.26), ejectPos = Vector3.new(0.15, 0.14, 0.06) },
    spray = { sightPos = Vector3.new(0, 0.34, -0.06), ejectPos = Vector3.new(0.11, 0.18, -0.14) },
    daggers = { sightPos = Vector3.new(0, 0.16, -0.20), ejectPos = nil },
    flare_gun = { sightPos = Vector3.new(0, 0.33, -0.28), ejectPos = Vector3.new(0.11, 0.16, 0.04) },
    exogun = { sightPos = Vector3.new(0, 0.34, 0.02), ejectPos = nil },
    energy_pistols = { sightPos = Vector3.new(0, 0.30, -0.04), ejectPos = nil },
    slingshot = { sightPos = Vector3.new(0, 0.46, -0.12), ejectPos = nil },
    warper = { sightPos = Vector3.new(0, 0.40, 0.04), ejectPos = nil },
    glass_cannon = { sightPos = Vector3.new(0, 0.32, -0.22), ejectPos = Vector3.new(0.11, 0.16, 0.02) },
} :: { [string]: SightEjectSpec }

-- ============================================================================
-- 17 PRIMARY WEAPON BLUEPRINTS (1:1 RIVALS SILHOUETTES, ZERO Z-FIGHTING)
-- ============================================================================

local Builders: { [string]: WeaponBuilderFn } = {}

function Builders.assault_rifle(L, pal, addPart)
    addPart(L.primary, "UpperReceiver", Vector3.new(0.18, 0.20, 1.12), CFrame.new(0, 0.12, -0.10), "Primary", pal, nil, nil)
    addPart(L.primary, "LowerReceiver", Vector3.new(0.17, 0.14, 0.78), CFrame.new(0, -0.04, 0.04), "Secondary", pal, nil, nil)
    addPart(L.sub, "Handguard", Vector3.new(0.19, 0.21, 0.88), CFrame.new(0, 0.11, -1.08), "Secondary", pal, nil, nil)
    for i = 0, 3 do
        addPart(L.joinery, `HandguardVent_{i}`, Vector3.new(0.21, 0.055, 0.11), CFrame.new(0, 0.11, -0.78 - i * 0.18), "Gunmetal", pal, nil, nil)
    end
    addCyl(L.sub, "OuterBarrel", 0.68, 0.075, CFrame.new(0, 0.12, -1.84), "Gunmetal", pal, addPart, nil)
    addCyl(L.joinery, "FlashHider", 0.22, 0.10, CFrame.new(0, 0.12, -2.26), "Metal", pal, addPart, nil)
    addPart(L.joinery, "FrontSightPost", Vector3.new(0.04, 0.16, 0.08), CFrame.new(0, 0.28, -1.56), "Gunmetal", pal, nil, nil)
    addTacticalStock(L, pal, addPart, 0.46, 0.10)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.26, 0.30), "Grip", -18, nil)
    addTriggerGuard(L, pal, addPart, Vector3.new(0, -0.14, 0.08))
    animPart(addPart(L.sub, "AnimMag", Vector3.new(0.11, 0.56, 0.22), CFrame.new(0, -0.34, -0.26) * CFrame.Angles(math.rad(14), 0, 0), "Gunmetal", pal, nil, nil), "AnimMag", "AnimMag")
    tagAnim(addPart(L.micro, "MagBasePad", Vector3.new(0.13, 0.055, 0.24), CFrame.new(0, -0.62, -0.33) * CFrame.Angles(math.rad(14), 0, 0), "Accent", pal, nil, nil), "AnimMag")
    animPart(addPart(L.joinery, "AnimBolt", Vector3.new(0.05, 0.055, 0.14), CFrame.new(0.105, 0.14, -0.18), "Metal", pal, nil, nil), "AnimBolt", "AnimBolt")
    addRailRibs(L, pal, addPart, "AR", 0.22, -1.46, 0.38, 12, 0.12)
    addReflexOptic(L, pal, addPart, Vector3.new(0, 0.38, -0.06), "AROptic")
    return { muzzlePos = Vector3.new(0, 0.12, -2.40), charmPos = Vector3.new(0.11, 0.06, 0.18), leftGrip = Vector3.new(0, 0.02, -0.96), rightGrip = Vector3.new(0, -0.26, 0.30) }
end

function Builders.burst_rifle(L, pal, addPart)
    -- Bullpup chassis (FAMAS-inspired silhouette with signature tall carry handle)
    addPart(L.primary, "BullpupChassis", Vector3.new(0.19, 0.30, 1.56), CFrame.new(0, 0.05, 0.16), "Primary", pal, nil, nil)
    addPart(L.primary, "CheekRest", Vector3.new(0.21, 0.12, 0.66), CFrame.new(0, 0.16, 0.62), "Secondary", pal, nil, nil)
    addPart(L.sub, "CarryHandleTop", Vector3.new(0.13, 0.09, 1.18), CFrame.new(0, 0.38, -0.12), "Secondary", pal, nil, nil)
    addPart(L.joinery, "HandlePostF", Vector3.new(0.11, 0.19, 0.14), CFrame.new(0, 0.26, -0.62), "Gunmetal", pal, nil, nil)
    addPart(L.joinery, "HandlePostR", Vector3.new(0.11, 0.19, 0.14), CFrame.new(0, 0.26, 0.36), "Gunmetal", pal, nil, nil)
    addCyl(L.sub, "Barrel", 0.96, 0.08, CFrame.new(0, 0.11, -1.08), "Gunmetal", pal, addPart, nil)
    addCyl(L.joinery, "MuzzleComp", 0.20, 0.105, CFrame.new(0, 0.11, -1.62), "Metal", pal, addPart, nil)
    addPart(L.sub, "ForendShroud", Vector3.new(0.16, 0.16, 0.54), CFrame.new(0, 0.06, -0.82), "Secondary", pal, nil, nil)
    addPart(L.sub, "ButtPad", Vector3.new(0.19, 0.38, 0.09), CFrame.new(0, 0.02, 0.98), "Grip", pal, nil, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.24, -0.12), "Grip", -15, nil)
    addPart(L.joinery, "HandGuardBar", Vector3.new(0.06, 0.26, 0.05), CFrame.new(0, -0.22, -0.34) * CFrame.Angles(math.rad(16), 0, 0), "Gunmetal", pal, nil, nil)
    animPart(addPart(L.sub, "AnimMag", Vector3.new(0.11, 0.48, 0.20), CFrame.new(0, -0.28, 0.54) * CFrame.Angles(math.rad(-8), 0, 0), "Gunmetal", pal, nil, nil), "AnimMag", "AnimMag")
    animPart(addPart(L.joinery, "AnimBolt", Vector3.new(0.04, 0.06, 0.12), CFrame.new(0, 0.28, -0.14), "Metal", pal, nil, nil), "AnimBolt", "AnimBolt")
    addReflexOptic(L, pal, addPart, Vector3.new(0, 0.50, -0.06), "BurstOptic")
    return { muzzlePos = Vector3.new(0, 0.11, -1.75), charmPos = Vector3.new(0.11, 0.10, 0.20), leftGrip = Vector3.new(0, -0.04, -0.78), rightGrip = Vector3.new(0, -0.24, -0.12) }
end

function Builders.shotgun(L, pal, addPart)
    addPart(L.primary, "Receiver", Vector3.new(0.20, 0.24, 0.88), CFrame.new(0, 0.09, 0.04), "Primary", pal, nil, nil)
    addCyl(L.sub, "Barrel", 1.72, 0.115, CFrame.new(0, 0.15, -1.24), "Gunmetal", pal, addPart, nil)
    addCyl(L.sub, "UnderMagTube", 1.46, 0.095, CFrame.new(0, 0.02, -1.12), "Metal", pal, addPart, nil)
    addPart(L.joinery, "TubeClamp", Vector3.new(0.14, 0.22, 0.09), CFrame.new(0, 0.08, -1.78), "Gunmetal", pal, nil, nil)
    animPart(addPart(L.sub, "AnimPump", Vector3.new(0.19, 0.17, 0.62), CFrame.new(0, -0.01, -0.96), "Secondary", pal, nil, nil), "AnimPump", "AnimPump")
    for r = 0, 4 do
        tagAnim(addPart(L.micro, `PumpRib_{r}`, Vector3.new(0.208, 0.185, 0.045), CFrame.new(0, -0.01, -0.76 - r * 0.10), "Grip", pal, nil, nil), "AnimPump")
    end
    addPart(L.sub, "WoodStock", Vector3.new(0.17, 0.28, 0.88), CFrame.new(0, -0.04, 0.88) * CFrame.Angles(math.rad(-10), 0, 0), "Secondary", pal, nil, nil)
    addPart(L.sub, "StockPad", Vector3.new(0.18, 0.34, 0.08), CFrame.new(0, -0.12, 1.34) * CFrame.Angles(math.rad(-10), 0, 0), "Grip", pal, nil, nil)
    for s = 0, 3 do
        addVerticalCyl(L.micro, `SideShell_{s}`, 0.14, 0.055, CFrame.new(-0.12, 0.08, -0.16 + s * 0.095), "Accent", pal, addPart, nil)
    end
    addPart(L.micro, "GhostRingRear", Vector3.new(0.08, 0.08, 0.04), CFrame.new(0, 0.25, 0.36), "Metal", pal, nil, nil)
    addPart(L.micro, "FrontBead", Vector3.new(0.035, 0.05, 0.04), CFrame.new(0, 0.23, -2.02), "Accent", pal, nil, nil)
    animPart(addPart(L.joinery, "AnimBolt", Vector3.new(0.03, 0.08, 0.22), CFrame.new(0.108, 0.12, -0.12), "Metal", pal, nil, nil), "AnimBolt", "AnimBolt")
    return { muzzlePos = Vector3.new(0, 0.15, -2.14), charmPos = Vector3.new(0.12, 0.06, 0.28), leftGrip = Vector3.new(0, -0.04, -0.96), rightGrip = Vector3.new(0, -0.14, 0.50) }
end

function Builders.sniper(L, pal, addPart)
    addPart(L.primary, "Chassis", Vector3.new(0.21, 0.24, 1.24), CFrame.new(0, 0.08, -0.06), "Primary", pal, nil, nil)
    addPart(L.primary, "FlutedForend", Vector3.new(0.18, 0.15, 0.72), CFrame.new(0, 0.05, -0.98), "Secondary", pal, nil, nil)
    addCyl(L.sub, "HeavyBarrel", 1.88, 0.092, CFrame.new(0, 0.13, -1.94), "Gunmetal", pal, addPart, nil)
    addPart(L.joinery, "MuzzleBrake", Vector3.new(0.18, 0.16, 0.28), CFrame.new(0, 0.13, -2.96), "Metal", pal, nil, nil)
    addPart(L.sub, "SkeletonStock", Vector3.new(0.15, 0.12, 0.86), CFrame.new(0, 0.08, 0.96), "Primary", pal, nil, nil)
    addPart(L.sub, "CheekPiece", Vector3.new(0.17, 0.08, 0.44), CFrame.new(0, 0.20, 0.88), "Grip", pal, nil, nil)
    addPart(L.sub, "ButtPlate", Vector3.new(0.16, 0.36, 0.09), CFrame.new(0, -0.02, 1.40), "Grip", pal, nil, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.24, 0.34), "Grip", -16, nil)
    animPart(addPart(L.sub, "AnimMag", Vector3.new(0.11, 0.42, 0.24), CFrame.new(0, -0.24, -0.22), "Gunmetal", pal, nil, nil), "AnimMag", "AnimMag")
    animPart(addPart(L.joinery, "AnimBolt", Vector3.new(0.14, 0.055, 0.055), CFrame.new(0.14, 0.14, 0.14), "Metal", pal, nil, nil), "AnimBolt", "AnimBolt")
    -- Folded twin bipod legs
    addCyl(L.joinery, "BipodL", 0.52, 0.055, CFrame.new(-0.11, -0.04, -1.10), "Metal", pal, addPart, nil)
    addCyl(L.joinery, "BipodR", 0.52, 0.055, CFrame.new(0.11, -0.04, -1.10), "Metal", pal, addPart, nil)
    addRailRibs(L, pal, addPart, "SN", 0.20, -0.58, 0.42, 10, 0.12)
    addTubeScope(L, pal, addPart, Vector3.new(0, 0.41, -0.10), 1.08, 0.145, "SniperScope")
    return { muzzlePos = Vector3.new(0, 0.13, -3.12), charmPos = Vector3.new(0.12, 0.08, 0.24), leftGrip = Vector3.new(0, 0.02, -0.94), rightGrip = Vector3.new(0, -0.24, 0.34) }
end

function Builders.bow(L, pal, addPart)
    addPart(L.primary, "Riser", Vector3.new(0.11, 0.94, 0.16), CFrame.new(0, 0, -0.36), "Primary", pal, nil, nil)
    addPart(L.sub, "RiserCutout", Vector3.new(0.125, 0.58, 0.11), CFrame.new(0, 0.04, -0.40), "Secondary", pal, nil, nil)
    addPart(L.sub, "Grip", Vector3.new(0.13, 0.34, 0.15), CFrame.new(0, -0.16, -0.28) * CFrame.Angles(math.rad(-12), 0, 0), "Grip", pal, nil, nil)
    addPart(L.sub, "UpperLimb1", Vector3.new(0.08, 0.62, 0.13), CFrame.new(0, 0.74, -0.28) * CFrame.Angles(math.rad(16), 0, 0), "Secondary", pal, nil, nil)
    addPart(L.sub, "UpperLimb2", Vector3.new(0.07, 0.54, 0.11), CFrame.new(0, 1.22, -0.04) * CFrame.Angles(math.rad(42), 0, 0), "Primary", pal, nil, nil)
    addPart(L.sub, "LowerLimb1", Vector3.new(0.08, 0.62, 0.13), CFrame.new(0, -0.74, -0.28) * CFrame.Angles(math.rad(-16), 0, 0), "Secondary", pal, nil, nil)
    addPart(L.sub, "LowerLimb2", Vector3.new(0.07, 0.54, 0.11), CFrame.new(0, -1.22, -0.04) * CFrame.Angles(math.rad(-42), 0, 0), "Primary", pal, nil, nil)
    addCyl(L.joinery, "Stabilizer", 0.56, 0.065, CFrame.new(0, -0.26, -0.68), "Gunmetal", pal, addPart, nil)
    addVerticalCyl(L.micro, "AnimString", 2.86, 0.028, CFrame.new(0, 0, 0.22), "Accent", pal, addPart, nil)
    tagAnim(addCyl(L.sub, "ArrowShaft", 1.82, 0.042, CFrame.new(0, 0.12, -0.60), "Metal", pal, addPart, nil), "AnimString")
    tagAnim(addPart(L.micro, "Broadhead", Vector3.new(0.08, 0.08, 0.22), CFrame.new(0, 0.12, -1.58), "Accent", pal, nil, nil), "AnimString")
    addPart(L.micro, "FiberSight", Vector3.new(0.08, 0.14, 0.08), CFrame.new(0.11, 0.20, -0.48), "Accent", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.12, -1.72), charmPos = Vector3.new(0.10, -0.10, -0.32), leftGrip = Vector3.new(0, -0.16, -0.28), rightGrip = Vector3.new(0, 0.10, 0.24) }
end

function Builders.crossbow(L, pal, addPart)
    addPart(L.primary, "TrackBody", Vector3.new(0.17, 0.20, 1.72), CFrame.new(0, 0.06, -0.40), "Primary", pal, nil, nil)
    addPart(L.sub, "BoltGroove", Vector3.new(0.14, 0.06, 1.56), CFrame.new(0, 0.18, -0.46), "Secondary", pal, nil, nil)
    addPart(L.sub, "RearStock", Vector3.new(0.15, 0.28, 0.80), CFrame.new(0, 0.0, 0.78), "Secondary", pal, nil, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.22, 0.24), "Grip", -18, nil)
    addPart(L.sub, "ProdL", Vector3.new(0.90, 0.085, 0.10), CFrame.new(-0.52, 0.12, -1.14) * CFrame.Angles(0, math.rad(-24), 0), "Primary", pal, nil, nil)
    addPart(L.sub, "ProdR", Vector3.new(0.90, 0.085, 0.10), CFrame.new(0.52, 0.12, -1.14) * CFrame.Angles(0, math.rad(24), 0), "Primary", pal, nil, nil)
    addPart(L.joinery, "FrontStirrup", Vector3.new(0.28, 0.18, 0.06), CFrame.new(0, 0.06, -1.42), "Metal", pal, nil, nil)
    addCyl(L.sub, "AnimString", 1.46, 0.045, CFrame.new(0, 0.22, -0.88), "Metal", pal, addPart, nil)
    tagAnim(addPart(L.micro, "StringL", Vector3.new(0.028, 0.028, 1.02), CFrame.new(-0.46, 0.17, -0.56) * CFrame.Angles(0, math.rad(60), 0), "Accent", pal, nil, nil), "AnimString")
    tagAnim(addPart(L.micro, "StringR", Vector3.new(0.028, 0.028, 1.02), CFrame.new(0.46, 0.17, -0.56) * CFrame.Angles(0, math.rad(-60), 0), "Accent", pal, nil, nil), "AnimString")
    tagAnim(addPart(L.micro, "BoltTip", Vector3.new(0.08, 0.08, 0.20), CFrame.new(0, 0.22, -1.68), "Accent", pal, nil, nil), "AnimString")
    addTubeScope(L, pal, addPart, Vector3.new(0, 0.41, 0.02), 0.56, 0.125, "XbowScope")
    return { muzzlePos = Vector3.new(0, 0.22, -1.80), charmPos = Vector3.new(0.11, 0.08, -0.14), leftGrip = Vector3.new(0, -0.04, -0.80), rightGrip = Vector3.new(0, -0.22, 0.24) }
end

function Builders.gunblade(L, pal, addPart)
    addPart(L.primary, "CarbineReceiver", Vector3.new(0.19, 0.24, 1.14), CFrame.new(0, 0.13, -0.08), "Primary", pal, nil, nil)
    addCyl(L.sub, "UpperBarrel", 1.18, 0.095, CFrame.new(0, 0.18, -1.24), "Gunmetal", pal, addPart, nil)
    -- Signature full-length under-barrel sword blade
    addPart(L.sub, "BladeSpine", Vector3.new(0.055, 0.14, 2.08), CFrame.new(0, -0.03, -1.48), "Secondary", pal, nil, nil)
    addPart(L.micro, "BladeEdge", Vector3.new(0.03, 0.065, 2.16), CFrame.new(0, -0.12, -1.52), "Accent", pal, nil, nil)
    addPart(L.joinery, "BladeClamp", Vector3.new(0.13, 0.28, 0.12), CFrame.new(0, 0.06, -1.42), "Metal", pal, nil, nil)
    addPart(L.joinery, "KnuckleGuard", Vector3.new(0.075, 0.04, 0.42), CFrame.new(0, -0.36, 0.08) * CFrame.Angles(math.rad(14), 0, 0), "Gunmetal", pal, nil, nil)
    addTacticalStock(L, pal, addPart, 0.46, 0.10)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.22, 0.30), "Grip", -18, nil)
    animPart(addPart(L.sub, "AnimMag", Vector3.new(0.11, 0.36, 0.20), CFrame.new(0, -0.20, -0.18), "Gunmetal", pal, nil, nil), "AnimMag", "AnimMag")
    animPart(addPart(L.joinery, "AnimBolt", Vector3.new(0.08, 0.04, 0.05), CFrame.new(0.12, 0.18, -0.20), "Metal", pal, nil, nil), "AnimBolt", "AnimBolt")
    addReflexOptic(L, pal, addPart, Vector3.new(0, 0.38, -0.06), "GBOptic")
    return { muzzlePos = Vector3.new(0, 0.18, -1.96), charmPos = Vector3.new(0.12, 0.10, 0.12), leftGrip = Vector3.new(0, 0.02, -0.76), rightGrip = Vector3.new(0, -0.22, 0.30) }
end

function Builders.rpg(L, pal, addPart)
    addCyl(L.primary, "LaunchTube", 2.75, 0.27, CFrame.new(0, 0.12, -0.10), "Primary", pal, addPart, nil)
    addCyl(L.primary, "WoodHeatShield", 1.12, 0.33, CFrame.new(0, 0.12, -0.02), "Secondary", pal, addPart, nil)
    addCyl(L.sub, "RearVenturi", 0.52, 0.38, CFrame.new(0, 0.12, 1.50), "Gunmetal", pal, addPart, nil)
    animPart(addCyl(L.sub, "AnimMag", 0.54, 0.44, CFrame.new(0, 0.12, -1.82), "Primary", pal, addPart, nil), "AnimMag", "AnimMag")
    tagAnim(addCyl(L.sub, "WarheadCone", 0.32, 0.26, CFrame.new(0, 0.12, -2.22), "Accent", pal, addPart, nil), "AnimMag")
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.20, -0.44), "FrontGrip", -12, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.20, 0.32), "RearGrip", -18, nil)
    addPart(L.joinery, "SideBracket", Vector3.new(0.16, 0.14, 0.16), CFrame.new(-0.19, 0.20, -0.32), "Gunmetal", pal, nil, nil)
    addPart(L.micro, "FrontIronSight", Vector3.new(0.05, 0.16, 0.06), CFrame.new(0, 0.33, -1.24), "Metal", pal, nil, nil)
    addCyl(L.micro, "TubeBand1", 0.06, 0.35, CFrame.new(0, 0.12, -0.44), "Brass", pal, addPart, nil)
    addCyl(L.micro, "TubeBand2", 0.06, 0.35, CFrame.new(0, 0.12, 0.40), "Brass", pal, addPart, nil)
    return { muzzlePos = Vector3.new(0, 0.12, -2.42), charmPos = Vector3.new(0.18, 0.10, -0.10), leftGrip = Vector3.new(0, -0.20, -0.44), rightGrip = Vector3.new(0, -0.20, 0.32) }
end

function Builders.wildcat(L, pal, addPart)
    addPart(L.primary, "UpperBody", Vector3.new(0.18, 0.23, 1.14), CFrame.new(0, 0.13, -0.14), "Primary", pal, nil, nil)
    addPart(L.primary, "TopShroud", Vector3.new(0.15, 0.08, 1.08), CFrame.new(0, 0.27, -0.14), "Secondary", pal, nil, nil)
    addCyl(L.sub, "Suppressor", 0.48, 0.14, CFrame.new(0, 0.13, -0.96), "Gunmetal", pal, addPart, nil)
    addPart(L.sub, "Foregrip", Vector3.new(0.105, 0.32, 0.115), CFrame.new(0, -0.20, -0.58), "Grip", pal, nil, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.20, 0.26), "Grip", -18, nil)
    -- Jungle-style dual coupled mags matching 0.78s flip reload
    animPart(addPart(L.sub, "AnimMag", Vector3.new(0.10, 0.56, 0.15), CFrame.new(-0.04, -0.32, -0.24) * CFrame.Angles(math.rad(14), 0, 0), "Gunmetal", pal, nil, nil), "AnimMag", "AnimMag")
    tagAnim(addPart(L.sub, "JungleMag2", Vector3.new(0.10, 0.56, 0.15), CFrame.new(0.08, -0.30, -0.24) * CFrame.Angles(math.rad(14), 0, 0), "Secondary", pal, nil, nil), "AnimMag")
    tagAnim(addPart(L.micro, "JungleTape", Vector3.new(0.24, 0.12, 0.17), CFrame.new(0.02, -0.26, -0.24) * CFrame.Angles(math.rad(14), 0, 0), "Accent", pal, nil, nil), "AnimMag")
    addCyl(L.joinery, "WireStockTop", 0.68, 0.04, CFrame.new(0, 0.18, 0.76), "Metal", pal, addPart, nil)
    addCyl(L.joinery, "WireStockBot", 0.68, 0.04, CFrame.new(0, 0.04, 0.76), "Metal", pal, addPart, nil)
    addPart(L.joinery, "WireButt", Vector3.new(0.14, 0.32, 0.08), CFrame.new(0, 0.11, 1.12), "Grip", pal, nil, nil)
    animPart(addPart(L.joinery, "AnimBolt", Vector3.new(0.08, 0.04, 0.05), CFrame.new(-0.11, 0.18, -0.40), "Metal", pal, nil, nil), "AnimBolt", "AnimBolt")
    addReflexOptic(L, pal, addPart, Vector3.new(0, 0.36, -0.08), "WCOptic")
    return { muzzlePos = Vector3.new(0, 0.13, -1.24), charmPos = Vector3.new(0.11, 0.10, 0.08), leftGrip = Vector3.new(0, -0.20, -0.58), rightGrip = Vector3.new(0, -0.20, 0.26) }
end

function Builders.energy_rifle(L, pal, addPart)
    addPart(L.primary, "RearBody", Vector3.new(0.20, 0.30, 0.96), CFrame.new(0, 0.08, 0.24), "Primary", pal, nil, nil)
    addPart(L.primary, "UpperBridge", Vector3.new(0.16, 0.09, 1.98), CFrame.new(0, 0.28, -0.50), "Secondary", pal, nil, nil)
    addPart(L.primary, "LowerBridge", Vector3.new(0.16, 0.10, 1.90), CFrame.new(0, -0.06, -0.52), "Primary", pal, nil, nil)
    for i, cz in { -0.38, -0.80, -1.22 } do
        local role: ColorRole = if i == 2 then "Optic" else "Accent"
        local p = addCyl(L.sub, if i == 2 then "AnimMag" else `EnergyCoil_{i}`, 0.28, 0.16, CFrame.new(0, 0.12, cz), role, pal, addPart, nil)
        if i == 2 then
            tagAnim(p, "AnimMag")
        end
    end
    addCyl(L.sub, "EmitterBarrel", 0.60, 0.125, CFrame.new(0, 0.12, -1.76), "Metal", pal, addPart, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.22, 0.38), "Grip", -18, nil)
    addPart(L.sub, "Foregrip", Vector3.new(0.12, 0.26, 0.22), CFrame.new(0, -0.18, -0.76), "Grip", pal, nil, nil)
    addPart(L.micro, "EmitterGlowTip", Vector3.new(0.08, 0.08, 0.18), CFrame.new(0, 0.12, -2.08), "Accent", pal, nil, nil)
    addReflexOptic(L, pal, addPart, Vector3.new(0, 0.39, 0.04), "EROptic")
    return { muzzlePos = Vector3.new(0, 0.12, -2.20), charmPos = Vector3.new(0.12, 0.10, 0.24), leftGrip = Vector3.new(0, -0.18, -0.76), rightGrip = Vector3.new(0, -0.22, 0.38) }
end

function Builders.flamethrower(L, pal, addPart)
    addPart(L.primary, "ChassisFrame", Vector3.new(0.24, 0.26, 1.56), CFrame.new(0, 0.08, -0.18), "Secondary", pal, nil, nil)
    addCyl(L.sub, "FuelTank", 0.72, 0.34, CFrame.new(0, -0.10, 0.20), "Primary", pal, addPart, nil)
    addCyl(L.micro, "TankGaugeBand", 0.10, 0.36, CFrame.new(0, -0.10, 0.20), "Brass", pal, addPart, nil)
    addCyl(L.sub, "ProjectorBarrel", 1.12, 0.145, CFrame.new(0, 0.12, -1.28), "Gunmetal", pal, addPart, nil)
    addCyl(L.joinery, "PerforatedShroud", 0.74, 0.22, CFrame.new(0, 0.12, -1.24), "Metal", pal, addPart, nil)
    addPart(L.micro, "PilotIgniterArm", Vector3.new(0.05, 0.10, 0.36), CFrame.new(0, -0.02, -1.86), "Brass", pal, nil, nil)
    addPart(L.micro, "PilotFlameTip", Vector3.new(0.075, 0.09, 0.09), CFrame.new(0, 0.06, -2.02), "Accent", pal, Enum.PartType.Ball, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.24, 0.56), "RearGrip", -16, nil)
    addPart(L.sub, "TopCarryGrip", Vector3.new(0.28, 0.07, 0.08), CFrame.new(0, 0.30, -0.44), "Grip", pal, nil, nil)
    addPart(L.joinery, "CarryStrutL", Vector3.new(0.05, 0.14, 0.07), CFrame.new(-0.12, 0.22, -0.44), "Metal", pal, nil, nil)
    addPart(L.joinery, "CarryStrutR", Vector3.new(0.05, 0.14, 0.07), CFrame.new(0.12, 0.22, -0.44), "Metal", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.12, -2.10), charmPos = Vector3.new(0.14, 0.10, -0.04), leftGrip = Vector3.new(-0.12, 0.26, -0.44), rightGrip = Vector3.new(0, -0.24, 0.56) }
end

function Builders.grenade_launcher(L, pal, addPart)
    addPart(L.primary, "FrameSpine", Vector3.new(0.20, 0.16, 1.38), CFrame.new(0, 0.20, -0.08), "Secondary", pal, nil, nil)
    addPart(L.primary, "LowerBridge", Vector3.new(0.18, 0.12, 0.88), CFrame.new(0, -0.08, 0.10), "Primary", pal, nil, nil)
    -- 6-chamber rotating drum
    animPart(addCyl(L.sub, "AnimCylinder", 0.44, 0.48, CFrame.new(0, 0.06, -0.20), "Primary", pal, addPart, nil), "AnimCylinder", "AnimCylinder")
    for k = 0, 5 do
        local ang = k * (math.pi / 3)
        tagAnim(addCyl(L.micro, `DrumShell_{k}`, 0.46, 0.11, CFrame.new(math.cos(ang) * 0.15, 0.06 + math.sin(ang) * 0.15, -0.20), "Brass", pal, addPart, nil), "AnimCylinder")
    end
    addCyl(L.sub, "ShortBarrel", 0.78, 0.20, CFrame.new(0, 0.11, -0.96), "Gunmetal", pal, addPart, nil)
    addTacticalStock(L, pal, addPart, 0.48, 0.08)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.24, 0.34), "Grip", -18, nil)
    addPart(L.sub, "FrontGrip", Vector3.new(0.11, 0.30, 0.12), CFrame.new(0, -0.18, -0.84), "Grip", pal, nil, nil)
    addPart(L.micro, "LadderSight", Vector3.new(0.09, 0.18, 0.04), CFrame.new(0, 0.36, -0.08), "Accent", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.11, -1.42), charmPos = Vector3.new(0.13, 0.16, 0.14), leftGrip = Vector3.new(0, -0.18, -0.84), rightGrip = Vector3.new(0, -0.24, 0.34) }
end

function Builders.minigun(L, pal, addPart)
    addPart(L.primary, "DriveMotor", Vector3.new(0.46, 0.44, 0.96), CFrame.new(0, 0.05, 0.16), "Primary", pal, nil, nil)
    addPart(L.sub, "AmmoDrum", Vector3.new(0.32, 0.42, 0.56), CFrame.new(-0.34, -0.14, 0.16), "Secondary", pal, nil, nil)
    addPart(L.micro, "LinkedBelt", Vector3.new(0.18, 0.09, 0.30), CFrame.new(-0.18, 0.02, 0.12), "Brass", pal, nil, nil)
    -- 6-barrel rotating Gatling cluster
    local center = Vector3.new(0, 0.08, -1.30)
    animPart(addCyl(L.joinery, "AnimBarrel", 0.14, 0.44, CFrame.new(0, 0.08, -0.88), "Metal", pal, addPart, nil), "AnimBarrel", "AnimBarrel")
    tagAnim(addCyl(L.joinery, "ClampMid", 0.10, 0.44, CFrame.new(0, 0.08, -1.56), "Metal", pal, addPart, nil), "AnimBarrel")
    tagAnim(addCyl(L.joinery, "ClampFront", 0.12, 0.46, CFrame.new(0, 0.08, -2.08), "Secondary", pal, addPart, nil), "AnimBarrel")
    for i = 0, 5 do
        local ang = i * (math.pi / 3)
        local bx = math.cos(ang) * 0.15
        local by = math.sin(ang) * 0.15
        tagAnim(addCyl(L.sub, `GatlingBarrel_{i}`, 1.78, 0.075, CFrame.new(center + Vector3.new(bx, by, 0)), "Gunmetal", pal, addPart, nil), "AnimBarrel")
    end
    addPart(L.joinery, "TopCarryBar", Vector3.new(0.36, 0.075, 0.09), CFrame.new(0, 0.44, -0.44), "Grip", pal, nil, nil)
    addPart(L.joinery, "CarrySideL", Vector3.new(0.05, 0.24, 0.07), CFrame.new(-0.18, 0.32, -0.44), "Metal", pal, nil, nil)
    addPart(L.joinery, "CarrySideR", Vector3.new(0.05, 0.24, 0.07), CFrame.new(0.18, 0.32, -0.44), "Metal", pal, nil, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.20, 0.80), "RearTriggerGrip", -12, nil)
    return { muzzlePos = Vector3.new(0, 0.08, -2.28), charmPos = Vector3.new(0.24, 0.16, 0.18), leftGrip = Vector3.new(-0.10, 0.44, -0.44), rightGrip = Vector3.new(0, -0.20, 0.80) }
end

function Builders.paintball_gun(L, pal, addPart)
    addPart(L.primary, "MarkerBody", Vector3.new(0.16, 0.20, 1.06), CFrame.new(0, 0.10, -0.14), "Primary", pal, nil, nil)
    addCyl(L.sub, "PortedBarrel", 0.94, 0.09, CFrame.new(0, 0.14, -1.08), "Secondary", pal, addPart, nil)
    addCyl(L.sub, "AirTankStock", 0.72, 0.25, CFrame.new(0, -0.08, 0.78), "Gunmetal", pal, addPart, nil)
    addPart(L.joinery, "FeedNeck", Vector3.new(0.11, 0.18, 0.11), CFrame.new(0.08, 0.25, -0.20), "Metal", pal, nil, nil)
    addPart(L.sub, "PaintHopper", Vector3.new(0.28, 0.28, 0.50), CFrame.new(0.12, 0.44, -0.16), "Secondary", pal, Enum.PartType.Ball, nil)
    addPart(L.micro, "HopperPaintFill", Vector3.new(0.18, 0.16, 0.28), CFrame.new(0.12, 0.44, -0.18), "Accent", pal, Enum.PartType.Ball, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.22, 0.18), "Grip", -16, nil)
    addPart(L.joinery, "DoubleTriggerFrame", Vector3.new(0.06, 0.18, 0.24), CFrame.new(0, -0.12, -0.02), "Metal", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.14, -1.62), charmPos = Vector3.new(-0.10, 0.12, 0.04), leftGrip = Vector3.new(0, 0.02, -0.68), rightGrip = Vector3.new(0, -0.22, 0.18) }
end

function Builders.distortion(L, pal, addPart)
    addPart(L.primary, "VortexChassis", Vector3.new(0.24, 0.28, 1.32), CFrame.new(0, 0.08, 0.02), "Primary", pal, nil, nil)
    addPart(L.sub, "UpperProng", Vector3.new(0.16, 0.11, 0.96), CFrame.new(0, 0.28, -0.82) * CFrame.Angles(math.rad(6), 0, 0), "Secondary", pal, nil, nil)
    addPart(L.sub, "LowerProng", Vector3.new(0.16, 0.11, 0.96), CFrame.new(0, -0.08, -0.82) * CFrame.Angles(math.rad(-6), 0, 0), "Secondary", pal, nil, nil)
    animPart(addPart(L.micro, "AnimMag", Vector3.new(0.28, 0.28, 0.28), CFrame.new(0, 0.10, -0.94), "Accent", pal, Enum.PartType.Ball, nil), "AnimMag", "AnimMag")
    addCyl(L.joinery, "GravityRing", 0.06, 0.42, CFrame.new(0, 0.10, -1.16), "Metal", pal, addPart, nil)
    addPart(L.micro, "RuneFinL", Vector3.new(0.04, 0.18, 0.72), CFrame.new(-0.14, 0.10, -0.18), "Accent", pal, nil, nil)
    addPart(L.micro, "RuneFinR", Vector3.new(0.04, 0.18, 0.72), CFrame.new(0.14, 0.10, -0.18), "Accent", pal, nil, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.24, 0.34), "Grip", -18, nil)
    addPart(L.sub, "Foregrip", Vector3.new(0.12, 0.24, 0.16), CFrame.new(0, -0.22, -0.58), "Grip", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.10, -1.42), charmPos = Vector3.new(0.14, 0.14, 0.20), leftGrip = Vector3.new(0, -0.22, -0.58), rightGrip = Vector3.new(0, -0.24, 0.34) }
end

function Builders.permafrost(L, pal, addPart)
    addPart(L.primary, "CryoChassis", Vector3.new(0.20, 0.24, 1.38), CFrame.new(0, 0.11, -0.12), "Primary", pal, nil, nil)
    addPart(L.sub, "FrostShroud", Vector3.new(0.22, 0.16, 0.76), CFrame.new(0, 0.14, -0.92), "Secondary", pal, nil, nil)
    addCyl(L.sub, "CryoBarrel", 0.74, 0.095, CFrame.new(0, 0.12, -1.62), "Metal", pal, addPart, nil)
    -- Detachable cryo-core magazine (thrown on M2!)
    animPart(addPart(L.sub, "AnimMag", Vector3.new(0.12, 0.40, 0.22), CFrame.new(0, -0.22, -0.34), "Accent", pal, nil, 0.15), "AnimMag", "AnimMag")
    addPart(L.micro, "CryoEmitterTip", Vector3.new(0.13, 0.13, 0.18), CFrame.new(0, 0.12, -1.98), "Accent", pal, nil, nil)
    addTacticalStock(L, pal, addPart, 0.50, 0.10)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.24, 0.28), "Grip", -16, nil)
    addReflexOptic(L, pal, addPart, Vector3.new(0, 0.34, -0.04), "PFOptic")
    return { muzzlePos = Vector3.new(0, 0.12, -2.12), charmPos = Vector3.new(0.12, 0.08, 0.16), leftGrip = Vector3.new(0, 0.02, -0.82), rightGrip = Vector3.new(0, -0.24, 0.28) }
end

function Builders.scepter(L, pal, addPart)
    addCyl(L.primary, "StaffShaft", 2.55, 0.12, CFrame.new(0, 0.04, -0.58), "Primary", pal, addPart, nil)
    addCyl(L.joinery, "GoldCollarMid", 0.12, 0.165, CFrame.new(0, 0.04, -0.20), "Brass", pal, addPart, nil)
    addCyl(L.joinery, "GoldCollarHead", 0.16, 0.19, CFrame.new(0, 0.04, -1.78), "Brass", pal, addPart, nil)
    addPart(L.sub, "WingL", Vector3.new(0.06, 0.34, 0.42), CFrame.new(-0.18, 0.18, -2.02) * CFrame.Angles(0, 0, math.rad(28)), "Secondary", pal, nil, nil)
    addPart(L.sub, "WingR", Vector3.new(0.06, 0.34, 0.42), CFrame.new(0.18, 0.18, -2.02) * CFrame.Angles(0, 0, math.rad(-28)), "Secondary", pal, nil, nil)
    addPart(L.micro, "ArcaneOrb", Vector3.new(0.30, 0.30, 0.30), CFrame.new(0, 0.18, -2.14), "Accent", pal, Enum.PartType.Ball, nil)
    addPart(L.sub, "PommelCrystal", Vector3.new(0.14, 0.14, 0.24), CFrame.new(0, 0.04, 0.78), "Accent", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.18, -2.36), charmPos = Vector3.new(0.09, 0.04, -0.40), leftGrip = Vector3.new(0, 0.04, -0.88), rightGrip = Vector3.new(0, 0.02, 0.16) }
end

-- ============================================================================
-- 12 SECONDARY WEAPON BLUEPRINTS
-- ============================================================================

function Builders.handgun(L, pal, addPart)
    addPart(L.primary, "PolymerFrame", Vector3.new(0.15, 0.12, 0.84), CFrame.new(0, 0.04, -0.06), "Secondary", pal, nil, nil)
    animPart(addPart(L.primary, "AnimBolt", Vector3.new(0.158, 0.125, 0.86), CFrame.new(0, 0.165, -0.07), "Primary", pal, nil, nil), "AnimBolt", "AnimBolt")
    addCyl(L.sub, "MuzzleTip", 0.10, 0.075, CFrame.new(0, 0.15, -0.52), "Gunmetal", pal, addPart, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.18, 0.22), "Grip", -18, Vector3.new(0.14, 0.38, 0.18))
    addTriggerGuard(L, pal, addPart, Vector3.new(0, -0.07, -0.02))
    animPart(addPart(L.sub, "AnimMag", Vector3.new(0.10, 0.34, 0.14), CFrame.new(0, -0.22, 0.22) * CFrame.Angles(math.rad(-18), 0, 0), "Gunmetal", pal, nil, nil), "AnimMag", "AnimMag")
    tagAnim(addPart(L.micro, "FrontIron", Vector3.new(0.03, 0.04, 0.04), CFrame.new(0, 0.24, -0.44), "Accent", pal, nil, nil), "AnimBolt")
    tagAnim(addPart(L.micro, "RearIron", Vector3.new(0.11, 0.04, 0.04), CFrame.new(0, 0.24, 0.31), "Metal", pal, nil, nil), "AnimBolt")
    return { muzzlePos = Vector3.new(0, 0.15, -0.60), charmPos = Vector3.new(0.09, 0.05, 0.16), leftGrip = Vector3.new(-0.04, -0.20, 0.14), rightGrip = Vector3.new(0, -0.18, 0.22) }
end

function Builders.uzi(L, pal, addPart)
    addPart(L.primary, "StampedReceiver", Vector3.new(0.19, 0.22, 0.84), CFrame.new(0, 0.13, -0.12), "Primary", pal, nil, nil)
    addCyl(L.sub, "Barrel", 0.38, 0.085, CFrame.new(0, 0.13, -0.70), "Gunmetal", pal, addPart, nil)
    addPart(L.sub, "FoldedStockPlate", Vector3.new(0.16, 0.16, 0.08), CFrame.new(0, 0.12, 0.35), "Secondary", pal, nil, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.16, -0.02), "Grip", -6, Vector3.new(0.15, 0.38, 0.19))
    animPart(addPart(L.sub, "AnimMag", Vector3.new(0.10, 0.56, 0.13), CFrame.new(0, -0.34, -0.02) * CFrame.Angles(math.rad(-6), 0, 0), "Gunmetal", pal, nil, nil), "AnimMag", "AnimMag")
    animPart(addPart(L.joinery, "AnimBolt", Vector3.new(0.06, 0.055, 0.12), CFrame.new(0, 0.27, -0.14), "Metal", pal, nil, nil), "AnimBolt", "AnimBolt")
    addPart(L.micro, "RearSightEars", Vector3.new(0.13, 0.06, 0.05), CFrame.new(0, 0.27, 0.24), "Metal", pal, nil, nil)
    addPart(L.micro, "FrontPost", Vector3.new(0.04, 0.06, 0.04), CFrame.new(0, 0.27, -0.50), "Accent", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.13, -0.92), charmPos = Vector3.new(0.11, 0.12, 0.12), leftGrip = Vector3.new(-0.04, -0.02, -0.34), rightGrip = Vector3.new(0, -0.16, -0.02) }
end

function Builders.revolver(L, pal, addPart)
    addPart(L.primary, "Frame", Vector3.new(0.15, 0.22, 0.54), CFrame.new(0, 0.08, 0.02), "Primary", pal, nil, nil)
    addPart(L.primary, "BarrelRib", Vector3.new(0.13, 0.15, 0.82), CFrame.new(0, 0.13, -0.64), "Primary", pal, nil, nil)
    addPart(L.sub, "Underlug", Vector3.new(0.10, 0.08, 0.72), CFrame.new(0, 0.03, -0.60), "Metal", pal, nil, nil)
    animPart(addCyl(L.sub, "AnimCylinder", 0.28, 0.24, CFrame.new(0, 0.10, -0.02), "Metal", pal, addPart, nil), "AnimCylinder", "AnimCylinder")
    for c = 0, 5 do
        local ang = c * (math.pi / 3)
        tagAnim(addCyl(L.micro, `Chamber_{c}`, 0.295, 0.055, CFrame.new(math.cos(ang) * 0.075, 0.10 + math.sin(ang) * 0.075, -0.02), "Brass", pal, addPart, nil), "AnimCylinder")
    end
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.18, 0.34), "WoodGrip", -28, Vector3.new(0.14, 0.42, 0.18))
    addPart(L.joinery, "HammerSpur", Vector3.new(0.04, 0.09, 0.10), CFrame.new(0, 0.22, 0.26) * CFrame.Angles(math.rad(-25), 0, 0), "Metal", pal, nil, nil)
    addPart(L.micro, "FrontBladeSight", Vector3.new(0.03, 0.06, 0.08), CFrame.new(0, 0.23, -1.00), "Accent", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.15, -1.10), charmPos = Vector3.new(0.09, 0.04, 0.16), leftGrip = Vector3.new(-0.04, -0.20, 0.26), rightGrip = Vector3.new(0, -0.18, 0.34) }
end

function Builders.shorty(L, pal, addPart)
    addPart(L.primary, "BreakFrame", Vector3.new(0.22, 0.20, 0.44), CFrame.new(0, 0.07, 0.08), "Primary", pal, nil, nil)
    -- Side-by-side twin sawed-off barrels
    addCyl(L.sub, "BarrelL", 0.92, 0.11, CFrame.new(-0.062, 0.14, -0.58), "Gunmetal", pal, addPart, nil)
    addCyl(L.sub, "BarrelR", 0.92, 0.11, CFrame.new(0.062, 0.14, -0.58), "Gunmetal", pal, addPart, nil)
    addPart(L.sub, "WoodForend", Vector3.new(0.20, 0.10, 0.48), CFrame.new(0, 0.04, -0.38), "Secondary", pal, nil, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.14, 0.42), "SawedStock", -36, Vector3.new(0.17, 0.44, 0.20))
    addPart(L.joinery, "BreakLever", Vector3.new(0.05, 0.04, 0.14), CFrame.new(0, 0.20, 0.22), "Metal", pal, nil, nil)
    addPart(L.micro, "ShellPrimerL", Vector3.new(0.02, 0.08, 0.08), CFrame.new(-0.062, 0.14, -0.10), "Brass", pal, nil, nil)
    addPart(L.micro, "ShellPrimerR", Vector3.new(0.02, 0.08, 0.08), CFrame.new(0.062, 0.14, -0.10), "Brass", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.14, -1.10), charmPos = Vector3.new(0.13, 0.06, 0.12), leftGrip = Vector3.new(0, 0.0, -0.38), rightGrip = Vector3.new(0, -0.14, 0.42) }
end

function Builders.spray(L, pal, addPart)
    addPart(L.primary, "IntegrallySuppFrame", Vector3.new(0.17, 0.19, 1.12), CFrame.new(0, 0.13, -0.22), "Primary", pal, nil, nil)
    addPart(L.sub, "LowerReceiver", Vector3.new(0.16, 0.10, 0.68), CFrame.new(0, -0.01, 0.02), "Secondary", pal, nil, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.20, 0.24), "Grip", -18, Vector3.new(0.14, 0.40, 0.17))
    animPart(addPart(L.sub, "AnimMag", Vector3.new(0.105, 0.52, 0.14), CFrame.new(0, -0.32, 0.26) * CFrame.Angles(math.rad(-18), 0, 0), "Gunmetal", pal, nil, nil), "AnimMag", "AnimMag")
    addPart(L.micro, "SideLaserBar", Vector3.new(0.19, 0.035, 0.52), CFrame.new(0, 0.14, -0.44), "Accent", pal, nil, nil)
    addReflexOptic(L, pal, addPart, Vector3.new(0, 0.30, -0.06), "SprayOptic")
    return { muzzlePos = Vector3.new(0, 0.14, -0.84), charmPos = Vector3.new(0.10, 0.08, 0.10), leftGrip = Vector3.new(-0.04, -0.18, 0.16), rightGrip = Vector3.new(0, -0.20, 0.24) }
end

function Builders.daggers(L, pal, addPart)
    -- Dual throwing daggers (Right hand primary + Left hand offhand)
    for _, side in { -1, 1 } do
        local xOff = if side == 1 then 0 else -0.58
        local zOff = if side == 1 then 0 else -0.12
        local grp = if side == 1 then nil else "AnimOffhand"
        local p1 = addPart(L.primary, `Blade_{side}`, Vector3.new(0.03, 0.10, 0.72), CFrame.new(xOff, 0.06, -0.46 + zOff), "Primary", pal, nil, nil)
        local p2 = addPart(L.sub, `Guard_{side}`, Vector3.new(0.16, 0.14, 0.045), CFrame.new(xOff, 0.06, -0.08 + zOff), "Secondary", pal, nil, nil)
        local p3 = addPart(L.sub, `Handle_{side}`, Vector3.new(0.08, 0.09, 0.34), CFrame.new(xOff, 0.06, 0.11 + zOff), "Grip", pal, nil, nil)
        local p4 = addPart(L.micro, `EdgeGlow_{side}`, Vector3.new(0.016, 0.035, 0.68), CFrame.new(xOff, 0.02, -0.48 + zOff), "Accent", pal, nil, nil)
        if grp ~= nil then
            tagAnim(p1, grp)
            tagAnim(p2, grp)
            tagAnim(p3, grp)
            tagAnim(p4, grp)
        end
    end
    return { muzzlePos = Vector3.new(0, 0.06, -0.86), charmPos = Vector3.new(0.08, 0.06, 0.20), leftGrip = Vector3.new(-0.58, 0.06, -0.01), rightGrip = Vector3.new(0, 0.06, 0.11) }
end

function Builders.flare_gun(L, pal, addPart)
    addPart(L.primary, "SignalFrame", Vector3.new(0.16, 0.19, 0.56), CFrame.new(0, 0.07, 0.02), "Primary", pal, nil, nil)
    addCyl(L.primary, "FlaredBarrel", 0.56, 0.17, CFrame.new(0, 0.14, -0.48), "Primary", pal, addPart, nil)
    addCyl(L.micro, "MuzzleBell", 0.10, 0.22, CFrame.new(0, 0.14, -0.74), "Secondary", pal, addPart, nil)
    addCyl(L.micro, "FlareCartridgeGlow", 0.06, 0.13, CFrame.new(0, 0.14, -0.76), "Accent", pal, addPart, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.18, 0.22), "Grip", -20, Vector3.new(0.14, 0.38, 0.18))
    addPart(L.joinery, "BreakHinge", Vector3.new(0.18, 0.08, 0.09), CFrame.new(0, 0.05, -0.22), "Metal", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.14, -0.82), charmPos = Vector3.new(0.10, 0.06, 0.14), leftGrip = Vector3.new(-0.04, -0.20, 0.14), rightGrip = Vector3.new(0, -0.18, 0.22) }
end

function Builders.exogun(L, pal, addPart)
    addPart(L.primary, "SciFiChassis", Vector3.new(0.17, 0.20, 0.94), CFrame.new(0, 0.10, -0.14), "Primary", pal, nil, nil)
    addPart(L.sub, "UpperRailShroud", Vector3.new(0.13, 0.09, 0.88), CFrame.new(0, 0.24, -0.18), "Secondary", pal, nil, nil)
    animPart(addPart(L.micro, "AnimMag", Vector3.new(0.11, 0.16, 0.32), CFrame.new(0, 0.12, -0.16), "Accent", pal, nil, nil), "AnimMag", "AnimMag")
    addPart(L.sub, "ProngTop", Vector3.new(0.08, 0.055, 0.34), CFrame.new(0, 0.18, -0.76), "Metal", pal, nil, nil)
    addPart(L.sub, "ProngBot", Vector3.new(0.08, 0.055, 0.34), CFrame.new(0, 0.05, -0.76), "Metal", pal, nil, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.18, 0.24), "Grip", -20, nil)
    addPart(L.micro, "HoloSight", Vector3.new(0.10, 0.09, 0.16), CFrame.new(0, 0.34, 0.02), "Optic", pal, nil, 0.3)
    return { muzzlePos = Vector3.new(0, 0.12, -0.96), charmPos = Vector3.new(0.11, 0.08, 0.14), leftGrip = Vector3.new(-0.04, -0.18, 0.14), rightGrip = Vector3.new(0, -0.18, 0.24) }
end

function Builders.energy_pistols(L, pal, addPart)
    -- Akimbo dual energy pistols (Right + Left)
    for _, side in { -1, 1 } do
        local xOff = if side == 1 then 0 else -0.64
        local grp = if side == 1 then nil else "AnimOffhand"
        local body = addPart(L.primary, `LaserBody_{side}`, Vector3.new(0.14, 0.17, 0.78), CFrame.new(xOff, 0.10, -0.10), "Primary", pal, nil, nil)
        local core = addPart(L.micro, `LaserCore_{side}`, Vector3.new(0.155, 0.06, 0.56), CFrame.new(xOff, 0.12, -0.14), "Accent", pal, nil, nil)
        local grip = addPart(L.sub, `LaserGrip_{side}`, Vector3.new(0.12, 0.34, 0.15), CFrame.new(xOff, -0.14, 0.18) * CFrame.Angles(math.rad(-18), 0, 0), "Grip", pal, nil, nil)
        if grp ~= nil then
            tagAnim(body, grp)
            tagAnim(core, grp)
            tagAnim(grip, grp)
        end
    end
    return { muzzlePos = Vector3.new(0, 0.12, -0.54), charmPos = Vector3.new(0.09, 0.06, 0.14), leftGrip = Vector3.new(-0.64, -0.14, 0.18), rightGrip = Vector3.new(0, -0.14, 0.18) }
end

function Builders.slingshot(L, pal, addPart)
    addPart(L.primary, "Handle", Vector3.new(0.11, 0.42, 0.13), CFrame.new(0, -0.06, -0.14) * CFrame.Angles(math.rad(-10), 0, 0), "Grip", pal, nil, nil)
    addPart(L.primary, "ForkBase", Vector3.new(0.14, 0.12, 0.12), CFrame.new(0, 0.16, -0.16), "Primary", pal, nil, nil)
    addPart(L.primary, "ForkL", Vector3.new(0.075, 0.34, 0.09), CFrame.new(-0.18, 0.32, -0.16) * CFrame.Angles(0, 0, math.rad(30)), "Primary", pal, nil, nil)
    addPart(L.primary, "ForkR", Vector3.new(0.075, 0.34, 0.09), CFrame.new(0.18, 0.32, -0.16) * CFrame.Angles(0, 0, math.rad(-30)), "Primary", pal, nil, nil)
    tagAnim(addPart(L.sub, "BandL", Vector3.new(0.032, 0.032, 0.38), CFrame.new(-0.14, 0.40, 0.02) * CFrame.Angles(0, math.rad(-36), 0), "Secondary", pal, nil, nil), "AnimString")
    tagAnim(addPart(L.sub, "BandR", Vector3.new(0.032, 0.032, 0.38), CFrame.new(0.14, 0.40, 0.02) * CFrame.Angles(0, math.rad(36), 0), "Secondary", pal, nil, nil), "AnimString")
    animPart(addPart(L.micro, "AnimString", Vector3.new(0.14, 0.14, 0.14), CFrame.new(0, 0.40, 0.16), "Accent", pal, Enum.PartType.Ball, nil), "AnimString", "AnimString")
    return { muzzlePos = Vector3.new(0, 0.42, -0.26), charmPos = Vector3.new(0.08, 0.04, -0.14), leftGrip = Vector3.new(0, -0.06, -0.14), rightGrip = Vector3.new(0, 0.40, 0.18) }
end

function Builders.warper(L, pal, addPart)
    addPart(L.primary, "ApertureBody", Vector3.new(0.20, 0.24, 0.92), CFrame.new(0, 0.10, -0.10), "Primary", pal, nil, nil)
    addPart(L.sub, "UpperArc", Vector3.new(0.18, 0.10, 0.86), CFrame.new(0, 0.25, -0.14), "Secondary", pal, nil, nil)
    addCyl(L.sub, "ApertureBarrel", 0.36, 0.26, CFrame.new(0, 0.12, -0.68), "Metal", pal, addPart, nil)
    addPart(L.micro, "PortalCore", Vector3.new(0.18, 0.18, 0.18), CFrame.new(0, 0.12, -0.24), "Accent", pal, Enum.PartType.Ball, nil)
    addCyl(L.micro, "EmitterGlowRing", 0.05, 0.29, CFrame.new(0, 0.12, -0.84), "Accent", pal, addPart, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.18, 0.24), "Grip", -18, nil)
    return { muzzlePos = Vector3.new(0, 0.12, -0.92), charmPos = Vector3.new(0.12, 0.12, 0.14), leftGrip = Vector3.new(-0.04, -0.18, 0.12), rightGrip = Vector3.new(0, -0.18, 0.24) }
end

function Builders.glass_cannon(L, pal, addPart)
    addPart(L.primary, "CrystalFrame", Vector3.new(0.15, 0.18, 0.96), CFrame.new(0, 0.12, -0.14), "Primary", pal, nil, 0.24)
    addPart(L.joinery, "GoldFiligree", Vector3.new(0.17, 0.05, 0.82), CFrame.new(0, 0.12, -0.12), "Secondary", pal, nil, nil)
    addPart(L.micro, "CrystalPrismTip", Vector3.new(0.12, 0.12, 0.26), CFrame.new(0, 0.12, -0.72), "Accent", pal, nil, 0.15)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.18, 0.22), "Grip", -18, nil)
    return { muzzlePos = Vector3.new(0, 0.12, -0.88), charmPos = Vector3.new(0.10, 0.10, 0.12), leftGrip = Vector3.new(-0.04, -0.18, 0.12), rightGrip = Vector3.new(0, -0.18, 0.22) }
end

-- ============================================================================
-- 11 MELEE WEAPON BLUEPRINTS
-- ============================================================================

function Builders.fists(L, pal, addPart)
    for _, side in { -1, 1 } do
        local xOff = if side == 1 then 0 else -0.68
        local grp = if side == 1 then nil else "AnimOffhand"
        local glove = addPart(L.primary, `BoxingWrap_{side}`, Vector3.new(0.24, 0.22, 0.30), CFrame.new(xOff, -0.02, -0.10), "Primary", pal, nil, nil)
        local plate = addPart(L.sub, `KnucklePlate_{side}`, Vector3.new(0.255, 0.09, 0.14), CFrame.new(xOff, 0.02, -0.22), "Secondary", pal, nil, nil)
        local strap = addPart(L.micro, `WristTape_{side}`, Vector3.new(0.23, 0.18, 0.10), CFrame.new(xOff, -0.04, 0.08), "Accent", pal, nil, nil)
        if grp ~= nil then
            tagAnim(glove, grp)
            tagAnim(plate, grp)
            tagAnim(strap, grp)
        end
    end
    return { muzzlePos = Vector3.new(0, 0.0, -0.32), charmPos = Vector3.new(0.14, 0.0, 0.06), leftGrip = Vector3.new(-0.68, -0.02, -0.04), rightGrip = Vector3.new(0, -0.02, -0.04) }
end

function Builders.chainsaw(L, pal, addPart)
    addPart(L.primary, "EngineHousing", Vector3.new(0.34, 0.36, 0.72), CFrame.new(0, 0.06, 0.08), "Primary", pal, nil, nil)
    addPart(L.sub, "SideExhaust", Vector3.new(0.08, 0.18, 0.38), CFrame.new(-0.20, 0.06, 0.08), "Gunmetal", pal, nil, nil)
    addPart(L.joinery, "WrapHandlebar", Vector3.new(0.42, 0.06, 0.06), CFrame.new(0, 0.32, -0.14), "Metal", pal, nil, nil)
    addPart(L.joinery, "HandlePostL", Vector3.new(0.06, 0.24, 0.06), CFrame.new(-0.20, 0.20, -0.14), "Metal", pal, nil, nil)
    addPart(L.joinery, "RearTriggerHandle", Vector3.new(0.10, 0.26, 0.30), CFrame.new(0, 0.04, 0.56), "Grip", pal, nil, nil)
    addPart(L.sub, "GuideBar", Vector3.new(0.045, 0.22, 1.38), CFrame.new(0, 0.04, -0.94), "Secondary", pal, nil, nil)
    for t = 0, 8 do
        tagAnim(addPart(L.micro, `ChainTooth_{t}`, Vector3.new(0.06, 0.05, 0.06), CFrame.new(0, 0.165, -0.32 - t * 0.14), "Metal", pal, nil, nil), "AnimBlade")
    end
    addPart(L.micro, "SawTipGuard", Vector3.new(0.055, 0.23, 0.12), CFrame.new(0, 0.04, -1.62), "Accent", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.04, -1.70), charmPos = Vector3.new(0.18, 0.16, 0.14), leftGrip = Vector3.new(-0.14, 0.32, -0.14), rightGrip = Vector3.new(0, 0.04, 0.56) }
end

function Builders.knife(L, pal, addPart)
    addPart(L.sub, "Grip", Vector3.new(0.08, 0.36, 0.12), CFrame.new(0, -0.12, 0.04) * CFrame.Angles(math.rad(-10), 0, 0), "Grip", pal, nil, nil)
    addPart(L.joinery, "CrossGuard", Vector3.new(0.14, 0.045, 0.22), CFrame.new(0, 0.07, 0.02), "Secondary", pal, nil, nil)
    animPart(addPart(L.primary, "AnimBlade", Vector3.new(0.032, 0.56, 0.12), CFrame.new(0, 0.36, -0.02), "Primary", pal, nil, nil), "AnimBlade", "AnimBlade")
    tagAnim(addPart(L.micro, "BladeEdge", Vector3.new(0.022, 0.58, 0.035), CFrame.new(0, 0.37, -0.09), "Accent", pal, nil, nil), "AnimBlade")
    addPart(L.micro, "PommelSpike", Vector3.new(0.07, 0.08, 0.09), CFrame.new(0, -0.32, 0.07), "Metal", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.68, -0.04), charmPos = Vector3.new(0.06, -0.10, 0.08), leftGrip = Vector3.new(-0.08, -0.14, 0.08), rightGrip = Vector3.new(0, -0.12, 0.04) }
end

function Builders.scythe(L, pal, addPart)
    addCyl(L.primary, "ReaperShaft", 3.10, 0.09, CFrame.new(0, 0.08, -0.22), "Primary", pal, addPart, nil)
    addPart(L.joinery, "HeadCollar", Vector3.new(0.16, 0.16, 0.22), CFrame.new(0, 0.08, -1.76), "Metal", pal, nil, nil)
    animPart(addPart(L.sub, "AnimBlade", Vector3.new(0.045, 0.24, 1.05), CFrame.new(-0.46, 0.14, -1.84) * CFrame.Angles(0, math.rad(76), 0), "Secondary", pal, nil, nil), "AnimBlade", "AnimBlade")
    tagAnim(addPart(L.sub, "BladeTip", Vector3.new(0.04, 0.18, 0.78), CFrame.new(-1.14, 0.14, -1.52) * CFrame.Angles(0, math.rad(118), 0), "Secondary", pal, nil, nil), "AnimBlade")
    tagAnim(addPart(L.micro, "CrescentGlowEdge", Vector3.new(0.025, 0.055, 1.08), CFrame.new(-0.46, 0.02, -1.86) * CFrame.Angles(0, math.rad(76), 0), "Accent", pal, nil, nil), "AnimBlade")
    return { muzzlePos = Vector3.new(-0.85, 0.14, -1.90), charmPos = Vector3.new(0.08, 0.10, -0.80), leftGrip = Vector3.new(0, 0.08, -0.78), rightGrip = Vector3.new(0, 0.08, 0.34) }
end

function Builders.katana(L, pal, addPart)
    addCyl(L.sub, "TsukaHandle", 0.72, 0.095, CFrame.new(0, -0.02, 0.18), "Secondary", pal, addPart, nil)
    addCyl(L.joinery, "TsubaGuard", 0.045, 0.26, CFrame.new(0, -0.02, -0.20), "Accent", pal, addPart, nil)
    animPart(addPart(L.primary, "AnimBlade", Vector3.new(0.03, 0.12, 2.38), CFrame.new(0, 0.02, -1.40) * CFrame.Angles(math.rad(2), 0, 0), "Primary", pal, nil, nil), "AnimBlade", "AnimBlade")
    tagAnim(addPart(L.micro, "HamonEdge", Vector3.new(0.02, 0.035, 2.42), CFrame.new(0, -0.035, -1.42) * CFrame.Angles(math.rad(2), 0, 0), "Metal", pal, nil, nil), "AnimBlade")
    return { muzzlePos = Vector3.new(0, 0.06, -2.65), charmPos = Vector3.new(0.08, 0.0, 0.42), leftGrip = Vector3.new(0, -0.02, 0.04), rightGrip = Vector3.new(0, -0.02, 0.32) }
end

function Builders.riot_shield(L, pal, addPart)
    addPart(L.primary, "ShieldSlab", Vector3.new(1.56, 2.24, 0.12), CFrame.new(0, 0.05, -0.52), "Primary", pal, nil, nil)
    addPart(L.sub, "ShieldWingL", Vector3.new(0.30, 2.16, 0.11), CFrame.new(-0.88, 0.05, -0.44) * CFrame.Angles(0, math.rad(-24), 0), "Secondary", pal, nil, nil)
    addPart(L.sub, "ShieldWingR", Vector3.new(0.30, 2.16, 0.11), CFrame.new(0.88, 0.05, -0.44) * CFrame.Angles(0, math.rad(24), 0), "Secondary", pal, nil, nil)
    addPart(L.micro, "ViewportWindow", Vector3.new(0.92, 0.36, 0.145), CFrame.new(0, 0.62, -0.52), "Optic", pal, nil, 0.38)
    addPart(L.joinery, "FrameBarTop", Vector3.new(1.62, 0.12, 0.155), CFrame.new(0, 1.14, -0.52), "Metal", pal, nil, nil)
    addPart(L.micro, "StatusStrip", Vector3.new(0.86, 0.06, 0.155), CFrame.new(0, 0.30, -0.52), "Accent", pal, nil, nil)
    addPart(L.sub, "RearHandle", Vector3.new(0.11, 0.38, 0.14), CFrame.new(0, 0.0, -0.32), "Grip", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.25, -0.72), charmPos = Vector3.new(0.46, 0.62, -0.42), leftGrip = Vector3.new(-0.32, 0.0, -0.34), rightGrip = Vector3.new(0, 0.0, -0.32) }
end

function Builders.battle_axe(L, pal, addPart)
    addCyl(L.sub, "WarHaft", 2.75, 0.10, CFrame.new(0, 0.0, -0.26), "Secondary", pal, addPart, nil)
    addPart(L.joinery, "HeadSocket", Vector3.new(0.18, 0.24, 0.26), CFrame.new(0, 0.0, -1.40), "Metal", pal, nil, nil)
    animPart(addPart(L.primary, "AnimBlade", Vector3.new(0.05, 0.96, 0.68), CFrame.new(0, 0.0, -1.42), "Primary", pal, nil, nil), "AnimBlade", "AnimBlade")
    tagAnim(addPart(L.micro, "AxeEdgeTop", Vector3.new(0.032, 0.12, 0.72), CFrame.new(0, 0.50, -1.42), "Accent", pal, nil, nil), "AnimBlade")
    tagAnim(addPart(L.micro, "AxeEdgeBot", Vector3.new(0.032, 0.12, 0.72), CFrame.new(0, -0.50, -1.42), "Accent", pal, nil, nil), "AnimBlade")
    addPart(L.joinery, "PommelSpike", Vector3.new(0.12, 0.12, 0.22), CFrame.new(0, 0.0, 1.18), "Metal", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.0, -1.85), charmPos = Vector3.new(0.08, 0.05, -0.70), leftGrip = Vector3.new(0, 0.0, -0.62), rightGrip = Vector3.new(0, 0.0, 0.28) }
end

function Builders.trowel(L, pal, addPart)
    addCyl(L.sub, "WoodHandle", 0.44, 0.10, CFrame.new(0, -0.02, 0.16), "Secondary", pal, addPart, nil)
    addCyl(L.joinery, "BrassFerrule", 0.08, 0.115, CFrame.new(0, -0.02, -0.08), "Brass", pal, addPart, nil)
    addPart(L.joinery, "CrankedNeck", Vector3.new(0.05, 0.12, 0.18), CFrame.new(0, 0.04, -0.18) * CFrame.Angles(math.rad(28), 0, 0), "Metal", pal, nil, nil)
    animPart(addPart(L.primary, "AnimBlade", Vector3.new(0.36, 0.035, 0.56), CFrame.new(0, 0.08, -0.50), "Primary", pal, nil, nil), "AnimBlade", "AnimBlade")
    tagAnim(addPart(L.micro, "BladePoint", Vector3.new(0.16, 0.032, 0.24), CFrame.new(0, 0.08, -0.84), "Primary", pal, nil, nil), "AnimBlade")
    return { muzzlePos = Vector3.new(0, 0.08, -0.98), charmPos = Vector3.new(0.08, 0.0, 0.18), leftGrip = Vector3.new(-0.08, -0.04, 0.16), rightGrip = Vector3.new(0, -0.02, 0.16) }
end

function Builders.spear(L, pal, addPart)
    addCyl(L.primary, "SpearShaft", 3.15, 0.085, CFrame.new(0, 0.04, -0.32), "Primary", pal, addPart, nil)
    addCyl(L.joinery, "SocketCollar", 0.22, 0.125, CFrame.new(0, 0.04, -1.90), "Brass", pal, addPart, nil)
    animPart(addPart(L.sub, "AnimBlade", Vector3.new(0.04, 0.22, 0.68), CFrame.new(0, 0.04, -2.32), "Secondary", pal, nil, nil), "AnimBlade", "AnimBlade")
    tagAnim(addPart(L.micro, "SpearTip", Vector3.new(0.025, 0.10, 0.26), CFrame.new(0, 0.04, -2.74), "Accent", pal, nil, nil), "AnimBlade")
    addPart(L.sub, "GripWrap", Vector3.new(0.105, 0.105, 0.52), CFrame.new(0, 0.04, -0.10), "Grip", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.04, -2.90), charmPos = Vector3.new(0.08, 0.04, -0.80), leftGrip = Vector3.new(0, 0.04, -0.68), rightGrip = Vector3.new(0, 0.04, 0.18) }
end

function Builders.maul(L, pal, addPart)
    addCyl(L.sub, "MaulShaft", 2.90, 0.11, CFrame.new(0, 0.0, -0.22), "Secondary", pal, addPart, nil)
    animPart(addPart(L.primary, "AnimBlade", Vector3.new(0.54, 0.48, 0.78), CFrame.new(0, 0.0, -1.52), "Primary", pal, nil, nil), "AnimBlade", "AnimBlade")
    tagAnim(addPart(L.joinery, "HammerFaceF", Vector3.new(0.58, 0.52, 0.10), CFrame.new(0, 0.0, -1.94), "Metal", pal, nil, nil), "AnimBlade")
    tagAnim(addPart(L.micro, "MaulSpikeBack", Vector3.new(0.18, 0.18, 0.28), CFrame.new(0, 0.0, -1.04), "Accent", pal, nil, nil), "AnimBlade")
    return { muzzlePos = Vector3.new(0, 0.0, -2.06), charmPos = Vector3.new(0.09, 0.06, -0.78), leftGrip = Vector3.new(0, 0.0, -0.64), rightGrip = Vector3.new(0, 0.0, 0.34) }
end

function Builders.glast_shard(L, pal, addPart)
    addPart(L.sub, "ClothWrapGrip", Vector3.new(0.09, 0.34, 0.13), CFrame.new(0, -0.10, 0.04), "Grip", pal, nil, nil)
    animPart(addPart(L.primary, "AnimBlade", Vector3.new(0.05, 0.72, 0.24), CFrame.new(0, 0.38, -0.02) * CFrame.Angles(0, 0, math.rad(4)), "Primary", pal, nil, 0.22), "AnimBlade", "AnimBlade")
    tagAnim(addPart(L.micro, "ShardSpire", Vector3.new(0.035, 0.32, 0.12), CFrame.new(0, 0.78, -0.04) * CFrame.Angles(0, 0, math.rad(-10)), "Accent", pal, nil, 0.12), "AnimBlade")
    return { muzzlePos = Vector3.new(0, 0.96, -0.06), charmPos = Vector3.new(0.07, -0.08, 0.08), leftGrip = Vector3.new(-0.08, -0.12, 0.08), rightGrip = Vector3.new(0, -0.10, 0.04) }
end

-- ============================================================================
-- 15 UTILITY WEAPON BLUEPRINTS
-- ============================================================================

function Builders.grenade(L, pal, addPart)
    addPart(L.primary, "FragBody", Vector3.new(0.32, 0.36, 0.32), CFrame.new(0, 0.0, -0.06), "Primary", pal, Enum.PartType.Ball, nil)
    addVerticalCyl(L.joinery, "FuseNeck", 0.10, 0.11, CFrame.new(0, 0.20, -0.06), "Metal", pal, addPart, nil)
    addPart(L.sub, "SafetySpoon", Vector3.new(0.04, 0.26, 0.08), CFrame.new(0.14, 0.12, -0.06) * CFrame.Angles(0, 0, math.rad(-16)), "Secondary", pal, nil, nil)
    addPart(L.micro, "PinRing", Vector3.new(0.025, 0.09, 0.09), CFrame.new(-0.08, 0.22, -0.06), "Accent", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.08, -0.28), charmPos = Vector3.new(0.16, 0.08, -0.06), leftGrip = Vector3.new(-0.18, -0.04, -0.06), rightGrip = Vector3.new(0.06, -0.04, -0.06) }
end

function Builders.smoke_grenade(L, pal, addPart)
    addVerticalCyl(L.primary, "Canister", 0.50, 0.22, CFrame.new(0, 0.02, -0.06), "Primary", pal, addPart, nil)
    addVerticalCyl(L.sub, "SmokeBand", 0.12, 0.235, CFrame.new(0, 0.04, -0.06), "Secondary", pal, addPart, nil)
    addPart(L.joinery, "SpoonLever", Vector3.new(0.04, 0.28, 0.06), CFrame.new(0.12, 0.14, -0.06), "Metal", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.14, -0.24), charmPos = Vector3.new(0.12, 0.10, -0.06), leftGrip = Vector3.new(-0.14, -0.02, -0.06), rightGrip = Vector3.new(0.04, -0.02, -0.06) }
end

function Builders.flashbang(L, pal, addPart)
    addVerticalCyl(L.primary, "HexBody", 0.48, 0.20, CFrame.new(0, 0.02, -0.06), "Primary", pal, addPart, nil)
    addVerticalCyl(L.micro, "StunBand", 0.10, 0.215, CFrame.new(0, 0.04, -0.06), "Secondary", pal, addPart, nil)
    addPart(L.joinery, "TopCap", Vector3.new(0.22, 0.06, 0.22), CFrame.new(0, 0.26, -0.06), "Metal", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.14, -0.24), charmPos = Vector3.new(0.12, 0.08, -0.06), leftGrip = Vector3.new(-0.14, -0.02, -0.06), rightGrip = Vector3.new(0.04, -0.02, -0.06) }
end

function Builders.molotov(L, pal, addPart)
    addVerticalCyl(L.primary, "GlassBottle", 0.44, 0.22, CFrame.new(0, -0.02, -0.06), "Primary", pal, addPart, 0.28)
    addVerticalCyl(L.sub, "BottleNeck", 0.20, 0.095, CFrame.new(0, 0.26, -0.06), "Primary", pal, addPart, 0.25)
    addPart(L.sub, "ClothWick", Vector3.new(0.08, 0.20, 0.08), CFrame.new(0, 0.40, -0.06) * CFrame.Angles(math.rad(14), 0, 0), "Secondary", pal, nil, nil)
    addPart(L.micro, "EmberTip", Vector3.new(0.09, 0.09, 0.09), CFrame.new(0, 0.50, -0.04), "Accent", pal, Enum.PartType.Ball, nil)
    return { muzzlePos = Vector3.new(0, 0.20, -0.24), charmPos = Vector3.new(0.12, 0.02, -0.06), leftGrip = Vector3.new(-0.14, -0.04, -0.06), rightGrip = Vector3.new(0.04, -0.04, -0.06) }
end

function Builders.war_horn(L, pal, addPart)
    addCyl(L.primary, "HornMid", 0.52, 0.22, CFrame.new(0, 0.04, -0.10), "Primary", pal, addPart, nil)
    addCyl(L.joinery, "BellFlare", 0.22, 0.34, CFrame.new(0, 0.06, -0.44), "Accent", pal, addPart, nil)
    addCyl(L.sub, "Mouthpiece", 0.24, 0.11, CFrame.new(0, 0.02, 0.26), "Secondary", pal, addPart, nil)
    addCyl(L.micro, "BrassRing", 0.06, 0.24, CFrame.new(0, 0.04, -0.12), "Brass", pal, addPart, nil)
    return { muzzlePos = Vector3.new(0, 0.06, -0.60), charmPos = Vector3.new(0.13, 0.06, -0.08), leftGrip = Vector3.new(-0.08, 0.02, -0.08), rightGrip = Vector3.new(0.04, 0.02, 0.08) }
end

function Builders.satchel(L, pal, addPart)
    addPart(L.primary, "C4BrickA", Vector3.new(0.32, 0.14, 0.22), CFrame.new(-0.08, 0.0, -0.12), "Primary", pal, nil, nil)
    addPart(L.primary, "C4BrickB", Vector3.new(0.32, 0.14, 0.22), CFrame.new(0.08, 0.02, -0.08), "Secondary", pal, nil, nil)
    addPart(L.joinery, "TimerPad", Vector3.new(0.18, 0.05, 0.14), CFrame.new(0, 0.09, -0.10), "Gunmetal", pal, nil, nil)
    addPart(L.micro, "ArmedLED", Vector3.new(0.05, 0.02, 0.05), CFrame.new(0.04, 0.12, -0.10), "Accent", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.05, -0.30), charmPos = Vector3.new(0.16, 0.04, -0.10), leftGrip = Vector3.new(-0.18, -0.02, -0.10), rightGrip = Vector3.new(0.14, -0.02, -0.08) }
end

function Builders.holodome(L, pal, addPart)
    addVerticalCyl(L.primary, "ProjectorDisc", 0.14, 0.42, CFrame.new(0, 0.0, -0.10), "Primary", pal, addPart, nil)
    addVerticalCyl(L.sub, "OuterRim", 0.08, 0.46, CFrame.new(0, 0.0, -0.10), "Secondary", pal, addPart, nil)
    addPart(L.micro, "HoloLensCore", Vector3.new(0.18, 0.14, 0.18), CFrame.new(0, 0.08, -0.10), "Accent", pal, Enum.PartType.Ball, nil)
    return { muzzlePos = Vector3.new(0, 0.10, -0.34), charmPos = Vector3.new(0.22, 0.02, -0.10), leftGrip = Vector3.new(-0.20, -0.02, -0.10), rightGrip = Vector3.new(0.20, -0.02, -0.10) }
end

function Builders.freeze_ray(L, pal, addPart)
    addPart(L.primary, "CryoGunBody", Vector3.new(0.16, 0.18, 0.78), CFrame.new(0, 0.10, -0.14), "Primary", pal, nil, nil)
    addCyl(L.sub, "FrostTank", 0.42, 0.16, CFrame.new(0, 0.22, -0.12), "Secondary", pal, addPart, 0.15)
    addCyl(L.joinery, "CryoNozzle", 0.28, 0.12, CFrame.new(0, 0.10, -0.66), "Metal", pal, addPart, nil)
    addPart(L.micro, "IceCrystalTip", Vector3.new(0.09, 0.09, 0.14), CFrame.new(0, 0.10, -0.84), "Accent", pal, nil, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.16, 0.18), "Grip", -18, nil)
    return { muzzlePos = Vector3.new(0, 0.10, -0.94), charmPos = Vector3.new(0.10, 0.10, 0.06), leftGrip = Vector3.new(-0.04, -0.16, 0.10), rightGrip = Vector3.new(0, -0.16, 0.18) }
end

function Builders.jump_pad(L, pal, addPart)
    addPart(L.primary, "PadFrame", Vector3.new(0.56, 0.10, 0.56), CFrame.new(0, 0.0, -0.12), "Primary", pal, nil, nil)
    addPart(L.sub, "PadCore", Vector3.new(0.42, 0.06, 0.42), CFrame.new(0, 0.06, -0.12), "Secondary", pal, nil, nil)
    addPart(L.micro, "SpringChevron", Vector3.new(0.28, 0.04, 0.28), CFrame.new(0, 0.10, -0.12), "Accent", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.14, -0.38), charmPos = Vector3.new(0.26, 0.04, -0.12), leftGrip = Vector3.new(-0.26, 0.0, -0.12), rightGrip = Vector3.new(0.26, 0.0, -0.12) }
end

function Builders.subspace_tripmine(L, pal, addPart)
    addPart(L.primary, "MineFrame", Vector3.new(0.44, 0.44, 0.44), CFrame.new(0, 0.04, -0.12), "Primary", pal, nil, nil)
    addPart(L.micro, "SubspaceCore", Vector3.new(0.30, 0.30, 0.47), CFrame.new(0, 0.04, -0.12), "Accent", pal, nil, nil)
    addPart(L.micro, "SubspaceCoreX", Vector3.new(0.47, 0.30, 0.30), CFrame.new(0, 0.04, -0.12), "Accent", pal, nil, nil)
    addPart(L.joinery, "CornerBand", Vector3.new(0.48, 0.07, 0.48), CFrame.new(0, 0.04, -0.12), "Metal", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.04, -0.40), charmPos = Vector3.new(0.24, 0.18, -0.12), leftGrip = Vector3.new(-0.24, 0.0, -0.12), rightGrip = Vector3.new(0.24, 0.0, -0.12) }
end

function Builders.medkit(L, pal, addPart)
    addPart(L.primary, "TraumaCase", Vector3.new(0.48, 0.36, 0.18), CFrame.new(0, 0.04, -0.12), "Primary", pal, nil, nil)
    addPart(L.sub, "CrossV", Vector3.new(0.08, 0.22, 0.205), CFrame.new(0, 0.04, -0.12), "Secondary", pal, nil, nil)
    addPart(L.sub, "CrossH", Vector3.new(0.22, 0.08, 0.205), CFrame.new(0, 0.04, -0.12), "Secondary", pal, nil, nil)
    addPart(L.joinery, "CaseHandle", Vector3.new(0.20, 0.07, 0.08), CFrame.new(0, 0.25, -0.12), "Grip", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.08, -0.28), charmPos = Vector3.new(0.24, 0.16, -0.12), leftGrip = Vector3.new(-0.24, 0.0, -0.12), rightGrip = Vector3.new(0.24, 0.0, -0.12) }
end

function Builders.warpstone(L, pal, addPart)
    addPart(L.primary, "ClawMount", Vector3.new(0.22, 0.18, 0.22), CFrame.new(0, -0.06, -0.10), "Primary", pal, nil, nil)
    addPart(L.micro, "AmethystCrystal", Vector3.new(0.20, 0.32, 0.20), CFrame.new(0, 0.12, -0.10) * CFrame.Angles(0, math.rad(45), 0), "Accent", pal, nil, 0.1)
    return { muzzlePos = Vector3.new(0, 0.18, -0.28), charmPos = Vector3.new(0.14, 0.02, -0.10), leftGrip = Vector3.new(-0.14, -0.04, -0.10), rightGrip = Vector3.new(0.14, -0.04, -0.10) }
end

function Builders.grappler(L, pal, addPart)
    addPart(L.primary, "LauncherBody", Vector3.new(0.16, 0.18, 0.72), CFrame.new(0, 0.10, -0.10), "Primary", pal, nil, nil)
    addCyl(L.sub, "TetherSpool", 0.20, 0.22, CFrame.new(0, 0.08, -0.14), "Secondary", pal, addPart, nil)
    addPart(L.joinery, "HookHead", Vector3.new(0.18, 0.18, 0.26), CFrame.new(0, 0.10, -0.62), "Metal", pal, nil, nil)
    addPart(L.micro, "HookProngTop", Vector3.new(0.04, 0.16, 0.18), CFrame.new(0, 0.20, -0.56) * CFrame.Angles(math.rad(-25), 0, 0), "Accent", pal, nil, nil)
    addPistolGrip(L, pal, addPart, Vector3.new(0, -0.16, 0.18), "Grip", -18, nil)
    return { muzzlePos = Vector3.new(0, 0.10, -0.80), charmPos = Vector3.new(0.11, 0.08, 0.06), leftGrip = Vector3.new(-0.04, -0.16, 0.10), rightGrip = Vector3.new(0, -0.16, 0.18) }
end

function Builders.elixir(L, pal, addPart)
    addVerticalCyl(L.primary, "PotionFlask", 0.34, 0.28, CFrame.new(0, 0.0, -0.10), "Primary", pal, addPart, 0.28)
    addPart(L.micro, "ElixirLiquid", Vector3.new(0.22, 0.22, 0.22), CFrame.new(0, -0.02, -0.10), "Accent", pal, Enum.PartType.Ball, nil)
    addVerticalCyl(L.sub, "BrassCork", 0.12, 0.12, CFrame.new(0, 0.22, -0.10), "Secondary", pal, addPart, nil)
    return { muzzlePos = Vector3.new(0, 0.12, -0.28), charmPos = Vector3.new(0.14, 0.06, -0.10), leftGrip = Vector3.new(-0.14, -0.02, -0.10), rightGrip = Vector3.new(0.10, -0.02, -0.10) }
end

function Builders.rng_dice(L, pal, addPart)
    addPart(L.primary, "DieCube", Vector3.new(0.36, 0.36, 0.36), CFrame.new(0, 0.04, -0.12) * CFrame.Angles(math.rad(12), math.rad(18), 0), "Primary", pal, nil, nil)
    addPart(L.micro, "EdgeTrimA", Vector3.new(0.38, 0.05, 0.38), CFrame.new(0, 0.04, -0.12) * CFrame.Angles(math.rad(12), math.rad(18), 0), "Accent", pal, nil, nil)
    addPart(L.micro, "PipCenter", Vector3.new(0.08, 0.08, 0.385), CFrame.new(0, 0.04, -0.12) * CFrame.Angles(math.rad(12), math.rad(18), 0), "Accent", pal, nil, nil)
    return { muzzlePos = Vector3.new(0, 0.04, -0.34), charmPos = Vector3.new(0.20, 0.18, -0.12), leftGrip = Vector3.new(-0.20, -0.02, -0.12), rightGrip = Vector3.new(0.20, -0.02, -0.12) }
end

WeaponModelSpecs.Builders = table.freeze(Builders) :: { [string]: WeaponBuilderFn }

-- ============================================================================
-- 3D CHARMS (ALL 14 OFFICIAL RIVALS CHARM IDS)
-- ============================================================================

local function makeCharmPart(
    parent: Instance,
    name: string,
    size: Vector3,
    cf: CFrame,
    color: Color3,
    material: Enum.Material,
    shape: Enum.PartType?
): Part
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.CFrame = cf
    p.Color = color
    p.Material = material
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.Massless = true
    p.Anchored = true
    p.CastShadow = false
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    if shape ~= nil then
        p.Shape = shape
    end
    p.Parent = parent
    return p
end

function WeaponModelSpecs.BuildCharm(parent: Instance, anchorCf: CFrame, charmId: string?): ()
    if charmId == nil or charmId == "" or charmId == "none" then
        return
    end
    local def = SkinsWrapsConfig.GetCharm(charmId)
    local accent = if def ~= nil
        then Color3.fromRGB(def.accentRgb[1] or 255, def.accentRgb[2] or 197, def.accentRgb[3] or 0)
        else Color3.fromRGB(255, 197, 0)
    local metalDark = Color3.fromRGB(28, 32, 42)
    local mountCf = anchorCf * CFrame.new(0.02, -0.015, 0)

    makeCharmPart(parent, "CharmMountLoop", Vector3.new(0.024, 0.024, 0.024), anchorCf, Color3.fromRGB(148, 163, 184), Enum.Material.Metal, Enum.PartType.Cylinder)
    makeCharmPart(parent, "AnimCharm", Vector3.new(0.018, 0.05, 0.018), mountCf * CFrame.new(0, -0.025, 0), Color3.fromRGB(190, 202, 218), Enum.Material.Metal)

    local dropCf = mountCf * CFrame.new(0, -0.105, 0)
    if charmId == "glory_coin" or charmId == "target_ring" then
        makeCharmPart(parent, "CoinDisc", Vector3.new(0.024, 0.115, 0.115), dropCf, accent, Enum.Material.Metal, Enum.PartType.Cylinder)
        makeCharmPart(parent, "CoinCore", Vector3.new(0.032, 0.055, 0.055), dropCf, Color3.fromRGB(255, 255, 255), Enum.Material.Neon, Enum.PartType.Cylinder)
    elseif charmId == "golden_key" then
        makeCharmPart(parent, "KeyBow", Vector3.new(0.024, 0.075, 0.075), dropCf * CFrame.new(0, 0.03, 0), accent, Enum.Material.Metal, Enum.PartType.Cylinder)
        makeCharmPart(parent, "KeyBlade", Vector3.new(0.02, 0.09, 0.028), dropCf * CFrame.new(0, -0.03, 0), accent, Enum.Material.Metal)
    elseif charmId == "shady_chicken" then
        makeCharmPart(parent, "ChickenBody", Vector3.new(0.085, 0.09, 0.09), dropCf, Color3.fromRGB(245, 248, 255), Enum.Material.SmoothPlastic)
        makeCharmPart(parent, "ChickenBeak", Vector3.new(0.04, 0.028, 0.05), dropCf * CFrame.new(0, -0.01, -0.055), accent, Enum.Material.SmoothPlastic)
        makeCharmPart(parent, "ChickenComb", Vector3.new(0.03, 0.035, 0.06), dropCf * CFrame.new(0, 0.055, 0), Color3.fromRGB(239, 68, 68), Enum.Material.SmoothPlastic)
    elseif charmId == "diamond_shard" or charmId == "emerald_gem" then
        makeCharmPart(parent, "GemCore", Vector3.new(0.075, 0.125, 0.075), dropCf * CFrame.Angles(math.rad(14), math.rad(45), 0), accent, Enum.Material.Neon)
    elseif charmId == "lucky_dice" then
        makeCharmPart(parent, "MiniDie", Vector3.new(0.085, 0.085, 0.085), dropCf * CFrame.Angles(math.rad(15), math.rad(25), 0), metalDark, Enum.Material.SmoothPlastic)
        makeCharmPart(parent, "MiniDieDot", Vector3.new(0.025, 0.025, 0.092), dropCf * CFrame.Angles(math.rad(15), math.rad(25), 0), accent, Enum.Material.Neon)
    else
        makeCharmPart(parent, "CrestBacking", Vector3.new(0.026, 0.125, 0.095), dropCf, metalDark, Enum.Material.Metal)
        makeCharmPart(parent, "CrestEmblem", Vector3.new(0.034, 0.085, 0.065), dropCf * CFrame.Angles(math.rad(45), 0, 0), accent, Enum.Material.Neon)
    end

    for _, child in parent:GetChildren() do
        if child:IsA("BasePart") and child.Name ~= "CharmMountLoop" and child.Name ~= "AnimCharm" then
            child:SetAttribute("AnimGroup", "AnimCharm")
        end
    end
end

-- ============================================================================
-- FIRST-PERSON ARTICULATED ARMS RIG (ANALYTICAL 2-BONE IK)
-- ============================================================================

local ARM_UPPER_LEN = 1.28
local ARM_FORE_LEN = 1.16

local function solveArmChain(shoulder: Vector3, wrist: Vector3, side: number): (Vector3, CFrame, CFrame, number, number)
    local toWrist = wrist - shoulder
    local rawDist = toWrist.Magnitude
    local dir = if rawDist > 1e-4 then toWrist / rawDist else Vector3.new(0, 0, -1)
    local minReach = math.max(0.15, math.abs(ARM_UPPER_LEN - ARM_FORE_LEN) + 1e-3)
    local maxReach = (ARM_UPPER_LEN + ARM_FORE_LEN) - 1e-3
    local clampedDist = math.clamp(rawDist, minReach, maxReach)
    local effectiveWrist = shoulder + dir * clampedDist

    local cosA = math.clamp(
        (ARM_UPPER_LEN * ARM_UPPER_LEN + clampedDist * clampedDist - ARM_FORE_LEN * ARM_FORE_LEN)
            / (2 * ARM_UPPER_LEN * clampedDist),
        -1,
        1
    )
    local sinA = math.sqrt(math.max(0, 1 - cosA * cosA))
    local pole = Vector3.new(side * 0.72, -0.68, 0.14).Unit
    local perp = pole - dir * pole:Dot(dir)
    if perp.Magnitude < 1e-4 then
        perp = Vector3.new(side, -1, 0).Unit
    else
        perp = perp.Unit
    end

    local elbow = shoulder + dir * (ARM_UPPER_LEN * cosA) + perp * (ARM_UPPER_LEN * sinA)
    local upperMid = (shoulder + elbow) * 0.5
    local foreMid = (elbow + effectiveWrist) * 0.5
    local uDir = elbow - shoulder
    local fDir = effectiveWrist - elbow
    local uUp = if uDir.Magnitude > 1e-4 and math.abs(uDir.Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
    local fUp = if fDir.Magnitude > 1e-4 and math.abs(fDir.Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
    local upperCf = CFrame.lookAt(upperMid, elbow, uUp)
    local foreCf = CFrame.lookAt(foreMid, effectiveWrist, fUp)
    return effectiveWrist, upperCf, foreCf, uDir.Magnitude, fDir.Magnitude
end

local function setArmPartPose(arms: Folder, name: string, rootCf: CFrame, localCf: CFrame, size: Vector3?): ()
    local inst = arms:FindFirstChild(name)
    if inst ~= nil and inst:IsA("BasePart") then
        if size ~= nil then
            inst.Size = size
        end
        inst:SetAttribute("LocalOffset", localCf)
        inst.CFrame = rootCf * localCf
    end
end

function WeaponModelSpecs.PoseFirstPersonArms(
    arms: Folder,
    rootCf: CFrame,
    leftGripLocal: Vector3,
    rightGripLocal: Vector3,
    pitchRad: number?
): ()
    local pitchPullback = math.abs(math.sin(pitchRad or 0)) * 0.22
    local sides = {
        { prefix = "Left", side = -1, shoulder = Vector3.new(-0.88, -0.78, 1.44 + pitchPullback), grip = leftGripLocal },
        { prefix = "Right", side = 1, shoulder = Vector3.new(0.86, -0.78, 1.52 + pitchPullback), grip = rightGripLocal },
    }
    for _, cfg in sides do
        local wristTarget = cfg.grip + Vector3.new(cfg.side * 0.04, -0.02, 0.15)
        local wrist, upperCf, foreCf, upperLen, foreLen = solveArmChain(cfg.shoulder, wristTarget, cfg.side)
        local handLook = cfg.grip
        if (handLook - wrist).Magnitude < 0.02 then
            handLook = wrist + Vector3.new(0, 0, -0.15)
        end
        local handDir = (handLook - wrist).Unit
        local handUp = if math.abs(handDir.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
        local handCf = CFrame.lookAt(cfg.grip, cfg.grip + handDir, handUp)
        local cuffCf = foreCf * CFrame.new(0, 0, -(foreLen * 0.5 - 0.14))
        local guardCf = foreCf * CFrame.new(cfg.side * 0.06, 0.08, -0.04)

        setArmPartPose(arms, `{cfg.prefix}UpperArm`, rootCf, upperCf, Vector3.new(0.26, 0.26, upperLen + 0.08))
        setArmPartPose(arms, `{cfg.prefix}Forearm`, rootCf, foreCf, Vector3.new(0.22, 0.22, foreLen + 0.06))
        setArmPartPose(arms, `{cfg.prefix}Hand`, rootCf, handCf, Vector3.new(0.21, 0.19, 0.27))
        setArmPartPose(arms, `{cfg.prefix}WristCuff`, rootCf, cuffCf, Vector3.new(0.245, 0.245, 0.072))
        setArmPartPose(arms, `{cfg.prefix}ArmGuard`, rootCf, guardCf, Vector3.new(0.12, 0.065, math.max(0.30, foreLen * 0.54)))
    end
end

function WeaponModelSpecs.BuildFirstPersonArms(
    model: Model,
    leftGripLocal: Vector3,
    rightGripLocal: Vector3,
    accentColor: Color3?
): Folder
    local existing = model:FindFirstChild("FirstPersonArms")
    if existing ~= nil then
        existing:Destroy()
    end

    local arms = Instance.new("Folder")
    arms.Name = "FirstPersonArms"
    arms.Parent = model

    local accent = accentColor or Color3.fromRGB(0, 210, 255)
    local sleeveCol = Color3.fromRGB(24, 28, 38)
    local forearmCol = Color3.fromRGB(232, 194, 162)
    local gloveCol = Color3.fromRGB(20, 24, 32)
    local guardCol = Color3.fromRGB(96, 108, 128)

    for _, prefix in { "Left", "Right" } do
        makeCharmPart(arms, `{prefix}UpperArm`, Vector3.new(0.26, 0.26, 1.28), CFrame.new(), sleeveCol, Enum.Material.Fabric)
        makeCharmPart(arms, `{prefix}Forearm`, Vector3.new(0.22, 0.22, 1.26), CFrame.new(), forearmCol, Enum.Material.SmoothPlastic)
        makeCharmPart(arms, `{prefix}Hand`, Vector3.new(0.21, 0.19, 0.27), CFrame.new(), gloveCol, Enum.Material.Fabric)
        local cuff = makeCharmPart(arms, `{prefix}WristCuff`, Vector3.new(0.245, 0.245, 0.072), CFrame.new(), accent, Enum.Material.Neon)
        cuff:SetAttribute("ColorRole", "Accent")
        makeCharmPart(arms, `{prefix}ArmGuard`, Vector3.new(0.12, 0.065, 0.68), CFrame.new(), guardCol, Enum.Material.Metal)
    end

    local root = model.PrimaryPart
    local rootCf = if root ~= nil then root.CFrame else CFrame.new()
    WeaponModelSpecs.PoseFirstPersonArms(arms, rootCf, leftGripLocal, rightGripLocal)
    return arms
end

return table.freeze(WeaponModelSpecs)
