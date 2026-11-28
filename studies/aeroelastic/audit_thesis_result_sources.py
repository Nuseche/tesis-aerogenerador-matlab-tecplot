"""Verify saved thesis result hashes, feedback flags, domains and finite states."""
from pathlib import Path
import argparse,hashlib,json,csv
import h5py,numpy as np
ROOT=Path(__file__).resolve().parents[2]
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--thesis',type=Path,required=True)
parser.add_argument('--output',type=Path,required=True)
args=parser.parse_args();TH=args.thesis;OUT=args.output
OUT.mkdir(parents=True,exist_ok=True)
rows=[];checked=[]
def sha(p):
 h=hashlib.sha256()
 with p.open('rb') as f:
  for b in iter(lambda:f.read(8*1024*1024),b''):h.update(b)
 return h.hexdigest()
for campaign in ['aero_20261128','rom_audit_20261128']:
 base=TH/'evidence/data'/campaign
 manifest=json.loads((base/'manifest.json').read_text())
 for item in manifest['files']:
  path=base/item['stored'] if 'stored' in item else ROOT/item['source']
  assert path.exists(),path
  expected=item.get('source_sha256',item['sha256']) if 'stored' not in item else item['sha256']
  actual=sha(path);assert actual==expected,(path,actual)
  checked.append(dict(campaign=campaign,file=str(path),sha256=actual))
  if path.suffix!='.mat' or not h5py.is_hdf5(path):continue
  with h5py.File(path) as f:
   if 'r' not in f:continue
   r=f['r']; scalar=lambda k:float(np.asarray(r[k]).item())
   if 'lastAcceptedTime' not in r:continue
   replay=path.stem.startswith('replay_')
   feedback=bool(scalar('feedback')) if 'feedback' in r else False
   assert feedback or replay,path
   duration=scalar('configuration/aeroelastic/duration');last=scalar('lastAcceptedTime')
   resid=scalar('maximumMechanicalResidual');rot=scalar('maximumAcceptedRotation')
   assert resid<1e-8 and rot<=.2+1e-10,path
   complete=abs(duration-last)<1e-8
   if not complete:assert scalar('attemptedRotation')>.2,path
   for key in ['t','q','qd','qdd']:
    ds=r[key]
    for start in range(0,ds.shape[0],1000):assert np.isfinite(ds[start:start+1000]).all(),(path,key)
   rows.append(dict(campaign=campaign,case=path.stem,feedback=feedback,diagnostic_replay=replay and not feedback,duration_s=duration,last_accepted_s=last,complete=complete,max_rotation_rad=rot,residual=resid))
 for name,expected in manifest.get('portable_files',{}).items():
  path=base/name;actual=sha(path);assert actual==expected,path
  checked.append(dict(campaign=campaign,file=str(path),sha256=actual))
 print(campaign,'verified',flush=True)
with (OUT/'trajectory_review.csv').open('w') as f:
 w=csv.DictWriter(f,fieldnames=rows[0]);w.writeheader();w.writerows(rows)
(OUT/'result_integrity.json').write_text(json.dumps(dict(checked_files=len(checked),transients=len(rows),campaigns={c:dict(transients=sum(r['campaign']==c for r in rows),complete=sum(r['campaign']==c and r['complete'] for r in rows)) for c in ['aero_20261128','rom_audit_20261128']},files=checked),indent=2)+'\n')
print('Verified',len(checked),'files and',len(rows),'trajectories')
