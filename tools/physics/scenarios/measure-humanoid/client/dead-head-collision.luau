-- physics: frames=40 context=client tags=humanoid,death,collision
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


-- When a dead Humanoid's head gets CanCollide back: the head it died with and one put in its place, with and without a write.
-- Every head is read at each phase, so a line says the phase that first saw the new value.
local rs = game:GetService("RunService")
local DEAD, SWAP, LATER, LAST = 5, 12, 24, 34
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
	local c = V((i % 6) * 32, 32, math.floor(i / 6) * 32)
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
local function rename(c) c.head.Name = "Original" end
local function color(p) p.Color = Color3.new(1, 0, 0) end

-- the head it died with
case("old-before-death", {}, function(c) at(3, c, "false", function() c.head.CanCollide = false end) end)
case("old-after-death", {}, function(c)
	at(SWAP, c, "false", function() c.head.CanCollide = false end)
	at(LATER, c, "false-again", function() c.head.CanCollide = false end)
	for f = LAST - 4, LAST - 2 do at(f, c, "false-" .. f, function() c.head.CanCollide = false end) end
end)
case("old-joined", { keep = true }, function(c)
	at(SWAP, c, "false", function() c.head.CanCollide = false end)
	at(LATER, c, "neck-gone", function() c.neck:Destroy() end)
end)
case("old-joined-anchored", { keep = true }, function(c)
	at(SWAP, c, "false", function() c.head.CanCollide = false end)
	at(LATER, c, "anchored-neck-gone", function() c.head.Anchored = true c.neck:Destroy() end)
	at(LAST, c, "color", function() color(c.head) end)
end)
case("old-humanoid-gone", {}, function(c)
	at(SWAP, c, "humanoid-gone-false", function() c.h:Destroy() c.head.CanCollide = false end)
	at(LATER, c, "color", function() color(c.head) end)
end)
case("old-evaluate-off", {}, function(c)
	at(SWAP, c, "evaluate-off-false", function() c.h.EvaluateStateMachine = false c.head.CanCollide = false end)
	at(LATER, c, "evaluate-on", function() c.h.EvaluateStateMachine = true end)
	at(LAST, c, "color", function() color(c.head) end)
end)
case("old-root-gone", {}, function(c)
	at(SWAP, c, "root-gone-false", function() c.root:Destroy() c.head.CanCollide = false end)
	at(LATER, c, "color", function() color(c.head) end)
end)
case("old-r15", { r15 = true }, function(c) at(SWAP, c, "false", function() c.head.CanCollide = false end) end)

-- a head put in its place
case("new-still", {}, function(c)
	at(SWAP, c, "swap", function() rename(c) c.new = newHead(c) end)
	at(LATER, c, "color", function() color(c.new) end)
	at(LAST, c, "same-false", function() c.new.CanCollide = false end)
end)
case("new-falling", {}, function(c)
	at(SWAP, c, "swap", function() rename(c) c.new = newHead(c, { Anchored = false }) end)
	at(LATER, c, "color", function() color(c.new) end)
end)
case("new-cframe", {}, function(c)
	at(SWAP, c, "swap", function() rename(c) c.new = newHead(c) end)
	at(LATER, c, "cframe", function() c.new.CFrame += V(0, 1, 0) end)
end)
case("new-toggled", {}, function(c)
	at(SWAP, c, "swap", function() rename(c) c.new = newHead(c) end)
	at(LATER, c, "true-false", function() c.new.CanCollide = true c.new.CanCollide = false end)
end)
case("new-beside-old", {}, function(c)
	at(SWAP, c, "second-head", function() c.new = newHead(c) end)
	at(LATER, c, "color", function() color(c.new) end)
	at(LAST, c, "old-renamed", function() rename(c) end)
end)
case("new-welded-to-root", {}, function(c)
	at(SWAP, c, "swap", function()
		rename(c)
		c.new = newHead(c, { Anchored = false, CFrame = c.root.CFrame * CFrame.new(0, 1.5, 0) })
		c.weld = Instance.new("WeldConstraint")
		c.weld.Part0, c.weld.Part1, c.weld.Parent = c.root, c.new, c.new
	end)
	at(LATER, c, "weld-gone", function() c.weld:Destroy() end)
end)
case("new-nested", {}, function(c)
	at(SWAP, c, "swap", function()
		rename(c)
		local inner = Instance.new("Model")
		inner.Parent = c.model
		c.new = newHead(c, nil, inner)
	end)
	at(LATER, c, "color", function() color(c.new) end)
end)
case("new-humanoid-gone", {}, function(c)
	at(SWAP, c, "swap", function() c.h:Destroy() rename(c) c.new = newHead(c) end)
	at(LATER, c, "color", function() color(c.new) end)
end)
case("new-by-rename", {}, function(c)
	at(SWAP, c, "swap", function() rename(c) c.new = newHead(c, { Name = "Spare" }) end)
	at(LATER, c, "renamed", function() c.new.Name = "Head" end)
	at(LAST, c, "color", function() color(c.new) end)
end)
case("new-r15", { r15 = true }, function(c)
	at(SWAP, c, "swap", function() rename(c) c.new = newHead(c) end)
	at(LATER, c, "color", function() color(c.new) end)
end)
case("new-living", { living = true }, function(c)
	at(SWAP, c, "second-head", function() c.new = newHead(c) end)
	at(LATER, c, "color", function() color(c.new) end)
end)

for _, phase in { "PreAnimation", "PreSimulation", "PostSimulation", "Heartbeat" } do
	PH.watch(rs[phase], "phase", function() look(phase) return phase end)
end
PH.trace(cases[1].root, "root")
PH.run(40)
