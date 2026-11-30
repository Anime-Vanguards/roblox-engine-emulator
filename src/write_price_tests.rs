//! What scripts' property writes cost on the work clock against a 0.747 client's and server's measured prices (cost.rs
//! numeric_string, name_write): each test runs one script on a client engine and a server engine and reads
//! the price of each row (two writes a call, the median call of 50, less an empty call and a quiet write's) from its prints.

use std::{collections::HashMap, rc::Rc};

use mlua::prelude::*;

use super::{
    Engine, Options, RunContext,
    lua::{self as engine_lua, globals::CallOutcome},
};

/// The rows' helpers: `Row(Name, Call)` prints `price <Name> <ns>`, the price of one of Call's two writes less a quiet write's
const LIB: &str = r#"
local function Each(Call)
	Call()
	local Start = os.clock()
	for _ = 1, 50 do
		Call()
	end
	return (os.clock() - Start) / 50
end
local Holder = Instance.new("Folder")
Holder.Parent = workspace
local QuietPart = Instance.new("Part")
QuietPart.Anchored = true
QuietPart.Parent = Holder
QuietPart.Transparency = 0.1
local Empty = Each(function() end)
local Quiet = Each(function() QuietPart.Transparency = 0.1 QuietPart.Transparency = 0.1 end) - Empty
function Row(Name, Call)
	print(string.format("price %s %.1f", Name, (Each(Call) - Empty - Quiet) / 2 * 1e9))
end
"#;

fn start(server: bool) -> (Lua, Rc<Engine>) {
    let options = if server {
        Options { mode: "play".into(), run_context: RunContext::Server, local_player: false, ..Options::default() }
    } else {
        Options { mode: "play".into(), ..Options::default() }
    };
    let engine = Engine::new(options).expect("engine");
    let lua = Lua::new();
    engine_lua::start(&lua, &engine).expect("start");
    (lua, engine)
}

/// Runs `source` (after [`LIB`], in a frame's work) on a client or a server engine: each row's price in ns over a quiet write
#[inline(never)]
fn prices(server: bool, source: &str) -> HashMap<String, f64> {
    let (lua, engine) = start(server);
    let script = {
        let mut state = engine.state.borrow_mut();
        let class = engine.reflection.class_id("ModuleScript").unwrap();
        super::instance::create_named(&mut state, &engine.reflection, class, "Test")
    };
    let env = engine_lua::modules::environment(&lua, &engine, script).expect("environment");
    let function = lua.load(format!("task.wait()\n{LIB}\n{source}")).set_name("=Test").set_environment(env).into_function().expect("compile");
    let call = engine_lua::globals::call(&lua, &engine, function, LuaMultiValue::new()).expect("call");
    crate::scheduler::run_until(&lua, &engine, 1.0).expect("run");
    match call.outcome().unwrap() {
        CallOutcome::Failed(message, trace) => panic!("test script failed: {message}\n{}", trace.unwrap_or_default()),
        CallOutcome::Pending => panic!("test script did not finish"),
        CallOutcome::Finished(_) => {}
    }
    let state = engine.state.borrow();
    let mut found = HashMap::new();
    for line in &state.output.entries {
        if let Some(rest) = line.message.strip_prefix("price ") {
            let (name, ns) = rest.rsplit_once(' ').expect("a price line");
            found.insert(name.to_string(), ns.parse().expect("a price"));
        }
    }
    found
}

fn near(prices: &HashMap<String, f64>, row: &str, want_ns: f64, within: f64, side: &str) {
    let got = *prices.get(row).unwrap_or_else(|| panic!("{side}: no row {row} in {prices:?}"));
    assert!((got - want_ns).abs() <= within, "{side} {row}: {got} ns over a quiet write, not {want_ns}");
}

/// A numeric string written to a number property costs a client and a server its parse more than the number does, by member,
/// changing the value or not (cost.rs numeric_string: measured in roblox-sim's 0.747 client and server); a member not measured,
/// nothing more. Each was charged nothing more before.
#[test]
fn numeric_strings_cost_their_parse_by_member() {
    // (owner class, property, the instance, two values)
    let members: [(&str, &str, &str, &str, &str); 12] = [
        ("BasePart", "Transparency", r#"local X = Instance.new("Part") X.Anchored = true X.Parent = Holder"#, "0.1", "0.2"),
        ("BasePart", "Reflectance", r#"local X = Instance.new("Part") X.Anchored = true X.Parent = Holder"#, "0.1", "0.2"),
        ("NumberValue", "Value", r#"local X = Instance.new("NumberValue") X.Parent = Holder"#, "1", "2"),
        ("IntValue", "Value", r#"local X = Instance.new("IntValue") X.Parent = Holder"#, "1", "2"),
        ("GuiObject", "BackgroundTransparency", r#"local X = Instance.new("Frame")"#, "0.1", "0.2"),
        ("GuiObject", "Rotation", r#"local X = Instance.new("Frame")"#, "10", "20"),
        ("TextLabel", "TextSize", r#"local X = Instance.new("TextLabel")"#, "14", "18"),
        ("Humanoid", "WalkSpeed", r#"local M = Instance.new("Model") local X = Instance.new("Humanoid") X.Parent = M M.Parent = Holder"#, "16", "20"),
        ("Camera", "FieldOfView", r#"local X = Instance.new("Camera") X.Parent = Holder"#, "70", "80"),
        ("Light", "Brightness", r#"local Q = Instance.new("Part") Q.Anchored = true Q.Parent = Holder local X = Instance.new("PointLight") X.Parent = Q"#, "1", "2"),
        ("ParticleEmitter", "Rate", r#"local Q = Instance.new("Part") Q.Anchored = true Q.Parent = Holder local X = Instance.new("ParticleEmitter") X.Enabled = false X.Parent = Q"#, "10", "20"),
        ("Beam", "Width0", r#"local Q = Instance.new("Part") Q.Anchored = true Q.Parent = Holder local X = Instance.new("Beam") X.Parent = Q"#, "1", "2"),
    ];
    let mut source = String::new();
    for (owner, property, make, a, b) in members {
        let label = format!("{owner}.{property}");
        source.push_str(&format!(
            "do\n{make}\nRow(\"num {label}\", function() X.{property} = {a} X.{property} = {b} end)\nRow(\"str {label}\", function() X.{property} = \"{a}\" X.{property} = \"{b}\" end)\n\
             X.{property} = {a}\nRow(\"held {label}\", function() X.{property} = \"{a}\" X.{property} = \"{a}\" end)\nRow(\"heldnum {label}\", function() X.{property} = {a} X.{property} = {a} end)\nend\n"
        ));
    }
    // (a member not measured takes a string at its number's price: a Sound's RollOffMinDistance)
    source.push_str("do\nlocal X = Instance.new(\"Sound\") X.Parent = Holder\nRow(\"num other\", function() X.RollOffMinDistance = 10 X.RollOffMinDistance = 20 end)\nRow(\"str other\", function() X.RollOffMinDistance = \"10\" X.RollOffMinDistance = \"20\" end)\nend\n");
    for server in [false, true] {
        let side = if server { "server" } else { "client" };
        let found = prices(server, &source);
        for (owner, property, ..) in members {
            let label = format!("{owner}.{property}");
            let extra = crate::cost::numeric_string(owner, property, server).unwrap_or_else(|| panic!("{label} priced")) * 1e9;
            let num = found[&format!("num {label}")];
            near(&found, &format!("str {label}"), num + extra, 1.0, side);
            let held = found[&format!("heldnum {label}")];
            near(&found, &format!("held {label}"), held + extra, 1.0, side);
        }
        near(&found, "str other", found["num other"], 1.0, side);
    }
}

/// A Name write that changes it costs by class and by whether the instance is in the DataModel (cost.rs name_write, a 0.747
/// client): about 0.21 us inside for most classes, 0.10 out of it, dearer for GUI objects and parts; a class not measured keeps
/// 0.30. A server pays the same.
/// Each was 0.30 everywhere before.
#[test]
fn name_writes_cost_by_class_and_place() {
    let classes = ["Part", "MeshPart", "Model", "Folder", "Frame", "TextButton", "ScreenGui", "NumberValue", "Sound", "Decal", "Humanoid", "Sky"];
    let mut source = String::new();
    for class in classes {
        source.push_str(&format!(
            "do\nlocal X = Instance.new(\"{class}\") X.Parent = Holder\nRow(\"in {class}\", function() X.Name = \"a\" X.Name = \"b\" end)\n\
             local L = Instance.new(\"{class}\") local F = Instance.new(\"Folder\") L.Parent = F\nRow(\"loose {class}\", function() L.Name = \"a\" L.Name = \"b\" end)\n\
             local N = Instance.new(\"{class}\")\nRow(\"out {class}\", function() N.Name = \"a\" N.Name = \"b\" end)\nend\n"
        ));
    }
    let quiet = crate::cost::WRITE_QUIET * 1e9;
    for server in [false, true] {
        let side = if server { "server" } else { "client" };
        let found = prices(server, &source);
        let replicated = 0.0;
        for class in classes {
            let (inside, outside) = match (crate::cost::name_write(class, true), crate::cost::name_write(class, false)) {
                (Some(inside), Some(outside)) => (inside * 1e9, outside * 1e9),
                _ => (300.0, 300.0),
            };
            // (a part in the Workspace pays its ancestors' levels on any change too: cost.rs ancestor_levels, about 0.01 us here)
            let levels = if class.ends_with("Part") { 12.0 } else { 1.0 };
            near(&found, &format!("in {class}"), inside + replicated - quiet, levels, side);
            near(&found, &format!("loose {class}"), outside - quiet, 1.0, side);
            near(&found, &format!("out {class}"), outside - quiet, 1.0, side);
        }
    }
}
