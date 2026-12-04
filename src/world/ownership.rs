//! Network authority for physics-enabled loopback sessions. Each sender names the assembly
//! root in its own DataModel. An ownership change invalidates in-flight motion from the previous grant.
use glam::{Affine3A, Vec3};
use rustc_hash::{FxHashMap, FxHashSet};

use super::{frame, gravity, joints};
use crate::{
    Engine, InstanceId, State,
    loopback::{Bridge, Side, bridge::Msg},
};

#[derive(Default)]
pub struct Ownership {
    manual: FxHashMap<InstanceId, Option<InstanceId>>,
    characters: FxHashMap<InstanceId, InstanceId>,
    grants: FxHashMap<InstanceId, Grant>,
    desired: FxHashMap<InstanceId, InstanceId>,
    next: u64,
    // Client-side grants arrive in the server's id space, possibly before the assembly's tree.
    incoming: FxHashMap<InstanceId, u64>,
    local: FxHashMap<InstanceId, u64>,
    pub(crate) client: Option<std::rc::Weak<Bridge>>,
    pub(crate) writing_replica_property: bool,
    pub(crate) from_player: Option<InstanceId>,
    // Properties supplied by an owner this frame. Keep the final writer when the server also writes one.
    pub(crate) owner_writes: FxHashMap<(InstanceId, crate::NameId), (Option<InstanceId>, bool)>,
    corrections: FxHashSet<InstanceId>,
    transient_velocity: FxHashMap<InstanceId, (Vec3, Vec3)>,
    last: FxHashMap<InstanceId, Motion>,
}

#[derive(Clone, Copy, PartialEq, Eq)]
struct Grant {
    player: InstanceId,
    serial: u64,
}

#[derive(Clone, Copy, PartialEq)]
pub struct Motion {
    frame: Affine3A,
    linear: Vec3,
    angular: Vec3,
    state: Option<u8>,
}

#[derive(Clone)]
pub enum Packet {
    Grant { root: InstanceId, serial: Option<u64>, motion: Option<Motion> },
    Pose { root: InstanceId, serial: u64, motion: Motion },
    Walk { humanoid: InstanceId, direction: Vec3, strength: f32 },
}

impl Ownership {
    pub(super) fn owner(&self, root: InstanceId) -> Option<InstanceId> {
        self.manual.get(&root).copied().unwrap_or_else(|| self.characters.get(&root).copied())
    }

    pub(super) fn automatic(&self, root: InstanceId) -> bool {
        !self.manual.contains_key(&root)
    }

    pub(super) fn set(&mut self, root: InstanceId, mode: Option<Option<InstanceId>>) {
        if let Some(owner) = mode {
            self.manual.insert(root, owner);
        } else {
            self.manual.remove(&root);
        }
    }

    pub(super) fn forget(&mut self, id: InstanceId) {
        self.manual.remove(&id);
        self.transient_velocity.remove(&id);
        self.last.remove(&id);
        self.local.remove(&id);
        self.corrections.remove(&id);
    }

    // A client write to another owner's assembly reads back inline. Restore the last authoritative
    // velocity before physics, or accept a newer server value if it arrives first.
    pub(super) fn velocity_written(&mut self, root: InstanceId, before: (Vec3, Vec3)) {
        let Some(link) = self.client.as_ref().and_then(std::rc::Weak::upgrade) else { return };
        if self.writing_replica_property {
            self.transient_velocity.remove(&root);
        } else if !self.local.contains_key(&root) && link.ids.borrow().to_server.get(root).is_some() {
            self.transient_velocity.entry(root).or_insert(before);
        }
    }

    pub(crate) fn server_write(state: &mut State, reflection: &crate::Reflection, id: InstanceId, name: crate::NameId) {
        if state.ownership.grants.is_empty() || state.quiet_write || state.ownership.from_player.is_some() { return; }
        if matches!(reflection.name(name), "CFrame" | "Velocity" | "RotVelocity" | "AssemblyLinearVelocity" | "AssemblyAngularVelocity") {
            let root = joints::grid_root(state, reflection, id);
            if state.ownership.grants.contains_key(&root) { state.ownership.corrections.insert(root); }
        }
    }
}

fn character(state: &State, engine: &Engine, player: InstanceId) -> Option<InstanceId> {
    state.dom.get(player)?.stored(engine.reflection.name_id("Character")?)?.as_instance()
}

fn humanoid(state: &State, engine: &Engine, model: InstanceId) -> Option<InstanceId> {
    state.dom.find_child_of_class(model, engine.reflection.class_id("Humanoid")?)
}

fn character_body(state: &mut State, engine: &Engine, player: InstanceId) -> Option<(InstanceId, InstanceId)> {
    let model = character(state, engine, player)?;
    let h = humanoid(state, engine, model)?;
    let part = super::humanoid::root_part(state, &engine.reflection, h)?;
    if !state.dom.is_descendant_of(part, engine.world().workspace) { return None; }
    Some((h, joints::grid_root(state, &engine.reflection, part)))
}

fn snapshot(state: &State, engine: &Engine, root: InstanceId, h: Option<InstanceId>) -> Option<Motion> {
    let obj = state.dom.get(root)?;
    let named = |name| engine.reflection.name_id(name).and_then(|n| obj.stored(n));
    Some(Motion {
        frame: frame::affine_of(named("CFrame")),
        linear: named("AssemblyLinearVelocity").and_then(frame::vector_of).unwrap_or(Vec3::ZERO),
        angular: named("AssemblyAngularVelocity").and_then(frame::vector_of).unwrap_or(Vec3::ZERO),
        state: h.and_then(|id| super::humanoid::state_now(state, &engine.reflection, id)),
    })
}

fn notify(state: &mut State, root: InstanceId) {
    if let Some(scene) = &mut state.physics {
        scene.ownership_changed(root);
    }
}

pub(super) fn remote(engine: &Engine, state: &State, root: InstanceId) -> bool {
    if engine.options.server() {
        return state.ownership.grants.contains_key(&root);
    }
    !state.ownership.local.contains_key(&root) && crate::loopback::is_copy(engine, root)
}

fn send(bridge: &Bridge, from: Side, packet: Packet) {
    bridge.send(from, Msg::Physics(Box::new(packet)));
}

fn connected_player(bridge: &Bridge) -> Option<InstanceId> {
    if bridge.joined.get() && !bridge.left.get() && !bridge.cut.get() {
        bridge.player.get().map(|(player, _)| player)
    } else {
        None
    }
}

pub(crate) fn update(engine: &Engine) {
    let Some(endpoint) = engine.loopback() else { return };
    let mut state = engine.state.borrow_mut();
    if endpoint.side == Side::Client {
        let ids = endpoint.bridge.ids.borrow();
        if state.ownership.incoming.len() == state.ownership.local.len()
            && state
                .ownership
                .incoming
                .iter()
                .all(|(root, serial)| ids.to_client.get(*root).is_some_and(|id| state.ownership.local.get(&id) == Some(serial)))
        {
            return;
        }
        let wanted = state
            .ownership
            .incoming
            .iter()
            .filter_map(|(&root, &serial)| Some((ids.to_client.get(root)?, serial)))
            .collect::<FxHashMap<_, _>>();
        if wanted != state.ownership.local {
            let previous = std::mem::replace(&mut state.ownership.local, wanted);
            let changed: Vec<_> = previous
                .keys()
                .chain(state.ownership.local.keys())
                .copied()
                .filter(|root| previous.get(root) != state.ownership.local.get(root))
                .collect();
            for root in changed {
                state.ownership.last.remove(&root);
                notify(&mut state, root);
            }
        }
        return;
    }
    let links = endpoint.links.borrow();
    state.ownership.characters.clear();
    for player in links.iter().filter_map(|b| connected_player(b)) {
        if let Some((_, root)) = character_body(&mut state, engine, player)
            && !joints::is_anchored(&state, root) {
            state.ownership.characters.insert(root, player);
        }
    }
    let mut wanted = std::mem::take(&mut state.ownership.desired);
    wanted.clear();
    wanted.extend(&state.ownership.characters);
    for (&root, &owner) in &state.ownership.manual {
        if let Some(player) = owner {
            wanted.insert(root, player);
        } else {
            wanted.remove(&root);
        }
    }
    wanted.retain(|root, player| {
        state.dom.get(*root).is_some()
            && state.dom.is_descendant_of(*root, engine.world().workspace)
            && !joints::is_anchored(&state, *root)
            && links.iter().any(|b| connected_player(b) == Some(*player))
    });
    let mut grants = std::mem::take(&mut state.ownership.grants);
    grants.retain(|&root, grant| {
        if wanted.get(&root) == Some(&grant.player) {
            return true;
        }
        if let Some(link) = links.iter().find(|b| connected_player(b) == Some(grant.player)) {
            send(link, Side::Server, Packet::Grant { root, serial: None, motion: snapshot(&state, engine, root, None) });
        }
        notify(&mut state, root);
        false
    });
    for (&root, &player) in &wanted {
        if grants.contains_key(&root) && !state.ownership.corrections.contains(&root) {
            continue;
        }
        state.ownership.next += 1;
        let serial = state.ownership.next;
        grants.insert(root, Grant { player, serial });
        let link = links.iter().find(|b| connected_player(b) == Some(player)).expect("connected owner");
        send(link, Side::Server, Packet::Grant { root, serial: Some(serial), motion: snapshot(&state, engine, root, None) });
        notify(&mut state, root);
    }
    state.ownership.corrections.clear();
    state.ownership.grants = grants;
    state.ownership.desired = wanted;
}

pub(super) fn restore_velocities(state: &mut State, reflection: &crate::Reflection) {
    if state.ownership.transient_velocity.is_empty() {
        return;
    }
    let mut pending = std::mem::take(&mut state.ownership.transient_velocity);
    for (root, (linear, spin)) in pending.drain() {
        if state.dom.get(root).is_some() {
            gravity::restore_replica_velocity(state, reflection, root, linear, spin);
        }
    }
    state.ownership.transient_velocity = pending;
}

pub(crate) fn finish_step(engine: &Engine) {
    let Some(endpoint) = engine.loopback() else { return };
    if endpoint.side != Side::Client {
        return;
    }
    let mut state = engine.state.borrow_mut();
    if state.ownership.local.is_empty() { return; }
    let player_body = engine.world().local_player.and_then(|p| character_body(&mut state, engine, p));
    let roots = std::mem::take(&mut state.ownership.local);
    for (&root, &serial) in &roots {
        if state.dom.get(root).is_none() || !state.dom.is_descendant_of(root, engine.world().workspace) || joints::is_anchored(&state, root) {
            continue;
        }
        let h = player_body.filter(|&(_, body)| body == root).map(|(h, _)| h);
        let Some(current) = snapshot(&state, engine, root, h) else { continue };
        if state.ownership.last.get(&root) != Some(&current) {
            send(&endpoint.bridge, Side::Client, Packet::Pose { root, serial, motion: current });
            state.ownership.last.insert(root, current);
        }
    }
    state.ownership.local = roots;
}

pub(super) fn walk(engine: &Engine, state: &State, id: InstanceId, direction: Vec3, strength: f32) {
    let Some(endpoint) = engine.loopback() else { return };
    if endpoint.side != Side::Client {
        return;
    }
    let Some(player) = engine.world().local_player else { return };
    if character(state, engine, player).and_then(|m| humanoid(state, engine, m)) == Some(id) {
        send(&endpoint.bridge, Side::Client, Packet::Walk { humanoid: id, direction, strength });
    }
}

pub(crate) fn receive(engine: &Engine, bridge: &Bridge, side: Side, msg: &Packet) {
    if !engine.options.physics || bridge.cut.get() || bridge.left.get() {
        return;
    }
    let mut state = engine.state.borrow_mut();
    if let Packet::Grant { root, serial, motion } = *msg {
        if side == Side::Client {
            if let Some(serial) = serial {
                state.ownership.incoming.insert(root, serial);
            } else {
                state.ownership.incoming.remove(&root);
            }
            if let Some(copy) = bridge.ids.borrow().to_client.get(root).filter(|&p| state.dom.get(p).is_some()) {
                state.ownership.last.remove(&copy);
                state.ownership.transient_velocity.remove(&copy);
                if let Some(serial) = serial {
                    state.ownership.local.insert(copy, serial);
                } else {
                    state.ownership.local.remove(&copy);
                }
                if let Some(m) = motion {
                    gravity::receive_motion(engine, &mut state, copy, m.frame, m.linear, m.angular);
                }
                notify(&mut state, copy);
            }
        }
        return;
    }
    if side != Side::Server {
        return;
    }
    let Some((player, _)) = bridge.player.get() else { return };
    let ids = bridge.ids.borrow();
    match *msg {
        Packet::Pose { root, serial, motion } => {
            let Some(root) = ids.to_server.get(root) else { return };
            if state.ownership.grants.get(&root) != Some(&Grant { player, serial })
                || state.ownership.corrections.contains(&root)
                || state.ownership.owner(root) != Some(player)
                || state.dom.get(root).is_none()
                || !state.dom.is_descendant_of(root, engine.world().workspace)
                || joints::root_part(&mut state, &engine.reflection, root) != Some(root)
                || joints::is_anchored(&state, root)
                || !motion.frame.is_finite()
                || !motion.linear.is_finite()
                || !motion.angular.is_finite()
            {
                return;
            }
            state.ownership.from_player = Some(player);
            gravity::receive_motion(engine, &mut state, root, motion.frame, motion.linear, motion.angular);
            state.ownership.from_player = None;
            if let Some(to) = motion.state
                && let Some((h, body)) = character_body(&mut state, engine, player)
                && body == root {
                super::humanoid::receive_state(engine, &mut state, h, to);
            }
        }
        Packet::Walk { humanoid: id, direction, strength } => {
            let Some(h) = ids.to_server.get(id) else { return };
            if character(&state, engine, player).and_then(|m| humanoid(&state, engine, m)) == Some(h)
                && direction.is_finite()
                && strength.is_finite()
            {
                state.ownership.from_player = Some(player);
                super::humanoid::receive_walk(engine, &mut state, h, direction, strength);
                state.ownership.from_player = None;
            }
        }
        Packet::Grant { .. } => {}
    }
}
