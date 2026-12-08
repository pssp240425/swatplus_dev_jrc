# jrc20261128a (2026-11-27)

**Base:** jrc20261123a (source `Claude_Tests/_n2odef_build`). Build tree `Claude_Tests/_surfresp_build`; patch
`jrc20261128a_surfresp.patch` (carbon_module.f90, carbon_init_read.f90, cbn_surfrsd_decomp.f90). gfortran 13.4, Release, macOS arm64.

## Change: surface-residue respiration (`surf_resp_frac`)
Before: cbn_surfrsd_decomp moved all decomposed surface residue (rate = plnt_decomp x C:N/C:P x temperature/moisture
factor) into layer-1 residue; only photodegradation was lost at the surface, so surface residue C entered soil litter
(counted as soil C in 0-10 mm) and was respired only later in soil (CENTURY respires much of it via surface microbes).
Now: a fraction `surf_resp_frac` of the decomposed C (and the matching mass) is respired at the surface; the rest goes to
layer-1 residue as before. N and P pass to layer 1 unchanged (no surface mineralization). Respiration therefore follows
the same temperature, moisture and C:N controls as the decomposition. The respired C is not yet written to a flux output.
Input: optional 5th value of carbon_init.bsn (`seq_excl_litter passive_cap mathers_fallback org_to_hs surf_resp_frac`);
default 0 = previous behaviour. diagnostics.out reports the value.

## Why
SE validation (SE_round1 NOTES, Florence SC stover removal): model total C lost 2.5 Mg C/ha at full removal in 4 yr,
measured none; surface-residue routing into soil layer 1 was the cause (biomix and plnt_decomp were not levers).

## Verification
surf_resp_frac 0 (4-value carbon_init.bsn): hru_cbn_lyr, hru_seq_lyr, mgt_out, hru_wb_yr identical to jrc20261123a
(Florence 100R run) except the version header line.
