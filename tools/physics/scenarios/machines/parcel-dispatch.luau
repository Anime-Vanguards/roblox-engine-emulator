-- physics: frames=205 context=server tags=conveyor,touch,teleport,weld,release studio-version=0.747
-- A parcel passes a muted reader. A second reader transfers it to another belt, where its arrival releases a ticket into a tray.

game:GetService("Players").CharacterAutoLoads = false

local V = Vector3.new
local function part(name, size, pos, anchored)
	return PH.part({ Name = name, Size = size, Position = pos, Anchored = anchored })
end
local function reader(name, x, z)
	local sensor = part(name, V(1, 3, 5), V(x, 1.5, z), true)
	sensor.CanCollide = false
	return sensor
end

local inbound = part("InboundBelt", V(30, 1, 6), V(0, -0.5, 0), true)
local outbound = part("OutboundBelt", V(25, 1, 6), V(0, -0.5, 12), true)
local muted = reader("MutedReader", -6, 0)
muted.CanTouch = false
local dispatch = reader("DispatchReader", 1, 0)
local register = reader("Register", 5, 12)
part("Stop", V(1, 4, 6), V(9, 2, 12), true)

local parcel = part("Parcel", V(2, 1.5, 2), V(-12, 0.8, 0), false)
local offset = CFrame.new(0, 0.95, 0)
local lid = part("Lid", V(1.6, 0.4, 1.6), (parcel.CFrame * offset).Position, false)
lid.CanCollide, lid.CanTouch = false, false
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1, weld.Parent = parcel, lid, parcel
parcel:SetNetworkOwner(nil)
local tray = part("Tray", V(4, 1, 4), V(7, -0.5, 20), true)
local ticket = part("Ticket", V(1.5, 0.4, 1), V(7, 5, 20), true)

local crossed, sent, released, caught = false, false, false, false
local mutedHits = 0
PH.watch(parcel.Touched, "parcel-contact", function(other)
	if other == muted then mutedHits += 1 end
	return other.Name
end)
PH.watch(dispatch.Touched, "dispatch", function(other)
	if other == parcel and not sent then
		sent = true
		parcel.CFrame = CFrame.new(-7, 3, 12)
		parcel.AssemblyLinearVelocity = Vector3.zero
		parcel.AssemblyAngularVelocity = Vector3.zero
	end
	return other.Name
end)
PH.watch(register.Touched, "register", function(other)
	if other == parcel and sent and not released then
		released = true
		ticket.Anchored = false
		ticket:SetNetworkOwner(nil)
	end
	return other.Name
end)
PH.watch(tray.Touched, "ticket-tray", function(other)
	if other == ticket then caught = true end
	return other.Name
end)
PH.at(5, function()
	inbound.AssemblyLinearVelocity = V(14, 0, 0)
	outbound.AssemblyLinearVelocity = V(14, 0, 0)
end)
for frame = 6, 130 do
	PH.at(frame, function()
		if not sent and math.abs(parcel.Position.X - muted.Position.X) < 0.5 then crossed = true end
	end)
end
PH.trace(parcel, "parcel")
PH.trace(lid, "lid")
PH.trace(ticket, "ticket")
PH.at(205, function()
	PH.note("crossed-muted-reader", if crossed then 1 else 0)
	PH.note("muted-contacts", mutedHits)
	PH.note("dispatched", if sent then 1 else 0)
	PH.note("released", if released then 1 else 0)
	PH.note("ticket-caught", if caught then 1 else 0)
	PH.note("lid-offset-error", (lid.Position - (parcel.CFrame * offset).Position).Magnitude)
end)
PH.run(205)
