# Locked/free rotor verification and local damping diagnostics

`studies/aeroelastic/verify_rotor_boundary_modes.m` creates a separate structural
verification using the complete turbine mesh. It does not change production
configurations, the prescribed rotor motion, or aerodynamic campaigns.

Run from the repository root in MATLAB R2026a:

```matlab
addpath('studies/aeroelastic');
verify_rotor_boundary_modes;
```

Render figures with Python 3.12:

```sh
.venv-tecplot/bin/python studies/aeroelastic/plot_rotor_boundary_modes.py
```

The plotting command also reads the 0:0.25:12 rpm sweep produced by
`compare_rotor_modes`, documented in `rotor_modes_comparison.md`. Both input
folders can be overridden with `--folder` and `--spin-folder`.

## Mechanical cases

At zero speed, without gravity or aerodynamic forces, the locked case enforces
one exact constraint: axial relative hub/nacelle rotation vanishes. A nullspace
basis reduces 804 independent coordinates to 803. No penalty stiffness is used.
The first locked circular frequency is 1.05779677 rad/s.

The free case retains 804 coordinates and projects the six-component relative
connection law onto translations and rotations transverse to the shaft. The
production shaft spring is not altered. The known rotor rigid-rotation pattern
is tested against compatibility and stiffness, then deflated in mass-whitened
coordinates to compute elastic modes. The zero is identified analytically, not
by clipping an eigenvalue. Its normalized stiffness residual is 1.26e-19; the
raw generalized eigenvalue is approximately 6.38e-11 1/s^2 and the next is 1.14335.
The undamped free scalar coordinate has a double zero state-space pole and
solution A+B*t. Applying mass-proportional damping changes this pair to 0 and
-alpha; an elastically free coordinate need not be undamped.

## Damping and periodic mass

Five Rayleigh targets (0, 0.5, 1, 2, 5 percent) use fixed target frequencies of
0.2 and 2 Hz. Locked poles follow the classical scalar expression, checked
against the full projected equations. At 12 rpm, finite connection and all
transport derivatives are retained in local homologous MBC. Thirty candidates
are matched to twelve branches between targets; minimum step MAC is 0.878.
Residuals and phase-invariant imaginary mass-norm fractions are stored.
These are local poles, not Floquet exponents or aeroelastic stability results.

Mass is sampled at 81 times over two revolutions at 12 rpm. Physical nodal and
restricted mass matrices recover their values after 5 seconds to relative error
below 1.8e-16. Frobenius variation ratios use fixed coordinates and units and
are not invariant physical energy measures. Entry (348,347), rotational z/y
of node 58, is plotted in kg m^2. Some entries repeat after half a revolution;
5 seconds is a verified period, not necessarily their fundamental period.

## Outputs and checks

The default output is `runs/rotor_boundary_20261128`: `summary.json`, compact
`modes.mat` (geometry, nodal shapes, report), and `report/` (PDF, PNG, damping CSV).
Assertions check positive locked frequencies, one free mechanism, compatibility,
zero-vector residual, positive deflated elastic spectrum, damped QEP action
residuals, and periodicity. No transient integrations are added to the campaign
counts. Shape drawings normalize maximum nodal translation to 20 m only for
visibility. Spectral-line heights are arbitrary, not response amplitudes.
