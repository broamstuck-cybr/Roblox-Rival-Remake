--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Spring = require(Shared:WaitForChild("Spring"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))
local WeaponModels = require(Shared:WaitForChild("WeaponModels"))

local ClientState = require(script.Parent:WaitForChild("ClientState"))
local KeybindController = require(script.Parent:WaitForChild("KeybindController"))
local MovementController = require(script.Parent:WaitForChild("MovementController"))
local ViewmodelAnimator = require(script.Parent:WaitForChild("ViewmodelAnimator"))

local CAM_BIND_NAME = "RivalsCameraUpdate"
local VM_BIND_NAME = "RivalsViewmodelUpdate"

local ViewmodelController = {}

local localPlayer = Players.LocalPlayer
local initialized = false

local recoilSpring = Spring.new(4, 150, 14, 7)
local shakeSpring = Spring.new(4, 180, 14, 8)
local currentFov = 95
local hitStopUntil = 0
local lastAppliedCamRecoil = Vector3.zero
local lastAppliedCamShake = Vector3.zero
local currentChargeRatio = 0
local isMinigunSpinning = false
local lastCameraMode: Enum.CameraMode? = nil

local vmModel: Model? = nil
local builtWeaponKey = ""
local vmFolder: Folder? = nil

local blockedBannerCallback: (() -> ())? = nil
local camOccParams = RaycastParams.new()
camOccParams.FilterType = Enum.RaycastFilterType.Exclude

local function getOrCreateVmFolder(): Folder
    if vmFolder ~= nil and vmFolder.Parent ~= nil then
        return vmFolder
    end
    local existing = Workspace:FindFirstChild("ClientViewmodels")
    if existing ~= nil and existing:IsA("Folder") then
        vmFolder = existing
        return existing
    end
    local f = Instance.new("Folder")
    f.Name = "ClientViewmodels"
    f.Parent = Workspace
    vmFolder = f
    return f
end

local function destroyViewmodel(): ()
    if vmModel ~= nil then
        vmModel:Destroy()
        vmModel = nil
    end
    builtWeaponKey = ""
end

local function ensureViewmodelBuilt(): Model?
    local weaponId = ClientState.GetEquippedWeaponId()
    local skinId = ClientState.Profile.equippedSkins[weaponId]
    local wrapId = ClientState.Profile.equippedWraps[weaponId]
    local charmId = ClientState.Profile.equippedCharm
    local key = `{weaponId}|{skinId or ""}|{wrapId or ""}|{charmId or ""}`

    if vmModel ~= nil and vmModel.Parent ~= nil and builtWeaponKey == key then
        return vmModel
    end

    destroyViewmodel()
    local spec = WeaponConfig.Get(weaponId)
    local model = WeaponModels.Build(weaponId, skinId, wrapId, charmId)
    local accent = if spec ~= nil
        then Color3.fromRGB(spec.accentColor.r, spec.accentColor.g, spec.accentColor.b)
        else Color3.fromRGB(0, 210, 255)
    WeaponModels.AttachFirstPersonArms(model, accent)
    model.Parent = getOrCreateVmFolder()
    vmModel = model
    builtWeaponKey = key
    return model
end

local function applyAimSensitivity(): ()
    local settings = ClientState.Profile.settings
    local spec = ClientState.GetEquippedSpec()
    local isScoped = ClientState.IsAds and ClientState.IsWeaponScopedStyle(spec)
    local mult = if isScoped
        then settings.scopedSensitivityScale
        elseif ClientState.IsAds then settings.adsSensitivityScale
        else 1.0
    UserInputService.MouseDeltaSensitivity = math.clamp(settings.baseSensitivity * mult, 0.05, 5.0)
end

local function restoreLocalCameraSubject(): ()
    local cam = Workspace.CurrentCamera
    if cam == nil then
        return
    end
    local char = localPlayer.Character
    if char ~= nil then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum ~= nil and cam.CameraSubject ~= hum then
            cam.CameraSubject = hum
        end
    end
end

local function updateSpectateSubject(): boolean
    local cam = Workspace.CurrentCamera
    if cam == nil then
        return false
    end
    if not ClientState.Spectate.active or ClientState.Spectate.targetUserId == nil then
        return false
    end
    for _, plr in Players:GetPlayers() do
        if plr.UserId == ClientState.Spectate.targetUserId and plr.Character ~= nil then
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            if hum ~= nil then
                cam.CameraSubject = hum
                return true
            end
        end
    end
    return false
end

local function updateCameraRenderStep(dt: number): ()
    local cam = Workspace.CurrentCamera
    if cam == nil then
        return
    end

    local settings = ClientState.Profile.settings
    local spec = ClientState.GetEquippedSpec()

    -- Keep sensitivity synced cleanly every frame
    applyAimSensitivity()

    -- Spectate override
    if updateSpectateSubject() then
        if lastCameraMode ~= Enum.CameraMode.Classic then
            lastCameraMode = Enum.CameraMode.Classic
            localPlayer.CameraMode = Enum.CameraMode.Classic
            localPlayer.CameraMinZoomDistance = 4
            localPlayer.CameraMaxZoomDistance = 14
        end
        cam.FieldOfView = settings.fovNonScoped
        return
    else
        restoreLocalCameraSubject()
    end

    -- Enforce Ranked 3P lock
    if not ClientState.CanUseThirdPerson() and ClientState.IsThirdPerson then
        ClientState.IsThirdPerson = false
        Remotes.Get("ThirdPersonSync"):FireServer(false)
    end

    local char = localPlayer.Character
    local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
    local root = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil

    local isEmoting = os.clock() < ClientState.IsEmotingUntil
    local using3P = ClientState.IsThirdPerson or isEmoting
    local uiOverlayOpen = ClientState.IsMenuOpen
        or ClientState.Match.phase == "MapVote"
        or ClientState.Match.phase == "RankedBan"
        or ClientState.Match.phase == "LoadoutPick"

    -- Enforce authentic RIVALS First-Person CameraMode (unlock cleanly for 3P / Menus / Spectate)
    local desiredCamMode = if using3P or uiOverlayOpen
        then Enum.CameraMode.Classic
        else Enum.CameraMode.LockFirstPerson
    if lastCameraMode ~= desiredCamMode then
        lastCameraMode = desiredCamMode
        localPlayer.CameraMode = desiredCamMode
        if desiredCamMode == Enum.CameraMode.LockFirstPerson then
            localPlayer.CameraMinZoomDistance = 0.5
            localPlayer.CameraMaxZoomDistance = 0.5
        else
            localPlayer.CameraMinZoomDistance = 0.5
            localPlayer.CameraMaxZoomDistance = if using3P then 12 else 0.5
        end
    end

    -- FOV lerp (Crosshair-Zoom ADS vs Scoped FOV)
    local targetFov = settings.fovNonScoped
    if ClientState.IsAds and not using3P then
        if ClientState.IsCircularSniperScope(spec) then
            targetFov = math.min(settings.fovScoped, spec.adsFov)
        elseif ClientState.IsWeaponScopedStyle(spec) then
            targetFov = math.min(settings.fovScoped + 8, spec.adsFov)
        else
            targetFov = math.min(settings.fovNonScoped - 8, spec.adsFov)
        end
    end
    currentFov += (targetFov - currentFov) * math.clamp(dt * 18, 0, 1)
    cam.FieldOfView = currentFov

    -- Camera recoil & shake delta (Camera.Value + 1 priority prevents CameraModule fight & permanent aim drift)
    local recoilVec = recoilSpring:Update(dt)
    local shakeVec = shakeSpring:Update(dt)
    local recoilDelta = recoilVec - lastAppliedCamRecoil
    lastAppliedCamRecoil = recoilVec
    local shakeDelta = shakeVec - lastAppliedCamShake
    lastAppliedCamShake = shakeVec

    local deltaPitch = recoilDelta.Y + shakeDelta.Y
    local deltaYaw = recoilDelta.X + shakeDelta.X
    if math.abs(deltaPitch) > 1e-5 or math.abs(deltaYaw) > 1e-5 then
        local lookY = cam.CFrame.LookVector.Y
        local curPitch = math.asin(math.clamp(lookY, -0.999, 0.999))
        local clampedDeltaPitch = math.clamp(curPitch + deltaPitch, math.rad(-80), math.rad(80)) - curPitch
        cam.CFrame = cam.CFrame * CFrame.Angles(clampedDeltaPitch, deltaYaw, 0)
    end

    if using3P and root ~= nil and root:IsA("BasePart") and char ~= nil then
        local anchorPos = root.Position + Vector3.new(0, 1.8 + MovementController.GetCameraDipOffset() * 0.5, 0)
        local camRot = cam.CFrame.Rotation
        local desiredOffset = Vector3.new(1.75, 0.55, 6.2)
        local worldDesired = anchorPos + camRot:VectorToWorldSpace(desiredOffset)

        -- Anti-peek wall raycast occlusion (reuses module RaycastParams)
        camOccParams.FilterDescendantsInstances = { char, getOrCreateVmFolder() }
        local rayVec = worldDesired - anchorPos
        local hit = Workspace:Raycast(anchorPos, rayVec, camOccParams)
        local finalPos = if hit ~= nil then hit.Position - rayVec.Unit * 0.45 else worldDesired
        cam.CFrame = CFrame.new(finalPos) * camRot
    else
        local dipY = MovementController.GetCameraDipOffset()
        if hum ~= nil then
            hum.CameraOffset = Vector3.new(0, dipY, 0)
        end
        local roll = MovementController.GetCameraRollRad() + shakeVec.Z
        if os.clock() < hitStopUntil then
            roll += shakeVec.X * 0.35
        end
        if math.abs(roll) > 1e-4 then
            cam.CFrame = cam.CFrame * CFrame.Angles(0, 0, roll)
        end
    end
end

local function updateViewmodelRenderStep(dt: number): ()
    local cam = Workspace.CurrentCamera
    if cam == nil then
        return
    end

    local char = localPlayer.Character
    local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
    local isAlive = char ~= nil and hum ~= nil and hum.Health > 0
    local isEmoting = os.clock() < ClientState.IsEmotingUntil
    local isHiddenMode = not isAlive
        or ClientState.IsThirdPerson
        or isEmoting
        or ClientState.Spectate.active

    local model = ensureViewmodelBuilt()
    if model == nil then
        return
    end

    if isHiddenMode then
        WeaponModels.SetCFrame(model, CFrame.new(0, -500, 0), nil)
        return
    end

    local slot = ClientState.EquippedSlot
    local spec = ClientState.GetEquippedSpec()
    local ammoState = ClientState.SlotAmmo[slot]
    local horizSpeed = MovementController.GetHorizontalSpeed()
    local isGrounded = not MovementController.IsAirborne()
    local isSliding = MovementController.IsSliding()

    local anim = ViewmodelAnimator.Step(
        dt,
        cam.CFrame,
        spec,
        ammoState,
        horizSpeed,
        isGrounded,
        isSliding,
        ClientState.IsAds,
        currentChargeRatio,
        isMinigunSpinning,
        ClientState.Profile.settings
    )

    if anim.hideViewmodel then
        WeaponModels.SetCFrame(model, CFrame.new(0, -500, 0), nil)
        return
    end

    local targetCf = cam.CFrame * anim.rootOffset
    WeaponModels.SetCFrame(model, targetCf, anim.subPartOffsets)
    WeaponModels.UpdateFirstPersonArms(model, anim.leftGripDelta, anim.rightGripDelta)
end

function ViewmodelController.AddRecoil(spec: WeaponConfig.WeaponSpec, isAds: boolean): ()
    local kickRad = math.rad(spec.recoilKickDeg)
    local scale = if isAds then (spec.aimRecoilScalePct / 100) else 1.0
    local pitchRad = kickRad * scale
    local yawRad = math.rad((math.random() - 0.5) * spec.recoilKickDeg * 0.35) * scale
    recoilSpring:Shove(Vector3.new(yawRad * 4.5, pitchRad * 4.5, 0))
    ViewmodelAnimator.OnFire(spec.id)
end

function ViewmodelController.TriggerHitStop(durationSec: number, punchScale: number): ()
    hitStopUntil = os.clock() + durationSec
    shakeSpring:Shove(Vector3.new((math.random() - 0.5) * 0.08 * punchScale, -0.10 * punchScale, 0.14 * punchScale))
end

function ViewmodelController.SetChargeRatio(ratio: number): ()
    currentChargeRatio = math.clamp(ratio, 0, 1)
end

function ViewmodelController.SetMinigunSpinning(spinning: boolean): ()
    isMinigunSpinning = spinning
end

function ViewmodelController.GetMuzzleWorldPosition(): Vector3?
    if vmModel ~= nil and vmModel.Parent ~= nil and not ClientState.IsThirdPerson and not ClientState.Spectate.active then
        local spec = ClientState.GetEquippedSpec()
        if not (ClientState.IsCircularSniperScope(spec) and ViewmodelAnimator.GetAdsAlpha() >= 0.65) then
            return WeaponModels.GetMuzzleWorldPosition(vmModel)
        end
    end
    local cam = Workspace.CurrentCamera
    if cam ~= nil then
        return cam.CFrame.Position + cam.CFrame.LookVector * 2.0 + cam.CFrame.RightVector * 0.45 - cam.CFrame.UpVector * 0.35
    end
    return nil
end

function ViewmodelController.GetEjectPortWorldCFrame(): CFrame?
    if vmModel ~= nil and vmModel.Parent ~= nil and not ClientState.IsThirdPerson then
        return WeaponModels.GetEjectPortWorldCFrame(vmModel)
    end
    return nil
end

function ViewmodelController.OnThirdPersonBlocked(cb: () -> ()): ()
    blockedBannerCallback = cb
end

function ViewmodelController.Init(): ()
    if initialized then
        return
    end
    initialized = true

    pcall(function()
        RunService:UnbindFromRenderStep(CAM_BIND_NAME)
    end)
    pcall(function()
        RunService:UnbindFromRenderStep(VM_BIND_NAME)
    end)

    RunService:BindToRenderStep(CAM_BIND_NAME, Enum.RenderPriority.Camera.Value + 1, updateCameraRenderStep)
    RunService:BindToRenderStep(VM_BIND_NAME, Enum.RenderPriority.Camera.Value + 2, updateViewmodelRenderStep)

    MovementController.OnJumpLand(function(impactSpeed: number)
        ViewmodelAnimator.OnLandImpact(impactSpeed)
    end)

    KeybindController.OnAction("ThirdPerson", function(pressed: boolean)
        if not pressed or ClientState.IsMenuOpen then
            return
        end
        if not ClientState.CanUseThirdPerson() then
            ClientState.IsThirdPerson = false
            Remotes.Get("ThirdPersonSync"):FireServer(true)
            if blockedBannerCallback ~= nil then
                blockedBannerCallback()
            end
            return
        end
        ClientState.IsThirdPerson = not ClientState.IsThirdPerson
        Remotes.Get("ThirdPersonSync"):FireServer(ClientState.IsThirdPerson)
    end)

    KeybindController.OnAction("Inspect", function(pressed: boolean)
        if not pressed or ClientState.IsMenuOpen or ClientState.IsAds then
            return
        end
        ViewmodelAnimator.TriggerInspect()
    end)

    Remotes.Get("ThirdPersonSync").OnClientEvent:Connect(function(rawAllowed: unknown)
        if rawAllowed == false then
            ClientState.IsThirdPerson = false
        end
    end)

    ClientState.Subscribe("Loadout", function()
        builtWeaponKey = ""
    end)
    ClientState.Subscribe("Profile", function()
        builtWeaponKey = ""
    end)
end

return table.freeze(ViewmodelController)
