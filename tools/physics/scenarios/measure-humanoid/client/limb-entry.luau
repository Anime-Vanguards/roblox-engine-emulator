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


-- The collision flags a rig's limbs get as it comes into the world, whole or part by part, first or again, and which of two parts of a
-- name is the limb then.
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

-- one character per limb, in the order of these names: 1 collides
local ORDER = {
	[false] = { "HumanoidRootPart", "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" },
	[true] = { "HumanoidRootPart", "Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot" },
}
local function mask(model, r15)
	local out = {}
	for _, name in ORDER[r15 == true] do
		for _, p in model:GetChildren() do
			if p.Name == name then table.insert(out, if p.CanCollide then "1" else "0") end
		end
	end
	return table.concat(out)
end
local slot = 0
local function bare(name, r15)
	slot += 1
	local c = V((slot % 10) * 32, 132, math.floor(slot / 10) * 32)
	PH.part({ Name = "Floor", Anchored = true, Size = V(25, 1, 25), Position = c - V(0, 0.5, 0) })
	local h, root, model = makeRig(name, c + V(0, 3, 0), r15, { HipHeight = if r15 then 2 else 0, AutomaticScalingEnabled = false })
	model.Parent = nil
	return h, model, c
end
local function flip(model)
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then p.CanCollide = not p.CanCollide end
	end
end
local function entry(name, r15, fn)
	PH.at(6, function()
		local h, model = bare(name, r15)
		-- (a copy that was never in the world)
		local copy = model:Clone()
		model:Destroy()
		flip(copy)
		PH.note(name, "outside " .. mask(copy, r15))
		fn(copy, copy:FindFirstChildOfClass("Humanoid"), function(what) PH.note(name, what .. " " .. mask(copy, r15)) end)
		for _, f in { 7, 8, 12 } do PH.at(f, function() PH.note(name, "f" .. f .. " " .. mask(copy, r15)) end) end
	end)
end
for _, r15 in { false, true } do
	local tag = if r15 then "r15-" else "r6-"
	entry(tag .. "whole", r15, function(m, _, say) m.Parent = workspace say("inline") end)
	entry(tag .. "humanoid-last", r15, function(m, h, say) h.Parent = nil m.Parent = workspace say("inline") h.Parent = m say("humanoid") end)
	entry(tag .. "in-a-folder", r15, function(m, _, say)
		local f = Instance.new("Folder")
		m.Parent = f
		f.Parent = workspace
		say("inline")
	end)
	entry(tag .. "evaluate-off", r15, function(m, h, say) h.EvaluateStateMachine = false m.Parent = workspace say("inline") end)
	entry(tag .. "platform", r15, function(m, h, say) h.PlatformStand = true m.Parent = workspace say("inline") end)
	entry(tag .. "health-0", r15, function(m, h, say) h.Health = 0 m.Parent = workspace say("inline") end)
	entry(tag .. "rig-type-written", r15, function(m, h, say)
		h.RigType = if r15 then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15
		m.Parent = workspace
		say("inline")
		h.RigType = if r15 then Enum.HumanoidRigType.R15 else Enum.HumanoidRigType.R6
		say("written")
	end)
	entry(tag .. "world-model", r15, function(m, _, say)
		local w = Instance.new("WorldModel")
		w.Parent = workspace
		m.Parent = w
		say("inline")
	end)
end
-- two heads as the rig comes in: the death tells which is the limb
for _, how in { "whole", "humanoid-last", "again", "moved-within" } do
	try("entry-heads-" .. how, LIVING, function(c)
		local second
		at(6, c, "in", function()
			if how == "humanoid-last" then
				c.h.Parent = nil
				second = part(c, "Head", true)
				c.h.Parent = c.model
			elseif how == "moved-within" then
				second = part(c, "Head", true)
				local f = Instance.new("Folder")
				f.Parent = workspace
				c.model.Parent = f
			else
				c.model.Parent = nil
				second = part(c, "Head", true)
				if how == "whole" then c.model.Name ..= "!" end
				c.model.Parent = workspace
			end
		end)
		at(12, c, "health-0", function() c.h.Health = 0 end)
		at(16, c, "both-false", function() c.head.CanCollide, second.CanCollide = false, false end)
		flags(c, 19, function() return { first = c.head, second = second } end)
	end)
end
-- RequiresNeck and the corpse's head
local function needless(name, options, fn)
	try("neck-" .. name, options, function(c)
		fn(c)
		at(16, c, "false", function() c.head.CanCollide = false end)
		flags(c, 19, function() return { head = c.head } end)
	end)
end
needless("needed", LIVING, function(c) at(12, c, "health-0", function() c.h.Health = 0 end) end)
needless("not-needed", LIVING, function(c)
	c.h.RequiresNeck = false
	at(12, c, "health-0", function() c.h.Health = 0 end)
end)
needless("off-after-death", {}, function(c) at(12, c, "off", function() c.h.RequiresNeck = false end) end)
needless("off-then-on", LIVING, function(c)
	c.h.RequiresNeck = false
	at(8, c, "health-0", function() c.h.Health = 0 end)
	at(12, c, "on", function() c.h.RequiresNeck = true end)
end)
needless("not-needed-joint-after", LIVING, function(c)
	c.h.RequiresNeck = false
	at(8, c, "health-0", function() c.h.Health = 0 end)
	at(12, c, "weld", function() c.w = weld(c.model.Torso, c.model["Left Arm"]) end)
	at(14, c, "weld-seen", function() PH.note(c.name, "weld in " .. tostring(c.w.Parent ~= nil)) end)
end)
needless("second-head-not-needed", {}, function(c)
	c.h.RequiresNeck = false
	at(12, c, "second", function() part(c, "Head", false) end)
end)

for _, phase in { "PreAnimation", "PreSimulation", "PostSimulation", "Heartbeat" } do
	PH.watch(rs[phase], "phase", function() look(phase) return phase end)
end
PH.trace(cases[1].root, "root")
PH.run(30)
