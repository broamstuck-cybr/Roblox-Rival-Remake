--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioFX = require(Shared:WaitForChild("AudioFX"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Localization = require(Shared:WaitForChild("Localization"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local ClientState = require(script.Parent:WaitForChild("ClientState"))
local CrosshairHitmarkerUI = require(script.Parent:WaitForChild("UI"):WaitForChild("CrosshairHitmarkerUI"))
local KeybindController = require(script.Parent:WaitForChild("KeybindController"))
local MatchHUDUI = require(script.Parent:WaitForChild("UI"):WaitForChild("MatchHUDUI"))
local MenusUI = require(script.Parent:WaitForChild("UI"):WaitForChild("MenusUI"))
local SniperScopeUI = require(script.Parent:WaitForChild("UI"):WaitForChild("SniperScopeUI"))
local VFXController = require(script.Parent:WaitForChild("VFXController"))
local ViewmodelAnimator = require(script.Parent:WaitForChild("ViewmodelAnimator"))
local ViewmodelController = require(script.Parent:WaitForChild("ViewmodelController"))

local HUDController = {}

local localPlayer = Players.LocalPlayer
local initialized = false
local prevHealth = 150
local nextTrashScanAt = 0

local function syncHealthState(hum: Humanoid): ()
    if ClientState.Match.modeId == "shield_surge" then
        ClientState.MaxHealth = GameConfig.SHIELD_SURGE_BASE_HP
        ClientState.Match.maxShieldHp = GameConfig.SHIELD_SURGE_SHIELD_HP
        ClientState.Match.shieldHp = math.max(0, hum.Health - GameConfig.SHIELD_SURGE_BASE_HP)
        ClientState.CurrentHealth = math.min(hum.Health, GameConfig.SHIELD_SURGE_BASE_HP)
    else
        ClientState.MaxHealth = hum.MaxHealth
        ClientState.Match.maxShieldHp = 0
        ClientState.Match.shieldHp = 0
        ClientState.CurrentHealth = hum.Health
    end
end

local function bindHealthTracker(character: Model): ()
    local hum = character:FindFirstChildOfClass("Humanoid")
    if hum == nil then
        local waited = character:WaitForChild("Humanoid", 5)
        if waited ~= nil and waited:IsA("Humanoid") then
            hum = waited
        end
    end
    if hum == nil then
        return
    end
    syncHealthState(hum)
    prevHealth = hum.Health
    hum.HealthChanged:Connect(function(newHp: number)
        if newHp < prevHealth then
            VFXController.TriggerDamageVignette()
        end
        prevHealth = newHp
        syncHealthState(hum)
    end)
end

function HUDController.Init(): ()
    if initialized then
        return
    end
    initialized = true

    local playerGui = localPlayer:WaitForChild("PlayerGui", 10)
    if playerGui == nil or not playerGui:IsA("PlayerGui") then
        return
    end

    -- Disable default Roblox Backpack & Health CoreGui so custom RIVALS 4-slot hotbar & HP bar never collide
    task.spawn(function()
        for _ = 1, 10 do
            local okBp = pcall(function()
                StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
            end)
            local okHp = pcall(function()
                StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
            end)
            if okBp and okHp then
                break
            end
            task.wait(0.25)
        end
    end)

    -- Full-viewport ScreenGui (IgnoreGuiInset = true) for exact screen-center Reticle, Sniper Scope & Vignettes
    local overlayGui = Instance.new("ScreenGui")
    overlayGui.Name = "RivalsOverlayFX"
    overlayGui.IgnoreGuiInset = true
    overlayGui.ResetOnSpawn = false
    overlayGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    overlayGui.DisplayOrder = 4
    overlayGui.Parent = playerGui

    -- Topbar-safe ScreenGui (IgnoreGuiInset = false) so top HUD strips never overlap Roblox's 58px Topbar
    local gui = Instance.new("ScreenGui")
    gui.Name = "RivalsMainHUD"
    gui.IgnoreGuiInset = false
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 6
    gui.Parent = playerGui

    SniperScopeUI.Mount(overlayGui)
    CrosshairHitmarkerUI.Mount(overlayGui)
    VFXController.MountScreenOverlays(overlayGui)
    MatchHUDUI.Mount(gui)
    MenusUI.Mount(gui)

    MatchHUDUI.OnOpenMenu(function(menuName: string)
        MenusUI.Toggle(menuName)
    end)

    ViewmodelController.OnThirdPersonBlocked(function()
        local msg = Localization.Get("RANKED_LOCKED_3P", ClientState.Profile.settings.language)
        MatchHUDUI.ShowBanner("RANKED", msg, "#9333EA", 2.0)
    end)

    if localPlayer.Character ~= nil then
        task.spawn(bindHealthTracker, localPlayer.Character)
    end
    localPlayer.CharacterAdded:Connect(function(char: Model)
        task.spawn(bindHealthTracker, char)
    end)

    -- Input shortcuts: M (Menu), Esc/Tab
    KeybindController.OnAction("Scoreboard", function(pressed: boolean)
        ClientState.IsScoreboardOpen = pressed
    end)

    KeybindController.OnAction("Emote", function(pressed: boolean)
        if not pressed or ClientState.IsMenuOpen then
            return
        end
        local emoteId = ClientState.Profile.equippedEmotes[1] or "shoulder_brush"
        Remotes.Get("EmotePlay"):FireServer(emoteId)
    end)

    KeybindController.OnAction("LastWeapon", function(pressed: boolean)
        if pressed and not ClientState.IsMenuOpen and ClientState.RangeTrashPromptVisible then
            MenusUI.OpenWeaponsTrial()
        end
    end)

    KeybindController.OnAction("Interact", function(pressed: boolean)
        if pressed and not ClientState.IsMenuOpen and ClientState.RangeTrashPromptVisible then
            MenusUI.OpenWeaponsTrial()
        end
    end)

    UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
        if gameProcessed then
            return
        end
        if input.KeyCode == Enum.KeyCode.M or input.KeyCode == Enum.KeyCode.LeftAlt then
            MenusUI.Toggle("Play")
        elseif input.KeyCode == Enum.KeyCode.Escape and ClientState.IsMenuOpen then
            MenusUI.Close()
        end
    end)

    -- Remote Listeners
    Remotes.Get("ProfileSync").OnClientEvent:Connect(function(raw: unknown)
        ClientState.ApplyProfileSync(raw)
        MenusUI.Refresh()
    end)

    Remotes.Get("LoadoutState").OnClientEvent:Connect(function(raw: unknown)
        ClientState.ApplyLoadoutState(raw)
        MenusUI.RefreshPhaseOverlay()
        MenusUI.Refresh()
    end)

    Remotes.Get("MatchState").OnClientEvent:Connect(function(raw: unknown)
        ClientState.ApplyMatchState(raw)
        MenusUI.RefreshPhaseOverlay()
        if (ClientState.Match.phase == "Combat" or ClientState.Match.phase == "RoundCountdown") and ClientState.IsMenuOpen then
            MenusUI.Close()
        end
    end)

    Remotes.Get("QueueState").OnClientEvent:Connect(function(raw: unknown)
        if typeof(raw) == "table" then
            local d = raw :: { currentQueue: unknown, counts: unknown }
            ClientState.Queue.currentQueue = if typeof(d.currentQueue) == "string" then d.currentQueue else nil
            ClientState.Queue.counts = if typeof(d.counts) == "table" then d.counts :: { [string]: number } else {}
        end
    end)

    Remotes.Get("MapVoteState").OnClientEvent:Connect(function(raw: unknown)
        if typeof(raw) == "table" then
            local d = raw :: { candidates: unknown, counts: unknown, chosenMap: unknown }
            ClientState.MapVote.candidates = if typeof(d.candidates) == "table" then d.candidates :: { string } else {}
            ClientState.MapVote.counts = if typeof(d.counts) == "table" then d.counts :: { [string]: number } else {}
            ClientState.MapVote.chosenMap = if typeof(d.chosenMap) == "string" then d.chosenMap else nil
            MenusUI.RefreshPhaseOverlay()
        end
    end)

    Remotes.Get("RankedBanState").OnClientEvent:Connect(function(raw: unknown)
        if typeof(raw) == "table" then
            local d = raw :: { proposedMaps: unknown, bannedMaps: unknown, bannedWeapons: unknown, activeTeam: unknown, phaseEndsAt: unknown }
            ClientState.RankedBan.proposedMaps = if typeof(d.proposedMaps) == "table" then d.proposedMaps :: { string } else {}
            ClientState.RankedBan.bannedMaps = if typeof(d.bannedMaps) == "table" then d.bannedMaps :: { string } else {}
            ClientState.RankedBan.bannedWeapons = if typeof(d.bannedWeapons) == "table" then d.bannedWeapons :: { [string]: boolean } else {}
            ClientState.RankedBan.activeTeam = if typeof(d.activeTeam) == "number" then d.activeTeam else 1
            ClientState.RankedBan.phaseEndsAt = if typeof(d.phaseEndsAt) == "number" then d.phaseEndsAt else 0
            MenusUI.RefreshPhaseOverlay()
        end
    end)

    Remotes.Get("SpectateUpdate").OnClientEvent:Connect(function(raw: unknown)
        if typeof(raw) == "table" then
            local d = raw :: { active: unknown, targetUserId: unknown, mode: unknown }
            ClientState.Spectate.active = d.active == true
            ClientState.Spectate.targetUserId = if typeof(d.targetUserId) == "number" then d.targetUserId else nil
            ClientState.Spectate.mode = if typeof(d.mode) == "string" then d.mode else nil
        end
    end)

    Remotes.Get("DamageFeedback").OnClientEvent:Connect(function(
        _rawVictimId: unknown,
        rawDamage: unknown,
        rawIsHs: unknown,
        rawKilled: unknown,
        _rawHitPos: unknown,
        _rawWeaponId: unknown,
        rawFlag: unknown
    )
        if rawFlag == "KatanaDeflect" or rawFlag == "RiotShield" then
            return
        end
        if typeof(rawDamage) == "number" and rawDamage > 0 then
            local isCrit = rawIsHs == true
            local isKill = rawKilled == true
            CrosshairHitmarkerUI.TriggerHitmarker(isCrit, isKill)
            if isKill then
                AudioFX.PlayLocal(if isCrit then "HeadshotKill" else "KillConfirm", 0.9)
            else
                AudioFX.PlayLocal(if isCrit then "HitmarkerCrit" else "HitmarkerBody", 0.85)
            end
        end
    end)

    Remotes.Get("KillfeedEvent").OnClientEvent:Connect(function(raw: unknown)
        if typeof(raw) ~= "table" then
            return
        end
        local d = raw :: { [string]: unknown }
        table.insert(ClientState.Killfeed, {
            killerUserId = if typeof(d.killerUserId) == "number" then d.killerUserId else 0,
            killerName = if typeof(d.killerName) == "string" then d.killerName else "Player",
            victimUserId = if typeof(d.victimUserId) == "number" then d.victimUserId else 0,
            victimName = if typeof(d.victimName) == "string" then d.victimName else "Player",
            weaponId = if typeof(d.weaponId) == "string" then d.weaponId else "assault_rifle",
            isHeadshot = d.isHeadshot == true,
            isWallbang = d.isWallbang == true,
            isAssist = d.isAssist == true,
            createdAt = os.clock(),
        })
        while #ClientState.Killfeed > 8 do
            table.remove(ClientState.Killfeed, 1)
        end
        MatchHUDUI.RefreshKillfeed()
    end)

    Remotes.Get("RoundBanner").OnClientEvent:Connect(function(raw: unknown)
        if typeof(raw) ~= "table" then
            return
        end
        local d = raw :: { title: unknown, subtitle: unknown, accentHex: unknown, durationSec: unknown }
        local title = if typeof(d.title) == "string" then d.title else ""
        MatchHUDUI.ShowBanner(
            title,
            if typeof(d.subtitle) == "string" then d.subtitle else "",
            if typeof(d.accentHex) == "string" then d.accentHex else nil,
            if typeof(d.durationSec) == "number" then d.durationSec else 3
        )
        if title == "FIGHT!" then
            AudioFX.PlayLocal("RoundStart", 0.9)
        elseif title == "MATCH POINT" then
            AudioFX.PlayLocal("MatchPoint", 0.9)
        elseif title == "SUDDEN DEATH" then
            AudioFX.PlayLocal("SuddenDeath", 0.95)
        elseif title == "VICTORY" then
            AudioFX.PlayLocal("Victory", 0.95)
        elseif title == "DEFEAT" then
            AudioFX.PlayLocal("Defeat", 0.85)
        end
    end)

    -- Request authoritative Profile + Loadout snapshot after all client remote listeners are connected
    Remotes.Get("RangeAction"):FireServer("RequestSync")

    Remotes.Get("StreakAnnouncement").OnClientEvent:Connect(function(rawMsg: unknown, rawHex: unknown)
        if typeof(rawMsg) == "string" then
            MatchHUDUI.ShowStreakAnnouncement(rawMsg, if typeof(rawHex) == "string" then rawHex else nil)
        end
    end)

    RunService.RenderStepped:Connect(function(dt: number)
        local spec = ClientState.GetEquippedSpec()
        local settings = ClientState.Profile.settings
        local adsAlpha = ViewmodelAnimator.GetAdsAlpha()
        local showScope = ClientState.IsCircularSniperScope(spec)
            and ClientState.IsAds
            and adsAlpha >= 0.65
            and not ClientState.IsThirdPerson
            and not ClientState.Spectate.active

        SniperScopeUI.SetVisible(showScope, settings)
        if showScope then
            -- Keep center reticle locked to real shot ray (zero artificial reticle offset while scoped)
            SniperScopeUI.SetSwayOffset(0, 0)
        end

        CrosshairHitmarkerUI.Update(
            dt,
            settings,
            ClientState.CurrentSpreadDeg,
            ClientState.IsAds,
            ClientState.IsInspecting,
            showScope,
            ClientState.SpecialChargeProgress
        )

        -- Throttled Shooting Range TrashCan proximity check
        local now = os.clock()
        if now >= nextTrashScanAt then
            nextTrashScanAt = now + 0.18
            local nearTrash = false
            if not ClientState.Match.active then
                local char = localPlayer.Character
                local root = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
                if root ~= nil and root:IsA("BasePart") then
                    for _, inst in CollectionService:GetTagged("LoadoutTrashCan") do
                        if inst:IsA("BasePart") and (inst.Position - root.Position).Magnitude <= 10.5 then
                            nearTrash = true
                            break
                        end
                    end
                end
            end
            ClientState.RangeTrashPromptVisible = nearTrash
        end

        MatchHUDUI.Update(dt)
    end)
end

return table.freeze(HUDController)
