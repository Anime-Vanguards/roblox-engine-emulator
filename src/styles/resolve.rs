//! The style pass: once a frame it takes what changed since the last one and gives each instance it reaches the values its
//! rules resolve to (the styled store GetStyled reads), with the signals that say so.
//!
//! Measured in a 0.747 playing client and its server (roblox-sim, script identity 2; tools/parity/probes/style_*.luau, twice on
//! each side; docs/engine.md "Styles"):
//!
//! - **Reach.** From an instance up: at each ancestor (the instance itself first), its first StyleLink child; when that link's
//!   StyleSheet is set and in the DataModel, that sheet alone styles the instance (a further link does not fill in what it
//!   leaves), else the walk goes on up (a later sibling link is never looked at). The link's parent is the scope root. Only an
//!   instance in the DataModel under the Workspace, StarterGui, Lighting or Players is styled, and only a class with styled
//!   properties (cast.rs).
//! - **The cascade.** A sheet's derived sheets first, in derive order, each its own derives first and each once (a cycle and a
//!   sheet outside the DataModel are left out), then its own rules; each rule followed by its nested rules, depth-first. For each
//!   property the last matching rule that sets it with a value that casts wins (no specificity); a value that does not cast
//!   warns `Failed to apply StyleRule property '<p>' from '<rule>': <reason>` at each pass that restyles the instance.
//! - **Tokens.** A `$Name` value reads attribute Name of the rule, its ancestor rules nearest first, its own sheet, then the
//!   sheets that sheet derives from (a later derive first, each with its own derives); a value that is a token reads on, a
//!   loop stays the first text, a token found nowhere stays its text.
//! - **Signals.** The pass fires StyledPropertiesChanged on each instance it restyled (in reach before or after), then
//!   GetStyledPropertyChangedSignal's signals in the order they were made: each whose styled value changed, every one when the
//!   instance entered or left a link's reach. Deferred: on a client the pass runs at the start of a frame, before the render
//!   step, and its signals come after the PreRender handlers; on a server it runs after the task.wait / task.delay resumptions,
//!   before the deferred threads they leave, and its signals come after the Heartbeat handlers (scheduler.rs).
//! - SelectorError is set at the pass.
//! - **ST3:** a group ending `::Class` styles the pseudo-instance of that class its element has ([`super::pseudo`]); a value with
//!   a transition moves to its new value over passes ([`super::transition`]); `@Name` matches an active StyleQuery child as the
//!   last pass left them ([`super::query`]).
//!
//! Cost: nothing runs while no StyleLink exists, and a frame with nothing changed costs a few branches. A pass restyles the
//! instances below the changes it takes (a tree, a tag, a name or a state change: that instance and its descendants; a rule,
//! derive or token change: the instances whose link's sheet holds it), each against the rules its class, name or tags can
//! match (Cascade's index by the last segment). The pass charges no script: only the calls are priced.

use std::rc::Rc;

use rustc_hash::{FxHashMap, FxHashSet};

use super::{
    Names,
    cast::{self, Cast, Styled},
    codec::{self, DEFAULT_TRANSITION, Held},
    lists::{derives_of, rules_of},
    pseudo::Pseudo,
    selector::{self, Element, Group, Selector},
    transition::{self, Running, Timing},
};
use crate::{ClassId, Engine, InstanceId, NameId, Reflection, State, instance as core, value::{Str, Value}};

/// A rule's value under a name, its token resolved for the rule
#[derive(Clone, Debug)]
pub(crate) struct Prop {
    /// The name as the rule holds it (the warning's)
    pub written: Str,
    pub name: Option<NameId>,
    pub value: Value,
}

/// A group that styles a pseudo-instance: the group up to its element, and the pseudo-instance's class (and a name a nested rule
/// gave it: a pseudo-instance is named as its class)
#[derive(Clone, Debug)]
pub(crate) struct PseudoGroup {
    pub group: Group,
    pub class: ClassId,
    pub name: Option<Str>,
}

/// A rule as a cascade applies it
pub(crate) struct Compiled {
    pub rule: InstanceId,
    /// The groups that style the matched instance
    pub groups: Box<[Group]>,
    /// The groups that style a pseudo-instance of it
    pub pseudo: Box<[PseudoGroup]>,
    pub props: Box<[Prop]>,
    pub transitions: Rc<transition::Compiled>,
}

/// A linked sheet's rules in cascade order, indexed by what their groups' last segment names
#[derive(Default)]
pub(crate) struct Cascade {
    /// The sheets it read and whether each was in the DataModel then (a move of one outside the pass's hooks drops it)
    pub members: Vec<(InstanceId, bool)>,
    pub rules: Vec<Compiled>,
    /// A rule of it has a transition (the instances it styles keep their matched rules for them)
    pub transitions: bool,
    /// A rule of it styles a pseudo-instance
    pub pseudo: bool,
    by_name: FxHashMap<Str, Vec<u32>>,
    by_tag: FxHashMap<Str, Vec<u32>>,
    by_class: FxHashMap<ClassId, Vec<u32>>,
    any: Vec<u32>,
    /// By class: the sorted union of `by_class` over the class and its superclasses, and `any`
    classes: std::cell::RefCell<FxHashMap<ClassId, Rc<[u32]>>>,
}

impl Cascade {
    fn index(&mut self) {
        for (index, rule) in self.rules.iter().enumerate() {
            let index = index as u32;
            self.transitions |= !rule.transitions.is_empty();
            self.pseudo |= !rule.pseudo.is_empty();
            for group in rule.groups.iter().chain(rule.pseudo.iter().map(|pseudo| &pseudo.group)) {
                let Some(target) = group.target() else { continue };
                let list = if let Some(name) = &target.name {
                    self.by_name.entry(name.clone()).or_default()
                } else if let Some(tag) = target.tags.first() {
                    self.by_tag.entry(tag.clone()).or_default()
                } else if let Some(class) = target.class {
                    self.by_class.entry(class).or_default()
                } else {
                    &mut self.any
                };
                if list.last() != Some(&index) {
                    list.push(index);
                }
            }
        }
    }

    /// The rules whose class part `class` can match (and those with none), in cascade order
    fn class_rules(&self, reflection: &Reflection, class: ClassId) -> Rc<[u32]> {
        if let Some(found) = self.classes.borrow().get(&class) {
            return found.clone();
        }
        let mut found: Vec<u32> = self.any.clone();
        let mut at = Some(class);
        while let Some(id) = at {
            if let Some(list) = self.by_class.get(&id) {
                found.extend_from_slice(list);
            }
            at = reflection.class(id).superclass;
        }
        found.sort_unstable();
        found.dedup();
        let found: Rc<[u32]> = found.into();
        self.classes.borrow_mut().insert(class, found.clone());
        found
    }

    /// The rules that may style an instance of `class` named `name` with `tags`, in cascade order, into `out`
    fn candidates(&self, reflection: &Reflection, class: ClassId, name: &Str, tags: &[Str], out: &mut Vec<u32>) {
        out.clear();
        out.extend_from_slice(&self.class_rules(reflection, class));
        let mut more = false;
        if let Some(list) = self.by_name.get(name) {
            out.extend_from_slice(list);
            more = true;
        }
        for tag in tags {
            if let Some(list) = self.by_tag.get(tag) {
                out.extend_from_slice(list);
                more = true;
            }
        }
        if more {
            out.sort_unstable();
            out.dedup();
        }
    }
}

/// A rule's parse and values as last read, kept while its Selector and PropertiesSerialize hold the same bytes (Str::ptr_eq)
#[derive(Default)]
pub(crate) struct RuleCache {
    selector: Option<(Str, Rc<Selector>)>,
    props: Option<(Str, Rc<[(Str, Value)]>)>,
    transitions: Option<(Str, Rc<transition::Compiled>)>,
}

/// An instance's styled values and the link they came from
#[derive(Clone, Debug)]
pub(crate) struct Entry {
    pub link: InstanceId,
    /// By name id (where a transition runs, the value it is at)
    pub values: Vec<(NameId, Value)>,
    /// Its pseudo-instances, by class
    pub pseudo: Vec<Pseudo>,
}

impl Entry {
    pub fn get(&self, name: NameId) -> Option<&Value> {
        get(&self.values, name)
    }

    pub fn pseudo(&self, class: ClassId) -> Option<&Pseudo> {
        self.pseudo.iter().find(|pseudo| pseudo.class == class)
    }

    /// The values of the instance's own properties (None) or of its pseudo-instance of a class
    fn values_of(&self, of: Option<ClassId>) -> Option<&Vec<(NameId, Value)>> {
        match of {
            None => Some(&self.values),
            Some(class) => self.pseudo.iter().find(|pseudo| pseudo.class == class).map(|pseudo| &pseudo.values),
        }
    }

    fn values_of_mut(&mut self, of: Option<ClassId>) -> Option<&mut Vec<(NameId, Value)>> {
        match of {
            None => Some(&mut self.values),
            Some(class) => self.pseudo.iter_mut().find(|pseudo| pseudo.class == class).map(|pseudo| &mut pseudo.values),
        }
    }
}

/// A value by name in a sorted list
fn get(values: &[(NameId, Value)], name: NameId) -> Option<&Value> {
    values.binary_search_by_key(&name, |(id, _)| *id).ok().map(|index| &values[index].1)
}

/// Sets (Some) or removes (None) a value by name in a sorted list
fn put(values: &mut Vec<(NameId, Value)>, name: NameId, value: Option<Value>) {
    match (values.binary_search_by_key(&name, |(id, _)| *id), value) {
        (Ok(index), Some(value)) => values[index].1 = value,
        (Err(index), Some(value)) => values.insert(index, (name, value)),
        (Ok(index), None) => {
            values.remove(index);
        }
        (Err(_), None) => {}
    }
}

/// A running transition's key: the instance, its pseudo-instance's class (None: its own property), the property
pub(crate) type RunKey = (InstanceId, Option<ClassId>, NameId);

/// What the pass keeps between frames ([`super::Styles::pass`])
#[derive(Default)]
pub(crate) struct Pass {
    /// A StyleLink exists (the dom's count, at the last pass): the hooks note changes only then
    pub live: bool,
    /// Restyle everything a link reaches (the first pass with a link, the last without one)
    pub full: bool,
    /// Instances whose subtree restyles (moved, renamed, tagged, a state or a link's sheet changed)
    pub roots: FxHashSet<InstanceId>,
    /// Sheets whose rules, derives or tokens changed: the instances of every link whose cascade holds one restyle
    pub sheets: FxHashSet<InstanceId>,
    /// Rules whose Selector was written (their SelectorError, and their nested rules')
    pub selectors: FxHashSet<InstanceId>,
    /// The tree changed: a link's sheet or a cascade's sheet may have entered or left the DataModel through an ancestor
    pub moved: bool,
    pub store: FxHashMap<InstanceId, Entry>,
    pub rules: FxHashMap<InstanceId, RuleCache>,
    /// By linked sheet
    pub cascades: FxHashMap<InstanceId, Rc<Cascade>>,
    /// Each link's sheet as the last pass found it (None: no sheet in the DataModel)
    pub links: FxHashMap<InstanceId, Option<InstanceId>>,
    /// The transitions running, with the order they started in (their steps' signals follow it)
    pub running: FxHashMap<RunKey, (u64, Running)>,
    pub started: u64,
    /// The pseudo-instance classes' defaults are made
    pub defaults: bool,
}

impl Pass {
    /// Whether the pass has anything to do (the per-frame check, after [`Pass::live`] is current)
    pub fn calm(&self) -> bool {
        !self.full && self.roots.is_empty() && self.sheets.is_empty() && self.selectors.is_empty() && !self.moved && self.running.is_empty()
    }

    /// Forgets an instance freed
    pub fn freed(&mut self, id: InstanceId) {
        self.store.remove(&id);
        self.rules.remove(&id);
        self.links.remove(&id);
        self.roots.remove(&id);
        self.selectors.remove(&id);
        self.sheets.remove(&id);
        self.cascades.remove(&id);
        if !self.running.is_empty() {
            self.running.retain(|key, _| key.0 != id);
        }
    }
}

/// Whether `id` is in the DataModel `game`
fn in_data_model(state: &State, id: InstanceId, game: InstanceId) -> bool {
    let mut at = Some(id);
    while let Some(here) = at {
        if here == game {
            return true;
        }
        at = state.dom.get(here).and_then(|instance| instance.parent);
    }
    false
}

/// Whether instances below `id` may be styled: `id` in the DataModel, under the Workspace, StarterGui, Lighting or Players
fn styled_place(state: &State, names: &Names, id: InstanceId, game: InstanceId) -> bool {
    let mut below = None;
    let mut at = Some(id);
    while let Some(here) = at {
        if here == game {
            return below.is_some_and(|service: InstanceId| names.places.contains(&state.dom.at(service).class));
        }
        below = Some(here);
        at = state.dom.at(here).parent;
    }
    false
}

/// A link's sheet: its StyleSheet if that is a sheet in the DataModel
fn link_sheet(state: &State, names: &Names, link: InstanceId, game: InstanceId) -> Option<InstanceId> {
    let sheet = state.dom.raw_get(link, names.style_sheet).and_then(Value::as_instance)?;
    let instance = state.dom.get(sheet)?;
    (instance.class == names.sheet && in_data_model(state, sheet, game)).then_some(sheet)
}

/// The GuiState matching reads (mod.rs gui_state)
struct States<'a> {
    names: &'a Names,
    reflection: &'a Reflection,
}

impl Element for States<'_> {
    fn state(&self, state: &State, id: InstanceId) -> Option<u8> {
        let class = state.dom.at(id).class;
        if !self.reflection.class(class).is_a(self.names.gui_object) {
            return None;
        }
        let item = super::gui_state(state, self.reflection, self.names, id);
        Some(self.reflection.enum_item_info(item).value as u8)
    }
}

/// One pass's work, its state borrowed
struct Cx<'a> {
    engine: &'a Engine,
    reflection: &'a Reflection,
    names: Names,
    styled: &'a Styled,
    game: InstanceId,
    /// Each parent's first StyleLink child
    first_links: FxHashMap<InstanceId, InstanceId>,
    /// Links whose cascade changed (their instances restyle)
    affected: FxHashSet<InstanceId>,
    /// Rules composed this pass
    composed: FxHashMap<InstanceId, Rc<Selector>>,
    warnings: Vec<String>,
    changes: Vec<Change>,
    /// Each changed instance's place in `changes` (a pass that steps an instance's transition and restyles it fires its signals once)
    changed: FxHashMap<InstanceId, usize>,
    visited: FxHashSet<InstanceId>,
    scratch: Vec<u32>,
    matched: Matched,
}

/// What the pass did to one instance: the names whose styled value changed (every one it had or has when it entered or left reach),
/// and its pseudo-instances' (by class)
struct Change {
    id: InstanceId,
    reach: bool,
    names: Vec<NameId>,
    pseudo: Vec<(ClassId, NameId)>,
}

/// The rules that matched the instance `values` last resolved (only where its cascade has a transition: `settle` reads them)
#[derive(Default)]
struct Matched {
    own: Vec<u32>,
    pseudo: Vec<(ClassId, Vec<u32>)>,
}

impl Cx<'_> {
    /// The change this pass's transition steps made to `id` (a new one at first; a restyle after them merges into it)
    fn change(&mut self, id: InstanceId) -> &mut Change {
        let index = *self.changed.entry(id).or_insert_with(|| {
            self.changes.push(Change { id, reach: false, names: Vec::new(), pseudo: Vec::new() });
            self.changes.len() - 1
        });
        &mut self.changes[index]
    }

    /// The link styling an instance whose parent is `parent` (walking up): (link, scope root)
    fn link_above(&self, state: &State, links: &FxHashMap<InstanceId, Option<InstanceId>>, mut at: Option<InstanceId>) -> Option<(InstanceId, InstanceId)> {
        while let Some(here) = at {
            if let Some(&link) = self.first_links.get(&here)
                && links.get(&link).copied().flatten().is_some()
            {
                return Some((link, here));
            }
            at = state.dom.at(here).parent;
        }
        None
    }

    /// A rule's own selector (cached by its Selector's bytes)
    fn own_selector(&self, state: &State, rules: &mut FxHashMap<InstanceId, RuleCache>, rule: InstanceId) -> Rc<Selector> {
        let text = match state.dom.raw_get(rule, self.names.selector) {
            Some(Value::String(text)) => text.clone(),
            _ => Str::default(),
        };
        let cache = rules.entry(rule).or_default();
        if let Some((held, parsed)) = &cache.selector
            && held.ptr_eq(&text)
        {
            return parsed.clone();
        }
        let parsed = Rc::new(selector::parse(self.reflection, text.as_bytes()));
        cache.selector = Some((text, parsed.clone()));
        parsed
    }

    /// A rule's selector composed with its ancestor rules' (a rule's list base is its parent rule, past Folders)
    fn selector(&mut self, state: &State, rules: &mut FxHashMap<InstanceId, RuleCache>, rule: InstanceId) -> Rc<Selector> {
        if let Some(found) = self.composed.get(&rule) {
            return found.clone();
        }
        let own = self.own_selector(state, rules, rule);
        let base = super::lists::base_of(state, &self.names, state.dom.at(rule).parent);
        let composed = match base {
            Some(parent) if state.dom.at(parent).class == self.names.rule => {
                let parent = self.selector(state, rules, parent);
                Rc::new(selector::compose(self.reflection, &parent, &own))
            }
            _ => own,
        };
        self.composed.insert(rule, composed.clone());
        composed
    }

    /// A rule's values as its PropertiesSerialize holds them (cached by its bytes); a rule that sets CornerRadius beside a corner's
    /// radius warns, when its values are read again, and gives every corner it sets CornerRadius's value
    fn props(&mut self, state: &State, rules: &mut FxHashMap<InstanceId, RuleCache>, rule: InstanceId) -> Rc<[(Str, Value)]> {
        let bytes = match state.dom.raw_get(rule, self.names.properties) {
            Some(Value::String(bytes)) => bytes.clone(),
            _ => Str::default(),
        };
        let cache = rules.entry(rule).or_default();
        if let Some((held, props)) = &cache.props
            && held.ptr_eq(&bytes)
        {
            return props.clone();
        }
        let mut props: Vec<(Str, Value)> = codec::decode_table(self.reflection, bytes.as_bytes())
            .into_iter()
            .filter_map(|(name, held)| match held {
                Held::Value(value) => Some((name, value)),
                Held::Raw(..) => None,
            })
            .collect();
        const CORNERS: [&[u8]; 4] = [b"TopLeftRadius", b"TopRightRadius", b"BottomLeftRadius", b"BottomRightRadius"];
        if let Some(radius) = props.iter().find(|(name, _)| name.as_bytes() == b"CornerRadius").map(|(_, value)| value.clone())
            && props.iter().any(|(name, _)| CORNERS.contains(&name.as_bytes()))
        {
            self.warnings.push(format!(
                "StyleRule '{}': 'CornerRadius' and individual corner radius properties cannot be styled simultaneously. Use 'CornerRadius' for uniform corners or individual properties for per-corner control.",
                state.dom.at(rule).name
            ));
            for (name, value) in props.iter_mut() {
                if CORNERS.contains(&name.as_bytes()) {
                    *value = radius.clone();
                }
            }
        }
        let props: Rc<[(Str, Value)]> = props.into();
        cache.props = Some((bytes, props.clone()));
        props
    }

    /// A rule's transitions as its PropertyTransitionsSerialize holds them (cached by its bytes)
    fn transitions(&self, state: &State, rules: &mut FxHashMap<InstanceId, RuleCache>, rule: InstanceId) -> Rc<transition::Compiled> {
        let bytes = match state.dom.raw_get(rule, self.names.transitions) {
            Some(Value::String(bytes)) => bytes.clone(),
            _ => Str::default(),
        };
        let cache = rules.entry(rule).or_default();
        if let Some((held, compiled)) = &cache.transitions
            && held.ptr_eq(&bytes)
        {
            return compiled.clone();
        }
        let mut compiled = transition::Compiled::default();
        let mut named = Vec::new();
        for (name, held) in codec::decode_transitions(bytes.as_bytes()) {
            if name.as_bytes() == DEFAULT_TRANSITION {
                compiled.default = Some(held);
            } else if let Some(id) = self.reflection.name_id_bytes(name.as_bytes()) {
                named.push((id, held));
            }
        }
        compiled.named = named.into();
        let compiled = Rc::new(compiled);
        cache.transitions = Some((bytes, compiled.clone()));
        compiled
    }

    /// The token scope of a sheet's rules: the sheet, then the sheets it derives from (a later derive first), each once
    fn sheet_scope(&self, state: &State, sheet: InstanceId, out: &mut Vec<InstanceId>) {
        if out.contains(&sheet) {
            return;
        }
        out.push(sheet);
        for derive in derives_of(state, sheet).into_iter().rev() {
            if let Some(derived) = self.derived(state, derive) {
                self.sheet_scope(state, derived, out);
            }
        }
    }

    /// A derive's sheet, if it is a sheet in the DataModel
    fn derived(&self, state: &State, derive: InstanceId) -> Option<InstanceId> {
        let sheet = state.dom.raw_get(derive, self.names.style_sheet).and_then(Value::as_instance)?;
        let instance = state.dom.get(sheet)?;
        (instance.class == self.names.sheet && in_data_model(state, sheet, self.game)).then_some(sheet)
    }

    /// `value` with its token read in `scope` (the rule, its ancestor rules, its sheet's scope)
    fn resolve_token(state: &State, scope: &[InstanceId], value: &Value) -> Value {
        let mut current = value.clone();
        let mut seen: Vec<Vec<u8>> = Vec::new();
        while let Some(name) = cast::token(&current).map(<[u8]>::to_vec) {
            if seen.contains(&name) {
                return value.clone();
            }
            let found = scope.iter().find_map(|&holder| state.dom.at(holder).cold().attributes.get(&name).cloned());
            match found {
                Some(next) => {
                    seen.push(name);
                    current = next;
                }
                None => return current,
            }
        }
        current
    }

    /// The cascade of a linked sheet (made on first use after a change)
    fn cascade(&mut self, state: &State, pass: &mut Pass, sheet: InstanceId) -> Rc<Cascade> {
        if let Some(found) = pass.cascades.get(&sheet) {
            return found.clone();
        }
        let mut cascade = Cascade::default();
        let mut seen = FxHashSet::default();
        self.flatten(state, &mut pass.rules, sheet, &mut seen, &mut cascade);
        cascade.index();
        let cascade = Rc::new(cascade);
        pass.cascades.insert(sheet, cascade.clone());
        cascade
    }

    fn flatten(&mut self, state: &State, rules: &mut FxHashMap<InstanceId, RuleCache>, sheet: InstanceId, seen: &mut FxHashSet<InstanceId>, out: &mut Cascade) {
        if !seen.insert(sheet) {
            return;
        }
        out.members.push((sheet, true));
        for derive in derives_of(state, sheet) {
            match self.derived(state, derive) {
                Some(derived) => self.flatten(state, rules, derived, seen, out),
                // (a sheet outside the DataModel: kept as a member, so its coming in makes the cascade again)
                None => {
                    if let Some(away) = state.dom.raw_get(derive, self.names.style_sheet).and_then(Value::as_instance)
                        && state.dom.get(away).is_some_and(|instance| instance.class == self.names.sheet)
                    {
                        out.members.push((away, false));
                    }
                }
            }
        }
        let mut scope = Vec::new();
        self.sheet_scope(state, sheet, &mut scope);
        for rule in rules_of(state, sheet) {
            self.compile(state, rules, rule, &scope, &mut Vec::new(), out);
        }
    }

    /// A rule (then its nested rules) into the cascade; `ancestors` its ancestor rules, nearest last
    fn compile(&mut self, state: &State, rules: &mut FxHashMap<InstanceId, RuleCache>, rule: InstanceId, sheet_scope: &[InstanceId], ancestors: &mut Vec<InstanceId>, out: &mut Cascade) {
        let selector = self.selector(state, rules, rule);
        let props = self.props(state, rules, rule);
        let mut scope: Vec<InstanceId> = Vec::with_capacity(1 + ancestors.len() + sheet_scope.len());
        scope.push(rule);
        scope.extend(ancestors.iter().rev().copied());
        scope.extend_from_slice(sheet_scope);
        let (mut groups, mut pseudo): (Vec<Group>, Vec<PseudoGroup>) = (Vec::new(), Vec::new());
        if selector.valid {
            for group in &selector.groups {
                if !group.pseudo() {
                    groups.push(group.clone());
                    continue;
                }
                // (the group up to its element, and the pseudo-instance's class; a group of only `::Class` has no element)
                let Some((last, head)) = group.segments.split_last() else { continue };
                if let (Some(class), false) = (last.class, head.is_empty()) {
                    pseudo.push(PseudoGroup { group: Group { segments: head.to_vec() }, class, name: last.name.clone() });
                }
            }
        }
        if !groups.is_empty() || !pseudo.is_empty() {
            let props = props
                .iter()
                .map(|(written, value)| Prop {
                    written: written.clone(),
                    name: self.reflection.name_id_bytes(written.as_bytes()),
                    value: Self::resolve_token(state, &scope, value),
                })
                .collect();
            let transitions = self.transitions(state, rules, rule);
            out.rules.push(Compiled { rule, groups: groups.into(), pseudo: pseudo.into(), props, transitions });
        }
        ancestors.push(rule);
        for nested in rules_of(state, rule) {
            self.compile(state, rules, nested, sheet_scope, ancestors, out);
        }
        ancestors.pop();
    }

    /// One rule's values onto `out` for an instance (or pseudo-instance) of `class`: each cast to its property, a later rule's
    /// replacing an earlier one's, one that does not cast warned and left (the fall-through)
    #[allow(clippy::too_many_arguments)]
    fn apply(engine: &Engine, reflection: &Reflection, styled: &Styled, names: &Names, warnings: &mut Vec<String>, state: &State, rule: &Compiled, class: ClassId, out: &mut Vec<(NameId, Value)>) {
        for prop in rule.props.iter() {
            let Some(name) = prop.name else { continue };
            let Some(target) = styled.target(reflection, class, name) else { continue };
            let Some(info) = reflection.class_property(class, target.name) else { continue };
            let cast = match target.legacy.and_then(|legacy| reflection.class_property(class, legacy)) {
                Some(legacy) => cast::cast_legacy(engine, legacy, info, &prop.value),
                None => cast::cast(engine, info, &prop.value),
            };
            match cast {
                // (a UICorner's CornerRadius is its four corners: measured, style_extras.luau "a later CornerRadius")
                Cast::Value(value) if class == names.corner && target.name == names.corner_radius => {
                    for corner in names.corners {
                        put(out, corner, Some(value.clone()));
                    }
                }
                Cast::Value(value) => put(out, target.name, Some(value)),
                Cast::Failed(reason) => warnings.push(format!(
                    "Failed to apply StyleRule property '{}' from '{}': {reason}",
                    prop.written,
                    state.dom.at(rule.rule).name
                )),
                Cast::Refused => {}
            }
        }
    }

    /// The styled values of `id` and its pseudo-instances under a link's cascade, with scope root `root`
    fn values(&mut self, state: &State, cascade: &Cascade, id: InstanceId, root: InstanceId) -> (Vec<(NameId, Value)>, Vec<Pseudo>) {
        let instance = state.dom.at(id);
        let class = instance.class;
        let mut candidates = std::mem::take(&mut self.scratch);
        cascade.candidates(self.reflection, class, &instance.name, &instance.cold().tags, &mut candidates);
        let element = States { names: &self.names, reflection: self.reflection };
        let (mut own, mut pseudos): (Vec<(NameId, Value)>, Vec<Pseudo>) = (Vec::new(), Vec::new());
        if cascade.transitions {
            self.matched.own.clear();
            self.matched.pseudo.clear();
        }
        // (only a GuiBase2d has pseudo-instances: a ScreenGui's are measured, style_extras.luau)
        let pseudo_capable = cascade.pseudo && self.reflection.class(class).is_a(self.names.gui_base);
        for &index in &candidates {
            let rule = &cascade.rules[index as usize];
            if rule.groups.iter().any(|group| selector::matches(state, self.reflection, &element, group, id, root)) {
                Self::apply(self.engine, self.reflection, self.styled, &self.names, &mut self.warnings, state, rule, class, &mut own);
                if cascade.transitions {
                    self.matched.own.push(index);
                }
            }
            if !pseudo_capable {
                continue;
            }
            // (each class once per rule, whichever of its groups matches)
            let mut made: Vec<ClassId> = Vec::new();
            for pseudo in rule.pseudo.iter() {
                if made.contains(&pseudo.class)
                    || pseudo.name.as_ref().is_some_and(|name| name.as_bytes() != self.reflection.class(pseudo.class).name.as_bytes())
                    || !selector::matches(state, self.reflection, &element, &pseudo.group, id, root)
                {
                    continue;
                }
                made.push(pseudo.class);
                let at = match pseudos.iter().position(|held| held.class == pseudo.class) {
                    Some(at) => at,
                    None => {
                        pseudos.push(Pseudo { class: pseudo.class, values: Vec::new() });
                        pseudos.len() - 1
                    }
                };
                let mut values = std::mem::take(&mut pseudos[at].values);
                Self::apply(self.engine, self.reflection, self.styled, &self.names, &mut self.warnings, state, rule, pseudo.class, &mut values);
                pseudos[at].values = values;
                if cascade.transitions {
                    match self.matched.pseudo.iter_mut().find(|(held, _)| *held == pseudo.class) {
                        Some((_, list)) => list.push(index),
                        None => self.matched.pseudo.push((pseudo.class, vec![index])),
                    }
                }
            }
        }
        self.scratch = candidates;
        pseudos.sort_unstable_by_key(|pseudo| pseudo.class);
        (own, pseudos)
    }

    /// The transition that moves `name` of `class` (an instance's own or a pseudo-instance's) given the rules that matched
    fn transition_for(&self, cascade: &Cascade, matched: &[u32], class: ClassId, name: NameId) -> Option<Timing> {
        let rules = matched.iter().map(|&index| &*cascade.rules[index as usize].transitions);
        let names = self.names;
        let corner = class == names.corner && names.corners.contains(&name);
        let held = transition::pick(
            rules,
            |held| {
                // (a UICorner's CornerRadius transition moves its corners)
                if corner && held == names.corner_radius {
                    return Some(name);
                }
                self.styled.target(self.reflection, class, held).map(|target| target.name)
            },
            name,
        )?;
        Timing::of(self.engine, &held)
    }

    /// The values the store keeps for one list of an instance (its own, or a pseudo-instance's) as the pass leaves them: `new` (what
    /// its rules resolve to) where nothing moves, else where a transition is (one starts where a value changed and a matching rule
    /// has a transition for it)
    #[allow(clippy::too_many_arguments)]
    fn settle(&mut self, state: &State, pass: &mut Pass, cascade: &Cascade, id: InstanceId, of: Option<ClassId>, matched: &[u32], old: &[(NameId, Value)], new: &mut Vec<(NameId, Value)>, now: f64) {
        let class = of.unwrap_or_else(|| state.dom.at(id).class);
        // (each name either list holds)
        let mut names: Vec<NameId> = old.iter().map(|(name, _)| *name).collect();
        for (name, _) in new.iter() {
            if old.binary_search_by_key(name, |(id, _)| *id).is_err() {
                names.push(*name);
            }
        }
        names.sort_unstable();
        for name in names {
            let key = (id, of, name);
            let running = pass.running.get(&key).map(|(_, running)| running);
            let shown = get(old, name);
            // (what it was going to: a running transition's end, else what it showed)
            let was = match running {
                Some(running) => running.to.as_ref(),
                None => shown,
            };
            let target = get(new, name).cloned();
            let same = match (was, target.as_ref()) {
                (Some(a), Some(b)) => a.same(b),
                (None, None) => true,
                _ => false,
            };
            if same {
                // (unchanged: a running transition goes on from where it is)
                if running.is_some() {
                    put(new, name, shown.cloned());
                }
                continue;
            }
            let default = || state.dom.defaults.get(class, name).cloned().unwrap_or(Value::Nil);
            match self.transition_for(cascade, matched, class, name) {
                Some(timing) => {
                    let current = shown.cloned().unwrap_or_else(default);
                    let end = target.clone().unwrap_or_else(default);
                    let next = match running {
                        Some(running) => running.retarget(current.clone(), target, &end, timing, now),
                        None => Running::new(id, of, name, current.clone(), target, timing, now),
                    };
                    pass.started += 1;
                    pass.running.insert(key, (pass.started, next));
                    put(new, name, Some(current));
                }
                None => {
                    pass.running.remove(&key);
                }
            }
        }
    }

    /// Restyles one instance: its values under `link` (None: out of reach), against what the store held
    fn restyle(&mut self, state: &State, pass: &mut Pass, id: InstanceId, link: Option<(InstanceId, InstanceId)>) {
        let class = state.dom.at(id).class;
        let mut resolved: Option<Rc<Cascade>> = None;
        let mut entry = match link {
            Some((link, root)) if self.styled.any(class) => {
                let sheet = pass.links.get(&link).copied().flatten();
                sheet.map(|sheet| {
                    let cascade = self.cascade(state, pass, sheet);
                    let (values, pseudo) = self.values(state, &cascade, id, root);
                    resolved = Some(cascade);
                    Entry { link, values, pseudo }
                })
            }
            _ => None,
        };
        // The common path (no transition can start or run): the new entry in the store's slot, one lookup
        let moving = !pass.running.is_empty() || resolved.as_ref().is_some_and(|cascade| cascade.transitions);
        if !moving {
            match entry {
                Some(entry) => match pass.store.entry(id) {
                    std::collections::hash_map::Entry::Occupied(mut slot) => {
                        let old = slot.insert(entry);
                        self.record(id, Some(&old), Some(slot.get()));
                    }
                    std::collections::hash_map::Entry::Vacant(slot) => {
                        let new = slot.insert(entry);
                        self.record(id, None, Some(new));
                    }
                },
                None => {
                    if let Some(old) = pass.store.remove(&id) {
                        self.record(id, Some(&old), None);
                    }
                }
            }
            return;
        }
        let old = pass.store.remove(&id);
        if old.is_none() && entry.is_none() {
            return;
        }
        let reach = old.as_ref().map(|old| old.link) != entry.as_ref().map(|new| new.link);
        // Transitions: an instance that stays in the link's reach moves to its changed values where a matching rule has a transition
        if let (false, Some(old), Some(new), Some(cascade)) = (reach, old.as_ref(), entry.as_mut(), resolved.as_ref()) {
            let now = state.sched.now;
            // (the matched rules values() kept, where the cascade has a transition)
            let matched = if cascade.transitions { std::mem::take(&mut self.matched) } else { Matched::default() };
            self.settle(state, pass, cascade, id, None, &matched.own, &old.values, &mut new.values, now);
            let empty: Vec<u32> = Vec::new();
            for at in 0..new.pseudo.len() {
                let class = new.pseudo[at].class;
                // (a pseudo-instance made now takes its values at once, as an instance entering reach does)
                let Some(before) = old.pseudo(class) else { continue };
                let rules = matched.pseudo.iter().find(|(held, _)| *held == class).map_or(&empty, |(_, list)| list);
                let mut values = std::mem::take(&mut new.pseudo[at].values);
                self.settle(state, pass, cascade, id, Some(class), rules, &before.values, &mut values, now);
                new.pseudo[at].values = values;
            }
            self.matched = matched;
        }
        // (what leaves reach, or a pseudo-instance that goes, stops moving)
        if !pass.running.is_empty() {
            let gone = match (&old, &entry) {
                (Some(old), Some(new)) => reach || old.pseudo.iter().any(|held| new.pseudo(held.class).is_none()),
                _ => true,
            };
            if gone {
                pass.running.retain(|key, _| key.0 != id || entry.as_ref().is_some_and(|new| !reach && new.values_of(key.1).is_some()));
            }
        }
        self.record(id, old.as_ref(), entry.as_ref());
        if let Some(entry) = entry {
            pass.store.insert(id, entry);
        }
    }

    /// What a restyle changed for one instance, from its old entry to its new one, into this pass's changes (merged into the one a
    /// transition's step made: the steps run first)
    fn record(&mut self, id: InstanceId, old: Option<&Entry>, new: Option<&Entry>) {
        let reach = old.map(|old| old.link) != new.map(|new| new.link);
        let empty: [(NameId, Value); 0] = [];
        let mut names: Vec<NameId> = Vec::new();
        diff(old.map_or(&empty[..], |old| &old.values[..]), new.map_or(&empty[..], |new| &new.values[..]), reach, &mut names);
        let mut pseudo: Vec<(ClassId, NameId)> = Vec::new();
        let none: [Pseudo; 0] = [];
        let (pseudo_before, pseudo_after) = (old.map_or(&none[..], |old| &old.pseudo[..]), new.map_or(&none[..], |new| &new.pseudo[..]));
        if !pseudo_before.is_empty() || !pseudo_after.is_empty() {
            let mut classes: Vec<ClassId> = pseudo_before.iter().chain(pseudo_after.iter()).map(|held| held.class).collect();
            classes.sort_unstable();
            classes.dedup();
            let mut scratch: Vec<NameId> = Vec::new();
            for class in classes {
                let a = pseudo_before.iter().find(|held| held.class == class);
                let b = pseudo_after.iter().find(|held| held.class == class);
                scratch.clear();
                // (a pseudo-instance made or gone: every value it has or had)
                let made_or_gone = a.is_none() || b.is_none();
                diff(a.map_or(&empty[..], |held| &held.values[..]), b.map_or(&empty[..], |held| &held.values[..]), reach || made_or_gone, &mut scratch);
                // (a layer hears a pseudo-instance made or gone as its Parent changing)
                if made_or_gone {
                    pseudo.push((class, crate::reflection::K::Parent as NameId));
                }
                pseudo.extend(scratch.iter().map(|&name| (class, name)));
            }
        }
        match if self.changed.is_empty() { None } else { self.changed.get(&id) } {
            Some(&index) => {
                let change = &mut self.changes[index];
                change.reach |= reach;
                for name in names {
                    if !change.names.contains(&name) {
                        change.names.push(name);
                    }
                }
                for held in pseudo {
                    if !change.pseudo.contains(&held) {
                        change.pseudo.push(held);
                    }
                }
            }
            None => self.changes.push(Change { id, reach, names, pseudo }),
        }
    }

    /// Restyles the instances below `root` (itself too): every one when `forced`, else those whose link's cascade changed
    fn walk(&mut self, state: &State, pass: &mut Pass, root: InstanceId, forced: bool) {
        if state.dom.get(root).is_none() {
            return;
        }
        let parent = state.dom.at(root).parent;
        let placed = styled_place(state, &self.names, root, self.game);
        let above = if placed { self.link_above(state, &pass.links, parent) } else { None };
        let mut stack: Vec<(InstanceId, Option<(InstanceId, InstanceId)>)> = vec![(root, above)];
        while let Some((id, mut link)) = stack.pop() {
            if placed
                && let Some(&first) = self.first_links.get(&id)
                && pass.links.get(&first).copied().flatten().is_some()
            {
                link = Some((first, id));
            }
            if (forced || link.is_some_and(|(link, _)| self.affected.contains(&link))) && self.visited.insert(id) {
                self.restyle(state, pass, id, link);
            }
            let children = &state.dom.at(id).children;
            for &child in children.iter().rev() {
                stack.push((child, link));
            }
        }
    }

    /// SelectorError of a rule as this pass composed it, set where it changed (Changed fires, deferred)
    fn selector_errors(&mut self, state: &mut State, rules: &[InstanceId]) {
        for &rule in rules {
            let Some(selector) = self.composed.get(&rule) else { continue };
            let text = selector.error.as_deref().unwrap_or("");
            let current = state.dom.raw_get(rule, self.names.selector_error);
            if !matches!(current, Some(Value::String(held)) if held.as_bytes() == text.as_bytes())
                && !(text.is_empty() && current.is_none())
            {
                let hooks = self.engine.hooks.borrow();
                core::raw_set(state, self.reflection, &hooks, rule, self.names.selector_error, Value::String(Str::from(text)));
            }
        }
    }
}

/// The pass (scheduler.rs: a client's at its frame's start, a server's after its resumptions): what changed since the last one
pub(crate) fn pass(engine: &Rc<Engine>) {
    let names = {
        let mut state = engine.state.borrow_mut();
        let state = &mut *state;
        let Some(names) = state.styles.names else { return };
        let live = state.dom.tracked_count(names.link) > 0;
        let queried = state.dom.tracked_count(names.query) > 0;
        let styles = &mut state.styles;
        if live != styles.pass.live {
            styles.pass.live = live;
            styles.pass.full = true;
        }
        if queried != styles.queries.live {
            styles.queries.live = queried;
            styles.queries.full = queried;
        }
        if styles.pass.calm() && styles.queries.calm() {
            return;
        }
        names
    };
    let _muted = crate::scheduler::Muted::raise(&engine.state.borrow().sched.muted);
    let server = engine.options.server();
    let warnings = {
        let mut state = engine.state.borrow_mut();
        let state = &mut *state;
        let mut pass = std::mem::take(&mut state.styles.pass);
        let styled = state.styles.styled.clone();
        let Some(styled) = styled else {
            state.styles.pass = pass;
            return;
        };
        let game = engine.world().game;
        // (the pseudo-instances' classes' defaults, which GetStyled and a transition read: made once, when styles are first used)
        if !pass.defaults {
            pass.defaults = true;
            for name in selector::PSEUDO_CLASSES {
                if let Some(class) = engine.reflection.class_id(name) {
                    state.dom.defaults.ensure(&engine.reflection, class);
                }
            }
        }
        let mut cx = Cx {
            engine,
            reflection: &engine.reflection,
            names,
            styled: &styled,
            game,
            first_links: FxHashMap::default(),
            affected: FxHashSet::default(),
            composed: FxHashMap::default(),
            warnings: Vec::new(),
            changes: Vec::new(),
            changed: FxHashMap::default(),
            visited: FxHashSet::default(),
            scratch: Vec::new(),
            matched: Matched::default(),
        };
        // (the transitions running step to this pass's time first: one this pass changes goes on from there, and one it starts
        // shows its start; measured, style_motion.luau "reversed after 6 frames" goes back from the 6th frame's 0.5)
        if !pass.running.is_empty() {
            step(&mut cx, state, &mut pass);
        }
        if pass.full || !pass.roots.is_empty() || !pass.sheets.is_empty() || !pass.selectors.is_empty() || pass.moved {
            run(&mut cx, state, &mut pass);
        }
        // (the events: deferred, held on a server for after its Heartbeat handlers, scheduler.rs)
        if server {
            state.sched.hold(true);
        }
        // The queries: IsActive at this pass, the `@Name` matches it changed at the next
        if !state.styles.queries.calm() {
            let mut queries = std::mem::take(&mut state.styles.queries);
            if queries.device.is_none() {
                queries.device = Some(super::query::Device::of(&engine.profile(), state, &engine.reflection));
            }
            let (restyle, set) = super::query::check(state, &engine.reflection, &names, game, server, &mut queries);
            state.styles.queries = queries;
            if pass.live {
                pass.roots.extend(restyle);
            }
            if !set.is_empty() {
                let hooks = engine.hooks.borrow();
                // (each side's own: no replication, the pass's hook passes it by)
                state.styled_write = true;
                for (query, active) in set {
                    core::raw_set(state, &engine.reflection, &hooks, query, names.is_active, Value::Bool(active));
                }
                state.styled_write = false;
            }
        }
        let selectors: Vec<InstanceId> = cx.composed.keys().copied().collect();
        cx.selector_errors(state, &selectors);
        deliver(engine, state, &cx.changes, server);
        if server {
            state.sched.hold(false);
        }
        pass.full = false;
        pass.moved = false;
        state.styles.pass = pass;
        std::mem::take(&mut cx.warnings)
    };
    for warning in warnings {
        engine.output("warn", warning, None);
    }
}

/// The names whose styled value differs between two lists (every one either holds where `all`) into `out`
fn diff(before: &[(NameId, Value)], after: &[(NameId, Value)], all: bool, out: &mut Vec<NameId>) {
    for (name, value) in before {
        if all || get(after, *name).is_none_or(|now| !now.same(value)) {
            out.push(*name);
        }
    }
    for (name, _) in after {
        if (all || get(before, *name).is_none()) && !out.contains(name) {
            out.push(*name);
        }
    }
}

/// Steps the running transitions to the pass's time, in the order they started; the values they move are this pass's changes
fn step(cx: &mut Cx, state: &State, pass: &mut Pass) {
    let now = state.sched.now;
    let mut order: Vec<(u64, RunKey)> = pass.running.iter().map(|(key, (seq, _))| (*seq, *key)).collect();
    order.sort_unstable_by_key(|(seq, _)| *seq);
    for (_, key) in order {
        let (id, of, name) = key;
        let Some((_, running)) = pass.running.get_mut(&key) else { continue };
        let (value, done) = running.step(cx.engine, state, now);
        let gone = done && running.to.is_none();
        let Some(values) = pass.store.get_mut(&id).and_then(|entry| entry.values_of_mut(of)) else {
            pass.running.remove(&key);
            continue;
        };
        let changed = get(values, name).is_none_or(|held| !held.same(&value));
        put(values, name, if gone { None } else { Some(value) });
        if done {
            pass.running.remove(&key);
        }
        if changed {
            let change = cx.change(id);
            match of {
                None if !change.names.contains(&name) => change.names.push(name),
                Some(class) if !change.pseudo.contains(&(class, name)) => change.pseudo.push((class, name)),
                _ => {}
            }
        }
    }
}

fn run(cx: &mut Cx, state: &mut State, pass: &mut Pass) {
    let full = pass.full;
    let roots = std::mem::take(&mut pass.roots);
    let sheets = std::mem::take(&mut pass.sheets);
    let selectors = std::mem::take(&mut pass.selectors);
    let names = cx.names;
    // Each parent's first link child, and each link's sheet now
    let links = state.dom.instances_of_class(names.link);
    for &link in &links {
        let Some(parent) = state.dom.at(link).parent else { continue };
        let place = state.dom.sibling_place(link);
        cx.first_links
            .entry(parent)
            .and_modify(|first| {
                if place < state.dom.sibling_place(*first) {
                    *first = link;
                }
            })
            .or_insert(link);
    }
    let mut extra_roots: Vec<InstanceId> = Vec::new();
    let check_links = full || pass.moved || !sheets.is_empty() || !roots.is_empty();
    if check_links {
        let mut now: FxHashMap<InstanceId, Option<InstanceId>> = FxHashMap::default();
        for &link in &links {
            let sheet = link_sheet(state, &names, link, cx.game);
            if pass.links.get(&link) != Some(&sheet)
                && let Some(parent) = state.dom.at(link).parent
            {
                extra_roots.push(parent);
            }
            now.insert(link, sheet);
        }
        pass.links = now;
    }
    // The cascades: those holding a changed sheet, or a sheet that left or entered the DataModel, are made again
    if full {
        pass.cascades.clear();
    } else if !sheets.is_empty() || pass.moved {
        let game = cx.game;
        pass.cascades.retain(|_, cascade| {
            !cascade.members.iter().any(|&(sheet, inside)| sheets.contains(&sheet) || (state.dom.get(sheet).is_some_and(|_| in_data_model(state, sheet, game)) != inside))
        });
    }
    // (a link whose cascade is made now restyles what it reaches)
    let linked: Vec<(InstanceId, InstanceId)> = pass.links.iter().filter_map(|(&link, sheet)| sheet.map(|sheet| (link, sheet))).collect();
    for (link, sheet) in linked {
        if !pass.cascades.contains_key(&sheet) {
            cx.cascade(state, pass, sheet);
            cx.affected.insert(link);
        }
    }
    // Every instance a link reaches on a full pass (and those the store held, which may have left)
    if full {
        let mut tops: Vec<InstanceId> = cx.first_links.keys().copied().collect();
        tops.retain(|&parent| {
            let mut at = state.dom.at(parent).parent;
            while let Some(here) = at {
                if cx.first_links.contains_key(&here) {
                    return false;
                }
                at = state.dom.at(here).parent;
            }
            true
        });
        for top in tops {
            cx.walk(state, pass, top, true);
        }
        let held: Vec<InstanceId> = pass.store.keys().copied().collect();
        for id in held {
            if !cx.visited.contains(&id) {
                cx.walk(state, pass, id, true);
            }
        }
    } else {
        for root in roots.iter().copied().chain(extra_roots) {
            cx.walk(state, pass, root, true);
        }
        let affected: Vec<InstanceId> = cx.affected.iter().copied().collect();
        for link in affected {
            if let Some(parent) = state.dom.get(link).and_then(|instance| instance.parent) {
                cx.walk(state, pass, parent, false);
            }
        }
    }
    // SelectorError of the rules written, and of the rules nested in them, that no cascade composed
    for rule in selectors {
        let mut stack = vec![rule];
        while let Some(at) = stack.pop() {
            if state.dom.get(at).is_none_or(|instance| instance.class != names.rule) {
                continue;
            }
            let mut rules = std::mem::take(&mut pass.rules);
            cx.selector(state, &mut rules, at);
            pass.rules = rules;
            stack.extend(rules_of(state, at));
        }
    }
}

/// The pass's signals and the layers' hooks (hooks.property_changed with State::styled_write raised, on a client; a
/// pseudo-instance's value with State::styled_pseudo its class)
fn deliver(engine: &Engine, state: &mut State, changes: &[Change], server: bool) {
    let Some(names) = state.styles.names else { return };
    for change in changes {
        let id = change.id;
        if state.dom.get(id).is_none() {
            continue;
        }
        core::fire_event(state, id, names.styled_changed, Vec::new());
        let signals: Vec<(NameId, crate::signal::SignalId)> = match state.dom.at(id).cold().signals.as_ref() {
            Some(signals) if !signals.styled.is_empty() => signals.styled.clone(),
            _ => Vec::new(),
        };
        for (name, signal) in signals {
            let class = state.dom.at(id).class;
            let target = state.styles.styled.as_ref().and_then(|styled| styled.target(&engine.reflection, class, name)).map_or(name, |target| target.name);
            if change.reach || change.names.contains(&super::view(&names, class, target)) {
                core::fire(state, signal, Vec::new());
            }
        }
    }
    if server {
        return;
    }
    let hooks = engine.hooks.borrow();
    state.styled_write = true;
    for change in changes {
        if state.dom.get(change.id).is_none() {
            continue;
        }
        for &name in &change.names {
            hooks.run_property_changed(state, change.id, name);
        }
        for &(class, name) in &change.pseudo {
            state.styled_pseudo = Some(class);
            hooks.run_property_changed(state, change.id, name);
        }
        state.styled_pseudo = None;
    }
    state.styled_write = false;
}
