-- What a session holds before a script makes anything, as a game script lists and finds it: the DataModel's services in order (but
-- for the sim's own folders, a place's ServerStorage, which a place without one lists last, the SpawnerService a server's first
-- character makes and the FilteredSelection Studio's own plugins make), what they hold from the start, and the items under Stats (but
-- for the names of the engine's own allocations and of the transport's figures).
local Left = { ServerStorage = true, SpawnerService = true, FilteredSelection = true }
local Services = {}
for _, Child in game:GetChildren() do
	if not Left[Child.Name] and string.sub(Child.Name, 1, 2) ~= "__" then
		table.insert(Services, Child)
	end
end
for Start = 1, #Services, 10 do
	local Names = {}
	for Index = Start, math.min(Start + 9, #Services) do
		table.insert(Names, Services[Index].Name)
	end
	print("services " .. table.concat(Names, " "))
end
local function Names(Parent)
	local List = {}
	for _, Child in Parent:GetChildren() do
		table.insert(List, Child.ClassName .. ":" .. Child.Name)
	end
	return table.concat(List, " ")
end
for _, Name in { "GuiService", "NetworkClient" } do
	local Service = game:FindFirstChild(Name)
	print(Name .. " {" .. (if Service then Names(Service) else "none") .. "}")
end
local Player = game:GetService("Players").LocalPlayer
if Player then
	print("player {" .. Names(Player) .. "}")
	print("replicator", game:GetService("NetworkClient"):FindFirstChild("ClientReplicator"):GetPlayer() == Player)
end
print("terrain", workspace:FindFirstChildOfClass("Terrain"), workspace:FindFirstChildWhichIsA("Terrain") == workspace.Terrain, game:FindFirstChildWhichIsA("Terrain", true) == workspace.Terrain,
	workspace:FindFirstChild("Terrain") == workspace.Terrain, table.find(workspace:GetChildren(), workspace.Terrain) ~= nil)

-- the Stats' items (a server's connections are loopback/starting_replicators.luau's)
local Letters = { StatsItem = "", RunningAverageItemInt = "i:", RunningAverageItemDouble = "d:", TotalCountTimeIntervalItem = "t:" }
local function Walk(Item, Path, Depth)
	local Children = Item:GetChildren()
	if #Children == 0 or Item.Name == "CoreMemory" or (Item.Name == "Stats" and Depth > 0) or (Item.Name == "ServerStatsItem" and not Player) then
		return
	end
	local List = {}
	for _, Child in Children do
		if Player or Child.Name ~= "ServerStatsItem" then
			table.insert(List, Letters[Child.ClassName] .. Child.Name)
		end
	end
	if #List > 60 then
		List = { List[1], List[2], "...", List[#List], tostring(#List) }
	end
	print(Path .. " {" .. table.concat(List, ", ") .. "}")
	for _, Child in Children do
		Walk(Child, Path .. "/" .. Child.Name, Depth + 1)
	end
end
Walk(game:GetService("Stats"), "Stats", 0)
for _, Class in { "StatsItem", "ScreenshotHud", "NetworkPeer" } do
	local Found = game:FindFirstChildWhichIsA(Class, true)
	print("whichisa", Class, if Found then Found:GetFullName() else "none")
end

-- what each refuses, and what it takes
local function Try(Name, f)
	local Result = table.pack(pcall(f))
	for Index = 1, Result.n do
		Result[Index] = tostring(Result[Index])
	end
	print("  " .. Name, table.concat(Result, " ", 1, Result.n))
end
local Stats = game:GetService("Stats")
local Held = { game:GetService("GuiService"):FindFirstChild("ScreenshotHud"), Stats.Network:FindFirstChild("Packets Thread"), (Stats :: any).Workspace.World, workspace.Terrain }
if Player then
	table.insert(Held, 2, game:GetService("NetworkClient"):FindFirstChild("ClientReplicator"))
end
for _, Instance_ in Held do
	local Parent = Instance_.Parent
	print(Instance_:GetFullName(), Instance_.Archivable)
	Try("new", function() return Instance.new(Instance_.ClassName) end)
	Try("fromExisting", function() return Instance.fromExisting(Instance_) end)
	Try("clone", function() return Instance_:Clone() end)
	Try("its parent", function() Instance_.Parent = Parent return Instance_.Parent == Parent end)
	Try("another", function() Instance_.Parent = workspace return Instance_.Parent end)
	Try("nil", function() Instance_.Parent = nil return Instance_.Parent end)
	Try("back", function() Instance_.Parent = Parent return Instance_.Parent == Parent end)
	Try("name", function() Instance_.Name = "Other" local Name = Instance_.Name Instance_.Name = "Same" return Name, Instance_.Name end)
	Try("child", function() local Folder = Instance.new("Folder") Folder.Parent = Instance_ local In = Folder.Parent == Instance_ Folder:Destroy() return In end)
	Try("value", function() return (Instance_ :: any):GetValue() end)
	Try("value string", function() return (Instance_ :: any):GetValueString() end)
	Try("display name", function() return (Instance_ :: any).DisplayName end)
	Try("destroy", function() Instance_:Destroy() return Instance_.Parent end)
	Try("left", function() return table.find(Parent:GetChildren(), Instance_) ~= nil end)
end
-- every service's Clone and Instance.fromExisting, and whether it is Archivable
local Groups, Order = {}, {}
for _, Service in Services do
	local Cloned, Clone = pcall(Service.Clone, Service)
	local Copied, Copy = pcall(Instance.fromExisting, Service)
	local Key = (if not Cloned then (if Clone == Service.Name .. " cannot be cloned" then "refused" else tostring(Clone)) elseif Clone then "copied" else "nil") .. " "
		.. (if not Copied then (if Copy == `Unable to create an Instance of type "{Service.ClassName}"` then "refused" else tostring(Copy)) else "copied") .. " " .. tostring(Service.Archivable)
	if not Groups[Key] then
		Groups[Key] = {}
		table.insert(Order, Key)
	end
	table.insert(Groups[Key], Service.Name)
end
for _, Key in Order do
	print("copies " .. Key .. " {" .. table.concat(Groups[Key], " ") .. "}")
end
for _, Name in { "PathfindingService", "HapticService", "GroupService", "ReflectionService", "EncodingService", "VirtualInputManager", "OpenCloudService" } do
	local Service = game:GetService(Name)
	Try("clone " .. Name, function() return Service:Clone() ~= nil end)
end
print("clone DataModel", (string.gsub(tostring(select(2, pcall(game.Clone, game))), game.Name, "<game>")))
