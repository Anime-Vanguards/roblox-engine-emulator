use super::{Pair, Rows};
use super::distance::{Gains, upper_stop};

pub(super) fn install_torsion_limit_alias(engine: &crate::Engine) {
    let reflection = &engine.reflection;
    let (Some(class), Some(alias), Some(limits)) = (reflection.class_id("TorsionSpringConstraint"),
        reflection.name_id("LimitEnabled"), reflection.name_id("LimitsEnabled")) else { return };
    // Both Studio 0.749 attachment-reads takes observe writes through either spelling.
    let backing = move |state: &crate::State| {
        if state.physics.as_ref().is_some_and(|scene| scene.next_generation()) { limits } else { alias }
    };
    let mut behaviors = engine.behaviors.borrow_mut();
    behaviors.add_getter(class, alias, crate::services::getter(move |_, engine, id| {
        let state = engine.state.borrow();
        Ok(mlua::Value::Boolean(state.dom.boolean(id, backing(&state)).unwrap_or_default()))
    }));
    behaviors.add_setter(class, alias, std::rc::Rc::new(move |lua, engine, id, value| {
        let property = engine.reflection.class_property(class, alias).expect("reflected torsion limit");
        let value = crate::lua::convert::coerce(lua, engine, property, &value)?;
        let mut state = engine.state.borrow_mut();
        let name = backing(&state);
        crate::instance::raw_set(&mut state, &engine.reflection, &engine.hooks.borrow(), id, name, value);
        Ok(())
    }));
}

fn torsion_correction(angle: f32, limit: f32, dt: f32) -> f32 {
    // At a 25-degree stop the 0.749 prefix probe settles at 26 degrees.
    // 165 degrees recovers 49.42191 degrees on a coarse start and
    // 59.08063 over four fine starts, including the solver's 250/251 factor.
    let excess = (angle - limit - 1.0_f32.to_radians()).max(0.0);
    excess.min(15.0_f32.to_radians() * (dt * 240.0)).sin()
}

pub(super) fn emit(pair: &Pair, rows: &mut Rows<'_>, gains: Gains, stop: Option<(f32, f32)>) {
    let [a, b] = pair.frames.map(|frame| frame.rot.y_axis);
    let cross = a.cross(b);
    let Some(axis) = cross.try_normalize() else { return };
    let angle = cross.length().atan2(a.dot(b));
    let row = pair.angular(axis);
    gains.emit(row, angle, rows);
    if let Some((limit, restitution)) = stop && angle >= limit {
        let mut stop = row;
        stop.block = 1;
        // The 25-degree stop keeps its impact impulse on the following solve.
        // In springs-and-lengths this yields -0.010633 rad/s at PH11.
        stop.warm_start_normal = true;
        let target = -restitution * pair.velocity(&stop).max(0.0);
        let mut stop = upper_stop(stop, torsion_correction(angle, limit, pair.dt), target);
        if std::env::var_os("REE_B_EXP_STICKY_TORSION").is_some() { stop.min_impulse = f32::NEG_INFINITY; }
        rows.push(stop);
    }
}
