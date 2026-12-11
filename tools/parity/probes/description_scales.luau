-- How Players:CreateHumanoidModelFromDescription(Async) scales the R15 body by a HumanoidDescription's scales (src/lua/rigs.luau,
-- "Characters" in docs/engine.md): for each description, the Humanoid's scale values and HipHeight, each part's Size, Color and
-- attachments' positions, and the ball sockets' friction torques (HipHeight and the torques on lines of their own: r-engine computes
-- them within a float step or two).
local Players = game:GetService("Players")
local function Vec(V)
	return P.f32s(V.X, V.Y, V.Z)
end
local CASES = {
	{ "default", {} },
	{ "type0", { BodyTypeScale = 0 } },
	{ "type0-prop0", { BodyTypeScale = 0, ProportionScale = 0 } },
	{ "type1-prop0", { BodyTypeScale = 1, ProportionScale = 0 } },
	{ "type1", { BodyTypeScale = 1 } },
	{ "type0.5-prop0.5", { BodyTypeScale = 0.5, ProportionScale = 0.5 } },
	{ "type0-sized", { BodyTypeScale = 0, HeightScale = 1.05, WidthScale = 0.75, DepthScale = 0.85, HeadScale = 0.95 } },
	{ "sized", { HeightScale = 1.05, WidthScale = 0.75, DepthScale = 0.85, HeadScale = 0.95 } },
	{ "large", { HeightScale = 2, WidthScale = 2, DepthScale = 2, HeadScale = 2, BodyTypeScale = 2, ProportionScale = -1 } },
	{ "coloured", { HeadColor = Color3.new(1, 0, 0), TorsoColor = Color3.new(0, 1, 0), LeftArmColor = Color3.new(0, 0, 1), RightArmColor = Color3.new(1, 1, 0), LeftLegColor = Color3.new(0, 1, 1), RightLegColor = Color3.new(1, 0, 1) } },
}
for _, Case in CASES do
	local Description = Instance.new("HumanoidDescription")
	for Key, Value in Case[2] do
		local Set, Problem = pcall(function()
			Description[Key] = Value
		end)
		if not Set then
			print(Case[1] .. " " .. Key .. " " .. P.err(Problem))
		end
	end
	local Ok, Rig = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(Description, Enum.HumanoidRigType.R15)
	end)
	if not Ok then
		print(Case[1] .. " error " .. P.err(Rig))
		continue
	end
	local Humanoid = Rig:FindFirstChildOfClass("Humanoid")
	local Values = {}
	for _, X in Humanoid:GetChildren() do
		if X:IsA("NumberValue") then
			table.insert(Values, X.Name .. "=" .. P.f32(X.Value))
		end
	end
	print(Case[1] .. " values " .. table.concat(Values, " "))
	print(Case[1] .. " hip " .. P.f32(Humanoid.HipHeight))
	local Frictions = {}
	for _, Part in Rig:GetChildren() do
		if Part:IsA("BasePart") then
			local Line = { Case[1], Part.Name, "size", Vec(Part.Size), "colour", P.f32s(Part.Color.R, Part.Color.G, Part.Color.B) }
			for _, X in Part:GetDescendants() do
				if X:IsA("Attachment") then
					table.insert(Line, X.Name .. "=" .. Vec(X.Position))
				elseif X:IsA("BallSocketConstraint") then
					table.insert(Frictions, Part.Name .. "=" .. P.f32(X.MaxFrictionTorque))
				elseif X:IsA("Vector3Value") and X.Name == "OriginalSize" then
					table.insert(Line, "original=" .. Vec(X.Value))
				elseif X:IsA("Motor6D") then
					table.insert(Line, "C0=" .. Vec(X.C0.Position) .. " C1=" .. Vec(X.C1.Position))
				end
			end
			print(table.concat(Line, " "))
		end
	end
	print(Case[1] .. " friction " .. table.concat(Frictions, " "))
end
