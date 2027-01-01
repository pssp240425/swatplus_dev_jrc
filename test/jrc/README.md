# jrc regression cases

Two LRR P calibration sites with the release point set (params LRR_P 2026.12-roundJ, point.csv) applied:
`gibbs_CT` (Tifton GA, cotton–peanut, conventional till) and `shorter_NT_A` (Shorter AL, corn–cotton, no-till).
`expected/` holds output from jrc20261231a (Mac arm64, gcc 13.4, Release) with the first (version/date) line
removed. Refreshed 2026-12-31: the tillage partial-layer fix changes carbon and water, not yields. Earlier, 2026-12-15: the earlier jrc20261205b references were stale after jrc20261209c changed carbon
output. Crop yields are unchanged since 20261205b. `run_check.sh EXE` runs both cases and compares; the Linux CI workflow
(.github/workflows/jrc-linux.yml) does the same with the GNU Linux build. Small floating-point differences between
platforms are reported with their maximum relative size rather than treated as failures.
