from pathlib import Path
import json
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
ROOT=Path(__file__).resolve().parents[2];RUN=ROOT/'runs/rom_audit_20261128';OUT=RUN/'report';OUT.mkdir(exist_ok=True)
plt.rcParams.update({'font.family':'serif','font.size':10,'pdf.fonttype':42,'axes.spines.top':False,'axes.spines.right':False})
m=json.loads((RUN/'metrics.json').read_text())
fig,axs=plt.subplots(1,2,figsize=(7,3.4))
for stem,orders,dimensions,style,label in [('corotating_', [48,96,192,246,288,384],[48,96,192,246,288,384],'o--','Modos globales que giran con el rotor'),('component_',[8,16,24,40,64],[198,222,246,294,366],'s-','Reducción por componentes')]:
 vals=[max(v['history_percent'] for v in m[stem+str(o)]['channels'].values()) for o in orders]
 axs[0].semilogy(dimensions,vals,style,color='black',ms=4,lw=.9,label=label)
axs[0].axhline(1,color='.5',ls=':',lw=.8);axs[0].set_xlabel('Grados de libertad retenidos');axs[0].set_ylabel('Máximo error temporal [%]');fig.legend(*axs[0].get_legend_handles_labels(),loc='lower center',bbox_to_anchor=(.5,1.02),ncol=2,fontsize=8.5)
a=np.genfromtxt(RUN/'projection.csv',delimiter=',',names=True,dtype=None,encoding='utf8')
for frame,style,label in [('fixed','--','192 modos fijos'),('corotating','-','192 modos que giran')]:
 use=(a['modes']==192)&(a['frame']==frame)&(a['time_s']>0)
 axs[1].semilogy(a['time_s'][use],a['best_mass_norm_error_percent'][use],style,color='black',label=label)
axs[1].set_xlabel('Tiempo [s]');axs[1].set_ylabel('Error de mejor aproximación [%]');axs[1].legend(fontsize=8)
for i,ax in enumerate(axs):ax.grid(alpha=.2);ax.text(0,1.03,f'({chr(97+i)})',transform=ax.transAxes)
fig.tight_layout();fig.savefig(OUT/'auditoria_reduccion.pdf',bbox_inches='tight');plt.close(fig)
fig,axs=plt.subplots(3,1,figsize=(6.8,5.8),sharex=True)
for file,label,style in [(ROOT/'runs/thesis_20261128/rom_0.csv','Completo','-'),(RUN/'component_40.csv','294 grados de libertad','--')]:
 a=np.genfromtxt(file,delimiter=',',names=True)
 vals=[np.hypot(a['hub_x_m'],a['hub_y_m']),a['nacelle_ax_mps2'],np.hypot(a['base_Mx_Nm'],a['base_My_Nm'])/1e6]
 for ax,v in zip(axs,vals):ax.plot(a['time_s'],v,style,color='black',lw=.9,label=label)
for ax,label in zip(axs,[r'$q_H$ del cubo [m]',r'$a_x^{abs}$ de góndola [m/s$^2$]',r'$M_H$ basal [MN m]']):ax.set_ylabel(label);ax.grid(alpha=.2)
axs[0].legend(fontsize=9,ncol=2);axs[-1].set_xlabel('Tiempo [s]');fig.tight_layout();fig.savefig(OUT/'respuesta_rom_componentes.pdf',bbox_inches='tight');plt.close(fig)
