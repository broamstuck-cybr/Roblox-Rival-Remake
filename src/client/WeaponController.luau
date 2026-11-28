--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioFX = require(Shared:WaitForChild("AudioFX"))
local BallisticsConfig = require(Shared:WaitForChild("BallisticsConfig"))
local CombatMath = require(Shared:WaitForChild("CombatMath"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ParabolaMath = require(Shared:WaitForChild("ParabolaMath"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local ClientState = require(script.Parent:WaitForChild("ClientState"))
local KeybindController = require(script.Parent:WaitForChild("KeybindController"))
local MovementController = require(script.Parent:WaitForChild("MovementController"))
local ViewmodelAnimator = require(script.Parent:WaitForChild("ViewmodelAnimator"))
local ViewmodelController = require(script.Parent:WaitForChild("ViewmodelController"))

local WeaponController = {}

local localPlayer = Players.LocalPlayer
local initialized = false

local isM1Down = false
local isM2Down = false
local equipReadyAt = 0
local fireQueuedUntil = 0
local fanHammerActive = false
local nextFanShotAt = 0
local bowChargeStartAt = 0
local isChargingBow = false
local minigunHoldStartAt = 0
local quickMeleeDownAt = 0
local isQuickMeleeHeld = false
local warpstoneInFlightUntil = 0
local satchelActiveCount = 0
local burstToken = 0

local bloomDeg = 0
local lastAutoShootAt = 0

local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude

local previewAnchor: Part? = nil
local previewBeam: Beam? = nil

local COOLDOWN_NO_MAG_LOCK: { [string]: boolean } = {
    warpstone = true,
    freeze_ray = true,
    grappler = true,
    medkit = true,
    war_horn = true,
    holodome = true,
    rng_dice = true,
    elixir = true,
}

local ADS_CAPABLE_ABILITIES: { [string]: boolean } = {
    ADS = true,
    Scope = true,
    ScopeAndDash = true,
    ADS_RocketJump = true,
    SpinupAndADS = true,
}

local function isAdsWeapon(spec: WeaponConfig.WeaponSpec): boolean
    return ADS_CAPABLE_ABILITIES[spec.ability] == true
end

local function canFireInCurrentPhase(): boolean
    if ClientState.IsMenuOpen or ClientState.Spectate.active then
        return false
    end
    if ClientState.Match.active and ClientState.Match.phase ~= "Combat" then
        return false
    end
    return true
end

local function buildClientIgnoreList(char: Model): { Instance }
    local ignore: { Instance } = { char }
    if previewAnchor ~= nil then
        table.insert(ignore, previewAnchor)
    end
    local vmF = Workspace:FindFirstChild("ClientViewmodels")
    if vmF ~= nil then
        table.insert(ignore, vmF)
    end
    local vfxF = Workspace:FindFirstChild("ClientVFX")
    if vfxF ~= nil then
        table.insert(ignore, vfxF)
    end
    return ignore
end

local function getAimRay(): (Vector3, Vector3)
    local cam = Workspace.CurrentCamera
    if cam == nil then
        return Vector3.zero, Vector3.zAxis
    end
    local camPos = cam.CFrame.Position
    local camDir = cam.CFrame.LookVector

    -- First-Person: fire straight from exact Camera.CFrame center crosshair (1:1 RIVALS parity)
    if not ClientState.IsThirdPerson then
        return camPos, camDir
    end

    -- Third-Person: converge camera crosshair ray onto target point from character eye origin
    local char = localPlayer.Character
    if char == nil then
        return camPos, camDir
    end
    local root = char:FindFirstChild("HumanoidRootPart")
    local eyeOrigin = if root ~= nil and root:IsA("BasePart")
        then root.Position + Vector3.new(0, 1.5, 0)
        else camPos
    aimParams.FilterDescendantsInstances = buildClientIgnoreList(char)
    local hit = Workspace:Raycast(camPos, camDir * 500, aimParams)
    local aimPoint = if hit ~= nil then hit.Position else (camPos + camDir * 500)
    local delta = aimPoint - eyeOrigin
    local dir = if delta.Magnitude > 0.25 then delta.Unit else camDir
    return eyeOrigin, dir
end

local function ensureThrowPreview(): Beam
    if previewBeam ~= nil and previewAnchor ~= nil and previewAnchor.Parent ~= nil then
        return previewBeam
    end
    local anchor = Instance.new("Part")
    anchor.Name = "ClientThrowArcPreview"
    anchor.Anchored = true
    anchor.CanCollide = false
    anchor.CanQuery = false
    anchor.CanTouch = false
    anchor.Transparency = 1
    anchor.Size = Vector3.new(0.1, 0.1, 0.1)
    anchor.Parent = Workspace
    previewAnchor = anchor

    local att0 = Instance.new("Attachment")
    att0.Name = "ArcStart"
    att0.Parent = anchor

    local att1 = Instance.new("Attachment")
    att1.Name = "ArcEnd"
    att1.Parent = anchor

    local beam = Instance.new("Beam")
    beam.Name = "ThrowArcBeam"
    beam.Attachment0 = att0
    beam.Attachment1 = att1
    beam.Width0 = 0.14
    beam.Width1 = 0.08
    beam.FaceCamera = true
    beam.Segments = 16
    beam.LightEmission = 0.8
    beam.Color = ColorSequence.new(Color3.fromRGB(0, 210, 255))
    beam.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.2),
        NumberSequenceKeypoint.new(1, 0.85),
    })
    beam.Enabled = false
    beam.Parent = anchor
    previewBeam = beam
    return beam
end

local function updateThrowArcPreview(spec: WeaponConfig.WeaponSpec): ()
    local beam = ensureThrowPreview()
    local isThrowOrArc = spec.fireMode == "Throwable"
        or spec.id == "grenade_launcher"
        or (spec.id == "bow" and isChargingBow)
    if not isThrowOrArc or ClientState.IsMenuOpen or ClientState.IsThirdPerson or ClientState.Spectate.active then
        beam.Enabled = false
        return
    end
    local projSpec = BallisticsConfig.GetProjectileSpec(spec.id)
    local char = localPlayer.Character
    if projSpec == nil or projSpec.gravityStuds <= 0 or char == nil then
        beam.Enabled = false
        return
    end
    local origin, dir = getAimRay()
    local launchPos = ViewmodelController.GetMuzzleWorldPosition() or (origin + dir * 1.5)
    local launchVel = dir * projSpec.speedStuds
    local para = ParabolaMath.FromLaunch(launchPos, launchVel, -projSpec.gravityStuds, 14)

    aimParams.FilterDescendantsInstances = if previewAnchor ~= nil then { char, previewAnchor } else { char }
    local hit, tHit = ParabolaMath.RaycastDomain(para, 0, math.max(12, para.X1), aimParams)
    if hit ~= nil then
        para.X1 = para.X0 + (para.X1 - para.X0) * tHit
    end
    ParabolaMath.RenderToBeam(para, beam)
    beam.Color = ColorSequence.new(Color3.fromRGB(spec.accentColor.r, spec.accentColor.g, spec.accentColor.b))
    beam.Enabled = true
end

local function applyReloadStart(slot: number): ()
    local spec = ClientState.GetSlotSpec(slot)
    local box = ClientState.SlotAmmo[slot]
    if spec == nil or box == nil or spec.magSize <= 0 or spec.reloadTimeSec <= 0 then
        return
    end
    if box.isReloading or box.mag >= spec.magSize or box.reserve <= 0 then
        return
    end
    -- Cancels Revolver Fan the Hammer per official RIVALS rules
    if spec.id == "revolver" then
        fanHammerActive = false
    end
    local isEmpty = box.mag <= 0
    local duration = if isEmpty then spec.emptyReloadTimeSec else spec.reloadTimeSec
    box.isReloading = true
    box.reloadEndTime = os.clock() + duration
    ClientState.IsAds = false
    AudioFX.PlayLocal("Reload", 0.9)
    Remotes.Get("WeaponReload"):FireServer(slot)
    ClientState.Notify("Ammo")
end

local function equipSlot(slot: number): ()
    if slot < 1 or slot > 4 then
        return
    end
    if slot == ClientState.EquippedSlot then
        return
    end
    local prevBox = ClientState.SlotAmmo[ClientState.EquippedSlot]
    if prevBox ~= nil and prevBox.isReloading then
        prevBox.isReloading = false
        prevBox.reloadEndTime = 0
    end
    burstToken += 1
    ClientState.LastWeaponSlot = ClientState.EquippedSlot
    ClientState.EquippedSlot = slot
    ClientState.IsAds = false
    ClientState.AdsActivatedAt = 0
    fanHammerActive = false
    isChargingBow = false
    minigunHoldStartAt = 0
    MovementController.SetMinigunSpin(false)
    ViewmodelController.SetMinigunSpinning(false)
    ViewmodelController.SetChargeRatio(0)
    ViewmodelAnimator.CancelInspect()

    local spec = ClientState.GetEquippedSpec()
    equipReadyAt = os.clock() + spec.equipCooldownSec
    ViewmodelAnimator.OnEquip(spec.id, spec.equipCooldownSec)
    Remotes.Get("EquipSlot"):FireServer(slot)
    ClientState.Notify("Ammo")
end

local function scheduleAutoReloadIfEmpty(slot: number, spec: WeaponConfig.WeaponSpec, box: ClientState.SlotAmmoState): ()
    if spec.magSize <= 0 or spec.reloadTimeSec <= 0 or box.mag > 0 or box.reserve <= 0 or box.isReloading then
        return
    end
    local delaySec = math.clamp(spec.fireIntervalSec * 0.35, 0.08, 0.22)
    task.delay(delaySec, function()
        if ClientState.EquippedSlot == slot then
            local curBox = ClientState.SlotAmmo[slot]
            if curBox ~= nil and curBox.weaponId == spec.id and curBox.mag <= 0 and curBox.reserve > 0 and not curBox.isReloading then
                applyReloadStart(slot)
            end
        end
    end)
end

local function fireSingleRound(
    slot: number,
    spec: WeaponConfig.WeaponSpec,
    box: ClientState.SlotAmmoState,
    chargeRatio: number,
    fromQuickKey: boolean,
    skipMagCheck: boolean
): boolean
    local now = os.clock()
    if spec.magSize > 0 and not skipMagCheck then
        if box.mag <= 0 then
            return false
        end
        box.mag -= 1
    end

    local origin, dir = getAimRay()
    -- 0-frame Quickscope: pressing M2 & M1 in the same window grants scoped accuracy even if M2 was tapped/released
    local quickscopeTap = (now - ClientState.AdsActivatedAt) <= 0.14
    local isScoped = ClientState.IsWeaponScopedStyle(spec) and (ClientState.IsAds or quickscopeTap)
    local isAds = ClientState.IsAds and not fromQuickKey
    if quickscopeTap and isScoped then
        ClientState.AdsActivatedAt = 0
    end

    Remotes.Get("WeaponFire"):FireServer(
        origin,
        dir,
        slot,
        spec.id,
        isScoped,
        isAds,
        chargeRatio,
        now,
        {
            isCrouching = MovementController.IsCrouching(),
            isAirborne = MovementController.IsAirborne(),
        }
    )

    if not fromQuickKey then
        ViewmodelController.AddRecoil(spec, ClientState.IsAds)
    else
        ViewmodelAnimator.OnFire(spec.id)
    end
    AudioFX.PlayLocal("WeaponFire", if spec.slot == "Melee" then 0.6 else 0.9, AudioFX.GetWeaponFirePitch(spec.id))

    bloomDeg = math.min(10, bloomDeg + math.max(0.35, spec.recoilKickDeg * 0.45))

    -- Shotgun automatically exits ADS on fire (Update 14)
    if spec.id == "shotgun" and ClientState.IsAds then
        ClientState.IsAds = false
        isM2Down = false
    end

    if spec.id == "warpstone" then
        warpstoneInFlightUntil = now + 4.5
    elseif spec.id == "satchel" then
        satchelActiveCount = math.min(BallisticsConfig.SATCHEL_MAX_CHARGES, satchelActiveCount + 1)
    end

    ClientState.Notify("Ammo")
    return true
end

local function performFireSlot(slot: number, chargeRatio: number, fromQuickKey: boolean): boolean
    if not canFireInCurrentPhase() then
        return false
    end
    local now = os.clock()
    local spec = ClientState.GetSlotSpec(slot)
    local box = ClientState.SlotAmmo[slot]
    if spec == nil or box == nil then
        return false
    end

    if not fromQuickKey and now < equipReadyAt then
        return false
    end
    if now < box.cooldownEndTime then
        return false
    end

    -- Cancel reload on semi/shotgun if mag has rounds; otherwise block
    if box.isReloading and now < box.reloadEndTime then
        if box.mag > 0 then
            box.isReloading = false
        else
            return false
        end
    end

    local skipMagCheck = COOLDOWN_NO_MAG_LOCK[spec.id] == true and fromQuickKey
    if spec.magSize > 0 and not skipMagCheck and box.mag <= 0 then
        AudioFX.PlayLocal("DryFire")
        if not fromQuickKey then
            applyReloadStart(slot)
        end
        return false
    end

    local fireInterval = math.max(0.03, spec.fireIntervalSec)
    box.cooldownEndTime = now + fireInterval

    if not fireSingleRound(slot, spec, box, chargeRatio, fromQuickKey, skipMagCheck) then
        return false
    end

    local burstCount, burstDelay = CombatMath.ParseBurstSpec(spec.fireMode)
    if burstCount > 1 and not fromQuickKey then
        burstToken += 1
        local myToken = burstToken
        task.spawn(function()
            for _ = 2, burstCount do
                task.wait(burstDelay)
                if burstToken ~= myToken or ClientState.EquippedSlot ~= slot or not canFireInCurrentPhase() then
                    return
                end
                local curBox = ClientState.SlotAmmo[slot]
                if curBox == nil or curBox.weaponId ~= spec.id then
                    return
                end
                if spec.magSize > 0 and curBox.mag <= 0 then
                    break
                end
                fireSingleRound(slot, spec, curBox, chargeRatio, false, false)
            end
            local curBox = ClientState.SlotAmmo[slot]
            if curBox ~= nil and curBox.weaponId == spec.id then
                scheduleAutoReloadIfEmpty(slot, spec, curBox)
            end
        end)
    elseif not fromQuickKey then
        scheduleAutoReloadIfEmpty(slot, spec, box)
    end

    return true
end

local function triggerAltAbility(slot: number, actionLabel: string): ()
    local now = os.clock()
    local spec = ClientState.GetSlotSpec(slot)
    if spec == nil then
        return
    end
    local origin, dir = getAimRay()
    Remotes.Get("WeaponAltFire"):FireServer(origin, dir, slot, spec.id, actionLabel, now)
    ViewmodelAnimator.OnFire(spec.id)

    if spec.id == "scythe" then
        MovementController.TriggerDash(dir, 68, 0.22)
        AudioFX.PlayLocal("Jump", 1.1)
    elseif spec.id == "battle_axe" then
        local flat = Vector3.new(dir.X, 0, dir.Z)
        MovementController.TriggerDash(flat, 52, 0.20)
    elseif spec.id == "katana" then
        AudioFX.PlayLocal("KatanaDeflect", 0.8)
    elseif spec.id == "satchel" then
        satchelActiveCount = 0
    elseif spec.id == "warpstone" then
        warpstoneInFlightUntil = 0
    end
end

local function triggerQuickMelee(): ()
    local now = os.clock()
    local activeSpec = ClientState.GetEquippedSpec()
    local activeBox = ClientState.SlotAmmo[ClientState.EquippedSlot]
    -- Official RIVALS rule: Quick Melee cannot cancel Sniper firing cooldown
    if activeSpec.id == "sniper" and activeBox ~= nil and now < activeBox.cooldownEndTime then
        return
    end
    performFireSlot(3, 1, true)
end

local function triggerQuickUtility(): ()
    local now = os.clock()
    local utilSpec = ClientState.GetSlotSpec(4)
    if utilSpec == nil then
        return
    end
    if utilSpec.id == "warpstone" and now < warpstoneInFlightUntil then
        triggerAltAbility(4, "MidAirWarp")
        return
    elseif utilSpec.id == "satchel" and satchelActiveCount > 0 and ClientState.SlotAmmo[4].mag <= 0 then
        triggerAltAbility(4, "Detonate")
        return
    elseif utilSpec.id == "medkit" then
        triggerAltAbility(4, "QuickHeal")
        return
    end
    performFireSlot(4, 1, true)
end

local function findAutoShootTarget(origin: Vector3, dir: Vector3, maxRange: number): boolean
    local char = localPlayer.Character
    if char == nil then
        return false
    end
    aimParams.FilterDescendantsInstances = buildClientIgnoreList(char)
    local hit = Workspace:Raycast(origin, dir * maxRange, aimParams)
    if hit == nil then
        return false
    end
    local model = hit.Instance:FindFirstAncestorOfClass("Model")
    if model == nil then
        return false
    end
    if CollectionService:HasTag(model, "RivalsDuelBot") then
        local botTeam = model:GetAttribute("Team")
        return typeof(botTeam) ~= "number" or botTeam ~= ClientState.Match.localTeam
    end
    local plr = Players:GetPlayerFromCharacter(model)
    if plr == nil or plr == localPlayer then
        return false
    end
    local theirTeam = ClientState.Match.teams[tostring(plr.UserId)]
    return theirTeam ~= nil and theirTeam ~= ClientState.Match.localTeam
end

function WeaponController.Init(): ()
    if initialized then
        return
    end
    initialized = true

    KeybindController.OnAction("Slot1", function(pressed: boolean)
        if pressed and not ClientState.IsMenuOpen then
            equipSlot(1)
        end
    end)
    KeybindController.OnAction("Slot2", function(pressed: boolean)
        if pressed and not ClientState.IsMenuOpen then
            equipSlot(2)
        end
    end)
    KeybindController.OnAction("Slot3", function(pressed: boolean)
        if pressed and not ClientState.IsMenuOpen then
            equipSlot(3)
        end
    end)
    KeybindController.OnAction("Slot4", function(pressed: boolean)
        if pressed and not ClientState.IsMenuOpen then
            equipSlot(4)
        end
    end)
    KeybindController.OnAction("LastWeapon", function(pressed: boolean)
        if not pressed or ClientState.IsMenuOpen then
            return
        end
        if ClientState.RangeTrashPromptVisible then
            return
        end
        local targetSlot = if ClientState.LastWeaponSlot ~= ClientState.EquippedSlot
            then ClientState.LastWeaponSlot
            else (if ClientState.EquippedSlot == 1 then 2 else 1)
        equipSlot(targetSlot)
    end)
    KeybindController.OnAction("Reload", function(pressed: boolean)
        if pressed and not ClientState.IsMenuOpen then
            applyReloadStart(ClientState.EquippedSlot)
        end
    end)
    KeybindController.OnAction("QuickMelee", function(pressed: boolean)
        if ClientState.IsMenuOpen then
            return
        end
        local now = os.clock()
        if pressed then
            isQuickMeleeHeld = true
            quickMeleeDownAt = now
            triggerQuickMelee()
            if ClientState.Profile.settings.easyQuickAttack then
                equipSlot(3)
            end
        else
            if isQuickMeleeHeld and ClientState.Profile.settings.quickAttackKeeping then
                if (now - quickMeleeDownAt) >= GameConfig.PHYSICS.quickAttackKeepWindowSec then
                    equipSlot(3)
                end
            end
            isQuickMeleeHeld = false
        end
    end)
    KeybindController.OnAction("QuickUtility", function(pressed: boolean)
        if pressed and not ClientState.IsMenuOpen then
            triggerQuickUtility()
        end
    end)

    UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
        if gameProcessed or ClientState.IsMenuOpen then
            return
        end
        local now = os.clock()
        local spec = ClientState.GetEquippedSpec()

        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            isM1Down = true
            if spec.fireMode == "ChargeBow" then
                isChargingBow = true
                bowChargeStartAt = now
            elseif spec.fireMode == "SpinupAuto" then
                minigunHoldStartAt = now
                MovementController.SetMinigunSpin(true)
                ViewmodelController.SetMinigunSpinning(true)
            elseif not performFireSlot(ClientState.EquippedSlot, 1, false) then
                -- Input queue for semi-auto weapons
                fireQueuedUntil = now + 0.14
            end
        elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
            isM2Down = true
            if isAdsWeapon(spec) then
                if not ClientState.IsAds then
                    ClientState.AdsActivatedAt = now
                end
                ClientState.IsAds = true
            elseif spec.id == "revolver" then
                fanHammerActive = true
                nextFanShotAt = now
            elseif spec.id == "bow" then
                isChargingBow = true
                bowChargeStartAt = now
            elseif spec.id == "riot_shield" then
                triggerAltAbility(ClientState.EquippedSlot, "ShieldRaise")
            else
                triggerAltAbility(ClientState.EquippedSlot, spec.ability)
            end
        end
    end)

    UserInputService.InputEnded:Connect(function(input: InputObject, _gameProcessed: boolean)
        local spec = ClientState.GetEquippedSpec()
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            isM1Down = false
            if isChargingBow and spec.fireMode == "ChargeBow" then
                isChargingBow = false
                local ratio = math.clamp((os.clock() - bowChargeStartAt) / BallisticsConfig.BOW_FULL_CHARGE_SEC, 0, 1)
                ViewmodelController.SetChargeRatio(0)
                performFireSlot(ClientState.EquippedSlot, ratio, false)
            end
            if spec.fireMode == "SpinupAuto" then
                minigunHoldStartAt = 0
                MovementController.SetMinigunSpin(false)
                ViewmodelController.SetMinigunSpinning(false)
                ViewmodelController.SetChargeRatio(0)
            end
        elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
            isM2Down = false
            if ClientState.IsAds then
                ClientState.IsAds = false
            end
            fanHammerActive = false
            if spec.id == "riot_shield" then
                triggerAltAbility(ClientState.EquippedSlot, "ShieldLower")
            elseif isChargingBow and spec.id == "bow" then
                isChargingBow = false
                local ratio = math.clamp((os.clock() - bowChargeStartAt) / BallisticsConfig.BOW_FULL_CHARGE_SEC, 0, 1)
                ViewmodelController.SetChargeRatio(0)
                performFireSlot(ClientState.EquippedSlot, ratio, false)
            end
        end
    end)

    UserInputService.InputChanged:Connect(function(input: InputObject, gameProcessed: boolean)
        if gameProcessed or ClientState.IsMenuOpen then
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseWheel and ClientState.Profile.settings.scrollEquip then
            local delta = if input.Position.Z > 0 then -1 else 1
            local nextSlot = ((ClientState.EquippedSlot - 1 + delta) % 4) + 1
            equipSlot(nextSlot)
        end
    end)

    Remotes.Get("DamageFeedback").OnClientEvent:Connect(function(
        _rawVictimId: unknown,
        rawDamage: unknown,
        rawIsHs: unknown,
        rawKilled: unknown,
        _rawHitPos: unknown,
        rawWeaponId: unknown,
        _rawFlag: unknown
    )
        if typeof(rawDamage) == "number" and rawDamage > 0 and rawKilled == true then
            local wId = if typeof(rawWeaponId) == "string" then rawWeaponId else ""
            local wSpec = WeaponConfig.Get(wId)
            if (wId == "sniper" and rawIsHs == true) or (wSpec ~= nil and wSpec.slot == "Melee") then
                ViewmodelController.TriggerHitStop(0.06, 1.2)
            end
        end
    end)

    RunService.Heartbeat:Connect(function(rawDt: number)
        local dt = math.min(rawDt, 0.05)
        local now = os.clock()
        local settings = ClientState.Profile.settings

        -- Cursor lock state (release mouse & cancel stuck fire/ADS whenever menu or pre-round overlay opens)
        local uiCursorUnlocked = ClientState.IsMenuOpen
            or ClientState.Match.phase == "MapVote"
            or ClientState.Match.phase == "RankedBan"
            or ClientState.Match.phase == "LoadoutPick"
        if uiCursorUnlocked then
            UserInputService.MouseBehavior = Enum.MouseBehavior.Default
            UserInputService.MouseIconEnabled = true
            if isM1Down or isM2Down or ClientState.IsAds or fanHammerActive then
                isM1Down = false
                isM2Down = false
                ClientState.IsAds = false
                fanHammerActive = false
                burstToken += 1
            end
        else
            UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
            UserInputService.MouseIconEnabled = false
        end

        local slot = ClientState.EquippedSlot
        local spec = ClientState.GetEquippedSpec()
        local box = ClientState.SlotAmmo[slot]

        -- Local reload timer completion
        if box ~= nil and box.isReloading and now >= box.reloadEndTime then
            box.isReloading = false
            local need = spec.magSize - box.mag
            local take = math.min(need, box.reserve)
            box.mag += take
            box.reserve -= take
            ClientState.Notify("Ammo")
        end

        -- Decay dynamic bloom & sync spread to crosshair
        bloomDeg = math.max(0, bloomDeg - dt * 16)
        local baseSpread = CombatMath.ComputeSpreadConeAngle(
            spec,
            ClientState.IsAds,
            MovementController.GetHorizontalSpeed(),
            fanHammerActive,
            MovementController.IsCrouching(),
            MovementController.IsAirborne()
        )
        ClientState.CurrentSpreadDeg = baseSpread + bloomDeg
        updateThrowArcPreview(spec)

        -- Continuous firing / Spinup / Bow Charge / Fan the Hammer
        if isChargingBow then
            local ratio = math.clamp((now - bowChargeStartAt) / BallisticsConfig.BOW_FULL_CHARGE_SEC, 0, 1)
            ViewmodelController.SetChargeRatio(ratio)
            ClientState.SpecialChargeProgress = ratio
        elseif isM1Down and spec.fireMode == "SpinupAuto" then
            local spinRatio = math.clamp((now - minigunHoldStartAt) / BallisticsConfig.MINIGUN_SPINUP_SEC, 0, 1)
            ViewmodelController.SetChargeRatio(spinRatio)
            ClientState.SpecialChargeProgress = spinRatio
            if spinRatio >= 1 then
                performFireSlot(slot, 1, false)
            end
        elseif isM1Down and (spec.fireMode == "Auto" or spec.fireMode == "Stream" or spec.fireMode:find("Burst") == 1) then
            performFireSlot(slot, 1, false)
        elseif now <= fireQueuedUntil then
            if performFireSlot(slot, 1, false) then
                fireQueuedUntil = 0
            end
        elseif not isM1Down then
            ClientState.SpecialChargeProgress = 0
        end

        if fanHammerActive and isM2Down and spec.id == "revolver" and now >= nextFanShotAt and canFireInCurrentPhase() then
            if box ~= nil and box.mag > 0 and not box.isReloading then
                box.mag -= 1
                nextFanShotAt = now + 0.15
                local origin, dir = getAimRay()
                Remotes.Get("WeaponAltFire"):FireServer(origin, dir, slot, "revolver", "FanTheHammer", now)
                ViewmodelController.AddRecoil(spec, false)
                AudioFX.PlayLocal("WeaponFire", 0.9, AudioFX.GetWeaponFirePitch("revolver"))
                ClientState.Notify("Ammo")
                if box.mag <= 0 then
                    fanHammerActive = false
                    scheduleAutoReloadIfEmpty(slot, spec, box)
                end
            else
                fanHammerActive = false
            end
        end

        -- Optional Auto Shoot (disabled for unscoped Sniper; Dynamic in Ranked)
        local autoMode = if ClientState.Match.isRanked then "Dynamic" else settings.autoShootMode
        if autoMode ~= "Off" and not isM1Down and not ClientState.IsMenuOpen and ClientState.Match.phase == "Combat" then
            local canAuto = spec.allowMobileAutoShoot and not (spec.id == "sniper" and not ClientState.IsAds)
            if canAuto and (now - lastAutoShootAt) >= math.max(0.06, spec.dynamicAutoShootMs / 1000) then
                local origin, dir = getAimRay()
                if findAutoShootTarget(origin, dir, math.max(20, spec.rangeStuds)) then
                    lastAutoShootAt = now
                    performFireSlot(slot, 1, false)
                end
            end
        end
    end)
end

return table.freeze(WeaponController)
