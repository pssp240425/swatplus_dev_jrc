# jrc20261122a (2026-11-22)

Base: jrc20261121d source (`Claude_Tests/_century_p_univ_build/swatplus-main/src`). Only `nut_nlch.f90` changed (`jrc20261122a_nut_nlch.patch`). Built with gfortran 13.4, Release (-O3), macOS arm64.

## Change: travel-time limit on nitrate leaching
The original routine moves NO3 down the profile layer by layer within one daily loop: nitrate leaving a layer is added to the next layer before that layer leaches, so fertilizer NO3 can cross the whole profile (1.5 m and more) in one day.

jrc20261122a holds nitrate arriving from the layer above until after the receiving layer has leached, unless half of the day's percolate from the layer above is at least the receiving layer's mobile volume, (1 − anion_excl)·ul. In that case it passes through the same day, as before. Thin surface layers still pass nitrate through on large drainage days; thick subsoil layers delay it by a day.

Runtime override with the environment variable `NLCH_LAG` (no input-file change):
- 2: default (displacement limit, above).
- 1: always hold, so nitrate moves at most one layer per day.
- 0: original behaviour, identical to jrc20261121d.

## Verification
- `NLCH_LAG=0` gives outputs identical to jrc20261121d on all 11 SP40 suite archives (only date and time stamps differ).
- The default equals the tested mode 2 (`Claude_Tests/_nlch_build/suite/summary.txt`).

## Effect (SP40 suite, mode 2 vs jrc20261121d)
- Leaching below the profile: unchanged or lower everywhere. WI-Columbia 64 → 49 kg N/ha/yr (2024: 168 → 103); KS-Barton 9 → 2; MO-Ray 5 → 2.
- Tile N: IN-Union 22 → 11, MS-Tippah 52 → 38 kg N/ha/yr.
- Corn: IN-Union +5 %, MS-Tippah +12.5 %.
- N2O: +0.02 to +0.8 kg N/ha/yr.
- SOC: ≤ 0.04 Mg/ha change except IN-Union +1.15 and MS-Tippah +0.43.
- Water balance: unchanged.
