//! Studio 0.747 death-collision measured the public collision flags and struck
//! each body part with a separately filtered witness, before and after death.
use std::rc::Rc;
use crate::{Engine, InstanceId, instance, value::Value, world::{humanoid, joints}};

const R6: &[&[u8]] = &[b"Head", b"Torso", b"Left Arm", b"Right Arm", b"Left Leg", b"Right Leg"];
const R15: &[&[u8]] = &[b"Head", b"UpperTorso", b"LowerTorso", b"LeftUpperArm", b"LeftLowerArm", b"LeftHand",
    b"RightUpperArm", b"RightLowerArm", b"RightHand", b"LeftUpperLeg", b"LeftLowerLeg", b"LeftFoot",
    b"RightUpperLeg", b"RightLowerLeg", b"RightFoot"];

pub(in crate::world) fn set_collisions(engine: &Engine, id: InstanceId, root: InstanceId, r15: bool, new_state: u8) {
    let reflection = &engine.reflection;
    let Some(collide) = reflection.name_id("CanCollide") else { return };
    let mut state = engine.state.borrow_mut();
    let Some(holder) = state.dom.at(id).parent else { return };
    let hooks = engine.hooks.borrow();
    // dead-speed-reentry: with joints intact the requested Running frame
    // restored the walking mask before its callback, even at zero Health.
    let walking = matches!(new_state, humanoid::GETTING_UP | humanoid::RUNNING);
    // In authored-recovery, Ragdoll and GettingUp left even a noncolliding
    // head alone. GettingUp restored torso/limb flags before StateChanged,
    // including when a script had changed the flags in held Ragdoll.
    for &name in if r15 { R15 } else { R6 } {
        let collidable = match name {
            b"Head" if new_state != humanoid::DEAD => continue,
            b"Head" | b"Torso" | b"LowerTorso" | b"UpperTorso" => true,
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

pub(super) fn install(engine: &Rc<Engine>) {
    let r = engine.reflection.clone();
    let (Some(collide), Some(class)) = (r.name_id("CanCollide"), r.class_id("Humanoid")) else { return };
    // Publication checks the same predicate before omitting a motion notification.
    engine.hooks.borrow_mut().add_guarded_motion_hook(&[collide], Box::new(move |state, part, _| {
        if let Some(h) = dead_head(state, &r, part, class, collide) {
            state.humanoids.detached_heads.push((h, part));
        }
    }));
}

pub(in crate::world) fn dead_head(state: &crate::State, reflection: &crate::Reflection, part: InstanceId,
    class: crate::ClassId, collide: crate::NameId) -> Option<InstanceId> {
    let p = state.dom.get(part)?;
    if p.name.as_bytes() != b"Head" || state.dom.boolean(part, collide) != Some(false) { return None; }
    let h = state.dom.find_child_of_class(p.parent?, class)?;
    (humanoid::state_now(state, reflection, h) == Some(humanoid::DEAD)).then_some(h)
}

// Writing false to all broken members stayed observable on the write. Only the
// detached head became collidable again by the following sample, while its
// Humanoid survived. Removing the Humanoid first let all the writes stand.
pub(in crate::world) fn restore_heads(engine: &Engine) {
    loop {
        let Some((h, head)) = engine.state.borrow_mut().humanoids.detached_heads.pop() else { return };
        if crate::loopback::is_copy(engine, h) { continue; }
        let reflection = &engine.reflection;
        let mut state = engine.state.borrow_mut();
        let Some(part) = state.dom.get(head) else { continue };
        if part.name.as_bytes() != b"Head" || part.parent.is_none()
            || state.dom.get(h).is_none_or(|human| human.parent != part.parent)
            || humanoid::state_now(&state, reflection, h) != Some(humanoid::DEAD) { continue; }
        if reflection.name_id("EvaluateStateMachine").is_some_and(|key| state.dom.boolean(h, key) == Some(false)) { continue; }
        let Some(root) = humanoid::root_part(&state, reflection, h) else { continue };
        let Some(collide) = reflection.name_id("CanCollide") else { continue };
        if state.dom.boolean(head, collide) == Some(false)
            && joints::root_part(&mut state, reflection, root) != joints::root_part(&mut state, reflection, head) {
            instance::raw_set(&mut state, reflection, &engine.hooks.borrow(), head, collide, Value::Bool(true));
        }
    }
}
