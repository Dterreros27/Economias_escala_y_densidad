# -*- coding: utf-8 -*-
"""Genera la figura comparativa a partir de las tablas 1 y 5 de Mercadier et al. (2016)."""
import numpy as np
import matplotlib.pyplot as plt
from pathlib import Path

# Valores por estudio: [EPD, EDC, ES] para costos variables de largo plazo y costos totales.
ROWS = [
  [
    "Antonioli y Filippini (2001)",
    [
      "1.46",
      "1.16",
      "0.95"
    ],
    []
  ],
  [
    "Ashton (1999)",
    [
      "0.96",
      "",
      ""
    ],
    []
  ],
  [
    "Baranzini y Faust (2009)",
    [
      "1.03",
      "",
      ""
    ],
    [
      "1.22",
      "",
      ""
    ]
  ],
  [
    "Bottasso et al. (2011)",
    [],
    [
      "2.50",
      "",
      ""
    ]
  ],
  [
    "Bottasso y Conti (2009)",
    [
      "3.76",
      "1.42",
      "1.12"
    ],
    []
  ],
  [
    "Corton (2011)",
    [],
    [
      "1.58–1.81",
      "",
      ""
    ]
  ],
  [
    "Destandau y García (2014)",
    [
      "",
      "",
      "1.00–1.08"
    ],
    []
  ],
  [
    "Fabbri y Fraquelli (2000)",
    [],
    [
      "1.58",
      "0.99",
      ""
    ]
  ],
  [
    "Feigenbaum y Teeples (1983)",
    [],
    [
      "1.16",
      "",
      ""
    ]
  ],
  [
    "Filippini et al. (2008)",
    [],
    [
      "3.87",
      "1.31",
      "1.09"
    ]
  ],
  [
    "García et al. (2007)",
    [
      "",
      "",
      "1.17"
    ],
    []
  ],
  [
    "García y Thomas (2001)",
    [
      "1.20",
      "0.87",
      "1.00"
    ],
    []
  ],
  [
    "Hayes (1987)",
    [],
    [
      "1.17",
      "",
      ""
    ]
  ],
  [
    "Hunt y Lynk (1995)",
    [],
    [
      "2.45",
      "",
      ""
    ]
  ],
  [
    "Iimi (2008)",
    [],
    [
      "1.15",
      "1.21",
      ""
    ]
  ],
  [
    "Kim y Clark (1988)",
    [],
    [
      "0.99",
      "",
      ""
    ]
  ],
  [
    "Kim y Lee (1998)",
    [],
    [
      "1.26",
      "0.98",
      ""
    ]
  ],
  [
    "Martins (2008)",
    [],
    [
      "1.49",
      "",
      ""
    ]
  ],
  [
    "Mizutani y Urakami (2001)",
    [],
    [
      "1.10",
      "",
      "0.92"
    ]
  ],
  [
    "Revollo y Londoño (2010)",
    [
      "1.31",
      "",
      "0.95"
    ],
    []
  ],
  [
    "Saal y Parker (2000)",
    [],
    [
      "",
      "",
      "0.83"
    ]
  ],
  [
    "Saal et al. (2007)",
    [],
    [
      "",
      "",
      "0.86"
    ]
  ],
  [
    "Sauer (2005)",
    [
      "",
      "",
      "2.09"
    ],
    []
  ],
  [
    "SCL Econometrics (2009)",
    [],
    [
      "",
      "",
      "1.29"
    ]
  ],
  [
    "Stone y Webster (2004)",
    [
      "0.62",
      "",
      ""
    ],
    [
      "0.71",
      "",
      ""
    ]
  ],
  [
    "Tynan (2005)",
    [],
    [
      "1.02–1.32",
      "",
      ""
    ]
  ],
  [
    "Urakami y Parker (2011)",
    [],
    [
      "1.08",
      "",
      ""
    ]
  ],
  [
    "Mercadier et al. (2016)",
    [],
    [
      "2.381",
      "1.034",
      "0.970"
    ]
  ]
]

def main():
    plt.rcParams.update({"font.family":"DejaVu Serif", "font.size":10, "pdf.fonttype":42})
    fig, axes = plt.subplots(1, 2, sharey=True, figsize=(8.0, 3.6), layout="constrained")
    titles = ["Costos variables de largo plazo", "Costos totales"]
    for j, (ax, title) in enumerate(zip(axes, titles), start=1):
        ax.axhline(1, color="0.35", linestyle="--", linewidth=1.0)
        for k in range(3):
            values = [row[j][k] for row in ROWS if len(row[j]) > k and row[j][k]]
            points = sorted(float(v) for v in values if "–" not in v)
            ranges = [list(map(float,v.split("–"))) for v in values if "–" in v]
            # Small deterministic offsets preserve repeated values and expose ranges.
            jitter = np.linspace(-0.16,0.16,len(points)) if len(points)>1 else np.zeros(len(points))
            np.random.default_rng(2016+10*j+k).shuffle(jitter)
            ax.scatter(k+jitter, points, color="#34627d", s=23, zorder=3, edgecolor="white", linewidth=.35)
            for i,(lo,hi) in enumerate(ranges):
                x=k+0.22+0.06*i
                ax.vlines(x,lo,hi,color="#34627d",linewidth=1.35,zorder=3)
                ax.hlines([lo,hi],x-.035,x+.035,color="#34627d",linewidth=1.2)
            if points:
                ax.hlines(np.median(points),k-.28,k+.28,color="#202020",linewidth=2.1,zorder=4)
        ax.set_title(title, fontsize=10.5, pad=8)
        ax.set_xticks([0,1,2],["EPD","EDC","ES"])
        ax.set_xlim(-.45,2.45)
        ax.set_ylim(.35,4.15)
        ax.set_yticks([.5,1,1.5,2,2.5,3,3.5,4])
        ax.grid(axis="y",alpha=.18,linewidth=.65)
        ax.spines[["top","right"]].set_visible(False)
        ax.set_axisbelow(True)
    axes[0].set_ylabel("Valor del indicador")
    fig.savefig(Path(__file__).with_name("escala_comp_revisada.pdf"), bbox_inches="tight", pad_inches=.08)
    plt.close(fig)

if __name__ == "__main__":
    main()
