//! Differential tests against the real engine (tools/parity, README.md there): every probe with a captured expected
//! output runs through the built `r-engine`, and every expected line it does not print must be listed in known.json as a
//! known difference. A fix that makes a known line match passes too; `node tools/parity/run.mjs` says which entries
//! to remove. The server's set (expected/server, known-server.json) runs the same way with `--run-context server`, and the
//! paired set (probes/loopback: a server and its client in one play session; expected/loopback, known-loopback.json) with
//! `--run-context loopback`, each probe's two sides as its harness's Server and Client. The animation ids probes load play
//! the stand-in clips in tools/parity/animations (`--animations`), so no run needs asset access; where this machine fetches
//! the real assets, the probes that load them are also checked on those.

use std::{
    collections::HashSet,
    path::{Path, PathBuf},
    process::Command,
    sync::atomic::{AtomicU64, Ordering},
};

static SCRATCH_SEQ: AtomicU64 = AtomicU64::new(0);

/// What one probe printed against the real engine's lines: the expected lines, in order, and the ones r-engine did not
/// print (known differences included), each with the line r-engine printed in its place ([`differences`]).
struct Row {
    name: String,
    expected: Vec<String>,
    differ: Vec<(usize, Option<String>)>,
}

/// Writes what a set of probes printed to `$R_ENGINE_PARITY_RECORDS/probes-<set>.json`, for the parity page
/// (tools/parity-page): per probe `{name, total, missing, lines, differ}`, where `total` and `missing` count the
/// expected lines and those r-engine did not print, `lines` are the expected lines and `differ` lists the missing ones as
/// `[index, r-engine's line or null]`. Without the variable nothing is written.
fn record(set: &str, rows: &[Row]) {
    let Some(dir) = std::env::var_os("R_ENGINE_PARITY_RECORDS") else { return };
    let rows: Vec<serde_json::Value> = rows
        .iter()
        .map(|row| {
            serde_json::json!({
                "name": row.name,
                "total": row.expected.len(),
                "missing": row.differ.len(),
                "lines": row.expected,
                "differ": row.differ,
            })
        })
        .collect();
    let dir = PathBuf::from(dir);
    std::fs::create_dir_all(&dir).unwrap();
    std::fs::write(dir.join(format!("probes-{set}.json")), serde_json::to_string(&rows).unwrap()).unwrap();
}

fn scratch_dir(label: &str) -> PathBuf {
    let nanos = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap().as_nanos();
    let seq = SCRATCH_SEQ.fetch_add(1, Ordering::Relaxed);
    let dir = std::env::temp_dir().join(format!("r-engine-parity-{label}-{}-{nanos}-{seq}", std::process::id()));
    std::fs::create_dir_all(&dir).unwrap();
    dir
}

/// The wall-clock cap of a probe's second run, alone, after it hit its 60 s cap in the batch ([`run_batch`])
const RETRY_WALL_SECONDS: &str = "600";

/// Runs a batch of `r-engine run` jobs in one process so probes share compiled caches and run across worker threads.
///
/// A probe that hit its wall-clock cap (exit 124) ran out of the host's time, not its run's clock: on a loaded machine (8
/// CPUs shared with other builds while every probe of the batch runs at once) a busy probe such as `timeout_points` got so
/// little of a CPU that its 60 s of wall time ran out at its frame 119. Such a probe runs once more, alone, under a cap of
/// [`RETRY_WALL_SECONDS`]; one that hangs still fails, on that run.
fn run_batch(scratch: &Path, jobs: &[serde_json::Value]) -> Vec<serde_json::Value> {
    let mut results = run_batch_once(scratch, jobs, None);
    let capped: Vec<usize> = (0..results.len()).filter(|&index| results[index]["code"].as_i64() == Some(124)).collect();
    if capped.is_empty() || results.len() != jobs.len() {
        return results;
    }
    let retry: Vec<serde_json::Value> = capped
        .iter()
        .map(|&index| {
            let mut job = jobs[index].clone();
            let args = job["args"].as_array_mut().expect("a job's args");
            let cap = args.iter().position(|arg| arg == "--max-wall-seconds").expect("a probe job sets its wall-clock cap");
            args[cap + 1] = RETRY_WALL_SECONDS.into();
            eprintln!("{}: hit its wall-clock cap in the batch; running it again alone", job["id"]);
            job
        })
        .collect();
    for (index, result) in capped.into_iter().zip(run_batch_once(scratch, &retry, Some(1))) {
        assert_eq!(result["id"], jobs[index]["id"], "the retry's results come in its jobs' order");
        results[index] = result;
    }
    results
}

/// The order a batch's workers take its jobs in, as indices into `jobs`: a probe with a script timeout first, as it keeps its
/// worker busy until its work clock passes the limit, again and again (tools/parity/run.mjs `longestFirst`: timeout_points
/// takes 13.6 s of one core), so the batch ends when the longest probe does rather than that long after a worker reached it.
/// The others keep their order.
fn longest_first(jobs: &[serde_json::Value]) -> Vec<usize> {
    let timed = |job: &serde_json::Value| job["args"].as_array().is_some_and(|args| args.iter().any(|arg| arg == "--script-timeout"));
    let (mut first, rest): (Vec<usize>, Vec<usize>) = (0..jobs.len()).partition(|&index| timed(&jobs[index]));
    first.extend(rest);
    first
}

#[test]
fn a_batch_starts_its_probes_with_a_script_timeout_first() {
    let job = |id: &str, timeout: bool| serde_json::json!({ "id": id, "args": if timeout { vec!["--seconds", "300", "--script-timeout", "0.3"] } else { vec!["--seconds", "300"] } });
    let jobs = [job("a", false), job("b", true), job("c", false), job("d", true), job("e", false)];
    assert_eq!(longest_first(&jobs), [1, 3, 0, 2, 4]);
    let scratch = scratch_dir("order");
    let empty = scratch.join("empty");
    let probe = probe_job(&scratch, &empty, "timeout_points", &std::fs::read_to_string(parity_dir().join("probes").join("timeout_points.luau")).unwrap(), false, true);
    assert_eq!(longest_first(&[job("a", false), probe]), [1, 0], "timeout_points runs with its script timeout");
    let _ = std::fs::remove_dir_all(&scratch);
}

/// One `r-engine run --batch` of `jobs` on `workers` worker threads (`None`: the batch's default, one per CPU up to the number of jobs),
/// taken in [`longest_first`]'s order; the results come back in `jobs`' order
fn run_batch_once(scratch: &Path, jobs: &[serde_json::Value], workers: Option<usize>) -> Vec<serde_json::Value> {
    if jobs.is_empty() {
        return Vec::new();
    }
    let order = longest_first(jobs);
    let ordered: Vec<&serde_json::Value> = order.iter().map(|&index| &jobs[index]).collect();
    let batch_file = scratch.join("batch.json");
    let spec = match workers {
        Some(workers) => serde_json::json!({ "workers": workers, "jobs": ordered }),
        None => serde_json::json!({ "jobs": ordered }),
    };
    std::fs::write(&batch_file, serde_json::to_string(&spec).unwrap()).unwrap();
    let done = Command::new(env!("CARGO_BIN_EXE_r-engine"))
        .args(["run", "--batch"])
        .arg(&batch_file)
        .env("R_INTERFACE_STATE_DIR", scratch.join("state"))
        .env_remove("R_ENGINE_FROZEN_CLOCK")
        .output()
        .unwrap();
    let stdout = String::from_utf8_lossy(&done.stdout);
    let report: serde_json::Value = serde_json::from_str(stdout.trim().lines().last().unwrap_or("{}"))
        .unwrap_or_else(|_| panic!("batch produced no JSON report (exit {:?}): {}", done.status.code(), String::from_utf8_lossy(&done.stderr)));
    let results = report["results"].as_array().unwrap_or_else(|| panic!("batch missing results: {report}")).clone();
    if results.len() != jobs.len() {
        return results;
    }
    let mut back = vec![serde_json::Value::Null; jobs.len()];
    for (&index, result) in order.iter().zip(results) {
        back[index] = result;
    }
    back
}

fn printed_lines(summary: &serde_json::Value) -> Vec<String> {
    let mut lines = Vec::new();
    for entry in summary["output"].as_array().map(Vec::as_slice).unwrap_or_default() {
        let message = entry["message"].as_str().unwrap_or_default();
        if entry["kind"] == "print" && message != "@done" {
            lines.extend(message.split('\n').map(str::to_owned));
        }
    }
    lines
}

fn parity_dir() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("tools").join("parity")
}

/// The clips the probes' animation ids load in a parity run (`--animations`, tools/parity/README.md "Animation assets"):
/// made for the tests with what the probes read of the real assets, so a run with no asset access (a CI runner) prints
/// what the real engine printed.
fn animations_dir() -> PathBuf {
    parity_dir().join("animations")
}

/// The `--animations` of a parity run: the stand-ins (none when `real_assets`) and the clips made for the tests
/// (tools/parity/clips, which no asset stands for: README.md "Animation assets"), as run.mjs passes them.
fn animations_arg(real_assets: bool) -> String {
    let clips = parity_dir().join("clips").to_string_lossy().into_owned();
    if real_assets { clips } else { format!("{};{clips}", animations_dir().to_string_lossy()) }
}

/// The asset ids tools/parity/animations stands in for (its `<id>.rbxmx` files)
fn stand_in_ids() -> Vec<String> {
    let mut ids: Vec<String> = std::fs::read_dir(animations_dir())
        .unwrap()
        .filter_map(|entry| entry.ok()?.file_name().to_str()?.strip_suffix(".rbxmx").map(str::to_owned))
        .collect();
    ids.sort();
    ids
}

/// The text both engines run (tools/parity/run.mjs `body`).
fn body(prelude: &str, probe: &str) -> String {
    format!(
        "{prelude}\nP.base = debug.info(1, \"l\") local __ParityOk, __ParityError = pcall(function()\n{probe}\nend)\nif not __ParityOk then\n\tprint(\"probe-error \" .. P.err(__ParityError))\nend\n"
    )
}

fn expected_lines(text: &str) -> Vec<String> {
    text.replace("\r\n", "\n").lines().filter(|line| !line.starts_with("# ")).map(str::to_owned).collect()
}

/// Expected lines missing from `actual`, in order (the lines a longest common subsequence leaves out).
fn missing(expected: &[String], actual: &[String]) -> Vec<String> {
    differences(expected, actual).into_iter().map(|(index, _)| expected[index].clone()).collect()
}

/// The expected lines a longest common subsequence with `actual` leaves out, by index, each with the line r-engine printed
/// in its place: between two lines both printed, the expected lines left out and r-engine's lines left out pair up in order
/// (`None` for an expected line past the last of r-engine's there). r-engine's lines past the last expected one in a gap pair
/// with nothing.
fn differences(expected: &[String], actual: &[String]) -> Vec<(usize, Option<String>)> {
    let (n, m) = (expected.len(), actual.len());
    let mut table = vec![vec![0u32; m + 1]; n + 1];
    for i in (0..n).rev() {
        for j in (0..m).rev() {
            table[i][j] = if expected[i] == actual[j] { table[i + 1][j + 1] + 1 } else { table[i + 1][j].max(table[i][j + 1]) };
        }
    }
    let mut out = Vec::new();
    let (mut lost, mut extra): (Vec<usize>, Vec<usize>) = (Vec::new(), Vec::new());
    let mut close_gap = |lost: &mut Vec<usize>, extra: &mut Vec<usize>| {
        for (k, index) in lost.drain(..).enumerate() {
            out.push((index, extra.get(k).map(|&j| actual[j].clone())));
        }
        extra.clear();
    };
    let (mut i, mut j) = (0, 0);
    while i < n || j < m {
        if i < n && j < m && expected[i] == actual[j] {
            close_gap(&mut lost, &mut extra);
            i += 1;
            j += 1;
        } else if j < m && (i == n || table[i][j + 1] >= table[i + 1][j]) {
            extra.push(j);
            j += 1;
        } else {
            lost.push(i);
            i += 1;
        }
    }
    close_gap(&mut lost, &mut extra);
    out
}

/// Each expected line r-engine left out pairs with r-engine's line in its gap between lines both printed, in order
#[test]
fn differences_pair_each_lost_line_with_rees_line_in_the_same_gap() {
    let lines = |text: &str| text.split(' ').filter(|line| !line.is_empty()).map(str::to_owned).collect::<Vec<_>>();
    let some = |line: &str| Some(line.to_owned());
    // one changed line in each of two gaps; r-engine's extra line in the second gap pairs with nothing
    assert_eq!(differences(&lines("a b c d"), &lines("a x c y z")), vec![(1, some("x")), (3, some("y"))]);
    // r-engine printed fewer lines in the gap than it left out
    assert_eq!(differences(&lines("a b c d"), &lines("a x d")), vec![(1, some("x")), (2, None)]);
    // r-engine stopped early
    assert_eq!(differences(&lines("a b c"), &lines("a")), vec![(1, None), (2, None)]);
    // r-engine printed nothing
    assert_eq!(differences(&lines("a b"), &[]), vec![(0, None), (1, None)]);
    // r-engine's extra lines alone are no difference
    assert!(differences(&lines("a b"), &lines("x a y b z")).is_empty());
    assert!(differences(&lines("a b c"), &lines("a b c")).is_empty());
    // two lines swapped: one of them is left out, and r-engine printed it earlier, so nothing pairs with it
    assert_eq!(differences(&lines("a b c d"), &lines("a c b d")), vec![(2, None)]);
    // the same lines as missing() leaves out, in the same order
    let (expected, actual) = (lines("p q r s t u"), lines("q x r y t u"));
    let lost: Vec<String> = differences(&expected, &actual).into_iter().map(|(index, _)| expected[index].clone()).collect();
    assert_eq!(lost, missing(&expected, &actual));
    assert_eq!(differences(&expected, &actual), vec![(0, None), (3, some("y"))]);
}

/// The probe's print collects its lines and the harness prints them when the probe has ended, as the real engine's test
/// runner does, so they never reach LogService.MessageOut (tools/parity/run.mjs HARNESS_PRINT and HARNESS_FLUSH: the same
/// text).
const HARNESS_PRINT: &str = "local __ParityLines, __ParityRealPrint = {}, print\nlocal function print(...)\n\tlocal Parts = table.pack(...)\n\tfor Index = 1, Parts.n do\n\t\tParts[Index] = tostring(Parts[Index])\n\tend\n\ttable.insert(__ParityLines, table.concat(Parts, \" \", 1, Parts.n))\nend";
const HARNESS_FLUSH: &str = "for _, Line in __ParityLines do\n\t__ParityRealPrint(Line)\nend\n__ParityRealPrint(\"@done\")";

fn probe_job(scratch: &Path, empty: &Path, name: &str, source: &str, server: bool, stand_ins: bool) -> serde_json::Value {
    let harness = scratch.join(format!("{name}.luau"));
    std::fs::write(&harness, format!("return function(Context)\n{HARNESS_PRINT}\n{source}\n{HARNESS_FLUSH}\nend\n")).unwrap();
    // (the server capture's place has ServerScriptService.LoadStringEnabled on; a probe's "flag=" names an engine flag it needs on;
    // "context=edit" runs it as a plugin's code, in the edit run context: run.mjs runInREngine)
    let directive = |word: &str| source.lines().any(|line| line.starts_with("-- parity:") && line.split_whitespace().any(|part| part == word));
    let mut args: Vec<String> = vec![
        "--harness".into(),
        harness.to_string_lossy().into_owned(),
        "--roots".into(),
        empty.to_string_lossy().into_owned(),
        // (300 s of the run's clock, the capture's cap on one job: run.mjs runInREngine)
        "--seconds".into(),
        "300".into(),
        "--max-wall-seconds".into(),
        "60".into(),
    ];
    args.extend(["--animations".into(), animations_arg(!stand_ins)]);
    if server {
        args.extend(["--run-context", "server", "--load-string"].map(str::to_owned));
    } else if directive("context=edit") {
        args.extend(["--mode", "edit", "--run-context", "edit"].map(str::to_owned));
    }
    if directive("flag=FFlagEnableLoadModule") {
        args.push("--load-module".into());
    }
    // ("identity=4": the harness's own code at the command bar's identity, as the capture's job ran; "identity=2" with
    // "context=edit": an edit run whose code is a game script's: run.mjs runInREngine)
    for identity in ["4", "2"] {
        if directive(&format!("identity={identity}")) {
            args.extend(["--identity".to_owned(), identity.to_owned()]);
        }
    }
    // ("studio=false": what a running game refuses that Studio allows: run.mjs runInREngine)
    if directive("studio=false") {
        args.extend(["--studio", "false"].map(str::to_owned));
    }
    // ("timeout=<seconds>": the script timeout the capture set with ScriptContext:SetTimeout: run.mjs runInREngine)
    let timeout = source.lines().filter(|line| line.starts_with("-- parity:")).flat_map(str::split_whitespace).find_map(|part| part.strip_prefix("timeout="));
    if let Some(seconds) = timeout {
        args.extend(["--script-timeout", seconds, "--max-script-timeouts", "0"].map(str::to_owned));
    }
    // ("topbar": a client with Roblox's top bar, a 58 px inset on a 1280 x 720 screen: run.mjs TOPBAR_PROFILE)
    if directive("topbar") && !server {
        args.extend(["--client-profile".to_owned(), r#"{"device":{"topbarInset":58,"viewport":[1280,720]}}"#.to_owned()]);
    }
    // ("topbar=gamepad": the same on a client whose only input is a gamepad: run.mjs TOPBAR_GAMEPAD_PROFILE)
    if directive("topbar=gamepad") && !server {
        args.extend(["--client-profile".to_owned(), r#"{"device":{"kind":"gamepad","topbarInset":58,"viewport":[1280,720]}}"#.to_owned()]);
    }
    // ("device=phone": the sim's phone, an 844 x 390 touch screen, is r-engine's phone preset: run.mjs runInREngine)
    if directive("device=phone") && !server {
        args.extend(["--client-profile", "phone"].map(str::to_owned));
    } else if directive("rendered") && !directive("topbar") && !directive("topbar=gamepad") && !server {
        // ("rendered": a rendered 1920 x 1080 desktop client at device scale 1 under a 58 px top-bar inset: run.mjs RENDERED_PROFILE)
        args.extend(["--client-profile", r#"{"device":{"topbarInset":58,"viewport":[1920,1080]}}"#, "--scale", "1"].map(str::to_owned));
    }
    serde_json::json!({ "id": name, "args": args })
}

/// Each side's print collects its lines (tools/parity/run.mjs LOOPBACK_COLLECT: the same text)
const LOOPBACK_COLLECT: &str = "local __LoopbackLines, __LoopbackRealPrint = {}, print\nlocal function print(...)\n\tlocal Parts = table.pack(...)\n\tfor Index = 1, Parts.n do\n\t\tParts[Index] = tostring(Parts[Index])\n\tend\n\ttable.insert(__LoopbackLines, table.concat(Parts, \" \", 1, Parts.n))\nend";

/// How many real clients a paired probe's session has (tools/parity/run.mjs `loopbackClients`): its parity line's `clients=<n>`,
/// else one
fn loopback_clients(probe: &str) -> usize {
    probe
        .lines()
        .find_map(|line| line.trim_start().strip_prefix("--").map(str::trim_start).and_then(|rest| rest.strip_prefix("parity:")))
        .and_then(|options| options.split_whitespace().find_map(|word| word.strip_prefix("clients=")))
        .and_then(|count| count.parse().ok())
        .unwrap_or(1)
}

/// Whether a paired probe's place has its characters' joints not upgraded (tools/parity/run.mjs `loopbackJointsOff`): its parity
/// line's `joints=off` (the place places/joints-off.project.json makes)
fn loopback_joints_off(probe: &str) -> bool {
    probe
        .lines()
        .find_map(|line| line.trim_start().strip_prefix("--").map(str::trim_start).and_then(|rest| rest.strip_prefix("parity:")))
        .is_some_and(|options| options.split_whitespace().any(|word| word == "joints=off"))
}

/// A roster of `clients` real clients as the real session has them (tools/parity/run.mjs `loopbackRoster`): users 1 to n, each
/// named Player
fn loopback_roster(clients: usize) -> String {
    let entries: Vec<String> = (1..=clients).map(|user| format!(r#"{{"identity":{{"userId":{user},"name":"Player"}}}}"#)).collect();
    format!("[{}]", entries.join(","))
}

/// One side of a paired probe (tools/parity/run.mjs `loopbackText`): the file with the other side's lines blanked, wrapped so
/// the client prints both sides' lines at the end (loopback.luau)
fn loopback_text(prelude: &str, helpers: &str, probe: &str, side: &str) -> String {
    let mut section = "both";
    let kept: Vec<&str> = probe
        .split('\n')
        .map(|line| {
            let line = line.trim_end_matches('\r');
            match line.strip_prefix("--- ").map(str::trim_end) {
                Some(marker @ ("server" | "client")) => {
                    section = marker;
                    line
                }
                _ if section == "both" || section == side => line,
                _ => "",
            }
        })
        .collect();
    // (a probe of several clients: each side knows how many there are; loopback.luau)
    let clients = loopback_clients(probe);
    let header = if clients > 1 { format!("local __LoopbackClients = {clients}\n") } else { String::new() };
    format!(
        "{header}{LOOPBACK_COLLECT}\n{prelude}\n{helpers}\nP.base = debug.info(1, \"l\") local __ParityOk, __ParityError = pcall(function()\n{}\nend)\nif not __ParityOk then\n\tprint(\"probe-error \" .. P.err(__ParityError))\nend\n__LoopbackFinish(__LoopbackLines, __LoopbackRealPrint)\n",
        kept.join("\n")
    )
}

/// Whether a paired probe runs with r-engine's physics (tools/parity/run.mjs `loopbackPhysics`): its parity line's `physics=on`
fn loopback_physics(probe: &str) -> bool {
    probe
        .lines()
        .find_map(|line| line.trim_start().strip_prefix("--").map(str::trim_start).and_then(|rest| rest.strip_prefix("parity:")))
        .is_some_and(|options| options.split_whitespace().any(|word| word == "physics=on"))
}

/// A paired probe's batch job for `r-engine run --run-context loopback`, with what its parity line asks (several real clients: a
/// roster of them, client 1 ending the run once it printed every side's lines)
fn loopback_probe_job(scratch: &Path, empty: &Path, name: &str, probe: &str, server: &str, client: &str) -> serde_json::Value {
    let clients = loopback_clients(probe);
    let harness = scratch.join(format!("{name}.luau"));
    let done = if clients > 1 { "if P.client == 1 then __LoopbackRealPrint(\"@done\") end" } else { "__LoopbackRealPrint(\"@done\")" };
    std::fs::write(&harness, format!("return {{\n\tServer = function(Context)\n{server}\nend,\n\tClient = function(Context)\n{client}\n{done}\nend,\n}}\n")).unwrap();
    let mut args = vec![
        "--harness".to_string(), harness.to_string_lossy().into_owned(),
        "--seconds".into(), "120".into(),
        "--max-wall-seconds".into(), "60".into(),
        "--run-context".into(), "loopback".into(),
        "--animations".into(), animations_arg(false),
    ];
    if clients > 1 {
        args.extend(["--client-profile".to_string(), loopback_roster(clients)]);
    }
    if loopback_physics(probe) {
        args.extend(["--physics".to_string(), "on".to_string()]);
    }
    // ("joints=off": the place's StarterPlayer.AvatarJointUpgrade Disabled, a project of its own in place of the empty roots)
    if loopback_joints_off(probe) {
        args.extend(["--rojo".to_string(), parity_dir().join("places").join("joints-off.project.json").to_string_lossy().into_owned()]);
    } else if matches!(name, "character_tools" | "character_spawn") {
        args.extend(["--rojo".to_string(), parity_dir().join("places").join("baseplate.project.json").to_string_lossy().into_owned()]);
    } else {
        args.extend(["--roots".to_string(), empty.to_string_lossy().into_owned()]);
    }
    serde_json::json!({ "id": name, "args": args })
}

/// The paired probes (probes/loopback): a server and its client in one play session, as a real play session's two sides ran
/// them (capture_sim.py), r-engine with --run-context loopback. Every probe has its captured output.
#[test]
fn paired_probes_print_what_a_real_server_and_client_printed() {
    let dir = parity_dir();
    let prelude = std::fs::read_to_string(dir.join("prelude.luau")).unwrap();
    let helpers = std::fs::read_to_string(dir.join("loopback.luau")).unwrap();
    let known: serde_json::Value = serde_json::from_str(&std::fs::read_to_string(dir.join("known-loopback.json")).unwrap()).unwrap();
    let scratch = scratch_dir("loopback");
    let empty = scratch.join("empty");
    std::fs::create_dir_all(&empty).unwrap();
    let mut names: Vec<String> = std::fs::read_dir(dir.join("probes").join("loopback"))
        .unwrap()
        .filter_map(|entry| entry.ok()?.file_name().to_str()?.strip_suffix(".luau").map(str::to_owned))
        .collect();
    names.sort();
    let mut failures = Vec::new();
    let mut queued: Vec<(&str, Vec<String>)> = Vec::new();
    let mut jobs = Vec::new();
    for name in &names {
        let Ok(expected) = std::fs::read_to_string(dir.join("expected").join("loopback").join(format!("{name}.txt"))) else {
            failures.push(format!("{name}: no captured output (expected/loopback/{name}.txt: run.mjs --loopback --capture {name})"));
            continue;
        };
        let expected = expected_lines(&expected);
        let probe = std::fs::read_to_string(dir.join("probes").join("loopback").join(format!("{name}.luau"))).unwrap();
        let server = loopback_text(&prelude, &helpers, &probe, "server");
        let client = loopback_text(&prelude, &helpers, &probe, "client");
        jobs.push(loopback_probe_job(&scratch, &empty, name, &probe, &server, &client));
        queued.push((name.as_str(), expected));
    }
    let results = run_batch(&scratch, &jobs);
    assert_eq!(results.len(), queued.len());
    let mut rows = Vec::new();
    for ((name, expected), result) in queued.into_iter().zip(results.iter()) {
        assert_eq!(result["id"].as_str(), Some(name));
        assert_ne!(result["code"].as_i64(), Some(124), "{name}: probe hit its wall-clock cap: {result}");
        let actual = printed_lines(&result["summary"]);
        let allowed: HashSet<&str> =
            known[name].as_array().map(|list| list.iter().filter_map(|entry| entry["line"].as_str()).collect()).unwrap_or_default();
        let differ = differences(&expected, &actual);
        for line in differ.iter().map(|&(index, _)| &expected[index]) {
            if !allowed.iter().any(|prefix| line.starts_with(prefix)) {
                failures.push(format!("{name}: the real engine printed `{line}`"));
            }
        }
        rows.push(Row { name: name.to_string(), expected, differ });
    }
    let _ = std::fs::remove_dir_all(&scratch);
    record("loopback", &rows);
    assert!(!names.is_empty(), "no paired probe");
    assert!(failures.is_empty(), "{} new differences from the real engine (node tools/parity/run.mjs --loopback --diff):\n{}", failures.len(), failures.join("\n"));
}

/// The comparison catches what a broken bridge would print: two messages in the other order, a server-only child that
/// reached the client, an echo that never came back (each a captured line changed as it would be)
#[test]
fn the_paired_comparison_catches_a_swap_a_leak_and_a_lost_echo() {
    let dir = parity_dir().join("expected").join("loopback");
    let read = |name: &str| expected_lines(&std::fs::read_to_string(dir.join(format!("{name}.txt"))).unwrap());
    let changed = |name: &str, find: &dyn Fn(&str) -> bool, change: &dyn Fn(&str) -> String| {
        let expected = read(name);
        assert!(missing(&expected, &expected).is_empty());
        let at = expected.iter().position(|line| find(line)).unwrap_or_else(|| panic!("{name}: no line to change"));
        let mut actual = expected.clone();
        actual[at] = change(&actual[at]);
        assert_ne!(actual[at], expected[at]);
        missing(&expected, &actual)
    };
    // the order the server's remotes arrived in, two of them swapped
    let swapped = changed("replication_order", &|line| line.starts_with("client: client got "), &|line| line.replacen("A1 B2", "B2 A1", 1));
    assert_eq!(swapped.len(), 1, "{swapped:?}");
    // a marker the server put into ServerStorage, listed among the client's
    let leaked = changed("replicated_services", &|line| line.starts_with("client: MarkerBeforeJoin arrived in "), &|line| format!("{line} ServerStorage"));
    assert_eq!(leaked.len(), 1, "{leaked:?}");
    // one echo of sixty lost
    let lost = changed("remote_latency", &|line| line.contains("event round trip: 60 back"), &|line| line.replacen("60 back", "59 back", 1));
    assert_eq!(lost.len(), 1, "{lost:?}");
    // two lines in the other order: one of them is reported
    let expected = read("remote_values");
    let mut actual = expected.clone();
    let first = actual.iter().position(|line| line.starts_with("client: case 1 ")).unwrap();
    actual.swap(first, first + 1);
    assert_eq!(missing(&expected, &actual).len(), 1);
}

#[test]
fn probes_print_what_the_real_engine_printed() {
    check(false, false);
}

/// The probes run as a server's script (a Studio 0.744 play session's server: capture_sim.py), r-engine with --run-context server
#[test]
fn probes_print_on_a_server_what_a_real_server_printed() {
    check(true, false);
}

/// The probes that load an asset tools/parity/animations stands in for, run on the real asset instead (no `--animations`),
/// on a client and on a server, where this machine fetches it (the download worker wrote it into the run's cache): what
/// keeps each stand-in true to its asset. Where it is not fetched (no worker or no network, as on a CI runner) such a probe
/// is not compared, and the test says so on stderr.
#[test]
fn probes_print_with_the_real_animation_assets_what_they_print_with_the_stand_ins() {
    check(false, true);
    check(true, true);
}

/// Runs the probes with a captured output and fails on any expected line r-engine does not print that the known list does not
/// allow: with the stand-in animation clips, or (`real_assets`) only the probes that name a stand-in's id, without them.
fn check(server: bool, real_assets: bool) {
    let dir = parity_dir();
    let prelude = std::fs::read_to_string(dir.join("prelude.luau")).unwrap();
    let known_file = if server { "known-server.json" } else { "known.json" };
    let known: serde_json::Value = serde_json::from_str(&std::fs::read_to_string(dir.join(known_file)).unwrap()).unwrap();
    let expected_dir = if server { dir.join("expected").join("server") } else { dir.join("expected") };
    let side = if server { "server" } else { "client" };
    let scratch = scratch_dir(side);
    let empty = scratch.join("empty");
    std::fs::create_dir_all(&empty).unwrap();
    let mut names: Vec<String> = std::fs::read_dir(dir.join("probes"))
        .unwrap()
        .filter_map(|entry| entry.ok()?.file_name().to_str()?.strip_suffix(".luau").map(str::to_owned))
        .collect();
    names.sort();
    let stand_ins = stand_in_ids();
    let mut queued: Vec<(&str, Vec<String>, Vec<&str>)> = Vec::new();
    let mut jobs = Vec::new();
    for name in &names {
        let Ok(expected) = std::fs::read_to_string(expected_dir.join(format!("{name}.txt"))) else { continue };
        let expected = expected_lines(&expected);
        let probe = std::fs::read_to_string(dir.join("probes").join(format!("{name}.luau"))).unwrap();
        let assets: Vec<&str> = stand_ins.iter().map(String::as_str).filter(|id| probe.contains(id)).collect();
        if real_assets && assets.is_empty() {
            continue;
        }
        jobs.push(probe_job(&scratch, &empty, name, &body(&prelude, &probe), server, !real_assets));
        queued.push((name.as_str(), expected, assets));
    }
    let results = run_batch(&scratch, &jobs);
    assert_eq!(results.len(), queued.len());
    let mut failures = Vec::new();
    let mut unfetched = Vec::new();
    let checked = queued.len();
    // (the download cache of the batch's state dir: animation/source.rs)
    let fetched = |id: &str| scratch.join("state").join("animations").join(format!("{id}.rbxm")).is_file();
    let mut rows = Vec::new();
    for ((name, expected, assets), result) in queued.into_iter().zip(results.iter()) {
        assert_eq!(result["id"].as_str(), Some(name));
        assert_ne!(result["code"].as_i64(), Some(124), "{name}: probe hit its wall-clock cap: {result}");
        let summary = &result["summary"];
        assert_eq!(summary["done"], true, "{name}: the probe did not finish: {result}");
        if real_assets && !assets.iter().all(|id| fetched(id)) {
            unfetched.push(format!("{name} ({})", assets.join(", ")));
            continue;
        }
        let actual = printed_lines(summary);
        let allowed: HashSet<&str> =
            known[name].as_array().map(|list| list.iter().filter_map(|entry| entry["line"].as_str()).collect()).unwrap_or_default();
        let differ = differences(&expected, &actual);
        for line in differ.iter().map(|&(index, _)| &expected[index]) {
            if !allowed.iter().any(|prefix| line.starts_with(prefix)) {
                failures.push(format!("{name}: the real engine printed `{line}`"));
            }
        }
        rows.push(Row { name: name.to_string(), expected, differ });
    }
    let _ = std::fs::remove_dir_all(&scratch);
    if !real_assets {
        record(side, &rows);
    }
    if !unfetched.is_empty() {
        eprintln!("{side}: not compared on the real animation assets, which this machine did not fetch (they ran on the stand-ins in tools/parity/animations): {}", unfetched.join(", "));
    }
    assert!(checked > 0, "{}", if real_assets { "no probe with an expected output loads an asset tools/parity/animations stands in for" } else { "no probe has an expected output" });
    let command = match (server, real_assets) {
        (false, false) => "node tools/parity/run.mjs --diff",
        (true, false) => "node tools/parity/run.mjs --server --diff",
        (false, true) => "on the real animation assets: node tools/parity/run.mjs --real-assets --diff",
        (true, true) => "on the real animation assets: node tools/parity/run.mjs --real-assets --server --diff",
    };
    assert!(failures.is_empty(), "{} new differences from the real engine ({command}):\n{}", failures.len(), failures.join("\n"));
}
