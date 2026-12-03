-- What a CFrame property stores: an Attachment's (a Bone's) CFrame written as turned frames with scaled and leaning columns, as
-- signed permutations with every sign of a zero, through a turned parent (WorldCFrame) and as Orientation / Rotation; zero,
-- short, parallel, overflowing, not-a-number and infinite columns written over a turned frame to an attachment, a part, a
-- joint and a pivot; a write equal to the value held but for the sign of a zero; and a refused axis's Changed events.
local function CF(Value)
	return P.f32s(Value:GetComponents())
end
local function Code(Value)
	local C = table.pack(Value:GetComponents())
	local S = {}
	for I = 4, 12 do
		local X = C[I]
		S[#S + 1] = if X ~= X then "n" elseif X == 1 then "1" elseif X == -1 then "!" elseif X == 0 then (if 1 / X < 0 then "-" else "0") else "x"
	end
	return table.concat(S)
end
local function Sign(X)
	return if X ~= 0 then P.num(X) elseif 1 / X < 0 then "-0" else "+0"
end
local NZ = 1 / -math.huge
workspace.Gravity = 0
local Part = Instance.new("Part")
Part.Anchored = true
Part.Parent = workspace
local Turned = Instance.new("Part")
Turned.Anchored = true
Turned.CFrame = CFrame.new(5, 6, 7) * CFrame.Angles(0.3, 0.7, 1.1)
Turned.Parent = workspace
local Att = Instance.new("Attachment")
Att.Parent = Part
local Att2 = Instance.new("Attachment")
Att2.Parent = Turned
local Bone = Instance.new("Bone")
Bone.Parent = Part
local Weld = Instance.new("Weld")
local R = P.rng(33)
local function Unit()
	while true do
		local V = Vector3.new(R.real(-1, 1), R.real(-1, 1), R.real(-1, 1))
		if V.Magnitude > 0.1 and V.Magnitude < 1 then
			return V.Unit
		end
	end
end

-- turned frames, their columns scaled, leaning or stretched apart
local Errors = { 0, 1e-7, 3e-7, 1e-6, 1e-5, 1e-4, 1e-3, 1e-2, 0.1, 0.5 }
for I = 1, 100 do
	local Base = CFrame.fromAxisAngle(Unit(), R.real(0, 6.28))
	local E = Errors[I % #Errors + 1]
	local Kind = I % 4
	local X, Y, Z = Base.XVector, Base.YVector, Base.ZVector
	if Kind == 0 then
		X = X * (1 + E * R.real(-1, 1))
		Y = Y * (1 + E * R.real(-1, 1))
		Z = Z * (1 + E * R.real(-1, 1))
	elseif Kind == 1 then
		Y = Y + X * E * R.real(-1, 1)
		Z = Z + Y * E * R.real(-1, 1)
	elseif Kind == 2 then
		X = X * R.real(0.3, 3)
		Y = (Y + X * R.real(-0.5, 0.5)) * R.real(0.3, 3)
	end
	local M = CFrame.fromMatrix(Vector3.new(R.real(-9, 9), R.real(-9, 9), R.real(-9, 9)), X, Y, Z)
	Att.CFrame = M
	Att2.CFrame = M
	Bone.CFrame = M
	Part.CFrame = M
	Weld.C0 = M
	local A = Att.CFrame
	print("write " .. I .. " " .. CF(M) .. " | att " .. CF(A) .. " | turned-parent " .. tostring(Att2.CFrame == A) .. " | bone " .. tostring(Bone.CFrame == A) .. " | part " .. CF(Part.CFrame) .. " | weld " .. CF(Weld.C0))
end
Part.CFrame = CFrame.new()

-- WorldCFrame through the turned part: its CFrame, and the WorldCFrame read back
for I = 1, 40 do
	local M = CFrame.new(R.real(-9, 9), R.real(-9, 9), R.real(-9, 9)) * CFrame.fromAxisAngle(Unit(), R.real(0, 6.28))
	Att2.WorldCFrame = M
	print("world " .. I .. " " .. CF(M) .. " | cf " .. CF(Att2.CFrame) .. " | world " .. CF(Att2.WorldCFrame))
end

-- signed permutations, each zero of either sign, to fresh instances: an attachment in a part, one with no parent, a part, a weld
local Perms = { { 1, 2, 3 }, { 1, 3, 2 }, { 2, 1, 3 }, { 2, 3, 1 }, { 3, 1, 2 }, { 3, 2, 1 } }
for _, Perm in Perms do
	for Signs = 0, 7 do
		for _, Zeros in { 0, 1, 2, 4, 8, 16, 32, 63 } do
			local E = {}
			local ZeroIndex = 0
			for Row = 1, 3 do
				for Col = 1, 3 do
					if Perm[Row] == Col then
						E[#E + 1] = if bit32.btest(Signs, bit32.lshift(1, Row - 1)) then -1 else 1
					else
						E[#E + 1] = if bit32.btest(Zeros, bit32.lshift(1, ZeroIndex)) then NZ else 0
						ZeroIndex += 1
					end
				end
			end
			local M = CFrame.new(0, 0, 0, table.unpack(E))
			local A = Instance.new("Attachment")
			A.Parent = Part
			A.CFrame = M
			local Free = Instance.new("Attachment")
			Free.CFrame = M
			local Fresh = Instance.new("Part")
			Fresh.CFrame = M
			local W = Instance.new("Weld")
			W.C0 = M
			print("zeros " .. Code(M) .. " " .. Code(A.CFrame) .. " " .. Code(Free.CFrame) .. " " .. Code(Fresh.CFrame) .. " " .. Code(W.C0))
			A:Destroy()
		end
	end
end

-- a write equal to the value held but for the sign of a zero: which sign is read, and whether Changed fires
local function Pair(Name, Make, Write, Read)
	for _, Order in { { 0, NZ }, { NZ, 0 } } do
		local Target = Make()
		Write(Target, Order[1])
		local First = Read(Target)
		local Fired = 0
		local Connection = Target.Changed:Connect(function()
			Fired += 1
		end)
		Write(Target, Order[2])
		task.wait()
		Connection:Disconnect()
		print("equal " .. Name .. " " .. Sign(Order[1]) .. "->" .. Sign(Order[2]) .. " " .. First .. " " .. Read(Target) .. " fired " .. Fired)
	end
end
Pair("number-value", function() return Instance.new("NumberValue") end, function(T, Z) T.Value = Z end, function(T) return Sign(T.Value) end)
Pair("vector3-value", function() return Instance.new("Vector3Value") end, function(T, Z) T.Value = Vector3.new(Z, 1, 2) end, function(T) return Sign(T.Value.X) end)
Pair("cframe-value", function() return Instance.new("CFrameValue") end, function(T, Z) T.Value = CFrame.new(Z, 1, 2) end, function(T) return Sign(T.Value.X) end)
Pair("color3-value", function() return Instance.new("Color3Value") end, function(T, Z) T.Value = Color3.new(Z, 1, 0) end, function(T) return Sign(T.Value.R) end)
Pair("part-position", function() local Q = Instance.new("Part") Q.Anchored = true Q.Parent = workspace return Q end, function(T, Z) T.Position = Vector3.new(Z, 1, 2) end, function(T) return Sign(T.Position.X) end)
Pair("part-transparency", function() return Instance.new("Part") end, function(T, Z) T.Transparency = Z end, function(T) return Sign(T.Transparency) end)
Pair("part-cframe", function() return Instance.new("Part") end, function(T, Z) T.CFrame = CFrame.new(0, 0, 0, 1, Z, 0, 0, 1, 0, 0, 0, 1) end, function(T) return Code(T.CFrame) end)
Pair("attachment-cframe", function() local A = Instance.new("Attachment") A.Parent = Part return A end, function(T, Z) T.CFrame = CFrame.new(0, 0, 0, 1, Z, 0, 0, 1, 0, 0, 0, 1) end, function(T) return Code(T.CFrame) end)
Pair("weld-c0", function() return Instance.new("Weld") end, function(T, Z) T.C0 = CFrame.new(0, 0, 0, 1, Z, 0, 0, 1, 0, 0, 0, 1) end, function(T) return Code(T.C0) end)
Pair("frame-rotation", function() return Instance.new("Frame") end, function(T, Z) T.Rotation = Z end, function(T) return Sign(T.Rotation) end)
Pair("frame-position", function() return Instance.new("Frame") end, function(T, Z) T.Position = UDim2.new(Z, 1, 0, 2) end, function(T) return Sign(T.Position.X.Scale) end)

-- degenerate and not-finite matrices, each written over a turned frame at another position
local Prior = CFrame.new(1, 2, 3) * CFrame.Angles(0.3, 0.2, 0.1)
local Nan, Inf = 0 / 0, math.huge
local Edges = {}
local function Edge(Name, T)
	table.insert(Edges, { Name, T })
end
Edge("zero", { 7, 8, 9, 0, 0, 0, 0, 0, 0, 0, 0, 0 })
Edge("x-zero", { 7, 8, 9, 0, 0, 1, 0, 1, 0, 0, 0, 0 })
Edge("y-zero", { 7, 8, 9, 1, 0, 0, 0, 0, 0, 0, 0, 1 })
Edge("z-zero", { 7, 8, 9, 1, 0, 0, 0, 1, 0, 0, 0, 0 })
Edge("y-is-x", { 7, 8, 9, 1, 1, 0, 0, 0, 0, 0, 0, 1 })
Edge("y-is-negx", { 7, 8, 9, 1, -1, 0, 0, 0, 0, 0, 0, 1 })
Edge("z-is-x", { 7, 8, 9, 1, 0, 1, 0, 1, 0, 0, 0, 0 })
for _, S in { 1e-3, 1.01e-4, 1e-4, 9.9e-5, 1e-19, 1e-22, 1e20 } do
	Edge("x-len " .. P.f32(S), { 7, 8, 9, S, 0, 0, 0, 1, 0, 0, 0, 1 })
	Edge("y-len " .. P.f32(S), { 7, 8, 9, 1, 0, 0, 0, S, 0, 0, 0, 1 })
	Edge("y-lean " .. P.f32(S), { 7, 8, 9, 1, 1, 0, 0, S, 0, 0, 0, 1 })
	Edge("all " .. P.f32(S), { 7, 8, 9, S, 0, 0, 0, S, 0, 0, 0, S })
end
for _, Index in { 1, 4, 5, 7, 8, 10, 12 } do
	for _, Pair in { { "nan", Nan }, { "inf", Inf }, { "-inf", -Inf } } do
		local T = { 7, 8, 9, 1, 0, 0, 0, 1, 0, 0, 0, 1 }
		T[Index] = Pair[2]
		Edge(Pair[1] .. "@" .. Index, T)
	end
end
local Loose = Instance.new("Part")
local Motor = Instance.new("Motor6D")
local Targets = {
	{ "att", function(C) Att.CFrame = Prior Att.CFrame = C return Att.CFrame end },
	{ "att-world", function(C) Att2.CFrame = Prior Att2.WorldCFrame = C return Att2.CFrame end },
	{ "part", function(C) Part.CFrame = Prior Part.CFrame = C local V = Part.CFrame Part.CFrame = CFrame.new() return V end },
	{ "loose", function(C) Loose.CFrame = Prior Loose.CFrame = C return Loose.CFrame end },
	{ "weld-c0", function(C) Weld.C0 = Prior Weld.C0 = C return Weld.C0 end },
	{ "motor-c1", function(C) Motor.C1 = Prior Motor.C1 = C return Motor.C1 end },
	{ "pivot", function(C) Loose.PivotOffset = Prior Loose.PivotOffset = C return Loose.PivotOffset end },
}
for _, E in Edges do
	local M = CFrame.new(table.unpack(E[2]))
	local Parts = {}
	for _, T in Targets do
		local Ok, V = pcall(T[2], M)
		table.insert(Parts, T[1] .. " " .. (if Ok then CF(V) else "error " .. P.err(V)))
	end
	print("edge " .. E[1] .. " | " .. table.concat(Parts, " | "))
end

-- Orientation and Rotation writes to a part and an attachment, beside the datatype's constructors of the same degrees
Att.CFrame = CFrame.new()
local Specials = { 0, 90, -90, 180, -180, 45, 30, 89.99, 90.01, 360, 720, 1e-5, -1e-5 }
for I = 1, 60 do
	local V
	if I <= 20 then
		V = Vector3.new(Specials[(I - 1) % #Specials + 1], Specials[(I * 5) % #Specials + 1], Specials[(I * 7) % #Specials + 1])
	else
		V = Vector3.new(R.real(-400, 400), R.real(-400, 400), R.real(-400, 400))
	end
	Part.Orientation = V
	local O = Part.CFrame
	Part.Rotation = V
	local Ro = Part.CFrame
	Att.Orientation = V
	local AO = Att.CFrame
	Att.Rotation = V
	local AR = Att.CFrame
	print("orient " .. I .. " " .. P.f32s(V.X, V.Y, V.Z) .. " | part-o " .. CF(O) .. " | part-r " .. CF(Ro) .. " | att-o " .. CF(AO) .. " | att-r " .. CF(AR) .. " | from-o " .. CF(CFrame.fromOrientation(math.rad(V.X), math.rad(V.Y), math.rad(V.Z))))
end
Part.CFrame = CFrame.new()

-- a CFrame write over a turned frame: where it leaves the attachment and which Changed events fire
local Writes = {
	{ "zero", CFrame.new(7, 8, 9, 0, 0, 0, 0, 0, 0, 0, 0, 0) },
	{ "x-zero", CFrame.new(7, 8, 9, 0, 0, 1, 0, 1, 0, 0, 0, 0) },
	{ "y-zero", CFrame.new(7, 8, 9, 1, 0, 0, 0, 0, 0, 0, 0, 1) },
	{ "y-is-x", CFrame.new(7, 8, 9, 1, 1, 0, 0, 0, 0, 0, 0, 1) },
	{ "nan", CFrame.new(7, 8, 9, 0 / 0, 0, 0, 0, 1, 0, 0, 0, 1) },
	{ "turn", CFrame.new(7, 8, 9) * CFrame.Angles(1, 2, 3) },
	{ "turn-scaled", CFrame.fromMatrix(Vector3.new(7, 8, 9), Vector3.new(2, 1, 0), Vector3.new(0, 3, 1)) },
}
for _, W in Writes do
	local A = Instance.new("Attachment")
	A.Parent = Part
	A.CFrame = Prior
	local Events = {}
	A.Changed:Connect(function(Name)
		table.insert(Events, Name)
	end)
	A.CFrame = W[2]
	task.wait()
	local B = Instance.new("Attachment")
	B.Parent = Part
	B.CFrame = W[2]
	print("events " .. W[1] .. " " .. CF(A.CFrame) .. " | " .. table.concat(Events, ",") .. " | fresh " .. CF(B.CFrame))
end
-- Axis and SecondaryAxis writes of slanted and signed-zero vectors to fresh attachments
local Vectors = {
	Vector3.new(1, 1, 0), Vector3.new(1, 1, 1), Vector3.new(3, 4, 0), Vector3.new(0.1, 0.2, 0.3), Vector3.new(-2, 5, 7),
	Vector3.new(NZ, 1, 0), Vector3.new(0, NZ, 1), Vector3.new(1, NZ, NZ), Vector3.new(NZ, NZ, -1), Vector3.new(-1, 0, NZ),
}
for Index, V in Vectors do
	local A = Instance.new("Attachment")
	A.Parent = Part
	A.Axis = V
	local B = Instance.new("Attachment")
	B.Parent = Part
	B.SecondaryAxis = V
	print("axes " .. Index .. " " .. P.f32s(V.X, V.Y, V.Z) .. " | axis " .. CF(A.CFrame) .. " | secondary " .. CF(B.CFrame))
end
