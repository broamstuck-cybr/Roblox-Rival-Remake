--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventsTasksConfig = require(Shared:WaitForChild("EventsTasksConfig"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Localization = require(Shared:WaitForChild("Localization"))
local MapRegistry = require(Shared:WaitForChild("MapRegistry"))
local RankedConfig = require(Shared:WaitForChild("RankedConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SkinsWrapsConfig = require(Shared:WaitForChild("SkinsWrapsConfig"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local ClientState = require(script.Parent.Parent:WaitForChild("ClientState"))
local HUDTheme = require(script.Parent:WaitForChild("HUDTheme"))
local KeybindController = require(script.Parent.Parent:WaitForChild("KeybindController"))

local MenusUI = {}

local C = HUDTheme.Tokens.color
local F = HUDTheme.Tokens.font

local modalRoot: Frame? = nil
local tabTitleLabel: TextLabel? = nil
local contentScroll: ScrollingFrame? = nil

local phaseOverlayRoot: Frame? = nil
local phaseTitleLabel: TextLabel? = nil
local phaseSubLabel: TextLabel? = nil
local phaseScroll: ScrollingFrame? = nil

local activeTab = "Play"
local activeWeaponFilter: WeaponConfig.WeaponSlot | "Cosmetics" = "Primary"
local rangeTrialMode = false

local function loc(key: string): string
    return Localization.Get(key, ClientState.Profile.settings.language)
end

local function clearChildren(parent: Instance): ()
    for _, child in parent:GetChildren() do
        if child:IsA("GuiObject") then
            child:Destroy()
        end
    end
end

local function addSectionHeader(parent: Instance, text: string, order: number, color: Color3?): ()
    local lbl = HUDTheme.MakeLabel(parent, `Hdr_{order}`, text, F.numeric, 16, color or C.allyCyan)
    lbl.LayoutOrder = order
    lbl.Size = UDim2.new(1, 0, 0, 28)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
end

local function addCardRow(parent: Instance, order: number, height: number): Frame
    local row = Instance.new("Frame")
    row.Name = `Row_{order}`
    row.LayoutOrder = order
    row.Size = UDim2.new(1, 0, 0, height)
    row.BackgroundColor3 = C.cardSlate
    row.BorderSizePixel = 0
    HUDTheme.AddCorner(row, HUDTheme.Tokens.radii.button)
    HUDTheme.AddStroke(row, C.borderSubtle, 1, 0.25)
    HUDTheme.AddPadding(row, 8)
    row.Parent = parent
    return row
end

local function sendSettingsPatch(patch: { [string]: unknown }): ()
    local settingsTbl = (ClientState.Profile.settings :: unknown) :: { [string]: unknown }
    for k, v in patch do
        settingsTbl[k] = v
    end
    ClientState.Notify("Settings")
    Remotes.Get("SettingsUpdate"):FireServer(patch)
end

local function renderPlayTab(scroll: ScrollingFrame): ()
    local order = 1
    local function addGroup(title: string, color: Color3, ids: { string })
        addSectionHeader(scroll, title, order, color)
        order += 1
        local gridHolder = Instance.new("Frame")
        gridHolder.LayoutOrder = order
        gridHolder.Size = UDim2.fromScale(1, 0)
        gridHolder.AutomaticSize = Enum.AutomaticSize.Y
        gridHolder.BackgroundTransparency = 1
        gridHolder.Parent = scroll
        order += 1

        local grid = Instance.new("UIGridLayout")
        grid.CellSize = UDim2.new(0.24, -4, 0, 56)
        grid.CellPadding = UDim2.fromOffset(6, 6)
        grid.SortOrder = Enum.SortOrder.LayoutOrder
        grid.Parent = gridHolder

        for idx, qId in ids do
            local q = GameConfig.GetQueue(qId)
            if q ~= nil then
                local btn = HUDTheme.MakeButton(gridHolder, `Q_{qId}`, q.displayName, C.cardSlate, 13)
                btn.LayoutOrder = idx
                HUDTheme.AddStroke(btn, color, 1.5, 0.2)
                btn.Activated:Connect(function()
                    Remotes.Get("QueueJoin"):FireServer(qId)
                    MenusUI.Close()
                end)
            end
        end
    end

    addSectionHeader(scroll, "QUICK SOLO PLAY (INSTANT START)", order, C.healthGreen)
    order += 1
    local soloBar = addCardRow(scroll, order, 54)
    order += 1
    local soloGrid = Instance.new("UIGridLayout")
    soloGrid.CellSize = UDim2.new(0.49, -3, 1, 0)
    soloGrid.CellPadding = UDim2.fromOffset(6, 0)
    soloGrid.Parent = soloBar

    local botDuelBtn = HUDTheme.MakeButton(soloBar, "QuickBotDuel", "1v1 BOT DUEL (FIRST TO 5)", C.healthGreen, 14)
    botDuelBtn.Activated:Connect(function()
        Remotes.Get("QueueJoin"):FireServer("1v1")
        MenusUI.Close()
    end)

    local rangeBtn = HUDTheme.MakeButton(soloBar, "QuickRange", "SHOOTING RANGE (FREE TRIAL)", C.allyCyan, 14)
    rangeBtn.Activated:Connect(function()
        Remotes.Get("QueueJoin"):FireServer("shooting_range")
        MenusUI.Close()
    end)

    addGroup("STANDARD DUELS (150 HP • FIRST TO 5)", C.allyCyan, {
        "1v1", "2v2", "3v3", "4v4", "5v5", "beginner_2v2", "1v1v1", "2v2v2", "3v3v3", "play_solo", "shooting_range",
    })
    addGroup("RANKED COMPETITIVE (BANS • NO 3RD PERSON)", C.rankedPurple, {
        "ranked_1v1", "ranked_2v2", "ranked_3v3",
    })
    addGroup("ARCADE SERVER & ROTATING MODES", C.keysGold, {
        "tdm", "ffa", "gun_game", "shield_surge", "mirror_matchup", "double_trouble",
        "limitless_loadout", "spleef", "juggernaut", "swift_standoff", "default_duel",
        "bunny_sniping", "tag_team", "chicken_game", "rivals_rng", "head_honcho",
        "hardcore_parkour", "zombie_tower", "gargoyle_tower", "easy_exploits",
    })
end

local function renderWeaponsTab(scroll: ScrollingFrame): ()
    local order = 1
    local filterBar = addCardRow(scroll, order, 44)
    order += 1
    local fLayout = Instance.new("UIListLayout")
    fLayout.FillDirection = Enum.FillDirection.Horizontal
    fLayout.Padding = UDim.new(0, 6)
    fLayout.Parent = filterBar

    local function addFilterButton(filterValue: WeaponConfig.WeaponSlot | "Cosmetics", label: string): ()
        local isSel = activeWeaponFilter == filterValue
        local b = HUDTheme.MakeButton(filterBar, `Filter_{filterValue}`, label, if isSel then C.allyCyan else C.panelDark, 12)
        b.Size = UDim2.fromScale(0.155, 1)
        b.Activated:Connect(function()
            activeWeaponFilter = filterValue
            MenusUI.Refresh()
        end)
    end
    addFilterButton("Primary", "PRIMARY")
    addFilterButton("Secondary", "SECONDARY")
    addFilterButton("Melee", "MELEE")
    addFilterButton("Utility", "UTILITY")
    addFilterButton("Cosmetics", "COSMETICS")

    local trialBtn = HUDTheme.MakeButton(
        filterBar,
        "TrialToggle",
        if rangeTrialMode then "RANGE TRIAL: ON" else "RANGE TRIAL: OFF",
        if rangeTrialMode then C.keysGold else C.panelDark,
        11
    )
    trialBtn.Size = UDim2.fromScale(0.20, 1)
    trialBtn.Activated:Connect(function()
        rangeTrialMode = not rangeTrialMode
        MenusUI.Refresh()
    end)

    local prof = ClientState.Profile
    if activeWeaponFilter == "Cosmetics" then
        addSectionHeader(scroll, "SKINS / WRAPS / CHARMS / FINISHERS / EMOTES", order, C.keysGold)
        order += 1

        local equipSlotWeapon = ClientState.GetEquippedWeaponId()
        for _, sk in SkinsWrapsConfig.AllSkins do
            local row = addCardRow(scroll, order, 46)
            order += 1
            local owned = prof.ownedSkins[sk.id] == true
            local equipped = prof.equippedSkins[sk.weaponId] == sk.id
            local lbl = HUDTheme.MakeLabel(row, "Name", `{sk.name} ({sk.weaponId}) • {sk.rarity}`, F.uiBold, 13, C.textPrimary)
            lbl.Size = UDim2.fromScale(0.72, 1)
            lbl.TextXAlignment = Enum.TextXAlignment.Left

            local act = HUDTheme.MakeButton(
                row,
                "Action",
                if equipped then "EQUIPPED" elseif owned then "EQUIP" else "LOCKED",
                if equipped then C.healthGreen elseif owned then C.allyCyan else C.panelDark,
                12
            )
            act.Position = UDim2.fromScale(0.75, 0.1)
            act.Size = UDim2.fromScale(0.24, 0.8)
            act.Activated:Connect(function()
                if owned then
                    Remotes.Get("CosmeticEquip"):FireServer("Skin", sk.weaponId, sk.id)
                end
            end)
        end

        for _, wr in SkinsWrapsConfig.AllWraps do
            local row = addCardRow(scroll, order, 46)
            order += 1
            local owned = prof.ownedWraps[wr.id] == true
            local equipped = prof.equippedWraps[equipSlotWeapon] == wr.id
            local lbl = HUDTheme.MakeLabel(row, "Name", `Wrap: {wr.name} • {wr.unlockSource}`, F.uiBold, 13, C.textPrimary)
            lbl.Size = UDim2.fromScale(0.72, 1)
            lbl.TextXAlignment = Enum.TextXAlignment.Left

            local act = HUDTheme.MakeButton(
                row,
                "Action",
                if equipped then "EQUIPPED" elseif owned then `EQUIP ON {equipSlotWeapon}` else "LOCKED",
                if equipped then C.healthGreen elseif owned then C.allyCyan else C.panelDark,
                11
            )
            act.Position = UDim2.fromScale(0.75, 0.1)
            act.Size = UDim2.fromScale(0.24, 0.8)
            act.Activated:Connect(function()
                if owned then
                    Remotes.Get("CosmeticEquip"):FireServer("Wrap", equipSlotWeapon, wr.id)
                end
            end)
        end

        for _, ch in SkinsWrapsConfig.AllCharms do
            local row = addCardRow(scroll, order, 44)
            order += 1
            local owned = prof.ownedCharms[ch.id] == true
            local equipped = prof.equippedCharm == ch.id
            local lbl = HUDTheme.MakeLabel(row, "Name", `Charm: {ch.name}`, F.uiBold, 13, C.textPrimary)
            lbl.Size = UDim2.fromScale(0.72, 1)
            lbl.TextXAlignment = Enum.TextXAlignment.Left

            local act = HUDTheme.MakeButton(
                row,
                "Action",
                if equipped then "EQUIPPED" elseif owned then "EQUIP" else "LOCKED",
                if equipped then C.healthGreen elseif owned then C.allyCyan else C.panelDark,
                12
            )
            act.Position = UDim2.fromScale(0.75, 0.1)
            act.Size = UDim2.fromScale(0.24, 0.8)
            act.Activated:Connect(function()
                if owned then
                    Remotes.Get("CosmeticEquip"):FireServer("Charm", "", ch.id)
                end
            end)
        end

        for _, em in SkinsWrapsConfig.AllEmotes do
            local row = addCardRow(scroll, order, 44)
            order += 1
            local owned = prof.ownedEmotes[em.id] == true
            local lbl = HUDTheme.MakeLabel(row, "Name", `Emote: {em.name} ({em.durationSec}s)`, F.uiBold, 13, C.textPrimary)
            lbl.Size = UDim2.fromScale(0.55, 1)
            lbl.TextXAlignment = Enum.TextXAlignment.Left

            local playBtn = HUDTheme.MakeButton(row, "Play", if owned then "PLAY" else "LOCKED", if owned then C.healthGreen else C.panelDark, 12)
            playBtn.Position = UDim2.fromScale(0.58, 0.1)
            playBtn.Size = UDim2.fromScale(0.19, 0.8)
            playBtn.Activated:Connect(function()
                if owned then
                    Remotes.Get("EmotePlay"):FireServer(em.id)
                    MenusUI.Close()
                end
            end)

            local eqBtn = HUDTheme.MakeButton(row, "Equip", "SLOT 1", if owned then C.allyCyan else C.panelDark, 12)
            eqBtn.Position = UDim2.fromScale(0.79, 0.1)
            eqBtn.Size = UDim2.fromScale(0.20, 0.8)
            eqBtn.Activated:Connect(function()
                if owned then
                    Remotes.Get("CosmeticEquip"):FireServer("Emote", "1", em.id)
                end
            end)
        end
        return
    end

    local slotIdx = if activeWeaponFilter == "Primary" then 1 elseif activeWeaponFilter == "Secondary" then 2 elseif activeWeaponFilter == "Melee" then 3 else 4
    local list = WeaponConfig.GetBySlot(activeWeaponFilter)
    for _, spec in list do
        local row = addCardRow(scroll, order, 58)
        order += 1

        local owned = prof.ownedWeapons[spec.id] == true or spec.keyCost == 0
        local isEquipped = prof.equippedLoadout[slotIdx] == spec.id
        local dmgStr = `{spec.damage} DMG • {spec.criticalDamage} CRIT • {spec.fireIntervalSec}s CD • MAG {spec.magSize}/{spec.reserveAmmo}`
        local title = HUDTheme.MakeLabel(row, "Title", `{spec.name} [{spec.tier}]  —  {spec.ability}`, F.uiBold, 14, C.textPrimary)
        title.Size = UDim2.fromScale(0.70, 0.52)
        title.TextXAlignment = Enum.TextXAlignment.Left

        local sub = HUDTheme.MakeLabel(row, "Sub", dmgStr, F.ui, 12, C.textMuted)
        sub.Position = UDim2.fromScale(0, 0.54)
        sub.Size = UDim2.fromScale(0.70, 0.44)
        sub.TextXAlignment = Enum.TextXAlignment.Left

        if rangeTrialMode then
            local tryBtn = HUDTheme.MakeButton(row, "Try", "TRIAL", C.keysGold, 12)
            tryBtn.Position = UDim2.fromScale(0.74, 0.12)
            tryBtn.Size = UDim2.fromScale(0.25, 0.76)
            tryBtn.Activated:Connect(function()
                Remotes.Get("RangeAction"):FireServer("TrialWeapon", { slot = slotIdx, weaponId = spec.id })
                MenusUI.Close()
            end)
        elseif owned then
            local eqBtn = HUDTheme.MakeButton(
                row,
                "Equip",
                if isEquipped then "EQUIPPED" else `EQUIP SLOT {slotIdx}`,
                if isEquipped then C.healthGreen else C.allyCyan,
                12
            )
            eqBtn.Position = UDim2.fromScale(0.74, 0.12)
            eqBtn.Size = UDim2.fromScale(0.25, 0.76)
            eqBtn.Activated:Connect(function()
                Remotes.Get("LoadoutSubmit"):FireServer(slotIdx, spec.id)
            end)
        else
            local buyText = if spec.keyCost > 0 then `UNLOCK {spec.keyCost}K` else "MODE/EVENT"
            local buyBtn = HUDTheme.MakeButton(row, "Unlock", buyText, if spec.keyCost > 0 then C.keysGold else C.panelDark, 12)
            buyBtn.Position = UDim2.fromScale(0.74, 0.12)
            buyBtn.Size = UDim2.fromScale(0.25, 0.76)
            buyBtn.Activated:Connect(function()
                if spec.keyCost > 0 then
                    Remotes.Get("UnlockWeapon"):FireServer(spec.id)
                end
            end)
        end
    end
end

local function renderShopTab(scroll: ScrollingFrame): ()
    local order = 1
    local prof = ClientState.Profile

    local topBar = addCardRow(scroll, order, 50)
    order += 1
    local tGrid = Instance.new("UIGridLayout")
    tGrid.CellSize = UDim2.new(0.24, -4, 1, 0)
    tGrid.CellPadding = UDim2.fromOffset(6, 0)
    tGrid.Parent = topBar

    local loginBtn = HUDTheme.MakeButton(topBar, "Login", `DAILY LOGIN ({prof.dailyLoginStreak}/7)`, C.healthGreen, 12)
    loginBtn.Activated:Connect(function()
        Remotes.Get("ShopAction"):FireServer("ClaimDailyLogin", "")
    end)

    local freeBtn = HUDTheme.MakeButton(
        topBar,
        "FreeDaily",
        if prof.dailyShopFreeClaimed then "FREE CLAIMED" else loc("SHOP_FREE_DAILY"),
        if prof.dailyShopFreeClaimed then C.panelDark else C.keysGold,
        12
    )
    freeBtn.Activated:Connect(function()
        Remotes.Get("ShopAction"):FireServer("ClaimDailyFree", "carbon_weave")
    end)

    local refCosts = SkinsWrapsConfig.DAILY_REFRESH_KEY_COSTS
    local refCost = refCosts[math.clamp(prof.dailyShopRefreshes + 1, 1, #refCosts)]
    local refBtn = HUDTheme.MakeButton(topBar, "Refresh", `{loc("SHOP_REFRESH")} ({refCost}K)`, C.allyCyan, 12)
    refBtn.Activated:Connect(function()
        Remotes.Get("ShopAction"):FireServer("RefreshDaily", "")
    end)

    local wheelBtn = HUDTheme.MakeButton(topBar, "Wheel", `PRIZE WHEEL ({prof.prizeWheels})`, C.rankedPurple, 12)
    wheelBtn.Activated:Connect(function()
        Remotes.Get("ShopAction"):FireServer("SpinPrizeWheel", "")
    end)

    addSectionHeader(scroll, `{loc("SHOP_DAILY_RESET")} • WRAPS & CHARMS (KEYS)`, order, C.keysGold)
    order += 1
    for _, wr in SkinsWrapsConfig.AllWraps do
        local row = addCardRow(scroll, order, 44)
        order += 1
        local owned = prof.ownedWraps[wr.id] == true
        local lbl = HUDTheme.MakeLabel(row, "L", `Wrap: {wr.name} ({wr.rarity})`, F.uiBold, 13, C.textPrimary)
        lbl.Size = UDim2.fromScale(0.72, 1)
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        local btn = HUDTheme.MakeButton(row, "B", if owned then "OWNED" else "25 KEYS", if owned then C.healthGreen else C.keysGold, 12)
        btn.Position = UDim2.fromScale(0.75, 0.1)
        btn.Size = UDim2.fromScale(0.24, 0.8)
        btn.Activated:Connect(function()
            if not owned then
                Remotes.Get("ShopAction"):FireServer("BuyItem", wr.id)
            end
        end)
    end

    for _, ch in SkinsWrapsConfig.AllCharms do
        if ch.keyCost > 0 then
            local row = addCardRow(scroll, order, 44)
            order += 1
            local owned = prof.ownedCharms[ch.id] == true
            local lbl = HUDTheme.MakeLabel(row, "L", `Charm: {ch.name} ({ch.rarity})`, F.uiBold, 13, C.textPrimary)
            lbl.Size = UDim2.fromScale(0.72, 1)
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            local btn = HUDTheme.MakeButton(row, "B", if owned then "OWNED" else `{ch.keyCost} KEYS`, if owned then C.healthGreen else C.keysGold, 12)
            btn.Position = UDim2.fromScale(0.75, 0.1)
            btn.Size = UDim2.fromScale(0.24, 0.8)
            btn.Activated:Connect(function()
                if not owned then
                    Remotes.Get("ShopAction"):FireServer("BuyItem", ch.id)
                end
            end)
        end
    end

    addSectionHeader(scroll, "WEAPON SKINS (SKIN TICKETS) & RANKED GLORY SHOP", order, C.rankedPurple)
    order += 1
    for _, sk in SkinsWrapsConfig.AllSkins do
        if sk.ticketCost > 0 then
            local row = addCardRow(scroll, order, 44)
            order += 1
            local owned = prof.ownedSkins[sk.id] == true
            local lbl = HUDTheme.MakeLabel(row, "L", `Skin: {sk.name} ({sk.weaponId})`, F.uiBold, 13, C.textPrimary)
            lbl.Size = UDim2.fromScale(0.72, 1)
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            local btn = HUDTheme.MakeButton(row, "B", if owned then "OWNED" else `{sk.ticketCost} TICKETS`, if owned then C.healthGreen else C.allyCyan, 12)
            btn.Position = UDim2.fromScale(0.75, 0.1)
            btn.Size = UDim2.fromScale(0.24, 0.8)
            btn.Activated:Connect(function()
                if not owned then
                    Remotes.Get("ShopAction"):FireServer("BuyItem", sk.id)
                end
            end)
        end
    end

    for _, gi in RankedConfig.GLORY_SHOP do
        local row = addCardRow(scroll, order, 44)
        order += 1
        local lbl = HUDTheme.MakeLabel(row, "L", `Glory {gi.category}: {gi.name}`, F.uiBold, 13, C.textPrimary)
        lbl.Size = UDim2.fromScale(0.72, 1)
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        local btn = HUDTheme.MakeButton(row, "B", `{gi.gloryCost} GLORY`, C.rankedPurple, 12)
        btn.Position = UDim2.fromScale(0.75, 0.1)
        btn.Size = UDim2.fromScale(0.24, 0.8)
        btn.Activated:Connect(function()
            Remotes.Get("ShopAction"):FireServer("BuyRankedShop", gi.id)
        end)
    end
end

local function renderTasksTab(scroll: ScrollingFrame): ()
    local order = 1
    local prof = ClientState.Profile

    local spRow = addCardRow(scroll, order, 54)
    order += 1
    local spTitle = HUDTheme.MakeLabel(
        spRow,
        "SP",
        `SEASON PASS: TIER {prof.seasonPassTier} / {EventsTasksConfig.SEASON_PASS.totalTiers}  •  ROUND WINS: {prof.seasonPassRoundWins}  •  TASK STREAK: {prof.taskStreakDays} DAYS`,
        F.uiBold,
        13,
        C.keysGold
    )
    spTitle.Size = UDim2.fromScale(1, 1)

    local function renderTaskList(header: string, list: { EventsTasksConfig.TaskDef }, progMap: { [string]: number }, claimMap: { [string]: boolean })
        addSectionHeader(scroll, header, order, C.allyCyan)
        order += 1
        for _, t in list do
            local row = addCardRow(scroll, order, 46)
            order += 1
            local prog = math.min(t.target, progMap[t.id] or 0)
            local claimed = claimMap[t.id] == true
            local ready = not claimed and prog >= t.target
            local lbl = HUDTheme.MakeLabel(row, "Name", `{loc(t.titleKey)}  ({prog}/{t.target})  •  +{t.rewardKeys} KEYS`, F.uiBold, 13, C.textPrimary)
            lbl.Size = UDim2.fromScale(0.74, 1)
            lbl.TextXAlignment = Enum.TextXAlignment.Left

            local btn = HUDTheme.MakeButton(
                row,
                "Claim",
                if claimed then "CLAIMED" elseif ready then "CLAIM" else "IN PROGRESS",
                if claimed then C.panelDark elseif ready then C.healthGreen else C.cardHover,
                12
            )
            btn.Position = UDim2.fromScale(0.76, 0.1)
            btn.Size = UDim2.fromScale(0.23, 0.8)
            btn.Activated:Connect(function()
                if ready then
                    Remotes.Get("TaskContractAction"):FireServer("ClaimTask", t.id)
                end
            end)
        end
    end

    renderTaskList("DAILY TASKS", EventsTasksConfig.DAILY_TASKS, prof.dailyProgress, prof.dailyClaimed)
    renderTaskList("BEGINNER ONBOARDING TASKS", EventsTasksConfig.BEGINNER_TASKS, prof.beginnerProgress, prof.beginnerClaimed)
    renderTaskList("BONUS TASKS (NEVER RESET)", EventsTasksConfig.BONUS_TASKS, prof.bonusProgress, prof.bonusClaimed)
end

local function renderRankedTab(scroll: ScrollingFrame): ()
    local order = 1
    local prof = ClientState.Profile

    local summary = addCardRow(scroll, order, 72)
    order += 1
    local sLbl = HUDTheme.MakeLabel(
        summary,
        "S",
        `TIER: {prof.tierName}  •  ELO: {prof.elo}  •  PLACEMENTS: {math.min(prof.placementsDone, 10)}/10\nLOCKED OUT: {if os.time() < prof.rankedLockoutUntilUnix then "YES (15m)" else "NO"}  •  RANKED CONTRACT WINS: {prof.rankedContractWins}/200`,
        F.uiBold,
        13,
        HUDTheme.FromHex(prof.tierColorHex, C.rankedPurple)
    )
    sLbl.Size = UDim2.fromScale(1, 1)

    local ruleRow = addCardRow(scroll, order, 54)
    order += 1
    local rLbl = HUDTheme.MakeLabel(
        ruleRow,
        "Rules",
        "RULES: 1 Map + 2 Weapon Bans/Team • Third-Person DISABLED • Aim Assist -50% • Max 2 Swaps • Daily Shield < 1800 ELO • Onyx+ Decay >= 3000 ELO",
        F.ui,
        12,
        C.textMuted
    )
    rLbl.Size = UDim2.fromScale(1, 1)
    rLbl.TextWrapped = true

    addSectionHeader(scroll, "ALL 21 RANKED TIERS (BRONZE I - ARCHNEMESIS TOP 200)", order, C.rankedPurple)
    order += 1
    for _, tier in RankedConfig.TIERS do
        local row = addCardRow(scroll, order, 38)
        order += 1
        local lbl = HUDTheme.MakeLabel(
            row,
            "T",
            `{tier.name}  —  {if tier.minElo < 0 then "Placements" else `{tier.minElo}+ ELO`}{if tier.topPlayers ~= nil then ` (Top {tier.topPlayers})` else ""}`,
            F.uiBold,
            13,
            HUDTheme.FromHex(tier.colorHex, C.textPrimary)
        )
        lbl.Size = UDim2.fromScale(1, 1)
        lbl.TextXAlignment = Enum.TextXAlignment.Left
    end
end

local function renderSettingsTab(scroll: ScrollingFrame): ()
    local order = 1
    local s = ClientState.Profile.settings

    local function addToggle(label: string, key: string, value: boolean)
        local row = addCardRow(scroll, order, 42)
        order += 1
        local lbl = HUDTheme.MakeLabel(row, "L", label, F.uiBold, 13, C.textPrimary)
        lbl.Size = UDim2.fromScale(0.74, 1)
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        local btn = HUDTheme.MakeButton(row, "B", if value then "ON" else "OFF", if value then C.healthGreen else C.panelDark, 12)
        btn.Position = UDim2.fromScale(0.78, 0.1)
        btn.Size = UDim2.fromScale(0.20, 0.8)
        btn.Activated:Connect(function()
            sendSettingsPatch({ [key] = not value })
        end)
    end

    local function addStepper(label: string, key: string, value: number, step: number, minVal: number, maxVal: number)
        local row = addCardRow(scroll, order, 42)
        order += 1
        local lbl = HUDTheme.MakeLabel(row, "L", `{label}: {math.round(value * 100) / 100}`, F.uiBold, 13, C.textPrimary)
        lbl.Size = UDim2.fromScale(0.68, 1)
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        local minus = HUDTheme.MakeButton(row, "M", "-", C.panelDark, 16)
        minus.Position = UDim2.fromScale(0.72, 0.1)
        minus.Size = UDim2.fromScale(0.12, 0.8)
        minus.Activated:Connect(function()
            sendSettingsPatch({ [key] = math.clamp(math.round((value - step) * 100) / 100, minVal, maxVal) })
        end)
        local plus = HUDTheme.MakeButton(row, "P", "+", C.allyCyan, 16)
        plus.Position = UDim2.fromScale(0.86, 0.1)
        plus.Size = UDim2.fromScale(0.12, 0.8)
        plus.Activated:Connect(function()
            sendSettingsPatch({ [key] = math.clamp(math.round((value + step) * 100) / 100, minVal, maxVal) })
        end)
    end

    local langRow = addCardRow(scroll, order, 44)
    order += 1
    local lLbl = HUDTheme.MakeLabel(langRow, "L", `Language / Ngôn ngữ: {s.language}`, F.uiBold, 13, C.keysGold)
    lLbl.Size = UDim2.fromScale(0.70, 1)
    lLbl.TextXAlignment = Enum.TextXAlignment.Left
    local langBtn = HUDTheme.MakeButton(langRow, "Lang", if s.language == "EN" then "SWITCH TO VI" else "SWITCH TO EN", C.allyCyan, 12)
    langBtn.Position = UDim2.fromScale(0.72, 0.1)
    langBtn.Size = UDim2.fromScale(0.26, 0.8)
    langBtn.Activated:Connect(function()
        sendSettingsPatch({ language = if s.language == "EN" then "VI" else "EN" })
    end)

    addSectionHeader(scroll, "CAMERA, FOV & SENSITIVITY", order, C.allyCyan)
    order += 1
    addStepper("FOV Non-Scoped", "fovNonScoped", s.fovNonScoped, 5, 70, 120)
    addStepper("FOV Scoped", "fovScoped", s.fovScoped, 5, 30, 90)
    addStepper("Base Sensitivity", "baseSensitivity", s.baseSensitivity, 0.1, 0.1, 4.0)
    addStepper("Sensitivity While Aiming (ADS)", "adsSensitivityScale", s.adsSensitivityScale, 0.05, 0.1, 2.0)
    addStepper("Sensitivity While Scoped", "scopedSensitivityScale", s.scopedSensitivityScale, 0.05, 0.1, 2.0)

    addSectionHeader(scroll, "CONTROLS & GAMEPLAY", order, C.allyCyan)
    order += 1
    addToggle("Auto Sprint", "autoSprint", s.autoSprint)
    addToggle("Easy Slide", "easySlide", s.easySlide)
    addToggle("Quick Attack Keeping", "quickAttackKeeping", s.quickAttackKeeping)
    addToggle("Easy Quick Attack", "easyQuickAttack", s.easyQuickAttack)
    addToggle("Scroll Equip (Mouse Wheel)", "scrollEquip", s.scrollEquip)
    addToggle("Aiming Animation", "aimingAnimation", s.aimingAnimation)
    addToggle("Dark Flashbang", "darkFlashbang", s.darkFlashbang)
    addToggle("Swap HUD Corners (HP <-> Ammo)", "swapHudCorners", s.swapHudCorners)

    addSectionHeader(scroll, "CROSSHAIR, SCOPE & HITMARKER", order, C.keysGold)
    order += 1
    addToggle("Crosshair Center Dot", "crosshairDot", s.crosshairDot)
    addToggle("Crosshair Bars (4)", "crosshairBars", s.crosshairBars)
    addToggle("Crosshair Circle", "crosshairCircle", s.crosshairCircle)
    addToggle("Crosshair Outline", "crosshairOutline", s.crosshairOutline)
    addStepper("Crosshair Scale", "crosshairScale", s.crosshairScale, 0.1, 0.5, 2.5)
    addToggle("Show Crosshair While Aiming", "showCrosshairWhileAiming", s.showCrosshairWhileAiming)
    addToggle("Show Crosshair While Inspecting", "showCrosshairWhileInspecting", s.showCrosshairWhileInspecting)
    addToggle("Scoped Red Dot", "scopedRedDot", s.scopedRedDot)
    addToggle("Scoped Mil-Dot Bars", "scopedBarsEnabled", s.scopedBarsEnabled)
    addStepper("Hitmarker Scale", "hitmarkerScale", s.hitmarkerScale, 0.1, 0.5, 2.5)
    addToggle("Damage Numbers", "damageNumbersEnabled", s.damageNumbersEnabled)

    addSectionHeader(scroll, "PC KEYBINDS (CLICK TO REBIND)", order, C.allyCyan)
    order += 1
    local actionOrder = KeybindController.GetActionOrder()
    for i = 1, #actionOrder do
        local action = (actionOrder[i] :: unknown) :: KeybindController.BindAction
        local row = addCardRow(scroll, order, 40)
        order += 1
        local lbl = HUDTheme.MakeLabel(row, "Action", action, F.uiBold, 13, C.textPrimary)
        lbl.Size = UDim2.fromScale(0.68, 1)
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        local isListening = KeybindController.IsListening() == action
        local btn = HUDTheme.MakeButton(
            row,
            "Bind",
            if isListening then "PRESS KEY..." else KeybindController.GetBindName(action),
            if isListening then C.keysGold else C.panelDark,
            12
        )
        btn.Position = UDim2.fromScale(0.72, 0.1)
        btn.Size = UDim2.fromScale(0.26, 0.8)
        btn.Activated:Connect(function()
            KeybindController.BeginListeningForRebind(action)
            MenusUI.Refresh()
        end)
    end
end

function MenusUI.Mount(parentGui: ScreenGui): ()
    if modalRoot ~= nil then
        return
    end

    local root = Instance.new("Frame")
    root.Name = "MainMenuModal"
    root.AnchorPoint = Vector2.new(0.5, 0.5)
    root.Position = UDim2.fromScale(0.5, 0.52)
    root.Size = UDim2.fromScale(0.72, 0.74)
    root.BackgroundColor3 = C.panelDark
    root.BackgroundTransparency = 0.04
    root.BorderSizePixel = 0
    root.Visible = false
    root.ZIndex = 30
    HUDTheme.AddCorner(root, HUDTheme.Tokens.radii.card)
    HUDTheme.AddStroke(root, C.borderSubtle, 2, 0.1)
    HUDTheme.AddPadding(root, 14)
    root.Parent = parentGui
    modalRoot = root

    -- WHY: Modal=true TextButton instructs Roblox's CameraModule to release LockFirstPerson cursor cleanly while open
    local modalUnlock = Instance.new("TextButton")
    modalUnlock.Name = "CursorUnlockModal"
    modalUnlock.Size = UDim2.fromOffset(1, 1)
    modalUnlock.BackgroundTransparency = 1
    modalUnlock.Text = ""
    modalUnlock.Modal = true
    modalUnlock.AutoButtonColor = false
    modalUnlock.Active = true
    modalUnlock.ZIndex = 1
    modalUnlock.Parent = root

    local sizeC = Instance.new("UISizeConstraint")
    sizeC.MinSize = Vector2.new(540, 380)
    sizeC.MaxSize = Vector2.new(1080, 740)
    sizeC.Parent = root

    local header = Instance.new("Frame")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, 44)
    header.BackgroundTransparency = 1
    header.Parent = root

    tabTitleLabel = HUDTheme.MakeLabel(header, "Title", "PLAY", F.numeric, 24, C.textPrimary)
    if tabTitleLabel ~= nil then
        tabTitleLabel.Size = UDim2.fromScale(0.32, 1)
        tabTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
    end

    local tabBar = Instance.new("Frame")
    tabBar.Position = UDim2.fromScale(0.33, 0)
    tabBar.Size = UDim2.fromScale(0.58, 1)
    tabBar.BackgroundTransparency = 1
    tabBar.Parent = header

    local tLayout = Instance.new("UIListLayout")
    tLayout.FillDirection = Enum.FillDirection.Horizontal
    tLayout.Padding = UDim.new(0, 6)
    tLayout.Parent = tabBar

    for _, tabId in { "Play", "Weapons", "Shop", "Tasks", "Ranked", "Settings" } do
        local tb = HUDTheme.MakeButton(tabBar, `Tab_{tabId}`, string.upper(tabId), C.cardSlate, 12)
        tb.Size = UDim2.fromScale(0.155, 0.9)
        tb.Activated:Connect(function()
            MenusUI.Open(tabId)
        end)
    end

    local closeBtn = HUDTheme.MakeButton(header, "Close", "X", C.dangerRed, 16)
    closeBtn.Position = UDim2.fromScale(0.93, 0.05)
    closeBtn.Size = UDim2.fromScale(0.07, 0.9)
    closeBtn.Activated:Connect(function()
        MenusUI.Close()
    end)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "ContentScroll"
    scroll.Position = UDim2.fromOffset(0, 52)
    scroll.Size = UDim2.new(1, 0, 1, -52)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ScrollBarThickness = 6
    scroll.Parent = root
    contentScroll = scroll

    local sLayout = Instance.new("UIListLayout")
    sLayout.FillDirection = Enum.FillDirection.Vertical
    sLayout.Padding = UDim.new(0, 8)
    sLayout.SortOrder = Enum.SortOrder.LayoutOrder
    sLayout.Parent = scroll

    -- Match Phase Overlay (MapVote / RankedBan / LoadoutPick)
    local pRoot = Instance.new("Frame")
    pRoot.Name = "MatchPhaseOverlay"
    pRoot.AnchorPoint = Vector2.new(0.5, 0.5)
    pRoot.Position = UDim2.fromScale(0.5, 0.52)
    pRoot.Size = UDim2.fromScale(0.58, 0.56)
    pRoot.BackgroundColor3 = C.panelDark
    pRoot.BackgroundTransparency = 0.05
    pRoot.BorderSizePixel = 0
    pRoot.Visible = false
    pRoot.ZIndex = 24
    HUDTheme.AddCorner(pRoot, HUDTheme.Tokens.radii.card)
    HUDTheme.AddStroke(pRoot, C.allyCyan, 2, 0.1)
    HUDTheme.AddPadding(pRoot, 14)
    pRoot.Parent = parentGui
    phaseOverlayRoot = pRoot

    local phaseModalUnlock = Instance.new("TextButton")
    phaseModalUnlock.Name = "PhaseCursorUnlockModal"
    phaseModalUnlock.Size = UDim2.fromOffset(1, 1)
    phaseModalUnlock.BackgroundTransparency = 1
    phaseModalUnlock.Text = ""
    phaseModalUnlock.Modal = true
    phaseModalUnlock.AutoButtonColor = false
    phaseModalUnlock.Active = true
    phaseModalUnlock.ZIndex = 1
    phaseModalUnlock.Parent = pRoot

    phaseTitleLabel = HUDTheme.MakeLabel(pRoot, "Title", "MAP VOTE", F.numeric, 22, C.keysGold)
    if phaseTitleLabel ~= nil then
        phaseTitleLabel.Size = UDim2.new(1, 0, 0, 30)
    end
    phaseSubLabel = HUDTheme.MakeLabel(pRoot, "Sub", "Choose next arena", F.uiBold, 13, C.textMuted)
    if phaseSubLabel ~= nil then
        phaseSubLabel.Position = UDim2.fromOffset(0, 32)
        phaseSubLabel.Size = UDim2.new(1, 0, 0, 22)
    end

    local pScroll = Instance.new("ScrollingFrame")
    pScroll.Position = UDim2.fromOffset(0, 60)
    pScroll.Size = UDim2.new(1, 0, 1, -60)
    pScroll.BackgroundTransparency = 1
    pScroll.BorderSizePixel = 0
    pScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    pScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    pScroll.ScrollBarThickness = 6
    pScroll.Parent = pRoot
    phaseScroll = pScroll

    local pLayout = Instance.new("UIListLayout")
    pLayout.FillDirection = Enum.FillDirection.Vertical
    pLayout.Padding = UDim.new(0, 8)
    pLayout.SortOrder = Enum.SortOrder.LayoutOrder
    pLayout.Parent = pScroll

    KeybindController.OnRebind(function()
        if ClientState.IsMenuOpen and activeTab == "Settings" then
            MenusUI.Refresh()
        end
    end)
end

function MenusUI.Open(tabName: string?): ()
    if modalRoot == nil then
        return
    end
    if tabName ~= nil and tabName ~= "" then
        activeTab = tabName
    end
    ClientState.IsMenuOpen = true
    ClientState.OpenMenuName = activeTab
    modalRoot.Visible = true
    MenusUI.Refresh()
end

function MenusUI.OpenWeaponsTrial(): ()
    rangeTrialMode = true
    MenusUI.Open("Weapons")
end

function MenusUI.Close(): ()
    if modalRoot == nil then
        return
    end
    ClientState.IsMenuOpen = false
    ClientState.OpenMenuName = ""
    modalRoot.Visible = false
    KeybindController.CancelListeningForRebind()
end

function MenusUI.Toggle(tabName: string?): ()
    if ClientState.IsMenuOpen and (tabName == nil or tabName == activeTab) then
        MenusUI.Close()
    else
        MenusUI.Open(tabName or activeTab)
    end
end

function MenusUI.Refresh(): ()
    if contentScroll == nil or tabTitleLabel == nil or not ClientState.IsMenuOpen then
        return
    end
    clearChildren(contentScroll)
    tabTitleLabel.Text = string.upper(activeTab)
    if activeTab == "Play" then
        renderPlayTab(contentScroll)
    elseif activeTab == "Weapons" then
        renderWeaponsTab(contentScroll)
    elseif activeTab == "Shop" then
        renderShopTab(contentScroll)
    elseif activeTab == "Tasks" then
        renderTasksTab(contentScroll)
    elseif activeTab == "Ranked" then
        renderRankedTab(contentScroll)
    elseif activeTab == "Settings" then
        renderSettingsTab(contentScroll)
    end
end

function MenusUI.RefreshPhaseOverlay(): ()
    if phaseOverlayRoot == nil or phaseScroll == nil or phaseTitleLabel == nil or phaseSubLabel == nil then
        return
    end
    local phase = ClientState.Match.phase
    local shouldShow = phase == "MapVote" or phase == "RankedBan" or phase == "LoadoutPick"
    phaseOverlayRoot.Visible = shouldShow
    if not shouldShow then
        return
    end

    clearChildren(phaseScroll)
    local order = 1

    if phase == "MapVote" then
        phaseTitleLabel.Text = loc("HUD_MAP_VOTE")
        phaseSubLabel.Text = "Select an arena for this match"
        for _, mapId in ClientState.MapVote.candidates do
            local mDef = MapRegistry.Get(mapId)
            local votes = ClientState.MapVote.counts[mapId] or 0
            local row = addCardRow(phaseScroll, order, 48)
            order += 1
            local name = if mDef ~= nil then mDef.name else mapId
            local diff = if mDef ~= nil then mDef.difficulty else "Medium"
            local btn = HUDTheme.MakeButton(row, `Vote_{mapId}`, `{name} [{diff}]  —  {votes} VOTES`, C.cardHover, 14)
            btn.Size = UDim2.fromScale(1, 1)
            btn.Activated:Connect(function()
                Remotes.Get("MapVoteSubmit"):FireServer(mapId)
            end)
        end
    elseif phase == "RankedBan" then
        phaseTitleLabel.Text = loc("HUD_RANKED_BAN")
        phaseSubLabel.Text = `Ban 1 Map & 2 Weapons • Banned Maps: {#ClientState.RankedBan.bannedMaps}`
        for _, mapId in ClientState.RankedBan.proposedMaps do
            local banned = table.find(ClientState.RankedBan.bannedMaps, mapId) ~= nil
            local mDef = MapRegistry.Get(mapId)
            local row = addCardRow(phaseScroll, order, 42)
            order += 1
            local btn = HUDTheme.MakeButton(
                row,
                `BanMap_{mapId}`,
                if banned then `BANNED: {if mDef ~= nil then mDef.name else mapId}` else `BAN MAP: {if mDef ~= nil then mDef.name else mapId}`,
                if banned then C.dangerRed else C.cardHover,
                13
            )
            btn.Size = UDim2.fromScale(1, 1)
            btn.Activated:Connect(function()
                if not banned then
                    Remotes.Get("RankedBanSubmit"):FireServer("Map", mapId)
                end
            end)
        end
        addSectionHeader(phaseScroll, "BAN KEY WEAPONS", order, C.rankedPurple)
        order += 1
        for _, wId in { "sniper", "katana", "scythe", "energy_rifle", "flamethrower", "rpg", "paintball_gun", "riot_shield", "medkit", "freeze_ray" } do
            local spec = WeaponConfig.Get(wId)
            if spec ~= nil then
                local banned = ClientState.RankedBan.bannedWeapons[wId] == true
                local row = addCardRow(phaseScroll, order, 38)
                order += 1
                local btn = HUDTheme.MakeButton(
                    row,
                    `BanW_{wId}`,
                    if banned then `BANNED: {spec.name}` else `BAN: {spec.name}`,
                    if banned then C.dangerRed else C.cardHover,
                    12
                )
                btn.Size = UDim2.fromScale(1, 1)
                btn.Activated:Connect(function()
                    if not banned then
                        Remotes.Get("RankedBanSubmit"):FireServer("Weapon", wId)
                    end
                end)
            end
        end
    elseif phase == "LoadoutPick" then
        phaseTitleLabel.Text = loc("HUD_LOADOUT_PICK")
        phaseSubLabel.Text = `Swaps Used: {ClientState.Match.swapsUsed} / {ClientState.Match.maxSwaps}`
        local readyRow = addCardRow(phaseScroll, order, 46)
        order += 1
        local readyBtn = HUDTheme.MakeButton(readyRow, "ReadyStartRound", "READY — START ROUND NOW", C.healthGreen, 15)
        readyBtn.Size = UDim2.fromScale(1, 1)
        readyBtn.Activated:Connect(function()
            Remotes.Get("LoadoutSubmit"):FireServer(0, "READY")
        end)
        local function renderPickSlot(slotIdx: number, slotName: WeaponConfig.WeaponSlot, heading: string): ()
            addSectionHeader(phaseScroll, heading, order, C.allyCyan)
            order += 1
            for _, spec in WeaponConfig.GetBySlot(slotName) do
                local owned = ClientState.Profile.ownedWeapons[spec.id] == true or spec.keyCost == 0
                local banned = ClientState.Match.bannedWeapons[spec.id] == true
                if owned then
                    local equipped = ClientState.Profile.equippedLoadout[slotIdx] == spec.id
                    local row = addCardRow(phaseScroll, order, 38)
                    order += 1
                    local btn = HUDTheme.MakeButton(
                        row,
                        `Pick_{spec.id}`,
                        if banned then `BANNED: {spec.name}` elseif equipped then `EQUIPPED: {spec.name}` else spec.name,
                        if banned then C.dangerRed elseif equipped then C.healthGreen else C.cardHover,
                        12
                    )
                    btn.Size = UDim2.fromScale(1, 1)
                    btn.Activated:Connect(function()
                        if not banned and not equipped then
                            Remotes.Get("LoadoutSubmit"):FireServer(slotIdx, spec.id)
                        end
                    end)
                end
            end
        end
        renderPickSlot(1, "Primary", "SLOT 1: PRIMARY")
        renderPickSlot(2, "Secondary", "SLOT 2: SECONDARY")
        renderPickSlot(3, "Melee", "SLOT 3: MELEE")
        renderPickSlot(4, "Utility", "SLOT 4: UTILITY")
    end
end

return table.freeze(MenusUI)
