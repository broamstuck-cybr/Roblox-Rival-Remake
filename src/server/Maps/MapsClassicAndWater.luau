--!strict

local ArchKit = require("../ArchKit")
local MapKit = require("./MapKit")
local MapRegistry = require("../../ReplicatedStorage/Shared/MapRegistry")

local C = MapKit.COL

local MapsClassicAndWater = {}

local function buildCrossroadsCore(world: Folder, def: MapRegistry.MapDef, isBig: boolean): ArchKit.ArenaRef
    local folder = Instance.new("Folder")
    folder.Name = `Arena_{def.id}`
    folder.Parent = world
    local L = MapKit.CreateLayers(folder)
    local ref = ArchKit.CreateArenaRef(def.id, folder)

    local ox, oy, oz = def.originOffset.X, def.originOffset.Y, def.originOffset.Z
    local sx, sz, mh = def.sizeX, def.sizeZ, def.maxHeight
    local scale = if isBig then 1.38 else 1.0

    -- Base Classic 2006 Crossroads grass & stone plaza
    MapKit.MakePart(L.primary, "ClassicGrassBase", Vector3.new(sx, 4, sz), CFrame.new(ox, oy - 2, oz), C.CLASSIC_GREEN, Enum.Material.Grass)
    MapKit.MakePart(L.sub, "CrossAvenueNS", Vector3.new(26 * scale, 0.24, sz - 6), CFrame.new(ox, oy + 0.12, oz), C.CLASSIC_STONE, Enum.Material.Slate)
    MapKit.MakePart(L.sub, "CrossAvenueEW", Vector3.new(sx - 6, 0.28, 26 * scale), CFrame.new(ox, oy + 0.14, oz), C.CLASSIC_STONE, Enum.Material.Slate)

    local hx, hz = sx * 0.5, sz * 0.5
    MapKit.MakePart(L.primary, "WallW", Vector3.new(4, mh * 0.65, sz + 4), CFrame.new(ox - hx - 2, oy + mh * 0.325, oz), C.CLASSIC_STONE, Enum.Material.Concrete)
    MapKit.MakePart(L.primary, "WallE", Vector3.new(4, mh * 0.65, sz + 4), CFrame.new(ox + hx + 2, oy + mh * 0.325, oz), C.CLASSIC_STONE, Enum.Material.Concrete)
    MapKit.MakePart(L.primary, "WallN", Vector3.new(sx + 8, mh * 0.65, 4), CFrame.new(ox, oy + mh * 0.325, oz - hz - 2), C.CLASSIC_STONE, Enum.Material.Concrete)
    MapKit.MakePart(L.primary, "WallS", Vector3.new(sx + 8, mh * 0.65, 4), CFrame.new(ox, oy + mh * 0.325, oz + hz + 2), C.CLASSIC_STONE, Enum.Material.Concrete)

    -- Quadrant 1 (NW): Castle Turret & Battlements + Jump Shard behind castle
    local castleX, castleZ = ox - 52 * scale, oz - 52 * scale
    MapKit.AddLayeredBlock(L, "CastleKeep", CFrame.new(castleX, oy + 10, castleZ), Vector3.new(42 * scale, 20, 42 * scale), C.CLASSIC_STONE, Enum.Material.Cobblestone, C.SLATE_DARK, C.CLASSIC_STONE)
    for _, cx in { -18 * scale, 18 * scale } do
        for _, cz in { -18 * scale, 18 * scale } do
            MapKit.MakePart(L.sub, `CastleBattlement_{cx}_{cz}`, Vector3.new(7, 6, 7), CFrame.new(castleX + cx, oy + 23, castleZ + cz), C.CLASSIC_STONE, Enum.Material.Cobblestone)
        end
    end
    MapKit.AddSlideRamp(L, "CastleRampE", Vector3.new(14, 20.2, 28), CFrame.new(castleX + 26 * scale, oy + 10.1, castleZ) * CFrame.Angles(0, -math.pi * 0.5, 0), C.CLASSIC_STONE, C.STEEL, ref.slideRamps)
    MapKit.AddJumpShard(L, "CrossroadsCastleShard", Vector3.new(castleX - 24 * scale, oy + 6, castleZ - 24 * scale), ref.jumpShards)

    -- Quadrant 2 (NE): Black Rock Mountain + Tunnel Flank
    local blackX, blackZ = ox + 52 * scale, oz - 52 * scale
    MapKit.MakePart(L.primary, "BlackRockPeak", Vector3.new(48 * scale, 28, 48 * scale), CFrame.new(blackX, oy + 14, blackZ), C.CLASSIC_BLACK, Enum.Material.Rock)
    MapKit.MakePart(L.sub, "BlackRockLowerTunnelRoof", Vector3.new(24, 3, 28), CFrame.new(blackX - 22 * scale, oy + 11, blackZ + 12), C.CLASSIC_BLACK, Enum.Material.Rock)
    MapKit.AddJumpPad(L, "BlackRockTrampoline", Vector3.new(blackX - 24 * scale, oy, blackZ + 28 * scale), C.GOLD, ref.jumpPads)

    -- Quadrant 3 (SW): Classic Brown Wooden Bridge & Lookout Tower
    local brownX, brownZ = ox - 52 * scale, oz + 52 * scale
    MapKit.AddLayeredBlock(L, "BrownWatchTower", CFrame.new(brownX, oy + 16, brownZ), Vector3.new(26 * scale, 32, 26 * scale), C.WOOD_WARM, Enum.Material.Wood, C.WOOD_DARK, C.WOOD_WARM)
    MapKit.AddLadder(L, "TowerLadder", Vector3.new(brownX + 14 * scale, oy, brownZ), 32, math.pi * 0.5)
    MapKit.MakePart(L.sub, "BrownWalkBridge", Vector3.new(44 * scale, 1.8, 12), CFrame.new(ox - 24 * scale, oy + 14, brownZ - 14 * scale), C.WOOD_WARM, Enum.Material.Wood)

    -- Quadrant 4 (SE): Classic Green Hill + RIVALS Billboard + Hidden Cow & Super Golf Ball Easter Eggs
    local greenX, greenZ = ox + 52 * scale, oz + 52 * scale
    MapKit.MakePart(L.primary, "GreenHillPlatform", Vector3.new(44 * scale, 14, 44 * scale), CFrame.new(greenX, oy + 7, greenZ), C.CLASSIC_GREEN, Enum.Material.Grass)
    MapKit.AddSlideRamp(L, "GreenHillRamp", Vector3.new(16, 14.2, 26), CFrame.new(greenX - 26 * scale, oy + 7.1, greenZ) * CFrame.Angles(0, -math.pi * 0.5, 0), C.CLASSIC_SAND, C.CLASSIC_GREEN, ref.slideRamps)
    local billboard = MapKit.MakePart(L.sub, "RivalsBillboard", Vector3.new(24, 11, 2.2), CFrame.new(greenX, oy + 22, greenZ + 18 * scale), C.SLATE_DARK, Enum.Material.Metal)
    ArchKit.AddSurfaceText(billboard, Enum.NormalId.Front, "ROBLOX RIVALS · CROSSROADS", C.GOLD, C.SLATE_DARK, 0.05)
    -- Easter Eggs: Hidden Cow + Super Golf Ball
    MapKit.MakePart(L.micro, "EasterEgg_Cow", Vector3.new(2.2, 1.8, 3.6), CFrame.new(greenX + 14 * scale, oy + 14.9, greenZ + 14 * scale), C.WHITE, Enum.Material.SmoothPlastic, nil, false)
    MapKit.MakePart(L.micro, "EasterEgg_SuperGolfBall", Vector3.new(1.4, 1.4, 1.4), CFrame.new(greenX, oy + 14.7, greenZ + 18 * scale), C.WHITE, Enum.Material.SmoothPlastic, nil, false)

    -- Central Crossroads Trampoline + Big Crossroads 3rd Tall Green Hill Overlook + Extra Tunnel
    MapKit.AddTrampoline(L, "CenterTrampoline", Vector3.new(10, 0.9, 10), CFrame.new(ox, oy + 0.45, oz), C.SENSEI_YELLOW, Enum.Material.Neon, nil, false, ref.trampolines)
    if isBig then
        MapKit.MakePart(L.primary, "ThirdGreenHillOverlook", Vector3.new(46, 24, 34), CFrame.new(ox, oy + 12, oz + 96), C.CLASSIC_GREEN, Enum.Material.Grass)
        MapKit.AddSlideRamp(L, "OverlookRamp", Vector3.new(18, 24.2, 34), CFrame.new(ox, oy + 12.1, oz + 64), C.CLASSIC_SAND, C.CLASSIC_GREEN, ref.slideRamps)
        MapKit.AddTrampoline(L, "ExtraTrampolineE", Vector3.new(10, 0.9, 10), CFrame.new(ox + 34, oy + 0.45, oz), C.ALLY_CYAN, Enum.Material.Neon, nil, false, ref.trampolines)
        MapKit.MakePart(L.sub, "ExtraTunnelArch", Vector3.new(18, 10, 44), CFrame.new(ox + 26, oy + 5, oz - 18), C.CLASSIC_BLACK, Enum.Material.Rock)
    end

    local spawnZ = math.floor(82 * scale)
    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierA", Vector3.new(sx - 12, 24, 1.2), CFrame.new(ox, oy + 12, oz - spawnZ + 14), C.ALLY_CYAN))
    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierB", Vector3.new(sx - 12, 24, 1.2), CFrame.new(ox, oy + 12, oz + spawnZ - 14), C.ENEMY_RED))
    ref.teamASpawns, ref.teamBSpawns = MapKit.AddTeamSpawns(folder, ox, oy, oz, spawnZ, 12, nil)
    ref.teamCSpawns = MapKit.AddTriTeamSpawns(folder, ox, oy, oz, 68 * scale, 10)
    ref.ffaSpawns = {
        ArchKit.CreateSpawn("FFA_Spawn_1", CFrame.new(ox, oy + 3.2, oz - spawnZ) * CFrame.Angles(0, math.pi, 0), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_2", CFrame.new(ox, oy + 3.2, oz + spawnZ), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_3", CFrame.new(ox - 72 * scale, oy + 3.2, oz), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_4", CFrame.new(ox + 72 * scale, oy + 3.2, oz), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_5", CFrame.new(castleX, oy + 23.2, castleZ), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_6", CFrame.new(greenX, oy + 17.2, greenZ), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_7", CFrame.new(ox - 24 * scale, oy + 18.2, brownZ - 14 * scale), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_8", CFrame.new(blackX - 24 * scale, oy + 3.2, blackZ + 20 * scale), nil, folder),
    }
    return ref
end

local function buildSplashCore(world: Folder, def: MapRegistry.MapDef, isBig: boolean): ArchKit.ArenaRef
    local folder = Instance.new("Folder")
    folder.Name = `Arena_{def.id}`
    folder.Parent = world
    local L = MapKit.CreateLayers(folder)
    local ref = ArchKit.CreateArenaRef(def.id, folder)

    local ox, oy, oz = def.originOffset.X, def.originOffset.Y, def.originOffset.Z
    local sx, sz = def.sizeX, def.sizeZ
    local poolX = sx - 28
    local poolZ = sz - 28

    -- Inner pool water acts as weak trampoline (BounceVelocity = 44)
    MapKit.AddTrampoline(L, "SplashInnerPoolWater", Vector3.new(poolX, 4, poolZ), CFrame.new(ox, oy - 4.5, oz), C.SPLASH_WATER, Enum.Material.Glass, 0.16, true, ref.trampolines)

    -- Outer perimeter OOB buoy ring water strips (instant elimination outside buoy ring!)
    local rimDepth = 22
    local outerWaterStrips = {
        { name = "OobWaterN", size = Vector3.new(sx + rimDepth * 2, 4, rimDepth), pos = Vector3.new(ox, oy - 4.5, oz - poolZ * 0.5 - rimDepth * 0.5) },
        { name = "OobWaterS", size = Vector3.new(sx + rimDepth * 2, 4, rimDepth), pos = Vector3.new(ox, oy - 4.5, oz + poolZ * 0.5 + rimDepth * 0.5) },
        { name = "OobWaterW", size = Vector3.new(rimDepth, 4, poolZ), pos = Vector3.new(ox - poolX * 0.5 - rimDepth * 0.5, oy - 4.5, oz) },
        { name = "OobWaterE", size = Vector3.new(rimDepth, 4, poolZ), pos = Vector3.new(ox + poolX * 0.5 + rimDepth * 0.5, oy - 4.5, oz) },
    }
    for _, ow in outerWaterStrips do
        MapKit.AddHazardWater(L, ow.name, ow.size, CFrame.new(ow.pos), ref.hazardWater)
        MapKit.AddOobZone(L, `{ow.name}_Zone`, ow.size + Vector3.new(0, 24, 0), CFrame.new(ow.pos + Vector3.new(0, 12, 0)), "RETURN INSIDE BUOY RING!", ref.oobZones)
    end

    -- Perimeter bright red & white OOB buoys
    for bx = -poolX * 0.5, poolX * 0.5, 22 do
        for _, zSign in { -1, 1 } do
            local col = if math.floor(math.abs(bx)) % 44 == 0 then C.SPLASH_CORAL else C.WHITE
            MapKit.MakePart(L.micro, `BuoyZ_{bx}_{zSign}`, Vector3.new(3.2, 2.2, 3.2), CFrame.new(ox + bx, oy - 2.0, oz + zSign * poolZ * 0.5), col, Enum.Material.SmoothPlastic, nil, false)
        end
    end

    -- Mirrored inflatable spawn islands + side walkways
    local spawnZ = if isBig then 96 else 62
    for _, zSign in { -1, 1 } do
        local islandCol = if zSign < 0 then C.SPLASH_BLUE else C.SPLASH_CORAL
        MapKit.AddLayeredBlock(L, `InflatableSpawn_{zSign}`, CFrame.new(ox, oy - 1.5, oz + zSign * spawnZ), Vector3.new(poolX * 0.68, 3, 32), islandCol, Enum.Material.SmoothPlastic, C.WHITE, C.BUS_YELLOW)
        -- 2 inflatable slide ramps per side
        for _, xSign in { -1, 1 } do
            MapKit.AddSlideRamp(L, `SplashRamp_{zSign}_{xSign}`, Vector3.new(16, 7.5, 22), CFrame.new(ox + xSign * (poolX * 0.22), oy + 3.75, oz + zSign * (spawnZ - 26)) * CFrame.Angles(0, if zSign < 0 then math.pi else 0, 0), C.SPLASH_LIME, C.WHITE, ref.slideRamps)
        end
    end

    -- Central bright inflatable bouncy trampoline deck (Big Splash includes bridge + elevated trampoline ramp)
    if isBig then
        MapKit.AddLayeredBlock(L, "CenterSplashDeck", CFrame.new(ox, oy + 2.5, oz), Vector3.new(44, 5, 44), C.SPLASH_LIME, Enum.Material.SmoothPlastic, C.WHITE, C.BUS_YELLOW)
        MapKit.AddSlideRamp(L, "CenterSplashRampN", Vector3.new(14, 5.2, 18), CFrame.new(ox, oy + 2.6, oz - 31), C.BUS_YELLOW, C.WHITE, ref.slideRamps)
        MapKit.AddSlideRamp(L, "CenterSplashRampS", Vector3.new(14, 5.2, 18), CFrame.new(ox, oy + 2.6, oz + 31) * CFrame.Angles(0, math.pi, 0), C.BUS_YELLOW, C.WHITE, ref.slideRamps)
        MapKit.AddTrampoline(L, "CenterBouncyTrampoline", Vector3.new(16, 1.0, 16), CFrame.new(ox, oy + 5.5, oz), C.BUS_YELLOW, Enum.Material.Neon, nil, false, ref.trampolines)
    else
        MapKit.AddLayeredBlock(L, "CenterFloatRing", CFrame.new(ox, oy + 0.5, oz), Vector3.new(26, 2.0, 26), C.SPLASH_LIME, Enum.Material.SmoothPlastic, C.WHITE, C.BUS_YELLOW)
        MapKit.AddTrampoline(L, "CenterBouncyTrampoline", Vector3.new(14, 0.9, 14), CFrame.new(ox, oy + 1.95, oz), C.BUS_YELLOW, Enum.Material.Neon, nil, false, ref.trampolines)
    end

    -- Side inflatable barricade walls
    for _, side in { -1, 1 } do
        MapKit.AddLayeredBlock(L, `InflatableCover_{side}`, CFrame.new(ox + side * (poolX * 0.34), oy + 3.5, oz), Vector3.new(12, 7, 36), C.BUS_YELLOW, Enum.Material.SmoothPlastic, C.WHITE, C.SPLASH_BLUE)
    end

    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierA", Vector3.new(poolX * 0.68, 22, 1.2), CFrame.new(ox, oy + 11, oz - spawnZ + 16), C.SPLASH_BLUE))
    table.insert(ref.barriers, MapKit.AddSpawnBarrier(L, "BarrierB", Vector3.new(poolX * 0.68, 22, 1.2), CFrame.new(ox, oy + 11, oz + spawnZ - 16), C.SPLASH_CORAL))
    ref.teamASpawns, ref.teamBSpawns = MapKit.AddTeamSpawns(folder, ox, oy, oz, spawnZ, 12, nil)
    local sideCoverX = poolX * 0.34
    ref.teamCSpawns = {
        ArchKit.CreateSpawn("TeamC_Spawn_1", CFrame.new(ox - sideCoverX, oy + 10.2, oz), BrickColor.new("Bright yellow"), folder),
        ArchKit.CreateSpawn("TeamC_Spawn_2", CFrame.new(ox + sideCoverX, oy + 10.2, oz), BrickColor.new("Bright yellow"), folder),
        ArchKit.CreateSpawn("TeamC_Spawn_3", CFrame.new(ox - sideCoverX, oy + 10.2, oz - 10), BrickColor.new("Bright yellow"), folder),
    }
    local midDeckY = if isBig then oy + 8.2 else oy + 4.7
    ref.ffaSpawns = {
        ArchKit.CreateSpawn("FFA_Spawn_1", CFrame.new(ox, oy + 3.2, oz - spawnZ) * CFrame.Angles(0, math.pi, 0), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_2", CFrame.new(ox, oy + 3.2, oz + spawnZ), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_3", CFrame.new(ox - 22, oy + 3.2, oz - spawnZ), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_4", CFrame.new(ox + 22, oy + 3.2, oz + spawnZ), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_5", CFrame.new(ox - sideCoverX, oy + 10.2, oz), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_6", CFrame.new(ox + sideCoverX, oy + 10.2, oz), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_7", CFrame.new(ox - 9, midDeckY, oz - 9), nil, folder),
        ArchKit.CreateSpawn("FFA_Spawn_8", CFrame.new(ox + 9, midDeckY, oz + 9), nil, folder),
    }
    return ref
end

function MapsClassicAndWater.Build(world: Folder, def: MapRegistry.MapDef): ArchKit.ArenaRef?
    if def.id == "crossroads" then
        return buildCrossroadsCore(world, def, false)
    elseif def.id == "big_crossroads" then
        return buildCrossroadsCore(world, def, true)
    elseif def.id == "splash" then
        return buildSplashCore(world, def, false)
    elseif def.id == "big_splash" then
        return buildSplashCore(world, def, true)
    end
    return nil
end

return table.freeze(MapsClassicAndWater)
