--!strict

export type DuelPadRef = {
    padId: string,
    queueId: string,
    label: string,
    teamParts: { BasePart },
    centerPos: Vector3,
    statusLabel: TextLabel?,
}

export type RangeBotRef = {
    id: string,
    model: Model,
    humanoid: Humanoid,
    rootPart: BasePart,
    kind: "Red150" | "InfiniteDps",
    spawnCFrame: CFrame,
    dpsLabel: TextLabel?,
    totalDamage: number,
    lastHitTime: number,
}

export type RangeTargetRef = {
    id: string,
    part: BasePart,
    hitCount: number,
}

export type ArenaRef = {
    id: string,
    folder: Folder,
    teamASpawns: { SpawnLocation },
    teamBSpawns: { SpawnLocation },
    teamCSpawns: { SpawnLocation },
    ffaSpawns: { SpawnLocation },
    barriers: { BasePart },
    jumpPads: { BasePart },
    slideRamps: { BasePart },
    explosiveBarrels: { BasePart },
    canisters: { BasePart },
    hazardWater: { BasePart },
    hazardFloor: { BasePart },
    trampolines: { BasePart },
    bounceLavas: { BasePart },
    ziplines: { Model },
    breakableWindows: { BasePart },
    oobZones: { BasePart },
    jumpShards: { BasePart },
}

export type LightingEffectsRef = {
    atmosphere: Atmosphere?,
    bloom: BloomEffect?,
    colorCorrection: ColorCorrectionEffect?,
}

export type ExportedWorldData = {
    lobbySpawn: SpawnLocation?,
    pads: { [string]: DuelPadRef },
    arenas: { [string]: ArenaRef },
    rangeBots: { RangeBotRef },
    rangeTargets: { RangeTargetRef },
    trashCans: { BasePart },
    npcs: { [string]: Model },
    leaderboardGui: SurfaceGui?,
    leaderboardGuis: { [string]: SurfaceGui },
    lightingEffects: LightingEffectsRef,
    trainingZone: Folder?,
    aimTrainerBounds: { min: Vector3, max: Vector3 }?,
    aimTrainerScoreLabel: TextLabel?,
}

export type WorldData = ExportedWorldData

local ArchKit = {}

function ArchKit.CreatePart(props: {
    name: string,
    size: Vector3,
    cframe: CFrame,
    color: Color3,
    material: Enum.Material?,
    transparency: number?,
    canCollide: boolean?,
    castShadow: boolean?,
    shape: Enum.PartType?,
    parent: Instance?,
}): Part
    local p = Instance.new("Part")
    p.Name = props.name
    p.Size = props.size
    p.CFrame = props.cframe
    p.Color = props.color
    p.Material = props.material or Enum.Material.SmoothPlastic
    p.Transparency = props.transparency or 0
    p.CanCollide = if props.canCollide ~= nil then props.canCollide else true
    p.CastShadow = if props.castShadow ~= nil then props.castShadow else true
    p.Shape = props.shape or Enum.PartType.Block
    p.Anchored = true
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    if props.parent ~= nil then
        p.Parent = props.parent
    end
    return p
end

function ArchKit.CreateWedge(props: {
    name: string,
    size: Vector3,
    cframe: CFrame,
    color: Color3,
    material: Enum.Material?,
    canCollide: boolean?,
    parent: Instance?,
}): WedgePart
    local w = Instance.new("WedgePart")
    w.Name = props.name
    w.Size = props.size
    w.CFrame = props.cframe
    w.Color = props.color
    w.Material = props.material or Enum.Material.SmoothPlastic
    w.CanCollide = if props.canCollide ~= nil then props.canCollide else true
    w.Anchored = true
    w.TopSurface = Enum.SurfaceType.Smooth
    w.BottomSurface = Enum.SurfaceType.Smooth
    if props.parent ~= nil then
        w.Parent = props.parent
    end
    return w
end

function ArchKit.CreateCylinder(props: {
    name: string,
    length: number,
    diameter: number,
    cframe: CFrame,
    color: Color3,
    material: Enum.Material?,
    canCollide: boolean?,
    parent: Instance?,
}): Part
    local p = ArchKit.CreatePart({
        name = props.name,
        size = Vector3.new(props.length, props.diameter, props.diameter),
        cframe = props.cframe,
        color = props.color,
        material = props.material,
        canCollide = props.canCollide,
        shape = Enum.PartType.Cylinder,
        parent = props.parent,
    })
    return p
end

function ArchKit.CreateSpawn(
    name: string,
    cframe: CFrame,
    teamColor: BrickColor?,
    parent: Instance?,
    enabled: boolean?
): SpawnLocation
    -- WHY: Only LobbySpawn should accept default Roblox auto-spawns; arena spawns are teleport targets only
    local isActiveSpawn = if enabled ~= nil then enabled else (name == "LobbySpawn")
    local s = Instance.new("SpawnLocation")
    s.Name = name
    s.Size = Vector3.new(6, 1, 6)
    s.CFrame = cframe
    s.Anchored = true
    s.CanCollide = false
    s.CanQuery = false
    s.CanTouch = false
    s.Transparency = 1
    s.Enabled = isActiveSpawn
    s.Neutral = isActiveSpawn
    if teamColor ~= nil then
        s.TeamColor = teamColor
    end
    s.Duration = 0
    if parent ~= nil then
        s.Parent = parent
    end
    return s
end

function ArchKit.AddTrimBand(
    parentPart: BasePart,
    trimThickness: number,
    color: Color3,
    material: Enum.Material?,
    parent: Instance?
): Part
    local inset = math.clamp(trimThickness, 0.05, 0.25)
    local trim = ArchKit.CreatePart({
        name = `{parentPart.Name}_Trim`,
        size = Vector3.new(parentPart.Size.X + inset, inset, parentPart.Size.Z + inset),
        cframe = parentPart.CFrame * CFrame.new(0, parentPart.Size.Y * 0.5 + inset * 0.5, 0),
        color = color,
        material = material or Enum.Material.Metal,
        canCollide = false,
        castShadow = false,
        parent = parent or parentPart.Parent,
    })
    return trim
end

function ArchKit.AddSurfaceText(
    part: BasePart,
    face: Enum.NormalId,
    text: string,
    textColor: Color3?,
    bgColor: Color3?,
    bgTransparency: number?
): (SurfaceGui, TextLabel)
    local gui = Instance.new("SurfaceGui")
    gui.Face = face
    gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    gui.PixelsPerStud = 30
    gui.LightInfluence = 0.2
    gui.Parent = part

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.fromScale(1, 1)
    lbl.BackgroundColor3 = bgColor or Color3.fromRGB(17, 20, 28)
    lbl.BackgroundTransparency = if bgTransparency ~= nil then bgTransparency else 0.15
    lbl.TextColor3 = textColor or Color3.new(1, 1, 1)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextScaled = true
    lbl.Text = text
    lbl.Parent = gui

    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 2
    stroke.Color = Color3.new(0, 0, 0)
    stroke.Parent = lbl

    return gui, lbl
end

function ArchKit.CreateArenaRef(id: string, folder: Folder): ArenaRef
    return {
        id = id,
        folder = folder,
        teamASpawns = {},
        teamBSpawns = {},
        teamCSpawns = {},
        ffaSpawns = {},
        barriers = {},
        jumpPads = {},
        slideRamps = {},
        explosiveBarrels = {},
        canisters = {},
        hazardWater = {},
        hazardFloor = {},
        trampolines = {},
        bounceLavas = {},
        ziplines = {},
        breakableWindows = {},
        oobZones = {},
        jumpShards = {},
    }
end

function ArchKit.TagPart(part: BasePart, attributeName: string, attributeValue: boolean | string | number): ()
    part:SetAttribute(attributeName, attributeValue)
end

return table.freeze(ArchKit)
