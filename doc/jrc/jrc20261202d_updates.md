# swatplus-61.0.2.jrc20261202d (2026-12-02)

Patch vs 02c: jrc20261202d_cov_live.patch (hydro_opts_module.f90 only).

- New hydro_opts.bsn key `cov_live` (0-2, default 0): the dynamic-CN cover mass becomes surface residue +
  cov_live x living above-ground biomass (pl_mass%ab_gr_com), cov = 1 - exp(-cov_k x mass Mg/ha). Living crop
  canopy counts as well as weeds/covers. A diagnostics line is written only when cov_live > 0.
- cov_live 0 (or absent) gives output byte-identical to 02c (checked: Nelson CT_soy no rule, NT_cot with till_tex).
- Tested (SE_round1 tune/live_cover_test.py, report_G/live_cover.md): with winter weeds at Nelson and Holly Springs,
  cov_live 0.5-1 lowers runoff under both tillages but moves no no-till effect by more than ~2 points. Not adopted;
  leave at 0.
