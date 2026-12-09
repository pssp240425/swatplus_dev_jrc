# jrc20261204a (2026-12-04): above-ground residue respiration on entry to litter (abg_resp_frac)

Base: jrc20261203b. Patch `jrc20261204a_abgresp.patch` changes carbon_init_read, carbon_module, cbn_rsd_transfer and
cbn_surfrsd_decomp.
**Release status:** in the code of every later build. Off (0) in release LRR P 2026.12-roundJ.

## Option
`carbon_opts.bsn` key `abg_resp_frac f` (0 ≤ f < 1; default 0 = off). It is the fraction of above-ground-origin soil
residue C (`rsd%abg`) respired as it enters metabolic or structural litter. That covers surface residue after
surf_resp_frac and residue tilled into the soil. It applies in cbn_rsd_transfer, in both soil_rsd_decay branches, and in
the soil_rsd_decay 1 surface path. Roots (`rsd%blg`) and manure (straight to litter under cswat 2) are not affected.
diagnostics.out echoes the value.

## Checks
- Off: identical to jrc20261130c round H results for the same sets (223 columns, max diff 0).
- Test (SE_round1 `tune/abg_resp_test.py` → `report_H12/abg_resp_test.md`): 10 H1+H2 posterior sets, no refit,
  abg_resp_frac 0 / 0.3 / 0.6. Medians:
  - Florence 100R−0R −2.17 / −1.43 / −0.81 (obs, fixed depth: +1.06 ± 1.08);
  - Gibbs ST−CT 2.71 / 2.44 / 2.15 (obs 2.43 ± 0.48);
  - Shorter NT 0–5 cm 2003: 2.01 / 1.38 / 0.85 (obs 2.38);
  - levels drop (Gibbs 0–15 cm 13.5 → 10.9 Mg C/ha);
  - median loglik −50.2 / −50.4 / −57.1.
- Finding: losing shoot C removes Florence's residue response faster than Gibbs ST−CT, but the NT/ST 0–5 cm gains at
  Shorter and Headland fall about as fast as Florence's response, because in the model those gains are shoot-residue C.
  Not adopted.
