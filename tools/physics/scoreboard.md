# Physics scoreboard

244 scenarios on Studio 0.747.0.7471481 and ree (physics on, binary SHA-256 `1b70f52ef246`). 2 exact, 0 within spread, 213 diverged, 29 errors.

Errors are relative to Roblox take 1. Spread is the largest distance between Roblox takes. A dash means no measurement. The time ratio divides ree milliseconds per simulated second by Roblox’s. A diverged scene can do different work on the two engines.

| Scenario | Status | Takes | First divergent frame | Max / final position error (studs) | Max rotation error (°) | Max velocity error (studs/s / rad/s) | Roblox position spread (studs) | Events matched / missing / extra | ree / Roblox time | Observed Roblox outcomes and recapture |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| measure-constraints/alignment | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-constraints/alignment-gains | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-constraints/applied-forces | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-constraints/axis-and-defaults | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-constraints/control-edge-cases | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-constraints/rocket-steering | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-contact/incline | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-contact/rebound-height | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-contact/sleep-free | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-contact/sleep-gravity | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-contact/sleep-joints | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-contact/step-stall | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/air-braking | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/client/standing-onset | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/client/traction-inertia | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/external-forces | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/floor-footprint | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/floor-pad-scan | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/jump-arc | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/jump-gravity | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/seats | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/slopes-steps | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/speed-events | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/standing-onset | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/traction-inertia | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/traction-law | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/vertical-reach | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/walking | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/walking-cost | error (missing truth) | — | — | — / — | — | — / — | — | — | 0.1452 | — |
| perf/dominoes-500 | diverged | 2 | 120 | 22100 / 22100 | 179.5 | 2943 / 16.13 | 2.439 | 0 / 0 / 0 | 0.1564 | 2 of 2 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture perf/dominoes-500 --takes 21` |
| measure-contact/sleep-writes | diverged | 2 | 1 | 17210 / 17210 | 50.61 | 2209 / 0.0999 | 0.239 | 1029 / 0 / 0 | — | — |
| perf/pile-1000-resting | diverged | 2 | 1 | 11530 / 11530 | 0.0367 | 2126 / 0.02262 | 0.002158 | 0 / 0 / 0 | 3.619 | — |
| perf-baseline/pile-0001-asleep | diverged | 3 | 361 | 6286 / 6286 | 0.02182 | 1570 / 0.02591 | 1.85 | 0 / 0 / 0 | 0.004802 | — |
| perf-baseline/client/pile-0001-asleep | diverged | 3 | 361 | 6286 / 6286 | 0.03116 | 1570 / 0.02541 | 5.368 | 0 / 0 / 0 | 0.004397 | 3 of 3 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/pile-0001-asleep --takes 21` |
| perf-baseline/pile-3000-asleep | diverged | 3 | 361 | 6286 / 6286 | 0.02592 | 1570 / 0.00261 | 0.3508 | 0 / 0 / 0 | 1.576 | — |
| perf-baseline/client/pile-3000-asleep | diverged | 3 | 361 | 6286 / 6286 | 0.05648 | 1570 / 0.02511 | 2.263 | 0 / 0 / 0 | 1.354 | 3 of 3 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/pile-3000-asleep --takes 21` |
| perf-baseline/pile-0100-asleep | diverged | 3 | 361 | 6286 / 6286 | 0.0823 | 1570 / 0.005032 | 1.157 | 0 / 0 / 0 | 0.2307 | — |
| perf-baseline/pile-1000-asleep | diverged | 3 | 361 | 6286 / 6286 | 0.03749 | 1570 / 0.1134 | 1.924 | 0 / 0 / 0 | 0.9478 | — |
| perf-baseline/pile-0010-asleep | diverged | 3 | 361 | 6286 / 6286 | 0.003234 | 1570 / 0.001395 | 1.175 | 0 / 0 / 0 | 0.02578 | — |
| perf-baseline/client/pile-0010-asleep | diverged | 3 | 361 | 6286 / 6286 | 0.02985 | 1570 / 0.0538 | 4.796 | 0 / 0 / 0 | 0.03219 | 3 of 3 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/pile-0010-asleep --takes 21` |
| perf-baseline/client/pile-0100-asleep | diverged | 3 | 361 | 6286 / 6286 | 0.02985 | 1570 / 0.0538 | 2.07 | 0 / 0 / 0 | 0.3187 | 3 of 3 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/pile-0100-asleep --takes 21` |
| perf-baseline/client/pile-1000-asleep | diverged | 3 | 361 | 6286 / 6286 | 0.009888 | 1570 / 0.01151 | 2.207 | 0 / 0 / 0 | 1.117 | 3 of 3 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/pile-1000-asleep --takes 21` |
| games/domino-spiral | diverged | 2 | 1 | 4817 / 4817 | 179.8 | 1373 / 16.53 | 1.105 | 0 / 10 / 0 | — | — |
| games/obstacle-lane | diverged | 2 | 76 | 3159 / 3159 | 178.6 | 1112 / 24.91 | 5.402 | 1 / 12 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/obstacle-lane --takes 21` |
| perf-baseline/tower-ten-high | diverged | 3 | 316 | 2799 / 2799 | 151 | 1046 / 8.866 | 53.53 | 0 / 0 / 0 | 0.01814 | 2 of 3 toppled, 1 of 3 standing. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/tower-ten-high --takes 21` |
| stacking/ten-cube-drift | diverged | 3 | 316 | 2799 / 2799 | 169.4 | 1046 / 33.06 | 25.22 | 0 / 0 / 0 | 0.04032 | 1 of 3 toppled, 2 of 3 standing. Needs more takes. `node tools/physics/run.mjs capture stacking/ten-cube-drift --takes 21` |
| perf-baseline/client/tower-ten-high | diverged | 3 | 316 | 2799 / 2799 | 5.256 | 1046 / 0.2901 | 1.418 | 0 / 0 / 0 | 0.0225 | — |
| measure-contact/tower-mass | diverged | 2 | 32 | 2461 / 2461 | 179.4 | 981 / 46.55 | 24.08 | 299 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/tower-mass --takes 21` |
| games/platform-course | diverged | 2 | 60 | 2461 / 2461 | 179.9 | 981 / 12.21 | 4.323 | 1 / 3 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/platform-course --takes 21` |
| perf/pile-100 | diverged | 2 | 45 | 2454 / 2454 | 1.568 | 981 / 1.03 | 0.9098 | 0 / 0 / 0 | 0.1476 | — |
| perf/pile-3000 | diverged | 2 | 45 | 2454 / 2454 | 0.3746 | 981 / 0.3592 | 0.9299 | 0 / 0 / 0 | 0.2032 | — |
| perf/pile-1000 | diverged | 2 | 45 | 2454 / 2454 | 2.676 | 981 / 6.065 | 8.483 | 0 / 0 / 0 | 0.1397 | 2 of 2 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture perf/pile-1000 --takes 21` |
| perf/pile-10 | diverged | 2 | 45 | 2454 / 2454 | 0.8027 | 981 / 0.8837 | 0.608 | 0 / 0 / 0 | 0.03369 | — |
| measure-humanoid/state-transitions | diverged | 2 | 17 | 2396 / 2396 | 93.52 | 968.1 / 54.74 | 7.502 | 372 / 32 / 1 | — | 2 of 2 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/state-transitions --takes 21` |
| vehicles/four-wheel-jump | diverged | 2 | 95 | 1887 / 1887 | 179.7 | 679.6 / 7.231 | 100.2 | 0 / 17 / 0 | 0.007038 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture vehicles/four-wheel-jump --takes 21` |
| chaos/brick-panel | diverged | 2 | 30 | 1709 / 1709 | 179.7 | 817.5 / 40.47 | 17.31 | 0 / 176 / 0 | 0.04018 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/brick-panel --takes 21` |
| games/block-extraction | diverged | 2 | 31 | 1601 / 1601 | 126.8 | 790.5 / 21.58 | 1.379 | 0 / 29 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/block-extraction --takes 21` |
| measure-contact/moving-base | diverged | 2 | 1 | 1594 / 1594 | 0.1601 | 784.8 / 0.006903 | 0.6642 | 0 / 0 / 0 | — | — |
| machines/rotor-pendulum | diverged | 2 | 33 | 1577 / 1577 | 179.7 | 796.8 / 18.68 | 1.067 | 0 / 23 / 0 | — | — |
| machines/reciprocating-pusher | diverged | 2 | 40 | 1576 / 1576 | 35.77 | 784.8 / 10.71 | 1.745 | 0 / 17 / 0 | — | — |
| chaos/hundred-link-chain | diverged | 2 | 240 | 1576 / 1576 | 179.4 | 784.8 / 47.62 | 127.8 | 0 / 0 / 0 | 0.007825 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/hundred-link-chain --takes 21` |
| games/domino-fork | diverged | 2 | 1 | 1575 / 1575 | 179.7 | 784.9 / 17.19 | 1.614 | 0 / 15 / 0 | — | — |
| machines/marble-release-line | diverged | 2 | 79 | 1575 / 1575 | 179.2 | 784.8 / 25.4 | 4.588 | 0 / 9 / 0 | — | 2 of 2 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture machines/marble-release-line --takes 21` |
| machines/belt-to-bin | diverged | 2 | 53 | 1572 / 1572 | 180 | 784.8 / 25.24 | 3.644 | 0 / 57 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture machines/belt-to-bin --takes 21` |
| chaos/mixed-stack | diverged | 2 | 3 | 1571 / 1571 | 179.9 | 784.8 / 62.82 | 22.89 | 0 / 29 / 0 | 0.03559 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/mixed-stack --takes 21` |
| measure-contact/drop-shapes | diverged | 2 | 240 | 1564 / 1564 | 179.7 | 784.8 / 120.5 | 13.77 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/drop-shapes --takes 21` |
| vehicles/linked-carts | diverged | 2 | 22 | 1523 / 1523 | 179.9 | 656.7 / 21.36 | 75.38 | 0 / 8 / 0 | 0.01247 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture vehicles/linked-carts --takes 21` |
| measure-contact/thin-wall | diverged | 2 | 24 | 1521 / 1521 | 0.4128 | 3840 / 0.1153 | 47.08 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/thin-wall --takes 21` |
| vehicles/sprung-buggy | diverged | 2 | 93 | 1513 / 1513 | 8.944 | 768.5 / 2.747 | 0.5249 | 0 / 14 / 0 | 0.007109 | — |
| measure-humanoid/climbing | diverged | 2 | 42 | 1487 / 1487 | 180 | 758.8 / 22.18 | 5.973 | 244 / 132 / 1 | — | 2 of 2 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/climbing --takes 21` |
| chaos/settling-shelves | diverged | 2 | 2 | 1443 / 1443 | 118.5 | 752.1 / 15.09 | 6.819 | 0 / 41 / 0 | 0.02635 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/settling-shelves --takes 21` |
| machines/winch-basket | diverged | 2 | 2 | 1330 / 1330 | 1.124 | 718.9 / 0.1096 | 0.2001 | 0 / 1 / 0 | — | — |
| vehicles/guideway-shuttle | diverged | 2 | 1 | 1325 / 1325 | 0.05042 | 719.4 / 0.005801 | 0.2833 | 0 / 4 / 0 | 0.01288 | — |
| chaos/welded-clusters | diverged | 2 | 19 | 1261 / 1261 | 159.9 | 703.1 / 33.8 | 3.173 | 0 / 19 / 0 | 0.05925 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/welded-clusters --takes 21` |
| characters/belt-boarding | diverged | 2 | 1 | 1208 / 1208 | 90 | 686.7 / 11.86 | 0.4854 | 1 / 0 / 0 | — | — |
| machines/drawbridge-crossing | diverged | 2 | 85 | 1204 / 1204 | 160.2 | 686.7 / 3.974 | 17.05 | 0 / 9 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture machines/drawbridge-crossing --takes 21` |
| characters/socket-ragdoll | diverged | 2 | 210 | 1198 / 1198 | 176.7 | 687 / 35.73 | 8.053 | 2 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture characters/socket-ragdoll --takes 21` |
| characters/ferry-passenger | diverged | 2 | 1 | 1151 / 1151 | 6.967e-8 | 670.4 / 1.546e-7 | 0.3667 | 1 / 0 / 0 | — | — |
| characters/r15-corner-walk | diverged | 2 | 1 | 1151 / 1151 | 177.2 | 670.4 / 12.5 | 0.5273 | 1 / 2 / 0 | — | — |
| characters/r6-corner-walk | diverged | 2 | 1 | 1151 / 1151 | 177.1 | 670.4 / 12.5 | 0.4062 | 1 / 2 / 0 | — | — |
| characters/slope-summit | diverged | 2 | 1 | 1102 / 1102 | 90 | 654 / 12.21 | 2.067 | 1 / 3 / 0 | — | — |
| characters/staircase | diverged | 2 | 104 | 1099 / 1099 | 90 | 654 / 12.21 | 2.4 | 1 / 1 / 0 | — | 2 of 2 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture characters/staircase --takes 21` |
| machines/pressure-platform | diverged | 2 | 1 | 1096 / 1096 | 0.000004648 | 654 / 0.000004447 | 0.4079 | 0 / 1 / 0 | — | — |
| games/balancing-tray | diverged | 2 | 33 | 1096 / 1096 | 179 | 654 / 41.04 | 4.434 | 0 / 12 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/balancing-tray --takes 21` |
| games/ten-pin-lane | diverged | 2 | 1 | 1094 / 1094 | 179.6 | 654 / 68.68 | 23.43 | 0 / 48 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/ten-pin-lane --takes 21` |
| machines/bridge-load-release | diverged | 2 | 40 | 1092 / 1092 | 104.8 | 654 / 27.55 | 4.076 | 0 / 29 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture machines/bridge-load-release --takes 21` |
| vehicles/towed-trailer | diverged | 2 | 15 | 1044 / 1044 | 63.43 | 641.7 / 4.678 | 3.299 | 0 / 1 / 0 | 0.01065 | — |
| machines/pendulum-bricks | diverged | 2 | 26 | 985.6 / 985.6 | 179.9 | 621.3 / 87.71 | 10.82 | 0 / 9 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture machines/pendulum-bricks --takes 21` |
| characters/ledge-to-floor | diverged | 2 | 59 | 978.6 / 978.6 | 90 | 621.3 / 12.21 | 3.067 | 1 / 3 / 0 | — | 2 of 2 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture characters/ledge-to-floor --takes 21` |
| vehicles/rolling-drum-cart | diverged | 2 | 65 | 948.4 / 948.4 | 180 | 505.3 / 13.07 | 230 | 0 / 16 / 0 | 0.01324 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture vehicles/rolling-drum-cart --takes 21` |
| games/shuffleboard | diverged | 2 | 48 | 891.8 / 891.8 | 67.76 | 589.7 / 9.552 | 0.8541 | 0 / 1 / 0 | — | — |
| perf-baseline/client/walk-200 | diverged | 3 | 180 | 889.4 / 889.4 | 90 | 588.8 / 12.56 | 5.867 | 0 / 0 / 0 | 0.1289 | 3 of 3 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/walk-200 --takes 21` |
| perf-baseline/walk-200 | diverged | 3 | 180 | 889.4 / 889.4 | 90 | 588.8 / 12.56 | 10.07 | 0 / 0 / 0 | 0.1179 | 3 of 3 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/walk-200 --takes 21` |
| perf-baseline/client/vehicle-suspension | diverged | 3 | 180 | 889.2 / 889.2 | 3.223 | 588.8 / 1.039 | 47.13 | 0 / 0 / 0 | 0.005693 | 2 of 3 outcome 1, 1 of 3 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/vehicle-suspension --takes 21` |
| perf-baseline/client/walk-010 | diverged | 3 | 1 | 889.1 / 889.1 | 90 | 588.8 / 12.36 | 1.274 | 0 / 0 / 0 | 0.04161 | — |
| perf-baseline/client/walk-050 | diverged | 3 | 1 | 889 / 889 | 90 | 588.8 / 11.85 | 2.207 | 0 / 0 / 0 | 0.06949 | — |
| perf-baseline/walk-050 | diverged | 3 | 1 | 889 / 889 | 90 | 588.8 / 11.85 | 1.407 | 0 / 0 / 0 | 0.09305 | — |
| perf-baseline/walk-010 | diverged | 3 | 180 | 889 / 889 | 90 | 588.8 / 11.85 | 5.467 | 0 / 0 / 0 | 0.0321 | 3 of 3 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/walk-010 --takes 21` |
| perf-baseline/vehicle-suspension | diverged | 3 | 180 | 887.8 / 887.8 | 3.227 | 588.6 / 1.076 | 16.71 | 0 / 0 / 0 | 0.00794 | 1 of 3 outcome 1, 1 of 3 outcome 2, 1 of 3 outcome 3. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/vehicle-suspension --takes 21` |
| measure-contact/rolling-spin | diverged | 2 | 180 | 887.8 / 887.8 | 179.6 | 588.6 / 10.2 | 2.567 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/rolling-spin --takes 21` |
| games/pendulum-cradle | diverged | 2 | 21 | 887.8 / 887.8 | 12 | 588.7 / 0.6762 | 1.189 | 0 / 6 / 0 | — | — |
| games/tilt-board | diverged | 2 | 1 | 887.6 / 887.6 | 178.9 | 588.6 / 45.85 | 176.8 | 0 / 14 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/tilt-board --takes 21` |
| games/domino-lane | diverged | 2 | 1 | 886.9 / 886.9 | 179 | 588.7 / 15.1 | 0.7621 | 0 / 16 / 0 | — | — |
| measure-contact/sleep-speeds | diverged | 2 | 1 | 882.9 / 882.9 | 16.37 | 526.5 / 0.4869 | 0.03333 | 239 / 0 / 0 | — | — |
| perf-baseline/chain-100 | diverged | 3 | 180 | 878.3 / 878.3 | 4.748e-17 | 528.5 / 0 | 134.8 | 0 / 0 / 0 | 0.02143 | 1 of 3 outcome 1, 1 of 3 outcome 2, 1 of 3 outcome 3. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/chain-100 --takes 21` |
| characters/loose-limbs-stairs | diverged | 2 | 180 | 877.5 / 877.5 | 180 | 588.7 / 87.41 | 26.36 | 3 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture characters/loose-limbs-stairs --takes 21` |
| measure-humanoid/body-height-scale | diverged | 2 | 28 | 877 / 877 | 2.353 | 585.3 / 1.908 | 107.4 | 178 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/body-height-scale --takes 21` |
| vehicles/glider-approach | diverged | 2 | 77 | 871.6 / 871.6 | 6.341 | 589.1 / 6.454 | 1.594 | 0 / 5 / 0 | 0.007662 | — |
| perf-baseline/client/chain-100 | diverged | 3 | 180 | 863.2 / 863.2 | 174.9 | 674.5 / 59.06 | 191.5 | 0 / 0 / 0 | 0.01425 | 1 of 3 outcome 1, 1 of 3 outcome 2, 1 of 3 outcome 3. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/chain-100 --takes 21` |
| measure-humanoid/ragdoll-recovery | diverged | 2 | 4 | 861.8 / 861.8 | 180 | 579.7 / 54.74 | 15.6 | 223 / 48 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/ragdoll-recovery --takes 21` |
| measure-humanoid/platforms | diverged | 2 | 1 | 802.2 / 802.2 | 2.573e-8 | 559.2 / 5.728e-8 | 1.258 | 188 / 12 / 0 | — | — |
| vehicles/banked-sled | diverged | 2 | 63 | 766.9 / 766.9 | 179.5 | 374.9 / 17.21 | 23.68 | 0 / 23 / 0 | 0.007788 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture vehicles/banked-sled --takes 21` |
| vehicles/ice-raft | diverged | 2 | 85 | 761.2 / 761.2 | 0.01321 | 542.8 / 0.005645 | 0.2776 | 0 / 4 / 0 | 0.01363 | — |
| characters/box-jump | diverged | 2 | 1 | 749.3 / 749.3 | 89.83 | 539.5 / 12.21 | 0.9158 | 1 / 7 / 0 | — | — |
| measure-humanoid/rig-comparison | diverged | 2 | 1 | 746.7 / 746.7 | 90 | 539.5 / 12.21 | 0.1698 | 170 / 4 / 0 | — | — |
| measure-humanoid/standing-dimensions | diverged | 2 | 1 | 745.4 / 745.4 | 0.03178 | 540 / 0.008647 | 0.3338 | 164 / 0 / 0 | — | — |
| characters/pressure-push | diverged | 2 | 1 | 701.8 / 701.8 | 5.106 | 523.2 / 3.876 | 0.003333 | 1 / 16 / 0 | — | — |
| characters/tipping-seat | diverged | 2 | 1 | 658.9 / 658.9 | 65 | 506.8 / 3 | 0.075 | 1 / 2 / 0 | — | — |
| games/knockback-ring | diverged | 2 | 20 | 658.8 / 658.8 | 36.39 | 506.8 / 16.73 | 1.63 | 0 / 8 / 0 | — | — |
| perf-baseline/blast-500 | diverged | 3 | 150 | 617.3 / 617.3 | 167 | 490.5 / 30.89 | 10.79 | 0 / 0 / 0 | 0.01746 | 1 of 3 outcome 1, 1 of 3 outcome 2, 1 of 3 outcome 3. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/blast-500 --takes 21` |
| perf-baseline/client/blast-500 | diverged | 3 | 150 | 617.2 / 617.2 | 119.3 | 490.5 / 14.49 | 4.594 | 0 / 0 / 0 | 0.02194 | 2 of 3 outcome 1, 1 of 3 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/blast-500 --takes 21` |
| seed/stack | diverged | 2 | 150 | 616.1 / 616.1 | 6.682 | 490.5 / 10.65 | 0 | 0 / 0 / 0 | — | — |
| measure-humanoid/death-ragdoll | diverged | 2 | 33 | 569.8 / 569.8 | 179.9 | 471.2 / 45.59 | 4.436 | 159 / 2 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/death-ragdoll --takes 21` |
| drop/block-scale-face | diverged | 2 | 6 | 552.7 / 552.7 | 115.4 | 464.3 / 37.62 | 1.422 | 0 / 14 / 0 | — | — |
| machines/counterweight-scoop | diverged | 2 | 15 | 508.9 / 508.9 | 179.5 | 444.7 / 22.94 | 7.202 | 0 / 9 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture machines/counterweight-scoop --takes 21` |
| games/servo-flipper | diverged | 2 | 2 | 500.3 / 500.3 | 177.7 | 441.4 / 57.38 | 0.5736 | 0 / 17 / 0 | — | — |
| drop/ball-scale-corner | diverged | 2 | 6 | 497.1 / 11.73 | 3.001 | 465.2 / 0.4082 | 3.713 | 0 / 21 / 0 | — | 2 of 2 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture drop/ball-scale-corner --takes 21` |
| drop/ball-scale-edge | diverged | 2 | 6 | 493.2 / 1.545 | 1.464 | 463.5 / 0.3092 | 8.035 | 0 / 22 / 0 | — | 2 of 2 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture drop/ball-scale-edge --takes 21` |
| drop/block-scale-edge | diverged | 2 | 6 | 460.1 / 460.1 | 65.45 | 333 / 0.9319 | 494.8 | 0 / 14 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/block-scale-edge --takes 21` |
| assemblies/compound-weld | diverged | 2 | 126 | 421.3 / 421.3 | 176.7 | 411.5 / 19.4 | 4.045 | 0 / 0 / 0 | — | 2 of 2 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture assemblies/compound-weld --takes 21` |
| drop/block-flat-high | diverged | 2 | 1 | 409 / 409 | 0.02831 | 425.1 / 0.02698 | 2.439 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-flat-high | diverged | 2 | 46 | 409 / 409 | 0.06506 | 425.1 / 0.05894 | 1.223 | 0 / 0 / 0 | — | — |
| drop/truss-edge-high | diverged | 2 | 130 | 406.6 / 406.6 | 177.3 | 425.1 / 16.65 | 51.34 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/truss-edge-high --takes 21` |
| drop/cornerwedge-edge-high | diverged | 2 | 1 | 403 / 403 | 179.4 | 425.1 / 27.53 | 5.065 | 0 / 0 / 0 | — | — |
| drop/wedge-edge-high | diverged | 2 | 1 | 401.9 / 401.9 | 179 | 425.1 / 10.44 | 3.089 | 0 / 0 / 0 | — | — |
| drop/block-corner-high | diverged | 2 | 2 | 400 / 400 | 48.96 | 425.1 / 4.712 | 6.282 | 0 / 0 / 0 | — | — |
| drop/block-scale-corner | diverged | 2 | 6 | 399.9 / 399.9 | 77.86 | 275 / 0.9618 | 496.6 | 0 / 22 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/block-scale-corner --takes 21` |
| measure-humanoid/standing-height | diverged | 2 | 2 | 397.6 / 397.6 | 8.041 | 392.4 / 11.61 | 1.333 | 20 / 21 / 0 | — | — |
| drop/truss-corner-high | diverged | 2 | 130 | 396.7 / 396.7 | 178.6 | 425.1 / 45.87 | 12.97 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/truss-corner-high --takes 21` |
| perf-baseline/movers-grouped | diverged | 3 | 120 | 396.7 / 396.7 | 52.82 | 392.6 / 14.85 | 125 | 0 / 0 / 0 | 0.03037 | 1 of 3 outcome 1, 2 of 3 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/movers-grouped --takes 21` |
| perf-baseline/client/movers-grouped | diverged | 3 | 1 | 396.7 / 396.7 | 53.27 | 392.6 / 14.59 | 27.22 | 0 / 0 / 0 | 0.03149 | — |
| perf-baseline/client/pile-0001-fall | diverged | 3 | 120 | 390.3 / 390.3 | 0.009256 | 392.4 / 0.0008916 | 0.6113 | 0 / 0 / 0 | 0.008882 | — |
| perf-baseline/pile-0001-fall | diverged | 3 | 120 | 390.3 / 390.3 | 0.02076 | 392.4 / 0.02642 | 0.654 | 0 / 0 / 0 | 0.006982 | — |
| perf-baseline/pile-0010-fall | diverged | 3 | 120 | 390.3 / 390.3 | 0.1651 | 392.4 / 0.1553 | 0.752 | 0 / 0 / 0 | 0.01791 | — |
| perf-baseline/pile-3000-fall | diverged | 3 | 120 | 390.3 / 390.3 | 0.1651 | 392.4 / 0.1553 | 1.093 | 0 / 0 / 0 | 0.03185 | — |
| perf-baseline/pile-0100-fall | diverged | 3 | 120 | 390.3 / 390.3 | 0.1043 | 392.4 / 0.149 | 1.686 | 0 / 0 / 0 | 0.05381 | — |
| perf-baseline/client/pile-0100-fall | diverged | 3 | 120 | 390.3 / 390.3 | 0.01822 | 392.4 / 0.04805 | 1.114 | 0 / 0 / 0 | 0.05024 | — |
| perf-baseline/client/pile-1000-fall | diverged | 3 | 120 | 390.3 / 390.3 | 0.05836 | 392.4 / 0.03516 | 2.865 | 0 / 0 / 0 | 0.09335 | 3 of 3 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/pile-1000-fall --takes 21` |
| perf-baseline/client/pile-0010-fall | diverged | 3 | 120 | 390.3 / 390.3 | 0.02474 | 392.4 / 0.0347 | 4.506 | 0 / 0 / 0 | 0.03172 | 3 of 3 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/pile-0010-fall --takes 21` |
| perf-baseline/pile-1000-fall | diverged | 3 | 120 | 390.3 / 390.3 | 0.01692 | 392.4 / 0.003253 | 4.094 | 0 / 0 / 0 | 0.06014 | 3 of 3 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/pile-1000-fall --takes 21` |
| perf-baseline/client/pile-3000-fall | diverged | 3 | 120 | 390.3 / 390.3 | 0.006145 | 392.4 / 0.0007355 | 2.565 | 0 / 0 / 0 | 0.08056 | 3 of 3 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/pile-3000-fall --takes 21` |
| drop/cornerwedge-corner-high | diverged | 2 | 2 | 340 / 340 | 179.5 | 279.9 / 6.652 | 8.726 | 0 / 0 / 0 | — | — |
| measure-contact/step-flight | diverged | 2 | 1 | 272.7 / 272.7 | 0.2111 | 353.2 / 0.01844 | 2.221 | 107 / 0 / 0 | — | — |
| seed/ramp | diverged | 2 | 1 | 264.8 / 264.8 | 58.15 | 315.8 / 13.61 | 0.5735 | 0 / 0 / 0 | — | — |
| seed/hinged-door | diverged | 2 | 0 | 260.4 / 260.4 | 179.8 | 317.6 / 2.977 | 0.1481 | 0 / 0 / 0 | — | — |
| measure-humanoid/height-down | diverged | 2 | 0 | 257.7 / 257.7 | 0 | 218 / 0 | 0.2487 | 111 / 9 / 0 | — | — |
| drop/cornerwedge-scale-edge | diverged | 2 | 5 | 228.9 / 228.9 | 125.1 | 142.5 / 1.231 | 71.82 | 0 / 8 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/cornerwedge-scale-edge --takes 21` |
| drop/cornerwedge-scale-corner | diverged | 2 | 6 | 221.7 / 221.7 | 179.3 | 151 / 58.15 | 67.64 | 0 / 15 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/cornerwedge-scale-corner --takes 21` |
| games/cargo-separation | diverged | 2 | 25 | 180 / 180 | 179.8 | 275.2 / 70.23 | 8.796 | 0 / 12 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/cargo-separation --takes 21` |
| measure-contact/slide-grid | diverged | 2 | 1 | 173.7 / 173.7 | 0.01273 | 203.4 / 0.001147 | 0.6689 | 0 / 0 / 0 | — | — |
| drop/block-flat-low | diverged | 2 | 6 | 167.2 / 167.2 | 0.4114 | 255.1 / 0.09055 | 0.09197 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-flat-low | diverged | 2 | 4 | 167.2 / 167.2 | 0.6641 | 255.1 / 0.1288 | 0 | 0 / 0 / 0 | — | — |
| drop/truss-corner-low | diverged | 2 | 1 | 166 / 166 | 52.81 | 255.1 / 14.41 | 0.3397 | 0 / 0 / 0 | — | — |
| drop/block-corner-low | diverged | 2 | 4 | 166 / 166 | 50.36 | 255.1 / 8.603 | 0.3158 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-corner-low | diverged | 2 | 4 | 165.9 / 165.9 | 68.39 | 255.1 / 14.15 | 0.3504 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-edge-low | diverged | 2 | 1 | 165.9 / 165.9 | 50.85 | 255.1 / 9.204 | 0.3168 | 0 / 0 / 0 | — | — |
| drop/wedge-edge-low | diverged | 2 | 1 | 165.9 / 165.9 | 38.06 | 255.1 / 7.927 | 0.3142 | 0 / 0 / 0 | — | — |
| drop/wedge-corner-low | diverged | 2 | 2 | 165.5 / 165.5 | 51.49 | 255.1 / 7.448 | 0.3134 | 0 / 0 / 0 | — | — |
| measure-contact/step-reversal | diverged | 2 | 155 | 138 / 138 | 178.4 | 367.7 / 15.71 | 5.057 | 0 / 0 / 0 | — | 2 of 2 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture measure-contact/step-reversal --takes 21` |
| measure-contact/step-birth | diverged | 2 | 4 | 102.3 / 102.3 | 0.2651 | 285.2 / 1.285 | 4.813 | 74 / 0 / 0 | — | — |
| measure-humanoid/r15-scaling-layout | diverged | 2 | 1 | 96.93 / 96.93 | 0.006451 | 197.3 / 0.008686 | 3.471 | 37 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/r15-scaling-layout --takes 21` |
| measure-constraints/pair-collision | diverged | 2 | 1 | 63.29 / 63.29 | 0.08381 | 56 / 0.006241 | 0.6707 | 139 / 0 / 0 | — | — |
| measure-constraints/springs-and-lengths | diverged | 2 | 0 | 26.82 / 26.82 | 179.4 | 23.17 / 6.803 | 0.9888 | 195 / 0 / 0 | — | — |
| measure-constraints/rocket-propulsion | diverged | 2 | 5 | 26.44 / 26.44 | 62.1 | 30 / 1.522 | 6.916 | 195 / 12 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-constraints/rocket-propulsion --takes 21` |
| measure-constraints/velocity-movers | diverged | 2 | 1 | 21.35 / 21.35 | 179.9 | 13.88 / 4.358 | 0.2541 | 195 / 0 / 0 | — | — |
| assemblies/two-compounds-weldconstraint | diverged | 2 | 2 | 19.37 / 19.37 | 77.93 | 23.57 / 1.675 | 0.4247 | 0 / 0 / 0 | — | — |
| measure-constraints/legacy-movers | diverged | 2 | 1 | 19.36 / 19.36 | 179.9 | 45.93 / 8.238 | 0.9098 | 195 / 0 / 0 | — | — |
| assemblies/two-compounds-weld | diverged | 2 | 1 | 19.31 / 19.31 | 73.69 | 23.59 / 1.606 | 0.4089 | 0 / 0 / 0 | — | — |
| measure-constraints/servo-and-stops | diverged | 2 | 1 | 18.32 / 18.32 | 179.1 | 72.58 / 11.95 | 0.6614 | 139 / 0 / 0 | — | — |
| measure-constraints/driven-joints | diverged | 2 | 1 | 17.14 / 17.14 | 180 | 12.93 / 7.004 | 0.446 | 195 / 0 / 0 | — | — |
| measure-constraints/joint-axes | diverged | 2 | 1 | 17.03 / 17.03 | 179.9 | 12.73 / 6.947 | 0.6659 | 195 / 0 / 0 | — | — |
| games/marble-switchback | diverged | 2 | 4 | 14.95 / 14.95 | 179.9 | 60.25 / 72.3 | 7.697 | 0 / 18 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/marble-switchback --takes 21` |
| measure-constraints/joint-membership | diverged | 2 | 1 | 12.51 / 12.51 | 141.6 | 26.3 / 5.735 | 0.7 | 95 / 0 / 0 | — | — |
| measure-constraints/animation-joint | diverged | 2 | 2 | 11.38 / 11.38 | 180 | 53.36 / 77.61 | 3.417 | 155 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-constraints/animation-joint --takes 21` |
| measure-contact/overlap | diverged | 2 | 1 | 9.95 / 9.95 | 0.01601 | 0 / 0 | 0.001418 | 0 / 0 / 0 | — | — |
| bounce/materials-leather | diverged | 2 | 103 | 8.187 / 6.985 | 0 | 142.6 / 0 | 2.109 | 0 / 0 / 0 | — | 2 of 2 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture bounce/materials-leather --takes 21` |
| chaos/funnel-pour | diverged | 2 | 24 | 7.916 / 7.916 | 179.9 | 84.29 / 57.53 | 5.731 | 0 / 836 / 0 | 0.1924 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/funnel-pour --takes 21` |
| perf-baseline/client/bowl-1000 | diverged | 3 | 180 | 7.688 / 1.409 | 104.3 | 49.3 / 31.76 | 2.464 | 0 / 0 / 0 | 0.3205 | 3 of 3 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/bowl-1000 --takes 21` |
| games/mini-golf-bank | diverged | 2 | 41 | 7.524 / 7.524 | 175.8 | 11.34 / 13.88 | 7.014 | 0 / 3 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/mini-golf-bank --takes 21` |
| perf-baseline/bowl-1000 | diverged | 3 | 180 | 7.365 / 2.408 | 98.28 | 52.22 / 31.57 | 6.665 | 0 / 0 / 0 | 0.1864 | 3 of 3 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/bowl-1000 --takes 21` |
| games/pool-break | diverged | 2 | 1 | 7.061 / 7.061 | 179.9 | 43.55 / 23.8 | 6.465 | 0 / 18 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/pool-break --takes 21` |
| gravity/velocity-after-parent | diverged | 2 | 1 | 7.058 / 6.715 | 17.27 | 9.81 / 0.741 | 2.498 | 0 / 0 / 0 | — | — |
| gravity/weld-massless | diverged | 2 | 6 | 6.396 / 0.4675 | 61.08 | 3.27 / 0.1215 | 8.295 | 0 / 0 / 0 | — | — |
| gravity/weld-off-centre | diverged | 2 | 3 | 5.825 / 5.356 | 3.09 | 6.54 / 0.005598 | 5.514 | 0 / 0 / 0 | — | — |
| bounce/weights-floor-zero | diverged | 2 | 23 | 5.728 / 5.728 | 0 | 142.6 / 0 | 1.652 | 0 / 0 / 0 | — | — |
| bounce/custom-elastic | diverged | 2 | 20 | 5.485 / 4.288 | 0 | 129.9 / 0 | 1.7 | 0 / 0 / 0 | — | — |
| assemblies/release-anchored-tip | diverged | 2 | 56 | 5.126 / 3.927 | 0 | 6.54 / 0 | 4.799 | 0 / 0 / 0 | — | — |
| drop/ball-edge-low | diverged | 2 | 1 | 4.984 / 4.984 | 125.4 | 35.91 / 3.704 | 3.292 | 0 / 0 / 0 | — | — |
| bounce/weights-equal | diverged | 2 | 95 | 4.561 / 0.008631 | 0 | 100.2 / 0 | 3.825 | 0 / 0 / 0 | — | 2 of 2 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture bounce/weights-equal --takes 21` |
| assemblies/pivot-falling-model | diverged | 2 | 32 | 4.394 / 1.696 | 0.000001072 | 4.905 / 0 | 4.081 | 0 / 0 / 0 | — | — |
| gravity/spin-principal | diverged | 2 | 1 | 3.897 / 2.03 | 9.338 | 3.27 / 0.009681 | 3.87 | 0 / 0 / 0 | — | — |
| drop/ball-corner-high | diverged | 2 | 1 | 3.48 / 2.295 | 9.321 | 2.268 / 0.06401 | 18.61 | 0 / 0 / 0 | — | — |
| perf-baseline/bowl-100 | diverged | 3 | 180 | 3.461 / 3.461 | 165.8 | 20.88 / 14.93 | 4.254 | 0 / 0 / 0 | 0.1203 | 2 of 3 outcome 1, 1 of 3 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/bowl-100 --takes 21` |
| assemblies/reroot-priority | diverged | 2 | 1 | 3.36 / 3.36 | 2.145 | 3.863 / 0.003675 | 2.31 | 0 / 0 / 0 | — | — |
| assemblies/teleport-root | diverged | 2 | 34 | 3.134 / 3.134 | 5.269e-7 | 4.905 / 0 | 2.425 | 0 / 0 / 0 | — | — |
| gravity/thrown-apex | diverged | 2 | 12 | 2.955 / 2.955 | 0 | 3.27 / 0 | 4.494 | 0 / 0 / 0 | — | — |
| drop/ball-edge-high | diverged | 2 | 9 | 2.922 / 1.878 | 18.4 | 2.311 / 0.1347 | 3.589 | 0 / 0 / 0 | — | — |
| perf/bowl-200 | diverged | 2 | 60 | 2.629 / 1.724 | 179.7 | 93.61 / 65.78 | 28.46 | 0 / 0 / 0 | 0.8575 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf/bowl-200 --takes 21` |
| measure-constraints/slack-winch | diverged | 2 | 0 | 2.531 / 2.531 | 0 | 2 / 0 | 1.466 | 179 / 0 / 0 | — | — |
| drop/ball-corner-low | diverged | 2 | 1 | 2.208 / 2.208 | 79.5 | 4.059 / 1.182 | 3.653 | 0 / 0 / 0 | — | — |
| gravity/velocity-before-parent | diverged | 2 | 1 | 2.19 / 0.1907 | 11.43 | 3.27 / 0.4596 | 5.614 | 0 / 0 / 0 | — | — |
| drop/ball-scale-face | diverged | 2 | 5 | 1.862 / 0.0269 | 0 | 197.1 / 0 | 2.452 | 0 / 17 / 0 | — | — |
| assemblies/teleport-tip | diverged | 2 | 8 | 1.72 / 0.4805 | 0.000001183 | 2.452 / 0 | 1.189 | 0 / 0 / 0 | — | — |
| gravity/upward-speed-bands | diverged | 2 | 1 | 1.689 / 1.689 | 0 | 2.453 / 0 | 5.631 | 0 / 0 / 0 | — | — |
| bounce/ball-on-ball-glancing | diverged | 2 | 15 | 1.673 / 1.673 | 34.81 | 20.59 / 6.686 | 1.686 | 0 / 0 / 0 | — | — |
| perf-baseline/client/bowl-100 | diverged | 3 | 180 | 1.654 / 0.06441 | 135.2 | 46.07 / 29.12 | 4.806 | 0 / 0 / 0 | 0.1683 | 3 of 3 observed endpoint range. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/bowl-100 --takes 21` |
| gravity/impulse-position-centre | diverged | 2 | 7 | 1.634 / 0.4087 | 0 | 3.27 / 0 | 2.053 | 0 / 0 / 0 | — | — |
| measure-contact/rebound-grid | diverged | 2 | 4 | 1.538 / 1.538 | 0 | 0.0000039 / 0 | 1.741 | 0 / 0 / 0 | — | — |
| gravity/spin-oblique | diverged | 2 | 1 | 1.514 / 0.4086 | 23.14 | 3.27 / 1.207 | 1.719 | 0 / 0 / 0 | — | — |
| measure-contact/rebound-threshold | diverged | 2 | 1 | 1.332 / 0.6255 | 0 | 127.9 / 0 | 2.131 | 0 / 0 / 0 | — | — |
| measure-contact/rebound-cutoff | diverged | 2 | 1 | 1.198 / 1.198 | 0 | 0.2877 / 0 | 1.597 | 0 / 0 / 0 | — | — |
| seed/ball-drop | diverged | 2 | 1 | 1.132 / 0.01207 | 0 | 50.81 / 0 | 0.8379 | 0 / 11 / 0 | 0.01323 | — |
| bounce/weights-floor-dominant | diverged | 2 | 23 | 1.052 / 0.002051 | 0 | 81.38 / 0 | 0.9401 | 0 / 0 / 0 | — | — |
| games/drop-through-gates | diverged | 2 | 1 | 0.8622 / 0.007862 | 0 | 73.1 / 0 | 0.353 | 0 / 11 / 0 | — | — |
| bounce/custom-partial | diverged | 2 | 20 | 0.6816 / 0.003274 | 0 | 87.92 / 0 | 0.8175 | 0 / 0 / 0 | — | — |
| assemblies/anchor-moving-tip | diverged | 2 | 4 | 0.654 / 0.2316 | 0 | 2.453 / 0 | 0.654 | 0 / 0 / 0 | — | — |
| bounce/ball-on-ball-centred | diverged | 2 | 1 | 0.6311 / 0.6311 | 0 | 27.27 / 0 | 0.6335 | 0 / 0 / 0 | — | — |
| assemblies/break-weld-in-flight | diverged | 2 | 1 | 0.6249 / 0.6249 | 3.805 | 0.9653 / 0.002499 | 4.278 | 0 / 0 / 0 | — | — |
| seed/spinning-cube | diverged | 2 | 1 | 0.4995 / 0.4995 | 4.29 | 2.453 / 0.003753 | 0.4995 | 0 / 0 / 0 | — | — |
| gravity/shared-clock-sizes | diverged | 2 | 2 | 0.4224 / 0.4224 | 0 | 2.452 / 0 | 1.618 | 0 / 0 / 0 | — | — |
| bounce/custom-inelastic | diverged | 2 | 20 | 0.3469 / 0.00005221 | 0 | 65.33 / 0 | 0.2963 | 0 / 0 / 0 | — | — |
| bounce/materials-foil | diverged | 2 | 1 | 0.3352 / 0.042 | 0 | 18.44 / 0 | 0.6165 | 0 / 0 / 0 | — | — |
| gravity/zero-gravity | diverged | 2 | 1 | 0.3133 / 0.1044 | 0 | 0 / 0 | 0.1566 | 0 / 0 / 0 | — | — |
| bounce/ball-on-ball-unequal-radii | diverged | 2 | 1 | 0.2264 / 0.1611 | 4.97 | 52.33 / 1.983 | 0 | 0 / 0 / 0 | — | — |
| gravity/quarter-gravity | diverged | 2 | 5 | 0.1326 / 0.1226 | 0 | 0.8175 / 0 | 0.2154 | 0 / 0 / 0 | — | — |
| measure-contact/recovery-clock | diverged | 2 | 2 | 0.1 / 0.1 | 0 | 0 / 0 | 0.2 | 59 / 0 / 0 | — | — |
| bounce/one-stud-boundary | diverged | 2 | 1 | 0.0499 / 0.01663 | 0 | 0.000998 / 0 | 0.02495 | 0 / 0 / 0 | — | — |
| measure-contact/awake-count | diverged | 2 | 3 | 0.0125 / 0.0125 | 0 | 0 / 0 | 0.05 | 89 / 0 / 0 | — | — |
| bounce/low-speed-cutoff | diverged | 2 | 1 | 0.00000418 / 0.00000418 | 0 | 4.7e-7 / 0 | 0.0499 | 0 / 0 / 0 | — | — |
| measure-humanoid/ragdoll-threshold | diverged | 2 | 0 | — / — | — | — / — | — | 99 / 64 / 2 | — | — |
| measure-humanoid/state-requests | diverged | 2 | 8 | — / — | — | — / — | — | 142 / 0 / 0 | — | — |
| measure-humanoid/support-limits | diverged | 2 | 1 | — / — | — | — / — | — | 74 / 0 / 0 | — | — |
| perf-baseline/client/empty | exact | 3 | — | — / — | — | — / — | — | 0 / 0 / 0 | 0.00037 | — |
| perf-baseline/empty | exact | 3 | — | — / — | — | — / — | — | 0 / 0 / 0 | 0.0004415 | — |
