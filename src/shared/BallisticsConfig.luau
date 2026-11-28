--!strict

export type ProjectileBehavior = {
    weaponId: string,
    speedStuds: number,
    gravityStuds: number,
    hitboxRadiusStuds: number,
    elasticity: number,
    maxBounces: number,
    fuseSec: number,
    lifetimeSec: number,
    splashRadiusStuds: number,
    blastMaxImpulse: number,
    blastMinFloor: number,
    selfDamageScale: number,
    ignoreLatencyRedirection: boolean,
    detonateOnImpact: boolean,
    sticky: boolean,
    accelerating: boolean,
}

local BallisticsConfig = {}

BallisticsConfig.LAG_COMP_MAX_SEC = 0.250
BallisticsConfig.HEARTBEAT_DT_CAP_SEC = 0.05
BallisticsConfig.SNIPER_HEAD_HITBOX_SCALE = 0.875

BallisticsConfig.MINIGUN_SPINUP_SEC = 0.80
BallisticsConfig.MINIGUN_SPIN_MOVE_MOD_PCT = -50
BallisticsConfig.MINIGUN_MOVE_SPREAD_DEG_PER_STUD_SEC = 0.18

BallisticsConfig.WILDCAT_HIP_RECOIL_PCT = 100
BallisticsConfig.WILDCAT_ADS_RECOIL_PCT = 40

BallisticsConfig.BOW_FULL_CHARGE_SEC = 2.30

BallisticsConfig.KATANA_DEFLECT_DURATION_SEC = 1.00
BallisticsConfig.KATANA_DEFLECT_COOLDOWN_SEC = 4.00

BallisticsConfig.RIOT_SHIELD_MAX_HP = 500
BallisticsConfig.RIOT_SHIELD_BASH_KNOCKBACK = 64

BallisticsConfig.HOLODOME_DURATION_SEC = 15.0
BallisticsConfig.HOLODOME_PROJECTOR_HP = 25
BallisticsConfig.HOLODOME_RADIUS_STUDS = 14.0

BallisticsConfig.FREEZE_RAY_FREEZE_SEC = 4.00
BallisticsConfig.FREEZE_RAY_SLOW_SEC = 2.50
BallisticsConfig.FREEZE_RAY_SLOW_SPEED_MULT = 0.50
BallisticsConfig.FREEZE_RAY_POST_THAW_REDUCTION_SEC = 1.00
BallisticsConfig.FREEZE_RAY_DAMAGE_REDUCTION = 0.50

BallisticsConfig.PERMAFROST_MAX_SLOW_STACKS = 10
BallisticsConfig.PERMAFROST_SLOW_DURATION_SEC = 1.50
BallisticsConfig.PERMAFROST_MAG_FREEZE_SEC = 3.00
BallisticsConfig.PERMAFROST_POST_THAW_SLOW_SEC = 1.00

BallisticsConfig.FLAMETHROWER_DPS = 85
BallisticsConfig.FLAMETHROWER_AFTERBURN_TOTAL = 25
BallisticsConfig.FLAMETHROWER_AIRBLAST_CD_SEC = 4.0

BallisticsConfig.FLARE_BURN_DPS = 50
BallisticsConfig.FLARE_AFTERBURN_TOTAL = 25

BallisticsConfig.MOLOTOV_SPLASH_DAMAGE = 10
BallisticsConfig.MOLOTOV_DPS = 25
BallisticsConfig.MOLOTOV_AFTERBURN_TOTAL = 25
BallisticsConfig.MOLOTOV_DURATION_SEC = 7.0

BallisticsConfig.SMOKE_DURATION_SEC = 15.0
BallisticsConfig.FLASHBANG_FUSE_SEC = 1.50
BallisticsConfig.FLASHBANG_BLIND_SEC = 3.00
BallisticsConfig.FLASHBANG_OFFSCREEN_STRENGTH = 0.25

BallisticsConfig.WAR_HORN_SPEED_BOOST_PCT = 25
BallisticsConfig.WAR_HORN_DURATION_SEC = 6.0

BallisticsConfig.SATCHEL_MAX_CHARGES = 3
BallisticsConfig.SATCHEL_LIFETIME_SEC = 90.0
BallisticsConfig.SATCHEL_KNOCKBACK_MULT = 1.50

BallisticsConfig.TRIPMINE_MAX_ACTIVE = 3
BallisticsConfig.TRIPMINE_LIFETIME_SEC = 60.0

BallisticsConfig.MEDKIT_LONG_HEAL_HP = 70
BallisticsConfig.MEDKIT_LONG_CHANNEL_SEC = 6.0
BallisticsConfig.MEDKIT_QUICK_HEAL_HP = 25
BallisticsConfig.MEDKIT_QUICK_CD_SEC = 0.45

BallisticsConfig.TROWEL_MAX_BRICKS = 25
BallisticsConfig.TROWEL_WALL_LIFETIME_SEC = 30.0
BallisticsConfig.TROWEL_COOLDOWN_SEC = 4.0
BallisticsConfig.TROWEL_BUILD_RANGE_STUDS = 50

BallisticsConfig.SPEAR_STICK_LIFETIME_SEC = 90.0
BallisticsConfig.SPEAR_THROW_DAMAGE = 30
BallisticsConfig.SPEAR_THROW_CRIT = 60
BallisticsConfig.SPEAR_THROW_KNOCKBACK = 80

BallisticsConfig.MAUL_SWING_DELAY_SEC = 0.45
BallisticsConfig.MAUL_KNOCKBACK = 64
BallisticsConfig.MAUL_SLAM_MIN_HEIGHT_STUDS = 8.0
BallisticsConfig.MAUL_SLAM_DAMAGE = 50
BallisticsConfig.MAUL_SLAM_RADIUS_STUDS = 24.0

BallisticsConfig.GRAPPLER_HOOK_SPEED = 128
BallisticsConfig.GRAPPLER_PULL_SPEED = 100
BallisticsConfig.GRAPPLER_MISS_CD_SEC = 1.0
BallisticsConfig.GRAPPLER_STUN_SEC = 0.80

BallisticsConfig.JUMP_PAD_LAUNCH_MULT = 3.0
BallisticsConfig.JUMP_PAD_LIFETIME_SEC = 90.0

BallisticsConfig.NON_REDIRECTED_PROJECTILES = table.freeze({
    rpg = true,
    grenade_launcher = true,
    freeze_ray = true,
})

local function pb(b: ProjectileBehavior): ProjectileBehavior
    return table.freeze(b)
end

BallisticsConfig.Projectiles = table.freeze({
    bow = pb({
        weaponId = "bow",
        speedStuds = 280,
        gravityStuds = 18,
        hitboxRadiusStuds = 1.5,
        elasticity = 0,
        maxBounces = 0,
        fuseSec = 0,
        lifetimeSec = 3.0,
        splashRadiusStuds = 0,
        blastMaxImpulse = 0,
        blastMinFloor = 0,
        selfDamageScale = 0,
        ignoreLatencyRedirection = false,
        detonateOnImpact = true,
        sticky = false,
        accelerating = false,
    }),
    crossbow = pb({
        weaponId = "crossbow",
        speedStuds = 340,
        gravityStuds = 12,
        hitboxRadiusStuds = 0.5,
        elasticity = 0,
        maxBounces = 0,
        fuseSec = 0,
        lifetimeSec = 3.0,
        splashRadiusStuds = 0,
        blastMaxImpulse = 0,
        blastMinFloor = 0,
        selfDamageScale = 0,
        ignoreLatencyRedirection = false,
        detonateOnImpact = true,
        sticky = false,
        accelerating = false,
    }),
    rpg = pb({
        weaponId = "rpg",
        speedStuds = 100,
        gravityStuds = 0,
        hitboxRadiusStuds = 0.5,
        elasticity = 0,
        maxBounces = 0,
        fuseSec = 0,
        lifetimeSec = 5.0,
        splashRadiusStuds = 16,
        blastMaxImpulse = 92,
        blastMinFloor = 24,
        selfDamageScale = 0.75,
        ignoreLatencyRedirection = true,
        detonateOnImpact = true,
        sticky = false,
        accelerating = false,
    }),
    grenade_launcher = pb({
        weaponId = "grenade_launcher",
        speedStuds = 100,
        gravityStuds = 48,
        hitboxRadiusStuds = 0.425,
        elasticity = 0.65,
        maxBounces = 3,
        fuseSec = 2.0,
        lifetimeSec = 2.5,
        splashRadiusStuds = 14,
        blastMaxImpulse = 84,
        blastMinFloor = 20,
        selfDamageScale = 0.75,
        ignoreLatencyRedirection = true,
        detonateOnImpact = false,
        sticky = false,
        accelerating = false,
    }),
    paintball_gun = pb({
        weaponId = "paintball_gun",
        speedStuds = 220,
        gravityStuds = 22,
        hitboxRadiusStuds = 0.35,
        elasticity = 0,
        maxBounces = 0,
        fuseSec = 0,
        lifetimeSec = 3.0,
        splashRadiusStuds = 8,
        blastMaxImpulse = 0,
        blastMinFloor = 0,
        selfDamageScale = 0,
        ignoreLatencyRedirection = false,
        detonateOnImpact = true,
        sticky = false,
        accelerating = false,
    }),
    distortion = pb({
        weaponId = "distortion",
        speedStuds = 160,
        gravityStuds = 0,
        hitboxRadiusStuds = 0.5,
        elasticity = 0,
        maxBounces = 0,
        fuseSec = 0,
        lifetimeSec = 3.0,
        splashRadiusStuds = 12,
        blastMaxImpulse = 0,
        blastMinFloor = 0,
        selfDamageScale = 0,
        ignoreLatencyRedirection = false,
        detonateOnImpact = true,
        sticky = false,
        accelerating = false,
    }),
    scepter = pb({
        weaponId = "scepter",
        speedStuds = 80,
        gravityStuds = 0,
        hitboxRadiusStuds = 0.5,
        elasticity = 0,
        maxBounces = 0,
        fuseSec = 0,
        lifetimeSec = 4.0,
        splashRadiusStuds = 0,
        blastMaxImpulse = 0,
        blastMinFloor = 0,
        selfDamageScale = 0,
        ignoreLatencyRedirection = false,
        detonateOnImpact = true,
        sticky = false,
        accelerating = true,
    }),
    daggers = pb({
        weaponId = "daggers",
        speedStuds = 260,
        gravityStuds = 14,
        hitboxRadiusStuds = 1.5,
        elasticity = 0,
        maxBounces = 0,
        fuseSec = 0,
        lifetimeSec = 2.5,
        splashRadiusStuds = 0,
        blastMaxImpulse = 0,
        blastMinFloor = 0,
        selfDamageScale = 0,
        ignoreLatencyRedirection = false,
        detonateOnImpact = true,
        sticky = false,
        accelerating = false,
    }),
    flare_gun = pb({
        weaponId = "flare_gun",
        speedStuds = 150,
        gravityStuds = 20,
        hitboxRadiusStuds = 0.4,
        elasticity = 0,
        maxBounces = 0,
        fuseSec = 0,
        lifetimeSec = 4.0,
        splashRadiusStuds = 10,
        blastMaxImpulse = 0,
        blastMinFloor = 0,
        selfDamageScale = 0,
        ignoreLatencyRedirection = false,
        detonateOnImpact = true,
        sticky = true,
        accelerating = false,
    }),
    exogun = pb({
        weaponId = "exogun",
        speedStuds = 210,
        gravityStuds = 0,
        hitboxRadiusStuds = 0.35,
        elasticity = 0,
        maxBounces = 0,
        fuseSec = 0,
        lifetimeSec = 3.0,
        splashRadiusStuds = 6.28,
        blastMaxImpulse = 0,
        blastMinFloor = 0,
        selfDamageScale = 0,
        ignoreLatencyRedirection = false,
        detonateOnImpact = true,
        sticky = false,
        accelerating = false,
    }),
    slingshot = pb({
        weaponId = "slingshot",
        speedStuds = 300,
        gravityStuds = 18,
        hitboxRadiusStuds = 1.25,
        elasticity = 0.5,
        maxBounces = 3,
        fuseSec = 0,
        lifetimeSec = 3.5,
        splashRadiusStuds = 0,
        blastMaxImpulse = 0,
        blastMinFloor = 0,
        selfDamageScale = 0,
        ignoreLatencyRedirection = false,
        detonateOnImpact = false,
        sticky = false,
        accelerating = false,
    }),
    spear = pb({
        weaponId = "spear",
        speedStuds = 220,
        gravityStuds = 16,
        hitboxRadiusStuds = 0.5,
        elasticity = 0,
        maxBounces = 0,
        fuseSec = 0,
        lifetimeSec = 4.0,
        splashRadiusStuds = 0,
        blastMaxImpulse = 0,
        blastMinFloor = 0,
        selfDamageScale = 0,
        ignoreLatencyRedirection = false,
        detonateOnImpact = true,
        sticky = true,
        accelerating = false,
    }),
    grenade = pb({
        weaponId = "grenade",
        speedStuds = 95,
        gravityStuds = 55,
        hitboxRadiusStuds = 0.3,
        elasticity = 0.45,
        maxBounces = 2,
        fuseSec = 2.0,
        lifetimeSec = 2.0,
        splashRadiusStuds = 16,
        blastMaxImpulse = 96,
        blastMinFloor = 26,
        selfDamageScale = 0.65,
        ignoreLatencyRedirection = false,
        detonateOnImpact = false,
        sticky = false,
        accelerating = false,
    }),
    smoke_grenade = pb({
        weaponId = "smoke_grenade",
        speedStuds = 95,
        gravityStuds = 55,
        hitboxRadiusStuds = 0.3,
        elasticity = 0,
        maxBounces = 0,
        fuseSec = 0,
        lifetimeSec = 4.0,
        splashRadiusStuds = 24,
        blastMaxImpulse = 0,
        blastMinFloor = 0,
        selfDamageScale = 0,
        ignoreLatencyRedirection = false,
        detonateOnImpact = true,
        sticky = false,
        accelerating = false,
    }),
    flashbang = pb({
        weaponId = "flashbang",
        speedStuds = 95,
        gravityStuds = 55,
        hitboxRadiusStuds = 0.3,
        elasticity = 0.45,
        maxBounces = 2,
        fuseSec = 1.5,
        lifetimeSec = 1.5,
        splashRadiusStuds = 28,
        blastMaxImpulse = 0,
        blastMinFloor = 0,
        selfDamageScale = 0,
        ignoreLatencyRedirection = false,
        detonateOnImpact = false,
        sticky = false,
        accelerating = false,
    }),
    molotov = pb({
        weaponId = "molotov",
        speedStuds = 95,
        gravityStuds = 55,
        hitboxRadiusStuds = 0.3,
        elasticity = 0,
        maxBounces = 0,
        fuseSec = 0,
        lifetimeSec = 4.0,
        splashRadiusStuds = 16,
        blastMaxImpulse = 0,
        blastMinFloor = 0,
        selfDamageScale = 1.0,
        ignoreLatencyRedirection = false,
        detonateOnImpact = true,
        sticky = false,
        accelerating = false,
    }),
    satchel = pb({
        weaponId = "satchel",
        speedStuds = 85,
        gravityStuds = 50,
        hitboxRadiusStuds = 0.35,
        elasticity = 0,
        maxBounces = 0,
        fuseSec = 0,
        lifetimeSec = 90.0,
        splashRadiusStuds = 12,
        blastMaxImpulse = 112,
        blastMinFloor = 30,
        selfDamageScale = 0.5,
        ignoreLatencyRedirection = false,
        detonateOnImpact = false,
        sticky = true,
        accelerating = false,
    }),
    freeze_ray = pb({
        weaponId = "freeze_ray",
        speedStuds = 175,
        gravityStuds = 0,
        hitboxRadiusStuds = 0.4,
        elasticity = 0,
        maxBounces = 0,
        fuseSec = 0,
        lifetimeSec = 3.0,
        splashRadiusStuds = 16,
        blastMaxImpulse = 0,
        blastMinFloor = 0,
        selfDamageScale = 0,
        ignoreLatencyRedirection = true,
        detonateOnImpact = true,
        sticky = false,
        accelerating = false,
    }),
    warpstone = pb({
        weaponId = "warpstone",
        speedStuds = 145,
        gravityStuds = 28,
        hitboxRadiusStuds = 0.125,
        elasticity = 0,
        maxBounces = 0,
        fuseSec = 0,
        lifetimeSec = 5.0,
        splashRadiusStuds = 0,
        blastMaxImpulse = 0,
        blastMinFloor = 0,
        selfDamageScale = 0,
        ignoreLatencyRedirection = false,
        detonateOnImpact = true,
        sticky = false,
        accelerating = false,
    }),
    elixir = pb({
        weaponId = "elixir",
        speedStuds = 95,
        gravityStuds = 50,
        hitboxRadiusStuds = 0.4,
        elasticity = 0,
        maxBounces = 0,
        fuseSec = 0,
        lifetimeSec = 4.0,
        splashRadiusStuds = 8,
        blastMaxImpulse = 0,
        blastMinFloor = 0,
        selfDamageScale = 0,
        ignoreLatencyRedirection = false,
        detonateOnImpact = true,
        sticky = false,
        accelerating = false,
    }),
} :: { [string]: ProjectileBehavior })

function BallisticsConfig.GetProjectileSpec(weaponId: string): ProjectileBehavior?
    return BallisticsConfig.Projectiles[weaponId]
end

return table.freeze(BallisticsConfig)
