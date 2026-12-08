# SWAT+ century_p prototype: updates from the start through jrc20261121a

Base: swatplus-main source snapshot of 2026-10-21 (61.0.2.106 line). jrc20261121a has 49 changed source files (43 modified, 6 new). Patch and source: `swatplus_century_p_build/pkg/` (`swatplus_century_p.patch`, `src_changed/`, `UPDATES_vs_20261021.md`, `CHANGES.md`).

Run requirement: `codes.bsn carbon = 2` (CENTURY). With carbon = 1 the run completes, but the CENTURY pools are never initialized.

## Build sequence (earlier executables retired)
- **swatplus_century_p** (from 2026-11-09): CENTURY P refactor, bug fixes, option files, N/P budgets, metrics output.
- **grazefix / rsdgraze** (2026-11-15): grazing plant-loop fix and residue grazing.
- **aer** (2026-11-18): opt-in root-zone aeration stress.
- **aertile** (2026-11-18): adds opt-in layered tile drainage.
- **jrc20261121a** (2026-11-21): default values used when option files are absent.

## Model code

### Bug fixes (always on)
- **Manure lookup.** Manure operations and grazing indexed `manure_om` with the `manure.frt` index, so they used the wrong record or an empty one. They now go through `iorg_min`.
- **Manure names.** Schedules that name a `manure_om` record now match by name. A name that still can't be matched gives a warning in diagnostics.out. Before, the run applied no nutrients without saying so; CA-Tulare got no manure in 29 years.
- **Organic fertilizer.** Under CENTURY it was added twice, to slow humus and to litter. It is now added once.
- **Manure under CENTURY.** C and N went both to the never-decomposed `man` pool and to litter, humus got N and P without C, and the metabolic N formula was dimensionally wrong. Manure C, N and P are now added once, in the manure's own proportions. The Tulare N-budget residual fell from 585 to 89 kg N/ha/yr.
- **Sediment P.** Active and stable fractions were swapped, and manure P was eroded twice. `nut_psed` was rewritten.
- **Plant P uptake.** The uptake accumulator was reset for each plant.
- **P sorption.** The release cap had no effect; it now uses `Max(rmp1, −act)`.
- **Static carbon model, residue P.**
  - Surface-residue humus P went to a dead-end pool; it now goes to `hsta`.
  - Soil-residue P release was not reported; it now is.
- **Unharvested grain under CENTURY.** It went to a static-model pool that CENTURY never decomposes (about 10 kg N/ha lost per corn harvest). It now goes to surface residue.
- **Grazing plant loop.** An `exit` at a dead plant (for example harvested corn ahead of rye) blocked grazing of later plants; it is now `cycle`.
- **Filter strip.** A typo (`remove21`) made soluble-P removal reuse the sediment value.

### CENTURY phosphorus refactor (always on under carbon = 2)
- **P cycling.** The `tot%p` shadow pool is removed. P now moves with each of the 8 CENTURY C transfers, mineralizing to labile P or immobilizing from it.
  - C:P of material entering the pools is set by `cp_bm/hs/hp` (default 80).
  - A labile-P shortage slows decomposition (`p_limit_decomp`), mirroring the N logic.
- **Erosion.** Organic P is eroded from all layer-1 organic pools in equal fractions, so reported sediment P equals the P removed from soil.
- **Dissolved P.** Labile P leaves each layer in lateral flow and is routed in the lateral hydrograph (`lat_solp`).
- **Effect.** Sediment organic P goes from 0 to a real flux. Sediment mineral P and soluble runoff P fall. Yields, N, P uptake and soil C are unchanged within rounding.

### Process options, ON by default in jrc20261121a
These apply when the option file is absent. A file that is present is read as written. Because of these defaults, a run without option files no longer reproduces v106.
- **plant.bsn**
  - `lai_reg_stress 1`: leaf growth is limited by the worst of water, temperature, N, P and aeration stress (SWAT2012 form).
  - `mat_lai_opt 1`, `mat_lai_decay 0.15`: annual-crop LAI declines after maturity, so transpiration tapers before harvest.
  - `hi_abgr 1`: harvest index is applied to above-ground biomass, not total biomass including roots.
  - `nhi_max 0.65`: grain N is capped at 0.65 × plant N.
  - `phu_plant 1`: heat units to maturity are computed from the actual planting day to the next harvest using daily weather. This fixed immature fall-planted wheat (fraction at harvest 0.64–0.71 → about 1.0).
  - `graze_rsd_min 500`: grazing also eats surface residue above 500 kg/ha, and manure follows actual intake.
- **nitrogen.bsn**
  - `denit_opt 4`: Parton/Wagena denitrification as in SWAT-C. The upstream CENTURY trigger never fired, so there was no denitrification.
  - `fert_inc_dep 150`: incorporated fertilizer and manure are spread over 0–150 mm, or to the operation's `inject_dep`, instead of all into layer 2.
  - `n2o_den_opt 2`: N2O from denitrification.
  - `n2o_nit_opt 2`: N2O from nitrification (after Liang et al. 2023), with K2 0.02.
  - K2 by hydrologic soil group (`k2_hyd`) and multipliers for anhydrous ammonia (2.0) and manure (1.5).
- **carbon_init.bsn**
  - `seq_excl_litter 1`: soils.sol carbon is treated as sequestered C, and litter is added on top.
  - `passive_cap 0.96`, `mathers_fallback 0`.
  - `org_to_hs 0`: manure and organic fertilizer go to litter.
- **phosphorus.bsn**: `80 80 80 1 1` (C:P values, P-limited decomposition, lateral soluble P).

### Process options, OFF by default (opt-in)
- **`nodorm_crops <names>`** (plant.bsn): listed cold annuals skip daylength dormancy. Site-specific: rye at the humid sites, wwht at ID-Bannock.
- **`cold_ann_nodorm 1`**: all cold annuals skip daylength dormancy.
- **`aer_rootzone 1 [min_mm]`**: aeration stress uses only the root-zone layers, not the whole profile.
- **`tile_layered 1`** (new tile.bsn): tile flow is the water above field capacity in the layers above the tile.
  - At MI-Sanilac, aeration-stress days dropped from 108 to about 2 per year.
  - DRAINMOD is unchanged.

### New outputs (no effect on results)
- **`hru_metrics_yr.csv`**: per HRU per year, SOC 0–300 mm, N and P surface/subsurface losses, biomass, harvested biomass and N2O-N.
- **N and P budgets**: daily, yearly and simulation files per layer and per profile, with a closure residual (`hru_nbal_*`, `hru_pbal_*`, via print.prt `hru_nb`).
- **diagnostics.out**: option values read, "absent: suite defaults" lines, and manure-name notes and warnings.

### Known issues carried forward
- C:P 80 is a placeholder.
- Lateral organic P is a fixed-concentration load that is not drawn from soil.
- CENTURY N erosion skips microbial N.
- The `pl_tstr` temperature-stress guard is always true.
- In tile_layered mode, tile NO3 still comes from the tile layer only.
- 12 manure_om.frt entries have fcbn > 0.5.
- Corn is high at some sites with the default bm_e.

## Domain / input data (SP40 suite archives as of jrc20261121a)
- **Option files.** `plant.bsn`, `nitrogen.bsn`, `carbon_init.bsn` and `phosphorus.bsn` were added to all original suite sites. `tile.bsn` (`tile_layered 1`) is only at MI-Sanilac.
- **Manure names** fixed in manure_db.frt and schedules at ID-Bannock, IN-Union, KS-Barton and MS-Tippah (2026-11-15).
- **Crop parameters**
  - Corn HI 0.50 and soybean HI 0.40 with SWAT-C N fractions at IN-Union, MS-Tippah and MO-Ray.
  - KS-Barton ("option A"):
    - wwht: HI 0.40, bm_e 30 → 21, bm_e_hi 27.3, lai_pot 3, rt_dp_max 0.9.
    - soyb: bm_e 30, lai_pot 4, and changed early LAI curve.
  - ID-Bannock potato: hu_lai_decl 0.85, dlai_rate 1, frac_hu1 0.10, lai_max1 0.05, lai_pot 5. Gives about 433 cwt/ac against a 430 target.
- **Hydrology.** esco 0 / pet_co 0.83 at IN-Union, MS-Tippah, CA-Tulare, ID-Bannock, MO-Ray and MI-Sanilac. esco 0.95 / pet_co 1.0 kept at KS-Barton, GA-Early and OH-Hoytville.
- **perco.** 0.9965 (free drainage) at GA-Early and MI-Sanilac. The other sites ship 0.5, which this code turns into almost no bottom seepage.
- **Archive cleanup (2026-11-21).**
  - `codes.bsn` carbon 1 → 2 at CA-Tulare, OH-Hoytville and MS-Tippah.
  - Consistent `<ST-Site>_sp40_<date>` names.
  - macOS cruft and old executables removed.
  - jrc20261121a placed in each archive.
- **New site.** CO-Morgan_sp40_20261121 added (its input revisions came with builds b–d).
