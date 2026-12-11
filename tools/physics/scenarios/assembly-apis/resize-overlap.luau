-- physics: frames=4 context=server tags=resize,size,edit,probe
-- CORE-O (L6) probe: which overlap makes BasePart:Resize refuse. Studio's resize-resting grows and shrinks a box that rests
-- 0.005 into its floor and Resize returns true both times; r-engine checks the whole resized box against every part that can
-- collide and refuses. part_world's resize-blocked (a lid the grown box would cut 1.5 into) refuses in Studio and r-engine.
-- Three rules fit both:
--   A  only the added slab must be clear (a shrink always succeeds),
--   B  the whole resized box must be clear, up to a tolerance t,
--   C  a part that already overlapped the box before the resize doesn't count.
-- Every pair below is anchored and apart from the others; each Resize runs once at f1 on a fresh pair.
-- floor-<d>-<op>: a 2x2x2 box sunk d into a 10x2x10 floor, then Top+2 (slab away from the floor), Right+1 (slab sunk d
--   too), Right-1 (shrink) or Bottom+1 (slab into the floor).
--   A: top true, right+1 false for d > 0, right-1 true, bottom false.  B: all false once d > t (bottom always false).
--   C: all true.  d = 0 is a touching floor.
-- lid-<e>: a box grown Top+2 into a lid it then overlaps by e (e = 0 touches); the tolerance from the other side.
-- ghost-0.5-right+1: the floor-0.5 case with the floor CanCollide false (expected true under every rule).
local V = Vector3.new
local depths = { 0, 0.001, 0.005, 0.01, 0.02, 0.05, 0.1, 0.2, 0.5 }
local ops = {
	{ "top+2", Enum.NormalId.Top, 2 },
	{ "right+1", Enum.NormalId.Right, 1 },
	{ "right-1", Enum.NormalId.Right, -1 },
	{ "bottom+1", Enum.NormalId.Bottom, 1 },
}
local function show(box)
	local s, p = box.Size, box.Position
	return string.format("%g %g %g @ %g %g %g", s.X, s.Y, s.Z, p.X, p.Y, p.Z)
end
local cases = {}
local x = 0
local function pair(label, d, ghost)
	x += 20
	PH.part({ Name = label .. "-floor", Size = V(10, 2, 10), Position = V(x, -1, 0), Anchored = true, CanCollide = not ghost })
	local box = PH.part({ Name = label .. "-box", Size = V(2, 2, 2), Position = V(x, 1 - d, 0), Anchored = true })
	return box
end
for _, d in depths do
	for _, op in ops do
		local label = string.format("floor-%g-%s", d, op[1])
		cases[#cases + 1] = { label, pair(label, d, false), op[2], op[3] }
	end
end
cases[#cases + 1] = { "ghost-0.5-right+1", pair("ghost", 0.5, true), Enum.NormalId.Right, 1 }
for _, e in { 0, 0.001, 0.005, 0.01, 0.02, 0.05, 0.1 } do
	x += 20
	local label = string.format("lid-%g", e)
	local box = PH.part({ Name = label .. "-box", Size = V(2, 2, 2), Position = V(x, 11, 0), Anchored = true })
	PH.part({ Name = label .. "-lid", Size = V(4, 1, 4), Position = V(x, 14.5 - e, 0), Anchored = true })
	cases[#cases + 1] = { label, box, Enum.NormalId.Top, 2 }
end
PH.trace(cases[1][2])
PH.at(1, function()
	for _, case in cases do
		local ok, result = pcall(case[2].Resize, case[2], case[3], case[4])
		PH.note(case[1], (ok and tostring(result) or "error") .. " " .. show(case[2]))
	end
end)

PH.run()
