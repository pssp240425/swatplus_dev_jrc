# jrc regression cases

Two LRR P calibration sites with the release point set (params LRR_P 2026.12-roundJ, point.csv) applied:
`gibbs_CT` (Tifton GA, cotton–peanut, conventional till) and `shorter_NT_A` (Shorter AL, corn–cotton, no-till).
`expected/` holds output from `swatplus-61.0.2.jrc20261205b-mac_arm64-Rel` (gcc 13, Release) with the first
(version/date) line removed. `run_check.sh EXE` runs both cases and compares; the Linux CI workflow
(.github/workflows/jrc-linux.yml) does the same with the GNU Linux build. Small floating-point differences between
platforms are reported with their maximum relative size rather than treated as failures.
