//! SkateboardPlatform's own force (spec/skateboard.md). Studio applies it to a board that is an assembly by itself, on
//! both solvers, as an acceleration that joins gravity in the same integration.
use glam::{Mat3, Vec3};
use crate::{ClassId, InstanceId, NameId, State};

/// Throttle's force along the LookVector while the board's forward speed is below `DRIVE_SPEED`.
/// measure-movers/skateboard-floor, BoardThrottle (Studio 0.749 NextGen and 0.747): the 5.6-mass board gains
/// −4.48088 stud/s a frame against 1.4715 of kinetic friction, 357.14 stud/s² = 2000/5.6, on every residue.
const DRIVE_FORCE: f32 = 2000.0;
/// The drive stays off on a frame that starts at 40.33 or 40.39 stud/s forward and pushes at 38.86 and 38.92.
const DRIVE_SPEED: f32 = 40.0;

#[derive(Clone, Copy)]
pub(super) struct Names { class: ClassId, throttle: NameId }

impl Names {
    pub fn resolve(r: &crate::Reflection) -> Option<Self> {
        Some(Self { class: r.class_id("SkateboardPlatform")?, throttle: r.name_id("Throttle")? })
    }
}

/// The board's axes in its body frame and the Throttle read at the start of the frame.
#[derive(Clone, Copy)]
pub(super) struct Board { up: Vec3, look: Vec3, pub throttle: f32 }

impl Board {
    /// A board that makes up a single-part assembly. Its part's rotation is `part` in the body frame.
    pub fn of(state: &State, names: Option<Names>, part: InstanceId, rotation: Mat3) -> Option<Self> {
        let names = names?;
        (state.dom.class_of(part) == names.class).then(|| Self { up: rotation.y_axis, look: -rotation.z_axis, throttle: 0.0 })
    }

    pub fn read(&mut self, state: &State, names: Option<Names>, part: InstanceId) {
        let Some(names) = names else { return };
        self.throttle = state.dom.number(part, names.throttle).unwrap_or(0.0) as f32;
    }

    /// The board's acceleration in place of gravity `g`, with the body turned by `rotation`, moving at `linear`.
    ///
    /// measure-movers/skateboard-air (Studio 0.749 NextGen, 4 residues, and 0.747): a free board falls at g along its
    /// own −UpVector plus 0.5·g, with no torque. Upright 1.5 g down, upside down 0.5 g up, on its side (1, −0.5)·g,
    /// nose down (0, −0.5, −1)·g, tilted 30° (0.5, −1.366)·g; the same for density 0.3 and 5, a 4×1×8 board and the
    /// default 4×1.2×2, and at Gravity 50 (skateboard-air-gravity-50). On a floor it presses with 1.5·m·g
    /// (skateboard-floor: a pushed board stops after 3.48 studs where a Part stops after 5.20).
    pub fn acceleration(&self, rotation: Mat3, g: Vec3, linear: Vec3, mass: f32) -> Vec3 {
        let up = rotation * self.up;
        let mut a = up * -g.length() + g * 0.5;
        if self.throttle != 0.0 {
            let look = rotation * self.look;
            if linear.dot(look) * self.throttle.signum() < DRIVE_SPEED * self.throttle.abs() {
                a += look * (DRIVE_FORCE * self.throttle / mass);
            }
        }
        a
    }
}

#[cfg(test)]
mod tests {
    use crate::{Engine, Options, PhysicsSolver, RunContext, lua, world::tests::run};

    #[test]
    fn skateboard_falls_along_its_own_down_axis_on_both_solvers() {
        for solver in [PhysicsSolver::Legacy, PhysicsSolver::NextGeneration] {
            let engine = Engine::new(Options { physics: true, mode: "play".into(), run_context: RunContext::Server,
                physics_solver: Some(solver), ..Options::default() }).unwrap();
            let vm = mlua::Lua::new();
            lua::start(&vm, &engine).unwrap();
            super::super::set_test_clock(&engine, Some(0), None);
            run(&vm, &engine, r#"
                local function make(class, name, x, cf)
                    local p = Instance.new(class)
                    p.Name, p.Size, p.CFrame, p.Parent = name, Vector3.new(2, 1, 4), CFrame.new(x, 300, 0) * cf, workspace
                end
                make("Part", "Plain", 0, CFrame.identity)
                make("SkateboardPlatform", "Upright", 30, CFrame.identity)
                make("SkateboardPlatform", "UpsideDown", 60, CFrame.Angles(0, 0, math.pi))
                make("SkateboardPlatform", "OnSide", 90, CFrame.Angles(0, 0, math.pi / 2))
            "#);
            for _ in 0..3 { crate::scheduler::step(&vm, &engine, Some(1.0 / 60.0)).unwrap(); }
            run(&vm, &engine, r#"
                local g = workspace.Plain.AssemblyLinearVelocity.Y
                assert(g < 0)
                local function near(v, want) assert((v - want).Magnitude < 1e-3 * math.abs(g), tostring(v) .. " vs " .. tostring(want)) end
                near(workspace.Upright.AssemblyLinearVelocity, Vector3.new(0, 1.5 * g, 0))
                near(workspace.UpsideDown.AssemblyLinearVelocity, Vector3.new(0, -0.5 * g, 0))
                near(workspace.OnSide.AssemblyLinearVelocity, Vector3.new(-g, 0.5 * g, 0))
                assert(workspace.OnSide.AssemblyAngularVelocity.Magnitude == 0)
            "#);
        }
    }
}
