//! Styles: the StyleSheets, StyleRules, StyleDerives, StyleLinks and StyleQueries a client styles its GUI with, and the style pass
//! that resolves them into the styled values GetStyled reads.
//!
//! Measured in a 0.747 playing client and its server (roblox-sim, script identity 2; tools/parity/probes/style_*.luau, twice on
//! each side; docs/engine.md "Styles"):
//!
//! - A rule's values, its transitions and a query's conditions are tables kept as the blobs a model file holds them in
//!   ([`codec`]): `StyleRule.PropertiesSerialize`, `StyleRule.PropertyTransitionsSerialize` and `StyleQuery.ConditionsSerialize`,
//!   stored as the instance's own values (as Path2D keeps its points), so a model file, a clone and replication carry them. Each
//!   call reads its blob and a change writes it again ([`rules`]).
//! - A StyleBase's rule list ([`rules_of`]) is the rules whose nearest ancestor that is no Folder is the sheet or rule, ordered
//!   by Priority, then by when each entered the list; a StyleSheet's derives ([`derives_of`]) likewise ([`lists`]).
//! - Once a frame the style pass ([`resolve`]) gives each instance a link reaches the values its rules resolve to: the selectors
//!   ([`selector`]), the cascade, tokens and casts ([`cast`]). A property read still reads the own value; GetStyled reads the own
//!   value where it differs from the class default, else the styled one ([`get_styled`]), and so does [`styled`] for a layer.
//! - GuiState is NonInteractable while the object or a GuiObject above it is not Interactable, else what a layer's input set
//!   (Hover, Press) or Idle ([`gui_state`]); a change of Interactable fires Changed "GuiState" before its own.
//! - A run with no StyleLink runs no pass: each hook costs one branch and a frame one count.

mod cast;
mod codec;
mod lists;
mod resolve;
mod rules;
mod selector;
#[cfg(test)]
mod tests;

use std::rc::Rc;

use rustc_hash::{FxHashMap, FxHashSet};

use crate::{ClassId, Engine, Hooks, InstanceId, NameId, Reflection, State, instance as core, reflection::EnumItemId, services::Behaviors, value::Value};

#[allow(unused_imports)]
pub(crate) use codec::{DEFAULT_TRANSITION, Held, Table, Transition, Transitions};
#[allow(unused_imports)]
pub(crate) use lists::{base_of, derives_of, rules_of};
pub(crate) use resolve::pass;
#[allow(unused_imports)]
pub(crate) use rules::{conditions, properties, transitions};

/// The style classes and members, by id
#[derive(Clone, Copy, Debug)]
pub(crate) struct Names {
    pub rule: ClassId,
    pub sheet: ClassId,
    pub derive: ClassId,
    pub query: ClassId,
    pub folder: ClassId,
    pub link: ClassId,
    pub gui_object: ClassId,
    /// The services whose descendants may be styled: the Workspace, StarterGui, Lighting and Players
    pub places: [ClassId; 4],
    /// StyleRule.PropertiesSerialize
    pub properties: NameId,
    /// StyleRule.PropertyTransitionsSerialize
    pub transitions: NameId,
    /// StyleQuery.ConditionsSerialize
    pub conditions: NameId,
    /// StyleRule.Priority and StyleDerive.Priority
    pub priority: NameId,
    /// StyleDerive.StyleSheet (and StyleLink.StyleSheet)
    pub style_sheet: NameId,
    /// StyleBase.StyleRulesChanged
    pub rules_changed: NameId,
    pub selector: NameId,
    pub selector_error: NameId,
    /// Instance.StyledPropertiesChanged
    pub styled_changed: NameId,
    pub interactable: NameId,
    pub gui_state: NameId,
    pub name: NameId,
    /// GuiState's NonInteractable and Idle
    pub non_interactable: EnumItemId,
    pub idle: EnumItemId,
}

/// What the engine keeps of styles beside the instances' own values ([`State::styles`])
#[derive(Default)]
pub struct Styles {
    /// The style classes' ids (None: the reflection has no styles)
    pub(crate) names: Option<Names>,
    /// When each rule and derive last moved, and each Folder last moved into or out of a sheet or rule, by a count of such moves: the
    /// order rules entered their lists in. None for one that has not moved since it was made, loaded or copied (it entered with its
    /// tree, in the tree's order).
    entered: FxHashMap<InstanceId, u64>,
    moves: u64,
    /// Rules SetStyleRules left out of their base's list though they stayed its children (until they move)
    stray: FxHashSet<InstanceId>,
    /// The styled properties of each class
    pub(crate) styled: Option<Rc<cast::Styled>>,
    /// The pass's changes, store and caches
    pub(crate) pass: resolve::Pass,
}

/// Installs the style classes' behaviours and the hooks that keep their lists and note what the pass takes.
pub(crate) fn install(engine: &Rc<Engine>, behaviors: &mut Behaviors) {
    let reflection = &engine.reflection;
    let class = |name: &str| reflection.class_id(name);
    let id = |name: &str| reflection.name_id(name);
    let (
        Some(rule),
        Some(sheet),
        Some(derive),
        Some(query),
        Some(folder),
        Some(link),
        Some(gui_object),
        Some(properties),
        Some(transitions),
        Some(conditions),
        Some(priority),
        Some(style_sheet),
        Some(rules_changed),
    ) = (
        class("StyleRule"),
        class("StyleSheet"),
        class("StyleDerive"),
        class("StyleQuery"),
        class("Folder"),
        class("StyleLink"),
        class("GuiObject"),
        id("PropertiesSerialize"),
        id("PropertyTransitionsSerialize"),
        id("ConditionsSerialize"),
        id("Priority"),
        id("StyleSheet"),
        id("StyleRulesChanged"),
    )
    else {
        return;
    };
    let (Some(selector), Some(selector_error), Some(styled_changed), Some(interactable), Some(gui_state), Some(name)) =
        (id("Selector"), id("SelectorError"), id("StyledPropertiesChanged"), id("Interactable"), id("GuiState"), id("Name"))
    else {
        return;
    };
    let (Some(non_interactable), Some(idle)) = (reflection.enum_item("GuiState", "NonInteractable"), reflection.enum_item("GuiState", "Idle")) else { return };
    let (Some(workspace), Some(starter_gui), Some(lighting), Some(players)) = (class("Workspace"), class("StarterGui"), class("Lighting"), class("Players")) else { return };
    let Some(base) = class("StyleBase") else { return };
    let names = Names {
        rule,
        sheet,
        derive,
        query,
        folder,
        link,
        gui_object,
        places: [workspace, starter_gui, lighting, players],
        properties,
        transitions,
        conditions,
        priority,
        style_sheet,
        rules_changed,
        selector,
        selector_error,
        styled_changed,
        interactable,
        gui_state,
        name,
        non_interactable,
        idle,
    };
    {
        let mut state = engine.state.borrow_mut();
        state.styles.names = Some(names);
        state.styles.styled = Some(Rc::new(cast::Styled::load(reflection)));
        // (the dom counts StyleLinks from here on, whatever makes them: the pass's per-frame check)
        state.dom.count_of_class(link);
    }
    {
        let mut hooks = engine.hooks.borrow_mut();
        hooks.hierarchy_changed.push(Box::new(lists::moved));
        hooks.hierarchy_changed.push(Box::new(moved));
        hooks.instance_freed.push(Box::new(|state, id| {
            let styles = &mut state.styles;
            if !styles.entered.is_empty() || !styles.stray.is_empty() {
                styles.entered.remove(&id);
                styles.stray.remove(&id);
            }
            if styles.pass.live || !styles.pass.store.is_empty() || !styles.pass.rules.is_empty() {
                styles.pass.freed(id);
            }
        }));
        hooks.add_property_hook_for(&[priority, name, selector, properties, style_sheet, interactable, gui_state], Box::new(property_changed));
    }
    lists::install(engine, behaviors, &names, base);
    rules::install(engine, behaviors, &names);
    install_gui_state(behaviors, &names);
}

/// The StyleSheet a rule, a Folder of one or a sheet's derive is in (walking up past rules and Folders); a sheet is its own
fn top_sheet(state: &State, names: &Names, mut at: Option<InstanceId>) -> Option<InstanceId> {
    while let Some(here) = at {
        let instance = state.dom.get(here)?;
        if instance.class == names.sheet {
            return Some(here);
        }
        if instance.class != names.rule && instance.class != names.folder && instance.class != names.derive {
            return None;
        }
        at = instance.parent;
    }
    None
}

/// The hierarchy hook: what a move changes for the pass (one branch while no link exists)
fn moved(state: &mut State, id: InstanceId, old: Option<InstanceId>, new: Option<InstanceId>) {
    if !state.styles.pass.live {
        return;
    }
    let Some(names) = state.styles.names else { return };
    let class = state.dom.at(id).class;
    let (from, to) = if class == names.rule || class == names.derive || class == names.folder {
        (top_sheet(state, &names, old), top_sheet(state, &names, new))
    } else {
        (None, None)
    };
    let pass = &mut state.styles.pass;
    pass.moved = true;
    if class == names.link {
        pass.roots.extend(old);
        pass.roots.extend(new);
    } else if class == names.sheet {
        pass.sheets.insert(id);
    } else if from.is_some() || to.is_some() {
        pass.sheets.extend(from);
        pass.sheets.extend(to);
        if class == names.rule {
            pass.selectors.insert(id);
        }
    } else if class == names.rule {
        pass.selectors.insert(id);
    } else {
        pass.roots.insert(id);
    }
}

/// The keyed property hook: Priority's list order, and what a change of a name, a selector, a rule's values, a link's or derive's
/// sheet, Interactable or GuiState changes for the pass (a styled value the pass itself set is left out: State::styled_write)
fn property_changed(state: &mut State, id: InstanceId, name: NameId) {
    let Some(names) = state.styles.names else { return };
    if name == names.priority {
        lists::priority_changed(state, id, name);
    }
    if !state.styles.pass.live || state.styled_write {
        return;
    }
    let instance = state.dom.at(id);
    let (class, parent) = (instance.class, instance.parent);
    if name == names.name {
        // (a style instance's name changes nothing: a rule's names only its warnings)
        if class != names.rule && class != names.sheet && class != names.derive && class != names.link && class != names.folder && class != names.query {
            state.styles.pass.roots.insert(id);
        }
    } else if name == names.style_sheet {
        if class == names.link {
            state.styles.pass.roots.extend(parent);
        } else if class == names.derive {
            let sheet = top_sheet(state, &names, parent);
            state.styles.pass.sheets.extend(sheet);
        }
    } else if name == names.interactable || name == names.gui_state {
        state.styles.pass.roots.insert(id);
    } else if class == names.rule || class == names.derive {
        let sheet = top_sheet(state, &names, Some(id));
        let pass = &mut state.styles.pass;
        pass.sheets.extend(sheet);
        if name == names.selector {
            pass.selectors.insert(id);
        }
    }
}

/// A rule's values were set (SetProperty, SetProperties), changed or not: the instances its sheet styles restyle (rules.rs)
pub(crate) fn values_set(state: &mut State, rule: InstanceId) {
    if !state.styles.pass.live {
        return;
    }
    let Some(names) = state.styles.names else { return };
    let sheet = top_sheet(state, &names, Some(rule));
    state.styles.pass.sheets.extend(sheet);
}

/// A tag added or removed (instance.rs add_tag, remove_tag): the instance and its descendants restyle
pub(crate) fn tag_changed(state: &mut State, id: InstanceId) {
    if state.styles.pass.live {
        state.styles.pass.roots.insert(id);
    }
}

/// An attribute changed (instance.rs set_attribute): a rule's or a sheet's is a token, and the sheet's instances restyle
pub(crate) fn attribute_changed(state: &mut State, id: InstanceId) {
    if !state.styles.pass.live {
        return;
    }
    let Some(names) = state.styles.names else { return };
    let class = state.dom.at(id).class;
    if class == names.rule || class == names.sheet {
        let sheet = top_sheet(state, &names, Some(id));
        state.styles.pass.sheets.extend(sheet);
    }
}

/// Whether a GuiObject `id` is not Interactable, or one above it is not
fn non_interactable(state: &State, names: &Names, reflection: &Reflection, id: InstanceId) -> bool {
    let mut at = Some(id);
    while let Some(here) = at {
        let instance = state.dom.at(here);
        if reflection.class(instance.class).is_a(names.gui_object) && state.dom.raw_get(here, names.interactable).and_then(Value::as_bool) == Some(false) {
            return true;
        }
        at = instance.parent;
    }
    false
}

/// A GuiObject's GuiState: NonInteractable while it or a GuiObject above it is not Interactable (whether shown or not), else the
/// state a layer's input stored (Hover, Press) or Idle. Measured in a 0.747 playing client and its server (roblox-sim, script
/// identity 2; tools/parity/probes/style_gui_state.luau, style_reach.luau, twice on each side): a TextLabel in a Frame that is
/// not Interactable is NonInteractable, and so is a hidden object that is not, or one in a hidden Frame.
pub(crate) fn gui_state(state: &State, reflection: &Reflection, names: &Names, id: InstanceId) -> EnumItemId {
    if non_interactable(state, names, reflection, id) {
        return names.non_interactable;
    }
    match state.dom.raw_get(id, names.gui_state) {
        Some(Value::EnumItem(item)) if *item != names.non_interactable => *item,
        _ => names.idle,
    }
}

/// GuiState's getter (the core's; a GUI layer's input may install its own over it)
fn install_gui_state(behaviors: &mut Behaviors, names: &Names) {
    let names = *names;
    behaviors.add_getter(
        names.gui_object,
        names.gui_state,
        crate::services::getter(move |lua, engine, id| {
            let item = gui_state(&engine.state.borrow(), &engine.reflection, &names, id);
            Ok(crate::lua::enum_item_value(lua, engine, item)?)
        }),
    );
}

/// Before a change of `name` notifies (instance.rs notify_changed): a change of a GuiObject's Interactable changes the GuiState of it
/// and of the GuiObjects below it no further one holds back, each firing Changed "GuiState" before Interactable's own (measured,
/// tools/parity/probes/style_signals.luau "Interactable true": GuiState, then Interactable)
pub(crate) fn before_changed(state: &mut State, reflection: &Reflection, hooks: &Hooks, id: InstanceId, name: NameId, old: Option<&Value>) {
    // (every changed write passes here: one compare for any other property)
    if state.styles.names.as_ref().is_none_or(|names| names.interactable != name) {
        return;
    }
    let Some(names) = state.styles.names else { return };
    if !reflection.class(state.dom.at(id).class).is_a(names.gui_object) {
        return;
    }
    let now = state.dom.raw_get(id, names.interactable).and_then(Value::as_bool).unwrap_or(true);
    let was = old.and_then(Value::as_bool).unwrap_or(true);
    if now == was || state.dom.at(id).parent.is_some_and(|parent| non_interactable(state, &names, reflection, parent)) {
        return;
    }
    // (the object, then each GuiObject below it whose own Interactable does not keep it NonInteractable either way)
    let mut flipped = vec![id];
    let mut stack: Vec<InstanceId> = state.dom.at(id).children.iter().rev().copied().collect();
    while let Some(at) = stack.pop() {
        let instance = state.dom.at(at);
        if reflection.class(instance.class).is_a(names.gui_object) {
            if state.dom.raw_get(at, names.interactable).and_then(Value::as_bool) == Some(false) {
                continue;
            }
            flipped.push(at);
        }
        stack.extend(state.dom.at(at).children.iter().rev().copied());
    }
    for at in flipped {
        core::notify_changed(state, reflection, hooks, at, names.gui_state, None);
    }
}

/// What GetStyled reads for property `name` of `id` (lua/instance.rs): Some(value) for a styled property (the own value where it
/// differs from the class default, else the styled one, else the default; a legacy name's view of it), None for any other property
/// (read as a script reads it)
pub(crate) fn get_styled(state: &State, reflection: &Reflection, hooks: &Hooks, id: InstanceId, name: NameId) -> Option<Option<Value>> {
    let styled = state.styles.styled.as_ref()?;
    let class = state.dom.at(id).class;
    let target = styled.target(reflection, class, name)?;
    let value = own_or_styled(state, id, target.name).cloned();
    Some(match target.legacy {
        None => value,
        Some(legacy) => {
            let views = hooks.derived.views_for(reflection, class, target.name);
            views.iter().find(|view| view.name == legacy).map(|view| (view.read)(value.as_ref()))
        }
    })
}

/// The own value of `name` where it differs from the class default, else the styled value, else the default
fn own_or_styled(state: &State, id: InstanceId, name: NameId) -> Option<&Value> {
    let instance = state.dom.at(id);
    let default = state.dom.defaults.get(instance.class, name);
    if let Some(own) = instance.stored(name)
        && !default.is_some_and(|default| default.same(own))
        && !own.is_nil()
    {
        return Some(own);
    }
    state.styles.pass.store.get(&id).and_then(|entry| entry.get(name)).or(default)
}

/// For a layer (a GUI host): the styled value GetStyled reads for property `name` of `id`, where a style gives it: None where the own value
/// differs from the class default (the own value applies), where no rule styles it, and for a name that is no styled property.
///
/// ```ignore
/// let bt = styles::styled(state, id, K::BackgroundTransparency as NameId).or(state.dom.raw_get(id, K::BackgroundTransparency as NameId));
/// ```
pub fn styled(state: &State, id: InstanceId, name: NameId) -> Option<&Value> {
    let entry = state.styles.pass.store.get(&id)?;
    let value = entry.get(name)?;
    let instance = state.dom.at(id);
    match instance.stored(name) {
        Some(own) if !own.is_nil() && !state.dom.defaults.get(instance.class, name).is_some_and(|default| default.same(own)) => None,
        _ => Some(value),
    }
}

/// Whether a link reaches `id` as the last pass found it (the extra a styled instance's calls cost: cost.rs)
pub(crate) fn reached(state: &State, id: InstanceId) -> bool {
    !state.styles.pass.store.is_empty() && state.styles.pass.store.contains_key(&id)
}
