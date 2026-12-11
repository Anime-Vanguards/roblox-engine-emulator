//! Physics scenarios run against their checked-in Studio captures without a simulator in CI.
#![cfg(feature = "cli")]

use std::path::Path;
use std::process::{Command, Output};

fn node(args: &[&str]) -> Output {
    Command::new("node").args(args).current_dir(env!("CARGO_MANIFEST_DIR")).output().expect("run the physics checks with Node")
}

fn describe(args: &[&str], output: &Output) -> String {
    format!("node {args:?}\n{}\n{}", String::from_utf8_lossy(&output.stdout), String::from_utf8_lossy(&output.stderr))
}

/// The harness's own tests (tools/physics/test.mjs) and the scoring of the scenarios CI guards (run.mjs --ci), at the
/// same time: neither reads what the other writes (the scoring works in a temporary folder of its own; the tests in
/// theirs), and the scoring is the longer of the two by far, so the tests no longer wait for it or it for them. With
/// R_ENGINE_PHYSICS_CI_RECEIPT=<file>, the scoring shares a receipt with the merge train's gates, which score the same way
/// ([`Receipt`]): a receipt there of a passing scoring of this r-engine, tools/physics and arguments stands for the scoring,
/// and a passing scoring of this test's writes one.
#[test]
fn physics_traces_and_parity() {
    // (with R_ENGINE_PARITY_RECORDS set, the scoreboards also go to physics/ there, one per solver scored, for the parity
    // page: tools/parity-page)
    let records = std::env::var_os("R_ENGINE_PARITY_RECORDS").map(|dir| std::path::PathBuf::from(dir).join("physics").to_string_lossy().into_owned());
    let exe = env!("CARGO_BIN_EXE_r-engine");
    let mut scores = vec!["tools/physics/run.mjs", "--ci", "--r-engine", exe];
    if let Some(dir) = &records {
        scores.extend(["--out", dir.as_str()]);
    }
    let tests = ["--test", "tools/physics/test.mjs"];
    let (tested, scored) = std::thread::scope(|scope| {
        let tested = scope.spawn(|| node(&tests));
        let receipt = Receipt::asked(exe);
        let scored = match receipt.as_ref().and_then(|receipt| receipt.reusable(&scores)) {
            Some(note) => {
                println!("{note}");
                None
            }
            None => {
                let scored = node(&scores);
                if let Some(receipt) = receipt.as_ref().filter(|_| scored.status.success()) {
                    receipt.write(&scores, &scored);
                }
                Some(scored)
            }
        };
        (tested.join().expect("the harness tests' thread"), scored)
    });
    assert!(tested.status.success(), "{}", describe(&tests, &tested));
    if let Some(scored) = scored {
        assert!(scored.status.success(), "{}", describe(&scores, &scored));
    }
}

/// The receipt of a passing `run.mjs --ci` that this test and the merge train's gates share through
/// R_ENGINE_PHYSICS_CI_RECEIPT=<file>, whichever scores first writing it and the other reading it: one JSON object holding the
/// SHA-256 of the r-engine scored (`exeSha256`), `code` 0, the git tree id of tools/physics (`toolsPhysicsSha`), run.mjs's
/// arguments less `--r-engine <exe>` (`args`), the end of what it printed (`stdoutTail`), when (`at`, ISO) and who wrote it
/// (`by`). AV_DEDUP_PHYSICS_CI=0 neither reads nor writes it.
struct Receipt {
    file: std::path::PathBuf,
    exe_sha: String,
    tools: String,
}

impl Receipt {
    /// The receipt asked for, for this r-engine and this tools/physics: none without R_ENGINE_PHYSICS_CI_RECEIPT, with
    /// AV_DEDUP_PHYSICS_CI=0, or with no tree id for tools/physics. The id is the one git gives the files here
    /// ([`git_tree`]), so a build's copy of the tree without git has it too. R_ENGINE_PHYSICS_TOOLS_SHA, the id a caller read
    /// in its checkout, must be the same when it is set: else this copy is not of that checkout, and no receipt is read
    /// or written.
    fn asked(exe: &str) -> Option<Receipt> {
        use sha2::Digest;
        let file = std::env::var_os("R_ENGINE_PHYSICS_CI_RECEIPT")?;
        if std::env::var("AV_DEDUP_PHYSICS_CI").as_deref() == Ok("0") {
            return None;
        }
        let tools = hex(&git_tree(&Path::new(env!("CARGO_MANIFEST_DIR")).join("tools/physics")).ok().flatten()?);
        if let Some(given) = std::env::var("R_ENGINE_PHYSICS_TOOLS_SHA").ok().filter(|given| *given != tools) {
            println!("R_ENGINE_PHYSICS_TOOLS_SHA is {given}, but this tools/physics is {tools}: no receipt is read or written");
            return None;
        }
        let exe_sha = hex(&sha2::Sha256::digest(std::fs::read(exe).expect("read the r-engine to score")));
        Some(Receipt { file: file.into(), exe_sha, tools })
    }

    /// run.mjs's arguments as a receipt names them: without the script and `--r-engine <exe>`
    fn named<'a>(scores: &[&'a str]) -> Vec<&'a str> {
        let mut named = Vec::new();
        let mut rest = scores[1..].iter();
        while let Some(&arg) = rest.next() {
            if arg == "--r-engine" {
                rest.next();
            } else {
                named.push(arg);
            }
        }
        named
    }

    /// The line to print when the file holds the receipt of a passing scoring of this r-engine, this tools/physics and these
    /// arguments, which then stands for the scoring; None (score) for anything else, a missing or unreadable file too
    fn reusable(&self, scores: &[&str]) -> Option<String> {
        let found: serde_json::Value = serde_json::from_str(&std::fs::read_to_string(&self.file).ok()?).ok()?;
        let named = Self::named(scores);
        let args = found["args"].as_array()?;
        let same = found["code"] == 0
            && found["exeSha256"] == self.exe_sha.as_str()
            && found["toolsPhysicsSha"] == self.tools.as_str()
            && args.len() == named.len()
            && args.iter().zip(&named).all(|(arg, name)| arg.as_str() == Some(*name));
        let by = found["by"].as_str().unwrap_or("an unnamed writer");
        same.then(|| format!("run.mjs {}: the receipt in {} (by {by}) of a passing run of this r-engine and tools/physics stands for it", named.join(" "), self.file.display()))
    }

    /// Writes the receipt of this test's passing scoring, whole (`<file>.<pid>.tmp` renamed over the file), so a reader
    /// never sees half of one
    fn write(&self, scores: &[&str], scored: &Output) {
        let stdout = String::from_utf8_lossy(&scored.stdout);
        let lines: Vec<&str> = stdout.lines().collect();
        let body = serde_json::json!({
            "exeSha256": self.exe_sha,
            "code": scored.status.code(),
            "toolsPhysicsSha": self.tools,
            "args": Self::named(scores),
            "stdoutTail": lines[lines.len().saturating_sub(40)..].join("\n"),
            "at": chrono::Utc::now().to_rfc3339_opts(chrono::SecondsFormat::Millis, true),
            "by": "tests/physics.rs",
        });
        if let Some(parent) = self.file.parent().filter(|parent| !parent.as_os_str().is_empty()) {
            std::fs::create_dir_all(parent).expect("make the receipt's folder");
        }
        let mut temporary = self.file.clone().into_os_string();
        temporary.push(format!(".{}.tmp", std::process::id()));
        std::fs::write(&temporary, serde_json::to_string_pretty(&body).unwrap()).expect("write the receipt");
        std::fs::rename(&temporary, &self.file).expect("put the receipt in place");
    }
}

fn hex(bytes: &[u8]) -> String {
    bytes.iter().map(|byte| format!("{byte:02x}")).collect()
}

/// The git tree id `dir` would have in a commit holding its files (git's SHA-1 object format), read from the files alone, so
/// it needs neither git nor a checkout: a build's copy of the tree has none. A file's blob is its bytes with CRLF line
/// endings turned to LF, unless it holds a NUL byte (a checkout with core.autocrlf writes CRLF where git keeps LF, and git
/// leaves binary files as they are); every file is a plain one (mode 100644), as git has all of tools/physics; a folder
/// with no files is in no tree (Ok(None)). Anything else (an extra file, a file git keeps with CRLF, an executable) gives
/// another id, which a reader comparing it with git's own `HEAD:<dir>` takes for another tree: it can miss, never match
/// wrongly.
fn git_tree(dir: &Path) -> std::io::Result<Option<[u8; 20]>> {
    // (git orders a tree's entries by name, a folder's name as if it ended in '/')
    let mut entries: Vec<(Vec<u8>, &str, String, [u8; 20])> = Vec::new();
    for entry in std::fs::read_dir(dir)? {
        let entry = entry?;
        let name = entry.file_name().into_string().map_err(|name| std::io::Error::other(format!("{name:?} is not UTF-8")))?;
        if entry.file_type()?.is_dir() {
            if let Some(id) = git_tree(&entry.path())? {
                entries.push((format!("{name}/").into_bytes(), "40000", name, id));
            }
        } else {
            let id = git_object("blob", &without_crlf(std::fs::read(entry.path())?));
            entries.push((name.clone().into_bytes(), "100644", name, id));
        }
    }
    if entries.is_empty() {
        return Ok(None);
    }
    entries.sort_by(|a, b| a.0.cmp(&b.0));
    let mut tree = Vec::new();
    for (_, mode, name, id) in &entries {
        tree.extend_from_slice(format!("{mode} {name}\0").as_bytes());
        tree.extend_from_slice(id);
    }
    Ok(Some(git_object("tree", &tree)))
}

/// A file's bytes as git stores them from a checkout with core.autocrlf: CRLF as LF, unless the file holds a NUL byte
fn without_crlf(bytes: Vec<u8>) -> Vec<u8> {
    if bytes.contains(&0) || !bytes.windows(2).any(|pair| pair == b"\r\n") {
        return bytes;
    }
    let mut stored = Vec::with_capacity(bytes.len());
    for (index, &byte) in bytes.iter().enumerate() {
        if byte != b'\r' || bytes.get(index + 1) != Some(&b'\n') {
            stored.push(byte);
        }
    }
    stored
}

/// A git object's id: the SHA-1 of its kind, its length and its content
fn git_object(kind: &str, content: &[u8]) -> [u8; 20] {
    let mut sha = Sha1::new();
    sha.update(format!("{kind} {}\0", content.len()).as_bytes());
    sha.update(content);
    sha.finish()
}

/// SHA-1 (FIPS 180-4), the hash of git's object ids
struct Sha1 {
    state: [u32; 5],
    block: [u8; 64],
    filled: usize,
    length: u64,
}

impl Sha1 {
    fn new() -> Self {
        Sha1 { state: [0x6745_2301, 0xefcd_ab89, 0x98ba_dcfe, 0x1032_5476, 0xc3d2_e1f0], block: [0; 64], filled: 0, length: 0 }
    }

    fn update(&mut self, mut bytes: &[u8]) {
        self.length += bytes.len() as u64;
        while !bytes.is_empty() {
            let take = (64 - self.filled).min(bytes.len());
            self.block[self.filled..self.filled + take].copy_from_slice(&bytes[..take]);
            self.filled += take;
            bytes = &bytes[take..];
            if self.filled == 64 {
                self.compress();
                self.filled = 0;
            }
        }
    }

    fn compress(&mut self) {
        let mut w = [0u32; 80];
        for (word, bytes) in w.iter_mut().zip(self.block.chunks_exact(4)) {
            *word = u32::from_be_bytes([bytes[0], bytes[1], bytes[2], bytes[3]]);
        }
        for i in 16..80 {
            w[i] = (w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16]).rotate_left(1);
        }
        let [mut a, mut b, mut c, mut d, mut e] = self.state;
        for (i, &word) in w.iter().enumerate() {
            let (f, k) = match i / 20 {
                0 => ((b & c) | (!b & d), 0x5a82_7999),
                1 => (b ^ c ^ d, 0x6ed9_eba1),
                2 => ((b & c) | (b & d) | (c & d), 0x8f1b_bcdc),
                _ => (b ^ c ^ d, 0xca62_c1d6),
            };
            let t = a.rotate_left(5).wrapping_add(f).wrapping_add(e).wrapping_add(k).wrapping_add(word);
            (e, d, c, b, a) = (d, c, b.rotate_left(30), a, t);
        }
        for (state, value) in self.state.iter_mut().zip([a, b, c, d, e]) {
            *state = state.wrapping_add(value);
        }
    }

    fn finish(mut self) -> [u8; 20] {
        let bits = self.length * 8;
        self.update(&[0x80]);
        while self.filled != 56 {
            self.update(&[0]);
        }
        self.update(&bits.to_be_bytes());
        let mut id = [0; 20];
        for (bytes, word) in id.chunks_exact_mut(4).zip(self.state) {
            bytes.copy_from_slice(&word.to_be_bytes());
        }
        id
    }
}

/// The hashes above are git's: an empty blob, "abc" (FIPS 180-4's example) and a tree of one CRLF file and one folder have
/// the ids `git hash-object` and `git mktree` give them
#[test]
fn the_receipts_tree_ids_are_gits() {
    assert_eq!(hex(&git_object("blob", b"")), "e69de29bb2d1d6434b8b29ae775ad8c2e48c5391");
    let mut sha = Sha1::new();
    sha.update(b"abc");
    assert_eq!(hex(&sha.finish()), "a9993e364706816aba3e25717850c26c9cd0d89d");
    let dir = std::env::temp_dir().join(format!("r-engine-git-tree-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(dir.join("b")).unwrap();
    std::fs::write(dir.join("a.txt"), "one\r\ntwo\r\n").unwrap();
    std::fs::write(dir.join("b").join("c.txt"), "three\n").unwrap();
    std::fs::create_dir_all(dir.join("empty")).unwrap();
    let id = git_tree(&dir).unwrap().map(|id| hex(&id));
    std::fs::remove_dir_all(&dir).unwrap();
    assert_eq!(id.as_deref(), Some(TREE_OF_A_AND_B));
}

/// A receipt stands for the scoring only when it is of a passing run of the same r-engine, tools/physics and arguments
/// (`--r-engine <exe>` aside), whoever wrote it; anything else, a missing or unreadable file too, means scoring. What this
/// test writes, it reads back, and the temporary file is gone.
#[test]
fn a_receipt_stands_for_the_scoring_only_when_it_matches() {
    let dir = std::env::temp_dir().join(format!("r-engine-physics-receipt-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(&dir).unwrap();
    let receipt = Receipt { file: dir.join("receipt.json"), exe_sha: "e".repeat(64), tools: "7".repeat(40) };
    let scores = ["tools/physics/run.mjs", "--ci", "--r-engine", "some/r-engine.exe"];
    assert_eq!(Receipt::named(&scores), ["--ci"]);
    let gates = serde_json::json!({ "exeSha256": "e".repeat(64), "code": 0, "toolsPhysicsSha": "7".repeat(40), "args": ["--ci"], "stdoutTail": "", "at": "2026-12-06T05:00:00.000Z", "by": "merge-train-gates" });
    let reused = |changes: serde_json::Value| {
        let mut body = gates.clone();
        for (key, value) in changes.as_object().unwrap() {
            body[key.as_str()] = value.clone();
        }
        std::fs::write(&receipt.file, body.to_string()).unwrap();
        receipt.reusable(&scores)
    };
    assert!(receipt.reusable(&scores).is_none(), "no file");
    assert!(reused(serde_json::json!({})).is_some_and(|note| note.contains("merge-train-gates")));
    assert!(reused(serde_json::json!({ "code": 1 })).is_none());
    assert!(reused(serde_json::json!({ "exeSha256": "f".repeat(64) })).is_none());
    assert!(reused(serde_json::json!({ "toolsPhysicsSha": null })).is_none());
    assert!(reused(serde_json::json!({ "toolsPhysicsSha": "8".repeat(40) })).is_none());
    assert!(reused(serde_json::json!({ "args": ["--ci", "--out", "records"] })).is_none());
    assert!(reused(serde_json::json!({ "args": [] })).is_none());
    std::fs::write(&receipt.file, "{ half a receipt").unwrap();
    assert!(receipt.reusable(&scores).is_none(), "unreadable");
    let scored = Command::new("node").args(["-e", "console.log('scored')"]).output().expect("run Node");
    receipt.write(&scores, &scored);
    let written: serde_json::Value = serde_json::from_str(&std::fs::read_to_string(&receipt.file).unwrap()).unwrap();
    assert_eq!((written["by"].as_str(), &written["args"], written["code"].as_i64(), written["stdoutTail"].as_str()), (Some("tests/physics.rs"), &serde_json::json!(["--ci"]), Some(0), Some("scored")));
    assert!(receipt.reusable(&scores).is_some());
    assert_eq!(std::fs::read_dir(&dir).unwrap().count(), 1, "the temporary file is renamed over the receipt");
    std::fs::remove_dir_all(&dir).unwrap();
}

/// `git mktree` of a.txt ("one\ntwo\n") and folder b holding c.txt ("three\n")
const TREE_OF_A_AND_B: &str = "14e2553c6672ff1d243673b53831dea4ff7b5103";

#[test]
fn historical_contact_position_peaks() {
    let status = Command::new("node")
        .args(["tests/contact_peaks.mjs", env!("CARGO_BIN_EXE_r-engine")])
        .current_dir(env!("CARGO_MANIFEST_DIR"))
        .status()
        .expect("run the historical contact scenarios");
    assert!(status.success(), "historical contact position changed");
}
