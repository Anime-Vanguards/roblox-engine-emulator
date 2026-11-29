-- parity: loopback clients=2
-- The server writes every frame from its start, through the joins of two real clients (src/loopback/replicate.rs, a
-- session of several clients): a counter, an attribute, and parts it makes and destroys (each lives three frames). Once both
-- are in, the server stops and says where it stopped; each client's world then matches it, and what each saw change of the
-- counter only went up.
local Storage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
--- server
Players.CharacterAutoLoads = false
local Counter = Instance.new("IntValue")
Counter.Name = "Counter"
Counter.Parent = Storage
local Churn = Instance.new("Folder")
Churn.Name = "Churn"
Churn.Parent = Storage
local Writing = true
local Made = {}
task.spawn(function()
	local Step = 0
	while Writing do
		Step += 1
		Counter.Value = Step
		Churn:SetAttribute("Step", Step)
		local Part = Instance.new("Part")
		Part.Name = "C" .. Step
		Part.Anchored = true
		Part.Parent = Churn
		table.insert(Made, Part)
		if #Made > 3 then
			table.remove(Made, 1):Destroy()
		end
		task.wait()
	end
end)
P.players()
P.meet("ready")
Writing = false
for _ = 1, 3 do
	task.wait()
end
local Names = {}
for _, Part in Made do
	table.insert(Names, Part.Name)
end
Churn:SetAttribute("Final", Counter.Value .. " " .. table.concat(Names, ","))
print("stopped with " .. #Churn:GetChildren() .. " parts")
P.meet("stopped")
P.meet("end")
--- client
local Counter = Storage:WaitForChild("Counter", 30)
local Churn = Storage:WaitForChild("Churn", 30)
local Seen = {}
Counter.Changed:Connect(function(Value)
	table.insert(Seen, Value)
end)
P.meet("ready")
P.meet("stopped")
for _ = 1, 10 do
	task.wait()
end
local Final = Churn:GetAttribute("Final")
local Names = {}
for _, Part in Churn:GetChildren() do
	table.insert(Names, Part.Name)
end
table.sort(Names, function(A, B)
	return tonumber(string.sub(A, 2)) < tonumber(string.sub(B, 2))
end)
local Up = true
for Index = 2, #Seen do
	if Seen[Index] < Seen[Index - 1] then
		Up = false
	end
end
print("matches " .. tostring(Final == Counter.Value .. " " .. table.concat(Names, ",")) .. " step " .. tostring(Churn:GetAttribute("Step") == Counter.Value)
	.. " changes went up " .. tostring(Up) .. " saw some " .. tostring(#Seen > 0))
P.meet("end")
