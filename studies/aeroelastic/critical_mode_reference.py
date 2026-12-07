"""Exact damped single-mode control; ratios are modal, not Rayleigh targets."""
from pathlib import Path
import argparse,json
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
p=argparse.ArgumentParser();p.add_argument('--source',type=Path,required=True);p.add_argument('--out',type=Path,required=True);args=p.parse_args()
ev=args.out;fig=args.out;ev.mkdir(parents=True,exist_ok=True)
r=json.loads(args.source.read_text())
w=r['omegaLocked'][0]
reference_index=list(r['ratios']).index(.01)
z1=r['lockedDampingRatios'][0][reference_index]
assert w > 0 and z1 > 0
target=r['ratios'][reference_index]/z1
ratios=[0,.01,.05,1,1.5];t=np.linspace(0,20,2001);curves=[]
for z in ratios:
 if z<1:
  wd=w*np.sqrt(1-z*z);y=np.exp(-z*w*t)*(np.cos(wd*t)+z*w/wd*np.sin(wd*t))
 elif z==1:y=(1+w*t)*np.exp(-w*t)
 else:
  l1=-w*(z-np.sqrt(z*z-1));l2=-w*(z+np.sqrt(z*z-1));y=(-l2*np.exp(l1*t)+l1*np.exp(l2*t))/(l1-l2)
 assert abs(y[0]-1)<1e-12
 curves.append(y)
plt.rcParams.update({'font.family':'serif','font.size':9,'pdf.fonttype':42})
f,ax=plt.subplots(figsize=(6.2,3.4));styles=[':', '--','-.','-',(0,(5,2,1,2))]
for z,y,ls in zip(ratios,curves,styles):ax.plot(t,y,color='black',ls=ls,lw=1,label=f'{100*z:g}%')
ax.set(xlabel='$t$ [s]',ylabel=r'$\eta_1(t)/\eta_1(0)$',xlim=(0,20));ax.legend(ncol=5,loc='upper right',frameon=False);ax.set_ylim(-1.1,1.3);ax.grid(alpha=.15);f.tight_layout();f.savefig(fig/'amortiguamiento_critico.pdf');f.savefig(fig/'amortiguamiento_critico.png',dpi=150)
np.savetxt(ev/'critical_curves.csv',np.column_stack([t,*curves]),delimiter=',',header='time_s,zeta0,zeta001,zeta005,zeta1,zeta15',comments='')
(ev/'critical.json').write_text(json.dumps({'omega1_rad_s':w,'target_for_mode1_critical':target,'alpha_critical':r['alpha'][reference_index]/z1,'beta_critical':r['beta'][reference_index]/z1,'ratios':ratios,'conditions':'Exact single-mode solution, stopped locked turbine, initial displacement 1 and velocity 0. Ratios are modal, not Rayleigh target percentages.'},indent=2))

# Independent state-space exponential checks the analytic curves, including the repeated root.
from scipy.linalg import expm
for z,y in zip(ratios,curves):
 A=np.array([[0,1],[-w*w,-2*z*w]])
 for k in [0,17,100,501,1500,2000]:
  expected=(expm(A*t[k])@np.array([1.,0.]))[0]
  assert abs(expected-y[k])<1e-11
print('Five modal damping regimes verified against matrix exponential.')
