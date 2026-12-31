# SWAT+ century_p prototype: primary features by build, jrc20261121a – jrc20261231a

- **Status as of:** 2026-12-31.
- **Base:** swatplus-main snapshot of 2026-10-21 (61.0.2.106 line). Builds are cumulative.
- **Release exe:** jrc20261209c (GitHub release 61.0.2.jrc20261209c), used by parameter release LRR P 2026.12-roundLb (CURRENT, 2026-12-13). The earlier
  release 2026.12-roundJ used jrc20261205b (GitHub release 61.0.2.jrc20261205b).
- **Provisional parameter sets (2026-12-30):** LRR F 2026.12c-round6 runs jrc20261224a; LRR H 2026.12-r4 runs 09c plus `hi_floor` only. Mac executables only.
- **Latest tagged build:** jrc20261215b. December builds 22a–24a and the decision-table manure fix (2e702ef) are on the branch, untagged.
- **Latest build:** jrc20261231a. It and 30a are not committed yet.
- **Details:** century_p_release_summary.md.

| Build | Date | Primary feature | Status |
|---|---|---|---|
| 21a | 11-21 | Consolidated prototype: CENTURY P refactor, manure and P bug fixes, default process options, N/P budgets and `hru_metrics_yr` output | Always / default on |
| 21b | 11-21 | Phantom hay-yield fix: a cut that removes nothing reports 0 | Always on |
| 21c | 11-21 | Perennial root and leaf turnover, dormancy dieback (`rt_tov`, `peren_herb`) | Default on |
| 21d | 11-21 | Root-zone irrigation trigger (`sw_root` decision-table condition) | Opt-in |
| 22a | 11-22 | Travel-time limit on nitrate leaching between layers (`NLCH_LAG`) | Default on |
| 22c | 11-22 | Merge thin clipped bottom layer below 300 mm (`LYR_MERGE`); replaces 22b | Default on |
| 23a | 11-23 | N2O defaults: DayCent N2:N2O ratio, nitrification k2 × 1/8 | Default on |
| 28a | 11-28 | Surface-residue respiration (`surf_resp_frac`) | **In release** (calibrated) |
| 29b | 11-29 | Lignin scaling of surface-residue decay (`surf_lig_k`); replaces 29a | Off in release |
| 29c | 11-29 | Sorption in microbial-C leaching below layer 1 (`lyr_sorb`) | **In release** |
| 29d | 11-29 | Grazing and manure carbon reporting fixed | Output only |
| 30b | 11-30 | Buried-residue decay (`soil_rsd_decay`); abco2 from file in all layers (`abco2_file`); replaces 30a | `abco2_file` **in release** |
| 30c | 11-30 | Mass-conserving residue mixing in tillage and biomix (`mix_fix`) | **In release** |
| 02a | 12-02 | Dynamic runoff curve number: residue cover, roughness, consolidation (`hydro_opts.bsn dyn_cn`) | Next recalibration |
| 02b | 12-02 | Water parameters (esco, epco, perco, cn3_swf, esd) by topsoil texture | Opt-in |
| 02c | 12-02 | Tillage effect on CN scaled by soil (`till_tex`, `cn_b`) | Fitted, not in release |
| 02d | 12-02 | Living cover in the dynamic CN (`cov_live`) | Not adopted |
| 03a | 12-03 | Smoothing of the daily dynamic CN (`cn_lag 7`) | Next recalibration |
| 03b | 12-03 | Daily layer water and root-uptake output (`wlyr_out`) | Output only |
| 04a | 12-04 | Shoot-residue respiration on entry to litter (`abg_resp_frac`) | Not adopted |
| 04b | 12-04 | Saturating humification, Hassink C saturation (`csat_mult`) | Not adopted |
| 05a | 12-05 | Tillage factor on slow and passive humus only (`till_pools`) | **In release** |
| 05b | 12-05 | DOM route of surface residue to slow humus (`dom_frac`) | Release exe; route off |
| 07a | 12-07 | Surface organic layer, DayCent som2 analogue (`sfo_on`) | Not adopted |
| 07b | 12-07 | Surface organic layer with biomix routing (`sfo_bmix`) | Not adopted |
| 09a | 12-09 | Transpiration-efficiency limit on daily growth (`te_lim`, `te_crop`) | Opt-in; LRR F |
| 09b | 12-09 | Snow, frozen-soil and cold-evaporation switches (`snow_opts.bsn`) | `es_cold 2` LRR F; rest not adopted |
| 09c | 12-09 | Non-lignin structural litter C flux capped by its pool (C-creation bug) | Always on; **in release** (Lb) |
| 15a | 12-15 | Fertilizer adds no invented C; ponded fertilizer in all carbon modes | Always on; routing replaced by 15b |
| 15b | 12-15 | Fertilizer org_n as urea-type N; `pl_tstr` stress-test fix; static-model manure N fix (KD-104) | Always on |
| 22a (Dec) | 12-22 | Root water uptake makes up unmet demand only (`epco_mode`) | Opt-in; LRR F |
| 23a (Dec) | 12-23 | Drought floor of the harvest index from plants.plt (`hi_floor`) | Opt-in; LRR H |
| 24a (Dec) | 12-24 | Stem reserves fill grain in wheat, barley, triticale and rye (`stem_rsv`) | Opt-in; LRR F |
| 2e702ef | 12-28 | Decision-table `manure` action now adds its nutrients (commit, no build name) | Always on; untagged |
| 30a (Dec) | 12-30 | Minimum passive share of starting carbon (`passive_min`) | Not adopted; uncommitted; fitted in LRR F final fit |
| 31a | 12-31 | Tillage factor in partly tilled layers fixed (`mgt_tillfactor.f90`) | Always on; uncommitted; only with a refit |

- **Build names:** jrc2026MMDD + letter (e.g. 02a = jrc20261202a). 22a, 23a and 30a occur in both months; "(Dec)" marks the December builds.
- **Superseded builds:** 22b, 29a and 30a, all from November (and the 15a fertilizer routing).
- **Defaults:** "Default on" means used when the option file or setting is absent. LRR F and LRR H settings are provisional, not releases.
- **Switches:** every change from 22a (Nov) on has a switch that reproduces the previous build, except the bug fixes in 09c, 15a, 15b, 2e702ef and 31a.
