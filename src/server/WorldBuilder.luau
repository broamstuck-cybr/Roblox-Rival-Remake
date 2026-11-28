--!strict

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local ArchKit = require("./ArchKit")
local LobbyBuilder = require("./Maps/LobbyBuilder")
local MapRegistry = require("../ReplicatedStorage/Shared/MapRegistry")
local MapsArenaAndRange = require("./Maps/MapsArenaAndRange")
local MapsClassicAndWater = require("./Maps/MapsClassicAndWater")
local MapsHazardAndCqb = require("./Maps/MapsHazardAndCqb")
local MapsUrbanAndPort = require("./Maps/MapsUrbanAndPort")

export type ExportedWorldData = ArchKit.ExportedWorldData
export type WorldData = ArchKit.WorldData

local EFFECT_NAMES = {
    atmosphere = "RivalsAtmosphere",
    bloom = "RivalsBloom",
    colorCorrection = "RivalsColorCorrection",
}

local cachedEffects: ArchKit.LightingEffectsRef = {
    atmosphere = nil,
    bloom = nil,
    colorCorrection = nil,
}

local WorldBuilder = {}

local function ensureLightingEffects(): ArchKit.LightingEffectsRef
    pcall(function()
        Lighting.Technology = Enum.Technology.Future
    end)
    Lighting.GlobalShadows = true
    Lighting.EnvironmentDiffuseScale = 0.72
    Lighting.EnvironmentSpecularScale = 0.85
    Lighting.ShadowSoftness = 0.25

    for _, effectName in { EFFECT_NAMES.atmosphere, EFFECT_NAMES.bloom, EFFECT_NAMES.colorCorrection } do
        local old = Lighting:FindFirstChild(effectName)
        if old ~= nil then
            old:Destroy()
        end
    end

    local atmo = Instance.new("Atmosphere")
    atmo.Name = EFFECT_NAMES.atmosphere
    atmo.Offset = 0.14
    atmo.Color = Color3.fromRGB(205, 224, 246)
    atmo.Decay = Color3.fromRGB(108, 128, 158)
    atmo.Glare = 0.12
    atmo.Haze = 0.45
    atmo.Parent = Lighting

    local bloom = Instance.new("BloomEffect")
    bloom.Name = EFFECT_NAMES.bloom
    bloom.Size = 18
    bloom.Threshold = 1.32
    bloom.Parent = Lighting

    local cc = Instance.new("ColorCorrectionEffect")
    cc.Name = EFFECT_NAMES.colorCorrection
    cc.Brightness = 0.02
    cc.Contrast = 0.08
    cc.Saturation = 0.06
    cc.TintColor = Color3.fromRGB(255, 255, 255)
    cc.Parent = Lighting

    cachedEffects = {
        atmosphere = atmo,
        bloom = bloom,
        colorCorrection = cc,
    }
    return cachedEffects
end

local function applyLightingTable(l: MapRegistry.MapLighting, mapId: string?): ()
    if cachedEffects.atmosphere == nil or cachedEffects.atmosphere.Parent == nil then
        ensureLightingEffects()
    end

    Lighting.ClockTime = l.ClockTime
    Lighting.Brightness = l.Brightness
    Lighting.Ambient = l.Ambient
    Lighting.OutdoorAmbient = l.OutdoorAmbient
    Lighting.FogEnd = l.FogEnd
    Lighting.ColorShift_Top = l.ColorShift_Top

    if mapId == "backrooms" then
        Lighting.FogColor = Color3.fromRGB(95, 88, 56)
    elseif mapId == "onyx" then
        Lighting.FogColor = Color3.fromRGB(42, 18, 14)
    else
        Lighting.FogColor = Color3.fromRGB(192, 206, 224)
    end

    if cachedEffects.atmosphere ~= nil then
        cachedEffects.atmosphere.Density = l.AtmosphereDensity
        if mapId == "backrooms" then
            cachedEffects.atmosphere.Color = Color3.fromRGB(185, 174, 108)
            cachedEffects.atmosphere.Haze = 1.4
        elseif mapId == "onyx" then
            cachedEffects.atmosphere.Color = Color3.fromRGB(156, 72, 42)
            cachedEffects.atmosphere.Haze = 1.1
        else
            cachedEffects.atmosphere.Color = Color3.fromRGB(205, 224, 246)
            cachedEffects.atmosphere.Haze = 0.45
        end
    end

    if cachedEffects.bloom ~= nil then
        cachedEffects.bloom.Intensity = l.BloomIntensity
    end

    if cachedEffects.colorCorrection ~= nil then
        if mapId == "backrooms" then
            cachedEffects.colorCorrection.TintColor = Color3.fromRGB(246, 238, 198)
            cachedEffects.colorCorrection.Contrast = 0.14
        elseif mapId == "onyx" then
            cachedEffects.colorCorrection.TintColor = Color3.fromRGB(255, 222, 205)
            cachedEffects.colorCorrection.Contrast = 0.16
        else
            cachedEffects.colorCorrection.TintColor = Color3.fromRGB(255, 255, 255)
            cachedEffects.colorCorrection.Contrast = 0.08
        end
    end
end

function WorldBuilder.ApplyLobbyLighting(): ()
    applyLightingTable(MapRegistry.Lobby.lighting, "lobby")
end

function WorldBuilder.ApplyMapLighting(mapId: string): ()
    local def = MapRegistry.Get(mapId)
    if def ~= nil then
        applyLightingTable(def.lighting, def.id)
    else
        WorldBuilder.ApplyLobbyLighting()
    end
end

function WorldBuilder.BuildAll(): ArchKit.ExportedWorldData
    local existing = Workspace:FindFirstChild("RivalsWorld")
    if existing ~= nil then
        existing:Destroy()
    end

    local effects = ensureLightingEffects()
    WorldBuilder.ApplyLobbyLighting()

    local world = Instance.new("Folder")
    world.Name = "RivalsWorld"
    world.Parent = Workspace

    local data = LobbyBuilder.Build(world)
    data.lightingEffects = effects

    for _, mapDef in MapRegistry.AllArenas do
        local built = MapsArenaAndRange.Build(world, mapDef)
            or MapsUrbanAndPort.Build(world, mapDef)
            or MapsClassicAndWater.Build(world, mapDef)
            or MapsHazardAndCqb.Build(world, mapDef)
        if built ~= nil then
            data.arenas[mapDef.id] = built
        end
    end

    return data
end

return table.freeze(WorldBuilder)
