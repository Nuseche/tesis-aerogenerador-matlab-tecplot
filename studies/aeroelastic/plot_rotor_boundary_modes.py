"""Scientific figures for separate locked/free rotor checks and local spin sweep."""
from pathlib import Path
import argparse,json
import numpy as np
from scipy.io import loadmat
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from mpl_toolkits.mplot3d.art3d import Line3DCollection
root=Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser();p.add_argument('--folder',type=Path,default=root/'runs/rotor_boundary_20261128');p.add_argument('--spin-folder',type=Path,default=root/'runs/spin_modes_20261128');a=p.parse_args()
r=json.loads((a.folder/'summary.json').read_text());spin=json.loads((a.spin_folder/'summary.json').read_text());d=loadmat(a.folder/'modes.mat',squeeze_me=True)
out=a.folder/'report';out.mkdir(exist_ok=True)
plt.rcParams.update({'font.family':'serif','font.serif':['DejaVu Serif'],'font.size':9,'axes.labelsize':9,'xtick.labelsize':8,'ytick.labelsize':8,'pdf.fonttype':42})
xyz=d['xyz'];edges=np.vstack([d['elementNodes'].astype(int)-1,[[129,20],[129,56],[129,92],[128,129]]])
shapes=d['PhiLocked'].reshape(-1,6,12)[:,:3,:]
def save(fig,name):
 fig.savefig(out/(name+'.pdf'));fig.savefig(out/(name+'.png'),dpi=170);plt.close(fig)
def draw(ax,shape,label):
 shape=np.real(shape);scale=20/np.max(np.linalg.norm(shape,axis=1));moved=xyz+scale*shape
 ax.set_proj_type('ortho');ax.add_collection3d(Line3DCollection(xyz[edges],colors='.65',linewidths=.65,linestyles='dashed'));ax.add_collection3d(Line3DCollection(moved[edges],colors='.05',linewidths=1))
 ax.scatter(*moved[0],s=9,c='black',marker='s',depthshade=False)
 ax.set(xlim=(-48,55),ylim=(-116,116),zlim=(-5,272));ax.set_box_aspect((103,232,277),zoom=.85);ax.view_init(elev=12,azim=32)
 ax.set_xticks([0]);ax.set_yticks([-100,0,100]);ax.set_zticks([0,100,200]);ax.set_xlabel('$x$ [m]',labelpad=-1);ax.set_ylabel('$y$ [m]',labelpad=-1);ax.set_zlabel('$z$ [m]',labelpad=-3);ax.tick_params(pad=-2);ax.grid(False)
 for axis in [ax.xaxis,ax.yaxis,ax.zaxis]:axis.pane.fill=False;axis.pane.set_edgecolor('white');axis.line.set_color('.5')
 ax.text2D(.04,.93,label,transform=ax.transAxes)
for g in range(2):
 fig=plt.figure(figsize=(6.25,8))
 for k in range(6):draw(fig.add_subplot(3,2,k+1,projection='3d'),shapes[:,:,g*6+k],f'({chr(97+k)})')
 fig.subplots_adjust(left=.01,right=.99,top=.99,bottom=.025,wspace=.02,hspace=.02);save(fig,f'locked_{g*6+1:02d}_{g*6+6:02d}')
fig=plt.figure(figsize=(4,4));draw(fig.add_subplot(111,projection='3d'),d['PhiZero'].reshape(-1,6)[:,:3],'');fig.subplots_adjust(left=0,right=.98,bottom=.02,top=.99);save(fig,'free_zero')
fig,axes=plt.subplots(3,1,figsize=(6.25,4.5),sharex=True,layout='constrained')
for k,(ax,ws) in enumerate(zip(axes,[r['omegaLocked'],[0]+r['omegaFreeElastic'][:11],spin['omega12']])):
 ax.vlines(ws,0,1,color='black',lw=1);ax.set_ylim(0,1.2);ax.set_yticks([]);ax.set_xlim(-.18,10.7);ax.text(.01,.85,f'({chr(97+k)})',transform=ax.transAxes);ax.spines[['top','right','left']].set_visible(False)
axes[-1].set_xlabel(r'$\omega$ [rad/s]');save(fig,'spectra')
fig,axes=plt.subplots(2,1,figsize=(6.25,5.4),sharex=True,layout='constrained')
styles=['-', '--', '-.', ':', (0,(5,2,1,2)),(0,(3,1,1,1,1,1))]
for k,ax in enumerate(axes):
 for j in range(k*6,k*6+6):ax.plot(np.array(spin['rpm'])*np.pi/30,np.array(spin['lambdaImag'])[j],color=str(.08+.065*(j%6)),ls=styles[j%6],lw=1.15,label=f'{j+1}')
 ax.set_ylabel(r'$\omega_j$ [rad/s]');ax.text(.02,.91,f'({chr(97+k)})',transform=ax.transAxes);ax.legend(ncol=3,loc='upper left',bbox_to_anchor=(.11,1),frameon=False,fontsize=8);ax.grid(alpha=.15);ax.set_xlim(0,12*np.pi/30)
for ax in axes:
 low,high=ax.get_ylim();ax.set_ylim(low,high+.22*(high-low))
axes[-1].set_xlabel(r'$\Omega$ [rad/s]');save(fig,'campbell')
fig,axes=plt.subplots(2,1,figsize=(6.25,4.7),sharex=True,layout='constrained')
t=np.array(r['time']);axes[0].plot(t,np.array(r['massEntry'])/1e3,'k',lw=1.2);axes[0].set_ylabel(r'$M_{348,347}$ [$10^3$ kg m$^2$]')
for j,style in enumerate(['-','--']):axes[1].plot(t,100*np.array(r['massVariation'])[:,j],color='black',ls=style,label=['Nodal','Restringida'][j])
axes[1].set_ylabel('Variación relativa [%]');axes[1].legend(frameon=False,ncol=2);axes[1].set_xlabel('$t$ [s]')
for k,ax in enumerate(axes):ax.axvline(5,color='.6',ls=':',lw=.8);ax.text(.02,.88,f'({chr(97+k)})',transform=ax.transAxes);ax.grid(alpha=.12);ax.set_xlim(0,10)
save(fig,'mass_periodic')
fig,axes=plt.subplots(2,1,figsize=(6.25,5.1),layout='constrained')
markers=['o','s','^','D','x']
for k,z in enumerate(r['ratios']):
 axes[0].plot(np.array(r['lockedPoleReal'])[:,k],np.array(r['lockedPoleImag'])[:,k],linestyle='none',marker=markers[k],color='black',ms=4,mfc='none',label=f'{100*z:g}%')
 axes[1].plot(np.array(r['spinPoleReal'])[:,k],np.array(r['spinPoleImag'])[:,k],linestyle='none',marker=markers[k],color='black',ms=4,mfc='none')
for k,ax in enumerate(axes):ax.set(xlabel=r'$\sigma$ [s$^{-1}$]',ylabel=r'$\omega_d$ [rad/s]');ax.grid(alpha=.15);ax.text(.02,.9,f'({chr(97+k)})',transform=ax.transAxes)
for ax in axes:ax.set_ylim(.5,11.8)
axes[0].legend(frameon=False,ncol=5,loc='upper center',fontsize=8);save(fig,'damped_poles')
fig,axes=plt.subplots(5,1,figsize=(6.25,5),sharex=True,layout='constrained')
for k,ax in enumerate(axes):
 ax.vlines(np.array(r['lockedPoleImag'])[:,k],0,.8,color='black',lw=.8);ax.vlines(np.array(r['spinPoleImag'])[:,k],-.8,0,color='.35',lw=.8,ls='--');ax.axhline(0,color='.7',lw=.4);ax.set_yticks([]);ax.set_ylim(-1.1,1.1);ax.text(.01,.83,f'({chr(97+k)}) {100*r["ratios"][k]:g}%',transform=ax.transAxes);ax.spines[['top','right','left']].set_visible(False)
axes[-1].set_xlabel(r'$\omega_d$ [rad/s]');save(fig,'damped_spectra')
# All poles are exported, not only the representative rows printed in the thesis.
rows=[]
for k,z in enumerate(r['ratios']):
 for j in range(12):rows.append([z,j+1,r['lockedPoleReal'][j][k],r['lockedPoleImag'][j][k],r['spinPoleReal'][j][k],r['spinPoleImag'][j][k],r['spinComplexity'][j][k]])
np.savetxt(out/'damping.csv',rows,delimiter=',',header='target_ratio,mode,locked_sigma,locked_omega,spin_sigma,spin_omega,spin_complexity',comments='')
# Actual horizontal gondola components: a real modal line versus a complex ellipse.
phase=np.linspace(0,2*np.pi,401)
fig,axes=plt.subplots(1,2,figsize=(6.25,3.2),layout='constrained')
for k,key in enumerate(['PhiLocked','PhiSpinDamped']):
 v=d[key][6*128:6*128+2,0].astype(complex)
 v*=np.exp(-1j*np.angle(v[np.argmax(abs(v))]));v/=np.max(abs(v))
 path=np.real(v[:,None]*np.exp(1j*phase[None,:]))
 ax=axes[k];ax.plot(*path,'k',lw=1.3);ax.scatter(*path[:,0],s=15,c='black');ax.set_aspect('equal');ax.set(xlim=(-1.15,1.15),ylim=(-1.15,1.15),xlabel=r'$u_x/A$',ylabel=r'$u_y/A$');ax.axhline(0,color='.7',lw=.6);ax.axvline(0,color='.7',lw=.6);ax.text(.04,.92,f'({chr(97+k)})',transform=ax.transAxes);ax.set_xticks([-1,0,1]);ax.set_yticks([-1,0,1])
save(fig,'modal_phase')
