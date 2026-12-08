# jrc20261130c — mass-conserving residue mixing in tillage and biological mixing (built 2026-11-30 on 30b)

Off unless carbon_opts.bsn has `mix_fix 1`. Without it, outputs are byte-identical to jrc20261130b (checked: Old
Rotation CC, hru_cbn_lyr_mon and hru_cpool_stat_mon). Echoed in diagnostics.out ("carbon opts: ... mix_fix 1").

## Bugs (mgt_newtillmix_cswat1.f90 and mgt_biomix.f90, same pattern in both)
1. Buried residue lost: each layer gave up emix x soil1%pl%rsd(l) (frac_non_mixed), but only
   frac_dep(l) x emix x rsd(l) was collected into mix_org%rsd (frac_dep = thickness / mixing depth), so most of the
   mixed residue vanished. Other pools are collected by frac_mixed = mixed soil mass / layer mass.
   Hits residue added that day before cbn_rsd_transfer moves it to litter (kill/harvest roots, root turnover,
   residue incorporated by the same pass); biomix runs daily before the transfer. With soil_rsd_decay = 1 it also
   drained the persisting residue pool.
2. Surface residue created: emix x abg_rsd was added to the soil (sum of frac_dep x emix x abg over layers), but the
   per-layer subtraction used the already-reduced abg_rsd, removing abg x (1 - prod(1 - frac_dep x emix)) < emix x abg.
   About 0.28 x surface residue created per moldboard pass (emix 0.95, 150 mm); negligible for biomix (emix 0.01).

## Fix (mix_fix = 1)
Buried residue collected by frac_mixed; surface residue removed once, emix x abg_rsd saved before the
reconstitution loop.

## Effect (one D+E posterior set; Calibration/SE_round1 mix_sens.sh, rsd_diag.py)
- Old Rotation 0-20 cm g/kg vs continuous cotton: clover +3.11 -> +4.64 (obs +5.8); N +1.42 -> +1.92 (+4.2);
  3-yr +4.22 -> +5.18 (+7.7); CC level 3.75 -> 3.98 (4.2). 0-20 cm clover stock 20.9 -> 26.3 Mg C/ha.
- Headland small plots: moldboard 0-5 cm 6.16 -> 6.05 Mg C/ha (obs 4.3); strip - moldboard +1.03 -> +1.02 (+2.5).
- Macon Ridge NT - DT 0-3 in +1.86 -> +1.93 g/kg (obs +1.01). Midville RT+CR - CT unchanged (+0.65).
- With soil_rsd_decay 1 (and mix_fix): clover gap +2.77, strip - moldboard +1.11; buried residue 0-20 cm
  0.4-1.1 Mg C/ha. The decay option still lowers input-driven gains; not for use yet.

Status: bug fix; turn on in round F (raises input-driven gains, so recalibrate before production use).
Patch vs 30b: jrc20261130c_mixfix.patch.
