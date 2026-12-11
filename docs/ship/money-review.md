# Money + data review — verdict: SHIP (Producer review; GPT second opinion still owed)

GPT sol hit its usage limit (resets ~4:16 PM) before reviewing. This is the Producer's own pass over ShopService.luau, DataService.Save, EconomyService. Re-run the GPT review when the quota is back (same brief: delegate "Ship GPT: money + data code review").

Checked, OK:
- One `ProcessReceipt` (ShopService.Init). NotProcessedYet when: player absent, profile not loaded after 30 s, receipt in flight, unknown product, grant throws, save fails. PurchaseGranted only after RecordReceipt + `DataService.Save` returned true; duplicate PurchaseId → Granted without a second grant.
- Rollback runs synchronously right after the failed save (no yield), so a waiting autosave can't persist the half-state first. Pets: uid removed + index restored + unequipped. Bananas: clamped at 0 (documented shortcut).
- `DataService.Save` → false when released / stolen / UpdateAsync failed; true for the Studio-only unsaveable local profile (live servers kick on load failure, so they never hold an unsaveable session). A stolen lock now also marks the session released.
- Receipt ledger trim (200): Roblox only re-sends unacknowledged receipts, so trimmed (acknowledged) ids can't come back.
- Banana purchases: server price lookup by id, `Spend` before grant, inputs type/length checked, rate-limited (2/s buy, 4/s equip). Equip by uid, limit 3 (+2 pass).
- PolicyService fail-closed (`restricted[player] ~= false`): restricted/unknown players get no egg of any currency on any path; PetDirect only. Odds sum + every rarity present in every pool asserted in `_selfTest`.
- Pet bonus capped at `Config.Pets.MaxBonus` (+100%) inside the multiplier; nothing sold touches movement (self-test scans catalog fields).
- Bought bananas subtracted from `bananasEarned`.

Minor / follow-ups (not blocking):
- Banana-priced buys (trails, eggs) persist with the 120 s autosave, not instantly — a server crash can lose a few minutes of banana spending/hatches (no Robux involved).
- In Studio, PolicyService often errors → eggs hidden (fail-closed). Test eggs with Test > Player Emulator.
- If UpdateAsync succeeds server-side but the call errors (timeout), memory is rolled back and the next autosave writes the rolled-back state; Roblox re-sends the receipt and it is granted once. Net: one grant. OK.

## Second pass (Producer, Claude-only rule from the owner; Gemini/GPT reviews cancelled)
- Receipt racing the PlayerRemoving final save: grant + RecordReceipt happen before Save; if the final save runs first it persists BOTH the grant and the receipt id, our Save then returns false (released) → memory rollback → NotProcessedYet → on rejoin the id is already in `receipts` → PurchaseGranted, no second grant. Correct.
- Stolen lock: `saveable = false` and `released = true` → every later Save returns false (checked before the Studio-only `true`). Live sessions can't be unsaveable otherwise (load failure kicks). Correct.
- Only caller that reads the new boolean: ShopService (grep). Other callers ignore it — unchanged behaviour.
- Pre-existing, not changed: a failed final (release) save still marks the session released (last ≤ 120 s of play can be lost on a DataStore outage at leave).

## GPT review fixes (2026-12-11, Opus sub-agent)
All 7 GPT findings confirmed by reading the code; none disputed. Smallest fixes, save schema unchanged (old saves load as-is; locks gain an optional `token`).
1. **Same-server rejoin (High, confirmed).** The `leaving[userId]` boolean was cleared by the first of two overlapping departures, so a rejoin could load before the second final save landed. Now a pending-departure **count**; a waiting load aborts if its Player left (it used to deadlock against its own departure) or kicks after 60 s. Each load gets a GUID **session token** stored in the lock; `transformSave` requires job **and** token, so a stale session on the same JobId loses write access.
2. **Credit spendable before saved (High, confirmed).** Grants used to hit the live profile, then save; the buyer could spend during the yield, a failed save "undid" only down to 0, and the retry paid again. New `DataService.SavePurchase(player, purchaseId, apply)`: under the session save lock it applies the delta + PurchaseId to the save copy, writes it, and applies to the live profile only after the write is confirmed. An ambiguous error (retries exhausted, not stolen) → uncached `GetAsync` (`DataStoreGetOptions.UseCache = false`) while still holding the lock; receipt present → applied + Granted, else NotProcessedYet. ShopService `prepareItem` decides the outcome up front (hatch roll + pet uid) so copy and live get the identical change. `payBananas`, undo closures, `pendingHatch`, `DataService.RecordReceipt` removed; purchase bananas still never raise `bananasEarned`; `EconomyService.Announce` refreshes the client + fires `Changed` (analytics) after the save.
3. **200-receipt trim (High, confirmed).** A granted-but-unacknowledged receipt can come back after 200 newer ones → double grant. `trimReceipts` deleted (load, snapshot, record); `receiptOrder` kept for schema compatibility.
4. **Egg odds (High, confirmed).** ShopState `odds` is now one row per pet: `{ kind, name, rarity, pct }` with pct = rarity % / pets of that rarity in the pool (exactly how `kindFor` picks). Menu shows "Name (Rarity)   x%" for every pet above BUY EGG.
5. **Policy pending treated as restricted (Medium, confirmed).** Policy is now pending (no entry) / `eligible` / `restricted`; PolicyService gets 3 tries. A Robux-egg receipt waits ≤ 30 s for the answer, then NotProcessedYet; the banana fallback is paid only on a confirmed restriction (or pets off / full). Eggs stay hidden and refused unless eligible.
6. **Failed final save discarded (Medium, confirmed).** New `releasing` flag (set when the final save starts: `Get` returns nil, autosaves and purchases refused); `released` only after the write is confirmed or the lock is lost. A failed departure keeps its session and retries every 10 s (1 s during shutdown); BindToClose drains in-game sessions and pending departures within 25 s.
7. **Client-trusted combo quests (Medium, confirmed).** `combo_5` / `combo_10` and the combo branch in `advance` removed; `stale()` rerolls saved lists that hold them. The `ComboReport` remote stays (HUD fires it); Main keeps an empty handler so the server never queues unhandled events.

In Studio: place version 166, one Play, every self-test passed (incl. MoveMath / RideMath / AirRideMath), no new errors.
Tests (`_selfTest`, the project's existing harness): DataService — receipts never trimmed (250 kept through load + snapshot), token on load, stale-token / tokenless-lock saves refused, SavePurchase against a fake store (failed write leaves live untouched → retry applies once, replay never re-applies, ambiguous write confirmed by an uncached read, failed final save kept + blocks changes → retry lands). ShopService — per-pet odds list every pool pet once and sum to 100 per egg, replay, failed write + retry pays once, policy pending → NotProcessedYet, restricted → fallback, eligible → pet. EconomyService — a saved `combo_5` list is stale.
Known small side effect: a player whose saved daily list holds a combo quest gets today's list rerolled once (progress/claims on that list reset).
