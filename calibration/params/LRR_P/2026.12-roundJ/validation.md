# LRR P 2026.12-roundJ — calibration, validation and scope

Source: `SWAT+SA-CalVal-UQ/Calibration/SE_round1` round J (report_J/: report.md, calcheck.md, validation_summary.md).
Acceptance criteria: `SE_round1/report/acceptance_criteria.md` (draft 2026-11-27). Released 2026-12-08.

## 1. Calibration fit — pass
- 2000 sets (two importance-sampling rounds, J1 + J2), ESS 122.3, max weight 0.035; ensemble.csv = 200 resampled sets
  (150 distinct).
- 36 / 37 calibration targets inside the 90 % posterior predictive interval (criterion ≥ 80 %). The one miss is
  Shorter no-till 0-5 cm 2004-06 (obs 4.39, PI 0.64–3.96): no-till surface gain is under-predicted.
- No parameter piled on a prior bound (outer-5 % prior mass ≤ 9 %; harv_idx_cots upper 13 %).
- Structural error (calibration): soc σ p5/50/95 = 0.25 / 0.36 / 0.72 Mg C/ha; yield 11.5 % (median).

## 2. Validation on held-out contrasts
Held out since round G: Midville, Old Rotation CCN − CC (1994–2009), Quincy, Headland large plots, Macon Ridge.
Scoring decisions (user, 2026-12-08): MLRA 134 (Macon Ridge) is handled separately; sod-based rotations are reported,
not scored, and carry the "not validated" label; Florence is scored on an equivalent-soil-mass basis.

| Scored set | Contrasts | V1 sign | V2 inside PI | Result |
|---|---|---|---|---|
| Release domain (Coastal Plain, no sod) | Midville ×2, Old Rotation ×4 | 6/6 | 5/6 (Old Rotation 2009 misses) | pass |
| + sod rotations | 8 | 7/8 (Quincy wrong sign outside PI) | 5/8 | fail |
| + MLRA 134 | 11 | 9/11 | 7/11 | fail |

- V3 bias (recorded): cover-crop and legume-N gains are under-predicted (Midville rye, Old Rotation 2009; traced to rye
  biomass, a process input, not re-tuned).
- V4 change under unchanged management: Midville CT 0-30 2022→24 obs +0.93, model +0.86 (+0.59…+1.20) → pass.
- V5 stock level: reported per site (Macon, Headland large, Old Rotation CC low); handled by field-sample anchoring.
- The release-domain test is weak (Midville PI ≈ 10× the effects; Old Rotation soft SE 1.5 g/kg). The practice-effect
  structural error is therefore widened (section 4).

## 3. Scope statement

### Calibration domain
| Site | Soil | Crops | Practices / inputs | Years |
|---|---|---|---|---|
| Gibbs Farm, Tifton GA | Tifton loamy sand | cotton, peanut, rye cover | CT vs strip-till; poultry litter; irrigation | 1999–2010 |
| Shorter AL (E.V. Smith) | Goldsboro (Coastal Plain; chosen by hand) | corn, cotton | CT, CT + manure, NT, NT + manure | 2000–2006 |
| Florence SC | Coastal Plain loamy sand | continuous corn | strip-till; stover removal 0–100 % | 2008–2012 |
| Headland AL, small plots | Dothan fine sandy loam | peanut, cotton | ST vs CT | — |
| Old Rotation, Auburn AL | Marvyn loamy sand | cotton, legume cover, corn rotations | legume cover, N rate, rotation (levels) | to 2009 |

Fixed (not sampled): soybean RUE (bm_e 12, Holly Springs / Old Rotation yields), decade crop eras (US / SE yield
trends), hydrology (esco 0, pet_co 0.83, perco 1, cn3_swf 0, epco 0.05; CN2 group B CT 80 / ST 72 from Gibbs runoff).

### Practice classes for the practice-effect structural error (struct_error.json sigma_P)
| Class | σ_P (Mg C/ha) | Practices |
|---|---|---|
| Validated | 1.2 | tillage change CT ↔ reduced / strip-till on Coastal Plain sandy soils; winter cover crops (rye, legume) and N rate in cotton / peanut / corn systems |
| Not validated | 2.5 | no-till (calibrated at Shorter only; no Coastal Plain validation contrast); manure / poultry litter; stover removal (calibrated at Florence only); sod-based rotations (bahiagrass; Quincy wrong sign, Headland under-predicted ~4×) |
| Out of scope | — | MLRA 134 loess soils (Macon Ridge; no-till over-predicted +4.7 vs ≈ 0; separate loess work, Jackson TN calibration); Piedmont soils; crops other than cotton, peanut, corn, soybean, wheat, rye; perennial hay / pasture |

A field result whose practice change falls in more than one class uses the widest σ_P of the classes involved.
Results in the not-validated class are labelled "not validated"; out-of-scope fields are flagged and not reported
with this version.

### Known biases
- Under-predicts cover-crop / legume-N SOC gains (rye biomass low).
- Over-predicts SOC loss under stover removal at Florence (100R − 0R model −2.3 vs ESM obs −0.48 ± 0.85).
- Under-predicts no-till surface (0-5 cm) gain at Shorter 2004-06.
- Sod rotations: wrong sign at Quincy, ~4× too small at Headland.
- Loess (MLRA 134): no-till effect far too large.

### Registry requirements
Checked against the project acceptance criteria only. Verra VM0042 / VMD0053 model-validation requirements are still
to be confirmed against this release.
