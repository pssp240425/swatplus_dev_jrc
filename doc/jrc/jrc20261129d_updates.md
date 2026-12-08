# jrc20261129d — grazing and manure carbon reporting (built 2026-11-29 on jrc20261129c; output only)

## Why
hru_carb_gl (and lsu/basin carbon outputs) print grazeat_c, man_graze_c and man_app_c, but nothing accumulated
them: they were always 0, so grazing offtake and manure C could not be checked. The mgt_out GRAZE line printed
pl_mass%tot(ipl) with ipl = op2 (0 -> slot 1), not the grazed biomass.

## Changes (no effect on simulated values)
- pl_graze.f90: hpc_d%grazeat_c += C of live aboveground biomass eaten (per plant) + C of surface residue eaten;
  hsc_d%man_graz_c += organic C of the grazing manure returned.
- mgt_sched.f90 ("manu"): hsc_d%man_app_c += organic C of the manure applied. GRAZE line plant_bioms = community
  aboveground biomass (ab_gr_com).
- pl_manure.f90: accumulates the organic C it adds (carbon_module man_c_applied) for the callers (carbon = 2).

## Verification
29c vs 29d on Headland SBR3_G_rc (grazed) and Shorter CTM (manure): every output file identical except
hru_carb_gl_mon/yr (new non-zero columns) and mgt_out (GRAZE line). Headland: grazeat_c 2,966 (1988, livestock_90)
and 2,213 kg C/ha/yr (2004/2008, livestock_50 on bahia2); man_graze_c 23-38. Shorter CTM 2004: man_app_c 2,870.

## Finding
Template graze.ops has man_amt = 0.95 kg DM/ha/day for every herd (bm_eat 16.5-88), so grazing returns ~1-6 % of
intake as manure; cattle excrete ~35-45 % of intake dry matter. Grazing therefore exports most eaten C in the model.
Patch vs 29c: jrc20261129d_grazerep.patch.
