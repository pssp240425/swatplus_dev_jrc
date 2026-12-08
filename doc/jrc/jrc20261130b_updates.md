# jrc20261130b — 30a with surface-decomposed residue routed straight to litter (built 2026-11-30)

Supersedes jrc20261130a. Same options and file (carbon_opts.bsn: soil_rsd_decay, soil_resp_frac, abco2_file; see
jrc20261130a_updates.md); without the file, outputs are byte-identical to jrc20261129d (checked: Headland small-plot
SBR1_ST).

## Fix (cbn_surfrsd_decomp.f90)
In 30a, surface residue that had already decomposed (and paid surf_resp_frac) was added to the layer-1 buried-residue
pool, so with soil_rsd_decay = 1 it decayed a second time and paid soil_resp_frac again. In 30b, when
soil_rsd_decay = 1, the decomposed surface flux goes straight into layer-1 metabolic/structural litter (lignin and
non-lignin parts by the CENTURY lignin/N rule, using the plant's aboveground lignin fraction). With soil_rsd_decay = 0
the flux goes to the residue pool as before (where cbn_rsd_transfer moves it to litter the same day), so the off
path is unchanged.

## Status
abco2_file = 1: candidate for round F (Old Rotation input-driven contrasts +15 %, other sites negligible).
soil_rsd_decay = 1: not for use yet. It lowers total-C levels and input-driven contrasts and does not improve the
Headland strip-till surface gain; under diagnosis with hru_cb_cpool (per-layer buried residue C) — see SE_round1
NOTES.md, "jrc20261130b".

Patch vs 29d: jrc20261130b_soilrsd_abco2.patch.
