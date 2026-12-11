-- Writes a property's own setter refuses a game script, in words of its own: Debris.MaxItems, a Player's UserId and DisplayName, and on a
-- client its movement, camera and mouse-lock modes (services/mod.rs install_refused_writes); and those refused for a capability their
-- permits do not name (instance.rs REFUSED_WRITES). The value's cast comes first where it can fail. A server's player is the one a
-- server's scripts find, a client's its own.
local Players = game:GetService("Players")
local Person = (Players.LocalPlayer or Players:GetPlayers()[1]) :: any
if not Person then
	-- (r-engine's server run has none: its harness lets one in, Context.Join; the real engine's job has no Context)
	Person = Context.Join()
end
local Logged = {}
game:GetService("LogService").MessageOut:Connect(function(Text, Kind)
	if string.find(Text, "^Insufficent") then
		table.insert(Logged, `{Kind.Name} {Text}`)
	end
end)
-- What a write says, whether the value is the one from before, how often its signal fired, and the line it logged
local function Write(Object, Name, Value, Shown)
	local Before = Object[Name]
	local Fired = 0
	local Connection = Object:GetPropertyChangedSignal(Name):Connect(function()
		Fired += 1
	end)
	table.clear(Logged)
	local Said = P.try(function()
		Object[Name] = Value
		return "ok"
	end)
	task.wait()
	task.wait()
	Connection:Disconnect()
	print(Name, Shown, Said, Object[Name] == Before, Fired, if Logged[1] then table.concat(Logged, " ") else "quiet")
end

local Debris = game:GetService("Debris") :: any
local Items = Debris.MaxItems
for Index, Value in { Items, Items + 1, tostring(Items), "x", {}, true, workspace } :: { any } do
	Write(Debris, "MaxItems", Value, Index)
end
print("MaxItems reads", Debris.MaxItems == Items, Debris.maxItems == Items, P.try(function()
	Debris.maxItems = 5
end))

local Id, Shown = Person.UserId, Person.DisplayName
for Index, Value in { Id, tostring(Id), Id + 5, tostring(Id + 5), 0, "x", {}, true } :: { any } do
	Write(Person, "UserId", Value, Index)
end
for Index, Value in { Id, Id + 5 } do
	Write(Person, "userId", Value, Index)
end
for Index, Value in { Shown, Shown .. "x", "", 5, {}, true } :: { any } do
	Write(Person, "DisplayName", Value, Index)
end

local Client = game:GetService("RunService"):IsClient()
for _, Mode in { { "DevCameraOcclusionMode", Enum.DevCameraOcclusionMode }, { "DevComputerCameraMode", Enum.DevComputerCameraMovementMode }, { "DevComputerMovementMode", Enum.DevComputerMovementMode }, { "DevTouchCameraMode", Enum.DevTouchCameraMovementMode }, { "DevTouchMovementMode", Enum.DevTouchMovementMode } } do
	local Name = Mode[1]
	-- (a server sets them, and a client's are refused whatever is written)
	for Index, Value in { Person[Name], Mode[2]:GetEnumItems()[1], "Nope", 999, {} } :: { any } do
		Write(Person, Name, Value, if Client then Index else `{Index} at {if Index <= 2 then "a value" else "none"}`)
	end
end
if Client then
	for Index, Value in { Person.DevEnableMouseLock, true, "x", {}, 1 } :: { any } do
		Write(Person, "DevEnableMouseLock", Value, Index)
	end
end

local Mesh = game:GetService("AssetService"):CreateEditableMesh() :: any
for Index, Value in { true, false, {} } :: { any } do
	print("FixedSize", Index, P.try(function()
		Mesh.FixedSize = Value
	end), Mesh.FixedSize)
end
local MeshPart = Instance.new("MeshPart") :: any
for _, Name in { "MeshId", "MeshContent", "JointOffset", "HasJointOffset", "HasSkinnedMesh" } do
	print(Name, P.try(function()
		MeshPart[Name] = MeshPart[Name]
	end), P.try(function()
		MeshPart[Name] = {}
	end), P.try(function()
		return MeshPart:IsPropertyModified(Name)
	end), P.try(function()
		MeshPart:ResetPropertyToDefault(Name)
	end))
end
for _, Name in { "AgeChecked", "GameplayPaused", "HasRobloxSubscription", "PartyId", "User" } do
	print(Name, P.try(function()
		Person[Name] = Person[Name]
	end), P.try(function()
		Person[Name] = {}
	end))
end
for _, Name in { "Decoration", "GrassLength" } do
	print(Name, P.try(function()
		(workspace.Terrain :: any)[Name] = (workspace.Terrain :: any)[Name]
	end), P.try(function()
		(workspace.Terrain :: any)[Name] = {}
	end))
end
