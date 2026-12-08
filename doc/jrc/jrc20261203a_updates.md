# swatplus-61.0.2.jrc20261203a (2026-12-03)

Base: jrc20261202d. One change, in `src/hydro_opts_module.f90` (patch `jrc20261203a_cn_lag.patch`).

## cn_lag: smoothing of the dynamic curve number
New `hydro_opts.bsn` key `cn_lag d` (days; default 0 = off; accepted 0-365). With dynamic CN on (`dyn_cn 1`), the
daily CN2 target (landuse.lum / cnup base + cover, roughness and consolidation terms) passes through a first-order lag

    cn_s = cn_s + (target - cn_s) * (1 - exp(-1/d))

so a step (harvest residue landing, a tillage pass, a cnup) is 63 % complete after d days instead of in one day.
The first simulated day starts at the target. The moisture adjustment (curno / sq_dailycn, cn3_swf) is unchanged and
applies to the smoothed CN2. diagnostics.out echoes the value when set.

## Checks
- No `cn_lag` line: outputs byte-identical to 02d (Nelson CT_soy, NT_cot: hru_wb_day, hru_ls_day).
- SE_round1 `tune/cn_lag_test.py` -> `report_G/cn_lag.md` (four-site terms, factor 1, cn3_swf 0):
  - Largest one-day CN drops at lag 0 are at soybean harvest (residue lands: about 15-22 CN units in one day on
    Nelson CT_soy); with cn_lag 7 they are gone; the remaining largest day-to-day changes are frozen-soil days
    (CN near 98), which the lag does not touch.
  - Runoff: CT down 1-4 % at 7-14 days; no-till effects move by under 1.1 points at every site.
