//! A streaming recorder's takes against the recording it writes (stream.rs): applied in order, the takes are that
//! recording.

use mlua::prelude::*;
use serde_json::{Map, Value as Json};

use super::{DeltaAction, DeltaTarget, DeltaValue, LiveDeltaFrame, Recorder, StreamOptions, Streamed};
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
    assert!(recorder.take_typed().is_none());
    drop(lua);
    engine.teardown();
}

fn run_script_typed(script_src: &str, frames: u32, options: StreamOptions) -> (Vec<LiveDeltaFrame>, Vec<u8>, Vec<u8>, Vec<u8>) {
    let engine = Engine::new(Options { mode: "play".into(), ..Options::default() }).expect("engine");
    let lua = Lua::new();
    engine_lua::start(&lua, &engine).expect("start");
    let recorder = Recorder::install(&engine, 60.0);
    recorder.stream_with(options);
    let script = {
        let mut state = engine.state.borrow_mut();
        let class = engine.reflection.class_id("ModuleScript").unwrap();
        crate::instance::create_named(&mut state, &engine.reflection, class, "Harness")
    };
    let env = engine_lua::modules::environment(&lua, &engine, script).expect("environment");
    let function = lua.load(script_src).set_name("=Harness").set_environment(env).into_function().expect("compile");
    let call = engine_lua::globals::call(&lua, &engine, function, LuaMultiValue::new()).expect("call");
    if let CallOutcome::Failed(message, _) = call.outcome().unwrap() {
        panic!("harness failed: {message}");
    }
    let mut taken = Vec::new();
    recorder.sample(&engine, 0);
    taken.push(recorder.take_typed().expect("a typed take"));
    for frame in 1..=frames {
        scheduler::step(&lua, &engine, Some(1.0 / 60.0)).expect("frame");
        recorder.sample(&engine, frame);
        taken.push(recorder.take_typed().expect("a typed take"));
    }
    let out = std::env::temp_dir().join(format!("ree-typed-test-{}-{}", std::process::id(), std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap().as_nanos()));
    recorder.write(&engine, &out, Map::new()).expect("write");
    let scene = std::fs::read(out.join("scene.rbxm")).unwrap();
    let playback = std::fs::read(out.join("playback.json")).unwrap();
    let camera = std::fs::read(out.join("camera.json")).unwrap();
    let _ = std::fs::remove_dir_all(&out);
    drop(lua);
    engine.teardown();
    (taken, scene, playback, camera)
}

fn run_script_serialized_bytes(script_src: &str, frames: u32, options: StreamOptions) -> (Vec<u8>, Vec<u8>, Vec<u8>) {
    let engine = Engine::new(Options { mode: "play".into(), ..Options::default() }).expect("engine");
    let lua = Lua::new();
    engine_lua::start(&lua, &engine).expect("start");
    let recorder = Recorder::install(&engine, 60.0);
    recorder.stream_with(options);
    let script = {
        let mut state = engine.state.borrow_mut();
        let class = engine.reflection.class_id("ModuleScript").unwrap();
        crate::instance::create_named(&mut state, &engine.reflection, class, "Harness")
    };
    let env = engine_lua::modules::environment(&lua, &engine, script).expect("environment");
    let function = lua.load(script_src).set_name("=Harness").set_environment(env).into_function().expect("compile");
    let call = engine_lua::globals::call(&lua, &engine, function, LuaMultiValue::new()).expect("call");
    if let CallOutcome::Failed(message, _) = call.outcome().unwrap() {
        panic!("harness failed: {message}");
    }
    recorder.sample(&engine, 0);
    let _ = recorder.take().expect("a take");
    for frame in 1..=frames {
        scheduler::step(&lua, &engine, Some(1.0 / 60.0)).expect("frame");
        recorder.sample(&engine, frame);
        let _ = recorder.take().expect("a take");
    }
    let out = std::env::temp_dir().join(format!("ree-ser-test-{}-{}", std::process::id(), std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap().as_nanos()));
    recorder.write(&engine, &out, Map::new()).expect("write");
    let scene = std::fs::read(out.join("scene.rbxm")).unwrap();
    let playback = std::fs::read(out.join("playback.json")).unwrap();
    let camera = std::fs::read(out.join("camera.json")).unwrap();
    let _ = std::fs::remove_dir_all(&out);
    drop(lua);
    engine.teardown();
    (scene, playback, camera)
}

#[test]
fn typed_takes_match_serialized_takes_and_written_recording_byte_for_byte() {
    let (typed_takes, typed_scene, typed_pb, typed_cam) = run_script_typed(SCRIPT, 16, StreamOptions::default());
    let (ser_scene, ser_pb, ser_cam) = run_script_serialized_bytes(SCRIPT, 16, StreamOptions::default());
    assert_eq!(typed_scene, ser_scene, "scene.rbxm bytes differed between take_typed and take");
    assert_eq!(typed_pb, ser_pb, "playback.json bytes differed between take_typed and take");
    assert_eq!(typed_cam, ser_cam, "camera.json bytes differed between take_typed and take");

    // Reconstruct WeakDom directly from LiveDeltaFrame and compare tree shape & refs to scene.rbxm
    let mut dom = rbx_dom_weak::WeakDom::new(rbx_dom_weak::InstanceBuilder::new("DataModel"));
    let root = dom.root_ref();
    let mut record_refs: Vec<rbx_dom_weak::types::Ref> = Vec::new();
    let mut folders: std::collections::HashMap<&'static str, rbx_dom_weak::types::Ref> = std::collections::HashMap::new();
    let mut all_actions = Vec::new();
    let mut motion_targets: std::collections::HashMap<u32, usize> = std::collections::HashMap::new();
    for take in typed_takes {
        let base = record_refs.len();
        for inst in &take.instances {
            if let Some(folder) = inst.create_folder {
                let r = dom.insert(root, rbx_dom_weak::InstanceBuilder::new(folder.class_name).with_name(folder.name));
                folders.insert(folder.name, r);
            }
            assert_eq!(inst.record_id as usize, record_refs.len());
            let parent = match (inst.parent_record, inst.parent_folder) {
                (Some(p), _) => record_refs[p as usize],
                (None, Some(folder)) => folders[folder],
                (None, None) => root,
            };
            let r = dom.insert(parent, rbx_dom_weak::InstanceBuilder::new(&inst.class_name).with_name(&inst.name).with_properties(inst.properties.iter().cloned()));
            record_refs.push(r);
        }
        for (offset, inst) in take.instances.iter().enumerate() {
            for &(prop, target) in &inst.inline_refs {
                dom.get_by_ref_mut(record_refs[base + offset]).unwrap().properties.insert(prop, rbx_dom_weak::types::Variant::Ref(record_refs[target as usize]));
            }
        }
        for builder in take.file_roots {
            dom.insert(root, builder);
        }
        for r in &take.refs {
            dom.get_by_ref_mut(record_refs[r.source_record as usize]).unwrap().properties.insert(r.property, rbx_dom_weak::types::Variant::Ref(record_refs[r.target_record as usize]));
        }
        all_actions.extend(take.actions);
        for m in &take.motion {
            *motion_targets.entry(m.record_id).or_default() += m.keys_len as usize;
        }
    }
    let written_scene = rbx_binary::from_reader(typed_scene.as_slice()).unwrap();
    let written_pb: Json = serde_json::from_slice(&typed_pb).unwrap();
    assert_eq!(shape(&dom), shape(&written_scene));
    let written_actions = written_pb["actions"].as_array().unwrap();
    assert_eq!(all_actions.len(), written_actions.len());
    for (typed_act, written_act) in all_actions.iter().zip(written_actions) {
        if let DeltaAction::Set { property, value, .. } = typed_act {
            assert_eq!(value.to_json(), written_act["set"][property.as_str()], "DeltaValue::to_json mismatch for {property}");
        }
    }
    assert_eq!(motion_targets.len(), written_pb["motion"].as_array().unwrap().len());
}

#[test]
fn skip_screen_gui_omits_screen_guis_while_keeping_adorned_world_guis() {
    const GUI_SCRIPT: &str = r#"
local Players = game:GetService("Players")
local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
if not pg then
    pg = Instance.new("PlayerGui")
    pg.Parent = Players.LocalPlayer
end
local board = Instance.new("Part")
board.Name = "Board"
board.Anchored = true
board.Parent = workspace

local hud = Instance.new("ScreenGui")
hud.Name = "Hud"
hud.Parent = pg
local lbl = Instance.new("TextLabel")
lbl.Name = "Shimmer"
lbl.Text = "0"
lbl.Parent = hud

local portal = Instance.new("SurfaceGui")
portal.Name = "PortalSurface"
portal.Adornee = board
portal.Parent = pg
local plbl = Instance.new("TextLabel")
plbl.Name = "PortalLabel"
plbl.Text = "A"
plbl.Parent = portal

local nested = Instance.new("BillboardGui")
nested.Name = "NestedBoard"
nested.Adornee = board
nested.Parent = hud
local nlbl = Instance.new("TextLabel")
nlbl.Name = "NestedLabel"
nlbl.Text = "X"
nlbl.Parent = nested

local frame = 0
game:GetService("RunService").Heartbeat:Connect(function()
    frame += 1
    -- ScreenGui-only mutations and child churn every frame
    lbl.Text = tostring(frame)
    local popup = Instance.new("Frame")
    popup.Name = "Popup" .. tostring(frame)
    popup.Parent = hud
    if frame == 3 then
        plbl.Text = "B"
        nlbl.Text = "Y"
    end
end)
"#;
    let (takes, scene_bytes, _, _) = run_script_typed(GUI_SCRIPT, 6, StreamOptions { skip_screen_gui: true });
    let scene_dom = rbx_binary::from_reader(scene_bytes.as_slice()).unwrap();
    let tree = shape(&scene_dom);
    // ScreenGui, Shimmer, and Popup frames must NOT be recorded
    assert!(!tree.iter().any(|l| l.contains("ScreenGui") || l.contains("Shimmer") || l.contains("Popup")), "ScreenGui leaked into scene: {tree:?}");
    // Both direct SurfaceGui and nested BillboardGui adorned to Board MUST be recorded
    assert!(tree.iter().any(|l| l.contains("SurfaceGui PortalSurface")), "direct adorned SurfaceGui missing: {tree:?}");
    assert!(tree.iter().any(|l| l.contains("BillboardGui NestedBoard")), "nested adorned BillboardGui missing: {tree:?}");
    // Steady-state ScreenGui-only frames (1, 2, 4, 5, 6) must produce zero ScreenGui actions
    let mut saw_portal_update = false;
    let mut saw_nested_update = false;
    let mut id_to_name: std::collections::HashMap<u32, String> = std::collections::HashMap::new();
    for take in &takes {
        for inst in &take.instances {
            id_to_name.insert(inst.record_id, inst.name.clone());
        }
        for action in &take.actions {
            if let DeltaAction::Set { target: DeltaTarget::Record(id), property, .. } = action {
                let name = id_to_name.get(id).map(String::as_str).unwrap_or("");
                assert_ne!(name, "Shimmer", "ScreenGui TextLabel update leaked across bridge");
                if name == "PortalLabel" && property.as_str() == "Text" {
                    saw_portal_update = true;
                }
                if name == "NestedLabel" && property.as_str() == "Text" {
                    saw_nested_update = true;
                }
            }
        }
    }
    assert!(saw_portal_update, "adorned SurfaceGui update was dropped");
    assert!(saw_nested_update, "nested adorned BillboardGui update was dropped");
}

#[test]
fn nested_bone_chain_matches_serialized_take_byte_for_byte() {
    const BONE_SCRIPT: &str = r#"
local root = Instance.new("Part")
root.Name = "RigPart"
root.Anchored = true
root.CFrame = CFrame.new(1, 2, 3)
root.Parent = workspace

local bones = {}
local parent = root
for i = 1, 5 do
    local b = Instance.new("Bone")
    b.Name = "B" .. tostring(i)
    b.CFrame = CFrame.new(0, 1, 0)
    b.Parent = parent
    bones[i] = b
    parent = b
end
local tip = Instance.new("Attachment")
tip.Name = "Tip"
tip.CFrame = CFrame.new(0.5, 0, 0)
tip.Parent = parent

local frame = 0
game:GetService("RunService").Heartbeat:Connect(function()
    frame += 1
    root.CFrame = CFrame.new(frame, 2, 3) * CFrame.Angles(0, frame * 0.1, 0)
    for i = 1, 5 do
        bones[i].Transform = CFrame.Angles(frame * 0.05 * i, 0, 0)
    end
    tip.CFrame = CFrame.new(0.5, frame * 0.02, 0)
end)
"#;
    let (_, typed_scene, typed_pb, typed_cam) = run_script_typed(BONE_SCRIPT, 8, StreamOptions::default());
    let (ser_scene, ser_pb, ser_cam) = run_script_serialized_bytes(BONE_SCRIPT, 8, StreamOptions::default());
    assert_eq!(typed_scene, ser_scene);
    assert_eq!(typed_pb, ser_pb);
    assert_eq!(typed_cam, ser_cam);
}

#[test]
fn typed_delta_actions_preserve_integer_enum_and_float_values() {
    // Direct lossless round-trip check for every serde_json::Number representation
    for (sample, expect_int, expect_uint, expect_float) in [
        (serde_json::json!(-3i64), Some(-3i64), None, Some(-3.0)),
        (serde_json::json!(21u16), Some(21i64), Some(21u64), Some(21.0)),
        (serde_json::json!(u64::MAX), None, Some(u64::MAX), Some(u64::MAX as f64)),
        (serde_json::json!(0.25f64), None, None, Some(0.25)),
        (serde_json::json!(288.0f64), None, None, Some(288.0)),
    ] {
        let roundtripped = DeltaValue::from_json(&sample).to_json();
        assert_eq!(roundtripped, sample, "DeltaValue roundtrip changed JSON representation for {sample}");
        assert_eq!(roundtripped.as_i64(), expect_int);
        assert_eq!(roundtripped.as_u64(), expect_uint);
        assert_eq!(roundtripped.as_f64(), expect_float);
    }

    const VALUE_SCRIPT: &str = r#"
local Players = game:GetService("Players")
local p = Instance.new("Part")
p.Name = "PropPart"
p.Anchored = true
p.Parent = workspace
local bb = Instance.new("BillboardGui")
bb.Name = "PropBoard"
bb.Parent = p
local lbl = Instance.new("TextLabel")
lbl.Name = "PropLabel"
lbl.ZIndex = 1
lbl.Visible = true
lbl.Parent = bb

local frame = 0
game:GetService("RunService").Heartbeat:Connect(function()
    frame += 1
    if frame == 2 then
        p.Material = Enum.Material.Neon
        p.Transparency = 0.25
        lbl.Visible = false
        lbl.ZIndex = -3
        Players.LocalPlayer.TeamColor = BrickColor.new("Bright red")
    end
end)
"#;
    let (typed_takes, _, typed_pb, _) = run_script_typed(VALUE_SCRIPT, 4, StreamOptions::default());
    let written_pb: Json = serde_json::from_slice(&typed_pb).unwrap();
    let written_actions = written_pb["actions"].as_array().unwrap();
    let typed_actions: Vec<DeltaAction> = typed_takes.into_iter().flat_map(|t| t.actions).collect();
    assert_eq!(typed_actions.len(), written_actions.len());

    let mut saw_team_color_int = false;
    let mut saw_material = false;
    let mut saw_zindex = false;
    let mut saw_transparency = false;
    let mut saw_visible_bool = false;
    for (typed_act, written_act) in typed_actions.iter().zip(written_actions) {
        if let DeltaAction::Set { property, value, .. } = typed_act {
            let roundtripped = value.to_json();
            let expected = &written_act["set"][property.as_str()];
            assert_eq!(&roundtripped, expected, "JSON mismatch for {property}");
            match property.as_str() {
                "TeamColor" => {
                    assert!(matches!(value, DeltaValue::Int(21) | DeltaValue::Uint(21)), "BrickColor TeamColor lost integer tag: {value:?}");
                    assert_eq!(roundtripped.as_u64(), Some(21));
                    saw_team_color_int = true;
                }
                "Material" => {
                    assert_eq!(roundtripped.as_f64(), Some(288.0));
                    saw_material = true;
                }
                "ZIndex" => {
                    assert_eq!(roundtripped.as_f64(), Some(-3.0));
                    saw_zindex = true;
                }
                "Transparency" => {
                    assert_eq!(value, &DeltaValue::Float(0.25));
                    assert_eq!(roundtripped.as_f64(), Some(0.25));
                    saw_transparency = true;
                }
                "Visible" => {
                    assert_eq!(value, &DeltaValue::Bool(false));
                    saw_visible_bool = true;
                }
                _ => {}
            }
        }
    }
    assert!(saw_team_color_int, "missing BrickColor TeamColor action");
    assert!(saw_material, "missing Material action");
    assert!(saw_zindex, "missing ZIndex action");
    assert!(saw_transparency, "missing Transparency action");
    assert!(saw_visible_bool, "missing Visible action");
}
