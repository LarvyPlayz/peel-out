# Ship run contracts (Ship Producer, 2026-12-11) — every Ship builder reads this

Root: C:\Users\Owner\.t3\scratch\2026-12-09-yo-so-i-m-gonna-934a0995 (not git). Code in src/ (Rojo layout: src/ServerScriptService, src/StarterPlayer/StarterPlayerScripts, src/ReplicatedStorage/Shared).

## Hard rules
- NO Studio access for builders (no execute_luau, no Play, no save). The Ship Producer is the only Studio writer and integrates. Read-only Studio MCP calls are allowed (get_best_practices, skills, search_asset, script_read).
- Original IP only. Never touch: Movement.client.luau, MoveMath.luau, Juice.luau (byte-identical), maps (src/tools/maps/*), art, Rides.client / RideBody / RideGuard / Pinwheel / GlideKite / RideMath / AirRideMath, Config.Rides / Config.Pinwheel / Config.Glide.
- Shared files Config.luau, HUD.client.luau, Main.server.luau: do NOT edit them. Put your Config rows in `docs/ship/config-append-<you>.luau` (a Lua snippet of new top-level Config keys); the Producer appends them. New server modules expose `Init(remotes: Folder)` that creates their own RemoteEvents inside `remotes`; the Producer adds the require + Init line to Main.
- Files: UTF-8, LF, ASCII-only comments. `--!strict`. Use current APIs (Input Action System, PreferredInput, Audio API, PolicyService, MarketplaceService.ProcessReceipt). Never deprecated APIs.
- Type check before you report: `cd tools-cache && rojo sourcemap peelout.project.json -o sourcemap.json && luau-lsp analyze --definitions=@roblox=globalTypes.d.luau --sourcemap=sourcemap.json <your files>` (known noise: "Unknown require" for Juice). Zero new errors.
- New logic gets a pure `_selfTest()` in the module (pattern: DataService._selfTest / EconomyService._selfTest, run by Main in Studio, `[SelfTest] <Name> passed`), asserting relative to Config, never hard-coded tuned numbers.
- Nothing purchasable may affect movement, timers, rides, tag or leaderboards. Gold / saturated yellow (#FFC83D) is ONLY for bananas/collectibles.
- Owner's personal details never go anywhere.

## Existing data (DataService.Profile, src/ServerScriptService/DataService.luau)
Already has: xp, level, bananas, bananasEarned, pbs, medals, streakDays, pets {[uid]={kind,rarity}}, equippedPets, index, skins, equippedSkin, trails (Flags), equippedTrail, hats, quests, weekly, calendar, pass, receipts + receiptOrder (DataService.RecordReceipt), gamepasses (reset each load = live-checked cache), and NEW: settings {[string]=number}, hints (Flags), badges (Flags), stats {[string]=number}. Mutate the table from DataService.Get(player); it autosaves every 120 s and on leave.
EconomyService: Grant(player, base, source) (multiplier applies except source purchase/quest/daily), Spend(player, cost, reason), SetMultiplierProvider(fn), Track(player, event, amount, meta). Remote `EconomyState` S→C {bananas, bananasEarned, quests, weekly, calendar={index, canClaim, rewards}}; C→S `ClaimDaily`(), `ClaimQuest`(index, weekly:boolean).
Profile remote S→C {xp, level, bananas, pbs (keyed DataService.MapKey(mapId) = "<mapId>_v<n>"), streakDays}.

## New remotes (names fixed — builders code against these)
Menu (Builder A, server module MenuService.luau):
- `MenuState` S→C {courses = {{mapId, name, pbMs?, medal?, medals = {Bronze,Silver,Gold,Rainbow ms}}}, settings = {fov, music, sfx, reducedMotion, firstPerson}} — sent on join and after every finish (MenuService.Refresh(player)).
- `GoToCourse` C→S (mapId: string) — validated (runnable map, not InRound, rate-limited), cancels a run, teleports to the Start pad (SpeedrunService.Teleport + StartPart), sets InCourse like the portals do.
- `SaveSettings` C→S (settings table) — clamp every field, store in profile.settings.
Shop (Builder B, server module ShopService.luau):
- `ShopState` S→C {passes = {{key, name, desc, owned, robux}}, products = {{key, name, desc, robux, bananas}}, trails = {{id, name, color: Color3, cost, owned, viaPass?}}, equippedTrail, eggs = {{id, name, cost, currency = "Bananas"|"Robux", odds = {{rarity, pct}}}}, petsEnabled, paidRandomRestricted, pets = {...}, equippedPets}
- `ShopBuy` C→S (kind: "pass"|"product"|"trail"|"egg"|"petDirect", id: string)
- `ShopEquip` C→S (kind: "trail"|"pet", id: string, on: boolean?)
Progress (Builder C, server module ProgressService.luau):
- `HintState` S→C {seen = {[hintId]=true}}; `HintSeen` C→S (hintId)
- Badges, analytics, the player-list OrderedDataStore score: server only.

## Settings are applied through Player attributes (decoupling)
Menu.client sets on LocalPlayer: `SetMusicVolume` (0..1), `SetSfxVolume` (0..1), `SetReducedMotion` (bool). Builder C's music and Sfx read those attributes live. Menu.client itself applies FOV / reduced motion to the client's Config.Camera table at runtime (Juice reads Config.Camera every frame, so no Juice edit): reduced motion = MaxFOVBoost 0, MoveKickFOV 0, SpeedLinesMin/Full very high, WallRollDeg 0, LandDipMax 0.

## Style (menus)
Soft world, loud gameplay. Panels cream #FFF4E0 at ~0.05 transparency, text plum #5A4466, accents: cyan #5BE7FF = go/grab/primary button, portal pink #FF7AC8 = teleport/course travel, mint #BFE8C8 = claim/success, lavender #C9B8E8 = secondary. Gold #FFC83D ONLY for banana amounts. Rounded (UICorner 12), UIStroke 2 plum at 0.6, font Enum.Font.FredokaOne (or Font.fromEnum). Buttons >= 44 px tall on touch. Gamepad: every button Selectable, GuiService.SelectedObject set when a panel opens, ButtonB closes. During a timed run the menu bar hides (attribute InCourse/a running timer) — speed is sacred, centre stays clear.

## Hooks already added by the Producer
- `SpeedrunService.Finished` (RBXScriptSignal): (player, mapId, ms, medal: string?, isPB: boolean, newMedal: boolean) after every ranked finish.
- DataService.Profile gained settings / hints / badges / stats (defaults fill old saves).
