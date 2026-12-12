//! Studio 0.747 death-collision measured the public collision flags and struck
//! each body part with a separately filtered witness, before and after death.
use crate::{Engine, InstanceId, instance, value::Value, world::{humanoid, joints}};

const R6: &[&[u8]] = &[b"Torso", b"Left Arm", b"Right Arm", b"Left Leg", b"Right Leg"];
const R15: &[&[u8]] = &[b"UpperTorso", b"LowerTorso", b"LeftUpperArm", b"LeftLowerArm", b"LeftHand",
    b"RightUpperArm", b"RightLowerArm", b"RightHand", b"LeftUpperLeg", b"LeftLowerLeg", b"LeftFoot",
    b"RightUpperLeg", b"RightLowerLeg", b"RightFoot"];

/// Whether a rig of either type has a limb of this name.
pub(in crate::world) fn is_limb(name: &[u8]) -> bool {
    name == b"Head" || R6.contains(&name) || R15.contains(&name)
}

pub(in crate::world) fn set_collisions(engine: &Engine, id: InstanceId, root: InstanceId, r15: bool, new_state: u8) {
    let reflection = &engine.reflection;
    let Some(collide) = reflection.name_id("CanCollide") else { return };
    let mut state = engine.state.borrow_mut();
    let Some(holder) = state.dom.at(id).parent else { return };
    let hooks = engine.hooks.borrow();
    // dead-speed-reentry: with joints intact the requested Running frame
    // restored the walking mask before its callback, even at zero Health.
    let walking = matches!(new_state, humanoid::GETTING_UP | humanoid::RUNNING);
    // No state sets the head. authored-recovery left a noncolliding one alone
    // in Ragdoll and GettingUp, dead-head-edges keep-false-before-death in a
    // death that kept the joints; humanoid.rs corpses gives it back after one
    // that broke them. GettingUp restored torso/limb flags before StateChanged,
    // including when a script had changed the flags in held Ragdoll.
    for &name in if r15 { R15 } else { R6 } {
        let collidable = match name {
            b"Torso" | b"LowerTorso" | b"UpperTorso" => true,
            _ => !walking,
        };
        if let Some(part) = state.dom.find_child(holder, name)
            && reflection.is_a(state.dom.at(part).class, "BasePart") && state.dom.boolean(part, collide) != Some(collidable) {
            instance::raw_set_unsignalled(&mut state, reflection, &hooks, part, collide, Value::Bool(collidable));
        }
    }
    if walking { return; }
    // In death-collision only the separated root signalled CanCollide before Died.
    let torso = state.dom.find_child(holder, if r15 { b"LowerTorso" } else { b"Torso" })
        .filter(|&p| reflection.is_a(state.dom.at(p).class, "BasePart"));
    let joined = torso.is_some_and(|t| joints::root_part(&mut state, reflection, t) == joints::root_part(&mut state, reflection, root));
    if !joined && state.dom.boolean(root, collide) != Some(true) {
        instance::raw_set(&mut state, reflection, &hooks, root, collide, Value::Bool(true));
    }
}
