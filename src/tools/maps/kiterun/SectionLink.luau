-- Section Link (Batch 5): `Portal_KiteRun`, Kite Run's entrance from Peelhaven. GREYBOX tonight (owner: graphics wait): a plain
-- timber frame + a skywater sheet + a "KITE RUN" sign, no meshes. Loaded by tools/maps/KiteRun.luau: fn()(ctx).
-- It stands on Lobby2's spawn terrace (SpawnApron: O-local x -30..30, z 60..72, top 3) at its south edge, centre, facing north to
-- the tree; the course lies beyond it to the south. K = O + (0, 0, 200), so O-local z 70.5 = K-local z -129.5.
-- SpeedrunService.Init wires every Portal_* under Maps: touching the sheet teleports to KiteRun.Start and sets InCourse.
-- Nothing here collides (Kite Run's collision checksum and Lobby2's stay unchanged). Built after KiteRun.luau's `mine` snapshot,
-- so the 3D LANTERN limit applies, not the course box.
return function(ctx)
	local L, Kit, prop, Link, col = ctx.L, ctx.Kit, ctx.Kit.prop, ctx.Link, ctx.colors
	local TOP, Z = 3, -129.5 -- apron top (K-local y), gate line (K-local z)
	local W, H = 8, 9 -- opening
	local portal = prop({ Name = "Portal_KiteRun", Size = Vector3.new(W, H, 1.5), CFrame = CFrame.new(L(0, TOP + H / 2, Z)), Color = col.SKYWATER,
		Material = Enum.Material.Neon, Transparency = 0.35, CastShadow = false }, Link)
	portal.CanTouch = true -- Kit.prop turns touch off; the portal needs it
	for _, s in { -1, 1 } do
		prop({ Name = "GatePost", Size = Vector3.new(1.2, H + 1.2, 1.2), CFrame = CFrame.new(L(s * (W / 2 + 0.6), TOP + (H + 1.2) / 2, Z)), Color = col.TIMBER,
			Material = Enum.Material.Wood }, Link)
	end
	prop({ Name = "GateBeam", Size = Vector3.new(W + 3.2, 1.2, 1.6), CFrame = CFrame.new(L(0, TOP + H + 0.6, Z)), Color = col.TIMBER,
		Material = Enum.Material.Wood }, Link)
	local w = L(0, TOP + H + 1.2, Z)
	Kit.sign("KITE RUN", w.X, w.Y - 1, w.Z, Link, -Vector3.zAxis, 8) -- board on the beam (its posts start inside it), read from the north
	return 1
end
