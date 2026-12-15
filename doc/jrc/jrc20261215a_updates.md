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
