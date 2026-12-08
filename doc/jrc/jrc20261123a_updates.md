# jrc20261123a (2026-11-23)

**Base:** jrc20261122c (source `Claude_Tests/_nlch_build/swatplus-main/src`). Only `n_opts_module.f90` changed
(`jrc20261123a_n_opts.patch`); build tree `Claude_Tests/_n2odef_build`. gfortran 13.4, Release, macOS arm64 (flags identical to 22c).

## Change: suite N2O defaults (used when nitrogen.bsn is absent)
| | jrc20261122c | jrc20261123a |
|---|---|---|
| N2O share of denitrification (n2o_den_opt) | 2 = R_CENTURY_CO2 | **1 = DayCent N2:N2O ratio** (Del Grosso et al. 2000) |
| nitrification N2O fraction k2_nit | 0.02 | **0.0025** (x 1/8) |
| k2_hyd A/B/C/D | 0.005 / 0.01 / 0.02 / 0.03 | **0.000625 / 0.00125 / 0.0025 / 0.00375** |
| denit_opt, dnit_wfps_adj, fert_inc_dep, n2o_nit_opt, k2_fert anh_nh3 2.0, k2_manure 1.5 | unchanged | unchanged |
A nitrogen.bsn file is still read exactly as before; files with fewer than 6 values fall back to k2_nit 0.0025.
The 9 SP40 archives that ship nitrogen.bsn were updated to the same values (folders; zips where they contain the file;
originals in `Claude_Tests/_backup_20261123/archives_pre_n2o/`).

## Why
- ARDEC (Fort Collins) measured N2O, window-matched (`Claude_Tests/ARDEC_20261123/n2o/`): SWAT+ was 3-6x measured;
  RMSE 0.58 -> 0.54 kg N/ha over 8 treatments with these settings (1.69 with the old defaults).
- SP40 suite (`Claude_Tests/_n2o_suite/`): humid-site N2O fell from 4-9 % of applied N (GA-Early, MO-Ray, MS-Tippah,
  OH-Hoytville, IN-Union) to 0.7-3.5 %; high-N irrigated sites halved (CA-Tulare 13.7 -> 4.3 kg N/ha/yr). Total
  denitrification unchanged, so yields, SOC and leaching are unchanged (<= 0.4 % yield, <= 0.04 Mg C/ha, <= 1.7 kg N/ha leaching).
- DayCent denitrification (denit_opt 3) and SWAT2012 (2) were tested and rejected (erratic extremes at some sites).

## Verification
- Explicit nitrogen.bsn with the old defaults: outputs identical to jrc20261122c on all 12 SP40 archives.
- No nitrogen.bsn: outputs identical to the tested variant B on all 12 archives (diagnostics.out notes the new defaults).
  (`Claude_Tests/_n2o_suite/verify_23a.txt`)
