-- physics: frames=80 context=server tags=sleep,wake,edit,size,cframe,penetration
-- Does an edit that creates contact depth restart the sleep age (CORE-O, follow-up to edit-restarts): five 2-stud blocks are born resting exactly on their own anchored pads (no overlap) and would sleep around PH31. Each gets one edit at PH20, while still awake: SizeDeep (Size to (2, 3, 2) about its centre, 0.5 into the pad), SizeShallow (Size to (2, 2.5, 2), 0.25 into the pad), PushDeep (CFrame lowered 0.5, no Size change), SizeSide (Size to (2.5, 2, 2), no new depth), Color (control). Workspace:GetNumAwakeParts is noted every frame from PH18.
local V = Vector3.new
local edits = {
	SizeDeep = function(body) body.Size = V(2, 3, 2) end,
	SizeShallow = function(body) body.Size = V(2, 2.5, 2) end,
	PushDeep = function(body) body.CFrame = body.CFrame - V(0, 0.5, 0) end,
	SizeSide = function(body) body.Size = V(2.5, 2, 2) end,
	Color = function(body) body.Color = Color3.new(1, 0, 0) end,
}
local x = -24
for _, kind in { "SizeDeep", "SizeShallow", "PushDeep", "SizeSide", "Color" } do
	PH.part({ Name = kind .. "20Pad", Size = V(4, 2, 4), CFrame = CFrame.new(x, -1, 0), Anchored = true })
	local body = PH.part({ Name = kind .. "20", Size = V(2, 2, 2), CFrame = CFrame.new(x, 1, 0) })
	body:SetNetworkOwner(nil)
	PH.trace(body)
	PH.at(20, function() edits[kind](body) end)
	x += 12
end
for f = 18, 80 do
	PH.at(f, function() PH.note("awake", workspace:GetNumAwakeParts()) end)
end
PH.run()
