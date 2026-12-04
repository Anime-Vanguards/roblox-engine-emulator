-- physics: frames=90 context=server tags=touch,collision-groups,touches-use-collision-groups,workspace-settings
-- Blocks in a group that does not collide with the slab's group fall through it; a CanCollide-off block falls through beside them as a control. Capture with --touches-use-collision-groups on and off to see which Touched events fire.
local V = Vector3.new
local PhysicsService = game:GetService("PhysicsService")
PhysicsService:RegisterCollisionGroup("CovGhost")
PhysicsService:RegisterCollisionGroup("CovSlab")
PhysicsService:CollisionGroupSetCollidable("CovGhost", "CovSlab", false)

PH.part({ Name = "Floor", Size = V(60, 2, 20), Position = V(0, -1, 0), Anchored = true })
local slab = PH.part({ Name = "Slab", Size = V(40, 1, 10), Position = V(0, 8, 0), Anchored = true, CollisionGroup = "CovSlab" })
local function faller(name, x, props)
	props.Name, props.Size, props.Position = name, V(2, 2, 2), V(x, 14, 0)
	local part = PH.part(props)
	PH.trace(part)
	return part
end
PH.watch(slab.Touched, "slab-begin", function(other) return other.Name end)
PH.watch(slab.TouchEnded, "slab-end", function(other) return other.Name end)
faller("Ghost", -8, { CollisionGroup = "CovGhost" })
faller("GhostHeavy", 0, { CollisionGroup = "CovGhost", CustomPhysicalProperties = PhysicalProperties.new(3, 0.3, 0.5) })
faller("NoCollide", 8, { CanCollide = false })

PH.run()
PhysicsService:UnregisterCollisionGroup("CovGhost")
PhysicsService:UnregisterCollisionGroup("CovSlab")
