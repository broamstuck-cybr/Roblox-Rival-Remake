--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioFX = require(Shared:WaitForChild("AudioFX"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local ClientState = require(script.Parent:WaitForChild("ClientState"))
local KeybindController = require(script.Parent:WaitForChild("KeybindController"))

local PHYSICS = GameConfig.PHYSICS

local MovementController = {}

local localPlayer = Players.LocalPlayer
local initialized = false

local lastGroundedAt = 0
local jumpedSinceGround = false
local jumpBufferedUntil = 0
local airJumpsRemaining = 0

local isSliding = false
local isCrouching = false
local isWallSkidding = false
local isFastFalling = false
local slideStartAt = 0
local slideEndAt = 0
local slideCooldownUntil = 0
local slideDir = Vector3.zAxis
local slideInitialSpeed = PHYSICS.slideInitialSpeedStuds
local slideRollSign = -1

local dashUntil = 0
local dashVelocity = Vector3.zero
local revRushActive = false
local minigunSpinActive = false

local cameraDipOffset = 0
local cameraRollRad = 0
local baseHipHeight = 2.0

local worldRayParams = RaycastParams.new()
worldRayParams.FilterType = Enum.RaycastFilterType.Exclude

local prevVelocity = Vector3.zero
local externalBoostUntil = 0
local airHorizontalMomentum = Vector3.zero
local hasAirMomentum = false
local wasGrounded = true

local doubleJumpCallback: ((pos: Vector3) -> ())? = nil
local slideFxCallback: ((pos: Vector3, dir: Vector3) -> ())? = nil
local jumpLandCallback: ((impactSpeed: number) -> ())? = nil

local function getCharParts(): (Model?, Humanoid?, BasePart?)
    local char = localPlayer.Character
    if char == nil then
        return nil, nil, nil
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if hum == nil or root == nil or not root:IsA("BasePart") then
        return char, nil, nil
    end
    return char, hum, root
end

local function getWorldRayParams(char: Model): RaycastParams
    worldRayParams.FilterDescendantsInstances = { char }
    return worldRayParams
end

local function getSpeedMultipliers(): (number, boolean)
    local now = os.clock()
    if (ClientState.ActiveStatusEffects.Freeze or 0) > now or (ClientState.ActiveStatusEffects.Stun or 0) > now then
        return 0, true
    end
    local spec = ClientState.GetEquippedSpec()
    local weaponMod = 1 + spec.moveSpeedModifierPct / 100
    if revRushActive and spec.id == "chainsaw" then
        weaponMod += 0.85
    end
    if minigunSpinActive and spec.id == "minigun" then
        weaponMod *= 0.50
    end
    local hornMult = if (ClientState.ActiveStatusEffects.SpeedBoost or 0) > now then 1.25 else 1.0
    local slowMult = if (ClientState.ActiveStatusEffects.Slow or 0) > now then 0.50 else 1.0
    local adsMult = 1.0
    if ClientState.IsAds then
        adsMult = if ClientState.IsWeaponScopedStyle(spec) then 0.62 else 0.78
    end
    return math.max(0.25, weaponMod * hornMult * slowMult * adsMult), false
end

local function getJumpVelocityBase(): number
    return math.sqrt(2 * PHYSICS.gravityStudsPerSec2 * PHYSICS.jumpHeightStuds)
end

local function checkGroundSlope(char: Model, root: BasePart): (boolean, number, Vector3)
    local params = getWorldRayParams(char)
    local hit = Workspace:Raycast(root.Position, Vector3.new(0, -5.2, 0), params)
    if hit == nil then
        return false, 0, Vector3.yAxis
    end
    local slopeDeg = math.deg(math.acos(math.clamp(hit.Normal.Y, -1, 1)))
    return true, slopeDeg, hit.Normal
end

local function findWallSkidNormal(char: Model, root: BasePart, wishDir: Vector3): Vector3?
    local params = getWorldRayParams(char)
    local cam = Workspace.CurrentCamera
    local look = if cam ~= nil then Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z) else root.CFrame.LookVector
    if look.Magnitude < 1e-3 then
        look = Vector3.zAxis
    else
        look = look.Unit
    end
    local right = look:Cross(Vector3.yAxis).Unit
    local probes = { right, -right, look }
    if wishDir.Magnitude > 0.1 then
        table.insert(probes, wishDir.Unit)
    end
    for _, dir in probes do
        local hit = Workspace:Raycast(root.Position, dir * 2.8, params)
        if hit ~= nil and math.abs(hit.Normal.Y) < 0.35 then
            return Vector3.new(hit.Normal.X, 0, hit.Normal.Z).Unit
        end
    end
    return nil
end

local function startSlide(root: BasePart, hum: Humanoid, speedMult: number): ()
    local now = os.clock()
    if isSliding or now < slideCooldownUntil then
        return
    end
    local moveDir = hum.MoveDirection
    local horizMove = Vector3.new(moveDir.X, 0, moveDir.Z)
    local chosenDir: Vector3
    if horizMove.Magnitude > 0.1 then
        chosenDir = horizMove.Unit
    else
        local cam = Workspace.CurrentCamera
        local camFlat = if cam ~= nil
            then Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
            else Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
        chosenDir = if camFlat.Magnitude > 1e-3 then camFlat.Unit else Vector3.zAxis
    end

    local currentHorizSpeed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
    slideDir = chosenDir
    slideInitialSpeed = math.max(PHYSICS.slideInitialSpeedStuds * math.max(0.85, speedMult), currentHorizSpeed)
    slideStartAt = now
    slideEndAt = now + PHYSICS.slideDurationSec
    slideCooldownUntil = slideEndAt + PHYSICS.slideCooldownSec
    isSliding = true
    isCrouching = false
    slideRollSign = if math.random() < 0.5 then -1 else 1

    AudioFX.PlayLocal("Slide")
    if slideFxCallback ~= nil then
        slideFxCallback(root.Position - Vector3.new(0, 2.5, 0), slideDir)
    end
    Remotes.Get("MovementAction"):FireServer("Slide", true)
end

local function executeJump(char: Model, hum: Humanoid, root: BasePart, isAirJump: boolean): ()
    local baseJumpY = getJumpVelocityBase()
    local curVel = root.AssemblyLinearVelocity
    local horizVel = Vector3.new(curVel.X, 0, curVel.Z)
    local horizSpeed = horizVel.Magnitude
    local speedMult, immobilized = getSpeedMultipliers()
    if immobilized then
        return
    end

    if isAirJump then
        local wish = Vector3.new(hum.MoveDirection.X, 0, hum.MoveDirection.Z)
        local targetHoriz = horizVel
        if wish.Magnitude > 0.1 then
            local targetSpeed = math.max(horizSpeed, PHYSICS.sprintSpeedStuds * speedMult)
            targetHoriz = wish.Unit * targetSpeed
        end
        root.AssemblyLinearVelocity = Vector3.new(targetHoriz.X, baseJumpY * 0.96, targetHoriz.Z)
        airHorizontalMomentum = targetHoriz
        hasAirMomentum = true
        AudioFX.PlayLocal("DoubleJump")
        if doubleJumpCallback ~= nil then
            doubleJumpCallback(root.Position - Vector3.new(0, 2.6, 0))
        end
        Remotes.Get("MovementAction"):FireServer("DoubleJump", true)
        return
    end

    local launchY = baseJumpY
    local newHoriz = horizVel

    -- Slide-Jump boost
    local wasSliding = isSliding
    if isSliding then
        isSliding = false
        local boostedSpeed = math.min(math.max(horizSpeed, 26) * PHYSICS.slideJumpHorizontalBoost, 48 * math.max(1, speedMult))
        local jumpDir = if horizSpeed > 2 then horizVel.Unit else slideDir
        newHoriz = jumpDir * boostedSpeed
        Remotes.Get("MovementAction"):FireServer("SlideJump", true)
    end

    -- Ramp Super-Jump check
    local hasGround, slopeDeg, groundNormal = checkGroundSlope(char, root)
    if hasGround and slopeDeg >= PHYSICS.rampSuperJumpMinSlopeDeg and newHoriz.Magnitude >= 12 then
        local flatNormal = Vector3.new(groundNormal.X, 0, groundNormal.Z)
        local climbingRamp = flatNormal.Magnitude > 0.05 and newHoriz.Unit:Dot(flatNormal.Unit) < 0.25
        if climbingRamp or wasSliding then
            launchY *= PHYSICS.rampSuperJumpVerticalMult
            newHoriz *= 1.12
            Remotes.Get("MovementAction"):FireServer("RampSuperJump", true)
        end
    end

    root.AssemblyLinearVelocity = Vector3.new(newHoriz.X, launchY, newHoriz.Z)
    airHorizontalMomentum = newHoriz
    hasAirMomentum = newHoriz.Magnitude > 14
    jumpedSinceGround = true
    AudioFX.PlayLocal("Jump")
end

function MovementController.OnDoubleJump(cb: (pos: Vector3) -> ()): ()
    doubleJumpCallback = cb
end

function MovementController.OnSlideFx(cb: (pos: Vector3, dir: Vector3) -> ()): ()
    slideFxCallback = cb
end

function MovementController.OnJumpLand(cb: (impactSpeed: number) -> ()): ()
    jumpLandCallback = cb
end

function MovementController.SetRevRush(active: boolean): ()
    revRushActive = active
end

function MovementController.SetMinigunSpin(active: boolean): ()
    minigunSpinActive = active
end

function MovementController.TriggerDash(dir: Vector3, speed: number, durationSec: number): ()
    local unitDir = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.zAxis
    dashVelocity = unitDir * speed
    dashUntil = os.clock() + durationSec
    externalBoostUntil = dashUntil + 0.15
end

function MovementController.ApplyImpulse(impulse: Vector3): ()
    local _, _, root = getCharParts()
    if root == nil then
        return
    end
    root.AssemblyLinearVelocity += impulse
    externalBoostUntil = os.clock() + 0.28
    local horiz = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
    airHorizontalMomentum = horiz
    hasAirMomentum = true
end

function MovementController.RefreshDoubleJumps(): ()
    airJumpsRemaining = ClientState.GetTotalPassiveDoubleJumps()
end

function MovementController.GetCameraDipOffset(): number
    return cameraDipOffset
end

function MovementController.GetCameraRollRad(): number
    return cameraRollRad
end

function MovementController.IsSliding(): boolean
    return isSliding
end

function MovementController.IsCrouching(): boolean
    return isCrouching
end

function MovementController.IsWallSkidding(): boolean
    return isWallSkidding
end

function MovementController.IsAirborne(): boolean
    return not wasGrounded
end

function MovementController.GetHorizontalSpeed(): number
    local _, _, root = getCharParts()
    if root == nil then
        return 0
    end
    local vel = root.AssemblyLinearVelocity
    return Vector3.new(vel.X, 0, vel.Z).Magnitude
end

function MovementController.Init(): ()
    if initialized then
        return
    end
    initialized = true

    local function resetForCharacter(char: Model): ()
        isSliding = false
        isCrouching = false
        isWallSkidding = false
        isFastFalling = false
        jumpedSinceGround = false
        hasAirMomentum = false
        airJumpsRemaining = ClientState.GetTotalPassiveDoubleJumps()
        prevVelocity = Vector3.zero
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum ~= nil then
            baseHipHeight = hum.HipHeight
        end
    end

    if localPlayer.Character ~= nil then
        resetForCharacter(localPlayer.Character)
    end
    localPlayer.CharacterAdded:Connect(resetForCharacter)

    ClientState.Subscribe("Loadout", function()
        if wasGrounded then
            airJumpsRemaining = ClientState.GetTotalPassiveDoubleJumps()
        end
    end)

    KeybindController.OnAction("Crouch", function(pressed: boolean)
        if pressed and ClientState.IsMenuOpen then
            return
        end
        local _, hum, root = getCharParts()
        if hum == nil or root == nil then
            return
        end
        local now = os.clock()
        local grounded = hum.FloorMaterial ~= Enum.Material.Air or (now - lastGroundedAt) <= 0.05
        if pressed then
            if grounded then
                local speedMult, immobilized = getSpeedMultipliers()
                if immobilized then
                    return
                end
                local horizSpeed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
                local settings = ClientState.Profile.settings
                local sprinting = settings.autoSprint or KeybindController.IsActionDown("Sprint")
                if not isSliding and now >= slideCooldownUntil and (horizSpeed >= 13.0 or (settings.easySlide and sprinting and hum.MoveDirection.Magnitude > 0.1)) then
                    startSlide(root, hum, speedMult)
                else
                    isCrouching = true
                    Remotes.Get("MovementAction"):FireServer("Crouch", true)
                end
            else
                isFastFalling = true
            end
        else
            if isCrouching then
                Remotes.Get("MovementAction"):FireServer("Crouch", false)
            end
            isCrouching = false
            isFastFalling = false
            isWallSkidding = false
            if isSliding and not ClientState.Profile.settings.easySlide then
                isSliding = false
                Remotes.Get("MovementAction"):FireServer("Slide", false)
            end
        end
    end)

    UserInputService.JumpRequest:Connect(function()
        if ClientState.IsMenuOpen then
            return
        end
        jumpBufferedUntil = os.clock() + PHYSICS.jumpBufferSec
    end)

    RunService.Heartbeat:Connect(function(rawDt: number)
        local dt = math.min(rawDt, 0.05)
        local char, hum, root = getCharParts()
        if char == nil or hum == nil or root == nil then
            return
        end

        local now = os.clock()
        local settings = ClientState.Profile.settings
        local vel = root.AssemblyLinearVelocity

        -- Detect external server blast impulses (RPG/Grenade/Satchel/Subspace/Grappler)
        if (vel - prevVelocity).Magnitude > 22 and now > externalBoostUntil then
            externalBoostUntil = now + 0.25
            local horiz = Vector3.new(vel.X, 0, vel.Z)
            if horiz.Magnitude > 10 then
                airHorizontalMomentum = horiz
                hasAirMomentum = true
            end
        end

        local grounded = hum.FloorMaterial ~= Enum.Material.Air
        if grounded then
            if not wasGrounded and (prevVelocity.Y < -10 or isFastFalling) then
                if jumpLandCallback ~= nil and prevVelocity.Y < -18 then
                    jumpLandCallback(math.abs(prevVelocity.Y))
                end
                -- Fast Slide landing chain when holding Crouch (instant slide out of Mid-Air Fast-Fall)
                if KeybindController.IsActionDown("Crouch") and now >= slideCooldownUntil then
                    local speedMult, immobilized = getSpeedMultipliers()
                    if not immobilized and (hum.MoveDirection.Magnitude > 0.08 or isFastFalling) then
                        startSlide(root, hum, speedMult)
                    end
                end
            end
            lastGroundedAt = now
            jumpedSinceGround = false
            isFastFalling = false
            isWallSkidding = false
            hasAirMomentum = false
            airJumpsRemaining = ClientState.GetTotalPassiveDoubleJumps()
        end
        wasGrounded = grounded

        local speedMult, immobilized = getSpeedMultipliers()
        if immobilized then
            hum.WalkSpeed = 0
            hum.JumpHeight = 0
            isSliding = false
            isCrouching = false
            isWallSkidding = false
            ClientState.IsCrouching = false
            ClientState.IsSliding = false
            prevVelocity = vel
            return
        end

        hum.JumpHeight = PHYSICS.jumpHeightStuds

        -- Handle buffered jump (Ground / Coyote / Slide-Jump / Passive Double-Jump)
        if now <= jumpBufferedUntil then
            local coyoteEligible = not jumpedSinceGround and (now - lastGroundedAt) <= PHYSICS.coyoteTimeSec
            if grounded or coyoteEligible then
                jumpBufferedUntil = 0
                executeJump(char, hum, root, false)
                vel = root.AssemblyLinearVelocity
            elseif airJumpsRemaining > 0 then
                jumpBufferedUntil = 0
                airJumpsRemaining -= 1
                executeJump(char, hum, root, true)
                vel = root.AssemblyLinearVelocity
            end
        end

        -- Dash override (Scythe OmniDash / BattleAxe Lunge)
        if now < dashUntil then
            root.AssemblyLinearVelocity = dashVelocity
            prevVelocity = dashVelocity
            return
        end

        local crouchHeld = KeybindController.IsActionDown("Crouch")
        local targetDip = 0
        local targetRoll = 0

        if isSliding then
            if now >= slideEndAt then
                isSliding = false
                Remotes.Get("MovementAction"):FireServer("Slide", false)
                if crouchHeld then
                    isCrouching = true
                    Remotes.Get("MovementAction"):FireServer("Crouch", true)
                end
            else
                local progress = math.clamp((now - slideStartAt) / PHYSICS.slideDurationSec, 0, 1)
                local targetSlideSpeed = slideInitialSpeed + (20.0 * math.max(0.85, speedMult) - slideInitialSpeed) * progress
                local steer = Vector3.new(hum.MoveDirection.X, 0, hum.MoveDirection.Z)
                local dir = slideDir
                if steer.Magnitude > 0.1 then
                    dir = (slideDir * 0.78 + steer.Unit * 0.22).Unit
                    slideDir = dir
                end
                local slideHoriz = dir * targetSlideSpeed
                root.AssemblyLinearVelocity = Vector3.new(slideHoriz.X, vel.Y, slideHoriz.Z)
                targetDip = -1.55
                targetRoll = math.rad(5.5 * slideRollSign)
            end
        end

        if not isSliding then
            if grounded and crouchHeld then
                isCrouching = true
                hum.WalkSpeed = PHYSICS.walkSpeedStuds * PHYSICS.crouchSpeedMult * speedMult
                targetDip = -1.45
            else
                isCrouching = false
                local sprinting = settings.autoSprint or KeybindController.IsActionDown("Sprint")
                local baseMove = if sprinting then PHYSICS.sprintSpeedStuds else PHYSICS.walkSpeedStuds
                hum.WalkSpeed = math.max(4, baseMove * speedMult)
            end
        else
            hum.WalkSpeed = math.max(4, PHYSICS.sprintSpeedStuds * speedMult)
        end

        -- Airborne techs: Wall Skid, Mid-Air Fast Fall, Momentum-Preserving Air-Strafe
        if not grounded and not isSliding then
            local curVel = root.AssemblyLinearVelocity
            local horiz = Vector3.new(curVel.X, 0, curVel.Z)
            local horizSpeed = horiz.Magnitude
            local wish = Vector3.new(hum.MoveDirection.X, 0, hum.MoveDirection.Z)

            -- Air-strafe preservation (protects Slide-Jump / Blast-Jump / Ramp momentum)
            if now > externalBoostUntil and hasAirMomentum then
                local preservedSpeed = math.max(airHorizontalMomentum.Magnitude, horizSpeed)
                if wish.Magnitude > 0.1 then
                    local steered = (if horizSpeed > 1 then horiz.Unit else wish.Unit):Lerp(wish.Unit, math.clamp(dt * 4.5, 0, 1)).Unit
                    horiz = steered * preservedSpeed
                    airHorizontalMomentum = horiz
                else
                    horiz = if horizSpeed > 1 then horiz.Unit * preservedSpeed else airHorizontalMomentum
                end
            elseif wish.Magnitude > 0.1 and horizSpeed > PHYSICS.sprintSpeedStuds * speedMult then
                local steered = horiz.Unit:Lerp(wish.Unit, math.clamp(dt * 3.8, 0, 1)).Unit
                horiz = steered * horizSpeed
            end

            -- Wall Skid / Glide check
            local wallNormal = if crouchHeld and horizSpeed >= PHYSICS.wallSkidMinSpeedStuds
                then findWallSkidNormal(char, root, wish)
                else nil

            if wallNormal ~= nil then
                isWallSkidding = true
                isFastFalling = false
                local tangent = horiz - horiz:Dot(wallNormal) * wallNormal
                local skidY = math.max(curVel.Y + PHYSICS.gravityStudsPerSec2 * (1 - PHYSICS.wallSkidGravityMultiplier) * dt, -10.0)
                root.AssemblyLinearVelocity = Vector3.new(tangent.X, skidY, tangent.Z)
                targetDip = -0.85
                local rightSign = if root.CFrame.RightVector:Dot(wallNormal) > 0 then -1 else 1
                targetRoll = math.rad(7.0 * rightSign)
            else
                isWallSkidding = false
                local nextY = curVel.Y
                if crouchHeld or isFastFalling then
                    isFastFalling = true
                    if nextY > -18 then
                        nextY = -18
                    end
                    nextY = math.max(nextY - 140 * dt, math.min(-72, PHYSICS.fastFallDownwardVelocityStuds))
                end
                if now > externalBoostUntil then
                    root.AssemblyLinearVelocity = Vector3.new(horiz.X, nextY, horiz.Z)
                end
            end
        end

        ClientState.IsCrouching = isCrouching
        ClientState.IsSliding = isSliding

        local targetHip = if isSliding
            then math.max(0.2, baseHipHeight - 1.25)
            elseif isCrouching then math.max(0.4, baseHipHeight - 0.85)
            else baseHipHeight
        hum.HipHeight += (targetHip - hum.HipHeight) * math.clamp(dt * 18, 0, 1)

        local lerpAlpha = math.clamp(dt * 16, 0, 1)
        cameraDipOffset += (targetDip - cameraDipOffset) * lerpAlpha
        cameraRollRad += (targetRoll - cameraRollRad) * lerpAlpha
        prevVelocity = root.AssemblyLinearVelocity
    end)
end

return table.freeze(MovementController)
