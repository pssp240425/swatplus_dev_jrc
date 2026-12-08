# SWAT+ century_p prototype builds of 2026-11-21 (jrc20261121a–d)

Naming: `swatplus-61.0.2.jrc<date><letter>-mac_arm64-Rel`. "jrc" means a CSU prototype build, followed by the build date and a letter for that day's build. Each build includes everything in the build before it. All four were built with gfortran 13.4 using the same Release flags. Only **d** is installed in `xModelExecutables/SP_Prototype_20261109/`. a, b and c are kept in `Claude_Tests/_backup_20261121/retired_exes/`.

## Model code

**jrc20261121a: "universal" defaults for absent option files**
- When `plant.bsn`, `nitrogen.bsn` or `carbon_init.bsn` is missing, century_p now uses the suite settings that every test site so far has shipped with, instead of the old upstream/v106 values:
  - plant.bsn `1 1 0.15 1 0.65 0 1`, with no nodorm_crops line
  - nitrogen.bsn `4 1.0 150. 2 2 0.02`, plus k2_hyd, k2_fert anh_nh3 2.0 and k2_manure 1.5
  - carbon_init.bsn `1 0.96 0 0` (seq_excl_litter on)
  - phosphorus.bsn and tile.bsn defaults are unchanged
- An option file that is present is read exactly as before. `diagnostics.out` records each "absent: suite defaults" case.
- Consequence: century_p run without option files no longer reproduces v106. `codes.bsn carbon = 2` is still required.
- Site-specific settings stay in the input files: nodorm_crops, esco/pet_co, perco, tile_layered and crop parameters.
- Files changed: `plant_opts_module`, `n_opts_module`, `carbon_init_read`.
- Verified on 10 sites: byte-identical to the previous aertile build, with or without the option files.

**jrc20261121b: phantom hay-yield bug fix ("jrc-harvfix", base-code bug also present in v106)**
- The bug: `mgt_harvbiomass` set `pl_yield` before its `bm_min` check. When the check failed, nothing was removed, but the yield was still booked. A stale yield from an earlier harvest could also be booked.
- Fixes:
  - `mgt_harvbiomass.f90`: a cutting that removes nothing now reports 0.
  - `pl_yield` is reset before every `biomass > bm_min` check in `mgt_sched.f90` (harv, hvkl) and in the `actions.f90` decision-table harvest and harvest_kill.
  - Residue/stover harvests now report 0 crop yield. Removed stover C is still tracked.
- Effect: only yield reports change (mgt_out, crop_yld*, basin_crop_yld*, hru_pw*). All water, C, N, P and metric outputs are identical.
  - About 50–65 % of reported alfalfa and clover yield was phantom: CA-Tulare alfalfa −65 %, CO-Morgan alfalfa −51 %, OH-Hoytville alfalfa −65 % and clover −59 %.
  - The 7 sites without hay are unchanged.
- Known but not fixed: the `actions.f90` decision-table `harvest` case adds an undefined `yield` to basin_crop_yld and double-counts `harv_num_yr`. No suite case uses it.

**jrc20261121c: herbaceous perennial C dynamics ("jrc-peren")**
- New `pl_root_tov.f90`: daily live-root turnover (rt_tov, per year) into soil residue. Previously, root C reached the soil only when the plant was killed, so it accumulated and was released at stand termination.
- `pl_dormant.f90`: dieback at dormancy (plants.plt `bm_dieoff`) re-enabled. It was hard-coded to 0. LAI and leaf_drop C bookkeeping are corrected.
- `pl_leaf_senes.f90`: continuous leaf turnover for temp_gro perennials (from `leaf_tov_mn`). Late-season leaf drop now follows the LAI decline.
- `mgt_harvbiomass.f90`: harvested hay C is no longer added to `plant_surf_c` (diagnostic only).
- New optional plants.plt column **`rt_tov`** (last numeric column, before description):
  - rt_tov > 0: turnover rate for that crop
  - rt_tov = 0: off for that crop
  - rt_tov < 0, or the column is absent: plant.bsn default
- Old plants.plt files without the column still read unchanged. `diagnostics.out` logs whether the column is present. An unreadable plants.plt record is now reported instead of silently ending the read.
- New plant.bsn keyword `peren_herb <rt_tov> [dorm_dieoff] [leaf_tov_mo]`. Defaults are 0.5 / bm_dieoff / leaf_tov_mn. `peren_herb -1` turns all of this off and reproduces b exactly.
- New files: `peren_herb_module.f90`, `pl_root_tov.f90`. Changed: `plant_data_module`, `plant_parm_read`, `plant_opts_module`, `pl_dormant`, `pl_leaf_senes`, `mgt_harvbiomass`, `pl_grow`.
- ⚠ Applies only to perennials with `bm_tree_max = 0`; trees and annuals are untouched.
  - With an old plants.plt (no rt_tov column), the defaults apply to **every** such perennial, including asparagus, strawberry, sugarcane, wetlands, brush and orchard.
  - Use a plants.plt with the rt_tov column to limit it to forages.
- Effect: the 7 annual-only suite sites are identical. In the 3 perennial sites, SOC now rises during the alfalfa/clover years instead of jumping at termination, and alfalfa root C stays realistic (about 2–3 Mg C/ha instead of ratcheting up to about 12).

**jrc20261121d: root-zone soil-water irrigation trigger ("jrc-irr")**
- `conditions.f90`: new decision-table (lum.dtl) condition **`sw_root`**, defined as root-zone soil water divided by root-zone FC.
  - Root depth is that of the deepest growing plant (`root_dep`), or 300 mm if no plant is growing.
  - It allows irrigation to be triggered by root-zone depletion.
- Output is identical to c unless `sw_root` is used. Verified on 10 sites, where only simulation.out stamps differ.

**Related, not part of the executable: CSIP lum.dtl generator patch** (`SWAT+Model_Service/csip_irr_patch/`). The patch is written but not compiled, because no Java 17 is available here. The logic is checked with `csip_dtl_ref.py`.
- Bug fixes:
  - Perennial irrigation is no longer stopped at the first harvest. Alfalfa irrigation previously ended in June of the establishment year.
  - The `plant_name_gro` row layout is fixed. It put `=` in LIM_CONST, so SWAT+ silently ignored the condition.
  - `days_irr` starts at −366. An added `days_irr < 0` alternative keeps spacing rules from blocking irrigation in the first year.
- New op-plant fields:
  - `irr_trigger`: w_stress, depletion (root zone, uses sw_root) or depletion_profile
  - `irr_trigger_val`
  - `irr_min_days`
  - `irr_season_start` / `irr_season_end`, or `auto` (soil temperature > crop tmp_base)
  - `irr_soil_tmin`

## Domain / input data

**SP40 suite archives (`Test_Suite/SP40_Test_Suite_Archives/`)** (originals are in `Claude_Tests/_backup_20261121/zips_pre_*`)
- Renamed to a consistent `<ST-Site>_sp40_<date>` form (CA-Tulare, ID-Bannock, KS-Barton, OH-Hoytville), and macOS `._` / `.DS_Store` files were removed.
- `codes.bsn`: `carbon` changed from 1 to 2 in CA-Tulare, OH-Hoytville and MS-Tippah, so all sites run century_p.
- Option files (`plant.bsn`, `nitrogen.bsn`, `carbon_init.bsn`, `phosphorus.bsn`) were added to GA-Early and OH-Hoytville.
- Old executables were removed (for example `swatplus_century_p*` in MO-Ray and ID-Bannock), and `jrc20261121a` was placed in each archive.
- **New site: CO-Morgan_sp40_20261121.** It is a single irrigated HRU on Nunn clay loam with the rotation corn / winter wheat / alfalfa / corn, 2008–2024. Two changes were made to it after review:
  - `hydrology.hyd`: esco 0.95 → **0.05**, pet_co 1.0 → **0.90**. In SWAT+ code esco works inverted relative to the theory doc/SWAT2012, so 0.95 was letting deep layers dry the profile. The service `templates/hydrology.hyd` was not changed.
  - `plants.plt`, corn row only: bm_e 39 → **30**, harv_idx 0.55 → **0.50**. This brings irrigated corn from about 293 to about 220 bu/ac (target 200–250). Other sites keep bm_e 39.

**plants.plt prototype values** (generated by `make_plants_peren.py`; the output is `_peren_build/plants_peren.plt`, and changes are listed in `plants_peren_changes.csv`)
- An rt_tov column was added. It is 0 for all crops except 26 herbaceous forage/grass/legume perennials, which get group values:

  | Group | rt_tov (/yr) | bm_dieoff |
  |---|---|---|
  | C4 native | 0.30 | 0.95 |
  | C4 introduced | 0.45 | 0.95 |
  | Alfalfa | 0.30 | 0.90 |
  | Clovers | 0.60 | 0.90 |
  | C3 grasses | 0.60 | 0.4–0.7 |
  | C3 semi-arid | 0.45 | 0.70 |
  | Pasture/hay mixes | 0.60 | 0.4–0.6 |

- `rt_st_beg`/`rt_st_end` for those crops were re-entered as fractions of total mass, R/(1+R). The 2026-05-27 values (for example alfalfa 0.8/0.67) look like root:shoot ratios, but the code reads them as fractions, which gave 2–4:1 root:shoot.
- New rows: **clvp** (perennial red clover, templated from clvr) and **orgr** (orchardgrass, templated from fesc). Both are uncalibrated analogues.
- ⚠ The master files in `SWAT+Model_Service/Input/Crop_Parameters` are **not** changed. These values exist only in the prototype and test copies.

## Open items for discussion
- Alfalfa `bm_e = 29` (and the forage rt_st changes) first appear in `plants_20260527.plt` with no documented source. In CO-Morgan, bm_e 22 gives realistic irrigated yields of about 4.8–5 t/ac, while 29 gives about 6.6. Does anyone know where the 20260527 revision came from?
- The SWAT+ esco definition is inverted between the code and the theory doc. Which one should be the reference for calibration?
- Hay cuts need above-ground biomass of more than about 5 t/ha under `hay_cut_low` (hi 0.8, bm_min 1000), so early-June alfalfa cuts remove nothing.
