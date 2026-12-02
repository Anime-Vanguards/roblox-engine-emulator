-- physics: frames=9 context=client tags=touch,filters studio-version=0.747
workspace.Gravity = 0
local p = PH.part({ Name = "Probe", Position = Vector3.new(0, 100, 0), CanCollide = false, Anchored = true })
PH.trace(p)
local function state(label)
	local t = p:FindFirstChildOfClass("TouchTransmitter")
	PH.note(label, if t then t.Name else "-")
end
state("new")
local begin, finish = p.Touched, p.TouchEnded
state("read")
local a = finish:Connect(function() end)
state("end-connected")
a:Disconnect()
state("disconnected")
local b = begin:Once(function() end)
state("once")
local transmitter = p:FindFirstChildOfClass("TouchTransmitter")
if transmitter then transmitter:Destroy() end
state("deleted")
PH.note("connection-after-delete", b.Connected)
local c = begin:Connect(function() end)
state("reconnected")
p.CanTouch = false
state("muted")
PH.note("connections-muted", tostring(b.Connected) .. " " .. tostring(c.Connected))
for _, pair in { { "begin", begin }, { "end", finish } } do
	local ok, value = pcall(function() return pair[2]:Connect(function() end) end)
	local detail = if ok then tostring(value.Connected) else tostring(value):match("[^:]+$") or tostring(value)
	PH.note(pair[1] .. "-muted-result", string.gsub(detail, "^%s+", ""))
	if ok then value:Disconnect() end
end
p.CanTouch = true
state("enabled")
local waitThread = task.spawn(function() begin:Wait() end)
state("wait")
task.cancel(waitThread)
PH.at(2, function() state("later") end)
PH.run()
b:Disconnect()
c:Disconnect()
