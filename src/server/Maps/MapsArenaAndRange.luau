--!strict

local ArchKit = require("../ArchKit")
local MapKit = require("./MapKit")
local MapRegistry = require("../../ReplicatedStorage/Shared/MapRegistry")

local C = MapKit.COL

local MapsArenaAndRange = {}

local function buildArena(world: Folder, def: MapRegistry.MapDef): ArchKit.ArenaRef
    local folder = Instance.new("Folder")
    folder.Name = `Arena_{def.id}`
    folder.Parent = world
    local L = MapKit.CreateLayers(folder)
    local ref = ArchKit.CreateArenaRef(def.id, folder)

    local ox, oy, oz = def.originOffset.X, def.originOffset.Y, def.originOffset.Z
    local sx, sz, mh = def.sizeX, def.sizeZ, def.maxHeight

    -- Clean white/light-grey RIVALS Arena grid deck
    MapKit.AddArenaGridFloor(L, ox, oy, oz, sx, sz, 20, C.ARENA_WHITE, C.ARENA_GRID, C.ARENA_MID)

    -- Enclosing clean gridded stadium walls + metal trim bands
    local hx, hz = sx * 0.5, sz * 0.5
    local walls = {
        { name = "WallW", size = Vector3.new(4, mh, sz + 4), cf = CFrame.new(ox - hx - 2, oy + mh * 0.5, oz) },
        { name = "WallE", size = Vector3.new(4, mh, sz + 4), cf = CFrame.new(ox + hx + 2, oy + mh * 0.5, oz) },
        { name = "WallN", size = Vector3.new(sx + 8, mh, 4), cf = CFrame.new(ox, oy + mh * 0.5, oz - hz - 2) },
        { name = "WallS", size = Vector3.new(sx + 8, mh, 4), cf = CFrame.new(ox, oy + mh * 0.5, oz + hz + 2) },
    }
    for _, w in walls do
        local p = MapKit.MakePart(L.primary, w.name, w.size, w.cf, C.ARENA_WALL, Enum.Material.Concrete)
        ArchKit.AddTrimBand(p, 0.20, C.SLATE_MID, Enum.Material.Metal, L.joinery)
    end

    -- Symmetrical raised center deck + front/back angled super-jump ramps
    MapKit.MakePart(L.primary, "CenterPlatform", Vector3.new(34, 8, 28), CFrame.new(ox, oy + 4, oz), C.ARENA_WHITE, Enum.Material.SmoothPlastic)
    MapKit.MakePart(L.sub, "CenterCapTrim", Vector3.new(34.4, 0.24, 28.4), CFrame.new(ox, oy + 8.12, oz), C.ARENA_MID, Enum.Material.Metal, nil, false)
    MapKit.AddSlideRamp(L, "CenterRampN", Vector3.new(16, 8.2, 22), CFrame.new(ox, oy + 4.1, oz - 25), C.ARENA_WHITE, C.SLATE_MID, ref.slideRamps)
    MapKit.AddSlideRamp(L, "CenterRampS", Vector3.new(16, 8.2, 22), CFrame.new(ox, oy + 4.1, oz + 25) * CFrame.Angles(0, math.pi, 0), C.ARENA_WHITE, C.SLATE_MID, ref.slideRamps)

    -- Twin flank elevated lanes + core Ramp Super-Jump ramps on both sides
    for _, side in { -1, 1 } do
        local fx = ox + side * 52
        MapKit.MakePart(L.primary, `FlankDeck_{side}`, Vector3.new(24, 12, 48), CFrame.new(fx, oy + 6, oz), C.ARENA_WHITE, Enum.Material.Concrete)
        MapKit.MakePart(L.sub, `FlankCap_{side}`, Vector3.new(24.4, 0.24, 48.4), CFrame.new(fx, oy + 12.12, oz), C.ARENA_MID, Enum.Material.Metal, nil, false)
        MapKit.AddSlideRamp(L, `FlankRampN_{side}`, Vector3.new(20, 12.2, 28), CFrame.new(fx, oy + 6.1, oz - 38), C.ARENA_WHITE, C.SLATE_MID, ref.slideRamps)
        MapKit.AddSlideRamp(L, `FlankRampS_{side}`, Vector3.new(20, 12.2, 28), CFrame.new(fx, oy + 6.1, oz + 38) * CFrame.Angles(0, math.pi, 0), C.ARENA_WHITE, C.SLATE_MID, ref.slideRamps)

        -- Angled mid/spawn cover blocks
        MapKit.AddLayeredBlock(L, `CoverBlockN_{side}`, CFrame.new(ox + side * 24, oy + 4, oz - 48) * CFrame.Angles(0, math.rad(side * 15), 0), Vector3.new(13, 8, 4.4), C.ARENA_WALL, Enum.Material.SmoothPlastic, C.SLATE_MID, C.ARENA_WHITE)
        MapKit.AddLayeredBlock(L, `CoverBlockS_{side}`, CFrame.new(ox + side * 24, oy + 4, oz + 48) * CFrame.Angles(0, math.rad(-side * 15), 0), Vector3.new(13, 8, 4.4), C.ARENA_WALL, Enum.Material.SmoothPlastic, C.SLATE_MID, C.ARENA_WHITE)
    end

    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierA", Vector3.new(sx - 6, 20, 1.2), CFrame.new(ox, oy + 10, oz - 64), C.ALLY_CYAN))
    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierB", Vector3.new(sx - 6, 20, 1.2), CFrame.new(ox, oy + 10, oz + 64), C.ENEMY_RED))
    ref.teamASpawns, ref.teamBSpawns = MapKit.AddTeamSpawns(folder, ox, oy, oz, 76, 12, nil)
    ref.teamCSpawns = MapKit.AddTriTeamSpawns(folder, ox, oy, oz, 28, 36)
    ref.ffaSpawns = {
        ArchKit.CreateSpawn("FFA_Spawn_1", CFrame.new(ox, oy + 3.2, oz - 74) * CFrame.Angles(0, math.pi, 0), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_2", CFrame.new(ox, oy + 3.2, oz + 74), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_3", CFrame.new(ox - 28, oy + 3.2, oz), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_4", CFrame.new(ox + 28, oy + 3.2, oz), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_5", CFrame.new(ox - 52, oy + 15.2, oz), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_6", CFrame.new(ox + 52, oy + 15.2, oz), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_7", CFrame.new(ox - 48, oy + 3.2, oz - 68), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_8", CFrame.new(ox + 48, oy + 3.2, oz + 68), nil, folder),
    }
    return ref
end

local function buildBigArena(world: Folder, def: MapRegistry.MapDef): ArchKit.ArenaRef
    local folder = Instance.new("Folder")
    folder.Name = `Arena_{def.id}`
    folder.Parent = world
    local L = MapKit.CreateLayers(folder)
    local ref = ArchKit.CreateArenaRef(def.id, folder)

    local ox, oy, oz = def.originOffset.X, def.originOffset.Y, def.originOffset.Z
    local sx, sz, mh = def.sizeX, def.sizeZ, def.maxHeight

    MapKit.AddArenaGridFloor(L, ox, oy, oz, sx, sz, 24, C.ARENA_WHITE, C.ARENA_GRID, C.ARENA_MID)

    local hx, hz = sx * 0.5, sz * 0.5
    local walls = {
        { name = "WallW", size = Vector3.new(4, mh, sz + 4), cf = CFrame.new(ox - hx - 2, oy + mh * 0.5, oz) },
        { name = "WallE", size = Vector3.new(4, mh, sz + 4), cf = CFrame.new(ox + hx + 2, oy + mh * 0.5, oz) },
        { name = "WallN", size = Vector3.new(sx + 8, mh, 4), cf = CFrame.new(ox, oy + mh * 0.5, oz - hz - 2) },
        { name = "WallS", size = Vector3.new(sx + 8, mh, 4), cf = CFrame.new(ox, oy + mh * 0.5, oz + hz + 2) },
    }
    for _, w in walls do
        local p = MapKit.MakePart(L.primary, w.name, w.size, w.cf, C.ARENA_WALL, Enum.Material.Concrete)
        ArchKit.AddTrimBand(p, 0.22, C.SLATE_MID, Enum.Material.Metal, L.joinery)
    end

    -- Multi-level central hub + twin bridges
    MapKit.AddLayeredBlock(L, "MidHub", CFrame.new(ox, oy + 6, oz), Vector3.new(44, 12, 40), C.ARENA_WHITE, Enum.Material.Concrete, C.SLATE_MID, C.ARENA_GRID)
    MapKit.AddSlideRamp(L, "MidRampN", Vector3.new(22, 12.2, 30), CFrame.new(ox, oy + 6.1, oz - 35), C.ARENA_WHITE, C.SLATE_MID, ref.slideRamps)
    MapKit.AddSlideRamp(L, "MidRampS", Vector3.new(22, 12.2, 30), CFrame.new(ox, oy + 6.1, oz + 35) * CFrame.Angles(0, math.pi, 0), C.ARENA_WHITE, C.SLATE_MID, ref.slideRamps)

    -- 2-tier outer flank decks & dual slide ramps
    for _, side in { -1, 1 } do
        local fx1 = ox + side * 72
        local fx2 = ox + side * 100
        MapKit.MakePart(L.primary, `FlankTier1_{side}`, Vector3.new(26, 12, 92), CFrame.new(fx1, oy + 6, oz), C.ARENA_WHITE, Enum.Material.Concrete)
        MapKit.MakePart(L.primary, `FlankTier2_{side}`, Vector3.new(24, 22, 54), CFrame.new(fx2, oy + 11, oz), C.ARENA_WALL, Enum.Material.Concrete)
        MapKit.AddSlideRamp(L, `Tier1RampN_{side}`, Vector3.new(22, 12.2, 34), CFrame.new(fx1, oy + 6.1, oz - 63), C.ARENA_WHITE, C.SLATE_MID, ref.slideRamps)
        MapKit.AddSlideRamp(L, `Tier1RampS_{side}`, Vector3.new(22, 12.2, 34), CFrame.new(fx1, oy + 6.1, oz + 63) * CFrame.Angles(0, math.pi, 0), C.ARENA_WHITE, C.SLATE_MID, ref.slideRamps)
        MapKit.AddSlideRamp(L, `Tier2RampN_{side}`, Vector3.new(20, 22.2, 44), CFrame.new(fx2, oy + 11.1, oz - 49), C.ARENA_WHITE, C.SLATE_MID, ref.slideRamps)
        MapKit.AddSlideRamp(L, `Tier2RampS_{side}`, Vector3.new(20, 22.2, 44), CFrame.new(fx2, oy + 11.1, oz + 49) * CFrame.Angles(0, math.pi, 0), C.ARENA_WHITE, C.SLATE_MID, ref.slideRamps)

        for _, zSign in { -1, 1 } do
            MapKit.AddLayeredBlock(L, `CoverPillar_{side}_{zSign}`, CFrame.new(ox + side * 34, oy + 5.5, oz + zSign * 74), Vector3.new(16, 11, 6), C.ARENA_WALL, Enum.Material.SmoothPlastic, C.SLATE_MID, C.ARENA_WHITE)
        end
    end

    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierA", Vector3.new(sx - 10, 24, 1.2), CFrame.new(ox, oy + 12, oz - 104), C.ALLY_CYAN))
    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierB", Vector3.new(sx - 10, 24, 1.2), CFrame.new(ox, oy + 12, oz + 104), C.ENEMY_RED))
    ref.teamASpawns, ref.teamBSpawns = MapKit.AddTeamSpawns(folder, ox, oy, oz, 120, 18, nil)
    ref.teamCSpawns = MapKit.AddTriTeamSpawns(folder, ox, oy, oz, 46, 56)
    ref.ffaSpawns = MapKit.AddFfaSpawns(folder, ox, oy, oz, 46, 120, nil)
    return ref
end

local function buildShootingRange(world: Folder, def: MapRegistry.MapDef): ArchKit.ArenaRef
    local folder = Instance.new("Folder")
    folder.Name = `Arena_{def.id}`
    folder.Parent = world
    local L = MapKit.CreateLayers(folder)
    local ref = ArchKit.CreateArenaRef(def.id, folder)

    local ox, oy, oz = def.originOffset.X, def.originOffset.Y, def.originOffset.Z
    local sx, sz, mh = def.sizeX, def.sizeZ, def.maxHeight

    MapKit.AddArenaGridFloor(L, ox, oy, oz, sx, sz, 24, C.ARENA_WHITE, C.ARENA_GRID, C.ARENA_MID)

    local hx, hz = sx * 0.5, sz * 0.5
    local walls = {
        { name = "WallW", size = Vector3.new(4, mh, sz + 4), cf = CFrame.new(ox - hx - 2, oy + mh * 0.5, oz) },
        { name = "WallE", size = Vector3.new(4, mh, sz + 4), cf = CFrame.new(ox + hx + 2, oy + mh * 0.5, oz) },
        { name = "WallN", size = Vector3.new(sx + 8, mh, 4), cf = CFrame.new(ox, oy + mh * 0.5, oz - hz - 2) },
        { name = "WallS", size = Vector3.new(sx + 8, mh, 4), cf = CFrame.new(ox, oy + mh * 0.5, oz + hz + 2) },
    }
    for _, w in walls do
        local p = MapKit.MakePart(L.primary, w.name, w.size, w.cf, C.ARENA_WALL, Enum.Material.Concrete)
        ArchKit.AddTrimBand(p, 0.22, C.SLATE_MID, Enum.Material.Metal, L.joinery)
    end

    -- Large white architectural cover pillars + raised flanking decks
    local pillarCoords = {
        { -44, -44 },
        { 44, -44 },
        { -44, 44 },
        { 44, 44 },
        { 0, 0 },
        { -88, 0 },
        { 88, 0 },
    }
    for i, pc in pillarCoords do
        MapKit.AddLayeredBlock(L, `RangePillar_{i}`, CFrame.new(ox + pc[1], oy + 14, oz + pc[2]), Vector3.new(18, 28, 18), C.ARENA_WHITE, Enum.Material.Concrete, C.SLATE_MID, C.ARENA_GRID)
    end

    for _, zSign in { -1, 1 } do
        local deckZ = oz + zSign * 96
        MapKit.MakePart(L.primary, `ElevatedDeck_{zSign}`, Vector3.new(160, 12, 34), CFrame.new(ox, oy + 6, deckZ), C.ARENA_WHITE, Enum.Material.Concrete)
        MapKit.AddSlideRamp(L, `DeckRampL_{zSign}`, Vector3.new(20, 12.2, 28), CFrame.new(ox - 54, oy + 6.1, deckZ - zSign * 31) * CFrame.Angles(0, if zSign < 0 then math.pi else 0, 0), C.ARENA_WHITE, C.SLATE_MID, ref.slideRamps)
        MapKit.AddSlideRamp(L, `DeckRampR_{zSign}`, Vector3.new(20, 12.2, 28), CFrame.new(ox + 54, oy + 6.1, deckZ - zSign * 31) * CFrame.Angles(0, if zSign < 0 then math.pi else 0, 0), C.ARENA_WHITE, C.SLATE_MID, ref.slideRamps)
    end

    -- Network of overhead rideable black ziplines/ropes (1:1 RIVALS Shooting Range feature)
    MapKit.AddZipline(L, "RangeZipline_MainNS", Vector3.new(ox - 44, oy + 32, oz - 44), Vector3.new(ox - 44, oy + 32, oz + 44), ref.ziplines)
    MapKit.AddZipline(L, "RangeZipline_MainNS_E", Vector3.new(ox + 44, oy + 32, oz - 44), Vector3.new(ox + 44, oy + 32, oz + 44), ref.ziplines)
    MapKit.AddZipline(L, "RangeZipline_CrossW", Vector3.new(ox - 88, oy + 32, oz), Vector3.new(ox, oy + 32, oz), ref.ziplines)
    MapKit.AddZipline(L, "RangeZipline_CrossE", Vector3.new(ox, oy + 32, oz), Vector3.new(ox + 88, oy + 32, oz), ref.ziplines)

    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierA", Vector3.new(sx - 12, 24, 1.2), CFrame.new(ox, oy + 12, oz - 108), C.ALLY_CYAN))
    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierB", Vector3.new(sx - 12, 24, 1.2), CFrame.new(ox, oy + 12, oz + 108), C.ENEMY_RED))
    ref.teamASpawns, ref.teamBSpawns = MapKit.AddTeamSpawns(folder, ox, oy, oz, 122, 18, nil)
    ref.teamCSpawns = MapKit.AddTriTeamSpawns(folder, ox, oy, oz, 64, 72)
    ref.ffaSpawns = {
        ArchKit.CreateSpawn("FFA_Spawn_1", CFrame.new(ox, oy + 3.2, oz - 122) * CFrame.Angles(0, math.pi, 0), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_2", CFrame.new(ox, oy + 3.2, oz + 122), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_3", CFrame.new(ox - 64, oy + 3.2, oz), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_4", CFrame.new(ox + 64, oy + 3.2, oz), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_5", CFrame.new(ox, oy + 15.2, oz - 96), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_6", CFrame.new(ox, oy + 15.2, oz + 96), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_7", CFrame.new(ox - 64, oy + 3.2, oz - 64), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_8", CFrame.new(ox + 64, oy + 3.2, oz + 64), nil, folder),
    }
    return ref
end

function MapsArenaAndRange.Build(world: Folder, def: MapRegistry.MapDef): ArchKit.ArenaRef?
    if def.id == "arena" then
        return buildArena(world, def)
    elseif def.id == "big_arena" then
        return buildBigArena(world, def)
    elseif def.id == "shooting_range" then
        return buildShootingRange(world, def)
    end
    return nil
end

return table.freeze(MapsArenaAndRange)
