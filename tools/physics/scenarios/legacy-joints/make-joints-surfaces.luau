-- physics: frames=90 context=server tags=legacy,joints
-- BasePart:MakeJoints and Model:MakeJoints by surface: an anchored Top with a free Hang resting against its bottom face, one
-- pair per case in a row. Each case sets one surface pair, which part calls MakeJoints, and CanQuery/CanCollide/CanTouch.
-- Notes list every joint each call made (class, name, parent, parts, C0, C1, Active); at frame 10 each Hang is given a spin
-- (3, 4, 0) rad/s, so a Rotate shows its axis, a Weld holds it still and no joint lets it fall.
local V = Vector3.new
local S = Enum.SurfaceType
workspace.Gravity = 196.2
local JS = game:GetService("JointsService")
local function f(c)
	local t = { c:GetComponents() }
	for i, v in t do
		t[i] = string.format("%.6g", v)
	end
	return table.concat(t, ",")
end
local cases = {
	-- name, Top.BottomSurface, Hang.TopSurface, caller ("hang", "top", "model"), flags {CanQuery, CanCollide, CanTouch}
	-- (or {"top"|"hang", CanQuery} for one part only), gap below Top
	{ "hinge-top", S.Hinge, S.Smooth, "hang" },
	{ "hinge-hang", S.Smooth, S.Hinge, "hang" },
	{ "hinge-top-calltop", S.Hinge, S.Smooth, "top" },
	{ "weld-top", S.Weld, S.Smooth, "hang" },
	{ "weld-hang", S.Smooth, S.Weld, "hang" },
	{ "glue-hang", S.Smooth, S.Glue, "hang" },
	{ "studs-inlet", S.Inlet, S.Studs, "hang" },
	{ "studs-smooth", S.Smooth, S.Studs, "hang" },
	{ "universal-hang", S.Smooth, S.Universal, "hang" },
	{ "motor-hang", S.Smooth, S.Motor, "hang" },
	{ "steppingmotor-hang", S.Smooth, S.SteppingMotor, "hang" },
	{ "smooth", S.Smooth, S.Smooth, "hang" },
	{ "hinge-noquery", S.Smooth, S.Hinge, "hang", { false, true, true } },
	{ "weld-noquery", S.Smooth, S.Weld, "hang", { false, true, true } },
	{ "weld-nocollide", S.Smooth, S.Weld, "hang", { true, false, true } },
	{ "weld-notouch", S.Smooth, S.Weld, "hang", { true, true, false } },
	{ "weld-allfalse", S.Smooth, S.Weld, "hang", { false, false, false } },
	{ "weld-top-noquery-only", S.Smooth, S.Weld, "hang", { "top", false } },
	{ "weld-hang-noquery-only", S.Smooth, S.Weld, "hang", { "hang", false } },
	{ "weld-gap-0.009", S.Smooth, S.Weld, "hang", nil, 0.009 },
	{ "weld-gap-0.02", S.Smooth, S.Weld, "hang", nil, 0.02 },
	{ "hinge-model", S.Smooth, S.Hinge, "model" },
}
local hangs = {}
for i, case in cases do
	local name, below, above, caller, flags, gap = case[1], case[2], case[3], case[4], case[5], case[6] or 0
	local x = (i - 11) * 8
	local parent = workspace
	local model
	if caller == "model" then
		model = Instance.new("Model")
		model.Name = "M" .. i
		model.Parent = workspace
		parent = model
	end
	local top = PH.part({ Name = "Top" .. i, Size = V(4, 1, 4), CFrame = CFrame.new(x, 20, 0), Anchored = true, BottomSurface = below, TopSurface = S.Smooth }, parent)
	local hang = PH.part({ Name = "Hang" .. i, Size = V(2, 1, 2), CFrame = CFrame.new(x, 19 - gap, 0), TopSurface = above, BottomSurface = S.Smooth }, parent)
	if flags and type(flags[1]) == "string" then
		local which = if flags[1] == "top" then top else hang
		which.CanQuery = flags[2]
	elseif flags then
		for _, p in { top, hang } do
			p.CanCollide, p.CanTouch = flags[2], flags[3]
			p.CanQuery = flags[1]
		end
	end
	local ok, err = pcall(function()
		if caller == "hang" then
			hang:MakeJoints()
		elseif caller == "top" then
			top:MakeJoints()
		else
			model:MakeJoints()
		end
	end)
	local found = {}
	local all = workspace:GetDescendants()
	for _, each in JS:GetDescendants() do
		table.insert(all, each)
	end
	for _, each in all do
		if (each:IsA("JointInstance") or each:IsA("WeldConstraint")) and (each.Part0 == top or each.Part1 == top or each.Part0 == hang or each.Part1 == hang) then
			local line = each.ClassName .. " '" .. each.Name .. "' @" .. (if each.Parent then each.Parent.Name else "nil")
				.. " p0=" .. (if each.Part0 then each.Part0.Name else "nil") .. " p1=" .. (if each.Part1 then each.Part1.Name else "nil")
			if each:IsA("JointInstance") then
				line ..= " C0=" .. f(each.C0) .. " C1=" .. f(each.C1) .. " active=" .. tostring(each.Active)
			end
			table.insert(found, line)
		end
	end
	PH.note("make:" .. name, (if ok then "ok" else "error " .. tostring(err)) .. " | " .. table.concat(found, " ; ") .. " | root=" .. (if hang.AssemblyRootPart then hang.AssemblyRootPart.Name else "nil"))
	PH.trace(hang, name)
	hangs[i] = hang
end
PH.at(10, function()
	for _, hang in hangs do
		hang.AssemblyAngularVelocity = V(3, 4, 0)
	end
end)
PH.run()
