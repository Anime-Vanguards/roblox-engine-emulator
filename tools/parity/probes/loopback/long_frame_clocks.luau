-- parity: loopback
-- The two sides' clocks around a frame with more work than it lasts, one of the server's and then one of the client's: neither
-- side's GetServerTimeNow goes back, and what the server stamps after its long frame is not in the client's future.
local Storage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Held = Instance.new("Folder")
local function Work(Seconds)
	local From = os.clock()
	while os.clock() - From < Seconds do
		for _ = 1, 500 do
			local _ = Held.Name
		end
	end
end
local Back, Last = false, workspace:GetServerTimeNow()
RunService.Heartbeat:Connect(function()
	local Now = workspace:GetServerTimeNow()
	Back = Back or Now < Last - 0.005
	Last = Now
end)
--- server
local Player = P.player()
local Clock = Instance.new("RemoteEvent")
Clock.Name = "Clock"
Clock.Parent = Storage
P.meet("ready")
for _ = 1, 10 do
	task.wait()
end
local From = workspace:GetServerTimeNow()
Work(0.2)
local Target = workspace:GetServerTimeNow() + 0.3
task.wait(0.3)
print("a wait begun in the long frame ended early " .. tostring(workspace:GetServerTimeNow() < Target) .. ", a tenth late "
	.. tostring(workspace:GetServerTimeNow() > Target + 0.1) .. "; the clock went back " .. tostring(Back))
print("the work and the wait on the clock " .. tostring(workspace:GetServerTimeNow() - From >= 0.5))
Clock:FireClient(Player, workspace:GetServerTimeNow())
P.meet("sent")
P.meet("worked")
Clock:FireClient(Player, workspace:GetServerTimeNow())
P.meet("done")
--- client
local Clock = Storage:WaitForChild("Clock")
local Seen = {}
Clock.OnClientEvent:Connect(function(Server)
	table.insert(Seen, workspace:GetServerTimeNow() - Server)
end)
P.meet("ready")
P.meet("sent")
while #Seen < 1 do
	task.wait()
end
print("the server's stamp after its long frame: in the past " .. tostring(Seen[1] > -0.02) .. ", a quarter of a second old " .. tostring(Seen[1] > 0.25))
Work(0.2)
for _ = 1, 10 do
	task.wait()
end
P.meet("worked")
while #Seen < 2 do
	task.wait()
end
print("after the client's long frame: in the past " .. tostring(Seen[2] > -0.02) .. ", a quarter of a second old " .. tostring(Seen[2] > 0.25)
	.. "; the clock went back " .. tostring(Back))
P.meet("done")
