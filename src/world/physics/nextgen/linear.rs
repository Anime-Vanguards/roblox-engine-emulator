//! The linear solves inside each Newton step, chosen by island size as Roblox's solver trace names them
//! (Studio 0.749, spec/nextgen-solver.md §2): a direct solve per body (`Direct_BlockDiagonal`), a direct solve of the
//! coupled pair (`Direct_TwoBody`), and block-Jacobi preconditioned conjugate residuals over the whole island for three
//! or more bodies (`Iterative_PCR`, `Iterative_PCR_SIMD`), stopping at relative 0.01 or absolute 0.001.

/// Backtrack a Newton direction when the quadratic row residual adds more work
/// than the linear model removes. The three coefficients multiply s², s³ and s⁴.
pub(super) fn step_fraction(descent: f64, work: [f64; 3]) -> f64 {
    if work == [0.0; 3] { return 1.0; }
    if !descent.is_finite() || descent <= 0.0 || !work.iter().all(|v| v.is_finite()) { return 0.0; }
    let [quadratic, cubic, quartic] = work;
    let mut s = 1.0;
    for _ in 0..=40 {
        if s * (quadratic + s * (cubic + s * quartic)) <= (1.0 - 0.5 * s) * descent { return s; }
        s *= 0.5;
    }
    0.0
}

/// Solve the symmetric positive definite `a` x = b in place (b becomes x) by Cholesky. `n` is the order, `a` row-major.
/// Returns false when the matrix is not positive definite; b is then left as it was.
pub(super) fn cholesky(a: &mut [f64], b: &mut [f64], n: usize) -> bool {
    debug_assert!(a.len() >= n * n && b.len() >= n);
    if !factor(a, n) { return false; }
    substitute(a, b, n);
    true
}

/// Factor `a` in place into its Cholesky factor L (lower triangle); false when it is not positive definite.
fn factor(a: &mut [f64], n: usize) -> bool {
    for j in 0..n {
        let mut d = a[j * n + j];
        for k in 0..j { d -= a[j * n + k] * a[j * n + k]; }
        if d <= 0.0 || !d.is_finite() { return false; }
        let d = d.sqrt();
        a[j * n + j] = d;
        for i in j + 1..n {
            let mut s = a[i * n + j];
            for k in 0..j { s -= a[i * n + k] * a[j * n + k]; }
            a[i * n + j] = s / d;
        }
    }
    true
}

/// Solve L Lᵀ x = b in place with the factor from [`factor`].
fn substitute(a: &[f64], b: &mut [f64], n: usize) {
    for i in 0..n {
        let mut s = b[i];
        for k in 0..i { s -= a[i * n + k] * b[k]; }
        b[i] = s / a[i * n + i];
    }
    for i in (0..n).rev() {
        let mut s = b[i];
        for k in i + 1..n { s -= a[k * n + i] * b[k]; }
        b[i] = s / a[i * n + i];
    }
}

/// Scratch for the preconditioned conjugate residual method, reused across steps.
#[derive(Default)]
pub(super) struct Pcr {
    r: Vec<f64>,
    z: Vec<f64>,
    p: Vec<f64>,
    ap: Vec<f64>,
    az: Vec<f64>,
    mz: Vec<f64>,
}

/// When PCR stops: the preconditioned residual at `relative` of its start or `absolute`, or after `cap` iterations.
#[derive(Clone, Copy)]
pub(super) struct Stop {
    pub relative: f64,
    pub absolute: f64,
    pub cap: usize,
}

pub(super) struct PcrResult {
    pub iterations: usize,
    pub residual: f64,
}

impl Pcr {
    /// Solve A x = b with x starting at zero, A given by `apply(x, y)` (y = A x) and the preconditioner by
    /// `precondition(r, z)` (z = D⁻¹ r, D symmetric positive definite). Stops when the preconditioned residual norm falls
    /// to `relative` of its start or to `absolute`, or after `cap` iterations, with at least one.
    pub fn solve(&mut self, n: usize, b: &[f64], x: &mut [f64], stop: Stop, precondition: impl Fn(&[f64], &mut [f64]),
        mut apply: impl FnMut(&[f64], &mut [f64])) -> PcrResult {
        let Stop { relative, absolute, cap } = stop;
        for v in [&mut self.r, &mut self.z, &mut self.p, &mut self.ap, &mut self.az, &mut self.mz] {
            v.clear();
            v.resize(n, 0.0);
        }
        x[..n].fill(0.0);
        self.r.copy_from_slice(&b[..n]);
        precondition(&self.r, &mut self.z);
        // Roblox's stop rule (NEXTGEN-MEASURE, all 2,114 logged Newton solves of six chains): the preconditioned residual
        // ‖D⁻¹r‖₂ at 0.01 of its start or 0.001, after at least one iteration.
        let norm = |z: &[f64]| z.iter().map(|a| a * a).sum::<f64>().sqrt();
        let start = norm(&self.z);
        let goal = (relative * start).max(absolute);
        if start == 0.0 || !start.is_finite() { return PcrResult { iterations: 0, residual: start }; }
        apply(&self.z, &mut self.az);
        self.p.copy_from_slice(&self.z);
        self.ap.copy_from_slice(&self.az);
        let mut rz = dot(&self.z, &self.az);
        let mut residual = start;
        let mut iterations = 0;
        while iterations < cap {
            iterations += 1;
            precondition(&self.ap, &mut self.mz);
            let denominator = dot(&self.ap, &self.mz);
            if denominator <= 0.0 || !denominator.is_finite() { break; }
            let alpha = rz / denominator;
            for (((x, r), z), ((p, ap), mz)) in x.iter_mut().zip(&mut self.r).zip(&mut self.z).zip(self.p.iter().zip(&self.ap).zip(&self.mz)) {
                *x += alpha * p;
                *r -= alpha * ap;
                *z -= alpha * mz;
            }
            residual = norm(&self.z);
            if residual <= goal { break; }
            apply(&self.z, &mut self.az);
            let next = dot(&self.z, &self.az);
            if rz == 0.0 || rz.is_nan() { break; }
            let beta = next / rz;
            rz = next;
            for i in 0..n {
                self.p[i] = self.z[i] + beta * self.p[i];
                self.ap[i] = self.az[i] + beta * self.ap[i];
            }
        }
        PcrResult { iterations, residual }
    }
}

/// The inverse of a symmetric positive definite 6x6 block (row-major), by Cholesky; None when it is not definite.
pub(super) fn invert6(block: &[f64; 36]) -> Option<[f64; 36]> {
    // One factor, six substitutions (bit-identical to six full solves).
    let mut lower = *block;
    if !factor(&mut lower, 6) { return None; }
    let mut inverse = [0.0; 36];
    for c in 0..6 {
        let mut e = [0.0; 6];
        e[c] = 1.0;
        substitute(&lower, &mut e, 6);
        for r in 0..6 { inverse[r * 6 + c] = e[r]; }
    }
    // Exactly symmetric, so the preconditioned recurrences see a symmetric D⁻¹.
    for r in 0..6 { for c in r + 1..6 { let m = 0.5 * (inverse[r * 6 + c] + inverse[c * 6 + r]); inverse[r * 6 + c] = m; inverse[c * 6 + r] = m; } }
    Some(inverse)
}

#[inline]
fn dot(a: &[f64], b: &[f64]) -> f64 {
    let mut s = [0.0f64; 4];
    let chunks = a.len() / 4;
    for c in 0..chunks {
        for l in 0..4 { s[l] += a[4 * c + l] * b[4 * c + l]; }
    }
    let mut total = (s[0] + s[1]) + (s[2] + s[3]);
    for i in 4 * chunks..a.len() { total += a[i] * b[i]; }
    total
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn nextgen_backtracking_discards_an_unresolvable_direction() {
        assert_eq!(step_fraction(1e-200, [1e200, 0.0, 0.0]), 0.0);
        assert_eq!(step_fraction(1.0, [0.0, 0.0, 1.0]), 0.5);
    }

    #[test]
    fn nextgen_block_inverse_matches_six_full_solves() {
        let mut block = [0.0; 36];
        for r in 0..6 { for c in 0..6 { block[r * 6 + c] = ((r + 1) * (c + 1)) as f64 + if r == c { 0.125 } else { 0.0 }; } }
        let inverse = invert6(&block).unwrap();
        for c in 0..6 {
            let mut a = block;
            let mut e = [0.0; 6];
            e[c] = 1.0;
            assert!(cholesky(&mut a, &mut e, 6));
            for r in 0..6 {
                let symmetric = 0.5 * (e[r] + { let mut b = block; let mut f = [0.0; 6]; f[r] = 1.0; cholesky(&mut b, &mut f, 6); f[c] });
                assert_eq!(inverse[r * 6 + c].to_bits(), symmetric.to_bits());
            }
        }
        let mut singular = block;
        singular[0] = -1.0;
        assert!(invert6(&singular).is_none());
    }

    #[test]
    fn nextgen_cholesky_and_pcr_solve_the_same_spd_system() {
        // A tridiagonal chain with a stiff coupling, as a hanging joint chain gives.
        let n = 12;
        let mut a = vec![0.0; n * n];
        for i in 0..n {
            a[i * n + i] = 2.0 + 1000.0 * if i + 1 < n { 1.0 } else { 0.0 } + if i > 0 { 1000.0 } else { 0.0 };
            if i + 1 < n { a[i * n + i + 1] = -1000.0; a[(i + 1) * n + i] = -1000.0; }
        }
        let b: Vec<f64> = (0..n).map(|i| (i as f64 * 0.37).sin()).collect();
        let mut dense = a.clone();
        let mut x = b.clone();
        assert!(cholesky(&mut dense, &mut x, n));
        let inv_diag: Vec<f64> = (0..n).map(|i| 1.0 / a[i * n + i]).collect();
        let mut y = vec![0.0; n];
        let precondition = |r: &[f64], z: &mut [f64]| for i in 0..n { z[i] = r[i] * inv_diag[i]; };
        let result = Pcr::default().solve(n, &b, &mut y, Stop { relative: 1e-12, absolute: 0.0, cap: 200 }, precondition, |v, out| {
            for i in 0..n { out[i] = (0..n).map(|k| a[i * n + k] * v[k]).sum(); }
        });
        assert!(result.iterations <= n + 1, "{} iterations", result.iterations);
        for i in 0..n { assert!((x[i] - y[i]).abs() <= 1e-9 * x[i].abs().max(1.0), "{i}: {} {}", x[i], y[i]); }
    }
}
