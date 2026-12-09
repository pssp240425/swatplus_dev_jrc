# jrc20261205b (2026-12-05): two-pathway surface residue, DOM route to slow humus (dom_frac, dom_jmax, dom_k)

Base: jrc20261205a. Patch `jrc20261205b_domroute.patch` changes carbon_init_read, carbon_module and cbn_surfrsd_decomp.
**Release status:** this is the build of the release executable (GitHub release 61.0.2.jrc20261205b). It carries
till_pools from 05a. The DOM route is off (`dom_frac 0`) in release 2026.12-roundJ.

## Option
`carbon_opts.bsn` keys `dom_frac` (0–1), `dom_jmax` (kg C/ha/d, ≥ 0) and `dom_k` (kg C/ha/d, ≥ 0). All default to 0 = off.
- Of the surface residue C decomposed each day (D), a share x = dom_frac × D goes straight to layer-1 slow humus as
  J = dom_jmax × x / (dom_k + x). With dom_jmax 0 there is no cap (J = x). dom_k 0 means dom_k = dom_jmax. The cap is
  shared across the residue pools.
- N and P go with it at the slow-humus ratios: N from the residue, then from layer-1 nitrate (J shrinks if N is short);
  P from the residue only.
- D − J follows the old path (surf_resp_frac, then layer-1 residue).
- Basis: the dissolved / microbial pathway of Cotrufo et al. (2015).

## Checks
- Off vs 05a with till_pools 1: max diff 4.6e-13.
- Test (`tune/dom_route_test.py` → `report_H/dom_route_test.md`): 10 sets, till_pools 1, no refit. A cap alone does
  not flatten Florence's residue response, because any extra efficient route adds more C at 0R than at 100R. The route
  does raise the no-till surface gains the model under-predicts (Shorter NT 0–5 cm 1.46 → 2.51 with linear 0.2).
- Round I calibrated dom_frac (U 0–0.4) and dom_jmax (log 0.3–5) free. It reached only ESS 24 and pushed against the
  bounds, so round J (the release) turned the route off.
