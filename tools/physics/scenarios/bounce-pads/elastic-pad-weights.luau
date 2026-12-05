-- physics: frames=150 context=server tags=bounce-pad,bounce,custom-properties,weights,restitution
-- Five bounce pads (anchored 8 x 1 x 8 plates) with a part dropped on each from 15 studs. Lanes: an elastic pad whose ElasticityWeight 100 outweighs a plastic block; an elastic pad under a dead block whose weight is 100; elastic pad and dead block at equal weights; 0.8 and 0.2 at weight 20 each; and an elastic pad with both weights 100 under a plastic ball.
local V = Vector3.new
local P = PhysicalProperties.new
workspace.Gravity = 196.2
local lanes = {
	{ P(1, 0.3, 1, 1, 100), nil, "Block" },
	{ P(1, 0.3, 1, 1, 1), P(0.7, 0.3, 0, 1, 100), "Block" },
	{ P(1, 0.3, 1, 1, 1), P(0.7, 0.3, 0, 1, 1), "Block" },
	{ P(1, 0.3, 0.8, 1, 20), P(0.7, 0.3, 0.2, 1, 20), "Block" },
	{ P(1, 0.3, 1, 100, 100), nil, "Ball" },
}
for i, lane in lanes do
	local x = (i - 3) * 12
	PH.part({ Name = "Pad" .. i, Size = V(8, 1, 8), CFrame = CFrame.new(x, 0.5, 0), Anchored = true, Material = Enum.Material.Neon, CustomPhysicalProperties = lane[1] })
	local body = PH.part({ Name = lane[3] .. i, Size = V(2, 2, 2), CFrame = CFrame.new(x, 16, 0), Shape = lane[3] == "Ball" and Enum.PartType.Ball or Enum.PartType.Block, CustomPhysicalProperties = lane[2] })
	PH.trace(body)
end
PH.run()
