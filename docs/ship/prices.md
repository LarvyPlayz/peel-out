# PEEL OUT launch prices

Proposed for owner approval. Prices are in bananas or Robux (R$) as shown. Pets and passes boost banana income only.

## Earn rate and first purchases

One session per day, starting with zero bananas, no pets or passes. Times include retries, travel and claims. `Config.Medals` anchors ranked runs: Course 1 Bronze/Silver/Gold at 60/42/32 seconds, Course 2 Gold at 50 seconds and Course 3 Gold at 42 seconds. Courses pay 10 per finish and paying hunts 25, falling to 2/5 after five finishes per map per day. Pickups pay 1 per collectible per 120 seconds. First medal tiers pay 50/100/200/400 cumulatively when skipped. Hub pays zero and tag is disabled in current Config, so neither contributes below.

| Player | Session and gameplay bananas | Claims per session | Total and rate | First Sky Egg / Cloud Puff trail |
|---|---|---|---|---|
| New | 15 min, 5 Course 1 runs at 60s, 25 paid pickups. 50 finish + 25 pickups + 50 first Bronze | 100 from two matching dailies (2 course finishes and 20 pickups) + 50 day-one calendar | 275 / 18.3 per min | ~11 min / ~5 min |
| Average | 20 min, 12 Course 1 runs at 42s, 36 paid pickups. 64 finish + 36 pickups | 140 from two matching dailies (2 course finishes and Course 1 Silver) + 75 day-two calendar | 315 / 15.8 per min | ~16 min / ~8 min |
| Grinder | 30 min, 10 runs on each of Courses 1–3 at Gold pace, rotating maps for 150 paid pickups. 180 finish + 150 pickups | 240 from three matching course dailies + 196 calendar + 43 weekly, rounded | ~809 / 27.0 per min | ~9 min / ~5 min |

The new-player estimate credits pickups at finishes around minutes 2, 5, 8, 11 and 14. With zero quest claims, day one ends at 175 and the next calendar claim reaches 250. Other times divide each price by the session rate. All times assume zero prior spending. Calendar claims pay 50/75/100/150/200/300/500 over seven days (1,375 total). One completed weekly pays 300.

## Config.Shop values

Apply these values to the listed rows in the shop config. Keep the existing colors and stable IDs. Marketplace prices and IDs come from Creator Hub.

| Row | Luau fields | Reason |
|---|---|---|
| Passes · `VIP` | `robux = 399, multiplier = 1.2` | Lounge, skin, exclusive trail and 20% more gameplay bananas. |
| Passes · `DoubleBananas` | `robux = 299, multiplier = 2` | Permanent 2× on gameplay banana rewards. |
| Passes · `PetSlots` | `robux = 149, extraSlots = 2` | Two more companions and more ways to reach the pet bonus cap. |
| Products · `Bananas_S` | `robux = 25, bananas = 300` | 12.00 per R$. Covers a Sky Egg or Mint Breeze. |
| Products · `Bananas_M` | `robux = 49, bananas = 700` | 14.29 per R$. Covers Cloud Puff and Sky Dash. |
| Products · `Bananas_L` | `robux = 99, bananas = 1650` | 16.67 per R$. Covers a Crystal Egg and Sky Dash. |
| Products · `Bananas_XL` | `{ key = "Bananas_XL", id = 0, name = "Banana Haul", desc = "3,600 bananas", robux = 199, bananas = 3600 },` | 18.09 per R$. Covers all five banana trails and a Sky Egg. |
| Trails · `trail_cloud` | `cost = 125` | Cloud Puff, starter trail. |
| Trails · `trail_mint` | `cost = 300` | Mint Breeze. |
| Trails · `trail_cyan` | `cost = 550` | Sky Dash. |
| Trails · `trail_pink` | `cost = 900` | Portal Pink. |
| Trails · `trail_lavender` | `cost = 1400` | Dream Lavender. |
| Trails · `trail_vip` | `cost = 0, pass = "VIP"` | VIP Aurora, included with VIP. |
| Eggs · SkyEgg (`egg_sky`) | `cost = 250, currency = "Bananas"` | First companion. |
| Eggs · CrystalEgg (`egg_crystal`) | `cost = 1000, currency = "Bananas"` | Alternate pet designs at the same odds. |
| Eggs · GalaxyEgg (`egg_galaxy`) | `cost = 75, currency = "Robux"` | Space-themed pets at a single-hatch price. |
| `PetDirect` · Sky Pup | `{ id = "direct_sky_pup", kind = "sky_pup", cost = 250 },` | Guaranteed Common at the Sky price. |
| `PetDirect` · Prism Frog | `{ id = "direct_prism_frog", kind = "prism_frog", cost = 1000 },` | Guaranteed Rare at the Crystal price. |
| `PetDirect` · Orbit Seal | `{ id = "direct_orbit_seal", kind = "orbit_seal", cost = 1000 },` | Guaranteed Galaxy Rare (+10%). Earn 1,000 bananas or buy them with S + M for 74 R$. |

## Hatch odds and income cap

| Each egg | Common | Rare | Epic | Legendary | Mythic | Total |
|---|---:|---:|---:|---:|---:|---:|
| Chance | 60% | 28% | 9% | 2.7% | 0.3% | 100% |
| Pet income bonus | +5% | +10% | +20% | +40% | +75% | |

Each independent hatch averages **+8.905%** before the cap. A first Legendary averages **37.0 hatches** (about 9,259 Sky bananas, 37,037 Crystal bananas or 2,778 R$ at base prices). Legendary or Mythic averages 33.3 hatches. Launch model uses fixed odds.

Add equipped pet bonuses and **cap the sum at +100%**. Three Mythics with both income passes would otherwise reach 7.8× gameplay income, and five would reach 11.4×. The cap brings both to **4.8×** (`2 × 1.2 × 2`). It still lets five Epics reach the cap. The modeled grinder earns about 2,063 per 30 minutes at the cap vs. 4,241 uncapped. Purchases, quest claims and calendar rewards stay at face value.

## Launch risks

- Bundles and earned bananas share a balance. Gate all three random eggs server-side for restricted players or when `PolicyService` is unavailable. Keep guaranteed pets available and show each possible pet and its odds before eligible egg purchases. [Roblox paid random items guidelines](https://create.roblox.com/docs/production/monetization/paid-random-items)
- `Main.server.luau` displays lifetime bananas in the player-list leaderboard. Remove that column before launch to keep paid income boosts out of rankings.
- Pet pricing assumes the shop's pet catalog is enabled once models are ready. Crystal needs distinct pet designs to justify its price at the same odds. Playtest first-visit purchases and farming after five finishes.
