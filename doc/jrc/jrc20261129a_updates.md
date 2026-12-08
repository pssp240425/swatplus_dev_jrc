# jrc20261129a — lignin scaling of surface-residue decay (built 2026-11-29 on jrc20261128a)

## Why
`plnt_decomp` (rsdco_pl) is 0.05 for every crop in plants.plt, so surface residue of peanut, clover, corn, rye and
cotton decays at the same potential rate; only the C:N / C:P factor differs. Lignin (`lig_frac_abg`, already in
res_part_fracs and used for residue -> litter partitioning) is the main control on surface decay in CENTURY/DayCent.

## Change (off by default)
`cbn_surfrsd_decomp.f90`, after `decr = rsdco_pl * ca * csf`:

    decr = decr * exp(-surf_lig_k * (lig_frac_abg(crop) - surf_lig_ref))

then the existing `decr_min` floor and 1.0 cap. Crop = the plant slot that holds the residue.
Applied only when surf_lig_k > 0 and res_part_fracs is allocated (carbon = 2).

## Input
`carbon_init.bsn`, optional 6th and 7th values (4- and 5-value files read as before):

    seq_excl_litter passive_cap mathers_fallback org_to_hs surf_resp_frac surf_lig_k surf_lig_ref
                  1        0.96                0         0            0.3        3.0         0.12

- surf_lig_k: default 0 (off). CENTURY's lignin term is exp(-3 * lignin), so 3 is the natural value.
- surf_lig_ref: default 0.12. A crop at this lignin keeps its plnt_decomp rate, so plnt_decomp keeps its meaning.
- Both are echoed to diagnostics.out.

Multipliers at k = 3, ref 0.12: peanut 1.20, clover 1.18, bermudagrass 1.13, corn/soybean 1.06, barley 0.99,
sorghum 0.91, rye 0.87, oats 0.86, cotton/wheat 0.85.

## Verification
- Option off: outputs byte-identical to jrc20261128a (all *.txt except the header line) on Florence 50R with a
  4-value file, and with surf_resp_frac 0.3 plus surf_lig_k 0.
- k = 3 (nominal parameters, surf_resp_frac 0.3):
  - Florence 50R (continuous corn): 0–30 cm SOC 2012 unchanged (26.69 vs 26.68 Mg C/ha).
  - Gibbs CT (cotton–peanut): surface residue C, 2006–10 mean, 781 → 737 kg/ha; 0–30 cm SOC 2010 +0.02 Mg C/ha.
  - Gibbs ST: surface residue C 900 → 851 kg/ha; SOC +0.03 Mg C/ha.
- The SOC effect is small because decomposed surface residue still goes to layer 1 (less surf_resp_frac). The
  option mainly changes residue cover and its timing by crop.

## Files
`carbon_module.f90` (surf_lig_k, surf_lig_ref), `carbon_init_read.f90` (optional values + echo),
`cbn_surfrsd_decomp.f90` (scaling). Patch vs 28a: jrc20261129a_surflig.patch.
Build tree: SWAT+Testing/Claude_Tests/_surflig_build (gfortran-13, Release).
Site templates still link jrc20261128a; the running round D/E recalibration is unaffected.
