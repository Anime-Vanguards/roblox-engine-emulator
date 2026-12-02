-- A body created in the scenario's Heartbeat continuation measures how far its
-- own first physics step advances. It is removed at PH1, before later samples.
local function startBirthWitness(PH)
	local rs = game:GetService("RunService")
	local part = Instance.new("Part")
	part.Name = "__PhysicsBirthWitness"
	part.Size = Vector3.one
	part.Transparency = 1
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Position = Vector3.new(0, 1024, 16384)
	part.Parent = workspace
	if rs:IsServer() then pcall(function() part:SetNetworkOwner(nil) end) end
	part.AssemblyLinearVelocity = Vector3.new(15, 0, 0)
	local function state()
		local p, v = part.Position, part.AssemblyLinearVelocity
		return { p = {p.X, p.Y, p.Z}, v = {v.X, v.Y, v.Z}, g = workspace.Gravity }
	end
	local observed = { version = 1, signal = "Heartbeat", born = state() }
	local elapsedPosts = 0
	local pre, post
	local function close()
		if not part then return end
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
		if observed.ph0 then observed.preGravity = workspace.Gravity end
	end)
	post = rs.PostSimulation:Connect(function(dt)
		elapsedPosts += 1
		if observed.ph0 and observed.preGravity ~= nil then
			observed.ph1 = state()
			observed.dt = dt
			close()
		end
	end)
	return observed, close
end
