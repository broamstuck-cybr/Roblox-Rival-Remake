--!strict

local SkinsWrapsConfig = require(script.Parent.SkinsWrapsConfig)
local WeaponConfig = require(script.Parent.WeaponConfig)
local WeaponModelSpecs = require(script.Parent.WeaponModelSpecs)

export type ColorRole = WeaponModelSpecs.ColorRole
type LayerSet = WeaponModelSpecs.LayerSet
type Palette = WeaponModelSpecs.Palette

type CachedPart = {
    part: BasePart,
    offset: CFrame,
    animKey: string?,
    pivotOffset: CFrame?,
    relToPivot: CFrame?,
}

local MATERIAL_MAP: { [string]: Enum.Material } = {
    SmoothPlastic = Enum.Material.SmoothPlastic,
    Metal = Enum.Material.Metal,
    Glass = Enum.Material.Glass,
    Fabric = Enum.Material.Fabric,
    Concrete = Enum.Material.Concrete,
    Granite = Enum.Material.Granite,
    DiamondPlate = Enum.Material.DiamondPlate,
    Foil = Enum.Material.Foil,
    ForceField = Enum.Material.ForceField,
    Neon = Enum.Material.Neon,
    Plastic = Enum.Material.Plastic,
    Sand = Enum.Material.Sand,
    Wood = Enum.Material.Wood,
    Marble = Enum.Material.Marble,
    Ice = Enum.Material.Ice,
    CrackedLava = Enum.Material.CrackedLava,
}

local ANIM_CANONICAL_NAMES: { [string]: boolean } = {
    AnimBolt = true,
    AnimMag = true,
    AnimPump = true,
    AnimCylinder = true,
    AnimBarrel = true,
    AnimString = true,
    AnimBlade = true,
    AnimCharm = true,
    AnimOffhand = true,
}

local OFFSET_CACHE: { [Model]: { CachedPart }? } = {}

local WeaponModels = {}

local function rgbArrayToColor3(rgb: { number }): Color3
    return Color3.fromRGB(rgb[1] or 220, rgb[2] or 226, rgb[3] or 236)
end

local function resolveMaterial(name: string?): Enum.Material
    if name ~= nil and MATERIAL_MAP[name] ~= nil then
        return MATERIAL_MAP[name]
    end
    return Enum.Material.SmoothPlastic
end

local function buildPalette(weaponId: string, skinId: string?, wrapId: string?): Palette
    local def = WeaponConfig.Get(weaponId)
    local defaultFinish = WeaponModelSpecs.DefaultFinishes[weaponId]

    local primaryCol = if defaultFinish ~= nil
        then defaultFinish.primary
        else Color3.fromRGB(48, 54, 66)
    local secondaryCol = if defaultFinish ~= nil
        then defaultFinish.secondary
        else Color3.fromRGB(32, 36, 44)
    local primaryMat = if defaultFinish ~= nil
        then defaultFinish.primaryMat
        else Enum.Material.SmoothPlastic
    local secondaryMat = if defaultFinish ~= nil
        then defaultFinish.secondaryMat
        else Enum.Material.Metal
    local accentCol = if defaultFinish ~= nil and defaultFinish.accent ~= nil
        then defaultFinish.accent
        elseif def ~= nil then Color3.fromRGB(def.accentColor.r, def.accentColor.g, def.accentColor.b)
        else Color3.fromRGB(0, 210, 255)

    if skinId ~= nil and skinId ~= "" and skinId ~= "default" then
        local skin = SkinsWrapsConfig.GetSkin(skinId)
        if skin ~= nil then
            primaryCol = rgbArrayToColor3(skin.primaryRgb)
            secondaryCol = rgbArrayToColor3(skin.secondaryRgb)
            accentCol = rgbArrayToColor3(skin.accentRgb)
            local skinMat = resolveMaterial(skin.materialName)
            primaryMat = skinMat
            secondaryMat = skinMat
        end
    end

    if wrapId ~= nil and wrapId ~= "" and wrapId ~= "none" then
        local wrap = SkinsWrapsConfig.GetWrap(wrapId)
        if wrap ~= nil then
            local wrapBase = rgbArrayToColor3(wrap.baseRgb)
            local wrapAccent = rgbArrayToColor3(wrap.accentRgb)
            local wrapMat = resolveMaterial(wrap.materialName)
            primaryCol = wrapBase
            secondaryCol = wrapBase:Lerp(wrapAccent, 0.34)
            primaryMat = wrapMat
            secondaryMat = wrapMat
            if
                wrap.id == "dark_matter"
                or wrap.id == "solar_flare"
                or wrap.id == "toxic_slime"
                or wrap.id == "spooky_ember"
                or wrap.id == "glory"
            then
                accentCol = wrapAccent
            end
        end
    end

    return {
        primary = primaryCol,
        primaryMat = primaryMat,
        secondary = secondaryCol,
        secondaryMat = secondaryMat,
        accent = accentCol,
        metal = Color3.fromRGB(132, 144, 162),
        gunmetal = Color3.fromRGB(48, 56, 68),
        grip = Color3.fromRGB(22, 25, 32),
        optic = accentCol:Lerp(Color3.fromRGB(18, 42, 62), 0.55),
        brass = Color3.fromRGB(224, 168, 54),
    }
end

local function applyRoleToPart(p: BasePart, role: ColorRole, pal: Palette): ()
    local baseTrans = p:GetAttribute("BaseTransparency")
    local explicitTrans = if typeof(baseTrans) == "number" then baseTrans else nil

    if role == "Primary" then
        p.Color = pal.primary
        p.Material = pal.primaryMat
        p.Transparency = if explicitTrans ~= nil
            then explicitTrans
            elseif pal.primaryMat == Enum.Material.ForceField then 0.15
            else 0
    elseif role == "Secondary" then
        p.Color = pal.secondary
        p.Material = pal.secondaryMat
        p.Transparency = if explicitTrans ~= nil
            then explicitTrans
            elseif pal.secondaryMat == Enum.Material.ForceField then 0.12
            else 0
    elseif role == "Accent" then
        p.Color = pal.accent
        p.Material = Enum.Material.Neon
        p.Transparency = explicitTrans or 0
    elseif role == "Metal" then
        p.Color = pal.metal
        p.Material = Enum.Material.Metal
        p.Transparency = explicitTrans or 0
    elseif role == "Gunmetal" then
        p.Color = pal.gunmetal
        p.Material = Enum.Material.Metal
        p.Transparency = explicitTrans or 0
    elseif role == "Grip" then
        p.Color = pal.grip
        p.Material = Enum.Material.Fabric
        p.Transparency = explicitTrans or 0
    elseif role == "Optic" then
        p.Color = pal.optic
        p.Material = Enum.Material.Glass
        p.Transparency = explicitTrans or 0.36
    elseif role == "Brass" then
        p.Color = pal.brass
        p.Material = Enum.Material.Metal
        p.Transparency = explicitTrans or 0
    end
end

local function addPart(
    parent: Instance,
    name: string,
    size: Vector3,
    cf: CFrame,
    role: ColorRole,
    pal: Palette,
    shape: Enum.PartType?,
    transparency: number?
): Part
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.CFrame = cf
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.Massless = true
    p.Anchored = true
    p.CastShadow = false
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    if shape ~= nil then
        p.Shape = shape
    end
    if transparency ~= nil then
        p:SetAttribute("BaseTransparency", transparency)
    end
    p:SetAttribute("ColorRole", role)
    applyRoleToPart(p, role, pal)
    p.Parent = parent
    return p
end

local function makeAnchorPart(parent: Instance, name: string, pos: Vector3, size: Vector3): Part
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.CFrame = CFrame.new(pos)
    p.Transparency = 1
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.Massless = true
    p.Anchored = true
    p.CastShadow = false
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = parent
    return p
end

local function resolveAnimKey(part: BasePart): string?
    local groupAttr = part:GetAttribute("AnimGroup")
    if typeof(groupAttr) == "string" and groupAttr ~= "" then
        return groupAttr
    end
    if ANIM_CANONICAL_NAMES[part.Name] then
        return part.Name
    end
    return nil
end

local function rebuildOffsetCache(model: Model): ()
    local root = model.PrimaryPart
    if root == nil then
        return
    end
    local rootCf = root.CFrame
    local armsFolder = model:FindFirstChild("FirstPersonArms")

    local pivotByKey: { [string]: CFrame } = {}
    for _, desc in model:GetDescendants() do
        if desc:IsA("BasePart") and desc ~= root and (armsFolder == nil or not desc:IsDescendantOf(armsFolder)) then
            local offset = rootCf:ToObjectSpace(desc.CFrame)
            desc:SetAttribute("LocalOffset", offset)
            if ANIM_CANONICAL_NAMES[desc.Name] then
                pivotByKey[desc.Name] = offset
            end
        end
    end

    local list: { CachedPart } = {}
    for _, desc in model:GetDescendants() do
        if desc:IsA("BasePart") and desc ~= root and (armsFolder == nil or not desc:IsDescendantOf(armsFolder)) then
            local offset = desc:GetAttribute("LocalOffset") :: CFrame
            local animKey = resolveAnimKey(desc)
            local pivotOffset = if animKey ~= nil then pivotByKey[animKey] else nil
            local relToPivot: CFrame? = nil
            if pivotOffset ~= nil then
                relToPivot = pivotOffset:ToObjectSpace(offset)
                desc:SetAttribute("PivotOffset", pivotOffset)
            end
            table.insert(list, {
                part = desc,
                offset = offset,
                animKey = animKey,
                pivotOffset = pivotOffset,
                relToPivot = relToPivot,
            })
        end
    end

    if OFFSET_CACHE[model] == nil then
        model.Destroying:Once(function()
            OFFSET_CACHE[model] = nil
        end)
    end
    OFFSET_CACHE[model] = list
end

local function weldPartToHandle(handle: BasePart, part: BasePart): ()
    part.Anchored = false
    local weld = Instance.new("WeldConstraint")
    weld.Part0 = handle
    weld.Part1 = part
    weld.Parent = part
end

local function defaultGripsForSlot(slot: string?): (Vector3, Vector3)
    if slot == "Secondary" then
        return Vector3.new(-0.04, -0.18, 0.14), Vector3.new(0, -0.18, 0.22)
    elseif slot == "Melee" then
        return Vector3.new(-0.18, -0.06, 0.10), Vector3.new(0, -0.04, 0.18)
    elseif slot == "Utility" then
        return Vector3.new(-0.16, -0.04, -0.08), Vector3.new(0.08, -0.04, -0.08)
    end
    return Vector3.new(0, 0.02, -0.84), Vector3.new(0, -0.22, 0.28)
end

function WeaponModels.HasSpec(weaponId: string): boolean
    return WeaponModelSpecs.Builders[weaponId] ~= nil
end

function WeaponModels.ApplyCosmetics(
    model: Model,
    weaponId: string,
    skinId: string?,
    wrapId: string?,
    charmId: string?
): ()
    local pal = buildPalette(weaponId, skinId, wrapId)
    for _, desc in model:GetDescendants() do
        if desc:IsA("BasePart") then
            local roleAttr = desc:GetAttribute("ColorRole")
            if typeof(roleAttr) == "string" then
                applyRoleToPart(desc, roleAttr :: ColorRole, pal)
            end
        end
    end

    local charmAnchor = model:FindFirstChild("CharmAnchor")
    local charmFolder = model:FindFirstChild("CharmAssembly")
    if charmFolder ~= nil and charmFolder:IsA("Folder") and charmAnchor ~= nil and charmAnchor:IsA("BasePart") then
        for _, child in charmFolder:GetChildren() do
            child:Destroy()
        end
        WeaponModelSpecs.BuildCharm(charmFolder, charmAnchor.CFrame, charmId)
        rebuildOffsetCache(model)
    end
end

function WeaponModels.Build(weaponId: string, skinId: string?, wrapId: string?, charmId: string?): Model
    local def = WeaponConfig.Get(weaponId)
    local pal = buildPalette(weaponId, skinId, wrapId)

    local model = Instance.new("Model")
    model.Name = `VM_{weaponId}`
    model:SetAttribute("WeaponId", weaponId)

    local root = makeAnchorPart(model, "Root", Vector3.zero, Vector3.new(0.12, 0.12, 0.12))
    model.PrimaryPart = root

    local layers: LayerSet = {
        primary = Instance.new("Folder"),
        sub = Instance.new("Folder"),
        joinery = Instance.new("Folder"),
        micro = Instance.new("Folder"),
    }
    layers.primary.Name = "PrimaryFrame"
    layers.sub.Name = "StructuralSubAssemblies"
    layers.joinery.Name = "MechanicalJoinery"
    layers.micro.Name = "SurfaceMicroDetails"
    layers.primary.Parent = model
    layers.sub.Parent = model
    layers.joinery.Parent = model
    layers.micro.Parent = model

    local builder = WeaponModelSpecs.Builders[weaponId] or WeaponModelSpecs.Builders.assault_rifle
    local spec = builder(layers, pal, addPart)

    local defaultLeft, defaultRight = defaultGripsForSlot(if def ~= nil then def.slot else nil)
    local leftGripPos = spec.leftGrip or defaultLeft
    local rightGripPos = spec.rightGrip or defaultRight

    local muzzle = makeAnchorPart(model, "Muzzle", spec.muzzlePos, Vector3.new(0.08, 0.08, 0.08))
    muzzle.Color = pal.accent
    muzzle.Material = Enum.Material.Neon
    local muzzleAtt = Instance.new("Attachment")
    muzzleAtt.Name = "MuzzleAttachment"
    muzzleAtt.Parent = muzzle

    local leftGrip = makeAnchorPart(model, "LeftGrip", leftGripPos, Vector3.new(0.06, 0.06, 0.06))
    local rightGrip = makeAnchorPart(model, "RightGrip", rightGripPos, Vector3.new(0.06, 0.06, 0.06))
    if weaponId == "shotgun" then
        leftGrip:SetAttribute("AnimGroup", "AnimPump")
    elseif weaponId == "bow" or weaponId == "slingshot" then
        rightGrip:SetAttribute("AnimGroup", "AnimString")
    end

    local sightSpec = WeaponModelSpecs.SightAndEject[weaponId]
    local sightPos = if sightSpec ~= nil then sightSpec.sightPos else Vector3.new(0, 0.28, -0.10)
    local sightCf = CFrame.new(sightPos)
    makeAnchorPart(model, "SightAnchor", sightPos, Vector3.new(0.04, 0.04, 0.04))
    model:SetAttribute("SightAnchor", sightCf)

    if sightSpec ~= nil and sightSpec.ejectPos ~= nil then
        local ejectCf = CFrame.new(sightSpec.ejectPos) * CFrame.Angles(math.rad(16), math.rad(-14), 0)
        local ejectPort = makeAnchorPart(model, "EjectPort", sightSpec.ejectPos, Vector3.new(0.05, 0.05, 0.05))
        ejectPort.CFrame = ejectCf
        model:SetAttribute("EjectPortOffset", ejectCf)
    end

    local charmAnchor = makeAnchorPart(model, "CharmAnchor", spec.charmPos, Vector3.new(0.05, 0.05, 0.05))
    local charmBaseCf = CFrame.new(spec.charmPos)
    local charmPivotCf = CFrame.new(spec.charmPos + Vector3.new(0.02, -0.015, 0))
    charmAnchor:SetAttribute("CharmBaseOffset", charmBaseCf)
    charmAnchor:SetAttribute("CharmPivot", charmPivotCf)
    model:SetAttribute("CharmBaseOffset", charmBaseCf)
    model:SetAttribute("CharmPivot", charmPivotCf)

    local charmAtt = Instance.new("Attachment")
    charmAtt.Name = "CharmAttachment"
    charmAtt.Parent = charmAnchor

    local charmFolder = Instance.new("Folder")
    charmFolder.Name = "CharmAssembly"
    charmFolder.Parent = model
    WeaponModelSpecs.BuildCharm(charmFolder, charmAnchor.CFrame, charmId)

    rebuildOffsetCache(model)
    return model
end

function WeaponModels.AttachFirstPersonArms(model: Model, accentColor: Color3?): Folder
    local root = model.PrimaryPart
    local leftGrip = model:FindFirstChild("LeftGrip")
    local rightGrip = model:FindFirstChild("RightGrip")
    local leftLocal = Vector3.new(-0.08, -0.10, -0.60)
    local rightLocal = Vector3.new(0, -0.22, 0.26)
    if root ~= nil then
        if leftGrip ~= nil and leftGrip:IsA("BasePart") then
            local attr = leftGrip:GetAttribute("LocalOffset")
            leftLocal = if typeof(attr) == "CFrame" then attr.Position else root.CFrame:PointToObjectSpace(leftGrip.Position)
        end
        if rightGrip ~= nil and rightGrip:IsA("BasePart") then
            local attr = rightGrip:GetAttribute("LocalOffset")
            rightLocal = if typeof(attr) == "CFrame" then attr.Position else root.CFrame:PointToObjectSpace(rightGrip.Position)
        end
    end

    local resolvedAccent = accentColor
    if resolvedAccent == nil then
        local muzzle = model:FindFirstChild("Muzzle")
        if muzzle ~= nil and muzzle:IsA("BasePart") then
            resolvedAccent = muzzle.Color
        end
    end

    local arms = WeaponModelSpecs.BuildFirstPersonArms(model, leftLocal, rightLocal, resolvedAccent)
    rebuildOffsetCache(model)
    return arms
end

function WeaponModels.UpdateFirstPersonArms(
    model: Model,
    leftGripDelta: CFrame?,
    rightGripDelta: CFrame?,
    pitchRad: number?
): ()
    local arms = model:FindFirstChild("FirstPersonArms")
    local root = model.PrimaryPart
    if arms == nil or not arms:IsA("Folder") or root == nil then
        return
    end
    local rootCf = root.CFrame
    local leftGrip = model:FindFirstChild("LeftGrip")
    local rightGrip = model:FindFirstChild("RightGrip")
    local leftBase = if leftGrip ~= nil and leftGrip:IsA("BasePart")
        then CFrame.new(rootCf:PointToObjectSpace(leftGrip.Position))
        else CFrame.new(-0.08, -0.10, -0.60)
    local rightBase = if rightGrip ~= nil and rightGrip:IsA("BasePart")
        then CFrame.new(rootCf:PointToObjectSpace(rightGrip.Position))
        else CFrame.new(0, -0.22, 0.26)

    local leftPos = if leftGripDelta ~= nil then (leftBase * leftGripDelta).Position else leftBase.Position
    local rightPos = if rightGripDelta ~= nil then (rightBase * rightGripDelta).Position else rightBase.Position
    WeaponModelSpecs.PoseFirstPersonArms(arms, rootCf, leftPos, rightPos, pitchRad)
end

function WeaponModels.BuildWorldModel(weaponId: string, skinId: string?, wrapId: string?, charmId: string?): Model
    local model = WeaponModels.Build(weaponId, skinId, wrapId, charmId)
    model.Name = `WM_{weaponId}`
    model:SetAttribute("IsWorldModel", true)

    local rightGrip = model:FindFirstChild("RightGrip")
    local pivotPos = if rightGrip ~= nil and rightGrip:IsA("BasePart") then rightGrip.Position else Vector3.new(0, -0.20, 0.25)
    local worldScale = if weaponId == "riot_shield" then 1.0 else 0.90

    local oldRoot = model.PrimaryPart
    if oldRoot ~= nil then
        oldRoot:Destroy()
    end

    local handle = Instance.new("Part")
    handle.Name = "Handle"
    handle.Size = Vector3.new(0.18, 0.18, 0.18)
    handle.CFrame = CFrame.new()
    handle.Transparency = 1
    handle.CanCollide = false
    handle.CanQuery = false
    handle.CanTouch = false
    handle.Massless = true
    handle.Anchored = false
    handle.CastShadow = false
    handle.Parent = model
    model.PrimaryPart = handle

    local gripAtt = Instance.new("Attachment")
    gripAtt.Name = "RightGripAttachment"
    gripAtt.Parent = handle

    for _, desc in model:GetDescendants() do
        if desc:IsA("BasePart") and desc ~= handle then
            local relPos = (desc.CFrame.Position - pivotPos) * worldScale
            desc.Size = desc.Size * worldScale
            desc.CFrame = CFrame.new(relPos) * desc.CFrame.Rotation
            desc.CastShadow = desc.Transparency < 0.95
            weldPartToHandle(handle, desc)
        end
    end

    if weaponId == "riot_shield" then
        model:SetAttribute("BackStowOffset", CFrame.new(0, 0.05, 0.72) * CFrame.Angles(0, math.rad(180), 0))
    else
        model:SetAttribute("BackStowOffset", CFrame.new(0.15, 0.20, 0.68) * CFrame.Angles(math.rad(18), math.rad(90), math.rad(35)))
    end

    OFFSET_CACHE[model] = nil
    return model
end

function WeaponModels.GetAnimParts(model: Model): { [string]: BasePart }
    local out: { [string]: BasePart } = {}
    for _, desc in model:GetDescendants() do
        if desc:IsA("BasePart") then
            if
                ANIM_CANONICAL_NAMES[desc.Name]
                or desc.Name == "Muzzle"
                or desc.Name == "CharmAnchor"
                or desc.Name == "LeftGrip"
                or desc.Name == "RightGrip"
                or desc.Name == "SightAnchor"
                or desc.Name == "EjectPort"
            then
                out[desc.Name] = desc
            end
        end
    end
    return out
end

function WeaponModels.SetCFrame(
    model: Model,
    targetCf: CFrame,
    animOffsets: { [string]: CFrame }?,
    pitchRad: number?
): ()
    local root = model.PrimaryPart
    if root == nil then
        return
    end
    root.CFrame = targetCf

    local cached = OFFSET_CACHE[model]
    if cached ~= nil then
        if animOffsets ~= nil then
            for _, entry in cached do
                local key = entry.animKey
                local delta = if key ~= nil then animOffsets[key] else nil
                if delta ~= nil and entry.pivotOffset ~= nil and entry.relToPivot ~= nil then
                    entry.part.CFrame = targetCf * entry.pivotOffset * delta * entry.relToPivot
                else
                    entry.part.CFrame = targetCf * entry.offset
                end
            end
        else
            for _, entry in cached do
                entry.part.CFrame = targetCf * entry.offset
            end
        end
    else
        local armsFolder = model:FindFirstChild("FirstPersonArms")
        for _, desc in model:GetDescendants() do
            if desc:IsA("BasePart") and desc ~= root and (armsFolder == nil or not desc:IsDescendantOf(armsFolder)) then
                local offset = desc:GetAttribute("LocalOffset")
                if typeof(offset) == "CFrame" then
                    desc.CFrame = targetCf * offset
                end
            end
        end
    end

    -- Solve 2-bone First-Person Arm IK after weapon sub-parts update (outside OFFSET_CACHE)
    local arms = model:FindFirstChild("FirstPersonArms")
    if arms ~= nil and arms:IsA("Folder") then
        local leftGrip = model:FindFirstChild("LeftGrip")
        local rightGrip = model:FindFirstChild("RightGrip")
        local leftLocal = if leftGrip ~= nil and leftGrip:IsA("BasePart")
            then targetCf:PointToObjectSpace(leftGrip.Position)
            else Vector3.new(-0.08, -0.10, -0.60)
        local rightLocal = if rightGrip ~= nil and rightGrip:IsA("BasePart")
            then targetCf:PointToObjectSpace(rightGrip.Position)
            else Vector3.new(0, -0.22, 0.26)
        WeaponModelSpecs.PoseFirstPersonArms(arms, targetCf, leftLocal, rightLocal, pitchRad)
    end
end

function WeaponModels.GetMuzzleWorldPosition(model: Model): Vector3?
    local muzzle = model:FindFirstChild("Muzzle")
    if muzzle ~= nil and muzzle:IsA("BasePart") then
        return muzzle.Position
    end
    return nil
end

function WeaponModels.GetSightAnchorOffset(model: Model): CFrame
    local sight = model:FindFirstChild("SightAnchor")
    if sight ~= nil and sight:IsA("BasePart") then
        local off = sight:GetAttribute("LocalOffset")
        if typeof(off) == "CFrame" then
            return off
        end
    end
    local attr = model:GetAttribute("SightAnchor")
    if typeof(attr) == "CFrame" then
        return attr
    end
    return CFrame.new(0, 0.28, -0.10)
end

function WeaponModels.GetEjectPortWorldCFrame(model: Model): CFrame?
    local eject = model:FindFirstChild("EjectPort")
    if eject ~= nil and eject:IsA("BasePart") then
        return eject.CFrame
    end
    return nil
end

return table.freeze(WeaponModels)
