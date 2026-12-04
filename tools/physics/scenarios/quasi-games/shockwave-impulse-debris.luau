-- physics: frames=190 context=client tags=quasi-games,debris,impulse,angular-impulse,overlap,shrink,client
-- Eight 2-3 stud blocks spawn overlapping at one point on the client and are launched with ApplyImpulse (mass x (reach / 0.5 s + half the airtime's gravity)) and ApplyAngularImpulse, land, and shrink away after 2-3 s.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(200, 1, 200), CFrame = CFrame.new(0, -0.5, 0), Anchored = true })
local origin = V(0, 1, 0)
local airtime = 0.5
local debris = {}
PH.at(10, function()
	do
		local part = Instance.new("Part")
		part.Name = "Debris1"
		part.Material = Enum.Material.Slate
		part.Anchored = false
		part.CanCollide = true
		part.CFrame = CFrame.new(origin)
		part.Size = V(2.2015, 1.4548, 2.1267)
		part.Parent = workspace
		local goal = origin + V(0.9912, -0.5155, -0.7221).Unit * 20.8709
		part:ApplyImpulse(part.AssemblyMass * ((goal - origin) / airtime + V(0, workspace.Gravity * airtime * 0.5, 0)))
		part:ApplyAngularImpulse(part.AssemblyMass * V(0.6347, 0.4495, 0.6286) * 14.2542)
		debris[1] = part
		PH.trace(part)
	end
	do
		local part = Instance.new("Part")
		part.Name = "Debris2"
		part.Material = Enum.Material.Slate
		part.Anchored = false
		part.CanCollide = true
		part.CFrame = CFrame.new(origin)
		part.Size = V(2.1686, 1.2168, 2.4094)
		part.Parent = workspace
		local goal = origin + V(-0.5774, -0.5815, 0.8493).Unit * 16.1052
		part:ApplyImpulse(part.AssemblyMass * ((goal - origin) / airtime + V(0, workspace.Gravity * airtime * 0.5, 0)))
		part:ApplyAngularImpulse(part.AssemblyMass * V(-0.0159, 0.6165, -0.7872) * 8.3686)
		debris[2] = part
		PH.trace(part)
	end
	do
		local part = Instance.new("Part")
		part.Name = "Debris3"
		part.Material = Enum.Material.Slate
		part.Anchored = false
		part.CanCollide = true
		part.CFrame = CFrame.new(origin)
		part.Size = V(2.7751, 1.8823, 2.4801)
		part.Parent = workspace
		local goal = origin + V(-0.0355, -0.2946, 0.2287).Unit * 17.5095
		part:ApplyImpulse(part.AssemblyMass * ((goal - origin) / airtime + V(0, workspace.Gravity * airtime * 0.5, 0)))
		part:ApplyAngularImpulse(part.AssemblyMass * V(-0.7573, -0.613, 0.2253) * 8.6813)
		debris[3] = part
		PH.trace(part)
	end
	do
		local part = Instance.new("Part")
		part.Name = "Debris4"
		part.Material = Enum.Material.Slate
		part.Anchored = false
		part.CanCollide = true
		part.CFrame = CFrame.new(origin)
		part.Size = V(2.2372, 1.8239, 2.7863)
		part.Parent = workspace
		local goal = origin + V(0.1929, 0.8205, 0.4187).Unit * 18.3608
		part:ApplyImpulse(part.AssemblyMass * ((goal - origin) / airtime + V(0, workspace.Gravity * airtime * 0.5, 0)))
		part:ApplyAngularImpulse(part.AssemblyMass * V(0.7045, -0.666, -0.2452) * 7.8483)
		debris[4] = part
		PH.trace(part)
	end
	do
		local part = Instance.new("Part")
		part.Name = "Debris5"
		part.Material = Enum.Material.Slate
		part.Anchored = false
		part.CanCollide = true
		part.CFrame = CFrame.new(origin)
		part.Size = V(2.0618, 1.3748, 2.0157)
		part.Parent = workspace
		local goal = origin + V(0.0758, 0.6601, -0.0087).Unit * 15.3474
		part:ApplyImpulse(part.AssemblyMass * ((goal - origin) / airtime + V(0, workspace.Gravity * airtime * 0.5, 0)))
		part:ApplyAngularImpulse(part.AssemblyMass * V(-0.053, -0.9792, 0.1956) * 9.7974)
		debris[5] = part
		PH.trace(part)
	end
	do
		local part = Instance.new("Part")
		part.Name = "Debris6"
		part.Material = Enum.Material.Slate
		part.Anchored = false
		part.CanCollide = true
		part.CFrame = CFrame.new(origin)
		part.Size = V(2.5989, 1.1252, 2.6329)
		part.Parent = workspace
		local goal = origin + V(0.042, 0.8221, -0.6353).Unit * 17.9582
		part:ApplyImpulse(part.AssemblyMass * ((goal - origin) / airtime + V(0, workspace.Gravity * airtime * 0.5, 0)))
		part:ApplyAngularImpulse(part.AssemblyMass * V(0.2159, 0.6418, -0.7359) * 6.0852)
		debris[6] = part
		PH.trace(part)
	end
	do
		local part = Instance.new("Part")
		part.Name = "Debris7"
		part.Material = Enum.Material.Slate
		part.Anchored = false
		part.CanCollide = true
		part.CFrame = CFrame.new(origin)
		part.Size = V(2.6164, 1.9396, 2.1219)
		part.Parent = workspace
		local goal = origin + V(-0.1071, 0.4221, -0.8623).Unit * 22.8242
		part:ApplyImpulse(part.AssemblyMass * ((goal - origin) / airtime + V(0, workspace.Gravity * airtime * 0.5, 0)))
		part:ApplyAngularImpulse(part.AssemblyMass * V(-0.1917, 0.4726, -0.8602) * 7.2355)
		debris[7] = part
		PH.trace(part)
	end
	do
		local part = Instance.new("Part")
		part.Name = "Debris8"
		part.Material = Enum.Material.Slate
		part.Anchored = false
		part.CanCollide = true
		part.CFrame = CFrame.new(origin)
		part.Size = V(2.179, 1.9336, 2.6009)
		part.Parent = workspace
		local goal = origin + V(0.6284, -0.7175, 0.9716).Unit * 17.1215
		part:ApplyImpulse(part.AssemblyMass * ((goal - origin) / airtime + V(0, workspace.Gravity * airtime * 0.5, 0)))
		part:ApplyAngularImpulse(part.AssemblyMass * V(-0.622, -0.2835, 0.7299) * 5.1192)
		debris[8] = part
		PH.trace(part)
	end
end)
for k = 1, 30 do PH.at(140 + k, function() debris[1].Size = V(2.2015, 1.4548, 2.1267):Lerp(Vector3.zero, k / 30) end) end
for k = 1, 30 do PH.at(154 + k, function() debris[2].Size = V(2.1686, 1.2168, 2.4094):Lerp(Vector3.zero, k / 30) end) end
for k = 1, 30 do PH.at(170 + k, function() debris[3].Size = V(2.7751, 1.8823, 2.4801):Lerp(Vector3.zero, k / 30) end) end
for k = 1, 30 do PH.at(174 + k, function() debris[4].Size = V(2.2372, 1.8239, 2.7863):Lerp(Vector3.zero, k / 30) end) end
for k = 1, 30 do PH.at(185 + k, function() debris[5].Size = V(2.0618, 1.3748, 2.0157):Lerp(Vector3.zero, k / 30) end) end
for k = 1, 30 do PH.at(155 + k, function() debris[6].Size = V(2.5989, 1.1252, 2.6329):Lerp(Vector3.zero, k / 30) end) end
for k = 1, 30 do PH.at(177 + k, function() debris[7].Size = V(2.6164, 1.9396, 2.1219):Lerp(Vector3.zero, k / 30) end) end
for k = 1, 30 do PH.at(144 + k, function() debris[8].Size = V(2.179, 1.9336, 2.6009):Lerp(Vector3.zero, k / 30) end) end

PH.run()
