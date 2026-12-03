-- physics: frames=44 context=server tags=constraint,edit
-- Tighten both hinge limits to 20 degrees after the arm crosses 23 degrees. Disable the hinge for the crossing frame.
game:GetService("Players").CharacterAutoLoads = false

local base = PH.part({
	Name = "Pivot",
	Size = Vector3.new(1, 1, 1),
	Position = Vector3.new(0, 20, 0),
	Anchored = true,
	CanCollide = false,
})

local body = PH.part({
	Name = "Arm",
	Size = Vector3.new(4, 1, 1),
	Position = Vector3.new(2, 20, 0),
	CanCollide = false,
})

local pivot = Instance.new("Attachment", base)
pivot.Axis = Vector3.zAxis
pivot.SecondaryAxis = Vector3.xAxis
local endPoint = Instance.new("Attachment", body)
endPoint.Position = Vector3.new(-2, 0, 0)
endPoint.Axis = Vector3.zAxis
endPoint.SecondaryAxis = Vector3.xAxis
local hinge = Instance.new("HingeConstraint")
hinge.Attachment0 = pivot
hinge.Attachment1 = endPoint
hinge.LimitsEnabled = true
hinge.LowerAngle = -45
hinge.UpperAngle = 45
hinge.Parent = body

PH.trace(body)

local edited = false
for frame = 2, 39 do
	PH.at(frame, function()
		if not edited and math.abs(hinge.CurrentAngle) >= 23 then
			edited = true
			PH.note("edit-frame", frame)
			hinge.LowerAngle = -20
			hinge.UpperAngle = 20
			hinge.Enabled = false
			PH.at(frame + 1, function() hinge.Enabled = true end)
		end
	end)
end

PH.run()
PH.note("edited", edited)
