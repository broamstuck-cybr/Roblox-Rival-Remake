--!strict
local Players = game:GetService("Players")

local CombatService = require("./CombatService")
local DataService = require("./DataService")
local LagCompService = require("./LagCompService")
local MatchService = require("./MatchService")
local ProjectileService = require("./ProjectileService")
local Remotes = require("../ReplicatedStorage/Shared/Remotes")
local ShopAndEconomyService = require("./ShopAndEconomyService")

Remotes.EnsureAll()

local worldBuilderInst = script.Parent:FindFirstChild("WorldBuilder")
if worldBuilderInst ~= nil and worldBuilderInst:IsA("ModuleScript") then
    local WorldBuilder = require("./WorldBuilder")
    local worldData = WorldBuilder.BuildAll()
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

local function onPlayerAdded(player: Player): ()
    task.spawn(function()
        DataService.OnPlayerAddedAsync(player)
        if player.Parent ~= nil then
            CombatService.ResetPlayerForRound(player, nil, nil)
        end
    end)
    player.CharacterAdded:Connect(function()
        task.defer(function()
            if player.Parent ~= nil then
                CombatService.ResetPlayerForRound(player, nil, nil)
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
