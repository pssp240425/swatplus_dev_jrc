# jrc20261222a (2026-12-22): water uptake compensation on unmet demand only (epco_mode)

Base: jrc20261215b. Code: `doc/jrc/jrc20261222a_epco_mode.patch` (`pl_waterup.f90`, `plant_opts_module.f90`).
**Status:** opt-in, untagged. LRR F uses it (provisional, crop set 3000, 2026-12-25, epco 0.93). LRR P and LRR H do not.

- Upstream form: layer uptake = sum - sump x (1 - epco). Every layer below the second gets epco x the cumulative demand above
  it, whether or not that demand was met, so total compensation grows with the number of layers.
- plant.bsn keyword line `epco_mode 1`: layers first take their own share (layer 2 still makes up layer 1); then
  epco x (potential - actual uptake) is drawn from the water left in the root zone, in proportion to that water. Default 0.
- epco values are NOT interchangeable between modes (mode 1 at 0.5 ~ mode 0 at 0.05 on the LRR F grid).

Checks: test/jrc identical with the option off; 20 LRR F cases, 600 files identical to jrc20261209c with the option off;
Swift Current fallow wheat, standard vs finer soil grid: mode 0 epco 0.05 1696 -> 2079 kg/ha, mode 1 epco 0.5 1678 -> 1673.
