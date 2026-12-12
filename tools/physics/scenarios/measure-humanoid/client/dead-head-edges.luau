-- physics: frames=30 context=client tags=humanoid,death,collision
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


-- The edges of a dead Humanoid's rule: a head that stopped colliding before a death that keeps the joints, a Humanoid that comes
-- into the world dead, and joints made in a corpse.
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

local function states(c)
	PH.watch(c.h.StateChanged, c.name .. "-state", function(_, new) return new.Name end)
	for _, f in { 11, 19, 29 } do
		at(f, c, "seen-" .. f, function()
			local torso = c.model:FindFirstChild("Torso") or c.model:FindFirstChild("LowerTorso")
			PH.note(c.name, c.h:GetState().Name .. " torso-on-root " .. tostring(torso ~= nil and torso.AssemblyRootPart == c.root.AssemblyRootPart)
				.. " head-on-root " .. tostring(c.head.AssemblyRootPart == c.root.AssemblyRootPart) .. " break " .. tostring(c.h.BreakJointsOnDeath))
		end)
	end
end
local function try(name, options, fn)
	case(name, options, function(c) states(c) fn(c) end)
end
local function off(c, frame, what) at(frame, c, what or "false", function() c.head.CanCollide = false end) end
local function joint(c, name) return c.model:FindFirstChild(name, true) end


local function held(c, frames, label, a, b)
	for _, f in frames do
		at(f, c, label .. "-" .. f, function() PH.note(c.name, label .. " held " .. tostring(a().AssemblyRootPart == b().AssemblyRootPart)) end)
	end
end
try("keep-false-before-death", { keep = true }, function(c) off(c, 3) end)
try("keep-arm-false-before-death", { keep = true }, function(c)
	follow(c, "arm", c.model["Left Arm"])
	follow(c, "torso", c.model.Torso)
	at(3, c, "torso-false", function() c.model.Torso.CanCollide = false end)
end)
try("away-then-write", {}, function(c)
	at(8, c, "away", function() c.model.Parent = nil end)
	at(12, c, "back", function() c.model.Parent = workspace end)
	off(c, 20)
end)
try("away-living-then-dies", { living = true }, function(c)
	at(3, c, "away", function() c.model.Parent = nil end)
	at(6, c, "back", function() c.model.Parent = workspace end)
	at(12, c, "health-0", function() c.h.Health = 0 end)
	off(c, 20)
end)
try("humanoid-away-then-write", {}, function(c)
	at(8, c, "away", function() c.h.Parent = nil end)
	at(12, c, "back", function() c.h.Parent = c.model end)
	off(c, 20)
end)
try("dead-outside", { living = true }, function(c)
	at(3, c, "away", function() c.model.Parent = nil c.h.Health = 0 end)
	at(8, c, "back", function() c.model.Parent = workspace end)
	off(c, 20)
end)
for _, keep in { false, true } do
	try((if keep then "keep" else "break") .. "-arm-welded", { keep = keep }, function(c)
		local arm, spare
		at(12, c, "weld", function()
			arm = c.model["Left Arm"]
			spare = part(c, "Prop", true, { Anchored = false, CFrame = c.model.Torso.CFrame * CFrame.new(0, 0, 3) }, workspace)
			c.w1 = weld(c.model.Torso, spare)
			c.w2 = Instance.new("Weld")
			c.w2.Part0, c.w2.Part1, c.w2.Parent = c.model["Right Arm"], part(c, "Prop2", true, { Anchored = false }, workspace), c.model["Right Arm"]
		end)
		held(c, { 13, 16, 24 }, "prop", function() return c.model.Torso end, function() return spare end)
		at(26, c, "joints", function() PH.note(c.name, "weldconstraint in " .. tostring(c.w1.Parent ~= nil) .. " weld in " .. tostring(c.w2.Parent ~= nil)) end)
	end)
end

for _, phase in { "PreAnimation", "PreSimulation", "PostSimulation", "Heartbeat" } do
	PH.watch(rs[phase], "phase", function() look(phase) return phase end)
end
PH.trace(cases[1].root, "root")
PH.run(30)
