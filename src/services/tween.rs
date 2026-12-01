//! TweenService (port of services.luau InstallTweens, Ease, Lerpers, SmoothDamp). Every rule is
//! the Luau runtime's, measured in Studio (tween, easing and lerp probes; the stepper was checked frame by
//! frame against a model of Studio's tween steps).
//!
//! Easing (GetValue, bit-exact on a 26k-point Studio grid): alpha is a float32; <= 0 gives 0 and
//! >= 1 gives 1; Out is 1 - In(1 - t) and InOut the two halves, in float32. The In curves run in
//! double from the float32 alpha and round to float32, except Back and Circular (float32);
//! Exponential and Elastic take 10 * (t - 1) and Bounce 1 - t in float32.
//!
//! Interpolation by property type: floats and float-backed components lerp as
//! a + f32(f32(b - a) * t), Color3 channels too; doubles in double; integers and UDim offsets round the double lerp half
//! away from zero; booleans take the goal once the lerp of 0/1 is non-zero; CFrames slerp.

use std::{cell::RefCell, rc::Rc};

use mlua::prelude::*;
use rbx_dom_weak::types as dom;
use rustc_hash::FxHashMap;

use super::{Behaviors, method, values};
use crate::{
    Engine, InstanceId, NameId,
    instance as core,
    lua::{
        Flow, convert, instance::assign, instance::get, instance_value, none, raise_plain, typeof_value,
        types::LTweenInfo,
    },
    reflection::{EngineType, EnumItemId, Reflection, ScriptType},
    scheduler::{Phase, f32r},
    value::Value,
};

const HALF_PI: f64 = std::f64::consts::PI / 2.0;

fn bounce_out(mut t: f64) -> f64 {
    if t < 1.0 / 2.75 {
        7.5625 * t * t
    } else if t < 2.0 / 2.75 {
        t -= 1.5 / 2.75;
        7.5625 * t * t + 0.75
    } else if t < 2.5 / 2.75 {
        t -= 2.25 / 2.75;
        7.5625 * t * t + 0.9375
    } else {
        t -= 2.625 / 2.75;
        7.5625 * t * t + 0.984375
    }
}

/// Pre-parsed easing style for hot steppers (bit-exact with [`ease`]).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum EaseStyle {
    Linear,
    Quad,
    Cubic,
    Quart,
    Quint,
    Sine,
    Exponential,
    Circular,
    Back,
    Elastic,
    Bounce,
}

impl EaseStyle {
    pub fn from_name(name: &str) -> Self {
        match name {
            "Linear" => Self::Linear,
            "Cubic" => Self::Cubic,
            "Quart" => Self::Quart,
            "Quint" => Self::Quint,
            "Sine" => Self::Sine,
            "Exponential" => Self::Exponential,
            "Circular" => Self::Circular,
            "Back" => Self::Back,
            "Elastic" => Self::Elastic,
            "Bounce" => Self::Bounce,
            _ => Self::Quad,
        }
    }
}

/// Pre-parsed easing direction for hot steppers (bit-exact with [`ease`]).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum EaseDirection {
    In,
    Out,
    InOut,
}

impl EaseDirection {
    pub fn from_name(name: &str) -> Self {
        match name {
            "In" => Self::In,
            "Out" => Self::Out,
            _ => Self::InOut,
        }
    }
}

#[inline]
fn ease_in_fast(style: EaseStyle, t: f64) -> f64 {
    match style {
        EaseStyle::Linear => t,
        EaseStyle::Cubic => f32r(t * t * t),
        EaseStyle::Quart => f32r(t * t * t * t),
        EaseStyle::Quint => f32r(t * t * t * t * t),
        EaseStyle::Sine => f32r(1.0 - (t * HALF_PI).cos()),
        EaseStyle::Exponential => f32r(2f64.powf(f32r(f32r(t - 1.0) * 10.0))),
        EaseStyle::Circular => f32r(1.0 - f32r(f32r(1.0 - f32r(t * t)).sqrt())),
        EaseStyle::Back => {
            let overshoot = f32r(1.70158);
            let overshoot_plus_one = f32r(overshoot + 1.0);
            f32r(f32r(t * t) * f32r(f32r(overshoot_plus_one * t) - overshoot))
        }
        EaseStyle::Elastic => f32r((13.0 * HALF_PI * t).sin() * 2f64.powf(f32r(f32r(t - 1.0) * 10.0))),
        EaseStyle::Bounce => f32r(1.0 - bounce_out(f32r(1.0 - t))),
        EaseStyle::Quad => f32r(t * t),
    }
}

/// [`ease`] with pre-parsed style and direction (no string matching per step).
#[inline]
pub(crate) fn ease_fast(alpha: f64, style: EaseStyle, direction: EaseDirection) -> f64 {
    let t = f32r(alpha);
    if t <= 0.0 {
        return 0.0;
    } else if t >= 1.0 {
        return 1.0;
    }
    match direction {
        EaseDirection::In => ease_in_fast(style, t),
        EaseDirection::Out => f32r(1.0 - ease_in_fast(style, f32r(1.0 - t))),
        EaseDirection::InOut if t < 0.5 => f32r(ease_in_fast(style, f32r(t * 2.0)) * 0.5),
        EaseDirection::InOut => f32r(1.0 - f32r(ease_in_fast(style, f32r(f32r(1.0 - t) * 2.0)) * 0.5)),
    }
}

/// Services.Ease (TweenService:GetValue for style / direction names).
pub fn ease(alpha: f64, style: &str, direction: &str) -> f64 {
    ease_fast(alpha, EaseStyle::from_name(style), EaseDirection::from_name(direction))
}

fn lerp_float(a: f64, b: f64, t: f64) -> f64 {
    let from = f32r(a);
    f32r(from + f32r(f32r(f32r(b) - from) * t))
}

/// A Color3 channel as TweenService blends it: a + (b - a) * eased in float32, as every float component, so an
/// overshooting style's alpha outside 0..1 takes a channel past its ends (below 0 too). Measured on every Color3 property
/// (GUI objects, parts, lights, Color3Value, ...) and every style and direction in roblox-sim's 0.747.0.7471481 client
/// and server with live flags, 2026-11-14 (tools/parity/probes/tween_color.luau: 1,485 channels bit-exact, captured
/// twice on each side). Roblox switches this with the dynamic flag DFFlagStyleTransitionColorSpace: on, a channel is
/// sqrt(a^2 + (b^2 - a^2) * eased) in float32, 0 where the mix is below 0 (what clients did until Roblox turned the
/// flag off at 2026-11-13 22:02 UTC; the same probe with the flag forced on reads that, 1,485 of 1,485).
fn lerp_color(a: f32, b: f32, t: f64) -> f32 {
    lerp_float(a as f64, b as f64, t) as f32
}

fn round_half_away(value: f64) -> f64 {
    if value >= 0.0 { (value + 0.5).floor() } else { -(-value + 0.5).floor() }
}

fn lerp_offset(a: i32, b: i32, t: f64) -> i32 {
    round_half_away(a as f64 + (b as f64 - a as f64) * t) as i32
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Kind {
    Number,
    Boolean,
    Color3,
    Vector2,
    Vector3,
    UDim,
    UDim2,
    Rect,
    CFrame,
}

impl Kind {
    fn of(script_type: ScriptType, name: &str) -> Option<Self> {
        Some(match script_type {
            ScriptType::Number => Self::Number,
            ScriptType::Boolean => Self::Boolean,
            ScriptType::Color3 => Self::Color3,
            ScriptType::Vector2 => Self::Vector2,
            ScriptType::Vector3 => Self::Vector3,
            ScriptType::UDim => Self::UDim,
            ScriptType::UDim2 => Self::UDim2,
            ScriptType::Rect => Self::Rect,
            ScriptType::CFrame => Self::CFrame,
            _ => {
                let _ = name;
                return None;
            }
        })
    }
}

/// Pre-resolved interpolation descriptor for a style transition property (avoids reflection lookups per step).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) struct BlendSpec {
    kind: Kind,
    number: NumberKind,
}

/// Resolves the interpolation descriptor for a style transition property; None where it switches at midpoint instead.
pub(crate) fn blend_spec(info: &crate::reflection::PropertyInfo) -> Option<BlendSpec> {
    let kind = Kind::of(info.script_type, &info.script_type_name)?;
    if matches!(kind, Kind::Boolean | Kind::CFrame) {
        return None;
    }
    Some(BlendSpec { kind, number: number_kind(info) })
}

/// Blends `from` toward `to` by `eased` using a pre-resolved [`BlendSpec`].
#[inline]
pub(crate) fn blend_fast(spec: BlendSpec, from: &Value, to: &Value, eased: f64) -> Value {
    lerp_value(spec.kind, spec.number, from, to, eased)
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum NumberKind {
    Double,
    Integer,
    Float,
}

struct Property {
    name: NameId,
    goal: LuaValue,
    kind: Kind,
    script_type_name: String,
    number: NumberKind,
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum TweenPhase {
    Delay,
    Play,
}

struct TweenData {
    /// None: made with no instance (and so no goals), which plays without end ([`create`])
    target: Option<InstanceId>,
    properties: Vec<Property>,
    style: String,
    direction: String,
    time: f64,
    delay: f64,
    repeat_count: f64,
    reverses: bool,
    phase: Option<TweenPhase>,
    delay_elapsed: f64,
    elapsed: f64,
    iteration: f64,
    start: Option<Vec<LuaValue>>,
}

#[derive(Default)]
struct Tweens {
    data: FxHashMap<InstanceId, TweenData>,
    /// The tweens a step goes over, from the end (measured, 0.747 client and server, tools/parity/probes/tween_order.luau): Play()
    /// puts a tween last (taking it out first if it is here, the list's last taking its place); a step passes over a paused one and
    /// takes one out where it reaches it cancelled or it completes there, the list's last taking its place
    active: Vec<InstanceId>,
    /// (target, property) -> the tween that last took it with Play()
    owners: FxHashMap<(InstanceId, NameId), InstanceId>,
    /// Tweens a later Play() took their last property from: out of `active` at that Play(), cancelled at the next step's start in
    /// the order of those Play() calls if still playing, delayed or paused then (one played again in between is cancelled too)
    displaced: Vec<InstanceId>,
    /// PlaybackState's items, read by id in the step
    states: States,
}

#[derive(Default, Clone, Copy)]
struct States {
    name: Option<NameId>,
    playing: Option<EnumItemId>,
    delayed: Option<EnumItemId>,
    paused: Option<EnumItemId>,
}

impl States {
    /// Whether `state` is one of `items` (a missing item matches nothing)
    fn is(state: Option<EnumItemId>, items: &[Option<EnumItemId>]) -> bool {
        state.is_some() && items.contains(&state)
    }
}

type Shared = Rc<RefCell<Tweens>>;

fn lerp(_lua: &Lua, kind: Kind, number: NumberKind, a: &LuaValue, b: &LuaValue, t: f64) -> LuaResult<Value> {
    let (va, vb) = (convert::from_lua(a), convert::from_lua(b));
    Ok(match (kind, &va, &vb) {
        (Kind::CFrame, _, _) => match a {
            LuaValue::UserData(ud) => convert::from_lua(&ud.call_method::<LuaValue>("Lerp", (b.clone(), t))?),
            _ => vb.clone(),
        },
        _ => lerp_value(kind, number, &va, &vb, t),
    })
}

/// A property's value `eased` of the way from `from` to `to`, as TweenService blends it, for a style transition
/// (styles/transition.rs); None for a type a style transition switches at its midpoint instead (a bool, a string, an enum: measured,
/// tools/parity/probes/style_motion.luau) and a CFrame (no styled property is one)
#[allow(dead_code)]
pub(crate) fn blend(info: &crate::reflection::PropertyInfo, from: &Value, to: &Value, eased: f64) -> Option<Value> {
    blend_spec(info).map(|spec| blend_fast(spec, from, to, eased))
}

fn number_kind(info: &crate::reflection::PropertyInfo) -> NumberKind {
    match (&*info.engine_type_name, info.engine_type) {
        ("double", _) => NumberKind::Double,
        (_, EngineType::Integer) => NumberKind::Integer,
        _ => NumberKind::Float,
    }
}

fn lerp_value(kind: Kind, number: NumberKind, va: &Value, vb: &Value, t: f64) -> Value {
    match (kind, va, vb) {
        (Kind::Number, Value::Number(a), Value::Number(b)) => Value::Number(match number {
            NumberKind::Double => a + (b - a) * t,
            NumberKind::Integer => round_half_away(a + (b - a) * t),
            NumberKind::Float => lerp_float(*a, *b, t),
        }),
        (Kind::Boolean, Value::Bool(a), Value::Bool(b)) => {
            let (from, to) = (if *a { 1.0 } else { 0.0 }, if *b { 1.0 } else { 0.0 });
            Value::Bool(from + (to - from) * t != 0.0)
        }
        (Kind::Color3, Value::Color3(a), Value::Color3(b)) => Value::Color3(dom::Color3::new(
            lerp_color(a.r, b.r, t),
            lerp_color(a.g, b.g, t),
            lerp_color(a.b, b.b, t),
        )),
        (Kind::Vector2, Value::Vector2(a), Value::Vector2(b)) => Value::Vector2(dom::Vector2::new(
            lerp_float(a.x as f64, b.x as f64, t) as f32,
            lerp_float(a.y as f64, b.y as f64, t) as f32,
        )),
        (Kind::Vector3, Value::Vector3(a), Value::Vector3(b)) => Value::Vector3(dom::Vector3::new(
            lerp_float(a.x as f64, b.x as f64, t) as f32,
            lerp_float(a.y as f64, b.y as f64, t) as f32,
            lerp_float(a.z as f64, b.z as f64, t) as f32,
        )),
        (Kind::UDim, Value::UDim(a), Value::UDim(b)) => Value::UDim(dom::UDim::new(
            lerp_float(a.scale as f64, b.scale as f64, t) as f32,
            lerp_offset(a.offset, b.offset, t),
        )),
        (Kind::UDim2, Value::UDim2(a), Value::UDim2(b)) => Value::UDim2(dom::UDim2::new(
            dom::UDim::new(lerp_float(a.x.scale as f64, b.x.scale as f64, t) as f32, lerp_offset(a.x.offset, b.x.offset, t)),
            dom::UDim::new(lerp_float(a.y.scale as f64, b.y.scale as f64, t) as f32, lerp_offset(a.y.offset, b.y.offset, t)),
        )),
        (Kind::Rect, Value::Rect(a), Value::Rect(b)) => Value::Rect(dom::Rect::new(
            dom::Vector2::new(lerp_float(a.min.x as f64, b.min.x as f64, t) as f32, lerp_float(a.min.y as f64, b.min.y as f64, t) as f32),
            dom::Vector2::new(lerp_float(a.max.x as f64, b.max.x as f64, t) as f32, lerp_float(a.max.y as f64, b.max.y as f64, t) as f32),
        )),
        _ => vb.clone(),
    }
}

fn tween_of(args: &super::Args) -> Result<InstanceId, Flow> {
    args.instance(0).ok_or_else(|| Flow::Error(crate::ScriptError::plain("Expected ':' not '.' calling member function")))
}

fn state_name(engine: &Engine, tween: InstanceId) -> String {
    let playback = engine.reflection.name_id("PlaybackState");
    let item = playback.and_then(|p| engine.state.borrow().dom.raw_get(tween, p).and_then(Value::as_enum));
    item.map_or_else(|| "Begin".to_string(), |item| engine.reflection.enum_item_info(item).name.to_string())
}

fn set_state(engine: &Engine, tween: InstanceId, name: &str) {
    let (Some(playback), Some(item)) = (engine.reflection.name_id("PlaybackState"), engine.reflection.enum_item("PlaybackState", name)) else {
        return;
    };
    let hooks = engine.hooks.borrow();
    let mut state = engine.state.borrow_mut();
    core::raw_set(&mut state, &engine.reflection, &hooks, tween, playback, Value::EnumItem(item));
}

/// PlaybackState changes first, then Completed (both deferred events). A listed tween stays listed until a step reaches it.
fn finish(engine: &Engine, tween: InstanceId, name: &str) {
    set_state(engine, tween, name);
    if let (Some(completed), Some(item)) = (engine.reflection.name_id("Completed"), engine.reflection.enum_item("PlaybackState", name)) {
        core::fire_event(&mut engine.state.borrow_mut(), tween, completed, vec![Value::EnumItem(item)]);
    }
}

/// The tween's PlaybackState item.
fn state_item(engine: &Engine, states: States, tween: InstanceId) -> Option<EnumItemId> {
    engine.state.borrow().dom.raw_get(tween, states.name?).and_then(Value::as_enum)
}

/// Takes a tween out of the step's list, the list's last taking its place (and lets it go); false if it was not listed.
fn unlist(engine: &Engine, shared: &mut Tweens, tween: InstanceId) -> bool {
    let Some(index) = shared.active.iter().position(|t| *t == tween) else { return false };
    shared.active.swap_remove(index);
    engine.state.borrow_mut().dom.unpin(tween);
    true
}

fn owns(shared: &Tweens, tween: InstanceId, data: &TweenData, name: NameId) -> bool {
    data.target.is_some_and(|target| shared.owners.get(&(target, name)) == Some(&tween))
}

/// A script value's name in "Unable to cast X to Y" as TweenService's and GuiObject's tween methods write it (measured, Studio
/// 0.747, a playing client and a server: tools/parity/probes/tween_args.luau): "double", "bool", "Array" for a table that is
/// empty or has an array part, "Dictionary" for another, "Function" (a C function too), an enum item's enum ("Unable to cast
/// EasingStyle to TweenInfo"), "null" for a userdata of no type (`newproxy()`), else the value's type ("string", "Instance").
pub(crate) fn cast_name(engine: &Engine, value: &LuaValue) -> String {
    match value {
        LuaValue::Number(_) | LuaValue::Integer(_) => "double".into(),
        LuaValue::Boolean(_) => "bool".into(),
        LuaValue::Table(table) => if table.raw_len() > 0 || table.is_empty() { "Array" } else { "Dictionary" }.into(),
        LuaValue::Function(_) => "Function".into(),
        LuaValue::UserData(ud) if ud.is::<crate::lua::types::LEnumItem>() => match ud.borrow::<crate::lua::types::LEnumItem>() {
            Ok(item) => engine.reflection.enum_item_type_name(item.0).to_string(),
            Err(_) => "EnumItem".into(),
        },
        other => match typeof_value(engine, other).as_str() {
            "userdata" => "null".into(),
            name => name.into(),
        },
    }
}

/// The message TweenService:GetValue and GuiObject's Tween methods raise for the two easing styles they do not play
/// (Studio 0.747: `Enum.EasingStyle` lists Bezier = 11 and Spring = 12; TweenInfo.new refuses them in the same words).
pub(crate) fn unsupported_style(engine: &Engine, style: EnumItemId, function: &str) -> Option<String> {
    matches!(&*engine.reflection.enum_item_info(style).name, "Spring" | "Bezier")
        .then(|| format!("{function} does not support Enum.EasingStyle.Spring or Enum.EasingStyle.Bezier"))
}

/// A method's enum argument at `at` (1 is the first after self), as Studio 0.747 casts it: an item of the enum, an item's
/// name or value; nil raises "Argument 2 missing or nil" and anything else names what it was ("Unable to cast double to
/// EasingStyle" for 13, "... string to EasingDirection" for a name no item has, "... EasingDirection to EasingStyle" for
/// another enum's item).
pub(crate) fn enum_arg(lua: &Lua, engine: &Engine, args: &super::Args, at: usize, enum_name: &str) -> Result<EnumItemId, Flow> {
    let value = args.get(at);
    if value.is_nil() {
        return raise_plain(format!("Argument {at} missing or nil"));
    }
    let item = engine.reflection.enum_id(enum_name).and_then(|id| convert::coerce_enum_arg(lua, engine, id, value));
    match item {
        Some(item) => Ok(item),
        None => {
            let other = match value {
                LuaValue::UserData(ud) => ud.borrow::<crate::lua::types::LEnumItem>().ok().map(|item| engine.reflection.enum_item_type_name(item.0).to_string()),
                _ => None,
            };
            raise_plain(format!("Unable to cast {} to {enum_name}", other.unwrap_or_else(|| cast_name(engine, value))))
        }
    }
}

/// A method's float argument at `at`: a number, or a string that reads as one ("Unable to cast string to float" otherwise).
pub(crate) fn float_arg(lua: &Lua, engine: &Engine, args: &super::Args, at: usize) -> Result<f64, Flow> {
    match args.get(at) {
        LuaValue::Nil => raise_plain(format!("Argument {at} missing or nil")),
        LuaValue::Number(number) => Ok(*number),
        LuaValue::Integer(number) => Ok(*number as f64),
        value @ LuaValue::String(_) => match lua.coerce_number(value.clone())? {
            Some(number) => Ok(number),
            None => raise_plain("Unable to cast string to float"),
        },
        other => raise_plain(format!("Unable to cast {} to float", cast_name(engine, other))),
    }
}

/// TweenService:Create(instance, tweenInfo, goals), measured in Studio 0.747 (a playing client and a server's Script:
/// tools/parity/probes/tween_args.luau). The arguments are cast from the last to the first: the goals ("Argument 3 missing or
/// nil", "Unable to cast <value> to Dictionary", a table with an array part being an Array; a key that is no string or number
/// "Invalid table key type used"), the TweenInfo ("Argument 2 missing or nil", "Unable to cast <value> to TweenInfo"), the
/// instance (nil is taken; any other value that is no Instance "Unable to cast value to Object"). Then each goal in the table's
/// order: with no instance "TweenService:Create failed because Instance is null", else the property's checks. So a tween of no
/// instance and no goals is made; played, it reads Playing and never completes, and Pause and Cancel act on it as on any.
/// A string for the TweenInfo is taken too (an empty one is refused): a client's tween then has a Time of the string's number,
/// 0 for other text, and a style and direction that are no enum item (reading them raises "Invalid value for enum EasingStyle"
/// and its tostring leaves them empty). Here that TweenInfo is Linear and In, its Time the string read as a number or 0 (a
/// client read " " as 1: not followed), so the tween completes at once as a client's does.
fn create(lua: &Lua, engine: &Rc<Engine>, tweens: &Shared, args: &super::Args) -> Result<LuaMultiValue, Flow> {
    let goals = match args.get(3) {
        LuaValue::Nil => return raise_plain("Argument 3 missing or nil"),
        LuaValue::Table(goals) if goals.raw_len() == 0 => goals.clone(),
        other => return raise_plain(format!("Unable to cast {} to Dictionary", cast_name(engine, other))),
    };
    for pair in goals.pairs::<LuaValue, LuaValue>() {
        let (key, _) = pair?;
        if !matches!(key, LuaValue::String(_) | LuaValue::Number(_) | LuaValue::Integer(_)) {
            return raise_plain("Invalid table key type used");
        }
    }
    let info_ud = match args.get(2) {
        LuaValue::Nil => return raise_plain("Argument 2 missing or nil"),
        LuaValue::UserData(ud) if ud.is::<LTweenInfo>() => ud.clone(),
        LuaValue::String(text) if !text.as_bytes().is_empty() => {
            let time = lua.coerce_number(LuaValue::String(text.clone()))?.unwrap_or(0.0);
            let info = LTweenInfo {
                time: LuaValue::Number(time),
                easing_style: engine.reflection.enum_item("EasingStyle", "Linear").unwrap_or(0),
                easing_direction: engine.reflection.enum_item("EasingDirection", "In").unwrap_or(0),
                repeat_count: LuaValue::Number(0.0),
                reverses: false,
                delay_time: LuaValue::Number(0.0),
            };
            crate::lua::types::tween_info_value(lua, info)?
        }
        other => return raise_plain(format!("Unable to cast {} to TweenInfo", cast_name(engine, other))),
    };
    let target = match args.get(1) {
        LuaValue::Nil => None,
        LuaValue::UserData(ud) if crate::lua::raw::instance_of_ud(ud).is_some() => crate::lua::raw::instance_of_ud(ud),
        _ => return raise_plain("Unable to cast value to Object"),
    };
    let reflection: &Reflection = &engine.reflection;
    let mut properties = Vec::new();
    for pair in goals.pairs::<LuaValue, LuaValue>() {
        let (key, goal) = pair?;
        let Some(target) = target else {
            return raise_plain("TweenService:Create failed because Instance is null");
        };
        let class = engine.state.borrow().dom.at(target).class;
        let object_name = engine.state.borrow().dom.at(target).name.to_string();
        let key_text = match &key {
            LuaValue::String(s) => s.to_string_lossy(),
            other => lua.coerce_string(other.clone())?.map(|s| s.to_string_lossy()).unwrap_or_else(|| other.type_name().into()),
        };
        let info = match &key {
            LuaValue::String(s) => reflection.name_id_bytes(&s.as_bytes()).and_then(|n| reflection.class_property(class, n)),
            _ => None,
        };
        let Some(info) = info else {
            return raise_plain(format!("TweenService:Create no property named '{key_text}' for object '{object_name}'"));
        };
        if info.read_only {
            return raise_plain(format!("TweenService:Create property named '{key_text}' on object '{object_name}' is read only"));
        }
        let Some(kind) = Kind::of(info.script_type, &info.script_type_name) else {
            return raise_plain(format!(
                "TweenService:Create property named '{key_text}' on object '{object_name}' is not a data type that can be tweened"
            ));
        };
        let goal_type = typeof_value(engine, &goal);
        if goal_type != &*info.script_type_name {
            return raise_plain(format!(
                "TweenService:Create property named '{key_text}' cannot be tweened due to type mismatch (property is a '{}', but given type is '{}')",
                info.engine_type_name,
                cast_name(engine, &goal)
            ));
        }
        let number = number_kind(info);
        properties.push(Property { name: info.name, goal, kind, script_type_name: info.script_type_name.to_string(), number });
    }
    // (a tween made on a part's place or motion reads it, as a script's read does: world/gravity.rs placed_read; measured for Velocity)
    if let Some(target) = target {
        let class = engine.state.borrow().dom.at(target).class;
        if properties.iter().any(|property| crate::world::gravity::placed_member(engine, class, property.name)) {
            crate::world::gravity::placed_read_charged(engine, target);
        }
    }
    let data = {
        let info = info_ud.borrow::<LTweenInfo>()?;
        TweenData {
            target,
            properties,
            style: reflection.enum_item_info(info.easing_style).name.to_string(),
            direction: reflection.enum_item_info(info.easing_direction).name.to_string(),
            time: f32r(info.time()),
            delay: f32r(info.delay()),
            repeat_count: info.repeats(),
            reverses: info.reverses,
            phase: None,
            delay_elapsed: 0.0,
            elapsed: 0.0,
            iteration: 0.0,
            start: None,
        }
    };
    let tween = {
        let mut state = engine.state.borrow_mut();
        let class = reflection.class_id("Tween").expect("Tween class");
        let tween = core::create(&mut state, reflection, class);
        if let (Some(name), Some(target)) = (reflection.name_id("Instance"), target) {
            core::raw_set_silent(&mut state, reflection, tween, name, Value::Instance(target));
        }
        if let Some(name) = reflection.name_id("TweenInfo") {
            core::raw_set_silent(&mut state, reflection, tween, name, Value::Lua(Box::new(LuaValue::UserData(info_ud.clone()))));
        }
        if let (Some(name), Some(item)) = (reflection.name_id("PlaybackState"), reflection.enum_item("PlaybackState", "Begin")) {
            core::raw_set_silent(&mut state, reflection, tween, name, Value::EnumItem(item));
        }
        tween
    };
    // A tween keeps its target alive (lua/raw.rs collection) until the tween itself is freed
    if let Some(target) = data.target {
        engine.state.borrow_mut().dom.pin(target);
    }
    tweens.borrow_mut().data.insert(tween, data);
    Ok(values([instance_value(lua, engine, tween)?]))
}

/// Captures the start values (read when the playing phase begins).
fn capture(lua: &Lua, engine: &Rc<Engine>, tweens: &Shared, tween: InstanceId) -> LuaResult<()> {
    let (target, entries): (Option<InstanceId>, Vec<(NameId, String, LuaValue)>) = {
        let shared = tweens.borrow();
        let data = &shared.data[&tween];
        (data.target, data.properties.iter().map(|p| (p.name, p.script_type_name.clone(), p.goal.clone())).collect())
    };
    let Some(target) = target else { return Ok(()) };
    let mut start = Vec::new();
    for (name, kind, goal) in entries {
        let key = LuaValue::String(lua.create_string(engine.reflection.name(name))?);
        let value = match get(lua, engine, target, &key) {
            Ok(value) if typeof_value(engine, &value) == kind => value,
            _ => goal,
        };
        start.push(value);
    }
    tweens.borrow_mut().data.get_mut(&tween).unwrap().start = Some(start);
    Ok(())
}

enum End {
    Goal,
    Start,
}

/// Writes the owned properties at `alpha`, or at the end of an iteration. Destroyed targets keep
/// being written, like Studio's.
fn write(lua: &Lua, engine: &Rc<Engine>, tweens: &Shared, tween: InstanceId, owned: &[usize], alpha: Option<f64>, end: Option<End>) -> LuaResult<()> {
    let (target, eased, entries) = {
        let shared = tweens.borrow();
        let data = &shared.data[&tween];
        let eased = match end {
            Some(End::Goal) => 1.0,
            Some(End::Start) => 0.0,
            None => ease(alpha.unwrap_or(0.0), &data.style, &data.direction),
        };
        let start = data.start.clone().unwrap_or_default();
        let entries: Vec<(NameId, Kind, NumberKind, LuaValue, LuaValue)> = owned
            .iter()
            .map(|&index| {
                let p = &data.properties[index];
                (p.name, p.kind, p.number, start.get(index).cloned().unwrap_or(LuaValue::Nil), p.goal.clone())
            })
            .collect();
        (data.target, eased, entries)
    };
    let Some(target) = target else { return Ok(()) };
    for (name, kind, number, from, goal) in entries {
        let value = lerp(lua, kind, number, &from, &goal, eased)?;
        let value = convert::to_lua(lua, engine, &value)?;
        let key = LuaValue::String(lua.create_string(engine.reflection.name(name))?);
        match assign(lua, engine, target, &key, &value) {
            Ok(()) => {}
            Err(Flow::Error(error)) => engine.warn(format!("Tween: {}", error.message)),
            Err(Flow::Fail(error)) => engine.warn(format!("Tween: {}", crate::scheduler::error_message(&error))),
            Err(Flow::Yield) => {}
            Err(Flow::Raised(value)) => engine.warn(format!("Tween: {}", Flow::raised_text(&value))),
        }
    }
    Ok(())
}

fn end_iteration(engine: &Engine, tweens: &Shared, tween: InstanceId) {
    let (repeat, delayed) = {
        let mut shared = tweens.borrow_mut();
        let data = shared.data.get_mut(&tween).unwrap();
        data.iteration += 1.0;
        let repeat = data.repeat_count < 0.0 || data.iteration <= data.repeat_count;
        let mut delayed = false;
        if repeat {
            data.elapsed = 0.0;
            if data.delay > 0.0 {
                data.phase = Some(TweenPhase::Delay);
                data.delay_elapsed = 0.0;
                delayed = true;
            }
        }
        (repeat, delayed)
    };
    if !repeat {
        finish(engine, tween, "Completed");
    } else if delayed {
        set_state(engine, tween, "Delayed");
    }
}

/// One step of a playing or delayed tween (`delayed`: its PlaybackState reads Delayed).
fn step_tween(lua: &Lua, engine: &Rc<Engine>, tweens: &Shared, tween: InstanceId, delayed: bool, delta: f64) -> LuaResult<()> {
    let (owned, count) = {
        let shared = tweens.borrow();
        let Some(data) = shared.data.get(&tween) else { return Ok(()) };
        let owned: Vec<usize> = (0..data.properties.len()).filter(|&i| owns(&shared, tween, data, data.properties[i].name)).collect();
        (owned, data.properties.len())
    };
    if owned.is_empty() && count > 0 {
        // (not reached: Play() takes a tween's properties, and the Play() that takes another's last one unlists that one)
        finish(engine, tween, "Cancelled");
        return Ok(());
    }
    // The delay's leftover time is dropped; this step writes nothing
    let in_delay = tweens.borrow().data[&tween].phase == Some(TweenPhase::Delay);
    if in_delay {
        let (done, needs_start) = {
            let mut shared = tweens.borrow_mut();
            let data = shared.data.get_mut(&tween).unwrap();
            data.delay_elapsed = f32r(data.delay_elapsed + delta);
            let done = data.delay_elapsed >= data.delay;
            if done {
                data.phase = Some(TweenPhase::Play);
                data.elapsed = 0.0;
            }
            (done, data.start.is_none())
        };
        if done {
            if needs_start {
                capture(lua, engine, tweens, tween)?;
            }
            if delayed {
                set_state(engine, tween, "Playing");
            }
        }
        return Ok(());
    }
    if tweens.borrow().data[&tween].start.is_none() {
        capture(lua, engine, tweens, tween)?;
    }
    let (elapsed, time, reverses) = {
        let mut shared = tweens.borrow_mut();
        let data = shared.data.get_mut(&tween).unwrap();
        data.elapsed = f32r(data.elapsed + delta);
        (data.elapsed, data.time, data.reverses)
    };
    if reverses {
        // Time carries through the turn: the way back is the same curve traced backwards
        if time <= 0.0 || elapsed >= f32r(time * 2.0) {
            write(lua, engine, tweens, tween, &owned, None, Some(End::Start))?;
            end_iteration(engine, tweens, tween);
        } else if elapsed >= time {
            write(lua, engine, tweens, tween, &owned, Some(f32r(2.0 - f32r(elapsed / time))), None)?;
        } else {
            write(lua, engine, tweens, tween, &owned, Some(f32r(elapsed / time)), None)?;
        }
    } else if time <= 0.0 || elapsed >= time {
        write(lua, engine, tweens, tween, &owned, None, Some(End::Goal))?;
        end_iteration(engine, tweens, tween);
    } else {
        write(lua, engine, tweens, tween, &owned, Some(f32r(elapsed / time)), None)?;
    }
    Ok(())
}

/// Once per render frame (the Tween phase): every tween's elapsed time grows by the frame's dt.
fn step_tweens(lua: &Lua, engine: &Rc<Engine>, tweens: &Shared, render_delta: f64) -> LuaResult<()> {
    let states = {
        let shared = tweens.borrow();
        if shared.displaced.is_empty() && shared.active.is_empty() {
            return Ok(());
        }
        shared.states
    };
    let delta = f32r(render_delta);
    if !tweens.borrow().displaced.is_empty() {
        let displaced = std::mem::take(&mut tweens.borrow_mut().displaced);
        for tween in displaced {
            if States::is(state_item(engine, states, tween), &[states.playing, states.delayed, states.paused]) {
                finish(engine, tween, "Cancelled");
            }
            engine.state.borrow_mut().dom.unpin(tween);
        }
    }
    // From the list's end, a paused tween kept in its place; one reached that was cancelled since, or that completes in its step,
    // leaves the list there, the list's last (stepped already) taking its place
    let mut index = tweens.borrow().active.len();
    while index >= 1 {
        let len = tweens.borrow().active.len();
        if index > len {
            index = len;
            continue;
        }
        let tween = tweens.borrow().active[index - 1];
        index -= 1;
        let state = state_item(engine, states, tween);
        if States::is(state, &[states.playing, states.delayed]) {
            step_tween(lua, engine, tweens, tween, state == states.delayed, delta)?;
            if States::is(state_item(engine, states, tween), &[states.playing, states.delayed]) {
                continue;
            }
        } else if States::is(state, &[states.paused]) {
            continue;
        }
        unlist(engine, &mut tweens.borrow_mut(), tween);
    }
    Ok(())
}

/// TweenService:SmoothDamp's decay (Unity's critically damped smoothing in float32).
fn smooth_damp_decay(smooth_time: f64, dt: f64) -> (f64, f64) {
    let omega = f32r(2.0 / smooth_time);
    let x = f32r(omega * dt);
    let polynomial = f32r(f32r(f32r(f32r(f32r(f32r(0.235) * x) + f32r(0.48)) * x) + 1.0) * x) + 1.0;
    (omega, f32r(1.0 / f32r(polynomial)))
}

fn smooth_damp_number(current: f64, target: f64, velocity: f64, smooth_time: f64, max_speed: f64, dt: f64) -> (f64, f64) {
    let (current, target, velocity, smooth_time, max_speed, dt) =
        (f32r(current), f32r(target), f32r(velocity), f32r(smooth_time), f32r(max_speed), f32r(dt));
    if smooth_time <= 0.0 {
        return (target, 0.0);
    }
    let (omega, decay) = smooth_damp_decay(smooth_time, dt);
    let max_change = f32r(max_speed * smooth_time);
    let change = f32r(current - target).clamp(-max_change, max_change);
    let moved = f32r(current - change);
    let temp = f32r(f32r(velocity + f32r(omega * change)) * dt);
    let mut new_velocity = f32r(f32r(velocity - f32r(omega * temp)) * decay);
    let mut output = f32r(moved + f32r(f32r(change + temp) * decay));
    if (target - current > 0.0) == (output > target) {
        output = target;
        new_velocity = 0.0;
    }
    (output, new_velocity)
}

fn smooth_damp_vector(current: &[f64], target: &[f64], velocity: &[f64], smooth_time: f64, max_speed: f64, dt: f64) -> (Vec<f64>, Vec<f64>) {
    let count = current.len();
    let (smooth_time, max_speed, dt) = (f32r(smooth_time), f32r(max_speed), f32r(dt));
    if smooth_time <= 0.0 {
        return (target.to_vec(), vec![0.0; count]);
    }
    let (omega, decay) = smooth_damp_decay(smooth_time, dt);
    let mut change: Vec<f64> = (0..count).map(|i| f32r(f32r(current[i]) - f32r(target[i]))).collect();
    let length: f64 = change.iter().map(|c| c * c).sum();
    let max_change = f32r(max_speed * smooth_time);
    if length > max_change * max_change {
        let scale = max_change / length.sqrt();
        for c in &mut change {
            *c = f32r(*c * scale);
        }
    }
    let mut output = vec![0.0; count];
    let mut new_velocity = vec![0.0; count];
    let mut overshoot = 0.0;
    for i in 0..count {
        let moved = f32r(f32r(current[i]) - change[i]);
        let temp = f32r(f32r(f32r(velocity[i]) + f32r(omega * change[i])) * dt);
        new_velocity[i] = f32r(f32r(f32r(velocity[i]) - f32r(omega * temp)) * decay);
        output[i] = f32r(moved + f32r(f32r(change[i] + temp) * decay));
        overshoot += (target[i] - current[i]) * (output[i] - target[i]);
    }
    if overshoot > 0.0 {
        for i in 0..count {
            output[i] = f32r(target[i]);
            new_velocity[i] = 0.0;
        }
    }
    (output, new_velocity)
}

pub fn install(engine: &Rc<Engine>, behaviors: &mut Behaviors) {
    let reflection = engine.reflection.clone();
    let (Some(service), Some(tween_class)) = (reflection.class_id("TweenService"), reflection.class_id("Tween")) else {
        return;
    };
    let tweens: Shared = Rc::default();
    {
        let item = |name: &str| reflection.enum_item("PlaybackState", name);
        tweens.borrow_mut().states = States { name: reflection.name_id("PlaybackState"), playing: item("Playing"), delayed: item("Delayed"), paused: item("Paused") };
    }
    let n = |name: &str| reflection.name_id(name);
    // A freed (unreachable, inactive) tween releases its target
    let shared = tweens.clone();
    engine.hooks.borrow_mut().instance_freed.push(Box::new(move |state, id| {
        let mut tweens = shared.borrow_mut();
        if let Some(data) = tweens.data.remove(&id) {
            if let Some(target) = data.target {
                state.dom.unpin(target);
            }
            tweens.owners.retain(|_, owner| *owner != id);
            tweens.displaced.retain(|tween| *tween != id);
        }
    }));

    if let Some(name) = n("Create") {
        let shared = tweens.clone();
        behaviors.add_method(service, name, method(move |lua, engine, _, args| create(lua, engine, &shared, args)));
    }
    if let Some(name) = n("GetValue") {
        // The arguments are cast in order, then Spring and Bezier are refused (Studio 0.747: every alpha and direction,
        // by item, name or value, raises "TweenService:GetValue does not support Enum.EasingStyle.Spring or
        // Enum.EasingStyle.Bezier"; a direction that casts to nothing raises first)
        behaviors.add_method(service, name, method(|lua, engine, _, args| {
            let alpha = float_arg(lua, engine, args, 1)?;
            let style = enum_arg(lua, engine, args, 2, "EasingStyle")?;
            let direction = enum_arg(lua, engine, args, 3, "EasingDirection")?;
            if let Some(message) = unsupported_style(engine, style, "TweenService:GetValue") {
                return raise_plain(message);
            }
            let reflection = &engine.reflection;
            let value = ease(alpha, &reflection.enum_item_info(style).name, &reflection.enum_item_info(direction).name);
            Ok(values([LuaValue::Number(value)]))
        }));
    }
    if let Some(name) = n("SmoothDamp") {
        behaviors.add_method(service, name, method(|lua, engine, _, args| {
            let speed = args.number(5).unwrap_or(f64::INFINITY);
            let delta = args.number(6).unwrap_or_else(|| engine.state.borrow().sched.frame_duration);
            let smooth_time = args.number(4).unwrap_or(0.0);
            let (current, target, velocity) = (convert::from_lua(args.get(1)), convert::from_lua(args.get(2)), convert::from_lua(args.get(3)));
            let parts = |v: &Value| -> Option<Vec<f64>> {
                match v {
                    Value::Vector2(v) => Some(vec![v.x as f64, v.y as f64]),
                    Value::Vector3(v) => Some(vec![v.x as f64, v.y as f64, v.z as f64]),
                    _ => None,
                }
            };
            match &current {
                Value::Number(c) => {
                    let (output, speed_out) = smooth_damp_number(*c, target.as_number().unwrap_or(0.0), velocity.as_number().unwrap_or(0.0), smooth_time, speed, delta);
                    Ok(values([LuaValue::Number(output), LuaValue::Number(speed_out)]))
                }
                Value::Vector2(_) | Value::Vector3(_) => {
                    let c = parts(&current).unwrap();
                    let t = parts(&target).unwrap_or_else(|| vec![0.0; c.len()]);
                    let v = parts(&velocity).unwrap_or_else(|| vec![0.0; c.len()]);
                    let (moved, speeds) = smooth_damp_vector(&c, &t, &v, smooth_time, speed, delta);
                    let make = |p: &[f64]| -> Value {
                        if p.len() == 2 {
                            Value::Vector2(dom::Vector2::new(p[0] as f32, p[1] as f32))
                        } else {
                            Value::Vector3(dom::Vector3::new(p[0] as f32, p[1] as f32, p[2] as f32))
                        }
                    };
                    Ok(values([convert::to_lua(lua, engine, &make(&moved))?, convert::to_lua(lua, engine, &make(&speeds))?]))
                }
                _ => raise_plain(format!("SmoothDamp does not support {}", typeof_value(engine, args.get(1)))),
            }
        }));
    }
    // Play from Begin reports Delayed when there is a DelayTime; from Completed / Cancelled it
    // reports Playing even though the delay still runs (measured). Play on a paused tween resumes, taking its properties again.
    if let Some(name) = n("Play") {
        let shared = tweens.clone();
        behaviors.add_method(tween_class, name, method(move |_, engine, _, args| {
            let tween = tween_of(args)?;
            if !shared.borrow().data.contains_key(&tween) {
                return Ok(none());
            }
            let current = state_name(engine, tween);
            if current == "Playing" || current == "Delayed" {
                return Ok(none());
            }
            let resumed = current == "Paused";
            if resumed {
                set_state(engine, tween, "Playing");
            }
            let (delay, loose) = {
                let shared = shared.borrow();
                let data = &shared.data[&tween];
                (data.delay, data.target.is_none())
            };
            if !resumed {
                set_state(engine, tween, if current == "Begin" && delay > 0.0 { "Delayed" } else { "Playing" });
            }
            // (a tween of no instance plays without end: it is never stepped, measured, see create)
            if loose {
                return Ok(none());
            }
            let mut guard = shared.borrow_mut();
            let tweens = &mut *guard;
            let data = tweens.data.get_mut(&tween).unwrap();
            if !resumed {
                data.phase = Some(if delay > 0.0 { TweenPhase::Delay } else { TweenPhase::Play });
                data.delay_elapsed = 0.0;
                data.elapsed = 0.0;
                data.iteration = 0.0;
                data.start = None;
            }
            let Some(target) = data.target else { return Ok(none()) };
            let names: Vec<NameId> = data.properties.iter().map(|p| p.name).collect();
            for name in names {
                let Some(previous) = tweens.owners.insert((target, name), tween) else { continue };
                // A tween that loses its last property leaves the list now (one that keeps a property plays on in its place)
                if previous == tween || tweens.data.get(&previous).is_none_or(|data| data.properties.iter().any(|p| owns(tweens, previous, data, p.name))) {
                    continue;
                }
                unlist(engine, tweens, previous);
                if !tweens.displaced.contains(&previous) {
                    tweens.displaced.push(previous);
                    engine.state.borrow_mut().dom.pin(previous);
                }
            }
            // Last in the list (out of its place first); a listed tween stays alive without script references
            unlist(engine, tweens, tween);
            tweens.active.push(tween);
            engine.state.borrow_mut().dom.pin(tween);
            Ok(none())
        }));
    }
    // Only a playing tween pauses (Pause during Delayed or Begin does nothing)
    if let Some(name) = n("Pause") {
        behaviors.add_method(tween_class, name, method(|_, engine, _, args| {
            let tween = tween_of(args)?;
            if state_name(engine, tween) == "Playing" {
                set_state(engine, tween, "Paused");
            }
            Ok(none())
        }));
    }
    // Cancel leaves the properties where they are; Cancel on an idle tween does nothing. A listed tween leaves the list when the
    // next step reaches it
    if let Some(name) = n("Cancel") {
        behaviors.add_method(tween_class, name, method(move |_, engine, _, args| {
            let tween = tween_of(args)?;
            let current = state_name(engine, tween);
            if matches!(current.as_str(), "Playing" | "Delayed" | "Paused") {
                finish(engine, tween, "Cancelled");
            }
            Ok(none())
        }));
    }
    let shared = tweens;
    engine.state.borrow_mut().sched.add_hook(Phase::TweenStep, Rc::new(move |lua, engine, delta| step_tweens(lua, engine, &shared, delta)));
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn easing_matches_the_luau_curves() {
        assert_eq!(ease(0.0, "Quad", "Out"), 0.0);
        assert_eq!(ease(1.0, "Quad", "Out"), 1.0);
        assert_eq!(ease(0.5, "Linear", "In"), 0.5);
        assert_eq!(ease(0.5, "Quad", "Out"), 0.75);
        assert_eq!(ease(0.25, "Quad", "InOut"), 0.125);
        assert_eq!(round_half_away(-2.5), -3.0);
        assert_eq!(lerp_offset(0, 5, 0.5), 3);
    }
}
