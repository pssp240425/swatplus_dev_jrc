# jrc20261129b — lignin factor moved after the decr_min floor (supersedes jrc20261129a; built 2026-11-29)

Same inputs as 29a (carbon_init.bsn 6th/7th values surf_lig_k, surf_lig_ref; off by default). One change in
cbn_surfrsd_decomp.f90: the lignin factor exp(-k (lig_frac_abg - surf_lig_ref)) now multiplies the rate after
`decr = Max(decr_min, decr)` (then the 1.0 cap), not before.

Why: at Old Rotation the continuous-cotton surface residue sat at the decr_min floor (0.01/day) — doubling cotton
plnt_decomp changed mean 1986-95 surface residue C by 0.1 kg/ha — so 29a's factor (0.85 for cotton) was erased by
the floor. High C:N residue (cotton stalks, small-grain straw; C:N factor exp(-0.693 (C:N - 25)/25)) is often below
the floor. CENTURY has no such floor; with 29b a low-lignin residue can decay faster and a high-lignin one slower
than the floor.

Verification: option off byte-identical to jrc20261128a (Florence 50R, 4-value file; and surf_resp_frac 0.3 + k 0).
Old Rotation, one D-posterior set, k 3 vs 0 (surface residue C 1986-95 mean, kg/ha; SOC g/kg 0-20 cm 1988/92/94):
  CC 144 -> 163, SOC 3.24 -> 3.27; CCleg 392 -> 445, 6.26 -> 6.32; CCN 392 -> 445, 4.51 -> 4.57;
  R2leg 327 -> 344, 6.59 -> 6.60; R3 606 -> 608, 7.36 -> 7.37.
Patch vs 28a: jrc20261129b_surflig.patch. jrc20261129a is kept but should not be used.
