# PEEL OUT — Art Bible

Art direction, lighting, materials, props, VFX, UI, skins, and pets for **Peel Out**. Every hex code, number, and prompt here is ready to paste directly into Luau or Roblox Studio generators.

---

## 1. Core Rule & Fixed Global Accent Colors

### The Golden Rule: **Soft World, Loud Gameplay**
The first prototype felt *"too vibrant, hard to see, not magical."* We fix all three with one strict budget:
- **~70% Soft World (Base Surfaces):** Keep terrain, platforms, rock, wood, foliage, and architecture in **low-to-medium saturation pastels** (HSV saturation `12–35%` in daylight, `20–42%` in dark themes). Soft lighting + atmospheric haze create the "magical" storybook depth.
- **~20% Mid-Value Set Dressing:** Props, flowers, lanterns, and distant silhouettes frame parkour routes without competing with ledges.
- **~10% Loud Gameplay (Interactive Only):** Full saturation (`70–100%`), `Enum.Material.Neon` or subtle `PointLight`/`Highlight`, and bloom threshold tuned (`1.0–1.15`) so **only** gameplay objects glow.
- **Hard Parkour Readability:** Every jumpable top surface has a crisp lightness step (`+12%` to `+20%` brighter value) compared to side walls and background haze. Never place bright emissive props directly behind a narrow ledge.

### Fixed Global Accent Colors (Do Not Change)
Kids learn these five signals once and read every map instantly across all three themes:

| Gameplay Role | Hex | RGB | Material / FX Treatment |
|---|---|---|---|
| **Collect (Golden Banana)** | `#FFC83D` | `255, 200, 61` | SmoothPlastic + inner Neon core `#FFE484`, warm `PointLight` (Range 10, Brightness 1.2) |
| **Grab (Grapple Anchor)** | `#5BE7FF` | `91, 231, 255` | Neon ring + pulsing `BillboardGui` reticle when in range |
| **Portal / Teleport** | `#FF7AC8` | `255, 122, 200` | Neon rim + swirling translucent core (`Transparency = 0.35`) |
| **Wall-Jumpable Surface** | `#FFB870` | `255, 184, 112` | Warm diagonal chevron/stripe trim (`#FFE2B8` secondary) on clean matte wall |
| **IT / Danger / Hazard** | `#FF4D2E` | `255, 77, 46` | Neon accents + `Highlight` (`FillTransparency = 0.72`, `OutlineColor = #FF6A4D`) on IT Zippit |

---

## 2. Theme Lighting Presets (Paste-Ready Luau)

Apply `Lighting` properties to `game:GetService("Lighting")`, child post-effects (`Atmosphere`, `BloomEffect`, `ColorCorrectionEffect`, `SunRaysEffect`) under `Lighting`, and `Clouds` under `workspace.Terrain`.

### 2.1 Dreamy Sky Islands (Hub, Course 1 — Golden-Hour Day)
```lua
local DreamySkyIslands = {
	Lighting = {
		ClockTime = 16.2,
		Brightness = 2.4,
		Ambient = Color3.fromRGB(145, 138, 168),
		OutdoorAmbient = Color3.fromRGB(178, 165, 185),
		ColorShift_Top = Color3.fromRGB(255, 232, 200),
		ColorShift_Bottom = Color3.fromRGB(190, 180, 220),
		EnvironmentDiffuseScale = 0.65,
		EnvironmentSpecularScale = 0.35,
		ShadowSoftness = 0.45,
		Technology = Enum.Technology.Future,
	},
	Atmosphere = {
		Density = 0.26,
		Offset = 0.35,
		Color = Color3.fromRGB(235, 224, 248),
		Decay = Color3.fromRGB(255, 214, 184),
		Glare = 0.22,
		Haze = 1.6,
	},
	BloomEffect = {
		Enabled = true,
		Intensity = 0.35,
		Size = 28,
		Threshold = 1.15,
	},
	ColorCorrectionEffect = {
		Enabled = true,
		Brightness = 0.03,
		Contrast = 0.04,
		Saturation = 0.08,
		TintColor = Color3.fromRGB(255, 248, 240),
	},
	SunRaysEffect = {
		Enabled = true,
		Intensity = 0.08,
		Spread = 0.65,
	},
	Clouds = {
		Enabled = true,
		Cover = 0.58,
		Density = 0.42,
		Color = Color3.fromRGB(252, 244, 240),
	},
}
```

### 2.2 Enchanted Twilight Forest (Course 2 — Dusk, Lanterns, Fireflies)
```lua
local EnchantedTwilightForest = {
	Lighting = {
		ClockTime = 18.6,
		Brightness = 1.45,
		Ambient = Color3.fromRGB(72, 92, 114),
		OutdoorAmbient = Color3.fromRGB(92, 108, 132),
		ColorShift_Top = Color3.fromRGB(168, 152, 214),
		ColorShift_Bottom = Color3.fromRGB(78, 115, 128),
		EnvironmentDiffuseScale = 0.55,
		EnvironmentSpecularScale = 0.45,
		ShadowSoftness = 0.55,
		Technology = Enum.Technology.Future,
	},
	Atmosphere = {
		Density = 0.34,
		Offset = 0.15,
		Color = Color3.fromRGB(110, 138, 168),
		Decay = Color3.fromRGB(164, 112, 152),
		Glare = 0.12,
		Haze = 2.4,
	},
	BloomEffect = {
		Enabled = true,
		Intensity = 0.50,
		Size = 32,
		Threshold = 1.05,
	},
	ColorCorrectionEffect = {
		Enabled = true,
		Brightness = 0.02,
		Contrast = 0.06,
		Saturation = 0.06,
		TintColor = Color3.fromRGB(238, 242, 255),
	},
	SunRaysEffect = {
		Enabled = true,
		Intensity = 0.05,
		Spread = 0.50,
	},
	Clouds = {
		Enabled = true,
		Cover = 0.48,
		Density = 0.55,
		Color = Color3.fromRGB(172, 158, 196),
	},
}
```

### 2.3 Cosmic Candy Galaxy (Course 3 — Starry Night Nebula)
```lua
local CosmicCandyGalaxy = {
	Lighting = {
		ClockTime = 22.5,
		Brightness = 1.25,
		Ambient = Color3.fromRGB(84, 74, 126),
		OutdoorAmbient = Color3.fromRGB(108, 92, 150),
		ColorShift_Top = Color3.fromRGB(198, 158, 232),
		ColorShift_Bottom = Color3.fromRGB(88, 76, 138),
		EnvironmentDiffuseScale = 0.50,
		EnvironmentSpecularScale = 0.55,
		ShadowSoftness = 0.40,
		Technology = Enum.Technology.Future,
	},
	Atmosphere = {
		Density = 0.22,
		Offset = 0.0,
		Color = Color3.fromRGB(132, 102, 178),
		Decay = Color3.fromRGB(78, 56, 122),
		Glare = 0.0,
		Haze = 1.8,
	},
	BloomEffect = {
		Enabled = true,
		Intensity = 0.55,
		Size = 34,
		Threshold = 1.0,
	},
	ColorCorrectionEffect = {
		Enabled = true,
		Brightness = 0.03,
		Contrast = 0.08,
		Saturation = 0.10,
		TintColor = Color3.fromRGB(244, 236, 255),
	},
	SunRaysEffect = {
		Enabled = false,
		Intensity = 0.0,
		Spread = 0.0,
	},
	Clouds = {
		Enabled = true,
		Cover = 0.35,
		Density = 0.30,
		Color = Color3.fromRGB(206, 168, 230),
	},
}
```

---

## 3. Materials Per Theme (`MaterialVariant`)

All base world surfaces stay low saturation so Golden Bananas and grapple points pop effortlessly.

### Dreamy Sky Islands
| Variant Name | `BaseMaterial` | `MaterialPattern` | AI `materialDescription` | Paired Part Color |
|---|---|---|---|---|
| `Sky_MintGrass` | `Grass` | `Organic` | Soft hand-painted pastel meadow grass with tiny rounded tufts, low contrast, storybook matte finish | `#BFE8C8` (`191,232,200`) |
| `Sky_LavenderRock` | `Rock` | `Organic` | Smooth stylized rounded cliff stone with gentle layered strata, matte chalky pastel finish | `#C9B8E8` (`201,184,232`) |
| `Sky_CreamStone` | `Cobblestone` | `Regular` | Rounded sunlit limestone flagstones with soft warm mortar lines, clean low-noise toy-like paving | `#FFF4E0` (`255,244,224`) |
| `Sky_PeachWood` | `WoodPlanks` | `Regular` | Warm painted wooden bridge planks with subtle rounded grain and soft pastel wash, matte | `#FFD6B8` (`255,214,184`) |
| `Sky_CloudFluff` | `Snow` | `Organic` | Soft pillowy matte cloud surface with gentle billowy dimples, bright airy porcelain look | `#F7F9FF` (`247,249,255`) |

### Enchanted Twilight Forest
| Variant Name | `BaseMaterial` | `MaterialPattern` | AI `materialDescription` | Paired Part Color |
|---|---|---|---|---|
| `Twil_VelvetMoss` | `LeafyGrass` | `Organic` | Plush velvety forest moss with subtle tiny clover shapes, muted matte twilight shading | `#5E8C6A` (`94,140,106`) |
| `Twil_DeepSlate` | `Slate` | `Organic` | Smooth weathered river slate with soft rounded edges and faint misty crevices, low specular | `#2C4A5A` (`44,74,90`) |
| `Twil_PlumBark` | `Wood` | `Organic` | Whimsical swirled tree bark with soft rounded ridges, muted storybook plum-brown matte finish | `#5A4466` (`90,68,102`) |
| `Twil_MushroomCap` | `SmoothPlastic` | `Organic` | Soft velvety toadstool surface with faint creamy speckled spots, gentle satin sheen | `#E89AB0` (`232,154,176`) |
| `Twil_MoonCobble` | `Cobblestone` | `Regular` | Worn stepping stones nestled in soft soil, low-contrast muted cool gray-teal matte texture | `#6A8294` (`106,130,148`) |

### Cosmic Candy Galaxy
| Variant Name | `BaseMaterial` | `MaterialPattern` | AI `materialDescription` | Paired Part Color |
|---|---|---|---|---|
| `Cosm_IndigoStone` | `Rock` | `Organic` | Smooth sculpted asteroid stone with faint rounded craters, matte velvety deep indigo finish | `#2A2350` (`42,35,80`) |
| `Cosm_NebulaMarble` | `Marble` | `Organic` | Dreamy swirled pastel cosmic stone with soft cloudy veins, subtle satin finish, low noise | `#C98BDB` (`201,139,219`) |
| `Cosm_SugarGlaze` | `SmoothPlastic` | `Regular` | Soft frosted pastel candy coating with tiny matte sugar sparkles, clean rounded specular | `#E4D8F8` (`228,216,248`) |
| `Cosm_StarTile` | `Limestone` | `Regular` | Clean geometric celestial temple tiles with soft beveled seams and faint stardust speckles | `#4A4278` (`74,66,120`) |
| `Cosm_StardustSand` | `Sand` | `Organic` | Fine velvety moon dust with gentle wind ripples and subtle muted lavender tint | `#9A8EC4` (`154,142,196`) |

---

## 4. Set-Dressing Props Per Theme (`generate_mesh` Prompts)

**Consistent Style Suffix (appended to every prompt):**
`stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text`

### Dreamy Sky Islands (9 Props)
| Prop | Size (Studs W×H×D) | `generate_mesh` Prompt |
|---|---|---|
| **Puffy Cloud Tree** | `14×20×14` | Fluted pale peach trunk with three stacked puffy mint-and-cream cloud foliage puffs, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Cloud Bush Cluster** | `8×5×8` | Trio of plump pillowy white-and-mint bush mounds with tiny pastel peach buds, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Sky Waterfall Mesh** | `10×26×4` | Curved ribbon of pale aqua-white cascading water ending in a fluffy cloud-foam curl at the bottom, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Blank Wooden Signpost** | `5×9×2` | Chunky tilted cream-wood post with two smooth blank arrow boards and a small leaf sprout on top, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Floating Sun Arch** | `18×16×4` | Chunky cream stone archway decorated with rounded lavender inlays and small cloud curls at the base, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Pastel Windmill Tower** | `12×22×12` | Chubby cream stucco mini-tower with a rounded peach dome roof and four broad soft-fabric sail blades, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Sky Lantern Post** | `4×11×4` | Curved pale-peach wooden hook post holding a rounded frosted-cream hanging lantern, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Pastel Crystal Cluster** | `7×8×7` | Five chunky beveled translucent lavender and pale-peach crystal spires emerging from a smooth rock base, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Bunting Pennant Pole** | `2×12×2` | Slender rounded cream pole topped with a wooden ball finial and soft triangular mint-and-peach flags, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |

### Enchanted Twilight Forest (9 Props)
| Prop | Size (Studs W×H×D) | `generate_mesh` Prompt |
|---|---|---|
| **Giant Glowing Mushroom** | `12×15×12` | Thick curved cream stem with a wide dome dusty-rose cap and soft glowing cream underside gills, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Twisted Twilight Tree** | `16×24×16` | Gently curving plum-bark tree trunk with layered rounded teal-moss canopy puffs and hanging vine loops, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Floating Paper Lantern** | `4×5×4` | Plump ribbed warm-cream magical lantern with tiny plum wood caps and a short silk tassel below, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Bioluminescent Fern** | `7×6×7` | Radial cluster of soft curved moss-green fern fronds with tiny pale-mint glowing dewdrop tips, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Hollow Mossy Log** | `16×6×6` | Chunky fallen plum-bark log draped in a blanket of thick velvet moss and two tiny rose mushrooms, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Blank Forest Signpost** | `5×9×2` | Gnarled plum-wood post with a curved blank wooden arrow plaque and a tiny perched mushroom, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Moonstone Cairn** | `6×9×6` | Four stacked smooth rounded teal-slate river stones balanced neatly with a glowing pale-lavender pebble on top, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Lantern Archway** | `16×15×4` | Two leaning plum-wood branches arched together overhead with three small suspended warm-cream lanterns, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Mist Waterfall Mesh** | `10×24×4` | Soft cascading twilight-teal water curtain curling into billowy lavender mist clouds at the base, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |

### Cosmic Candy Galaxy (9 Props)
| Prop | Size (Studs W×H×D) | `generate_mesh` Prompt |
|---|---|---|
| **Swirl Lollipop Tree** | `10×18×10` | Slender frosted-white candy stem topped with a plump pastel-lavender and cream swirled lollipop canopy, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Floating Ringed Planet** | `12×12×12` | Chubby matte-indigo mini planet with a smooth tilted pastel-pink and cream ring circling its waist, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Star Crystal Cluster** | `8×10×8` | Cluster of smooth faceted nebula-pink and star-white crystals sprouting from a rounded indigo asteroid rock, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Crescent Moon Arch** | `18×16×4` | Wide chubby pastel-cream crescent moon resting upright as a magical gateway with tiny star studs, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Cotton Candy Bush** | `8×6×8` | Fluffy cloud-like mound of swirled pastel-lavender and soft-pink cotton candy foliage, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Stardust Waterfall Mesh** | `10×26×4` | Flowing ribbon of shimmering pastel-lilac liquid stardust dissolving into puffy star-white cloud curls below, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Floating Star Lantern** | `4×4×4` | Plump five-pointed rounded star lantern in frosted cream with a soft indigo frame ring, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Blank Cosmic Signpost** | `5×9×2` | Sleek rounded indigo pillar topped with a tiny crescent finial and a blank pastel-lilac arrow plaque, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| **Floating Teacup Asteroid** | `10×7×10` | Small rounded indigo floating island chunk with pastel-pink frosting rim and tiny star pebbles, stylized, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |

---

## 5. Ambient Particle Recipes (`ParticleEmitter`)

Keep ambient emitters subtle (`Rate` low, soft fade-in/out, small size) and place them in large invisible `CanCollide = false` volume parts (`60×30×60`) around islands — never dense enough to obscure a jump.

### Dreamy Sky Islands
- **Sunlit Sky Dust** (soft circle glow sprite)
  - `Color`: `ColorSequence.new(Color3.fromRGB(255, 248, 224))`
  - `Transparency`: `NumberSequence.new({NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(0.25,0.55), NumberSequenceKeypoint.new(0.75,0.55), NumberSequenceKeypoint.new(1,1)})`
  - `Size`: `NumberSequence.new(0.18, 0.32)` | `Lifetime`: `NumberRange.new(5, 9)` | `Rate`: `8`
  - `Speed`: `NumberRange.new(0.8, 1.8)` | `SpreadAngle`: `Vector2.new(180, 180)` | `Drag`: `0.5` | `LightEmission`: `0.6` | `LightInfluence`: `0.2`
- **Drifting Blossom Petals** (soft oval petal sprite, spawn near Puffy Cloud Trees)
  - `Color`: `ColorSequence.new(Color3.fromRGB(255, 224, 210), Color3.fromRGB(255, 244, 232))`
  - `Transparency`: `NumberSequence.new({NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(0.15,0.2), NumberSequenceKeypoint.new(0.85,0.2), NumberSequenceKeypoint.new(1,1)})`
  - `Size`: `NumberSequence.new(0.35)` | `Lifetime`: `NumberRange.new(6, 10)` | `Rate`: `3`
  - `Speed`: `NumberRange.new(1.5, 3.0)` | `SpreadAngle`: `Vector2.new(45, 45)` | `Acceleration`: `Vector3.new(1.2, -1.0, 0.4)` | `RotSpeed`: `NumberRange.new(-40, 40)` | `LightEmission`: `0.1` | `LightInfluence`: `0.8`

### Enchanted Twilight Forest
- **Twilight Fireflies** (soft radial dot sprite)
  - `Color`: `ColorSequence.new(Color3.fromRGB(220, 255, 175), Color3.fromRGB(255, 234, 150))`
  - `Transparency`: `NumberSequence.new({NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(0.2,0.25), NumberSequenceKeypoint.new(0.5,0.6), NumberSequenceKeypoint.new(0.8,0.25), NumberSequenceKeypoint.new(1,1)})`
  - `Size`: `NumberSequence.new({NumberSequenceKeypoint.new(0,0.12), NumberSequenceKeypoint.new(0.5,0.28), NumberSequenceKeypoint.new(1,0.10)})`
  - `Lifetime`: `NumberRange.new(4, 7)` | `Rate`: `10` | `Speed`: `NumberRange.new(0.6, 1.6)` | `SpreadAngle`: `Vector2.new(180, 180)` | `Drag`: `0.8` | `LightEmission`: `1.0` | `LightInfluence`: `0`
- **Mushroom Spores** (tiny misty dot sprite, around Giant Mushrooms)
  - `Color`: `ColorSequence.new(Color3.fromRGB(240, 195, 218))`
  - `Transparency`: `NumberSequence.new({NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(0.3,0.65), NumberSequenceKeypoint.new(1,1)})`
  - `Size`: `NumberSequence.new(0.15, 0.40)` | `Lifetime`: `NumberRange.new(5, 8)` | `Rate`: `5`
  - `Speed`: `NumberRange.new(0.5, 1.2)` | `Acceleration`: `Vector3.new(0, 0.6, 0)` | `LightEmission`: `0.7` | `LightInfluence`: `0.1`

### Cosmic Candy Galaxy
- **Star Twinkles** (4-point soft sparkle sprite)
  - `Color`: `ColorSequence.new(Color3.fromRGB(255, 250, 255), Color3.fromRGB(215, 195, 255))`
  - `Transparency`: `NumberSequence.new({NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(0.5,0.15), NumberSequenceKeypoint.new(1,1)})`
  - `Size`: `NumberSequence.new({NumberSequenceKeypoint.new(0,0.05), NumberSequenceKeypoint.new(0.5,0.42), NumberSequenceKeypoint.new(1,0.05)})`
  - `Lifetime`: `NumberRange.new(2.2, 4.0)` | `Rate`: `12` | `Speed`: `NumberRange.new(0.1, 0.4)` | `SpreadAngle`: `Vector2.new(180, 180)` | `RotSpeed`: `NumberRange.new(-20, 20)` | `LightEmission`: `1.0` | `LightInfluence`: `0`
- **Nebula Sugar Mist** (large ultra-soft cloud puff sprite, far edges of islands)
  - `Color`: `ColorSequence.new(Color3.fromRGB(201, 139, 219), Color3.fromRGB(145, 125, 215))`
  - `Transparency`: `NumberSequence.new({NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(0.5,0.88), NumberSequenceKeypoint.new(1,1)})`
  - `Size`: `NumberSequence.new(3.5, 6.0)` | `Lifetime`: `NumberRange.new(8, 12)` | `Rate`: `2`
  - `Speed`: `NumberRange.new(0.4, 0.9)` | `SpreadAngle`: `Vector2.new(180, 30)` | `LightEmission`: `0.4` | `LightInfluence`: `0`

---

## 6. UI Style Guide ("Candy Glass" `StyleSheet`)

Soft frosted pastel panels with thick glossy white rims and chunky readable type — playful for Gen Alpha, crisp enough to glance at mid-jump.

### Typography
- **Display / Headers / Counters / Medals:** `Enum.Font.FredokaOne` (`Font.fromEnum(Enum.Font.FredokaOne)`). Add subtle dark plum `UIStroke` (`#2B1E42`, `Thickness = 2`, `Transparency = 0.25`) on text over bright backgrounds.
- **Body / Quests / Buttons / Tooltips:** `Enum.Font.Nunito` (`Bold` for buttons/labels, `SemiBold` for descriptions).

### Surface & Border Tokens
| Token | Value | Notes |
|---|---|---|
| **Panel Fill (Light Glass)** | `#FAF6FF` @ `BackgroundTransparency = 0.14` | Primary modals (Shop, Hatch, Index, Pass) |
| **Panel Fill (Dark Glass HUD)** | `#241D3B` @ `BackgroundTransparency = 0.24` | HUD pills so white/gold text reads on bright sky OR dark forest |
| **Panel Stroke** | `#FFFFFF` (`Thickness = 2.5`, `Transparency = 0.30`) | Gives the signature "candy glass" rim |
| **Inner Card Fill** | `#EFE8FA` @ `Transparency = 0.08` | Item tiles inside modals |
| **Corner Radius (`UICorner`)** | Modal `20px` · Card `14px` · Button `14px` · HUD Pill `999px` (full capsule) | Never sharp corners |
| **Primary Text (on Dark HUD)** | `#FFFFFF` | Secondary: `#D8CEF0` |
| **Primary Text (on Light Modal)** | `#2B1E42` | Secondary: `#6B5B8A` |

### Button States
| Button Role | Idle | Hover | Press (scale `0.95`) | Bottom Rim Stroke |
|---|---|---|---|---|
| **Primary Action (Play / Equip)** | `#5BE7FF` (text `#1A2B3C`) | `#7CEEFF` | `#3CC8E0` | `#2AA8C4` (`2.5px`) |
| **Gold / Buy / Hatch** | `#FFC83D` (text `#3D2400`) | `#FFD666` | `#E6AD20` | `#C78A0A` (`2.5px`) |
| **Secondary / Neutral** | `#EFE8FA` (text `#2B1E42`) | `#F8F4FF` | `#DDD2F0` | `#C4B5DE` (`2px`) |
| **Danger / Restart / Cancel** | `#FF5E47` (text `#FFFFFF`) | `#FF7A66` | `#E0432D` | `#B82E1C` (`2.5px`) |

### Text Sizes (Target `UIScale` on 1080p reference; min phone floor)
- **Modal Title:** `32px` (phone min `22px`)
- **HUD Timer / Banana Counter:** `26px` (phone min `18px`)
- **Button Label:** `20px` (phone min `15px`)
- **Quest / Body Copy:** `16px` (phone min `13px`)
- **Micro Badge / Rarity Tag:** `13px` (phone min `11px`)

### HUD Layout Rules (Phone vs PC)
Always respect `ScreenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets`. Keep the **center 60% of the screen completely clear** during gameplay.

| Slot | PC (Desktop) | Phone (Touch) |
|---|---|---|
| **Top-Left** | Banana Counter pill + Level / Next-Reward progress bar (`240px` wide) | Compact Banana Counter + Level pill (stacks under Roblox topbar, `165px` wide) |
| **Top-Center** | Active Mode Banner: Tag timer + role badge (`RUNNER` / `IT`), OR Course/Hunt live speedrun timer + current medal target | Same, slightly shorter pill (`38px` tall) |
| **Top-Right** | Collapsible Quest Tracker (1 active quest line; click to expand) | Tiny Quest icon badge (taps open drawer; auto-collapses during runs) |
| **Left Edge (Hub/Intermission only)** | Vertical icon rail: Shop, Pets, Skins, Pass, Calendar, Index (hides automatically during active Tag/Ranked runs) | 2-column compact icon button that opens a single Hub Menu drawer |
| **Bottom-Center** | PC hint strip during runs: `[Shift] Sprint · [C] Slide · [Hold Space] Glide · [E] Grapple · [R] Restart` (fades after 3 runs) | Hidden (replaced by touch buttons) |
| **Bottom-Right** | `[R]` Quick Restart pill (Ranked/Hunt only) | Ergonomic thumb arc around Roblox Jump button: **Grapple** (`68×68`, Cyan), **Slide** (`58×58`), **Sprint** toggle (`52×52`), and top-right **Restart** (`44×44`) in Ranked/Hunt |

---

## 7. Zippit Skins (12 Original Designs)

Every skin preserves Zippit's chibi sugar-glider silhouette, huge sparkly eyes, glider flaps, and belly heart mark (banana-gold `#FFC83D` unless noted).

| # | Skin Name | Rarity | Fur Base Hex | Pattern & Accent Description | Unlock Source |
|---|---|---|---|---|---|
| 1 | **Caramel Classic** | Common | `#D99B66` | Default starter fur; cream belly `#FFF4E0`, soft cocoa ear tips and tail tip `#8C5835` | Default (Free) |
| 2 | **Mint Cloud** | Common | `#AEE6C4` | Soft mint fur with white cloud-shaped spots on cheeks and fluffy cream-white tail | Shop (`350 🍌`) |
| 3 | **Peach Sorbet** | Common | `#FFC4A8` | Warm pastel peach fur, apricot glider flaps `#FFA47A`, coral-pink inner ears | Shop (`400 🍌`) |
| 4 | **Berry Swirl** | Rare | `#D896E8` | Lavender-berry fur with pale cream swirl stripes along the tail and deep plum paw pads | Shop (`900 🍌`) |
| 5 | **Sunset Glider** | Rare | `#FF9E7D` | Smooth vertical gradient from peach crown to soft rose-lavender tail; golden glider trim | Sky Pass (Free Tier) |
| 6 | **Mossy Sprite** | Rare | `#6E9E7A` | Twilight forest moss fur with tiny glowing pale-mint leaf speckles on ears and tail | Calendar (Day 5) |
| 7 | **Starlight Soda** | Epic | `#5B62B8` | Deep periwinkle-indigo fur dusted with tiny glowing pastel stars on glider flaps | Shop (`2,200 🍌`) |
| 8 | **Bubblegum Pop** | Epic | `#FF9AD2` | Candy pink fur with cyan polka-dot glider wings `#5BE7FF` and glossy white tail tip | Sky Pass (Premium) |
| 9 | **Moonbeam Moth** | Epic | `#E8ECF7` | Silvery pearl-white fur, soft teal-lavender eye-spot markings on glider flaps, plum paws | Egg Bonus (Index 5 Pets) |
| 10 | **Golden Zippit** | Legendary | `#FFD24C` | Warm sunlit butter-gold plush fur with shimmering cream belly and subtle sparkle trail | **VIP Game Pass** |
| 11 | **Nebula Dreamer** | Legendary | `#3E3075` | Deep cosmic indigo fur with swirling nebula-pink `#C98BDB` and cyan `#5BE7FF` galaxy wing membranes | Sky Pass (Premium Max) |
| 12 | **Prismatic Banana** | Mythic | `#FFF2B2` | Iridescent pastel rainbow sheen shifting softly across pearly cream fur, glowing gold heart mark | Shop / Master Index (All Courses Gold+) |

---

## 8. Peel Pals Pets (15 Original Designs)

Floating chibi companions that bob beside the player's shoulder. **Consistent pet mesh suffix:** `chibi cute floating pet companion, big glossy eyes, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text`.

| # | Pet Name | Rarity | Egg | Look Description & `generate_mesh` Prompt |
|---|---|---|---|---|
| 1 | **Pufflet** | Common | Sky Egg | Plump round white cloud creature with rosy peach cheeks and tiny stubby wings, chibi cute floating pet companion, big glossy eyes, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| 2 | **Nana Sprout** | Common | Sky Egg | Chubby mini pale-yellow banana bud wearing a tiny green leaf beret on top, chibi cute floating pet companion, big glossy eyes, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| 3 | **Peachy Bee** | Common | Sky Egg | Round fuzzy pastel-peach bumblebee with cream stripes and tiny translucent teardrop wings, chibi cute floating pet companion, big glossy eyes, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| 4 | **Dewdrop Chick** | Common | Sky Egg | Tiny sky-blue round songbird chick with a fluffy white tuft and warm cream beak, chibi cute floating pet companion, big glossy eyes, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| 5 | **Mochi Cat** | Rare | Sky Egg | Squishy pastel-lavender round cat shaped like a dumpling with tiny mint paws and a curled tail, chibi cute floating pet companion, big glossy eyes, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| 6 | **Lantern Moth** | Rare | Crystal Egg | Fluffy cream-and-plum baby moth holding a tiny glowing warm-gold orb between its paws, chibi cute floating pet companion, big glossy eyes, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| 7 | **Shroomie Pup** | Rare | Crystal Egg | Round woodland puppy wearing a wide spotted dusty-rose mushroom cap as a floppy hat, chibi cute floating pet companion, big glossy eyes, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| 8 | **Breeze Fox** | Rare | Crystal Egg | Tiny mint-and-cream fennec fox with oversized soft rounded ears and a billowy cloud tail, chibi cute floating pet companion, big glossy eyes, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| 9 | **Crystal Bunny** | Epic | Crystal Egg | Plump lilac bunny with smooth faceted translucent lavender crystal ears and a sparkling cotton tail, chibi cute floating pet companion, big glossy eyes, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| 10 | **Glow Jelly** | Epic | Crystal Egg | Translucent pastel-cyan floating sky jellyfish with soft scalloped pink frills and tiny curled tentacles, chibi cute floating pet companion, big glossy eyes, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| 11 | **Starlight Axolotl** | Epic | Galaxy Egg | Chubby indigo baby axolotl with fluffy nebula-pink external gills and tiny golden star freckles, chibi cute floating pet companion, big glossy eyes, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| 12 | **Sunbeam Dragon** | Legendary | Crystal Egg | Adorable chubby cream-and-gold baby sky dragon with rounded stubby horns, peach belly scales, and tiny cloud wings, chibi cute floating pet companion, big glossy eyes, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| 13 | **Comet Owl** | Legendary | Galaxy Egg | Plump round indigo-and-lavender snowy owlet with a glowing crescent-moon crest and stardust tail feathers, chibi cute floating pet companion, big glossy eyes, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| 14 | **Celestial Banana** | Mythic | Sky Egg | Radiant royal golden-banana spirit wearing a tiny floating pastel cloud crown and twin angel wings, chibi cute floating pet companion, big glossy eyes, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
| 15 | **Nebula Kitsune** | Mythic | Galaxy Egg | Tiny pearl-white magical baby fox with three floating swirled nebula-pink and cyan star tails, chibi cute floating pet companion, big glossy eyes, soft rounded toy-like shapes, hand-painted pastel colors, clean silhouette, no text |
