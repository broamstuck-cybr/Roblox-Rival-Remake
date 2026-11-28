--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

export type SlotAmmoState = {
    weaponId: string,
    mag: number,
    reserve: number,
    isReloading: boolean,
    reloadEndTime: number,
    cooldownEndTime: number,
    abilityReadyTime: number,
}

export type MatchSnapshot = {
    active: boolean,
    matchId: string,
    modeId: string,
    mapId: string,
    phase: string,
    phaseEndsAt: number,
    timeRemaining: number,
    roundNumber: number,
    roundsToWin: number,
    scores: { number },
    teams: { [string]: number },
    kills: { [string]: number },
    localTeam: number,
    isRanked: boolean,
    allowThirdPerson: boolean,
    isMatchPoint: boolean,
    isSuddenDeath: boolean,
    isBeginner2v2: boolean,
    botName: string,
    shieldHp: number,
    maxShieldHp: number,
    swapsUsed: number,
    maxSwaps: number,
    bannedWeapons: { [string]: boolean },
}

export type LostStreakInfo = {
    count: number,
    lostAtUnix: number,
    recoveriesUsed: number,
}

export type ProfileSnapshot = {
    keys: number,
    skinTickets: number,
    glory: number,
    candy: number,
    crystals: number,
    pearls: number,
    level: number,
    xp: number,
    winStreak: number,
    bestWinStreak: number,
    lostStreak: LostStreakInfo?,
    elo: number,
    tierName: string,
    tierColorHex: string,
    placementsDone: number,
    rankedContractWins: number,
    rankedLockoutUntilUnix: number,
    ownedWeapons: { [string]: boolean },
    equippedLoadout: { string },
    ownedSkins: { [string]: boolean },
    ownedWraps: { [string]: boolean },
    ownedCharms: { [string]: boolean },
    ownedFinishers: { [string]: boolean },
    ownedEmotes: { [string]: boolean },
    equippedSkins: { [string]: string },
    equippedWraps: { [string]: string },
    equippedCharm: string?,
    equippedFinisher: string?,
    equippedEmotes: { string },
    beginnerProgress: { [string]: number },
    beginnerClaimed: { [string]: boolean },
    dailyProgress: { [string]: number },
    dailyClaimed: { [string]: boolean },
    bonusProgress: { [string]: number },
    bonusClaimed: { [string]: boolean },
    taskStreakDays: number,
    prizeWheels: number,
    seasonPassTier: number,
    seasonPassRoundWins: number,
    seasonPassPlaytimeSec: number,
    weaponElims: { [string]: number },
    mapRoundsWon: { [string]: number },
    dailyShopDate: string,
    dailyShopFreeClaimed: boolean,
    dailyShopRefreshes: number,
    dailyShopPurchased: { [string]: boolean },
    dailyLoginStreak: number,
    settings: GameConfig.PlayerSettings,
}

export type SpectateSnapshot = {
    active: boolean,
    targetUserId: number?,
    mode: string?,
}

export type QueueSnapshot = {
    currentQueue: string?,
    counts: { [string]: number },
}

export type MapVoteSnapshot = {
    candidates: { string },
    counts: { [string]: number },
    chosenMap: string?,
}

export type RankedBanSnapshot = {
    proposedMaps: { string },
    bannedMaps: { string },
    bannedWeapons: { [string]: boolean },
    activeTeam: number,
    phaseEndsAt: number,
}

export type KillfeedEntry = {
    killerUserId: number,
    killerName: string,
    victimUserId: number,
    victimName: string,
    weaponId: string,
    isHeadshot: boolean,
    isWallbang: boolean,
    isAssist: boolean,
    createdAt: number,
}

local function makeDefaultAmmo(weaponId: string): SlotAmmoState
    local spec = WeaponConfig.Get(weaponId)
    return {
        weaponId = weaponId,
        mag = if spec ~= nil then spec.magSize else 0,
        reserve = if spec ~= nil then spec.reserveAmmo else 0,
        isReloading = false,
        reloadEndTime = 0,
        cooldownEndTime = 0,
        abilityReadyTime = 0,
    }
end

local ClientState = {}

ClientState.Profile = {
    keys = 0,
    skinTickets = 0,
    glory = 0,
    candy = 0,
    crystals = 0,
    pearls = 0,
    level = 1,
    xp = 0,
    winStreak = 0,
    bestWinStreak = 0,
    lostStreak = nil,
    elo = 1000,
    tierName = "Unranked",
    tierColorHex = "#6B7280",
    placementsDone = 0,
    rankedContractWins = 0,
    rankedLockoutUntilUnix = 0,
    ownedWeapons = {
        assault_rifle = true,
        handgun = true,
        fists = true,
        grenade = true,
    },
    equippedLoadout = {
        "assault_rifle",
        "handgun",
        "fists",
        "grenade",
    },
    ownedSkins = {},
    ownedWraps = {},
    ownedCharms = {},
    ownedFinishers = {},
    ownedEmotes = { shoulder_brush = true },
    equippedSkins = {},
    equippedWraps = {},
    equippedCharm = nil,
    equippedFinisher = "for_glory",
    equippedEmotes = { "shoulder_brush" },
    beginnerProgress = {},
    beginnerClaimed = {},
    dailyProgress = {},
    dailyClaimed = {},
    bonusProgress = {},
    bonusClaimed = {},
    taskStreakDays = 0,
    prizeWheels = 0,
    seasonPassTier = 0,
    seasonPassRoundWins = 0,
    seasonPassPlaytimeSec = 0,
    weaponElims = {},
    mapRoundsWon = {},
    dailyShopDate = "",
    dailyShopFreeClaimed = false,
    dailyShopRefreshes = 0,
    dailyShopPurchased = {},
    dailyLoginStreak = 0,
    settings = table.clone(GameConfig.DEFAULT_SETTINGS),
} :: ProfileSnapshot

ClientState.Match = {
    active = false,
    matchId = "",
    modeId = "",
    mapId = "lobby",
    phase = "Lobby",
    phaseEndsAt = 0,
    timeRemaining = 0,
    roundNumber = 0,
    roundsToWin = GameConfig.ROUNDS_TO_WIN,
    scores = { 0, 0 },
    teams = {},
    kills = {},
    localTeam = 1,
    isRanked = false,
    allowThirdPerson = true,
    isMatchPoint = false,
    isSuddenDeath = false,
    isBeginner2v2 = false,
    botName = "",
    shieldHp = 0,
    maxShieldHp = 0,
    swapsUsed = 0,
    maxSwaps = 99,
    bannedWeapons = {},
} :: MatchSnapshot

ClientState.Queue = {
    currentQueue = nil,
    counts = {},
} :: QueueSnapshot

ClientState.MapVote = {
    candidates = {},
    counts = {},
    chosenMap = nil,
} :: MapVoteSnapshot

ClientState.RankedBan = {
    proposedMaps = {},
    bannedMaps = {},
    bannedWeapons = {},
    activeTeam = 1,
    phaseEndsAt = 0,
} :: RankedBanSnapshot

ClientState.Spectate = {
    active = false,
    targetUserId = nil,
    mode = nil,
} :: SpectateSnapshot

ClientState.Killfeed = {} :: { KillfeedEntry }

ClientState.EquippedSlot = 1
ClientState.LastWeaponSlot = 2
ClientState.SlotAmmo = {
    [1] = makeDefaultAmmo("assault_rifle"),
    [2] = makeDefaultAmmo("handgun"),
    [3] = makeDefaultAmmo("fists"),
    [4] = makeDefaultAmmo("grenade"),
} :: { [number]: SlotAmmoState }

ClientState.IsAds = false
ClientState.AdsActivatedAt = 0
ClientState.IsThirdPerson = false
ClientState.IsEmotingUntil = 0
ClientState.IsInspecting = false
ClientState.InspectEndTime = 0
ClientState.IsCrouching = false
ClientState.IsSliding = false
ClientState.IsMenuOpen = false
ClientState.OpenMenuName = ""
ClientState.IsScoreboardOpen = false
ClientState.SpecialChargeProgress = 0
ClientState.CurrentSpreadDeg = 0
ClientState.ActiveStatusEffects = {} :: { [string]: number }
ClientState.RangeTrashPromptVisible = false
ClientState.CurrentHealth = GameConfig.DUEL_MAX_HEALTH
ClientState.MaxHealth = GameConfig.DUEL_MAX_HEALTH

local listeners: { [string]: { () -> () } } = {}

function ClientState.Subscribe(topic: string, callback: () -> ()): ()
    local list = listeners[topic]
    if list == nil then
        list = {}
        listeners[topic] = list
    end
    table.insert(list, callback)
end

function ClientState.Notify(topic: string): ()
    local list = listeners[topic]
    if list == nil then
        return
    end
    for _, cb in list do
        cb()
    end
end

function ClientState.ApplyProfileSync(raw: unknown): ()
    if typeof(raw) ~= "table" then
        return
    end
    local data = (raw :: unknown) :: { [string]: unknown }
    for key, val in data do
        if key == "settings" and typeof(val) == "table" then
            local merged = (table.clone(GameConfig.DEFAULT_SETTINGS) :: unknown) :: { [string]: unknown }
            for sKey, sVal in (val :: unknown) :: { [string]: unknown } do
                if merged[sKey] ~= nil and typeof(sVal) == typeof(merged[sKey]) then
                    merged[sKey] = sVal
                end
            end
            ClientState.Profile.settings = (merged :: unknown) :: GameConfig.PlayerSettings
        else
            ((ClientState.Profile :: unknown) :: { [string]: unknown })[key] = val
        end
    end
    if typeof(data.equippedLoadout) == "table" then
        ClientState.SetLoadout(data.equippedLoadout :: { string })
    end
    ClientState.Notify("Profile")
    ClientState.Notify("Settings")
end

function ClientState.ApplyLoadoutState(raw: unknown): ()
    if typeof(raw) ~= "table" then
        return
    end
    local now = os.clock()
    local data = raw :: { [string]: unknown }
    local srvReloadSlot = if typeof(data.reloadingSlot) == "number" then data.reloadingSlot else -1
    local srvReloadRem = if typeof(data.reloadRemainingSec) == "number" then data.reloadRemainingSec else 0
    if typeof(data.equippedLoadout) == "table" then
        local list = data.equippedLoadout :: { string }
        local ammoArr = if typeof(data.ammoInMag) == "table" then data.ammoInMag :: { number } else nil
        local resArr = if typeof(data.reserveAmmo) == "table" then data.reserveAmmo :: { number } else nil
        for slot = 1, 4 do
            local wId = list[slot] or GameConfig.DEFAULT_LOADOUT[slot]
            ClientState.Profile.equippedLoadout[slot] = wId
            local box = ClientState.SlotAmmo[slot]
            local swapped = box == nil or box.weaponId ~= wId
            if swapped then
                box = makeDefaultAmmo(wId)
                ClientState.SlotAmmo[slot] = box
            end
            local prevMag = box.mag
            if ammoArr ~= nil and typeof(ammoArr[slot]) == "number" then
                box.mag = ammoArr[slot]
            end
            if resArr ~= nil and typeof(resArr[slot]) == "number" then
                box.reserve = resArr[slot]
            end
            if swapped or box.mag > prevMag then
                box.isReloading = false
                box.reloadEndTime = 0
            elseif srvReloadSlot == slot and srvReloadRem > 0.02 then
                box.isReloading = true
                box.reloadEndTime = now + srvReloadRem
            elseif not (box.isReloading and now < box.reloadEndTime) then
                box.isReloading = false
            end
        end
    end
    if typeof(data.swapsUsed) == "number" then
        ClientState.Match.swapsUsed = data.swapsUsed
    end
    if typeof(data.maxSwaps) == "number" then
        ClientState.Match.maxSwaps = data.maxSwaps
    end
    if typeof(data.bannedWeapons) == "table" then
        ClientState.Match.bannedWeapons = data.bannedWeapons :: { [string]: boolean }
    end
    ClientState.Notify("Loadout")
    ClientState.Notify("Ammo")
end

function ClientState.ApplyMatchState(raw: unknown): ()
    if typeof(raw) ~= "table" then
        return
    end
    local data = raw :: { [string]: unknown }
    local phase = if typeof(data.phase) == "string" then data.phase else "Lobby"
    ClientState.Match.phase = phase
    ClientState.Match.active = phase ~= "Lobby"
    ClientState.Match.matchId = if typeof(data.matchId) == "string" then data.matchId else ""
    ClientState.Match.modeId = if typeof(data.modeId) == "string" then data.modeId else ""
    ClientState.Match.mapId = if typeof(data.mapId) == "string" then data.mapId else "lobby"
    ClientState.Match.roundNumber = if typeof(data.round) == "number" then data.round else 0
    ClientState.Match.roundsToWin = if typeof(data.maxRounds) == "number" then data.maxRounds else 5
    ClientState.Match.timeRemaining = if typeof(data.timeRemaining) == "number" then data.timeRemaining else 0
    ClientState.Match.phaseEndsAt = os.clock() + ClientState.Match.timeRemaining
    ClientState.Match.scores = if typeof(data.scores) == "table" then data.scores :: { number } else { 0, 0 }
    ClientState.Match.teams = if typeof(data.teams) == "table" then data.teams :: { [string]: number } else {}
    ClientState.Match.kills = if typeof(data.kills) == "table" then data.kills :: { [string]: number } else {}
    ClientState.Match.isRanked = data.isRanked == true
    ClientState.Match.allowThirdPerson = data.allowThirdPerson ~= false
    ClientState.Match.isMatchPoint = data.isMatchPoint == true
    ClientState.Match.isSuddenDeath = data.isSuddenDeath == true
    ClientState.Match.isBeginner2v2 = data.isBeginner2v2 == true
    ClientState.Match.botName = if typeof(data.botName) == "string" then data.botName else ""

    local lp = Players.LocalPlayer
    if lp ~= nil then
        local t = ClientState.Match.teams[tostring(lp.UserId)]
        ClientState.Match.localTeam = if typeof(t) == "number" then t else 1
    end
    if not ClientState.CanUseThirdPerson() and ClientState.IsThirdPerson then
        ClientState.IsThirdPerson = false
    end
    ClientState.Notify("Match")
end

function ClientState.SetLoadout(slotIds: { string }): ()
    for slot = 1, 4 do
        local weaponId = slotIds[slot] or GameConfig.DEFAULT_LOADOUT[slot]
        ClientState.Profile.equippedLoadout[slot] = weaponId
        local prev = ClientState.SlotAmmo[slot]
        if prev == nil or prev.weaponId ~= weaponId then
            ClientState.SlotAmmo[slot] = makeDefaultAmmo(weaponId)
        end
    end
    ClientState.Notify("Loadout")
end

function ClientState.GetEquippedWeaponId(): string
    return ClientState.Profile.equippedLoadout[ClientState.EquippedSlot] or "assault_rifle"
end

function ClientState.GetEquippedSpec(): WeaponConfig.WeaponSpec
    return WeaponConfig.GetOrError(ClientState.GetEquippedWeaponId())
end

function ClientState.GetSlotSpec(slot: number): WeaponConfig.WeaponSpec?
    local weaponId = ClientState.Profile.equippedLoadout[slot]
    if weaponId == nil then
        return nil
    end
    return WeaponConfig.Get(weaponId)
end

function ClientState.IsWeaponScopedStyle(spec: WeaponConfig.WeaponSpec): boolean
    return spec.id == "sniper" or spec.id == "crossbow" or spec.id == "gunblade"
end

function ClientState.IsCircularSniperScope(spec: WeaponConfig.WeaponSpec): boolean
    return spec.id == "sniper" or spec.id == "crossbow"
end

function ClientState.CanUseThirdPerson(): boolean
    if ClientState.Match.active and (ClientState.Match.isRanked or not ClientState.Match.allowThirdPerson) then
        return false
    end
    return true
end

function ClientState.GetTotalPassiveDoubleJumps(): number
    return WeaponConfig.GetTotalPassiveDoubleJumps(ClientState.Profile.equippedLoadout)
end

return ClientState
