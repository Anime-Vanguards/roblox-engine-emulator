# Physics scoreboard

509 scenarios on Studio 0.747.0.7471481 and ree (physics on, binary SHA-256 `35fd0278ab9b`). 2 exact, 0 within spread, 496 diverged, 11 errors (11 missing captures).

The largest position error among divergent scenes was 2455 studs in `games/platform-course`. Of 69 comparable single-worker timings, 25 exceeded one third of Roblox’s time. The highest ratio was 12.52× in `perf/dominoes-500`. High host load affected 1 of the timed scenarios.

Used 344 full references from the repository and 154 from the local archive. 0 archive objects unavailable.

Errors are relative to Roblox take 1. Spread is the largest distance between Roblox takes. The Takes column marks recordings read from the local archive. A dash means no measurement. The time ratio divides single-worker ree milliseconds per simulated second by Roblox’s. At 75% host CPU use or above in any measured run, the time column flags the load. A diverged scene can do different work on the two engines.

| Scenario | Status | Takes | First divergent frame | Max / final position error (studs) | Max rotation error (°) | Max velocity error (studs/s / rad/s) | Roblox position spread (studs) | Events matched / missing / extra | ree / Roblox time | Observed Roblox outcomes and recapture |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| measure-contact/sleep-gravity | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/air-braking | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/client/hip-root-anchor | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/external-forces | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/floor-footprint | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/hip-root-anchor | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/jump-gravity | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/leg-correction | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/slopes-steps | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/traction-inertia | error (missing truth) | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/walking-cost | error (missing truth) | — | — | — / — | — | — / — | — | — | 0.566 | — |
| games/platform-course | diverged | 2 (archive) | 60 | 2455 / 2455 | 179.9 | 981 / 12.21 | 4.323 | 1 / 3 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/platform-course --takes 21` |
| measure-humanoid/state-transitions | diverged | 2 (archive) | 17 | 1809 / 1809 | 93.52 | 840.4 / 54.74 | 7.502 | 372 / 32 / 1 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/state-transitions --takes 21` |
| games/tilt-switchback | diverged | 2 | 1 | 1710 / 1710 | 179.6 | 817.5 / 61.23 | 0 | 0 / 3 / 0 | — | — |
| machines/rotor-pendulum | diverged | 2 | 33 | 1577 / 1577 | 179.7 | 796.8 / 18.68 | 1.067 | 0 / 23 / 0 | — | — |
| chaos/hundred-link-chain | diverged | 2 | 240 | 1576 / 1576 | 179.4 | 784.8 / 47.62 | 127.8 | 0 / 0 / 0 | 0.01814 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/hundred-link-chain --takes 21` |
| vehicles/sprung-buggy | diverged | 2 | 93 | 1513 / 1513 | 8.944 | 768.5 / 2.747 | 0.5249 | 0 / 14 / 0 | 0.09738 | — |
| machines/winch-basket | diverged | 2 (archive) | 2 | 1330 / 1330 | 1.124 | 718.9 / 0.1096 | 0.2001 | 0 / 1 / 0 | — | — |
| vehicles/guideway-shuttle | diverged | 2 | 1 | 1325 / 1325 | 0.05042 | 719.4 / 0.005801 | 0.2833 | 0 / 4 / 0 | 0.01242 | — |
| machines/passenger-elevator | diverged | 2 (archive) | 1 | 1278 / 1278 | 0.04022 | 703.1 / 0.01529 | 0.1669 | 1 / 0 / 0 | — | — |
| machines/drawbridge-crossing | diverged | 2 | 85 | 1204 / 1204 | 160.2 | 686.7 / 3.974 | 17.05 | 0 / 9 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture machines/drawbridge-crossing --takes 21` |
| characters/ferry-passenger | diverged | 2 | 1 | 1151 / 1151 | 6.967e-8 | 670.4 / 1.546e-7 | 0.3667 | 1 / 0 / 0 | — | — |
| games/pendulum-cradle | diverged | 2 | 21 | 887.8 / 887.8 | 12 | 588.7 / 0.6762 | 1.189 | 0 / 6 / 0 | — | — |
| perf-baseline/chain-100 | diverged | 3 (archive) | 180 | 878.3 / 878.3 | 4.748e-17 | 528.5 / 0 | 134.8 | 0 / 0 / 0 | 0.02919 | 1 of 3 outcome 1, 1 of 3 outcome 2, 1 of 3 outcome 3. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/chain-100 --takes 21` |
| perf-baseline/client/chain-100 | diverged | 3 (archive) | 180 | 863.2 / 863.2 | 174.9 | 674.5 / 59.06 | 191.5 | 0 / 0 / 0 | 0.02314 | 1 of 3 outcome 1, 1 of 3 outcome 2, 1 of 3 outcome 3. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/chain-100 --takes 21` |
| characters/cape-gust | diverged | 2 | 1 | 737.4 / 737.4 | 133.1 | 536.6 / 23.52 | 0 | 1 / 5 / 0 | — | — |
| games/block-extraction | diverged | 2 | 31 | 700.4 / 700.4 | 179.7 | 519.8 / 23.38 | 1.379 | 0 / 29 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/block-extraction --takes 21` |
| characters/tipping-seat | diverged | 2 | 1 | 658.9 / 658.9 | 65 | 506.8 / 3 | 0.075 | 1 / 2 / 0 | — | — |
| vehicles/garage-rollers | diverged | 2 (archive) | 1 | 584.8 / 584.8 | 178.4 | 477.4 / 34.47 | 0 | 0 / 2 / 0 | 0.005621 | — |
| drop/small-cylinder-settling | diverged | 2 (archive) | 260 | 503.2 / 1.806 | 179.7 | 443.6 / 77.48 | 91.19 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/small-cylinder-settling --takes 21` |
| drop/cylinder-scale-corner | diverged | 2 (archive) | 5 | 498.5 / 94.95 | 179.4 | 463.5 / 100.9 | 4.598 | 0 / 25 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture drop/cylinder-scale-corner --takes 21` |
| drop/cylinder-scale-edge | diverged | 2 (archive) | 5 | 497.8 / 32.67 | 176.4 | 464.3 / 96.21 | 5.097 | 0 / 28 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture drop/cylinder-scale-edge --takes 21` |
| drop/cornerwedge-scale-corner | diverged | 2 | 6 | 497.5 / 497.5 | 179.3 | 462.7 / 58.15 | 67.64 | 0 / 15 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/cornerwedge-scale-corner --takes 21` |
| drop/ball-scale-corner | diverged | 2 | 6 | 497.1 / 11.73 | 3.001 | 465.2 / 0.4082 | 3.713 | 0 / 21 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture drop/ball-scale-corner --takes 21` |
| drop/cornerwedge-scale-edge | diverged | 2 | 5 | 496.8 / 12.25 | 6.677 | 464.3 / 0.06239 | 71.82 | 0 / 8 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/cornerwedge-scale-edge --takes 21` |
| drop/block-scale-corner | diverged | 2 | 6 | 496.6 / 5.75 | 2.76 | 464.3 / 0.4189 | 496.6 | 0 / 22 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/block-scale-corner --takes 21` |
| drop/block-scale-edge | diverged | 2 | 6 | 494.8 / 2.179 | 1.272 | 463.5 / 0.2956 | 494.8 | 0 / 14 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/block-scale-edge --takes 21` |
| drop/ball-scale-edge | diverged | 2 | 6 | 493.2 / 1.545 | 1.464 | 463.5 / 0.3092 | 8.035 | 0 / 22 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture drop/ball-scale-edge --takes 21` |
| perf-baseline/movers-grouped | diverged | 3 | 120 | 396.7 / 396.7 | 52.82 | 392.6 / 14.85 | 125 | 0 / 0 / 0 | 0.03646 | 1 of 3 outcome 1, 2 of 3 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/movers-grouped --takes 21` |
| perf-baseline/client/movers-grouped | diverged | 3 | 1 | 396.7 / 396.7 | 53.27 | 392.6 / 14.59 | 27.22 | 0 / 0 / 0 | 0.03132 | — |
| chaos/brick-panel | diverged | 2 (archive) | 30 | 336.7 / 336.7 | 179.9 | 354.4 / 53.05 | 17.31 | 0 / 176 / 0 | 0.7131 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/brick-panel --takes 21` |
| measure-contact/client/sleep-joints | diverged | 2 (archive) | 3 | 303.3 / 303.3 | 0.00001757 | 343.3 / 0.00001837 | 0 | 209 / 0 / 0 | — | — |
| measure-contact/sleep-joints | diverged | 2 (archive) | 3 | 303.3 / 303.3 | 0.00001757 | 343.3 / 0.00001837 | 0.0000019 | 209 / 0 / 0 | — | — |
| seed/hinged-door | diverged | 2 | 0 | 260.4 / 260.4 | 179.8 | 317.6 / 2.977 | 0.1481 | 0 / 0 / 0 | — | — |
| measure-humanoid/death-ragdoll | diverged | 2 (archive) | 33 | 250.1 / 250.1 | 179.9 | 310.7 / 45.59 | 4.436 | 159 / 2 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/death-ragdoll --takes 21` |
| filters/no-collision-enabled | diverged | 2 | 1 | 229.9 / 229.9 | 0.004397 | 303.3 / 0.0007988 | 1.758 | 0 / 0 / 0 | — | — |
| measure-humanoid/climbing | diverged | 2 (archive) | 42 | 217.9 / 217.9 | 180 | 288.8 / 22.18 | 5.973 | 244 / 132 / 1 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/climbing --takes 21` |
| vehicles/linked-carts | diverged | 2 | 22 | 192.1 / 192.1 | 179.9 | 259.9 / 21.36 | 75.38 | 0 / 8 / 0 | 0.1506 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture vehicles/linked-carts --takes 21` |
| measure-humanoid/walking | diverged | 2 (archive) | 0 | 179.1 / 179.1 | 113.4 | 253.4 / 22.76 | 4.076 | 186 / 4 / 0 | — | — |
| drop/tiny-ball-edge-clearance | diverged | 2 | 10 | 176.4 / 176.4 | 0 | 229.5 / 0 | 7.882 | 0 / 4 / 0 | — | — |
| filters/exclusion-neighbour | diverged | 2 | 1 | 162.3 / 162.3 | 0.4811 | 257.5 / 0.06201 | 1.397 | 0 / 0 / 0 | — | — |
| vehicles/four-wheel-jump | diverged | 2 | 95 | 152.1 / 152.1 | 179.7 | 209.5 / 7.231 | 100.2 | 0 / 17 / 0 | 0.07756 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture vehicles/four-wheel-jump --takes 21` |
| measure-humanoid/jump-arc | diverged | 2 (archive) | 12 | 149.8 / 149.8 | 179 | 207.1 / 12.21 | 3.419 | 282 / 105 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/jump-arc --takes 21` |
| measure-humanoid/vertical-reach | diverged | 2 (archive) | 0 | 126 / 126 | 19.81 | 199.5 / 2.182 | 1.054 | 135 / 58 / 0 | — | — |
| drop/truss-corner-high | diverged | 2 | 130 | 110.5 / 110.5 | 179.3 | 171.2 / 389.3 | 12.97 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/truss-corner-high --takes 21` |
| drop/truss-scale-corner | diverged | 2 (archive) | 5 | 87.11 / 87.11 | 179.2 | 196.3 / 15.42 | 4.542 | 0 / 18 / 0 | — | — |
| filters/no-collision-insert-after-rest | diverged | 2 | 1 | 79.35 / 79.35 | 179.1 | 175.7 / 10.14 | 3.242 | 0 / 0 / 0 | — | — |
| vehicles/towed-trailer | diverged | 2 | 15 | 76.89 / 76.89 | 64.42 | 31.14 / 8.771 | 3.299 | 0 / 1 / 0 | 0.2566 | — |
| measure-humanoid/ragdoll-recovery | diverged | 2 (archive) | 4 | 75.31 / 75.31 | 180 | 47.5 / 54.74 | 15.6 | 223 / 48 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/ragdoll-recovery --takes 21` |
| drop/truss-scale-edge | diverged | 2 (archive) | 6 | 73.58 / 73.58 | 178.3 | 167.9 / 8.241 | 2.439 | 0 / 16 / 0 | — | — |
| measure-humanoid/standing-height | diverged | 2 | 2 | 71.82 / 71.82 | 8.041 | 166.7 / 11.61 | 1.333 | 20 / 21 / 0 | — | — |
| measure-humanoid/body-height-scale | diverged | 2 | 28 | 69.93 / 69.93 | 2.366 | 162.4 / 1.908 | 107.4 | 178 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/body-height-scale --takes 21` |
| events/fall-height | diverged | 2 (archive) | 1 | 67.25 / 67.25 | 0 | 0 / 0 | 0.75 | 0 / 10 / 0 | — | — |
| vehicles/rolling-drum-cart | diverged | 2 | 65 | 64.5 / 64.5 | 179 | 120.1 / 23.7 | 230 | 0 / 16 / 0 | 0.3347 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture vehicles/rolling-drum-cart --takes 21` |
| measure-constraints/pair-collision | diverged | 2 | 1 | 63.77 / 63.77 | 0.08299 | 56.2 / 0.006196 | 0.6707 | 139 / 0 / 0 | — | — |
| vehicles/glider-approach | diverged | 2 | 77 | 59.16 / 59.16 | 35.3 | 70.47 / 15.28 | 1.594 | 0 / 5 / 0 | 0.07361 | — |
| games/tilt-board | diverged | 2 | 1 | 58.66 / 58.66 | 176.7 | 83.17 / 46.11 | 176.8 | 0 / 14 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/tilt-board --takes 21` |
| machines/pendulum-bricks | diverged | 2 | 26 | 58.28 / 58.28 | 179.8 | 80.8 / 87.72 | 10.82 | 0 / 9 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture machines/pendulum-bricks --takes 21` |
| perf-baseline/client/walk-200 | diverged | 3 | 180 | 54.78 / 54.78 | 90.01 | 30.67 / 12.56 | 5.867 | 0 / 0 / 0 | 0.5382 | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/walk-200 --takes 21` |
| perf-baseline/walk-200 | diverged | 3 | 180 | 53.98 / 53.98 | 90.01 | 30.67 / 12.56 | 10.07 | 0 / 0 / 0 | 0.655 | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/walk-200 --takes 21` |
| chaos/mixed-stack | diverged | 2 | 3 | 50.82 / 50.82 | 179.6 | 49.63 / 61.09 | 22.89 | 0 / 29 / 0 | 0.513 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/mixed-stack --takes 21` |
| perf-baseline/client/vehicle-suspension | diverged | 3 | 180 | 50.42 / 50.42 | 3.223 | 30.64 / 1.039 | 47.13 | 0 / 0 / 0 | 0.03564 | 2 of 3 outcome 1, 1 of 3 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/vehicle-suspension --takes 21` |
| perf-baseline/client/walk-010 | diverged | 3 | 1 | 48.78 / 48.78 | 90.01 | 30.68 / 12.36 | 1.274 | 0 / 0 / 0 | 0.2351 | — |
| perf-baseline/client/walk-050 | diverged | 3 | 1 | 47.91 / 47.91 | 90.01 | 30.71 / 11.85 | 2.207 | 0 / 0 / 0 | 0.2829 | — |
| perf-baseline/walk-050 | diverged | 3 | 1 | 47.91 / 47.91 | 90.01 | 30.71 / 11.85 | 1.407 | 0 / 0 / 0 | 0.4002 | — |
| perf-baseline/walk-010 | diverged | 3 | 180 | 47.51 / 47.51 | 90.01 | 30.71 / 11.85 | 5.467 | 0 / 0 / 0 | 0.1351 | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/walk-010 --takes 21` |
| measure-contact/client/thin-wall | diverged | 2 (archive) | 1 | 46.08 / 46.08 | 0.4748 | 120 / 0.1153 | 0 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-corner-high | diverged | 2 | 2 | 42.53 / 42.53 | 120.7 | 85.59 / 6.344 | 8.726 | 0 / 0 / 0 | — | — |
| games/obstacle-lane | diverged | 2 | 76 | 41.76 / 41.76 | 178.6 | 26.26 / 15.1 | 5.402 | 1 / 12 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/obstacle-lane --takes 21` |
| measure-humanoid/client/traction-inertia | diverged | 2 | 0 | 39.74 / 39.74 | 80.59 | 160 / 11.71 | 0 | 158 / 0 / 0 | — | — |
| characters/crowd-crossing | diverged | 2 (archive) | 1 | 38.09 / 38.09 | 154.1 | 26.34 / 12.57 | 8.007 | 2 / 4 / 0 | 0.03733 | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture characters/crowd-crossing --takes 21` |
| measure-humanoid/traction-law | diverged | 2 (archive) | 0 | 37 / 37 | 86.87 | 100.4 / 11.38 | 1.667 | 68 / 0 / 0 | — | — |
| machines/counterweight-scoop | diverged | 2 | 15 | 36.91 / 36.91 | 179.5 | 90.09 / 22.94 | 7.202 | 0 / 9 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture machines/counterweight-scoop --takes 21` |
| vehicles/sail-cart | diverged | 2 (archive) | 121 | 36.83 / 36.83 | 0.03297 | 22.93 / 0.02195 | 1.571 | 0 / 6 / 0 | 0.07036 | — |
| measure-humanoid/platforms | diverged | 2 | 1 | 35.84 / 35.84 | 132.5 | 63.84 / 17.21 | 1.258 | 188 / 12 / 0 | — | — |
| measure-contact/tower-mass | diverged | 2 (archive) | 32 | 35.45 / 35.45 | 180 | 76.73 / 47.36 | 24.08 | 299 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/tower-mass --takes 21` |
| characters/loose-limbs-stairs | diverged | 2 | 180 | 35.02 / 35.02 | 180 | 62.11 / 87.41 | 26.36 | 3 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture characters/loose-limbs-stairs --takes 21` |
| perf/pile-3000 | diverged | 2 | 45 | 33.33 / 33.33 | 171.2 | 96.65 / 29.72 | 0.9299 | 0 / 0 / 0 | 5.25 | — |
| vehicles/banked-sled | diverged | 2 | 63 | 32.93 / 32.93 | 178.4 | 26.95 / 14 | 23.68 | 0 / 23 / 0 | 0.03679 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture vehicles/banked-sled --takes 21` |
| shapes/wedge-on-cylinder | diverged | 2 | 66 | 31.72 / 31.72 | 162.1 | 106.3 / 32.68 | 39.87 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture shapes/wedge-on-cylinder --takes 21` |
| machines/spring-marble-hop | diverged | 2 (archive) | 15 | 30.61 / 30.61 | 179 | 99 / 40.22 | 27.72 | 0 / 8 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture machines/spring-marble-hop --takes 21` |
| measure-constraints/velocity-movers | diverged | 2 (archive) | 1 | 30.48 / 30.48 | 179.9 | 16.28 / 4.358 | 0.2541 | 195 / 0 / 0 | — | — |
| characters/belt-boarding | diverged | 2 | 1 | 29.17 / 29.17 | 89.74 | 29.47 / 11.86 | 0.4854 | 1 / 0 / 0 | — | — |
| characters/slope-summit | diverged | 2 | 1 | 28.88 / 28.88 | 90.01 | 26.25 / 12.21 | 2.067 | 1 / 3 / 0 | — | — |
| measure-humanoid/standing-dimensions | diverged | 2 | 1 | 27.4 / 26.69 | 0.3808 | 50.9 / 0.516 | 0.3338 | 164 / 0 / 0 | — | — |
| perf-baseline/tower-ten-high | diverged | 3 | 316 | 26.85 / 26.69 | 148.7 | 85.46 / 8.862 | 53.53 | 0 / 0 / 0 | 0.3921 | 2 of 3 toppled, 1 of 3 standing. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/tower-ten-high --takes 21` |
| measure-constraints/springs-and-lengths | diverged | 2 (archive) | 0 | 26.82 / 26.82 | 179.4 | 23.3 / 6.803 | 0.9888 | 195 / 0 / 0 | — | — |
| stacking/ten-cube-drift | diverged | 3 | 316 | 25.68 / 25.68 | 171 | 83.11 / 33.03 | 25.22 | 0 / 0 / 0 | 0.5705 | 1 of 3 toppled, 2 of 3 standing. Needs more takes. `node tools/physics/run.mjs capture stacking/ten-cube-drift --takes 21` |
| measure-contact/client/incline | diverged | 2 (archive) | 1 | 24.37 / 24.37 | 24.74 | 44.09 / 1.528 | 1.457 | 0 / 0 / 0 | — | — |
| measure-contact/incline | diverged | 2 (archive) | 1 | 24.32 / 24.32 | 24.62 | 43.99 / 1.306 | 5.332 | 0 / 0 / 0 | — | — |
| measure-constraints/rocket-propulsion | diverged | 2 | 5 | 24.27 / 24.03 | 62.1 | 32.28 / 1.522 | 6.916 | 195 / 12 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-constraints/rocket-propulsion --takes 21` |
| drop/cylinder-scale-face | diverged | 2 (archive) | 5 | 23.76 / 23.66 | 176 | 192.7 / 361.2 | 37.82 | 0 / 44 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/cylinder-scale-face --takes 21` |
| characters/staircase | diverged | 2 | 104 | 23.69 / 23.69 | 90.01 | 26.36 / 12.21 | 2.4 | 1 / 1 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture characters/staircase --takes 21` |
| characters/r15-corner-walk | diverged | 2 | 1 | 21.92 / 21.92 | 176.8 | 29.47 / 12.5 | 0.5273 | 1 / 2 / 0 | — | — |
| characters/r6-corner-walk | diverged | 2 | 1 | 21.83 / 21.83 | 177.1 | 26.34 / 12.5 | 0.4062 | 1 / 2 / 0 | — | — |
| measure-contact/client/tower-mass | diverged | 2 (archive) | 32 | 21.21 / 13.31 | 178 | 85.47 / 59.52 | 32.92 | 299 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/client/tower-mass --takes 21` |
| measure-humanoid/rig-comparison | diverged | 2 | 1 | 21.16 / 21.16 | 90 | 56.41 / 12.21 | 0.1698 | 170 / 4 / 0 | — | — |
| characters/ledge-to-floor | diverged | 2 | 59 | 20.91 / 20.91 | 90.01 | 64.16 / 12.21 | 3.067 | 1 / 3 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture characters/ledge-to-floor --takes 21` |
| perf/pile-1000 | diverged | 2 | 45 | 19.76 / 19.76 | 179.7 | 80.44 / 17.09 | 8.483 | 0 / 0 / 0 | 3.126 | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture perf/pile-1000 --takes 21` |
| games/balancing-tray | diverged | 2 | 33 | 19.39 / 19.38 | 173.7 | 50.9 / 41.04 | 4.434 | 0 / 12 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/balancing-tray --takes 21` |
| shapes/cylinder-on-truss | diverged | 2 | 1 | 18.65 / 18.65 | 178.8 | 82.25 / 7.481 | 0.0637 | 0 / 0 / 0 | — | — |
| measure-constraints/driven-joints | diverged | 2 (archive) | 1 | 18.55 / 18.55 | 180 | 12.65 / 7.004 | 0.446 | 195 / 0 / 0 | — | — |
| measure-constraints/servo-and-stops | diverged | 2 | 1 | 18.32 / 18.32 | 179.1 | 72.58 / 11.95 | 0.6614 | 139 / 0 / 0 | — | — |
| machines/reciprocating-pusher | diverged | 2 | 40 | 17.69 / 17.69 | 35.77 | 51.02 / 10.71 | 1.745 | 0 / 17 / 0 | — | — |
| measure-constraints/legacy-movers | diverged | 2 (archive) | 1 | 17.58 / 17.58 | 179.9 | 45.79 / 8.238 | 0.9098 | 195 / 0 / 0 | — | — |
| measure-humanoid/speed-boundaries | diverged | 2 (archive) | 0 | 17.3 / 17.3 | 42.03 | 54.06 / 22.15 | 0.6528 | 59 / 61 / 0 | — | — |
| measure-humanoid/client/speed-boundaries | diverged | 2 (archive) | 0 | 17.11 / 17.11 | 39.24 | 53.28 / 28.68 | 0 | 59 / 51 / 0 | — | — |
| characters/socket-ragdoll | diverged | 2 | 210 | 17.02 / 17.01 | 180 | 47.37 / 49.9 | 8.053 | 2 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture characters/socket-ragdoll --takes 21` |
| measure-constraints/joint-axes | diverged | 2 (archive) | 1 | 16.49 / 16.49 | 179.9 | 12.05 / 6.947 | 0.6659 | 195 / 0 / 0 | — | — |
| measure-humanoid/speed-events | diverged | 2 (archive) | 0 | 16.4 / 16.35 | 0.06084 | 51.81 / 0.0124 | 0.6112 | 489 / 271 / 5 | — | — |
| limits/thick-wall-speed-inversion | diverged | 2 | 1 | 16 / 0.0271 | 0.2098 | 0.00000818 / 0.0001308 | 32 | 0 / 0 / 0 | — | — |
| measure-contact/thin-wall | diverged | 2 (archive) | 24 | 16 / 0.06134 | 0.4748 | 30 / 0.1153 | 47.08 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/thin-wall --takes 21` |
| shapes/cornerwedge-on-cylinder | diverged | 2 | 66 | 15.99 / 15.99 | 178.8 | 71.58 / 24.5 | 11.92 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture shapes/cornerwedge-on-cylinder --takes 21` |
| measure-humanoid/client/speed-events | diverged | 2 (archive) | 0 | 15.88 / 15.81 | 0.06084 | 51.81 / 0.0124 | 0 | 492 / 253 / 2 | — | — |
| friction/ramp-threshold-high | diverged | 2 | 1 | 15.81 / 15.81 | 51.41 | 20.86 / 3.47 | 0.4133 | 0 / 0 / 0 | — | — |
| shapes/cylinder-on-ball | diverged | 2 | 1 | 15.72 / 15.72 | 131.4 | 75.29 / 15.78 | 2.483 | 0 / 0 / 0 | — | — |
| measure-constraints/alignment | diverged | 2 (archive) | 0 | 15.56 / 15.56 | 156.3 | 22.04 / 4.167 | 0.5994 | 195 / 0 / 0 | — | — |
| games/marble-switchback | diverged | 2 | 4 | 14.95 / 14.95 | 179.9 | 60.25 / 72.3 | 7.697 | 0 / 18 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/marble-switchback --takes 21` |
| measure-contact/overlap-exit | diverged | 2 (archive) | 1 | 14.56 / 14.56 | 179.6 | 0 / 0 | 0.1896 | 0 / 0 / 0 | — | — |
| measure-contact/client/overlap-exit | diverged | 2 (archive) | 1 | 14.56 / 14.56 | 179.3 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| measure-constraints/animation-joint | diverged | 2 (archive) | 2 | 13.61 / 13.61 | 180 | 53.36 / 77.61 | 3.417 | 155 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-constraints/animation-joint --takes 21` |
| perf-baseline/blast-500 | diverged | 3 | 150 | 13.59 / 13.59 | 167 | 36.53 / 30.9 | 10.79 | 0 / 0 / 0 | 0.9548 | 1 of 3 outcome 1, 1 of 3 outcome 2, 1 of 3 outcome 3. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/blast-500 --takes 21` |
| measure-humanoid/seats | diverged | 2 | 2 | 13.41 / 7.504 | 98.1 | 53.28 / 42.85 | 2.518 | 172 / 104 / 8 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/seats --takes 21` |
| events/pair-filter | diverged | 2 (archive) | 5 | 12.54 / 12.54 | 0 | 44.96 / 0 | 0.4278 | 0 / 14 / 0 | — | — |
| measure-constraints/joint-membership | diverged | 2 (archive) | 1 | 12.51 / 12.51 | 141.6 | 26.3 / 5.735 | 0.7 | 95 / 0 / 0 | — | — |
| characters/box-jump | diverged | 2 | 1 | 12.47 / 12.05 | 89.83 | 53.02 / 12.21 | 0.9158 | 1 / 7 / 0 | — | — |
| machines/bridge-load-release | diverged | 2 | 40 | 10.91 / 9.212 | 104.7 | 63.99 / 29.31 | 4.076 | 0 / 29 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture machines/bridge-load-release --takes 21` |
| measure-contact/drop-shapes | diverged | 2 (archive) | 240 | 10.89 / 10.89 | 179.7 | 99.92 / 120.5 | 13.77 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/drop-shapes --takes 21` |
| measure-constraints/applied-forces | diverged | 2 (archive) | 1 | 10.69 / 10.69 | 178.9 | 6 / 8.245 | 0.5212 | 195 / 0 / 0 | — | — |
| measure-humanoid/client/yaw-cadence | diverged | 2 (archive) | 0 | 10.51 / 10.51 | 176.6 | 16.01 / 22.74 | 0 | 40 / 0 / 0 | — | — |
| measure-humanoid/yaw-cadence | diverged | 2 (archive) | 0 | 10.51 / 10.51 | 176.7 | 16.01 / 23.41 | 0.2667 | 40 / 0 / 0 | — | — |
| measure-contact/client/drop-shapes | diverged | 2 (archive) | 1 | 9.469 / 9.469 | 179.9 | 99.11 / 444.4 | 0 | 0 / 0 / 0 | — | — |
| drop/block-corner-high | diverged | 2 | 2 | 9.16 / 9.16 | 28.43 | 33.74 / 5.973 | 6.282 | 0 / 0 / 0 | — | — |
| shapes/block-on-cylinder | diverged | 2 | 1 | 9.08 / 9.08 | 122.4 | 74.97 / 16.23 | 0.01949 | 0 / 0 / 0 | — | — |
| shapes/truss-on-cylinder | diverged | 2 | 1 | 9.08 / 9.08 | 122.4 | 74.97 / 16.23 | 0.9472 | 0 / 0 / 0 | — | — |
| measure-humanoid/client/upright-diagonal | diverged | 2 (archive) | 0 | 8.318 / 4.607 | 146.8 | 55.59 / 136.3 | 0 | 109 / 68 / 4 | — | — |
| stacking/settled-tower-side-impulse | diverged | 2 (archive) | 156 | 8.245 / 8.242 | 180 | 61.26 / 28.12 | 7.235 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture stacking/settled-tower-side-impulse --takes 21` |
| bounce/materials-leather | diverged | 2 | 103 | 8.187 / 6.985 | 0 | 142.6 / 0 | 2.109 | 0 / 0 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture bounce/materials-leather --takes 21` |
| games/cargo-separation | diverged | 2 | 25 | 8.004 / 8.004 | 180 | 45.59 / 83.34 | 8.796 | 0 / 12 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/cargo-separation --takes 21` |
| games/servo-flipper | diverged | 2 | 2 | 7.951 / 7.951 | 177.7 | 71.09 / 57.38 | 0.5736 | 0 / 17 / 0 | — | — |
| chaos/funnel-pour | diverged | 2 | 24 | 7.916 / 7.916 | 179.9 | 84.29 / 57.53 | 5.731 | 0 / 836 / 0 | 0.2917 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/funnel-pour --takes 21` |
| machines/marble-release-line | diverged | 2 | 79 | 7.824 / 7.418 | 37.48 | 71.12 / 16.13 | 4.588 | 0 / 9 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture machines/marble-release-line --takes 21` |
| perf-baseline/client/bowl-1000 | diverged | 3 | 180 | 7.688 / 1.409 | 104.3 | 49.3 / 31.76 | 2.464 | 0 / 0 / 0 | 0.4858 | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/bowl-1000 --takes 21` |
| games/mini-golf-bank | diverged | 2 | 41 | 7.524 / 7.524 | 175.8 | 11.34 / 13.88 | 7.014 | 0 / 3 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/mini-golf-bank --takes 21` |
| drop/wedge-edge-high | diverged | 2 | 1 | 7.473 / 7.473 | 59.83 | 197.2 / 11.54 | 3.089 | 0 / 0 / 0 | — | — |
| perf-baseline/bowl-1000 | diverged | 3 | 180 | 7.365 / 2.408 | 98.28 | 52.22 / 31.57 | 6.665 | 0 / 0 / 0 | 0.262 | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/bowl-1000 --takes 21` |
| shapes/cylinder-on-cylinder | diverged | 2 | 1 | 7.132 / 7.132 | 173.3 | 75.13 / 19.26 | 0.9076 | 0 / 0 / 0 | — | — |
| measure-contact/step-reversal | diverged | 2 | 155 | 7.11 / 2.222 | 178.4 | 365.7 / 15.71 | 5.057 | 0 / 0 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-contact/step-reversal --takes 21` |
| games/pool-break | diverged | 2 | 1 | 7.061 / 7.061 | 179.9 | 43.55 / 23.8 | 6.465 | 0 / 18 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/pool-break --takes 21` |
| gravity/velocity-after-parent | diverged | 2 | 1 | 7.058 / 6.715 | 17.27 | 9.81 / 0.741 | 2.498 | 0 / 0 / 0 | — | — |
| limits/wall-thin-extreme | diverged | 2 | 4 | 6.667 / 0.00091 | 0 | 0 / 0 | 6.667 | 0 / 0 / 0 | — | — |
| shapes/cylinder-cap-plate | diverged | 2 | 1 | 6.612 / 6.612 | 75.9 | 86.38 / 12.01 | 0.04181 | 0 / 0 / 0 | — | — |
| gravity/weld-massless | diverged | 2 | 6 | 6.396 / 0.4675 | 61.08 | 3.27 / 0.1215 | 8.295 | 0 / 0 / 0 | — | — |
| events/explosion-pulse | diverged | 2 | 3 | 6.168 / 6.168 | 156.2 | 82.24 / 213.5 | 1.028 | 0 / 32 / 0 | — | — |
| measure-humanoid/height-down | diverged | 2 | 0 | 6.056 / 6.056 | 0.9597 | 38.84 / 1.235 | 0.2487 | 111 / 9 / 0 | — | — |
| measure-humanoid/client/standing-onset | diverged | 2 | 0 | 6.005 / 6.005 | 0.06268 | 87.32 / 0.01243 | 0 | 203 / 0 / 0 | — | — |
| measure-humanoid/standing-onset | diverged | 2 (archive) | 0 | 6.005 / 6.005 | 0.06268 | 87.32 / 0.01243 | 0.6358 | 203 / 0 / 0 | — | — |
| gravity/weld-off-centre | diverged | 2 | 3 | 5.825 / 5.356 | 3.09 | 6.54 / 0.005598 | 5.514 | 0 / 0 / 0 | — | — |
| friction/breakaway-one-percent | diverged | 2 | 1 | 5.797 / 5.797 | 0.02506 | 7.404 / 0.001005 | 0.02902 | 0 / 0 / 0 | — | — |
| measure-contact/client/rebound-height | diverged | 2 (archive) | 145 | 5.764 / 5.764 | 0 | 217.7 / 0 | 3.27 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/client/rebound-height --takes 21` |
| bounce/weights-floor-zero | diverged | 2 | 23 | 5.728 / 5.728 | 0 | 142.6 / 0 | 1.652 | 0 / 0 / 0 | — | — |
| assemblies/compound-weld | diverged | 2 | 126 | 5.64 / 4.894 | 179.2 | 34.83 / 14.63 | 4.045 | 0 / 0 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture assemblies/compound-weld --takes 21` |
| chaos/welded-clusters | diverged | 2 | 19 | 5.632 / 5.629 | 128.4 | 57.97 / 53.65 | 3.173 | 0 / 19 / 0 | 0.8691 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/welded-clusters --takes 21` |
| core-review/world-roots-client | diverged | 2 | 1 | 5.625 / 5.625 | 0 | 16 / 0 | 0 | 0 / 0 / 0 | — | — |
| core-review/world-roots-server | diverged | 2 | 1 | 5.625 / 5.625 | 0 | 16 / 0 | 0.09578 | 0 / 0 / 0 | — | — |
| bounce/custom-elastic | diverged | 2 | 20 | 5.485 / 4.288 | 0 | 129.9 / 0 | 1.7 | 0 / 0 / 0 | — | — |
| games/ten-pin-lane | diverged | 2 | 1 | 5.178 / 5.017 | 125 | 50.94 / 68.68 | 23.43 | 0 / 48 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/ten-pin-lane --takes 21` |
| assemblies/release-anchored-tip | diverged | 2 | 56 | 5.126 / 3.927 | 0 | 6.54 / 0 | 4.799 | 0 / 0 / 0 | — | — |
| perf-baseline/client/pile-0010-asleep | diverged | 3 | 480 | 5.092 / 0.03351 | 0.4681 | 45.78 / 0.3313 | 4.796 | 0 / 0 / 0 | 0.0004126 | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/pile-0010-asleep --takes 21` |
| measure-constraints/control-edge-cases | diverged | 2 (archive) | 0 | 5.073 / 5.073 | 179.8 | 4 / 6.958 | 0.5389 | 155 / 0 / 0 | — | — |
| machines/pressure-platform | diverged | 2 | 1 | 5.041 / 4.568 | 0.4741 | 37.2 / 0.5026 | 0.4079 | 0 / 1 / 0 | — | — |
| drop/cylinder-corner-high | diverged | 2 (archive) | 1 | 5.02 / 5.02 | 11.99 | 206 / 4.551 | 3.03 | 0 / 0 / 0 | — | — |
| drop/ball-edge-low | diverged | 2 | 1 | 4.984 / 4.984 | 125.4 | 35.91 / 3.704 | 3.292 | 0 / 0 / 0 | — | — |
| machines/belt-to-bin | diverged | 2 | 53 | 4.974 / 4.974 | 179.9 | 65.57 / 35.45 | 3.644 | 0 / 57 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture machines/belt-to-bin --takes 21` |
| perf-baseline/client/pile-3000-asleep | diverged | 3 | 480 | 4.937 / 0.0337 | 0.4639 | 45.78 / 0.3314 | 2.263 | 0 / 0 / 0 | 0.00004654 | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/pile-3000-asleep --takes 21` |
| perf-baseline/pile-3000-fall | diverged | 3 | 120 | 4.899 / 0.03418 | 0.4579 | 45.78 / 0.3316 | 1.093 | 0 / 0 / 0 | 0.5127 | — |
| perf-baseline/pile-3000-asleep | diverged | 3 | 480 | 4.888 / 0.0337 | 0.4638 | 45.78 / 0.3314 | 0.3508 | 0 / 0 / 0 | 0.0000341 | — |
| perf-baseline/client/pile-3000-fall | diverged | 3 | 120 | 4.861 / 0.03348 | 0.4668 | 45.78 / 0.3314 | 2.565 | 0 / 0 / 0 | 1.042 | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/pile-3000-fall --takes 21` |
| perf-baseline/pile-1000-fall | diverged | 3 | 120 | 4.861 / 0.03351 | 0.4668 | 45.78 / 0.3314 | 4.094 | 0 / 0 / 0 | 0.5543 | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/pile-1000-fall --takes 21` |
| drop/cornerwedge-edge-high | diverged | 2 | 1 | 4.762 / 4.762 | 152.8 | 170.2 / 20.47 | 5.065 | 0 / 0 / 0 | — | — |
| machines/part-fit-preview | diverged | 2 | 1 | 4.689 / 4.006 | 89.93 | 55.59 / 10.93 | 0 | 0 / 10 / 0 | — | — |
| bounce/weights-equal | diverged | 2 | 95 | 4.561 / 0.008631 | 0 | 100.2 / 0 | 3.825 | 0 / 0 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture bounce/weights-equal --takes 21` |
| bounce/weights-body-dominant | diverged | 2 (archive) | 95 | 4.506 / 4.506 | 0 | 126.7 / 0 | 3.151 | 0 / 0 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture bounce/weights-body-dominant --takes 21` |
| assemblies/pivot-falling-model | diverged | 2 | 32 | 4.394 / 1.696 | 0.000001072 | 4.905 / 0 | 4.081 | 0 / 0 / 0 | — | — |
| measure-constraints/axis-and-defaults | diverged | 2 (archive) | 0 | 4.285 / 4.285 | 180 | 2.006 / 952.9 | 0.2 | 127 / 0 / 0 | — | — |
| perf-baseline/pile-1000-asleep | diverged | 3 | 480 | 4.128 / 0.03423 | 0.457 | 45.78 / 0.3314 | 1.924 | 0 / 0 / 0 | 0.0001085 | — |
| perf-baseline/client/blast-500 | diverged | 3 | 150 | 4.047 / 4.047 | 119.3 | 19.88 / 14.49 | 4.594 | 0 / 0 / 0 | 1.119 | 2 of 3 outcome 1, 1 of 3 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/blast-500 --takes 21` |
| shapes/cornerwedge-on-ball | diverged | 2 | 1 | 4.008 / 2.884 | 167.2 | 62.9 / 38.98 | 0 | 0 / 0 / 0 | — | — |
| limits/thin-wall-starting-phase | diverged | 2 | 1 | 4 / 4 | 16.84 | 299.7 / 0.6486 | 8 | 0 / 0 / 0 | — | — |
| chaos/settling-shelves | diverged | 2 | 2 | 3.964 / 3.942 | 120.7 | 75.47 / 33.58 | 6.819 | 0 / 41 / 0 | 1.048 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/settling-shelves --takes 21` |
| measure-contact/rebound-height | diverged | 2 (archive) | 145 | 3.957 / 3.957 | 0 | 223 / 0 | 2.21 | 0 / 0 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-contact/rebound-height --takes 21` |
| gravity/spin-principal | diverged | 2 | 1 | 3.897 / 2.03 | 9.338 | 3.27 / 0.009681 | 3.87 | 0 / 0 / 0 | — | — |
| measure-humanoid/r15-scaling-layout | diverged | 2 | 1 | 3.706 / 3.706 | 0.2123 | 32.95 / 0.02148 | 3.471 | 37 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/r15-scaling-layout --takes 21` |
| sleep/remove-support | diverged | 2 | 1 | 3.644 / 2.479 | 0.009298 | 5.309 / 0.004362 | 1.699 | 0 / 0 / 0 | — | — |
| rolling/ball-slope-steep | diverged | 2 | 2 | 3.582 / 2.184 | 100.4 | 2.221 / 1.076 | 2.984 | 0 / 0 / 0 | — | — |
| limits/wall-thin-fast | diverged | 2 | 4 | 3.542 / 0.000366 | 0 | 0 / 0 | 10.62 | 0 / 0 / 0 | — | — |
| measure-humanoid/client/death-collision | diverged | 2 (archive) | 0 | 3.542 / 3.542 | 18.9 | 26.16 / 0.8532 | 0 | 279 / 122 / 0 | — | — |
| drop/ball-corner-high | diverged | 2 | 1 | 3.48 / 2.295 | 9.321 | 2.268 / 0.06401 | 18.61 | 0 / 0 / 0 | — | — |
| perf-baseline/bowl-100 | diverged | 3 | 180 | 3.461 / 3.461 | 165.8 | 20.88 / 14.93 | 4.254 | 0 / 0 / 0 | 0.1483 | 2 of 3 outcome 1, 1 of 3 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/bowl-100 --takes 21` |
| assemblies/reroot-priority | diverged | 2 | 1 | 3.36 / 3.36 | 2.145 | 3.863 / 0.003675 | 2.31 | 0 / 0 / 0 | — | — |
| perf-baseline/vehicle-suspension | diverged | 3 | 180 | 3.359 / 3.359 | 3.227 | 28.48 / 1.076 | 16.71 | 0 / 0 / 0 | 0.05564 | 1 of 3 outcome 1, 1 of 3 outcome 2, 1 of 3 outcome 3. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/vehicle-suspension --takes 21` |
| measure-humanoid/client/upright-response | diverged | 2 (archive) | 0 | 3.275 / 2.916 | 177.2 | 31.59 / 39.06 | 0 | 125 / 0 / 0 | — | — |
| measure-humanoid/upright-response | diverged | 2 (archive) | 0 | 3.273 / 2.929 | 177.2 | 31.59 / 36.26 | 1.363 | 125 / 0 / 0 | — | — |
| measure-humanoid/death-collision | diverged | 2 (archive) | 0 | 3.249 / 3.222 | 1.868 | 26.16 / 1.042 | 0.1188 | 279 / 122 / 0 | — | — |
| characters/tethered-prop-preview | diverged | 2 | 11 | 3.233 / 2.808 | 0.00001488 | 45.87 / 0 | 0 | 1 / 1 / 0 | — | — |
| assemblies/teleport-root | diverged | 2 | 34 | 3.134 / 3.134 | 5.269e-7 | 4.905 / 0 | 2.425 | 0 / 0 / 0 | — | — |
| measure-contact/step-birth | diverged | 2 | 4 | 3.055 / 3.055 | 0.2651 | 207.6 / 1.285 | 4.813 | 74 / 0 / 0 | — | — |
| measure-constraints/alignment-gains | diverged | 2 | 1 | 3 / 3 | 47.73 | 198.5 / 70 | 1.217 | 111 / 0 / 0 | — | — |
| gravity/thrown-apex | diverged | 2 | 12 | 2.955 / 2.955 | 0 | 3.27 / 0 | 4.494 | 0 / 0 / 0 | — | — |
| drop/ball-edge-high | diverged | 2 | 9 | 2.922 / 1.878 | 18.4 | 2.311 / 0.1347 | 3.589 | 0 / 0 / 0 | — | — |
| measure-contact/client/step-birth | diverged | 2 (archive) | 1 | 2.912 / 0.01964 | 0.1165 | 208.4 / 0.07953 | 0 | 74 / 0 / 0 | — | — |
| perf-baseline/client/pile-1000-fall | diverged | 3 | 120 | 2.909 / 0.03329 | 0.4648 | 45.78 / 0.3315 | 2.865 | 0 / 0 / 0 | 1.163 | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/pile-1000-fall --takes 21` |
| perf/dominoes-500 | diverged | 2 | 300 | 2.822 / 0.3136 | 89.56 | 28.05 / 16.13 | 2.439 | 0 / 0 / 0 | 12.52 | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture perf/dominoes-500 --takes 21` |
| perf/bowl-200 | diverged | 2 | 60 | 2.629 / 1.724 | 179.7 | 93.61 / 65.78 | 28.46 | 0 / 0 / 0 | 1.751 | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf/bowl-200 --takes 21` |
| shapes/wedge-on-ball | diverged | 2 | 66 | 2.618 / 1.562 | 179.9 | 4.075 / 6.435 | 8.663 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture shapes/wedge-on-ball --takes 21` |
| measure-constraints/slack-winch | diverged | 2 | 0 | 2.531 / 2.531 | 0 | 2 / 0 | 1.466 | 179 / 0 / 0 | — | — |
| rolling/slip-to-roll | diverged | 2 | 1 | 2.382 / 2.382 | 121.5 | 2.038 / 2.009 | 0.2146 | 0 / 0 / 0 | — | — |
| drop/block-scale-face | diverged | 2 | 5 | 2.362 / 0.4881 | 115.4 | 197.9 / 37.62 | 1.422 | 0 / 14 / 0 | — | — |
| drop/cornerwedge-scale-face | diverged | 2 (archive) | 6 | 2.362 / 0.2139 | 25.98 | 197.9 / 33.55 | 4.241 | 0 / 13 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/cornerwedge-scale-face --takes 21` |
| drop/ball-flat-high | diverged | 2 | 1 | 2.362 / 0.01349 | 0 | 197.9 / 0 | 2.782 | 0 / 0 / 0 | — | — |
| shapes/ball-on-ball | diverged | 2 | 1 | 2.353 / 2.353 | 31.77 | 75.06 / 7.561 | 0 | 0 / 0 / 0 | — | — |
| characters/pressure-push | diverged | 2 | 1 | 2.257 / 2.257 | 5.092 | 26.25 / 3.876 | 0.003333 | 1 / 16 / 0 | — | — |
| rolling/cylinder-slope-steep | diverged | 2 | 2 | 2.244 / 2.244 | 57.16 | 4.235 / 3.225 | 1.056 | 0 / 0 / 0 | — | — |
| drop/ball-corner-low | diverged | 2 | 1 | 2.208 / 2.208 | 79.5 | 4.059 / 1.182 | 3.653 | 0 / 0 / 0 | — | — |
| gravity/velocity-before-parent | diverged | 2 | 1 | 2.19 / 0.1907 | 11.43 | 3.27 / 0.4596 | 5.614 | 0 / 0 / 0 | — | — |
| shapes/cylinder-on-wedge | diverged | 2 | 66 | 2.181 / 2.181 | 96.1 | 75.15 / 8.322 | 3.051 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture shapes/cylinder-on-wedge --takes 21` |
| perf-baseline/client/pile-1000-asleep | diverged | 3 | 480 | 2.108 / 0.03351 | 0.4683 | 45.78 / 0.3313 | 2.207 | 0 / 0 / 0 | 0.00009268 | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/pile-1000-asleep --takes 21` |
| limits/wall-thick-fast | diverged | 2 | 1 | 2.061 / 2.061 | 50.47 | 0.8542 / 1.433 | 3.534 | 0 / 0 / 0 | — | — |
| rolling/cylinder-slope-short-edge | diverged | 2 | 1 | 2.008 / 1.053 | 15.99 | 2.155 / 1.752 | 4.454 | 0 / 0 / 0 | — | — |
| measure-contact/client/step-reversal | diverged | 2 (archive) | 1 | 1.929 / 0.8644 | 120.3 | 369.2 / 5.744 | 0 | 0 / 0 / 0 | — | — |
| rolling/ball-slope-short-edge | diverged | 2 | 2 | 1.925 / 1.258 | 28.37 | 5.534 / 0.605 | 4.054 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-flat-high | diverged | 2 | 45 | 1.909 / 0.04168 | 0.06503 | 197.1 / 0.05894 | 1.223 | 0 / 0 / 0 | — | — |
| drop/ball-scale-face | diverged | 2 | 5 | 1.862 / 0.0269 | 0 | 197.1 / 0 | 2.452 | 0 / 17 / 0 | — | — |
| drop/cylinder-flat-high | diverged | 2 | 5 | 1.839 / 1.025 | 0.4264 | 72.3 / 0.1195 | 1.798 | 0 / 0 / 0 | — | — |
| drop/truss-flat-high | diverged | 2 | 1 | 1.839 / 1.249 | 2.359 | 70.77 / 0.1843 | 1.829 | 0 / 0 / 0 | — | — |
| bounce/materials-limestone | diverged | 2 | 1 | 1.829 / 0.01818 | 0 | 90.24 / 0 | 0.9431 | 0 / 0 / 0 | — | — |
| drop/block-flat-high | diverged | 2 | 1 | 1.807 / 0.07211 | 0.02802 | 196.2 / 0.02698 | 2.439 | 0 / 0 / 0 | — | — |
| drop/truss-edge-high | diverged | 2 | 130 | 1.804 / 1.801 | 179.9 | 181 / 24.74 | 51.34 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/truss-edge-high --takes 21` |
| gravity/impulse-centre | diverged | 2 (archive) | 1 | 1.74 / 0.4087 | 0 | 3.27 / 0 | 2.257 | 0 / 0 / 0 | — | — |
| assemblies/teleport-tip | diverged | 2 | 8 | 1.72 / 0.4805 | 0.000001183 | 2.452 / 0 | 1.189 | 0 / 0 / 0 | — | — |
| perf-baseline/client/tower-ten-high | diverged | 3 | 316 | 1.701 / 1.693 | 7.557 | 12.54 / 0.3448 | 1.418 | 0 / 0 / 0 | 0.3137 | — |
| gravity/upward-speed-bands | diverged | 2 | 1 | 1.689 / 1.689 | 0 | 2.453 / 0 | 5.631 | 0 / 0 / 0 | — | — |
| bounce/ball-on-ball-glancing | diverged | 2 | 15 | 1.673 / 1.673 | 34.81 | 20.59 / 6.686 | 1.686 | 0 / 0 / 0 | — | — |
| games/domino-lane | diverged | 2 | 1 | 1.659 / 0.2642 | 52.11 | 27.71 / 15.19 | 0.7621 | 0 / 16 / 0 | — | — |
| perf-baseline/client/bowl-100 | diverged | 3 | 180 | 1.654 / 0.06441 | 135.2 | 46.07 / 29.12 | 4.806 | 0 / 0 / 0 | 0.2411 | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/bowl-100 --takes 21` |
| measure-contact/step-flight | diverged | 2 | 1 | 1.635 / 0.01755 | 0.2111 | 3.27 / 0.01844 | 2.221 | 107 / 0 / 0 | — | — |
| gravity/impulse-position-centre | diverged | 2 | 7 | 1.634 / 0.4087 | 0 | 3.27 / 0 | 2.053 | 0 / 0 / 0 | — | — |
| filters/groups-pass | diverged | 2 | 1 | 1.611 / 1.611 | 0 | 2.452 / 0 | 2.207 | 0 / 0 / 0 | — | — |
| games/knockback-ring | diverged | 2 | 20 | 1.566 / 1.458 | 36.41 | 12.87 / 15.97 | 1.63 | 0 / 8 / 0 | — | — |
| kinematic/descending-floor | diverged | 2 | 1 | 1.552 / 0.01866 | 0.4793 | 48.85 / 0.03295 | 1.32 | 0 / 0 / 0 | — | — |
| measure-contact/rebound-grid | diverged | 2 | 4 | 1.538 / 1.538 | 0 | 0.0000039 / 0 | 1.741 | 0 / 0 / 0 | — | — |
| gravity/spin-oblique | diverged | 2 | 1 | 1.514 / 0.4086 | 23.14 | 3.27 / 1.207 | 1.719 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-corner-low | diverged | 2 | 4 | 1.445 / 1.445 | 10.13 | 9.909 / 5.546 | 0.3504 | 0 / 0 / 0 | — | — |
| games/domino-fork | diverged | 2 | 1 | 1.426 / 1.207 | 46.06 | 47.2 / 20.28 | 1.614 | 0 / 15 / 0 | — | — |
| measure-contact/client/rolling-spin | diverged | 2 (archive) | 180 | 1.412 / 1.412 | 24.14 | 3.591 / 3.434 | 2.734 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/client/rolling-spin --takes 21` |
| shapes/cylinder-rim-plate | diverged | 2 | 4 | 1.395 / 0.4079 | 17.88 | 91.82 / 8.883 | 1.11 | 0 / 0 / 0 | — | — |
| measure-contact/rebound-threshold | diverged | 2 | 1 | 1.332 / 0.6255 | 0 | 127.9 / 0 | 2.131 | 0 / 0 / 0 | — | — |
| rolling/cylinder-axis-downhill | diverged | 2 | 1 | 1.272 / 1.019 | 179.8 | 5.112 / 9.18 | 0.8083 | 0 / 0 / 0 | — | — |
| measure-contact/rolling-spin | diverged | 2 (archive) | 180 | 1.224 / 1.224 | 21.48 | 3.279 / 4.262 | 2.567 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/rolling-spin --takes 21` |
| drop/block-corner-low | diverged | 2 | 4 | 1.221 / 1.214 | 6.762 | 21.93 / 9.814 | 0.3158 | 0 / 0 / 0 | — | — |
| measure-contact/rebound-cutoff | diverged | 2 | 1 | 1.198 / 1.198 | 0 | 0.2877 / 0 | 1.597 | 0 / 0 / 0 | — | — |
| shapes/cornerwedge-empty-half | diverged | 2 | 15 | 1.197 / 1.197 | 142 | 2.182 / 2.506 | 1.202 | 0 / 0 / 0 | — | — |
| rolling/cylinder-floor | diverged | 2 | 1 | 1.177 / 0.8786 | 31.31 | 1.586 / 1.755 | 0.4651 | 0 / 0 / 0 | — | — |
| measure-contact/client/step-flight | diverged | 2 (archive) | 1 | 1.161 / 0.09781 | 0.2998 | 137.3 / 0.01916 | 0 | 107 / 0 / 0 | — | — |
| measure-contact/client/step-stall | diverged | 2 | 1 | 1.149 / 1.149 | 0 | 2.058 / 0 | 0 | 31 / 0 / 0 | — | — |
| seed/ball-drop | diverged | 2 | 1 | 1.132 / 0.01207 | 0 | 50.81 / 0 | 0.8379 | 0 / 11 / 0 | 0.01214 | — |
| shapes/ball-on-cylinder | diverged | 2 | 1 | 1.122 / 1.122 | 34.06 | 75.13 / 6.437 | 0.3637 | 0 / 0 / 0 | — | — |
| stacking/offset-three | diverged | 2 (archive) | 174 | 1.102 / 1.099 | 10.36 | 13.15 / 4.473 | 0.3228 | 0 / 0 / 0 | — | — |
| games/domino-spiral | diverged | 2 | 1 | 1.094 / 0.3089 | 40.54 | 33.73 / 16.68 | 1.105 | 0 / 10 / 0 | — | — |
| perf-baseline/pile-0100-asleep | diverged | 3 | 480 | 1.083 / 0.03219 | 0.4369 | 3.27 / 0.3348 | 1.157 | 0 / 0 / 0 | 0.0002687 | — |
| measure-contact/client/rebound-cutoff | diverged | 2 | 1 | 1.065 / 1.065 | 0 | 0.2877 / 0 | 1.464 | 0 / 0 / 0 | — | — |
| limits/destroy-height-assembly | diverged | 2 | 1 | 1.063 / — | 0 | 2.453 / 0 | 1.403 | 0 / 2 / 0 | — | — |
| bounce/weights-floor-dominant | diverged | 2 | 23 | 1.052 / 0.002051 | 0 | 81.38 / 0 | 0.9401 | 0 / 0 / 0 | — | — |
| shapes/wedge-empty-half | diverged | 2 | 15 | 1.05 / 1.05 | 149.7 | 1.635 / 2.663 | 1.76 | 0 / 0 / 0 | — | — |
| perf-baseline/pile-0100-fall | diverged | 3 | 120 | 1.046 / 0.03373 | 0.4142 | 4.088 / 0.2734 | 1.686 | 0 / 0 / 0 | 0.5399 | — |
| shapes/cylinder-on-cornerwedge | diverged | 2 | 1 | 1.038 / 0.3719 | 42.46 | 75.15 / 9.455 | 1.49 | 0 / 0 / 0 | — | — |
| shapes/cylinder-on-block | diverged | 2 | 1 | 1.038 / 0.4184 | 42.54 | 75.15 / 9.172 | 0.002864 | 0 / 0 / 0 | — | — |
| bounce/materials-plastic | diverged | 2 | 1 | 1.017 / 0.02484 | 0 | 49.37 / 0 | 0.31 | 0 / 0 / 0 | — | — |
| kinematic/velocity-drag-free | diverged | 2 | 1 | 1.017 / 0.6904 | 0.0196 | 0.981 / 0.001225 | 0.4047 | 0 / 0 / 0 | — | — |
| perf-baseline/client/pile-0100-fall | diverged | 3 | 120 | 1.012 / 0.03348 | 0.4691 | 4.905 / 0.3727 | 1.114 | 0 / 0 / 0 | 0.8162 | — |
| perf-baseline/pile-0010-asleep | diverged | 3 | 480 | 1.008 / 0.03329 | 0.4637 | 45.78 / 0.3319 | 1.175 | 0 / 0 / 0 | 0.0003246 | — |
| shapes/block-on-ball | diverged | 2 | 1 | 0.9896 / 0.9896 | 34.89 | 74.34 / 9.612 | 0 | 0 / 0 / 0 | — | — |
| shapes/truss-on-ball | diverged | 2 | 1 | 0.9896 / 0.9896 | 34.89 | 74.34 / 9.612 | 0.7996 | 0 / 0 / 0 | — | — |
| shapes/block-on-truss | diverged | 2 | 1 | 0.9804 / 0.01286 | 0.4635 | 75.15 / 0.03225 | 0 | 0 / 0 / 0 | — | — |
| shapes/truss-on-truss | diverged | 2 | 1 | 0.9804 / 0.01286 | 0.4635 | 75.15 / 0.03225 | 1.036 | 0 / 0 / 0 | — | — |
| shapes/wedge-on-truss | diverged | 2 | 1 | 0.9784 / 0.01326 | 0.8597 | 75.15 / 0.9705 | 0.119 | 0 / 0 / 0 | — | — |
| shapes/block-on-cornerwedge | diverged | 2 | 1 | 0.978 / 0.01256 | 0.659 | 75.15 / 0.8013 | 0 | 0 / 0 / 0 | — | — |
| shapes/truss-on-cornerwedge | diverged | 2 | 1 | 0.978 / 0.01256 | 0.659 | 75.15 / 0.8013 | 0 | 0 / 0 / 0 | — | — |
| shapes/truss-on-wedge | diverged | 2 | 1 | 0.978 / 0.01256 | 0.659 | 75.15 / 0.8013 | 1.036 | 0 / 0 / 0 | — | — |
| shapes/block-on-block | diverged | 2 | 1 | 0.978 / 0.01668 | 0.4942 | 75.15 / 0.03103 | 0 | 0 / 0 / 0 | — | — |
| shapes/truss-on-block | diverged | 2 | 1 | 0.978 / 0.01668 | 0.4942 | 75.15 / 0.03103 | 0 | 0 / 0 / 0 | — | — |
| shapes/wedge-on-cornerwedge | diverged | 2 | 1 | 0.9755 / 0.009236 | 0.9949 | 75.15 / 1.031 | 0.1048 | 0 / 0 / 0 | — | — |
| shapes/wedge-on-block | diverged | 2 | 1 | 0.9752 / 0.01171 | 0.5442 | 75.15 / 0.02912 | 0.0637 | 0 / 0 / 0 | — | — |
| shapes/cornerwedge-on-truss | diverged | 2 | 1 | 0.9692 / 0.02076 | 0.5984 | 75.15 / 0.03071 | 0 | 0 / 0 / 0 | — | — |
| shapes/cornerwedge-on-wedge | diverged | 2 | 1 | 0.9683 / 0.009499 | 1.181 | 75.15 / 1.21 | 0.00006897 | 0 / 0 / 0 | — | — |
| shapes/cornerwedge-on-block | diverged | 2 | 1 | 0.9683 / 0.009497 | 1.181 | 75.15 / 1.21 | 0 | 0 / 0 / 0 | — | — |
| shapes/ball-on-truss | diverged | 2 | 1 | 0.9532 / 0.06434 | 1.255 | 75.15 / 0.5476 | 0.05394 | 0 / 0 / 0 | — | — |
| shapes/ball-on-cornerwedge | diverged | 2 | 1 | 0.9532 / 0.06434 | 1.255 | 75.15 / 0.5476 | 0 | 0 / 0 / 0 | — | — |
| shapes/ball-on-wedge | diverged | 2 | 1 | 0.9532 / 0.06434 | 1.255 | 75.15 / 0.5476 | 0 | 0 / 0 / 0 | — | — |
| shapes/ball-on-block | diverged | 2 | 1 | 0.9532 / 0.06434 | 1.255 | 75.15 / 0.5476 | 0.1681 | 0 / 0 / 0 | — | — |
| bounce/materials-salt | diverged | 2 (archive) | 1 | 0.9401 / 0.02484 | 0 | 18.03 / 0 | 0.6165 | 0 / 0 / 0 | — | — |
| bounce/weights-both-zero | diverged | 2 | 23 | 0.9401 / 0.00005239 | 0 | 2.453 / 0 | 0.9401 | 0 / 0 / 0 | — | — |
| games/shuffleboard | diverged | 2 | 48 | 0.9322 / 0.7173 | 109.9 | 25.96 / 9.953 | 0.8541 | 0 / 1 / 0 | — | — |
| perf-baseline/client/pile-0001-asleep | diverged | 3 | 480 | 0.9299 / 0.0006458 | 0.03113 | 4.905 / 0.02517 | 5.368 | 0 / 0 / 0 | 0.000392 | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/pile-0001-asleep --takes 21` |
| rolling/cylinder-slope-shallow | diverged | 2 | 1 | 0.9223 / 0.9223 | 28.41 | 2.749 / 1.037 | 0.7238 | 0 / 0 / 0 | — | — |
| measure-contact/step-stall | diverged | 2 (archive) | 4 | 0.9158 / 0.6995 | 0 | 3.355 / 0 | 5.953 | 31 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/step-stall --takes 21` |
| rolling/cylinder-wall | diverged | 2 | 1 | 0.8966 / 0.8966 | 13.41 | 6.242 / 4.514 | 0.4651 | 0 / 0 / 0 | — | — |
| filters/groups-switch | diverged | 2 | 14 | 0.8885 / 0.2328 | 0.3381 | 65.74 / 0.02704 | 1.013 | 0 / 0 / 0 | — | — |
| shapes/block-on-wedge | diverged | 2 | 1 | 0.8876 / 0.01188 | 0.5161 | 74.34 / 0.03247 | 0.518 | 0 / 0 / 0 | — | — |
| limits/destroy-height-default | diverged | 2 | 11 | 0.872 / 0 | 0 | 3.27 / 0 | 0.9401 | 0 / 1 / 0 | — | — |
| games/drop-through-gates | diverged | 2 | 1 | 0.8622 / 0.007862 | 0 | 73.1 / 0 | 0.353 | 0 / 11 / 0 | — | — |
| friction/ramp-threshold-low | diverged | 2 | 1 | 0.8079 / 0.8079 | 0.3418 | 3.29 / 0.008404 | 0.1934 | 0 / 0 / 0 | — | — |
| shapes/cornerwedge-on-cornerwedge | diverged | 2 | 1 | 0.8056 / 0.009543 | 1.179 | 75.15 / 1.21 | 0.7451 | 0 / 0 / 0 | — | — |
| filters/disable-floor | diverged | 2 | 1 | 0.7866 / 0.7866 | 0.431 | 28.05 / 0.03023 | 2.971 | 0 / 10 / 0 | — | — |
| perf-baseline/client/pile-0010-fall | diverged | 3 | 120 | 0.7562 / 0.03417 | 0.4576 | 45.78 / 0.332 | 4.506 | 0 / 0 / 0 | 0.1919 | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/pile-0010-fall --takes 21` |
| events/touch-phases | diverged | 2 (archive) | 0 | 0.75 / 0.75 | 0 | 0 / 0 | 0.875 | 0 / 5 / 0 | — | — |
| limits/destroy-height-write | diverged | 2 | 19 | 0.7357 / 0 | 0 | 2.453 / 0 | 1.008 | 0 / 1 / 0 | — | — |
| measure-contact/client/moving-base | diverged | 2 (archive) | 1 | 0.7201 / 0.01514 | 0.1214 | 22.9 / 0.006651 | 0.7118 | 0 / 0 / 0 | — | — |
| limits/wall-thin-slow | diverged | 2 | 3 | 0.7 / 0.05876 | 0.5949 | 0.01994 / 0.03507 | 0.7 | 0 / 0 / 0 | — | — |
| bounce/custom-partial | diverged | 2 | 20 | 0.6816 / 0.003274 | 0 | 87.92 / 0 | 0.8175 | 0 / 0 / 0 | — | — |
| perf-baseline/client/pile-0100-asleep | diverged | 3 | 480 | 0.6778 / 0.03351 | 0.4435 | 4.905 / 0.3162 | 2.07 | 0 / 0 / 0 | High host load (78% CPU) | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/pile-0100-asleep --takes 21` |
| limits/very-heavy | diverged | 2 | 20 | 0.654 / 0.03282 | 1.654 | 87.92 / 1.86 | 0.8039 | 0 / 0 / 0 | — | — |
| perf-baseline/pile-0001-fall | diverged | 3 | 120 | 0.654 / 0.0002284 | 0.02071 | 3.27 / 0.02615 | 0.654 | 0 / 0 / 0 | 0.02959 | — |
| assemblies/anchor-moving-tip | diverged | 2 | 4 | 0.654 / 0.2316 | 0 | 2.453 / 0 | 0.654 | 0 / 0 / 0 | — | — |
| limits/very-light | diverged | 2 | 20 | 0.6439 / 0.008219 | 0.5687 | 87.1 / 0.0399 | 1.281 | 0 / 0 / 0 | — | — |
| seed/stack | diverged | 2 | 150 | 0.64 / 0.2022 | 7.918 | 29.81 / 10.68 | 0 | 0 / 0 / 0 | — | — |
| bounce/ball-on-ball-centred | diverged | 2 | 1 | 0.6311 / 0.6311 | 0 | 27.27 / 0 | 0.6335 | 0 / 0 / 0 | — | — |
| filters/solid-touch-ended | diverged | 2 | 1 | 0.6306 / 0.3578 | 0.431 | 59.97 / 1.398 | 0.4621 | 0 / 14 / 0 | — | — |
| assemblies/break-weld-in-flight | diverged | 2 | 1 | 0.6249 / 0.6249 | 3.805 | 0.9653 / 0.002499 | 4.278 | 0 / 0 / 0 | — | — |
| perf-baseline/client/pile-0001-fall | diverged | 3 | 120 | 0.6162 / 0.0001995 | 0.009242 | 46.6 / 0.0008916 | 0.6113 | 0 / 0 / 0 | 0.07136 | — |
| seed/ramp | diverged | 2 | 1 | 0.6118 / 0.4054 | 34.66 | 24.64 / 26.4 | 0.5735 | 0 / 0 / 0 | — | — |
| perf/pile-100 | diverged | 2 | 45 | 0.5932 / 0.5865 | 4.426 | 62.22 / 3.826 | 0.9098 | 0 / 0 / 0 | 4.599 | — |
| measure-contact/moving-base | diverged | 2 | 1 | 0.5608 / 0.04059 | 0.1602 | 24.54 / 0.006913 | 0.6642 | 0 / 0 / 0 | — | — |
| friction/slide-mud | diverged | 2 (archive) | 1 | 0.5606 / 0.0953 | 0.01823 | 3.163 / 0.00227 | 0.544 | 0 / 0 / 0 | — | — |
| friction/slide-neon | diverged | 2 (archive) | 1 | 0.5494 / 0.174 | 0.02874 | 6.654 / 0.006209 | 0.4395 | 0 / 0 / 0 | — | — |
| perf/pile-10 | diverged | 2 | 45 | 0.5486 / 0.06463 | 0.8172 | 53.09 / 0.8494 | 0.608 | 0 / 0 / 0 | 0.08019 | — |
| filters/groups-collide | diverged | 2 | 14 | 0.5358 / 0.3365 | 9.602 | 27.65 / 10.14 | 0.8222 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-edge-low | diverged | 2 | 1 | 0.5254 / 0.5253 | 12.88 | 12.85 / 13.32 | 0.3168 | 0 / 0 / 0 | — | — |
| filters/enable-floor | diverged | 2 | 1 | 0.5187 / 0.009274 | 0.431 | 28.05 / 0.6701 | 0.3368 | 0 / 9 / 0 | — | — |
| measure-contact/slide-grid | diverged | 2 (archive) | 1 | 0.503 / 0.1667 | 0.01273 | 3.639 / 0.001147 | 0.6689 | 0 / 0 / 0 | — | — |
| friction/slide-marble | diverged | 2 (archive) | 1 | 0.4979 / 0.1197 | 0.02282 | 6.62 / 0.002729 | 0.4972 | 0 / 0 / 0 | — | — |
| friction/slide-fabric | diverged | 2 (archive) | 1 | 0.4959 / 0.1245 | 0.01991 | 7.967 / 0.002635 | 0.4706 | 0 / 0 / 0 | — | — |
| friction/slide-forcefield | diverged | 2 (archive) | 1 | 0.4782 / 0.231 | 0.02661 | 7.98 / 0.005391 | 0.4754 | 0 / 0 / 0 | — | — |
| friction/slide-cardboard | diverged | 2 (archive) | 1 | 0.477 / 0.1024 | 0.02377 | 7.547 / 0.004451 | 0.4273 | 0 / 0 / 0 | — | — |
| rolling/ball-floor | diverged | 2 | 1 | 0.4664 / 0.01212 | 13.38 | 0.4896 / 0.009949 | 0.4664 | 0 / 0 / 0 | — | — |
| rolling/ball-wall | diverged | 2 | 1 | 0.4649 / 0.324 | 13.33 | 7.017 / 3.861 | 0.4658 | 0 / 0 / 0 | — | — |
| friction/slide-cobblestone | diverged | 2 (archive) | 1 | 0.4624 / 0.1164 | 1.586 | 6.872 / 2.594 | 0.4586 | 0 / 0 / 0 | — | — |
| drop/wedge-corner-low | diverged | 2 | 2 | 0.4612 / 0.4612 | 12.22 | 23.31 / 6.847 | 0.3134 | 0 / 0 / 0 | — | — |
| filters/no-collision-released | diverged | 2 | 1 | 0.4515 / 0.009274 | 0.4022 | 28.05 / 0.67 | 0.3368 | 0 / 0 / 0 | — | — |
| perf-baseline/pile-0001-asleep | diverged | 3 | 480 | 0.4496 / 0.0003243 | 0.02177 | 2.453 / 0.02565 | 1.85 | 0 / 0 / 0 | 0.0005388 | — |
| friction/slide-brick | diverged | 2 (archive) | 1 | 0.4477 / 0.08714 | 0.02124 | 3.155 / 0.00252 | 0.5032 | 0 / 0 / 0 | — | — |
| drop/wedge-edge-low | diverged | 2 | 1 | 0.4438 / 0.07909 | 4.852 | 31.99 / 10.42 | 0.3142 | 0 / 0 / 0 | — | — |
| shapes/wedge-on-wedge | diverged | 2 | 1 | 0.427 / 0.005024 | 0.4656 | 33.19 / 0.0306 | 0 | 0 / 0 / 0 | — | — |
| rolling/ball-slope-shallow | diverged | 2 | 1 | 0.4253 / 0.07605 | 15.32 | 2.764 / 0.1805 | 0.3969 | 0 / 0 / 0 | — | — |
| gravity/shared-clock-sizes | diverged | 2 | 2 | 0.4224 / 0.4224 | 0 | 2.452 / 0 | 1.618 | 0 / 0 / 0 | — | — |
| friction/weights-floor-dominant | diverged | 2 | 1 | 0.3983 / 0.3737 | 0.01729 | 3.274 / 0.00161 | 0.2624 | 0 / 0 / 0 | — | — |
| drop/cylinder-corner-low | diverged | 2 | 1 | 0.3844 / 0.1982 | 5.728 | 30.2 / 3.433 | 0.4167 | 0 / 0 / 0 | — | — |
| friction/slide-corrodedmetal | diverged | 2 (archive) | 1 | 0.3841 / 0.0967 | 0.02583 | 5.171 / 0.002979 | 0.4375 | 0 / 0 / 0 | — | — |
| friction/slide-leather | diverged | 2 (archive) | 1 | 0.3726 / 0.1735 | 0.01569 | 3.292 / 0.002402 | 0.3516 | 0 / 0 / 0 | — | — |
| stacking/pyramid-five | diverged | 2 (archive) | 1 | 0.3708 / 0.2271 | 0.2428 | 11.44 / 0.2398 | 0.03756 | 0 / 0 / 0 | — | — |
| friction/slide-ice | diverged | 2 (archive) | 1 | 0.3682 / 0.3285 | 0.01469 | 3.275 / 0.002939 | 0.4859 | 0 / 0 / 0 | — | — |
| friction/slide-glacier | diverged | 2 (archive) | 1 | 0.3619 / 0.3007 | 0.01739 | 3.275 / 0.002722 | 0.3192 | 0 / 0 / 0 | — | — |
| friction/weights-equal | diverged | 2 | 1 | 0.3575 / 0.01586 | 0.02921 | 1.226 / 0.001953 | 0.3507 | 0 / 0 / 0 | — | — |
| sleep/rest | diverged | 2 | 1 | 0.3498 / 0.009473 | 0.07902 | 41.45 / 0.01338 | 0 | 0 / 0 / 0 | — | — |
| sleep/wake-gravity | diverged | 2 | 1 | 0.3498 / 0.009473 | 0.07902 | 41.45 / 0.01338 | 0 | 0 / 0 / 0 | — | — |
| bounce/custom-inelastic | diverged | 2 | 20 | 0.3469 / 0.00005221 | 0 | 65.33 / 0 | 0.2963 | 0 / 0 / 0 | — | — |
| friction/slide-pavement | diverged | 2 (archive) | 1 | 0.3451 / 0.2255 | 0.02894 | 3.273 / 0.3787 | 0.2214 | 0 / 0 / 0 | — | — |
| friction/slide-smoothplastic | diverged | 2 (archive) | 1 | 0.3444 / 0.2059 | 0.09205 | 3.272 / 0.3862 | 0.3607 | 0 / 0 / 0 | — | — |
| stacking/tower-five | diverged | 2 (archive) | 1 | 0.3409 / 0.1948 | 0.1176 | 12.82 / 0.2153 | 0.09878 | 0 / 0 / 0 | — | — |
| friction/slide-plaster | diverged | 2 (archive) | 1 | 0.3403 / 0.197 | 0.02959 | 3.273 / 0.3758 | 0.2173 | 0 / 0 / 0 | — | — |
| friction/slide-glass | diverged | 2 (archive) | 1 | 0.3378 / 0.182 | 0.09174 | 3.273 / 0.3844 | 0.2305 | 0 / 0 / 0 | — | — |
| assemblies/two-compounds-weldconstraint | diverged | 2 | 2 | 0.3377 / 0.3377 | 10.6 | 0.04528 / 0.2006 | 0.4247 | 0 / 0 / 0 | — | — |
| friction/slide-concrete | diverged | 2 (archive) | 1 | 0.3355 / 0.1652 | 0.09166 | 3.273 / 0.3845 | 0.3602 | 0 / 0 / 0 | — | — |
| bounce/materials-foil | diverged | 2 | 1 | 0.3352 / 0.042 | 0 | 18.44 / 0 | 0.6165 | 0 / 0 / 0 | — | — |
| friction/slide-roofshingles | diverged | 2 (archive) | 1 | 0.3307 / 0.1349 | 0.01539 | 3.274 / 0.002435 | 0.2091 | 0 / 0 / 0 | — | — |
| perf-baseline/pile-0010-fall | diverged | 3 | 120 | 0.327 / 0.03668 | 0.4083 | 45.67 / 0.3334 | 0.752 | 0 / 0 / 0 | 0.1458 | — |
| friction/slide-granite | diverged | 2 (archive) | 1 | 0.318 / 0.08199 | 0.01588 | 3.274 / 0.002427 | 0.3903 | 0 / 0 / 0 | — | — |
| friction/slide-grass | diverged | 2 (archive) | 1 | 0.318 / 0.08553 | 0.01482 | 3.274 / 0.002338 | 0.4931 | 0 / 0 / 0 | — | — |
| friction/slide-pebble | diverged | 2 (archive) | 1 | 0.318 / 0.08119 | 0.01549 | 3.274 / 0.002326 | 0.51 | 0 / 0 / 0 | — | — |
| friction/slide-slate | diverged | 2 (archive) | 1 | 0.318 / 0.08199 | 0.01588 | 3.274 / 0.002429 | 1.114 | 0 / 0 / 0 | — | — |
| friction/slide-carpet | diverged | 2 (archive) | 1 | 0.318 / 0.07875 | 0.01406 | 3.274 / 0.002502 | 0.3175 | 0 / 0 / 0 | — | — |
| drop/truss-corner-low | diverged | 2 | 1 | 0.3179 / 0.0167 | 16.53 | 9.486 / 13.22 | 0.3397 | 0 / 0 / 0 | — | — |
| gravity/zero-gravity | diverged | 2 | 1 | 0.3133 / 0.1044 | 0 | 0 / 0 | 0.1566 | 0 / 0 / 0 | — | — |
| filters/sensor-watched | diverged | 2 | 1 | 0.3125 / 0.0625 | 0 | 0 / 0 | 0.1875 | 0 / 2 / 0 | — | — |
| friction/slide-woodplanks | diverged | 2 (archive) | 1 | 0.3075 / 0.1033 | 0.06013 | 3.273 / 0.07578 | 0.3421 | 0 / 0 / 0 | — | — |
| friction/slide-foil | diverged | 2 (archive) | 1 | 0.3055 / 0.07757 | 0.01549 | 2.816 / 0.00214 | 0.405 | 0 / 0 / 0 | — | — |
| friction/slide-salt | diverged | 2 (archive) | 1 | 0.3048 / 0.1017 | 0.01643 | 3.273 / 0.002129 | 0.4823 | 0 / 0 / 0 | — | — |
| friction/slide-ceramictiles | diverged | 2 (archive) | 1 | 0.3035 / 0.09966 | 0.02887 | 3.274 / 0.3787 | 0.4398 | 0 / 0 / 0 | — | — |
| friction/slide-clayrooftiles | diverged | 2 (archive) | 1 | 0.3035 / 0.09964 | 0.02887 | 3.273 / 0.3787 | 0.3 | 0 / 0 / 0 | — | — |
| events/touch-pair-order | diverged | 2 (archive) | 5 | 0.3 / 4.8e-7 | 0 | 0 / 0 | 0.9 | 0 / 13 / 0 | — | — |
| friction/side-push-concrete | diverged | 2 | 1 | 0.2997 / 0.09077 | 0.01057 | 3.274 / 0.005548 | 0.3283 | 0 / 0 / 0 | — | — |
| friction/slide-snow | diverged | 2 (archive) | 1 | 0.2944 / 0.1017 | 0.0148 | 3.274 / 0.00212 | 0.2297 | 0 / 0 / 0 | — | — |
| friction/slide-leafygrass | diverged | 2 (archive) | 1 | 0.2881 / 0.09389 | 0.01479 | 3.274 / 0.002336 | 0.4885 | 0 / 0 / 0 | — | — |
| friction/slide-crackedlava | diverged | 2 (archive) | 1 | 0.2852 / 0.08597 | 0.01549 | 3.275 / 0.002391 | 0.2788 | 0 / 0 / 0 | — | — |
| friction/spinning-top-rough | diverged | 2 | 170 | 0.2697 / 0.2139 | 81.63 | 3.108 / 7.537 | 0.2892 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture friction/spinning-top-rough --takes 21` |
| kinematic/velocity-drag-wall | diverged | 2 | 1 | 0.2528 / 0.08057 | 0.02473 | 25.64 / 0.007584 | 0.3271 | 0 / 0 / 0 | — | — |
| assemblies/two-compounds-weld | diverged | 2 | 1 | 0.25 / 0.2399 | 6.353 | 0.02398 / 0.1325 | 0.4089 | 0 / 0 / 0 | — | — |
| friction/slide-wood | diverged | 2 (archive) | 1 | 0.2418 / 0.08792 | 0.02729 | 3.042 / 0.002939 | 0.24 | 0 / 0 / 0 | — | — |
| friction/slide-plastic | diverged | 2 (archive) | 1 | 0.2353 / 0.0872 | 0.01571 | 3.288 / 0.002743 | 0.3569 | 0 / 0 / 0 | — | — |
| games/putt-replay | diverged | 2 | 8 | 0.2345 / 0.1799 | 24.81 | 32.47 / 17.46 | 0 | 0 / 6 / 0 | — | — |
| drop/truss-edge-low | diverged | 2 | 1 | 0.2278 / 0.08431 | 6.781 | 24.9 / 8.448 | 0.2743 | 0 / 0 / 0 | — | — |
| friction/slide-ground | diverged | 2 (archive) | 1 | 0.2274 / 0.08989 | 0.2309 | 5.018 / 0.08461 | 0.4637 | 0 / 0 / 0 | — | — |
| bounce/ball-on-ball-unequal-radii | diverged | 2 | 1 | 0.2264 / 0.1611 | 4.97 | 52.33 / 1.983 | 0 | 0 / 0 / 0 | — | — |
| measure-contact/client/sleep-writes | diverged | 2 (archive) | 1 | 0.2257 / 0.06999 | 0.02186 | 14.72 / 0.008467 | 0 | 1029 / 0 / 0 | — | — |
| friction/slide-basalt | diverged | 2 (archive) | 1 | 0.225 / 0.1046 | 0.02679 | 3.141 / 0.002512 | 0.3162 | 0 / 0 / 0 | — | — |
| friction/slide-asphalt | diverged | 2 (archive) | 1 | 0.2208 / 0.08856 | 0.02124 | 3.125 / 0.002523 | 0.4942 | 0 / 0 / 0 | — | — |
| drop/ball-flat-low | diverged | 2 | 1 | 0.218 / 0.02647 | 0 | 4.112 / 0 | 0.2044 | 0 / 0 / 0 | — | — |
| friction/spinning-top-slick | diverged | 2 | 1 | 0.2113 / 0.2113 | 39.91 | 2.319 / 2.779 | 0.0546 | 0 / 0 / 0 | — | — |
| drop/block-flat-low | diverged | 2 | 5 | 0.2087 / 0.008846 | 0.4114 | 22.58 / 0.09055 | 0.09197 | 0 / 0 / 0 | — | — |
| drop/cylinder-flat-low | diverged | 2 | 2 | 0.2044 / 0.06051 | 13.7 | 6.43 / 27.67 | 0.1239 | 0 / 0 / 0 | — | — |
| drop/truss-flat-low | diverged | 2 | 2 | 0.2044 / 0.006324 | 0.05263 | 7.273 / 0.01115 | 0.2589 | 0 / 0 / 0 | — | — |
| measure-constraints/rocket-steering | diverged | 2 (archive) | 7 | 0.2 / 0 | 0 | 0 / 0 | 1.6 | 83 / 6 / 0 | — | — |
| friction/side-push-ice | diverged | 2 | 1 | 0.1968 / 0.1623 | 0.007157 | 3.062 / 0.002442 | 0.2831 | 0 / 0 / 0 | — | — |
| drop/cylinder-edge-low | diverged | 2 | 1 | 0.1942 / 0.02899 | 3.677 | 10.7 / 6.286 | 0.2154 | 0 / 0 / 0 | — | — |
| stacking/tower-two | diverged | 2 (archive) | 1 | 0.194 / 0.07805 | 0.02813 | 8.172 / 0.01716 | 0.03406 | 0 / 0 / 0 | — | — |
| measure-contact/sleep-writes | diverged | 2 | 1 | 0.1914 / 0.06713 | 0.02271 | 6.259 / 0.007998 | 0.239 | 1029 / 0 / 0 | — | — |
| filters/sensor-no-listener | diverged | 2 | 1 | 0.1875 / 0.0625 | 0 | 0 / 0 | 0.375 | 0 / 0 / 0 | — | — |
| friction/slide-sand | diverged | 2 (archive) | 1 | 0.1735 / 0.06296 | 0.0149 | 1.306 / 0.001805 | 0.4384 | 0 / 0 / 0 | — | — |
| kinematic/conveyor-reverse | diverged | 2 | 1 | 0.1583 / 0.009559 | 0.03975 | 4.905 / 0.003015 | 0.25 | 0 / 0 / 0 | — | — |
| friction/diagonal-slide | diverged | 2 | 1 | 0.1511 / 0.07719 | 0.01679 | 3.316 / 0.001863 | 0.1542 | 0 / 0 / 0 | — | — |
| friction/weights-body-dominant | diverged | 2 | 1 | 0.1451 / 0.009871 | 0.03414 | 2.304 / 0.003338 | 0.1722 | 0 / 0 / 0 | — | — |
| gravity/quarter-gravity | diverged | 2 | 5 | 0.1326 / 0.1226 | 0 | 0.8175 / 0 | 0.2154 | 0 / 0 / 0 | — | — |
| vehicles/ice-raft | diverged | 2 | 85 | 0.1305 / 0.06363 | 0.01377 | 3.267 / 0.006072 | 0.2776 | 0 / 4 / 0 | 0.2771 | — |
| friction/slide-rock | diverged | 2 (archive) | 1 | 0.125 / 0.103 | 0.01985 | 3.289 / 0.002366 | 0.187 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-flat-low | diverged | 2 | 4 | 0.1168 / 0.02555 | 0.6641 | 21.76 / 0.1288 | 0 | 0 / 0 / 0 | — | — |
| measure-contact/client/sleep-gravity | diverged | 2 (archive) | 1 | 0.1133 / 0.1133 | 0.09532 | 0.2 / 0.001926 | 0 | 209 / 0 / 0 | — | — |
| limits/long-cylinder-containment | diverged | 2 | 1 | 0.1011 / 0.1011 | 173.2 | 0 / 0 | 0.0009461 | 0 / 2 / 0 | — | — |
| measure-contact/recovery-clock | diverged | 2 | 2 | 0.1 / 0.1 | 0 | 0 / 0 | 0.2 | 59 / 0 / 0 | — | — |
| events/explosion-assemblies | diverged | 2 | 3 | 0.09389 / 0.09389 | 3.714 | 0.5 / 0.6495 | 0 | 0 / 12 / 0 | — | — |
| friction/spin-footprints | diverged | 2 | 1 | 0.08618 / 0.06803 | 7.058 | 1.276 / 0.9603 | 0.002407 | 0 / 0 / 0 | — | — |
| measure-contact/client/slide-grid | diverged | 2 (archive) | 1 | 0.07816 / 0.07562 | 0.01709 | 4.638 / 0.001563 | 0 | 0 / 0 / 0 | — | — |
| friction/weights-floor-zero | diverged | 2 | 1 | 0.07531 / 0.02755 | 0.02118 | 1.157 / 0.001761 | 0.08233 | 0 / 0 / 0 | — | — |
| kinematic/conveyor-forward | diverged | 2 | 1 | 0.07328 / 0.009443 | 0.0351 | 0.00546 / 0.004023 | 0.2167 | 0 / 0 / 0 | — | — |
| filters/sensor-can-touch-off | diverged | 2 | 1 | 0.0625 / 0.0625 | 0 | 0 / 0 | 0.0625 | 0 / 0 / 0 | — | — |
| events/explosion-shapes | diverged | 2 | 3 | 0.05835 / 0.05835 | 9.178 | 0.875 / 2.406 | 0.01459 | 0 / 9 / 0 | — | — |
| bounce/one-stud-boundary | diverged | 2 | 1 | 0.0499 / 0.01663 | 0 | 0.000998 / 0 | 0.02495 | 0 / 0 / 0 | — | — |
| events/explosion-joints | diverged | 2 | 3 | 0.03815 / 0.03815 | 5.658 | 0.4812 / 1.249 | 0.006027 | 0 / 20 / 0 | — | — |
| measure-contact/client/overlap | diverged | 2 | 1 | 0.03308 / 0.0000025 | 0.01918 | 0 / 0 | 0.009904 | 0 / 0 / 0 | — | — |
| measure-contact/overlap | diverged | 2 | 1 | 0.03308 / 0.0000048 | 0.01918 | 0 / 0 | 0.001418 | 0 / 0 / 0 | — | — |
| friction/slide-rubber | diverged | 2 (archive) | 1 | 0.02685 / 0.02683 | 0.01372 | 1.477 / 0.001553 | 0.1173 | 0 / 0 / 0 | — | — |
| limits/containment-nearest-face | diverged | 2 | 1 | 0.02264 / 0.01628 | 0.01986 | 0 / 0 | 0.09839 | 0 / 0 / 0 | — | — |
| measure-contact/sleep-speeds | diverged | 2 (archive) | 1 | 0.01966 / 0.01966 | 16.37 | 0.32 / 0.4869 | 0.03333 | 239 / 0 / 0 | — | — |
| limits/overlap-coincident | diverged | 2 | 52 | 0.01636 / 0.0003976 | 0.01192 | 0 / 0 | 0.01973 | 0 / 0 / 0 | — | — |
| events/point-velocity | diverged | 2 | 0 | 0.01559 / 0.01559 | 0.2092 | 0 / 0.001125 | 0 | 0 / 0 / 0 | — | — |
| perf/pile-1000-resting | diverged | 2 | 1 | 0.01416 / 0.01405 | 0.1032 | 0.07508 / 0.0327 | 0.002158 | 0 / 0 / 0 | 0.0001651 | — |
| measure-contact/client/rebound-grid | diverged | 2 | 1 | 0.01387 / 0.01387 | 0 | 0.032 / 0 | 0.4 | 0 / 0 / 0 | — | — |
| measure-contact/awake-count | diverged | 2 | 3 | 0.0125 / 0.0125 | 0 | 0 / 0 | 0.05 | 89 / 0 / 0 | — | — |
| limits/overlap-tolerance | diverged | 2 | 1 | 0.01125 / 1.2e-7 | 0 | 0 / 0 | 0.0009197 | 0 / 0 / 0 | — | — |
| measure-contact/client/sleep-speeds | diverged | 2 (archive) | 1 | 0.01105 / 0.01105 | 16.49 | 0.32 / 0.4869 | 0 | 239 / 0 / 0 | — | — |
| kinematic/sidewall-push | diverged | 2 | 1 | 0.01083 / 0.003393 | 0.03501 | 0.002455 / 0.001845 | 0.1787 | 0 / 0 / 0 | — | — |
| limits/overlap-deep | diverged | 2 | 1 | 0.009603 / 0.0001816 | 0.00276 | 0 / 0 | 0.0226 | 0 / 0 / 0 | — | — |
| measure-contact/client/sleep-free | diverged | 2 (archive) | 3 | 0.008333 / 0.008333 | 0.6655 | 0 / 0.002222 | 0 | 209 / 0 / 0 | — | — |
| measure-contact/sleep-free | diverged | 2 (archive) | 2 | 0.008333 / 0.008333 | 0.6655 | 0 / 0.0029 | 0.025 | 209 / 0 / 0 | — | — |
| sleep/drift-threshold-pair | diverged | 2 | 1 | 0.008266 / 0.008266 | 0.007921 | 0.002423 / 0.0006449 | 0.001371 | 0 / 0 / 0 | — | — |
| kinematic/cframe-platform-horizontal | diverged | 2 | 1 | 0.006157 / 0.005803 | 0.01852 | 0.00328 / 0.001845 | 0.00011 | 0 / 0 / 0 | — | — |
| sleep/cosmetic-and-density-writes | diverged | 2 | 1 | 0.00598 / 0.005967 | 0.01439 | 0.003399 / 0.001345 | 0.0008219 | 0 / 0 / 0 | — | — |
| limits/spawn-inside-wall | diverged | 2 | 14 | 0.00441 / 0.0009325 | 0.005242 | 0 / 0 | 0.000007888 | 0 / 0 / 0 | — | — |
| kinematic/cframe-platform-vertical | diverged | 2 | 1 | 0.003877 / 0.0002985 | 0.01548 | 0.003274 / 0.001926 | 0.06 | 0 / 0 / 0 | — | — |
| measure-contact/client/recovery-clock | diverged | 2 | 15 | 0.00107 / 0.00003744 | 0 | 0 / 0 | 0.3 | 59 / 0 / 0 | — | — |
| events/touch-sleep | diverged | 2 (archive) | 1 | 0.0004578 / 0.0004578 | 0 | 0.0003996 / 0 | 0.2001 | 0 / 7 / 0 | — | — |
| limits/overlap-shallow | diverged | 2 | 1 | 0.00001705 / 6.107e-8 | 0.00003964 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| bounce/low-speed-cutoff | diverged | 2 | 1 | 0.00000418 / 0.00000418 | 0 | 4.7e-7 / 0 | 0.0499 | 0 / 0 / 0 | — | — |
| measure-contact/client/rebound-threshold | diverged | 2 (archive) | 1 | 0.00000417 / 0.00000417 | 0 | 0.0000076 / 0 | 0.7984 | 0 / 0 / 0 | — | — |
| events/touch-teleport | diverged | 2 (archive) | 2 | 0.0000019 / 0 | 0 | 0 / 0 | 0 | 0 / 5 / 0 | — | — |
| measure-contact/client/awake-count | diverged | 2 | 3 | 0.000001 / 9e-7 | 0 | 0 / 0 | 0 | 89 / 0 / 0 | — | — |
| events/explosion-bounds | diverged | 2 | 3 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 6 / 0 | — | — |
| events/explosion-contact-shapes | diverged | 2 | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 7 / 0 | — | — |
| events/explosion-crater | diverged | 2 (archive) | 4 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/explosion-entry | diverged | 2 | 3 | 0 / 0 | 0 | 0 / 0 | 0 | 9 / 8 / 0 | — | — |
| events/explosion-extent | diverged | 2 (archive) | 3 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 8 / 0 | — | — |
| events/explosion-range | diverged | 2 (archive) | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 19 / 0 | — | — |
| events/explosion-terrain | diverged | 2 | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/inertia | diverged | 2 (archive) | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/part-methods | diverged | 2 (archive) | 1 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/removal-phase | diverged | 2 (archive) | 6 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 6 / 0 | — | — |
| events/touch-interest | diverged | 2 (archive) | 1 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 2 / 0 | — | — |
| events/touch-lifecycle | diverged | 2 (archive) | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/touch-linked | diverged | 2 (archive) | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 3 / 0 | — | — |
| events/touch-mute | diverged | 2 (archive) | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 4 / 0 | — | — |
| events/touch-query | diverged | 2 (archive) | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/touch-solids | diverged | 2 (archive) | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| measure-humanoid/client/collision-mask-phases | diverged | 2 (archive) | 13 | — / — | — | — / — | — | 72 / 0 / 0 | — | — |
| measure-humanoid/client/hip-levels | diverged | 2 | 3 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/client/leg-correction | diverged | 2 (archive) | 3 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/client/step-dimensions | diverged | 2 | 48 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/client/yaw-switch | diverged | 2 (archive) | 1 | — / — | — | — / — | — | 47 / 0 / 0 | — | — |
| measure-humanoid/floor-pad-scan | diverged | 2 (archive) | 12 | — / — | — | — / — | — | 198 / 0 / 0 | — | — |
| measure-humanoid/ragdoll-threshold | diverged | 2 | 0 | — / — | — | — / — | — | 99 / 64 / 2 | — | — |
| measure-humanoid/reach-dimensions | diverged | 2 (archive) | 11 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/scaling-joint-owner | diverged | 2 | 2 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/scaling-metadata | diverged | 2 (archive) | 0 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/state-requests | diverged | 2 | 8 | — / — | — | — / — | — | 142 / 0 / 0 | — | — |
| measure-humanoid/step-dimensions | diverged | 2 (archive) | 48 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/support-limits | diverged | 2 | 1 | — / — | — | — / — | — | 74 / 0 / 0 | — | — |
| measure-humanoid/yaw-dwell | diverged | 2 (archive) | 1 | — / — | — | — / — | — | 37 / 0 / 0 | — | — |
| measure-humanoid/yaw-switch | diverged | 2 (archive) | 1 | — / — | — | — / — | — | 47 / 0 / 0 | — | — |
| seed/spinning-cube | diverged | 2 | 1 | 0 / 0 | 0.006666 | 0 / 0.001085 | 0 | 0 / 0 / 0 | — | — |
| perf-baseline/client/empty | exact | 3 | — | — / — | — | — / — | — | 0 / 0 / 0 | 0.0004625 | — |
| perf-baseline/empty | exact | 3 | — | — / — | — | — / — | — | 0 / 0 / 0 | 0.0004296 | — |
