-- physics: frames=60 context=server tags=contact,friction,position-stage,solver-probe studio-version=0.747
-- 2-stud boxes resting on long floors are launched along X by ApplyImpulse (no write hold) at frame 3: frictionless at
-- 5, 15 and 30 studs/s, and at 30 studs/s on a floor of friction 0.3. Nextgen's position-stage target overlap is
-- 0.05 - 0.0026264 * max(0, v_t - 1) for the start-of-step slip speed v_t, floored at -0.002472 (about 21 studs/s). The
-- slow box keeps sinking toward 0.05. The fast frictionless box rises clear of its floor, loses the contact, drops about
-- 0.03 into the floor on landing and recovers, in a repeating cycle; the box on friction 0.3 rises, then sinks again once
-- it slows below about 21 studs/s.
workspace.Gravity = 196.2
local pushes = {}
local lane = 0
local function slide(speed, friction, label)
	lane += 1
	local z = lane * 8
	local material = PhysicalProperties.new(1, friction, 0, 1, 1)
	PH.part({ Anchored = true, Size = Vector3.new(400, 2, 6), Position = Vector3.new(150, -1, z), CustomPhysicalProperties = material })
	local box = PH.part({ Size = Vector3.new(2, 2, 2), Position = Vector3.new(0, 1, z), CustomPhysicalProperties = material })
	PH.trace(box, label)
	pushes[#pushes + 1] = function() box:ApplyImpulse(Vector3.new(speed * box.AssemblyMass, 0, 0)) end
end
slide(5, 0, "v5-mu0")
slide(15, 0, "v15-mu0")
slide(30, 0, "v30-mu0")
slide(30, 0.3, "v30-mu0.3")
PH.at(3, function() for _, push in pushes do push() end end)
PH.run(60)
