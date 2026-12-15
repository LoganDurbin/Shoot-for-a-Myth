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

## Decisions

- **Persistence:** ProfileStore, vendored at a pinned upstream commit (see `vendor/ProfileStore/SOURCE.md`). The public Wally index has only third-party forks, none from the author.
- **Data keys:** store `PlayerData_v1` (`PlayerData_v1_Studio` when running in Studio, so tests never touch live data), key `User_<UserId>`, with `AddUserId` on load, so Roblox's right-to-be-forgotten tooling can match them.
- **Version control:** local git only for now (no remote configured). Revisit when Logan decides.
- **Studio place:** "Shoot for a Brainrot" (placeId 89359511155776, universeId 10787814603), a published baseplate. Studio API access is on; Studio playtests save to the `PlayerData_v1_Studio` store.
- **Testing note:** `execute_luau` gets its own copy of each required ModuleScript, separate from the running game's. To test a service from it, start a separate copy (e.g. `DataService.Start()`) rather than reading the live one.

## Design decisions (2026-12-14)

- **Cash-out** rolls a unit directly (rarity, then mutation). No egg in the shot loop.
- **A miss** ends the series and pays a small cash amount that grows with distance, always clearly worth less than cashing out.
- **Eggs** are a separate purchase with in-game cash only, hatching passively on a timer that grows with tier.
- **Shot spots** start on the court and continue past it into new environments (stages); reaching a stage grants a small permanent bonus.
- **Plots:** 6 per server.
- **Theme:** moving away from brainrot; original collectible characters, theme undecided.

## Open questions

- Character theme and the unit roster.
- GitHub remote: waiting for Logan to create an empty private repository (or install `gh`).
- Whether to enable Workspace `AuthorityMode = Server` (Server Authority).
