# Whole-stack world-clock replay

Of 626 published scenarios, **14 matched exactly, 3 fell within Roblox’s spread and 530 diverged**. Another 79 had incomplete time coverage. All 626 native references were available. Ten exact matches were bit-for-bit equal.

Release `921f74bd` ran with physics enabled on Studio `0.747.0.7471481` references. Executable SHA-256 `363d832b31a754ed115af1872ed0b12d443b7dde289771e87104a3c2405ffe68`. Corpus `2bdca8bc`. The runner used each role’s measured DistributedGameTime residue and callback schedule wherever both were available. The comparison below identifies every such scenario.

| Clock input | Scenarios | Exact | Within spread | Diverged | Incomplete | Missing | Other errors |
| --- | --- | --- | --- | --- | --- | --- | --- |
| measured DGT | 33 | 5 | 0 | 23 | 5 | 0 | 0 |
| birth count | 52 | 1 | 0 | 51 | 0 | 0 | 0 |
| default | 541 | 8 | 3 | 456 | 74 | 0 | 0 |

Full time coverage was available for 356 scenarios. In 191 further scenarios the first divergence occurred within the measured part of the trace. The remaining 79 partial comparisons have no confirmed divergence in that span. Numeric cells use measured elapsed time. Authored checkpoints retain their PH index.

The unchanged 527-source corpus scored 8 exact, 3 within spread, 439 diverged, 75 incomplete and 2 missing at the default clock. 0 verdicts changed from the earlier combined release at the same tolerance.

## Solver packages

A scenario contributes to each solver group its source exercises. Position error and Roblox spread are in studs.

| Package | Sources | Measured DGT | Exact | Within spread | Diverged | Incomplete | Largest divergence | Error / spread |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| CORE | 52 | 3 | 1 | 0 | 51 | 0 | assemblies/pivot-falling-model | 23.7045 / 23.7045 |
| COLLIDE | 249 | 1 | 1 | 0 | 248 | 0 | stacking/heavy-on-light | 594.225 / 0 |
| CONSTRAINTS-A | 48 | 3 | 0 | 0 | 30 | 18 | chaos/tilting-tray | 255.329 / 0 |
| CONSTRAINTS-B | 33 | 2 | 1 | 1 | 23 | 8 | machines/spring-marble-hop | 24.8517 / 25.9499 |
| MOVERS | 51 | 15 | 5 | 0 | 43 | 3 | measure-humanoid/ragdoll-recovery | 36.786 / 26.6648 |
| HUMANOID | 97 | 7 | 0 | 0 | 75 | 22 | measure-humanoid/freefall-contact | 518.445 / 0.746099 |
| EVENTS | 50 | 0 | 3 | 3 | 34 | 10 | filters/no-collision-insert-after-rest | 4.77824 / 2.80924 |
| FUZZ | 20 | 20 | 5 | 0 | 15 | 0 | fuzz/rod-constraint-58 | 2.14708 / 0 |

## Matching scenarios

| Scenario | Status | Clock input | Bit-exact |
| --- | --- | --- | --- |
| core-review/world-roots-client | exact | default | yes |
| events/explosion-extent | within-spread | default | no |
| events/part-methods | exact | default | yes |
| events/touch-linked | within-spread | default | no |
| events/touch-mute | within-spread | default | no |
| events/touch-teleport | exact | default | yes |
| filters/anchored-touch-tangency | exact | birth count | yes |
| fuzz/angular-velocity-68 | exact | measured DGT | no |
| fuzz/body-thrust-72 | exact | measured DGT | no |
| fuzz/line-force-66 | exact | measured DGT | yes |
| fuzz/torque-65 | exact | measured DGT | yes |
| fuzz/vector-force-64 | exact | measured DGT | yes |
| limits/wall-thin-extreme | exact | default | yes |
| limits/wall-thin-fast | exact | default | no |
| measure-contact/client/awake-count | exact | default | no |
| perf-baseline/client/empty | exact | default | yes |
| perf-baseline/empty | exact | default | yes |

## Additional native controls

These observations come from separate recordings. Several reuse a published source at a different residue. Their rows are excluded from the 626-scenario total.

| Recording | Sources | Exact | Within spread | Diverged | Incomplete | Full time coverage |
| --- | --- | --- | --- | --- | --- | --- |
| FUZZ phase controls | 26 | 9 | 0 | 17 | 0 | 26 |
| Callback and spin controls | 5 | 0 | 0 | 5 | 0 | 5 |
| Spring, residue 1 | 1 | 0 | 0 | 1 | 0 | 1 |
| Spring, residue 2 | 1 | 0 | 0 | 1 | 0 | 1 |
| Two-body clock, residue 0 | 4 | 0 | 0 | 4 | 0 | 4 |
| Two-body clock, residue 1 | 3 | 0 | 0 | 3 | 0 | 3 |
| Two-body clock, residue 2 | 2 | 0 | 0 | 2 | 0 | 2 |

## Published scenarios

The first PH identifies the earliest verified difference. The JSON includes the side, quantity, observed values, event counts, native reference and effective phase for each role.

| Scenario | Status | Clock input | Coverage | First PH | Max position (studs) | Roblox spread (studs) |
| --- | --- | --- | --- | --- | --- | --- |
| events/fall-height | incomplete | default | partial | — | 0.25 | 0.75 |
| characters/belt-boarding | incomplete | default | partial | — | 0 | 0 |
| characters/box-jump | incomplete | default | partial | — | 0 | 0 |
| characters/ferry-passenger | incomplete | default | partial | — | 0 | 0 |
| characters/ledge-to-floor | incomplete | default | partial | — | 0 | 0 |
| characters/loose-limbs-stairs | incomplete | default | partial | — | 0 | 0 |
| characters/pressure-push | incomplete | default | partial | — | 0 | 0 |
| characters/r15-corner-walk | incomplete | default | partial | — | 0 | 0 |
| characters/r6-corner-walk | incomplete | default | partial | — | 0 | 0 |
| characters/slope-summit | incomplete | default | partial | — | 0 | 0 |
| characters/socket-ragdoll | incomplete | default | partial | — | 0 | 0 |
| characters/staircase | incomplete | default | partial | — | 0 | 0 |
| characters/tipping-seat | incomplete | default | partial | — | 0 | 0 |
| events/explosion-bounds | incomplete | default | partial | — | 0 | 0 |
| events/explosion-crater | incomplete | default | partial | — | 0 | 0 |
| events/explosion-entry | incomplete | default | partial | — | 0 | 0 |
| events/explosion-range | incomplete | default | partial | — | 0 | 0 |
| events/inertia | incomplete | default | partial | — | 0 | 0 |
| events/touch-interest | incomplete | default | partial | — | 0 | 0 |
| events/touch-lifecycle | incomplete | default | partial | — | 0 | 0 |
| events/touch-query | incomplete | default | partial | — | 0 | 0 |
| events/touch-solids | incomplete | default | partial | — | 0 | 0 |
| games/balancing-tray | incomplete | default | partial | — | 0 | 0 |
| games/block-extraction | incomplete | default | partial | — | 0 | 0 |
| games/domino-fork | incomplete | default | partial | — | 0 | 0 |
| games/domino-lane | incomplete | default | partial | — | 0 | 0 |
| games/domino-spiral | incomplete | default | partial | — | 0 | 0 |
| games/drop-through-gates | incomplete | default | partial | — | 0 | 0 |
| games/knockback-ring | incomplete | default | partial | — | 0 | 0 |
| games/marble-switchback | incomplete | default | partial | — | 0 | 0 |
| games/mini-golf-bank | incomplete | default | partial | — | 0 | 0 |
| games/obstacle-lane | incomplete | default | partial | — | 0 | 0 |
| games/pendulum-cradle | incomplete | default | partial | — | 0 | 0 |
| games/platform-course | incomplete | default | partial | — | 0 | 0 |
| games/pool-break | incomplete | default | partial | — | 0 | 0 |
| games/servo-flipper | incomplete | default | partial | — | 0 | 0 |
| games/shuffleboard | incomplete | default | partial | — | 0 | 0 |
| games/ten-pin-lane | incomplete | default | partial | — | 0 | 0 |
| games/tilt-board | incomplete | default | partial | — | 0 | 0 |
| machines/belt-to-bin | incomplete | default | partial | — | 0 | 0 |
| machines/bridge-load-release | incomplete | default | partial | — | 0 | 0 |
| machines/counterweight-scoop | incomplete | default | partial | — | 0 | 0 |
| machines/drawbridge-crossing | incomplete | default | partial | — | 0 | 0 |
| machines/marble-release-line | incomplete | default | partial | — | 0 | 0 |
| machines/pendulum-bricks | incomplete | default | partial | — | 0 | 0 |
| machines/pressure-platform | incomplete | default | partial | — | 0 | 0 |
| machines/reciprocating-pusher | incomplete | default | partial | — | 0 | 0 |
| machines/rotor-pendulum | incomplete | default | partial | — | 0 | 0 |
| machines/winch-basket | incomplete | default | partial | — | 0 | 0 |
| measure-humanoid/climb-attach-range | incomplete | measured DGT | partial | — | 0 | 0 |
| measure-humanoid/climbing-gap-height | incomplete | measured DGT | partial | — | 0 | — |
| measure-humanoid/freefall-corners | incomplete | measured DGT | partial | — | 0 | — |
| measure-humanoid/idle-cost | incomplete | default | partial | — | — | — |
| measure-humanoid/leg-correction | incomplete | default | partial | — | — | — |
| measure-humanoid/scaling-joint-owner | incomplete | default | partial | — | — | — |
| measure-humanoid/slope-seam-dimensions | incomplete | measured DGT | partial | — | 0 | 0 |
| measure-humanoid/walking-cost | incomplete | measured DGT | partial | — | — | — |
| movers/rocket-terminal-step | incomplete | default | partial | — | — | — |
| perf-baseline/client/pile-0001-asleep | incomplete | default | partial | — | 0 | 0 |
| perf-baseline/client/pile-0010-asleep | incomplete | default | partial | — | 0 | 0 |
| perf-baseline/client/pile-0100-asleep | incomplete | default | partial | — | 0 | 0 |
| perf-baseline/client/pile-1000-asleep | incomplete | default | partial | — | 0 | 0 |
| perf-baseline/client/pile-3000-asleep | incomplete | default | partial | — | 0 | 0 |
| perf-baseline/pile-0001-asleep | incomplete | default | partial | — | 0 | 0 |
| perf-baseline/pile-0010-asleep | incomplete | default | partial | — | 0 | 0 |
| perf-baseline/pile-0100-asleep | incomplete | default | partial | — | 0 | 0 |
| perf-baseline/pile-1000-asleep | incomplete | default | partial | — | 0 | 0 |
| perf-baseline/pile-3000-asleep | incomplete | default | partial | — | 0 | 0 |
| seed/ramp | incomplete | default | partial | — | 0 | 0 |
| seed/stack | incomplete | default | partial | — | 0 | 0 |
| vehicles/banked-sled | incomplete | default | partial | — | 0 | 0 |
| vehicles/four-wheel-jump | incomplete | default | partial | — | 0 | 0 |
| vehicles/glider-approach | incomplete | default | partial | — | 0 | 0 |
| vehicles/guideway-shuttle | incomplete | default | partial | — | 0 | 0 |
| vehicles/ice-raft | incomplete | default | partial | — | 0 | 0 |
| vehicles/linked-carts | incomplete | default | partial | — | 0 | 0 |
| vehicles/rolling-drum-cart | incomplete | default | partial | — | 0 | 0 |
| vehicles/sprung-buggy | incomplete | default | partial | — | 0 | 0 |
| vehicles/towed-trailer | incomplete | default | partial | — | 0 | 0 |
| stacking/heavy-on-light | diverged | birth count | full | 80 | 594.225 | 0 |
| measure-humanoid/freefall-contact | diverged | default | full | 0 | 518.445 | 0.746099 |
| measure-humanoid/state-transitions | diverged | default | partial | 17 | 509.065 | 0.451538 |
| drop/small-cylinder-settling | diverged | default | partial | 280 | 497.668 | 78.4716 |
| drop/cornerwedge-scale-edge | diverged | default | partial | 56 | 496.776 | 60.5931 |
| drop/cylinder-scale-corner | diverged | default | partial | 8 | 496.677 | 3.40998 |
| drop/cylinder-scale-edge | diverged | default | partial | 8 | 495.963 | 1.84385 |
| drop/block-scale-corner | diverged | default | partial | 8 | 494.795 | 494.788 |
| drop/wedge-scale-corner | diverged | birth count | full | 7 | 494.791 | 0 |
| drop/wedge-scale-edge | diverged | birth count | full | 7 | 494.791 | 0 |
| drop/block-scale-edge | diverged | default | partial | 76 | 494.791 | 494.783 |
| drop/ball-scale-corner | diverged | default | partial | 5 | 493.229 | 3.71313 |
| drop/ball-scale-edge | diverged | default | full | 5 | 493.219 | 8.03522 |
| drop/cornerwedge-scale-corner | diverged | default | partial | 12 | 485.514 | 68.76 |
| chaos/brick-panel | diverged | default | partial | 40 | 333.711 | 16.0567 |
| chaos/tilting-tray | diverged | birth count | full | 37 | 255.329 | 0 |
| perf-baseline/chain-100 | diverged | default | partial | 174 | 175.431 | 105.628 |
| drop/tiny-ball-edge-clearance | diverged | default | full | 1 | 167.705 | 0.192794 |
| perf-baseline/client/chain-100 | diverged | default | full | 180 | 166.231 | 179.096 |
| drop/truss-corner-high | diverged | default | full | 130 | 120.239 | 12.9651 |
| chaos/mixed-stack | diverged | default | partial | 6 | 119.443 | 22.8187 |
| chaos/hundred-link-chain | diverged | default | partial | 66 | 98.4243 | 1.79097 |
| drop/truss-scale-corner | diverged | default | partial | 12 | 80.4886 | 1.33866 |
| measure-humanoid/body-height-scale | diverged | default | full | 28 | 69.8583 | 107.429 |
| measure-humanoid/standing-height | diverged | default | partial | 6 | 69.0854 | 1.4182 |
| drop/truss-scale-edge | diverged | default | partial | 90 | 65.6921 | 1.32224 |
| stacking/tower-thirty | diverged | birth count | full | 173 | 47.4803 | 0 |
| measure-humanoid/climbing | diverged | default | full | 42 | 47.0619 | 5.97271 |
| measure-contact/client/thin-wall | diverged | default | full | 1 | 46.0823 | 0 |
| drop/cornerwedge-corner-high | diverged | default | full | 1 | 37.2608 | 6.50539 |
| measure-humanoid/ragdoll-recovery | diverged | default | partial | 3 | 36.786 | 26.6648 |
| measure-contact/tower-mass | diverged | default | partial | 32 | 33.0542 | 24.0792 |
| measure-contact/client/tower-mass | diverged | default | full | 32 | 32.7427 | 32.9203 |
| perf/pile-3000 | diverged | default | partial | 300 | 30.7232 | 0.775207 |
| measure-humanoid/standing-dimensions | diverged | default | partial | 1 | 27.4049 | 0.260421 |
| perf-baseline/tower-ten-high | diverged | default | partial | 320 | 27.1543 | 53.5344 |
| drop/cylinder-scale-face | diverged | default | partial | 12 | 25.8392 | 37.8032 |
| shapes/wedge-on-cylinder | diverged | default | full | 66 | 25.4537 | 39.8663 |
| stacking/ten-cube-drift | diverged | default | partial | 320 | 25.1686 | 25.2157 |
| measure-humanoid/death-ragdoll | diverged | default | full | 33 | 25.1585 | 4.43625 |
| characters/crowd-crossing | diverged | default | partial | 69 | 24.9215 | 4.14116 |
| machines/spring-marble-hop | diverged | default | partial | 15 | 24.8517 | 25.9499 |
| assemblies/pivot-falling-model | diverged | default | full | 87 | 23.7045 | 23.7045 |
| perf-baseline/client/vehicle-suspension | diverged | default | full | 180 | 23.0333 | 41.3133 |
| perf/pile-1000 | diverged | default | partial | 300 | 22.6421 | 1.01112 |
| measure-humanoid/traction-inertia | diverged | default | partial | 22 | 20.1563 | 20.5031 |
| shapes/cylinder-on-truss | diverged | default | full | 1 | 18.6874 | 0.188956 |
| measure-humanoid/vertical-reach | diverged | default | partial | 6 | 15.9844 | 15.1719 |
| shapes/cornerwedge-on-cylinder | diverged | default | partial | 65 | 15.9588 | 12.2204 |
| shapes/cylinder-on-ball | diverged | default | full | 1 | 15.9511 | 2.27161 |
| measure-humanoid/external-forces | diverged | default | partial | 31 | 15.7355 | 0.779481 |
| measure-humanoid/truss-release | diverged | default | partial | 1 | 15.1861 | 15.1941 |
| perf-baseline/vehicle-suspension | diverged | default | partial | 156 | 15.111 | 8.86638 |
| measure-contact/overlap-exit | diverged | default | partial | 1 | 14.5613 | 1.92178 |
| measure-contact/client/overlap-exit | diverged | default | full | 1 | 14.5613 | 0 |
| chaos/funnel-pour | diverged | default | partial | 24 | 13.2003 | 5.70933 |
| machines/two-stage-chute | diverged | birth count | full | 165 | 11.7255 | 0 |
| chaos/settling-shelves | diverged | default | partial | 5 | 11.2723 | 6.81854 |
| measure-humanoid/floor-footprint | diverged | default | partial | 2 | 10.527 | 5.35302 |
| games/peg-board | diverged | birth count | full | 29 | 9.67705 | 0 |
| measure-contact/drop-shapes | diverged | default | partial | 239 | 9.31866 | 13.7729 |
| shapes/block-on-cylinder | diverged | default | full | 1 | 9.28863 | 0.00681258 |
| shapes/truss-on-cylinder | diverged | default | full | 1 | 9.28863 | 0.710369 |
| measure-contact/client/drop-shapes | diverged | default | full | 8 | 9.10661 | 0 |
| assemblies/teleport-tip | diverged | default | full | 5 | 8.97453 | 8.97453 |
| measure-humanoid/walking | diverged | default | partial | 0 | 8.77036 | 3.10435 |
| drop/block-corner-high | diverged | default | full | 2 | 8.60189 | 6.28231 |
| drop/wedge-corner-high | diverged | birth count | full | 42 | 8.55123 | 0 |
| perf-baseline/blast-500 | diverged | default | full | 150 | 8.38386 | 10.7893 |
| stacking/settled-tower-side-impulse | diverged | default | full | 156 | 8.10626 | 7.2346 |
| measure-humanoid/speed-boundaries | diverged | default | full | 3 | 8.00005 | 8.00111 |
| games/cargo-separation | diverged | default | partial | 53 | 7.55728 | 4.92999 |
| perf-baseline/movers-grouped | diverged | default | full | 120 | 7.49446 | 7.87602 |
| drop/wedge-edge-high | diverged | default | full | 1 | 7.27965 | 2.89873 |
| measure-humanoid/client/upright-diagonal | diverged | default | full | 0 | 7.2588 | 0 |
| measure-humanoid/death-collision | diverged | default | partial | 4 | 7.0166 | 8.7466 |
| shapes/cylinder-on-cylinder | diverged | default | full | 1 | 6.96271 | 0.605046 |
| shapes/cylinder-cap-plate | diverged | default | partial | 20 | 6.60811 | 0.2071 |
| measure-constraints/animation-joint | diverged | default | partial | 8 | 6.52104 | 2.44593 |
| drop/block-edge-high | diverged | birth count | full | 46 | 6.13413 | 0 |
| drop/cornerwedge-edge-high | diverged | default | full | 1 | 5.70792 | 4.9689 |
| assemblies/compound-weld | diverged | default | partial | 125 | 5.67673 | 4.11713 |
| assemblies/compound-weldconstraint | diverged | birth count | full | 1 | 5.62175 | 0 |
| measure-humanoid/wall-oblique | diverged | default | partial | 36 | 5.30582 | 0.266669 |
| measure-humanoid/client/wall-oblique | diverged | default | full | 36 | 5.27905 | 0 |
| vehicles/crawler-steps | diverged | birth count | full | 54 | 5.23849 | 0 |
| machines/surface-motion-sorter | diverged | birth count | full | 62 | 5.12468 | 0 |
| drop/ball-edge-low | diverged | default | full | 2 | 4.98376 | 2.46008 |
| chaos/crossing-streams | diverged | birth count | full | 47 | 4.95118 | 0 |
| drop/cylinder-corner-high | diverged | default | full | 1 | 4.94209 | 3.03036 |
| gravity/weld-massless | diverged | default | full | 7 | 4.84067 | 3.9889 |
| measure-contact/rebound-height | diverged | default | full | 1 | 4.79552 | 1.52723 |
| filters/no-collision-insert-after-rest | diverged | default | full | 1 | 4.77824 | 2.80924 |
| drop/truss-scale-face | diverged | birth count | full | 5 | 4.71788 | 0 |
| games/swing-gate-relay | diverged | birth count | full | 1 | 4.70666 | 0 |
| shapes/cornerwedge-on-ball | diverged | default | full | 1 | 4.70029 | 0.116326 |
| measure-humanoid/seats | diverged | default | partial | 2 | 4.56207 | 4.56207 |
| measure-humanoid/speed-events | diverged | default | partial | 5 | 4.47533 | 0.590797 |
| perf-baseline/client/blast-500 | diverged | default | full | 150 | 4.35598 | 4.02536 |
| vehicles/sail-cart | diverged | default | partial | 220 | 4.30699 | 1.30526 |
| sleep/remove-support | diverged | default | partial | 1 | 4.20309 | 1.73183 |
| drop/truss-flat-high | diverged | default | full | 1 | 4.04044 | 1.57979 |
| measure-humanoid/client/speed-events | diverged | default | full | 5 | 4.0393 | 0 |
| measure-constraints/springs-and-lengths | diverged | default | partial | 1 | 3.8898 | 0.583181 |
| assemblies/reroot-priority | diverged | default | partial | 1 | 3.72759 | 1.93551 |
| games/tilt-switchback | diverged | default | full | 1 | 3.67923 | 0 |
| filters/disable-floor | diverged | default | full | 1 | 3.62452 | 2.97101 |
| perf-baseline/bowl-100 | diverged | default | full | 180 | 3.60239 | 4.42154 |
| measure-contact/client/rebound-height | diverged | default | full | 145 | 3.28679 | 3.26995 |
| measure-humanoid/r15-scaling-layout | diverged | default | partial | 1 | 3.25579 | 3.48843 |
| measure-contact/step-reversal | diverged | default | full | 1 | 3.21488 | 2.90004 |
| bounce/weights-body-dominant | diverged | default | partial | 94 | 3.15141 | 2.73165 |
| drop/ball-edge-high | diverged | default | full | 7 | 3.07581 | 2.77099 |
| stacking/offset-eight | diverged | birth count | full | 174 | 3.0457 | 0 |
| gravity/spin-principal | diverged | default | partial | 1 | 3.02815 | 1.9075 |
| drop/ball-corner-high | diverged | default | full | 1 | 3.01818 | 14.4885 |
| measure-contact/step-birth | diverged | default | partial | 1 | 2.97519 | 2.69675 |
| gravity/gravity-off-midflight | diverged | birth count | full | 24 | 2.91577 | 0 |
| measure-contact/client/step-birth | diverged | default | full | 15 | 2.90035 | 0 |
| perf/dominoes-500 | diverged | default | partial | 300 | 2.81951 | 2.80656 |
| filters/no-collision-enabled | diverged | default | full | 1 | 2.81699 | 0.987814 |
| drop/cylinder-edge-high | diverged | birth count | full | 46 | 2.79527 | 0 |
| measure-humanoid/climbing-seams | diverged | default | partial | 2 | 2.7698 | 20.3358 |
| measure-contact/incline | diverged | default | full | 1 | 2.7582 | 0.890301 |
| chaos/welded-clusters | diverged | default | partial | 26 | 2.69386 | 3.1728 |
| filters/exclusion-neighbour | diverged | default | full | 1 | 2.63849 | 0.654001 |
| drop/ball-corner-low | diverged | default | partial | 1 | 2.61779 | 2.16886 |
| shapes/cylinder-on-wedge | diverged | default | full | 66 | 2.59456 | 3.04966 |
| shapes/wedge-on-ball | diverged | default | full | 66 | 2.57812 | 7.93356 |
| drop/wedge-flat-high | diverged | birth count | full | 45 | 2.55974 | 0 |
| drop/wedge-scale-face | diverged | birth count | full | 5 | 2.55974 | 0 |
| measure-contact/client/step-reversal | diverged | default | full | 1 | 2.54 | 0 |
| friction/ramp-threshold-high | diverged | default | full | 1 | 2.53211 | 0.69648 |
| events/touch-impact | diverged | default | partial | 12 | 2.5182 | 2.50861 |
| filters/groups-pass | diverged | default | partial | 1 | 2.48998 | 0.664251 |
| perf/bowl-200 | diverged | default | partial | 60 | 2.46995 | 28.4614 |
| drop/truss-edge-high | diverged | default | full | 130 | 2.43058 | 49.9056 |
| perf-baseline/bowl-1000 | diverged | default | full | 180 | 2.40032 | 3.16703 |
| rolling/slip-to-roll | diverged | default | full | 1 | 2.38175 | 0.141474 |
| shapes/ball-on-ball | diverged | default | full | 1 | 2.35289 | 0 |
| rolling/cylinder-slope-short-edge | diverged | default | partial | 2 | 2.25854 | 3.39687 |
| measure-contact/client/incline | diverged | default | full | 1 | 2.22618 | 1.45672 |
| fuzz/rod-constraint-58 | diverged | measured DGT | full | 1 | 2.14708 | 0 |
| rolling/cylinder-slope-steep | diverged | default | partial | 2 | 2.12846 | 0.936171 |
| measure-humanoid/awake-state-machine | diverged | default | partial | 0 | 2.00588 | 0.0783444 |
| measure-humanoid/client/awake-state-machine | diverged | default | full | 1 | 2.00587 | 0 |
| gravity/upward-speed-bands | diverged | default | partial | 1 | 2.00286 | 1.46733 |
| assemblies/teleport-root | diverged | default | full | 1 | 1.96525 | 1.25695 |
| measure-humanoid/client/speed-boundaries | diverged | default | full | 2 | 1.95861 | 0 |
| machines/animated-bin-loader | diverged | birth count | full | 63 | 1.91928 | 0 |
| perf-baseline/client/movers-grouped | diverged | default | partial | 1 | 1.91815 | 1.44975 |
| drop/cornerwedge-flat-high | diverged | default | partial | 45 | 1.90902 | 1.79707 |
| bounce/weights-equal | diverged | default | full | 1 | 1.894 | 1.50597 |
| drop/cylinder-flat-high | diverged | default | partial | 1 | 1.83933 | 1.79846 |
| gravity/weld-off-centre | diverged | default | full | 3 | 1.7665 | 0.796199 |
| measure-contact/client/step-stall | diverged | default | full | 6 | 1.76 | 0 |
| drop/block-flat-high | diverged | default | partial | 1 | 1.75758 | 1.58958 |
| stacking/tapered-thirty | diverged | birth count | full | 1 | 1.75254 | 0 |
| drop/cornerwedge-scale-face | diverged | default | full | 89 | 1.7454 | 1.81899 |
| gravity/velocity-before-parent | diverged | default | full | 1 | 1.64245 | 1.51466 |
| measure-contact/step-flight | diverged | default | full | 1 | 1.635 | 1.66566 |
| measure-contact/step-stall | diverged | default | partial | 1 | 1.63334 | 1.22998 |
| measure-humanoid/impulse-transfer | diverged | default | partial | 1 | 1.62565 | 0.542252 |
| measure-constraints/joint-membership | diverged | default | partial | 1 | 1.59524 | 1.22252 |
| perf-baseline/client/bowl-100 | diverged | default | full | 180 | 1.58422 | 1.88662 |
| measure-humanoid/slopes-steps | diverged | default | partial | 1 | 1.56268 | 0.944687 |
| bounce/materials-plastic | diverged | default | full | 1 | 1.55161 | 0.309969 |
| measure-contact/rebound-grid | diverged | default | full | 4 | 1.53848 | 1.7231 |
| rolling/ball-slope-steep | diverged | default | full | 2 | 1.50956 | 0.924092 |
| bounce/ball-on-ball-glancing | diverged | default | partial | 7 | 1.50356 | 1.54948 |
| filters/groups-switch | diverged | default | full | 1 | 1.47484 | 0.830245 |
| gravity/velocity-after-parent | diverged | default | full | 1 | 1.45497 | 0.962182 |
| measure-contact/client/rolling-spin | diverged | default | full | 180 | 1.41219 | 2.73352 |
| drop/cornerwedge-corner-low | diverged | default | partial | 1 | 1.39573 | 0.350424 |
| rolling/cylinder-axis-downhill | diverged | default | partial | 1 | 1.35796 | 0.49361 |
| gravity/thrown-apex | diverged | default | partial | 4 | 1.34321 | 0.888011 |
| measure-contact/rebound-threshold | diverged | default | full | 1 | 1.33227 | 1.9712 |
| drop/block-scale-face | diverged | default | partial | 1 | 1.30459 | 1.42231 |
| measure-contact/rebound-cutoff | diverged | default | full | 1 | 1.30405 | 1.70325 |
| gravity/gravity-increased-midflight | diverged | birth count | full | 24 | 1.27672 | 0 |
| bounce/materials-limestone | diverged | default | full | 1 | 1.25645 | 0.43659 |
| bounce/materials-salt | diverged | default | full | 1 | 1.24195 | 0.878813 |
| stacking/tower-twelve | diverged | birth count | full | 1 | 1.22851 | 0 |
| measure-contact/rolling-spin | diverged | default | full | 180 | 1.22396 | 2.5672 |
| rolling/ball-slope-short-edge | diverged | default | partial | 2 | 1.22085 | 2.67007 |
| perf-baseline/client/tower-ten-high | diverged | default | partial | 320 | 1.2207 | 1.4174 |
| shapes/cornerwedge-empty-half | diverged | default | full | 15 | 1.19746 | 0.547659 |
| bounce/materials-foil | diverged | default | full | 1 | 1.18554 | 0.919688 |
| drop/ball-flat-high | diverged | default | partial | 1 | 1.18042 | 2.78249 |
| measure-humanoid/jump-arc | diverged | default | partial | 2 | 1.18023 | 2.72459 |
| shapes/cylinder-rim-plate | diverged | default | partial | 1 | 1.17739 | 0.65637 |
| drop/block-corner-low | diverged | default | full | 5 | 1.17438 | 0.184498 |
| measure-contact/client/step-flight | diverged | default | full | 1 | 1.16833 | 0 |
| shapes/block-on-ball | diverged | default | full | 2 | 1.1667 | 0 |
| shapes/truss-on-ball | diverged | default | full | 2 | 1.1667 | 0.528381 |
| gravity/high-gravity | diverged | birth count | full | 36 | 1.13918 | 0 |
| measure-constraints/pair-collision | diverged | default | full | 1 | 1.12239 | 1.12489 |
| shapes/ball-on-cylinder | diverged | default | full | 1 | 1.12204 | 0.229119 |
| assemblies/release-anchored-tip | diverged | default | full | 24 | 1.11041 | 0.797066 |
| stacking/offset-three | diverged | default | partial | 174 | 1.0989 | 0.322768 |
| gravity/impulse-position-centre | diverged | default | partial | 23 | 1.09739 | 1.8434 |
| shapes/cylinder-on-cornerwedge | diverged | default | full | 1 | 1.06709 | 1.49043 |
| measure-contact/client/rebound-cutoff | diverged | default | full | 1 | 1.06453 | 1.46373 |
| perf-baseline/client/bowl-1000 | diverged | default | full | 180 | 1.0589 | 2.36111 |
| machines/pallet-wake-transfer | diverged | birth count | full | 149 | 1.05703 | 0 |
| rolling/cylinder-floor | diverged | default | full | 1 | 1.05445 | 0.347033 |
| measure-constraints/control-edge-cases | diverged | default | partial | 1 | 1.04243 | 0.522241 |
| shapes/wedge-empty-half | diverged | default | partial | 12 | 1.04161 | 1.24582 |
| shapes/cylinder-on-block | diverged | default | full | 1 | 1.03469 | 0.0836363 |
| filters/groups-collide | diverged | default | partial | 1 | 1.01296 | 0.40979 |
| filters/enable-floor | diverged | default | full | 1 | 1.01025 | 0.336773 |
| filters/no-collision-released | diverged | default | full | 1 | 1.01025 | 0.336773 |
| filters/solid-touch-ended | diverged | default | partial | 1 | 1.01025 | 0.462115 |
| fuzz/body-position-75 | diverged | measured DGT | full | 1 | 1.00427 | 0 |
| shapes/block-on-cornerwedge | diverged | default | full | 1 | 0.977667 | 0.0633963 |
| shapes/truss-on-cornerwedge | diverged | default | full | 1 | 0.977667 | 0.199899 |
| shapes/truss-on-wedge | diverged | default | full | 1 | 0.977667 | 1.03591 |
| shapes/block-on-truss | diverged | default | full | 1 | 0.976263 | 0.00022909 |
| shapes/truss-on-truss | diverged | default | full | 1 | 0.976263 | 1.03608 |
| shapes/wedge-on-cornerwedge | diverged | default | full | 1 | 0.975468 | 0.24827 |
| shapes/wedge-on-block | diverged | default | full | 1 | 0.975384 | 0.24827 |
| rolling/cylinder-wall | diverged | default | full | 1 | 0.974502 | 0.347034 |
| shapes/block-on-block | diverged | default | full | 1 | 0.973709 | 0 |
| shapes/cornerwedge-on-truss | diverged | default | full | 1 | 0.969343 | 0.0632823 |
| shapes/cornerwedge-on-block | diverged | default | full | 1 | 0.96832 | 0.0675303 |
| shapes/cornerwedge-on-wedge | diverged | default | full | 1 | 0.968319 | 0.127224 |
| measure-humanoid/platforms | diverged | default | full | 28 | 0.961748 | 1.03423 |
| measure-humanoid/upright-response | diverged | default | partial | 0 | 0.961719 | 1.02911 |
| friction/ramp-threshold-medium | diverged | birth count | full | 1 | 0.958978 | 0 |
| shapes/ball-on-truss | diverged | default | full | 2 | 0.953172 | 0.0431869 |
| shapes/ball-on-cornerwedge | diverged | default | full | 2 | 0.953169 | 0 |
| shapes/ball-on-wedge | diverged | default | full | 2 | 0.953169 | 0 |
| shapes/ball-on-block | diverged | default | full | 2 | 0.953169 | 0.0506259 |
| bounce/weights-both-zero | diverged | default | full | 2 | 0.940125 | 0.89925 |
| rolling/cylinder-slope-shallow | diverged | default | full | 1 | 0.924517 | 0.154676 |
| shapes/truss-on-block | diverged | default | full | 1 | 0.906311 | 0.14902 |
| characters/trapdoor-belt | diverged | birth count | full | 35 | 0.90605 | 0 |
| measure-constraints/servo-and-stops | diverged | default | partial | 1 | 0.904392 | 0.409495 |
| shapes/wedge-on-truss | diverged | default | partial | 1 | 0.8942 | 0.198665 |
| seed/ball-drop | diverged | default | full | 1 | 0.88994 | 0.504114 |
| gravity/impulse-centre | diverged | default | partial | 39 | 0.883756 | 1.66213 |
| measure-contact/thin-wall | diverged | default | full | 24 | 0.875 | 46.4823 |
| games/late-entry-bell | diverged | default | full | 40 | 0.872 | 0 |
| sleep/gravity-from-zero | diverged | measured DGT | full | 80 | 0.861927 | 0 |
| perf/pile-100 | diverged | default | partial | 45 | 0.846887 | 0.683967 |
| measure-constraints/legacy-movers | diverged | default | partial | 1 | 0.825134 | 0.984206 |
| bounce/custom-elastic | diverged | default | partial | 3 | 0.820576 | 1.05995 |
| machines/parcel-dispatch | diverged | default | full | 2 | 0.817358 | 0 |
| measure-constraints/alignment | diverged | default | partial | 1 | 0.815132 | 0.249973 |
| shapes/cornerwedge-on-cornerwedge | diverged | default | full | 1 | 0.805529 | 0.558826 |
| gravity/spin-oblique | diverged | default | partial | 1 | 0.801507 | 1.03307 |
| shapes/block-on-wedge | diverged | default | partial | 1 | 0.801335 | 0.602546 |
| measure-contact/moving-base | diverged | default | full | 1 | 0.782862 | 0.664198 |
| kinematic/velocity-drag-free | diverged | default | full | 1 | 0.776396 | 0.251976 |
| machines/overhead-pickup | diverged | birth count | full | 86 | 0.77126 | 0 |
| friction/ramp-threshold-low | diverged | default | full | 1 | 0.760617 | 0.53337 |
| gravity/shared-clock-sizes | diverged | default | partial | 4 | 0.74939 | 1.21345 |
| limits/destroy-height-write | diverged | default | partial | 1 | 0.735748 | 0.735748 |
| gravity/collidable-flight-control | diverged | birth count | full | 28 | 0.728836 | 0 |
| sleep/wake-property | diverged | measured DGT | full | 10 | 0.718746 | 0 |
| perf-baseline/pile-3000-fall | diverged | default | full | 120 | 0.688605 | 1.09341 |
| drop/ball-scale-face | diverged | default | full | 5 | 0.657372 | 1.83937 |
| assemblies/anchor-moving-tip | diverged | default | full | 10 | 0.653984 | 0.653992 |
| gravity/default-flight | diverged | birth count | full | 27 | 0.653961 | 0 |
| games/selective-barrier | diverged | birth count | full | 2 | 0.648256 | 0 |
| assemblies/break-weld-in-flight | diverged | default | full | 1 | 0.604392 | 4.27752 |
| kinematic/descending-floor | diverged | default | full | 1 | 0.592633 | 1.21663 |
| perf-baseline/client/pile-0100-fall | diverged | default | partial | 119 | 0.582469 | 0.570846 |
| limits/destroy-height-default | diverged | default | partial | 6 | 0.572251 | 0.694885 |
| perf-baseline/pile-1000-fall | diverged | default | full | 120 | 0.570206 | 0.553175 |
| drop/cornerwedge-edge-low | diverged | default | full | 2 | 0.570205 | 0.283729 |
| limits/thin-wall-starting-phase | diverged | default | partial | 1 | 0.564302 | 0.498113 |
| friction/slide-marble | diverged | default | partial | 1 | 0.561719 | 0.558149 |
| friction/slide-mud | diverged | default | partial | 1 | 0.560255 | 0.544048 |
| perf/pile-10 | diverged | default | partial | 45 | 0.551573 | 0.608048 |
| measure-humanoid/client/traction-inertia | diverged | default | full | 2 | 0.546793 | 0 |
| measure-contact/client/moving-base | diverged | default | full | 1 | 0.546772 | 0.711823 |
| limits/destroy-height-assembly | diverged | default | partial | 1 | 0.531403 | 1.01166 |
| measure-constraints/velocity-movers | diverged | default | full | 1 | 0.528427 | 0.210536 |
| machines/part-fit-preview | diverged | default | full | 1 | 0.526816 | 0 |
| bounce/weights-floor-zero | diverged | default | partial | 8 | 0.525959 | 1.17594 |
| measure-constraints/joint-axes | diverged | default | partial | 1 | 0.524209 | 0.584885 |
| bounce/materials-leather | diverged | default | full | 1 | 0.513667 | 1.68823 |
| limits/wall-thick-fast | diverged | default | partial | 1 | 0.512536 | 0.00000575 |
| measure-contact/slide-grid | diverged | default | partial | 1 | 0.502569 | 0.501682 |
| measure-humanoid/height-down | diverged | default | partial | 7 | 0.494823 | 0.310832 |
| limits/very-heavy | diverged | default | partial | 10 | 0.4905 | 0.613125 |
| measure-humanoid/client/death-collision | diverged | default | full | 6 | 0.488129 | 0 |
| friction/slide-forcefield | diverged | default | partial | 1 | 0.477947 | 0.356626 |
| friction/slide-fabric | diverged | default | partial | 1 | 0.473403 | 0.352292 |
| friction/slide-glacier | diverged | default | partial | 1 | 0.469345 | 0.197933 |
| perf-baseline/pile-0001-fall | diverged | default | full | 120 | 0.46659 | 0.531375 |
| gravity/impulse-angular | diverged | birth count | full | 9 | 0.463146 | 0 |
| measure-humanoid/jump-gravity | diverged | default | partial | 2 | 0.446228 | 0.316948 |
| movers/legacy-default-gains | diverged | default | full | 1 | 0.445787 | 0.455828 |
| drop/wedge-edge-low | diverged | default | full | 8 | 0.443551 | 0.1744 |
| measure-constraints/rocket-propulsion | diverged | default | full | 6 | 0.440094 | 6.77773 |
| friction/slide-concrete | diverged | default | partial | 1 | 0.430536 | 0.290288 |
| drop/wedge-corner-low | diverged | default | partial | 1 | 0.429846 | 0.235031 |
| shapes/wedge-on-wedge | diverged | default | full | 1 | 0.428232 | 0.203305 |
| perf-baseline/pile-0100-fall | diverged | default | full | 120 | 0.425781 | 0.592687 |
| measure-constraints/driven-joints | diverged | default | partial | 1 | 0.418422 | 0.4786 |
| drop/block-edge-low | diverged | birth count | full | 7 | 0.409292 | 0 |
| bounce/ball-on-ball-centred | diverged | default | partial | 5 | 0.403876 | 0.406186 |
| limits/very-light | diverged | default | partial | 1 | 0.391343 | 0.684656 |
| friction/slide-ceramictiles | diverged | default | full | 1 | 0.379017 | 0.383924 |
| friction/slide-carpet | diverged | default | full | 1 | 0.378487 | 0.350846 |
| events/touch-phases | diverged | default | partial | 18 | 0.375 | 0.3 |
| friction/slide-leather | diverged | default | full | 1 | 0.37221 | 0.538735 |
| stacking/pyramid-five | diverged | default | full | 1 | 0.371438 | 0.0953751 |
| friction/slide-ice | diverged | default | full | 1 | 0.363161 | 0.603201 |
| friction/slide-ground | diverged | default | full | 1 | 0.359913 | 0.463673 |
| limits/wall-thin-slow | diverged | default | full | 4 | 0.35 | 0.40677 |
| fuzz/plane-constraint-60 | diverged | measured DGT | full | 1 | 0.349582 | 0 |
| rolling/ball-floor | diverged | default | full | 2 | 0.349416 | 0.349545 |
| friction/slide-pavement | diverged | default | full | 1 | 0.344608 | 0.221386 |
| friction/slide-smoothplastic | diverged | default | partial | 1 | 0.343864 | 0.556975 |
| events/explosion-pulse | diverged | default | partial | 4 | 0.342713 | 0.342654 |
| friction/slide-plaster | diverged | default | full | 1 | 0.339796 | 0.354896 |
| friction/slide-cardboard | diverged | default | partial | 1 | 0.337905 | 0.33322 |
| friction/slide-glass | diverged | default | full | 1 | 0.337282 | 0.29047 |
| rolling/ball-slope-shallow | diverged | default | full | 1 | 0.336875 | 0.269932 |
| measure-constraints/alignment-gains | diverged | default | partial | 1 | 0.332366 | 1.63875 |
| friction/slide-roofshingles | diverged | default | full | 1 | 0.330164 | 0.315528 |
| friction/slide-cobblestone | diverged | default | full | 1 | 0.328702 | 0.359958 |
| bounce/weights-floor-dominant | diverged | default | full | 1 | 0.327 | 0.940125 |
| rolling/ball-wall | diverged | default | full | 2 | 0.32409 | 0.349285 |
| friction/slide-granite | diverged | default | full | 1 | 0.317445 | 0.292717 |
| friction/slide-pebble | diverged | default | full | 1 | 0.317445 | 0.236735 |
| friction/slide-slate | diverged | default | full | 1 | 0.317445 | 0.221162 |
| measure-constraints/axis-and-defaults | diverged | default | partial | 1 | 0.316717 | 0.150001 |
| friction/slide-brick | diverged | default | full | 1 | 0.314665 | 0.316518 |
| gravity/impulse-position-offset | diverged | birth count | full | 9 | 0.313305 | 0 |
| measure-humanoid/client/upright-response | diverged | default | full | 0 | 0.309967 | 0 |
| friction/slide-woodplanks | diverged | default | full | 1 | 0.306907 | 0.312941 |
| friction/slide-grass | diverged | default | full | 1 | 0.306428 | 0.493128 |
| friction/slide-foil | diverged | default | full | 1 | 0.305679 | 0.25005 |
| drop/cylinder-corner-low | diverged | default | full | 1 | 0.305418 | 0.297383 |
| friction/slide-salt | diverged | default | full | 1 | 0.304238 | 0.948431 |
| movers/look-at-goal | diverged | default | partial | 0 | 0.302815 | 0.0112214 |
| friction/slide-basalt | diverged | default | full | 1 | 0.29966 | 0.291568 |
| friction/side-push-concrete | diverged | default | partial | 1 | 0.29895 | 0.328258 |
| friction/slide-snow | diverged | default | partial | 1 | 0.293705 | 0.229672 |
| measure-humanoid/traction-law | diverged | default | partial | 24 | 0.290844 | 36.5245 |
| friction/slide-asphalt | diverged | default | partial | 1 | 0.290832 | 0.328082 |
| friction/slide-clayrooftiles | diverged | default | full | 1 | 0.289166 | 0.38548 |
| friction/slide-leafygrass | diverged | default | full | 1 | 0.287409 | 0.458587 |
| friction/spinning-top-rough | diverged | default | partial | 169 | 0.287196 | 0.286277 |
| assemblies/two-compounds-weldconstraint | diverged | default | partial | 3 | 0.286963 | 0.27694 |
| stacking/tower-five | diverged | default | full | 1 | 0.285591 | 0.0673401 |
| drop/wedge-flat-low | diverged | birth count | full | 5 | 0.278713 | 0 |
| perf-baseline/client/pile-3000-fall | diverged | default | full | 120 | 0.275906 | 0.667022 |
| measure-constraints/applied-forces | diverged | default | full | 2 | 0.274892 | 0.549888 |
| measure-humanoid/air-braking | diverged | default | partial | 1 | 0.266754 | 0.533401 |
| friction/weights-floor-dominant | diverged | default | full | 1 | 0.265527 | 0.382869 |
| measure-constraints/slack-winch | diverged | default | partial | 3 | 0.252083 | 1.51561 |
| friction/slide-wood | diverged | default | full | 1 | 0.250047 | 0.20089 |
| assemblies/two-compounds-weld | diverged | default | full | 26 | 0.250001 | 0.408937 |
| friction/slide-plastic | diverged | default | partial | 1 | 0.247975 | 0.494896 |
| vehicles/floating-axle-hauler | diverged | birth count | full | 170 | 0.247316 | 0 |
| friction/weights-body-dominant | diverged | default | full | 1 | 0.246369 | 0.253238 |
| perf-baseline/client/pile-1000-fall | diverged | default | full | 120 | 0.246267 | 0.35425 |
| perf-baseline/pile-0010-fall | diverged | default | partial | 119 | 0.24525 | 0.639532 |
| friction/slide-crackedlava | diverged | default | full | 1 | 0.23857 | 0.315894 |
| games/putt-replay | diverged | default | full | 8 | 0.23447 | 0 |
| perf-baseline/client/pile-0001-fall | diverged | default | full | 120 | 0.233669 | 0.611345 |
| drop/truss-edge-low | diverged | default | partial | 6 | 0.233523 | 0.277863 |
| bounce/ball-on-ball-unequal-radii | diverged | default | full | 2 | 0.226359 | 0.102271 |
| friction/spinning-top-slick | diverged | default | full | 1 | 0.224867 | 0.0545907 |
| measure-contact/client/sleep-writes | diverged | default | full | 1 | 0.22143 | 0 |
| fuzz/rocket-propulsion-77 | diverged | measured DGT | full | 1 | 0.213263 | 0 |
| drop/block-flat-low | diverged | default | full | 5 | 0.208986 | 0.0919688 |
| drop/truss-corner-low | diverged | default | full | 7 | 0.206475 | 0.339733 |
| drop/truss-flat-low | diverged | default | full | 1 | 0.204375 | 0.194156 |
| bounce/custom-partial | diverged | default | full | 1 | 0.204375 | 0.8175 |
| drop/cylinder-flat-low | diverged | default | full | 1 | 0.204375 | 0.0929546 |
| stacking/moderate-ratio | diverged | birth count | full | 1 | 0.203509 | 0 |
| measure-humanoid/dead-speed-reentry | diverged | default | full | 0 | 0.196229 | 0.157393 |
| kinematic/velocity-drag-wall | diverged | default | partial | 1 | 0.194354 | 0.245838 |
| stacking/tower-two | diverged | default | full | 1 | 0.194163 | 0.0340624 |
| friction/side-push-ice | diverged | default | full | 1 | 0.192433 | 0.208874 |
| sleep/wake-touch | diverged | birth count | full | 10 | 0.190929 | 0 |
| perf-baseline/client/pile-0010-fall | diverged | default | full | 120 | 0.190928 | 0.703007 |
| friction/slide-rock | diverged | default | full | 1 | 0.190187 | 0.183224 |
| measure-contact/sleep-writes | diverged | default | partial | 1 | 0.187208 | 0.179389 |
| friction/slide-sand | diverged | default | full | 1 | 0.173511 | 0.261512 |
| drop/cylinder-edge-low | diverged | default | partial | 1 | 0.166906 | 0.172362 |
| drop/ball-flat-low | diverged | default | partial | 2 | 0.1635 | 0.190028 |
| machines/passenger-elevator | diverged | default | full | 215 | 0.160506 | 0.166906 |
| sleep/rest | diverged | default | full | 1 | 0.160094 | 0.126031 |
| sleep/wake-gravity | diverged | default | full | 1 | 0.160094 | 0.111725 |
| characters/cape-gust | diverged | default | full | 1 | 0.158845 | 0 |
| gravity/zero-gravity | diverged | default | full | 2 | 0.156625 | 0.135741 |
| friction/diagonal-slide | diverged | default | full | 1 | 0.155611 | 0.346988 |
| events/touch-pair-order | diverged | default | partial | 4 | 0.15 | 0.6 |
| measure-constraints/rocket-steering | diverged | default | partial | 9 | 0.15 | 0.150001 |
| filters/sensor-no-listener | diverged | default | full | 1 | 0.145833 | 0.175 |
| filters/sensor-can-touch-off | diverged | default | full | 1 | 0.145833 | 0.1625 |
| filters/sensor-watched | diverged | default | full | 1 | 0.145833 | 0.1625 |
| limits/overlap-deep | diverged | default | full | 1 | 0.145368 | 0.13793 |
| friction/weights-body-zero | diverged | birth count | full | 1 | 0.14226 | 0 |
| friction/weights-both-zero | diverged | birth count | full | 1 | 0.14226 | 0 |
| fuzz/plane-61 | diverged | measured DGT | full | 1 | 0.138221 | 0 |
| friction/slide-diamondplate | diverged | birth count | full | 1 | 0.12643 | 0 |
| kinematic/conveyor-reverse | diverged | default | partial | 1 | 0.126307 | 0.249992 |
| friction/slide-metal | diverged | birth count | full | 1 | 0.125465 | 0 |
| perf-baseline/client/walk-200 | diverged | default | full | 1 | 0.12541 | 0.0939994 |
| perf-baseline/walk-200 | diverged | default | full | 1 | 0.12541 | 0.0741004 |
| events/pair-filter | diverged | default | partial | 11 | 0.124634 | 0.225 |
| friction/slide-limestone | diverged | birth count | full | 1 | 0.123491 | 0 |
| gravity/quarter-gravity | diverged | default | full | 5 | 0.122622 | 0.215357 |
| friction/slide-neon | diverged | default | full | 1 | 0.118046 | 0.397427 |
| drop/cornerwedge-flat-low | diverged | default | partial | 5 | 0.116776 | 0.00617273 |
| measure-humanoid/rig-comparison | diverged | default | full | 27 | 0.116038 | 0.0666667 |
| friction/slide-corrodedmetal | diverged | default | partial | 1 | 0.113889 | 0.343311 |
| movers/rocket-loaded-roll | diverged | default | full | 3 | 0.103199 | 0.00609828 |
| movers/loaded-platform | diverged | default | full | 1 | 0.101986 | 0.0371914 |
| limits/long-cylinder-containment | diverged | default | partial | 1 | 0.10122 | 0.00372386 |
| measure-contact/recovery-clock | diverged | default | full | 1 | 0.100001 | 0.2 |
| movers/primary-axis-twist | diverged | default | full | 1 | 0.1 | 0.05 |
| movers/angular-velocity-limits | diverged | default | full | 1 | 0.1 | 0.116667 |
| measure-contact/client/rebound-threshold | diverged | default | full | 1 | 0.0999003 | 0.798401 |
| machines/lift-and-transfer | diverged | birth count | full | 133 | 0.0983285 | 0 |
| measure-humanoid/yaw-cadence | diverged | default | full | 4 | 0.0965058 | 0.120002 |
| kinematic/conveyor-forward | diverged | default | partial | 1 | 0.096352 | 0.270872 |
| perf-baseline/client/walk-010 | diverged | default | full | 180 | 0.0909844 | 0.0790559 |
| friction/spin-footprints | diverged | default | full | 1 | 0.0853651 | 0.000779295 |
| perf-baseline/walk-010 | diverged | default | partial | 178 | 0.0852813 | 0.0667221 |
| perf-baseline/client/walk-050 | diverged | default | full | 180 | 0.0842914 | 0.0759806 |
| perf-baseline/walk-050 | diverged | default | partial | 179 | 0.0840426 | 0.0815271 |
| vehicles/garage-rollers | diverged | default | full | 1 | 0.0779581 | 0 |
| measure-contact/client/slide-grid | diverged | default | full | 1 | 0.075591 | 0 |
| core-review/world-roots-server | diverged | default | partial | 1 | 0.0732214 | 0.0969474 |
| measure-humanoid/slope-seam-samples | diverged | measured DGT | partial | 0 | 0.0685807 | — |
| friction/slide-sandstone | diverged | birth count | full | 1 | 0.0685671 | 0 |
| sleep/welded-awake-count | diverged | measured DGT | full | 63 | 0.0625076 | 0 |
| kinematic/sidewall-push | diverged | default | partial | 1 | 0.0450042 | 0.0907571 |
| measure-humanoid/standing-onset | diverged | default | full | 33 | 0.0415535 | 0.274007 |
| movers/attachment-axes | diverged | default | full | 1 | 0.0413109 | 0.0412476 |
| movers/reaction-offsets | diverged | default | full | 1 | 0.039528 | 0.00327089 |
| friction/weights-equal | diverged | default | partial | 1 | 0.0382211 | 0.0401058 |
| movers/legacy-angular-gains | diverged | measured DGT | full | 1 | 0.0359835 | 0 |
| events/touch-sleep | diverged | default | full | 1 | 0.0331284 | 0.200119 |
| measure-contact/sleep-speeds | diverged | default | full | 1 | 0.0303773 | 0.0333329 |
| measure-humanoid/client/yaw-cadence | diverged | default | full | 3 | 0.0291854 | 0 |
| friction/weights-floor-zero | diverged | default | full | 1 | 0.0275222 | 0.0100023 |
| friction/slide-rubber | diverged | default | full | 1 | 0.0264801 | 0.0125617 |
| kinematic/cframe-platform-horizontal | diverged | default | partial | 1 | 0.026 | 0.0325 |
| bounce/one-stud-boundary | diverged | default | full | 1 | 0.0249501 | 0.02495 |
| characters/tethered-prop-preview | diverged | default | full | 14 | 0.021681 | 0 |
| limits/containment-nearest-face | diverged | default | partial | 1 | 0.0183159 | 0.0698232 |
| bounce/low-speed-cutoff | diverged | default | full | 1 | 0.0166336 | 0.0499001 |
| events/point-frame | diverged | default | full | 1 | 0.0155902 | 0 |
| events/point-velocity | diverged | default | full | 0 | 0.0155895 | 0 |
| kinematic/cframe-platform-vertical | diverged | default | full | 1 | 0.015 | 0.0358825 |
| measure-contact/client/rebound-grid | diverged | default | full | 4 | 0.0138679 | 0.4 |
| measure-contact/awake-count | diverged | default | partial | 3 | 0.0125008 | 0.0500002 |
| bounce/custom-inelastic | diverged | default | partial | 21 | 0.011975 | 0.834531 |
| limits/thick-wall-speed-inversion | diverged | default | full | 1 | 0.0108087 | 0.00041508 |
| sleep/wake-velocity | diverged | birth count | full | 11 | 0.00988688 | 0 |
| friction/breakaway-one-percent | diverged | default | partial | 1 | 0.00951328 | 0.00996564 |
| limits/overlap-coincident | diverged | default | partial | 51 | 0.00936249 | 0.0127333 |
| measure-contact/client/sleep-free | diverged | default | full | 3 | 0.00833345 | 0 |
| measure-contact/sleep-free | diverged | default | full | 2 | 0.00833345 | 0.0125001 |
| limits/overlap-tolerance | diverged | default | partial | 1 | 0.00726473 | 0.000725126 |
| measure-contact/client/sleep-speeds | diverged | default | full | 1 | 0.00650436 | 0 |
| perf/pile-1000-resting | diverged | default | partial | 1 | 0.00613687 | 0.00239257 |
| events/explosion-joints | diverged | default | full | 5 | 0.006027 | 0.006027 |
| fuzz/touch-45 | diverged | measured DGT | full | 1 | 0.00566858 | 0 |
| events/explosion-shapes | diverged | default | full | 4 | 0.00486267 | 0.0145878 |
| sleep/drift-threshold-pair | diverged | default | partial | 1 | 0.00444733 | 0.0013709 |
| stacking/light-on-heavy | diverged | birth count | full | 1 | 0.00415192 | 0 |
| events/explosion-assemblies | diverged | default | full | 4 | 0.00391547 | 0.00391547 |
| limits/spawn-inside-wall | diverged | default | partial | 14 | 0.00305872 | 0.00294438 |
| measure-contact/client/sleep-gravity | diverged | default | full | 1 | 0.00166667 | 0 |
| measure-contact/sleep-gravity | diverged | default | full | 1 | 0.00166667 | 0 |
| bounce/weights-body-zero | diverged | birth count | full | 35 | 0.00162828 | 0 |
| measure-contact/client/overlap | diverged | default | full | 1 | 0.00110829 | 0.00990426 |
| measure-contact/client/recovery-clock | diverged | default | full | 15 | 0.00108171 | 0.3 |
| bounce/first-impact-and-rest | diverged | birth count | full | 12 | 0.000774801 | 0 |
| measure-contact/overlap | diverged | default | partial | 1 | 0.00067317 | 0.00141812 |
| fuzz/block-contact-197 | diverged | measured DGT | full | 1 | 0.000568952 | 0 |
| fuzz/linear-velocity-67 | diverged | measured DGT | full | 1 | 0.000476504 | 0 |
| fuzz/body-velocity-73 | diverged | measured DGT | full | 1 | 0.000476478 | 0 |
| sleep/cosmetic-and-density-writes | diverged | default | partial | 1 | 0.00041332 | 0.000868846 |
| measure-contact/supported-restitution | diverged | measured DGT | partial | 1 | 0.000387473 | 0 |
| machines/toothed-wheels | diverged | birth count | full | 103 | 0.000147379 | 0 |
| fuzz/ball-socket-constraint-52 | diverged | measured DGT | full | 1 | 0.0000503012 | 0 |
| fuzz/hinge-constraint-51 | diverged | measured DGT | full | 1 | 0.000037194 | 0 |
| measure-contact/client/sleep-joints | diverged | default | full | 3 | 0.00002956 | 0 |
| measure-contact/sleep-joints | diverged | default | partial | 3 | 0.00002956 | 0.0000030975 |
| fuzz/universal-constraint-55 | diverged | measured DGT | full | 1 | 0.0000280172 | 0 |
| measure-humanoid/client/standing-onset | diverged | default | full | 32 | 0.0000267 | 0 |
| limits/overlap-shallow | diverged | default | partial | 1 | 0.000017047 | 0 |
| fuzz/block-contact-40 | diverged | measured DGT | full | 1 | 0.00000122803 | 0 |
| events/explosion-contact-shapes | diverged | default | full | 2 | 0 | 0 |
| events/explosion-filters | diverged | default | full | 2 | 0 | 0 |
| events/explosion-lifetime | diverged | default | full | 165 | 0 | 0 |
| events/explosion-negative | diverged | default | partial | 4 | 0 | 0 |
| events/explosion-terrain | diverged | default | full | 0 | 0 | 0 |
| events/fall-assembly-root | diverged | default | full | 1 | 0 | 0 |
| events/fall-visual-members | diverged | default | full | 5 | 0 | 0 |
| events/invalid-publication | diverged | default | partial | 5 | 0 | 0 |
| events/invalid-writes | diverged | default | full | 2 | 0 | 0 |
| events/removal-phase | diverged | default | partial | 27 | 0 | 0 |
| fuzz/body-angular-velocity-74 | diverged | measured DGT | full | 1 | 0 | 0 |
| fuzz/body-gyro-76 | diverged | measured DGT | full | 1 | 0 | 0 |
| measure-humanoid/client/collision-mask-phases | diverged | default | full | 1 | — | — |
| measure-humanoid/client/hip-levels | diverged | default | full | 3 | — | — |
| measure-humanoid/client/hip-root-anchor | diverged | default | full | 3 | — | — |
| measure-humanoid/client/leg-correction | diverged | default | full | 6 | — | — |
| measure-humanoid/client/step-dimensions | diverged | default | full | 48 | — | — |
| measure-humanoid/client/yaw-switch | diverged | default | full | 8 | — | — |
| measure-humanoid/collision-mask-phases | diverged | default | partial | 1 | — | — |
| measure-humanoid/dead-passive-feet | diverged | measured DGT | partial | 5 | 0 | 0 |
| measure-humanoid/floor-pad-scan | diverged | default | partial | 12 | — | — |
| measure-humanoid/hip-root-anchor | diverged | default | partial | 3 | — | — |
| measure-humanoid/ragdoll-threshold | diverged | default | partial | 2 | — | — |
| measure-humanoid/reach-dimensions | diverged | default | partial | 11 | — | — |
| measure-humanoid/scaling-metadata | diverged | default | partial | 5 | — | — |
| measure-humanoid/state-requests | diverged | default | partial | 24 | — | — |
| measure-humanoid/step-dimensions | diverged | default | partial | 48 | — | — |
| measure-humanoid/support-limits | diverged | default | partial | 1 | — | — |
| measure-humanoid/yaw-dwell | diverged | default | partial | 1 | — | — |
| measure-humanoid/yaw-switch | diverged | default | partial | 8 | — | — |
| movers/rocket-signal-phase | diverged | measured DGT | full | 4 | 0 | 0 |
| movers/rocket-zero-budgets | diverged | default | partial | 3 | — | — |
| movers/torque-start | diverged | default | full | 2 | 0 | 0 |
| seed/hinged-door | diverged | default | partial | 0 | 0 | 0 |
| seed/spinning-cube | diverged | default | full | 5 | 0 | 0 |
| events/explosion-extent | within-spread | default | full | — | 0 | 0 |
| events/touch-linked | within-spread | default | full | — | 0 | 0 |
| events/touch-mute | within-spread | default | full | — | 0 | 0 |
| limits/wall-thin-extreme | exact | default | full | — | 0.0000122 | 0.0000122 |
| measure-contact/client/awake-count | exact | default | full | — | 0.000001 | 0 |
| limits/wall-thin-fast | exact | default | full | — | 5e-7 | 0.00002275 |
| fuzz/body-thrust-72 | exact | measured DGT | full | — | 2.8e-14 | 0 |
| core-review/world-roots-client | exact | default | full | — | 0 | 0 |
| events/part-methods | exact | default | full | — | 0 | 0 |
| events/touch-teleport | exact | default | full | — | 0 | 0 |
| filters/anchored-touch-tangency | exact | birth count | full | — | 0 | 0 |
| fuzz/angular-velocity-68 | exact | measured DGT | full | — | 0 | 0 |
| fuzz/line-force-66 | exact | measured DGT | full | — | 0 | 0 |
| fuzz/torque-65 | exact | measured DGT | full | — | 0 | 0 |
| fuzz/vector-force-64 | exact | measured DGT | full | — | 0 | 0 |
| perf-baseline/client/empty | exact | default | full | — | — | — |
| perf-baseline/empty | exact | default | full | — | — | — |
