<p align="center">
  <img width="100%" src=".github/atelier/cover.svg" alt="The Arena · Roblox   /   Luau" />
</p>

# Roblox Rival Remake

An unofficial Roblox arena-game remake written in Luau.

`Fan project · Roblox / Luau`

**Explore**

<p>
  <a href="#live-screenshots"><img src=".github/atelier/waypoint-1.svg" width="134" alt="Screenshots" /></a>&nbsp;
  <a href="#architecture"><img src=".github/atelier/waypoint-2.svg" width="134" alt="Architecture" /></a>
</p>

<p>
  <a href="#installation"><img src=".github/atelier/waypoint-3.svg" width="134" alt="Setup" /></a>&nbsp;
  <a href="#license"><img src=".github/atelier/waypoint-4.svg" width="134" alt="License" /></a>
</p>

A 1:1 competitive Roblox RIVALS arena shooter remake built in pure `--!strict` Luau with Rojo, Rokit, Lune headless tests, and Selene linting. Features all 55 official RIVALS weapons balanced to Update 25, a 4-wing Lobby with 13 physical Duel Pads and an interactive Shooting Range, 14 competitive and large-scale maps, 20-tier Ranked Competitive with bans and Onyx decay, 8 Arcade modes, 00:00 UTC Daily Shop, Tasks and Contracts, a 70-tier Season Pass, 11 Seasonal Events, damped `Spring` recoil and sway, `ParabolaMath` server-stepped ballistic projectiles with Katana Deflect and Flamethrower Airblast, 2-bone First-Person Arm IK (`BindToRenderStep` `Camera+1`/`Camera+2`), Crosshair-Zoom ADS, a lens-parented Blackout Circular Sniper Scope with 0-Frame Quickscope, Hold Crouch / Slide-Jump / Fast-Fall / Wall-Skid movement physics, procedural HUD overlays (`DamageVignette`, `FrozenVignette`, `Blinded`, `PaintSplatter`, 4-Prong Animated X-Hitmarker), and 3D Red Player & Bot Combat Highlights.

## Table of Contents

<details>
<summary>Open the full section index</summary>

- [Live Screenshots](#live-screenshots)
- [Overview](#overview)
- [55-Weapon Arsenal (Update 25 Balance)](#55-weapon-arsenal-update-25-balance)
- [Lobby, Shooting Range & 14 Maps](#lobby-shooting-range--14-maps)
- [Ranked Competitive, Arcade Modes & Progression](#ranked-competitive-arcade-modes--progression)
- [Gunfeel, Ballistics, Movement & HUD](#gunfeel-ballistics-movement--hud)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Installation](#installation)
- [Usage](#usage)
- [Configuration](#configuration)
- [Documentation](#documentation)
- [Project Structure](#project-structure)
- [Contributing](#contributing)
- [License](#license)

</details>

<img src=".github/atelier/chapter-1.svg" width="100%" alt="" />

## Live Screenshots

Captured directly from live Roblox Studio playtests of `build.rbxlx`:

| Lobby & Duel Pads | Shooting Range |
| :---: | :---: |
| ![Lobby and Duel Pads](docs/screenshots/lobby.jpg) | ![Shooting Range](docs/screenshots/shooting_range.jpg) |

| Pre-Round Loadout Selection | 1v1 Arena Match (`FIGHT!`) |
| :---: | :---: |
| ![Choose Loadout](docs/screenshots/loadout_pick.jpg) | ![Arena 1v1 Match](docs/screenshots/arena_combat.jpg) |

## Overview

This repository implements the complete Roblox RIVALS Update 25 competitive loop in 45 strictly typed `--!strict` Luau modules, passing `luau-lsp analyze` (0 errors, 0 warnings), `selene` (`std = "roblox"`, 0 errors, 0 warnings), and `257` automated headless Lune tests covering weapons, ballistics, lag compensation, maps, Ranked rules, Arcade modes, economy, and UI state.

All 3D weapons, articulated first-person arms, HUD overlays, vignettes, scopes, and world arenas are constructed natively in Luau from Roblox engine primitives (`BasePart`, `Highlight`, `Beam`, `Frame`, `UIGradient`, `UICorner`, `UIStroke`) with zero external binary or copyrighted asset dependencies.

## 55-Weapon Arsenal (Update 25 Balance)

All 55 official weapons across the 4-slot loadout (`Primary`, `Secondary`, `Melee`, `Utility`) are configured in `src/shared/WeaponConfig.luau` and modeled with animatable mechanical sub-parts (`AnimMag`, `AnimBolt`, `AnimPump`, `AnimString`) in `src/shared/WeaponModels.luau` / `WeaponModelSpecs.luau`:

- **Primary (17):** Assault Rifle (0K), Burst Rifle (25K), Shotgun (20K), Sniper (75K), Bow (15K), Crossbow (35K), Gunblade (45K), RPG (25K), Wildcat (35K), Energy Rifle (425K), Flamethrower (400K), Grenade Launcher (425K), Minigun (450K), Paintball Gun (475K), Distortion (700K), Permafrost (600K), Scepter (Event/Special).
- **Secondary (12):** Handgun (0K), Uzi (20K), Revolver (25K), Shorty (20K), Spray (5K), Daggers (30K), Flare Gun (10K), Exogun (350K), Energy Pistols (400K), Slingshot (300K), Warper (650K), Glass Cannon (Event/Special).
- **Melee (11):** Fists (0K), Chainsaw (15K), Knife (20K), Scythe (40K), Katana (45K), Riot Shield (45K), Battle Axe (50K), Trowel (200K), Spear (300K), Maul (550K), Glast Shard (Gun Game / Special).
- **Utility (15):** Grenade (0K), Smoke Grenade (10K), Flashbang (15K), Molotov (25K), War Horn (30K), Satchel (35K), Holodome (40K), Freeze Ray (45K), Jump Pad (Special), Subspace Tripmine (250K), Medkit (300K), Warpstone (400K), Grappler (575K), Elixir (Special), RNG Dice (Special).

Update 25 mechanics implemented server-side include Bow `2.30s` charge and `3`-stud projectile hitbox, Freeze Ray `4.00s` freeze + `2.50s` post-thaw slow, Shorty `8x10` / `12x10` damage curve, Burst Rifle `60 -> 150` stud dropoff, Energy Rifle bounce-only `60`-damage crits, Maul `8`-stud reach, mid-air Warpstone reactivation, Grappler `+1` double jump and enemy facing pull, RPG rocket-jumping, Riot Shield active raise guard, Holodome `CanQuery = false` projectile pass-through, and Subspace Tripmine anti-tunneling triggers with vertical launch.

## Lobby, Shooting Range & 14 Maps

`src/server/WorldBuilder.luau` and `src/server/Maps/*` construct the Lobby and all 14 non-overlapping maps on a verified coordinate grid (`MIN_CLEARANCE_STUDS = 140`):

- **4-Wing Central Lobby (`LobbyBuilder.luau`):** Houses **13 physical Duel Pads** (standard `1v1` through `5v5`, `Beginner 2v2`, `Ranked 1v1`/`2v2`/`3v3`, Arcade Server, and 3-team duels), leaderboard monoliths, cosmetic showcase alcoves, and an integrated **Shooting Range** with live armored dummies, moving/distance targets, destructible trashcans, and free weapon trials (strictly isolated from active combat matches).
- **14 Playable Maps (`MapRegistry.luau`):**

| ID | Map | Difficulty | Size (X x Z) |
| :--- | :--- | :--- | :---: |
| `arena` | Arena | Easy | 140 x 180 |
| `bridge` | Bridge | Easy | 110 x 240 |
| `docks` | Docks | Medium | 180 x 220 |
| `station` | Station | Medium | 180 x 220 |
| `construction` | Construction | Hard | 170 x 200 |
| `crossroads` | Crossroads | Medium | 200 x 200 |
| `splash` | Splash | Medium | 160 x 180 |
| `backrooms` | Backrooms | Easy | 140 x 160 |
| `onyx` | Onyx | Hard | 170 x 190 |
| `shooting_range` | Shooting Range | Medium | 260 x 280 |
| `big_arena` | Big Arena | Easy | 240 x 280 |
| `big_crossroads` | Big Crossroads | Medium | 280 x 280 |
| `big_docks` | Big Docks | Medium | 260 x 300 |
| `big_splash` | Big Splash | Medium | 250 x 270 |

## Ranked Competitive, Arcade Modes & Progression

- **Standard Duels (`MatchService.luau`):** `1v1` to `5v5`, `Beginner 2v2` (`Arena` only), and 3-team duels (`1v1v1`–`3v3v3`). First to `5` rounds, `150 HP`, `90s` round clock, `10s` pre-round loadout selection, Match Point and Sudden Death round lighting cues, and Win Streak tracking with `24h` escalating Key recovery (`5 -> 10 -> 20 -> 40 -> 80 -> 100` Keys).
- **20-Tier Ranked Competitive (`RankedConfig.luau`, `MatchService.luau`):** `10` placement matches (capped at Diamond I / `2,500` ELO), `Bronze I` (`0` ELO) through `Onyx I–III` (`3,000–3,400`), `Nemesis` (`3,600+`, restricted to `3v3`), and Top-200 `Archnemesis`. Pre-match ban phase proposes `3` maps and enforces turn-based `1` Map Ban + `2` Weapon Bans per team. Third-person camera is disabled, Aim Assist is halved, loadout swaps are capped at `2`, Daily ELO Shield protects losses below Platinum I (`1,800` ELO), and Onyx+ accounts incur `100` ELO/day decay if under `10` Ranked matches per `3` days.
- **8 Arcade Modes (`MatchService.luau`, `GameConfig.luau`):** `TDM` (100 HP, 250 pts / 8:00), `FFA` (100 HP, Top 5 win), `Gun Game` (27-weapon ladder ending on `Glast Shard`), `Shield Surge`, `Spleef`, `Mirror`, `Double Trouble`, and `Limitless`.
- **Economy, Tasks, Season Pass & 11 Seasonal Events (`ShopAndEconomyService.luau`, `EventsTasksConfig.luau`, `SkinsWrapsConfig.luau`):**
  - Deterministic **00:00 UTC Daily Shop** rotation with free daily claim, refreshes, and rate-limited purchase endpoints.
  - **Beginner Tasks**, **Daily Tasks**, **Bonus Tasks**, weapon/map **Contracts**, and streak milestones awarding Keys, Skin Tickets, Glory, and seasonal currencies.
  - **70-Tier Season Pass** and **11 Seasonal Events** with matching skins, wraps, charms, finishers, and emotes.

## Gunfeel, Ballistics, Movement & HUD

- **Layered `BindToRenderStep` Camera & 2-Bone Arm IK (`ViewmodelController.luau`, `ViewmodelAnimator.luau`, `WeaponModels.luau`, `Spring.luau`):**
  - `Enum.RenderPriority.Camera.Value + 1` drives sub-stepped 3D damped `Spring` recoil, counter-kick recovery, crouch dip, and slide roll without fighting Roblox `CameraModule`.
  - `Enum.RenderPriority.Camera.Value + 2` updates the weapon viewmodel and solves unequal-bone 2-bone First-Person Arm IK (`FirstPersonArms` kept outside `OFFSET_CACHE`) relative to live `LeftGrip`/`RightGrip` transforms.
- **Server-Stepped Ballistics, Deflect & Airblast (`ProjectileService.luau`, `ParabolaMath.luau`, `CombatService.luau`, `LagCompService.luau`):**
  - `ParabolaMath` drives stepped gravity/bounce projectile trajectories, barrel-cheatback anti-wall-clip spawn checks, and client throw-arc preview `Beam` curves.
  - Live `ActiveProjectiles` registry enables **Katana Deflect** and **Flamethrower Airblast** to intercept and reflect projectiles mid-flight (with Airblast also extinguishing `Molotov` and `Flare Gun` fire zones).
  - Server-side `LagCompService` provides bounded rewind history with `NaN`/`Inf` payload validation.
- **Crosshair-Zoom ADS, Blackout Circular Sniper Scope & 0-Frame Quickscope (`WeaponController.luau`, `SniperScopeUI.luau`):**
  - Non-sniper ADS uses unobstructed Crosshair-Zoom FOV tightening synced to `adsAlpha` spread scaling.
  - Sniper ADS renders a lens-parented 100% opaque Blackout Circular Sniper Scope with mil-dot stadia crosshairs aligned to the actual shot ray, instant `scopedSensitivity` application, and a 0-Frame Quickscope tap window.
- **Competitive Movement (`MovementController.luau`):** Hold Crouch with R15 `OrigHipHeight` preservation, Slide-Jump with `SlideToken` recovery and `easySlide` support, airborne **Fast-Fall** into slide transitions, **Wall-Skid** surface deflection, Coyote Time, Jump Buffering, Double Jump on mobility weapons, and blast-jump impulse preservation.
- **Controls & Tactile Overlays (`KeybindController.luau`, `CrosshairHitmarkerUI.luau`, `HUDController.luau`, `VFXController.luau`, `ReplicationController.luau`):**
  - `15` rebindable actions (`Sprint`, `Crouch` `C`/`LCtrl`, `Reload` `R`, `QuickMelee` `F`, `QuickUtility` `E`/`G`, `LastWeapon` `Q`, `ThirdPerson` `V`, `Inspect` `B`, `Slot1`–`Slot4`, `Scoreboard` `Tab`, `Emote` `T`, `Interact` `G`) plus Mouse Wheel weapon slot cycling.
  - Procedural `DamageVignette`, `FrozenVignette`, `Blinded` (with Dark-Flash toggle), `PaintSplatter`, center **4-Prong Animated X-Hitmarker**, and **3D Red Enemy Combat Highlight** on both Players and Bots respecting colorblind palette settings.

<img src=".github/atelier/chapter-2.svg" width="100%" alt="" />

## Architecture

- **Server Entrypoint (`src/server/ServerBootstrap.server.luau`):** Initializes `DataService`, `WorldBuilder`, `LagCompService`, `ProjectileService`, `CombatService`, `MatchService`, and `ShopAndEconomyService`.
- **Client Entrypoint (`src/client/ClientBootstrap.client.luau`):** Initializes `ClientState`, `KeybindController`, `MovementController`, `ViewmodelController`, `WeaponController`, `VFXController`, `ReplicationController`, and `HUDController` (backed by modular `src/client/UI/*` views).
- **Network Surface (`src/shared/Remotes.luau`):** `34/34` active typed bidirectional `RemoteEvent` contracts (`0` dead remotes) with server-side rate limiting, `NaN`/`Inf` guards, state/phase gating (`LoadoutPick`, Ranked ban turns, Shooting Range isolation), and DataStore load guards (`loadSucceededByPlayer`).

## Prerequisites

- [Rokit](https://github.com/rojo-rbx/rokit) `1.2.0+` (manages pinned CLI versions in `rokit.toml`):
  - `rojo` `7.7.1`
  - `lune` `0.11.1`
  - `luau-lsp` `1.70.1`
  - `selene` `0.32.0`
  - `wally` `0.3.2`
- [Roblox Studio](https://create.roblox.com/) with the Rojo `7.7.1` Studio plugin (or open the built `build.rbxlx` directly)
- Node.js / npm (for convenience scripts in `package.json`)

## Installation

```bash
git clone https://github.com/broamstuck-cybr/Roblox-Rival-Remake.git
cd Roblox-Rival-Remake

# Install pinned Roblox CLI tools from rokit.toml
export PATH="$HOME/.rokit/bin:$PATH"
rokit install
```

Cache the Roblox API global type definitions once for offline `luau-lsp` strict analysis:

```bash
mkdir -p "$HOME/.rokit/cache"
curl -fsSL https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau \
  -o "$HOME/.rokit/cache/globalTypes.d.luau"
```

## Usage

### Typecheck, Lint, Test & Build

```bash
export PATH="$HOME/.rokit/bin:$PATH"

# Generate sourcemap and run strict Luau analysis across all 45 modules (0 errors, 0 warnings)
npm run typecheck

# Run Selene Roblox linter (0 errors, 0 warnings)
npm run lint

# Run headless Lune test suite (162 passing assertions)
npm test

# Build standalone Roblox Studio place file (build.rbxlx)
npm run build

# Or run the entire check pipeline at once
npm run check
```

### Open in Roblox Studio

1. Run `npm run build` to produce `build.rbxlx` in the project root, then open `build.rbxlx` directly in **Roblox Studio** and press **Play** (or **Test -> Local Server** for multi-player duels, Ranked bans, and Arcade modes).
2. For live editing, run `rojo serve default.project.json` and connect the Rojo `7.7.1` Studio plugin to `localhost:34872`.

## Configuration

| File | Purpose |
| :--- | :--- |
| `rokit.toml` | Pinned versions of `rojo`, `lune`, `luau-lsp`, `selene`, and `wally` |
| `default.project.json` | Rojo DataModel mapping (`ReplicatedStorage.Shared`, `ServerScriptService`, `StarterPlayerScripts`) and physics/lighting defaults |
| `.luaurc` | Luau strict typechecking configuration |
| `selene.toml` | Selene Roblox linter rules (`std = "roblox"`) |
| `stylua.toml` | Luau formatter configuration |
| `package.json` | Convenience npm scripts (`sourcemap`, `typecheck`, `lint`, `test`, `build`, `check`) |

## Documentation

- [`docs/PHASE1_RIVALS_1TO1_DOSSIER.md`](docs/PHASE1_RIVALS_1TO1_DOSSIER.md) — Complete Update 25 1:1 specification covering core duels, Ranked, Arcade modes, weapons, maps, economy, and mechanics provenance.
- [`docs/STATS_AND_FORMULAS.json`](docs/STATS_AND_FORMULAS.json) — Machine-readable Update 25 weapon stats, dropoff curves, map parameters, and balance formulas.

## Project Structure

```text
.
├── docs/
│   ├── screenshots/                   # Live Roblox Studio playtest screenshots
│   ├── PHASE1_RIVALS_1TO1_DOSSIER.md  # Update 25 1:1 specification & source audit
│   └── STATS_AND_FORMULAS.json        # Machine-readable weapon & formula data
├── src/
│   ├── client/                        # ClientBootstrap, ClientState, Keybind, Movement, Viewmodel, ViewmodelAnimator, Weapon, VFX, Replication, HUD controllers
│   │   └── UI/                        # Modular HUD views (CrosshairHitmarkerUI, HUDTheme, MatchHUDUI, MenusUI, SniperScopeUI)
│   ├── server/                        # ServerBootstrap, Combat, Data, LagComp, Match, Projectile, ShopAndEconomy, WorldBuilder, ArchKit
│   │   └── Maps/                      # LobbyBuilder, MapKit, MapsArenaAndRange, MapsClassicAndWater, MapsHazardAndCqb, MapsUrbanAndPort
│   └── shared/                        # WeaponConfig, WeaponModels/Specs, MapRegistry, RankedConfig, GameConfig, BallisticsConfig, EventsTasksConfig, SkinsWrapsConfig, Spring, ParabolaMath, CombatMath, AudioFX, Localization, Remotes
├── tests/
│   └── run_tests.luau                 # Headless Lune verification suite (162 tests)
├── default.project.json
├── package.json
├── rokit.toml
├── selene.toml
├── stylua.toml
├── .luaurc
├── .gitignore
├── LICENSE
└── README.md
```

## Contributing

1. Fork the repository and create a feature branch from `main`.
2. Preserve `--!strict` typing, `task.*` scheduling, and server-authoritative `RemoteEvent` validation.
3. Run `npm run check` (`typecheck`, `lint`, `test`, `build`) with zero errors or warnings before opening a pull request.

## License

This project is licensed under the [MIT License](LICENSE).

---

<p><a href="#roblox-rival-remake"><img src=".github/atelier/marginalia.svg" width="134" alt="Back to top" /></a></p>
