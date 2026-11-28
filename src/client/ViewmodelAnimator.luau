--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Spring = require(Shared:WaitForChild("Spring"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local ClientState = require(script.Parent:WaitForChild("ClientState"))

export type AnimFrame = {
    rootOffset: CFrame,
    leftGripDelta: CFrame?,
    rightGripDelta: CFrame?,
    subPartOffsets: { [string]: CFrame },
    adsAlpha: number,
    hideViewmodel: boolean,
}

local ViewmodelAnimator = {}

local fireSpring = Spring.new(4, 140, 12, 6)
local swaySpring = Spring.new(5, 80, 10, 5)
local landSpring = Spring.new(5, 110, 10, 5)
local charmSpring = Spring.new(4, 65, 5, 4)

local elapsed = 0
local adsAlpha = 0
local equipStartAt = 0
local equipDuration = 0.45
local fireKickAt = 0
local fireKickDuration = 0.14
local meleeComboCount = 0
local meleeStartAt = 0
local meleeDuration = 0.28
local throwStartAt = 0
local throwDuration = 0.25
local inspectStartAt = 0
local inspectDuration = 2.20
local barrelSpinAngle = 0
local barrelSpinVel = 0
local cylinderIndex = 0
local lastWeaponId = ""
local prevLookVec = Vector3.zAxis

function ViewmodelAnimator.OnEquip(weaponId: string, durationSec: number): ()
    lastWeaponId = weaponId
    equipStartAt = os.clock()
    equipDuration = math.max(0.15, durationSec)
    adsAlpha = 0
    fireSpring:Reset()
    inspectStartAt = 0
end

function ViewmodelAnimator.OnFire(weaponId: string): ()
    fireKickAt = os.clock()
    local spec = WeaponConfig.Get(weaponId)
    local kick = if spec ~= nil then math.clamp(spec.recoilKickDeg * 0.08, 0.06, 0.35) else 0.12
    fireKickDuration = if spec ~= nil then math.clamp(spec.fireIntervalSec, 0.08, 0.35) else 0.14

    local isMelee = spec ~= nil and spec.slot == "Melee"
    if isMelee then
        meleeComboCount += 1
        meleeStartAt = os.clock()
        meleeDuration = math.clamp(if spec ~= nil then spec.fireIntervalSec else 0.35, 0.22, 0.48)
        local dirSign = if meleeComboCount % 2 == 0 then -1 else 1
        fireSpring:Shove(Vector3.new(0.25 * dirSign, -0.15, -0.45))
    elseif spec ~= nil and spec.slot == "Utility" then
        throwStartAt = os.clock()
        throwDuration = 0.26
        fireSpring:Shove(Vector3.new(0.15, 0.10, -0.30))
    else
        fireSpring:Shove(Vector3.new((math.random() - 0.5) * 0.04, kick * 0.22, kick * 0.45))
        if weaponId == "revolver" then
            cylinderIndex = (cylinderIndex + 1) % 6
        end
    end
    charmSpring:Shove(Vector3.new((math.random() - 0.5) * 0.8, 0.3, 1.1))
end

function ViewmodelAnimator.OnLandImpact(impactSpeed: number): ()
    local mag = math.clamp(impactSpeed / 55, 0.1, 1.0)
    landSpring:Shove(Vector3.new(0, -0.22 * mag, 0))
    charmSpring:Shove(Vector3.new(0, -1.4 * mag, 0))
end

function ViewmodelAnimator.TriggerInspect(): ()
    inspectStartAt = os.clock()
    ClientState.IsInspecting = true
    ClientState.InspectEndTime = inspectStartAt + inspectDuration
end

function ViewmodelAnimator.CancelInspect(): ()
    inspectStartAt = 0
    ClientState.IsInspecting = false
    ClientState.InspectEndTime = 0
end

function ViewmodelAnimator.GetAdsAlpha(): number
    return adsAlpha
end

function ViewmodelAnimator.Step(
    dt: number,
    camCFrame: CFrame,
    spec: WeaponConfig.WeaponSpec,
    ammoState: ClientState.SlotAmmoState,
    horizSpeed: number,
    isGrounded: boolean,
    isSliding: boolean,
    isAds: boolean,
    chargeRatio: number,
    isSpinningMinigun: boolean,
    settings: GameConfig.PlayerSettings
): AnimFrame
    local clampedDt = math.min(dt, 0.05)
    elapsed += clampedDt
    local now = os.clock()

    if spec.id ~= lastWeaponId then
        ViewmodelAnimator.OnEquip(spec.id, spec.equipCooldownSec)
    end

    -- Camera look delta -> subtle viewmodel + charm sway
    local curLook = camCFrame.LookVector
    local rightDelta = prevLookVec:Cross(curLook)
    local yawRate = camCFrame.UpVector:Dot(rightDelta) / math.max(clampedDt, 0.004)
    local pitchRate = camCFrame.RightVector:Dot(rightDelta) / math.max(clampedDt, 0.004)
    prevLookVec = curLook

    swaySpring.Target = Vector3.new(
        math.clamp(yawRate * 0.0045, -0.09, 0.09),
        math.clamp(-pitchRate * 0.0045, -0.09, 0.09),
        0
    )
    local swayPos = swaySpring:Update(clampedDt)
    local fireOffset = fireSpring:Update(clampedDt)
    local landOffset = landSpring:Update(clampedDt)

    charmSpring.Target = Vector3.new(
        math.clamp(-yawRate * 0.015, -0.35, 0.35),
        math.clamp(pitchRate * 0.012, -0.25, 0.25),
        0
    )
    local charmVec = charmSpring:Update(clampedDt)

    -- 7) AdsBlend (Crosshair-Zoom ADS vs Scoped Sniper hide)
    local adsTarget = if isAds then 1 else 0
    local adsRate = if settings.aimingAnimation then 16 else 60
    adsAlpha += (adsTarget - adsAlpha) * math.clamp(clampedDt * adsRate, 0, 1)
    if adsAlpha > 0.05 and ClientState.IsInspecting then
        ViewmodelAnimator.CancelInspect()
    end

    local hideViewmodel = ClientState.IsCircularSniperScope(spec) and adsAlpha >= 0.65

    -- Base hip pose vs Crosshair-Zoom ADS pose (keeps center crosshair unobstructed!)
    local hipPos = Vector3.new(0.62, -0.58, -1.34)
    local adsPos = Vector3.new(0.42, -0.52, -1.26)
    local basePos = hipPos:Lerp(adsPos, adsAlpha)

    -- 1) IdleBreath + 2) RunBob / SprintTilt
    local bobDamp = 1 - adsAlpha * 0.78
    local idleX = math.cos(elapsed * 1.6) * 0.008 * bobDamp
    local idleY = math.sin(elapsed * 2.4) * 0.010 * bobDamp

    local moveFactor = if isGrounded and not isSliding then math.clamp(horizSpeed / 22, 0, 1.3) else 0
    local runBobX = math.cos(elapsed * 9.5) * 0.032 * moveFactor * bobDamp
    local runBobY = math.abs(math.sin(elapsed * 9.5)) * -0.038 * moveFactor * bobDamp
    local sprintTiltRad = if horizSpeed > 18 and not isAds and not isSliding
        then math.rad(-4.5) * moveFactor
        else 0

    -- 3) SlideCant (-26 deg tactical roll)
    local slideRollRad = if isSliding then math.rad(-26) else 0
    local slideDrop = if isSliding then Vector3.new(-0.08, -0.10, 0.04) else Vector3.zero

    -- 4) EquipDraw
    local equipCf = CFrame.identity
    local equipElapsed = now - equipStartAt
    if equipElapsed < equipDuration then
        local t = 1 - math.clamp(equipElapsed / equipDuration, 0, 1)
        local eased = t * t
        if spec.slot == "Melee" then
            equipCf = CFrame.new(0, -0.45 * eased, 0.25 * eased) * CFrame.Angles(math.rad(-24 * eased), math.rad(35 * eased), math.rad(-18 * eased))
        elseif spec.slot == "Secondary" then
            equipCf = CFrame.new(0.15 * eased, -0.35 * eased, 0.15 * eased) * CFrame.Angles(math.rad(-32 * eased), 0, 0)
        else
            equipCf = CFrame.new(-0.18 * eased, -0.38 * eased, 0.22 * eased) * CFrame.Angles(math.rad(-18 * eased), math.rad(16 * eased), 0)
        end
    end

    -- 6) MultiStageReload
    local reloadCf = CFrame.identity
    local leftGripDelta: CFrame? = nil
    local rightGripDelta: CFrame? = nil
    local subPartOffsets: { [string]: CFrame } = {}

    if ammoState.isReloading and ammoState.reloadEndTime > now then
        local totalDur = math.max(0.25, if ammoState.mag <= 0 then spec.emptyReloadTimeSec else spec.reloadTimeSec)
        local p = math.clamp(1 - (ammoState.reloadEndTime - now) / totalDur, 0, 1)
        if spec.id == "shotgun" then
            local cycle = (p * 3) % 1
            local pulse = math.sin(cycle * math.pi)
            reloadCf = CFrame.new(-0.06, -0.08 * pulse, 0.04) * CFrame.Angles(math.rad(14), math.rad(18), math.rad(-14))
            subPartOffsets.AnimPump = CFrame.new(0, 0, 0.18 * pulse)
            leftGripDelta = CFrame.new(0, -0.12 * pulse, 0.18 * pulse)
        else
            local tilt = math.sin(p * math.pi)
            reloadCf = CFrame.new(-0.08 * tilt, -0.12 * tilt, 0.05 * tilt)
                * CFrame.Angles(math.rad(18 * tilt), math.rad(22 * tilt), math.rad(-18 * tilt))
            if p < 0.65 then
                local magDrop = math.sin((p / 0.65) * math.pi)
                subPartOffsets.AnimMag = CFrame.new(0, -0.52 * magDrop, 0.05 * magDrop)
                leftGripDelta = CFrame.new(0, -0.45 * magDrop, 0.05 * magDrop)
            else
                local boltPhase = (p - 0.65) / 0.35
                local boltPull = math.sin(boltPhase * math.pi)
                subPartOffsets.AnimBolt = CFrame.new(0, 0, 0.22 * boltPull)
                leftGripDelta = CFrame.new(-0.04, 0.08 * boltPull, 0.18 * boltPull)
            end
        end
    end

    -- 5) FireKick + mechanical sub-parts
    local fireDeltaTime = now - fireKickAt
    if fireDeltaTime < fireKickDuration then
        local fAlpha = math.sin((fireDeltaTime / fireKickDuration) * math.pi)
        subPartOffsets.AnimBolt = CFrame.new(0, 0, 0.16 * fAlpha)
        if spec.id == "shotgun" or spec.id == "shorty" then
            subPartOffsets.AnimPump = CFrame.new(0, 0, 0.22 * fAlpha)
        end
    end
    if spec.id == "revolver" then
        subPartOffsets.AnimCylinder = CFrame.Angles(0, 0, math.rad(cylinderIndex * 60))
    end
    if spec.id == "minigun" then
        local targetSpin = if isSpinningMinigun then 22 else 0
        barrelSpinVel += (targetSpin - barrelSpinVel) * math.clamp(clampedDt * 6, 0, 1)
        barrelSpinAngle = (barrelSpinAngle + barrelSpinVel * clampedDt) % (math.pi * 2)
        subPartOffsets.AnimBarrel = CFrame.Angles(0, 0, barrelSpinAngle)
    end

    -- 8) MeleeCombo
    local meleeCf = CFrame.identity
    if now - meleeStartAt < meleeDuration then
        local mp = math.clamp((now - meleeStartAt) / meleeDuration, 0, 1)
        local arc = math.sin(mp * math.pi)
        local sign = if meleeComboCount % 2 == 0 then -1 else 1
        meleeCf = CFrame.new(-0.26 * sign * arc, -0.06 * arc, -0.35 * arc)
            * CFrame.Angles(math.rad(-42 * arc), math.rad(48 * sign * arc), math.rad(30 * sign * arc))
        subPartOffsets.AnimBlade = CFrame.Angles(math.rad(-14 * arc), 0, 0)
    end

    -- 9) BowCharge
    local bowCf = CFrame.identity
    if spec.id == "bow" and chargeRatio > 0.01 then
        local pull = math.clamp(chargeRatio, 0, 1)
        subPartOffsets.AnimString = CFrame.new(0, 0, 0.34 * pull)
        rightGripDelta = CFrame.new(0, 0, 0.30 * pull)
        bowCf = CFrame.new(-0.08 * pull, 0.04 * pull, 0.05 * pull) * CFrame.Angles(0, 0, math.rad(-14 * pull))
    end

    -- 10) ThrowWindup
    local throwCf = CFrame.identity
    if now - throwStartAt < throwDuration then
        local tp = math.clamp((now - throwStartAt) / throwDuration, 0, 1)
        local swing = math.sin(tp * math.pi)
        throwCf = CFrame.new(0.1 * swing, 0.14 * swing, -0.45 * swing) * CFrame.Angles(math.rad(-38 * swing), 0, 0)
    end

    -- 11) InspectWeapon
    local inspectCf = CFrame.identity
    if ClientState.IsInspecting then
        if now >= ClientState.InspectEndTime then
            ViewmodelAnimator.CancelInspect()
        else
            local ip = math.clamp((now - inspectStartAt) / inspectDuration, 0, 1)
            local env = math.sin(ip * math.pi)
            local yaw = math.sin(ip * math.pi * 2) * math.rad(42)
            inspectCf = CFrame.new(-0.22 * env, 0.08 * env, 0.16 * env)
                * CFrame.Angles(math.rad(16 * env), yaw, math.rad(-22 * env))
        end
    end

    -- 12) JumpLandImpact + Sway + FireKick
    subPartOffsets.AnimCharm = CFrame.Angles(charmVec.Y, 0, -charmVec.X)

    local finalPos = basePos
        + Vector3.new(idleX + runBobX + swayPos.X + fireOffset.X, idleY + runBobY + swayPos.Y + landOffset.Y + fireOffset.Y, fireOffset.Z)
        + slideDrop

    local finalRot = CFrame.Angles(
        math.clamp(fireOffset.Z * 0.45 + swayPos.Y * 0.7, -0.35, 0.35),
        math.clamp(swayPos.X * 0.7 + sprintTiltRad, -0.35, 0.35),
        slideRollRad
    )

    local rootOffset = CFrame.new(finalPos) * finalRot * equipCf * reloadCf * meleeCf * bowCf * throwCf * inspectCf

    return {
        rootOffset = rootOffset,
        leftGripDelta = leftGripDelta,
        rightGripDelta = rightGripDelta,
        subPartOffsets = subPartOffsets,
        adsAlpha = adsAlpha,
        hideViewmodel = hideViewmodel,
    }
end

return table.freeze(ViewmodelAnimator)
