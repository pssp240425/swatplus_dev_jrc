# jrc20261207b (2026-12-07): surface organic layer with biomix routing (sfo_bmix)

Base: jrc20261207a. Code: `git diff jrc20261205b jrc20261207b -- src` (07a + 07b; adds mgt_biomix to the files 07a
changes). There is no separate patch file.
**Release status:** not adopted. With sfo_on 0, outputs are identical to 07a and so to 05b. Tag `jrc20261207b` on
branch jrc/century-p.

## Option
`carbon_opts.bsn` key `sfo_bmix b` (0–1; default 1). Used only with sfo_on 1.
- b multiplies the biomix transfer of undecomposed surface residue to the soil.
- Biomix also moves that share of the surface organic layer into the slow humus of the mixed layers, as DayCent's
  worm-mixing event W moves all surface pools.

## Checks
- Grid (`test_sfo.py` variants b<bmix>_m<mix>_k<k>, surf_resp_frac 0.85, 10 round I sets → `test_sfo3/`;
  biomix depth 20 mm → `test_sfo4/`):
  - Turning biomix of surface material off (b0) separates Florence from the ST/NT contrasts: the Florence/Gibbs ratio
    falls to 0.35–0.59, from 0.83.
  - But the ST/NT gains then fall far short.
  - No grid point reaches Gibbs ST−CT ≥ 2 with Florence 100R−0R above −1.2.
  - Best overall is b1, RMS z 1.27, compared with 1.23 for round I.
- Biomix depth (20 mm vs ~40 mm) has no effect worth noting.
- DayCent with worm mixing shows the same trade-off, so the dilemma is not specific to SWAT+. Florence 100R−0R and
  Shorter NT 0–5 cm are reported as structural misfits of the release.
