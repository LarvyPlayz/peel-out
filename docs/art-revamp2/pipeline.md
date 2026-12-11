# Art Revamp 2: Vertex-colour mesh pipeline (Blender → GLB → Roblox)

Proven 2026-12-10 with `PipelineTest` (asset `76561632617777`, rev 2). Result: **glTF `COLOR_0` vertex colours survive the Open Cloud GLB import and render in Studio.** No FBX needed, no textures, one MeshPart per mesh object.

Evidence: `assets/preview/PipelineTest.png` + `PipelineTest_2.png` (Blender lantern-hour sheet), `assets/preview/PipelineTest_studio.jpg` (Studio: white Part | PipelineTest | blocky hex reference stack), `assets/preview/PipelineTest_studio_linear_wrong.jpg` (what rev 1 looked like before the sRGB fix).

## 1. Facts measured (read these first)

| Question | Answer |
|---|---|
| Do vertex colours import? | **Yes (GLB).** EditableMesh of the import has as many colours as vertices (866/866). |
| Colour space | **Roblox shows `COLOR_0` numbers as sRGB** (no linear decode). `paint()` therefore writes the raw sRGB hex values into a FLOAT_COLOR attribute (this breaks the glTF spec on purpose). Writing spec-correct linear values makes everything far too dark and saturated (see `_linear_wrong.jpg`). |
| Does `MeshPart.Color` tint? | **Yes, it multiplies.** White = exact baked colours; `#808080` darkens; `#7FB0FF` shifts the hue to blue. Use it for cheap recolour variants; keep white for palette-exact assets. |
| Normals | Split normals survive: GLB vertex count = Roblox vertex count = normal count. Hard edges from `obj_from_bm(..., sharp=deg)` or `smooth=False` come through. |
| DoubleSided | Blender writes `doubleSided: true`; Roblox ignores it and imports `MeshPart.DoubleSided = false`. Good (cheaper): build closed meshes. The property is writable from the Studio command bar / MCP if ever needed. |
| Scale | GLB metres arrive as **1 m = 1 stud**. `Model:ScaleTo(1/0.28)` gives exact `size_studs` (PipelineTest 9.95 × 8.67 × 7.28, 0% error). |
| Pivot | The importer puts the Model pivot **on the Blender origin** (at a random yaw near the camera). Keep it: express parts relative to it, then set `WorldPivot = CFrame.new()`. Bottom-centre origin in Blender = bottom-centre pivot in Roblox, so `Kit.visual(name, cf)` drops it on the ground. |
| Yaw | The mesh arrives mirrored in X/Z relative to the pivot; a **180° yaw** restores Blender +X → Roblox +X and Blender −Y (front) → Roblox +Z. Same as every existing asset in `ReplicatedStorage.Assets` (MeshPart yaw −180 under an identity pivot). Verify with the manifest `orientation_feature`. |
| Package link | `insert_asset` returns `isPackage: true` with a `PackageLink`; delete it (local copy is what we ship). |
| Wrapper | Parts sit inside an empty `<Name>_Node` Model; flatten and delete it. |
| Moderation | Both uploads were `Approved` on completion (no review delay). |
| Permissions | `asset:read` + `asset:write` granted; `assets/export/` is an approved upload folder (no prompt). |
| Re-uploads | `PATCH /assets/v1/assets/<id>` with the new file makes a **new revision of the same asset** (no duplicate permanent asset). `insert_asset` immediately returns the newest revision. Keep ids in `assets/export/asset_ids.json`. |
| Time per asset | Upload → operation `done` 3–20 s (poll 2–4×), insert ~3 s, normalize < 1 s. About **45 s of wall time per asset** including tool round trips. |
| Studio minimized | If `screen_capture` returns a flat dark-grey image with only the view cube, the Studio window is minimized. Restore it without stealing focus (PowerShell `ShowWindow(hwnd, 4)` on `RobloxStudioBeta`'s `MainWindowHandle`). |

## 2. Authoring (Blender, `src/art/blender/common.py`)

```python
C.paint(ob, lit, mid, shade, z0=None, z1=None, ao=0.35, sun=(-0.4, -0.5, 0.75), faces=None,
        ao_dist=4.0, ground="auto", warm=0.15, cool=0.4)
C.vc_materials()        # run() calls it: painted objects get one white "VertexColour" material
C.render_sheet(name, views=((35, 18), (215, 18)), char=True) -> [names]
C.curl(bm, start, dir, radius_studs, turns=0.6, r0=0.7, r1=0.25, sides=8, mat=0, up=(0, 0, 1), tighten=0.55)
C.chunky_box(bm, size, bevel, center=(0, 0, 0), wonk=0.05, seed=0, segments=2, cuts=None, mat=0)
C.run(..., sheet=((35, 18), (215, 18)), char=True)   # sheet=None keeps the old render_preview behaviour
```

Rules that matter:
- **Several colour families in one object:** tag faces with `material_index` while building (`mat=` on the helpers), create the object with `C.obj_from_bm(name, bm, [])`, then call `paint()` once per family with `faces=lambda p: p.material_index == k`. `vc_materials()` collapses the slots afterwards, so the export is one primitive, one MeshPart. See `src/art/blender/_pipeline_test.py`.
- **Call `paint()` last in `build()`, after `C.fit()`**: AO uses final positions and every object in `BUILT` (so a roof darkens the wall under it). Paint the occluders' objects before or after; AO only needs them to exist.
- **Gradient is per vertex.** A tall flat face with only top and bottom vertices shows two tones, not three. Add horizontal cuts every ~1.5 studs: `chunky_box` does it (`cuts`), otherwise `C.cut_z(bm, z)`.
- z0/z1 are world studs; default is the Z range of the painted faces (each family gets its own full shade → lit ramp). Pass the same z0/z1 to several families to make them share one ramp.
- Hex in, hex out: pass style.md hexes; the top of a family comes out exactly `lit` (measured: roof top `#EE7B50` in the GLB).
- `render_sheet` lighting: warm key `#FFC78F`, elevation 14°, from behind-left of the **first** view (fixed in the world, so the default second view at 215° sees the sunlit side), lavender `#6C6FB5` world fill, ground plane with soft shadow, Standard view transform, 1024 px. The grey dummy (2 × 1 × 5 studs) is not exported. The preview material gamma-decodes the sRGB attribute, so Blender colours match Roblox.
- Manifest: painted assets list one material `VertexColour #FFFFFF` → set `MeshPart.Color` white.

Run: `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --factory-startup --python-exit-code 1 -P src/art/blender/<asset>.py` (PipelineTest: ~22 s incl. two 1024 px renders).

## 3. Upload (per GLB)

Creator: user `11737093206` (place is user-owned; check `game.CreatorType` if that changes).

1. Skip check (Edit datamodel):
   ```lua
   local a = game.ReplicatedStorage.Assets
   local want, out = { "PipelineTest", "NewThing" }, {}
   for _, n in want do if not a:FindFirstChild(n) then table.insert(out, n) end end
   return out   -- only these go further
   ```
2. If the name has an id in `assets/export/asset_ids.json`, update it instead of creating:
   ```
   open_cloud_invoke(method: "PATCH", endpoint: "/assets/v1/assets/<assetId>",
     body: '{"request":{"assetId":"<assetId>"}}',
     files: [{ name: "fileContent", path: "C:\\Users\\Owner\\.t3\\scratch\\2026-12-09-yo-so-i-m-gonna-934a0995\\assets\\export\\<Name>.glb" }],
     scopes: ["asset:read", "asset:write"])
   ```
   Otherwise create:
   ```
   open_cloud_invoke(method: "POST", endpoint: "/assets/v1/assets",
     body: '{"request":{"assetType":"Model","displayName":"<Name>","description":"PEEL OUT art asset","creationContext":{"creator":{"userId":"11737093206"}}}}',
     files: [{ name: "fileContent", path: "<abs path>\\assets\\export\\<Name>.glb" }],
     scopes: ["asset:read", "asset:write"])
   ```
3. Poll `GET /assets/v1/operations/<operationId>` (scope `asset:read`) until `done: true`; read `response.assetId` and `response.moderationResult.moderationState`. `Approved` → continue. Pending → poll `GET /assets/v1/assets/<id>` every 15 s for a few minutes; never re-upload to dodge it. Record the id in `asset_ids.json`.
   Uploads of several GLBs can be fired back to back and polled together.

## 4. Insert + normalize (batch)

Make the staging folder, insert every approved asset into it, then normalize all of them in one call.

```lua
local f = workspace:FindFirstChild("_Import") or Instance.new("Folder"); f.Name = "_Import"; f.Parent = workspace
```
```
insert_asset(assetId: "<id>", assetType: "Model", assetName: "<Name>", parentPath: "game.Workspace._Import")   -- one per asset
```
```lua
-- Normalize everything in workspace._Import and move it to ReplicatedStorage.Assets.
-- SPECS[name].colors: MeshPart name -> hex (manifest "materials"); missing = white (vertex-coloured assets).
-- SPECS[name].castShadow = false for clouds and far isles (locked.md).
-- SPECS[name].waterFaces = faces that get the Skywater_Flow Texture (default { Top }: pools, channels, troughs).
--   Falls (L2_FallSheet, L2_FarIsle_A/B, L2_HR_Cascade sheets) use { Enum.NormalId.Front, Enum.NormalId.Back }.
local SPECS = {
	PipelineTest = {},
	-- CloudBank_A = { castShadow = false },
}
local STUD = 0.28
-- BaseMaterial per MaterialVariant: assets/export/tex/materials.json "base_material" (variants: docs/art-revamp2/studio/materials.luau)
local BASE = { Stucco = "Plaster", Ashlar = "Slate", Flagstone = "Slate", RoofTile = "Slate", Planks = "WoodPlanks",
	Bark = "Wood", Peel = "Plaster", PeelInner = "Plaster", Leaf = "Grass", Rock = "Rock", Grass = "Grass",
	CanvasCoral = "Fabric", CanvasTeal = "Fabric", TealWood = "WoodPlanks", Bronze = "Metal", Moss = "Grass",
	StoneFace = "Slate", Petal = "Fabric", Cloud = "Fabric" }
-- Skywater_Flow.png (assets/export/tex, 512² RGBA): upload once as an Image, record it in assets/export/tex/asset_ids.json
local SKYWATER_FLOW = "rbxassetid://<Skywater_Flow.png id>"
local assets = game.ReplicatedStorage.Assets
local report = {}
for _, model in workspace._Import:GetChildren() do
	local name, spec = model.Name, SPECS[model.Name] or {}
	if assets:FindFirstChild(name) then
		model:Destroy(); table.insert(report, name .. ": skipped (already in Assets)"); continue
	end
	local pivot = model:GetPivot()                          -- = Blender origin, random yaw
	local yaw = CFrame.Angles(0, math.pi, 0)                -- importer mirrors X/Z
	for _, d in model:GetDescendants() do if d:IsA("PackageLink") then d:Destroy() end end
	local n = 0
	for _, p in model:GetDescendants() do
		if p:IsA("MeshPart") then
			n += 1
			p.CFrame = yaw * pivot:ToObjectSpace(p.CFrame)
			p.Parent = model
			p.TextureID = ""
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.CastShadow = spec.castShadow ~= false
			-- material system v3: every L2 part is <Asset>__<Material> (l2_mat.run fails the build otherwise)
			local mat = p.Name:match("__(%w+)$")
			assert(mat, p:GetFullName() .. ": untagged part (re-export it through l2_mat.run)")
			if mat == "Glow" then          -- lantern glass, panes: Neon tinted POD_GLASS mid (white blows out under bloom)
				p.Material, p.Color = Enum.Material.Neon, Color3.fromHex("#FFC48E")
			elseif mat == "Water" then     -- skywater: Neon aqua + the scrolling flow overlay
				p.Material, p.Color = Enum.Material.Neon, Color3.fromHex("#7FF0E0")
				for _, face in (spec.waterFaces or { Enum.NormalId.Top }) do
					local t = Instance.new("Texture")
					t.Name, t.Face = "SkywaterFlow", face
					t.Texture = SKYWATER_FLOW
					t.Color3, t.Transparency = Color3.fromHex("#BFFAF0"), 0
					t.StudsPerTileU, t.StudsPerTileV = 12, 12
					t.OffsetStudsU, t.OffsetStudsV = 0, 0
					t.Parent = p
				end
				game:GetService("CollectionService"):AddTag(p, "WaterFlow")   -- WorldFX scrolls child Textures in V
			else                           -- one MaterialVariant per part; hue is in the vertex colours
				p.Material = Enum.Material[BASE[mat]]
				p.MaterialVariant = "L2_" .. mat
				p.Color = Color3.fromHex("#FFFFFF")
			end
		end
	end
	for _, c in model:GetChildren() do if c:IsA("Model") then c:Destroy() end end  -- <Name>_Node wrappers
	model.WorldPivot = CFrame.new()
	model:ScaleTo(1 / STUD)
	local _, size = model:GetBoundingBox()
	model.Parent = assets
	table.insert(report, string.format("%s: %d MeshPart(s), %.2f x %.2f x %.2f studs", name, n, size.X, size.Y, size.Z))
end
workspace._Import:Destroy()
game:GetService("ChangeHistoryService"):SetWaypoint("Import art assets")
return report
```
Compare each reported size with `size_studs` in `assets/export/manifest.json` (must be within 2%).

**`__Glow` / `__Water` (pass 8, materials-roblox-check.md (f)):**

| Part | Material | Color | Children / tags |
|---|---|---|---|
| `<Asset>__Glow` | Neon | `#FFC48E` (POD_GLASS mid), **not white**: white Neon blows out to a white halo at quality ≥ 6 | none |
| `<Asset>__Water` | Neon | `#7FF0E0` (skywater) | one `Texture` per face in `waterFaces` (default Top): `Texture` = Skywater_Flow, `Color3` `#BFFAF0`, `Transparency` 0, `StudsPerTileU` = `StudsPerTileV` = 12, offsets 0; CollectionService tag `WaterFlow` on the part (WorldFX scrolls `OffsetStudsV` at attribute `Speed`, default 1.5) |
| every other `<Asset>__<Material>` | `materials.json` base_material | white | `MaterialVariant` = `L2_<Material>` |

Skywater_Flow streaks run along V, so they run down a fall's Front face and along a channel whose length is the part's local Z. If a fall scrolls upward in Play, give it a negative `Speed` attribute (not checked in Studio). Petal and Cloud are new variants: upload their `_Detail`, `_Normal`, `_Rough` maps and add them to `studio/materials.luau` before importing assets that use them.

## 5. Verify (quick)

```lua
local src = game.ReplicatedStorage.Assets.PipelineTest
local f = Instance.new("Folder"); f.Name = "_Check"; f.Parent = workspace
local c = src:Clone(); c:PivotTo(CFrame.new(6000, 210, 6000)); c.Parent = f
local em = game:GetService("AssetService"):CreateEditableMeshAsync(Content.fromUri(c:FindFirstChildWhichIsA("MeshPart").MeshId))
return { verts = #em:GetVertices(), colors = #em:GetColors() }   -- colors == verts means COLOR_0 arrived
```
Then `screen_capture(camera_position: [6004, 220, 6024], look_at_position: [6000, 214, 6000])`, check the `orientation_feature` (camera looks toward −Z, so +X is screen-right), and `workspace._Check:Destroy()`. Lantern colours in Studio differ from the Blender sheet; judge hexes next to plain Parts coloured with the same hexes.

## 6. Do not

- Don't save the place from an agent unless told to. Don't parent tests under `Workspace.Maps`.
- Don't upload brand or copyrighted content; every upload is a permanent asset on the owner's account.
- Don't use `SurfaceAppearance` for these assets (it drops vertex colours); colour is in the mesh, surface in the MaterialVariant. The only `Texture` instances are the Skywater_Flow overlays on `__Water` parts.
- Don't write linear values into `COLOR_0` (the glTF-correct way); Roblox will show them too dark.
