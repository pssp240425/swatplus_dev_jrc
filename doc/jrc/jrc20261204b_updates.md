# jrc20261204b (2026-12-04): saturating humification (csat_mult, csat_silt)

Base: jrc20261204a. Patch `jrc20261204b_csat.patch` changes carbon_init_read, carbon_module and cbn_zhang2.
**Release status:** in the code of every later build. Off (csat_mult 0) in release 2026.12-roundJ.

## Option
`carbon_opts.bsn` keys `csat_mult m` (≥ 0; default 0 = off) and `csat_silt s` (0–1; default 0.5).
Slow and passive humus formation is multiplied by (1 − (hs + hp)/C_sat), where
C_sat = m × (4.09 + 0.37 × fine %) g C/kg × layer soil mass (Hassink 1997), and fine % = clay + s × silt.
The C that does not form is respired, with its N and P.

## Checks
- Off: identical to baseline (max diff 4e-15).
- Test (`tune/csat_test.py` → `report_H12/csat_test.md`): same 10 sets, no refit, csat 0 / 1.0 / 0.7. Medians:
  - Florence 100R−0R −2.17 / −1.53 / −1.31;
  - Gibbs ST−CT 2.71 / 1.76 / 1.53;
  - Old Rotation R3−CC 5.5 / 2.6 / 2.1;
  - median loglik −50.2 / −61.3 / −65.0.
- Finding: with SSURGO textures every SE site sits at a similar fill (~0.55–0.65), so saturation damps all contrasts
  alike instead of singling out Florence. Dropped as a Florence fix.
