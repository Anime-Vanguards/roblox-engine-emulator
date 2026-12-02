//! Rigid assemblies, integrated after PreSimulation. Geometry and script writes enter the solver at frame boundaries.
mod body;
mod broad;
pub mod collide;
mod contact;
mod island;
mod parallel;
pub mod rows;
mod sleep;
mod solver;

use std::rc::Rc;
use std::time::Instant;
use glam::{Mat3, Quat, Vec3};
use crate::{ClassId, Engine, InstanceId, NameId, State};
use super::{gravity::{self, Input, Motion}, joints, query};
use body::{Bodies, Collider};
use broad::Broad;
use collide::{Pose, Shape};
use contact::{Contacts, Material};
use island::Islands;
use sleep::Sleep;
use solver::Solver;

struct Names {
    shape: query::ShapeNames,
    world_root: ClassId,
    part: ClassId,
    terrain: ClassId,
    anchored: NameId,
    collidable: NameId,
    group: NameId,
    gravity: NameId,
}

#[derive(Clone, Copy)]
struct Frame {
    workspace: InstanceId,
    gravity: Vec3,
    stream: Option<f32>,
    dt: f32,
}

pub(crate) struct Physics {
    names: Names,
    dirty: bool,
    wake_all: bool,
    hierarchy_scratch: Vec<InstanceId>,
    reframed: Vec<body::BodyId>,
    prepared: usize,
    awake_parts: usize,
    bodies: Bodies,
    broad: Broad,
    sleep: Sleep,
    sleep_changed: bool,
    islands: Islands,
    contacts: Contacts,
    solver: Solver,
    sources: rows::Sources,
    foci: Vec<gravity::Focus>,
    spheres: Vec<(Vec3, f32)>,
    mass_parts: gravity::MassParts,
    timings: Option<Vec<StepTiming>>,
}

#[derive(serde::Serialize)]
#[serde(rename_all = "camelCase")]
struct StepTiming {
    frame: u64,
    dt: f64,
    wall_ns: u64,
    skipped: bool,
}

pub(super) fn install(engine: &Rc<Engine>) {
    let r = &engine.reflection;
    let (Some(shape), Some(world_root), Some(part), Some(terrain)) = (query::ShapeNames::resolve(r), r.class_id("WorldRoot"), r.class_id("BasePart"), r.class_id("Terrain")) else { return };
    let (Some(anchored), Some(collidable), Some(group), Some(gravity)) = (r.name_id("Anchored"), r.name_id("CanCollide"), r.name_id("CollisionGroupId"), r.name_id("Gravity")) else { return };
    engine.state.borrow_mut().physics = Some(Box::new(Physics {
        names: Names { shape, world_root, part, terrain, anchored, collidable, group, gravity }, dirty: true, wake_all: true,
        hierarchy_scratch: Vec::new(), reframed: Vec::new(), prepared: 0, awake_parts: 0,
        bodies: Bodies::default(), broad: Broad::default(), sleep: Sleep::default(), sleep_changed: true,
        islands: Islands::default(), contacts: Contacts::default(), solver: Solver::default(), sources: rows::Sources::default(), foci: Vec::new(), spheres: Vec::new(),
        mass_parts: Vec::new(), timings: std::env::var_os("REE_PHYSICS_TIMING").filter(|v| v == "1").map(|_| Vec::with_capacity(1024)),
    }));

    let mut hooks = engine.hooks.borrow_mut();
    let joints: Vec<_> = ["JointInstance", "WeldConstraint", "RigidConstraint", "AnimationConstraint", "Attachment"]
        .into_iter().filter_map(|s| r.class_id(s)).collect();
    let relevant: Vec<_> = r.classes.iter().map(|class| class.is_a(part) || class.is_a(world_root) || joints.iter().any(|&id| class.is_a(id))).collect();
    let classes = Rc::new(relevant);
    let hier = classes.clone();
    let reflection = engine.reflection.clone();
    let joint_service = r.class_id("JointsService");
    hooks.hierarchy_changed.push(Box::new(move |state, id, old, new| {
        let Some(scene) = &mut state.physics else { return };
        if scene.dirty { return; }
        let dom = &state.dom;
        let has_home = |parent: InstanceId| dom.get(parent).is_some_and(|obj|
            dom.home(parent).is_some() || reflection.class(obj.class).is_a(world_root) || Some(obj.class) == joint_service);
        let crosses_scene = old.is_some_and(has_home) || new.is_some_and(has_home);
        let stack = &mut scene.hierarchy_scratch;
        stack.push(id);
        while let Some(node) = stack.pop() {
            let Some(obj) = dom.get(node) else { continue };
            if reflection.class(obj.class).is_a(world_root) || crosses_scene && hier[obj.class as usize] {
                scene.dirty = true;
                stack.clear();
                break;
            }
            obj.children.copy_to(stack);
        }
    }));
    let properties: Vec<_> = ["CFrame", "Name", "Size", "Shape", "Anchored", "CanCollide", "Massless", "Material", "CustomPhysicalProperties",
        "CollisionGroup", "CollisionGroupId", "UseWorkspaceCollisionGroups", "RootPriority", "C0", "C1", "Enabled",
        "Attachment0", "Attachment1", "Part0", "Part1", "IsKinematic"]
        .into_iter().filter_map(|s| r.name_id(s)).collect();
    let inherit_groups = r.name_id("UseWorkspaceCollisionGroups");
    let reflection = engine.reflection.clone();
    hooks.add_property_hook_for(&properties, Box::new(move |state, id, name| {
        if let Some(scene) = &mut state.physics && let Some(obj) = state.dom.get(id) && classes[obj.class as usize] {
            let body = scene.bodies.find(id);
            if body.is_none() && reflection.class(obj.class).is_a(part) { return; }
            if body.is_none() && state.dom.home(id).is_none() && !reflection.class(obj.class).is_a(world_root) { return; }
            if Some(name) == inherit_groups {
                scene.geometry_changed();
            } else if name == scene.names.shape.cframe && let Some(body) = body {
                scene.note_pose(body);
            } else {
                scene.dirty = true;
                if let Some(body) = body { scene.bodies.meta[body].changed = true; }
            }
        }
    }));
    let velocity: Vec<_> = ["Velocity", "RotVelocity", "AssemblyLinearVelocity", "AssemblyAngularVelocity"].into_iter().filter_map(|s| r.name_id(s)).collect();
    hooks.add_property_hook_for(&velocity, Box::new(|state, id, _| { if let Some(scene) = &mut state.physics { scene.motion_changed(id); } }));
    hooks.add_property_hook_for(&[gravity], Box::new(|state, world, _| {
        if let Some(scene) = &mut state.physics {
            scene.sleep_changed |= scene.sleep.gravity_changed(&mut scene.bodies, world);
        }
    }));
    hooks.instance_freed.push(Box::new(|state, id| {
        if let Some(scene) = &mut state.physics && scene.bodies.find(id).is_some() { scene.dirty = true; }
    }));
    drop(hooks);
    if let (Some(workspace), Some(count)) = (r.class_id("Workspace"), r.name_id("GetNumAwakeParts")) {
        engine.behaviors.borrow_mut().add_method(workspace, count, crate::services::method(|_, engine, _, _| {
            // Studio 0.747 sleep-writes: a write wakes a part at the simulation step, never inside the write itself.
            let n = engine.state.borrow().physics.as_ref().map_or(0, |scene| scene.awake_parts);
            Ok(crate::lua::values([mlua::Value::Number(n as f64)]))
        }));
    }
}

/// Emit each convex piece with its pose relative to the part and its own local bounds centre and half extents.
fn part_colliders(state: &State, part: &query::Solid, mut emit: impl FnMut(Shape, Pose, Vec3, Vec3)) {
    if crate::meshes_collision::colliders(state, part.part, part.half_extents() * 2.0, |shape, centre, half| emit(shape, Pose::IDENTITY, centre, half)) {
        return;
    }
    let half = crate::meshes_collision::box_half(state, part.part, part.half_extents());
    let shape = match part.shape {
        query::Shape::Ball(r) => Shape::Ball { r },
        query::Shape::Box(_) | query::Shape::Truss(_) => Shape::Box { half },
        query::Shape::Cylinder(half_len, r) => Shape::Cylinder { half_len, r },
        query::Shape::Wedge(half) => Shape::Wedge { half },
        query::Shape::CornerWedge(half) => Shape::CornerWedge { half },
    };
    emit(shape, Pose::IDENTITY, Vec3::ZERO, half);
}

impl Physics {
    pub(crate) fn timing_summary(&self) -> Option<serde_json::Value> {
        let steps = self.timings.as_ref()?;
        Some(serde_json::json!({ "steps": steps.len(), "skippedSteps": steps.iter().filter(|s| s.skipped).count(),
            "simulatedSeconds": steps.iter().map(|s| s.dt).sum::<f64>(),
            "wallNs": steps.iter().map(|s| s.wall_ns).sum::<u64>(), "frames": steps }))
    }

    pub(crate) fn geometry_changed(&mut self) { self.dirty = true; self.wake_all = true; }

    fn note_pose(&mut self, id: body::BodyId) {
        if !self.bodies.meta[id].reframe {
            self.bodies.meta[id].reframe = true;
            self.reframed.push(id);
        }
    }

    pub(crate) fn motion_changed(&mut self, part: InstanceId) {
        let Some(id) = self.bodies.find(part) else { return };
        if self.bodies.inv_mass[id] == 0.0 {
            self.note_pose(id);
        } else {
            self.bodies.meta[id].refresh = true;
            self.sleep_changed |= self.sleep.wake(&mut self.bodies, id);
        }
    }

    fn rebuild(&mut self, engine: &Engine, state: &mut State, setup: &gravity::Setup) {
        state.gravity.scanned = true;
        let mut old = std::mem::take(&mut self.bodies);
        let b = &mut self.bodies;
        let r = &engine.reflection;
        let names = &self.names;
        let world = engine.world();
        for part in state.dom.descendants_where(world.game, |obj| r.class(obj.class).is_a(names.part) && !r.class(obj.class).is_a(names.terrain)) {
            if b.find(part).is_some() { continue; }
            let Some(root_world) = super::world_root_of(state, r, names.world_root, part) else { continue };
            let parts = joints::assembly_parts(state, r, part);
            let root = parts[0];
            let anchored = state.dom.boolean(root, names.anchored) == Some(true);
            let properties = gravity::body_of(state, setup, &parts);
            let id = b.add(root_world, &parts, properties, anchored);
            let masks = crate::services::physics::contact_masks(engine, state, root_world);
            for &member in parts.iter() {
                let solid = query::solid_with(state, r, &names.shape, member);
                let frame = Pose { pos: Vec3::from(solid.frame.translation) - properties.centre, rot: Mat3::from(solid.frame.matrix3) };
                b.meta[id].radius = b.meta[id].radius.max(frame.pos.length() + solid.half_extents().length());
                let part_index = b.part_pose.len();
                let first = b.shapes.len();
                b.part_pose.push(frame);
                if state.dom.boolean(member, names.collidable) != Some(false) {
                    let group = state.dom.number(member, names.group).unwrap_or(0.0);
                    let (group_bit, mask) = if (0.0..masks.len() as f64).contains(&group) {
                        (1u32 << group as usize, masks[group as usize])
                    } else { (0, u32::MAX) };
                    let material = Material::from_properties(gravity::physical_properties(state, setup, member));
                    part_colliders(state, &solid, |shape, local, centre, half| {
                        let at = frame.compose(local);
                        b.meta[id].radius = b.meta[id].radius.max((at.pos + at.rot * centre).length() + half.length());
                        let pose = Pose { pos: properties.centre + at.pos, rot: at.rot };
                        b.shapes.push(Collider { body: id, part: member, part_index, shape, local, from_body: at, pose, centre, half, group: group_bit, mask, material });
                    });
                }
                b.part_shapes.push(first..b.shapes.len());
            }
            b.meta[id].shapes.end = b.shapes.len();
            if anchored {
                let input = gravity::take_motion(state, setup, &parts, root);
                b.velocity.linear[id] = input.linear;
                b.velocity.spin[id] = input.spin;
                if parts.len() > 1 && (input.linear != Vec3::ZERO || input.spin != Vec3::ZERO) {
                    gravity::hold(state, setup, root, &parts[1..]);
                }
            }
        }
        // A part leaving simulation starts a fresh flight when it is released again.
        for (index, meta) in old.meta.iter().enumerate() {
            if old.inv_mass[index] == 0.0 { continue; }
            for &part in &old.parts[meta.parts.clone()] {
                if b.find(part).is_none_or(|id| b.inv_mass[id] == 0.0) { state.gravity.left_flight(part); }
            }
        }
        if self.wake_all {
            self.sleep.reset(b.pos.len());
            self.contacts.clear();
        } else {
            if self.sleep_changed { self.broad.sleeping_changed(&old, &self.sleep); }
            self.broad.wake.clear();
            for id in 0..old.meta.len() {
                if !old.same_assembly(id, b) {
                    self.broad.wake.push(id);
                    self.broad.wake_neighbours(&old, id);
                }
            }
            for id in 0..b.meta.len() {
                if old.find(b.meta[id].root).is_none_or(|before| !old.same_assembly(before, b)) {
                    self.broad.wake_at(&old, b, id);
                }
            }
            for &id in &self.broad.wake { self.sleep.wake(&mut old, id); }
            self.sleep.remap(&old, b);
            self.contacts.remap(&old, b);
        }
        self.broad.topology(b);
        self.wake_all = false;
        self.sleep_changed = true;
        self.reframed.clear();
        self.dirty = false;
    }

    fn update_poses(&mut self, engine: &Engine, state: &mut State, setup: &gravity::Setup) {
        if self.reframed.is_empty() { return; }
        if self.sleep_changed {
            self.broad.sleeping_changed(&self.bodies, &self.sleep);
            self.sleep_changed = false;
        }
        self.broad.wake.clear();
        let b = &mut self.bodies;
        let mut fixed = false;
        for &id in &self.reframed {
            self.broad.wake_neighbours(b, id);
            let range = b.meta[id].parts.clone();
            let parts = &b.parts[range.clone()];
            let body = gravity::body_with_scratch(state, setup, parts, &mut self.mass_parts);
            if b.inv_mass[id] == 0.0 {
                let input = gravity::take_motion(state, setup, parts, b.meta[id].root);
                b.velocity.linear[id] = input.linear;
                b.velocity.spin[id] = input.spin;
                if parts.len() > 1 && (input.linear != Vec3::ZERO || input.spin != Vec3::ZERO) {
                    gravity::hold(state, setup, b.meta[id].root, &parts[1..]);
                }
                fixed = true;
            } else {
                self.sleep_changed |= self.sleep.wake(b, id);
            }
            b.set_frame(id, body);
            let mut radius = 0.0_f32;
            for index in range {
                let solid = query::solid_with(state, &engine.reflection, &self.names.shape, b.parts[index]);
                b.part_pose[index] = Pose { pos: Vec3::from(solid.frame.translation) - body.centre, rot: Mat3::from(solid.frame.matrix3) };
                radius = radius.max(b.part_pose[index].pos.length() + solid.half_extents().length());
                for shape in &mut b.shapes[b.part_shapes[index].clone()] {
                    shape.from_body = b.part_pose[index].compose(shape.local);
                    radius = radius.max((shape.from_body.pos + shape.from_body.rot * shape.centre).length() + shape.half.length());
                }
            }
            b.meta[id].radius = radius;
            b.place_shapes(id);
            self.broad.wake_neighbours(b, id);
        }
        for &id in &self.broad.wake { self.sleep_changed |= self.sleep.wake(b, id); }
        if fixed { self.broad.fixed_changed(b); }
        self.contacts.discard_reframed(b);
        for &id in &self.reframed { b.meta[id].reframe = false; }
        self.reframed.clear();
    }

    fn prepare(&mut self, state: &mut State, setup: &gravity::Setup, frame: Frame) {
        let Frame { workspace, gravity: g, stream, dt } = frame;
        let b = &mut self.bodies;
        for &id in &b.awake[self.prepared..] {
            let m = &mut b.meta[id];
            m.prepared = true;
            m.near = false;
            m.contact = false;
            m.constrained = false;
            let parts = &b.parts[m.parts.clone()];
            m.held = m.world == workspace && !gravity::within_reach(state, setup, parts, m.root, stream, &self.foci, &mut self.spheres);
            if m.held { continue; }
            let input = if m.refresh {
                m.refresh = false;
                gravity::take_motion(state, setup, parts, m.root)
            } else {
                Input { linear: b.velocity.linear[id], spin: b.velocity.spin[id], first: m.first, ..Input::default() }
            };
            m.last_linear = input.linear;
            m.last_spin = input.spin;
            m.start = b.pos[id];
            m.start_rot = b.rot[id];
            let body = if input.spin != Vec3::ZERO || input.twist != Vec3::ZERO || input.push != Vec3::ZERO {
                // Script reads use the stored part frames. Recompute the same world inertia for a thrown spinning assembly.
                Some(gravity::body_with_scratch(state, setup, parts, &mut self.mass_parts))
            } else { None };
            (m.predicted, b.velocity.linear[id], b.velocity.spin[id]) = gravity::free_flight(input, body, g, dt);
        }
        self.prepared = b.awake.len();
    }

    fn gather(&mut self, state: &mut State, setup: &gravity::Setup, frame: Frame, updated: bool) {
        loop {
            // A linked awake body wakes its partner. Leave unrelated sleeping mechanisms alone.
            let mut woke = false;
            for row in &self.sources.rows {
                let [a, b] = row.bodies;
                let bodies = &self.bodies;
                if bodies.meta[a].world != bodies.meta[b].world || bodies.meta[a].held || bodies.meta[b].held { continue; }
                let active = |id| bodies.inv_mass[id] > 0.0 && !self.sleep.sleeping(id);
                if !active(a) && !active(b) { continue; }
                for id in [a, b] {
                    if self.sleep.sleeping(id) { woke |= self.sleep.wake(&mut self.bodies, id); }
                }
            }
            self.sleep_changed |= woke;
            self.prepare(state, setup, frame);
            if woke { continue; }
            if self.sleep_changed {
                self.broad.sleeping_changed(&self.bodies, &self.sleep);
                self.sleep_changed = false;
            }
            self.broad.find(&self.bodies, frame.dt, solver::MARGIN, updated.then_some(frame.gravity));
            if self.broad.wake.is_empty() { break; }
            for &id in &self.broad.wake {
                self.sleep_changed |= self.sleep.wake(&mut self.bodies, id);
            }
        }
        let b = &mut self.bodies;
        self.contacts.pairs(&self.broad.pairs);
        for pair in &self.broad.pairs {
            b.meta[b.shapes[pair.0].body].near = true;
            b.meta[b.shapes[pair.1].body].near = true;
        }
    }

    fn advance(&mut self, engine: &Engine, state: &mut State, setup: &gravity::Setup, dt: f32) {
        let workspace = engine.world().workspace;
        let g = Vec3::NEG_Y * state.dom.number(workspace, self.names.gravity).unwrap_or(196.2) as f32;
        self.prepared = 0;
        self.awake_parts = 0;
        if self.bodies.awake.is_empty() { return; }
        let stream = gravity::reach(state, &engine.reflection, setup, engine, &mut self.foci);
        let steps = ((dt * 240.0).round() as usize).max(1);
        let h = dt / steps as f32;
        let frame = Frame { workspace, gravity: g, stream, dt };
        self.prepare(state, setup, frame);
        let sources = self.sources.active();
        self.sources.emit(state, &self.bodies, h);
        let parallel_step = parallel::begin_step();
        self.gather(state, setup, frame, false);
        self.islands.begin(self.bodies.meta.len(), &self.bodies.awake);
        if !self.broad.pairs.is_empty() || sources {
            // Studio 0.747 roll-spin: the decay of a sphere spinning against a plane was 0.0512949 to 0.0512953 per second.
            let decay = (-0.051295 * h).exp();
            let mut escaped = false;
            for substep in 0..steps {
                if substep != 0 && (sources || escaped) {
                    if sources { self.sources.emit(state, &self.bodies, h); }
                    let already_awake = self.bodies.awake.len();
                    self.gather(state, setup, Frame { dt: (steps - substep) as f32 * h, ..frame }, true);
                    for &id in &self.bodies.awake[already_awake..] { self.islands.activate(id); }
                }
                escaped = false;
                let b = &mut self.bodies;
                if sources {
                    // A limit or motor can become active mid-frame. Sources read the current poses at each substep.
                    for &id in &b.awake { if !b.meta[id].held { b.meta[id].near = true; } }
                }
                for &id in &b.awake {
                    if !b.meta[id].near { continue; }
                    b.velocity.linear[id] += g * h;
                    b.velocity.spin[id] *= decay;
                    b.correction.linear[id] = Vec3::ZERO;
                    b.correction.spin[id] = Vec3::ZERO;
                }
                self.solver.step(b, &mut self.contacts, &mut self.islands, &mut self.sources.rows, h, g * h);
                self.sources.solved();
                for i in 0..b.awake.len() {
                    let id = b.awake[i];
                    if !b.meta[id].near { continue; }
                    b.pos[id] += (b.velocity.linear[id] + b.correction.linear[id]) * h;
                    let turn = Quat::from_scaled_axis((b.velocity.spin[id] + b.correction.spin[id]) * h);
                    if turn != Quat::IDENTITY {
                        let momentum = b.momentum(id);
                        b.rotate(id, turn);
                        b.velocity.spin[id] = b.inv_inertia[id] * momentum;
                    }
                    b.place_shapes(id);
                    if !escaped && substep + 1 < steps && (b.meta[id].contact || b.meta[id].constrained) {
                        escaped = self.broad.escaped(b, id, h, g);
                    }
                }
            }
        }
        // Release warm physics workers before free-flight finalization, sleep, and single-threaded DOM write-back.
        drop(parallel_step);
        let b = &mut self.bodies;
        for i in 0..b.awake.len() {
            let id = b.awake[i];
            if b.meta[id].held || b.meta[id].contact || b.meta[id].constrained { continue; }
            if b.meta[id].near {
                // Swept bounds may intersect even when the shapes miss. Publish the exact free-flight trajectory.
                b.meta[id].near = false;
                b.pos[id] = b.meta[id].start;
                if b.rot[id] != b.meta[id].start_rot { b.orientation(id, b.meta[id].start_rot); }
            }
            let moved = b.meta[id].predicted;
            b.pos[id] += moved.moved;
            b.rotate(id, moved.turn);
            b.velocity.linear[id] = moved.linear;
            b.velocity.spin[id] = moved.omega;
            b.place_shapes(id);
        }
        self.sleep_changed |= self.sleep.finish(b, &mut self.islands, dt, g);
        let hooks = engine.hooks.borrow();
        for index in 0..b.awake.len() {
            let id = b.awake[index];
            if std::mem::take(&mut b.meta[id].recheck) && self.sleep.sleeping(id) {
                let m = &mut b.meta[id];
                m.prepared = false;
                b.pos[id] = m.start;
                let rotation = m.start_rot;
                if b.rot[id] != rotation { b.orientation(id, rotation); }
                b.place_shapes(id);
                continue;
            }
            let m = &mut b.meta[id];
            m.prepared = false;
            if m.held { continue; }
            if m.world == workspace && !self.sleep.sleeping(id) { self.awake_parts += m.parts.len(); }
            let mut motion = if m.near {
                let turn = if m.start_rot == b.rot[id] { Quat::IDENTITY } else { (b.rot[id] * m.start_rot.conjugate()).normalize() };
                Motion { linear: b.velocity.linear[id], omega: b.velocity.spin[id], moved: b.pos[id] - m.start, turn,
                    centre: (turn != Quat::IDENTITY || b.velocity.spin[id] != Vec3::ZERO).then_some(m.start) }
            } else { m.predicted };
            motion.linear = b.velocity.linear[id];
            motion.omega = b.velocity.spin[id];
            let parts = &b.parts[m.parts.clone()];
            // Both 0.747 takes kept a part with a partial mass record in place until its first
            // unanchored step. That step published a NaN position even with gravity and spin zero.
            if b.inv_mass[id].is_nan() && crate::meshes_collision::has_partial_mass(state, parts) { motion.moved = Vec3::NAN; }
            gravity::publish(state, &engine.reflection, &hooks, setup, parts, m.root, motion);
            m.first = false;
        }
        if self.sleep_changed { b.awake.retain(|&id| !self.sleep.sleeping(id)); }
    }
}

pub(crate) fn step(engine: &Engine, delta: f64) {
    let timed = engine.state.borrow().physics.as_ref().is_some_and(|scene| scene.timings.is_some());
    let start = timed.then(Instant::now);
    let skipped = simulate(engine, delta);
    if let Some(start) = start {
        let wall_ns = start.elapsed().as_nanos() as u64;
        let mut state = engine.state.borrow_mut();
        let frame = state.sched.frame;
        if let Some(samples) = state.physics.as_mut().and_then(|scene| scene.timings.as_mut()) {
            samples.push(StepTiming { frame, dt: delta, wall_ns, skipped });
        }
    }
}

fn simulate(engine: &Engine, delta: f64) -> bool {
    if delta <= 0.0 { return true; }
    let mut state = engine.state.borrow_mut();
    let Some(scene) = &state.physics else { return true };
    if !scene.dirty && scene.reframed.is_empty() && scene.bodies.awake.is_empty() { return true; }
    let Some(setup) = state.gravity.setup.clone() else { return true };
    // Property hooks from the single write-back see no scene to dirty or wake.
    let mut scene = state.physics.take().expect("installed physics state");
    if scene.dirty { scene.rebuild(engine, &mut state, &setup); } else { scene.update_poses(engine, &mut state, &setup); }
    scene.advance(engine, &mut state, &setup, delta as f32);
    state.physics = Some(scene);
    false
}
