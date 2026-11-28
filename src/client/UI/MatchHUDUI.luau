--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Localization = require(Shared:WaitForChild("Localization"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local ClientState = require(script.Parent.Parent:WaitForChild("ClientState"))
local HUDTheme = require(script.Parent:WaitForChild("HUDTheme"))
local KeybindController = require(script.Parent.Parent:WaitForChild("KeybindController"))

local MatchHUDUI = {}

local C = HUDTheme.Tokens.color
local F = HUDTheme.Tokens.font

local healthFrame: Frame? = nil
local hpFill: Frame? = nil
local shieldFill: Frame? = nil
local hpValueLabel: TextLabel? = nil
local hpTagLabel: TextLabel? = nil

local ammoFrame: Frame? = nil
local equippedNameLabel: TextLabel? = nil
local ammoCountLabel: TextLabel? = nil
local reloadHintLabel: TextLabel? = nil
local quickHintLabel: TextLabel? = nil
local slotCards: { { frame: Frame, stroke: UIStroke, keyLbl: TextLabel, nameLbl: TextLabel, ammoLbl: TextLabel } } = {}

local topScoreFrame: Frame? = nil
local scoreLeftLabel: TextLabel? = nil
local scoreRightLabel: TextLabel? = nil
local timerLabel: TextLabel? = nil
local roundInfoLabel: TextLabel? = nil

local lobbyDockFrame: Frame? = nil
local queueBannerFrame: Frame? = nil
local queueBannerLabel: TextLabel? = nil

local keysAmountLabel: TextLabel? = nil
local ticketsAmountLabel: TextLabel? = nil
local gloryAmountLabel: TextLabel? = nil
local killfeedContainer: Frame? = nil

local centerBannerFrame: Frame? = nil
local centerBannerTitle: TextLabel? = nil
local centerBannerSub: TextLabel? = nil
local centerBannerStroke: UIStroke? = nil
local bannerHideAt = 0

local streakToastFrame: Frame? = nil
local streakToastLabel: TextLabel? = nil
local streakHideAt = 0

local spectateBar: Frame? = nil
local spectateLabel: TextLabel? = nil
local statusStrip: Frame? = nil
local statusLabel: TextLabel? = nil
local scoreboardFrame: Frame? = nil
local scoreboardRowsContainer: Frame? = nil
local streakRecoverBtn: TextButton? = nil

local menuOpenCallback: ((menuName: string) -> ())? = nil

local function loc(key: string): string
    return Localization.Get(key, ClientState.Profile.settings.language)
end

function MatchHUDUI.OnOpenMenu(cb: (menuName: string) -> ()): ()
    menuOpenCallback = cb
end

function MatchHUDUI.ShowBanner(title: string, subtitle: string, accentHex: string?, durationSec: number?): ()
    if centerBannerFrame == nil or centerBannerTitle == nil or centerBannerSub == nil then
        return
    end
    local accent = if accentHex ~= nil then HUDTheme.FromHex(accentHex, C.keysGold) else C.keysGold
    centerBannerTitle.Text = title
    centerBannerTitle.TextColor3 = accent
    centerBannerSub.Text = subtitle
    if centerBannerStroke ~= nil then
        centerBannerStroke.Color = accent
    end
    centerBannerFrame.Visible = true
    bannerHideAt = os.clock() + (durationSec or 3.0)
end

function MatchHUDUI.ShowStreakAnnouncement(message: string, colorHex: string?): ()
    if streakToastFrame == nil or streakToastLabel == nil then
        return
    end
    streakToastLabel.Text = message
    streakToastLabel.TextColor3 = if colorHex ~= nil then HUDTheme.FromHex(colorHex, C.streakOrange) else C.streakOrange
    streakToastFrame.Visible = true
    streakHideAt = os.clock() + 4.5
end

function MatchHUDUI.RefreshKillfeed(): ()
    if killfeedContainer == nil then
        return
    end
    for _, child in killfeedContainer:GetChildren() do
        if child:IsA("Frame") then
            child:Destroy()
        end
    end
    local now = os.clock()
    local shown = 0
    for i = #ClientState.Killfeed, 1, -1 do
        local entry = ClientState.Killfeed[i]
        if (now - entry.createdAt) <= 7.0 and shown < 5 then
            shown += 1
            local row = Instance.new("Frame")
            row.Name = `KF_{i}`
            row.LayoutOrder = shown
            row.Size = UDim2.new(1, 0, 0, 24)
            row.BackgroundColor3 = C.panelDark
            row.BackgroundTransparency = 0.25
            row.BorderSizePixel = 0
            HUDTheme.AddCorner(row, UDim.new(0, 5))
            HUDTheme.AddPadding(row, 4)
            row.Parent = killfeedContainer

            local spec = WeaponConfig.Get(entry.weaponId)
            local wName = if spec ~= nil then spec.name else entry.weaponId
            local hsTag = if entry.isHeadshot then ` [{loc("HUD_KILLFEED_HS")}]` else ""
            local text = `{entry.killerName}  [{wName}]{hsTag}  {entry.victimName}`
            local lbl = HUDTheme.MakeLabel(row, "Text", text, F.uiBold, 12, C.textPrimary)
            lbl.Size = UDim2.fromScale(1, 1)
            lbl.TextXAlignment = Enum.TextXAlignment.Right
            if entry.isHeadshot then
                lbl.TextColor3 = C.hitmarkerCritRed
            end
        end
    end
end

function MatchHUDUI.Mount(parentGui: ScreenGui): ()
    if healthFrame ~= nil then
        return
    end

    -- 1) Health Frame (Default Bottom-Left, swappable)
    local hp = Instance.new("Frame")
    hp.Name = "HealthFrame"
    hp.AnchorPoint = Vector2.new(0, 1)
    hp.Position = UDim2.fromScale(0.02, 0.96)
    hp.Size = UDim2.fromScale(0.22, 0.068)
    hp.BackgroundColor3 = C.panelDark
    hp.BackgroundTransparency = 0.12
    hp.BorderSizePixel = 0
    hp.ZIndex = 5
    HUDTheme.AddCorner(hp, HUDTheme.Tokens.radii.card)
    HUDTheme.AddStroke(hp, C.borderSubtle, 1.5, 0.2)
    HUDTheme.AddPadding(hp, 8)
    hp.Parent = parentGui
    healthFrame = hp

    local hpSizeC = Instance.new("UISizeConstraint")
    hpSizeC.MinSize = Vector2.new(180, 48)
    hpSizeC.MaxSize = Vector2.new(360, 74)
    hpSizeC.Parent = hp

    local hpTag = HUDTheme.MakeLabel(hp, "HPTag", "HP", F.uiBold, 13, C.textMuted)
    hpTag.Size = UDim2.fromScale(0.24, 0.42)
    hpTag.TextXAlignment = Enum.TextXAlignment.Left
    hpTagLabel = hpTag

    local hpVal = HUDTheme.MakeLabel(hp, "HPValue", "150", F.numeric, 26, C.textPrimary)
    hpVal.Position = UDim2.fromScale(0.25, 0)
    hpVal.Size = UDim2.fromScale(0.75, 0.48)
    hpVal.TextXAlignment = Enum.TextXAlignment.Right
    HUDTheme.AddTextStroke(hpVal, 1.5)
    hpValueLabel = hpVal

    local barBg = Instance.new("Frame")
    barBg.Name = "BarBg"
    barBg.Position = UDim2.fromScale(0, 0.56)
    barBg.Size = UDim2.fromScale(1, 0.36)
    barBg.BackgroundColor3 = C.cardSlate
    barBg.BorderSizePixel = 0
    HUDTheme.AddCorner(barBg, HUDTheme.Tokens.radii.bar)
    barBg.Parent = hp

    local fill = Instance.new("Frame")
    fill.Name = "HPFill"
    fill.Size = UDim2.fromScale(1, 1)
    fill.BackgroundColor3 = C.healthGreen
    fill.BorderSizePixel = 0
    HUDTheme.AddCorner(fill, HUDTheme.Tokens.radii.bar)
    fill.Parent = barBg
    hpFill = fill

    local sFill = Instance.new("Frame")
    sFill.Name = "ShieldFill"
    sFill.Size = UDim2.fromScale(0, 0.32)
    sFill.Position = UDim2.fromScale(0, 0)
    sFill.BackgroundColor3 = C.shieldCyan
    sFill.BorderSizePixel = 0
    HUDTheme.AddCorner(sFill, HUDTheme.Tokens.radii.bar)
    sFill.Parent = barBg
    shieldFill = sFill

    -- 2) Ammo & 4-Slot Hotbar Frame (Default Bottom-Right, swappable)
    local ammo = Instance.new("Frame")
    ammo.Name = "AmmoHotbarFrame"
    ammo.AnchorPoint = Vector2.new(1, 1)
    ammo.Position = UDim2.fromScale(0.98, 0.96)
    ammo.Size = UDim2.fromScale(0.26, 0.145)
    ammo.BackgroundColor3 = C.panelDark
    ammo.BackgroundTransparency = 0.12
    ammo.BorderSizePixel = 0
    ammo.ZIndex = 5
    HUDTheme.AddCorner(ammo, HUDTheme.Tokens.radii.card)
    HUDTheme.AddStroke(ammo, C.borderSubtle, 1.5, 0.2)
    HUDTheme.AddPadding(ammo, 8)
    ammo.Parent = parentGui
    ammoFrame = ammo

    local ammoSizeC = Instance.new("UISizeConstraint")
    ammoSizeC.MinSize = Vector2.new(250, 96)
    ammoSizeC.MaxSize = Vector2.new(440, 148)
    ammoSizeC.Parent = ammo

    local wName = HUDTheme.MakeLabel(ammo, "EquippedName", "ASSAULT RIFLE", F.uiBold, 16, C.textPrimary)
    wName.Size = UDim2.fromScale(0.56, 0.24)
    wName.TextXAlignment = Enum.TextXAlignment.Left
    equippedNameLabel = wName

    local ammoLbl = HUDTheme.MakeLabel(ammo, "AmmoCounter", "20 / 100", F.numeric, 24, C.textPrimary)
    ammoLbl.Position = UDim2.fromScale(0.56, 0)
    ammoLbl.Size = UDim2.fromScale(0.44, 0.28)
    ammoLbl.TextXAlignment = Enum.TextXAlignment.Right
    HUDTheme.AddTextStroke(ammoLbl, 1.5)
    ammoCountLabel = ammoLbl

    local reloadLbl = HUDTheme.MakeLabel(ammo, "ReloadHint", "[R] RELOAD", F.uiBold, 12, C.keysGold)
    reloadLbl.Position = UDim2.fromScale(0.56, 0.28)
    reloadLbl.Size = UDim2.fromScale(0.44, 0.16)
    reloadLbl.TextXAlignment = Enum.TextXAlignment.Right
    reloadLbl.Visible = false
    reloadHintLabel = reloadLbl

    local quickLbl = HUDTheme.MakeLabel(ammo, "QuickHints", "[F] MELEE  •  [E] UTILITY", F.uiBold, 12, C.textMuted)
    quickLbl.Position = UDim2.fromScale(0, 0.28)
    quickLbl.Size = UDim2.fromScale(0.56, 0.16)
    quickLbl.TextXAlignment = Enum.TextXAlignment.Left
    quickHintLabel = quickLbl

    local hotbarRow = Instance.new("Frame")
    hotbarRow.Name = "HotbarRow"
    hotbarRow.Position = UDim2.fromScale(0, 0.48)
    hotbarRow.Size = UDim2.fromScale(1, 0.52)
    hotbarRow.BackgroundTransparency = 1
    hotbarRow.Parent = ammo

    local grid = Instance.new("UIGridLayout")
    grid.CellSize = UDim2.new(0.24, -2, 1, 0)
    grid.CellPadding = UDim2.fromOffset(4, 0)
    grid.FillDirection = Enum.FillDirection.Horizontal
    grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
    grid.Parent = hotbarRow

    for slot = 1, 4 do
        local card = Instance.new("Frame")
        card.Name = `Slot{slot}`
        card.BackgroundColor3 = C.cardSlate
        card.BorderSizePixel = 0
        HUDTheme.AddCorner(card, HUDTheme.Tokens.radii.button)
        local stroke = HUDTheme.AddStroke(card, C.borderSubtle, 1.5, 0.3)
        HUDTheme.AddPadding(card, 3)
        card.Parent = hotbarRow

        local keyLbl = HUDTheme.MakeLabel(card, "Key", `{slot}`, F.numeric, 11, C.allyCyan)
        keyLbl.Size = UDim2.fromScale(0.32, 0.34)
        keyLbl.TextXAlignment = Enum.TextXAlignment.Left

        local sAmmo = HUDTheme.MakeLabel(card, "Ammo", "—", F.uiBold, 11, C.textMuted)
        sAmmo.Position = UDim2.fromScale(0.32, 0)
        sAmmo.Size = UDim2.fromScale(0.68, 0.34)
        sAmmo.TextXAlignment = Enum.TextXAlignment.Right

        local sName = HUDTheme.MakeLabel(card, "Weapon", "—", F.uiBold, 11, C.textPrimary)
        sName.Position = UDim2.fromScale(0, 0.38)
        sName.Size = UDim2.fromScale(1, 0.62)
        sName.TextWrapped = true

        table.insert(slotCards, {
            frame = card,
            stroke = stroke,
            keyLbl = keyLbl,
            nameLbl = sName,
            ammoLbl = sAmmo,
        })
    end

    -- 3) Top-Center Match Scoreboard Strip
    local topScore = Instance.new("Frame")
    topScore.Name = "TopScoreTimer"
    topScore.AnchorPoint = Vector2.new(0.5, 0)
    topScore.Position = UDim2.fromScale(0.5, 0.015)
    topScore.Size = UDim2.fromScale(0.28, 0.078)
    topScore.BackgroundColor3 = C.panelDark
    topScore.BackgroundTransparency = 0.1
    topScore.BorderSizePixel = 0
    topScore.ZIndex = 6
    HUDTheme.AddCorner(topScore, HUDTheme.Tokens.radii.card)
    HUDTheme.AddStroke(topScore, C.borderSubtle, 1.5, 0.2)
    HUDTheme.AddPadding(topScore, 6)
    topScore.Parent = parentGui
    topScoreFrame = topScore

    local tsC = Instance.new("UISizeConstraint")
    tsC.MinSize = Vector2.new(250, 52)
    tsC.MaxSize = Vector2.new(440, 82)
    tsC.Parent = topScore

    local sLeft = HUDTheme.MakeLabel(topScore, "ScoreA", "0", F.numeric, 28, C.allyCyan)
    sLeft.Size = UDim2.fromScale(0.26, 0.68)
    scoreLeftLabel = sLeft

    local tLbl = HUDTheme.MakeLabel(topScore, "Timer", "01:30", F.numeric, 22, C.textPrimary)
    tLbl.Position = UDim2.fromScale(0.28, 0)
    tLbl.Size = UDim2.fromScale(0.44, 0.56)
    timerLabel = tLbl

    local rInfo = HUDTheme.MakeLabel(topScore, "RoundInfo", "ROUND 1 • FIRST TO 5", F.uiBold, 11, C.textMuted)
    rInfo.Position = UDim2.fromScale(0.20, 0.58)
    rInfo.Size = UDim2.fromScale(0.60, 0.42)
    roundInfoLabel = rInfo

    local sRight = HUDTheme.MakeLabel(topScore, "ScoreB", "0", F.numeric, 28, C.healthLowRed)
    sRight.Position = UDim2.fromScale(0.74, 0)
    sRight.Size = UDim2.fromScale(0.26, 0.68)
    scoreRightLabel = sRight

    -- 4) Lobby Top Menu Dock (Shown in Lobby / Free-Play)
    local dock = Instance.new("Frame")
    dock.Name = "LobbyMenuDock"
    dock.AnchorPoint = Vector2.new(0.5, 0)
    dock.Position = UDim2.fromScale(0.5, 0.015)
    dock.Size = UDim2.fromScale(0.50, 0.056)
    dock.BackgroundColor3 = C.panelDark
    dock.BackgroundTransparency = 0.1
    dock.BorderSizePixel = 0
    dock.ZIndex = 7
    HUDTheme.AddCorner(dock, HUDTheme.Tokens.radii.card)
    HUDTheme.AddStroke(dock, C.borderSubtle, 1.5, 0.2)
    HUDTheme.AddPadding(dock, 5)
    dock.Parent = parentGui
    lobbyDockFrame = dock

    local dockSizeC = Instance.new("UISizeConstraint")
    dockSizeC.MinSize = Vector2.new(420, 42)
    dockSizeC.MaxSize = Vector2.new(760, 56)
    dockSizeC.Parent = dock

    local dockGrid = Instance.new("UIGridLayout")
    dockGrid.CellSize = UDim2.new(0.16, -2, 1, 0)
    dockGrid.CellPadding = UDim2.fromOffset(4, 0)
    dockGrid.FillDirection = Enum.FillDirection.Horizontal
    dockGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
    dockGrid.Parent = dock

    local dockItems = {
        { id = "Play", key = "MENU_PLAY", suffix = " [M]", color = C.healthGreen },
        { id = "Weapons", key = "MENU_WEAPONS", suffix = "", color = C.cardSlate },
        { id = "Shop", key = "MENU_SHOP", suffix = "", color = C.cardSlate },
        { id = "Tasks", key = "MENU_TASKS", suffix = "", color = C.cardSlate },
        { id = "Ranked", key = "MENU_RANKED", suffix = "", color = C.rankedPurple },
        { id = "Settings", key = "MENU_SETTINGS", suffix = "", color = C.cardSlate },
    }
    for _, item in dockItems do
        local btn = HUDTheme.MakeButton(dock, `Btn_{item.id}`, `{loc(item.key)}{item.suffix}`, item.color, 13)
        btn.Activated:Connect(function()
            if menuOpenCallback ~= nil then
                menuOpenCallback(item.id)
            end
        end)
    end

    -- Queue Banner right below dock
    local qBan = Instance.new("Frame")
    qBan.Name = "QueueBanner"
    qBan.AnchorPoint = Vector2.new(0.5, 0)
    qBan.Position = UDim2.fromScale(0.5, 0.082)
    qBan.Size = UDim2.fromScale(0.28, 0.045)
    qBan.BackgroundColor3 = C.cardSlate
    qBan.BorderSizePixel = 0
    qBan.Visible = false
    qBan.ZIndex = 7
    HUDTheme.AddCorner(qBan, HUDTheme.Tokens.radii.button)
    HUDTheme.AddStroke(qBan, C.allyCyan, 1.5, 0.1)
    qBan.Parent = parentGui
    queueBannerFrame = qBan

    local qLbl = HUDTheme.MakeLabel(qBan, "Text", "QUEUED", F.uiBold, 13, C.textPrimary)
    qLbl.Size = UDim2.fromScale(0.72, 1)
    queueBannerLabel = qLbl

    local qLeave = HUDTheme.MakeButton(qBan, "LeaveBtn", "X", C.dangerRed, 13)
    qLeave.Position = UDim2.fromScale(0.75, 0.1)
    qLeave.Size = UDim2.fromScale(0.22, 0.8)
    qLeave.Activated:Connect(function()
        Remotes.Get("QueueLeave"):FireServer()
    end)

    -- 5) Top-Right Currency Bar + Killfeed
    local topR = Instance.new("Frame")
    topR.Name = "TopRightFrame"
    topR.AnchorPoint = Vector2.new(1, 0)
    topR.Position = UDim2.fromScale(0.98, 0.02)
    topR.Size = UDim2.fromScale(0.24, 0.25)
    topR.BackgroundTransparency = 1
    topR.ZIndex = 6
    topR.Parent = parentGui

    local curBar = Instance.new("Frame")
    curBar.Name = "CurrencyBar"
    curBar.Size = UDim2.new(1, 0, 0, 34)
    curBar.BackgroundColor3 = C.panelDark
    curBar.BackgroundTransparency = 0.12
    curBar.BorderSizePixel = 0
    HUDTheme.AddCorner(curBar, HUDTheme.Tokens.radii.button)
    HUDTheme.AddStroke(curBar, C.borderSubtle, 1.5, 0.2)
    HUDTheme.AddPadding(curBar, 6)
    curBar.Parent = topR

    local kLbl = HUDTheme.MakeLabel(curBar, "Keys", "0 KEYS", F.numeric, 14, C.keysGold)
    kLbl.Size = UDim2.fromScale(0.32, 1)
    keysAmountLabel = kLbl

    local tktLbl = HUDTheme.MakeLabel(curBar, "Tickets", "0 TKT", F.uiBold, 12, C.allyCyan)
    tktLbl.Position = UDim2.fromScale(0.32, 0)
    tktLbl.Size = UDim2.fromScale(0.25, 1)
    ticketsAmountLabel = tktLbl

    local gLbl = HUDTheme.MakeLabel(curBar, "Glory", "0 GLR", F.uiBold, 12, C.rankedPurple)
    gLbl.Position = UDim2.fromScale(0.57, 0)
    gLbl.Size = UDim2.fromScale(0.25, 1)
    gloryAmountLabel = gLbl

    local plusBtn = HUDTheme.MakeButton(curBar, "ShopPlus", "+", C.healthGreen, 18)
    plusBtn.Position = UDim2.fromScale(0.84, 0.05)
    plusBtn.Size = UDim2.fromScale(0.16, 0.9)
    plusBtn.Activated:Connect(function()
        if menuOpenCallback ~= nil then
            menuOpenCallback("Shop")
        end
    end)

    local kf = Instance.new("Frame")
    kf.Name = "Killfeed"
    kf.Position = UDim2.fromOffset(0, 42)
    kf.Size = UDim2.new(1, 0, 1, -42)
    kf.BackgroundTransparency = 1
    kf.Parent = topR
    killfeedContainer = kf

    local kfLayout = Instance.new("UIListLayout")
    kfLayout.FillDirection = Enum.FillDirection.Vertical
    kfLayout.Padding = UDim.new(0, 4)
    kfLayout.SortOrder = Enum.SortOrder.LayoutOrder
    kfLayout.Parent = kf

    -- 6) Center Banner + Streak Toast + Spectate + Status Strip + LostStreak Restore
    local ban = Instance.new("Frame")
    ban.Name = "RoundBanner"
    ban.AnchorPoint = Vector2.new(0.5, 0.5)
    ban.Position = UDim2.fromScale(0.5, 0.22)
    ban.Size = UDim2.fromScale(0.36, 0.11)
    ban.BackgroundColor3 = C.panelDark
    ban.BackgroundTransparency = 0.08
    ban.BorderSizePixel = 0
    ban.Visible = false
    ban.ZIndex = 20
    HUDTheme.AddCorner(ban, HUDTheme.Tokens.radii.card)
    centerBannerStroke = HUDTheme.AddStroke(ban, C.keysGold, 2, 0.05)
    HUDTheme.AddPadding(ban, 8)
    ban.Parent = parentGui
    centerBannerFrame = ban

    local bTitle = HUDTheme.MakeLabel(ban, "Title", "VICTORY", F.numeric, 28, C.keysGold)
    bTitle.Size = UDim2.fromScale(1, 0.58)
    centerBannerTitle = bTitle

    local bSub = HUDTheme.MakeLabel(ban, "Subtitle", "", F.uiBold, 14, C.textPrimary)
    bSub.Position = UDim2.fromScale(0, 0.60)
    bSub.Size = UDim2.fromScale(1, 0.40)
    centerBannerSub = bSub

    local toast = Instance.new("Frame")
    toast.Name = "StreakToast"
    toast.AnchorPoint = Vector2.new(0.5, 0)
    toast.Position = UDim2.fromScale(0.5, 0.11)
    toast.Size = UDim2.fromScale(0.42, 0.048)
    toast.BackgroundColor3 = C.panelDark
    toast.BackgroundTransparency = 0.1
    toast.Visible = false
    toast.ZIndex = 19
    HUDTheme.AddCorner(toast, HUDTheme.Tokens.radii.button)
    HUDTheme.AddStroke(toast, C.streakOrange, 1.5, 0.1)
    toast.Parent = parentGui
    streakToastFrame = toast

    streakToastLabel = HUDTheme.MakeLabel(toast, "Text", "", F.uiBold, 14, C.streakOrange)
    if streakToastLabel ~= nil then
        streakToastLabel.Size = UDim2.fromScale(1, 1)
    end

    local specBar = Instance.new("Frame")
    specBar.Name = "SpectateBar"
    specBar.AnchorPoint = Vector2.new(0.5, 1)
    specBar.Position = UDim2.fromScale(0.5, 0.90)
    specBar.Size = UDim2.fromScale(0.28, 0.048)
    specBar.BackgroundColor3 = C.panelDark
    specBar.Visible = false
    specBar.ZIndex = 15
    HUDTheme.AddCorner(specBar, HUDTheme.Tokens.radii.button)
    HUDTheme.AddStroke(specBar, C.allyCyan, 1.5, 0.1)
    specBar.Parent = parentGui
    spectateBar = specBar

    spectateLabel = HUDTheme.MakeLabel(specBar, "Label", "SPECTATING", F.uiBold, 14, C.allyCyan)
    if spectateLabel ~= nil then
        spectateLabel.Size = UDim2.fromScale(1, 1)
    end

    local stStrip = Instance.new("Frame")
    stStrip.Name = "StatusStrip"
    stStrip.AnchorPoint = Vector2.new(0.5, 1)
    stStrip.Position = UDim2.fromScale(0.5, 0.84)
    stStrip.Size = UDim2.fromScale(0.24, 0.036)
    stStrip.BackgroundColor3 = C.panelDark
    stStrip.BackgroundTransparency = 0.2
    stStrip.Visible = false
    stStrip.ZIndex = 10
    HUDTheme.AddCorner(stStrip, HUDTheme.Tokens.radii.button)
    stStrip.Parent = parentGui
    statusStrip = stStrip

    statusLabel = HUDTheme.MakeLabel(stStrip, "Text", "", F.uiBold, 13, C.textPrimary)
    if statusLabel ~= nil then
        statusLabel.Size = UDim2.fromScale(1, 1)
    end

    local recover = HUDTheme.MakeButton(parentGui, "StreakRecoverBtn", "RESTORE STREAK", C.streakOrange, 13)
    recover.AnchorPoint = Vector2.new(0, 0)
    recover.Position = UDim2.fromScale(0.02, 0.02)
    recover.Size = UDim2.fromOffset(190, 36)
    recover.Visible = false
    recover.ZIndex = 8
    recover.Activated:Connect(function()
        Remotes.Get("TaskContractAction"):FireServer("RecoverWinStreak", "")
    end)
    streakRecoverBtn = recover

    -- 7) Tab Scoreboard Modal
    local sb = Instance.new("Frame")
    sb.Name = "TabScoreboard"
    sb.AnchorPoint = Vector2.new(0.5, 0.5)
    sb.Position = UDim2.fromScale(0.5, 0.5)
    sb.Size = UDim2.fromScale(0.46, 0.44)
    sb.BackgroundColor3 = C.panelDark
    sb.BackgroundTransparency = 0.06
    sb.Visible = false
    sb.ZIndex = 25
    HUDTheme.AddCorner(sb, HUDTheme.Tokens.radii.card)
    HUDTheme.AddStroke(sb, C.borderSubtle, 2, 0.1)
    HUDTheme.AddPadding(sb, 12)
    sb.Parent = parentGui
    scoreboardFrame = sb

    local sbTitle = HUDTheme.MakeLabel(sb, "Title", "MATCH SCOREBOARD", F.numeric, 20, C.textPrimary)
    sbTitle.Size = UDim2.fromScale(1, 0.14)

    local sbList = Instance.new("Frame")
    sbList.Name = "Rows"
    sbList.Position = UDim2.fromScale(0, 0.16)
    sbList.Size = UDim2.fromScale(1, 0.84)
    sbList.BackgroundTransparency = 1
    sbList.Parent = sb
    scoreboardRowsContainer = sbList

    local sbLayout = Instance.new("UIListLayout")
    sbLayout.FillDirection = Enum.FillDirection.Vertical
    sbLayout.Padding = UDim.new(0, 4)
    sbLayout.Parent = sbList
end

function MatchHUDUI.Update(dt: number): ()
    if healthFrame == nil or ammoFrame == nil then
        return
    end
    local now = os.clock()
    local settings = ClientState.Profile.settings

    -- Swap HUD corners setting (Bottom-Left HP <-> Bottom-Right Ammo/Hotbar)
    if settings.swapHudCorners then
        healthFrame.AnchorPoint = Vector2.new(1, 1)
        healthFrame.Position = UDim2.fromScale(0.98, 0.96)
        ammoFrame.AnchorPoint = Vector2.new(0, 1)
        ammoFrame.Position = UDim2.fromScale(0.02, 0.96)
    else
        healthFrame.AnchorPoint = Vector2.new(0, 1)
        healthFrame.Position = UDim2.fromScale(0.02, 0.96)
        ammoFrame.AnchorPoint = Vector2.new(1, 1)
        ammoFrame.Position = UDim2.fromScale(0.98, 0.96)
    end

    -- Health & Shield bar
    local maxHp = math.max(1, ClientState.MaxHealth)
    local curHp = math.clamp(ClientState.CurrentHealth, 0, maxHp + 100)
    local hpFrac = math.clamp(curHp / maxHp, 0, 1)
    if hpValueLabel ~= nil then
        hpValueLabel.Text = `{math.ceil(curHp)}`
    end
    if hpTagLabel ~= nil then
        hpTagLabel.Text = loc("HUD_HP")
    end
    if hpFill ~= nil then
        hpFill.Size = UDim2.fromScale(hpFrac, 1)
        hpFill.BackgroundColor3 = if curHp <= 45 then C.healthLowRed else C.healthGreen
    end
    if shieldFill ~= nil then
        local maxShield = ClientState.Match.maxShieldHp
        local sFrac = if maxShield > 0 then math.clamp(ClientState.Match.shieldHp / maxShield, 0, 1) else 0
        shieldFill.Size = UDim2.fromScale(sFrac, 0.34)
    end

    -- Equipped Weapon + 4-Slot Hotbar
    local activeSlot = ClientState.EquippedSlot
    local spec = ClientState.GetEquippedSpec()
    local box = ClientState.SlotAmmo[activeSlot]
    if equippedNameLabel ~= nil then
        equippedNameLabel.Text = string.upper(spec.name)
    end
    if ammoCountLabel ~= nil and box ~= nil then
        if box.isReloading then
            ammoCountLabel.Text = "..."
        elseif spec.magSize <= 0 then
            ammoCountLabel.Text = "∞"
        elseif spec.reserveAmmo <= 0 then
            ammoCountLabel.Text = `{box.mag}`
        else
            ammoCountLabel.Text = `{box.mag} / {box.reserve}`
        end
    end
    if reloadHintLabel ~= nil and box ~= nil then
        reloadHintLabel.Text = loc("HUD_RELOAD")
        reloadHintLabel.Visible = spec.magSize > 0 and spec.reloadTimeSec > 0 and box.mag <= math.floor(spec.magSize * 0.2) and not box.isReloading
    end
    if quickHintLabel ~= nil then
        local mKey = KeybindController.GetBindName("QuickMelee")
        local uKey = KeybindController.GetBindName("QuickUtility")
        quickHintLabel.Text = `[{mKey}] MELEE  •  [{uKey}] UTILITY`
    end

    for slot = 1, 4 do
        local card = slotCards[slot]
        local sSpec = ClientState.GetSlotSpec(slot)
        local sBox = ClientState.SlotAmmo[slot]
        local isSelected = slot == activeSlot
        card.stroke.Color = if isSelected then C.allyCyan else C.borderSubtle
        card.stroke.Thickness = if isSelected then 2.2 else 1.2
        card.frame.BackgroundColor3 = if isSelected then C.cardHover else C.cardSlate
        if slot == 3 then
            card.keyLbl.Text = `{slot}/{KeybindController.GetBindName("QuickMelee")}`
        elseif slot == 4 then
            card.keyLbl.Text = `{slot}/{KeybindController.GetBindName("QuickUtility")}`
        else
            card.keyLbl.Text = `{slot}`
        end
        if sSpec ~= nil and sBox ~= nil then
            card.nameLbl.Text = sSpec.name
            card.ammoLbl.Text = if sSpec.magSize <= 0 then "∞" else `{sBox.mag}`
        else
            card.nameLbl.Text = "—"
            card.ammoLbl.Text = "—"
        end
    end

    -- Top-Center Scoreboard vs Lobby Dock
    local inMatch = ClientState.Match.active
    if topScoreFrame ~= nil then
        topScoreFrame.Visible = inMatch
    end
    if lobbyDockFrame ~= nil then
        lobbyDockFrame.Visible = not inMatch
    end
    if inMatch then
        local myTeam = ClientState.Match.localTeam
        local oppTeam = if myTeam == 1 then 2 else 1
        local myScore = ClientState.Match.scores[myTeam] or 0
        local oppScore = ClientState.Match.scores[oppTeam] or 0
        if scoreLeftLabel ~= nil then
            scoreLeftLabel.Text = `{myScore}`
        end
        if scoreRightLabel ~= nil then
            scoreRightLabel.Text = `{oppScore}`
        end
        if timerLabel ~= nil then
            local rem = math.max(0, math.ceil(ClientState.Match.phaseEndsAt - now))
            local mins = rem // 60
            local secs = rem % 60
            local mStr = if mins < 10 then `0{mins}` else `{mins}`
            local sStr = if secs < 10 then `0{secs}` else `{secs}`
            timerLabel.Text = `{mStr}:{sStr}`
        end
        if roundInfoLabel ~= nil then
            if ClientState.Match.phase == "RoundCountdown" then
                roundInfoLabel.Text = `ROUND {ClientState.Match.roundNumber} • GET READY`
                roundInfoLabel.TextColor3 = C.keysGold
            elseif ClientState.Match.isSuddenDeath then
                roundInfoLabel.Text = loc("HUD_SUDDEN_DEATH")
                roundInfoLabel.TextColor3 = C.healthLowRed
            elseif ClientState.Match.isMatchPoint then
                roundInfoLabel.Text = loc("HUD_MATCH_POINT")
                roundInfoLabel.TextColor3 = C.keysGold
            else
                roundInfoLabel.Text = `{loc("HUD_ROUND")} {ClientState.Match.roundNumber} • FIRST TO {ClientState.Match.roundsToWin}`
                roundInfoLabel.TextColor3 = C.textMuted
            end
        end
    end

    -- Queue banner
    if queueBannerFrame ~= nil and queueBannerLabel ~= nil then
        local qId = ClientState.Queue.currentQueue
        queueBannerFrame.Visible = not inMatch and qId ~= nil and qId ~= ""
        if qId ~= nil then
            local count = ClientState.Queue.counts[qId] or 1
            queueBannerLabel.Text = `QUEUED: {string.upper(qId)} ({count})`
        end
    end

    -- Top-Right Currencies
    local prof = ClientState.Profile
    if keysAmountLabel ~= nil then
        keysAmountLabel.Text = `{prof.keys} {loc("HUD_KEYS")}`
    end
    if ticketsAmountLabel ~= nil then
        ticketsAmountLabel.Text = `{prof.skinTickets} TKT`
    end
    if gloryAmountLabel ~= nil then
        gloryAmountLabel.Text = `{prof.glory} GLR`
    end

    -- Lost Streak restore button in Lobby
    if streakRecoverBtn ~= nil then
        local lost = prof.lostStreak
        local canRecover = not inMatch and lost ~= nil and lost.count > 0
        streakRecoverBtn.Visible = canRecover
        if canRecover and lost ~= nil then
            local costs = GameConfig.WIN_STREAK_RECOVERY_KEYS
            local idx = math.clamp(lost.recoveriesUsed + 1, 1, #costs)
            streakRecoverBtn.Text = `{loc("STREAK_RESTORE")} ({lost.count}) • {costs[idx]}K`
        end
    end

    -- Timed Banners & Spectate & Status Strip
    if centerBannerFrame ~= nil and centerBannerFrame.Visible and now >= bannerHideAt then
        centerBannerFrame.Visible = false
    end
    if streakToastFrame ~= nil and streakToastFrame.Visible and now >= streakHideAt then
        streakToastFrame.Visible = false
    end
    if spectateBar ~= nil and spectateLabel ~= nil then
        spectateBar.Visible = ClientState.Spectate.active
        if ClientState.Spectate.active and ClientState.Spectate.targetUserId ~= nil then
            local targetPlr = Players:GetPlayerByUserId(ClientState.Spectate.targetUserId)
            local name = if targetPlr ~= nil then targetPlr.DisplayName else "ALLY"
            spectateLabel.Text = `SPECTATING: {name}`
        end
    end
    if statusStrip ~= nil and statusLabel ~= nil then
        local badges: { string } = {}
        if (ClientState.ActiveStatusEffects.Freeze or 0) > now then
            table.insert(badges, loc("STATUS_FROZEN"))
        end
        if (ClientState.ActiveStatusEffects.Burn or 0) > now then
            table.insert(badges, loc("STATUS_BURNING"))
        end
        if (ClientState.ActiveStatusEffects.Blind or 0) > now then
            table.insert(badges, loc("STATUS_BLINDED"))
        end
        if (ClientState.ActiveStatusEffects.SpeedBoost or 0) > now then
            table.insert(badges, "WAR HORN +25%")
        end
        if ClientState.RangeTrashPromptVisible then
            table.insert(badges, loc("RANGE_TRIAL_HINT"))
        end
        statusStrip.Visible = #badges > 0
        if #badges > 0 then
            statusLabel.Text = table.concat(badges, "  •  ")
        end
    end

    -- Tab Scoreboard
    if scoreboardFrame ~= nil and scoreboardRowsContainer ~= nil then
        local open = ClientState.IsScoreboardOpen
        if scoreboardFrame.Visible ~= open then
            scoreboardFrame.Visible = open
            if open then
                for _, child in scoreboardRowsContainer:GetChildren() do
                    if child:IsA("Frame") then
                        child:Destroy()
                    end
                end
                for _, plr in Players:GetPlayers() do
                    local row = Instance.new("Frame")
                    row.Size = UDim2.new(1, 0, 0, 28)
                    row.BackgroundColor3 = C.cardSlate
                    row.BorderSizePixel = 0
                    HUDTheme.AddCorner(row, UDim.new(0, 4))
                    HUDTheme.AddPadding(row, 6)
                    row.Parent = scoreboardRowsContainer

                    local team = ClientState.Match.teams[tostring(plr.UserId)] or 0
                    local kills = ClientState.Match.kills[tostring(plr.UserId)] or 0
                    local teamTag = if team > 0 then `T{team}` else "LOBBY"
                    local lbl = HUDTheme.MakeLabel(row, "Info", `{plr.DisplayName}   |   {teamTag}   |   {kills} KILLS`, F.uiBold, 13, C.textPrimary)
                    lbl.Size = UDim2.fromScale(1, 1)
                    lbl.TextXAlignment = Enum.TextXAlignment.Left
                end
                if ClientState.Match.teams["-1"] ~= nil then
                    local row = Instance.new("Frame")
                    row.Size = UDim2.new(1, 0, 0, 28)
                    row.BackgroundColor3 = C.cardSlate
                    row.BorderSizePixel = 0
                    HUDTheme.AddCorner(row, UDim.new(0, 4))
                    HUDTheme.AddPadding(row, 6)
                    row.Parent = scoreboardRowsContainer

                    local botKills = ClientState.Match.kills["-1"] or 0
                    local botName = if ClientState.Match.botName ~= "" then ClientState.Match.botName else "RIVALS Bot"
                    local lbl = HUDTheme.MakeLabel(row, "Info", `{botName}   |   T{ClientState.Match.teams["-1"]}   |   {botKills} KILLS`, F.uiBold, 13, C.healthLowRed)
                    lbl.Size = UDim2.fromScale(1, 1)
                    lbl.TextXAlignment = Enum.TextXAlignment.Left
                end
            end
        end
    end

    -- Gentle killfeed expiry tick
    if #ClientState.Killfeed > 0 and math.floor(now * 2) ~= math.floor((now - dt) * 2) then
        MatchHUDUI.RefreshKillfeed()
    end
end

return table.freeze(MatchHUDUI)
