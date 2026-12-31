# SWAT+ century_p prototype: changes by build

A bulleted version of *Model code and input data updates since the start of the prototype*
(prototype_updates_combined.html / SWAT+_century_p_prototype_updates.pdf, which ends at jrc20261130c),
extended to the latest build with the per-build notes in this folder (`jrc<build>_updates.md`).

- **Status as of:** 2026-12-31.
- **Base:** swatplus-main source snapshot of 2026-10-21 (61.0.2.106 line).
- **Latest tagged build:** jrc20261215b (tag on branch `jrc/century-p`).
- **Later untagged builds:**
  - Committed and on the fork: jrc20261222a, 23a and 24a (commit 6afd818; switches, off by default), then the decision-table manure fix (commit 2e702ef; always on, no build name of its own).
  - Not committed: jrc20261230a (`passive_min`; in the working tree) and jrc20261231a (30a + tillage partial-layer fix; the fix is only a patch file). jrc20261231a is the latest build.
- **Release builds:**
  - jrc20261209c, published as GitHub release 61.0.2.jrc20261209c (2026-12-28), is the exe of parameter release LRR P 2026.12-roundLb (released 2026-12-13; CURRENT).
  - jrc20261205b, published as GitHub release 61.0.2.jrc20261205b, is the exe of parameter release LRR P 2026.12-roundJ (superseded by Lb).
- **Provisional parameter sets** (2026-12-30; Mac executables only, no Linux build, no GitHub release):
  - LRR F 2026.12c-round6-provisional runs jrc20261224a. It replaces 2026.12 and 2026.12b, which use the same exe.
  - LRR H 2026.12-r4-provisional runs jrc20261209c_hifloor, which is 09c plus `hi_floor` only.
- **Naming:** `swatplus-61.0.2.jrc<yyyymmdd><letter>-<platform>-Rel`.
- **Builds are cumulative.** Each build contains everything in the build before it.
- **Switches:** from jrc20261122a on, each change has a switch, and with the switch off the outputs match the previous build except for date and version stamps. The exceptions are the bug fixes, which have no switch: 09c, 15a, 15b, the decision-table manure fix (2e702ef) and the tillage fix in 31a.
- **carbon = 2:** runs need `codes.bsn` carbon = 2. With carbon = 1 the run finishes, but the CENTURY pools are never initialized.

Status tags: **Always on**, **Default on** (used when the option file is absent), **Opt-in**, **In release** (on, or
calibrated, in the LRR P round J and round Lb releases), **Chosen for next recal** (adopted in the SE tuning, not in
round J or Lb), **LRR F** / **LRR H** (adopted in
that region's calibration builds; provisional, not a release), **Untagged** (on the branch, no tag), **Uncommitted** (not on the branch yet), **Not adopted**, **Superseded**, **Output only**.

LRR P release settings, the same in round J and round Lb (params/LRR_P/<version>/model.json):

- carbon_opts.bsn: `mix_fix 1`, `abco2_file 1`, `till_pools 1` and `dom_frac 0`.
- carbon_init.bsn: `surf_lig_k 0` and `lyr_sorb 1`.
- `surf_resp_frac` is calibrated.
- Runoff uses a static CN2 by tillage (CT 80, ST/NT 72, group B). The dynamic CN is not used.
- csip-swatplus 4.1 cannot pass carbon_opts.bsn or the carbon_init.bsn values 4–8 yet.

---

## Prototype start through jrc20261121a (2026-11-09 to 2026-11-21)

Earlier executables have been deleted. Patch and changed source: `swatplus_century_p_build/pkg/`
(49 source files: 43 modified, 6 new).

### Build sequence

- **swatplus_century_p (from 11-09):** the CENTURY P refactor, bug fixes, option files, N and P budgets, and yearly metrics output.
- **grazefix / rsdgraze (11-15):** fixes the grazing loop and adds grazing of surface residue.
- **aer (11-18):** opt-in root-zone aeration stress.
- **aertile (11-18):** opt-in layered tile drainage.
- **jrc20261121a (11-21):** default settings are used when the option files are absent.

### Bug fixes (always on)

- **Manure lookup:** manure operations and grazing used the manure.frt index, which pointed at the wrong or an empty `manure_om` record. They now look up through `iorg_min`.
- **Unmatched manure names:** names are now matched to `manure_om`, with a warning when none matches. Before, nothing was applied, and CA-Tulare got no manure in 29 years.
- **Organic fertilizer:** under CENTURY it went to both slow humus and litter. It is now added once.
- **Manure under CENTURY:**
  - It is now added once, in its own C:N:P proportions.
  - It no longer goes to the dead-end `man` pool.
  - Humus no longer gets N and P without C.
  - The metabolic N formula is corrected.
  - The Tulare N-budget residual fell from 585 to 89 kg N/ha/yr.
- **Sediment P:** the active and stable fractions were swapped, and manure P eroded twice. `nut_psed` was rewritten.
- **Plant P uptake:** the uptake accumulator was reset for each plant.
- **P sorption:** the release cap now takes effect.
- **Static-model residue P:**
  - Surface-residue humus P now goes to `hsta`.
  - Soil-residue P release is now reported.
- **Unharvested grain under CENTURY:** it now goes to surface residue. Before, it went to an unused pool, losing about 10 kg N/ha per corn harvest.
- **Grazing plant loop:** a dead plant (for example harvested corn ahead of rye) no longer blocks grazing of the plants after it.
- **Filter strip:** a typo (`remove21`) made soluble-P removal reuse the sediment value.

### CENTURY phosphorus refactor (always on with carbon = 2)

- **P cycling:** the `tot%p` shadow pool is removed. P moves with each of the 8 CENTURY carbon transfers.
- **C:P ratios:** pool C:P is set by `cp_bm/hs/hp`, default 80.
- **P limit:** decomposition slows when labile P runs short (`p_limit_decomp`).
- **Erosion:** organic P erodes from all layer-1 organic pools in equal fractions, so reported sediment P equals the P removed from the soil.
- **Dissolved P:** labile P leaves each layer in lateral flow (`lat_solp`).
- **Effect:**
  - Sediment organic P becomes a real flux.
  - Sediment mineral P and soluble runoff P fall.
  - Yields, N, P uptake and SOC are unchanged.

### Process options, default on (used when the option file is absent; a run without option files no longer reproduces v106)

- **plant.bsn:**
  - `lai_reg_stress 1`: leaf growth is limited by the worst of the water, temperature, N, P and aeration stresses.
  - `mat_lai_opt 1`: LAI declines after maturity (`mat_lai_decay 0.15`).
  - `hi_abgr 1`: the harvest index applies to above-ground biomass.
  - `nhi_max 0.65`: grain N is capped at 0.65 of plant N.
  - `phu_plant 1`: heat units run from the actual planting day to the next harvest. This fixes immature fall-planted wheat.
  - `graze_rsd_min 500`: grazing also eats surface residue above 500 kg/ha.
- **nitrogen.bsn:**
  - `denit_opt 4`: Parton/Wagena denitrification. The upstream trigger never fired.
  - `fert_inc_dep 150`: fertilizer is placed over 0–150 mm, or to the operation's `inject_dep`.
  - N2O from denitrification (`n2o_den_opt 2`) and from nitrification (`n2o_nit_opt 2`, K2 0.02).
  - K2 is set by hydrologic soil group, with multipliers ×2.0 for anhydrous ammonia and ×1.5 for manure.
- **carbon_init.bsn:**
  - `seq_excl_litter 1`: the soils.sol carbon value is treated as sequestered C, and litter is added on top.
  - `passive_cap 0.96`.
  - `org_to_hs 0`: manure and organic fertilizer go to litter.
- **phosphorus.bsn:** `80 80 80 1 1`.

### Opt-in options and new outputs

- **Dormancy:**
  - `nodorm_crops`: the listed winter annuals skip daylength dormancy.
  - `cold_ann_nodorm 1`: all winter annuals skip it.
- **`aer_rootzone 1`:** aeration stress counts only root-zone layers.
- **`tile_layered 1` (new tile.bsn):** tile flow comes from water above field capacity in the layers above the tile. At MI-Sanilac, aeration-stress days fell from 108 to about 2 per year.
- **New outputs:**
  - `hru_metrics_yr.csv`: SOC 0–300 mm, N and P losses, biomass and N2O.
  - Daily, yearly and whole-run N and P budgets by layer, with a closure residual (`hru_nbal_*`, `hru_pbal_*`).
  - Extra lines in `diagnostics.out`.

### Suite inputs (as of 21a)

- **Option files:** added at all original sites. `tile.bsn` is at MI-Sanilac only.
- **Manure names (11-15):** fixed in `manure_db.frt` and in the ID-Bannock, IN-Union, KS-Barton and MS-Tippah schedules.
- **Crop parameters:**
  - IN-Union, MS-Tippah, MO-Ray: corn HI 0.50 and soybean HI 0.40, with SWAT-C N fractions.
  - KS-Barton: winter wheat bm_e 30 → 21 and HI 0.40; soybean bm_e 30.
  - ID-Bannock: potato canopy recalibrated, giving about 433 cwt/ac against a target of 430.
- **Hydrology:**
  - esco 0 / pet_co 0.83 at six sites.
  - esco 0.95 / pet_co 1.0 kept at KS-Barton, GA-Early and OH-Hoytville.
  - perco 0.9965 at GA-Early and MI-Sanilac. The others ship 0.5, which in this code lets almost nothing seep out of the bottom layer.
- **Archive cleanup (11-21):**
  - codes.bsn carbon set from 1 to 2 at CA-Tulare, OH-Hoytville and MS-Tippah.
  - Archives renamed to a consistent pattern.
  - jrc20261121a placed in every archive.

### Known issues carried forward

- C:P 80 is a placeholder.
- Lateral organic P is a fixed-concentration load that is not drawn from the soil.
- CENTURY N erosion skips microbial N.
- The `pl_tstr` temperature-stress guard is always true (fixed in jrc20261215b).
- With `tile_layered`, tile NO3 still comes only from the tile layer.
- 12 `manure_om.frt` entries have fcbn > 0.5.

---

## jrc20261121b (2026-11-21): phantom hay-yield fix (always on; base-code bug also in v106)

- **Fix:** a cutting that removes nothing now reports 0 yield. Before, `pl_yield` was set before the `bm_min` check, so a stale yield could be reported.
- **Where:** `pl_yield` is reset before every harvest check (`mgt_sched` harv/hvkl and the `actions.f90` decision-table harvests).
- **Stover:** residue and stover harvests report 0 crop yield. The removed C is still tracked.
- **Effect:**
  - Only yield outputs change.
  - Reported hay yields fall: alfalfa −51 to −65 %, clover −59 %.
  - Sites without hay crops are unchanged.
- **Known, not fixed:** the decision-table harvest case adds an undefined yield to `basin_crop_yld` and counts `harv_num_yr` twice. No suite case uses it.

## jrc20261121c (2026-11-21): perennial root and leaf turnover

- **Root turnover:** new `pl_root_tov.f90` moves live roots into soil residue daily at `rt_tov` per year. Before, perennial root C reached the soil only at kill.
- **Dormancy dieback:** at dormancy, part of the leaves and stems now dies to surface residue, set by plants.plt `bm_dieoff` (was hard-coded to 0).
- **Leaf turnover:** continuous turnover for temperature-driven perennials (`leaf_tov_mn`). Late-season leaf drop follows the LAI decline.
- **New plants.plt column `rt_tov`:**
  - It is optional; old files read as before.
  - `>0`: that crop's rate. `0`: off. `<0` or missing: the plant.bsn default.
- **New plant.bsn keyword:** `peren_herb <rt_tov> [dorm_dieoff] [leaf_tov_mo]`. `peren_herb -1` reproduces 21b.
- **Effect:**
  - At perennial sites, SOC rises during the alfalfa and clover years instead of jumping at kill.
  - Alfalfa root C stays at 2–3 Mg C/ha instead of about 12.
  - Annual-only sites are unchanged.
- **Watch for:**
  - It applies to perennials with `bm_tree_max = 0`.
  - With an old plants.plt, the defaults hit every such perennial, including orchards and sugarcane.
- **Prototype plants.plt:**
  - `rt_tov` is set for 26 forage, grass and legume perennials (0.30–0.60/yr by group).
  - The forage `rt_st_beg/end` values are re-entered as fractions.
  - New rows `clvp` and `orgr`.

## jrc20261121d (2026-11-21): root-zone irrigation trigger

- **New `lum.dtl` condition `sw_root`:** root-zone soil water divided by root-zone field capacity.
- **Root depth:** that of the deepest growing plant, or 300 mm if nothing is growing.
- **Effect:** output is identical to 21c unless `sw_root` is used.
- **Related (not in the exe):**
  - A CSIP `lum.dtl` generator patch fixes perennial irrigation stopping at the first harvest, and the `plant_name_gro` row layout.
  - It adds op-plant fields `irr_trigger`, `irr_trigger_val`, `irr_min_days`, `irr_season_start/end` and `irr_soil_tmin`.
- **New suite site:** CO-Morgan_sp40_20261121 (irrigated corn–wheat–alfalfa). Its hydrology and corn settings were changed after review: esco 0.05, pet_co 0.90, corn bm_e 30, HI 0.50.

## jrc20261122a (2026-11-22): travel-time limit on nitrate leaching

- **Problem:** fertilizer NO3 could cross the whole profile in one day.
- **Change:** nitrate arriving from above is held until the receiving layer has leached, unless half the day's percolate fills that layer's mobile volume.
- **Switch:** env `NLCH_LAG` (2 default; 0 = 21d behaviour).
- **Effect:**
  - Leaching below the profile is the same or lower (WI-Columbia 64 → 49 kg N/ha/yr).
  - Tile N is lower (IN-Union 22 → 11).
  - Corn yield is up to +12.5 %.

## jrc20261122b (2026-11-22): **Superseded** by 22c the same day

- Merged any clipped bottom layer thinner than 100 mm, including above 300 mm.

## jrc20261122c (2026-11-22): no thin clipped bottom layer below the accounting depth

- **Problem:** for soil depth dp of 1520 or 1830 mm, the standard layers left a 20–30 mm bottom layer. NO3 piled up there, and P leaching was suppressed about tenfold.
- **Rule:**
  - The deepest reference depth above dp is skipped only if the remainder is thinner than 1/3 of the layer above it, and that depth is below 300 mm.
  - Layers down to 300 mm are never changed.
- **Switch:** env `LYR_MERGE` (default 3; 0 = 22a behaviour).
- **Effect:**
  - P leaching rises at NY-Steuben, WI-Columbia and ID-Bannock.
  - Water, yields and SOC are unchanged.

## jrc20261123a (2026-11-23): suite N2O defaults (default on when nitrogen.bsn is absent)

- **Denitrification N2O:** the DayCent N2:N2O ratio (`n2o_den_opt 1`).
- **Nitrification:** k2 × 1/8 (0.0025), and `k2_hyd` 0.000625 / 0.00125 / 0.0025 / 0.00375.
- **Why:**
  - ARDEC N2O RMSE fell from 1.69 to 0.54 kg N/ha.
  - Humid sites fell from 4–9 % to 0.7–3.5 % of applied N.
- **Effect:** yields, SOC and leaching are essentially unchanged.
- **Suite archives:** the 9 SP40 archives' nitrogen.bsn were updated to match.

## jrc20261128a (2026-11-28): surface-residue respiration (opt-in; **In release**, calibrated)

- **New option:** carbon_init.bsn 5th value `surf_resp_frac`, the fraction of decomposed surface-residue C respired at the surface instead of moving to layer-1 residue (default 0).
- **Why:** at Florence SC, the model lost 2.5 Mg C/ha under full stover removal, but measured SOC showed no response.
- **Status:**
  - It is calibrated with the tillage parameters.
  - The respired C is not yet written to a flux output.

## jrc20261129a (2026-11-29): **Superseded** by 29b

- Applied the lignin factor before the `decr_min` floor, where it was erased for high C:N residue.

## jrc20261129b (2026-11-29): lignin scaling of surface-residue decay (opt-in; off in release, k 0)

- **New option:** carbon_init.bsn 6th and 7th values, `surf_lig_k` (0 = off; CENTURY 3) and `surf_lig_ref` (0.12).
- **Change:** the surface decay rate is multiplied by exp(−k × (lignin − ref)), after the floor.
- **At k = 3:** peanut ×1.20, clover ×1.18, corn ×1.06, rye ×0.87, cotton and wheat ×0.85.
- **Effect:** small on SOC; it mainly changes residue cover and its timing by crop.

## jrc20261129c (2026-11-29): sorption in microbial-C leaching below layer 1 (opt-in; **In release**)

- **New option:** carbon_init.bsn 8th value `lyr_sorb 1`. Layers 2..n get the koc sorption term that layer 1 already had, as in EPIC.
- **Problem:** sandy Coastal Plain profiles exported 230–830 kg C/ha/yr out the bottom.
- **Effect:**
  - Old Rotation leaching falls to 8–14 kg C/ha/yr.
  - Input-driven contrasts rise (clover gap +2.90 → +3.43 g/kg; measured +5.8).

## jrc20261129d (2026-11-29): grazing and manure carbon reporting (output only)

- **Fix:** `grazeat_c`, `man_graze_c` and `man_app_c` are now accumulated; they always printed 0.
- **GRAZE line:** it prints community above-ground biomass.
- **Finding:** template graze.ops returns only 1–6 % of intake as manure (man_amt 0.95 kg/ha/d). SE builds use 0.4 × bm_eat; the service file still needs fixing.

## jrc20261130a (2026-11-30): **Superseded** by 30b

- Routed decomposed surface residue through the buried pool, so it decayed and respired twice.

## jrc20261130b (2026-11-30): buried-residue decay; abco2 from file in all layers (opt-in; `abco2_file` **In release**)

- **New optional file `carbon_opts.bsn`:** a title line, then `key value` lines.
- **`soil_rsd_decay 1`:** buried residue decays daily, with `soil_resp_frac` respired, instead of moving to litter in full. Not for use yet.
- **`abco2_file 1`:** keeps the file's microbial → slow/passive respiration value in every layer. Before, layers 2..n were overwritten with 0.17 + 0.0068 × sand %.
- **Effect of `abco2_file`:** Old Rotation contrasts rise about 15 %.

## jrc20261130c (2026-11-30): mass-conserving residue mixing (`mix_fix 1`; a bug fix behind a switch; **In release**)

- **Problem:**
  - Buried residue was lost at every tillage and biomix pass.
  - Surface residue was created at every tillage pass (about a quarter at a moldboard pass).
- **Fix:** buried residue moves by the mixed mass fraction, and exactly emix × surface residue is removed once.
- **Effect:** input-driven contrasts rise (Old Rotation clover gap +3.11 → +4.64 g/kg; measured +5.8).
- **Status:** on from calibration round F onward, and in the release.
- *The combined summary document ends here.*

## jrc20261202a (2026-12-02): dynamic runoff curve number (opt-in; **Chosen for next recal**)

- **New optional file `hydro_opts.bsn`:** `dyn_cn 1` treats the input CN2 as a bare, consolidated base.
- **Daily CN2:** cn2_eff = base − cn_res × residue cover − cn_rough × roughness − cn_cons × consolidation (35–98).
  - Roughness and consolidation are reset by each tillage pass (effmix) and recover over time.
  - A `cnup` or decision-table CN change becomes the new base.
- **Keys and defaults:** `cn_res 6`, `cov_k 0.5`, `cn_rough 3`, `rough_p 60`, `cn_cons 4`, `cons_tau 3`.

## jrc20261202b (2026-12-02): water parameters by topsoil texture (opt-in)

- **New lines:** a `key sand_value clay_value` line in hydro_opts.bsn sets `esco_tex`, `epco_tex`, `perco_tex`, `cn3swf_tex` or `esd_tex` from topsoil texture.
- **Texture:** the top `tex_depth` mm, as clay % or silt + clay % (`tex_basis`).
- **Found:**
  - In this SWAT+, higher esco means more soil evaporation, so the useful range is about 0–0.1.
  - Silt + clay separates silt loams from sands; clay alone does not.

## jrc20261202c (2026-12-02): tillage effect on the curve number scaled by soil (opt-in; fitted, not in release)

- **New per-HRU factor `till_f`:** it scales the dynamic-CN tillage terms. The rule is set by `till_tex lo hi f_hi` (topsoil fines) or `till_ksat`.
- **New key `cn_b`:** CN points added to the base.
- **Why:** the no-till runoff reduction is large on sandy and freely drained soils (Gibbs, Watkinsville) and small on fragipan silt loams (Nelson, Holly Springs).
- **Fit:**
  - cn_b 6, cn_cons 16, cn_res 14, f 0.25–0.35.
  - Recommended rule: `till_tex 40 75 0.3`.
  - The no-till effect on silt loams is still unresolved.

## jrc20261202d (2026-12-02): living cover in the dynamic CN (opt-in; **Not adopted**)

- **New key `cov_live`:** adds living above-ground biomass to the cover mass.
- **Result:** it lowers runoff under both tillages but moves the no-till effect by at most about 2 points. Leave at 0.

## jrc20261203a (2026-12-03): smoothing of the dynamic CN (`cn_lag`; **Chosen for next recal**, cn_lag 7)

- **Change:** a first-order lag of d days on the daily CN2 target. A step, such as harvest residue landing, is 63 % complete after d days.
- **Effect:**
  - It removes the 15–22 unit one-day CN drops at soybean harvest.
  - Runoff changes by 1–4 %.

## jrc20261203b (2026-12-03): layer water diagnostic (output only)

- **New key `wlyr_out 1`:** writes `hru_wlyr_day.txt`, with daily soil water and root uptake by layer.
- **Use:** comparing the depth of water extraction with Endale et al. (2002) and Busscher et al. (2005).

## jrc20261204a (2026-12-04): above-ground residue respiration on entry to litter (opt-in; **Not adopted**)

- **New key `abg_resp_frac`:** the fraction of shoot-origin residue C respired as it enters litter (carbon_opts.bsn).
- **Result:** it removes Florence's residue response, but the no-till and strip-till 0–5 cm gains fall about as fast.

## jrc20261204b (2026-12-04): saturating humification (opt-in; **Not adopted**)

- **New keys `csat_mult`, `csat_silt`:** slow and passive humus formation is scaled by 1 − fill of the Hassink (1997) C saturation.
- **Result:** every SE site sits at a similar fill, so all contrasts are damped alike. Dropped as a Florence fix.

## jrc20261205a (2026-12-05): tillage factor on slow and passive humus only (`till_pools 1`; **In release**)

- **Change:** structural, metabolic and microbial decay no longer get the tillage factor. Only slow and passive humus keep it.
- **Basis:** Kemanian et al. (2011); the factor stands for aggregate breakdown, not a microbial flush.
- **Calibration:** the needed scale (about 3.5) meant raising the `tillmix_scale` bound to 6 (round I) and then 10 (round J).

## jrc20261205b (2026-12-05): DOM route of surface residue to slow humus (opt-in; **release exe**)

- **New keys `dom_frac`, `dom_jmax`, `dom_k`:** a capped share of decomposed surface-residue C goes straight to layer-1 slow humus (Cotrufo et al. 2015).
- **Calibration:** round I fitted the route freely; round J (the release) turned it off.
- **Release:** this build is GitHub release 61.0.2.jrc20261205b. 07a and 07b give identical output with `sfo_on 0`.

## jrc20261207a (2026-12-07): surface organic layer prototype (opt-in; **Not adopted**)

- **New keys `sfo_on`, `sfo_mix`, `sfo_k`:** one surface organic pool per HRU (a DayCent surface som2 analogue). It decays and is mixed by fauna into layer-1 slow humus.
- **Result:** a first partial separation. More of the no-till and strip-till gains are kept at the same Florence response.

## jrc20261207b (2026-12-07): surface organic layer with biomix routing (opt-in; **Not adopted**)

- **New key `sfo_bmix`:** scales the biomix transfer of surface material.
- **Result:**
  - No setting gets Gibbs ST−CT ≥ 2 with Florence 100R−0R above −1.2. DayCent with worm mixing shows the same trade-off.
  - Florence 100R−0R and Shorter NT 0–5 cm are reported as structural misfits of the release.

## jrc20261209a (2026-12-09): transpiration-efficiency limit on daily growth (opt-in; **LRR F**)

- **Problem:** growth is RUE × intercepted PAR, and nothing ties it to the water transpired. In the northern Great
  Plains, model wheat made about 50 kg biomass per mm transpired (about 2× realistic), so dry years and annual cropping
  barely limited growth. Mandan spring wheat and sunflower ran 2–3× measured, and the 1988 drought was missed.
- **New plant.bsn keyword lines:**
  - `te_lim <k_Pa> [vpd_min]`: k for all crops (Pa; 0 = off; vpd_min default 0.3 kPa).
  - `te_crop <name> <k_Pa>`: per-crop k, which overrides `te_lim` (up to 50 lines).
- **Change:** after water uptake, growth allowed by transpiration is 10 × k × uptake / VPD_day, with daytime VPD
  = 0.75 × (e*(Tmax) − e) (Tanner & Sinclair 1983). The water stress becomes min(strsw, bio_te / bioday), so it acts on
  growth, leaf area and the harvest index like any water stress. Transpiration itself is unchanged.
- **k is for total growth** (root + shoot), so it is about 1.25× an above-ground k.
- **Watch for:** a plant.bsn file, when present, replaces the suite defaults. Write line 3 as `1 1 0.15 1 0.65 0 1`
  to keep them.
- **Off by default:** with no `te_lim` / `te_crop` line, output is identical to 07b. LRR P runs do not use it.
- **LRR F adoption:** `te_lim 7.5 0.3`; `te_crop` sunf 14, saff 14, corn and prso 13; pet_co 1.0.
  - Wheat grain / observed 0.87–1.20 at Indian Head, Swift Current and Mandan (was up to 2×).
  - Sunflower 1.1× (was 2×). Mandan TN shows no N response, as measured.
- **Doc correction (2026-12-19):** the daytime-VPD 0.75 is now credited to Tanner & Sinclair (1983, p. 16). It is not
  from CropSyst / Kemanian et al. (2005).

## jrc20261209b (2026-12-09): snow, frozen-soil and cold-evaporation switches (opt-in; `es_cold 2` **LRR F**)

- **New optional file `snow_opts.bsn`.** With the file absent, or every switch 0, output is identical to 09a. The
  settings are echoed to diagnostics.out. Concepts come from the CanSWAT source review, re-implemented, not ported.
- **Snow and frozen soil (tested, Not adopted):**
  - `sno_tmp_fix 1`: snowpack temperature carried per HRU. No effect when snow.sno tmp_lag = 1 (the LRR F and template value).
  - `frz_cn 1 [frz_dmax]`: a frozen layer below the surface (top above 300 mm) raises the CN from the wetness of the
    layers above it. CN method only. LRR F: runoff +4 to +10 mm/yr; CN2 would need re-tuning.
  - `sno_trap 1` with `shc`, `sno_wind` and `sno_imp`: single-field snow trapping. Wind above a threshold removes SWE
    above the snow-holding capacity, or imports part of the deficit. Net drift is added to snowfall, so the water
    balance closes. With daily-mean wind, `ut_a` is a fitted lump (about 6.4).
- **Cold evaporation:**
  - `es_cold 1`: no soil evaporation under snow (≥ 0.5 mm SWE) or from layers at ≤ 0 °C.
  - `es_cold 2`: as 1, but the snow-covered demand sublimates the pack at any temperature.
  - `es_rsd_k`: cover coefficient on soil evaporation (upstream 5e-5).
- **Why:** at Swift Current, upstream evaporated 11 mm/yr from soil under a snowpack on frozen days and 10 mm/yr from
  bare frozen soil. Overwinter stubble recharge was 15 mm against 47–52 mm measured.
- **LRR F adoption:** `es_cold 2` in every round-1 run. SWC stubble recharge 15 → 33 mm, fallow 75 → 87 mm, and runoff
  stays in range (44 mm). CN2 70 kept.
- **Not done:** rain-on-snow, between-HRU redistribution, and a Green-Ampt frozen path.

## jrc20261209c (2026-12-09): non-lignin structural litter carbon fix (always on; bug also upstream; **In release**, Lb)

- **Bug:** in `cbn_zhang2.f90`, the non-lignin structural decomposition flux was not limited by the non-lignin pool.
  When it exceeded the pool, the pool was clipped, but the full flux still went to microbial biomass and slow humus,
  which created carbon.
- **Cause:** the lignin fraction drifted low, because structural mass is initialized as C / 0.58 but drawn down as C / 0.42.
- **Found in:** the MT-Toole (LRR F) spin-up, where 0–30 cm SOC grew from 38 to 170 Mg C/ha over 2000 years.
- **Fix (no switch):**
  - The lignin fraction is computed from carbon, lig C / (lig C + nonlig C), capped at 0.8.
  - The non-lignin flux is capped by the non-lignin pool.
- **Effect:**
  - The MT-Toole spin-up settles at 40.2 Mg C/ha.
  - Test fixtures: yields identical; layer SOC changes up to 3.9 % (Gibbs CT) and 5.5 % (Shorter NT), C fluxes up to 19 %.
  - LRR F scores unchanged to ±0.04 Mg/ha (no long legume or high-residue contrasts there).
- **Release:** exe of LRR P 2026.12-roundLb (round K onward). Round J was calibrated with 05b.

## jrc20261215a (2026-12-15): fertilizer adds no invented carbon; ponded fertilizer in all modes (always on; **Superseded** in part by 15b)

- **Problem:** fertilizer.frt has no carbon fraction, but under CENTURY a fert operation added an estimate of
  forgn × 10. A pure organic-N product added several kg C per kg applied. In a test at Gibbs, top-30 cm SOC rose
  1.9 Mg C/ha from invented carbon.
- **pl_fert (CENTURY):** organic N and P go once to metabolic litter, with no carbon. 15b replaced this routing.
- **pl_fert (static model):** unchanged.
- **pl_fert_wet (kept in 15b):** fertilizer is added to ponded water in every carbon mode. Before, with cswat = 0 it was
  reported as applied and then lost.
- **Warnings** in diagnostics.out for fertilizer.frt entries with organic N or P, and for names also in manure_om.frt.
- **Effect:** the regression cases use no organic fertilizer and are identical to 09c.
- **test/jrc expected outputs** were refreshed from this build, since 09c had changed the carbon outputs (Linux CI
  green again).

## jrc20261215b (2026-12-15): fertilizer org_n is urea-type N; temperature-stress and manure-N fixes (always on; latest tagged build)

- **Rule:** fertilizer.frt is for commercial fertilizer only. Manures and organic fertilizers go through manure_om.frt
  and `manu`, which carry their carbon. This follows the 2026-12-15 urea proposal.
- **pl_fert:** org_n is urea-type (amide) N.
  - It goes to ammonium on application in every carbon mode, and is tagged for N2O like mineral ammonium.
  - Under CENTURY its carbon, 0.43 kg C per kg N (urea C:N), is emitted as CO2 (`rsp_c`). It enters no soil pool.
  - No rtof split and no additions to `tot`.
  - org_p should be 0. If present, it is added once, without carbon, to hsta P (static) or metabolic litter P (CENTURY).
- **pl_fert_wet:** org_n goes to ponded ammonium.
- **Warnings:** fert_parm_read flags org_n > 0.466 (cannot be urea) and org_p > 0. pl_fert warns once when an applied
  name is also in manure_om.frt.
- **pl_tstr fix:** the APEX temperature-stress test used `.or.` and was always true. Very hot days, and days well below
  t_base, gave growth instead of full stress. Now `.and.`. No change in the two regression cases.
- **KD-104 (pl_manure, static model):** the rtof share of manure organic N goes to fresh residue, or to active humus N
  when there is no plant community, instead of `tot%n`, which nothing reads. At Gibbs (cswat 0 manure test), the N
  balance residual on application days went from −660 to 1.5 kg/ha.
- **Checks:**
  - Gibbs CT and Shorter NT are identical to `test/jrc/expected`.
  - Urea entered as org_n 0.46 vs min_n 0.46: yields, SOC and N and P balances are identical, and rsp_c rises by
    exactly 0.43 × urea N.
  - pl_fert_wet is not tested (no ponded case).
- **Status:** not yet in a parameter release.

## jrc20261222a (2026-12-22): root water uptake makes up unmet demand only (opt-in; **LRR F**; **Untagged**)

- **Problem:** upstream, every layer below the second gets epco × the cumulative demand above it, whether or not that
  demand was met. Total compensation therefore grows with the number of soil layers.
- **New plant.bsn keyword line `epco_mode 1`** (default 0 = upstream):
  - Layers first take their own share. Layer 2 still makes up layer 1.
  - Then epco × (potential − actual uptake) is drawn from the water left in the root zone, in proportion to that water.
- **epco values are not interchangeable between modes:** mode 1 at 0.5 is close to mode 0 at 0.05 on the LRR F grid.
- **Effect:** much less dependence on the soil grid. Swift Current fallow wheat, standard to finer grid:
  - mode 0, epco 0.05: 1696 → 2079 kg/ha.
  - mode 1, epco 0.5: 1678 → 1673 kg/ha.
- **Off by default:** test/jrc is identical with the option off, and 20 LRR F cases (600 files) are identical to 09c.
- **LRR F adoption (provisional, 2026-12-25):** `epco_mode 1` with one regional epco of 0.93 (crop set 3000).
- **Not used by** LRR P, or by LRR H, where it gave no gain without refitting the crops.

## jrc20261223a (2026-12-23): drought floor of the harvest index from plants.plt (opt-in; **LRR H**; **Untagged**)

- **Problem:** water stress can lower the harvest index to half of `harv_idx`, a hard-coded floor. The plants.plt value
  `harv_idx_ws` is not used for grain harvest.
- **New plant.bsn keyword line `hi_floor 1`** (default 0 = upstream): the floor is `harv_idx_ws`, capped at `harv_idx`.
  A value ≤ 0 falls back to `harv_idx` / 2.
- **Watch for:** set `harv_idx_ws` for every crop grown before using it. The template values were never exercised (soyb is 0.01).
- **Off by default:** 5 LRR H and LRR F cases (550 files) are identical to 09c apart from the version stamp, and test/jrc is identical.
- **LRR H adoption (2026-12-23):** on, with provisional sorghum and millet values. LRR H runs a separate executable, 09c plus
  this option only (`jrc20261209c_hifloor`), so it does not have the 15a/15b fertilizer and manure changes or 22a.
- **Not used by** LRR P, or by LRR F, where a refit with it scored worse than without it.

## jrc20261224a (2026-12-24): stem reserves fill grain in wheat, barley, triticale and rye (opt-in; **LRR F**; **Untagged**)

- **Problem:** seed takes at most the day's growth. When drought stops growth during grain fill, grain stops too,
  whatever the harvest index. Barley and winter wheat ran 40–45 % below county yields in north-central Montana.
- **New plant.bsn keyword line `stem_rsv <fraction>`** (default 0 = off):
  - From heat-unit fraction 0.5, the shortfall of seed against the current harvest index is taken from stem mass.
  - The total moved per crop is at most the fraction × (stem mass + mass already moved).
- **Crops (fixed list):** swht, wwht, dwht, barl, wbar, trit, rye, and their era copies (name + digits).
- **Independent of `hi_floor`:** this delivers grain up to the current harvest index; `hi_floor` limits how far drought lowers that index.
- **Value 0.3:** fixed from literature, not fitted (Inoue et al. 2004, wheat). The range is wide and only one study was read.
- **Effect at 0.3:** grain of these cereals +3 % on average, up to +68 % in single dry years. Other crops are unchanged.
- **Known gap:** stem and seed carbon contents differ (0.46 and 0.45), so about 1 % of the moved carbon drops out of the plant total.
- **Off by default:** 18 LRR F cases (666 files) and test/jrc (10 files) are identical to the previous build.
- **LRR F adoption (provisional, 2026-12-25):** `stem_rsv 0.3` in crop set 3000; `hi_floor` off.
- **Not used by** LRR P or LRR H.

**Parameter sets for 22a–24a:** none is in a full release. The provisional set LRR F 2026.12c uses 22a and 24a; LRR H 2026.12-r4 uses 23a.

**For 22a–24a:** put these keyword lines before `nodorm_crops` in plant.bsn, and use them only with an executable that knows
them. Older executables read an unknown line as a crop list.

## Commit 2e702ef (2026-12-28): decision-table manure applied with the right nutrient record (always on; **Untagged**; no build name)

- **Problem:** the land-use decision-table action `manure` never matched its manure name, so it added no nutrients.
- **Fix:**
  - The name is matched to manure.frt, then to the manure_om record name. The application type is matched to chem_app.ops.
  - Nutrients are reached through `iorg_min`, as the scheduled `manu` operation already does.
  - The applied manure carbon is now reported (`man_app_c`).
- **Warning:** diagnostics.out says when a name is not found; no nutrients are applied then.
- **Effect:** a decision-table application adds the same N and P as the same scheduled one. Gibbs CT and Shorter NT are unchanged.
- **In builds:** jrc20261230a and 31a. Not in the release exes, and not in the LRR F or LRR H provisional exes.

## jrc20261230a (2026-12-30): minimum passive share of starting carbon (opt-in; **Not adopted**; **Uncommitted**)

- **Problem:** Mathers (2026) eq. 2 is fitted to the lowest carbon at each texture. On carbon-rich layers it gives a small
  passive share (0.26–0.27 at Rollette and Melfort), against 54–62 % measured as resistant carbon at four sites.
- **New carbon_opts.bsn key `passive_min`** (default 0 = off): the least passive share of layer carbon at the start.
  - It applies only where silt + clay ≥ 35 %, and the 0.96 cap still holds.
  - Total starting carbon and the microbial share do not change.
- **Off by default:** 633 LRR F values and test/jrc (10 files) are identical with the option off.
- **LRR F trial (round 7, 0.55 with hs_rate refitted):** calibration scores and yields equal the current set. Results were
  mixed at carbon-rich sites and further from measured on farm fields (0.149 vs 0.184; measured 0.28 Mg C/ha/yr).
- **Status:** not adopted (2026-12-30). It is one of the 13 fitted settings in the LRR F final fit, where the data so far
  do not constrain it.

## jrc20261231a (2026-12-31): tillage factor in partly tilled layers (always on; bug also upstream; **Uncommitted**; latest build)

- **Bug (`mgt_tillfactor.f90`, upstream since 2026-05-06):**
  - In a layer the implement only partly reaches, the tillage factor was multiplied by the share **not** tilled.
  - A shallow pass also erased the factor left in deeper layers by an earlier, deeper pass.
- **Fix (no switch):** the tilled share is used, and layers below the tillage depth keep their factor.
- **Effect:**
  - test/jrc: yields identical; single carbon and water values change by up to 10 %.
  - LRR H (four trials): no-till minus tilled changes by ≤ 0.2 Mg C/ha per layer, and tilled levels by ≤ 0.6.
  - LRR F (set 9200): soil C score −227.4 → −228.1; no-till gain in continuous wheat 1.06 → 1.38 Mg C/ha per 26 years;
    Indian Head yields up to 11 % higher.
  - LRR P: not tested.
- **Watch for:** every released and provisional set was calibrated with the fault in. Use the fix only with a refit, not with those sets.
- **Status:** used by the LRR F final fit (running on 2026-12-31) and planned for the LRR H final fit (set up, not started).
- **Where:** regions/LRR_H/calibration/round4/tillage/tillfactor_partial_layer.patch. It is not yet in the shared source.

---

Sources: prototype_updates_combined.html (to jrc20261130c), `jrc20261202a_updates.md` … `jrc20261215a_updates.md`
(15b is documented in `jrc20261215a_updates.md`), `jrc20261222a_updates.md` … `jrc20261224a_updates.md`, with their patches in this folder, the branch commit messages, and
regions/LRR_F/calibration/round1/README.md for the LRR F adoption of 09a and 09b,
regions/LRR_F/calibration/yield3 for 22a and 24a, regions/LRR_H/calibration/round1 for 23a,
regions/LRR_F/calibration/round7 for 30a, and regions/LRR_H/calibration/round4/tillage and regions/LRR_F/calibration/final for 31a.
30a and 31a have no `_updates.md` notes yet.
