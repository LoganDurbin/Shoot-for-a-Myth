# Game Design (working draft)

Title: **Mythical Basketball** (formerly Shoot for a Myth). Theme: mythical creatures. Well-known myths fill the lower tiers; myths with grander lore sit higher; original myths created for the game fill gaps and the top tiers.
Numbers marked *tune* are placeholders to balance during playtesting.

## Core loop

1. **Shoot a series.** The player shoots from their starting spot. Each shot uses a timing meter.
2. **After a make, choose:**
   - **Cash out:** roll a unit directly, using the odds for the current spot.
   - **Step back:** move to the next spot (harder shot, better odds).
3. **After a miss:** the series ends and the pending roll is lost. The player gets a small cash payout that grows with distance, always worth clearly less than cashing out at that spot (*tune*). A miss from the first spot (Free Throw) pays nothing, so deliberately missing can't be farmed with an autoclicker.
4. **Place units on a plot** to earn income, and claim it at the plot's collect pad.
5. **Spend cash** on upgrades and eggs, and push further next series.

## Shot meter

- Zones: **green** (near-certain make), **grey** (coin flip, 50%), **red** (certain miss).
- Look (2K style): a curved meter beside the player that fills upward while the shot is held; release stops the fill. Clear, separately coloured sections.
- Input: in shooting stance a text prompt shows "Press E" (gamepad: X). Hold to start the shot animation and meter; release to shoot. Touch devices get a SHOOT button only while in stance.
- Animations: the default jump shot for everyone. Later, special shot animations sold for Robux, plus some free but hard to obtain (e.g. index or rebirth rewards).
- The server starts each shot, chooses the green-zone position (randomised per shot), and judges the release. The client reports how long it held on its own meter; the server credits that only within (measured ping + 0.1 s frame slack, capped at 0.35 s) of its own measurement, so lag isn't punished and timing can't be rewound further than the connection explains.
- Playtest measurement: using ping alone left releases ~55 ms late (frame scheduling isn't in `GetNetworkPing`); with the bounded client report, honest releases land within ~20 ms.
- The client never reports a result, a distance, or a reward.

## Shooting flow (planned)

1. **Shoot zone.** The player steps onto the shoot zone pad in the lobby. The server teleports them to their selected starting spot and puts them into shooting stance.
2. **Starting spot.** Chosen in a settings/loadout menu that lists every spot the player has unlocked (Starting Spot upgrade, stages reached). The server validates the choice.
3. **Shot camera.** In stance the camera switches to an offset over-the-shoulder angle that frames the player, the hoop, the "Hold E / X" prompt and the shot meter.
4. **Ball flight.** On release the server's result decides make or miss. The client plays a ball flight to match: a clean make, a rim-in or a miss off the rim, backboard or air ball. The camera follows the ball through its flight and wherever it lands, then returns to the player when the sequence ends.
5. **Step back** moves the player to the next spot in the court (or the next section beyond it) with the same camera flow. Cashing out or missing returns them to the lobby, or lets them shoot again.

Multiple players shoot at the same hoop. Player-to-player collision should be off in the shooting area, and each client shows its own ball flight; other players see a simpler version.

## Map

- **Hub:** a pathway runs away from the court. The court teleporter (shoot zone) is at the court end; three plots line each side of the path; the misc area (shop, upgrades, eggs, ball wheel, leaderboards) is at the far end. Players spawn mid-path.
- **Shooting area:** a long rectangular prism with an open top: floor, two side walls and a back wall behind the hoop. It extends away from the hoop, and nothing is built past its far end, so sections can keep being added.
- **Sections:** the court is section 1. Each further section starts at the same kind of divider line across the floor. Every section is a new environment (stage) with its own spots and either a stat bonus for reaching it or a special item/shop. Section 2 is built as an empty shell to show the pattern.
- **Plots:** see Plots below.
- **Scenery (later):** decorative pieces around the hub and court, and a background scene or boundary wall around the whole map so the baseplate edge isn't visible.

## Spots, stages and environments

- The series moves through spots, starting on the court and continuing past it into new environments (stages). Further spots have smaller green zones and better rarity odds.
- **Stage 1 (court):** Free Throw → Mid-Range → Three → Logo → Half Court → Full Court.
- **Stage 2 (Enchanted Forest):** Mossy Stones → Mushroom Ring → Elder Oak → Moonwell. Stepping into it for the first time grants +10% Roll Luck permanently (kept on rebirth).
- **Stage 3 (Volcanic Forge):** Cinderfall → Obsidian Steps → Dwarven Forge → Dragon's Hoard. A basalt causeway between lava rivers, ending at a dragon's hoard. Stepping into it for the first time grants +15% Roll Luck permanently (added to the forest's, +25% in all).
- **Stage odds rules** (*tune*, applied in `Odds.rarity` on top of each spot's weights, so future stages follow them):
  - **Higher tiers:** each stage past the first raises Legendary, Mythic and Secret weights by 15% of the base (forest ×1.15, forge ×1.3, stage 4 ×1.45, …).
  - **Tier drops:** every 3 stages the lowest remaining tier leaves the pool: Common from stage 4, Uncommon from stage 7, and so on. Progression stays steady rather than jumping at the next stage.
- **Further stages:** new environments beyond the forge (names and settings TBD). Reaching a stage for the first time grants a small permanent stat bonus (*tune*). Ball arcs grow with distance (apex 2.5 + 0.1 × distance), so every archway lintel and anything hung over the shooting line must clear the longest shot that passes under it.
- The **Starting Spot** upgrade lets experienced players begin further back. Players may always choose a closer, safer start.

## Units

- Each cash-out makes two rolls: **rarity** (shaped by spot and Roll Luck), then **mutation** (shaped by Mutation Luck).
- Rarity tiers (draft): Common, Uncommon, Rare, Epic, Legendary, Mythic, Secret. Mutations (draft): None, Gold, Diamond, Rainbow.
- Roster (in `src/shared/Config/Units.luau`, 49 units): 8 each at Common to Legendary, 6 at Mythic, 3 at Secret. Folklore creatures such as Pixie, Gnome, Goblin and Mimic at Common, rising through Griffin, Unicorn and Pegasus, Wyvern and Sphinx, Phoenix, Kraken and the Elder Dragon, to Fenrir, Jormungandr, Behemoth and the World Turtle at Mythic. Original creatures fill gaps (Mushling, Starhorn, Skywhale) and the Secret tier (Hoopwyrm, Slamander, Dunkatrice). Chosen over a fusion mechanic (2026-12-15): more units need only art and config, while fusion would need a model for every result plus its own systems.
- Odds are always shown as percentages, including any active boosts.
- Sell unwanted units for cash *(built)*: 60 seconds of the unit's base income (rarity × mutation, *tune*), from the Beasts panel. A unit on the plot must be picked up first. Epic and rarer or mutated units ask for a second click; a button sells every unplaced plain Common at once. Fusing duplicates for a mutation chance is a later candidate.

## Eggs (passive hatching)

- Bought with in-game cash only. Separate from the shot loop.
- Each egg tier has its own odds and a hatch timer that grows with tier (*tune*).
- Hatching runs on server timestamps (`hatchesAt`), so it continues while offline.
- The number of eggs hatching at once is limited (upgradeable, *tune*).
- *(built)* Tiers (draft, `Config/Eggs`): Basic $1,000 / 1 min (Common–Legendary), Golden $15,000 / 5 min (Uncommon–Mythic), Mythic $250,000 / 20 min (Rare–Secret).
- A bought egg goes straight into the incubator (2 slots, +1 per Egg Slots level up to 6). Once its timer ends the player presses Hatch; the unit is rolled then (rarity with Roll Luck, then mutation with Mutation Luck), exactly like a cash-out.
- The panel shows every tier's odds as percentages, including the player's Roll Luck, before purchase.
- Eggs cost in-game cash only, so they are not paid random items. If cash is ever sold for Robux, eggs need the PolicyService check.
- *(built)* Shop-only eggs appear in the rotating shop, not at the Eggs stall: Crystal $60,000 / 10 min (Rare–Secret), Celestial $600,000 / 30 min (Epic–Secret).

## Rotating shop *(built)*

- The Shop stall sells a rotation of 4 items that changes every 15 minutes, the same in every server (worked out from the clock, so nothing is stored or synced). A countdown shows when the next set arrives.
- The pool is every Shop cosmetic and every shop-only egg. Rarer items are drawn less often (weights per rarity, *tune*): over many rotations, Sparks and Street appear in about 69% of rotations, Rainbow Trail in 13%, the Crystal Egg in 28% and the Celestial Egg in 6% (about once every 4 hours).
- Cosmetics are owned once. Shop eggs are in limited stock: 8 of each per server per rotation, shared by everyone in the server, and at most 3 per player so one player can't take it all (*tune*). Buying needs room in the incubator. Egg cards show the stock left and % odds (with Roll Luck) before purchase.
- The stock is kept per server, in memory: a new server starts with full stock.
- Studio playtests rotate every 5 seconds for testing (`STUDIO_PERIOD` in `ShopRotation`); live servers use 15 minutes.
- Everything is bought with in-game cash.

## Plots

- **6 plots per server**, one assigned per player on join and released on leave. Players spawn at their plot's entrance, on joining and on respawn.
- Units placed on a plot accrue income: `rarity base × mutation multiplier × global multipliers` (upgrades, gamepasses, boosts, rebirths).
- Income is computed from seconds since the last claim and capped at an offline limit (upgradeable, 2 hours to start). No per-tick server loop. The cap counts from the last collect or placement change.
- Claim at the plot's collect pad; the pad shows the pending amount.
- Base income per rarity (*tune*): Common 1/s, Uncommon 3, Rare 8, Epic 20, Legendary 60, Mythic 200, Secret 1000.
- Placing: an empty slot's prompt opens a picker of unplaced units (highest income first); a filled slot's prompt picks the unit up. Only the owner sees their slot prompts. Placements are saved by slot, so a layout follows the player to whichever plot they get.
- Unit models are placeholders (a block in the rarity colour with a mutation-coloured cap) until unit art exists.
- Theme: each plot is a team locker room in its owner's team colour (tiled floor, benches, centre logo). Each slot is a floor spot in front of a locker with a numbered team jersey; the beast stands on the spot, facing into the room. The nameplate on top of the locker shows the number when empty and the beast's name, rarity and income when filled.
- Unit sizes: every model is scaled, keeping its proportions, to fit a box on its spot (6.5 across, 9 tall, 10 deep), times a share by rarity (*tune*): Common 70%, Uncommon 75%, Rare 80%, Epic 85%, Legendary 92%, Mythic and Secret 100%. Art can be built at any size; rarer beasts read as bigger.
- Layout: lockers line the plot's inner walls (14 on the ground floor: 6 on the back wall, 4 on each side), numbered 1–14 left to right as seen from the entrance. More slots come from **extra floors** stacked above (Plot Slots upgrade, VIP), each repeating the ring of slots one floor higher, reached by stairs or a lift in a reserved front corner.

## Economy pacing (*tune*)

Tuned with `tools/economy_sim.luau` (2026-12-15), a simulation over the real config. It models four players by timing accuracy, a 4-second shot, the best spot to cash out from, cheapest-first upgrades and a 14-spot plot. Eggs, the shop, events, boosts, Index sets and offline income are not in it, so real pacing will be somewhat faster. Targets and the simulated result (minutes, 5 seeds per player):

| Milestone | Target | Simulated |
|---|---|---|
| First Legendary | 20–30 | about 10–20 (clumsy players 20–40) |
| First Mythic | 45–60 | about 25–35 (clumsy players 35–70) |
| First Secret | a multi-hour chase | about 50 min to over 6 h |
| First rebirth ($50M) | 2–3 h | about 2 h (clumsy players about 3 h) |

What changed from the drafts: deep spots no longer hand out Mythics and Secrets freely (Secret weight is 0.06 at Moonwell, was 10), upgrade costs start 2–5× higher and grow faster, and the first rebirth costs $50M (was $1M). The make chances are unchanged.

**Stage odds rules (2026-12-15).** Simulated before applying them:
- Removing Commons in stage 2 and Uncommons in stage 3 made progression too quick, so tier drops wait until every third stage.
- With only the ×1.15 / ×1.3 high-tier raise, clumsy and casual players are unchanged. Average and skilled players settle on Mossy Stones instead of Half Court or Full Court, and average players reach the first rebirth in about 100–125 min instead of 135–140.

**Second run (2026-12-15, with stall eggs and Stage 3).** The simulation now buys stall eggs, values an egg's beast over 30 minutes, and counts stage luck bonuses. Results (3 seeds per player):
- **Stage 3 changes nothing in the model:** no profile goes past the forest's first spot in 6 hours.
- **Eggs are a small bonus, not a shortcut:**
  - Players fill the incubator with Basic and Golden eggs early and spend 0.5–1.3M over 6 hours.
  - First Mythic sometimes comes 10–20 minutes sooner. First Secret and first rebirth barely move.
  - The Mythic Egg (250k) is never worth buying.
- **Open finding: stepping back doesn't pay.** Every profile settles within the first hour on shooting one shot per series from its best starting spot and cashing out every make. It never steps back.
  - Each step back multiplies a series' expected value by the make chance (about 0.3–0.6) but raises the beast's value by only about 1.2–1.3×. So a rational player buys the Starting Spot upgrade up to the furthest spot made and stops there.
  - The model never pushes past its target, so it never unlocks deeper spots. Real players will, because new areas and stage bonuses draw them on. But the reward curve itself doesn't reward the step-back loop the game is built around.

## Upgrades (bought with in-game cash, saved)

Each shot upgrade changes a different part of the shot:

| Upgrade | Visible effect | Effect on the shot (decided by the server) |
|---|---|---|
| Green Zone | Wider green band | Larger near-certain window |
| Bigger Rim | Larger hoop | Higher make chance in the grey zone |
| Smaller Ball | Smaller ball | The edge of red becomes grey |
| Starting Spot | Start further back | Unlocks later starting spots |

Other upgrades: Roll Luck, Mutation Luck, Income Multiplier, Offline Cap, Egg Slots *(built)*; Plot Slots comes with extra floors.

- Bought at the Upgrades stall in the hub. Each has levels with a cost growing per level and its effect shown before buying (draft numbers in `Config/Upgrades`, *tune*).
- Starting Spot: each level unlocks the next spot as a start, but only after the player has made a shot from it. The panel lets the player pick any unlocked start, including closer ones.
- A miss from the spot a series started at pays nothing, whichever spot that is.
- Shown cash-out odds include the player's Roll Luck.
- Bigger Rim and Smaller Ball are also visible: each player sees the shared hoop drawn larger (3% per level) and their ball smaller (4% per level) on their own screen only. Other players see the normal hoop; makes are decided by the server from the meter, never from these sizes.

## Cosmetics and styles

*(built: balls, trails, explosions, the Loadout, the rotating Shop and the Ball Wheel; shots and stance balls are drawn for every player with the shooter's cosmetics. The basketball tool and three dribble styles are built with a procedural dribble (no animation yet): Classic, Low Handle and Crossover, the last two from the Shop rotation for now. Shot styles beyond the default wait on animations.)*

Each style type is separate, owned per player, and equipped in the loadout menu:

| Style | What it changes | Sources |
|---|---|---|
| **Shot style** | The shooting animation and the routine while waiting in stance (default: a two-hand free-throw dribble) | Default jumper for everyone; special styles sold for Robux; some free but hard to obtain (index, rebirth, events) |
| **Dribble style** | The dribble animation while moving with the ball | Same sources as shot styles |
| **Ball** | The basketball's look; special balls may carry small stats (size, luck, income) | Rolled on a separate **ball wheel**; some from shop, index or rebirth rewards |
| **Shot trail** | A trail behind the ball in flight | Shop, Robux, rewards |
| **Shot explosion** | An effect when a shot goes in (like Rocket League goal explosions) | Shop, Robux, rewards |

- **Basketball tool:** a hotbar item. When equipped, the player holds their ball and dribbles it as they move, using their dribble style. *(built)* Everyone sees it. It is put away in shooting stance, where the stance ball takes over. The dribble is drawn procedurally, and the arms follow the ball by IK (the hand pushes the ball down and catches it; on a crossover each hand takes its side), so every dribble style stays in sync without an animation. Text-to-animation was tried for the dribble and could not produce quick bounces.
- **Ball wheel:** a separate spin for balls. Built with cash spins ($10,000, *tune*; % odds shown; a duplicate refunds half). If spins can be bought with Robux (or Robux-bought currency), it is a paid random item: PolicyService check, % odds shown, and a direct-purchase alternative for restricted players.
- Cosmetic Robux purchases are granted only in `ProcessReceipt`, like every Robux reward.

## First-time guide *(built)*

New players get five steps, one at a time, with a hint card and a beam showing where to go: head to the court, make a shot, cash out, place the beast, collect the income. Progress comes from saved stats, so it carries over between sessions and finishes for good after the first collect.

## Server-wide events *(built)*

Every hour a 15-minute event starts (then a 45-minute gap), the same in every server (worked out from the clock, no storage). Events are dealt in shuffled cycles, so each comes up equally often and never twice in a row. A banner at the top of the screen shows the running event and its time left, or the next event and when it starts. Numbers are *tune*.

| Event | Effect |
|---|---|
| Lucky Hour | 2× Roll Luck on cash-outs and hatches |
| Mutation Storm | 3× Mutation Luck |
| Hot Hands | 30% wider green window |
| Quick Hatch | Eggs bought during it hatch in half the time |

## Retention (later milestones)

- **Index:** *(built)* every unit in every mutation ever obtained (196 entries), kept when units are sold; units not yet found show as silhouettes. Each complete rarity set (every unit of the rarity, any mutation) gives +5% plot income; each complete Gold, Diamond or Rainbow set gives +10% Mutation Luck; the full Index unlocks the Collector ball. Bonuses are permanent and automatic (*tune*).
- **Rebirth:** *(built)* from the Upgrades panel, for $50M, then ×3 each time (*tune*). Resets cash, uncollected plot income, upgrades and the starting spot; keeps beasts and their placements, the Index, cosmetics, eggs and Robux items. Each rebirth permanently adds +50% plot income and +10% Roll Luck (*tune*); the first unlocks the Reborn trail. A second click confirms.
- **Server moments:** periodic "Hot Hand" luck boost for the whole server; announcements for Full Court makes and top-rarity pulls.
- **Leaderboards:** *(built)* hub boards for Most Cash, Longest Series (most makes in one series) and Rarest Pull (rarity first, then the unit's index, then mutation: mutation only separates pulls of the same unit), Global top 10. Friends and Global tabs in the player list once one store is registered in Creator Hub.
- **Daily goals:** *(built: login streak and quests)* a daily login reward on a 7-day streak (cash on days 1–3 and 5–6; day 4 is a Mythic Egg, delivered once the incubator has room, a big early boost for newer players; day 7 unlocks the exclusive Streak Burst explosion the first time and pays $15,000 after that; a missed day restarts it) and 3 quests a day, the same for everyone (make shots, cash out, start series, hatch eggs, spin the wheel), each paying cash. Rewards grow with rebirths. Days reset at midnight UTC (*tune*). Playtime rewards are not built yet.
- **Trading:** deferred until the economy is stable.

## Monetization (Robux)

| Type | Candidates |
|---|---|
| Gamepasses | 2× Income, VIP (extra incubator slot, chat tag), Auto-Collect, Lucky Shooter (+25% Roll Luck) *(built)* |
| Developer products | Cash packs, 15-minute boosts (income, luck, green zone), Second Chance *(built: a saved token; after a miss past the starting spot, 10 s to continue from the same spot, once per series, cash-out odds shown)*, starter pack |
| Direct purchase | *(built)* Featured Beasts: one specific Epic, Legendary and Mythic a day (no mutation) at fixed prices, the same for everyone; the non-random alternative for restricted players |

Rules:
- All Robux rewards are granted only in `MarketplaceService.ProcessReceipt`, idempotently, with processed receipt IDs stored in the profile.
- Anything bought with Robux that improves a random outcome (luck boosts, Lucky Shooter, Second Chance, luck balls) is a **paid random item**. It needs a per-player `PolicyService` check (`ArePaidRandomItemsRestricted`) enforced on the server, odds shown as percentages before purchase, and a non-random alternative (the direct-purchase shop) for restricted players.

## Build order

1. Shot series: meter, spots, make/miss, miss payout, cash-out roll, units saved to inventory. *(done)*
2. Shooting flow: shoot zone, teleport to starting spot, stance, shot camera, ball flight and follow camera *(done)*; published jump-shot and stance-dribble animations *(done)*.
3. ~~Plots: assignment, placing units, income and claiming.~~ Done (placeholder unit models; server size must not exceed 6).
4. Upgrades, eggs, starting-spot menu, and the cash economy. *(upgrades, the starting-spot menu, eggs and selling done)*
5. Loadout and cosmetics: shot styles, basketball tool and dribble styles, balls and the ball wheel, trails, explosions.
6. Robux items: gamepasses, products, `ProcessReceipt`, the PolicyService path. *(built: Store panel with 2x Income, Auto-Collect and VIP passes, 15-minute income/luck/green boosts and three cash packs; created on Roblox off sale on 2026-12-15, with Pile of Cash and 2x Luck Boost put on sale for testing while the experience is private)*
7. Retention and expansion: index, rebirth, events, leaderboards, sections beyond the court with bonuses and shops.
