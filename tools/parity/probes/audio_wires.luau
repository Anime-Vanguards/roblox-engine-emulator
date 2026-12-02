-- The audio graph's wires (E15): one transition a case on fresh instances (an AudioPlayer A, B, AudioFaders F, G, an
-- AudioDeviceOutput O, an AudioAnalyzer X, wires W and V), every WiringChanged and wire Changed it fires in order with the frame
-- each fired in (counted from the write), and Connected and the ends' GetConnectedWires right after it and three frames on. A
-- client's GetConnectedWires order is not fixed between runs: the lists are sorted.
P.sync()
local Count = P.frames()
local Cases = {}
local function Case(Name, Setup, Action)
	table.insert(Cases, { Name, Setup, Action })
end
local function Run(Name, Setup, Action)
	local Labels = {}
	local Root = Instance.new("Folder")
	Root.Name = "Case"
	local Box = Instance.new("Folder")
	Box.Name = "Box"
	local K = {
		Root = Root,
		Box = Box,
		A = Instance.new("AudioPlayer"),
		B = Instance.new("AudioPlayer"),
		F = Instance.new("AudioFader"),
		G = Instance.new("AudioFader"),
		O = Instance.new("AudioDeviceOutput"),
		X = Instance.new("AudioAnalyzer"),
		Part = Instance.new("Part"),
		W = Instance.new("Wire"),
		V = Instance.new("Wire"),
	}
	for Key, Value in K do
		Labels[Value] = Key
		Value.Name = Key
	end
	for _, Key in { "A", "B", "F", "G", "O", "X", "Part" } do
		K[Key].Parent = Root
	end
	local function L(Value)
		if Value == nil then
			return "nil"
		end
		return Labels[Value] or (if typeof(Value) == "Instance" then Value.ClassName else tostring(Value))
	end
	Setup(K)
	Root.Parent = workspace
	Box.Parent = workspace
	task.wait()
	task.wait()
	local Start = Count()
	local Log = {}
	local Connections = {}
	for _, Key in { "W", "V" } do
		table.insert(Connections, K[Key].Changed:Connect(function(Property)
			local Value = K[Key][Property]
			table.insert(Log, `{Count() - Start}:{Key}.{Property}={if typeof(Value) == "Instance" then L(Value) else tostring(Value)}`)
		end))
	end
	for _, Key in { "A", "B", "F", "G", "O", "X" } do
		table.insert(Connections, K[Key].WiringChanged:Connect(function(Connected, Pin, Wire, Other)
			table.insert(Log, `{Count() - Start}:{Key}.WC({Connected},{Pin},{L(Wire)},{L(Other)})`)
		end))
		table.insert(Connections, K[Key].Changed:Connect(function(Property)
			if Property ~= "Parent" then
				table.insert(Log, `{Count() - Start}:{Key}.{Property}`)
			end
		end))
	end
	local Ok, Problem = pcall(Action, K)
	local function Wires(Object, Pin)
		local Parts = {}
		for _, Wire in Object:GetConnectedWires(Pin) do
			table.insert(Parts, L(Wire))
		end
		table.sort(Parts)
		return table.concat(Parts, ",")
	end
	local Now = `W={K.W.Connected} V={K.V.Connected} src={L(K.W.SourceInstance)} tgt={L(K.W.TargetInstance)}`
	local NowWires = `A.Out[{Wires(K.A, "Output")}] F.In[{Wires(K.F, "Input")}] F.Out[{Wires(K.F, "Output")}] G.In[{Wires(K.G, "Input")}] O.In[{Wires(K.O, "Input")}]`
	task.wait()
	task.wait()
	task.wait()
	print(`{Name}{if Ok then "" else " ERROR " .. P.err(Problem)}`)
	print(`  now {Now} {NowWires}`)
	print(`  log {table.concat(Log, " ")}`)
	print(`  after W={K.W.Connected} V={K.V.Connected} A.Out[{Wires(K.A, "Output")}] F.In[{Wires(K.F, "Input")}] F.Out[{Wires(K.F, "Output")}] G.In[{Wires(K.G, "Input")}] O.In[{Wires(K.O, "Input")}]`)
	for _, Connection in Connections do
		Connection:Disconnect()
	end
	Root:Destroy()
	Box:Destroy()
	K.W:Destroy()
	K.V:Destroy()
end
local function In(K, Wire, Source, Target)
	Wire.SourceInstance = Source
	Wire.TargetInstance = Target
	Wire.Parent = K.Box
end
-- writes on a wire in the DataModel
Case("src nil->A (tgt nil)", function(K) K.W.Parent = K.Box end, function(K) K.W.SourceInstance = K.A end)
Case("tgt nil->F (src nil)", function(K) K.W.Parent = K.Box end, function(K) K.W.TargetInstance = K.F end)
Case("src nil->A (tgt F): connects", function(K) In(K, K.W, nil, K.F) end, function(K) K.W.SourceInstance = K.A end)
Case("tgt nil->F (src A): connects", function(K) In(K, K.W, K.A, nil) end, function(K) K.W.TargetInstance = K.F end)
Case("src A->nil (tgt F): breaks", function(K) In(K, K.W, K.A, K.F) end, function(K) K.W.SourceInstance = nil end)
Case("tgt F->nil (src A): breaks", function(K) In(K, K.W, K.A, K.F) end, function(K) K.W.TargetInstance = nil end)
Case("src A->B (tgt F): moves", function(K) In(K, K.W, K.A, K.F) end, function(K) K.W.SourceInstance = K.B end)
Case("tgt F->G (src A): moves", function(K) In(K, K.W, K.A, K.F) end, function(K) K.W.TargetInstance = K.G end)
Case("src Part", function(K) In(K, K.W, nil, K.F) end, function(K)
	K.W.SourceInstance = K.Part
	print("  read src", K.W.SourceInstance)
end)
Case("tgt Part", function(K) In(K, K.W, K.A, nil) end, function(K)
	K.W.TargetInstance = K.Part
	print("  read tgt", K.W.TargetInstance)
end)
Case("src Part over A", function(K) In(K, K.W, K.A, K.F) end, function(K)
	K.W.SourceInstance = K.Part
	print("  read src", K.W.SourceInstance)
end)
Case("src O (no out pin), tgt F", function(K) In(K, K.W, nil, K.F) end, function(K) K.W.SourceInstance = K.O end)
Case("tgt A (no in pin), src B", function(K) In(K, K.W, K.B, nil) end, function(K) K.W.TargetInstance = K.A end)
Case("src F->F loop", function(K) In(K, K.W, nil, K.F) end, function(K) K.W.SourceInstance = K.F end)
Case("srcname bogus (connected)", function(K) In(K, K.W, K.A, K.F) end, function(K) K.W.SourceName = "Bogus" end)
Case("srcname bogus (unconnected, tgt nil)", function(K) In(K, K.W, K.A, nil) end, function(K) K.W.SourceName = "Bogus" end)
Case("tgtname bogus (connected)", function(K) In(K, K.W, K.A, K.F) end, function(K) K.W.TargetName = "Bogus" end)
Case("tgtname back (fix)", function(K)
	K.W.TargetName = "Bogus"
	In(K, K.W, K.A, K.F)
end, function(K) K.W.TargetName = "Input" end)
Case("same value written", function(K) In(K, K.W, K.A, K.F) end, function(K)
	K.W.SourceInstance = K.A
	K.W.SourceName = "Output"
end)
Case("srcname case", function(K) In(K, K.W, K.A, K.F) end, function(K) K.W.SourceName = "output" end)
-- duplicates
Case("dup: V A->F after W", function(K) In(K, K.W, K.A, K.F) end, function(K) In(K, K.V, K.A, K.F) end)
Case("fan: A->F and A->G", function(K) In(K, K.W, K.A, K.F) end, function(K) In(K, K.V, K.A, K.G) end)
Case("fan in: A->F and B->F", function(K) In(K, K.W, K.A, K.F) end, function(K) In(K, K.V, K.B, K.F) end)
Case("cycle F->G, G->F", function(K) In(K, K.W, K.F, K.G) end, function(K) In(K, K.V, K.G, K.F) end)
-- DataModel membership
Case("wire enters DM (ends in)", function(K)
	K.W.SourceInstance = K.A
	K.W.TargetInstance = K.F
end, function(K) K.W.Parent = K.Box end)
Case("wire leaves DM", function(K) In(K, K.W, K.A, K.F) end, function(K) K.W.Parent = nil end)
Case("wire destroyed", function(K) In(K, K.W, K.A, K.F) end, function(K) K.W:Destroy() end)
Case("wire into a parentless folder", function(K) In(K, K.W, K.A, K.F) end, function(K)
	local Loose = Instance.new("Folder")
	K.W.Parent = Loose
end)
Case("source leaves DM", function(K) In(K, K.W, K.A, K.F) end, function(K) K.A.Parent = nil end)
Case("target leaves DM", function(K) In(K, K.W, K.A, K.F) end, function(K) K.F.Parent = nil end)
Case("target destroyed", function(K) In(K, K.W, K.A, K.F) end, function(K) K.F:Destroy() end)
Case("target leaves and returns", function(K) In(K, K.W, K.A, K.F) end, function(K)
	K.F.Parent = nil
	K.F.Parent = K.Root
end)
Case("target leaves, returns next frame", function(K) In(K, K.W, K.A, K.F) end, function(K)
	K.F.Parent = nil
	task.wait()
	K.F.Parent = K.Root
end)
Case("target leaves, wire rewritten to G", function(K) In(K, K.W, K.A, K.F) end, function(K)
	K.F.Parent = nil
	task.wait()
	K.W.TargetInstance = K.G
end)
Case("all in a parentless folder", function(K) end, function(K)
	local Loose = Instance.new("Folder")
	K.A.Parent = Loose
	K.F.Parent = Loose
	K.W.SourceInstance = K.A
	K.W.TargetInstance = K.F
	K.W.Parent = Loose
	print("  parentless folder", K.W.Connected)
	task.wait()
	print("  parentless folder next", K.W.Connected)
	Loose.Parent = K.Box
end)
Case("ends in other services", function(K) end, function(K)
	K.A.Parent = game:GetService("ReplicatedStorage")
	K.F.Parent = game:GetService("SoundService")
	K.W.SourceInstance = K.A
	K.W.TargetInstance = K.F
	K.W.Parent = game:GetService("Lighting")
	print("  services", K.W.Connected)
	K.A.Parent = K.Root
	K.F.Parent = K.Root
end)
Case("parentless wire, ends in DM", function(K) end, function(K)
	K.W.SourceInstance = K.A
	K.W.TargetInstance = K.F
end)
Case("parentless wire, src write twice", function(K) end, function(K)
	K.W.SourceInstance = K.A
	K.W.SourceInstance = K.B
end)
Case("parentless wire, name write", function(K) end, function(K)
	K.W.SourceName = "x"
end)
Case("wire clone of a connected wire", function(K) In(K, K.W, K.A, K.F) end, function(K)
	local Copy = K.W:Clone()
	print("  clone", Copy.Connected, Copy.SourceInstance == K.A)
	Copy.Parent = K.Box
	task.wait()
	print("  clone in", Copy.Connected)
	Copy:Destroy()
end)
Case("folder of ends+wire leaves DM", function(K) end, function(K)
	local Sub = Instance.new("Folder")
	K.A.Parent = Sub
	K.F.Parent = Sub
	K.W.SourceInstance = K.A
	K.W.TargetInstance = K.F
	K.W.Parent = Sub
	Sub.Parent = K.Box
	task.wait()
	print("  sub in", K.W.Connected)
	Sub.Parent = nil
end)
Case("folder of ends+wire destroyed", function(K) end, function(K)
	local Sub = Instance.new("Folder")
	K.A.Parent = Sub
	K.F.Parent = Sub
	K.W.SourceInstance = K.A
	K.W.TargetInstance = K.F
	K.W.Parent = Sub
	Sub.Parent = K.Box
	task.wait()
	Sub:Destroy()
end)
Case("analyzer tap and output", function(K) In(K, K.W, K.A, K.O) end, function(K) In(K, K.V, K.A, K.X) end)
for _, Entry in Cases do
	Run(Entry[1], Entry[2], Entry[3])
end
