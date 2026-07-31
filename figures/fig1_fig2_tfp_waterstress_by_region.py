"""
Figures for water-stress/agricultural-productivity manuscript, Section 3.1.
Style: 3x3 small-multiples grid, B&W/greyscale line panels, matching Arif's
known-good precedent (solar/wind capacity grid figures).
Data: replication_pkg/data/estimation_panel_1992_2021.csv (real observed panel)
Rules followed: 09a-figure-rules (no title/caption/source baked into image,
one chart type = line throughout, white background, landscape, rich labelling).
"""
import pandas as pd
import matplotlib.pyplot as plt
import matplotlib.ticker as mticker
import numpy as np

df = pd.read_csv('../data/estimation_panel_1992_2021.csv')

# Region -> selected countries (top by 2021 population, per user confirmation)
# North America + South Asia combined into one panel per Prof Fumi's request
# (each individually has only 2 countries), giving a clean 3x2 grid of 6 panels.
region_countries = {
    'Sub-Saharan Africa': ['Nigeria', 'Congo, Dem. Rep.', 'Tanzania', 'South Africa', 'Kenya', 'Uganda', 'Angola', 'Ghana'],
    'Europe & Central Asia': ['Russian Federation', 'Turkiye', 'Germany', 'France', 'United Kingdom', 'Italy', 'Spain', 'Ukraine'],
    'Middle East, North Africa, Afghanistan & Pakistan': ['Pakistan', 'Egypt, Arab Rep.', 'Iran, Islamic Rep.', 'Algeria', 'Iraq', 'Yemen, Rep.', 'Morocco', 'Saudi Arabia'],
    'Latin America & Caribbean': ['Brazil', 'Mexico', 'Argentina', 'Venezuela, RB', 'Chile', 'Bolivia', 'Haiti', 'Cuba'],
    'East Asia & Pacific': ['China', 'Indonesia', 'Japan', 'Viet Nam', 'Myanmar', 'Korea, Rep.', 'Malaysia', 'Australia'],
    'North America & South Asia': ['United States', 'Canada', 'India', 'Sri Lanka'],
}

# Short display labels for legend/annotation (avoid overly long official names)
short_name = {
    'Congo, Dem. Rep.': 'DR Congo',

    'Russian Federation': 'Russia',
    'Turkiye': 'Türkiye',
    'United Kingdom': 'UK',
    'Egypt, Arab Rep.': 'Egypt',
    'Iran, Islamic Rep.': 'Iran',
    'United States': 'USA',
    'Viet Nam': 'Vietnam',
    'Venezuela, RB': 'Venezuela',
    'Yemen, Rep.': 'Yemen',
    'Korea, Rep.': 'South Korea',
}

def disp(name):
    return short_name.get(name, name)

# Greyscale line styles / markers per country slot (up to 8 per panel)
line_styles = ['-', '--', ':', '-.', '-', '--', ':', '-.']
markers = ['o', '^', 's', 'D', 'v', 'P', 'X', '*']
greys = ['0.0', '0.15', '0.3', '0.45', '0.55', '0.65', '0.75', '0.82']  # darkest to lightest

region_order = [
    'Sub-Saharan Africa', 'Europe & Central Asia',
    'Middle East, North Africa, Afghanistan & Pakistan',
    'Latin America & Caribbean', 'East Asia & Pacific',
    'North America & South Asia',
]

def make_grid(value_col, ylabel, log_scale, outfile):
    # 3 columns x 2 rows = 6 panels. Landscape overall (wide, not tall-portrait),
    # but each panel is tall/big with thick lines, and the two rows sit close
    # together with minimal vertical gap between them.
    fig, axes = plt.subplots(2, 3, figsize=(22, 11))
    fig.patch.set_facecolor('white')
    axes_flat = axes.flatten()

    for idx, region in enumerate(region_order):
        ax = axes_flat[idx]
        ax.set_facecolor('white')
        countries = region_countries[region]
        n = len(countries)
        for i, c in enumerate(countries):
            sub = df[df['country_name'] == c].sort_values('year')
            sub = sub[sub[value_col].notna()]
            if sub.empty:
                continue
            ax.plot(sub['year'], sub[value_col],
                     linestyle=line_styles[i % 8], marker=markers[i % 8],
                     color=greys[i % 8], markersize=8, linewidth=2.6,
                     markevery=3,
                     markerfacecolor='white' if i % 2 == 1 else greys[i % 8],
                     markeredgewidth=1.6,
                     label=disp(c))
        if log_scale:
            ax.set_yscale('log')
        ax.set_title(region, fontsize=15, fontweight='bold', loc='center', pad=8)
        ax.set_xlabel('Year', fontsize=12)
        ax.set_ylabel(ylabel, fontsize=11)
        ax.tick_params(axis='both', labelsize=11)
        ax.grid(True, color='0.85', linewidth=0.8)
        # Legend placed BELOW each panel, close to the plot (small negative offset)
        ncol = 4 if n <= 4 else (4 if n <= 8 else 5)
        ax.legend(fontsize=10.5, loc='upper center', bbox_to_anchor=(0.5, -0.13),
                   frameon=False, handlelength=2.6, ncol=ncol, columnspacing=1.2,
                   borderaxespad=0.)
        for spine in ax.spines.values():
            spine.set_color('0.3')
            spine.set_linewidth(1.2)

    # Rows pulled close together (small hspace) but not so tight that row 2's
    # titles collide with row 1's legends. The legend sits at y=-0.13 relative
    # to each row-1 axes; hspace=0.38 leaves just enough clearance below that
    # legend before row 2's title begins.
    plt.tight_layout()
    plt.subplots_adjust(hspace=0.38, wspace=0.25)
    plt.savefig(outfile, dpi=300, facecolor='white', bbox_inches='tight')
    plt.close()
    print(f'Saved {outfile}')

# Figure 1: Agricultural TFP Index (2015=100), linear scale
make_grid('TFP_Index', 'Agricultural TFP Index (2015=100)', log_scale=False,
          outfile='../output/figure1_tfp_by_region.png')

# Figure 2: Water stress (%, log scale)
make_grid('water_stress_pct', 'Water stress (% of renewable freshwater)', log_scale=True,
          outfile='../output/figure2_waterstress_by_region.png')
