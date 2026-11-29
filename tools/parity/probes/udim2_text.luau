-- a string given where a method casts a UDim2: what is taken, and what it reads as (TweenPosition's end)
local Gui = Instance.new("ScreenGui")
local Player = game:GetService("Players").LocalPlayer
Gui.Parent = if Player then Player:WaitForChild("PlayerGui") else game:GetService("StarterGui")
local Frame = Instance.new("Frame")
Frame.Parent = Gui
for _, Text in {
	"{0, 1}, {0, 2}", "0, 1, 0, 2", "{0.5,1}{0.25,2}", "0,1,0", "0,1", "{1}{2}{3}{4}", "1 2 3 4", "1;2;3;4", ",,,", ",,", "", "x", "a,b,c,d", "a,b,c", "{0,1,2},{0,2}", "{a,1},{0,2}", "{0,1.7},{0,-2.7}", "1,2,3,4,5", "{1,2},{3,4},{5,6}", "{1,2},{3}", "{1},{2}",
	"[1,2],[3,4]", "{1,2}", "{ 1 , 2 } , { 3 , 4 }", "\t1,2,3,4", "1,,2,3", "{1;2};{3;4}", "{}{}{}{}", "{,},{,}", "{, 1}, {2, }", "1,2,3,x", "1,2,3,4x", "0x10,2,3,4", "nan,inf,3,4", "1e1,2,3,1e20", "{{1,2},{3,4}}", "1,2,3,", "}1,2,3,4{", "1.5,2.5,3.5,4.5", "-1,-2.5,-3,-4.5", "1,2\n3,4", "1,2\0,3,4",
} do
	Frame.Position = UDim2.new()
	local Done = false
	local Tweened, Problem = pcall(Frame.TweenPosition, Frame, Text, Enum.EasingDirection.Out, Enum.EasingStyle.Linear, 0.001, true, function()
		Done = true
	end)
	while Tweened and not Done do
		task.wait()
	end
	local At = Frame.Position
	print(`[{string.gsub(Text, "%c", "?")}] | {if Tweened then `{P.f32(At.X.Scale)} {At.X.Offset} {P.f32(At.Y.Scale)} {At.Y.Offset}` else P.err(Problem)}`)
end
Gui:Destroy()
