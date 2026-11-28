# Complete turbine: modes at 0 and 12 rpm

The thesis comparison uses the full 804-coordinate turbine in both cases.
It is distinct from a full-versus-ROM comparison. The same mesh, geometry,
fixed base and connection stiffnesses are retained. Gravity, Rayleigh damping
and aerodynamic loads/tangents are excluded to isolate structural spin effects.
The production unit-spin prestress approximation, gyroscopic terms and exact
moving-constraint derivatives are included.

The transformation `aero.turbine_mbc_operators` applies homologous blade frames
and collective/cosine/sine coordinates to the actual LTV structural operators.
It retains all 804 coordinates and both time derivatives of the transformation.
The local eigenproblem is evaluated at azimuth zero; it does not average the
operators or compute Floquet modes. A 12-azimuth check quantifies remaining
periodicity. The largest Frobenius-relative variations are about 0.00182 percent
for M, 0.0394 percent for D and 0.0369 percent for K.

Run from the repository root:

```matlab
addpath('studies/aeroelastic');
compare_rotor_modes;
```

```sh
.venv-tecplot/bin/python studies/aeroelastic/plot_rotor_modes.py
```

The default folder is `runs/spin_modes_20261128`. The MATLAB function accepts
`(folder,rpmStep)`; the default increment is 0.25 rpm. The Python script accepts
`--folder`. Thirty candidates are used to track the first twelve branches by
one-to-one mass-weighted MAC assignment. Halving the increment from 0.5 to
0.25 rpm retains the endpoint assignments. The minimum stepwise MAC is 0.827;
the close 10--11 pair changes character near the final speed. Frequency ordering
at 12 rpm happens to agree with the branch labels, but labels alone do not
define unchanged physical character.

The endpoint eigenvalues are checked independently with a mass-scaled standard
state-space problem; the maximum relative discrepancy is 1.22e-10. Small real
parts in the local pencil are not interpreted as physical damping or periodic
stability. The table reports abs(imag(lambda)) and 2*pi/abs(imag(lambda)), not
abs(lambda) and not the rotor revolution period.

Four figure pages compare the real stationary shapes against both real and
quadrature components of the complex local shapes. Each mode is normalized to
a 20 m maximum nodal displacement over phase for graphical visibility. The
largest translational complex component defines phase zero; real/quadrature
relative scaling is preserved. Both components are displayed at azimuth zero,
not as positions of a physically rotating trajectory at two successive times.
Descriptions use component strain energy and inspection of blade motion.

Compact portable modes, geometry, numerical tables and manifest are provided
in the thesis at `evidence/data/rotor_modes_20261128`. Coupled transient
campaigns and the accepted component ROM are unchanged by this analysis.
