-- The horizontal and vertical clocks belong to the same unforced assembly.
local function startBirthWitness(PH, frames, birthOnly, replayHeight, writeBodies)
	local rs = game:GetService("RunService")
	local function gameTime()
		return string.format("%.17g", workspace.DistributedGameTime)
	end
	local sceneTime = gameTime()
	local history = if writeBodies then bodyHistory(writeBodies) else nil
	local part = Instance.new("Part")
	part.Name = "__PhysicsBirthWitness"
	part.Size = Vector3.one
	part.Transparency = 1
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	-- Leave enough fall distance without spending position precision at short horizons.
	local fallDistance = math.max(workspace.Gravity, 196.2) * (frames / 60) ^ 2
	local height = replayHeight or math.max(32, workspace.FallenPartsDestroyHeight + 128 + fallDistance)
	part.Position = Vector3.new(0, height, 16384)
	part.Parent = workspace
	if rs:IsServer() then pcall(function() part:SetNetworkOwner(nil) end) end
	part.AssemblyLinearVelocity = Vector3.new(15, 0, 0)
	local function state()
		local p, v = part.Position, part.AssemblyLinearVelocity
		return { p = {p.X, p.Y, p.Z}, v = {v.X, v.Y, v.Z}, g = workspace.Gravity,
			distributedGameTime = gameTime() }
	end
	local creations = { strings = {}, times = {}, rows = {} }
	local observed = { version = 2, sampleFormat = 2, signal = "Heartbeat", born = state(), sceneDgt = sceneTime, creations = creations }
	local stringIds, timeIds, ids, nextId = {}, {}, {}, 0
	local function intern(values, index, value)
		if not index[value] then
			table.insert(values, value)
			index[value] = #values
		end
		return index[value]
	end
	local function record(body, kind, when)
		if body == part or not body:IsA("BasePart") then return end
		local id = ids[body]
		if not id then
			nextId += 1
			id = nextId
			ids[body] = id
			if history then history.track(id, body) end
		end
		table.insert(creations.rows, { id, kind, PH.frame(), intern(creations.times, timeIds, when),
			intern(creations.strings, stringIds, body.ClassName), intern(creations.strings, stringIds, body.Name) })
	end
	-- Constructor readings are synchronous with the script. Workspace entries
	-- also cover cloned descendants, replication and subsequent reparenting.
	local entry = workspace.DescendantAdded:Connect(function(body) record(body, 3, gameTime()) end)
	local originalPart, originalRun = PH.part, PH.run
	if history then
		PH.run = function(...)
			PH.at(0, function() history.sample(0) end)
			return originalRun(...)
		end
	end
	PH.part = function(...)
		local when = gameTime()
		local body = originalPart(...)
		record(body, 1, when)
		return body
	end
	local constructors = setmetatable({ new = function(...)
		local when = gameTime()
		local object = Instance.new(...)
		record(object, 2, when)
		return object
	end }, { __index = Instance })
	local elapsedPosts, preGravity = 0, nil
	local samples = table.create(frames)
	local pre, post
	local function close()
		if not part then return end
		entry:Disconnect()
		PH.part, PH.run = originalPart, originalRun
		if pre then pre:Disconnect() end
		if post then post:Disconnect() end
		part:Destroy()
		part = nil
	end
	PH.at(0, function()
		observed.setupPosts = elapsedPosts
		observed.ph0 = state()
	end)
	pre = rs.PreSimulation:Connect(function()
		if observed.ph0 then preGravity = workspace.Gravity end
	end)
	post = rs.PostSimulation:Connect(function(dt)
		elapsedPosts += 1
		if observed.ph0 and preGravity ~= nil then
			local frame = PH.frame()
			if frame < 1 or frame > frames then return end
			local p, v = part.Position, part.AssemblyLinearVelocity
			samples[frame] = string.format("%.17g,%.17g,%.17g,%.17g,%.17g,%.17g,%.17g,%.17g,%.17g,%.17g,%d",
				p.X, p.Y, p.Z, v.X, v.Y, v.Z, preGravity, workspace.Gravity, dt, workspace.DistributedGameTime,
				if part.Parent == workspace then 1 else 0)
			if frame == 1 then
				observed.ph1, observed.preGravity, observed.dt = state(), preGravity, dt
				if birthOnly then close() return end
			end
			if frame == frames then
				observed.samples = table.concat(samples, " ")
				pre:Disconnect()
				post:Disconnect()
			end
		end
	end)
	local function sampleBodies(frame)
		if not history then return end
		history.sample(frame)
		if frame == frames then observed.bodyStates = history.finish() end
	end
	return observed, close, constructors, sampleBodies
end
