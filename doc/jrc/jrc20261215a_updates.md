# jrc20261215a: organic N and P applied with fert, and fertilizer on ponded water

fertilizer.frt has no carbon fraction, so a fert operation no longer adds carbon. The forgn x 10 estimate is removed.
With a pure organic-N product it gave several kg C per kg applied.

- **pl_fert, CENTURY (cswat = 2):** organic N and P go once to metabolic litter, with no carbon. Metabolic N and P leave
  in proportion to the metabolic C decomposed, so they are released at the metabolic-litter rate. Slow humus, structural
  litter, lignin and org_to_hs are no longer used on this route.
- **pl_fert, static model (cswat = 0):** unchanged. rtof goes to fresh residue and 1 - rtof to stable humus P (hsta),
  the pool nut_nminrl mineralizes. CSU-OWSI main sends it to hact%p, which no process reads.
- **pl_fert_wet:** all fertilizer is added to the ponded water in every carbon mode. It used to be added only when
  cswat = 2, so with cswat = 0 it was reported as applied and then lost.
- **Warnings in diagnostics.out:**
  - fert_parm_read writes a NOTE for each fertilizer.frt entry with organic N or P.
  - The first fert application of each such entry writes a WARNING (no carbon added; manures go in manure_om.frt and
    are applied with manu).
  - A second WARNING is written if the same name is in manure_om.frt.

**Checks (Mac, gfortran 13, Release):**
- Gibbs CT and Shorter NT are byte-identical to unpatched jrc20261209c; neither uses organic fertilizer.
- Test: Gibbs CT with n_0_5 replaced by a test entry (forgn 1.0, forgp 0.05, 1738 kg organic N over 1979-2010).
  - N and P balance residuals are unchanged from the mineral-N run.
  - About 56 % of the organic N is net-mineralized within 120 d of application.
  - 2010 soil N is +10 kg/ha over the mineral-N run, and N uptake and fixation match it.
  - Old code: top-30 cm SOC +1.9 Mg C/ha from invented carbon, and N fixation -170 kg/ha.

# jrc20261215b: org_n is urea-type N (follows the 2026-12-15 urea proposal); KD-104

This replaces the jrc20261215a routing of fert organic N to metabolic litter.

- **fertilizer.frt** is for commercial fertilizer only. Manures and organic fertilizers go through manure_om.frt and
  manu, which carry their carbon.
- **pl_fert:** org_n is urea-type (amide) N. It goes to ammonium on application in every carbon mode and is tagged
  for N2O like mineral ammonium. Under cswat = 2 its carbon is emitted as CO2 and added to `rsp_c`; it enters no soil
  pool. The CO2 is 0.43 kg C per kg N, urea's C:N.
- **No rtof split and no tot additions** in pl_fert.
- **org_p** should be 0. If present it is added once, without carbon, to hsta%p (static) or metabolic litter P
  (CENTURY). The proposal's tot%p would not work here: in this fork tot%p is a total that cbn_zhang2 recomputes daily.
- **pl_fert_wet:** org_n goes to ponded ammonium.
- **Warnings:**
  - fert_parm_read checks for org_n > 0.466 (cannot be urea) and for org_p > 0.
  - pl_fert warns once when an applied name is also in manure_om.frt.
- **KD-104 (pl_manure, cswat = 0):** the rtof share of manure organic N goes to fresh residue, or to active humus N
  when there is no plant community, instead of tot%n, which nothing reads. The P half was fixed earlier.

**Checks:**
- Gibbs CT and Shorter NT are identical to `test/jrc/expected`.
- Urea at Gibbs, entered as org_n 0.46 vs as min_n 0.46 with nh3_n 1:
  - N and P balances are identical apart from the fert_min/fert_org split.
  - Yields and SOC are identical.
  - rsp_c rises by exactly 0.43 x urea N each year.
- Static-model manure test at Gibbs (cswat 0, 3000 kg/ha mw_bf_sd x 17): the N balance residual on application days
  went from -660 to 1.5 kg/ha. Static mode has other pre-existing residuals (~1,700 kg/ha over 32 yr at Gibbs).

**Not tested:** pl_fert_wet (no ponded case).
