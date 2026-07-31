"""
OPTION H: Dual-axis cross-sectional dispersion over time -- TFP dispersion
(left axis, IQR) vs water-stress dispersion (right axis, log IQR), per
region, 2x4 grid (8 panels). Speaks to the convergence/common-shock
discussion in the paper (whether within-group dispersion is shrinking or
growing over time).

Data: replication_pkg/data/estimation_panel_1992_2021.csv
Style: line charts only, B&W/greyscale, dual y-axes per panel.
"""
import pandas as pd
import numpy as np
import matplotlib.pyplot as plt

df = pd.read_csv('../data/estimation_panel_1992_2021.csv')

region_groups = {
    'Sub-Saharan Africa': ['Sub-Saharan Africa'],
    'Europe & Central Asia': ['Europe & Central Asia'],
    'MENA, Afghanistan\n& Pakistan': ['Middle East, North Africa, Afghanistan & Pakistan'],
    'Latin America\n& Caribbean': ['Latin America & Caribbean'],
    'East Asia & Pacific': ['East Asia & Pacific'],
    'North America\n& South Asia': ['North America', 'South Asia'],
}

def iqr(x):
    return x.quantile(0.75) - x.quantile(0.25)

fig, axes = plt.subplots(2, 4, figsize=(22, 10))
fig.patch.set_facecolor('white')
axes_flat = axes.flatten()

panel_idx = 0
for region_label, region_list in region_groups.items():
    sub = df[df['region'].isin(region_list)]
    tfp_disp = sub.groupby('year')['TFP_Index'].apply(iqr)
    ws_disp = sub.groupby('year')['water_stress_pct'].apply(iqr)

    ax1 = axes_flat[panel_idx]
    ax1.set_facecolor('white')
    l1, = ax1.plot(tfp_disp.index, tfp_disp.values, color='0.05', linestyle='-',
                   linewidth=2.2, marker='o', markersize=4, markevery=4, label='TFP dispersion, IQR (left)')
    ax1.set_xlabel('Year', fontsize=7.5)
    ax1.set_ylabel('TFP dispersion (IQR)', fontsize=6.5, color='0.05', labelpad=1)
    ax1.tick_params(axis='y', labelcolor='0.05', labelsize=7.5)
    ax1.tick_params(axis='x', labelsize=7.5)
    ax1.grid(True, color='0.9', linewidth=0.5)

    ax2 = ax1.twinx()
    l2, = ax2.plot(ws_disp.index, ws_disp.values, color='0.55', linestyle='--',
                   linewidth=2.0, marker='^', markersize=4, markevery=4, label='WS dispersion, IQR (right, log)')
    ax2.set_yscale('log')
    ax2.set_ylabel('WS dispersion (IQR, log)', fontsize=6.5, color='0.55', labelpad=1)
    ax2.tick_params(axis='y', labelcolor='0.55', labelsize=7.5)

    ax1.set_title(region_label, fontsize=9, fontweight='bold')
    for spine in ax1.spines.values():
        spine.set_color('0.3')
    if panel_idx == 0:
        lines = [l1, l2]
        ax1.legend(lines, [l.get_label() for l in lines], fontsize=6, loc='upper left', frameon=False)
    panel_idx += 1

# 7th panel: pooled full sample dispersion
sub = df
tfp_disp = sub.groupby('year')['TFP_Index'].apply(iqr)
ws_disp = sub.groupby('year')['water_stress_pct'].apply(iqr)
ax1 = axes_flat[panel_idx]
ax1.set_facecolor('white')
ax1.plot(tfp_disp.index, tfp_disp.values, color='0.05', linestyle='-', linewidth=2.2,
         marker='o', markersize=4, markevery=4)
ax1.set_xlabel('Year', fontsize=7.5)
ax1.set_ylabel('TFP dispersion (IQR)', fontsize=6.5, color='0.05', labelpad=1)
ax1.tick_params(axis='y', labelcolor='0.05', labelsize=7.5)
ax1.tick_params(axis='x', labelsize=7.5)
ax1.grid(True, color='0.9', linewidth=0.5)
ax2 = ax1.twinx()
ax2.plot(ws_disp.index, ws_disp.values, color='0.55', linestyle='--', linewidth=2.0,
         marker='^', markersize=4, markevery=4)
ax2.set_yscale('log')
ax2.set_ylabel('WS dispersion (IQR, log)', fontsize=6.5, color='0.55', labelpad=1)
ax2.tick_params(axis='y', labelcolor='0.55', labelsize=7.5)
ax1.set_title('All regions (pooled)', fontsize=9, fontweight='bold')
for spine in ax1.spines.values():
    spine.set_color('0.3')
panel_idx += 1

# 8th panel: blank
axes_flat[panel_idx].axis('off')

plt.tight_layout()
plt.subplots_adjust(hspace=0.3, wspace=0.4)
plt.savefig('../output/figure6_dualaxis_dispersion_by_region.png', dpi=300, facecolor='white', bbox_inches='tight')
plt.close()
print('Saved ../output/figure6_dualaxis_dispersion_by_region.png')
