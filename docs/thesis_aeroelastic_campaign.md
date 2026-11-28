# Thesis campaign: instantaneous section loads, 28 November 2026

Every production run uses `aeroelastic.feedback=true`. Structural verification
tests retain their zero-aerodynamics limits.

## Reproduction

From the repository root in MATLAB R2026a:

    addpath('cases','studies/aeroelastic','tests');
    run_all_tests;
    run_thesis_campaign('rom');
    run_thesis_campaign('quadrature');
    run_thesis_campaign('sensitivity');
    run_thesis_campaign('environment');
    run_convergence_study('runs/thesis_20261128/isolated');
    run_thesis_isolated_conditions;
    assess_aerodynamic_time_scale('runs/thesis_20261128/isolated');

After the follow-up checks listed below, run
`python studies/aeroelastic/analyze_thesis_campaign.py` and
`python studies/aeroelastic/make_thesis_workflow.py`.
Histories and configuration-bearing MAT files are in `runs/thesis_20261128`.
The drivers reuse named files to resume a campaign. Use a new output directory
when changing the model or protocol.

## Coupling and recovery

`cfg.baseMotionFcn(t)` returns inertial vectors `displacement`, `velocity` and
`acceleration` in SI units. Base acceleration enters as the full mass projected
through the instantaneous constraints. Base velocity enters the section velocity
triangle; base displacement enters the spatial wind query. Structural damping
acts on deformation relative to the support.

`aero.record_base_motion` integrates piecewise-linear acceleration exactly, with
zero initial displacement and velocity. No baseline correction or amplitude
scaling is hidden. This is a kinematic convention, not independent evidence of
the ground displacement.

Saved aerodynamic loads are the predictor forces used by the integrator.
Reactions use the same forces and both constraint derivatives. Small projected
residuals check algebraic consistency, not time convergence or physical validity.

Optional `aeroelastic.modalOrder` constructs a fixed, mass-normalized structural
basis at the initial configuration. Loads are recomputed on each ROM's own
motion. This is not a multiblade-coordinate or rotating/adaptive basis.
Optional `aerodynamics.gaussPoints` permits 2, 4 or 8 points in this campaign.

Inherited blade arc lengths are approximately 100.0820, 100.0821 and 100.0899 m.
Properties tabulated on [0,100] m use normalized material arc coordinate
100*s/L_blade. Structural geometry and physical integration weights are unchanged.
The 8-point audit exposed previous out-of-table tip sampling. Superseded pilots
in `pre_span_mapping` are excluded from thesis evidence.

## Transient protocol

The complete turbine uses gravity, conventional pitch zero, no induced-velocity
callback, density 1.225 kg/m3, final speed 12 rpm and a 10 s smooth speed ramp.
Rayleigh coefficients are alpha=0.02284795/s and beta=0.001446863 s.
Elastic displacement and velocity start at zero; acceleration comes from the
balance. These are specified startup transients, not a pre-established generating
state. The initial gravity/wind response is included.

ROM: 8 s, uniform axial wind 6.134 m/s and two analytic sin-cubed base
translations; dt=0.0025 s, with the complete model also at 0.00125 s.
Quadrature and sensitivities: 20 s, uniform axial wind 6.134 m/s, dt=0.0025 s.
Five local parameters use centered relative increments 2% and 1%.
Environmental accelerograms retain original processed amplitudes, act along
global Y and start with the nominal ramp. DTU wind is uniform axial inflow,
not a measured rotor-wide field. Zero ambient wind still produces loads from
rotor motion. Combined cases are integrated directly, never superposed.

The 0.2 rad elastic-rotation guard defines a computational domain, not failure
or flutter. Partial results retain status and last accepted time. They cannot
provide whole-record peaks or stationary responses.

Isolated-blade tests have their own configuration: root radius 6 m, no gravity,
no structural damping, the declared reconstructed pitch and reference polars.
Convergence, autonomous linearized growth and comparison with UVLM are distinct.

Adaptive follow-up checks used in this revision:

    run_thesis_campaign('sensitivity_time');
    run_thesis_campaign('sensitivity_refinement');
    run_thesis_campaign('wind_refinement');
    run_thesis_campaign('arl_refinement');
    run_thesis_campaign('wind_startup');

The optional third argument to the environmental driver filters case names
(for example CHY023-W). Each selection writes its own summary, allowing
independent record campaigns without sharing output files.
Record histories are saved at half the input sampling interval; wind histories
at 0.02 s. Rotation screening and the maximum mechanical residual use every
integration step. Peak output values use the saved physical channels.
Environmental acceptance uses history and peak changes; pointwise maximum
changes are reported separately. The isolated study also tests its
fluctuation-normalized and maximum differences.

The full MATLAB suite passed 192 tests. The repository audit passed with Python
3.12, verifying 39 immutable input hashes. Python 3.9 is not a supported parser
for some pre-existing postprocessing files.

The CHY023-W combined record uses the first accepted complete pair, 0.002 and
0.001 s: all seven channel history and peak changes pass 1%, with maximum history
change 0.09815%. A redundant 0.0005 s attempt was interrupted after this check,
before producing a result file, and is not counted as physical domain exit.
The zero-ambient-wind CHY case retains its 0.001/0.0005 s pair.
The wind startup additionally uses 0.00125 s over 0--20 s.

Portable evidence can be audited and exported with Python 3.12:

    python studies/aeroelastic/audit_thesis_campaign.py PATH_TO_PORTABLE_EVIDENCE

This checks 64 finite feedback-enabled trajectories, mechanical residuals and
termination times, hashes the local MAT files, and exports exact saved figure
channels as compressed NumPy arrays. Superseded pilots are excluded.
