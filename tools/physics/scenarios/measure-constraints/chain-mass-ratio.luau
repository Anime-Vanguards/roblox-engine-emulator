-- physics: frames=120 context=server tags=measurement,hinge,chain,mass-ratio studio-version=0.747
-- Compare two vertical chains under gravity, then displace their anchors by the same amount.
local group = Instance.new("Folder", workspace)
local aroundZ = CFrame.Angles(0, -math.pi / 2, 0)
local function makeChain(label, x, tipDensity)
	local support = PH.part({ Name = label .. "Support", Anchored = true, CanCollide = false,
		CFrame = CFrame.new(x, 100, 0) }, group)
	local hinges, previous = {}, support
	for i = 1, 16 do
		local link = PH.part({ Name = label .. i, Size = Vector3.new(0.5, 0.96, 0.5), CanCollide = false,
			CFrame = CFrame.new(x, 100.5 - i, 0),
			CustomPhysicalProperties = PhysicalProperties.new(if i == 16 then tipDensity else 0.01, 0, 0) }, group)
		link:SetNetworkOwner(nil)
		local pivot = CFrame.new(x, 101 - i, 0) * aroundZ
		local a, b = Instance.new("Attachment", previous), Instance.new("Attachment", link)
		a.CFrame, b.CFrame = previous.CFrame:ToObjectSpace(pivot), link.CFrame:ToObjectSpace(pivot)
		local hinge = Instance.new("HingeConstraint")
		hinge.Attachment0, hinge.Attachment1, hinge.Parent = a, b, group
		hinges[i], previous = hinge, link
	end
	PH.trace(previous, label .. "-tip")
	local function sample()
		local gap = 0
		for _, hinge in hinges do
			gap = math.max(gap, (hinge.Attachment1.WorldPosition - hinge.Attachment0.WorldPosition).Magnitude)
		end
		PH.note(label .. "-max-gap", gap)
		PH.note(label .. "-vertical-span", support.Position.Y - previous.Position.Y)
	end
	for _, frame in { 2, 30, 59, 61, 70, 90, 119 } do PH.at(frame, sample) end
	PH.at(60, function() support.CFrame += Vector3.new(0.25, 0.5, 0) end)
end
makeChain("equal", -8, 0.01)
makeChain("heavy", 8, 10)
PH.run(120)
group:Destroy()
