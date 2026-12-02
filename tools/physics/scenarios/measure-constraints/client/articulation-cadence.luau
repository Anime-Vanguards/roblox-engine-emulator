-- physics: frames=96 context=client tags=measurement,hinge,chain,cadence studio-version=0.747
-- The plane normal stays along Z while each chain swings in XY. Its free-falling
-- sensor measures the physical step of the connected mechanism along Y.
local group = Instance.new("Folder", workspace)
local function part(name, position, size, anchored)
	return PH.part({ Name = name, Position = position, Size = size, Anchored = anchored, CanCollide = false }, group)
end
local function pin(body, offset)
	local a = Instance.new("Attachment")
	a.Position, a.Axis, a.SecondaryAxis = offset, Vector3.zAxis, Vector3.yAxis
	a.Parent = body
	return a
end
local function chain(count, slot, vertical, instrumented)
	local label = (if vertical then "vertical-" else "level-") .. count
	local z = 8 * slot + (if instrumented then 4 else 0)
	local step = if vertical then -Vector3.yAxis else Vector3.xAxis
	local base = Vector3.new(0, 100, z)
	local previous = part("Support", base, Vector3.one, true)
	for i = 1, count do
		local size = if vertical then Vector3.new(0.35, 1, 0.35) else Vector3.new(1, 0.35, 0.35)
		local link = part("Link", base + step * i, size, false)
		local hinge = Instance.new("HingeConstraint")
		hinge.Attachment0 = pin(previous, step * 0.5)
		hinge.Attachment1 = pin(link, -step * 0.5)
		hinge.Parent = link
		previous = link
	end
	PH.trace(previous, label .. (if instrumented then "-with-sensor" else "-bare"))
	if instrumented then
		local sensor = part("Sensor", Vector3.new(-2, 100, z), Vector3.one, false)
		local plane = Instance.new("PlaneConstraint")
		plane.Attachment0 = pin(previous, Vector3.zero)
		plane.Attachment1 = pin(sensor, Vector3.zero)
		plane.Parent = sensor
		PH.trace(sensor, label .. "-sensor")
	end
end
for slot, count in { 1, 2, 4, 8, 16, 32, 64 } do
	chain(count, slot, false, false)
	chain(count, slot, false, true)
end
for slot, count in { 1, 8, 32 } do
	chain(count, 7 + slot, true, false)
	chain(count, 7 + slot, true, true)
end
local free = part("Free", Vector3.new(-2, 100, -8), Vector3.one, false)
free.AssemblyLinearVelocity = Vector3.new(15, 0, 0)
PH.trace(free, "free")
PH.run(96)
group:Destroy()
