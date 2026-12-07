"""Reproducible monochrome full/ROM mode shapes and thesis tables."""
from pathlib import Path
import argparse
import json
import numpy as np
from scipy.io import loadmat
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from mpl_toolkits.mplot3d.art3d import Line3DCollection

ROOT = Path(__file__).resolve().parents[2]
parser = argparse.ArgumentParser()
parser.add_argument('--folder', type=Path, default=ROOT/'runs/stationary_modes_20261128')
args = parser.parse_args()
out = args.folder/'report'
out.mkdir(exist_ok=True)
data = loadmat(args.folder/'modes.mat', squeeze_me=True)
report = json.loads((args.folder/'summary.json').read_text())
xyz = data['xyz']
edges = data['elementNodes'].astype(int)-1
# The hub is connected to the three root nodes by rigid offsets.
rigid_edges = np.array([[129, 20], [129, 56], [129, 92]])
edges = np.vstack([edges, rigid_edges, [[128, 129]]])
full = data['Phi'].reshape((-1, 6, 12))[:, :3, :]
rom = data['PhiR'].reshape((-1, 6, 12))[:, :3, :]
plt.rcParams.update({'font.family':'serif', 'font.serif':['DejaVu Serif'],
    'font.size':9, 'axes.labelsize':8, 'xtick.labelsize':7,
    'ytick.labelsize':7, 'pdf.fonttype':42, 'ps.fonttype':42})

for group in range(4):
    fig = plt.figure(figsize=(6.25, 8.0))
    for row in range(3):
        j = group*3+row
        # Same physical magnification and phase for the two shapes in a pair.
        scale = 20/np.linalg.norm(full[:, :, j], axis=1).max()
        for col, shapes in enumerate([full, rom]):
            ax = fig.add_subplot(3, 2, 2*row+col+1, projection='3d')
            ax.set_proj_type('ortho')
            moved = xyz+scale*shapes[:, :, j]
            ax.add_collection3d(Line3DCollection(xyz[edges], colors='.65',
                linewidths=.65, linestyles='dashed'))
            ax.add_collection3d(Line3DCollection(moved[edges], colors='.08', linewidths=1.05))
            ax.scatter(*moved[0], s=9, c='black', marker='s', depthshade=False)
            ax.set(xlim=(-48, 55), ylim=(-116, 116), zlim=(-5, 272))
            ax.set_box_aspect((103, 232, 277), zoom=.80)
            ax.view_init(elev=12, azim=32)
            ax.set_xticks([0]); ax.set_yticks([-100, 0, 100]);ax.set_zticks([0, 100, 200])
            ax.set_xlabel('$x$ [m]', labelpad=-1)
            ax.set_ylabel('$y$ [m]', labelpad=-1)
            ax.set_zlabel('$z$ [m]', labelpad=-3)
            ax.tick_params(pad=-2)
            ax.grid(False)
            for axis in [ax.xaxis, ax.yaxis, ax.zaxis]:
                axis.pane.fill=False
                axis.pane.set_edgecolor('white')
                axis.line.set_color('.5')
                axis.line.set_linewidth(.5)
            ax.text2D(.04, .93, f'({chr(97+2*row+col)})', transform=ax.transAxes, fontsize=10)
    fig.subplots_adjust(left=.015, right=.985, top=.995, bottom=.025, wspace=.02, hspace=.025)
    fig.savefig(out/f'modes_{group*3+1:02d}_{group*3+3:02d}.pdf')
    fig.savefig(out/f'modes_{group*3+1:02d}_{group*3+3:02d}.png', dpi=180)
    plt.close(fig)

# Descriptions use component strain energy and inspection of relative blade
# bending, not an automatic label inferred from the eigenvalue ordering.
descriptions = [
    r'Flexión lateral de torre ($y$; \textit{side-to-side})',
    r'Flexión longitudinal de torre ($x$; \textit{fore-aft})',
    r'Palas 1--2: flexión fuera del plano, en oposición',
    r'Palas 1--2: flexión mixta y deformación de conexión',
    r'Pala 3 predominante: flexión fuera del plano',
    r'Tres palas: flexión fuera del plano, en fase',
    r'Palas 1--2: flexión predominantemente en el plano',
    r'Pala 3 predominante: flexión en el plano',
    r'Palas 1--2: flexión fuera del plano con nodo interior',
    r'Pala 3 predominante: flexión fuera del plano con nodo interior',
    r'Tres palas: flexión mixta con nodo interior',
    r'Flexión mixta de palas y participación de torre',
]
for kind, omega_key, period_key, caption in [
    ('full', 'omegaFull', 'periodFull', 'Sistema completo: primeras doce frecuencias naturales y formas del rotor detenido.'),
    ('rom', 'omegaROM', 'periodROM', 'ROM de 294 grados de libertad: primeras doce frecuencias naturales y formas reconstruidas del rotor detenido.'),
]:
    lines = [r'\begin{table}[!htbp]\centering\small',
        r'\caption{'+caption+r'}\label{tab:modos-'+kind+'}',
        r'\begin{tabularx}{\textwidth}{r r r >{\raggedright\arraybackslash}X}\toprule',
        r'Modo & $\omega$ [rad/s] & $T$ [s] & Descripción predominante\\\midrule']
    for j, description in enumerate(descriptions):
        lines.append(f'{j+1} & {report[omega_key][j]:.6f} & {report[period_key][j]:.6f} & '+description+r'\\')
    lines.extend([r'\bottomrule\end{tabularx}', r'\end{table}'])
    (out/f'table_{kind}.tex').write_text('\n'.join(lines)+'\n')

# Diagnostics for the physical interpretation, independent of plot scale.
axis = np.asarray(data['axisDirection']).ravel();axis /= np.linalg.norm(axis)
diagnostics = []
for j in range(12):
    q = data['Phi'][:,j].reshape(-1,6)
    shares = []
    for root in [20, 56, 92]:
        ids = np.arange(root, root+36)
        span = xyz[ids[-1]]-xyz[root];span /= np.linalg.norm(span)
        tangent = np.cross(axis,span);tangent /= np.linalg.norm(tangent)
        normal = np.cross(span,tangent)
        u = q[ids,:3]-q[root,:3]-np.cross(q[root,3:],xyz[ids]-xyz[root])
        ds = np.linalg.norm(np.diff(xyz[ids],axis=0),axis=1)
        o = u@normal; ip = u@tangent
        oo = np.sum((o[1:]**2+o[:-1]**2)*ds)
        ii = np.sum((ip[1:]**2+ip[:-1]**2)*ds)
        shares.append(float(oo/(oo+ii)))
    diagnostics.append({'mode':j+1,'description':descriptions[j],
        'componentEnergyFractions':data['energy'][j].tolist(),
        'bladeOutOfPlaneSquaredDisplacementFractions':shares})
(out/'interpretation.json').write_text(json.dumps(diagnostics,indent=2,ensure_ascii=False))
print(f'Four paired figures and two tables exported to {out}')
