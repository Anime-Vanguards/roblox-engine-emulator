# Physics scoreboard

675 scenarios on Studio 0.747.0.7471481 and r-engine (physics on, binary SHA-256 `9756a500c9a8`). 3 exact, 0 within spread, 490 diverged, 0 missing captures, 4 incomplete time comparisons, 178 incomplete birth-phase comparisons, 0 other errors.

The largest position error among divergent scenes was 1809 studs in `measure-humanoid/state-transitions`. High host load affected 74 of the timed scenarios.

Used 348 full references from the repository and 327 from the local archive. 0 archive objects unavailable.

## Error distribution

Peak position counts are cumulative and use strict cutoffs in studs. The PH median and late share use cases with a measured first divergence. Partial traces contribute their observed peaks. Parentheses show changes against 572590e2 on identical sources, references and measured time grids. Package scopes can overlap.

| Corpus or package | Measured peaks | <0.001 | <0.01 | <0.1 | <1 | Median peak (studs) | First PH measured | Median first PH | First after PH60 | Paired cases |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| All scenarios | 469 (-40) | 33 (+1) | 41 (-11) | 67 (-16) | 227 (-80) | 1.061 (+0.4804) | 490 (-24) | 1 (0) | 8.776% (-3.097 pp) | 546 |
| Corpus · published | 469 (-40) | 33 (+1) | 41 (-11) | 67 (-16) | 227 (-80) | 1.061 (+0.4804) | 490 (-24) | 1 (0) | 8.776% (-3.097 pp) | 546 |
| COLLIDE | 223 (-27) | 2 (-3) | 5 (-10) | 18 (-5) | 124 (-20) | 0.9683 (+0.1173) | 222 (-27) | 1 (0) | 7.207% (-1.227 pp) | 250 |
| CONSTRAINTS-A | 40 (-9) | 3 (-1) | 3 (-1) | 3 (-4) | 5 (-26) | 15.95 (+15.42) | 40 (-9) | 1 (-1) | 7.5% (-12.91 pp) | 51 |
| CONSTRAINTS-B | 39 (0) | 4 (-1) | 4 (-1) | 4 (-3) | 6 (-20) | 15.4 (+14.88) | 41 (+3) | 1 (0) | 4.878% (-0.3851 pp) | 43 |
| CORE | 88 (-11) | 3 (-4) | 8 (-7) | 19 (-5) | 42 (-10) | 1.081 (+0.2981) | 87 (-10) | 1 (0) | 8.046% (+0.8295 pp) | 99 |
| EVENTS | 111 (-12) | 26 (+3) | 31 (+1) | 40 (+1) | 65 (-9) | 0.5358 (+0.05555) | 110 (0) | 1 (-4) | 0.9091% (-9.091 pp) | 133 |
| FUZZ | 0 | 0 | 0 | 0 | 0 | — | 0 | — | — | 0 |
| HARNESS | 0 | 0 | 0 | 0 | 0 | — | 0 | — | — | 0 |
| HUMANOID | 57 (-1) | 0 (-1) | 0 (-1) | 0 (-8) | 0 (-31) | 27.4 (+23.6) | 77 (+1) | 1 (-4) | 0% (-6.667 pp) | 79 |
| MOVERS | 40 (+1) | 5 (+1) | 5 (-1) | 5 (-3) | 11 (-17) | 11.38 (+10.87) | 44 (+2) | 1 (0) | 4.545% (-0.2165 pp) | 44 |
| PERF-BASELINE | 23 (0) | 0 (0) | 0 (-1) | 1 (0) | 12 (0) | 0.8277 (+0.1391) | 23 (0) | 120 (0) | 86.96% (0 pp) | 25 |

**Largest observed position errors**  `measure-humanoid/state-transitions` (HUMANOID, 1809 studs) · `games/tilt-switchback` (CONSTRAINTS-A / EVENTS, 1710 studs) · `machines/passenger-elevator` (CONSTRAINTS-A / HUMANOID, 1278 studs) · `characters/cape-gust` (CONSTRAINTS-A / MOVERS / HUMANOID / EVENTS, 737.4 studs) · `vehicles/garage-rollers` (CONSTRAINTS-A / EVENTS, 584.8 studs) · `drop/small-cylinder-settling` (COLLIDE, 497.7 studs) · `drop/cornerwedge-scale-edge` (COLLIDE / EVENTS, 496.8 studs) · `drop/cylinder-scale-corner` (COLLIDE / EVENTS, 496.7 studs) · `drop/cylinder-scale-edge` (COLLIDE / EVENTS, 496 studs) · `drop/block-scale-corner` (COLLIDE / EVENTS, 494.8 studs).

2 scenarios were bit-exact across all aligned physical observations and events. Since 2026-12-02, exact allows eight binary32 ULPs at the larger magnitude, with absolute floors of 1e-6 stud, 1e-6 stud/s, 1e-6 rad/s and 1e-5°. JSON retains maximum ULP differences for every quantity and component. For rotations the ULP scale is the larger rotation angle from identity. Chaotic scenes compare outcomes.

When a free body measures physical time, each take advances by its observed 1/240-second ticks. Older normal-clock takes use their recorded PostSimulation intervals. Verified 60 Hz clocks provide direct samples. Position and velocity use linear interpolation and rotation follows the shortest quaternion arc between samples. Final error and spread end at the last shared point in simulated time. Notes compare at their authored PH checkpoints. Event offsets include the possible firing interval in seconds. JSON gives native durations, interpolation brackets and coverage.

Errors are relative to Roblox take 1. Spread is the largest distance between Roblox takes. The Takes column marks recordings read from the local archive. A dash means no measurement. The time ratio divides single-worker r-engine milliseconds per simulated second by Roblox’s. An r-engine run timed on a reserved core counts when that core stayed quiet. Otherwise, at 75% host CPU use or above in any measured run, the time column flags the load. A diverged scene can do different work on the two engines.

| Scenario | Status | Takes | Time alignment | First divergent frame | Max / final position error (studs) | Max rotation error (°) | Max velocity error (studs/s / rad/s) | Roblox position spread (studs) | Events matched / missing / extra | r-engine / Roblox time | Observed Roblox outcomes and recapture |
| --- | --- | ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| assemblies/compound-weldconstraint | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| bounce/first-impact-and-rest | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| bounce/weights-body-zero | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| chaos/crossing-streams | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| chaos/hundred-link-chain | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/240), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| chaos/tilting-tray | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| characters/belt-boarding | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/210), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| characters/box-jump | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/165), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| characters/ferry-passenger | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/205), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| characters/ledge-to-floor | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/190), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| characters/loose-limbs-stairs | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/180), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| characters/pressure-push | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/160), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| characters/r15-corner-walk | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/205), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| characters/r6-corner-walk | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/205), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| characters/slope-summit | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/200), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| characters/socket-ragdoll | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/210), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| characters/staircase | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/200), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| characters/tipping-seat | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/155), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| characters/trapdoor-belt | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| drop/block-edge-high | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| drop/block-edge-low | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| drop/cylinder-edge-high | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| drop/truss-scale-face | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| drop/wedge-corner-high | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| drop/wedge-flat-high | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| drop/wedge-flat-low | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| drop/wedge-scale-corner | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| drop/wedge-scale-edge | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| drop/wedge-scale-face | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| events/explosion-crater | error (incomplete simulated-time coverage) | 2 (archive) | simulated time, partial (PH5/5) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/filter-mask-contacts | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/42), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| events/filter-switch-causes | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/44), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| events/inertia | error (incomplete simulated-time coverage) | 2 (archive) | simulated time, partial (PH1/2) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| filters/anchored-touch-tangency | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| friction/ramp-threshold-medium | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| friction/slide-diamondplate | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| friction/slide-limestone | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| friction/slide-metal | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| friction/slide-sandstone | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| friction/weights-body-zero | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| friction/weights-both-zero | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/angular-velocity-68 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/ball-socket-constraint-52 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/block-contact-197 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/block-contact-40 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/body-angular-velocity-74 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/body-gyro-76 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/body-position-75 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/body-thrust-72 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/body-velocity-73 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/hinge-constraint-51 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/line-force-66 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/linear-velocity-67 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/plane-61 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/plane-constraint-60 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/rocket-propulsion-77 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/rod-constraint-58 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/torque-65 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/touch-45 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/universal-constraint-55 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| fuzz/vector-force-64 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/1), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/balancing-tray | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/200), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/block-extraction | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/240), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/domino-fork | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/240), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/domino-lane | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/180), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/domino-spiral | error (incomplete birth-phase coverage) | 4 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/420), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/drop-through-gates | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/180), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/knockback-ring | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/155), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/marble-switchback | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/260), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/mini-golf-bank | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/150), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/obstacle-lane | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/340), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/peg-board | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/pendulum-cradle | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/180), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/platform-course | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/300), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/pool-break | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/190), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/selective-barrier | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/servo-flipper | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/135), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/shuffleboard | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/180), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/swing-gate-relay | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/ten-pin-lane | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/200), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| games/tilt-board | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/180), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| gravity/collidable-flight-control | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| gravity/default-flight | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| gravity/gravity-increased-midflight | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| gravity/gravity-off-midflight | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| gravity/high-gravity | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| gravity/impulse-angular | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| gravity/impulse-position-offset | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| machines/animated-bin-loader | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| machines/belt-to-bin | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/240), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| machines/bridge-load-release | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/200), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| machines/counterweight-scoop | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/150), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| machines/drawbridge-crossing | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/210), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| machines/lift-and-transfer | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| machines/marble-release-line | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/240), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| machines/overhead-pickup | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| machines/pallet-wake-transfer | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| machines/pendulum-bricks | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/190), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| machines/pressure-platform | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/200), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| machines/reciprocating-pusher | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/240), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| machines/rotor-pendulum | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/240), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| machines/surface-motion-sorter | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| machines/toothed-wheels | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| machines/two-stage-chute | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| machines/winch-basket | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/220), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/body-position-startup | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/12), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/client/articulation-boundary | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/96), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/client/articulation-cadence | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/96), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/hidden-attachment-ends | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/64), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/hidden-hinge-wake | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/90), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/joint-pair-contact | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/56), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/joint-pair-free-axes | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/48), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/joint-welded-contact | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/46), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/pivot-startup-stride | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/16), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/rod-mass-and-grade | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and horizontal displacement), partial (PH0/14), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/rod-offset-mass | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/10), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/rod-recovery | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and horizontal displacement), partial (PH0/20), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/rod-start-threshold | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and horizontal displacement), partial (PH0/6), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/rope-hidden-endpoints | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and horizontal displacement), partial (PH0/58), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/small-sphere-spring | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/14), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/spring-stiffness-clock | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and horizontal displacement), partial (PH0/10), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/spring-stop-activation | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/8), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/spring-stop-clock | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and horizontal displacement), partial (PH0/10), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-constraints/winch-driven-clock | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/118), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-contact/client/free-spin-40 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/40), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-contact/supported-restitution | error (incomplete birth-phase coverage) | 2 (archive) | server PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/102), birth unverified / client PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/102), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/climb-attach-range | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/698), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/climbing-gap-height | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/135), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/climbing-slit-sweep | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/815), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/dead-passive-feet | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/80), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/freefall-corners | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/142), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/freefall-impact | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and horizontal displacement with independent free body), partial (PH0/170), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/idle-cost | error (incomplete simulated-time coverage) | 3 (archive) | simulated time, partial (PH522/522) | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| measure-humanoid/leg-correction | error (incomplete simulated-time coverage) | 2 (archive) | simulated time, partial (PH32/32) | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/slope-seam-dimensions | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/165), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/slope-seam-samples | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/190), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/walking-cost | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/906), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| measure-humanoid/yaw-height-cadence | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and horizontal displacement with independent free body), partial (PH0/140), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| movers/legacy-angular-gains | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/58), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| movers/rocket-contact-depth | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/6), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| movers/rocket-contact-start | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/12), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| movers/rocket-signal-phase | error (incomplete birth-phase coverage) | 2 (archive) | server PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/10), birth unverified / client PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/10), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| movers/velocity-first-steps | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/10), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| movers/velocity-startup-cadence | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (horizontal displacement), partial (PH0/9), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| perf-baseline/chain-100 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/180), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/client/chain-100 | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/180), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/client/pile-0001-asleep | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/480), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/client/pile-0010-asleep | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/480), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/client/pile-0100-asleep | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/480), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/client/pile-1000-asleep | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/480), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/client/pile-3000-asleep | error (incomplete birth-phase coverage) | 2 (archive) | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/480), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/pile-0001-asleep | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/480), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/pile-0010-asleep | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/480), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/pile-0100-asleep | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/480), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/pile-1000-asleep | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/480), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/pile-3000-asleep | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/480), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| seed/hinged-door | error (incomplete birth-phase coverage) | 2 | server PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/100), birth unverified / client PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/100), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| seed/ramp | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/100), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| seed/stack | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation), partial (PH0/150), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| sleep/gravity-from-zero | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| sleep/wake-property | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| sleep/wake-touch | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| sleep/wake-velocity | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| sleep/welded-awake-count | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| stacking/heavy-on-light | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| stacking/light-on-heavy | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| stacking/moderate-ratio | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| stacking/offset-eight | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| stacking/tapered-thirty | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| stacking/tower-thirty | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| stacking/tower-twelve | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| vehicles/banked-sled | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/180), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| vehicles/crawler-steps | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| vehicles/floating-axle-hauler | error (incomplete birth-phase coverage) | 2 (archive) | verified 60 Hz, birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| vehicles/four-wheel-jump | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/270), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| vehicles/glider-approach | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/180), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| vehicles/guideway-shuttle | error (incomplete birth-phase coverage) | 2 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/220), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| vehicles/ice-raft | error (incomplete birth-phase coverage) | 4 (archive) | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/180), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| vehicles/linked-carts | error (incomplete birth-phase coverage) | 4 (archive) | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/245), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| vehicles/rolling-drum-cart | error (incomplete birth-phase coverage) | 4 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/190), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| vehicles/sprung-buggy | error (incomplete birth-phase coverage) | 4 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/235), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| vehicles/towed-trailer | error (incomplete birth-phase coverage) | 4 | PH0 only (physical clock unavailable) (gravity and translation with independent free body), partial (PH0/195), birth unverified | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| measure-humanoid/state-transitions | diverged | 2 (archive) | simulated time, partial (PH296/296) | 1 | 1809 / 1809 | 93.52 | 840.4 / 54.74 | 0.4515 | 372 / 32 / 1 | — | — |
| games/tilt-switchback | diverged | 2 | verified 60 Hz | 1 | 1710 / 1710 | 179.6 | 817.5 / 61.23 | 0 | 0 / 3 / 0 | — | — |
| machines/passenger-elevator | diverged | 2 (archive) | simulated time | 1 | 1278 / 1278 | 0.04005 | 703.1 / 0.01528 | 0.1669 | 1 / 0 / 0 | — | — |
| characters/cape-gust | diverged | 2 | verified 60 Hz | 1 | 737.4 / 737.4 | 133.1 | 536.6 / 23.52 | 0 | 1 / 5 / 0 | — | — |
| vehicles/garage-rollers | diverged | 2 (archive) | verified 60 Hz | 1 | 584.8 / 584.8 | 178.4 | 477.4 / 34.47 | 0 | 0 / 2 / 0 | High host load (100% CPU) | — |
| drop/small-cylinder-settling | diverged | 2 (archive) | simulated time, partial (PH280/280) | 280 | 497.7 / 1.806 | 178.9 | 441.1 / 77.46 | 78.47 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/small-cylinder-settling --takes 21` |
| drop/cornerwedge-scale-edge | diverged | 2 | simulated time, partial (PH142/142) | 7 | 496.8 / 3.685 | 6.677 | 460.3 / 1.188 | 60.59 | 0 / 8 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/cornerwedge-scale-edge --takes 21` |
| drop/cylinder-scale-corner | diverged | 2 (archive) | simulated time, partial (PH142/142) | 6 | 496.7 / 94.95 | 179.4 | 463.5 / 100.9 | 3.41 | 0 / 25 / 0 | — | — |
| drop/cylinder-scale-edge | diverged | 2 (archive) | simulated time, partial (PH142/142) | 5 | 496 / 33.21 | 179.8 | 463.5 / 96.21 | 1.844 | 0 / 28 / 0 | — | — |
| drop/block-scale-corner | diverged | 2 | simulated time, partial (PH141/142) | 7 | 494.8 / 493.2 | 1.571 | 463.5 / 0.2097 | 494.8 | 0 / 22 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/block-scale-corner --takes 21` |
| drop/block-scale-edge | diverged | 2 | simulated time, partial (PH142/142) | 7 | 494.8 / 1.673 | 1.272 | 463.5 / 0.2956 | 494.8 | 0 / 14 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/block-scale-edge --takes 21` |
| drop/ball-scale-corner | diverged | 2 | simulated time, partial (PH142/142) | 5 | 493.2 / 10.27 | 3.001 | 463.5 / 0.4082 | 3.713 | 0 / 21 / 0 | — | — |
| drop/ball-scale-edge | diverged | 2 | simulated time | 5 | 493.2 / 1.545 | 1.464 | 463.5 / 0.3092 | 8.035 | 0 / 22 / 0 | — | — |
| drop/cornerwedge-scale-corner | diverged | 2 | simulated time, partial (PH142/142) | 6 | 485.5 / 482.9 | 179.4 | 460.3 / 58.15 | 68.76 | 0 / 15 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/cornerwedge-scale-corner --takes 21` |
| perf-baseline/movers-grouped | diverged | 3 | simulated time | 120 | 396.7 / 396.7 | 52.77 | 393.4 / 14.68 | 7.876 | 0 / 0 / 0 | High host load (100% CPU) | 1 of 3 outcome 1, 2 of 3 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/movers-grouped --takes 21` |
| perf-baseline/client/movers-grouped | diverged | 3 | simulated time, partial (PH119/120) | 1 | 390.2 / 390.2 | 53.27 | 389.3 / 14.59 | 1.45 | 0 / 0 / 0 | High host load (100% CPU) | — |
| measure-constraints/chain-mass-ratio | diverged | 2 (archive) | simulated time, partial (PH119/120) | 1 | 389.6 / 389.6 | 17.19 | 389.1 / 5.828 | 0.1256 | 0 / 0 / 0 | High host load (100% CPU) | — |
| chaos/brick-panel | diverged | 2 (archive) | simulated time, partial (PH250/250) | 53 | 337.2 / 337.2 | 179.9 | 352 / 46.98 | 16.06 | 0 / 173 / 0 | High host load (100% CPU) | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/brick-panel --takes 21` |
| measure-contact/client/sleep-joints | diverged | 2 (archive) | verified 60 Hz | 3 | 303.3 / 303.3 | 0.00001757 | 343.3 / 0.00001837 | 0 | 209 / 0 / 0 | — | — |
| measure-contact/sleep-joints | diverged | 2 (archive) | simulated time, partial (PH209/210) | 3 | 297.5 / 297.5 | 0.00001757 | 340.1 / 0.00001837 | 0.000003098 | 209 / 0 / 0 | — | — |
| measure-humanoid/freefall-contact-scale | diverged | 2 (archive) | verified 60 Hz | 1 | 282.8 / — | 3.369 | 340.2 / 4.616 | 0 | 341 / 0 / 0 | — | — |
| measure-constraints/pivot-loads | diverged | 2 (archive) | simulated time, partial (PH96/96) | 1 | 254.2 / 254.2 | 17.11 | 313.9 / 5.904 | 0.2236 | 0 / 0 / 0 | — | — |
| measure-humanoid/death-ragdoll | diverged | 2 (archive) | simulated time | 33 | 250.1 / 250.1 | 179.9 | 310.7 / 45.59 | 4.436 | 159 / 2 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/death-ragdoll --takes 21` |
| filters/no-collision-enabled | diverged | 2 | simulated time | 1 | 229.9 / 229.9 | 0.004397 | 303.3 / 0.0007988 | 0.9878 | 0 / 0 / 0 | — | — |
| measure-humanoid/climbing | diverged | 2 (archive) | simulated time | 42 | 217.9 / 217.9 | 180 | 288.8 / 21.67 | 5.973 | 244 / 132 / 1 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/climbing --takes 21` |
| measure-humanoid/walking | diverged | 2 (archive) | simulated time, partial (PH165/165) | 0 | 170.6 / 170.6 | 112.1 | 246.1 / 22.64 | 3.104 | 184 / 4 / 2 | — | — |
| drop/tiny-ball-edge-clearance | diverged | 2 | simulated time | 1 | 167.7 / 167.7 | 0 | 221.3 / 0 | 0.1928 | 0 / 4 / 0 | — | — |
| filters/exclusion-neighbour | diverged | 2 | simulated time | 1 | 162.3 / 162.3 | 0.4811 | 257.5 / 0.06201 | 0.654 | 0 / 0 / 0 | — | — |
| machines/parcel-dispatch | diverged | 2 (archive) | verified 60 Hz | 2 | 159.1 / 159.1 | 178.7 | 246.1 / 4.183 | 0 | 0 / 25 / 0 | — | — |
| measure-humanoid/jump-arc | diverged | 2 (archive) | simulated time, partial (PH184/185) | 2 | 146.6 / 146.6 | 179 | 203.9 / 11.65 | 2.725 | 282 / 105 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/jump-arc --takes 21` |
| measure-humanoid/vertical-reach | diverged | 2 (archive) | simulated time, partial (PH106/106) | 6 | 126 / 126 | 19.81 | 199.5 / 2.182 | 15.17 | 133 / 58 / 2 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/vertical-reach --takes 21` |
| drop/truss-corner-high | diverged | 2 | simulated time | 130 | 110.5 / 110.5 | 179.3 | 171.2 / 389.3 | 12.97 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/truss-corner-high --takes 21` |
| measure-humanoid/freefall-contact | diverged | 2 (archive) | simulated time | 0 | 105 / 105 | 179 | 182.5 / 11.28 | 0.7461 | 206 / 16 / 0 | — | — |
| drop/truss-scale-corner | diverged | 2 (archive) | simulated time, partial (PH141/142) | 6 | 80.51 / 80.51 | 174.8 | 176.1 / 19.27 | 1.339 | 0 / 18 / 0 | — | — |
| filters/no-collision-insert-after-rest | diverged | 2 | simulated time | 1 | 79.35 / 79.35 | 179.1 | 175.7 / 10.14 | 2.809 | 0 / 0 / 0 | — | — |
| measure-humanoid/ragdoll-recovery | diverged | 2 (archive) | simulated time, partial (PH174/174) | 3 | 74.24 / 74.24 | 180 | 139 / 54.71 | 26.66 | 222 / 48 / 1 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/ragdoll-recovery --takes 21` |
| drop/truss-scale-edge | diverged | 2 (archive) | simulated time, partial (PH141/142) | 6 | 70.79 / 70.79 | 178.3 | 164.6 / 8.241 | 1.322 | 0 / 16 / 0 | — | — |
| measure-humanoid/body-height-scale | diverged | 2 | simulated time | 28 | 69.93 / 69.93 | 2.366 | 162.4 / 1.908 | 107.4 | 178 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/body-height-scale --takes 21` |
| measure-humanoid/climbing-independent-edges | diverged | 2 (archive) | verified 60 Hz | 1 | 69.49 / 69.49 | 0.6791 | 128.5 / 0.4331 | 0 | 294 / 28 / 0 | — | — |
| measure-humanoid/standing-height | diverged | 2 | simulated time, partial (PH119/120) | 2 | 69.09 / 69.09 | 8.041 | 163.4 / 11.61 | 1.418 | 20 / 21 / 0 | — | — |
| events/fall-height | diverged | 2 (archive) | simulated time, partial (PH65/65) | 1 | 67.25 / 67.25 | 0 | 0 / 0 | 0.75 | 0 / 10 / 0 | — | — |
| measure-constraints/pair-collision | diverged | 2 | simulated time | 1 | 63.77 / 63.77 | 0.08299 | 56.2 / 0.006197 | 1.125 | 139 / 0 / 0 | — | — |
| measure-constraints/loaded-winch | diverged | 2 (archive) | simulated time, partial (PH47/48) | 0 | 62.46 / 62.46 | 1.513 | 154.8 / 0.2205 | 0.04782 | 0 / 0 / 0 | — | — |
| measure-constraints/winch-cadence | diverged | 2 (archive) | simulated time, partial (PH128/128) | 0 | 55.31 / 55.31 | 0 | 74.33 / 0 | 4.416 | 0 / 0 / 0 | — | — |
| chaos/mixed-stack | diverged | 2 | simulated time, partial (PH240/240) | 5 | 50.82 / 50.82 | 179.6 | 89.88 / 55.18 | 22.82 | 0 / 29 / 0 | High host load (100% CPU) | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/mixed-stack --takes 21` |
| perf-baseline/client/walk-200 | diverged | 3 | simulated time | 4 | 47.93 / 47.93 | 90.01 | 30.68 / 12.56 | 0.094 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/client/walk-010 | diverged | 3 | simulated time | 2 | 47.92 / 47.92 | 90.01 | 30.68 / 12.36 | 0.07906 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/walk-200 | diverged | 3 | simulated time | 4 | 47.92 / 47.92 | 90.01 | 30.69 / 12.56 | 0.0741 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/client/walk-050 | diverged | 3 | simulated time | 2 | 47.91 / 47.91 | 90.01 | 30.71 / 11.85 | 0.07598 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/walk-050 | diverged | 3 | simulated time, partial (PH179/180) | 3 | 47.65 / 47.65 | 90.01 | 30.71 / 11.85 | 0.08153 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/walk-010 | diverged | 3 | simulated time, partial (PH178/180) | 1 | 47.42 / 47.42 | 90.01 | 30.71 / 11.72 | 0.06672 | 0 / 0 / 0 | High host load (100% CPU) | — |
| measure-contact/client/thin-wall | diverged | 2 (archive) | verified 60 Hz | 1 | 46.08 / 46.08 | 0.4748 | 120 / 0.1153 | 0 | 0 / 0 / 0 | — | — |
| measure-humanoid/slopes-steps | diverged | 2 (archive) | simulated time, partial (PH180/181) | 0 | 45.61 / 45.61 | 91.78 | 72.1 / 12.5 | 0.9447 | 180 / 7 / 0 | — | — |
| perf-baseline/client/vehicle-suspension | diverged | 3 | simulated time | 180 | 44.12 / 44.12 | 3.14 | 30.68 / 1.027 | 41.31 | 0 / 0 / 0 | High host load (100% CPU) | 2 of 3 outcome 1, 1 of 3 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/vehicle-suspension --takes 21` |
| measure-humanoid/traction-inertia | diverged | 2 (archive) | simulated time, partial (PH158/159) | 18 | 39.76 / 39.1 | 80.76 | 160 / 11.57 | 20.5 | 158 / 0 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/traction-inertia --takes 21` |
| measure-humanoid/client/traction-inertia | diverged | 2 | verified 60 Hz | 0 | 39.74 / 39.74 | 80.59 | 160 / 11.71 | 0 | 158 / 0 / 0 | — | — |
| characters/crowd-crossing | diverged | 2 (archive) | simulated time, partial (PH270/270) | 2 | 38.09 / 38.09 | 154.1 | 26.32 / 12.57 | 4.141 | 2 / 4 / 0 | High host load (100% CPU) | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture characters/crowd-crossing --takes 21` |
| drop/cornerwedge-corner-high | diverged | 2 | simulated time | 1 | 37.72 / 37.72 | 115.2 | 70.72 / 4.608 | 6.505 | 0 / 0 / 0 | — | — |
| measure-humanoid/traction-law | diverged | 2 (archive) | simulated time, partial (PH69/69) | 24 | 37 / 37 | 86.87 | 100.4 / 11.37 | 36.52 | 68 / 0 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/traction-law --takes 21` |
| vehicles/sail-cart | diverged | 2 (archive) | simulated time, partial (PH220/220) | 122 | 36.76 / 36.76 | 0.03239 | 22.93 / 0.02195 | 1.305 | 0 / 6 / 0 | High host load (100% CPU) | — |
| measure-humanoid/external-forces | diverged | 2 (archive) | simulated time, partial (PH162/163) | 0 | 36.22 / 36.22 | 90.01 | 88.72 / 18.86 | 0.7795 | 181 / 35 / 0 | — | — |
| measure-humanoid/platforms | diverged | 2 | simulated time | 1 | 35.84 / 35.84 | 132.5 | 63.84 / 17.21 | 1.034 | 188 / 12 / 0 | — | — |
| measure-contact/tower-mass | diverged | 2 (archive) | simulated time, partial (PH300/300) | 32 | 35.45 / 35.45 | 180 | 76.73 / 47.36 | 24.08 | 297 / 0 / 2 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/tower-mass --takes 21` |
| machines/rope-chain | diverged | 2 (archive) | simulated time | 2 | 35.37 / 35.37 | 0 | 29.54 / 0 | 0.0794 | 0 / 0 / 0 | — | — |
| machines/spring-chain | diverged | 2 (archive) | simulated time | 1 | 34.78 / 34.78 | 0 | 32.32 / 0 | 0.02815 | 0 / 0 / 0 | — | — |
| perf/pile-3000 | diverged | 2 | simulated time, partial (PH300/300) | 300 | 33.33 / 33.33 | 171.2 | 96.65 / 29.72 | 0.7752 | 0 / 0 / 0 | High host load (100% CPU) | — |
| measure-humanoid/air-braking | diverged | 2 (archive) | simulated time, partial (PH77/78) | 0 | 33.09 / 33.09 | 179.6 | 64 / 11.45 | 0.5334 | 99 / 20 / 0 | — | — |
| shapes/wedge-on-cylinder | diverged | 2 | simulated time | 66 | 31.72 / 31.72 | 162.1 | 106.3 / 32.68 | 39.87 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture shapes/wedge-on-cylinder --takes 21` |
| machines/spring-marble-hop | diverged | 2 (archive) | simulated time, partial (PH120/120) | 15 | 30.57 / 30.57 | 179.2 | 98.43 / 40.21 | 25.95 | 0 / 8 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture machines/spring-marble-hop --takes 21` |
| measure-constraints/velocity-movers | diverged | 2 (archive) | simulated time | 1 | 30.48 / 30.48 | 179.9 | 16.28 / 4.358 | 0.2105 | 195 / 0 / 0 | — | — |
| measure-humanoid/standing-dimensions | diverged | 2 | simulated time, partial (PH164/165) | 1 | 27.4 / 26.6 | 0.3808 | 50.9 / 0.516 | 0.2604 | 164 / 0 / 0 | — | — |
| perf-baseline/tower-ten-high | diverged | 3 | simulated time, partial (PH320/320) | 320 | 26.85 / 26.69 | 148.9 | 83.76 / 8.584 | 53.53 | 0 / 0 / 0 | High host load (100% CPU) | 2 of 3 toppled, 1 of 3 standing. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/tower-ten-high --takes 21` |
| measure-constraints/springs-and-lengths | diverged | 2 (archive) | simulated time, partial (PH196/196) | 0 | 26.82 / 26.82 | 179.4 | 23.3 / 6.803 | 0.5832 | 195 / 0 / 0 | — | — |
| stacking/ten-cube-drift | diverged | 3 | simulated time, partial (PH320/320) | 320 | 25.68 / 25.68 | 171 | 83.07 / 33.04 | 25.22 | 0 / 0 / 0 | High host load (100% CPU) | 1 of 3 toppled, 2 of 3 standing. Needs more takes. `node tools/physics/run.mjs capture stacking/ten-cube-drift --takes 21` |
| measure-contact/client/incline | diverged | 2 (archive) | verified 60 Hz | 1 | 24.37 / 24.37 | 24.74 | 44.09 / 1.528 | 1.457 | 0 / 0 / 0 | — | — |
| measure-contact/incline | diverged | 2 (archive) | simulated time | 1 | 24.32 / 24.32 | 24.62 | 43.99 / 1.306 | 0.8903 | 0 / 0 / 0 | — | — |
| measure-constraints/rocket-propulsion | diverged | 2 | simulated time | 5 | 24.27 / 24.03 | 62.1 | 32.28 / 1.522 | 6.778 | 195 / 12 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-constraints/rocket-propulsion --takes 21` |
| drop/cylinder-scale-face | diverged | 2 (archive) | simulated time, partial (PH142/142) | 6 | 23.76 / 23.66 | 177.9 | 127.3 / 361.1 | 37.8 | 0 / 44 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/cylinder-scale-face --takes 21` |
| assemblies/pivot-falling-model | diverged | 2 | simulated time | 87 | 23.7 / 0.5072 | 32.5 | 2.453 / 0 | 23.7 | 0 / 0 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture assemblies/pivot-falling-model --takes 21` |
| measure-humanoid/client/wall-oblique | diverged | 2 (archive) | verified 60 Hz | 0 | 21.61 / 21.61 | 91.17 | 16 / 9.859 | 0 | 121 / 38 / 0 | — | — |
| measure-humanoid/wall-oblique | diverged | 2 (archive) | simulated time, partial (PH116/116) | 0 | 21.41 / 21.41 | 91.28 | 16 / 8.812 | 0.2667 | 120 / 42 / 1 | — | — |
| measure-contact/client/tower-mass | diverged | 2 (archive) | verified 60 Hz | 32 | 21.21 / 13.31 | 178 | 85.47 / 59.52 | 32.92 | 299 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/client/tower-mass --takes 21` |
| measure-humanoid/rig-comparison | diverged | 2 | simulated time | 1 | 21.16 / 21.16 | 90 | 56.41 / 12.21 | 0.06667 | 170 / 4 / 0 | — | — |
| measure-humanoid/climbing-seams | diverged | 2 (archive) | simulated time, partial (PH169/170) | 2 | 20.17 / 20.17 | 93.12 | 76.09 / 12.21 | 20.34 | 176 / 99 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/climbing-seams --takes 21` |
| measure-humanoid/floor-footprint | diverged | 2 (archive) | simulated time, partial (PH122/123) | 2 | 19.9 / 19.9 | 179.8 | 73.2 / 18.93 | 5.353 | 122 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/floor-footprint --takes 21` |
| perf/pile-1000 | diverged | 2 | simulated time, partial (PH300/300) | 300 | 19.76 / 19.76 | 179.7 | 80.44 / 16.97 | 1.011 | 0 / 0 / 0 | High host load (100% CPU) | — |
| shapes/cylinder-on-truss | diverged | 2 | simulated time | 1 | 18.65 / 18.65 | 178.8 | 82.25 / 7.481 | 0.189 | 0 / 0 / 0 | — | — |
| measure-constraints/driven-joints | diverged | 2 (archive) | simulated time, partial (PH195/196) | 1 | 18.39 / 18.39 | 180 | 12.65 / 7.004 | 0.4786 | 195 / 0 / 0 | — | — |
| measure-constraints/servo-and-stops | diverged | 2 | simulated time, partial (PH139/140) | 1 | 18.17 / 18.17 | 179.2 | 72.47 / 11.95 | 0.4095 | 139 / 0 / 0 | — | — |
| measure-constraints/legacy-movers | diverged | 2 (archive) | simulated time, partial (PH196/196) | 1 | 17.58 / 17.58 | 179.9 | 45.79 / 8.238 | 0.9842 | 195 / 0 / 0 | — | — |
| measure-humanoid/client/speed-boundaries | diverged | 2 (archive) | verified 60 Hz | 0 | 17.11 / 17.11 | 39.24 | 53.28 / 28.68 | 0 | 59 / 51 / 0 | — | — |
| measure-humanoid/speed-boundaries | diverged | 2 (archive) | simulated time | 3 | 16.84 / 16.84 | 39.31 | 53.28 / 22.15 | 8.001 | 59 / 61 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/speed-boundaries --takes 21` |
| measure-humanoid/jump-gravity | diverged | 2 (archive) | simulated time, partial (PH318/318) | 2 | 16.65 / 2.006 | 0.06955 | 71.98 / 0.01804 | 0.3169 | 335 / 12 / 0 | — | — |
| measure-humanoid/truss-release | diverged | 2 (archive) | simulated time, partial (PH188/188) | 1 | 16.55 / 13.43 | 129 | 70.25 / 7.996 | 15.19 | 210 / 180 / 19 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/truss-release --takes 21` |
| measure-constraints/joint-axes | diverged | 2 (archive) | simulated time, partial (PH196/196) | 1 | 16.49 / 16.49 | 179.9 | 12.05 / 6.947 | 0.5849 | 195 / 0 / 0 | — | — |
| measure-humanoid/speed-events | diverged | 2 (archive) | simulated time, partial (PH73/74) | 0 | 16.4 / 16.4 | 0.06084 | 48.78 / 0.0124 | 0.5908 | 488 / 271 / 5 | — | — |
| shapes/cylinder-on-ball | diverged | 2 | simulated time | 1 | 16.09 / 16.09 | 129.6 | 74.48 / 15.78 | 2.272 | 0 / 0 / 0 | — | — |
| measure-humanoid/client/speed-events | diverged | 2 (archive) | verified 60 Hz | 0 | 15.88 / 15.81 | 0.06084 | 51.81 / 0.0124 | 0 | 492 / 253 / 2 | — | — |
| shapes/cornerwedge-on-cylinder | diverged | 2 | simulated time, partial (PH65/66) | 65 | 15.87 / 15.87 | 178.8 | 71.58 / 24.5 | 12.22 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture shapes/cornerwedge-on-cylinder --takes 21` |
| friction/ramp-threshold-high | diverged | 2 | simulated time | 1 | 15.81 / 15.81 | 51.41 | 20.86 / 3.47 | 0.6965 | 0 / 0 / 0 | — | — |
| measure-constraints/alignment | diverged | 2 (archive) | simulated time, partial (PH195/196) | 0 | 15.4 / 15.4 | 156.3 | 22.04 / 4.167 | 0.25 | 195 / 0 / 0 | — | — |
| measure-contact/overlap-exit | diverged | 2 (archive) | simulated time, partial (PH31/32) | 1 | 14.56 / 14.56 | 175.8 | 0 / 0 | 1.922 | 0 / 0 / 0 | — | — |
| measure-contact/client/overlap-exit | diverged | 2 (archive) | verified 60 Hz | 1 | 14.56 / 14.56 | 179.3 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| perf-baseline/blast-500 | diverged | 3 | simulated time | 150 | 13.59 / 13.59 | 176.4 | 36.48 / 30.09 | 10.79 | 0 / 0 / 0 | High host load (100% CPU) | 1 of 3 outcome 1, 1 of 3 outcome 2, 1 of 3 outcome 3. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/blast-500 --takes 21` |
| measure-humanoid/seats | diverged | 2 | simulated time, partial (PH144/145) | 2 | 13.41 / 7.504 | 98.1 | 52.46 / 37.72 | 4.562 | 172 / 104 / 8 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/seats --takes 21` |
| measure-constraints/animation-joint | diverged | 2 (archive) | simulated time, partial (PH155/156) | 2 | 12.78 / 12.78 | 179.8 | 52.71 / 73.07 | 2.446 | 154 / 0 / 1 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-constraints/animation-joint --takes 21` |
| events/pair-filter | diverged | 2 (archive) | simulated time, partial (PH20/20) | 5 | 12.54 / 12.54 | 0 | 44.96 / 0 | 0.225 | 0 / 14 / 0 | — | — |
| measure-constraints/joint-membership | diverged | 2 (archive) | simulated time, partial (PH96/96) | 1 | 12.06 / 12.06 | 126.7 | 25.83 / 5.74 | 1.223 | 94 / 0 / 1 | — | — |
| measure-humanoid/dead-speed-reentry | diverged | 2 (archive) | simulated time | 0 | 11.74 / 11.74 | 118.7 | 27.67 / 12.21 | 0.1574 | 92 / 35 / 27 | — | — |
| measure-contact/drop-shapes | diverged | 2 (archive) | simulated time, partial (PH239/240) | 239 | 10.87 / 10.87 | 179.7 | 99.92 / 120.5 | 13.77 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/drop-shapes --takes 21` |
| measure-constraints/applied-forces | diverged | 2 (archive) | simulated time | 1 | 10.69 / 10.69 | 178.7 | 6 / 8.245 | 0.5499 | 195 / 0 / 0 | — | — |
| measure-humanoid/client/yaw-cadence | diverged | 2 (archive) | verified 60 Hz | 0 | 10.51 / 10.51 | 176.6 | 16.01 / 22.74 | 0 | 40 / 0 / 0 | — | — |
| measure-humanoid/yaw-cadence | diverged | 2 (archive) | simulated time | 0 | 10.51 / 10.51 | 176.7 | 16.01 / 22.87 | 0.12 | 40 / 0 / 0 | — | — |
| measure-contact/client/drop-shapes | diverged | 2 (archive) | verified 60 Hz | 8 | 9.469 / 9.469 | 179.9 | 99.11 / 444.4 | 0 | 0 / 0 / 0 | — | — |
| drop/block-corner-high | diverged | 2 | simulated time | 2 | 9.16 / 9.16 | 28.43 | 159.8 / 5.971 | 6.282 | 0 / 0 / 0 | — | — |
| shapes/block-on-cylinder | diverged | 2 | simulated time | 1 | 9.08 / 9.08 | 122.4 | 74.97 / 16.23 | 0.006813 | 0 / 0 / 0 | — | — |
| shapes/truss-on-cylinder | diverged | 2 | simulated time | 1 | 9.08 / 9.08 | 122.4 | 60.16 / 16.23 | 0.7104 | 0 / 0 / 0 | — | — |
| assemblies/teleport-tip | diverged | 2 | simulated time | 5 | 8.975 / 0.4805 | 12.78 | 2.18 / 0 | 8.975 | 0 / 0 / 0 | — | — |
| measure-humanoid/client/upright-diagonal | diverged | 2 (archive) | verified 60 Hz | 0 | 8.318 / 4.607 | 146.8 | 55.59 / 136.3 | 0 | 109 / 68 / 4 | — | — |
| stacking/settled-tower-side-impulse | diverged | 2 (archive) | simulated time | 156 | 8.245 / 8.242 | 180 | 61.26 / 28.12 | 7.235 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture stacking/settled-tower-side-impulse --takes 21` |
| bounce/materials-leather | diverged | 2 | simulated time | 1 | 8.187 / 6.985 | 0 | 124.9 / 0 | 1.688 | 0 / 0 / 0 | — | — |
| chaos/funnel-pour | diverged | 2 | simulated time, partial (PH310/310) | 24 | 7.916 / 7.916 | 179.9 | 84.29 / 57.53 | 5.709 | 0 / 836 / 0 | High host load (100% CPU) | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/funnel-pour --takes 21` |
| games/cargo-separation | diverged | 2 | simulated time, partial (PH88/88) | 25 | 7.593 / 6.579 | 179.9 | 98.02 / 83.32 | 4.93 | 0 / 12 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/cargo-separation --takes 21` |
| drop/wedge-edge-high | diverged | 2 | simulated time | 1 | 7.473 / 7.473 | 52.95 | 196.4 / 11.51 | 2.899 | 0 / 0 / 0 | — | — |
| games/late-entry-bell | diverged | 2 (archive) | verified 60 Hz | 41 | 7.392 / 7.264 | 0.7662 | 52.32 / 0.04764 | 0 | 0 / 10 / 0 | — | — |
| shapes/cylinder-on-cylinder | diverged | 2 | simulated time | 1 | 7.132 / 7.132 | 173.3 | 75.13 / 19.26 | 0.605 | 0 / 0 / 0 | — | — |
| shapes/cylinder-cap-plate | diverged | 2 | simulated time, partial (PH99/100) | 20 | 6.611 / 6.611 | 75.9 | 86.38 / 12.01 | 0.2071 | 0 / 0 / 0 | — | — |
| measure-humanoid/height-down | diverged | 2 | simulated time, partial (PH91/92) | 0 | 6.056 / 6.056 | 0.9597 | 36.74 / 1.235 | 0.3108 | 111 / 9 / 0 | — | — |
| measure-humanoid/client/standing-onset | diverged | 2 | verified 60 Hz | 0 | 6.005 / 6.005 | 0.06268 | 87.32 / 0.01243 | 0 | 203 / 0 / 0 | — | — |
| measure-humanoid/standing-onset | diverged | 2 (archive) | simulated time | 0 | 6.005 / 6.005 | 0.06268 | 87.32 / 0.01243 | 0.274 | 203 / 0 / 0 | — | — |
| measure-contact/client/rebound-height | diverged | 2 (archive) | verified 60 Hz | 145 | 5.764 / 5.764 | 0 | 217.7 / 0 | 3.27 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/client/rebound-height --takes 21` |
| assemblies/compound-weld | diverged | 2 | simulated time, partial (PH125/126) | 125 | 5.67 / 4.894 | 178.5 | 34.83 / 14.63 | 4.117 | 0 / 0 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture assemblies/compound-weld --takes 21` |
| friction/breakaway-one-percent | diverged | 2 | simulated time, partial (PH93/94) | 1 | 5.669 / 5.669 | 0.02441 | 7.321 / 0.001005 | 0.009966 | 0 / 0 / 0 | — | — |
| chaos/welded-clusters | diverged | 2 | simulated time, partial (PH215/215) | 19 | 5.632 / 5.629 | 128.4 | 57.97 / 53.65 | 3.173 | 0 / 19 / 0 | High host load (100% CPU) | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/welded-clusters --takes 21` |
| core-review/world-roots-client | diverged | 2 | verified 60 Hz | 1 | 5.625 / 5.625 | 0 | 16 / 0 | 0 | 0 / 0 / 0 | — | — |
| bounce/custom-elastic | diverged | 2 | simulated time, partial (PH102/103) | 3 | 5.485 / 3.923 | 0 | 129.9 / 0 | 1.06 | 0 / 0 / 0 | — | — |
| bounce/weights-floor-zero | diverged | 2 | simulated time, partial (PH94/95) | 8 | 5.377 / 5.377 | 0 | 124.4 / 0 | 1.176 | 0 / 0 / 0 | — | — |
| core-review/world-roots-server | diverged | 2 | simulated time, partial (PH39/40) | 1 | 5.358 / 5.358 | 0 | 15.6 / 0 | 0.09695 | 0 / 0 / 0 | — | — |
| measure-humanoid/death-collision | diverged | 2 (archive) | simulated time, partial (PH55/56) | 4 | 5.169 / 3.222 | 1.868 | 26.16 / 1.042 | 8.747 | 279 / 122 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/death-collision --takes 21` |
| events/explosion-pulse | diverged | 2 | simulated time, partial (PH7/8) | 3 | 5.14 / 5.14 | 165.6 | 82.24 / 213.4 | 0.3427 | 0 / 32 / 0 | — | — |
| measure-constraints/control-edge-cases | diverged | 2 (archive) | simulated time, partial (PH156/156) | 0 | 5.073 / 5.073 | 179.4 | 4 / 6.958 | 0.5222 | 155 / 0 / 0 | — | — |
| drop/cylinder-corner-high | diverged | 2 (archive) | simulated time | 1 | 5.02 / 5.02 | 10.86 | 206 / 4.548 | 3.03 | 0 / 0 / 0 | — | — |
| drop/ball-edge-low | diverged | 2 | simulated time | 2 | 4.984 / 4.984 | 125.4 | 35.91 / 3.704 | 2.46 | 0 / 0 / 0 | — | — |
| gravity/weld-massless | diverged | 2 | simulated time | 7 | 4.841 / 0.4675 | 46.73 | 2.453 / 0.1215 | 3.989 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-edge-high | diverged | 2 | simulated time | 1 | 4.762 / 4.762 | 152.7 | 170.2 / 20.47 | 4.969 | 0 / 0 / 0 | — | — |
| machines/part-fit-preview | diverged | 2 | verified 60 Hz | 1 | 4.689 / 4.006 | 89.93 | 55.59 / 10.93 | 0 | 0 / 10 / 0 | — | — |
| bounce/weights-body-dominant | diverged | 2 (archive) | simulated time, partial (PH94/95) | 94 | 4.349 / 4.349 | 0 | 126.7 / 0 | 2.732 | 0 / 0 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture bounce/weights-body-dominant --takes 21` |
| measure-constraints/axis-and-defaults | diverged | 2 (archive) | simulated time, partial (PH128/128) | 0 | 4.285 / 4.285 | 180 | 2.006 / 906.8 | 0.15 | 127 / 0 / 0 | — | — |
| measure-contact/rebound-height | diverged | 2 (archive) | simulated time | 1 | 4.256 / 4.256 | 0 | 223 / 0 | 1.527 | 0 / 0 / 0 | — | — |
| perf-baseline/client/blast-500 | diverged | 3 | simulated time | 150 | 4.047 / 4.047 | 119.3 | 19.6 / 14.06 | 4.025 | 0 / 0 / 0 | High host load (100% CPU) | 2 of 3 outcome 1, 1 of 3 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/blast-500 --takes 21` |
| shapes/cornerwedge-on-ball | diverged | 2 | simulated time | 1 | 4.008 / 2.884 | 167.2 | 62.9 / 38.98 | 0.1163 | 0 / 0 / 0 | — | — |
| measure-constraints/chain-start-free | diverged | 2 (archive) | simulated time | 1 | 4 / 4 | 27.51 | 38.44 / 4.982 | 0.01517 | 0 / 0 / 0 | — | — |
| measure-constraints/client/chain-start-free | diverged | 2 (archive) | verified 60 Hz | 1 | 4 / 4 | 27.52 | 38.45 / 5.018 | 0 | 0 / 0 / 0 | — | — |
| measure-constraints/chain-start-collidable | diverged | 2 (archive) | simulated time | 1 | 4 / 4 | 27.53 | 38.44 / 4.804 | 0.02913 | 0 / 0 / 0 | — | — |
| chaos/settling-shelves | diverged | 2 | simulated time, partial (PH230/230) | 3 | 3.964 / 3.942 | 120.7 | 75.47 / 33.58 | 6.819 | 0 / 41 / 0 | High host load (100% CPU) | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/settling-shelves --takes 21` |
| assemblies/reroot-priority | diverged | 2 | simulated time, partial (PH84/85) | 1 | 3.714 / 3.431 | 2.809 | 3.863 / 0.001874 | 1.936 | 0 / 0 / 0 | — | — |
| measure-humanoid/client/death-collision | diverged | 2 (archive) | verified 60 Hz | 0 | 3.542 / 3.542 | 18.9 | 26.16 / 0.8532 | 0 | 279 / 122 / 0 | — | — |
| perf-baseline/bowl-100 | diverged | 3 | simulated time | 180 | 3.462 / 3.462 | 168.7 | 14.86 / 20.21 | 4.422 | 0 / 0 / 0 | High host load (100% CPU) | 2 of 3 outcome 1, 1 of 3 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/bowl-100 --takes 21` |
| measure-humanoid/impulse-transfer | diverged | 2 (archive) | simulated time, partial (PH137/137) | 0 | 3.395 / 3.395 | 3.19 | 26.16 / 1.743 | 0.5423 | 134 / 0 / 2 | — | — |
| measure-humanoid/client/upright-response | diverged | 2 (archive) | verified 60 Hz | 0 | 3.275 / 2.916 | 177.2 | 31.59 / 39.06 | 0 | 125 / 0 / 0 | — | — |
| measure-humanoid/r15-scaling-layout | diverged | 2 | simulated time, partial (PH37/38) | 1 | 3.26 / 3.242 | 0.2123 | 32.89 / 0.02148 | 3.488 | 36 / 0 / 1 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/r15-scaling-layout --takes 21` |
| characters/tethered-prop-preview | diverged | 2 | verified 60 Hz | 14 | 3.233 / 2.808 | 0.00001443 | 45.87 / 0 | 0 | 1 / 1 / 0 | — | — |
| measure-humanoid/upright-response | diverged | 2 (archive) | simulated time, partial (PH106/106) | 0 | 3.223 / 2.929 | 177.1 | 31.59 / 35.5 | 1.029 | 124 / 0 / 1 | — | — |
| drop/ball-edge-high | diverged | 2 | simulated time | 7 | 3.076 / 2.485 | 15.01 | 48.6 / 2.144 | 2.771 | 0 / 0 / 0 | — | — |
| measure-contact/step-reversal | diverged | 2 | simulated time | 1 | 3.07 / 1.976 | 177.9 | 4.921 / 15.71 | 2.9 | 0 / 0 / 0 | — | — |
| gravity/spin-principal | diverged | 2 | simulated time, partial (PH77/78) | 1 | 3.028 / 2.016 | 7.118 | 2.453 / 0.009681 | 1.908 | 0 / 0 / 0 | — | — |
| drop/ball-corner-high | diverged | 2 | simulated time | 1 | 3.018 / 3.018 | 6.468 | 46.79 / 0.9347 | 14.49 | 0 / 0 / 0 | — | — |
| movers/legacy-default-gains | diverged | 2 | simulated time | 1 | 3 / 1 | 0 | 82.5 / 0 | 0.4558 | 0 / 0 / 0 | — | — |
| measure-constraints/alignment-gains | diverged | 2 | simulated time, partial (PH111/112) | 1 | 3 / 3 | 47.73 | 198.5 / 70 | 1.639 | 111 / 0 / 0 | — | — |
| measure-contact/step-birth | diverged | 2 | simulated time, partial (PH75/75) | 1 | 2.975 / 2.04 | 0.2127 | 166.1 / 1.031 | 2.697 | 74 / 0 / 0 | — | — |
| perf-baseline/vehicle-suspension | diverged | 3 | simulated time, partial (PH156/180) | 156 | 2.945 / 2.945 | 3.2 | 28.48 / 1.074 | 8.866 | 0 / 0 / 0 | High host load (100% CPU) | 1 of 3 outcome 1, 2 of 3 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/vehicle-suspension --takes 21` |
| measure-contact/client/step-birth | diverged | 2 (archive) | verified 60 Hz | 15 | 2.912 / 0.01964 | 0.1165 | 208.4 / 0.07953 | 0 | 74 / 0 / 0 | — | — |
| perf/dominoes-500 | diverged | 2 | simulated time, partial (PH899/900) | 300 | 2.822 / 0.3136 | 89.56 | 27.39 / 14.55 | 2.807 | 0 / 0 / 0 | High host load (100% CPU) | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture perf/dominoes-500 --takes 21` |
| movers/loaded-platform | diverged | 2 | simulated time | 1 | 2.816 / 2.816 | 0 | 3.294 / 0 | 0.03719 | 0 / 0 / 0 | — | — |
| perf/bowl-200 | diverged | 2 | simulated time, partial (PH299/300) | 60 | 2.629 / 1.724 | 179.7 | 93.61 / 65.78 | 28.46 | 0 / 0 / 0 | High host load (100% CPU) | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf/bowl-200 --takes 21` |
| drop/ball-corner-low | diverged | 2 | simulated time, partial (PH77/78) | 1 | 2.618 / 2.618 | 73.96 | 13.3 / 1.47 | 2.169 | 0 / 0 / 0 | — | — |
| movers/attachment-axes | diverged | 2 | simulated time | 1 | 2.584 / 2.584 | 102.1 | 4.243 / 2.608 | 0.04125 | 0 / 0 / 0 | — | — |
| shapes/wedge-on-ball | diverged | 2 | simulated time | 66 | 2.578 / 1.046 | 179.9 | 13.78 / 10.89 | 7.934 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture shapes/wedge-on-ball --takes 21` |
| perf-baseline/bowl-1000 | diverged | 3 | simulated time | 180 | 2.57 / 2.409 | 97.92 | 35.55 / 29.2 | 3.167 | 0 / 0 / 0 | High host load (100% CPU) | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/bowl-1000 --takes 21` |
| events/touch-impact | diverged | 2 (archive) | simulated time, partial (PH12/12) | 1 | 2.518 / 0.2388 | 0.5014 | 15.9 / 0.0423 | 2.509 | 0 / 31 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture events/touch-impact --takes 21` |
| measure-constraints/slack-winch | diverged | 2 | simulated time, partial (PH180/180) | 0 | 2.503 / 2.503 | 0 | 2 / 0 | 1.516 | 178 / 0 / 1 | — | — |
| sleep/remove-support | diverged | 2 | simulated time, partial (PH335/336) | 1 | 2.459 / 2.459 | 0.009298 | 5.309 / 0.004362 | 1.732 | 0 / 0 / 0 | — | — |
| measure-constraints/rod-cones | diverged | 2 (archive) | simulated time, partial (PH32/32) | 5 | 2.444 / 2.444 | 41.19 | 4.356 / 2.39 | 0.544 | 0 / 0 / 0 | — | — |
| rolling/slip-to-roll | diverged | 2 | simulated time | 1 | 2.382 / 2.382 | 121.5 | 2.038 / 2.009 | 0.1415 | 0 / 0 / 0 | — | — |
| drop/ball-flat-high | diverged | 2 | simulated time, partial (PH129/130) | 1 | 2.362 / 0.01344 | 0 | 197.9 / 0 | 2.782 | 0 / 0 / 0 | — | — |
| shapes/ball-on-ball | diverged | 2 | simulated time | 1 | 2.353 / 2.353 | 31.77 | 75.06 / 7.561 | 0 | 0 / 0 / 0 | — | — |
| rolling/cylinder-slope-steep | diverged | 2 | simulated time, partial (PH84/85) | 2 | 2.185 / 2.185 | 56.34 | 4.052 / 3.225 | 0.9362 | 0 / 0 / 0 | — | — |
| shapes/cylinder-on-wedge | diverged | 2 | simulated time | 66 | 2.181 / 2.181 | 96.1 | 75.15 / 8.322 | 3.05 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture shapes/cylinder-on-wedge --takes 21` |
| rolling/cylinder-slope-short-edge | diverged | 2 | simulated time, partial (PH131/132) | 2 | 2.008 / 0.2347 | 15.99 | 2.155 / 1.752 | 3.397 | 0 / 0 / 0 | — | — |
| measure-humanoid/client/awake-state-machine | diverged | 2 (archive) | verified 60 Hz | 0 | 2.006 / 2.006 | 0.09158 | 46.73 / 0.01553 | 0 | 786 / 0 / 0 | — | — |
| measure-humanoid/awake-state-machine | diverged | 2 (archive) | simulated time, partial (PH785/786) | 0 | 2.006 / 2.006 | 0.0895 | 43.54 / 0.01413 | 0.07834 | 786 / 0 / 0 | — | — |
| assemblies/teleport-root | diverged | 2 | simulated time | 1 | 1.965 / 1.965 | 6.401e-7 | 2.453 / 0 | 1.257 | 0 / 0 / 0 | — | — |
| measure-contact/client/step-reversal | diverged | 2 (archive) | verified 60 Hz | 1 | 1.929 / 0.8644 | 120.3 | 369.2 / 5.744 | 0 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-flat-high | diverged | 2 | simulated time, partial (PH129/130) | 45 | 1.909 / 0.04167 | 0.06503 | 197.1 / 0.05894 | 1.797 | 0 / 0 / 0 | — | — |
| drop/block-scale-face | diverged | 2 | simulated time, partial (PH141/142) | 1 | 1.869 / 0.4881 | 115.4 | 197.2 / 37.62 | 1.422 | 0 / 14 / 0 | — | — |
| drop/ball-scale-face | diverged | 2 | simulated time | 5 | 1.862 / 0.0269 | 0 | 197.1 / 0 | 1.839 | 0 / 17 / 0 | — | — |
| drop/cylinder-flat-high | diverged | 2 | simulated time, partial (PH129/130) | 1 | 1.839 / 1.022 | 0.4264 | 71.48 / 0.1195 | 1.798 | 0 / 0 / 0 | — | — |
| drop/truss-flat-high | diverged | 2 | simulated time | 1 | 1.839 / 1.249 | 2.359 | 70.77 / 0.1843 | 1.58 | 0 / 0 / 0 | — | — |
| drop/truss-edge-high | diverged | 2 | simulated time | 130 | 1.804 / 1.801 | 179.9 | 181 / 24.74 | 49.91 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/truss-edge-high --takes 21` |
| gravity/weld-off-centre | diverged | 2 | simulated time | 3 | 1.767 / 1.088 | 3.066 | 6.702 / 0.8019 | 0.7962 | 0 / 0 / 0 | — | — |
| drop/block-flat-high | diverged | 2 | simulated time, partial (PH129/130) | 1 | 1.758 / 0.07211 | 0.02759 | 97.55 / 0.01869 | 1.59 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-scale-face | diverged | 2 (archive) | simulated time | 6 | 1.745 / 0.2139 | 25.98 | 197.1 / 33.55 | 1.819 | 0 / 13 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/cornerwedge-scale-face --takes 21` |
| perf-baseline/client/tower-ten-high | diverged | 3 | simulated time, partial (PH320/320) | 320 | 1.701 / 1.693 | 7.541 | 11.02 / 0.3315 | 1.417 | 0 / 0 / 0 | High host load (100% CPU) | — |
| gravity/velocity-before-parent | diverged | 2 | simulated time | 1 | 1.642 / 0.1907 | 11.43 | 2.453 / 0.4596 | 1.515 | 0 / 0 / 0 | — | — |
| measure-contact/step-flight | diverged | 2 | simulated time | 1 | 1.635 / 0.01755 | 0.2111 | 27.45 / 0.01844 | 1.666 | 107 / 0 / 0 | — | — |
| filters/groups-pass | diverged | 2 | simulated time, partial (PH84/85) | 1 | 1.591 / 1.591 | 0 | 2.453 / 0 | 0.6643 | 0 / 0 / 0 | — | — |
| perf-baseline/client/bowl-100 | diverged | 3 | simulated time | 180 | 1.584 / 0.1809 | 126.4 | 24.67 / 18.75 | 1.887 | 0 / 0 / 0 | High host load (100% CPU) | — |
| kinematic/descending-floor | diverged | 2 | simulated time | 1 | 1.555 / 0.04007 | 0.4677 | 46.4 / 0.03294 | 1.217 | 0 / 0 / 0 | — | — |
| measure-contact/rebound-grid | diverged | 2 | simulated time | 4 | 1.538 / 1.538 | 0 | 0.0000039 / 0 | 1.723 | 0 / 0 / 0 | — | — |
| rolling/ball-slope-steep | diverged | 2 | simulated time | 2 | 1.51 / 0.6292 | 41.03 | 0.8745 / 0.3983 | 0.9241 | 0 / 0 / 0 | — | — |
| bounce/ball-on-ball-glancing | diverged | 2 | simulated time, partial (PH64/65) | 7 | 1.504 / 1.504 | 37.46 | 11.07 / 2.906 | 1.549 | 0 / 0 / 0 | — | — |
| gravity/upward-speed-bands | diverged | 2 | simulated time, partial (PH99/100) | 1 | 1.478 / 0.5039 | 0 | 2.453 / 0 | 1.467 | 0 / 0 / 0 | — | — |
| gravity/velocity-after-parent | diverged | 2 | simulated time | 1 | 1.455 / 0.1907 | 11.43 | 2.289 / 0.4596 | 0.9622 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-corner-low | diverged | 2 | simulated time, partial (PH77/78) | 1 | 1.445 / 1.445 | 5.994 | 10.15 / 6.555 | 0.3504 | 0 / 0 / 0 | — | — |
| perf-baseline/client/bowl-1000 | diverged | 3 | simulated time | 180 | 1.415 / 1.409 | 84.01 | 48.55 / 23.49 | 2.361 | 0 / 0 / 0 | High host load (100% CPU) | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/bowl-1000 --takes 21` |
| measure-contact/client/rolling-spin | diverged | 2 (archive) | verified 60 Hz | 180 | 1.412 / 1.412 | 24.14 | 3.591 / 3.434 | 2.734 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/client/rolling-spin --takes 21` |
| gravity/thrown-apex | diverged | 2 | simulated time, partial (PH77/78) | 4 | 1.343 / 0.6131 | 0 | 2.453 / 0 | 0.888 | 0 / 0 / 0 | — | — |
| measure-contact/rebound-threshold | diverged | 2 | simulated time | 1 | 1.332 / 0.6255 | 0 | 127.9 / 0 | 1.971 | 0 / 0 / 0 | — | — |
| measure-contact/rebound-cutoff | diverged | 2 | simulated time | 1 | 1.304 / 1.198 | 0 | 0.2877 / 0 | 1.703 | 0 / 0 / 0 | — | — |
| rolling/cylinder-axis-downhill | diverged | 2 | simulated time, partial (PH104/105) | 1 | 1.272 / 1.179 | 179.8 | 4.642 / 9.146 | 0.4936 | 0 / 0 / 0 | — | — |
| measure-contact/rolling-spin | diverged | 2 (archive) | simulated time | 180 | 1.224 / 1.224 | 21.48 | 3.279 / 4.262 | 2.567 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/rolling-spin --takes 21` |
| rolling/ball-slope-short-edge | diverged | 2 | simulated time, partial (PH131/132) | 2 | 1.221 / 0.6402 | 28.64 | 3.884 / 0.3954 | 2.67 | 0 / 0 / 0 | — | — |
| drop/block-corner-low | diverged | 2 | simulated time | 5 | 1.221 / 1.214 | 6.762 | 21.93 / 7.369 | 0.1845 | 0 / 0 / 0 | — | — |
| shapes/cornerwedge-empty-half | diverged | 2 | simulated time | 15 | 1.197 / 1.197 | 142 | 1.635 / 2.506 | 0.5477 | 0 / 0 / 0 | — | — |
| shapes/cylinder-rim-plate | diverged | 2 | simulated time, partial (PH99/100) | 1 | 1.177 / 0.4047 | 16.75 | 44.36 / 7.849 | 0.6564 | 0 / 0 / 0 | — | — |
| bounce/weights-equal | diverged | 2 | simulated time | 1 | 1.167 / 0.008386 | 0 | 67 / 0 | 1.506 | 0 / 0 / 0 | — | — |
| measure-contact/client/step-flight | diverged | 2 (archive) | verified 60 Hz | 1 | 1.161 / 0.09781 | 0.2998 | 137.3 / 0.01916 | 0 | 107 / 0 / 0 | — | — |
| measure-contact/client/step-stall | diverged | 2 | verified 60 Hz | 6 | 1.149 / 1.149 | 0 | 2.058 / 0 | 0 | 31 / 0 / 0 | — | — |
| seed/ball-drop | diverged | 2 | simulated time | 1 | 1.132 / 0.01207 | 0 | 50.81 / 0 | 0.5041 | 0 / 11 / 0 | High host load (100% CPU) | — |
| shapes/ball-on-cylinder | diverged | 2 | simulated time | 1 | 1.122 / 1.122 | 34.06 | 75.13 / 6.437 | 0.2291 | 0 / 0 / 0 | — | — |
| assemblies/release-anchored-tip | diverged | 2 | simulated time | 24 | 1.11 / 0.4257 | 0 | 2.453 / 0 | 0.7971 | 0 / 0 / 0 | — | — |
| stacking/offset-three | diverged | 2 (archive) | simulated time, partial (PH174/174) | 174 | 1.102 / 1.099 | 10.36 | 13.15 / 4.473 | 0.3228 | 0 / 0 / 0 | — | — |
| gravity/impulse-position-centre | diverged | 2 | simulated time, partial (PH67/68) | 23 | 1.097 / 0.3951 | 0 | 2.453 / 0 | 1.843 | 0 / 0 / 0 | — | — |
| measure-contact/client/rebound-cutoff | diverged | 2 | verified 60 Hz | 1 | 1.065 / 1.065 | 0 | 0.2877 / 0 | 1.464 | 0 / 0 / 0 | — | — |
| measure-contact/step-stall | diverged | 2 (archive) | simulated time, partial (PH32/32) | 1 | 1.061 / 0.6995 | 0 | 2.058 / 0 | 1.23 | 31 / 0 / 0 | — | — |
| rolling/cylinder-floor | diverged | 2 | simulated time | 1 | 1.055 / 0.8786 | 31.31 | 1.586 / 1.755 | 0.347 | 0 / 0 / 0 | — | — |
| bounce/weights-floor-dominant | diverged | 2 | simulated time | 1 | 1.052 / 0.002051 | 0 | 81.38 / 0 | 0.9401 | 0 / 0 / 0 | — | — |
| shapes/wedge-empty-half | diverged | 2 | simulated time, partial (PH76/77) | 12 | 1.042 / 1.042 | 147.2 | 1.635 / 2.663 | 1.246 | 0 / 0 / 0 | — | — |
| shapes/cylinder-on-cornerwedge | diverged | 2 | simulated time | 1 | 1.038 / 0.3719 | 42.46 | 75.15 / 9.455 | 1.49 | 0 / 0 / 0 | — | — |
| shapes/cylinder-on-block | diverged | 2 | simulated time | 1 | 1.038 / 0.4184 | 42.54 | 75.15 / 9.172 | 0.08364 | 0 / 0 / 0 | — | — |
| limits/destroy-height-assembly | diverged | 2 | simulated time, partial (PH54/55) | 1 | 1.022 / — | 0 | 2.453 / 0 | 1.012 | 0 / 2 / 0 | — | — |
| bounce/materials-plastic | diverged | 2 | simulated time | 1 | 1.017 / 0.02484 | 0 | 49.37 / 0 | 0.31 | 0 / 0 / 0 | — | — |
| shapes/block-on-ball | diverged | 2 | simulated time | 2 | 0.9896 / 0.9896 | 34.89 | 74.34 / 9.612 | 0 | 0 / 0 / 0 | — | — |
| shapes/truss-on-ball | diverged | 2 | simulated time | 2 | 0.9896 / 0.9896 | 34.89 | 55.46 / 9.384 | 0.5284 | 0 / 0 / 0 | — | — |
| shapes/block-on-truss | diverged | 2 | simulated time | 1 | 0.9804 / 0.01286 | 0.4635 | 75.15 / 0.03225 | 0.0002291 | 0 / 0 / 0 | — | — |
| shapes/truss-on-truss | diverged | 2 | simulated time | 1 | 0.9804 / 0.01286 | 0.4635 | 75.15 / 0.03225 | 1.036 | 0 / 0 / 0 | — | — |
| shapes/block-on-cornerwedge | diverged | 2 | simulated time | 1 | 0.978 / 0.01256 | 0.659 | 75.15 / 0.8013 | 0.0634 | 0 / 0 / 0 | — | — |
| shapes/truss-on-cornerwedge | diverged | 2 | simulated time | 1 | 0.978 / 0.01256 | 0.659 | 75.15 / 0.8013 | 0.1999 | 0 / 0 / 0 | — | — |
| shapes/truss-on-wedge | diverged | 2 | simulated time | 1 | 0.978 / 0.01256 | 0.659 | 75.15 / 0.8013 | 1.036 | 0 / 0 / 0 | — | — |
| shapes/block-on-block | diverged | 2 | simulated time | 1 | 0.978 / 0.01668 | 0.4942 | 75.15 / 0.03103 | 0 | 0 / 0 / 0 | — | — |
| shapes/wedge-on-cornerwedge | diverged | 2 | simulated time | 1 | 0.9755 / 0.009236 | 0.9949 | 75.15 / 1.031 | 0.2483 | 0 / 0 / 0 | — | — |
| shapes/wedge-on-block | diverged | 2 | simulated time | 1 | 0.9752 / 0.01171 | 0.5442 | 75.15 / 0.02911 | 0.2483 | 0 / 0 / 0 | — | — |
| shapes/cornerwedge-on-truss | diverged | 2 | simulated time | 1 | 0.9692 / 0.02076 | 0.5984 | 75.15 / 0.03071 | 0.06328 | 0 / 0 / 0 | — | — |
| shapes/cornerwedge-on-wedge | diverged | 2 | simulated time | 1 | 0.9683 / 0.009499 | 1.181 | 75.15 / 1.21 | 0.1272 | 0 / 0 / 0 | — | — |
| shapes/cornerwedge-on-block | diverged | 2 | simulated time | 1 | 0.9683 / 0.009497 | 1.181 | 75.15 / 1.21 | 0.06753 | 0 / 0 / 0 | — | — |
| shapes/ball-on-truss | diverged | 2 | simulated time | 2 | 0.9532 / 0.06434 | 1.255 | 75.15 / 0.5476 | 0.04319 | 0 / 0 / 0 | — | — |
| shapes/ball-on-cornerwedge | diverged | 2 | simulated time | 2 | 0.9532 / 0.06434 | 1.255 | 75.15 / 0.5476 | 0 | 0 / 0 / 0 | — | — |
| shapes/ball-on-wedge | diverged | 2 | simulated time | 2 | 0.9532 / 0.06434 | 1.255 | 75.15 / 0.5476 | 0 | 0 / 0 / 0 | — | — |
| shapes/ball-on-block | diverged | 2 | simulated time | 2 | 0.9532 / 0.06434 | 1.255 | 75.15 / 0.5476 | 0.05063 | 0 / 0 / 0 | — | — |
| bounce/materials-salt | diverged | 2 (archive) | simulated time | 1 | 0.9401 / 0.02484 | 0 | 18.03 / 0 | 0.8788 | 0 / 0 / 0 | — | — |
| bounce/weights-both-zero | diverged | 2 | simulated time | 2 | 0.9401 / 0.00005239 | 0 | 2.453 / 0 | 0.8993 | 0 / 0 / 0 | — | — |
| rolling/cylinder-slope-shallow | diverged | 2 | simulated time | 1 | 0.9223 / 0.9223 | 28.41 | 2.749 / 1.037 | 0.1547 | 0 / 0 / 0 | — | — |
| shapes/truss-on-block | diverged | 2 | simulated time | 1 | 0.9106 / 0.01668 | 0.4942 | 75.15 / 0.03103 | 0.149 | 0 / 0 / 0 | — | — |
| bounce/materials-limestone | diverged | 2 | simulated time | 1 | 0.9095 / 0.01818 | 0 | 19.05 / 0 | 0.4366 | 0 / 0 / 0 | — | — |
| rolling/cylinder-wall | diverged | 2 | simulated time | 1 | 0.8966 / 0.8966 | 12.68 | 6.242 / 4.514 | 0.347 | 0 / 0 / 0 | — | — |
| shapes/wedge-on-truss | diverged | 2 | simulated time, partial (PH65/66) | 1 | 0.8942 / 0.01324 | 0.758 | 59.79 / 0.6068 | 0.1987 | 0 / 0 / 0 | — | — |
| gravity/impulse-centre | diverged | 2 (archive) | simulated time, partial (PH67/68) | 39 | 0.8837 / 0.3951 | 0 | 2.289 / 0 | 1.662 | 0 / 0 / 0 | — | — |
| measure-contact/thin-wall | diverged | 2 (archive) | simulated time | 24 | 0.875 / 0.06134 | 0.4748 | 30 / 0.1153 | 46.48 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/thin-wall --takes 21` |
| perf-baseline/client/pile-0100-fall | diverged | 3 | simulated time, partial (PH119/120) | 119 | 0.8277 / 0.03348 | 0.4725 | 10.19 / 0.3419 | 0.5708 | 0 / 0 / 0 | High host load (100% CPU) | — |
| friction/ramp-threshold-low | diverged | 2 | simulated time | 1 | 0.8079 / 0.8079 | 0.3418 | 3.29 / 0.008404 | 0.5334 | 0 / 0 / 0 | — | — |
| shapes/cornerwedge-on-cornerwedge | diverged | 2 | simulated time | 1 | 0.8056 / 0.009543 | 1.179 | 75.15 / 1.21 | 0.5588 | 0 / 0 / 0 | — | — |
| shapes/block-on-wedge | diverged | 2 | simulated time, partial (PH65/66) | 1 | 0.8017 / 0.01188 | 0.4931 | 36.55 / 0.03246 | 0.6025 | 0 / 0 / 0 | — | — |
| gravity/spin-oblique | diverged | 2 | simulated time, partial (PH77/78) | 1 | 0.8015 / 0.395 | 22.63 | 2.452 / 1.193 | 1.033 | 0 / 0 / 0 | — | — |
| perf-baseline/pile-1000-fall | diverged | 3 | simulated time | 120 | 0.795 / 0.03351 | 0.4737 | 21.7 / 0.3319 | 0.5532 | 0 / 0 / 0 | High host load (100% CPU) | — |
| filters/disable-floor | diverged | 2 | simulated time | 1 | 0.7866 / 0.7866 | 0.431 | 28.05 / 0.03023 | 2.971 | 0 / 10 / 0 | — | — |
| kinematic/velocity-drag-free | diverged | 2 | simulated time | 1 | 0.7764 / 0.6904 | 0.01956 | 0.981 / 0.001225 | 0.252 | 0 / 0 / 0 | — | — |
| filters/groups-switch | diverged | 2 | simulated time | 1 | 0.7403 / 0.2328 | 0.3212 | 49 / 0.02703 | 0.8302 | 0 / 0 / 0 | — | — |
| limits/destroy-height-write | diverged | 2 | simulated time, partial (PH45/46) | 1 | 0.7357 / 0 | 0 | 2.453 / 0 | 0.7357 | 0 / 1 / 0 | — | — |
| perf-baseline/pile-3000-fall | diverged | 3 | simulated time | 120 | 0.7217 / 0.0342 | 0.3794 | 26.51 / 0.4137 | 1.093 | 0 / 0 / 0 | High host load (100% CPU) | — |
| measure-contact/client/moving-base | diverged | 2 (archive) | verified 60 Hz | 1 | 0.7201 / 0.01514 | 0.1214 | 22.9 / 0.006651 | 0.7118 | 0 / 0 / 0 | — | — |
| bounce/custom-partial | diverged | 2 | simulated time | 1 | 0.6816 / 0.003274 | 0 | 87.92 / 0 | 0.8175 | 0 / 0 / 0 | — | — |
| filters/solid-touch-ended | diverged | 2 | simulated time, partial (PH87/88) | 1 | 0.6721 / 0.3267 | 0.4253 | 59.97 / 1.082 | 0.4621 | 0 / 14 / 0 | — | — |
| assemblies/anchor-moving-tip | diverged | 2 | simulated time | 10 | 0.654 / 0.2316 | 0 | 2.453 / 0 | 0.654 | 0 / 0 / 0 | — | — |
| limits/very-heavy | diverged | 2 | simulated time, partial (PH111/112) | 10 | 0.6401 / 0.03282 | 1.654 | 87.92 / 1.86 | 0.6131 | 0 / 0 / 0 | — | — |
| assemblies/break-weld-in-flight | diverged | 2 | simulated time | 1 | 0.6249 / 0.6249 | 3.805 | 0.9653 / 0.002499 | 4.278 | 0 / 0 / 0 | — | — |
| perf-baseline/client/pile-0001-fall | diverged | 3 | simulated time | 120 | 0.6162 / 0.0001995 | 0.009242 | 46.6 / 0.0008916 | 0.6113 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/pile-0100-fall | diverged | 3 | simulated time | 120 | 0.6006 / 0.03373 | 0.4234 | 2.453 / 0.28 | 0.5927 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf/pile-100 | diverged | 2 | simulated time, partial (PH300/300) | 45 | 0.5932 / 0.5865 | 4.426 | 62.22 / 3.826 | 0.684 | 0 / 0 / 0 | High host load (100% CPU) | — |
| limits/destroy-height-default | diverged | 2 | simulated time, partial (PH46/46) | 6 | 0.5723 / 0 | 0 | 2.453 / 0 | 0.6949 | 0 / 1 / 0 | — | — |
| limits/thin-wall-starting-phase | diverged | 2 | simulated time, partial (PH27/28) | 1 | 0.5635 / 0.1254 | 16.38 | 239.7 / 0.6484 | 0.4981 | 0 / 0 / 0 | — | — |
| friction/slide-marble | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.5617 / 0.2891 | 0.02282 | 9.989 / 0.002584 | 0.5581 | 0 / 0 / 0 | — | — |
| measure-contact/moving-base | diverged | 2 | simulated time | 1 | 0.5608 / 0.04059 | 0.1602 | 24.54 / 0.00691 | 0.6642 | 0 / 0 / 0 | — | — |
| limits/very-light | diverged | 2 | simulated time, partial (PH111/112) | 1 | 0.5607 / 0.008219 | 0.5402 | 65.32 / 0.03989 | 0.6847 | 0 / 0 / 0 | — | — |
| friction/slide-mud | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.5606 / 0.0953 | 0.01823 | 22.34 / 0.002268 | 0.544 | 0 / 0 / 0 | — | — |
| perf/pile-10 | diverged | 2 | simulated time, partial (PH300/300) | 45 | 0.5486 / 0.06463 | 0.8172 | 53.09 / 0.8494 | 0.608 | 0 / 0 / 0 | High host load (100% CPU) | — |
| limits/wall-thick-fast | diverged | 2 | simulated time, partial (PH37/38) | 1 | 0.5377 / 0.5377 | 48.83 | 0.8542 / 1.433 | 0.00000575 | 0 / 0 / 0 | — | — |
| filters/groups-collide | diverged | 2 | simulated time, partial (PH84/85) | 1 | 0.5358 / 0.3365 | 9.602 | 27.65 / 10.14 | 0.4098 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-edge-low | diverged | 2 | simulated time | 2 | 0.5254 / 0.5253 | 12.88 | 12.85 / 13.32 | 0.2837 | 0 / 0 / 0 | — | — |
| filters/enable-floor | diverged | 2 | simulated time | 1 | 0.5187 / 0.009274 | 0.431 | 28.05 / 0.6701 | 0.3368 | 0 / 9 / 0 | — | — |
| measure-contact/slide-grid | diverged | 2 (archive) | simulated time, partial (PH109/110) | 1 | 0.503 / 0.07879 | 0.01273 | 3.36 / 0.001129 | 0.5017 | 0 / 0 / 0 | — | — |
| perf-baseline/client/pile-3000-fall | diverged | 3 | simulated time | 120 | 0.5007 / 0.03348 | 0.4677 | 20.61 / 0.3313 | 0.667 | 0 / 0 / 0 | High host load (100% CPU) | — |
| friction/slide-forcefield | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.4782 / 0.1193 | 0.02661 | 9.916 / 0.005391 | 0.3566 | 0 / 0 / 0 | — | — |
| friction/slide-fabric | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.4733 / 0.1067 | 0.01991 | 7.967 / 0.002635 | 0.3523 | 0 / 0 / 0 | — | — |
| friction/slide-glacier | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.4694 / 0.3052 | 0.01717 | 7.483 / 0.002722 | 0.1979 | 0 / 0 / 0 | — | — |
| drop/wedge-corner-low | diverged | 2 | simulated time, partial (PH77/78) | 1 | 0.4612 / 0.4612 | 12.22 | 16.94 / 6.285 | 0.235 | 0 / 0 / 0 | — | — |
| filters/no-collision-released | diverged | 2 | simulated time | 1 | 0.4515 / 0.009274 | 0.3964 | 27.4 / 0.5024 | 0.3368 | 0 / 0 / 0 | — | — |
| drop/wedge-edge-low | diverged | 2 | simulated time | 8 | 0.4438 / 0.07909 | 4.852 | 31.99 / 7.565 | 0.1744 | 0 / 0 / 0 | — | — |
| perf-baseline/client/pile-1000-fall | diverged | 3 | simulated time | 120 | 0.436 / 0.03329 | 0.512 | 11.45 / 0.3133 | 0.3543 | 0 / 0 / 0 | High host load (100% CPU) | — |
| friction/slide-concrete | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.4305 / 0.217 | 0.06572 | 7.453 / 0.2884 | 0.2903 | 0 / 0 / 0 | — | — |
| shapes/wedge-on-wedge | diverged | 2 | simulated time | 1 | 0.4281 / 0.005013 | 0.4597 | 32.54 / 0.0306 | 0.2033 | 0 / 0 / 0 | — | — |
| perf-baseline/client/pile-0010-fall | diverged | 3 | simulated time | 120 | 0.4088 / 0.03417 | 0.4595 | 35.35 / 0.3245 | 0.703 | 0 / 0 / 0 | High host load (100% CPU) | — |
| bounce/ball-on-ball-centred | diverged | 2 | simulated time, partial (PH64/65) | 5 | 0.4039 / 0.4039 | 0 | 16.36 / 0 | 0.4062 | 0 / 0 / 0 | — | — |
| perf-baseline/pile-0001-fall | diverged | 3 | simulated time | 120 | 0.4033 / 0.0002284 | 0.01913 | 8.532 / 0.02087 | 0.5314 | 0 / 0 / 0 | High host load (100% CPU) | — |
| gravity/shared-clock-sizes | diverged | 2 | simulated time, partial (PH28/29) | 4 | 0.4019 / 0.4019 | 0 | 2.452 / 0 | 1.213 | 0 / 0 / 0 | — | — |
| bounce/materials-foil | diverged | 2 | simulated time | 1 | 0.3824 / 0.042 | 0 | 21.08 / 0 | 0.9197 | 0 / 0 / 0 | — | — |
| friction/slide-ceramictiles | diverged | 2 (archive) | simulated time | 1 | 0.379 / 0.09966 | 0.02559 | 7.416 / 0.303 | 0.3839 | 0 / 0 / 0 | — | — |
| friction/slide-carpet | diverged | 2 (archive) | simulated time | 1 | 0.3786 / 0.07875 | 0.01406 | 7.432 / 0.002502 | 0.3508 | 0 / 0 / 0 | — | — |
| events/touch-phases | diverged | 2 (archive) | simulated time, partial (PH22/23) | 0 | 0.375 / 0.25 | 0 | 7.5 / 0 | 0.3 | 0 / 5 / 0 | — | — |
| friction/slide-leather | diverged | 2 (archive) | simulated time | 1 | 0.3722 / 0.0813 | 0.01569 | 22.23 / 0.002402 | 0.5387 | 0 / 0 / 0 | — | — |
| stacking/pyramid-five | diverged | 2 (archive) | simulated time | 1 | 0.3708 / 0.2271 | 0.2428 | 11.44 / 0.2398 | 0.09538 | 0 / 0 / 0 | — | — |
| friction/slide-ice | diverged | 2 (archive) | simulated time | 1 | 0.3631 / 0.3285 | 0.01469 | 3.112 / 0.002937 | 0.6032 | 0 / 0 / 0 | — | — |
| friction/slide-ground | diverged | 2 (archive) | simulated time | 1 | 0.36 / 0.0921 | 0.1731 | 19.66 / 0.0634 | 0.4637 | 0 / 0 / 0 | — | — |
| limits/wall-thin-slow | diverged | 2 | simulated time | 4 | 0.35 / 0.05808 | 0.5784 | 20.97 / 0.03505 | 0.4068 | 0 / 0 / 0 | — | — |
| sleep/rest | diverged | 2 | simulated time | 1 | 0.3498 / 0.009473 | 0.07902 | 41.45 / 0.01337 | 0.126 | 0 / 0 / 0 | — | — |
| sleep/wake-gravity | diverged | 2 | simulated time | 1 | 0.3498 / 0.009473 | 0.07902 | 41.45 / 0.01338 | 0.1117 | 0 / 0 / 0 | — | — |
| rolling/ball-floor | diverged | 2 | simulated time | 2 | 0.3494 / 0.01212 | 10.08 | 0.4903 / 0.009949 | 0.3495 | 0 / 0 / 0 | — | — |
| bounce/custom-inelastic | diverged | 2 | simulated time, partial (PH102/103) | 20 | 0.3469 / 0.00005221 | 0 | 65.33 / 0 | 0.8345 | 0 / 0 / 0 | — | — |
| friction/slide-pavement | diverged | 2 (archive) | simulated time | 1 | 0.3451 / 0.2255 | 0.02894 | 3.273 / 0.3787 | 0.2214 | 0 / 0 / 0 | — | — |
| friction/slide-smoothplastic | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.3444 / 0.2132 | 0.09205 | 3.272 / 0.3862 | 0.557 | 0 / 0 / 0 | — | — |
| movers/look-at-goal | diverged | 2 (archive) | simulated time, partial (PH35/36) | 0 | 0.3424 / 0.3424 | 103.9 | 1.56 / 5.771 | 0.01122 | 0 / 0 / 0 | — | — |
| friction/slide-plaster | diverged | 2 (archive) | simulated time | 1 | 0.3403 / 0.197 | 0.02959 | 3.273 / 0.3758 | 0.3549 | 0 / 0 / 0 | — | — |
| friction/slide-cardboard | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.338 / 0.1024 | 0.02377 | 4.77 / 0.004448 | 0.3332 | 0 / 0 / 0 | — | — |
| friction/slide-glass | diverged | 2 (archive) | simulated time | 1 | 0.3378 / 0.182 | 0.09174 | 3.273 / 0.3844 | 0.2905 | 0 / 0 / 0 | — | — |
| rolling/ball-slope-shallow | diverged | 2 | simulated time | 1 | 0.3369 / 0.07605 | 12.75 | 2.764 / 0.1454 | 0.2699 | 0 / 0 / 0 | — | — |
| friction/slide-roofshingles | diverged | 2 (archive) | simulated time | 1 | 0.3307 / 0.1349 | 0.01539 | 3.274 / 0.002435 | 0.3155 | 0 / 0 / 0 | — | — |
| friction/slide-cobblestone | diverged | 2 (archive) | simulated time | 1 | 0.3286 / 0.1164 | 1.586 | 5.241 / 2.594 | 0.36 | 0 / 0 / 0 | — | — |
| perf-baseline/pile-0010-fall | diverged | 3 | simulated time, partial (PH119/120) | 119 | 0.327 / 0.03668 | 0.4091 | 45.67 / 0.333 | 0.6395 | 0 / 0 / 0 | High host load (100% CPU) | — |
| rolling/ball-wall | diverged | 2 | simulated time | 2 | 0.324 / 0.324 | 7.991 | 7.168 / 3.861 | 0.3493 | 0 / 0 / 0 | — | — |
| friction/slide-granite | diverged | 2 (archive) | simulated time | 1 | 0.318 / 0.08199 | 0.01588 | 3.274 / 0.002427 | 0.2927 | 0 / 0 / 0 | — | — |
| friction/slide-pebble | diverged | 2 (archive) | simulated time | 1 | 0.318 / 0.08119 | 0.01549 | 3.274 / 0.002326 | 0.2367 | 0 / 0 / 0 | — | — |
| friction/slide-slate | diverged | 2 (archive) | simulated time | 1 | 0.318 / 0.08199 | 0.01588 | 3.274 / 0.002429 | 0.2212 | 0 / 0 / 0 | — | — |
| friction/slide-brick | diverged | 2 (archive) | simulated time | 1 | 0.3147 / 0.08714 | 0.02124 | 2.864 / 0.00252 | 0.3165 | 0 / 0 / 0 | — | — |
| friction/slide-woodplanks | diverged | 2 (archive) | simulated time | 1 | 0.3075 / 0.1033 | 0.0422 | 3.273 / 0.05682 | 0.3129 | 0 / 0 / 0 | — | — |
| friction/slide-grass | diverged | 2 (archive) | simulated time | 1 | 0.3069 / 0.08553 | 0.01482 | 2.927 / 0.002336 | 0.4931 | 0 / 0 / 0 | — | — |
| friction/slide-foil | diverged | 2 (archive) | simulated time | 1 | 0.3055 / 0.07757 | 0.01549 | 2.773 / 0.00214 | 0.25 | 0 / 0 / 0 | — | — |
| drop/cylinder-corner-low | diverged | 2 | simulated time | 1 | 0.3054 / 0.1982 | 5.728 | 29.55 / 3.433 | 0.2974 | 0 / 0 / 0 | — | — |
| friction/slide-salt | diverged | 2 (archive) | simulated time | 1 | 0.3048 / 0.1017 | 0.01643 | 3.273 / 0.002129 | 0.9484 | 0 / 0 / 0 | — | — |
| friction/side-push-concrete | diverged | 2 | simulated time, partial (PH111/112) | 1 | 0.2997 / 0.09077 | 0.01057 | 5.428 / 0.005548 | 0.3283 | 0 / 0 / 0 | — | — |
| friction/slide-basalt | diverged | 2 (archive) | simulated time | 1 | 0.2996 / 0.1046 | 0.02679 | 3.141 / 0.002512 | 0.2916 | 0 / 0 / 0 | — | — |
| friction/slide-snow | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.2944 / 0.1017 | 0.0148 | 3.274 / 0.00212 | 0.2297 | 0 / 0 / 0 | — | — |
| friction/slide-asphalt | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.2908 / 0.08855 | 0.02124 | 3.036 / 0.002409 | 0.3281 | 0 / 0 / 0 | — | — |
| stacking/tower-five | diverged | 2 (archive) | simulated time | 1 | 0.2898 / 0.1948 | 0.109 | 12 / 0.1784 | 0.06734 | 0 / 0 / 0 | — | — |
| friction/slide-clayrooftiles | diverged | 2 (archive) | simulated time | 1 | 0.289 / 0.09964 | 0.02887 | 6 / 0.3787 | 0.3855 | 0 / 0 / 0 | — | — |
| friction/slide-leafygrass | diverged | 2 (archive) | simulated time | 1 | 0.2881 / 0.09389 | 0.01479 | 3.274 / 0.002336 | 0.4586 | 0 / 0 / 0 | — | — |
| assemblies/two-compounds-weldconstraint | diverged | 2 | simulated time, partial (PH77/78) | 3 | 0.287 / 0.2715 | 9.665 | 5.934 / 0.2195 | 0.2769 | 0 / 0 / 0 | — | — |
| friction/spinning-top-rough | diverged | 2 | simulated time, partial (PH169/170) | 169 | 0.2697 / 0.2139 | 81.63 | 3.108 / 7.466 | 0.2863 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture friction/spinning-top-rough --takes 21` |
| friction/weights-floor-dominant | diverged | 2 | simulated time | 1 | 0.266 / 0.2517 | 0.01723 | 8.009 / 0.001609 | 0.3829 | 0 / 0 / 0 | — | — |
| friction/slide-wood | diverged | 2 (archive) | simulated time | 1 | 0.2501 / 0.08792 | 0.02729 | 2.853 / 0.002939 | 0.2009 | 0 / 0 / 0 | — | — |
| assemblies/two-compounds-weld | diverged | 2 | simulated time | 26 | 0.25 / 0.2399 | 6.353 | 0.02398 / 0.132 | 0.4089 | 0 / 0 / 0 | — | — |
| friction/slide-plastic | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.248 / 0.08719 | 0.01571 | 9.853 / 0.002743 | 0.4949 | 0 / 0 / 0 | — | — |
| friction/weights-body-dominant | diverged | 2 | simulated time | 1 | 0.2465 / 0.009871 | 0.03414 | 13.6 / 0.003338 | 0.2532 | 0 / 0 / 0 | — | — |
| friction/slide-crackedlava | diverged | 2 (archive) | simulated time | 1 | 0.2386 / 0.08597 | 0.01549 | 2.464 / 0.00239 | 0.3159 | 0 / 0 / 0 | — | — |
| games/putt-replay | diverged | 2 | verified 60 Hz | 8 | 0.2345 / 0.1799 | 24.81 | 32.47 / 17.46 | 0 | 0 / 6 / 0 | — | — |
| drop/truss-edge-low | diverged | 2 | simulated time, partial (PH77/78) | 6 | 0.2278 / 0.08432 | 6.781 | 24.9 / 8.448 | 0.2779 | 0 / 0 / 0 | — | — |
| bounce/ball-on-ball-unequal-radii | diverged | 2 | simulated time | 2 | 0.2264 / 0.1611 | 4.97 | 52.33 / 1.983 | 0.1023 | 0 / 0 / 0 | — | — |
| measure-contact/client/sleep-writes | diverged | 2 (archive) | verified 60 Hz | 1 | 0.2257 / 0.06999 | 0.02186 | 14.72 / 0.008467 | 0 | 1029 / 0 / 0 | — | — |
| friction/spinning-top-slick | diverged | 2 | simulated time | 1 | 0.2113 / 0.2113 | 39.91 | 2.319 / 2.779 | 0.05459 | 0 / 0 / 0 | — | — |
| drop/block-flat-low | diverged | 2 | simulated time | 5 | 0.2087 / 0.008846 | 0.4114 | 22.58 / 0.09055 | 0.09197 | 0 / 0 / 0 | — | — |
| drop/truss-corner-low | diverged | 2 | simulated time | 7 | 0.2076 / 0.0167 | 11.53 | 14.94 / 9.579 | 0.3397 | 0 / 0 / 0 | — | — |
| drop/cylinder-flat-low | diverged | 2 | simulated time | 1 | 0.2044 / 0.06051 | 13.7 | 6.43 / 27.67 | 0.09295 | 0 / 0 / 0 | — | — |
| drop/truss-flat-low | diverged | 2 | simulated time | 1 | 0.2044 / 0.006324 | 0.05263 | 7.273 / 0.01115 | 0.1942 | 0 / 0 / 0 | — | — |
| events/awake-membership-writes | diverged | 2 (archive) | verified 60 Hz | 0 | 0.2 / 0.05 | 0 | 0 / 0 | 0 | 111 / 0 / 0 | — | — |
| kinematic/velocity-drag-wall | diverged | 2 | simulated time, partial (PH102/103) | 1 | 0.1944 / 0.08057 | 0.02473 | 25.64 / 0.007584 | 0.2458 | 0 / 0 / 0 | — | — |
| stacking/tower-two | diverged | 2 (archive) | simulated time | 1 | 0.194 / 0.07805 | 0.02813 | 8.172 / 0.01716 | 0.03406 | 0 / 0 / 0 | — | — |
| friction/side-push-ice | diverged | 2 | simulated time | 1 | 0.1933 / 0.08446 | 0.007157 | 5.984 / 0.002442 | 0.2089 | 0 / 0 / 0 | — | — |
| measure-contact/sleep-writes | diverged | 2 | simulated time, partial (PH1029/1030) | 1 | 0.1914 / 0.06713 | 0.02271 | 6.259 / 0.007998 | 0.1794 | 1029 / 0 / 0 | — | — |
| friction/slide-rock | diverged | 2 (archive) | simulated time | 1 | 0.1909 / 0.103 | 0.01985 | 2.851 / 0.002366 | 0.1832 | 0 / 0 / 0 | — | — |
| friction/slide-sand | diverged | 2 (archive) | simulated time | 1 | 0.1735 / 0.06296 | 0.0149 | 1.306 / 0.001805 | 0.2615 | 0 / 0 / 0 | — | — |
| drop/cylinder-edge-low | diverged | 2 | simulated time, partial (PH77/78) | 1 | 0.1669 / 0.02769 | 3.677 | 10.7 / 6.286 | 0.1724 | 0 / 0 / 0 | — | — |
| drop/ball-flat-low | diverged | 2 | simulated time, partial (PH77/78) | 2 | 0.1635 / 0.02647 | 0 | 4.112 / 0 | 0.19 | 0 / 0 / 0 | — | — |
| movers/reaction-offsets | diverged | 2 (archive) | simulated time | 1 | 0.1631 / 0.1631 | 13.99 | 0.777 / 1.154 | 0.003271 | 0 / 0 / 0 | — | — |
| gravity/zero-gravity | diverged | 2 | simulated time | 2 | 0.1566 / 0.03481 | 0 | 0 / 0 | 0.1357 | 0 / 0 / 0 | — | — |
| friction/diagonal-slide | diverged | 2 | simulated time | 1 | 0.1556 / 0.07719 | 0.01679 | 9.234 / 0.001862 | 0.347 | 0 / 0 / 0 | — | — |
| events/awake-visual-members | diverged | 2 (archive) | verified 60 Hz | 0 | 0.15 / — | 0 | 0 / 0 | 0 | 431 / 0 / 0 | — | — |
| events/touch-pair-order | diverged | 2 (archive) | simulated time, partial (PH15/16) | 4 | 0.15 / 0.15 | 0 | 0 / 0 | 0.6 | 0 / 13 / 0 | — | — |
| measure-constraints/rocket-steering | diverged | 2 (archive) | simulated time, partial (PH83/84) | 7 | 0.15 / 0 | 0 | 0 / 0 | 0.15 | 83 / 6 / 0 | — | — |
| filters/sensor-no-listener | diverged | 2 | simulated time | 1 | 0.1458 / 0.0625 | 0 | 0 / 0 | 0.175 | 0 / 0 / 0 | — | — |
| filters/sensor-can-touch-off | diverged | 2 | simulated time | 1 | 0.1458 / 0.0625 | 0 | 0 / 0 | 0.1625 | 0 / 0 / 0 | — | — |
| filters/sensor-watched | diverged | 2 | simulated time | 1 | 0.1458 / 0.0625 | 0 | 0 / 0 | 0.1625 | 0 / 2 / 0 | — | — |
| limits/overlap-deep | diverged | 2 | simulated time | 1 | 0.1454 / 0.0001816 | 0.002774 | 0 / 0 | 0.1379 | 0 / 0 / 0 | — | — |
| movers/rocket-loaded-roll | diverged | 2 (archive) | simulated time | 3 | 0.1447 / 0.1447 | 7.715 | 0.7499 / 0.7494 | 0.006098 | 0 / 2 / 0 | — | — |
| kinematic/conveyor-forward | diverged | 2 | simulated time, partial (PH109/110) | 1 | 0.1273 / 0.009373 | 0.03499 | 3.25 / 0.003908 | 0.2709 | 0 / 0 / 0 | — | — |
| gravity/quarter-gravity | diverged | 2 | simulated time | 5 | 0.1226 / 0.1226 | 0 | 0.6131 / 0 | 0.2154 | 0 / 0 / 0 | — | — |
| friction/slide-neon | diverged | 2 (archive) | simulated time | 1 | 0.1181 / 0.1181 | 0.02874 | 5.114 / 0.004911 | 0.3974 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-flat-low | diverged | 2 | simulated time, partial (PH77/78) | 5 | 0.1168 / 0.02555 | 0.6641 | 21.76 / 0.1288 | 0.006173 | 0 / 0 / 0 | — | — |
| friction/slide-corrodedmetal | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.1139 / 0.09669 | 0.02583 | 2.93 / 0.002979 | 0.3433 | 0 / 0 / 0 | — | — |
| measure-contact/client/sleep-gravity | diverged | 2 (archive) | verified 60 Hz | 1 | 0.1133 / 0.1133 | 0.09532 | 0.2 / 0.001926 | 0 | 209 / 0 / 0 | — | — |
| measure-contact/sleep-gravity | diverged | 2 (archive) | verified 60 Hz | 1 | 0.1133 / 0.1133 | 0.09532 | 0.2 / 0.001926 | 0 | 209 / 0 / 0 | — | — |
| limits/long-cylinder-containment | diverged | 2 | simulated time, partial (PH74/75) | 1 | 0.1012 / 0.1011 | 173.2 | 0 / 0 | 0.003724 | 0 / 2 / 0 | — | — |
| measure-contact/recovery-clock | diverged | 2 | simulated time | 1 | 0.1 / 0.1 | 0 | 0 / 0 | 0.2 | 59 / 0 / 0 | — | — |
| movers/primary-axis-twist | diverged | 2 (archive) | simulated time | 1 | 0.1 / 0.05 | 127.7 | 0 / 4.169 | 0.05 | 39 / 0 / 0 | — | — |
| movers/angular-velocity-limits | diverged | 2 (archive) | simulated time | 1 | 0.1 / 0.05 | 70.5 | 0 / 2.834 | 0.1167 | 43 / 0 / 0 | — | — |
| kinematic/conveyor-reverse | diverged | 2 | simulated time, partial (PH109/110) | 1 | 0.09568 / 0.009433 | 0.03975 | 2.943 / 0.003015 | 0.25 | 0 / 0 / 0 | — | — |
| events/explosion-assemblies | diverged | 2 | simulated time | 3 | 0.09389 / 0.09389 | 3.714 | 0.5 / 0.6494 | 0.003915 | 0 / 12 / 0 | — | — |
| friction/spin-footprints | diverged | 2 | simulated time | 1 | 0.08618 / 0.06803 | 7.058 | 1.276 / 2.004 | 0.0007793 | 0 / 0 / 0 | — | — |
| measure-contact/client/slide-grid | diverged | 2 (archive) | verified 60 Hz | 1 | 0.07816 / 0.07562 | 0.01709 | 4.638 / 0.001563 | 0 | 0 / 0 / 0 | — | — |
| events/explosion-shapes | diverged | 2 | simulated time | 3 | 0.0547 / 0.0547 | 8.605 | 0.875 / 2.404 | 0.01459 | 0 / 9 / 0 | — | — |
| kinematic/sidewall-push | diverged | 2 | simulated time, partial (PH131/132) | 1 | 0.04578 / 0.003393 | 0.03501 | 0.002455 / 0.001845 | 0.09076 | 0 / 0 / 0 | — | — |
| events/explosion-joints | diverged | 2 | simulated time | 3 | 0.03815 / 0.03815 | 5.658 | 0.4812 / 1.249 | 0.006027 | 0 / 20 / 0 | — | — |
| friction/weights-equal | diverged | 2 | simulated time, partial (PH94/95) | 1 | 0.0381 / 0.01586 | 0.02921 | 0.9147 / 0.001953 | 0.04011 | 0 / 0 / 0 | — | — |
| measure-contact/client/overlap | diverged | 2 | verified 60 Hz | 1 | 0.03308 / 0.0000025 | 0.01918 | 0 / 0 | 0.009904 | 0 / 0 / 0 | — | — |
| measure-contact/overlap | diverged | 2 | simulated time, partial (PH54/55) | 1 | 0.03308 / 0.0000048 | 0.01918 | 0 / 0 | 0.001418 | 0 / 0 / 0 | — | — |
| events/touch-sleep | diverged | 2 (archive) | simulated time | 1 | 0.0329 / 0.0004578 | 0 | 0.0996 / 0 | 0.2001 | 0 / 7 / 0 | — | — |
| measure-contact/sleep-speeds | diverged | 2 (archive) | simulated time | 1 | 0.03144 / 0.01966 | 16.37 | 0.32 / 0.4869 | 0.03333 | 239 / 0 / 0 | — | — |
| friction/weights-floor-zero | diverged | 2 | simulated time | 1 | 0.02755 / 0.02755 | 0.02118 | 1.157 / 0.001761 | 0.01 | 0 / 0 / 0 | — | — |
| limits/thick-wall-speed-inversion | diverged | 2 | simulated time | 1 | 0.0271 / 0.0271 | 0.2098 | 0.00000818 / 0.0001308 | 0.0004151 | 0 / 0 / 0 | — | — |
| friction/slide-rubber | diverged | 2 (archive) | simulated time | 1 | 0.02685 / 0.02683 | 0.01372 | 1.477 / 0.001553 | 0.01256 | 0 / 0 / 0 | — | — |
| kinematic/cframe-platform-horizontal | diverged | 2 | simulated time, partial (PH98/99) | 1 | 0.026 / 0.005803 | 0.01852 | 0.00328 / 0.001845 | 0.0325 | 0 / 0 / 0 | — | — |
| bounce/one-stud-boundary | diverged | 2 | simulated time | 1 | 0.02495 / 0.01663 | 0 | 0.7992 / 0 | 0.02495 | 0 / 0 / 0 | — | — |
| limits/containment-nearest-face | diverged | 2 | simulated time, partial (PH64/65) | 1 | 0.02264 / 0.01628 | 0.01986 | 0 / 0 | 0.06982 | 0 / 0 / 0 | — | — |
| bounce/low-speed-cutoff | diverged | 2 | simulated time | 11 | 0.01663 / 0.00000418 | 0 | 4.7e-7 / 0 | 0.0499 | 0 / 0 / 0 | — | — |
| kinematic/cframe-platform-vertical | diverged | 2 | simulated time | 1 | 0.01569 / 0.0002985 | 0.01548 | 0.003274 / 0.001769 | 0.03588 | 0 / 0 / 0 | — | — |
| events/point-frame | diverged | 2 (archive) | verified 60 Hz | 1 | 0.01559 / 0.01559 | 0.2093 | 0 / 0.001196 | 0 | 0 / 0 / 0 | — | — |
| events/point-velocity | diverged | 2 | verified 60 Hz | 0 | 0.01559 / 0.01559 | 0.2092 | 0 / 0.001125 | 0 | 0 / 0 / 0 | — | — |
| perf/pile-1000-resting | diverged | 2 | simulated time, partial (PH650/650) | 1 | 0.01412 / 0.01405 | 0.1032 | 0.07508 / 0.0327 | 0.002393 | 0 / 0 / 0 | High host load (100% CPU) | — |
| measure-contact/client/rebound-grid | diverged | 2 | verified 60 Hz | 4 | 0.01387 / 0.01387 | 0 | 0.032 / 0 | 0.4 | 0 / 0 / 0 | — | — |
| measure-contact/awake-count | diverged | 2 | simulated time, partial (PH90/90) | 3 | 0.0125 / 0.0125 | 0 | 0 / 0 | 0.05 | 89 / 0 / 0 | — | — |
| measure-contact/client/sleep-speeds | diverged | 2 (archive) | verified 60 Hz | 1 | 0.01105 / 0.01105 | 16.49 | 0.32 / 0.4869 | 0 | 239 / 0 / 0 | — | — |
| limits/overlap-coincident | diverged | 2 | simulated time, partial (PH51/52) | 51 | 0.009363 / 0.0003976 | 0.01002 | 0 / 0 | 0.01273 | 0 / 0 / 0 | — | — |
| sleep/drift-threshold-pair | diverged | 2 | simulated time, partial (PH169/170) | 1 | 0.008574 / 0.008574 | 0.007921 | 0.08225 / 0.0006449 | 0.001371 | 0 / 0 / 0 | — | — |
| measure-contact/client/sleep-free | diverged | 2 (archive) | verified 60 Hz | 3 | 0.008333 / 0.008333 | 0.6655 | 0 / 0.002222 | 0 | 209 / 0 / 0 | — | — |
| measure-contact/sleep-free | diverged | 2 (archive) | simulated time | 2 | 0.008333 / 0.008333 | 0.6655 | 0.064 / 0.03894 | 0.0125 | 209 / 0 / 0 | — | — |
| limits/spawn-inside-wall | diverged | 2 | simulated time, partial (PH69/70) | 14 | 0.007321 / 0.0009325 | 0.004529 | 0 / 0 | 0.002944 | 0 / 0 / 0 | — | — |
| limits/overlap-tolerance | diverged | 2 | simulated time, partial (PH65/66) | 1 | 0.007265 / 1.2e-7 | 0 | 0 / 0 | 0.0007251 | 0 / 0 / 0 | — | — |
| sleep/cosmetic-and-density-writes | diverged | 2 | simulated time, partial (PH240/240) | 1 | 0.005967 / 0.005967 | 0.01439 | 0.003397 / 0.001345 | 0.0008688 | 0 / 0 / 0 | — | — |
| measure-contact/client/recovery-clock | diverged | 2 | verified 60 Hz | 15 | 0.00107 / 0.00003744 | 0 | 0 / 0 | 0.3 | 59 / 0 / 0 | — | — |
| limits/wall-thin-extreme | diverged | 2 | simulated time | 32 | 0.00091 / 0.00091 | 0 | 0 / 0 | 0.0000122 | 0 / 0 / 0 | — | — |
| limits/wall-thin-fast | diverged | 2 | simulated time | 32 | 0.000427 / 0.000366 | 0 | 0 / 0 | 0.00002275 | 0 / 0 / 0 | — | — |
| limits/overlap-shallow | diverged | 2 | simulated time, partial (PH51/52) | 1 | 0.00001705 / 6.107e-8 | 0.00003964 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| measure-contact/client/rebound-threshold | diverged | 2 (archive) | verified 60 Hz | 10 | 0.00000417 / 0.00000417 | 0 | 0.0000076 / 0 | 0.7984 | 0 / 0 / 0 | — | — |
| events/touch-teleport | diverged | 2 (archive) | simulated time | 2 | 0.0000019 / 0 | 0 | 0 / 0 | 0 | 0 / 5 / 0 | — | — |
| events/explosion-bounds | diverged | 2 | simulated time, partial (PH4/5) | 3 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 6 / 0 | — | — |
| events/explosion-contact-shapes | diverged | 2 | verified 60 Hz | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 7 / 0 | — | — |
| events/explosion-entry | diverged | 2 | simulated time, partial (PH210/210) | 4 | 0 / 0 | 0 | 0 / 0 | 0 | 9 / 8 / 0 | — | — |
| events/explosion-extent | diverged | 2 (archive) | simulated time | 3 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 8 / 0 | — | — |
| events/explosion-filters | diverged | 2 (archive) | verified 60 Hz | 2 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 4 / 0 | — | — |
| events/explosion-lifetime | diverged | 2 (archive) | verified 60 Hz | 3 | 0 / 0 | 0 | 0 / 0 | 0 | 3 / 5 / 0 | — | — |
| events/explosion-negative | diverged | 2 (archive) | simulated time, partial (PH5/6) | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 6 / 0 | — | — |
| events/explosion-range | diverged | 2 (archive) | simulated time, partial (PH4/5) | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 19 / 0 | — | — |
| events/explosion-terrain | diverged | 2 | simulated time | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/fall-assembly-root | diverged | 2 (archive) | verified 60 Hz | 1 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 32 / 0 | — | — |
| events/fall-visual-members | diverged | 2 (archive) | verified 60 Hz | 5 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 16 / 0 | — | — |
| events/invalid-publication | diverged | 2 (archive) | simulated time, partial (PH46/46) | 5 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 6 / 0 | — | — |
| events/invalid-writes | diverged | 2 (archive) | simulated time | 2 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 12 / 0 | — | — |
| events/part-methods | diverged | 2 (archive) | simulated time | 1 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/removal-phase | diverged | 2 (archive) | simulated time, partial (PH45/46) | 6 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 6 / 0 | — | — |
| events/touch-interest | diverged | 2 (archive) | simulated time, partial (PH13/14) | 1 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 2 / 0 | — | — |
| events/touch-lifecycle | diverged | 2 (archive) | simulated time, partial (PH8/9) | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/touch-linked | diverged | 2 (archive) | simulated time | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 3 / 0 | — | — |
| events/touch-mute | diverged | 2 (archive) | simulated time | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 4 / 0 | — | — |
| events/touch-query | diverged | 2 (archive) | simulated time, partial (PH4/5) | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/touch-solids | diverged | 2 (archive) | simulated time, partial (PH2/3) | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| machines/torsion-paddle | diverged | 2 (archive) | simulated time | 1 | 0 / 0 | 176.5 | 0 / 8.596 | 0 | 0 / 0 / 0 | — | — |
| measure-constraints/articulation-frames | diverged | 2 | simulated time | 1 | 0 / 0 | 177.6 | 0 / 7.211 | 0 | 0 / 0 / 0 | — | — |
| measure-constraints/attachment-reads | diverged | 2 (archive) | simulated time, partial (PH11/12) | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| measure-constraints/joint-coordinate-reads | diverged | 2 | simulated time, partial (PH7/8) | 1 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| measure-humanoid/awake-welded-members | diverged | 2 (archive) | verified 60 Hz | 1 | — / — | — | — / — | — | 724 / 0 / 0 | — | — |
| measure-humanoid/client/awake-welded-members | diverged | 2 (archive) | verified 60 Hz | 1 | — / — | — | — / — | — | 724 / 0 / 0 | — | — |
| measure-humanoid/client/collision-mask-phases | diverged | 2 (archive) | verified 60 Hz | 1 | — / — | — | — / — | — | 72 / 0 / 0 | — | — |
| measure-humanoid/client/hip-levels | diverged | 2 | verified 60 Hz | 3 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/client/hip-root-anchor | diverged | 2 (archive) | verified 60 Hz | 3 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/client/leg-correction | diverged | 2 (archive) | verified 60 Hz | 3 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/client/step-dimensions | diverged | 2 | verified 60 Hz | 48 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/client/yaw-switch | diverged | 2 (archive) | verified 60 Hz | 1 | — / — | — | — / — | — | 47 / 0 / 0 | — | — |
| measure-humanoid/collision-mask-phases | diverged | 2 (archive) | simulated time, partial (PH72/73) | 1 | — / — | — | — / — | — | 72 / 0 / 0 | — | — |
| measure-humanoid/floor-pad-scan | diverged | 2 (archive) | simulated time, partial (PH199/199) | 12 | — / — | — | — / — | — | 198 / 0 / 0 | — | — |
| measure-humanoid/hip-root-anchor | diverged | 2 (archive) | simulated time, partial (PH32/32) | 3 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/ragdoll-threshold | diverged | 2 | simulated time, partial (PH42/42) | 0 | — / — | — | — / — | — | 99 / 64 / 2 | — | — |
| measure-humanoid/reach-dimensions | diverged | 2 (archive) | simulated time, partial (PH103/103) | 11 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/scaling-joint-owner | diverged | 2 | simulated time, partial (PH15/15) | 2 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/scaling-metadata | diverged | 2 (archive) | simulated time, partial (PH58/58) | 0 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/state-requests | diverged | 2 | simulated time, partial (PH143/143) | 8 | — / — | — | — / — | — | 142 / 0 / 0 | — | — |
| measure-humanoid/step-dimensions | diverged | 2 (archive) | simulated time, partial (PH144/145) | 48 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/support-limits | diverged | 2 | simulated time, partial (PH75/75) | 1 | — / — | — | — / — | — | 74 / 0 / 0 | — | — |
| measure-humanoid/yaw-dwell | diverged | 2 (archive) | simulated time, partial (PH36/38) | 1 | — / — | — | — / — | — | 36 / 1 / 0 | — | — |
| measure-humanoid/yaw-switch | diverged | 2 (archive) | simulated time, partial (PH48/48) | 1 | — / — | — | — / — | — | 47 / 0 / 0 | — | — |
| movers/rocket-terminal-step | diverged | 2 | simulated time, partial (PH20/20) | 5 | — / — | — | — / — | — | 0 / 6 / 0 | — | — |
| movers/rocket-zero-budgets | diverged | 2 | simulated time, partial (PH11/12) | 3 | — / — | — | — / — | — | 0 / 4 / 0 | — | — |
| movers/torque-start | diverged | 2 (archive) | verified 60 Hz | 1 | 0 / 0 | 123.6 | 0 / 29.03 | 0 | 7 / 0 / 0 | — | — |
| seed/spinning-cube | diverged | 2 | verified 60 Hz | 1 | 0 / 0 | 0.006668 | 0 / 0.001085 | 0 | 0 / 0 / 0 | — | — |
| measure-contact/client/awake-count | exact | 2 | verified 60 Hz | — | 0.000001 / 9e-7 | 0 | 0 / 0 | 0 | 89 / 0 / 0 | — | — |
| perf-baseline/client/empty | exact | 3 | PH0 checkpoint | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/empty | exact | 3 | PH0 checkpoint | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
