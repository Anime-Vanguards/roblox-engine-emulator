-- physics: frames=8 context=server tags=properties,float
-- FLOAT-O probe: what a live, still, rotated body's stored rotation goes through. events/invalid-writes reads Studio's
-- matrix one or two float32 ulps from r-engine's after a script write to an already-stepped body, and again after the 240 Hz
-- steps that follow; invalid-mass-motion shows the first step's orthonormalisation with no write. Eight rotations, each
-- with a part that is only read and parts that take one script write at frame 3 (zero linear velocity, zero angular
-- velocity, its own CFrame, a fresh CFrame, a moving linear velocity), read before and after the write and on every
-- frame. Gravity 0, no collisions, so nothing but the writes and the steps touches the rotation. The rotations are
-- chosen so that a float64 Newton-Schulz step rounded to float32 settles after 1, 2, 3 or 4 applications: the reads tell
-- how many steps Studio has orthonormalised by each frame.
workspace.Gravity = 0
local function components(cf)
	return string.format("%.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g", cf:GetComponents())
end
local rotations = {
	{ 0.3, -0.5, 0.2 }, { 0.1, 0.4, -0.2 }, { math.rad(32), math.rad(19), math.rad(41) }, { -3, -1.2, 1.5 },
	{ -0.9, 1.3, 0.45 }, { 2.6, -0.15, 1.9 }, { -3, -1.5, -2.55 }, { -1.7, -1.2, 2.9 },
}
local fresh = CFrame.Angles(-3, -0.6, -1.2)
local cases = { "Read", "ZeroLinear", "ZeroAngular", "SameCFrame", "NewCFrame", "Moving" }
for r, angles in rotations do
	for c, case in cases do
		local position = Vector3.new(c * 12, 128, r * 12)
		local part = PH.part({ Name = case .. r, CFrame = CFrame.new(position) * CFrame.Angles(table.unpack(angles)),
			Size = Vector3.one * 2, CanCollide = false, CanTouch = false,
			CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0) })
		part:SetNetworkOwner(nil)
		local name = case .. r
		for n = 0, 8 do
			PH.at(n, function()
				PH.note(name .. "-pre", components(part.CFrame))
				if n ~= 3 or case == "Read" then return end
				if case == "ZeroLinear" then part.AssemblyLinearVelocity = Vector3.zero
				elseif case == "ZeroAngular" then part.AssemblyAngularVelocity = Vector3.zero
				elseif case == "SameCFrame" then part.CFrame = part.CFrame
				elseif case == "NewCFrame" then part.CFrame = CFrame.new(position) * fresh
				else part.AssemblyLinearVelocity = Vector3.new(1, 2, 3) end
				PH.note(name .. "-write", components(part.CFrame))
			end)
		end
	end
end
PH.run()
