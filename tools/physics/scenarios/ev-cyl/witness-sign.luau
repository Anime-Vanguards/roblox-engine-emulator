-- physics: frames=8 context=server tags=cylinder,contact
-- EVENTS-O probe (SHAPES-CYL): which side of its axis a lying cylinder's first witness lands on. Each lane is a 2x2x2
-- cylinder (axis X unless noted) set exactly on an anchored block whose top is y 0. It waits a tick, lands, and Studio's
-- single early-stopped GJK witness then rolls it along z one way or the other (shapes/cylinder-on-block: +z on a 6x6x6
-- block). Lanes vary the block's width across (z) and along (x) the axis, its height and the lane's distance from the
-- origin; witness-sign2 has the offsets.
game:GetService("Players").CharacterAutoLoads = false
local V = Vector3.new
-- { name, block size, block centre x, z }
local lanes = {
	{ "z2.2", V(6, 6, 2.2) }, { "z3", V(6, 6, 3) }, { "z4", V(6, 6, 4) }, { "z6", V(6, 6, 6) },
	{ "z10", V(6, 6, 10) }, { "z20", V(6, 6, 20) }, { "z60", V(6, 6, 60) },
	{ "x2.2", V(2.2, 6, 6) }, { "x3", V(3, 6, 6) }, { "x10", V(10, 6, 6) }, { "x20", V(20, 6, 6) }, { "x60", V(60, 6, 6) },
	{ "y1", V(6, 1, 6) }, { "y20", V(6, 20, 6) }, { "far", V(6, 6, 6), -14, 5000 }, { "near14", V(6, 6, 6), -14, 0 },
}
for i, lane in lanes do
	local name, size = lane[1], lane[2]
	local bx, bz = lane[3] or 0, lane[4] or (i - 1) * 80 + 100
	PH.part({ Name = name .. "_block", Anchored = true, Size = size, CFrame = CFrame.new(bx, -size.Y / 2, bz) })
	local c = PH.part({ Name = name, Shape = Enum.PartType.Cylinder, Size = V(2, 2, 2), CFrame = CFrame.new(bx, 1, bz) })
	PH.trace(c, name)
end
PH.run(8)
