"""Postprocess only the 2026-11-28 instantaneous-section-load campaign."""
from pathlib import Path
import csv
import json
import argparse
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parents[2]
RUN = ROOT / 'runs/thesis_20261128'
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--output', type=Path, default=RUN / 'report',
                    help='Report destination; trajectories are only read.')
OUT = parser.parse_args().output
OUT.mkdir(parents=True, exist_ok=True)
plt.rcParams.update({'font.family': 'serif', 'font.size': 10, 'axes.spines.top': False,
                     'axes.spines.right': False, 'pdf.fonttype': 42, 'savefig.bbox': 'tight'})

def read(name):
    return np.genfromtxt(RUN / (name + '.csv'), delimiter=',', names=True)

def channels(a):
    return {'cubo': np.hypot(a['hub_x_m'], a['hub_y_m']), 'punta': a['tip1_x_m'],
            'aceleracion': np.hypot(a['nacelle_ax_mps2'], a['nacelle_ay_mps2']),
            'momento': np.hypot(a['base_Mx_Nm'], a['base_My_Nm']),
            'giro_punta': a['tip1_rotation_rad'], 'fuerza_aero': a['nodal_aero_force_norm_N'],
            'momento_aero': a['nodal_aero_moment_norm_Nm']}

def compare(a, b, end=None):
    end = min(a['time_s'][-1], b['time_s'][-1], end if end is not None else np.inf)
    use = a['time_s'] <= end+1e-10
    t = a['time_s'][use]
    result = {}
    for key, x in channels(a).items():
        x = x[use]; y = np.interp(t, b['time_s'], channels(b)[key]); d = x-y
        norm = np.sqrt(np.trapezoid(y*y, t))
        result[key] = {'eH_pct': 100*np.sqrt(np.trapezoid(d*d,t))/max(norm,1e-30),
                       'eP_pct': 100*abs(max(abs(x))-max(abs(y)))/max(max(abs(y)),1e-30),
                       'eMax_pct': 100*max(abs(d))/max(max(abs(y)),1e-30)}
    return {'end_s': float(t[-1]), 'channels': result}

metrics = {}
if (RUN/'rom_full_fine.csv').exists():
    orders = [12,24,48,96,192]
    ref = read('rom_0'); allrom = [read(f'rom_{r}') for r in orders]
    end = min(a['time_s'][-1] for a in allrom)
    metrics['rom_common_end_s'] = float(end)
    metrics['rom'] = {str(r):compare(a,ref,end) for r,a in zip(orders,allrom)}
    metrics['rom_time'] = compare(ref,read('rom_full_fine'))
    fig, axs = plt.subplots(3,1,figsize=(6.7,6.3),sharex=True)
    for name,label,style in [('rom_0','Completo','-'),('rom_12','12 modos','--'),('rom_48','48 modos',':')]:
        a=read(name);ch=channels(a)
        for ax,key,scale in zip(axs,['cubo','punta','momento'],[1,1,1e6]):
            ax.plot(a['time_s'],ch[key]/scale,style,color='black',lw=1,label=label)
    for ax,label in zip(axs,[r'$q_H$ del cubo [m]',r'$u_x$ de punta [m]',r'$M_H$ basal [MN m]']):
        ax.set_ylabel(label);ax.grid(alpha=.2)
    axs[0].legend(ncol=3,fontsize=9);axs[-1].set_xlabel('Tiempo [s]')
    fig.tight_layout();fig.savefig(OUT/'rom_acoplado.pdf');plt.close(fig)

if (RUN/'gauss_8.csv').exists():
    metrics['quadrature'] = {str(n):compare(read(f'gauss_{n}'),read('gauss_8')) for n in [2,4]}

if (RUN/'wind_dt_0.005.csv').exists():
    metrics['environment_time']={'wind':compare(read('wind_dt_0.01'),read('wind_dt_0.005'))}
    if (RUN/'wind_dt_0.0025.csv').exists():
        metrics['environment_time']['wind_refined']=compare(read('wind_dt_0.005'),read('wind_dt_0.0025'))
        if (RUN/'wind_startup_dt_0.00125.csv').exists():
            metrics['environment_time']['wind_startup']=compare(read('wind_dt_0.0025'),read('wind_startup_dt_0.00125'))
    for rec in ['ARL360','CHY023-W','TCU052-N']:
        for kind in ['seismic','combined']:
            stem=f'{kind}_{rec}'
            if (RUN/(stem+'_d2.csv')).exists() and (RUN/(stem+'_d4.csv')).exists():
                metrics['environment_time'][stem+'_d4']=compare(read(stem+'_d2'),read(stem+'_d4'))
            if (RUN/(stem+'_d8.csv')).exists():
                metrics['environment_time'][stem]=compare(read(stem+'_d4'),read(stem+'_d8'))
                for divisor in [16,32]:
                    if (RUN/(stem+f'_d{divisor}.csv')).exists():
                        metrics['environment_time'][stem+f'_d{divisor}']=compare(read(stem+f'_d{divisor//2}'),read(stem+f'_d{divisor}'))
    a=read('wind_dt_0.0025' if (RUN/'wind_dt_0.0025.csv').exists() else 'wind_dt_0.005');ch=channels(a)
    fig,axs=plt.subplots(3,1,figsize=(6.7,6.3),sharex=True)
    for ax,key,scale,label in zip(axs,['cubo','aceleracion','momento'],[1,1,1e6],
         [r'$q_H$ del cubo [m]',r'$a_H^{abs}$ [m/s$^2$]',r'$M_H$ basal [MN m]']):
        ax.plot(a['time_s'],ch[key]/scale,color='black',lw=.7);ax.set_ylabel(label);ax.grid(alpha=.2)
    axs[-1].set_xlabel('Tiempo [s]');fig.tight_layout();fig.savefig(OUT/'viento_acoplado.pdf');plt.close(fig)

if (RUN/'sensitivity_damping_0.01.csv').exists():
    nominal=read('sensitivity_nominal');t=nominal['time_s']
    outputs=['cubo','aceleracion','momento']
    rms=lambda a,key:np.sqrt(np.trapezoid(channels(a)[key]**2,a['time_s'])/a['time_s'][-1])
    rows=[]
    for p in ['wind','rotor_speed','blade_density','blade_stiffness','damping']:
        values={}
        for h in [.02,.01]:
            lo=read(f'sensitivity_{p}_{-h:g}');hi=read(f'sensitivity_{p}_{h:g}')
            assert abs(lo['time_s'][-1]-20)<1e-9 and abs(hi['time_s'][-1]-20)<1e-9
            values[h]={key:(rms(hi,key)-rms(lo,key))/(2*h*rms(nominal,key)) for key in outputs}
        for key in outputs:
            fine=values[.01][key];coarse=values[.02][key]
            rows.append({'parameter':p,'output':key,'S_001':fine,'S_002':coarse,
                         'step_change_pct':100*abs(fine-coarse)/max(abs(fine),1e-30)})
    for row in rows:
        param,key=row['parameter'],row['output']
        row['selected_h']=.01;row['selected_S']=row['S_001'];row['selected_step_change_pct']=row['step_change_pct']
        if row['step_change_pct']>2 and (RUN/f'sensitivity_{param}_0.005.csv').exists():
            lo=read(f'sensitivity_{param}_-0.005');hi=read(f'sensitivity_{param}_0.005')
            small=(rms(hi,key)-rms(lo,key))/(.01*rms(nominal,key))
            row.update(selected_h=.005,selected_S=small,selected_step_change_pct=100*abs(small-row['S_001'])/max(abs(small),1e-30))
        if (RUN/'sensitivity_nominal_fine.csv').exists():
            fine=read('sensitivity_nominal_fine')
            noise=abs(rms(nominal,key)-rms(fine,key))/rms(fine,key)
            row['nominal_time_change_pct']=100*noise
            row['signal_over_nominal_time_change']=2*row['selected_h']*abs(row['selected_S'])/max(noise,1e-30)
    metrics['sensitivities']=rows
    with (OUT/'sensitivities.csv').open('w') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
    fig,axs=plt.subplots(1,3,figsize=(7,3.1),sharey=True)
    labels=['Viento','Giro','Masa de pala','Rigidez de pala','Amortiguamiento']
    for ax,key in zip(axs,outputs):
        subset=[r for r in rows if r['output']==key]
        ax.axvline(0,color='.6',lw=.7)
        ax.plot([r['S_001'] for r in subset],range(5),'ko',ms=4,label='h = 1 %')
        ax.plot([r['S_002'] for r in subset],range(5),'kx',ms=5,label='h = 2 %')
        ax.set_xlabel({'cubo':r'$S_p(q_{H,\mathrm{RMS}})$','aceleracion':r'$S_p(a_{H,\mathrm{RMS}}^{abs})$','momento':r'$S_p(M_{H,\mathrm{RMS}})$'}[key])
        ax.grid(alpha=.2)
    axs[0].set_yticks(range(5),labels);axs[0].invert_yaxis();axs[1].legend(fontsize=8)
    fig.tight_layout();fig.savefig(OUT/'sensibilidad_acoplada.pdf');plt.close(fig)

with (OUT/'metrics.json').open('w') as f:json.dump(metrics,f,indent=2,ensure_ascii=False)
print(json.dumps(metrics,indent=2,ensure_ascii=False))
if (RUN/'isolated/temporal_convergence.csv').exists():
    import h5py
    with h5py.File(RUN/'isolated/acceleration_dt_7.8125e-05.mat') as f:
        ti=np.array(f['r/t']).ravel();tw=np.array(f['r/q'][:,-1]);ux=np.array(f['r/q'][:,-6])
    fig,axs=plt.subplots(1,2,figsize=(7,3.1))
    axs[0].plot(ti,tw,color='black',lw=.6);axs[0].set_xlabel('Tiempo [s]');axs[0].set_ylabel(r'Torsión de punta [rad]')
    conv=np.genfromtxt(RUN/'isolated/temporal_convergence.csv',delimiter=',',names=True,dtype=None,encoding='utf8')
    for key,label,marker in [('tip_displacement','Desplazamiento','o'),('tip_twist','Torsión','s'),
                             ('aerodynamic_force','Fuerzas','^'),('aerodynamic_moment','Momentos','d')]:
        a=conv[(conv['channel']==key)&(conv['relative_L2']>0)]
        axs[1].loglog(a['dt_s'],100*a['relative_L2'],marker+'-',color='black',lw=.8,ms=4,label=label)
    axs[1].axhline(1,color='.5',ls='--',lw=.7);axs[1].set_xlabel(r'Paso $\Delta t$ [s]');axs[1].set_ylabel(r'Diferencia de historia [%]')
    from matplotlib.ticker import NullLocator
    axs[1].set_xticks([.00015625,.0003125,.000625],['1.5625','3.125','6.25'])
    axs[1].xaxis.set_minor_locator(NullLocator());axs[1].set_xlabel(r'Paso $\Delta t$ [$10^{-4}$ s]')
    fig.legend(*axs[1].get_legend_handles_labels(),loc='lower center',bbox_to_anchor=(.5,1.0),ncol=4,fontsize=8)
    [ax.grid(alpha=.2) for ax in axs];fig.tight_layout();fig.savefig(OUT/'crecimiento_aislado.pdf');plt.close(fig)
    np.savez_compressed(OUT/'isolated_plot_data.npz',time_s=ti,twist_rad=tw,tip_x_m=ux)
records=['ARL360','CHY023-W','TCU052-N']
best={}
for rec in records:
    for kind in ['seismic','combined']:
        candidates=[f'{kind}_{rec}_d{d}' for d in [32,16,8,4]]
        names=[name for name in candidates if (RUN/(name+'.csv')).exists()]
        if names:best[(rec,kind)]=names[0]
if len(best)==6 and (RUN/'wind_dt_0.005.csv').exists():
    fig,axs=plt.subplots(3,2,figsize=(7,7))
    w=read('wind_dt_0.0025' if (RUN/'wind_dt_0.0025.csv').exists() else 'wind_dt_0.005')
    for row,rec in enumerate(records):
        a=read(best[(rec,'seismic')]);b=read(best[(rec,'combined')])
        end=max(a['time_s'][-1],b['time_s'][-1])
        for name,label,style,color in [(best[(rec,'seismic')],'Sismo, aire en reposo','--','black'),
                                      (best[(rec,'combined')],'Viento y sismo','-','black')]:
            z=read(name);use=z['time_s']<=end;ch=channels(z)
            for ax,key,scale in zip(axs[row],['cubo','momento'],[1,1e6]):
                ax.plot(z['time_s'][use],ch[key][use]/scale,ls=style,color=color,lw=.8,label=label)
                if z['time_s'][-1]<end-1e-8:
                    ax.plot(z['time_s'][-1],ch[key][-1]/scale,'o',mfc='white',mec='black',ms=4)
        use=w['time_s']<=end
        for ax,key,scale in zip(axs[row],['cubo','momento'],[1,1e6]):
            ax.plot(w['time_s'][use],channels(w)[key][use]/scale,color='.55',ls=':',lw=.8,label='Viento')
            ax.set_xlabel('Tiempo [s]');ax.grid(alpha=.2)
        axs[row,0].set_ylabel(rec+'\n'+r'$q_H$ [m]');axs[row,1].set_ylabel(r'$M_H$ [MN m]')
    fig.legend(*axs[0,0].get_legend_handles_labels(),loc='lower center',bbox_to_anchor=(.5,1),ncol=3,fontsize=9)
    fig.tight_layout();fig.savefig(OUT/'registros_acoplados.pdf');plt.close(fig)

# Selected environmental reference cases and acceptance metrics.
import h5py
specs=[
 ('Viento','wind_dt_0.0025','wind_refined'),
 ('ARL, aire en reposo','seismic_ARL360_d32','seismic_ARL360_d32'),
 ('ARL, viento y sismo','combined_ARL360_d32','combined_ARL360_d32'),
 ('CHY, aire en reposo','seismic_CHY023-W_d8','seismic_CHY023-W'),
 ('CHY, viento y sismo','combined_CHY023-W_d4','combined_CHY023-W_d4'),
 ('TCU, aire en reposo','seismic_TCU052-N_d8','seismic_TCU052-N'),
 ('TCU, viento y sismo','combined_TCU052-N_d8','combined_TCU052-N')]
summary=[]
for label,name,metric in specs:
 a=np.genfromtxt(RUN/(name+'.csv'),delimiter=',',names=True)
 with h5py.File(RUN/(name+'.mat')) as f:
  scalar=lambda key:float(f['r/'+key][0,0])
  duration=scalar('configuration/aeroelastic/duration');dt=scalar('configuration/aeroelastic/dt')
  end=scalar('lastAcceptedTime');rot=scalar('maximumAcceptedRotation')
 status='Completa' if abs(end-duration)<1e-8 else 'Parcial'
 h=np.hypot(a['hub_x_m'],a['hub_y_m']);acc=np.hypot(a['nacelle_ax_mps2'],a['nacelle_ay_mps2']);mom=np.hypot(a['base_Mx_Nm'],a['base_My_Nm'])
 peak=[max(h),max(acc),max(mom)/1e6]
 v=metrics['environment_time'][metric]
 eh=max(x['eH_pct'] for x in v['channels'].values());ep=max(x['eP_pct'] for x in v['channels'].values())
 assert eh<1 and ep<1,(name,eh,ep)
 summary.append(dict(case=label,file=name,dt_s=dt,duration_s=duration,last_accepted_s=end,status=status,
                     peak_hub_H_m=peak[0],peak_nacelle_aH_mps2=peak[1],peak_base_MH_MNm=peak[2],
                     maximum_elastic_rotation_rad=rot,maximum_eH_percent=eh,maximum_eP_percent=ep))
with (OUT/'environment_selected.csv').open('w') as f:
 w=csv.DictWriter(f,fieldnames=summary[0]);w.writeheader();w.writerows(summary)
