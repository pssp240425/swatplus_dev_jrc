# jrc20261207a (2026-12-07): surface organic layer prototype (sfo_on, sfo_mix, sfo_k)

Base: jrc20261205b. Patch `jrc20261207a_sfo.patch` changes carbon_init_read, carbon_module, cbn_surfrsd_decomp and
mgt_newtillmix_cswat1, and adds src/sfo_module.f90.
**Release status:** not adopted. With sfo_on 0, outputs are identical to jrc20261205b.

## Option
`carbon_opts.bsn` keys `sfo_on` (0/1; default 0), `sfo_mix` (1/d; default 0.0014 = DayCent CMIX 0.5/yr) and `sfo_k`
(1/d; default 0.0003 ≈ DayCent DEC5(1) 0.1/yr).
- One surface pool per HRU, an analogue of DayCent surface som2. It is not part of soil1, so it is not in the seq or
  total-C outputs.
- With sfo_on 1, decomposed surface residue (after surf_resp_frac) goes to this pool instead of layer-1 litter.
- Daily, multiplied by the surface temperature–water factor:
  - Decay at sfo_k. The C is respired; N and P are kept until the pool reaches layer-1 slow-humus N:C and P:C, and the
    surplus goes to layer-1 nitrate and labile P.
  - Faunal mixing at sfo_mix into layer-1 slow humus, with no CO2. N and P above the slow-humus ratios are released.
- Tillage moves emix of the pool into the slow humus of the tilled layers (by frac_dep).
- The annual pool state is written to fort.9124 (diagnostic).

## Checks
- Off: identical outputs to jrc20261205b (headers only differ).
- Tests (SE_round1 `test_sfo.py`; `test_sfo/summary.md`, `test_sfo2/`): 10 round I sets.
  - The layer keeps more of the NT/ST 0–5 cm gains at the same Florence response, a first partial separation.
  - Florence 100R−0R stays at or below −1.2 Mg C/ha (obs −0.48 ± 0.85 on an ESM basis).
