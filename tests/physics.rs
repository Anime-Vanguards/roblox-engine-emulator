//! Physics scenarios run against their checked-in Studio captures without a simulator in CI.
#![cfg(feature = "cli")]

use std::process::Command;

#[test]
fn physics_traces_and_parity() {
    let root = env!("CARGO_MANIFEST_DIR");
    for args in [
        vec!["--test", "tools/physics/test.mjs"],
        vec![
            "tools/physics/run.mjs",
            "--ci",
            "--ree",
            env!("CARGO_BIN_EXE_ree"),
        ],
    ] {
        let output = Command::new("node")
            .args(&args)
            .current_dir(root)
            .output()
            .expect("run the physics checks with Node");
        assert!(
            output.status.success(),
            "node {args:?}\n{}\n{}",
            String::from_utf8_lossy(&output.stdout),
            String::from_utf8_lossy(&output.stderr)
        );
    }
}

#[test]
fn historical_contact_position_peaks() {
    let status = Command::new("node")
        .args(["tests/contact_peaks.mjs", env!("CARGO_BIN_EXE_ree")])
        .current_dir(env!("CARGO_MANIFEST_DIR"))
        .status()
        .expect("run the historical contact scenarios");
    assert!(status.success(), "historical contact position changed");
}
