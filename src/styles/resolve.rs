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
    codec::{self, Held},
    lists::{derives_of, rules_of},
    selector::{self, Element, Group, Selector},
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

/// A rule as a cascade applies it
pub(crate) struct Compiled {
    pub rule: InstanceId,
    /// The groups that style the matched instance (a pseudo-instance's are not emulated yet)
    pub groups: Box<[Group]>,
    pub props: Box<[Prop]>,
}

/// A linked sheet's rules in cascade order, indexed by what their groups' last segment names
#[derive(Default)]
pub(crate) struct Cascade {
    /// The sheets it read and whether each was in the DataModel then (a move of one outside the pass's hooks drops it)
    pub members: Vec<(InstanceId, bool)>,
    pub rules: Vec<Compiled>,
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
            for group in rule.groups.iter() {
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
}

/// An instance's styled values and the link they came from
#[derive(Clone, Debug)]
pub(crate) struct Entry {
    pub link: InstanceId,
    /// By name id
    pub values: Vec<(NameId, Value)>,
}

impl Entry {
    pub fn get(&self, name: NameId) -> Option<&Value> {
        self.values.binary_search_by_key(&name, |(id, _)| *id).ok().map(|index| &self.values[index].1)
    }
}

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
}

impl Pass {
    /// Whether the pass has anything to do (the per-frame check, after [`Pass::live`] is current)
    pub fn calm(&self) -> bool {
        !self.full && self.roots.is_empty() && self.sheets.is_empty() && self.selectors.is_empty() && !self.moved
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
    visited: FxHashSet<InstanceId>,
    scratch: Vec<u32>,
}

/// What the pass did to one instance: the names whose styled value changed (every one it had or has when it entered or left reach)
struct Change {
    id: InstanceId,
    reach: bool,
    names: Vec<NameId>,
}

impl Cx<'_> {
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
        let groups: Box<[Group]> = if selector.valid { selector.groups.iter().filter(|group| !group.pseudo()).cloned().collect() } else { Box::new([]) };
        if !groups.is_empty() {
            let props = props
                .iter()
                .map(|(written, value)| Prop {
                    written: written.clone(),
                    name: self.reflection.name_id_bytes(written.as_bytes()),
                    value: Self::resolve_token(state, &scope, value),
                })
                .collect();
            out.rules.push(Compiled { rule, groups, props });
        }
        ancestors.push(rule);
        for nested in rules_of(state, rule) {
            self.compile(state, rules, nested, sheet_scope, ancestors, out);
        }
        ancestors.pop();
    }

    /// The styled values of `id` (of `class`) under `link`'s sheet, with scope root `root`
    fn values(&mut self, state: &State, cascade: &Cascade, id: InstanceId, root: InstanceId) -> Vec<(NameId, Value)> {
        let instance = state.dom.at(id);
        let class = instance.class;
        let mut candidates = std::mem::take(&mut self.scratch);
        cascade.candidates(self.reflection, class, &instance.name, &instance.cold().tags, &mut candidates);
        let element = States { names: &self.names, reflection: self.reflection };
        let mut out: Vec<(NameId, Value)> = Vec::new();
        for &index in &candidates {
            let rule = &cascade.rules[index as usize];
            if !rule.groups.iter().any(|group| selector::matches(state, self.reflection, &element, group, id, root)) {
                continue;
            }
            for prop in rule.props.iter() {
                let Some(name) = prop.name else { continue };
                let Some(target) = self.styled.target(self.reflection, class, name) else { continue };
                let Some(info) = self.reflection.class_property(class, target.name) else { continue };
                let cast = match target.legacy.and_then(|legacy| self.reflection.class_property(class, legacy)) {
                    Some(legacy) => cast::cast_legacy(self.engine, legacy, info, &prop.value),
                    None => cast::cast(self.engine, info, &prop.value),
                };
                match cast {
                    Cast::Value(value) => match out.iter_mut().find(|(held, _)| *held == target.name) {
                        Some(slot) => slot.1 = value,
                        None => out.push((target.name, value)),
                    },
                    Cast::Failed(reason) => self.warnings.push(format!(
                        "Failed to apply StyleRule property '{}' from '{}': {reason}",
                        prop.written,
                        state.dom.at(rule.rule).name
                    )),
                    Cast::Refused => {}
                }
            }
        }
        self.scratch = candidates;
        out.sort_unstable_by_key(|(name, _)| *name);
        out
    }

    /// Restyles one instance: its values under `link` (None: out of reach), against what the store held
    fn restyle(&mut self, state: &State, pass: &mut Pass, id: InstanceId, link: Option<(InstanceId, InstanceId)>) {
        let class = state.dom.at(id).class;
        let entry = match link {
            Some((link, root)) if self.styled.any(class) => {
                let sheet = pass.links.get(&link).copied().flatten();
                sheet.map(|sheet| {
                    let cascade = self.cascade(state, pass, sheet);
                    Entry { link, values: self.values(state, &cascade, id, root) }
                })
            }
            _ => None,
        };
        let old = match &entry {
            Some(entry) => pass.store.insert(id, entry.clone()),
            None => pass.store.remove(&id),
        };
        if old.is_none() && entry.is_none() {
            return;
        }
        let reach = old.as_ref().map(|old| old.link) != entry.as_ref().map(|new| new.link);
        let mut names: Vec<NameId> = Vec::new();
        let empty: [(NameId, Value); 0] = [];
        let before = old.as_ref().map_or(&empty[..], |old| &old.values[..]);
        let after = entry.as_ref().map_or(&empty[..], |new| &new.values[..]);
        for (name, value) in before {
            if reach || after.binary_search_by_key(name, |(id, _)| *id).map_or(true, |index| !after[index].1.same(value)) {
                names.push(*name);
            }
        }
        for (name, _) in after {
            if (reach || before.binary_search_by_key(name, |(id, _)| *id).is_err()) && !names.contains(name) {
                names.push(*name);
            }
        }
        self.changes.push(Change { id, reach, names });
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
        let Some(names) = state.styles.names else { return };
        let live = state.dom.tracked_count(names.link) > 0;
        let pass = &mut state.styles.pass;
        if live != pass.live {
            pass.live = live;
            pass.full = true;
        }
        if pass.calm() {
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
            visited: FxHashSet::default(),
            scratch: Vec::new(),
        };
        run(&mut cx, state, &mut pass);
        // (the events: deferred, held on a server for after its Heartbeat handlers, scheduler.rs)
        if server {
            state.sched.hold(true);
        }
        let selectors: Vec<InstanceId> = cx.composed.keys().copied().collect();
        cx.selector_errors(state, &selectors);
        deliver(engine, state, &pass, &cx.changes, server);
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

/// The pass's signals and the layers' hooks (hooks.property_changed with State::styled_write raised, on a client)
fn deliver(engine: &Engine, state: &mut State, pass: &Pass, changes: &[Change], server: bool) {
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
            if change.reach || change.names.contains(&target) {
                core::fire(state, signal, Vec::new());
            }
        }
    }
    let _ = pass;
    if server {
        return;
    }
    let hooks = engine.hooks.borrow();
    state.styled_write = true;
    for change in changes {
        for &name in &change.names {
            if state.dom.get(change.id).is_some() {
                hooks.run_property_changed(state, change.id, name);
            }
        }
    }
    state.styled_write = false;
}
