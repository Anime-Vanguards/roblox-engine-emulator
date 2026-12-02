-- physics: frames=11 context=server tags=touch,filters studio-version=0.747
workspace.Gravity = 0
local a = PH.part({ Name = "Sensor", Anchored = true, CanCollide = false, CanTouch = false, Position = Vector3.new(0, 60, 0), Size = Vector3.one * 3 })
local b = PH.part({ Name = "Body", CanCollide = false, Position = a.Position, Size = Vector3.one })
b:SetNetworkOwner(nil)
local refs = {}
local function listen(p, prop)
	local ok, conn = pcall(function() return PH.watch(p[prop], p.Name .. prop) end)
	PH.note(p.Name .. "-connect-" .. prop, if ok then tostring(conn.Connected) else tostring(conn):match("[^:]+$"))
	if ok then table.insert(refs, conn) end
end
listen(a, "Touched")
listen(a, "TouchEnded")
listen(b, "Touched")
listen(b, "TouchEnded")
local function read(label)
	PH.note(label, string.format("%s/%s/%d/%d", tostring(a:FindFirstChildOfClass("TouchTransmitter") ~= nil), tostring(b:FindFirstChildOfClass("TouchTransmitter") ~= nil), #a:GetTouchingParts(), #b:GetTouchingParts()))
end
read("created")
PH.at(2, function() a.CanTouch = true; read("enable") end)
PH.at(4, function() a.CanTouch = false; read("disable") end)
PH.at(6, function() a.CanTouch = true; read("reenable") end)
PH.at(8, function()
	local t = a:FindFirstChildOfClass("TouchTransmitter")
	if t then
		PH.watch(t.Destroying, "transmitter-destroying")
		PH.watch(t.AncestryChanged, "transmitter-parent", function(_, parent) return if parent then parent.Name else "-" end)
	end
	for _, c in refs do c:Disconnect() end
	read("disconnected")
	if t then
		PH.note("reparent-transmitter", pcall(function() t.Parent = a end))
		read("manual-transmitter")
	end
end)
PH.trace(b)
PH.run()
