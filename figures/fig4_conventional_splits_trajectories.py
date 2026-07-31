"""
Figure for Section 4.1 (Results): visualizes Table 3, Panel C directly by
showing whether the three conventional classification schemes (aridity,
income, water-stress terciles) actually correspond to visibly distinct
TFP/water-stress trajectories -- setting up the paper's finding that PAGFL
still selects K=1 (full homogeneity) despite these being real, ex-ante
country classifications.

Data: replication_pkg/data/estimation_panel_1992_2021.csv (same source as
Figures 1-2, no re-estimation required).
Style: B&W/greyscale line charts throughout (09a-figure-rules: no bar
charts, one chart type per figure, no in-image captions/notes).
Grid: 4 rows x 4 columns = 16 panels.
  Row 1: TFP by aridity tercile (arid / moderate / humid) + combined overlay
  Row 2: TFP by income tercile (low / mid / high income) + combined overlay
  Row 3: TFP by water-stress tercile (low / mid / high stress) + combined overlay
  Row 4: Water stress by water-stress tercile (low / mid / high stress) + combined overlay
"""
import pandas as pd
import numpy as np
import matplotlib.pyplot as plt

df = pd.read_csv('../data/estimation_panel_1992_2021.csv')

# Greyscale styles for up to 3 tercile groups + 1 combined-overlay panel
tercile_styles = {
    0: dict(color='0.05', linestyle='-', marker='o'),
    1: dict(color='0.45', linestyle='--', marker='^'),
    2: dict(color='0.75', linestyle=':', marker='s'),
}

def panel_group_trajectory(ax, value_col, scheme_col, order, labels, ylabel, show_legend=True):
    """Plot mean trajectory + shaded IQR band for each tercile group in one panel."""
    for i, (grp, label) in enumerate(zip(order, labels)):
        sub = df[df[scheme_col] == grp]
        agg = sub.groupby('year')[value_col].agg(['mean', lambda x: x.quantile(0.25), lambda x: x.quantile(0.75)])
        agg.columns = ['mean', 'q25', 'q75']
        style = tercile_styles[i]
        ax.plot(agg.index, agg['mean'], label=label, linewidth=2.0, markevery=4, markersize=5, **style)
        ax.fill_between(agg.index, agg['q25'], agg['q75'], color=style['color'], alpha=0.12, linewidth=0)
    ax.set_xlabel('Year', fontsize=7)
    ax.set_ylabel(ylabel, fontsize=7)
    ax.tick_params(axis='both', labelsize=7.5)
    ax.grid(True, color='0.88', linewidth=0.5)
    for spine in ax.spines.values():
        spine.set_color('0.3')
    if show_legend:
        ax.legend(fontsize=6.5, loc='upper left', frameon=False, handlelength=1.8)

def panel_combined_overlay(ax, value_col, ylabel):
    """Overlay panel: full-sample mean trajectory, single line, for reference."""
    agg = df.groupby('year')[value_col].agg(['mean', lambda x: x.quantile(0.25), lambda x: x.quantile(0.75)])
    agg.columns = ['mean', 'q25', 'q75']
    ax.plot(agg.index, agg['mean'], color='0.1', linestyle='-', linewidth=2.2, marker='D', markersize=5, markevery=4, label='Full sample')
    ax.fill_between(agg.index, agg['q25'], agg['q75'], color='0.1', alpha=0.12, linewidth=0)
    ax.set_xlabel('Year', fontsize=7)
    ax.set_ylabel(ylabel, fontsize=7)
    ax.tick_params(axis='both', labelsize=7.5)
    ax.grid(True, color='0.88', linewidth=0.5)
    for spine in ax.spines.values():
        spine.set_color('0.3')
    ax.legend(fontsize=6.5, loc='upper left', frameon=False, handlelength=1.8)

fig, axes = plt.subplots(4, 4, figsize=(20, 16))
fig.patch.set_facecolor('white')

row_specs = [
    ('aridity_tercile', ['arid_tercile', 'moderate_tercile', 'humid_tercile'],
     ['Arid', 'Moderate', 'Humid'], 'TFP_Index', 'Agricultural TFP Index (2015=100)',
     'Aridity tercile'),
    ('income_tercile', ['low_income_tercile', 'mid_income_tercile', 'high_income_tercile'],
     ['Low income', 'Mid income', 'High income'], 'TFP_Index', 'Agricultural TFP Index (2015=100)',
     'Income tercile'),
    ('stress_level_tercile', ['low_stress_tercile', 'mid_stress_tercile', 'high_stress_tercile'],
     ['Low WS', 'Mid WS', 'High WS'], 'TFP_Index', 'Agricultural TFP Index (2015=100)',
     'Water-stress tercile (TFP)'),
    ('stress_level_tercile', ['low_stress_tercile', 'mid_stress_tercile', 'high_stress_tercile'],
     ['Low WS', 'Mid WS', 'High WS'], 'water_stress_pct', 'Water stress (% renewable freshwater, log scale)',
     'Water-stress tercile (WS)'),
]

for row_idx, (scheme_col, order, labels, value_col, ylabel, row_title) in enumerate(row_specs):
    for col_idx in range(3):
        ax = axes[row_idx, col_idx]
        # Each of the first 3 columns shows ONE tercile group highlighted, other 2 muted in background
        for i, (grp, label) in enumerate(zip(order, labels)):
            sub = df[df[scheme_col] == grp]
            agg = sub.groupby('year')[value_col].mean()
            if i == col_idx:
                ax.plot(agg.index, agg.values, color='0.05', linestyle='-', linewidth=2.4,
                        marker='o', markersize=5, markevery=4, label=label)
            else:
                ax.plot(agg.index, agg.values, color='0.75', linestyle=':', linewidth=1.2,
                        alpha=0.7, label=label)
        if row_idx == 3 and value_col == 'water_stress_pct':
            ax.set_yscale('log')
        ax.set_xlabel('Year', fontsize=7)
        ax.set_ylabel(ylabel, fontsize=6.5)
        ax.tick_params(axis='both', labelsize=7.5)
        ax.grid(True, color='0.88', linewidth=0.5)
        ax.set_title(f'{row_title}: {labels[col_idx]}', fontsize=8.5, fontweight='bold')
        ax.legend(fontsize=6, loc='upper left', frameon=False, handlelength=1.6)
        for spine in ax.spines.values():
            spine.set_color('0.3')
    # 4th column: all three terciles overlaid together for direct comparison
    ax = axes[row_idx, 3]
    panel_group_trajectory(ax, value_col, scheme_col, order, labels, ylabel, show_legend=True)
    if row_idx == 3:
        ax.set_yscale('log')
    ax.set_title(f'{row_title}: all terciles overlaid', fontsize=8.5, fontweight='bold')

plt.tight_layout()
plt.subplots_adjust(hspace=0.32, wspace=0.22)
plt.savefig('../output/figure4_conventional_splits_trajectories.png', dpi=300, facecolor='white', bbox_inches='tight')
plt.close()
print('Saved ../output/figure4_conventional_splits_trajectories.png')
