--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ArchKit = require("./ArchKit")
local CombatMath = require("../ReplicatedStorage/Shared/CombatMath")
local CombatService = require("./CombatService")
local DataService = require("./DataService")
local GameConfig = require("../ReplicatedStorage/Shared/GameConfig")
local MapKit = require("./Maps/MapKit")
local MapRegistry = require("../ReplicatedStorage/Shared/MapRegistry")
local ProjectileService = require("./ProjectileService")
local RankedConfig = require("../ReplicatedStorage/Shared/RankedConfig")
local Remotes = require("../ReplicatedStorage/Shared/Remotes")
local WeaponConfig = require("../ReplicatedStorage/Shared/WeaponConfig")
local WeaponModels = require("../ReplicatedStorage/Shared/WeaponModels")

export type MatchPhase = "Lobby" | "RankedBan" | "MapVote" | "LoadoutPick" | "RoundCountdown" | "Combat" | "RoundEnd" | "MatchEnd"

type ActiveMatch = {
    matchId: string,
    mode: GameConfig.QueueConfig,
    phase: MatchPhase,
    phaseEndsAt: number,
    mapId: string,
    teamsByPlayer: { [Player]: number },
    scoresByTeam: { number },
    aliveByPlayer: { [Player]: boolean },
    killsByPlayer: { [Player]: number },
    assistsByPlayer: { [Player]: number },
    gunGameStepByPlayer: { [Player]: number },
    proposedMaps: { string },
    mapVotes: { [Player]: string },
    bannedMaps: { string },
    bannedWeapons: { [string]: boolean },
    mapBansByTeam: { [number]: number },
    weaponBansByTeam: { [number]: number },
    bannedWeaponCount: number,
    banTurnTeam: number,
    roundNumber: number,
    isSuddenDeath: boolean,
    isMatchPoint: boolean,
    hasBotOpponent: boolean,
    botName: string,
    botTarget: CombatService.DuelBotTarget?,
    botKills: number,
    botNextFireAt: number,
    botStrafeSign: number,
    botNextStrafeAt: number,
    botMag: number,
    botReloadUntil: number,
    readyPlayers: { [Player]: boolean },
    countdownLastSec: number,
}

local MatchService = {}

local worldDataRef: ArchKit.ExportedWorldData? = nil
local applyMapLightingCb: ((string) -> ())? = nil
local applyLobbyLightingCb: (() -> ())? = nil

local queues: { [string]: { Player } } = {}
local playerQueueId: { [Player]: string? } = {}
local currentMatch: ActiveMatch? = nil
local lastHazardHitAt: { [Player]: number? } = {}
local loopStarted = false

local botRayParams = RaycastParams.new()
botRayParams.FilterType = Enum.RaycastFilterType.Exclude

local SOLO_BOT_DUEL_MODES: { [string]: boolean } = {
    ["1v1"] = true,
    play_solo = true,
    default_duel = true,
    swift_standoff = true,
    bunny_sniping = true,
}

local function getMatchPlayerList(match: ActiveMatch): { Player }
    local list: { Player } = {}
    for player in match.teamsByPlayer do
        if player.Parent ~= nil then
            table.insert(list, player)
        end
    end
    return list
end

local function setArenaBarriers(arena: ArchKit.ArenaRef, active: boolean): ()
    for _, bar in arena.barriers do
        bar.CanCollide = active
        bar.Transparency = if active then 0.55 else 1
    end
end

local function destroyDuelBot(match: ActiveMatch): ()
    if match.botTarget ~= nil then
        if match.botTarget.model.Parent ~= nil then
            match.botTarget.model:Destroy()
        end
        match.botTarget = nil
    end
    CombatService.ClearDuelBots()
end

local function broadcastMatchState(match: ActiveMatch): ()
    local teamsSummary: { [string]: number } = {}
    for p, team in match.teamsByPlayer do
        teamsSummary[tostring(p.UserId)] = team
    end
    if match.hasBotOpponent then
        teamsSummary["-1"] = 2
    end
    local payload = {
        phase = match.phase,
        matchId = match.matchId,
        modeId = match.mode.id,
        mapId = match.mapId,
        round = match.roundNumber,
        roundNumber = match.roundNumber,
        maxRounds = match.mode.roundsToWin,
        roundsToWin = match.mode.roundsToWin,
        scores = match.scoresByTeam,
        phaseEndsAt = match.phaseEndsAt,
        timeRemaining = math.max(0, math.ceil(match.phaseEndsAt - os.clock())),
        teams = teamsSummary,
        isRanked = match.mode.isRanked,
        isSuddenDeath = match.isSuddenDeath,
        isMatchPoint = match.isMatchPoint,
        isBeginner2v2 = match.mode.id == "beginner_2v2",
        allowThirdPerson = match.mode.allowThirdPerson,
        botName = if match.hasBotOpponent then match.botName else "",
        kills = {},
    }
    for p, k in match.killsByPlayer do
        payload.kills[tostring(p.UserId)] = k
    end
    if match.hasBotOpponent then
        payload.kills["-1"] = match.botKills
    end
    for _, p in getMatchPlayerList(match) do
        Remotes.Get("MatchState"):FireClient(p, payload)
    end
end

local function broadcastQueueState(): ()
    local counts: { [string]: number } = {}
    for qId, list in queues do
        counts[qId] = #list
    end
    for _, p in Players:GetPlayers() do
        Remotes.Get("QueueState"):FireClient(p, {
            currentQueue = playerQueueId[p],
            counts = counts,
        })
    end
end

local function teleportPlayerToCFrame(player: Player, cf: CFrame): ()
    local char = player.Character
    if char == nil then
        return
    end
    local root = char:FindFirstChild("HumanoidRootPart")
    if root ~= nil and root:IsA("BasePart") then
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = cf + Vector3.new(0, 3, 0)
    end
end

local function returnAllToLobby(match: ActiveMatch): ()
    local wd = worldDataRef
    destroyDuelBot(match)
    if wd ~= nil then
        local arena = wd.arenas[match.mapId]
        if arena ~= nil then
            setArenaBarriers(arena, false)
        end
    end
    CombatService.SetActiveMatchContext(nil)
    ProjectileService.ClearAll()
    if applyLobbyLightingCb ~= nil then
        applyLobbyLightingCb()
    end
    for _, p in getMatchPlayerList(match) do
        Remotes.Get("SpectateUpdate"):FireClient(p, { active = false })
        Remotes.Get("MatchState"):FireClient(p, {
            phase = "Lobby",
            matchId = "",
            modeId = "",
            mapId = "lobby",
            round = 0,
            maxRounds = 0,
            scores = {},
            timeRemaining = 0,
            teams = {},
            isRanked = false,
            isSuddenDeath = false,
            isMatchPoint = false,
            allowThirdPerson = true,
        })
        if wd ~= nil and wd.lobbySpawn ~= nil then
            teleportPlayerToCFrame(p, wd.lobbySpawn.CFrame)
        end
        CombatService.ResetPlayerForRound(p, nil, GameConfig.DUEL_MAX_HEALTH)
    end
    currentMatch = nil
end

local function resetArenaInteractiveProps(arena: ArchKit.ArenaRef): ()
    for _, barrel in arena.explosiveBarrels do
        barrel:SetAttribute("Health", 50)
        barrel:SetAttribute("BarrelDestroyed", false)
        barrel.Transparency = 0
        barrel.CanCollide = true
    end
    for _, win in arena.breakableWindows do
        win:SetAttribute("Broken", false)
        win.Transparency = 0.45
        win.CanCollide = true
    end
    for _, shard in arena.jumpShards do
        shard:SetAttribute("Collected", false)
        shard.Transparency = 0.1
    end
end

local function getModeLoadoutForRound(match: ActiveMatch, player: Player, mirrorLoadout: { string }?): ({ string }, number)
    local modeId = match.mode.id
    if modeId == "default_duel" then
        return table.clone(GameConfig.DEFAULT_LOADOUT), GameConfig.DUEL_MAX_HEALTH
    elseif modeId == "spleef" then
        return { "crossbow", "handgun", "fists", "grenade" }, GameConfig.DUEL_MAX_HEALTH
    elseif modeId == "swift_standoff" then
        return { "assault_rifle", "revolver", "knife", "grenade" }, GameConfig.SWIFT_STANDOFF_HP
    elseif modeId == "mirror_matchup" and mirrorLoadout ~= nil then
        return table.clone(mirrorLoadout), GameConfig.DUEL_MAX_HEALTH
    elseif modeId == "gun_game" then
        local step = math.clamp(match.gunGameStepByPlayer[player] or 1, 1, #WeaponConfig.GUN_GAME_LADDER)
        local gunId = WeaponConfig.GUN_GAME_LADDER[step]
        local spec = WeaponConfig.GetOrError(gunId)
        if spec.slot == "Primary" then
            return { gunId, "handgun", "fists", "grenade" }, GameConfig.DUEL_MAX_HEALTH
        elseif spec.slot == "Secondary" then
            return { "assault_rifle", gunId, "fists", "grenade" }, GameConfig.DUEL_MAX_HEALTH
        else
            return { "assault_rifle", "handgun", gunId, "grenade" }, GameConfig.DUEL_MAX_HEALTH
        end
    elseif modeId == "juggernaut" then
        local team = match.teamsByPlayer[player] or 1
        local hp = if team == 1 then GameConfig.JUGGERNAUT_HP else GameConfig.JUGGERNAUT_HUNTER_HP
        return { "minigun", "handgun", "fists", "grenade" }, hp
    elseif modeId == "bunny_sniping" then
        return { "sniper", "shorty", "katana", "flashbang" }, GameConfig.DUEL_MAX_HEALTH
    elseif modeId == "rivals_rng" then
        return { "assault_rifle", "handgun", "fists", "rng_dice" }, GameConfig.DUEL_MAX_HEALTH
    end
    local prof = DataService.GetProfile(player)
    local chosen: { string } = if prof ~= nil then table.clone(prof.equippedLoadout) else table.clone(GameConfig.DEFAULT_LOADOUT)
    for i, wId in chosen do
        if match.bannedWeapons[wId] then
            chosen[i] = GameConfig.DEFAULT_LOADOUT[i]
        end
    end
    return chosen, match.mode.maxHealth
end

local function spawnPlayersInArena(match: ActiveMatch): ()
    local wd = worldDataRef
    if wd == nil then
        return
    end
    local arena = wd.arenas[match.mapId]
    if arena == nil then
        return
    end
    resetArenaInteractiveProps(arena)

    local mirrorRoll: { string }? = nil
    if match.mode.id == "mirror_matchup" then
        local prim = WeaponConfig.GetBySlot("Primary")
        local sec = WeaponConfig.GetBySlot("Secondary")
        local mel = WeaponConfig.GetBySlot("Melee")
        local utl = WeaponConfig.GetBySlot("Utility")
        mirrorRoll = {
            prim[math.random(1, #prim)].id,
            sec[math.random(1, #sec)].id,
            mel[math.random(1, #mel)].id,
            utl[math.random(1, #utl)].id,
        }
    end

    local teamCounters: { [number]: number } = {}
    for _, player in getMatchPlayerList(match) do
        local team = match.teamsByPlayer[player] or 1
        teamCounters[team] = (teamCounters[team] or 0) + 1
        local idx = teamCounters[team]

        local spawnList = arena.teamASpawns
        if match.mode.id == "ffa" or match.mode.id == "gun_game" then
            spawnList = if #arena.ffaSpawns > 0 then arena.ffaSpawns else arena.teamASpawns
        elseif team == 2 and #arena.teamBSpawns > 0 then
            spawnList = arena.teamBSpawns
        elseif team == 3 and #arena.teamCSpawns > 0 then
            spawnList = arena.teamCSpawns
        end
        if #spawnList > 0 then
            local sp = spawnList[((idx - 1) % #spawnList) + 1]
            teleportPlayerToCFrame(player, sp.CFrame)
        end

        local loadout, hp = getModeLoadoutForRound(match, player, mirrorRoll)
        match.aliveByPlayer[player] = true
        Remotes.Get("SpectateUpdate"):FireClient(player, { active = false })
        CombatService.ResetPlayerForRound(player, loadout, hp)
    end
end

local function checkRoundWinner(match: ActiveMatch): number?
    if match.mode.isArcade and match.mode.pointsToWin > 0 then
        for t, s in match.scoresByTeam do
            if s >= match.mode.pointsToWin then
                return t
            end
        end
        return nil
    end

    local aliveTeams: { [number]: boolean } = {}
    local aliveTeamCount = 0
    local lastAliveTeam: number? = nil
    for _, p in getMatchPlayerList(match) do
        if match.aliveByPlayer[p] then
            local t = match.teamsByPlayer[p] or 1
            if not aliveTeams[t] then
                aliveTeams[t] = true
                aliveTeamCount += 1
                lastAliveTeam = t
            end
        end
    end
    if match.hasBotOpponent and match.botTarget ~= nil and not match.botTarget.dead then
        local botTeam = match.botTarget.team
        if not aliveTeams[botTeam] then
            aliveTeams[botTeam] = true
            aliveTeamCount += 1
            lastAliveTeam = botTeam
        end
    end
    if aliveTeamCount == 1 then
        return lastAliveTeam
    elseif aliveTeamCount == 0 then
        return 1
    end
    return nil
end

local function finishMatch(match: ActiveMatch, winningTeam: number): ()
    match.phase = "MatchEnd"
    match.phaseEndsAt = os.clock() + GameConfig.MATCH_END_RETURN_SEC

    local isStreakEligible = not match.mode.isArcade and match.mode.teamCount >= 2 and match.mode.id ~= "play_solo"
    local teamAvgElo: { [number]: number } = {}
    local teamCounts: { [number]: number } = {}
    for _, p in getMatchPlayerList(match) do
        local prof = DataService.GetProfile(p)
        local t = match.teamsByPlayer[p] or 1
        teamAvgElo[t] = (teamAvgElo[t] or 0) + (if prof ~= nil then prof.elo else RankedConfig.STARTING_ELO)
        teamCounts[t] = (teamCounts[t] or 0) + 1
    end
    for t, sum in teamAvgElo do
        teamAvgElo[t] = sum / math.max(1, teamCounts[t] or 1)
    end

    for _, p in getMatchPlayerList(match) do
        local t = match.teamsByPlayer[p] or 1
        local won = t == winningTeam
        local roundsWon = match.scoresByTeam[t] or 0
        local endedBigStreak = DataService.RecordDuelOutcome(
            p,
            won,
            roundsWon,
            match.mapId,
            isStreakEligible,
            match.mode.isRanked
        )
        if match.mode.isRanked then
            local oppTeam = if t == 1 then 2 else 1
            DataService.ApplyRankedEloChange(p, won, teamAvgElo[oppTeam] or RankedConfig.STARTING_ELO)
        end
        if endedBigStreak ~= nil then
            Remotes.Get("StreakAnnouncement"):FireAllClients(
                `{p.DisplayName}'s {endedBigStreak} Win Streak has ended!`,
                GameConfig.WIN_STREAK_END_COLOR_HEX
            )
        end
        Remotes.Get("RoundBanner"):FireClient(p, {
            title = if won then "VICTORY" else "DEFEAT",
            subtitle = `{match.mode.displayName} • {match.mapId}`,
            accentHex = if won then GameConfig.PALETTE.healthGreen else GameConfig.PALETTE.healthLowRed,
            durationSec = GameConfig.MATCH_END_RETURN_SEC,
        })
    end

    broadcastMatchState(match)
end

local function onPlayerEliminated(
    match: ActiveMatch,
    killer: Player?,
    victim: Player,
    weaponId: string,
    isHeadshot: boolean,
    assistPlayer: Player?
): ()
    if match.phase ~= "Combat" then
        return
    end
    match.aliveByPlayer[victim] = false

    if killer ~= nil and killer ~= victim then
        match.killsByPlayer[killer] = (match.killsByPlayer[killer] or 0) + 1
        DataService.RecordElimination(killer, weaponId, isHeadshot)
    end
    if assistPlayer ~= nil and assistPlayer ~= killer and assistPlayer ~= victim then
        match.assistsByPlayer[assistPlayer] = (match.assistsByPlayer[assistPlayer] or 0) + 1
    end

    Remotes.Get("KillfeedEvent"):FireAllClients({
        killerUserId = if killer ~= nil then killer.UserId elseif match.hasBotOpponent then -1 else 0,
        killerName = if killer ~= nil then killer.DisplayName elseif match.hasBotOpponent then match.botName else "Hazard",
        victimUserId = victim.UserId,
        victimName = victim.DisplayName,
        weaponId = weaponId,
        isHeadshot = isHeadshot,
        isWallbang = false,
        isAssist = assistPlayer ~= nil,
    })
    if killer == nil and match.hasBotOpponent then
        match.botKills += 1
    end

    if match.mode.id == "tdm" or match.mode.id == "ffa" then
        if killer ~= nil and killer ~= victim then
            local kTeam = match.teamsByPlayer[killer] or 1
            match.scoresByTeam[kTeam] = (match.scoresByTeam[kTeam] or 0) + 2
        end
        if assistPlayer ~= nil then
            local aTeam = match.teamsByPlayer[assistPlayer] or 1
            match.scoresByTeam[aTeam] = (match.scoresByTeam[aTeam] or 0) + 1
        end
        -- Arcade auto-respawn
        task.delay(2.5, function()
            if currentMatch == match and match.phase == "Combat" and victim.Parent ~= nil then
                local wd = worldDataRef
                local arena = if wd ~= nil then wd.arenas[match.mapId] else nil
                if arena ~= nil and #arena.teamASpawns > 0 then
                    local pool = if #arena.ffaSpawns > 0 then arena.ffaSpawns else arena.teamASpawns
                    teleportPlayerToCFrame(victim, pool[math.random(1, #pool)].CFrame)
                end
                match.aliveByPlayer[victim] = true
                CombatService.ResetPlayerForRound(victim, nil, match.mode.maxHealth)
            end
        end)
    elseif match.mode.id == "gun_game" then
        if killer ~= nil and killer ~= victim then
            local nextStep = (match.gunGameStepByPlayer[killer] or 1) + 1
            match.gunGameStepByPlayer[killer] = nextStep
            local kTeam = match.teamsByPlayer[killer] or 1
            match.scoresByTeam[kTeam] = nextStep - 1
            if nextStep > #WeaponConfig.GUN_GAME_LADDER then
                finishMatch(match, kTeam)
                return
            end
            local gunLoadout, hp = getModeLoadoutForRound(match, killer, nil)
            CombatService.ResetPlayerForRound(killer, gunLoadout, hp)
        end
        task.delay(2.0, function()
            if currentMatch == match and match.phase == "Combat" and victim.Parent ~= nil then
                local wd = worldDataRef
                local arena = if wd ~= nil then wd.arenas[match.mapId] else nil
                if arena ~= nil and #arena.ffaSpawns > 0 then
                    teleportPlayerToCFrame(victim, arena.ffaSpawns[math.random(1, #arena.ffaSpawns)].CFrame)
                end
                match.aliveByPlayer[victim] = true
                local lOut, hp = getModeLoadoutForRound(match, victim, nil)
                CombatService.ResetPlayerForRound(victim, lOut, hp)
            end
        end)
    else
        -- Put eliminated teammate into Spectate POV if any ally remains alive
        local vTeam = match.teamsByPlayer[victim] or 1
        for _, p in getMatchPlayerList(match) do
            if p ~= victim and match.teamsByPlayer[p] == vTeam and match.aliveByPlayer[p] then
                Remotes.Get("SpectateUpdate"):FireClient(victim, {
                    active = true,
                    targetUserId = p.UserId,
                    mode = "Ally",
                })
                break
            end
        end
    end

    local winner = checkRoundWinner(match)
    if winner ~= nil then
        CombatService.SetCombatAllowed(false)
        if match.mode.isArcade and match.mode.pointsToWin > 0 then
            finishMatch(match, winner)
            return
        end
        match.scoresByTeam[winner] = (match.scoresByTeam[winner] or 0) + 1
        if match.scoresByTeam[winner] >= match.mode.roundsToWin then
            finishMatch(match, winner)
        else
            match.phase = "RoundEnd"
            match.phaseEndsAt = os.clock() + GameConfig.ROUND_END_INTERMISSION_SEC
            local maxScore = 0
            local tiedTop = true
            for _, sc in match.scoresByTeam do
                if sc > maxScore then
                    maxScore = sc
                end
            end
            for _, sc in match.scoresByTeam do
                if sc ~= maxScore then
                    tiedTop = false
                end
            end
            match.isMatchPoint = maxScore >= (match.mode.roundsToWin - 1)
            match.isSuddenDeath = match.isMatchPoint and tiedTop
            Remotes.Get("RoundBanner"):FireAllClients({
                title = if match.isSuddenDeath then "SUDDEN DEATH" elseif match.isMatchPoint then "MATCH POINT" else `ROUND {match.roundNumber} COMPLETE`,
                subtitle = if winner == 2 and match.hasBotOpponent then `{match.botName} wins the round` else `Team {winner} wins the round`,
                accentHex = if match.isSuddenDeath then GameConfig.PALETTE.healthLowRed else GameConfig.PALETTE.keysGold,
                durationSec = GameConfig.ROUND_END_INTERMISSION_SEC,
            })
            broadcastMatchState(match)
        end
    end
end

local function onBotEliminated(
    match: ActiveMatch,
    killer: Player?,
    weaponId: string,
    isHeadshot: boolean
): ()
    if match.phase ~= "Combat" then
        return
    end
    if killer ~= nil then
        match.killsByPlayer[killer] = (match.killsByPlayer[killer] or 0) + 1
        DataService.RecordElimination(killer, weaponId, isHeadshot)
    end
    Remotes.Get("KillfeedEvent"):FireAllClients({
        killerUserId = if killer ~= nil then killer.UserId else 0,
        killerName = if killer ~= nil then killer.DisplayName else "Player",
        victimUserId = -1,
        victimName = match.botName,
        weaponId = weaponId,
        isHeadshot = isHeadshot,
        isWallbang = false,
        isAssist = false,
    })

    if match.botTarget ~= nil and match.botTarget.model.Parent ~= nil then
        for _, desc in match.botTarget.model:GetDescendants() do
            if desc:IsA("BasePart") then
                desc.Transparency = 1
                desc.CanCollide = false
                desc.CanQuery = false
            end
        end
    end

    local winner = checkRoundWinner(match)
    if winner ~= nil then
        CombatService.SetCombatAllowed(false)
        match.scoresByTeam[winner] = (match.scoresByTeam[winner] or 0) + 1
        if match.scoresByTeam[winner] >= match.mode.roundsToWin then
            finishMatch(match, winner)
        else
            match.phase = "RoundEnd"
            match.phaseEndsAt = os.clock() + GameConfig.ROUND_END_INTERMISSION_SEC
            local maxScore = 0
            local tiedTop = true
            for _, sc in match.scoresByTeam do
                if sc > maxScore then
                    maxScore = sc
                end
            end
            for _, sc in match.scoresByTeam do
                if sc ~= maxScore then
                    tiedTop = false
                end
            end
            match.isMatchPoint = maxScore >= (match.mode.roundsToWin - 1)
            match.isSuddenDeath = match.isMatchPoint and tiedTop
            Remotes.Get("RoundBanner"):FireAllClients({
                title = if match.isSuddenDeath then "SUDDEN DEATH" elseif match.isMatchPoint then "MATCH POINT" else `ROUND {match.roundNumber} COMPLETE`,
                subtitle = `Team {winner} wins the round`,
                accentHex = if match.isSuddenDeath then GameConfig.PALETTE.healthLowRed else GameConfig.PALETTE.keysGold,
                durationSec = GameConfig.ROUND_END_INTERMISSION_SEC,
            })
            broadcastMatchState(match)
        end
    end
end

local function spawnDuelBotForRound(match: ActiveMatch): ()
    destroyDuelBot(match)
    if not match.hasBotOpponent then
        return
    end
    local wd = worldDataRef
    if wd == nil then
        return
    end
    local arena = wd.arenas[match.mapId]
    if arena == nil then
        return
    end
    local spawnList = if #arena.teamBSpawns > 0 then arena.teamBSpawns else arena.teamASpawns
    if #spawnList == 0 then
        return
    end
    local spawnCf = spawnList[1].CFrame + Vector3.new(0, 0.2, 0)
    local maxHp = if match.mode.id == "swift_standoff" then GameConfig.SWIFT_STANDOFF_HP else match.mode.maxHealth
    local botWeaponId = if match.mode.id == "bunny_sniping"
        then "sniper"
        elseif match.mode.id == "swift_standoff" then "revolver"
        else "assault_rifle"

    local botModel, botHum, botRoot = MapKit.BuildBlockyNpc(
        arena.folder,
        spawnCf,
        "RivalsDuelBot",
        MapKit.COL.ENEMY_RED,
        Color3.fromRGB(240, 206, 178),
        MapKit.COL.SLATE_DARK,
        maxHp,
        nil
    )
    botModel:SetAttribute("Team", 2)
    botModel:SetAttribute("BotName", match.botName)
    CollectionService:AddTag(botModel, "RivalsDuelBot")

    -- Equip visible 3D world weapon rigidly inside bot model
    local rightArm = botModel:FindFirstChild("RightArm")
    if rightArm ~= nil and rightArm:IsA("BasePart") then
        local wm = WeaponModels.BuildWorldModel(botWeaponId, nil, nil, nil)
        wm.Name = "BotWeapon"
        wm:PivotTo(rightArm.CFrame * CFrame.new(0, -0.55, -0.65) * CFrame.Angles(math.rad(-8), 0, 0))
        for _, desc in wm:GetDescendants() do
            if desc:IsA("BasePart") then
                desc.Anchored = true
                desc.CanCollide = false
                desc.CanQuery = false
            end
        end
        wm.Parent = botModel
    end

    local headInst = botModel:FindFirstChild("Head")
    local headPart = if headInst ~= nil and headInst:IsA("BasePart") then headInst else botRoot
    local hpLbl = MapKit.AddBillboard(botRoot, `{match.botName} • {maxHp} HP`, MapKit.COL.ENEMY_RED, 4.4)

    local target: CombatService.DuelBotTarget = {
        id = "bot_1",
        name = match.botName,
        team = 2,
        model = botModel,
        humanoid = botHum,
        rootPart = botRoot,
        headPart = headPart,
        hpLabel = hpLbl,
        hp = maxHp,
        maxHp = maxHp,
        dead = false,
        frozenUntil = 0,
        slowUntil = 0,
        burnUntil = 0,
        burnDps = 0,
        burnAttacker = nil,
        blindUntil = 0,
        weaponId = botWeaponId,
        onEliminated = function(killer, wId, isHs)
            onBotEliminated(match, killer, wId, isHs)
        end,
    }
    match.botTarget = target
    match.botMag = 16
    match.botReloadUntil = 0
    match.botNextFireAt = os.clock() + 0.65
    match.botNextStrafeAt = os.clock() + 1.2
    match.botStrafeSign = if math.random() < 0.5 then -1 else 1
    CombatService.RegisterDuelBot(target)
end

local function stepDuelBotAI(match: ActiveMatch, dt: number, now: number): ()
    local bot = match.botTarget
    if bot == nil or bot.dead or bot.model.Parent == nil then
        return
    end
    if now < bot.frozenUntil then
        return
    end

    -- Locate nearest alive human opponent
    local targetPlayer: Player? = nil
    local targetRoot: BasePart? = nil
    local targetHead: BasePart? = nil
    local bestDist = math.huge
    for _, plr in getMatchPlayerList(match) do
        if match.aliveByPlayer[plr] and plr.Character ~= nil then
            local r = plr.Character:FindFirstChild("HumanoidRootPart")
            if r ~= nil and r:IsA("BasePart") then
                local d = (r.Position - bot.rootPart.Position).Magnitude
                if d < bestDist then
                    bestDist = d
                    targetPlayer = plr
                    targetRoot = r
                    local h = plr.Character:FindFirstChild("Head")
                    targetHead = if h ~= nil and h:IsA("BasePart") then h else r
                end
            end
        end
    end
    if targetPlayer == nil or targetRoot == nil or targetHead == nil then
        return
    end

    local curPos = bot.rootPart.Position
    local toTarget = Vector3.new(targetRoot.Position.X - curPos.X, 0, targetRoot.Position.Z - curPos.Z)
    local flatDist = toTarget.Magnitude
    local flatDir = if flatDist > 0.1 then toTarget / flatDist else Vector3.zAxis

    if now >= match.botNextStrafeAt then
        match.botNextStrafeAt = now + 0.9 + math.random() * 1.1
        match.botStrafeSign = -match.botStrafeSign
    end

    local rightVec = Vector3.new(-flatDir.Z, 0, flatDir.X)
    local moveVec = rightVec * match.botStrafeSign * 0.85
    if flatDist > 52 then
        moveVec += flatDir * 0.95
    elseif flatDist < 22 then
        moveVec -= flatDir * 0.65
    else
        moveVec += flatDir * 0.2
    end
    if moveVec.Magnitude > 0.05 then
        moveVec = moveVec.Unit
    end

    local speed = if now < bot.slowUntil then 9.5 else 18.5
    local stepVec = moveVec * (speed * dt)

    local exclude: { Instance } = { bot.model }
    if targetPlayer.Character ~= nil then
        table.insert(exclude, targetPlayer.Character)
    end
    botRayParams.FilterDescendantsInstances = exclude

    -- Obstacle check ahead so bot never clips through walls
    if stepVec.Magnitude > 0.01 then
        local wallHit = Workspace:Raycast(curPos, stepVec.Unit * (stepVec.Magnitude + 2.2), botRayParams)
        if wallHit ~= nil then
            match.botStrafeSign = -match.botStrafeSign
            stepVec = Vector3.zero
        end
    end

    local nextXZ = Vector3.new(curPos.X + stepVec.X, curPos.Y, curPos.Z + stepVec.Z)
    local floorHit = Workspace:Raycast(nextXZ + Vector3.new(0, 4.5, 0), Vector3.new(0, -14, 0), botRayParams)
    local groundY = if floorHit ~= nil then floorHit.Position.Y + 3.0 else curPos.Y
    local hopOffset = math.max(0, math.sin(now * 2.4) - 0.72) * 3.8
    local nextPos = Vector3.new(nextXZ.X, groundY + hopOffset, nextXZ.Z)

    local lookGoal = Vector3.new(targetRoot.Position.X, nextPos.Y, targetRoot.Position.Z)
    if (lookGoal - nextPos).Magnitude > 0.1 then
        bot.model:PivotTo(CFrame.lookAt(nextPos, lookGoal))
    end

    -- Firing logic (fair telegraphed bursts with LOS check + reload pauses)
    if now < bot.blindUntil or now < match.botReloadUntil or now < match.botNextFireAt then
        return
    end
    local shootOrigin = bot.headPart.Position + flatDir * 0.6
    local aimTarget = targetHead.Position - Vector3.new(0, 0.55, 0)
    local aimDelta = aimTarget - shootOrigin
    local aimDist = aimDelta.Magnitude
    if aimDist < 0.5 or aimDist > 260 then
        return
    end
    local losHit = Workspace:Raycast(shootOrigin, aimDelta, botRayParams)
    if losHit ~= nil then
        return
    end

    local wSpec = WeaponConfig.GetOrError(bot.weaponId)
    local botCadence = if bot.weaponId == "sniper" then 1.85 elseif bot.weaponId == "revolver" then 0.85 else 0.34
    match.botNextFireAt = now + botCadence + math.random() * 0.12
    match.botMag -= 1
    if match.botMag <= 0 then
        match.botMag = 16
        match.botReloadUntil = now + 1.65
    end

    local spreadDeg = if bot.weaponId == "sniper" then 2.6 else 4.2
    local shotDir = CombatMath.ApplySpreadToDirection(aimDelta.Unit, spreadDeg, math.floor(now * 10000))
    local endPos = shootOrigin + shotDir * math.min(aimDist + 6, 220)
    local targetVel = Vector3.new(targetRoot.AssemblyLinearVelocity.X, 0, targetRoot.AssemblyLinearVelocity.Z).Magnitude
    local hitChance = math.clamp(0.46 - (targetVel * 0.008) - (aimDist * 0.0012), 0.12, 0.52)
    local hitPlayer = math.random() < hitChance
    if hitPlayer then
        local isHs = math.random() < 0.16
        local dmg = CombatMath.ComputeDropoffDamage(wSpec, aimDist, isHs) * 0.72
        endPos = if isHs then targetHead.Position else targetRoot.Position
        CombatService.ApplyBotDamageToPlayer(bot, targetPlayer, wSpec, dmg, isHs, endPos)
    end
    Remotes.Get("WeaponFx"):FireAllClients(-1, wSpec.id, shootOrigin, endPos, -shotDir, hitPlayer, false, false)
end

local function startRoundCountdown(match: ActiveMatch): ()
    CombatService.ClearDeployablesForRound()
    CombatService.SetCombatAllowed(false)
    table.clear(match.readyPlayers)
    if applyMapLightingCb ~= nil then
        applyMapLightingCb(match.mapId)
    end
    spawnPlayersInArena(match)
    spawnDuelBotForRound(match)

    local wd = worldDataRef
    if wd ~= nil then
        local arena = wd.arenas[match.mapId]
        if arena ~= nil then
            setArenaBarriers(arena, true)
        end
    end

    match.phase = "RoundCountdown"
    match.phaseEndsAt = os.clock() + 2.5
    match.countdownLastSec = 3
    Remotes.Get("RoundBanner"):FireAllClients({
        title = `ROUND {match.roundNumber}`,
        subtitle = "GET READY — 3...",
        accentHex = GameConfig.PALETTE.keysGold,
        durationSec = 1.0,
    })
    broadcastMatchState(match)
end

local function startCombatPhase(match: ActiveMatch): ()
    local wd = worldDataRef
    if wd ~= nil then
        local arena = wd.arenas[match.mapId]
        if arena ~= nil then
            setArenaBarriers(arena, false)
        end
    end
    match.phase = "Combat"
    match.phaseEndsAt = os.clock() + match.mode.roundTimerSec
    CombatService.SetCombatAllowed(true)
    local mapDef = MapRegistry.Get(match.mapId)
    Remotes.Get("RoundBanner"):FireAllClients({
        title = "FIGHT!",
        subtitle = if mapDef ~= nil then mapDef.name else match.mapId,
        accentHex = GameConfig.PALETTE.healthGreen,
        durationSec = 1.25,
    })
    broadcastMatchState(match)
end

local function startMatch(queueId: string, participants: { Player }, withBotOpponent: boolean?): ()
    local mode = GameConfig.GetQueue(queueId)
    if mode == nil or currentMatch ~= nil or #participants == 0 then
        return
    end
    local useBot = withBotOpponent == true or (queueId == "play_solo" and #participants == 1)

    local candidateMaps = MapRegistry.GetMapsForMode(if useBot then "1v1" else mode.displayName)
    local proposed: { string } = {}
    for i = 1, math.min(3, #candidateMaps) do
        table.insert(proposed, candidateMaps[i].id)
    end
    if #proposed == 0 then
        table.insert(proposed, "arena")
    end

    local effectiveTeamCount = if useBot then 2 else math.max(1, mode.teamCount)
    local teamsByPlayer: { [Player]: number } = {}
    local scoresByTeam: { number } = {}
    for t = 1, effectiveTeamCount do
        scoresByTeam[t] = 0
    end
    for idx, p in participants do
        local team = if useBot or effectiveTeamCount <= 1
            then 1
            else ((idx - 1) % effectiveTeamCount) + 1
        teamsByPlayer[p] = team
        playerQueueId[p] = nil
    end

    local bannedWeapons: { [string]: boolean } = {}
    if mode.id == "tdm" or mode.id == "ffa" or mode.id == "gun_game" then
        for wId in WeaponConfig.ARCADE_BANNED_WEAPONS do
            bannedWeapons[wId] = true
        end
    end

    local match: ActiveMatch = {
        matchId = `m_{math.floor(os.clock() * 1000)}`,
        mode = mode,
        phase = "MapVote",
        phaseEndsAt = os.clock() + 8,
        mapId = mode.forcedMap or proposed[1],
        teamsByPlayer = teamsByPlayer,
        scoresByTeam = scoresByTeam,
        aliveByPlayer = {},
        killsByPlayer = {},
        assistsByPlayer = {},
        gunGameStepByPlayer = {},
        proposedMaps = proposed,
        mapVotes = {},
        bannedMaps = {},
        bannedWeapons = bannedWeapons,
        mapBansByTeam = { [1] = 0, [2] = 0 },
        weaponBansByTeam = { [1] = 0, [2] = 0 },
        bannedWeaponCount = 0,
        banTurnTeam = 1,
        roundNumber = 1,
        isSuddenDeath = false,
        isMatchPoint = false,
        hasBotOpponent = useBot,
        botName = "RIVALS Bot",
        botTarget = nil,
        botKills = 0,
        botNextFireAt = 0,
        botStrafeSign = 1,
        botNextStrafeAt = 0,
        botMag = 16,
        botReloadUntil = 0,
        readyPlayers = {},
        countdownLastSec = 3,
    }
    for _, p in participants do
        match.gunGameStepByPlayer[p] = 1
    end
    currentMatch = match

    CombatService.SetActiveMatchContext({
        matchId = match.matchId,
        modeId = mode.id :: string,
        isRanked = mode.isRanked,
        isShieldSurge = mode.id == "shield_surge",
        isBeginner2v2 = mode.id == "beginner_2v2",
        isCombatAllowed = false,
        maxHealth = mode.maxHealth,
        teamsByPlayer = match.teamsByPlayer,
        bannedWeapons = match.bannedWeapons,
        maxSwaps = if mode.isRanked then RankedConfig.MAX_LOADOUT_SWAPS_PER_DUEL else 99,
        onElimination = function(killer, victim, wId, isHs, assist)
            onPlayerEliminated(match, killer, victim, wId, isHs, assist)
        end,
        onRangeTargetHit = nil,
    })

    if mode.forcedMap ~= nil then
        match.phase = "LoadoutPick"
        match.phaseEndsAt = os.clock() + GameConfig.LOADOUT_PICK_SEC
    elseif mode.isRanked then
        match.phase = "RankedBan"
        match.phaseEndsAt = os.clock() + 14
        for _, p in participants do
            Remotes.Get("RankedBanState"):FireClient(p, {
                proposedMaps = match.proposedMaps,
                bannedMaps = match.bannedMaps,
                bannedWeapons = match.bannedWeapons,
                activeTeam = match.banTurnTeam,
                phaseEndsAt = match.phaseEndsAt,
            })
        end
    else
        match.phase = "MapVote"
        match.phaseEndsAt = os.clock() + 8
        for _, p in participants do
            Remotes.Get("MapVoteState"):FireClient(p, {
                candidates = match.proposedMaps,
                counts = {},
                chosenMap = nil,
            })
        end
    end

    broadcastQueueState()
    broadcastMatchState(match)
end

local function handleQueueJoin(player: Player, rawQueueId: unknown): ()
    if typeof(rawQueueId) ~= "string" then
        return
    end
    local cfg = GameConfig.GetQueue(rawQueueId)
    if cfg == nil then
        return
    end
    if currentMatch ~= nil then
        return
    end

    -- Instant solo/lobby Shooting Range teleport (zero 8-player deadlock)
    if rawQueueId == "shooting_range" then
        local prevId = playerQueueId[player]
        if prevId ~= nil and queues[prevId] ~= nil then
            local idx = table.find(queues[prevId], player)
            if idx ~= nil then
                table.remove(queues[prevId], idx)
            end
        end
        playerQueueId[player] = nil
        broadcastQueueState()
        local lob = MapRegistry.Lobby.originOffset
        teleportPlayerToCFrame(player, CFrame.new(lob.X, lob.Y + 3.2, lob.Z - 34))
        CombatService.ResetPlayerForRound(player, nil, GameConfig.DUEL_MAX_HEALTH)
        Remotes.Get("RoundBanner"):FireClient(player, {
            title = "SHOOTING RANGE",
            subtitle = "Shoot dummies or press [Q] near Trash Cans to try any weapon",
            accentHex = GameConfig.PALETTE.allyCyan,
            durationSec = 3.2,
        })
        return
    end

    if cfg.isRanked then
        local ok, reason = DataService.CheckRankedEligibility(player)
        if not ok then
            Remotes.Get("RoundBanner"):FireClient(player, {
                title = "RANKED LOCKED",
                subtitle = reason or "Ineligible",
                accentHex = GameConfig.PALETTE.rankedPurple,
                durationSec = 3,
            })
            return
        end
        local prof = DataService.GetProfile(player)
        if prof ~= nil and prof.elo >= RankedConfig.NEMESIS_MIN_ELO and rawQueueId ~= "ranked_3v3" then
            Remotes.Get("RoundBanner"):FireClient(player, {
                title = "NEMESIS+ LOCK",
                subtitle = "Nemesis+ players must queue Ranked 3v3",
                accentHex = GameConfig.PALETTE.rankedPurple,
                durationSec = 3,
            })
            return
        end
    end

    -- Remove from any previous queue first
    local prevId = playerQueueId[player]
    if prevId ~= nil and queues[prevId] ~= nil then
        local idx = table.find(queues[prevId], player)
        if idx ~= nil then
            table.remove(queues[prevId], idx)
        end
    end

    if queues[rawQueueId] == nil then
        queues[rawQueueId] = {}
    end
    table.insert(queues[rawQueueId], player)
    playerQueueId[player] = rawQueueId
    broadcastQueueState()

    local soloBotEligible = #Players:GetPlayers() == 1 and SOLO_BOT_DUEL_MODES[rawQueueId] == true
    local requiredPlayers = math.max(1, cfg.teamCount * cfg.playersPerTeam)
    if rawQueueId == "play_solo" or soloBotEligible then
        local idx = table.find(queues[rawQueueId], player)
        if idx ~= nil then
            table.remove(queues[rawQueueId], idx)
        end
        startMatch(rawQueueId, { player }, true)
    elseif #queues[rawQueueId] >= requiredPlayers then
        local batch: { Player } = {}
        for _ = 1, math.min(requiredPlayers, #queues[rawQueueId]) do
            local p = table.remove(queues[rawQueueId], 1)
            if p ~= nil then
                table.insert(batch, p)
            end
        end
        startMatch(rawQueueId, batch, false)
    end
end

local function handleQueueLeave(player: Player): ()
    local qId = playerQueueId[player]
    if qId ~= nil and queues[qId] ~= nil then
        local idx = table.find(queues[qId], player)
        if idx ~= nil then
            table.remove(queues[qId], idx)
        end
    end
    playerQueueId[player] = nil
    broadcastQueueState()
end

local function handleMapVote(player: Player, rawMapId: unknown): ()
    if typeof(rawMapId) ~= "string" then
        return
    end
    local match = currentMatch
    if match == nil or match.phase ~= "MapVote" or match.teamsByPlayer[player] == nil then
        return
    end
    if table.find(match.proposedMaps, rawMapId) ~= nil then
        match.mapVotes[player] = rawMapId
        local tally: { [string]: number } = {}
        local votedCount = 0
        for _, m in match.mapVotes do
            tally[m] = (tally[m] or 0) + 1
            votedCount += 1
        end
        local playersInMatch = getMatchPlayerList(match)
        if votedCount >= #playersInMatch then
            match.phaseEndsAt = math.min(match.phaseEndsAt, os.clock() + 0.6)
        end
        for _, p in playersInMatch do
            Remotes.Get("MapVoteState"):FireClient(p, {
                candidates = match.proposedMaps,
                counts = tally,
                chosenMap = nil,
            })
        end
    end
end

local FIXED_LOADOUT_MODES: { [string]: boolean } = {
    gun_game = true,
    default_duel = true,
    spleef = true,
    juggernaut = true,
    swift_standoff = true,
    mirror_matchup = true,
    rivals_rng = true,
}

local function handleRankedBan(player: Player, rawKind: unknown, rawId: unknown): ()
    if typeof(rawKind) ~= "string" or typeof(rawId) ~= "string" then
        return
    end
    local match = currentMatch
    if match == nil or match.phase ~= "RankedBan" then
        return
    end
    local pTeam = match.teamsByPlayer[player]
    if pTeam == nil or pTeam ~= match.banTurnTeam then
        return
    end

    local banApplied = false
    if rawKind == "Map" then
        local teamMaps = match.mapBansByTeam[pTeam] or 0
        if
            teamMaps < RankedConfig.MAP_BANS_PER_TEAM
            and #match.bannedMaps < 2
            and table.find(match.proposedMaps, rawId) ~= nil
            and table.find(match.bannedMaps, rawId) == nil
        then
            table.insert(match.bannedMaps, rawId)
            match.mapBansByTeam[pTeam] = teamMaps + 1
            banApplied = true
        end
    elseif rawKind == "Weapon" then
        local teamWeps = match.weaponBansByTeam[pTeam] or 0
        if teamWeps < RankedConfig.WEAPON_BANS_PER_TEAM and match.bannedWeaponCount < 4 and not match.bannedWeapons[rawId] then
            local spec = WeaponConfig.Get(rawId)
            if spec ~= nil then
                local ownedCounts: { number } = {}
                for _, p in getMatchPlayerList(match) do
                    local prof = DataService.GetProfile(p)
                    local count = 0
                    if prof ~= nil then
                        for wId, owned in prof.ownedWeapons do
                            local ws = WeaponConfig.Get(wId)
                            if owned and ws ~= nil and ws.slot == spec.slot then
                                count += 1
                            end
                        end
                    end
                    table.insert(ownedCounts, count)
                end
                if RankedConfig.IsWeaponBannable(rawId, ownedCounts) then
                    match.bannedWeapons[rawId] = true
                    match.weaponBansByTeam[pTeam] = teamWeps + 1
                    match.bannedWeaponCount += 1
                    banApplied = true
                end
            end
        end
    end

    if not banApplied then
        return
    end

    local otherTeam = if pTeam == 1 then 2 else 1
    local otherNeedsMap = (match.mapBansByTeam[otherTeam] or 0) < RankedConfig.MAP_BANS_PER_TEAM
    local otherNeedsWep = (match.weaponBansByTeam[otherTeam] or 0) < RankedConfig.WEAPON_BANS_PER_TEAM
    if otherNeedsMap or otherNeedsWep then
        match.banTurnTeam = otherTeam
    end

    for _, p in getMatchPlayerList(match) do
        Remotes.Get("RankedBanState"):FireClient(p, {
            proposedMaps = match.proposedMaps,
            bannedMaps = match.bannedMaps,
            bannedWeapons = match.bannedWeapons,
            activeTeam = match.banTurnTeam,
            phaseEndsAt = match.phaseEndsAt,
        })
    end
end

local function handleLoadoutSubmit(player: Player, rawSlot: unknown, rawWeaponId: unknown): ()
    if typeof(rawSlot) ~= "number" or rawSlot ~= rawSlot or math.abs(rawSlot) == math.huge or typeof(rawWeaponId) ~= "string" then
        return
    end
    local slot = math.floor(rawSlot)
    local match = currentMatch
    if match ~= nil and match.teamsByPlayer[player] ~= nil then
        if match.phase ~= "LoadoutPick" then
            return
        end
        if slot == 0 and rawWeaponId == "READY" then
            match.readyPlayers[player] = true
            local allReady = true
            for _, p in getMatchPlayerList(match) do
                if not match.readyPlayers[p] then
                    allReady = false
                    break
                end
            end
            if allReady then
                match.phaseEndsAt = os.clock()
            end
            return
        end
        if FIXED_LOADOUT_MODES[match.mode.id] then
            return
        end
        if match.mode.id == "bunny_sniping" and not WeaponConfig.BUNNY_SNIPING_ALLOWED[rawWeaponId] then
            return
        end
        CombatService.SwapLoadoutWeapon(player, slot, rawWeaponId)
    else
        DataService.SetLoadoutSlot(player, slot, rawWeaponId, false)
    end
end

local function stepArenaHazards(match: ActiveMatch, now: number): ()
    local wd = worldDataRef
    if wd == nil then
        return
    end
    local arena = wd.arenas[match.mapId]
    if arena == nil then
        return
    end

    for _, player in getMatchPlayerList(match) do
        if not match.aliveByPlayer[player] then
            continue
        end
        local char = player.Character
        local root = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
        if root == nil or not root:IsA("BasePart") then
            continue
        end
        local pos = root.Position
        local lastAt = lastHazardHitAt[player] or 0

        for _, water in arena.hazardWater do
            local delta = water.CFrame:PointToObjectSpace(pos)
            if math.abs(delta.X) <= water.Size.X * 0.5 and math.abs(delta.Z) <= water.Size.Z * 0.5 and pos.Y <= water.Position.Y + water.Size.Y * 0.5 + 1.5 then
                CombatService.ApplyHitDamage(player, player, WeaponConfig.GetOrError("fists"), 9999, false, pos, true, true)
                break
            end
        end

        for _, lava in arena.bounceLavas do
            if now - lastAt >= 0.45 then
                local delta = lava.CFrame:PointToObjectSpace(pos)
                if math.abs(delta.X) <= lava.Size.X * 0.5 and math.abs(delta.Z) <= lava.Size.Z * 0.5 and math.abs(pos.Y - lava.Position.Y) <= 4.5 then
                    lastHazardHitAt[player] = now
                    CombatService.ApplyHitDamage(player, player, WeaponConfig.GetOrError("molotov"), 25, false, pos, true, true)
                    CombatService.ApplyBlastImpulseToPlayer(player, Vector3.new(0, 82, 0))
                    break
                end
            end
        end

        for _, tramp in arena.trampolines do
            if now - lastAt >= 0.35 then
                local delta = tramp.CFrame:PointToObjectSpace(pos)
                if math.abs(delta.X) <= tramp.Size.X * 0.5 and math.abs(delta.Z) <= tramp.Size.Z * 0.5 and math.abs(pos.Y - tramp.Position.Y) <= 4.0 then
                    lastHazardHitAt[player] = now
                    CombatService.ApplyBlastImpulseToPlayer(player, Vector3.new(0, 74, 0))
                    break
                end
            end
        end

        for _, pad in arena.jumpPads do
            if now - lastAt >= 0.35 and (pos - pad.Position).Magnitude <= math.max(pad.Size.X, pad.Size.Z) * 0.65 then
                lastHazardHitAt[player] = now
                CombatService.ApplyBlastImpulseToPlayer(player, Vector3.new(0, 96, 0))
                break
            end
        end
    end
end

function MatchService.SetWorldData(data: ArchKit.ExportedWorldData, applyMapFn: ((string) -> ())?, applyLobbyFn: (() -> ())?): ()
    worldDataRef = data
    applyMapLightingCb = applyMapFn
    applyLobbyLightingCb = applyLobbyFn
end

function MatchService.IsPlayerInMatch(player: Player): boolean
    return currentMatch ~= nil and currentMatch.teamsByPlayer[player] ~= nil
end

function MatchService.OnPlayerRemoving(player: Player): ()
    handleQueueLeave(player)
    lastHazardHitAt[player] = nil
    local match = currentMatch
    if match ~= nil and match.teamsByPlayer[player] ~= nil then
        if match.mode.isRanked and match.phase ~= "MatchEnd" then
            DataService.ApplyRankedLeavePenalty(player)
        end
        if match.aliveByPlayer[player] then
            onPlayerEliminated(match, nil, player, "disconnect", false, nil)
        end
        match.teamsByPlayer[player] = nil
    end
end

local padCooldowns: { [string]: number } = {}
local lastPadPollAt = 0

local function stepLobbyDuelPads(now: number): ()
    if now - lastPadPollAt < 0.35 then
        return
    end
    lastPadPollAt = now
    local wd = worldDataRef
    if wd == nil or currentMatch ~= nil then
        return
    end
    for padId, pad in wd.pads do
        local cfg = GameConfig.GetQueue(pad.queueId)
        if cfg == nil then
            continue
        end
        local onPad: { Player } = {}
        for _, p in Players:GetPlayers() do
            local char = p.Character
            local root = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
            if root ~= nil and root:IsA("BasePart") then
                local standing = false
                for _, tp in pad.teamParts do
                    local localPos = tp.CFrame:PointToObjectSpace(root.Position)
                    if math.abs(localPos.X) <= tp.Size.X * 0.5 + 1.5 and math.abs(localPos.Z) <= tp.Size.Z * 0.5 + 1.5 and math.abs(localPos.Y) <= 7 then
                        standing = true
                        break
                    end
                end
                if standing then
                    if cfg.isRanked then
                        local ok = DataService.CheckRankedEligibility(p)
                        local prof = DataService.GetProfile(p)
                        local nemesisLocked = prof ~= nil and prof.elo >= RankedConfig.NEMESIS_MIN_ELO and pad.queueId ~= "ranked_3v3"
                        if ok and not nemesisLocked then
                            table.insert(onPad, p)
                        end
                    else
                        table.insert(onPad, p)
                    end
                end
            end
        end
        local soloBotPad = #Players:GetPlayers() == 1 and SOLO_BOT_DUEL_MODES[pad.queueId] == true
        local needed = if soloBotPad then 1 else math.max(1, cfg.teamCount * cfg.playersPerTeam)
        if pad.statusLabel ~= nil then
            local suffix = if soloBotPad then " (VS BOT)" else ""
            pad.statusLabel.Text = `{pad.label}{suffix} ({#onPad}/{needed})`
        end
        if #onPad >= needed then
            local readyAt = padCooldowns[padId]
            if readyAt == nil then
                padCooldowns[padId] = now + (if soloBotPad then 1.5 else GameConfig.DUEL_PAD_COUNTDOWN_SEC)
            elseif now >= readyAt then
                padCooldowns[padId] = nil
                local batch: { Player } = {}
                for i = 1, needed do
                    table.insert(batch, onPad[i])
                end
                startMatch(pad.queueId, batch, soloBotPad)
                return
            end
        else
            padCooldowns[padId] = nil
        end
    end
end

function MatchService.Start(): ()
    Remotes.Get("QueueJoin").OnServerEvent:Connect(handleQueueJoin)
    Remotes.Get("QueueLeave").OnServerEvent:Connect(handleQueueLeave)
    Remotes.Get("MapVoteSubmit").OnServerEvent:Connect(handleMapVote)
    Remotes.Get("RankedBanSubmit").OnServerEvent:Connect(handleRankedBan)
    Remotes.Get("LoadoutSubmit").OnServerEvent:Connect(handleLoadoutSubmit)

    if loopStarted then
        return
    end
    loopStarted = true

    RunService.Heartbeat:Connect(function(rawDt: number)
        local dt = math.min(rawDt, 0.05)
        local match = currentMatch
        local now = os.clock()
        if match == nil then
            stepLobbyDuelPads(now)
            return
        end
        if match.phase == "Combat" then
            stepArenaHazards(match, now)
            stepDuelBotAI(match, dt, now)
        elseif match.phase == "RoundCountdown" then
            local remSec = math.max(1, math.ceil(match.phaseEndsAt - now))
            if remSec < match.countdownLastSec then
                match.countdownLastSec = remSec
                Remotes.Get("RoundBanner"):FireAllClients({
                    title = `ROUND {match.roundNumber}`,
                    subtitle = `GET READY — {remSec}...`,
                    accentHex = GameConfig.PALETTE.keysGold,
                    durationSec = 1.0,
                })
            end
        end
        if now < match.phaseEndsAt then
            return
        end

        if match.phase == "RankedBan" then
            for _, cand in match.proposedMaps do
                if table.find(match.bannedMaps, cand) == nil then
                    match.mapId = cand
                    break
                end
            end
            match.phase = "LoadoutPick"
            match.phaseEndsAt = now + GameConfig.LOADOUT_PICK_SEC
            broadcastMatchState(match)
        elseif match.phase == "MapVote" then
            local counts: { [string]: number } = {}
            for _, vote in match.mapVotes do
                counts[vote] = (counts[vote] or 0) + 1
            end
            local bestMap = match.proposedMaps[1]
            local bestVotes = -1
            for _, mId in match.proposedMaps do
                local c = counts[mId] or 0
                if c > bestVotes then
                    bestVotes = c
                    bestMap = mId
                end
            end
            match.mapId = bestMap
            match.phase = "LoadoutPick"
            match.phaseEndsAt = now + GameConfig.LOADOUT_PICK_SEC
            broadcastMatchState(match)
        elseif match.phase == "LoadoutPick" then
            startRoundCountdown(match)
        elseif match.phase == "RoundCountdown" then
            startCombatPhase(match)
        elseif match.phase == "Combat" then
            CombatService.SetCombatAllowed(false)
            -- Timer expired: pick team with highest alive count
            local bestTeam = 1
            local bestAlive = -1
            local effectiveTeams = if match.hasBotOpponent then 2 else math.max(1, match.mode.teamCount)
            for t = 1, effectiveTeams do
                local aliveCount = 0
                for _, p in getMatchPlayerList(match) do
                    if match.teamsByPlayer[p] == t and match.aliveByPlayer[p] then
                        aliveCount += 1
                    end
                end
                if match.hasBotOpponent and t == 2 and match.botTarget ~= nil and not match.botTarget.dead then
                    aliveCount += 1
                end
                if aliveCount > bestAlive then
                    bestAlive = aliveCount
                    bestTeam = t
                end
            end
            if match.mode.isArcade and match.mode.pointsToWin > 0 then
                local topTeam = 1
                local topScore = -1
                for t, sc in match.scoresByTeam do
                    if sc > topScore then
                        topScore = sc
                        topTeam = t
                    end
                end
                finishMatch(match, topTeam)
            else
                match.scoresByTeam[bestTeam] = (match.scoresByTeam[bestTeam] or 0) + 1
                if match.scoresByTeam[bestTeam] >= match.mode.roundsToWin then
                    finishMatch(match, bestTeam)
                else
                    match.phase = "RoundEnd"
                    match.phaseEndsAt = now + GameConfig.ROUND_END_INTERMISSION_SEC
                    broadcastMatchState(match)
                end
            end
        elseif match.phase == "RoundEnd" then
            match.roundNumber += 1
            match.phase = "LoadoutPick"
            match.phaseEndsAt = now + GameConfig.LOADOUT_PICK_SEC
            broadcastMatchState(match)
        elseif match.phase == "MatchEnd" then
            returnAllToLobby(match)
        end
    end)
end

return table.freeze(MatchService)
