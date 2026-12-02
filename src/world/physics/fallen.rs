use crate::{Engine, InstanceId, NameId, Reflection, State};
use super::body::Bodies;

pub(super) struct FallenParts {
    plane: Option<(NameId, NameId)>,
    pub parts: Vec<InstanceId>,
}

impl FallenParts {
    pub fn new(reflection: &Reflection) -> Self {
        Self {
            plane: reflection.name_id("FallHeightEnabled").zip(reflection.name_id("FallenPartsDestroyHeight")),
            parts: Vec::new(),
        }
    }

    pub fn height(&self, state: &State, workspace: InstanceId) -> Option<f32> {
        let (enabled, height) = self.plane?;
        if state.dom.boolean(workspace, enabled) != Some(true) { return None; }
        state.dom.number(workspace, height).map(|height| height as f32)
    }
}

pub(super) fn below_height(bodies: &Bodies, body: usize, height: f32) -> bool {
    let m = &bodies.meta[body];
    if bodies.pos[body].y - m.radius > height { return false; }
    // Both Studio 0.747 events/fall-assembly-root takes kept the low welded follower
    // for six frames until the centre of its assembly root crossed the plane.
    let root = bodies.pos[body] + bodies.rot[body] * bodies.part_pose[m.parts.start].pos;
    root.y < height
}

/// Falling parts and empty ancestor Models leave the Workspace through the normal
/// parent setter, so retained instances and ancestry listeners see the transition.
pub(super) fn remove_fallen(engine: &Engine, parts: &[InstanceId]) {
    let reflection = &engine.reflection;
    let (Some(model), Some(base)) = (reflection.class_id("Model"), reflection.class_id("BasePart")) else { return };
    let workspace = engine.world().workspace;
    for &part in parts {
        let parent = {
            let state = engine.state.borrow();
            if state.dom.get(part).is_none() || !state.dom.is_descendant_of_home(part, workspace) { continue; }
            state.dom.at(part).parent
        };
        if crate::lua::instance::set_parent(engine, part, None).is_err() { continue; }
        let mut ancestor = parent;
        while let Some(node) = ancestor {
            if node == workspace { break; }
            let state = engine.state.borrow();
            let obj = state.dom.at(node);
            ancestor = obj.parent;
            if !reflection.class(obj.class).is_a(model) { continue; }
            if !state.dom.descendants_where(node, |child| reflection.class(child.class).is_a(base)).is_empty() { break; }
            drop(state);
            let _ = crate::lua::instance::set_parent(engine, node, None);
        }
    }
}
