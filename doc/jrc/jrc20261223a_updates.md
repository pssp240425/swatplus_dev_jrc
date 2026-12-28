# jrc20261223a (2026-12-23): drought floor of the harvest index from plants.plt (hi_floor)

Base: jrc20261215b + jrc20261222a (epco_mode). Code: `pl_seed_gro.f90`, `plant_opts_module.f90`.
**Status:** opt-in, untagged. On for LRR H only (user, 2026-12-23). LRR P (frozen) and LRR F do not use it.

- Upstream: water stress can lower the harvest index to half of harv_idx (`ajhi_min = ajhi / 2.`, hard-coded). plants.plt harv_idx_ws
  is not used for grain harvest.
- plant.bsn keyword line `hi_floor 1`: the floor is harv_idx_ws (capped at harv_idx; <= 0 falls back to harv_idx / 2). Default 0.
- Before using it, set harv_idx_ws for every crop grown: template values were never exercised (e.g. soyb 0.01). harv_idx_ws = harv_idx / 2
  reproduces the option off.
- Put the line before `nodorm_crops`, and only use it with an executable that knows it: older ones read an unknown line as a crop list.

LRR H runs on jrc20261209c + this option only (`regions/LRR_H/model/swatplus-61.0.2.jrc20261209c_hifloor-mac_arm64-Rel`), so its other
settings are not affected by the 12-15 urea / manure changes. That binary is deliberately outside the shared executable folder.

Checks, option off: 3 LRR H + 2 LRR F cases, all output files identical to jrc20261209c (550 files; only the version stamp in simulation.out);
test/jrc gibbs_CT and shorter_NT_A identical to expected with the full source above.
