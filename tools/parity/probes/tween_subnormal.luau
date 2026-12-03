-- A tween through subnormal values: a NumberValue (a double) from 2^-1021 to 0 and a Vector3Value (floats) from 2^-125 and
-- 1.5 * 2^-126 to 0, which pass below the smallest normal number half and two thirds of the way. Whether any frame reads a value
-- strictly between the start and 0, whether one reads anything else, and the end; a tween of normal numbers beside them.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Start = math.ldexp(1, -1021)
local StartX, StartY = math.ldexp(1, -125), math.ldexp(3, -127)
local Number = Instance.new("NumberValue")
Number.Value = Start
local Vec = Instance.new("Vector3Value")
Vec.Value = Vector3.new(StartX, StartY, 1)
local Plain = Instance.new("NumberValue")
Plain.Value = 1
local Seen = { number = {}, x = {}, y = {}, plain = {} }
local function Mark(Into, Value, From)
	if Value == From then
		Into.start = true
	elseif Value == 0 then
		Into.zero = true
	elseif Value > 0 and Value < From then
		Into.between = true
	else
		Into.other = true
	end
end
local Connection = RunService.Heartbeat:Connect(function()
	local V = Vec.Value
	Mark(Seen.number, Number.Value, Start)
	Mark(Seen.x, V.X, StartX)
	Mark(Seen.y, V.Y, StartY)
	Mark(Seen.plain, Plain.Value, 1)
end)
local Info = TweenInfo.new(0.25, Enum.EasingStyle.Linear)
local Tween = TweenService:Create(Number, Info, { Value = 0 })
TweenService:Create(Vec, Info, { Value = Vector3.new(0, 0, 1) }):Play()
TweenService:Create(Plain, Info, { Value = 0 }):Play()
Tween:Play()
Tween.Completed:Wait()
task.wait()
task.wait()
Connection:Disconnect()
for _, Name in { "number", "x", "y", "plain" } do
	print(Name .. " between " .. tostring(Seen[Name].between == true) .. " other " .. tostring(Seen[Name].other == true))
end
print("end " .. P.num(Number.Value) .. " " .. P.f32s(Vec.Value.X, Vec.Value.Y) .. " " .. P.num(Plain.Value))
