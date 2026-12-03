-- physics: frames=32 context=client tags=client,geometry,contact
-- Record accepted dimensions and the first landing height for a tiny cylinder axis.

PH.part({
	Name = "Support",
	Size = Vector3.new(40, 2, 24),
	Position = Vector3.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(0.001, 1, 1),
	Position = Vector3.new(0, 3, 0),
	Shape = Enum.PartType.Cylinder,
})

PH.note("size", body.Size)

PH.trace(body)

PH.run()
