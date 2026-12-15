# Collector_Game

A basketball-shooting collector/grinder for Roblox: make shots to roll collectible units, place them on plots for income. Logan is lead scripter. The game design lives in `docs/DESIGN.md`; keep it current when design decisions change.

## Ground rules

- **The repo is the source of truth for scripts.** Edit Luau here and let Rojo sync it into Studio. Never create or edit scripts through Studio MCP tools.
- **Studio MCP is for inspection and non-script content only:** inspecting the place, playtesting, reading output, and building parts/models.
- **Server-authoritative everything.** The client sends requests; the server validates and decides. Never trust client values for currency, ownership, rewards, prices or odds.
- **All saved-data changes go through `DataService.Mutate(player, fn)`.** The mutator must not yield. It runs on a copy, which is committed only if the mutator finishes without erroring or yielding.
- **Robux rewards are granted only in `MarketplaceService.ProcessReceipt`**, never from a RemoteEvent.
- **Every client-to-server remote is created via `Net.HandleEvent` / `Net.HandleFunction`** with a per-player rate limit. Handlers validate the type and range of every argument.
- **Paid random items** (eggs/rolls bought with Robux, or with Robux-bought currency) require a per-player `PolicyService` check (`ArePaidRandomItemsRestricted`) enforced on the server, and visible % odds before purchase.
- Small, reviewable changes. A new git branch per feature worth isolating. Commit when a piece works.
- Playtest after changes and read the output for errors before claiming something works.
- Ask before deleting or restructuring anything, or making large Studio changes.
- Keep `wally.toml` valid. Tone for project work: formal and professional.

## Toolchain

Pinned in `rokit.toml` (run `rokit install`): Rojo 7.6.1, Wally 0.3.2, StyLua 2.5.2, Selene 0.31.0.

```
wally install        # restore packages (none yet)
rojo serve           # live sync into Studio (Rojo plugin must be connected)
rojo build -o build.rbxl
stylua src           # format
selene src           # lint
```

## Layout

| Repo path | Studio location |
|---|---|
| `src/server` | `ServerScriptService` |
| `src/client` | `StarterPlayer.StarterPlayerScripts` |
| `src/shared` | `ReplicatedStorage.Shared` |
| `vendor/ProfileStore/ProfileStore.luau` | `ServerScriptService.Vendor.ProfileStore` |
| `Packages` / `ServerPackages` (Wally, git-ignored) | `ReplicatedStorage.Packages` / `ServerScriptService.ServerPackages` |

- `src/server/Main.server.luau` — server entry; starts services.
- `src/server/Services/DataService.luau` — ProfileStore sessions, `Mutate`, `GetSnapshot`, `OnChanged`.
- `src/server/Services/Net.luau` — creates remotes under `ReplicatedStorage.Remotes`, with rate limiting.
- `src/server/Util/RateLimiter.luau` — per-player token bucket.
- `src/server/Config/DataTemplate.luau` — default saved-data shape.
- `src/shared/Remotes.luau` — client lookup of remotes.
- `src/server/Services/ShotService.luau` — shooting stance (shoot zone → placed on the starting spot with walking, jumping and turning off, not anchored, moved as the series moves; player attributes `ShotStance`, `ShotSpot`), shot series state, server-judged makes, cash-out rolls, miss payouts (remotes `Shot_Begin`, `Shot_Release`, `Shot_Decide`, `Shot_Leave`).
- `src/server/Services/PlotService.luau` + `src/server/Util/PlotMap.luau` — plot assigned on data load (player attribute `PlotIndex`, owner sign), freed on leave; the owner spawns just inside its entrance arch (`PlotMap` `Spawn`, from `ArchLeft`/`ArchRight`), on joining and on every respawn; slot `ProximityPrompt`s (`SlotPrompt`, attributes `SlotKey`, `PlotIndex`; slot attribute `Occupied`); unit models standing on each spot in front of its locker, scaled to fit `SPOT_BUDGET` × the rarity's `DisplayScale`, with the unit's name, rarity and income on the locker nameplate; collect pad (touch) with live pending income. Remotes `Plot_Place`, `Plot_PickUp`, `Inventory_Get`; server-to-client `Inventory_Update`, `Plot_Collected`. Placements are saved by slot key (`"<floor>-<slot>"`), not by plot.
- `src/shared/Income.luau` — plot income from timestamps (`IncomeBanked` + rate × time since `IncomeSince`, capped by the Offline Cap upgrade); bank before changing placements or income upgrades. Rates are `IncomePerSecond` in `Config/Rarities` × mutation `IncomeMultiplier` × the Income upgrade.
- Stages: `Spots.Stages` (in `src/shared/Config/Spots.luau`) names each stage and its Roll Luck bonus. The first step back into a stage's first spot saves `StageReached` (ShotService `decide`) and adds that bonus permanently through `Perks` (kept on rebirth); the client toasts the new stage.
- `src/shared/Config/Upgrades.luau` + `src/server/Services/UpgradeService.luau` — cash upgrades (levels saved in `Upgrades`, costs and effects in one shared place: `ShotModifiers`, `Luck`, `IncomeMultiplier`, `IncomeCapSeconds`, `MaxStartSpot`) and the chosen `StartSpot`. Starting Spot levels need a make from that spot first (`Stats.BestSpot`). Remotes `Upgrade_Buy`, `Upgrade_SetStartSpot`, `Upgrades_Get`; server-to-client `Upgrades_Update`. The Upgrades stall's prompt (`StallPrompt`, attribute `StallId`) opens the panel.
- `src/shared/Config/Eggs.luau` + `src/server/Services/EggService.luau` — egg tiers (price, hatch time, rarity weights; odds via `Odds.egg`), bought with cash at the Eggs stall (shop-only tiers come from the rotating shop) into the incubator (`Eggs`, keyed by egg uid, `HatchesAt` from `os.time()`, at most `Upgrades.EggSlots`), hatched by the player once ready; the unit is rolled at hatch with the player's luck. Remotes `Egg_Buy`, `Egg_Hatch`, `Eggs_Get`; server-to-client `Eggs_Update`.
- `src/shared/Config/Cosmetics.luau` + `src/shared/Config/BallWheel.luau` + `src/server/Services/CosmeticService.luau` — balls, trails, explosions and dribble styles (one default each; others from the rotating Shop or the Ball Wheel). Saved in `Cosmetics.Owned` / `Cosmetics.Equipped`; equipped ids copied to player attributes `EquippedBall` / `EquippedTrail` / `EquippedExplosion` / `EquippedDribble` so every client draws each player's shots. Remotes `Cosmetic_Equip`, `Wheel_Spin` (cash; duplicates refund half), `Cosmetics_Get`; server-to-client `Cosmetics_Update`.
- `src/shared/ShopRotation.luau` + `src/server/Services/ShopService.luau` — the rotating shop at the Shop stall: 4 items every 15 minutes, the same everywhere (seeded from the rotation number), drawn by rarity from Shop cosmetics and shop-only eggs. Shop eggs have a per-server stock (`SERVER_STOCK`, in ShopService memory, reset each rotation) and a per-player limit (`PLAYER_LIMIT`, saved in `ShopPurchases`). Studio playtests rotate every 5 s (`STUDIO_PERIOD`). Remotes `Shop_Buy`, `Shop_Get`; server-to-client `Shop_Update`. `src/server/Util/Incubator.luau` — adding eggs to the incubator, shared with EggService.
- `src/server/Services/BasketballService.luau` — gives every player the `Basketball` hotbar Tool (no handle) on spawn; puts it away while the player is in stance.
- `src/shared/Config/Monetization.luau` + `src/server/Services/MonetizationService.luau` + `src/server/Util/PaidRandomPolicy.luau` — the Robux Store: gamepasses (ownership read from Roblox into `Robux.Passes`), developer products granted only in `ProcessReceipt` (once per purchase id in `Robux.Receipts`; `PurchaseGranted` only after a save that includes it, `DataService.SaveAndWait`), and the PolicyService check (player attribute `PaidRandomRestricted`; PaidRandom products refused for restricted players; a restricted player who bought cash can't buy eggs or wheel spins). Remotes `Store_Prompt`, `Store_Get`; server-to-client `Store_Update`. Second Chance is a saved token (`Robux.SecondChances`): after a miss past the starting spot ShotService keeps the series in state `Missed` for `SECOND_CHANCE_WINDOW` seconds (remote `Shot_Continue`: `Use`, `Hold` while the purchase prompt is open, `Decline`; once per series; not offered to restricted players). Lucky Shooter is a PaidRandom pass (+25% Roll Luck). Featured Beasts (`src/shared/Featured.luau`): one Epic, Legendary and Mythic a day, the same for everyone; the beast is recorded in `Robux.FeaturedPending` when the prompt opens and granted in ProcessReceipt; not random, so shown to restricted players. `src/shared/Perks.luau` combines upgrades, passes and boosts (luck, shot modifiers, egg slots, income multiplier); `Income.Pending` counts the Income boost only for the time it ran.
- `src/shared/Index.luau` + `src/server/Services/IndexService.luau` + `src/server/Util/IndexRecord.luau` — the Index: every unit in every mutation ever obtained (`Index`, keys `"<unitId>:<mutation>"`, kept when sold), recorded in `UnitRoll.Add` and backfilled from owned units on load. Sets apply automatically: each complete rarity +5% plot income (income banked first), each complete Gold/Diamond/Rainbow set +10% Mutation Luck (both through `Perks`), all 96 entries unlock the `CollectorBall` (cosmetic Source `Index`). Remote `Index_Get`; server-to-client `Index_Update`. Client `src/client/IndexController.luau` + `src/client/IndexUI.luau` (Index HUD button; silhouettes for units not found; toasts for completed sets).
- `src/shared/Config/Rebirth.luau` + `src/server/Util/RebirthReset.luau` — Rebirth, on the Upgrades panel (remote `Rebirth`, handled in UpgradeService, with the rebirth count the player confirmed): costs `Rebirth.Cost(Rebirths)` cash; resets cash, uncollected income, upgrades and the starting spot; keeps units, placements, Index, cosmetics, eggs and Robux items. Each rebirth adds +50% plot income and +10% Roll Luck through `Perks`; the first grants the `RebornTrail` (cosmetic Source `Rebirth`). Saved in `Rebirths`.
- `src/shared/Config/Daily.luau` + `src/server/Util/DailyState.luau` + `src/server/Services/DailyService.luau` — Daily goals (UTC days): a login reward on a 7-day streak (a missed day restarts it; day 4 is a Mythic Egg, held in `Daily.PendingEggs` while the incubator is full; the first day 7 unlocks the `StreakBurst` explosion, cosmetic Source `Streak`, later ones pay cash), and 3 quests a day, the same for everyone (seeded from the day), whose progress is how far a `Stats` value has moved since the day began (`Daily.Baseline`). Cash rewards × the rebirth income bonus. Saved in `Daily`. Remotes `Daily_Get`, `Daily_ClaimLogin`, `Daily_ClaimQuest`; server-to-client `Daily_Update`. Client `src/client/DailyController.luau` + `src/client/DailyUI.luau` (Daily HUD button with a "!" when something can be claimed).
- `src/server/Services/InventoryService.luau` — selling units (remote `Unit_Sell`, a list of up to 100 unit uids; placed units are skipped) for `Income.SellValue` (60 s of the unit's base income).
- `src/server/Util/UnitRoll.luau` — rolls a unit (rarity, unit, mutation) and adds it to data; used by cash-outs and hatching. `src/server/Util/StallPrompt.luau` — the "Open" prompt on a hub stall.
- `src/server/Services/CharacterService.luau` — `Characters` collision group, so players don't collide with each other.
- `src/server/Util/CourtMap.luau` + `src/shared/MapTags.luau` — map parts found by CollectionService tag (`ShotSpot`, `RimCenter`, `ShootZone`, `CourtExit`, `Plot`), never by path.
- `src/server/Services/LeaderstatsService.luau` — shows Cash in the player list.
- `src/server/Services/LeaderboardService.luau` + `src/server/Util/PullScore.luau` — persistent leaderboards: Most Cash, Longest Series (`Stats.LongestSeries`, most makes in one series) and Rarest Pull (`Stats.BestPull`, a PullScore: rarity, then the unit's index in `Units.List`, then mutation; a higher rarity or index always wins). One OrderedDataStore each (`LB_Cash_v1`, `LB_Series_v1`, `LB_RarestPull_v2`, `_Studio` in Studio), key `User_<UserId>`, written by the server when a score changes (every 2 min) and on leave; the hub boards (tag `Leaderboard`, attribute `BoardId`) show the Global top 10, refreshed every minute (both every 15 s in Studio).
- `src/server/Util/WeightedRandom.luau` — picks from odds entries.
- `src/shared/Config/` — Spots, Rarities, Mutations, Units (draft numbers marked *tune*).
- `src/shared/ShotRules.luau` — meter zones, make chances, latency credit; `src/shared/Odds.luau` — odds shown to players and used by the server.
- `src/client/ShotController.luau` — follows the server's stance, input (Input Action System: hold E / gamepad X to shoot, Q / gamepad B to leave; SHOOT button on touch only), shot flow.
- `src/client/ShotCamera.luau` — stance camera 65° around from behind the shooter toward their right (tuned with Logan); follows the ball during a shot.
- `src/client/BallFlight.luau` — ball flight for a result the server already decided (`Outcome`: Make, RimOut, Airball), drawn with the shooter's ball, trail and explosion. The server sends `Shot_Played(shooter, outcome)` to every other client, so everyone sees every shot.
- `src/client/ShotMeter.luau` — 2K-style curved meter, a ScreenGui projected beside the character each frame. (BillboardGuis don't show in Studio MCP screenshots, so a projected ScreenGui keeps it verifiable.)
- `src/client/ShotUI.luau` — prompt, touch SHOOT button, cash-out panel, result toasts.
- `src/client/ShotAnimation.luau` + `src/shared/Config/ShotStyles.luau` — plays the equipped shot style's looped stance routine and its shot. While an animation id is empty, Studio playtests fall back to the KeyframeSequence in `ReplicatedStorage.DevAnimations` (live games play nothing).
- `src/client/PlotController.luau` + `src/client/PlotUI.luau` — shows only the owner's slot prompts, unit picker for an empty slot, pick-up on a filled one, collect toast.
- `src/client/UpgradeController.luau` + `src/client/UpgradeUI.luau` — the Upgrades panel (starting-spot selector, one row per upgrade); passes Roll Luck to `ShotUI` so the cash-out odds include it.
- `src/client/EggController.luau` + `src/client/EggUI.luau` — the Eggs panel (incubator with countdowns and Hatch buttons; one card per tier with price, hatch time and % odds including Roll Luck), hatch toast.
- `src/client/CosmeticController.luau` + `src/client/CosmeticUI.luau` — Loadout panel (HUD button; tabs per category) and Ball Wheel (BallWheel stall; % odds shown) panels. `src/client/ShotExplosion.luau` — the make burst at the rim. `src/client/ShopController.luau` + `src/client/ShopUI.luau` — the rotating Shop panel (countdown, egg odds).
- `src/client/InventoryController.luau` + `src/client/InventoryUI.luau` — the Beasts HUD button and panel: every owned unit, highest income first, Sell on units not on the plot (Epic and above, or any mutation, asks for a second click), and "Sell plain Commons".
- `src/client/StoreController.luau` + `src/client/StoreUI.luau` — the Store panel (gold HUD button) and the VIP chat tag; `src/client/PerkState.luau` keeps the player's levels, passes and boosts for menus and re-fires luck when a boost starts or ends.
- `src/shared/Config/Events.luau` + `src/shared/Events.luau` — server-wide events (Lucky Hour, Mutation Storm, Hot Hands, Quick Hatch): a `DURATION` event at the start of every `PERIOD` (10 of 30 min; Studio 25 of 60 s, `STUDIO_PERIOD`), picked from the round number by seeded shuffled cycles, so every server agrees with no remote. Effects apply through `Perks` (luck, green window; `PerkState` re-fires luck at event edges) and `Incubator.HatchSeconds`. `src/client/EventHud.luau` — the top-centre banner.
- `src/shared/Tutorial.luau` + `src/server/Services/TutorialService.luau` + `src/client/TutorialController.luau` — the first-time guide (court, make a shot, cash out, place a beast, collect): the step is worked out from saved `Stats` (`SeriesStarted`, `Makes`, `CashOuts`, `Collects`, the last counted by pad collects in PlotService) and `Placed`, and put on the player attribute `TutorialStep` (0 when done), so nothing extra is saved. The client shows a hint card under the event banner and a beam to a local anchor at the target (the court pad, the player's plot, its collect pad).
- `src/client/BoostHud.luau` — bottom-left badges (icon, name, time left) for each active Robux boost; under the HUD buttons on touch screens. `src/client/Panels.luau` — one menu open at a time: every panel registers its `Visible`/`Enabled` flag, and opening one closes the others.
- `src/client/FitPanel.luau` — a UIScale that shrinks a fixed-size panel to fit small screens; used by every panel.
- `src/client/BallHolders.luau` — for every player, draws a dribbling ball (`src/client/DribbleBall.luau`, procedural, from the dribble style; the hands follow it by `IKControl`, the target attached to the root part) while they hold the Basketball tool, and other players' stance balls (found from their replicated stance track; hidden while their shot is in flight).
- `src/client/StanceBall.luau` + `src/client/BallVisual.luau` — the ball dribbled between both hands in stance, timed from the stance animation (`Start`/`Stop` for the local player, `New` for any character); shared ball builder (ball 1.8 studs with basketball seam decals drawn by `tools/ball_seams.py`, shrunk by Smaller Ball on the owner's screen), dressed from a player's equipped cosmetics.
- `src/client/HoopVisual.luau` — scales the hoop's `Rim` and `Net` around `RimCenter` for Bigger Rim, on the local player's screen only (the server never reads the hoop's size); reapplied when the hoop streams in. Gives the shot the rim radius the player sees.

## Unit art

`ServerStorage.UnitModels.<unit Id>` (a Model) is used for a placed unit when present; otherwise a placeholder block. Convention: the pivot is at the model's feet and it faces along the pivot's LookVector. Build at any size: the server scales it to fit the spot. All 24 units have a part-built model (saved in the place, not the repo). `src/server/Util/MutationLook.luau` restyles a placed copy for its mutation (Gold metal, Diamond glass, Rainbow colour bands by height, plus sparkles and a light); parts named `Eye`, `Pupil`, `Glint` or `LightSource` are left alone. The placeholder block (with a mutation-coloured cap) remains for any unit without a model.

## Map (built in Studio, not in Rojo)

`Workspace.Map` is built content, saved in the place file, not in the repo. Floor top is y = 1; the court runs toward +Z from the hoop at z ≈ 0.
- `Hub`: `Plaza`; `Pathway` running along −Z from the court (asphalt with a terracotta centre lane, court lines, neon curbs, street lamps and planters, a ring around the spawn); `Spawn` (0, −132); `CourtTeleporter.ShootZone` (z −16, tag `ShootZone`, an invisible 12 × 12 touch trigger under the `Pad` visuals: a basketball pad with a light column) and `CourtTeleporter.ReturnPoint` (tag `CourtExit`); `MiscArea` at the far end (stalls `Shop` and `Upgrades` on the −X side, `Eggs` and `BallWheel` on the +X side, facing the open centre, each with an `Interact` part tagged `Stall` with attribute `StallId` = the stall's name and a `Sign`, kept when the stall is restyled (the rest: `Structure`, striped `Awning`, themed `Goods`, and an anchored, posed R15 `Worker` in costume holding a prop), and `Leaderboards`: `MostCash`, `LongestSeries`, `RarestPull` models, tag `Leaderboard`, attribute `BoardId`, filled by LeaderboardService), a fountain with a giant basketball in the centre (z −283), with open space between it and the leaderboards.
- `Scenery`: `Boundary` (brick wall with lamp pillars around x ±112, z −354..216, and a `Skyline` of buildings beyond it; the Baseplate is grass) and `Decor` (trees, benches, bins, street hoops, string lights).
- `ShootingArea.Section1_Court`: `Floor`, `Lines`, `Walls` (open top; `WallBack`, facing the hub, is glass in a `GlassFrame` so the court shows from the hub; `WallLeft`/`WallRight` are invisible but solid), `Arena` (decor only: sideline `AdBoards`, `Stands` with a seated `Crowd`, `FloorDetail` with spot rings, a hanging `Scoreboard` at y 34 and `LightRig` trusses at y 40, both above the highest ball arc, about y 20), `Hoop` (`RimCenter` is the primary part, at (0, 11, 11.25), attribute `RimRadius` 1.4, sized for the 1.5-stud ball; `ModelStreamingMode` Atomic), `ShotSpots` (parts named by Spot id with `SpotIndex`), `LobbyReturn` pad.
- `ShootingArea.Section2_Forest` (stage 2, Enchanted Forest): `Divider` at z = 104 (the `Line` every new section starts with, and an `Archway` whose lintel is above every ball arc), grass `Floor`, invisible solid `WallLeft`/`WallRight`/`WallEnd` behind hedges, `ShotSpots` (`MossyStones` z 116, `MushroomRing` 138, `ElderOak` 162, `Moonwell` 188; SpotIndex 7–10), `Path`, and `Forest` decor (trees outside the walls, glowing mushrooms, fireflies, a feature at each spot). Nothing is built past z = 209. Shots from here pass under the court's `Scoreboard` and `LightRig`; anything built over the shooting line must stay above about y 31.
- `Plots.Plot1..6` (tag `Plot`, `PlotIndex`; 1–3 on the −X side, 4–6 on the +X side, entrances facing the path): team locker rooms in the plot's accent colour, 52 deep × 64 wide, walls 10 high. `Base` (tiled floor), `Walls`, `Floors.Floor1.Slots.Slot1..14` (the floor spots beasts stand on, 6 along the back wall and 4 along each side, numbered left to right as seen from the entrance: 1–4 left wall, 5–10 back wall, 11–14 right wall; attributes `SlotIndex`, `FacingX`/`FacingZ` = direction into the room), `Lockers.Locker<N>` (a shallow backdrop locker behind each spot with a numbered team jersey; attributes `FloorIndex`, `SlotIndex`; its `Nameplate.Plate` SurfaceGui, on top of the locker, has `Title` and `Detail` labels that PlotService fills), `LockerRoom` (centre logo, benches), `LiftSpot` (reserved for stairs to the next floor), `CollectPad`, `OwnerSign` (21 × 4.4, in front of the `ArchLeft`/`ArchRight` pillars; its text wraps onto two lines for long names), `Home`. Attributes `FloorHeight` (14) and `FloorsBuilt` (1) for vertical expansion.
- Animations are published (ids in `Config/ShotStyles`); the rig and unpublished copies were removed. To edit one, import it into the Clip Editor by id. In Studio playtests a KeyframeSequence in `ReplicatedStorage.DevAnimations` overrides the published id, for previewing; delete the preview copy once its animation is published.

## Decisions

- **Persistence:** ProfileStore, vendored at a pinned upstream commit (see `vendor/ProfileStore/SOURCE.md`). The public Wally index has only third-party forks, none from the author.
- **Data keys:** store `PlayerData_v1` (`PlayerData_v1_Studio` when running in Studio, so tests never touch live data), key `User_<UserId>`, with `AddUserId` on load, so Roblox's right-to-be-forgotten tooling can match them.
- **Version control:** GitHub `LoganDurbin/Shoot-for-a-Myth` (`origin`). `main` is pushed; feature work goes on `feature/*` branches.
- **Studio place:** "Shoot for a Brainrot" (placeId 89359511155776, universeId 10787814603), a published baseplate. Studio API access is on; Studio playtests save to the `PlayerData_v1_Studio` store.
- **Testing note:** `user_mouse_input` clicks land 58 px lower than the given point (Roblox's top bar), so click at screenshot y − 58.
- **Testing note:** `execute_luau` gets its own copy of each required ModuleScript, separate from the running game's. To test a service from it, start a separate copy (e.g. `DataService.Start()`) rather than reading the live one.

## Design decisions (2026-12-14)

- **Cash-out** rolls a unit directly (rarity, then mutation). No egg in the shot loop.
- **A miss** ends the series and pays a small cash amount that grows with distance, always clearly worth less than cashing out.
- **Eggs** are a separate purchase with in-game cash only, hatching passively on a timer that grows with tier.
- **Shot spots** start on the court and continue past it into new environments (stages); reaching a stage grants a small permanent bonus.
- **Plots:** 6 per server.
- **Theme:** mythical creatures (title: Shoot for a Myth). Well-known myths at lower tiers, grander lore higher, original myths filling gaps and the top tiers.
- **Miss payout** is zero at the spot a series started from (whichever starting spot the player picked), so deliberate misses can't be farmed.

## Open questions

- Final unit roster, art, and the original myths.
- Whether to enable Workspace `AuthorityMode = Server` (Server Authority).
