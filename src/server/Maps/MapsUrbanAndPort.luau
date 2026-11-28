--!strict

local ArchKit = require("../ArchKit")
local MapKit = require("./MapKit")
local MapRegistry = require("../../ReplicatedStorage/Shared/MapRegistry")

local C = MapKit.COL

local MapsUrbanAndPort = {}

local function buildBridge(world: Folder, def: MapRegistry.MapDef): ArchKit.ArenaRef
    local folder = Instance.new("Folder")
    folder.Name = `Arena_{def.id}`
    folder.Parent = world
    local L = MapKit.CreateLayers(folder)
    local ref = ArchKit.CreateArenaRef(def.id, folder)

    local ox, oy, oz = def.originOffset.X, def.originOffset.Y, def.originOffset.Z
    local sx, sz = def.sizeX, def.sizeZ

    -- Hangang highway asphalt deck + raised sidewalks + dashed lane stripes
    MapKit.MakePart(L.primary, "BridgeRoadDeck", Vector3.new(sx - 16, 4, sz), CFrame.new(ox, oy - 2, oz), C.ASPHALT, Enum.Material.Asphalt)
    for _, side in { -1, 1 } do
        MapKit.MakePart(L.sub, `Sidewalk_{side}`, Vector3.new(8, 5, sz), CFrame.new(ox + side * (sx * 0.5 - 4), oy - 1.5, oz), C.CONCRETE, Enum.Material.Concrete)
        MapKit.MakePart(L.primary, `GuardRail_{side}`, Vector3.new(2.2, 6, sz), CFrame.new(ox + side * (sx * 0.5 - 1.1), oy + 3.5, oz), C.CONCRETE_DARK, Enum.Material.Concrete)
    end
    for gz = -104, 104, 18 do
        MapKit.MakePart(L.micro, `LaneDash_{gz}`, Vector3.new(1.0, 0.08, 9), CFrame.new(ox, oy + 0.03, oz + gz), C.WHITE, Enum.Material.SmoothPlastic, nil, false)
    end

    -- Central climbable Yellow Korean Bus displaying "안녕하세요"
    local bus = MapKit.AddLayeredBlock(L, "CentralKoreanBus", CFrame.new(ox, oy + 5.2, oz), Vector3.new(10.5, 10.4, 28), C.BUS_YELLOW, Enum.Material.Metal, C.SLATE_DARK, C.WHITE)
    ArchKit.AddSurfaceText(bus, Enum.NormalId.Left, "안녕하세요", C.SLATE_DARK, C.BUS_YELLOW, 0.05)
    ArchKit.AddSurfaceText(bus, Enum.NormalId.Right, "안녕하세요", C.SLATE_DARK, C.BUS_YELLOW, 0.05)
    -- Bumper steps & ladder on bus so players can climb cleanly onto roof
    MapKit.MakePart(L.sub, "BusBumperStepN", Vector3.new(9.6, 2.2, 2.6), CFrame.new(ox, oy + 1.1, oz - 15.2), C.SLATE_DARK, Enum.Material.Metal)
    MapKit.MakePart(L.sub, "BusBumperStepS", Vector3.new(9.6, 2.2, 2.6), CFrame.new(ox, oy + 1.1, oz + 15.2), C.SLATE_DARK, Enum.Material.Metal)
    MapKit.AddLadder(L, "BusSideLadder", Vector3.new(ox + 6.2, oy, oz), 10.4, math.pi * 0.5)

    -- Suspension bridge pylons + overhead team gantries (Sensei Yellow vs Purple Enemy)
    for _, pz in { -72, 72 } do
        local col = if pz < 0 then C.SENSEI_YELLOW else C.NOSNIY_PURPLE
        local label = if pz < 0 then "SENSEI & CO · TRAINING GROUNDS · ALLY SIDE" else "ENEMY · TRAINING GROUNDS · ENEMY SIDE"
        for _, px in { -44, 44 } do
            MapKit.AddLayeredBlock(L, `BridgeTower_{px}_{pz}`, CFrame.new(ox + px, oy + 26, oz + pz), Vector3.new(7, 52, 7), C.STEEL, Enum.Material.Metal, C.SLATE_DARK, col)
        end
        local gantry = MapKit.MakePart(L.sub, `TeamGantry_{pz}`, Vector3.new(94, 4.5, 4.5), CFrame.new(ox, oy + 34, oz + pz), C.SLATE_DARK, Enum.Material.Metal)
        ArchKit.AddSurfaceText(gantry, if pz < 0 then Enum.NormalId.Back else Enum.NormalId.Front, label, col, C.SLATE_DARK, 0.05)
    end

    -- Roadside Jersey barriers & concrete pillar spawns
    for _, side in { -1, 1 } do
        for _, bz in { -88, -42, 42, 88 } do
            MapKit.AddLayeredBlock(L, `JerseyBarrier_{side}_{bz}`, CFrame.new(ox + side * 22, oy + 2.4, oz + bz), Vector3.new(12, 4.8, 3.2), C.CONCRETE, Enum.Material.Concrete, C.CONCRETE_DARK, C.STEEL)
        end
    end

    -- OOB gates behind ends + OOB sky ceiling punishing high stalling + 1 hidden Jump Shard on flank
    MapKit.AddOobZone(L, "OobSkyCeiling", Vector3.new(sx, 8, sz), CFrame.new(ox, oy + 64, oz), "RETURN TO BRIDGE!", ref.oobZones)
    MapKit.AddOobZone(L, "OobGateN", Vector3.new(sx, 36, 10), CFrame.new(ox, oy + 18, oz - sz * 0.5 + 5), "OUT OF BOUNDS", ref.oobZones)
    MapKit.AddOobZone(L, "OobGateS", Vector3.new(sx, 36, 10), CFrame.new(ox, oy + 18, oz + sz * 0.5 - 5), "OUT OF BOUNDS", ref.oobZones)
    MapKit.AddJumpShard(L, "BridgeFlankJumpShard", Vector3.new(ox + 48, oy + 6.5, oz - 102), ref.jumpShards)

    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierA", Vector3.new(sx - 12, 24, 1.2), CFrame.new(ox, oy + 12, oz - 82), C.SENSEI_YELLOW))
    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierB", Vector3.new(sx - 12, 24, 1.2), CFrame.new(ox, oy + 12, oz + 82), C.NOSNIY_PURPLE))
    ref.teamASpawns, ref.teamBSpawns = MapKit.AddTeamSpawns(folder, ox, oy, oz, 102, 10, nil)
    ref.ffaSpawns = MapKit.AddFfaSpawns(folder, ox, oy, oz, 32, 92, nil)
    return ref
end

local function buildDocksCore(world: Folder, def: MapRegistry.MapDef, isBig: boolean): ArchKit.ArenaRef
    local folder = Instance.new("Folder")
    folder.Name = `Arena_{def.id}`
    folder.Parent = world
    local L = MapKit.CreateLayers(folder)
    local ref = ArchKit.CreateArenaRef(def.id, folder)

    local ox, oy, oz = def.originOffset.X, def.originOffset.Y, def.originOffset.Z
    local sx, sz = def.sizeX, def.sizeZ
    local pierX = sx - 32
    local pierZ = sz - 32

    -- Concrete maritime pier surrounded by instant-death water (top at oy - 5)
    MapKit.MakePart(L.primary, "MaritimePier", Vector3.new(pierX, 6, pierZ), CFrame.new(ox, oy - 3, oz), C.CONCRETE, Enum.Material.Concrete)
    ArchKit.AddTrimBand(MapKit.MakePart(L.sub, "PierCoping", Vector3.new(pierX + 0.5, 0.4, pierZ + 0.5), CFrame.new(ox, oy - 0.2, oz), C.CONCRETE_DARK, Enum.Material.Concrete), 0.16, C.SLATE_MID, Enum.Material.Metal, L.joinery)
    MapKit.AddHazardWater(L, "SurroundingHarborWater", Vector3.new(sx + 24, 4, sz + 24), CFrame.new(ox, oy - 7, oz), ref.hazardWater)

    -- Climbable 2-story warehouses (4 on Docks, 6 on Big Docks) w/ interiors, rooftop ladders & breakable windows
    local whZOffsets: { number } = if isBig then { -78, 0, 78 } else { -56, 56 }
    local whWidth = if isBig then 34 else 28
    local whDepth = if isBig then 36 else 32
    for idxZ, wz in whZOffsets do
        for _, sideX in { -1, 1 } do
            local wx = ox + sideX * (pierX * 0.5 - whWidth * 0.5 - 6)
            local whCol = if wz < 0 then C.SLATE_MID else C.CONCRETE_DARK
            local trimCol = if wz < 0 then C.ALLY_CYAN else C.ENEMY_RED
            MapKit.AddTwoStoryBuilding(L, `Warehouse_{idxZ}_{sideX}`, Vector3.new(wx, oy, oz + wz), whWidth, whDepth, whCol, C.SLATE_DARK, trimCol, if sideX < 0 then -math.pi * 0.5 else math.pi * 0.5, ref.breakableWindows)
        end
    end

    -- Center yard: shipping crates, wooden pallets & Explosive Barrels (50 HP -> 75 AoE)
    local crateRows: { number } = if isBig then { -40, 0, 40 } else { -20, 20 }
    for idx, cz in crateRows do
        MapKit.AddLayeredBlock(L, `ContainerL_{idx}`, CFrame.new(ox - 18, oy + 4.5, oz + cz), Vector3.new(10, 9, 22), C.RUST_RED, Enum.Material.Metal, C.SLATE_DARK, C.STEEL)
        MapKit.AddLayeredBlock(L, `ContainerR_{idx}`, CFrame.new(ox + 18, oy + 4.5, oz + cz), Vector3.new(10, 9, 22), C.ALLY_CYAN, Enum.Material.Metal, C.SLATE_DARK, C.STEEL)
        MapKit.MakePart(L.sub, `WoodenPallet_{idx}`, Vector3.new(8, 0.8, 8), CFrame.new(ox, oy + 0.4, oz + cz), C.WOOD_WARM, Enum.Material.Wood)
        MapKit.AddExplosiveBarrel(L, `DockBarrelL_{idx}`, Vector3.new(ox - 8, oy, oz + cz), ref.explosiveBarrels, ref.canisters)
        MapKit.AddExplosiveBarrel(L, `DockBarrelR_{idx}`, Vector3.new(ox + 8, oy, oz + cz), ref.explosiveBarrels, ref.canisters)
    end

    -- OOB shipping terminal w/ red crane + distant non-playable ship + 1 Jump Shard
    local oobX = ox + pierX * 0.5 + 10
    MapKit.MakePart(L.sub, "OobTerminalCraneBase", Vector3.new(8, 42, 8), CFrame.new(oobX, oy + 19, oz - 24), C.RUST_RED, Enum.Material.Metal)
    MapKit.MakePart(L.joinery, "OobTerminalCraneBoom", Vector3.new(32, 3, 4), CFrame.new(oobX - 8, oy + 40, oz - 24), C.RUST_RED, Enum.Material.Metal, nil, false)
    MapKit.AddOobZone(L, "OobShipWarning", Vector3.new(18, 28, pierZ), CFrame.new(oobX + 4, oy + 12, oz), "WARNING: RETURN TO DOCKS", ref.oobZones)
    MapKit.AddJumpShard(L, "DocksOobJumpShard", Vector3.new(oobX, oy + 43, oz - 24), ref.jumpShards)

    local spawnZ = if isBig then 112 else 78
    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierA", Vector3.new(pierX - 8, 24, 1.2), CFrame.new(ox, oy + 12, oz - spawnZ + 12), C.ALLY_CYAN))
    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierB", Vector3.new(pierX - 8, 24, 1.2), CFrame.new(ox, oy + 12, oz + spawnZ - 12), C.ENEMY_RED))
    ref.teamASpawns, ref.teamBSpawns = MapKit.AddTeamSpawns(folder, ox, oy, oz, spawnZ, 12, nil)
    local triRx = if isBig then 36 else 44
    ref.teamCSpawns = MapKit.AddTriTeamSpawns(folder, ox, oy, oz, triRx, pierZ * 0.30)
    ref.ffaSpawns = MapKit.AddFfaSpawns(folder, ox, oy, oz, triRx, spawnZ - 4, nil)
    return ref
end

local function buildStation(world: Folder, def: MapRegistry.MapDef): ArchKit.ArenaRef
    local folder = Instance.new("Folder")
    folder.Name = `Arena_{def.id}`
    folder.Parent = world
    local L = MapKit.CreateLayers(folder)
    local ref = ArchKit.CreateArenaRef(def.id, folder)

    local ox, oy, oz = def.originOffset.X, def.originOffset.Y, def.originOffset.Z
    local sx, sz, mh = def.sizeX, def.sizeZ, def.maxHeight

    -- Western dusty sandstone ground + twin iron railway tracks
    MapKit.MakePart(L.primary, "StationDesertGround", Vector3.new(sx, 4, sz), CFrame.new(ox, oy - 2, oz), C.CLASSIC_SAND, Enum.Material.Sand)
    for _, tx in { -22, 22 } do
        MapKit.MakePart(L.sub, `RailBed_{tx}`, Vector3.new(12, 0.35, sz - 12), CFrame.new(ox + tx, oy + 0.175, oz), C.SLATE_DARK, Enum.Material.Cobblestone)
        MapKit.MakePart(L.joinery, `SteelRailL_{tx}`, Vector3.new(0.45, 0.25, sz - 14), CFrame.new(ox + tx - 3.6, oy + 0.45, oz), C.STEEL, Enum.Material.Metal)
        MapKit.MakePart(L.joinery, `SteelRailR_{tx}`, Vector3.new(0.45, 0.25, sz - 14), CFrame.new(ox + tx + 3.6, oy + 0.45, oz), C.STEEL, Enum.Material.Metal)
    end

    -- Perimeter frontier canyon walls
    local hx, hz = sx * 0.5, sz * 0.5
    MapKit.MakePart(L.primary, "WallW", Vector3.new(4, mh, sz + 4), CFrame.new(ox - hx - 2, oy + mh * 0.5, oz), C.BRICK_TAN, Enum.Material.Sandstone)
    MapKit.MakePart(L.primary, "WallE", Vector3.new(4, mh, sz + 4), CFrame.new(ox + hx + 2, oy + mh * 0.5, oz), C.BRICK_TAN, Enum.Material.Sandstone)
    MapKit.MakePart(L.primary, "WallN", Vector3.new(sx + 8, mh, 4), CFrame.new(ox, oy + mh * 0.5, oz - hz - 2), C.BRICK_TAN, Enum.Material.Sandstone)
    MapKit.MakePart(L.primary, "WallS", Vector3.new(sx + 8, mh, 4), CFrame.new(ox, oy + mh * 0.5, oz + hz + 2), C.BRICK_TAN, Enum.Material.Sandstone)

    -- Tall Western Station Building near Spawn A + shorter Depot opposite (both w/ interiors & breakable windows)
    MapKit.AddTwoStoryBuilding(L, "TallWesternDepot", Vector3.new(ox - 54, oy, oz - 54), 34, 34, C.WOOD_WARM, C.WOOD_DARK, C.GOLD, math.pi * 0.5, ref.breakableWindows)
    MapKit.AddTwoStoryBuilding(L, "ShortWesternDepot", Vector3.new(ox + 54, oy, oz + 54), 28, 28, C.BRICK_TAN, C.WOOD_DARK, C.RUST_RED, -math.pi * 0.5, ref.breakableWindows)

    -- 2 stationary trains flanking Spawn B
    for idx, tx in { -22, 22 } do
        MapKit.AddLayeredBlock(L, `TrainLocomotive_{idx}`, CFrame.new(ox + tx, oy + 6.5, oz + 24), Vector3.new(11, 12, 46), C.RUST_RED, Enum.Material.Metal, C.SLATE_DARK, C.GOLD)
        MapKit.AddLayeredBlock(L, `TrainCar_{idx}`, CFrame.new(ox + tx, oy + 5.8, oz - 34), Vector3.new(10.5, 10.6, 42), C.WOOD_DARK, Enum.Material.Wood, C.SLATE_DARK, C.STEEL)
    end

    -- Decorative non-explosive barrels
    for i, bx in { -42, 42, -8, 8 } do
        ArchKit.CreateCylinder({
            name = `WoodBarrel_{i}`,
            length = 3.8,
            diameter = 2.4,
            cframe = CFrame.new(ox + bx, oy + 1.9, oz + (if i % 2 == 0 then -8 else 8)) * CFrame.Angles(0, 0, math.rad(90)),
            color = C.WOOD_WARM,
            material = Enum.Material.Wood,
            canCollide = true,
            parent = L.sub,
        })
    end

    -- Network of overhead rideable black electrical wires + OOB Jump Shard
    MapKit.AddZipline(L, "StationWire_Main", Vector3.new(ox - 54, oy + 24, oz - 54), Vector3.new(ox + 54, oy + 24, oz + 54), ref.ziplines)
    MapKit.AddZipline(L, "StationWire_West", Vector3.new(ox - 54, oy + 24, oz - 54), Vector3.new(ox - 22, oy + 18, oz + 24), ref.ziplines)
    MapKit.AddZipline(L, "StationWire_East", Vector3.new(ox + 22, oy + 18, oz - 34), Vector3.new(ox + 54, oy + 24, oz + 54), ref.ziplines)
    MapKit.AddJumpShard(L, "StationOobJumpShard", Vector3.new(ox + hx - 8, oy + 8, oz - hz + 8), ref.jumpShards)

    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierA", Vector3.new(sx - 10, 24, 1.2), CFrame.new(ox, oy + 12, oz - 68), C.ALLY_CYAN))
    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierB", Vector3.new(sx - 10, 24, 1.2), CFrame.new(ox, oy + 12, oz + 68), C.ENEMY_RED))
    ref.teamASpawns, ref.teamBSpawns = MapKit.AddTeamSpawns(folder, ox, oy, oz, 84, 10, nil)
    ref.teamCSpawns = MapKit.AddTriTeamSpawns(folder, ox, oy, oz, 62, 18)
    ref.ffaSpawns = {
        ArchKit.CreateSpawn("FFA_Spawn_1", CFrame.new(ox, oy + 3.2, oz - 84) * CFrame.Angles(0, math.pi, 0), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_2", CFrame.new(ox, oy + 3.2, oz + 84), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_3", CFrame.new(ox - 64, oy + 3.2, oz), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_4", CFrame.new(ox + 64, oy + 3.2, oz), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_5", CFrame.new(ox + 54, oy + 3.2, oz - 54), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_6", CFrame.new(ox - 54, oy + 3.2, oz + 54), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_7", CFrame.new(ox, oy + 3.2, oz - 24), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_8", CFrame.new(ox, oy + 3.2, oz + 24), nil, folder),
    }
    return ref
end

local function buildConstruction(world: Folder, def: MapRegistry.MapDef): ArchKit.ArenaRef
    local folder = Instance.new("Folder")
    folder.Name = `Arena_{def.id}`
    folder.Parent = world
    local L = MapKit.CreateLayers(folder)
    local ref = ArchKit.CreateArenaRef(def.id, folder)

    local ox, oy, oz = def.originOffset.X, def.originOffset.Y, def.originOffset.Z
    local sx, sz = def.sizeX, def.sizeZ

    -- Lethal void pit below suspended wooden planks & steel beams
    MapKit.AddHazardWater(L, "ConstructionVoidPit", Vector3.new(sx + 16, 4, sz + 16), CFrame.new(ox, oy - 24, oz), ref.hazardWater)

    -- 2nd-floor L-shaped diagonal spawn rooms (symmetric ledges on both sides)
    for _, side in { -1, 1 } do
        local sxCorner = ox + side * 46
        local szCorner = oz + side * 62
        MapKit.MakePart(L.primary, `LSpawnSlabA_{side}`, Vector3.new(54, 3, 28), CFrame.new(sxCorner, oy + 12, szCorner), C.CONCRETE, Enum.Material.Concrete)
        MapKit.MakePart(L.primary, `LSpawnSlabB_{side}`, Vector3.new(28, 3, 46), CFrame.new(ox + side * 59, oy + 12, oz + side * 38), C.CONCRETE, Enum.Material.Concrete)
        MapKit.MakePart(L.sub, `SpawnLedgeWall_{side}`, Vector3.new(54, 10, 2), CFrame.new(sxCorner, oy + 18.5, szCorner + side * 14), C.SLATE_MID, Enum.Material.Concrete)
    end

    -- Ground steel grid walkways + wooden planks with fall-through gaps over void pit
    MapKit.MakePart(L.primary, "CenterSteelPad", Vector3.new(36, 3, 36), CFrame.new(ox, oy - 1.5, oz), C.SLATE_MID, Enum.Material.DiamondPlate)
    for _, px in { -36, 0, 36 } do
        MapKit.MakePart(L.primary, `SteelBeamNS_{px}`, Vector3.new(8, 2.5, 148), CFrame.new(ox + px, oy - 1.25, oz), C.STEEL, Enum.Material.Metal)
    end
    for _, pz in { -44, -18, 18, 44 } do
        MapKit.MakePart(L.sub, `WoodPlankW_{pz}`, Vector3.new(26, 0.8, 5.5), CFrame.new(ox - 18, oy + 0.4, oz + pz), C.WOOD_WARM, Enum.Material.Wood)
        MapKit.MakePart(L.sub, `WoodPlankE_{pz}`, Vector3.new(26, 0.8, 5.5), CFrame.new(ox + 18, oy + 0.4, oz + pz), C.WOOD_WARM, Enum.Material.Wood)
    end
    MapKit.AddSlideRamp(L, "ConstrRampN", Vector3.new(14, 13.5, 28), CFrame.new(ox + 36, oy + 6.75, oz - 34), C.CRANE_YELLOW, C.SLATE_DARK, ref.slideRamps)
    MapKit.AddSlideRamp(L, "ConstrRampS", Vector3.new(14, 13.5, 28), CFrame.new(ox - 36, oy + 6.75, oz + 34) * CFrame.Angles(0, math.pi, 0), C.CRANE_YELLOW, C.SLATE_DARK, ref.slideRamps)

    -- Tall Tower Crane w/ dangling red shipping crate + Jump Shard atop crane
    MapKit.MakePart(L.primary, "TowerCraneMast", Vector3.new(7, 86, 7), CFrame.new(ox, oy + 43, oz - 8), C.CRANE_YELLOW, Enum.Material.Metal)
    MapKit.AddLadder(L, "CraneLadder", Vector3.new(ox, oy, oz - 12.6), 86, math.pi)
    MapKit.MakePart(L.sub, "CraneBoom", Vector3.new(8, 6, 84), CFrame.new(ox, oy + 86, oz + 12), C.CRANE_YELLOW, Enum.Material.Metal)
    MapKit.MakePart(L.joinery, "CrateCable", Vector3.new(0.6, 48, 0.6), CFrame.new(ox, oy + 60, oz + 24), C.SLATE_DARK, Enum.Material.Metal, nil, false)
    MapKit.AddLayeredBlock(L, "DanglingRedCrate", CFrame.new(ox, oy + 32, oz + 24), Vector3.new(12, 10, 22), C.RUST_RED, Enum.Material.Metal, C.SLATE_DARK, C.CRANE_YELLOW)
    MapKit.AddJumpShard(L, "CraneTopJumpShard", Vector3.new(ox, oy + 92, oz + 36), ref.jumpShards)

    -- Explosive Barrels across construction walkways
    for idx, pos in { Vector3.new(ox - 18, oy, oz - 18), Vector3.new(ox + 18, oy, oz + 18), Vector3.new(ox - 36, oy, oz + 8), Vector3.new(ox + 36, oy, oz - 8) } do
        MapKit.AddExplosiveBarrel(L, `ConstrBarrel_{idx}`, pos, ref.explosiveBarrels, ref.canisters)
    end

    -- Overhead Sensei (Yellow) & Nosniy (Purple) blimps
    MapKit.AddLayeredBlock(L, "SenseiBlimp", CFrame.new(ox - 48, oy + 88, oz - 44), Vector3.new(18, 16, 44), C.SENSEI_YELLOW, Enum.Material.SmoothPlastic, C.SLATE_DARK, C.WHITE)
    MapKit.AddLayeredBlock(L, "NosniyBlimp", CFrame.new(ox + 48, oy + 88, oz + 44), Vector3.new(18, 16, 44), C.NOSNIY_PURPLE, Enum.Material.SmoothPlastic, C.SLATE_DARK, C.WHITE)

    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierA", Vector3.new(60, 18, 1.2), CFrame.new(ox - 46, oy + 22, oz - 44), C.ALLY_CYAN))
    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierB", Vector3.new(60, 18, 1.2), CFrame.new(ox + 46, oy + 22, oz + 44), C.ENEMY_RED))
    ref.teamASpawns = {
        ArchKit.CreateSpawn("TeamA_Spawn_1", CFrame.new(ox - 46, oy + 16.5, oz - 62) * CFrame.Angles(0, math.pi, 0), BrickColor.new("Bright blue"), folder),
        ArchKit.CreateSpawn("TeamA_Spawn_2", CFrame.new(ox - 58, oy + 16.5, oz - 58) * CFrame.Angles(0, math.pi, 0), BrickColor.new("Bright blue"), folder),
        ArchKit.CreateSpawn("TeamA_Spawn_3", CFrame.new(ox - 34, oy + 16.5, oz - 58) * CFrame.Angles(0, math.pi, 0), BrickColor.new("Bright blue"), folder),
    }
    ref.teamBSpawns = {
        ArchKit.CreateSpawn("TeamB_Spawn_1", CFrame.new(ox + 46, oy + 16.5, oz + 62), BrickColor.new("Bright red"), folder),
        ArchKit.CreateSpawn("TeamB_Spawn_2", CFrame.new(ox + 58, oy + 16.5, oz + 58), BrickColor.new("Bright red"), folder),
        ArchKit.CreateSpawn("TeamB_Spawn_3", CFrame.new(ox + 34, oy + 16.5, oz + 58), BrickColor.new("Bright red"), folder),
    }
    ref.ffaSpawns = {
        ArchKit.CreateSpawn("FFA_Spawn_1", CFrame.new(ox - 46, oy + 16.5, oz - 62), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_2", CFrame.new(ox + 46, oy + 16.5, oz + 62), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_3", CFrame.new(ox - 36, oy + 3.2, oz), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_4", CFrame.new(ox + 36, oy + 3.2, oz), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_5", CFrame.new(ox, oy + 3.2, oz + 54), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_6", CFrame.new(ox, oy + 3.2, oz - 54), nil, folder),
    }
    return ref
end

function MapsUrbanAndPort.Build(world: Folder, def: MapRegistry.MapDef): ArchKit.ArenaRef?
    if def.id == "bridge" then
        return buildBridge(world, def)
    elseif def.id == "docks" then
        return buildDocksCore(world, def, false)
    elseif def.id == "big_docks" then
        return buildDocksCore(world, def, true)
    elseif def.id == "station" then
        return buildStation(world, def)
    elseif def.id == "construction" then
        return buildConstruction(world, def)
    end
    return nil
end

return table.freeze(MapsUrbanAndPort)
