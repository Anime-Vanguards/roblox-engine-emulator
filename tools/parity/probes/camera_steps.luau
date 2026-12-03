-- parity: device=desktop rendered
-- Float steps to the bit (world/camera_fov.rs, world/camera_moves.rs), on the start camera (1920 x 1080, near plane 0.1) and
-- a new one (1 x 1, 0.5): the three fields of view after a FieldOfView write (MaxAxisFieldOfView is the larger tangent, so a
-- 1 x 1 camera at 57 reads 56.999996); a view's write from several FieldOfViews (the same wherever it starts); and
-- GetLargestCutoffDistance against walls square to its rays (the distance from a ray's near-plane point to its hit, so 40
-- walls one stud apart read 40) and turned ones.
P.sync()
local Start = workspace.CurrentCamera
Start.CameraType = Enum.CameraType.Scriptable
local New = Instance.new("Camera")
New.Parent = workspace
task.wait()
local Cameras = { { "start", Start }, { "new", New } }
for _, Pair in Cameras do
	local Name, Cam = Pair[1], Pair[2]
	local Written = {}
	for F = 1, 120 do
		table.insert(Written, F)
	end
	for _, F in table.clone({ 0.5, 33.3, 44.5, 57.25, 71.7, 88.88, 119.5, 130 }) do
		table.insert(Written, F)
	end
	for _, F in Written do
		Cam.FieldOfView = F
		print("fov", Name, P.num(F), P.num(Cam.FieldOfView), P.num(Cam.DiagonalFieldOfView), P.num(Cam.MaxAxisFieldOfView))
	end
end
-- a write of what FieldOfView reads (or of a number the same radians round to) changes nothing; a step more does
for _, Pair in Cameras do
	local Name, Cam = Pair[1], Pair[2]
	Cam.FieldOfView = 11
	task.wait()
	local Log = {}
	local Connection = Cam:GetPropertyChangedSignal("FieldOfView"):Connect(function()
		table.insert(Log, P.num(Cam.FieldOfView))
	end)
	for _, F in table.clone({ Cam.FieldOfView, 11, 11.0000005, 11.000002, 11 }) do
		Cam.FieldOfView = F
		task.wait()
		print("rewrite", Name, P.num(F), P.num(Cam.FieldOfView), #Log, table.concat(Log, " "))
		table.clear(Log)
	end
	Connection:Disconnect()
	Cam.FieldOfView = 70
end
for _, Pair in Cameras do
	local Name, Cam = Pair[1], Pair[2]
	for _, View in { "DiagonalFieldOfView", "MaxAxisFieldOfView" } do
		for _, D in table.clone({ 20, 50, 90, 120 }) do
			local Out = {}
			for _, F in table.clone({ 70, 30, 110, 1, 120 }) do
				Cam.FieldOfView = F;
				(Cam :: any)[View] = D
				table.insert(Out, P.num(Cam.FieldOfView))
			end
			print("from", Name, View, P.num(D), table.concat(Out, " "))
		end
	end
	Cam.FieldOfView = 70
end

-- (200 studs out: a client's Workspace holds the player's character near the origin)
local O = Vector3.new(200, 100, 200)
local Walls = {}
local function Clear()
	for _, Made in Walls do
		Made:Destroy()
	end
	table.clear(Walls)
end
local function Wall(Size, At)
	local Made = Instance.new("Part")
	Made.Anchored = true
	Made.Size = Size
	Made.CFrame = At
	Made.Parent = workspace
	table.insert(Walls, Made)
	return Made
end
-- walls stacked across the rays one stud apart, the camera 41 out
for _, Count in table.clone({ 1, 2, 10, 40 }) do
	Clear()
	for I = 1, Count do
		Wall(Vector3.new(80, 80, 0.2), CFrame.new(O + Vector3.new(0, 0, I)))
	end
	task.wait()
	for _, Pair in Cameras do
		local Name, Cam = Pair[1], Pair[2]
		Cam.CFrame = CFrame.lookAt(O + Vector3.new(0, 0, 41), O)
		Cam.Focus = CFrame.new(O)
		print("stack", Name, Count, P.num(Cam:GetLargestCutoffDistance({})))
	end
end
-- one wall square to the rays at chosen distances, the camera looking along an axis and turned 0.3 about Y
Clear()
local One = Wall(Vector3.new(80, 80, 1), CFrame.new(O))
task.wait()
for _, Pair in Cameras do
	local Name, Cam = Pair[1], Pair[2]
	for _, L in table.clone({ 41, 40.5, 30, 12.25, 50, 17.3 }) do
		for _, Z in table.clone({ 1, 2, 0.5, 5, 7.3, 10, 0.25 }) do
			for _, Turn in table.clone({ 0, 0.3 }) do
				local Axis = CFrame.Angles(0, Turn, 0)
				local Back = Axis:VectorToWorldSpace(Vector3.new(0, 0, 1))
				Cam.CFrame = CFrame.lookAt(O + Back * L, O)
				Cam.Focus = CFrame.new(O)
				One.CFrame = CFrame.new(O + Back * (Z + 0.5)) * Axis
				print("wall", Name, P.num(L), P.num(Z), P.num(Turn), P.num(Cam:GetLargestCutoffDistance({})))
			end
		end
	end
end
Clear()
Start.FieldOfView = 70
