--!strict
local Players = game:GetService("Players")

local ArchKit = require("./ArchKit")
local CombatService = require("./CombatService")
local DataService = require("./DataService")
local LagCompService = require("./LagCompService")
local MatchService = require("./MatchService")
local ProjectileService = require("./ProjectileService")
local Remotes = require("../ReplicatedStorage/Shared/Remotes")
local ShopAndEconomyService = require("./ShopAndEconomyService")

Remotes.EnsureAll()

local worldDataRef: ArchKit.ExportedWorldData? = nil
local worldBuilderInst = script.Parent:FindFirstChild("WorldBuilder")
if worldBuilderInst ~= nil and worldBuilderInst:IsA("ModuleScript") then
    local WorldBuilder = require("./WorldBuilder")
    local worldData = WorldBuilder.BuildAll()
    worldDataRef = worldData
    CombatService.SetWorldData(worldData)
    ShopAndEconomyService.SetWorldData(worldData)
    MatchService.SetWorldData(
        worldData,
        function(mapId: string)
            WorldBuilder.ApplyMapLighting(mapId)
        end,
        function()
            WorldBuilder.ApplyLobbyLighting()
        end
    )
end

DataService.StartAutosave()
LagCompService.Start()
ProjectileService.Start()
CombatService.Start()
MatchService.Start()
ShopAndEconomyService.Start()

local function placeInLobbyIfNeeded(player: Player, char: Model): ()
    if MatchService.IsPlayerInMatch(player) then
        return
    end
    local wd = worldDataRef
    if wd == nil or wd.lobbySpawn == nil then
        return
    end
    local root = char:FindFirstChild("HumanoidRootPart")
    if root ~= nil and root:IsA("BasePart") then
        local lobPos = wd.lobbySpawn.Position
        -- WHY: Ensure players who spawned before WorldBuilder finished are safely inside the Lobby plaza
        if (root.Position - lobPos).Magnitude > 140 or root.Position.Y < -5 then
            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = wd.lobbySpawn.CFrame + Vector3.new(0, 3, 0)
        end
    end
end

local function onPlayerAdded(player: Player): ()
    -- Initialize combat state immediately so shooting works on frame 1 even during profile load
    CombatService.ResetPlayerForRound(player, nil, nil)
    task.spawn(function()
        DataService.OnPlayerAddedAsync(player)
        if player.Parent ~= nil then
            CombatService.ResetPlayerForRound(player, nil, nil)
        end
    end)
    if player.Character ~= nil then
        placeInLobbyIfNeeded(player, player.Character)
    end
    player.CharacterAdded:Connect(function(char: Model)
        task.defer(function()
            if player.Parent ~= nil then
                placeInLobbyIfNeeded(player, char)
                if not MatchService.IsPlayerInMatch(player) then
                    CombatService.ResetPlayerForRound(player, nil, nil)
                end
            end
        end)
    end)
end

for _, player in Players:GetPlayers() do
    onPlayerAdded(player)
end
Players.PlayerAdded:Connect(onPlayerAdded)

Players.PlayerRemoving:Connect(function(player: Player)
    MatchService.OnPlayerRemoving(player)
    CombatService.ClearPlayer(player)
    LagCompService.ClearPlayer(player)
    ShopAndEconomyService.ClearPlayer(player)
    DataService.OnPlayerRemovingAsync(player)
end)
