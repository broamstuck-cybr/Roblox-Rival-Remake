--!strict
local BallisticsConfig = require("./BallisticsConfig")
local WeaponConfig = require("./WeaponConfig")

export type DefenseMode = "RiotShield" | "KatanaDeflect" | "Holodome"

local CombatMath = {}

function CombatMath.ComputeDropoffDamage(
    spec: WeaponConfig.WeaponSpec,
    distanceStuds: number,
    isHeadshot: boolean
): number
    if spec.dropoffEndStuds <= spec.dropoffStartStuds or spec.minDamage >= spec.damage then
        return if isHeadshot then spec.criticalDamage else spec.damage
    end

    local span = math.max(spec.dropoffEndStuds - spec.dropoffStartStuds, 0.001)
    local t = math.clamp((distanceStuds - spec.dropoffStartStuds) / span, 0, 1)

    if isHeadshot then
        local startDmg = spec.criticalDamage
        local endDmg = spec.minCriticalDamage
        return startDmg + (endDmg - startDmg) * t
    end

    return spec.damage + (spec.minDamage - spec.damage) * t
end

function CombatMath.ComputeBowChargeDamage(chargeRatio: number, isHeadshot: boolean): number
    local clamped = math.clamp(chargeRatio, 0, 1)
    local bodyDamage = 30
    if clamped >= 1.0 then
        bodyDamage = 60
    elseif clamped >= 0.66 then
        bodyDamage = 45
    elseif clamped >= 0.33 then
        bodyDamage = 37.5
    end
    return if isHeadshot then bodyDamage * 2 else bodyDamage
end

function CombatMath.ComputeEnergyRifleDamage(bouncesCount: number): number
    if bouncesCount >= 1 then
        return 60
    end
    return 20
end

function CombatMath.ComputeSpreadConeAngle(
    spec: WeaponConfig.WeaponSpec,
    isAdsOrScoped: boolean,
    moveSpeedStuds: number,
    isFanHammer: boolean?,
    isCrouching: boolean?,
    isAirborne: boolean?
): number
    if isFanHammer and spec.id == "revolver" then
        return 7.0
    end
    local baseSpread = if isAdsOrScoped then spec.adsSpreadDeg else spec.spreadDeg
    if spec.id == "minigun" then
        baseSpread += math.max(0, moveSpeedStuds) * BallisticsConfig.MINIGUN_MOVE_SPREAD_DEG_PER_STUD_SEC
    end
    if isCrouching then
        baseSpread *= 0.55
    elseif isAirborne then
        baseSpread *= 1.65
    end
    return math.max(0, baseSpread)
end

function CombatMath.SegmentDistanceToPoint(a: Vector3, b: Vector3, p: Vector3): number
    local ab = b - a
    local lenSq = ab:Dot(ab)
    if lenSq < 1e-6 then
        return (p - a).Magnitude
    end
    local t = math.clamp((p - a):Dot(ab) / lenSq, 0, 1)
    local closest = a + ab * t
    return (p - closest).Magnitude
end

function CombatMath.ApplySpreadToDirection(dir: Vector3, spreadDeg: number, seed: number): Vector3
    local unitDir = if dir.Magnitude > 1e-4 then dir.Unit else Vector3.zAxis
    if spreadDeg <= 0 then
        return unitDir
    end
    local rng = Random.new(seed)
    local maxRad = math.rad(spreadDeg)
    local angle = rng:NextNumber(0, maxRad)
    local roll = rng:NextNumber(0, math.pi * 2)
    local upRef = if math.abs(unitDir.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
    local cf = CFrame.lookAt(Vector3.zero, unitDir, upRef)
    local localOffset = CFrame.Angles(0, 0, roll) * CFrame.Angles(angle, 0, 0)
    return (cf * localOffset).LookVector.Unit
end

function CombatMath.ComputeShotgunPelletDirs(
    dir: Vector3,
    pellets: number,
    spreadDeg: number,
    seed: number
): { Vector3 }
    local unitDir = if dir.Magnitude > 1e-4 then dir.Unit else Vector3.zAxis
    if pellets <= 1 then
        return { CombatMath.ApplySpreadToDirection(unitDir, spreadDeg, seed) }
    end

    local dirs: { Vector3 } = {}
    local upRef = if math.abs(unitDir.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
    local basis = CFrame.lookAt(Vector3.zero, unitDir, upRef)
    local maxRad = math.rad(spreadDeg)

    -- Center pellet + inner ring (3) + outer ring (6) for predictable RIVALS scatter
    table.insert(dirs, unitDir)
    local innerCount = math.min(3, pellets - 1)
    for i = 1, innerCount do
        local theta = ((i - 1) / innerCount) * math.pi * 2
        local cone = maxRad * 0.45
        local rotated = basis * CFrame.Angles(0, 0, theta) * CFrame.Angles(cone, 0, 0)
        table.insert(dirs, rotated.LookVector.Unit)
    end
    local remaining = pellets - 1 - innerCount
    for i = 1, remaining do
        local theta = ((i - 1) / math.max(1, remaining)) * math.pi * 2 + 0.31
        local cone = maxRad * 0.95
        local rotated = basis * CFrame.Angles(0, 0, theta) * CFrame.Angles(cone, 0, 0)
        table.insert(dirs, rotated.LookVector.Unit)
    end
    return dirs
end

function CombatMath.StepProjectile(
    pos: Vector3,
    vel: Vector3,
    gravityStuds: number,
    dt: number
): (Vector3, Vector3)
    local clampedDt = math.clamp(dt, 0, BallisticsConfig.HEARTBEAT_DT_CAP_SEC)
    local accel = Vector3.new(0, -gravityStuds, 0)
    local nextPos = pos + vel * clampedDt + 0.5 * accel * (clampedDt * clampedDt)
    local nextVel = vel + accel * clampedDt
    return nextPos, nextVel
end

function CombatMath.ReflectVelocity(vel: Vector3, normal: Vector3, elasticity: number): Vector3
    local n = if normal.Magnitude > 1e-4 then normal.Unit else Vector3.yAxis
    local reflected = vel - 2 * vel:Dot(n) * n
    return reflected * math.clamp(elasticity, 0, 1)
end

function CombatMath.ComputeSplashDamage(
    maxDamage: number,
    minDamage: number,
    distanceStuds: number,
    radiusStuds: number
): number
    if radiusStuds <= 0 or distanceStuds > radiusStuds then
        return 0
    end
    local t = math.clamp(distanceStuds / radiusStuds, 0, 1)
    return maxDamage + (minDamage - maxDamage) * t
end

function CombatMath.ComputeBlastImpulse(
    origin: Vector3,
    targetPos: Vector3,
    radiusStuds: number,
    maxImpulse: number,
    minFloor: number
): Vector3
    if radiusStuds <= 0 then
        return Vector3.zero
    end
    local delta = targetPos - origin
    local dist = delta.Magnitude
    if dist > radiusStuds then
        return Vector3.zero
    end
    local falloff = 1 - math.clamp(dist / radiusStuds, 0, 1)
    local mag = maxImpulse * falloff * 0.85 + minFloor
    local horizDir = if dist > 0.05 then delta.Unit else Vector3.yAxis
    local launchDir = (horizDir + Vector3.new(0, 0.45, 0)).Unit
    return launchDir * mag
end

function CombatMath.CanWeaponBypass(spec: WeaponConfig.WeaponSpec, defense: DefenseMode): boolean
    if defense == "RiotShield" then
        return spec.bypassRiotShield
    elseif defense == "KatanaDeflect" then
        return spec.bypassKatanaDeflect
    elseif defense == "Holodome" then
        return spec.deliveryType == "ProjectileExplosive" or spec.id == "rpg"
    end
    return false
end

function CombatMath.ParseBurstSpec(fireMode: string): (number, number)
    local countStr, intervalStr = string.match(fireMode, "^Burst(%d+)_([%d%.]+)s$")
    if countStr ~= nil and intervalStr ~= nil then
        local count = tonumber(countStr)
        local interval = tonumber(intervalStr)
        if count ~= nil and interval ~= nil and count > 1 and interval > 0 then
            return math.floor(count), interval
        end
    end
    return 1, 0
end

function CombatMath.IsBackstabAngle(
    attackerLook: Vector3,
    victimLook: Vector3,
    attackerToVictimDir: Vector3
): boolean
    local flatVictim = Vector3.new(victimLook.X, 0, victimLook.Z)
    local flatDir = Vector3.new(attackerToVictimDir.X, 0, attackerToVictimDir.Z)
    local flatAttacker = Vector3.new(attackerLook.X, 0, attackerLook.Z)
    if flatVictim.Magnitude < 1e-3 or flatDir.Magnitude < 1e-3 or flatAttacker.Magnitude < 1e-3 then
        return false
    end
    local sameFacing = flatVictim.Unit:Dot(flatDir.Unit) > 0.35
    local attackerFacing = flatAttacker.Unit:Dot(flatDir.Unit) > 0.35
    return sameFacing and attackerFacing
end

return table.freeze(CombatMath)
