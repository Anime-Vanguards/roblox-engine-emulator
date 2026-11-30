//! StyleQuery activation: which queries are active, and the `@Name` a rule's selector matches through them.
//!
//! Measured in a 0.747 playing client and its server (roblox-sim, script identity 2; tools/parity/probes/style_queries.luau,
//! style_extras.luau, twice on each side):
//!
//! - A StyleQuery is active while its parent is a GuiBase2d (a Frame, a TextLabel, a ScreenGui) in the DataModel (under any
//!   service: ReplicatedStorage too) and every condition it knows holds; a query in a sheet, a rule, a link or out of the
//!   DataModel never is. A StyleLink need not exist anywhere.
//! - Conditions, compared in float: MinSize <= the parent's AbsoluteSize on each axis, AbsoluteSize < MaxSize on each axis,
//!   AspectRatioRange not (X/Y < Min or X/Y >= Max) (a 0 x 0 parent's not-a-number ratio holds any range), PreferredInput,
//!   PreferredTextSize, ReducedMotionEnabled and ViewportDisplaySize equal to the device's (UserInputService.PreferredInput,
//!   GuiService's others). A condition of another type, or an item of another enum, is ignored.
//! - IsActive changes at the pass that takes a change of the conditions, the name, the parent or the parent's size, with Changed;
//!   the parent matches `@<Name>` of an active query from the pass after (the styles a query gates lag it a frame).
//! - The parent's size: what a GUI layer stores as its AbsoluteSize and tells the pass of ([`super::size_changed`]). Plain ree lays
//!   nothing out: a client compares the class's AbsoluteSize (0 x 0, a ScreenGui's the screen's 800 x 600), a server 0 x 0, as a
//!   server whose scripts read no size does (it lays its GUI out lazily: expected/server/style_queries.txt).
//!
//! Cost: nothing while no StyleQuery exists (the dom's count); a query is checked again only when one of the changes above
//! touches it, and a reparent anywhere re-checks whether each query is still in the DataModel (an ancestor walk per query).

use rustc_hash::{FxHashMap, FxHashSet};

use super::Names;
use crate::{
    InstanceId, NameId, Reflection, State,
    reflection::{EnumItemId, K},
    value::{Str, Value},
};

/// The device facts a query compares (the run's client profile, else the properties' defaults: a headless client's and a server's
/// KeyboardAndMouse, Medium, false, Small)
#[derive(Clone, Copy, Debug, Default)]
pub(crate) struct Device {
    pub input: Option<EnumItemId>,
    pub text_size: Option<EnumItemId>,
    pub reduced_motion: bool,
    pub display: Option<EnumItemId>,
}

impl Device {
    /// The run's (its client profile's, as services/mod.rs's getters answer)
    pub fn of(profile: &crate::client_profile::ClientProfile, state: &mut State, reflection: &Reflection) -> Self {
        let mut default = |class: &str, name: &str| -> Option<Value> {
            let class = reflection.class_id(class)?;
            let name = reflection.name_id(name)?;
            state.dom.defaults.ensure(reflection, class);
            state.dom.defaults.get(class, name).cloned()
        };
        let input = default("UserInputService", "PreferredInput").and_then(|value| value.as_enum());
        let text_size = default("GuiService", "PreferredTextSize").and_then(|value| value.as_enum());
        let reduced = default("GuiService", "ReducedMotionEnabled").and_then(|value| value.as_bool());
        let display = default("GuiService", "ViewportDisplaySize").and_then(|value| value.as_enum());
        let item = |enum_name: &str, set: Option<&str>| set.and_then(|item| reflection.enum_item(enum_name, item));
        Device {
            input: item("PreferredInput", profile.device.preferred_input()).or(input),
            text_size: item("PreferredTextSize", profile.settings.preferred_text_size.as_deref()).or(text_size),
            reduced_motion: profile.settings.reduced_motion.or(reduced).unwrap_or(false),
            display,
        }
    }
}

/// A query as the last check found it
#[derive(Clone, Debug)]
struct Held {
    parent: Option<InstanceId>,
    name: Str,
    /// Its parent is a GuiBase2d in the DataModel
    inside: bool,
    active: bool,
}

/// What the pass keeps of the queries ([`super::Styles::queries`])
#[derive(Default)]
pub(crate) struct Queries {
    /// A StyleQuery exists (the dom's count, at the last pass): the hooks note changes only then
    pub live: bool,
    /// Check every query (the first pass with one; a copy made in place, loopback's)
    pub full: bool,
    /// Queries to check
    pub dirty: FxHashSet<InstanceId>,
    /// The tree changed: a query may have entered or left the DataModel through an ancestor
    pub moved: bool,
    held: FxHashMap<InstanceId, Held>,
    /// By parent: the names of its active queries, as the last pass left them (what `@Name` matches)
    pub active: FxHashMap<InstanceId, Vec<Str>>,
    /// The device's facts (read at the first check)
    pub device: Option<Device>,
}

impl Queries {
    pub fn calm(&self) -> bool {
        !self.full && !self.moved && self.dirty.is_empty()
    }

    /// Whether `id` has an active query named `name` (as the last pass left them)
    #[inline]
    pub fn matches(&self, id: InstanceId, name: &Str) -> bool {
        !self.active.is_empty() && self.active.get(&id).is_some_and(|names| names.contains(name))
    }

    /// Forgets a freed query (its parent's `@Name` match goes: `restyle` gets the parent)
    pub fn freed(&mut self, id: InstanceId, restyle: &mut FxHashSet<InstanceId>) {
        self.dirty.remove(&id);
        if let Some(held) = self.held.remove(&id)
            && held.active
            && let Some(parent) = held.parent
        {
            self.unlist(parent, &held.name);
            restyle.insert(parent);
        }
    }

    fn unlist(&mut self, parent: InstanceId, name: &Str) {
        if let Some(names) = self.active.get_mut(&parent) {
            if let Some(at) = names.iter().position(|held| held == name) {
                names.remove(at);
            }
            if names.is_empty() {
                self.active.remove(&parent);
            }
        }
    }
}

/// Whether `id` is in the DataModel `game`
fn in_data_model(state: &State, mut at: Option<InstanceId>, game: InstanceId) -> bool {
    while let Some(here) = at {
        if here == game {
            return true;
        }
        at = state.dom.get(here).and_then(|instance| instance.parent);
    }
    false
}

/// Whether a query whose parent is `parent` may be active: the parent a GuiBase2d in the DataModel
fn inside(state: &State, reflection: &Reflection, names: &Names, parent: Option<InstanceId>, game: InstanceId) -> bool {
    parent.is_some_and(|parent| state.dom.get(parent).is_some_and(|instance| reflection.class(instance.class).is_a(names.gui_base)) && in_data_model(state, Some(parent), game))
}

/// The size a query compares for `parent`: the AbsoluteSize a GUI layer stored, else on a client the class's (a ScreenGui's is the
/// screen's, 800 x 600) and on a server 0 x 0 (a server lays its GUI out only when a script reads a size: expected/server/
/// style_queries.txt "Small max 200 in Gui" is active)
fn size_of(state: &State, parent: InstanceId, server: bool) -> rbx_dom_weak::types::Vector2 {
    let name = K::AbsoluteSize as NameId;
    let value = if server { state.dom.at(parent).stored(name) } else { state.dom.raw_get(parent, name) };
    match value {
        Some(Value::Vector2(size)) => *size,
        _ => rbx_dom_weak::types::Vector2::new(0.0, 0.0),
    }
}

/// Whether a query's conditions hold for its parent `parent`
fn holds(state: &State, reflection: &Reflection, device: &Device, query: InstanceId, parent: InstanceId, server: bool) -> bool {
    let size = size_of(state, parent, server);
    // (an item of another enum, or another type, is ignored)
    let same = |held: &Value, enum_name: &str, now: Option<EnumItemId>| match held {
        Value::EnumItem(item) if Some(reflection.enum_item_info(*item).enum_type) == reflection.enum_id(enum_name) => Some(*item) == now,
        _ => true,
    };
    for (name, held) in super::conditions(state, reflection, query) {
        let super::Held::Value(value) = held else { continue };
        let ok = match name.as_bytes() {
            b"MinSize" => match value {
                Value::Vector2(min) => size.x >= min.x && size.y >= min.y,
                _ => true,
            },
            b"MaxSize" => match value {
                Value::Vector2(max) => size.x < max.x && size.y < max.y,
                _ => true,
            },
            b"AspectRatioRange" => match value {
                Value::NumberRange(range) => {
                    let ratio = size.x / size.y;
                    !(ratio < range.min || ratio >= range.max)
                }
                _ => true,
            },
            b"PreferredInput" => same(&value, "PreferredInput", device.input),
            b"PreferredTextSize" => same(&value, "PreferredTextSize", device.text_size),
            b"ViewportDisplaySize" => same(&value, "DisplaySize", device.display),
            b"ReducedMotionEnabled" => match value {
                Value::Bool(on) => on == device.reduced_motion,
                _ => true,
            },
            _ => true,
        };
        if !ok {
            return false;
        }
    }
    true
}

/// The query part of a pass: checks the queries a change touched; returns the parents whose `@Name` matches changed (they restyle
/// at the next pass) and the queries whose IsActive changed, with the new value
pub(crate) fn check(state: &mut State, reflection: &Reflection, names: &Names, game: InstanceId, server: bool, queries: &mut Queries) -> (Vec<InstanceId>, Vec<(InstanceId, bool)>) {
    let mut ids: Vec<InstanceId> = Vec::new();
    if queries.full {
        ids = state.dom.instances_of_class(names.query);
    } else if queries.moved {
        // (a query whose parent entered or left the DataModel through an ancestor's move)
        for (&id, held) in queries.held.iter() {
            if inside(state, reflection, names, held.parent, game) != held.inside {
                ids.push(id);
            }
        }
    }
    ids.extend(queries.dirty.drain());
    queries.full = false;
    queries.moved = false;
    ids.sort_unstable_by_key(|id| (id.index, id.generation));
    ids.dedup();
    let mut restyle: Vec<InstanceId> = Vec::new();
    let mut set: Vec<(InstanceId, bool)> = Vec::new();
    let device = queries.device.unwrap_or_default();
    for id in ids {
        let now = state.dom.get(id).filter(|instance| instance.class == names.query).map(|instance| {
            let parent = instance.parent;
            let inside = inside(state, reflection, names, parent, game);
            let active = inside && parent.is_some_and(|parent| holds(state, reflection, &device, id, parent, server));
            Held { parent, name: instance.name.clone(), inside, active }
        });
        if let Some(now) = &now
            && now.active != (state.dom.raw_get(id, names.is_active).and_then(Value::as_bool) == Some(true))
        {
            set.push((id, now.active));
        }
        // the `@Name` matches of the old parent and the new one, where they changed
        let old = queries.held.get(&id).filter(|held| held.active).map(|held| (held.parent, held.name.clone()));
        let new = now.as_ref().filter(|held| held.active).map(|held| (held.parent, held.name.clone()));
        if old != new {
            if let Some((Some(parent), name)) = &old {
                queries.unlist(*parent, name);
                restyle.push(*parent);
            }
            if let Some((Some(parent), name)) = &new {
                queries.active.entry(*parent).or_default().push(name.clone());
                restyle.push(*parent);
            }
        }
        match now {
            Some(now) => {
                queries.held.insert(id, now);
            }
            None => {
                queries.held.remove(&id);
            }
        }
    }
    (restyle, set)
}
