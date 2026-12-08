# SWAT+ century-p prototype (jrc branch)

Branch `jrc/century-p` of the csu-owsi/swatplus fork. It holds the SWAT+ CENTURY-carbon prototype changes used
for SOC calibration and production in LRR P (and later LRR M, F).

- **Source:** commit 1 = the `20261021_swatplus-main(odav).zip` snapshot the prototype was built on (close to
  upstream 0cfa97d; ~50 src files differ). Commit 2 (tag `jrc20261205b`) = cumulative prototype changes
  20261121a–20261205b, the build used by the LRR P release 2026.12-roundJ. Commit 3 (tag `jrc20261207b`) adds
  the surface-fragment option (off by default; output unchanged when off).
- **Change notes and patches:** `doc/jrc/` (one `*_updates.md` and `.patch` per step).
- **Released parameter sets:** `calibration/params/` (layout in its README; `LRR_P/CURRENT`).
- **Regression check:** `test/jrc/run_check.sh <exe>` runs Gibbs CT and Shorter NT with the release point set
  and compares with the Mac reference outputs. CI `.github/workflows/jrc-linux.yml` builds the GNU Linux
  executable and runs the same check.
- **Executables:** attached to GitHub releases, not committed.
