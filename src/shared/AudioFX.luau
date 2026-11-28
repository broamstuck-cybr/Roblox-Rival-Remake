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

-- Safe Roblox standard system sound IDs + zero broken external assumptions
AudioFX.Cues = table.freeze({
    WeaponFire = cue({ name = "WeaponFire", volume = 0.45, playbackSpeed = 1.15, pitchJitter = 0.08, soundId = "rbxasset://sounds/electronicpingshort.wav" }),
    HitmarkerBody = cue({ name = "HitmarkerBody", volume = 0.55, playbackSpeed = 1.45, pitchJitter = 0.04, soundId = "rbxasset://sounds/clickfast.wav" }),
    HitmarkerCrit = cue({ name = "HitmarkerCrit", volume = 0.70, playbackSpeed = 1.85, pitchJitter = 0.03, soundId = "rbxasset://sounds/clickfast.wav" }),
    KillConfirm = cue({ name = "KillConfirm", volume = 0.75, playbackSpeed = 1.20, pitchJitter = 0.02, soundId = "rbxasset://sounds/electronicpingshort.wav" }),
    HeadshotKill = cue({ name = "HeadshotKill", volume = 0.85, playbackSpeed = 1.50, pitchJitter = 0.02, soundId = "rbxasset://sounds/electronicpingshort.wav" }),
    Reload = cue({ name = "Reload", volume = 0.40, playbackSpeed = 0.90, pitchJitter = 0.04, soundId = "rbxasset://sounds/clickfast.wav" }),
    DryFire = cue({ name = "DryFire", volume = 0.35, playbackSpeed = 0.70, pitchJitter = 0.03, soundId = "rbxasset://sounds/clickfast.wav" }),
    Slide = cue({ name = "Slide", volume = 0.30, playbackSpeed = 0.80, pitchJitter = 0.05, soundId = "rbxasset://sounds/action_footsteps_plastic.mp3" }),
    Jump = cue({ name = "Jump", volume = 0.35, playbackSpeed = 1.10, pitchJitter = 0.04, soundId = "rbxasset://sounds/action_jump.mp3" }),
    DoubleJump = cue({ name = "DoubleJump", volume = 0.45, playbackSpeed = 1.35, pitchJitter = 0.04, soundId = "rbxasset://sounds/action_jump.mp3" }),
    KatanaDeflect = cue({ name = "KatanaDeflect", volume = 0.70, playbackSpeed = 1.65, pitchJitter = 0.06, soundId = "rbxasset://sounds/metal-clang.mp3" }),
    ShieldBlock = cue({ name = "ShieldBlock", volume = 0.60, playbackSpeed = 0.95, pitchJitter = 0.05, soundId = "rbxasset://sounds/metal-clang.mp3" }),
    Explosion = cue({ name = "Explosion", volume = 0.75, playbackSpeed = 0.95, pitchJitter = 0.05, soundId = "rbxasset://sounds/collide.mp3" }),
    Flashbang = cue({ name = "Flashbang", volume = 0.80, playbackSpeed = 1.40, pitchJitter = 0.02, soundId = "rbxasset://sounds/electronicpingshort.wav" }),
    Freeze = cue({ name = "Freeze", volume = 0.65, playbackSpeed = 1.25, pitchJitter = 0.03, soundId = "rbxasset://sounds/glassbreak.wav" }),
    WarHorn = cue({ name = "WarHorn", volume = 0.75, playbackSpeed = 0.85, pitchJitter = 0.02, soundId = "rbxasset://sounds/electronicpingshort.wav" }),
    Grappler = cue({ name = "Grappler", volume = 0.55, playbackSpeed = 1.30, pitchJitter = 0.04, soundId = "rbxasset://sounds/switch.wav" }),
    Warpstone = cue({ name = "Warpstone", volume = 0.65, playbackSpeed = 1.60, pitchJitter = 0.04, soundId = "rbxasset://sounds/electronicpingshort.wav" }),
    ShopPurchase = cue({ name = "ShopPurchase", volume = 0.60, playbackSpeed = 1.15, pitchJitter = 0.0, soundId = "rbxasset://sounds/electronicpingshort.wav" }),
    RoundStart = cue({ name = "RoundStart", volume = 0.65, playbackSpeed = 1.05, pitchJitter = 0.0, soundId = "rbxasset://sounds/electronicpingshort.wav" }),
    MatchPoint = cue({ name = "MatchPoint", volume = 0.75, playbackSpeed = 0.90, pitchJitter = 0.0, soundId = "rbxasset://sounds/electronicpingshort.wav" }),
    SuddenDeath = cue({ name = "SuddenDeath", volume = 0.85, playbackSpeed = 0.75, pitchJitter = 0.0, soundId = "rbxasset://sounds/electronicpingshort.wav" }),
    Victory = cue({ name = "Victory", volume = 0.80, playbackSpeed = 1.25, pitchJitter = 0.0, soundId = "rbxasset://sounds/electronicpingshort.wav" }),
    Defeat = cue({ name = "Defeat", volume = 0.70, playbackSpeed = 0.70, pitchJitter = 0.0, soundId = "rbxasset://sounds/electronicpingshort.wav" }),
} :: { [CueName]: CueSpec })

function AudioFX.PlayLocal(cueName: CueName, volumeScale: number?): ()
    local spec = AudioFX.Cues[cueName]
    if spec == nil then
        return
    end
    local s = Instance.new("Sound")
    s.SoundId = spec.soundId
    s.Volume = spec.volume * (volumeScale or 1)
    local jitter = if spec.pitchJitter > 0 then (math.random() * 2 - 1) * spec.pitchJitter else 0
    s.PlaybackSpeed = math.max(0.25, spec.playbackSpeed + jitter)
    s.Parent = SoundService
    s:Play()
    task.delay(2.5, function()
        if s.Parent ~= nil then
            s:Destroy()
        end
    end)
end

return table.freeze(AudioFX)
