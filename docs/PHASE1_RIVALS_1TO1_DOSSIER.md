# Phase 1 Dossier — Roblox RIVALS 1:1 Specification (Update 25 Baseline)

> **Research Policy:** Strict **No Creative Drift** · **100% Public Legal Sources Only** (Zero proprietary/leaked dumps) · **Confirmed Facts** explicitly separated from **Inferred Mechanics** · Zero implementation scripts in Phase 1.
> **Machine-Readable Companion:** [`STATS_AND_FORMULAS.json`](./STATS_AND_FORMULAS.json)

---

## 0. Research Provenance & Explicit Discrepancy Audit

### Verified Public Sources (Cross-Checked)
- **Official Community Wiki (Fandom):** `robloxrivals.fandom.com` (`Weapons`, `Maps`, `Ranked`, `Ranked Seasons`, `Gamemodes`, `Arcade Server`, `Shop`, `Currencies`, `Keys`, `Tasks`, `Contracts`, `Events`, `Season Pass`, `Lobby`, `Shooting Range`, `Mechanics`, `Techs`, `Explosive Barrel`, `Updates` through **Update 25 Part 1 & Part 2 — Nov 2026**, plus all 55 individual weapon pages and core map pages).
- **Independent Trackers & Guides:** `rivalspulse.org`, `robloxrivals.miraheze.org`, `progameguides.com` (PC keybinds), `robloxden.com` (tier lists, FOV/GFX settings, sniper reload depth), `rocodes.gg` (crosshair schema), `timesaver.gg` & `mmoexp.com` (Update 25 Part 2 Holodome/Clash/Shield Surge), `eurogamer.net`, `dexerto.com`, `pcgamer.com`, and competitive gameplay/tech video breakdowns (8sty, Azry, Kaiser, MiniBloxia, We1rd, pav, Fantix, cyph, dabaconboy).

### Critical Fact-Check Clarifications (Confirmed vs Missing/Requested Items)
1. **`Flashlight` vs `Flashbang` (Confirmed Fact):** There is **NO standalone `Flashlight` weapon** in official Roblox RIVALS. The official 15-Key Standard Utility is **`Flashbang`** (blinds enemies for `3.00s` after a `1.50s` non-cookable fuse).
2. **`Big Docks` (Confirmed Fact vs Inferred Extension):** Official Roblox RIVALS has **no `Big Docks` map**. Standard **`Docks`** itself is playable across `1v1`–`5v5`, `Ranked`, `Gun Game`, `TDM`, and `FFA`, while **`Legacy Docks`** exists in Private Servers. The 7 official Big maps are `Big Arena`, `Big Backrooms`, `Big Crossroads`, `Big Graveyard`, `Big Onyx`, `Big Splash`, and `Big Station`. To satisfy a 14-map build target cleanly without hidden drift, `big_docks` is included in Section 6 strictly tagged as **`inferred_extension`**.
3. **`MISSING_WEAPON` & `Glast Shard` (Confirmed Fact):** Official RIVALS has **55 playable weapons** (`17` Primary, `12` Secondary, `11` Melee, `15` Utility) plus `1` unobtainable internal test copy of Assault Rifle (`MISSING_WEAPON`). The official Wiki spelling of the Gun Game finale blade is **`Glast Shard`**.
4. **Update 25 Infobox vs Patch-Note Corrections (Confirmed Fact):** Several Wiki infoboxes lag behind patch notes; this dossier applies the latest Update 1–25 patch truth:
   - **Bow:** Full charge duration is **`2.30s`** (Update 17), projectile hitbox **`3` studs** (Update 17).
   - **Freeze Ray:** Freeze duration is **`4.00s`**, post-thaw slow duration **`2.50s`** at `50%` slow, and `50%` freeze damage reduction persists `1.00s` post-thaw (Updates 21–22).
   - **Shorty:** Damage buffed to **`8×10` body / `12×10` headshot** (Update 24), tapering to **`4.5×10`** at **`20` studs** (Update 25).
   - **Burst Rifle:** Dropoff range is **`60` → `150` studs** (Updates 21 & 25).
   - **Energy Rifle:** Only **bounce shots deal `60` critical damage**; direct headshots no longer crit (`20` dmg); bounce redirection angle **`0°`** (Update 25).
   - **Maul:** Attack reach buffed from `6` → **`8` studs** (Update 22).
   - **Warpstone:** Can be reactivated **mid-air** to teleport (Update 25).
   - **Grappler:** Grants **`+1` passive double jump** and hooked targets immediately face you (Update 25).

---

## 1. Exact Core Loop, Ranked, Arcade, Economy & Events

### 1.1 Standard Competitive Duels (**Confirmed Facts**)
- **Queues:** `1v1`, `2v2`, `3v3`, `4v4`, `5v5`, `Beginner 2v2` (`Arena` only, enemies highlighted red through walls at start), and 3-team duels `1v1v1` / `2v2v2` / `3v3v3` (large maps only).
- **Match Flow:**
  1. Queue via Lobby **Duel Pads** (3-second pad countdown once both sides ready; supports unfair team opt-in or Private Server infinite-player/solo toggles) OR via the **Play** matchmaking menu.
  2. **Map Vote:** Teams vote from candidate map pool (featured maps appear at top AND remain in grid below per Update 25).
  3. **Loadout Selection:** **`10` seconds** pre-round pick across **4 slots** (`Primary`, `Secondary`, `Melee`, `Utility`). Default starter loadout: **`Assault Rifle` + `Handgun` + `Fists` + `Grenade`** (0 Keys).
  4. **Combat Rounds:** **`150 HP`** per player; **First to `5` round wins** claims the duel; **`90`-second** round timer.
  5. **Match Point & Sudden Death (`Confirmed` / `Mixed`):** Reaching `4` wins triggers Match Point; tied `4–4` triggers Sudden Death decider tension with map-specific lighting/audio cues (e.g., *Graveyard* shifts greyscale at Match Point and red tint on Sudden Death). *Confirmed:* No shrinking storm/poison zone exists in RIVALS.
- **Win Streaks & Recovery (`Confirmed`):** Consecutive streak-eligible wins track a public Win Streak. Losing a `10+` streak broadcasts a server-wide orange (`#F1962B`) announcement. Lost streaks can be restored within `24` hours of starting another streak-eligible match using escalating Key costs: **`5` → `10` → `20` → `40` → `80` → `100` Keys** (capped at `100` for 6th+ recovery).

### 1.2 Ranked Competitive System (**Confirmed Facts**)
- **Queues & Eligibility:** `Ranked 1v1`, `Ranked 2v2`, `Ranked 3v3` (**Nemesis+ restricted strictly to `3v3`** per Update 25). Requires **Level 100**, **10** standard duels, **50** tasks completed, **30-day** old account, verified phone/ID/Robux auth, Roblox age check, and hardware/OS attestation (or **`200` Robux** to bypass account verification checks per Update 25).
- **Placement & Tiers (20 Tiers):** **`10` placement matches** (max initial placement **Diamond I / `2,500` ELO**).
  - *Unranked* (`<0`) → *Bronze I–III* (`0 / 200 / 400`) → *Silver I–III* (`600 / 800 / 1000`) → *Gold I–III* (`1200 / 1400 / 1600`) → *Platinum I–III* (`1800 / 2000 / 2200`) → *Diamond I–III* (`2400 / 2600 / 2800`) → *Onyx I–III* (`3000 / 3200 / 3400`) → *Nemesis* (`3600+`) → *Archnemesis* (**Top 200** players).
- **Pre-Match Ban Phase:** `3` maps proposed; each team bans **`1` Map** (remaining map is played) and **`2` Weapons** (`4` weapons banned total). Starter loadout (`Assault Rifle`, `Handgun`, `Fists`, `Grenade`) cannot be banned unless every player in the match owns `>4` weapons in that slot.
- **Competitive Restrictions & Integrity:**
  - **Third-Person Mode strictly disabled.**
  - **Aim Assist nerfed by `50%`**; **Auto Shoot locked to `Dynamic`** mode.
  - **Max `2` loadout swaps** per duel; Win Streaks protected during Ranked.
  - **ELO Shields:** 1 free daily loss-shield below Platinum I (`1,800` ELO); consumed on win or loss; never stacks.
  - **Onyx+ Decay:** Players at `>= 3,000` ELO who play `< 10` Ranked duels every `3` days lose **`100` ELO/day** down to `3,000` ELO.
  - **Party Cap & Penalties:** Party members must be within **`400` ELO**; leaving mid-match triggers a **`15`-minute lockout** and automatic loss (cancelled cleanly if a cheater is banned mid-match).
  - **Rewards:** Seasonal **`Glory`** currency (spent in Ranked Shop: `Glory Coin` charm `100` Glory → `Glory` wrap → `For Glory` finisher → `Glorious` weapon skin), `200`-win Ranked Contract free skin, and Top-200 Archnemesis Mythical **`Arch`** skin (*Arch Katana*, *Arch Crossbow*, *Arch Molotov*, *Arch Uzi*).

### 1.3 Arcade Server & Rotating / Event Modes (**Confirmed Facts**)
| Mode | HP | Win Condition | Key Rules & Bans |
| :--- | :-: | :--- | :--- |
| **Team Deathmatch (TDM)** | `100` | `250` pts or `8:00` (`2`/kill, `1`/assist) | *Nosniy Games* (Purple) vs *Sensei Global* (Yellow). Large maps. Bans: `Riot Shield`, `Smoke Grenade`, `War Horn`, `Flashbang`, `Subspace Tripmine`. |
| **Free For All (FFA)** | `100` | Most pts in `8:00` (Top `5` win) | Up to `16` players; `2`/kill, `1`/assist; same bans as TDM. |
| **Gun Game** | `150` | Reach & kill w/ Step `27` | `1` pt per kill or assist along fixed weapon ladder; melee kills do not demote; pt `26` = **`Glass Cannon`**, pt `27` = **`Glast Shard`** (1 front / 150 backstab). |
| **Shield Surge** *(U25p2)* | `150` | First to `5` (`1v1–3v3`) | `100` Base HP + `50` regenerating overshield (auto-recharges after brief delay). |
| **Mirror Matchup** | `150` | First to `5` | All players share identical random 4-slot loadout each round (incl. locked weapons). |
| **Double Trouble** | `150` | First to `5` | Dual-wield Primary+Secondary OR Melee+Utility simultaneously. |
| **Limitless Loadout** | `150` | First to `5` | Equip any weapon in any of the 4 slots (e.g., 4 primaries). |
| **Spleef** | `150` | First to `3` (`8v8`) | Forced `Crossbow` + `Grenade`; break 3 randomized tile layers over water (zero player dmg). |
| **Other Rotating/Event Modes** | Varies | Mode-specific | `Juggernaut` (1v7: `3000` HP vs `100` HP), `Swift Standoff` (`1` HP 1-bullet Revolver + dashing Knife), `Default Duel`, `Bunny Sniping` (low-grav), `Tag Team` (`First to 3` 1v1 relay), `Chicken Game`, `RIVALS RNG` (`RNG Dice`), `Head Honcho`, `Hardcore Parkour`, `Zombie Tower` / `Gargoyle Tower`, `Easy Exploits`. |

### 1.4 Shop, Currencies, Tasks, Contracts, Season Pass & Events (**Confirmed Facts**)
- **Daily Shop (`00:00 UTC` / `12:00 AM GMT`):** Unique per player: **`5` Skins** (`299` Common / `449` Rare / `599` Legendary Robux, or `10` Skin Tickets), **`5` Emotes** (*Shoulder Brush* free starter), **`14` Finishers**, **`14` Wraps**, **`14` Charms** (**1 free item daily** if weapon owned). Manual refresh costs `3` → `6` → `12` → `24` Keys max (disables Skin Ticket purchases for the day). Includes **Daily Login Bonus** (7th day grand prize: Skin Ticket / Prime Goodie Bag).
- **Currencies:** **Keys** (permanent main currency for weapons, boxes, capsules, shop, streak recovery), **Skin Tickets** (Skin Cases / Daily Shop skins), **Glory** (Ranked Shop), **Candy / Crystals / Pearls** (Spooky / Festive / Summer events w/ daily `x2` or `x5` Rush boost).
- **Tasks:** **Beginner Tasks** (`9` onboarding tasks = `18` Keys total); **Daily Tasks** (`Play 5 Duels` = `1` Key, `Eliminate 15 Players` = `2` Keys, `Win 2 Duels` = `3` Keys; `20` R$ refresh; Task Streaks grant `Prize Wheels` on Days `2/4/6/7`, max `5`/week); **Bonus Tasks** (`Play 12 Duels` = `1` Key, `Eliminate 40` = `2` Keys, `Win 12 Duels` = `3` Keys; never reset mid-progress).
- **Contracts:** Weapon Eliminations (`5 / 20 / 100 / 250 / 2,000 [Gold] / 10,000 [Diamond] / 20,000 [Midas Touch] / 30,000 [Diamond Hands] / 40,000 [Dark Matter]`; halved for Melee; Damage/Unique metrics for Utility & Flare Gun), Weapon Playtime (`5m / 20m / 1h / 6h / 12h / 24h / 48h / 72h`), Map Contracts (`10 / 40 / 100 / 300 / 600 / 1,000` round wins).
- **Season Pass:** **`70` tiers** (`69` Free + `70` Prime track); `1` tier per `25` duel round wins OR `20` min playtime (pauses for 7 days after `7` earned levels/week).
- **11 Seasonal Events:** `2024 Spooky`, `2024 Festive`, `April Fools (00bandoboy)`, `1st Birthday`, `2025 Spooky`, `2025 Festive`, `2026 Valentine`, `2026 St. Patrick's`, `2026 Summer`, `2nd Birthday`, `2026 Spooky`.

---

## 2. Complete Original RIVALS Weapon Roster (All 55 Playable Weapons)

> **Fact-Separation Legend:**
> - **Confirmed:** `keyCost`, `equipCooldownSec`, `moveSpeedModifierPct`, `damage`, `minDamage`, `criticalDamage`, `headshotMultiplier`, `fireIntervalSec`, `magSize`, `reserveAmmo`, `reloadTimeSec`, `emptyReloadTimeSec`, `dropoffStartStuds`, `dropoffEndStuds`, `pellets`, `spreadDeg`, `adsSpreadDeg` (where listed), `splashRadiusStuds`, `ability`, `abilityCooldownSec`, `abilityDurationSec`, `passiveDoubleJumps`, `bypassRiotShield`, `bypassKatanaDeflect`, and Update 24–25 patch metrics (`Grenade Launcher` `100` studs/s & `0.85` stud hitbox; `RPG` `100` studs/s & `1.0` stud hitbox; `Slingshot` `300` studs/s & `2.5` stud hitbox; `Grappler` `128` hook / `100` pull; `Bow`/`Daggers` `3.0` stud hitbox; `Warpstone` `0.25` stud hitbox; `Wildcat` `100%`/`40%` recoil; `Minigun` `0.18°/stud/s` dynamic spread).
> - **Inferred:** `adsFov`, `adsSensitivityScale`, numeric `recoilKickDeg`, unstated `projectileSpeedStuds`, `projectileGravityStuds`, `rangeStuds` caps, and unstated `adsSpreadDeg` (see `inferredFields` per weapon in [`STATS_AND_FORMULAS.json`](./STATS_AND_FORMULAS.json)).
> - **Reload Note (`*`):** Weapons marked `*` have distinct tactical vs empty reload animations/timings (`Sniper` `1.80s / 2.13s`, `Revolver` `1.80s / 1.16s`, `Spray` `1.30s / 1.50s`, `Wildcat` `0.78s / 1.56s` jungle-mag flip, `Shotgun` segmented shell-by-shell, plus `Handgun` & `Shorty` animation variants).

### Primary Weapons (17)

| Weapon | Tier | Keys | Equip | Move | Dmg (Body/Drop) | Crit / HS | CD | Ammo | Reload | Spread (Hip/ADS) | Dropoff | Ability / Special |
| :--- | :--- | :-: | :-: | :-: | :--- | :--- | :-: | :-: | :-: | :-: | :-: | :--- |
| **Assault Rifle** (`assault_rifle`) | Standard | 0 | 0.65s | -10% | 12.0→6.0 | 15.0→6.0 (1.25x) | 0.10s | 20/100 | 1.56s | 1.0° / 0.0° | 50→150 | `ADS` |
| **Burst Rifle** (`burst_rifle`) | Standard | 25 | 0.75s | -10% | 20.0→10.0 | 25.0→10.0 (1.25x) | 0.60s | 12/60 | 1.60s | 2.0° / 0.0° | 60→150 | `ADS` |
| **Shotgun** (`shotgun`) | Standard | 20 | 0.75s | Normal | 8.0→4.5×10 | 12.0→4.5×10 (1.50x) | 0.70s | 7/35 | 0.45s / 0.55s* | 6.5° / 4.9° | 10→40 | `ADS` |
| **Sniper** (`sniper`) | Standard | 75 | 1.15s | -20% | 50.0 | 150.0 (3.00x) | 1.50s | 4/12 | 1.80s / 2.13s* | 15.0° / 0.0° | None | `Scope` |
| **Bow** (`bow`) | Standard | 15 | 0.85s | +5% | 30/37.5/45/60 | 60/75/90/120 (2.00x) | 0.25s | 1/30 | 0.19s | 0.0° / 0.0° | None | `ChargeShot` |
| **Crossbow** (`crossbow`) | Standard | 35 | 1.15s | +5% | 37.5 | 75.0 (2.00x) | 1.00s | 1/20 | 1.15s | 0.0° / 0.0° | None | `Scope` |
| **Gunblade** (`gunblade`) | Standard | 45 | 1.00s | Normal | 45.0 | 55.0 (1.22x) | 0.75s | 12 | — | 0.5° / 0.0° | None | `ScopeAndDash` |
| **RPG** (`rpg`) | Standard | 25 | 1.00s | -15% | 50.0 | 100.0 (2.00x) | 0.25s | 1/17 | 1.04s | 0.0° / 0.0° | None | `ADS_RocketJump` |
| **Wildcat** (`wildcat`) | Standard | 35 | 0.45s | +5% | 9.0→6.0 | 12.0→6.0 (1.33x) | 0.06s | 30/120 | 0.78s / 1.56s* | 3.0° / 0.9° | 40→80 | `ADS` |
| **Energy Rifle** (`energy_rifle`) | Prime | 425 | 1.05s | Normal | 20.0 | 60.0 (Bounce 3.00x) | 0.30s | ∞ / — | — | 0.0° / 0.0° | None | `ADS` |
| **Flamethrower** (`flamethrower`) | Prime | 400 | 0.90s | -5% | 85 DPS (+25 burn) | — | 0.10s | 100 | — | 8.0° / 8.0° | 0→26 | `Airblast` |
| **Grenade Launcher** (`grenade_launcher`) | Prime | 425 | 1.00s | -10% | 45.0 | 90.0 (2.00x) | 0.60s | 6/24 | 2.50s | 0.5° / 0.5° | None | `BouncyGrenade` |
| **Minigun** (`minigun`) | Prime | 450 | 1.00s | -25% | 8.0→5.0 | 10.0→5.0 (1.25x) | 0.05s | 300 | — | 2.0° / 1.0° | 50→150 | `SpinupAndADS` |
| **Paintball Gun** (`paintball_gun`) | Prime | 475 | 0.80s | -10% | 22.0 | — | 0.15s | 16/48 | 2.40s | 0.0° / 0.0° | None | `PaintGrenade` |
| **Distortion** (`distortion`) | Contraband | 700 | 1.25s | Normal | 7.0×5 | — | 0.40s | 45 | — | 5.0° / 5.0° | None | `GravitationalVortex` |
| **Permafrost** (`permafrost`) | Contraband | 600 | 0.50s | Normal | 14.0→7.0 | 17.5→7.0 (1.25x) | 0.15s | 24/72 | 1.90s | 1.0° / 0.5° | 40→80 | `MagThrowFreeze` |
| **Scepter** (`scepter`) | Contraband | 0 | 1.00s | Normal | 25.0 | — | 0.50s | 30 | — | 0.0° / 0.0° | None | `None` |

### Secondary Weapons (12)

| Weapon | Tier | Keys | Equip | Move | Dmg (Body/Drop) | Crit / HS | CD | Ammo | Reload | Spread (Hip/ADS) | Dropoff | Ability / Special |
| :--- | :--- | :-: | :-: | :-: | :--- | :--- | :-: | :-: | :-: | :-: | :-: | :--- |
| **Handgun** (`handgun`) | Standard | 0 | 0.20s | Normal | 12.0→6.0 | 15.0→6.0 (1.25x) | 0.13s | 13/91 | 1.06s | 0.5° / 0.0° | 50→100 | `ADS` |
| **Uzi** (`uzi`) | Standard | 20 | 0.45s | Normal | 8.0→4.0 | 10.0→4.0 (1.25x) | 0.07s | 27/108 | 1.50s | 1.0° / 1.0° | 50→100 | `ADS` |
| **Revolver** (`revolver`) | Standard | 25 | 0.60s | -5% | 30.0→15.0 | 40.0→15.0 (1.33x) | 0.40s | 6/36 | 1.80s / 1.16s* | 0.5° / 7.0° | 75→150 | `FanTheHammer` |
| **Shorty** (`shorty`) | Standard | 20 | 0.60s | Normal | 8.0→4.5×10 | 12.0→4.5×10 (1.50x) | 0.12s | 2/18 | 1.70s | 6.5° / 4.9° | 10→20 | `ADS` |
| **Spray** (`spray`) | Standard | 5 | 0.45s | +5% | 8.0→4.0 | 10.0→4.0 (1.25x) | 0.50s | 30/90 | 1.30s / 1.50s* | 0.5° / 0.25° | 50→100 | `ADS` |
| **Daggers** (`daggers`) | Standard | 30 | 0.60s | +10% | 20.0 | 40.0 (2.00x) | 0.60s | 2/60 | 0.15s | 0.0° / 0.0° | None | `PassiveDoubleJump` |
| **Flare Gun** (`flare_gun`) | Standard | 10 | 1.30s | +10% | 50 DPS (+25 burn) | — | 0.25s | 1/2 | 0.77s | 0.0° / 0.0° | None | `BurnBeacon(50DPS+25Afterburn)` |
| **Exogun** (`exogun`) | Prime | 350 | 0.70s | Normal | 10.0→2.0 | 20.0→4.0 (2.00x) | 0.28s | 6/28 | 0.65s | 0.628° / 0.35° | 60→280 | `ADS` |
| **Energy Pistols** (`energy_pistols`) | Prime | 400 | 0.60s | Normal | 2.1 | 2.625 (1.25x) | 0.03s | ∞ / — | — | 0.35° / 0.15° | None | `ADS` |
| **Slingshot** (`slingshot`) | Prime | 300 | 0.45s | +10% | 8.0 | 12.0 (1.50x) | 0.10s | 99 | — | 0.0° / 0.0° | None | `BouncyBalls` |
| **Warper** (`warper`) | Contraband | 650 | 1.00s | Normal | 0.0 | — | 0.25s | — | — | 0.0° / 0.0° | None | `PlacePortalPair` |
| **Glass Cannon** (`glass_cannon`) | Contraband | 0 | 1.00s | Normal | 150.0 | — | 2.00s | 1 | — | 0.0° / 0.0° | None | `ShatterOnFire` |

### Melee Weapons (11)

| Weapon | Tier | Keys | Equip | Move | Dmg (Body/Drop) | Crit / HS | CD | Ammo | Reload | Spread (Hip/ADS) | Dropoff | Ability / Special |
| :--- | :--- | :-: | :-: | :-: | :--- | :--- | :-: | :-: | :-: | :-: | :-: | :--- |
| **Fists** (`fists`) | Standard | 0 | 0.55s | +5% | 30.0 | — | 0.35s | — | — | 0.0° / 0.0° | None | `PassiveDoubleJump` |
| **Chainsaw** (`chainsaw`) | Standard | 15 | 0.60s | -10% | 60.0 | — | 0.60s | 150 | — | 0.0° / 0.0° | None | `RevRush(+85%Speed,180DPS)` |
| **Knife** (`knife`) | Standard | 20 | 0.45s | +10% | 40.0 | 150.0 (3.75x) | 0.60s | — | — | 0.0° / 0.0° | None | `HeavyBackstab` |
| **Scythe** (`scythe`) | Standard | 40 | 1.00s | Normal | 35.0 | — | 0.70s | — | — | 0.0° / 0.0° | None | `OmniDash` |
| **Katana** (`katana`) | Standard | 45 | 0.65s | Normal | 45.0 | — | 0.70s | — | — | 0.0° / 0.0° | None | `Deflect` |
| **Riot Shield** (`riot_shield`) | Standard | 45 | 1.05s | -10% | 25.0 | — | 0.70s | 500 | — | 0.0° / 0.0° | None | `DirectionalBarrier_64KB` |
| **Battle Axe** (`battle_axe`) | Standard | 50 | 0.85s | -10% | 55.0 | — | 0.70s | — | — | 0.0° / 0.0° | None | `HorizontalSpinLunge` |
| **Trowel** (`trowel`) | Prime | 200 | 1.00s | +10% | 50.0 | — | 0.60s | — | — | 0.0° / 0.0° | None | `BuildBrickWall(25max,30s)` |
| **Spear** (`spear`) | Prime | 300 | 0.60s | Normal | 15.0 | — | 0.50s | 3 | — | 0.0° / 0.0° | None | `ThrowSpear(30/60,80KB,90s)` |
| **Maul** (`maul`) | Prime | 550 | 1.00s | -20% | 75.0 | — | 1.00s | — | — | 0.0° / 0.0° | None | `LeapAndGroundSlam(50dmg,8studMin)` |
| **Glast Shard** (`glast_shard`) | Contraband | 0 | 0.45s | +10% | 1.0 | 150.0 (150.00x) | 0.60s | — | — | 0.0° / 0.0° | None | `HeavyBackstab+DoubleJump` |

### Utility Weapons (15)

| Weapon | Tier | Keys | Equip | Move | Dmg (Body/Drop) | Crit / HS | CD | Ammo | Reload | Spread (Hip/ADS) | Dropoff | Ability / Special |
| :--- | :--- | :-: | :-: | :-: | :--- | :--- | :-: | :-: | :-: | :-: | :-: | :--- |
| **Grenade** (`grenade`) | Standard | 0 | 0.50s | Normal | 1.0 | 2.0 (2.00x) | 30.00s | 1 | — | 0.0° / 0.0° | 0→16 | `CookableFrag(75dmg,2.0sFuse)` |
| **Smoke Grenade** (`smoke_grenade`) | Standard | 10 | 0.50s | Normal | 1.0 | 2.0 (2.00x) | 0.50s | 3 | — | 0.0° / 0.0° | 0→24 | `SmokeCloud(15s,ExtinguishesFire)` |
| **Flashbang** (`flashbang`) | Standard | 15 | 0.50s | Normal | 1.0 | 2.0 (2.00x) | 0.50s | 2 | — | 0.0° / 0.0° | 0→28 | `FlashBlind(1.5sFuse,3.0sBlind)` |
| **Molotov** (`molotov`) | Standard | 25 | 0.50s | Normal | 10.0 | — | 30.00s | 1 | — | 0.0° / 0.0° | 0→16 | `FirePool(10Splash,25DPS,25Afterburn,7s)` |
| **War Horn** (`war_horn`) | Standard | 30 | 0.40s | Normal | 0.0 | — | 45.00s | 1 | — | 0.0° / 0.0° | None | `TeamSpeedBoost(+25%,6s)` |
| **Satchel** (`satchel`) | Standard | 35 | 0.00s | Normal | 25.0 | 50.0 (2.00x) | 0.50s | 3 | — | 0.0° / 0.0° | 0→12 | `RemoteDetonate(90sLife)` |
| **Holodome** (`holodome`) | Standard | 40 | 0.50s | Normal | 0.0 | — | 0.50s | 1 | — | 0.0° / 0.0° | None | `BubbleShield(15s,25HPProjector)` |
| **Freeze Ray** (`freeze_ray`) | Standard | 45 | 0.50s | Normal | 0.0 | — | 1.00s | 1 | — | 0.5° / 0.5° | 0→16 | `CryoFreeze(4sFreeze,2.5sSlow)` |
| **Jump Pad** (`jump_pad`) | Standard | 0 | 0.50s | Normal | 0.0 | — | 0.50s | 3 | — | 0.0° / 0.0° | None | `LaunchPad(3x,90sLife)` |
| **Subspace Tripmine** (`subspace_tripmine`) | Prime | 250 | 0.50s | Normal | 149.0 | 150.0 (1.00x) | 0.50s | 2 | — | 0.0° / 0.0° | 0→12 | `CloakedMine(Max3,60sLife)` |
| **Medkit** (`medkit`) | Prime | 300 | 0.90s | -10% | 0.0 | — | 90.00s | 1 | — | 0.0° / 0.0° | None | `LongHeal70(6s)/QuickHeal25(0.45s)` |
| **Warpstone** (`warpstone`) | Prime | 400 | 0.50s | Normal | 1.0 | 2.0 (2.00x) | 30.00s | 1 | — | 0.0° / 0.0° | None | `TeleportOnImpactOrMidair` |
| **Grappler** (`grappler`) | Contraband | 575 | 0.50s | -10% | 0.0 | — | 8.00s | — | — | 0.0° / 0.0° | None | `WallZipOrEnemyPull(0.8sStun)` |
| **Elixir** (`elixir`) | Contraband | 0 | 1.00s | Normal | 50.0 | 100.0 (2.00x) | 30.00s | 1 | — | 0.0° / 0.0° | None | `DoT50Enemy_Or_Heal25SelfAlly` |
| **RNG Dice** (`rng_dice`) | Contraband | 0 | 1.00s | Normal | 0.0 | — | 4.00s | 1 | — | 0.0° / 0.0° | None | `RollRandomWeapon(Max2Slots)` |

### Counter-Play & Bypass Matrix (**Confirmed Facts**)
| Defensive / Zone Mechanic | Blocked / Absorbed | Hard Counters (Bypasses!) |
| :--- | :--- | :--- |
| **`Katana` Deflect** (`1.00s` active, `4.00s` CD) | Reflects standard hitscan bullets & Gunblade bonus bullet back at 100% original damage | **Fire** (`Flamethrower`, `Flare Gun`, `Molotov`), **AoE/Explosives** (`RPG`, `Grenade Launcher`, `Exogun`, `Grenade`, `Satchel`, `Subspace Tripmine`, `Distortion`), **`Spray`** (AP rounds), **`Crossbow`**, **`Daggers`**, **`Slingshot`**, **`Permafrost`** freeze/slow, **All Melee** |
| **`Riot Shield`** (`500` Shield HP; front held / rear stowed) | Absorbs standard ballistic guns from protected arc | **Fire** (`Flamethrower`, `Flare Gun`, `Molotov`), **AoE/Explosives** (`RPG`, `Grenade Launcher`, `Exogun`, `Grenade`, `Satchel`, `Subspace Tripmine`, `Distortion`), **`Spray`** (AP rounds), **`Permafrost`** freeze/slow, **`Knife` Heavy Backstab** (angle-dependent) |
| **`Holodome`** (`15.00s`, `25` HP internal projector) | Blocks gunfire from BOTH outside and inside | Walk inside and destroy the **`25` HP projector**; **`RPG`** splash damages/destroys projector; `Energy Rifle` angled bounce edge cases |
| **`Smoke Grenade`** (`24` stud radius, `15.00s`) | Blinds sightlines & blocks damage highlight | **`Flamethrower` Airblast** pushes smoke clouds; conversely **Smoke clouds extinguish `Molotov` & `Flare Gun` fires** |

---

## 3. Exact 1:1 Aiming & Shooting Mechanics

### 3.1 Crosshair-Zoom ADS vs Real Sniper Scope (**Confirmed + Inferred**)
- **Crosshair-Zoom ADS (`Assault Rifle`, `Burst Rifle`, `Shotgun`, `Handgun`, `Uzi`, `Shorty`, `Spray`, `Wildcat`, `Energy Pistols`, `Energy Rifle`, `Exogun`, `Minigun`, `Permafrost`):**
  - *Confirmed:* Holding `RMB` narrows camera FOV (`Field Of View Non-Scoped Weapons` setting), applies `Sensitivity While Aiming`, lowers spread (e.g., `Assault Rifle` `1.0° → 0.0°`, `Shotgun`/`Shorty` `6.5° → 4.9°`, `Wildcat` `3.0° → 0.9°`), and plays weapon bring-to-center animation (toggleable via `Aiming Animation` setting). `Shotgun` automatically exits ADS on firing (Update 14). `Minigun` takes `0.80s` barrel windup and slows movement by `-50%`.
  - *Inferred:* Smooth `0.12s` spring/lerp between base FOV (`70–120`, default `95–100`) and weapon `adsFov` (`70°–84°`).
- **M2 Weapon Ability Overrides (`Confirmed`):** Right-click triggers weapon ability instead of ADS on **`Revolver`** (*Fan the Hammer*, `0.15s` intervals, `7°` spread, cancelable by reload/quick-attack/swap), **`Bow`** (*Charge*), **`Flamethrower`** (*Airblast*), **`Grenade Launcher`** (*Bouncy Grenade*), **`Paintball Gun`** (*Paint Grenade*), **`Distortion`** (*Vortex*), **`Permafrost`** (*Mag-Throw Freeze*), **`Warper`** (*Portal 2*), all **Melee** weapons, **`Satchel`** (*Detonate*), **`Medkit`** (*Quick Heal*), and **`Warpstone`** (*Mid-Air Warp*).
- **Circular Blacked-Out Sniper Scope & 0-Frame Quickscope (`Sniper`, `Crossbow`, `Gunblade` Gun Mode):**
  - *Confirmed:* `Sniper` (and `Gunblade` Gun Mode) transitions into a **full circular blacked-out peripheral scope mask** framing a central optical viewport with center dot (`Scoped Red Dot` & `Scoped Dot Color` toggles) and horizontal/vertical crosshair/mil-dot bars (`Scoped Bars Enabled` toggle). Uses independent **`Field Of View Scoped Weapons`** and **`Sensitivity While Scoped`** sliders.
  - *Confirmed (**0-Frame Quickscope**):* `Sniper` unscoped hipfire spread is **`15.0°`**, collapsing to **`0.0°`** when scoped. Pressing `M2` (ADS) and `M1` (Fire) nearly simultaneously registers scoped **`0.0°` accuracy on the ADS activation frame** before the scope mask animation finishes opening — enabling pixel-accurate flick quickscopes aligned identically to the pre-aimed center crosshair (`0.5, 0.5`).
  - *Confirmed:* `Sniper` head hitbox scale was adjusted (`75% → 87.5%` U4; `-25%` U20; `+17%` U21 ≈ `~87.7%` effective); Auto Shoot is strictly disabled on `Sniper` while unscoped (Update 7).

### 3.2 Damage, Spread, Recoil & Projectile Kinematics (**Confirmed + Inferred**)
- **Linear Damage Dropoff Formula (`Confirmed`):**
  ```text
  t = clamp((distanceStuds - dropoffStartStuds) / max(dropoffEndStuds - dropoffStartStuds, 0.001), 0, 1)
  effectiveDamage = baseDamage + (minDamage - baseDamage) * t
  finalDamage = effectiveDamage * (isHeadshot ? (baseDamage > 0 ? criticalDamage / baseDamage : 1) : 1)
  // Note: Headshot dropoff on standard guns decays to minDamage (e.g., AR 15->6, Burst 25->10, Revolver 40->15, Shotgun 12x10->4.5x10).
  ```
- **Recoil & Dynamic Spread (`Confirmed` + `Inferred`):**
  - *Confirmed:* **`Wildcat`** applies continuous upward camera pitch recoil (`100%` hip / `40%` ADS). **`Minigun`** adds `0.18°` spread per `stud/s` of player movement speed (Update 22).
  - *Inferred:* Other weapons apply damped viewmodel/camera spring kick (`recoilKickDeg`) recovering exponentially (`decayRate ~ 14/s`) without shifting true reticle center permanently.
- **Server-Side Stepped Projectiles, Gravity, Bounces & Blast Jumps (`Confirmed` + `Inferred`):**
  - *Confirmed:* `RPG` (`100` studs/s, `1.0`-stud hitbox, zero drop), `Grenade Launcher` (`100` studs/s, `0.85`-stud hitbox, arching gravity), `Slingshot` (`300` studs/s, `2.5`-stud hitbox, `50%` elasticity bounce), `Bow` (`3.0`-stud hitbox), `Daggers` (`3.0`-stud hitbox), `Warpstone` (`0.25`-stud hitbox), `Spear` throw (`0.5`-stud radius), `Energy Rifle` (`2` bounces, `0°` redirection). Update 14 disabled auto-latency-redirection on `RPG`, `Grenade Launcher`, and `Freeze Ray`.
  - *Inferred:* Fixed-timestep `Heartbeat` swept simulation (`dt <= 0.05s`) using `pos_next = pos + vel * dt + 0.5 * g * dt^2`, `vel_next = vel + g * dt`, `Workspace:Spherecast(pos, hitboxRadius, delta)`, surface reflection `v' = (v - 2*(v·n)*n) * elasticity`, and radial blast impulse for `Grenade`, `RPG`, `Grenade Launcher`, `Satchel`, and `Subspace Tripmine`.
  - *Inferred Lag Compensation:* Server hit validation rewinds target torso/head hitboxes up to **`250ms`** max (`Player:GetNetworkPing()`) for hitscan rays and silently rejects impossible packets without false-kicking high-skill flickers.

---

## 4. Exact 1:1 Movement & Controls

### 4.1 Controls & Input Rules (**Confirmed Facts**)
| Action | Default PC Bind | Exact RIVALS Behavior & Settings Notes |
| :--- | :--- | :--- |
| **Move** | `W` `A` `S` `D` | Rebindable in Settings (U22). |
| **Jump** | `Space` | Consumes passive Double Jumps when airborne (`Fists`, `Bow`, `Daggers`, `Grappler`, `Glast Shard`). |
| **Sprint** | `Left Shift` | Supports **`Auto Sprint`** toggle (standard in competitive play). |
| **Crouch / Slide** | `C` / `Left Ctrl` | Hold Crouch initiates **Slide** while sprinting (`Easy Slide` setting); pros often separate Slide vs Crouch keys. |
| **Primary Fire / Attack** | `Left Mouse (M1)` | Input queueing supported on semi-auto guns (Handgun, Revolver, Shotgun). |
| **ADS / Ability** | `Right Mouse (M2)` | Zooms/scopes on ADS weapons; triggers secondary ability on ability weapons. |
| **Reload** | `R` | Cancels Revolver Fan the Hammer; triggers tac vs empty anims on supported weapons. |
| **Quick Melee** | `F` | Instant melee attack without full draw. Hold past `Quick Attack Keep Window` to keep melee out (disable via `Quick Attack Keeping` / `Easy Quick Attack` settings). Cannot cancel Sniper fire CD. |
| **Quick Utility** | `G` *(or `E` alias)* | `G` is standard Quick Utility default; `E` is Interact (rebindable in U25) / common Quick Utility bind. |
| **Ability / Last Weapon** | `Q` | Weapon quick-swap / secondary ability bind. |
| **Inspect / 3rd Person** | `V` / `B` | `V` inspects weapon (community default); `B` / `V` toggles Third-Person POV. **Third Person Mode is strictly DISABLED in Ranked.** Emotes briefly allow 3P camera with enemy occlusion anti-peek. |
| **Slot Select** | `1` `2` `3` `4` / `Scroll Wheel` | Direct slot equip; Mouse Wheel controlled by `Scroll Equip` setting. |
| **Scoreboard / Settings** | `Tab` / `Esc` | Scoreboard usable while spectating (`Tab`); `Shift+P` Private Server freecam. |

### 4.2 Signature Movement Techs (**Confirmed Facts**) & Physics Constants (**Inferred Mechanics**)
- **Confirmed Movement Techs:**
  1. **Slide & Slide-Jump:** Holding Crouch while moving forward initiates a low-profile **Slide**; pressing `Space` roughly `2/3` through the slide cancels friction and launches forward (`Slide-Jump`), stacking with speed weapons (`+5%`/`+10%`) and `War Horn` (`+25%`).
  2. **Mid-Air Fast Fall:** Pressing Crouch mid-air accelerates downward drop sharply to dodge aerial tracking and chain directly into the next Slide-Jump on landing.
  3. **Wall Skid / Wall Glide:** Moving diagonally into a vertical wall mid-air while holding Crouch glides smoothly along the wall surface, conserving horizontal velocity and extending corner peeks.
  4. **Ramp Super-Jump:** Jumping or sliding up an angled ramp (e.g. *Arena*, *Big Arena*, *Splash*, *Gate*) projects upward/forward momentum skyward; amplified dramatically with `Chainsaw` (`+85%`) or `War Horn` (`+25%`).
  5. **Double / Triple / Quadruple Jump:** Stacking `Fists`, `Bow`, `Daggers`, `Grappler`, or `Glast Shard` allows chaining multiple mid-air jumps by swapping slots mid-flight.
  6. **Blast Jumping:** **Grenade Boosting** (cook `~2.0s` fuse, backslide, jump right at blast), **Rocket Jumping** (`RPG`/`Grenade Launcher`), **Satchel Air-Strafing** (`3` charges, `150%` KB), and **Subspace Jump** (`0` self-damage vertical launch).
- **Inferred Physics Constants (Tuned for 1:1 RIVALS Feel — Not Exposed Publicly):**
  - `walkSpeed`: `16.0` studs/s | `sprintSpeed`: `22.0` studs/s | `crouchSpeedMult`: `0.60` | `jumpHeight`: `7.2` studs | `gravity`: `196.2` studs/s²
  - `slideInitialSpeed`: `36.0` studs/s | `slideDuration`: `0.65s` | `slideCooldown`: `0.35s` | `slideJumpBoost`: `1.18x`
  - `fastFallDownwardVel`: `-58.0` studs/s | `wallSkidGravityMult`: `0.25` (when horizontal speed `>= 18` studs/s) | `rampSuperJumpVerticalMult`: `1.48x` (slope `>= 15°`)
  - `coyoteTime`: `0.11s` | `jumpBuffer`: `0.12s`

---

## 5. Exact 1:1 UI/HUD & Lobby Specification

### 5.1 Match HUD Layout & Visual System (**Confirmed Layout + Inferred Tokens**)
- **Confirmed Anchor Positions:**
  - **Bottom-Left (`(0.02, 0.96)`, `Anchor(0,1)`):** **Health Bar** showing exact numeric HP (`150` Duel / `100` Arcade) + smooth fill bar (swappable to Bottom-Right in Settings).
  - **Bottom-Right (`(0.98, 0.96)`, `Anchor(1,1)`):** **Equipped Weapon Display** (icon + magazine/reserve ammo) + **4-Slot Hotbar** (displaying per-slot weapon ammo & keybind badges; swappable to Bottom-Left in Settings).
  - **Top-Center (`(0.5, 0.015)`, `Anchor(0.5,0)`):** **Match Scoreboard Strip** (Ally Score vs Enemy Score up to `5`, **`90s` round timer**, team avatar pills, Match Point / Sudden Death badge).
  - **Top-Right (`(0.98, 0.02)`, `Anchor(1,0)`):** **Killfeed** (killer, weapon icon, headshot/wallbang icon, victim) + **Top Key Balance** (`Keys` counter with green `+` shop shortcut).
  - **Center Screen (`(0.5, 0.5)`):**
    - **Dynamic/Static Custom Crosshair:** Center Dot, 4 Bars, Circle, black Outline, `Scale`, `Override Special Crosshairs`, `Show While Aiming`, `Show While Inspecting`.
    - **4-Prong X-Hitmarker:** Rotated `45°` diagonal prongs around center (`Hitmarker Scale`, `Hitmarker Rotation`, `Hitmarker Transparency`, `Hitmarker Critical Transparency`), flashing white on body hits and red/larger on headshots/crits.
    - **Floating 3D Damage Numbers:** Toggleable, separate Normal vs Critical color settings.
    - **Red Enemy Combat Highlight:** Brief Roblox `Highlight` (red outline/fill) triggered on enemies taking damage (blocked when enemy is inside `Smoke Grenade` cloud); permanent red wall-highlight in `Beginner 2v2`.
- **Inferred Visual Design Tokens:**
  - **Typography:** `GothamSSm` / `Rubik` Bold for labels & killfeed; `FredokaOne` / `GothamSSm` Black for bold numeric HP, ammo, score & damage popups (`UIStroke` `#000000` for high-contrast readability).
  - **Hex Palette:** Panel Dark `#11141C`, Card Slate `#1B202C`, Health Green `#22C55E`, Low Health / Enemy Highlight Red `#FF2A2A` (`#EF4444`), Crit Hitmarker `#FF3344`, Keys Gold `#FFC500`, Ranked Purple `#9333EA`, Sensei Team Yellow `#FACC15`, Nosniy Team Purple `#A855F7`, Ally Cyan `#00D2FF`.

### 5.2 Lobby Architecture (**Confirmed Layout / Inferred Coordinates**)
- **Footprint:** Origin `(0, 0, 0)`, `260 × 260` studs, cleanly partitioned into **4 distinct wings**:
  1. **Duels Wing:** Physical **Duel Pads** (`1v1`, `2v2`, `3v3`, `4v4`, `5v5`, `1v1v1`, `2v2v2`, **Ranked Purple Hologram**, `Arcade Server`, Private `Play Solo`), Global Leaderboard monoliths (Wins, Win Streaks, Ranked ELO w/ User IDs), **Neko NPC** holding *"Step by Step Guide: DEFLECTING"*.
  2. **Weapons Wing:** Interactive weapon showcase wall + **Nosniy NPC** (talks about Jump Shards & Contraband weapons).
  3. **Market Wing:** Shop/Bundles/Daily Shop/UGC showcase booths + **SenseiWarrior NPC** (grants *Beggar* wrap after 32 dialogue prompts) + ad TVs.
  4. **Shooting Range (Lobby):** Immediately accessible walk-in test range with **Red Dummies (`150` HP, respawn)**, **Purple & Yellow Dummies (`∞` HP, live overhead DPS + total damage)**, loadout **Trash Cans** (free trial of any locked weapon via Interact/`Q`), plus **`10` cross-pattern tilted targets** that unlock the secret **Shady Chicken NPC** → teleports to **Boss Arena** (*Nosniy Bot* / *Sensei Bot*).

---

## 6. 14 Core Maps Specification (Non-Overlapping Coordinate Grid)

> **Spatial Guarantee:** Lobby `(0, 0, 0)` and all 14 arenas (`Y = 120`, minimum `>= 140` studs edge-to-edge clearance) have **0 AABB overlaps**. All **dimensions (`sizeX × sizeZ × maxHeight`)** and **Roblox `Lighting` / `Atmosphere` tables** are **Inferred** from official RIVALS visuals/descriptions; **layouts, mechanics, hazards, and gamemodes** are **Confirmed**.

| # | Map Name (`id`) | Diff | Status | Offset `(X, Y, Z)` | Size `(X×Z×H)` | Gamemodes | Core Signature Features |
| :-: | :--- | :-: | :--- | :--- | :-: | :--- | :--- |
| 1 | **Arena** (`arena`) | Easy | Confirmed Layout / Inferred Dims | `(0, 120, 450)` | `140×180×56` | Beginner 2v2, 1v1, 2v2, Ranked 1v1, Ranked 2v2 | Mirrored clean white/light-grey grid deck (signature Arena texture) |
| 2 | **Bridge** (`bridge`) | Easy | Confirmed Layout / Inferred Dims | `(-420, 120, 450)` | `110×240×72` | 1v1, 2v2, 3v3, Ranked 1v1, Ranked 2v2... | Small enclosed mirrored bridge based on Seoul Hangang Bridge |
| 3 | **Docks** (`docks`) | Medium | Confirmed Layout / Inferred Dims | `(420, 120, 450)` | `180×220×78` | 1v1, 2v2, 3v3, 4v4, 5v5... | Concrete maritime platform surrounded by instant-death water |
| 4 | **Station** (`station`) | Medium | Confirmed Layout / Inferred Dims | `(-420, 120, 880)` | `180×220×75` | 1v1, 2v2, 3v3, 4v4, 5v5... | Western-themed train station |
| 5 | **Construction** (`construction`) | Hard | Confirmed Layout / Inferred Dims | `(0, 120, 880)` | `170×200×115` | 1v1, 2v2, 3v3, Ranked 1v1, Ranked 2v2... | Mirrored construction site centered around tall crane w/ dangling red shipping crate |
| 6 | **Crossroads** (`crossroads`) | Medium | Confirmed Layout / Inferred Dims | `(420, 120, 880)` | `200×200×85` | 1v1, 2v2, 3v3, 1v1v1, 2v2v2... | Homage to 2006 Classic: Crossroads (4 quadrants, central cross avenues, black rock mountain flank, brown bridge/tower, castle battlement) |
| 7 | **Splash** (`splash`) | Medium | Confirmed Layout / Inferred Dims | `(-420, 120, 1320)` | `160×180×64` | 1v1, 2v2, 3v3, Ranked 1v1, Ranked 2v2... | Mirrored bright inflatable battleground floating on water inside perimeter OOB buoy ring |
| 8 | **Backrooms** (`backrooms`) | Easy | Confirmed Layout / Inferred Dims | `(0, 120, 1320)` | `140×160×32` | 1v1, 2v2, 3v3 | Inspired by Backrooms Level 0 ('The Lobby'), mirrored CQB partition labyrinth |
| 9 | **Onyx** (`onyx`) | Hard | Confirmed Layout / Inferred Dims | `(420, 120, 1320)` | `170×190×82` | 1v1, 2v2, 3v3, 1v1v1, Ranked 1v1... | Cylindrical dark stone pillars suspended over glowing lava pit |
| 10 | **Shooting Range** (`shooting_range`) | Medium | Confirmed Layout / Inferred Dims | `(-480, 120, 1820)` | `260×280×90` | 5v5, 1v1v1, 2v2v2, TDM, FFA | Only map accessible in both Lobby (free testing) and large matches (5v5/1v1v1/2v2v2/TDM/FFA) |
| 11 | **Big Arena** (`big_arena`) | Easy | Confirmed Layout / Inferred Dims | `(0, 120, 1820)` | `240×280×76` | 3v3, 4v4, 5v5, 1v1v1, 2v2v2... | Expanded mirrored version of Arena for 3v3-5v5, Ranked 3v3, Gun Game, TDM, FFA |
| 12 | **Big Crossroads** (`big_crossroads`) | Medium | Confirmed Layout / Inferred Dims | `(480, 120, 1820)` | `280×280×100` | 3v3, 4v4, 5v5, 1v1v1, 2v2v2... | Expanded Crossroads for 3v3-5v5, TDM, FFA, Gun Game |
| 13 | **Big Docks** (`big_docks`) | Medium | **INFERRED EXTENSION** (Not in Official RIVALS) | `(-480, 120, 2320)` | `260×300×86` | 3v3, 4v4, 5v5, TDM, FFA... | FACT CHECK: Official Roblox RIVALS does NOT have a 'Big Docks' map (standard 'Docks' itself runs 1v1-5v5/TDM/FFA/GG; 'Legacy Docks' exists in Private Servers). |
| 14 | **Big Splash** (`big_splash`) | Medium | Confirmed Layout / Inferred Dims | `(0, 120, 2320)` | `250×270×72` | 4v4, 5v5, Gun Game, TDM, FFA | Expanded mirrored Splash for 4v4, 5v5, Gun Game, TDM, FFA |

### Detailed Architectural & Atmospheric Notes per Map
1. **Arena (`arena`)** — Clean mirrored white/light-grey grid deck (`Arena` signature texture), symmetrical opposite spawns, twin flank angled ramps for *Ramp Super Jump*, low/mid angled center cover blocks, zero hazards. Bright neutral studio daylight (`ClockTime = 14.0`, `Brightness = 2.2`, crisp visibility).
2. **Bridge (`bridge`)** — Narrow mirrored Seoul Hangang highway bridge; spawns tucked behind roadside concrete pillars & Jersey barriers; **central climbable yellow bus** displaying `"안녕하세요"` (reachable via Scythe/Double Jump); Yellow *Sensei & Co / Ally Side* vs Purple *Enemy Side* highway fences; strict side rails & **OOB sky ceiling** punishing sustained high-altitude stalling; 1 Jump Shard in OOB flank. Late afternoon golden-hour daylight (`ClockTime = 16.5`).
3. **Docks (`docks`)** — Concrete maritime pier over **instant-elimination water**; **4 climbable 2-story warehouses** (accessible interiors, rooftop ladders, breakable glass windows); center yard of wooden pallets (shoot-through), shipping crates, and **Explosive Barrels** (`50` HP → `75` AoE dmg, respawn per round); OOB shipping terminal w/ red crane + distant ship (red OOB warning if entered). Clear coastal daylight (`ClockTime = 15.0`).
4. **Station (`station`)** — Western train station: 1 tall building near Spawn A + shorter building opposite (both w/ interiors & breakable windows), **2 stationary trains** flanking Spawn B, **overhead rideable black electrical wires**, decorative non-explosive barrels. Warm Western sunset (`ClockTime = 17.2`).
5. **Construction (`construction`)** — Mirrored high-verticality construction site centered on a **tall tower crane with dangling red cargo crate**; 2nd-floor L-shaped diagonal spawns; wooden plank walkways riddled with **fall-through void holes**; **Explosive Barrels** (`50` HP → `75` AoE); overhead *Sensei* (Yellow) & *Nosniy* (Purple) blimps; Jump Shard atop crane. Crisp midday (`ClockTime = 13.5`).
6. **Crossroads (`crossroads`)** — 2006 *Classic: Crossroads* recreation: 4 distinct elevated quadrants, central crossroads avenues, castle turret/battlement, black-rock mountain & tunnel flank, trampolines/ramps; hidden cow & Super Golf ball easter eggs. Clear afternoon (`ClockTime = 14.5`).
7. **Splash (`splash`)** — Mirrored colorful inflatable arena floating over **weak-trampoline water** surrounded by an **instant-death outer OOB buoy ring** (red fade warning); 2 ramps per side + central trampoline; frozen players noclip straight through water to void. Bright tropical noon (`ClockTime = 12.5`, `Brightness = 2.6`).
8. **Backrooms (`backrooms`)** — Level 0 mirrored CQB partition labyrinth; yellow-beige striped wallpaper, acoustic grid ceilings w/ buzzing fluorescent panels, dark moody lighting & `FogEnd = 260` fog limiting long sightlines, loud spatial echo, Super Golf ball easter egg (`ClockTime = 0.0`, `Brightness = 0.9`).
9. **Onyx (`onyx`)** — Cylindrical dark obsidian stone pillars suspended above glowing magma pit; twin spawn pillars; touching lava **bounces player skyward while dealing `10–70` dmg** (`5–70` noted on map page); *ShadowTrojan* chicken head w/ Jump Shard in lava. Dark volcanic cavern lighting (`ClockTime = 21.5`, `BloomIntensity = 0.42`, warm orange glow).
10. **Shooting Range (`shooting_range`)** — Arena-style white grid complex far larger than Big Arena (`260×280`), huge white cover pillars + **overhead rideable black ziplines/ropes**; active in `5v5`/`1v1v1`/`2v2v2`/`TDM`/`FFA` with Lobby trashcans & practice targets hidden (`ClockTime = 14.0`).
11. **Big Arena (`big_arena`)** — Scaled-up mirrored Arena (`240×280`) adding multi-tier flank platforms & ramps for `3v3–5v5`, `Ranked 3v3`, `Gun Game`, `TDM`, `FFA`.
12. **Big Crossroads (`big_crossroads`)** — Scaled-up Crossroads (`280×280`) adding a **3rd tall green hill area**, extra trampolines, and an extra connecting tunnel.
13. **Big Docks (`big_docks`, *Inferred Extension*)** — **Confirmed Fact:** Not present in official Roblox RIVALS (`Docks` + `Legacy Docks` only). **Inferred Build:** `260×300` concrete port pier over lethal water, 6 climbable 2-story warehouses w/ interiors/windows/ladders, dual container lanes, and 6 Explosive Barrels.
14. **Big Splash (`big_splash`)** — Scaled-up mirrored Splash (`250×270`) w/ expanded water moat, bridge, barricade walls, 2 ramps per side, central elevated trampoline connected by a ramp, and wide outer OOB ring.

*(Additional Official Maps Beyond Core 14 for Reference: `Battleground`, `Brawl`, `Chess`, `Clash` [U25p2], `Dimension`, `Gate`, `Graveyard`, `Big Graveyard`, `Iceberg`, `Museum`, `Playground`, `Sandbox`, `Studio`, `Village`, `Westown`, `Big Backrooms`, `Big Onyx`, `Big Station`, `Boss Arena`, `Obby`, `Spleef`, `Gargoyle Tower`, `Zombie Tower`, `Baseplate` + 8 `Legacy` Private-Server maps.)*
