# jrc20261122b (2026-11-22)

**Base:** jrc20261122a (source `Claude_Tests/_nlch_build/swatplus-main/src`).
- Only `soils_init.f90` changed (`jrc20261122b_soils_init.patch`; the original is saved as `Claude_Tests/_nlch_build/soils_init.orig.f90`).
- Built with gfortran 13.4, Release, macOS arm64, from the same build tree that reproduces jrc20261122a byte for byte.

## Change: no thin bottom layer when the profile is cut by the standard layer depths
**Background:**
- `soil_lyr_depths.sol` is a suite-wide reference of standard hydrology layers from 0 to 2100 mm (10, 25, 50, 100, 200, 300, 450, 600, 750, 900, 1050, 1200, 1500, 1800, 2100), like DayCent's standard layers. It stays the same for every soil.
- soils_init uses every reference depth ≤ the soil depth dp and clips the first depth > dp to dp.
- When dp lies just below a reference depth, a sliver is left at the bottom: 1500–1520 mm (20 mm) for dp 1520, and 1800–1830 mm (30 mm) for dp 1830.
- That layer's mobile volume is a few mm, which causes two problems:
  - With perco < 1, NO3 accumulates there and leaches at concentrations up to about 10⁴ mg/L (nut_nlch).
  - Soluble P leaching from the profile bottom is suppressed about tenfold, because nut_solp's per-layer pperco·bd term does not scale with thickness.

**New rule:**
- If the clipped remainder below the deepest reference depth < dp is thinner than `LYR_MERGE_MM` (default **100 mm**), that reference depth is skipped and the layer above extends to dp.
- The merged layer gets the per-mm arithmetic mean of the soils.sol horizons over its range, as for every custom layer. When the sliver and the layer above lie in the same horizon (all SP40 cases), its properties are unchanged and only its thickness changes.
- **What it does not touch:**
  - Reference depths that equal dp exactly.
  - Soils deeper than 2100 mm (still truncated at the last reference depth, as before).
  - The 10 mm first layer, which soils_init still hardcodes: depths ≤ 10 in the reference are skipped. A different surface thickness, e.g. 20 mm as DayCent recommends, would need a separate code change.

**Runtime override:** environment variable `LYR_MERGE_MM` (mm, integer); `0` restores the jrc20261122a behaviour.

## Verification (SP40 suite, 12 archives, CO-Morgan settings; `Claude_Tests/_nlch_build/suite/verify_b.py`)
1. With the earlier per-archive edit, the edited soil_lyr_depths in NY-Steuben, WI-Columbia and ID-Bannock: 22b is identical to 22a in all 12 cases. No merge is triggered; the other bottom layers are 150–230 mm.
2. With the standard soil_lyr_depths restored in all 12 archives: 22b is identical to the per-archive-edit runs in all 12 cases.
3. With the standard reference and `LYR_MERGE_MM=0`: 22b is identical to the original 22a runs (thin layer present) in the three affected cases.

## Effect (affected cases only; 22b vs 22a with the standard reference)
Units: kg/ha/yr.

| case | soil dp | bottom layer | NO3 leach | P leach | N2O |
|---|---|---|---|---|---|
| NY-Steuben | 1830 | 1800–1830 → 1500–1830 | 219.7 → 219.9 | 0.077 → 0.500 | 4.15 → 4.04 |
| WI-Columbia | 1520 | 1500–1520 → 1200–1520 | 48.7 → 48.9 | 0.024 → 0.249 | 2.46 → 2.38 |
| ID-Bannock (perco 0.5) | 1520 | 1500–1520 → 1200–1520 | 7.6 → 4.0 | 0.001 → 0.013 | 0.07 → 0.06 |

Water balance, yields and SOC are unchanged. The other 9 archives are identical.

> **Superseded by jrc20261122c (same day):** 22b merges into layers above 300 mm (e.g. dp 390 → a 200–390 layer). 22c merges only below 300 mm, and only remainders < 1/3 of the layer above. Results in the SP40 suite are identical.
