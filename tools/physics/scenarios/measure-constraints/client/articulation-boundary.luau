-- physics: frames=96 context=client tags=measurement,hinge,ball-socket,chain,cadence studio-version=0.747
-- The bare and instrumented copies differ only in Z and the Z-normal sensor plane.
local group = Instance.new("Folder", workspace)
local function part(name, x, z, size, anchored)
	return PH.part({ Name = name, Position = Vector3.new(x, 100, z), Size = size,
		Anchored = anchored, CanCollide = false }, group)
end
local function attachment(body, x)
	local a = Instance.new("Attachment")
	a.Position, a.Axis, a.SecondaryAxis = Vector3.new(x, 0, 0), Vector3.zAxis, Vector3.yAxis
	a.Parent = body
	return a
end
local function measure(label, count, pitch, change, z, sensor)
	local links = { [0] = part("Support", 0, z, Vector3.one, true) }
	for i = 1, count do
		local x = i * pitch
		local link = part("Link", x, z, Vector3.new(1, 0.35, 0.35), false)
		links[i] = link
		if change == "heavy" and i == count then
			local material = link.CurrentPhysicalProperties
			link.CustomPhysicalProperties = PhysicalProperties.new(material.Density * 8, material.Friction,
				material.Elasticity, material.FrictionWeight, material.ElasticityWeight)
		end
		local parent = if change == "branch" and i == count then 1 else i - 1
		local pivot = (i - 0.5) * pitch
		local joint = Instance.new(if change == "socket" and i == 2 then "BallSocketConstraint" else "HingeConstraint")
		joint.Attachment0 = attachment(links[parent], pivot - parent * pitch)
		joint.Attachment1 = attachment(link, pivot - x)
		joint.Parent = link
	end
	PH.trace(links[count], label .. (if sensor then "-with-sensor" else "-bare"))
	if sensor then
		local cube = part("Sensor", -2, z, Vector3.one, false)
		local plane = Instance.new("PlaneConstraint")
		plane.Attachment0, plane.Attachment1 = attachment(links[count], 0), attachment(cube, 0)
		plane.Parent = cube
		PH.trace(cube, label .. "-sensor")
	end
end
local cases = {
	{ "three", 3, 1, "" }, { "three-short", 3, 0.5, "" }, { "three-long", 3, 2, "" },
	{ "three-branch", 3, 1, "branch" }, { "three-middle-socket", 3, 1, "socket" },
	{ "three-heavy", 3, 1, "heavy" }, { "two-same-span", 2, 1.5, "" }, { "four-same-span", 4, 0.75, "" },
	{ "two", 2, 1, "" }, { "four", 4, 1, "" },
}
for slot, c in cases do
	measure(c[1], c[2], c[3], c[4], 8 * slot, false)
	measure(c[1], c[2], c[3], c[4], 8 * slot + 4, true)
end
local free = part("Free", -2, -8, Vector3.one, false)
free.AssemblyLinearVelocity = Vector3.new(15, 0, 0)
PH.trace(free, "free")
PH.run(96)
group:Destroy()
