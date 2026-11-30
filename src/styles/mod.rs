//! Styles: the StyleSheets, StyleRules, StyleDerives, StyleLinks and StyleQueries a client styles its GUI with, as data (what
//! resolves them into styled values is not here yet).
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
//! - Nothing here runs per frame, and a run with no style instance pays one class test in the hierarchy hook.

mod codec;
mod lists;
mod rules;
#[cfg(test)]
mod tests;

use std::rc::Rc;

use rustc_hash::{FxHashMap, FxHashSet};

use crate::{ClassId, Engine, InstanceId, NameId, services::Behaviors};

#[allow(unused_imports)]
pub(crate) use codec::{DEFAULT_TRANSITION, Held, Table, Transition, Transitions};
#[allow(unused_imports)]
pub(crate) use lists::{base_of, derives_of, rules_of};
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
}

/// Installs the style classes' behaviours and the hooks that keep their lists.
pub fn install(engine: &Rc<Engine>, behaviors: &mut Behaviors) {
    let reflection = &engine.reflection;
    let (
        Some(rule),
        Some(sheet),
        Some(derive),
        Some(query),
        Some(folder),
        Some(properties),
        Some(transitions),
        Some(conditions),
        Some(priority),
        Some(style_sheet),
        Some(rules_changed),
    ) = (
        reflection.class_id("StyleRule"),
        reflection.class_id("StyleSheet"),
        reflection.class_id("StyleDerive"),
        reflection.class_id("StyleQuery"),
        reflection.class_id("Folder"),
        reflection.name_id("PropertiesSerialize"),
        reflection.name_id("PropertyTransitionsSerialize"),
        reflection.name_id("ConditionsSerialize"),
        reflection.name_id("Priority"),
        reflection.name_id("StyleSheet"),
        reflection.name_id("StyleRulesChanged"),
    )
    else {
        return;
    };
    let Some(base) = reflection.class_id("StyleBase") else { return };
    let names = Names { rule, sheet, derive, query, folder, properties, transitions, conditions, priority, style_sheet, rules_changed };
    engine.state.borrow_mut().styles.names = Some(names);
    {
        let mut hooks = engine.hooks.borrow_mut();
        hooks.hierarchy_changed.push(Box::new(lists::moved));
        hooks.instance_freed.push(Box::new(|state, id| {
            let styles = &mut state.styles;
            if !styles.entered.is_empty() || !styles.stray.is_empty() {
                styles.entered.remove(&id);
                styles.stray.remove(&id);
            }
        }));
        hooks.add_property_hook_for(&[priority], Box::new(lists::priority_changed));
    }
    lists::install(engine, behaviors, &names, base);
    rules::install(engine, behaviors, &names);
}
