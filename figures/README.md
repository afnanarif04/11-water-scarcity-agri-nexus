# Figures

This folder contains the Python code used to produce the 5 data-driven
figures in the paper (Figures 1, 2, 4, 5, and 6). Two additional figures
in the paper (Figure 3, the analytical flowchart, and Figure 7, the
analytical framework diagram) are conceptual/illustrative diagrams
generated with an AI image tool and are not data-driven; no code is
provided for them.

## Software requirements

- Python 3.10 or later
- Packages: `pandas`, `numpy`, `matplotlib`

Install with:

```bash
pip install pandas numpy matplotlib
```

## Data source

All 5 figures are built from the same processed panel used throughout
the paper: `../data/estimation_panel_1992_2021.csv`. No estimation is
required to produce these figures; they summarize observed data only.

## Replication instructions

Run each script from within this `figures/` folder (so the relative data
and output paths resolve correctly):

```bash
cd figures
python3 fig1_fig2_tfp_waterstress_by_region.py
python3 fig4_conventional_splits_trajectories.py
python3 fig5_dualaxis_levels_by_region.py
python3 fig6_dualaxis_dispersion_by_region.py
```

Each script writes its output PNG(s) directly to `../output/`.

## Script-to-figure mapping

| Script | Produces | Paper figure |
|---|---|---|
| `fig1_fig2_tfp_waterstress_by_region.py` | Regional small-multiples of TFP and water stress, 1992-2021 | Figure 1, Figure 2 |
| `fig4_conventional_splits_trajectories.py` | TFP and water-stress trajectories by aridity/income/water-stress tercile | Figure 4 |
| `fig5_dualaxis_levels_by_region.py` | Dual-axis TFP (left) vs. water stress (right, log) trends by region | Figure 5 |
| `fig6_dualaxis_dispersion_by_region.py` | Dual-axis cross-country dispersion (IQR) of TFP vs. water stress by region | Figure 6 |

## Notes

- All figures use a black-and-white/greyscale line-chart style throughout,
  consistent with the journal's figure conventions.
- Figures 1, 2, 5, and 6 combine North America and South Asia into a
  single panel, since each region individually contains only 2 countries
  in the estimation sample.
- Tested with Python 3.10.8 on Ubuntu 24.04.
