use godot::prelude::*;
struct Atelier;
#[gdextension]
unsafe impl ExtensionLibrary for Atelier {}
#[derive(GodotClass)]
#[class(base=RefCounted,init)]
struct Motion85 {
    rest: PackedVector3Array,
    lengths: PackedFloat64Array,
    gains: PackedFloat64Array,
    radii: PackedFloat64Array,
    retention: PackedFloat32Array,
    flare: PackedFloat32Array,
}
type V = Vector3;
const ROWS: usize = 6;
const STEP: f32 = 1.0 / 90.0;
fn smooth(a: f64, b: f64, x: f64) -> f64 {
    let t = ((x - a) / (b - a)).clamp(0.0, 1.0);
    t * t * (3.0 - 2.0 * t)
}
fn limit(v: V, r: f32) -> V {
    let d = v.length();
    if d > r {
        v / d * r
    } else {
        v
    }
}
fn mix(p: V, q: V, t: f32) -> V {
    p + (q - p) * t
}
fn transform(t: &Transform3D, p: V) -> V {
    let [a, b, c] = t.basis.rows;
    V::new(a.dot(p), b.dot(p), c.dot(p)) + t.origin
}
struct Surface {
    fit: Vector4,
    hood: f64,
    contacts: i64,
}
impl Surface {
    // Match the chest-local envelope also used by the garment shader.
    fn resolve(&mut self, mut p: V, front: bool) -> V {
        let (x, y, z) = (p.x.abs() as f64, p.y as f64, p.z as f64);
        let w = self.fit.z as f64;
        if y <= 0.98 || y >= 1.47 || (x >= w + 0.046 && (self.hood <= 0.0 || x >= 0.15)) {
            return p;
        }
        let width = 1.0 - smooth(w - 0.015, w + 0.046, x);
        let active = width * smooth(0.98, 1.09, y) * (1.0 - smooth(1.39, 1.47, y));
        let shoulder = smooth(0.085, 0.15, x)
            * width
            * smooth(1.235, 1.34, y)
            * (1.0 - smooth(1.365, 1.43, y));
        if front {
            let fy = self.fit.y as f64;
            let boundary = (fy + (0.026 - fy) * smooth(1.265, 1.408, y))
                * (1.0 - 0.52 * smooth(0.105, 0.18, x));
            let bound = (boundary + 0.011).max(shoulder * (0.067 + (w - 0.21).max(0.0)));
            p.z = (z + (bound - z).max(0.0) * active) as f32;
            if self.hood > 0.0 && x > 0.075 && x < 0.15 && y > 1.30 && y < 1.44 {
                let collar = smooth(0.075, 0.098, x)
                    * (1.0 - smooth(0.12, 0.15, x))
                    * smooth(1.30, 1.34, y)
                    * (1.0 - smooth(1.40, 1.44, y));
                let depth = p.z as f64;
                p.z =
                    (depth + collar * (0.086 + 0.8 * (self.hood - 0.181) - depth).max(0.0)) as f32;
            }
        } else {
            let fw = self.fit.w as f64;
            let depth = fw + (self.fit.x as f64 - fw) * smooth(1.15, 1.29, y)
                - 0.05 * smooth(1.36, 1.46, y);
            p.z = (z + (-(depth + 0.014).max(shoulder * 0.132) - z).min(0.0) * active) as f32;
            if self.hood > 0.0 && x < 0.115 && y > 1.17 && y < 1.40 {
                let hood = (1.0 - smooth(0.065, 0.115, x))
                    * smooth(1.17, 1.22, y)
                    * (1.0 - smooth(1.34, 1.40, y));
                let depth = p.z as f64;
                p.z = (depth - hood * (depth + self.hood + 0.006).max(0.0)) as f32;
            }
        }
        if (p.z as f64 - z).abs() > 0.00001 {
            self.contacts += 1;
        }
        p
    }
}
#[godot_api]
impl Motion85 {
    #[func]
    fn setup_hair(
        &mut self,
        rest: PackedVector3Array,
        lengths: PackedFloat64Array,
        gains: PackedFloat64Array,
        radii: PackedFloat64Array,
        retention: PackedFloat32Array,
        flare: PackedFloat32Array,
    ) {
        self.rest = rest;
        self.lengths = lengths;
        self.gains = gains;
        self.radii = radii;
        self.retention = retention;
        self.flare = flare;
    }
    // A negative interpolation integrates one 90 Hz step; otherwise only
    // extrapolate the visible guides without advancing the simulation.
    #[func]
    fn guides(
        &self,
        mut points: PackedVector3Array,
        mut previous: PackedVector3Array,
        head: Transform3D,
        chest: Transform3D,
        local: Transform3D,
        travel: V,
        outward: V,
        fit: Vector4,
        hood: f64,
        lanes: i64,
        interpolation: f64,
        output: PackedVector3Array,
    ) -> VarArray {
        let n = lanes as usize * ROWS;
        if !matches!(lanes, 11 | 18)
            || [
                points.len(),
                previous.len(),
                self.rest.len(),
                self.gains.len(),
                self.lengths.len(),
                self.radii.len(),
                self.retention.len(),
                self.flare.len(),
            ]
            .iter()
            .any(|&v| v < n)
        {
            return varray![];
        }
        let mut surface = Surface {
            fit,
            hood,
            contacts: 0,
        };
        let rest = self.rest.as_slice();
        let integrate = interpolation < 0.0;
        let mut shifts = [V::ZERO; 108];
        if !integrate && output.len() == 108 {
            shifts[n..].copy_from_slice(&output.as_slice()[n..]);
        }
        let pos = points.as_mut_slice();
        let prev = previous.as_mut_slice();
        let (len, gain, radius, retain, flare) = (
            self.lengths.as_slice(),
            self.gains.as_slice(),
            self.radii.as_slice(),
            self.retention.as_slice(),
            self.flare.as_slice(),
        );
        for first in (0..n).step_by(ROWS) {
            let front = (42..66).contains(&first);
            let mut last = transform(&head, rest[first]);
            if integrate {
                pos[first] = last;
            }
            for i in first + 1..first + ROWS {
                if integrate {
                    let parent = pos[i - 1];
                    let target = transform(&head, rest[i]);
                    let mut p = pos[i];
                    let vel = travel + (p - prev[i] - travel) * retain[i];
                    prev[i] = p;
                    let force = (target - p + (parent - last) * 0.27) * (gain[i] as f32);
                    last = target;
                    p += vel + (force + V::DOWN * 1.8 + outward * flare[i]) * STEP * STEP;
                    let diff = p - target;
                    let d = diff.length() as f64;
                    let r = radius[i];
                    if d > r * 0.78 {
                        let excess = d - r * 0.78;
                        p = target
                            + diff
                                * (((r * 0.78 + excess / (1.0 + excess / (r * 0.22))) / d) as f32);
                    }
                    let axis = p - parent;
                    if axis.length_squared() > 0.0000001 {
                        p = mix(p, parent + axis / axis.length() * (len[i] as f32), 0.84);
                    }
                    let corrected = transform(&chest, surface.resolve(transform(&local, p), front));
                    if (corrected - p).length_squared() > 0.000001 {
                        prev[i] = mix(prev[i], corrected, 0.28);
                    }
                    pos[i] = corrected;
                } else {
                    let predicted = pos[i] + (pos[i] - prev[i]) * (interpolation as f32);
                    let visible =
                        transform(&chest, surface.resolve(transform(&local, predicted), front));
                    shifts[i] = transform(&head, visible) - rest[i];
                }
            }
        }
        if integrate {
            return varray![points, previous, surface.contacts];
        }
        if lanes == 18 {
            for row in 1..ROWS {
                for start in [row, row + 66] {
                    let center = shifts[start + 18];
                    for lane in 0..7 {
                        let i = start + lane * ROWS;
                        let diff = shifts[i] - center;
                        shifts[i] = center + diff * 0.42 + limit(diff, 0.006 * row as f32) * 0.58;
                    }
                }
            }
        }
        varray![PackedVector3Array::from(&shifts[..]), surface.contacts]
    }
    // All pleats read the previous substep before any position is written.
    #[func]
    fn pleats(
        &self,
        mut folds: PackedVector3Array,
        mut speed: PackedVector3Array,
        goals: PackedVector3Array,
        stiffness: PackedFloat32Array,
        count: i64,
        h: f64,
    ) -> VarArray {
        const N: usize = 24;
        if [folds.len(), speed.len(), goals.len(), stiffness.len()] != [N; 4]
            || !(1..=24).contains(&count)
        {
            return varray![];
        }
        let (p, v, g, k) = (
            folds.as_mut_slice(),
            speed.as_mut_slice(),
            goals.as_slice(),
            stiffness.as_slice(),
        );
        let step = h as f32;
        for _ in 0..count {
            for i in 0..N {
                let lap = p[(i + 1) % N] + p[(i + N - 1) % N] - p[i] * 2.0;
                v[i] += ((g[i] - p[i]) * k[i] + lap * 77.0 - v[i] * 11.8) * step;
            }
            for i in 0..N {
                let q = p[i] + v[i] * step;
                p[i] = V::new(
                    q.x.clamp(-0.018, 0.073),
                    q.y.clamp(-0.22, 0.22),
                    q.z.clamp(-0.007, 0.043),
                );
            }
        }
        varray![folds, speed]
    }
    #[func]
    fn fabric(
        &self,
        anchors: PackedVector3Array,
        last: PackedVector3Array,
        mut velocity: PackedVector3Array,
        mut speed: PackedVector3Array,
        mut offset: PackedVector3Array,
        dt: f64,
        drag: f64,
        gain: f64,
    ) -> VarArray {
        if [
            anchors.len(),
            last.len(),
            velocity.len(),
            speed.len(),
            offset.len(),
        ] != [6; 5]
            || !(0.00001..=0.15).contains(&dt)
        {
            return varray![];
        }
        let count = (dt * 120.0).ceil() as usize;
        let h = (dt / count as f64) as f32;
        let (a, b, v, s, p) = (
            anchors.as_slice(),
            last.as_slice(),
            velocity.as_mut_slice(),
            speed.as_mut_slice(),
            offset.as_mut_slice(),
        );
        for (i, k) in [103.0, 131.0, 156.0, 156.0, 94.0, 99.0]
            .into_iter()
            .enumerate()
        {
            let dv = ((a[i] - b[i]) / (dt as f32) - v[i]) * (drag as f32);
            v[i] += dv;
            let (response, cap) = match i {
                1 => (0.5, 0.028),
                2 | 3 => (0.34, 0.018),
                _ => (0.46, 0.04),
            };
            let force = limit(-dv / (dt as f32), 16.0) * (gain as f32) * response;
            for _ in 0..count {
                s[i] += (force - p[i] * k - s[i] * 14.0) * h;
                p[i] += s[i] * h;
            }
            p[i] = limit(p[i], cap);
        }
        varray![velocity, speed, offset]
    }
}
