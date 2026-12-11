# Builder A: menus (Ship run, 2026-12-11)

## Files (all new)
- `src/ServerScriptService/MenuService.luau`: ModuleScript. `Init(remotes)`, `Refresh(player)`, `CleanSettings(raw)`, `OrderIds(ids, order)`, `_selfTest()`.
- `src/StarterPlayer/StarterPlayerScripts/Menu.client.luau`: LocalScript. ScreenGui `PeelMenu`.
- `docs/ship/config-append-A.luau`: `Config.Menu` (course order + names, rate limits, settings schema, reduced-motion overrides).

## Producer integration (3 edits)
1. Append `docs/ship/config-append-A.luau` to `Config.luau` above `return Config`. Both scripts assert on `Config.Menu` and fail loudly without it.
2. `Main.server.luau`: `local MenuService = require(script.Parent.MenuService)`. After `SpeedrunService.Init(...)` add `MenuService.Init(remotes)`.
3. `Main.server.luau` self-test table: `MenuService = MenuService._selfTest,`. Expected output: `[SelfTest] MenuService passed: settings clamp + course order`.

## Remotes (MenuService creates them in `Remotes`)
- `MenuState` S->C `{courses = {{mapId, name, pbMs?, medal?, medals}}, settings = profile.settings}`. Sent on join (polls `DataService.Get` every 0.25 s, gives up after `Config.Menu.JoinTimeout` = 30 s) and after every `SpeedrunService.Finished`.
- `GoToCourse` C->S `(mapId)`: string check, own token bucket (`GoPerSec` = 1), needs a character, refuses `InRound == true`. Then `SpeedrunService.Cancel(player, "reset")`, sets `InCourse` with the same rule as the portals (`Course_*` or `Config.CourseMaps`, copied because `isCourse` is local in SpeedrunService), and runs `SpeedrunService.Teleport(StartPart)`.
- `SaveSettings` C->S `(table)`: token bucket `SavePerSec` = 2. `CleanSettings` keeps only the keys in `Config.Menu.Settings` and accepts only finite numbers (booleans become 0/1). It clamps to Min..Max, snaps to Step, and merges into `profile.settings`. NaN, strings, tables and unknown keys are dropped.
- Courses are every `workspace.Maps` child for which `SpeedrunService.StartPart` returns a part (Start + Bananas). They are sorted by `Config.Menu.Order`, then alphabetically, so KiteRun appears once Fable adds its Start and Bananas.
- A course's name is `Config.Menu.Names[id]`, else the map's `DisplayName` attribute, else the id.
  - **Name conflict:** the Producer asked for "Flow Lab" and "Banana Hunt". The in-world boards use the DisplayName attributes instead: `FlowLab.luau` says "Starlight Courtyard" and the Hub says "Suncrest Plaza". To make the menu match the boards, delete those rows from `Names`.

## Settings: how each one is applied (client, live)
| Setting | Saved key | Applied by |
|---|---|---|
| FOV 70..110 | `fov` | `Config.Camera.BaseFOV` (Juice reads it every frame). Default is the shipped BaseFOV. |
| Music 0..1 | `music` | Attribute `SetMusicVolume` (Builder C reads it) |
| SFX 0..1 | `sfx` | Attribute `SetSfxVolume` (Builder C reads it) |
| Reduced motion | `reducedMotion` 0/1 | Overrides `Config.Menu.ReducedMotion` on `Config.Camera` (MaxFOVBoost 0, MoveKickFOV 0, speed lines off, WallRollDeg 0, LandDipMax 0). The originals are saved at load and restored when it is turned off. Also sets attribute `SetReducedMotion`. |
| Camera 1P/3P | `firstPerson` 0/1 | If the setting differs from `Juice.isFirstPerson()`, calls `Juice.toggleCameraMode()`, the same function V / CAM uses, so Juice is not edited. Pressing V / CAM also updates the saved preference (it listens to the `FirstPerson` attribute). |
| Show my best ghost (Producer steer) | `ghost` 0/1, default ON | Attribute `SetGhost` (bool). The Producer makes Ghost.luau respect it. |

- Saved settings from the first `MenuState` are applied once, on join. Later MenuStates (sent after finishes) never undo a local change.
- Saving is debounced: `SaveSettings` fires `Config.Menu.SaveDebounce` = 1 s after the last change, and only after MenuState has loaded.
- All settings are applied once at startup with defaults, so the `Set*` attributes always exist.

## UI layout
- **Bar:** top-left at offset (12, 108), just under the HUD's HUB button (y 64..100). Four buttons: PLAY (cyan), QUESTS, SHOP, SETTINGS.
  - Size is from scale (0.4 x 0.13 of the screen) with a UISizeConstraint of 242x44 to 418x56. On a Galaxy A06 (705x338 viewport) that is about 282x44, so each button is about 66x44.
  - Movement's SLIDE / GRAB / RESET / CAM buttons are all on the right edge, so there is no overlap. The kill feed is top-right, the control hint bottom-left, the XP bar bottom-centre.
  - `ScreenInsets = DeviceSafeInsets` keeps it out of a landscape notch. QUESTS has a red badge dot when the daily or any quest can be claimed.
- **Panel:** one at a time, centred at (0.5, 0.55), 0.9 x 0.8 of the screen, at most 720x520. It has a 44 px X close button and a scrolling body, and opens with a 0.15 s UIScale tween.
  - On small phones the open panel covers the bar and RESET/CAM. This is intentional, because nothing is live while a panel is open.
- **During a timed run:** `SpeedrunEvent` "started" hides the bar and closes any panel; "finished" or "cancelled" shows the bar again.
- **PLAY:** each card shows the course name, PB (or "No time yet") with the medal earned, "Next: <medal> in <time>" (the next target up), and a small restart line that follows PreferredInput ("Restart: R" / "D-pad up" / "RESET button"). The pink GO button fires `GoToCourse` and closes the panel; it shows "IN TAG" (disabled) during a tag round.
- **QUESTS:** streak (from `Profile.streakDays`), a 7-day strip (claimed days mint, today outlined cyan, banana amounts in gold, "bonus" on item days), and CLAIM DAY n (mint) -> `ClaimDaily()`. Below that, 3 daily quests and 1 weekly quest with progress bars and CLAIM -> `ClaimQuest(i, weekly)`.
- **SHOP:** matched to the real `ShopService` push (read 2026-12-11).
  - Passes: OWNED, or "R$ n" -> `ShopBuy("pass", key)`.
  - Bundles: banana amount in gold, -> `ShopBuy("product", key)`.
  - Trails: colour swatch, cost, BUY / EQUIP / UNEQUIP / VIA PASS.
  - Only when `petsEnabled`:
    - SKY EGGS: the full odds table is always above BUY EGG. Restricted players get no eggs from the server, and the client also refuses to draw any.
    - PICK A PET (`petDirect`, fixed pet for a fixed banana price): shown to everyone, with a "mystery eggs aren't available" note for restricted players. -> `ShopBuy("petDirect", id)`.
    - YOUR PETS shows "n/petLimit equipped, bonus up to +petBonusCap%". Each pet row shows rarity and "+x% bananas", with EQUIP / UNEQUIP -> `ShopEquip("pet", uid, on)` (the **uid**), or SLOTS FULL.
  - If ShopState never arrives, the panel shows "Shop opens soon".
- **SETTINGS:** each slider has a [-] / [+] button pair (gamepad, fine steps) and a draggable track (mouse and touch). Toggles are ON (mint) / OFF (lavender).

## Input
- Keyboard: **M** toggles the last panel. Tab and Escape are not used.
- Gamepad: **Select (ButtonSelect)** toggles, via InputContext `PeelMenu` / InputAction `ToggleMenu`. When a panel opens, `GuiService.SelectedObject` goes to its first button, and the selected slot is kept when the panel re-renders. **ButtonB** closes.
- While a panel is open, a second InputContext `PeelMenuOpen` (Priority 10000, Sink = true) sinks ButtonA / B / X / DPadUp. This stops menu navigation from jumping, sliding, grappling or resetting through Movement's actions. According to the InputContext docs, Sink only affects InputAction bindings, so GUI selection still works. **Please verify this on a real controller.**
- `GuiService.AutoSelectGuiEnabled = false`. Otherwise Select would also toggle Roblox's own UI-navigation mode on the same press.
- Touch: every button is at least 44 px tall.

## What I could not do / open issues
- **No Studio run.** It is type-checked with luau-lsp: zero errors in my files, only the known "Unknown require" for Juice (cast to `any`). The pre-existing DataService errors are not mine. `MenuService._selfTest` passes under lune with stubbed services. Menu.client has never been run.
- **Untested:** the IAS + GuiService behaviour (Sink vs selection, Select) and the thumbstick. While a GUI object is selected, Roblox normally uses the stick for navigation.
- **Overlaps on small phones:**
  - The bar's lower edge (y up to about 152 on a 338 px tall screen) reaches into the top of the default dynamic-thumbstick zone (bottom two-thirds of the left side). A thumb that starts on the bar presses the button instead of steering.
  - The HUD's tag-only `Power` label (x 2.5-27.5%, y 42.5-47.5%) can touch the bar's bottom edge on very short screens. Tag is off for now.
- `DataService.Profile.settings` comment says "camera (0/1)". The contract and this build use `firstPerson`. Any old `camera` key is ignored.

## Studio test steps (Producer)
1. Apply the 3 integration edits, then Play (solo).
   - Output: `[SelfTest] MenuService passed: settings clamp + course order` and no errors from `Menu`.
2. **Bar:** the PLAY / QUESTS / SHOP / SETTINGS bar is top-left under where the HUB button appears.
3. **PLAY:**
   - Press **M** or click PLAY. Cards should appear for Practice Park, Course_1 (Windmill Terraces name), Course_2, Flow Lab and Banana Hunt (Hub). Each shows PB / medal, "Next: ...", and "Restart: R".
   - Click **GO** on Practice Park. You should teleport to its Start pad, the HUB button should appear (InCourse = Course_0), and the panel should close.
   - Click GO twice within 1 s: the second click does nothing.
   - Banana Hunt GO teleports without the HUB button (InCourse nil, same as the portal).
4. **During a run:** step off the Start pad. The timer starts and the bar disappears. Press R: the run is cancelled and the bar comes back. Finish a run: the bar comes back, and opening PLAY shows the new PB and medal.
5. **QUESTS:**
   - The red dot shows if today's reward is unclaimed. QUESTS shows the streak, a 7-day strip with today outlined, and CLAIM DAY n.
   - Click it: bananas are added (HUD wallet), the tile turns mint, the button becomes "Come back tomorrow", and the dot clears unless a quest is claimable.
6. **SHOP:** without ShopService it shows "Shop opens soon". With ShopService, check that the odds table is above every BUY EGG.
7. **SETTINGS:**
   - Drag FOV to 70: the view narrows immediately. Turn Reduced motion ON: no speed lines or FOV bump when sprinting. Turn it OFF: they return.
   - Set Camera to 3RD PERSON. Then press V: the toggle in the panel flips.
   - Move Music and SFX. In the Explorer, Players.<you> attributes `SetMusicVolume`, `SetSfxVolume`, `SetReducedMotion` and `SetGhost` should change.
   - Stop and Play again. This needs DataStore API access; Studio without it uses a non-saving profile. Settings come back.
8. **Gamepad (controller emulator):** Select opens the last panel with a button highlighted, the D-pad moves the highlight, A activates, and B closes. The character must not slide, jump or reset while the panel is open.
9. **Device Simulator, Galaxy A06 landscape (Play):** the bar is at least 44 px tall, does not overlap SLIDE / GRAB / RESET / CAM, and every panel button is reachable.
