# Physics scenarios

| Scenario | What it checks | Tags |
| --- | --- | --- |
| `assemblies/anchor-moving-tip` | Anchor the tip of a falling assembly and trace the motion of its former root. | `assemblies`, `weld`, `mutation` |
| `assemblies/break-weld-in-flight` | Break a spinning weld during free fall and trace the two independent bodies. | `assemblies`, `weld`, `mutation` |
| `assemblies/compound-weld` | Drop a stepped Weld compound onto a floor and track both ends through impact. | `assemblies`, `impact`, `weld` |
| `assemblies/pivot-falling-model` | Move and turn a falling model with PivotTo and check the welded tip's local offset. | `assemblies`, `pivot`, `weld` |
| `assemblies/release-anchored-tip` | Release an anchored tip and trace both pieces through the first free frames. | `assemblies`, `weld`, `mutation` |
| `assemblies/reroot-priority` | Raise the tip's root priority during flight and check which part owns the assembly. | `assemblies`, `weld`, `mutation` |
| `assemblies/teleport-root` | Teleport a falling assembly by its root and track both poses and velocities. | `assemblies`, `weld`, `mutation` |
| `assemblies/teleport-tip` | Teleport the non-root tip during flight and measure the root's resulting motion. | `assemblies`, `weld`, `mutation` |
| `assemblies/two-compounds-weld` | Collide two free Weld compounds at unequal speeds and trace their separation and spin. | `assemblies`, `weld`, `impact` |
| `assemblies/two-compounds-weldconstraint` | Collide two free WeldConstraint compounds at unequal speeds and trace their separation and spin. | `assemblies`, `weld`, `impact` |
| `bounce/ball-on-ball-centred` | Strike a free 2-stud ball at a lateral offset of 0 studs and trace both velocities. | `bounce`, `ball`, `impact` |
| `bounce/ball-on-ball-glancing` | Strike a free 2-stud ball at a lateral offset of 1.3 studs and trace both velocities. | `bounce`, `ball`, `impact` |
| `bounce/ball-on-ball-unequal-radii` | Strike a free 6-stud ball at a lateral offset of 0.4 studs and trace both velocities. | `bounce`, `ball`, `impact` |
| `bounce/custom-elastic` | Drop a ball on a plate with custom elasticity 1 on both surfaces. | `bounce`, `custom-properties`, `restitution` |
| `bounce/custom-inelastic` | Drop a ball on a plate with custom elasticity 0 on both surfaces. | `bounce`, `custom-properties`, `restitution` |
| `bounce/custom-partial` | Drop a ball on a plate with custom elasticity 0.35 on both surfaces. | `bounce`, `custom-properties`, `restitution` |
| `bounce/low-speed-cutoff` | Approach a unit-elastic floor at five low normal speeds and trace which balls rebound. | `bounce`, `threshold`, `restitution` |
| `bounce/materials-foil` | Measure the first rebound for Foil, Metal, Grass, LeafyGrass, Sand, Fabric, Snow, Mud, Ground, Asphalt balls on matching surfaces. | `bounce`, `material`, `restitution` |
| `bounce/materials-leather` | Measure the first rebound for Leather, Plaster, Rubber balls on matching surfaces. | `bounce`, `material`, `restitution` |
| `bounce/one-stud-boundary` | Compare speeds immediately below and above 1 stud/s at two elasticities on the same simulation clock. | `bounce`, `threshold`, `restitution` |
| `bounce/weights-equal` | Measure rebound speed with floor and body elasticity weights of 1 and 1. | `bounce`, `weights`, `custom-properties` |
| `bounce/weights-floor-dominant` | Measure rebound speed with floor and body elasticity weights of 100 and 1. | `bounce`, `weights`, `custom-properties` |
| `bounce/weights-floor-zero` | Measure rebound speed with floor and body elasticity weights of 0 and 1. | `bounce`, `weights`, `custom-properties` |
| `chaos/brick-panel` | A heavy ball hits a panel of 500 loose bricks. The count measures displacement across the whole wall. | `wall`, `impact`, `bricks`, `chaotic`, `perf` |
| `chaos/funnel-pour` | Two hundred balls drain through four sloping funnel walls into a collection tray. | `funnel`, `particles`, `packing`, `chaotic`, `perf` |
| `chaos/hundred-link-chain` | A chain of 100 hinged links falls from horizontal around its fixed support. | `hinge`, `chain`, `island`, `chaotic`, `perf` |
| `chaos/mixed-stack` | A retracting base releases a tower of boxes, balls and cylinders onto a floor. | `tower`, `shapes`, `collapse`, `chaotic`, `perf` |
| `chaos/settling-shelves` | Three staggered shelves withdraw in succession and drop 96 blocks into one stack. | `collapse`, `cascade`, `stack`, `chaotic`, `perf` |
| `chaos/welded-clusters` | Sixty three-part welded clusters drop in alternating orientations and settle together. | `weld`, `assemblies`, `pile`, `chaotic`, `perf` |
| `characters/belt-boarding` | An R15 walker boards a crosswise conveyor, drifts sideways and walks off onto the landing. | `humanoid`, `conveyor`, `walk`, `r15`, `chaotic` |
| `characters/box-jump` | An R6 walker jumps onto a raised box and lands on its top. | `humanoid`, `jump`, `ledge`, `r6` |
| `characters/ferry-passenger` | A standing R6 passenger rides a prismatic ferry across a gap. | `humanoid`, `ferry`, `prismatic`, `r6` |
| `characters/ledge-to-floor` | An R15 walker leaves a ledge, enters freefall and regains its footing on the lower floor. | `humanoid`, `fall`, `landing`, `r15` |
| `characters/loose-limbs-stairs` | Killing a rig with BreakJointsOnDeath frees its limbs to tumble down steps. | `humanoid`, `death`, `joints`, `stairs`, `chaotic` |
| `characters/pressure-push` | A game Explosion pushes a standing R15 rig sideways without breaking its joints. | `humanoid`, `explosion`, `recovery`, `r15`, `chaotic` |
| `characters/r15-corner-walk` | A code-built R15 walker takes a right-angle route and stops at the second waypoint. | `humanoid`, `waypoints`, `r15` |
| `characters/r6-corner-walk` | A code-built R6 walker takes a right-angle route and stops at the second waypoint. | `humanoid`, `waypoints`, `r6` |
| `characters/slope-summit` | An R6 walker moves up a continuous incline and stands on the summit. | `humanoid`, `slope`, `r6` |
| `characters/socket-ragdoll` | Replacing the limb motors with sockets keeps a tumbling ragdoll connected over the stairs. | `humanoid`, `ball-socket`, `stairs`, `chaotic` |
| `characters/staircase` | An R15 walker climbs eight steps to a platform. | `humanoid`, `stairs`, `r15` |
| `characters/tipping-seat` | A seated rider stays with the seat as a hinge tips it forward. | `humanoid`, `seat`, `hinge`, `r6`, `chaotic` |
| `drop/ball-corner-high` | Drop a 28-stud ball beside the corner of a plate and trace the glancing contact. | `drop`, `contact`, `ball` |
| `drop/ball-corner-low` | Drop a 3.5-stud ball beside the corner of a plate and trace the glancing contact. | `drop`, `contact`, `ball` |
| `drop/ball-edge-high` | Drop a 9-stud ball beside the edge of a plate and trace the glancing contact. | `drop`, `contact`, `ball` |
| `drop/ball-edge-low` | Drop a 3.5-stud ball beside the edge of a plate and trace the glancing contact. | `drop`, `contact`, `ball` |
| `drop/ball-scale-corner` | Drop 0.2- and 200-stud balls at the plate corner, each from 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `ball` |
| `drop/ball-scale-edge` | Drop 0.2- and 200-stud balls at the plate edge, each from 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `ball` |
| `drop/ball-scale-face` | Drop 0.2- and 200-stud balls at the plate face, each from 0.65 and 55 studs of bottom clearance. | `drop`, `scale`, `height`, `ball` |
| `drop/block-corner-high` | Drop a block from 55 studs onto a plate with its corner facing down. | `drop`, `contact`, `block` |
| `drop/block-corner-low` | Drop a block from low clearance onto a plate with its corner facing down. | `drop`, `contact`, `block` |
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
| `drop/truss-corner-high` | Drop a truss from 55 studs onto a plate with its corner facing down. | `drop`, `contact`, `truss` |
| `drop/truss-corner-low` | Drop a truss from low clearance onto a plate with its corner facing down. | `drop`, `contact`, `truss` |
| `drop/truss-edge-high` | Drop a truss from 55 studs onto a plate with its edge facing down. | `drop`, `contact`, `truss` |
| `drop/wedge-corner-low` | Drop a wedge from low clearance onto a plate with its corner facing down. | `drop`, `contact`, `wedge` |
| `drop/wedge-edge-high` | Drop a wedge from 55 studs onto a plate with its edge facing down. | `drop`, `contact`, `wedge` |
| `drop/wedge-edge-low` | Drop a wedge from low clearance onto a plate with its edge facing down. | `drop`, `contact`, `wedge` |
| `events/explosion-assemblies` | Measure the first linear and angular velocity changes when a blast reaches one or both members of a welded pair. | `explosion`, `assemblies` |
| `events/explosion-bounds` | Report the part order and centre distances for a radius-10 blast at the faces and corners of boxes. | `explosion` |
| `events/explosion-joints` | Compare Hit and joint removal at several distances, joint fractions and pressures, including a protected model. | `explosion`, `joints` |
| `events/explosion-pulse` | Measure Hit timing and the first motion for free and anchored cubes across densities, distances and pressures. | `explosion` |
| `events/explosion-shapes` | Measure linear velocity and spin on blocks, a ball and a cylinder facing the blast along different axes. | `explosion` |
| `events/explosion-terrain` | Read rock occupancy before and after each ExplosionType at zero and positive pressure. | `explosion`, `terrain` |
| `games/balancing-tray` | A servo shuttle brakes under a three-block tower. The upper block topples while the bottom rides in a pocket. | `prismatic`, `stack`, `braking`, `chaotic` |
| `games/block-extraction` | A lateral blow ejects the centre block from an alternating eight-layer tower. | `stack`, `friction`, `impulse`, `chaotic` |
| `games/cargo-separation` | An airborne carrier releases a parcel. The parcel collides with the tray while its carrier continues through it. | `weld`, `free-flight`, `impulse`, `catch` |
| `games/domino-fork` | A wide tile splits an incoming row into two rows. Both ends tip. | `domino`, `branch`, `contact`, `chaotic` |
| `games/domino-lane` | One push travels through 18 upright tiles to the last tile. | `domino`, `chain`, `contact`, `chaotic` |
| `games/domino-spiral` | A tile tips its neighbour along a tightening spiral that passes its starting point. | `domino`, `curve`, `contact`, `chaotic` |
| `games/drop-through-gates` | Two sliding gates release a token one floor at a time into the collector. | `gates`, `gravity`, `sequence` |
| `games/knockback-ring` | A game Explosion scatters eight counters. A later impulse sends one counter over the scoring ring. | `explosion`, `impulse`, `arena`, `chaotic` |
| `games/marble-switchback` | A marble rolls off an upper shelf, reverses on the middle shelf and reaches the catch tray. | `ramps`, `marble`, `transfer`, `chaotic` |
| `games/mini-golf-bank` | A ball banks off a side rail and climbs an uphill green into a scoring zone. | `golf`, `bank`, `ramp`, `chaotic` |
| `games/obstacle-lane` | Three walkers take a lane around two obstacles while rolling balls knock over props in the side aisle. | `humanoid`, `waypoints`, `props`, `rolling`, `chaotic` |
| `games/pendulum-cradle` | Four paired-rope bobs transfer a released swing to the far bob. | `rope`, `pendulum`, `impact`, `chaotic` |
| `games/platform-course` | A walker crosses a translating deck and a rotating platform to reach the finish pad. | `humanoid`, `obby`, `servo`, `rotor`, `chaotic` |
| `games/pool-break` | The cue ball breaks a rack of fifteen balls on a table enclosed by four cushions. | `pool`, `impact`, `rail`, `chaotic` |
| `games/servo-flipper` | A servo flipper sweeps a ball across the table into a bumper. | `pinball`, `servo`, `contact`, `chaotic` |
| `games/shuffleboard` | A sliding disc hits a stationary scoring disc and moves it across the scoring line. | `pucks`, `friction`, `impact`, `chaotic` |
| `games/ten-pin-lane` | A rolling ball strikes a triangular rack of ten free pins. | `bowling`, `rolling`, `impact`, `chaotic` |
| `games/tilt-board` | A falling weight tips a seesaw and lifts the ball off the other arm. | `balance`, `hinge`, `catch`, `chaotic` |
| `gravity/impulse-position-centre` | Measure linear and angular response to ApplyImpulseAtPosition on a rectangular body. | `gravity`, `free-flight`, `impulse` |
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
| `machines/belt-to-bin` | An anchored belt carries six crates over its lip and into a lower bin. | `conveyor`, `friction`, `catch`, `chaotic` |
| `machines/bridge-load-release` | Releasing both ropes at one end tips a loaded bridge, dropping four crates onto a lower floor. | `rope`, `bridge`, `cargo`, `chaotic` |
| `machines/counterweight-scoop` | A counterweighted arm lifts its tray and releases a loose token above the pivot. | `hinge`, `counterweight`, `cargo`, `chaotic` |
| `machines/drawbridge-crossing` | A servo lowers a raised bridge before a rolling ball crosses the gap to a landing. | `hinge`, `servo`, `bridge`, `chaotic` |
| `machines/marble-release-line` | A rolling marble topples a row of tiles. The last tile trips a latch that drops a weight onto a pad. | `marble`, `domino`, `latch`, `weight`, `chaotic` |
| `machines/pendulum-bricks` | A heavy suspended bob swings through a freestanding panel of 24 bricks. | `rope`, `pendulum`, `wall`, `chaotic` |
| `machines/pressure-platform` | Three crates load a guided spring scale. Removing the load lets the platform rebound. | `spring`, `prismatic`, `weight` |
| `machines/reciprocating-pusher` | A servo pusher transfers three parcels in successive strokes from a table to a lower tray. | `prismatic`, `pusher`, `contacts`, `chaotic` |
| `machines/rotor-pendulum` | A motor turns a crank with a freely swinging bob attached to its outer tip. | `motor`, `rope`, `pendulum`, `chaotic` |
| `machines/winch-basket` | A shortening winch rope raises a basket with a loose block resting on its floor. | `rope`, `winch`, `cargo`, `chaotic` |
| `measure-constraints/alignment` | Position and orientation drives step through changes in responsiveness, force or torque cap, target frame and reaction. | `measurement`, `align-position`, `align-orientation` |
| `measure-constraints/alignment-gains` | Repeated position and orientation steps test discrete drive gains at eight responsiveness settings. | `measurement`, `alignment`, `gain` |
| `measure-constraints/animation-joint` | A dynamic animation joint and its kinematic control track translation and rotation with adjustable strengths and caps. | `measurement`, `animation`, `assembly` |
| `measure-constraints/applied-forces` | Constant and inverse-square forces and torques drive centred and offset attachments in three reference frames. | `measurement`, `vector-force`, `torque`, `line-force` |
| `measure-constraints/axis-and-defaults` | Fresh torsion springs, rotated slider frames and a running winch expose default torque, axis alignment and live length. | `measurement`, `defaults`, `joint-frame`, `winch` |
| `measure-constraints/control-edge-cases` | Taut winches reverse, ball sockets reach both twist stops, and legacy velocity drives step at low gain. | `measurement`, `winch`, `twist`, `legacy`, `step` |
| `measure-constraints/driven-joints` | Hinge, prismatic and cylindrical joints run passive, motor and servo drives against limits and two payload masses. | `measurement`, `hinge`, `slider`, `cylinder` |
| `measure-constraints/joint-axes` | Ball sockets, universal joints and plane constraints receive linear and angular launches on free and locked axes. | `measurement`, `ball-socket`, `universal`, `plane` |
| `measure-constraints/joint-membership` | Unequal-mass pairs record active state, joint-list order and assembly roots while their attachments change. | `measurement`, `attachments`, `assembly` |
| `measure-constraints/legacy-movers` | Body movers record gain, saturation, force readbacks and the effect of detaching and reparenting their controller. | `measurement`, `legacy`, `body-mover` |
| `measure-constraints/pair-collision` | Two falling blocks measure a named pair’s collision filter as its constraint switches on and off. | `measurement`, `no-collision` |
| `measure-constraints/rocket-propulsion` | A guided cube fires, aborts and restarts under different thrust caps, steering settings and target radii. | `measurement`, `legacy`, `rocket` |
| `measure-constraints/rocket-steering` | Bodies of different inertia turn toward fixed targets under axis torque caps. Text samples retain each pose through any non-finite motion and removal. | `measurement`, `legacy`, `rocket`, `steering` |
| `measure-constraints/servo-and-stops` | Three position step sizes reverse under two force budgets. Signed launches strike rotated hinge and slider stops. | `measurement`, `servo`, `angle-limit`, `slide-limit` |
| `measure-constraints/slack-winch` | An eight-stud winch closes on a five-stud gap while quiet and moving bodies receive the same target. | `measurement`, `rope`, `winch`, `sleep` |
| `measure-constraints/springs-and-lengths` | Springs, torsion springs, ropes and rods respond to preset gaps, velocity, travel stops and winching. | `measurement`, `spring`, `rope`, `rod`, `torsion` |
| `measure-constraints/velocity-movers` | Angular and linear velocity drives exercise line, plane and vector targets, force bases and free reference bodies. | `measurement`, `linear-velocity`, `angular-velocity` |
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
| `stacking/ten-cube-drift` | Stack ten cubes face to face and compare the drift and loss of height at their bottom, middle and top. | `stacking`, `stack`, `rest`, `topple`, `chaotic` |
| `vehicles/banked-sled` | A sled slides downhill across a banked surface and enters the lower catch table. | `sled`, `bank`, `friction`, `chaotic` |
| `vehicles/four-wheel-jump` | Four motor wheels drive a chassis up a ramp, across a gap and onto the far pad. | `car`, `hinge`, `motor`, `ramp`, `chaotic` |
| `vehicles/glider-approach` | A glider with part fluid forces disabled descends under a constant lift force and lands on the runway. | `glider`, `vector-force`, `landing`, `chaotic` |
| `vehicles/guideway-shuttle` | A servo shuttle carries a load to its end stop and returns with it aboard. | `shuttle`, `prismatic`, `cargo`, `chaotic` |
| `vehicles/ice-raft` | A welded raft with one loose parcel coasts over ice and through a timing gate. | `raft`, `ice`, `friction`, `cargo`, `chaotic` |
| `vehicles/linked-carts` | A powered lead vehicle pulls three sliding carts between track rails. | `train`, `rods`, `track`, `chaotic` |
| `vehicles/rolling-drum-cart` | A two-drum cart rolls down a ramp on passive axle bearings and onto a level floor. | `cart`, `drums`, `bearings`, `chaotic` |
| `vehicles/sprung-buggy` | Four guided spring-mounted wheels carry a buggy over four crosswise bumps. | `suspension`, `spring`, `bumps`, `chaotic` |
| `vehicles/towed-trailer` | A powered chassis straightens a trailer that starts angled across the road. | `vehicle`, `trailer`, `hinge`, `chaotic` |

## Contact measurements

These probes use isolated geometry and sample each body's pose and velocities after simulation. Run the server cases without characters or assign their assemblies to the server. For the client comparison, run the same source against locally created parts. Select Adaptive or Fixed in the place before starting the stepping tests.

| Scenario in `measure-contact/` | Measurement |
| --- | --- |
| `step-flight`, `step-birth`, `step-reversal`, `step-stall` | Substep size, first frame, rising and falling speed bands, rest and sliding. Frame stalls are 20 and 24 ms by default. Set the Workspace attribute `MeasureLongFrames` to true for 45 and 105 ms. |
| `drop-shapes` | Drop, rebound and final clearance of four shapes at four sizes |
| `rebound-grid`, `rebound-height`, `rebound-threshold`, `rebound-cutoff` | Normal speed ratio, apex and low-speed response |
| `slide-grid`, `incline`, `rolling-spin` | Sliding and breakaway friction, directional response, rolling and spin |
| `overlap`, `recovery-clock` | Separation from shallow penetration and containment inside a wall, with a moving time reference |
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
| [Standing dimensions](measure-humanoid/standing-dimensions.luau) | Independent left and right leg sizes, R15 root sizes and positive and zero HipHeight on wide floors. |
| [Body height scaling](measure-humanoid/body-height-scale.luau) | Root, leg and HipHeight readbacks after a BodyHeightScale change with scaling enabled or disabled. |
| [R15 attachment scaling](measure-humanoid/r15-scaling-layout.luau) | Derived HipHeight with varied shin geometry, root, hip and ankle attachments, and paired anatomical pivots. |
| [Authored R15 scaling metadata](measure-humanoid/scaling-metadata.luau) | OriginalSize and OriginalPosition creation, persistence and live BodyHeightScale changes. |
| [Floor footprint](measure-humanoid/floor-footprint.luau) | Edges, corners, rails, a thin sheet, a ball, a slope and another Humanoid. |
| [Floor pad scan](measure-humanoid/floor-pad-scan.luau) | FloorMaterial and support over a small pad at 77 offsets for each rig type. |
| [Walking](measure-humanoid/walking.luau) | Move, MoveTo, turning, braking, friction, walls and pushing dynamic bodies. |
| [Slopes and steps](measure-humanoid/slopes-steps.luau) | Uphill angle limits, individual steps, staircases and departure from a ledge. |
| [Rig comparison](measure-humanoid/rig-comparison.luau) | Locally simulated R6 and R15 locomotion with matched clearance, mass and inputs. |
| [Jump arc](measure-humanoid/jump-arc.luau) | Power and height sweeps, moving and repeated jumps, air input and a sloped takeoff. |
| [Jump gravity](measure-humanoid/jump-gravity.luau) | Fixed power and fixed height across three gravities. |
| [State transitions](measure-humanoid/state-transitions.luau) | State requests and recovery, enable masks, evaluation, terrain water and posture. |
| [State requests](measure-humanoid/state-requests.luau) | Every ordered pair of enum requests with the actual source and the next two observed states. |
| [Climbing](measure-humanoid/climbing.luau) | Truss and rung capture, speed, ascent and release. |
| [Locomotion speed events](measure-humanoid/speed-events.luau) | Running and Climbing signal thresholds and phase across speed changes, braking, climb release and conveyor motion. |
| [Seats](measure-humanoid/seats.luau) | Seat and VehicleSeat touch, Sit, welds, jumping, disabling and tipping. |
| [Platforms](measure-humanoid/platforms.luau) | Motion transfer and release on a moved, conveying or constraint-driven floor. |
| [External forces](measure-humanoid/external-forces.luau) | Impulses, velocity writes and Explosion pressure while standing, walking or in PlatformStand. |
| [Death and ragdoll](measure-humanoid/death-ragdoll.luau) | Joint survival and part trajectories after health loss, neck loss or a ragdoll request. |
| [Support limits](measure-humanoid/support-limits.luau) | Signed floor-sample positions and single-step heights between 2.00 and 2.25 studs. |
| [Step height by rig dimensions](measure-humanoid/step-dimensions.luau) | Three rounds of measured step crossings with independent root, leg and HipHeight changes. |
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
