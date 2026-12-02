-- physics: frames=56 context=server tags=humanoid,death,collision studio-version=0.747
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

local function floorAt(name, center, size, material)
	return PH.part({ Name = name, Anchored = true, Size = size, Position = center,
		Material = material or Enum.Material.Concrete, TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth })
end

local rs = game:GetService("RunService")
local physics = game:GetService("PhysicsService")
local server = rs:IsServer()
local groups = {}
-- Each witness can strike exactly one original limb, including a root coincident with the torso.
local grouped = pcall(function()
	for i = 1, 16 do
		local group = "HumanoidSample" .. i
		if not physics:IsCollisionGroupRegistered(group) then physics:RegisterCollisionGroup(group) end
		for j, other in groups do physics:CollisionGroupSetCollidable(group, other, i == j) end
		physics:CollisionGroupSetCollidable(group, group, true)
		groups[i] = group
	end
end)
PH.note("filter", if grouped then "groups" else "constraints")
local function ignore(a, b)
	local joint = Instance.new("NoCollisionConstraint")
	joint.Part0, joint.Part1, joint.Parent = a, b, a
end
local rigs = {}
local function sample(t, stage)
	local mask, connected = {}, {}
	for _, p in t.parts do
		table.insert(mask, if p.CanCollide then "1" else "0")
		table.insert(connected, if p.AssemblyRootPart == t.root.AssemblyRootPart then "1" else "0")
	end
	local motors = 0
	for _, v in t.model:GetDescendants() do if v:IsA("Motor6D") and v.Part0 and v.Part1 then motors += 1 end end
	PH.note(t.name .. "-" .. stage, table.concat(mask) .. " / " .. table.concat(connected) .. " / " .. motors
		.. " / " .. (if t.h.Parent then t.h:GetState().Name .. " " .. t.h.Health else "removed"))
end
for _, fifteen in { false, true } do
	for _, mode in { "break", "keep", "ragdoll", "request" } do
		if fifteen and mode == "request" then continue end
		for _, order in { "destroy-first", "write-first" } do
			local name = (if fifteen then "r15" else "r6") .. "-" .. mode .. "-" .. order
			local c = V((#rigs % 5) * 32, 32, math.floor(#rigs / 5) * 32)
			floorAt("Floor", c - V(0, 0.5, 0), V(25, 1, 25))
			local h, root, model = makeRig(name, c + V(0, 3, 0), fifteen, {
				HipHeight = if fifteen then 2 else 0, AutomaticScalingEnabled = false, BreakJointsOnDeath = mode ~= "keep",
			})
			if mode == "ragdoll" then h:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false) end
			local t = { h=h, root=root, model=model, name=name, mode=mode, order=order, parts={}, pucks={}, directions={} }
			for _, p in model:GetChildren() do if p:IsA("BasePart") then table.insert(t.parts, p) end end
			table.sort(t.parts, function(a, b) return a.Name < b.Name end)
			local names = {}
			for i, p in t.parts do
				table.insert(names, p.Name)
				PH.watch(p:GetPropertyChangedSignal("CanCollide"), name .. "-collision-changed", function()
					return p.Name .. " " .. tostring(p.CanCollide)
				end)
				local puck = PH.part({ Name="Witness", Size=V(0.12, 0.12, 0.12), Anchored=true, CanCollide=true,
					CanTouch=false, Position=c + V(i * 0.25, 18, 8),
					CustomPhysicalProperties=PhysicalProperties.new(0.05, 0, 0, 100, 100) })
				if grouped then puck.CollisionGroup = groups[i]
				else
					for j, other in t.parts do if j ~= i then ignore(puck, other) end end
					for _, other in t.pucks do ignore(puck, other) end
				end
				t.pucks[i] = puck
			end
			PH.note(name .. "-order", table.concat(names, "|"))
			sample(t, "created")
			PH.trace(root, name)
			PH.watch(h.StateChanged, name .. "-state")
			PH.watch(h.Died, name .. "-died")
			table.insert(rigs, t)
			rs.Heartbeat:Wait()
		end
	end
end
local function writeAll(t, value)
	for _, p in t.parts do p.CanCollide = value end
end
local function launch(t, title)
	for i, p in t.parts do
		p.AssemblyLinearVelocity, p.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		local puck, aim = t.pucks[i], p.CFrame.LookVector
		t.directions[i] = aim
		puck.CFrame = CFrame.new(p.Position - aim * (p.Size.Z / 2 + 0.35))
		puck.Anchored = false
		if server then puck:SetNetworkOwner(nil) end
		puck.AssemblyLinearVelocity, puck.AssemblyAngularVelocity = aim * 24, Vector3.zero
	end
	sample(t, title .. "-launch")
end
local function finish(t, title)
	local distances, speeds = {}, {}
	for i, p in t.parts do
		local puck, aim = t.pucks[i], t.directions[i]
		table.insert(distances, string.format("%.6f", (puck.Position - p.Position):Dot(aim)))
		table.insert(speeds, string.format("%.6f", (puck.AssemblyLinearVelocity - p.AssemblyLinearVelocity):Dot(aim)))
		puck.Anchored = true
		puck.CFrame = CFrame.new(p.Position + V(0, 12, 8))
	end
	PH.note(t.name .. "-" .. title .. "-motion", table.concat(distances, " ") .. " / " .. table.concat(speeds, " "))
	sample(t, title .. "-finish")
end
PH.at(3, function() for _, t in rigs do sample(t, "living") end end)
PH.at(5, function()
	for _, t in rigs do
		if t.mode == "ragdoll" then t.h:ChangeState(Enum.HumanoidStateType.Ragdoll)
		elseif t.mode == "request" then t.h:ChangeState(Enum.HumanoidStateType.Dead)
		else t.h.Health = 0 end
		sample(t, "state-inline")
	end
end)
for _, f in { 6, 8, 10 } do
	PH.at(f, function() for _, t in rigs do sample(t, "after-state-" .. f) end end)
end
local gravity = workspace.Gravity
PH.at(11, function()
	workspace.Gravity = 0
	for _, t in rigs do
		t.model:PivotTo(t.model:GetPivot() + V(0, 35, 0))
		for i, p in t.parts do
			if grouped then p.CollisionGroup = groups[i] end
			p.AssemblyLinearVelocity, p.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		end
		sample(t, "isolate")
	end
end)
for _, stage in { { 13, "natural" }, { 22, "first" }, { 31, "second" }, { 40, "false" }, { 49, "true" } } do
	local first, title = stage[1], stage[2]
	if title ~= "natural" then
		PH.at(first - 1, function()
			for _, t in rigs do
				if title == "first" then
					if t.order == "destroy-first" then t.h:Destroy() else writeAll(t, false) end
				elseif title == "second" then
					if t.order == "destroy-first" then writeAll(t, false) else t.h:Destroy() end
				else writeAll(t, title == "true") end
				sample(t, title .. "-inline")
			end
		end)
	end
	PH.at(first, function() for _, t in rigs do launch(t, title) end end)
	PH.at(first + 6, function() for _, t in rigs do finish(t, title) end end)
end
PH.watch(rs.PostSimulation, "dt")
PH.run(56)
workspace.Gravity = gravity
