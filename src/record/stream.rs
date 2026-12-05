//! The recording handed over as it is made, for a renderer that draws the world while it runs (roblox-ui-renderer's play
//! window): [`Recorder::stream`] before the first sample, then [`Recorder::take`] after a sample hands over what the samples
//! since the last take added, in the recording's own forms.
//!
//! - **The rule that keeps a live picture honest:** what the takes hand over, applied in order, is the recording a written
//!   recording of the same run holds ([`Recorder::write`] of a streaming recorder writes exactly that). A renderer that draws
//!   each frame from the takes so far draws what it draws from the written recording at that frame's moment.
//! - **The scene:** the instances that came into the scene since the last take, as the scene file holds them (an rbxm file
//!   whose roots each go under the scene path [`Streamed::parents`] names), and the instance references between them and
//!   what was already there as paths ([`Streamed::refs`]), to be set as the file's values. A reference to an instance that
//!   is not in the scene yet is handed over when it comes (a written recording holds it from the start: the one difference,
//!   while what it names is still hidden).
//! - **The playback:** every change as the `set`, `enabled`, `timeScale`, `emit`, `clear` and `parent` actions playback.json
//!   holds, and every moving target's new keys. A streaming recorder writes no tweens and drops no key a straight line
//!   reproduces (the written file's reducers look ahead); its motion tracks hold their keys in the order they were handed
//!   over, a part that stays put under one that moves pinned by a key at 0 from the take that first finds it so.
//! - **Frames:** a streaming recording's frames are at the engine clock's moments since frame 0 (a play window steps by the
//!   wall clock), so its playback always lists them.

use std::rc::Rc;

use glam::Affine3A;
use rbx_dom_weak::{InstanceBuilder, WeakDom, types as dom};
use rustc_hash::FxHashSet;
use serde::Serialize;
use serde_json::{Value as Json, json};

use super::{
    ClearAction, EmitAction, EnabledAction, Engine, Inner, LIGHTING_FOLDER, MotionKey, PLAYER_GUI, PLAYER_REFS, PLAYERS, ParentAction, Playback, Record,
    Recorder, STARTER_GUI, SetAction, SingleField, StageAction, TEAMS, TimeScaleAction, Track, cframe_json, encode, finite_affine, round,
    serialize_element, time_of,
};

/// What a take hands over ([`Recorder::take`]).
#[derive(Debug, Default)]
pub struct Streamed {
    /// The last frame sampled and its moment, in seconds after frame 0 (as the recording's playback lists it)
    pub frame: u32,
    pub time: f64,
    /// The instances that came into the scene since the last take, as an rbxm file of the scene file's copies: each one whose
    /// parent was already in the scene is a root of it, with what came under it; None when nothing came
    pub scene: Option<Vec<u8>>,
    /// Where each root of `scene` goes, in order: the scene path of the instance it goes under (empty: the scene's own root)
    pub parents: Vec<String>,
    /// Instance references the scene file holds that this take completes: (the path of the instance, the property, the path of
    /// the instance it names), each to be set as that instance's value in the file
    pub refs: Vec<(String, String, String)>,
    /// The playback's new entries as playback.json holds them: `{"actions": [...], "motion": [...], "frames": [...]}`, a
    /// motion entry per target that moved (or was pinned) with its new keys only, and the moments of the frames sampled
    /// since the last take
    pub playback: Vec<u8>,
    /// The camera's new keys as camera.json holds them (a JSON array, empty when the camera kept still)
    pub camera: Vec<u8>,
}

/// How much of each of a record's lists the takes handed over.
#[derive(Clone, Default)]
struct Cursor {
    /// Per entry of [`Record::changes`], in its order
    changes: Vec<usize>,
    emits: usize,
    clears: usize,
    ref_changes: usize,
    parents: usize,
    motion: usize,
}

/// A streaming recorder's state ([`Recorder::stream`]).
#[derive(Default)]
pub(super) struct Stream {
    /// The records handed over: records are only ever appended, so a take's new ones are those from here
    records: usize,
    cursors: Vec<Cursor>,
    lighting: Cursor,
    clouds: Cursor,
    stage: usize,
    /// Per kept player, how many of each reference's entries were handed over
    players: Vec<[usize; 2]>,
    core_gui: usize,
    camera: usize,
    /// The frames whose moments were handed over
    frames: u32,
    /// The scene's own folders (Lighting's, the PlayerGui, the Players and the Teams) already handed over
    folders: [bool; 4],
    /// References the scene file holds to instances not in the scene yet: (record, property, the instance it names)
    pending: Vec<(usize, rbx_dom_weak::Ustr, crate::InstanceId)>,
    /// The records whose keys were handed over, in the order of their first ones: the written playback's motion order
    pub(super) motion_order: Vec<usize>,
    in_motion: FxHashSet<usize>,
    /// The records pinned by a key at 0 (a part that stays put under one that moves)
    pub(super) pinned: FxHashSet<usize>,
    /// The records handed over as the tree of the records they appeared under: each one's first child and next sibling
    /// ([`NONE`] for none), to find what is under a record that starts to move
    first_child: Vec<usize>,
    next_sibling: Vec<usize>,
    /// Every action handed over, in order: what a written recording's playback holds
    pub(super) actions: Vec<Box<[u8]>>,
    /// The records of the first take: the scene file's own roots (`~StarterGui`, the run's `Lighting`) come after them
    pub(super) first_take: Option<usize>,
    /// The engine clock at frame 0
    pub(super) clock: Option<f64>,
}

impl Recorder {
    /// Streams the recording (call before the first sample): [`Recorder::take`] hands over what each sample adds, and
    /// [`Recorder::write`] writes what the takes handed over (module docs). The frames are at the engine clock's moments.
    pub fn stream(&self) {
        let mut inner = self.inner.borrow_mut();
        inner.stream.get_or_insert_with(Box::default);
        inner.times.get_or_insert_with(Vec::new);
    }

    /// What the samples since the last take added (None when the recorder is not streaming or has sampled nothing yet).
    pub fn take(&self) -> Option<Streamed> {
        let mut inner = self.inner.borrow_mut();
        let mut stream = inner.stream.take()?;
        let taken = if inner.sampled_once {
            // (the records changed since the last take, their marks cleared for the next one)
            let touched = std::mem::take(&mut inner.touched);
            for &index in &touched {
                inner.records[index].touched = false;
            }
            Some(take(&inner, &mut stream, touched))
        } else {
            None
        };
        inner.stream = Some(stream);
        taken
    }
}

/// The frame's moment for a streaming recorder ([`Recorder::sample`]): the engine clock since frame 0.
pub(super) fn clock_frame(inner: &mut Inner, engine: &Rc<Engine>, frame: u32) {
    let now = engine.state.borrow().sched.now;
    let Some(stream) = inner.stream.as_mut() else { return };
    let origin = *stream.clock.get_or_insert(now);
    if frame == 0 {
        return;
    }
    let times = inner.times.get_or_insert_with(Vec::new);
    let at = (now - origin).max(times.last().copied().unwrap_or(0.0));
    let index = frame as usize - 1;
    if times.len() > index {
        times.truncate(index);
    }
    // (a frame number skipped holds the last moment)
    while times.len() < index {
        times.push(times.last().copied().unwrap_or(0.0));
    }
    times.push(at);
}

/// No record (in [`Stream::first_child`] and [`Stream::next_sibling`]).
const NONE: usize = usize::MAX;

/// What the takes handed over of each of a record's lists falls short of the record's (a record whose lists grew since).
fn grew(record: &Record, cursor: &Cursor) -> bool {
    record.changes.len() != cursor.changes.len()
        || record.changes.iter().zip(&cursor.changes).any(|((_, _, list), &handed)| list.len() != handed)
        || record.emits.len() != cursor.emits
        || record.clears.len() != cursor.clears
        || record.ref_changes.len() != cursor.ref_changes
        || record.parents.len() != cursor.parents
        || record.motion.len() != cursor.motion
}

/// `touched`: the records changed since the last take ([`super::Inner::touch`]), in any order.
fn take(inner: &Inner, stream: &mut Stream, touched: Vec<usize>) -> Streamed {
    let from = stream.records;
    let to = inner.records.len();
    let (scene, parents, mut refs) = if to > from || stream.first_take.is_none() { fragment(inner, stream, from, to) } else { (None, Vec::new(), Vec::new()) };
    stream.first_take.get_or_insert(to);
    stream.records = to;
    stream.cursors.resize_with(to, Cursor::default);
    // references to instances that came in since they were asked for
    stream.pending.retain(|&(index, property, target)| match inner.by_id.get(&target) {
        Some(&found) if found < to => {
            refs.push((inner.records[index].path.clone(), property.to_string(), inner.records[found].path.clone()));
            false
        }
        _ => true,
    });
    // the records whose lists grew: those changed since the last take, then the new ones, in the order of the records (the
    // order every record's actions and keys are handed over in)
    let mut grown = touched;
    grown.retain(|&index| index < from);
    grown.sort_unstable();
    if cfg!(any(test, debug_assertions)) {
        for index in 0..from {
            assert!(
                grown.binary_search(&index).is_ok() || !grew(&inner.records[index], &stream.cursors[index]),
                "the record of {} changed without Inner::touch",
                inner.records[index].path
            );
        }
    }
    grown.extend(from..to);
    let mut actions: Vec<Box<[u8]>> = Vec::new();
    for &index in &grown {
        record_actions(inner, &inner.records[index], &mut stream.cursors[index], &mut actions);
    }
    if let Some(record) = inner.lighting.as_ref() {
        record_actions(inner, record, &mut stream.lighting, &mut actions);
    }
    if let Some(record) = inner.clouds.as_ref() {
        record_actions(inner, record, &mut stream.clouds, &mut actions);
    }
    for (frame, class, shown) in &inner.stage[stream.stage..] {
        let at = time_of(inner, *frame);
        actions.push(serialize_element(&StageAction { at, class, parent: if *shown { "Lighting" } else { "" }, target: "Lighting" }));
    }
    stream.stage = inner.stage.len();
    // a player's Character or Team: the first as the file's value, then a set at each change
    stream.players.resize(inner.players.len(), [0, 0]);
    for (track, handed) in inner.players.iter().zip(stream.players.iter_mut()) {
        let target = inner.records[track.record].path.as_str();
        for (which, property) in PLAYER_REFS.iter().enumerate() {
            let list = &track.refs[which];
            for (at_index, &(frame, record)) in list.iter().enumerate().skip(handed[which]) {
                let named = record.map(|index| inner.records[index].path.as_str());
                if at_index == 0 {
                    if let Some(named) = named {
                        refs.push((target.to_string(), property.to_string(), named.to_string()));
                    }
                } else {
                    let at = time_of(inner, frame);
                    actions.push(serialize_element(&SetAction { at, set: SingleField(property, &named), target }));
                }
            }
            handed[which] = list.len();
        }
    }
    // a core GUI switch turned: each one that changed (the first switches are the scene's ~StarterGui)
    let first = stream.core_gui.max(1);
    if inner.core_gui.len() > first {
        for at_index in first..inner.core_gui.len() {
            let ((_, before, topbar_before), (frame, now, topbar)) = (&inner.core_gui[at_index - 1], &inner.core_gui[at_index]);
            let at = time_of(inner, *frame);
            for (((_, name), was), is) in inner.core_gui_items.iter().zip(before).zip(now) {
                if was != is {
                    actions.push(serialize_element(&SetAction { at, set: SingleField(name, is), target: STARTER_GUI }));
                }
            }
            if topbar_before != topbar {
                actions.push(serialize_element(&SetAction { at, set: SingleField("TopbarEnabled", topbar), target: STARTER_GUI }));
            }
        }
    }
    stream.core_gui = inner.core_gui.len();
    let motion = motion(inner, stream, from, to, &grown);
    let camera: Vec<Json> = inner.camera[stream.camera..].iter().map(|(frame, cframe, fov)| json!({ "at": time_of(inner, *frame), "cframe": cframe_json(cframe), "fov": round(*fov) })).collect();
    stream.camera = inner.camera.len();
    let frames: Vec<f64> = (stream.frames..=inner.frame).map(|frame| time_of(inner, frame)).collect();
    stream.frames = inner.frame + 1;
    let playback = playback_bytes(&actions, &motion, &frames);
    stream.actions.extend(actions);
    Streamed {
        frame: inner.frame,
        time: time_of(inner, inner.frame),
        scene,
        parents,
        refs,
        playback,
        camera: serde_json::to_vec(&camera).unwrap_or_default(),
    }
}

/// `{"actions":[...],"motion":[...],"frames":[...]}` of the elements' bytes and the frames' moments.
fn playback_bytes(actions: &[Box<[u8]>], motion: &[Box<[u8]>], frames: &[f64]) -> Vec<u8> {
    let mut bytes = Vec::with_capacity(32 + actions.iter().chain(motion).map(|element| element.len() + 1).sum::<usize>());
    for (key, elements) in [(&b"{\"actions\":["[..], actions), (&b"],\"motion\":["[..], motion)] {
        bytes.extend_from_slice(key);
        for (index, element) in elements.iter().enumerate() {
            if index > 0 {
                bytes.push(b',');
            }
            bytes.extend_from_slice(element);
        }
    }
    bytes.extend_from_slice(b"],\"frames\":");
    bytes.extend_from_slice(&serde_json::to_vec(frames).unwrap_or_default());
    bytes.push(b'}');
    bytes
}

/// A record's actions since its cursor, as [`super::playback`] writes them, but every change of a property a `set`.
fn record_actions(inner: &Inner, record: &Record, cursor: &mut Cursor, actions: &mut Vec<Box<[u8]>>) {
    let target = record.path.as_str();
    cursor.changes.resize(record.changes.len(), 0);
    for ((name, track, list), handed) in record.changes.iter().zip(cursor.changes.iter_mut()) {
        if *handed == list.len() {
            continue;
        }
        let property = inner.property_names.get(name).map_or("", String::as_str);
        for (frame, value) in &list[*handed..] {
            let at = time_of(inner, *frame);
            actions.push(match track {
                Track::Enabled => serialize_element(&EnabledAction { at, class: &record.class_name, enabled: value.as_bool() == Some(true), target }),
                Track::TimeScale => serialize_element(&TimeScaleAction { at, class: &record.class_name, target, time_scale: value }),
                _ => serialize_element(&SetAction { at, set: SingleField(property, value), target }),
            });
        }
        *handed = list.len();
    }
    for (frame, count, from) in &record.emits[cursor.emits..] {
        let count = count.round();
        if count > 0.0 {
            let at = time_of(inner, *frame);
            let (cframe, part_size) = match from.filter(|from| finite_affine(&from.cframe)) {
                Some(from) => (
                    Some(encode::cframe_numbers(&from.cframe)),
                    from.part_size.filter(|size| size.is_finite()).map(|size| [round(size.x as f64), round(size.y as f64), round(size.z as f64)]),
                ),
                None => (None, None),
            };
            actions.push(serialize_element(&EmitAction { at, cframe, class: &record.class_name, emit: count as u64, part_size, target }));
        }
    }
    cursor.emits = record.emits.len();
    for (frame, name, named) in &record.ref_changes[cursor.ref_changes..] {
        let property = inner.property_names.get(name).map_or("", String::as_str);
        let target_path: Option<&str> = named.and_then(|named| inner.by_id.get(&named)).map(|&found| inner.records[found].path.as_str());
        let at = time_of(inner, *frame);
        actions.push(serialize_element(&SetAction { at, set: SingleField(property, &target_path), target }));
    }
    cursor.ref_changes = record.ref_changes.len();
    for frame in &record.clears[cursor.clears..] {
        let at = time_of(inner, *frame);
        actions.push(serialize_element(&ClearAction { at, class: &record.class_name, clear: true, target }));
    }
    cursor.clears = record.clears.len();
    for (frame, _, path) in &record.parents[cursor.parents..] {
        let at = time_of(inner, *frame);
        actions.push(serialize_element(&ParentAction { at, parent: path, target }));
    }
    cursor.parents = record.parents.len();
}

#[derive(Serialize)]
struct MotionPiece<'a> {
    keys: &'a [MotionKey],
    #[serde(rename = "physicsFrom", skip_serializing_if = "Option::is_none")]
    physics_from: Option<f64>,
    target: &'a str,
}

/// The pinning key at 0 of a part that stays put under one that moves (ror carries what is under a moving part).
fn pin_key(rest: &Affine3A) -> MotionKey {
    MotionKey { at: 0.0, cframe: encode::cframe_numbers(rest) }
}

/// The records' new keys, each moving target's in one entry, and the pins of the parts that stay put under one that moves.
/// `grown`: the records whose lists grew since the last take, in order (every one with new keys among them).
fn motion(inner: &Inner, stream: &mut Stream, from: usize, to: usize, grown: &[usize]) -> Vec<Box<[u8]>> {
    let mut entries: Vec<Box<[u8]>> = Vec::new();
    // (the records that move for the first time)
    let mut moved: Vec<usize> = Vec::new();
    for &index in grown {
        let record = &inner.records[index];
        let cursor = &mut stream.cursors[index];
        if cursor.motion >= record.motion.len() {
            continue;
        }
        let keys: Vec<MotionKey> = record.motion[cursor.motion..].iter().map(|(frame, cframe)| MotionKey { at: time_of(inner, *frame), cframe: encode::cframe_numbers(cframe) }).collect();
        cursor.motion = record.motion.len();
        if stream.in_motion.insert(index) {
            stream.motion_order.push(index);
            moved.push(index);
        }
        entries.push(serialize_element(&MotionPiece { keys: &keys, physics_from: physics_from(inner, record), target: &record.path }));
    }
    // the tree of the records, with the new ones
    stream.first_child.resize(to, NONE);
    stream.next_sibling.resize(to, NONE);
    for index in from..to {
        if let Some(parent) = inner.records[index].parent {
            stream.next_sibling[index] = stream.first_child[parent];
            stream.first_child[parent] = index;
        }
    }
    // (the records that may be pinned now: the new ones, and what is under a record that moves for the first time. Any other
    // one was looked at as it came and as each record above it first moved, and a record pinned before that moves now has a
    // record above it that moved before, so nothing under it is left to pin)
    let mut candidates: Vec<usize> = (from..to).collect();
    if !moved.is_empty() {
        let mut stack = moved;
        while let Some(above) = stack.pop() {
            let mut child = stream.first_child[above];
            while child != NONE {
                if child < from {
                    candidates.push(child);
                }
                stack.push(child);
                child = stream.next_sibling[child];
            }
        }
        candidates.sort_unstable();
        candidates.dedup();
    }
    for index in candidates {
        if stream.in_motion.contains(&index) {
            continue;
        }
        if let Some(rest) = pin_of(inner, index) {
            let record = &inner.records[index];
            stream.in_motion.insert(index);
            stream.motion_order.push(index);
            stream.pinned.insert(index);
            entries.push(serialize_element(&MotionPiece { keys: &[pin_key(&rest)], physics_from: None, target: &record.path }));
        }
    }
    if cfg!(any(test, debug_assertions)) {
        for index in 0..to {
            assert!(stream.in_motion.contains(&index) || pin_of(inner, index).is_none(), "record {index} was left unpinned");
        }
    }
    entries
}

/// The pin of a record that stays put under one that moves: its CFrame at rest, when it has one and no keys of its own (not
/// an attachment, which its part places) and a record above it moves.
fn pin_of(inner: &Inner, index: usize) -> Option<Affine3A> {
    let record = &inner.records[index];
    let rest = record.rest.filter(|_| record.motion.is_empty() && !record.attachment)?;
    let mut ancestor = record.parent;
    while let Some(above) = ancestor {
        let carrier = &inner.records[above];
        if !carrier.motion.is_empty() && carrier.rest.is_some() {
            return Some(rest);
        }
        ancestor = carrier.parent;
    }
    None
}

fn physics_from(inner: &Inner, record: &Record) -> Option<f64> {
    record.physics_from.filter(|_| !record.physics_steered).map(|frame| time_of(inner, frame))
}

/// A streaming recorder's playback, as the takes handed it over ([`Recorder::write`]).
pub(super) fn playback(inner: &Inner, stream: &Stream) -> Playback {
    let actions = stream.actions.iter().map(|bytes| (0.0, bytes.clone())).collect();
    let motion = stream
        .motion_order
        .iter()
        .map(|&index| {
            let record = &inner.records[index];
            let mut keys: Vec<MotionKey> = Vec::with_capacity(record.motion.len() + 1);
            if let Some(rest) = record.rest.filter(|_| stream.pinned.contains(&index)) {
                keys.push(pin_key(&rest));
            }
            keys.extend(record.motion.iter().map(|(frame, cframe)| MotionKey { at: time_of(inner, *frame), cframe: encode::cframe_numbers(cframe) }));
            serialize_element(&MotionPiece { keys: &keys, physics_from: physics_from(inner, record), target: &record.path })
        })
        .collect();
    let frames = Some(Json::Array((0..=inner.frame).map(|frame| json!(time_of(inner, frame))).collect()));
    Playback { actions, tweens: Vec::new(), motion, frames }
}

/// The scene's own folders a record with no parent record goes in, by [`Stream::folders`]' slot, and their classes and names.
const FOLDERS: [(&str, &str); 4] = [("Folder", LIGHTING_FOLDER), ("PlayerGui", PLAYER_GUI), ("Players", PLAYERS), ("Teams", TEAMS)];

fn folder_slot(record: &Record) -> Option<usize> {
    if record.lighting_child {
        Some(0)
    } else if record.screen {
        Some(1)
    } else {
        match record.holder {
            Some(holder) if holder == PLAYERS => Some(2),
            Some(_) => Some(3),
            None => None,
        }
    }
}

/// The scene file's copies of records `from..to` (the first take's followed by the file's own roots), where each root goes,
/// and the references this completes ([`Streamed`]).
fn fragment(inner: &Inner, stream: &mut Stream, from: usize, to: usize) -> (Option<Vec<u8>>, Vec<String>, Vec<(String, String, String)>) {
    let mut dom = WeakDom::new(InstanceBuilder::new("DataModel"));
    let root = dom.root_ref();
    let mut roots: Vec<dom::Ref> = Vec::new();
    let mut parents: Vec<String> = Vec::new();
    let mut folders: [Option<dom::Ref>; 4] = [None; 4];
    let mut refs: Vec<dom::Ref> = Vec::with_capacity(to - from);
    let mut unique_ids: FxHashSet<dom::UniqueId> = FxHashSet::default();
    let mut next_index = 0u32;
    let unique_id_key = rbx_dom_weak::ustr("UniqueId");
    for record in &inner.records[from..to] {
        let parent = match record.parent {
            Some(index) if index >= from => refs[index - from],
            Some(index) => {
                roots.push(dom::Ref::none());
                parents.push(inner.records[index].path.clone());
                root
            }
            None => match folder_slot(record) {
                Some(slot) if stream.folders[slot] => {
                    roots.push(dom::Ref::none());
                    parents.push(FOLDERS[slot].1.to_string());
                    root
                }
                Some(slot) => *folders[slot].get_or_insert_with(|| {
                    let (class, name) = FOLDERS[slot];
                    let folder = dom.insert(root, InstanceBuilder::new(class).with_name(name));
                    roots.push(folder);
                    parents.push(String::new());
                    folder
                }),
                None => {
                    roots.push(dom::Ref::none());
                    parents.push(String::new());
                    root
                }
            },
        };
        let properties = record.properties.iter().map(|(property, value)| {
            let value = match value {
                // (rbx-dom keeps only the UniqueId property unique, as the whole file's are: scene())
                dom::Variant::UniqueId(id) if *property == unique_id_key && !unique_ids.insert(*id) => loop {
                    let candidate = dom::UniqueId::new(next_index, id.time(), id.random());
                    next_index = next_index.wrapping_add(1);
                    if unique_ids.insert(candidate) {
                        break dom::Variant::UniqueId(candidate);
                    }
                },
                other => other.clone(),
            };
            (*property, value)
        });
        let referent = dom.insert(parent, InstanceBuilder::new(record.class_name.as_str()).with_name(record.name.as_str()).with_properties(properties.collect::<Vec<_>>()));
        if roots.last() == Some(&dom::Ref::none()) && parent == root {
            *roots.last_mut().unwrap() = referent;
        }
        refs.push(referent);
    }
    for (slot, folder) in folders.iter().enumerate() {
        if folder.is_some() {
            stream.folders[slot] = true;
        }
    }
    // the instance references the file holds: those inside the fragment as its values, the rest by path
    let mut completed = Vec::new();
    for (offset, record) in inner.records[from..to].iter().enumerate() {
        for &(property, target) in &record.references {
            match inner.by_id.get(&target).copied() {
                Some(found) if found >= from && found < to => {
                    if let Some(instance) = dom.get_by_ref_mut(refs[offset]) {
                        instance.properties.insert(property, dom::Variant::Ref(refs[found - from]));
                    }
                }
                Some(found) if found < from => completed.push((record.path.clone(), property.to_string(), inner.records[found].path.clone())),
                _ => stream.pending.push((from + offset, property, target)),
            }
        }
    }
    // the first take: the scene file's own roots after its records
    if stream.first_take.is_none() {
        for builder in super::file_roots(inner) {
            roots.push(dom.insert(root, builder));
            parents.push(String::new());
        }
    }
    if roots.is_empty() {
        return (None, Vec::new(), completed);
    }
    let mut bytes = Vec::with_capacity((to - from).saturating_mul(128));
    match rbx_binary::to_writer(&mut bytes, &dom, &roots) {
        Ok(()) => (Some(bytes), parents, completed),
        Err(error) => {
            eprintln!("ree: the streamed scene could not be written: {error}");
            (None, Vec::new(), completed)
        }
    }
}
