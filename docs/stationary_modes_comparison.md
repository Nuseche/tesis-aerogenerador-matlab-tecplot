# Full and component-reduced modes at rest

This comparison uses the same structural assembly as the motion-dependent
sectional-load campaigns. It sets rotor speed, initial azimuth, gravity and
Rayleigh damping to zero, and does not evaluate aerodynamic forces or tangents.
The base is fixed and pitch is zero. Both models use the same 133 elements,
138 nodes, sectional properties, rigid offsets and connection stiffnesses.

The full constrained system has 804 coordinates. The Craig--Bampton ROM retains
174 boundary/non-interior coordinates and 40 fixed-interface modes per blade,
for a total of 294. The reference basis is mass-normalized and uses no response
snapshots. At rest, its transported and fixed representations coincide.

Run from the repository root:

```matlab
addpath('studies/aeroelastic');
compare_stationary_modes;
```

```sh
.venv-tecplot/bin/python studies/aeroelastic/plot_stationary_modes.py
```

An optional destination argument to the MATLAB function and `--folder` for the
Python script select another result directory. Results default to
`runs/stationary_modes_20261128`. Existing aeroelastic campaigns are not changed.

The solve checks zero nominal force, damping and constraint derivatives;
positive eigenvalues; real modes; dimensions; matrix congruence; and relative
eigenpair residuals. The first 12 full modes are matched to 24 reduced candidates
using the full independent-coordinate mass metric. Their matches are unique,
preserve the frequency ordering, and have MAC above 0.99999999. The largest
relative frequency discrepancy is 0.0002492811 percent (mode 12).
The full and reduced relative eigenpair residuals are 8.1412e-10 and 9.2057e-10.
The retained component basis and the eigenmodes of the reduced turbine are
different objects: the latter are reconstructed as T V w.

The plotting script exports four pages with three paired modes on each page,
plus two LaTeX tables with mode index, angular frequency, period and physical
description. It aligns the signs in the mass metric and uses the same scale
for each pair. A 20 m maximum displacement is a graphic normalization only.
Descriptions use component elastic energy and root-relative blade bending,
and preserve mixed modes instead of assigning every form to a pure direction.

These checks establish the representation of the first 12 structural modes at
rest. They do not replace the coupled transient tests of the ROM or demonstrate
accuracy over all 804 frequencies. Rayleigh coefficients remain those used by
the campaigns: their 1 percent targets are 0.2 and 2 Hz, not two computed modes.

Portable numerical evidence and figures are included in the thesis repository
under `evidence/data/stationary_modes_20261128` and
`figures/results/stationary_modes`.
