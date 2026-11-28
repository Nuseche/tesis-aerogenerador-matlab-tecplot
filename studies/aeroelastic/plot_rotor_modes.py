"""Complete turbine at 0 and 12 rpm: real and complex local mode shapes."""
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
parser.add_argument('--folder', type=Path, default=ROOT/'runs/spin_modes_20261128')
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
full = data['Phi0'].reshape((-1, 6, 12))[:, :3, :]
spin = data['Phi12'].reshape((-1, 6, 12))[:, :3, :]
plt.rcParams.update({'font.family':'serif', 'font.serif':['DejaVu Serif'],
    'font.size':9, 'axes.labelsize':8, 'xtick.labelsize':7,
    'ytick.labelsize':7, 'pdf.fonttype':42, 'ps.fonttype':42})

for group in range(4):
    fig = plt.figure(figsize=(6.25, 8.0))
    for row in range(3):
        j = group*3+row
        for col, shapes in enumerate([full, spin]):
            ax = fig.add_subplot(3, 2, 2*row+col+1, projection='3d')
            ax.set_proj_type('ortho')
            shape=shapes[:,:,j].astype(complex)
            anchor=shape.ravel()[np.argmax(abs(shape))]
            shape *= np.exp(-1j*np.angle(anchor))
            # Peak over the harmonic phase of each three-component node.
            peak=max(np.linalg.svd(np.column_stack([u.real,-u.imag]),compute_uv=False)[0] for u in shape)
            scale=20/peak
            moved=xyz+scale*shape.real
            ax.add_collection3d(Line3DCollection(xyz[edges], colors='.65',
                linewidths=.65, linestyles='dashed'))
            ax.add_collection3d(Line3DCollection(moved[edges], colors='.08', linewidths=1.05))
            if col==1:
                quadrature=xyz-scale*shape.imag
                ax.add_collection3d(Line3DCollection(quadrature[edges],colors='.20',linewidths=.95,linestyles='dashdot'))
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
descriptions12 = [
    r'Flexión de torre predominantemente longitudinal, acoplada al rotor',
    r'Flexión de torre predominantemente lateral',
    r'Flexión de palas fuera del plano, con participación de torre',
    r'Movimiento mixto con participación importante de la conexión',
    r'Flexión de las tres palas predominantemente en el plano',
    r'Flexión de las tres palas predominantemente fuera del plano',
    r'Flexión mixta de palas, torre y conexión',
    r'Flexión mixta; pala 3 principalmente en el plano',
    r'Flexión de palas predominantemente fuera del plano',
    r'Flexión fuera del plano, con predominio de palas 1--2',
    r'Flexión mixta, con predominio de pala 3',
    r'Flexión de palas fuera del plano y participación de torre',
]
for kind, omega_key, period_key, caption, desc in [
    ('0rpm','omega0','period0','Rotor detenido: primeras doce frecuencias naturales y formas del sistema completo.',descriptions),
    ('12rpm','omega12','period12','Rotor a 12 rpm: frecuencias de oscilación y formas locales del sistema completo, en coordenadas multipala y azimut cero.',descriptions12),
]:
    lines = [r'\begin{table}[!htbp]\centering\small',
        r'\caption{'+caption+r'}\label{tab:modos-'+kind+'}',
        r'\begin{tabularx}{\textwidth}{r r r >{\raggedright\arraybackslash}X}\toprule',
        r'Modo & $\omega$ [rad/s] & $T$ [s] & Descripción predominante\\\midrule']
    for j, description in enumerate(desc):
        lines.append(f'{j+1} & {report[omega_key][j]:.6f} & {report[period_key][j]:.6f} & '+description+r'\\')
    lines.extend([r'\bottomrule\end{tabularx}',r'\end{table}'])
    (out/f'table_{kind}.tex').write_text('\n'.join(lines)+'\n')
(out/'descriptions.json').write_text(json.dumps({'0rpm':descriptions,'12rpm':descriptions12},ensure_ascii=False,indent=2))
print(f'Four paired 0/12 rpm figures and two tables exported to {out}')
