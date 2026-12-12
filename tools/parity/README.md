# Parity probes (`tools/parity`)

Differential tests comparing `r-engine` directly against a real Roblox client or server. Each script in `probes/` runs unmodified on both engines and prints canonical output lines; `expected/` stores the real engine's output, and the runner diffs them.

## Commands

```sh
node tools/parity/run.mjs                                # Run all client probes and print pass/diff table
node tools/parity/run.mjs task_order --diff              # Show line-by-line diff (- real engine, + r-engine)
node tools/parity/run.mjs --write-known                  # Update known.json with current diffs (preserves reasons)
node tools/parity/run.mjs ui_signals --r-interface <r-interface-dir>     # Run probes through r-interface's layer (its fonts and renderer)
node tools/parity/run.mjs --server                       # Run server-side probes (expected/server, known-server.json)
node tools/parity/run.mjs --loopback                     # Run paired client+server probes (expected/loopback, known-loopback.json)
node tools/parity/run.mjs --no-batch                     # Run each probe in an `r-engine run` process of its own
node tools/parity/run.mjs --lines actual.json             # Save every probe's lines and errors for a byte comparison

# Re-capture expected outputs after a Roblox update
R_ENGINE_PARITY_CAPTURE="<command>" node tools/parity/run.mjs --capture [probe ...]
```

`cargo test --release --test parity` enforces the exact same checks across client, server, and loopback sets: any line that previously matched must keep matching, any remaining discrepancy must be recorded in `known*.json`, and newly matching entries are flagged so you can remove them from `known*.json`.

- **One process:** r-engine's probes run as the jobs of one `r-engine run --batch` process (up to four at a time, one more for every twelve probes; each with its own engine, VM and `DataModel`, the arguments and the wall-clock cap an `r-engine run` of its own would have, and its harness text given with the job, so no file is written). A probe whose job did not end with a summary, as a run of its own does (because the job hit the cap or the batch crashed), runs again in a process of its own, so what is reported for it is what `--no-batch` reports. `--no-batch` runs every probe that way; `node --test tools/parity/test.mjs` (in `cargo test --test standalone`) checks both read the same.
- **`--server`:** Runs eligible probes with `--run-context server` (skipping device/renderer probes).
- **`--loopback`:** Runs paired probes (`probes/loopback/`) with `--run-context loopback`, testing server+client interaction in one session. The `character_tools` and `character_spawn` probes load the anchored floor from `places/baseplate.project.json` so their rigs stand at the same floor height as in the captures.

## Paired loopback probes

Each `probes/loopback/<name>.luau` file contains shared code at the top, followed by `--- server` and `--- client` sections. Each side executes the file with the other section blanked out (preserving line numbers in `@line:` errors) after `prelude.luau` and `loopback.luau`:
- Server code boots before the player joins; client code runs once client scripts start.
- `P.player()` returns the local player on the client, or waits for the first player to join on the server.
- `P.meet(Tag)` synchronizes both sides at a barrier and yields to a scheduler resumption point. Frame counts are tracked per side and never compared across processes.
- At completion, the server forwards its collected lines to the client, which outputs `server: <line>` followed by `client: <line>`.
- A probe of what only physics does (a seat) says `physics=on` on its parity line, and r-engine runs it with `--physics on`; a real session always has physics.
- Always capture loopback probes 3 times and keep only lines identical across all 3 runs, because cross-process frame phase jitter makes single-send frame counts noisy.

## Animation assets

A probe that plays an animation names a real asset, which the real engine fetches. A parity run (`run.mjs`, `cargo test --test parity`) serves each such id from `animations/<id>.rbxmx` instead, through r-engine's `--animations`, so it needs no asset access: a clip made for the tests with what the probes read of the asset. `animations/507766666.rbxmx` stands in for Roblox's R15 idle (`http://www.roblox.com/asset/?id=507766666`, the form a server fetches too): a looped KeyframeSequence of 4.3 s that moves the `LowerTorso` joint.

- **On the real asset:** `cargo test --test parity` also runs these probes without the stand-ins where the machine fetches the asset (the download worker writes it into the run's cache), and says on stderr which it could not compare; `node tools/parity/run.mjs --real-assets [--server]` does the same by hand.
- **A new asset:** a probe on an asset that has no stand-in yet gets one in the same commit, with the Length, Looped and posed joints its lines depend on.
- **Clips made for the tests:** `clips/<id>.rbxmx` (ids 7000000000000001 up, written by `clips/make.py`) are no asset's stand-ins: a probe whose line says `-- parity: clips` plays them by those ids, r-engine from that folder in every run (`--animations`), the capture from an asset pack that answers the ids offline (a running game refuses RegisterKeyframeSequence). `animation_clips.luau` measures packing, poses, easing, joints and the providers' copies on them.

## Authoring a probe

- **`prelude.luau` helpers:** `P.num` / `P.f32` (portable number formatting), `P.err` (strips chunk names and normalizes line numbers to `@12:`), `P.try` (prints call outcome), `P.rng` (isolated RNG so `Random` / `math.random` can be tested), `P.sync` (aligns to a scheduler resumption point). `print` escapes invalid UTF-8 and control bytes.
- **Values made at run time:** the compiler folds the constant fields of a local table that never escapes as it folds literals, so `K.Sub * K.One` from `local K = { ... }` is a compile-time constant; build the table with `table.clone({ ... })` for run-time values (`float_flush.luau`).
- **Avoid nondeterminism:** Never print table addresses, wall timings, or raw frame-time sums. Count frames instead of relying on exact boundary durations (use `0.04` or `0.06` s rather than `0.05` s, which falls on 3 x 60 Hz frames). Headless clients tick `PreRender` independently of simulation steps, so don't rely on `PreRender`-relative ordering.
- **Directive comments:**
  - `-- parity: identity=4` — run at script identity 4 (needed to write `ModuleScript.Source`); `r-engine` runs its harness at that identity too (`--identity 4`), and the scripts it starts at a game script's.
  - `context=edit` — run `r-engine` in its edit run context (`--mode edit --run-context edit`, a plugin's code) for a probe captured at identity 4, whose Plugin capability a game script lacks (`settings()`). Such a probe has no server capture. With `identity=2` it runs as a game script's code in that run (`--identity 2`), held to a plugin's capture (`edit_points_identity2`: Studio's edit session runs no identity-2 code).
  - `capture=studio` — a `context=edit` probe of what only Studio's edit session does (`logservice_edit`: how it logs; `edit_points`: where it runs deferred work), captured by hand: a local plugin (script identity 5) in a Studio edit session runs the probe's body as `run.mjs` wraps it (the prelude, `print` a collector) and leaves its lines in the place, twice in one session, kept where both agree. The plugin starts once Studio renders (on a hidden desktop that takes a few seconds; before it, `edit_points` reads no RenderStepped). `--capture` leaves it out.
  - `capture=hand` — a probe of what the capture command's engine does not have, such as a Studio beta's members (`particle_detail_warp`: a ParticleEmitter's Detail & Warp members, which no live client has), captured by hand in a Studio play test with the beta on: a LocalScript runs the probe's body as `run.mjs` wraps it (the prelude, `print` a collector), and the probe's opening comment and its expected file's header say where. `--capture` leaves it out, so a routine recapture keeps its file (recapture it by hand the same way), and `--server` runs only probes a server capture exists for, so it leaves it out too.
  - `timeout=<seconds>` — a probe captured with `ScriptContext:SetTimeout(<seconds>)` (at identity 4: a game script may not call it): `r-engine` runs it with `--script-timeout <seconds> --max-script-timeouts 0`. The probe calls `SetTimeout` itself in a `pcall` and sets it back to 0 (no timeout) at its end, as the capture session is shared.
  - `studio=false` — a probe of what a running game refuses that Studio allows (the capture's client and server are a running game): `r-engine` runs it with `--studio false`.
  - `flag=<name>` — enable an engine flag (e.g., `flag=FFlagEnableLoadModule` passes `--load-module` to `r-engine`). Server runs automatically pass `--load-string` to match server captures.
  - `topbar` — a probe of Roblox's top bar, captured at identity 2 on a rendered 1280 x 720 playing client running its core scripts (StarterScript), whose bar has a 58 px inset: `r-engine` runs it with the client profile `{"device":{"topbarInset":58,"viewport":[1280,720]}}`, and not on a server. `topbar=gamepad` is the same on a client whose only input is a gamepad (`{"device":{"kind":"gamepad",...}}`; the session's `--device-input gamepad`). The capture command runs no core scripts, so `--capture` leaves such a probe out; its expected file is captured by hand.
  - `r-interface-time=<s>` — how many seconds of game time `--r-interface` renders the probe for (5 by default): a probe that runs longer says so (style_motion: 30).
  - `clips` — a probe that plays `clips/`: its session replays an asset pack of the place and the clips (CharacterAutoLoads off: an offline server has no avatar's assets).
  - `place=studio` — capture on a place that holds what Studio puts into every place it opens (StarterPlayer's script folders, TextChatService's configurations), which a place file other tools wrote lacks; `r-engine` has them in every run.
  - `joints=off` — a paired probe whose place has `StarterPlayer.AvatarJointUpgrade` Disabled (characters rigged with Motor6Ds): the capture sets it in its place copy, and `r-engine` runs the project `places/joints-off.project.json` (`AvatarJointUpgrade_SerializedRollout`, the name a place file keeps it under) in place of the empty roots.
  - `web=off` — a paired probe whose session cannot reach Roblox's web, as no `r-engine` run can: the capture sends every request its server and client make to a closed port (`HTTPS_PROXY`), so each fails to connect, and its header says so. So a probe whose answer depends on the web (an avatar's appearance or how long it takes, a group's info) is captured with it: `loopback/character_appearance_offline`, `loopback/character_join`.
  - `core-scripts` — a paired probe whose real clients run their core scripts, as a live client does (r-engine runs none: what the probe reads is what it does in their place).
  - `-- parity: device=desktop rendered` — capture on a rendered 1920x1080 desktop client at device scale 1 (58 px top-bar inset); `r-engine` runs it with that screen (`--client-profile` with the inset, `--scale 1`). `--r-interface <checkout>` runs it through r-interface's layer instead (`R_INTERFACE_BIN` overrides the `r-interface` binary).
  - `device=phone` — capture on the sim's phone, a headless 844 x 390 touch-screen client (58 px top-bar inset); `r-engine` runs it with the client profile preset `phone` (that screen, touch input), and not on a server.
- Capture new probes twice and verify identical output before checking them in.
- A probe of what crosses between a server and its clients (remotes, replication, shared clocks) or how a value is packed to cross (JSON, buffers, attributes) goes into a group of `NETWORKING` in `tools/parity-page/collect.mjs`, the parity page's Networking category. `collect.test.mjs` fails when a `remote_*`, `replicat*` or `clients_*` probe is left out.

## Capture harness contract

`expected/*.txt` headers record the Roblox engine version and date. `--capture` executes `<R_ENGINE_PARITY_CAPTURE> <bodies.json> <outputs.json>`:
- Input: `[{"name", "body", "server"?}]`.
- Output: `{"engine", "date", "probes": {"<name>": {"ok", "lines", "error", "engine"?}}}`.
- Run client bodies at identity 2 (unless overridden) in a play client with `Workspace.SignalBehavior = Deferred`; run `"server": true` bodies as a server `Script` in `ServerScriptService` at identity 2.

