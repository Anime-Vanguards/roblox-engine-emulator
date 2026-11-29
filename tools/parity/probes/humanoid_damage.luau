-- Humanoid:TakeDamage's arguments, Health and MaxHealth writes and their events, the ForceFields that protect, what a clone keeps
P.sync()
local H = Instance.new("Humanoid")
local function Reset()
	H.MaxHealth = 100
	H.Health = 100
end
local Args = {
	{ "none" }, { "nil", nil }, { "30", 30 }, { "str 30", "30" }, { "str 0x10", "0x10" }, { "str abc", "abc" }, { "str empty", "" }, { "str spaces", " 12 " },
	{ "table", {} }, { "dict", { a = 1 } }, { "true", true }, { "false", false }, { "vector", Vector3.one }, { "nan", 0 / 0 }, { "inf", math.huge }, { "-inf", -math.huge },
	{ "negative", -50 }, { "zero", 0 }, { "tiny", 1e-10 }, { "0.1", 0.1 }, { "1e300", 1e300 }, { "instance", workspace }, { "enum", Enum.Material.Air },
	{ "function", function() end }, { "cframe", CFrame.new() }, { "buffer", buffer.create(1) }, { "proxy", newproxy() }, { "thread", coroutine.create(function() end) }, { "signal", workspace.Changed },
}
for Index, A in Args do
	Reset()
	local R = if Index == 1 then P.try(function() return (H :: any):TakeDamage() end) else P.try(function() return (H :: any):TakeDamage(A[2]) end)
	print("damage", A[1], R, P.num(H.Health))
end
Reset()
print("extra", P.try(function() return select("#", (H :: any):TakeDamage(1, 2, 3)) end), H.Health)
print("self", P.try(function() (H :: any).TakeDamage() end), P.try(function() (H :: any).TakeDamage({}, 5) end), P.try(function() (H :: any).TakeDamage(workspace, 5) end))
print("alias", P.try(function() (H :: any):takeDamage(5) end), H.Health)

local function Write(Name, Value)
	Reset()
	print("Health =", Name, P.try(function() (H :: any).Health = Value end), P.num(H.Health))
end
for _, A in { { "150", 150 }, { "-5", -5 }, { "nan", 0 / 0 }, { "inf", math.huge }, { "-inf", -math.huge }, { "0.1", 0.1 }, { "-0", -0 }, { "str", "50" }, { "table", {} }, { "nil", nil }, { "99.9999999", 99.9999999 } } do
	Write(A[1], A[2])
end
for _, A in { { "50", 50 }, { "200", 200 }, { "0", 0 }, { "-5", -5 }, { "nan", 0 / 0 }, { "inf", math.huge }, { "0.1", 0.1 }, { "str", "70" }, { "table", {} } } do
	for _, From in { 100, 30, 0 } do
		Reset()
		H.Health = From
		print("MaxHealth =", A[1], "from", From, P.try(function() (H :: any).MaxHealth = A[2] end), P.num(H.Health), P.num(H.MaxHealth))
	end
end
Reset()
H.MaxHealth = 50
H.Health = 80
print("held", P.num(H.Health))
H.MaxHealth = 200
H.Health = 180
H.MaxHealth = 100
print("kept", P.num(H.Health))

local function Listen(Name, Do)
	local X = Instance.new("Humanoid")
	local Log = {}
	X.Changed:Connect(function(Key)
		table.insert(Log, `Changed {Key} {P.num((X :: any)[Key])}`)
	end)
	X:GetPropertyChangedSignal("Health"):Connect(function()
		table.insert(Log, `signal Health {P.num(X.Health)}`)
	end)
	X:GetPropertyChangedSignal("MaxHealth"):Connect(function()
		table.insert(Log, `signal MaxHealth {P.num(X.MaxHealth)}`)
	end)
	X.HealthChanged:Connect(function(Value)
		table.insert(Log, `HealthChanged {P.num(Value)}`)
	end)
	X.Died:Connect(function()
		table.insert(Log, "Died")
	end)
	Do(X)
	task.wait()
	print("events", Name, "|", table.concat(Log, ", "))
end
Listen("MaxHealth 50", function(X) X.MaxHealth = 50 end)
Listen("MaxHealth 100", function(X) X.MaxHealth = 100 end)
Listen("MaxHealth 50 at 30", function(X) X.Health = 30 X.MaxHealth = 50 end)
Listen("MaxHealth -5, -9, nan", function(X) X.MaxHealth = -5 X.MaxHealth = -9 X.MaxHealth = 0 / 0 end)
Listen("damage 0", function(X) X:TakeDamage(0) end)
Listen("damage 30", function(X) X:TakeDamage(30) end)
Listen("damage -50", function(X) X:TakeDamage(-50) end)
Listen("damage three times", function(X) X:TakeDamage(10) X:TakeDamage(20) X:TakeDamage(30) end)
Listen("damage and back", function(X) X:TakeDamage(10) X.Health = 100 end)
Listen("damage at 0", function(X) X.Health = 0 X:TakeDamage(10) end)
Listen("heal at 0", function(X) X.Health = 0 X:TakeDamage(-10) end)
Listen("Health the same", function(X) X.Health = 100 X.Health = 150 end)
Listen("Health nan twice", function(X) X.Health = 0 / 0 X.Health = 0 / 0 end)

-- a ForceField protects from the root part up, below the Workspace
local function Part(Name, Parent, Anchored)
	local X = Instance.new("Part")
	X.Name = Name
	X.Anchored = Anchored ~= false
	X.CanCollide = false
	X.Position = Vector3.new(900, 60, -300)
	X.Parent = Parent
	return X
end
local Storage = game:GetService("ReplicatedStorage")
local function Field(Name, Place, Root, Do)
	local Outer = Instance.new("Model")
	local M = Instance.new("Model")
	M.Parent = Outer
	local X = Instance.new("Humanoid")
	X.Parent = M
	local R = Root and Part("HumanoidRootPart", M)
	local T = Part(if Root then "Torso" else "Body", M)
	Outer.Parent = Place
	local F = Instance.new("ForceField")
	Do(F, M, X, R, T, Outer)
	X:TakeDamage(10)
	print("field", Name, if Place then Place.Name ~= "ReplicatedStorage" and "workspace" or "storage" else "nil", if Root then "root" else "no root", if X.Health == 100 then "protected" else "open")
	F:Destroy()
	Outer:Destroy()
end
for _, Place in { workspace, Storage } do
	for _, Root in { true, false } do
		Field("model", Place, Root, function(F, M) F.Parent = M end)
		Field("torso", Place, Root, function(F, _, _, _, T) F.Parent = T end)
		Field("humanoid", Place, Root, function(F, _, X) F.Parent = X end)
		Field("outer", Place, Root, function(F, _, _, _, _, Outer) F.Parent = Outer end)
		Field("place", Place, Root, function(F) F.Parent = Place end)
		Field("folder", Place, Root, function(F, M) local Q = Instance.new("Folder") Q.Parent = M F.Parent = Q end)
		Field("invisible", Place, Root, function(F, M) F.Visible = false F.Parent = M end)
		Field("out again", Place, Root, function(F, M) F.Parent = M F.Parent = nil end)
	end
	Field("root", Place, true, function(F, _, _, R) F.Parent = R end)
	Field("below the root", Place, true, function(F, _, _, R) local Q = Instance.new("Folder") Q.Parent = R F.Parent = Q end)
end
do
	local M = Instance.new("Model")
	local X = Instance.new("Humanoid")
	X.Parent = M
	Part("HumanoidRootPart", M)
	M.Parent = workspace
	Instance.new("ForceField").Parent = M
	X.Health = 40
	X:TakeDamage(-10)
	X:TakeDamage(0 / 0)
	print("protected", X.Health, P.try(function() (X :: any):TakeDamage() end), P.try(function() (X :: any):TakeDamage("x") end))
	M:Destroy()
end

-- a clone starts without what a place does not save
local X = Instance.new("Humanoid") :: any
X.WalkToPoint = Vector3.new(1, 2, 3)
X.WalkToPart = Instance.new("Part")
X.PlatformStand = true
X.Sit = true
X.Jump = true
X.CameraOffset = Vector3.one
X.TargetPoint = Vector3.one
X.WalkSpeed = 3
X.DisplayName = "Z"
X.AutoRotate = false
X.RequiresNeck = false
X.MaxHealth = 10
X.Health = 5
X:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
local C = X:Clone()
for _, Name in { "WalkToPoint", "WalkToPart", "PlatformStand", "Sit", "Jump", "CameraOffset", "TargetPoint", "WalkSpeed", "DisplayName", "AutoRotate", "RequiresNeck", "MaxHealth", "Health" } do
	print("clone", Name, C[Name])
end
print("clone", "Jumping", C:GetStateEnabled(Enum.HumanoidStateType.Jumping))
X:TakeDamage(300)
print("clone hurt", X.Health, X:Clone().Health)
