--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

export type EventName =
    | "QueueJoin"
    | "QueueLeave"
    | "QueueState"
    | "MatchState"
    | "MapVoteSubmit"
    | "MapVoteState"
    | "RankedBanSubmit"
    | "RankedBanState"
    | "LoadoutSubmit"
    | "LoadoutState"
    | "EquipSlot"
    | "WeaponFire"
    | "WeaponAltFire"
    | "WeaponReload"
    | "WeaponFx"
    | "ProjectileSpawn"
    | "ProjectileImpact"
    | "DamageFeedback"
    | "KillfeedEvent"
    | "StatusEffect"
    | "AbilityEffect"
    | "MovementAction"
    | "ThirdPersonSync"
    | "ProfileSync"
    | "UnlockWeapon"
    | "ShopAction"
    | "CosmeticEquip"
    | "TaskContractAction"
    | "SettingsUpdate"
    | "RangeAction"
    | "RoundBanner"
    | "StreakAnnouncement"
    | "EmotePlay"
    | "SpectateUpdate"

local FOLDER_NAME = "Remotes"

local EVENT_NAMES: { EventName } = table.freeze({
    "QueueJoin" :: EventName,
    "QueueLeave",
    "QueueState",
    "MatchState",
    "MapVoteSubmit",
    "MapVoteState",
    "RankedBanSubmit",
    "RankedBanState",
    "LoadoutSubmit",
    "LoadoutState",
    "EquipSlot",
    "WeaponFire",
    "WeaponAltFire",
    "WeaponReload",
    "WeaponFx",
    "ProjectileSpawn",
    "ProjectileImpact",
    "DamageFeedback",
    "KillfeedEvent",
    "StatusEffect",
    "AbilityEffect",
    "MovementAction",
    "ThirdPersonSync",
    "ProfileSync",
    "UnlockWeapon",
    "ShopAction",
    "CosmeticEquip",
    "TaskContractAction",
    "SettingsUpdate",
    "RangeAction",
    "RoundBanner",
    "StreakAnnouncement",
    "EmotePlay",
    "SpectateUpdate",
})

local Remotes = {}
Remotes.EventNames = EVENT_NAMES

local cachedFolder: Folder? = nil
local cachedEvents: { [string]: RemoteEvent? } = {}

local function getOrCreateFolder(): Folder
    if cachedFolder ~= nil and cachedFolder.Parent ~= nil then
        return cachedFolder
    end

    if RunService:IsServer() then
        local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
        if existing ~= nil and existing:IsA("Folder") then
            cachedFolder = existing
            return existing
        end
        local folder = Instance.new("Folder")
        folder.Name = FOLDER_NAME
        folder.Parent = ReplicatedStorage
        cachedFolder = folder
        return folder
    end

    local waited = ReplicatedStorage:WaitForChild(FOLDER_NAME, 10)
    if waited == nil or not waited:IsA("Folder") then
        error("Remotes folder failed to replicate within 10 seconds")
    end
    cachedFolder = waited
    return waited
end

function Remotes.EnsureAll(): ()
    if not RunService:IsServer() then
        return
    end
    local folder = getOrCreateFolder()
    for _, eventName in EVENT_NAMES do
        local existing = folder:FindFirstChild(eventName)
        if existing ~= nil and existing:IsA("RemoteEvent") then
            cachedEvents[eventName] = existing
        else
            local remote = Instance.new("RemoteEvent")
            remote.Name = eventName
            remote.Parent = folder
            cachedEvents[eventName] = remote
        end
    end
end

function Remotes.Get(name: EventName): RemoteEvent
    local cached = cachedEvents[name]
    if cached ~= nil and cached.Parent ~= nil then
        return cached
    end

    local folder = getOrCreateFolder()
    if RunService:IsServer() then
        local found = folder:FindFirstChild(name)
        if found ~= nil and found:IsA("RemoteEvent") then
            cachedEvents[name] = found
            return found
        end
        local created = Instance.new("RemoteEvent")
        created.Name = name
        created.Parent = folder
        cachedEvents[name] = created
        return created
    end

    local waited = folder:WaitForChild(name, 10)
    if waited == nil or not waited:IsA("RemoteEvent") then
        error(`RemoteEvent '{name}' failed to replicate within 10 seconds`)
    end
    cachedEvents[name] = waited
    return waited
end

function Remotes.IsValidName(name: string): boolean
    for _, eventName in EVENT_NAMES do
        if eventName == name then
            return true
        end
    end
    return false
end

return table.freeze(Remotes)
