# Promo capture recipe (Studio, Play mode, inside a STUDIO_LOCK slot)

Tested 2026-12-11 on place version 151. Nothing is written to the place.

1. Bring Studio to the front: `powershell -NoProfile -ExecutionPolicy Bypass -File promo/capture/front.ps1`.
2. Claim `docs/STUDIO_LOCK.md`, then `start_stop_play(true)`.
3. `execute_luau` (Client) with `po_helpers.luau` sets `_G.PO`. It stays loaded for the rest of the Play session.
4. Press V with `user_keyboard_input` (Client) to toggle 1P / 3P (`player:GetAttribute("FirstPerson")`).
5. Set the character on its start deck → `video_capture(start)` → run the trials (`trials.luau`) → `video_capture(stop)`. Then copy the mp4 out of `%LOCALAPPDATA%\Roblox\tmp-capture-storage\mcp\<id>\` into `promo/footage/`.
6. `flyover.luau` = a camera-only orbit plus a dolly with the HUD hidden. It restores the camera and the HUD afterwards.
7. `start_stop_play(false)`, then set the lock back to FREE.

The trial coordinates are local to K = (6000, 200, 6200) and come from `src/tools/KiteRunProbe.luau`.
Re-check them after Batch 1 / the dressed course lands: the course may move.
