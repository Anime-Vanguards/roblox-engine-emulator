# Physics scenarios

| Scenario | What it checks | Tags |
| --- | --- | --- |
| `assemblies/anchor-moving-tip` | Anchor the tip of a falling assembly and trace the motion of its former root. | `assemblies`, `weld`, `mutation` |
| `assemblies/break-weld-in-flight` | Break a spinning weld during free fall and trace the two independent bodies. | `assemblies`, `weld`, `mutation` |
| `assemblies/compound-weld` | Drop a stepped Weld compound onto a floor and track both ends through impact. | `assemblies`, `impact`, `weld` |
| `assemblies/compound-weldconstraint` | Drop a stepped WeldConstraint compound onto a floor and track both ends through impact. | `assemblies`, `impact`, `weld` |
| `assemblies/pivot-falling-model` | Move and turn a falling model with PivotTo and check the welded tip's local offset. | `assemblies`, `pivot`, `weld` |
| `assemblies/release-anchored-tip` | Release an anchored tip and trace both pieces through the first free frames. | `assemblies`, `weld`, `mutation` |
| `assemblies/reroot-priority` | Raise the tip's root priority during flight and check which part owns the assembly. | `assemblies`, `weld`, `mutation` |
| `assemblies/teleport-root` | Teleport a falling assembly by its root and track both poses and velocities. | `assemblies`, `weld`, `mutation` |
| `assemblies/teleport-tip` | Teleport the non-root tip during flight and measure the root's resulting motion. | `assemblies`, `weld`, `mutation` |
| `assemblies/two-compounds-weld` | Collide two free Weld compounds at unequal speeds and trace their separation and spin. | `assemblies`, `weld`, `impact` |
| `assemblies/two-compounds-weldconstraint` | Collide two free WeldConstraint compounds at unequal speeds and trace their separation and spin. | `assemblies`, `weld`, `impact` |
| `bounce-pads/elastic-pad-hops` | A ball moving at 14 studs/s sideways drops onto the first of three elastic pads (elasticity 1, ElasticityWeight 100) set 2 studs apart and hops along them, then lands on a dead floor (elasticity 0, weight 100) past the last pad. A second lane does the same with a 1.5-stud block. | `bounce-pad`, `bounce`, `custom-properties`, `restitution`, `ball` |
| `bounce-pads/elastic-pad-weights` | Five bounce pads (anchored 8 x 1 x 8 plates) with a part dropped on each from 15 studs. Lanes: an elastic pad whose ElasticityWeight 100 outweighs a plastic block; an elastic pad under a dead block whose weight is 100; elastic pad and dead block at equal weights; 0.8 and 0.2 at weight 20 each; and an elastic pad with both weights 100 under a plastic ball. | `bounce-pad`, `bounce`, `custom-properties`, `weights`, `restitution` |
| `bounce-pads/touched-impulse-chain` | Two launch pads 40 studs apart. Their Touched handlers call ApplyImpulse with mass x (40, 100, 0) on the first pad and mass x (-25, 80, 0) on the second, once per pad per part. A block and a ball dropped onto the first pad are thrown onto the second, thrown back, and land on the floor between the two. | `bounce-pad`, `touched`, `impulse`, `events` |
| `bounce-pads/touched-launch` | A jump pad: an anchored 6 x 0.4 x 6 plate on a floor whose Touched handler sets AssemblyLinearVelocity to 110 studs/s up, once per part. A block dropped from 6 studs at the start, a low-friction 2 x 1 x 2 sled sliding in at 30 studs/s from PH20 and a ball rolling in at 15 studs/s are each launched when they first touch the pad, then fall back and settle. | `bounce-pad`, `touched`, `velocity-write`, `events` |
| `bounce/ball-on-ball-centred` | Strike a free 2-stud ball at a lateral offset of 0 studs and trace both velocities. | `bounce`, `ball`, `impact` |
| `bounce/ball-on-ball-glancing` | Strike a free 2-stud ball at a lateral offset of 1.3 studs and trace both velocities. | `bounce`, `ball`, `impact` |
| `bounce/ball-on-ball-unequal-radii` | Strike a free 6-stud ball at a lateral offset of 0.4 studs and trace both velocities. | `bounce`, `ball`, `impact` |
| `bounce/custom-elastic` | Drop a ball on a plate with custom elasticity 1 on both surfaces. | `bounce`, `custom-properties`, `restitution` |
| `bounce/custom-inelastic` | Drop a ball on a plate with custom elasticity 0 on both surfaces. | `bounce`, `custom-properties`, `restitution` |
| `bounce/custom-partial` | Drop a ball on a plate with custom elasticity 0.35 on both surfaces. | `bounce`, `custom-properties`, `restitution` |
| `bounce/first-impact-and-rest` | Compare two balls' first rebound speeds and measure how closely their resting heights agree. | `bounce`, `restitution`, `settling` |
| `bounce/low-speed-cutoff` | Approach a unit-elastic floor at five low normal speeds and trace which balls rebound. | `bounce`, `threshold`, `restitution` |
| `bounce/materials-foil` | Measure the first rebound for Foil, Metal, Grass, LeafyGrass, Sand, Fabric, Snow, Mud, Ground, Asphalt balls on matching surfaces. | `bounce`, `material`, `restitution` |
| `bounce/materials-leather` | Measure the first rebound for Leather, Plaster, Rubber balls on matching surfaces. | `bounce`, `material`, `restitution` |
| `bounce/materials-limestone` | Measure the first rebound for Limestone, Granite, Pavement, Brick, Pebble, Cobblestone, Rock, Sandstone, CorrodedMetal, DiamondPlate balls on matching surfaces. | `bounce`, `material`, `restitution` |
| `bounce/materials-plastic` | Measure the first rebound for Plastic, SmoothPlastic, Neon, Wood, WoodPlanks, Marble, Basalt, Slate, CrackedLava, Concrete balls on matching surfaces. | `bounce`, `material`, `restitution` |
| `bounce/materials-salt` | Measure the first rebound for Salt, Ice, Glacier, Glass, ForceField, Cardboard, Carpet, CeramicTiles, ClayRoofTiles, RoofShingles balls on matching surfaces. | `bounce`, `material`, `restitution` |
| `bounce/one-stud-boundary` | Compare speeds immediately below and above 1 stud/s at two elasticities on the same simulation clock. | `bounce`, `threshold`, `restitution` |
| `bounce/weights-body-dominant` | Measure rebound speed with floor and body elasticity weights of 1 and 100. | `bounce`, `weights`, `custom-properties` |
| `bounce/weights-body-zero` | Measure rebound speed with floor and body elasticity weights of 1 and 0. | `bounce`, `weights`, `custom-properties` |
| `bounce/weights-both-zero` | Measure rebound speed with floor and body elasticity weights of 0 and 0. | `bounce`, `weights`, `custom-properties` |
| `bounce/weights-equal` | Measure rebound speed with floor and body elasticity weights of 1 and 1. | `bounce`, `weights`, `custom-properties` |
| `bounce/weights-floor-dominant` | Measure rebound speed with floor and body elasticity weights of 100 and 1. | `bounce`, `weights`, `custom-properties` |
| `bounce/weights-floor-zero` | Measure rebound speed with floor and body elasticity weights of 0 and 1. | `bounce`, `weights`, `custom-properties` |
| `chaos/brick-panel` | A heavy ball hits a panel of 500 loose bricks. The count measures displacement across the whole wall. | `wall`, `impact`, `bricks`, `chaotic`, `perf` |
| `chaos/crossing-streams` | Two belts direct 72 blocks across the same landing area from perpendicular directions. | `collision`, `conveyor`, `traffic`, `chaotic`, `perf` |
| `chaos/funnel-pour` | Two hundred balls drain through four sloping funnel walls into a collection tray. | `funnel`, `particles`, `packing`, `chaotic`, `perf` |
| `chaos/hundred-link-chain` | A chain of 100 hinged links falls from horizontal around its fixed support. | `hinge`, `chain`, `island`, `chaotic`, `perf` |
| `chaos/mixed-stack` | A retracting base releases a tower of boxes, balls and cylinders onto a floor. | `tower`, `shapes`, `collapse`, `chaotic`, `perf` |
| `chaos/settling-shelves` | Three staggered shelves withdraw in succession and drop 96 blocks into one stack. | `collapse`, `cascade`, `stack`, `chaotic`, `perf` |
| `chaos/tilting-tray` | A servo tips a tray of eighty mixed parcels past its lip into a catch pan. | `tray`, `hinge`, `mixed-cargo`, `chaotic`, `perf` |
| `chaos/welded-clusters` | Sixty three-part welded clusters drop in alternating orientations and settle together. | `weld`, `assemblies`, `pile`, `chaotic`, `perf` |
| `characters/belt-boarding` | An R15 walker boards a crosswise conveyor, drifts sideways and walks off onto the landing. | `humanoid`, `conveyor`, `walk`, `r15`, `chaotic` |
| `characters/box-jump` | An R6 walker jumps onto a raised box and lands on its top. | `humanoid`, `jump`, `ledge`, `r6` |
| `characters/cape-gust` | A local outfit preview applies a gust to a hinged cape on an R6 mannequin. Its hem reaches the measuring gate and swings back after the gust ends. | `cosmetic`, `hinge`, `vector-force`, `contact` |
| `characters/crowd-crossing` | Two groups of 25 walkers converge from opposite sides and pass through the crossing. | `humanoid`, `crowd`, `contacts`, `r6`, `chaotic`, `perf` |
| `characters/ferry-passenger` | A standing R6 passenger rides a prismatic ferry across a gap. | `humanoid`, `ferry`, `prismatic`, `r6` |
| `characters/ledge-to-floor` | An R15 walker leaves a ledge, enters freefall and regains its footing on the lower floor. | `humanoid`, `fall`, `landing`, `r15` |
| `characters/loose-limbs-stairs` | Killing a rig with BreakJointsOnDeath frees its limbs to tumble down steps. | `humanoid`, `death`, `joints`, `stairs`, `chaotic` |
| `characters/pressure-push` | A game Explosion pushes a standing R15 rig sideways without breaking its joints. | `humanoid`, `explosion`, `recovery`, `r15`, `chaotic` |
| `characters/r15-corner-walk` | A code-built R15 walker takes a right-angle route and stops at the second waypoint. | `humanoid`, `waypoints`, `r15` |
| `characters/r6-corner-walk` | A code-built R6 walker takes a right-angle route and stops at the second waypoint. | `humanoid`, `waypoints`, `r6` |
| `characters/slope-summit` | An R6 walker moves up a continuous incline and stands on the summit. | `humanoid`, `slope`, `r6` |
| `characters/socket-ragdoll` | Replacing the limb motors with sockets keeps a tumbling ragdoll connected over the stairs. | `humanoid`, `ball-socket`, `stairs`, `chaotic` |
| `characters/staircase` | An R15 walker climbs eight steps to a platform. | `humanoid`, `stairs`, `r15` |
| `characters/tethered-prop-preview` | A local mannequin raises a tethered prop, opens its grip and drops the prop through a gate. The rope catches it above the floor. | `animation-constraint`, `weld`, `rope`, `accessory` |
| `characters/tipping-seat` | A seated rider stays with the seat as a hinge tips it forward. | `humanoid`, `seat`, `hinge`, `r6`, `chaotic` |
| `characters/trapdoor-belt` | A trapdoor opens under a standing R6 rider. The rider lands on a metal conveyor and travels with it without walking. | `humanoid`, `r6`, `freefall`, `conveyor`, `chaotic` |
| `controllers/climb-truss-over-top` | A ClimbController climbs a 6-stud TrussPart from PH5 with MovingDirection into it and runs out of truss at its top, beside a 4 x 1 x 4 ledge level with it; script hands back to the GroundController at PH70 with MovingDirection still into the truss. | `controllermanager`, `climbcontroller`, `sensor` |
| `controllers/climb-weak-force` | The ClimbController's MoveMaxForce is cut to 300, below the 2 x 2 x 1 root's weight (about 550), on a 20-stud TrussPart: the walker is told to climb from PH10 with MovingDirection into the truss, to hold from PH60, and goes back to the GroundController at PH80. | `controllermanager`, `climbcontroller`, `sensor` |
| `controllers/ground-slope-15` | A walker stands on an anchored 15-degree WedgePart slope (the GroundSensor reads a wedge, not a box), walks up it from PH20, stops at PH60, walks down from PH80 and stops at PH105. | `controllermanager`, `groundcontroller`, `walk`, `slope` |
| `controllers/ground-slope-40` | A walker stands on an anchored 40-degree WedgePart slope (the GroundSensor reads a wedge, not a box), walks up it from PH20, stops at PH60, walks down from PH80 and stops at PH105. | `controllermanager`, `groundcontroller`, `walk`, `slope` |
| `controllers/ground-up-direction-tilted` | ControllerManager.UpDirection is tilted 20 degrees off +Y (towards +X) while a walker stands on a flat floor: the GroundController balances the root towards the tilted up from PH1, the walker walks along -Z from PH40, and UpDirection goes back to +Y at PH70. | `controllermanager`, `groundcontroller`, `walk`, `balance` |
| `core-review/world-roots-client` | Trace gravity in Workspace and three WorldModel placements on the client, then move the viewport part into Workspace at frame 25. | `worldmodel`, `scope` |
| `core-review/world-roots-server` | Trace gravity in Workspace and three WorldModel placements on the server, then move the viewport part into Workspace at frame 25. | `worldmodel`, `scope` |
| `drop/ball-corner-high` | Drop a 28-stud ball beside the corner of a plate and trace the glancing contact. | `drop`, `contact`, `ball` |
| `drop/ball-corner-low` | Drop a 3.5-stud ball beside the corner of a plate and trace the glancing contact. | `drop`, `contact`, `ball` |
| `drop/ball-edge-high` | Drop a 9-stud ball beside the edge of a plate and trace the glancing contact. | `drop`, `contact`, `ball` |
| `drop/ball-edge-low` | Drop a 3.5-stud ball beside the edge of a plate and trace the glancing contact. | `drop`, `contact`, `ball` |
| `drop/ball-flat-high` | Drop a 200-stud ball vertically onto the middle of a flat plate. | `drop`, `contact`, `ball` |
| `drop/ball-flat-low` | Drop a 0.2-stud ball vertically onto the middle of a flat plate. | `drop`, `contact`, `ball` |
| `drop/ball-scale-corner` | Drop 0.2- and 200-stud balls at the plate corner, each from 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `ball` |
| `drop/ball-scale-edge` | Drop 0.2- and 200-stud balls at the plate edge, each from 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `ball` |
| `drop/ball-scale-face` | Drop 0.2- and 200-stud balls at the plate face, each from 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `ball` |
| `drop/block-corner-high` | Drop a block from 55 studs onto a plate with its corner facing down. | `drop`, `contact`, `block` |
| `drop/block-corner-low` | Drop a block from low clearance onto a plate with its corner facing down. | `drop`, `contact`, `block` |
| `drop/block-edge-high` | Drop a block from 55 studs onto a plate with its edge facing down. | `drop`, `contact`, `block` |
| `drop/block-edge-low` | Drop a block from low clearance onto a plate with its edge facing down. | `drop`, `contact`, `block` |
| `drop/block-flat-high` | Drop a block from 55 studs onto a plate in its default orientation. | `drop`, `contact`, `block` |
| `drop/block-flat-low` | Drop a block from low clearance onto a plate in its default orientation. | `drop`, `contact`, `block` |
| `drop/block-scale-corner` | Drop 0.2- and 200-stud blocks at the plate corner, each from 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `block`, `chaotic` |
| `drop/block-scale-edge` | Drop 0.2- and 200-stud blocks at the plate edge, each from 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `block`, `chaotic` |
| `drop/block-scale-face` | Drop 0.2- and 200-stud blocks at the plate face, each from 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `block` |
| `drop/cornerwedge-corner-high` | Drop a cornerwedge from 55 studs onto a plate with its corner facing down. | `drop`, `contact`, `cornerwedge` |
| `drop/cornerwedge-corner-low` | Drop a cornerwedge from low clearance onto a plate with its corner facing down. | `drop`, `contact`, `cornerwedge` |
| `drop/cornerwedge-edge-high` | Drop a cornerwedge from 55 studs onto a plate with its edge facing down. | `drop`, `contact`, `cornerwedge` |
| `drop/cornerwedge-edge-low` | Drop a cornerwedge from low clearance onto a plate with its edge facing down. | `drop`, `contact`, `cornerwedge` |
| `drop/cornerwedge-flat-high` | Drop a cornerwedge from 55 studs onto a plate in its default orientation. | `drop`, `contact`, `cornerwedge` |
| `drop/cornerwedge-flat-low` | Drop a cornerwedge from low clearance onto a plate in its default orientation. | `drop`, `contact`, `cornerwedge` |
| `drop/cornerwedge-scale-corner` | Drop 0.2- and 200-stud cornerwedges at the plate corner, each from 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `cornerwedge`, `chaotic` |
| `drop/cornerwedge-scale-edge` | Drop 0.2- and 200-stud cornerwedges at the plate edge, each from 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `cornerwedge`, `chaotic` |
| `drop/cornerwedge-scale-face` | Drop 0.2- and 200-stud cornerwedges at the plate face, each from 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `cornerwedge` |
| `drop/cylinder-corner-high` | Drop a tilted cylinder from 55 studs and trace its first rim contact and rotation. | `drop`, `contact`, `cylinder` |
| `drop/cylinder-corner-low` | Drop a tilted cylinder from low clearance and trace its first rim contact and rotation. | `drop`, `contact`, `cylinder` |
| `drop/cylinder-edge-high` | Drop a tilted cylinder from 55 studs and trace its first rim contact and rotation. | `drop`, `contact`, `cylinder` |
| `drop/cylinder-edge-low` | Drop a tilted cylinder from low clearance and trace its first rim contact and rotation. | `drop`, `contact`, `cylinder` |
| `drop/cylinder-flat-high` | Drop a cylinder from 55 studs onto a plate in its default orientation. | `drop`, `contact`, `cylinder` |
| `drop/cylinder-flat-low` | Drop a cylinder from low clearance onto a plate in its default orientation. | `drop`, `contact`, `cylinder` |
| `drop/cylinder-scale-corner` | Drop 0.2- and 200-stud cylinders at the plate corner, each from 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `cylinder`, `chaotic` |
| `drop/cylinder-scale-edge` | Drop 0.2- and 200-stud cylinders at the plate edge, each from 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `cylinder`, `chaotic` |
| `drop/cylinder-scale-face` | Drop 0.2- and 200-stud cylinders at the plate face, each from 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `cylinder` |
| `drop/small-cylinder-settling` | Drop small and large horizontal cylinders from the same bottom clearance and compare residual motion after contact. | `drop`, `cylinder`, `rest`, `scale` |
| `drop/tiny-ball-edge-clearance` | Drop four 0.2-stud balls at different distances from a plate edge and record which ones hit the lip. | `drop`, `scale`, `edge`, `ball` |
| `drop/truss-corner-high` | Drop a truss from 55 studs onto a plate with its corner facing down. | `drop`, `contact`, `truss` |
| `drop/truss-corner-low` | Drop a truss from low clearance onto a plate with its corner facing down. | `drop`, `contact`, `truss` |
| `drop/truss-edge-high` | Drop a truss from 55 studs onto a plate with its edge facing down. | `drop`, `contact`, `truss` |
| `drop/truss-edge-low` | Drop a truss from low clearance onto a plate with its edge facing down. | `drop`, `contact`, `truss` |
| `drop/truss-flat-high` | Drop a truss from 55 studs onto a plate in its default orientation. | `drop`, `contact`, `truss` |
| `drop/truss-flat-low` | Drop a truss from low clearance onto a plate in its default orientation. | `drop`, `contact`, `truss` |
| `drop/truss-scale-corner` | Drop 2- and 200-stud-tall trusses at the plate corner, from both 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `truss`, `chaotic` |
| `drop/truss-scale-edge` | Drop 2- and 200-stud-tall trusses at the plate edge, from both 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `truss`, `chaotic` |
| `drop/truss-scale-face` | Drop 2- and 200-stud-tall trusses at the plate face, from both 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `truss` |
| `drop/wedge-corner-high` | Drop a wedge from 55 studs onto a plate with its corner facing down. | `drop`, `contact`, `wedge` |
| `drop/wedge-corner-low` | Drop a wedge from low clearance onto a plate with its corner facing down. | `drop`, `contact`, `wedge` |
| `drop/wedge-edge-high` | Drop a wedge from 55 studs onto a plate with its edge facing down. | `drop`, `contact`, `wedge` |
| `drop/wedge-edge-low` | Drop a wedge from low clearance onto a plate with its edge facing down. | `drop`, `contact`, `wedge` |
| `drop/wedge-flat-high` | Drop a wedge from 55 studs onto a plate in its default orientation. | `drop`, `contact`, `wedge` |
| `drop/wedge-flat-low` | Drop a wedge from low clearance onto a plate in its default orientation. | `drop`, `contact`, `wedge` |
| `drop/wedge-scale-corner` | Drop 0.2- and 200-stud wedges at the plate corner, each from 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `wedge`, `chaotic` |
| `drop/wedge-scale-edge` | Drop 0.2- and 200-stud wedges at the plate edge, each from 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `wedge`, `chaotic` |
| `drop/wedge-scale-face` | Drop 0.2- and 200-stud wedges at the plate face, each from 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `wedge` |
| `events/awake-membership-writes` | Read the awake count inside anchor, unparent, reparent and destroy operations on one moving welded assembly. | `awake`, `sleep`, `weld`, `anchored` |
| `events/awake-visual-members` | Count moving, resting and reawakened welded assemblies with massive or massless followers whose physics flags are disabled. | `awake`, `sleep`, `weld`, `participation` |
| `events/explosion-assemblies` | Measure the first linear and angular velocity changes when a blast reaches one or both members of a welded pair. | `explosion`, `assemblies` |
| `events/explosion-bounds` | Report the part order and centre distances for a radius-10 blast at the faces and corners of boxes. | `explosion` |
| `events/explosion-contact-shapes` | Compare the blast’s hit distances at curved corners, wedge faces and exact tangency. | `explosion`, `touch`, `geometry` |
| `events/explosion-crater` | Compare every Rock and Water voxel after a crater and a spherical Air fill. | `explosion`, `terrain` |
| `events/explosion-entry` | Record Hit and ancestry through direct placement, storage, re-entry and expiry. | `explosion` |
| `events/explosion-extent` | Measure which centred slabs and cubes receive Hit as the part size and blast radius change. | `explosion` |
| `events/explosion-filters` | Test hit eligibility with each part flag and at the corners of a rotated rod. | `explosion`, `filters`, `geometry` |
| `events/explosion-joints` | Compare Hit and joint removal at several distances, joint fractions and pressures, including a protected model. | `explosion`, `joints` |
| `events/explosion-lifetime` | Measure client expiry and activation after reparenting a retained explosion. | `explosion`, `lifecycle` |
| `events/explosion-negative` | Read special property values and compare negative, zero and positive pressure on a free part, weld and Rock. | `explosion`, `joints`, `terrain` |
| `events/explosion-pulse` | Measure Hit timing and the first motion for free and anchored cubes across densities, distances and pressures. | `explosion` |
| `events/explosion-range` | Test the enclosing-radius cutoff at three blast radii and read back assigned property limits. | `explosion`, `limits` |
| `events/explosion-shapes` | Measure linear velocity and spin on blocks, a ball and a cylinder facing the blast along different axes. | `explosion` |
| `events/explosion-terrain` | Read rock occupancy before and after each ExplosionType at zero and positive pressure. | `explosion`, `terrain` |
| `events/fall-assembly-root` | Vary the root, mass distribution and weld order while the ends cross the height plane on different frames. | `fallen`, `assembly` |
| `events/fall-height` | Follow free, anchored and welded parts across the height plane, including their containing models and retained references. | `fallen`, `limits` |
| `events/fall-visual-members` | Follow both welded members through a height crossing or invalid motion, then read their retained poses after reparenting. | `fallen`, `assembly` |
| `events/filter-mask-contacts` | Follow sustained overlaps across used, unused and repeated mask writes on spinning or stationary singletons and welds. | `filters`, `touch`, `groups` |
| `events/filter-restart-order` | Track six sustained overlaps across repeated group mask writes, then swap which bodies spin. | `filters`, `touch`, `groups`, `sleep` |
| `events/filter-sleep-participants` | Identify which sleeping bodies wake after a mask write by anchoring each one and reading the awake count. | `filters`, `groups`, `awake`, `sleep` |
| `events/filter-switch-causes` | Record both touch endpoints while a local NoCollisionConstraint and collision groups change on separate frames. | `filters`, `touch`, `constraint` |
| `events/inertia` | Read the principal moments and inverse moments of nine free blocks, balls and cylinders. | `assembly`, `inertia` |
| `events/invalid-first-step` | Read ancestry, retained motion and the target after a rocket starts at its target center, with and without contact. | `fallen`, `mover` |
| `events/invalid-mass` | Read the parent, root and motion of singly and jointly invalid parts at creation, density changes and anchor release. | `fallen`, `sleep` |
| `events/invalid-mass-motion` | Read each member’s retained rotation and velocities after invalidating still or spinning single parts and welded pairs. | `fallen` |
| `events/invalid-publication` | Follow the pose, velocities and ancestry of a driven part through removal and reparenting. | `limits`, `removal` |
| `events/invalid-writes` | Read the pose and velocities immediately after nonfinite assignments to free, anchored and corrected parts. | `limits`, `removal` |
| `events/pair-filter` | Compare contact response and touch signals when collision groups or a NoCollisionConstraint change during contact. | `filters`, `touch` |
| `events/part-methods` | Read the client’s constraint members, grounding, collision eligibility, point velocity and torque conversions. | `assembly`, `filters` |
| `events/point-frame` | Resolve the root-frame arithmetic of point velocity at twelve points on rotated boxes. | `assembly`, `velocity` |
| `events/point-velocity` | Compare point velocity from both members of a rotated assembly at three world positions. | `assembly`, `velocity` |
| `events/removal-phase` | Record ancestry and simulation phases for fallen parts and their containing model. | `fallen`, `mover` |
| `events/touch-impact` | Compare contact start and release on a rebound for different sizes, shapes, incoming speeds and times of entry. | `touch`, `contact` |
| `events/touch-interest` | Change listeners and CanTouch during overlap and record the TouchInterest child. | `touch`, `filters` |
| `events/touch-lifecycle` | Trace TouchInterest across Connect, Disconnect, Once, Wait and manual removal on the client. | `touch`, `filters` |
| `events/touch-linked` | Compare immediate overlap readbacks and touch events for welded and collision-excluded pairs. | `touch`, `filters`, `query` |
| `events/touch-mute` | Mute and re-enable a sensor, then disconnect its last listener and try to reparent the old transmitter. | `touch`, `filters` |
| `events/touch-pair-order` | Record endpoint and handler order when three contacts begin and end in the same frame. | `touch`, `order` |
| `events/touch-phases` | Locate touch callbacks among PreSimulation, PostSimulation and Heartbeat for a crossing body. | `touch`, `contact` |
| `events/touch-query` | Read both sides of anchored overlaps at setup, exact tangency and a small penetration. | `touch`, `filters`, `query` |
| `events/touch-sleep` | Subscribe to a sleeping contact and move its floor while observing the events and awake count. | `touch`, `sleep` |
| `events/touch-solids` | Read touching parts at the faces and corners of cylinders, balls and wedges. | `touch`, `geometry` |
| `events/touch-teleport` | Move a sensor and body through contact and separation within and across simulation frames. | `touch`, `filters` |
| `events/touch-weld-rebuild` | Observe both touch receivers and overlap queries while an active weld merges or splits a persistently overlapping part. | `touch`, `weld`, `filters` |
| `far-origin/cutscene-props-50k` | Cutscene props staged 50,000 studs out, as a cutscene set far from the map would be: four debris blocks pushed by ApplyImpulse at PH10 from a point onto a floor, a lamp swinging on a 6-stud RopeConstraint from an anchored beam, and a 0.2-stud-thin panel falling flat. All client-side. | `far-origin`, `cutscene`, `free-fall`, `impulse`, `rope` |
| `far-origin/stack-roll-12k` | A small play area 12,000 studs out on X and Z: a three-block stack settles on a floor, a ball rolls across it at 12 studs/s, and a door on a motor hinge swings into the stack's top block. Far from the origin a float holds fewer bits after the point, so contact and joint positions round more coarsely. | `far-origin`, `stacking`, `rolling`, `hinge`, `motor` |
| `far-origin/cutscene-ramp-knocked-50k` | A cutscene beat staged 50,000 studs out on X and Z, client-side: a wedge ramp prop and a CornerWedge rest on a floor, and a crate (a 3-stud block with a 3 x 0.4 x 3 lid welded on top) sits beside them. At PH20 each is knocked loose by ApplyImpulseAtPosition at an upper corner, so they tip, tumble and slide to rest. | `far-origin`, `offset-com`, `cutscene`, `wedge`, `corner-wedge`, `weld`, `impulse` |
| `far-origin/mesh-prism-spin` | A right-triangle prism MeshPart (its centre of mass is off its bounding-box origin) spinning in flight with collisions off, at the origin, 10,000 and 50,000 studs out on X and Z, each spun at 12 rad/s about X and thrown up at 30 studs/s under normal gravity. | `far-origin`, `offset-com`, `spin`, `mesh`, `editable-mesh` |
| `far-origin/offset-com-spin-10k` | Bodies whose centre of mass is off their part origin, spinning and tumbling in flight 10,000 studs out on X and Z, with collisions off: a Wedge spinning about its X axis at 12 and at 24 rad/s, a Wedge turned 90 degrees about Y spinning about world Z, a CornerWedge tumbling about a skew axis, and a welded pair (a 2-stud block with a 1 x 1 x 3 block on one side) spinning about a skew axis; plus a plain Block with the same spin as the control. All are thrown up at 30 studs/s under normal gravity. | `far-origin`, `offset-com`, `spin`, `wedge`, `corner-wedge`, `weld` |
| `far-origin/offset-com-spin-50k` | Bodies whose centre of mass is off their part origin, spinning and tumbling in flight 50,000 studs out on X and Z, with collisions off: a Wedge spinning about its X axis at 12 and at 24 rad/s, a Wedge turned 90 degrees about Y spinning about world Z, a CornerWedge tumbling about a skew axis, and a welded pair (a 2-stud block with a 1 x 1 x 3 block on one side) spinning about a skew axis; plus a plain Block with the same spin as the control. All are thrown up at 30 studs/s under normal gravity. | `far-origin`, `offset-com`, `spin`, `wedge`, `corner-wedge`, `weld` |
| `filters/anchored-touch-tangency` | Query two anchored sensors at exact face contact and at 0.01 stud of overlap with one touch listener. | `filters`, `can-touch`, `query`, `tangency` |
| `filters/disable-floor` | Turn off collision on the support after landing and trace the box through the floor. | `filters`, `can-collide`, `touch` |
| `filters/enable-floor` | Enable a floor before contact and trace the moving box as the floor catches it. | `filters`, `can-collide`, `touch` |
| `filters/exclusion-neighbour` | Exclude a floor for one falling box while the same floor catches a neighbouring box. | `filters`, `constraint`, `pair-filter` |
| `filters/groups-collide` | Catch a falling box on a floor in a mutually colliding group. | `filters`, `collision-groups` |
| `filters/groups-pass` | Drop a box through a floor in a noncolliding group. | `filters`, `collision-groups` |
| `filters/groups-switch` | Disable collision between two registered groups after the box lands. | `filters`, `collision-groups` |
| `filters/no-collision-enabled` | Drop a box through its excluded floor pair. | `filters`, `constraint`, `can-collide` |
| `filters/no-collision-insert-after-rest` | Enable a pair exclusion below a resting box and trace its fall. | `filters`, `constraint`, `can-collide` |
| `filters/no-collision-released` | Disable a pair exclusion before the falling box reaches the floor. | `filters`, `constraint`, `can-collide` |
| `filters/sensor-can-touch-off` | Turn off CanTouch after connecting the sensor and query it during a crossing. | `filters`, `can-touch`, `touched`, `touch-ended`, `query` |
| `filters/sensor-no-listener` | Query an occupied noncolliding sensor without registering a touch listener. | `filters`, `can-touch`, `touched`, `touch-ended`, `query` |
| `filters/sensor-watched` | Watch a noncolliding sensor's entry and exit and query its overlaps while occupied and after exit. | `filters`, `can-touch`, `touched`, `touch-ended`, `query` |
| `filters/solid-touch-ended` | Lift a settled box off the floor and compare Touched and TouchEnded with GetTouchingParts. | `filters`, `touched`, `touch-ended`, `query` |
| `float-probes/tower-levels` | Create ten 2-stud cubes exactly touching on an anchored floor and trace every level for 12 frames to show which box-box contacts wait a tick. | `contact`, `stack`, `float` |
| `friction/breakaway-one-percent` | Place three boxes within one percent of the predicted static-friction angle and measure downslope travel. | `friction`, `static-friction`, `threshold` |
| `friction/diagonal-slide` | Launch three identical sliders at equal speed along X, Z and the diagonal and compare tangential velocity loss. | `friction`, `tangent` |
| `friction/marble-tray-land` | A 1.4-stud marble lands once on an anchored tray moving 18.77 studs/s sideways and 21.86 down, spinning 7.42 rad/s against its travel, then rolls out: the bounce's friction impulse sets its rolling speed. | `friction`, `marble`, `bounce`, `spin` |
| `friction/ramp-threshold-high` | Bracket the angle at which a resting box starts to slide with friction 0.85. | `friction`, `static-friction`, `ramp` |
| `friction/ramp-threshold-low` | Bracket the angle at which a resting box starts to slide with friction 0.16. | `friction`, `static-friction`, `ramp` |
| `friction/ramp-threshold-medium` | Bracket the angle at which a resting box starts to slide with friction 0.45. | `friction`, `static-friction`, `ramp` |
| `friction/side-push-concrete` | Push a resting box sideways on Concrete and track how far it travels. | `friction`, `impulse`, `slide` |
| `friction/side-push-ice` | Push a resting box sideways on Ice and track how far it travels. | `friction`, `impulse`, `slide` |
| `friction/slide-asphalt` | Launch Asphalt at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-basalt` | Launch Basalt at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-brick` | Launch Brick at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-cardboard` | Launch Cardboard at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-carpet` | Launch Carpet at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-ceramictiles` | Launch CeramicTiles at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-clayrooftiles` | Launch ClayRoofTiles at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-cobblestone` | Launch Cobblestone at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-concrete` | Launch Concrete at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-corrodedmetal` | Launch CorrodedMetal at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-crackedlava` | Launch CrackedLava at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-diamondplate` | Launch DiamondPlate at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-fabric` | Launch Fabric at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-foil` | Launch Foil at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-forcefield` | Launch ForceField at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-glacier` | Launch Glacier at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-glass` | Launch Glass at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-granite` | Launch Granite at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-grass` | Launch Grass at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-ground` | Launch Ground at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-ice` | Launch Ice at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-leafygrass` | Launch LeafyGrass at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-leather` | Launch Leather at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-limestone` | Launch Limestone at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-marble` | Launch Marble at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-metal` | Launch Metal at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-mud` | Launch Mud at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-neon` | Launch Neon at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-pavement` | Launch Pavement at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-pebble` | Launch Pebble at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-plaster` | Launch Plaster at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-plastic` | Launch Plastic at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-rock` | Launch Rock at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-roofshingles` | Launch RoofShingles at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-rubber` | Launch Rubber at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-salt` | Launch Salt at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-sand` | Launch Sand at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-sandstone` | Launch Sandstone at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-slate` | Launch Slate at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-smoothplastic` | Launch SmoothPlastic at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-snow` | Launch Snow at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-wood` | Launch Wood at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/slide-woodplanks` | Launch WoodPlanks at 30 studs/s across 43 material lanes and compare its displacement and remaining speed. | `friction`, `material`, `slide` |
| `friction/spin-footprints` | Spin a sphere, a flat cylinder and a box about the floor normal and measure their remaining angular speeds. | `friction`, `spin`, `contact` |
| `friction/spinning-top-rough` | Trace the loss of spin of an upright cylinder on a surface with friction 0.85. | `friction`, `spin` |
| `friction/spinning-top-slick` | Trace the loss of spin of an upright cylinder on a surface with friction 0.02. | `friction`, `spin` |
| `friction/weights-body-dominant` | Measure deceleration with floor and body friction weights of 1 and 100. | `friction`, `weights`, `custom-properties` |
| `friction/weights-body-zero` | Measure deceleration with floor and body friction weights of 1 and 0. | `friction`, `weights`, `custom-properties` |
| `friction/weights-both-zero` | Measure deceleration with floor and body friction weights of 0 and 0. | `friction`, `weights`, `custom-properties` |
| `friction/weights-equal` | Measure deceleration with floor and body friction weights of 1 and 1. | `friction`, `weights`, `custom-properties` |
| `friction/weights-floor-dominant` | Measure deceleration with floor and body friction weights of 100 and 1. | `friction`, `weights`, `custom-properties` |
| `friction/weights-floor-zero` | Measure deceleration with floor and body friction weights of 0 and 1. | `friction`, `weights`, `custom-properties` |
| `games/balancing-tray` | A servo shuttle brakes under a three-block tower. The upper block topples while the bottom rides in a pocket. | `prismatic`, `stack`, `braking`, `chaotic` |
| `games/block-extraction` | A lateral blow ejects the centre block from an alternating eight-layer tower. | `stack`, `friction`, `impulse`, `chaotic` |
| `games/cargo-separation` | An airborne carrier releases a parcel. The parcel collides with the tray while its carrier continues through it. | `weld`, `free-flight`, `impulse`, `catch` |
| `games/domino-fork` | A wide tile splits an incoming row into two rows. Both ends tip. | `domino`, `branch`, `contact`, `chaotic` |
| `games/domino-lane` | One push travels through 18 upright tiles to the last tile. | `domino`, `chain`, `contact`, `chaotic` |
| `games/domino-spiral` | A tile tips its neighbour along a tightening spiral that passes its starting point. | `domino`, `curve`, `contact`, `chaotic` |
| `games/drop-through-gates` | Two sliding gates release a token one floor at a time into the collector. | `gates`, `gravity`, `sequence` |
| `games/knockback-ring` | A game Explosion scatters eight counters. A later impulse sends one counter over the scoring ring. | `explosion`, `impulse`, `arena`, `chaotic` |
| `games/late-entry-bell` | An empty playfield gains a bell and two tokens during play. The falling ball rings the bell and releases the second token into a tray. | `idle`, `spawn`, `contact`, `release` |
| `games/marble-switchback` | A marble rolls off an upper shelf, reverses on the middle shelf and reaches the catch tray. | `ramps`, `marble`, `transfer`, `chaotic` |
| `games/mini-golf-bank` | A ball banks off a side rail and climbs an uphill green into a scoring zone. | `golf`, `bank`, `ramp`, `chaotic` |
| `games/obstacle-lane` | Three walkers take a lane around two obstacles while rolling balls knock over props in the side aisle. | `humanoid`, `waypoints`, `props`, `rolling`, `chaotic` |
| `games/peg-board` | Twenty-four marbles bounce through staggered rows of pegs into five bins. | `pegs`, `marbles`, `bins`, `chaotic` |
| `games/pendulum-cradle` | Four paired-rope bobs transfer a released swing to the far bob. | `rope`, `pendulum`, `impact`, `chaotic` |
| `games/platform-course` | A walker crosses a translating deck and a rotating platform to reach the finish pad. | `humanoid`, `obby`, `servo`, `rotor`, `chaotic` |
| `games/pool-break` | The cue ball breaks a rack of fifteen balls on a table enclosed by four cushions. | `pool`, `impact`, `rail`, `chaotic` |
| `games/putt-replay` | A local putting preview and a second ball play the same stroke from the same tee. Both fall into the cup. | `replay`, `impulse`, `rolling`, `contact` |
| `games/selective-barrier` | A belt drives two crates into one barrier. A NoCollisionConstraint lets one crate reach the goal while the barrier holds its neighbour. | `conveyor`, `pair-filter`, `contact` |
| `games/servo-flipper` | A servo flipper sweeps a ball across the table into a bumper. | `pinball`, `servo`, `contact`, `chaotic` |
| `games/shuffleboard` | A sliding disc hits a stationary scoring disc and moves it across the scoring line. | `pucks`, `friction`, `impact`, `chaotic` |
| `games/swing-gate-relay` | A rolling ball pushes a hinged gate aside and crosses the finish behind it. | `hinge`, `rolling`, `gate`, `contact`, `chaotic` |
| `games/ten-pin-lane` | A rolling ball strikes a triangular rack of ten free pins. | `bowling`, `rolling`, `impact`, `chaotic` |
| `games/tilt-board` | A falling weight tips a seesaw and lifts the ball off the other arm. | `balance`, `hinge`, `catch`, `chaotic` |
| `games/tilt-switchback` | A local tilt puzzle reverses its board when the marble touches an end. The marble rolls back and touches the opposite end. | `servo`, `rolling`, `contact`, `feedback` |
| `gravity/collidable-flight-control` | Fall through empty space beside an identical noncolliding block and record their separation under the same clock. | `gravity`, `free-flight`, `contact-control` |
| `gravity/default-flight` | Trace a freely moving 2-stud-wide block under 196.2 studs/s² of gravity. | `gravity`, `free-flight` |
| `gravity/gravity-increased-midflight` | Change gravity to 350 during a fall and record the change in acceleration. | `gravity`, `free-flight`, `property` |
| `gravity/gravity-off-midflight` | Change gravity to 0 during a fall and record the change in acceleration. | `gravity`, `free-flight`, `property` |
| `gravity/high-gravity` | Trace a freely moving 4-stud-wide block under 400 studs/s² of gravity. | `gravity`, `free-flight` |
| `gravity/impulse-angular` | Measure linear and angular response to ApplyAngularImpulse on a rectangular body. | `gravity`, `free-flight`, `impulse` |
| `gravity/impulse-centre` | Measure linear and angular response to ApplyImpulse on a rectangular body. | `gravity`, `free-flight`, `impulse` |
| `gravity/impulse-position-centre` | Measure linear and angular response to ApplyImpulseAtPosition on a rectangular body. | `gravity`, `free-flight`, `impulse` |
| `gravity/impulse-position-offset` | Measure linear and angular response to ApplyImpulseAtPosition at an offset. | `gravity`, `free-flight`, `impulse` |
| `gravity/quarter-gravity` | Trace a freely moving 0.2-stud-wide block under 49.05 studs/s² of gravity. | `gravity`, `free-flight` |
| `gravity/shared-clock-sizes` | Drop four collidable cubes on one clock and compare the per-frame displacement at equal launch velocity. | `gravity`, `free-flight`, `stepping` |
| `gravity/spin-oblique` | Trace the angular velocity and orientation of a freely spinning rectangular part. | `gravity`, `free-flight`, `velocity` |
| `gravity/spin-principal` | Trace the angular velocity and orientation of a freely spinning rectangular part. | `gravity`, `free-flight`, `velocity` |
| `gravity/thrown-apex` | Follow the ascent and descent of a thrown block. | `gravity`, `free-flight`, `velocity` |
| `gravity/upward-speed-bands` | Launch four cube sizes upward and use horizontal travel to measure the step size on either side of the apex. | `gravity`, `free-flight`, `stepping` |
| `gravity/velocity-after-parent` | Write linear and angular velocity after parenting and trace the first simulated step. | `gravity`, `free-flight`, `parenting`, `velocity` |
| `gravity/velocity-before-parent` | Write linear and angular velocity before parenting and trace the first simulated step. | `gravity`, `free-flight`, `parenting`, `velocity` |
| `gravity/weld-massless` | Apply an off-centre impulse to a welded body with a massless offset block and sample the centre of mass. | `gravity`, `free-flight`, `weld`, `impulse` |
| `gravity/weld-off-centre` | Apply an off-centre impulse to a welded body with a dense offset block and sample the centre of mass. | `gravity`, `free-flight`, `weld`, `impulse` |
| `gravity/zero-gravity` | Trace a freely moving 8-stud-wide block under 0 studs/s² of gravity. | `gravity`, `free-flight` |
| `kinematic/cframe-platform-horizontal` | Move an anchored platform in horizontal steps and trace the box resting on it. | `kinematic`, `platform`, `cframe` |
| `kinematic/cframe-platform-vertical` | Move an anchored platform in vertical steps and trace the box resting on it. | `kinematic`, `platform`, `cframe` |
| `kinematic/conveyor-forward` | Set an anchored belt's surface velocity to 13 studs/s, then stop it, and track its load. | `kinematic`, `conveyor`, `anchored` |
| `kinematic/conveyor-reverse` | Set an anchored belt's surface velocity to -15 studs/s, then stop it, and track its load. | `kinematic`, `conveyor`, `anchored` |
| `kinematic/descending-floor` | Lower a floor by repeated CFrame writes and trace the box's downward motion and the reported floor velocity. | `kinematic`, `cframe`, `platform` |
| `kinematic/sidewall-push` | Move a side wall across a fixed floor by CFrame and trace the displaced box. | `kinematic`, `cframe`, `platform` |
| `kinematic/velocity-drag-free` | Drive a box with a velocity write every frame and let friction stop it after release. | `kinematic`, `velocity`, `drag` |
| `kinematic/velocity-drag-wall` | Drive a box with a velocity write every frame against a wall. | `kinematic`, `velocity`, `drag` |
| `legacy-joints/make-joints-surfaces` | MakeJoints on a free part resting under an anchored one, one pair per surface case (Hinge, Weld, Glue, Studs/Inlet, Universal, Motor, SteppingMotor, Smooth), with CanQuery, CanCollide and CanTouch off in turn, a small gap, the other part calling and a Model calling. Notes list the joints each call made; each hanging part is spun at PH10. | `legacy`, `joints` |
| `legacy-joints/pairs-drive-and-break` | The legacy joint pairs (Glue, ManualGlue, ManualWeld, Snap, Rotate, RotateP, RotateV, Motor, VelocityMotor) hang from anchored hubs under gravity. At PH10 the Motor and VelocityMotor get DesiredAngle 1.2 at MaxVelocity 0.08; at PH60 they go back to -0.6. At PH90 the Glue, ManualGlue, Snap and ManualWeld joints are destroyed and their arms fall, and at PH110 every remaining joint's Part1 is set to nil. | `legacy`, `joints`, `motor`, `mutation`, `break` |
| `legacy-joints/pairs-drop` | A hub and an arm joined by each legacy joint class (Glue, ManualGlue, ManualWeld, Snap, Rotate, RotateP, RotateV, Motor, VelocityMotor), one pair per class in a row, are dropped from 6 studs onto a floor, the arm sticking out sideways. | `legacy`, `joints`, `impact` |
| `legacy-joints/pairs-thrown-spin` | The same legacy joint pairs (Glue, ManualGlue, ManualWeld, Snap, Rotate, RotateP, RotateV, Motor, VelocityMotor) float with no gravity and are spun at PH5: each hub gets AssemblyAngularVelocity (0, 0, 6) and each arm (2, 0, -6), spinning the two parts apart wherever the joint lets them. | `legacy`, `joints`, `spin` |
| `legacy-joints/rotate-hand-hung` | A Rotate made by hand holds a part under an anchored one: a vertical axis spun at PH10, the same with Part0 and Part1 swapped, disabled, and parented to JointsService, plus a bar swinging on an X-axis Rotate. Notes give each Rotate's Active. | `legacy`, `joints` |
| `legacy-parts/drop` | Legacy part classes and the deprecated Plane constraint: a SkateboardPlatform and a FlagStand (2 x 1 x 4) dropped from 6 studs onto a floor with a spin, and a 1-stud slider held by a Plane constraint (the deprecated alias of PlaneConstraint) to an anchored base 4 studs away, falling under gravity. | `legacy`, `impact`, `plane` |
| `legacy-parts/pushed` | The legacy part classes on a floor are pushed by velocity writes: the SkateboardPlatform and FlagStand (2 x 1 x 4, resting) get 25 studs/s along their length at PH10 and slide to rest, and the slider held by a deprecated Plane constraint to an anchored base gets (10, 10, 10) studs/s at PH10. | `legacy`, `friction`, `plane` |
| `legacy-parts/thrown-spin` | With no gravity, the SkateboardPlatform and FlagStand are thrown with spin (AssemblyLinearVelocity (0, 0, 8), AssemblyAngularVelocity (3, 5, 1)) and the slider on a deprecated Plane constraint gets (6, 6, 6) studs/s and a spin. | `legacy`, `spin`, `plane` |
| `limits/containment-nearest-face` | Offset two enclosed cubes to opposite sides of a slab and trace which face each exits. | `limits`, `depenetration`, `containment` |
| `limits/destroy-height-assembly` | Drop a vertical welded pair across the destruction boundary and record each part's last visible frame. | `limits`, `destroy-height`, `weld` |
| `limits/destroy-height-default` | Cross the default destruction height in free fall and trace an anchored control. | `limits`, `destroy-height` |
| `limits/destroy-height-write` | Attempt to raise the destruction height from a server script and cross the effective boundary. | `limits`, `destroy-height` |
| `limits/long-cylinder-containment` | Place two rotated boxes inside a long cylinder and measure how far they move toward its side and its end caps. | `limits`, `cylinder`, `containment`, `depenetration` |
| `limits/overlap-coincident` | Start two free cubes 2 studs inside one another in zero gravity and trace separation. | `limits`, `depenetration`, `chaotic` |
| `limits/overlap-deep` | Start two free cubes 1.6 studs inside one another in zero gravity and trace separation. | `limits`, `depenetration` |
| `limits/overlap-shallow` | Start two free cubes 0.06 studs inside one another in zero gravity and trace separation. | `limits`, `depenetration` |
| `limits/overlap-tolerance` | Compare three initial penetration depths in zero gravity and trace the displacement and reported velocity separately. | `limits`, `depenetration`, `velocity` |
| `limits/spawn-inside-wall` | Spawn a box inside an anchored wall after the simulation has started and trace its escape. | `limits`, `spawn`, `depenetration` |
| `limits/thick-wall-speed-inversion` | Compare two speeds at three starting clearances where the faster cube can stay on the near side of a thick wall. | `limits`, `phase`, `thin-wall` |
| `limits/thin-wall-starting-phase` | Vary starting clearance by fractions of a solver step and record which cubes clear each wall. | `limits`, `thin-wall`, `phase` |
| `limits/very-heavy` | Drop a block of density 100 and sample its actual mass and contact response. | `limits`, `density`, `impact` |
| `limits/very-light` | Drop a block of density 0.0001 and sample its actual mass and contact response. | `limits`, `density`, `impact` |
| `limits/wall-thick-fast` | Track a one-stud cube crossing the plane of a 9-stud wall at 850 studs/s. | `limits`, `speed`, `thin-wall` |
| `limits/wall-thin-extreme` | Track a one-stud cube crossing the plane of a 0.2-stud wall at 1600 studs/s. | `limits`, `speed`, `thin-wall` |
| `limits/wall-thin-fast` | Track a one-stud cube crossing the plane of a 0.2-stud wall at 850 studs/s. | `limits`, `speed`, `thin-wall` |
| `limits/wall-thin-slow` | Track a one-stud cube crossing the plane of a 0.2-stud wall at 28 studs/s. | `limits`, `speed`, `thin-wall` |
| `machines/animated-bin-loader` | A kinematic animation joint carries a welded parcel to a belt. Disabling the joint drops the parcel, and the belt feeds it into the receiving tray. | `animation-constraint`, `weld`, `conveyor`, `release` |
| `machines/belt-to-bin` | A belt drops six crates into a bin. Count the crates inside and those that touched its floor. | `conveyor`, `friction`, `catch`, `chaotic` |
| `machines/bridge-load-release` | Releasing both ropes at one end tips a loaded bridge, dropping four crates onto a lower floor. | `rope`, `bridge`, `cargo`, `chaotic` |
| `machines/counterweight-scoop` | A counterweighted arm lifts its tray and releases a loose token above the pivot. | `hinge`, `counterweight`, `cargo`, `chaotic` |
| `machines/drawbridge-crossing` | A servo lowers a raised bridge before a rolling ball crosses the gap to a landing. | `hinge`, `servo`, `bridge`, `chaotic` |
| `machines/lift-and-transfer` | A servo raises a loaded platform. A horizontal impulse unloads the crate onto a shelf. | `prismatic`, `servo`, `conveyor`, `chaotic` |
| `machines/marble-release-line` | A rolling marble topples a row of tiles. The last tile trips a latch that drops a weight onto a pad. | `marble`, `domino`, `latch`, `weight`, `chaotic` |
| `machines/overhead-pickup` | A passing carriage couples to a crate on contact, carries it over a gap and releases it onto the receiving platform. | `prismatic`, `weld`, `contact`, `chaotic` |
| `machines/pallet-wake-transfer` | Two welded pallets settle on separate shelves. Moving one shelf drops its pallet onto a belt while the other pallet stays parked. | `sleep`, `weld`, `conveyor`, `support`, `chaotic` |
| `machines/parcel-dispatch` | A parcel passes a muted reader. A second reader transfers it to another belt, where its arrival releases a ticket into a tray. | `conveyor`, `touch`, `teleport`, `weld`, `release` |
| `machines/part-fit-preview` | A local placement preview turns one bar to fit a slot. The turned bar reaches the tray while a broadside bar rests across a matching opening. | `alignment`, `release`, `clearance`, `contact` |
| `machines/passenger-elevator` | A powered elevator raises a standing passenger and two free crates together. | `elevator`, `prismatic`, `humanoid`, `cargo`, `chaotic` |
| `machines/pendulum-bricks` | A heavy suspended bob swings through a freestanding panel of 24 bricks. | `rope`, `pendulum`, `wall`, `chaotic` |
| `machines/pressure-platform` | Three crates load a guided spring scale. Removing the load lets the platform rebound. | `spring`, `prismatic`, `weight` |
| `machines/reciprocating-pusher` | A servo pusher transfers three parcels in successive strokes from a table to a lower tray. | `prismatic`, `pusher`, `contacts`, `chaotic` |
| `machines/rope-chain` | A sideways impulse draws the slack out of a hanging chain, then the top rope pays out. | `rope`, `chain`, `slack`, `perf` |
| `machines/rotor-pendulum` | A motor turns a crank with a freely swinging bob attached to its outer tip. | `motor`, `rope`, `pendulum`, `chaotic` |
| `machines/spring-chain` | Eight suspended masses transmit a sideways displacement through damped springs. | `spring`, `chain`, `perf` |
| `machines/spring-marble-hop` | A torsion spring turns a released paddle and lifts a marble through an overhead scoring zone. | `torsion-spring`, `hinge`, `contact`, `chaotic` |
| `machines/surface-motion-sorter` | Two parallel decks sort identical crates into different bins using surface velocity on one deck and scripted translation on the other. | `conveyor`, `kinematic`, `friction`, `catch`, `chaotic` |
| `machines/toothed-wheels` | A driven eight-tooth wheel turns an unpowered neighbour through tooth contact. | `hinge`, `motor`, `gear`, `chaotic` |
| `machines/torsion-paddle` | A freely rotating paddle returns to its reference orientation and rebounds at its angular stop. | `torsion`, `spring`, `stop`, `perf` |
| `machines/two-stage-chute` | A high belt drops parcels onto a lower belt moving across it, which feeds a collector. | `conveyor`, `gravity`, `transfer`, `chaotic` |
| `machines/winch-basket` | A shortening winch rope raises a basket with a loose block resting on its floor. | `rope`, `winch`, `cargo`, `chaotic` |
| `measure-constraints/alignment` | Position and orientation drives step through changes in responsiveness, force or torque cap, target frame and reaction. | `measurement`, `align-position`, `align-orientation` |
| `measure-constraints/alignment-gains` | Repeated position and orientation steps test discrete drive gains at eight responsiveness settings. | `measurement`, `alignment`, `gain` |
| `measure-constraints/animation-cap` | Non-kinematic AnimationConstraints pull free cubes toward anchored references with MaxForce and MaxTorque small enough to bind, one cap at zero, and a two-body pair. | `measurement`, `animationconstraint`, `caps` |
| `measure-constraints/animation-joint` | A dynamic animation joint and its kinematic control track translation and rotation with adjustable strengths and caps. | `measurement`, `animation`, `assembly` |
| `measure-constraints/animation-transform` | Non-kinematic AnimationConstraints hold free cubes at a Transform that is not the identity, set at birth or later, with turned attachments, a two-body pair and softer compliance. | `measurement`, `animationconstraint`, `transform` |
| `measure-constraints/applied-forces` | Constant and inverse-square forces and torques drive centred and offset attachments in three reference frames. | `measurement`, `vector-force`, `torque`, `line-force` |
| `measure-constraints/articulation-frames` | An oblique ball socket hits its swing and twist stops while a universal joint aligns initially parallel secondary axes. | `measurement`, `ball-socket`, `universal`, `joint-frame` |
| `measure-constraints/attachment-reads` | Read both animation attachment frames before stepping and as their parts re-enter the world. | `measurement`, `animation`, `attachments`, `joint-list` |
| `measure-constraints/axis-and-defaults` | Fresh torsion springs, rotated slider frames and a running winch expose default torque, axis alignment and live length. | `measurement`, `defaults`, `joint-frame`, `winch` |
| `measure-constraints/body-position-startup` | A transverse force measures each cube’s physical steps as BodyPosition force, gain, speed, size and mass vary. | `measurement`, `legacy`, `body-position`, `stepping` |
| `measure-constraints/chain-mass-ratio` | Two hanging chains take the same support displacement with tip-to-link mass ratios of 1 and 1,000. | `measurement`, `hinge`, `chain`, `mass-ratio` |
| `measure-constraints/chain-start-collidable` | All 100 links of the swinging chain report their pose and velocity over its first twelve callbacks. | `measurement`, `hinge`, `chain` |
| `measure-constraints/chain-start-free` | Each link reports the start of the contact-free server chain. | `measurement`, `hinge`, `chain` |
| `measure-constraints/client/articulation-boundary` | Matched chains vary span, branching, one joint type and tip mass around the three-link case. | `measurement`, `hinge`, `ball-socket`, `chain`, `cadence` |
| `measure-constraints/client/articulation-cadence` | Matched bare and instrumented chains of one to 64 links compare the physical step of the mechanism and a freely falling body. | `measurement`, `hinge`, `chain`, `cadence` |
| `measure-constraints/client/chain-start-free` | Each link reports the same chain's start on the playing client. | `measurement`, `hinge`, `chain` |
| `measure-constraints/control-edge-cases` | Taut winches reverse, ball sockets reach both twist stops, and legacy velocity drives step at low gain. | `measurement`, `winch`, `twist`, `legacy`, `step` |
| `measure-constraints/driven-joints` | Hinge, prismatic and cylindrical joints run passive, motor and servo drives against limits and two payload masses. | `measurement`, `hinge`, `slider`, `cylinder` |
| `measure-constraints/hidden-attachment-ends` | Paired hinges use queryable or fully hidden supports and welded followers through movement, disablement and reassignment. | `measurement`, `hinge`, `attachments`, `assembly` |
| `measure-constraints/hidden-hinge-wake` | A hinge starts moving a resting welded carrier when enabled with queryable or hidden endpoints. | `measurement`, `hinge`, `attachments`, `assembly`, `sleep` |
| `measure-constraints/joint-axes` | Ball sockets, universal joints and plane constraints receive linear and angular launches on free and locked axes. | `measurement`, `ball-socket`, `universal`, `plane` |
| `measure-constraints/joint-coordinate-reads` | Scripts read three joint coordinates immediately after editing their attachment frames, ancestry and enabled state. | `measurement`, `reads`, `hinge`, `prismatic`, `cylindrical` |
| `measure-constraints/joint-membership` | Unequal-mass pairs record active state, joint-list order and assembly roots while their attachments change. | `measurement`, `attachments`, `assembly` |
| `measure-constraints/joint-pair-contact` | Pairs of overlapping cubes record separation while a pivot is enabled, disabled, detached and reconnected. | `measurement`, `contact`, `hinge`, `ball-socket`, `universal` |
| `measure-constraints/joint-pair-free-axes` | Pivot arms and free sliders compare collisions with their own support and with a separate wall. | `measurement`, `contact`, `hinge`, `ball-socket`, `universal`, `prismatic`, `cylindrical` |
| `measure-constraints/joint-welded-contact` | Moving attachments onto welded markers tests which solid pair separates, reports touch signals and appears in an overlap query. | `measurement`, `contact`, `hinge`, `ball-socket`, `universal`, `touch`, `assembly` |
| `measure-constraints/legacy-movers` | Body movers record gain, saturation, force readbacks and the effect of detaching and reparenting their controller. | `measurement`, `legacy`, `body-mover` |
| `measure-constraints/loaded-winch` | Compare cable take-up on an empty pan, a pan carrying loose cargo and the same cargo welded to its pan. | `measurement`, `rope`, `winch`, `contact` |
| `measure-constraints/pair-collision` | Two falling blocks measure a named pair’s collision filter as its constraint switches on and off. | `measurement`, `no-collision` |
| `measure-constraints/pivot-loads` | Short and long hanging chains record load, drift and velocity at three positions before and after the support moves. | `measurement`, `hinge`, `mass-ratio` |
| `measure-constraints/pivot-mass-response` | Unequal-mass hinges, sockets and universal joints recover a two-stud gap or share an axial launch in both attachment orders. | `measurement`, `hinge`, `ball-socket`, `universal`, `mass-ratio` |
| `measure-constraints/pivot-offset-response` | Offset attachments on free cubes and tall boxes show how a pivot divides a two-stud gap between translation and rotation. | `measurement`, `hinge`, `ball-socket`, `universal`, `mass-ratio`, `attachments` |
| `measure-constraints/pivot-startup-stride` | Two free bodies fall and translate while a hinge, socket or universal joint closes an initial gap. | `measurement`, `hinge`, `ball-socket`, `universal`, `cadence` |
| `measure-constraints/pivot-startup-threshold` | Equal-mass pivots begin with signed gaps between 0.125 and 0.205 stud alongside a freely moving timing witness. | `measurement`, `hinge`, `ball-socket`, `universal`, `cadence` |
| `measure-constraints/rocket-propulsion` | A guided cube fires, aborts and restarts under different thrust caps, steering settings and target radii. | `measurement`, `legacy`, `rocket` |
| `measure-constraints/rocket-steering` | Bodies of different inertia turn toward fixed targets under axis torque caps. Text samples retain each pose through any non-finite motion and removal. | `measurement`, `legacy`, `rocket`, `steering` |
| `measure-constraints/rod-cone-slack` | Whether a rod cone limit that never engages changes its motion. | `measurement`, `rod`, `cone` |
| `measure-constraints/rod-cones` | Vary rod length and moving-body size while gravity loads a cone, then recover a tilt from rest. | `measurement`, `rod`, `cone` |
| `measure-constraints/rod-length-step` | Measure travel, gravity and scripted force on both ends of a moving rod as its length changes. | `measurement`, `rod`, `cadence`, `force` |
| `measure-constraints/rod-mass-and-grade` | Measure how two free cubes share a rod's length correction and a later axial impact across seven mass ratios and both attachment orders. | `measurement`, `rod`, `position`, `mass` |
| `measure-constraints/rod-recovery` | Measure how fast free, unequal and anchored endpoints return to the rod length at creation and after a length change. | `measurement`, `rod`, `position` |
| `measure-constraints/rod-shape-response` | Recover off-centre rod errors on rotated boxes, balls and cylinders with independent measurements of each shape’s inertia. | `measurement`, `rod`, `inertia` |
| `measure-constraints/servo-and-stops` | Three position step sizes reverse under two force budgets. Signed launches strike rotated hinge and slider stops. | `measurement`, `servo`, `angle-limit`, `slide-limit` |
| `measure-constraints/slack-winch` | An eight-stud winch closes on a five-stud gap while quiet and moving bodies receive the same target. | `measurement`, `rope`, `winch`, `sleep` |
| `measure-constraints/small-sphere-spring` | Compare capped springs on centred and offset attachments with a free off-centre impulse on Ice spheres. | `measurement`, `spring`, `impulse` |
| `measure-constraints/spring-rate-boundary` | Measure when a resting spring changes step rate as stiffness, damping and both endpoint masses vary. | `measurement`, `spring`, `cadence` |
| `measure-constraints/spring-rate-brackets` | Compare the step rate at fixed stiffness and damping values across unequal endpoint masses. | `measurement`, `spring`, `cadence` |
| `measure-constraints/spring-rate-search` | Bisect stiffness and damping on fresh spring pairs and record the fall used to classify each step. | `measurement`, `spring`, `cadence` |
| `measure-constraints/spring-rate-transition` | Cross adjacent stiffness and damping settings on free and anchored springs with different force caps and attachment offsets. | `measurement`, `spring`, `cadence` |
| `measure-constraints/spring-stiffness-clock` | Two falling Ice spheres reveal the spring's step lengths as diameter, stiffness, damping and force cap vary. | `measurement`, `spring`, `cadence` |
| `measure-constraints/spring-stop-clock` | Two moving endpoints expose the physical intervals on an open spring and at its lower and upper stops. | `measurement`, `spring`, `limits`, `cadence` |
| `measure-constraints/springs-and-lengths` | Springs, torsion springs, ropes and rods respond to preset gaps, velocity, travel stops and winching. | `measurement`, `spring`, `rope`, `rod`, `torsion` |
| `measure-constraints/torsion-stop-prefix` | Apply a rotating force at the body centre to measure the first angular corrections at a torsion stop. | `measurement`, `torsion`, `limits` |
| `measure-constraints/torsion-stop-release` | Widen or disable a torsion stop at different ages and use the body's forward travel and fall to measure its step rate. | `measurement`, `torsion`, `limits`, `cadence` |
| `measure-constraints/velocity-movers` | Angular and linear velocity drives exercise line, plane and vector targets, force bases and free reference bodies. | `measurement`, `linear-velocity`, `angular-velocity` |
| `measure-constraints/winch-cadence` | Track slack cables with reversed endpoints and different start times while a distant cube changes speed. | `measurement`, `rope`, `winch`, `stepping` |
| `measure-constraints/winch-driven-clock` | Track three slack cables as a distant force accelerates and brakes a free cube. | `measurement`, `rope`, `winch`, `stepping` |
| `measure-constraints/winch-endpoint-clock` | Compare slack cable shortening with the measured step widths of both endpoints and a distant driver. | `measurement`, `rope`, `winch`, `cadence` |
| `movers/aim-face-velocity` | A flying body steered by script, as a homing effect would be: a LinearVelocity holds its velocity and an AlignOrientation (OneAttachment, CFrame goal) keeps its nose along the travel direction. Script turns both at PH40 and PH80 (velocity (40, 10, 0) to (0, 20, -40) to (-30, -15, 20)), and the body tracks the turn under gravity. | `movers`, `align-orientation`, `linear-velocity`, `aim` |
| `measure-movers/skateboard-air` | SkateboardPlatform boards falling in the air at Gravity 196.2, 30 studs apart, with no spin: upright, upside down (180 degrees about Z), tilted 30 degrees about X and about Z, on its side (90 about Z) and nose down (90 about X); density 0.3 and 5, a 4 x 1 x 8 board and the class's default 4 x 1.2 x 2; and a plain Part of the same size as a control. | `measurement`, `skateboard-platform`, `legacy`, `gravity` |
| `measure-movers/skateboard-air-gravity-50` | The same SkateboardPlatform boards at Gravity 50: upright, upside down, tilted 30 degrees about X and about Z, on its side, density 5, and a plain Part control. Together with skateboard-air this tells whether the board's own force scales with gravity. | `measurement`, `skateboard-platform`, `legacy`, `gravity` |
| `measure-movers/skateboard-floor` | SkateboardPlatform boards (2 x 1 x 4) resting on a floor, 15 studs apart, against plain Parts. At PH10 one board and one Part get 25 studs/s along +Z, an upside-down board gets the same push, one board gets Throttle = 1 and one Steer = 1 (with no one on it), and one board is left alone. A board and a Part also rest on a 25-degree slope. | `measurement`, `skateboard-platform`, `legacy`, `friction` |
| `movers/align-incoming-speed` | Write signed incoming velocities on a running AlignPosition, on a goal edit and on activation. | `movers`, `align-position` |
| `movers/all-axes-torque-frame` | Change the rotation goal of twelve torque-limited AlignOrientation drives and measure spin across six goal axes and two attachment frames. | `movers`, `align-orientation` |
| `measure-movers/skateboard-steer-air` | Unoccupied SkateboardPlatform boards (2 x 1 x 4) falling at Gravity 10, slow enough to stay under every speed band, 30 studs apart. At PH10 they get Steer 1, -1 and 0.5 (an int property: the note shows what it stores), a sequence 1 / -1 / 0 at PH10 / PH40 / PH70, Steer 1 on a board spinning about Y at 5 rad/s and about X at 3 rad/s next to the same spins with no Steer, Steer 1 on a board tilted 30 degrees about Z, on a density-5 board and a 4 x 1 x 8 board, and Throttle 1. One board gets no input. With no floor there is no friction to amplify noise, so the takes show whether Steer's turn is deterministic. | `measurement`, `skateboard-platform`, `legacy`, `steer` |
| `measure-movers/skateboard-steer-air-gravity-0` | Unoccupied SkateboardPlatform boards (2 x 1 x 4) floating at Gravity 0, 30 studs apart. At PH10 they get Steer 1 and -1, Steer 1 on a board spinning about Y at 5 rad/s next to the same spin with no Steer, and Throttle 1. One board gets no input. Together with skateboard-steer-air this tells whether Steer's turn scales with gravity. | `measurement`, `skateboard-platform`, `legacy`, `steer` |
| `measure-movers/skateboard-steer-air-gravity-196` | Unoccupied SkateboardPlatform boards (2 x 1 x 4) falling at Gravity 196.2, the floor scene's gravity, 30 studs apart. At PH10 they get Steer 1 and -1, and Steer 1 on a density-5 board. One board gets no input. The fall crosses the speed bands, so this scene compares Steer's turn with skateboard-floor's at the same gravity rather than fitting it. | `measurement`, `skateboard-platform`, `legacy`, `steer` |
| `measure-movers/skateboard-steer-air-heavy` | Heavy unoccupied SkateboardPlatform boards (4 x 1 x 8 at density 5, one at density 20) falling at Gravity 10, 40 studs apart. Their inertia keeps Steer's turn controller from overshooting, so the takes show the turn rate it aims for. At PH10 they get Steer 1, -1 and 2, a sequence 1 / -1 / 0 / 1 at PH10 / PH50 / PH90 / PH120, Steer 1 on a board spinning about Y at 2 rad/s and on a board tilted 30 degrees about Z. One board gets no input. | `measurement`, `skateboard-platform`, `legacy`, `steer` |
| `measure-movers/skateboard-steer-air-transitions` | Heavy unoccupied SkateboardPlatform boards (4 x 1 x 8, density 5) falling at Gravity 10, 40 studs apart, testing Steer's changes of value. One goes from Steer 1 to 2 at PH40 and one from 2 to 1. One gets Steer 1 at PH10 and 0 at PH20, so its turn target walks back to 0 by about PH35; at PH60 it and an untouched board get a spin of 2 rad/s about Y, which shows whether the controller still holds the board at 0. One gets Steer 1 again at PH40 (no change of value), and one goes from Steer -1 to 0 at PH20 and to -1 again at PH70. | `measurement`, `skateboard-platform`, `legacy`, `steer` |
| `measure-movers/skateboard-landing` | SkateboardPlatform boards (2 x 1 x 4, no Steer or Throttle) landing on a floor at Gravity 196.2 next to plain Parts of the same size that land at the same speed: boards start where legacy-parts/drop's does (centre at 6 studs, 5.5 studs of fall) and, as a board falls at 1.5 g, the same-speed Parts fall 8.25 studs. One pair spins at (1, 3, 0.5) rad/s as in legacy-parts/drop, one pair does not, and one Part drops from the board's height with the spin as the drop scene's FlagStand does. Lane k has density 0.7 * (1 + 2^k / 64), so a solver trace's island mass names the lane. Shows whether the board takes a step rate of its own at the landing. | `measurement`, `skateboard-platform`, `legacy`, `impact` |
| `movers/angular-velocity-limits` | Measure torque along three axes as the reference and the target angular velocity change. | `movers`, `angular-velocity`, `torque` |
| `movers/attachment-axes` | Drive along authored line and plane directions in three reference frames, then rotate both attachments. | `movers`, `linear-velocity`, `attachments` |
| `movers/bodythrust-offset-drive` | Legacy BodyThrust pushes from points off the centre. A 4 x 1 x 2 sled on a floor has a thrust of 600 along its length applied 1.5 studs to one side, so it drives forward and turns; at PH60 the thrust moves to the centre and at PH100 it is destroyed. A second block in the air, with no gravity on it from a BodyForce, gets a sideways thrust at a corner and tumbles. | `movers`, `legacy-movers`, `body-thrust`, `friction` |
| `movers/gyro-startup-response` | Start BodyGyro on moving cubes at three physical rates and measure the response to signed goals, initial spin, gains and torque caps. | `movers`, `legacy`, `gains`, `stepping` |
| `movers/legacy-angular-gains` | A BodyGyro changes goals and takes a spin impulse at nine gain settings. Three velocity drives respond to the same target changes. | `movers`, `legacy`, `gains`, `velocity` |
| `movers/legacy-default-gains` | A BodyPosition moves and reverses a cube at default gains and at three lower damping values. | `movers`, `legacy`, `position`, `defaults` |
| `movers/loaded-platform` | A velocity drive holds a platform against a diagonal load, takes a knockback impulse and switches to one-axis force limits. | `movers`, `linear-velocity`, `force`, `platform`, `knockback` |
| `movers/look-at-goal` | Read the look-at goal and orientation as the constraint’s frame, mode and parent change. | `movers`, `align-orientation`, `look-at` |
| `movers/offset-plane-response` | Measure plane and line velocity drives at the centre and at an offset on a corner wedge across force caps and physical rates. | `movers`, `linearvelocity`, `stepping` |
| `movers/primary-axis-twist` | Measure free-axis spin with signed twist, different torque limits and a transverse kick. | `movers`, `align-orientation`, `twist` |
| `movers/reaction-offsets` | Measure how offset attachments rotate both ends of a reacting alignment or line force. | `movers`, `align-position`, `line-force`, `reaction` |
| `movers/rigid-position-size` | Measure rigid alignment travel on cubes and rectangular blocks with different masses, goal directions and attachment modes. | `movers`, `align-position`, `rigid`, `stepping` |
| `movers/rocket-contact-depth` | Launch along a box face at zero gap and adjacent floating-point separations while varying the incoming speed. | `movers`, `rocket`, `contact`, `velocity` |
| `movers/rocket-contact-start` | Measure both cubes during a rocket launch with a touching, separated, anchored or collision-free target, at full and limited thrust. | `movers`, `rocket`, `contact`, `velocity` |
| `movers/rocket-loaded-roll` | Measure axial torque, low-speed drag and the pose observed by the rocket’s target signal. | `movers`, `legacy`, `rocket`, `torque` |
| `movers/rocket-signal-phase` | Record which listeners receive ReachedTarget when they connect or disconnect during PreSimulation, PostSimulation and Heartbeat. | `movers`, `legacy`, `rocket`, `events` |
| `movers/rocket-terminal-step` | Start axial and diagonal RocketPropulsion bodies at speeds just above, at and below MaxSpeed. Record each pose and the ancestry events. | `movers`, `legacy`, `rocket`, `terminal-speed` |
| `movers/rocket-zero-budgets` | Fire at rest or in motion with zero speed, zero thrust or a coincident target. Record the motion and target signals. | `movers`, `legacy`, `rocket`, `limits` |
| `movers/torque-start` | Compare Torque startup on unit cubes with different collision flags, reference frames and application times. | `movers`, `torque`, `cadence` |
| `movers/turret-track-target` | A turret aims at a moving target: a head on a free HingeConstraint (vertical axis) over an anchored base, with a welded barrel, is turned by an AlignOrientation in PrimaryAxisLookAt mode whose LookAtPosition script sets every frame to an anchored target circling 20 studs away. At PH90 Responsiveness drops from 40 to 8 and MaxTorque to 2,000, so the turret lags. | `movers`, `align-orientation`, `look-at`, `hinge`, `turret` |
| `movers/velocity-first-steps` | Measure the first four velocity-drive responses at signed speeds and finite force budgets, at birth and after activation. | `movers`, `velocity`, `legacy`, `startup` |
| `movers/velocity-startup-cadence` | Enable velocity and position drives on moving bodies at 60, 120 and 240 Hz and compare their first responses. | `movers`, `velocity`, `legacy`, `stepping` |
| `nextgen-edge/anchor-translate-release` | Translate a newly anchored falling cube before releasing it again. | `edit`, `flight` |
| `nextgen-edge/anchor-write-release` | Write linear velocity to an anchored cube and measure its motion at release. | `edit`, `flight` |
| `nextgen-edge/collinear-basis-readback` | Read the accepted axes of a finite, rank-deficient transform on an anchored part, then give it a regular pose before release. | `transform`, `degenerate` |
| `nextgen-edge/collision-group-resting` | Move a resting box into a collision group that passes through its support, then restore its original group. | `contact`, `filter` |
| `nextgen-edge/density-between-impulses` | Increase the density between two equal world-space impulses. | `edit`, `flight` |
| `nextgen-edge/density-clamped` | Measure the accepted density and the velocity change from a fixed impulse. | `mass`, `impulse` |
| `nextgen-edge/density-maximum` | Measure the accepted density and the velocity change from a fixed impulse. | `mass`, `impulse` |
| `nextgen-edge/density-minimum` | Measure the accepted density and the velocity change from a fixed impulse. | `mass`, `impulse` |
| `nextgen-edge/destroy-support` | Destroy the supporting floor while a sleeping box rests on it. | `contact`, `edit` |
| `nextgen-edge/detach-and-return` | Take a resting box out of Workspace, then readmit it. | `contact`, `edit` |
| `nextgen-edge/dimension-long-beam` | Measure the accepted dimensions and angular response to an off-centre impulse. | `size`, `impulse` |
| `nextgen-edge/dimension-subminimum-cube` | Measure the accepted dimensions and angular response to an off-centre impulse. | `size`, `impulse` |
| `nextgen-edge/dimension-thin-plate` | Measure the accepted dimensions and angular response to an off-centre impulse. | `size`, `impulse` |
| `nextgen-edge/dimension-zero-axis` | Measure the accepted dimensions and angular response to an off-centre impulse. | `size`, `impulse` |
| `nextgen-edge/disable-contact-one-frame` | Suspend floor collision for exactly one simulation frame. | `contact`, `edit` |
| `nextgen-edge/fast-impulse-graze` | Launch a small cube at 1,200 studs/s toward a thin plate with a grazing overlap. | `impulse`, `contact` |
| `nextgen-edge/fast-impulse-hit` | Launch a small cube at 1,200 studs/s toward a thin plate with a centered approach. | `impulse`, `contact` |
| `nextgen-edge/glide-impulse-above` | Give a frictionless free cube a 0.322 stud/s impulse and trace whether it keeps moving. | `sleep`, `impulse` |
| `nextgen-edge/glide-impulse-below` | Give a frictionless free cube a 0.32 stud/s impulse and trace whether it keeps moving. | `sleep`, `impulse` |
| `nextgen-edge/gravity-pulse-client` | Apply gravity for exactly one frame to a body that starts in zero gravity. | `gravity`, `edit` |
| `nextgen-edge/gravity-pulse-server` | Apply gravity for exactly one frame to a body that starts in zero gravity. | `gravity`, `edit` |
| `nextgen-edge/grow-through-support` | Grow a resting box downward into its support. | `contact`, `edit` |
| `nextgen-edge/impulse-angular-anchored` | Apply the same angular impulse on eight successive frames to a anchored cube. Release it afterward to check for stored momentum. | `impulse`, `anchored` |
| `nextgen-edge/impulse-angular-free` | Apply the same angular impulse on eight successive frames to a free cube. | `impulse`, `free` |
| `nextgen-edge/impulse-angular-resting` | Apply the same angular impulse on eight successive frames to a resting cube. | `impulse`, `resting` |
| `nextgen-edge/impulse-linear-anchored` | Apply the same linear impulse on eight successive frames to a anchored cube. Release it afterward to check for stored momentum. | `impulse`, `anchored` |
| `nextgen-edge/impulse-linear-free` | Apply the same linear impulse on eight successive frames to a free cube. | `impulse`, `free` |
| `nextgen-edge/impulse-linear-resting` | Apply the same linear impulse on eight successive frames to a resting cube. | `impulse`, `resting` |
| `nextgen-edge/inertia-minimum-cube` | Compare the mass, Z-axis inertia and off-centre impulse response of a subminimum cube. | `size`, `inertia` |
| `nextgen-edge/inertia-minimum-unequal` | Compare the mass, Z-axis inertia and off-centre impulse response of a subminimum rectangular part. | `size`, `inertia` |
| `nextgen-edge/legacy-velocity-after-spin` | Write the legacy Velocity property immediately after setting angular velocity. | `edit`, `flight` |
| `nextgen-edge/massless-in-flight` | Apply a fixed impulse to a lone Massless part before and after restoring its mass flag. | `edit`, `flight` |
| `nextgen-edge/opposed-impulses-client` | Apply equal and opposite impulses one frame apart and measure residual displacement. | `impulse`, `role` |
| `nextgen-edge/opposed-impulses-server` | Apply equal and opposite impulses one frame apart and measure residual displacement. | `impulse`, `role` |
| `nextgen-edge/resize-during-spin` | Change the inertia tensor by resizing a spinning, falling body. | `edit`, `flight` |
| `nextgen-edge/reverse-spin-while-falling` | Reverse a rapid spin during free fall. | `edit`, `flight` |
| `nextgen-edge/rope-length-during-fall` | Shorten a slack rope during a fall, then lengthen it again after it catches the body. | `rope`, `edit` |
| `nextgen-edge/rope-shorten` | Measure the first correction after shortening a slack rope past its current separation. | `rope`, `edit` |
| `nextgen-edge/rotate-on-support` | Pitch a resting cube onto one edge without changing its center. | `contact`, `edit` |
| `nextgen-edge/set-velocity-after-impulse` | Apply an impulse and then overwrite velocity in the same callback. | `edit`, `flight` |
| `nextgen-edge/set-velocity-before-impulse` | Write velocity and then apply an impulse in the same callback. | `edit`, `flight` |
| `nextgen-edge/shrink-above-support` | Shrink a resting box and measure its second impact. | `contact`, `edit` |
| `nextgen-edge/spin-band-above` | Set an isolated cuboid spinning at 46.5 rad/s around its long axis and sample its orientation. | `spin`, `rate` |
| `nextgen-edge/spin-band-below` | Set an isolated cuboid spinning at 46.4 rad/s around its long axis and sample its orientation. | `spin`, `rate` |
| `nextgen-edge/spin-band-double-above` | Set an isolated cuboid spinning at 93 rad/s around its long axis and sample its orientation. | `spin`, `rate` |
| `nextgen-edge/spin-band-double-below` | Set an isolated cuboid spinning at 92.8 rad/s around its long axis and sample its orientation. | `spin`, `rate` |
| `nextgen-edge/teleport-into-support` | Embed a resting box partway into its support. | `contact`, `edit` |
| `nextgen-edge/teleport-preserve-spin` | Rotate and teleport a spinning body while it falls. | `edit`, `flight` |
| `nextgen-edge/translate-support` | Lower an anchored support by less than the resting box height. | `contact`, `edit` |
| `nextgen-edge/weld-admission` | Measure the first frame after a preconfigured weld enters Workspace with its endpoints already moving relative to one another. | `weld`, `edit` |
| `nextgen-edge/weld-in-flight-destroy` | Join two differently moving parts during free flight and destroy the weld eight frames later. | `weld`, `edit` |
| `nextgen-edge/weld-in-flight-disable` | Join two differently moving parts during free flight and disable the weld eight frames later. | `weld`, `edit` |
| `nextgen-edge-fix/cylinder-rebound` | Record the last airborne sample, the thin cylinder crossing the floor, and its rebound. | `client`, `geometry`, `contact` |
| `nextgen-edge-fix/gravity-step` | Measure the first two acceleration intervals after reducing gravity on a falling cube. | `gravity`, `edit` |
| `nextgen-edge-fix/group-contact` | Change the support group once and observe both contact queries and callback sequences. | `contact`, `filter`, `touch` |
| `nextgen-edge-fix/heavy-box-impact` | Strike a supported box with a box of 1,000 times its mass and trace the first contact response. | `contact`, `mass` |
| `nextgen-edge-fix/rope-catch` | Send a box through the final 0.2 studs of rope slack and record the first catch. | `startup`, `solver`, `rope` |
| `nextgen-edge-fix/sleep-support-drop` | Lower the support under a settled box and record the retained velocity followed by the first fall. | `contact`, `edit` |
| `nextgen-edge2/axial-spin-free-and-hung` | Spin thin 0.5 x 2 x 0.5 links hard about a cross axis with a tiny seed about their long axis, free and hung from a BallSocket, and trace whether the axial spin stays constant. | `spin`, `ball-socket`, `anisotropic` |
| `nextgen-edge2/basis-scaled` | Record the accepted axes of a finite, non-orthonormal transform and the response after release. | `client`, `transform`, `degenerate` |
| `nextgen-edge2/basis-shear` | Record the accepted axes of a finite, non-orthonormal transform and the response after release. | `client`, `transform`, `degenerate` |
| `nextgen-edge2/contact-destroy-slider` | Measure contact continuity when a sliding body is destroyed. | `contact`, `lifecycle`, `touch` |
| `nextgen-edge2/contact-reparent-in-world` | Measure contact continuity when a sliding body moves between Workspace parents. | `contact`, `lifecycle`, `touch` |
| `nextgen-edge2/contact-replace-slider` | Measure contact continuity when a clone replaces a sliding body. | `contact`, `lifecycle`, `touch` |
| `nextgen-edge2/contact-support-out-back` | Measure contact continuity when the support exits Workspace for one frame. | `contact`, `lifecycle`, `touch` |
| `nextgen-edge2/friction-rough-at-start` | Slide a falling cube onto a floor and keep high friction throughout. | `material`, `contact` |
| `nextgen-edge2/friction-rough-before` | Slide a falling cube onto a floor and change friction on PH5. | `material`, `contact` |
| `nextgen-edge2/friction-rough-during` | Slide a falling cube onto a floor and change friction on PH18. | `material`, `contact` |
| `nextgen-edge2/friction-smooth-during` | Slide a falling cube onto a floor and change friction on PH18. | `material`, `contact` |
| `nextgen-edge2/gravity-pulse-cancel-client` | Measure two gravity writes in one callback on a moving client part. | `gravity`, `edit` |
| `nextgen-edge2/gravity-pulse-cancel-server` | Measure two gravity writes in one callback on a moving server part. | `gravity`, `edit` |
| `nextgen-edge2/gravity-step-down-client` | Measure a four-frame low-gravity interval on a moving client part. | `gravity`, `edit` |
| `nextgen-edge2/gravity-step-down-server` | Measure a four-frame low-gravity interval on a moving server part. | `gravity`, `edit` |
| `nextgen-edge2/group-move-both` | Change both group memberships while preserving the collidable pair during contact. | `contact`, `filter` |
| `nextgen-edge2/group-move-support` | Change the supporting part’s group during contact. | `contact`, `filter`, `touch` |
| `nextgen-edge2/group-pair-off-on` | Change the group-pair collision flag during contact. | `contact`, `filter`, `touch` |
| `nextgen-edge2/hinge-after-limit` | Tighten both hinge limits to 20 degrees after the arm crosses 23 degrees. | `constraint`, `edit` |
| `nextgen-edge2/hinge-before-limit` | Tighten both hinge limits to 20 degrees after the arm crosses 14 degrees. | `constraint`, `edit` |
| `nextgen-edge2/hinge-pause-at-limit` | Tighten both hinge limits to 20 degrees after the arm crosses 23 degrees. Disable the hinge for the crossing frame. | `constraint`, `edit` |
| `nextgen-edge2/impact-ratio-dense-base` | Drop the upper cube across a four-stud gap with upper-to-lower mass ratio 0.0100. | `contact`, `mass` |
| `nextgen-edge2/impact-ratio-dense-top` | Drop the upper cube across a four-stud gap with upper-to-lower mass ratio 100. | `contact`, `mass` |
| `nextgen-edge2/impact-ratio-equal` | Drop the upper cube across a four-stud gap with upper-to-lower mass ratio 1.00. | `contact`, `mass` |
| `nextgen-edge2/impact-ratio-million-base` | Drop the upper cube across a four-stud gap with upper-to-lower mass ratio 0.00000100. | `contact`, `mass` |
| `nextgen-edge2/impact-ratio-million-top` | Drop the upper cube across a four-stud gap with upper-to-lower mass ratio 1.00e+6. | `contact`, `mass` |
| `nextgen-edge2/impact-ratio-thousand-base` | Drop the upper cube across a four-stud gap with a lower-to-upper mass ratio of 1,000. | `contact`, `mass` |
| `nextgen-edge2/impact-ratio-thousand-top` | Drop the upper cube across a four-stud gap with upper-to-lower mass ratio 1.00e+3. | `contact`, `mass` |
| `nextgen-edge2/material-density-slide` | Change the density of a client-local cube while sliding on its support. | `client`, `material`, `contact` |
| `nextgen-edge2/material-friction-weight` | Change the friction weight of a client-local cube while sliding on its support. | `client`, `material`, `contact` |
| `nextgen-edge2/material-reset` | Change the physical properties of a client-local cube while sliding on its support. | `client`, `material`, `contact` |
| `nextgen-edge2/ownership-auto-server` | Trace both roles through auto server on a moving assembly. | `ownership`, `replication` |
| `nextgen-edge2/ownership-handoff-auto` | Trace both roles through handoff auto on a moving assembly. | `ownership`, `replication` |
| `nextgen-edge2/ownership-handoff-return` | Trace both roles through handoff return on a moving assembly. | `ownership`, `replication` |
| `nextgen-edge2/ownership-server-control` | Trace both roles through server control on a moving assembly. | `ownership`, `replication` |
| `nextgen-edge2/recover-angular-infinity` | Read an invalid AssemblyAngularVelocity on an unparented part and restore finite state before admitting the body to Workspace. | `property`, `recovery`, `degenerate` |
| `nextgen-edge2/recover-linear-nan` | Read an invalid AssemblyLinearVelocity on an unparented part and restore finite state before admitting the body to Workspace. | `property`, `recovery`, `degenerate` |
| `nextgen-edge2/recover-next-frame-linear-nan` | Hold the detached part for one callback, record its AssemblyLinearVelocity readback and admit it only after finite repair. | `property`, `recovery`, `degenerate` |
| `nextgen-edge2/recover-next-frame-pose-infinity` | Hold the detached part for one callback, record its CFrame readback and admit it only after finite repair. | `property`, `recovery`, `degenerate` |
| `nextgen-edge2/recover-pose-infinity` | Read an invalid CFrame on an unparented part and restore finite state before admitting the body to Workspace. | `property`, `recovery`, `degenerate` |
| `nextgen-edge2/recover-pose-nan` | Read an invalid CFrame on an unparented part and restore finite state before admitting the body to Workspace. | `property`, `recovery`, `degenerate` |
| `nextgen-edge2/shape-tiny-ball` | Record accepted dimensions and the first landing height for a tiny ball. | `client`, `geometry`, `contact` |
| `nextgen-edge2/shape-tiny-cylinder-axis` | Record accepted dimensions and the first landing height for a tiny cylinder axis. | `client`, `geometry`, `contact` |
| `nextgen-edge2/shape-zero-ball` | Record accepted dimensions and the first landing height for a zero ball. | `client`, `geometry`, `contact` |
| `nextgen-edge2/shape-zero-cylinder-axis` | Record accepted dimensions and the first landing height for a zero cylinder axis. | `client`, `geometry`, `contact` |
| `nextgen-edge2/sleep-opposed-next` | Measure the response of a settled cube to opposed angular impulses one callback apart. | `sleep`, `impulse` |
| `nextgen-edge2/sleep-opposed-same` | Measure the response of a settled cube to opposed angular impulses in one callback. | `sleep`, `impulse` |
| `nextgen-edge2/sleep-single-kick` | Measure the response of a settled cube to one angular impulse. | `sleep`, `impulse` |
| `nextgen-edge2/spin-shape-ball-x` | Compare free spheres across two angular-rate transitions after a PH5 spin write. | `spin`, `rate`, `geometry` |
| `nextgen-edge2/spin-shape-cube-x` | Compare free cubes spinning about X at six speeds from 46.4 to 100 rad/s. | `spin`, `rate`, `geometry` |
| `nextgen-edge2/spin-shape-rod-x` | Compare free cuboids spinning about X at six speeds from 46.4 to 100 rad/s. | `spin`, `rate`, `geometry` |
| `nextgen-edge2/spin-shape-rod-y` | Compare free cuboids spinning about Y at six speeds from 46.4 to 100 rad/s. | `spin`, `rate`, `geometry` |
| `nextgen-edge2/startup-contact-settle` | Compare the first impact and resting height of two unequal cubes under each startup solver setting. | `startup`, `solver`, `contact` |
| `nextgen-edge2/startup-slack-to-taut` | Compare the velocity and extension when a moving body exhausts the slack in a rope under each startup solver setting. | `startup`, `solver`, `rope` |
| `nextgen-edge2/stream-focus-near` | Observe client arrival of a distant support with replication focus beside it. | `startup`, `streaming`, `replication` |
| `nextgen-edge2/stream-focus-far` | Observe client arrival of a distant support with replication focus 4,096 studs away. | `startup`, `streaming`, `replication` |
| `nextgen-edge2/weld-massless-root-after` | Toggle the welded tip’s Massless flag after an offset impulse with root priority 10. | `weld`, `mass`, `impulse` |
| `nextgen-edge2/weld-massless-root-before` | Toggle the welded tip’s Massless flag before an offset impulse with root priority 10. | `weld`, `mass`, `impulse` |
| `nextgen-edge2/weld-massless-tip-after` | Toggle the welded tip’s Massless flag after an offset impulse with root priority -10. | `weld`, `mass`, `impulse` |
| `nextgen-edge2/weld-massless-tip-before` | Toggle the welded tip’s Massless flag before an offset impulse with root priority -10. | `weld`, `mass`, `impulse` |
| `nextgen-edge2/weld-reroot-impulse-short` | Measure the first step after applying an offset impulse to a welded tip and making it Massless in the same callback. | `weld`, `mass`, `impulse` |
| `nextgen-mech/axial-pulse-1` | An axial impulse enters a free 1-body control in zero gravity. | `island`, `rod` |
| `nextgen-mech/axial-pulse-2` | An axial impulse enters a free 2-body rod train in zero gravity. | `island`, `rod` |
| `nextgen-mech/axial-pulse-3` | An axial impulse enters a free 3-body rod train in zero gravity. | `island`, `rod` |
| `nextgen-mech/axial-pulse-4` | An axial impulse enters a free 4-body rod train in zero gravity. | `island`, `rod` |
| `nextgen-mech/axial-pulse-50` | An axial impulse enters a free 50-body rod train in zero gravity. | `island`, `rod` |
| `nextgen-mech/balance-stop-balanced` | A downward impulse disturbs equal sliding weights on a scale with angular stops. | `hinge`, `limit`, `load` |
| `nextgen-mech/balance-stop-overload` | A pivoted scale hits its angular stop after a 1000:1 pair of sliding weights is disturbed. | `hinge`, `limit`, `load` |
| `nextgen-mech/belt-crossfeed` | A right-angle transfer drives a parcel off the side of the receiving belt. | `belt`, `friction`, `parcel` |
| `nextgen-mech/belt-grip-control` | A single horizontal moving surface accelerates a free parcel from rest. | `belt`, `friction` |
| `nextgen-mech/belt-handoff` | A parcel coasts from a fast belt onto a slower belt across a narrow gap. | `belt`, `friction`, `parcel` |
| `nextgen-mech/belt-reverse` | The receiving belt reverses underneath a parcel during transfer. | `belt`, `friction`, `parcel` |
| `nextgen-mech/cable-12-load-1` | A lateral kick reaches the suspended end of a taut 12-segment cable with a 1:1 end-to-link mass ratio. | `rope`, `load` |
| `nextgen-mech/cable-12-load-1000` | A lateral kick reaches the suspended end of a taut 12-segment cable with a 1000:1 end-to-link mass ratio. | `rope`, `load` |
| `nextgen-mech/cable-200-load-1` | A lateral kick reaches the suspended end of a taut 200-segment cable with a 1:1 end-to-link mass ratio. | `rope`, `load` |
| `nextgen-mech/cable-64-load-1000` | A lateral kick reaches the suspended end of a taut 64-segment cable with a 1000:1 end-to-link mass ratio. | `rope`, `load` |
| `nextgen-mech/convoy-couple` | Two three-cart trains couple while one is moving away. | `island`, `coupler` |
| `nextgen-mech/convoy-relatch` | After separation a rod relatches under extension to join two moving islands. | `island`, `coupler` |
| `nextgen-mech/convoy-uncouple` | Releasing the middle rod separates the front carts from a second impulse. | `island`, `coupler` |
| `nextgen-mech/deck-motor-control` | A grounded motor swings a single vertical link with an offset center of mass. | `hinge`, `motor` |
| `nextgen-mech/folding-shelves` | Two hinged shelves fold in sequence, dropping a set of loose tiles into a tray. | `cutscene`, `hinge`, `contact`, `chaotic` |
| `nextgen-mech/footbridge-crossing` | A rolling ball loads successive planks on a flexible double-pinned footbridge. | `bridge`, `hinge`, `contact` |
| `nextgen-mech/footbridge-hanger-loss` | One of two central roof hangers releases under an off-center load, twisting the articulated deck. | `bridge`, `hinge`, `contact` |
| `nextgen-mech/footbridge-two-travelers` | Two travelers cross opposite lanes of the same flexible bridge. | `bridge`, `hinge`, `contact` |
| `nextgen-mech/hoist-1-hold` | A vertical motor lifts a 1:1 suspended load through a short tether. | `prismatic`, `rope`, `load` |
| `nextgen-mech/hoist-1000-hold` | A vertical motor lifts a 1000:1 suspended load through a short tether. | `prismatic`, `rope`, `load` |
| `nextgen-mech/hoist-1000-release` | A vertical motor lifts a 1000:1 suspended load and releases the load while the motor continues upward. | `prismatic`, `rope`, `load` |
| `nextgen-mech/lift-drive-control` | An unloaded vertical slider first holds position under gravity, then accelerates upward. | `prismatic`, `motor` |
| `nextgen-mech/lift-eject` | A guided fork stops short while a side impulse sends its crate across a gap onto a shelf. | `prismatic`, `platform`, `parcel` |
| `nextgen-mech/lift-forklift` | A guided fork raises a free crate, brakes, then lowers it back onto its starting supports. | `prismatic`, `platform`, `parcel` |
| `nextgen-mech/limb-socket-control` | A single limb follows a moving torso through an offset shoulder attachment in free flight. | `ragdoll`, `socket` |
| `nextgen-mech/linkage-diagonal` | A diagonal tension member catches a driven four-bar as its end-to-end distance grows. | `hinge`, `linkage` |
| `nextgen-mech/linkage-parallel` | A motor drives a parallelogram carrying a level coupler. | `hinge`, `linkage` |
| `nextgen-mech/loaded-lift-control` | A vertical slider holds a loose crate at rest, then rises at constant speed without a shelf or support blocks. | `prismatic`, `platform`, `contact` |
| `nextgen-mech/parcel-ferry` | A shuttle carries a loose parcel across a gap, brakes and reverses with the parcel still aboard. | `game`, `prismatic`, `platform` |
| `nextgen-mech/ragdoll-stair-landing` | A five-body articulated dummy falls shoulder-first onto a stair flight, then reaches a flat landing. | `ragdoll`, `stairs`, `chaotic` |
| `nextgen-mech/rolling-key` | A rolling key loads one end of a pivoted beam. Crossing the tilt threshold releases a second ball. | `puzzle`, `hinge`, `contact` |
| `nextgen-mech/shelf-pivot-control` | One off-center shelf rotates freely about a fixed horizontal pivot under gravity. | `hinge`, `gravity` |
| `nextgen-mech/spring-buffer-stop` | Two coupled carts roll into a guided spring buffer. The buffer must catch both carts before returning. | `game`, `rod`, `spring` |
| `nextgen-mech/taut-drop-control` | A unit payload hangs exactly one rope length below a fixed point at the first gravity step. | `rope`, `load` |
| `nextgen-mech/three-line-catch` | A falling payload exhausts three unequal tethers in sequence. The shortest tether releases after the catch. | `rope`, `load` |
| `nextgen-mech-fix/bridge-single-panel-release` | A rolling rider crosses one hinged deck panel whose end hanger releases at PH43. | `bridge`, `hinge`, `rope`, `control` |
| `nextgen-mech-fix/centered-ball-pin` | The centered lead ball hits one standing pin from the two-ball bowling wave. | `control` |
| `nextgen-mech-fix/cradle-tangent-start` | One bob starts directly below its pin with a sideways velocity along the tangent. | `cradle`, `rope`, `control` |
| `nextgen-mech-fix/one-crown-impact` | The pyramid’s crown cube and falling bead retain their original sizes and offset. | `control` |
| `nextgen-mech-fix/one-feeder-parcel` | One parcel settles onto the moving feeder from the conveyor merge. | `control` |
| `nextgen-mech-fix/one-slab-support` | One off-center slab rests on a single foot that is removed at PH15. | `control` |
| `nextgen-mech-fix/slot-single-edge` | The central support withdraws from a cube with one touching floor edge and open space on the other side. | `contact`, `edge`, `control` |
| `nextgen-mech-games/belt-train-transfer` | A closed hinged belt around powered and passive rollers carries a loose parcel. | `belt`, `pulley`, `hinge`, `chaotic` |
| `nextgen-mech-games/bowling-second-ball` | A second ball enters a four-pin cluster before the first scatter has settled. | `bowling`, `contact`, `chaotic` |
| `nextgen-mech-games/bowling-single-pin` | The bowling spare retains the near pin and the same angled ball with its far pin removed. | `bowling`, `contact`, `control` |
| `nextgen-mech-games/bowling-split-spare` | An angled ball hits the near pin of a widely separated spare. | `bowling`, `contact`, `chaotic` |
| `nextgen-mech-games/bridge-hanger-loss` | The two central hangers release while a ball crosses a suspended deck. | `bridge`, `rope`, `load`, `chaotic` |
| `nextgen-mech-games/bridge-load-crossing` | A rolling load crosses a deck supported by two sagging cables and vertical hangers. | `bridge`, `rope`, `load`, `chaotic` |
| `nextgen-mech-games/conveyor-merge-queue` | Two feeder belts move parcels into a common discharge belt behind a retracting stop. | `conveyor`, `friction`, `chaotic` |
| `nextgen-mech-games/counterweight-release` | A toy counterweighted lever releases its attached game token during the swing. | `lever`, `payload`, `contact` |
| `nextgen-mech-games/counterweight-retained` | Control for the toy lever with the game token attached throughout. | `lever`, `payload`, `contact` |
| `nextgen-mech-games/cradle-double-release` | Two adjacent bobs enter a five-bob cradle together. | `cradle`, `rope`, `contact`, `chaotic` |
| `nextgen-mech-games/cradle-mass-defect` | A heavier center bob interrupts the pulse in a seven-bob cradle. | `cradle`, `rope`, `contact`, `chaotic` |
| `nextgen-mech-games/cradle-single-center-hanger` | One central rope supports the same isolated bob from the same release pose. | `rope`, `cradle`, `control` |
| `nextgen-mech-games/cradle-single-paired-hangers` | One moving bob retains the cradle’s two offset ropes with every neighbor removed. | `rope`, `cradle`, `control` |
| `nextgen-mech-games/cutscene-debris-cascade` | A hanging canopy comes apart in three scripted cues above a stepped set. | `cutscene`, `debris`, `chaotic` |
| `nextgen-mech-games/demolition-support-sequence` | Two timed support releases propagate through staggered loose floors. | `demolition`, `stack`, `chaotic` |
| `nextgen-mech-games/gear-idler-reverse` | A four-gear line reverses its input while the last gear is still turning. | `gear`, `hinge`, `contact`, `chaotic` |
| `nextgen-mech-games/gear-train-brake` | A brake on the third gear loads a moving train through the idler teeth. | `gear`, `hinge`, `contact`, `chaotic` |
| `nextgen-mech-games/jenga-center-pull` | A slider extracts the middle block from the third tier of an eight-tier tower. | `tower`, `friction`, `chaotic` |
| `nextgen-mech-games/jenga-edge-pull` | A slider extracts the outside block from the third tier of an eight-tier tower. | `tower`, `friction`, `chaotic` |
| `nextgen-mech-games/jenga-single-interface` | One crossing block rests on the extracted Jenga slider. | `tower`, `friction`, `control` |
| `nextgen-mech-games/kart-four-corner-lap` | A seatless kart follows four scripted throttle and heading commands around a square lap. | `kart`, `lap`, `actuator` |
| `nextgen-mech-games/marble-switch-delay` | A delayed gate holds a three-marble queue at the lip of an upper track. | `marble`, `gate`, `contact`, `chaotic` |
| `nextgen-mech-games/marble-switch-open` | Three marbles descend the upper ramp onto a lower return ramp with the gate already open. | `marble`, `gate`, `contact`, `chaotic` |
| `nextgen-mech-games/obby-platform-transfer` | A scripted rider jumps between a horizontal shuttle and a vertical lift. | `obby`, `platform`, `prismatic`, `chaotic` |
| `nextgen-mech-games/pendulum-double-wall` | A suspended ball enters two shallow walls in succession. | `pendulum`, `demolition`, `chaotic` |
| `nextgen-mech-games/pendulum-loose-beam` | A suspended ball dislodges a loose lintel supported by two columns. | `pendulum`, `demolition`, `chaotic` |
| `nextgen-mech-games/puzzle-door-command` | The pressure-door carriage receives one scripted open command with the plate and parcel removed. | `gate`, `prismatic`, `control` |
| `nextgen-mech-games/puzzle-pressure-door` | A rolling key presses a plate that opens a sliding door for a waiting block. | `puzzle`, `gate`, `prismatic`, `chaotic` |
| `nextgen-mech-games/pyramid-100-crown` | A loose sphere lands off center on the crown of a 100-box pyramid. | `stack`, `pyramid`, `chaotic` |
| `nextgen-mech-games/pyramid-100-support` | A narrow strip of floor withdraws from under a 100-box pyramid. | `stack`, `pyramid`, `chaotic` |
| `nextgen-mech-games/pyramid-gap-one-box` | A single two-stud box sits directly above the pyramid’s two-stud floor opening. | `stack`, `contact`, `control` |
| `nextgen-mech-games/pyramid-gap-two-boxes` | A two-box column retains the pyramid’s exact-width opening and support release. | `stack`, `contact`, `control` |
| `nextgen-mech-games/pyramid-gap-wake` | One centered cube gets downward velocity when the two-stud support strip withdraws. | `stack`, `contact`, `wake`, `control` |
| `nextgen-mech-games/ragdoll-airborne-hip-knee` | One hip and one limited knee receive the torso impulse with the stairs and other limbs removed. | `ragdoll`, `joint`, `control` |
| `nextgen-mech-games/ragdoll-stair-knees` | An eight-part ragdoll with limited knees falls feet first down a stair flight. | `ragdoll`, `stairs`, `joint`, `chaotic` |
| `nextgen-mech-games/ragdoll-stair-landing` | An eight-part ragdoll takes a sideways push at the landing between perpendicular flights. | `ragdoll`, `stairs`, `joint`, `chaotic` |
| `nextgen-mech-games/spiral-gap-stop` | A gap on the outside arm interrupts one of two counterpropagating domino fronts. | `domino`, `spiral`, `chaotic` |
| `nextgen-mech-games/spiral-two-fronts` | A spiral starts falling at both ends, with markers on each side of the meeting point. | `domino`, `spiral`, `chaotic` |
| `nextgen-mech-games/tower-wave-moving-tokens` | Three scripted arcade tokens cross a belt of moving target pieces at staggered times. | `game`, `wave`, `contact`, `chaotic` |
| `nextgen-mech-games/tread-chassis-cleat` | An articulated tread carries a two-roller chassis onto a low cleat. | `vehicle`, `tread`, `hinge`, `chaotic` |
| `perf-baseline/blast-500` | Knock down two 250-brick walls with an explosion at frame 30. | `perf`, `explosions`, `chaotic` |
| `perf-baseline/bowl-100` | Roll 100 balls around a sixteen-sided bowl. | `perf`, `balls`, `chaotic` |
| `perf-baseline/bowl-1000` | Roll 1,000 balls around a sixteen-sided bowl. | `perf`, `balls`, `chaotic` |
| `perf-baseline/chain-100` | Drop a horizontal chain of 100 hinged links from one fixed pivot. | `perf`, `hinges`, `chaotic` |
| `perf-baseline/client/blast-500` | Knock down two 250-brick walls with an explosion at frame 30. | `perf`, `explosions`, `chaotic` |
| `perf-baseline/client/bowl-100` | Roll 100 balls around a sixteen-sided bowl. | `perf`, `balls`, `chaotic` |
| `perf-baseline/client/bowl-1000` | Roll 1,000 balls around a sixteen-sided bowl. | `perf`, `balls`, `chaotic` |
| `perf-baseline/client/chain-100` | Drop a horizontal chain of 100 hinged links from one fixed pivot. | `perf`, `hinges`, `chaotic` |
| `perf-baseline/client/empty` | Measure 120 simulation frames in an empty world. | `perf`, `control`, `chaotic` |
| `perf-baseline/client/movers-grouped` | Drive 32 assemblies per class with six velocity, alignment and force controllers. | `perf`, `movers` |
| `perf-baseline/client/pile-0001-asleep` | Measure frames 361–480 and count awake parts after one box falls into a pile. | `perf`, `pile`, `chaotic` |
| `perf-baseline/client/pile-0001-fall` | Drop one box onto a floor and time frames 1–120. | `perf`, `pile`, `chaotic` |
| `perf-baseline/client/pile-0010-asleep` | Measure frames 361–480 and count awake parts after 10 boxes fall into a pile. | `perf`, `pile`, `chaotic` |
| `perf-baseline/client/pile-0010-fall` | Drop 10 boxes onto a floor and time frames 1–120. | `perf`, `pile`, `chaotic` |
| `perf-baseline/client/pile-0100-asleep` | Measure frames 361–480 and count awake parts after 100 boxes fall into a pile. | `perf`, `pile`, `chaotic` |
| `perf-baseline/client/pile-0100-fall` | Drop 100 boxes onto a floor and time frames 1–120. | `perf`, `pile`, `chaotic` |
| `perf-baseline/client/pile-1000-asleep` | Measure frames 361–480 and count awake parts after 1,000 boxes fall into a pile. | `perf`, `pile`, `chaotic` |
| `perf-baseline/client/pile-1000-fall` | Drop 1,000 boxes onto a floor and time frames 1–120. | `perf`, `pile`, `chaotic` |
| `perf-baseline/client/pile-3000-asleep` | Measure frames 361–480 and count awake parts after 3,000 boxes fall into a pile. | `perf`, `pile`, `chaotic` |
| `perf-baseline/client/pile-3000-fall` | Drop 3,000 boxes onto a floor and time frames 1–120. | `perf`, `pile`, `chaotic` |
| `perf-baseline/client/tower-ten-high` | Stack ten cubes face to face on one floor and trace the base, middle and top. | `perf`, `stack`, `chaotic` |
| `perf-baseline/client/vehicle-suspension` | Drive a four-wheel chassis on four springs, four slides and four motorised hinges. | `perf`, `vehicle`, `chaotic` |
| `perf-baseline/client/walk-010` | Walk 10 code-built six-limb characters across a level floor. | `perf`, `humanoids`, `chaotic` |
| `perf-baseline/client/walk-050` | Walk 50 code-built six-limb characters across a level floor. | `perf`, `humanoids`, `chaotic` |
| `perf-baseline/client/walk-200` | Walk 200 code-built six-limb characters across a level floor. | `perf`, `humanoids`, `chaotic` |
| `perf-baseline/empty` | Measure 120 simulation frames in an empty world. | `perf`, `control`, `chaotic` |
| `perf-baseline/movers-grouped` | Drive 32 assemblies per class with six velocity, alignment and force controllers. | `perf`, `movers` |
| `perf-baseline/pile-0001-asleep` | Measure frames 361–480 and count awake parts after one box falls into a pile. | `perf`, `pile`, `chaotic` |
| `perf-baseline/pile-0001-fall` | Drop one box onto a floor and time frames 1–120. | `perf`, `pile`, `chaotic` |
| `perf-baseline/pile-0010-asleep` | Measure frames 361–480 and count awake parts after 10 boxes fall into a pile. | `perf`, `pile`, `chaotic` |
| `perf-baseline/pile-0010-fall` | Drop 10 boxes onto a floor and time frames 1–120. | `perf`, `pile`, `chaotic` |
| `perf-baseline/pile-0100-asleep` | Measure frames 361–480 and count awake parts after 100 boxes fall into a pile. | `perf`, `pile`, `chaotic` |
| `perf-baseline/pile-0100-fall` | Drop 100 boxes onto a floor and time frames 1–120. | `perf`, `pile`, `chaotic` |
| `perf-baseline/pile-1000-asleep` | Measure frames 361–480 and count awake parts after 1,000 boxes fall into a pile. | `perf`, `pile`, `chaotic` |
| `perf-baseline/pile-1000-fall` | Drop 1,000 boxes onto a floor and time frames 1–120. | `perf`, `pile`, `chaotic` |
| `perf-baseline/pile-3000-asleep` | Measure frames 361–480 and count awake parts after 3,000 boxes fall into a pile. | `perf`, `pile`, `chaotic` |
| `perf-baseline/pile-3000-fall` | Drop 3,000 boxes onto a floor and time frames 1–120. | `perf`, `pile`, `chaotic` |
| `perf-baseline/tower-ten-high` | Stack ten cubes face to face on one floor and trace the base, middle and top. | `perf`, `stack`, `chaotic` |
| `perf-baseline/vehicle-suspension` | Drive a four-wheel chassis on four springs, four slides and four motorised hinges. | `perf`, `vehicle`, `chaotic` |
| `perf-baseline/walk-010` | Walk 10 code-built six-limb characters across a level floor. | `perf`, `humanoids`, `chaotic` |
| `perf-baseline/walk-050` | Walk 50 code-built six-limb characters across a level floor. | `perf`, `humanoids`, `chaotic` |
| `perf-baseline/walk-200` | Walk 200 code-built six-limb characters across a level floor. | `perf`, `humanoids`, `chaotic` |
| `perf/bowl-200` | Drop 200 balls into a twenty-sided bowl and count how many remain inside. | `perf`, `ball`, `bowl`, `chaotic` |
| `perf/dominoes-500` | Tip the first of 500 dominoes and measure how far the falling front travels in 15 seconds. | `perf`, `domino`, `chain`, `chaotic` |
| `perf/pile-10` | Drop 10 boxes in layers and measure pile height, awake parts and RMS speed. | `perf`, `pile`, `contact`, `chaotic` |
| `perf/pile-100` | Drop 100 boxes in layers and measure pile height, awake parts and RMS speed. | `perf`, `pile`, `contact`, `chaotic` |
| `perf/pile-1000` | Drop 1000 boxes in layers and measure pile height, awake parts and RMS speed. | `perf`, `pile`, `contact`, `chaotic` |
| `perf/pile-1000-resting` | Set 1000 boxes in two resting layers and measure the largest awake count across the timing window. | `perf`, `pile`, `sleep` |
| `perf/pile-3000` | Drop 3000 boxes in layers and measure pile height, awake parts and RMS speed. | `perf`, `pile`, `contact`, `chaotic` |
| `rigid-holds/attachment-cframe-write` | Attachments moved at runtime under a RigidConstraint. An unanchored 2-stud body is thrown with spin onto a floor, with a collidable 3 x 0.5 x 0.5 blade held off its side. Scripted writes: at PH20 the blade's attachment turns by -15 degrees about X; at PH45 it shifts 1 stud along the blade; at PH70 the body's attachment moves 1 stud up and turns 30 degrees about Y. | `rigid-constraint`, `attachments`, `attachment-move`, `mutation` |
| `rigid-holds/follow-scripted-anchor` | Effect pieces held to a script-driven anchor by RigidConstraints. The anchor is an anchored, non-colliding 1-stud part whose CFrame is written every frame around a 6-stud circle while it turns. Three unanchored, non-colliding pieces follow it through offset, turned attachments: a 4 x 0.2 x 0.2 rod, a massless 2 x 2 x 0.05 card and a 1-stud ball. | `rigid-constraint`, `effects`, `scripted-cframe`, `attachments` |
| `rigid-holds/release-from-moving-anchor` | Three non-colliding pieces are held by RigidConstraints to an anchored carrier that script moves 0.5 studs a frame (30 studs/s) along X while rising and turning. Each piece is let go a different way, as an effect's cleanup would: at PH40 its RigidConstraint is destroyed; at PH50 its attachment is destroyed; at PH60 its constraint is disabled. Each released piece flies on with whatever velocity it had. | `rigid-constraint`, `effects`, `scripted-cframe`, `mutation`, `destroy` |
| `rigid-holds/retarget-attachment` | A RigidConstraint is re-pointed by script. A non-colliding 2 x 1 x 1 piece is held under anchored post A. At PH30 Attachment0 is set to post B's attachment, 10 studs away, and the piece snaps across. At PH60 Attachment0 is set to nil and the piece falls. At PH75 it is set back to post A's attachment, pulling the falling piece back up. | `rigid-constraint`, `attachments`, `mutation`, `effects` |
| `rigid-holds/thrown-rig-pieces` | A part model whose pieces are held on by RigidConstraints instead of welds: a 2 x 2 x 1 torso with two collidable 1 x 2 x 1 arm pieces and a 1.2-stud head ball, each on a RigidConstraint through offset attachments. It is thrown at (20, 30, 5) studs/s with spin and tumbles to rest on a floor. | `rigid-constraint`, `assemblies`, `impact`, `joints` |
| `rolling/ball-floor` | Roll a ball across a level floor from matching linear and angular speeds. | `rolling`, `floor`, `ball` |
| `rolling/ball-slope-shallow` | Roll a ball down a 7-degree ramp. | `rolling`, `slope`, `ball` |
| `rolling/ball-slope-short-edge` | Roll a ball down a 15-degree ramp and off its end. | `rolling`, `slope`, `ball` |
| `rolling/ball-slope-steep` | Roll a ball down a 28-degree ramp. | `rolling`, `slope`, `ball` |
| `rolling/ball-wall` | Roll a ball across a level floor into an anchored wall. | `rolling`, `floor`, `ball` |
| `rolling/cylinder-axis-downhill` | Aim a cylinder's axis down the ramp and trace how far it slides along the axis. | `rolling`, `slope`, `cylinder` |
| `rolling/cylinder-floor` | Roll a cylinder across a level floor from matching linear and angular speeds. | `rolling`, `floor`, `cylinder` |
| `rolling/cylinder-slope-shallow` | Roll a cylinder down a 7-degree ramp. | `rolling`, `slope`, `cylinder` |
| `rolling/cylinder-slope-short-edge` | Roll a cylinder down a 15-degree ramp and off its end. | `rolling`, `slope`, `cylinder` |
| `rolling/cylinder-slope-steep` | Roll a cylinder down a 28-degree ramp. | `rolling`, `slope`, `cylinder` |
| `rolling/cylinder-wall` | Roll a cylinder across a level floor into an anchored wall. | `rolling`, `floor`, `cylinder` |
| `rolling/slip-to-roll` | Give a ball and a cylinder equal linear speeds and zero spin and compare their transition into rolling. | `rolling`, `slip`, `spin` |
| `shapes/ball-on-ball` | Compare a ball set down on an anchored ball with a second ball striking the same shape. | `shapes`, `rest`, `impact`, `ball` |
| `shapes/ball-on-block` | Compare a ball set down on an anchored block with a second ball striking the same shape. | `shapes`, `rest`, `impact`, `ball`, `block` |
| `shapes/ball-on-cornerwedge` | Compare a ball set down on an anchored cornerwedge with a second ball striking the same shape. | `shapes`, `rest`, `impact`, `ball`, `cornerwedge` |
| `shapes/ball-on-cylinder` | Compare a ball set down on an anchored cylinder with a second ball striking the same shape. | `shapes`, `rest`, `impact`, `ball`, `cylinder` |
| `shapes/ball-on-truss` | Compare a ball set down on an anchored truss with a second ball striking the same shape. | `shapes`, `rest`, `impact`, `ball`, `truss` |
| `shapes/ball-on-wedge` | Compare a ball set down on an anchored wedge with a second ball striking the same shape. | `shapes`, `rest`, `impact`, `ball`, `wedge` |
| `shapes/block-on-ball` | Compare a block set down on an anchored ball with a second block striking the same shape. | `shapes`, `rest`, `impact`, `block`, `ball` |
| `shapes/block-on-block` | Compare a block set down on an anchored block with a second block striking the same shape. | `shapes`, `rest`, `impact`, `block` |
| `shapes/block-on-cornerwedge` | Compare a block set down on an anchored cornerwedge with a second block striking the same shape. | `shapes`, `rest`, `impact`, `block`, `cornerwedge` |
| `shapes/block-on-cylinder` | Compare a block set down on an anchored cylinder with a second block striking the same shape. | `shapes`, `rest`, `impact`, `block`, `cylinder` |
| `shapes/block-on-truss` | Compare a block set down on an anchored truss with a second block striking the same shape. | `shapes`, `rest`, `impact`, `block`, `truss` |
| `shapes/block-on-wedge` | Compare a block set down on an anchored wedge with a second block striking the same shape. | `shapes`, `rest`, `impact`, `block`, `wedge` |
| `shapes/cornerwedge-empty-half` | Place a ball inside the corner wedge's bounding box, clear of its sloped faces, and trace first contact. | `shapes`, `cornerwedge`, `narrowphase` |
| `shapes/cornerwedge-on-ball` | Compare a cornerwedge set down on an anchored ball with a second cornerwedge striking the same shape. | `shapes`, `rest`, `impact`, `cornerwedge`, `ball` |
| `shapes/cornerwedge-on-block` | Compare a cornerwedge set down on an anchored block with a second cornerwedge striking the same shape. | `shapes`, `rest`, `impact`, `cornerwedge`, `block` |
| `shapes/cornerwedge-on-cornerwedge` | Compare a cornerwedge set down on an anchored cornerwedge with a second cornerwedge striking the same shape. | `shapes`, `rest`, `impact`, `cornerwedge` |
| `shapes/cornerwedge-on-cylinder` | Compare a cornerwedge set down on an anchored cylinder with a second cornerwedge striking the same shape. | `shapes`, `rest`, `impact`, `cornerwedge`, `cylinder` |
| `shapes/cornerwedge-on-truss` | Compare a cornerwedge set down on an anchored truss with a second cornerwedge striking the same shape. | `shapes`, `rest`, `impact`, `cornerwedge`, `truss` |
| `shapes/cornerwedge-on-wedge` | Compare a cornerwedge set down on an anchored wedge with a second cornerwedge striking the same shape. | `shapes`, `rest`, `impact`, `cornerwedge`, `wedge` |
| `shapes/cylinder-cap-plate` | Drop a long cylinder onto its cap and trace the angular response at the first contact. | `shapes`, `cylinder`, `manifold` |
| `shapes/cylinder-on-ball` | Compare a cylinder set down on an anchored ball with a second cylinder striking the same shape. | `shapes`, `rest`, `impact`, `cylinder`, `ball` |
| `shapes/cylinder-on-block` | Compare a cylinder set down on an anchored block with a second cylinder striking the same shape. | `shapes`, `rest`, `impact`, `cylinder`, `block` |
| `shapes/cylinder-on-cornerwedge` | Compare a cylinder set down on an anchored cornerwedge with a second cylinder striking the same shape. | `shapes`, `rest`, `impact`, `cylinder`, `cornerwedge` |
| `shapes/cylinder-on-cylinder` | Compare a cylinder set down on an anchored cylinder with a second cylinder striking the same shape. | `shapes`, `rest`, `impact`, `cylinder` |
| `shapes/cylinder-on-truss` | Compare a cylinder set down on an anchored truss with a second cylinder striking the same shape. | `shapes`, `rest`, `impact`, `cylinder`, `truss` |
| `shapes/cylinder-on-wedge` | Compare a cylinder set down on an anchored wedge with a second cylinder striking the same shape. | `shapes`, `rest`, `impact`, `cylinder`, `wedge` |
| `shapes/cylinder-rim-plate` | Drop a long cylinder onto its rim and trace the angular response at the first contact. | `shapes`, `cylinder`, `manifold` |
| `shapes/thin-mass` | Mass properties of thin parts (CONTACT-O, after nextgen-edge2/shape-tiny-cylinder-axis): 144 free, non-colliding plastic parts in zero gravity, six shapes (Block, Ball, Cylinder, WedgePart, CornerWedgePart, a MeshPart without a mesh) at 0.001, 0.005, 0.01, 0.02, 0.05 and 0.1 studs on X, Y or Z alone (the other axes 1) or on all three. Notes only: the size read back, Mass, GetMass(), AssemblyMass, the centre of mass in the part frame and the inertia columns (AngularAccelerationToTorque). Parts are named shape, axis and size: BlockX0.001 ... MeshAll0.1. | `assembly`, `inertia`, `mass`, `shapes` |
| `shapes/truss-on-ball` | Compare a truss set down on an anchored ball with a second truss striking the same shape. | `shapes`, `rest`, `impact`, `truss`, `ball` |
| `shapes/truss-on-block` | Compare a truss set down on an anchored block with a second truss striking the same shape. | `shapes`, `rest`, `impact`, `truss`, `block` |
| `shapes/truss-on-cornerwedge` | Compare a truss set down on an anchored cornerwedge with a second truss striking the same shape. | `shapes`, `rest`, `impact`, `truss`, `cornerwedge` |
| `shapes/truss-on-cylinder` | Compare a truss set down on an anchored cylinder with a second truss striking the same shape. | `shapes`, `rest`, `impact`, `truss`, `cylinder` |
| `shapes/truss-on-truss` | Compare a truss set down on an anchored truss with a second truss striking the same shape. | `shapes`, `rest`, `impact`, `truss` |
| `shapes/truss-on-wedge` | Compare a truss set down on an anchored wedge with a second truss striking the same shape. | `shapes`, `rest`, `impact`, `truss`, `wedge` |
| `shapes/wedge-empty-half` | Place a ball in the empty half of a wedge's bounding box and trace the fall onto its sloped face. | `shapes`, `wedge`, `narrowphase` |
| `shapes/wedge-on-ball` | Compare a wedge set down on an anchored ball with a second wedge striking the same shape. | `shapes`, `rest`, `impact`, `wedge`, `ball` |
| `shapes/wedge-on-block` | Compare a wedge set down on an anchored block with a second wedge striking the same shape. | `shapes`, `rest`, `impact`, `wedge`, `block` |
| `shapes/wedge-on-cornerwedge` | Compare a wedge set down on an anchored cornerwedge with a second wedge striking the same shape. | `shapes`, `rest`, `impact`, `wedge`, `cornerwedge` |
| `shapes/wedge-on-cylinder` | Compare a wedge set down on an anchored cylinder with a second wedge striking the same shape. | `shapes`, `rest`, `impact`, `wedge`, `cylinder` |
| `shapes/wedge-on-truss` | Compare a wedge set down on an anchored truss with a second wedge striking the same shape. | `shapes`, `rest`, `impact`, `wedge`, `truss` |
| `shapes/wedge-on-wedge` | Compare a wedge set down on an anchored wedge with a second wedge striking the same shape. | `shapes`, `rest`, `impact`, `wedge` |
| `sleep/cosmetic-and-density-writes` | Compare a colour write and a density write on the same sleeping box, sampling before and after each physics step. | `sleep`, `property`, `awake-count` |
| `sleep/drift-threshold-pair` | Give two frictionless boxes speeds just below and above the measured sleep boundary and trace which keeps moving. | `sleep`, `threshold` |
| `sleep/gravity-from-zero` | Turn gravity on under a sleeping unsupported cube, then write a velocity and compare when the cube starts to fall. | `sleep`, `gravity`, `awake-count` |
| `sleep/remove-support` | Move a floor out from under a sleeping box and record the first unsupported frames. | `sleep`, `anchored` |
| `sleep/rest` | Drop a box and record the awake count as motion dies away. | `sleep`, `awake-count` |
| `sleep/wake-gravity` | Change gravity under a resting box and record whether it wakes. | `sleep`, `awake-count` |
| `sleep/wake-property` | Enlarge a sleeping box into the floor and check its height, center position and awake count after the write. | `sleep`, `awake-count` |
| `sleep/wake-touch` | Send a moving block into a sleeping box and record its contacts and awake count. | `sleep`, `awake-count` |
| `sleep/wake-velocity` | Write horizontal velocity to a settled box and record when it wakes and sleeps again. | `sleep`, `awake-count` |
| `sleep/welded-awake-count` | Move one welded pair in zero gravity and compare the reported awake count with the two traced parts. | `sleep`, `awake-count`, `weld` |
| `solver-probes/al-chains` | Hang near-origin ball-socket chains of 2, 3 and 8 cubes with mass ratios up to 100 to check the Next Generation solver's joint penalty and PCR stopping rule. | `solver-probe`, `ballsocket`, `chain` |
| `solver-probes/al-stacks` | Settle two-box stacks at density ratios 1, 10, 0.1 and 100 to check the contact penalty lagged on the previous step's force. | `solver-probe`, `stacking` |
| `solver-probes/bounce` | Drop balls of eight elasticities and heights on an inelastic floor to measure the Next Generation solver's restitution and contact compliance. | `solver-probe`, `restitution` |
| `solver-probes/bounce-cutoff` | Write downward speeds of 0.95 to 1.05 studs/s into resting balls of elasticity 1 and 0.5 to pin the 1 stud/s restitution cutoff. | `solver-probe`, `restitution` |
| `solver-probes/chain-impulse` | Strike the bottom of hanging 20- and 40-link ball-socket chains and record how far the impulse travels in one step. | `solver-probe`, `ballsocket`, `chain` |
| `solver-probes/client-bounce` | Run the bounce probe on a playing client. | `solver-probe`, `restitution`, `client` |
| `solver-probes/client-chain-impulse` | Run the chain impulse probe on a playing client. | `solver-probe`, `chain`, `client` |
| `solver-probes/client-friction` | Run the friction probe on a playing client. | `solver-probe`, `friction`, `client` |
| `solver-probes/constraint-families` | Hang cubes on a limited prismatic, a rod, a rope and a damped spring to record each constraint family's behaviour. | `solver-probe`, `prismatic`, `rod`, `rope`, `spring` |
| `solver-probes/domino-line` | Topple a line of ten dominoes to record island membership and the switch between direct and iterative linear solvers. | `solver-probe`, `dominoes` |
| `solver-probes/friction` | Launch boxes across floors of three friction values, a weighted mix and three directions to measure the friction cone. | `solver-probe`, `friction` |
| `solver-probes/friction-irls` | Launch balls at 5, 20 and 60 studs/s on floors of three friction values to record the reweighted friction bound of a sliding contact. | `solver-probe`, `friction` |
| `solver-probes/hinge-actuators` | Drive hinged planks with a strong motor, a torque-limited motor and a servo in zero gravity. | `solver-probe`, `hinge`, `motor`, `servo` |
| `solver-probes/hinge-limits` | Release hinged planks against limits of 30 degrees with limit restitution 0 and 0.5. | `solver-probe`, `hinge`, `limits` |
| `solver-probes/incline` | Rest boxes on 20, 25 and 28 degree inclines and record sticking, creep, sliding and sleep. | `solver-probe`, `friction`, `sleep` |
| `solver-probes/joint-bend` | Turn the base attachment of zero-gravity hinged and cylindrical cubes by 5 to 60 degrees to record how the position stage re-aligns a bent joint. | `solver-probe`, `hinge`, `cylindrical` |
| `solver-probes/joint-gap` | Join free cube pairs by ball sockets that start 0.001 to 1 stud apart in zero gravity to check how the position stage closes the gap and its 0.3 stud per-step cap. | `solver-probe`, `ballsocket`, `position` |
| `solver-probes/joint-offset` | Join free cube pairs by ball sockets whose attachments start apart and measure how the gap closes and the move splits by mass. | `solver-probe`, `ballsocket`, `position-stage` |
| `solver-probes/joint-rows` | Excite one row family each of centre-attached ball sockets, hinges, prismatics and a rod with velocity writes, plus a hinge motor and limits. | `solver-probe`, `hinge`, `prismatic`, `rod` |
| `solver-probes/low-bounce` | Write small downward velocities into resting balls of elasticity 0.5 and 1 to bracket the low-speed bounce cutoff. | `solver-probe`, `restitution` |
| `solver-probes/movers` | Drive zero-gravity cubes with VectorForce, Torque, LinearVelocity, AlignPosition and AngularVelocity. | `solver-probe`, `movers` |
| `solver-probes/movers-bounded` | Drive cubes with force- and torque-limited LinearVelocity, AngularVelocity and AlignPosition movers and strong ones for contrast. | `solver-probe`, `movers` |
| `solver-probes/pair-order-34` | Create two overlapping seeded boxes in the order 3 then 4 to record the zero-impulse rounding of a two-body contact solve in creation order. | `solver-probe`, `determinism` |
| `solver-probes/pair-order-43` | Create the same two boxes in the order 4 then 3 to show that body order alone changes the rounding bits of the same contact. | `solver-probe`, `determinism` |
| `solver-probes/pen-recovery` | Create boxes 0.1 and 0.3 studs into their floors, one released late, to record penetration recovery in the position stage. | `solver-probe`, `penetration` |
| `solver-probes/pendulum-rope` | Release a hinged plank, a ball on a taut rope and a ball falling into a slack rope to measure joint drift, damping and rope rest length. | `solver-probe`, `hinge`, `rope` |
| `solver-probes/penetration` | Create boxes of three masses and balls overlapping a floor at several depths and measure the per-step penetration recovery. | `solver-probe`, `penetration` |
| `solver-probes/position-shapes` | Create cubes, slabs, a cylinder, a wedge and balls 0.3 studs into a floor to check the position stage's mass and inertia weights. | `solver-probe`, `penetration` |
| `solver-probes/rate-bands` | Launch boxes of three sizes at 30 to 160 studs/s and spin balls at 40 to 100 rad/s to check the 60/120/240 Hz rate rules. | `solver-probe`, `stepping` |
| `solver-probes/rest-creep` | Rest three box masses and a ball exactly on a floor and record the resting creep and the frame each falls asleep. | `solver-probe`, `rest`, `sleep` |
| `solver-probes/rolling` | Launch balls at 20 studs/s on floors of friction 0.5 and 0.2 and record slip, roll-up and rolling decay. | `solver-probe`, `rolling`, `friction` |
| `solver-probes/rope-catch` | Catch zero-gravity cubes on slack and taut ropes at 5 studs/s to record the rope row's penalty, catch step and slack creep. | `solver-probe`, `rope` |
| `solver-probes/sleep-fine` | Glide boxes at 0.318 to 0.33 studs/s and slow two others on low-friction floors to pin the sleep threshold and its repeated check. | `solver-probe`, `sleep` |
| `solver-probes/sleep-threshold` | Glide boxes over a frictionless floor at 0.3 to 1 stud/s and spin balls at 0.1 to 0.3 rad/s to bracket the sleep thresholds. | `solver-probe`, `sleep` |
| `solver-probes/slide-target` | Launch boxes at 5 to 30 studs/s by impulse to record the position stage's slip-speed-dependent contact target. | `solver-probe`, `friction`, `penetration` |
| `solver-probes/springs` | Stretch balls on springs of stiffness 100, 10000 and 1000000 in zero gravity and compare their motion with backward Euler. | `solver-probe`, `spring` |
| `solver-probes/stack-sleep` | Settle two-box stacks at density ratios 1, 10 and 100 and record when each falls asleep despite its reported creep. | `solver-probe`, `stacking`, `sleep` |
| `solver-probes/stacks` | Settle stacks of five equal, five tenfold-denser and ten equal boxes and record compliance overlap and partial sleep. | `solver-probe`, `stacking`, `sleep` |
| `solver-probes/unload` | Remove a heavy box from a light box at frame 40 and record the light box's response to the lost load. | `solver-probe`, `stacking`, `warm-start` |
| `stacking/heavy-on-light` | Drop a block of density 100 on an equal-volume block of density 0.1. | `stacking`, `mass-ratio`, `stack`, `chaotic` |
| `stacking/light-on-heavy` | Drop a block of density 0.1 on an equal-volume block of density 100. | `stacking`, `mass-ratio`, `stack` |
| `stacking/moderate-ratio` | Drop a block of density 10 on an equal-volume block of density 1. | `stacking`, `mass-ratio`, `stack` |
| `stacking/offset-eight` | Track the bottom and top of a 8-block overhanging stack as it topples. | `stacking`, `stack`, `topple`, `chaotic` |
| `stacking/offset-three` | Track the bottom and top of a 3-block overhanging stack as it topples. | `stacking`, `stack`, `topple`, `chaotic` |
| `stacking/pyramid-five` | Let five staggered rows settle and trace each row's outside block and the peak. | `stacking`, `pyramid`, `rest` |
| `stacking/settled-tower-side-impulse` | Strike the top of a settled six-block stack sideways and measure which layers leave their starting positions. | `stacking`, `stack`, `impulse`, `topple`, `chaotic` |
| `stacking/tapered-thirty` | Place thirty wide slabs in a tapered tower and check whether each slab stays above the one supporting it. | `stacking`, `stack`, `rest`, `mass-ratio` |
| `stacking/ten-cube-drift` | Stack ten cubes face to face and compare the drift and loss of height at their bottom, middle and top. | `stacking`, `stack`, `rest`, `topple`, `chaotic` |
| `stacking/tower-five` | Track the bottom and top of a 5-block tower as it settles. | `stacking`, `stack`, `rest` |
| `stacking/tower-thirty` | Measure loss of support in a narrow 30-block tower without an initial side push. | `stacking`, `stack`, `rest`, `chaotic` |
| `stacking/tower-twelve` | Check whether a 12-block tower keeps its supports as the contact gaps compress. | `stacking`, `stack`, `rest` |
| `stacking/tower-two` | Track the bottom and top of a 2-block tower as it settles. | `stacking`, `stack`, `rest` |
| `tunnelling/ball-thin-wall-speeds` | Five 1-stud balls fly with no gravity at an anchored wall 0.2 studs thick, 30 studs ahead, at 100, 300, 600, 1200 and 2400 studs/s. At the top speed a ball moves 40 studs a frame, far more than the wall is thick: which balls bounce off, stop or pass through tells how the step catches a fast, thin crossing. | `tunnelling`, `high-speed`, `thin-part`, `ball` |
| `tunnelling/block-wall-thickness` | Four 1-stud blocks fly with no gravity at 900 studs/s (15 studs a frame) into anchored walls 0.05, 0.2, 1 and 4 studs thick, one wall per lane, with each wall's near face 20 studs ahead. Which walls hold the block shows the thickness the step needs to catch a fast block. | `tunnelling`, `high-speed`, `thin-part`, `block` |
| `tunnelling/fast-fall-thin-floor` | Parts start 20 studs above an anchored floor 0.1 studs thick, already falling: 2-stud blocks at 200, 500 and 1000 studs/s, a 1-stud ball at 500 and a flat 4 x 0.2 x 4 plate at 500. A falling part that skips through a thin floor in one step, as debris from a height might. | `tunnelling`, `high-speed`, `thin-part`, `free-fall` |
| `tunnelling/projectile-velocity-write` | A launcher fires four projectiles by script: each is created at the muzzle at PH5, PH15, PH25 and PH35, aimed 4 degrees up and given AssemblyLinearVelocity along its look vector at 150, 400, 900 and 1600 studs/s. Under gravity they arc to an anchored target wall 0.5 studs thick, 60 studs away, then fall to the floor. The fastest moves 27 studs a frame. | `tunnelling`, `high-speed`, `projectile`, `velocity-write` |
| `tunnelling/thin-plate-spin` | A 1-stud cube spinning at 17 rad/s falls at 24 studs/s onto a tilted ground plate 0.001 studs thick, beside a copy that doesn't spin. Roblox lets the spinning cube through the plate when the scene is created at residue 0 and lands it at residues 1 to 3; the other cube lands at every residue. | `tunnelling`, `thin-part`, `free-fall`, `spin` |
| `vehicles/banked-sled` | A sled slides downhill across a banked surface and enters the lower catch table. | `sled`, `bank`, `friction`, `chaotic` |
| `vehicles/crawler-steps` | A ten-wheel crawler climbs a set of low steps and reaches the platform. | `vehicle`, `many-wheels`, `steps`, `chaotic` |
| `vehicles/floating-axle-hauler` | Four motorized cylindrical axles allow slight lateral wheel travel as a hauler carries a parcel through a gate. | `cylindrical`, `motor`, `cargo`, `course`, `chaotic` |
| `vehicles/four-wheel-jump` | Four motor wheels drive a chassis up a ramp, across a gap and onto the far pad. | `car`, `hinge`, `motor`, `ramp`, `chaotic` |
| `vehicles/garage-rollers` | A local garage test lowers a driven tire onto two free rollers. Traction spins both rollers on their bearings. | `drive`, `hinge`, `prismatic`, `friction` |
| `vehicles/glider-approach` | A glider with part fluid forces disabled descends under a constant lift force and lands on the runway. | `glider`, `vector-force`, `landing`, `chaotic` |
| `vehicles/guideway-shuttle` | A servo shuttle carries a load to its end stop and returns with it aboard. | `shuttle`, `prismatic`, `cargo`, `chaotic` |
| `vehicles/ice-raft` | A welded raft with one loose parcel coasts over ice and through a timing gate. | `raft`, `ice`, `friction`, `cargo`, `chaotic` |
| `vehicles/linked-carts` | A powered lead vehicle pulls three sliding carts between track rails. | `train`, `rods`, `track`, `chaotic` |
| `vehicles/rolling-drum-cart` | A two-drum cart rolls down a ramp on passive axle bearings and onto a level floor. | `cart`, `drums`, `bearings`, `chaotic` |
| `vehicles/sail-cart` | A steady game force on a mast moves an unpowered four-wheel cart through a checkpoint. | `vehicle`, `vector-force`, `rolling`, `chaotic` |
| `vehicles/sprung-buggy` | Four guided spring-mounted wheels carry a buggy over four crosswise bumps. | `suspension`, `spring`, `bumps`, `chaotic` |
| `vehicles/towed-trailer` | A powered chassis straightens a trailer that starts angled across the road. | `vehicle`, `trailer`, `hinge`, `chaotic` |
| `assembly-apis/angular-impulse-tip` | In zero gravity, ApplyAngularImpulse on the non-root tip of a welded pair with a dense tip spins the whole assembly about its centre of mass. | `impulse`, `angular`, `assemblies` |
| `assembly-apis/bulkmoveto-falling` | Three falling parts are moved by Workspace:BulkMoveTo, first with FireCFrameChanged at PH15 and then with FireAllEvents at PH30. | `bulk-move`, `cframe`, `edit` |
| `assembly-apis/impulse-at-position-tip` | In zero gravity, ApplyImpulseAtPosition on the non-root tip of a welded pair, at a point off its centre, sets the assembly moving and spinning. | `impulse`, `assemblies`, `weld` |
| `assembly-apis/legacy-velocity-tip` | Two welded pairs in zero gravity: one gets the deprecated Velocity written on its tip, the other the deprecated RotVelocity. | `velocity`, `legacy`, `assemblies` |
| `assembly-apis/massless-root` | A falling welded pair with Massless set on its root part takes an impulse at the tip; the root's mass still counts. | `massless`, `assemblies`, `weld` |
| `assembly-apis/pivot-offset-rotate` | A falling bar with a PivotOffset at one end is turned 90 degrees about that pivot with PivotTo during flight. | `pivot`, `edit`, `free-flight` |
| `assembly-apis/resize-resting` | A resting box grows 2 studs upward with BasePart:Resize(Top, 2) at PH30, then shrinks 1 stud on its right face at PH60. | `resize`, `size`, `edit` |
| `assembly-apis/shape-change-incline` | A box resting on a 15-degree Plastic incline becomes a ball (Shape = Ball) at PH40 and rolls away. | `shape`, `edit`, `rolling` |
| `assembly-apis/translateby-model` | A falling, spinning welded model is moved 6 studs up with Model:TranslateBy at PH15 and with the deprecated SetPrimaryPartCFrame at PH30. | `model`, `translate`, `edit` |
| `assembly-apis/velocity-at-position` | A spinning, flying welded pair reports GetVelocityAtPosition at its tip, its root and a far point. | `velocity`, `assemblies`, `spin` |
| `assembly-apis/velocity-writes-tip` | Two welded pairs in zero gravity: one gets AssemblyLinearVelocity written through its tip, the other AssemblyAngularVelocity written through its tip. | `velocity`, `assemblies`, `weld` |
| `client-roles/incline-material-local` | A playing client's local Plastic box sleeps on a 10-degree incline and becomes Ice at PH75. | `client`, `sleep`, `wake` |
| `client-roles/linearvelocity-local` | A playing client's local box is driven across a local floor by a Plane-mode LinearVelocity with a 300 force limit. | `client`, `linear-velocity`, `movers` |
| `client-roles/mesh-drop-local` | A playing client builds a cube mesh and drops it corner-first onto a local plate as Hull and as Box fidelity. | `client`, `mesh`, `editable-mesh` |
| `client-roles/servo-local` | A playing client's local vertical-axis hinge servo turns an arm to 90 degrees with AngularResponsiveness 15. | `client`, `hinge`, `servo` |
| `client-roles/shard-burst-local` | A playing client spawns twelve local shards on a 2-stud ring that fly out radially, land and settle on a local floor. | `client`, `debris`, `collision-groups` |
| `client-roles/weld-destroy-local` | A playing client's local beam, welded by one end to a local post and loaded by a block, loses its Weld at PH30. | `client`, `weld`, `joints` |
| `constraint-props/ballsocket-friction-torque` | Two ball-socket pendulums released from 60 degrees, with MaxFrictionTorque 0 and 40. | `ball-socket`, `friction-torque`, `constraint-props` |
| `constraint-props/ballsocket-twist-restitution` | A hanging bar on a ball socket with twist limits of -20..20 degrees (Restitution 0.6) is spun about its twist axis and rebounds off the stops. | `ball-socket`, `twist`, `limits` |
| `constraint-props/constraint-active-reads` | A hinge's Active flag is read as its parts go from both anchored, to one free, to Enabled false, to a missing Attachment1. | `hinge`, `constraint`, `active` |
| `constraint-props/cylindrical-angular-limits` | A horizontal-axis cylindrical constraint's angular motor drives a paddle into its 60-degree angular limit (AngularRestitution 0.5) while the paddle slides freely along the axis. | `cylindrical`, `limits`, `restitution` |
| `constraint-props/cylindrical-angular-softlock-accel` | Two vertical-axis cylindrical joints: an angular servo with SoftlockAngularServoUponReachingTarget (knocked at PH90) and an angular motor with MotorMaxAngularAcceleration 2. | `cylindrical`, `servo`, `softlock` |
| `constraint-props/cylindrical-dual-servo` | A vertical-axis cylindrical constraint runs an angular servo to 90 degrees and a linear servo to 3 studs at the same time. | `cylindrical`, `servo`, `responsiveness` |
| `constraint-props/cylindrical-inclination` | A cylindrical constraint with InclinationAngle 30 spins a wheel through its angular motor; the rotation axis is tilted from the sliding axis. | `cylindrical`, `inclination`, `motor` |
| `constraint-props/hinge-limit-restitution` | Two arms fall from horizontal on hinges limited to -30..30 degrees, with limit Restitution 0.8 and 0. | `hinge`, `limits`, `restitution` |
| `constraint-props/hinge-motor-acceleration` | Two wheels on hinge motors spin up toward 6 rad/s, one with MotorMaxAcceleration 2 rad/s^2 and one unlimited. | `hinge`, `motor`, `acceleration` |
| `constraint-props/hinge-motor-stall` | Two horizontal arms try to rise on hinge motors at 2 rad/s: one motor's MaxTorque is half the arm's gravity torque, the other's is double. | `hinge`, `motor`, `torque` |
| `constraint-props/hinge-servo-responsiveness` | Two arms on vertical-axis hinge servos turn to 90 degrees, one with AngularResponsiveness 5 and one with 45. | `hinge`, `servo`, `responsiveness` |
| `constraint-props/hinge-servo-softlock` | Two vertical-axis hinge servos reach 45 degrees, one with SoftlockServoUponReachingTarget; both arms then take the same angular impulse. | `hinge`, `servo`, `softlock` |
| `constraint-props/legacy-motor-desired-angle` | A legacy Motor joint turns a free arm toward DesiredAngle 1.5 rad at MaxVelocity 0.05 per step, then SetDesiredAngle sends it back to -0.5. | `motor`, `legacy`, `joints` |
| `constraint-props/prismatic-limit-restitution` | Two blocks fall along vertical prismatic rails onto their LowerLimit stop, with limit Restitution 0.7 and 0. | `prismatic`, `limits`, `restitution` |
| `constraint-props/prismatic-servo-responsiveness` | Two horizontal prismatic servos drive sliders to 4 studs, with LinearResponsiveness 5 and 45. | `prismatic`, `servo`, `responsiveness` |
| `constraint-props/prismatic-softlock-acceleration` | Three horizontal sliders: a Servo with SoftlockServoUponReachingTarget, a plain Servo (both knocked at PH90) and a Motor with MotorMaxAcceleration 3. | `prismatic`, `servo`, `softlock` |
| `constraint-props/rod-limit-angles` | A rod with LimitsEnabled (LimitAngle0 15, LimitAngle1 30) holds a bob released 60 degrees off vertical from a fixed hook. | `rod`, `limits`, `constraint-props` |
| `constraint-props/rope-restitution` | Two weights drop 6 studs before their 4-stud ropes go taut, with rope Restitution 0.6 and 0. | `rope`, `restitution`, `constraint-props` |
| `constraint-props/spring-length-limits` | A weight hangs from a soft spring with LimitsEnabled (MinLength 2, MaxLength 5); dropped from the hook, it is caught by the length stop. | `spring`, `limits`, `constraint-props` |
| `constraint-props/torsion-limit-restitution` | Two hinged arms on soft vertical-axis torsion springs are flicked at 6 rad/s into a 30-degree MaxAngle stop, with Restitution 0.7 and 0. | `torsion`, `limits`, `restitution` |
| `constraint-props/universal-maxangle` | Two pendulums on universal joints limited to MaxAngle 30, with limit Restitution 0.5 and 0, released from 70 degrees. | `universal`, `limits`, `restitution` |
| `constraint-props/vehicleseat-throttle` | An unoccupied car with a VehicleSeat and four motor hinges gets ThrottleFloat 1 and SteerFloat 0.5 written at PH30; the trace shows whether the seat drives the hinges. | `vehicle-seat`, `hinge`, `motor` |
| `game-moves/accessory-add` | A heavy 2-stud accessory is added to a standing R6 rig with Humanoid:AddAccessory at PH30, welding its handle to the head. | `humanoid`, `accessory`, `weld` |
| `game-moves/alignorientation-gyro-walk` | An R6 rig with AutoRotate off walks along x while a OneAttachment AlignOrientation on its root holds it facing 90 degrees to the side. | `humanoid`, `align-orientation`, `walk` |
| `game-moves/bodyvelocity-knockback` | A legacy BodyVelocity with unlimited MaxForce pushes a standing R6 rig at (30, 20, 0) for 10 frames and is then destroyed. | `humanoid`, `body-velocity`, `legacy` |
| `game-moves/dash-linearvelocity-air` | A standing R6 rig is launched by a World-relative Vector LinearVelocity (25, 35, 0) with unlimited force for 10 frames, then falls and lands. | `humanoid`, `linear-velocity`, `dash` |
| `game-moves/dash-linearvelocity` | A standing R6 rig dashes: a World-relative Vector LinearVelocity with unlimited force drives its root at 40 studs/s for 15 frames, then is destroyed. | `humanoid`, `linear-velocity`, `dash` |
| `game-moves/hipheight-change` | A standing R6 rig's HipHeight is raised from 0 to 2 at PH30 and returned to 0 at PH90. | `humanoid`, `hip-height`, `r6` |
| `game-moves/jump-height-mode` | An R6 rig with UseJumpPower false and JumpHeight 10 jumps from standing at PH30. | `humanoid`, `jump`, `jump-height` |
| `game-moves/knockback-platformstand` | A standing R6 rig is set PlatformStand and knocked with a (30, 20, 0) velocity write; PlatformStand ends 60 frames later. | `humanoid`, `velocity`, `knockback` |
| `game-moves/knockback-velocity-write` | A standing R6 rig's root receives an AssemblyLinearVelocity write of (40, 30, 0), flies, lands and recovers. | `humanoid`, `velocity`, `knockback` |
| `game-moves/massless-vfx-walk` | Two R6 rigs walk 30 studs with four heavy non-colliding effect parts welded to their torsos, Massless on one rig and not on the other. | `humanoid`, `massless`, `weld` |
| `game-moves/motor6d-transform-free` | A free body and a heavy arm joined by a Motor6D fall onto a floor; from PH20 to PH80 the script swings the arm with Motor6D.Transform every frame, moving the assembly's centre of mass while the body rests and slides. | `motor6d`, `transform`, `animation` |
| `game-moves/pivotto-character` | A standing R6 rig is teleported with Model:PivotTo to a spot 2 studs above the floor and turned 90 degrees at PH30. | `humanoid`, `pivot`, `teleport` |
| `game-moves/ragdoll-physics-state` | A standing R6 rig is switched to the Physics state and pushed by an impulse at the torso; GettingUp is requested 70 frames later. | `humanoid`, `ragdoll`, `state` |
| `game-moves/root-anchor-release` | An R6 rig held anchored 2 studs above the floor (as in a cutscene) is released at PH30 and lands. | `humanoid`, `anchored`, `landing` |
| `game-moves/scaleto-falling-welded` | A spinning three-part welded model is doubled in size with Model:ScaleTo in mid-air and lands on the floor. | `scale`, `model`, `weld` |
| `game-moves/scaleto-mechanisms` | A model holding a motor-driven hinge wheel and a rope pendulum on an anchored frame is scaled to 2 with Model:ScaleTo at PH60 and to 0.75 at PH120; attachment offsets, rope length and the parts all scale. | `scale`, `model`, `hinge` |
| `game-moves/scaleto-standing-rig` | A standing R6 rig is scaled to 1.5 with Model:ScaleTo at PH40 and back to 1 at PH100. | `humanoid`, `scale`, `model` |
| `game-moves/seat-sit-cart` | An R6 rig is seated with Seat:Sit on an unanchored cart, which is then pushed at 10 studs/s and slides to rest. | `humanoid`, `seat`, `sit` |
| `game-moves/shard-burst` | Twelve small shards spawned at one point fly out radially in a self-ignoring collision group, land and settle on the floor. | `debris`, `collision-groups`, `velocity` |
| `joint-breaks/ballsocket-part-destroyed-load` | A beam hangs level from two struts with a ball socket at each end; destroying one strut drops that end while the other end swings. | `ball-socket`, `joints`, `break` |
| `joint-breaks/breakjoints-model` | BasePart:BreakJoints on the centre of a falling, spinning welded cross frees all four arms at once. | `weld`, `joints`, `break` |
| `joint-breaks/cantilever-weld-destroy` | A beam welded by one end to an anchored post loses its Weld while a block rests on its free end; beam and block fall together. | `weld`, `joints`, `break` |
| `joint-breaks/hinge-attachment-destroyed` | A swinging hinge pendulum loses its arm-side Attachment at mid-swing and flies off on its own. | `hinge`, `joints`, `break` |
| `joint-breaks/hinge-attachment-reparent` | A swinging hinge pendulum's arm-side Attachment moves to a second free part at mid-swing; the hinge then drives the new part. | `hinge`, `joints`, `edit` |
| `joint-breaks/hinge-chain-middle-destroyed` | A three-link hinge chain hanging from a fixed pivot swings; its middle link is destroyed mid-swing and the last link falls free. | `hinge`, `chain`, `joints` |
| `joint-breaks/motor6d-part1-swap` | A Motor6D's Part1 moves from one free part to another during flight; the released part keeps its velocity and the new one joins the root. | `motor6d`, `joints`, `edit` |
| `joint-breaks/rigid-constraint-toggle` | A RigidConstraint joins two parts through offset attachments during a spinning flight; it is disabled, then re-enabled after the parts drift. | `rigid-constraint`, `joints`, `edit` |
| `joint-breaks/rope-disable-swing` | A taut rope pendulum is switched off (Enabled = false) at the bottom of its swing and the bob flies off tangentially. | `rope`, `joints`, `break` |
| `joint-breaks/snap-compound` | A two-part compound held by a Snap joint drops onto a plate, then the Snap is disabled and the parts settle separately. | `snap`, `joints`, `assemblies` |
| `joint-breaks/spring-destroy-compressed` | A block pressed onto a stiff spring settles, then the spring is destroyed and the block drops to the floor. | `spring`, `joints`, `break` |
| `joint-breaks/weld-break-overlap` | Two collidable boxes welded half inside each other rest on a plate; destroying the weld leaves them overlapping and the solver pushes them apart. | `weld`, `joints`, `break` |
| `joint-breaks/weld-reenable-apart` | A Weld is disabled, the two parts drift apart, and re-enabling it pulls them back to the weld's C0/C1 offset as one assembly. | `weld`, `joints`, `edit` |
| `joint-breaks/weldconstraint-part1-nil` | A spinning two-part WeldConstraint assembly loses its joint when Part1 is set to nil mid-flight; both halves fly apart. | `weld`, `joints`, `break` |
| `material-pairs/bounce-mixed` | Balls drop 10 studs onto floors of a different material: Rubber on Ice, Ice on Rubber, Plastic on Rubber, Rubber on Plastic, Glass on Wood, Wood on Glass. | `bounce`, `restitution`, `material` |
| `material-pairs/custom-one-side` | Custom physical properties on one side only: a fully elastic ball drops on default Plastic, and a frictionless box slides on default Plastic. | `custom-properties`, `friction`, `restitution` |
| `material-pairs/density-material-impact` | A Metal ball rolls into a resting Plastic ball of the same size, and in a second lane a Plastic ball rolls into a resting Metal ball. | `impact`, `material`, `density` |
| `material-pairs/material-variant-physics` | A MaterialVariant with zero-friction custom physical properties is applied to one sliding Plastic box; a plain Plastic box slides beside it. | `material-variant`, `custom-properties`, `friction` |
| `material-pairs/properties-from-material` | A Plastic box carrying PhysicalProperties.new(Enum.Material.Ice) slides beside a box whose Material is Ice. | `custom-properties`, `material`, `friction` |
| `material-pairs/slide-mixed-a` | Boxes slide at 15 studs/s across floors of a different material: Ice on Rubber, Rubber on Ice, Plastic on Ice, Ice on Plastic, Metal on Wood, Wood on Metal. | `friction`, `material`, `pairs` |
| `material-pairs/slide-mixed-b` | Boxes slide at 15 studs/s across floors of a different material: Glass on Sand, Sand on Glass, Concrete on Fabric, Fabric on Concrete, Snow on Brick, Brick on Snow. | `friction`, `material`, `pairs` |
| `mesh-shapes/concave-l-ball` | An anchored L-shaped mesh trough, as Hull and as PreciseConvexDecomposition, catches a ball dropped into its inner corner. | `mesh`, `editable-mesh`, `concave` |
| `mesh-shapes/cube-fidelity-lanes` | A code-built 2-stud cube mesh drops corner-first onto a plate once per CollisionFidelity: Box, Hull, Default and PreciseConvexDecomposition. | `mesh`, `editable-mesh`, `collision-fidelity` |
| `mesh-shapes/mesh-ramp-roll` | A ball rolls down an anchored wedge-shaped mesh ramp (Default fidelity) and onto the floor. | `mesh`, `editable-mesh`, `rolling` |
| `mesh-shapes/mesh-slide` | A Hull cube mesh and an equal Part block are set sliding across a plate at 12 studs/s and come to rest. | `mesh`, `editable-mesh`, `friction` |
| `mesh-shapes/mesh-stack` | Two Hull cube meshes stack on a plate: the lower settles and the upper lands offset by a quarter of its width. | `mesh`, `editable-mesh`, `stack` |
| `mesh-shapes/mesh-welded-compound` | A tetrahedron mesh welded on top of a Part block drops as one assembly and topples on landing. | `mesh`, `editable-mesh`, `weld` |
| `mesh-shapes/scaled-nonuniform-edge` | A cube mesh stretched to 6 x 1 x 2 studs (unlike its 2-stud mesh bounds) lands on its long edge beside an equal Part block. | `mesh`, `editable-mesh`, `scale` |
| `mesh-shapes/sheet-floor` | An anchored two-triangle sheet mesh, 0.05 stud thick, is the only floor under a falling block and a falling ball. | `mesh`, `editable-mesh`, `sheet` |
| `mesh-shapes/subtract-hole` | A plate with a 3-stud round hole cut by SubtractAsync (PreciseConvexDecomposition): one ball falls through the hole, one lands on the rim. | `union`, `solid-modeling`, `subtract` |
| `mesh-shapes/tetra-tumble` | A code-built tetrahedron mesh (Hull fidelity) lands on one vertex and tumbles onto a face. | `mesh`, `editable-mesh`, `hull` |
| `mesh-shapes/union-drop` | A runtime UnionAsync of a bar and a post drops tilted onto a plate and settles. | `union`, `solid-modeling`, `drop` |
| `mesh-shapes/union-fidelity-box` | The same L-shaped runtime union drops twice, once with Box collision fidelity and once with Hull. | `union`, `solid-modeling`, `collision-fidelity` |
| `mover-props/alignorientation-primary-axis` | Three floating bars turn under OneAttachment AlignOrientation: AlignType PrimaryAxisParallel, PrimaryAxisPerpendicular and AllAxes with PrimaryAxis/SecondaryAxis goals. | `align-orientation`, `movers`, `primary-axis` |
| `mover-props/alignposition-per-axis` | Two boxes chase a goal 6 studs away along x and y under AlignPosition ForceLimitMode PerAxis: one with forces relative to World, one to its tilted Attachment0. | `align-position`, `movers`, `per-axis` |
| `mover-props/angularvelocity-relative-attachment` | Two floating tilted bars spin under AngularVelocity (1, 2, 0) rad/s, one relative to World and one to its Attachment0. | `angular-velocity`, `movers`, `relative-to` |
| `mover-props/bodyposition-reached-target` | A floating box under a legacy BodyPosition moves to a goal 8 studs away; ReachedTarget firings and GetLastForce are recorded. | `body-position`, `legacy`, `movers` |
| `mover-props/linearvelocity-plane-per-axis` | A box on a floor is driven in the horizontal plane by LinearVelocity Plane mode with PerAxis MaxPlanarAxesForce (60 on one tangent, unlimited on the other). | `linear-velocity`, `movers`, `plane` |
| `mover-props/linearvelocity-vector-attachment` | A spinning floating box keeps a LinearVelocity relative to its own Attachment0 (Vector mode, PerAxis MaxAxesForce), so its world velocity turns with it. | `linear-velocity`, `movers`, `relative-to` |
| `mover-props/lineforce-inverse-square` | Two floating balls are pulled toward anchored targets by LineForce with InverseSquareLaw, one capped by MaxForce 30 and one uncapped. | `line-force`, `movers`, `inverse-square` |
| `mover-props/vectorforce-relative-attachment1` | A floating box carries a VectorForce relative to Attachment1 on a turning anchored part, and a Torque relative to its own Attachment0. | `vector-force`, `movers`, `relative-to` |
| `perf-baseline/client/debris-100` | The game's client hit-effect debris at scale: five local bursts of 20 shards (CanTouch and CanQuery off) start on a 3-stud ring, fly out every 10 frames and settle on a local floor; Debris removes all but the traced shards after two seconds. | `perf`, `debris`, `velocity` |
| `perf-baseline/debris-100` | The game's hit-effect debris at scale: five bursts of 20 shards (CanTouch and CanQuery off, a self-ignoring collision group) fly out every 10 frames and settle on a floor; Debris removes all but the traced shards after two seconds. | `perf`, `debris`, `collision-groups` |
| `shape-sizes/ball-nonuniform-size` | Balls with non-uniform Size (2 x 4 x 6 and 6 x 2 x 4) drop onto a plate beside a uniform 2-stud ball; the ball uses its smallest dimension. | `ball`, `size`, `shapes` |
| `shape-sizes/cylinder-nonuniform-size` | Cylinders with unequal Y and Z sizes (4 x 2 x 6 and 4 x 6 x 2) drop onto a 10-degree incline beside a 4 x 4 x 4 cylinder and roll. | `cylinder`, `size`, `shapes` |
| `shape-sizes/thin-plate-stack` | Five 0.1-stud plates drop one above another onto a floor and settle into a stack. | `block`, `thin`, `stack` |
| `shape-sizes/truss-styles` | Three TrussParts with Style AlternatingSupports, BridgeStyleSupports and NoSupports drop edge-first onto a plate. | `truss`, `shapes`, `drop` |
| `shape-sizes/wedge-on-ramp-face` | A WedgePart lies on its sloped face on a 30-degree Ice ramp and slides; a CornerWedgePart released beside it tumbles. | `wedge`, `cornerwedge`, `shapes` |
| `terrain/ball-roll-wedge` | A ball rolls down a Rock terrain slope made with FillWedge onto a terrain floor. | `terrain`, `rolling`, `slope` |
| `terrain/box-drop-grass` | A box and a ball drop onto a Grass terrain slab filled with FillBlock and settle. | `terrain`, `drop`, `contact` |
| `terrain/ice-vs-grass-slide` | Two boxes are pushed at 15 studs/s, one across an Ice terrain strip and one across a Grass terrain strip. | `terrain`, `friction`, `slide` |
| `terrain/voxels-crater` | Every cell's material and occupancy after an Explosion, by BlastRadius, BlastPressure, ExplosionType, centre offset and material. | `terrain`, `voxels`, `probe` |
| `terrain/voxels-edges` | ReadVoxels, WriteVoxels and Fill* edge cases: empty, unaligned and oversized regions, bad resolutions, wrong shapes and materials, clamped occupancy, CountCells. | `terrain`, `voxels`, `probe` |
| `terrain/voxels-fillball` | Every cell's material and occupancy after FillBall, cutting Air out of Rock and filling Rock into Air, by radius and centre offset. | `terrain`, `voxels`, `probe` |
| `terrain/voxels-fillblock` | Every cell's material and occupancy after FillBlock on the grid, off it, below a cell, rotated, and over earlier fills. | `terrain`, `voxels`, `probe` |
| `terrain/voxels-fillwedge` | Every cell's material and occupancy after FillWedge, including terrain/ball-roll-wedge's slope and floor. | `terrain`, `voxels`, `probe` |
| `terrain/water-float-sink` | A light box (density 0.3) and a heavy box (density 3) are dropped into a terrain water pool; one floats, one sinks. | `terrain`, `water`, `buoyancy` |
| `vehicles/vehicleseat-script-drive` | A car driven the way game scripts drive one: script writes the VehicleSeat's ThrottleFloat and SteerFloat (forward from PH20, steer left from PH90, reverse from PH160) and, every frame, reads them back to set four motor hinges' AngularVelocity and the two front steering hinges' servo TargetAngle. The seat itself drives nothing. | `vehicle-seat`, `vehicle`, `hinge`, `motor`, `car` |
| `wake-triggers/alignposition-target` | A sleeping box held by a OneAttachment AlignPosition at its own position gets a target 4 studs away at PH75. | `sleep`, `wake`, `align-position` |
| `wake-triggers/anchor-attachment-move` | A bob hangs at rest on a taut rope; at PH75 the anchor-side Attachment moves 2 studs sideways and the bob swings if woken. | `sleep`, `wake`, `rope` |
| `wake-triggers/anchor-self-cycle` | A sleeping box is anchored at PH75 and unanchored at PH76; the awake count is read around both writes. | `sleep`, `wake`, `anchored` |
| `wake-triggers/explosion-weak` | Two sleeping boxes sit inside explosions at PH75: one with zero blast pressure, one with a pressure too weak to lift it far. | `sleep`, `wake`, `explosion` |
| `wake-triggers/hinge-motor-start` | A wheel on a hinge motor holding zero speed comes to rest; at PH75 its AngularVelocity becomes 3 rad/s. | `sleep`, `wake`, `hinge` |
| `wake-triggers/incline-material-write` | Three Plastic boxes fall asleep on a 10-degree incline held by friction; at PH75 one becomes Ice, one gets zero custom friction and one only changes colour. | `sleep`, `wake`, `material` |
| `wake-triggers/lift-transform-writes` | Four sleeping boxes are written at PH75: CFrame to its own value, CFrame raised 0.5 stud, Position raised 0.5 stud and PivotTo raised 0.5 stud. | `sleep`, `wake`, `cframe` |
| `wake-triggers/linearvelocity-enable` | A disabled LinearVelocity on a sleeping box is enabled at PH75 with a 5 stud/s target and a force limit. | `sleep`, `wake`, `linear-velocity` |
| `wake-triggers/massless-shift-com` | A sleeping welded pair (a heavy root tip past the edge, balanced by a long base) tips over when the base turns Massless at PH75. | `sleep`, `wake`, `massless` |
| `wake-triggers/neighbour-anchor-toggle` | Two touching boxes sleep side by side; one is anchored at PH75 and unanchored at PH95 while the awake count is read around each write. | `sleep`, `wake`, `anchored` |
| `wake-triggers/parent-cycle` | A sleeping box is removed from Workspace at PH75 and returned at PH76; the awake count is read around both writes. | `sleep`, `wake`, `parenting` |
| `wake-triggers/rootpriority-asleep` | A sleeping welded pair changes its root at PH75 when the smaller part's RootPriority rises; the awake count and both poses are read. | `sleep`, `wake`, `root-priority` |
| `wake-triggers/shrink-asleep` | A sleeping 2-stud box shrinks to 1 stud about its centre at PH75, leaving it half a stud above the floor. | `sleep`, `wake`, `size` |
| `wake-triggers/spring-enable` | A sleeping box is tied to an anchored hook above by a disabled stretched spring; enabling it at PH75 lifts the box. | `sleep`, `wake`, `spring` |
| `wake-triggers/vectorforce-write` | A sleeping box carries a zero VectorForce; at PH75 the force becomes half the box's weight sideways, above Plastic's friction limit. | `sleep`, `wake`, `vector-force` |
| `wake-triggers/weld-destroy-overhang` | A sleeping box carries a welded tip hanging past the floor's edge; destroying the weld at PH75 drops the tip and leaves the box. | `sleep`, `wake`, `weld` |
| `wake-triggers/weld-heavy-arm` | At PH75 a heavy non-colliding arm is welded to a sleeping box so the assembly's centre of mass lies past the box's edge; it tips if woken. | `sleep`, `wake`, `weld` |
| `wake-triggers/zero-writes` | One sleeping box receives a zero AssemblyLinearVelocity write at PH75, a zero AssemblyAngularVelocity write at PH90 and a zero ApplyImpulse at PH105. | `sleep`, `wake`, `velocity` |
| `workspace-settings/stepping-fast-ball` | Small balls at 150, 300 and 600 studs/s fly at a 0.2-stud anchored wall in zero gravity; capture with --stepping Fixed and Adaptive to see which pass through. | `stepping`, `ccd`, `thin` |
| `workspace-settings/stepping-mass-ratio-stack` | A 1-density block carries a 1,000-density block on a floor beside a three-high stack of equal blocks; capture with --stepping Fixed and Adaptive to compare settling. | `stepping`, `stack`, `mass-ratio` |
| `workspace-settings/stepping-motor-chain` | A fast hinge motor (30 rad/s) spins a crank that swings a three-link ball-socket chain; capture with --stepping Fixed and Adaptive to compare the chain. | `stepping`, `hinge`, `motor` |
| `workspace-settings/stepping-stiff-spring` | A light block hangs from a very stiff, undamped spring and a soft damped one beside it; capture with --stepping Fixed and Adaptive to see whether the step rate changes the oscillation. | `stepping`, `spring`, `stiff` |
| `workspace-settings/touchgroups-debris-self` | The game's debris idiom: shards in a self-ignoring group are spawned overlapping and fly through each other while a sensor part in the same group counts Touched and GetTouchingParts. Capture with --touches-use-collision-groups on and off. | `touch`, `collision-groups`, `touches-use-collision-groups` |
| `workspace-settings/touchgroups-pass-through` | Blocks in a group that does not collide with the slab's group fall through it; a CanCollide-off block falls through beside them as a control. Capture with --touches-use-collision-groups on and off to see which Touched events fire. | `touch`, `collision-groups`, `touches-use-collision-groups` |
| `joint-breaks/weld-c0-write-flight` | Joint frames rewritten under motion: a spinning Weld pair in flight has C0 moved at PH20 and C1 turned at PH40, and a Motor6D-held arm on a resting body has its C0 swung at PH60 while it carries a block. | `weld`, `motor6d`, `joints` |
| `mesh-shapes/mesh-on-mesh-precise` | Two free L-shaped meshes fall onto each other, as PreciseConvexDecomposition in one lane and as Hull in the other, so the upper L lands in the lower L's inner corner and both settle. | `mesh`, `editable-mesh`, `concave` |
| `constraint-props/rope-light-carrier-anchored` | As rope-light-carrier, but the 0.45-stud cable cube is anchored, so one exactly taut rope carries the 2.47-mass deck alone; all non-colliding. | `rope`, `bridge`, `cable` |
| `constraint-props/rope-light-carrier-hinged` | Two rope-light-carrier rigs side by side whose decks are joined by a hinge along their shared edge, as neighbouring bridge decks are, so the cable cubes share an island with a hinge; all non-colliding. | `rope`, `bridge`, `cable` |
| `constraint-props/rope-light-carrier` | An anchored hook holds a 0.45-stud cable cube on an exactly taut rope, and the cube holds a 1.96x0.45x4 deck on a second exactly taut rope; all non-colliding. Probes how hard a light carrier catches a heavy load in the first steps. | `rope`, `bridge`, `cable` |
| `quasi-games/ability-burst-map` | An ability burst on a small map: at PH10, 32 debris shards (blocks, wedges, balls) in a self-ignoring collision group and 4 heavy chunks in Default fly out from one point into anchored ramps, a cylinder pillar, a truss and a tilted slab. Half the shards are destroyed at PH110, as an ability's cleanup would. | `quasi-game`, `debris`, `burst` |
| `quasi-games/conveyor-lift-obby` | An obby segment: three crates drop onto an anchored conveyor (AssemblyLinearVelocity 10 studs/s) that feeds a lift platform on a PrismaticConstraint servo; the lift rises 8 studs at PH180, once the crates have arrived. A motor-driven spinner bar sweeps the conveyor, and a script-moved anchored platform slides under a fourth crate (it does not carry it). | `quasi-game`, `conveyor`, `prismatic` |
| `quasi-games/cutscene-rig-strike` | Cutscene beat with physics on: an attacker rig on an anchored root winds up through Motor6D.Transform, a standing target rig takes an impulse at PH60 while ten debris chips burst from the hit point, and at PH100 the attacker's joints are destroyed so its limbs drop. Rigs are Humanoid-free part models, as cutscene rigs often are. | `quasi-game`, `cutscene`, `motor6d` |
| `quasi-games/knockback-ragdoll-chain` | Three units stand in a row, kept upright by AlignOrientation on their roots. At PH10 the first is ragdolled and knocked back by a velocity write on every part (Motor6Ds swapped for BallSocketConstraints with limb NoCollision). Any unit its parts touch is ragdolled and knocked back the same way, so the hit passes down the row. The units are Humanoid-free part models. | `quasi-game`, `knockback`, `ragdoll` |
| `quasi-games/conveyor-belt-crates` | Split of conveyor-lift-obby: a Wood crate rests on an anchored Fabric conveyor (AssemblyLinearVelocity 10 studs/s) from frame 0, and a second crate drops onto the belt at PH20; both ride to the end and fall off. | `quasi-game`, `conveyor`, `friction` |
| `quasi-games/moving-platform-oneway` | Split of conveyor-lift-obby without the overlap: a Wood crate rests on an anchored platform that the script moves by CFrame every frame from PH20 (x = 8 sin, quarter period) and holds at x = 8 from PH65; the platform slides out from under the crate, which drops to the floor. | `quasi-game`, `moving-platform`, `friction` |
| `quasi-games/moving-platform-rider` | Split of conveyor-lift-obby: a Wood crate rests on an anchored platform that the script moves by CFrame every frame from PH20 to PH200 (x = 8 sin), as an obby's tweened platform; an anchored part moved this way has no velocity, so it slides under the crate. | `quasi-game`, `moving-platform`, `friction` |
| `ball-band/fall-d0p5` | Diameter 0.5 ball falling from 9 studs/s down; crosses the vertical cut 33 near f15. | `ball-band`, `flight`, `ball` |
| `ball-band/fall-d2` | Diameter 2 ball falling from 54 studs/s down; crosses the vertical cut 78 near f15. | `ball-band`, `flight`, `ball` |
| `ball-band/fall-d4` | Diameter 4 ball falling from 114 studs/s down; crosses the vertical cut 138 near f15. | `ball-band`, `flight`, `ball` |
| `ball-band/fall-d8` | Diameter 8 ball falling from 234 studs/s down; crosses the vertical cut 258 near f15. | `ball-band`, `flight`, `ball` |
| `ball-band/fall-rotated` | Diameter 1 ball, rotated (0.3, 0.7, 0.2) rad, falling from 24 studs/s down; crosses the cut 48 near f15. | `ball-band`, `flight`, `ball` |
| `ball-band/fall-stretched` | Ball with Size 1x3x1 falling from 24 studs/s down; the d=1 cut is 48 near f15, a d=3 cut 108 near f60. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d0p5-diag105` | Diameter 0.5 ball thrown 45 deg down in X-Y at /v/ = 1.05 x cut. Swept-box product (1-vx/2cut)(1-vy/2cut) < 0.5 promotes on the diagonal from /v/ = 0.828 cut; a plain speed cut from /v/ = cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d0p5-diag80` | Diameter 0.5 ball thrown 45 deg down in X-Y at /v/ = 0.8 x cut. Swept-box product (1-vx/2cut)(1-vy/2cut) < 0.5 promotes on the diagonal from /v/ = 0.828 cut; a plain speed cut from /v/ = cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d0p5-diag90` | Diameter 0.5 ball thrown 45 deg down in X-Y at /v/ = 0.9 x cut. Swept-box product (1-vx/2cut)(1-vy/2cut) < 0.5 promotes on the diagonal from /v/ = 0.828 cut; a plain speed cut from /v/ = cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d0p5-h105` | Diameter 0.5 ball thrown horizontally at 1.05 x cut (34.65 studs/s) under gravity 96. Swept-box rule promotes when vy ~ 0.19 cut for 0.95; a plain speed cut at vy ~ 0.31 cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d0p5-h95` | Diameter 0.5 ball thrown horizontally at 0.95 x cut (31.35 studs/s) under gravity 96. Swept-box rule promotes when vy ~ 0.095 cut for 0.95; a plain speed cut at vy ~ 0.31 cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d2-diag105` | Diameter 2 ball thrown 45 deg down in X-Y at /v/ = 1.05 x cut. Swept-box product (1-vx/2cut)(1-vy/2cut) < 0.5 promotes on the diagonal from /v/ = 0.828 cut; a plain speed cut from /v/ = cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d2-diag80` | Diameter 2 ball thrown 45 deg down in X-Y at /v/ = 0.8 x cut. Swept-box product (1-vx/2cut)(1-vy/2cut) < 0.5 promotes on the diagonal from /v/ = 0.828 cut; a plain speed cut from /v/ = cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d2-diag90` | Diameter 2 ball thrown 45 deg down in X-Y at /v/ = 0.9 x cut. Swept-box product (1-vx/2cut)(1-vy/2cut) < 0.5 promotes on the diagonal from /v/ = 0.828 cut; a plain speed cut from /v/ = cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d2-h105` | Diameter 2 ball thrown horizontally at 1.05 x cut (81.9 studs/s) under gravity 96. Swept-box rule promotes when vy ~ 0.19 cut for 0.95; a plain speed cut at vy ~ 0.31 cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d2-h95` | Diameter 2 ball thrown horizontally at 0.95 x cut (74.1 studs/s) under gravity 96. Swept-box rule promotes when vy ~ 0.095 cut for 0.95; a plain speed cut at vy ~ 0.31 cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d4-diag105` | Diameter 4 ball thrown 45 deg down in X-Y at /v/ = 1.05 x cut. Swept-box product (1-vx/2cut)(1-vy/2cut) < 0.5 promotes on the diagonal from /v/ = 0.828 cut; a plain speed cut from /v/ = cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d4-diag80` | Diameter 4 ball thrown 45 deg down in X-Y at /v/ = 0.8 x cut. Swept-box product (1-vx/2cut)(1-vy/2cut) < 0.5 promotes on the diagonal from /v/ = 0.828 cut; a plain speed cut from /v/ = cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d4-diag90` | Diameter 4 ball thrown 45 deg down in X-Y at /v/ = 0.9 x cut. Swept-box product (1-vx/2cut)(1-vy/2cut) < 0.5 promotes on the diagonal from /v/ = 0.828 cut; a plain speed cut from /v/ = cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d4-h105` | Diameter 4 ball thrown horizontally at 1.05 x cut (144.9 studs/s) under gravity 96. Swept-box rule promotes when vy ~ 0.19 cut for 0.95; a plain speed cut at vy ~ 0.31 cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d4-h95` | Diameter 4 ball thrown horizontally at 0.95 x cut (131.1 studs/s) under gravity 96. Swept-box rule promotes when vy ~ 0.095 cut for 0.95; a plain speed cut at vy ~ 0.31 cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d8-diag105` | Diameter 8 ball thrown 45 deg down in X-Y at /v/ = 1.05 x cut. Swept-box product (1-vx/2cut)(1-vy/2cut) < 0.5 promotes on the diagonal from /v/ = 0.828 cut; a plain speed cut from /v/ = cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d8-diag80` | Diameter 8 ball thrown 45 deg down in X-Y at /v/ = 0.8 x cut. Swept-box product (1-vx/2cut)(1-vy/2cut) < 0.5 promotes on the diagonal from /v/ = 0.828 cut; a plain speed cut from /v/ = cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d8-diag90` | Diameter 8 ball thrown 45 deg down in X-Y at /v/ = 0.9 x cut. Swept-box product (1-vx/2cut)(1-vy/2cut) < 0.5 promotes on the diagonal from /v/ = 0.828 cut; a plain speed cut from /v/ = cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d8-h105` | Diameter 8 ball thrown horizontally at 1.05 x cut (270.9 studs/s) under gravity 96. Swept-box rule promotes when vy ~ 0.19 cut for 0.95; a plain speed cut at vy ~ 0.31 cut. | `ball-band`, `flight`, `ball` |
| `ball-band/throw-d8-h95` | Diameter 8 ball thrown horizontally at 0.95 x cut (245.1 studs/s) under gravity 96. Swept-box rule promotes when vy ~ 0.095 cut for 0.95; a plain speed cut at vy ~ 0.31 cut. | `ball-band`, `flight`, `ball` |
| `events/touch-substep-onset` | Which pose inside a frame a Touched/TouchEnded is seen on: block or ball movers at 30 studs/s (0.125 stud per 240 Hz substep) cross an anchored wall, either as CanCollide=false or held apart by a NoCollisionConstraint. Lane gaps put the first overlap (0.0625 deep) after substep 1, 2, 3 or 4 of the same frame when the motion starts in PH2's step (the traces say where it really falls); "Born" lanes move from creation. | `touch`, `filters` |
| `events/touch-substep-start` | Follow-up to touch-substep-onset: there, blocks set moving at PH2 were seen on a world-phase-dependent pose inside the frame, while blocks moving from creation were seen only on frame-start poses. Here CanCollide=false blocks at 30 studs/s cross an anchored wall after being set moving at PH1, PH2 or PH3 ("Start"), moving from creation ("Born"), or moving from creation, stopped at PH2 and set moving again at PH3 ("Restart"). Lane gaps put the first overlap (0.0625 deep) one, two, three or four substeps into a frame for the scripted starts; the traces give the rest. | `touch`, `filters` |
| `fuzz-reduce-c1/r1025-nospring` | Reduction of FUZZ round-005 seed 1025: spring removed. | `fuzz`, `reduction`, `springconstraint` |
| `fuzz-reduce-c1/r1025-nothrust-nolimits` | Reduction of FUZZ round-005 seed 1025: thrust removed, limits removed. | `fuzz`, `reduction`, `springconstraint` |
| `fuzz-reduce-c1/r1025-nothrust-origin` | Reduction of FUZZ round-005 seed 1025: thrust removed, attachment at the centre. | `fuzz`, `reduction`, `springconstraint` |
| `fuzz-reduce-c1/r1025-nothrust-plain` | Reduction of FUZZ round-005 seed 1025: thrust removed, plain shape and properties, no rotations. | `fuzz`, `reduction`, `springconstraint` |
| `fuzz-reduce-c1/r1025-nothrust` | Reduction of FUZZ round-005 seed 1025: thrust removed. | `fuzz`, `reduction`, `springconstraint` |
| `fuzz-reduce-c1/r1037-block` | Reduction of FUZZ round-005 seed 1037: block instead of the original shape. | `fuzz`, `reduction`, `angularvelocity` |
| `fuzz-reduce-c1/r1037-min-rest` | Reduction of fuzz seed 1037: an upright CanCollide-false Ice 1.5x5x5 block in zero gravity, an AngularVelocity (World, 0,0,24, MaxTorque 4) on an attachment at its centre, at rest. | `fuzz`, `reduction`, `angularvelocity` |
| `fuzz-reduce-c1/r1037-min` | Reduction of fuzz seed 1037: an upright CanCollide-false Ice 1.5x5x5 block in zero gravity, an AngularVelocity (World, 0,0,24, MaxTorque 4) on an attachment at its centre, spinning at 0.5 rad/s about Z from the start. | `fuzz`, `reduction`, `angularvelocity` |
| `fuzz-reduce-c1/r1037-oneaxis` | Reduction of FUZZ round-005 seed 1037: target on one axis. | `fuzz`, `reduction`, `angularvelocity` |
| `fuzz-reduce-c1/r1037-upright` | Reduction of FUZZ round-005 seed 1037: rotations removed. | `fuzz`, `reduction`, `angularvelocity` |
| `fuzz-reduce-c1/r1037-world` | Reduction of FUZZ round-005 seed 1037: RelativeTo World. | `fuzz`, `reduction`, `angularvelocity` |
| `fuzz-reduce-c1/r1038-com` | Reduction of FUZZ round-005 seed 1038: ApplyAtCenterOfMass with an offset attachment. | `fuzz`, `reduction`, `alignposition` |
| `fuzz-reduce-c1/r1038-nogravity` | Reduction of FUZZ round-005 seed 1038: zero gravity. | `fuzz`, `reduction`, `alignposition` |
| `fuzz-reduce-c1/r1038-norigid` | Reduction of FUZZ round-005 seed 1038: RigidityEnabled false. | `fuzz`, `reduction`, `alignposition` |
| `fuzz-reduce-c1/r1038-origin` | Reduction of FUZZ round-005 seed 1038: attachment at the centre. | `fuzz`, `reduction`, `alignposition` |
| `fuzz-reduce-c1/r1038-plain` | Reduction of FUZZ round-005 seed 1038: plain shape and properties, no rotations. | `fuzz`, `reduction`, `alignposition` |
| `fuzz-reduce-c1/r1046-block` | Reduction of FUZZ round-005 seed 1046: block instead of the original shape. | `fuzz`, `reduction`, `rocketpropulsion` |
| `fuzz-reduce-c1/r1046-min` | Reduction of fuzz seed 1046: an upright 2x2x2 block in zero gravity fires a RocketPropulsion (MaxThrust 16, MaxSpeed 12, ThrustP 1, ThrustD 0, MaxTorque 0) at an anchored target 4 studs along X and 1 up. | `fuzz`, `reduction`, `rocketpropulsion` |
| `fuzz-reduce-c1/r1046-nod` | Reduction of FUZZ round-005 seed 1046: ThrustD 0. | `fuzz`, `reduction`, `rocketpropulsion` |
| `fuzz-reduce-c1/r1046-plainpivot` | Reduction of FUZZ round-005 seed 1046: unrotated pivot. | `fuzz`, `reduction`, `rocketpropulsion` |
| `fuzz-reduce-c1/r1046-upright` | Reduction of FUZZ round-005 seed 1046: rotations removed. | `fuzz`, `reduction`, `rocketpropulsion` |
| `fuzz-reduce-c1/r1055-block` | Reduction of FUZZ round-005 seed 1055: block instead of the original shape. | `fuzz`, `reduction`, `ramp` |
| `fuzz-reduce-c1/r1055-min-rot` | Reduction of fuzz seed 1055: a 0.2x5x5 block rotated (90, 30, 90) degrees falls from rest under gravity 24, alone; checks the sign of its zero angular velocity. | `fuzz`, `reduction`, `signed-zero` |
| `fuzz-reduce-c1/r1055-min` | Reduction of fuzz seed 1055: an upright 0.2x5x5 block falls from rest under gravity 24, alone; checks the sign of its zero angular velocity. | `fuzz`, `reduction`, `signed-zero` |
| `fuzz-reduce-c1/r1055-nocpp` | Reduction of FUZZ round-005 seed 1055: default physical properties. | `fuzz`, `reduction`, `ramp` |
| `fuzz-reduce-c1/r1055-nofloor` | Reduction of FUZZ round-005 seed 1055: floor removed. | `fuzz`, `reduction`, `ramp` |
| `fuzz-reduce-c1/r1067-flight-upright` | Reduction of FUZZ round-005 seed 1067: alone in flight, rotations removed. | `fuzz`, `reduction`, `filter` |
| `fuzz-reduce-c1/r1067-flight` | Reduction of FUZZ round-005 seed 1067: alone in flight. | `fuzz`, `reduction`, `filter` |
| `fuzz-reduce-c1/r1071-noweld` | Reduction of fuzz seed 1071: a 1x0.2x0.2 cylinder at (0,0.5,0) rotated (0,90,-15) with no weld (control), falling from rest under gravity 96; compares the body's pose at PH0 after the weld joins the assembly. | `fuzz`, `reduction`, `weldconstraint` |
| `fuzz-reduce-c1/r1071-weld-plainballast` | Reduction of fuzz seed 1071: a 1x0.2x0.2 cylinder at (0,0.5,0) rotated (0,90,-15) welded to a unrotated unit block ballast at (2,1,0), falling from rest under gravity 96; compares the body's pose at PH0 after the weld joins the assembly. | `fuzz`, `reduction`, `weldconstraint` |
| `fuzz-reduce-c1/r1071-weld-plainbody` | Reduction of fuzz seed 1071: an unrotated 1x0.2x0.2 block at (0,0.5,0) welded to a rotated unit cylinder ballast at (2,1,0), falling from rest under gravity 96; compares the body's pose at PH0 after the weld joins the assembly. | `fuzz`, `reduction`, `weldconstraint` |
| `fuzz-reduce-c1/r1071-weld` | Reduction of fuzz seed 1071: a 1x0.2x0.2 cylinder at (0,0.5,0) rotated (0,90,-15) welded to a rotated unit cylinder ballast at (2,1,0), falling from rest under gravity 96; compares the body's pose at PH0 after the weld joins the assembly. | `fuzz`, `reduction`, `weldconstraint` |
| `fuzz-reduce-c1/r1072-flight-upright` | Reduction of FUZZ round-005 seed 1072: alone in flight, rotations removed. | `fuzz`, `reduction`, `touch` |
| `fuzz-reduce-c1/r1072-flight` | Reduction of FUZZ round-005 seed 1072: alone in flight. | `fuzz`, `reduction`, `touch` |
| `fuzz-reduce-c1/r1081-noblast-block` | Reduction of FUZZ round-005 seed 1081: explosion removed, block instead of the original shape. | `fuzz`, `reduction`, `explosion` |
| `fuzz-reduce-c1/r1081-noblast-upright` | Reduction of FUZZ round-005 seed 1081: explosion removed, rotations removed. | `fuzz`, `reduction`, `explosion` |
| `fuzz-reduce-c1/r1081-noblast` | Reduction of FUZZ round-005 seed 1081: explosion removed. | `fuzz`, `reduction`, `explosion` |
| `fuzz-reduce-c1/r1085-noballast-block` | Reduction of FUZZ round-005 seed 1085: ballast and weld removed, block instead of the original shape. | `fuzz`, `reduction`, `hingeconstraint` |
| `fuzz-reduce-c1/r1085-noballast-none` | Reduction of FUZZ round-005 seed 1085: ballast and weld removed, ActuatorType None. | `fuzz`, `reduction`, `hingeconstraint` |
| `fuzz-reduce-c1/r1085-noballast-small` | Reduction of FUZZ round-005 seed 1085: ballast and weld removed, smaller body. | `fuzz`, `reduction`, `hingeconstraint` |
| `fuzz-reduce-c1/r1085-noballast` | Reduction of FUZZ round-005 seed 1085: ballast and weld removed. | `fuzz`, `reduction`, `hingeconstraint` |
| `fuzz-reduce-c1/r1093-noprism-upright` | Reduction of FUZZ round-005 seed 1093: prismatic removed, rotations removed. | `fuzz`, `reduction`, `prismaticconstraint` |
| `fuzz-reduce-c1/r1093-noprism` | Reduction of FUZZ round-005 seed 1093: prismatic removed. | `fuzz`, `reduction`, `prismaticconstraint` |
| `fuzz-reduce-c1/r1119-flight` | Reduction of FUZZ round-005 seed 1119: alone in flight. | `fuzz`, `reduction`, `nocollisionconstraint` |
| `fuzz-reduce-c1/r1119-plainfloor` | Reduction of FUZZ round-005 seed 1119: plain floor. | `fuzz`, `reduction`, `nocollisionconstraint` |
| `fuzz-reduce-c1/r1119-upright` | Reduction of FUZZ round-005 seed 1119: rotations removed. | `fuzz`, `reduction`, `nocollisionconstraint` |
| `fuzz-reduce-c1/r1121-noballast-block` | Reduction of FUZZ round-005 seed 1121: ballast and weld removed, block instead of the original shape. | `fuzz`, `reduction`, `animationconstraint` |
| `fuzz-reduce-c1/r1121-noballast-origin` | Reduction of FUZZ round-005 seed 1121: ballast and weld removed, attachment at the centre. | `fuzz`, `reduction`, `animationconstraint` |
| `fuzz-reduce-c1/r1121-noballast-upright` | Reduction of FUZZ round-005 seed 1121: ballast and weld removed, rotations removed. | `fuzz`, `reduction`, `animationconstraint` |
| `fuzz-reduce-c1/r1121-noballast` | Reduction of FUZZ round-005 seed 1121: ballast and weld removed. | `fuzz`, `reduction`, `animationconstraint` |
| `fuzz-reduce-c1/r1126-block` | Reduction of FUZZ round-005 seed 1126: block instead of the original shape. | `fuzz`, `reduction`, `torque` |
| `fuzz-reduce-c1/r1126-nocpp` | Reduction of FUZZ round-005 seed 1126: default physical properties. | `fuzz`, `reduction`, `torque` |
| `fuzz-reduce-c1/r1126-on` | Reduction of FUZZ round-005 seed 1126: enabled from frame 0. | `fuzz`, `reduction`, `torque` |
| `fuzz-reduce-c1/r1126-origin` | Reduction of FUZZ round-005 seed 1126: attachment at the centre. | `fuzz`, `reduction`, `torque` |
| `fuzz-reduce-c1/r1126-upright` | Reduction of FUZZ round-005 seed 1126: rotations removed. | `fuzz`, `reduction`, `torque` |
| `fuzz-reduce-c1/r1138-birth-aniso-free` | Birth-frame probe for MOVERS-O: a CanCollide-false block of size 3, 1, 0.5 driven by AngularVelocity (World, target (8,2,-3), MaxTorque 1e7) from creation, zero gravity, unrotated, torque effectively unbounded. Captured at creation residues 0-3, so the birth frame's fine starts vary. | `fuzz`, `reduction`, `angularvelocity` |
| `fuzz-reduce-c1/r1138-birth-aniso-rot` | Birth-frame probe for MOVERS-O: a CanCollide-false block of size 3, 1, 0.5 driven by AngularVelocity (World, target (8,2,-3), MaxTorque 256) from creation, zero gravity, rotated (0.4, 0.9, -0.3). Captured at creation residues 0-3, so the birth frame's fine starts vary. | `fuzz`, `reduction`, `angularvelocity` |
| `fuzz-reduce-c1/r1138-birth-aniso` | Birth-frame probe for MOVERS-O: a CanCollide-false block of size 3, 1, 0.5 driven by AngularVelocity (World, target (8,2,-3), MaxTorque 256) from creation, zero gravity, unrotated. Captured at creation residues 0-3, so the birth frame's fine starts vary. | `fuzz`, `reduction`, `angularvelocity` |
| `fuzz-reduce-c1/r1138-birth-iso` | Birth-frame probe for MOVERS-O: a CanCollide-false block of size 1.5, 1.5, 1.5 driven by AngularVelocity (World, target (8,2,-3), MaxTorque 256) from creation, zero gravity, isotropic control. Captured at creation residues 0-3, so the birth frame's fine starts vary. | `fuzz`, `reduction`, `angularvelocity` |
| `fuzz-reduce-c1/r1138-block` | Reduction of FUZZ round-005 seed 1138: block instead of the original shape. | `fuzz`, `reduction`, `angularvelocity` |
| `fuzz-reduce-c1/r1138-nocpp` | Reduction of FUZZ round-005 seed 1138: default physical properties. | `fuzz`, `reduction`, `angularvelocity` |
| `fuzz-reduce-c1/r1138-origin` | Reduction of FUZZ round-005 seed 1138: attachment at the centre. | `fuzz`, `reduction`, `angularvelocity` |
| `fuzz-reduce-c1/r1138-upright` | Reduction of FUZZ round-005 seed 1138: rotations removed. | `fuzz`, `reduction`, `angularvelocity` |
| `fuzz-reduce-c1/r1138-world` | Reduction of FUZZ round-005 seed 1138: RelativeTo World. | `fuzz`, `reduction`, `angularvelocity` |
| `fuzz-reduce-c1/r1142-anchoredpivot` | Reduction of FUZZ round-005 seed 1142: anchored pivot. | `fuzz`, `reduction`, `alignposition` |
| `fuzz-reduce-c1/r1142-block` | Reduction of FUZZ round-005 seed 1142: block instead of the original shape. | `fuzz`, `reduction`, `alignposition` |
| `fuzz-reduce-c1/r1142-server` | Reduction of FUZZ round-005 seed 1142: server context. | `fuzz`, `reduction`, `alignposition` |
| `fuzz-reduce-c1/r1142-upright` | Reduction of FUZZ round-005 seed 1142: rotations removed. | `fuzz`, `reduction`, `alignposition` |
| `fuzz-reduce-c1/r1148-noweld` | Reduction of FUZZ round-005 seed 1148: weld removed. | `fuzz`, `reduction`, `bodyforce` |
| `fuzz-reduce-c1/r1148-vel-noweld` | Reduction of FUZZ round-005 seed 1148: BodyForce replaced by a velocity write, weld removed. | `fuzz`, `reduction`, `bodyforce` |
| `fuzz-reduce-c1/r1148-vel` | Reduction of FUZZ round-005 seed 1148: BodyForce replaced by a velocity write. | `fuzz`, `reduction`, `bodyforce` |
| `fuzz-reduce-c1/r1167-nobp` | Reduction of FUZZ round-005 seed 1167: BodyPosition removed. | `fuzz`, `reduction`, `bodyposition` |
| `fuzz-reduce-c1/r1167-novel` | Reduction of FUZZ round-005 seed 1167: starting velocity write removed. | `fuzz`, `reduction`, `bodyposition` |
| `fuzz-reduce-c1/r1167-novf` | Reduction of FUZZ round-005 seed 1167: VectorForce removed. | `fuzz`, `reduction`, `bodyposition` |
| `fuzz-reduce-c1/r1167-noweld` | Reduction of FUZZ round-005 seed 1167: weld removed. | `fuzz`, `reduction`, `bodyposition` |
| `fuzz-reduce-c1/r1168-block` | Reduction of FUZZ round-005 seed 1168: block instead of the original shape. | `fuzz`, `reduction`, `bodygyro` |
| `fuzz-reduce-c1/r1168-nocpp` | Reduction of FUZZ round-005 seed 1168: default physical properties. | `fuzz`, `reduction`, `bodygyro` |
| `fuzz-reduce-c1/r1168-oneaxis` | Reduction of FUZZ round-005 seed 1168: target on one axis. | `fuzz`, `reduction`, `bodygyro` |
| `fuzz-reduce-c1/r1168-server` | Reduction of FUZZ round-005 seed 1168: server context. | `fuzz`, `reduction`, `bodygyro` |
| `fuzz-reduce-c1/r1168-upright` | Reduction of FUZZ round-005 seed 1168: rotations removed. | `fuzz`, `reduction`, `bodygyro` |
| `fuzz-reduce-c1/r1172-block` | Reduction of FUZZ round-005 seed 1172: block instead of the original shape. | `fuzz`, `reduction`, `rocketpropulsion` |
| `fuzz-reduce-c1/r1172-nogravity` | Reduction of FUZZ round-005 seed 1172: zero gravity. | `fuzz`, `reduction`, `rocketpropulsion` |
| `fuzz-reduce-c1/r1172-plain` | Reduction of FUZZ round-005 seed 1172: plain shape and properties, no rotations. | `fuzz`, `reduction`, `rocketpropulsion` |
| `fuzz-reduce-c1/r1172-upright` | Reduction of FUZZ round-005 seed 1172: rotations removed. | `fuzz`, `reduction`, `rocketpropulsion` |
| `controllers/ground-walk-turn` | A Humanoid-free root driven by a ControllerManager: GroundController active with a floor ControllerPartSensor, MovingDirection +x from PH10, turned to +z at PH60; at PH100 the script switches to the AirController and adds an upward velocity, as a jump would. | `controllermanager`, `groundcontroller`, `aircontroller` |
| `fluid-forces/plate-glide` | Probe of aerodynamic forces: a light 4x0.2x4 plate with EnableFluidForces thrown at 30 studs/s, rolled 15 degrees, the same plate with EnableFluidForces off, and a light 2-stud ball with it on. The script tries to set Workspace.FluidForces to Experimental and notes whether it could; GlobalWind turns to (0, 0, 20) at PH30. | `fluidforces`, `aerodynamics`, `enablefluidforces` |
| `fuzz-reduce-c1/r1182-nothrust` | Reduction of FUZZ round-005 seed 1182: thrust removed. | `fuzz`, `reduction`, `touch` |
| `fuzz-reduce-c1/r1182-novel` | Reduction of FUZZ round-005 seed 1182: starting velocity write removed. | `fuzz`, `reduction`, `touch` |
| `fuzz-reduce-c1/r1182-noweld` | Reduction of FUZZ round-005 seed 1182: weld removed. | `fuzz`, `reduction`, `touch` |
| `fuzz-reduce-c1/r1182-upright` | Reduction of FUZZ round-005 seed 1182: rotations removed. | `fuzz`, `reduction`, `touch` |
| `fuzz-reduce-c1/r1186-block` | Reduction of FUZZ round-005 seed 1186: block instead of the original shape. | `fuzz`, `reduction`, `weldconstraint` |
| `fuzz-reduce-c1/r1186-nospin` | Reduction of FUZZ round-005 seed 1186: starting spin removed. | `fuzz`, `reduction`, `weldconstraint` |
| `fuzz-reduce-c1/r1186-noweld-block` | Reduction of FUZZ round-005 seed 1186: weld removed, block instead of the original shape. | `fuzz`, `reduction`, `weldconstraint` |
| `fuzz-reduce-c1/r1186-noweld` | Reduction of FUZZ round-005 seed 1186: weld removed. | `fuzz`, `reduction`, `weldconstraint` |
| `fuzz-reduce-c1/r1186-small` | Reduction of FUZZ round-005 seed 1186: smaller body. | `fuzz`, `reduction`, `weldconstraint` |
| `fuzz-reduce-c1/r1199-nospin` | Reduction of FUZZ round-005 seed 1199: starting spin removed. | `fuzz`, `reduction`, `nocollisionconstraint` |
| `fuzz-reduce-c1/r1199-nothrust-nospin` | Reduction of FUZZ round-005 seed 1199: thrust removed, starting spin removed. | `fuzz`, `reduction`, `nocollisionconstraint` |
| `fuzz-reduce-c1/r1199-nothrust` | Reduction of FUZZ round-005 seed 1199: thrust removed. | `fuzz`, `reduction`, `nocollisionconstraint` |
| `fuzz-reduce-c1/r1199-plainballast` | Reduction of FUZZ round-005 seed 1199: unrotated block ballast. | `fuzz`, `reduction`, `nocollisionconstraint` |
| `fuzz-reduce-c1/r1214-block-notorque` | Reduction of FUZZ round-005 seed 1214: block instead of the original shape, Torque removed. | `fuzz`, `reduction`, `rocketpropulsion` |
| `fuzz-reduce-c1/r1214-block` | Reduction of FUZZ round-005 seed 1214: block instead of the original shape. | `fuzz`, `reduction`, `rocketpropulsion` |
| `fuzz-reduce-c1/r1214-nospin` | Reduction of FUZZ round-005 seed 1214: starting spin removed. | `fuzz`, `reduction`, `rocketpropulsion` |
| `fuzz-reduce-c1/r1214-notorque` | Reduction of FUZZ round-005 seed 1214: Torque removed. | `fuzz`, `reduction`, `rocketpropulsion` |
| `fuzz-reduce-c1/r1218-block-upright` | Reduction of FUZZ round-005 seed 1218: block instead of the original shape, rotations removed. | `fuzz`, `reduction`, `flight` |
| `fuzz-reduce-c1/r1218-block` | Reduction of FUZZ round-005 seed 1218: block instead of the original shape. | `fuzz`, `reduction`, `flight` |
| `fuzz-reduce-c1/r1218-nospin` | Reduction of FUZZ round-005 seed 1218: starting spin removed. | `fuzz`, `reduction`, `flight` |
| `fuzz-reduce-c1/r1218-upright` | Reduction of FUZZ round-005 seed 1218: rotations removed. | `fuzz`, `reduction`, `flight` |
| `loopback-ownership/auto-owner-distance` | Which bodies Roblox gives a player by distance, and when. A player character stands at the origin until PH100, then walks +x until PH230. Fourteen 1-stud balls float at the root's height 6 to 400 studs to the side (+z), each held up by a VectorForce and rising at 0.5 stud/s so it stays awake, with collisions off. Three 2x1x2 blocks rest on the floor 6, 10 and 14 studs to the other side (-z) and fall asleep. A floating ball 6 studs behind the character takes a server velocity write at PH60. The server notes each body's owner when it changes and every 10 frames. | `loopback`, `ownership`, `humanoid`, `auto-ownership` |
| `loopback-ownership/auto-owner-timing` | When automatic ownership by distance reacts. A player character stands at the origin. Floating awake 1-stud balls (VectorForce, collisions off): Late8 made at PH50 and Late8b at PH150, 8 studs away; Fly made 60 studs out at PH0 and moving through the character at 10 stud/s; Vel8 (server velocity write at PH30), Pose8 (server CFrame write at PH30), Color8 (server Color write at PH30) and Still8 (no write), each 8 studs away. The server notes each body's owner and auto flag when they change and every 10 frames. | `loopback`, `ownership`, `auto-ownership` |
| `loopback-ownership/auto-reassign-timing` | When SetNetworkOwnershipAuto gives a player its standing R6 character back: the server takes the root and gives it back to automatic ownership at frames of different phases (once from a manual grant, once two frames after taking it, once while already automatic) and notes the owner right before and after each call and after physics for 40 frames. The client notes its PH clock, its character's first heights, when the player-owned scenes' waits resume, when each call reaches it and whether it simulates the root. | `loopback`, `ownership`, `auto-ownership` |
| `loopback-ownership/awake-count-characters` | Workspace:GetNumAwakeParts on a playing client and its server (clients=2) while the client asks the server to load its own R6 character (7 parts and a massless welded hat) and then the other player's, and to remove them. Each side notes its count from 2 frames before to 36 after each step: the server from its handler's frame, the client from the frame the step arrives. | `loopback`, `ownership`, `humanoid`, `awake-count` |
| `loopback-ownership/awake-count-owners` | Workspace:GetNumAwakeParts on a playing client and its server (clients=2) for still and drifting groups the server, this client, the other client and this client alone (local parts) own, 1, 2, 4 and 8 parts so the count tells them apart, then a drifting server part and a sleeping client group handed from owner to owner. Each side notes its count from 2 frames before to 20 after each step and 40 after it. | `loopback`, `ownership`, `sleep`, `awake-count` |
| `fuzz-reduce-c1/r1218-upright-high` | r1218-upright started at y = 1000: does the wedge's velocity offset follow its height? | `fuzz`, `reduction`, `flight` |
| `fuzz-reduce-c1/r1218-upright-spin24` | r1218-upright with spin 24 rad/s: how the wedge's velocity offset scales with spin. | `fuzz`, `reduction`, `flight` |
| `fuzz-reduce-c1/r1218-upright-spin6` | r1218-upright with spin 6 rad/s: how the wedge's velocity offset scales with spin. | `fuzz`, `reduction`, `flight` |
| `fuzz-reduce-c1/r1218-upright-yaw90` | r1218-upright turned 90 degrees about y: does the wedge's velocity offset stay along world z? | `fuzz`, `reduction`, `flight` |
| `loopback-ownership/character-hits-balls` | A player character walks +x from PH20 to PH125 through two 1-stud Plastic balls in its lane: one on the floor at foot height (x 8), one at hip height (x 16) resting on an anchored shelf that only balls collide with. Both roles trace the root and both balls; the server notes owners every 5 frames. The root also passes over the shelf (top y 2.5, below the floor ray's start at y 3), so this scene also tests whether the Humanoid floor sensor honours collision groups: a divergence there is not a push bug. | `loopback`, `ownership`, `humanoid` |
| `loopback-ownership/character-pushes-crate` | A player character (client-owned, R6, loaded explicitly) walks +x from PH20 to PH140 into an unanchored 4x4x4 Plastic crate whose near face is 10 studs ahead, then stands 30 frames. Both roles trace the root and the crate; the server notes both owners (GetNetworkOwner, GetNetworkOwnershipAuto) every 5 frames. | `loopback`, `ownership`, `humanoid` |
| `loopback-ownership/ownership-handoff-radius` | A player character walks +x from PH20 to PH120 past four unanchored 4x1x4 Plastic platforms, each resting on its own anchored pad at x 12 and 8, 64, 256 and 1024 studs to the side (z). Nothing touches them; the server wakes each with a 0.5 stud/s upward velocity at PH15 and PH100 (ownership may only reassign while awake) and notes each platform's automatic owner every 5 frames, so asleep-never-reassigned and out-of-radius read apart. | `loopback`, `ownership`, `humanoid` |
| `loopback-ownership/remote-view-lag` | How late each side shows a body another side simulates (clients=2): cubes drifting at 3 stud/s, owned by the server, this client and the other client, traced on both sides and handed between the server and this client twice. Three more lanes show what a new owner starts from: a body handed over at rest in the client's view, one whose velocity the server writes in the handler that hands it over, and one whose velocity the server writes while the client owns it. | `loopback`, `ownership`, `replication`, `remote-view` |
| `material-pairs/sample-bounce` | Material-pair restitution sample: 2-stud balls dropped from 8 studs onto floors of another material: Plastic on Marble, Wood on Foil, Slate on Rubber, Brick on Granite, CorrodedMetal on Sand, Metal on Neon, Fabric on Cobblestone, Snow on Glacier. | `elasticity`, `material`, `pairs` |
| `material-pairs/sample-slide-a` | Material-pair sample a of 4 (24 pairs spread over the table, each material once as the box): boxes slide at 15 studs/s from PH10 across floors of another material: Plastic on Concrete, SmoothPlastic on CorrodedMetal, Neon on Sand, Wood on Glass, WoodPlanks on Wood, Marble on Granite. | `friction`, `material`, `pairs` |
| `material-pairs/sample-slide-b` | Material-pair sample b of 4 (24 pairs spread over the table, each material once as the box): boxes slide at 15 studs/s from PH10 across floors of another material: Slate on DiamondPlate, Concrete on Fabric, Granite on Rubber, Brick on WoodPlanks, Pebble on Brick, Cobblestone on Foil. | `friction`, `material`, `pairs` |
| `material-pairs/sample-slide-c` | Material-pair sample c of 4 (24 pairs spread over the table, each material once as the box): boxes slide at 15 studs/s from PH10 across floors of another material: CorrodedMetal on Ice, DiamondPlate on Plastic, Foil on Marble, Metal on Pebble, Grass on Metal, Sand on Glacier. | `friction`, `material`, `pairs` |
| `material-pairs/sample-slide-d` | Material-pair sample d of 4 (24 pairs spread over the table, each material once as the box): boxes slide at 15 studs/s from PH10 across floors of another material: Fabric on SmoothPlastic, Ice on Slate, Glacier on Cobblestone, Snow on Grass, Glass on Snow, Rubber on Neon. | `friction`, `material`, `pairs` |
| `tool-grips/npc-equip-swing-drop` | A code-built R6 NPC (Humanoid, no player) standing on a floor equips a Tool with a 1x4x1 Handle at PH10 through Humanoid:EquipTool, swings the right arm through Motor6D.Transform from PH30 to PH60, and drops the tool at PH90 by parenting it to workspace, so the RightGrip goes and the handle falls. | `tool`, `grip`, `humanoid` |
| `fuzz-reduce-c1/r1199-rod-block` | Reduction of FUZZ round-005 seed 1199: the same lone spinning rod as a Part. | `fuzz`, `reduction`, `nocollisionconstraint` |
| `fuzz-reduce-c1/r1199-rod` | Reduction of FUZZ round-005 seed 1199: the 2x200x2 truss alone, spinning in free flight (no ballast, NoCollision, floor or thrust). | `fuzz`, `reduction`, `nocollisionconstraint` |
| `constraint-props/spring-stop-free-above-min` | Variant of spring-length-limits for the lower length stop: FreeLength 2.5, MinLength 2, weight hung at length 2 (FreeLength differs from MinLength). Stiffness 20, Damping 0.5, MaxLength 5; CurrentLength is noted at f1-f6. | `spring`, `limits`, `constraint-props` |
| `constraint-props/spring-stop-inactive` | Variant of spring-length-limits for the lower length stop: FreeLength 2, MinLength 1.5, weight hung at length 2 (the stop is not active). Stiffness 20, Damping 0.5, MaxLength 5; CurrentLength is noted at f1-f6. | `spring`, `limits`, `constraint-props` |
| `constraint-props/spring-stop-inside` | Variant of spring-length-limits for the lower length stop: FreeLength 2, MinLength 2, weight hung at length 1.99 (just inside the stop). Stiffness 20, Damping 0.5, MaxLength 5; CurrentLength is noted at f1-f6. | `spring`, `limits`, `constraint-props` |
| `constraint-props/spring-stop-limits-off` | Variant of spring-length-limits for the lower length stop: as spring-length-limits with LimitsEnabled false. Stiffness 20, Damping 0.5, MaxLength 5; CurrentLength is noted at f1-f6. | `spring`, `limits`, `constraint-props` |
| `constraint-props/spring-stop-outside` | Variant of spring-length-limits for the lower length stop: FreeLength 2, MinLength 2, weight hung at length 2.01 (just outside the stop). Stiffness 20, Damping 0.5, MaxLength 5; CurrentLength is noted at f1-f6. | `spring`, `limits`, `constraint-props` |
| `constraint-props/spring-stop-sideways` | Variant of spring-length-limits for the lower length stop: as spring-length-limits with the weight given 12 studs/s sideways at the start. Stiffness 20, Damping 0.5, MaxLength 5; CurrentLength is noted at f1-f6. | `spring`, `limits`, `constraint-props` |
| `fuzz-reduce-c1/r1221-nohumanoid-nofloor` | Reduction of FUZZ round-006 seed 1221: humanoid and its knockback removed, floor removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1221-nohumanoid` | Reduction of FUZZ round-006 seed 1221: humanoid and its knockback removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1227-nocontact` | Reduction of FUZZ round-006 seed 1227: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1227-nomover` | Reduction of FUZZ round-006 seed 1227: BodyAngularVelocity removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1227-noweld` | Reduction of FUZZ round-006 seed 1227: weld removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1230-nocontact-noforce` | Reduction of FUZZ round-006 seed 1230: floor and debris removed, BodyForce removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1230-nocontact` | Reduction of FUZZ round-006 seed 1230: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1230-noforce` | Reduction of FUZZ round-006 seed 1230: BodyForce removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1234-nocrate` | Reduction of FUZZ round-006 seed 1234: crate removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1250-nocontact-novel` | Reduction of FUZZ round-006 seed 1250: floor and debris removed, starting velocity write removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1250-nocontact` | Reduction of FUZZ round-006 seed 1250: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1250-nodebris` | Reduction of FUZZ round-006 seed 1250: falling debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1256-nocrate` | Reduction of FUZZ round-006 seed 1256: crate removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1259-nohumanoid-upright` | Reduction of FUZZ round-006 seed 1259: humanoid and its knockback removed, rotations removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1259-nohumanoid` | Reduction of FUZZ round-006 seed 1259: humanoid and its knockback removed. | `fuzz`, `reduction`, `composite` |
| `material-pairs/rubber-bounce-box-a` | Rubber row and column of the material-pair table, bounces: Rubber on the first 12 materials. 2-stud balls dropped from 8 studs: Rubber on Plastic, Rubber on SmoothPlastic, Rubber on Neon, Rubber on Wood, Rubber on WoodPlanks, Rubber on Marble, Rubber on Slate, Rubber on Concrete, Rubber on Granite, Rubber on Brick, Rubber on Pebble, Rubber on Cobblestone. | `elasticity`, `material`, `pairs` |
| `material-pairs/rubber-bounce-box-b` | Rubber row and column of the material-pair table, bounces: Rubber on the last 12 materials (Rubber on Rubber included). 2-stud balls dropped from 8 studs: Rubber on CorrodedMetal, Rubber on DiamondPlate, Rubber on Foil, Rubber on Metal, Rubber on Grass, Rubber on Sand, Rubber on Fabric, Rubber on Ice, Rubber on Glacier, Rubber on Snow, Rubber on Glass, Rubber on Rubber. | `elasticity`, `material`, `pairs` |
| `material-pairs/rubber-bounce-floor-a` | Rubber row and column of the material-pair table, bounces: the first 12 other materials on Rubber. 2-stud balls dropped from 8 studs: Plastic on Rubber, SmoothPlastic on Rubber, Neon on Rubber, Wood on Rubber, WoodPlanks on Rubber, Marble on Rubber, Slate on Rubber, Concrete on Rubber, Granite on Rubber, Brick on Rubber, Pebble on Rubber, Cobblestone on Rubber. | `elasticity`, `material`, `pairs` |
| `material-pairs/rubber-bounce-floor-b` | Rubber row and column of the material-pair table, bounces: the last 11 other materials on Rubber. 2-stud balls dropped from 8 studs: CorrodedMetal on Rubber, DiamondPlate on Rubber, Foil on Rubber, Metal on Rubber, Grass on Rubber, Sand on Rubber, Fabric on Rubber, Ice on Rubber, Glacier on Rubber, Snow on Rubber, Glass on Rubber. | `elasticity`, `material`, `pairs` |
| `material-pairs/rubber-slide-box-a` | Rubber row and column of the material-pair table, slides: Rubber on the first 12 materials. 2-stud boxes slide at 15 studs/s from PH10 across 80-stud floors: Rubber on Plastic, Rubber on SmoothPlastic, Rubber on Neon, Rubber on Wood, Rubber on WoodPlanks, Rubber on Marble, Rubber on Slate, Rubber on Concrete, Rubber on Granite, Rubber on Brick, Rubber on Pebble, Rubber on Cobblestone. | `friction`, `material`, `pairs` |
| `material-pairs/rubber-slide-box-b` | Rubber row and column of the material-pair table, slides: Rubber on the last 12 materials (Rubber on Rubber included). 2-stud boxes slide at 15 studs/s from PH10 across 80-stud floors: Rubber on CorrodedMetal, Rubber on DiamondPlate, Rubber on Foil, Rubber on Metal, Rubber on Grass, Rubber on Sand, Rubber on Fabric, Rubber on Ice, Rubber on Glacier, Rubber on Snow, Rubber on Glass, Rubber on Rubber. | `friction`, `material`, `pairs` |
| `material-pairs/rubber-slide-floor-a` | Rubber row and column of the material-pair table, slides: the first 12 other materials on Rubber. 2-stud boxes slide at 15 studs/s from PH10 across 80-stud floors: Plastic on Rubber, SmoothPlastic on Rubber, Neon on Rubber, Wood on Rubber, WoodPlanks on Rubber, Marble on Rubber, Slate on Rubber, Concrete on Rubber, Granite on Rubber, Brick on Rubber, Pebble on Rubber, Cobblestone on Rubber. | `friction`, `material`, `pairs` |
| `material-pairs/rubber-slide-floor-b` | Rubber row and column of the material-pair table, slides: the last 11 other materials on Rubber. 2-stud boxes slide at 15 studs/s from PH10 across 80-stud floors: CorrodedMetal on Rubber, DiamondPlate on Rubber, Foil on Rubber, Metal on Rubber, Grass on Rubber, Sand on Rubber, Fabric on Rubber, Ice on Rubber, Glacier on Rubber, Snow on Rubber, Glass on Rubber. | `friction`, `material`, `pairs` |
| `fluid-forces/ball-drag` | A 2-stud ball thrown at (40, 20, 0) studs/s. Light parts (density 0.1) with EnableFluidForces on; aerodynamics needs Workspace.FluidForces = Experimental in the place (capture --fluid-forces Experimental), the default place is the drag-free control. | `fluidforces`, `aerodynamics`, `ball` |
| `fluid-forces/plate-aoa-0` | A 4x0.2x4 plate pitched 0 degrees nose-up, thrown at 40 studs/s along x. Light parts (density 0.1) with EnableFluidForces on; aerodynamics needs Workspace.FluidForces = Experimental in the place (capture --fluid-forces Experimental), the default place is the drag-free control. | `fluidforces`, `aerodynamics`, `plate` |
| `fluid-forces/plate-aoa-10` | A 4x0.2x4 plate pitched 10 degrees nose-up, thrown at 40 studs/s along x. Light parts (density 0.1) with EnableFluidForces on; aerodynamics needs Workspace.FluidForces = Experimental in the place (capture --fluid-forces Experimental), the default place is the drag-free control. | `fluidforces`, `aerodynamics`, `plate` |
| `fluid-forces/plate-aoa-30` | A 4x0.2x4 plate pitched 30 degrees nose-up, thrown at 40 studs/s along x. Light parts (density 0.1) with EnableFluidForces on; aerodynamics needs Workspace.FluidForces = Experimental in the place (capture --fluid-forces Experimental), the default place is the drag-free control. | `fluidforces`, `aerodynamics`, `plate` |
| `fluid-forces/rod-spin` | A 0.4x12x0.4 rod tumbling end over end at 10 rad/s about z while thrown at 20 studs/s along x. Light parts (density 0.1) with EnableFluidForces on; aerodynamics needs Workspace.FluidForces = Experimental in the place (capture --fluid-forces Experimental), the default place is the drag-free control. | `fluidforces`, `aerodynamics`, `rod` |
| `fuzz-reduce-c1/r1221-nohumanoid-nofloor-noattrot` | Reduction of FUZZ round-006 seed 1221: humanoid and its knockback removed, floor removed, attachment orientation removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1221-nohumanoid-nofloor-plainpivot` | Reduction of FUZZ round-006 seed 1221: humanoid and its knockback removed, floor removed, unrotated pivot. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1279-nocontact-nomover` | Reduction of FUZZ round-006 seed 1279: floor and debris removed, mover removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1279-nocontact` | Reduction of FUZZ round-006 seed 1279: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1279-nomover` | Reduction of FUZZ round-006 seed 1279: mover removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1314-nocontact-nomover` | Reduction of FUZZ round-006 seed 1314: floor and debris removed, mover removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1314-nocontact` | Reduction of FUZZ round-006 seed 1314: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1314-nomover` | Reduction of FUZZ round-006 seed 1314: mover removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1326-nocontact-noforce` | Reduction of FUZZ round-006 seed 1326: floor and debris removed, BodyForce removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1326-nocontact` | Reduction of FUZZ round-006 seed 1326: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1326-noforce` | Reduction of FUZZ round-006 seed 1326: BodyForce removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1337-nocontact-nothrust` | Reduction of FUZZ round-006 seed 1337: floor and debris removed, thrust removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1337-nocontact` | Reduction of FUZZ round-006 seed 1337: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1337-nothrust` | Reduction of FUZZ round-006 seed 1337: thrust removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1199-rod-late` | The lone r1199 rod (2x200x2 TrussPart, gravity 24) born at rest; its velocity (4, 0.5, -2) and spin (0.5, 0.5, -2) are written by script at PH10, after birth, to separate the steady free-spin step from the birth frame. | `fuzz`, `reduction`, `spin` |
| `fuzz-reduce-c1/r1199-rod-nullrow` | The lone r1199 rod (2x200x2 TrussPart, gravity 24, velocity (4, 0.5, -2), spin (0.5, 0.5, -2)) with an AngularVelocity of MaxTorque 0 attached, so Studio's solver trace has an island to log; it should move exactly like r1199-rod. | `fuzz`, `reduction`, `spin` |
| `fuzz-reduce-c1/r1345-nocontact` | Reduction of FUZZ round-006 seed 1345: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1345-nodebris` | Reduction of FUZZ round-006 seed 1345: falling debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1350-nocontact` | Reduction of FUZZ round-006 seed 1350: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1350-notorque` | Reduction of FUZZ round-006 seed 1350: Torque removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1350-noweld` | Reduction of FUZZ round-006 seed 1350: weld removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1369-nocontact` | Reduction of FUZZ round-006 seed 1369: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1369-noweld` | Reduction of FUZZ round-006 seed 1369: weld removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1372-nodebris` | Reduction of FUZZ round-006 seed 1372: falling debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1372-nomover` | Reduction of FUZZ round-006 seed 1372: mover removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1372-upright` | Reduction of FUZZ round-006 seed 1372: rotations removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1373-nocontact` | Reduction of FUZZ round-006 seed 1373: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1373-notorque` | Reduction of FUZZ round-006 seed 1373: Torque removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1347-nocontact` | Reduction of FUZZ round-006 seed 1347: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1347-nogyro` | Reduction of FUZZ round-006 seed 1347: BodyGyro removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1199-rod-sweep-l20-s05` | FLOAT-O birth-frame sweep of the lone r1199 rod: a 2x20x2 TrussPart (gravity 24, same CFrame and velocity) spinning at (0.5, 0.5, -2) x 0.5 = (0.25, 0.25, -1) rad/s from birth. | `fuzz`, `reduction`, `spin` |
| `fuzz-reduce-c1/r1199-rod-sweep-l20-s1` | FLOAT-O birth-frame sweep of the lone r1199 rod: a 2x20x2 TrussPart (gravity 24, same CFrame and velocity) spinning at (0.5, 0.5, -2) x 1 = (0.5, 0.5, -2) rad/s from birth. | `fuzz`, `reduction`, `spin` |
| `fuzz-reduce-c1/r1199-rod-sweep-l20-s2` | FLOAT-O birth-frame sweep of the lone r1199 rod: a 2x20x2 TrussPart (gravity 24, same CFrame and velocity) spinning at (0.5, 0.5, -2) x 2 = (1, 1, -4) rad/s from birth. | `fuzz`, `reduction`, `spin` |
| `fuzz-reduce-c1/r1199-rod-sweep-l200-s05` | FLOAT-O birth-frame sweep of the lone r1199 rod: a 2x200x2 TrussPart (gravity 24, same CFrame and velocity) spinning at (0.5, 0.5, -2) x 0.5 = (0.25, 0.25, -1) rad/s from birth. | `fuzz`, `reduction`, `spin` |
| `fuzz-reduce-c1/r1199-rod-sweep-l200-s1` | FLOAT-O birth-frame sweep of the lone r1199 rod: a 2x200x2 TrussPart (gravity 24, same CFrame and velocity) spinning at (0.5, 0.5, -2) x 1 = (0.5, 0.5, -2) rad/s from birth. | `fuzz`, `reduction`, `spin` |
| `fuzz-reduce-c1/r1199-rod-sweep-l200-s2` | FLOAT-O birth-frame sweep of the lone r1199 rod: a 2x200x2 TrussPart (gravity 24, same CFrame and velocity) spinning at (0.5, 0.5, -2) x 2 = (1, 1, -4) rad/s from birth. | `fuzz`, `reduction`, `spin` |
| `assembly-apis/weld-place` | Weld-place rule (CORE-O), reduced from FUZZ 1227 without its mover or contact: a rotated cylinder and a rotated ball welded by a WeldConstraint fall free from rest (the ball is the assembly root). Plain: weld made after both CFrames are set. Ulp1 and Ulp2: the follower's CFrame is then rewritten 1 ULP off in x, or 2 ULPs off in x and y. Skew: the follower is rewritten with its first rotation column scaled by 1 + 2^-22 (not orthonormal). RootUlp: the root is rewritten 1 ULP off in x. Both parts' CFrames and the assembly root are noted after the weld and after the write. | `weldconstraint`, `assembly-pose`, `cframe` |
| `wake-triggers/moved-load` | Moved-load rule (CORE-O): sleeping 2-stud boxes are lifted at PH75 by one script write. Nine rest on the anchored floor: CFrame, Position and PivotTo writes, each by 0.1, 0.5 and 2 studs. Three more rest on a sleeping box (itself on the floor) and are lifted 0.5 stud by each write kind. Each moved box's position is noted right after the write and at the next PostSimulation. | `sleep`, `wake`, `cframe` |
| `fuzz-reduce-c1/r1407-nodebris` | Reduction of FUZZ round-006 seed 1407: falling debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1407-nomover` | Reduction of FUZZ round-006 seed 1407: mover removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1411-nocontact-notorque` | Reduction of FUZZ round-006 seed 1411: floor and debris removed, Torque removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1411-nocontact` | Reduction of FUZZ round-006 seed 1411: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1411-notorque` | Reduction of FUZZ round-006 seed 1411: Torque removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1416-noanim` | Reduction of FUZZ round-006 seed 1416: AnimationConstraint removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1416-nomover` | Reduction of FUZZ round-006 seed 1416: mover removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1420-nocontact` | Reduction of FUZZ round-006 seed 1420: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1420-nodebris` | Reduction of FUZZ round-006 seed 1420: falling debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1382-nocontact` | Reduction of FUZZ round-006 seed 1382: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1382-nodebris` | Reduction of FUZZ round-006 seed 1382: falling debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1385-nocontact` | Reduction of FUZZ round-006 seed 1385: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1385-nomover` | Reduction of FUZZ round-006 seed 1385: mover removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1386-nocontact-nomover` | Reduction of FUZZ round-006 seed 1386: floor and debris removed, mover removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1386-nocontact` | Reduction of FUZZ round-006 seed 1386: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1386-nomover` | Reduction of FUZZ round-006 seed 1386: mover removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1387-nocontact` | Reduction of FUZZ round-006 seed 1387: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1387-nomover` | Reduction of FUZZ round-006 seed 1387: mover removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1393-nocontact` | Reduction of FUZZ round-006 seed 1393: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1401-nohumanoid-nofloor` | Reduction of FUZZ round-006 seed 1401: humanoid (and any knockback) removed, floor removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1401-nohumanoid` | Reduction of FUZZ round-006 seed 1401: humanoid (and any knockback) removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1404-nomover` | Reduction of FUZZ round-006 seed 1404: mover removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1404-noweld` | Reduction of FUZZ round-006 seed 1404: weld removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1406-nocontact` | Reduction of FUZZ round-006 seed 1406: floor and debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1406-nodebris` | Reduction of FUZZ round-006 seed 1406: falling debris removed. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1454-d2only` | Reduction of FUZZ round-007 seed 1454: floor and the d2 cylinder only. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1462-releaseonly` | Reduction of FUZZ round-007 seed 1462: only the PH3 release kept. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1462-teleportonly` | Reduction of FUZZ round-007 seed 1462: only the PH3 teleport kept. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1471-density3` | Reduction of FUZZ round-007 seed 1471: density tripled through CustomPhysicalProperties instead of the resize. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1471-halfy` | Reduction of FUZZ round-007 seed 1471: resized by (1, 0.5, 1) instead. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1471-samesize` | Reduction of FUZZ round-007 seed 1471: the resize rewrites the same Size. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1471-x2size` | Reduction of FUZZ round-007 seed 1471: resized by (2, 1, 1) instead. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1485-resizeonly` | Reduction of FUZZ round-007 seed 1485: only the PH5 resize kept. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1485-teleportonly` | Reduction of FUZZ round-007 seed 1485: only the PH3 teleport kept. | `fuzz`, `reduction`, `composite` |
| `measure-contact/mover-deep-overlap` | Deep overlap under a mover (CORE-O, from FUZZ 1455): ten 2-stud concrete blocks rest on a rubber floor (gravity 96), each alone in its lane. At PH20 each is resized taller about its centre, pushing its bottom 2.05 studs (deep lanes) or 0.5 stud (shallow lanes) into the floor. Lanes per depth: no mover; BodyVelocity (-3, -3, 0.5), MaxForce (2000, 2000, 4), P 96 as in 1455; LinearVelocity with the same velocity and MaxForce 2000; non-rigid AlignPosition holding the start position (MaxForce 2000, Responsiveness 10); Torque (0, 5, 0) only. | `contact`, `overlap`, `penetration` |
| `quasi-games/bulkmove-anchored-root` | Four models (anchored root, three unanchored non-colliding parts on Motor6Ds) walk a path with a right-angle turn at 8-16 studs/s, all moved by one workspace:BulkMoveTo with FireCFrameChanged each frame. | `quasi-games`, `kinematic`, `bulk-move` |
| `quasi-games/dash-peraxis-ground` | Two R6 rigs, one standing and one walking along z, dash: a World Vector LinearVelocity with PerAxis MaxAxesForce (50000, 50000, 50000) holds (120, 0, 0) for 12 frames and is destroyed. | `quasi-games`, `humanoid`, `linear-velocity` |
| `quasi-games/kart-track-writes` | An unanchored non-colliding kart body is written onto a hilly circular track every frame (CFrame, the track's velocity, zero spin) with a PlatformStand R6 rider welded on; the step after each write is what the trace sees. | `quasi-games`, `kinematic`, `cframe-write` |
| `quasi-games/lobby-fling` | Three standing R6 rigs each get a BodyVelocity of 150 studs/s in a random upward direction (MaxForce 1e5 per axis, P 1250) at PH10, destroyed at PH40; they fly and land. | `quasi-games`, `humanoid`, `body-velocity` |
| `quasi-games/pickup-orb-chase` | An anchored non-colliding ball spawns at a chest, then is unanchored with an AlignPosition (MaxVelocity 500) to the RootAttachment of an R6 rig walking away, and chases it. | `quasi-games`, `align-position`, `max-velocity` |
| `quasi-games/rock-burst-ghost-player` | Seven 0.6x0.8x0.4 rocks get Velocity writes forward and up from in front of a placed unit, fly through a player rig whose collision group ignores theirs, land, shrink to nothing from PH58 and are removed at PH88. | `quasi-games`, `debris`, `collision-groups` |
| `quasi-games/shockwave-impulse-debris` | Eight 2-3 stud blocks spawn overlapping at one point on the client and are launched with ApplyImpulse (mass x (reach / 0.5 s + half the airtime's gravity)) and ApplyAngularImpulse, land, and shrink away after 2-3 s. | `quasi-games`, `debris`, `impulse` |
| `quasi-games/start-grid-pin` | A walking R6 rig is pinned at PH20 (root Anchored, both velocities zeroed, PivotTo a grid slot turned 90 degrees and half a stud up) and released at PH60; its MoveTo target is not reissued. | `quasi-games`, `humanoid`, `anchored` |
| `fuzz-reduce-c1/r1523-nofloor-up` | Reduction of FUZZ round-007 seed 1523: floor removed, teleport target raised to y 4. | `fuzz`, `reduction`, `composite` |
| `fuzz-reduce-c1/r1523-nofloor` | Reduction of FUZZ round-007 seed 1523: floor removed. | `fuzz`, `reduction`, `composite` |
| `measure-contact/mover-deep-overlap-holds` | Deep overlap under holding movers (MOVERS-O, follow-up to mover-deep-overlap): ten 2-stud concrete blocks rest on a rubber floor (gravity 96), each alone in its lane. At PH20 each is resized taller about its centre, pushing its bottom 2.05 studs (deep lanes) or 0.5 stud (shallow lanes) into the floor. Lanes per depth: LinearVelocity (-3, -3, 0.5) at MaxForce 1 and at MaxForce 100000; rigid AlignPosition holding the start position; BodyPosition holding the start position (default MaxForce, P and D); a zero VectorForce as the control. | `contact`, `overlap`, `penetration` |
| `fuzz-reduce-c1/r1199-rod-sweep-l200-s075` | FLOAT-O birth-frame sweep of the lone r1199 rod: a 2x200x2 TrussPart (gravity 24, same CFrame and velocity) spinning at (0.5, 0.5, -2) x 0.75 = (0.375, 0.375, -1.5) rad/s from birth. | `fuzz`, `reduction`, `spin` |
| `fuzz-reduce-c1/r1199-rod-sweep-l200-s11` | FLOAT-O birth-frame sweep of the lone r1199 rod: a 2x200x2 TrussPart (gravity 24, same CFrame and velocity) spinning at (0.5, 0.5, -2) x 1.1 = (0.55, 0.55, -2.2) rad/s from birth. | `fuzz`, `reduction`, `spin` |
| `fuzz-reduce-c1/r1199-rod-sweep-l200-s12` | FLOAT-O birth-frame sweep of the lone r1199 rod: a 2x200x2 TrussPart (gravity 24, same CFrame and velocity) spinning at (0.5, 0.5, -2) x 1.2 = (0.6, 0.6, -2.4) rad/s from birth. | `fuzz`, `reduction`, `spin` |
| `assembly-apis/weld-place-root` | Weld-place rule, which side moves (CORE-O follow-up to weld-place): a rotated cylinder (Part0) and a rotated ball (Part1) at non-dyadic positions are joined and fall free; RootPriority 1 on one part picks the assembly root. Part1Root and Part0Root: WeldConstraint with Part0 and Part1 set before Parent. ParentFirst: Parent set first, then Part0, then Part1 (Part1 root). Identity: unrotated parts at dyadic positions (Part1 root), the exact round-trip control. InFlight: both parts fall from rest and the weld is parented at PH5 (Part1 root). ClassicWeld: a Weld with C0 = Part0:Inverse() * Part1 and C1 identity (Part1 root). AnchoredPart1: Part1 anchored, Part0 free. Both parts' CFrames and the assembly root are noted right after the joint is complete. | `weldconstraint`, `weld`, `assembly-pose` |
| `wake-triggers/moved-load-asleep` | Moved-load rule, asleep versus awake (CORE-O follow-up to moved-load): 2-stud boxes rest each on its own anchored 4x2x4 pad, and one CFrame write moves each. Raise05 and Raise5: sleeping boxes raised 0.5 and 5 studs at PH75. OffEdge: a sleeping box moved 5 studs sideways at PH75, at the same height, past its pad's edge onto nothing. AwakeRaise05: a box raised 0.5 stud at PH10, before it can have slept. Each moved box's position is noted right after the write and at the next PostSimulation. | `sleep`, `wake`, `cframe` |
| `measure-contact/mover-deep-overlap-sleep` | Sleep under a shallow overlap (MOVERS-O, follow-up to mover-deep-overlap-holds): five 2-stud concrete blocks rest on a rubber floor (gravity 96), each alone in its lane. At PH20 each is resized taller about its centre, pushing its bottom 0.5 stud into the floor (0.25 stud in the Zero025 lane). Lanes: LinearVelocity at MaxForce 1 with VectorVelocity (-3, -3, 0.5) (Down), 0 (Zero), (-3, 0, 0.5) (Level), the zero-velocity one again at depth 0.25 (Zero025), and a zero VectorForce as the control. The run lasts 120 frames so the slow push-out can reach a sleep check. | `contact`, `overlap`, `penetration` |
| `measure-contact/mover-awake-rules` | Which movers keep a body awake (MOVERS-O, follow-up to mover-deep-overlap-sleep): ten 2-stud concrete blocks are born 0.5 stud deep in a rubber floor (gravity 96), each alone in its lane, so a slow push-out runs until a sleep check can freeze it. Lanes: LinearVelocity (0, -3, 0) at MaxForce 1, pushing into the floor (Blocked); LinearVelocity (-3, 0, 0.5) disabled (Disabled); the same at MaxForce 0 (NoForce); Line mode along x at -3, MaxForce 1 (Line); Plane mode (-3, 0.5) on the default plane, MaxForce 1 (Plane); AngularVelocity (0, 2, 0) at MaxTorque 1 (Spin); LinearVelocity (-3, 0, 0.5) at MaxForce 1 (Awake, control); a zero VectorForce (Asleep, control); a LinearVelocity (-3, 0, 0.5) at MaxForce 1 on block RelativeA, relative to Attachment1 on block RelativeB 4 studs away, both traced (Relative). | `contact`, `overlap`, `penetration` |
| `fuzz-reduce-c1/r1637-limitsflip` | Reduction of FUZZ round-008 seed 1637 (base measure-constraints/spring-rate-brackets): only the PH16 teleport kept, LimitsEnabled switched on for every spring (default MinLength 0, MaxLength 5). | `fuzz`, `edits`, `measurement` |
| `fuzz-reduce-c1/r1637-stiff2` | Reduction of FUZZ round-008 seed 1637 (base measure-constraints/spring-rate-brackets): only the PH16 teleport kept, every spring's Stiffness doubled. | `fuzz`, `edits`, `measurement` |
| `fuzz-reduce-c1/r1637-teleportonly` | Reduction of FUZZ round-008 seed 1637 (base measure-constraints/spring-rate-brackets): only the teleport-absolute edit at PH16 kept. | `fuzz`, `edits`, `measurement` |
| `measure-contact/align-hold-release` | What releases a soft AlignPosition's hold on a deep overlap (MOVERS-O, follow-up to mover-deep-overlap): six 2-stud concrete blocks rest on a rubber floor (gravity 96), each alone in its lane under a OneAttachment, non-rigid AlignPosition whose goal is the start position. At PH20 each is resized taller about its centre, pushing its bottom 2.05 studs into the floor. Lanes: Base (MaxForce 2000, Responsiveness 10); Force200000 (MaxForce 200000); Resp200 (Responsiveness 200); MaxVel001 (MaxVelocity 0.01); GoalBelow (goal 0.03 stud below the start); PerAxis (ForceLimitMode PerAxis, MaxAxesForce (2000, 2000, 2000)). | `contact`, `overlap`, `penetration` |
| `quasi-games/anchor-jump-hanging-welds` | Three anchored blocks carry unanchored, massless, non-colliding aura parts on WeldConstraints, one also a part held by a RigidConstraint between attachments, and a rig on an anchored root carries Motor6D limbs. One workspace:BulkMoveTo of only the anchored parts jumps everything 150 studs at PH20 and back up and over at PH50; the hanging parts must follow through their joints. | `quasi-games`, `bulk-move`, `anchored` |
| `quasi-games/arm-carry-handoff` | A three-part rider (anchored root plus two welded parts) is grabbed by rig A's animated arm at PH10: a Weld is made, then the rider's root is unanchored. PH40-46: the weld's C0 is moved over six frames to a turned grip. PH70: the weld's Part0 is handed to rig B's arm. Both rigs animate on anchored roots. | `quasi-games`, `weld`, `c0` |
| `quasi-games/prop-weld-release-regrab` | A massless, non-colliding prop is welded (Weld C0 grip) to rig A's animated arm. PH57: weld destroyed and prop anchored, then flown by CFrame writes to rig B with 2.5 rev/s spin. PH117: unanchored and welded to rig B's arm. PH128: the weld's Part0 is handed back to rig A's arm. PH150-204: C0 spun at a rate ramping from 2.5 to 8 rev/s. PH205: weld destroyed, prop made collidable and released with an impulse onto the floor. PH275: anchored again. | `quasi-games`, `weld`, `c0` |
| `quasi-games/rig-clone-churn` | An anchored-root rig animates (joint Transforms each frame). From PH20 to PH35 it is cloned once per frame (unanchored Motor6D limbs included) and each clone is destroyed three frames later. From PH40 to PH170 a small unanchored, non-colliding effect part is cloned every two or three frames at the hand with a velocity write and destroyed twelve frames later. | `quasi-games`, `clone`, `destroy` |
| `quasi-games/rig-collide-switch` | Two non-colliding rigs on anchored roots stand 3.5 studs apart over a floor, animating (joint Transforms each frame); rig A's Humanoid has EvaluateStateMachine, RequiresNeck and BreakJointsOnDeath off, and it carries two massless welded effect parts and one anchored welded effect part on its right arm. At PH30 every part of both rigs is switched to CanCollide true. | `quasi-games`, `cancollide`, `motor6d` |
| `quasi-games/shard-field-kinematic-vs-free` | A burst of shards from one point 20 studs up: twelve two-part shards are moved kinematically (anchored, no collision, one workspace:BulkMoveTo per frame along scripted decaying paths), and twelve matching two-part welded shards are free bodies launched at 170-330 studs/s with an angular impulse, colliding with a large floor. | `quasi-games`, `fast`, `impulse` |
| `quasi-games/sky-stage-loose-trail` | A stage model (two rigs on anchored roots, Motor6D limbs, joint Transforms written each frame) is pivoted to (2048, 2048, 2048) at PH6. Next to it, a loose unanchored trail part is left free while the scene waits, falls, and is anchored and put back at the hand at PH14. A second trail part is anchored from the start, as the control. | `quasi-games`, `stage`, `pivot` |
| `quasi-games/stash-character-lift` | A Humanoid character stands on a floor. At PH20 its root is anchored and the model pivoted 512 studs up while an anchored-root, non-colliding copy plays on the floor (cloned at PH22, joint Transforms written each frame, destroyed at PH70). At PH70 the character is pivoted back to its start pose and its root unanchored. | `quasi-games`, `humanoid`, `anchored` |
| `sleep-age/edit-restarts` | Which edits restart the sleep age (CORE-O): twelve 2-stud blocks are born resting exactly on their own anchored pads (no overlap) and would sleep around PH31. Each lane gets one edit, at PH20 (awake) or PH45 (asleep): SizeUp (Size to (2, 2.5, 2), raised 0.25 so the bottom stays on the pad), SizeSame (Size rewritten to its current value), Density (CustomPhysicalProperties density x3), CFrameSame (CFrame rewritten to its current value), Massless (a massless 0.2-stud part welded on), Color (control). Workspace:GetNumAwakeParts is noted every frame from PH18. | `sleep`, `wake`, `edit` |
| `events/touch-substep-late` | Follow-up to touch-substep-start: blocks set moving from rest at PH2 or PH3 were seen on a world-phase-dependent pose inside | `touch`, `filters` |
| `measure-contact/align-hold-gate` | Goal-error gate of a soft AlignPosition's hold on a deep overlap (MOVERS-O, follow-up to align-hold-release): nine 2-stud concrete blocks rest on a rubber floor (gravity 96), each alone in its lane under a OneAttachment, non-rigid AlignPosition (MaxForce 2000, Responsiveness 10) whose goal sits a set distance below the start position, so each block rests pressed toward its goal. At PH20 each is resized taller about its centre, pushing its bottom 2.05 studs into the floor. Lanes by goal offset in thousandths of a stud: Off000 (control), Off002, Off004, Off006, Off008, Off010, Off013, Off016, Off020. | `contact`, `overlap`, `penetration` |
| `measure-contact/align-near-goal-free` | Near-goal mode of a soft AlignPosition in free space (MOVERS-O, follow-up to align-hold-gate): zero gravity and no floor; three 2-stud concrete blocks, each under a OneAttachment, non-rigid AlignPosition (MaxForce 2000, Responsiveness 10) whose goal sits a set distance to the side (+X) of the start. Lanes: Side000 (goal at the start, control), Side006 (0.006 to the side, inside the floor gate), Side013 (0.013, outside it). | `movers`, `alignposition`, `zero-gravity` |
| `measure-contact/align-near-goal` | Near-goal mode of a soft AlignPosition (MOVERS-O, follow-up to align-hold-gate): thirteen 2-stud concrete blocks rest on a rubber floor (gravity 96), each alone in its lane under a OneAttachment, non-rigid AlignPosition (MaxForce 2000, Responsiveness 10 unless named) whose goal sits a set distance below the start position. No edits. Rate lanes, goal 0.006 below: Resp5, Resp20, Resp40, Resp100. Limit lanes, goal 0.006 below: Force1 (MaxForce 1), MaxVel0001 (MaxVelocity 0.001). Gate-edge lanes: Off0105, Off0110, Off0115, Off0120, Off0125 (goal 0.0105-0.0125 below), and Resp40Off010, Resp40Off013 (Responsiveness 40, goal 0.010 and 0.013 below). | `contact`, `movers`, `alignposition` |
| `sleep-age/edit-depth` | Does an edit that creates contact depth restart the sleep age (CORE-O, follow-up to edit-restarts): five 2-stud blocks are born resting exactly on their own anchored pads (no overlap) and would sleep around PH31. Each gets one edit at PH20, while still awake: SizeDeep (Size to (2, 3, 2) about its centre, 0.5 into the pad), SizeShallow (Size to (2, 2.5, 2), 0.25 into the pad), PushDeep (CFrame lowered 0.5, no Size change), SizeSide (Size to (2.5, 2, 2), no new depth), Color (control). Workspace:GetNumAwakeParts is noted every frame from PH18. | `sleep`, `wake`, `edit` |
| `measure-contact/spawn-depth-deep` | Deep spawns into a floor, at rest and thrown (TRIAGE-O, follow-up to spawn-depth-floor, after FUZZ round 008 seed 1801): at PH5, thirty-two free 4-stud parts are created, each in its own column, with their bottom (bounding box) 2.5, 3, 3.5 or 4 studs (top flush with the surface) below the top of an anchored 8-stud-thick floor. Each depth is spawned at rest and thrown at 60 studs/s along +Z. Shapes: Wedge, Block, Ball, Cylinder (axis along X). Lanes are named shape, depth in tenths and Rest or Throw: Wedge25Rest, Wedge25Throw, ... Cylinder40Throw. Eight more lanes (WedgeThinRest ... CylinderThinThrow) spawn each shape with its centre at the centre of a separate 2-stud-thick floor, so the part pokes out of both faces. | `contact`, `overlap`, `penetration` |
| `measure-contact/spawn-depth-floor` | Where Studio stops making contact for a part spawned into the floor (TRIAGE-O, after FUZZ round 008 seeds 1711, 1801, 1805, 1737 and 1773): at PH5, sixteen free 4-stud parts are created, each alone in its lane, with their bottom (bounding box) 0.1, 0.5, 1 or 2 studs (centre on the surface) below the top of an anchored floor. Shapes: Wedge, Block, Ball, Cylinder (axis along X). Lanes are named shape and depth in tenths: Wedge01, Wedge05, Wedge10, Wedge20, Block01, ... Cylinder20. | `contact`, `overlap`, `penetration` |
| `measure-contact/spawn-depth-pairs` | Where Studio stops making contact between same-shape parts when one is spawned into another (TRIAGE-O, after FUZZ round 008): sixteen free 4-stud parts rest on an anchored floor from birth, each alone in its lane. At PH5 a second part of the same shape is created straight above each, its bottom (bounding box) 0.1, 0.5, 1 or 2 studs (centre on the lower part's top) below the lower part's top. Shapes: Wedge, Block, Ball, Cylinder (axis along X). Lower parts are named shape, depth in tenths and "Low" (Wedge01Low), spawned parts shape and depth (Wedge01). | `contact`, `overlap`, `penetration` |
| `measure-contact/hinge-pairs` | Which jointed pairs collide (CONTACT-O, from vehicles/rolling-drum-cart, where Studio's NextGen island had no contact rows between the bed and its hinged drums): five beds, each with one 4.5-stud cylinder drum below it, fall freely, each pair alone in its lane. Lanes: hinged with the drum 0.925 or 0.1 stud into the bed; no joint at 0.1 and 0.925; a BallSocketConstraint at 0.925. Bed length (5 to 7) tells the lanes apart. | `contact`, `joints`, `spawn` |
| `measure-contact/hinge-pairs2` | Which constraint classes hold their parts apart (CONTACT-O, after hinge-pairs): nine bed and drum pairs fall freely with the drum 0.1 stud into the bed, joined by a RopeConstraint, SpringConstraint or RodConstraint between the part centres (length the centres' distance), a PrismaticConstraint, CylindricalConstraint, UniversalConstraint or AlignPosition at the drum's centre, a disabled HingeConstraint, or hinges through a third 1-stud part beside the bed. | `contact`, `joints`, `spawn` |
| `measure-contact/lift-margin2` | Held contacts that separate (CONTACT-O): nine 2-stud blocks rest on an anchored floor from birth, each alone in its lane with its own depth (2.0 to 2.8). One lane at a time, 12 frames apart from PH20, a block is set with zero velocity straight up by 0.0002, 0.0005, 0.001, 0.002, 0.005 or 0.01, or turned about its -X bottom edge so only the +X bottom edge rises by 0.0005, 0.001 or 0.002. Studio drops a lifted block's rows for a 240 Hz tick and keeps a turned block's touching edge on its rows. | `contact`, `margin`, `probe` |
| `measure-contact/lift-margin3` | How far a held contact may open (CONTACT-O): nine 2-stud blocks rest on an anchored floor from birth, each alone in its lane, and are set straight up by 0, 5e-7, 2e-6, 8e-6, 2e-5, 4e-5, 7e-5, 1e-4 or 1.5e-4 with zero velocity, one lane at a time, 12 frames apart from PH20. | `contact`, `margin`, `probe` |
| `measure-contact/lift-margin4` | The gap a NextGen contact spans (CONTACT-O): eleven 2-stud blocks. Lift lanes rest on an anchored floor from birth and are set up by 2e-6 to 7e-6, one lane at a time, 12 frames apart from PH20, two of them 2e-6 at the floor's far ends; spawn lanes create a new block 5e-7 to 1e-5 above the floor at the same times. | `contact`, `margin`, `probe` |
| `measure-contact/lift-margin5` | When a held contact keeps its rows across a small lift (CONTACT-O): ten 2-stud blocks rest on an anchored floor from birth and are set straight up with zero velocity at their own frame: 2e-6 at PH20, 24, 28, 36 and 60 (the first three awake, the rest asleep), exactly 0 at PH44 and 76, 3.5e-6 at PH52, 3e-6 at PH68 and 2.5e-6 at PH84. | `contact`, `margin`, `probe` |
| `quasi-games/boulder-shatter` | A boulder of twelve anchored 1.5-stud blocks around an anchored core ball sits on the floor; each block's PivotOffset points to the boulder's centre. At PH10 the core is destroyed and every block is unanchored with velocity -PivotOffset.Position x 70-90 (a radial burst), then lands; the blocks are removed at PH125. | `quasi-games`, `client`, `unanchor` |
| `quasi-games/canister-arc-land` | Three 1x2x1 canisters fly anchored along scripted parabolic arcs (CFrame written every frame, spinning about X), each toward a point 24 studs away over 1.5 s. At 40 % of the flight (PH36) each is unanchored, made solid and given its flight's average velocity, then lands and tumbles on the floor. Arc heights 6, 10 and 14. | `quasi-games`, `client`, `scripted-motion` |
| `quasi-games/casing-bounce` | Every 8 frames from PH5 to PH53, a 0.125x0.5x0.125 metal cylinder is spawned beside a firing point 3 studs up and thrown backward (12-18 studs/s) and up (16-24 studs/s); it bounces on the floor and is removed 21 frames (0.35 s) after it spawned. Seven casings. | `quasi-games`, `client`, `spawn` |
| `quasi-games/debris-late-collide` | Two bursts (PH5 and PH35) at a hit point on the floor. Each makes five solid rocks (sides 0.33-3.4 studs) with linear velocity (+-25, 15-45, +-25) and angular velocity up to 12 rad/s per axis, and six 0.3-stud specks launched the same way but non-colliding, made solid 6 frames later. Every piece lives 60 frames, shrinks to nothing over 15 frames and is removed. | `quasi-games`, `client`, `spawn` |
| `quasi-games/handoff-thrust-rocks` | Three hand-offs between script and engine. Rise: eight 3-4 stud non-colliding rocks rise anchored under a script whose time scale decays to 0.1 over 30 frames, then at PH36 are unanchored with velocity outward 50-100 and up 60-120. Catch: at PH10 six 0.43-1.29 stud chunks are thrown (forward 25-35, up 55-65), and 12-33 frames later each is anchored and eased to a stop by script over 10 frames. Thrust: at PH5 eight 1-stud glass shards on the floor get a LinearVelocity (MaxForce 800000, up 30-150) removed at PH23, then fall back and land. Rocks and chunks are removed at PH115. | `quasi-games`, `client`, `scripted-motion` |
| `quasi-games/limb-burst-settle` | A six-part figure (torso, head, two arms, two legs) stands welded to an anchored, non-colliding root on the client. At PH10 every part but the root has its welds destroyed, is unanchored and made solid, gets a density of 0.38 / mass x 0.5 (friction 0.7, elasticity 0.1), its velocities zeroed and an impulse of (0.75-1.5, 4, 0.75-1.5); the parts fall and settle on the floor, shrink to nothing over PH80-PH100 and are removed at PH101. | `quasi-games`, `client`, `weld` |
| `quasi-games/spun-ball-ground` | A 2-stud ball held anchored just above the floor is released at PH10 (unanchored, solid) under a BodyAngularVelocity with MaxTorque (0, inf, 0), P 100000 and AngularVelocity (0, 1200, 0), spinning on the floor; a second ball gets the same at 0.5 stud above. The movers are destroyed at PH130 and the balls shrink to nothing over PH130-PH189, removed at PH190. | `quasi-games`, `client`, `unanchor` |
| `quasi-games/vortex-pull-drift` | Two non-colliding mover effects. Vortex: every 3 frames from PH3 to PH57 a 0.25-1.4 stud part is spawned within 12 studs of an orb 8 studs up; every 3 frames each live part gets a new BodyVelocity toward the orb (MaxForce 75000 per axis, P 1000, speed 55-95) and BodyAngularVelocity (up to 65 rad/s, MaxTorque 65000), each removed 20 frames later, and every part is removed 60 frames after it spawned. Drift: at PH20 twelve 0.1-0.2 stud bits get velocity sideways +-(5-10) and up 15-25 and a BodyForce of 150 x mass upward, and are removed at PH140. | `quasi-games`, `client`, `spawn` |
| `measure-contact/spawn-thin-offset` | Follow-up to spawn-depth-deep's thin-floor lanes, whose centres sit exactly at the 2-stud floor's vertical centre, a float tie: at PH5 the same eight 4-stud parts (wedge, block, ball, cylinder; at rest and thrown at 60 studs/s) are created 0.01 stud above the centre and again 0.01 stud below it, each in its own column. If every shape leaves on the side of its offset, the exact-centre lanes are ties rather than a shape rule. | `contact`, `overlap`, `penetration` |
| `measure-contact/thin-plate` | Blocks thinner than 0.05 collide 0.05 thick (CONTACT-O, from the zz-probe thin-plate probes; gravity 196.2). Per plate thickness 0.001, 0.01 and 0.05: 1-stud cubes fall from rest onto anchored 3x3 plates from 25 heights 0.025 apart, so the last free 60 Hz step before landing ends at every depth from 0 to one step inside the plate's top; one cube is placed on a plate, one 0.02 above one, and a 2x2 sheet of that thickness is placed on a thick floor. | `contact`, `thin-part`, `free-fall` |
| `quasi-games/cutscene-domain-exit` | Every body a cutscene simulates, together, moving from birth (the live cutscene's streaming holds some of them): the coincident 1-stud reference pair falling onto the tilted 0.001-thick ground plate, the 170-stud non-colliding cage in free fall until FallenPartsDestroyHeight, and the screen card from cutscene-scripted-release. | `quasi-games`, `client`, `cutscene` |
| `quasi-games/cutscene-scripted-release` | A cutscene's screen card (1 x 0.5 x 0.001, non-colliding, unanchored) is created at PH6 and moved by script: one CFrame write at PH7, then one every frame from PH14 to PH72, with gravity adding velocity in between. At PH73 it is put back at its original CFrame, still moving at about -220 studs/s, and falls until FallenPartsDestroyHeight (-500) removes it. | `quasi-games`, `client`, `cutscene` |
| `quasi-games/cutscene-single-thin-ground` | Cut-down of cutscene-twin-thin-ground: one 1-stud part falls 17.5 studs onto the same tilted 48 x 0.001 x 67 anchored plate. | `quasi-games`, `client`, `cutscene` |
| `quasi-games/cutscene-slash-fall` | A cutscene's slash effect: 22 non-colliding reference parts (0.0013 to 35.9 studs, some 0.001-thin rods) placed at rest at PH5 and left to fall, plus 8 visible copies created at PH5, written by script each frame for a few frames (gravity adds velocity in between) and removed at PH12 or PH18. | `quasi-games`, `client`, `cutscene` |
| `quasi-games/cutscene-tiny-fall` | Cut-down of cutscene-slash-fall: five non-colliding 0.0013-stud parts (mass about 1e-8), a 1-stud part and a 33-stud part created together at PH5 and left to fall. In r-engine's run of the cutscene the tiny parts took one and a half frames of gravity at PH14 and PH25. | `quasi-games`, `client`, `cutscene` |
| `quasi-games/cutscene-twin-thick-ground` | Cut-down of cutscene-twin-thin-ground: the same two coincident 1-stud parts fall onto the same tilted plate made 1 stud thick (centre unchanged), separating the thin plate from the coincident pair. The coincident start is a float tie: which way the pair separates can turn on rounding. | `quasi-games`, `client`, `cutscene` |
| `quasi-games/cutscene-twin-thin-ground` | A cutscene's two coincident 1-stud reference parts (same CFrame, collidable, at rest) fall 17.5 studs onto its tilted 48 x 0.001 x 67 anchored ground plate and bounce. In r-engine's run of the cutscene one comes to rest and the other falls through after two bounces. The coincident start is a float tie: which way the pair separates can turn on rounding. | `quasi-games`, `client`, `cutscene` |
| `nextgen-triage/cylinder-rest-offset` | Studio: a 2x2x2 cylinder born lying on the floor at (5, 1, -1.5) rolls at birth (f1 w_z -0.0597), sinks 0.0017, and stops rolling after two frames. | `triage`, `mechanisms`, `cylinder` |
| `nextgen-triage/cylinder-rest-origin` | Studio: the same cylinder born lying at the origin sinks 0.0035 at f1 and rolls about x, its w_x growing by -0.0038 a frame. | `triage`, `mechanisms`, `cylinder` |
| `nextgen-triage/limit-rest-floor-one-load` | Studio: a platform on its prismatic LowerLimit under one resting cylinder, above a floor, ends f1 with vy 0 and stays on the bound. | `triage`, `mechanisms`, `lift` |
| `nextgen-triage/limit-rest-one-load` | Studio: a platform resting on its prismatic LowerLimit under one resting cylinder ends f1 with vy 0 and stays on the bound. | `triage`, `mechanisms`, `prismatic` |
| `nextgen-triage/limit-rest-spin-motor` | Studio: a cylindrical platform on LowerLimit 0 with an angular motor at 3 rad/s and no load stays on the bound; the Servo at f15 gives vy 3.983 in that frame. | `triage`, `mechanisms`, `lift` |
| `nextgen-triage/limit-rest-two-loads-no-floor` | Studio: a platform on its prismatic LowerLimit under a resting cylinder and block, with no floor, ends f1 with vy 0 and stays on the bound. | `triage`, `mechanisms`, `lift` |
| `nextgen-triage/limit-rest-two-loads` | Studio: under a resting cylinder and ball the platform ends f1 moving up 9e-5 off its LowerLimit; the stop gives no force in f2 (free fall to y 0.94519), catches it with Restitution 0.3 at f3, and it rests 0.035 below the bound. | `triage`, `mechanisms`, `lift` |
| `nextgen-triage/query-exit-flush` | Studio: a non-colliding ball moving out of a host leaves both queries at the flush frame for every host shape and touch-interest setup; TouchEnded fires one frame later. | `triage`, `touch`, `query` |
| `nextgen-triage/query-flush-gap` | Studio: GetTouchingParts and GetPartsInPart count a pair only when it overlaps; at exact zero gap they report nothing for every shape pair, and an overlap of 0.001 counts. | `triage`, `touch`, `query` |
| `nextgen-triage/servo-hinge-start-gravity` | Studio: a hinge Servo switched on at f20 while the arm swings under gravity 50: f20 v (15.0895, 15.3492), w_z 8.2590. | `triage`, `mechanisms`, `hinge` |
| `nextgen-triage/servo-hinge-start-still` | Studio: a hinge Servo switched on at f5 with the arm at rest (gravity 0) turns it at w_z 5.0378 at once, and the arm centre follows the turn: f5 v (-0.5499, 13.0984). | `triage`, `mechanisms`, `hinge` |
| `nextgen-triage/servo-limit-start-slack` | Studio: a prismatic Servo switched on at f5 with the platform at LowerLimit 0 (gravity 0) reaches vy 25.0016 in that frame; the stop does not hold it back. | `triage`, `mechanisms`, `prismatic` |
| `nextgen-triage/servo-limit-start-weight` | Studio: the platform's weight rests on LowerLimit 0 (y stays 1.00000 through f4); a Servo switched on at f5 still reaches vy 25.0016 in that frame. | `triage`, `mechanisms`, `prismatic` |
| `nextgen-triage/servo-prismatic-start-still` | Studio: a prismatic Servo switched on at f5 (gravity 0, no limits) moves the platform at its full Speed 25 in that frame. | `triage`, `mechanisms`, `prismatic` |
| `nextgen-triage/spring-cap-stretched-soft` | Studio: a spring (k 5000) stretched to twice its FreeLength pulls only at its MaxForce 1000 from the first frame: f1 Bob vx -68.209, vy -4.775. | `triage`, `mechanisms`, `spring` |
| `nextgen-triage/spring-cap-stretched-stiff` | Studio: a spring (k 50000) stretched to twice its FreeLength pulls only at its MaxForce 100 from the first frame: f1 Bob vz +6.821, vy -4.892. | `triage`, `mechanisms`, `spring` |
| `nextgen-triage/body-thrust-offset-spin` | Studio: a BodyThrust of (0, 0, 1) applied 0.9 stud off-centre on a 0.2x1x0.2 part spins it at w_y -100.408 in the first frame. | `triage`, `bodythrust` |
| `nextgen-triage/torque-thin-cylinder` | Studio: a Torque of (2, 0, -10) on a 1x0.2x0.2 cylinder spins it to w (222.391, -144.359, -162.591) in the first frame. | `triage`, `torque` |
| `nextgen-triage/animation-constraint-pull` | Studio: an AnimationConstraint drawing an attachment at (-0.5, 0.5, 0) on a free cube toward a second free cube at the same place moves it in the first frame by an amount that depends on the birth residue: x 0.2279, 0.2362, 0.2309, 0.2167 at residues 0 to 3. | `triage`, `animationconstraint` |
| `nextgen-triage/query-exit-under-sensor` | Studio: a ball leaves its host exactly flush at the end of f13; at birth residue 0 TouchEnded fires f15 for a free cylinder but f14 for an anchored one, and the sensor lanes keep the flush cylinder in the queries one frame longer. | `triage`, `touch`, `query` |
| `nextgen-triage/stack-touching-four` | Studio: the bottom cube sinks 0.0035 at f1; at residues 0 and 1 the stack holds (the top cube rises to 3.505 at r1 f1), at residues 2 and 3 the zero-gap contacts give no support on their first tick and the top cube drops up to 0.37 by f3. | `contact`, `stack` |
| `nextgen-triage/stack-touching-three` | Studio: the bottom cube sinks 0.0035 at f1; at residues 0 and 1 the stack holds, at residues 2 and 3 the zero-gap contacts give no support on their first tick and the top cube drops up to 0.19 by f2. | `contact`, `stack` |
| `nextgen-triage/stack-touching-two` | Studio: the bottom cube sinks 0.0035 into the floor at f1; at birth residues 0 and 1 the top cube stays on it, at residues 2 and 3 the zero-gap contact gives no support on its first tick and the top cube drops up to 0.07 into the bottom one. | `contact`, `stack` |
| `nextgen-triage/touch-watch-newborn-host` | Studio: at birth residue 0, a CanCollide=false ball with a TouchEnded connection moves 3 of 4 substeps in the frame a free part is made around it (0.375 instead of 0.5 studs); without the connection, or with only GetTouchingParts or GetPartsInPart calls, it moves all 4. | `triage`, `birth`, `touch` |
| `nextgen-triage/lift-rest-stacked-loads` | Studio: a platform resting on its prismatic LowerLimit 0 holds y 1.00000 with no load and under one lying cylinder; with a second cylinder stacked on the first at zero gap it dips at most 0.00023 below the limit, and the first cylinder stays on it (the second rolls off and is not traced). | `triage`, `mechanisms`, `lift` |
| `nextgen-triage/bounce-slide-hold` | Studio: a 1.5-stud block that bounces off a unit-elastic pad while sliding at 14 studs/s, with or without friction, integrates the next 14 frames at 120 Hz at every birth residue; dropped straight down, or as a ball, it is back at 60 Hz at once. A block lifted off the pad by a velocity write holds 60 ticks at that write's stride (none at residue 0). | `triage`, `bounce`, `restitution` |
| `nextgen-triage/servo-tray-start` | Studio: an empty 15-stud tray hinged at one end and tipped by a servo from f12 keeps its centre on the circle about the pivot from the first servo frame (at 1.5 rad/s, f12: x -7.00219, vx -0.131), at 1.5 and at 3 rad/s. | `triage`, `hinge`, `servo` |
| `nextgen-triage/stop-beam-spin-landing` | Studio: a light block spinning at -4.67 rad/s lands twice on a beam resting at its -18 degree hinge stop and leaves the second contact at v (15.372, 4.393), w -21.47 (birth residue 0); on an anchored plank in the same pose it does the same, so the hinge plays no part. | `triage`, `hinge`, `limit` |

## Minimized fuzz regressions

| Scenario | What it checks |
| --- | --- |
| [fuzz/block-contact-40](fuzz/block-contact-40.luau) | A unit cube begins 0.05 studs inside a 2 × 1 × 1 floor under gravity 6. Trace the angular velocity after the first contact. |
| [fuzz/touch-45](fuzz/touch-45.luau) | Two freely moving unit cubes start at the same center. Record the first touch callback and the separation. |
| [fuzz/hinge-constraint-51](fuzz/hinge-constraint-51.luau) | Two free cubes start one stud apart with a hinge joining their centers. Measure the first position correction. |
| [fuzz/ball-socket-constraint-52](fuzz/ball-socket-constraint-52.luau) | Two free cubes start one stud apart with a ball socket joining their centers. Measure the first position correction and rotation. |
| [fuzz/universal-constraint-55](fuzz/universal-constraint-55.luau) | Two free cubes start one stud apart with a universal joint between their centers. Trace their first correction. |
| [fuzz/rod-constraint-58](fuzz/rod-constraint-58.luau) | Two free cubes and both rod attachments start at the same center. Trace the cube as the rod separates the pair. |
| [fuzz/plane-constraint-60](fuzz/plane-constraint-60.luau) | Join a free cube to an anchored cube one stud away with a PlaneConstraint and trace the free cube’s translation and rotation. |
| [fuzz/plane-61](fuzz/plane-61.luau) | Join two free cubes one stud apart using the Plane class and trace its first position correction. |
| [fuzz/vector-force-64](fuzz/vector-force-64.luau) | Apply a force of 10 along positive Z to a unit cube and trace its first velocity. |
| [fuzz/torque-65](fuzz/torque-65.luau) | Apply a torque of 6 about a unit cube’s Y axis and trace its rotation and spin. |
| [fuzz/line-force-66](fuzz/line-force-66.luau) | Apply a line force of −1 between cubes one stud apart and trace their first X velocity. |
| [fuzz/linear-velocity-67](fuzz/linear-velocity-67.luau) | Set a unit cube’s LinearVelocity target to +1 stud/s along X and trace its first speed and displacement. |
| [fuzz/angular-velocity-68](fuzz/angular-velocity-68.luau) | Drive a unit cube toward +1 rad/s about Z with AngularVelocity and a torque limit of 4. |
| [fuzz/body-thrust-72](fuzz/body-thrust-72.luau) | Apply a force of 1 along Z with BodyThrust at a Y offset of 0.9 studs and trace the cube’s spin. |
| [fuzz/body-velocity-73](fuzz/body-velocity-73.luau) | Set a unit cube’s BodyVelocity target to −1 stud/s along Z and trace its first speed and displacement. |
| [fuzz/body-angular-velocity-74](fuzz/body-angular-velocity-74.luau) | Set BodyAngularVelocity to −1 rad/s about a unit cube’s X axis and trace its first spin and rotation. |
| [fuzz/body-position-75](fuzz/body-position-75.luau) | Attach a BodyPosition with its default target to a free unit cube at the origin and trace the vertical response. |
| [fuzz/body-gyro-76](fuzz/body-gyro-76.luau) | Give BodyGyro a one-degree X rotation target on a free unit cube and trace its first angular velocity. |
| [fuzz/rocket-propulsion-77](fuzz/rocket-propulsion-77.luau) | Activate RocketPropulsion on one free cube with a second cube one stud away as the target. |
| [fuzz/block-contact-197](fuzz/block-contact-197.luau) | A unit cube starts at Y = 0.45 in a 1 × 1 × 2 floor under gravity 12. Trace rotation and velocity at first contact. |
| [fuzz/body-velocity-212](fuzz/body-velocity-212.luau) | Set BodyVelocity to +1 stud/s along X on a free unit cube. Measure its first X position. |
| [fuzz/body-position-214](fuzz/body-position-214.luau) | Set the BodyPosition target to (−3, 0, 8) on a free unit cube and trace the first X velocity. |
| [fuzz/universal-constraint-279](fuzz/universal-constraint-279.luau) | Place two free unit cubes two studs apart. Join their centers with a universal constraint and trace the first X correction. |
| [fuzz/plane-constraint-294](fuzz/plane-constraint-294.luau) | Start two free unit cubes at the same center, with collision enabled and a default PlaneConstraint. Trace their first separation at creation residue two. |
| [fuzz/plane-297](fuzz/plane-297.luau) | Measure the first separation of two coincident free cubes joined by the Plane class, at the same server creation phase as plane-constraint-294. |
| [fuzz/linear-velocity-317](fuzz/linear-velocity-317.luau) | Give a free unit cube an upward LinearVelocity target of 3 studs/s and measure its first vertical displacement. |
| [fuzz/body-gyro-350](fuzz/body-gyro-350.luau) | Set BodyGyro’s rotation target to 5 degrees about X and 45 degrees about Y with P = 12. Trace the free cube’s first X spin. |
| [fuzz/block-contact-221](fuzz/block-contact-221.luau) | Rest a unit cube 0.05 stud into an anchored block at gravity 10 and measure the first X spin. |
| [fuzz/block-contact-227](fuzz/block-contact-227.luau) | Rest a unit cube 0.05 stud into an anchored block at gravity 18 and measure the first X spin. |
| [fuzz/block-contact-240](fuzz/block-contact-240.luau) | Start two overlapping free cubes in zero gravity, give the upper cube a downward speed of 12 studs/s and measure its first X spin. |
| [fuzz/hinge-constraint-262](fuzz/hinge-constraint-262.luau) | Join the centers of two free unit cubes two studs apart with a hinge and measure the first X correction. |
| [fuzz/ball-socket-constraint-265](fuzz/ball-socket-constraint-265.luau) | Join the centers of two free unit cubes two studs apart with a ball socket and measure the first X correction. |
| [fuzz/cylindrical-constraint-272](fuzz/cylindrical-constraint-272.luau) | Use a cylindrical servo inclined 34 degrees between free cubes one stud apart and measure the first X spin. |
| [fuzz/universal-constraint-279-r1-3782a252](fuzz/universal-constraint-279-r1-3782a252.luau) | Join two free unit cubes two studs apart with a universal constraint and measure the first X correction at creation residue one. |
| [fuzz/rod-constraint-286](fuzz/rod-constraint-286.luau) | Connect the centers of two coincident free cubes with a default rod and measure their first separation along X. |
| [fuzz/body-velocity-212-r1-062935aa](fuzz/body-velocity-212-r1-062935aa.luau) | Set a unit cube's BodyVelocity target to +1 stud/s along X and measure its first displacement at creation residue one. |
| [fuzz/body-position-214-r1-6697e050](fuzz/body-position-214-r1-6697e050.luau) | Give a unit cube a BodyPosition target two studs along negative X and record its first X velocity. |
| [fuzz/angular-velocity-320](fuzz/angular-velocity-320.luau) | Drive an attachment on a unit cube toward local angular velocity (0, 1, −3) with maximum torque 50. |
| [fuzz/align-orientation-328](fuzz/align-orientation-328.luau) | Give a one-attachment AlignOrientation a one-degree target about Y and measure the cube's first rotation. |
| [fuzz/body-gyro-350-r0-6f53376a](fuzz/body-gyro-350-r0-6f53376a.luau) | Give a unit cube a one-degree BodyGyro target about X with damping zero and measure its first X spin. |
| [fuzz/linear-velocity-384](fuzz/linear-velocity-384.luau) | Apply a plane LinearVelocity at an offset on a unit cube rolled seven degrees and measure the first Y spin. |
| [fuzz/torque-560](fuzz/torque-560.luau) | Apply unit X torque to a 0.2-stud cube in zero gravity and measure its first angular velocity at creation residue two. |
| [fuzz/first-spin-650](fuzz/first-spin-650.luau) | Measure the first Z spin of a 0.2 × 0.5 × 1 stud block under off-centre BodyThrust at NextGen client creation residue two. |
| [fuzz/first-spin-742](fuzz/first-spin-742.luau) | Measure the first Y spin of a unit cube with an AngularVelocity target of +1 rad/s and MaxTorque 29 at NextGen client creation residue two. |
| [fuzz/body-thrust-375](fuzz/body-thrust-375.luau) | Apply unit thrust at an offset on a free 0.2-stud cube and measure its first translation and Z spin at server creation residue zero. |

## Contact measurements

These probes use isolated geometry and sample each body's pose and velocities after simulation. Run the server cases without characters or assign their assemblies to the server. For the client comparison, run the same source against locally created parts. Select Adaptive or Fixed in the place before starting the stepping tests.

Each of the original 24 probes also runs on the playing client from `measure-contact/client/`, including the tower and containment pose matrix. Run `node tools/physics/run.mjs measure-contact/client` to compare the client trajectories with Studio. The `supported-restitution` probe runs independent local bodies on both roles in one loopback session.

| Scenario in `measure-contact/` | Measurement |
| --- | --- |
| `step-flight`, `step-birth`, `step-reversal`, `step-stall` | Substep size, first frame, rising and falling speed bands, rest and sliding. Frame stalls are 20 and 24 ms by default. Set the Workspace attribute `MeasureLongFrames` to true for 45 and 105 ms. |
| `drop-shapes` | Drop, rebound and final clearance of four shapes at four sizes |
| `rebound-grid`, `rebound-height`, `rebound-threshold`, `rebound-cutoff` | Normal speed ratio, apex and low-speed response |
| `supported-restitution` | Supported spheres and upright tiles at two elasticities, with momentum split between velocity writes and impulses, reversed call order, airborne and new-contact controls |
| `client/free-spin-40` | Forty frames of free cube spin from a velocity write and an equivalent angular impulse, including full-precision Heartbeat readings |
| `client/crossed-axis-flight` | Both adaptive rate changes on one- and two-stud cubes at five transverse speeds, with rotated, diagonal and distant controls |
| `client/thrown-first-steps` | Ten frames of a two-stud throw, legacy velocity, impulse, welded partners, drop and rotated controls, with the tenth Heartbeat read separately |
| `slide-grid`, `incline`, `rolling-spin` | Sliding and breakaway friction, directional response, rolling and spin |
| `overlap`, `recovery-clock` | Separation from shallow penetration and containment inside a wall, with a moving time reference |
| `overlap-exit` | Exit face for centered shapes and deep box overlaps at exact and near-axis rotations in both creation orders |
| `tower-mass` | Stack motion, drift and settling across mass ratios |
| `sleep-speeds`, `sleep-writes`, `awake-count` | Residual motion, responses to writes and contact, awake counts for assemblies |
| `sleep-free`, `sleep-gravity`, `sleep-joints` | Unsupported drift and spin, gravity changes on free and supported bodies, and sleep on a hinge or rope |
| `thin-wall` | Crossing a wall across speeds, thicknesses, shapes and approach phases |
| `moving-base` | Velocity-driven conveyors and supports moved by CFrame |

## Humanoid controller measurements

| Scenario | What it measures |
| --- | --- |
| [Standing height](measure-humanoid/standing-height.luau) | R6 and R15 clearance over a flat floor as HipHeight, root height, leg length and AutomaticScalingEnabled change. |
| [Walking cost](measure-humanoid/walking-cost.luau) | Step time and workload witnesses for 0, 1, 10, 50 and 200 independent R6 walkers. |
| [Idle crowd cost](measure-humanoid/idle-cost.luau) | Server step time, awake count, support and speed for an empty floor, one walker, 200 stationary R6s and one walker among 199 stationary R6s. |
| [Standing dimensions](measure-humanoid/standing-dimensions.luau) | Independent left and right leg sizes, R15 root sizes and positive and zero HipHeight on wide floors. |
| [Body height scaling](measure-humanoid/body-height-scale.luau) | Root, leg and HipHeight readbacks after a BodyHeightScale change with scaling enabled or disabled. |
| [R15 attachment scaling](measure-humanoid/r15-scaling-layout.luau) | Derived HipHeight with varied shin geometry, root, hip and ankle attachments, and paired anatomical pivots. |
| [R15 joint ownership](measure-humanoid/scaling-joint-owner.luau) | Same-callback scale getters and leg-chain clearance with Motor6Ds or AnimationConstraints parented to either joint endpoint. |
| [R15 leg correction](measure-humanoid/leg-correction.luau) | Joint attachments, stored originals and segment sizes during live scaling of asymmetric R15 legs. |
| [Client R15 leg correction](measure-humanoid/client/leg-correction.luau) | Client measurements of the same leg attachments and their stored positions. |
| [R15 hip levels and foot attachments](measure-humanoid/client/hip-levels.luau) | Left-only joint chains, unequal hip pivots and auxiliary attachment scaling on both feet. |
| [R15 root attachment and motor offsets](measure-humanoid/hip-root-anchor.luau) | Both root-joint attachments, motor frames and stored originals on unequal hips and single eligible chains. |
| [Client R15 root attachment and motor offsets](measure-humanoid/client/hip-root-anchor.luau) | Same-callback root joint changes under height scaling on twelve client R15s. |
| [Upright response](measure-humanoid/upright-response.luau) | R6 and R15 pitch and roll after an imposed tilt, spin or calibrated angular impulse, with floor and wall contacts. |
| [Client upright response](measure-humanoid/client/upright-response.luau) | Client pitch, roll and planar velocity in the free and supported posture controls. |
| [Death collision properties](measure-humanoid/death-collision.luau) | Per-part collision flags and filtered physical contacts at death, in Ragdoll, and after Humanoid removal or an explicit write. |
| [Passive feet after death](measure-humanoid/dead-passive-feet.luau) | Compare a connected dying R6 with unanchored passive clones that receive the same limb collision flags in the same standing pose. |
| [Dead head](measure-humanoid/dead-head-collision.luau) | When a dead Humanoid's head, or one put in its place, gets CanCollide back, with and without a write. |
| [Client dead head](measure-humanoid/client/dead-head-collision.luau) | The same on a client. |
| [Dead head triggers](measure-humanoid/dead-head-triggers.luau) | Each property of a detached head, the Humanoid's own writes and the tree around it as the cause, and heads that are joined. |
| [Client dead head triggers](measure-humanoid/client/dead-head-triggers.luau) | The same on a client. |
| [Dead head conditions](measure-humanoid/dead-head-conditions.luau) | BreakJointsOnDeath, evaluation, joints broken or remade, models and Humanoids that leave, and several heads. |
| [Client dead head conditions](measure-humanoid/client/dead-head-conditions.luau) | The same on a client. |
| [Dead head edges](measure-humanoid/dead-head-edges.luau) | A head that stopped colliding before the death, a Humanoid that comes into the world dead, and joints made in a corpse. |
| [Client dead head edges](measure-humanoid/client/dead-head-edges.luau) | The same on a client. |
| [Limb choice](measure-humanoid/limb-choice.luau) | Which of two parts of a limb's name is the limb, whether a living Humanoid dies of it, and the collision flag the limb gets. |
| [Client limb choice](measure-humanoid/client/limb-choice.luau) | The same on a client. |
| [Limb entry](measure-humanoid/limb-entry.luau) | The flags a rig's limbs get as it comes into the world, two heads as it does, and RequiresNeck at the death. |
| [Client limb entry](measure-humanoid/client/limb-entry.luau) | The same on a client. |
| [Client death collision properties](measure-humanoid/client/death-collision.luau) | Client-local per-part contact and property changes on R6 and R15. |
| [Collision mask phases](measure-humanoid/collision-mask-phases.luau) | Natural recovery with authored and script-written limb and torso flags, detached head correction, extra parts and accessory handles. |
| [Client collision mask phases](measure-humanoid/client/collision-mask-phases.luau) | The same mask writes and state callbacks on locally simulated R6 and R15 bodies. |
| [Diagonal upright response](measure-humanoid/client/upright-diagonal.luau) | Rotation about mixed axes on ordinary and cubic assemblies, with attached and released truss controls. |
| [Authored R15 scaling metadata](measure-humanoid/scaling-metadata.luau) | OriginalSize and OriginalPosition creation, persistence and live BodyHeightScale changes. |
| [Floor footprint](measure-humanoid/floor-footprint.luau) | Edges, corners, rails, a thin sheet, a ball, a slope and another Humanoid. |
| [Floor pad scan](measure-humanoid/floor-pad-scan.luau) | FloorMaterial and support over a small pad at 77 offsets for each rig type. |
| [Walking](measure-humanoid/walking.luau) | Move, MoveTo, turning, braking, friction, walls and pushing dynamic bodies. |
| [Oblique wall contact](measure-humanoid/wall-oblique.luau) | Signed velocity, heading and first body contact on dry and smooth walls with AutoRotate on and off, plus open-floor controls. |
| [Client oblique wall contact](measure-humanoid/client/wall-oblique.luau) | Identical wall, friction and rotation controls measured on the client. |
| [Awake parts of a standing R6](measure-humanoid/awake-state-machine.luau) | Frame and immediate awake counts as the state machine, Humanoid parent and anchored root change. |
| [Client awake parts of a standing R6](measure-humanoid/client/awake-state-machine.luau) | The same lifecycle transitions on a client-built rig. |
| [Welded members of a standing R6](measure-humanoid/awake-welded-members.luau) | Count live parts before, during and after anchoring one stationary rig with up to two visual followers and two Humanoids. |
| [Client welded members of a standing R6](measure-humanoid/client/awake-welded-members.luau) | Read the same counts on a client-built rig. |
| [Slope seam samples](measure-humanoid/slope-seam-samples.luau) | Cross a flat-to-ramp seam with fixed body yaw, different torso and root dimensions, diagonal input and transverse conveyors. |
| [Fore–aft ramp samples by rig dimensions](measure-humanoid/slope-seam-dimensions.luau) | Both rig types cross a 30-degree seam facing uphill with independent root width, depth, height and HipHeight changes. |
| [Slopes and steps](measure-humanoid/slopes-steps.luau) | Uphill angle limits, individual steps, staircases and departure from a ledge. |
| [Rig comparison](measure-humanoid/rig-comparison.luau) | Locally simulated R6 and R15 locomotion with matched clearance, mass and inputs. |
| [Jump arc](measure-humanoid/jump-arc.luau) | Power and height sweeps, moving and repeated jumps, air input and a sloped takeoff. |
| [Jump gravity](measure-humanoid/jump-gravity.luau) | Fixed power and fixed height across three gravities. |
| [State transitions](measure-humanoid/state-transitions.luau) | State requests and recovery, enable masks, evaluation, terrain water and posture. |
| [State requests](measure-humanoid/state-requests.luau) | Every ordered pair of enum requests with the actual source and the next two observed states. |
| [Climbing](measure-humanoid/climbing.luau) | Truss and rung capture, speed, ascent and release. |
| [Climbing attachment range](measure-humanoid/climb-attach-range.luau) | Fixed upright R6 and R15 at measured distances from a truss or two-stud rungs, after approaching from either side of the attachment range. |
| [Walking impulses and support reaction](measure-humanoid/impulse-transfer.luau) | Impulses during acceleration and reversal, and on riders above equal-mass or heavier mobile floors. |
| [Truss jump release](measure-humanoid/truss-release.luau) | Jump vectors on two truss faces across gravity, jump settings and signed climb speeds. |
| [Running speed at death](measure-humanoid/dead-speed-reentry.luau) | Outgoing speed and body collision flags across death and direct Running requests at zero health. |
| [Freefall contact at corners](measure-humanoid/freefall-corners.luau) | Single exposed corners and four pegs with matched zero and high friction, with and without state evaluation. |
| [Climbing gap elevation](measure-humanoid/climbing-gap-height.luau) | Move a narrow opening up the face of the same obstacle and vary the standing root height. |
| [Climbing at isolated edges](measure-humanoid/climbing-independent-edges.luau) | Move an inner opening and the outer top independently in front of an upright R6 at three face distances. |
| [Freefall contact across gravities and torso sizes](measure-humanoid/freefall-contact-scale.luau) | Compare horizontal motion on a smooth catch across three gravities, assembly masses and torso dimensions. |
| [Freefall impact speed and overlap](measure-humanoid/freefall-impact.luau) | Approach a smooth slab with independent speed and penetration at normal and zero gravity, including staggered physical contact and natural free falls. |
| [Turning with a vertical disturbance](measure-humanoid/yaw-height-cadence.luau) | Compare the 121.75° and 122° turns on a moving R6 with matched HipHeight or vertical velocity changes. |
| [Shallow turn from rest](measure-humanoid/shallow-turn-onset.luau) | At the same initial height, cross WalkSpeed with floor friction and friction weight for a 26.565° turn. Trace yaw, suspension and acceleration from the PH2 command through cruise. |
| [Speed changes and return after a height increase](measure-humanoid/speed-change-and-height-return.luau) | Compare full and fractional Move inputs, stopping and reducing WalkSpeed at three times, and fixed-heading HipHeight increases at gravity 24. |
| [Walking rate between adjacent speeds](measure-humanoid/walking-rate-bracket.luau) | Compare shallow-turn yaw to 16 and 24 studs/s controls and narrow the switch between 21 and 22 to adjacent WalkSpeed values. |
| [Downward support after a vertical input](measure-humanoid/support-return-inputs.luau) | Give standing R6 rigs a matched height and vertical velocity by moving the rig, changing HipHeight or lowering the floor. Repeat at four gravities and change the velocity during ascent. |
| [Walking-rate endpoints](measure-humanoid/walking-rate-endpoints.luau) | Test the neighboring WalkSpeed values at 21 on fixed R6 and R15 lanes with straight, angled and fractional inputs. |
| [Downward support near the predicted sign change](measure-humanoid/support-return-boundary.luau) | Give R6 and R15 rigs adjacent upward speeds at fixed clearances and offsets, then compare the first suspension update at three gravities. |
| [Walking and suspension rounding](measure-humanoid/velocity-rounding.luau) | Vary the assembly mass at the downward-support boundary and compare fractional walking inputs around 21 studs/s. |
| [R6 pose cadence at mass 18](measure-humanoid/pose-rate-light.luau) | Apply four vertical speed writes to one R6 with uniform density at gravities 0 and 24. |
| [Uniform mass 45](measure-humanoid/pose-rate-45-uniform.luau) | Repeat the same writes at mass 45 with equal density in all seven parts. |
| [Concentrated mass 45](measure-humanoid/pose-rate-45-ballast.luau) | Concentrate mass in the root and match the uniform rig's total mass and center of mass. |
| [Uniform mass 72](measure-humanoid/pose-rate-72-uniform.luau) | Repeat the same writes at mass 72 with equal density in all seven parts. |
| [Concentrated mass 72](measure-humanoid/pose-rate-72-ballast.luau) | Compare a heavier root at the same mass and center of mass as the uniform 72 rig. |
| [Climbing through a thin slit](measure-humanoid/climbing-slit-sweep.luau) | Move an open, flush or overlapping partition in hundredth-stud increments at fixed exterior bounds with four rig geometries. |
| [Climbing into a thin slit while pushing](measure-humanoid/climbing-slit-contact.luau) | Walk free rigs into a wall whose 0.05-stud opening steps from 2.50 to 5.00 studs above the floor, to find which openings start a climb in contact. |
| [Climb sampler window](measure-humanoid/climbing-slit-window.luau) | Station-centred openings on walls starting 0.5 to 2.5 studs above the floor, to find how many stations the climb sampler reads above the first covered one. |
| [Climb sampler near the root top](measure-humanoid/climbing-slit-band.luau) | 0.01-stud openings stepped by 0.01 around the root top, on walls starting 2.0 and 0.5 above the floor. |
| [Climbing ledges by rig shape](measure-humanoid/climbing-slit-ledge.luau) | A lower block whose top steps by 0.01 past the root top, on standard, tall-torso and raised-hip rigs, and with nothing above it. |
| [Climbing single blocks](measure-humanoid/climbing-slit-lip.luau) | A single block by bottom and top, to find which open stations below and above it start a climb. |
| [Climbing a slit, held clear](measure-humanoid/climbing-slit-probe-held55.luau) | Rigs held rigid 0.55 stud from the slit wall, facing it. |
| [Climbing a slit, held pressed](measure-humanoid/climbing-slit-probe-held49.luau) | Rigs held rigid 0.01 stud into the slit wall. |
| [Climbing a slit without collisions](measure-humanoid/climbing-slit-probe-ghost.luau) | Non-colliding rigs walk through the slit wall, to time the climb without contact. |
| [Climbing a slit, walking straight](measure-humanoid/climbing-slit-probe-facing.luau) | Colliding rigs walk straight into the slit wall from rest. |
| [Climbing at torso and head seams](measure-humanoid/climbing-seams.luau) | Flush and separated blocks, a single slab, fixed and live R6 rigs, and a truss on the same approach. |
| [Freefall on a wide floor](measure-humanoid/freefall-contact.luau) | Uncommanded floor-contact motion across rig shape, yaw, state evaluation, support offset and detached-body controls. |
| [Locomotion speed events](measure-humanoid/speed-events.luau) | Running and Climbing signal thresholds and phase across speed changes, braking, climb release and conveyor motion. |
| [Client speed callbacks](measure-humanoid/client/speed-events.luau) | Running and Climbing speed payloads, change thresholds and delivery phase on a client-owned rig. |
| [Server turn duration](measure-humanoid/yaw-dwell.luau) | Ten lighter server lanes distinguish elapsed native ticks from scheduler frames during large turns. |
| [Fine turn thresholds](measure-humanoid/yaw-switch.luau) | Signed quarter-degree yaw sweep, staggered changes of heading and overlapping large turns on the server. |
| [Client fine turn thresholds](measure-humanoid/client/yaw-switch.luau) | Signed turn threshold and duration at the fixed client cadence. |
| [Running state-boundary speeds](measure-humanoid/speed-boundaries.luau) | Ordered speed and state signals when entering and leaving jumping, climbing, seated and physics states. |
| [Client state-boundary speeds](measure-humanoid/client/speed-boundaries.luau) | Running and Climbing speed signals at the same state transitions on the client. |
| [Turning cadence](measure-humanoid/yaw-cadence.luau) | Equal-speed ground turns from 90 to 180 degrees and known yaw velocity at a fixed heading. |
| [Client turning cadence](measure-humanoid/client/yaw-cadence.luau) | Fixed-client angle and spin sweep with the same inputs as the server. |
| [Seats](measure-humanoid/seats.luau) | Seat and VehicleSeat touch, Sit, welds, jumping, disabling and tipping. |
| [Platforms](measure-humanoid/platforms.luau) | Motion transfer and release on a moved, conveying or constraint-driven floor. |
| [External forces](measure-humanoid/external-forces.luau) | Impulses, velocity writes and Explosion pressure while standing, walking or in PlatformStand. |
| [Death and ragdoll](measure-humanoid/death-ragdoll.luau) | Joint survival and part trajectories after health loss, neck loss or a ragdoll request. |
| [Support limits](measure-humanoid/support-limits.luau) | Signed floor-sample positions and single-step heights between 2.00 and 2.25 studs. |
| [Step height by rig dimensions](measure-humanoid/step-dimensions.luau) | Three rounds of measured step crossings with independent root, leg and HipHeight changes. |
| [Client step dimensions](measure-humanoid/client/step-dimensions.luau) | Adaptive client step-height brackets across 14 rig geometries. |
| [Vertical floor reach](measure-humanoid/vertical-reach.luau) | FloorMaterial and root speed during natural jumps, velocity launches, drops and a vertical floor scan. |
| [Floor reach by rig dimensions](measure-humanoid/reach-dimensions.luau) | Floor acquisition and retention while varying target clearance, root dimensions and leg length. |
| [HipHeight decreases](measure-humanoid/height-down.luau) | Downward clearance corrections at ordinary and zero gravity, with matched stationary and upward controls. |
| [Ground traction](measure-humanoid/traction-law.luau) | Walk acceleration across floor friction coefficients and weights, body properties, mass and gravity. |
| [Air braking](measure-humanoid/air-braking.luau) | Airborne stopping, acceleration, reversal and steering over initial speeds, with a grounded jump control. |
| [Ragdoll recovery](measure-humanoid/ragdoll-recovery.luau) | Recovery under walking, prescribed translation or spin, tilt and airborne motion. |
| [Ragdoll release speed](measure-humanoid/ragdoll-threshold.luau) | Linear and angular recovery thresholds under sustained axis and diagonal motion, on and off the floor. |
| [Mass and gravity in traction](measure-humanoid/traction-inertia.luau) | Ground acceleration at three gravities on three floors with light, heavy and Massless-limb rigs. |
| [Client traction scaling](measure-humanoid/client/traction-inertia.luau) | Client-local repeat of the independent mass, gravity and floor-friction sweep. |
| [Standing correction onset](measure-humanoid/standing-onset.luau) | Before-physics and after-physics samples around increases in HipHeight, with both simulation clocks. |
| [Client support onset](measure-humanoid/client/standing-onset.luau) | Client-local repeat of the first spring update on supported R6 and R15 rigs. |
| `wake-triggers/sleep-lift-margin` | Moved-load rule at small lifts (CORE-O): sleeping 2-stud boxes on their own 4x2x4 pads are set straight up by 2e-6 to 0.05 at PH75, and one awake box by 1e-5 at PH10. Studio: every sleeping lift sinks only the resting 5.45e-5 on its old contact on the write frame; on the next, lifts up to 3e-5 stay held and lifts from 1e-4 fall a whole 60 Hz step. | `sleep`, `wake`, `cframe`, `edit`, `moved-load`, `margin`, `probe` |
| `assembly-apis/resize-overlap` | Which overlap makes BasePart:Resize refuse (CORE-O): anchored 2-stud boxes sunk 0 to 0.5 into a floor are grown away from it, sideways, shrunk and grown into it, and boxes grown 0 to 0.1 into a lid. Studio refuses once the resized box overlaps a part that can collide by more than 0.01 (0.00999999 passes, 0.0100002 refuses); touching and CanCollide false never refuse. | `resize`, `size`, `edit`, `probe` |
| `wake-triggers/struck-sleeper-sink` | Struck-sleeper sink probe (CORE-O, L6): loads lifted by CFrame onto sleeping supports, supports on a sleeping plate, balls rolled into a sleeping ball, and boxes released above sleeping supports, 48 lanes. Separates which strikes make a sleeper sink into its anchored support. | `sleep`, `wake`, `impact` |
