//! Compact storage for five frequently replaced properties of welded parts.
//! All five values are final when written. Only their Value wrappers (including
//! the Rc that a script may retain) need allocating when read.
use super::{Dom, InstanceId, NameId, Props, Value, MOTION_ASSEMBLY_ANGULAR, MOTION_ASSEMBLY_LINEAR, MOTION_CFRAME, MOTION_ROT_VELOCITY, MOTION_VELOCITY};
use crate::world::frame;
use glam::{Affine3A, Vec3};
use rbx_dom_weak::types::{Variant, Vector3};
use std::{cell::OnceCell, rc::Rc};

pub struct Published {
    pub(super) frame: Affine3A,
    velocity: Vec3,
    linear: Vec3,
    spin: Vec3,
    names: [NameId; 5],
    slots: [usize; 5],
    pub(super) properties: Vec<(NameId, Value)>,
    wrapped: OnceCell<[Value; 5]>,
}

impl Published {
    fn wrap(&self) -> [Value; 5] {
        let v = |p: Vec3| Value::Vector3(Vector3::new(p.x, p.y, p.z));
        [Value::Dom(Rc::new(Variant::CFrame(frame::from_affine(&self.frame)))), v(self.velocity), v(self.linear), v(self.spin), v(self.spin)]
    }

    pub(super) fn get(&self, name: NameId) -> Option<&Value> {
        self.properties.binary_search_by_key(&name, |p| p.0).ok().map(|i| self.at(i))
    }

    pub(super) fn at(&self, index: usize) -> &Value {
        match self.slots.iter().position(|&slot| slot == index) {
            Some(i) => &self.wrapped.get_or_init(|| self.wrap())[i],
            None => &self.properties[index].1,
        }
    }

    pub(super) fn unpack(&mut self) -> Vec<(NameId, Value)> {
        let values = self.wrapped.take().unwrap_or_else(|| self.wrap());
        for (index, value) in self.slots.into_iter().zip(values) { self.properties[index].1 = value; }
        std::mem::take(&mut self.properties)
    }

    pub(super) fn update(&mut self, frame: Affine3A, velocity: Vec3, linear: Vec3, spin: Vec3) -> u8 {
        let mut changed = 0;
        if self.frame != frame { changed |= MOTION_CFRAME; }
        if self.velocity != velocity { changed |= MOTION_VELOCITY; }
        if self.linear != linear { changed |= MOTION_ASSEMBLY_LINEAR; }
        if self.spin != spin { changed |= MOTION_ASSEMBLY_ANGULAR | MOTION_ROT_VELOCITY; }
        // Equality ignores signed zero, but subsequent motion and reads see its bits.
        self.frame = frame;
        self.velocity = velocity;
        self.linear = linear;
        self.spin = spin;
        self.wrapped.take();
        changed
    }
}

impl Props {
    pub(in crate::dom) fn published(&mut self, names: [NameId; 5]) -> Option<&mut Published> {
        if let Props::Own(props) = self {
            let mut slots = [0; 5];
            for (slot, name) in slots.iter_mut().zip(names) {
                *slot = props.binary_search_by_key(&name, |p| p.0).ok()?;
            }
            let [cf, v, al, aa, rv] = slots;
            let Value::Dom(stored) = &props[cf].1 else { return None };
            let Variant::CFrame(cf) = &**stored else { return None };
            let vector = |i: usize| match props[i].1 { Value::Vector3(p) => Some(Vec3::new(p.x, p.y, p.z)), _ => None };
            let (velocity, linear, spin) = (vector(v)?, vector(al)?, vector(aa)?);
            if spin.to_array().map(f32::to_bits) != vector(rv)?.to_array().map(f32::to_bits) { return None; }
            let frame = frame::to_affine(cf);
            for slot in slots { props[slot].1 = Value::Nil; }
            *self = Props::Published(Box::new(Published {
                frame, velocity, linear, spin, names, slots, properties: std::mem::take(props), wrapped: OnceCell::new(),
            }));
        }
        match self {
            Props::Published(p) if p.names == names => Some(p),
            _ => None,
        }
    }
}

impl Dom {
    pub(crate) fn part_frame(&self, id: InstanceId, name: NameId) -> Affine3A {
        let instance = self.at(id);
        if let Props::Published(p) = &instance.props && p.names[0] == name { return p.frame; }
        frame::affine_of(self.raw_get_of(instance, name))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use glam::Quat;

    #[test]
    fn walking_batch_published_properties_keep_snapshots_versions_and_write_order() {
        let r = crate::Reflection::shared().unwrap();
        let [cf, v, al, aa, rv] = ["CFrame", "Velocity", "AssemblyLinearVelocity", "AssemblyAngularVelocity", "RotVelocity"]
            .map(|name| r.name_id(name).unwrap());
        let mut dom = Dom::new();
        let parts = [(); 2].map(|_| dom.create(&r, r.class_id("Part").unwrap()));
        let mut spare = None;
        let mut retained = Vec::new();
        for index in 0..20 {
            let centre = Vec3::new(1.0, -2.0, 3.0);
            let moved = Vec3::new(0.1, -0.0, -0.3);
            let turn = Quat::from_rotation_y(0.012);
            let delta = crate::dom::assembly_turn(centre, moved, turn);
            let written = parts.map(|part| {
                dom.write_part_motion::<false>(part, cf, v, Some(al), Some(aa), Some(rv), moved, None,
                    turn, None, Some(centre), Vec3::Z, Vec3::Y, &mut spare, (part == parts[1]).then_some(&delta))
            });
            assert_eq!(written[0], written[1]);
            let [a, b] = parts.map(|id| dom.at(id));
            assert_eq!(a.version, b.version);
            assert_eq!(a.props.len(), b.props.len());
            if index == 3 { assert!(matches!(b.props, Props::Published(..))); }
            if index > 8 { assert!(matches!(b.props, Props::Edited(..))); }
            if index % 3 == 0 {
                for ((name, value), (other, actual)) in a.props.iter().zip(b.props.iter()) {
                    assert_eq!(name, other);
                    assert!(value.same(actual) && value.same(b.stored(name).unwrap()));
                }
                retained.push((a.stored(cf).unwrap().clone(), b.stored(cf).unwrap().clone()));
            }
            if index == 8 {
                for id in parts { dom.at_mut(id).store(v, Value::Nil); }
            }
        }
        for (original, snapshot) in retained { assert!(original.same(&snapshot)); }
    }
}
