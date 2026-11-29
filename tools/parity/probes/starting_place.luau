-- parity: place=studio
-- What a place Studio made holds that a session of it starts with: StarterPlayer's script folders and TextChatService's configurations
-- (a client lists them in an order of its session's).
local function Try(Name, f)
	local Result = table.pack(pcall(f))
	for Index = 1, Result.n do
		Result[Index] = tostring(Result[Index])
	end
	print("  " .. Name, table.concat(Result, " ", 1, Result.n))
end
for _, Case in {
	{ "TextChatService", "ChatWindowConfiguration", "ChatInputBarConfiguration", "BubbleChatConfiguration", "ChannelTabsConfiguration" },
	{ "StarterPlayer", "StarterPlayerScripts", "StarterCharacterScripts" },
} do
	local Service = game:GetService(Case[1])
	local Names = {}
	for _, Child in Service:GetChildren() do
		table.insert(Names, Child.ClassName .. ":" .. Child.Name)
	end
	table.sort(Names)
	print(Case[1] .. " {" .. table.concat(Names, " ") .. "}")
	for Index = 2, #Case do
		local Class = Case[Index]
		local Found = Service:FindFirstChildOfClass(Class)
		print(Found, (Service :: any)[Class] == Found, Service:FindFirstChild(Class) == Found, Found.Archivable)
		Try("new", function() return Instance.new(Class) end)
		Try("fromExisting", function() return Instance.fromExisting(Found) end)
		Try("clone", function() return Found:Clone() end)
		Try("its parent", function() Found.Parent = Service end)
		Try("another", function() Found.Parent = workspace end)
		Try("nil", function() Found.Parent = nil end)
		Try("name", function() Found.Name = "Other" local Name = Found.Name Found.Name = Class return Name end)
		Try("child", function() local Folder = Instance.new("Folder") Folder.Parent = Found local In = Folder.Parent == Found Folder:Destroy() return In end)
		Try("destroy", function() Found:Destroy() end)
		Try("left", function() return Found.Parent == Service end)
	end
end
print("whichisa", game:FindFirstChildWhichIsA("StarterCharacterScripts", true), (game:FindFirstChildWhichIsA("StarterPlayerScripts", true) :: any):IsA("StarterPlayerScripts"),
	(game:FindFirstChildWhichIsA("TextChatConfigurations", true) :: any).Parent)
