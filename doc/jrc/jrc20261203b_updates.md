# jrc20261203b (2026-12-03) — diagnostic output only

Built on jrc20261203a (cn_lag). New hydro_opts.bsn key `wlyr_out 1` writes `hru_wlyr_day.txt`: one line per HRU per day,
after plant growth (hru_control), with soil water above wilting point `st` (mm) and root uptake summed over plants (mm)
for every layer. Header lines give layer bottoms (mm) and fc (mm). Off by default; with the key absent output is
identical to 03a. Used to compare depth of water extraction with Endale et al. (2002) and Busscher et al. (2005).
Patch: jrc20261203b_wlyr_out.patch (hydro_opts_module.f90, hru_control.f90).
