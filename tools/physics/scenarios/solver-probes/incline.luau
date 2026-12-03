-- physics: frames=90 context=server tags=contact,friction,sleep,solver-probe studio-version=0.747
-- Boxes on 20, 25 and 28 degree inclines with friction 0.5 (tan = 0.364, 0.466, 0.532). Nextgen: the first two stick
-- with a slow compliance creep and sleep, the third slides at g (sin - 0.5 cos).
workspace.Gravity = 196.2
for i, angle in { 20, 25, 28 } do
	local cf = CFrame.new(0, 20, (i - 2) * 30) * CFrame.Angles(0, 0, math.rad(angle))
	local material = PhysicalProperties.new(1, 0.5, 0, 1, 1)
	PH.part({ Anchored = true, Size = Vector3.new(60, 2, 20), CFrame = cf * CFrame.new(0, -1, 0), CustomPhysicalProperties = material })
	PH.trace(PH.part({ Size = Vector3.new(2, 2, 2), CFrame = cf * CFrame.new(0, 1, 0), CustomPhysicalProperties = material }), "deg" .. angle)
end
PH.run(90)
