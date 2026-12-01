//! ContextActionService: the actions scripts bind, what a bind and an unbind call, and which handlers an input runs. The core keeps the
//! bindings; a host that replays device input (a Layer) hands each input to [`deliver`], and one that draws touch buttons gives the
//! core its [`TouchButtons`].
//!
//! Measured in roblox-sim playing clients and servers (Studio 0.747, two sessions of each case alike; the key, mouse and script cases
//! also on 0.748): the script side tools/parity/probes/context_actions.luau, context_action_args.luau and context_action_covers.luau,
//! the device side with the client's own key, mouse, touch and gamepad input (VirtualInputManager).
//!
//! - **Order.** The bindings are one list by priority, the lowest first, and among equal priorities in the order they were bound; a
//!   binding's stackOrder is its place in that list now (GetBoundActionInfo), and the top of the list is asked first. Binding a bound
//!   name binds it anew, at the end of its priority, without the title, image and description it had.
//! - **Arguments** are cast from the last to the first: the priority (an int: a bool is 0 or 1, a number or the text of one is rounded
//!   half away from zero, one an int cannot hold is -2147483648), the touch button flag (a bool, a number, "true" and "false" in any
//!   case), the function (a newproxy, an Enum or a thread is taken, as no function), the name (a string parameter). Then a server
//!   raises "ContextActionService:BindAction can only be called from a local script", and an empty name "... called with an empty
//!   actionName". The inputs are read one by one, in their order: an item of KeyCode, UserInputType or PlayerActions, or a string
//!   (kept as it is); any other value, an explicit nil too, raises "... called with an invalid hotkey ...", with the Cancels of the
//!   inputs before it sent and nothing bound. The three binding methods all say BindAction.
//! - **Cancel.** Binding an input whose top binding is another action's (or the name's own) calls that binding's handler with Cancel,
//!   once for each input, whatever the two priorities ([`covers`]); an unbind calls the handler it takes out, after the action is
//!   gone; a bind of a bound name does both. UnbindAllActions calls none. Each Cancel comes inside the call, on a thread of its own,
//!   with an InputObject of its own (parentless, UserInputType and KeyCode None, UserInputState Cancel, Position and Delta 0). What a
//!   handler binds or unbinds meanwhile counts: the bind goes on with the bindings as they are then.
//! - **A selection's start** ([`selection_started`], the host's): GuiService.SelectedObject going from nil to an object while
//!   GuiNavigationEnabled is true cancels the top binding of each of [`NAVIGATION_KEYS`], in that order, as a bind of them would.
//! - **A handler** runs on a new thread each time, whose bottom it is, with the binding script's identity and globals, and may yield. Its
//!   first value passes the input on only when it is Enum.ContextActionResult.Pass: anything else, nothing, a yield and an error sink
//!   it. An error is logged as an uncaught one (ScriptContext.Error fires) and then "ContextActionService: Unexpected error while
//!   invoking callback: <message>" (no message for an error that is no string). A handler that is no function, or whose script was
//!   disabled or destroyed, is not called and sinks the input; its binding stays.
//! - **Input** ([`deliver`]): the bindings that take it ([`takes`]) as they were when it came run from the top until one sinks it; what
//!   a handler binds or unbinds meanwhile changes nothing for that input. Begin, Change and End each start at the top: an End goes to
//!   a binding that never had the Begin. Input a GUI took (gameProcessed: over an Active object or a ScrollingFrame, a selection's
//!   navigation presses, a selected button's Return and ButtonA, a focused TextBox's keyboard keys) never comes here; a key released
//!   after the focus ended does. Sunk input reaches UserInputService with gameProcessed true, and neither the legacy Mouse's button,
//!   wheel and key events (Mouse.Move fires) nor the Input Action System. The handlers run after the input's LastInputTypeChanged and
//!   GUI objects' events (the deferred work queued before them runs first), before a click's FocusLost of the focused TextBox, the
//!   legacy Mouse's event and UserInputService's.
//! - GetBoundActionInfo answers `{}` for a name that is not bound; a binding's table has inputTypes (when it has inputs), priorityLevel,
//!   stackOrder, createTouchButton (when true), and title, image and description (when set to a text that is not empty). SetTitle,
//!   SetImage, SetDescription, SetPosition and GetButton of a name that is not bound warn [`NOT_BOUND`]; UnbindAction does not.
//! - LocalToolEquipped and LocalToolUnequipped ([`tool_moved`]): a Tool becoming, or ceasing to be, a child of the local player's
//!   character. GetCurrentLocalToolIcon is the TextureId of the character's first Tool.
//! - BindActivate and UnbindActivate check their arguments; that a bound input activates the equipped Tool is not emulated (a Tool's
//!   input is not), and BindActivate reports it.

use std::rc::Rc;

use mlua::prelude::*;
use rbx_dom_weak::types as dom;

use super::{Behaviors, FIRST, MethodFn, QUIET_FIRST, StringParam, cast_strings, method, values};
use crate::{
    Engine, InstanceId, State, cost,
    instance as core,
    lua::{Args, Flow, Ret, enum_item_value, instance_value, none, raise, types::LEnumItem},
    reflection::{EnumItemId, Reflection},
    scheduler::{self, Ran, Report},
    value::{Str, Value},
    world::camera::cast_name,
};

/// What a setter or GetButton warns for a name that is not bound
const NOT_BOUND: &str = "ContextActionService could not find the function passed in, doing nothing.";
const INVALID_HOTKEY: &str = "ContextActionService:BindAction called with an invalid hotkey (should be either Enum.KeyCode, Enum.UserInputType or string)";
const FIRST_TWO: &[StringParam] = &[StringParam::at(1), StringParam::at(2)];
/// A touch device's button of a binding, where no host makes it
const TOUCH_BUTTON: &str = "BindAction with createTouchButton on a touch device (no button is made)";

/// The KeyCodes a gamepad gives; every other one is the keyboard's where a binding of a UserInputType is compared with one of a KeyCode
/// (the mouse's, None and Thumbstick1Up too: measured with every KeyCode against Keyboard and Gamepad1)
const GAMEPAD_KEYS: [&str; 24] = [
    "ButtonX", "ButtonY", "ButtonA", "ButtonB", "ButtonR1", "ButtonL1", "ButtonR2", "ButtonL2", "ButtonR3", "ButtonL3", "ButtonStart", "ButtonSelect",
    "DPadLeft", "DPadRight", "DPadUp", "DPadDown", "Thumbstick1", "Thumbstick2", "ButtonCenter", "ButtonBack", "ButtonUp", "ButtonDown", "ButtonLeft", "ButtonRight",
];
/// The keys whose top bindings a client's GUI navigation cancels as it starts, in that order ([`selection_started`]; measured with
/// every KeyCode bound alone: not Down, ButtonBack or the other keys)
const NAVIGATION_KEYS: [&str; 18] = [
    "ButtonA", "Thumbstick1", "Left", "ButtonLeft", "DPadUp", "DPadDown", "DPadLeft", "Right", "D", "DPadRight", "Up", "A", "W", "S", "ButtonUp", "ButtonDown", "ButtonRight", "ButtonCenter",
];
/// The keys of each PlayerActions item (measured with every KeyCode, and by pressing them)
const PLAYER_ACTIONS: [(&str, &[&str]); 5] =
    [("CharacterForward", &["W", "Up"]), ("CharacterBackward", &["S", "Down"]), ("CharacterLeft", &["A"]), ("CharacterRight", &["D"]), ("CharacterJump", &["Space"])];

/// An input an action is bound to
#[derive(Clone, PartialEq)]
enum Input {
    /// An item of KeyCode, UserInputType or PlayerActions
    Item(EnumItemId),
    Text(Str),
}

/// What a binding calls: no function where a script gave a value that casts to none
#[derive(Clone)]
struct Handler {
    function: Option<LuaFunction>,
    /// The thread that bound it, where a script's: the handler's threads take its globals and owner tag (scripts.rs)
    binder: Option<LuaThread>,
}

struct Binding {
    name: Str,
    handler: Rc<Handler>,
    touch: bool,
    priority: i32,
    inputs: Vec<Input>,
    title: Option<Str>,
    image: Option<Str>,
    description: Option<Str>,
}

/// The bound actions ([`State::context_actions`])
#[derive(Default)]
pub struct Actions {
    /// By priority, the lowest first; among equal ones in the order they were bound (the last is the top)
    bound: Vec<Binding>,
    touch: Option<Rc<dyn TouchButtons>>,
    /// The local player's last character ([`tool_moved`])
    watched: Option<InstanceId>,
}

/// A host's touch buttons: what a touch client's ContextActionTouch core script shows for the actions bound with createTouchButton.
/// The core calls it inside the script's call, with no engine borrow held; a button's touches call the action through [`call`].
pub trait TouchButtons {
    /// `action` was bound, and asked for a button
    fn bound(&self, lua: &Lua, engine: &Rc<Engine>, action: &LuaString) -> LuaResult<()>;
    /// `action` was unbound, by UnbindAction or a bind of its name (its handler's Cancel came before), whether it has a button or not
    fn unbound(&self, lua: &Lua, engine: &Rc<Engine>, action: &LuaString) -> LuaResult<()>;
    /// UnbindAllActions
    fn cleared(&self, lua: &Lua, engine: &Rc<Engine>) -> LuaResult<()>;
    /// SetTitle, SetImage or SetPosition (`what`: "Title", "Image", "Position") of a bound action, its value cast (a string, a UDim2)
    fn set(&self, lua: &Lua, engine: &Rc<Engine>, action: &LuaString, what: &'static str, value: LuaValue) -> LuaResult<()>;
    /// GetButton of a bound action: its button, or nil
    fn button(&self, lua: &Lua, engine: &Rc<Engine>, action: &LuaString) -> LuaResult<LuaValue>;
}

/// The host's touch buttons, from now on (a Layer, as it installs)
pub fn set_touch_buttons(engine: &Engine, buttons: Rc<dyn TouchButtons>) {
    engine.state.borrow_mut().context_actions.touch = Some(buttons);
}

fn is_item(reflection: &Reflection, item: EnumItemId, enum_name: &str, name: &str) -> bool {
    reflection.enum_item(enum_name, name) == Some(item)
}

fn enum_of(reflection: &Reflection, item: EnumItemId) -> &str {
    reflection.enum_item_type_name(item)
}

fn item_name(reflection: &Reflection, item: EnumItemId) -> &str {
    &reflection.enum_item_info(item).name
}

/// Whether a binding to the UserInputType `kind` and one to the KeyCode `key` are one another's
fn type_has_key(reflection: &Reflection, kind: EnumItemId, key: EnumItemId) -> bool {
    let gamepad_key = GAMEPAD_KEYS.contains(&item_name(reflection, key));
    match item_name(reflection, kind) {
        "Keyboard" => !gamepad_key,
        name => gamepad_key && name.starts_with("Gamepad"),
    }
}

/// Whether `key` is one of the PlayerActions item `action`'s keys
fn action_has_key(reflection: &Reflection, action: EnumItemId, key: EnumItemId) -> bool {
    let (action, key) = (item_name(reflection, action), item_name(reflection, key));
    PLAYER_ACTIONS.iter().any(|(name, keys)| *name == action && keys.contains(&key))
}

/// Whether a new binding to `new` covers one to `bound` (its handler gets a Cancel): the same item or the same string, or a KeyCode
/// with its UserInputType (Keyboard, each gamepad) or its PlayerActions item, either way round. A mouse button's KeyCode and its
/// UserInputType, a string and its key, and two gamepads do not cover one another.
fn covers(reflection: &Reflection, new: &Input, bound: &Input) -> bool {
    if new == bound {
        return true;
    }
    let (&Input::Item(new), &Input::Item(bound)) = (new, bound) else { return false };
    match (enum_of(reflection, new), enum_of(reflection, bound)) {
        ("UserInputType", "KeyCode") => type_has_key(reflection, new, bound),
        ("KeyCode", "UserInputType") => type_has_key(reflection, bound, new),
        ("PlayerActions", "KeyCode") => action_has_key(reflection, new, bound),
        ("KeyCode", "PlayerActions") => action_has_key(reflection, bound, new),
        _ => false,
    }
}

/// Whether a binding to `bound` takes an input of the UserInputType `kind` and the KeyCode `key`: its type, its key (a keyboard's or a
/// gamepad's: a mouse button's KeyCode takes nothing, nor does None), a key of its PlayerActions item, or a string of one byte that
/// is the key's value ("k" is K, whatever the modifiers; "K" is no key, "\r" is Return)
fn takes(reflection: &Reflection, bound: &Input, kind: EnumItemId, key: EnumItemId) -> bool {
    let keyed = || matches!(item_name(reflection, kind), name if name == "Keyboard" || name.starts_with("Gamepad")) && item_name(reflection, key) != "None";
    match bound {
        Input::Item(item) => match enum_of(reflection, *item) {
            "UserInputType" => *item == kind,
            "KeyCode" => *item == key && keyed(),
            _ => action_has_key(reflection, *item, key) && keyed(),
        },
        Input::Text(text) => text.len() == 1 && i64::from(text.as_bytes()[0]) == (reflection.enum_item_info(key).value as i64) && keyed(),
    }
}

/// Whether `value` is Enum.ContextActionResult.Pass
fn passes(engine: &Engine, value: Option<&LuaValue>) -> bool {
    match value {
        Some(LuaValue::UserData(item)) => item.borrow::<LEnumItem>().is_ok_and(|item| is_item(&engine.reflection, item.0, "ContextActionResult", "Pass")),
        _ => false,
    }
}

/// Charges `seconds` of a call's work beyond its price (cost.rs method)
fn charge(engine: &Engine, seconds: f64) {
    engine.state.borrow().sched.charge(seconds);
    crate::boundary::add_cost(seconds);
}

/// Runs `handler` for the action `name`, on a thread of its own: whether it passed the input on. `nested`: inside a script's call (a
/// Cancel), else as a resumption of the scheduler's own.
fn run(lua: &Lua, engine: &Rc<Engine>, name: &Str, handler: &Handler, state: EnumItemId, object: LuaValue, nested: bool) -> LuaResult<bool> {
    let Some(function) = &handler.function else { return Ok(false) };
    let thread = lua.create_thread(function.clone())?;
    crate::scripts::adopt_if(lua, &thread, handler.binder.as_ref());
    if !crate::scripts::may_resume(&engine.state.borrow(), &thread) {
        return Ok(false);
    }
    crate::lua::globals::memory_category_from(lua, &thread, handler.binder.as_ref());
    let args = (lua.create_string(name.as_bytes())?, enum_item_value(lua, engine, state)?, object).into_lua_multi(lua)?;
    let ran = if nested { scheduler::resume_own(lua, engine, &thread, args, Report::Callback) } else { scheduler::resume_apart(lua, engine, &thread, args, Report::Callback) };
    Ok(match ran {
        Ran::Returned(values) => passes(engine, values.front()),
        Ran::Yielded => false,
        Ran::Raised(problem) => {
            let message = match &problem {
                LuaValue::String(text) => text.to_string_lossy(),
                _ => String::new(),
            };
            engine.output_error_with_script(format!("ContextActionService: Unexpected error while invoking callback: {message}"), None, None, false);
            false
        }
    })
}

/// The Cancel a bind or an unbind hands a handler (the module's comment), inside a script's call (`nested`) or not
fn cancel(lua: &Lua, engine: &Rc<Engine>, name: &Str, handler: &Handler, nested: bool) -> LuaResult<()> {
    if handler.function.is_none() {
        return Ok(());
    }
    let reflection = &engine.reflection;
    let (Some(class), Some(state)) = (reflection.class_id("InputObject"), reflection.enum_item("UserInputState", "Cancel")) else { return Ok(()) };
    charge(engine, cost::ACTION_CANCELLED);
    let object = {
        let mut dom = engine.state.borrow_mut();
        let object = core::create_named(&mut dom, reflection, class, "InputObject");
        let zero = || Value::Vector3(dom::Vector3::new(0.0, 0.0, 0.0));
        let item = |of: &str, name: &str| reflection.enum_item(of, name).map_or(Value::Nil, Value::EnumItem);
        for (property, value) in [
            ("UserInputType", item("UserInputType", "None")),
            ("UserInputState", Value::EnumItem(state)),
            ("KeyCode", item("KeyCode", "None")),
            ("Position", zero()),
            ("Delta", zero()),
        ] {
            if let Some(property) = reflection.name_id(property) {
                core::raw_set_silent(&mut dom, reflection, object, property, value);
            }
        }
        object
    };
    run(lua, engine, name, handler, state, instance_value(lua, engine, object)?, nested)?;
    Ok(())
}

/// The binding on top of those `input` covers, and how many bound inputs were compared to find it
fn covered(engine: &Engine, input: &Input) -> (Option<(Str, Rc<Handler>)>, usize) {
    let mut looked = 0;
    let state = engine.state.borrow();
    let found = state.context_actions.bound.iter().rev().find(|binding| {
        binding.inputs.iter().any(|bound| {
            looked += 1;
            covers(&engine.reflection, input, bound)
        })
    });
    (found.map(|binding| (binding.name.clone(), binding.handler.clone())), looked)
}

/// The binding on top of those `input` covers gets a Cancel
fn cover(lua: &Lua, engine: &Rc<Engine>, input: &Input) -> LuaResult<()> {
    let (covered, looked) = covered(engine, input);
    charge(engine, cost::ACTION_INPUT + looked as f64 * cost::ACTION_INPUT_COMPARED);
    match covered {
        Some((name, handler)) => cancel(lua, engine, &name, &handler, true),
        None => Ok(()),
    }
}

/// `name`'s binding goes, and its handler gets a Cancel; whether it was bound
fn unbind(lua: &Lua, engine: &Rc<Engine>, name: &Str) -> LuaResult<bool> {
    let (binding, buttons) = {
        let mut state = engine.state.borrow_mut();
        let actions = &mut state.context_actions;
        let Some(at) = actions.bound.iter().position(|binding| binding.name.as_bytes() == name.as_bytes()) else { return Ok(false) };
        (actions.bound.remove(at), actions.touch.clone())
    };
    charge(engine, cost::ACTION_UNBOUND);
    cancel(lua, engine, name, &binding.handler, true)?;
    if let Some(buttons) = buttons {
        buttons.unbound(lua, engine, &lua.create_string(name.as_bytes())?)?;
    }
    Ok(true)
}

/// A name argument, cast as a string parameter
fn name_argument(lua: &Lua, engine: &Engine, args: &Args) -> Result<Str, Flow> {
    text_argument(lua, engine, args, FIRST)
}

fn text_argument(lua: &Lua, engine: &Engine, args: &Args, params: &[StringParam]) -> Result<Str, Flow> {
    let cast = cast_strings(lua, engine, args, params)?;
    let args = cast.as_ref().unwrap_or(args);
    Ok(args.string(1).map_or_else(|| Str::new(b""), |text| Str::new(&text.as_bytes())))
}

/// Text of a true or false, in any case
fn is_text(text: &LuaString, word: &[u8]) -> bool {
    text.as_bytes().eq_ignore_ascii_case(word)
}

/// The touch button flag: a bool, a number (true unless 0), "true" or "false" in any case
fn bool_argument(engine: &Engine, value: &LuaValue, at: usize) -> Result<bool, Flow> {
    match value {
        LuaValue::Nil => raise(format!("Argument {at} missing or nil")),
        LuaValue::Boolean(on) => Ok(*on),
        LuaValue::Number(number) => Ok(*number != 0.0),
        LuaValue::Integer(number) => Ok(*number != 0),
        LuaValue::String(text) if is_text(text, b"true") => Ok(true),
        LuaValue::String(text) if is_text(text, b"false") => Ok(false),
        other => raise(format!("Unable to cast {} to bool", cast_name(engine, other))),
    }
}

/// The priority: a number rounded half away from zero (one an int cannot hold is -2147483648), the text of one, or a bool
fn int_argument(lua: &Lua, engine: &Engine, value: &LuaValue, at: usize) -> Result<i32, Flow> {
    let number = match value {
        LuaValue::Nil => return raise(format!("Argument {at} missing or nil")),
        LuaValue::Boolean(on) => f64::from(u8::from(*on)),
        LuaValue::Number(number) => *number,
        LuaValue::Integer(number) => *number as f64,
        text @ LuaValue::String(_) => match lua.coerce_number(text.clone())? {
            Some(number) => number,
            None => return raise("Unable to cast string to int"),
        },
        other => return raise(format!("Unable to cast {} to int", cast_name(engine, other))),
    };
    let whole = (number.abs() + 0.5).floor().copysign(number);
    Ok(if (-2147483648.0..=2147483647.0).contains(&whole) { whole as i32 } else { i32::MIN })
}

/// The function: a function, or what casts to none (a newproxy, an Enum, a thread)
fn function_argument(engine: &Engine, value: &LuaValue, at: usize) -> Result<Option<LuaFunction>, Flow> {
    match value {
        LuaValue::Nil => raise(format!("Argument {at} missing or nil")),
        LuaValue::Function(function) => Ok(Some(function.clone())),
        other => match cast_name(engine, other).as_str() {
            "null" => Ok(None),
            name => raise(format!("Unable to cast {name} to Function")),
        },
    }
}

/// An input as BindAction takes it
fn hotkey(engine: &Engine, value: &LuaValue) -> Option<Input> {
    match value {
        LuaValue::String(text) => Some(Input::Text(Str::new(&text.as_bytes()))),
        LuaValue::UserData(item) => {
            let item = item.borrow::<LEnumItem>().ok()?.0;
            matches!(enum_of(&engine.reflection, item), "KeyCode" | "UserInputType" | "PlayerActions").then_some(Input::Item(item))
        }
        _ => None,
    }
}

/// BindAction (`at_priority` false) and BindActionAtPriority
fn bind(lua: &Lua, engine: &Rc<Engine>, args: &Args, at_priority: bool) -> Ret {
    let priority = if at_priority { int_argument(lua, engine, args.get(4), 4)? } else { engine.reflection.enum_item("ContextActionPriority", "Medium").map_or(2000, |item| engine.reflection.enum_item_info(item).value as i32) };
    let touch = bool_argument(engine, args.get(3), 3)?;
    let function = function_argument(engine, args.get(2), 2)?;
    let name = name_argument(lua, engine, args)?;
    if engine.options.server() {
        return raise("ContextActionService:BindAction can only be called from a local script");
    }
    if name.is_empty() {
        charge(engine, cost::ACTION_EMPTY_NAME_REFUSED);
        return raise("ContextActionService:BindAction called with an empty actionName");
    }
    let mut inputs = Vec::new();
    for value in args.0.iter().skip(if at_priority { 5 } else { 4 }) {
        let Some(input) = hotkey(engine, value) else {
            charge(engine, cost::ACTION_HOTKEY_REFUSED);
            return raise(INVALID_HOTKEY);
        };
        cover(lua, engine, &input)?;
        inputs.push(input);
    }
    unbind(lua, engine, &name)?;
    charge(engine, cost::ACTION_BOUND);
    let binder = Some(lua.current_thread()).filter(crate::scripts::scripted);
    let buttons = {
        let mut state = engine.state.borrow_mut();
        let actions = &mut state.context_actions;
        let at = actions.bound.iter().position(|binding| binding.priority > priority).unwrap_or(actions.bound.len());
        let handler = Rc::new(Handler { function, binder });
        actions.bound.insert(at, Binding { name: name.clone(), handler, touch, priority, inputs, title: None, image: None, description: None });
        actions.touch.clone()
    };
    if touch {
        match buttons {
            Some(buttons) => buttons.bound(lua, engine, &lua.create_string(name.as_bytes())?)?,
            None if engine.profile().device.touch_enabled() => engine.missing(Some(lua), "ContextActionService", TOUCH_BUTTON),
            None => {}
        }
    }
    Ok(none())
}

/// Sets `name`'s text (empty: none): whether it is bound
fn set_text(engine: &Engine, name: &Str, value: &Str, field: fn(&mut Binding) -> &mut Option<Str>) -> bool {
    let mut state = engine.state.borrow_mut();
    let Some(binding) = state.context_actions.bound.iter_mut().find(|binding| binding.name.as_bytes() == name.as_bytes()) else { return false };
    *field(binding) = (!value.is_empty()).then(|| value.clone());
    true
}

/// SetTitle, SetImage and SetDescription (`shown`: what a touch button shows of it)
fn setter(shown: Option<&'static str>, field: fn(&mut Binding) -> &mut Option<Str>) -> MethodFn {
    method(move |lua, engine, _, args| {
        let cast = cast_strings(lua, engine, args, FIRST_TWO)?;
        let args = cast.as_ref().unwrap_or(args);
        let (Some(name), Some(value)) = (args.string(1), args.string(2)) else { return Ok(none()) };
        if !set_text(engine, &Str::new(&name.as_bytes()), &Str::new(&value.as_bytes()), field) {
            engine.warn(NOT_BOUND);
        } else if let Some(shown) = shown {
            let buttons = engine.state.borrow().context_actions.touch.clone();
            if let Some(buttons) = buttons {
                buttons.set(lua, engine, &name, shown, LuaValue::String(value))?;
            }
        }
        Ok(none())
    })
}

fn bound(engine: &Engine, name: &Str) -> bool {
    engine.state.borrow().context_actions.bound.iter().any(|binding| binding.name.as_bytes() == name.as_bytes())
}

/// GetBoundActionInfo's table of the binding at `at`
fn info(lua: &Lua, engine: &Rc<Engine>, at: usize) -> LuaResult<LuaTable> {
    let state = engine.state.borrow();
    let binding = &state.context_actions.bound[at];
    let table = lua.create_table()?;
    if !binding.inputs.is_empty() {
        let inputs = lua.create_table_with_capacity(binding.inputs.len(), 0)?;
        for input in &binding.inputs {
            match input {
                Input::Item(item) => inputs.raw_push(enum_item_value(lua, engine, *item)?)?,
                Input::Text(text) => inputs.raw_push(lua.create_string(text.as_bytes())?)?,
            }
        }
        table.raw_set("inputTypes", inputs)?;
    }
    table.raw_set("priorityLevel", binding.priority)?;
    table.raw_set("stackOrder", at + 1)?;
    if binding.touch {
        table.raw_set("createTouchButton", true)?;
    }
    let mut texts = 0;
    for (key, text) in [("title", &binding.title), ("image", &binding.image), ("description", &binding.description)] {
        if let Some(text) = text {
            table.raw_set(key, lua.create_string(text.as_bytes())?)?;
            texts += 1;
        }
    }
    let seconds = cost::ACTION_INFO + binding.inputs.len() as f64 * cost::ACTION_INFO_INPUT + f64::from(texts) * cost::ACTION_INFO_TEXT;
    drop(state);
    charge(engine, seconds);
    Ok(table)
}

/// An input (an InputObject, its state as the input's) no GUI took: the handlers bound to it run from the top until one sinks it.
/// Whether one did: the host then gives UserInputService's event gameProcessed true, fires none of the legacy Mouse's button, wheel
/// or key events (Mouse.Move still fires), and does not hand the input to [`super::input_actions::deliver`] or
/// [`super::input_actions::deliver_wheel`]. A host calls it for every input (keys, mouse buttons, movement and wheel, touches,
/// gamepad buttons, triggers and sticks) with no engine borrow held, after the GUI had it and before it fires the input's legacy
/// Mouse and UserInputService events. When a binding takes the input, the deferred work queued so far (LastInputTypeChanged, the
/// GUI objects' events of the input) runs first, as a client runs it before its handlers.
pub fn deliver(lua: &Lua, engine: &Rc<Engine>, input: InstanceId) -> LuaResult<bool> {
    if engine.state.borrow().context_actions.bound.is_empty() {
        return Ok(false);
    }
    let reflection = engine.reflection.clone();
    let (Some(kind_name), Some(key_name), Some(state_name)) = (reflection.name_id("UserInputType"), reflection.name_id("KeyCode"), reflection.name_id("UserInputState")) else { return Ok(false) };
    let (handlers, state_item) = {
        let state = engine.state.borrow();
        let item = |name| state.dom.raw_get(input, name).and_then(Value::as_enum);
        let (Some(kind), Some(key), Some(state_item)) = (item(kind_name), item(key_name), item(state_name)) else { return Ok(false) };
        let taking = state.context_actions.bound.iter().rev().filter(|binding| binding.inputs.iter().any(|bound| takes(&reflection, bound, kind, key)));
        (taking.map(|binding| (binding.name.clone(), binding.handler.clone())).collect::<Vec<_>>(), state_item)
    };
    if !handlers.is_empty() {
        scheduler::flush_deferred(lua, engine)?;
    }
    for (name, handler) in handlers {
        if !run(lua, engine, &name, &handler, state_item, instance_value(lua, engine, input)?, false)? {
            return Ok(true);
        }
    }
    Ok(false)
}

/// Calls the action `name`'s handler with `state` (a UserInputState's name) and `input`, as a touch button does: whether it is bound
pub fn call(lua: &Lua, engine: &Rc<Engine>, name: &LuaString, state: &str, input: LuaValue) -> LuaResult<bool> {
    let name = Str::new(&name.as_bytes());
    let handler = engine.state.borrow().context_actions.bound.iter().find(|binding| binding.name.as_bytes() == name.as_bytes()).map(|binding| binding.handler.clone());
    let (Some(handler), Some(state)) = (handler, engine.reflection.enum_item("UserInputState", state)) else { return Ok(false) };
    run(lua, engine, &name, &handler, state, input, true)?;
    Ok(true)
}

/// A host's GUI selection started: GuiService.SelectedObject went from nil to an object while GuiNavigationEnabled was true (a
/// script's write, GuiService:Select, ButtonSelect's pick). As in a client, the top binding of each of [`NAVIGATION_KEYS`], in that
/// order, gets a Cancel, as a bind of the key would send it: a binding of several of them, or of their UserInputType or PlayerActions
/// item, gets one for each, and what a handler binds or unbinds meanwhile counts. Nothing else cancels them: a selection moved to
/// another object, a clear, GuiNavigationEnabled switched on during a selection. A host calls it with no engine borrow held, after
/// its write of SelectedObject (the handlers read the new selection) and before the write's events, inside the script's call or the
/// input that selected.
pub fn selection_started(lua: &Lua, engine: &Rc<Engine>) -> LuaResult<()> {
    if engine.state.borrow().context_actions.bound.is_empty() {
        return Ok(());
    }
    let mut nested = false;
    engine.state.borrow().sched.visit_resuming(&mut |_| nested = true);
    for key in NAVIGATION_KEYS {
        let Some(item) = engine.reflection.enum_item("KeyCode", key) else { continue };
        if let (Some((name, handler)), _) = covered(engine, &Input::Item(item)) {
            cancel(lua, engine, &name, &handler, nested)?;
        }
    }
    Ok(())
}

/// Whether `id` is a Tool (a Flag is one too)
fn is_tool(reflection: &Reflection, state: &State, id: InstanceId) -> bool {
    reflection.is_a(state.dom.at(id).class, "Tool")
}

/// The local player's character
fn character(reflection: &Reflection, state: &State) -> Option<InstanceId> {
    let player = state.collection.departures.local()?;
    state.dom.get(player)?;
    match state.dom.raw_get(player, reflection.name_id("Character")?) {
        Some(Value::Instance(character)) => Some(*character),
        _ => None,
    }
}

/// The local player's Character was written (services/players.rs): its tools are watched from now on, until another is (nil changes
/// nothing)
pub(crate) fn character_set(state: &mut State, player: InstanceId, character: InstanceId) {
    if state.collection.departures.local() == Some(player) {
        state.context_actions.watched = Some(character);
    }
}

/// `id` joins `parent`'s children (`equipped`) or leaves them, before ChildAdded and ChildRemoved: a Tool of the local player's character
/// fires LocalToolEquipped or LocalToolUnequipped. (A character that gets or loses its tools with it, a write of Character, fires
/// neither; a character anywhere, with or without a Humanoid, does, and the last one still does while Character is nil.)
pub(crate) fn tool_moved(state: &mut State, reflection: &Reflection, id: InstanceId, parent: InstanceId, equipped: bool) {
    if state.context_actions.watched != Some(parent) || !is_tool(reflection, state, id) {
        return;
    }
    let (Some(class), Some(event)) = (reflection.class_id("ContextActionService"), reflection.name_id(if equipped { "LocalToolEquipped" } else { "LocalToolUnequipped" })) else { return };
    let Some(service) = state.collection.game.and_then(|game| state.dom.find_child_of_class(game, class)) else { return };
    core::fire_event(state, service, event, vec![Value::Instance(id)]);
}

/// BindActivate's and UnbindActivate's UserInputType: an item of it, its name or its number
fn type_argument(lua: &Lua, engine: &Engine, args: &Args) -> Result<EnumItemId, Flow> {
    super::enum_param(lua, engine, args.get(1), 1, "UserInputType").or_else(|flow| match args.get(1) {
        LuaValue::Nil => Err(flow),
        other => raise(format!("Unable to cast {} to UserInputType", cast_name(engine, other))),
    })
}

/// The checks after BindActivate's and UnbindActivate's casts
fn activate_refused(engine: &Engine, member: &str, kind: EnumItemId) -> Result<(), Flow> {
    if engine.options.server() {
        return raise(format!("ContextActionService:{member} can only be called from a local script"));
    }
    if is_item(&engine.reflection, kind, "UserInputType", "None") {
        return raise(format!("ContextActionService:{member} called with Enum.UserInputType.None, must be some other input type."));
    }
    Ok(())
}

pub(super) fn install(engine: &Rc<Engine>, behaviors: &mut Behaviors) {
    let reflection = engine.reflection.clone();
    let Some(class) = reflection.class_id("ContextActionService") else { return };
    let mut add = |member: &str, function: MethodFn| {
        if let Some(member) = reflection.name_id(member) {
            behaviors.add_method(class, member, function);
        }
    };
    add("BindAction", method(|lua, engine, _, args| bind(lua, engine, args, false)));
    add("BindActionAtPriority", method(|lua, engine, _, args| bind(lua, engine, args, true)));
    // (the deprecated name of BindAction: a host's BindAction, where it has one of its own)
    let bind_action = reflection.name_id("BindAction");
    add("BindActionToInputTypes", method(move |lua, engine, id, args| {
        let own = bind_action.and_then(|name| match engine.behaviors.borrow().find_method(&engine.reflection, class, name) {
            Some((_, super::Method::Rust(function))) => Some(function.clone()),
            _ => None,
        });
        match own {
            Some(function) => function(lua, engine, id, args),
            None => bind(lua, engine, args, false),
        }
    }));
    add("UnbindAction", method(|lua, engine, _, args| {
        let name = name_argument(lua, engine, args)?;
        unbind(lua, engine, &name)?;
        Ok(none())
    }));
    add("UnbindAllActions", method(|lua, engine, _, _| {
        let (count, buttons) = {
            let mut state = engine.state.borrow_mut();
            let actions = &mut state.context_actions;
            (std::mem::take(&mut actions.bound).len(), actions.touch.clone())
        };
        charge(engine, count as f64 * cost::ACTION_CLEARED);
        if let Some(buttons) = buttons {
            buttons.cleared(lua, engine)?;
        }
        Ok(none())
    }));
    add("SetTitle", setter(Some("Title"), |binding| &mut binding.title));
    add("SetImage", setter(Some("Image"), |binding| &mut binding.image));
    add("SetDescription", setter(None, |binding| &mut binding.description));
    add("SetPosition", method(|lua, engine, _, args| {
        charge(engine, cost::ACTION_POSITION + if args.get(2).is_string() { cost::ACTION_POSITION_TEXT } else { 0.0 });
        let position = super::udim2_argument(engine, args.get(2), 2)?;
        let name = name_argument(lua, engine, args)?;
        if !bound(engine, &name) {
            engine.warn(NOT_BOUND);
            return Ok(none());
        }
        let buttons = engine.state.borrow().context_actions.touch.clone();
        if let Some(buttons) = buttons {
            let value = crate::lua::convert::to_lua(lua, engine, &Value::UDim2(position))?;
            buttons.set(lua, engine, &lua.create_string(name.as_bytes())?, "Position", value)?;
        }
        Ok(none())
    }));
    // (a method that yields on a client until its touch button is there: its name is cast without the warning)
    add("GetButton", method(|lua, engine, _, args| {
        let name = text_argument(lua, engine, args, QUIET_FIRST)?;
        if !bound(engine, &name) {
            engine.warn(NOT_BOUND);
            return Ok(values([LuaValue::Nil]));
        }
        let buttons = engine.state.borrow().context_actions.touch.clone();
        Ok(values([match buttons {
            Some(buttons) => buttons.button(lua, engine, &lua.create_string(name.as_bytes())?)?,
            None => LuaValue::Nil,
        }]))
    }));
    add("GetBoundActionInfo", method(|lua, engine, _, args| {
        let name = name_argument(lua, engine, args)?;
        let at = engine.state.borrow().context_actions.bound.iter().position(|binding| binding.name.as_bytes() == name.as_bytes());
        Ok(values([LuaValue::Table(match at {
            Some(at) => info(lua, engine, at)?,
            None => lua.create_table()?,
        })]))
    }));
    add("GetAllBoundActionInfo", method(|lua, engine, _, _| {
        let names: Vec<Str> = engine.state.borrow().context_actions.bound.iter().map(|binding| binding.name.clone()).collect();
        charge(engine, names.len() as f64 * cost::ACTION_INFO_LISTED);
        let all = lua.create_table()?;
        for (at, name) in names.iter().enumerate() {
            all.raw_set(lua.create_string(name.as_bytes())?, info(lua, engine, at)?)?;
        }
        Ok(values([LuaValue::Table(all)]))
    }));
    add("BindActivate", method(|lua, engine, _, args| {
        let kind = type_argument(lua, engine, args)?;
        activate_refused(engine, "BindActivate", kind)?;
        let key_code = |value: &LuaValue| matches!(hotkey(engine, value), Some(Input::Item(item)) if enum_of(&engine.reflection, item) == "KeyCode");
        charge(engine, args.len().saturating_sub(2) as f64 * cost::ACTION_ACTIVATE_KEY);
        if !args.0.iter().skip(2).all(key_code) {
            charge(engine, cost::ACTION_KEY_CODE_REFUSED);
            return raise("ContextActionService:BindActivate called with an invalid keyCode (should be Enum.KeyCode)");
        }
        engine.missing(Some(lua), "ContextActionService", "BindActivate");
        Ok(none())
    }));
    add("UnbindActivate", method(|lua, engine, _, args| {
        if !args.get(2).is_nil() {
            super::enum_param(lua, engine, args.get(2), 2, "KeyCode").or_else(|_| raise(format!("Unable to cast {} to KeyCode", cast_name(engine, args.get(2)))))?;
        }
        let kind = type_argument(lua, engine, args)?;
        activate_refused(engine, "UnbindActivate", kind)?;
        Ok(none())
    }));
    add("GetCurrentLocalToolIcon", method(|lua, engine, _, _| {
        let icon = {
            let state = engine.state.borrow();
            let tool = character(&engine.reflection, &state).filter(|&character| state.dom.get(character).is_some()).and_then(|character| {
                state.dom.children_of(character).iter().copied().find(|&child| is_tool(&engine.reflection, &state, child))
            });
            let text = tool.zip(engine.reflection.name_id("TextureId")).and_then(|(tool, name)| state.dom.raw_get(tool, name).map(text_of));
            text.unwrap_or_default()
        };
        Ok(values([LuaValue::String(lua.create_string(icon)?)]))
    }));
}

/// A string or content property's text
fn text_of(value: &Value) -> Vec<u8> {
    match value {
        Value::String(text) => text.as_bytes().to_vec(),
        Value::Content(content) => content.uri().map(|uri| uri.as_bytes().to_vec()).unwrap_or_default(),
        _ => Vec::new(),
    }
}
