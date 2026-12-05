-- physics: frames=60 context=server tags=measurement,skateboard-platform,legacy,impact
-- SkateboardPlatform boards (2 x 1 x 4, no Steer or Throttle) landing on a floor at Gravity 196.2 next to plain Parts of the same size that land at the same speed: boards start where legacy-parts/drop's does (centre at 6 studs, 5.5 studs of fall) and, as a board falls at 1.5 g, the same-speed Parts fall 8.25 studs. One pair spins at (1, 3, 0.5) rad/s as in legacy-parts/drop, one pair does not, and one Part drops from the board's height with the spin as the drop scene's FlagStand does. Lane k has density 0.7 * (1 + 2^k / 64), so a solver trace's island mass names the lane. Shows whether the board takes a step rate of its own at the landing.
local V = Vector3.new
workspace.Gravity = 196.2
PH.part({ Name = "Floor", Size = V(120, 2, 30), CFrame = CFrame.new(0, -1, 0), Anchored = true })
local x = -50
local k = 0
local function lane(name, class, height, spin)
	k += 1
	local p = PH.part({ ClassName = class, Name = name, Size = V(2, 1, 4), CFrame = CFrame.new(x, height, 0),
		CustomPhysicalProperties = PhysicalProperties.new(0.7 * (1 + 2 ^ k / 64), 0.3, 0.5) })
	x += 20
	if spin then p.AssemblyAngularVelocity = V(1, 3, 0.5) end
	PH.trace(p)
end
lane("BoardSpin", "SkateboardPlatform", 6, true)
lane("PartSpinSameSpeed", "Part", 8.75, true)
lane("BoardStill", "SkateboardPlatform", 6, false)
lane("PartStillSameSpeed", "Part", 8.75, false)
lane("PartSpinSameHeight", "Part", 6, true)
PH.run()
