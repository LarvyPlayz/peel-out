---
name: roblox-builtin-sounds
description: "Only 11 rbxasset://sounds files ship with Studio; swoosh.wav, electronicpingshort.wav, uuhhh.mp3, button.wav do NOT exist"
metadata:
  node_type: memory
  type: reference
  originSessionId: 8808b226-011e-4bc5-8761-24cd0bc7065f
  modified: 2026-12-10T04:22:39.544Z
---

Checked the local Studio install (content/sounds) on 2026-12-09: only these ship —
action_falling.ogg (not .mp3), action_footsteps_plastic.mp3, action_get_up.mp3, action_jump.mp3,
action_jump_land.mp3, action_swim.mp3, impact_explosion_03.mp3, impact_water.mp3, oof.ogg, ouch.ogg, volume_slider.ogg.
Particle textures that exist: textures/particles/sparkles_main.dds, SquareParticle.png, explosion01_shockwave_main.dds (+ fire/smoke/forcefield sets).

**How to apply:** for [[peel-out-project]] SFX without uploads, use only these (PEEL OUT's Sfx.luau does). Older code/LLM memory often cites swoosh.wav / electronicpingshort.wav — they fail to load silently.
