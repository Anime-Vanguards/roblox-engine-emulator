//! The sound log (record/mod.rs `Inner::hear`, world/sound.rs `Change`): `ree record` runs of harnesses on own Ogg Vorbis tones
//! (tests/data/sounds) placed in the run's download cache, so no asset is fetched. The shared fixture,
//! tests/data/sound-log/events.json, is what the recorder writes of tests/data/sound-log/harness.luau (a renderer's mixer reads it).

use std::path::{Path, PathBuf};

use serde_json::Value as Json;

use crate::{launch::Host, record::run};

/// The tones a harness can name, as `rbxassetid://<id>`: the file and its id in the cache (2 s and 0.5 s)
const TONES: [(&str, u64); 2] = [("two_44k_mono.ogg", 9100000007), ("half_44k_mono.ogg", 9100000006)];

const PRELUDE: &str = r#"
local TWO, HALF = "rbxassetid://9100000007", "rbxassetid://9100000006"
local function Frames(Count)
	for _ = 1, Count do
		task.wait()
	end
end
local function New(Id, Name, Parent)
	local S = Instance.new("Sound")
	S.Name = Name
	S.SoundId = Id
	S.Parent = Parent or workspace
	return S
end
"#;

static DIRS: std::sync::atomic::AtomicU64 = std::sync::atomic::AtomicU64::new(0);

/// A run's repository: the tones in its download cache, an empty project.
fn scratch(name: &str) -> PathBuf {
    let unique = DIRS.fetch_add(1, std::sync::atomic::Ordering::Relaxed);
    let nanos = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap().as_nanos();
    let dir = std::env::temp_dir().join(format!("ree-sound-log-{name}-{}-{nanos}-{unique}", std::process::id()));
    std::fs::create_dir_all(dir.join("empty")).unwrap();
    let cache = crate::state_dir(&dir).join("sounds");
    std::fs::create_dir_all(&cache).unwrap();
    let data = Path::new(env!("CARGO_MANIFEST_DIR")).join("tests").join("data").join("sounds");
    for (file, id) in TONES {
        std::fs::copy(data.join(file), cache.join(id.to_string())).unwrap();
    }
    dir
}

/// Records the harness file `source` for `seconds` (offline, `extra` words after), returning events.json's text and the summary.
fn record_file(name: &str, source: &str, seconds: f64, extra: &[&str]) -> (String, Json) {
    let dir = scratch(name);
    let harness = dir.join("Sounds.luau");
    std::fs::write(&harness, source).unwrap();
    let out = dir.join("out");
    let mut words: Vec<String> = [
        "--harness", &harness.to_string_lossy(), "--roots", &dir.join("empty").to_string_lossy(), "--repo", &dir.to_string_lossy(), "--offline",
        "--seconds", &seconds.to_string(), "--out", &out.to_string_lossy(),
    ]
    .iter()
    .map(|text| text.to_string())
    .collect();
    words.extend(extra.iter().map(|text| text.to_string()));
    let summary = run::record(&run::parse(&words, true).unwrap(), &Host::default()).unwrap();
    let events = std::fs::read_to_string(out.join("events.json")).unwrap();
    let _ = std::fs::remove_dir_all(&dir);
    assert_eq!(summary["status"], "ok", "{summary}");
    (events, summary)
}

/// Records a client's harness body (the prelude's helpers in scope).
fn record(name: &str, body: &str, seconds: f64) -> (Json, Json) {
    let (events, summary) = record_file(name, &format!("{PRELUDE}\nreturn function(Context)\n{body}\nend\n"), seconds, &[]);
    (serde_json::from_str(&events).unwrap(), summary)
}

/// The sound log's rows.
fn rows(events: &Json) -> Vec<Json> {
    assert_eq!(events["soundVersion"], 2, "{events}");
    events["sounds"].as_array().unwrap().clone()
}

/// Each row as `event voice name` (the path's last name), with `local` marked.
fn brief(rows: &[Json]) -> Vec<String> {
    rows.iter()
        .map(|row| {
            let name = row["sound"].as_str().unwrap().rsplit('.').next().unwrap().to_string();
            let local = if row["local"] == true { " local" } else { "" };
            format!("{} {} {name}{local}", row["event"].as_str().unwrap(), row["voice"])
        })
        .collect()
}

fn number(row: &Json, key: &str) -> f64 {
    row[key].as_f64().unwrap_or_else(|| panic!("no {key} in {row}"))
}

fn near(value: f64, wanted: f64, what: &str) {
    assert!((value - wanted).abs() < 1e-4, "{what}: {value}, not {wanted}");
}

/// tests/data/sound-log/events.json is what the recorder writes of harness.luau, byte for byte (`REE_WRITE_SOUND_FIXTURE=1`
/// rewrites it), and it holds every row kind, a loop, both regions, a seek, a group and two voices on one path.
#[test]
fn the_shared_fixture_is_what_the_recorder_writes() {
    let data = Path::new(env!("CARGO_MANIFEST_DIR")).join("tests").join("data").join("sound-log");
    let source = std::fs::read_to_string(data.join("harness.luau")).unwrap();
    let (events, summary) = record_file("fixture", &source, 1.5, &[]);
    let fixture = data.join("events.json");
    if std::env::var_os("REE_WRITE_SOUND_FIXTURE").is_some() {
        std::fs::write(&fixture, &events).unwrap();
    }
    let kept = std::fs::read_to_string(&fixture).unwrap_or_default().replace("\r\n", "\n");
    assert_eq!(events, kept, "the recorder no longer writes tests/data/sound-log/events.json: rewrite it with REE_WRITE_SOUND_FIXTURE=1 once the change is meant");
    let events: Json = serde_json::from_str(&events).unwrap();
    let rows = rows(&events);
    assert_eq!(
        brief(&rows),
        ["play 1 Tone", "set 1 Tone", "set 1 Tone", "pause 1 Tone", "resume 1 Tone", "play 2 Tone", "end 1 Tone", "set 2 Tone", "stop 2 Tone", "play 3 Tone local", "play 4 Tone", "stop 4 Tone"]
    );
    assert!(rows.iter().all(|row| row["sound"] == "Workspace.Speaker.Tone"), "two Sounds, one path");
    // the first play is heard when the Sound loads, at frame 1's sound step
    assert_eq!((number(&rows[0], "time"), rows[0]["frame"].as_u64()), (0.01667, Some(1)));
    near(number(&rows[0], "timePosition"), 0.0, "the first play");
    near(number(&rows[0], "groupVolume"), 0.5, "the group's gain");
    near(number(&rows[1], "timePosition"), 1.5, "the seek");
    near(number(&rows[2], "volume"), 0.25, "the volume");
    near(number(&rows[3], "timePosition"), number(&rows[4], "timePosition"), "a resume from where it held");
    near(number(&rows[3], "timePosition"), 1.5 + number(&rows[3], "time") - number(&rows[1], "time"), "the held playhead");
    // the short tone plays from its region's start and loops within the loop region
    assert_eq!(rows[5]["looped"], true);
    assert_eq!(rows[5]["playbackRegion"], serde_json::json!([0.1, 0.4]));
    assert_eq!(rows[5]["loopRegion"], serde_json::json!([0.2, 0.33]));
    near(number(&rows[5], "timePosition"), 0.1, "the region's start");
    assert_eq!(rows[0]["playbackRegion"], Json::Null);
    // the natural end, 0.45 s of playing after the resume
    near(number(&rows[6], "time") - number(&rows[4], "time"), 2.0 - number(&rows[4], "timePosition"), "the end");
    near(number(&rows[7], "playbackSpeed"), 2.0, "the speed");
    let looped = number(&rows[7], "timePosition");
    assert!((0.2..0.33).contains(&looped), "the loop goes round within its region: {looped}");
    near(number(&rows[9], "timePosition"), 1.5, "a local play starts where Play would");
    assert_eq!(summary["sounds"], 5, "the starts: plays, resumes, local plays");
}

/// Two changes before a sample keep their own values, a rename shows from the change after it, and a Sound destroyed (and freed)
/// before the sample still closes its voice
#[test]
fn changes_in_one_frame_keep_their_own_values() {
    let (events, _) = record(
        "one-frame",
        r#"
local A = New(TWO, "First")
A:Play()
Frames(2)
A.Volume = 0.2
A.Name = "Renamed"
A.Volume = 0.3
A:Destroy()
A = nil
"#,
        0.2,
    );
    let rows = rows(&events);
    assert_eq!(brief(&rows), ["play 1 First", "set 1 First", "set 1 Renamed", "stop 1 Renamed"]);
    near(number(&rows[1], "volume"), 0.2, "the first write");
    near(number(&rows[2], "volume"), 0.3, "the second");
    assert_eq!(rows[1]["frame"], rows[3]["frame"], "one frame");
}

/// A Playing write is heard as Resume or Pause; a Play of a playing Sound starts its voice again, as does one after a Pause; Stop
/// closes it and the next start is a new voice; Stop of a held Sound changes nothing
#[test]
fn transport_writes_and_calls_keep_or_open_voices() {
    let (events, summary) = record(
        "transport",
        r#"
local A = New(TWO, "Tone")
Frames(2)
A.Playing = true
Frames(3)
A.Playing = false
Frames(2)
A.Playing = true
Frames(2)
A:Play()
Frames(2)
A:Pause()
A:Stop()
A:Play()
Frames(2)
A:Stop()
A:Resume()
Frames(2)
A:Stop()
"#,
        0.5,
    );
    let rows = rows(&events);
    assert_eq!(brief(&rows), ["resume 1 Tone", "pause 1 Tone", "resume 1 Tone", "play 1 Tone", "pause 1 Tone", "play 1 Tone", "stop 1 Tone", "resume 2 Tone", "stop 2 Tone"]);
    near(number(&rows[3], "timePosition"), 0.0, "a Play starts again");
    assert_eq!(summary["sounds"], 5);
}

/// A Sound whose asset does not load, or that has no SoundId, is never heard (the run says why); a recording without sounds still
/// says its version and has an empty log
#[test]
fn a_sound_that_does_not_load_is_never_heard() {
    let (events, summary) = record(
        "unheard",
        r#"
local Missing = New("rbxassetid://9100000099", "Missing")
Missing:Play()
local Empty = New("", "Empty")
Empty:Play()
game:GetService("SoundService"):PlayLocalSound(Empty)
Frames(3)
Missing:Stop()
"#,
        0.2,
    );
    assert_eq!(rows(&events), Vec::<Json>::new());
    assert_eq!(summary["sounds"], 0);
    assert!(events["output"].as_array().unwrap().iter().any(|line| line["message"].as_str().unwrap().starts_with("Failed to load sound rbxassetid://9100000099")), "{events}");
    let (events, _) = record("silent", "Frames(2)", 0.1);
    assert_eq!(events["soundVersion"], 2);
    assert_eq!(events["sounds"], serde_json::json!([]));
}

/// Each local play is a voice of its own, two in one frame included, beside the Sound's own playback
#[test]
fn local_plays_are_voices_of_their_own() {
    let (events, _) = record(
        "local",
        r#"
local A = New(HALF, "Ping")
A:Play()
Frames(2)
local Service = game:GetService("SoundService")
Service:PlayLocalSound(A)
Service:PlayLocalSound(A)
A.Volume = 0.1
"#,
        0.2,
    );
    let rows = rows(&events);
    assert_eq!(brief(&rows), ["play 1 Ping", "play 2 Ping local", "play 3 Ping local", "set 1 Ping"]);
    assert_eq!(rows[1]["time"], rows[2]["time"]);
}

/// The group gain is the SoundGroup's Volume times its parent groups'; a group's change writes a row for each voice it changes
#[test]
fn a_groups_volume_reaches_its_voices() {
    let (events, _) = record(
        "groups",
        r#"
local Service = game:GetService("SoundService")
local Outer = Instance.new("SoundGroup")
Outer.Volume = 0.5
Outer.Parent = Service
local Inner = Instance.new("SoundGroup")
Inner.Volume = 0.8
Inner.Parent = Outer
local A = New(TWO, "Grouped")
A.SoundGroup = Inner
local B = New(TWO, "Plain")
A:Play()
B:Play()
Frames(2)
Outer.Volume = 0.25
Inner.Parent = Service
A.SoundGroup = nil
"#,
        0.2,
    );
    let rows = rows(&events);
    assert_eq!(brief(&rows), ["play 1 Grouped", "play 2 Plain", "set 1 Grouped", "set 1 Grouped", "set 1 Grouped"]);
    let gains: Vec<f64> = rows.iter().map(|row| number(row, "groupVolume")).collect();
    assert_eq!(gains, [0.4, 1.0, 0.2, 0.8, 1.0]);
}

/// Leaving the DataModel holds a voice and coming back resumes it where it held (after the asset loads again); a new SoundId
/// while it plays holds it until the new asset loads
#[test]
fn leaving_the_data_model_holds_the_voice() {
    let (events, _) = record(
        "leave",
        r#"
local A = New(TWO, "Tone")
A:Play()
Frames(3)
A.Parent = nil
Frames(2)
A.Parent = workspace
Frames(3)
A.SoundId = HALF
Frames(2)
"#,
        0.3,
    );
    let rows = rows(&events);
    assert_eq!(brief(&rows), ["play 1 Tone", "pause 1 Tone", "resume 1 Tone", "pause 1 Tone", "resume 1 Tone"]);
    near(number(&rows[1], "timePosition"), number(&rows[2], "timePosition"), "where it held");
    assert_eq!(rows[4]["soundId"], "rbxassetid://9100000006");
    assert!(number(&rows[2], "time") > number(&rows[1], "time"), "heard again when it loads");
}

/// A frame that ran over its length moves time() and so the playheads on further than the frames: its sample writes where each
/// heard playhead is
#[test]
fn a_long_frame_moves_the_heard_playheads() {
    let (events, _) = record(
        "long-frame",
        r#"
local Held = Instance.new("Folder")
local A = New(TWO, "Tone")
A:Play()
Frames(2)
local From = os.clock()
while os.clock() - From < 0.2 do
	for _ = 1, 100 do
		local _ = Held.Name
	end
end
Frames(2)
"#,
        0.2,
    );
    let rows = rows(&events);
    assert_eq!(brief(&rows), ["play 1 Tone", "set 1 Tone"]);
    let moved = number(&rows[1], "timePosition") - (number(&rows[1], "time") - number(&rows[0], "time"));
    assert!(moved > 0.04, "the playhead went on by more than the frames: {moved}");
}

/// A loopback client hears its server's Play as a play of its copy, and its own sounds; the server's recording hears only the
/// server's
#[test]
fn a_loopback_recording_hears_its_own_side() {
    let source = format!(
        r#"{PRELUDE}
return {{
	Server = function(Context)
		Frames(3)
		local A = New(TWO, "FromServer")
		Frames(2)
		A:Play()
		Frames(3)
		A:Stop()
	end,
	Client = function(Context)
		local Mine = New(HALF, "ClientOnly")
		Mine:Play()
	end,
}}
"#
    );
    let (client, _) = record_file("loopback-client", &source, 0.3, &["--run-context", "loopback"]);
    let (server, _) = record_file("loopback-server", &source, 0.3, &["--run-context", "loopback", "--record-side", "server"]);
    let client: Json = serde_json::from_str(&client).unwrap();
    let server: Json = serde_json::from_str(&server).unwrap();
    assert_eq!(brief(&rows(&client)), ["play 1 ClientOnly", "play 2 FromServer", "stop 2 FromServer"]);
    assert_eq!(brief(&rows(&server)), ["play 1 FromServer", "stop 1 FromServer"]);
}
