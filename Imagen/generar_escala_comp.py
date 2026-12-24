# -*- coding: utf-8 -*-
"""Genera la figura comparativa desde la base cotejada (no usa candidatos)."""
import csv
from pathlib import Path
import numpy as np
import matplotlib.pyplot as plt

HERE = Path(__file__).resolve().parent
with (HERE.parent / "Datos_literatura" / "economias_verificadas.csv").open(encoding="utf-8-sig") as f:
    rows = list(csv.DictReader(f, delimiter=";"))

def main():
    plt.rcParams.update({"font.family":"DejaVu Serif","font.size":10,"pdf.fonttype":42})
    fig, axes = plt.subplots(1, 3, sharey=True, figsize=(9.8,3.5), layout="constrained")
    for t, (ax, title) in enumerate(zip(axes, ["Costos variables\n(corto plazo)", "Costos variables\nde largo plazo", "Costos totales"]), 1):
        ax.axhline(1, color="0.35", linestyle="--", linewidth=1)
        for k, metric in enumerate(["EPD","EDC","ES"]):
            group = [r for r in rows if int(r["tipo_costo"]) == t and r["indicador"] == metric]
            points = sorted(float(r["valor"]) for r in group if r["valor"])
            ranges = [(float(r["lim_inf"]),float(r["lim_sup"])) for r in group if r["lim_inf"]]
            jitter = np.linspace(-.16,.16,len(points)) if len(points)>1 else np.zeros(len(points))
            np.random.default_rng(2016+10*t+k).shuffle(jitter)
            ax.scatter(k+jitter, points, color="#34627d",s=25,edgecolor="white",linewidth=.4,zorder=3)
            for i,(lo,hi) in enumerate(ranges):
                x=k+.22+.06*i
                ax.vlines(x,lo,hi,color="#34627d",linewidth=1.4,zorder=3)
                ax.hlines([lo,hi],x-.035,x+.035,color="#34627d",linewidth=1.2)
            if points:
                ax.hlines(np.median(points),k-.28,k+.28,color="#202020",linewidth=2,zorder=4)
        ax.set_title(title, fontsize=10.5, pad=8)
        ax.set_xticks([0,1,2],["EPD","EDC","ES"])
        ax.set_xlim(-.45,2.45)
        ax.set_ylim(.35,4.15)
        ax.set_yticks(np.arange(.5,4.1,.5))
        ax.grid(axis="y",alpha=.18,linewidth=.65)
        ax.spines[["top","right"]].set_visible(False)
        ax.set_axisbelow(True)
    axes[0].set_ylabel("Valor del indicador")
    fig.savefig(HERE / "escala_comp_revisada.pdf", bbox_inches="tight", pad_inches=.08)
    plt.close(fig)

if __name__ == "__main__":
    main()
