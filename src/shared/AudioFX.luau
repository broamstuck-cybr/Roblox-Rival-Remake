--!strict
local SoundService = game:GetService("SoundService")

export type CueName =
    | "WeaponFire"
    | "HitmarkerBody"
    | "HitmarkerCrit"
    | "KillConfirm"
    | "HeadshotKill"
    | "Reload"
    | "DryFire"
    | "Slide"
    | "Jump"
    | "DoubleJump"
    | "KatanaDeflect"
    | "ShieldBlock"
    | "Explosion"
    | "Flashbang"
    | "Freeze"
    | "WarHorn"
    | "Grappler"
    | "Warpstone"
    | "ShopPurchase"
    | "RoundStart"
    | "MatchPoint"
    | "SuddenDeath"
    | "Victory"
    | "Defeat"

export type CueSpec = {
    name: CueName,
    volume: number,
    playbackSpeed: number,
    pitchJitter: number,
    soundId: string,
}

local AudioFX = {}

local function cue(c: CueSpec): CueSpec
    return table.freeze(c)
end

-- WHY: Only verified modern Roblox bundled sounds + public ProSoundEffects audio IDs
AudioFX.Cues = table.freeze({
    WeaponFire = cue({ name = "WeaponFire", volume = 0.48, playbackSpeed = 1.12, pitchJitter = 0.08, soundId = "rbxassetid://9125402735" }),
    HitmarkerBody = cue({ name = "HitmarkerBody", volume = 0.58, playbackSpeed = 1.45, pitchJitter = 0.04, soundId = "rbxasset://sounds/volume_slider.ogg" }),
    HitmarkerCrit = cue({ name = "HitmarkerCrit", volume = 0.72, playbackSpeed = 1.72, pitchJitter = 0.03, soundId = "rbxassetid://9119713951" }),
    KillConfirm = cue({ name = "KillConfirm", volume = 0.75, playbackSpeed = 1.15, pitchJitter = 0.02, soundId = "rbxassetid://9119713951" }),
    HeadshotKill = cue({ name = "HeadshotKill", volume = 0.85, playbackSpeed = 1.45, pitchJitter = 0.02, soundId = "rbxassetid://9119713951" }),
    Reload = cue({ name = "Reload", volume = 0.40, playbackSpeed = 0.92, pitchJitter = 0.04, soundId = "rbxassetid://9119713951" }),
    DryFire = cue({ name = "DryFire", volume = 0.35, playbackSpeed = 1.85, pitchJitter = 0.03, soundId = "rbxasset://sounds/volume_slider.ogg" }),
    Slide = cue({ name = "Slide", volume = 0.34, playbackSpeed = 0.78, pitchJitter = 0.05, soundId = "rbxasset://sounds/action_footsteps_plastic.mp3" }),
    Jump = cue({ name = "Jump", volume = 0.35, playbackSpeed = 1.10, pitchJitter = 0.04, soundId = "rbxasset://sounds/action_jump.mp3" }),
    DoubleJump = cue({ name = "DoubleJump", volume = 0.45, playbackSpeed = 1.35, pitchJitter = 0.04, soundId = "rbxasset://sounds/action_jump.mp3" }),
    KatanaDeflect = cue({ name = "KatanaDeflect", volume = 0.70, playbackSpeed = 1.65, pitchJitter = 0.06, soundId = "rbxassetid://9119713951" }),
    ShieldBlock = cue({ name = "ShieldBlock", volume = 0.60, playbackSpeed = 0.82, pitchJitter = 0.05, soundId = "rbxasset://sounds/action_jump_land.mp3" }),
    Explosion = cue({ name = "Explosion", volume = 0.75, playbackSpeed = 0.88, pitchJitter = 0.05, soundId = "rbxasset://sounds/impact_explosion_03.mp3" }),
    Flashbang = cue({ name = "Flashbang", volume = 0.78, playbackSpeed = 1.75, pitchJitter = 0.02, soundId = "rbxassetid://9119713951" }),
    Freeze = cue({ name = "Freeze", volume = 0.65, playbackSpeed = 1.40, pitchJitter = 0.03, soundId = "rbxasset://sounds/impact_water.mp3" }),
    WarHorn = cue({ name = "WarHorn", volume = 0.75, playbackSpeed = 0.72, pitchJitter = 0.02, soundId = "rbxassetid://9119713951" }),
    Grappler = cue({ name = "Grappler", volume = 0.55, playbackSpeed = 1.32, pitchJitter = 0.04, soundId = "rbxassetid://9119713951" }),
    Warpstone = cue({ name = "Warpstone", volume = 0.65, playbackSpeed = 1.55, pitchJitter = 0.04, soundId = "rbxassetid://9119713951" }),
    ShopPurchase = cue({ name = "ShopPurchase", volume = 0.60, playbackSpeed = 1.15, pitchJitter = 0.0, soundId = "rbxassetid://9119713951" }),
    RoundStart = cue({ name = "RoundStart", volume = 0.65, playbackSpeed = 1.05, pitchJitter = 0.0, soundId = "rbxassetid://9119713951" }),
    MatchPoint = cue({ name = "MatchPoint", volume = 0.75, playbackSpeed = 0.88, pitchJitter = 0.0, soundId = "rbxassetid://9125402735" }),
    SuddenDeath = cue({ name = "SuddenDeath", volume = 0.85, playbackSpeed = 0.72, pitchJitter = 0.0, soundId = "rbxassetid://9125402735" }),
    Victory = cue({ name = "Victory", volume = 0.80, playbackSpeed = 1.25, pitchJitter = 0.0, soundId = "rbxassetid://9119713951" }),
    Defeat = cue({ name = "Defeat", volume = 0.70, playbackSpeed = 0.70, pitchJitter = 0.0, soundId = "rbxassetid://9125402735" }),
} :: { [CueName]: CueSpec })

function AudioFX.GetWeaponFirePitch(weaponId: string): number
    if weaponId == "sniper" or weaponId == "glass_cannon" then
        return 0.62
    elseif weaponId == "shotgun" or weaponId == "shorty" or weaponId == "rpg" or weaponId == "grenade_launcher" then
        return 0.74
    elseif weaponId == "revolver" or weaponId == "gunblade" then
        return 0.85
    elseif weaponId == "uzi" or weaponId == "wildcat" or weaponId == "minigun" or weaponId == "energy_pistols" then
        return 1.32
    elseif weaponId == "bow" or weaponId == "crossbow" or weaponId == "daggers" or weaponId == "slingshot" then
        return 1.18
    elseif weaponId == "energy_rifle" or weaponId == "freeze_ray" or weaponId == "exogun" then
        return 1.45
    end
    return 1.0
end

function AudioFX.PlayLocal(cueName: CueName, volumeScale: number?, pitchScale: number?): ()
    local spec = AudioFX.Cues[cueName]
    if spec == nil then
        return
    end
    local s = Instance.new("Sound")
    s.SoundId = spec.soundId
    s.Volume = spec.volume * (volumeScale or 1)
    local jitter = if spec.pitchJitter > 0 then (math.random() * 2 - 1) * spec.pitchJitter else 0
    s.PlaybackSpeed = math.max(0.25, spec.playbackSpeed * (pitchScale or 1) + jitter)
    s.Parent = SoundService
    pcall(function()
        s:Play()
    end)
    task.delay(2.5, function()
        if s.Parent ~= nil then
            s:Destroy()
        end
    end)
end

return table.freeze(AudioFX)
