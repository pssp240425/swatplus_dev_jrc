# jrc20261209c — non-lignin structural litter carbon fix (2026-12-09)

Bug (all earlier jrc builds and upstream cbn_zhang2.f90): the non-lignin structural decomposition flux
lslncta = str%c x rate x (1 - rlr) was not limited by the non-lignin pool. When it exceeded nonlig%c, the pool
was clipped at 1e-10 but the full flux went on to microbial biomass and slow humus, creating carbon. The lignin
fraction rlr = lig%m / str%m drifted low because str%m is initialised as C / 0.58 but drawn down as C / 0.42, so
(1 - rlr) x str%c regularly exceeded nonlig%c.

Found in the MT-Toole (LRR F) spin-up: the 100-200 mm slow pool grew without bound (0-30 cm SOC 38 -> 170 Mg C/ha
over 2000 years); non-lignin decomposition in that layer reached 941 kg C/ha/yr against 19-50 kg C/ha/yr of
residue input.

Fix (default, no switch):
- rlr = lig%c / (lig%c + nonlig%c), capped at 0.8 (carbon basis; no mass drift).
- lslncta = min(nonlig%c, lslncta); lscta = lslcta + lslncta.

Effects: MT-Toole 2000-yr spin-up settles at 40.2 Mg C/ha (0-30 cm). test/jrc fixtures: yields identical;
gibbs_CT layer SOC up to 3.9 %, C fluxes up to 16 %; shorter_NT_A layer SOC up to 5.5 %, C fluxes up to 19 %.
The LRR P 2026.12-roundJ release was calibrated with jrc20261205b; see SE_round1/report_J/fix09c_check.md.
