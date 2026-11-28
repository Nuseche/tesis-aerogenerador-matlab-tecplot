from pathlib import Path
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch
plt.rcParams.update({'font.family':'serif','font.size':10,'pdf.fonttype':42})
fig,ax=plt.subplots(figsize=(7,4))
ax.set(xlim=(0,10.7),ylim=(0,6));ax.axis('off')
left=['Geometría y propiedades','Matrices elementales y ensamblaje',
      'Vínculos y sus derivadas','Sistema completo o proyección modal']
right=['Viento y movimiento de base','Predictor y triángulo de velocidades',
       'Cargas seccionales y trabajo virtual','Newmark, control y recuperación']
ys=[5.25,3.9,2.55,1.2]
for x,labels in [(2.35,left),(7.35,right)]:
    for y,label in zip(ys,labels):
        ax.add_patch(FancyBboxPatch((x-2.1,y-.4),4.2,.8,boxstyle='round,pad=.08,rounding_size=.08',
                                   facecolor='white',edgecolor='black',lw=.9))
        ax.text(x,y,label,ha='center',va='center',fontsize=9)
    for y1,y2 in zip(ys[:-1],ys[1:]):
        ax.add_patch(FancyArrowPatch((x,y1-.5),(x,y2+.5),arrowstyle='-|>',mutation_scale=10,color='black',lw=.8))
ax.add_patch(FancyArrowPatch((4.55,1.2),(5.15,1.2),arrowstyle='-|>',mutation_scale=10,lw=.8,color='black'))
ax.plot([9.55,10.15,10.15],[1.2,1.2,3.9],color='black',lw=.8)
ax.add_patch(FancyArrowPatch((10.15,3.9),(9.55,3.9),arrowstyle='-|>',mutation_scale=10,lw=.8,color='black'))
ax.text(10.4,2.5,'Paso siguiente',rotation=90,ha='center',va='center',fontsize=9)
ax.text(4.85,.68,'operadores',ha='center',va='center',fontsize=8)
fig.tight_layout(pad=.3)
out=Path(__file__).resolve().parents[2]/'runs/thesis_20261128/report/workflow.pdf'
fig.savefig(out,bbox_inches='tight')
