//! Sounds: their asset's length and their playback on ree's clock, one [`Playback`] per Sound that anything asked of (the one owner
//! of a Sound's transport: methods, property writes, the step's natural ends and loops, a loopback client's replicated changes).
//! Measured in roblox-sim's 0.747.0.7471481 playing client and server (headless, native audio; own Ogg Vorbis tones served as
//! `rbxasset://` files, script identity 2, Workspace.SignalBehavior Deferred, each case captured twice; docs/engine.md, Log
//! 2026-11-29, "Sounds"); a client and a server alike unless said:
//!
//! - **Loading.** A Sound loads its SoundId while it is in the DataModel (under the Workspace, a service, a part; not in a parentless
//!   tree): IsLoaded true, TimeLength the asset's length ([`crate::sound_length`]), Changed for IsLoaded then TimeLength, then
//!   Loaded(SoundId). Here a load completes at the frame's sound step after the Sound came into the DataModel or took its id.
//!   Leaving the DataModel unloads it (IsLoaded false, TimeLength 0, Changed for IsLoaded only); coming back, or a new SoundId, loads
//!   it again and fires Loaded again. An id that does not load says "Failed to load sound <id>: <why>" (an error line, once an id
//!   here) and stays unloaded, TimeLength 0 (its Changed fires all the same). An empty SoundId loads nothing and says nothing.
//! - **Transport.** Playing is the request; IsPlaying (isPlaying) reads it and IsPaused its opposite, unloaded or not, without
//!   Changed of their own. `Play()` fires Played(SoundId) unless it was playing (a playing Sound restarts without it), moves
//!   TimePosition to where it starts and sets Playing. `Pause()` of a playing Sound fires Paused and clears Playing, the playhead
//!   held; `Resume()` of one that is not playing fires Resumed and sets Playing, from the playhead (from rest too). `Stop()` of a
//!   playing Sound fires Stopped, clears Playing and moves TimePosition to 0; of one that is not playing (paused included) it does
//!   nothing. Writing Playing is Resume or Pause without the event. Each method's event fires before its property changes.
//! - **Where Play starts**: at the last TimePosition a script wrote (0 at first and after a Stop), held to the playback region. So
//!   a Pause and a Play start over, while a TimePosition written at rest is where Play begins.
//! - **The playhead** advances by the game time × PlaybackSpeed while the Sound plays and is loaded (an unloaded one that plays
//!   holds still: no end, no Ended). A read of a playing Sound's TimePosition is whole milliseconds (`round(t × 1000) / 1000`, as
//!   a client's audio position reads); a paused one holds the read it had. TimePosition moved by playback fires no Changed; one moved
//!   by a write, Play or Stop does. A written TimePosition reads as written (beyond the end, negative too; NaN changes nothing);
//!   while playing, past the end it ends the Sound at the next step and before the playback region it plays from the region's start.
//!   PlaybackSpeed is held to 0..20 (float32; NaN changes nothing); 0 holds the playhead with the Sound still playing.
//! - **Natural end and loops** (the sound step: at a frame's start, before PreAnimation; a client's after its PreRender handlers).
//!   Not looped, a playhead at the end clears Playing and moves TimePosition to 0 without Changed, then fires Ended(SoundId) once.
//!   Looped, it goes round to the loop's start, the time past the end kept, and fires DidLoop(SoundId, loops since Play), once a
//!   step however many times it went round.
//! - **Regions.** With PlaybackRegionsEnabled, PlaybackRegion (when its Max is above its Min) is the part played, held to the
//!   sound, and LoopRegion within it the part looped. TimeLength stays the whole asset's.
//! - **PlayLocalSound** on a client plays a copy nothing reads: the Sound's properties and events stay as they were. A server
//!   raises "SoundService:PlayLocalSound only works on a client." (lua/sides.rs).
//! - **Loopback.** A server's Played, Paused, Resumed and Stopped reach its client in their place among the frame's changes, and
//!   the client fires them; its copy plays, ends and loops on the client's own clock from the replicated Playing, TimePosition and
//!   the rest.
//!
//! Not modelled: where in the frame a client's mixer moves the playhead (a 1024-sample block of its 48 kHz output, 21.33 ms of real
//! time, whenever it falls), PlayOnRemove's copy (nothing a script reads), roll-off, SoundGroups, PlaybackLoudness (a playing Sound's read reports itself, Output `missing`), and a mounted
//! Sound whose Playing is set before any script touches it (it starts when something asks of it).

use std::rc::Rc;

use mlua::prelude::*;
use rustc_hash::{FxHashMap, FxHashSet};

use crate::{
    ClassId, Engine, InstanceId, NameId, Reflection, State, instance as core,
    lua::{Args, none},
    services::{getter, method},
    value::{Str, Value},
};

#[cfg(test)]
#[path = "sound_tests.rs"]
mod tests;

/// What the rules read, interned once.
pub struct Names {
    pub sound: ClassId,
    pub sound_id: NameId,
    pub playing: NameId,
    pub time_position: NameId,
    pub playback_speed: NameId,
    pub looped: NameId,
    pub regions_enabled: NameId,
    pub playback_region: NameId,
    pub loop_region: NameId,
    pub is_loaded: NameId,
    pub time_length: NameId,
    pub played: NameId,
    pub paused: NameId,
    pub resumed: NameId,
    pub stopped: NameId,
    pub ended: NameId,
    pub loaded: NameId,
    pub did_loop: NameId,
}

impl Names {
    fn new(reflection: &Reflection) -> Option<Names> {
        let name = |text: &str| reflection.name_id(text);
        Some(Names {
            sound: reflection.class_id("Sound")?,
            sound_id: name("SoundId")?,
            playing: name("Playing")?,
            time_position: name("TimePosition")?,
            playback_speed: name("PlaybackSpeed")?,
            looped: name("Looped")?,
            regions_enabled: name("PlaybackRegionsEnabled")?,
            playback_region: name("PlaybackRegion")?,
            loop_region: name("LoopRegion")?,
            is_loaded: name("IsLoaded")?,
            time_length: name("TimeLength")?,
            played: name("Played")?,
            paused: name("Paused")?,
            resumed: name("Resumed")?,
            stopped: name("Stopped")?,
            ended: name("Ended")?,
            loaded: name("Loaded")?,
            did_loop: name("DidLoop")?,
        })
    }
}

/// Where a Sound's asset is.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Load {
    /// No SoundId
    None,
    /// An id that did not load: tried again for a new id, or when the Sound comes back into the DataModel
    Failed,
    /// A SoundId, outside the DataModel: it loads when it comes in
    Waiting,
    /// In the DataModel: loads at the next sound step
    Due,
    /// Loaded: its length in seconds
    Loaded(f64),
}

/// One Sound's state.
#[derive(Clone, Copy, Debug)]
pub struct Playback {
    pub load: Load,
    /// The playhead (source seconds) at engine time `at`, moving at `speed` while it advances ([`Playback::advancing`])
    pub position: f64,
    pub at: f64,
    pub speed: f64,
    /// Whether the playhead moves: Playing, loaded and in the DataModel
    pub advancing: bool,
    /// Where Play starts: the last TimePosition written (0 at first and after a Stop)
    pub start: f64,
    /// DidLoop's count since the last Play
    pub loops: u32,
    /// Listed for the step ([`Sounds::stepped`])
    listed: bool,
}

impl Default for Playback {
    fn default() -> Self {
        Playback { load: Load::None, position: 0.0, at: 0.0, speed: 1.0, advancing: false, start: 0.0, loops: 0, listed: false }
    }
}

impl Playback {
    /// The playhead at engine time `now` (unrounded).
    pub fn position_at(&self, now: f64) -> f64 {
        if self.advancing { self.position + (now - self.at) * self.speed } else { self.position }
    }
}

/// The engine's Sounds (State.sounds).
#[derive(Default)]
pub struct Sounds {
    names: Option<Rc<Names>>,
    pub kept: FxHashMap<InstanceId, Playback>,
    /// Those the step looks at: a load due or waiting, or playing and loaded
    stepped: Vec<InstanceId>,
    /// A transport change of this module's own is being stored: the property hook leaves it alone
    writing: bool,
    /// Each SoundId's length or why it has none, read once an engine ([`length_of`])
    lengths: FxHashMap<Str, Result<f64, String>>,
    /// The ids whose failure was said
    warned: FxHashSet<Str>,
}

/// A client's TimePosition read of a playing Sound: whole milliseconds.
pub fn whole_ms(seconds: f64) -> f64 {
    (seconds * 1000.0).round() / 1000.0
}

fn names(state: &State) -> Option<Rc<Names>> {
    state.sounds.names.clone()
}

fn is_sound(state: &State, names: &Names, id: InstanceId) -> bool {
    state.dom.get(id).is_some_and(|instance| instance.class == names.sound)
}

fn in_data_model(state: &State, game: InstanceId, id: InstanceId) -> bool {
    state.dom.is_descendant_of(id, game)
}

fn sound_id(state: &State, names: &Names, id: InstanceId) -> Str {
    match state.dom.raw_get(id, names.sound_id) {
        Some(Value::String(text)) => text.clone(),
        _ => Str::from(""),
    }
}

fn playing(state: &State, names: &Names, id: InstanceId) -> bool {
    state.dom.boolean(id, names.playing) == Some(true)
}

fn speed(state: &State, names: &Names, id: InstanceId) -> f64 {
    state.dom.number(id, names.playback_speed).unwrap_or(1.0)
}

fn range(state: &State, id: InstanceId, name: NameId) -> Option<(f64, f64)> {
    match state.dom.raw_get(id, name) {
        Some(Value::NumberRange(range)) => Some((f64::from(range.min), f64::from(range.max))),
        _ => None,
    }
}

/// The part played and the part looped: (start, end, loop start, loop end), in source seconds.
fn window(state: &State, names: &Names, id: InstanceId, length: f64) -> (f64, f64, f64, f64) {
    if state.dom.boolean(id, names.regions_enabled) != Some(true) {
        return (0.0, length, 0.0, length);
    }
    let (start, end) = match range(state, id, names.playback_region) {
        Some((min, max)) if max > min => (min.max(0.0).min(length), max.min(length)),
        _ => (0.0, length),
    };
    let (loop_start, loop_end) = match range(state, id, names.loop_region) {
        Some((min, max)) if max > min && max.min(end) > min.max(start) => (min.max(start), max.min(end)),
        _ => (start, end),
    };
    (start, end, loop_start, loop_end)
}

/// The Sound's state, made at its first use.
fn kept(state: &mut State, id: InstanceId) -> &mut Playback {
    state.sounds.kept.entry(id).or_default()
}

/// Lists a Sound for the step.
fn list(state: &mut State, id: InstanceId) {
    let kept = kept(state, id);
    if !kept.listed {
        kept.listed = true;
        state.sounds.stepped.push(id);
    }
}

/// A Sound's load to look at again: due when it has an id and is in the DataModel, waiting outside it. A loaded one stays loaded
/// unless `reload`.
fn refresh_load(engine: &Engine, state: &mut State, names: &Names, id: InstanceId, reload: bool) {
    let has_id = !sound_id(state, names, id).as_bytes().is_empty();
    let inside = in_data_model(state, engine.world().game, id);
    let was = state.sounds.kept.get(&id).map(|kept| kept.load);
    let loaded = matches!(was, Some(Load::Loaded(_)));
    if loaded && (reload || !inside || !has_id) {
        unload(state, names, id, &engine.reflection);
    }
    let kept = kept(state, id);
    let next = match (has_id, inside, kept.load) {
        (false, _, _) => Load::None,
        (true, true, Load::Loaded(_) | Load::Failed) if !reload => return,
        (true, true, _) => Load::Due,
        (true, false, _) => Load::Waiting,
    };
    kept.load = next;
    if next != Load::None {
        list(state, id);
    }
}

/// Unloads a loaded Sound: IsLoaded false (Changed), the playhead held where it is.
fn unload(state: &mut State, names: &Names, id: InstanceId, reflection: &Reflection) {
    let now = state.sched.time();
    let kept = kept(state, id);
    if kept.advancing {
        kept.position = whole_ms(kept.position_at(now));
        kept.at = now;
        kept.advancing = false;
    }
    kept.load = Load::None;
    let held = kept.position;
    if playing(state, names, id) {
        state.sounds.writing = true;
        core::raw_set_silent(state, reflection, id, names.time_position, Value::Number(held));
        state.sounds.writing = false;
    }
    core::fire_computed_changed(state, reflection, id, names.is_loaded);
}

/// Starts the playhead (Playing, loaded, in the DataModel) from where it is held.
fn start_advancing(state: &mut State, names: &Names, id: InstanceId) {
    let now = state.sched.time();
    let held = state.dom.number(id, names.time_position).unwrap_or(0.0);
    let speed = speed(state, names, id);
    let kept = kept(state, id);
    if matches!(kept.load, Load::Loaded(_)) && !kept.advancing {
        (kept.position, kept.at, kept.speed, kept.advancing) = (if held.is_finite() { held } else { 0.0 }, now, speed, true);
        list(state, id);
    }
}

/// Stops the playhead where it is (a Pause, a Playing write): the read it had is what it holds.
fn stop_advancing(engine: &Engine, state: &mut State, names: &Names, id: InstanceId) {
    let now = state.sched.time();
    let Some(kept) = state.sounds.kept.get_mut(&id) else { return };
    if !kept.advancing {
        return;
    }
    kept.position = whole_ms(kept.position_at(now));
    kept.at = now;
    kept.advancing = false;
    let held = kept.position;
    state.sounds.writing = true;
    core::raw_set_silent(state, &engine.reflection, id, names.time_position, Value::Number(held));
    state.sounds.writing = false;
}

/// TimePosition read: a playing Sound's playhead in whole milliseconds, else the value held.
fn read_time_position(state: &State, names: &Names, id: InstanceId) -> f64 {
    match state.sounds.kept.get(&id) {
        Some(kept) if kept.advancing => whole_ms(kept.position_at(state.sched.time())),
        _ => state.dom.number(id, names.time_position).unwrap_or(0.0),
    }
}

/// Moves TimePosition to `to` as a method does: Changed when the read it had differs.
fn move_time_position(engine: &Engine, state: &mut State, names: &Names, id: InstanceId, to: f64) {
    let before = read_time_position(state, names, id);
    let hooks = engine.hooks.borrow();
    state.sounds.writing = true;
    core::raw_set_silent(state, &engine.reflection, id, names.time_position, Value::Number(before));
    core::raw_set(state, &engine.reflection, &hooks, id, names.time_position, Value::Number(to));
    state.sounds.writing = false;
}

/// Sets Playing as a method does (Changed when it changes; the hook leaves it alone).
fn set_playing(engine: &Engine, state: &mut State, names: &Names, id: InstanceId, on: bool) {
    let hooks = engine.hooks.borrow();
    state.sounds.writing = true;
    core::raw_set(state, &engine.reflection, &hooks, id, names.playing, Value::Bool(on));
    state.sounds.writing = false;
}

/// A method's event: on this side, and on a loopback client's copy in its place among the frame's changes.
fn fire(engine: &Engine, state: &mut State, id: InstanceId, event: NameId, args: Vec<Value>) {
    crate::loopback::remotes::fire_on_copies(engine, state, id, event, args.clone());
    core::fire_event(state, id, event, args);
}

/// Where Play starts: the last TimePosition written, held to the playback region of a loaded Sound.
fn play_start(state: &State, names: &Names, id: InstanceId) -> f64 {
    let kept = state.sounds.kept.get(&id);
    let start = kept.map_or(0.0, |kept| kept.start);
    match kept.map(|kept| kept.load) {
        Some(Load::Loaded(length)) if state.dom.boolean(id, names.regions_enabled) == Some(true) => {
            let (from, _, _, _) = window(state, names, id, length);
            if start < from { from } else { start }
        }
        _ => start,
    }
}

/// Sound:Play().
pub fn play(engine: &Rc<Engine>, id: InstanceId) -> Option<super::WorldEvent> {
    let mut state = engine.state.borrow_mut();
    let names = names(&state)?;
    let state = &mut *state;
    refresh_load(engine, state, &names, id, false);
    let was = playing(state, &names, id);
    if !was {
        let args = vec![Value::String(sound_id(state, &names, id))];
        fire(engine, state, id, names.played, args);
    }
    let start = play_start(state, &names, id);
    move_time_position(engine, state, &names, id, start);
    {
        let kept = kept(state, id);
        (kept.loops, kept.advancing) = (0, false);
    }
    set_playing(engine, state, &names, id, true);
    start_advancing(state, &names, id);
    Some(super::WorldEvent::SoundPlayed { sound: id, local: false })
}

/// Sound:Pause().
pub fn pause(engine: &Rc<Engine>, id: InstanceId) -> Option<super::WorldEvent> {
    let mut state = engine.state.borrow_mut();
    let names = names(&state)?;
    let state = &mut *state;
    if !playing(state, &names, id) {
        return None;
    }
    let args = vec![Value::String(sound_id(state, &names, id))];
    fire(engine, state, id, names.paused, args);
    stop_advancing(engine, state, &names, id);
    set_playing(engine, state, &names, id, false);
    Some(super::WorldEvent::SoundStopped { sound: id })
}

/// Sound:Resume().
pub fn resume(engine: &Rc<Engine>, id: InstanceId) -> Option<super::WorldEvent> {
    let mut state = engine.state.borrow_mut();
    let names = names(&state)?;
    let state = &mut *state;
    if playing(state, &names, id) {
        return None;
    }
    refresh_load(engine, state, &names, id, false);
    let args = vec![Value::String(sound_id(state, &names, id))];
    fire(engine, state, id, names.resumed, args);
    set_playing(engine, state, &names, id, true);
    start_advancing(state, &names, id);
    Some(super::WorldEvent::SoundPlayed { sound: id, local: false })
}

/// Sound:Stop().
pub fn stop(engine: &Rc<Engine>, id: InstanceId) -> Option<super::WorldEvent> {
    let mut state = engine.state.borrow_mut();
    let names = names(&state)?;
    let state = &mut *state;
    if !playing(state, &names, id) {
        return None;
    }
    let args = vec![Value::String(sound_id(state, &names, id))];
    fire(engine, state, id, names.stopped, args);
    stop_advancing(engine, state, &names, id);
    set_playing(engine, state, &names, id, false);
    move_time_position(engine, state, &names, id, 0.0);
    kept(state, id).start = 0.0;
    Some(super::WorldEvent::SoundStopped { sound: id })
}

/// A Sound's property changed (a script's write, a loopback client's replicated change, a clone's or a mount's store): a SoundId
/// loads again, Playing starts or holds the playhead, TimePosition moves it and is where Play starts, PlaybackSpeed takes over from
/// the playhead's place.
fn property_changed(engine: &Engine, state: &mut State, names: &Names, id: InstanceId, name: NameId) {
    if state.sounds.writing {
        return;
    }
    if name == names.sound_id {
        refresh_load(engine, state, names, id, true);
        if playing(state, names, id) {
            start_advancing(state, names, id);
        }
    } else if name == names.playing {
        if playing(state, names, id) {
            refresh_load(engine, state, names, id, false);
            start_advancing(state, names, id);
        } else {
            stop_advancing(engine, state, names, id);
        }
    } else if name == names.time_position {
        let to = state.dom.number(id, names.time_position).unwrap_or(0.0);
        let now = state.sched.time();
        let kept = kept(state, id);
        kept.start = to;
        if kept.advancing {
            (kept.position, kept.at) = (to, now);
        }
    } else if name == names.playback_speed {
        let to = speed(state, names, id);
        let now = state.sched.time();
        if let Some(kept) = state.sounds.kept.get_mut(&id) {
            if kept.advancing {
                kept.position = kept.position_at(now);
                kept.at = now;
            }
            kept.speed = to;
        }
    }
}

/// The length of SoundId `uri`, read once an engine: an asset id's from the download cache, `<state dir>/sounds/<id>` (fetched
/// into it as keyframes are, crate::animation::source::fetch: not `--offline` beyond the worker's own cache).
fn length_of(engine: &Engine, uri: &Str) -> Result<f64, String> {
    if let Some(known) = engine.state.borrow().sounds.lengths.get(uri) {
        return known.clone();
    }
    let text = uri.to_string();
    let found = (|| {
        if text.trim_start().to_ascii_lowercase().starts_with("rbxasset://") {
            return Err("ree has none of Studio's own content files".to_string());
        }
        let asset = crate::content_id::asset(&text).ok_or_else(|| "not an asset id".to_string())?;
        let cache = crate::state_dir(&engine.options.repo).join("sounds");
        let cached = cache.join(asset.file_stem());
        if !crate::files::is_file(&cached) {
            crate::animation::source::fetch(engine, &text, asset, &cache, &cached)?;
        }
        crate::sound_length::of_file(&cached).map(crate::sound_length::Length::seconds)
    })();
    engine.state.borrow_mut().sounds.lengths.insert(uri.clone(), found.clone());
    found
}

/// Whether the frame's sound step has anything to look at (no Sound asked of: no step, not even its profiler mark).
pub(crate) fn due(engine: &Engine) -> bool {
    !engine.state.borrow().sounds.stepped.is_empty()
}

/// The frame's sound step (services/mod.rs: at the frame's start, before PreAnimation): due loads complete, unloaded Sounds that
/// left the DataModel let go, playing ones end or go round. Whether it fired anything (the caller flushes then). Nothing to do
/// costs one look at an empty list.
pub(crate) fn step(engine: &Rc<Engine>) -> bool {
    let (names, mut listed) = {
        let mut state = engine.state.borrow_mut();
        if state.sounds.stepped.is_empty() {
            return false;
        }
        let Some(names) = names(&state) else { return false };
        (names, std::mem::take(&mut state.sounds.stepped))
    };
    let game = engine.world().game;
    let mut fired = false;
    listed.retain(|&id| {
        let keep = step_one(engine, &names, game, id, &mut fired);
        if !keep && let Some(kept) = engine.state.borrow_mut().sounds.kept.get_mut(&id) {
            kept.listed = false;
        }
        keep
    });
    let mut state = engine.state.borrow_mut();
    listed.append(&mut state.sounds.stepped);
    state.sounds.stepped = listed;
    fired
}

/// One Sound's step; whether it stays listed.
fn step_one(engine: &Rc<Engine>, names: &Names, game: InstanceId, id: InstanceId, fired: &mut bool) -> bool {
    let reflection = &engine.reflection;
    let (load, uri) = {
        let mut state = engine.state.borrow_mut();
        let state = &mut *state;
        if !is_sound(state, names, id) {
            return false;
        }
        let Some(kept) = state.sounds.kept.get(&id) else { return false };
        let load = kept.load;
        let inside = in_data_model(state, game, id);
        match load {
            Load::Loaded(_) if !inside => {
                unload(state, names, id, reflection);
                kept_mut(state, id).load = Load::Waiting;
                *fired = true;
                return true;
            }
            Load::Waiting if inside => kept_mut(state, id).load = Load::Due,
            Load::Waiting => return true,
            Load::Due if !inside => {
                kept_mut(state, id).load = Load::Waiting;
                return true;
            }
            Load::None | Load::Failed => return false,
            _ => {}
        }
        (state.sounds.kept[&id].load, sound_id(state, names, id))
    };
    if load == Load::Due {
        // (the asset's length: a file read or a download, once an id an engine, outside any state borrow)
        let found = length_of(engine, &uri);
        *fired = true;
        let failure = {
            let mut state = engine.state.borrow_mut();
            let state = &mut *state;
            match found {
                Ok(length) => {
                    kept_mut(state, id).load = Load::Loaded(length);
                    core::fire_computed_changed(state, reflection, id, names.is_loaded);
                    core::fire_computed_changed(state, reflection, id, names.time_length);
                    core::fire_event(state, id, names.loaded, vec![Value::String(uri.clone())]);
                    if !playing(state, names, id) {
                        return false;
                    }
                    start_advancing(state, names, id);
                    None
                }
                Err(why) => {
                    kept_mut(state, id).load = Load::Failed;
                    core::fire_computed_changed(state, reflection, id, names.time_length);
                    state.sounds.warned.insert(uri.clone()).then_some(why)
                }
            }
        };
        if let Some(why) = failure {
            engine.output("error", format!("Failed to load sound {uri}: {why}"), None);
        }
        if !matches!(engine.state.borrow().sounds.kept.get(&id).map(|kept| kept.load), Some(Load::Loaded(_))) {
            return false;
        }
    }
    let mut state = engine.state.borrow_mut();
    let state = &mut *state;
    let kept = state.sounds.kept[&id];
    let Load::Loaded(length) = kept.load else { return false };
    if !kept.advancing {
        return false;
    }
    let now = state.sched.time();
    let at = kept.position_at(now);
    let (start, end, loop_start, loop_end) = window(state, names, id, length);
    let looped = state.dom.boolean(id, names.looped) == Some(true);
    // (a playhead written before the region plays from its start)
    let at = if at < start { start } else { at };
    let last = if looped { loop_end } else { end };
    if at < last {
        let kept = kept_mut(state, id);
        if at != kept.position_at(now) {
            (kept.position, kept.at) = (at, now);
        }
        return true;
    }
    if looped && loop_end > loop_start {
        let span = loop_end - loop_start;
        let wrapped = loop_start + (at - loop_end) % span;
        let kept = kept_mut(state, id);
        (kept.position, kept.at) = (wrapped, now);
        kept.loops += 1;
        let count = kept.loops;
        core::fire_event(state, id, names.did_loop, vec![Value::String(sound_id(state, names, id)), Value::Number(f64::from(count))]);
        *fired = true;
        return true;
    }
    // (the natural end: Playing and TimePosition change without Changed, then Ended)
    let kept = kept_mut(state, id);
    (kept.position, kept.at, kept.advancing) = (0.0, now, false);
    state.sounds.writing = true;
    core::raw_set_silent(state, reflection, id, names.playing, Value::Bool(false));
    core::raw_set_silent(state, reflection, id, names.time_position, Value::Number(0.0));
    state.sounds.writing = false;
    core::fire_event(state, id, names.ended, vec![Value::String(sound_id(state, names, id))]);
    *fired = true;
    false
}

fn kept_mut(state: &mut State, id: InstanceId) -> &mut Playback {
    kept(state, id)
}

/// SoundService:PlayLocalSound(sound): a client plays a copy nothing reads (its properties and events stay as they were); the
/// recorder hears it as a local play. (A server refuses it before this runs: lua/sides.rs.)
fn play_local(engine: &Rc<Engine>, args: &Args) {
    if let Some(sound) = args.instance(1) {
        super::report(engine, super::WorldEvent::SoundPlayed { sound, local: true });
    }
}

pub(super) fn install(engine: &Rc<Engine>) {
    let reflection = engine.reflection.clone();
    let Some(names) = Names::new(&reflection).map(Rc::new) else { return };
    engine.state.borrow_mut().sounds.names = Some(names.clone());
    let sound = names.sound;
    let mut behaviors = engine.behaviors.borrow_mut();
    // (each reports the transport change it made to the world's observers, a recorder: engine::world's SoundPlayed and SoundStopped)
    type Call = fn(&Rc<Engine>, InstanceId) -> Option<super::WorldEvent>;
    for (member, call) in [("Play", play as Call), ("Pause", pause), ("Resume", resume), ("Stop", stop)] {
        if let Some(member) = reflection.name_id(member) {
            behaviors.add_method(sound, member, method(move |_, engine, id, _| {
                if let Some(event) = call(engine, id) {
                    super::report(engine, event);
                }
                Ok(none())
            }));
        }
    }
    if let (Some(service), Some(member)) = (reflection.class_id("SoundService"), reflection.name_id("PlayLocalSound")) {
        behaviors.add_method(service, member, method(|_, engine, _, args| {
            play_local(engine, args);
            Ok(none())
        }));
    }
    let n = names.clone();
    behaviors.add_getter(sound, names.time_position, getter(move |_, engine, id| Ok(LuaValue::Number(read_time_position(&engine.state.borrow(), &n, id)))));
    let n = names.clone();
    behaviors.add_getter(sound, names.is_loaded, getter(move |_, engine, id| {
        let loaded = matches!(state_of(engine, &n, id), Some(Load::Loaded(_)));
        Ok(LuaValue::Boolean(loaded))
    }));
    let n = names.clone();
    behaviors.add_getter(sound, names.time_length, getter(move |_, engine, id| {
        let length = match state_of(engine, &n, id) {
            Some(Load::Loaded(length)) => length,
            _ => 0.0,
        };
        Ok(LuaValue::Number(length))
    }));
    // PlaybackLoudness: 0 at rest, as a client reads it; a loaded Sound that plays has a loudness ree does not work out
    if let Some(member) = reflection.name_id("PlaybackLoudness") {
        behaviors.add_getter(sound, member, getter(move |lua, engine, id| {
            if engine.state.borrow().sounds.kept.get(&id).is_some_and(|kept| kept.advancing) {
                engine.missing(Some(lua), "Sound", "PlaybackLoudness");
            }
            Ok(LuaValue::Number(0.0))
        }));
    }
    for (member, on) in [("IsPlaying", true), ("isPlaying", true), ("IsPaused", false)] {
        let Some(member) = reflection.name_id(member) else { continue };
        let n = names.clone();
        behaviors.add_getter(sound, member, getter(move |_, engine, id| Ok(LuaValue::Boolean(playing(&engine.state.borrow(), &n, id) == on))));
    }
    // TimePosition and PlaybackSpeed writes: NaN changes nothing; PlaybackSpeed is held to 0..20 (float32). A playing Sound's
    // TimePosition is stored as its read before the write, so a write of the value it last held still moves the playhead.
    let n = names.clone();
    behaviors.add_setter(sound, names.time_position, Rc::new(move |lua, engine, id, value| {
        let class = engine.state.borrow().dom.at(id).class;
        let Some(info) = engine.reflection.class_property(class, n.time_position).cloned() else { return Ok(()) };
        let Value::Number(to) = crate::lua::convert::coerce(lua, engine, &info, &value)? else { return Ok(()) };
        if to.is_nan() {
            return Ok(());
        }
        {
            let mut state = engine.state.borrow_mut();
            let state = &mut *state;
            if state.sounds.kept.get(&id).is_some_and(|kept| kept.advancing) {
                let before = read_time_position(state, &n, id);
                core::raw_set_silent(state, &engine.reflection, id, n.time_position, Value::Number(before));
            }
        }
        crate::lua::instance::script_set_property(engine, id, n.time_position, Value::Number(to));
        Ok(())
    }));
    let n = names.clone();
    behaviors.add_setter(sound, names.playback_speed, Rc::new(move |lua, engine, id, value| {
        let class = engine.state.borrow().dom.at(id).class;
        let Some(info) = engine.reflection.class_property(class, n.playback_speed).cloned() else { return Ok(()) };
        let Value::Number(to) = crate::lua::convert::coerce(lua, engine, &info, &value)? else { return Ok(()) };
        if to.is_nan() {
            return Ok(());
        }
        crate::lua::instance::script_set_property(engine, id, n.playback_speed, Value::Number(f64::from(to.clamp(0.0, 20.0) as f32)));
        Ok(())
    }));
    drop(behaviors);

    let mut hooks = engine.hooks.borrow_mut();
    let (n, weak) = (names.clone(), Rc::downgrade(engine));
    hooks.property_changed.push(Box::new(move |state, id, name| {
        if state.sounds.writing || !is_sound(state, &n, id) {
            return;
        }
        if let Some(engine) = weak.upgrade() {
            property_changed(&engine, state, &n, id, name);
        }
    }));
    let (n, weak) = (names.clone(), Rc::downgrade(engine));
    hooks.hierarchy_changed.push(Box::new(move |state, id, _, _| {
        if !is_sound(state, &n, id) {
            return;
        }
        if let Some(engine) = weak.upgrade() {
            refresh_load(&engine, state, &n, id, false);
        }
    }));
    hooks.instance_freed.push(Box::new(|state, id| {
        if state.sounds.kept.remove(&id).is_some() {
            state.sounds.stepped.retain(|&listed| listed != id);
        }
    }));
}

/// A Sound's load as a read finds it: one nothing asked of before is looked at now (it loads at the next step).
fn state_of(engine: &Rc<Engine>, names: &Names, id: InstanceId) -> Option<Load> {
    let mut state = engine.state.borrow_mut();
    let state = &mut *state;
    if !state.sounds.kept.contains_key(&id) {
        refresh_load(engine, state, names, id, false);
    }
    state.sounds.kept.get(&id).map(|kept| kept.load)
}
