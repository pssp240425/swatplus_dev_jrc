# jrc20261202a — dynamic runoff curve number option (built 2026-12-02 on 30c)

Off unless a new optional file `hydro_opts.bsn` has `dyn_cn 1`. Without the file, outputs should be byte-identical to
jrc20261130c (regression check: SE_round1/tune/dyn_cn_test.py, Gibbs ST). Echoed in diagnostics.out ("hydro opts: ...").
Build tree: Claude_Tests/_surflig_build (same tree as 29a–30c). Patch vs 30c: jrc20261202a_dyncn.patch.

## What it does (dyn_cn = 1)
The CN2 from the inputs (cntable via landuse.lum, or a later `cnup` schedule op / decision-table CN action) is the
BASE value for a bare, consolidated surface without residue. Each day, before the soil-moisture CN (sq_dailycn):

    cn2_eff = cn2_base - cn_res * cov - cn_rough * rough - cn_cons * cons        (bounded 35–98)
    cov   = 1 - exp(-cov_k * surface residue [Mg/ha])           residue cover (pl_mass%abg_rsd_tot)
    rough = max(rough, effmix) at each tillage pass; x exp(-precip_eff / rough_p) daily
    cons  = cons x (1 - effmix) at each tillage pass; rebuilt toward 1 with time constant cons_tau (yr)

cn2_eff goes through `curno` (CN1/CN3, cn3_swf shape) only when it moves by > 0.05. A cnup or decision-table change
is detected (cn2 differs from the last value set) and becomes the new base. Biological mixing does not count as
tillage. effmix is the tillage.til value as used in the run (so calibrated mix_eff scaling also scales disturbance).

## hydro_opts.bsn (title line, then 'key value' lines, any order; defaults shown)
    dyn_cn 0      cn_res 6.     cov_k 0.5 (ha/Mg)     cn_rough 3.     rough_p 60. (mm)     cn_cons 4.     cons_tau 3. (yr)

## Files
New: hydro_opts_module.f90 (reader, state, cn_dyn_day, cn_dyn_till). Changed: surface.f90 (call before sq_dailycn),
proc_bsn.f90 (read), mgt_newtillmix_cswat0/1.f90 (tillage hook). New source file -> re-run `cmake build` before building.

## Not yet
Canopy term (the cntable land-use class already carries crop condition); link to top-layer conductivity (waits for
dynamic soil properties); decision-table `till` actions go through the same tillage routines, so they are covered.
