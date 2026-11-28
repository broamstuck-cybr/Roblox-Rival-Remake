--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local passed = 0
local failed = 0

local function assertTrue(cond: boolean, msg: string): ()
    if cond then
        passed += 1
    else
        failed += 1
        print(`[FAIL] {msg}`)
    end
end

local function assertNear(actual: number, expected: number, eps: number, msg: string): ()
    if math.abs(actual - expected) <= eps then
        passed += 1
    else
        failed += 1
        print(`[FAIL] {msg} (expected {expected}, got {actual})`)
    end
end

-- Build lightweight Roblox runtime shim for loading src/shared modules under Lune
local fakeServices: { [string]: any } = {
    ReplicatedStorage = roblox.Instance.new("ReplicatedStorage"),
    RunService = {
        IsServer = function() return false end,
        IsClient = function() return false end,
    },
    SoundService = roblox.Instance.new("SoundService"),
    Players = roblox.Instance.new("Players"),
    Workspace = roblox.Instance.new("Workspace"),
}

local fakeGame = {
    GetService = function(_self: any, name: string): any
        if fakeServices[name] == nil then
            fakeServices[name] = roblox.Instance.new("Folder")
        end
        return fakeServices[name]
    end,
}

local loadedModules: { [string]: any } = {}

local function loadSharedModule(moduleName: string): any
    if loadedModules[moduleName] ~= nil then
        return loadedModules[moduleName]
    end
    local path = `src/shared/{moduleName}.luau`
    local source = fs.readFile(path)
    local bytecode = luau.compile(source)

    local env: { [string]: any } = {
        game = fakeGame,
        Vector2 = roblox.Vector2,
        Vector3 = roblox.Vector3,
        CFrame = roblox.CFrame,
        Color3 = roblox.Color3,
        UDim2 = roblox.UDim2,
        BrickColor = roblox.BrickColor,
        NumberSequence = roblox.NumberSequence,
        NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
        ColorSequence = roblox.ColorSequence,
        ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
        Enum = roblox.Enum,
        Instance = roblox.Instance,
        Random = Random,
        task = {
            wait = function() end,
            delay = function() end,
            spawn = function() end,
            defer = function() end,
        },
        math = math,
        table = table,
        string = string,
        os = os,
        typeof = typeof,
        type = type,
        tonumber = tonumber,
        tostring = tostring,
        error = error,
        pcall = pcall,
        xpcall = xpcall,
        select = select,
        next = next,
        pairs = pairs,
        ipairs = ipairs,
        print = print,
        warn = warn,
        assert = assert,
    }

    env.require = function(target: string): any
        local name = string.match(target, "([%w_]+)$") or target
        return loadSharedModule(name)
    end

    local fn = luau.load(bytecode, {
        debugName = path,
        environment = env,
    })
    local res = fn()
    loadedModules[moduleName] = res
    return res
end

-- 1. Load all shared modules
local GameConfig = loadSharedModule("GameConfig")
local Remotes = loadSharedModule("Remotes")
local WeaponConfig = loadSharedModule("WeaponConfig")
local BallisticsConfig = loadSharedModule("BallisticsConfig")
local CombatMath = loadSharedModule("CombatMath")
local MapRegistry = loadSharedModule("MapRegistry")
local RankedConfig = loadSharedModule("RankedConfig")
local SkinsWrapsConfig = loadSharedModule("SkinsWrapsConfig")
local EventsTasksConfig = loadSharedModule("EventsTasksConfig")
local AudioFX = loadSharedModule("AudioFX")
local Localization = loadSharedModule("Localization")
local Spring = loadSharedModule("Spring")
local ParabolaMath = loadSharedModule("ParabolaMath")

-- 2. Hygiene & --!strict check across owned Luau files
local ownedFiles = {
    "src/shared/GameConfig.luau",
    "src/shared/Remotes.luau",
    "src/shared/WeaponConfig.luau",
    "src/shared/BallisticsConfig.luau",
    "src/shared/CombatMath.luau",
    "src/shared/MapRegistry.luau",
    "src/shared/RankedConfig.luau",
    "src/shared/SkinsWrapsConfig.luau",
    "src/shared/EventsTasksConfig.luau",
    "src/shared/AudioFX.luau",
    "src/shared/Localization.luau",
    "src/shared/Spring.luau",
    "src/shared/ParabolaMath.luau",
    "src/server/ArchKit.luau",
    "src/server/DataService.luau",
    "src/server/LagCompService.luau",
    "src/server/ProjectileService.luau",
    "src/server/CombatService.luau",
    "src/server/MatchService.luau",
    "src/server/ShopAndEconomyService.luau",
    "src/server/ServerBootstrap.server.luau",
}
for _, f in ownedFiles do
    local src = fs.readFile(f)
    assertTrue(string.sub(src, 1, 9) == "--!strict", `{f} starts with --!strict`)
    assertTrue(string.find(src, "/home/", 1, true) == nil, `{f} has zero /home/ paths`)
    assertTrue(string.find(src, "TODO", 1, true) == nil, `{f} has zero TODOs`)
    assertTrue(string.find(src, "FIXME", 1, true) == nil, `{f} has zero FIXMEs`)
end

-- 3. WeaponConfig 55/55 validation
assertTrue(#WeaponConfig.AllIds == 55, `Expected 55 weapons, got {#WeaponConfig.AllIds}`)
assertTrue(#WeaponConfig.GetBySlot("Primary") == 17, "17 Primary weapons")
assertTrue(#WeaponConfig.GetBySlot("Secondary") == 12, "12 Secondary weapons")
assertTrue(#WeaponConfig.GetBySlot("Melee") == 11, "11 Melee weapons")
assertTrue(#WeaponConfig.GetBySlot("Utility") == 15, "15 Utility weapons")
assertTrue(WeaponConfig.Get("flashlight") == nil, "No fake Flashlight weapon")
assertTrue(WeaponConfig.Get("flashbang") ~= nil, "Official Flashbang exists")
assertTrue(#WeaponConfig.GUN_GAME_LADDER == 27, "Gun Game ladder has 27 steps")
assertTrue(WeaponConfig.GUN_GAME_LADDER[26] == "glass_cannon", "Gun Game step 26 = glass_cannon")
assertTrue(WeaponConfig.GUN_GAME_LADDER[27] == "glast_shard", "Gun Game step 27 = glast_shard")

local ar = WeaponConfig.GetOrError("assault_rifle")
assertNear(ar.damage, 12, 1e-4, "AR damage 12")
assertNear(ar.minDamage, 6, 1e-4, "AR minDamage 6")
assertNear(ar.criticalDamage, 15, 1e-4, "AR crit 15")
assertNear(ar.dropoffStartStuds, 50, 1e-4, "AR dropoff start 50")
assertNear(ar.dropoffEndStuds, 150, 1e-4, "AR dropoff end 150")

local sniper = WeaponConfig.GetOrError("sniper")
assertNear(sniper.damage, 50, 1e-4, "Sniper body 50")
assertNear(sniper.criticalDamage, 150, 1e-4, "Sniper HS 150")
assertNear(sniper.spreadDeg, 15, 1e-4, "Sniper hip spread 15")
assertNear(sniper.adsSpreadDeg, 0, 1e-4, "Sniper scoped spread 0")

local maul = WeaponConfig.GetOrError("maul")
assertNear(maul.rangeStuds, 8, 1e-4, "Maul U22 reach 8 studs")
assertNear(maul.damage, 75, 1e-4, "Maul swing 75")

assertTrue(
    WeaponConfig.GetTotalPassiveDoubleJumps({ "bow", "daggers", "fists", "grappler" }) == 4,
    "4 passive double jumps stack across slots"
)

-- 4. CombatMath & Ballistics checks
assertNear(CombatMath.ComputeDropoffDamage(ar, 0, false), 12, 1e-4, "AR 0 studs body = 12")
assertNear(CombatMath.ComputeDropoffDamage(ar, 100, false), 9, 1e-4, "AR 100 studs body = 9")
assertNear(CombatMath.ComputeDropoffDamage(ar, 200, false), 6, 1e-4, "AR 200 studs body = 6")
assertNear(CombatMath.ComputeDropoffDamage(ar, 200, true), 6, 1e-4, "AR 200 studs HS = 6")

local exo = WeaponConfig.GetOrError("exogun")
assertNear(CombatMath.ComputeDropoffDamage(exo, 60, true), 20, 1e-4, "Exogun 60 studs HS = 20")
assertNear(CombatMath.ComputeDropoffDamage(exo, 280, true), 4, 1e-4, "Exogun 280 studs HS = 4")

assertNear(CombatMath.ComputeEnergyRifleDamage(0), 20, 1e-4, "Energy Rifle direct = 20")
assertNear(CombatMath.ComputeEnergyRifleDamage(1), 60, 1e-4, "Energy Rifle bounce = 60")

assertNear(CombatMath.ComputeBowChargeDamage(0.0, false), 30, 1e-4, "Bow min body = 30")
assertNear(CombatMath.ComputeBowChargeDamage(1.0, true), 120, 1e-4, "Bow max HS = 120")

assertNear(CombatMath.ComputeSpreadConeAngle(sniper, false, 0, false), 15, 1e-4, "Sniper unscoped spread 15")
assertNear(CombatMath.ComputeSpreadConeAngle(sniper, true, 0, false), 0, 1e-4, "Sniper 0-frame quickscope spread 0")
local minigun = WeaponConfig.GetOrError("minigun")
assertNear(CombatMath.ComputeSpreadConeAngle(minigun, true, 20, false), 4.6, 1e-4, "Minigun dynamic spread")

local pelletDirs = CombatMath.ComputeShotgunPelletDirs(roblox.Vector3.new(0, 0, -1), 10, 6.5, 42)
assertTrue(#pelletDirs == 10, "Shotgun generates 10 pellet dirs")

local nextP, nextV = CombatMath.StepProjectile(
    roblox.Vector3.new(0, 10, 0),
    roblox.Vector3.new(0, 0, -100),
    48,
    0.05
)
assertNear(nextP.Z, -5, 1e-4, "Stepped projectile forward Z")
assertNear(nextP.Y, 10 - 0.5 * 48 * 0.0025, 1e-4, "Stepped projectile gravity drop Y")
assertNear(nextV.Y, -2.4, 1e-4, "Stepped projectile gravity vel Y")

local bounced = CombatMath.ReflectVelocity(roblox.Vector3.new(0, -10, 10), roblox.Vector3.new(0, 1, 0), 0.5)
assertNear(bounced.Y, 5, 1e-4, "ReflectVelocity bounces Y with 0.5 elasticity")

local blast = CombatMath.ComputeBlastImpulse(roblox.Vector3.new(0, 0, 0), roblox.Vector3.new(0, 4, 0), 16, 92, 24)
assertTrue(blast.Y > 50, "Blast impulse launches upward")

assertTrue(CombatMath.CanWeaponBypass(WeaponConfig.GetOrError("spray"), "RiotShield"), "Spray bypasses Riot Shield")
assertTrue(CombatMath.CanWeaponBypass(WeaponConfig.GetOrError("spray"), "KatanaDeflect"), "Spray bypasses Katana Deflect")
assertTrue(not CombatMath.CanWeaponBypass(ar, "RiotShield"), "AR does not bypass Riot Shield")
assertTrue(
    CombatMath.IsBackstabAngle(
        roblox.Vector3.new(0, 0, -1),
        roblox.Vector3.new(0, 0, -1),
        roblox.Vector3.new(0, 0, -1)
    ),
    "Backstab true behind victim"
)
assertTrue(
    not CombatMath.IsBackstabAngle(
        roblox.Vector3.new(0, 0, -1),
        roblox.Vector3.new(0, 0, 1),
        roblox.Vector3.new(0, 0, -1)
    ),
    "Backstab false face-to-face"
)

-- 5. MapRegistry & 0 AABB overlap check
assertTrue(#MapRegistry.AllArenas == 14, "MapRegistry has all 14 core arenas")
local mapOk, mapErr = MapRegistry.CheckNonOverlapping()
assertTrue(mapOk, `MapRegistry non-overlapping check failed: {tostring(mapErr)}`)
assertTrue(MapRegistry.Get("big_docks") ~= nil, "big_docks present")
assertTrue(#MapRegistry.GetMapsForMode("Beginner 2v2") >= 1, "Beginner 2v2 maps exist")

-- 6. Ranked, Economy, Events, Localization & Remotes checks
assertTrue(#RankedConfig.TIERS == 21, "Unranked + 20 ranked tiers")
assertTrue(RankedConfig.GetTierForElo(2500, 5, nil).name == "Unranked", "Placements < 10 -> Unranked")
assertTrue(RankedConfig.GetTierForElo(3600, 10, nil).name == "Nemesis", "3600 ELO -> Nemesis")
assertTrue(RankedConfig.GetTierForElo(4200, 10, 50).name == "Archnemesis", "Top 200 -> Archnemesis")
assertTrue(RankedConfig.GetTierForElo(4200, 10, 250).name == "Nemesis", "Rank 250 -> Nemesis")

local partyOk1, _ = RankedConfig.CanPartyQueue({ 3700, 3600 }, "ranked_2v2")
assertTrue(not partyOk1, "Nemesis+ blocked from Ranked 2v2")
local partyOk2, _ = RankedConfig.CanPartyQueue({ 1000, 1500 }, "ranked_2v2")
assertTrue(not partyOk2, "Party >400 ELO gap blocked")

assertTrue(not RankedConfig.IsWeaponBannable("assault_rifle", { 2, 10 }), "Starter protected when player owns <=4")
assertTrue(RankedConfig.IsWeaponBannable("assault_rifle", { 5, 6 }), "Starter bannable when all own >4")

local winG, lossD = RankedConfig.ComputeEloDelta(1200, 1200, false, false, true)
assertTrue(winG > 0 and lossD == 0, "Daily ELO shield prevents loss < 1800 ELO")

assertTrue(SkinsWrapsConfig.GetSkin("glorious") ~= nil, "Glorious skin present")
assertTrue(SkinsWrapsConfig.GetWrap("beggar") ~= nil, "Beggar wrap present")
assertTrue(#SkinsWrapsConfig.AllWraps == 14, "14 wraps present")
assertTrue(#SkinsWrapsConfig.AllCharms == 14, "14 charms present")
assertTrue(#SkinsWrapsConfig.AllFinishers == 14, "14 finishers present")

local begKeys = 0
for _, t in EventsTasksConfig.BEGINNER_TASKS do
    begKeys += t.rewardKeys
end
assertTrue(begKeys == 18, "Beginner tasks total 18 Keys")
assertTrue(#EventsTasksConfig.SEASONAL_EVENTS == 11, "11 seasonal events")

local locOk, locCount, locErr = Localization.VerifyParity()
assertTrue(locOk, `EN/VI parity check failed ({locCount}): {tostring(locErr)}`)

assertTrue(#Remotes.EventNames == 34, `Expected 34 remotes, got {#Remotes.EventNames}`)
assertTrue(AudioFX.Cues.HitmarkerCrit ~= nil, "AudioFX cues loaded")
assertTrue(BallisticsConfig.NON_REDIRECTED_PROJECTILES.rpg == true, "RPG ignores latency redirection")
assertTrue(#GameConfig.WIN_STREAK_RECOVERY_KEYS == 6, "6 win streak recovery tiers")

-- 7. Spring, ParabolaMath, Stance Spread & Anti-Tunneling checks
local sp = Spring.new(5, 50, 4, 4)
sp:Shove(roblox.Vector3.new(0 / 0, 10, math.huge))
local spPos = sp:Update(0.016)
assertTrue(spPos.X == spPos.X and spPos.Y > 0 and spPos.Z == spPos.Z, "Spring sanitizes NaN/Inf shove cleanly")
sp:Reset()
assertNear(sp.Position.Y, 0, 1e-4, "Spring reset zeros Position")

local para = ParabolaMath.FromLaunch(roblox.Vector3.new(0, 5, 0), roblox.Vector3.new(0, 20, -60), -196.2, 12)
local pMid = ParabolaMath.SamplePoint(para, 0.5)
assertTrue(pMid.Y > 5 and pMid.Z < 0, "ParabolaMath samples rising arc forward")

assertNear(CombatMath.ComputeSpreadConeAngle(ar, false, 0, false, true, false), 0.55, 1e-4, "AR crouch spread 0.55x")
assertNear(CombatMath.ComputeSpreadConeAngle(ar, false, 0, false, false, true), 1.65, 1e-4, "AR airborne spread 1.65x")
assertNear(
    CombatMath.SegmentDistanceToPoint(roblox.Vector3.new(0, 0, 0), roblox.Vector3.new(30, 0, 0), roblox.Vector3.new(15, 3, 0)),
    3,
    1e-4,
    "SegmentDistanceToPoint catches swept midpoint"
)

print(`Lune Phase 2 Suite: {passed} passed, {failed} failed`)
if failed > 0 then
    process.exit(1)
end
