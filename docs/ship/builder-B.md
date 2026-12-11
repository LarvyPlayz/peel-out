# Ship Builder B: monetization (server)

## Files
| File | Change |
|---|---|
| `src/ServerScriptService/ShopService.luau` | **New** ModuleScript. `Init(remotes)` creates `ShopState`, `ShopBuy`, `ShopEquip` and `PetHatched`. It owns the only `ProcessReceipt`, game-pass caching, the multiplier provider, trails, eggs/pets and the PolicyService gate. `_selfTest()` is included. |
| `src/ServerScriptService/DataService.luau` | Only `Save` changed: it now **returns a boolean** (see below). A lock that is stolen now also sets `released = true`, so a later Save can't report success. All existing callers ignore the return value and still work. |
| `docs/ship/config-append-B.luau` | New `Config.Pets` and `Config.Shop` (prices from prices.md, every id 0). |
| `docs/ship/prices-B-notes.md` | What the code expects and the values I chose. |

## Producer integration (Main.server.luau)
```lua
local ShopService = require(script.Parent.ShopService)
-- in the Studio self-test table:
ShopService = ShopService._selfTest,
-- after EconomyService.Init(remotes):
ShopService.Init(remotes)
```
Also paste `config-append-B.luau` above `return Config` in Config.luau. ShopService asserts on load if Config.Shop or Config.Pets is missing. ShopService uses the existing `Notify` remote for "Not enough bananas", "Hatched a ..." and similar messages when it finds one.

## Receipt flow (MarketplaceService.ProcessReceipt, assigned once in the codebase: `ShopService.luau:Init`)
1. Find the buyer with `Players:GetPlayerByUserId`. If they are not in this server, return **NotProcessedYet**. Roblox retries on their next join.
2. Wait up to 30 s for their profile to finish loading, polling `DataService.Get`. This never starts a new session. If it still isn't loaded, return **NotProcessedYet**.
3. If this `PurchaseId` is being granted and saved right now (in-flight set), return **NotProcessedYet**.
4. If the `PurchaseId` is already in `profile.receipts`, return **PurchaseGranted** without granting again (idempotent).
5. If the product id isn't in Config, warn and return **NotProcessedYet**.
6. Grant in memory:
   - **Bundle**: `EconomyService.Grant(n, "purchase")` (no multiplier), then `bananasEarned -= paid`.
   - **Galaxy Egg**: hatch one pet. If the player is restricted, has full storage or pets are off, they get `fallbackBananas` instead.
   - A grant that errors returns **NotProcessedYet**.
7. Record the receipt with `DataService.RecordReceipt`, then call `DataService.Save(player)`.
8. If the save returned true, return **PurchaseGranted**, then reveal the hatch (`PetHatched` + Notify) and push `ShopState`.
9. If the save failed, remove the receipt from `receipts` / `receiptOrder`, run the grant's undo (bananas back off, clamped at 0; or the pet removed) and return **NotProcessedYet**.

If the player leaves mid-purchase and their final save already contains the grant, the next join finds the receipt (step 4) and returns Granted with no double grant.

**DataService.Save returns** true only when `UpdateAsync` succeeded and the lock was ours. It returns false for a stolen lock, a released session (player leaving), failed retries or no session. **Exception:** a Studio session without API access (`saveable = false`, local profile that never saves) returns **true**, so purchases can be tested in Studio. Nothing persists in that mode.

## Game passes
- VIP (×1.2, VIP Aurora trail, Player attribute `VIP = true` for the name tag), 2x Bananas (×2), +2 Pet Slots (equip limit 3 → 5). Passes with id 0 are hidden and never prompted.
- On join: `UserOwnsGamePassAsync` (in a pcall) for each pass, cached in `profile.gamepasses`. DataService resets that cache every load and never saves it.
- `PromptGamePassPurchaseFinished` (purchased = true) updates the cache live, sets VIP, re-applies the trail and pushes state.
- Multiplier provider (reads the cache only, never yields): `2x? × VIP? × (1 + min(sum of equipped pet bonuses, Config.Pets.MaxBonus))`.

## PolicyService behaviour
- On join, the server calls `PolicyService:GetPolicyInfoForPlayerAsync(player)` in a pcall and caches the result per player. The player counts as **unrestricted only if** the call succeeded and `ArePaidRandomItemsRestricted == false`. An error, a still-pending call or a missing field all count as restricted (fail-closed).
- Restricted players: **all eggs** are hidden from `ShopState.eggs`, including banana eggs, because bananas can be bought with Robux. `ShopBuy("egg", ...)` is refused on the server. `petDirect` (fixed pet, fixed banana price, no randomness) is always offered as the compliant alternative. `paidRandomRestricted = true` is sent so the UI can explain.
- Every egg row in ShopState carries its full odds (`{rarity, pct}`, summing to 100). The Menu must show them before the buy button.
- No trading exists, so `IsPaidItemTradingAllowed` is not needed yet.

## ShopState additions beyond contracts.md (additive)
- `petDirect = {{id, kind, name, rarity, cost}}`, `petLimit`, `petBonusCap`.
- `pets` rows are `{uid, kind, name, rarity, bonus}`. `ShopEquip("pet", uid, on?)` takes the **uid**.

Replication for Builder D:
- Player attribute `EquippedPets` = JSON list of kind ids, set on join and on every state push.
- `PetHatched` S→C `(kindId, rarity, eggId)`. A Robux hatch fires only after its save succeeded.

## [OWNER] Create on Creator Hub (Monetization) and paste ids into Config.Shop
| Creator Hub item | Type | Price (R$) | Config field |
|---|---|---|---|
| VIP | Game Pass | 399 | `Shop.Passes[key="VIP"].id` |
| 2x Bananas | Game Pass | 299 | `Shop.Passes[key="DoubleBananas"].id` |
| +2 Pet Slots | Game Pass | 149 | `Shop.Passes[key="PetSlots"].id` |
| Banana Bunch (300) | Developer Product | 25 | `Shop.Products[key="Bananas_S"].id` |
| Banana Crate (700) | Developer Product | 49 | `Shop.Products[key="Bananas_M"].id` |
| Banana Truck (1,650) | Developer Product | 99 | `Shop.Products[key="Bananas_L"].id` |
| Banana Haul (3,600) | Developer Product | 199 | `Shop.Products[key="Bananas_XL"].id` |
| Galaxy Egg | Developer Product | 75 | `Shop.Eggs[id="egg_galaxy"].productId` |

Also:
- Fill in the Maturity & Compliance questionnaire and **declare paid random items** (eggs).
- Enable Studio API access for DataStores.
- Keep the `robux` fields in sync with Creator Hub prices; they are for display only.
- prices.md warns that the player-list `Bananas` column shows `bananasEarned`, which pets and passes boost. Bought bananas are excluded by this module. Whether to drop the column is the Producer's / owner's call; it lives in Main.

## Studio test steps (Producer)
1. Integrate as above and press Play. The output should show `[SelfTest] ShopService passed`. I ran the same self-test under Lune with stubbed services: it passes, and it fails if you break rollback, the bananasEarned exclusion or the bonus cap.
2. **Trails:** give yourself bananas (Studio profile), then `ShopBuy("trail","trail_cloud")`. The balance drops by 125, a `ShopTrail` appears under HumanoidRootPart, and it survives a reset. `ShopEquip("trail","trail_cloud",false)` removes it.
3. **Eggs/pets:** `ShopBuy("egg","egg_sky")` → bananas −250, `PetHatched` fires and `ShopState.pets` gains a row. Equip it with `ShopEquip("pet", uid)`. The `EquippedPets` attribute updates and banana pickups pay more.
4. **Policy gate:** Test > **Player Emulator**, set a region or policy where paid random items are restricted, then Play. `ShopState.eggs` is empty, `paidRandomRestricted = true`, `ShopBuy("egg","egg_sky")` does nothing and `petDirect` still works.
5. **Purchases** (after pasting real ids): Studio prompts are test purchases and no Robux are charged. Buy Bananas_S: +300 bananas, `bananasEarned` unchanged, `profile.receipts` gains the PurchaseId. Buy VIP: `VIP` attribute set, VIP Aurora listed as owned, banana pickups ×1.2.
6. **Receipt failure path:** covered by the self-test (save failure → NotProcessedYet + rollback). In a live server, a DataStore outage leaves the receipt pending, and Roblox retries it.
7. Optionally, after integration, run the `rbx-process-receipt-misuse` audit. It is built to return PASS: one dispatcher, NotProcessedYet on every failure path, Granted only after a successful save, and a durable PurchaseId ledger.

## Not done / known limits
- Pet followers and the hatch reveal belong to Builder D. Server-wide Legendary+ shout, gifting, Sky Pass and Robux-price fetching (`GetProductInfo`) were not built.
- Banana rollback is clamped at 0: if the player spends bought bananas during a failed save, the retry can net them a little. This is rare.
