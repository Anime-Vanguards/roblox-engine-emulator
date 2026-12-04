//! What a physics-enabled loopback client sends its server about its own character: the movement command a
//! `Humanoid:Move` or `Player:Move` gives the local character's Humanoid. In three playing Studio 0.749 captures
//! (`loopback/player_move`, `measure-humanoid/player-owned-input-channels`), both methods called on a client drove
//! the server's Humanoid of that character to 16 studs/s while the server owned its root. The server walks the
//! character and its motion replicates back. The server keeps which player wrote each property this frame so the
//! echo of a client's own command does not go back to that client (it would undo a newer command in flight).
use glam::Vec3;
use rustc_hash::FxHashMap;

use crate::{
    Engine, InstanceId, State,
    loopback::{Bridge, Side, bridge::Msg},
};

#[derive(Default)]
pub struct Ownership {
    /// The player whose packet the server is applying now
    pub(crate) from_player: Option<InstanceId>,
    /// Properties a player's packet wrote this frame, with whether the write was quiet. A later server write of the
    /// same property clears the author, so the server's own value replicates to everyone.
    pub(crate) owner_writes: FxHashMap<(InstanceId, crate::NameId), (Option<InstanceId>, bool)>,
}

#[derive(Clone)]
pub enum Packet {
    /// A client's movement command for its own character's Humanoid, in the client's ids
    Walk { humanoid: InstanceId, direction: Vec3, strength: f32 },
}

fn character(state: &State, engine: &Engine, player: InstanceId) -> Option<InstanceId> {
    state.dom.get(player)?.stored(engine.reflection.name_id("Character")?)?.as_instance()
}

fn humanoid(state: &State, engine: &Engine, model: InstanceId) -> Option<InstanceId> {
    state.dom.find_child_of_class(model, engine.reflection.class_id("Humanoid")?)
}

/// On a client: forwards a movement command given to the local character's Humanoid to the server.
pub(super) fn walk(engine: &Engine, state: &State, id: InstanceId, direction: Vec3, strength: f32) {
    let Some(endpoint) = engine.loopback() else { return };
    if endpoint.side != Side::Client {
        return;
    }
    let Some(player) = engine.world().local_player else { return };
    if character(state, engine, player).and_then(|m| humanoid(state, engine, m)) == Some(id) {
        endpoint.bridge.send(Side::Client, Msg::Physics(Box::new(Packet::Walk { humanoid: id, direction, strength })));
    }
}

/// On a server: applies a client's packet to that client's own character only.
pub(crate) fn receive(engine: &Engine, bridge: &Bridge, side: Side, packet: &Packet) {
    if !engine.options.physics || side != Side::Server || bridge.cut.get() || bridge.left.get() {
        return;
    }
    let Some((player, _)) = bridge.player.get() else { return };
    let Packet::Walk { humanoid: id, direction, strength } = *packet;
    let Some(h) = bridge.ids.borrow().to_server.get(id) else { return };
    let mut state = engine.state.borrow_mut();
    if character(&state, engine, player).and_then(|m| humanoid(&state, engine, m)) == Some(h)
        && direction.is_finite()
        && strength.is_finite()
    {
        state.ownership.from_player = Some(player);
        super::humanoid::receive_walk(engine, &mut state, h, direction, strength);
        state.ownership.from_player = None;
    }
}
