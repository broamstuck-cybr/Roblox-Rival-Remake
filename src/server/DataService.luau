--!strict
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local EventsTasksConfig = require("../ReplicatedStorage/Shared/EventsTasksConfig")
local GameConfig = require("../ReplicatedStorage/Shared/GameConfig")
local RankedConfig = require("../ReplicatedStorage/Shared/RankedConfig")
local Remotes = require("../ReplicatedStorage/Shared/Remotes")
local SkinsWrapsConfig = require("../ReplicatedStorage/Shared/SkinsWrapsConfig")
local WeaponConfig = require("../ReplicatedStorage/Shared/WeaponConfig")

export type LostStreakInfo = {
    count: number,
    lostAtUnix: number,
    recoveriesUsed: number,
}

export type PlayerProfile = {
    schemaVersion: number,
    keys: number,
    skinTickets: number,
    glory: number,
    candy: number,
    crystals: number,
    pearls: number,
    level: number,
    xp: number,
    standardDuelsPlayed: number,
    duelsWon: number,
    roundsWon: number,
    eliminations: number,
    headshots: number,
    tasksCompleted: number,
    robuxBypassUnlocked: boolean,
    verifiedAuth: boolean,
    ageChecked: boolean,
    hardwareAttested: boolean,
    winStreak: number,
    bestWinStreak: number,
    lostStreak: LostStreakInfo?,
    elo: number,
    placementsDone: number,
    rankedWins: number,
    rankedContractWins: number,
    dailyShieldUsedDate: string,
    lastRankedMatchUnix: number,
    rankedLockoutUntilUnix: number,
    ownedWeapons: { [string]: boolean },
    equippedLoadout: { string },
    ownedSkins: { [string]: boolean },
    ownedWraps: { [string]: boolean },
    ownedCharms: { [string]: boolean },
    ownedFinishers: { [string]: boolean },
    ownedEmotes: { [string]: boolean },
    equippedSkins: { [string]: string? },
    equippedWraps: { [string]: string? },
    equippedCharm: string?,
    equippedFinisher: string?,
    equippedEmotes: { string },
    beginnerProgress: { [string]: number },
    beginnerClaimed: { [string]: boolean },
    dailyDate: string,
    dailyProgress: { [string]: number },
    dailyClaimed: { [string]: boolean },
    bonusProgress: { [string]: number },
    bonusClaimed: { [string]: boolean },
    taskStreakDays: number,
    taskStreakLastDate: string,
    prizeWheels: number,
    prizeWheelsWeekId: string,
    prizeWheelsThisWeek: number,
    seasonPassTier: number,
    seasonPassRoundWins: number,
    seasonPassPlaytimeSec: number,
    seasonPassWeeklyLevels: number,
    seasonPassWeekId: string,
    seasonPassPauseUntilUnix: number,
    seasonPassPrimeUnlocked: boolean,
    seasonPassClaimedFree: { [string]: boolean },
    seasonPassClaimedPrime: { [string]: boolean },
    weaponElims: { [string]: number },
    weaponPlaytimeSec: { [string]: number },
    mapRoundsWon: { [string]: number },
    claimedContracts: { [string]: boolean },
    dailyShopDate: string,
    dailyShopFreeClaimed: boolean,
    dailyShopRefreshes: number,
    dailyShopTicketBlockedDate: string,
    dailyShopPurchased: { [string]: boolean },
    dailyLoginStreak: number,
    dailyLoginLastDate: string,
    senseiDialogueCount: number,
    settings: GameConfig.PlayerSettings,
}

local DATASTORE_NAME = "RivalsRemake_Profile_v1"
local AUTOSAVE_INTERVAL_SEC = 60

local DataService = {}

local profiles: { [Player]: PlayerProfile? } = {}
local dirtyPlayers: { [Player]: boolean? } = {}
local loadSucceededByPlayer: { [Player]: boolean? } = {}
local sessionJobId = if game.JobId ~= "" then game.JobId else "studio_local"
local store: DataStore? = nil
local studioMemoryOnly = false

local function getUtcDateKey(): string
    return os.date("!%Y-%m-%d") :: string
end

local function getUtcWeekKey(): string
    return os.date("!%Y-W%W") :: string
end

local function cloneSettings(src: GameConfig.PlayerSettings): GameConfig.PlayerSettings
    return {
        fovNonScoped = src.fovNonScoped,
        fovScoped = src.fovScoped,
        baseSensitivity = src.baseSensitivity,
        adsSensitivityScale = src.adsSensitivityScale,
        scopedSensitivityScale = src.scopedSensitivityScale,
        autoSprint = src.autoSprint,
        easySlide = src.easySlide,
        quickAttackKeeping = src.quickAttackKeeping,
        easyQuickAttack = src.easyQuickAttack,
        scrollEquip = src.scrollEquip,
        aimingAnimation = src.aimingAnimation,
        autoShootMode = src.autoShootMode,
        aimAssistStrength = src.aimAssistStrength,
        crosshairDot = src.crosshairDot,
        crosshairBars = src.crosshairBars,
        crosshairCircle = src.crosshairCircle,
        crosshairOutline = src.crosshairOutline,
        crosshairScale = src.crosshairScale,
        overrideSpecialCrosshairs = src.overrideSpecialCrosshairs,
        showCrosshairWhileAiming = src.showCrosshairWhileAiming,
        showCrosshairWhileInspecting = src.showCrosshairWhileInspecting,
        scopedRedDot = src.scopedRedDot,
        scopedBarsEnabled = src.scopedBarsEnabled,
        scopedDotColorHex = src.scopedDotColorHex,
        hitmarkerScale = src.hitmarkerScale,
        hitmarkerRotationDeg = src.hitmarkerRotationDeg,
        hitmarkerTransparency = src.hitmarkerTransparency,
        hitmarkerCritTransparency = src.hitmarkerCritTransparency,
        damageNumbersEnabled = src.damageNumbersEnabled,
        damageNumberNormalHex = src.damageNumberNormalHex,
        damageNumberCritHex = src.damageNumberCritHex,
        darkFlashbang = src.darkFlashbang,
        swapHudCorners = src.swapHudCorners,
        language = src.language,
    }
end

function DataService.CreateDefaultProfile(): PlayerProfile
    local today = getUtcDateKey()
    local week = getUtcWeekKey()
    return {
        schemaVersion = 1,
        keys = 25,
        skinTickets = 0,
        glory = 0,
        candy = 0,
        crystals = 0,
        pearls = 0,
        level = 1,
        xp = 0,
        standardDuelsPlayed = 0,
        duelsWon = 0,
        roundsWon = 0,
        eliminations = 0,
        headshots = 0,
        tasksCompleted = 0,
        robuxBypassUnlocked = false,
        verifiedAuth = true,
        ageChecked = true,
        hardwareAttested = true,
        winStreak = 0,
        bestWinStreak = 0,
        lostStreak = nil,
        elo = RankedConfig.STARTING_ELO,
        placementsDone = 0,
        rankedWins = 0,
        rankedContractWins = 0,
        dailyShieldUsedDate = "",
        lastRankedMatchUnix = 0,
        rankedLockoutUntilUnix = 0,
        ownedWeapons = {
            assault_rifle = true,
            handgun = true,
            fists = true,
            grenade = true,
        },
        equippedLoadout = { "assault_rifle", "handgun", "fists", "grenade" },
        ownedSkins = {},
        ownedWraps = {},
        ownedCharms = {},
        ownedFinishers = {},
        ownedEmotes = { shoulder_brush = true },
        equippedSkins = {},
        equippedWraps = {},
        equippedCharm = nil,
        equippedFinisher = nil,
        equippedEmotes = { "shoulder_brush" },
        beginnerProgress = {},
        beginnerClaimed = {},
        dailyDate = today,
        dailyProgress = {},
        dailyClaimed = {},
        bonusProgress = {},
        bonusClaimed = {},
        taskStreakDays = 0,
        taskStreakLastDate = "",
        prizeWheels = 0,
        prizeWheelsWeekId = week,
        prizeWheelsThisWeek = 0,
        seasonPassTier = 1,
        seasonPassRoundWins = 0,
        seasonPassPlaytimeSec = 0,
        seasonPassWeeklyLevels = 0,
        seasonPassWeekId = week,
        seasonPassPauseUntilUnix = 0,
        seasonPassPrimeUnlocked = false,
        seasonPassClaimedFree = {},
        seasonPassClaimedPrime = {},
        weaponElims = {},
        weaponPlaytimeSec = {},
        mapRoundsWon = {},
        claimedContracts = {},
        dailyShopDate = today,
        dailyShopFreeClaimed = false,
        dailyShopRefreshes = 0,
        dailyShopTicketBlockedDate = "",
        dailyShopPurchased = {},
        dailyLoginStreak = 0,
        dailyLoginLastDate = "",
        senseiDialogueCount = 0,
        settings = cloneSettings(GameConfig.DEFAULT_SETTINGS),
    }
end

local SETTING_BOUNDS: { [string]: { min: number, max: number } } = {
    fovNonScoped = { min = 60, max = 120 },
    fovScoped = { min = 20, max = 100 },
    baseSensitivity = { min = 0.05, max = 10 },
    adsSensitivityScale = { min = 0.1, max = 2.0 },
    scopedSensitivityScale = { min = 0.1, max = 2.0 },
    aimAssistStrength = { min = 0, max = 1 },
    crosshairScale = { min = 0.25, max = 3.0 },
    hitmarkerScale = { min = 0.25, max = 3.0 },
    hitmarkerRotationDeg = { min = 0, max = 360 },
    hitmarkerTransparency = { min = 0, max = 1 },
    hitmarkerCritTransparency = { min = 0, max = 1 },
}

local function applySettingsPatch(settings: GameConfig.PlayerSettings, patch: { [string]: unknown }): ()
    for key, val in patch do
        local current = rawget(settings :: any, key)
        if current == nil or typeof(val) ~= typeof(current) then
            continue
        end
        if typeof(val) == "number" then
            if val ~= val or math.abs(val) == math.huge then
                continue
            end
            local bounds = SETTING_BOUNDS[key]
            if bounds ~= nil then
                rawset(settings :: any, key, math.clamp(val, bounds.min, bounds.max))
            end
        elseif typeof(val) == "boolean" then
            rawset(settings :: any, key, val)
        elseif typeof(val) == "string" then
            if key == "autoShootMode" then
                if val == "Off" or val == "Dynamic" or val == "Always" then
                    rawset(settings :: any, key, val)
                end
            elseif key == "language" then
                local upper = string.upper(val)
                if upper == "EN" or upper == "VI" then
                    rawset(settings :: any, key, upper)
                end
            elseif key == "scopedDotColorHex" or key == "damageNumberNormalHex" or key == "damageNumberCritHex" then
                if string.match(val, "^#%x%x%x%x%x%x$") ~= nil then
                    rawset(settings :: any, key, string.upper(val))
                end
            end
        end
    end
end

local function reconcileProfile(raw: unknown): PlayerProfile
    local base = DataService.CreateDefaultProfile()
    if typeof(raw) ~= "table" then
        return base
    end
    local tbl = raw :: { [string]: unknown }
    for key, defaultVal in (base :: any) :: { [string]: unknown } do
        local loadedVal = tbl[key]
        if loadedVal ~= nil and typeof(loadedVal) == typeof(defaultVal) then
            if key == "settings" and typeof(loadedVal) == "table" then
                local merged = cloneSettings(GameConfig.DEFAULT_SETTINGS)
                applySettingsPatch(merged, loadedVal :: { [string]: unknown })
                base.settings = merged
            else
                rawset(base :: any, key, loadedVal)
            end
        end
    end

    -- Ensure starter weapons are always owned
    for _, starterId in WeaponConfig.DEFAULT_LOADOUT do
        base.ownedWeapons[starterId] = true
    end
    if #base.equippedLoadout ~= 4 then
        base.equippedLoadout = { "assault_rifle", "handgun", "fists", "grenade" }
    end

    -- Reset daily fields when UTC day rolls over
    local today = getUtcDateKey()
    if base.dailyDate ~= today then
        base.dailyDate = today
        base.dailyProgress = {}
        base.dailyClaimed = {}
    end
    if base.dailyShopDate ~= today then
        base.dailyShopDate = today
        base.dailyShopFreeClaimed = false
        base.dailyShopRefreshes = 0
        base.dailyShopPurchased = {}
    end

    local week = getUtcWeekKey()
    if base.prizeWheelsWeekId ~= week then
        base.prizeWheelsWeekId = week
        base.prizeWheelsThisWeek = 0
    end
    if base.seasonPassWeekId ~= week then
        base.seasonPassWeekId = week
        base.seasonPassWeeklyLevels = 0
    end

    return base
end

local function getStore(): DataStore?
    if studioMemoryOnly then
        return nil
    end
    if store ~= nil then
        return store
    end
    if RunService:IsStudio() and game.GameId == 0 then
        -- WHY: Unpublished local .rbxlx in Studio has no DataStore API access; avoid 7s retry stall
        studioMemoryOnly = true
        return nil
    end
    local ok, ds = pcall(function()
        return DataStoreService:GetDataStore(DATASTORE_NAME)
    end)
    if ok then
        store = ds
        return ds
    end
    if RunService:IsStudio() then
        studioMemoryOnly = true
    end
    return nil
end

local function loadPlayerAsync(player: Player): (PlayerProfile, boolean)
    local ds = getStore()
    if ds == nil then
        return DataService.CreateDefaultProfile(), true
    end

    local key = `player_{player.UserId}`
    local loadedRaw: unknown = nil
    local delaySec = 1
    local readOk = false

    for _ = 1, 3 do
        local ok, result = pcall(function()
            return ds:UpdateAsync(key, function(prev: unknown): unknown
                if typeof(prev) == "table" then
                    local copy = table.clone(prev :: { [string]: unknown })
                    copy._sessionLock = sessionJobId
                    copy._sessionLockAt = os.time()
                    return copy
                end
                return prev
            end)
        end)
        if ok then
            loadedRaw = result
            readOk = true
            break
        end
        if RunService:IsStudio() then
            -- WHY: Studio with API Services disabled fails on first call; fall back immediately to memory profile
            studioMemoryOnly = true
            store = nil
            return DataService.CreateDefaultProfile(), true
        end
        task.wait(delaySec)
        delaySec = math.min(delaySec * 2, 8)
    end

    return reconcileProfile(loadedRaw), readOk
end

local function savePlayerAsync(player: Player, releaseLock: boolean): boolean
    local prof = profiles[player]
    if prof == nil then
        return true
    end
    if studioMemoryOnly then
        dirtyPlayers[player] = nil
        return true
    end
    if loadSucceededByPlayer[player] == false then
        warn(`Skipping DataStore save for {player.UserId} because initial load failed`)
        return false
    end
    local ds = getStore()
    if ds == nil then
        dirtyPlayers[player] = nil
        return true
    end

    local key = `player_{player.UserId}`
    local ok, err = pcall(function()
        ds:UpdateAsync(key, function(_prev: unknown): unknown
            local payload = table.clone(prof :: any) :: { [string]: unknown }
            payload._sessionLock = if releaseLock then nil else sessionJobId
            payload._sessionLockAt = if releaseLock then nil else os.time()
            return payload
        end)
    end)
    if ok then
        dirtyPlayers[player] = nil
        return true
    end
    if RunService:IsStudio() then
        studioMemoryOnly = true
        store = nil
        dirtyPlayers[player] = nil
        return true
    end
    warn(`Failed saving profile for {player.UserId}: {err}`)
    return false
end

function DataService.GetProfile(player: Player): PlayerProfile?
    return profiles[player]
end

function DataService.MarkDirty(player: Player): ()
    if profiles[player] ~= nil then
        dirtyPlayers[player] = true
    end
end

function DataService.SyncProfile(player: Player): ()
    local prof = profiles[player]
    if prof == nil then
        return
    end
    local tier = RankedConfig.GetTierForElo(prof.elo, prof.placementsDone, nil)
    local snapshot = {
        keys = prof.keys,
        skinTickets = prof.skinTickets,
        glory = prof.glory,
        candy = prof.candy,
        crystals = prof.crystals,
        pearls = prof.pearls,
        level = prof.level,
        xp = prof.xp,
        winStreak = prof.winStreak,
        bestWinStreak = prof.bestWinStreak,
        lostStreak = prof.lostStreak,
        elo = prof.elo,
        tierName = tier.name,
        tierColorHex = tier.colorHex,
        placementsDone = prof.placementsDone,
        rankedContractWins = prof.rankedContractWins,
        rankedLockoutUntilUnix = prof.rankedLockoutUntilUnix,
        ownedWeapons = prof.ownedWeapons,
        equippedLoadout = prof.equippedLoadout,
        ownedSkins = prof.ownedSkins,
        ownedWraps = prof.ownedWraps,
        ownedCharms = prof.ownedCharms,
        ownedFinishers = prof.ownedFinishers,
        ownedEmotes = prof.ownedEmotes,
        equippedSkins = prof.equippedSkins,
        equippedWraps = prof.equippedWraps,
        equippedCharm = prof.equippedCharm,
        equippedFinisher = prof.equippedFinisher,
        equippedEmotes = prof.equippedEmotes,
        beginnerProgress = prof.beginnerProgress,
        beginnerClaimed = prof.beginnerClaimed,
        dailyProgress = prof.dailyProgress,
        dailyClaimed = prof.dailyClaimed,
        bonusProgress = prof.bonusProgress,
        bonusClaimed = prof.bonusClaimed,
        taskStreakDays = prof.taskStreakDays,
        prizeWheels = prof.prizeWheels,
        seasonPassTier = prof.seasonPassTier,
        seasonPassRoundWins = prof.seasonPassRoundWins,
        seasonPassPlaytimeSec = prof.seasonPassPlaytimeSec,
        weaponElims = prof.weaponElims,
        mapRoundsWon = prof.mapRoundsWon,
        dailyShopDate = prof.dailyShopDate,
        dailyShopFreeClaimed = prof.dailyShopFreeClaimed,
        dailyShopRefreshes = prof.dailyShopRefreshes,
        dailyShopPurchased = prof.dailyShopPurchased,
        dailyLoginStreak = prof.dailyLoginStreak,
        settings = prof.settings,
    }
    Remotes.Get("ProfileSync"):FireClient(player, snapshot)
end

function DataService.OnPlayerAddedAsync(player: Player): PlayerProfile
    local existing = profiles[player]
    if existing ~= nil then
        DataService.SyncProfile(player)
        return existing
    end
    local loaded, loadOk = loadPlayerAsync(player)
    if player.Parent == nil then
        return loaded
    end
    loadSucceededByPlayer[player] = loadOk
    profiles[player] = loaded
    DataService.SyncProfile(player)
    return loaded
end

function DataService.OnPlayerRemovingAsync(player: Player): ()
    if profiles[player] ~= nil then
        savePlayerAsync(player, true)
        profiles[player] = nil
        dirtyPlayers[player] = nil
        loadSucceededByPlayer[player] = nil
    end
end

function DataService.AddKeys(player: Player, amount: number): boolean
    local prof = profiles[player]
    if prof == nil or amount <= 0 then
        return false
    end
    prof.keys += math.floor(amount)
    dirtyPlayers[player] = true
    DataService.SyncProfile(player)
    return true
end

function DataService.SpendKeys(player: Player, amount: number): boolean
    local prof = profiles[player]
    if prof == nil or amount < 0 or prof.keys < amount then
        return false
    end
    prof.keys -= math.floor(amount)
    dirtyPlayers[player] = true
    DataService.SyncProfile(player)
    return true
end

function DataService.AddXp(player: Player, amount: number): ()
    local prof = profiles[player]
    if prof == nil or amount <= 0 then
        return
    end
    prof.xp += math.floor(amount)
    while prof.xp >= prof.level * 100 do
        prof.xp -= prof.level * 100
        prof.level += 1
    end
    dirtyPlayers[player] = true
end

function DataService.AdvanceTaskMetric(
    player: Player,
    metric: "DuelsPlayed" | "Eliminations" | "DuelsWon" | "Headshots" | "RoundsWon" | "WeaponUnlock",
    delta: number
): ()
    local prof = profiles[player]
    if prof == nil or delta <= 0 then
        return
    end

    local function bumpList(list: { EventsTasksConfig.TaskDef }, progressMap: { [string]: number })
        for _, t in list do
            if t.metric == metric then
                local prev = progressMap[t.id] or 0
                progressMap[t.id] = math.min(t.target, prev + delta)
            end
        end
    end

    bumpList(EventsTasksConfig.BEGINNER_TASKS, prof.beginnerProgress)
    bumpList(EventsTasksConfig.DAILY_TASKS, prof.dailyProgress)
    bumpList(EventsTasksConfig.BONUS_TASKS, prof.bonusProgress)
    dirtyPlayers[player] = true
end

function DataService.AdvanceSeasonPassProgress(player: Player, roundWinsDelta: number, playtimeDeltaSec: number): ()
    local prof = profiles[player]
    if prof == nil then
        return
    end
    local now = os.time()
    if now < prof.seasonPassPauseUntilUnix then
        return
    end
    if prof.seasonPassTier >= EventsTasksConfig.SEASON_PASS.totalTiers then
        return
    end

    prof.seasonPassRoundWins += roundWinsDelta
    prof.seasonPassPlaytimeSec += playtimeDeltaSec

    local earnedLevel = false
    if prof.seasonPassRoundWins >= EventsTasksConfig.SEASON_PASS.roundWinsPerTier then
        prof.seasonPassRoundWins -= EventsTasksConfig.SEASON_PASS.roundWinsPerTier
        earnedLevel = true
    elseif prof.seasonPassPlaytimeSec >= EventsTasksConfig.SEASON_PASS.playtimeMinutesPerTier * 60 then
        prof.seasonPassPlaytimeSec -= EventsTasksConfig.SEASON_PASS.playtimeMinutesPerTier * 60
        earnedLevel = true
    end

    if earnedLevel then
        prof.seasonPassTier = math.min(EventsTasksConfig.SEASON_PASS.totalTiers, prof.seasonPassTier + 1)
        prof.seasonPassWeeklyLevels += 1
        if prof.seasonPassWeeklyLevels >= EventsTasksConfig.SEASON_PASS.weeklyLevelCapBeforePause then
            prof.seasonPassPauseUntilUnix = now + EventsTasksConfig.SEASON_PASS.weeklyPauseDurationSec
        end
    end
    dirtyPlayers[player] = true
end

function DataService.RecordElimination(
    player: Player,
    weaponId: string,
    isHeadshot: boolean
): ()
    local prof = profiles[player]
    if prof == nil then
        return
    end
    prof.eliminations += 1
    if isHeadshot then
        prof.headshots += 1
        DataService.AdvanceTaskMetric(player, "Headshots", 1)
    end
    prof.weaponElims[weaponId] = (prof.weaponElims[weaponId] or 0) + 1
    DataService.AdvanceTaskMetric(player, "Eliminations", 1)
    DataService.AddXp(player, if isHeadshot then 35 else 25)

    local activeEventId = EventsTasksConfig.ACTIVE_EVENT_ID
    if activeEventId == "2026_spooky" or activeEventId == "2025_spooky" then
        prof.candy += 2
    elseif activeEventId == "2026_summer" then
        prof.pearls += 2
    end
    dirtyPlayers[player] = true
end

function DataService.UnlockWeapon(player: Player, weaponId: string): (boolean, string?)
    local prof = profiles[player]
    if prof == nil then
        return false, "Profile unavailable"
    end
    local spec = WeaponConfig.Get(weaponId)
    if spec == nil then
        return false, "Unknown weapon"
    end
    if prof.ownedWeapons[weaponId] then
        return false, "Already owned"
    end
    if spec.keyCost <= 0 and spec.tier == "Contraband" and spec.bundleUnlock:find("Gamemode Exclusive") ~= nil then
        return false, "Gamemode exclusive weapon"
    end
    if prof.keys < spec.keyCost then
        return false, "Insufficient Keys"
    end
    prof.keys -= spec.keyCost
    prof.ownedWeapons[weaponId] = true
    DataService.AdvanceTaskMetric(player, "WeaponUnlock", 1)
    dirtyPlayers[player] = true
    DataService.SyncProfile(player)
    return true, nil
end

function DataService.SetLoadoutSlot(player: Player, slotIndex: number, weaponId: string, ignoreOwnership: boolean?): (boolean, string?)
    local prof = profiles[player]
    if prof == nil then
        return false, "Profile unavailable"
    end
    if slotIndex < 1 or slotIndex > 4 then
        return false, "Invalid slot"
    end
    local spec = WeaponConfig.Get(weaponId)
    if spec == nil then
        return false, "Unknown weapon"
    end
    local expectedSlots = { "Primary", "Secondary", "Melee", "Utility" }
    if not ignoreOwnership then
        if spec.slot ~= expectedSlots[slotIndex] then
            return false, "Slot mismatch"
        end
        if not prof.ownedWeapons[weaponId] then
            return false, "Weapon not owned"
        end
    end
    prof.equippedLoadout[slotIndex] = weaponId
    dirtyPlayers[player] = true
    DataService.SyncProfile(player)
    return true, nil
end

function DataService.GetWinStreakRecoveryCost(recoveriesUsed: number): number
    local costs = GameConfig.WIN_STREAK_RECOVERY_KEYS
    local idx = math.clamp(recoveriesUsed + 1, 1, #costs)
    return costs[idx]
end

function DataService.RecoverWinStreak(player: Player): (boolean, string?)
    local prof = profiles[player]
    if prof == nil then
        return false, "Profile unavailable"
    end
    local lost = prof.lostStreak
    if lost == nil then
        return false, "No recoverable streak"
    end
    if os.time() - lost.lostAtUnix > GameConfig.WIN_STREAK_RECOVERY_WINDOW_SEC then
        prof.lostStreak = nil
        return false, "Recovery window expired"
    end
    local cost = DataService.GetWinStreakRecoveryCost(lost.recoveriesUsed)
    if prof.keys < cost then
        return false, `Requires {cost} Keys`
    end
    prof.keys -= cost
    prof.winStreak = lost.count
    prof.lostStreak = {
        count = 0,
        lostAtUnix = 0,
        recoveriesUsed = lost.recoveriesUsed + 1,
    }
    dirtyPlayers[player] = true
    DataService.SyncProfile(player)
    return true, nil
end

function DataService.RecordDuelOutcome(
    player: Player,
    won: boolean,
    roundsWon: number,
    mapId: string,
    isStreakEligible: boolean,
    isRanked: boolean
): number?
    local prof = profiles[player]
    if prof == nil then
        return nil
    end

    if not isRanked then
        prof.standardDuelsPlayed += 1
    else
        prof.lastRankedMatchUnix = os.time()
    end

    prof.roundsWon += roundsWon
    prof.mapRoundsWon[mapId] = (prof.mapRoundsWon[mapId] or 0) + roundsWon
    DataService.AdvanceTaskMetric(player, "DuelsPlayed", 1)
    if roundsWon > 0 then
        DataService.AdvanceTaskMetric(player, "RoundsWon", roundsWon)
        DataService.AdvanceSeasonPassProgress(player, roundsWon, 0)
    end

    local endedBigStreak: number? = nil
    if won then
        prof.duelsWon += 1
        DataService.AdvanceTaskMetric(player, "DuelsWon", 1)
        DataService.AddKeys(player, if isRanked then 3 else 2)
        DataService.AddXp(player, 120)
        if isRanked then
            prof.rankedWins += 1
            prof.rankedContractWins += 1
            prof.glory += 25
        end
        if isStreakEligible then
            prof.winStreak += 1
            if prof.winStreak > prof.bestWinStreak then
                prof.bestWinStreak = prof.winStreak
            end
        end
    else
        DataService.AddKeys(player, 1)
        DataService.AddXp(player, 55)
        if isStreakEligible and prof.winStreak > 0 then
            local previousStreak = prof.winStreak
            if previousStreak >= GameConfig.WIN_STREAK_END_BROADCAST_MIN then
                endedBigStreak = previousStreak
            end
            local prevRecoveries = if prof.lostStreak ~= nil then prof.lostStreak.recoveriesUsed else 0
            prof.lostStreak = {
                count = previousStreak,
                lostAtUnix = os.time(),
                recoveriesUsed = prevRecoveries,
            }
            prof.winStreak = 0
        end
    end

    dirtyPlayers[player] = true
    DataService.SyncProfile(player)
    return endedBigStreak
end

function DataService.ApplyRankedEloChange(player: Player, won: boolean, opponentAvgElo: number): number
    local prof = profiles[player]
    if prof == nil then
        return 0
    end
    local today = getUtcDateKey()
    local hasDailyShield = (prof.dailyShieldUsedDate ~= today) and (prof.elo < RankedConfig.DAILY_ELO_SHIELD_BELOW_ELO)
    local isPlacement = prof.placementsDone < RankedConfig.PLACEMENT_MATCHES

    local gain, loss = RankedConfig.ComputeEloDelta(
        if won then prof.elo else opponentAvgElo,
        if won then opponentAvgElo else prof.elo,
        if won then isPlacement else false,
        if won then false else isPlacement,
        hasDailyShield
    )

    if not won and prof.dailyShieldUsedDate ~= today and prof.elo < RankedConfig.DAILY_ELO_SHIELD_BELOW_ELO then
        prof.dailyShieldUsedDate = today
    end

    local delta = if won then gain else -loss
    prof.elo = math.max(0, prof.elo + delta)
    if prof.placementsDone < RankedConfig.PLACEMENT_MATCHES then
        prof.placementsDone += 1
        if prof.placementsDone == RankedConfig.PLACEMENT_MATCHES then
            prof.elo = math.min(prof.elo, RankedConfig.MAX_PLACEMENT_ELO)
        end
    end

    dirtyPlayers[player] = true
    DataService.SyncProfile(player)
    return delta
end

function DataService.CheckRankedEligibility(player: Player): (boolean, string?)
    local prof = profiles[player]
    if prof == nil then
        return false, "Profile unavailable"
    end
    if os.time() < prof.rankedLockoutUntilUnix then
        local rem = math.ceil((prof.rankedLockoutUntilUnix - os.time()) / 60)
        return false, `Ranked penalty active ({rem}m)`
    end
    return RankedConfig.CheckEligibility({
        level = prof.level,
        standardDuelsPlayed = prof.standardDuelsPlayed,
        tasksCompleted = prof.tasksCompleted,
        accountAgeDays = player.AccountAge,
        verifiedAuth = prof.verifiedAuth,
        ageChecked = prof.ageChecked,
        hardwareAttested = prof.hardwareAttested,
        robuxBypassUnlocked = prof.robuxBypassUnlocked,
    })
end

function DataService.ApplyRankedLeavePenalty(player: Player): ()
    local prof = profiles[player]
    if prof == nil then
        return
    end
    prof.rankedLockoutUntilUnix = os.time() + RankedConfig.LEAVE_LOCKOUT_SECONDS
    prof.elo = math.max(0, prof.elo - 35)
    dirtyPlayers[player] = true
    DataService.SyncProfile(player)
end

function DataService.EquipCosmetic(
    player: Player,
    category: string,
    targetKey: string,
    itemId: string
): (boolean, string?)
    local prof = profiles[player]
    if prof == nil then
        return false, "Profile unavailable"
    end
    if category == "Skin" then
        if itemId ~= "" and not prof.ownedSkins[itemId] then
            return false, "Skin not owned"
        end
        local s = SkinsWrapsConfig.GetSkin(itemId)
        local weaponKey = if s ~= nil then s.weaponId else targetKey
        prof.equippedSkins[weaponKey] = if itemId ~= "" then itemId else nil
    elseif category == "Wrap" then
        if itemId ~= "" and not prof.ownedWraps[itemId] then
            return false, "Wrap not owned"
        end
        prof.equippedWraps[targetKey] = if itemId ~= "" then itemId else nil
    elseif category == "Charm" then
        if itemId ~= "" and not prof.ownedCharms[itemId] then
            return false, "Charm not owned"
        end
        prof.equippedCharm = if itemId ~= "" then itemId else nil
    elseif category == "Finisher" then
        if itemId ~= "" and not prof.ownedFinishers[itemId] then
            return false, "Finisher not owned"
        end
        prof.equippedFinisher = if itemId ~= "" then itemId else nil
    elseif category == "Emote" then
        if not prof.ownedEmotes[itemId] then
            return false, "Emote not owned"
        end
        prof.equippedEmotes[1] = itemId
    else
        return false, "Unknown category"
    end

    dirtyPlayers[player] = true
    DataService.SyncProfile(player)
    return true, nil
end

function DataService.UpdateSettings(player: Player, patch: { [string]: unknown }): ()
    local prof = profiles[player]
    if prof == nil then
        return
    end
    applySettingsPatch(prof.settings, patch)
    dirtyPlayers[player] = true
    DataService.SyncProfile(player)
end

function DataService.StartAutosave(): ()
    task.spawn(function()
        while true do
            task.wait(AUTOSAVE_INTERVAL_SEC)
            for _, player in Players:GetPlayers() do
                if dirtyPlayers[player] then
                    savePlayerAsync(player, false)
                end
            end
        end
    end)

    game:BindToClose(function()
        local active = Players:GetPlayers()
        local remaining = #active
        if remaining == 0 then
            return
        end
        for _, player in active do
            task.spawn(function()
                savePlayerAsync(player, true)
                remaining -= 1
            end)
        end
        local startClock = os.clock()
        while remaining > 0 and os.clock() - startClock < 25 do
            task.wait(0.1)
        end
    end)
end

return table.freeze(DataService)
