-- parity: identity=4
-- The writes refused_writes.luau has a game script refused, by code at the command bar's identity (4): it writes Debris.MaxItems, which
-- needs LocalUser, and is refused a Player's, which need WritePlayer or RobloxScript.
local Players = game:GetService("Players")
local Person = (Players.LocalPlayer or Players:GetPlayers()[1]) :: any
if not Person then
	-- (r-engine's server run has none: its harness lets one in, Context.Join; the real engine's job has no Context)
	Person = Context.Join()
end
local Debris = game:GetService("Debris") :: any
local Items = Debris.MaxItems
local Fired = 0
Debris:GetPropertyChangedSignal("MaxItems"):Connect(function()
	Fired += 1
end)
for Index, Value in { Items, Items + 1, "5", Items } :: { any } do
	print("MaxItems", Index, P.try(function()
		Debris.MaxItems = Value
		return Debris.MaxItems == Items
	end))
	task.wait()
	task.wait()
	print("fired", Fired)
end
for Name, Value in { UserId = Person.UserId + 5, DisplayName = Person.DisplayName .. "x" } do
	print(Name, P.try(function()
		Person[Name] = Value
	end))
end
if game:GetService("RunService"):IsClient() then
	for _, Name in { "DevTouchMovementMode", "DevEnableMouseLock" } do
		print(Name, P.try(function()
			Person[Name] = Person[Name]
		end))
	end
end
print("FixedSize", P.try(function()
	(game:GetService("AssetService"):CreateEditableMesh() :: any).FixedSize = true
end))
print("MeshId", P.try(function()
	(Instance.new("MeshPart") :: any).MeshId = "x"
end))
