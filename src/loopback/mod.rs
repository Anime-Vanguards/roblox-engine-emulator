//! The loopback run context (`--run-context loopback`): a server and its client in one process, as one play session's two
//! sides. Two engines, two DataModels, two Luau VMs, one thread: each frame the server steps, then the client, with the
//! same `dt`. The client's DataModel is built by replication from the server's (replicate.rs): at the join a copy of the
//! replicated containers, then every change the server makes there, in one ordered stream with the remote traffic
//! (bridge.rs, remotes.rs, wire.rs). Nothing the client does to instances reaches the server.
//!
//! The link lives in the client engine ([`Engine::peer`]): a host that steps the client steps the pair, with no change
//! (`ree run` / `record`, rur's renders and sessions). Each side keeps its own rules: the server's are a server run's
//! (`RunContext::Server`, server.luau), the client's a client run's.
//!
//! Measured in a play session's two sides (Studio 0.747, a headless session of two processes, tools/parity/probes/loopback; docs/engine.md,
//! Log 2026-11-19): what one side sends during a frame reaches the other at the start of its next frame (an event echoed by
//! the other side comes back at the start of the sender's next frame), at the receive point, after the legacy wait()
//! resumptions and before PreAnimation ([`receive`], called by the scheduler).

pub mod bridge;
pub mod copier;
pub mod lazy;
pub mod remotes;
pub mod replicate;
pub mod wire;

use std::rc::Rc;

use mlua::prelude::*;

use crate::{Emulator, Engine, InstanceId, Options, RunContext, instance as core};

pub use bridge::Bridge;

/// A side of the pair.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Side {
    Server,
    Client,
}

impl Side {
    pub fn name(self) -> &'static str {
        match self {
            Side::Server => "server",
            Side::Client => "client",
        }
    }

    #[inline]
    pub fn index(self) -> usize {
        self as usize
    }

    #[inline]
    pub fn other(self) -> Side {
        match self {
            Side::Server => Side::Client,
            Side::Client => Side::Server,
        }
    }
}

/// What a linked engine holds ([`Engine::loopback`]): its side, the bridge, and the calls its scripts wait on.
pub struct Endpoint {
    pub side: Side,
    pub bridge: Rc<Bridge>,
    /// This side's remote state: its callers waiting for an answer, events waiting for a handler (remotes.rs)
    pub remotes: remotes::Remotes,
    /// The Studio-only instances this side made of the place's snapshot after the join (lazy.rs)
    pub lazy: std::cell::RefCell<lazy::Lazy>,
}

/// What the client engine holds ([`Engine::peer`]): the server it is linked to.
pub struct Link {
    pub server: Emulator,
    pub bridge: Rc<Bridge>,
}

/// How a loopback run is set up.
#[derive(Clone, Copy, Debug)]
pub struct Spec {
    /// Frames each way ([`Bridge::latency`]); 1 by default, the measured minimum
    pub latency: u32,
    /// A recording samples the server's world (`--record-side server`), not the client's
    pub record_server: bool,
}

impl Default for Spec {
    fn default() -> Self {
        Spec { latency: 1, record_server: false }
    }
}

/// The options of one side of a loopback run made from `options` (whose run context is [`RunContext::Loopback`]): the
/// server's without a local player, the client's with its player. Both keep the run's client profile: the client is the
/// profile's player, and the server answers for that player (its Player, policy, ownership, groups, data) by it.
pub fn side_options(options: &Options, side: Side) -> Options {
    let mut options = options.clone();
    match side {
        Side::Server => {
            options.run_context = RunContext::Server;
            options.local_player = false;
        }
        Side::Client => {
            options.run_context = RunContext::Client;
            options.local_player = true;
        }
    }
    options
}

impl Engine {
    /// The endpoint of a linked engine (either side of a loopback run)
    #[inline]
    pub fn loopback(&self) -> Option<Rc<Endpoint>> {
        self.loopback.borrow().clone()
    }

    /// A loopback run's server as the client engine holds it: its VM and engine (handles: nothing stays borrowed)
    pub fn peer_server(&self) -> Option<(Lua, Rc<Engine>)> {
        self.peer.borrow().as_ref().map(|link| ((*link.server.lua).clone(), link.server.engine.clone()))
    }

    /// [`Emulator::run`] on a loopback run's server, this engine its client
    pub fn run_on_server(&self, name: &str, source: &str) -> Result<crate::lua::globals::Call, String> {
        let peer = self.peer.borrow();
        peer.as_ref().ok_or("not a loopback client")?.server.run(name, source)
    }
}

/// A loopback pair: the server's engine made by `new_engine` with the project `spec` mounted, as a server run mounts it (its
/// module chunks interpreted, as `ree run` loads them), then the client's engine started (Engine.Start only: its DataModel
/// comes from the server at the join; its engine Luau interpreted too, which is not charged, so no output changes and
/// nothing is compiled to native code; its random seed the run's plus one), linked ([`link`]). `setup` runs on each engine
/// before it starts (a host's bundle source, animations, prefetched modules). Returns the client's Emulator, which holds
/// the server; [`join`] lets the player in.
pub fn start(new_engine: &dyn Fn(Options) -> Result<Rc<Engine>, String>, options: &Options, spec: &crate::mount::ProjectSpec, loopback: Spec, setup: &dyn Fn(&Rc<Engine>, Side)) -> Result<Emulator, String> {
    let server = start_server(new_engine, options, spec, &|engine| setup(engine, Side::Server))?;
    let client_engine = crate::timing::time("loopback: client engine", || new_engine(side_options(options, Side::Client)))?;
    crate::lua::modules::interpret_all_from_start(&client_engine);
    ready_client(&client_engine);
    setup(&client_engine, Side::Client);
    let client = crate::timing::time("loopback: client start", || Emulator::start(client_engine, &crate::mount::ProjectSpec::default()))?;
    link(server, &client.lua, &client.engine, loopback)?;
    Ok(client)
}

/// A loopback pair's server: its engine made by `new_engine` (the server's options of `options`), `setup` run on it, the
/// project `spec` mounted as a server run mounts it (its module chunks interpreted). A host that makes its own client
/// (rur's stories) starts this, makes its client from [`side_options`] with [`ready_client`], starts it with no project
/// (its DataModel comes at the join) and [`link`]s the two.
pub fn start_server(new_engine: &dyn Fn(Options) -> Result<Rc<Engine>, String>, options: &Options, spec: &crate::mount::ProjectSpec, setup: &dyn Fn(&Rc<Engine>)) -> Result<Emulator, String> {
    crate::lua::modules::warm_engine_luau(&options.repo, true, true);
    let place_roots = spec.place_roots();
    let prescan = crate::project::Prescan::start_early(&spec.roots, &place_roots);
    let server_engine = crate::timing::time("engine (reflection)", || new_engine(side_options(options, Side::Server)))?;
    crate::lua::modules::interpret_modules(&server_engine);
    setup(&server_engine);
    Emulator::start_with_prescan(server_engine, spec, prescan)
}

/// What a loopback client's engine takes before it starts: its own random sequence (the run's seed plus one)
pub fn ready_client(client: &Engine) {
    client.state.borrow_mut().sched.random_seed += 1.0;
}

/// Links a started server and a started client: each gets its endpoint and the remote methods of its side, the client
/// holds the server ([`Engine::peer`]), the server's output goes to the client's list with `side` (one list in program
/// order), and the server's player is made, waiting for the join ([`join`]).
pub fn link(server: Emulator, client_lua: &Lua, client: &Rc<Engine>, spec: Spec) -> Result<(), String> {
    let bridge = Rc::new(Bridge::new(spec.latency));
    bridge.record_server.set(spec.record_server);
    *bridge.client.borrow_mut() = Rc::downgrade(client);
    for (lua, engine, side) in [(&*server.lua, &server.engine, Side::Server), (client_lua, client, Side::Client)] {
        let endpoint = Rc::new(Endpoint { side, bridge: bridge.clone(), remotes: Default::default(), lazy: Default::default() });
        *engine.loopback.borrow_mut() = Some(endpoint);
        engine.state.borrow_mut().output.side = Some(side.name());
        remotes::install(lua, engine, side).map_err(|error| error.to_string())?;
    }
    server.engine.state.borrow_mut().output.forward = Some(crate::output::Forward(Rc::downgrade(client)));
    // (the order the join's copy lists each list in is the order its children came into the containers from now on)
    replicate::install_ranks(&server.engine, &bridge);
    // the server's player: made now (a harness's Context.SetJoinData may give it its join data), joined at the join; who it
    // is is the client profile's, as the client's own player
    let client_player = client.world().local_player.ok_or("the client has no local player")?;
    let server_player = {
        let engine = &server.engine;
        let reflection = &engine.reflection;
        let name = client.state.borrow().dom.at(client_player).name.clone();
        let mut state = engine.state.borrow_mut();
        let class = reflection.class_id("Player").ok_or("no Player class")?;
        let player = core::create_named_str(&mut state, reflection, class, name);
        crate::lua::globals::set_identity(&mut state, reflection, player, &engine.options.profile);
        // (the loopback player is no harness's fake one: it does not leave with the run's state)
        state.dom.pin(player);
        player
    };
    bridge.player.set(Some((server_player, client_player)));
    bridge.ids.borrow_mut().pair(server_player, client_player);
    // (the client's own player leaves as any player when the server's removal of it arrives: services/players.rs)
    crate::services::players::set_loopback_client(&mut client.state.borrow_mut());
    *client.peer.borrow_mut() = Some(Box::new(Link { server, bridge }));
    Ok(())
}

/// The player joins (before the client's harness starts, before frame 1 unless the server's harness held it): the
/// server's Player enters Players (its containers made and PlayerAdded fired there, as for any joining player of a
/// server), the client gets a copy of the server's replicated containers (replicate.rs), its local player takes
/// StarterPlayer's settings from that copy, and the server's changes replicate from now on.
pub fn join(client_lua: &Lua, client: &Rc<Engine>) -> Result<(), String> {
    let Some((server_lua, server)) = client.peer_server() else { return Err("not a loopback client".into()) };
    let endpoint = client.loopback().ok_or("not a loopback client")?;
    let bridge = endpoint.bridge.clone();
    if bridge.joined.get() {
        return Ok(());
    }
    let (server_player, client_player) = bridge.player.get().ok_or("no loopback player")?;
    let players = crate::services::get_service(&server, server.world().game, "Players").map_err(|_| "no Players")?;
    crate::lua::instance::set_parent(&server, server_player, Some(players)).map_err(|_| "the player cannot join".to_string())?;
    // (the containers a server makes for a joining player pair with the client's: by class, made where it has none)
    // (the join's copy is the client's boot: its scripts are the harness's to start, scripts.rs)
    let quiet = crate::scripts::Quiet::enter(&mut client.state.borrow_mut());
    let joined = replicate::join(&server_lua, &server, client_lua, client, &bridge, server_player, client_player);
    quiet.leave(&mut client.state.borrow_mut());
    joined?;
    // (a client has an empty ServerScriptService: measured, tools/parity/probes/loopback/replicated_services.luau)
    let _ = crate::services::get_service(client, client.world().game, "ServerScriptService");
    // (instance streaming is not emulated: the client gets the whole Workspace, said once)
    let streaming = server.reflection.name_id("StreamingEnabled").is_some_and(|name| server.state.borrow().dom.boolean(server.world().workspace, name) == Some(true));
    if streaming {
        client.missing(None, "Workspace", "StreamingEnabled (a loopback client gets the whole Workspace)");
    }
    crate::lua::globals::join_local_player(client);
    bridge.joined.set(true);
    let frames = server.state.borrow().sched.frame;
    bridge.joined_at.set(frames);
    Ok(())
}

/// The engine a loopback recording samples: the client's, or the server's (`--record-side server`); any other engine itself
pub fn recorded(engine: &Rc<Engine>) -> Rc<Engine> {
    match (engine.peer_server(), engine.loopback()) {
        (Some((_, server)), Some(endpoint)) if endpoint.bridge.record_server.get() => server,
        _ => engine.clone(),
    }
}

/// A loopback run with no harness starts each side from the place's own scripts, as a play session does (Roblox's
/// documentation of Script.RunContext and of the containers scripts run in; a session's own order is not measured: here,
/// GetDescendants' order). The server runs every enabled Script whose RunContext is Legacy under Workspace or
/// ServerScriptService, or Server anywhere but ServerStorage. The client copies StarterPlayerScripts' children into its
/// PlayerScripts, then runs every enabled LocalScript under ReplicatedFirst, its PlayerScripts, PlayerGui and Backpack,
/// and every enabled Script whose RunContext is Client outside ServerStorage and the Starter containers. Each starts once.
pub fn boot(lua: &Lua, engine: &Rc<Engine>, side: Side) -> Result<(), String> {
    if side == Side::Client {
        copy_player_scripts(engine);
    }
    for script in eligible(engine, side) {
        crate::scripts::start_now(lua, engine, script).map_err(|error| error.to_string())?;
    }
    // (from here on scripts that come to run start, and those that leave stop: scripts.rs)
    crate::scripts::open(&mut engine.state.borrow_mut());
    Ok(())
}

/// StarterPlayer.StarterPlayerScripts' children, copied into the local player's PlayerScripts as a joining client does
fn copy_player_scripts(engine: &Rc<Engine>) {
    let Some(player) = engine.world().local_player else { return };
    let game = engine.world().game;
    let Some(starter) = crate::services::find_service(engine, game, "StarterPlayer") else { return };
    let templates = crate::lua::instance::find_first_child(engine, starter, Some(b"StarterPlayerScripts"), false);
    let scripts = engine.reflection.class_id("PlayerScripts").and_then(|class| engine.state.borrow().dom.find_child_of_class(player, class));
    let (Some(templates), Some(scripts)) = (templates, scripts) else { return };
    crate::project::materialize_deep(engine, templates);
    let children = engine.state.borrow().dom.at(templates).children.to_vec();
    for child in children {
        if let Some(copy) = crate::lua::instance::clone(engine, child) {
            let _ = crate::lua::instance::set_parent(engine, copy, Some(scripts));
        }
    }
}

/// The scripts `side` starts, in GetDescendants' order
fn eligible(engine: &Rc<Engine>, side: Side) -> Vec<InstanceId> {
    let reflection = &engine.reflection;
    let world = engine.world();
    let class = |name: &str| reflection.class_id(name);
    let (Some(script), Some(local)) = (class("Script"), class("LocalScript")) else { return Vec::new() };
    let run_context = reflection.name_id("RunContext");
    let item = |name: &str| reflection.enum_item("RunContext", name);
    let (legacy, server_context, client_context) = (item("Legacy"), item("Server"), item("Client"));
    let enabled = reflection.name_id("Enabled");
    let disabled = reflection.name_id("Disabled");
    let service = |name: &str| crate::services::find_service(engine, world.game, name);
    let (server_scripts, server_storage, first) = (service("ServerScriptService"), service("ServerStorage"), service("ReplicatedFirst"));
    let templates: Vec<InstanceId> = ["StarterGui", "StarterPack", "StarterPlayer"].iter().filter_map(|name| service(name)).collect();
    let containers: Vec<InstanceId> = match world.local_player {
        Some(player) => engine.state.borrow().dom.at(player).children.to_vec(),
        None => Vec::new(),
    };
    let state = engine.state.borrow();
    let under = |id: InstanceId, ancestor: Option<InstanceId>| ancestor.is_some_and(|ancestor| state.dom.is_descendant_of(id, ancestor));
    let mut out = Vec::new();
    for id in state.dom.descendants(world.game) {
        let instance = state.dom.at(id);
        if instance.class != script && instance.class != local {
            continue;
        }
        let on = enabled.and_then(|name| state.dom.boolean(id, name)).unwrap_or(true) && !disabled.and_then(|name| state.dom.boolean(id, name)).unwrap_or(false);
        if !on {
            continue;
        }
        let context = run_context.and_then(|name| state.dom.raw_get(id, name)).and_then(crate::Value::as_enum);
        let template = templates.iter().any(|&starter| state.dom.is_descendant_of(id, starter));
        let runs = match side {
            Side::Server => {
                instance.class == script
                    && (((context.is_none() || context == legacy) && (under(id, Some(world.workspace)) || under(id, server_scripts)))
                        || (context.is_some() && context == server_context && !under(id, server_storage)))
            }
            Side::Client => {
                if instance.class == local {
                    under(id, first) || containers.iter().any(|&container| state.dom.is_descendant_of(id, container))
                } else {
                    context.is_some() && context == client_context && !template && !under(id, server_storage)
                }
            }
        };
        if runs {
            out.push(id);
        }
    }
    out
}

/// Whether `id` is a loopback run's client's copy of an instance of its server's (world/humanoid.rs: the server's to move).
pub(crate) fn is_copy(engine: &Engine, id: InstanceId) -> bool {
    let endpoint = engine.loopback.borrow();
    endpoint.as_ref().is_some_and(|endpoint| endpoint.side == Side::Client && endpoint.bridge.ids.borrow().to_server.get(id).is_some())
}

/// The player leaves (Context.Leave), at a frame boundary: it leaves the server's Players (PlayerRemoving there), the
/// client steps no more, and the calls waiting on the other side raise.
pub fn leave(client_engine: &Rc<Engine>) -> Result<(), String> {
    let Some((server_lua, server)) = client_engine.peer_server() else { return Ok(()) };
    let Some(endpoint) = client_engine.loopback() else { return Ok(()) };
    let bridge = &endpoint.bridge;
    if bridge.left.get() || !bridge.joined.get() {
        return Ok(());
    }
    bridge.left.set(true);
    // (a client its server cut off: its player is gone there already)
    if bridge.cut.get() {
        return Ok(());
    }
    if let Some((server_player, _)) = bridge.player.get() {
        // (the engine's own step, its character's removal with it: services/players.rs; no script pays for it)
        let muted = crate::scheduler::Muted::raise(&server.state.borrow().sched.muted);
        let _ = crate::lua::instance::set_parent(&server, server_player, None);
        drop(muted);
    }
    if let Some(server_end) = server.loopback() {
        remotes::player_left(&server_lua, &server, &server_end).map_err(|error| error.to_string())?;
    }
    Ok(())
}

/// One frame of the pair ([`crate::scheduler::step`] of a linked client): the server's frame, then the client's (once the
/// player joined and while it has not left), each followed by sealing what it sent. What the client sent between frames
/// (its harness's start) goes out first.
pub fn step_pair(lua: &Lua, client: &Rc<Engine>, duration: Option<f64>) -> LuaResult<()> {
    if client.peer.borrow().as_ref().is_some_and(|link| link.bridge.leave_asked.get() && !link.bridge.left.get()) {
        leave(client).map_err(LuaError::runtime)?;
    }
    // (the link borrowed, not cloned: an idle frame of the pair costs its two engines' frames and a few compares)
    let peer = client.peer.borrow();
    let Some(link) = peer.as_ref() else {
        drop(peer);
        return crate::scheduler::step_one(lua, client, duration);
    };
    let bridge = &link.bridge;
    bridge.seal(Side::Client);
    // (a frame of the pair lasts as long as the longer side's work)
    if bridge.joined.get() && !bridge.left.get() {
        crate::scheduler::share_frame(&link.server.engine, client, duration);
    }
    crate::scheduler::step_one(&link.server.lua, &link.server.engine, duration)?;
    replicate::flush(&link.server.engine, bridge);
    bridge.seal(Side::Server);
    // (the server took the player out in this frame: the client gets the frame, its own leave in it, then nothing more)
    if bridge.joined.get() && !bridge.left.get() && !bridge.cut.get() && player_gone(&link.server.engine, bridge) {
        cut(&link.server.lua, &link.server.engine)?;
    }
    if bridge.joined.get() && !bridge.left.get() {
        crate::scheduler::step_one(lua, client, duration)?;
        bridge.seal(Side::Client);
    }
    Ok(())
}

/// Whether the server's player of the pair has left Players (one parent compare a frame)
fn player_gone(server: &Engine, bridge: &Bridge) -> bool {
    let Some((player, _)) = bridge.player.get() else { return false };
    !crate::services::players::in_players(&server.state.borrow(), player)
}

/// The client is cut off from its server (measured in 0.747 play sessions of one server and four clients, each leaver's client
/// reporting what it saw): the server's calls waiting on the client raise as for a player that left; the client hears
/// nothing more and nothing it sends reaches the server (FireServer returns as ever, an InvokeServer waiting or made later never
/// returns); it keeps stepping, its scripts and frames running as a real client's go on at 60 Hz with no server, and its
/// output still goes to the run's, whose end is as ever (its length, `@done` from either side).
fn cut(server_lua: &Lua, server: &Rc<Engine>) -> LuaResult<()> {
    let Some(endpoint) = server.loopback() else { return Ok(()) };
    if endpoint.bridge.cut.get() {
        return Ok(());
    }
    endpoint.bridge.cut_off();
    remotes::player_left(server_lua, server, &endpoint)
}

/// A kicked player's connection closed (services/players.rs network_step, on the server): a loopback run's player is cut off at
/// once, so its client hears nothing the server sends from this frame on, its own leave a frame later included (measured: a
/// kicked client heard the server until the frame before its connection closed, then nothing)
pub(crate) fn connection_closed(lua: &Lua, server: &Rc<Engine>, player: InstanceId) -> LuaResult<()> {
    let ours = server.loopback().is_some_and(|endpoint| endpoint.bridge.player.get().is_some_and(|(id, _)| id == player));
    if ours { cut(lua, server) } else { Ok(()) }
}

/// The receive point of a linked engine's frame (scheduler.rs, a play frame's start: after the legacy wait() resumptions'
/// due times are taken and before them, ahead of PreAnimation): what the other side sealed for this frame applies, in
/// order. Changes and events queue deferred work, which runs at the legacy step's flush (after the resumed threads, as
/// measured); a RemoteFunction's callback and an answered call resume now. Nothing due: one compare.
pub(crate) fn receive(lua: &Lua, engine: &Rc<Engine>) -> LuaResult<()> {
    let messages = {
        let endpoint = engine.loopback.borrow();
        let Some(endpoint) = endpoint.as_ref() else { return Ok(()) };
        if endpoint.side == Side::Client && !endpoint.bridge.joined.get() {
            return Ok(());
        }
        endpoint.bridge.begin_frame(endpoint.side)
    };
    let Some(messages) = messages else { return Ok(()) };
    let Some(endpoint) = engine.loopback() else { return Ok(()) };
    apply(lua, engine, &endpoint, messages)
}

fn apply(lua: &Lua, engine: &Rc<Engine>, endpoint: &Rc<Endpoint>, messages: Vec<bridge::Msg>) -> LuaResult<()> {
    use bridge::Msg;
    for message in messages {
        match message {
            Msg::Event { remote, args } => remotes::deliver_event(lua, engine, endpoint, remote, args)?,
            Msg::Invoke { remote, call, args } => remotes::deliver_invoke(lua, engine, endpoint, remote, call, args)?,
            Msg::Return { call, result } => remotes::deliver_return(lua, engine, endpoint, call, result)?,
            change => replicate::apply(lua, engine, endpoint, change)?,
        }
    }
    Ok(())
}

/// Releases the Lua values a linked engine's endpoint holds (the threads waiting on a call), before its VM goes
/// ([`Emulator`]'s drop); the client's also releases the server's.
pub fn release(engine: &Engine) {
    if let Some(endpoint) = engine.loopback.borrow_mut().take() {
        endpoint.remotes.release();
    }
    if let Some(link) = engine.peer.borrow().as_ref() {
        release(&link.server.engine);
    }
}

/// The line a summary reports of a loopback run (`summary.loopback`): its latency, the frame the player joined at, the
/// messages each way and what replicated.
pub fn summary(engine: &Engine) -> Option<serde_json::Value> {
    let endpoint = engine.loopback()?;
    let bridge = &endpoint.bridge;
    let stats = *bridge.stats.borrow();
    Some(serde_json::json!({
        "latency": bridge.latency,
        "joinedAt": bridge.joined_at.get(),
        "toClient": { "messages": stats.messages[Side::Server.index()] },
        "toServer": { "messages": stats.messages[Side::Client.index()] },
        "replicated": { "created": stats.created, "writes": stats.writes },
    }))
}

/// A client's name for the server's instance `id`, or the server's for the client's (tests, the recorder's side choice)
pub fn counterpart(engine: &Engine, id: InstanceId) -> Option<InstanceId> {
    let endpoint = engine.loopback()?;
    let ids = endpoint.bridge.ids.borrow();
    ids.map(endpoint.side.other(), id)
}
