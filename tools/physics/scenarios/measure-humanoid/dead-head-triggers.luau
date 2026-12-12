-- physics: frames=30 context=server tags=humanoid,death,collision
local V = Vector3.new

-- Coordinates are relative to the root. All limbs are plain Parts with fixed Motor6D offsets.
local function makeRig(name, position, fifteen, options)
	local m = Instance.new("Model")
	m.Name = name
	local h = Instance.new("Humanoid")
	h.RigType = if fifteen then Enum.HumanoidRigType.R15 else Enum.HumanoidRigType.R6
	for key, value in options or {} do
		h[key] = value
	end
	local function limb(label, size, offset, parent, joint, collides)
		local p = PH.part({ Name = label, Size = size, CFrame = CFrame.new(position + offset),
			CanCollide = collides == true, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, m)
		if parent then
			local j = Instance.new("Motor6D")
			j.Name, j.Part0, j.Part1 = joint, parent, p
			j.C0 = parent.CFrame:ToObjectSpace(p.CFrame)
			j.Parent = parent
		end
		return p
	end
	local r = limb("HumanoidRootPart", V(2, 2, 1), Vector3.zero)
	r.RootPriority = 127
	if fifteen then
		local lower = limb("LowerTorso", V(2, 0.6, 1), V(0, -0.7, 0), r, "Root", true)
		local upper = limb("UpperTorso", V(2, 1.4, 1), V(0, 0.3, 0), lower, "Waist", true)
		limb("Head", V(2, 1, 1), V(0, 1.5, 0), upper, "Neck", true)
		for side, sign in { Left = -1, Right = 1 } do
			local arm = limb(side .. "UpperArm", V(1, 0.9, 1), V(sign*1.5, 0.55, 0), upper, side .. "Shoulder")
			local fore = limb(side .. "LowerArm", V(1, 0.8, 1), V(sign*1.5, -0.3, 0), arm, side .. "Elbow")
			limb(side .. "Hand", V(1, 0.3, 1), V(sign*1.5, -0.85, 0), fore, side .. "Wrist")
			local thigh = limb(side .. "UpperLeg", V(1, 0.85, 1), V(sign*0.5, -1.425, 0), lower, side .. "Hip")
			local shin = limb(side .. "LowerLeg", V(1, 0.85, 1), V(sign*0.5, -2.275, 0), thigh, side .. "Knee")
			limb(side .. "Foot", V(1, 0.3, 1), V(sign*0.5, -2.85, 0), shin, side .. "Ankle")
		end
	else
		local torso = limb("Torso", V(2, 2, 1), Vector3.zero, r, "RootJoint", true)
		limb("Head", V(2, 1, 1), V(0, 1.5, 0), torso, "Neck", true)
		for side, sign in { Left = -1, Right = 1 } do
			limb(side .. " Arm", V(1, 2, 1), V(sign * 1.5, 0, 0), torso, side .. " Shoulder")
			limb(side .. " Leg", V(1, 2, 1), V(sign * 0.5, -2, 0), torso, side .. " Hip")
		end
	end
	m.PrimaryPart = r
	h.Parent = m
	m.Parent = workspace
	if game:GetService("RunService"):IsServer() then
		r:SetNetworkOwner(nil)
	end
	return h, r, m
end


-- What makes a Humanoid give its head CanCollide back, one cause per rig: each property of a detached head, the Humanoid's own
-- writes, the tree around it, and whether a head that is joined, or another limb, gets it too.
local rs = game:GetService("RunService")
local DEAD = 5
local cases, watched = {}, {}
local function look(phase)
	for _, w in watched do
		local now = tostring(w.part.CanCollide)
		if now ~= w.seen then
			PH.note(w.name, phase .. " " .. now)
			w.seen = now
		end
	end
end
local function follow(case, label, p)
	local w = { name = case.name .. "/" .. label, part = p, seen = tostring(p.CanCollide) }
	table.insert(watched, w)
	PH.note(w.name, "start " .. w.seen)
	PH.watch(p:GetPropertyChangedSignal("CanCollide"), w.name .. "-changed", function() return tostring(p.CanCollide) end)
	return p
end
local function at(frame, case, what, fn)
	PH.at(frame, function()
		look("before-" .. what)
		fn()
		PH.note(case.name, what)
		look("inline-" .. what)
	end)
end
-- an unjoined part that never collided, above the corpse
local function newHead(case, props, parent)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CanCollide, p.Anchored = "Head", V(2, 1, 1), false, true
	p.CFrame = CFrame.new(case.at + V(0, 14, 0))
	for k, v in props or {} do p[k] = v end
	follow(case, "new", p)
	p.Parent = parent or case.model
	return p
end
local function case(name, options, fn)
	local i = #cases
	local c = V((i % 8) * 32, 32, math.floor(i / 8) * 32)
	PH.part({ Name = "Floor", Anchored = true, Size = V(25, 1, 25), Position = c - V(0, 0.5, 0) })
	local h, root, model = makeRig(name, c + V(0, 3, 0), options.r15, {
		HipHeight = if options.r15 then 2 else 0, AutomaticScalingEnabled = false, BreakJointsOnDeath = not options.keep,
	})
	local case = { name = name, h = h, root = root, model = model, at = c, head = model.Head }
	case.neck = model:FindFirstChild("Neck", true)
	follow(case, "old", case.head)
	table.insert(cases, case)
	if not options.living then PH.at(DEAD, function() h.Health = 0 end) end
	fn(case)
	rs.Heartbeat:Wait()
end

local function part(case, name, collide, props, parent)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CanCollide, p.Anchored = name, V(1, 1, 1), collide, true
	p.CFrame = CFrame.new(case.at + V(0, 14, 0))
	for k, v in props or {} do p[k] = v end
	follow(case, name, p)
	p.Parent = parent or case.model
	return p
end
local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1, w.Parent = a, b, b
	return w
end
-- a dead rig that kept its joints: its head stops colliding while joined, then loses its neck, and nothing gives it back
local function quiet(name, fn)
	case("quiet-" .. name, { keep = true }, function(c)
		at(8, c, "false", function() c.head.CanCollide = false end)
		at(12, c, "neck-gone", function() c.neck:Destroy() end)
		at(20, c, name, function() fn(c.head, c) end)
	end)
end
quiet("nothing", function() end)
quiet("Color", function(h) h.Color = Color3.new(1, 0, 0) end)
quiet("Transparency", function(h) h.Transparency = 0.5 end)
quiet("Material", function(h) h.Material = Enum.Material.Metal end)
quiet("Size", function(h) h.Size = V(2, 1.5, 1) end)
quiet("CFrame", function(h) h.CFrame += V(0, 3, 0) end)
quiet("Anchored", function(h) h.Anchored = true end)
quiet("Massless", function(h) h.Massless = true end)
quiet("CanTouch", function(h) h.CanTouch = false end)
quiet("CanQuery", function(h) h.CanQuery = false end)
quiet("CollisionGroup", function(h) h.CollisionGroup = "Default" h.CollisionGroup = "Other" end)
quiet("RootPriority", function(h) h.RootPriority = 5 end)
quiet("Velocity", function(h) h.AssemblyLinearVelocity = V(0, 20, 0) end)
quiet("attribute", function(h) h:SetAttribute("A", 1) end)
quiet("child", function(h) Instance.new("Folder").Parent = h end)
quiet("same-false", function(h) h.CanCollide = false end)
quiet("true-false", function(h) h.CanCollide = true h.CanCollide = false end)
quiet("name-back", function(h) h.Name = "Spare" h.Name = "Head" end)
quiet("parent-back", function(h, c) h.Parent = workspace h.Parent = c.model end)
quiet("model-back", function(_, c) c.model.Parent = nil c.model.Parent = workspace end)
quiet("evaluate-back", function(_, c) c.h.EvaluateStateMachine = false c.h.EvaluateStateMachine = true end)
quiet("humanoid-back", function(_, c) c.h.Parent = workspace c.h.Parent = c.model end)
quiet("WalkSpeed", function(_, c) c.h.WalkSpeed = 10 end)
quiet("sibling", function(_, c) part(c, "Spare", true) end)
quiet("arm-false", function(_, c) c.model["Left Arm"].CanCollide = false end)
quiet("running", function(_, c) c.h:ChangeState(Enum.HumanoidStateType.Running) end)

-- a head that is joined: to the torso it died with, or to the root
case("dead-joined-name-back", { keep = true }, function(c)
	at(8, c, "false", function() c.head.CanCollide = false end)
	at(20, c, "name-back", function() c.head.Name = "Spare" c.head.Name = "Head" end)
end)
case("dead-joined-parent-back", { keep = true }, function(c)
	at(8, c, "false", function() c.head.CanCollide = false end)
	at(20, c, "parent-back", function() c.head.Parent = workspace c.head.Parent = c.model end)
end)
case("dead-welded-to-torso", {}, function(c)
	at(12, c, "weld", function() weld(c.model.Torso, c.head) end)
	at(20, c, "false", function() c.head.CanCollide = false end)
end)
case("dead-welded-to-root", {}, function(c)
	at(12, c, "weld", function() weld(c.root, c.head) end)
	at(20, c, "false", function() c.head.CanCollide = false end)
end)
case("dead-new-welded-to-torso", { keep = true }, function(c)
	at(12, c, "swap", function()
		c.head.Name = "Original"
		weld(c.model.Torso, part(c, "Head", false, { Anchored = false, CFrame = c.head.CFrame }))
	end)
end)
-- a living Humanoid
case("living-joined", { living = true }, function(c)
	at(12, c, "false", function() c.head.CanCollide = false end)
	at(20, c, "name-back", function() c.head.Name = "Spare" c.head.Name = "Head" end)
end)
case("living-detached", { living = true }, function(c)
	c.h.RequiresNeck = false
	at(8, c, "neck-gone", function() c.neck:Destroy() end)
	at(12, c, "false", function() c.head.CanCollide = false end)
	at(20, c, "color", function() c.head.Color = Color3.new(1, 0, 0) end)
end)
case("living-detached-after", { living = true }, function(c)
	c.h.RequiresNeck = false
	at(8, c, "false", function() c.head.CanCollide = false end)
	at(12, c, "neck-gone", function() c.neck:Destroy() end)
	at(20, c, "color", function() c.head.Color = Color3.new(1, 0, 0) end)
end)
case("living-new-welded", { living = true }, function(c)
	at(12, c, "second-head", function() weld(c.model.Torso, part(c, "Head", false, { Anchored = false, CFrame = c.head.CFrame })) end)
	at(20, c, "false", function() c.model:FindFirstChildWhichIsA("Humanoid") end)
end)
case("living-ragdoll", { living = true }, function(c)
	c.h.RequiresNeck = false
	c.h:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
	at(8, c, "ragdoll-neck-gone", function() c.h:ChangeState(Enum.HumanoidStateType.Ragdoll) c.neck:Destroy() end)
	at(12, c, "false", function() c.head.CanCollide = false end)
end)
-- the other limbs' names
for _, living in { true, false } do
	case((if living then "living" else "dead") .. "-new-limbs", { living = living }, function(c)
		at(12, c, "limbs", function()
			for _, name in { "Torso", "UpperTorso", "Left Arm", "Right Leg", "LeftHand", "HumanoidRootPart" } do
				part(c, name, false)
				part(c, name, true)
			end
		end)
	end)
end
case("dead-torso-false", {}, function(c)
	at(12, c, "false", function()
		follow(c, "torso", c.model.Torso).CanCollide = false
		follow(c, "root", c.root).CanCollide = false
	end)
end)

for _, phase in { "PreAnimation", "PreSimulation", "PostSimulation", "Heartbeat" } do
	PH.watch(rs[phase], "phase", function() look(phase) return phase end)
end
PH.trace(cases[1].root, "root")
PH.run(30)
