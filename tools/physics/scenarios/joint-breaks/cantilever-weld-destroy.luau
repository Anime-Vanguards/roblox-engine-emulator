-- physics: frames=90 context=server tags=weld,joints,break,load
-- A beam welded by one end to an anchored post loses its Weld while a block rests on its free end; beam and block fall together.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(40, 2, 20), Position = V(0, -1, 0), Anchored = true })
local post = PH.part({ Name = "Post", Size = V(2, 10, 2), Position = V(-6, 5, 0), Anchored = true })
local beam = PH.part({ Name = "Beam", Size = V(10, 1, 2), Position = V(0, 9.5, 0) })
local weld = Instance.new("Weld")
weld.Part0, weld.Part1 = post, beam
weld.C0 = post.CFrame:ToObjectSpace(beam.CFrame)
weld.Parent = post
local block = PH.part({ Name = "Block", Size = V(2, 2, 2), Position = V(4, 11, 0) })
PH.trace(beam)
PH.trace(block)

PH.at(30, function() weld:Destroy() end)

PH.run()
