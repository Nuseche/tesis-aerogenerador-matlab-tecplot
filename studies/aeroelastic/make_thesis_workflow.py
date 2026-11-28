"""Monochrome vector schematic of preparation and one coupled time step.

The figure describes the implemented algorithm, not measured or simulated data.
Captions and interpretation remain in LaTeX. No solver settings are changed.
"""
from pathlib import Path
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import FancyArrowPatch

plt.rcParams.update({
    'font.family': 'serif', 'font.serif': ['DejaVu Serif'],
    'mathtext.fontset': 'cm', 'font.size': 11, 'pdf.fonttype': 42,
    'svg.fonttype': 'none',
})
fig, ax = plt.subplots(figsize=(7.2, 5.2))
fig.subplots_adjust(left=.02, right=.98, bottom=.03, top=.97)
ax.set(xlim=(0, 10.4), ylim=(-.25, 6.7))
ax.axis('off')

def arrow(a, b, lw=.8):
    ax.add_patch(FancyArrowPatch(a, b, arrowstyle='-|>', mutation_scale=9,
                                color='.2', lw=lw, shrinkA=0, shrinkB=0))

def step(x, y, title, formula, width=3.0):
    ax.text(x, y+.18, title, ha='center', va='center', fontsize=10)
    ax.text(x, y-.22, formula, ha='center', va='center', fontsize=12)

# Panel letters identify the two sequences; the caption explains their purpose.
ax.text(.1, 6.4, '(a)', fontsize=11)
ax.text(4.65, 6.4, '(b)', fontsize=11)
left_x, right_x = 1.95, 6.75
left_y = [5.65, 4.15, 2.65, 1.15]
step(left_x, left_y[0], 'Geometría y propiedades', r'$\mathrm{FEM}:\quad \mathbf{M},\,\mathbf{D}_{\rm str},\,\mathbf{K}_{\rm str}$')
step(left_x, left_y[1], 'Vínculos, giro y apoyo', r'$\mathbf{T}(t),\quad\psi(t),\ \mathbf{u}_g(t)$')
step(left_x, left_y[2], 'Sistema completo o reducido', r'$\mathbf{z}\quad\mathrm{o}\quad\mathbf{z}\simeq\mathbf{B}(t)\boldsymbol{\eta}$')
step(left_x, left_y[3], 'Condición inicial y balance', r'$\mathbf{y}_0,\ \mathbf{v}_0\quad\longrightarrow\quad\mathbf{a}_0$')
for upper, lower in zip(left_y[:-1], left_y[1:]):
    arrow((left_x, upper-.52), (left_x, lower+.62))

right_y = [5.65, 4.3, 2.95, 1.6, .25]
step(right_x, right_y[0], 'Predicción y reconstrucción', r'$\mathbf{y}^{p},\ \mathbf{v}^{p}\ \longrightarrow\ \mathbf{x}^{p}_A,\ \mathbf{v}^{p}_A$')
step(right_x, right_y[1], 'Velocidad relativa y carga', r'$\mathbf{U}-\mathbf{v}^{p}_A\ \longrightarrow\ \mathbf{f}^{p}_a$')
step(right_x, right_y[2], 'Actualización de Newmark', r'$\mathbf{y}_{n+1},\ \mathbf{v}_{n+1},\ \mathbf{a}_{n+1}$')
step(right_x, right_y[3], 'Control del giro elástico', r'$\max\|\boldsymbol{\theta}\|\leq 0.2\ \mathrm{rad}$')
step(right_x, right_y[4], 'Movimientos y reacción de base', r'$\mathbf{q}_{\rm rel},\quad\mathbf{a}_{G}^{\rm abs},\quad\mathbf{R}_{B}$')
for upper, lower in zip(right_y[:-1], right_y[1:]):
    arrow((right_x, upper-.54), (right_x, lower+.61))

# The prepared initial state enters the first predictor. No crossing of text.
ax.plot([3.72, 4.2, 4.2], [1.15, 1.15, 5.65], color='.3', lw=.8)
arrow((4.2, 5.65), (4.72, 5.65))
# The accepted state advances to the next time index, not a same-step iteration.
ax.plot([8.48, 9.35, 9.35], [1.6, 1.6, 5.65], color='.3', lw=.8)
arrow((9.35, 5.65), (8.48, 5.65))
ax.text(9.55, 3.95, 'Paso\naceptado', ha='left', va='center', fontsize=9)
ax.text(9.55, 3.25, r'$n\leftarrow n+1$', ha='left', va='center', fontsize=10)

out = Path(__file__).resolve().parents[2] / 'runs/thesis_20261128/report'
out.mkdir(parents=True, exist_ok=True)
fig.savefig(out/'workflow.pdf', bbox_inches='tight', pad_inches=.06)
fig.savefig(out/'workflow.png', dpi=180, bbox_inches='tight', pad_inches=.06)
plt.close(fig)
