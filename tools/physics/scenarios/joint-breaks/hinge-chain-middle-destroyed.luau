-- physics: frames=120 context=server tags=hinge,chain,joints,break
-- A three-link hinge chain hanging from a fixed pivot swings; its middle link is destroyed mid-swing and the last link falls free.
local V = Vector3.new

local pivot = PH.part({ Name = "Pivot", Size = V(1, 1, 1), Position = V(0, 40, 0), Anchored = true, CanCollide = false })
local function hinge(p0, p1, c0, c1)
	local a0 = Instance.new("Attachment")
	a0.CFrame = c0 * CFrame.Angles(0, math.pi / 2, 0)
	a0.Parent = p0
	local a1 = Instance.new("Attachment")
	a1.CFrame = c1 * CFrame.Angles(0, math.pi / 2, 0)
	a1.Parent = p1
	local h = Instance.new("HingeConstraint")
	h.Attachment0, h.Attachment1 = a0, a1
	h.Parent = p0
end
local previous = pivot
local links = {}
for i = 1, 3 do
	local link = PH.part({ Name = "Link" .. i, Size = V(4, 0.6, 0.6), Position = V(-2 + 4 * i, 40, 0), CanCollide = false })
	hinge(previous, link, if i == 1 then CFrame.identity else CFrame.new(2, 0, 0), CFrame.new(-2, 0, 0))
	previous = link
	links[i] = link
	PH.trace(link)
end

PH.at(35, function() links[2]:Destroy() end)

PH.run()
