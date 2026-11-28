--!strict

local ArchKit = require("../ArchKit")
local MapKit = require("./MapKit")
local MapRegistry = require("../../ReplicatedStorage/Shared/MapRegistry")

local C = MapKit.COL

local MapsHazardAndCqb = {}

local function buildBackrooms(world: Folder, def: MapRegistry.MapDef): ArchKit.ArenaRef
    local folder = Instance.new("Folder")
    folder.Name = `Arena_{def.id}`
    folder.Parent = world
    local L = MapKit.CreateLayers(folder)
    local ref = ArchKit.CreateArenaRef(def.id, folder)

    local ox, oy, oz = def.originOffset.X, def.originOffset.Y, def.originOffset.Z
    local sx, sz = def.sizeX, def.sizeZ
    local ceilH = 22

    -- Level 0 damp patterned carpet floor + acoustic tile ceiling w/ buzzing fluorescent panels
    MapKit.MakePart(L.primary, "BackroomsCarpet", Vector3.new(sx, 4, sz), CFrame.new(ox, oy - 2, oz), C.BACKROOMS_CARPET, Enum.Material.Fabric)
    MapKit.MakePart(L.primary, "AcousticCeiling", Vector3.new(sx + 8, 2, sz + 8), CFrame.new(ox, oy + ceilH + 1, oz), Color3.fromRGB(214, 210, 186), Enum.Material.Concrete)

    for fx = -48, 48, 32 do
        for fz = -54, 54, 36 do
            local panel = MapKit.MakePart(L.micro, `FluorescentPanel_{fx}_{fz}`, Vector3.new(10, 0.25, 5), CFrame.new(ox + fx, oy + ceilH - 0.125, oz + fz), Color3.fromRGB(255, 248, 210), Enum.Material.Neon, nil, false)
            MapKit.AddPointLight(panel, Color3.fromRGB(255, 242, 188), 0.9, 34)
        end
    end

    -- Enclosing Level 0 wallpapered walls + 0.18 stud dark base moldings (zero z-fighting)
    local hx, hz = sx * 0.5, sz * 0.5
    local outerWalls = {
        { name = "WallW", size = Vector3.new(4, ceilH, sz + 4), cf = CFrame.new(ox - hx - 2, oy + ceilH * 0.5, oz) },
        { name = "WallE", size = Vector3.new(4, ceilH, sz + 4), cf = CFrame.new(ox + hx + 2, oy + ceilH * 0.5, oz) },
        { name = "WallN", size = Vector3.new(sx + 8, ceilH, 4), cf = CFrame.new(ox, oy + ceilH * 0.5, oz - hz - 2) },
        { name = "WallS", size = Vector3.new(sx + 8, ceilH, 4), cf = CFrame.new(ox, oy + ceilH * 0.5, oz + hz + 2) },
    }
    for _, ow in outerWalls do
        MapKit.MakePart(L.primary, ow.name, ow.size, ow.cf, C.BACKROOMS_WALL, Enum.Material.SmoothPlastic)
    end

    -- Mirrored CQB partition labyrinth with 0.16 stud base molding trims
    local partitions = {
        { x = 0, z = 0, sx = 24, sz = 4 },
        { x = -28, z = -22, sx = 4, sz = 36 },
        { x = 28, z = -22, sx = 4, sz = 36 },
        { x = -28, z = 22, sx = 4, sz = 36 },
        { x = 28, z = 22, sx = 4, sz = 36 },
        { x = -46, z = 0, sx = 22, sz = 4 },
        { x = 46, z = 0, sx = 22, sz = 4 },
        { x = 0, z = -38, sx = 32, sz = 4 },
        { x = 0, z = 38, sx = 32, sz = 4 },
    }
    for i, pt in partitions do
        local p = MapKit.MakePart(L.primary, `Partition_{i}`, Vector3.new(pt.sx, ceilH, pt.sz), CFrame.new(ox + pt.x, oy + ceilH * 0.5, oz + pt.z), C.BACKROOMS_WALL, Enum.Material.SmoothPlastic)
        MapKit.MakePart(L.sub, `PartitionTrim_{i}`, Vector3.new(pt.sx + 0.32, 0.8, pt.sz + 0.32), CFrame.new(ox + pt.x, oy + 0.4, oz + pt.z), C.BACKROOMS_TRIM, Enum.Material.Wood)
        p:SetAttribute("CqbPartition", true)
    end

    -- Super Golf ball easter egg in NW corner
    MapKit.MakePart(L.micro, "EasterEgg_SuperGolfBall", Vector3.new(1.4, 1.4, 1.4), CFrame.new(ox - hx + 6, oy + 0.7, oz - hz + 6), C.WHITE, Enum.Material.SmoothPlastic, nil, false)

    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierA", Vector3.new(sx - 8, ceilH - 2, 1.2), CFrame.new(ox, oy + ceilH * 0.5, oz - 54), C.ALLY_CYAN))
    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierB", Vector3.new(sx - 8, ceilH - 2, 1.2), CFrame.new(ox, oy + ceilH * 0.5, oz + 54), C.ENEMY_RED))
    ref.teamASpawns, ref.teamBSpawns = MapKit.AddTeamSpawns(folder, ox, oy, oz, 66, 10, nil)
    ref.ffaSpawns = {
        ArchKit.CreateSpawn("FFA_Spawn_1", CFrame.new(ox, oy + 3.2, oz - 64) * CFrame.Angles(0, math.pi, 0), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_2", CFrame.new(ox, oy + 3.2, oz + 64), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_3", CFrame.new(ox - 52, oy + 3.2, oz - 30), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_4", CFrame.new(ox + 52, oy + 3.2, oz - 30), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_5", CFrame.new(ox - 52, oy + 3.2, oz + 30), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_6", CFrame.new(ox + 52, oy + 3.2, oz + 30), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_7", CFrame.new(ox - 16, oy + 3.2, oz - 18), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_8", CFrame.new(ox + 16, oy + 3.2, oz + 18), nil, folder),
    }
    return ref
end

local function buildOnyx(world: Folder, def: MapRegistry.MapDef): ArchKit.ArenaRef
    local folder = Instance.new("Folder")
    folder.Name = `Arena_{def.id}`
    folder.Parent = world
    local L = MapKit.CreateLayers(folder)
    local ref = ArchKit.CreateArenaRef(def.id, folder)

    local ox, oy, oz = def.originOffset.X, def.originOffset.Y, def.originOffset.Z
    local sx, sz, mh = def.sizeX, def.sizeZ, def.maxHeight

    -- Glowing magma pit floor beneath suspended cylindrical obsidian pillars (bounce + 10-70 dmg)
    local lavaFloor = MapKit.AddBounceLava(L, "OnyxMagmaPit", Vector3.new(sx, 4, sz), CFrame.new(ox, oy - 14, oz), ref.bounceLavas)
    MapKit.AddPointLight(lavaFloor, C.LAVA, 1.2, 60)

    -- Dark volcanic cavern walls
    local hx, hz = sx * 0.5, sz * 0.5
    MapKit.MakePart(L.primary, "CavernWallW", Vector3.new(6, mh, sz + 6), CFrame.new(ox - hx - 3, oy + mh * 0.35, oz), C.OBSIDIAN, Enum.Material.Basalt)
    MapKit.MakePart(L.primary, "CavernWallE", Vector3.new(6, mh, sz + 6), CFrame.new(ox + hx + 3, oy + mh * 0.35, oz), C.OBSIDIAN, Enum.Material.Basalt)
    MapKit.MakePart(L.primary, "CavernWallN", Vector3.new(sx + 12, mh, 6), CFrame.new(ox, oy + mh * 0.35, oz - hz - 3), C.OBSIDIAN, Enum.Material.Basalt)
    MapKit.MakePart(L.primary, "CavernWallS", Vector3.new(sx + 12, mh, 6), CFrame.new(ox, oy + mh * 0.35, oz + hz + 3), C.OBSIDIAN, Enum.Material.Basalt)

    -- Helper for cylindrical dark basalt pillars with crisp top stone trim
    local function addPillarDisk(name: string, px: number, pz: number, topY: number, diam: number, height: number)
        ArchKit.CreateCylinder({
            name = name,
            length = height,
            diameter = diam,
            cframe = CFrame.new(ox + px, topY - height * 0.5, oz + pz) * CFrame.Angles(0, 0, math.rad(90)),
            color = C.BASALT,
            material = Enum.Material.Basalt,
            canCollide = true,
            parent = L.primary,
        })
        ArchKit.CreateCylinder({
            name = `{name}_Cap`,
            length = 0.24,
            diameter = diam + 0.3,
            cframe = CFrame.new(ox + px, topY + 0.12, oz + pz) * CFrame.Angles(0, 0, math.rad(90)),
            color = C.OBSIDIAN,
            material = Enum.Material.Slate,
            canCollide = true,
            parent = L.sub,
        })
    end

    -- Twin spawn pillars + mid-arena cylindrical platform array
    addPillarDisk("SpawnPillarA", 0, -72, oy, 36, 26)
    addPillarDisk("SpawnPillarB", 0, 72, oy, 36, 26)
    addPillarDisk("CenterArenaPillar", 0, 0, oy + 4, 34, 30)

    local midPillars = {
        { x = -38, z = -34, y = oy + 2, d = 24 },
        { x = 38, z = -34, y = oy + 2, d = 24 },
        { x = -38, z = 34, y = oy + 2, d = 24 },
        { x = 38, z = 34, y = oy + 2, d = 24 },
        { x = -54, z = 0, y = oy + 8, d = 22 },
        { x = 54, z = 0, y = oy + 8, d = 22 },
        { x = 0, z = -38, y = oy - 1, d = 18 },
        { x = 0, z = 38, y = oy - 1, d = 18 },
    }
    for i, mp in midPillars do
        addPillarDisk(`SteppingPillar_{i}`, mp.x, mp.z, mp.y, mp.d, 28)
    end

    -- ShadowTrojan chicken head easter egg holding Jump Shard out over lava!
    MapKit.MakePart(L.micro, "EasterEgg_ChickenHead", Vector3.new(4, 4, 4), CFrame.new(ox - 66, oy - 6, oz - 66), C.WHITE, Enum.Material.SmoothPlastic, nil, false)
    MapKit.AddJumpShard(L, "OnyxLavaJumpShard", Vector3.new(ox - 66, oy - 2, oz - 66), ref.jumpShards)

    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierA", Vector3.new(42, 22, 1.2), CFrame.new(ox, oy + 11, oz - 54), C.ALLY_CYAN))
    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierB", Vector3.new(42, 22, 1.2), CFrame.new(ox, oy + 11, oz + 54), C.ENEMY_RED))
    ref.teamASpawns, ref.teamBSpawns = MapKit.AddTeamSpawns(folder, ox, oy, oz, 72, 6, nil)
    ref.teamCSpawns = {
        ArchKit.CreateSpawn("TeamC_Spawn_1", CFrame.new(ox - 54, oy + 11.2, oz), BrickColor.new("Bright yellow"), folder),
        ArchKit.CreateSpawn("TeamC_Spawn_2", CFrame.new(ox + 54, oy + 11.2, oz), BrickColor.new("Bright yellow"), folder),
        ArchKit.CreateSpawn("TeamC_Spawn_3", CFrame.new(ox, oy + 7.2, oz), BrickColor.new("Bright yellow"), folder),
    }
    ref.ffaSpawns = {
        ArchKit.CreateSpawn("FFA_Spawn_1", CFrame.new(ox, oy + 3.2, oz - 72) * CFrame.Angles(0, math.pi, 0), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_2", CFrame.new(ox, oy + 3.2, oz + 72), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_3", CFrame.new(ox - 54, oy + 11.2, oz), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_4", CFrame.new(ox + 54, oy + 11.2, oz), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_5", CFrame.new(ox - 38, oy + 5.2, oz - 34), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_6", CFrame.new(ox + 38, oy + 5.2, oz + 34), nil, folder),
    }
    return ref
end

function MapsHazardAndCqb.Build(world: Folder, def: MapRegistry.MapDef): ArchKit.ArenaRef?
    if def.id == "backrooms" then
        return buildBackrooms(world, def)
    elseif def.id == "onyx" then
        return buildOnyx(world, def)
    end
    return nil
end

return table.freeze(MapsHazardAndCqb)
