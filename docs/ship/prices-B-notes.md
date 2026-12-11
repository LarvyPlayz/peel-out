# Prices the shop code expects (Builder B)

The authoritative prices are in `docs/ship/prices.md`. `docs/ship/config-append-B.luau` uses its numbers. This note covers only what the code assumes and the places where I had to choose something.

## How the code reads prices
- **Banana prices** (trails, banana eggs, PetDirect): the server charges `cost` from Config. The client only sends ids.
- **Robux prices** (`robux` on passes and products, `cost` on the Galaxy Egg): these are for display only. The prompt charges whatever Creator Hub says, so after any price change on Creator Hub, update Config to match.
- **Bundles**: `bananas` is what the receipt grants. It is paid with source `"purchase"` (no multiplier) and subtracted from `bananasEarned`, so bought bananas never show on the lifetime / leaderboard stat.
- **Multipliers**: VIP ×1.2 and 2x ×2 stack (×2.4). Pets add up to `Config.Pets.MaxBonus` = +100%. The most anyone can earn is ×4.8 on gameplay bananas. Quests, the calendar and purchases always pay face value.

## Choices I made (owner can change these in Config)
| Value | Where | Why |
|---|---|---|
| Galaxy Egg `fallbackBananas = 900` | Eggs.egg_galaxy | Pays out only if a Galaxy Egg receipt arrives when the player can't hatch (restricted, storage full or pets off). That can only happen through a client-side prompt, because the server never prompts in those cases. It is a fixed, non-random fulfilment worth about the Bananas_M + S bundles at 75 R$. |
| 10 pet kinds, 2 per rarity | Config.Pets.Kinds | Producer steer: 8 to 10 kinds. Sky and Crystal each have their own 5 (one per rarity). Galaxy's pool is all 10, so a hatch picks a random kind of the rolled rarity. |
| PetDirect kinds | Shop.PetDirect | prices.md named `sky_pup` / `prism_frog` / `orbit_seal`. I mapped them to the new kinds: `puffling` 250 (Common), `prism_frog` 1000 (Rare), `kitefin` 1000 (Rare). Ids are `direct_<kind>`. |
| `MaxPets = 100` | Shop | Inventory cap. Hatching or buying is refused when full. |
| Trail VIP Aurora `cost = 0, pass = "VIP"` | Trails | Free and owned with VIP. It is hidden while the VIP pass id is 0. |
