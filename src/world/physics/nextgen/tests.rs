use crate::{Engine, Options, PhysicsSolver, RunContext, lua, world::tests::run};

fn make(solver: Option<PhysicsSolver>) -> (mlua::Lua, std::rc::Rc<Engine>) {
    let engine = Engine::new(Options { physics: true, physics_solver: solver, mode: "play".into(), run_context: RunContext::Server, ..Options::default() }).unwrap();
    let vm = mlua::Lua::new();
    lua::start(&vm, &engine).unwrap();
    super::super::set_test_clock(&engine, Some(0), None);
    (vm, engine)
}

fn frames(vm: &mlua::Lua, engine: &std::rc::Rc<Engine>, count: usize) {
    for _ in 0..count { crate::scheduler::step(vm, engine, Some(1.0 / 60.0)).unwrap(); }
}

#[test]
fn nextgen_free_spin_samples_the_physical_damping_interval() {
    let (vm, engine) = make(Some(PhysicsSolver::NextGeneration));
    run(&vm, &engine, r#"
        workspace.Gravity = 0
        for i, size in {Vector3.one*2, Vector3.one*2, Vector3.new(4,1,1), Vector3.new(4,1,1)} do
            local p = Instance.new("Part")
            p.Name = "Spin" .. i
            p.CanCollide, p.Size, p.Position = false, size, Vector3.new(10*i, 30, 0)
            if i == 1 then p.Shape = Enum.PartType.Ball end
            p.Parent = workspace
        end
    "#);
    frames(&vm, &engine, 4);
    run(&vm, &engine, r#"
        for i = 1,4 do
            workspace["Spin" .. i].AssemblyAngularVelocity = (if i == 4 then Vector3.yAxis else Vector3.xAxis) * 46.4
        end
    "#);
    frames(&vm, &engine, 1);
    run(&vm, &engine, r#"
        for i = 1,4 do
            local spin = workspace["Spin" .. i].AssemblyAngularVelocity
            local component = if i == 4 then spin.Y else spin.X
            assert(math.abs(component - 46.3603515625) < 0.000002, component)
        end
    "#);
}

#[test]
fn nextgen_falling_cube_keeps_the_published_pose_at_a_rate_change() {
    // Both r1 takes of gravity-off-midflight and gravity-increased-midflight
    // have the same promotion at PH25 and different gravity samples at PH26.
    for (gravity, y, vy) in [(0, 59.8281937, -85.8374939), (350, 59.8038902, -88.754158)] {
        let (vm, engine) = make(Some(PhysicsSolver::NextGeneration));
        super::super::set_test_clock(&engine, Some(1), None);
        run(&vm, &engine, r#"
            local p = Instance.new("Part")
            p.Name, p.Size, p.Position = "Body", Vector3.one * 2, Vector3.new(0, 80, 0)
            p.CanCollide, p.Parent = false, workspace
        "#);
        frames(&vm, &engine, 25);
        run(&vm, &engine, &format!(r#"
            assert(math.abs(workspace.Body.Position.Y - 61.2588196) < 0.00002, workspace.Body.Position.Y)
            assert(math.abs(workspace.Body.AssemblyLinearVelocity.Y + 84.2024918) < 0.00002)
            workspace.Gravity = {gravity}
        "#));
        frames(&vm, &engine, 1);
        run(&vm, &engine, &format!(r#"
            assert(math.abs(workspace.Body.Position.Y - {y}) < 0.00002, workspace.Body.Position.Y)
            assert(math.abs(workspace.Body.AssemblyLinearVelocity.Y - ({vy})) < 0.00002)
        "#));
    }
}

#[test]
fn nextgen_gravity_pulse_is_sampled_on_each_physical_start() {
    let (vm, engine) = make(Some(PhysicsSolver::NextGeneration));
    run(&vm, &engine, r#"
        workspace.Gravity = 0
        for i, speed in {0, 100} do
            local p = Instance.new("Part")
            p.Name = if i == 1 then "Coarse" else "Half"
            p.CanCollide, p.Size, p.Position = false, Vector3.one * 2, Vector3.new(0, 60, i * 10)
            p.Parent, p.AssemblyLinearVelocity = workspace, Vector3.xAxis * speed
        end
    "#);
    frames(&vm, &engine, 11);
    run(&vm, &engine, "workspace.Gravity = 120");
    frames(&vm, &engine, 1);
    run(&vm, &engine, r#"
        assert(workspace.Coarse.Position.Y == 60 and workspace.Coarse.AssemblyLinearVelocity.Y == 0)
        assert(math.abs(workspace.Half.AssemblyLinearVelocity.Y + 1) < 0.000002)
        assert(math.abs(workspace.Half.Position.Y - (60 - 1/120)) < 0.000005)
        workspace.Gravity = 0
    "#);
    frames(&vm, &engine, 1);
    run(&vm, &engine, r#"
        assert(math.abs(workspace.Coarse.AssemblyLinearVelocity.Y + 2) < 0.000002)
        assert(math.abs(workspace.Coarse.Position.Y - (60 - 2/60)) < 0.000005)
        assert(math.abs(workspace.Half.AssemblyLinearVelocity.Y + 2) < 0.000002)
        assert(math.abs(workspace.Half.Position.Y - (60 - 5/120)) < 0.000005)
    "#);
}

#[test]
fn nextgen_disconnected_sliders_group_by_their_physical_start() {
    let (vm, engine) = make(Some(PhysicsSolver::NextGeneration));
    super::super::set_test_clock(&engine, Some(1), None);
    run(&vm, &engine, r#"
        local slick = PhysicalProperties.new(1, 0, 0, 100, 1)
        local function part(name, position, size, anchored)
            local p = Instance.new("Part")
            p.Name, p.Position, p.Size, p.Anchored = name, position, size, anchored
            p.CustomPhysicalProperties, p.Parent = slick, workspace
            return p
        end
        for i = 1, 6 do
            local x = if i == 6 then 300 else i * 4
            part("Pad", Vector3.new(x, -1, 0), Vector3.new(3, 2, 400), true)
            part("Slider" .. i, Vector3.new(x, 1, 0), Vector3.one * 2, false)
        end
        part("Airborne", Vector3.new(0, 80, 0), Vector3.one * 2, false)
    "#);
    frames(&vm, &engine, 2);
    run(&vm, &engine, r#"
        for i = 1, 6 do
            local p = workspace["Slider" .. i]
            p:ApplyImpulse(Vector3.zAxis * p.AssemblyMass * (if i == 6 then 120 else 5))
        end
    "#);
    frames(&vm, &engine, 2);
    // At a shared start, g2_fast120 shows the five slow sliders together and
    // the fast slider on its own. The airborne control contributes no rows.
    let mut shared_start = false;
    for _ in 0..4 {
        crate::scheduler::step(&vm, &engine, Some(1.0 / 240.0)).unwrap();
        let state = engine.state.borrow();
        let solver = &state.physics.as_ref().unwrap().nextgen;
        if solver.islands.len() != 2 { continue; }
        let mut counts: Vec<_> = solver.islands.iter().map(|island| {
            (island.stride, island.bodies.1 - island.bodies.0, island.eqs.1 - island.eqs.0)
        }).collect();
        counts.sort_unstable();
        assert_eq!(counts, [(2, 1, 12), (4, 6, 60)]);
        shared_start = true;
    }
    assert!(shared_start);
}

#[test]
fn nextgen_connected_pairs_keep_separate_islands_beside_independent_bodies() {
    let (vm, engine) = make(Some(PhysicsSolver::NextGeneration));
    run(&vm, &engine, r#"
        workspace.Gravity = 0
        local function box(x, y)
            local p = Instance.new("Part")
            p.Size, p.Position, p.Parent = Vector3.one * 2, Vector3.new(x, y, 0), workspace
            return p
        end
        local floor = box(0, -1)
        floor.Size, floor.Anchored = Vector3.new(128, 2, 16), true
        for _, x in {0, 8} do
            box(x, .99)
            box(x, 2.97)
        end
        box(16, .99)
        box(24, .99)
        box(32, 20)
    "#);
    frames(&vm, &engine, 3);
    let state = engine.state.borrow();
    let solver = &state.physics.as_ref().unwrap().nextgen;
    let mut groups: Vec<_> = solver.islands.iter().map(|island| {
        (island.bodies.1 - island.bodies.0, island.eqs.1 - island.eqs.0, island.solve, island.index)
    }).collect();
    groups.sort_unstable();
    // Two floor-supported pairs share one solve. The separate floor contacts
    // and the airborne body make a three-body batch in another solve.
    let [(2, 24, a, 0), (2, 24, b, 1), (3, 24, batch, 0)] = groups.as_slice() else {
        panic!("unexpected physical islands {groups:?}");
    };
    assert_eq!(a, b);
    assert_ne!(a, batch);
}

#[test]
fn nextgen_sleeping_mobile_boundary_uses_the_awake_clock() {
    let (vm, engine) = make(Some(PhysicsSolver::NextGeneration));
    run(&vm, &engine, r#"
        for i = 1, 2 do
            local p = Instance.new("Part")
            p.Name, p.Position, p.Parent = "Box" .. i, Vector3.yAxis * (10 + 3*i), workspace
        end
    "#);
    frames(&vm, &engine, 1);
    let mut state = engine.state.borrow_mut();
    let parts = [b"Box1", b"Box2"].map(|name| state.dom.find_child(engine.world().workspace, name).unwrap());
    let bodies = &mut state.physics.as_mut().unwrap().bodies;
    let [lower, upper] = parts.map(|part| bodies.find(part).unwrap());
    for (id, stride, prepared) in [(lower, 4, false), (upper, 1, true)] {
        assert!(bodies.inv_mass[id] > 0.0);
        let m = &mut bodies.meta[id];
        m.prepared = prepared;
        m.stride = stride;
        m.rate_change = None;
    }
    for index in 0..4 {
        let tick = super::super::Substep { index, dt: 1.0 / 240.0, gravity: glam::Vec3::ZERO };
        for ends in [[lower, upper], [upper, lower]] {
            assert_eq!(tick.nextgen_pair(bodies, ends), Some((1, tick.dt)));
        }
    }
}

#[test]
fn nextgen_sleeping_support_keeps_its_position_stage_correction() {
    use super::super::{Substep, broad::Pair, contact::Contacts, island::Islands};
    use glam::Vec3;
    let (vm, engine) = make(Some(PhysicsSolver::NextGeneration));
    run(&vm, &engine, r#"
        for i, name in {"Support","Load"} do
            local p = Instance.new("Part")
            p.Name, p.Size, p.Position = name, Vector3.one * 2, Vector3.yAxis * (10*i)
            p.CustomPhysicalProperties = PhysicalProperties.new(1,0.5,0,1,1)
            p.Parent = workspace
        end
    "#);
    frames(&vm, &engine, 1);
    let mut state = engine.state.borrow_mut();
    let parts = ["Support", "Load"].map(|name| state.dom.find_child(engine.world().workspace, name.as_bytes()).unwrap());
    let bodies = &mut state.physics.as_mut().unwrap().bodies;
    let [base, load] = parts.map(|part| bodies.find(part).unwrap());
    let dt = 1.0 / 60.0;
    let gravity = -196.2 * Vec3::Y;
    // Recorded PH31 end poses and velocities of S4 and S5 in s06/stack5.
    for (id, y, vy) in [(base, 6.917_037_5, -0.075_285_435), (load, 8.862_775, -0.081_831_93)] {
        bodies.pos[id] = Vec3::Y * y;
        bodies.velocity.linear[id] = Vec3::Y * vy;
        bodies.before_contact_forces.linear[id] = bodies.velocity.linear[id];
        bodies.meta[id].stride = 4;
        bodies.meta[id].rate_change = None;
        bodies.meta[id].prepared = id == load;
        bodies.meta[id].near = id == load;
        bodies.place_shapes(id);
    }
    // Represent the measured displacement on a fine support clock while the
    // load takes a coarse start. Both rates must give the same contact target.
    let support_dt = 1.0 / 240.0;
    bodies.meta[base].last_pose_dt = support_dt;
    bodies.correction.linear[base] = Vec3::Y * (-0.000_093_262_75 / support_dt);
    bodies.apply_gravity(load, gravity, dt);
    let mut contacts = Contacts::default();
    let mut islands = Islands::default();
    contacts.pairs(&[Pair(bodies.meta[base].shapes.start, bodies.meta[load].shapes.start)]);
    islands.begin(bodies.meta.len(), &[load]);
    let tick = Substep { index: 124, dt: 1.0 / 240.0, gravity };
    super::NextGen::default().step(bodies, &mut contacts, &mut islands, &mut [], tick);
    let correction = bodies.correction.linear[load].y * dt;
    assert!((correction - 0.000_316_221_44).abs() < 0.0000006, "{correction}");
    assert!((bodies.velocity.linear[load].y + 0.081_831_93).abs() < 0.000002);
    assert_eq!(bodies.pos[base].y, 6.917_037_5);
}

#[test]
fn nextgen_resting_bodies_creep_into_their_support_at_the_measured_rate() {
    // solver-probes/rest-creep (Studio 0.749): a ball resting on a floor sinks at c/(1+c)·g·dt, 0.003273 stud/s at 60 Hz.
    let (vm, engine) = make(Some(PhysicsSolver::NextGeneration));
    run(&vm, &engine, r#"
        workspace.Gravity = 196.2
        local floor = Instance.new("Part")
        floor.Anchored, floor.Size, floor.Position, floor.Parent = true, Vector3.new(60, 2, 20), Vector3.new(0, -1, 0), workspace
        local ball = Instance.new("Part")
        ball.Name, ball.Shape, ball.Size, ball.Position, ball.Parent = "Ball", Enum.PartType.Ball, Vector3.new(2, 2, 2), Vector3.new(0, 1, 0), workspace
    "#);
    frames(&vm, &engine, 6);
    run(&vm, &engine, r#"
        local v = workspace.Ball.AssemblyLinearVelocity
        assert(math.abs(v.Y + 0.003273) < 2e-6, tostring(v))
    "#);
}

#[test]
fn nextgen_an_impulse_slides_a_box_from_the_next_solve_on() {
    // solver-probes/slide-target v30-mu0 (FRICTION-O t12): ApplyImpulse enters the unconstrained velocity, not the start
    // of the solve, so the impulse step still sees a resting box: it creeps 5.45e-5 down at its 0.05 allowance, and its
    // fast-slide allowance lifts it 5.3e-4 only on the next step.
    let (vm, engine) = make(Some(PhysicsSolver::NextGeneration));
    run(&vm, &engine, r#"
        workspace.Gravity = 196.2
        local material = PhysicalProperties.new(1, 0, 0, 1, 1)
        local floor = Instance.new("Part")
        floor.Anchored, floor.Size, floor.Position, floor.CustomPhysicalProperties, floor.Parent = true, Vector3.new(400, 2, 6), Vector3.new(150, -1, 8), material, workspace
        local box = Instance.new("Part")
        box.Name, box.Size, box.Position, box.CustomPhysicalProperties, box.Parent = "Box", Vector3.new(2, 2, 2), Vector3.new(0, 1, 8), material, workspace
    "#);
    frames(&vm, &engine, 2);
    run(&vm, &engine, r#"
        local box = workspace.Box
        workspace:SetAttribute("Before", box.Position.Y)
        box:ApplyImpulse(Vector3.new(30 * box.AssemblyMass, 0, 0))
    "#);
    frames(&vm, &engine, 1);
    run(&vm, &engine, r#"
        local y = workspace.Box.Position.Y
        assert(y < workspace:GetAttribute("Before"), "impulse step rose: " .. tostring(y - workspace:GetAttribute("Before")))
        workspace:SetAttribute("Before", y)
    "#);
    frames(&vm, &engine, 1);
    run(&vm, &engine, r#"
        local rise = workspace.Box.Position.Y - workspace:GetAttribute("Before")
        assert(rise > 1e-4, "no rise after the impulse step: " .. tostring(rise))
    "#);
}

#[test]
fn nextgen_a_resting_cube_absorbs_an_angular_impulse() {
    // nextgen-edge/impulse-angular-resting (FRICTION-O t14): ApplyAngularImpulse(0, 0, 8) gives a resting 2-stud cube
    // 2.14 rad/s in its unconstrained velocity only, so its floor contacts start the solve at rest and absorb it: Roblox
    // keeps ωz 0.0014. Started with the spin, the cube pivots on its lower edge at about 0.54 rad/s.
    let (vm, engine) = make(Some(PhysicsSolver::NextGeneration));
    run(&vm, &engine, r#"
        workspace.Gravity = 196.2
        local floor = Instance.new("Part")
        floor.Anchored, floor.Size, floor.Position, floor.Parent = true, Vector3.new(48, 2, 48), Vector3.new(0, -1, 0), workspace
        local cube = Instance.new("Part")
        cube.Name, cube.Size, cube.Position, cube.Parent = "Cube", Vector3.new(2, 2, 2), Vector3.new(0, 1, 0), workspace
    "#);
    frames(&vm, &engine, 3);
    run(&vm, &engine, r#"workspace.Cube:ApplyAngularImpulse(Vector3.new(0, 0, 8))"#);
    frames(&vm, &engine, 1);
    run(&vm, &engine, r#"
        local w = workspace.Cube.AssemblyAngularVelocity
        assert(w.Magnitude < 0.01, "the cube kept its angular impulse: " .. tostring(w))
    "#);
}

#[test]
fn nextgen_sliding_box_loses_mu_g_dt_per_step() {
    // solver-probes/friction: a box sliding on a μ = 0.2 floor loses μ·g·dt of speed per 60 Hz step (within 0.2 %).
    let script = r#"
        workspace.Gravity = 196.2
        local floor = Instance.new("Part")
        floor.Anchored, floor.Size, floor.Position, floor.Parent = true, Vector3.new(400, 2, 20), Vector3.new(0, -1, 0), workspace
        floor.CustomPhysicalProperties = PhysicalProperties.new(1, 0.2, 0, 1, 1)
        local box = Instance.new("Part")
        box.Name, box.Size, box.Position, box.Parent = "Box", Vector3.new(2, 2, 2), Vector3.new(-150, 1, 0), workspace
        box.CustomPhysicalProperties = PhysicalProperties.new(1, 0.2, 0, 1, 1)
    "#;
    let (vm, engine) = make(Some(PhysicsSolver::NextGeneration));
    run(&vm, &engine, script);
    frames(&vm, &engine, 4);
    run(&vm, &engine, "workspace.Box.AssemblyLinearVelocity = Vector3.new(30, 0, 0)");
    // The write holds the island at 240 Hz for 60 fine ticks; afterwards each 60 Hz step loses the full amount.
    frames(&vm, &engine, 25);
    run(&vm, &engine, "workspace:SetAttribute('Before', workspace.Box.AssemblyLinearVelocity.X)");
    frames(&vm, &engine, 1);
    run(&vm, &engine, r#"
        local loss = workspace:GetAttribute("Before") - workspace.Box.AssemblyLinearVelocity.X
        assert(math.abs(loss - 0.654) < 2e-3, tostring(loss))
    "#);
}

#[test]
fn nextgen_selection_follows_the_override_then_the_place_then_the_default() {
    let (_vm, engine) = make(None);
    let check = |place: u32, expected: bool| {
        super::super::set_place_solver(&mut engine.state.borrow_mut(), place);
        assert_eq!(engine.state.borrow().physics.as_ref().unwrap().next_generation(), expected, "place {place}");
    };
    check(0, super::DEFAULT_IS_NEXTGEN);
    check(1, false);
    check(2, true);
    let (_vm, forced) = make(Some(PhysicsSolver::Legacy));
    super::super::set_place_solver(&mut forced.state.borrow_mut(), 2);
    assert!(!forced.state.borrow().physics.as_ref().unwrap().next_generation());
}

#[test]
fn nextgen_only_a_contact_normal_shares_its_penalty_with_its_tangents() {
    use super::{Eq, Kind, Write, FIXED, JOINT_PENALTY};
    let row = |kind: Kind, joint: bool, k: f64| Eq { body: [FIXED; 2], local: [FIXED; 2], j: [[0.0; 6]; 2], target: 0.0, lo: 0.0, hi: f64::INFINITY,
        alpha: 0.0, rho: k, k, mu: 0.0, kind, friction: 0.0, mass: 1.0, lagged: 0.0, shift: 0.0, angular: false, joint, owner: None, block: 0,
        scale: JOINT_PENALTY, position_scale: JOINT_PENALTY, positional: false, sign: 1.0, boundary: 0.0, boundary_pose: 0.0, write: Write::None, active: true, p: 0.0, h: [0.0; 3] };
    // A rope's one-sided row followed by a spring row, then a contact point.
    let mut eqs = [row(Kind::Normal, true, 20.0), row(Kind::Force, true, 3.0), row(Kind::Bounded, true, 7.0),
        row(Kind::Normal, false, 5.0), Eq { alpha: 0.05, ..row(Kind::Tangent, false, 1.0) }, Eq { alpha: 0.3, ..row(Kind::TangentSecond, false, 1.0) }];
    super::NextGen::share_tangent_penalties(&mut eqs);
    // The tangents take the normal's ρ = 5 and each its own compliance: 1/(1/5 + 0.05) = 4 and 1/(1/5 + 0.3) = 2.
    assert_eq!(eqs.map(|eq| eq.rho), [20.0, 3.0, 7.0, 5.0, 5.0, 5.0]);
    assert_eq!(eqs.map(|eq| eq.k), [20.0, 3.0, 7.0, 5.0, 4.0, 2.0]);
}

#[test]
fn nextgen_an_unloaded_contact_at_rest_keeps_its_friction_stiffness() {
    use super::{Eq, Kind, Local, Write, FIXED, JOINT_PENALTY};
    let row = |kind: Kind, k: f64| Eq { body: [FIXED; 2], local: [FIXED; 2], j: [[0.0; 6]; 2], target: 0.0, lo: 0.0, hi: f64::INFINITY,
        alpha: 0.0, rho: k, k, mu: 0.0, kind, friction: 0.5, mass: 1.0, lagged: 0.0, shift: 0.0, angular: false, joint: false, owner: None, block: 0,
        scale: JOINT_PENALTY, position_scale: JOINT_PENALTY, positional: false, sign: 1.0, boundary: 0.0, boundary_pose: 0.0, write: Write::None, active: true, p: 0.0, h: [0.0; 3] };
    // A cold contact under a body at rest: no normal impulse yet and no trial friction impulse. The pair sticks with
    // its stiffness and no force (Roblox's first solve of a box born resting on a slope, FRICTION-O t10/t11).
    let mut eqs = [row(Kind::Normal, 5.0), row(Kind::Tangent, 4.0), row(Kind::TangentSecond, 2.0)];
    super::NextGen::evaluate(&Local::default(), &mut eqs);
    assert_eq!(eqs.map(|eq| eq.p), [0.0; 3]);
    assert_eq!(eqs[1].h, [4.0, 0.0, 2.0]);
    // Slipping with no load, the pair is free.
    eqs[1].target = 1.0;
    super::NextGen::evaluate(&Local::default(), &mut eqs);
    assert_eq!(eqs.map(|eq| eq.p), [0.0; 3]);
    assert_eq!(eqs[1].h, [0.0; 3]);
}

#[test]
fn nextgen_fast_slide_rises_to_the_allowance_floor_from_the_start_of_step_overlap() {
    // A frictionless 3x1x2 box written to 30 stud/s (Roblox's solver trace, 60 and 240 Hz): each step lifts it by
    // f·0.1·(d − a) with d its overlap at the start of the step, f = 4K/(A + 4K) = 0.950254 and a = −0.0025262.
    let (vm, engine) = make(Some(PhysicsSolver::NextGeneration));
    run(&vm, &engine, r#"
        workspace.Gravity = 196.2
        local floor = Instance.new("Part")
        floor.Anchored, floor.Size, floor.Position = true, Vector3.new(170, 2, 5), Vector3.new(0, -1, 0)
        floor.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0, 1, 1)
        floor.Parent = workspace
        local box = Instance.new("Part")
        box.Name, box.Size, box.Position = "Box", Vector3.new(3, 1, 2), Vector3.new(-40, 0.5, 0)
        box.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0, 1, 1)
        box.Parent = workspace
    "#);
    frames(&vm, &engine, 7);
    run(&vm, &engine, "workspace:SetAttribute('Before', workspace.Box.Position.Y) workspace.Box.AssemblyLinearVelocity = Vector3.new(30, 0, 0)");
    frames(&vm, &engine, 1);
    run(&vm, &engine, r#"
        local y0, box = workspace:GetAttribute("Before"), workspace.Box
        local creep, dt = -box.AssemblyLinearVelocity.Y, 1 / 240
        local d, y = 0.5 - y0, y0
        for _ = 1, 4 do
            local lift = 0.950254 * 0.1 * (d - -0.0025262)
            d += creep * dt - lift
            y += lift - creep * dt
        end
        assert(math.abs(box.Position.Y - y) < 3e-7, string.format("%.9f against %.9f", box.Position.Y, y))
    "#);
}
