# jrc20261205a (2026-12-05): tillage factor on slow and passive humus only (till_pools)

Base: jrc20261204b. Patch `jrc20261205a_tillpools.patch` changes carbon_init_read, carbon_module and cbn_zhang2.
**Release status: adopted.** `till_pools 1` in release 2026.12-roundJ (rounds I and J calibrated with it).

## Option
`carbon_opts.bsn` key `till_pools i` (0 or 1; default 0).
- 0: the tillage factor (till_eff = 1 + tillagef) multiplies the decay of every pool in cbn_zhang2 (structural,
  metabolic, microbial, slow, passive), as before.
- 1: structural, metabolic and microbial decay use the combined factor without till_eff. Slow and passive humus keep
  till_eff.

Basis: Kemanian et al. (2011) apply the tillage factor to SOM turnover only. It stands for aggregate breakdown exposing
protected C, not a microbial flush; that interpretation was decided 2026-12-05. Kemanian's form and settling rate are
kept. The magnitude stays empirical (template 7 + 20 exp(c × clay), scaled by tillmix_scale), because Kemanian's
published size fell well short of meta-analysis CT → NT gains.

## Checks
- till_pools 0 vs the round H exe (214 columns): max |diff| 4.6e-13.
- Test (`tune/till_pools_test.py` → `report_H/till_pools_test.md`): 10 sets, no refit, all pools / humus only /
  humus only with tillmix_scale × 2:
  - median loglik −49.6 / −52.5 / −52.0;
  - Gibbs ST−CT 2.49 / 2.36 / 2.62 (obs 2.43);
  - Headland SP ST−CT 5–15 cm 0.00 / 0.39 / 0.64 (obs 0.60);
  - Shorter 2000 0–30 cm level 23.6 / 25.6 / 23.5 (obs 23.7);
  - cost: no-till 0–5 cm gains at Shorter fall (NT 2003: 2.07 / 1.46 / 1.47; obs 2.38).
- Consequence for calibration: the needed scale (~3.5) exceeded the old bound, so the tillmix_scale upper bound was
  raised to 6 (round I) and 10 (round J).
