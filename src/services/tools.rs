//! Tools: when one is equipped, its grip, and Humanoid:EquipTool / UnequipTools. Measured in roblox-sim's 0.747 play sessions of a
//! server and a client (script identity 2, Workspace.SignalBehavior Deferred), tools moved by EquipTool, UnequipTools and Parent
//! writes between a player's Backpack, its character, the Workspace and models with a Humanoid built by the probe; kept checked by
//! tools/parity/probes/loopback/character_tools.luau:
//!
//! - **Equipped.** A Tool is equipped when it comes into a model that holds a Humanoid (any model: a player's character or another's,
//!   by any move), and fires Equipped with a Mouse; it is unequipped when it leaves that model, and fires Unequipped, after the
//!   model's ChildRemoved and before the tool's AncestryChanged. A tool whose RequiresHandle is off is always equipped there, a
//!   Humanoid with nothing else beside it too. One that requires a handle needs a part named Handle and the arm the grip holds it
//!   by: for an R15 Humanoid the model's RightHand and the Humanoid's root part (HumanoidRootPart); for an R6 one its Right Arm and
//!   its Torso holding a joint named Right Shoulder. Without them it stays in the model unequipped, and fires nothing either way.
//! - **The grip.** An equipped tool with a handle is held by a Weld named RightGrip in the arm: Part0 the arm, Part1 the handle, C0
//!   an R15 hand's RightGripAttachment's CFrame when it has one (as the side that makes the grip holds it: a client's copy of the
//!   attachment crossed the network, its rotation in the network's form; measured on the default R15 rig,
//!   tools/parity/probes/loopback/character_r15.luau), else the arm's own grip point turned a quarter about X (R6's
//!   0,-1,0 whatever attachments its arm holds, R15's 0,-0.2,0), C1 the tool's Grip. It is made after Equipped fires and destroyed
//!   before Unequipped. A real server makes it at once for a tool that came from the Workspace or into a model that is no
//!   character's; a player's own tools from its Backpack its client makes, the server seeing it 2 to 3 frames later (the matrix's
//!   last zero +0 there, -0 in a server's): ree's server makes each at once, with the zeros of the side that makes it in Roblox, and
//!   a loopback client none (the server's copy arrives, its removal before the tool's move, not after the tool's AncestryChanged
//!   as a client removes its own).
//! - **Several.** Parent writes may put two tools in one character, each equipped. EquipTool first puts every Tool in the model into
//!   the player's Backpack (UnequipTools), then the tool into the model: equipping the equipped one moves it out and back. Anything
//!   that is no Tool, nil included, is taken as nothing. UnequipTools puts the model's Tools into the player's Backpack in child order,
//!   last among its children; a Humanoid that is no player's character's keeps them.
//! - **Activate** fires Activated (Deactivate Deactivated) for an enabled, equipped tool, on the side that calls it; a server's call is
//!   also heard by the clients whose copy of the tool is equipped there (measured: a client heard it as it does the server's events).
//!   A client's own call reaches its server in Roblox, never in ree (nothing a client does reaches its server).
//!
//! The engine's own step: the moves EquipTool and UnequipTools make are the calling script's to pay (a reparent's prices); the grip
//! and the events are muted.

use std::rc::Rc;

use mlua::prelude::*;

use crate::{
    ClassId, Engine, Hooks, InstanceId, NameId, Reflection, State, instance as core,
    reflection::EnumItemId,
    scheduler::Muted,
    value::Value,
};

/// What the tools read, interned once ([`install`])
#[derive(Clone, Copy)]
struct Names {
    tool: ClassId,
    humanoid: ClassId,
    base_part: ClassId,
    joint: ClassId,
    attachment: ClassId,
    weld: ClassId,
    mouse: Option<ClassId>,
    requires_handle: NameId,
    grip: NameId,
    rig_type: NameId,
    r15: Option<EnumItemId>,
    part0: NameId,
    part1: NameId,
    c0: NameId,
    c1: NameId,
    cframe: NameId,
    equipped: NameId,
    unequipped: NameId,
}

/// A tool equipped in a model, and the grip that holds it there
struct Held {
    tool: InstanceId,
    holder: InstanceId,
    grip: Option<InstanceId>,
}

/// The tools state (State.collection.tools)
#[derive(Default)]
pub(crate) struct Tools {
    /// The Tool class (the hot check: every move into a parent compares it)
    pub(crate) class: Option<ClassId>,
    names: Option<Names>,
    /// The tools equipped now, in no order (a few at a time)
    held: Vec<Held>,
    /// The Mouse an Equipped event passes, made at the first
    mouse: Option<InstanceId>,
    /// A loopback run's client: the server's grips arrive, so it makes none
    copies_grips: bool,
}

impl Tools {
    #[inline]
    pub(crate) fn has_held(&self) -> bool {
        !self.held.is_empty()
    }
}

pub(crate) fn install(state: &mut State, reflection: &Reflection, server: bool) {
    let class = |name| reflection.class_id(name);
    let name = |name| reflection.name_id(name);
    let (Some(tool), Some(humanoid), Some(base_part), Some(joint), Some(attachment), Some(weld)) =
        (class("Tool"), class("Humanoid"), class("BasePart"), class("JointInstance"), class("Attachment"), class("Weld"))
    else {
        return;
    };
    let (Some(requires_handle), Some(grip), Some(rig_type), Some(part0), Some(part1), Some(c0), Some(c1), Some(cframe), Some(equipped), Some(unequipped)) =
        (name("RequiresHandle"), name("Grip"), name("RigType"), name("Part0"), name("Part1"), name("C0"), name("C1"), name("CFrame"), name("Equipped"), name("Unequipped"))
    else {
        return;
    };
    state.collection.tools.class = Some(tool);
    state.collection.tools.names = Some(Names {
        tool,
        humanoid,
        base_part,
        joint,
        attachment,
        weld,
        mouse: class(if server { "Mouse" } else { "PlayerMouse" }),
        requires_handle,
        grip,
        rig_type,
        r15: reflection.enum_item("HumanoidRigType", "R15"),
        part0,
        part1,
        c0,
        c1,
        cframe,
        equipped,
        unequipped,
    });
}

/// A loopback run's client (loopback::link): its server's grips arrive as its copies.
pub(crate) fn set_loopback_client(state: &mut State) {
    state.collection.tools.copies_grips = true;
}

/// Whether `id` is a Tool (no class derives from Tool: one compare)
#[inline]
fn is_tool(state: &State, names: &Names, id: InstanceId) -> bool {
    state.dom.at(id).class == names.tool
}

/// The Humanoid a model holds, when it is a model: the first child that is one
fn humanoid_of(state: &State, reflection: &Reflection, names: &Names, holder: InstanceId) -> Option<InstanceId> {
    state.dom.at(holder).children.iter().copied().find(|&child| reflection.class(state.dom.at(child).class).is_a(names.humanoid))
}

/// The child of `parent` named `name` that is a `class`
fn named_child(state: &State, reflection: &Reflection, parent: InstanceId, name: &[u8], class: ClassId) -> Option<InstanceId> {
    state.dom.at(parent).children.iter().copied().find(|&child| state.dom.at(child).name.as_bytes() == name && reflection.class(state.dom.at(child).class).is_a(class))
}

/// The arm a handle is gripped by and whether the rig is R15 (whose arm's RightGripAttachment places the grip); none when the rig
/// cannot grip one
fn arm_of(state: &State, reflection: &Reflection, names: &Names, holder: InstanceId, humanoid: InstanceId) -> Option<(InstanceId, bool)> {
    let r15 = names.r15.is_some_and(|r15| matches!(state.dom.raw_get(humanoid, names.rig_type), Some(Value::EnumItem(item)) if *item == r15));
    if r15 {
        named_child(state, reflection, holder, b"HumanoidRootPart", names.base_part)?;
        let hand = named_child(state, reflection, holder, b"RightHand", names.base_part)?;
        Some((hand, true))
    } else {
        let torso = named_child(state, reflection, holder, b"Torso", names.base_part)?;
        named_child(state, reflection, torso, b"Right Shoulder", names.joint)?;
        let arm = named_child(state, reflection, holder, b"Right Arm", names.base_part)?;
        Some((arm, false))
    }
}

/// A move of `id` out of `old` (instance.rs reparent, right after the old parent's ChildRemoved): an equipped tool leaving the model
/// that holds it loses its grip (destroyed) and fires Unequipped. Anything else: one compare.
#[inline(never)]
pub(crate) fn left(state: &mut State, reflection: &Reflection, hooks: &Hooks, id: InstanceId, old: InstanceId) {
    let tools = &mut state.collection.tools;
    if tools.held.is_empty() {
        return;
    }
    let Some(place) = tools.held.iter().position(|held| held.tool == id && held.holder == old) else { return };
    let Some(names) = tools.names else { return };
    let held = tools.held.swap_remove(place);
    let muted = Muted::raise(&state.sched.muted);
    if let Some(grip) = held.grip.filter(|&grip| state.dom.get(grip).is_some()) {
        super::players::destroy_tree(state, reflection, hooks, grip);
    }
    core::fire_event(state, id, names.unequipped, Vec::new());
    drop(muted);
}

/// A move of `id` into `parent` (instance.rs reparent, at its end): a Tool coming into a model that holds a Humanoid is equipped when
/// it can be (the module's rules): Equipped with the Mouse, then its grip. Anything that is no Tool: a compare or two.
#[inline(never)]
pub(crate) fn entered(state: &mut State, reflection: &Reflection, hooks: &Hooks, id: InstanceId, old: Option<InstanceId>, parent: InstanceId) {
    let Some(class) = state.collection.tools.class else { return };
    if state.dom.at(id).class != class {
        return;
    }
    let Some(names) = state.collection.tools.names else { return };
    let tools = &mut state.collection.tools;
    tools.held.retain(|held| held.tool != id);
    let Some(humanoid) = humanoid_of(state, reflection, &names, parent) else { return };
    let requires = state.dom.boolean(id, names.requires_handle) != Some(false);
    let (handle, arm) = if requires {
        let Some(handle) = named_child(state, reflection, id, b"Handle", names.base_part) else { return };
        let Some(arm) = arm_of(state, reflection, &names, parent, humanoid) else { return };
        (Some(handle), Some(arm))
    } else {
        (None, None)
    };
    let muted = Muted::raise(&state.sched.muted);
    let mouse = mouse(state, reflection, &names);
    core::fire_event(state, id, names.equipped, vec![mouse.map_or(Value::Nil, Value::Instance)]);
    let grip = match (handle, arm) {
        (Some(handle), Some((arm, r15))) if !state.collection.tools.copies_grips => {
            // (a player's own tool, from its Backpack, is gripped by its client: the matrix's last zero is a plus one there)
            let clients = old.is_some_and(|old| super::players::backpack_holder(state, old) == Some(parent));
            Some(make_grip(state, reflection, hooks, &names, id, handle, arm, r15, clients))
        }
        _ => None,
    };
    state.collection.tools.held.push(Held { tool: id, holder: parent, grip });
    drop(muted);
}

/// The Mouse an Equipped event passes (a Mouse on a server, a PlayerMouse on a client), made at the first, kept for the run
fn mouse(state: &mut State, reflection: &Reflection, names: &Names) -> Option<InstanceId> {
    if let Some(mouse) = state.collection.tools.mouse.filter(|&mouse| state.dom.get(mouse).is_some()) {
        return Some(mouse);
    }
    let made = core::create_named(state, reflection, names.mouse?, "Instance");
    state.dom.at_mut(made).set_flag(crate::dom::flags::PARENT_LOCKED, true);
    state.dom.pin(made);
    state.collection.tools.mouse = Some(made);
    Some(made)
}

/// The RightGrip Weld holding `handle` in `arm`: C0 an R15 arm's RightGripAttachment's CFrame, else the arm's grip point turned a
/// quarter about X (R6 0,-1,0 whatever its attachments, R15 0,-0.2,0), its zeros signed as a 0.747 server's are (1 0 -0 / 0 0 1 /
/// 0 -1 -0) or, for a client's (`clients`), 0 last
#[allow(clippy::too_many_arguments)]
fn make_grip(state: &mut State, reflection: &Reflection, hooks: &Hooks, names: &Names, tool: InstanceId, handle: InstanceId, arm: InstanceId, r15: bool, clients: bool) -> InstanceId {
    use rbx_dom_weak::types::{self as dom, Variant};
    // (an R15 hand's RightGripAttachment, as the side that makes the grip holds it: a client's copy of it crossed the network, its
    // rotation in the network's form, measured on the default R15 rig: tools/parity/probes/loopback/character_r15.luau)
    let at = if r15 { named_child(state, reflection, arm, b"RightGripAttachment", names.attachment).and_then(|attachment| state.dom.raw_get(attachment, names.cframe).cloned()) } else { None };
    let at = match at {
        Some(Value::Dom(variant)) if clients => match variant.as_ref() {
            Variant::CFrame(cframe) => Some(Value::Dom(Rc::new(Variant::CFrame(crate::project::received::replicated_cframe(cframe, false))))),
            _ => Some(Value::Dom(variant)),
        },
        other => other,
    };
    let c0 = at.unwrap_or_else(|| {
        let last = if clients { 0.0 } else { -0.0 };
        let turned = dom::Matrix3::new(dom::Vector3::new(1.0, 0.0, -0.0), dom::Vector3::new(0.0, 0.0, 1.0), dom::Vector3::new(0.0, -1.0, last));
        let y = if r15 { -0.2 } else { -1.0 };
        Value::Dom(Rc::new(Variant::CFrame(dom::CFrame::new(dom::Vector3::new(0.0, y, 0.0), turned))))
    });
    let c1 = state.dom.raw_get(tool, names.grip).cloned().unwrap_or_else(|| Value::Dom(Rc::new(Variant::CFrame(dom::CFrame::new(dom::Vector3::new(0.0, 0.0, 0.0), dom::Matrix3::identity())))));
    let grip = core::create_named(state, reflection, names.weld, "RightGrip");
    core::raw_set_silent(state, reflection, grip, names.c0, c0);
    core::raw_set_silent(state, reflection, grip, names.c1, c1);
    core::raw_set_silent(state, reflection, grip, names.part0, Value::Instance(arm));
    core::raw_set_silent(state, reflection, grip, names.part1, Value::Instance(handle));
    let _ = core::set_parent(state, reflection, hooks, grip, Some(arm));
    grip
}

/// Whether `tool` is equipped now (Tool:Activate and Deactivate, services.luau)
pub(crate) fn equipped(state: &State, tool: InstanceId) -> bool {
    state.collection.tools.held.iter().any(|held| held.tool == tool)
}

/// Tool:Activate / Deactivate (services.luau): `event` on the tool when it is equipped and enabled, and on a loopback server on the
/// client's copy too. Returns whether it fired.
pub(crate) fn activate(engine: &Engine, tool: InstanceId, event: &str) -> bool {
    let Some(event) = engine.reflection.name_id(event) else { return false };
    let mut state = engine.state.borrow_mut();
    let enabled = engine.reflection.name_id("Enabled").is_none_or(|enabled| state.dom.boolean(tool, enabled) != Some(false));
    if !enabled || !equipped(&state, tool) {
        return false;
    }
    core::fire_event(&mut state, tool, event, Vec::new());
    crate::loopback::remotes::fire_on_copies(engine, &mut state, tool, event, Vec::new());
    true
}

/// The player whose character `holder` is, and its Backpack
fn backpack_of(engine: &Engine, holder: InstanceId) -> Option<InstanceId> {
    let state = engine.state.borrow();
    let reflection = &engine.reflection;
    let (Some(player_class), Some(backpack), Some(character)) = (reflection.class_id("Player"), reflection.class_id("Backpack"), reflection.name_id("Character")) else { return None };
    let players = state.collection.game.and_then(|game| reflection.class_id("Players").and_then(|class| state.dom.find_child_of_class(game, class)))?;
    let player = state.dom.at(players).children.iter().copied().find(|&child| {
        state.dom.at(child).class == player_class && matches!(state.dom.at(child).stored(character), Some(Value::Instance(held)) if *held == holder)
    })?;
    state.dom.find_child_of_class(player, backpack)
}

/// Humanoid:UnequipTools: the Tools of the Humanoid's model into its player's Backpack, in child order (a model that is no player's
/// character keeps them)
pub(crate) fn unequip_tools(engine: &Engine, humanoid: InstanceId) {
    let Some(holder) = engine.state.borrow().dom.get(humanoid).and_then(|instance| instance.parent) else { return };
    let Some(backpack) = backpack_of(engine, holder) else { return };
    let Some(names) = engine.state.borrow().collection.tools.names else { return };
    let tools: Vec<InstanceId> = {
        let state = engine.state.borrow();
        state.dom.at(holder).children.iter().copied().filter(|&child| is_tool(&state, &names, child)).collect()
    };
    for tool in tools {
        let _ = crate::lua::instance::set_parent(engine, tool, Some(backpack));
    }
}

/// Humanoid:EquipTool: anything but a Tool is nothing; a Tool goes into the Humanoid's model after UnequipTools ([`unequip_tools`])
pub(crate) fn equip_tool(engine: &Engine, humanoid: InstanceId, tool: Option<InstanceId>) {
    let Some(tool) = tool else { return };
    let Some(names) = engine.state.borrow().collection.tools.names else { return };
    let (holder, takes) = {
        let state = engine.state.borrow();
        (state.dom.get(humanoid).and_then(|instance| instance.parent), state.dom.get(tool).is_some() && is_tool(&state, &names, tool))
    };
    let (Some(holder), true) = (holder, takes) else { return };
    unequip_tools(engine, humanoid);
    let _ = crate::lua::instance::set_parent(engine, tool, Some(holder));
}

/// The Lua side: R.ToolEquipped, R.ToolActivate, R.EquipTool, R.UnequipTools (lua/stubs.rs gives them to services.luau)
pub(crate) fn functions(lua: &Lua, engine: &Rc<Engine>, r: &LuaTable) -> LuaResult<()> {
    let id_of = |value: &LuaValue| crate::lua::instance_id(value).ok_or_else(|| LuaError::runtime("an Instance expected"));
    let e = engine.clone();
    r.set("ToolEquipped", crate::lua::lua_fn(lua, move |_, tool: LuaValue| Ok(equipped(&e.state.borrow(), id_of(&tool)?)))?)?;
    let e = engine.clone();
    r.set("ToolActivate", crate::lua::lua_fn(lua, move |_, (tool, event): (LuaValue, String)| Ok(activate(&e, id_of(&tool)?, &event)))?)?;
    let e = engine.clone();
    r.set(
        "EquipTool",
        crate::lua::lua_fn(lua, move |_, (humanoid, tool): (LuaValue, LuaValue)| {
            equip_tool(&e, id_of(&humanoid)?, crate::lua::instance_id(&tool));
            Ok(())
        })?,
    )?;
    let e = engine.clone();
    r.set(
        "UnequipTools",
        crate::lua::lua_fn(lua, move |_, humanoid: LuaValue| {
            unequip_tools(&e, id_of(&humanoid)?);
            Ok(())
        })?,
    )?;
    Ok(())
}
