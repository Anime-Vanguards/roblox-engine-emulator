-- physics: frames=120 context=server tags=truss,shapes,drop
-- Three TrussParts with Style AlternatingSupports, BridgeStyleSupports and NoSupports drop edge-first onto a plate.
local V = Vector3.new
PH.part({ Name = "Plate", Size = V(60, 2, 20), Position = V(0, -1, 0), Anchored = true })
for i, style in { Enum.Style.AlternatingSupports, Enum.Style.BridgeStyleSupports, Enum.Style.NoSupports } do
	local truss = PH.part({ ClassName = "TrussPart", Name = style.Name, Size = V(2, 6, 2), CFrame = CFrame.new(-12 + 12 * (i - 1), 6, 0) * CFrame.Angles(0, 0, math.rad(60)) })
	truss.Style = style
	PH.trace(truss)
end

PH.run()
