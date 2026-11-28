--!strict

export type LanguageCode = "EN" | "VI"

local EN: { [string]: string } = table.freeze({
    HUD_HP = "HP",
    HUD_AMMO = "AMMO",
    HUD_ROUND = "ROUND",
    HUD_MATCH_POINT = "MATCH POINT",
    HUD_SUDDEN_DEATH = "SUDDEN DEATH",
    HUD_KEYS = "KEYS",
    HUD_KILLFEED_HS = "HEADSHOT",
    HUD_QUICK_MELEE = "[F] MELEE",
    HUD_QUICK_UTILITY = "[G] UTILITY",
    HUD_RELOAD = "[R] RELOAD",
    HUD_SCOPED_HINT = "SCOPED",
    HUD_LOADOUT_PICK = "CHOOSE LOADOUT",
    HUD_MAP_VOTE = "VOTE MAP",
    HUD_RANKED_BAN = "BAN PHASE",
    HUD_WAITING_OPPONENT = "WAITING FOR PLAYERS",
    MENU_PLAY = "PLAY",
    MENU_WEAPONS = "WEAPONS",
    MENU_SHOP = "SHOP",
    MENU_TASKS = "TASKS",
    MENU_RANKED = "RANKED",
    MENU_SETTINGS = "SETTINGS",
    MENU_PASS = "SEASON PASS",
    MENU_CONTRACTS = "CONTRACTS",
    SHOP_DAILY_RESET = "DAILY RESET 00:00 UTC",
    SHOP_FREE_DAILY = "FREE DAILY",
    SHOP_REFRESH = "REFRESH",
    SHOP_BUY_KEYS = "BUY WITH KEYS",
    SHOP_BUY_TICKETS = "BUY WITH TICKETS",
    STREAK_LOST_PREFIX = "WIN STREAK ENDED:",
    STREAK_RESTORE = "RESTORE STREAK",
    TASK_BEG_PLAY_1 = "Play 1 Duel",
    TASK_BEG_ELIM_3 = "Eliminate 3 Players",
    TASK_BEG_WIN_1 = "Win 1 Duel",
    TASK_BEG_HS_3 = "Land 3 Headshots",
    TASK_BEG_ROUNDS_5 = "Win 5 Rounds",
    TASK_BEG_UNLOCK_1 = "Unlock 1 Weapon",
    TASK_BEG_ELIM_10 = "Eliminate 10 Players",
    TASK_BEG_PLAY_5 = "Play 5 Duels",
    TASK_BEG_WIN_3 = "Win 3 Duels",
    TASK_DAILY_PLAY_5 = "Play 5 Duels",
    TASK_DAILY_ELIM_15 = "Eliminate 15 Players",
    TASK_DAILY_WIN_2 = "Win 2 Duels",
    TASK_BONUS_PLAY_12 = "Play 12 Duels",
    TASK_BONUS_ELIM_40 = "Eliminate 40 Players",
    TASK_BONUS_WIN_12 = "Win 12 Duels",
    RANKED_LOCKED_3P = "Third-Person disabled in Ranked",
    RANKED_PARTY_GAP = "Party ELO difference too large",
    RANKED_NEMESIS_3V3 = "Nemesis+ must queue Ranked 3v3",
    RANGE_TRIAL_HINT = "Press [Q] or Interact to try any weapon",
    RANGE_BOSS_UNLOCK = "Secret Boss Arena Unlocked!",
    STATUS_FROZEN = "FROZEN",
    STATUS_BURNING = "BURNING",
    STATUS_BLINDED = "BLINDED",
    STATUS_SHIELDED = "SHIELD",
    RESULT_VICTORY = "VICTORY",
    RESULT_DEFEAT = "DEFEAT",
})

local VI: { [string]: string } = table.freeze({
    HUD_HP = "MÁU",
    HUD_AMMO = "ĐẠN",
    HUD_ROUND = "HIỆP",
    HUD_MATCH_POINT = "ĐIỂM QUYẾT ĐỊNH",
    HUD_SUDDEN_DEATH = "SINH TỬ",
    HUD_KEYS = "CHÌA KHÓA",
    HUD_KILLFEED_HS = "BẮN ĐẦU",
    HUD_QUICK_MELEE = "[F] CẬN CHIẾN",
    HUD_QUICK_UTILITY = "[G] TRANG BỊ",
    HUD_RELOAD = "[R] NẠP ĐẠN",
    HUD_SCOPED_HINT = "NGẮM ỐNG",
    HUD_LOADOUT_PICK = "CHỌN VŨ KHÍ",
    HUD_MAP_VOTE = "BÌNH CHỌN BẢN ĐỒ",
    HUD_RANKED_BAN = "CẤM BẢN ĐỒ & VŨ KHÍ",
    HUD_WAITING_OPPONENT = "ĐANG CHỜ NGƯỜI CHƠI",
    MENU_PLAY = "CHƠI NGAY",
    MENU_WEAPONS = "KHO VŨ KHÍ",
    MENU_SHOP = "CỬA HÀNG",
    MENU_TASKS = "NHIỆM VỤ",
    MENU_RANKED = "ĐẤU HẠNG",
    MENU_SETTINGS = "CÀI ĐẶT",
    MENU_PASS = "THẺ MÙA",
    MENU_CONTRACTS = "HỢP ĐỒNG",
    SHOP_DAILY_RESET = "LÀM MỚI LÚC 00:00 UTC",
    SHOP_FREE_DAILY = "MIỄN PHÍ HÔM NAY",
    SHOP_REFRESH = "LÀM MỚI",
    SHOP_BUY_KEYS = "MUA BẰNG CHÌA KHÓA",
    SHOP_BUY_TICKETS = "MUA BẰNG VÉ SKIN",
    STREAK_LOST_PREFIX = "CHUỖI THẮNG BỊ CHẶN:",
    STREAK_RESTORE = "KHÔI PHỤC CHUỖI",
    TASK_BEG_PLAY_1 = "Chơi 1 trận đấu",
    TASK_BEG_ELIM_3 = "Hạ gục 3 đối thủ",
    TASK_BEG_WIN_1 = "Thắng 1 trận đấu",
    TASK_BEG_HS_3 = "Bắn trúng đầu 3 lần",
    TASK_BEG_ROUNDS_5 = "Thắng 5 hiệp",
    TASK_BEG_UNLOCK_1 = "Mở khóa 1 vũ khí",
    TASK_BEG_ELIM_10 = "Hạ gục 10 đối thủ",
    TASK_BEG_PLAY_5 = "Chơi 5 trận đấu",
    TASK_BEG_WIN_3 = "Thắng 3 trận đấu",
    TASK_DAILY_PLAY_5 = "Chơi 5 trận đấu",
    TASK_DAILY_ELIM_15 = "Hạ gục 15 đối thủ",
    TASK_DAILY_WIN_2 = "Thắng 2 trận đấu",
    TASK_BONUS_PLAY_12 = "Chơi 12 trận đấu",
    TASK_BONUS_ELIM_40 = "Hạ gục 40 đối thủ",
    TASK_BONUS_WIN_12 = "Thắng 12 trận đấu",
    RANKED_LOCKED_3P = "Góc nhìn thứ 3 bị khóa trong Đấu Hạng",
    RANKED_PARTY_GAP = "Chênh lệch ELO trong tổ đội quá lớn",
    RANKED_NEMESIS_3V3 = "Từ hạng Nemesis trở lên chỉ đấu 3v3",
    RANGE_TRIAL_HINT = "Nhấn [Q] để thử miễn phí mọi vũ khí",
    RANGE_BOSS_UNLOCK = "Đã mở khóa Đấu Trường Boss Bí Mật!",
    STATUS_FROZEN = "ĐÓNG BĂNG",
    STATUS_BURNING = "BỊ ĐỐT",
    STATUS_BLINDED = "CHOÁNG MẮT",
    STATUS_SHIELDED = "GIÁP",
    RESULT_VICTORY = "CHIẾN THẮNG",
    RESULT_DEFEAT = "THẤT BẠI",
})

local Localization = {}
Localization.EN = EN
Localization.VI = VI

function Localization.Get(key: string, lang: LanguageCode?): string
    local tableRef = if lang == "VI" then VI else EN
    local val = tableRef[key]
    if val ~= nil then
        return val
    end
    return EN[key] or key
end

function Localization.VerifyParity(): (boolean, number, string?)
    local count = 0
    for key in EN do
        count += 1
        if VI[key] == nil then
            return false, count, `Missing VI key: {key}`
        end
    end
    for key in VI do
        if EN[key] == nil then
            return false, count, `Extra VI key missing from EN: {key}`
        end
    end
    return true, count, nil
end

return table.freeze(Localization)
