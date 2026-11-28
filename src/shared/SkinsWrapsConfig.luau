--!strict

export type Rarity = "Common" | "Rare" | "Legendary" | "Mythical"

export type SkinDef = {
    id: string,
    name: string,
    weaponId: string,
    rarity: Rarity,
    ticketCost: number,
    robuxCost: number,
    primaryRgb: { number },
    secondaryRgb: { number },
    accentRgb: { number },
    materialName: string,
}

export type WrapDef = {
    id: string,
    name: string,
    rarity: Rarity,
    baseRgb: { number },
    accentRgb: { number },
    materialName: string,
    unlockSource: string,
}

export type CharmDef = {
    id: string,
    name: string,
    rarity: Rarity,
    keyCost: number,
    accentRgb: { number },
}

export type FinisherDef = {
    id: string,
    name: string,
    rarity: Rarity,
    keyCost: number,
    colorHex: string,
}

export type EmoteDef = {
    id: string,
    name: string,
    rarity: Rarity,
    keyCost: number,
    durationSec: number,
}

local SkinsWrapsConfig = {}

SkinsWrapsConfig.DAILY_SHOP_RESET_UTC_HOUR = 0
SkinsWrapsConfig.DAILY_SHOP_SLOTS = table.freeze({
    skins = 5,
    emotes = 5,
    finishers = 14,
    wraps = 14,
    charms = 14,
    dailyFreeItemCount = 1,
})
SkinsWrapsConfig.DAILY_REFRESH_KEY_COSTS = table.freeze({ 3, 6, 12, 24 })
SkinsWrapsConfig.SKIN_ROBUX_PRICES = table.freeze({
    Common = 299,
    Rare = 449,
    Legendary = 599,
    Mythical = 999,
})
SkinsWrapsConfig.SKIN_TICKET_PRICE = 10

local function skin(s: SkinDef): SkinDef
    return table.freeze({
        id = s.id,
        name = s.name,
        weaponId = s.weaponId,
        rarity = s.rarity,
        ticketCost = s.ticketCost,
        robuxCost = s.robuxCost,
        primaryRgb = table.freeze(s.primaryRgb),
        secondaryRgb = table.freeze(s.secondaryRgb),
        accentRgb = table.freeze(s.accentRgb),
        materialName = s.materialName,
    })
end

local function wrap(w: WrapDef): WrapDef
    return table.freeze({
        id = w.id,
        name = w.name,
        rarity = w.rarity,
        baseRgb = table.freeze(w.baseRgb),
        accentRgb = table.freeze(w.accentRgb),
        materialName = w.materialName,
        unlockSource = w.unlockSource,
    })
end

SkinsWrapsConfig.AllSkins = table.freeze({
    skin({ id = "glorious", name = "Glorious", weaponId = "assault_rifle", rarity = "Legendary", ticketCost = 10, robuxCost = 599, primaryRgb = { 147, 51, 234 }, secondaryRgb = { 255, 197, 0 }, accentRgb = { 255, 255, 255 }, materialName = "Metal" }),
    skin({ id = "arch_katana", name = "Arch Katana", weaponId = "katana", rarity = "Mythical", ticketCost = 0, robuxCost = 0, primaryRgb = { 220, 38, 38 }, secondaryRgb = { 24, 24, 27 }, accentRgb = { 255, 197, 0 }, materialName = "Neon" }),
    skin({ id = "arch_crossbow", name = "Arch Crossbow", weaponId = "crossbow", rarity = "Mythical", ticketCost = 0, robuxCost = 0, primaryRgb = { 220, 38, 38 }, secondaryRgb = { 24, 24, 27 }, accentRgb = { 255, 197, 0 }, materialName = "Neon" }),
    skin({ id = "arch_molotov", name = "Arch Molotov", weaponId = "molotov", rarity = "Mythical", ticketCost = 0, robuxCost = 0, primaryRgb = { 220, 38, 38 }, secondaryRgb = { 24, 24, 27 }, accentRgb = { 255, 197, 0 }, materialName = "Neon" }),
    skin({ id = "arch_uzi", name = "Arch Uzi", weaponId = "uzi", rarity = "Mythical", ticketCost = 0, robuxCost = 0, primaryRgb = { 220, 38, 38 }, secondaryRgb = { 24, 24, 27 }, accentRgb = { 255, 197, 0 }, materialName = "Neon" }),
    skin({ id = "ak47", name = "AK-47", weaponId = "assault_rifle", rarity = "Rare", ticketCost = 10, robuxCost = 449, primaryRgb = { 55, 65, 81 }, secondaryRgb = { 146, 64, 14 }, accentRgb = { 209, 213, 219 }, materialName = "Wood" }),
    skin({ id = "hyper_sniper", name = "Hyper Sniper", weaponId = "sniper", rarity = "Legendary", ticketCost = 10, robuxCost = 599, primaryRgb = { 15, 23, 42 }, secondaryRgb = { 56, 189, 248 }, accentRgb = { 0, 210, 255 }, materialName = "SmoothPlastic" }),
    skin({ id = "sheriff_revolver", name = "Sheriff Revolver", weaponId = "revolver", rarity = "Common", ticketCost = 10, robuxCost = 299, primaryRgb = { 203, 213, 225 }, secondaryRgb = { 120, 53, 15 }, accentRgb = { 250, 204, 21 }, materialName = "Metal" }),
    skin({ id = "pixel_handgun", name = "Pixel Handgun", weaponId = "handgun", rarity = "Common", ticketCost = 10, robuxCost = 299, primaryRgb = { 34, 197, 94 }, secondaryRgb = { 17, 24, 39 }, accentRgb = { 255, 255, 255 }, materialName = "SmoothPlastic" }),
    skin({ id = "bone_bow", name = "Bone Bow", weaponId = "bow", rarity = "Rare", ticketCost = 10, robuxCost = 449, primaryRgb = { 229, 231, 235 }, secondaryRgb = { 107, 114, 128 }, accentRgb = { 239, 68, 68 }, materialName = "Marble" }),
    skin({ id = "brass_shotgun", name = "Brass Shotgun", weaponId = "shotgun", rarity = "Common", ticketCost = 10, robuxCost = 299, primaryRgb = { 180, 83, 9 }, secondaryRgb = { 68, 64, 60 }, accentRgb = { 251, 191, 36 }, materialName = "Metal" }),
    skin({ id = "karambit_knife", name = "Karambit", weaponId = "knife", rarity = "Legendary", ticketCost = 10, robuxCost = 599, primaryRgb = { 30, 41, 59 }, secondaryRgb = { 239, 68, 68 }, accentRgb = { 248, 250, 252 }, materialName = "Metal" }),
} :: { SkinDef })

SkinsWrapsConfig.AllWraps = table.freeze({
    wrap({ id = "gold", name = "Gold", rarity = "Rare", baseRgb = { 255, 197, 0 }, accentRgb = { 255, 240, 150 }, materialName = "Metal", unlockSource = "Contract_2000" }),
    wrap({ id = "diamond", name = "Diamond", rarity = "Legendary", baseRgb = { 56, 189, 248 }, accentRgb = { 224, 242, 254 }, materialName = "Glass", unlockSource = "Contract_10000" }),
    wrap({ id = "midas_touch", name = "Midas Touch", rarity = "Legendary", baseRgb = { 234, 179, 8 }, accentRgb = { 24, 24, 27 }, materialName = "Foil", unlockSource = "Contract_20000" }),
    wrap({ id = "diamond_hands", name = "Diamond Hands", rarity = "Mythical", baseRgb = { 96, 165, 250 }, accentRgb = { 255, 255, 255 }, materialName = "Glass", unlockSource = "Contract_30000" }),
    wrap({ id = "dark_matter", name = "Dark Matter", rarity = "Mythical", baseRgb = { 88, 28, 135 }, accentRgb = { 216, 180, 254 }, materialName = "Neon", unlockSource = "Contract_40000" }),
    wrap({ id = "glory", name = "Glory", rarity = "Legendary", baseRgb = { 147, 51, 234 }, accentRgb = { 255, 197, 0 }, materialName = "Metal", unlockSource = "RankedShop" }),
    wrap({ id = "beggar", name = "Beggar", rarity = "Common", baseRgb = { 161, 161, 170 }, accentRgb = { 250, 204, 21 }, materialName = "Fabric", unlockSource = "SenseiWarriorNPC" }),
    wrap({ id = "carbon_weave", name = "Carbon Weave", rarity = "Common", baseRgb = { 30, 35, 44 }, accentRgb = { 75, 85, 99 }, materialName = "DiamondPlate", unlockSource = "DailyShop" }),
    wrap({ id = "crimson_pulse", name = "Crimson Pulse", rarity = "Rare", baseRgb = { 185, 28, 28 }, accentRgb = { 255, 42, 42 }, materialName = "SmoothPlastic", unlockSource = "DailyShop" }),
    wrap({ id = "arctic_camo", name = "Arctic Camo", rarity = "Common", baseRgb = { 226, 232, 240 }, accentRgb = { 100, 116, 139 }, materialName = "SmoothPlastic", unlockSource = "DailyShop" }),
    wrap({ id = "toxic_slime", name = "Toxic Slime", rarity = "Rare", baseRgb = { 34, 197, 94 }, accentRgb = { 163, 230, 53 }, materialName = "Neon", unlockSource = "DailyShop" }),
    wrap({ id = "solar_flare", name = "Solar Flare", rarity = "Legendary", baseRgb = { 234, 88, 12 }, accentRgb = { 253, 224, 71 }, materialName = "Neon", unlockSource = "DailyShop" }),
    wrap({ id = "cobalt_edge", name = "Cobalt Edge", rarity = "Common", baseRgb = { 37, 99, 235 }, accentRgb = { 191, 219, 254 }, materialName = "Metal", unlockSource = "DailyShop" }),
    wrap({ id = "spooky_ember", name = "Spooky Ember", rarity = "Rare", baseRgb = { 49, 46, 129 }, accentRgb = { 249, 115, 22 }, materialName = "Neon", unlockSource = "Event" }),
} :: { WrapDef })

local function charm(c: CharmDef): CharmDef
    return table.freeze({
        id = c.id,
        name = c.name,
        rarity = c.rarity,
        keyCost = c.keyCost,
        accentRgb = table.freeze(c.accentRgb),
    })
end

local function finisher(f: FinisherDef): FinisherDef
    return table.freeze(f)
end

local function emote(e: EmoteDef): EmoteDef
    return table.freeze(e)
end

SkinsWrapsConfig.AllCharms = table.freeze({
    charm({ id = "glory_coin", name = "Glory Coin", rarity = "Rare", keyCost = 0, accentRgb = { 255, 197, 0 } }),
    charm({ id = "golden_key", name = "Golden Key", rarity = "Common", keyCost = 15, accentRgb = { 255, 197, 0 } }),
    charm({ id = "mini_reticle", name = "Mini Reticle", rarity = "Common", keyCost = 15, accentRgb = { 255, 42, 42 } }),
    charm({ id = "shady_chicken", name = "Shady Chicken", rarity = "Legendary", keyCost = 45, accentRgb = { 250, 204, 21 } }),
    charm({ id = "skull_tag", name = "Skull Tag", rarity = "Rare", keyCost = 25, accentRgb = { 229, 231, 235 } }),
    charm({ id = "diamond_shard", name = "Diamond Shard", rarity = "Legendary", keyCost = 45, accentRgb = { 56, 189, 248 } }),
    charm({ id = "crown_mini", name = "Mini Crown", rarity = "Rare", keyCost = 30, accentRgb = { 250, 204, 21 } }),
    charm({ id = "bolt_tag", name = "Bolt Tag", rarity = "Common", keyCost = 15, accentRgb = { 0, 210, 255 } }),
    charm({ id = "lucky_dice", name = "Lucky Dice", rarity = "Rare", keyCost = 25, accentRgb = { 255, 255, 255 } }),
    charm({ id = "flame_charm", name = "Flame Core", rarity = "Rare", keyCost = 25, accentRgb = { 249, 115, 22 } }),
    charm({ id = "snowflake", name = "Snowflake", rarity = "Common", keyCost = 15, accentRgb = { 186, 230, 253 } }),
    charm({ id = "emerald_gem", name = "Emerald Gem", rarity = "Rare", keyCost = 25, accentRgb = { 34, 197, 94 } }),
    charm({ id = "target_ring", name = "Target Ring", rarity = "Common", keyCost = 15, accentRgb = { 239, 68, 68 } }),
    charm({ id = "ranked_crest", name = "Ranked Crest", rarity = "Legendary", keyCost = 50, accentRgb = { 147, 51, 234 } }),
})

SkinsWrapsConfig.AllFinishers = table.freeze({
    finisher({ id = "for_glory", name = "For Glory", rarity = "Legendary", keyCost = 0, colorHex = "#9333EA" }),
    finisher({ id = "pixel_shatter", name = "Pixel Shatter", rarity = "Common", keyCost = 20, colorHex = "#22C55E" }),
    finisher({ id = "ice_statue", name = "Ice Sculpture", rarity = "Rare", keyCost = 35, colorHex = "#38BDF8" }),
    finisher({ id = "lightning_strike", name = "Lightning Strike", rarity = "Legendary", keyCost = 60, colorHex = "#00D2FF" }),
    finisher({ id = "black_hole", name = "Black Hole", rarity = "Legendary", keyCost = 65, colorHex = "#A855F7" }),
    finisher({ id = "confetti_pop", name = "Confetti Pop", rarity = "Common", keyCost = 20, colorHex = "#FACC15" }),
    finisher({ id = "solar_beam", name = "Solar Beam", rarity = "Rare", keyCost = 40, colorHex = "#F97316" }),
    finisher({ id = "golden_statue", name = "Golden Statue", rarity = "Legendary", keyCost = 70, colorHex = "#FFC500" }),
    finisher({ id = "fireworks", name = "Fireworks", rarity = "Common", keyCost = 25, colorHex = "#EF4444" }),
    finisher({ id = "vaporize", name = "Laser Vaporize", rarity = "Rare", keyCost = 35, colorHex = "#FF2A2A" }),
    finisher({ id = "meteor_drop", name = "Meteor Drop", rarity = "Legendary", keyCost = 60, colorHex = "#EA580C" }),
    finisher({ id = "frost_nova", name = "Frost Nova", rarity = "Rare", keyCost = 35, colorHex = "#BAE6FD" }),
    finisher({ id = "warp_rift", name = "Warp Rift", rarity = "Rare", keyCost = 40, colorHex = "#6366F1" }),
    finisher({ id = "trophy_drop", name = "Trophy Drop", rarity = "Common", keyCost = 20, colorHex = "#FBBF24" }),
})

SkinsWrapsConfig.AllEmotes = table.freeze({
    emote({ id = "shoulder_brush", name = "Shoulder Brush", rarity = "Common", keyCost = 0, durationSec = 2.0 }),
    emote({ id = "victory_spin", name = "Victory Spin", rarity = "Common", keyCost = 15, durationSec = 2.4 }),
    emote({ id = "slow_clap", name = "Slow Clap", rarity = "Rare", keyCost = 25, durationSec = 2.5 }),
    emote({ id = "weapon_flex", name = "Weapon Flex", rarity = "Rare", keyCost = 30, durationSec = 2.2 }),
    emote({ id = "backflip", name = "Backflip", rarity = "Legendary", keyCost = 45, durationSec = 1.6 }),
    emote({ id = "salute", name = "Salute", rarity = "Common", keyCost = 15, durationSec = 1.8 }),
})

local skinsById: { [string]: SkinDef } = {}
for _, item in SkinsWrapsConfig.AllSkins do
    skinsById[item.id] = item
end

local wrapsById: { [string]: WrapDef } = {}
for _, item in SkinsWrapsConfig.AllWraps do
    wrapsById[item.id] = item
end

local charmsById: { [string]: CharmDef } = {}
for _, item in SkinsWrapsConfig.AllCharms do
    charmsById[item.id] = item
end

local finishersById: { [string]: FinisherDef } = {}
for _, item in SkinsWrapsConfig.AllFinishers do
    finishersById[item.id] = item
end

local emotesById: { [string]: EmoteDef } = {}
for _, item in SkinsWrapsConfig.AllEmotes do
    emotesById[item.id] = item
end

function SkinsWrapsConfig.GetSkin(id: string): SkinDef?
    return skinsById[id]
end

function SkinsWrapsConfig.GetWrap(id: string): WrapDef?
    return wrapsById[id]
end

function SkinsWrapsConfig.GetCharm(id: string): CharmDef?
    return charmsById[id]
end

function SkinsWrapsConfig.GetFinisher(id: string): FinisherDef?
    return finishersById[id]
end

function SkinsWrapsConfig.GetEmote(id: string): EmoteDef?
    return emotesById[id]
end

return table.freeze(SkinsWrapsConfig)
