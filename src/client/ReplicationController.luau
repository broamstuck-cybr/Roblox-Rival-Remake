--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local WeaponModels = require(Shared:WaitForChild("WeaponModels"))

local ClientState = require(script.Parent:WaitForChild("ClientState"))
local HUDTheme = require(script.Parent:WaitForChild("UI"):WaitForChild("HUDTheme"))

local HIGHLIGHT_NAME = "RivalsEnemyCombatHighlight"

local ReplicationController = {}

local localPlayer = Players.LocalPlayer
local initialized = false

local worldWeaponByPlayer: { [Player]: Model? } = {}
local worldWeaponIdByPlayer: { [Player]: string } = {}
local stowedShieldByPlayer: { [Player]: Model? } = {}
local combatHighlightExpiryByUserId: { [number]: number } = {}
local botHighlightExpiryByModel: { [Model]: number } = {}
local emoteEndByPlayer: { [Player]: { id: string, endsAt: number } } = {}

local function getAttachHand(character: Model): BasePart?
    local rightHand = character:FindFirstChild("RightHand")
    if rightHand ~= nil and rightHand:IsA("BasePart") then
        return rightHand
    end
    local rightArm = character:FindFirstChild("Right Arm")
    if rightArm ~= nil and rightArm:IsA("BasePart") then
        return rightArm
    end
    return nil
end

local function getAttachTorso(character: Model): BasePart?
    local upper = character:FindFirstChild("UpperTorso")
    if upper ~= nil and upper:IsA("BasePart") then
        return upper
    end
    local torso = character:FindFirstChild("Torso")
    if torso ~= nil and torso:IsA("BasePart") then
        return torso
    end
    return nil
end

local function clearPlayerWeapon(player: Player): ()
    local wm = worldWeaponByPlayer[player]
    if wm ~= nil then
        wm:Destroy()
        worldWeaponByPlayer[player] = nil
    end
    worldWeaponIdByPlayer[player] = nil

    local shield = stowedShieldByPlayer[player]
    if shield ~= nil then
        shield:Destroy()
        stowedShieldByPlayer[player] = nil
    end
end

local function equipWorldWeaponForPlayer(player: Player, weaponId: string): ()
    if player == localPlayer then
        return
    end
    local char = player.Character
    if char == nil then
        return
    end
    local prev = worldWeaponByPlayer[player]
    if worldWeaponIdByPlayer[player] == weaponId and prev ~= nil and prev.Parent == char then
        return
    end

    if prev ~= nil then
        prev:Destroy()
        worldWeaponByPlayer[player] = nil
    end

    local hand = getAttachHand(char)
    if hand == nil then
        return
    end

    local model = WeaponModels.BuildWorldModel(weaponId, nil, nil, nil)
    local handle = model.PrimaryPart
    if handle == nil then
        model:Destroy()
        return
    end
    local gripOffset = CFrame.new(0, -0.15, -0.25) * CFrame.Angles(math.rad(-90), 0, 0)
    model:PivotTo(hand.CFrame * gripOffset)
    local weld = Instance.new("WeldConstraint")
    weld.Part0 = hand
    weld.Part1 = handle
    weld.Parent = handle
    model.Parent = char

    worldWeaponByPlayer[player] = model
    worldWeaponIdByPlayer[player] = weaponId
end

local function ensureStowedRiotShield(player: Player, hasShieldEquipped: boolean): ()
    if player == localPlayer then
        return
    end
    local char = player.Character
    if char == nil then
        return
    end
    local existing = stowedShieldByPlayer[player]
    if hasShieldEquipped then
        if existing ~= nil and existing.Parent == char then
            return
        end
        local torso = getAttachTorso(char)
        if torso == nil then
            return
        end
        local shield = WeaponModels.BuildWorldModel("riot_shield", nil, nil, nil)
        local handle = shield.PrimaryPart
        if handle == nil then
            shield:Destroy()
            return
        end
        local stowAttr = shield:GetAttribute("BackStowOffset")
        local stowCf = if typeof(stowAttr) == "CFrame" then stowAttr else CFrame.new(0, 0.05, 0.72) * CFrame.Angles(0, math.rad(180), 0)
        shield:PivotTo(torso.CFrame * stowCf)
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = torso
        weld.Part1 = handle
        weld.Parent = handle
        shield.Parent = char
        stowedShieldByPlayer[player] = shield
    elseif existing ~= nil then
        existing:Destroy()
        stowedShieldByPlayer[player] = nil
    end
end

local function isEnemyPlayer(player: Player): boolean
    if player == localPlayer then
        return false
    end
    if not ClientState.Match.active then
        return false
    end
    local myTeam = ClientState.Match.localTeam
    local theirTeam = ClientState.Match.teams[tostring(player.UserId)]
    if theirTeam == nil then
        return false
    end
    return theirTeam ~= myTeam
end

local function applyRedHighlight(targetModel: Model, hitPulseActive: boolean, alwaysOnTop: boolean): ()
    local existing = targetModel:FindFirstChild(HIGHLIGHT_NAME)
    local hl: Highlight
    if existing ~= nil and existing:IsA("Highlight") then
        hl = existing
    else
        hl = Instance.new("Highlight")
        hl.Name = HIGHLIGHT_NAME
        hl.FillColor = HUDTheme.Tokens.color.enemyHighlightRed
        hl.OutlineColor = HUDTheme.Tokens.color.enemyHighlightRed
        hl.Parent = targetModel
    end
    hl.FillTransparency = if hitPulseActive then 0.68 else 0.88
    hl.OutlineTransparency = if hitPulseActive then 0.0 else 0.15
    hl.DepthMode = if alwaysOnTop then Enum.HighlightDepthMode.AlwaysOnTop else Enum.HighlightDepthMode.Occluded
    hl.Enabled = true
end

local function updateCharacterHighlight(player: Player, now: number): ()
    local char = player.Character
    if char == nil then
        return
    end
    local existing = char:FindFirstChild(HIGHLIGHT_NAME)
    local isEnemy = isEnemyPlayer(player)
    local inDuelPhase = ClientState.Match.phase == "Combat" or ClientState.Match.phase == "RoundCountdown"
    local hitPulse = (combatHighlightExpiryByUserId[player.UserId] or 0) > now
    local highlightActive = isEnemy and (inDuelPhase or hitPulse)

    if highlightActive then
        applyRedHighlight(char, hitPulse, ClientState.Match.isBeginner2v2)
    elseif existing ~= nil then
        existing:Destroy()
    end
end

local function updateDuelBotHighlights(now: number): ()
    local inDuelPhase = ClientState.Match.active and (ClientState.Match.phase == "Combat" or ClientState.Match.phase == "RoundCountdown")
    for _, inst in CollectionService:GetTagged("RivalsDuelBot") do
        if inst:IsA("Model") then
            local hum = inst:FindFirstChildOfClass("Humanoid")
            local alive = hum ~= nil and hum.Health > 0
            local hitPulse = (botHighlightExpiryByModel[inst] or 0) > now
            if inDuelPhase and alive then
                applyRedHighlight(inst, hitPulse, ClientState.Match.isBeginner2v2)
            else
                local existing = inst:FindFirstChild(HIGHLIGHT_NAME)
                if existing ~= nil then
                    existing:Destroy()
                end
            end
        end
    end
end

function ReplicationController.TriggerEnemyHighlight(userId: number, durationSec: number): ()
    combatHighlightExpiryByUserId[userId] = os.clock() + durationSec
end

local function triggerBotHighlightNear(hitPos: Vector3, durationSec: number): ()
    local bestModel: Model? = nil
    local bestDist = 9.0
    local function consider(model: Model): ()
        local hum = model:FindFirstChildOfClass("Humanoid")
        local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
        if hum ~= nil and root ~= nil and root:IsA("BasePart") then
            local dist = (root.Position - hitPos).Magnitude
            if dist < bestDist then
                bestDist = dist
                bestModel = model
            end
        end
    end
    for _, inst in CollectionService:GetTagged("RivalsDuelBot") do
        if inst:IsA("Model") then
            consider(inst)
        end
    end
    local world = Workspace:FindFirstChild("RivalsWorld")
    local lobby = if world ~= nil then world:FindFirstChild("RivalsLobby") else nil
    local range = if lobby ~= nil then lobby:FindFirstChild("ShootingRange") else nil
    if range ~= nil then
        for _, child in range:GetChildren() do
            if child:IsA("Model") then
                consider(child)
            end
        end
    end
    if bestModel ~= nil then
        botHighlightExpiryByModel[bestModel] = os.clock() + durationSec
        applyRedHighlight(bestModel, true, false)
    end
end

function ReplicationController.Init(): ()
    if initialized then
        return
    end
    initialized = true

    local function bindPlayer(plr: Player): ()
        if plr.Character ~= nil and plr ~= localPlayer then
            equipWorldWeaponForPlayer(plr, "assault_rifle")
        end
        plr.CharacterAdded:Connect(function()
            clearPlayerWeapon(plr)
            if plr ~= localPlayer then
                task.delay(0.25, function()
                    if plr.Parent ~= nil and plr.Character ~= nil then
                        equipWorldWeaponForPlayer(plr, worldWeaponIdByPlayer[plr] or "assault_rifle")
                    end
                end)
            end
        end)
    end

    for _, plr in Players:GetPlayers() do
        bindPlayer(plr)
    end
    Players.PlayerAdded:Connect(bindPlayer)
    Players.PlayerRemoving:Connect(function(plr: Player)
        clearPlayerWeapon(plr)
        combatHighlightExpiryByUserId[plr.UserId] = nil
        emoteEndByPlayer[plr] = nil
    end)

    Remotes.Get("WeaponFx").OnClientEvent:Connect(function(rawShooterId: unknown, rawWeaponId: unknown)
        if typeof(rawShooterId) ~= "number" or typeof(rawWeaponId) ~= "string" then
            return
        end
        local plr = Players:GetPlayerByUserId(rawShooterId)
        if plr ~= nil and plr ~= localPlayer then
            equipWorldWeaponForPlayer(plr, rawWeaponId)
            ensureStowedRiotShield(plr, rawWeaponId == "riot_shield")
        end
    end)

    Remotes.Get("DamageFeedback").OnClientEvent:Connect(function(
        rawVictimId: unknown,
        rawDamage: unknown,
        _rawIsHs: unknown,
        _rawKilled: unknown,
        rawHitPos: unknown,
        _rawWeaponId: unknown,
        rawFlag: unknown
    )
        if typeof(rawVictimId) ~= "number" or typeof(rawDamage) ~= "number" or rawDamage <= 0 then
            return
        end
        -- Smoked enemies do not emit red combat highlight per U5 spec
        if rawFlag == "Smoked" then
            return
        end
        if rawVictimId > 0 then
            ReplicationController.TriggerEnemyHighlight(rawVictimId, 1.35)
        elseif typeof(rawHitPos) == "Vector3" then
            triggerBotHighlightNear(rawHitPos, 1.35)
        end
    end)

    Remotes.Get("EmotePlay").OnClientEvent:Connect(function(rawUserId: unknown, rawEmoteId: unknown)
        if typeof(rawUserId) ~= "number" or typeof(rawEmoteId) ~= "string" then
            return
        end
        local plr = Players:GetPlayerByUserId(rawUserId)
        if plr == nil then
            return
        end
        emoteEndByPlayer[plr] = { id = rawEmoteId, endsAt = os.clock() + 2.2 }
        if plr == localPlayer then
            ClientState.IsEmotingUntil = os.clock() + 2.2
        end
    end)

    Remotes.Get("AbilityEffect").OnClientEvent:Connect(function(rawUserId: unknown, rawName: unknown, rawPayload: unknown)
        if typeof(rawUserId) ~= "number" or typeof(rawName) ~= "string" then
            return
        end
        if rawName == "Move_Slide" then
            local plr = Players:GetPlayerByUserId(rawUserId)
            if plr ~= nil and plr ~= localPlayer and plr.Character ~= nil then
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                if hum ~= nil then
                    local origAttr = hum:GetAttribute("OrigHipHeight")
                    local origHip = if typeof(origAttr) == "number" then origAttr else hum.HipHeight
                    if typeof(origAttr) ~= "number" then
                        hum:SetAttribute("OrigHipHeight", origHip)
                    end
                    local isActive = true
                    if typeof(rawPayload) == "table" then
                        local p = rawPayload :: { active: unknown }
                        if p.active == false then
                            isActive = false
                        end
                    end
                    local prevToken = hum:GetAttribute("SlideToken")
                    local nextToken = (if typeof(prevToken) == "number" then prevToken else 0) + 1
                    hum:SetAttribute("SlideToken", nextToken)
                    if isActive then
                        hum.HipHeight = math.max(0.2, origHip - 1.1)
                        task.delay(0.7, function()
                            if hum.Parent ~= nil and hum:GetAttribute("SlideToken") == nextToken then
                                hum.HipHeight = origHip
                            end
                        end)
                    else
                        hum.HipHeight = origHip
                    end
                end
            end
        end
    end)

    RunService.Heartbeat:Connect(function()
        local now = os.clock()
        for _, plr in Players:GetPlayers() do
            if plr ~= localPlayer then
                updateCharacterHighlight(plr, now)
                local emote = emoteEndByPlayer[plr]
                if emote ~= nil and now < emote.endsAt and plr.Character ~= nil then
                    local root = plr.Character:FindFirstChild("HumanoidRootPart")
                    if root ~= nil and root:IsA("BasePart") and emote.id == "victory_spin" then
                        root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(10), 0)
                    end
                elseif emote ~= nil and now >= emote.endsAt then
                    emoteEndByPlayer[plr] = nil
                end
            end
        end
        updateDuelBotHighlights(now)
        for botModel, expiresAt in botHighlightExpiryByModel do
            if botModel.Parent == nil or now >= expiresAt then
                if not CollectionService:HasTag(botModel, "RivalsDuelBot") then
                    local hl = botModel:FindFirstChild(HIGHLIGHT_NAME)
                    if hl ~= nil then
                        hl:Destroy()
                    end
                end
                botHighlightExpiryByModel[botModel] = nil
            end
        end
    end)
end

return table.freeze(ReplicationController)
