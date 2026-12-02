"""Generate Russian lab figures and summarize the measured sweeps."""
from pathlib import Path
import sys
import csv
import numpy as np
from scipy.io import loadmat
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle

out = Path(__file__).resolve().parent / 'lab5_results'
d = loadmat(out / 'baseline.mat')
x, y = d['truth'][0]
h, w = d['B'].shape
fig, ax = plt.subplots(1, 2, figsize=(7.1, 4.6), layout='constrained')
ax[0].imshow(d['A'], cmap='gray')
ax[0].add_patch(Rectangle((x-.5,y-.5),w,h,fill=False,color='#ffb53b',lw=1.8))
ax[0].set_title('Положение кадра на карте')
ax[1].imshow(d['B'], cmap='gray')
ax[1].set_title('Исходный кадр')
for a in ax:
    a.axis('off')
fig.savefig(out/'location.png',dpi=180)
plt.close(fig)

fig, ax = plt.subplots(1,2,figsize=(7.1,4.2),layout='constrained')
for a, key, name in zip(ax, ['H1','H2'], ['Все пары точек','Отбор по градиенту']):
    m=a.imshow(np.log10(1+d[key]), cmap='magma')
    a.plot(x,y,'+',color='cyan',markersize=9)
    a.set(title=name,xlabel='Δx, пикс.',ylabel='Δy, пикс.')
    fig.colorbar(m,ax=a,shrink=.68,label='log₁₀(1 + H)')
fig.savefig(out/'votes.png',dpi=180)
plt.close(fig)
if '--baseline-only' in sys.argv:
    raise SystemExit

with (out/'sweep.csv').open() as f:
    rows = list(csv.DictReader(f))
assert len(rows) == 91
assert all(np.isfinite(float(r[k])) for r in rows for k in r)
for r in rows:
    for sx, sy, error in [('x','y','error'),('x7','y7','error7'),('xncc','yncc','errorNCC')]:
        assert np.isclose(float(r[error]), np.hypot(float(r[sx])-x, float(r[sy])-y))
keys = ['error','error7','errorNCC']
names=['GHT','GHT с окном 7 × 7','Норм. корреляция']
fig, axes=plt.subplots(3,1,figsize=(7.1,7.2),layout='constrained')
for i, label in enumerate(['Угол поворота, °','Коэффициент масштаба','СКО шума σ (яркость 0–1)'],1):
    pts={}
    for r in rows:
        if int(r['factor'])==i:
            pts.setdefault(float(r['value']),[]).append([float(r[k]) for k in keys])
    xs=sorted(pts)
    yy=np.stack([np.median(pts[v],axis=0) for v in xs])
    ax=axes[i-1]
    for j, name in enumerate(names):
        ax.plot(xs,yy[:,j],marker=['o','s','^'][j],ms=3,lw=1.2,label=name)
    ax.axhline(10,color='0.4',ls=':',lw=1)
    ax.set(xlabel=label,ylabel='Ошибка, пикс.',yscale='symlog',
           ylim=(-.15,max(13,1.25*float(yy.max()))))
    ax.grid(alpha=.23)
    branches=[xs] if i!=2 else [sorted([v for v in xs if v<=1],reverse=True),[v for v in xs if v>=1]]
    print(i, [[next((v for v in branch if yy[xs.index(v),j]>10),None)
               for j in range(3)] for branch in branches])
    print([(v,[round(float(y),2) for y in yy[xs.index(v)]]) for v in xs])
axes[0].legend(loc='upper left',fontsize=8)
fig.savefig(out/'robustness.png',dpi=180)
