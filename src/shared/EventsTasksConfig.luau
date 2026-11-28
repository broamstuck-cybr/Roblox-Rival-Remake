--!strict

export type TaskDef = {
    id: string,
    kind: "Beginner" | "Daily" | "Bonus",
    metric: "DuelsPlayed" | "Eliminations" | "DuelsWon" | "Headshots" | "RoundsWon" | "WeaponUnlock",
    target: number,
    rewardKeys: number,
    titleKey: string,
}

export type EventDef = {
    id: string,
    name: string,
    currency: "Candy" | "Crystals" | "Pearls" | "Keys",
    rushMultiplier: number,
}

local EventsTasksConfig = {}

EventsTasksConfig.DAILY_TASK_REFRESH_ROBUX = 20
EventsTasksConfig.TASK_STREAK_WHEEL_DAYS = table.freeze({ [2] = true, [4] = true, [6] = true, [7] = true })
EventsTasksConfig.MAX_PRIZE_WHEELS_PER_WEEK = 5

EventsTasksConfig.SEASON_PASS = table.freeze({
    totalTiers = 70,
    freeRewards = 69,
    primeRewards = 70,
    roundWinsPerTier = 25,
    playtimeMinutesPerTier = 20,
    weeklyLevelCapBeforePause = 7,
    weeklyPauseDurationSec = 7 * 24 * 3600,
})

EventsTasksConfig.WEAPON_CONTRACT_ELIM_MILESTONES = table.freeze({
    5,
    20,
    100,
    250,
    2000,
    10000,
    20000,
    30000,
    40000,
})

EventsTasksConfig.WEAPON_CONTRACT_MELEE_DIVISOR = 2

EventsTasksConfig.WEAPON_CONTRACT_PLAYTIME_MINUTES = table.freeze({
    5,
    20,
    60,
    360,
    720,
    1440,
    2880,
    4320,
})

EventsTasksConfig.MAP_CONTRACT_ROUND_MILESTONES = table.freeze({
    10,
    40,
    100,
    300,
    600,
    1000,
})

local function taskDef(t: TaskDef): TaskDef
    return table.freeze(t)
end

local function eventDef(e: EventDef): EventDef
    return table.freeze(e)
end

EventsTasksConfig.BEGINNER_TASKS = table.freeze({
    taskDef({ id = "beg_1", kind = "Beginner", metric = "DuelsPlayed", target = 1, rewardKeys = 2, titleKey = "TASK_BEG_PLAY_1" }),
    taskDef({ id = "beg_2", kind = "Beginner", metric = "Eliminations", target = 3, rewardKeys = 2, titleKey = "TASK_BEG_ELIM_3" }),
    taskDef({ id = "beg_3", kind = "Beginner", metric = "DuelsWon", target = 1, rewardKeys = 2, titleKey = "TASK_BEG_WIN_1" }),
    taskDef({ id = "beg_4", kind = "Beginner", metric = "Headshots", target = 3, rewardKeys = 2, titleKey = "TASK_BEG_HS_3" }),
    taskDef({ id = "beg_5", kind = "Beginner", metric = "RoundsWon", target = 5, rewardKeys = 2, titleKey = "TASK_BEG_ROUNDS_5" }),
    taskDef({ id = "beg_6", kind = "Beginner", metric = "WeaponUnlock", target = 1, rewardKeys = 2, titleKey = "TASK_BEG_UNLOCK_1" }),
    taskDef({ id = "beg_7", kind = "Beginner", metric = "Eliminations", target = 10, rewardKeys = 2, titleKey = "TASK_BEG_ELIM_10" }),
    taskDef({ id = "beg_8", kind = "Beginner", metric = "DuelsPlayed", target = 5, rewardKeys = 2, titleKey = "TASK_BEG_PLAY_5" }),
    taskDef({ id = "beg_9", kind = "Beginner", metric = "DuelsWon", target = 3, rewardKeys = 2, titleKey = "TASK_BEG_WIN_3" }),
})

EventsTasksConfig.DAILY_TASKS = table.freeze({
    taskDef({ id = "daily_play_5", kind = "Daily", metric = "DuelsPlayed", target = 5, rewardKeys = 1, titleKey = "TASK_DAILY_PLAY_5" }),
    taskDef({ id = "daily_elim_15", kind = "Daily", metric = "Eliminations", target = 15, rewardKeys = 2, titleKey = "TASK_DAILY_ELIM_15" }),
    taskDef({ id = "daily_win_2", kind = "Daily", metric = "DuelsWon", target = 2, rewardKeys = 3, titleKey = "TASK_DAILY_WIN_2" }),
})

EventsTasksConfig.BONUS_TASKS = table.freeze({
    taskDef({ id = "bonus_play_12", kind = "Bonus", metric = "DuelsPlayed", target = 12, rewardKeys = 1, titleKey = "TASK_BONUS_PLAY_12" }),
    taskDef({ id = "bonus_elim_40", kind = "Bonus", metric = "Eliminations", target = 40, rewardKeys = 2, titleKey = "TASK_BONUS_ELIM_40" }),
    taskDef({ id = "bonus_win_12", kind = "Bonus", metric = "DuelsWon", target = 12, rewardKeys = 3, titleKey = "TASK_BONUS_WIN_12" }),
})

EventsTasksConfig.SEASONAL_EVENTS = table.freeze({
    eventDef({ id = "2024_spooky", name = "2024 Spooky", currency = "Candy", rushMultiplier = 2 }),
    eventDef({ id = "2024_festive", name = "2024 Festive", currency = "Crystals", rushMultiplier = 2 }),
    eventDef({ id = "april_fools_00bandoboy", name = "April Fools (00bandoboy)", currency = "Keys", rushMultiplier = 2 }),
    eventDef({ id = "1st_birthday", name = "1st Birthday", currency = "Keys", rushMultiplier = 2 }),
    eventDef({ id = "2025_spooky", name = "2025 Spooky", currency = "Candy", rushMultiplier = 2 }),
    eventDef({ id = "2025_festive", name = "2025 Festive", currency = "Crystals", rushMultiplier = 2 }),
    eventDef({ id = "2026_valentine", name = "2026 Valentine", currency = "Keys", rushMultiplier = 2 }),
    eventDef({ id = "2026_st_patricks", name = "2026 St. Patrick's", currency = "Keys", rushMultiplier = 2 }),
    eventDef({ id = "2026_summer", name = "2026 Summer", currency = "Pearls", rushMultiplier = 5 }),
    eventDef({ id = "2nd_birthday", name = "2nd Birthday", currency = "Keys", rushMultiplier = 2 }),
    eventDef({ id = "2026_spooky", name = "2026 Spooky", currency = "Candy", rushMultiplier = 5 }),
})

EventsTasksConfig.ACTIVE_EVENT_ID = "2026_spooky"

function EventsTasksConfig.GetContractTargetForSlot(baseMilestone: number, slot: string): number
    if slot == "Melee" then
        return math.max(1, math.floor(baseMilestone / EventsTasksConfig.WEAPON_CONTRACT_MELEE_DIVISOR))
    end
    return baseMilestone
end

return table.freeze(EventsTasksConfig)
