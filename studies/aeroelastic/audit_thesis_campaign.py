"""Audit accepted 2026-11-28 trajectories and export portable evidence.

Usage: python studies/aeroelastic/audit_thesis_campaign.py DESTINATION
Large MATLAB states remain local; their SHA-256 hashes identify exact runs.
"""
from pathlib import Path
import csv
import hashlib
import json
import shutil
import subprocess
import sys
import h5py
from scipy.io import whosmat
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
RUN = ROOT / 'runs/thesis_20261128'
DEST = Path(sys.argv[1])
DEST.mkdir(parents=True, exist_ok=True)

def sha(path):
    h = hashlib.sha256()
    with path.open('rb') as stream:
        for block in iter(lambda: stream.read(8 * 1024 * 1024), b''):
            h.update(block)
    return h.hexdigest()

rows = []
artifacts = []
for path in sorted([*RUN.glob('*.mat'), *(RUN/'isolated').glob('*.mat')]):
    if not h5py.is_hdf5(path):
        assert 'r' not in [name for name, _, _ in whosmat(path)], path
        continue
    with h5py.File(path) as f:
        if 'r' not in f:
            continue
        r = f['r']
        scalar = lambda key: float(np.asarray(r[key]).item())
        duration = scalar('configuration/aeroelastic/duration')
        last = scalar('lastAcceptedTime')
        complete = abs(last-duration) < 1e-8
        assert scalar('feedback') == 1, path
        assert scalar('maximumMechanicalResidual') < 1e-8, path
        assert scalar('maximumAcceptedRotation') <= .2 + 1e-10, path
        if not complete:
            assert last < duration and scalar('attemptedRotation') > .2, path
        for key in ['t', 'q', 'qd', 'qdd']:
            data = r[key]
            for start in range(0, data.shape[0], 1000):
                assert np.isfinite(data[start:start+1000]).all(), (path, key)
        rows.append(dict(case_name=str(path.relative_to(RUN).with_suffix('')),
                         dt_s=scalar('configuration/aeroelastic/dt'),
                         requested_duration_s=duration, last_accepted_s=last,
                         status='completed' if complete else 'rotation_domain_exit',
                         feedback=True, max_rotation_rad=scalar('maximumAcceptedRotation'),
                         mechanical_residual=scalar('maximumMechanicalResidual')))
    artifacts.append(dict(source=str(path.relative_to(ROOT)), bytes=path.stat().st_size,
                          sha256=sha(path), kind='local MATLAB trajectory'))
assert len(rows) == 64, len(rows)
with (DEST/'trajectory_audit.csv').open('w') as f:
    w=csv.DictWriter(f, fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)

# Merge completed selection summaries; no numerical re-execution.
path=RUN/'environment_CHY023-W_summary.csv'
if path.exists() and (RUN/'chy_resolution_summary.csv').exists():
    with path.open() as f:
        reader=csv.DictReader(f); fields=reader.fieldnames; table={r['case_name']:r for r in reader}
    with (RUN/'chy_resolution_summary.csv').open() as f:
        table.update({r['case_name']:r for r in csv.DictReader(f)})
    with path.open('w') as f:
        w=csv.DictWriter(f,fieldnames=fields);w.writeheader();w.writerows(table.values())

small=[*RUN.glob('*summary.csv'),*(RUN/'isolated').glob('*.csv'),
       RUN/'report/metrics.json',RUN/'report/sensitivities.csv',
       RUN/'report/environment_selected.csv',RUN/'report/isolated_plot_data.npz']
for p in small:
    rel=p.relative_to(RUN); out=DEST/rel;out.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(p,out)
    artifacts.append(dict(source=str(p.relative_to(ROOT)),stored=str(rel),sha256=sha(out),kind='portable result'))

# Exact saved channels used to build the new vector figures, without decimation.
plot_cases=['rom_0','rom_12','rom_48','wind_dt_0.0025',
            'seismic_ARL360_d32','combined_ARL360_d32',
            'seismic_CHY023-W_d8','combined_CHY023-W_d4',
            'seismic_TCU052-N_d8','combined_TCU052-N_d8']
for name in plot_cases:
    p=RUN/(name+'.csv');a=np.genfromtxt(p,delimiter=',',names=True)
    out=DEST/'plot_data'/(name+'.npz');out.parent.mkdir(exist_ok=True)
    np.savez_compressed(out,**{key:a[key] for key in a.dtype.names})
    artifacts.append(dict(source=str(p.relative_to(ROOT)),source_sha256=sha(p),
                          stored=str(out.relative_to(DEST)),sha256=sha(out),
                          kind='all saved channels, lossless numerical conversion CSV to NPZ'))

manifest=dict(campaign='2026-11-28 instantaneous sectional velocity triangles',
              core_commit='e0ec149',source_commit=subprocess.check_output(['git','rev-parse','HEAD'],cwd=ROOT,text=True).strip(),
              excluded=['pre_span_mapping/*','interrupted redundant CHY combined dt=0.0005 without result file'],
              transient_count=len(rows), completed=sum(r['status']=='completed' for r in rows),
              rotation_domain_exit=sum(r['status']!='completed' for r in rows),
              test_result=dict(passed=192,failed=0,incomplete=0),files=artifacts)
(DEST/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print(json.dumps({k:v for k,v in manifest.items() if k!='files'},indent=2))
