# Game Design (working draft)

Title: **Shoot for a Myth**. Theme: mythical creatures. Well-known myths fill the lower tiers; myths with grander lore sit higher; original myths created for the game fill gaps and the top tiers.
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

## Spots, stages and environments

- The series moves through spots, starting on the court and continuing past it into new environments (stages). Further spots have smaller green zones and better rarity odds.
- **Stage 1 (court):** Free Throw → Mid-Range → Three → Logo → Half Court → Full Court.
- **Further stages:** new environments beyond the court (names and settings TBD). Reaching a stage for the first time grants a small permanent stat bonus (*tune*).
- The **Starting Spot** upgrade lets experienced players begin further back. Players may always choose a closer, safer start.

## Units

- Each cash-out makes two rolls: **rarity** (shaped by spot and Roll Luck), then **mutation** (shaped by Mutation Luck).
- Rarity tiers (draft): Common, Uncommon, Rare, Epic, Legendary, Mythic, Secret. Mutations (draft): None, Gold, Diamond, Rainbow.
- Roster (draft, in `src/shared/Config/Units.luau`): folklore creatures such as Pixie and Gnome at Common, rising through Griffin and Minotaur, Phoenix and Kraken, to Fenrir and Jormungandr at Mythic. Secret holds original myths (first: the Hoopwyrm).
- Odds are always shown as percentages, including any active boosts.
- Sell unwanted units for cash. Fusing duplicates for a mutation chance is a later candidate.

## Eggs (passive hatching)

- Bought with in-game cash only. Separate from the shot loop.
- Each egg tier has its own odds and a hatch timer that grows with tier (*tune*).
- Hatching runs on server timestamps (`hatchesAt`), so it continues while offline.
- The number of eggs hatching at once is limited (upgradeable, *tune*).

## Plots

- **6 plots per server**, one assigned per player on join and released on leave.
- Units placed on a plot accrue income: `rarity base × mutation multiplier × global multipliers` (upgrades, gamepasses, boosts, rebirths).
- Income is computed from seconds since the last claim and capped at an offline limit (upgradeable). No per-tick server loop.
- Claim at the plot's collect pad.

## Upgrades (bought with in-game cash, saved)

Each shot upgrade changes a different part of the shot:

| Upgrade | Visible effect | Effect on the shot (decided by the server) |
|---|---|---|
| Green Zone | Wider green band | Larger near-certain window |
| Bigger Rim | Larger hoop | Higher make chance in the grey zone |
| Smaller Ball | Smaller ball | The edge of red becomes grey |
| Starting Spot | Start further back | Unlocks later starting spots |

Other upgrades: Roll Luck, Mutation Luck, Income Multiplier, Plot Slots, Offline Cap, Egg Slots.

**Equippable balls** are collectible items with small stats (size, luck, income), from the shop, index rewards or rebirths.

## Retention (later milestones)

- **Index:** rewards for completing rarity and mutation sets.
- **Rebirth:** reset cash and upgrades for a permanent multiplier and a cosmetic unlock.
- **Server moments:** periodic "Hot Hand" luck boost for the whole server; announcements for Full Court makes and top-rarity pulls.
- **Leaderboards:** longest series, rarest pull, total income (Friends/Global tabs via OrderedDataStore).
- **Daily goals:** daily bonus, playtime rewards, simple quests.
- **Trading:** deferred until the economy is stable.

## Monetization (Robux)

| Type | Candidates |
|---|---|
| Gamepasses | 2× Income, VIP (extra plot slots, chat tag), Auto-Collect, Lucky Shooter |
| Developer products | Cash packs, 15-minute boosts (income, luck, green zone), Second Chance (continue after a miss), starter pack |
| Direct purchase | A rotating shop of specific units or balls at fixed prices |

Rules:
- All Robux rewards are granted only in `MarketplaceService.ProcessReceipt`, idempotently, with processed receipt IDs stored in the profile.
- Anything bought with Robux that improves a random outcome (luck boosts, Lucky Shooter, Second Chance, luck balls) is a **paid random item**. It needs a per-player `PolicyService` check (`ArePaidRandomItemsRestricted`) enforced on the server, odds shown as percentages before purchase, and a non-random alternative (the direct-purchase shop) for restricted players.

## Build order

1. Shot series: meter, spots, make/miss, miss payout, cash-out roll, units saved to inventory.
2. Plots: assignment, placing units, income and claiming.
3. Upgrades, eggs, and the cash economy.
4. Robux items: gamepasses, products, `ProcessReceipt`, the PolicyService path.
5. Retention: index, rebirth, events, leaderboards, stages beyond the court.
