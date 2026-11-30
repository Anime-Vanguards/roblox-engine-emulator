//! The style classes' data through the script API and the blobs a model file holds them in. The bytes are a 0.747 client's
//! (tests/data/styles/styles.rbxm: SerializationService's model of a folder of style instances, what
//! tools/parity's style probes' spec calls styles.rbxm).

use std::{path::Path, rc::Rc};

use mlua::prelude::*;

use super::codec::{self, Held, Transition};
use crate::{
    Engine, Options, Reflection,
    lua::{self as engine_lua, globals::CallOutcome},
    scheduler,
    value::Value,
};

fn start() -> (Lua, Rc<Engine>) {
    let engine = Engine::new(Options::default()).expect("engine");
    let lua = Lua::new();
    engine_lua::start(&lua, &engine).expect("start");
    (lua, engine)
}

/// Runs `source` as a script, then the clock to `until`: the output lines ("kind: message")
fn run_in(lua: &Lua, engine: &Rc<Engine>, source: &str, until: f64) -> Vec<String> {
    let script = {
        let mut state = engine.state.borrow_mut();
        let class = engine.reflection.class_id("ModuleScript").unwrap();
        crate::instance::create_named(&mut state, &engine.reflection, class, "Test")
    };
    let env = engine_lua::modules::environment(lua, engine, script).expect("environment");
    let function = lua.load(source).set_name("=Test").set_environment(env).into_function().expect("compile");
    let call = engine_lua::globals::call(lua, engine, function, LuaMultiValue::new()).expect("call");
    if let CallOutcome::Failed(message, _) = call.outcome().unwrap() {
        panic!("test script failed: {message}");
    }
    scheduler::run_until(lua, engine, until).unwrap();
    if let Err(message) = call.finish(lua, engine) {
        panic!("test script failed: {message}");
    }
    engine.state.borrow().output.entries.iter().map(|entry| format!("{}: {}", entry.kind, entry.message)).collect()
}

fn run(source: &str) -> Vec<String> {
    let (lua, engine) = start();
    run_in(&lua, &engine, source, 0.2)
}

fn model_path() -> std::path::PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("tests").join("data").join("styles").join("styles.rbxm")
}

/// Every style blob of the model file as the client wrote it (tests/data/styles/blobs.txt): (class, name, property, bytes)
fn model_blobs() -> Vec<(String, String, String, Vec<u8>)> {
    let text = std::fs::read_to_string(model_path().with_file_name("blobs.txt")).unwrap();
    let mut out = Vec::new();
    for line in text.lines().filter(|line| !line.starts_with('#') && !line.is_empty()) {
        let parts: Vec<&str> = line.split(' ').collect();
        let hex = parts[3];
        let bytes = (0..hex.len()).step_by(2).map(|at| u8::from_str_radix(&hex[at..at + 2], 16).unwrap()).collect();
        out.push((parts[0].to_string(), parts[1].to_string(), parts[2].to_string(), bytes));
    }
    out
}

/// A client's blobs decode, and encode back to the same bytes: values of every type the model holds, a token, a name no class
/// has, the transitions with the default `*`, and a query's seven conditions.
#[test]
fn a_clients_blobs_decode_and_encode_back_byte_for_byte() {
    let reflection = Reflection::shared().unwrap();
    let blobs = model_blobs();
    assert_eq!(blobs.iter().filter(|(_, _, property, _)| property == "PropertiesSerialize").count(), 23);
    assert_eq!(blobs.iter().filter(|(_, _, property, _)| property == "ConditionsSerialize").count(), 2);
    for (class, name, property, bytes) in &blobs {
        if property == "PropertyTransitionsSerialize" {
            let transitions = codec::decode_transitions(bytes);
            assert_eq!(&codec::encode_transitions(&transitions), bytes, "{class} {name} {property}");
        } else {
            let table = codec::decode_table(&reflection, bytes);
            assert!(table.iter().all(|(_, held)| matches!(held, Held::Value(_))), "{class} {name}: {table:?}");
            assert_eq!(&codec::encode_table(&reflection, &table), bytes, "{class} {name} {property}");
        }
    }
    let find = |name: &str, property: &str| blobs.iter().find(|blob| blob.1 == name && blob.2 == property).map(|blob| blob.3.clone()).unwrap();
    let table = |name: &str| codec::decode_table(&reflection, &find(name, "PropertiesSerialize"));
    let shown = |name: &str| table(name).iter().map(|(key, held)| format!("{key}={held:?}")).collect::<Vec<_>>().join(",");
    assert_eq!(find("Empty", "PropertiesSerialize"), [0, 0, 0, 0]);
    assert!(table("Empty").is_empty());
    assert_eq!(shown("Num"), "BackgroundTransparency=Value(Number(0.5))");
    assert_eq!(shown("Int"), "ZIndex=Value(Number(3.0))");
    assert_eq!(shown("Tok"), "BackgroundColor3=Value(String(\"$Tok\"))");
    assert_eq!(shown("Content"), "ImageContent=Value(String(\"rbxassetid://123\"))");
    assert_eq!(shown("Nope"), "Nope=Value(Number(5.0))");
    let Held::Value(Value::EnumItem(item)) = &table("Enum")[0].1 else { panic!("{:?}", table("Enum")) };
    assert_eq!(reflection.enum_item_path(*item), "Enum.TextXAlignment.Left");
    let Held::Value(Value::Font(font)) = &table("Font")[0].1 else { panic!("{:?}", table("Font")) };
    assert_eq!(
        (&*font.family.to_str_lossy(), &*reflection.enum_item_info(font.weight).name, &*reflection.enum_item_info(font.style).name),
        ("rbxasset://fonts/families/Arial.json", "Bold", "Italic")
    );
    // (sorted by name: the blob's order)
    assert_eq!(table("Two").iter().map(|(key, _)| key.to_string()).collect::<Vec<_>>(), ["BackgroundTransparency", "LayoutOrder"]);
    assert_eq!(table("Seq").iter().map(|(key, _)| key.to_string()).collect::<Vec<_>>(), ["Color", "Transparency"]);
    // the transitions: none, one, the default
    assert_eq!(find("Num", "PropertyTransitionsSerialize"), [2, 0, 0, 0, 0, 0]);
    assert_eq!(
        codec::decode_transitions(&find("Trans", "PropertyTransitionsSerialize")),
        [("BackgroundTransparency".into(), Transition { time: 0.25, delay: 0.5, repeats: 2, style: 0, direction: 0, reverses: true })]
    );
    assert_eq!(
        codec::decode_transitions(&find("Trans2", "PropertyTransitionsSerialize")),
        [("*".into(), Transition { time: 0.3, delay: 0.0, repeats: 0, style: 3, direction: 1, reverses: false })]
    );
    let conditions = codec::decode_table(&reflection, &find("Q", "ConditionsSerialize"));
    assert_eq!(
        conditions.iter().map(|(key, _)| key.to_string()).collect::<Vec<_>>(),
        ["AspectRatioRange", "MaxSize", "MinSize", "PreferredInput", "PreferredTextSize", "ReducedMotionEnabled", "ViewportDisplaySize"]
    );
    // a cut or foreign blob holds what parses whole
    let bytes = find("Two", "PropertiesSerialize");
    assert_eq!(codec::decode_table(&reflection, &bytes[..bytes.len() - 3]).len(), 1);
    assert!(codec::decode_table(&reflection, &[]).is_empty() && codec::decode_transitions(&[1]).is_empty());
    let mut foreign = vec![1, 0, 0, 0, 1, 0, 0, 0, b'A', 0x7f];
    foreign.extend_from_slice(&[1, 2, 3]);
    assert!(codec::decode_table(&reflection, &foreign).is_empty());
    // a model ree writes (a recording's scene) holds the transitions as the client's bytes: rbx-dom does not know the property, and
    // the bytes are no UTF-8 (record/encode.rs untyped_variant). It leaves PropertiesSerialize out, which rbx_binary 2.0.1 cannot
    // write (rbx-dom gives it the Attributes type: UnsupportedPropType would fail the whole file).
    let engine = Engine::new(Options::default()).expect("engine");
    let transitions = find("Trans", "PropertyTransitionsSerialize");
    let written = |bytes: &[u8]| Value::String(crate::value::Str::new(bytes));
    let attributes = &crate::record::encode::dom_property("StyleRule", "PropertiesSerialize").expect("rbx-dom's descriptor").data_type;
    assert!(crate::record::encode::to_variant(&engine, &written(&find("Seq", "PropertiesSerialize")), attributes, &|_| None).is_none());
    let mut dom = rbx_dom_weak::WeakDom::new(rbx_dom_weak::InstanceBuilder::new("Folder"));
    let root = dom.root_ref();
    let rule = dom.insert(
        root,
        rbx_dom_weak::InstanceBuilder::new("StyleRule")
            .with_property("PropertyTransitionsSerialize", crate::record::encode::untyped_variant(&engine, &written(&transitions), crate::reflection::EngineType::Other).unwrap()),
    );
    let mut file = Vec::new();
    rbx_binary::to_writer(&mut file, &dom, &[rule]).unwrap();
    let (read, _) = crate::project::decode_model(&file).unwrap();
    let copy = read.get_by_ref(read.root().children()[0]).unwrap();
    let back = copy.properties.get(&rbx_dom_weak::ustr("PropertyTransitionsSerialize")).and_then(|variant| crate::value::from_dom(&reflection, variant));
    assert!(matches!(&back, Some(Value::String(held)) if held.as_bytes() == &transitions[..]), "{back:?}");
    // an enum the engine does not know is kept as its bytes and written back as read
    let mut unknown = vec![1, 0, 0, 0, 1, 0, 0, 0, b'A', 0x15, 4, 0, 0, 0];
    unknown.extend_from_slice(b"Nope");
    unknown.extend_from_slice(&[7, 0, 0, 0]);
    let table = codec::decode_table(&reflection, &unknown);
    assert!(matches!(table[0].1, Held::Raw(0x15, _)));
    assert_eq!(codec::encode_table(&reflection, &table), unknown);
}

/// A model file's rules reach the engine as their blobs: a script reads their values, transitions and conditions, the sheet's list
/// is by Priority then the file's order, its derive is listed, and a clone carries all of it.
#[test]
fn a_model_files_style_instances_read_as_a_client_reads_them() {
    let (lua, engine) = start();
    let loaded = crate::project::load_model(&engine, &model_path()).expect("model");
    // (each blob is the bytes the client wrote, through rbx-dom, which reads PropertiesSerialize as attributes)
    {
        let state = engine.state.borrow();
        let blobs = model_blobs();
        let mut seen = 0;
        for node in state.dom.descendants(loaded[0]) {
            let instance = state.dom.at(node);
            for (class, name, property, bytes) in &blobs {
                if *engine.reflection.class(instance.class).name == **class && &*instance.name.to_str_lossy() == name {
                    let stored = state.dom.raw_get(node, engine.reflection.name_id(property).unwrap());
                    assert!(matches!(stored, Some(Value::String(held)) if held.as_bytes() == &bytes[..]), "{class} {name} {property}: {stored:?}");
                    seen += 1;
                }
            }
        }
        assert_eq!(seen, blobs.len());
    }
    let holder = engine_lua::instance_value(&lua, &engine, loaded[0]).unwrap();
    engine.lua.borrow().shared.as_ref().unwrap().raw_set("__styles", holder).unwrap();
    let output = run_in(
        &lua,
        &engine,
        r#"
        local Folder = __styles
        local Sheet = Folder.Sheet
        local Names = {}
        for _, Rule in Sheet:GetStyleRules() do
            table.insert(Names, Rule.Name)
        end
        print(table.concat(Names, ","))
        local function Show(T)
            local Out = {}
            for K, V in T do
                table.insert(Out, K .. "=" .. typeof(V) .. ":" .. tostring(V))
            end
            table.sort(Out)
            return table.concat(Out, ";")
        end
        print(Show(Sheet.Num:GetProperties()), Show(Sheet.Font:GetProperties()), Show(Sheet.Seq:GetProperties()))
        print(Show(Sheet.Trans:GetPropertyTransitions()), tostring(Sheet.Trans2:GetDefaultPropertyTransition()), Show(Sheet.Trans2:GetPropertyTransitions()))
        print(Show(Folder.Frame.Q:GetConditions()))
        print(#Sheet:GetDerives(), Folder.StyleDerive.StyleSheet == Sheet, Folder.StyleDerive.Priority, Folder.StyleLink.StyleSheet == Sheet)
        local Copy = Sheet:Clone()
        print(#Copy:GetStyleRules(), Show(Copy.Num:GetProperties()), Copy.Parent, #Copy:FindFirstChild("Parent"):GetStyleRules())
        "#,
        0.1,
    );
    let printed: Vec<&str> = output.iter().map(|line| line.strip_prefix("print: ").unwrap_or(line)).collect();
    assert_eq!(printed[0], "Empty,Num,Int,Bool,Str,Tok,Color,UDim2,UDim,Vector2,Enum,Font,Two,Seq,Content,Image,Rect,Nope,Trans,Trans2,Parent,Prio");
    assert_eq!(
        printed[1],
        "BackgroundTransparency=number:0.5 FontFace=Font:Font { Family = rbxasset://fonts/families/Arial.json, Weight = Bold, Style = Italic } Color=ColorSequence:0 1 0 0 0 1 0 0 1 0 ;Transparency=NumberSequence:0 0 0 1 1 0 "
    );
    assert_eq!(
        printed[2],
        "BackgroundTransparency=TweenInfo:Time:0.25 DelayTime:0.5 RepeatCount:2 Reverses:True EasingDirection:In EasingStyle:Linear Time:0.3 DelayTime:0 RepeatCount:0 Reverses:False EasingDirection:Out EasingStyle:Quad "
    );
    assert_eq!(
        printed[3],
        "AspectRatioRange=NumberRange:1 2 ;MaxSize=Vector2:800, 600;MinSize=Vector2:100, 50;PreferredInput=EnumItem:Enum.PreferredInput.Touch;PreferredTextSize=EnumItem:Enum.PreferredTextSize.Large;ReducedMotionEnabled=boolean:true;ViewportDisplaySize=EnumItem:Enum.DisplaySize.Medium"
    );
    assert_eq!(printed[4], "0 true 2 true");
    assert_eq!(printed[5], "22 BackgroundTransparency=number:0.5 nil 1", "{output:?}");
    assert!(output.iter().all(|line| line.starts_with("print: ")), "{output:?}");
}

/// The rule lists: Priority then entry; a Folder in the sheet passes its rules through and brings them in with it; a rule under a
/// link is in no list; StyleRulesChanged fires once for each rule in or out and for a listed rule's new Priority; SetStyleRules'
/// rules that were in the list stay children out of it; SetDerives makes new derives.
#[test]
fn rule_lists_follow_priority_entry_and_folders() {
    let output = run(
        r#"
        local Sheet = Instance.new("StyleSheet")
        local Changes = 0
        Sheet.StyleRulesChanged:Connect(function() Changes += 1 end)
        local function Names(List)
            local Out = {}
            for _, I in List do table.insert(Out, I.Name .. "/" .. I.Priority) end
            return table.concat(Out, ",")
        end
        local function R(Name, Parent)
            local Rule = Instance.new("StyleRule")
            Rule.Name = Name
            Rule.Parent = Parent
            return Rule
        end
        local A, B = R("A", Sheet), R("B", Sheet)
        local Folder = Instance.new("Folder")
        local C = R("C", Folder)
        local D = R("D", Folder)
        Folder.Parent = Sheet
        task.wait()
        print("folder in", Names(Sheet:GetStyleRules()), Changes)
        A.Priority = 2
        task.wait()
        print("A at 2", Names(Sheet:GetStyleRules()), Changes)
        B.Parent = nil
        B.Parent = Folder
        print("B into the folder", Names(Sheet:GetStyleRules()))
        Folder.Parent = nil
        task.wait()
        print("folder out", Names(Sheet:GetStyleRules()), Changes)
        local Link = Instance.new("StyleLink")
        Link.Parent = Sheet
        R("E", Link)
        print("under a link", Names(Sheet:GetStyleRules()))
        Changes = 0
        Sheet:SetStyleRules({ A, R("F") })
        task.wait()
        print("set", Names(Sheet:GetStyleRules()), "children", #Sheet:GetChildren(), Changes)
        print("nested", Names(A:GetStyleRules()), #R("G", A).Parent:GetStyleRules())
        local Base = Instance.new("StyleSheet")
        Base.Name = "Base"
        Sheet:SetDerives({ Base, Base })
        local Derived = {}
        for _, Derive in Sheet:GetDerives() do table.insert(Derived, Derive.Name) end
        local Priorities = {}
        for _, Child in Sheet:GetChildren() do if Child:IsA("StyleDerive") then table.insert(Priorities, Child.Name .. "/" .. Child.Priority) end end
        print("derives", table.concat(Derived, ","), table.concat(Priorities, ","), #Sheet:GetChildren())
        "#,
    );
    assert_eq!(
        output,
        [
            "print: folder in A/0,B/0,C/0,D/0 4",
            "print: A at 2 B/0,C/0,D/0,A/2 5",
            "print: B into the folder C/0,D/0,B/0,A/2",
            "print: folder out A/2 10",
            "print: under a link A/2",
            "print: set F/1 children 3 2",
            "print: nested  1",
            "print: derives Base,Base StyleDerive/0,StyleDerive/1 5",
        ]
    );
}

/// SetProperty keeps names and values as given and drops what a blob cannot hold with a warning; the transitions and the
/// conditions keep what they can; each blob is the instance's own stored value.
#[test]
fn rule_values_transitions_and_conditions_are_kept_as_given() {
    let (lua, engine) = start();
    let output = run_in(
        &lua,
        &engine,
        r#"
        local Rule = Instance.new("StyleRule")
        Rule:SetProperty("BackgroundColor3", BrickColor.new("Bright red"))
        Rule:SetProperty(5, "$Token")
        Rule:SetProperty("Parent", workspace)
        Rule:SetProperty("Size", {})
        Rule:SetProperty("Position", Ray.new(Vector3.zero, Vector3.one))
        print(Rule:GetProperty("BackgroundColor3"), Rule:GetProperty("5"), Rule:GetProperty("Parent"), Rule:GetProperty("Size"))
        Rule:SetProperty("5", nil)
        local N = 0
        for _ in Rule:GetProperties() do N += 1 end
        print(N)
        Rule:SetPropertyTransition("Size", TweenInfo.new(0.5, Enum.EasingStyle.Sine))
        Rule:SetPropertyTransition("Size", 3)
        Rule:SetDefaultPropertyTransition(TweenInfo.new(1))
        Rule:SetPropertyTransitions({ Rotation = TweenInfo.new(2), Size = "x" })
        local Names = {}
        for K in Rule:GetPropertyTransitions() do table.insert(Names, K) end
        print(table.concat(Names, ","), Rule:GetDefaultPropertyTransition().Time)
        local Q = Instance.new("StyleQuery")
        Q:SetCondition("MinSize", Vector2.new(1, 2))
        Q:SetCondition("Nope", 1)
        Q:SetCondition("MaxSize", workspace)
        print(Q:GetCondition("MinSize"), Q:GetCondition("Nope"), Q:GetCondition("MaxSize"))
        Rule.Name, Q.Name = "KeptRule", "KeptQuery"
        Rule.Parent, Q.Parent = workspace, workspace
        "#,
        0.1,
    );
    assert_eq!(
        output,
        [
            "warn: Type `Instance` is not supported as a StyleRule property value",
            "warn: Type `Array` is not supported as a StyleRule property value",
            "warn: Type `Ray` is not supported as a StyleRule property value",
            "print: Bright red $Token nil nil",
            "print: 1",
            "print: Rotation 1",
            "print: 1, 2 nil nil",
        ]
    );
    let state = engine.state.borrow();
    let named = |name: &str| state.dom.descendants(engine.world().game).into_iter().find(|&node| &*state.dom.at(node).name.to_str_lossy() == name).unwrap();
    let (rule, query) = (named("KeptRule"), named("KeptQuery"));
    let reflection = &engine.reflection;
    let names = state.styles.names.unwrap();
    let Some(Value::String(bytes)) = state.dom.raw_get(rule, names.properties) else { panic!("no blob") };
    assert_eq!(bytes.as_bytes(), codec::encode_table(reflection, &super::properties(&state, reflection, rule)));
    assert_eq!(super::properties(&state, reflection, rule).len(), 1);
    let transitions = super::transitions(&state, rule);
    assert_eq!(transitions.iter().map(|(name, _)| name.to_string()).collect::<Vec<_>>(), ["*", "Rotation"]);
    assert_eq!(super::conditions(&state, reflection, query).len(), 1);
}
