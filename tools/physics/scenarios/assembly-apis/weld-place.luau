-- physics: frames=30 context=server tags=weldconstraint,assembly-pose,cframe,weld-place
-- Weld-place rule (CORE-O), reduced from FUZZ 1227 without its mover or contact: a rotated cylinder and a rotated ball welded by a WeldConstraint fall free from rest (the ball is the assembly root). Plain: weld made after both CFrames are set. Ulp1 and Ulp2: the follower's CFrame is then rewritten 1 ULP off in x, or 2 ULPs off in x and y. Skew: the follower is rewritten with its first rotation column scaled by 1 + 2^-22 (not orthonormal). RootUlp: the root is rewritten 1 ULP off in x. Both parts' CFrames and the assembly root are noted after the weld and after the write.
local V = Vector3.new
local function nextFloat(x, steps)
	local bits = string.unpack("<I4", string.pack("<f", x))
	return string.unpack("<f", string.pack("<I4", bits + steps))
end
local function note(label, p)
	PH.note(label .. " " .. p.Name, string.format(string.rep("%.9g ", 12), p.CFrame:GetComponents()))
end
local function shift(p, dx, dy)
	local c = p.CFrame
	p.CFrame = c - c.Position + V(nextFloat(c.X, dx), nextFloat(c.Y, dy), c.Z)
end
local edits = {
	Ulp1 = function(root, follower) shift(follower, 1, 0) end,
	Ulp2 = function(root, follower) shift(follower, 2, 2) end,
	Skew = function(root, follower)
		local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = follower.CFrame:GetComponents()
		local s = 1 + 2 ^ -22
		follower.CFrame = CFrame.new(x, y, z, r00 * s, r01, r02, r10 * s, r11, r12, r20 * s, r21, r22)
	end,
	RootUlp = function(root, follower) shift(root, 1, 0) end,
}
for i, name in { "Plain", "Ulp1", "Ulp2", "Skew", "RootUlp" } do
	local z = 10 * (i - 1)
	local body = PH.part({ Name = name .. "Body", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Wood })
	body.Size = V(1, 1, 1)
	body.CFrame = CFrame.new(0.3, 4, z) * CFrame.Angles(math.rad(-15), math.rad(30), math.rad(-15))
	body:SetNetworkOwner(nil)
	local ball = PH.part({ Name = name .. "Ball", Shape = Enum.PartType.Ball, CanCollide = false, Material = Enum.Material.Rubber })
	ball.Size = V(1, 1, 1)
	ball.CFrame = CFrame.new(2.3, 4.5, z) * CFrame.Angles(math.rad(30), math.rad(5), math.rad(-45))
	ball:SetNetworkOwner(nil)
	local c = Instance.new("WeldConstraint")
	c.Part0, c.Part1 = body, ball
	c.Parent = body
	note("welded", body)
	note("welded", ball)
	local root = body.AssemblyRootPart
	PH.note(name .. " root", root.Name)
	if edits[name] then edits[name](root, if root == body then ball else body) end
	note("written", body)
	note("written", ball)
	PH.trace(body)
	PH.trace(ball)
end
PH.run()
