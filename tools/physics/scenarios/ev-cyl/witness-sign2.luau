-- physics: frames=8 context=server tags=cylinder,contact
-- EVENTS-O probe (SHAPES-CYL), second round of witness-sign: is the side a lying cylinder's first witness lands on
-- set by the lane's world position or by the block's shape? The same 6x6x6 lane at many world z, block heights and an
-- x3 block at z 0, and the cylinder offset on its block. Each lane is a 2x2x2 cylinder (axis X unless noted) set
-- exactly on an anchored block whose top is y 0.
game:GetService("Players").CharacterAutoLoads = false
local V = Vector3.new
-- { name, block size, block centre x, z, cylinder offset x, z, cylinder yaw (deg) }
local lanes = {
	{ "p0", V(6, 6, 6), 0, 0 }, { "p100", V(6, 6, 6), 0, 100 }, { "p340", V(6, 6, 6), 0, 340 },
	{ "p1000", V(6, 6, 6), 0, 1000 }, { "p1620", V(6, 6, 6), 0, 1620 }, { "p1700", V(6, 6, 6), 0, 1700 },
	{ "p3000", V(6, 6, 6), 0, 3000 }, { "pm1620", V(6, 6, 6), 0, -1620 }, { "px1620", V(6, 6, 6), 1620, 0 },
	{ "h1", V(6, 1, 6), 100, 0 }, { "h2", V(6, 2, 6), 200, 0 }, { "h20", V(6, 20, 6), 300, 0 },
	{ "h1z1620", V(6, 1, 6), 100, 1620 }, { "h6x400", V(6, 6, 6), 400, 0 },
	{ "x3", V(3, 6, 6), 500, 0 }, { "x3z740", V(3, 6, 6), 500, 740 },
	{ "dzp.25", V(6, 6, 6), 600, 0, 0, 0.25 }, { "dzm.25", V(6, 6, 6), 700, 0, 0, -0.25 },
	{ "dzp1", V(6, 6, 6), 800, 0, 0, 1 }, { "dzm1", V(6, 6, 6), 900, 0, 0, -1 },
	{ "dxp.5", V(6, 6, 6), 1000, 0, 0.5, 0 }, { "dxm.5", V(6, 6, 6), 1100, 0, -0.5, 0 },
	{ "cyaw90", V(6, 6, 6), 1200, 0, 0, 0, 90 }, { "cyaw180", V(6, 6, 6), 1300, 0, 0, 0, 180 },
}
for _, lane in lanes do
	local name, size, bx, bz = lane[1], lane[2], lane[3], lane[4]
	local dx, dz, cyaw = lane[5] or 0, lane[6] or 0, lane[7] or 0
	PH.part({ Name = name .. "_block", Anchored = true, Size = size, CFrame = CFrame.new(bx, -size.Y / 2, bz) })
	local c = PH.part({ Name = name, Shape = Enum.PartType.Cylinder, Size = V(2, 2, 2),
		CFrame = CFrame.new(bx + dx, 1, bz + dz) * CFrame.Angles(0, math.rad(cyaw), 0) })
	PH.trace(c, name)
end
PH.run(8)
