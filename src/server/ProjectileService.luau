--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BallisticsConfig = require("../ReplicatedStorage/Shared/BallisticsConfig")
local CombatMath = require("../ReplicatedStorage/Shared/CombatMath")
local Remotes = require("../ReplicatedStorage/Shared/Remotes")
local WeaponConfig = require("../ReplicatedStorage/Shared/WeaponConfig")

export type ActiveProjectile = {
    id: number,
    owner: Player,
    weaponId: string,
    spec: WeaponConfig.WeaponSpec,
    behavior: BallisticsConfig.ProjectileBehavior,
    spawnPos: Vector3,
    pos: Vector3,
    vel: Vector3,
    bouncesLeft: number,
    ageSec: number,
    fuseRemainingSec: number?,
    chargeRatio: number,
    isStickyPlaced: boolean,
    stuckPart: BasePart?,
    stuckLocalOffset: Vector3,
}

export type SmokeCloudZone = {
    id: number,
    pos: Vector3,
    radius: number,
    expiresAt: number,
}

export type FirePoolZone = {
    id: number,
    owner: Player,
    pos: Vector3,
    radius: number,
    dps: number,
    afterburnTotal: number,
    expiresAt: number,
    nextTickAt: number,
}

export type CombatHooks = {
    ApplyHitDamage: (
        attacker: Player,
        victim: Player,
        weaponSpec: WeaponConfig.WeaponSpec,
        rawDamage: number,
        isHeadshot: boolean,
        hitPos: Vector3,
        canBypassShield: boolean,
        canBypassDeflect: boolean
    ) -> boolean,
    ApplyBlastImpulseToPlayer: (player: Player, impulse: Vector3) -> (),
    ApplyStatusEffectToPlayer: (
        attacker: Player?,
        victim: Player,
        effectType: "Freeze" | "Slow" | "Burn" | "Blind" | "Stun" | "SpeedBoost" | "Shield" | "Smoke" | "Warped",
        durationSec: number,
        magnitude: number
    ) -> (),
    HealPlayer: (player: Player, amount: number) -> (),
    AreEnemies: (a: Player, b: Player) -> boolean,
    DamageWorldProp: (
        attacker: Player,
        part: BasePart,
        amount: number,
        hitPos: Vector3,
        isHeadshot: boolean?,
        weaponSpec: WeaponConfig.WeaponSpec?
    ) -> boolean,
    DamageBotsInRadius: ((
        attacker: Player,
        center: Vector3,
        radius: number,
        maxDamage: number,
        weaponSpec: WeaponConfig.WeaponSpec,
        statusEffect: string?,
        statusDuration: number?
    ) -> ())?,
    SpawnSpearPickup: (owner: Player, pos: Vector3, normal: Vector3) -> (),
}

local ProjectileService = {}

local nextProjId = 1
local activeProjectiles: { [number]: ActiveProjectile? } = {}
local activeSmokeClouds: { SmokeCloudZone } = {}
local activeFirePools: { FirePoolZone } = {}
local hooks: CombatHooks? = nil
local heartbeatConn: RBXScriptConnection? = nil

local projRayParams = RaycastParams.new()
projRayParams.FilterType = Enum.RaycastFilterType.Exclude
local losRayParams = RaycastParams.new()
losRayParams.FilterType = Enum.RaycastFilterType.Exclude

local function getCharacterFromPart(part: Instance?): (Model?, Player?)
    local cur = part
    while cur ~= nil and cur ~= Workspace do
        if cur:IsA("Model") then
            local hum = cur:FindFirstChildOfClass("Humanoid")
            if hum ~= nil then
                return cur, Players:GetPlayerFromCharacter(cur)
            end
        end
        cur = cur.Parent
    end
    return nil, nil
end

local function detonateExplosion(proj: ActiveProjectile, center: Vector3, normal: Vector3): ()
    local behavior = proj.behavior
    local radius = behavior.splashRadiusStuds
    Remotes.Get("ProjectileImpact"):FireAllClients(proj.id, center, normal, proj.weaponId, radius)

    local cb = hooks
    if cb == nil then
        return
    end

    if proj.weaponId == "smoke_grenade" then
        -- Smoke extinguishes fire pools in radius
        for i = #activeFirePools, 1, -1 do
            local fp = activeFirePools[i]
            if (fp.pos - center).Magnitude <= radius + fp.radius * 0.5 then
                table.remove(activeFirePools, i)
            end
        end
        table.insert(activeSmokeClouds, {
            id = proj.id,
            pos = center,
            radius = radius,
            expiresAt = os.clock() + BallisticsConfig.SMOKE_DURATION_SEC,
        })
        return
    end

    if proj.weaponId == "molotov" or proj.weaponId == "flare_gun" then
        local insideSmoke = false
        for _, sc in activeSmokeClouds do
            if (sc.pos - center).Magnitude <= sc.radius then
                insideSmoke = true
                break
            end
        end
        if not insideSmoke then
            local isMolotov = proj.weaponId == "molotov"
            table.insert(activeFirePools, {
                id = proj.id,
                owner = proj.owner,
                pos = center,
                radius = radius,
                dps = if isMolotov then BallisticsConfig.MOLOTOV_DPS else BallisticsConfig.FLARE_BURN_DPS,
                afterburnTotal = if isMolotov
                    then BallisticsConfig.MOLOTOV_AFTERBURN_TOTAL
                    else BallisticsConfig.FLARE_AFTERBURN_TOTAL,
                expiresAt = os.clock() + (if isMolotov then BallisticsConfig.MOLOTOV_DURATION_SEC else 6.0),
                nextTickAt = os.clock(),
            })
        end
    end

    for _, target in Players:GetPlayers() do
        local char = target.Character
        if char == nil then
            continue
        end
        local root = char:FindFirstChild("HumanoidRootPart")
        if root == nil or not root:IsA("BasePart") then
            continue
        end
        local dist = (root.Position - center).Magnitude
        if dist > radius then
            continue
        end

        if proj.weaponId == "flashbang" then
            if target ~= proj.owner and not cb.AreEnemies(proj.owner, target) then
                continue
            end
            local exclude: { Instance } = {}
            if char ~= nil then
                table.insert(exclude, char)
            end
            if proj.owner.Character ~= nil then
                table.insert(exclude, proj.owner.Character)
            end
            losRayParams.FilterDescendantsInstances = exclude
            local losVec = root.Position - center
            local losBlocked = if losVec.Magnitude > 0.25
                then Workspace:Raycast(center, losVec, losRayParams) ~= nil
                else false
            if losBlocked then
                continue
            end
            local toFlash = center - root.Position
            local look = root.CFrame.LookVector
            local facing = if toFlash.Magnitude > 0.05 then look:Dot(toFlash.Unit) > 0.1 else true
            local blindDuration = BallisticsConfig.FLASHBANG_BLIND_SEC
                * (if facing then 1 else BallisticsConfig.FLASHBANG_OFFSCREEN_STRENGTH)
            cb.ApplyStatusEffectToPlayer(proj.owner, target, "Blind", blindDuration, if facing then 1 else 0.25)
            continue
        end

        if proj.weaponId == "freeze_ray" then
            if target ~= proj.owner and cb.AreEnemies(proj.owner, target) then
                cb.ApplyStatusEffectToPlayer(proj.owner, target, "Freeze", BallisticsConfig.FREEZE_RAY_FREEZE_SEC, 1)
            end
            continue
        end

        if proj.weaponId == "elixir" then
            if target == proj.owner or not cb.AreEnemies(proj.owner, target) then
                cb.HealPlayer(target, 25)
            else
                cb.ApplyStatusEffectToPlayer(proj.owner, target, "Burn", 4.0, 12.5)
            end
            continue
        end

        if behavior.blastMaxImpulse > 0 and (target == proj.owner or cb.AreEnemies(proj.owner, target)) then
            local impulse = CombatMath.ComputeBlastImpulse(
                center,
                root.Position,
                radius,
                behavior.blastMaxImpulse,
                behavior.blastMinFloor
            )
            if proj.weaponId == "satchel" then
                impulse *= BallisticsConfig.SATCHEL_KNOCKBACK_MULT
            end
            cb.ApplyBlastImpulseToPlayer(target, impulse)
        end

        local maxSplash = proj.spec.damage
        if proj.weaponId == "grenade" then
            maxSplash = 75
        elseif proj.weaponId == "molotov" then
            maxSplash = BallisticsConfig.MOLOTOV_SPLASH_DAMAGE
        elseif proj.weaponId == "exogun" then
            local travelDist = (center - proj.spawnPos).Magnitude
            maxSplash = CombatMath.ComputeDropoffDamage(proj.spec, travelDist, false)
        end

        local dmg = CombatMath.ComputeSplashDamage(maxSplash, maxSplash * 0.25, dist, radius)
        if target == proj.owner then
            dmg *= behavior.selfDamageScale
            if dmg > 0 then
                cb.ApplyHitDamage(proj.owner, target, proj.spec, dmg, false, root.Position, true, true)
            end
        elseif cb.AreEnemies(proj.owner, target) and dmg > 0 then
            cb.ApplyHitDamage(
                proj.owner,
                target,
                proj.spec,
                dmg,
                false,
                root.Position,
                proj.spec.bypassRiotShield,
                proj.spec.bypassKatanaDeflect
            )
        end
    end

    if cb.DamageBotsInRadius ~= nil and radius > 0 then
        if proj.weaponId == "flashbang" then
            cb.DamageBotsInRadius(proj.owner, center, radius, 0, proj.spec, "Blind", BallisticsConfig.FLASHBANG_BLIND_SEC)
        elseif proj.weaponId == "freeze_ray" then
            cb.DamageBotsInRadius(proj.owner, center, radius, 0, proj.spec, "Freeze", BallisticsConfig.FREEZE_RAY_FREEZE_SEC)
        elseif proj.weaponId == "elixir" then
            cb.DamageBotsInRadius(proj.owner, center, radius, 0, proj.spec, "Burn", 4.0)
        else
            local botSplash = proj.spec.damage
            if proj.weaponId == "grenade" then
                botSplash = 75
            elseif proj.weaponId == "molotov" then
                botSplash = BallisticsConfig.MOLOTOV_SPLASH_DAMAGE
            elseif proj.weaponId == "exogun" then
                local travelDist = (center - proj.spawnPos).Magnitude
                botSplash = CombatMath.ComputeDropoffDamage(proj.spec, travelDist, false)
            end
            local botStatus = if proj.weaponId == "molotov" or proj.weaponId == "flare_gun" then "Burn" else nil
            cb.DamageBotsInRadius(proj.owner, center, radius, botSplash, proj.spec, botStatus, if botStatus ~= nil then 2.0 else nil)
        end
    end
end

function ProjectileService.SetHooks(newHooks: CombatHooks): ()
    hooks = newHooks
end

function ProjectileService.IsPointInSmoke(pos: Vector3): boolean
    local now = os.clock()
    for _, sc in activeSmokeClouds do
        if sc.expiresAt > now and (sc.pos - pos).Magnitude <= sc.radius then
            return true
        end
    end
    return false
end

function ProjectileService.SpawnProjectile(
    owner: Player,
    weaponSpec: WeaponConfig.WeaponSpec,
    origin: Vector3,
    dir: Vector3,
    chargeRatio: number?,
    cookedElapsedSec: number?
): number?
    local behavior = BallisticsConfig.GetProjectileSpec(weaponSpec.id)
    if behavior == nil then
        return nil
    end

    local unitDir = if dir.Magnitude > 1e-4 then dir.Unit else Vector3.zAxis
    local speedScale = if weaponSpec.id == "bow"
        then 0.55 + 0.45 * math.clamp(chargeRatio or 1, 0, 1)
        else 1.0
    local vel = unitDir * (behavior.speedStuds * speedScale)

    local id = nextProjId
    nextProjId += 1

    local fuse: number? = nil
    if behavior.fuseSec > 0 then
        local cook = if weaponSpec.id == "grenade" then math.clamp(cookedElapsedSec or 0, 0, behavior.fuseSec - 0.05) else 0
        fuse = math.max(0.05, behavior.fuseSec - cook)
    end

    local proj: ActiveProjectile = {
        id = id,
        owner = owner,
        weaponId = weaponSpec.id,
        spec = weaponSpec,
        behavior = behavior,
        spawnPos = origin,
        pos = origin,
        vel = vel,
        bouncesLeft = behavior.maxBounces,
        ageSec = 0,
        fuseRemainingSec = fuse,
        chargeRatio = chargeRatio or 1,
        isStickyPlaced = false,
        stuckPart = nil,
        stuckLocalOffset = Vector3.zero,
    }
    activeProjectiles[id] = proj

    Remotes.Get("ProjectileSpawn"):FireAllClients(
        id,
        owner.UserId,
        weaponSpec.id,
        origin,
        vel,
        behavior.gravityStuds,
        behavior.hitboxRadiusStuds,
        behavior.maxBounces,
        behavior.lifetimeSec
    )

    return id
end

function ProjectileService.DetonateOwnerSatchels(owner: Player): number
    local count = 0
    for id, proj in activeProjectiles do
        if proj ~= nil and proj.owner == owner and proj.weaponId == "satchel" then
            activeProjectiles[id] = nil
            detonateExplosion(proj, proj.pos, Vector3.yAxis)
            count += 1
        end
    end
    return count
end

function ProjectileService.ReactivateOwnerWarpstone(owner: Player): boolean
    for id, proj in activeProjectiles do
        if proj ~= nil and proj.owner == owner and proj.weaponId == "warpstone" then
            local dest = proj.pos
            activeProjectiles[id] = nil
            local char = owner.Character
            if char ~= nil then
                local root = char:FindFirstChild("HumanoidRootPart")
                if root ~= nil and root:IsA("BasePart") then
                    root.CFrame = CFrame.new(dest + Vector3.new(0, 3, 0)) * root.CFrame.Rotation
                end
            end
            Remotes.Get("ProjectileImpact"):FireAllClients(id, dest, Vector3.yAxis, "warpstone", 4)
            return true
        end
    end
    return false
end

function ProjectileService.GetActiveProjectiles(): { [number]: ActiveProjectile? }
    return activeProjectiles
end

function ProjectileService.DeflectProjectilesInArc(
    deflector: Player,
    origin: Vector3,
    lookDir: Vector3,
    radiusStuds: number
): number
    local deflectedCount = 0
    local unitLook = if lookDir.Magnitude > 1e-4 then lookDir.Unit else Vector3.zAxis
    for _, proj in activeProjectiles do
        if proj ~= nil and not proj.isStickyPlaced and proj.owner ~= deflector then
            if proj.spec.bypassKatanaDeflect then
                continue
            end
            local delta = proj.pos - origin
            if delta.Magnitude <= radiusStuds then
                proj.owner = deflector
                proj.vel = unitLook * math.max(proj.vel.Magnitude, proj.behavior.speedStuds)
                Remotes.Get("WeaponFx"):FireAllClients(
                    deflector.UserId,
                    proj.weaponId,
                    proj.pos,
                    proj.pos + unitLook * 20,
                    unitLook,
                    false,
                    true,
                    true
                )
                deflectedCount += 1
            end
        end
    end
    return deflectedCount
end

function ProjectileService.ReflectProjectilesInCone(
    newOwner: Player,
    origin: Vector3,
    lookDir: Vector3,
    rangeStuds: number
): number
    local reflectedCount = 0
    local unitLook = if lookDir.Magnitude > 1e-4 then lookDir.Unit else Vector3.zAxis
    for _, proj in activeProjectiles do
        if proj ~= nil and not proj.isStickyPlaced then
            local delta = proj.pos - origin
            if delta.Magnitude <= rangeStuds and (delta.Magnitude < 1 or delta.Unit:Dot(unitLook) > 0.35) then
                proj.owner = newOwner
                proj.vel = unitLook * math.max(proj.vel.Magnitude, proj.behavior.speedStuds)
                reflectedCount += 1
            end
        end
    end
    -- Push active smoke clouds forward via Airblast
    for _, sc in activeSmokeClouds do
        local delta = sc.pos - origin
        if delta.Magnitude <= rangeStuds + sc.radius then
            sc.pos += unitLook * 18
        end
    end
    -- Extinguish Molotov / Flare Gun fire zones in Airblast cone
    for i = #activeFirePools, 1, -1 do
        local fp = activeFirePools[i]
        local delta = fp.pos - origin
        if delta.Magnitude <= rangeStuds + fp.radius then
            table.remove(activeFirePools, i)
        end
    end
    return reflectedCount
end

function ProjectileService.Start(): ()
    if heartbeatConn ~= nil then
        return
    end
    heartbeatConn = RunService.Heartbeat:Connect(function(rawDt: number)
        local dt = math.clamp(rawDt, 0, BallisticsConfig.HEARTBEAT_DT_CAP_SEC)
        local now = os.clock()

        for i = #activeSmokeClouds, 1, -1 do
            if activeSmokeClouds[i].expiresAt <= now then
                table.remove(activeSmokeClouds, i)
            end
        end

        for i = #activeFirePools, 1, -1 do
            local fp = activeFirePools[i]
            if fp.expiresAt <= now then
                table.remove(activeFirePools, i)
            elseif now >= fp.nextTickAt then
                fp.nextTickAt = now + 0.25
                local cb = hooks
                if cb ~= nil then
                    for _, target in Players:GetPlayers() do
                        local char = target.Character
                        local root = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
                        if root ~= nil and root:IsA("BasePart") then
                            if (root.Position - fp.pos).Magnitude <= fp.radius then
                                local spec = WeaponConfig.GetOrError("molotov")
                                if target == fp.owner or cb.AreEnemies(fp.owner, target) then
                                    cb.ApplyHitDamage(fp.owner, target, spec, fp.dps * 0.25, false, root.Position, true, true)
                                    cb.ApplyStatusEffectToPlayer(fp.owner, target, "Burn", 2.0, fp.afterburnTotal * 0.5)
                                end
                            end
                        end
                    end
                    if cb.DamageBotsInRadius ~= nil then
                        cb.DamageBotsInRadius(fp.owner, fp.pos, fp.radius, fp.dps * 0.25, WeaponConfig.GetOrError("molotov"), "Burn", 2.0)
                    end
                end
            end
        end

        for id, proj in activeProjectiles do
            if proj == nil then
                continue
            end
            proj.ageSec += dt
            if proj.ageSec >= proj.behavior.lifetimeSec then
                activeProjectiles[id] = nil
                if proj.fuseRemainingSec ~= nil then
                    detonateExplosion(proj, proj.pos, Vector3.yAxis)
                end
                continue
            end

            if proj.fuseRemainingSec ~= nil then
                proj.fuseRemainingSec -= dt
                if proj.fuseRemainingSec <= 0 then
                    activeProjectiles[id] = nil
                    detonateExplosion(proj, proj.pos, Vector3.yAxis)
                    continue
                end
            end

            if proj.isStickyPlaced then
                if proj.stuckPart ~= nil and proj.stuckPart.Parent ~= nil then
                    proj.pos = proj.stuckPart.CFrame:PointToWorldSpace(proj.stuckLocalOffset)
                end
                continue
            end

            if proj.behavior.accelerating then
                proj.vel *= (1 + 1.4 * dt)
            end

            local nextPos, nextVel = CombatMath.StepProjectile(proj.pos, proj.vel, proj.behavior.gravityStuds, dt)
            local delta = nextPos - proj.pos
            if delta.Magnitude < 1e-4 then
                proj.pos = nextPos
                proj.vel = nextVel
                continue
            end

            local ignoreList: { Instance } = {}
            if proj.owner.Character ~= nil and proj.ageSec < 0.25 then
                table.insert(ignoreList, proj.owner.Character)
            end
            projRayParams.FilterDescendantsInstances = ignoreList

            local radius = proj.behavior.hitboxRadiusStuds
            local hitResult: RaycastResult? = nil
            if radius > 0.1 then
                hitResult = Workspace:Spherecast(proj.pos, radius, delta, projRayParams)
            else
                hitResult = Workspace:Raycast(proj.pos, delta, projRayParams)
            end

            if hitResult == nil then
                proj.pos = nextPos
                proj.vel = nextVel
                continue
            end

            local hitPos = hitResult.Position
            local hitNormal = hitResult.Normal
            local hitInst = hitResult.Instance
            local hitModel, hitPlayer = getCharacterFromPart(hitInst)
            local cb = hooks

            if hitPlayer ~= nil and cb ~= nil then
                local isEnemy = cb.AreEnemies(proj.owner, hitPlayer)
                local isHead = hitInst.Name == "Head"

                if proj.weaponId == "warpstone" then
                    activeProjectiles[id] = nil
                    local char = proj.owner.Character
                    if char ~= nil then
                        local root = char:FindFirstChild("HumanoidRootPart")
                        if root ~= nil and root:IsA("BasePart") then
                            root.CFrame = CFrame.new(hitPos + Vector3.new(0, 3, 0)) * root.CFrame.Rotation
                        end
                    end
                    if isEnemy then
                        cb.ApplyHitDamage(proj.owner, hitPlayer, proj.spec, if isHead then 2 else 1, isHead, hitPos, true, true)
                    end
                    Remotes.Get("ProjectileImpact"):FireAllClients(id, hitPos, hitNormal, "warpstone", 3)
                    continue
                end

                if proj.weaponId == "exogun" and isEnemy then
                    local travelDist = (hitPos - proj.spawnPos).Magnitude
                    local dmg = CombatMath.ComputeDropoffDamage(proj.spec, travelDist, isHead)
                    cb.ApplyHitDamage(proj.owner, hitPlayer, proj.spec, dmg, isHead, hitPos, true, true)
                    activeProjectiles[id] = nil
                    Remotes.Get("ProjectileImpact"):FireAllClients(id, hitPos, hitNormal, proj.weaponId, proj.behavior.splashRadiusStuds)
                    continue
                end

                if proj.behavior.splashRadiusStuds > 0 then
                    activeProjectiles[id] = nil
                    detonateExplosion(proj, hitPos, hitNormal)
                    continue
                end

                if isEnemy then
                    local dmg = if isHead then proj.spec.criticalDamage else proj.spec.damage
                    if proj.weaponId == "bow" then
                        dmg = CombatMath.ComputeBowChargeDamage(proj.chargeRatio, isHead)
                    elseif proj.weaponId == "spear" then
                        dmg = if isHead then BallisticsConfig.SPEAR_THROW_CRIT else BallisticsConfig.SPEAR_THROW_DAMAGE
                    end
                    cb.ApplyHitDamage(
                        proj.owner,
                        hitPlayer,
                        proj.spec,
                        dmg,
                        isHead,
                        hitPos,
                        proj.spec.bypassRiotShield,
                        proj.spec.bypassKatanaDeflect
                    )
                    activeProjectiles[id] = nil
                    Remotes.Get("ProjectileImpact"):FireAllClients(id, hitPos, hitNormal, proj.weaponId, 1)
                    continue
                end
            elseif hitModel ~= nil and cb ~= nil and hitInst:IsA("BasePart") then
                -- Non-player humanoid (Duel Bot or Shooting Range dummy)
                local isHead = hitInst.Name == "Head"
                local wid = proj.weaponId
                if proj.behavior.splashRadiusStuds > 0 then
                    if wid ~= "exogun" then
                        activeProjectiles[id] = nil
                        detonateExplosion(proj, hitPos, hitNormal)
                        continue
                    end
                end
                local dmg = if isHead then proj.spec.criticalDamage else proj.spec.damage
                if wid == "bow" then
                    dmg = CombatMath.ComputeBowChargeDamage(proj.chargeRatio, isHead)
                elseif wid == "spear" then
                    dmg = if isHead then BallisticsConfig.SPEAR_THROW_CRIT else BallisticsConfig.SPEAR_THROW_DAMAGE
                elseif wid == "exogun" then
                    local travelDist = (hitPos - proj.spawnPos).Magnitude
                    dmg = CombatMath.ComputeDropoffDamage(proj.spec, travelDist, isHead)
                end
                cb.DamageWorldProp(proj.owner, hitInst, dmg, hitPos, isHead, proj.spec)
                activeProjectiles[id] = nil
                Remotes.Get("ProjectileImpact"):FireAllClients(id, hitPos, hitNormal, wid, 1)
                continue
            elseif hitInst:IsA("BasePart") and cb ~= nil then
                cb.DamageWorldProp(proj.owner, hitInst, proj.spec.damage, hitPos, false, proj.spec)
            end

            -- World surface hit
            if proj.weaponId == "warpstone" then
                activeProjectiles[id] = nil
                local char = proj.owner.Character
                if char ~= nil then
                    local root = char:FindFirstChild("HumanoidRootPart")
                    if root ~= nil and root:IsA("BasePart") then
                        root.CFrame = CFrame.new(hitPos + hitNormal * 2.5 + Vector3.new(0, 2, 0)) * root.CFrame.Rotation
                    end
                end
                Remotes.Get("ProjectileImpact"):FireAllClients(id, hitPos, hitNormal, "warpstone", 3)
                continue
            end

            if proj.weaponId == "spear" then
                activeProjectiles[id] = nil
                if cb ~= nil then
                    cb.SpawnSpearPickup(proj.owner, hitPos, hitNormal)
                end
                Remotes.Get("ProjectileImpact"):FireAllClients(id, hitPos, hitNormal, "spear", 1)
                continue
            end

            if proj.behavior.sticky and hitInst:IsA("BasePart") then
                proj.isStickyPlaced = true
                proj.pos = hitPos
                proj.vel = Vector3.zero
                proj.stuckPart = hitInst
                proj.stuckLocalOffset = hitInst.CFrame:PointToObjectSpace(hitPos)
                if proj.weaponId == "flare_gun" then
                    detonateExplosion(proj, hitPos, hitNormal)
                end
                continue
            end

            if proj.bouncesLeft > 0 then
                proj.bouncesLeft -= 1
                proj.pos = hitPos + hitNormal * 0.15
                proj.vel = CombatMath.ReflectVelocity(proj.vel, hitNormal, proj.behavior.elasticity)
                continue
            end

            activeProjectiles[id] = nil
            if proj.behavior.splashRadiusStuds > 0 then
                detonateExplosion(proj, hitPos, hitNormal)
            else
                Remotes.Get("ProjectileImpact"):FireAllClients(id, hitPos, hitNormal, proj.weaponId, 1)
            end
        end
    end)
end

function ProjectileService.ClearAll(): ()
    table.clear(activeProjectiles)
    table.clear(activeSmokeClouds)
    table.clear(activeFirePools)
end

return table.freeze(ProjectileService)
