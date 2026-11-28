--!strict

local CollectionService = game:GetService("CollectionService")

local ArchKit = require("../ArchKit")
local MapKit = require("./MapKit")
local MapRegistry = require("../../ReplicatedStorage/Shared/MapRegistry")
local WeaponModels = require("../../ReplicatedStorage/Shared/WeaponModels")

local C = MapKit.COL

local LobbyBuilder = {}

local function addDuelPad(
    L: MapKit.ArchLayers,
    pads: { [string]: ArchKit.DuelPadRef },
    padId: string,
    queueId: string,
    label: string,
    centerPos: Vector3,
    teamCount: number,
    accent: Color3
): ()
    local base = MapKit.MakePart(
        L.sub,
        `PadBase_{padId}`,
        Vector3.new(11.6, 0.55, 8.6),
        CFrame.new(centerPos + Vector3.new(0, 0.275, 0)),
        C.SLATE_DARK,
        Enum.Material.Metal
    )
    MapKit.MakePart(
        L.joinery,
        `PadTrim_{padId}`,
        Vector3.new(12.0, 0.16, 9.0),
        CFrame.new(centerPos + Vector3.new(0, 0.08, 0)),
        accent,
        Enum.Material.Neon,
        nil,
        false
    )

    local teamParts: { BasePart } = {}
    if teamCount == 1 then
        local tp = MapKit.MakePart(
            L.micro,
            `PadTeam1_{padId}`,
            Vector3.new(7.4, 0.22, 6.2),
            CFrame.new(centerPos + Vector3.new(0, 0.66, 0)),
            accent,
            Enum.Material.SmoothPlastic,
            nil,
            false
        )
        table.insert(teamParts, tp)
    elseif teamCount == 3 then
        local cols = { C.ALLY_CYAN, C.ENEMY_RED, C.SENSEI_YELLOW }
        local xOffs = { -3.6, 0, 3.6 }
        for i = 1, 3 do
            local tp = MapKit.MakePart(
                L.micro,
                `PadTeam{i}_{padId}`,
                Vector3.new(3.0, 0.22, 6.0),
                CFrame.new(centerPos + Vector3.new(xOffs[i], 0.66, 0)),
                cols[i],
                Enum.Material.SmoothPlastic,
                nil,
                false
            )
            table.insert(teamParts, tp)
        end
    else
        local cols = { C.ALLY_CYAN, C.ENEMY_RED }
        local xOffs = { -2.8, 2.8 }
        for i = 1, 2 do
            local tp = MapKit.MakePart(
                L.micro,
                `PadTeam{i}_{padId}`,
                Vector3.new(4.4, 0.22, 6.0),
                CFrame.new(centerPos + Vector3.new(xOffs[i], 0.66, 0)),
                cols[i],
                Enum.Material.SmoothPlastic,
                nil,
                false
            )
            table.insert(teamParts, tp)
        end
    end

    local statusLbl = MapKit.AddBillboard(base, label, accent, 5.2)
    CollectionService:AddTag(base, "DuelPad")
    base:SetAttribute("PadId", padId)
    base:SetAttribute("QueueId", queueId)

    pads[padId] = {
        padId = padId,
        queueId = queueId,
        label = label,
        teamParts = teamParts,
        centerPos = centerPos,
        statusLabel = statusLbl,
    }
end

local function addLeaderboardMonolith(
    L: MapKit.ArchLayers,
    guis: { [string]: SurfaceGui },
    key: string,
    title: string,
    cf: CFrame,
    accent: Color3
): ()
    local frame = MapKit.AddLayeredBlock(
        L,
        `Leaderboard_{key}`,
        cf,
        Vector3.new(13.5, 16.0, 2.2),
        C.SLATE,
        Enum.Material.Metal,
        C.SLATE_DARK,
        accent
    )
    local screen = MapKit.MakePart(
        L.micro,
        `LeaderboardScreen_{key}`,
        Vector3.new(12.2, 13.8, 0.22),
        cf * CFrame.new(0, 0.3, -1.24),
        C.SLATE_DARK,
        Enum.Material.SmoothPlastic,
        nil,
        false
    )
    local gui, _ = ArchKit.AddSurfaceText(
        screen,
        Enum.NormalId.Front,
        `{title}\n1. Loading Global Standings...`,
        C.WHITE,
        Color3.fromRGB(15, 18, 26),
        0.04
    )
    gui.Name = `LeaderboardGui_{key}`
    guis[key] = gui
    frame:SetAttribute("LeaderboardKey", key)
end

function LobbyBuilder.Build(world: Folder): ArchKit.ExportedWorldData
    local lobby = Instance.new("Folder")
    lobby.Name = "RivalsLobby"
    lobby.Parent = world
    local L = MapKit.CreateLayers(lobby)

    local lob = MapRegistry.Lobby
    local ox, oy, oz = lob.originOffset.X, lob.originOffset.Y, lob.originOffset.Z
    local sx, sz = lob.sizeX, lob.sizeZ

    -- Central white-grid plaza floor + perimeter balustrade walls
    MapKit.AddArenaGridFloor(L, ox, oy, oz, sx, sz, 20, C.ARENA_WHITE, C.ARENA_GRID, C.ALLY_CYAN)

    -- 4 perimeter walls with 0.20 stud top trim caps (zero z-fighting)
    local hx, hz = sx * 0.5, sz * 0.5
    local wallSpecs = {
        { name = "WallN", size = Vector3.new(sx + 8, 28, 4), pos = Vector3.new(ox, oy + 14, oz - hz - 2) },
        { name = "WallS", size = Vector3.new(sx + 8, 28, 4), pos = Vector3.new(ox, oy + 14, oz + hz + 2) },
        { name = "WallW", size = Vector3.new(4, 28, sz + 4), pos = Vector3.new(ox - hx - 2, oy + 14, oz) },
        { name = "WallE", size = Vector3.new(4, 28, sz + 4), pos = Vector3.new(ox + hx + 2, oy + 14, oz) },
    }
    for _, ws in wallSpecs do
        local wall = MapKit.MakePart(L.primary, ws.name, ws.size, CFrame.new(ws.pos), C.ARENA_WALL, Enum.Material.Concrete)
        ArchKit.AddTrimBand(wall, 0.22, C.SLATE_MID, Enum.Material.Metal, L.joinery)
    end

    -- Overhead skylight ribs across central atrium
    for _, rz in { -44, 0, 44 } do
        MapKit.MakePart(L.joinery, `SkylightRib_{rz}`, Vector3.new(sx - 8, 2.2, 3.0), CFrame.new(ox, oy + 46, oz + rz), C.SLATE_MID, Enum.Material.Metal, nil, false)
    end

    -- Neutral central spawn plaza
    local plazaRing = MapKit.MakePart(L.sub, "CenterPlazaDeck", Vector3.new(30, 0.35, 30), CFrame.new(ox, oy + 0.175, oz + 8), C.SLATE, Enum.Material.SmoothPlastic)
    ArchKit.AddTrimBand(plazaRing, 0.14, C.ALLY_CYAN, Enum.Material.Neon, L.micro)
    local lobbySpawn = ArchKit.CreateSpawn("LobbySpawn", CFrame.new(ox, oy + 3.2, oz + 8) * CFrame.Angles(0, math.pi, 0), nil, lobby)

    -- ========================================================================
    -- WING 1: DUELS WING (SOUTH, Z = +38..+116)
    -- ========================================================================
    local duelSign = MapKit.MakePart(L.micro, "DuelsWingHeader", Vector3.new(38, 3.4, 1.4), CFrame.new(ox, oy + 18, oz + 44), C.SLATE_DARK, Enum.Material.Metal, nil, false)
    ArchKit.AddSurfaceText(duelSign, Enum.NormalId.Back, "DUELS WING · STANDARD & RANKED", C.ALLY_CYAN, C.SLATE_DARK, 0.05)

    local pads: { [string]: ArchKit.DuelPadRef } = {}
    addDuelPad(L, pads, "pad_1v1", "1v1", "1v1 DUEL", Vector3.new(ox - 42, oy, oz + 54), 2, C.ALLY_CYAN)
    addDuelPad(L, pads, "pad_2v2", "2v2", "2v2 DUEL", Vector3.new(ox - 24, oy, oz + 54), 2, C.ALLY_CYAN)
    addDuelPad(L, pads, "pad_3v3", "3v3", "3v3 DUEL", Vector3.new(ox - 6, oy, oz + 54), 2, C.ALLY_CYAN)
    addDuelPad(L, pads, "pad_4v4", "4v4", "4v4 DUEL", Vector3.new(ox + 12, oy, oz + 54), 2, C.ALLY_CYAN)
    addDuelPad(L, pads, "pad_5v5", "5v5", "5v5 DUEL", Vector3.new(ox + 30, oy, oz + 54), 2, C.ALLY_CYAN)
    addDuelPad(L, pads, "pad_beginner", "beginner_2v2", "BEGINNER 2v2", Vector3.new(ox + 48, oy, oz + 54), 2, C.HEALTH_GREEN)

    addDuelPad(L, pads, "pad_1v1v1", "1v1v1", "1v1v1 TRI-DUEL", Vector3.new(ox - 44, oy, oz + 76), 3, C.SENSEI_YELLOW)
    addDuelPad(L, pads, "pad_2v2v2", "2v2v2", "2v2v2 TRI-DUEL", Vector3.new(ox - 24, oy, oz + 76), 3, C.SENSEI_YELLOW)
    addDuelPad(L, pads, "pad_arcade", "tdm", "ARCADE SERVER (TDM/FFA)", Vector3.new(ox + 26, oy, oz + 76), 2, C.NOSNIY_PURPLE)
    addDuelPad(L, pads, "pad_solo", "play_solo", "PLAY SOLO (PRIVATE)", Vector3.new(ox + 46, oy, oz + 76), 1, C.STEEL)

    -- Ranked Purple Hologram Arch + Ranked Pads
    local rankedPillarL = MapKit.MakePart(L.primary, "RankedHoloPillarL", Vector3.new(2.8, 16, 2.8), CFrame.new(ox - 10, oy + 8, oz + 90), C.SLATE_DARK, Enum.Material.Metal)
    local rankedPillarR = MapKit.MakePart(L.primary, "RankedHoloPillarR", Vector3.new(2.8, 16, 2.8), CFrame.new(ox + 10, oy + 8, oz + 90), C.SLATE_DARK, Enum.Material.Metal)
    ArchKit.AddTrimBand(rankedPillarL, 0.16, C.RANKED_PURPLE, Enum.Material.Neon, L.micro)
    ArchKit.AddTrimBand(rankedPillarR, 0.16, C.RANKED_PURPLE, Enum.Material.Neon, L.micro)
    local rankedBeam = MapKit.MakePart(L.sub, "RankedHoloArch", Vector3.new(23, 3.2, 3.2), CFrame.new(ox, oy + 17.6, oz + 90), C.SLATE, Enum.Material.Metal)
    ArchKit.AddSurfaceText(rankedBeam, Enum.NormalId.Front, "RANKED COMPETITIVE", C.GOLD, C.RANKED_PURPLE, 0.1)
    local rankedField = MapKit.MakePart(L.micro, "RankedHologramField", Vector3.new(17, 14, 0.35), CFrame.new(ox, oy + 8, oz + 90), C.RANKED_PURPLE, Enum.Material.ForceField, 0.35, false)
    rankedField.CanQuery = false

    addDuelPad(L, pads, "pad_ranked_1v1", "ranked_1v1", "RANKED 1v1", Vector3.new(ox - 16, oy, oz + 98), 2, C.RANKED_PURPLE)
    addDuelPad(L, pads, "pad_ranked_2v2", "ranked_2v2", "RANKED 2v2", Vector3.new(ox, oy, oz + 98), 2, C.RANKED_PURPLE)
    addDuelPad(L, pads, "pad_ranked_3v3", "ranked_3v3", "RANKED 3v3", Vector3.new(ox + 16, oy, oz + 98), 2, C.RANKED_PURPLE)

    -- 3 Global Leaderboard Monoliths
    local leaderboardGuis: { [string]: SurfaceGui } = {}
    addLeaderboardMonolith(L, leaderboardGuis, "wins", "GLOBAL WINS", CFrame.new(ox - 26, oy + 8, oz + 116) * CFrame.Angles(0, math.pi, 0), C.ALLY_CYAN)
    addLeaderboardMonolith(L, leaderboardGuis, "streak", "WIN STREAKS", CFrame.new(ox, oy + 8, oz + 116) * CFrame.Angles(0, math.pi, 0), C.SENSEI_YELLOW)
    addLeaderboardMonolith(L, leaderboardGuis, "ranked", "RANKED ELO (TOP 200)", CFrame.new(ox + 26, oy + 8, oz + 116) * CFrame.Angles(0, math.pi, 0), C.RANKED_PURPLE)

    -- ========================================================================
    -- WING 2: WEAPONS WING (WEST, X = -64..-116)
    -- ========================================================================
    local wpBooth = MapKit.AddLayeredBlock(L, "WeaponsShowcaseWall", CFrame.new(ox - 114, oy + 8, oz + 10), Vector3.new(4, 16, 76), C.SLATE, Enum.Material.Concrete, C.SLATE_DARK, C.ALLY_CYAN)
    ArchKit.AddSurfaceText(wpBooth, Enum.NormalId.Right, "WEAPONS WING · 55 ARSENAL", C.WHITE, C.SLATE_DARK, 0.08)

    local showcaseIds = { "assault_rifle", "sniper", "shotgun", "katana", "rpg", "minigun", "energy_rifle", "gunblade", "revolver", "scythe" }
    for idx, wid in showcaseIds do
        local wz = oz - 22 + (idx - 1) * 7.0
        local ped = MapKit.AddLayeredBlock(L, `WeaponPedestal_{wid}`, CFrame.new(ox - 102, oy + 1.8, wz), Vector3.new(3.8, 3.6, 4.6), C.SLATE_MID, Enum.Material.Metal, C.SLATE_DARK, C.ALLY_CYAN)
        local wm = WeaponModels.BuildWorldModel(wid, nil, nil, nil)
        wm.Name = `Showcase_{wid}`
        wm:PivotTo(CFrame.new(ox - 102, oy + 4.8, wz) * CFrame.Angles(0, math.rad(90), 0))
        for _, desc in wm:GetDescendants() do
            if desc:IsA("BasePart") then
                desc.Anchored = true
            end
        end
        wm.Parent = lobby
        local displayLabel = string.gsub(wid, "_", " ")
        MapKit.AddBillboard(ped, string.upper(displayLabel), C.ALLY_CYAN, 4.2)
    end

    -- ========================================================================
    -- WING 3: MARKET WING (EAST, X = +64..+116)
    -- ========================================================================
    local mktBooth = MapKit.AddLayeredBlock(L, "MarketShowcaseWall", CFrame.new(ox + 114, oy + 8, oz + 10), Vector3.new(4, 16, 76), C.SLATE, Enum.Material.Concrete, C.SLATE_DARK, C.GOLD)
    ArchKit.AddSurfaceText(mktBooth, Enum.NormalId.Left, "MARKET WING · 00:00 UTC DAILY SHOP", C.GOLD, C.SLATE_DARK, 0.08)

    local boothTopics = {
        { name = "DailyShopBooth", z = -14, label = "DAILY SHOP\n5 SKINS · WRAPS · CHARMS · FINISHERS", col = C.GOLD },
        { name = "PrimeBundlesBooth", z = 10, label = "PRIME & CONTRABAND\nDIRECT KEYS & BUNDLES", col = C.NOSNIY_PURPLE },
        { name = "UgcAndLoginBooth", z = 34, label = "7-DAY LOGIN & SEASON PASS\n70 TIERS", col = C.HEALTH_GREEN },
    }
    for _, bt in boothTopics do
        local counter = MapKit.AddLayeredBlock(L, bt.name, CFrame.new(ox + 100, oy + 2.2, oz + bt.z), Vector3.new(5.5, 4.4, 16), C.SLATE_MID, Enum.Material.SmoothPlastic, C.SLATE_DARK, bt.col)
        local tv = MapKit.MakePart(L.micro, `{bt.name}_AdTV`, Vector3.new(0.4, 6.2, 13.5), CFrame.new(ox + 104, oy + 9.2, oz + bt.z), C.SLATE_DARK, Enum.Material.SmoothPlastic, nil, false)
        ArchKit.AddSurfaceText(tv, Enum.NormalId.Left, bt.label, C.WHITE, C.SLATE_DARK, 0.05)
        counter:SetAttribute("MarketBooth", bt.name)
    end

    -- ========================================================================
    -- NPCS: NEKO, NOSNIY, SENSEIWARRIOR, SHADY CHICKEN
    -- ========================================================================
    local npcs: { [string]: Model } = {}
    local nekoModel, _, nekoRoot = MapKit.BuildBlockyNpc(lobby, CFrame.new(ox - 54, oy + 3.0, oz + 86) * CFrame.Angles(0, math.rad(-45), 0), "NPC_Neko", C.NOSNIY_PURPLE, Color3.fromRGB(244, 212, 186), C.ALLY_CYAN, 150, "Step by Step Guide:\nDEFLECTING")
    MapKit.AddBillboard(nekoRoot, "Neko · Deflecting Guide", C.NOSNIY_PURPLE, 4.6)
    npcs.Neko = nekoModel

    local nosniyModel, _, nosniyRoot = MapKit.BuildBlockyNpc(lobby, CFrame.new(ox - 92, oy + 3.0, oz + 8) * CFrame.Angles(0, math.rad(-90), 0), "NPC_Nosniy", C.NOSNIY_PURPLE, Color3.fromRGB(238, 206, 178), C.GOLD, 150, nil)
    MapKit.AddBillboard(nosniyRoot, "Nosniy · Jump Shards & Contraband", C.NOSNIY_PURPLE, 4.6)
    npcs.Nosniy = nosniyModel

    local senseiModel, _, senseiRoot = MapKit.BuildBlockyNpc(lobby, CFrame.new(ox + 92, oy + 3.0, oz + 8) * CFrame.Angles(0, math.rad(90), 0), "NPC_SenseiWarrior", C.SENSEI_YELLOW, Color3.fromRGB(238, 206, 178), C.SLATE_DARK, 150, nil)
    MapKit.AddBillboard(senseiRoot, "SenseiWarrior · Market Guide", C.SENSEI_YELLOW, 4.6)
    npcs.SenseiWarrior = senseiModel

    -- ========================================================================
    -- WING 4: SHOOTING RANGE + DUMMIES + TRASH CANS + 10 CROSS TARGETS + SHADY CHICKEN
    -- ========================================================================
    local rangeFolder = Instance.new("Folder")
    rangeFolder.Name = "ShootingRange"
    rangeFolder.Parent = lobby

    local counter = MapKit.AddLayeredBlock(L, "RangeFiringCounter", CFrame.new(ox, oy + 1.8, oz - 44), Vector3.new(92, 3.6, 2.4), C.SLATE_MID, Enum.Material.Concrete, C.SLATE_DARK, C.ALLY_CYAN)
    ArchKit.AddSurfaceText(counter, Enum.NormalId.Back, "SHOOTING RANGE · FREE WEAPON TRIAL", C.WHITE, C.SLATE_DARK, 0.1)

    -- Loadout Trash Cans for free weapon trial
    local trashCans: { BasePart } = {}
    for idx, tx in { -36, -18, 18, 36 } do
        local can = ArchKit.CreateCylinder({
            name = `TrialTrashCan_{idx}`,
            length = 3.6,
            diameter = 2.6,
            cframe = CFrame.new(ox + tx, oy + 1.8, oz - 40) * CFrame.Angles(0, 0, math.rad(90)),
            color = C.STEEL,
            material = Enum.Material.Metal,
            canCollide = true,
            parent = rangeFolder,
        })
        can:SetAttribute("IsTrashCanTrial", true)
        CollectionService:AddTag(can, "LoadoutTrashCan")
        MapKit.AddBillboard(can, "FREE WEAPON TRIAL", C.HEALTH_GREEN, 3.4)
        table.insert(trashCans, can)
    end

    -- Aim Trainer Scoreboard + Bounds
    local scoreBoard = MapKit.AddLayeredBlock(L, "AimTrainerScoreboard", CFrame.new(ox, oy + 18, oz - 116), Vector3.new(28, 5.2, 1.4), C.SLATE_DARK, Enum.Material.Metal, C.SLATE, C.ALLY_CYAN)
    local _, aimTrainerScoreLabel = ArchKit.AddSurfaceText(scoreBoard, Enum.NormalId.Front, "SHOOTING RANGE · DPS & TARGET DRILLS", C.ALLY_CYAN, C.SLATE_DARK, 0.05)

    -- Red 150 HP respawnable dummies + Purple & Yellow Infinite DPS dummies
    local rangeBots: { ArchKit.RangeBotRef } = {}
    local botConfigs: { { id: string, kind: "Red150" | "InfiniteDps", pos: Vector3, col: Color3, label: string } } = {
        { id = "dummy_red_1", kind = "Red150", pos = Vector3.new(ox - 28, oy + 3.0, oz - 68), col = C.ENEMY_RED, label = "150 HP" },
        { id = "dummy_red_2", kind = "Red150", pos = Vector3.new(ox - 12, oy + 3.0, oz - 80), col = C.ENEMY_RED, label = "150 HP" },
        { id = "dummy_purple_dps", kind = "InfiniteDps", pos = Vector3.new(ox + 12, oy + 3.0, oz - 80), col = C.NOSNIY_PURPLE, label = "TOTAL: 0 | DPS: 0" },
        { id = "dummy_yellow_dps", kind = "InfiniteDps", pos = Vector3.new(ox + 28, oy + 3.0, oz - 92), col = C.SENSEI_YELLOW, label = "TOTAL: 0 | DPS: 0" },
    }
    for _, bc in botConfigs do
        local cf = CFrame.new(bc.pos)
        local hp = if bc.kind == "Red150" then 150 else 100000
        local botModel, botHum, botRoot = MapKit.BuildBlockyNpc(rangeFolder, cf, `RangeDummy_{bc.id}`, bc.col, bc.col, C.WHITE, hp, nil)
        botModel:SetAttribute("RangeBotId", bc.id)
        local lbl = MapKit.AddBillboard(botRoot, bc.label, bc.col, 3.8)
        table.insert(rangeBots, {
            id = bc.id,
            model = botModel,
            humanoid = botHum,
            rootPart = botRoot,
            kind = bc.kind,
            spawnCFrame = cf,
            dpsLabel = lbl,
            totalDamage = 0,
            lastHitTime = 0,
        })
    end

    -- 10 Cross-Pattern Tilted Range Targets (unlock secret Shady Chicken Boss Arena)
    local rangeTargets: { ArchKit.RangeTargetRef } = {}
    local targetOffsets = {
        { 0, 14 },
        { 0, 10 },
        { 0, 6 },
        { -6, 10 },
        { 6, 10 },
        { -12, 10 },
        { 12, 10 },
        { -4, 14 },
        { 4, 14 },
        { 0, 18 },
    }
    for idx, toff in targetOffsets do
        local tgtPos = Vector3.new(ox + toff[1], oy + toff[2], oz - 108)
        local tgt = MapKit.MakePart(
            rangeFolder,
            `RangeTarget_{idx}`,
            Vector3.new(3.0, 3.0, 0.45),
            CFrame.new(tgtPos) * CFrame.Angles(math.rad(14), 0, math.rad(45)),
            C.ENEMY_RED,
            Enum.Material.SmoothPlastic,
            nil,
            true
        )
        tgt:SetAttribute("RangeTargetId", `target_{idx}`)
        CollectionService:AddTag(tgt, "RangeTarget")
        table.insert(rangeTargets, {
            id = `target_{idx}`,
            part = tgt :: BasePart,
            hitCount = 0,
        })
    end

    -- Secret Shady Chicken NPC & Boss Portal Alcove (NE Range corner)
    local secretArch = MapKit.AddLayeredBlock(L, "BossArenaPortal", CFrame.new(ox + 96, oy + 7, oz - 110), Vector3.new(12, 14, 3), C.SLATE_DARK, Enum.Material.Metal, C.OBSIDIAN, C.GOLD)
    ArchKit.AddSurfaceText(secretArch, Enum.NormalId.Front, "SECRET BOSS ARENA", C.GOLD, C.SLATE_DARK, 0.1)
    local chickenModel, _, chickenRoot = MapKit.BuildBlockyNpc(lobby, CFrame.new(ox + 96, oy + 3.0, oz - 102), "NPC_ShadyChicken", C.WHITE, C.WHITE, C.GOLD, 150, nil)
    MapKit.AddBillboard(chickenRoot, "Shady Chicken (Hit 10 Cross Targets)", C.GOLD, 4.4)
    npcs.ShadyChicken = chickenModel

    return {
        lobbySpawn = lobbySpawn,
        pads = pads,
        arenas = {},
        rangeBots = rangeBots,
        rangeTargets = rangeTargets,
        trashCans = trashCans,
        npcs = npcs,
        leaderboardGui = leaderboardGuis.wins,
        leaderboardGuis = leaderboardGuis,
        lightingEffects = { atmosphere = nil, bloom = nil, colorCorrection = nil },
        trainingZone = rangeFolder,
        aimTrainerBounds = {
            min = Vector3.new(ox - 34, oy + 1, oz - 110),
            max = Vector3.new(ox + 34, oy + 22, oz - 50),
        },
        aimTrainerScoreLabel = aimTrainerScoreLabel,
    }
end

return table.freeze(LobbyBuilder)
