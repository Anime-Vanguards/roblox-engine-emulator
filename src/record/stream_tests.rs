//! A streaming recorder's takes against the recording it writes (stream.rs): applied in order, the takes are that
//! recording.

use mlua::prelude::*;
use serde_json::{Map, Value as Json};

use super::{Recorder, Streamed};
use crate::{
    Engine, Options,
    lua::{self as engine_lua, globals::CallOutcome},
    scheduler,
};

/// A part that moves every frame, a part made under it that stays put and later moves on its own, a beam between an
/// attachment of each (one reference to an instance of an earlier take), an emitter switched on, a part that comes and
/// goes, a write that changes once.
const SCRIPT: &str = r#"
local a = Instance.new("Part")
a.Name = "A"
a.Anchored = true
a.Parent = workspace
local a0 = Instance.new("Attachment")
a0.Name = "A0"
a0.Parent = a
local emitter = Instance.new("ParticleEmitter")
emitter.Enabled = false
emitter.Parent = a
local frame = 0
game:GetService("RunService").Heartbeat:Connect(function()
    frame += 1
    a.CFrame = CFrame.new(frame, 5, 0)
    if frame == 3 then
        local b = Instance.new("Part")
        b.Name = "B"
        b.Anchored = true
        b.CFrame = CFrame.new(0, 10, 0)
        b.Parent = a
        local b1 = Instance.new("Attachment")
        b1.Name = "B1"
        b1.Parent = b
        local beam = Instance.new("Beam")
        beam.Attachment0 = a0
        beam.Attachment1 = b1
        beam.Parent = a
    end
    if frame == 4 then
        emitter.Enabled = true
    end
    if frame >= 6 then
        a.B.CFrame = CFrame.new(0, 10, frame)
    end
    if frame == 8 then
        local c = Instance.new("Part")
        c.Name = "C"
        c.Parent = workspace
    end
    if frame == 10 then
        a.Transparency = 0.5
    end
    if frame == 12 then
        workspace.C:Destroy()
    end
end)
"#;

/// The script run `frames` frames, taken after each; the takes and the recording written at the end.
fn takes(frames: u32) -> (Vec<Streamed>, Json, rbx_dom_weak::WeakDom) {
    let engine = Engine::new(Options { mode: "play".into(), ..Options::default() }).expect("engine");
    let lua = Lua::new();
    engine_lua::start(&lua, &engine).expect("start");
    let recorder = Recorder::install(&engine, 60.0);
    recorder.stream();
    let script = {
        let mut state = engine.state.borrow_mut();
        let class = engine.reflection.class_id("ModuleScript").unwrap();
        crate::instance::create_named(&mut state, &engine.reflection, class, "Harness")
    };
    let env = engine_lua::modules::environment(&lua, &engine, script).expect("environment");
    let function = lua.load(SCRIPT).set_name("=Harness").set_environment(env).into_function().expect("compile");
    let call = engine_lua::globals::call(&lua, &engine, function, LuaMultiValue::new()).expect("call");
    if let CallOutcome::Failed(message, _) = call.outcome().unwrap() {
        panic!("harness failed: {message}");
    }
    let mut taken = Vec::new();
    recorder.sample(&engine, 0);
    taken.push(recorder.take().expect("a take"));
    for frame in 1..=frames {
        scheduler::step(&lua, &engine, Some(1.0 / 60.0)).expect("frame");
        recorder.sample(&engine, frame);
        taken.push(recorder.take().expect("a take"));
    }
    let out = std::env::temp_dir().join(format!("ree-stream-test-{}-{}", std::process::id(), std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap().as_nanos()));
    recorder.write(&engine, &out, Map::new()).expect("write");
    let playback: Json = serde_json::from_str(&std::fs::read_to_string(out.join("playback.json")).unwrap()).unwrap();
    let scene = rbx_binary::from_reader(std::fs::read(out.join("scene.rbxm")).unwrap().as_slice()).expect("scene.rbxm");
    let _ = std::fs::remove_dir_all(&out);
    drop(lua);
    engine.teardown();
    (taken, playback, scene)
}

/// The instance at a dotted path of plain names (the test's names hold no dots).
fn at_path(dom: &rbx_dom_weak::WeakDom, path: &str) -> rbx_dom_weak::types::Ref {
    let mut current = dom.root_ref();
    for name in path.split('.').filter(|name| !name.is_empty()) {
        current = dom.get_by_ref(current).unwrap().children().iter().copied().find(|&child| dom.get_by_ref(child).unwrap().name == name).unwrap_or_else(|| panic!("no {path}"));
    }
    current
}

/// The tree as (depth, class, name) in order, and each Ref property as the path of what it names.
fn shape(dom: &rbx_dom_weak::WeakDom) -> Vec<String> {
    fn path_of(dom: &rbx_dom_weak::WeakDom, referent: rbx_dom_weak::types::Ref) -> String {
        let mut names = Vec::new();
        let mut current = referent;
        while current != dom.root_ref() && !current.is_none() {
            let instance = dom.get_by_ref(current).unwrap();
            names.push(instance.name.to_string());
            current = instance.parent();
        }
        names.reverse();
        names.join(".")
    }
    let mut lines = Vec::new();
    let mut stack: Vec<(rbx_dom_weak::types::Ref, usize)> = dom.root().children().iter().rev().map(|&child| (child, 0)).collect();
    while let Some((referent, depth)) = stack.pop() {
        let instance = dom.get_by_ref(referent).unwrap();
        let mut refs: Vec<String> = instance
            .properties
            .iter()
            .filter_map(|(name, value)| match value {
                rbx_dom_weak::types::Variant::Ref(target) if !target.is_none() => Some(format!("{name}={}", path_of(dom, *target))),
                _ => None,
            })
            .collect();
        refs.sort();
        lines.push(format!("{}{} {} {}", " ".repeat(depth), instance.class, instance.name, refs.join(",")));
        stack.extend(instance.children().iter().rev().map(|&child| (child, depth + 1)));
    }
    lines
}

#[test]
fn the_takes_applied_in_order_are_the_written_recording() {
    let (taken, written, scene) = takes(16);
    // the scene: each take's new instances grafted where it says, its references set by path
    let mut dom = rbx_dom_weak::WeakDom::new(rbx_dom_weak::InstanceBuilder::new("DataModel"));
    let mut refs = Vec::new();
    for take in &taken {
        if let Some(bytes) = &take.scene {
            let mut fragment = rbx_binary::from_reader(bytes.as_slice()).expect("a take's scene");
            let tops: Vec<_> = fragment.root().children().to_vec();
            assert_eq!(tops.len(), take.parents.len());
            for (top, parent) in tops.into_iter().zip(&take.parents) {
                let parent = at_path(&dom, parent);
                fragment.transfer(top, &mut dom, parent);
            }
        }
        for (instance, property, named) in &take.refs {
            let (instance, named) = (at_path(&dom, instance), at_path(&dom, named));
            dom.get_by_ref_mut(instance).unwrap().properties.insert(property.as_str().into(), rbx_dom_weak::types::Variant::Ref(named));
        }
        refs.extend(take.refs.iter().cloned());
    }
    assert_eq!(shape(&dom), shape(&scene));
    assert!(refs.iter().any(|(instance, property, named)| instance.ends_with("Beam") && property == "Attachment0" && named.ends_with("A0")), "{refs:?}");
    // the playback: the takes' actions in order, each target's keys in order, the frames
    let (mut actions, mut frames) = (Vec::new(), Vec::new());
    let mut motion: Vec<(String, Vec<Json>)> = Vec::new();
    for take in &taken {
        let entries: Json = serde_json::from_slice(&take.playback).unwrap();
        actions.extend(entries["actions"].as_array().unwrap().iter().cloned());
        frames.extend(entries["frames"].as_array().unwrap().iter().cloned());
        for entry in entries["motion"].as_array().unwrap() {
            let target = entry["target"].as_str().unwrap().to_string();
            let keys = entry["keys"].as_array().unwrap().iter().cloned();
            match motion.iter_mut().find(|(kept, _)| *kept == target) {
                Some((_, kept)) => kept.extend(keys),
                None => motion.push((target, keys.collect())),
            }
        }
    }
    assert_eq!(Json::Array(actions), written["actions"]);
    assert_eq!(Json::Array(frames), written["frames"]);
    assert_eq!(written["tweens"], Json::Array(Vec::new()));
    let written_motion: Vec<(String, Vec<Json>)> = written["motion"].as_array().unwrap().iter().map(|entry| (entry["target"].as_str().unwrap().to_string(), entry["keys"].as_array().unwrap().clone())).collect();
    assert_eq!(motion, written_motion);
    // B stays put under A (pinned at 0) until it moves itself, held at its rest the frame before
    let (_, b) = motion.iter().find(|(target, _)| target == "A.B").expect("B's keys");
    assert_eq!(b[0]["at"].as_f64(), Some(0.0));
    let held = b.iter().position(|key| key["at"].as_f64() == Some(super::encode::round(5.0 / 60.0))).expect("the held key");
    assert_eq!(b[held]["cframe"], b[0]["cframe"]);
    // A moved every frame: a key each (none dropped), after its rest held at frame 0
    let (_, a) = motion.iter().find(|(target, _)| target == "A").expect("A's keys");
    assert_eq!(a.len(), 17);
}

#[test]
fn a_recorder_that_does_not_stream_hands_over_nothing() {
    let engine = Engine::new(Options { mode: "play".into(), ..Options::default() }).expect("engine");
    let lua = Lua::new();
    engine_lua::start(&lua, &engine).expect("start");
    let recorder = Recorder::install(&engine, 60.0);
    recorder.sample(&engine, 0);
    assert!(recorder.take().is_none());
    drop(lua);
    engine.teardown();
}
