"""Priors and input editing for the SE round-1 calibration.
Round J (2026-12-07): DOM route off (dom_frac 0), tillmix_scale upper 6 -> 10, till_consol lower 0.08 -> 0.03;
round I version: params_I.py (DOM free) / params_preJ.py (DOM off, round I bounds).
Round G (2026-12-01): a1co2 sampled as an absolute value centred on CENTURY 0.55 (a1co2_l2; L1 = L2 + 0.05) instead of a
shift on the file values (Mathers 2023 PMCO2(1) 0.688 / PS1CO2(2) 0.784); cotton bm_e 0.8-1.5; harv_idx split into
cotton (0.8-1.3) and peanut (0.8-1.2); till_consol lower bound 0.15 -> 0.08. Round F version: params_F.py.
Round F (2026-11-30): widened tillmix_scale / till_consol / mix_dp / org_to_hs (D+E posterior piled on the bounds);
round D/E version: params_DE.py.

Global parameters (Morris-selected; see SWAT+Testing/Claude_Tests/GA-Early_20261117/sens_soc/NOTES.md):
  hs_rate: base 1.8055e-4/day in ALL carbon_lyr.bsn layers (Mathers et al. 2023 DayCent-CR dec5(2) median), tight.
Crop production base values pre-tuned to yields (tune/tune_crops.py, 2026-11-25):
  corn bm_e x0.38 (39 -> ~14.8; Shorter AL 2005 grain ~7.5 Mg/ha); pnut bm_e x0.65 + harv_idx 0.55 with grain-type
  harvest (Gibbs pods 4.1-4.4 Mg/ha); rye bm_e x0.08 (cover biomass). The priors below multiply these tuned bases.
"""
import math, os, sys, importlib.util

HERE = os.path.dirname(os.path.abspath(__file__))
SENS = os.path.normpath(os.path.join(HERE, "..", "..", "..", "SWAT+Testing", "Claude_Tests", "GA-Early_20261117",
                                     "sens_soc", "sens.py"))
_argv = sys.argv; sys.argv = ["sens.py"]
_spec = importlib.util.spec_from_file_location("sens_s1", SENS)
S1 = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(S1)
sys.argv = _argv

HS_RATE_BASE = 1.8055e-4
CROP_BASE = {"corn": 0.38, "pnut": 0.65, "rye": 0.08}   # bm_e base multipliers (pre-tuned)
HI_BASE = {"pnut": 0.55}                   # absolute harv_idx base (peanut harvested as grain type, see apply)
# 2026-11-25 cover / peanut pre-tuning (tune/tune_covers.py): rye bm_e x0.08 (35 -> 2.8) gives Gibbs kill biomass
# ~2.6 Mg/ha total (Tifton rye covers 0.5-3.6 Mg/ha aboveground, Timper et al. 2011 / 2017); peanut bm_e x0.65
# (14 -> 9.1) + harv_idx 0.55 with grain-type harvest -> pods 4.32 Mg/ha (obs 4.13-4.38), total 9.6 Mg/ha.
# Previous: pnut bm_e x1.75 with tuber harvest (yield = roots), rye default.

# name, kind, lo, hi    kind: log = log-uniform multiplier, mult = uniform multiplier, abs = uniform value, shift
P = [
    ("hs_rate", "log", 0.67, 1.5),         # round D (2026-11-29): widened from 0.8-1.25 as a check
    ("hp_rate", "log", 0.687, 1.375),      # round D: Mathers DEC4 0.0043/yr (=0.982 x template) x0.7-1.4
    ("a1co2_l2", "abs", 0.40, 0.70),       # round G: absolute, layers 2+ (L1 = +0.05); CENTURY 0.55 / 0.60 (user 2026-12-01)
    ("microb_rate", "log", 0.5, 2.0),
    ("bm_e_cots", "mult", 0.8, 1.5),       # round G: upper 1.2 -> 1.5 (F posterior 95 % 1.19)
    ("bm_e_pnut", "mult", 0.8, 1.2),
    ("harv_idx_cots", "mult", 0.8, 1.3),   # round G: split from the shared harv_idx (F 95 % 1.19)
    ("harv_idx_pnut", "mult", 0.8, 1.2),
    ("tillmix_scale", "log", 0.3, 10.0),   # tillmix_a and tillmix_b; round F: 0.3-1.5 mult -> 0.3-3.0 log (D+E 95 % 1.43);
                                           # round I: upper 6.0 (till_pools 1 puts the factor on hs + hp only; test needed ~3.5);
                                           # round J: upper 10 (round I 95 % 5.6 of 6.0)
    ("till_consol", "log", 0.03, 3.0),     # round F: lower 0.3 -> 0.15 (D+E 5 % 0.32); round G: 0.08 (F 5 % 0.158);
                                           # round J: 0.03 (round I sat near 0.08)
    ("mix_dp", "mult", 0.4, 1.4),          # all implements; round F: lower 0.6 -> 0.4 (D+E 5 % 0.63)
    ("tillmix_c", "abs", -6.0, -1.0),
    ("mix_eff", "mult", 0.5, 1.3),         # all implements (cap 1)
    # nuisance
    ("bm_e_corn", "mult", 0.8, 1.2),       # Shorter corn years
    # gibbs_soc (Gibbs initial soil C multiplier) dropped 2026-11-25: after the shape-conserving spin-up it changes
    # mostly subsoil C and is not identifiable from the 0-15 cm targets (tune/diag_gibbs2.py).
    ("org_to_hs", "abs", 0.0, 0.95),       # round F: upper 0.8 -> 0.95 (D+E 95 % 0.79); manure / organic-fertilizer C share sent directly to slow humus
    ("surf_resp_frac", "abs", 0.0, 0.9),   # round D: surface-residue C respired at the surface (jrc20261128a, carbon_init 5th value);
                                           # round I: upper 0.7 -> 0.9 (particulate route can keep less once the DOM route exists)
    ("dom_frac", "abs", 0.0, 0.4),         # round I: two-pathway surface residue (jrc20261205b carbon_opts, Cotrufo 2015): share of
    ("dom_jmax", "log", 0.3, 5.0),         # decomposed surface C to layer-1 slow humus, saturating at dom_jmax kg C/ha/d (dom_k = jmax)
]                                          # (carbon_init.bsn; suite value 0, code default 1 - manure_c_frac = 0.5).
                                           # Added 2026-11-25 after the NT+M diagnosis (NOTES.md); GA-Early has no
                                           # organic inputs, so it acts as a calibration-site nuisance there.
# 2026-12-07: DOM route OFF after round I (posteriors = priors; no effect on the Florence / Shorter NT misfits).
# dom_frac / dom_jmax stay at NOMINAL (dom_frac 0 = off). DOM_FREE=1 restores them (needed to re-analyse round I;
# set in run_I_env.sh). Round I version of this file: params_I.py.
if os.environ.get("DOM_FREE") != "1":
    P = [p for p in P if p[0] not in ("dom_frac", "dom_jmax")]
NAMES = [p[0] for p in P]
NOMINAL = {"hs_rate": 1.0, "hp_rate": 1.0, "a1co2_l2": 0.55, "microb_rate": 1.0, "bm_e_cots": 1.0, "bm_e_pnut": 1.0,
           "harv_idx_cots": 1.0, "harv_idx_pnut": 1.0, "tillmix_scale": 1.0, "till_consol": 1.0, "mix_dp": 1.0, "tillmix_c": -1.5,
           "mix_eff": 1.0, "bm_e_corn": 1.0, "org_to_hs": 0.5, "surf_resp_frac": 0.3,
           "dom_frac": 0.0, "dom_jmax": 1.0}


def from_unit(u):
    """Unit hypercube row -> parameter dict."""
    th = {}
    for (n, k, lo, hi), x in zip(P, u):
        th[n] = math.exp(math.log(lo) + x * (math.log(hi) - math.log(lo))) if k == "log" else lo + x * (hi - lo)
    return th


def log_prior_density(th):
    """Log density of the prior (for importance weights with a non-prior proposal)."""
    lp = 0.0
    for n, k, lo, hi in P:
        x = th[n]
        if k == "log":
            if not lo <= x <= hi: return -math.inf
            lp += -math.log(x) - math.log(math.log(hi) - math.log(lo))
        else:
            if not lo <= x <= hi: return -math.inf
            lp += -math.log(hi - lo)
    return lp


# "Corrected hydrology" (user's term, WI-Columbia set, 2026-11-22): the SP40 archives carry esco 0.95 (inverted in
# the code -> excessive soil evaporation), pet_co 1.0, cn3_swf 0 (CN near CN3 when wet), perco < 1.
HYDRO = {"esco": 0.0, "pet_co": 0.83, "perco": 1.0, "cn3_swf": 0.0, "epco": 0.05}
# epco 0.05 (adopted 2026-12-03, was 1 in every build): depth of water extraction under cotton matches Endale et al.
# 2002 (Watkinsville 1999 drought, depletion by layer to 120 cm) and Busscher et al. 2005 (Florence, share of ET from
# 0-20 / 0-30 cm); epco 1 drew 51 % from 60-120 cm (obs 33 %). tune/depth_uptake.py, tune/epco_sens.py. Takes effect
# from the next recalibration (round G results were run with epco 1).
# cn3_swf = 0 (not the WI-Columbia 1): with 1, Gibbs runoff could not exceed ~165 mm/yr even at CN2 93 and annual
# r ~ 0; with 0 the Bosch 2020 runoff is matched with plausible CN2 and annual r 0.45-0.5 (tune/fit_cn2.py).
# Fitted group-B CN2 (Gibbs 2000-2009, Bosch Table 4): CT 80 (264 vs 269 mm/yr), ST 72 (161 vs 158 mm/yr).
# Applied by tillage system at every site (CT, CT+M -> CT; ST, NT, NT+M -> ST). A/C/D = B -11 / +7 / +11.
CN2_B = {"CT": 80.0, "ST": 72.0}
SOY_BM_E, SOY_BM_E_HI = 12.0, 34.0 * 12.0 / 25.0      # soybean bm_e and bm_e_hi (template 25 / 34)


def insert_cnup(d, year, y0, mon=1, day=15, delta=-8.0):
    """Insert a 'cnup abschg' op at the start of simulation year `year` in a CSIP-style management.sch whose years
    are separated by 'skip' lines (first year y0); updates NUMB_OPS."""
    p = os.path.join(d, "management.sch")
    L = open(p).read().rstrip("\n").split("\n")
    k = year - y0; i = 3
    while k > 0 and i < len(L):
        if L[i].split()[:1] == ["skip"]:
            k -= 1
        i += 1
    L.insert(i, f"{'':>52}cnup {mon:>10} {day:>10} {0:>10} {'abschg':>15} {'null':>13} {delta:>12g}")
    v = L[2].split(); v[1] = str(int(v[1]) + 1); L[2] = f"{v[0]:>30}{v[1]:>9}{v[2]:>10}"
    open(p, "w").write("\n".join(L) + "\n")


def set_cn(d, kind):
    """Add the fitted row-crop CN rows and point landuse.lum at the one for tillage system kind ('CT' or 'ST')."""
    p = os.path.join(d, "cntable.lum")
    L = open(p).read().rstrip("\n").split("\n")
    have = {l.split()[0] for l in L[2:] if l.split()}
    for k, b in CN2_B.items():
        name = f"se_{k.lower()}"
        if name not in have:
            L.append(f"{name:<22}{b - 11:>14.5f}{b:>14.5f}{min(98., b + 7):>14.5f}{min(98., b + 11):>14.5f}"
                     f"  SE_fit_Gibbs_{k}")
    open(p, "w").write("\n".join(L) + "\n")
    p = os.path.join(d, "landuse.lum")
    L = open(p).read().split("\n")
    for i in range(2, len(L)):
        v = L[i].split()
        if len(v) > 4:
            L[i] = L[i].replace(f" {v[4]} ", f" se_{kind.lower()} ", 1)
    open(p, "w").write("\n".join(L))


def reapply_eras(d):
    """2026-12-05: call after copying a schedule (management.sch / plant.ini) into a run dir that apply() already
    prepared. apply() relabels the schedule with decade crop names; a copied raw schedule lost them, so treatment runs
    used the reference-decade crop for every year while the spin-up / anchor run used the eras (Florence, Midville,
    GA-Early, Tippah drivers)."""
    import eras; eras.apply_eras(d, S1)


def apply(d, th, soc_mult=None):
    """Edit run-dir inputs in place for parameter set th (also sets the corrected hydrology)."""
    rt, wt, fmt = S1.read_table, S1.write_table, S1.fmt
    p = os.path.join(d, "hydrology.hyd"); head, cols, rows = rt(p)
    for r in rows:
        for k, v in HYDRO.items():
            r[cols.index(k)] = fmt(v)
    wt(p, head, cols, rows)
    # carbon_lyr.bsn
    p = os.path.join(d, "carbon_lyr.bsn"); head, cols, rows = rt(p)
    for r in rows:
        r[cols.index("hs_rate")] = fmt(HS_RATE_BASE * th["hs_rate"])
        for name, cs in (("hp_rate", ["hp_rate"]), ("microb_rate", ["microb_rate", "microb_top_rate"])):
            for c in cs:
                j = cols.index(c); r[j] = fmt(float(r[j]) * th[name])
        j = cols.index("a1co2")
        if "a1co2_l2" in th:   # round G: absolute (row 1 = surface layer gets +0.05, CENTURY 0.60 / 0.55)
            r[j] = fmt(th["a1co2_l2"] + (0.05 if r is rows[0] else 0.0))
        else:
            r[j] = fmt(min(0.9, max(0.2, float(r[j]) + th["a1co2"])))
        # env CBN_LYR_SET="a1co2=0.55,abco2=0.40": absolute values in every layer (stabilization test, 2026-12-01)
        for kv in filter(None, os.environ.get("CBN_LYR_SET", "").split(",")):
            k, v = kv.split("="); r[cols.index(k.strip())] = fmt(float(v))
    wt(p, head, cols, rows)
    # carbon.bsn
    p = os.path.join(d, "carbon.bsn"); head, cols, rows = rt(p); r = rows[0]
    for c in ("tillmix_a", "tillmix_b"):
        j = cols.index(c); r[j] = fmt(float(r[j]) * th["tillmix_scale"] * float(os.environ.get("TILLMIX_MULT", "1")))   # env: sensitivity (2026-11-29)
    r[cols.index("tillmix_c")] = fmt(th["tillmix_c"])
    j = cols.index("till_consol"); r[j] = fmt(min(0.95, float(r[j]) * th["till_consol"]))
    wt(p, head, cols, rows)
    # tillage.til
    p = os.path.join(d, "tillage.til"); head, cols, rows = rt(p)
    je, jd = cols.index("mix_eff"), cols.index("mix_dp")
    for r in rows:
        r[je] = fmt(min(1.0, float(r[je]) * th["mix_eff"]))
        r[jd] = fmt(max(10.0, float(r[jd]) * th["mix_dp"]))
    wt(p, head, cols, rows)
    # plants.plt
    p = os.path.join(d, "plants.plt"); head, cols, rows = rt(p)
    jb, jh = cols.index("bm_e"), cols.index("harv_idx")
    for r in rows:
        if r[0] == "cots":
            r[jb] = fmt(float(r[jb]) * th["bm_e_cots"]); r[jh] = fmt(float(r[jh]) * th["harv_idx_cots"])
        elif r[0] == "pnut":
            r[jb] = fmt(float(r[jb]) * CROP_BASE["pnut"] * th["bm_e_pnut"]); r[jh] = fmt(HI_BASE["pnut"] * th["harv_idx_pnut"])
        elif r[0] == "rye":
            r[jb] = fmt(float(r[jb]) * CROP_BASE["rye"])
        elif r[0] == "corn":
            r[jb] = fmt(float(r[jb]) * CROP_BASE["corn"] * th["bm_e_corn"])
        elif r[0] == "soyb":
            # fixed soybean RUE (adopted 2026-12-03): template bm_e 25 (bm_e_hi 34) gave 5-6.6 t/ha grain and 14-16 t/ha
            # biomass vs 1.3-2.4 t/ha on the Holly Springs / Old Rotation plots; 12 gives ~2.7 t/ha and 6.6-7.8 t/ha
            # (tune/soy_param_test.py). Absolute values, so a second apply() does not compound. harv_idx stays 0.5.
            # Only the untuned template value (25) is replaced: a site tuned to its own yields keeps its value
            # (MS-Tippah template 17.96, tuned to the farm's 2016-2021 reported yields).
            if abs(float(r[jb]) - 25.0) < 1e-6:
                r[jb] = fmt(SOY_BM_E); r[cols.index("bm_e_hi")] = fmt(SOY_BM_E_HI)
    wt(p, head, cols, rows)
    # harv.ops: peanut harvest as grain type (seed pool = pods, set by harv_idx). The template 'peanuts' op is
    # tuber type, which takes 95 % of ROOT mass as yield and ignores harv_idx (mgt_harvtuber.f90) - that forced an
    # inflated peanut bm_e (x1.75, ~21 Mg/ha total biomass, ~17 Mg/ha vine residue).
    p = os.path.join(d, "harv.ops")
    if os.path.exists(p):
        L = open(p).read().split("\n")
        for i in range(2, len(L)):
            v = L[i].split()
            if v and v[0] == "peanuts" and v[1] == "tuber":
                L[i] = L[i].replace("tuber", "grain", 1)
        open(p, "w").write("\n".join(L))
    # carbon_init.bsn: org_to_hs (4th value of the data row)
    p = os.path.join(d, "carbon_init.bsn"); L = open(p).read().split("\n")
    v = L[2].split()[:4]; v[3] = f"{th['org_to_hs']:.4f}"
    if "surf_resp_frac" in th:
        v.append(f"{th['surf_resp_frac']:.4f}")
    # passive-pool init test (2026-11-29): env PASSIVE_CAP (2nd value) / MATHERS_FB (3rd value, 0|1); unset = template
    if os.environ.get("PASSIVE_CAP"):
        v[1] = f"{float(os.environ['PASSIVE_CAP']):.4f}"
    if os.environ.get("MATHERS_FB"):
        v[2] = str(int(os.environ["MATHERS_FB"]))
    L[2] = "".join(x.rjust(w) for x, w in zip(v, (15, 12, 17, 10, 15)))
    # layer-sorption test (2026-11-29): env LYR_SORB=0|1 -> 6th-8th values surf_lig_k 0, surf_lig_ref 0.12, lyr_sorb
    # (jrc20261129c); env PROTO_EXE relinks ./exe. Unset = template.
    if os.environ.get("LYR_SORB"):
        if len(v) < 5: L[2] += f"{0:15.4f}"
        L[2] += f"{0:10.3f}{0.12:10.3f}{int(os.environ['LYR_SORB']):5d}"
    open(p, "w").write("\n".join(L))
    # jrc20261130a options (2026-11-30): env CARBON_OPTS="key=value,..." -> carbon_opts.bsn (absent = off)
    if os.environ.get("CARBON_OPTS"):
        kv = [x.split("=") for x in os.environ["CARBON_OPTS"].split(",") if "=" in x]
        open(os.path.join(d, "carbon_opts.bsn"), "w").write("carbon_opts.bsn (params.apply)\n" + "".join(f"{k} {v}\n" for k, v in kv))
    # round I: DOM route parameters (jrc20261205b; needs CARBON_OPTS so carbon_opts.bsn exists; dom_frac 0 = off)
    if th.get("dom_frac", 0) > 0:
        with open(os.path.join(d, "carbon_opts.bsn"), "a" if os.path.exists(os.path.join(d, "carbon_opts.bsn")) else "w") as fh:
            if fh.tell() == 0: fh.write("carbon_opts.bsn (params.apply)\n")
            fh.write(f"dom_frac {th['dom_frac']:.4f}\ndom_jmax {th['dom_jmax']:.4f}\n")
    if os.environ.get("PROTO_EXE"):
        e = os.path.join(d, "exe")
        if os.path.lexists(e): os.remove(e)
        os.symlink(os.environ["PROTO_EXE"], e)
    # decade crop parameter sets (eras.py, adopted 2026-12-03; from the next recalibration). Last, so the era rows copy
    # the crop rows as set above. env ERAS=0 turns it off.
    import eras; eras.apply_eras(d, S1)
    # optional soil C multiplier (all horizons)
    if soc_mult is not None and abs(soc_mult - 1) > 1e-9:
        L, j, hz = S1._soil_horizons(d)
        S1._set_carbon(d, [c for _, _, c in hz], [soc_mult] * len(hz))
