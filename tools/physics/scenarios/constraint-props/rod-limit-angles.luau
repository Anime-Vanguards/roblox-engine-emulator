-- physics: frames=150 context=server tags=rod,limits,constraint-props
-- A rod with LimitsEnabled (LimitAngle0 15, LimitAngle1 30) holds a bob released 60 degrees off vertical from a fixed hook.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

local down = CFrame.Angles(0, 0, -math.pi / 2)
local hook = PH.part({ Name = "Hook", Size = V(1, 1, 1), Position = V(0, 20, 0), Anchored = true, CanCollide = false })
local start = CFrame.new(0, 20, 0) * CFrame.Angles(0, 0, math.rad(60)) * CFrame.new(0, -6, 0)
local bob = PH.part({ Name = "Bob", Size = V(1, 1, 1), CFrame = start, CanCollide = false })
local rod = Instance.new("RodConstraint")
rod.Attachment0 = attach(hook, down)
rod.Attachment1 = attach(bob, down)
rod.Length = 6
rod.LimitsEnabled = true
rod.LimitAngle0 = 15
rod.LimitAngle1 = 30
rod.Parent = hook
PH.trace(bob)

PH.run()
