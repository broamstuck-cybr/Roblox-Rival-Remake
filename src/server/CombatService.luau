--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ArchKit = require("./ArchKit")
local BallisticsConfig = require("../ReplicatedStorage/Shared/BallisticsConfig")
local CombatMath = require("../ReplicatedStorage/Shared/CombatMath")
local DataService = require("./DataService")
local GameConfig = require("../ReplicatedStorage/Shared/GameConfig")
local LagCompService = require("./LagCompService")
local ProjectileService = require("./ProjectileService")
local Remotes = require("../ReplicatedStorage/Shared/Remotes")
local WeaponConfig = require("../ReplicatedStorage/Shared/WeaponConfig")

export type ActiveMatchContext = {
    matchId: string,
    modeId: string,
    isRanked: boolean,
    isShieldSurge: boolean,
    isBeginner2v2: boolean,
    isCombatAllowed: boolean,
    maxHealth: number,
    teamsByPlayer: { [Player]: number },
    bannedWeapons: { [string]: boolean },
    maxSwaps: number,
    onElimination: (killer: Player?, victim: Player, weaponId: string, isHeadshot: boolean, assistPlayer: Player?) -> (),
    onRangeTargetHit: ((player: Player, targetId: string) -> ())?,
}

export type DuelBotTarget = {
    id: string,
    name: string,
    team: number,
    model: Model,
    humanoid: Humanoid,
    rootPart: BasePart,
    headPart: BasePart,
    hpLabel: TextLabel?,
    hp: number,
    maxHp: number,
    dead: boolean,
    frozenUntil: number,
    slowUntil: number,
    burnUntil: number,
    burnDps: number,
    burnAttacker: Player?,
    blindUntil: number,
    weaponId: string,
    onEliminated: (killer: Player?, weaponId: string, isHeadshot: boolean) -> (),
}

type ActiveDome = {
    id: number,
    owner: Player,
    team: number,
    pos: Vector3,
    radius: number,
    projectorHp: number,
    expiresAt: number,
    model: Model?,
}

type ActiveTripmine = {
    id: number,
    owner: Player,
    team: number,
    pos: Vector3,
    expiresAt: number,
    part: BasePart?,
}

type ActivePortal = {
    aPos: Vector3?,
    bPos: Vector3?,
    lastUseAt: number,
}

type PlayerCombatState = {
    hp: number,
    maxHp: number,
    shieldHp: number,
    maxShieldHp: number,
    lastDamageAt: number,
    equippedSlot: number,
    loadout: { string },
    ammoInMag: { number },
    reserveAmmo: { number },
    lastFireAt: { number },
    burstShotsUsed: { number },
    burstWindowStart: { number },
    lastMeleeAt: number,
    lastEquipAt: number,
    equipReadyAt: number,
    reloadFinishAt: number,
    reloadSlot: number,
    reloadToken: number,
    jungleMagFlipped: boolean,
    swapsUsed: number,
    katanaDeflectUntil: number,
    katanaCooldownUntil: number,
    riotShieldHp: number,
    riotShieldRaised: boolean,
    isCrouching: boolean,
    isAirborne: boolean,
    serverImmobilized: boolean,
    prevRootPos: Vector3?,
    warHornUntil: number,
    frozenUntil: number,
    slowUntil: number,
    slowPct: number,
    slowStacks: number,
    thawArmorUntil: number,
    burnUntil: number,
    burnDps: number,
    burnAttacker: Player?,
    blindUntil: number,
    stunUntil: number,
    grapplerCooldownUntil: number,
    warHornCooldownUntil: number,
    medkitCooldownUntil: number,
    trowelCooldownUntil: number,
    maulSlamCooldownUntil: number,
    rngDiceRolls: number,
    trowelParts: { BasePart },
    jumpPadParts: { BasePart },
    portal: ActivePortal,
    lastAttacker: Player?,
    lastAssistPlayer: Player?,
    lastDamagedByWeapon: string,
    lastHeadshot: boolean,
    lastHitTimeByRate: number,
    rateBucket: number,
    dead: boolean,
}

local CombatService = {}

local states: { [Player]: PlayerCombatState? } = {}
local activeContext: ActiveMatchContext? = nil
local worldDataRef: ArchKit.ExportedWorldData? = nil
local duelBots: { DuelBotTarget } = {}
local activeDomes: { ActiveDome } = {}
local activeTripmines: { ActiveTripmine } = {}
local nextDeployableId = 1
local heartbeatConn: RBXScriptConnection? = nil
local rangeTargetCallback: ((Player, string) -> ())? = nil
local lastJumpPadTriggerAt: { [Player]: number? } = {}

local function isFiniteNumber(v: number): boolean
    return v == v and math.abs(v) < math.huge
end

local function isFiniteVector3(v: Vector3): boolean
    return isFiniteNumber(v.X) and isFiniteNumber(v.Y) and isFiniteNumber(v.Z)
end

local function getOrCreateState(player: Player): PlayerCombatState
    local existing = states[player]
    if existing ~= nil then
        return existing
    end
    local prof = DataService.GetProfile(player)
    local loadout = if prof ~= nil then table.clone(prof.equippedLoadout) else table.clone(GameConfig.DEFAULT_LOADOUT)
    local created: PlayerCombatState = {
        hp = GameConfig.DUEL_MAX_HEALTH,
        maxHp = GameConfig.DUEL_MAX_HEALTH,
        shieldHp = 0,
        maxShieldHp = 0,
        lastDamageAt = 0,
        equippedSlot = 1,
        loadout = loadout,
        ammoInMag = { 20, 13, 0, 1 },
        reserveAmmo = { 100, 91, 0, 0 },
        lastFireAt = { 0, 0, 0, 0 },
        burstShotsUsed = { 0, 0, 0, 0 },
        burstWindowStart = { 0, 0, 0, 0 },
        lastMeleeAt = 0,
        lastEquipAt = 0,
        equipReadyAt = 0,
        reloadFinishAt = 0,
        reloadSlot = 0,
        reloadToken = 0,
        jungleMagFlipped = false,
        swapsUsed = 0,
        katanaDeflectUntil = 0,
        katanaCooldownUntil = 0,
        riotShieldHp = BallisticsConfig.RIOT_SHIELD_MAX_HP,
        riotShieldRaised = false,
        isCrouching = false,
        isAirborne = false,
        serverImmobilized = false,
        prevRootPos = nil,
        warHornUntil = 0,
        frozenUntil = 0,
        slowUntil = 0,
        slowPct = 0,
        slowStacks = 0,
        thawArmorUntil = 0,
        burnUntil = 0,
        burnDps = 0,
        burnAttacker = nil,
        blindUntil = 0,
        stunUntil = 0,
        grapplerCooldownUntil = 0,
        warHornCooldownUntil = 0,
        medkitCooldownUntil = 0,
        trowelCooldownUntil = 0,
        maulSlamCooldownUntil = 0,
        rngDiceRolls = 0,
        trowelParts = {},
        jumpPadParts = {},
        portal = { aPos = nil, bPos = nil, lastUseAt = 0 },
        lastAttacker = nil,
        lastAssistPlayer = nil,
        lastDamagedByWeapon = "assault_rifle",
        lastHeadshot = false,
        lastHitTimeByRate = 0,
        rateBucket = 0,
        dead = false,
    }
    states[player] = created
    return created
end

local function refillSlotAmmo(st: PlayerCombatState, slot: number): ()
    local weaponId = st.loadout[slot]
    local spec = WeaponConfig.Get(weaponId)
    if spec == nil then
        st.ammoInMag[slot] = 0
        st.reserveAmmo[slot] = 0
        return
    end
    st.ammoInMag[slot] = spec.magSize
    st.reserveAmmo[slot] = spec.reserveAmmo
end

local function syncLoadoutToClient(player: Player, st: PlayerCombatState): ()
    local ctx = activeContext
    local reloadRem = if st.reloadSlot > 0 then math.max(0, st.reloadFinishAt - os.clock()) else 0
    Remotes.Get("LoadoutState"):FireClient(player, {
        equippedLoadout = st.loadout,
        equippedSlot = st.equippedSlot,
        ammoInMag = st.ammoInMag,
        reserveAmmo = st.reserveAmmo,
        reloadingSlot = st.reloadSlot,
        reloadRemainingSec = reloadRem,
        swapsUsed = st.swapsUsed,
        maxSwaps = if ctx ~= nil then ctx.maxSwaps else 99,
        bannedWeapons = if ctx ~= nil then ctx.bannedWeapons else {},
    })
end

local function applyPlayerMoveSpeed(player: Player, st: PlayerCombatState, forceSync: boolean?): ()
    local char = player.Character
    if char == nil then
        return
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum == nil then
        return
    end
    local now = os.clock()
    local immobilized = now < st.frozenUntil or now < st.stunUntil
    if immobilized then
        if not st.serverImmobilized or forceSync then
            st.serverImmobilized = true
            hum.WalkSpeed = 0
            hum.JumpHeight = 0
        end
        return
    end
    -- WHY: Avoid writing WalkSpeed every server Heartbeat so server replication never fights client sprint/crouch/ADS
    if st.serverImmobilized or forceSync then
        st.serverImmobilized = false
        hum.JumpHeight = GameConfig.PHYSICS.jumpHeightStuds
        local spec = WeaponConfig.Get(st.loadout[st.equippedSlot])
        local weaponMod = if spec ~= nil then (1 + spec.moveSpeedModifierPct / 100) else 1
        local hornMult = if now < st.warHornUntil then (1 + BallisticsConfig.WAR_HORN_SPEED_BOOST_PCT / 100) else 1
        local slowMult = if now < st.slowUntil then (1 - math.clamp(st.slowPct, 0, 0.7)) else 1
        hum.WalkSpeed = math.max(4, GameConfig.PHYSICS.sprintSpeedStuds * weaponMod * hornMult * slowMult)
    end
end

function CombatService.AreEnemies(a: Player, b: Player): boolean
    if a == b then
        return false
    end
    local ctx = activeContext
    if ctx == nil then
        return false
    end
    local teamA = ctx.teamsByPlayer[a]
    local teamB = ctx.teamsByPlayer[b]
    if teamA == nil or teamB == nil then
        return false
    end
    return teamA ~= teamB
end

function CombatService.SetWorldData(data: ArchKit.ExportedWorldData): ()
    worldDataRef = data
end

function CombatService.IsPlayerInActiveMatch(player: Player): boolean
    local ctx = activeContext
    return ctx ~= nil and ctx.teamsByPlayer[player] ~= nil
end

function CombatService.SetRangeTargetCallback(cb: ((Player, string) -> ())?): ()
    rangeTargetCallback = cb
end

function CombatService.ClearDeployablesForRound(): ()
    for _, dome in activeDomes do
        if dome.model ~= nil and dome.model.Parent ~= nil then
            dome.model:Destroy()
        end
    end
    table.clear(activeDomes)
    for _, tm in activeTripmines do
        if tm.part ~= nil and tm.part.Parent ~= nil then
            tm.part:Destroy()
        end
    end
    table.clear(activeTripmines)
    ProjectileService.ClearAll()
end

function CombatService.SetActiveMatchContext(ctx: ActiveMatchContext?): ()
    activeContext = ctx
    CombatService.ClearDeployablesForRound()
    if ctx == nil then
        table.clear(duelBots)
    end
end

function CombatService.SetCombatAllowed(allowed: boolean): ()
    if activeContext ~= nil then
        activeContext.isCombatAllowed = allowed
    end
end

function CombatService.RegisterDuelBot(bot: DuelBotTarget): ()
    table.insert(duelBots, bot)
end

function CombatService.ClearDuelBots(): ()
    table.clear(duelBots)
end

function CombatService.SyncPlayerState(player: Player): ()
    local st = states[player]
    if st ~= nil then
        syncLoadoutToClient(player, st)
    end
end

function CombatService.DamageDuelBot(
    attacker: Player,
    bot: DuelBotTarget,
    weaponSpec: WeaponConfig.WeaponSpec,
    rawDamage: number,
    isHeadshot: boolean,
    hitPos: Vector3
): boolean
    if bot.dead or rawDamage <= 0 then
        return false
    end
    local ctx = activeContext
    if ctx ~= nil then
        local aTeam = ctx.teamsByPlayer[attacker]
        if aTeam ~= nil and aTeam == bot.team then
            return false
        end
    end

    local now = os.clock()
    local finalDamage = rawDamage
    if now < bot.frozenUntil then
        finalDamage *= (1 - BallisticsConfig.FREEZE_RAY_DAMAGE_REDUCTION)
    end

    bot.hp = math.max(0, bot.hp - finalDamage)
    if bot.humanoid.Parent ~= nil then
        bot.humanoid.Health = bot.hp
    end
    if bot.hpLabel ~= nil then
        bot.hpLabel.Text = `{bot.name} • {math.ceil(bot.hp)} HP`
    end

    local killed = bot.hp <= 0
    local inSmoke = ProjectileService.IsPointInSmoke(hitPos)
    Remotes.Get("DamageFeedback"):FireClient(
        attacker,
        -1,
        math.round(finalDamage * 10) / 10,
        isHeadshot,
        killed,
        hitPos,
        weaponSpec.id,
        if inSmoke then "Smoked" else nil
    )

    if killed then
        bot.dead = true
        bot.onEliminated(attacker, weaponSpec.id, isHeadshot)
    end
    return true
end

function CombatService.ApplyBotDamageToPlayer(
    bot: DuelBotTarget,
    victim: Player,
    weaponSpec: WeaponConfig.WeaponSpec,
    rawDamage: number,
    isHeadshot: boolean,
    hitPos: Vector3
): boolean
    local st = states[victim]
    if st == nil or st.dead or rawDamage <= 0 then
        return false
    end
    local now = os.clock()

    -- Katana deflect reflects bot shots right back into the bot
    if now < st.katanaDeflectUntil and not weaponSpec.bypassKatanaDeflect then
        Remotes.Get("DamageFeedback"):FireClient(victim, -1, 0, false, false, hitPos, weaponSpec.id, "KatanaDeflect")
        CombatService.DamageDuelBot(victim, bot, weaponSpec, rawDamage, isHeadshot, bot.rootPart.Position)
        Remotes.Get("WeaponFx"):FireAllClients(victim.UserId, weaponSpec.id, hitPos, bot.rootPart.Position, Vector3.yAxis, true, true, isHeadshot)
        return false
    end

    -- Riot Shield directional block against bot gunfire
    local victimWeaponId = st.loadout[st.equippedSlot]
    local hasRiotShield = false
    for _, id in st.loadout do
        if id == "riot_shield" then
            hasRiotShield = true
            break
        end
    end
    if hasRiotShield and st.riotShieldHp > 0 and not weaponSpec.bypassRiotShield then
        local vChar = victim.Character
        local vRoot = if vChar ~= nil then vChar:FindFirstChild("HumanoidRootPart") else nil
        if vRoot ~= nil and vRoot:IsA("BasePart") then
            local toBot = bot.rootPart.Position - vRoot.Position
            if toBot.Magnitude > 0.1 then
                local dot = vRoot.CFrame.LookVector:Dot(toBot.Unit)
                local frontArc = if st.riotShieldRaised then 0.2 else 0.45
                local shieldActive = (victimWeaponId == "riot_shield" and dot > frontArc)
                    or (victimWeaponId ~= "riot_shield" and dot < -0.55)
                if shieldActive then
                    st.riotShieldHp = math.max(0, st.riotShieldHp - rawDamage)
                    Remotes.Get("DamageFeedback"):FireClient(victim, victim.UserId, 0, false, false, hitPos, weaponSpec.id, "RiotShield")
                    return false
                end
            end
        end
    end

    local finalDamage = rawDamage
    if now < st.frozenUntil or now < st.thawArmorUntil then
        finalDamage *= (1 - BallisticsConfig.FREEZE_RAY_DAMAGE_REDUCTION)
    end

    st.lastDamageAt = now
    st.lastDamagedByWeapon = weaponSpec.id
    st.lastHeadshot = isHeadshot

    local remaining = finalDamage
    if st.shieldHp > 0 then
        local absorbed = math.min(st.shieldHp, remaining)
        st.shieldHp -= absorbed
        remaining -= absorbed
    end
    st.hp = math.max(0, st.hp - remaining)

    local char = victim.Character
    if char ~= nil then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum ~= nil then
            hum.Health = st.hp + st.shieldHp
        end
    end

    if st.hp <= 0 then
        st.dead = true
        local ctx = activeContext
        if ctx ~= nil then
            ctx.onElimination(nil, victim, weaponSpec.id, isHeadshot, nil)
        end
    end
    return true
end

function CombatService.ResetPlayerForRound(
    player: Player,
    loadoutOverride: { string }?,
    maxHealthOverride: number?
): ()
    local st = getOrCreateState(player)
    local ctx = activeContext
    local maxHp = maxHealthOverride or (if ctx ~= nil then ctx.maxHealth else GameConfig.DUEL_MAX_HEALTH)

    if loadoutOverride ~= nil and #loadoutOverride == 4 then
        st.loadout = table.clone(loadoutOverride)
    else
        local prof = DataService.GetProfile(player)
        if prof ~= nil then
            st.loadout = table.clone(prof.equippedLoadout)
        end
    end

    st.maxHp = if ctx ~= nil and ctx.isShieldSurge then GameConfig.SHIELD_SURGE_BASE_HP else maxHp
    st.hp = st.maxHp
    st.maxShieldHp = if ctx ~= nil and ctx.isShieldSurge then GameConfig.SHIELD_SURGE_SHIELD_HP else 0
    st.shieldHp = st.maxShieldHp
    st.equippedSlot = 1
    st.equipReadyAt = 0
    st.lastMeleeAt = 0
    st.reloadFinishAt = 0
    st.reloadSlot = 0
    st.reloadToken += 1
    st.jungleMagFlipped = false
    st.swapsUsed = 0
    st.katanaDeflectUntil = 0
    st.katanaCooldownUntil = 0
    st.riotShieldHp = BallisticsConfig.RIOT_SHIELD_MAX_HP
    st.riotShieldRaised = false
    st.isCrouching = false
    st.isAirborne = false
    st.serverImmobilized = false
    st.prevRootPos = nil
    st.warHornUntil = 0
    st.frozenUntil = 0
    st.slowUntil = 0
    st.slowPct = 0
    st.slowStacks = 0
    st.thawArmorUntil = 0
    st.burnUntil = 0
    st.blindUntil = 0
    st.stunUntil = 0
    st.grapplerCooldownUntil = 0
    st.warHornCooldownUntil = 0
    st.medkitCooldownUntil = 0
    st.trowelCooldownUntil = 0
    st.maulSlamCooldownUntil = 0
    st.rngDiceRolls = 0
    st.lastAttacker = nil
    st.lastAssistPlayer = nil
    st.dead = false
    st.portal = { aPos = nil, bPos = nil, lastUseAt = 0 }

    for _, p in st.trowelParts do
        if p.Parent ~= nil then
            p:Destroy()
        end
    end
    table.clear(st.trowelParts)
    for _, p in st.jumpPadParts do
        if p.Parent ~= nil then
            p:Destroy()
        end
    end
    table.clear(st.jumpPadParts)

    for slot = 1, 4 do
        refillSlotAmmo(st, slot)
        st.lastFireAt[slot] = 0
        st.burstShotsUsed[slot] = 0
        st.burstWindowStart[slot] = 0
    end

    local char = player.Character
    if char ~= nil then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum ~= nil then
            hum.MaxHealth = st.maxHp + st.maxShieldHp
            hum.Health = st.hp + st.shieldHp
        end
    end
    applyPlayerMoveSpeed(player, st, true)
    syncLoadoutToClient(player, st)
end

function CombatService.HealPlayer(player: Player, amount: number): ()
    local st = states[player]
    if st == nil or st.dead or amount <= 0 then
        return
    end
    st.hp = math.min(st.maxHp, st.hp + amount)
    local char = player.Character
    if char ~= nil then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum ~= nil then
            hum.Health = st.hp + st.shieldHp
        end
    end
end

function CombatService.ApplyBlastImpulseToPlayer(player: Player, impulse: Vector3): ()
    if impulse.Magnitude <= 0.1 then
        return
    end
    local char = player.Character
    if char ~= nil then
        local root = char:FindFirstChild("HumanoidRootPart")
        if root ~= nil and root:IsA("BasePart") then
            root.AssemblyLinearVelocity += impulse
        end
    end
    Remotes.Get("AbilityEffect"):FireClient(player, player.UserId, "BlastImpulse", { impulse = impulse })
end

function CombatService.ApplyStatusEffectToPlayer(
    attacker: Player?,
    victim: Player,
    effectType: "Freeze" | "Slow" | "Burn" | "Blind" | "Stun" | "SpeedBoost" | "Shield" | "Smoke" | "Warped",
    durationSec: number,
    magnitude: number
): ()
    local st = states[victim]
    if st == nil or st.dead then
        return
    end
    local now = os.clock()
    if effectType == "Freeze" then
        st.frozenUntil = now + durationSec
        st.slowUntil = now + durationSec + BallisticsConfig.FREEZE_RAY_SLOW_SEC
        st.slowPct = BallisticsConfig.FREEZE_RAY_SLOW_SPEED_MULT
        st.thawArmorUntil = now + durationSec + BallisticsConfig.FREEZE_RAY_POST_THAW_REDUCTION_SEC
    elseif effectType == "Slow" then
        st.slowUntil = now + durationSec
        st.slowPct = math.max(st.slowPct, magnitude)
    elseif effectType == "Burn" then
        st.burnUntil = now + durationSec
        st.burnDps = magnitude
        st.burnAttacker = attacker
    elseif effectType == "Blind" then
        st.blindUntil = now + durationSec
    elseif effectType == "Stun" then
        st.stunUntil = now + durationSec
    elseif effectType == "SpeedBoost" then
        st.warHornUntil = now + durationSec
    end
    applyPlayerMoveSpeed(victim, st)
    Remotes.Get("StatusEffect"):FireAllClients(victim.UserId, effectType, durationSec, magnitude)
end

function CombatService.ApplyHitDamage(
    attacker: Player,
    victim: Player,
    weaponSpec: WeaponConfig.WeaponSpec,
    rawDamage: number,
    isHeadshot: boolean,
    hitPos: Vector3,
    canBypassShield: boolean,
    canBypassDeflect: boolean
): boolean
    local st = states[victim]
    if st == nil or st.dead or rawDamage <= 0 then
        return false
    end

    local now = os.clock()

    -- Katana active deflect reflects bullets back at 100% original damage
    if attacker ~= victim and now < st.katanaDeflectUntil and not canBypassDeflect then
        Remotes.Get("DamageFeedback"):FireClient(attacker, victim.UserId, 0, false, false, hitPos, weaponSpec.id, "KatanaDeflect")
        Remotes.Get("DamageFeedback"):FireClient(victim, victim.UserId, 0, false, false, hitPos, weaponSpec.id, "KatanaDeflect")
        CombatService.ApplyHitDamage(victim, attacker, weaponSpec, rawDamage, isHeadshot, hitPos, false, true)
        return false
    end

    -- Riot Shield directional check (front when held, back when stowed)
    local victimWeaponId = st.loadout[st.equippedSlot]
    local hasRiotShield = false
    for _, id in st.loadout do
        if id == "riot_shield" then
            hasRiotShield = true
            break
        end
    end
    if attacker ~= victim and hasRiotShield and st.riotShieldHp > 0 and not canBypassShield then
        local vChar = victim.Character
        local vRoot = if vChar ~= nil then vChar:FindFirstChild("HumanoidRootPart") else nil
        if vRoot ~= nil and vRoot:IsA("BasePart") then
            local toAttacker = hitPos - vRoot.Position
            if toAttacker.Magnitude > 0.1 then
                local dot = vRoot.CFrame.LookVector:Dot(toAttacker.Unit)
                local frontArc = if st.riotShieldRaised then 0.2 else 0.45
                local shieldActive = (victimWeaponId == "riot_shield" and dot > frontArc)
                    or (victimWeaponId ~= "riot_shield" and dot < -0.55)
                if shieldActive then
                    st.riotShieldHp = math.max(0, st.riotShieldHp - rawDamage)
                    Remotes.Get("DamageFeedback"):FireClient(attacker, victim.UserId, 0, false, false, hitPos, weaponSpec.id, "RiotShield")
                    return false
                end
            end
        end
    end

    local finalDamage = rawDamage
    if now < st.frozenUntil or now < st.thawArmorUntil then
        finalDamage *= (1 - BallisticsConfig.FREEZE_RAY_DAMAGE_REDUCTION)
    end

    st.lastDamageAt = now
    if attacker ~= victim then
        if st.lastAttacker ~= nil and st.lastAttacker ~= attacker then
            st.lastAssistPlayer = st.lastAttacker
        end
        st.lastAttacker = attacker
        st.lastDamagedByWeapon = weaponSpec.id
        st.lastHeadshot = isHeadshot
    end

    local remaining = finalDamage
    if st.shieldHp > 0 then
        local absorbed = math.min(st.shieldHp, remaining)
        st.shieldHp -= absorbed
        remaining -= absorbed
    end
    st.hp = math.max(0, st.hp - remaining)

    local char = victim.Character
    if char ~= nil then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum ~= nil then
            hum.Health = st.hp + st.shieldHp
        end
    end

    local killed = st.hp <= 0
    local inSmoke = ProjectileService.IsPointInSmoke(hitPos)
    Remotes.Get("DamageFeedback"):FireClient(
        attacker,
        victim.UserId,
        math.round(finalDamage * 10) / 10,
        isHeadshot,
        killed,
        hitPos,
        weaponSpec.id,
        if inSmoke then "Smoked" else nil
    )

    if killed then
        st.dead = true
        local ctx = activeContext
        if ctx ~= nil then
            ctx.onElimination(
                if attacker ~= victim then attacker else st.lastAttacker,
                victim,
                weaponSpec.id,
                isHeadshot,
                st.lastAssistPlayer
            )
        end
    end

    return true
end

function CombatService.DamageWorldProp(
    attacker: Player,
    part: BasePart,
    amount: number,
    hitPos: Vector3,
    isHeadshot: boolean?,
    weaponSpec: WeaponConfig.WeaponSpec?
): boolean
    local wSpec = weaponSpec or WeaponConfig.GetOrError("assault_rifle")
    local isHead = if isHeadshot ~= nil then isHeadshot else (part.Name == "Head")

    -- Check active Duel Bots first
    for _, bot in duelBots do
        if not bot.dead and part:IsDescendantOf(bot.model) then
            return CombatService.DamageDuelBot(attacker, bot, wSpec, amount, isHead, hitPos)
        end
    end

    local wd = worldDataRef
    if wd == nil then
        return false
    end

    if part:GetAttribute("IsExplosiveBarrel") == true and part:GetAttribute("BarrelDestroyed") ~= true then
        local curHp = (part:GetAttribute("Health") :: number?) or 50
        local nextHp = curHp - amount
        part:SetAttribute("Health", nextHp)
        if nextHp <= 0 then
            part:SetAttribute("BarrelDestroyed", true)
            part.Transparency = 1
            part.CanCollide = false
            local spec = WeaponConfig.GetOrError("grenade")
            Remotes.Get("ProjectileImpact"):FireAllClients(0, part.Position, Vector3.yAxis, "explosive_barrel", 16)
            for _, target in Players:GetPlayers() do
                local tChar = target.Character
                local tRoot = if tChar ~= nil then tChar:FindFirstChild("HumanoidRootPart") else nil
                if tRoot ~= nil and tRoot:IsA("BasePart") then
                    local dist = (tRoot.Position - part.Position).Magnitude
                    if dist <= 16 then
                        local splash = CombatMath.ComputeSplashDamage(75, 25, dist, 16)
                        CombatService.ApplyHitDamage(attacker, target, spec, splash, false, tRoot.Position, true, true)
                        CombatService.ApplyBlastImpulseToPlayer(
                            target,
                            CombatMath.ComputeBlastImpulse(part.Position, tRoot.Position, 16, 85, 20)
                        )
                    end
                end
            end
            for _, bot in duelBots do
                if not bot.dead then
                    local dist = (bot.rootPart.Position - part.Position).Magnitude
                    if dist <= 16 then
                        local splash = CombatMath.ComputeSplashDamage(75, 25, dist, 16)
                        CombatService.DamageDuelBot(attacker, bot, spec, splash, false, bot.rootPart.Position)
                    end
                end
            end
        end
        return true
    end

    if part:GetAttribute("IsBreakableWindow") == true and part:GetAttribute("Broken") ~= true then
        part:SetAttribute("Broken", true)
        part.Transparency = 1
        part.CanCollide = false
        return true
    end

    -- Check Shooting Range bots (Red150 + InfiniteDps)
    for _, bot in wd.rangeBots do
        if part:IsDescendantOf(bot.model) then
            local now = os.clock()
            if bot.kind == "Red150" then
                if bot.model:GetAttribute("Respawning") == true then
                    return true
                end
                local nextHp = math.max(0, bot.humanoid.Health - amount)
                bot.humanoid.Health = if nextHp <= 0 then 0.01 else nextHp
                local killed = nextHp <= 0
                if bot.dpsLabel ~= nil then
                    bot.dpsLabel.Text = if killed then "ELIMINATED" else `{math.ceil(nextHp)} / 150 HP`
                end
                Remotes.Get("DamageFeedback"):FireClient(attacker, 0, math.round(amount * 10) / 10, isHead, killed, hitPos, wSpec.id, nil)
                if killed then
                    bot.model:SetAttribute("Respawning", true)
                    for _, desc in bot.model:GetDescendants() do
                        if desc:IsA("BasePart") then
                            desc.Transparency = 1
                            desc.CanQuery = false
                        end
                    end
                    task.delay(2.0, function()
                        if bot.model.Parent ~= nil then
                            bot.humanoid.MaxHealth = 150
                            bot.humanoid.Health = 150
                            bot.model:PivotTo(bot.spawnCFrame)
                            for _, desc in bot.model:GetDescendants() do
                                if desc:IsA("BasePart") then
                                    desc.Transparency = 0
                                    desc.CanQuery = true
                                end
                            end
                            bot.model:SetAttribute("Respawning", false)
                            if bot.dpsLabel ~= nil then
                                bot.dpsLabel.Text = "150 HP"
                            end
                        end
                    end)
                end
            else
                if now - bot.lastHitTime > 3.0 then
                    bot.totalDamage = 0
                end
                bot.lastHitTime = now
                bot.totalDamage += amount
                if bot.dpsLabel ~= nil then
                    bot.dpsLabel.Text = `TOTAL: {math.round(bot.totalDamage)} | DPS: {math.round(amount * 4)}`
                end
                Remotes.Get("DamageFeedback"):FireClient(attacker, 0, math.round(amount * 10) / 10, isHead, false, hitPos, wSpec.id, nil)
            end
            return true
        end
    end

    -- Check tilted cross targets for Shady Chicken secret unlock
    for _, target in wd.rangeTargets do
        if part == target.part then
            target.hitCount += 1
            local ctx = activeContext
            if ctx ~= nil and ctx.onRangeTargetHit ~= nil then
                ctx.onRangeTargetHit(attacker, target.id)
            elseif rangeTargetCallback ~= nil then
                rangeTargetCallback(attacker, target.id)
            end
            Remotes.Get("DamageFeedback"):FireClient(attacker, 0, math.round(amount * 10) / 10, true, true, hitPos, wSpec.id, nil)
            return true
        end
    end

    return false
end

local function damageBotsInRadius(
    attacker: Player,
    center: Vector3,
    radius: number,
    maxDamage: number,
    weaponSpec: WeaponConfig.WeaponSpec,
    statusEffect: string?,
    statusDuration: number?
): ()
    local now = os.clock()
    for _, bot in duelBots do
        if not bot.dead then
            local dist = (bot.rootPart.Position - center).Magnitude
            if dist <= radius then
                if statusEffect == "Freeze" then
                    local dur = statusDuration or BallisticsConfig.FREEZE_RAY_FREEZE_SEC
                    bot.frozenUntil = math.max(bot.frozenUntil, now + dur)
                    bot.slowUntil = math.max(bot.slowUntil, now + dur + BallisticsConfig.FREEZE_RAY_SLOW_SEC)
                elseif statusEffect == "Blind" then
                    bot.blindUntil = math.max(bot.blindUntil, now + (statusDuration or BallisticsConfig.FLASHBANG_BLIND_SEC))
                elseif statusEffect == "Burn" then
                    bot.burnUntil = math.max(bot.burnUntil, now + (statusDuration or 2.0))
                    bot.burnDps = 12.5
                    bot.burnAttacker = attacker
                end
                if maxDamage > 0 then
                    local splash = CombatMath.ComputeSplashDamage(maxDamage, maxDamage * 0.25, dist, radius)
                    if splash > 0 then
                        CombatService.DamageDuelBot(attacker, bot, weaponSpec, splash, false, bot.rootPart.Position)
                    end
                end
            end
        end
    end

    local wd = worldDataRef
    if wd ~= nil and maxDamage > 0 then
        for _, rBot in wd.rangeBots do
            local dist = (rBot.rootPart.Position - center).Magnitude
            if dist <= radius then
                local splash = CombatMath.ComputeSplashDamage(maxDamage, maxDamage * 0.25, dist, radius)
                if splash > 0 then
                    CombatService.DamageWorldProp(attacker, rBot.rootPart, splash, rBot.rootPart.Position, false, weaponSpec)
                end
            end
        end
    end
end

local function checkRateLimit(st: PlayerCombatState, now: number): boolean
    local elapsed = now - st.lastHitTimeByRate
    st.lastHitTimeByRate = now
    st.rateBucket = math.max(0, st.rateBucket - elapsed * 25) + 1
    return st.rateBucket <= 40
end

local function isBlockedByHolodome(origin: Vector3, hitDist: number, unitDir: Vector3, spec: WeaponConfig.WeaponSpec): (boolean, ActiveDome?)
    local endPos = origin + unitDir * hitDist
    for _, dome in activeDomes do
        local startIn = (origin - dome.pos).Magnitude <= dome.radius
        local endIn = (endPos - dome.pos).Magnitude <= dome.radius
        if startIn ~= endIn and not CombatMath.CanWeaponBypass(spec, "Holodome") then
            return true, dome
        end
    end
    return false, nil
end

local hitscanRayParams = RaycastParams.new()
hitscanRayParams.FilterType = Enum.RaycastFilterType.Exclude

local function executeHitscanRay(
    player: Player,
    spec: WeaponConfig.WeaponSpec,
    origin: Vector3,
    dir: Vector3,
    isScoped: boolean,
    damageOverride: number?,
    pierceMax: number,
    bouncesLeft: number
): ()
    local char = player.Character
    local pingSec = math.clamp(player:GetNetworkPing(), 0, BallisticsConfig.LAG_COMP_MAX_SEC)
    local headScale = if spec.id == "sniper" then BallisticsConfig.SNIPER_HEAD_HITBOX_SCALE else 1.0
    local maxRange = if spec.rangeStuds > 0 then spec.rangeStuds else 450

    local excludeList: { Instance } = {}
    if char ~= nil then
        table.insert(excludeList, char)
    end
    for _, bot in duelBots do
        if not bot.dead and bot.model.Parent ~= nil then
            table.insert(excludeList, bot.model)
        end
    end
    hitscanRayParams.FilterDescendantsInstances = excludeList

    local worldHit = Workspace:Raycast(origin, dir * maxRange, hitscanRayParams)
    local wallDist = if worldHit ~= nil then worldHit.Distance else maxRange
    local worldPos = if worldHit ~= nil then worldHit.Position else origin + dir * maxRange

    -- Check Holodome barrier
    local blockedByDome, domeRef = isBlockedByHolodome(origin, wallDist, dir, spec)
    if blockedByDome and domeRef ~= nil then
        Remotes.Get("WeaponFx"):FireAllClients(player.UserId, spec.id, origin, origin + dir * math.min(wallDist, 20), dir, true, false, false)
        return
    end

    -- Check rewound player hitboxes AND active Duel Bots along ray
    type HitCandidate = { target: Player?, bot: DuelBotTarget?, dist: number, isHead: boolean, hitPos: Vector3 }
    local candidates: { HitCandidate } = {}

    for _, target in Players:GetPlayers() do
        if not CombatService.AreEnemies(player, target) then
            continue
        end
        local tState = states[target]
        if tState == nil or tState.dead then
            continue
        end
        local pose = LagCompService.GetRewoundPose(target, pingSec, headScale)
        if pose == nil then
            continue
        end
        local tHead = LagCompService.RayIntersectsSphere(origin, dir, wallDist, pose.headPos, pose.headRadius)
        if tHead ~= nil then
            table.insert(candidates, {
                target = target,
                bot = nil,
                dist = tHead,
                isHead = true,
                hitPos = origin + dir * tHead,
            })
            continue
        end
        local tTorso = LagCompService.RayIntersectsBox(origin, dir, wallDist, pose.torsoPos, pose.torsoHalfExtents)
        if tTorso ~= nil then
            table.insert(candidates, {
                target = target,
                bot = nil,
                dist = tTorso,
                isHead = false,
                hitPos = origin + dir * tTorso,
            })
        end
    end

    local ctx = activeContext
    local shooterTeam = if ctx ~= nil then ctx.teamsByPlayer[player] else nil
    for _, bot in duelBots do
        if bot.dead or bot.model.Parent == nil then
            continue
        end
        if shooterTeam ~= nil and shooterTeam == bot.team then
            continue
        end
        local tHead = LagCompService.RayIntersectsSphere(origin, dir, wallDist, bot.headPart.Position, 0.92 * headScale)
        if tHead ~= nil then
            table.insert(candidates, {
                target = nil,
                bot = bot,
                dist = tHead,
                isHead = true,
                hitPos = origin + dir * tHead,
            })
            continue
        end
        local tTorso = LagCompService.RayIntersectsBox(origin, dir, wallDist, bot.rootPart.Position, Vector3.new(1.35, 1.85, 1.0))
        if tTorso ~= nil then
            table.insert(candidates, {
                target = nil,
                bot = bot,
                dist = tTorso,
                isHead = false,
                hitPos = origin + dir * tTorso,
            })
        end
    end

    table.sort(candidates, function(a, b)
        return a.dist < b.dist
    end)

    local hitsApplied = 0
    local fxEndPos = worldPos
    local fxNormal = if worldHit ~= nil then worldHit.Normal else -dir
    local fxHitSomething = worldHit ~= nil
    local fxHeadshot = false

    for _, cand in candidates do
        if hitsApplied >= pierceMax then
            break
        end
        local dmg = damageOverride or CombatMath.ComputeDropoffDamage(spec, cand.dist, cand.isHead)
        local isCrit = cand.isHead
        -- Energy Rifle: only bounce shots deal 60 crit; direct hits deal 20
        if spec.id == "energy_rifle" then
            dmg = CombatMath.ComputeEnergyRifleDamage(spec.maxBounces - bouncesLeft)
            isCrit = (spec.maxBounces - bouncesLeft) >= 1
        end
        if cand.target ~= nil then
            CombatService.ApplyHitDamage(
                player,
                cand.target,
                spec,
                dmg,
                isCrit,
                cand.hitPos,
                spec.bypassRiotShield,
                spec.bypassKatanaDeflect
            )
        elseif cand.bot ~= nil then
            CombatService.DamageDuelBot(player, cand.bot, spec, dmg, isCrit, cand.hitPos)
        end
        fxEndPos = cand.hitPos
        fxNormal = -dir
        fxHitSomething = true
        if isCrit then
            fxHeadshot = true
        end
        hitsApplied += 1
    end

    if hitsApplied == 0 and worldHit ~= nil and worldHit.Instance:IsA("BasePart") then
        local hitPart = worldHit.Instance
        if hitPart:GetAttribute("IsHolodomeProjector") == true then
            for idx, dome in activeDomes do
                if (dome.pos - hitPart.Position).Magnitude < 4 then
                    dome.projectorHp -= spec.damage
                    if dome.projectorHp <= 0 then
                        if dome.model ~= nil then
                            dome.model:Destroy()
                        end
                        table.remove(activeDomes, idx)
                    end
                    break
                end
            end
        else
            local isHead = hitPart.Name == "Head"
            local propDmg = damageOverride or CombatMath.ComputeDropoffDamage(spec, worldHit.Distance, isHead)
            if spec.id == "energy_rifle" then
                propDmg = CombatMath.ComputeEnergyRifleDamage(spec.maxBounces - bouncesLeft)
                isHead = (spec.maxBounces - bouncesLeft) >= 1
            end
            CombatService.DamageWorldProp(player, hitPart, propDmg, worldPos, isHead, spec)
            if isHead then
                fxHeadshot = true
            end
        end
    end

    Remotes.Get("WeaponFx"):FireAllClients(
        player.UserId,
        spec.id,
        origin,
        fxEndPos,
        fxNormal,
        fxHitSomething,
        bouncesLeft < spec.maxBounces,
        fxHeadshot
    )

    -- Energy Rifle bounce ricochet (0 deg redirection -> pure reflection)
    if hitsApplied == 0 and worldHit ~= nil and bouncesLeft > 0 and spec.deliveryType == "BeamRicochet" then
        local reflected = CombatMath.ReflectVelocity(dir, worldHit.Normal, 1.0)
        if reflected.Magnitude > 1e-4 then
            executeHitscanRay(player, spec, worldPos + worldHit.Normal * 0.15, reflected.Unit, isScoped, 60, 1, bouncesLeft - 1)
        end
    end
end

local cheatbackRayParams = RaycastParams.new()
cheatbackRayParams.FilterType = Enum.RaycastFilterType.Exclude

local function computeSafeFireOrigin(char: Model, root: BasePart, desiredOrigin: Vector3): Vector3
    local eyeOrigin = root.Position + Vector3.new(0, 1.5, 0)
    local delta = desiredOrigin - eyeOrigin
    if delta.Magnitude <= 0.1 then
        return eyeOrigin
    end
    cheatbackRayParams.FilterDescendantsInstances = { char }
    local blocked = Workspace:Raycast(eyeOrigin, delta, cheatbackRayParams)
    if blocked ~= nil then
        return blocked.Position - delta.Unit * 0.15
    end
    return desiredOrigin
end

local function handleFire(
    player: Player,
    rawOrigin: unknown,
    rawDir: unknown,
    rawSlot: unknown,
    rawWeaponId: unknown,
    rawIsScoped: unknown,
    rawIsAds: unknown,
    rawChargeRatio: unknown,
    _rawClientTime: unknown,
    rawStance: unknown
): ()
    if typeof(rawOrigin) ~= "Vector3" or typeof(rawDir) ~= "Vector3" or typeof(rawSlot) ~= "number" or typeof(rawWeaponId) ~= "string" then
        return
    end
    if not isFiniteVector3(rawOrigin) or not isFiniteVector3(rawDir) or not isFiniteNumber(rawSlot) then
        return
    end
    local st = states[player]
    if st == nil or st.dead then
        return
    end
    local ctx = activeContext
    if ctx ~= nil and not ctx.isCombatAllowed then
        return
    end
    local now = os.clock()
    if now < st.frozenUntil or now < st.stunUntil or not checkRateLimit(st, now) then
        return
    end

    local slot = math.floor(rawSlot)
    if slot < 1 or slot > 4 or st.loadout[slot] ~= rawWeaponId then
        return
    end
    local spec = WeaponConfig.Get(rawWeaponId)
    if spec == nil then
        return
    end

    local char = player.Character
    if char == nil then
        return
    end
    local root = char:FindFirstChild("HumanoidRootPart")
    if root == nil or not root:IsA("BasePart") then
        return
    end
    if (rawOrigin - root.Position).Magnitude > 16 then
        return
    end
    local isQuickAction = (slot == 3 or slot == 4) and st.equippedSlot ~= slot
    if isQuickAction then
        -- Quick Melee cannot cancel Sniper firing cooldown
        if st.loadout[1] == "sniper" then
            local sniperSpec = WeaponConfig.Get("sniper")
            if sniperSpec ~= nil and (now - st.lastFireAt[1]) < sniperSpec.fireIntervalSec then
                return
            end
        end
        if slot == 3 and (now - st.lastMeleeAt) < spec.fireIntervalSec * 0.85 then
            return
        end
    elseif now < st.equipReadyAt then
        return
    end
    if not isQuickAction then
        local burstCount, burstDelay = CombatMath.ParseBurstSpec(spec.fireMode)
        if burstCount > 1 then
            local elapsedSinceBurst = now - (st.burstWindowStart[slot] or 0)
            local used = st.burstShotsUsed[slot] or 0
            if used == 0 or elapsedSinceBurst >= spec.fireIntervalSec * 0.80 then
                st.burstWindowStart[slot] = now
                st.burstShotsUsed[slot] = 1
            elseif used < burstCount and (now - st.lastFireAt[slot]) >= burstDelay * 0.68 then
                st.burstShotsUsed[slot] = used + 1
            else
                return
            end
        elseif (now - st.lastFireAt[slot]) < spec.fireIntervalSec * 0.85 then
            return
        end
    end

    -- Cancel reload on shotgun/semi-auto fire if mag has rounds
    if st.reloadSlot == slot and now < st.reloadFinishAt and st.ammoInMag[slot] > 0 then
        st.reloadFinishAt = 0
        st.reloadSlot = 0
        st.reloadToken += 1
    elseif st.reloadSlot == slot and now < st.reloadFinishAt then
        return
    end

    if spec.magSize > 0 then
        if st.ammoInMag[slot] <= 0 then
            return
        end
        st.ammoInMag[slot] -= 1
    end
    if slot == 3 and isQuickAction then
        st.lastMeleeAt = now
    else
        st.lastFireAt[slot] = now
    end

    local safeOrigin = computeSafeFireOrigin(char, root, rawOrigin)

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { char }

    local unitDir = if rawDir.Magnitude > 1e-4 then rawDir.Unit else root.CFrame.LookVector
    local isScoped = rawIsScoped == true
    local isAds = rawIsAds == true
    if typeof(rawStance) == "table" then
        local stanceTbl = rawStance :: { isCrouching: unknown, isAirborne: unknown }
        if typeof(stanceTbl.isCrouching) == "boolean" then
            st.isCrouching = stanceTbl.isCrouching
        end
        if typeof(stanceTbl.isAirborne) == "boolean" then
            st.isAirborne = stanceTbl.isAirborne
        end
    end
    local chargeRatio = if typeof(rawChargeRatio) == "number" and isFiniteNumber(rawChargeRatio)
        then math.clamp(rawChargeRatio, 0, 1)
        else 1
    local moveSpeed = root.AssemblyLinearVelocity.Magnitude

    local delivery = spec.deliveryType
    if delivery == "Hitscan" or delivery == "HitscanPellet" or delivery == "HitscanBeam" or delivery == "BeamRicochet" or delivery == "HitscanAndMelee" then
        local spread = CombatMath.ComputeSpreadConeAngle(spec, isScoped or isAds, moveSpeed, false, st.isCrouching, st.isAirborne)
        local pierce = if spec.id == "shotgun" or spec.id == "minigun" then 2 else 1
        local dirs: { Vector3 } = if spec.pellets > 1
            then CombatMath.ComputeShotgunPelletDirs(unitDir, spec.pellets, spread, math.floor(now * 10000))
            else { CombatMath.ApplySpreadToDirection(unitDir, spread, math.floor(now * 10000)) }
        for _, shotDir in dirs do
            executeHitscanRay(player, spec, safeOrigin, shotDir, isScoped, nil, pierce, spec.maxBounces)
        end
        if spec.id == "permafrost" then
            for _, target in Players:GetPlayers() do
                if CombatService.AreEnemies(player, target) then
                    local pose = LagCompService.GetRewoundPose(target, 0, 1)
                    if pose ~= nil and LagCompService.RayIntersectsBox(safeOrigin, unitDir, 150, pose.torsoPos, pose.torsoHalfExtents) ~= nil then
                        local tState = states[target]
                        if tState ~= nil then
                            tState.slowStacks = math.min(BallisticsConfig.PERMAFROST_MAX_SLOW_STACKS, tState.slowStacks + 1)
                            CombatService.ApplyStatusEffectToPlayer(player, target, "Slow", BallisticsConfig.PERMAFROST_SLOW_DURATION_SEC, tState.slowStacks * 0.05)
                        end
                    end
                end
            end
        end
    elseif delivery == "ConeStream" then
        Remotes.Get("WeaponFx"):FireAllClients(player.UserId, spec.id, safeOrigin, safeOrigin + unitDir * 24, -unitDir, false, false, false)
        for _, target in Players:GetPlayers() do
            if not CombatService.AreEnemies(player, target) then
                continue
            end
            local tChar = target.Character
            local tRoot = if tChar ~= nil then tChar:FindFirstChild("HumanoidRootPart") else nil
            if tRoot ~= nil and tRoot:IsA("BasePart") then
                local delta = tRoot.Position - safeOrigin
                if delta.Magnitude <= 26 and (delta.Magnitude < 1 or delta.Unit:Dot(unitDir) > 0.75) then
                    CombatService.ApplyHitDamage(player, target, spec, spec.damage * spec.fireIntervalSec, false, tRoot.Position, true, true)
                    CombatService.ApplyStatusEffectToPlayer(player, target, "Burn", 2.0, 12.5)
                end
            end
        end
        for _, bot in duelBots do
            if not bot.dead then
                local delta = bot.rootPart.Position - safeOrigin
                if delta.Magnitude <= 26 and (delta.Magnitude < 1 or delta.Unit:Dot(unitDir) > 0.75) then
                    CombatService.DamageDuelBot(player, bot, spec, spec.damage * spec.fireIntervalSec, false, bot.rootPart.Position)
                    bot.burnUntil = math.max(bot.burnUntil, now + 2.0)
                    bot.burnDps = 12.5
                    bot.burnAttacker = player
                end
            end
        end
        local wd = worldDataRef
        if wd ~= nil then
            for _, rBot in wd.rangeBots do
                local delta = rBot.rootPart.Position - safeOrigin
                if delta.Magnitude <= 26 and (delta.Magnitude < 1 or delta.Unit:Dot(unitDir) > 0.75) then
                    CombatService.DamageWorldProp(player, rBot.rootPart, spec.damage * spec.fireIntervalSec, rBot.rootPart.Position, false, spec)
                end
            end
        end
    elseif delivery:find("Melee") == 1 then
        local reach = math.max(spec.rangeStuds, 7.5)
        for _, target in Players:GetPlayers() do
            if not CombatService.AreEnemies(player, target) then
                continue
            end
            local tChar = target.Character
            local tRoot = if tChar ~= nil then tChar:FindFirstChild("HumanoidRootPart") else nil
            if tRoot ~= nil and tRoot:IsA("BasePart") then
                local delta = tRoot.Position - safeOrigin
                if delta.Magnitude <= reach and (delta.Magnitude < 1 or delta.Unit:Dot(unitDir) > 0.35) then
                    local isBack = CombatMath.IsBackstabAngle(unitDir, tRoot.CFrame.LookVector, delta)
                    local dmg = if isBack and (spec.id == "knife" or spec.id == "glast_shard") then spec.criticalDamage else spec.damage
                    CombatService.ApplyHitDamage(player, target, spec, dmg, isBack, tRoot.Position, false, true)
                end
            end
        end
        for _, bot in duelBots do
            if not bot.dead then
                local delta = bot.rootPart.Position - safeOrigin
                if delta.Magnitude <= reach and (delta.Magnitude < 1 or delta.Unit:Dot(unitDir) > 0.35) then
                    local isBack = CombatMath.IsBackstabAngle(unitDir, bot.rootPart.CFrame.LookVector, delta)
                    local dmg = if isBack and (spec.id == "knife" or spec.id == "glast_shard") then spec.criticalDamage else spec.damage
                    CombatService.DamageDuelBot(player, bot, spec, dmg, isBack, bot.rootPart.Position)
                end
            end
        end
        local wd = worldDataRef
        if wd ~= nil then
            for _, rBot in wd.rangeBots do
                local delta = rBot.rootPart.Position - safeOrigin
                if delta.Magnitude <= reach and (delta.Magnitude < 1 or delta.Unit:Dot(unitDir) > 0.35) then
                    local isBack = CombatMath.IsBackstabAngle(unitDir, rBot.rootPart.CFrame.LookVector, delta)
                    local dmg = if isBack and (spec.id == "knife" or spec.id == "glast_shard") then spec.criticalDamage else spec.damage
                    CombatService.DamageWorldProp(player, rBot.rootPart, dmg, rBot.rootPart.Position, isBack, spec)
                end
            end
        end
    elseif delivery == "AuraBuff" then
        for _, ally in Players:GetPlayers() do
            if ally == player or not CombatService.AreEnemies(player, ally) then
                CombatService.ApplyStatusEffectToPlayer(player, ally, "SpeedBoost", BallisticsConfig.WAR_HORN_DURATION_SEC, 0.25)
            end
        end
    elseif delivery == "SelfHeal" then
        if now >= st.medkitCooldownUntil then
            st.medkitCooldownUntil = now + spec.abilityCooldownSec
            CombatService.HealPlayer(player, BallisticsConfig.MEDKIT_LONG_HEAL_HP)
        end
    elseif delivery == "UtilitySelf" and spec.id == "rng_dice" then
        local allIds = WeaponConfig.AllIds
        local pickedId = allIds[math.random(1, #allIds)]
        local targetSlot = if st.rngDiceRolls % 2 == 0 then 1 else 2
        st.rngDiceRolls += 1
        st.loadout[targetSlot] = pickedId
        refillSlotAmmo(st, targetSlot)
    elseif delivery == "DeployableDome" then
        local id = nextDeployableId
        nextDeployableId += 1
        local team = if ctx ~= nil then (ctx.teamsByPlayer[player] or 0) else 0
        local domePos = safeOrigin + unitDir * 4
        local domeModel = Instance.new("Model")
        domeModel.Name = `Holodome_{id}`
        local bubble = Instance.new("Part")
        bubble.Name = "Bubble"
        bubble.Shape = Enum.PartType.Ball
        bubble.Size = Vector3.new(BallisticsConfig.HOLODOME_RADIUS_STUDS * 2, BallisticsConfig.HOLODOME_RADIUS_STUDS * 2, BallisticsConfig.HOLODOME_RADIUS_STUDS * 2)
        bubble.CFrame = CFrame.new(domePos)
        bubble.Anchored = true
        bubble.CanCollide = false
        bubble.CanQuery = false
        bubble.CastShadow = false
        bubble.Material = Enum.Material.ForceField
        bubble.Transparency = 0.72
        bubble.Color = Color3.fromRGB(0, 210, 255)
        bubble.Parent = domeModel

        local projector = Instance.new("Part")
        projector.Name = "Projector"
        projector.Size = Vector3.new(1.8, 1.4, 1.8)
        projector.CFrame = CFrame.new(domePos)
        projector.Anchored = true
        projector.CanCollide = false
        projector.CanQuery = true
        projector.Material = Enum.Material.Neon
        projector.Color = Color3.fromRGB(0, 210, 255)
        projector:SetAttribute("IsHolodomeProjector", true)
        projector.Parent = domeModel
        domeModel.Parent = Workspace

        table.insert(activeDomes, {
            id = id,
            owner = player,
            team = team,
            pos = domePos,
            radius = BallisticsConfig.HOLODOME_RADIUS_STUDS,
            projectorHp = BallisticsConfig.HOLODOME_PROJECTOR_HP,
            expiresAt = now + BallisticsConfig.HOLODOME_DURATION_SEC,
            model = domeModel,
        })
    elseif delivery == "ProximityMine" then
        local id = nextDeployableId
        nextDeployableId += 1
        local team = if ctx ~= nil then (ctx.teamsByPlayer[player] or 0) else 0
        local countForOwner = 0
        local oldestIdx: number? = nil
        for i, tm in activeTripmines do
            if tm.owner == player then
                countForOwner += 1
                if oldestIdx == nil then
                    oldestIdx = i
                end
            end
        end
        if countForOwner >= BallisticsConfig.TRIPMINE_MAX_ACTIVE and oldestIdx ~= nil then
            local old = table.remove(activeTripmines, oldestIdx)
            if old ~= nil and old.part ~= nil then
                old.part:Destroy()
            end
        end
        local ray = Workspace:Raycast(safeOrigin, unitDir * 12, params)
        local placePos = if ray ~= nil then ray.Position + ray.Normal * 0.3 else root.Position - Vector3.new(0, 2, 0)
        table.insert(activeTripmines, {
            id = id,
            owner = player,
            team = team,
            pos = placePos,
            expiresAt = now + BallisticsConfig.TRIPMINE_LIFETIME_SEC,
            part = nil,
        })
    elseif delivery == "HitscanPortal" then
        local ray = Workspace:Raycast(safeOrigin, unitDir * 250, params)
        if ray ~= nil then
            st.portal.aPos = ray.Position + ray.Normal * 2.5
        end
    elseif delivery == "SteppedTether" then
        if now >= st.grapplerCooldownUntil then
            local ray = Workspace:Raycast(safeOrigin, unitDir * spec.rangeStuds, params)
            if ray ~= nil then
                st.grapplerCooldownUntil = now + spec.abilityCooldownSec
                local hitModel = ray.Instance:FindFirstAncestorOfClass("Model")
                local hitTarget = if hitModel ~= nil then Players:GetPlayerFromCharacter(hitModel) else nil
                if hitTarget ~= nil and CombatService.AreEnemies(player, hitTarget) then
                    local tChar = hitTarget.Character
                    local tRoot = if tChar ~= nil then tChar:FindFirstChild("HumanoidRootPart") else nil
                    if tRoot ~= nil and tRoot:IsA("BasePart") then
                        CombatService.ApplyStatusEffectToPlayer(player, hitTarget, "Stun", BallisticsConfig.GRAPPLER_STUN_SEC, 1)
                        local pullDir = (root.Position - tRoot.Position)
                        if pullDir.Magnitude > 1 then
                            local lookTarget = Vector3.new(root.Position.X, tRoot.Position.Y, root.Position.Z)
                            if (lookTarget - tRoot.Position).Magnitude > 0.1 then
                                tRoot.CFrame = CFrame.lookAt(tRoot.Position, lookTarget)
                            end
                            local pullVel = pullDir.Unit * BallisticsConfig.GRAPPLER_PULL_SPEED
                            tRoot.AssemblyLinearVelocity = pullVel
                            Remotes.Get("AbilityEffect"):FireClient(hitTarget, hitTarget.UserId, "BlastImpulse", { impulse = pullVel })
                        end
                    end
                else
                    local zipDir = ray.Position - root.Position
                    if zipDir.Magnitude > 1 then
                        local zipVel = zipDir.Unit * BallisticsConfig.GRAPPLER_PULL_SPEED
                        root.AssemblyLinearVelocity = zipVel
                        Remotes.Get("AbilityEffect"):FireClient(player, player.UserId, "BlastImpulse", { impulse = zipVel })
                    end
                end
            else
                st.grapplerCooldownUntil = now + BallisticsConfig.GRAPPLER_MISS_CD_SEC
            end
        end
    elseif delivery == "PlacePad" then
        while #st.jumpPadParts >= 3 do
            local old = table.remove(st.jumpPadParts, 1)
            if old ~= nil and old.Parent ~= nil then
                old:Destroy()
            end
        end
        local ray = Workspace:Raycast(safeOrigin, unitDir * 14, params)
        local padPos = if ray ~= nil then ray.Position + Vector3.new(0, 0.25, 0) else root.Position + Vector3.new(unitDir.X * 5, -2.5, unitDir.Z * 5)
        local pad = Instance.new("Part")
        pad.Name = `PlayerJumpPad_{player.UserId}`
        pad.Size = Vector3.new(5.5, 0.4, 5.5)
        pad.CFrame = CFrame.new(padPos)
        pad.Anchored = true
        pad.CanCollide = false
        pad.CanQuery = false
        pad.Material = Enum.Material.Neon
        pad.Color = Color3.fromRGB(0, 210, 255)
        pad.Parent = Workspace
        table.insert(st.jumpPadParts, pad)
        task.delay(BallisticsConfig.JUMP_PAD_LIFETIME_SEC, function()
            if pad.Parent ~= nil then
                pad:Destroy()
            end
        end)
    else
        -- Stepped projectile delivery (supports multi-pellet projectile weapons like Distortion)
        if spec.pellets > 1 then
            local spread = CombatMath.ComputeSpreadConeAngle(spec, isScoped or isAds, moveSpeed, false, st.isCrouching, st.isAirborne)
            local dirs = CombatMath.ComputeShotgunPelletDirs(unitDir, spec.pellets, spread, math.floor(now * 10000))
            for _, shotDir in dirs do
                ProjectileService.SpawnProjectile(player, spec, safeOrigin, shotDir, chargeRatio, 0)
            end
        else
            ProjectileService.SpawnProjectile(player, spec, safeOrigin, unitDir, chargeRatio, 0)
        end
    end

    syncLoadoutToClient(player, st)
end

local function handleAltFire(
    player: Player,
    rawOrigin: unknown,
    rawDir: unknown,
    rawSlot: unknown,
    rawWeaponId: unknown,
    rawAction: unknown,
    _rawClientTime: unknown
): ()
    if typeof(rawOrigin) ~= "Vector3" or typeof(rawDir) ~= "Vector3" or typeof(rawSlot) ~= "number" or typeof(rawWeaponId) ~= "string" then
        return
    end
    if not isFiniteVector3(rawOrigin) or not isFiniteVector3(rawDir) or not isFiniteNumber(rawSlot) then
        return
    end
    local st = states[player]
    if st == nil or st.dead then
        return
    end
    local ctx = activeContext
    if ctx ~= nil and not ctx.isCombatAllowed then
        return
    end
    local now = os.clock()
    if now < st.frozenUntil or now < st.stunUntil or not checkRateLimit(st, now) then
        return
    end

    local slot = math.floor(rawSlot)
    if slot < 1 or slot > 4 or st.loadout[slot] ~= rawWeaponId then
        return
    end
    local spec = WeaponConfig.Get(rawWeaponId)
    if spec == nil then
        return
    end

    local char = player.Character
    if char == nil then
        return
    end
    local root = char:FindFirstChild("HumanoidRootPart")
    if root == nil or not root:IsA("BasePart") then
        return
    end
    if (rawOrigin - root.Position).Magnitude > 16 then
        return
    end
    local safeOrigin = computeSafeFireOrigin(char, root, rawOrigin)

    local unitDir = if rawDir.Magnitude > 1e-4 then rawDir.Unit else Vector3.zAxis
    if rawWeaponId == "riot_shield" then
        st.riotShieldRaised = rawAction ~= "ShieldLower"
    elseif rawWeaponId == "katana" and now >= st.katanaCooldownUntil then
        st.katanaDeflectUntil = now + BallisticsConfig.KATANA_DEFLECT_DURATION_SEC
        st.katanaCooldownUntil = now + BallisticsConfig.KATANA_DEFLECT_COOLDOWN_SEC
        Remotes.Get("AbilityEffect"):FireAllClients(player.UserId, "KatanaDeflect", { duration = BallisticsConfig.KATANA_DEFLECT_DURATION_SEC })
    elseif rawWeaponId == "satchel" then
        ProjectileService.DetonateOwnerSatchels(player)
    elseif rawWeaponId == "warpstone" then
        ProjectileService.ReactivateOwnerWarpstone(player)
    elseif rawWeaponId == "flamethrower" then
        ProjectileService.ReflectProjectilesInCone(player, safeOrigin, unitDir, 28)
        Remotes.Get("AbilityEffect"):FireAllClients(player.UserId, "Airblast", { origin = safeOrigin, dir = unitDir })
    elseif rawWeaponId == "medkit" and now >= st.medkitCooldownUntil then
        st.medkitCooldownUntil = now + BallisticsConfig.MEDKIT_QUICK_CD_SEC
        CombatService.HealPlayer(player, BallisticsConfig.MEDKIT_QUICK_HEAL_HP)
    elseif rawWeaponId == "revolver" and st.ammoInMag[slot] > 0 then
        st.ammoInMag[slot] -= 1
        local spreadDir = CombatMath.ApplySpreadToDirection(unitDir, 7.0, math.floor(now * 10000))
        executeHitscanRay(player, spec, safeOrigin, spreadDir, false, nil, 1, 0)
    elseif rawWeaponId == "warper" then
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { char }
        local ray = Workspace:Raycast(safeOrigin, unitDir * 250, params)
        if ray ~= nil then
            st.portal.bPos = ray.Position + ray.Normal * 2.5
        end
    elseif rawWeaponId == "permafrost" and st.ammoInMag[slot] > 0 then
        st.ammoInMag[slot] = 0
        ProjectileService.SpawnProjectile(player, WeaponConfig.GetOrError("freeze_ray"), safeOrigin, unitDir, 1, 0)
    elseif rawWeaponId == "spear" and st.ammoInMag[slot] > 0 then
        st.ammoInMag[slot] -= 1
        ProjectileService.SpawnProjectile(player, spec, safeOrigin, unitDir, 1, 0)
    elseif rawWeaponId == "maul" and now >= st.maulSlamCooldownUntil then
        st.maulSlamCooldownUntil = now + spec.abilityCooldownSec
        local slamVel = Vector3.new(unitDir.X * 55, -52, unitDir.Z * 55)
        root.AssemblyLinearVelocity = slamVel
        Remotes.Get("AbilityEffect"):FireClient(player, player.UserId, "BlastImpulse", { impulse = slamVel })
        for _, target in Players:GetPlayers() do
            if CombatService.AreEnemies(player, target) then
                local tChar = target.Character
                local tRoot = if tChar ~= nil then tChar:FindFirstChild("HumanoidRootPart") else nil
                if tRoot ~= nil and tRoot:IsA("BasePart") and (tRoot.Position - root.Position).Magnitude <= BallisticsConfig.MAUL_SLAM_RADIUS_STUDS then
                    CombatService.ApplyHitDamage(player, target, spec, BallisticsConfig.MAUL_SLAM_DAMAGE, false, tRoot.Position, false, true)
                end
            end
        end
        damageBotsInRadius(player, root.Position, BallisticsConfig.MAUL_SLAM_RADIUS_STUDS, BallisticsConfig.MAUL_SLAM_DAMAGE, spec, nil, nil)
    end

    syncLoadoutToClient(player, st)
end

local function handleReload(player: Player, rawSlot: unknown): ()
    if typeof(rawSlot) ~= "number" or not isFiniteNumber(rawSlot) then
        return
    end
    local st = states[player]
    if st == nil or st.dead then
        return
    end
    local slot = math.floor(rawSlot)
    if slot < 1 or slot > 4 or slot ~= st.equippedSlot then
        return
    end
    local spec = WeaponConfig.Get(st.loadout[slot])
    if spec == nil or spec.magSize <= 0 or spec.reloadTimeSec <= 0 then
        return
    end
    if st.ammoInMag[slot] >= spec.magSize or st.reserveAmmo[slot] <= 0 then
        return
    end
    local isEmpty = st.ammoInMag[slot] <= 0
    local duration = if isEmpty then spec.emptyReloadTimeSec else spec.reloadTimeSec
    if spec.id == "wildcat" then
        duration = if st.jungleMagFlipped then spec.emptyReloadTimeSec else spec.reloadTimeSec
        st.jungleMagFlipped = not st.jungleMagFlipped
    end
    st.reloadToken += 1
    st.reloadSlot = slot
    st.reloadFinishAt = os.clock() + duration
end

local function handleEquipSlot(player: Player, rawSlot: unknown): ()
    if typeof(rawSlot) ~= "number" or not isFiniteNumber(rawSlot) then
        return
    end
    local st = states[player]
    if st == nil or st.dead then
        return
    end
    local slot = math.floor(rawSlot)
    if slot < 1 or slot > 4 then
        return
    end
    local now = os.clock()
    local spec = WeaponConfig.Get(st.loadout[slot])
    local equipCd = if spec ~= nil then spec.equipCooldownSec * 0.85 else 0.2
    st.equippedSlot = slot
    st.lastEquipAt = now
    st.equipReadyAt = now + equipCd
    st.reloadSlot = 0
    st.reloadFinishAt = 0
    st.reloadToken += 1
    st.riotShieldRaised = false
    applyPlayerMoveSpeed(player, st)
end

local function handleMovementAction(player: Player, rawAction: unknown, rawActive: unknown): ()
    if typeof(rawAction) ~= "string" or typeof(rawActive) ~= "boolean" then
        return
    end
    local st = states[player]
    if st == nil or st.dead then
        return
    end
    if rawAction == "Crouch" or rawAction == "Slide" then
        st.isCrouching = rawActive
    elseif rawAction == "Airborne" or rawAction == "FastFall" then
        st.isAirborne = rawActive
    elseif rawAction == "DoubleJump" and rawActive then
        st.isAirborne = true
        local maxPassive = WeaponConfig.GetTotalPassiveDoubleJumps(st.loadout)
        if maxPassive <= 0 then
            return
        end
    end
    Remotes.Get("AbilityEffect"):FireAllClients(player.UserId, `Move_{rawAction}`, { active = rawActive })
end

local function handleThirdPersonSync(player: Player, rawEnabled: unknown): ()
    if typeof(rawEnabled) ~= "boolean" then
        return
    end
    local ctx = activeContext
    if rawEnabled and ctx ~= nil and ctx.isRanked then
        Remotes.Get("ThirdPersonSync"):FireClient(player, false)
        Remotes.Get("RoundBanner"):FireClient(player, {
            title = "RANKED RULE",
            subtitle = "Third-Person disabled in Ranked",
            accentHex = GameConfig.PALETTE.rankedPurple,
            durationSec = 2,
        })
    end
end

local function handleEmotePlay(player: Player, rawEmoteId: unknown): ()
    if typeof(rawEmoteId) ~= "string" then
        return
    end
    local prof = DataService.GetProfile(player)
    if prof == nil or not prof.ownedEmotes[rawEmoteId] then
        return
    end
    Remotes.Get("EmotePlay"):FireAllClients(player.UserId, rawEmoteId)
end

function CombatService.SwapLoadoutWeapon(player: Player, slot: number, weaponId: string): (boolean, string?)
    local st = states[player]
    if st == nil then
        return false, "No combat state"
    end
    local ctx = activeContext
    if ctx ~= nil then
        if ctx.bannedWeapons[weaponId] then
            return false, "Weapon banned"
        end
        if st.swapsUsed >= ctx.maxSwaps then
            return false, "Max swaps reached"
        end
    end
    local spec = WeaponConfig.Get(weaponId)
    if spec == nil then
        return false, "Unknown weapon"
    end
    if ctx == nil or ctx.modeId ~= "limitless_loadout" then
        local slotNames = { "Primary", "Secondary", "Melee", "Utility" }
        if spec.slot ~= slotNames[slot] then
            return false, "Wrong slot"
        end
    end
    local prof = DataService.GetProfile(player)
    if prof ~= nil and not prof.ownedWeapons[weaponId] and (ctx == nil or ctx.modeId ~= "mirror_matchup") then
        return false, "Not owned"
    end
    st.loadout[slot] = weaponId
    st.swapsUsed += 1
    refillSlotAmmo(st, slot)
    syncLoadoutToClient(player, st)
    return true, nil
end

function CombatService.ClearPlayer(player: Player): ()
    states[player] = nil
    lastJumpPadTriggerAt[player] = nil
end

function CombatService.Start(): ()
    ProjectileService.SetHooks({
        ApplyHitDamage = CombatService.ApplyHitDamage,
        ApplyBlastImpulseToPlayer = CombatService.ApplyBlastImpulseToPlayer,
        ApplyStatusEffectToPlayer = CombatService.ApplyStatusEffectToPlayer,
        HealPlayer = CombatService.HealPlayer,
        AreEnemies = CombatService.AreEnemies,
        DamageWorldProp = CombatService.DamageWorldProp,
        DamageBotsInRadius = damageBotsInRadius,
        SpawnSpearPickup = function(_owner: Player, _pos: Vector3, _normal: Vector3) end,
    })

    Remotes.Get("WeaponFire").OnServerEvent:Connect(handleFire)
    Remotes.Get("WeaponAltFire").OnServerEvent:Connect(handleAltFire)
    Remotes.Get("WeaponReload").OnServerEvent:Connect(handleReload)
    Remotes.Get("EquipSlot").OnServerEvent:Connect(handleEquipSlot)
    Remotes.Get("MovementAction").OnServerEvent:Connect(handleMovementAction)
    Remotes.Get("ThirdPersonSync").OnServerEvent:Connect(handleThirdPersonSync)
    Remotes.Get("EmotePlay").OnServerEvent:Connect(handleEmotePlay)

    if heartbeatConn == nil then
        heartbeatConn = RunService.Heartbeat:Connect(function(rawDt: number)
            local dt = math.clamp(rawDt, 0, BallisticsConfig.HEARTBEAT_DT_CAP_SEC)
            local now = os.clock()
            for i = #activeDomes, 1, -1 do
                if activeDomes[i].expiresAt <= now then
                    local model = activeDomes[i].model
                    if model ~= nil and model.Parent ~= nil then
                        model:Destroy()
                    end
                    table.remove(activeDomes, i)
                end
            end

            -- Duel Bot burn DoT ticks
            for _, bot in duelBots do
                if not bot.dead and now < bot.burnUntil and bot.burnAttacker ~= nil then
                    CombatService.DamageDuelBot(bot.burnAttacker, bot, WeaponConfig.GetOrError("molotov"), bot.burnDps * dt, false, bot.rootPart.Position)
                end
            end

            -- Proximity mines, Katana projectile deflect & player status ticks
            for _, player in Players:GetPlayers() do
                local st = states[player]
                if st == nil or st.dead then
                    continue
                end
                if st.reloadSlot > 0 and now >= st.reloadFinishAt then
                    local s = st.reloadSlot
                    st.reloadSlot = 0
                    local spec = WeaponConfig.Get(st.loadout[s])
                    if spec ~= nil and spec.magSize > 0 then
                        local needed = spec.magSize - st.ammoInMag[s]
                        local take = math.min(needed, st.reserveAmmo[s])
                        st.ammoInMag[s] += take
                        st.reserveAmmo[s] -= take
                        syncLoadoutToClient(player, st)
                    end
                end
                -- Shield Surge auto-recharge
                if st.maxShieldHp > 0 and st.shieldHp < st.maxShieldHp and (now - st.lastDamageAt) >= GameConfig.SHIELD_SURGE_RECHARGE_DELAY_SEC then
                    st.shieldHp = math.min(st.maxShieldHp, st.shieldHp + GameConfig.SHIELD_SURGE_RECHARGE_PER_SEC * dt)
                end
                -- Burn tick
                if now < st.burnUntil and st.burnAttacker ~= nil then
                    CombatService.ApplyHitDamage(st.burnAttacker, player, WeaponConfig.GetOrError("molotov"), st.burnDps * dt, false, Vector3.zero, true, true)
                end

                local char = player.Character
                local root = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
                if root ~= nil and root:IsA("BasePart") then
                    -- Deployed Jump Pads launch nearby players
                    if now - (lastJumpPadTriggerAt[player] or 0) >= 0.45 then
                        for _, pad in st.jumpPadParts do
                            if pad.Parent ~= nil and (root.Position - pad.Position).Magnitude <= 4.2 then
                                lastJumpPadTriggerAt[player] = now
                                CombatService.ApplyBlastImpulseToPlayer(player, Vector3.new(0, 92, 0))
                                break
                            end
                        end
                    end

                    -- Active Katana projectile deflection
                    if now < st.katanaDeflectUntil then
                        ProjectileService.DeflectProjectilesInArc(
                            player,
                            root.Position + Vector3.new(0, 1.2, 0),
                            root.CFrame.LookVector,
                            8.5
                        )
                    end

                    -- Anti-tunneling swept Subspace Tripmine check
                    local prevPos = st.prevRootPos or root.Position
                    st.prevRootPos = root.Position
                    for idx = #activeTripmines, 1, -1 do
                        local tm = activeTripmines[idx]
                        if tm.expiresAt <= now then
                            table.remove(activeTripmines, idx)
                        elseif CombatService.AreEnemies(tm.owner, player)
                            and CombatMath.SegmentDistanceToPoint(prevPos, root.Position, tm.pos) <= 12
                        then
                            table.remove(activeTripmines, idx)
                            local tSpec = WeaponConfig.GetOrError("subspace_tripmine")
                            CombatService.ApplyHitDamage(tm.owner, player, tSpec, 149, false, root.Position, true, true)
                            -- Subspace Jump: launch owner if nearby with 0 self dmg
                            local oChar = tm.owner.Character
                            local oRoot = if oChar ~= nil then oChar:FindFirstChild("HumanoidRootPart") else nil
                            if oRoot ~= nil and oRoot:IsA("BasePart") and (oRoot.Position - tm.pos).Magnitude <= 14 then
                                CombatService.ApplyBlastImpulseToPlayer(tm.owner, Vector3.new(0, 95, 0))
                            end
                        end
                    end
                end
                applyPlayerMoveSpeed(player, st, false)
            end
        end)
    end
end

return table.freeze(CombatService)
