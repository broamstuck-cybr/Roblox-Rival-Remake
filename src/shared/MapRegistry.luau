--!strict

export type MapLighting = {
    ClockTime: number,
    Brightness: number,
    Ambient: Color3,
    OutdoorAmbient: Color3,
    FogEnd: number,
    ColorShift_Top: Color3,
    AtmosphereDensity: number,
    BloomIntensity: number,
}

export type MapDef = {
    id: string,
    name: string,
    difficulty: "Easy" | "Medium" | "Hard",
    badgeColor: string,
    creator: string,
    factStatus: string,
    originOffset: Vector3,
    sizeX: number,
    sizeZ: number,
    maxHeight: number,
    availableGamemodes: { string },
    confirmedFeatures: { string },
    lighting: MapLighting,
}

export type MapSpec = MapDef

local MapRegistry = {}

MapRegistry.MIN_CLEARANCE_STUDS = 140

MapRegistry.Lobby = table.freeze({
    originOffset = Vector3.new(0, 0, 0),
    sizeX = 260,
    sizeZ = 260,
    maxHeight = 96,
    lighting = table.freeze({
        ClockTime = 14.0,
        Brightness = 2.2,
        Ambient = Color3.fromRGB(145, 152, 168),
        OutdoorAmbient = Color3.fromRGB(172, 182, 198),
        FogEnd = 1400,
        ColorShift_Top = Color3.fromRGB(255, 250, 240),
        AtmosphereDensity = 0.14,
        BloomIntensity = 0.18,
    }),
})

local function mapDef(m: MapDef): MapDef
    return table.freeze({
        id = m.id,
        name = m.name,
        difficulty = m.difficulty,
        badgeColor = m.badgeColor,
        creator = m.creator,
        factStatus = m.factStatus,
        originOffset = m.originOffset,
        sizeX = m.sizeX,
        sizeZ = m.sizeZ,
        maxHeight = m.maxHeight,
        availableGamemodes = table.freeze(m.availableGamemodes),
        confirmedFeatures = table.freeze(m.confirmedFeatures),
        lighting = table.freeze(m.lighting),
    })
end

MapRegistry.AllArenas = table.freeze({
    mapDef({
        id = "arena",
        name = "Arena",
        difficulty = "Easy" :: "Easy" | "Medium" | "Hard",
        badgeColor = "#3CB043",
        creator = "@Nosniy",
        factStatus = "confirmed_layout_inferred_dims",
        originOffset = Vector3.new(0, 120, 450),
        sizeX = 140,
        sizeZ = 180,
        maxHeight = 56,
        availableGamemodes = {
            "Beginner 2v2",
            "1v1",
            "2v2",
            "Ranked 1v1",
            "Ranked 2v2",
        },
        confirmedFeatures = {
            "Mirrored clean white/light-grey grid deck (signature Arena texture)",
            "Identical spawn areas facing directly across center",
            "Angled ramps along both sides (core Ramp Super-Jump & Slide-Jump lines)",
            "Simple angled cover blocks and central low/mid pocket",
            "Zero environmental hazards or breakable props",
            "Recolors black during Halloween/Spooky events & snowy during Festive events",
        },
        lighting = {
            ClockTime = 14,
            Brightness = 2.2,
            Ambient = Color3.fromRGB(145, 152, 165),
            OutdoorAmbient = Color3.fromRGB(170, 180, 195),
            FogEnd = 1200,
            ColorShift_Top = Color3.fromRGB(255, 250, 242),
            AtmosphereDensity = 0.14,
            BloomIntensity = 0.18,
        },
    }),
    mapDef({
        id = "bridge",
        name = "Bridge",
        difficulty = "Easy" :: "Easy" | "Medium" | "Hard",
        badgeColor = "#3CB043",
        creator = "@GreatGuyBoom",
        factStatus = "confirmed_layout_inferred_dims",
        originOffset = Vector3.new(-420, 120, 450),
        sizeX = 110,
        sizeZ = 240,
        maxHeight = 72,
        availableGamemodes = {
            "1v1",
            "2v2",
            "3v3",
            "Ranked 1v1",
            "Ranked 2v2",
            "Ranked 3v3",
        },
        confirmedFeatures = {
            "Small enclosed mirrored bridge based on Seoul Hangang Bridge",
            "Spawns tucked between roadside pillar and barrier",
            "Central climbable yellow Korean bus displaying '안녕하세요' (climbable w/ Scythe)",
            "Team signage: Yellow 'Sensei & Co / Training Grounds / Ally Side' vs Purple 'Enemy / Training Grounds / Enemy Side'",
            "Out-of-bounds areas behind gates + OOB sky ceiling killing high trick-shotters if airborne too long",
            "1 Jump Shard hidden in OOB highway flank",
        },
        lighting = {
            ClockTime = 16.5,
            Brightness = 2.1,
            Ambient = Color3.fromRGB(132, 138, 152),
            OutdoorAmbient = Color3.fromRGB(155, 165, 185),
            FogEnd = 1100,
            ColorShift_Top = Color3.fromRGB(255, 232, 200),
            AtmosphereDensity = 0.2,
            BloomIntensity = 0.22,
        },
    }),
    mapDef({
        id = "docks",
        name = "Docks",
        difficulty = "Medium" :: "Easy" | "Medium" | "Hard",
        badgeColor = "#EAB308",
        creator = "@Nosniy",
        factStatus = "confirmed_layout_inferred_dims",
        originOffset = Vector3.new(420, 120, 450),
        sizeX = 180,
        sizeZ = 220,
        maxHeight = 78,
        availableGamemodes = {
            "1v1",
            "2v2",
            "3v3",
            "4v4",
            "5v5",
            "1v1v1",
            "2v2v2",
            "Ranked 1v1",
            "Ranked 2v2",
            "Ranked 3v3",
            "Gun Game",
            "TDM",
            "FFA",
        },
        confirmedFeatures = {
            "Concrete maritime platform surrounded by instant-death water",
            "4 climbable 2-story buildings (each with accessible interior, rooftop ladder, & breakable glass windows)",
            "Center yard filled with wooden pallets (shoot-through!), shipping crates, & Explosive Barrels (50 HP -> 75 AoE dmg)",
            "Out-of-bounds shipping container terminal w/ red crane + distant non-playable ship (OOB warning screen triggers if entered)",
            "1 Jump Shard located outside normal map bounds",
        },
        lighting = {
            ClockTime = 15,
            Brightness = 2.3,
            Ambient = Color3.fromRGB(128, 142, 160),
            OutdoorAmbient = Color3.fromRGB(155, 175, 198),
            FogEnd = 1300,
            ColorShift_Top = Color3.fromRGB(235, 245, 255),
            AtmosphereDensity = 0.18,
            BloomIntensity = 0.2,
        },
    }),
    mapDef({
        id = "station",
        name = "Station",
        difficulty = "Medium" :: "Easy" | "Medium" | "Hard",
        badgeColor = "#EAB308",
        creator = "@Nosniy & @GreatGuyBoom",
        factStatus = "confirmed_layout_inferred_dims",
        originOffset = Vector3.new(-420, 120, 880),
        sizeX = 180,
        sizeZ = 220,
        maxHeight = 75,
        availableGamemodes = {
            "1v1",
            "2v2",
            "3v3",
            "4v4",
            "5v5",
            "1v1v1",
            "2v2v2",
            "Ranked 1v1",
            "Ranked 2v2",
            "Ranked 3v3",
            "Gun Game",
            "TDM",
            "FFA",
        },
        confirmedFeatures = {
            "Western-themed train station",
            "2 main buildings: one tall building near Spawn A, slightly shorter building opposite it (both w/ interiors & breakable windows)",
            "Central yard w/ 2 stationary trains; Spawn B positioned between the two trains",
            "Network of overhead black electrical wires players can ride/traverse across",
            "Decorative non-explosive barrels; 1 Jump Shard outside bounds (lethal pickup)",
        },
        lighting = {
            ClockTime = 17.2,
            Brightness = 2,
            Ambient = Color3.fromRGB(138, 124, 112),
            OutdoorAmbient = Color3.fromRGB(175, 152, 128),
            FogEnd = 1150,
            ColorShift_Top = Color3.fromRGB(255, 212, 165),
            AtmosphereDensity = 0.22,
            BloomIntensity = 0.24,
        },
    }),
    mapDef({
        id = "construction",
        name = "Construction",
        difficulty = "Hard" :: "Easy" | "Medium" | "Hard",
        badgeColor = "#EF4444",
        creator = "@Nosniy",
        factStatus = "confirmed_layout_inferred_dims",
        originOffset = Vector3.new(0, 120, 880),
        sizeX = 170,
        sizeZ = 200,
        maxHeight = 115,
        availableGamemodes = {
            "1v1",
            "2v2",
            "3v3",
            "Ranked 1v1",
            "Ranked 2v2",
            "Ranked 3v3",
        },
        confirmedFeatures = {
            "Mirrored construction site centered around tall crane w/ dangling red shipping crate",
            "2nd-floor L-shaped spawn rooms diagonally across from each other (symmetric ledges on both sides per updates)",
            "Wooden planks w/ narrow gaps & fall-through void holes below",
            "Multiple Explosive Barrels (50 HP -> 75 AoE dmg)",
            "Sensei (Yellow) & Nosniy (Purple) blimps overhead; Jump Shard atop crane",
        },
        lighting = {
            ClockTime = 13.5,
            Brightness = 2.4,
            Ambient = Color3.fromRGB(138, 142, 150),
            OutdoorAmbient = Color3.fromRGB(168, 175, 188),
            FogEnd = 1400,
            ColorShift_Top = Color3.fromRGB(255, 245, 225),
            AtmosphereDensity = 0.16,
            BloomIntensity = 0.2,
        },
    }),
    mapDef({
        id = "crossroads",
        name = "Crossroads",
        difficulty = "Medium" :: "Easy" | "Medium" | "Hard",
        badgeColor = "#EAB308",
        creator = "@ShadowTrojan",
        factStatus = "confirmed_layout_inferred_dims",
        originOffset = Vector3.new(420, 120, 880),
        sizeX = 200,
        sizeZ = 200,
        maxHeight = 85,
        availableGamemodes = {
            "1v1",
            "2v2",
            "3v3",
            "1v1v1",
            "2v2v2",
            "Ranked 2v2",
            "Ranked 3v3",
        },
        confirmedFeatures = {
            "Homage to 2006 Classic: Crossroads (4 quadrants, central cross avenues, black rock mountain flank, brown bridge/tower, castle battlement)",
            "Trampolines/Jump-ups, elevated walkways, underground/side black-rock tunnels",
            "Easter eggs: hidden cow near RIVALS sign, Super Golf ball under billboard",
            "1 Jump Shard around black zone / behind castle",
        },
        lighting = {
            ClockTime = 14.5,
            Brightness = 2.3,
            Ambient = Color3.fromRGB(135, 145, 155),
            OutdoorAmbient = Color3.fromRGB(165, 180, 195),
            FogEnd = 1350,
            ColorShift_Top = Color3.fromRGB(250, 250, 240),
            AtmosphereDensity = 0.15,
            BloomIntensity = 0.18,
        },
    }),
    mapDef({
        id = "splash",
        name = "Splash",
        difficulty = "Medium" :: "Easy" | "Medium" | "Hard",
        badgeColor = "#EAB308",
        creator = "@Nosniy",
        factStatus = "confirmed_layout_inferred_dims",
        originOffset = Vector3.new(-420, 120, 1320),
        sizeX = 160,
        sizeZ = 180,
        maxHeight = 64,
        availableGamemodes = {
            "1v1",
            "2v2",
            "3v3",
            "Ranked 1v1",
            "Ranked 2v2",
            "Ranked 3v3",
        },
        confirmedFeatures = {
            "Mirrored bright inflatable battleground floating on water inside perimeter OOB buoy ring",
            "2 ramps on each side + central bouncy trampoline",
            "Water acts as weak trampoline bouncing players back up; touching outside ring gives red fade warning -> instant elimination",
            "Frozen players (Freeze Ray / Permafrost) noclip through water straight into void",
        },
        lighting = {
            ClockTime = 12.5,
            Brightness = 2.6,
            Ambient = Color3.fromRGB(140, 175, 200),
            OutdoorAmbient = Color3.fromRGB(175, 210, 235),
            FogEnd = 1400,
            ColorShift_Top = Color3.fromRGB(245, 252, 255),
            AtmosphereDensity = 0.12,
            BloomIntensity = 0.25,
        },
    }),
    mapDef({
        id = "backrooms",
        name = "Backrooms",
        difficulty = "Easy" :: "Easy" | "Medium" | "Hard",
        badgeColor = "#3CB043",
        creator = "@Nosniy",
        factStatus = "confirmed_layout_inferred_dims",
        originOffset = Vector3.new(0, 120, 1320),
        sizeX = 140,
        sizeZ = 160,
        maxHeight = 32,
        availableGamemodes = {
            "1v1",
            "2v2",
            "3v3",
        },
        confirmedFeatures = {
            "Inspired by Backrooms Level 0 ('The Lobby'), mirrored CQB partition labyrinth",
            "Yellow-beige wallpapered walls, acoustic ceiling tile grid w/ fluorescent light panels, trimmed base moldings",
            "Darker creepy ambience, slight fog obscuring long sightlines, distinct loud spatial echo",
            "Super Golf ball easter egg in corner",
        },
        lighting = {
            ClockTime = 0,
            Brightness = 0.9,
            Ambient = Color3.fromRGB(105, 98, 68),
            OutdoorAmbient = Color3.fromRGB(70, 65, 42),
            FogEnd = 260,
            ColorShift_Top = Color3.fromRGB(210, 198, 130),
            AtmosphereDensity = 0.42,
            BloomIntensity = 0.3,
        },
    }),
    mapDef({
        id = "onyx",
        name = "Onyx",
        difficulty = "Hard" :: "Easy" | "Medium" | "Hard",
        badgeColor = "#EF4444",
        creator = "@ShadowTrojan",
        factStatus = "confirmed_layout_inferred_dims",
        originOffset = Vector3.new(420, 120, 1320),
        sizeX = 170,
        sizeZ = 190,
        maxHeight = 82,
        availableGamemodes = {
            "1v1",
            "2v2",
            "3v3",
            "1v1v1",
            "Ranked 1v1",
            "Ranked 2v2",
            "Ranked 3v3",
        },
        confirmedFeatures = {
            "Cylindrical dark stone pillars suspended over glowing lava pit",
            "Spawn on twin pillars on opposite sides of map",
            "Touching lava bounces player upward while dealing 10-70 damage (wiki also cites 5-70 on Onyx page)",
            "Chicken head easter egg holding Jump Shard out in lava",
        },
        lighting = {
            ClockTime = 21.5,
            Brightness = 1.4,
            Ambient = Color3.fromRGB(78, 42, 32),
            OutdoorAmbient = Color3.fromRGB(64, 34, 28),
            FogEnd = 700,
            ColorShift_Top = Color3.fromRGB(255, 115, 48),
            AtmosphereDensity = 0.34,
            BloomIntensity = 0.42,
        },
    }),
    mapDef({
        id = "shooting_range",
        name = "Shooting Range",
        difficulty = "Medium" :: "Easy" | "Medium" | "Hard",
        badgeColor = "#EAB308",
        creator = "@Nosniy",
        factStatus = "confirmed_layout_inferred_dims",
        originOffset = Vector3.new(-480, 120, 1820),
        sizeX = 260,
        sizeZ = 280,
        maxHeight = 90,
        availableGamemodes = {
            "5v5",
            "1v1v1",
            "2v2v2",
            "TDM",
            "FFA",
        },
        confirmedFeatures = {
            "Only map accessible in both Lobby (free testing) and large matches (5v5/1v1v1/2v2v2/TDM/FFA)",
            "Arena-style clean white grid palette, much larger than Big Arena",
            "Large white cover pillars + overhead rideable black ziplines/ropes (like Station)",
            "Lobby trashcans & practice targets/dummies are hidden during live matches",
        },
        lighting = {
            ClockTime = 14,
            Brightness = 2.3,
            Ambient = Color3.fromRGB(148, 155, 168),
            OutdoorAmbient = Color3.fromRGB(172, 182, 198),
            FogEnd = 1500,
            ColorShift_Top = Color3.fromRGB(255, 250, 244),
            AtmosphereDensity = 0.14,
            BloomIntensity = 0.18,
        },
    }),
    mapDef({
        id = "big_arena",
        name = "Big Arena",
        difficulty = "Easy" :: "Easy" | "Medium" | "Hard",
        badgeColor = "#3CB043",
        creator = "@Nosniy",
        factStatus = "confirmed_layout_inferred_dims",
        originOffset = Vector3.new(0, 120, 1820),
        sizeX = 240,
        sizeZ = 280,
        maxHeight = 76,
        availableGamemodes = {
            "3v3",
            "4v4",
            "5v5",
            "1v1v1",
            "2v2v2",
            "Ranked 3v3",
            "Gun Game",
            "TDM",
            "FFA",
            "Juggernaut",
        },
        confirmedFeatures = {
            "Expanded mirrored version of Arena for 3v3-5v5, Ranked 3v3, Gun Game, TDM, FFA",
            "Retains white grid aesthetic & enclosing walls while adding extra platforms & multi-level side ramps",
        },
        lighting = {
            ClockTime = 14,
            Brightness = 2.2,
            Ambient = Color3.fromRGB(145, 152, 165),
            OutdoorAmbient = Color3.fromRGB(170, 180, 195),
            FogEnd = 1400,
            ColorShift_Top = Color3.fromRGB(255, 250, 242),
            AtmosphereDensity = 0.14,
            BloomIntensity = 0.18,
        },
    }),
    mapDef({
        id = "big_crossroads",
        name = "Big Crossroads",
        difficulty = "Medium" :: "Easy" | "Medium" | "Hard",
        badgeColor = "#EAB308",
        creator = "@GreatGuyBoom / @ShadowTrojan",
        factStatus = "confirmed_layout_inferred_dims",
        originOffset = Vector3.new(480, 120, 1820),
        sizeX = 280,
        sizeZ = 280,
        maxHeight = 100,
        availableGamemodes = {
            "3v3",
            "4v4",
            "5v5",
            "1v1v1",
            "2v2v2",
            "Gun Game",
            "TDM",
            "FFA",
        },
        confirmedFeatures = {
            "Expanded Crossroads for 3v3-5v5, TDM, FFA, Gun Game",
            "Adds a 3rd distinct tall green hill overlook area",
            "Extra trampolines + additional underground tunnel linking black rock & brown areas",
        },
        lighting = {
            ClockTime = 14.5,
            Brightness = 2.3,
            Ambient = Color3.fromRGB(135, 145, 155),
            OutdoorAmbient = Color3.fromRGB(165, 180, 195),
            FogEnd = 1500,
            ColorShift_Top = Color3.fromRGB(250, 250, 240),
            AtmosphereDensity = 0.15,
            BloomIntensity = 0.18,
        },
    }),
    mapDef({
        id = "big_docks",
        name = "Big Docks",
        difficulty = "Medium" :: "Easy" | "Medium" | "Hard",
        badgeColor = "#EAB308",
        creator = "Inferred Extension (Not in Official RIVALS)",
        factStatus = "inferred_extension",
        originOffset = Vector3.new(-480, 120, 2320),
        sizeX = 260,
        sizeZ = 300,
        maxHeight = 86,
        availableGamemodes = {
            "3v3",
            "4v4",
            "5v5",
            "TDM",
            "FFA",
            "Gun Game",
        },
        confirmedFeatures = {
            "FACT CHECK: Official Roblox RIVALS does NOT have a 'Big Docks' map (standard 'Docks' itself runs 1v1-5v5/TDM/FFA/GG; 'Legacy Docks' exists in Private Servers).",
            "INFERRED EXTENSION (if built to complete requested 14-map roster): 1.5x scaled Docks concrete pier over instant-death water, 6 climbable 2-story warehouses w/ interiors + breakable windows + ladders, dual central cargo lanes, and 6 Explosive Barrels (50 HP -> 75 AoE).",
        },
        lighting = {
            ClockTime = 15,
            Brightness = 2.3,
            Ambient = Color3.fromRGB(128, 142, 160),
            OutdoorAmbient = Color3.fromRGB(155, 175, 198),
            FogEnd = 1450,
            ColorShift_Top = Color3.fromRGB(235, 245, 255),
            AtmosphereDensity = 0.18,
            BloomIntensity = 0.2,
        },
    }),
    mapDef({
        id = "big_splash",
        name = "Big Splash",
        difficulty = "Medium" :: "Easy" | "Medium" | "Hard",
        badgeColor = "#EAB308",
        creator = "@Nosniy",
        factStatus = "confirmed_layout_inferred_dims",
        originOffset = Vector3.new(0, 120, 2320),
        sizeX = 250,
        sizeZ = 270,
        maxHeight = 72,
        availableGamemodes = {
            "4v4",
            "5v5",
            "Gun Game",
            "TDM",
            "FFA",
        },
        confirmedFeatures = {
            "Expanded mirrored Splash for 4v4, 5v5, Gun Game, TDM, FFA",
            "Larger water expanse w/ weak-trampoline water bounce + outer instant-death red-fade OOB ring",
            "2 ramps per side, bridge, barricade walls, & central elevated trampoline connected by a ramp",
        },
        lighting = {
            ClockTime = 12.5,
            Brightness = 2.6,
            Ambient = Color3.fromRGB(140, 175, 200),
            OutdoorAmbient = Color3.fromRGB(175, 210, 235),
            FogEnd = 1500,
            ColorShift_Top = Color3.fromRGB(245, 252, 255),
            AtmosphereDensity = 0.12,
            BloomIntensity = 0.25,
        },
    }),
} :: { MapDef })

local byId: { [string]: MapDef } = {}
for _, m in MapRegistry.AllArenas do
    byId[m.id] = m
end
MapRegistry.MapsById = table.freeze(byId)

function MapRegistry.Get(id: string): MapDef?
    return MapRegistry.MapsById[id]
end

function MapRegistry.GetMapsForMode(modeName: string): { MapDef }
    local result: { MapDef } = {}
    local lowerTarget = string.lower(modeName)
    for _, m in MapRegistry.AllArenas do
        for _, gm in m.availableGamemodes do
            if string.lower(gm) == lowerTarget then
                table.insert(result, m)
                break
            end
        end
    end
    if #result == 0 then
        for _, m in MapRegistry.AllArenas do
            table.insert(result, m)
        end
    end
    return result
end

function MapRegistry.CheckNonOverlapping(): (boolean, string?)
    type Box = { id: string, minX: number, maxX: number, minZ: number, maxZ: number }
    local boxes: { Box } = {
        {
            id = "lobby",
            minX = MapRegistry.Lobby.originOffset.X - MapRegistry.Lobby.sizeX * 0.5,
            maxX = MapRegistry.Lobby.originOffset.X + MapRegistry.Lobby.sizeX * 0.5,
            minZ = MapRegistry.Lobby.originOffset.Z - MapRegistry.Lobby.sizeZ * 0.5,
            maxZ = MapRegistry.Lobby.originOffset.Z + MapRegistry.Lobby.sizeZ * 0.5,
        },
    }
    for _, m in MapRegistry.AllArenas do
        table.insert(boxes, {
            id = m.id,
            minX = m.originOffset.X - m.sizeX * 0.5,
            maxX = m.originOffset.X + m.sizeX * 0.5,
            minZ = m.originOffset.Z - m.sizeZ * 0.5,
            maxZ = m.originOffset.Z + m.sizeZ * 0.5,
        })
    end
    for i = 1, #boxes do
        for j = i + 1, #boxes do
            local a = boxes[i]
            local b = boxes[j]
            local gapX = math.max(a.minX - b.maxX, b.minX - a.maxX)
            local gapZ = math.max(a.minZ - b.maxZ, b.minZ - a.maxZ)
            if gapX < 0 and gapZ < 0 then
                return false, `AABB overlap between {a.id} and {b.id}`
            end
            local edgeDist = math.max(gapX, gapZ)
            if edgeDist < MapRegistry.MIN_CLEARANCE_STUDS then
                return false, `Clearance below 140 studs between {a.id} and {b.id}: {edgeDist}`
            end
        end
    end
    return true, nil
end

return table.freeze(MapRegistry)
