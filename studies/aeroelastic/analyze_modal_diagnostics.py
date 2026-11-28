"""Compare modal diagnostics on identical saved time grids, without phase alignment."""
from pathlib import Path
import argparse,csv,json
import numpy as np
ROOT=Path(__file__).resolve().parents[2]; RUN=ROOT/'runs/rom_audit_20261128'; OLD=ROOT/'runs/thesis_20261128'
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--output',type=Path,default=RUN,
                    help='Metric destination; saved trajectories are only read.')
OUT=parser.parse_args().output
OUT.mkdir(parents=True,exist_ok=True)
def read(p):return np.genfromtxt(p,delimiter=',',names=True)
def channels(a):
 d={key:a[key] for key in a.dtype.names if key!='time_s'}
 d.update(hub_H=np.hypot(a['hub_x_m'],a['hub_y_m']),nacelle_aH=np.hypot(a['nacelle_ax_mps2'],a['nacelle_ay_mps2']),base_MH=np.hypot(a['base_Mx_Nm'],a['base_My_Nm']))
 return d
def compare(a,b,end=None):
 end=min(a['time_s'][-1],b['time_s'][-1],end or np.inf);use=a['time_s']<=end+1e-10;t=a['time_s'][use];out={}
 for key,x in channels(a).items():
  x=x[use];y=np.interp(t,b['time_s'],channels(b)[key]);norm=np.sqrt(np.trapezoid(y*y,t));peak=np.max(np.abs(y))
  out[key]={'history_percent':100*np.sqrt(np.trapezoid((x-y)**2,t))/max(norm,1e-30),'peak_percent':100*abs(np.max(abs(x))-peak)/max(peak,1e-30),'maximum_percent':100*np.max(abs(x-y))/max(peak,1e-30)}
 return {'end_s':float(t[-1]),'channels':out}
ref=read(OLD/'rom_0.csv');results={}
for p in sorted(RUN.glob('*.csv')):
 if p.stem.startswith(('corotating_','component_','fixed_','replay_')):
  if 'time_s' not in (a:=read(p)).dtype.names:continue
  results[p.stem]=compare(a,ref)
if (RUN/'complete_804.csv').exists():results['complete_804']=compare(read(RUN/'complete_804.csv'),read(RUN/'complete_0.csv'))
for m in [96,192]:
 p=RUN/f'fixed_{m}_fine.csv'
 if p.exists():results[f'fixed_{m}_time']=compare(read(OLD/f'rom_{m}.csv'),read(p))
(OUT/'metrics.json').write_text(json.dumps(results,indent=2)+'\n')
keys=['hub_H','tip1_x_m','nacelle_aH','base_MH','tip1_rotation_rad','nodal_aero_force_norm_N','nodal_aero_moment_norm_Nm']
for name,v in results.items():
 c=v['channels'];print(name, 'max history/peak original seven:', round(max(c[k]['history_percent'] for k in keys),6),round(max(c[k]['peak_percent'] for k in keys),6),'all channels:',round(max(x['history_percent'] for x in c.values()),6),round(max(x['peak_percent'] for x in c.values()),6))
validation={}
for p in sorted(RUN.glob('validation_*.csv')):
 if p.stem=='validation_summary':continue
 _,order,name=p.stem.split('_',2)
 value=compare(read(p),read(OLD/(name+'.csv')));value['blade_modes']=int(order);value['dimension']=174+3*int(order)
 value['reference_case']=name
 value['maximum_history_percent']=max(x['history_percent'] for x in value['channels'].values())
 value['maximum_peak_percent']=max(x['peak_percent'] for x in value['channels'].values())
 validation[p.stem]=value
(OUT/'validation_metrics.json').write_text(json.dumps(validation,indent=2)+'\n')
for name,v in validation.items():print(name, 'ALL history/peak',round(v['maximum_history_percent'],6),round(v['maximum_peak_percent'],6))
