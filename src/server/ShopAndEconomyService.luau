--!strict
local ArchKit = require("./ArchKit")
local CombatService = require("./CombatService")
local DataService = require("./DataService")
local EventsTasksConfig = require("../ReplicatedStorage/Shared/EventsTasksConfig")
local RankedConfig = require("../ReplicatedStorage/Shared/RankedConfig")
local Remotes = require("../ReplicatedStorage/Shared/Remotes")
local SkinsWrapsConfig = require("../ReplicatedStorage/Shared/SkinsWrapsConfig")
local WeaponConfig = require("../ReplicatedStorage/Shared/WeaponConfig")

local ShopAndEconomyService = {}

local EXPECTED_SLOTS = { "Primary", "Secondary", "Melee", "Utility" }
local DAILY_FREE_POOL: { [string]: boolean } = {
    carbon_weave = true,
    golden_key = true,
    pixel_shatter = true,
    victory_spin = true,
}

local worldDataRef: ArchKit.ExportedWorldData? = nil
local hitTargetsByPlayer: { [Player]: { [string]: boolean } } = {}
local rateBuckets: { [Player]: { lastAt: number, tokens: number }? } = {}

local function getUtcDateKey(): string
    return os.date("!%Y-%m-%d") :: string
end

local function checkShopRateLimit(player: Player): boolean
    local now = os.clock()
    local bucket = rateBuckets[player]
    if bucket == nil then
        rateBuckets[player] = { lastAt = now, tokens = 1 }
        return true
    end
    local elapsed = now - bucket.lastAt
    bucket.lastAt = now
    bucket.tokens = math.max(0, bucket.tokens - elapsed * 12) + 1
    return bucket.tokens <= 18
end

local function isDailyFreeEligible(itemId: string): boolean
    if DAILY_FREE_POOL[itemId] then
        return true
    end
    return SkinsWrapsConfig.GetWrap(itemId) ~= nil
        or SkinsWrapsConfig.GetCharm(itemId) ~= nil
        or SkinsWrapsConfig.GetFinisher(itemId) ~= nil
        or SkinsWrapsConfig.GetEmote(itemId) ~= nil
end

local function isCosmeticOwned(prof: DataService.PlayerProfile, category: string, itemId: string): boolean
    if category == "Charm" then
        return prof.ownedCharms[itemId] == true
    elseif category == "Wrap" then
        return prof.ownedWraps[itemId] == true
    elseif category == "Finisher" then
        return prof.ownedFinishers[itemId] == true
    elseif category == "Skin" then
        return prof.ownedSkins[itemId] == true
    end
    return false
end

local function onServerRangeTargetHit(player: Player, targetId: string): ()
    if CombatService.IsPlayerInActiveMatch(player) then
        return
    end
    if hitTargetsByPlayer[player] == nil then
        hitTargetsByPlayer[player] = {}
    end
    hitTargetsByPlayer[player][targetId] = true
    local count = 0
    for _ in hitTargetsByPlayer[player] do
        count += 1
    end
    if count >= 10 then
        Remotes.Get("RoundBanner"):FireClient(player, {
            title = "SHADY CHICKEN UNLOCKED",
            subtitle = "Secret Boss Arena portal activated!",
            accentHex = "#FFC500",
            durationSec = 4,
        })
    end
end

local function handleUnlockWeapon(player: Player, rawWeaponId: unknown): ()
    if not checkShopRateLimit(player) or typeof(rawWeaponId) ~= "string" then
        return
    end
    local ok, err = DataService.UnlockWeapon(player, rawWeaponId)
    if not ok then
        Remotes.Get("RoundBanner"):FireClient(player, {
            title = "UNLOCK FAILED",
            subtitle = err or "Unable to unlock",
            accentHex = "#EF4444",
            durationSec = 2.5,
        })
    end
end

local function handleShopAction(player: Player, rawAction: unknown, rawItemId: unknown): ()
    if not checkShopRateLimit(player) or typeof(rawAction) ~= "string" then
        return
    end
    local prof = DataService.GetProfile(player)
    if prof == nil then
        return
    end

    if rawAction == "ClaimDailyFree" and typeof(rawItemId) == "string" then
        if prof.dailyShopFreeClaimed or not isDailyFreeEligible(rawItemId) then
            return
        end
        if SkinsWrapsConfig.GetWrap(rawItemId) ~= nil and not prof.ownedWraps[rawItemId] then
            prof.dailyShopFreeClaimed = true
            prof.ownedWraps[rawItemId] = true
        elseif SkinsWrapsConfig.GetCharm(rawItemId) ~= nil and not prof.ownedCharms[rawItemId] then
            prof.dailyShopFreeClaimed = true
            prof.ownedCharms[rawItemId] = true
        elseif SkinsWrapsConfig.GetFinisher(rawItemId) ~= nil and not prof.ownedFinishers[rawItemId] then
            prof.dailyShopFreeClaimed = true
            prof.ownedFinishers[rawItemId] = true
        elseif SkinsWrapsConfig.GetEmote(rawItemId) ~= nil and not prof.ownedEmotes[rawItemId] then
            prof.dailyShopFreeClaimed = true
            prof.ownedEmotes[rawItemId] = true
        else
            return
        end
        DataService.MarkDirty(player)
        DataService.SyncProfile(player)
    elseif rawAction == "RefreshDaily" then
        local seq = SkinsWrapsConfig.DAILY_REFRESH_KEY_COSTS
        local cost = seq[math.clamp(prof.dailyShopRefreshes + 1, 1, #seq)]
        if DataService.SpendKeys(player, cost) then
            prof.dailyShopRefreshes += 1
            prof.dailyShopTicketBlockedDate = getUtcDateKey()
            DataService.MarkDirty(player)
            DataService.SyncProfile(player)
        end
    elseif rawAction == "BuyItem" and typeof(rawItemId) == "string" then
        local wrap = SkinsWrapsConfig.GetWrap(rawItemId)
        if wrap ~= nil and not prof.ownedWraps[rawItemId] then
            if DataService.SpendKeys(player, 25) then
                prof.ownedWraps[rawItemId] = true
                DataService.MarkDirty(player)
                DataService.SyncProfile(player)
            end
            return
        end
        local charm = SkinsWrapsConfig.GetCharm(rawItemId)
        if charm ~= nil and charm.keyCost > 0 and not prof.ownedCharms[rawItemId] then
            if DataService.SpendKeys(player, charm.keyCost) then
                prof.ownedCharms[rawItemId] = true
                DataService.MarkDirty(player)
                DataService.SyncProfile(player)
            end
            return
        end
        local fin = SkinsWrapsConfig.GetFinisher(rawItemId)
        if fin ~= nil and fin.keyCost > 0 and not prof.ownedFinishers[rawItemId] then
            if DataService.SpendKeys(player, fin.keyCost) then
                prof.ownedFinishers[rawItemId] = true
                DataService.MarkDirty(player)
                DataService.SyncProfile(player)
            end
            return
        end
        local emo = SkinsWrapsConfig.GetEmote(rawItemId)
        if emo ~= nil and emo.keyCost > 0 and not prof.ownedEmotes[rawItemId] then
            if DataService.SpendKeys(player, emo.keyCost) then
                prof.ownedEmotes[rawItemId] = true
                DataService.MarkDirty(player)
                DataService.SyncProfile(player)
            end
            return
        end
        local skin = SkinsWrapsConfig.GetSkin(rawItemId)
        if skin ~= nil and skin.ticketCost > 0 and not prof.ownedSkins[rawItemId] then
            if prof.dailyShopTicketBlockedDate ~= getUtcDateKey() and prof.skinTickets >= skin.ticketCost then
                prof.skinTickets -= skin.ticketCost
                prof.ownedSkins[rawItemId] = true
                DataService.MarkDirty(player)
                DataService.SyncProfile(player)
            end
        end
    elseif rawAction == "BuyRankedShop" and typeof(rawItemId) == "string" then
        for _, item in RankedConfig.GLORY_SHOP do
            if item.id == rawItemId then
                if isCosmeticOwned(prof, item.category, item.id) or prof.glory < item.gloryCost then
                    return
                end
                prof.glory -= item.gloryCost
                if item.category == "Charm" then
                    prof.ownedCharms[item.id] = true
                elseif item.category == "Wrap" then
                    prof.ownedWraps[item.id] = true
                elseif item.category == "Finisher" then
                    prof.ownedFinishers[item.id] = true
                elseif item.category == "Skin" then
                    prof.ownedSkins[item.id] = true
                end
                DataService.MarkDirty(player)
                DataService.SyncProfile(player)
                break
            end
        end
    elseif rawAction == "ClaimDailyLogin" then
        local today = getUtcDateKey()
        if prof.dailyLoginLastDate ~= today then
            prof.dailyLoginLastDate = today
            prof.dailyLoginStreak = (prof.dailyLoginStreak % 7) + 1
            if prof.dailyLoginStreak == 7 then
                prof.skinTickets += 1
            else
                prof.keys += 3
            end
            DataService.MarkDirty(player)
            DataService.SyncProfile(player)
        end
    elseif rawAction == "SpinPrizeWheel" then
        if prof.prizeWheels > 0 then
            prof.prizeWheels -= 1
            prof.keys += 5
            DataService.MarkDirty(player)
            DataService.SyncProfile(player)
        end
    end
end

local function handleCosmeticEquip(
    player: Player,
    rawCategory: unknown,
    rawTargetKey: unknown,
    rawItemId: unknown
): ()
    if not checkShopRateLimit(player) then
        return
    end
    if typeof(rawCategory) ~= "string" or typeof(rawTargetKey) ~= "string" or typeof(rawItemId) ~= "string" then
        return
    end
    DataService.EquipCosmetic(player, rawCategory, rawTargetKey, rawItemId)
end

local function handleTaskContractAction(player: Player, rawAction: unknown, rawTargetId: unknown): ()
    if not checkShopRateLimit(player) or typeof(rawAction) ~= "string" then
        return
    end
    local prof = DataService.GetProfile(player)
    if prof == nil then
        return
    end

    if rawAction == "ClaimTask" and typeof(rawTargetId) == "string" then
        local function tryClaim(list: { EventsTasksConfig.TaskDef }, progressMap: { [string]: number }, claimedMap: { [string]: boolean }): boolean
            for _, t in list do
                if t.id == rawTargetId and not claimedMap[t.id] and (progressMap[t.id] or 0) >= t.target then
                    claimedMap[t.id] = true
                    prof.tasksCompleted += 1
                    DataService.AddKeys(player, t.rewardKeys)
                    return true
                end
            end
            return false
        end
        if tryClaim(EventsTasksConfig.BEGINNER_TASKS, prof.beginnerProgress, prof.beginnerClaimed) then
            return
        end
        if tryClaim(EventsTasksConfig.DAILY_TASKS, prof.dailyProgress, prof.dailyClaimed) then
            return
        end
        tryClaim(EventsTasksConfig.BONUS_TASKS, prof.bonusProgress, prof.bonusClaimed)
    elseif rawAction == "RecoverWinStreak" then
        DataService.RecoverWinStreak(player)
    elseif rawAction == "SenseiPrompt" then
        prof.senseiDialogueCount += 1
        if prof.senseiDialogueCount >= 32 and not prof.ownedWraps.beggar then
            prof.ownedWraps.beggar = true
            Remotes.Get("RoundBanner"):FireClient(player, {
                title = "WRAP UNLOCKED",
                subtitle = "SenseiWarrior granted the Beggar wrap!",
                accentHex = "#FFC500",
                durationSec = 4,
            })
        end
        DataService.MarkDirty(player)
        DataService.SyncProfile(player)
    end
end

local function handleSettingsUpdate(player: Player, rawPatch: unknown): ()
    if not checkShopRateLimit(player) or typeof(rawPatch) ~= "table" then
        return
    end
    DataService.UpdateSettings(player, rawPatch :: { [string]: unknown })
end

local function handleRangeAction(player: Player, rawAction: unknown, rawPayload: unknown): ()
    if not checkShopRateLimit(player) or typeof(rawAction) ~= "string" then
        return
    end
    if rawAction == "RequestSync" then
        DataService.SyncProfile(player)
        CombatService.SyncPlayerState(player)
        return
    end
    if CombatService.IsPlayerInActiveMatch(player) then
        return
    end
    if rawAction == "TrialWeapon" and typeof(rawPayload) == "table" then
        local p = rawPayload :: { slot: unknown, weaponId: unknown }
        if typeof(p.slot) == "number" and p.slot == p.slot and math.abs(p.slot) < math.huge and typeof(p.weaponId) == "string" then
            local slot = math.floor(p.slot)
            if slot < 1 or slot > 4 then
                return
            end
            local spec = WeaponConfig.Get(p.weaponId)
            if spec ~= nil and spec.slot == EXPECTED_SLOTS[slot] then
                local prof = DataService.GetProfile(player)
                local base = if prof ~= nil then table.clone(prof.equippedLoadout) else { "assault_rifle", "handgun", "fists", "grenade" }
                base[slot] = p.weaponId
                CombatService.ResetPlayerForRound(player, base, 150)
            end
        end
    elseif rawAction == "ResetDummies" then
        local wd = worldDataRef
        if wd ~= nil then
            for _, bot in wd.rangeBots do
                bot.humanoid.MaxHealth = if bot.kind == "Red150" then 150 else 100000
                bot.humanoid.Health = bot.humanoid.MaxHealth
                bot.totalDamage = 0
                if bot.dpsLabel ~= nil then
                    bot.dpsLabel.Text = "TOTAL: 0 | DPS: 0"
                end
            end
        end
    end
end

function ShopAndEconomyService.SetWorldData(data: ArchKit.ExportedWorldData): ()
    worldDataRef = data
end

function ShopAndEconomyService.ClearPlayer(player: Player): ()
    hitTargetsByPlayer[player] = nil
    rateBuckets[player] = nil
end

function ShopAndEconomyService.Start(): ()
    CombatService.SetRangeTargetCallback(onServerRangeTargetHit)
    Remotes.Get("UnlockWeapon").OnServerEvent:Connect(handleUnlockWeapon)
    Remotes.Get("ShopAction").OnServerEvent:Connect(handleShopAction)
    Remotes.Get("CosmeticEquip").OnServerEvent:Connect(handleCosmeticEquip)
    Remotes.Get("TaskContractAction").OnServerEvent:Connect(handleTaskContractAction)
    Remotes.Get("SettingsUpdate").OnServerEvent:Connect(handleSettingsUpdate)
    Remotes.Get("RangeAction").OnServerEvent:Connect(handleRangeAction)
end

return table.freeze(ShopAndEconomyService)
