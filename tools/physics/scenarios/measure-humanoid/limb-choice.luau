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


-- Which part a Humanoid takes for each limb when the model holds two of a name, whether a living one dies of it, and the
-- collision flag a part gets as it becomes a limb. Every rig lives unless it says otherwise.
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
	local c = V((i % 10) * 32, 32, math.floor(i / 10) * 32)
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


local LIVING = { living = true }
local function flags(c, f, parts)
	at(f, c, "flags-" .. f, function()
		for label, p in parts() do PH.note(c.name .. "/" .. label, "collides " .. tostring(p.CanCollide) .. " in " .. tostring(p.Parent ~= nil)) end
	end)
end
-- a second part of each limb's name, unjoined, beside the living rig's own: colliding and not
for _, r15 in { false, true } do
	local names = if r15 then { "Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftHand", "RightFoot", "HumanoidRootPart" }
		else { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "HumanoidRootPart" }
	for _, name in names do
		for _, collide in { false, true } do
			try((if r15 then "r15-" else "r6-") .. name:gsub(" ", "") .. (if collide then "-on" else "-off"), { living = true, r15 = r15 }, function(c)
				local new
				at(12, c, "second", function() new = part(c, name, collide) end)
				flags(c, 16, function() return { new = new } end)
			end)
		end
	end
end
-- what decides whether a second torso or head kills
for _, name in { "Torso", "Head" } do
	local function second(label, options, fn) try("second-" .. name .. "-" .. label, options, fn) end
	second("no-neck-needed", LIVING, function(c)
		c.h.RequiresNeck = false
		at(12, c, "second", function() part(c, name, true) end)
	end)
	second("gone-same-frame", LIVING, function(c)
		at(12, c, "second", function() part(c, name, true):Destroy() end)
	end)
	second("gone-next-frame", LIVING, function(c)
		local new
		at(12, c, "second", function() new = part(c, name, true) end)
		at(13, c, "gone", function() new:Destroy() end)
	end)
	second("by-rename", LIVING, function(c)
		local new
		at(8, c, "spare", function() new = part(c, "Spare", false) end)
		at(12, c, "renamed", function() new.Name = name end)
	end)
	second("first-named-back", LIVING, function(c)
		at(12, c, "second", function()
			part(c, name, true)
			local old = c.model:FindFirstChild(name)
			old.Name = "Spare"
			old.Name = name
		end)
	end)
	second("not-a-part", LIVING, function(c)
		at(12, c, "second", function()
			local m = Instance.new("Model")
			m.Name, m.Parent = name, c.model
		end)
	end)
	second("nested", LIVING, function(c)
		at(12, c, "second", function()
			local m = Instance.new("Model")
			m.Parent = c.model
			part(c, name, true, nil, m)
		end)
	end)
	second("welded-to-first", LIVING, function(c)
		at(12, c, "second", function()
			local old = c.model:FindFirstChild(name)
			weld(old, part(c, name, true, { Anchored = false, CFrame = old.CFrame }))
		end)
	end)
	second("necked", LIVING, function(c)
		at(12, c, "second", function()
			local other = if name == "Torso" then c.head else c.model.Torso
			weld(other, part(c, name, true, { Anchored = false, CFrame = c.model:FindFirstChild(name).CFrame }))
		end)
	end)
	second("necked-before", LIVING, function(c)
		at(12, c, "second", function()
			local other = if name == "Torso" then c.head else c.model.Torso
			local new = part(c, "Spare", true, { Anchored = false, CFrame = c.model:FindFirstChild(name).CFrame }, workspace)
			weld(other, new)
			new.Name = name
			new.Parent = c.model
		end)
	end)
	second("before-humanoid", LIVING, function(c)
		at(8, c, "humanoid-out", function() c.h.Parent = nil end)
		at(10, c, "second", function() part(c, name, true) end)
		at(12, c, "humanoid-in", function() c.h.Parent = c.model end)
	end)
	second("first-parent-order", LIVING, function(c)
		at(8, c, "humanoid-out", function() c.h.Parent = nil end)
		at(10, c, "second", function()
			part(c, name, true)
			local old = c.model:FindFirstChild(name)
			old.Parent = nil
			old.Parent = c.model
		end)
		at(12, c, "humanoid-in", function() c.h.Parent = c.model end)
	end)
	second("model-back", LIVING, function(c)
		at(8, c, "model-out", function() c.model.Parent = nil end)
		at(10, c, "second", function() part(c, name, true) end)
		at(12, c, "model-in", function() c.model.Parent = workspace end)
	end)
end
-- the newest goes: which of the two others is the head then
try("three-heads", {}, function(c)
	local two, three
	at(8, c, "two-three", function() two = part(c, "Head", true) three = part(c, "Head", true) end)
	at(12, c, "all-false", function() c.head.CanCollide, two.CanCollide, three.CanCollide = false, false, false end)
	at(16, c, "newest-gone", function() three:Destroy() end)
	flags(c, 19, function() return { one = c.head, two = two } end)
end)
try("three-heads-middle-back", {}, function(c)
	local two, three
	at(8, c, "two-three", function()
		two = part(c, "Head", true)
		three = part(c, "Head", true)
		c.head.Parent = workspace
		c.head.Parent = c.model
	end)
	at(12, c, "all-false", function() c.head.CanCollide, two.CanCollide, three.CanCollide = false, false, false end)
	at(16, c, "newest-gone", function() c.head.Name = "Spare" end)
	flags(c, 19, function() return { two = two, three = three } end)
end)
-- the flag a limb's name gives, in other states and when the old limb comes back
try("limb-in-seat-state", LIVING, function(c)
	local arm, torso
	at(8, c, "platform", function() c.h.PlatformStand = true end)
	at(12, c, "limbs", function() arm, torso = part(c, "Left Arm", true), part(c, "Torso", false) end)
	flags(c, 13, function() return { arm = arm, torso = torso } end)
end)
try("limb-in-ragdoll", LIVING, function(c)
	local arm, torso
	c.h:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
	at(8, c, "ragdoll", function() c.h:ChangeState(Enum.HumanoidStateType.Ragdoll) end)
	at(12, c, "limbs", function() arm, torso = part(c, "Left Arm", false), part(c, "Torso", false) end)
	flags(c, 13, function() return { arm = arm, torso = torso } end)
end)
try("limb-evaluate-off", LIVING, function(c)
	local arm, torso
	at(8, c, "off", function() c.h.EvaluateStateMachine = false end)
	at(12, c, "limbs", function() arm, torso = part(c, "Left Arm", true), part(c, "Torso", false) end)
	flags(c, 13, function() return { arm = arm, torso = torso } end)
end)
try("limb-renamed-back", LIVING, function(c)
	local arm
	at(8, c, "true", function() arm = c.model["Left Arm"] arm.CanCollide = true end)
	at(12, c, "renamed", function() arm.Name = "Spare" arm.Name = "Left Arm" end)
	flags(c, 13, function() return { arm = arm } end)
end)
try("limb-parent-back", LIVING, function(c)
	local arm
	at(8, c, "true", function() arm = c.model["Left Arm"] arm.CanCollide = true end)
	at(12, c, "parent-back", function() arm.Parent = workspace arm.Parent = c.model end)
	flags(c, 13, function() return { arm = arm } end)
end)
try("limb-outside-world", LIVING, function(c)
	local arm
	at(8, c, "out", function() c.model.Parent = nil end)
	at(10, c, "arm", function() arm = part(c, "Left Arm", true) end)
	flags(c, 11, function() return { arm = arm } end)
	at(12, c, "in", function() c.model.Parent = workspace end)
	flags(c, 16, function() return { arm = arm } end)
end)
try("limb-humanoid-in", LIVING, function(c)
	local arm
	at(8, c, "out", function() c.h.Parent = nil arm = c.model["Left Arm"] arm.CanCollide = true end)
	at(12, c, "in", function() c.h.Parent = c.model end)
	flags(c, 13, function() return { arm = arm } end)
	flags(c, 16, function() return { arm = arm } end)
end)
try("limb-r15-name-in-r6", LIVING, function(c)
	local hand
	at(12, c, "limb", function() hand = part(c, "LeftHand", true) end)
	flags(c, 13, function() return { hand = hand } end)
end)

for _, phase in { "PreAnimation", "PreSimulation", "PostSimulation", "Heartbeat" } do
	PH.watch(rs[phase], "phase", function() look(phase) return phase end)
end
PH.trace(cases[1].root, "root")
PH.run(30)
