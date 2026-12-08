# jrc20261122c (2026-11-22)

**Base:** jrc20261122a; replaces jrc20261122b's merge rule.
- Only `soils_init.f90` changed (`jrc20261122c_soils_init.patch` against the original; the original is saved as `Claude_Tests/_nlch_build/soils_init.orig.f90`, and the 22b version as `soils_init.22b.f90`).
- Built with gfortran 13.4, Release, macOS arm64.

## Change: merge a thin clipped bottom layer, only below the carbon accounting depth
`soil_lyr_depths.sol` is the suite-wide standard layer reference (10, 25, 50, 100, 200, 300, 450, 600, 750, 900, 1050, 1200, 1500, 1800, 2100 mm). soils_init clips the first reference depth > soil depth dp to dp, which can leave a thin bottom layer.

**Rule (22c):** the deepest reference depth above dp is skipped, so the layer above extends to dp, only if both of these hold:
- the remainder below it is thinner than **1/3 of the layer above** (`LYR_MERGE`, divisor, default 3; 0 = off, i.e. jrc20261122a behaviour);
- that depth is **deeper than 300 mm** (`lyr_keep`, fixed).

So layers down to 300 mm, and the 300 mm boundary, are never changed. The 0–300 mm carbon accounting depth stays intact.

**Resulting bottom layers** for some soil depths:

| dp, mm | layer bottoms below 200 mm |
|---|---|
| 230 | 230 (kept) |
| 320 | 300, 320 (kept: 20 mm, protected by the 300 mm rule) |
| 390 | 300, 390 (kept: 90 vs 100) |
| 460 | 300, 460 (10 mm merged into 300–450) |
| 800 | …750, 800 (kept: 50 vs 150) |
| 1290 | …1200, 1290 (kept: 90 vs 150) |
| 1520 | …1200, 1520 (20 mm merged into 1200–1500) |
| 1830 | …1500, 1830 (30 mm merged into 1500–1800) |

Merge limits by layer: below 300 mm layers, remainders < 100 mm merge; below 150 mm layers, < 50 mm. A merged layer is at most 4/3 the thickness of the reference layer it absorbs into.

**Properties:** the merged layer gets the per-mm arithmetic mean of the soils.sol horizons over its range, as for every custom layer.

**jrc20261122b** (installed, superseded) merged any clipped remainder < 100 mm, including into layers above 300 mm. For example, dp 390 gave a 200–390 layer.

## Verification (`Claude_Tests/_nlch_build/suite/verify_b.py`)
- **SP40 suite:** 22c is identical to 22b in all 12 archives, which carry the standard reference. The only merges are in NY-Steuben (1500–1830), WI-Columbia and ID-Bannock (1200–1520).
- **Merge off:** with `LYR_MERGE=0`, 22c is identical to the original jrc20261122a runs in those three cases.
- **Layer bottoms** checked from `hru_nbal_lyr_day.txt` for NY-Steuben copies truncated at dp 230, 320, 330, 390, 460, 480, 800, 1290, 1520, 1580 and 1830. All match the rule.

## Effect vs jrc20261122a (affected SP40 cases; same as 22b)
Units: kg/ha/yr.

| case | NO3 leach | P leach | N2O |
|---|---|---|---|
| NY-Steuben | 219.7 → 219.9 | 0.077 → 0.500 | 4.15 → 4.04 |
| WI-Columbia | 48.7 → 48.9 | 0.024 → 0.249 | 2.46 → 2.38 |
| ID-Bannock | 7.6 → 4.0 | 0.001 → 0.013 | 0.07 → 0.06 |

Water, yield and SOC are unchanged; the other 9 archives are identical.

## Known limitation
Soils shallower than about 330 mm can still end with a thin layer just below 300 mm (dp 301–399 keeps 300–dp). The 300 mm boundary takes priority by design. With perco < 1 the NO3 concentration artifact can return in such a layer.
