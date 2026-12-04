-- physics: frames=30 context=server tags=weldconstraint,weld,assembly-pose,cframe,weld-place,rootpriority
-- Weld-place rule, which side moves (CORE-O follow-up to weld-place): a rotated cylinder (Part0) and a rotated ball (Part1) at non-dyadic positions are joined and fall free; RootPriority 1 on one part picks the assembly root. Part1Root and Part0Root: WeldConstraint with Part0 and Part1 set before Parent. ParentFirst: Parent set first, then Part0, then Part1 (Part1 root). Identity: unrotated parts at dyadic positions (Part1 root), the exact round-trip control. InFlight: both parts fall from rest and the weld is parented at PH5 (Part1 root). ClassicWeld: a Weld with C0 = Part0:Inverse() * Part1 and C1 identity (Part1 root). AnchoredPart1: Part1 anchored, Part0 free. Both parts' CFrames and the assembly root are noted right after the joint is complete.
local V = Vector3.new
local function note(label, p)
	PH.note(label .. " " .. p.Name, string.format(string.rep("%.9g ", 12), p.CFrame:GetComponents()))
end
local function pair(name, z, identity)
	local body = PH.part({ Name = name .. "Body", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Wood })
	body.Size = V(1, 1, 1)
	local ball = PH.part({ Name = name .. "Ball", Shape = Enum.PartType.Ball, CanCollide = false, Material = Enum.Material.Rubber })
	ball.Size = V(1, 1, 1)
	if identity then
		body.CFrame = CFrame.new(0, 4, z)
		ball.CFrame = CFrame.new(2, 4.5, z)
	else
		body.CFrame = CFrame.new(37.3, 14.7, z + 0.3) * CFrame.Angles(math.rad(-15), math.rad(30), math.rad(-15))
		ball.CFrame = CFrame.new(39.1, 15.3, z + 0.3) * CFrame.Angles(math.rad(30), math.rad(5), math.rad(-45))
	end
	return body, ball
end
local function done(name, body, ball)
	note("joined", body)
	note("joined", ball)
	PH.note(name .. " root", body.AssemblyRootPart.Name)
end
local function weldConstraint(body, ball)
	local c = Instance.new("WeldConstraint")
	c.Part0, c.Part1 = body, ball
	c.Parent = body
end

local lanes = {
	Part1Root = function(name, z)
		local body, ball = pair(name, z)
		body.RootPriority, ball.RootPriority = 0, 1
		weldConstraint(body, ball)
		done(name, body, ball)
		return body, ball
	end,
	Part0Root = function(name, z)
		local body, ball = pair(name, z)
		body.RootPriority, ball.RootPriority = 1, 0
		weldConstraint(body, ball)
		done(name, body, ball)
		return body, ball
	end,
	ParentFirst = function(name, z)
		local body, ball = pair(name, z)
		body.RootPriority, ball.RootPriority = 0, 1
		local c = Instance.new("WeldConstraint")
		c.Parent = body
		c.Part0 = body
		c.Part1 = ball
		done(name, body, ball)
		return body, ball
	end,
	Identity = function(name, z)
		local body, ball = pair(name, z, true)
		body.RootPriority, ball.RootPriority = 0, 1
		weldConstraint(body, ball)
		done(name, body, ball)
		return body, ball
	end,
	InFlight = function(name, z)
		local body, ball = pair(name, z)
		body.RootPriority, ball.RootPriority = 0, 1
		PH.at(5, function()
			weldConstraint(body, ball)
			done(name, body, ball)
		end)
		return body, ball
	end,
	ClassicWeld = function(name, z)
		local body, ball = pair(name, z)
		body.RootPriority, ball.RootPriority = 0, 1
		local w = Instance.new("Weld")
		w.C0 = body.CFrame:Inverse() * ball.CFrame
		w.C1 = CFrame.new()
		w.Part0, w.Part1 = body, ball
		w.Parent = body
		done(name, body, ball)
		return body, ball
	end,
	AnchoredPart1 = function(name, z)
		local body, ball = pair(name, z)
		ball.Anchored = true
		weldConstraint(body, ball)
		done(name, body, ball)
		return body, ball
	end,
}
for i, name in { "Part1Root", "Part0Root", "ParentFirst", "Identity", "InFlight", "ClassicWeld", "AnchoredPart1" } do
	local body, ball = lanes[name](name, 10 * (i - 1))
	if not body:IsGrounded() then body:SetNetworkOwner(nil) end
	if not ball:IsGrounded() then ball:SetNetworkOwner(nil) end
	PH.trace(body)
	PH.trace(ball)
end
PH.run()
