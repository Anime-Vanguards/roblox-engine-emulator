-- physics: frames=90 context=server tags=ball-socket,joints,break,load
-- A beam hangs level from two struts with a ball socket at each end; destroying one strut drops that end while the other end swings.
local V = Vector3.new

local left = PH.part({ Name = "LeftHook", Size = V(1, 1, 1), Position = V(-4, 30, 0), Anchored = true, CanCollide = false })
local right = PH.part({ Name = "RightHook", Size = V(1, 1, 1), Position = V(4, 30, 0), Anchored = true, CanCollide = false })
local beam = PH.part({ Name = "Beam", Size = V(10, 1, 1), Position = V(0, 24, 0), CanCollide = false })
local function hanger(hook, x)
	local strut = PH.part({ Name = "Strut" .. x, Size = V(0.4, 5, 0.4), Position = V(x, 27, 0), CanCollide = false })
	for _, pair in { { hook, V(0, 0, 0), strut, V(0, 2.5, 0) }, { strut, V(0, -2.5, 0), beam, V(x, 0.5, 0) } } do
		local a0 = Instance.new("Attachment", pair[1])
		a0.Position = pair[2]
		local a1 = Instance.new("Attachment", pair[3])
		a1.Position = pair[4]
		local socket = Instance.new("BallSocketConstraint")
		socket.Attachment0, socket.Attachment1 = a0, a1
		socket.Parent = pair[1]
	end
	return strut
end
local leftStrut = hanger(left, -4)
hanger(right, 4)
PH.trace(beam)
PH.trace(leftStrut)

PH.at(30, function() leftStrut:Destroy() end)

PH.run()
