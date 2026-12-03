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
        scale: JOINT_PENALTY, position_scale: JOINT_PENALTY, positional: false, sign: 1.0, boundary: 0.0, write: Write::None, active: true, p: 0.0, h: [0.0; 3] };
    // A rope's one-sided row followed by a spring row, then a contact point.
    let mut eqs = [row(Kind::Normal, true, 20.0), row(Kind::Force, true, 3.0), row(Kind::Bounded, true, 7.0),
        row(Kind::Normal, false, 5.0), row(Kind::Tangent, false, 1.0), row(Kind::TangentSecond, false, 1.0)];
    super::NextGen::share_tangent_penalties(&mut eqs);
    assert_eq!(eqs.map(|eq| eq.k), [20.0, 3.0, 7.0, 5.0, 5.0, 5.0]);
}
