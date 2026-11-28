--!strict

export type RankedTier = {
    name: string,
    minElo: number,
    topPlayers: number?,
    colorHex: string,
}

export type GloryShopItem = {
    id: string,
    name: string,
    category: "Charm" | "Wrap" | "Finisher" | "Skin",
    gloryCost: number,
}

export type RankedProfileInput = {
    level: number,
    standardDuelsPlayed: number,
    tasksCompleted: number,
    accountAgeDays: number,
    verifiedAuth: boolean,
    ageChecked: boolean,
    hardwareAttested: boolean,
    robuxBypassUnlocked: boolean,
}

local RankedConfig = {}

RankedConfig.QUEUES = table.freeze({ "ranked_1v1", "ranked_2v2", "ranked_3v3" })
RankedConfig.PLACEMENT_MATCHES = 10
RankedConfig.MAX_PLACEMENT_ELO = 2500
RankedConfig.STARTING_ELO = 1000
RankedConfig.DAILY_ELO_SHIELD_BELOW_ELO = 1800
RankedConfig.ONYX_DECAY_MIN_ELO = 3000
RankedConfig.ONYX_DECAY_DAILY_LOSS = 100
RankedConfig.ONYX_DECAY_MIN_GAMES_3DAYS = 10
RankedConfig.PARTY_MAX_ELO_GAP = 400
RankedConfig.NEMESIS_MIN_ELO = 3600
RankedConfig.LEAVE_LOCKOUT_SECONDS = 15 * 60
RankedConfig.BAN_PROPOSED_MAPS = 3
RankedConfig.MAP_BANS_PER_TEAM = 1
RankedConfig.WEAPON_BANS_PER_TEAM = 2
RankedConfig.MAX_LOADOUT_SWAPS_PER_DUEL = 2
RankedConfig.AIM_ASSIST_MULTIPLIER = 0.5
RankedConfig.FORCED_AUTO_SHOOT_MODE = "Dynamic"
RankedConfig.THIRD_PERSON_ALLOWED = false
RankedConfig.RANKED_CONTRACT_WINS_FOR_SKIN = 200

RankedConfig.ELIGIBILITY = table.freeze({
    minLevel = 100,
    minStandardDuels = 10,
    minTasks = 50,
    minAccountAgeDays = 30,
    robuxBypassCost = 200,
})

RankedConfig.TIERS = table.freeze({
    table.freeze({ name = "Unranked", minElo = -9999, topPlayers = nil, colorHex = "#6B7280" }),
    table.freeze({ name = "Bronze I", minElo = 0, topPlayers = nil, colorHex = "#B45309" }),
    table.freeze({ name = "Bronze II", minElo = 200, topPlayers = nil, colorHex = "#B45309" }),
    table.freeze({ name = "Bronze III", minElo = 400, topPlayers = nil, colorHex = "#D97706" }),
    table.freeze({ name = "Silver I", minElo = 600, topPlayers = nil, colorHex = "#94A3B8" }),
    table.freeze({ name = "Silver II", minElo = 800, topPlayers = nil, colorHex = "#CBD5E1" }),
    table.freeze({ name = "Silver III", minElo = 1000, topPlayers = nil, colorHex = "#E2E8F0" }),
    table.freeze({ name = "Gold I", minElo = 1200, topPlayers = nil, colorHex = "#EAB308" }),
    table.freeze({ name = "Gold II", minElo = 1400, topPlayers = nil, colorHex = "#FACC15" }),
    table.freeze({ name = "Gold III", minElo = 1600, topPlayers = nil, colorHex = "#FDE047" }),
    table.freeze({ name = "Platinum I", minElo = 1800, topPlayers = nil, colorHex = "#22D3EE" }),
    table.freeze({ name = "Platinum II", minElo = 2000, topPlayers = nil, colorHex = "#06B6D4" }),
    table.freeze({ name = "Platinum III", minElo = 2200, topPlayers = nil, colorHex = "#0891B2" }),
    table.freeze({ name = "Diamond I", minElo = 2400, topPlayers = nil, colorHex = "#60A5FA" }),
    table.freeze({ name = "Diamond II", minElo = 2600, topPlayers = nil, colorHex = "#3B82F6" }),
    table.freeze({ name = "Diamond III", minElo = 2800, topPlayers = nil, colorHex = "#2563EB" }),
    table.freeze({ name = "Onyx I", minElo = 3000, topPlayers = nil, colorHex = "#334155" }),
    table.freeze({ name = "Onyx II", minElo = 3200, topPlayers = nil, colorHex = "#1E293B" }),
    table.freeze({ name = "Onyx III", minElo = 3400, topPlayers = nil, colorHex = "#0F172A" }),
    table.freeze({ name = "Nemesis", minElo = 3600, topPlayers = nil, colorHex = "#9333EA" }),
    table.freeze({ name = "Archnemesis", minElo = 4000, topPlayers = 200, colorHex = "#FF2A2A" }),
} :: { RankedTier })

local function gloryItem(item: GloryShopItem): GloryShopItem
    return table.freeze(item)
end

RankedConfig.GLORY_SHOP = table.freeze({
    gloryItem({ id = "glory_coin", name = "Glory Coin", category = "Charm", gloryCost = 100 }),
    gloryItem({ id = "glory", name = "Glory", category = "Wrap", gloryCost = 250 }),
    gloryItem({ id = "for_glory", name = "For Glory", category = "Finisher", gloryCost = 500 }),
    gloryItem({ id = "glorious", name = "Glorious", category = "Skin", gloryCost = 900 }),
})

RankedConfig.ARCHNEMESIS_SKINS = table.freeze({
    "arch_katana",
    "arch_crossbow",
    "arch_molotov",
    "arch_uzi",
})

local STARTER_PROTECTED_SET = table.freeze({
    assault_rifle = true,
    handgun = true,
    fists = true,
    grenade = true,
})

function RankedConfig.GetTierForElo(elo: number, placementsDone: number, leaderboardRank: number?): RankedTier
    if placementsDone < RankedConfig.PLACEMENT_MATCHES then
        return RankedConfig.TIERS[1]
    end
    if leaderboardRank ~= nil and leaderboardRank >= 1 and leaderboardRank <= 200 and elo >= RankedConfig.NEMESIS_MIN_ELO then
        return RankedConfig.TIERS[#RankedConfig.TIERS]
    end
    local best = RankedConfig.TIERS[2]
    for i = 2, #RankedConfig.TIERS - 1 do
        local tier = RankedConfig.TIERS[i]
        if elo >= tier.minElo then
            best = tier
        end
    end
    return best
end

function RankedConfig.CheckEligibility(profile: RankedProfileInput): (boolean, string?)
    if profile.robuxBypassUnlocked then
        if profile.level >= RankedConfig.ELIGIBILITY.minLevel then
            return true, nil
        end
        return false, "Requires Level 100"
    end
    if profile.level < RankedConfig.ELIGIBILITY.minLevel then
        return false, "Requires Level 100"
    end
    if profile.standardDuelsPlayed < RankedConfig.ELIGIBILITY.minStandardDuels then
        return false, "Play 10 Standard Duels"
    end
    if profile.tasksCompleted < RankedConfig.ELIGIBILITY.minTasks then
        return false, "Complete 50 Tasks"
    end
    if profile.accountAgeDays < RankedConfig.ELIGIBILITY.minAccountAgeDays then
        return false, "Account must be 30+ days old"
    end
    if not (profile.verifiedAuth and profile.ageChecked and profile.hardwareAttested) then
        return false, "Complete account verification or 200 R$ bypass"
    end
    return true, nil
end

function RankedConfig.CanPartyQueue(elos: { number }, queueId: string): (boolean, string?)
    if #elos == 0 then
        return false, "Empty party"
    end
    local minElo = elos[1]
    local maxElo = elos[1]
    for _, elo in elos do
        if elo >= RankedConfig.NEMESIS_MIN_ELO and queueId ~= "ranked_3v3" then
            return false, "Nemesis+ players must queue Ranked 3v3"
        end
        if elo < minElo then
            minElo = elo
        end
        if elo > maxElo then
            maxElo = elo
        end
    end
    if (maxElo - minElo) > RankedConfig.PARTY_MAX_ELO_GAP then
        return false, `Party ELO spread exceeds {RankedConfig.PARTY_MAX_ELO_GAP}`
    end
    return true, nil
end

function RankedConfig.ComputeEloDelta(
    winnerAvgElo: number,
    loserAvgElo: number,
    winnerIsPlacement: boolean,
    loserIsPlacement: boolean,
    loserHasDailyShield: boolean
): (number, number)
    local expectedWin = 1 / (1 + math.pow(10, (loserAvgElo - winnerAvgElo) / 400))
    local kWin = if winnerIsPlacement then 72 else 36
    local kLose = if loserIsPlacement then 54 else 32
    local winGain = math.max(12, math.round(kWin * (1 - expectedWin)))
    local lossDrop = math.max(10, math.round(kLose * (1 - expectedWin)))
    if loserHasDailyShield and loserAvgElo < RankedConfig.DAILY_ELO_SHIELD_BELOW_ELO then
        lossDrop = 0
    end
    return winGain, lossDrop
end

function RankedConfig.IsWeaponBannable(weaponId: string, allPlayersOwnedCountInSlot: { number }): boolean
    if not STARTER_PROTECTED_SET[weaponId] then
        return true
    end
    for _, ownedCount in allPlayersOwnedCountInSlot do
        if ownedCount <= 4 then
            return false
        end
    end
    return true
end

return table.freeze(RankedConfig)
