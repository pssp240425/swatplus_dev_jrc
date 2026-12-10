# jrc20261209b: optional snow and frozen-soil switches (snow_opts.bsn)

Built on jrc20261209a (TE limit). All options are off unless `snow_opts.bsn` exists in the run folder; with the file
absent, or with every switch 0, output is byte-identical to jrc20261209a (test/jrc/run_check.sh plus two LRR F snow
sites, SWC_OLDROT and MANDAN_TN, compared on hru_wb_aa and mgt_out). The settings are echoed to diagnostics (unit 9001).

Concepts from the CanSWAT source review (Nov 2026: "Frozen Soil & Snow Redistribution: SWAT+ vs CanSWAT Source
Comparison" and "canswat_to_swatplus_recommendations"); re-implemented, not ported.

| Key | Routine | What it does |
|---|---|---|
| `sno_tmp_fix 1` | sq_snom | P1: snowpack temperature carried per HRU (SWAT2012 snotmp(j)) instead of reset each day. No effect when snow.sno tmp_lag = 1 (the LRR F and template value). |
| `frz_cn 1 [frz_dmax]` | sq_dailycn | Option F: first layer k >= 2 at <= 0 C with top above frz_dmax (300 mm); wetness of layers 1..k mapped onto the profile retention curve; CN = max(profile CN, frozen CN). CN method only (sq_greenampt unchanged). |
| `sno_trap 1` | sq_snom | Single-field snow trapping (part of D1 without wind direction): on days with snow and daily wind above Ut = ut_a + ut_b T + ut_c T^2, ww = min(1, (u - Ut)/u0); SWE above the snow-holding capacity leaves the field (ww x excess); below it, ww x sno_imp x deficit blows in. SHC = shc_bare + (shc_max - shc_bare)(1 - exp(-cover/shc_cov)), cover = standing plant + surface residue. Net drift is added to the HRU snofall output, so the water balance closes. |
| `shc a b c` | | shc_bare, shc_max (mm SWE), shc_cov (kg/ha); defaults 5 60 2000 |
| `sno_wind a b c u0` | | defaults 9.43 0.18 0.0033 10 (Li & Pomeroy 1997, hourly 10 m wind). With daily-mean wind ut_a must be lowered (fitted, ~6.4). |
| `sno_imp f` | | fraction of the SHC deficit imported per full-drift day; default 0 |

Not done: option R (rain-on-snow), option D (between-HRU redistribution; no effect in one-HRU models), Green-Ampt frozen path.

## Evaporation switches (added the same day, same tag)

| Key | Routine | What it does |
|---|---|---|
| `es_cold 1` | et_act | No soil evaporation while snow (>= 0.5 mm SWE) covers the ground (that day's soil demand is dropped), and none from layers at <= 0 C. |
| `es_cold 2` | et_act | As 1, but the snow-covered demand sublimates the pack whatever tave (upstream sublimates only when tave > 0 and otherwise sends the demand to the soil under the snow). |
| `es_rsd_k k` | et_act | Cover coefficient in exp(-k x (plant + residue kg/ha)) on soil evaporation; upstream 5.e-5. |

Upstream behaviour found at Swift Current (SWC_OLDROT, Sep 15 - Apr 30, CN2 70, esco 0): 11 mm/yr of soil evaporation
under a snowpack on days at or below 0 C, 10 mm/yr from bare frozen days, 56 mm/yr on warm snow-free days.
Off = identical to jrc20261209a (re-checked after this addition).
