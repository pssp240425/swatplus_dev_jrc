# jrc20261230a (2026-12-30): minimum passive share of starting carbon (passive_min)

Code: `carbon_init_read.f90`, `carbon_module.f90`, `soil_nutcarb_init.f90`. Patch: `jrc20261230a_passive_min.patch`.
**Status:** opt-in, default 0 = off. Fitted in the LRR F final fit (parameter release LRR F 2026.12d, provisional).

- Mathers (2026) eq. 2 is fitted to the lowest carbon at each texture, so on carbon-rich layers it gives a small passive share.
- carbon_opts.bsn line `passive_min <fraction>`: least passive share of layer carbon at the start, only where silt + clay >= 35 %.
  passive_cap still holds. Total starting carbon and the microbial share do not change.
- The LRR F calibration data do not constrain the value.

Checks: off = previous build, test/jrc 10 files identical.
