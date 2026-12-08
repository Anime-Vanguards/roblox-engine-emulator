-- parity: loopback physics=on
-- What a client reads of the seating its server did: SeatPart, Occupant, Sit, the SeatWeld and the Seated state, and the order
-- their events come in, for a Seat and a VehicleSeat, boarded by Sit() and by touch, left by Jump and by a Disabled seat.
-- Standing by Jump, the humanoid's events and the seat's are listed apart: a real client's character stands first and the
-- server takes the weld and Occupant a round trip later, so their order against each other is the link's, and the humanoid's
-- events read the humanoid alone. A Disabled seat's
-- events come in an order that varies between sessions: only what the client reads at its end is printed.
local Names = { "SeatSit", "VehicleSit", "SeatTouch", "VehicleTouch" }
--- server
local Player = P.player()
local Character = Player.Character or Player.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")
local Root = Character:WaitForChild("HumanoidRootPart")
local Floor = Instance.new("Part")
Floor.Name, Floor.Size, Floor.Anchored, Floor.CFrame, Floor.Parent = "SeatFloor", Vector3.new(400, 2, 40), true, CFrame.new(1000, -1, 0), workspace
local Seats = {}
for Index, Name in Names do
	local Seat = Instance.new(if string.sub(Name, 1, 4) == "Seat" then "Seat" else "VehicleSeat")
	Seat.Name, Seat.Size, Seat.Anchored, Seat.CFrame, Seat.Parent = Name, Vector3.new(2, 1, 2), true, CFrame.new(900 + Index * 40, 0.5, 0), workspace
	Seats[Name] = Seat
end
local function Stand(X)
	Root.CFrame = CFrame.new(X, 3.5, 0)
	Root.AssemblyLinearVelocity = Vector3.zero
end
Stand(880)
task.wait(1)
P.meet("watching")
for Index, Name in Names do
	local Seat = Seats[Name]
	if string.sub(Name, -3) == "Sit" then
		Stand(900 + Index * 40 - 5)
		task.wait(0.5)
		Seat:Sit(Humanoid)
	else
		-- (dropped onto the seat: the character's touch boards it)
		Root.CFrame = CFrame.new(900 + Index * 40, 4.5, 0)
		Root.AssemblyLinearVelocity = Vector3.zero
	end
	task.wait(2)
	print(Name, "sat", Humanoid.SeatPart and Humanoid.SeatPart.Name, Seat.Occupant == Humanoid, Humanoid.Sit)
	P.meet(Name .. " sat")
	task.wait(0.5)
	if Name == "VehicleTouch" then
		Seat.Disabled = true
	else
		Humanoid.Jump = true
	end
	task.wait(0.5)
	Stand(880)
	task.wait(1)
	print(Name, "stood", Humanoid.SeatPart and Humanoid.SeatPart.Name, Seat.Occupant == Humanoid, Humanoid.Sit)
	P.meet(Name .. " stood")
end
--- client
local Player = P.player()
local Character = Player.Character or Player.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")
local Seats = {}
for _, Name in Names do
	Seats[Name] = workspace:WaitForChild(Name, 30)
end
-- (the seat watched, and the lists its events go to while boarding or standing: none, not listed)
local Current, Own, Theirs, Alone = nil, nil, nil, nil
local function Mine()
	local Part = Humanoid.SeatPart and Humanoid.SeatPart.Name or "nil"
	return `part={Part} sit={Humanoid.Sit}`
end
local function Read()
	return `{Mine()} occupant={Current.Occupant == Humanoid} weld={Current:FindFirstChild("SeatWeld") ~= nil}`
end
local function Note(List, Text)
	if List then
		table.insert(List, `{Text} {if List == Alone then Mine() else Read()}`)
	end
end
Humanoid.Changed:Connect(function(Key)
	if Key == "Sit" or Key == "SeatPart" then
		Note(Own, "Changed " .. Key)
	end
end)
Humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
	Note(Own, "signal SeatPart")
end)
Humanoid.Seated:Connect(function(Active, Seat)
	Note(Own, `Seated {Active} {Seat and Seat.Name}`)
end)
Humanoid.StateChanged:Connect(function(Old, New)
	if Old == Enum.HumanoidStateType.Seated or New == Enum.HumanoidStateType.Seated then
		Note(Own, `State {Old.Name} {New.Name}`)
	end
end)
for _, Name in Names do
	local Seat = Seats[Name]
	local function Heard(Text)
		if Current == Seat then
			Note(Theirs, Text)
		end
	end
	Seat.Changed:Connect(function(Key)
		if Key == "Occupant" then
			Heard("seat Changed Occupant")
		end
	end)
	Seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		Heard("signal Occupant")
	end)
	Seat.ChildAdded:Connect(function(Child)
		Heard("added " .. Child.Name)
	end)
	Seat.ChildRemoved:Connect(function(Child)
		Heard("removed " .. Child.Name)
	end)
end
for Index, Name in Names do
	-- (boarding: one list, the humanoid's events and the seat's in the order heard)
	local Boarding = {}
	Current, Own, Theirs = Seats[Name], Boarding, Boarding
	if Index == 1 then
		P.meet("watching")
	end
	P.meet(Name .. " sat")
	for _, Line in Boarding do
		print(Name, Line)
	end
	local Standing, Left = {}, {}
	if Name == "VehicleTouch" then
		Own, Theirs = nil, nil
	else
		Own, Theirs, Alone = Standing, Left, Standing
	end
	P.meet(Name .. " stood")
	for _, Line in Standing do
		print(Name, Line)
	end
	for _, Line in Left do
		print(Name, Line)
	end
	print(Name, "end", Read())
end
