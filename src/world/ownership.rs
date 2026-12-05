//! Network authority for physics-enabled loopback sessions. Each sender names the assembly
//! root in its own DataModel. An ownership change invalidates in-flight motion from the previous grant.
//!
//! A side starts simulating a body at once and stops at the end of its frame (Studio 0.749,
//! loopback-ownership/auto-reassign-timing and awake-count-owners, 2 takes each): the server steps a body it gives to a
//! player in that frame and grants it at the frame's end ([`end_frame`]), in that frame's messages, and a client steps a
//! body the server takes back through the frame the revocation reaches it. Taking a body applies at once on both sides.
//! SetNetworkOwnershipAuto keeps the body's owner until the frame's end, where automatic ownership takes over.
//!
//! A new owner goes on from its own view of the body, and a former one keeps its own last state until the new owner's
//! poses reach it (Studio 0.749 loopback-ownership/remote-view-lag, 6 takes): a grant carries no motion, and a client
//! takes neither the server's stepped pose nor its velocity writes for a body it simulates ([`keeps_own_motion`]). A body
//! handed over at rest in the client's view stays at rest there. Only a CFrame the server writes (a teleport) reaches the
//! owner, with a fresh grant that carries it.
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
    // Bodies given back to automatic ownership this frame, with the owner they keep until the frame's end.
    held: FxHashMap<InstanceId, Option<InstanceId>>,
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
    // Server: a player gets a body the server still steps this frame at the frame's end.
    deferred: bool,
    // Client: revocations that apply at the end of the frame they arrived in (the server's id, the copy's).
    releasing: Vec<(InstanceId, Option<InstanceId>)>,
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
    // (automatic ownership reads the grant: a body the server still steps reads the server until the frame's end)
    pub(super) fn owner(&self, root: InstanceId) -> Option<InstanceId> {
        self.manual.get(&root).or_else(|| self.held.get(&root)).copied().unwrap_or_else(|| self.grants.get(&root).map(|grant| grant.player))
    }

    pub(super) fn automatic(&self, root: InstanceId) -> bool {
        !self.manual.contains_key(&root)
    }

    /// `simulated`: physics runs, so automatic ownership takes over at the frame's end ([`end_frame`]).
    pub(super) fn set(&mut self, root: InstanceId, mode: Option<Option<InstanceId>>, simulated: bool) {
        if let Some(owner) = mode {
            self.held.remove(&root);
            self.manual.insert(root, owner);
        } else if let Some(owner) = self.manual.remove(&root)
            && simulated {
            self.held.entry(root).or_insert(owner);
        }
    }

    pub(super) fn forget(&mut self, id: InstanceId) {
        self.manual.remove(&id);
        self.held.remove(&id);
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
        // (a velocity the server writes never reaches the owner: only a teleport is corrected)
        if reflection.name(name) == "CFrame" {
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
    assign(engine, false);
}

/// The end of a side's frame, after its Heartbeat and before its messages go out ([`crate::scheduler::step_one`]): automatic
/// ownership takes over the bodies given back to it, the server grants the bodies it stepped this frame for a player, a
/// client lets go of the bodies the server took back.
pub(crate) fn end_frame(engine: &Engine) {
    if !engine.options.physics {
        return;
    }
    {
        let mut state = engine.state.borrow_mut();
        let ownership = &mut state.ownership;
        if !ownership.deferred && ownership.held.is_empty() && ownership.releasing.is_empty() {
            return;
        }
        ownership.held.clear();
    }
    let Some(endpoint) = engine.loopback() else { return };
    if endpoint.side != Side::Client {
        assign(engine, true);
        return;
    }
    // (the former owner keeps its own last state: the server's poses take over from the next frame)
    let mut state = engine.state.borrow_mut();
    let releasing = std::mem::take(&mut state.ownership.releasing);
    let ids = endpoint.bridge.ids.borrow();
    for (root, _) in releasing {
        state.ownership.incoming.remove(&root);
        if let Some(copy) = ids.to_client.get(root).filter(|&p| state.dom.get(p).is_some()) {
            state.ownership.last.remove(&copy);
            state.ownership.transient_velocity.remove(&copy);
            state.ownership.local.remove(&copy);
            notify(&mut state, copy);
        }
    }
}

/// Client: whether a replicated write of `name` on `part` leaves the body alone because this client simulates it (not one it
/// is letting go of this frame): the server's stepped pose (a quiet write) and any velocity the server writes. A CFrame a
/// script writes (a teleport) still applies.
pub(crate) fn keeps_own_motion(state: &mut State, reflection: &crate::Reflection, part: InstanceId, name: crate::NameId, quiet: bool) -> bool {
    if state.ownership.local.is_empty() {
        return false;
    }
    match reflection.name(name) {
        "Velocity" | "RotVelocity" | "AssemblyLinearVelocity" | "AssemblyAngularVelocity" => {}
        "CFrame" if quiet => {}
        _ => return false,
    }
    let root = joints::grid_root(state, reflection, part);
    state.ownership.local.contains_key(&root) && !state.ownership.releasing.iter().any(|&(_, copy)| copy == Some(root))
}

fn assign(engine: &Engine, frame_end: bool) {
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
    for (&root, &owner) in state.ownership.manual.iter().chain(&state.ownership.held) {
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
    let mut moved = Vec::new();
    grants.retain(|&root, grant| {
        if wanted.get(&root) == Some(&grant.player) {
            return true;
        }
        if let Some(link) = links.iter().find(|b| connected_player(b) == Some(grant.player)) {
            send(link, Side::Server, Packet::Grant { root, serial: None, motion: None });
        }
        notify(&mut state, root);
        moved.push(root);
        false
    });
    state.ownership.deferred = false;
    for (&root, &player) in &wanted {
        if grants.contains_key(&root) && !state.ownership.corrections.contains(&root) {
            continue;
        }
        // (a body the server steps goes to its player at the frame's end; one passing between players goes at once, and
        // so does one the server has not stepped yet: Studio 0.749 never counts a part or character given away as it
        // is made in the server's awake parts, awake-count-owners and awake-count-characters)
        if !frame_end && !grants.contains_key(&root) && !moved.contains(&root)
            && state.physics.as_ref().is_some_and(|scene| scene.stepped(root)) {
            state.ownership.deferred = true;
            continue;
        }
        // (a new owner goes on from its own view; a teleport the server wrote goes with the fresh grant)
        let motion = if grants.contains_key(&root) { snapshot(&state, engine, root, None) } else { None };
        state.ownership.next += 1;
        let serial = state.ownership.next;
        grants.insert(root, Grant { player, serial });
        let link = links.iter().find(|b| connected_player(b) == Some(player)).expect("connected owner");
        send(link, Side::Server, Packet::Grant { root, serial: Some(serial), motion });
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
            // (a revocation waits for the frame's end: the client still steps the body in this frame)
            let Some(serial) = serial else {
                let copy = bridge.ids.borrow().to_client.get(root);
                state.ownership.releasing.push((root, copy));
                return;
            };
            state.ownership.releasing.retain(|&(released, _)| released != root);
            state.ownership.incoming.insert(root, serial);
            if let Some(copy) = bridge.ids.borrow().to_client.get(root).filter(|&p| state.dom.get(p).is_some()) {
                state.ownership.last.remove(&copy);
                state.ownership.transient_velocity.remove(&copy);
                state.ownership.local.insert(copy, serial);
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
