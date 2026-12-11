# Whole-stack 2b physics comparison

572590e2 scored 894 cases against Studio 0.747.0.7471481. **42 exact, 4 within spread, 826 diverged, 0 missing, 22 incomplete, 0 other errors.** 28 matches were bit-exact. 12 cases entered tolerance and 0 left it compared with the V2 release on the same recordings.

The locked Rust 1.90.0 release has SHA-256 b3713ceb8f53de501c2ec7341bf9ba00c38ca26854dae177ea0ead71945d9b1b. The source and native fixture snapshot is 006b7df099c1e2ab462b670b2d04d209adc8b912. The earlier combined release 059c24c0 installed both mechanical constraint registries twice. This release installs them once. The server and client startup test checks each installed subsystem.

| Corpus | Cases | Exact | Within spread | Diverged | Missing | Incomplete | Other errors | Bit-exact |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| published | 655 | 19 | 4 | 610 | 0 | 22 | 0 | 13 |
| FUZZ originals | 200 | 19 | 0 | 181 | 0 | 0 | 0 | 11 |
| mounted mesh | 39 | 4 | 0 | 35 | 0 | 0 | 0 | 4 |

The comparison replays each measured creation residue and callback history on its own role. 196 cases supplied a confirmed DistributedGameTime residue, 52 supplied a birth count alone, and 646 used the default start. 617 reached the full comparison grid. A measured difference before an incomplete grid ends counts as a divergence. The machine-readable rows retain the phase, physical clock and last comparable PH for every role.

The exact tolerance uses eight binary32 ULPs at the larger magnitude, with absolute floors of 0.000001 stud, stud/s or rad/s and 0.00001° of rotation. The scorer compares final outcomes for chaotic scenes.

## Error distribution

Peak position counts are cumulative and use strict cutoffs in studs. The PH median and late share use cases with a measured first divergence. Partial traces contribute their observed peaks. Parentheses show changes against 921f74bd on identical sources, references and measured time grids. Package scopes can overlap.

| Corpus or package | Measured peaks | <0.001 | <0.01 | <0.1 | <1 | Median peak (studs) | First PH measured | Median first PH | First after PH60 | Paired cases |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| All scenarios | 829 (-1) | 112 (0) | 140 (-1) | 228 (-4) | 567 (+15) | 0.3932 (-0.01815) | 826 (-13) | 1 (0) | 8.354% (+0.01058 pp) | 892 |
| Corpus · FUZZ originals | 200 (0) | 48 (0) | 54 (0) | 93 (+1) | 165 (0) | 0.1304 (-0.006774) | 181 (-2) | 1 (0) | 0% (0 pp) | 199 |
| Corpus · mounted mesh | 18 (0) | 9 (+3) | 9 (0) | 9 (0) | 13 (+4) | 0.2934 (-1.546) | 35 (-4) | 2 (0) | 0% (0 pp) | 39 |
| Corpus · published | 611 (-1) | 55 (-3) | 77 (-1) | 126 (-5) | 389 (+11) | 0.4828 (-0.0471) | 610 (-7) | 2 (0) | 11.31% (-0.03359 pp) | 654 |
| COLLIDE | 278 (0) | 11 (0) | 21 (0) | 30 (-5) | 162 (+4) | 0.8148 (-0.1175) | 277 (0) | 1 (0) | 7.942% (-0.722 pp) | 278 |
| CONSTRAINTS-A | 127 (-1) | 11 (-2) | 11 (-2) | 24 (-2) | 86 (+1) | 0.4612 (-0.06644) | 127 (-1) | 3 (0) | 11.81% (-0.689 pp) | 130 |
| CONSTRAINTS-B | 96 (0) | 20 (0) | 20 (0) | 29 (0) | 71 (+1) | 0.3623 (-0.008608) | 85 (-2) | 1 (0) | 3.529% (+0.08114 pp) | 100 |
| CORE | 120 (0) | 12 (0) | 20 (-1) | 32 (-2) | 69 (-1) | 0.6292 (-0.05718) | 116 (0) | 1 (0) | 8.621% (0 pp) | 120 |
| EVENTS | 179 (-1) | 33 (-1) | 43 (-2) | 62 (-2) | 119 (+1) | 0.3427 (-0.01979) | 163 (-5) | 6 (+1) | 10.43% (-0.2848 pp) | 191 |
| FUZZ | 4 (0) | 1 (-1) | 3 (0) | 3 (0) | 4 (0) | 0.004982 (+0.001863) | 4 (0) | 1 (0) | 0% (0 pp) | 4 |
| HARNESS | 1 (0) | 0 (0) | 0 (0) | 0 (0) | 1 (0) | 0.3092 (+0.000002559) | 1 (0) | 2 (0) | 0% (0 pp) | 1 |
| HUMANOID | 84 (0) | 2 (0) | 2 (0) | 30 (+2) | 55 (+7) | 0.377 (-0.09494) | 102 (-1) | 3 (0) | 5.882% (+0.05824 pp) | 110 |
| MESH-COLLISION | 18 (0) | 9 (+3) | 9 (0) | 9 (0) | 13 (+4) | 0.2934 (-1.546) | 35 (-4) | 2 (0) | 0% (0 pp) | 39 |
| MOVERS | 126 (-1) | 35 (-1) | 40 (+1) | 61 (+2) | 108 (0) | 0.1001 (-0.002398) | 119 (-2) | 1 (0) | 2.521% (+0.04237 pp) | 131 |
| PERF-BASELINE | 33 (0) | 2 (0) | 3 (0) | 3 (0) | 22 (0) | 0.4726 (0) | 33 (0) | 120 (0) | 60.61% (0 pp) | 35 |

**Largest observed position errors**  `mesh-measured/landing-scale` (MESH-COLLISION, 747.5 studs) · `stacking/heavy-on-light` (COLLIDE, 593.7 studs) · `chaos/brick-panel` (EVENTS, 528.9 studs) · `measure-humanoid/state-transitions` (HUMANOID, 509.1 studs) · `drop/small-cylinder-settling` (COLLIDE, 497.7 studs) · `drop/cornerwedge-scale-edge` (COLLIDE / EVENTS, 496.8 studs) · `drop/cylinder-scale-corner` (COLLIDE / EVENTS, 496.7 studs) · `drop/cylinder-scale-edge` (COLLIDE / EVENTS, 496 studs) · `drop/wedge-scale-corner` (COLLIDE / EVENTS, 494.8 studs) · `drop/wedge-scale-edge` (COLLIDE / EVENTS, 494.8 studs).

## Changes against V2

Entered tolerance (12) — `events/explosion-contact-shapes`, `events/explosion-filters`, `events/explosion-lifetime`, `events/invalid-writes`, `fuzz-work/case-60`, `fuzz-work/case-61`, `measure-humanoid/client/hip-levels`, `mesh-measured/center-threshold`, `mesh-measured/partial-immediate`, `mesh-measured/server-apply`, `mesh-measured/volume-center`, `movers/rocket-signal-phase`.

Left tolerance (0) — none.

## Package comparisons

Each isolated executable and the combined release saw the same source and native takes. Package scopes overlap. The EVENTS reference is its last independently compiled package release. Its subsequent integrated changes also contribute to the combined result.

| Package | Isolated source | Cases | Exact | Within spread | Diverged | Incomplete | Entered vs V2 | Left vs V2 | Entered vs isolated | Left vs isolated |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| CORE | 298113d8 | 120 | 4 | 0 | 116 | 0 | 0 | 0 | 0 | 0 |
| COLLIDE | eae7d60c | 278 | 1 | 0 | 277 | 0 | 0 | 0 | 0 | 0 |
| CONSTRAINTS-A | 9cde8761 | 130 | 0 | 0 | 127 | 3 | 0 | 0 | 0 | 0 |
| CONSTRAINTS-B | 90211704 | 100 | 11 | 1 | 85 | 3 | 2 | 0 | 3 | 0 |
| MOVERS | e7fffbc5 | 132 | 10 | 0 | 119 | 3 | 1 | 0 | 0 | 0 |
| EVENTS | 4a829fa1 | 191 | 12 | 4 | 163 | 12 | 4 | 0 | 3 | 0 |
| HUMANOID | 42608d58 | 111 | 1 | 0 | 102 | 8 | 1 | 0 | 0 | 0 |
| MESH-COLLISION | e7c76186 | 39 | 4 | 0 | 35 | 0 | 4 | 0 | 0 | 0 |

| Package | Cases that lost a match against the isolated release | Largest increase in peak position error on the same grid | Largest reduction |
| --- | --- | --- | --- |
| CORE | none | fuzz-work/case-166 (6.2136 → 7.4929 studs) | measure-contact/client/sleep-joints (301.94 → 0.00002956 studs) |
| COLLIDE | none | drop/truss-corner-high (110.54 → 199.07 studs) | measure-contact/client/sleep-joints (303.27 → 0.00002956 studs) |
| CONSTRAINTS-A | none | machines/two-stage-chute (6.9813 → 13.711 studs) | measure-contact/client/sleep-joints (301.94 → 0.00002956 studs) |
| CONSTRAINTS-B | none | perf-baseline/vehicle-suspension (2.9478 → 15.101 studs) | measure-contact/client/sleep-joints (248.5 → 0.00002956 studs) |
| MOVERS | none | machines/part-fit-preview (0.22385 → 0.30797 studs) | characters/cape-gust (983.82 → 0.61482 studs) |
| EVENTS | none | chaos/brick-panel (333.88 → 528.89 studs) | machines/two-stage-chute (499.54 → 13.711 studs) |
| HUMANOID | none | characters/crowd-crossing (1.086 → 19.441 studs) | machines/passenger-elevator (1275.4 → 0.16032 studs) |
| MESH-COLLISION | none | — | mesh-measured/landing-bounds (0.5869 → 0.58677 studs) |

## Native controls

At measured residue 3 the PH1 damped spring velocity was -0.328760147 studs/s and the engaged stop velocity was -0.166666687 studs/s on both Studio takes and the combined executable. All 195 PostSimulation events matched per take. All ten arm summaries matched the isolated B release through PH100.

| Historical collision control | Isolated peak (studs) | Combined peak (studs) | Native spread (studs) |
| --- | ---: | ---: | ---: |
| shapes/cylinder-cap-plate | 12.953 | 12.785 | 0.041814 |
| games/domino-spiral | 1.0884 | 1.2324 | 1.1051 |
| perf/pile-100 | 0.78421 | 0.73262 | 0.9098 |
| seed/stack | 0.64004 | 0.67119 | 0 |
| measure-contact/overlap | 0.033079 | 0.00067317 | 0.0014181 |
| machines/surface-motion-sorter | 5.6455 | 7.3068 | 0 |
| stacking/tower-twelve | 1.269 | 1.2344 | 0 |

The original pile control checked 100 boxes through PH300. At PH300, box 78 had dropped below its original tier. The historical domino row uses its original 420-callback recordings. The per-scenario table uses its replacement recordings with independent physical clocks.

### First package with a different trajectory

Adding CORE to the collision-only release reproduced all three trajectory changes. Across every sampled body field, that prefix and the complete combined release agreed through the final callback. The other packages changed some reported touch signals on the domino and sorter. The JSON records those separately.

| Historical source | Bodies | Through PH | First changed field after adding CORE | First position or velocity past tolerance |
| --- | ---: | ---: | --- | --- |
| domino | 43 | 420 | PH1 last.px (5.52919197 → 5.52890682) | PH1 last.px (5.52919197 → 5.52890682) |
| pile | 100 | 300 | PH16 Box1.px (-4.4099946 → -4.40999985) | PH16 Box1.px (-4.4099946 → -4.40999985) |
| sorter | 6 | 180 | PH1 belt-crate.qx (6.6204926e-8 → 0) | PH1 belt-crate.vx (0.0000253104099 → 0) |

Box 78 first changed at PH18, crossed below 5.5 studs at PH32, and finished at Y 0.992391884. The collision-only release retained its tier and finished at Y 6.81184053. The collision module had the same source tree in both builds.

The three mounted mesh groups supplied 570 authored checkpoints. 73 r-engine readbacks differed from the isolated mesh release. The JSON includes both readings and the native values for each changed checkpoint.

## Physics timing

0 of 70 one-worker timings qualified for a ratio. The table retains raw rates for every scene. A quiet reserved lane qualifies at any global CPU load. On the shared pool a sample at or above 75% host CPU withholds the ratio. Roblox timings come from retained normal-clock sessions taken below normal priority on the shared pool. Those sessions did not record a core clock.

| Scenario | r-engine ms / simulated s | Roblox ms / simulated s | r-engine / Roblox | Host CPU range | Scheduling mode |
| --- | ---: | ---: | ---: | ---: | --- |
| chaos/brick-panel | 368.44 | 1088.8 | withheld (heavy-load) | 100–100% | away |
| chaos/funnel-pour | 55.12 | 233.25 | withheld (heavy-load) | 100–100% | away |
| chaos/hundred-link-chain | 71.556 | 209.5 | withheld (heavy-load) | 100–100% | away |
| chaos/mixed-stack | 32.918 | 78.599 | withheld (heavy-load) | 100–100% | away |
| chaos/settling-shelves | 39.581 | 89.024 | withheld (heavy-load) | 100–100% | away |
| chaos/welded-clusters | 47.791 | 64.777 | withheld (heavy-load) | 99.913–100% | away |
| characters/crowd-crossing | 100.48 | 117.62 | withheld (heavy-load) | 100–100% | away |
| measure-humanoid/walking-cost | 24.68 | 26.941 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/blast-500 | 312.67 | 692.41 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/bowl-100 | 17.758 | 121.55 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/bowl-1000 | 857.8 | 2621.4 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/chain-100 | 20.091 | 55.611 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/client/blast-500 | 325.69 | 546.37 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/client/bowl-100 | 20.476 | 76.71 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/client/bowl-1000 | 905.09 | 1405.2 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/client/chain-100 | 19.026 | 84.63 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/client/empty | 0.00325 | 3.7841 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/client/movers-grouped | 10.401 | 115.43 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/client/pile-0001-asleep | 0.0031 | 4.7194 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/client/pile-0001-fall | 0.13075 | 5.5956 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/client/pile-0010-asleep | 0.00365 | 4.8471 | withheld (heavy-load) | 99.801–100% | away |
| perf-baseline/client/pile-0010-fall | 1.184 | 8.1662 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/client/pile-0100-asleep | 0.00345 | 7.0683 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/client/pile-0100-fall | 6.9176 | 38.709 | withheld (heavy-load) | 99.867–100% | away |
| perf-baseline/client/pile-1000-asleep | 0.00305 | 23.737 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/client/pile-1000-fall | 109.93 | 292.64 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/client/pile-3000-asleep | 0.0034 | 45.125 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/client/pile-3000-fall | 275.69 | 802.09 | withheld (heavy-load) | 99.95–100% | away |
| perf-baseline/client/tower-ten-high | 0.23829 | 16.166 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/client/vehicle-suspension | 9.5363 | 30.716 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/client/walk-010 | 5.2592 | 15.836 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/client/walk-050 | 25.192 | 46.556 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/client/walk-200 | 153.76 | 109.71 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/empty | 0.00345 | 4.1899 | withheld (heavy-load) | 99.709–100% | away |
| perf-baseline/movers-grouped | 10.792 | 124.49 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/pile-0001-asleep | 0.0035 | 4.2689 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/pile-0001-fall | 0.13145 | 6.2518 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/pile-0010-asleep | 0.003 | 6.0068 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/pile-0010-fall | 1.0981 | 11.058 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/pile-0100-asleep | 0.0028 | 8.746 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/pile-0100-fall | 7.6903 | 34.263 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/pile-1000-asleep | 0.00335 | 20.745 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/pile-1000-fall | 114.54 | 346.6 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/pile-3000-asleep | 0.0032 | 58.651 | withheld (heavy-load) | 99.432–100% | away |
| perf-baseline/pile-3000-fall | 390.91 | 2705.6 | withheld (heavy-load) | 99.952–100% | away |
| perf-baseline/tower-ten-high | 0.29246 | 20.38 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/vehicle-suspension | 10.2 | 18.895 | withheld (heavy-load) | 91.128–100% | away |
| perf-baseline/walk-010 | 4.6693 | 20.573 | withheld (heavy-load) | 100–100% | away |
| perf-baseline/walk-050 | 29.376 | 45.862 | withheld (heavy-load) | 99.634–100% | away |
| perf-baseline/walk-200 | 179.88 | 140.72 | withheld (heavy-load) | 100–100% | away |
| perf/bowl-200 | 123.35 | 108.93 | withheld (heavy-load) | 100–100% | away |
| perf/dominoes-500 | 355.05 | 97.118 | withheld (heavy-load) | 99.956–100% | away |
| perf/pile-10 | 0.51012 | 8.6773 | withheld (heavy-load) | 100–100% | away |
| perf/pile-100 | 133.01 | 31.409 | withheld (heavy-load) | 100–100% | away |
| perf/pile-1000 | 3963.4 | 734.04 | withheld (heavy-load) | 99.993–100% | away |
| perf/pile-1000-resting | 0.00321 | 15.085 | withheld (heavy-load) | 100–100% | away |
| perf/pile-3000 | 19504 | 2128.9 | withheld (heavy-load) | 99.996–99.999% | away |
| seed/ball-drop | 0.16185 | 7.5349 | withheld (heavy-load) | 100–100% | away |
| stacking/ten-cube-drift | 0.25059 | 9.2392 | withheld (heavy-load) | 100–100% | away |
| vehicles/banked-sled | 0.4806 | 11.603 | withheld (heavy-load) | 100–100% | away |
| vehicles/four-wheel-jump | 7.5492 | 20.357 | withheld (heavy-load) | 100–100% | away |
| vehicles/garage-rollers | 33.443 | 31.863 | withheld (heavy-load) | 100–100% | away |
| vehicles/glider-approach | 0.23333 | 10.324 | withheld (heavy-load) | 100–100% | away |
| vehicles/guideway-shuttle | 0.90447 | 10.828 | withheld (heavy-load) | 100–100% | away |
| vehicles/ice-raft | 0.99607 | 10.896 | withheld (heavy-load) | 100–100% | away |
| vehicles/linked-carts | 9.2068 | 17.588 | withheld (heavy-load) | 100–100% | away |
| vehicles/rolling-drum-cart | 7.2846 | 11.481 | withheld (heavy-load) | 100–100% | away |
| vehicles/sail-cart | 6.6288 | 23.613 | withheld (heavy-load) | 100–100% | away |
| vehicles/sprung-buggy | 13.164 | 33.144 | withheld (heavy-load) | 100–100% | away |
| vehicles/towed-trailer | 13.483 | 25.113 | withheld (heavy-load) | 100–100% | away |

## Scenario results

Each row reports the first divergent PH and the maximum position error on the measured grid. A dash indicates a quantity with no measured value. The JSON supplies final error, rotation and velocity, raw ULP distance, event counts and isolated comparisons.

| Scenario | Status | Clock evidence | First PH | First item and quantity | Max position (studs) | Roblox spread (studs) | Events matched / missing / extra |
| --- | --- | --- | ---: | --- | ---: | ---: | --- |
| mesh-measured/landing-scale | diverged | default | 0 | Hull/0.001/3 py | 747.51 | 0 | 54 / 8 / 2 |
| stacking/heavy-on-light | diverged | birth count | 80 | base-below-floor note | 593.72 | 0 | 0 / 0 / 0 |
| chaos/brick-panel | diverged (partial grid) | default | 39 | ball-touch event count | 528.89 | 16.057 | 35 / 138 / 34 |
| measure-humanoid/state-transitions | diverged (partial grid) | default | 17 | dt event payload | 509.07 | 0.45154 | 394 / 10 / 1 |
| drop/small-cylinder-settling | diverged (partial grid) | default | 280 | Cylinder1 final X observed outcome | 497.73 | 78.472 | 0 / 0 / 0 |
| drop/cornerwedge-scale-edge | diverged (partial grid) | default | 56 | contact-LargeLow event count | 496.78 | 60.593 | 5 / 3 / 4 |
| drop/cylinder-scale-corner | diverged (partial grid) | default | 8 | contact-SmallLow event count | 496.68 | 3.41 | 25 / 0 / 20 |
| drop/cylinder-scale-edge | diverged (partial grid) | default | 8 | contact-SmallLow event count | 495.96 | 1.8438 | 7 / 21 / 4 |
| drop/wedge-scale-corner | diverged | birth count | 8 | contact-SmallLow event count | 494.79 | 0 | 14 / 0 / 16 |
| drop/wedge-scale-edge | diverged | birth count | 8 | contact-SmallLow event count | 494.79 | 0 | 15 / 2 / 6 |
| drop/block-scale-corner | diverged (partial grid) | default | 9 | contact-SmallLow event count | 494.77 | 494.79 | 22 / 0 / 21 |
| drop/block-scale-edge | diverged (partial grid) | default | 54 | contact-LargeLow event count | 494.76 | 494.78 | 9 / 5 / 22 |
| drop/ball-scale-corner | diverged (partial grid) | default | 5 | SmallLow vy | 493.23 | 3.7131 | 19 / 2 / 14 |
| drop/ball-scale-edge | diverged | default | 5 | SmallLow vy | 493.22 | 8.0352 | 20 / 2 / 19 |
| drop/cornerwedge-scale-corner | diverged (partial grid) | default | 39 | contact-LargeLow event count | 485.51 | 68.76 | 15 / 0 / 12 |
| measure-humanoid/freefall-contact | diverged | default | 0 | r15-zero-passive py, vy | 345.55 | 0.7461 | 222 / 0 / 0 |
| fuzz-work/case-155 | diverged | measured DGT | 1 | body vx | 288.8 | — | 0 / 0 / 0 |
| measure-humanoid/freefall-contact-scale | diverged | default | 1 | g1-standard py, vy | 282.76 | 0 | 341 / 0 / 0 |
| chaos/tilting-tray | diverged | birth count | 37 | arrival event count | 255.68 | 0 | 247 / 238 / 18 |
| drop/truss-corner-high | diverged | default | 130 | Body x | 199.07 | 12.965 | 0 / 0 / 0 |
| drop/tiny-ball-edge-clearance | diverged | default | 1 | Ball1 py, vy | 167.71 | 0.19279 | 4 / 0 / 1 |
| drop/truss-scale-corner | diverged (partial grid) | default | 12 | contact-SmallLow event count | 80.48 | 1.3387 | 12 / 6 / 0 |
| measure-humanoid/body-height-scale | diverged | default | 28 | dt event payload | 69.856 | 107.43 | 178 / 0 / 0 |
| measure-humanoid/standing-height | diverged (partial grid) | default | 6 | r15-fixed-0-state event interval (seconds) | 69.087 | 1.4182 | 41 / 0 / 0 |
| measure-humanoid/climbing-independent-edges | diverged | default | 14 | narrow-4 note | 66.294 | 0 | 294 / 28 / 0 |
| drop/truss-edge-high | diverged | default | 130 | Body x | 51 | 49.906 | 0 / 0 / 0 |
| fuzz-work/case-173 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 50.437 | 0 | 0 / 0 / 0 |
| stacking/tower-thirty | diverged | birth count | 173 | fallen note | 47.48 | 0 | 0 / 0 / 0 |
| measure-contact/thin-wall | diverged | default | 24 | t2_3_1_1 final X observed outcome | 46.09 | 46.482 | 0 / 0 / 0 |
| measure-humanoid/climbing | diverged | default | 42 | truss-24-speed event count | 35.162 | 5.9727 | 353 / 23 / 4 |
| measure-contact/tower-mass | diverged (partial grid) | default | 32 | awake event payload | 33.054 | 24.079 | 297 / 0 / 2 |
| measure-contact/client/tower-mass | diverged | default | 32 | awake event payload | 32.743 | 32.92 | 299 / 0 / 0 |
| perf/pile-3000 | diverged (partial grid) | default | 300 | Box1 x | 28.38 | 0.77521 | 0 / 0 / 0 |
| measure-humanoid/standing-dimensions | diverged (partial grid) | default | 1 | legs-3-4 py | 27.405 | 0.26042 | 164 / 0 / 0 |
| perf-baseline/tower-ten-high | diverged (partial grid) | default | 320 | base x | 27.154 | 53.534 | 0 / 0 / 0 |
| measure-humanoid/ragdoll-recovery | diverged (partial grid) | default | 1 | dt event count | 26.55 | 26.665 | 270 / 0 / 1 |
| machines/spring-marble-hop | diverged (partial grid) | default | 15 | left-support event count | 26.221 | 25.95 | 6 / 2 / 0 |
| drop/cylinder-scale-face | diverged (partial grid) | default | 8 | contact-LargeLow event count | 25.607 | 37.803 | 10 / 34 / 1 |
| stacking/ten-cube-drift | diverged (partial grid) | default | 320 | Cube1 x | 25.169 | 25.216 | 0 / 0 / 0 |
| assemblies/pivot-falling-model | diverged | default | 87 | Root y | 23.705 | 23.705 | 0 / 0 / 0 |
| perf-baseline/client/vehicle-suspension | diverged | default | 180 | chassis x | 23.025 | 41.313 | 0 / 0 / 0 |
| measure-humanoid/traction-inertia | diverged (partial grid) | default | 22 | dt event payload | 20.156 | 20.503 | 158 / 0 / 0 |
| characters/crowd-crossing | diverged (partial grid) | default | 69 | state-26 event count | 19.441 | 4.1412 | 2 / 4 / 0 |
| shapes/cylinder-on-truss | diverged | default | 1 | Rest py, pz, vy, vz, wx, rotation | 18.673 | 0.18896 | 0 / 0 / 0 |
| perf-baseline/chain-100 | diverged | measured DGT | 180 | tip x | 16.631 | 0 | 0 / 0 / 0 |
| measure-humanoid/vertical-reach | diverged (partial grid) | default | 11 | r6-outward-3-bracket note | 15.984 | 15.172 | 183 / 8 / 61 |
| measure-humanoid/truss-release | diverged (partial grid) | default | 1 | dt event payload | 15.186 | 15.194 | 374 / 16 / 9 |
| perf-baseline/vehicle-suspension | diverged (partial grid) | default | 156 | chassis x | 15.101 | 8.8664 | 0 / 0 / 0 |
| vehicles/sprung-buggy | diverged (partial grid) | measured DGT | 11 | body x | 14.566 | — | 0 / 0 / 0 |
| machines/parcel-dispatch | diverged | default | 3 | parcel px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 13.835 | 0 | 16 / 9 / 0 |
| machines/two-stage-chute | diverged | birth count | 171 | arrival event count | 13.711 | 0 | 17 / 28 / 0 |
| shapes/cylinder-cap-plate | diverged (partial grid) | default | 20 | Roller py, pz, vx, vy, vz, wx, rotation | 12.785 | 0.2071 | 0 / 0 / 0 |
| shapes/cornerwedge-on-cylinder | diverged (partial grid) | default | 65 | Rest x | 12.128 | 12.22 | 0 / 0 / 0 |
| measure-constraints/body-position-startup | diverged | measured DGT | 1 | original py, vy | 11.545 | 0 | 0 / 0 / 0 |
| perf-baseline/blast-500 | diverged | default | 150 | brick final Z observed outcome | 11.389 | 10.789 | 0 / 0 / 0 |
| chaos/funnel-pour | diverged (partial grid) | default | 24 | arrival event count | 10.827 | 5.7093 | 508 / 328 / 40 |
| measure-humanoid/floor-footprint | diverged (partial grid) | default | 2 | dt event payload | 10.52 | 5.353 | 122 / 0 / 0 |
| shapes/cylinder-on-ball | diverged | default | 1 | Rest py | 9.9465 | 2.2716 | 0 / 0 / 0 |
| shapes/wedge-on-cylinder | diverged | default | 66 | Rest x | 9.9175 | 39.866 | 0 / 0 / 0 |
| measure-contact/drop-shapes | diverged (partial grid) | default | 239 | Cylinder1 final X observed outcome | 9.743 | 13.773 | 0 / 0 / 0 |
| measure-contact/client/drop-shapes | diverged | default | 8 | Block1 py, vy | 9.1066 | 0 | 0 / 0 / 0 |
| assemblies/teleport-tip | diverged | default | 5 | Root py, vy | 8.9745 | 8.9745 | 0 / 0 / 0 |
| drop/block-edge-high | diverged | birth count | 46 | Body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 8.947 | 0 | 0 / 0 / 0 |
| fuzz-work/case-14 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 8.8969 | 0 | 0 / 0 / 0 |
| games/peg-board | diverged | birth count | 29 | first-touch event count | 8.7414 | 0 | 23 / 23 / 13 |
| shapes/wedge-on-ball | diverged | default | 66 | Rest y | 8.7206 | 7.9336 | 0 / 0 / 0 |
| fuzz-work/case-81 | diverged | measured DGT | 54 | body x | 8.3076 | 0 | 0 / 0 / 0 |
| chaos/settling-shelves | diverged (partial grid) | default | 111 | top-contact event count | 8.2684 | 6.8185 | 12 / 29 / 1 |
| fuzz-work/case-199 | diverged | default | 54 | p13 final Z observed outcome | 8.2088 | 15.431 | 0 / 0 / 0 |
| fuzz-work/case-43 | diverged | default | 54 | body x | 8.1947 | 3.1908 | 0 / 0 / 0 |
| drop/cornerwedge-corner-high | diverged | default | 1 | Body py, vy | 8.0595 | 6.5054 | 0 / 0 / 0 |
| measure-humanoid/speed-boundaries | diverged | default | 3 | jump-belt-running event count | 8.0001 | 8.0011 | 117 / 3 / 2 |
| stacking/settled-tower-side-impulse | diverged | default | 156 | Layer1 x | 7.6463 | 7.2346 | 0 / 0 / 0 |
| perf-baseline/movers-grouped | diverged | default | 120 | LinearVelocity x | 7.4945 | 7.876 | 0 / 0 / 0 |
| fuzz-work/case-166 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 7.4929 | — | 0 / 0 / 0 |
| games/cargo-separation | diverged (partial grid) | default | 53 | tray event count | 7.4913 | 4.93 | 6 / 6 / 0 |
| shapes/cornerwedge-on-ball | diverged | default | 1 | Rest pz, vx, vy, vz, wx, wz, rotation | 7.3904 | 0.11633 | 0 / 0 / 0 |
| measure-humanoid/client/upright-diagonal | diverged | default | 0 | r6-truss py, vy | 7.2588 | 0 | 172 / 5 / 15 |
| measure-humanoid/death-collision | diverged (partial grid) | default | 4 | dt event payload | 7.0146 | 8.7466 | 401 / 0 / 0 |
| drop/cornerwedge-edge-high | diverged | default | 1 | Body py, vy | 6.9752 | 4.9689 | 0 / 0 / 0 |
| drop/wedge-edge-high | diverged | default | 1 | Body py, vy | 6.6726 | 2.8987 | 0 / 0 / 0 |
| vehicles/rolling-drum-cart | diverged (partial grid) | measured DGT | 11 | bed x | 6.6566 | — | 0 / 0 / 0 |
| assemblies/compound-weldconstraint | diverged | birth count | 1 | Root px, py, vx, vy, wz, rotation | 6.6463 | 0 | 0 / 0 / 0 |
| fuzz-work/case-4 | diverged | default | 54 | body x | 6.6096 | 3.6597 | 0 / 0 / 0 |
| fuzz-work/case-42 | diverged | measured DGT | 42 | body x | 6.5378 | 0 | 0 / 0 / 0 |
| measure-constraints/animation-joint | diverged (partial grid) | default | 8 | dt event payload | 6.521 | 2.4459 | 154 / 0 / 1 |
| shapes/block-on-cylinder | diverged | default | 1 | Rest py, pz, vy, vz, wx, rotation | 6.34 | 0.0068126 | 0 / 0 / 0 |
| shapes/truss-on-cylinder | diverged | default | 1 | Rest py, pz, vy, vz, wx, rotation | 6.34 | 0.71037 | 0 / 0 / 0 |
| machines/surface-motion-sorter | diverged | birth count | 59 | lower-bin event count | 6.2596 | 0 | 9 / 6 / 0 |
| chaos/welded-clusters | diverged (partial grid) | default | 31 | upper-contact event count | 6.1251 | 3.1728 | 8 / 11 / 2 |
| movers/rocket-contact-start | diverged | measured DGT | 1 | touch.body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 5.9744 | 0 | 0 / 0 / 0 |
| assemblies/compound-weld | diverged (partial grid) | default | 125 | Root x | 5.901 | 4.1171 | 0 / 0 / 0 |
| drop/truss-scale-edge | diverged (partial grid) | default | 95 | contact-LargeHigh event count | 5.8414 | 1.3222 | 12 / 4 / 0 |
| shapes/cylinder-on-cylinder | diverged | default | 1 | Rest px, py, vx, wz, rotation | 5.486 | 0.60505 | 0 / 0 / 0 |
| mesh-measured/drop-other | diverged | default | 1 | applied/file-tetra/1/1 py, vy | 5.2198 | 0 | 32 / 2 / 0 |
| mesh-measured/drop-saved | diverged | default | 1 | file/cubes-two-Default/1/1 py, vy | 5.2196 | 0 | 41 / 2 / 0 |
| chaos/crossing-streams | diverged | birth count | 51 | arrival event count | 5.175 | 0 | 176 / 350 / 17 |
| drop/ball-edge-low | diverged | default | 2 | Body py, vy | 4.9824 | 2.4601 | 0 / 0 / 0 |
| gravity/weld-massless | diverged | default | 7 | Body wz | 4.8407 | 3.9889 | 0 / 0 / 0 |
| drop/cylinder-corner-high | diverged | default | 1 | Body py | 4.8308 | 3.0304 | 0 / 0 / 0 |
| measure-contact/rebound-height | diverged | default | 1 | height1 py | 4.7955 | 1.5272 | 0 / 0 / 0 |
| filters/no-collision-insert-after-rest | diverged | default | 1 | Body py, vy | 4.7782 | 2.8092 | 0 / 0 / 0 |
| drop/truss-scale-face | diverged | birth count | 6 | SmallLow px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 4.7179 | 0 | 12 / 1 / 0 |
| games/swing-gate-relay | diverged | birth count | 1 | gate event count | 4.7102 | 0 | 2 / 0 / 1 |
| chaos/mixed-stack | diverged (partial grid) | default | 35 | crown-touch event count | 4.6205 | 22.819 | 14 / 15 / 2 |
| measure-constraints/joint-welded-contact | diverged | measured DGT | 1 | HingeConstraint-direct px, py, rotation | 4.5808 | 0 | 17 / 35 / 2 |
| measure-humanoid/seats | diverged (partial grid) | default | 2 | dt event payload | 4.5621 | 4.5621 | 274 / 2 / 12 |
| fuzz-work/case-80 | diverged | default | 1 | body.motion note | 4.5597 | 6.1727 | 0 / 0 / 0 |
| fuzz-work/case-181 | diverged | default | 1 | body px, py, pz, vx, vy, vz | 4.4071 | 0 | 0 / 0 / 0 |
| vehicles/sail-cart | diverged (partial grid) | default | 220 | cart x | 4.3098 | 1.3053 | 6 / 0 / 0 |
| sleep/remove-support | diverged (partial grid) | default | 1 | Body py, vy | 4.2031 | 1.7318 | 0 / 0 / 0 |
| fuzz-work/case-84 | diverged | measured DGT | 1 | body px, py, pz, wx, wy, wz, rotation | 4.1375 | 0 | 1 / 0 / 0 |
| drop/block-corner-high | diverged | default | 2 | Body py, vy | 4.0517 | 6.2823 | 0 / 0 / 0 |
| drop/truss-flat-high | diverged | default | 1 | Body py, vy | 4.0404 | 1.5798 | 0 / 0 / 0 |
| fuzz-work/case-191 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 3.985 | 0 | 0 / 0 / 0 |
| measure-humanoid/death-ragdoll | diverged | default | 30 | dt event payload | 3.9801 | 4.4363 | 161 / 0 / 0 |
| measure-constraints/springs-and-lengths | diverged (partial grid) | default | 1 | timebase px | 3.7371 | 0.58318 | 195 / 0 / 0 |
| assemblies/reroot-priority | diverged (partial grid) | default | 1 | Root pz, vz, rotation | 3.7276 | 1.9355 | 0 / 0 / 0 |
| games/tilt-switchback | diverged | default | 1 | deck vy | 3.6929 | 0 | 2 / 1 / 0 |
| fuzz-work/case-178 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 3.6897 | 0 | 0 / 0 / 0 |
| mesh-measured/drop-sheet | diverged | default | 1 | flat/Hull/1/1 py, vy | 3.6772 | 0 | 27 / 18 / 0 |
| mesh-measured/drop-stored-sheets | diverged | default | 1 | file/saved-sheet-Box/1/1 py, vy | 3.6772 | 0 | 36 / 27 / 0 |
| filters/disable-floor | diverged | default | 1 | Body py, vy | 3.6245 | 2.971 | 8 / 2 / 0 |
| measure-humanoid/walking | diverged (partial grid) | default | 0 | box-0.2 px, py, vx, vy, vz, wx, wy, wz, rotation | 3.6125 | 3.1044 | 186 / 2 / 2 |
| measure-constraints/hidden-attachment-ends | diverged (partial grid) | measured DGT | 1 | queryable-root vy | 3.597 | 0 | 0 / 0 / 0 |
| fuzz-work/case-169 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 3.2887 | — | 0 / 0 / 0 |
| measure-contact/client/rebound-height | diverged | default | 145 | height1 settled | 3.2868 | 3.27 | 0 / 0 / 0 |
| measure-humanoid/r15-scaling-layout | diverged (partial grid) | default | 1 | dt event payload | 3.2558 | 3.4884 | 36 / 0 / 1 |
| measure-contact/step-reversal | diverged | default | 1 | up1 py | 3.2149 | 2.9 | 0 / 0 / 0 |
| bounce/weights-body-dominant | diverged (partial grid) | default | 94 | Body y | 3.1514 | 2.7316 | 0 / 0 / 0 |
| vehicles/crawler-steps | diverged | birth count | 86 | platform event count | 3.1438 | 0 | 31 / 0 / 1 |
| drop/ball-edge-high | diverged | default | 7 | Body py, vy | 3.0779 | 2.771 | 0 / 0 / 0 |
| fuzz-work/case-137 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 3.0629 | 0 | 0 / 0 / 0 |
| perf-baseline/bowl-100 | diverged | default | 180 | ball x | 3.0441 | 4.4215 | 0 / 0 / 0 |
| gravity/spin-principal | diverged (partial grid) | default | 1 | Body rotation | 3.0281 | 1.9075 | 0 / 0 / 0 |
| drop/ball-corner-high | diverged | default | 1 | Body py, vy | 3.0212 | 14.488 | 0 / 0 / 0 |
| measure-contact/step-birth | diverged (partial grid) | default | 1 | time py | 2.9752 | 2.6967 | 74 / 0 / 0 |
| fuzz-work/case-198 | diverged | measured DGT | 54 | body x | 2.9706 | 0 | 0 / 0 / 0 |
| gravity/gravity-off-midflight | diverged | birth count | 24 | Body py, vy | 2.9295 | 0 | 0 / 0 / 0 |
| stacking/tapered-thirty | diverged | birth count | 1 | Layer1 px, py, vx, vy, vz, wx, wy, rotation | 2.8233 | 0 | 0 / 0 / 0 |
| perf/dominoes-500 | diverged (partial grid) | default | 300 | tilted note | 2.8195 | 2.8066 | 0 / 0 / 0 |
| filters/no-collision-enabled | diverged | default | 1 | Body py, vy | 2.817 | 0.98781 | 0 / 0 / 0 |
| drop/cylinder-edge-high | diverged | birth count | 46 | Body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 2.8103 | 0 | 0 / 0 / 0 |
| measure-contact/incline | diverged | default | 1 | r1_1 py, vx, vy, vz, wx, wy, wz, rotation | 2.7582 | 0.8903 | 0 / 0 / 0 |
| fuzz-work/case-168 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 2.746 | 0 | 0 / 0 / 0 |
| measure-humanoid/external-forces | diverged (partial grid) | default | 31 | impulse-run px | 2.7318 | 0.77948 | 216 / 0 / 0 |
| perf-baseline/bowl-1000 | diverged | default | 180 | ball y | 2.728 | 3.167 | 0 / 0 / 0 |
| filters/exclusion-neighbour | diverged | default | 1 | Skip py, vy | 2.6385 | 0.654 | 0 / 0 / 0 |
| drop/ball-corner-low | diverged (partial grid) | default | 1 | Body py, vy | 2.6164 | 2.1689 | 0 / 0 / 0 |
| perf/bowl-200 | diverged (partial grid) | default | 60 | mean-y note | 2.56 | 28.461 | 0 / 0 / 0 |
| drop/wedge-flat-high | diverged | birth count | 45 | Body px, py, pz, vx, vy, vz, wx, wz, rotation | 2.5597 | 0 | 0 / 0 / 0 |
| drop/wedge-scale-face | diverged | birth count | 5 | SmallLow py, vy | 2.5597 | 0 | 12 / 1 / 0 |
| characters/loose-limbs-stairs | diverged (partial grid) | measured DGT | 42 | torso x | 2.5407 | 0 | 3 / 0 / 0 |
| measure-contact/client/step-reversal | diverged | default | 1 | up4 py | 2.54 | 0 | 0 / 0 / 0 |
| friction/ramp-threshold-high | diverged | default | 1 | Slope32 vx, vy, vz, wx, wy, wz, rotation | 2.5321 | 0.69648 | 0 / 0 / 0 |
| events/touch-impact | diverged (partial grid) | default | 12 | Cube1 x | 2.5182 | 2.5086 | 31 / 0 / 0 |
| filters/groups-pass | diverged (partial grid) | default | 1 | Body py, vy | 2.49 | 0.66425 | 0 / 0 / 0 |
| measure-humanoid/climbing-seams | diverged (partial grid) | default | 2 | dt event payload | 2.466 | 20.336 | 185 / 90 / 1 |
| measure-humanoid/client/speed-boundaries | diverged | default | 2 | jump-belt pz, vz | 2.4491 | 0 | 104 / 6 / 1 |
| fuzz-work/case-94 | diverged | measured DGT | 2 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 2.4436 | 0 | 0 / 0 / 0 |
| characters/socket-ragdoll | diverged (partial grid) | measured DGT | 42 | torso x | 2.4122 | 0 | 2 / 0 / 0 |
| shapes/ball-on-ball | diverged | default | 1 | Rest py | 2.3565 | 0 | 0 / 0 / 0 |
| shapes/cylinder-on-wedge | diverged | default | 66 | Rest x | 2.3308 | 3.0497 | 0 / 0 / 0 |
| perf-baseline/client/blast-500 | diverged | default | 150 | brick x | 2.2974 | 4.0254 | 0 / 0 / 0 |
| measure-humanoid/slopes-steps | diverged (partial grid) | default | 1 | dt event payload | 2.2835 | 0.94469 | 187 / 0 / 0 |
| chaos/hundred-link-chain | diverged | measured DGT | 60 | tip-touch event count | 2.2634 | 0 | 0 / 0 / 2 |
| measure-contact/client/incline | diverged | default | 1 | r1_1 py, vy, vz, wx, wy, wz, rotation | 2.2262 | 1.4567 | 0 / 0 / 0 |
| fuzz-work/case-162 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 2.1845 | 0 | 0 / 0 / 0 |
| rolling/slip-to-roll | diverged | default | 1 | Wheel py, pz, vx, vy, vz, wx, wy, wz, rotation | 2.1663 | 0.14147 | 0 / 0 / 0 |
| fuzz/rod-constraint-58 | diverged | measured DGT | 1 | body px, py, pz, rotation | 2.1471 | 0 | 0 / 0 / 0 |
| vehicles/towed-trailer | diverged (partial grid) | measured DGT | 1 | trailer-touch event count | 2.1466 | — | 0 / 1 / 2 |
| games/domino-spiral | diverged | measured DGT | 136 | last-touch event count | 2.1198 | 0 | 10 / 14 / 0 |
| gravity/upward-speed-bands | diverged (partial grid) | default | 1 | Size2 px, py, vy | 2.0029 | 1.4673 | 0 / 0 / 0 |
| fuzz-work/case-13 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 1.9868 | 0 | 0 / 0 / 0 |
| stacking/offset-eight | diverged | birth count | 174 | Layer1 x | 1.9728 | 0 | 0 / 0 / 0 |
| assemblies/teleport-root | diverged | default | 1 | Root py | 1.9652 | 1.257 | 0 / 0 / 0 |
| rolling/cylinder-slope-short-edge | diverged (partial grid) | default | 2 | Roller pz, vy, vz, rotation | 1.9309 | 3.3969 | 0 / 0 / 0 |
| machines/animated-bin-loader | diverged | birth count | 64 | parcel px, py, pz, vy, vz, wx, wy, wz, rotation | 1.9229 | 0 | 7 / 3 / 0 |
| measure-contact/overlap-exit | diverged (partial grid) | default | 1 | wide-offset-Block-zero-slab pz, rotation | 1.9209 | 1.9218 | 0 / 0 / 0 |
| perf-baseline/client/movers-grouped | diverged (partial grid) | default | 1 | LinearVelocity vx | 1.9182 | 1.4497 | 0 / 0 / 0 |
| drop/cornerwedge-flat-high | diverged (partial grid) | default | 45 | Body px, pz, vx, vy, wx | 1.909 | 1.7971 | 0 / 0 / 0 |
| bounce/weights-equal | diverged | default | 1 | Body py, vy | 1.894 | 1.506 | 0 / 0 / 0 |
| fuzz-work/case-97 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 1.8829 | 0 | 0 / 0 / 0 |
| drop/cylinder-flat-high | diverged (partial grid) | default | 1 | Body py, vy | 1.8393 | 1.7985 | 0 / 0 / 0 |
| fuzz-work/case-175 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 1.831 | 0 | 0 / 0 / 0 |
| fuzz-work/case-132 | diverged | default | 1 | body px, py, pz | 1.8114 | 0 | 0 / 0 / 0 |
| fuzz-work/case-177 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 1.7828 | — | 0 / 0 / 0 |
| measure-contact/client/step-birth | diverged | default | 15 | born1_2 py | 1.78 | 0 | 74 / 0 / 0 |
| gravity/weld-off-centre | diverged | default | 3 | Body py, vy | 1.7665 | 0.7962 | 0 / 0 / 0 |
| measure-contact/client/step-stall | diverged | default | 6 | stall1 note | 1.76 | 0 | 31 / 0 / 0 |
| drop/block-flat-high | diverged (partial grid) | default | 1 | Body py, vy | 1.7576 | 1.5896 | 0 / 0 / 0 |
| drop/cornerwedge-scale-face | diverged | default | 89 | contact-SmallHigh event count | 1.7454 | 1.819 | 12 / 1 / 0 |
| games/tilt-board | diverged (partial grid) | measured DGT | 2 | board-contact event count | 1.7411 | 0 | 6 / 4 / 2 |
| gravity/velocity-before-parent | diverged | default | 1 | Body wz, rotation | 1.6424 | 1.5147 | 0 / 0 / 0 |
| measure-contact/step-flight | diverged | default | 1 | fall1 py, vy | 1.635 | 1.6657 | 107 / 0 / 0 |
| measure-contact/step-stall | diverged (partial grid) | default | 1 | fall1 py, vy | 1.6333 | 1.23 | 31 / 0 / 0 |
| perf-baseline/client/bowl-100 | diverged | default | 180 | ball y | 1.6226 | 1.8866 | 0 / 0 / 0 |
| measure-constraints/joint-membership | diverged (partial grid) | default | 1 | HingeConstraint.light wx, wy, rotation | 1.5952 | 1.2225 | 94 / 0 / 1 |
| seed/hinged-door | diverged (partial grid) | measured DGT | 0 | Door vy, wz | 1.558 | 0.20531 | 0 / 0 / 0 |
| bounce/materials-plastic | diverged | default | 1 | Plastic py, vy | 1.5516 | 0.30997 | 0 / 0 / 0 |
| measure-contact/rebound-grid | diverged | default | 4 | e1_1_1 py | 1.5385 | 1.7231 | 0 / 0 / 0 |
| perf/pile-1000 | diverged (partial grid) | default | 300 | Box1 y | 1.5126 | 1.0111 | 0 / 0 / 0 |
| rolling/ball-slope-steep | diverged | default | 2 | Roller px, py, vx, vy, wz, rotation | 1.5096 | 0.92409 | 0 / 0 / 0 |
| bounce/ball-on-ball-glancing | diverged (partial grid) | default | 7 | First px | 1.5023 | 1.5495 | 0 / 0 / 0 |
| rolling/cylinder-slope-steep | diverged (partial grid) | default | 2 | Roller pz, vz, wx, wy, wz | 1.4892 | 0.93617 | 0 / 0 / 0 |
| filters/groups-switch | diverged | default | 1 | Body py, vy | 1.4748 | 0.83024 | 0 / 0 / 0 |
| fuzz-work/case-18 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 1.4701 | 0 | 0 / 0 / 0 |
| gravity/velocity-after-parent | diverged | default | 1 | Body wz, rotation | 1.455 | 0.96218 | 0 / 0 / 0 |
| fuzz-work/case-156 | diverged | default | 1 | body py, pz, vy, wx, wy, wz, rotation | 1.4446 | 0 | 0 / 0 / 0 |
| fuzz-work/case-82 | diverged | default | 42 | body x | 1.4423 | 4.2591 | 0 / 0 / 0 |
| fuzz-work/case-133 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 1.43 | 0 | 0 / 0 / 0 |
| drop/wedge-corner-high | diverged | birth count | 42 | Body py | 1.4172 | 0 | 0 / 0 / 0 |
| fuzz-work/case-182 | diverged | measured DGT | 1 | body py, pz, vy, vz | 1.398 | 0 | 0 / 0 / 0 |
| perf-baseline/client/bowl-1000 | diverged | default | 180 | ball y | 1.3619 | 2.3611 | 0 / 0 / 0 |
| rolling/cylinder-axis-downhill | diverged (partial grid) | default | 1 | Roller px, py, vx, vy, wz, rotation | 1.358 | 0.49361 | 0 / 0 / 0 |
| fuzz-work/case-179 | diverged | measured DGT | 8 | body py | 1.3527 | 0 | 0 / 0 / 0 |
| measure-contact/client/rolling-spin | diverged | default | 180 | ball1 y | 1.3488 | 2.7335 | 0 / 0 / 0 |
| gravity/thrown-apex | diverged (partial grid) | default | 4 | Body px, py, pz, vy | 1.3432 | 0.88801 | 0 / 0 / 0 |
| measure-contact/rebound-threshold | diverged | default | 1 | v1_2 vy | 1.3323 | 1.9712 | 0 / 0 / 0 |
| drop/block-scale-face | diverged (partial grid) | default | 1 | SmallLow py | 1.3046 | 1.4223 | 12 / 2 / 3 |
| measure-contact/rebound-cutoff | diverged | default | 1 | cut1_12 py | 1.3041 | 1.7033 | 0 / 0 / 0 |
| fuzz-work/case-159 | diverged | default | 18 | body x | 1.2966 | 0.095817 | 0 / 0 / 0 |
| measure-contact/client/overlap-exit | diverged | default | 1 | wide-offset-Block-zero-slab pz, rotation | 1.2842 | 0 | 0 / 0 / 0 |
| measure-constraints/joint-pair-free-axes | diverged | measured DGT | 1 | HingeConstraint-solid px, py, rotation | 1.2808 | 0 | 0 / 0 / 0 |
| gravity/default-flight | diverged | birth count | 27 | Body py, vy | 1.2807 | 0 | 0 / 0 / 0 |
| fuzz-work/case-83 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 1.2729 | 0 | 15 / 1 / 0 |
| machines/counterweight-scoop | diverged | measured DGT | 15 | release event count | 1.261 | 0 | 4 / 5 / 0 |
| bounce/materials-limestone | diverged | default | 1 | Limestone py, vy | 1.2565 | 0.43659 | 0 / 0 / 0 |
| bounce/materials-salt | diverged | default | 1 | Salt py, vy | 1.242 | 0.87881 | 0 / 0 / 0 |
| stacking/tower-twelve | diverged | birth count | 1 | Layer1 py, vy | 1.2285 | 0 | 0 / 0 / 0 |
| measure-constraints/control-edge-cases | diverged (partial grid) | default | 1 | look.typeLast px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 1.2233 | 0.52224 | 155 / 0 / 0 |
| rolling/ball-slope-short-edge | diverged (partial grid) | default | 2 | Roller wz | 1.2209 | 2.6701 | 0 / 0 / 0 |
| perf-baseline/client/tower-ten-high | diverged (partial grid) | default | 320 | base x | 1.2207 | 1.4174 | 0 / 0 / 0 |
| shapes/cornerwedge-empty-half | diverged | default | 15 | Ball py, vy | 1.1965 | 0.54766 | 0 / 0 / 0 |
| bounce/materials-foil | diverged | default | 1 | Foil py | 1.1855 | 0.91969 | 0 / 0 / 0 |
| drop/ball-flat-high | diverged (partial grid) | default | 1 | Body py, vy | 1.1804 | 2.7825 | 0 / 0 / 0 |
| measure-humanoid/jump-arc | diverged (partial grid) | default | 2 | dt event payload | 1.1802 | 2.7246 | 387 / 0 / 0 |
| fuzz/plane-constraint-60 | diverged | measured DGT | 1 | body px, py, pz, rotation | 1.1798 | 0 | 0 / 0 / 0 |
| shapes/cylinder-rim-plate | diverged (partial grid) | default | 1 | Roller py | 1.1774 | 0.65637 | 0 / 0 / 0 |
| kinematic/velocity-drag-free | diverged | default | 1 | Body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 1.1752 | 0.25198 | 0 / 0 / 0 |
| measure-contact/rolling-spin | diverged | default | 180 | ball1 y | 1.1713 | 2.5672 | 0 / 0 / 0 |
| measure-contact/client/step-flight | diverged | default | 1 | slide1 py, vx, vy, vz, wx, wy, wz, rotation | 1.1683 | 0 | 107 / 0 / 0 |
| gravity/high-gravity | diverged | birth count | 36 | Body py, vy | 1.1392 | 0 | 0 / 0 / 0 |
| shapes/ball-on-cylinder | diverged | default | 1 | Rest py | 1.1284 | 0.22912 | 0 / 0 / 0 |
| measure-constraints/pair-collision | diverged | default | 1 | timebase px, py, vy | 1.1224 | 1.1249 | 139 / 0 / 0 |
| assemblies/release-anchored-tip | diverged | default | 24 | Root py, vy | 1.1104 | 0.79707 | 0 / 0 / 0 |
| fuzz-work/case-117 | diverged | default | 1 | body px, py, pz, vy, wx, wy, wz, rotation | 1.1051 | 0 | 0 / 0 / 0 |
| stacking/offset-three | diverged (partial grid) | default | 174 | Layer1 x | 1.0992 | 0.32277 | 0 / 0 / 0 |
| gravity/impulse-position-centre | diverged (partial grid) | default | 23 | Body px, py, pz, vy | 1.0974 | 1.8434 | 0 / 0 / 0 |
| measure-contact/client/rebound-cutoff | diverged | default | 1 | cut1_22 vy | 1.0645 | 1.4637 | 0 / 0 / 0 |
| characters/tipping-seat | diverged (partial grid) | measured DGT | 42 | root settled | 1.0392 | 0 | 3 / 0 / 0 |
| shapes/wedge-empty-half | diverged (partial grid) | default | 12 | Ball py, vy | 1.039 | 1.2458 | 0 / 0 / 0 |
| rolling/cylinder-slope-shallow | diverged | default | 1 | Roller rotation | 1.0286 | 0.15468 | 0 / 0 / 0 |
| shapes/cylinder-on-block | diverged | default | 1 | Rest py, pz, vx, vz, wx, wz, rotation | 1.0272 | 0.083636 | 0 / 0 / 0 |
| shapes/cylinder-on-cornerwedge | diverged | default | 1 | Rest py, pz, vz, wx, rotation | 1.0269 | 1.4904 | 0 / 0 / 0 |
| fuzz-work/case-129 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 1.0249 | — | 0 / 0 / 0 |
| limits/destroy-height-assembly | diverged (partial grid) | default | 1 | Lower py, vy | 1.0219 | 1.0117 | 2 / 0 / 0 |
| filters/groups-collide | diverged (partial grid) | default | 1 | Body py | 1.013 | 0.40979 | 0 / 0 / 0 |
| filters/enable-floor | diverged | default | 1 | Body py, vy | 1.0103 | 0.33677 | 9 / 0 / 0 |
| filters/no-collision-released | diverged | default | 1 | Body py, vy | 1.0103 | 0.33677 | 0 / 0 / 0 |
| filters/solid-touch-ended | diverged (partial grid) | default | 1 | Body py, vy | 1.0103 | 0.46212 | 14 / 0 / 0 |
| fuzz/body-position-75 | diverged | measured DGT | 1 | body py, vy | 1.0043 | 0 | 0 / 0 / 0 |
| mesh-measured/drop-editable | diverged | default | 5 | editable/Hull/1/3 py, vy | 0.981 | 0 | 36 / 0 / 0 |
| mesh-measured/drop-stored-unions | diverged | default | 5 | file/saved-union-Default/1/3 py, vy | 0.981 | 0 | 36 / 0 / 0 |
| mesh-measured/drop-union | diverged | default | 5 | union/Hull/1/3 py, vy | 0.981 | 0 | 36 / 0 / 0 |
| fuzz-work/case-194 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.97966 | 0 | 0 / 0 / 0 |
| shapes/block-on-cornerwedge | diverged | default | 1 | Rest pz, vx, vy, vz, wx, wy, wz, rotation | 0.97717 | 0.063396 | 0 / 0 / 0 |
| shapes/truss-on-cornerwedge | diverged | default | 1 | Rest pz, vx, vy, vz, wx, wy, wz, rotation | 0.97717 | 0.1999 | 0 / 0 / 0 |
| shapes/truss-on-wedge | diverged | default | 1 | Rest pz, vy, vz, rotation | 0.97717 | 1.0359 | 0 / 0 / 0 |
| shapes/wedge-on-cornerwedge | diverged | default | 1 | Rest py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.97624 | 0.24827 | 0 / 0 / 0 |
| shapes/wedge-on-block | diverged | default | 1 | Rest py, pz, vx, vz, wx, wy, wz, rotation | 0.9752 | 0.24827 | 0 / 0 / 0 |
| shapes/cornerwedge-on-wedge | diverged | default | 1 | Rest px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.97499 | 0.12722 | 0 / 0 / 0 |
| shapes/cornerwedge-on-block | diverged | default | 1 | Rest px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.97499 | 0.06753 | 0 / 0 / 0 |
| shapes/cornerwedge-on-truss | diverged | default | 1 | Rest py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.97476 | 0.063282 | 0 / 0 / 0 |
| fuzz-work/case-32 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.96908 | 0 | 0 / 0 / 0 |
| games/pendulum-cradle | diverged (partial grid) | measured DGT | 42 | first x | 0.9667 | 0 | 1 / 0 / 0 |
| measure-humanoid/platforms | diverged | default | 28 | dt event payload | 0.96175 | 1.0342 | 200 / 0 / 0 |
| measure-humanoid/upright-response | diverged (partial grid) | default | 0 | r15-passive-pitch py, vy | 0.96172 | 1.0291 | 124 / 0 / 1 |
| shapes/block-on-ball | diverged | default | 2 | Rest py, vy | 0.96143 | 0 | 0 / 0 / 0 |
| shapes/truss-on-ball | diverged | default | 2 | Rest py, vy | 0.96143 | 0.52838 | 0 / 0 / 0 |
| friction/ramp-threshold-medium | diverged | birth count | 1 | Slope16 py, vx, vy, vz, wx, wy, wz, rotation | 0.95898 | 0 | 0 / 0 / 0 |
| shapes/ball-on-truss | diverged | default | 2 | Rest vy | 0.95317 | 0.043187 | 0 / 0 / 0 |
| shapes/ball-on-cornerwedge | diverged | default | 2 | Rest py, vy | 0.95317 | 0 | 0 / 0 / 0 |
| shapes/ball-on-wedge | diverged | default | 2 | Rest py, vy | 0.95317 | 0 | 0 / 0 / 0 |
| shapes/ball-on-block | diverged | default | 2 | Rest vy | 0.95317 | 0.050626 | 0 / 0 / 0 |
| bounce/weights-both-zero | diverged | default | 2 | Body py, vy | 0.94012 | 0.89925 | 0 / 0 / 0 |
| rolling/cylinder-floor | diverged | default | 1 | Body py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.91584 | 0.34703 | 0 / 0 / 0 |
| fuzz-work/case-187 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.91344 | 0 | 0 / 0 / 0 |
| characters/trapdoor-belt | diverged | birth count | 35 | humanoid floor | 0.90605 | 0 | 7 / 0 / 0 |
| measure-constraints/servo-and-stops | diverged (partial grid) | default | 1 | timebase px | 0.90439 | 0.4095 | 139 / 0 / 0 |
| measure-constraints/joint-pair-contact | diverged | measured DGT | 1 | HingeConstraint-solid-left px, rotation | 0.90118 | 0 | 0 / 0 / 0 |
| fuzz-work/case-58 | diverged | default | 1 | body px | 0.90037 | 0 | 0 / 0 / 0 |
| shapes/wedge-on-truss | diverged (partial grid) | default | 1 | Rest py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.89424 | 0.19867 | 0 / 0 / 0 |
| seed/ball-drop | diverged | default | 1 | Ball py, vy | 0.88994 | 0.50411 | 11 / 0 / 0 |
| measure-humanoid/client/wall-oblique | diverged | default | 36 | dry-rotate px, pz | 0.88569 | 0 | 147 / 12 / 6 |
| gravity/impulse-centre | diverged (partial grid) | default | 39 | Body py, vy | 0.88376 | 1.6621 | 0 / 0 / 0 |
| rolling/cylinder-wall | diverged | default | 1 | Body py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.88159 | 0.34703 | 0 / 0 / 0 |
| fuzz-work/case-160 | diverged | measured DGT | 54 | body x | 0.8706 | — | 0 / 0 / 0 |
| fuzz-work/case-120 | diverged | measured DGT | 54 | body x | 0.86832 | — | 0 / 0 / 0 |
| sleep/gravity-from-zero | diverged | measured DGT | 80 | asleep-awake note | 0.86193 | 0 | 0 / 0 / 0 |
| fuzz-work/case-93 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.85665 | 0 | 0 / 0 / 0 |
| measure-humanoid/wall-oblique | diverged (partial grid) | default | 36 | dry-rotate wy | 0.8523 | 0.26667 | 146 / 16 / 7 |
| measure-constraints/slack-winch | diverged (partial grid) | default | 3 | timebase px | 0.84583 | 1.5156 | 178 / 0 / 1 |
| measure-constraints/legacy-movers | diverged (partial grid) | default | 1 | gyro.damped wx | 0.82513 | 0.98421 | 195 / 0 / 0 |
| bounce/custom-elastic | diverged (partial grid) | default | 3 | Body py, vy | 0.82058 | 1.0599 | 0 / 0 / 0 |
| drop/block-corner-low | diverged | default | 6 | Body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.82011 | 0.1845 | 0 / 0 / 0 |
| measure-constraints/alignment | diverged (partial grid) | default | 1 | timebase px | 0.81513 | 0.24997 | 195 / 0 / 0 |
| shapes/cornerwedge-on-cornerwedge | diverged | default | 1 | Rest px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.8095 | 0.55883 | 0 / 0 / 0 |
| gravity/spin-oblique | diverged (partial grid) | default | 1 | Body wx, wy, wz, rotation | 0.80151 | 1.0331 | 0 / 0 / 0 |
| fuzz-work/case-52 | diverged | measured DGT | 1 | body px | 0.80135 | 0 | 0 / 0 / 0 |
| fuzz-work/case-51 | diverged | measured DGT | 1 | body px | 0.80104 | 0 | 0 / 0 / 0 |
| shapes/block-on-wedge | diverged (partial grid) | default | 1 | Rest pz, vx, vy, vz, wx, wy, wz, rotation | 0.80084 | 0.60255 | 0 / 0 / 0 |
| fuzz-work/case-130 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.79975 | 0 | 0 / 0 / 0 |
| measure-contact/moving-base | diverged | default | 1 | box1 px, py, vx, vy, vz, wx, wz, rotation | 0.78286 | 0.6642 | 0 / 0 / 0 |
| fuzz-work/case-158 | diverged | measured DGT | 1 | body wx, wy | 0.78208 | — | 0 / 0 / 0 |
| fuzz-work/case-136 | diverged | default | 1 | body wx, wy, wz, rotation | 0.7797 | 0 | 0 / 0 / 0 |
| fuzz-work/case-27 | diverged | measured DGT | 3 | body px, py, pz, vx, vy, vz | 0.77607 | 0 | 0 / 0 / 0 |
| vehicles/glider-approach | diverged | measured DGT | 146 | touchdown event count | 0.77351 | 0 | 5 / 0 / 2 |
| friction/ramp-threshold-low | diverged | default | 1 | Slope4 py, vy, vz, wx, wy, wz, rotation | 0.76062 | 0.53337 | 0 / 0 / 0 |
| gravity/shared-clock-sizes | diverged (partial grid) | default | 4 | Size1 py, vy | 0.74939 | 1.2135 | 0 / 0 / 0 |
| fuzz-work/case-88 | diverged | default | 1 | body px, py, pz, vz, wx, wy, wz, rotation | 0.73839 | 0 | 0 / 0 / 0 |
| limits/destroy-height-write | diverged (partial grid) | default | 1 | Body py | 0.73575 | 0.73575 | 1 / 0 / 0 |
| perf/pile-100 | diverged (partial grid) | default | 45 | mean-y note | 0.73262 | 0.68397 | 0 / 0 / 0 |
| gravity/collidable-flight-control | diverged | birth count | 28 | Solid py, vy | 0.72884 | 0 | 0 / 0 / 0 |
| sleep/wake-property | diverged | measured DGT | 10 | Body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.7188 | 0 | 0 / 0 / 0 |
| shapes/block-on-truss | diverged | default | 1 | Rest py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.71314 | 0.00022909 | 0 / 0 / 0 |
| shapes/truss-on-truss | diverged | default | 1 | Rest py, pz, vz, wx, rotation | 0.71314 | 1.0361 | 0 / 0 / 0 |
| vehicles/linked-carts | diverged (partial grid) | measured DGT | 11 | engine x | 0.7031 | — | 5 / 0 / 0 |
| fuzz-work/case-180 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.69873 | 0 | 0 / 0 / 0 |
| fuzz-work/case-36 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.69772 | 0 | 0 / 0 / 0 |
| perf-baseline/pile-3000-fall | diverged | default | 120 | top x | 0.6886 | 1.0934 | 0 / 0 / 0 |
| machines/pallet-wake-transfer | diverged | birth count | 149 | lower-contact event count | 0.67119 | 0 | 4 / 1 / 0 |
| fuzz-work/case-115 | diverged | default | 1 | body px, py, pz, vy, wx, wy, wz, rotation | 0.65774 | 0 | 0 / 0 / 0 |
| drop/ball-scale-face | diverged | default | 5 | SmallLow py, vy | 0.65737 | 1.8394 | 14 / 3 / 0 |
| assemblies/anchor-moving-tip | diverged | default | 10 | Root py, vy | 0.65398 | 0.65399 | 0 / 0 / 0 |
| games/pool-break | diverged (partial grid) | measured DGT | 3 | apex-touch event count | 0.62418 | 0 | 4 / 2 / 0 |
| fuzz-work/case-17 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.61776 | 0 | 0 / 0 / 0 |
| characters/cape-gust | diverged | default | 1 | shoulder-panel vy | 0.61482 | 0 | 4 / 2 / 0 |
| friction/slide-mud | diverged (partial grid) | default | 1 | Plastic py, vx, vy, vz, wx, wy, wz, rotation | 0.60901 | 0.54405 | 0 / 0 / 0 |
| assemblies/break-weld-in-flight | diverged | default | 1 | Root vx, vy, rotation | 0.60439 | 4.2775 | 0 / 0 / 0 |
| fuzz-work/case-91 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.60394 | 0 | 0 / 0 / 0 |
| seed/stack | diverged (partial grid) | measured DGT | 42 | Box1 x | 0.59546 | 0 | 0 / 0 / 0 |
| kinematic/descending-floor | diverged | default | 1 | Body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.59263 | 1.2166 | 0 / 0 / 0 |
| fuzz-work/case-15 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.58973 | 0 | 0 / 0 / 0 |
| mesh-measured/landing-bounds | diverged | default | 1 | Box/1 py, vy | 0.58677 | 0 | 31 / 0 / 0 |
| measure-constraints/rod-cones | diverged (partial grid) | default | 5 | rod2.cube2 py, vy, wz, rotation | 0.58463 | 0.54399 | 0 / 0 / 0 |
| perf-baseline/client/pile-0100-fall | diverged (partial grid) | default | 119 | top x | 0.58247 | 0.57085 | 0 / 0 / 0 |
| fuzz-work/case-5 | diverged | measured DGT | 10 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.58119 | 0 | 3 / 0 / 0 |
| fuzz-work/case-22 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.57897 | 0 | 0 / 0 / 0 |
| friction/slide-marble | diverged (partial grid) | default | 1 | Plastic py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.57233 | 0.55815 | 0 / 0 / 0 |
| limits/destroy-height-default | diverged (partial grid) | default | 6 | Body py | 0.57225 | 0.69488 | 1 / 0 / 0 |
| games/ten-pin-lane | diverged (partial grid) | measured DGT | 42 | ball x | 0.57203 | 0 | 1 / 0 / 0 |
| perf-baseline/pile-1000-fall | diverged | default | 120 | top x | 0.57021 | 0.55318 | 0 / 0 / 0 |
| limits/thin-wall-starting-phase | diverged (partial grid) | default | 1 | Cube1_1 px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.5643 | 0.49811 | 0 / 0 / 0 |
| perf/pile-10 | diverged (partial grid) | default | 45 | highest note | 0.55157 | 0.60805 | 0 / 0 / 0 |
| measure-humanoid/client/traction-inertia | diverged | default | 2 | Ice-normal py, vy | 0.54679 | 0 | 158 / 0 / 0 |
| measure-contact/client/moving-base | diverged | default | 1 | box1 px, py, vx, vy, vz, wx, wy, wz, rotation | 0.54677 | 0.71182 | 0 / 0 / 0 |
| machines/pressure-platform | diverged (partial grid) | measured DGT | 5 | platform py, vy | 0.53636 | 0 | 1 / 1 / 0 |
| drop/truss-corner-low | diverged | default | 7 | Body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.53234 | 0.33973 | 0 / 0 / 0 |
| measure-constraints/velocity-movers | diverged | default | 1 | timebase px | 0.52843 | 0.21054 | 195 / 0 / 0 |
| bounce/weights-floor-zero | diverged (partial grid) | default | 8 | Body py, vy | 0.52596 | 1.1759 | 0 / 0 / 0 |
| measure-constraints/joint-axes | diverged (partial grid) | default | 1 | timebase px | 0.52421 | 0.58488 | 195 / 0 / 0 |
| fuzz-work/case-153 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.51772 | 0 | 0 / 0 / 0 |
| bounce/materials-leather | diverged | default | 1 | Leather py | 0.51367 | 1.6882 | 0 / 0 / 0 |
| limits/wall-thick-fast | diverged (partial grid) | default | 1 | Body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.51254 | 0.00000575 | 0 / 0 / 0 |
| machines/rope-chain | diverged | default | 2 | Link1 py, vy | 0.51194 | 0.079404 | 0 / 0 / 0 |
| measure-constraints/winch-cadence | diverged (partial grid) | default | 1 | driver py | 0.50955 | 4.4162 | 0 / 0 / 0 |
| fuzz-work/case-121 | diverged | measured DGT | 12 | body x | 0.50249 | 0 | 0 / 0 / 0 |
| measure-contact/slide-grid | diverged (partial grid) | default | 1 | s1_1_1 py, vy, wx, rotation | 0.50224 | 0.50168 | 0 / 0 / 0 |
| measure-contact/client/thin-wall | diverged | default | 1 | t1_2_1_1 px | 0.5 | 0 | 0 / 0 / 0 |
| measure-humanoid/height-down | diverged (partial grid) | default | 7 | normal-r6-5-6 vy | 0.49482 | 0.31083 | 120 / 0 / 0 |
| limits/very-heavy | diverged (partial grid) | default | 10 | Body py | 0.4905 | 0.61313 | 0 / 0 / 0 |
| friction/slide-forcefield | diverged (partial grid) | default | 1 | Plastic py, vx, vy, vz, wx, wy, wz, rotation | 0.48581 | 0.35663 | 0 / 0 / 0 |
| friction/slide-fabric | diverged (partial grid) | default | 1 | Plastic py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.48278 | 0.35229 | 0 / 0 / 0 |
| friction/slide-glacier | diverged (partial grid) | default | 1 | Plastic py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.48177 | 0.19793 | 0 / 0 / 0 |
| fuzz-work/case-38 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.48126 | 0 | 0 / 0 / 0 |
| measure-humanoid/awake-state-machine | diverged (partial grid) | default | 0 | settling-seconds note | 0.48024 | 0.078344 | 786 / 0 / 0 |
| measure-humanoid/client/awake-state-machine | diverged | default | 32 | rig py | 0.48024 | 0 | 786 / 0 / 0 |
| fuzz-work/case-90 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.47682 | 0 | 0 / 0 / 0 |
| perf-baseline/client/pile-3000-asleep | diverged (partial grid) | measured DGT | 42 | top x | 0.47261 | 0 | 0 / 0 / 0 |
| perf-baseline/pile-3000-asleep | diverged (partial grid) | measured DGT | 42 | top x | 0.47261 | 0 | 0 / 0 / 0 |
| perf-baseline/pile-0001-fall | diverged | default | 120 | top x | 0.46659 | 0.53138 | 0 / 0 / 0 |
| perf-baseline/client/pile-1000-asleep | diverged (partial grid) | measured DGT | 42 | top x | 0.46502 | 0 | 0 / 0 / 0 |
| perf-baseline/pile-1000-asleep | diverged (partial grid) | measured DGT | 42 | top x | 0.46502 | 0 | 0 / 0 / 0 |
| perf-baseline/client/pile-0010-asleep | diverged (partial grid) | measured DGT | 42 | top x | 0.46502 | 0 | 0 / 0 / 0 |
| perf-baseline/pile-0010-asleep | diverged (partial grid) | measured DGT | 42 | top x | 0.46502 | 0 | 0 / 0 / 0 |
| perf-baseline/client/pile-0100-asleep | diverged (partial grid) | measured DGT | 42 | top x | 0.46502 | 0 | 0 / 0 / 0 |
| perf-baseline/pile-0100-asleep | diverged (partial grid) | measured DGT | 42 | top x | 0.46502 | 0 | 0 / 0 / 0 |
| gravity/impulse-angular | diverged | birth count | 9 | Body wx, wy, wz, rotation | 0.46315 | 0 | 0 / 0 / 0 |
| kinematic/velocity-drag-wall | diverged (partial grid) | default | 1 | Body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.46202 | 0.24584 | 0 / 0 / 0 |
| measure-humanoid/speed-events | diverged (partial grid) | default | 5 | step-0.25 pz, vz | 0.46192 | 0.5908 | 729 / 30 / 8 |
| games/servo-flipper | diverged (partial grid) | measured DGT | 3 | ball-contact event count | 0.46118 | 0 | 6 / 11 / 0 |
| machines/drawbridge-crossing | diverged (partial grid) | measured DGT | 11 | bridge x | 0.46025 | 0 | 0 / 0 / 0 |
| friction/slide-concrete | diverged (partial grid) | default | 1 | Plastic py, pz, vx, vy, vz, wx, wz, rotation | 0.45891 | 0.29029 | 0 / 0 / 0 |
| measure-humanoid/jump-gravity | diverged (partial grid) | default | 2 | power-1-h floor | 0.44623 | 0.31695 | 347 / 0 / 0 |
| movers/legacy-default-gains | diverged | default | 1 | defaults px, vx | 0.44579 | 0.45583 | 0 / 0 / 0 |
| drop/wedge-edge-low | diverged | default | 8 | Body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.44355 | 0.1744 | 0 / 0 / 0 |
| measure-constraints/rocket-propulsion | diverged | default | 6 | dt event payload | 0.44009 | 6.7777 | 207 / 0 / 0 |
| fuzz-work/case-171 | diverged | default | 1 | body px, py, pz, rotation | 0.43483 | 0 | 0 / 0 / 0 |
| perf-baseline/client/chain-100 | diverged (partial grid) | measured DGT | 42 | tip x | 0.43474 | 0 | 0 / 0 / 0 |
| measure-constraints/axis-and-defaults | diverged (partial grid) | default | 1 | timebase px | 0.43467 | 0.15 | 127 / 0 / 0 |
| friction/slide-ceramictiles | diverged | default | 1 | Plastic py, vx, vy, vz, wx, wy, wz, rotation | 0.42841 | 0.38392 | 0 / 0 / 0 |
| shapes/wedge-on-wedge | diverged | default | 1 | Rest px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.42812 | 0.2033 | 0 / 0 / 0 |
| perf-baseline/pile-0100-fall | diverged | default | 120 | top y | 0.42578 | 0.59269 | 0 / 0 / 0 |
| fuzz-work/case-2 | diverged | measured DGT | 1 | body px, py, pz, rotation | 0.4246 | 0 | 0 / 0 / 0 |
| friction/slide-carpet | diverged | default | 1 | Plastic py, vx, vy, vz, wx, wy, wz, rotation | 0.42061 | 0.35085 | 0 / 0 / 0 |
| fuzz-work/case-114 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.41891 | 0 | 0 / 0 / 0 |
| measure-constraints/driven-joints | diverged (partial grid) | default | 1 | hinge.passive wx | 0.41842 | 0.4786 | 195 / 0 / 0 |
| fuzz-work/case-54 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.41672 | 0 | 0 / 0 / 0 |
| machines/overhead-pickup | diverged | birth count | 86 | pickup event count | 0.40695 | 0 | 6 / 3 / 1 |
| limits/wall-thin-slow | diverged | default | 4 | Body px | 0.40677 | 0.40677 | 0 / 0 / 0 |
| fuzz-work/case-108 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.40519 | 0 | 0 / 0 / 0 |
| bounce/ball-on-ball-centred | diverged (partial grid) | default | 5 | First px | 0.40388 | 0.40619 | 0 / 0 / 0 |
| fuzz-work/case-55 | diverged | default | 1 | body px, rotation | 0.40052 | 0 | 0 / 0 / 0 |
| measure-humanoid/client/death-collision | diverged | default | 6 | r6-break-destroy-first px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.39318 | 0 | 401 / 0 / 0 |
| fuzz-work/case-174 | diverged | default | 1 | body py, vy, wx, wy, wz, rotation | 0.39227 | 0 | 0 / 0 / 0 |
| limits/very-light | diverged (partial grid) | default | 1 | Body py | 0.39134 | 0.68466 | 0 / 0 / 0 |
| drop/cornerwedge-edge-low | diverged | default | 2 | Body py, vy | 0.38519 | 0.28373 | 0 / 0 / 0 |
| events/touch-phases | diverged (partial grid) | default | 18 | Ball px | 0.375 | 0.3 | 5 / 0 / 0 |
| games/shuffleboard | diverged (partial grid) | measured DGT | 42 | striker x | 0.37495 | 0 | 0 / 0 / 0 |
| fuzz-work/case-11 | diverged | default | 1 | body px, py, pz, wx, wy, wz, rotation | 0.37261 | 0 | 0 / 0 / 0 |
| stacking/pyramid-five | diverged | default | 1 | Row1Block1 py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.3714 | 0.095375 | 0 / 0 / 0 |
| friction/slide-ice | diverged | default | 1 | Plastic vx, vy, vz, wx, wz, rotation | 0.37075 | 0.6032 | 0 / 0 / 0 |
| friction/slide-leather | diverged | default | 1 | Plastic pz, vx, vy, vz, wx, wy, wz, rotation | 0.37012 | 0.53873 | 0 / 0 / 0 |
| fuzz-work/case-39 | diverged | default | 1 | body px, py, vy, wx, wy, wz, rotation | 0.36872 | 0 | 0 / 0 / 0 |
| friction/slide-pavement | diverged | default | 1 | Plastic py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.36507 | 0.22139 | 0 / 0 / 0 |
| friction/slide-smoothplastic | diverged (partial grid) | default | 1 | Plastic py, pz, vx, vy, vz, wx, wz, rotation | 0.36479 | 0.55697 | 0 / 0 / 0 |
| friction/slide-plaster | diverged | default | 1 | Plastic py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.36319 | 0.3549 | 0 / 0 / 0 |
| friction/slide-glass | diverged | default | 1 | Plastic py, pz, vx, vy, vz, wx, wz, rotation | 0.36221 | 0.29047 | 0 / 0 / 0 |
| measure-humanoid/dead-speed-reentry | diverged | default | 0 | idle-running event count | 0.36087 | 0.15739 | 113 / 14 / 15 |
| fuzz-work/case-143 | diverged | default | 1 | body px, py, wx, wy, wz, rotation | 0.36054 | 0 | 0 / 0 / 0 |
| shapes/block-on-block | diverged | default | 1 | Rest py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.36043 | 0 | 0 / 0 / 0 |
| shapes/truss-on-block | diverged | default | 1 | Rest py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.36043 | 0.14902 | 0 / 0 / 0 |
| friction/slide-roofshingles | diverged | default | 1 | Plastic py, pz, vx, vy, vz, wx, wz, rotation | 0.35944 | 0.31553 | 0 / 0 / 0 |
| friction/slide-cardboard | diverged (partial grid) | default | 1 | Plastic vx, vy, vz, wx, wy, wz, rotation | 0.35557 | 0.33322 | 0 / 0 / 0 |
| friction/slide-pebble | diverged | default | 1 | Plastic pz, vx, vy, vz, wx, wz, rotation | 0.35445 | 0.23674 | 0 / 0 / 0 |
| friction/slide-granite | diverged | default | 1 | Plastic py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.35445 | 0.29272 | 0 / 0 / 0 |
| friction/slide-slate | diverged | default | 1 | Plastic py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.35445 | 0.22116 | 0 / 0 / 0 |
| gravity/gravity-increased-midflight | diverged | birth count | 24 | Body py, vy | 0.35297 | 0 | 0 / 0 / 0 |
| friction/slide-ground | diverged | default | 1 | Plastic pz, vx, vy, vz, wx, wz, rotation | 0.35211 | 0.46367 | 0 / 0 / 0 |
| friction/slide-woodplanks | diverged | default | 1 | Plastic pz, vx, vy, vz, wx, wy, wz, rotation | 0.35036 | 0.31294 | 0 / 0 / 0 |
| rolling/ball-floor | diverged | default | 2 | Body px, py, vx, vy, wz, rotation | 0.34942 | 0.34955 | 0 / 0 / 0 |
| friction/slide-salt | diverged | default | 1 | Plastic pz, vx, vy, vz, wx, wy, wz, rotation | 0.34931 | 0.94843 | 0 / 0 / 0 |
| friction/slide-grass | diverged | default | 1 | Plastic pz, vx, vy, vz, wx, wy, wz, rotation | 0.34828 | 0.49313 | 0 / 0 / 0 |
| friction/slide-cobblestone | diverged | default | 1 | Plastic py, vx, vy, vz, wx, wy, wz, rotation | 0.34672 | 0.35996 | 0 / 0 / 0 |
| friction/slide-foil | diverged | default | 1 | Plastic pz, vx, vy, vz, wx, wy, wz, rotation | 0.3465 | 0.25005 | 0 / 0 / 0 |
| friction/slide-brick | diverged | default | 1 | Plastic py, vx, vy, vz, wx, wy, wz, rotation | 0.34619 | 0.31652 | 0 / 0 / 0 |
| friction/slide-snow | diverged (partial grid) | default | 1 | Plastic py, pz, vx, vy, vz, wx, wz, rotation | 0.34519 | 0.22967 | 0 / 0 / 0 |
| friction/slide-leafygrass | diverged | default | 1 | Plastic py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.34274 | 0.45859 | 0 / 0 / 0 |
| events/explosion-pulse | diverged (partial grid) | default | 4 | DefaultDense rotation | 0.34271 | 0.34265 | 32 / 0 / 0 |
| friction/slide-clayrooftiles | diverged | default | 1 | Plastic pz, vx, vy, vz, wx, wz, rotation | 0.34009 | 0.38548 | 0 / 0 / 0 |
| rolling/ball-slope-shallow | diverged | default | 2 | Roller px, py, vx, vy, wz, rotation | 0.33688 | 0.26993 | 0 / 0 / 0 |
| friction/slide-basalt | diverged | default | 1 | Plastic py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.33554 | 0.29157 | 0 / 0 / 0 |
| friction/slide-asphalt | diverged (partial grid) | default | 1 | Plastic py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.33349 | 0.32808 | 0 / 0 / 0 |
| measure-constraints/alignment-gains | diverged (partial grid) | default | 1 | timebase px | 0.33237 | 1.6387 | 111 / 0 / 0 |
| vehicles/four-wheel-jump | diverged (partial grid) | measured DGT | 42 | chassis x | 0.33055 | 0 | 0 / 0 / 0 |
| rolling/ball-wall | diverged | default | 2 | Body px, py, vx, vy, wz, rotation | 0.32795 | 0.34929 | 0 / 0 / 0 |
| friction/side-push-concrete | diverged (partial grid) | default | 1 | Body py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.32716 | 0.32826 | 0 / 0 / 0 |
| bounce/weights-floor-dominant | diverged | default | 1 | Body py | 0.327 | 0.94012 | 0 / 0 / 0 |
| vehicles/floating-axle-hauler | diverged | birth count | 170 | bed x | 0.32074 | 0 | 8 / 0 / 0 |
| fuzz-work/case-119 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.31802 | 0 | 0 / 0 / 0 |
| drop/truss-edge-low | diverged (partial grid) | default | 7 | Body pz, vx, vy, vz, wx, wy, wz, rotation | 0.31498 | 0.27786 | 0 / 0 / 0 |
| friction/slide-crackedlava | diverged | default | 1 | Plastic pz, vx, vy, vz, wx, wz, rotation | 0.31463 | 0.31589 | 0 / 0 / 0 |
| friction/slide-wood | diverged | default | 1 | Plastic py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.31337 | 0.20089 | 0 / 0 / 0 |
| gravity/impulse-position-offset | diverged | birth count | 9 | Body wz, rotation | 0.3133 | 0 | 0 / 0 / 0 |
| measure-humanoid/client/upright-response | diverged | default | 0 | r6-passive-pitch py, vy | 0.30997 | 0 | 125 / 0 / 0 |
| seed/ramp | diverged (partial grid) | measured DGT | 2 | Box px, py, vx, vy, wx, wy, wz, rotation | 0.30919 | 0 | 0 / 0 / 0 |
| machines/part-fit-preview | diverged | default | 1 | Broadside py, vy | 0.30797 | 0 | 7 / 3 / 0 |
| machines/pendulum-bricks | diverged (partial grid) | measured DGT | 11 | bob x | 0.30701 | 0 | 0 / 0 / 0 |
| drop/cylinder-corner-low | diverged | default | 1 | Body py, vy | 0.30542 | 0.29738 | 0 / 0 / 0 |
| fuzz-work/case-109 | diverged | default | 1 | body py, pz, wx, wy, wz, rotation | 0.30415 | 0 | 0 / 0 / 0 |
| measure-humanoid/client/speed-events | diverged | default | 5 | belt pz, vz | 0.30253 | 0 | 738 / 7 / 0 |
| fuzz-work/case-69 | diverged | default | 1 | body px, py, pz | 0.30204 | 0.00052799 | 0 / 0 / 0 |
| friction/spinning-top-rough | diverged (partial grid) | default | 169 | Body x | 0.2994 | 0.28628 | 0 / 0 / 0 |
| fuzz-work/case-79 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.29535 | 0 | 0 / 0 / 0 |
| measure-humanoid/traction-law | diverged (partial grid) | default | 24 | dt event payload | 0.29084 | 36.525 | 68 / 0 / 0 |
| fuzz-work/case-28 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.28911 | 0 | 0 / 0 / 0 |
| measure-humanoid/impulse-transfer | diverged (partial grid) | default | 1 | dt event payload | 0.28793 | 0.54225 | 134 / 0 / 2 |
| assemblies/two-compounds-weldconstraint | diverged (partial grid) | default | 3 | Left px | 0.28696 | 0.27694 | 0 / 0 / 0 |
| drop/cornerwedge-corner-low | diverged (partial grid) | default | 1 | Body py | 0.28645 | 0.35042 | 0 / 0 / 0 |
| stacking/tower-five | diverged | default | 1 | Layer1 vy | 0.28559 | 0.06734 | 0 / 0 / 0 |
| drop/wedge-flat-low | diverged | birth count | 5 | Body py, vy | 0.27871 | 0 | 0 / 0 / 0 |
| friction/slide-sand | diverged | default | 1 | Plastic pz, vx, vy, vz, wx, wy, wz, rotation | 0.27794 | 0.26151 | 0 / 0 / 0 |
| perf-baseline/client/pile-3000-fall | diverged | default | 120 | top x | 0.27591 | 0.66702 | 0 / 0 / 0 |
| measure-constraints/applied-forces | diverged | default | 2 | timebase px | 0.27489 | 0.54989 | 195 / 0 / 0 |
| friction/weights-floor-dominant | diverged | default | 1 | Body pz, vx, vz, wx, wy, rotation | 0.26903 | 0.38287 | 0 / 0 / 0 |
| measure-humanoid/air-braking | diverged (partial grid) | default | 1 | stop-0 py | 0.26675 | 0.5334 | 119 / 0 / 0 |
| fuzz-work/case-21 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.26344 | 0 | 0 / 0 / 0 |
| fuzz-work/case-26 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.26316 | 0 | 0 / 0 / 0 |
| fuzz-work/case-134 | diverged | default | 1 | body px, py, pz | 0.26198 | 0 | 0 / 0 / 0 |
| fuzz-work/case-1 | diverged | measured DGT | 14 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.258 | 0 | 0 / 0 / 0 |
| measure-constraints/client/articulation-boundary | diverged (partial grid) | measured DGT | 1 | three-bare px, vx, vy, wz, rotation | 0.25615 | 0 | 0 / 0 / 0 |
| fuzz-work/case-157 | diverged | measured DGT | 8 | body px, py, pz | 0.25263 | 0 | 0 / 0 / 0 |
| assemblies/two-compounds-weld | diverged | default | 26 | Tip px | 0.25 | 0.40894 | 0 / 0 / 0 |
| friction/slide-plastic | diverged (partial grid) | default | 1 | Plastic py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.24614 | 0.4949 | 0 / 0 / 0 |
| perf-baseline/client/pile-1000-fall | diverged | default | 120 | top x | 0.24612 | 0.35425 | 0 / 0 / 0 |
| perf-baseline/pile-0010-fall | diverged (partial grid) | default | 119 | top x | 0.24525 | 0.63953 | 0 / 0 / 0 |
| friction/slide-rock | diverged | default | 1 | Plastic py, pz, vx, vy, vz, wx, wz, rotation | 0.23508 | 0.18322 | 0 / 0 / 0 |
| games/putt-replay | diverged | default | 8 | Preview px, py, vy | 0.23447 | 0 | 6 / 0 / 0 |
| perf-baseline/client/pile-0001-fall | diverged | default | 120 | top x | 0.23367 | 0.61134 | 0 / 0 / 0 |
| gravity/quarter-gravity | diverged | default | 5 | Body px, py, pz, vy | 0.23163 | 0.21536 | 0 / 0 / 0 |
| measure-contact/client/slide-grid | diverged | default | 1 | s1_1_1 py, vy, wx, rotation | 0.23068 | 0 | 0 / 0 / 0 |
| fuzz-work/case-19 | diverged | measured DGT | 2 | body wz, rotation | 0.22994 | 0 | 0 / 0 / 0 |
| bounce/ball-on-ball-unequal-radii | diverged | default | 2 | First px | 0.22636 | 0.10227 | 0 / 0 / 0 |
| friction/weights-body-dominant | diverged | default | 1 | Body py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.22618 | 0.25324 | 0 / 0 / 0 |
| friction/weights-floor-zero | diverged | default | 1 | Body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.22273 | 0.010002 | 0 / 0 / 0 |
| drop/block-edge-low | diverged | birth count | 8 | Body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.2209 | 0 | 0 / 0 / 0 |
| friction/spinning-top-slick | diverged | default | 1 | Body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.22013 | 0.054591 | 0 / 0 / 0 |
| fuzz-work/case-176 | diverged | default | 1 | body px, py, pz, wx, wy, wz, rotation | 0.21834 | 0 | 0 / 0 / 0 |
| measure-contact/client/sleep-writes | diverged | default | 1 | box px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.21514 | 0 | 1029 / 0 / 0 |
| fuzz-work/case-145 | diverged | default | 1 | body px, py, pz, vx, vy, vz | 0.21415 | 0 | 0 / 0 / 0 |
| fuzz/rocket-propulsion-77 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.21327 | 0 | 0 / 0 / 0 |
| friction/diagonal-slide | diverged | default | 1 | Lane1 vx, vy, vz, wx, wy, wz, rotation | 0.21247 | 0.34699 | 0 / 0 / 0 |
| measure-constraints/client/chain-start-free | diverged | default | 1 | link001 px, py, vx, vy, wz, rotation | 0.21111 | 0 | 0 / 0 / 0 |
| friction/slide-rubber | diverged | default | 1 | Plastic py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.2103 | 0.012562 | 0 / 0 / 0 |
| characters/staircase | diverged (partial grid) | measured DGT | 1 | root py | 0.20941 | 0 | 1 / 0 / 0 |
| games/balancing-tray | diverged (partial grid) | measured DGT | 4 | top-release event count | 0.20822 | 0 | 2 / 0 / 1 |
| friction/slide-limestone | diverged | birth count | 1 | Plastic py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.20659 | 0 | 0 / 0 / 0 |
| friction/slide-sandstone | diverged | birth count | 1 | Plastic py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.20533 | 0 | 0 / 0 / 0 |
| measure-constraints/client/articulation-cadence | diverged (partial grid) | measured DGT | 1 | level-1-bare px, vx, vy, wz, rotation | 0.20438 | 0 | 0 / 0 / 0 |
| friction/slide-diamondplate | diverged | birth count | 1 | Plastic py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.20438 | 0 | 0 / 0 / 0 |
| drop/truss-flat-low | diverged | default | 1 | Body py, vy | 0.20438 | 0.19416 | 0 / 0 / 0 |
| bounce/custom-partial | diverged | default | 1 | Body py | 0.20438 | 0.8175 | 0 / 0 / 0 |
| drop/cylinder-flat-low | diverged | default | 1 | Body py, vy | 0.20438 | 0.092955 | 0 / 0 / 0 |
| friction/slide-metal | diverged | birth count | 1 | Plastic py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.20417 | 0 | 0 / 0 / 0 |
| friction/weights-equal | diverged (partial grid) | default | 1 | Body py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.2013 | 0.040106 | 0 / 0 / 0 |
| vehicles/banked-sled | diverged (partial grid) | measured DGT | 42 | sled x | 0.20092 | 0 | 0 / 0 / 0 |
| friction/side-push-ice | diverged | default | 1 | Body py, vx, vy, vz, wx, wy, wz, rotation | 0.20073 | 0.20887 | 0 / 0 / 0 |
| events/awake-membership-writes | diverged | default | 0 | creation-phase note | 0.2 | 0 | 111 / 0 / 0 |
| vehicles/ice-raft | diverged (partial grid) | measured DGT | 11 | deck x | 0.19767 | — | 0 / 0 / 0 |
| measure-constraints/chain-start-free | diverged | default | 1 | link001 px, py, vx, vy, wz, rotation | 0.19669 | 0.015166 | 0 / 0 / 0 |
| fuzz-work/case-92 | diverged | default | 1 | body px, py, pz, vx, vy, vz, rotation | 0.19546 | 0 | 0 / 0 / 0 |
| stacking/tower-two | diverged | default | 1 | Layer1 py, vy | 0.19416 | 0.034062 | 0 / 0 / 0 |
| stacking/moderate-ratio | diverged | birth count | 1 | Base px, pz, vx, vy, vz, wx, wy, wz, rotation | 0.19211 | 0 | 0 / 0 / 0 |
| perf-baseline/client/pile-0010-fall | diverged | default | 120 | top x | 0.19103 | 0.70301 | 0 / 0 / 0 |
| machines/lift-and-transfer | diverged | birth count | 133 | shelf event count | 0.1898 | 0 | 1 / 4 / 0 |
| friction/slide-neon | diverged | default | 1 | Plastic py, pz, vx, vy, vz, wx, wz, rotation | 0.18936 | 0.39743 | 0 / 0 / 0 |
| kinematic/conveyor-reverse | diverged (partial grid) | default | 1 | Body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.18748 | 0.24999 | 0 / 0 / 0 |
| measure-contact/sleep-writes | diverged (partial grid) | default | 1 | box px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.1809 | 0.17939 | 1029 / 0 / 0 |
| fuzz-work/case-10 | diverged | default | 1 | body px, py, pz, vx, vz, wx, wy, wz, rotation | 0.18003 | 0 | 0 / 0 / 0 |
| fuzz-work/case-112 | diverged | default | 1 | body px, py, pz, wy, wz, rotation | 0.1788 | 0 | 0 / 0 / 0 |
| fuzz-work/case-192 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wy, wz, rotation | 0.17781 | 0 | 0 / 0 / 0 |
| fuzz-work/case-101 | diverged | measured DGT | 3 | body px, py, pz, vx, vy, vz, wx, wz, rotation | 0.17637 | 0 | 0 / 0 / 0 |
| fuzz-work/case-195 | diverged | default | 1 | body px, py, pz, vy, wx, wy, wz, rotation | 0.17385 | 0 | 0 / 0 / 0 |
| measure-constraints/loaded-winch | diverged (partial grid) | default | 1 | loose.cargo py, vx, vy, vz, wx, wy, wz | 0.17263 | 0.047823 | 0 / 0 / 0 |
| drop/wedge-corner-low | diverged (partial grid) | default | 1 | Body py, vy | 0.17225 | 0.23503 | 0 / 0 / 0 |
| fuzz-work/case-138 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.17064 | 0 | 0 / 0 / 0 |
| sleep/wake-touch | diverged | birth count | 11 | Body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.17028 | 0 | 4 / 0 / 1 |
| drop/cylinder-edge-low | diverged (partial grid) | default | 1 | Body py, vy | 0.16691 | 0.17236 | 0 / 0 / 0 |
| fuzz-work/case-170 | diverged | default | 12 | body px, py, pz, rotation | 0.16656 | 0 | 0 / 0 / 0 |
| drop/ball-flat-low | diverged (partial grid) | default | 2 | Body py, vy | 0.1635 | 0.19003 | 0 / 0 / 0 |
| friction/slide-corrodedmetal | diverged (partial grid) | default | 1 | Plastic py, pz, vx, vy, vz, wx, wz, rotation | 0.16338 | 0.34331 | 0 / 0 / 0 |
| fuzz-work/case-16 | diverged | default | 1 | body px, py, pz, rotation | 0.16074 | 0.046833 | 0 / 0 / 0 |
| machines/passenger-elevator | diverged | default | 215 | root y | 0.16032 | 0.16691 | 1 / 0 / 0 |
| sleep/rest | diverged | default | 1 | Body py, vy | 0.16009 | 0.12603 | 0 / 0 / 0 |
| sleep/wake-gravity | diverged | default | 1 | Body py, vy | 0.16009 | 0.11173 | 0 / 0 / 0 |
| measure-constraints/pivot-loads | diverged (partial grid) | default | 1 | 1-0.01-link-1 vy | 0.15923 | 0.22361 | 0 / 0 / 0 |
| fuzz-work/case-172 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.1569 | — | 0 / 0 / 0 |
| gravity/zero-gravity | diverged | default | 2 | Body px, py, pz | 0.15663 | 0.13574 | 0 / 0 / 0 |
| fuzz-work/case-190 | diverged | default | 1 | body px, py, pz, vx, vy, vz | 0.15492 | 0 | 0 / 0 / 0 |
| fuzz-work/case-73 | diverged | default | 1 | body px, py, pz, vx, vz | 0.15288 | 0 | 0 / 0 / 0 |
| fuzz-work/case-20 | diverged | default | 1 | body px, py, wx, wy, wz, rotation | 0.15207 | 0 | 0 / 0 / 0 |
| events/awake-visual-members | diverged | default | 0 | creation-phase note | 0.15 | 0 | 431 / 0 / 0 |
| events/touch-pair-order | diverged (partial grid) | default | 4 | Moving px | 0.15 | 0.6 | 13 / 0 / 0 |
| measure-constraints/rocket-steering | diverged (partial grid) | default | 9 | timebase px | 0.15 | 0.15 | 89 / 0 / 0 |
| filters/sensor-no-listener | diverged | default | 1 | Body px | 0.14583 | 0.175 | 0 / 0 / 0 |
| filters/sensor-can-touch-off | diverged | default | 1 | Body px | 0.14583 | 0.1625 | 0 / 0 / 0 |
| filters/sensor-watched | diverged | default | 1 | Body px | 0.14583 | 0.1625 | 2 / 0 / 0 |
| limits/overlap-deep | diverged | default | 1 | First px, py, pz, rotation | 0.14537 | 0.13793 | 0 / 0 / 0 |
| fuzz/plane-61 | diverged | measured DGT | 1 | body px, py, pz, rotation | 0.14406 | 0 | 0 / 0 / 0 |
| friction/weights-body-zero | diverged | birth count | 1 | Body py, vy, wx, rotation | 0.14203 | 0 | 0 / 0 / 0 |
| friction/weights-both-zero | diverged | birth count | 1 | Body py, vy, wx, rotation | 0.14203 | 0 | 0 / 0 / 0 |
| games/selective-barrier | diverged | birth count | 2 | filtered px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.14158 | 0 | 5 / 2 / 0 |
| fuzz-work/case-148 | diverged | default | 1 | body py, pz, wx, wy, wz, rotation | 0.14142 | 0 | 0 / 0 / 0 |
| games/knockback-ring | diverged (partial grid) | measured DGT | 11 | bonus x | 0.14114 | 0 | 0 / 0 / 0 |
| fuzz-work/case-131 | diverged | default | 5 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.13941 | 0 | 0 / 0 / 0 |
| measure-constraints/chain-mass-ratio | diverged (partial grid) | default | 1 | equal-tip vy | 0.13461 | 0.1256 | 0 / 0 / 0 |
| games/marble-switchback | diverged (partial grid) | measured DGT | 11 | marble x | 0.13333 | 0 | 2 / 0 / 0 |
| fuzz-work/case-103 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.13264 | 0 | 0 / 0 / 0 |
| fuzz-work/case-3 | diverged | default | 42 | body x | 0.12816 | 0.06503 | 0 / 0 / 0 |
| perf-baseline/client/walk-200 | diverged | default | 1 | state floor | 0.12541 | 0.093999 | 0 / 0 / 0 |
| perf-baseline/walk-200 | diverged | default | 1 | state floor | 0.12541 | 0.0741 | 0 / 0 / 0 |
| events/pair-filter | diverged (partial grid) | default | 11 | GroupsBall px | 0.12463 | 0.225 | 14 / 0 / 0 |
| drop/block-flat-low | diverged | default | 6 | Body px, py, vx, vy, wx, wz | 0.12125 | 0.091969 | 0 / 0 / 0 |
| characters/belt-boarding | diverged (partial grid) | measured DGT | 42 | root x | 0.11774 | 0 | 1 / 0 / 0 |
| drop/cornerwedge-flat-low | diverged (partial grid) | default | 5 | Body py, vy | 0.11678 | 0.0061727 | 0 / 0 / 0 |
| fuzz-work/case-167 | diverged | default | 1 | body px, py, pz, wx, wy, wz, rotation | 0.1165 | 0 | 0 / 0 / 0 |
| measure-humanoid/rig-comparison | diverged | default | 27 | dt event payload | 0.11604 | 0.066667 | 174 / 0 / 0 |
| fuzz-work/case-34 | diverged | default | 1 | body px, py, pz, vz, wy, wz, rotation | 0.11242 | 0 | 0 / 0 / 0 |
| machines/winch-basket | diverged (partial grid) | measured DGT | 42 | basket x | 0.1069 | 0 | 1 / 0 / 0 |
| games/block-extraction | diverged (partial grid) | measured DGT | 4 | released event count | 0.10489 | 0 | 0 / 2 / 0 |
| fuzz-work/case-140 | diverged | measured DGT | 1 | body px, py, pz, wx, wy, wz, rotation | 0.10248 | — | 0 / 0 / 0 |
| fuzz-work/case-0 | diverged | measured DGT | 1 | body px, py, pz, vy, wx, wy, wz, rotation | 0.10208 | 0 | 0 / 0 / 0 |
| movers/loaded-platform | diverged | default | 1 | platform px, pz, vx, vz | 0.10199 | 0.037191 | 0 / 0 / 0 |
| limits/long-cylinder-containment | diverged (partial grid) | default | 1 | Box1 px, py, pz, rotation | 0.10122 | 0.0037239 | 2 / 0 / 0 |
| fuzz-work/case-144 | diverged | default | 1 | body px, pz, wy, rotation | 0.10043 | 0 | 0 / 0 / 0 |
| sleep/wake-velocity | diverged | birth count | 11 | Body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.10022 | 0 | 0 / 0 / 0 |
| fuzz-work/case-107 | diverged | default | 1 | body py, pz, wx, wy, wz, rotation | 0.10019 | 0 | 0 / 0 / 0 |
| measure-contact/recovery-clock | diverged | default | 1 | time px | 0.1 | 0.2 | 59 / 0 / 0 |
| movers/primary-axis-twist | diverged | default | 1 | clock px | 0.1 | 0.05 | 39 / 0 / 0 |
| movers/angular-velocity-limits | diverged | default | 1 | world wx, wy, wz, rotation | 0.1 | 0.11667 | 43 / 0 / 0 |
| measure-contact/client/rebound-threshold | diverged | default | 1 | v3_2 py, vy | 0.0999 | 0.7984 | 0 / 0 / 0 |
| fuzz-work/case-186 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.099392 | 0 | 0 / 0 / 0 |
| measure-humanoid/yaw-cadence | diverged | default | 4 | cruise-90 vz | 0.096506 | 0.12 | 40 / 0 / 0 |
| perf-baseline/client/walk-010 | diverged | default | 180 | first x | 0.090984 | 0.079056 | 0 / 0 / 0 |
| fuzz-work/case-150 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.089851 | 0 | 0 / 0 / 0 |
| perf-baseline/walk-010 | diverged (partial grid) | default | 178 | first x | 0.085281 | 0.066722 | 0 / 0 / 0 |
| perf-baseline/client/walk-050 | diverged | default | 180 | first x | 0.084291 | 0.075981 | 0 / 0 / 0 |
| perf-baseline/walk-050 | diverged (partial grid) | default | 179 | first x | 0.084043 | 0.081527 | 0 / 0 / 0 |
| fuzz-work/case-188 | diverged | default | 1 | body px, py, pz, vx, vy, vz | 0.082515 | 0 | 0 / 0 / 0 |
| fuzz-work/case-33 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.078815 | 0 | 0 / 0 / 0 |
| fuzz-work/case-149 | diverged | default | 1 | body px, py, pz, vx, vy, vz | 0.078532 | 0 | 0 / 0 / 0 |
| core-review/world-roots-server | diverged (partial grid) | default | 1 | Workspace px, py, vy | 0.073221 | 0.096947 | 0 / 0 / 0 |
| fuzz-work/case-151 | diverged | default | 1 | body px, py, pz, vy, vz, wx, wy, wz, rotation | 0.072456 | 0.12322 | 0 / 0 / 0 |
| measure-humanoid/slope-seam-samples | diverged (partial grid) | measured DGT | 0 | belt-straight pz, vz | 0.071123 | — | 74 / 0 / 0 |
| fuzz-work/case-111 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.066846 | 0 | 0 / 0 / 0 |
| vehicles/garage-rollers | diverged | default | 1 | Roller1 vy | 0.065804 | 0 | 2 / 0 / 2 |
| friction/spin-footprints | diverged | default | 1 | Ball py, vy | 0.064918 | 0.0007793 | 0 / 0 / 0 |
| sleep/welded-awake-count | diverged | measured DGT | 63 | before note | 0.062508 | 0 | 0 / 0 / 0 |
| fuzz-work/case-99 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.061165 | 0 | 0 / 0 / 0 |
| fuzz-work/case-139 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.061016 | — | 0 / 0 / 0 |
| games/platform-course | diverged (partial grid) | measured DGT | 42 | root x | 0.057227 | 0 | 1 / 0 / 0 |
| fuzz-work/case-116 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.054882 | 0 | 0 / 0 / 0 |
| kinematic/conveyor-forward | diverged (partial grid) | default | 1 | Body px, pz, vx, vy, vz, wx, wy, wz, rotation | 0.054519 | 0.27087 | 0 / 0 / 0 |
| fuzz-work/case-35 | diverged | default | 1 | body wx, wy, wz, rotation | 0.051851 | 0 | 0 / 0 / 0 |
| fuzz-work/case-12 | diverged | measured DGT | 1 | body px, py, pz, rotation | 0.051784 | 0 | 0 / 0 / 0 |
| fuzz-work/case-127 | diverged | default | 1 | body px, py, pz, vy, wx, wy, wz, rotation | 0.050853 | 0 | 0 / 0 / 0 |
| machines/belt-to-bin | diverged (partial grid) | measured DGT | 42 | tail x | 0.050395 | 0 | 0 / 0 / 0 |
| games/mini-golf-bank | diverged (partial grid) | measured DGT | 11 | ball x | 0.049863 | 0 | 0 / 0 / 0 |
| fuzz-work/case-64 | diverged | default | 1 | body px, py, pz, vx, vy, vz | 0.046832 | 0 | 0 / 0 / 0 |
| machines/rotor-pendulum | diverged (partial grid) | measured DGT | 11 | bob x | 0.045156 | 0 | 0 / 0 / 0 |
| fuzz-work/case-118 | diverged | measured DGT | 4 | body py, pz, vy, vz, wx, rotation | 0.0451 | — | 0 / 0 / 0 |
| kinematic/sidewall-push | diverged (partial grid) | default | 1 | Body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.045004 | 0.090757 | 0 / 0 / 0 |
| measure-constraints/chain-start-collidable | diverged | default | 1 | link001 py, vx, rotation | 0.044848 | 0.029125 | 0 / 0 / 0 |
| fuzz-work/case-106 | diverged | default | 1 | body px, py, pz, vx, vy, wx, wy, wz, rotation | 0.044715 | 0 | 0 / 0 / 0 |
| fuzz-work/case-86 | diverged | measured DGT | 1 | body py | 0.043969 | 0 | 5 / 0 / 0 |
| measure-humanoid/standing-onset | diverged | default | 33 | r6-4 vy | 0.041554 | 0.27401 | 203 / 0 / 0 |
| movers/attachment-axes | diverged | default | 1 | WorldLine pz, vz, wx, rotation | 0.041311 | 0.041248 | 0 / 0 / 0 |
| vehicles/guideway-shuttle | diverged (partial grid) | measured DGT | 3 | deck-contact event count | 0.038562 | 0 | 2 / 1 / 0 |
| characters/slope-summit | diverged (partial grid) | measured DGT | 1 | root py | 0.037147 | 0 | 3 / 1 / 0 |
| fuzz-work/case-184 | diverged | default | 1 | body px, py, pz, vx, vy, wx, wy, wz, rotation | 0.036728 | 0 | 0 / 0 / 0 |
| characters/ledge-to-floor | diverged (partial grid) | measured DGT | 1 | root py | 0.035015 | 0 | 1 / 0 / 0 |
| characters/r15-corner-walk | diverged (partial grid) | measured DGT | 1 | root py | 0.035006 | 0 | 1 / 0 / 0 |
| games/obstacle-lane | diverged (partial grid) | measured DGT | 11 | leader y | 0.034774 | 0 | 1 / 0 / 0 |
| fuzz-work/case-85 | diverged | default | 1 | body py, vy | 0.033335 | 0.033333 | 1 / 0 / 0 |
| events/touch-sleep | diverged | default | 1 | Ball vy | 0.033128 | 0.20012 | 7 / 0 / 0 |
| fuzz-work/case-110 | diverged | default | 1 | body px, py, pz, vx, vy, vz | 0.033079 | 0 | 0 / 0 / 0 |
| fuzz-work/case-135 | diverged | default | 1 | body py, vy, wy, rotation | 0.032497 | 0 | 0 / 0 / 0 |
| fuzz-work/case-100 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.030675 | — | 0 / 0 / 0 |
| characters/r6-corner-walk | diverged (partial grid) | measured DGT | 1 | root py | 0.030119 | 0 | 1 / 0 / 0 |
| fuzz-work/case-47 | diverged | measured DGT | 1 | body py, vy | 0.030093 | 0 | 3 / 0 / 0 |
| measure-contact/sleep-speeds | diverged | default | 1 | speed1_1 py, vy, wx, rotation | 0.03001 | 0.033333 | 239 / 0 / 0 |
| fuzz-work/case-161 | diverged | measured DGT | 1 | body py | 0.029998 | — | 4 / 0 / 0 |
| characters/box-jump | diverged (partial grid) | measured DGT | 1 | root py | 0.029887 | 0 | 3 / 0 / 0 |
| measure-humanoid/client/yaw-cadence | diverged | default | 3 | cruise-90 pz | 0.029185 | 0 | 40 / 0 / 0 |
| machines/spring-chain | diverged | default | 1 | Link1 py, vy | 0.028024 | 0.028148 | 0 / 0 / 0 |
| fuzz-work/case-46 | diverged | measured DGT | 1 | body py | 0.027534 | 0 | 1 / 0 / 0 |
| fuzz-work/case-125 | diverged | measured DGT | 1 | body py | 0.027157 | 0 | 5 / 0 / 0 |
| fuzz-work/case-185 | diverged | measured DGT | 2 | body px, py, pz, wx, wy, wz, rotation | 0.026298 | 0 | 0 / 0 / 0 |
| fuzz-work/case-8 | diverged | measured DGT | 1 | body py | 0.026177 | 0 | 3 / 0 / 0 |
| kinematic/cframe-platform-horizontal | diverged (partial grid) | default | 1 | Body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.026 | 0.0325 | 0 / 0 / 0 |
| bounce/one-stud-boundary | diverged | default | 1 | Ball1_2 py | 0.02495 | 0.02495 | 0 / 0 / 0 |
| characters/pressure-push | diverged (partial grid) | measured DGT | 42 | root x | 0.024621 | 0 | 17 / 0 / 0 |
| fuzz-work/case-164 | diverged | measured DGT | 1 | body py | 0.024409 | 0 | 3 / 0 / 0 |
| fuzz-work/case-142 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.023297 | 0 | 0 / 0 / 0 |
| fuzz-work/case-163 | diverged | measured DGT | 1 | body py | 0.023097 | 0 | 1 / 0 / 0 |
| characters/tethered-prop-preview | diverged | default | 14 | arm rotation | 0.021681 | 0 | 2 / 0 / 0 |
| fuzz-work/case-124 | diverged | measured DGT | 1 | body py | 0.020341 | 0 | 1 / 0 / 0 |
| characters/ferry-passenger | diverged (partial grid) | measured DGT | 1 | root py, vy | 0.019026 | 0 | 1 / 0 / 0 |
| fuzz-work/case-6 | diverged | measured DGT | 1 | body wx, wy, wz, rotation | 0.018332 | 0 | 0 / 0 / 0 |
| limits/containment-nearest-face | diverged (partial grid) | default | 1 | Left px, py, pz, rotation | 0.018316 | 0.069823 | 0 / 0 / 0 |
| machines/bridge-load-release | diverged (partial grid) | measured DGT | 11 | outside-parcel x | 0.018184 | 0 | 0 / 0 / 0 |
| fuzz-work/case-53 | diverged | default | 2 | body px | 0.016667 | 0 | 0 / 0 / 0 |
| bounce/low-speed-cutoff | diverged | default | 1 | Ball1 py, vy | 0.016634 | 0.0499 | 0 / 0 / 0 |
| games/late-entry-bell | diverged | default | 58 | token px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.016574 | 0 | 10 / 0 / 0 |
| kinematic/cframe-platform-vertical | diverged | default | 1 | Body px, pz, vx, vy, vz, wx, wy, wz, rotation | 0.015895 | 0.035883 | 0 / 0 / 0 |
| events/point-frame | diverged | default | 1 | Body1 px, py, pz, wx, wy, wz, rotation | 0.01559 | 0 | 0 / 0 / 0 |
| events/point-velocity | diverged | default | 0 | Tip2-legacy note | 0.01559 | 0 | 0 / 0 / 0 |
| measure-contact/client/rebound-grid | diverged | default | 4 | e1_1_1 py, vy | 0.013868 | 0.4 | 0 / 0 / 0 |
| fuzz-work/case-128 | diverged | measured DGT | 1 | body px, py, pz, wx, wy, wz, rotation | 0.013854 | — | 0 / 0 / 0 |
| movers/legacy-angular-gains | diverged | measured DGT | 1 | default wx, rotation | 0.012945 | 0 | 57 / 0 / 0 |
| measure-contact/awake-count | diverged (partial grid) | default | 3 | root py | 0.012501 | 0.05 | 89 / 0 / 0 |
| fuzz-work/case-30 | diverged | default | 1 | body px, pz, vx, vz, wx, wy, wz, rotation | 0.012072 | 0 | 0 / 0 / 0 |
| bounce/custom-inelastic | diverged (partial grid) | default | 21 | Body py, vy | 0.011975 | 0.83453 | 0 / 0 / 0 |
| fuzz-work/case-152 | diverged | measured DGT | 3 | body rotation | 0.0118 | — | 0 / 0 / 0 |
| limits/thick-wall-speed-inversion | diverged | default | 1 | Cube1_2 rotation | 0.010809 | 0.00041508 | 0 / 0 / 0 |
| fuzz-work/case-67 | diverged | default | 1 | body px, py, vx, vy | 0.010715 | 0 | 0 / 0 / 0 |
| fuzz-work/case-7 | diverged | measured DGT | 1 | body py, vy | 0.010531 | 0 | 1 / 0 / 0 |
| movers/look-at-goal | diverged (partial grid) | default | 1 | frameThenLook px, pz, vx, vz, wx, wy, rotation | 0.010294 | 0.011221 | 0 / 0 / 0 |
| friction/breakaway-one-percent | diverged (partial grid) | default | 1 | Lane1 px, py, vx, vy, vz, wx, wy, wz, rotation | 0.0095133 | 0.0099656 | 0 / 0 / 0 |
| limits/overlap-coincident | diverged (partial grid) | default | 51 | First x | 0.0093625 | 0.012733 | 0 / 0 / 0 |
| measure-contact/client/sleep-free | diverged | default | 3 | offMove2 px | 0.0083335 | 0 | 209 / 0 / 0 |
| measure-contact/sleep-free | diverged | default | 2 | awake event payload | 0.0083335 | 0.0125 | 209 / 0 / 0 |
| fuzz-work/case-75 | diverged | measured DGT | 1 | body py, vy | 0.0078663 | 0 | 0 / 0 / 0 |
| fuzz-work/case-87 | diverged | measured DGT | 1 | body px, py, pz, vx, wx, wy, wz, rotation | 0.007663 | 0 | 1 / 0 / 0 |
| limits/overlap-tolerance | diverged (partial grid) | default | 1 | Depth2 py | 0.0072647 | 0.00072513 | 0 / 0 / 0 |
| measure-contact/client/sleep-speeds | diverged | default | 1 | speed1_1 py, vy, wx, rotation | 0.0065044 | 0 | 239 / 0 / 0 |
| perf/pile-1000-resting | diverged (partial grid) | default | 1 | Box1 px, vx, vy, wz | 0.0061369 | 0.0023926 | 0 / 0 / 0 |
| events/explosion-joints | diverged | default | 5 | NoneA1 wx | 0.006027 | 0.006027 | 20 / 0 / 0 |
| fuzz/touch-45 | diverged | measured DGT | 1 | body px, py, pz, rotation | 0.0056686 | 0 | 1 / 0 / 0 |
| fuzz-work/case-105 | diverged | measured DGT | 9 | body py | 0.0049992 | — | 0 / 0 / 0 |
| events/explosion-shapes | diverged | default | 4 | Diagonal wx, wy, wz, rotation | 0.0048627 | 0.014588 | 9 / 0 / 0 |
| movers/reaction-offsets | diverged | default | 1 | position.center.driven px, py, vx, vy | 0.0046846 | 0.0032709 | 0 / 0 / 0 |
| fuzz/block-contact-197 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.0042957 | 0 | 0 / 0 / 0 |
| movers/rocket-loaded-roll | diverged | default | 3 | roll rotation | 0.0041651 | 0.0060983 | 2 / 0 / 0 |
| stacking/light-on-heavy | diverged | birth count | 1 | Base px, pz, vx, vy, vz, wx, wy, wz, rotation | 0.0041519 | 0 | 0 / 0 / 0 |
| events/explosion-assemblies | diverged | default | 4 | AngledA vz, wy | 0.0039155 | 0.0039155 | 12 / 0 / 0 |
| limits/spawn-inside-wall | diverged (partial grid) | default | 14 | Body py, pz, rotation | 0.0030587 | 0.0029444 | 0 / 0 / 0 |
| fuzz-work/case-183 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.0029018 | 0 | 0 / 0 / 0 |
| fuzz-work/case-165 | diverged | measured DGT | 2 | body px, py, wx, wy, wz, rotation | 0.0028966 | — | 4 / 0 / 0 |
| sleep/drift-threshold-pair | diverged (partial grid) | default | 1 | Lane1 py, vy, wx, rotation | 0.0028546 | 0.0013709 | 0 / 0 / 0 |
| fuzz-work/case-44 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.0019304 | 0 | 2 / 0 / 0 |
| measure-contact/client/sleep-gravity | diverged | default | 1 | grounded px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.0016667 | 0 | 209 / 0 / 0 |
| measure-contact/sleep-gravity | diverged | default | 1 | grounded px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.0016667 | 0 | 209 / 0 / 0 |
| bounce/weights-body-zero | diverged | birth count | 35 | Body vy | 0.0016283 | 0 | 0 / 0 / 0 |
| measure-contact/client/overlap | diverged | default | 1 | d1_11 py | 0.0011083 | 0.0099043 | 0 / 0 / 0 |
| measure-contact/client/recovery-clock | diverged | default | 15 | depth6 py | 0.0010817 | 0.3 | 59 / 0 / 0 |
| fuzz-work/case-95 | diverged | default | 1 | body px, pz, vx, vy, vz, wx, wy, wz, rotation | 0.00091479 | 0 | 0 / 0 / 0 |
| fuzz-work/case-25 | diverged | default | 1 | body px, pz, vx, vy, vz | 0.00087981 | 0 | 0 / 0 / 0 |
| bounce/first-impact-and-rest | diverged | birth count | 13 | Ball1 vy | 0.0007748 | 0 | 12 / 2 / 0 |
| perf-baseline/client/pile-0001-asleep | diverged (partial grid) | measured DGT | 42 | top x | 0.00073095 | 0 | 0 / 0 / 0 |
| perf-baseline/pile-0001-asleep | diverged (partial grid) | measured DGT | 42 | top x | 0.00073095 | 0 | 0 / 0 / 0 |
| measure-contact/overlap | diverged (partial grid) | default | 1 | d1_11 py | 0.00067317 | 0.0014181 | 0 / 0 / 0 |
| machines/marble-release-line | diverged (partial grid) | measured DGT | 11 | last-tile x | 0.0006165 | 0 | 0 / 0 / 0 |
| fuzz-work/case-56 | diverged | default | 1 | body px, vx | 0.00059524 | 0 | 0 / 0 / 0 |
| fuzz/linear-velocity-67 | diverged | measured DGT | 1 | body px, vx | 0.0004765 | 0 | 0 / 0 / 0 |
| fuzz/body-velocity-73 | diverged | measured DGT | 1 | body pz, vz | 0.00047648 | 0 | 0 / 0 / 0 |
| sleep/cosmetic-and-density-writes | diverged (partial grid) | default | 1 | Body px, pz, vx, vy, vz, wx, wy, wz, rotation | 0.00041332 | 0.00086885 | 0 / 0 / 0 |
| games/domino-fork | diverged (partial grid) | measured DGT | 11 | starter x | 0.000407 | 0 | 1 / 0 / 0 |
| measure-contact/supported-restitution | diverged (partial grid) | measured DGT | 1 | tile-resting-15-0-write px, py, vx, vy, vz, wx, wy, wz, rotation | 0.00038747 | 0 | 0 / 0 / 0 |
| games/domino-lane | diverged (partial grid) | measured DGT | 11 | starter x | 0.00038599 | 0 | 1 / 0 / 0 |
| machines/toothed-wheels | diverged | birth count | 103 | tooth-contact event count | 0.00014738 | 0 | 1 / 1 / 0 |
| fuzz-work/case-41 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.00010396 | 0 | 0 / 0 / 0 |
| fuzz-work/case-9 | diverged | measured DGT | 5 | body px, pz, wx, wy, wz, rotation | 0.00010365 | 0 | 1 / 0 / 0 |
| machines/reciprocating-pusher | diverged (partial grid) | measured DGT | 11 | first-parcel x | 0.000066788 | 0 | 0 / 0 / 0 |
| fuzz-work/case-40 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.000058177 | 0 | 0 / 0 / 0 |
| fuzz/ball-socket-constraint-52 | diverged | measured DGT | 1 | body px, pz, rotation | 0.000050301 | 0 | 0 / 0 / 0 |
| fuzz/hinge-constraint-51 | diverged | measured DGT | 1 | body px, rotation | 0.000036239 | 0 | 0 / 0 / 0 |
| measure-contact/client/sleep-joints | diverged | default | 3 | door vy, wz | 0.00002956 | 0 | 209 / 0 / 0 |
| measure-contact/sleep-joints | diverged (partial grid) | default | 3 | door vy | 0.00002956 | 0.0000030975 | 209 / 0 / 0 |
| fuzz-work/case-196 | diverged | measured DGT | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.000028395 | 0 | 0 / 0 / 0 |
| fuzz/universal-constraint-55 | diverged | measured DGT | 1 | body px, rotation | 0.000028017 | 0 | 0 / 0 / 0 |
| fuzz-work/case-197 | diverged | default | 1 | body px, py, pz, vx, vy, vz, wx, wy, wz, rotation | 0.000027433 | 5.0442e-7 | 0 / 0 / 0 |
| measure-humanoid/client/standing-onset | diverged | default | 32 | r6-4 vy | 0.0000267 | 0 | 203 / 0 / 0 |
| mesh-measured/spin-fields-b | diverged | default | 1 | file/tetra-migrated/1/1 wx | 0.000017189 | 0 | 0 / 0 / 0 |
| limits/overlap-shallow | diverged (partial grid) | default | 1 | First px, rotation | 0.000017047 | 0 | 0 / 0 / 0 |
| mesh-measured/spin-editable | diverged | default | 1 | editable/Box/1/1 wx | 0.000012166 | 0 | 0 / 0 / 0 |
| mesh-measured/spin-stored-unions | diverged | default | 1 | file/saved-union-Box/1/1 wx | 0.000012166 | 0 | 0 / 0 / 0 |
| mesh-measured/spin-union | diverged | default | 1 | union/Box/1/1 wx | 0.000012166 | 0 | 0 / 0 / 0 |
| mesh-measured/spin-fields-a | diverged | default | 1 | file/tetra-absent/1/1 wx | 0.000011557 | 0 | 0 / 0 / 0 |
| mesh-measured/spin-saved | diverged | default | 1 | file/shape-one-Hull/1/1 wx | 0.000010748 | 0 | 0 / 0 / 0 |
| mesh-measured/spin-other | diverged | default | 1 | applied/file-tetra/1/1 wx, wy, wz, rotation | 0.000010288 | 0 | 0 / 0 / 0 |
| fuzz-work/case-89 | diverged | measured DGT | 1 | body wx, wy, wz, rotation | 0.0000044059 | 0 | 0 / 0 / 0 |
| fuzz-work/case-147 | diverged | measured DGT | 7 | body vy, vz | 0.0000026785 | — | 0 / 0 / 0 |
| fuzz-work/case-23 | diverged | measured DGT | 10 | body px | 0.0000015962 | 0 | 0 / 0 / 0 |
| fuzz/block-contact-40 | diverged | measured DGT | 1 | body vx, vy, vz, wx, wy, wz, rotation | 0.00000137 | 0 | 0 / 0 / 0 |
| fuzz-work/case-189 | diverged | measured DGT | 1 | body rotation | 1.19e-7 | 0 | 0 / 0 / 0 |
| fuzz-work/case-78 | diverged | measured DGT | 4 | body wy | 1.19e-7 | 0 | 0 / 0 / 0 |
| fuzz-work/case-126 | diverged | measured DGT | 1 | body wx | 5.379e-8 | — | 2 / 0 / 0 |
| events/explosion-entry | diverged (partial grid) | default | 165 | Ancestor-parent event interval (seconds) | 0 | 0 | 17 / 0 / 0 |
| events/explosion-negative | diverged (partial grid) | default | 4 | -6080-occupancy note count | 0 | 0 | 6 / 0 / 0 |
| events/explosion-terrain | diverged | default | 0 | NoCraters500000-initial note | 0 | 0 | 0 / 0 / 0 |
| events/fall-assembly-root | diverged | default | 27 | DrivenActiveA-at-parent note count | 0 | 0 | 32 / 0 / 0 |
| events/fall-visual-members | diverged | default | 27 | DrivenRoot-post note | 0 | 0 | 16 / 0 / 0 |
| events/removal-phase | diverged (partial grid) | default | 27 | Moving-post note | 0 | 0 | 6 / 0 / 0 |
| fuzz-work/case-104 | diverged | default | 31 | body wy, wz | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-113 | diverged | default | 31 | body wx, wz | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-146 | diverged | measured DGT | 1 | body rotation | 0 | — | 0 / 0 / 0 |
| fuzz-work/case-154 | diverged | default | 1 | body wx, wy, wz, rotation | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-193 | diverged | measured DGT | 1 | body wx, wy, wz, rotation | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-29 | diverged | measured DGT | 1 | body wx, wy, wz, rotation | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-31 | diverged | default | 1 | body wx, wy, wz, rotation | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-37 | diverged | default | 1 | body wx, wy, wz, rotation | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-45 | diverged | measured DGT | 1 | body rotation | 0 | 0 | 1 / 0 / 0 |
| fuzz-work/case-65 | diverged | default | 1 | body wx, wy, wz, rotation | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-68 | diverged | measured DGT | 1 | body wx, wy, wz, rotation | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-70 | diverged | measured DGT | 1 | body wx, wy, wz, rotation | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-74 | diverged | default | 1 | body wx, wy, rotation | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-76 | diverged | default | 1 | body wx, wy, rotation | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-98 | diverged | measured DGT | 3 | body wy | 0 | 0 | 0 / 0 / 0 |
| fuzz/body-angular-velocity-74 | diverged | measured DGT | 1 | body wx, rotation | 0 | 0 | 0 / 0 / 0 |
| fuzz/body-gyro-76 | diverged | measured DGT | 1 | body wx, rotation | 0 | 0 | 0 / 0 / 0 |
| machines/torsion-paddle | diverged | default | 1 | paddle wx, rotation | 0 | 0 | 0 / 0 / 0 |
| measure-constraints/articulation-frames | diverged | default | 1 | parallel wx, wy, wz, rotation | 0 | 0 | 0 / 0 / 0 |
| measure-contact/client/free-spin-40 | diverged (partial grid) | measured DGT | 1 | Impulsed wy, rotation | 0 | 0 | 11 / 0 / 0 |
| measure-humanoid/dead-passive-feet | diverged (partial grid) | measured DGT | 5 | forward-passive-once vy | 0 | 0 | 15 / 0 / 0 |
| mesh-measured/spin-sheet | diverged | default | 1 | flat/Default/1/1 wx, rotation | 0 | 0 | 0 / 0 / 0 |
| mesh-measured/spin-stored-sheets | diverged | default | 1 | file/saved-sheet-Box/1/1 wx, rotation | 0 | 0 | 0 / 0 / 0 |
| movers/torque-start | diverged | default | 2 | free.default.compound rotation | 0 | 0 | 7 / 0 / 0 |
| seed/spinning-cube | diverged | default | 5 | Cube rotation | 0 | 0 | 0 / 0 / 0 |
| measure-humanoid/awake-welded-members | diverged | default | 1 | awake note | — | — | 724 / 0 / 0 |
| measure-humanoid/client/awake-welded-members | diverged | default | 1 | awake note | — | — | 724 / 0 / 0 |
| measure-humanoid/client/collision-mask-phases | diverged | default | 1 | r6-authored-mask note | — | — | 72 / 0 / 0 |
| measure-humanoid/client/hip-root-anchor | diverged | default | 6 | left-only-left-low-height-height note | — | — | 0 / 0 / 0 |
| measure-humanoid/client/leg-correction | diverged | default | 6 | motor-all-short-RightUpperLeg note | — | — | 0 / 0 / 0 |
| measure-humanoid/client/step-dimensions | diverged | default | 48 | r6-base-1-trial note | — | — | 0 / 0 / 0 |
| measure-humanoid/client/yaw-switch | diverged | default | 8 | left-481 note | — | — | 47 / 0 / 0 |
| measure-humanoid/collision-mask-phases | diverged (partial grid) | default | 1 | r6-rest-mask note | — | — | 72 / 0 / 0 |
| measure-humanoid/floor-pad-scan | diverged (partial grid) | default | 12 | dt event payload | — | — | 198 / 0 / 0 |
| measure-humanoid/hip-root-anchor | diverged (partial grid) | default | 6 | left-only-left-low-height-height note | — | — | 0 / 0 / 0 |
| measure-humanoid/ragdoll-threshold | diverged (partial grid) | default | 2 | dt event payload | — | — | 163 / 0 / 2 |
| measure-humanoid/reach-dimensions | diverged (partial grid) | default | 11 | r6-base-acquire-bracket note | — | — | 0 / 0 / 0 |
| measure-humanoid/scaling-metadata | diverged (partial grid) | default | 5 | rebuilt-summary note | — | — | 0 / 0 / 0 |
| measure-humanoid/state-requests | diverged (partial grid) | default | 8 | FallingDown-Ragdoll-then note | — | — | 142 / 0 / 0 |
| measure-humanoid/step-dimensions | diverged (partial grid) | default | 48 | r6-base-1-trial note | — | — | 0 / 0 / 0 |
| measure-humanoid/support-limits | diverged (partial grid) | default | 1 | dt event payload | — | — | 74 / 0 / 0 |
| measure-humanoid/yaw-dwell | diverged (partial grid) | default | 1 | attitude event payload | — | — | 36 / 1 / 0 |
| measure-humanoid/yaw-switch | diverged (partial grid) | default | 8 | left-481 note | — | — | 47 / 0 / 0 |
| mesh-measured/flat-bounds | diverged | default | 2 | 1/Box note | — | — | 0 / 0 / 0 |
| mesh-measured/open-triangles | diverged | default | 2 | 1/Box note | — | — | 0 / 0 / 0 |
| mesh-measured/origins-and-sheets | diverged | default | 3 | row note | — | — | 0 / 0 / 0 |
| mesh-measured/partial-query-lifetime | diverged | default | 4 | row note | — | — | 0 / 0 / 0 |
| mesh-measured/read-center-bounds | diverged | default | 2 | row note | — | — | 0 / 0 / 0 |
| mesh-measured/read-editable | diverged | default | 2 | row note | — | — | 0 / 0 / 0 |
| mesh-measured/read-fields-a | diverged | default | 2 | row note | — | — | 0 / 0 / 0 |
| mesh-measured/read-fields-b | diverged | default | 2 | row note | — | — | 0 / 0 / 0 |
| mesh-measured/read-other | diverged | default | 2 | row note | — | — | 0 / 0 / 0 |
| mesh-measured/read-partial | diverged | default | 2 | row note | — | — | 0 / 0 / 0 |
| mesh-measured/read-saved | diverged | default | 2 | row note | — | — | 0 / 0 / 0 |
| mesh-measured/read-sheet | diverged | default | 2 | row note | — | — | 0 / 0 / 0 |
| mesh-measured/read-stored-sheets | diverged | default | 2 | row note | — | — | 0 / 0 / 0 |
| mesh-measured/read-stored-unions | diverged | default | 2 | row note | — | — | 0 / 0 / 0 |
| mesh-measured/read-union | diverged | default | 2 | row note | — | — | 0 / 0 / 0 |
| mesh-measured/zero-basis | diverged | default | 0 | row note | — | — | 0 / 0 / 0 |
| mesh-measured/zero-initial-size | diverged | default | 45 | row note | — | — | 0 / 0 / 0 |
| movers/rocket-zero-budgets | diverged (partial grid) | default | 3 | zeroThrustMoving.parent event interval (seconds) | — | — | 4 / 0 / 0 |
| events/fall-height | incomplete (partial grid) | default | — | — | 0.25 | 0.75 | 10 / 0 / 0 |
| events/explosion-bounds | incomplete (partial grid) | default | — | — | 0 | 0 | 6 / 0 / 0 |
| events/explosion-crater | incomplete (partial grid) | default | — | — | 0 | 0 | 0 / 0 / 0 |
| events/explosion-range | incomplete (partial grid) | default | — | — | 0 | 0 | 19 / 0 / 0 |
| events/inertia | incomplete (partial grid) | default | — | — | 0 | 0 | 0 / 0 / 0 |
| events/invalid-publication | incomplete (partial grid) | default | — | — | 0 | 0 | 6 / 0 / 0 |
| events/touch-interest | incomplete (partial grid) | default | — | — | 0 | 0 | 2 / 0 / 0 |
| events/touch-lifecycle | incomplete (partial grid) | default | — | — | 0 | 0 | 0 / 0 / 0 |
| events/touch-query | incomplete (partial grid) | default | — | — | 0 | 0 | 0 / 0 / 0 |
| events/touch-solids | incomplete (partial grid) | default | — | — | 0 | 0 | 0 / 0 / 0 |
| games/drop-through-gates | incomplete (partial grid) | measured DGT | — | — | 0 | 0 | 2 / 0 / 0 |
| measure-constraints/attachment-reads | incomplete (partial grid) | default | — | — | 0 | 0 | 0 / 0 / 0 |
| measure-constraints/joint-coordinate-reads | incomplete (partial grid) | default | — | — | 0 | 0 | 0 / 0 / 0 |
| measure-humanoid/climb-attach-range | incomplete (partial grid) | measured DGT | — | — | 0 | 0 | 7 / 0 / 0 |
| measure-humanoid/climbing-gap-height | incomplete (partial grid) | measured DGT | — | — | 0 | — | 70 / 0 / 0 |
| measure-humanoid/freefall-corners | incomplete (partial grid) | measured DGT | — | — | 0 | — | 12 / 0 / 0 |
| measure-humanoid/slope-seam-dimensions | incomplete (partial grid) | measured DGT | — | — | 0 | 0 | 7 / 0 / 0 |
| measure-humanoid/idle-cost | incomplete (partial grid) | default | — | — | — | — | 0 / 0 / 0 |
| measure-humanoid/leg-correction | incomplete (partial grid) | default | — | — | — | — | 0 / 0 / 0 |
| measure-humanoid/scaling-joint-owner | incomplete (partial grid) | default | — | — | — | — | 0 / 0 / 0 |
| measure-humanoid/walking-cost | incomplete (partial grid) | measured DGT | — | — | — | — | 0 / 0 / 0 |
| movers/rocket-terminal-step | incomplete (partial grid) | default | — | — | — | — | 6 / 0 / 0 |
| events/explosion-extent | within-spread | default | — | — | 0 | 0 | 8 / 0 / 0 |
| events/invalid-writes | within-spread | default | — | — | 0 | 0 | 12 / 0 / 0 |
| events/touch-linked | within-spread | default | — | — | 0 | 0 | 3 / 0 / 0 |
| events/touch-mute | within-spread | default | — | — | 0 | 0 | 4 / 0 / 0 |
| limits/wall-thin-extreme | exact | default | — | — | 0.0000122 | 0.0000122 | 0 / 0 / 0 |
| fuzz-work/case-122 | exact | measured DGT | — | — | 0.0000039 | 0 | 2 / 0 / 0 |
| fuzz-work/case-123 | exact | measured DGT | — | — | 0.000002 | — | 0 / 0 / 0 |
| measure-contact/client/awake-count | exact | default | — | — | 0.000001 | 0 | 89 / 0 / 0 |
| limits/wall-thin-fast | exact | default | — | — | 5e-7 | 0.00002275 | 0 / 0 / 0 |
| fuzz-work/case-60 | exact | default | — | — | 4.8e-7 | 0 | 0 / 0 / 0 |
| fuzz-work/case-61 | exact | default | — | — | 4.8e-7 | 0 | 0 / 0 / 0 |
| fuzz-work/case-72 | exact | measured DGT | — | — | 3.8464e-9 | 0 | 0 / 0 / 0 |
| fuzz-work/case-48 | exact | measured DGT | — | — | 3.7e-9 | 0 | 1 / 0 / 0 |
| fuzz/body-thrust-72 | exact | measured DGT | — | — | 2.8e-14 | 0 | 0 / 0 / 0 |
| core-review/world-roots-client | exact | default | — | — | 0 | 0 | 0 / 0 / 0 |
| events/explosion-contact-shapes | exact | default | — | — | 0 | 0 | 7 / 0 / 0 |
| events/explosion-filters | exact | default | — | — | 0 | 0 | 4 / 0 / 0 |
| events/explosion-lifetime | exact | default | — | — | 0 | 0 | 8 / 0 / 0 |
| events/part-methods | exact | default | — | — | 0 | 0 | 0 / 0 / 0 |
| events/touch-teleport | exact | default | — | — | 0 | 0 | 5 / 0 / 0 |
| filters/anchored-touch-tangency | exact | birth count | — | — | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-102 | exact | default | — | — | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-141 | exact | measured DGT | — | — | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-24 | exact | default | — | — | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-49 | exact | default | — | — | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-50 | exact | measured DGT | — | — | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-57 | exact | measured DGT | — | — | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-59 | exact | default | — | — | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-62 | exact | measured DGT | — | — | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-63 | exact | default | — | — | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-66 | exact | measured DGT | — | — | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-71 | exact | measured DGT | — | — | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-77 | exact | measured DGT | — | — | 0 | 0 | 0 / 0 / 0 |
| fuzz-work/case-96 | exact | measured DGT | — | — | 0 | 0 | 0 / 0 / 0 |
| fuzz/angular-velocity-68 | exact | measured DGT | — | — | 0 | 0 | 0 / 0 / 0 |
| fuzz/line-force-66 | exact | measured DGT | — | — | 0 | 0 | 0 / 0 / 0 |
| fuzz/torque-65 | exact | measured DGT | — | — | 0 | 0 | 0 / 0 / 0 |
| fuzz/vector-force-64 | exact | measured DGT | — | — | 0 | 0 | 0 / 0 / 0 |
| movers/rocket-signal-phase | exact | measured DGT | — | — | 0 | 0 | 8 / 0 / 0 |
| measure-humanoid/client/hip-levels | exact | default | — | — | — | — | 0 / 0 / 0 |
| mesh-measured/center-threshold | exact | default | — | — | — | — | 0 / 0 / 0 |
| mesh-measured/partial-immediate | exact | default | — | — | — | — | 0 / 0 / 0 |
| mesh-measured/server-apply | exact | default | — | — | — | — | 0 / 0 / 0 |
| mesh-measured/volume-center | exact | default | — | — | — | — | 0 / 0 / 0 |
| perf-baseline/client/empty | exact | default | — | — | — | — | 0 / 0 / 0 |
| perf-baseline/empty | exact | default | — | — | — | — | 0 / 0 / 0 |
