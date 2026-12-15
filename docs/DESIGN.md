# Game Design (working draft)

Working title: TBD. Theme: original collectible characters (not brainrot memes); theme not yet chosen.
Numbers marked *tune* are placeholders to balance during playtesting.

## Core loop

1. **Shoot a series.** The player shoots from their starting spot. Each shot uses a timing meter.
2. **After a make, choose:**
   - **Cash out:** roll a unit directly, using the odds for the current spot.
   - **Step back:** move to the next spot (harder shot, better odds).
3. **After a miss:** the series ends and the pending roll is lost. The player gets a small cash payout that grows with distance, always worth clearly less than cashing out at that spot (*tune*).
4. **Place units on a plot** to earn income, and claim it at the plot's collect pad.
5. **Spend cash** on upgrades and eggs, and push further next series.

## Shot meter

- Zones: **green** (near-certain make), **yellow** (chance), **red/grey** (miss).
- The server starts each shot, chooses meter speed and green-zone position (slightly randomised per shot), and judges the release from its own arrival time, adjusted by the player's measured ping. The client only animates and sends "release".
- The client never reports a result, a distance, or a reward.

## Spots, stages and environments

- The series moves through spots, starting on the court and continuing past it into new environments (stages). Further spots have smaller green zones and better rarity odds.
- **Stage 1 (court):** Free Throw → Mid-Range → Three → Logo → Half Court → Full Court.
- **Further stages:** new environments beyond the court (names and settings TBD). Reaching a stage for the first time grants a small permanent stat bonus (*tune*).
- The **Starting Spot** upgrade lets experienced players begin further back. Players may always choose a closer, safer start.

## Units

- Each cash-out makes two rolls: **rarity** (shaped by spot and Roll Luck), then **mutation** (shaped by Mutation Luck).
- Rarity tiers: Common → … → Secret (list TBD). Mutations: None → Gold → Diamond → Rainbow → … (list TBD).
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
| Bigger Rim | Larger hoop | Higher make chance in the yellow zone |
| Smaller Ball | Smaller ball | The edge of red becomes yellow |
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
