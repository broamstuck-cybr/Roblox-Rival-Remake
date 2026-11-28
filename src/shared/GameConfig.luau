--!strict

export type QueueModeId =
    | "1v1"
    | "2v2"
    | "3v3"
    | "4v4"
    | "5v5"
    | "beginner_2v2"
    | "1v1v1"
    | "2v2v2"
    | "3v3v3"
    | "ranked_1v1"
    | "ranked_2v2"
    | "ranked_3v3"
    | "tdm"
    | "ffa"
    | "gun_game"
    | "shield_surge"
    | "mirror_matchup"
    | "double_trouble"
    | "limitless_loadout"
    | "spleef"
    | "juggernaut"
    | "swift_standoff"
    | "default_duel"
    | "bunny_sniping"
    | "tag_team"
    | "chicken_game"
    | "rivals_rng"
    | "head_honcho"
    | "hardcore_parkour"
    | "zombie_tower"
    | "gargoyle_tower"
    | "easy_exploits"
    | "play_solo"
    | "shooting_range"

export type QueueConfig = {
    id: QueueModeId,
    displayName: string,
    teamCount: number,
    playersPerTeam: number,
    maxHealth: number,
    roundsToWin: number,
    roundTimerSec: number,
    isRanked: boolean,
    isArcade: boolean,
    pointsToWin: number,
    allowThirdPerson: boolean,
    forcedMap: string?,
}

export type PlayerSettings = {
    fovNonScoped: number,
    fovScoped: number,
    baseSensitivity: number,
    adsSensitivityScale: number,
    scopedSensitivityScale: number,
    autoSprint: boolean,
    easySlide: boolean,
    quickAttackKeeping: boolean,
    easyQuickAttack: boolean,
    scrollEquip: boolean,
    aimingAnimation: boolean,
    autoShootMode: "Off" | "Dynamic" | "Always",
    aimAssistStrength: number,
    crosshairDot: boolean,
    crosshairBars: boolean,
    crosshairCircle: boolean,
    crosshairOutline: boolean,
    crosshairScale: number,
    overrideSpecialCrosshairs: boolean,
    showCrosshairWhileAiming: boolean,
    showCrosshairWhileInspecting: boolean,
    scopedRedDot: boolean,
    scopedBarsEnabled: boolean,
    scopedDotColorHex: string,
    hitmarkerScale: number,
    hitmarkerRotationDeg: number,
    hitmarkerTransparency: number,
    hitmarkerCritTransparency: number,
    damageNumbersEnabled: boolean,
    damageNumberNormalHex: string,
    damageNumberCritHex: string,
    darkFlashbang: boolean,
    swapHudCorners: boolean,
    language: "EN" | "VI",
}

local GameConfig = {}

GameConfig.DUEL_MAX_HEALTH = 150
GameConfig.ARCADE_MAX_HEALTH = 100
GameConfig.ROUNDS_TO_WIN = 5
GameConfig.SPLEEF_ROUNDS_TO_WIN = 3
GameConfig.TAG_TEAM_ROUNDS_TO_WIN = 3
GameConfig.ROUND_TIMER_SEC = 90
GameConfig.ARCADE_DURATION_SEC = 480
GameConfig.LOADOUT_PICK_SEC = 10
GameConfig.DUEL_PAD_COUNTDOWN_SEC = 3
GameConfig.ROUND_END_INTERMISSION_SEC = 3.5
GameConfig.MATCH_END_RETURN_SEC = 6

GameConfig.SHIELD_SURGE_BASE_HP = 100
GameConfig.SHIELD_SURGE_SHIELD_HP = 50
GameConfig.SHIELD_SURGE_RECHARGE_DELAY_SEC = 3.5
GameConfig.SHIELD_SURGE_RECHARGE_PER_SEC = 20

GameConfig.JUGGERNAUT_HP = 3000
GameConfig.JUGGERNAUT_HUNTER_HP = 100
GameConfig.SWIFT_STANDOFF_HP = 1

GameConfig.DEFAULT_LOADOUT = table.freeze({
    "assault_rifle",
    "handgun",
    "fists",
    "grenade",
})

GameConfig.WIN_STREAK_RECOVERY_KEYS = table.freeze({ 5, 10, 20, 40, 80, 100 })
GameConfig.WIN_STREAK_RECOVERY_WINDOW_SEC = 24 * 3600
GameConfig.WIN_STREAK_END_BROADCAST_MIN = 10
GameConfig.WIN_STREAK_END_COLOR_HEX = "#F1962B"

GameConfig.PHYSICS = table.freeze({
    walkSpeedStuds = 16.0,
    sprintSpeedStuds = 22.0,
    crouchSpeedMult = 0.60,
    jumpHeightStuds = 7.2,
    gravityStudsPerSec2 = 196.2,
    slideInitialSpeedStuds = 36.0,
    slideDurationSec = 0.65,
    slideCooldownSec = 0.35,
    slideJumpHorizontalBoost = 1.18,
    fastFallDownwardVelocityStuds = -58.0,
    wallSkidGravityMultiplier = 0.25,
    wallSkidMinSpeedStuds = 18.0,
    rampSuperJumpVerticalMult = 1.48,
    rampSuperJumpMinSlopeDeg = 15.0,
    coyoteTimeSec = 0.11,
    jumpBufferSec = 0.12,
    quickAttackKeepWindowSec = 0.30,
})

GameConfig.PALETTE = table.freeze({
    panelDark = "#11141C",
    cardSlate = "#1B202C",
    textPrimary = "#FFFFFF",
    textMuted = "#9CA3AF",
    healthGreen = "#22C55E",
    healthLowRed = "#EF4444",
    enemyHighlightRed = "#FF2A2A",
    hitmarkerNormalWhite = "#FFFFFF",
    hitmarkerCritRed = "#FF3344",
    keysGold = "#FFC500",
    rankedPurple = "#9333EA",
    allyCyan = "#00D2FF",
    senseiYellow = "#FACC15",
    nosniyPurple = "#A855F7",
    strokeBlack = "#000000",
})

GameConfig.HUD_LAYOUT = table.freeze({
    healthAnchor = { 0, 1 },
    healthPos = { 0.02, 0, 0.96, 0 },
    healthSize = { 0.22, 0, 0.065, 0 },
    ammoAnchor = { 1, 1 },
    ammoPos = { 0.98, 0, 0.96, 0 },
    ammoSize = { 0.24, 0, 0.14, 0 },
    topScoreAnchor = { 0.5, 0 },
    topScorePos = { 0.5, 0, 0.015, 0 },
    topScoreSize = { 0.26, 0, 0.075, 0 },
    killfeedAnchor = { 1, 0 },
    killfeedPos = { 0.98, 0, 0.02, 0 },
    killfeedSize = { 0.24, 0, 0.22, 0 },
    hitmarkerProng = table.freeze({
        lengthPx = 12,
        thicknessPx = 2.5,
        gapPx = 6,
        rotationDeg = 45,
        fadeDurationSec = 0.18,
    }),
})

GameConfig.DEFAULT_SETTINGS = table.freeze({
    fovNonScoped = 95,
    fovScoped = 50,
    baseSensitivity = 1.0,
    adsSensitivityScale = 0.75,
    scopedSensitivityScale = 0.55,
    autoSprint = true,
    easySlide = true,
    quickAttackKeeping = true,
    easyQuickAttack = false,
    scrollEquip = true,
    aimingAnimation = true,
    autoShootMode = "Off",
    aimAssistStrength = 0.4,
    crosshairDot = true,
    crosshairBars = true,
    crosshairCircle = false,
    crosshairOutline = true,
    crosshairScale = 1.0,
    overrideSpecialCrosshairs = false,
    showCrosshairWhileAiming = true,
    showCrosshairWhileInspecting = false,
    scopedRedDot = true,
    scopedBarsEnabled = true,
    scopedDotColorHex = "#FF2A2A",
    hitmarkerScale = 1.0,
    hitmarkerRotationDeg = 45,
    hitmarkerTransparency = 0.05,
    hitmarkerCritTransparency = 0.0,
    damageNumbersEnabled = true,
    damageNumberNormalHex = "#FFFFFF",
    damageNumberCritHex = "#FF3344",
    darkFlashbang = false,
    swapHudCorners = false,
    language = "EN",
} :: PlayerSettings)

local function q(cfg: QueueConfig): QueueConfig
    return table.freeze(cfg)
end

GameConfig.Queues = table.freeze({
    ["1v1"] = q({ id = "1v1", displayName = "1v1 Duel", teamCount = 2, playersPerTeam = 1, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = false, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    ["2v2"] = q({ id = "2v2", displayName = "2v2 Duel", teamCount = 2, playersPerTeam = 2, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = false, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    ["3v3"] = q({ id = "3v3", displayName = "3v3 Duel", teamCount = 2, playersPerTeam = 3, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = false, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    ["4v4"] = q({ id = "4v4", displayName = "4v4 Duel", teamCount = 2, playersPerTeam = 4, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = false, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    ["5v5"] = q({ id = "5v5", displayName = "5v5 Duel", teamCount = 2, playersPerTeam = 5, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = false, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    beginner_2v2 = q({ id = "beginner_2v2", displayName = "Beginner 2v2", teamCount = 2, playersPerTeam = 2, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = false, pointsToWin = 0, allowThirdPerson = true, forcedMap = "arena" }),
    ["1v1v1"] = q({ id = "1v1v1", displayName = "1v1v1", teamCount = 3, playersPerTeam = 1, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = false, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    ["2v2v2"] = q({ id = "2v2v2", displayName = "2v2v2", teamCount = 3, playersPerTeam = 2, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = false, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    ["3v3v3"] = q({ id = "3v3v3", displayName = "3v3v3", teamCount = 3, playersPerTeam = 3, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = false, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    ranked_1v1 = q({ id = "ranked_1v1", displayName = "Ranked 1v1", teamCount = 2, playersPerTeam = 1, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = true, isArcade = false, pointsToWin = 0, allowThirdPerson = false, forcedMap = nil }),
    ranked_2v2 = q({ id = "ranked_2v2", displayName = "Ranked 2v2", teamCount = 2, playersPerTeam = 2, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = true, isArcade = false, pointsToWin = 0, allowThirdPerson = false, forcedMap = nil }),
    ranked_3v3 = q({ id = "ranked_3v3", displayName = "Ranked 3v3", teamCount = 2, playersPerTeam = 3, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = true, isArcade = false, pointsToWin = 0, allowThirdPerson = false, forcedMap = nil }),
    tdm = q({ id = "tdm", displayName = "Team Deathmatch", teamCount = 2, playersPerTeam = 5, maxHealth = 100, roundsToWin = 1, roundTimerSec = 480, isRanked = false, isArcade = true, pointsToWin = 250, allowThirdPerson = true, forcedMap = nil }),
    ffa = q({ id = "ffa", displayName = "Free For All", teamCount = 16, playersPerTeam = 1, maxHealth = 100, roundsToWin = 1, roundTimerSec = 480, isRanked = false, isArcade = true, pointsToWin = 250, allowThirdPerson = true, forcedMap = nil }),
    gun_game = q({ id = "gun_game", displayName = "Gun Game", teamCount = 16, playersPerTeam = 1, maxHealth = 150, roundsToWin = 1, roundTimerSec = 480, isRanked = false, isArcade = true, pointsToWin = 27, allowThirdPerson = true, forcedMap = nil }),
    shield_surge = q({ id = "shield_surge", displayName = "Shield Surge", teamCount = 2, playersPerTeam = 2, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = true, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    mirror_matchup = q({ id = "mirror_matchup", displayName = "Mirror Matchup", teamCount = 2, playersPerTeam = 2, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = true, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    double_trouble = q({ id = "double_trouble", displayName = "Double Trouble", teamCount = 2, playersPerTeam = 2, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = true, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    limitless_loadout = q({ id = "limitless_loadout", displayName = "Limitless Loadout", teamCount = 2, playersPerTeam = 2, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = true, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    spleef = q({ id = "spleef", displayName = "Spleef", teamCount = 2, playersPerTeam = 8, maxHealth = 150, roundsToWin = 3, roundTimerSec = 90, isRanked = false, isArcade = true, pointsToWin = 0, allowThirdPerson = true, forcedMap = "splash" }),
    juggernaut = q({ id = "juggernaut", displayName = "Juggernaut", teamCount = 2, playersPerTeam = 7, maxHealth = 100, roundsToWin = 1, roundTimerSec = 240, isRanked = false, isArcade = true, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    swift_standoff = q({ id = "swift_standoff", displayName = "Swift Standoff", teamCount = 2, playersPerTeam = 1, maxHealth = 1, roundsToWin = 5, roundTimerSec = 60, isRanked = false, isArcade = true, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    default_duel = q({ id = "default_duel", displayName = "Default Duel", teamCount = 2, playersPerTeam = 1, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = true, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    bunny_sniping = q({ id = "bunny_sniping", displayName = "Bunny Sniping", teamCount = 2, playersPerTeam = 2, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = true, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    tag_team = q({ id = "tag_team", displayName = "Tag Team", teamCount = 2, playersPerTeam = 3, maxHealth = 150, roundsToWin = 3, roundTimerSec = 90, isRanked = false, isArcade = true, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    chicken_game = q({ id = "chicken_game", displayName = "Chicken Game", teamCount = 16, playersPerTeam = 1, maxHealth = 150, roundsToWin = 1, roundTimerSec = 120, isRanked = false, isArcade = true, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    rivals_rng = q({ id = "rivals_rng", displayName = "RIVALS RNG", teamCount = 2, playersPerTeam = 2, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = true, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    head_honcho = q({ id = "head_honcho", displayName = "Head Honcho", teamCount = 2, playersPerTeam = 3, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = true, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    hardcore_parkour = q({ id = "hardcore_parkour", displayName = "Hardcore Parkour", teamCount = 8, playersPerTeam = 1, maxHealth = 150, roundsToWin = 3, roundTimerSec = 120, isRanked = false, isArcade = true, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    zombie_tower = q({ id = "zombie_tower", displayName = "Zombie Tower", teamCount = 1, playersPerTeam = 4, maxHealth = 150, roundsToWin = 1, roundTimerSec = 480, isRanked = false, isArcade = true, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    gargoyle_tower = q({ id = "gargoyle_tower", displayName = "Gargoyle Tower", teamCount = 1, playersPerTeam = 4, maxHealth = 150, roundsToWin = 1, roundTimerSec = 480, isRanked = false, isArcade = true, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    easy_exploits = q({ id = "easy_exploits", displayName = "Easy Exploits", teamCount = 2, playersPerTeam = 1, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = true, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    play_solo = q({ id = "play_solo", displayName = "Play Solo (Private)", teamCount = 1, playersPerTeam = 1, maxHealth = 150, roundsToWin = 5, roundTimerSec = 90, isRanked = false, isArcade = false, pointsToWin = 0, allowThirdPerson = true, forcedMap = nil }),
    shooting_range = q({ id = "shooting_range", displayName = "Shooting Range", teamCount = 1, playersPerTeam = 8, maxHealth = 150, roundsToWin = 0, roundTimerSec = 0, isRanked = false, isArcade = false, pointsToWin = 0, allowThirdPerson = true, forcedMap = "shooting_range" }),
} :: { [string]: QueueConfig })

function GameConfig.GetQueue(queueId: string): QueueConfig?
    return GameConfig.Queues[queueId]
end

return table.freeze(GameConfig)
