-- physics: frames=96 context=server tags=measurement,hinge,mass-ratio studio-version=0.747
-- Watch the top, middle and tip under a steady load and after the support moves.
local group = Instance.new("Folder", workspace)
local aroundZ = CFrame.Angles(0, -math.pi / 2, 0)
local function suspend(count, density, x)
	local label = count .. "-" .. density
	local height = 32
	local parent = PH.part({ Name = "Support", Anchored = true, CanCollide = false, Position = Vector3.new(x, height, 0) }, group)
	local support, links, hinges = parent, {}, {}
	if count == 16 and density == 10 then PH.trace(support, "moved-support") end
	for index = 1, count do
		local link = PH.part({ Name = "Link", CanCollide = false, Size = Vector3.new(0.5, 0.96, 0.5),
			Position = Vector3.new(x, height + 0.5 - index, 0),
			CustomPhysicalProperties = PhysicalProperties.new(if index == count then density else 0.01, 0, 0) }, group)
		link:SetNetworkOwner(nil)
		local world = CFrame.new(x, height + 1 - index, 0) * aroundZ
		local a, b = Instance.new("Attachment", parent), Instance.new("Attachment", link)
		a.CFrame, b.CFrame = parent.CFrame:ToObjectSpace(world), link.CFrame:ToObjectSpace(world)
		local hinge = Instance.new("HingeConstraint")
		hinge.Attachment0, hinge.Attachment1, hinge.Parent = a, b, parent
		links[index], hinges[index], parent = link, hinge, link
		if index == 1 or index == math.ceil(count / 2) or index == count then
			PH.trace(link, label .. "-link-" .. index)
		end
	end
	PH.at(2, function()
		PH.note(label .. "-first-mass", links[1].AssemblyMass)
		PH.note(label .. "-tip-mass", links[count].AssemblyMass)
	end)
	local function sample()
		local gap = 0
		for _, hinge in hinges do
			gap = math.max(gap, (hinge.Attachment1.WorldPosition - hinge.Attachment0.WorldPosition).Magnitude)
		end
		PH.note(label .. "-max-gap", gap)
		PH.note(label .. "-span", support.Position.Y - links[count].Position.Y)
	end
	for _, frame in { 10, 47, 49, 50, 64, 96 } do PH.at(frame, sample) end
	PH.at(48, function() support.CFrame += Vector3.new(0.25, 0.5, 0) end)
end
for slot, count in { 1, 4, 16 } do
	suspend(count, 0.01, 12 * slot)
	suspend(count, 10, -12 * slot)
end
PH.run(96)
group:Destroy()
