-- physics: frames=70 context=server tags=contact,sleep studio-version=0.749
-- measure-contact/sleep-gravity's grounded cube, one per creation frame (0, 5, 10, 15, 20, 25): does a cube resting
-- from birth freeze a fixed number of frames after its birth at every residue (a deadline on its age), or on a
-- world-tick grid? At frame 0 Studio counts it out of GetNumAwakeParts on f31 at residues 0, 1 and 3 and f32 at
-- residue 2. Each cube leaves the count on its own frame, one frame after it freezes.
for index, frame in { 0, 5, 10, 15, 20, 25 } do
	local function spawn()
		local x = index * 20
		PH.part({ Name = "Floor" .. frame, Anchored = true, Size = Vector3.new(12, 2, 12), Position = Vector3.new(x, -1, 0) })
		local cube = PH.part({ Name = "Cube" .. frame, Size = Vector3.one * 2, Position = Vector3.new(x, 1, 0) })
		PH.trace(cube, "Born" .. frame)
	end
	if frame == 0 then spawn() else PH.at(frame, spawn) end
end
local count = PH.watch(game:GetService("RunService").PostSimulation, "awake", function()
	return string.format("%d %d", PH.frame(), workspace:GetNumAwakeParts())
end)
PH.run(70)
count:Disconnect()
