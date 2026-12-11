# Whole-stack physics diagnostic

**51510e2b + visibility fix 4b4b432f.** The combined solver ran 527 scenarios against Studio 0.747.0.7471481. The original tree failed to compile because a sibling module could not read the CFrame property key. The successor changes the visibility of that field to `pub(crate)`.

| Build | Exact | Within spread | Diverged | Missing capture | Incomplete comparison | Execution or reference errors |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Combined solver | 7 | 3 | 442 | 2 | 73 | 0 |
| Published baseline | 2 | 0 | 460 | 2 | 63 | 0 |

Both releases used physics on, the same source and fixture hashes, and the same simulated-time comparison. The corpus at `8677741a8b6c` contributes the published scenarios. 8 further sources and 7 references came from the combined tree. The baseline uses the published executable `35fd0278ab9b`. The combined executable’s SHA-256 is `b8aaa83e96da411ae43b52faad28b7a2c8fcd61c36d8f0744c2478598b495c1d`. [Machine-readable results](scoreboard.json)

To reproduce the run, use the corpus at `8677741a` with the eight additional sources and seven references from `4b4b432f` listed in the JSON file. In the runner at `452c60f3`, use `node tools/physics/run.mjs run --r-engine PATH_TO_RELEASE` to score motion. Use `perf` with the 70 named controls for the single-worker timings.

Studio spread is the range of the recorded takes. A torque-driven cube produced 5.99725437 and 4.2849822 rad/s on the first frame in separate Studio sessions, with both samples measured at 1/60 s. The cause of this difference is under investigation.

## Scenarios matching Studio

| Scenario | Combined solver | Published baseline | Change |
| --- | --- | --- | --- |
| core-review/world-roots-client | exact | diverged | new match |
| events/explosion-extent | within-spread | diverged | new match |
| events/part-methods | exact | diverged | new match |
| events/touch-linked | within-spread | diverged | new match |
| events/touch-mute | within-spread | diverged | new match |
| events/touch-teleport | exact | diverged | new match |
| limits/wall-thin-extreme | exact | diverged | new match |
| limits/wall-thin-fast | exact | diverged | new match |
| perf-baseline/client/empty | exact | exact | retained |
| perf-baseline/empty | exact | exact | retained |

Every previously verified match still passed.

## Largest remaining position errors by package

Solver groups cover the feature exercised by a scenario. CORE uses its motion and body probes, contact uses the drop, surface, shape and contact groups, both constraint groups and MOVERS use the quoted class names used in the scenario source, HUMANOID uses the character probes, and EVENTS uses event and filter cases. A mixed scene can exercise several packages. The first frame can differ in another measured quantity.

| Solver coverage | All | Diverged | Largest position error | Max / final (studs) | Roblox spread (studs) | First frame |
| --- | ---: | ---: | --- | ---: | ---: | ---: |
| CORE | 39 | 38 | assemblies/pivot-falling-model | 23.705 / 0.50715 | 23.705 | 87 |
| COLLIDE and contact response | 222 | 222 | drop/small-cylinder-settling | 497.67 / 1.8064 | 78.472 | 280 |
| CONSTRAINTS-A | 41 | 22 | perf-baseline/chain-100 | 176.88 / 131.7 | 105.63 | 174 |
| CONSTRAINTS-B | 30 | 20 | perf-baseline/client/vehicle-suspension | 23.108 / 23.108 | 41.313 | 180 |
| MOVERS | 27 | 25 | measure-humanoid/ragdoll-recovery | 36.786 / 36.786 | 26.665 | 3 |
| HUMANOID | 85 | 68 | measure-humanoid/state-transitions | 509.07 / 2.0255 | 0.45154 | 1 |
| EVENTS | 44 | 29 | filters/no-collision-insert-after-rest | 5.8001 / 5.8001 | 2.8092 | 14 |

| Scenario package | All | Exact | Within spread | Diverged | Missing | Incomplete | Largest position error | Studs |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- | ---: |
| CORE | 2 | 1 | 0 | 1 | 0 | 0 | core-review/world-roots-server | 0.073221 |
| EVENTS | 31 | 2 | 3 | 16 | 0 | 10 | events/touch-phases | 0.375 |
| HARNESS | 5 | 0 | 0 | 3 | 0 | 2 | seed/ball-drop | 0.00043344 |
| MEASURE-CONSTRAINTS | 20 | 0 | 0 | 19 | 1 | 0 | measure-constraints/animation-joint | 6.5739 |
| MEASURE-CONTACT | 48 | 0 | 0 | 48 | 0 | 0 | measure-contact/client/thin-wall | 46.082 |
| MEASURE-HUMANOID | 61 | 0 | 0 | 58 | 1 | 2 | measure-humanoid/state-transitions | 509.07 |
| MOVERS | 5 | 0 | 0 | 4 | 0 | 1 | movers/legacy-default-gains | 0.44579 |
| PERF-BASELINE | 42 | 2 | 0 | 30 | 0 | 10 | perf-baseline/chain-100 | 176.88 |
| SCENARIOS-BASICS | 248 | 2 | 0 | 246 | 0 | 0 | drop/small-cylinder-settling | 497.67 |
| SCENARIOS-GAMES | 65 | 0 | 0 | 17 | 0 | 48 | chaos/brick-panel | 333.71 |

## Single-worker timings

All 70 controls reused the retained normal-clock Studio measurements. Each r-engine role ran three times with one Rayon worker. A host load of 75% or higher suppresses the published ratio. The medians and ranges are milliseconds of measured physics work per simulated second. Different motion outcomes can change how much work the two engines perform.

| Scenario | r-engine median | r-engine range | Studio median | Studio range | Host CPU (%) | r-engine / Studio |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| chaos/brick-panel | 498.41 | 479.48–540.7 | 1088.8 | 1075.1–1102.4 | 100–100 | heavy-load |
| chaos/funnel-pour | 66.765 | 56.652–68.773 | 233.25 | 199.61–266.89 | 100–100 | heavy-load |
| chaos/hundred-link-chain | 70.075 | 67.346–75.549 | 209.5 | 180.86–238.14 | 99.923–100 | heavy-load |
| chaos/mixed-stack | 21.791 | 20.271–21.819 | 78.599 | 63.472–93.727 | 100–100 | heavy-load |
| chaos/settling-shelves | 40.074 | 35.151–42.607 | 89.024 | 70.876–107.17 | 100–100 | heavy-load |
| chaos/welded-clusters | 56.201 | 56.189–56.364 | 64.777 | 58.889–70.665 | 99.886–100 | heavy-load |
| characters/crowd-crossing | 166.38 | 165.47–171.58 | 117.62 | 108.64–126.6 | 99.945–100 | heavy-load |
| measure-humanoid/walking-cost | 25.3 | 25.135–27.637 | 26.941 | 23.814–30.068 | 100–100 | heavy-load |
| perf-baseline/blast-500 | 446.7 | 411.68–501.19 | 692.41 | 639.46–806.81 | 100–100 | heavy-load |
| perf-baseline/bowl-100 | 20.243 | 18.909–20.488 | 121.55 | 64.39–141.35 | 100–100 | heavy-load |
| perf-baseline/bowl-1000 | 793.96 | 772.22–824.61 | 2621.4 | 2320.1–3072.8 | 100–100 | heavy-load |
| perf-baseline/chain-100 | 61.237 | 57.107–76.703 | 55.611 | 26.69–73.718 | 100–100 | heavy-load |
| perf-baseline/client/blast-500 | 447.27 | 404.99–474.7 | 546.37 | 349.89–726.4 | 100–100 | heavy-load |
| perf-baseline/client/bowl-100 | 21.012 | 20.837–23.143 | 76.71 | 76.295–83.769 | 100–100 | heavy-load |
| perf-baseline/client/bowl-1000 | 910.14 | 844.82–1032.4 | 1405.2 | 1404.3–2261.1 | 99.982–99.99 | heavy-load |
| perf-baseline/client/chain-100 | 56.902 | 54.812–58.451 | 84.63 | 23.337–104.74 | 100–100 | heavy-load |
| perf-baseline/client/empty | 0.0026 | 0.0021–0.00735 | 3.7841 | 3.1609–66.598 | 100–100 | heavy-load |
| perf-baseline/client/movers-grouped | 13.081 | 12.319–14.752 | 115.43 | 70.309–171.93 | 100–100 | heavy-load |
| perf-baseline/client/pile-0001-asleep | 0.0025 | 0.00195–0.0027 | 4.7194 | 4.5526–6.9447 | 100–100 | heavy-load |
| perf-baseline/client/pile-0001-fall | 0.10845 | 0.0732–0.1162 | 5.5956 | 5.538–6.6907 | 100–100 | heavy-load |
| perf-baseline/client/pile-0010-asleep | 0.0022 | 0.0021–0.00275 | 4.8471 | 4.8451–5.8118 | 100–100 | heavy-load |
| perf-baseline/client/pile-0010-fall | 1.6139 | 1.4929–1.979 | 8.1662 | 7.1756–9.5195 | 100–100 | heavy-load |
| perf-baseline/client/pile-0100-asleep | 0.00185 | 0.00175–0.00225 | 7.0683 | 6.4299–9.3582 | 100–100 | heavy-load |
| perf-baseline/client/pile-0100-fall | 8.4174 | 8.1532–9.1959 | 38.709 | 32.791–64.22 | 100–100 | heavy-load |
| perf-baseline/client/pile-1000-asleep | 0.0028 | 0.00235–0.00315 | 23.737 | 18.65–23.948 | 100–100 | heavy-load |
| perf-baseline/client/pile-1000-fall | 128.39 | 126.49–193.25 | 292.64 | 247.81–315.29 | 100–100 | heavy-load |
| perf-baseline/client/pile-3000-asleep | 0.00225 | 0.00205–0.003 | 45.125 | 31.489–52.246 | 100–100 | heavy-load |
| perf-baseline/client/pile-3000-fall | 419.25 | 403.86–554.37 | 802.09 | 490.77–1845.1 | 100–100 | heavy-load |
| perf-baseline/client/tower-ten-high | 0.23447 | 0.23267–0.25935 | 16.166 | 11.202–16.617 | 99.943–100 | heavy-load |
| perf-baseline/client/vehicle-suspension | 6.6472 | 6.6327–7.1862 | 30.716 | 14.096–52.406 | 100–100 | heavy-load |
| perf-baseline/client/walk-010 | 5.162 | 4.9966–5.402 | 15.836 | 15.708–23.949 | 100–100 | heavy-load |
| perf-baseline/client/walk-050 | 28.544 | 28.14–29.136 | 46.556 | 38.507–48.55 | 99.924–100 | heavy-load |
| perf-baseline/client/walk-200 | 153.04 | 144.58–187.55 | 109.71 | 103.99–191.91 | 100–100 | heavy-load |
| perf-baseline/empty | 0.0019 | 0.00165–0.0036 | 4.1899 | 4.0909–10.821 | 100–100 | heavy-load |
| perf-baseline/movers-grouped | 13.078 | 12.109–13.485 | 124.49 | 67.356–250.36 | 100–100 | heavy-load |
| perf-baseline/pile-0001-asleep | 0.00235 | 0.00215–0.00265 | 4.2689 | 4.0018–5.4816 | 100–100 | heavy-load |
| perf-baseline/pile-0001-fall | 0.1227 | 0.11805–0.12855 | 6.2518 | 5.346–7.8715 | 99.918–100 | heavy-load |
| perf-baseline/pile-0010-asleep | 0.0021 | 0.0021–0.00305 | 6.0068 | 5.3888–6.2718 | 100–100 | heavy-load |
| perf-baseline/pile-0010-fall | 1.5605 | 1.5593–1.665 | 11.058 | 8.4412–14.39 | 100–100 | heavy-load |
| perf-baseline/pile-0100-asleep | 0.00255 | 0.00205–0.0026 | 8.746 | 6.8876–13.44 | 100–100 | heavy-load |
| perf-baseline/pile-0100-fall | 11.175 | 8.0838–15.39 | 34.263 | 30.443–47.654 | 100–100 | heavy-load |
| perf-baseline/pile-1000-asleep | 0.00275 | 0.00235–0.003 | 20.745 | 16.148–23.675 | 100–100 | heavy-load |
| perf-baseline/pile-1000-fall | 150.47 | 139.69–165.17 | 346.6 | 196.38–408.73 | 100–100 | heavy-load |
| perf-baseline/pile-3000-asleep | 0.0021 | 0.00175–0.0035 | 58.651 | 40.667–66.263 | 100–100 | heavy-load |
| perf-baseline/pile-3000-fall | 527.18 | 486.02–625.16 | 2705.6 | 2498.7–3607.3 | 100–100 | heavy-load |
| perf-baseline/tower-ten-high | 0.23218 | 0.2151–0.23396 | 20.38 | 9.261–22.782 | 100–100 | heavy-load |
| perf-baseline/vehicle-suspension | 10.18 | 8.8873–12.867 | 18.895 | 11.819–24.255 | 100–100 | heavy-load |
| perf-baseline/walk-010 | 6.4465 | 6.1224–10.154 | 20.573 | 20.174–28.309 | 100–100 | heavy-load |
| perf-baseline/walk-050 | 34.671 | 32.834–53.102 | 45.862 | 45.009–47.716 | 100–100 | heavy-load |
| perf-baseline/walk-200 | 203.66 | 180.37–214.86 | 140.72 | 131.58–151.31 | 100–100 | heavy-load |
| perf/bowl-200 | 122.85 | 114.64–158.27 | 108.93 | 48.413–169.45 | 100–100 | heavy-load |
| perf/dominoes-500 | 1479.3 | 515.15–2456.1 | 97.118 | 75.918–118.32 | 99.995–99.998 | heavy-load |
| perf/pile-10 | 0.64244 | 0.57316–0.67518 | 8.6773 | 7.1563–10.198 | 100–100 | heavy-load |
| perf/pile-100 | 164.11 | 154.16–209.44 | 31.409 | 24.656–38.162 | 100–100 | heavy-load |
| perf/pile-1000 | 2517.2 | 2400.8–2532.5 | 734.04 | 392.59–1075.5 | 99.996–100 | heavy-load |
| perf/pile-1000-resting | 0.00246 | 0.00219–0.00336 | 15.085 | 12.479–17.69 | 100–100 | heavy-load |
| perf/pile-3000 | 8412.9 | 8020.6–9062.1 | 2128.9 | 2079.3–2178.4 | 99.998–100 | heavy-load |
| seed/ball-drop | 0.27415 | 0.1475–0.80825 | 7.5349 | 7.0968–7.9729 | 100–100 | heavy-load |
| stacking/ten-cube-drift | 0.28132 | 0.25588–0.36632 | 9.2392 | 8.8818–27.682 | 100–100 | heavy-load |
| vehicles/banked-sled | 0.78157 | 0.70277–1.4497 | 11.603 | 9.5309–14.159 | 100–100 | heavy-load |
| vehicles/four-wheel-jump | 5.0554 | 4.8934–5.364 | 20.357 | 14.431–32.036 | 100–100 | heavy-load |
| vehicles/garage-rollers | 34.049 | 33.483–35.703 | 31.863 | 27.861–44.159 | 100–100 | heavy-load |
| vehicles/glider-approach | 0.26253 | 0.2529–0.284 | 10.324 | 6.351–18.684 | 100–100 | heavy-load |
| vehicles/guideway-shuttle | 1.639 | 1.5176–1.7517 | 10.828 | 10.079–21.556 | 100–100 | heavy-load |
| vehicles/ice-raft | 4.3001 | 3.7183–4.4106 | 10.896 | 9.6861–17.78 | 100–100 | heavy-load |
| vehicles/linked-carts | 6.8455 | 6.5094–7.3824 | 17.588 | 16.145–26.731 | 100–100 | heavy-load |
| vehicles/rolling-drum-cart | 5.2677 | 5.2652–6.1097 | 11.481 | 10.849–26.762 | 100–100 | heavy-load |
| vehicles/sail-cart | 4.9993 | 4.8112–5.4108 | 23.613 | 16.446–38.247 | 100–100 | heavy-load |
| vehicles/sprung-buggy | 7.9208 | 7.151–8.7799 | 33.144 | 24.092–47.433 | 100–100 | heavy-load |
| vehicles/towed-trailer | 10.852 | 7.9546–12.867 | 25.113 | 18.599–36.934 | 100–100 | heavy-load |

## Full scoreboard

527 scenarios on Studio 0.747.0.7471481 and r-engine (physics on, binary SHA-256 `b8aaa83e96da`). 7 exact, 3 within spread, 442 diverged, 2 missing captures, 73 incomplete time comparisons, 0 other errors.

The largest position error among divergent scenes was 509.1 studs in `measure-humanoid/state-transitions`. High host load affected 70 of the timed scenarios.

Used 352 full references from the repository and 173 from the local archive. 0 archive objects unavailable.

Each normal-clock take uses its own cumulative PostSimulation time. Position and velocity use linear interpolation and rotations use the shortest quaternion arc on r-engine’s 60 Hz grid. Final error and spread stop at the last shared sample. Verified frame clocks use their recorded samples directly. Notes compare at their authored PH checkpoints. Event offsets include the possible firing interval in seconds. JSON gives native durations, interpolation brackets and coverage.

Errors are relative to Roblox take 1. Spread is the largest distance between Roblox takes. The Takes column marks recordings read from the local archive. A dash means no measurement. The time ratio divides single-worker r-engine milliseconds per simulated second by Roblox’s. At 75% host CPU use or above in any measured run, the time column flags the load. A diverged scene can do different work on the two engines.

| Scenario | Status | Takes | Time alignment | First divergent frame | Max / final position error (studs) | Max rotation error (°) | Max velocity error (studs/s / rad/s) | Roblox position spread (studs) | Events matched / missing / extra | r-engine / Roblox time | Observed Roblox outcomes and recapture |
| --- | --- | ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| events/fall-height | error (incomplete simulated-time coverage) | 2 (archive) | simulated time, partial (PH65/65) | — | 0.25 / 0.25 | 0 | 0 / 0 | 0.75 | 10 / 0 / 0 | — | — |
| characters/belt-boarding | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/210) | — | 0 / 0 | 0 | 0 / 0 | 0 | 1 / 0 / 0 | — | — |
| characters/box-jump | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/165) | — | 0 / 0 | 0 | 0 / 0 | 0 | 1 / 0 / 0 | — | — |
| characters/ferry-passenger | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/205) | — | 0 / 0 | 0 | 0 / 0 | 0 | 1 / 0 / 0 | — | — |
| characters/ledge-to-floor | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/190) | — | 0 / 0 | 0 | 0 / 0 | 0 | 1 / 0 / 0 | — | — |
| characters/loose-limbs-stairs | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/180) | — | 0 / 0 | 0 | 0 / 0 | 0 | 1 / 0 / 0 | — | — |
| characters/pressure-push | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/160) | — | 0 / 0 | 0 | 0 / 0 | 0 | 1 / 0 / 0 | — | — |
| characters/r15-corner-walk | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/205) | — | 0 / 0 | 0 | 0 / 0 | 0 | 1 / 0 / 0 | — | — |
| characters/r6-corner-walk | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/205) | — | 0 / 0 | 0 | 0 / 0 | 0 | 1 / 0 / 0 | — | — |
| characters/slope-summit | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/200) | — | 0 / 0 | 0 | 0 / 0 | 0 | 1 / 0 / 0 | — | — |
| characters/socket-ragdoll | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/210) | — | 0 / 0 | 0 | 0 / 0 | 0 | 1 / 0 / 0 | — | — |
| characters/staircase | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/200) | — | 0 / 0 | 0 | 0 / 0 | 0 | 1 / 0 / 0 | — | — |
| characters/tipping-seat | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/155) | — | 0 / 0 | 0 | 0 / 0 | 0 | 1 / 0 / 0 | — | — |
| events/explosion-bounds | error (incomplete simulated-time coverage) | 2 | simulated time, partial (PH4/5) | — | 0 / 0 | 0 | 0 / 0 | 0 | 6 / 0 / 0 | — | — |
| events/explosion-crater | error (incomplete simulated-time coverage) | 2 (archive) | simulated time, partial (PH5/5) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/explosion-entry | error (incomplete simulated-time coverage) | 2 | simulated time, partial (PH210/210) | — | 0 / 0 | 0 | 0 / 0 | 0 | 17 / 0 / 0 | — | — |
| events/explosion-range | error (incomplete simulated-time coverage) | 2 (archive) | simulated time, partial (PH4/5) | — | 0 / 0 | 0 | 0 / 0 | 0 | 19 / 0 / 0 | — | — |
| events/inertia | error (incomplete simulated-time coverage) | 2 (archive) | simulated time, partial (PH1/2) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/touch-interest | error (incomplete simulated-time coverage) | 2 (archive) | simulated time, partial (PH13/14) | — | 0 / 0 | 0 | 0 / 0 | 0 | 2 / 0 / 0 | — | — |
| events/touch-lifecycle | error (incomplete simulated-time coverage) | 2 (archive) | simulated time, partial (PH8/9) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/touch-query | error (incomplete simulated-time coverage) | 2 (archive) | simulated time, partial (PH4/5) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/touch-solids | error (incomplete simulated-time coverage) | 2 (archive) | simulated time, partial (PH2/3) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| games/balancing-tray | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/200) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| games/block-extraction | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/240) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| games/domino-fork | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/240) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| games/domino-lane | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/180) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| games/domino-spiral | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/420) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| games/drop-through-gates | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/180) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| games/knockback-ring | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/155) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| games/marble-switchback | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/260) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| games/mini-golf-bank | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/150) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| games/obstacle-lane | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/340) | — | 0 / 0 | 0 | 0 / 0 | 0 | 1 / 0 / 0 | — | — |
| games/pendulum-cradle | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/180) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| games/platform-course | error (incomplete simulated-time coverage) | 2 (archive) | PH0 only (cadence unavailable), partial (PH0/300) | — | 0 / 0 | 0 | 0 / 0 | 0 | 1 / 0 / 0 | — | — |
| games/pool-break | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/190) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| games/servo-flipper | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/135) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| games/shuffleboard | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/180) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| games/ten-pin-lane | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/200) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| games/tilt-board | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/180) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| machines/belt-to-bin | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/240) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| machines/bridge-load-release | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/200) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| machines/counterweight-scoop | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/150) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| machines/drawbridge-crossing | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/210) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| machines/marble-release-line | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/240) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| machines/pendulum-bricks | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/190) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| machines/pressure-platform | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/200) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| machines/reciprocating-pusher | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/240) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| machines/rotor-pendulum | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/240) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| machines/winch-basket | error (incomplete simulated-time coverage) | 2 (archive) | PH0 only (cadence unavailable), partial (PH0/220) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| measure-constraints/chain-mass-ratio | error (missing truth) | — | — | — | — / — | — | — / — | — | — | — | — |
| measure-humanoid/idle-cost | error (incomplete simulated-time coverage) | 3 (archive) | simulated time, partial (PH522/522) | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/leg-correction | error (incomplete simulated-time coverage) | 2 (archive) | simulated time, partial (PH32/32) | — | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/walking-cost | error (missing truth) | — | — | — | — / — | — | — / — | — | — | High host load (100% CPU) | — |
| movers/rocket-terminal-step | error (incomplete simulated-time coverage) | 2 | simulated time, partial (PH20/20) | — | — / — | — | — / — | — | 6 / 0 / 0 | — | — |
| perf-baseline/client/pile-0001-asleep | error (incomplete simulated-time coverage) | 3 | PH0 only (cadence unavailable), partial (PH0/480) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/client/pile-0010-asleep | error (incomplete simulated-time coverage) | 3 | PH0 only (cadence unavailable), partial (PH0/480) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/client/pile-0100-asleep | error (incomplete simulated-time coverage) | 3 | PH0 only (cadence unavailable), partial (PH0/480) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/client/pile-1000-asleep | error (incomplete simulated-time coverage) | 3 | PH0 only (cadence unavailable), partial (PH0/480) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/client/pile-3000-asleep | error (incomplete simulated-time coverage) | 3 | PH0 only (cadence unavailable), partial (PH0/480) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/pile-0001-asleep | error (incomplete simulated-time coverage) | 3 | PH0 only (cadence unavailable), partial (PH0/480) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/pile-0010-asleep | error (incomplete simulated-time coverage) | 3 | PH0 only (cadence unavailable), partial (PH0/480) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/pile-0100-asleep | error (incomplete simulated-time coverage) | 3 | PH0 only (cadence unavailable), partial (PH0/480) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/pile-1000-asleep | error (incomplete simulated-time coverage) | 3 | PH0 only (cadence unavailable), partial (PH0/480) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/pile-3000-asleep | error (incomplete simulated-time coverage) | 3 | PH0 only (cadence unavailable), partial (PH0/480) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| seed/ramp | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/100) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| seed/stack | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/150) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| vehicles/banked-sled | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/180) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| vehicles/four-wheel-jump | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/270) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| vehicles/glider-approach | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/180) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| vehicles/guideway-shuttle | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/220) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| vehicles/ice-raft | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/180) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| vehicles/linked-carts | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/245) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| vehicles/rolling-drum-cart | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/190) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| vehicles/sprung-buggy | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/235) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| vehicles/towed-trailer | error (incomplete simulated-time coverage) | 2 | PH0 only (cadence unavailable), partial (PH0/195) | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | High host load (100% CPU) | — |
| measure-humanoid/state-transitions | diverged | 2 (archive) | simulated time, partial (PH296/296) | 1 | 509.1 / 2.025 | 93 | 445.6 / 33.46 | 0.4515 | 394 / 10 / 1 | — | — |
| drop/small-cylinder-settling | diverged | 2 (archive) | simulated time, partial (PH280/280) | 280 | 497.7 / 1.806 | 178.9 | 441.1 / 77.46 | 78.47 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/small-cylinder-settling --takes 21` |
| drop/cornerwedge-scale-edge | diverged | 2 | simulated time, partial (PH142/142) | 56 | 496.8 / 4.666 | 6.677 | 460.3 / 1.188 | 60.59 | 5 / 3 / 4 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/cornerwedge-scale-edge --takes 21` |
| drop/cylinder-scale-corner | diverged | 2 (archive) | simulated time, partial (PH142/142) | 8 | 496.7 / 94.97 | 179.4 | 463.5 / 100.9 | 3.41 | 8 / 17 / 4 | — | — |
| drop/cylinder-scale-edge | diverged | 2 (archive) | simulated time, partial (PH142/142) | 8 | 496 / 33.29 | 179.8 | 463.5 / 96.21 | 1.844 | 5 / 23 / 4 | — | — |
| drop/block-scale-corner | diverged | 2 | simulated time, partial (PH141/142) | 5 | 494.8 / 493.2 | 1.354 | 463.5 / 0.2098 | 494.8 | 8 / 14 / 4 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/block-scale-corner --takes 21` |
| drop/block-scale-edge | diverged | 2 | simulated time, partial (PH142/142) | 76 | 494.8 / 1.993 | 0.8528 | 463.5 / 0.2956 | 494.8 | 8 / 6 / 4 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/block-scale-edge --takes 21` |
| drop/ball-scale-corner | diverged | 2 | simulated time, partial (PH142/142) | 5 | 493.2 / 9.182 | 3.193 | 463.5 / 0.4082 | 3.713 | 8 / 13 / 3 | — | — |
| drop/ball-scale-edge | diverged | 2 | simulated time | 5 | 493.2 / 1.66 | 1.672 | 463.5 / 0.3093 | 8.035 | 9 / 13 / 4 | — | — |
| drop/cornerwedge-scale-corner | diverged | 2 | simulated time, partial (PH142/142) | 12 | 485.5 / 482.9 | 179.4 | 460.3 / 58.15 | 68.76 | 6 / 9 / 3 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/cornerwedge-scale-corner --takes 21` |
| chaos/brick-panel | diverged | 2 (archive) | simulated time, partial (PH250/250) | 40 | 333.7 / 333.7 | 180 | 350.1 / 65.83 | 16.06 | 45 / 128 / 6 | High host load (100% CPU) | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/brick-panel --takes 21` |
| perf-baseline/chain-100 | diverged | 3 (archive) | simulated time, partial (PH174/180) | 174 | 176.9 / 131.7 | 179.4 | 359.1 / 213.1 | 105.6 | 0 / 0 / 0 | High host load (100% CPU) | 1 of 3 outcome 1, 1 of 3 outcome 2, 1 of 3 outcome 3. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/chain-100 --takes 21` |
| perf-baseline/client/chain-100 | diverged | 3 (archive) | simulated time | 180 | 168 / 77.09 | 179.4 | 483.6 / 213.1 | 179.1 | 0 / 0 / 0 | High host load (100% CPU) | 1 of 3 outcome 1, 1 of 3 outcome 2, 1 of 3 outcome 3. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/chain-100 --takes 21` |
| drop/tiny-ball-edge-clearance | diverged | 2 | simulated time | 1 | 167.4 / 167.4 | 0 | 220.5 / 0 | 0.1928 | 4 / 0 / 1 | — | — |
| drop/truss-corner-high | diverged | 2 | simulated time | 130 | 120.2 / 120.2 | 178 | 164.1 / 378.6 | 12.97 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/truss-corner-high --takes 21` |
| chaos/hundred-link-chain | diverged | 2 | simulated time, partial (PH240/240) | 65 | 98.03 / 98.03 | 180 | 423.8 / 147 | 1.791 | 0 / 0 / 17 | High host load (100% CPU) | — |
| drop/truss-scale-corner | diverged | 2 (archive) | simulated time, partial (PH141/142) | 12 | 80.49 / 80.49 | 175.4 | 176.1 / 11.19 | 1.339 | 11 / 7 / 0 | — | — |
| measure-humanoid/body-height-scale | diverged | 2 | simulated time | 28 | 69.86 / 69.86 | 2.353 | 162.4 / 1.908 | 107.4 | 178 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/body-height-scale --takes 21` |
| measure-humanoid/standing-height | diverged | 2 | simulated time, partial (PH119/120) | 6 | 69.09 / 69.09 | 8.041 | 163.4 / 11.61 | 1.418 | 41 / 0 / 0 | — | — |
| drop/truss-scale-edge | diverged | 2 (archive) | simulated time, partial (PH141/142) | 90 | 66.11 / 66.11 | 178.8 | 159 / 8.446 | 1.322 | 10 / 6 / 0 | — | — |
| measure-humanoid/climbing | diverged | 2 (archive) | simulated time | 42 | 47.06 / 47.06 | 180 | 131.6 / 21.67 | 5.973 | 349 / 27 / 13 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/climbing --takes 21` |
| measure-contact/client/thin-wall | diverged | 2 (archive) | verified 60 Hz | 1 | 46.08 / 46.08 | 0.4128 | 120 / 0.1153 | 0 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-corner-high | diverged | 2 | simulated time | 1 | 37.26 / 37.26 | 111 | 70.87 / 4.681 | 6.505 | 0 / 0 / 0 | — | — |
| measure-humanoid/ragdoll-recovery | diverged | 2 (archive) | simulated time, partial (PH174/174) | 3 | 36.79 / 36.79 | 151.5 | 141 / 57.19 | 26.66 | 270 / 0 / 7 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/ragdoll-recovery --takes 21` |
| measure-contact/tower-mass | diverged | 2 (archive) | simulated time, partial (PH300/300) | 32 | 33.05 / 33.05 | 179.7 | 73.53 / 46.55 | 24.08 | 297 / 0 / 2 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/tower-mass --takes 21` |
| measure-contact/client/tower-mass | diverged | 2 (archive) | verified 60 Hz | 32 | 32.71 / 32.71 | 177.9 | 85.47 / 59.52 | 32.92 | 299 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/client/tower-mass --takes 21` |
| perf/pile-3000 | diverged | 2 | simulated time, partial (PH300/300) | 300 | 29.97 / 29.93 | 173.5 | 96.26 / 29.52 | 0.7752 | 0 / 0 / 0 | High host load (100% CPU) | — |
| measure-humanoid/standing-dimensions | diverged | 2 | simulated time, partial (PH164/165) | 1 | 27.4 / 26.6 | 0.03178 | 28.89 / 0.008647 | 0.2604 | 164 / 0 / 0 | — | — |
| perf-baseline/tower-ten-high | diverged | 3 | simulated time, partial (PH320/320) | 320 | 27.12 / 27.12 | 151 | 83.33 / 8.581 | 53.53 | 0 / 0 / 0 | High host load (100% CPU) | 2 of 3 toppled, 1 of 3 standing. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/tower-ten-high --takes 21` |
| drop/cylinder-scale-face | diverged | 2 (archive) | simulated time, partial (PH142/142) | 12 | 25.84 / 25.78 | 177.9 | 158.4 / 361.1 | 37.8 | 11 / 33 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/cylinder-scale-face --takes 21` |
| shapes/wedge-on-cylinder | diverged | 2 | simulated time | 66 | 25.45 / 25.45 | 143.6 | 94.31 / 32.75 | 39.87 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture shapes/wedge-on-cylinder --takes 21` |
| measure-humanoid/death-ragdoll | diverged | 2 (archive) | simulated time | 33 | 25.16 / 25.16 | 179.9 | 89.82 / 54.63 | 4.436 | 161 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/death-ragdoll --takes 21` |
| stacking/ten-cube-drift | diverged | 3 | simulated time, partial (PH320/320) | 320 | 25.13 / 25.13 | 169.4 | 83.43 / 33.06 | 25.22 | 0 / 0 / 0 | High host load (100% CPU) | 1 of 3 toppled, 2 of 3 standing. Needs more takes. `node tools/physics/run.mjs capture stacking/ten-cube-drift --takes 21` |
| characters/crowd-crossing | diverged | 2 (archive) | simulated time, partial (PH270/270) | 69 | 24.92 / 24.92 | 63.01 | 16.22 / 7.353 | 4.141 | 2 / 4 / 0 | High host load (100% CPU) | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture characters/crowd-crossing --takes 21` |
| assemblies/pivot-falling-model | diverged | 2 | simulated time | 87 | 23.7 / 0.5072 | 32.5 | 2.453 / 0 | 23.7 | 0 / 0 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture assemblies/pivot-falling-model --takes 21` |
| perf-baseline/client/vehicle-suspension | diverged | 3 | simulated time | 180 | 23.11 / 23.11 | 2.883 | 14.91 / 0.9367 | 41.31 | 0 / 0 / 0 | High host load (100% CPU) | 2 of 3 outcome 1, 1 of 3 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/vehicle-suspension --takes 21` |
| perf/pile-1000 | diverged | 2 | simulated time, partial (PH300/300) | 300 | 21.96 / 21.96 | 177.5 | 79.83 / 13.62 | 1.011 | 0 / 0 / 0 | High host load (100% CPU) | — |
| machines/spring-marble-hop | diverged | 2 (archive) | simulated time, partial (PH120/120) | 15 | 21.06 / 21.06 | 172.3 | 62.76 / 32.2 | 25.95 | 7 / 1 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture machines/spring-marble-hop --takes 21` |
| measure-humanoid/traction-inertia | diverged | 2 (archive) | simulated time, partial (PH158/159) | 0 | 20.16 / 1.401 | 39.33 | 21.92 / 4.685 | 20.5 | 158 / 0 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/traction-inertia --takes 21` |
| shapes/cylinder-on-truss | diverged | 2 | simulated time | 1 | 18.69 / 18.69 | 178.8 | 82.19 / 9.403 | 0.189 | 0 / 0 / 0 | — | — |
| measure-humanoid/vertical-reach | diverged | 2 (archive) | simulated time, partial (PH106/106) | 6 | 15.98 / 1.594 | 0 | 26.17 / 0 | 15.17 | 178 / 13 / 74 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/vertical-reach --takes 21` |
| shapes/cornerwedge-on-cylinder | diverged | 2 | simulated time, partial (PH65/66) | 65 | 15.96 / 15.96 | 178.7 | 71.58 / 24.53 | 12.22 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture shapes/cornerwedge-on-cylinder --takes 21` |
| shapes/cylinder-on-ball | diverged | 2 | simulated time | 1 | 15.95 / 15.95 | 129.6 | 74.48 / 15.78 | 2.272 | 0 / 0 / 0 | — | — |
| measure-humanoid/external-forces | diverged | 2 (archive) | simulated time, partial (PH162/163) | 0 | 15.74 / 15.35 | 14.02 | 73.29 / 11.94 | 0.7795 | 216 / 0 / 6 | — | — |
| perf-baseline/vehicle-suspension | diverged | 3 | simulated time, partial (PH156/180) | 156 | 15.04 / 15.04 | 3.038 | 3.296 / 1.125 | 8.866 | 0 / 0 / 0 | High host load (100% CPU) | 1 of 3 outcome 1, 2 of 3 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/vehicle-suspension --takes 21` |
| measure-contact/overlap-exit | diverged | 2 (archive) | simulated time, partial (PH31/32) | 1 | 14.56 / 14.56 | 175.8 | 0 / 0 | 1.922 | 0 / 0 / 0 | — | — |
| measure-contact/client/overlap-exit | diverged | 2 (archive) | verified 60 Hz | 1 | 14.56 / 14.56 | 179.3 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| chaos/mixed-stack | diverged | 2 | simulated time, partial (PH240/240) | 6 | 10.82 / 10.82 | 179.8 | 77.51 / 81.52 | 22.82 | 7 / 22 / 0 | High host load (100% CPU) | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/mixed-stack --takes 21` |
| measure-humanoid/floor-footprint | diverged | 2 (archive) | simulated time, partial (PH122/123) | 2 | 10.53 / 10.19 | 4.248 | 68.67 / 2.529 | 5.353 | 122 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/floor-footprint --takes 21` |
| chaos/funnel-pour | diverged | 2 | simulated time, partial (PH310/310) | 24 | 9.746 / 9.743 | 180 | 57.11 / 50.76 | 5.709 | 391 / 445 / 15 | High host load (100% CPU) | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/funnel-pour --takes 21` |
| shapes/block-on-cylinder | diverged | 2 | simulated time | 1 | 9.552 / 9.552 | 131.4 | 72.96 / 20.7 | 0.006813 | 0 / 0 / 0 | — | — |
| shapes/truss-on-cylinder | diverged | 2 | simulated time | 1 | 9.552 / 9.552 | 131.4 | 58.15 / 20.68 | 0.7104 | 0 / 0 / 0 | — | — |
| measure-contact/drop-shapes | diverged | 2 (archive) | simulated time, partial (PH239/240) | 239 | 9.319 / 9.319 | 179.7 | 99.93 / 120.5 | 13.77 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/drop-shapes --takes 21` |
| measure-contact/client/drop-shapes | diverged | 2 (archive) | verified 60 Hz | 1 | 9.107 / 9.089 | 180 | 99.11 / 444.4 | 0 | 0 / 0 / 0 | — | — |
| assemblies/teleport-tip | diverged | 2 | simulated time | 5 | 8.975 / 0.4805 | 12.78 | 2.18 / 0 | 8.975 | 0 / 0 / 0 | — | — |
| measure-humanoid/walking | diverged | 2 (archive) | simulated time, partial (PH165/165) | 0 | 8.77 / 8.77 | 41.38 | 30.61 / 22.74 | 3.104 | 186 / 2 / 2 | — | — |
| drop/block-corner-high | diverged | 2 | simulated time | 2 | 8.477 / 8.477 | 33.53 | 159 / 5.914 | 6.282 | 0 / 0 / 0 | — | — |
| perf-baseline/blast-500 | diverged | 3 | simulated time | 150 | 8.384 / 8.383 | 179.7 | 31.43 / 39.88 | 10.79 | 0 / 0 / 0 | High host load (100% CPU) | 1 of 3 outcome 1, 1 of 3 outcome 2, 1 of 3 outcome 3. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/blast-500 --takes 21` |
| stacking/settled-tower-side-impulse | diverged | 2 (archive) | simulated time | 156 | 8.106 / 8.106 | 159.7 | 50.98 / 17.56 | 7.235 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture stacking/settled-tower-side-impulse --takes 21` |
| measure-humanoid/speed-boundaries | diverged | 2 (archive) | simulated time | 3 | 8 / 0.3202 | 39.26 | 50.6 / 22.15 | 8.001 | 114 / 6 / 3 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/speed-boundaries --takes 21` |
| games/cargo-separation | diverged | 2 | simulated time, partial (PH88/88) | 53 | 7.593 / 6.527 | 179.9 | 98.02 / 83.23 | 4.93 | 5 / 7 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture games/cargo-separation --takes 21` |
| perf-baseline/movers-grouped | diverged | 3 | simulated time | 120 | 7.494 / 3.878 | 99.4 | 46.8 / 14.72 | 7.876 | 0 / 0 / 0 | High host load (100% CPU) | 1 of 3 outcome 1, 2 of 3 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/movers-grouped --takes 21` |
| drop/wedge-edge-high | diverged | 2 | simulated time | 1 | 7.28 / 7.28 | 53.05 | 196.3 / 11.24 | 2.899 | 0 / 0 / 0 | — | — |
| measure-humanoid/client/upright-diagonal | diverged | 2 (archive) | verified 60 Hz | 0 | 7.259 / 1.083 | 39.86 | 52.32 / 32.22 | 0 | 170 / 7 / 13 | — | — |
| measure-humanoid/death-collision | diverged | 2 (archive) | simulated time, partial (PH55/56) | 4 | 7.017 / 0.4593 | 6.238 | 6.839 / 1.7 | 8.747 | 401 / 0 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/death-collision --takes 21` |
| shapes/cylinder-on-cylinder | diverged | 2 | simulated time | 1 | 6.963 / 6.963 | 171.4 | 75.14 / 19.23 | 0.605 | 0 / 0 / 0 | — | — |
| shapes/cylinder-cap-plate | diverged | 2 | simulated time, partial (PH99/100) | 20 | 6.608 / 6.608 | 75.9 | 86.38 / 12.01 | 0.2071 | 0 / 0 / 0 | — | — |
| measure-constraints/animation-joint | diverged | 2 (archive) | simulated time, partial (PH155/156) | 8 | 6.574 / 0.6313 | 179.8 | 64.21 / 61.55 | 2.446 | 154 / 0 / 1 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-constraints/animation-joint --takes 21` |
| filters/no-collision-insert-after-rest | diverged | 2 | simulated time | 14 | 5.8 / 5.8 | 179.1 | 9.914 / 10.14 | 2.809 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-edge-high | diverged | 2 | simulated time | 1 | 5.708 / 5.708 | 150.2 | 170.1 / 20.5 | 4.969 | 0 / 0 / 0 | — | — |
| assemblies/compound-weld | diverged | 2 | simulated time, partial (PH125/126) | 125 | 5.677 / 5.374 | 178.7 | 35.17 / 14.69 | 4.117 | 0 / 0 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture assemblies/compound-weld --takes 21` |
| drop/ball-edge-low | diverged | 2 | simulated time | 1 | 5.675 / 5.675 | 121.1 | 35.07 / 3.754 | 2.46 | 0 / 0 / 0 | — | — |
| measure-humanoid/wall-oblique | diverged | 2 (archive) | simulated time, partial (PH116/116) | 0 | 5.306 / 5.306 | 30.89 | 11.39 / 6.913 | 0.2667 | 138 / 24 / 7 | — | — |
| measure-humanoid/client/wall-oblique | diverged | 2 (archive) | verified 60 Hz | 0 | 5.279 / 5.279 | 30.78 | 7.137 / 8.837 | 0 | 139 / 20 / 6 | — | — |
| drop/cylinder-corner-high | diverged | 2 (archive) | simulated time | 1 | 4.942 / 4.942 | 10.86 | 206 / 4.548 | 3.03 | 0 / 0 / 0 | — | — |
| filters/disable-floor | diverged | 2 | simulated time | 11 | 4.905 / 4.905 | 0.4307 | 14.2 / 0.03035 | 2.971 | 8 / 2 / 0 | — | — |
| measure-contact/rebound-height | diverged | 2 (archive) | simulated time | 24 | 4.886 / 4.311 | 0 | 223.8 / 0 | 1.527 | 0 / 0 / 0 | — | — |
| gravity/weld-massless | diverged | 2 | simulated time | 6 | 4.841 / 0.4675 | 46.73 | 2.453 / 0.1215 | 3.989 | 0 / 0 / 0 | — | — |
| shapes/cornerwedge-on-ball | diverged | 2 | simulated time | 1 | 4.7 / 4.213 | 179.7 | 64.07 / 37.61 | 0.1163 | 0 / 0 / 0 | — | — |
| chaos/settling-shelves | diverged | 2 | simulated time, partial (PH230/230) | 111 | 4.59 / 4.59 | 179.9 | 94.49 / 23.69 | 6.819 | 11 / 30 / 2 | High host load (100% CPU) | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/settling-shelves --takes 21` |
| measure-humanoid/seats | diverged | 2 | simulated time, partial (PH144/145) | 2 | 4.562 / 2.622 | 91.91 | 44.73 / 10.72 | 4.562 | 274 / 2 / 12 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/seats --takes 21` |
| measure-humanoid/speed-events | diverged | 2 (archive) | simulated time, partial (PH73/74) | 0 | 4.475 / 4.475 | 0.001887 | 36.65 / 0.001402 | 0.5908 | 729 / 30 / 13 | — | — |
| perf-baseline/client/blast-500 | diverged | 3 | simulated time | 150 | 4.356 / 1.591 | 178.8 | 28.56 / 38.5 | 4.025 | 0 / 0 / 0 | High host load (100% CPU) | 2 of 3 outcome 1, 1 of 3 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/blast-500 --takes 21` |
| vehicles/sail-cart | diverged | 2 (archive) | simulated time, partial (PH220/220) | 220 | 4.307 / 4.307 | 0.03434 | 2.81 / 0.04556 | 1.305 | 6 / 0 / 0 | High host load (100% CPU) | — |
| measure-contact/step-reversal | diverged | 2 | simulated time | 1 | 4.261 / 1.872 | 177.9 | 368.9 / 15.71 | 2.9 | 0 / 0 / 0 | — | — |
| sleep/remove-support | diverged | 2 | simulated time, partial (PH335/336) | 2 | 4.199 / 4.199 | 0.009329 | 2.453 / 0.004347 | 1.732 | 0 / 0 / 0 | — | — |
| perf/bowl-200 | diverged | 2 | simulated time, partial (PH299/300) | 60 | 4.151 / 4.149 | 179.4 | 92.9 / 65.71 | 28.46 | 0 / 0 / 0 | High host load (100% CPU) | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf/bowl-200 --takes 21` |
| drop/truss-flat-high | diverged | 2 | simulated time | 1 | 4.04 / 4.04 | 3.148 | 202.1 / 0.1843 | 1.58 | 0 / 0 / 0 | — | — |
| measure-humanoid/client/speed-events | diverged | 2 (archive) | verified 60 Hz | 0 | 4.039 / 4.014 | 0.002032 | 36.29 / 0.001402 | 0 | 739 / 6 / 4 | — | — |
| drop/ball-corner-high | diverged | 2 | simulated time | 4 | 4.023 / 4.023 | 4.959 | 45.97 / 0.9402 | 14.49 | 0 / 0 / 0 | — | — |
| drop/ball-edge-high | diverged | 2 | simulated time | 1 | 3.932 / 3.365 | 12.81 | 145.9 / 6.305 | 2.771 | 0 / 0 / 0 | — | — |
| measure-constraints/springs-and-lengths | diverged | 2 (archive) | simulated time, partial (PH196/196) | 1 | 3.89 / 3.883 | 40.65 | 21.18 / 2.889 | 0.5832 | 195 / 0 / 0 | — | — |
| games/tilt-switchback | diverged | 2 | verified 60 Hz | 1 | 3.811 / 1.153 | 179.6 | 43.04 / 64.31 | 0 | 2 / 1 / 0 | — | — |
| assemblies/reroot-priority | diverged | 2 | simulated time, partial (PH84/85) | 1 | 3.714 / 3.431 | 2.809 | 3.863 / 0.001874 | 1.936 | 0 / 0 / 0 | — | — |
| perf-baseline/bowl-100 | diverged | 3 | simulated time | 180 | 3.602 / 3.602 | 179.9 | 14.86 / 20.21 | 4.422 | 0 / 0 / 0 | High host load (100% CPU) | 2 of 3 outcome 1, 1 of 3 outcome 2. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/bowl-100 --takes 21` |
| bounce/custom-elastic | diverged | 2 | simulated time, partial (PH102/103) | 1 | 3.411 / 1.868 | 0 | 133.4 / 0 | 1.06 | 0 / 0 / 0 | — | — |
| drop/ball-corner-low | diverged | 2 | simulated time, partial (PH77/78) | 1 | 3.406 / 3.406 | 68.06 | 12.43 / 1.539 | 2.169 | 0 / 0 / 0 | — | — |
| measure-humanoid/r15-scaling-layout | diverged | 2 | simulated time, partial (PH37/38) | 1 | 3.256 / 3.24 | 0.006422 | 23.93 / 0.005791 | 3.488 | 36 / 0 / 1 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/r15-scaling-layout --takes 21` |
| measure-contact/client/rebound-height | diverged | 2 (archive) | verified 60 Hz | 145 | 3.091 / 2.802 | 0 | 225 / 0 | 3.27 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/client/rebound-height --takes 21` |
| gravity/spin-principal | diverged | 2 | simulated time, partial (PH77/78) | 1 | 3.028 / 2.016 | 7.118 | 2.453 / 0.009681 | 1.908 | 0 / 0 / 0 | — | — |
| measure-contact/step-birth | diverged | 2 | simulated time, partial (PH75/75) | 1 | 2.975 / 2.04 | 0.2127 | 186.3 / 1.031 | 2.697 | 74 / 0 / 0 | — | — |
| measure-contact/client/step-birth | diverged | 2 (archive) | verified 60 Hz | 15 | 2.916 / 0.01969 | 0.1165 | 208.4 / 0.0796 | 0 | 74 / 0 / 0 | — | — |
| perf/dominoes-500 | diverged | 2 | simulated time, partial (PH899/900) | 300 | 2.805 / 0.7585 | 89.56 | 27.39 / 14.21 | 2.807 | 0 / 0 / 0 | High host load (100% CPU) | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture perf/dominoes-500 --takes 21` |
| measure-contact/incline | diverged | 2 (archive) | simulated time | 1 | 2.758 / 2.758 | 12.07 | 4.232 / 1.306 | 0.8903 | 0 / 0 / 0 | — | — |
| chaos/welded-clusters | diverged | 2 | simulated time, partial (PH215/215) | 26 | 2.694 / 2.694 | 154.8 | 57.97 / 49.79 | 3.173 | 11 / 8 / 3 | High host load (100% CPU) | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture chaos/welded-clusters --takes 21` |
| shapes/cylinder-on-wedge | diverged | 2 | simulated time | 66 | 2.595 / 2.595 | 96.11 | 75.16 / 8.323 | 3.05 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture shapes/cylinder-on-wedge --takes 21` |
| shapes/wedge-on-ball | diverged | 2 | simulated time | 66 | 2.578 / 1.046 | 179.9 | 13.78 / 10.89 | 7.934 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture shapes/wedge-on-ball --takes 21` |
| measure-contact/client/step-reversal | diverged | 2 (archive) | verified 60 Hz | 1 | 2.54 / 0.6158 | 120.3 | 369.6 / 5.744 | 0 | 0 / 0 / 0 | — | — |
| friction/ramp-threshold-high | diverged | 2 | simulated time | 1 | 2.532 / 2.532 | 1.538 | 4.257 / 2.246 | 0.6965 | 0 / 0 / 0 | — | — |
| bounce/weights-floor-zero | diverged | 2 | simulated time, partial (PH94/95) | 1 | 2.518 / 1.038 | 0 | 138 / 0 | 1.176 | 0 / 0 / 0 | — | — |
| bounce/materials-leather | diverged | 2 | simulated time | 3 | 2.438 / 2.154 | 0 | 138.5 / 0 | 1.688 | 0 / 0 / 0 | — | — |
| drop/truss-edge-high | diverged | 2 | simulated time | 130 | 2.431 / 1.821 | 111.4 | 181 / 19.59 | 49.91 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/truss-edge-high --takes 21` |
| perf-baseline/bowl-1000 | diverged | 3 | simulated time | 180 | 2.4 / 2.217 | 91.9 | 34.03 / 29.14 | 3.167 | 0 / 0 / 0 | High host load (100% CPU) | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/bowl-1000 --takes 21` |
| rolling/slip-to-roll | diverged | 2 | simulated time | 1 | 2.382 / 2.382 | 121.5 | 2.049 / 2.022 | 0.1415 | 0 / 0 / 0 | — | — |
| shapes/ball-on-ball | diverged | 2 | simulated time | 1 | 2.353 / 2.353 | 31.78 | 75.06 / 7.561 | 0 | 0 / 0 / 0 | — | — |
| rolling/cylinder-slope-short-edge | diverged | 2 | simulated time, partial (PH131/132) | 2 | 2.259 / 1.106 | 14.98 | 2.474 / 1.747 | 3.397 | 0 / 0 / 0 | — | — |
| measure-contact/client/incline | diverged | 2 (archive) | verified 60 Hz | 1 | 2.226 / 2.226 | 8.731 | 4.144 / 1.526 | 1.457 | 0 / 0 / 0 | — | — |
| measure-contact/client/step-stall | diverged | 2 | verified 60 Hz | 1 | 2.223 / 2.223 | 0 | 4 / 0 | 0 | 31 / 0 / 0 | — | — |
| rolling/cylinder-slope-steep | diverged | 2 | simulated time, partial (PH84/85) | 2 | 2.128 / 2.128 | 57.2 | 3.95 / 3.477 | 0.9362 | 0 / 0 / 0 | — | — |
| measure-contact/step-stall | diverged | 2 (archive) | simulated time, partial (PH32/32) | 4 | 2.07 / 1.773 | 0 | 4 / 0 | 1.23 | 31 / 0 / 0 | — | — |
| drop/block-flat-high | diverged | 2 | simulated time, partial (PH129/130) | 1 | 2.03 / 0.07625 | 0.02788 | 100.3 / 0.01869 | 1.59 | 0 / 0 / 0 | — | — |
| measure-humanoid/awake-state-machine | diverged | 2 (archive) | simulated time, partial (PH785/786) | 0 | 2.006 / 0.001282 | 0.4424 | 43.54 / 0.7759 | 0.07834 | 786 / 0 / 0 | — | — |
| measure-humanoid/client/awake-state-machine | diverged | 2 (archive) | verified 60 Hz | 1 | 2.006 / 0.001304 | 0.4424 | 46.73 / 0.7748 | 0 | 786 / 0 / 0 | — | — |
| gravity/upward-speed-bands | diverged | 2 | simulated time, partial (PH99/100) | 3 | 2.003 / 2.003 | 0 | 2.453 / 0 | 1.467 | 0 / 0 / 0 | — | — |
| assemblies/teleport-root | diverged | 2 | simulated time | 1 | 1.965 / 1.965 | 5.269e-7 | 2.453 / 0 | 1.257 | 0 / 0 / 0 | — | — |
| measure-humanoid/client/speed-boundaries | diverged | 2 (archive) | verified 60 Hz | 0 | 1.959 / 0.2098 | 39.19 | 39.6 / 28.69 | 0 | 103 / 7 / 0 | — | — |
| filters/groups-switch | diverged | 2 | simulated time | 10 | 1.914 / 1.914 | 0.3213 | 50.63 / 0.02715 | 0.8302 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-flat-high | diverged | 2 | simulated time, partial (PH129/130) | 32 | 1.909 / 0.03862 | 0.06478 | 197.1 / 0.05894 | 1.797 | 0 / 0 / 0 | — | — |
| perf-baseline/client/movers-grouped | diverged | 3 | simulated time, partial (PH119/120) | 1 | 1.898 / 1.898 | 8.934 | 8.948 / 4.338 | 1.45 | 0 / 0 / 0 | High host load (100% CPU) | — |
| drop/cylinder-flat-high | diverged | 2 | simulated time, partial (PH129/130) | 1 | 1.839 / 0.9654 | 0.4171 | 71.4 / 0.1201 | 1.798 | 0 / 0 / 0 | — | — |
| shapes/cornerwedge-empty-half | diverged | 2 | simulated time | 1 | 1.814 / 1.814 | 114.7 | 2.097 / 2.218 | 0.5477 | 0 / 0 / 0 | — | — |
| gravity/weld-off-centre | diverged | 2 | simulated time | 3 | 1.767 / 1.088 | 3.066 | 6.702 / 0.8019 | 0.7962 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-scale-face | diverged | 2 (archive) | simulated time | 89 | 1.745 / 0.2139 | 25.98 | 197.1 / 33.55 | 1.819 | 12 / 1 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture drop/cornerwedge-scale-face --takes 21` |
| measure-contact/step-flight | diverged | 2 | simulated time | 1 | 1.725 / 0.006079 | 0.2111 | 138.1 / 0.01844 | 1.666 | 107 / 0 / 0 | — | — |
| filters/exclusion-neighbour | diverged | 2 | simulated time | 1 | 1.688 / 1.158 | 0.4809 | 42.18 / 0.06201 | 0.654 | 0 / 0 / 0 | — | — |
| gravity/velocity-before-parent | diverged | 2 | simulated time | 1 | 1.642 / 0.1907 | 11.43 | 2.453 / 0.4596 | 1.515 | 0 / 0 / 0 | — | — |
| shapes/wedge-empty-half | diverged | 2 | simulated time, partial (PH76/77) | 1 | 1.605 / 1.605 | 135.5 | 70.3 / 46.67 | 1.246 | 0 / 0 / 0 | — | — |
| perf-baseline/client/bowl-100 | diverged | 3 | simulated time | 180 | 1.584 / 0.5096 | 126 | 24.67 / 18.75 | 1.887 | 0 / 0 / 0 | High host load (100% CPU) | — |
| measure-constraints/joint-membership | diverged | 2 (archive) | simulated time, partial (PH96/96) | 1 | 1.575 / 1.284 | 106.9 | 17.72 / 3.606 | 1.223 | 94 / 0 / 1 | — | — |
| measure-humanoid/slopes-steps | diverged | 2 (archive) | simulated time, partial (PH180/181) | 0 | 1.563 / 1.325 | 5.969 | 34.09 / 7.947 | 0.9447 | 187 / 0 / 0 | — | — |
| filters/no-collision-enabled | diverged | 2 | simulated time | 1 | 1.54 / 1.54 | 0 | 1.635 / 0 | 0.9878 | 0 / 0 / 0 | — | — |
| measure-contact/rebound-grid | diverged | 2 | simulated time | 4 | 1.538 / 1.538 | 0 | 0.0000039 / 0 | 1.723 | 0 / 0 / 0 | — | — |
| shapes/block-on-ball | diverged | 2 | simulated time | 1 | 1.524 / 1.524 | 117.4 | 72.44 / 9.062 | 0 | 0 / 0 / 0 | — | — |
| shapes/truss-on-ball | diverged | 2 | simulated time | 1 | 1.524 / 1.524 | 117.4 | 53.56 / 9.061 | 0.5284 | 0 / 0 / 0 | — | — |
| bounce/ball-on-ball-glancing | diverged | 2 | simulated time, partial (PH64/65) | 7 | 1.504 / 1.504 | 37.35 | 11.07 / 2.906 | 1.549 | 0 / 0 / 0 | — | — |
| gravity/velocity-after-parent | diverged | 2 | simulated time | 1 | 1.455 / 0.1907 | 11.43 | 2.289 / 0.4596 | 0.9622 | 0 / 0 / 0 | — | — |
| rolling/ball-slope-steep | diverged | 2 | simulated time | 1 | 1.42 / 0.5488 | 27.46 | 0.9767 / 0.301 | 0.9241 | 0 / 0 / 0 | — | — |
| measure-contact/client/rolling-spin | diverged | 2 (archive) | verified 60 Hz | 180 | 1.412 / 1.412 | 24.17 | 3.57 / 3.522 | 2.734 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/client/rolling-spin --takes 21` |
| bounce/weights-body-dominant | diverged | 2 (archive) | simulated time, partial (PH94/95) | 94 | 1.403 / 1.272 | 0 | 135.5 / 0 | 2.732 | 0 / 0 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture bounce/weights-body-dominant --takes 21` |
| drop/cornerwedge-corner-low | diverged | 2 | simulated time, partial (PH77/78) | 1 | 1.396 / 1.396 | 6.424 | 10.2 / 6.45 | 0.3504 | 0 / 0 / 0 | — | — |
| rolling/cylinder-axis-downhill | diverged | 2 | simulated time, partial (PH104/105) | 1 | 1.358 / 1.358 | 2.604 | 5.246 / 2.968 | 0.4936 | 0 / 0 / 0 | — | — |
| gravity/thrown-apex | diverged | 2 | simulated time, partial (PH77/78) | 4 | 1.343 / 0.6131 | 0 | 2.453 / 0 | 0.888 | 0 / 0 / 0 | — | — |
| measure-contact/rebound-threshold | diverged | 2 | simulated time | 1 | 1.332 / 0.6255 | 0 | 127.9 / 0 | 1.971 | 0 / 0 / 0 | — | — |
| filters/groups-pass | diverged | 2 | simulated time, partial (PH84/85) | 21 | 1.322 / 1.322 | 0 | 1.635 / 0 | 0.6643 | 0 / 0 / 0 | — | — |
| measure-contact/rebound-cutoff | diverged | 2 | simulated time | 1 | 1.304 / 1.198 | 0 | 0.2877 / 0 | 1.703 | 0 / 0 / 0 | — | — |
| drop/ball-flat-high | diverged | 2 | simulated time, partial (PH129/130) | 1 | 1.286 / 0.01201 | 0 | 66.85 / 0 | 2.782 | 0 / 0 / 0 | — | — |
| rolling/ball-slope-short-edge | diverged | 2 | simulated time, partial (PH131/132) | 1 | 1.258 / 0.6367 | 15.64 | 3.875 / 0.4736 | 2.67 | 0 / 0 / 0 | — | — |
| drop/block-scale-face | diverged | 2 | simulated time, partial (PH141/142) | 5 | 1.244 / 0.4874 | 115.4 | 66.85 / 37.62 | 1.422 | 12 / 2 / 1 | — | — |
| measure-contact/rolling-spin | diverged | 2 (archive) | simulated time | 180 | 1.224 / 1.224 | 21.48 | 3.279 / 4.262 | 2.567 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/rolling-spin --takes 21` |
| drop/block-corner-low | diverged | 2 | simulated time | 4 | 1.209 / 1.202 | 6.362 | 21.12 / 7.427 | 0.1845 | 0 / 0 / 0 | — | — |
| perf-baseline/client/tower-ten-high | diverged | 3 | simulated time, partial (PH320/320) | 320 | 1.209 / 1.049 | 5.256 | 11.06 / 0.2853 | 1.417 | 0 / 0 / 0 | High host load (100% CPU) | — |
| measure-humanoid/jump-arc | diverged | 2 (archive) | simulated time, partial (PH184/185) | 2 | 1.18 / 0.4384 | 5.416 | 55.77 / 6.106 | 2.725 | 387 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/jump-arc --takes 21` |
| shapes/cylinder-rim-plate | diverged | 2 | simulated time, partial (PH99/100) | 1 | 1.177 / 0.4333 | 16.75 | 44.36 / 7.849 | 0.6564 | 0 / 0 / 0 | — | — |
| measure-constraints/pair-collision | diverged | 2 | simulated time | 1 | 1.122 / 0.4809 | 0.08381 | 3.526 / 0.006241 | 1.125 | 139 / 0 / 0 | — | — |
| shapes/ball-on-cylinder | diverged | 2 | simulated time | 1 | 1.122 / 1.122 | 34.11 | 75.13 / 6.437 | 0.2291 | 0 / 0 / 0 | — | — |
| assemblies/release-anchored-tip | diverged | 2 | simulated time | 24 | 1.11 / 0.4257 | 0 | 2.453 / 0 | 0.7971 | 0 / 0 / 0 | — | — |
| bounce/weights-floor-dominant | diverged | 2 | simulated time | 4 | 1.099 / 0.03155 | 0 | 83.01 / 0 | 0.9401 | 0 / 0 / 0 | — | — |
| stacking/offset-three | diverged | 2 (archive) | simulated time, partial (PH174/174) | 174 | 1.099 / 1.098 | 9.82 | 12.28 / 4.838 | 0.3228 | 0 / 0 / 0 | — | — |
| gravity/impulse-position-centre | diverged | 2 | simulated time, partial (PH67/68) | 23 | 1.097 / 0.3951 | 0 | 2.453 / 0 | 1.843 | 0 / 0 / 0 | — | — |
| shapes/cylinder-on-cornerwedge | diverged | 2 | simulated time | 1 | 1.067 / 0.4762 | 47.98 | 75.16 / 9.454 | 1.49 | 0 / 0 / 0 | — | — |
| measure-contact/client/rebound-cutoff | diverged | 2 | verified 60 Hz | 1 | 1.065 / 1.065 | 0 | 0.2877 / 0 | 1.464 | 0 / 0 / 0 | — | — |
| shapes/block-on-truss | diverged | 2 | simulated time | 1 | 1.062 / 0.01133 | 0.4755 | 73.11 / 0.03217 | 0.0002291 | 0 / 0 / 0 | — | — |
| shapes/truss-on-truss | diverged | 2 | simulated time | 1 | 1.062 / 0.01133 | 0.4755 | 73.11 / 0.03217 | 1.036 | 0 / 0 / 0 | — | — |
| shapes/block-on-cornerwedge | diverged | 2 | simulated time | 1 | 1.06 / 0.01591 | 0.6521 | 73.11 / 0.8013 | 0.0634 | 0 / 0 / 0 | — | — |
| shapes/truss-on-cornerwedge | diverged | 2 | simulated time | 1 | 1.06 / 0.01591 | 0.6521 | 73.11 / 0.8013 | 0.1999 | 0 / 0 / 0 | — | — |
| shapes/block-on-block | diverged | 2 | simulated time | 1 | 1.06 / 0.01683 | 0.4633 | 73.12 / 0.03045 | 0 | 0 / 0 / 0 | — | — |
| shapes/truss-on-block | diverged | 2 | simulated time | 1 | 1.06 / 0.01683 | 0.4633 | 73.12 / 0.03045 | 0.149 | 0 / 0 / 0 | — | — |
| perf-baseline/client/bowl-1000 | diverged | 3 | simulated time | 180 | 1.059 / 1.057 | 78.8 | 49.67 / 23.45 | 2.361 | 0 / 0 / 0 | High host load (100% CPU) | Final range across 3 takes. Needs more takes. `node tools/physics/run.mjs capture perf-baseline/client/bowl-1000 --takes 21` |
| rolling/cylinder-floor | diverged | 2 | simulated time | 1 | 1.054 / 0.878 | 31.35 | 1.586 / 1.757 | 0.347 | 0 / 0 / 0 | — | — |
| measure-constraints/control-edge-cases | diverged | 2 (archive) | simulated time, partial (PH156/156) | 1 | 1.042 / 1.042 | 7.64 | 2 / 6.959 | 0.5222 | 155 / 0 / 0 | — | — |
| shapes/cylinder-on-block | diverged | 2 | simulated time | 1 | 1.035 / 0.419 | 42.42 | 75.16 / 9.172 | 0.08364 | 0 / 0 / 0 | — | — |
| shapes/truss-on-wedge | diverged | 2 | simulated time | 1 | 1.015 / 0.01591 | 0.6521 | 73.11 / 0.8013 | 1.036 | 0 / 0 / 0 | — | — |
| shapes/wedge-on-cornerwedge | diverged | 2 | simulated time | 1 | 0.9755 / 0.009083 | 0.9884 | 75.15 / 1.031 | 0.2483 | 0 / 0 / 0 | — | — |
| shapes/wedge-on-block | diverged | 2 | simulated time | 1 | 0.9754 / 0.01179 | 0.5635 | 75.15 / 0.03025 | 0.2483 | 0 / 0 / 0 | — | — |
| rolling/cylinder-wall | diverged | 2 | simulated time | 1 | 0.9745 / 0.9745 | 12.08 | 6.374 / 4.183 | 0.347 | 0 / 0 / 0 | — | — |
| shapes/cornerwedge-on-truss | diverged | 2 | simulated time | 1 | 0.9693 / 0.02195 | 0.6066 | 75.15 / 0.0313 | 0.06328 | 0 / 0 / 0 | — | — |
| shapes/cornerwedge-on-block | diverged | 2 | simulated time | 1 | 0.9683 / 0.00948 | 1.182 | 75.15 / 1.21 | 0.06753 | 0 / 0 / 0 | — | — |
| shapes/cornerwedge-on-wedge | diverged | 2 | simulated time | 1 | 0.9683 / 0.009483 | 1.182 | 75.15 / 1.21 | 0.1272 | 0 / 0 / 0 | — | — |
| measure-humanoid/platforms | diverged | 2 | simulated time | 1 | 0.9617 / 0.4 | 2.076e-8 | 56.99 / 4.6e-8 | 1.034 | 200 / 0 / 0 | — | — |
| measure-humanoid/upright-response | diverged | 2 (archive) | simulated time, partial (PH106/106) | 0 | 0.9617 / 0.41 | 55 | 21.6 / 38.99 | 1.029 | 124 / 0 / 1 | — | — |
| shapes/ball-on-truss | diverged | 2 | simulated time | 1 | 0.9532 / 0.06437 | 1.258 | 75.15 / 0.5476 | 0.04319 | 0 / 0 / 0 | — | — |
| shapes/ball-on-cornerwedge | diverged | 2 | simulated time | 1 | 0.9532 / 0.06437 | 1.258 | 75.15 / 0.5476 | 0 | 0 / 0 / 0 | — | — |
| shapes/ball-on-wedge | diverged | 2 | simulated time | 1 | 0.9532 / 0.06437 | 1.258 | 75.15 / 0.5476 | 0 | 0 / 0 / 0 | — | — |
| shapes/ball-on-block | diverged | 2 | simulated time | 1 | 0.9532 / 0.06437 | 1.258 | 75.15 / 0.5476 | 0.05063 | 0 / 0 / 0 | — | — |
| rolling/cylinder-slope-shallow | diverged | 2 | simulated time | 1 | 0.9245 / 0.9245 | 28.89 | 2.749 / 1.044 | 0.1547 | 0 / 0 / 0 | — | — |
| measure-constraints/servo-and-stops | diverged | 2 | simulated time, partial (PH139/140) | 1 | 0.9054 / 0.5545 | 5.721 | 12 / 5.898 | 0.4095 | 139 / 0 / 0 | — | — |
| shapes/block-on-wedge | diverged | 2 | simulated time, partial (PH65/66) | 1 | 0.9042 / 0.01616 | 0.5168 | 34.51 / 0.03408 | 0.6025 | 0 / 0 / 0 | — | — |
| shapes/wedge-on-truss | diverged | 2 | simulated time, partial (PH65/66) | 1 | 0.8942 / 0.0129 | 0.7627 | 59.79 / 0.6068 | 0.1987 | 0 / 0 / 0 | — | — |
| bounce/weights-equal | diverged | 2 | simulated time | 1 | 0.8894 / 0.00002694 | 0 | 67.81 / 0 | 1.506 | 0 / 0 / 0 | — | — |
| gravity/impulse-centre | diverged | 2 (archive) | simulated time, partial (PH67/68) | 10 | 0.8838 / 0.3951 | 0 | 2.289 / 0 | 1.662 | 0 / 0 / 0 | — | — |
| measure-contact/thin-wall | diverged | 2 (archive) | simulated time | 24 | 0.875 / 0.02487 | 0.4128 | 30 / 0.1153 | 46.48 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-contact/thin-wall --takes 21` |
| measure-constraints/legacy-movers | diverged | 2 (archive) | simulated time, partial (PH196/196) | 1 | 0.8251 / 0.8251 | 43.1 | 2.706 / 2.761 | 0.9842 | 195 / 0 / 0 | — | — |
| measure-constraints/alignment | diverged | 2 (archive) | simulated time, partial (PH195/196) | 1 | 0.8151 / 0.8151 | 170.9 | 3.6 / 4.437 | 0.25 | 195 / 0 / 0 | — | — |
| shapes/cornerwedge-on-cornerwedge | diverged | 2 | simulated time | 1 | 0.8055 / 0.009568 | 1.187 | 75.15 / 1.21 | 0.5588 | 0 / 0 / 0 | — | — |
| gravity/spin-oblique | diverged | 2 | simulated time, partial (PH77/78) | 1 | 0.8015 / 0.395 | 22.63 | 2.452 / 1.193 | 1.033 | 0 / 0 / 0 | — | — |
| measure-contact/moving-base | diverged | 2 | simulated time | 1 | 0.7829 / 0.03847 | 0.1601 | 25.34 / 0.0069 | 0.6642 | 0 / 0 / 0 | — | — |
| kinematic/velocity-drag-free | diverged | 2 | simulated time | 1 | 0.7764 / 0.6904 | 0.01955 | 3.266 / 0.001225 | 0.252 | 0 / 0 / 0 | — | — |
| friction/ramp-threshold-low | diverged | 2 | simulated time | 1 | 0.7606 / 0.6896 | 0.01785 | 3.234 / 0.001682 | 0.5334 | 0 / 0 / 0 | — | — |
| perf-baseline/pile-3000-fall | diverged | 3 | simulated time | 120 | 0.7492 / 0.0003732 | 0.1651 | 19.28 / 0.1553 | 1.093 | 0 / 0 / 0 | High host load (100% CPU) | — |
| limits/destroy-height-write | diverged | 2 | simulated time, partial (PH45/46) | 1 | 0.7357 / 0 | 0 | 2.453 / 0 | 0.7357 | 1 / 0 / 0 | — | — |
| limits/very-light | diverged | 2 | simulated time, partial (PH111/112) | 2 | 0.6877 / 0.00745 | 0.5402 | 23.41 / 0.04003 | 0.6847 | 0 / 0 / 0 | — | — |
| perf-baseline/pile-0001-fall | diverged | 3 | simulated time | 120 | 0.6812 / 0.0002253 | 0.01917 | 38.07 / 0.02114 | 0.5314 | 0 / 0 / 0 | High host load (100% CPU) | — |
| assemblies/anchor-moving-tip | diverged | 2 | simulated time | 10 | 0.654 / 0.2316 | 0 | 2.453 / 0 | 0.654 | 0 / 0 / 0 | — | — |
| drop/ball-scale-face | diverged | 2 | simulated time | 5 | 0.6369 / 0.02308 | 0 | 66.87 / 0 | 1.839 | 13 / 4 / 0 | — | — |
| perf/pile-100 | diverged | 2 | simulated time, partial (PH300/300) | 45 | 0.6364 / 0.5896 | 5.899 | 63.92 / 2.914 | 0.684 | 0 / 0 / 0 | High host load (100% CPU) | — |
| assemblies/break-weld-in-flight | diverged | 2 | simulated time | 1 | 0.6249 / 0.6249 | 3.75 | 0.9653 / 0.002499 | 4.278 | 0 / 0 / 0 | — | — |
| bounce/materials-plastic | diverged | 2 | simulated time | 1 | 0.6165 / 0.01274 | 0 | 5.84 / 0 | 0.31 | 0 / 0 / 0 | — | — |
| bounce/materials-salt | diverged | 2 (archive) | simulated time | 6 | 0.6165 / 0.03618 | 0 | 25.18 / 0 | 0.8788 | 0 / 0 / 0 | — | — |
| bounce/weights-both-zero | diverged | 2 | simulated time | 23 | 0.6165 / 3.58e-7 | 0 | 1.635 / 0 | 0.8993 | 0 / 0 / 0 | — | — |
| bounce/materials-limestone | diverged | 2 | simulated time | 1 | 0.5995 / 0.00816 | 0 | 17.56 / 0 | 0.4366 | 0 / 0 / 0 | — | — |
| measure-contact/client/step-flight | diverged | 2 (archive) | verified 60 Hz | 1 | 0.5961 / 0.09757 | 0.2998 | 1.635 / 0.01916 | 0 | 107 / 0 / 0 | — | — |
| kinematic/descending-floor | diverged | 2 | simulated time | 1 | 0.5926 / 0.01458 | 0.4863 | 40.39 / 0.03219 | 1.217 | 0 / 0 / 0 | — | — |
| limits/destroy-height-default | diverged | 2 | simulated time, partial (PH46/46) | 6 | 0.5723 / 0 | 0 | 2.453 / 0 | 0.6949 | 1 / 0 / 0 | — | — |
| perf/pile-10 | diverged | 2 | simulated time, partial (PH300/300) | 45 | 0.5715 / 0.06461 | 0.7515 | 53.14 / 0.8142 | 0.608 | 0 / 0 / 0 | High host load (100% CPU) | — |
| drop/cornerwedge-edge-low | diverged | 2 | simulated time | 2 | 0.5702 / 0.5702 | 12.4 | 13.09 / 13.43 | 0.2837 | 0 / 0 / 0 | — | — |
| limits/thin-wall-starting-phase | diverged | 2 | simulated time, partial (PH27/28) | 1 | 0.5643 / 0.1258 | 16.32 | 239.7 / 0.6458 | 0.4981 | 0 / 0 / 0 | — | — |
| friction/slide-marble | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.5623 / 0.2906 | 0.02282 | 9.989 / 0.002584 | 0.5581 | 0 / 0 / 0 | — | — |
| friction/slide-mud | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.5587 / 0.09919 | 0.01823 | 22.34 / 0.002268 | 0.544 | 0 / 0 / 0 | — | — |
| measure-contact/client/moving-base | diverged | 2 (archive) | verified 60 Hz | 1 | 0.5482 / 0.04259 | 0.1213 | 26.19 / 0.006649 | 0.7118 | 0 / 0 / 0 | — | — |
| measure-humanoid/client/traction-inertia | diverged | 2 | verified 60 Hz | 0 | 0.5468 / 0.3198 | 2.547 | 8.22 / 1.105 | 0 | 158 / 0 / 0 | — | — |
| limits/destroy-height-assembly | diverged | 2 | simulated time, partial (PH54/55) | 1 | 0.5314 / — | 0 | 2.453 / 0 | 1.012 | 2 / 0 / 0 | — | — |
| perf-baseline/client/pile-0100-fall | diverged | 3 | simulated time, partial (PH119/120) | 119 | 0.5303 / 0.00524 | 1.562 | 35.26 / 0.5702 | 0.5708 | 0 / 0 / 0 | High host load (100% CPU) | — |
| measure-constraints/velocity-movers | diverged | 2 (archive) | simulated time | 1 | 0.5284 / 0.5284 | 16.57 | 0.49 / 0.4107 | 0.2105 | 195 / 0 / 0 | — | — |
| machines/part-fit-preview | diverged | 2 | verified 60 Hz | 1 | 0.5268 / 0.01178 | 6.226 | 63.29 / 1.864 | 0 | 7 / 3 / 0 | — | — |
| measure-constraints/joint-axes | diverged | 2 (archive) | simulated time, partial (PH196/196) | 1 | 0.5242 / 0.2549 | 46.09 | 1.019 / 1.74 | 0.5849 | 195 / 0 / 0 | — | — |
| limits/wall-thick-fast | diverged | 2 | simulated time, partial (PH37/38) | 1 | 0.5125 / 0.5125 | 46.52 | 0.8482 / 1.366 | 0.00000575 | 0 / 0 / 0 | — | — |
| measure-contact/slide-grid | diverged | 2 (archive) | simulated time, partial (PH109/110) | 1 | 0.5017 / 0.08555 | 0.01273 | 3.36 / 0.001129 | 0.5017 | 0 / 0 / 0 | — | — |
| measure-humanoid/height-down | diverged | 2 | simulated time, partial (PH91/92) | 0 | 0.4948 / 0.05325 | 0 | 10.42 / 0 | 0.3108 | 120 / 0 / 0 | — | — |
| measure-humanoid/client/death-collision | diverged | 2 (archive) | verified 60 Hz | 0 | 0.4881 / 0.3866 | 5.989 | 6.695 / 1.712 | 0 | 401 / 0 / 0 | — | — |
| friction/slide-forcefield | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.4769 / 0.1198 | 0.02661 | 9.916 / 0.005391 | 0.3566 | 0 / 0 / 0 | — | — |
| friction/slide-fabric | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.4746 / 0.1074 | 0.01991 | 7.967 / 0.002635 | 0.3523 | 0 / 0 / 0 | — | — |
| friction/slide-glacier | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.4699 / 0.3026 | 0.01717 | 7.483 / 0.002722 | 0.1979 | 0 / 0 / 0 | — | — |
| measure-humanoid/jump-gravity | diverged | 2 (archive) | simulated time, partial (PH318/318) | 2 | 0.4462 / 0.0000076 | 0 | 25.36 / 0 | 0.3169 | 347 / 0 / 0 | — | — |
| movers/legacy-default-gains | diverged | 2 | simulated time | 1 | 0.4458 / 0.00179 | 0 | 26.29 / 0 | 0.4558 | 0 / 0 / 0 | — | — |
| drop/wedge-edge-low | diverged | 2 | simulated time | 8 | 0.4436 / 0.09144 | 4.274 | 31.98 / 7.556 | 0.1744 | 0 / 0 / 0 | — | — |
| measure-constraints/rocket-propulsion | diverged | 2 | simulated time | 6 | 0.4401 / 0.4401 | 2.93 | 3.929 / 0.07112 | 6.778 | 207 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture measure-constraints/rocket-propulsion --takes 21` |
| friction/slide-concrete | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.4312 / 0.2184 | 0.06572 | 7.453 / 0.2884 | 0.2903 | 0 / 0 / 0 | — | — |
| filters/solid-touch-ended | diverged | 2 | simulated time, partial (PH87/88) | 3 | 0.4304 / 0.03888 | 0.425 | 31.96 / 1.082 | 0.4621 | 14 / 0 / 0 | — | — |
| drop/wedge-corner-low | diverged | 2 | simulated time, partial (PH77/78) | 1 | 0.4298 / 0.4298 | 11.09 | 16.94 / 6.272 | 0.235 | 0 / 0 / 0 | — | — |
| shapes/wedge-on-wedge | diverged | 2 | simulated time | 1 | 0.4282 / 0.004534 | 0.4686 | 32.54 / 0.03121 | 0.2033 | 0 / 0 / 0 | — | — |
| gravity/shared-clock-sizes | diverged | 2 | simulated time, partial (PH28/29) | 1 | 0.4282 / 0.4282 | 0 | 1.635 / 0 | 1.213 | 0 / 0 / 0 | — | — |
| measure-contact/sleep-gravity | diverged | 2 | simulated time, partial (PH210/210) | 1 | 0.4242 / 0.4242 | 0.1901 | 0.7 / 0.1948 | 0.1665 | 208 / 0 / 1 | — | — |
| measure-constraints/driven-joints | diverged | 2 (archive) | simulated time, partial (PH195/196) | 1 | 0.4184 / 0.4096 | 38.45 | 5.25 / 2.829 | 0.4786 | 195 / 0 / 0 | — | — |
| bounce/ball-on-ball-centred | diverged | 2 | simulated time, partial (PH64/65) | 5 | 0.4039 / 0.4039 | 0 | 16.36 / 0 | 0.4062 | 0 / 0 / 0 | — | — |
| filters/no-collision-released | diverged | 2 | simulated time | 1 | 0.3925 / 0.009256 | 0.3964 | 16.71 / 0.5024 | 0.3368 | 0 / 0 / 0 | — | — |
| perf-baseline/pile-1000-fall | diverged | 3 | simulated time | 120 | 0.3829 / 0.005142 | 1.566 | 23.75 / 0.5584 | 0.5532 | 0 / 0 / 0 | High host load (100% CPU) | — |
| friction/slide-ceramictiles | diverged | 2 (archive) | simulated time | 1 | 0.3798 / 0.1019 | 0.02559 | 7.416 / 0.303 | 0.3839 | 0 / 0 / 0 | — | — |
| friction/slide-carpet | diverged | 2 (archive) | simulated time | 1 | 0.3781 / 0.08088 | 0.01406 | 7.432 / 0.002502 | 0.3508 | 0 / 0 / 0 | — | — |
| events/touch-phases | diverged | 2 (archive) | simulated time, partial (PH22/23) | 18 | 0.375 / 0.25 | 0 | 7.5 / 0 | 0.3 | 5 / 0 / 0 | — | — |
| friction/slide-leather | diverged | 2 (archive) | simulated time | 1 | 0.3727 / 0.08399 | 0.01569 | 22.23 / 0.002402 | 0.5387 | 0 / 0 / 0 | — | — |
| stacking/pyramid-five | diverged | 2 (archive) | simulated time | 1 | 0.3714 / 0.2277 | 0.2477 | 11.44 / 0.2834 | 0.09538 | 0 / 0 / 0 | — | — |
| friction/slide-ice | diverged | 2 (archive) | simulated time | 1 | 0.3647 / 0.3303 | 0.01469 | 3.266 / 0.002937 | 0.6032 | 0 / 0 / 0 | — | — |
| friction/slide-ground | diverged | 2 (archive) | simulated time | 1 | 0.3603 / 0.09536 | 0.1731 | 19.66 / 0.0634 | 0.4637 | 0 / 0 / 0 | — | — |
| rolling/ball-floor | diverged | 2 | simulated time | 1 | 0.3494 / 0.01214 | 10.08 | 0.4903 / 0.009935 | 0.3495 | 0 / 0 / 0 | — | — |
| events/explosion-pulse | diverged | 2 | simulated time, partial (PH7/8) | 4 | 0.3427 / 0.3427 | 128.9 | 16.45 / 42.84 | 0.3427 | 32 / 0 / 0 | — | — |
| friction/slide-smoothplastic | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.3422 / 0.2111 | 0.09205 | 3.272 / 0.3862 | 0.557 | 0 / 0 / 0 | — | — |
| friction/slide-pavement | diverged | 2 (archive) | simulated time | 1 | 0.3421 / 0.2276 | 0.02894 | 3.273 / 0.3787 | 0.2214 | 0 / 0 / 0 | — | — |
| friction/slide-cardboard | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.3387 / 0.1061 | 0.02377 | 4.769 / 0.004448 | 0.3332 | 0 / 0 / 0 | — | — |
| filters/groups-collide | diverged | 2 | simulated time, partial (PH84/85) | 14 | 0.3378 / 0.3365 | 9.602 | 9.914 / 10.14 | 0.4098 | 0 / 0 / 0 | — | — |
| friction/slide-plaster | diverged | 2 (archive) | simulated time | 1 | 0.3374 / 0.1986 | 0.02959 | 3.273 / 0.3758 | 0.3549 | 0 / 0 / 0 | — | — |
| rolling/ball-slope-shallow | diverged | 2 | simulated time | 1 | 0.3369 / 0.07603 | 12.75 | 2.764 / 0.1454 | 0.2699 | 0 / 0 / 0 | — | — |
| friction/slide-glass | diverged | 2 (archive) | simulated time | 1 | 0.3348 / 0.1836 | 0.09174 | 3.273 / 0.3844 | 0.2905 | 0 / 0 / 0 | — | — |
| measure-constraints/alignment-gains | diverged | 2 | simulated time, partial (PH111/112) | 1 | 0.3324 / 0.2336 | 13.19 | 67.51 / 18.03 | 1.639 | 111 / 0 / 0 | — | — |
| friction/slide-cobblestone | diverged | 2 (archive) | simulated time | 1 | 0.3303 / 0.117 | 1.586 | 5.241 / 2.594 | 0.36 | 0 / 0 / 0 | — | — |
| friction/slide-roofshingles | diverged | 2 (archive) | simulated time | 1 | 0.3277 / 0.1369 | 0.01538 | 3.274 / 0.002435 | 0.3155 | 0 / 0 / 0 | — | — |
| rolling/ball-wall | diverged | 2 | simulated time | 1 | 0.3241 / 0.3241 | 7.991 | 7.168 / 3.861 | 0.3493 | 0 / 0 / 0 | — | — |
| perf-baseline/pile-0100-fall | diverged | 3 | simulated time | 120 | 0.3197 / 0.00433 | 1.559 | 45.45 / 0.5589 | 0.5927 | 0 / 0 / 0 | High host load (100% CPU) | — |
| limits/very-heavy | diverged | 2 | simulated time, partial (PH111/112) | 1 | 0.3182 / 0.03633 | 1.653 | 22.96 / 1.86 | 0.6131 | 0 / 0 / 0 | — | — |
| measure-constraints/axis-and-defaults | diverged | 2 (archive) | simulated time, partial (PH128/128) | 1 | 0.3167 / 0.3167 | 180 | 0.77 / 998.2 | 0.15 | 127 / 0 / 0 | — | — |
| friction/slide-brick | diverged | 2 (archive) | simulated time | 1 | 0.3155 / 0.08783 | 0.02124 | 3.266 / 0.00252 | 0.3165 | 0 / 0 / 0 | — | — |
| friction/slide-granite | diverged | 2 (archive) | simulated time | 1 | 0.3148 / 0.08486 | 0.01588 | 3.274 / 0.002427 | 0.2927 | 0 / 0 / 0 | — | — |
| friction/slide-slate | diverged | 2 (archive) | simulated time | 1 | 0.3148 / 0.08486 | 0.01588 | 3.274 / 0.002429 | 0.2212 | 0 / 0 / 0 | — | — |
| friction/slide-pebble | diverged | 2 (archive) | simulated time | 1 | 0.3148 / 0.08413 | 0.01549 | 3.274 / 0.002326 | 0.2367 | 0 / 0 / 0 | — | — |
| measure-humanoid/client/upright-response | diverged | 2 (archive) | verified 60 Hz | 0 | 0.31 / 0.1227 | 2.731 | 23.4 / 6.198 | 0 | 125 / 0 / 0 | — | — |
| friction/slide-foil | diverged | 2 (archive) | simulated time | 1 | 0.3073 / 0.07974 | 0.01549 | 3.266 / 0.00214 | 0.25 | 0 / 0 / 0 | — | — |
| drop/cylinder-corner-low | diverged | 2 | simulated time | 1 | 0.3054 / 0.08723 | 5.728 | 29.55 / 4.521 | 0.2974 | 0 / 0 / 0 | — | — |
| friction/slide-grass | diverged | 2 (archive) | simulated time | 1 | 0.3045 / 0.08921 | 0.01482 | 3.266 / 0.002336 | 0.4931 | 0 / 0 / 0 | — | — |
| friction/slide-woodplanks | diverged | 2 (archive) | simulated time | 1 | 0.3042 / 0.1057 | 0.0422 | 3.273 / 0.05682 | 0.3129 | 0 / 0 / 0 | — | — |
| bounce/materials-foil | diverged | 2 | simulated time | 11 | 0.3032 / 0.001899 | 0 | 22.71 / 0 | 0.9197 | 0 / 0 / 0 | — | — |
| friction/slide-salt | diverged | 2 (archive) | simulated time | 1 | 0.3011 / 0.105 | 0.01643 | 3.273 / 0.002129 | 0.9484 | 0 / 0 / 0 | — | — |
| friction/slide-basalt | diverged | 2 (archive) | simulated time | 1 | 0.3008 / 0.1076 | 0.02679 | 3.266 / 0.002512 | 0.2916 | 0 / 0 / 0 | — | — |
| kinematic/conveyor-forward | diverged | 2 | simulated time, partial (PH109/110) | 1 | 0.3005 / 0.1739 | 0.04586 | 10.34 / 0.00688 | 0.2709 | 0 / 0 / 0 | — | — |
| friction/side-push-concrete | diverged | 2 | simulated time, partial (PH111/112) | 1 | 0.2965 / 0.09103 | 0.01057 | 5.428 / 0.005548 | 0.3283 | 0 / 0 / 0 | — | — |
| bounce/custom-inelastic | diverged | 2 | simulated time, partial (PH102/103) | 3 | 0.2963 / 5.96e-7 | 0 | 0.8175 / 0 | 0.8345 | 0 / 0 / 0 | — | — |
| bounce/custom-partial | diverged | 2 | simulated time | 20 | 0.2963 / 0.001687 | 0 | 0.8175 / 0 | 0.8175 | 0 / 0 / 0 | — | — |
| friction/slide-asphalt | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.2917 / 0.0891 | 0.02124 | 3.266 / 0.002409 | 0.3281 | 0 / 0 / 0 | — | — |
| friction/slide-clayrooftiles | diverged | 2 (archive) | simulated time | 1 | 0.291 / 0.1019 | 0.02887 | 6 / 0.3787 | 0.3855 | 0 / 0 / 0 | — | — |
| measure-humanoid/traction-law | diverged | 2 (archive) | simulated time, partial (PH69/69) | 0 | 0.2908 / 0.2761 | 2.547 | 20.43 / 1.105 | 36.52 | 68 / 0 / 0 | — | Final range across 2 takes. Needs more takes. `node tools/physics/run.mjs capture measure-humanoid/traction-law --takes 21` |
| friction/slide-snow | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.2903 / 0.1056 | 0.0148 | 3.274 / 0.00212 | 0.2297 | 0 / 0 / 0 | — | — |
| friction/spinning-top-rough | diverged | 2 | simulated time, partial (PH169/170) | 169 | 0.2872 / 0.2313 | 82.13 | 3.238 / 7.355 | 0.2863 | 0 / 0 / 0 | — | 1 of 2 outcome 1, 1 of 2 outcome 2. Needs more takes. `node tools/physics/run.mjs capture friction/spinning-top-rough --takes 21` |
| assemblies/two-compounds-weldconstraint | diverged | 2 | simulated time, partial (PH77/78) | 1 | 0.287 / 0.2715 | 9.665 | 5.934 / 0.2195 | 0.2769 | 0 / 0 / 0 | — | — |
| stacking/tower-five | diverged | 2 (archive) | simulated time | 1 | 0.2856 / 0.1933 | 0.04815 | 11.47 / 0.1475 | 0.06734 | 0 / 0 / 0 | — | — |
| drop/truss-flat-low | diverged | 2 | simulated time | 1 | 0.2852 / 0.003586 | 0.0527 | 22.97 / 0.01115 | 0.1942 | 0 / 0 / 0 | — | — |
| friction/slide-leafygrass | diverged | 2 (archive) | simulated time | 1 | 0.2842 / 0.09707 | 0.01479 | 3.274 / 0.002336 | 0.4586 | 0 / 0 / 0 | — | — |
| drop/block-flat-low | diverged | 2 | simulated time | 5 | 0.2787 / 0.003523 | 0.4114 | 20.66 / 0.09055 | 0.09197 | 0 / 0 / 0 | — | — |
| measure-constraints/applied-forces | diverged | 2 (archive) | simulated time | 1 | 0.2742 / 0.2742 | 6.495 | 0.4289 / 0.06729 | 0.5499 | 195 / 0 / 0 | — | — |
| measure-humanoid/air-braking | diverged | 2 (archive) | simulated time, partial (PH77/78) | 0 | 0.2668 / 0.2667 | 48.56 | 11.74 / 12.96 | 0.5334 | 119 / 0 / 0 | — | — |
| filters/enable-floor | diverged | 2 | simulated time | 13 | 0.2659 / 0.009256 | 0.4307 | 14.2 / 0.6701 | 0.3368 | 9 / 0 / 0 | — | — |
| friction/weights-floor-dominant | diverged | 2 | simulated time | 1 | 0.2655 / 0.2512 | 0.01723 | 8.009 / 0.001609 | 0.3829 | 0 / 0 / 0 | — | — |
| kinematic/conveyor-reverse | diverged | 2 | simulated time, partial (PH109/110) | 1 | 0.2591 / 0.1669 | 0.04003 | 10.34 / 0.007964 | 0.25 | 0 / 0 / 0 | — | — |
| perf-baseline/pile-0010-fall | diverged | 3 | simulated time, partial (PH119/120) | 119 | 0.258 / 0.004979 | 1.616 | 9.952 / 0.6176 | 0.6395 | 0 / 0 / 0 | High host load (100% CPU) | — |
| measure-constraints/slack-winch | diverged | 2 | simulated time, partial (PH180/180) | 3 | 0.2521 / 0.2437 | 0 | 2.25 / 0 | 1.516 | 178 / 0 / 1 | — | — |
| friction/slide-wood | diverged | 2 (archive) | simulated time | 1 | 0.251 / 0.09 | 0.02729 | 3.266 / 0.002939 | 0.2009 | 0 / 0 / 0 | — | — |
| assemblies/two-compounds-weld | diverged | 2 | simulated time | 1 | 0.25 / 0.2399 | 6.353 | 0.02398 / 0.132 | 0.4089 | 0 / 0 / 0 | — | — |
| friction/slide-plastic | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.2485 / 0.08809 | 0.01571 | 9.853 / 0.002743 | 0.4949 | 0 / 0 / 0 | — | — |
| perf-baseline/client/pile-1000-fall | diverged | 3 | simulated time | 120 | 0.248 / 0.004144 | 1.566 | 34.01 / 0.559 | 0.3543 | 0 / 0 / 0 | High host load (100% CPU) | — |
| friction/weights-body-dominant | diverged | 2 | simulated time | 1 | 0.2464 / 0.006356 | 0.03414 | 13.6 / 0.003338 | 0.2532 | 0 / 0 / 0 | — | — |
| friction/slide-crackedlava | diverged | 2 (archive) | simulated time | 1 | 0.2403 / 0.089 | 0.01549 | 3.266 / 0.00239 | 0.3159 | 0 / 0 / 0 | — | — |
| games/putt-replay | diverged | 2 | verified 60 Hz | 8 | 0.2345 / 0.18 | 24.78 | 32.47 / 17.46 | 0 | 6 / 0 / 0 | — | — |
| drop/truss-edge-low | diverged | 2 | simulated time, partial (PH77/78) | 6 | 0.2335 / 0.1078 | 7.019 | 24.91 / 11.69 | 0.2779 | 0 / 0 / 0 | — | — |
| limits/wall-thin-slow | diverged | 2 | simulated time | 4 | 0.2333 / 0.1161 | 0.5767 | 20.97 / 0.03495 | 0.4068 | 0 / 0 / 0 | — | — |
| perf-baseline/client/pile-0010-fall | diverged | 3 | simulated time | 120 | 0.2275 / 0.004225 | 1.568 | 12.06 / 0.5647 | 0.703 | 0 / 0 / 0 | High host load (100% CPU) | — |
| bounce/ball-on-ball-unequal-radii | diverged | 2 | simulated time | 2 | 0.2264 / 0.1611 | 4.926 | 52.33 / 1.983 | 0.1023 | 0 / 0 / 0 | — | — |
| friction/spinning-top-slick | diverged | 2 | simulated time | 1 | 0.2249 / 0.2249 | 51.69 | 2.321 / 2.8 | 0.05459 | 0 / 0 / 0 | — | — |
| measure-contact/client/sleep-writes | diverged | 2 (archive) | verified 60 Hz | 1 | 0.2111 / 0.05597 | 0.02139 | 14.71 / 0.00852 | 0 | 1029 / 0 / 0 | — | — |
| drop/truss-corner-low | diverged | 2 | simulated time | 7 | 0.2065 / 0.01047 | 10.24 | 14.87 / 9.626 | 0.3397 | 0 / 0 / 0 | — | — |
| drop/cylinder-flat-low | diverged | 2 | simulated time | 1 | 0.2044 / 0.0801 | 13.7 | 6.428 / 27.66 | 0.09295 | 0 / 0 / 0 | — | — |
| kinematic/velocity-drag-wall | diverged | 2 | simulated time, partial (PH102/103) | 1 | 0.1944 / 0.08091 | 0.0235 | 25.64 / 0.007584 | 0.2458 | 0 / 0 / 0 | — | — |
| stacking/tower-two | diverged | 2 (archive) | simulated time | 1 | 0.1942 / 0.0782 | 0.006705 | 8.173 / 0.003135 | 0.03406 | 0 / 0 / 0 | — | — |
| friction/side-push-ice | diverged | 2 | simulated time | 1 | 0.1941 / 0.07866 | 0.007157 | 5.984 / 0.002442 | 0.2089 | 0 / 0 / 0 | — | — |
| friction/slide-rock | diverged | 2 (archive) | simulated time | 1 | 0.1871 / 0.1056 | 0.01985 | 3.264 / 0.002366 | 0.1832 | 0 / 0 / 0 | — | — |
| friction/slide-sand | diverged | 2 (archive) | simulated time | 1 | 0.176 / 0.06843 | 0.0149 | 3.266 / 0.001805 | 0.2615 | 0 / 0 / 0 | — | — |
| machines/passenger-elevator | diverged | 2 (archive) | simulated time | 215 | 0.1697 / 0.01258 | 0.03793 | 15.11 / 0.01529 | 0.1669 | 1 / 0 / 0 | — | — |
| measure-contact/sleep-writes | diverged | 2 | simulated time, partial (PH1029/1030) | 1 | 0.1681 / 0.05258 | 0.02235 | 6.259 / 0.007401 | 0.1794 | 1029 / 0 / 0 | — | — |
| drop/cylinder-edge-low | diverged | 2 | simulated time, partial (PH77/78) | 1 | 0.1669 / 0.02755 | 3.676 | 10.7 / 6.286 | 0.1724 | 0 / 0 / 0 | — | — |
| sleep/rest | diverged | 2 | simulated time | 1 | 0.1601 / 0.007302 | 0.079 | 8.171 / 0.01337 | 0.126 | 0 / 0 / 0 | — | — |
| sleep/wake-gravity | diverged | 2 | simulated time | 1 | 0.1601 / 0.007302 | 0.079 | 0.8175 / 0.01338 | 0.1117 | 0 / 0 / 0 | — | — |
| characters/tethered-prop-preview | diverged | 2 | verified 60 Hz | 11 | 0.1601 / 0.003809 | 0.00001488 | 0.8175 / 0 | 0 | 2 / 0 / 0 | — | — |
| characters/cape-gust | diverged | 2 | verified 60 Hz | 1 | 0.1588 / 0.1439 | 23.87 | 3.106 / 12.24 | 0 | 6 / 0 / 0 | — | — |
| friction/diagonal-slide | diverged | 2 | simulated time | 1 | 0.1588 / 0.08323 | 0.01679 | 9.234 / 0.001862 | 0.347 | 0 / 0 / 0 | — | — |
| gravity/zero-gravity | diverged | 2 | simulated time | 2 | 0.1566 / 0.03481 | 0 | 0 / 0 | 0.1357 | 0 / 0 / 0 | — | — |
| events/touch-pair-order | diverged | 2 (archive) | simulated time, partial (PH15/16) | 4 | 0.15 / 0.15 | 0 | 0 / 0 | 0.6 | 13 / 0 / 0 | — | — |
| measure-constraints/rocket-steering | diverged | 2 (archive) | simulated time, partial (PH83/84) | 6 | 0.15 / 0 | 0 | 0 / 0 | 0.15 | 89 / 0 / 0 | — | — |
| limits/overlap-deep | diverged | 2 | simulated time | 1 | 0.1454 / 0.0002152 | 0.001165 | 0 / 0 | 0.1379 | 0 / 0 / 0 | — | — |
| perf-baseline/client/walk-200 | diverged | 3 | simulated time | 1 | 0.1254 / 0.03362 | 8.889 | 9 / 9.006 | 0.094 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/walk-200 | diverged | 3 | simulated time | 1 | 0.1254 / 0.0241 | 8.889 | 9 / 9.006 | 0.0741 | 0 / 0 / 0 | High host load (100% CPU) | — |
| events/pair-filter | diverged | 2 (archive) | simulated time, partial (PH20/20) | 5 | 0.1246 / 0.1246 | 0 | 6 / 0 | 0.225 | 14 / 0 / 0 | — | — |
| gravity/quarter-gravity | diverged | 2 | simulated time | 5 | 0.1226 / 0.1226 | 0 | 0.6131 / 0 | 0.2154 | 0 / 0 / 0 | — | — |
| vehicles/garage-rollers | diverged | 2 (archive) | verified 60 Hz | 1 | 0.1192 / 0.07768 | 179 | 16.02 / 33.7 | 0 | 2 / 0 / 2 | High host load (100% CPU) | — |
| friction/slide-neon | diverged | 2 (archive) | simulated time | 1 | 0.1187 / 0.1185 | 0.02874 | 5.114 / 0.004911 | 0.3974 | 0 / 0 / 0 | — | — |
| drop/cornerwedge-flat-low | diverged | 2 | simulated time, partial (PH77/78) | 4 | 0.1168 / 0.02556 | 0.6641 | 21.76 / 0.1288 | 0.006173 | 0 / 0 / 0 | — | — |
| friction/slide-corrodedmetal | diverged | 2 (archive) | simulated time, partial (PH65/66) | 1 | 0.1161 / 0.0988 | 0.02583 | 3.267 / 0.002979 | 0.3433 | 0 / 0 / 0 | — | — |
| measure-humanoid/rig-comparison | diverged | 2 | simulated time | 1 | 0.116 / 0.00006723 | 0.0002453 | 26.17 / 0.00004584 | 0.06667 | 174 / 0 / 0 | — | — |
| perf-baseline/client/pile-0001-fall | diverged | 3 | simulated time | 120 | 0.1124 / 0.0001979 | 0.009256 | 0.8175 / 0.0008916 | 0.6113 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/client/pile-3000-fall | diverged | 3 | simulated time | 120 | 0.1022 / 0.0009171 | 0.005754 | 33.97 / 0.000672 | 0.667 | 0 / 0 / 0 | High host load (100% CPU) | — |
| movers/loaded-platform | diverged | 2 | simulated time | 1 | 0.1021 / 0.1021 | 0 | 0.1238 / 0 | 0.03719 | 0 / 0 / 0 | — | — |
| limits/long-cylinder-containment | diverged | 2 | simulated time, partial (PH74/75) | 1 | 0.1012 / 0.1011 | 173.2 | 0 / 0 | 0.003724 | 2 / 0 / 0 | — | — |
| measure-contact/recovery-clock | diverged | 2 | simulated time | 1 | 0.1 / 0.1 | 0 | 0 / 0 | 0.2 | 59 / 0 / 0 | — | — |
| measure-contact/client/rebound-threshold | diverged | 2 (archive) | verified 60 Hz | 1 | 0.0999 / 0.0999 | 0 | 0.0007493 / 0 | 0.7984 | 0 / 0 / 0 | — | — |
| drop/ball-flat-low | diverged | 2 | simulated time, partial (PH77/78) | 1 | 0.09878 / 0.01416 | 0 | 5.473 / 0 | 0.19 | 0 / 0 / 0 | — | — |
| measure-humanoid/yaw-cadence | diverged | 2 (archive) | simulated time | 0 | 0.09651 / 0.02919 | 2.656 | 2.393 / 1.531 | 0.12 | 40 / 0 / 0 | — | — |
| perf-baseline/client/walk-010 | diverged | 3 | simulated time | 180 | 0.09098 / 0.0241 | 1.629 | 2.417 / 0.353 | 0.07906 | 0 / 0 / 0 | High host load (100% CPU) | — |
| friction/spin-footprints | diverged | 2 | simulated time | 1 | 0.08537 / 0.0666 | 7.058 | 3.266 / 2 | 0.0007793 | 0 / 0 / 0 | — | — |
| perf-baseline/walk-010 | diverged | 3 | simulated time, partial (PH178/180) | 178 | 0.08528 / 0.06165 | 1.445 | 1.072 / 0.4249 | 0.06672 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/client/walk-050 | diverged | 3 | simulated time | 180 | 0.08429 / 0.01721 | 2.05 | 0.6689 / 0.3416 | 0.07598 | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/walk-050 | diverged | 3 | simulated time, partial (PH179/180) | 179 | 0.08404 / 0.01721 | 2.167 | 0.5005 / 0.296 | 0.08153 | 0 / 0 / 0 | High host load (100% CPU) | — |
| filters/sensor-no-listener | diverged | 2 | simulated time | 24 | 0.08333 / 0 | 0 | 0 / 0 | 0.175 | 0 / 0 / 0 | — | — |
| filters/sensor-can-touch-off | diverged | 2 | simulated time | 32 | 0.08333 / 0 | 0 | 0 / 0 | 0.1625 | 0 / 0 / 0 | — | — |
| filters/sensor-watched | diverged | 2 | simulated time | 8 | 0.08333 / 0 | 0 | 0 / 0 | 0.1625 | 2 / 0 / 0 | — | — |
| measure-contact/client/slide-grid | diverged | 2 (archive) | verified 60 Hz | 1 | 0.08244 / 0.08223 | 0.01709 | 4.638 / 0.001563 | 0 | 0 / 0 / 0 | — | — |
| core-review/world-roots-server | diverged | 2 | simulated time, partial (PH39/40) | 1 | 0.07322 / 0.05375 | 0 | 0.25 / 0 | 0.09695 | 0 / 0 / 0 | — | — |
| friction/slide-rubber | diverged | 2 (archive) | simulated time | 1 | 0.04817 / 0.04728 | 0.01372 | 3.438 / 0.001553 | 0.01256 | 0 / 0 / 0 | — | — |
| kinematic/sidewall-push | diverged | 2 | simulated time, partial (PH131/132) | 1 | 0.04501 / 0.001393 | 0.03501 | 0.003273 / 0.001845 | 0.09076 | 0 / 0 / 0 | — | — |
| movers/attachment-axes | diverged | 2 | simulated time | 1 | 0.04165 / 0.01688 | 1.649 | 1.003 / 0.2274 | 0.04125 | 0 / 0 / 0 | — | — |
| measure-humanoid/standing-onset | diverged | 2 (archive) | simulated time | 0 | 0.04155 / 0.0000076 | 0 | 36.45 / 0 | 0.274 | 203 / 0 / 0 | — | — |
| friction/weights-equal | diverged | 2 | simulated time, partial (PH94/95) | 1 | 0.03823 / 0.01563 | 0.02921 | 0.9147 / 0.001953 | 0.04011 | 0 / 0 / 0 | — | — |
| events/touch-sleep | diverged | 2 (archive) | simulated time | 1 | 0.03314 / 0.0002213 | 0 | 0.0996 / 0 | 0.2001 | 7 / 0 / 0 | — | — |
| sleep/cosmetic-and-density-writes | diverged | 2 | simulated time, partial (PH240/240) | 1 | 0.03064 / 0.01715 | 0.01439 | 3.269 / 0.001345 | 0.0008688 | 0 / 0 / 0 | — | — |
| measure-contact/sleep-speeds | diverged | 2 (archive) | simulated time | 1 | 0.03036 / 0.01762 | 1.577 | 0.003264 / 0.001502 | 0.03333 | 239 / 0 / 0 | — | — |
| measure-humanoid/client/yaw-cadence | diverged | 2 (archive) | verified 60 Hz | 0 | 0.02919 / 0.02919 | 0.0000808 | 0.000002489 / 0.0000114 | 0 | 40 / 0 / 0 | — | — |
| friction/weights-floor-zero | diverged | 2 | simulated time | 1 | 0.02752 / 0.02749 | 0.02115 | 1.157 / 0.00176 | 0.01 | 0 / 0 / 0 | — | — |
| kinematic/cframe-platform-horizontal | diverged | 2 | simulated time, partial (PH98/99) | 1 | 0.026 / 0.00139 | 0.01828 | 0.00328 / 0.001845 | 0.0325 | 0 / 0 / 0 | — | — |
| bounce/one-stud-boundary | diverged | 2 | simulated time | 1 | 0.02495 / 0.01666 | 0 | 0.7992 / 0 | 0.02495 | 0 / 0 / 0 | — | — |
| limits/containment-nearest-face | diverged | 2 | simulated time, partial (PH64/65) | 1 | 0.01832 / 0.01628 | 0.01632 | 0 / 0 | 0.06982 | 0 / 0 / 0 | — | — |
| measure-contact/sleep-free | diverged | 2 (archive) | simulated time | 2 | 0.01667 / 0.01667 | 0.702 | 0.064 / 0.03894 | 0.0125 | 209 / 0 / 0 | — | — |
| bounce/low-speed-cutoff | diverged | 2 | simulated time | 1 | 0.01663 / 0.003125 | 0 | 0.0007493 / 0 | 0.0499 | 0 / 0 / 0 | — | — |
| events/point-frame | diverged | 2 (archive) | verified 60 Hz | 0 | 0.01559 / 0.01559 | 0.2093 | 0 / 0.001196 | 0 | 0 / 0 / 0 | — | — |
| events/point-velocity | diverged | 2 | verified 60 Hz | 0 | 0.01559 / 0.01559 | 0.2092 | 0 / 0.001125 | 0 | 0 / 0 / 0 | — | — |
| kinematic/cframe-platform-vertical | diverged | 2 | simulated time | 1 | 0.015 / 0.0002936 | 0.01548 | 0.003274 / 0.001769 | 0.03588 | 0 / 0 / 0 | — | — |
| measure-contact/client/rebound-grid | diverged | 2 | verified 60 Hz | 4 | 0.01387 / 0.01387 | 0 | 0.032 / 0 | 0.4 | 0 / 0 / 0 | — | — |
| measure-contact/awake-count | diverged | 2 | simulated time, partial (PH90/90) | 3 | 0.0125 / 0.0125 | 0 | 0 / 0 | 0.05 | 89 / 0 / 0 | — | — |
| limits/thick-wall-speed-inversion | diverged | 2 | simulated time | 1 | 0.01081 / 0.00000548 | 0.1824 | 0.000001687 / 0.0001295 | 0.0004151 | 0 / 0 / 0 | — | — |
| friction/breakaway-one-percent | diverged | 2 | simulated time, partial (PH93/94) | 1 | 0.009513 / 0.009513 | 0.01349 | 0.01562 / 0.000572 | 0.009966 | 0 / 0 / 0 | — | — |
| limits/overlap-coincident | diverged | 2 | simulated time, partial (PH51/52) | 51 | 0.009362 / 0.0003435 | 0.008067 | 0 / 0 | 0.01273 | 0 / 0 / 0 | — | — |
| limits/overlap-tolerance | diverged | 2 | simulated time, partial (PH65/66) | 1 | 0.007265 / 2.4e-7 | 0 | 0 / 0 | 0.0007251 | 0 / 0 / 0 | — | — |
| measure-contact/client/sleep-speeds | diverged | 2 (archive) | verified 60 Hz | 1 | 0.00646 / 0.00646 | 0.1905 | 0.003443 / 0.0006449 | 0 | 239 / 0 / 0 | — | — |
| perf/pile-1000-resting | diverged | 2 | simulated time, partial (PH650/650) | 1 | 0.006137 / 0.006124 | 0.0367 | 0.06016 / 0.02262 | 0.002393 | 0 / 0 / 0 | High host load (100% CPU) | — |
| events/explosion-joints | diverged | 2 | simulated time | 4 | 0.006043 / 0.006043 | 0.8937 | 0 / 0.001602 | 0.006027 | 20 / 0 / 0 | — | — |
| events/explosion-shapes | diverged | 2 | simulated time | 4 | 0.004863 / 0.003647 | 0.7658 | 0.2917 / 0.802 | 0.01459 | 9 / 0 / 0 | — | — |
| sleep/drift-threshold-pair | diverged | 2 | simulated time, partial (PH169/170) | 1 | 0.004362 / 0.004362 | 0.007921 | 0.32 / 0.0006449 | 0.001371 | 0 / 0 / 0 | — | — |
| events/explosion-assemblies | diverged | 2 | simulated time | 4 | 0.003915 / 0.00009543 | 0.1551 | 0.125 / 0.1624 | 0.003915 | 12 / 0 / 0 | — | — |
| limits/spawn-inside-wall | diverged | 2 | simulated time, partial (PH69/70) | 14 | 0.003059 / 0.0009325 | 0.003665 | 0 / 0 | 0.002944 | 0 / 0 / 0 | — | — |
| measure-contact/client/sleep-gravity | diverged | 2 (archive) | verified 60 Hz | 1 | 0.001667 / 0.001667 | 0.09532 | 0.001992 / 0.001926 | 0 | 209 / 0 / 0 | — | — |
| measure-contact/client/overlap | diverged | 2 | verified 60 Hz | 1 | 0.001108 / 0.0000025 | 0.01601 | 0 / 0 | 0.009904 | 0 / 0 / 0 | — | — |
| measure-contact/client/recovery-clock | diverged | 2 | verified 60 Hz | 15 | 0.001082 / 0.00002885 | 0 | 0 / 0 | 0.3 | 59 / 0 / 0 | — | — |
| measure-contact/overlap | diverged | 2 | simulated time, partial (PH54/55) | 1 | 0.0006732 / 0.0000048 | 0.01601 | 0 / 0 | 0.001418 | 0 / 0 / 0 | — | — |
| seed/ball-drop | diverged | 2 | simulated time | 23 | 0.0004334 / 0.0004334 | 0 | 0.003264 / 0 | 0.5041 | 11 / 0 / 0 | High host load (100% CPU) | — |
| measure-contact/client/sleep-joints | diverged | 2 (archive) | verified 60 Hz | 3 | 0.00002956 / 0.00002956 | 0.00008338 | 0.0000329 / 0.000003279 | 0 | 209 / 0 / 0 | — | — |
| measure-contact/sleep-joints | diverged | 2 (archive) | simulated time, partial (PH209/210) | 4 | 0.00002956 / 0.00002956 | 0.00008338 | 0.0000329 / 0.000004593 | 0.000003098 | 209 / 0 / 0 | — | — |
| measure-humanoid/client/standing-onset | diverged | 2 | verified 60 Hz | 0 | 0.0000267 / 0.0000076 | 0 | 0.0004351 / 0 | 0 | 203 / 0 / 0 | — | — |
| limits/overlap-shallow | diverged | 2 | simulated time, partial (PH51/52) | 1 | 0.00001705 / 6.08e-8 | 0.00003597 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| seed/hinged-door | diverged | 2 | server PH0 only (cadence unavailable), partial (PH0/100) / client PH0 only (cadence unavailable), partial (PH0/100) | 0 | 0.00000191 / 0.00000191 | 0.00001124 | 0.0001033 / 0.00001177 | 0 | 0 / 0 / 0 | — | — |
| measure-contact/client/awake-count | diverged | 2 | verified 60 Hz | 3 | 0.000001 / 9e-7 | 0 | 0 / 0 | 0 | 89 / 0 / 0 | — | — |
| events/explosion-contact-shapes | diverged | 2 | verified 60 Hz | 2 | 0 / 0 | 0 | 0 / 0 | 0 | 5 / 2 / 1 | — | — |
| events/explosion-filters | diverged | 2 (archive) | verified 60 Hz | 2 | 0 / 0 | 0 | 0 / 0 | 0 | 4 / 0 / 2 | — | — |
| events/explosion-lifetime | diverged | 2 (archive) | verified 60 Hz | 165 | 0 / 0 | 0 | 0 / 0 | 0 | 7 / 1 / 0 | — | — |
| events/explosion-negative | diverged | 2 (archive) | simulated time, partial (PH5/6) | 4 | 0 / 0 | 0 | 0 / 0 | 0 | 6 / 0 / 0 | — | — |
| events/explosion-terrain | diverged | 2 | simulated time | 0 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/removal-phase | diverged | 2 (archive) | simulated time, partial (PH45/46) | 27 | 0 / 0 | 0 | 0 / 0 | 0 | 6 / 0 / 0 | — | — |
| measure-constraints/articulation-frames | diverged | 2 | simulated time | 1 | 0 / 0 | 178.9 | 0 / 4.217 | 0 | 0 / 0 / 0 | — | — |
| measure-constraints/joint-coordinate-reads | diverged | 2 | simulated time, partial (PH7/8) | 1 | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| measure-contact/client/sleep-free | diverged | 2 (archive) | verified 60 Hz | 5 | 0 / 0 | 0.0008982 | 0 / 0 | 0 | 209 / 0 / 0 | — | — |
| measure-humanoid/client/collision-mask-phases | diverged | 2 (archive) | verified 60 Hz | 1 | — / — | — | — / — | — | 72 / 0 / 0 | — | — |
| measure-humanoid/client/hip-levels | diverged | 2 | verified 60 Hz | 3 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/client/hip-root-anchor | diverged | 2 (archive) | verified 60 Hz | 0 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/client/leg-correction | diverged | 2 (archive) | verified 60 Hz | 3 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/client/step-dimensions | diverged | 2 | verified 60 Hz | 48 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/client/yaw-switch | diverged | 2 (archive) | verified 60 Hz | 6 | — / — | — | — / — | — | 47 / 0 / 0 | — | — |
| measure-humanoid/collision-mask-phases | diverged | 2 (archive) | simulated time, partial (PH72/73) | 1 | — / — | — | — / — | — | 72 / 0 / 0 | — | — |
| measure-humanoid/floor-pad-scan | diverged | 2 (archive) | simulated time, partial (PH199/199) | 12 | — / — | — | — / — | — | 198 / 0 / 0 | — | — |
| measure-humanoid/hip-root-anchor | diverged | 2 (archive) | simulated time, partial (PH32/32) | 0 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/ragdoll-threshold | diverged | 2 | simulated time, partial (PH42/42) | 2 | — / — | — | — / — | — | 163 / 0 / 2 | — | — |
| measure-humanoid/reach-dimensions | diverged | 2 (archive) | simulated time, partial (PH103/103) | 11 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/scaling-joint-owner | diverged | 2 | simulated time, partial (PH15/15) | 2 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/scaling-metadata | diverged | 2 (archive) | simulated time, partial (PH58/58) | 5 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/state-requests | diverged | 2 | simulated time, partial (PH143/143) | 24 | — / — | — | — / — | — | 142 / 0 / 0 | — | — |
| measure-humanoid/step-dimensions | diverged | 2 (archive) | simulated time, partial (PH144/145) | 48 | — / — | — | — / — | — | 0 / 0 / 0 | — | — |
| measure-humanoid/support-limits | diverged | 2 | simulated time, partial (PH75/75) | 1 | — / — | — | — / — | — | 74 / 0 / 0 | — | — |
| measure-humanoid/yaw-dwell | diverged | 2 (archive) | simulated time, partial (PH36/38) | 1 | — / — | — | — / — | — | 36 / 1 / 0 | — | — |
| measure-humanoid/yaw-switch | diverged | 2 (archive) | simulated time, partial (PH48/48) | 6 | — / — | — | — / — | — | 47 / 0 / 0 | — | — |
| movers/rocket-zero-budgets | diverged | 2 | simulated time, partial (PH11/12) | 3 | — / — | — | — / — | — | 4 / 0 / 0 | — | — |
| seed/spinning-cube | diverged | 2 | verified 60 Hz | 4 | 0 / 0 | 0.0000576 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/explosion-extent | within-spread | 2 (archive) | simulated time | — | 0 / 0 | 0 | 0 / 0 | 0 | 8 / 0 / 0 | — | — |
| events/touch-linked | within-spread | 2 (archive) | simulated time | — | 0 / 0 | 0 | 0 / 0 | 0 | 3 / 0 / 0 | — | — |
| events/touch-mute | within-spread | 2 (archive) | simulated time | — | 0 / 0 | 0 | 0 / 0 | 0 | 4 / 0 / 0 | — | — |
| limits/wall-thin-extreme | exact | 2 | simulated time | — | 0.0000122 / 0 | 0 | 0 / 0 | 0.0000122 | 0 / 0 / 0 | — | — |
| limits/wall-thin-fast | exact | 2 | simulated time | — | 5e-7 / 0 | 0 | 0 / 0 | 0.00002275 | 0 / 0 / 0 | — | — |
| core-review/world-roots-client | exact | 2 | verified 60 Hz | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/part-methods | exact | 2 (archive) | simulated time | — | 0 / 0 | 0 | 0 / 0 | 0 | 0 / 0 / 0 | — | — |
| events/touch-teleport | exact | 2 (archive) | simulated time | — | 0 / 0 | 0 | 0 / 0 | 0 | 5 / 0 / 0 | — | — |
| perf-baseline/client/empty | exact | 3 | PH0 checkpoint | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
| perf-baseline/empty | exact | 3 | PH0 checkpoint | — | — / — | — | — / — | — | 0 / 0 / 0 | High host load (100% CPU) | — |
